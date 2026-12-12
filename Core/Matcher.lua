local _, A = ...
local escaped = {["+"]=true, ["-"]=true, ["&"]=true, [","]=true, ["\\"]=true}
local function length(s)
    local _,n=s:gsub("[^\128-\191]", "")
    return n
end

-- Keep Lua's %S, %D etc. distinct while matching ASCII text case-insensitively.
local function fold(s)
    return (s:gsub("%%?.", function(c) return #c==2 and c or c:lower() end))
end

-- An empty subject may fail before Lua reaches a malformed suffix.
-- Scan bytes as Lua 5.1 does, skipping escaped bytes and balanced delimiters.
local function validPattern(s)
    local stack,closed={},{}
    local i,count=1,0
    while i<=#s do
        local c=s:sub(i,i)
        if c=="[" then
            i=i+1
            if s:sub(i,i)=="^" then i=i+1 end
            -- The first member may itself be a closing bracket.
            repeat
                if i>#s then return false end
                i=i+(s:sub(i,i)=="%" and 2 or 1)
            until s:sub(i,i)=="]"
        elseif c=="%" then
            i=i+1
            local code=s:sub(i,i)
            if code=="" then return false end
            if code=="b" then
                i=i+2
                if i>#s then return false end
            elseif code=="f" then
                if s:sub(i+1,i+1)~="[" then return false end
            elseif code:match("%d") and not closed[tonumber(code)] then
                return false
            end
        elseif c=="(" then
            count=count+1
            if count>32 then return false end
            stack[#stack+1]=count
        elseif c==")" then
            if #stack==0 then return false end
            closed[table.remove(stack)]=true
        end
        i=i+1
    end
    return #stack==0 and pcall(string.find,"",s)
end

local function parse(raw, mode)
    if raw=="" or length(raw)>120 then return nil,"badRule" end
    local groups, signature, buffer = {}, {}, {}
    local function group()
        return {word=raw, required={}, excluded={}, size=0}
    end
    local current, negative = group(), false
    local function term()
        local s=strtrim(table.concat(buffer))
        if s=="" then return false end
        if mode=="pattern" then
            s=fold(s)
            if not validPattern(s) then return false end
        else
            s=s:lower()
        end
        local list=negative and current.excluded or current.required
        list[#list+1]=s
        if not negative then current.size=current.size+length(s) end
        signature[#signature+1]=(negative and "-" or "+")..#s..":"..s
        buffer={}
        return true
    end
    local function finish()
        groups[#groups+1]=current
        current.ordinal=#groups
        current=group()
        signature[#signature+1]=";"
    end
    local i=1
    while i<=#raw do
        local c,nextChar=raw:sub(i,i),raw:sub(i+1,i+1)
        local isOr=(c=="o" or c=="O") and raw:sub(i,i+1):lower()=="or"
            and raw:sub(i-1,i-1):match("%s") and raw:sub(i+2,i+2):match("%s")
        if c=="\\" and escaped[nextChar] then
            if mode=="pattern" and (nextChar=="+" or nextChar=="-") then
                nextChar="%"..nextChar
            end
            buffer[#buffer+1]=nextChar
            i=i+1
        elseif mode=="pattern" and c=="%" and nextChar~="" then
            buffer[#buffer+1]=c..nextChar
            i=i+1
        elseif isOr or c=="," then
            if not term() then return nil,"badRule" end
            finish()
            negative=false
            if isOr then i=i+1 end
        elseif c=="+" or c=="&" or c=="-" then
            local leading=c=="-" and #current.required==0 and #current.excluded==0
                and not negative and strtrim(table.concat(buffer))==""
            if leading then buffer={}
            elseif not term() then return nil,"badRule" end
            negative=c=="-"
        else
            buffer[#buffer+1]=c
        end
        i=i+1
    end
    if not term() then return nil,"badRule" end
    finish()
    return groups,table.concat(signature)
end

local function priority(a,b)
    if #a.required~=#b.required then return #a.required>#b.required end
    if a.size~=b.size then return a.size>b.size end
    if a.word~=b.word then return a.word<b.word end
    return a.ordinal<b.ordinal
end

function A:BuildIndex()
    local index={groups={}, exclusions={}, rows={}, signatures={}, active=0, paused=0, invalid=0}
    self.index=index
    for raw,row in pairs(self.rules) do
        local groups,key=parse(raw,self.cfg.matchMode)
        local best,hasGlobal
        if groups then
            index.signatures[key]=raw
            for _,g in ipairs(groups) do
                if #g.required==0 then hasGlobal=true end
                if not best or priority(g,best) then best=g end
                if row.enabled then
                    if #g.required>0 then
                        table.insert(index.groups,g)
                    else
                        for _,s in ipairs(g.excluded) do table.insert(index.exclusions,s) end
                    end
                end
            end
        else
            index.invalid=index.invalid+1
            best={word=raw,required={},size=0,ordinal=0,invalid=true}
        end
        if row.enabled then index.active=index.active+1 else index.paused=index.paused+1 end
        best.global=hasGlobal
        table.insert(index.rows,best)
    end
    table.sort(index.groups,priority)
    table.sort(index.rows,priority)
end

function A:SaveRule(raw,old)
    raw=strtrim(raw)
    if old and not self.rules[old] then return false,"badRule" end
    if raw==old then return true end
    local groups,key=parse(raw,self.cfg.matchMode)
    if not groups then return false,key end
    local existing=self.index.signatures[key]
    if self.rules[raw] or (existing and existing~=old) then return false,"duplicate" end
    self.rules[raw]=self.rules[old] or {enabled=true}
    if old then self.rules[old]=nil end
    self:Changed()
    return true
end

function A:ToggleRule(key)
    local row=self.rules[key]
    if row then row.enabled=not row.enabled; self:Changed() end
end

function A:RemoveRule(key)
    self.rules[key]=nil
    self:Changed()
end

function A:ClearRules()
    wipe(self.rules)
    self:Changed()
end

-- Keep byte offsets in the original message. Never highlight across control codes.
local hidden = {"|A.-|a", "|H.-|h", "|T.-|t", "|c%x%x%x%x%x%x%x%x", "|[hr]"}
local function HiddenRanges(msg)
    if not msg:find("|", 1, true) then return end
    local ranges = {}
    for _, pattern in ipairs(hidden) do
        local pos = 1
        while true do
            local first, last = msg:find(pattern, pos)
            if not first then break end
            ranges[#ranges+1] = {first, last}
            pos = last + 1
        end
    end
    return ranges
end

local function Find(text, term, ranges)
    if not ranges and A.cfg.matchMode=="literal" then
        return text:find(term,1,true)
    end
    local pos = 1
    while pos <= #text do
        local first,last
        if A.cfg.matchMode=="literal" then
            first,last=text:find(term,pos,true)
        else
            local ok
            ok,first,last=pcall(string.find,text,term,pos)
            if not ok then return false end
        end
        if not first or last < first then return nil end
        local nextPos
        for _, r in ipairs(ranges or {}) do
            if first <= r[2] and last >= r[1] then
                nextPos = r[2] + 1
                break
            end
        end
        if not nextPos then return first, last end
        if A.cfg.matchMode=="pattern" and term:sub(1,1) == "^" then return nil end
        pos = nextPos
    end
end

local function MatchGroup(group, text, ranges)
    for _, term in ipairs(group.excluded) do
        if Find(text, term, ranges) ~= nil then return end
    end
    local hits
    for _, term in ipairs(group.required) do
        local first, last = Find(text, term, ranges)
        if not first then return end
        hits=hits or {}
        hits[#hits+1] = {first, last}
    end
    table.sort(hits, function(a,b) return a[1] < b[1] end)
    return hits
end

function A:Match(msg,text)
    local ranges=HiddenRanges(msg)
    for _,term in ipairs(self.index.exclusions) do
        if Find(text,term,ranges) then return end
    end
    for _,group in ipairs(self.index.groups) do
        local hits=MatchGroup(group,text,ranges)
        if hits then return group.word,hits end
    end
end
