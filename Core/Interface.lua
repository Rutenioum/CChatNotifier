local _, A=...
local L=A.L
local choices={
    language={"auto","zhCN","zhTW","enUS","deDE"},
    matchMode={"literal","pattern"},
    antiSpamMode={"sender_message","sender","message"},
    sound={"none","tell","invite","raid","ready","quest","ping"},
}
local languages={zhCN="简体中文",zhTW="繁體中文",enUS="English",deDE="Deutsch"}

function A:Choices(key)
    if key=="chatFrame" then return self.frames end
    local result={}
    for _,v in ipairs(choices[key]) do
        result[#result+1]={v,languages[v] or L[v]}
    end
    return result
end

function A:Selection(key)
    local value=self.cfg[key]
    for _,pair in ipairs(self:Choices(key)) do
        if pair[1]==value then return pair[2] end
    end
    return tostring(value).." → "..self.target
end

function A:LanguageNotice()
    local code=self.cfg.language
    if code=="auto" then code=GetLocale() end
    if not self.locales[code] then code="enUS" end
    if code~=self.locale then return self.locales[code].manualReload end
end

function A:ApplyChoice(key,value)
    for _,pair in ipairs(self:Choices(key)) do
        if pair[1]==value then
            local changed=self.cfg[key]~=value
            if key=="chatFrame" then self.target=value end
            self:SetOption(key,value)
            if key=="sound" then self:PlaySound() end
            return changed
        end
    end
end

function A:ReadOption(key)
    return self.cfg[key]
end

function A:ToggleOption(key)
    if type(self.defaults[key])=="boolean" then self:SetOption(key,not self.cfg[key]) end
end

function A:ApplySeconds(input)
    local n=tonumber(input) or self.cfg.antiSpamWindow
    self:SetOption("antiSpamWindow",math.min(300,math.max(0,math.floor(n))))
    return self.cfg.antiSpamWindow
end

function A:ApplyFormat(value)
    if not value then value=L.defaultFormat end
    if strtrim(value)=="" then return false end
    self:SetOption("outputFormat",value)
    return true
end

function A:Summary()
    local idx=self.index
    return {total=#idx.rows,active=idx.active,paused=idx.paused,blocks=#idx.exclusions,
        invalid=idx.invalid,state=self:State(),listening=self.mode~=nil}
end

-- Counts reflect the current query, independently of the selected filter.
function A:RuleView(query,filter)
    query=strtrim(query):lower()
    local counts={all=0,on=0,paused=0,global=0}
    local rows={}
    for _,row in ipairs(self.index.rows) do
        if query=="" or row.word:lower():find(query,1,true) then
            local enabled=self.rules[row.word].enabled
            local state=enabled and "on" or "paused"
            counts.all=counts.all+1
            counts[state]=counts[state]+1
            if row.global then counts.global=counts.global+1 end
            if filter=="all" or filter==state or filter=="global" and row.global then
                rows[#rows+1]={key=row.word,enabled=enabled,global=row.global,invalid=row.invalid}
            end
        end
    end
    return rows,counts
end

function A:Position()
    return self.cfg.x,self.cfg.y
end

function A:SavePosition(x,y)
    if x and y then self.cfg.x,self.cfg.y=x,y end
end
