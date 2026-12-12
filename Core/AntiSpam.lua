local _, A = ...
-- Ring slots bound both eviction work and the number of retained identities.
local recent, lines, nextLine = {}, {}, 1
local entries, order, cursor, cleanup = {}, {}, 1, 0
local capacity=1024

function A:ResetSpam()
    entries,order,cursor,cleanup={},{},1,0
end

local function expire(i)
    local item=order[i]
    if item then
        if entries[item.byName]==item then entries[item.byName]=nil end
        if item.byID and entries[item.byID]==item then entries[item.byID]=nil end
        order[i]=nil
    end
end

function A:SeenLine(event,id)
    if not self.secret(id) and type(id)=="number" and id>0 then
        local key=event..":"..id
        return recent[key],key
    end
end

function A:Throttled(author,guid,text,now)
    local cfg=self.cfg
    local window=cfg.antiSpamWindow
    if window==0 then return false end
    if now>=cleanup then
        for i,item in pairs(order) do
            if now-item.time>=window then expire(i) end
        end
        cleanup=now+60
    end
    local suffix=cfg.antiSpamMode=="sender" and "" or text
    local byName,byID
    if cfg.antiSpamMode=="message" then
        byName="m:"..text
    else
        byName="n:"..#author..":"..author..suffix
        if guid then byID="g:"..#guid..":"..guid..suffix end
    end
    local prev=byID and entries[byID] or entries[byName]
    if prev and (not byID or not prev.byID or prev.byID==byID)
        and now-prev.time<window then return true end
    return false,byName,byID
end

function A:Remember(line,now,byName,byID)
    if line then
        local old=lines[nextLine]
        if old then recent[old]=nil end
        lines[nextLine],recent[line]=line,true
        nextLine=nextLine%128+1
    end
    if not byName then return end
    expire(cursor)
    local item={time=now,byName=byName,byID=byID}
    order[cursor],entries[byName]=item,item
    if byID then entries[byID]=item end
    cursor=cursor%capacity+1
end
