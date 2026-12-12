local _, A = ...
A.L=setmetatable({}, {__index=function(_,key)
    return A.locales[A.locale or "enUS"][key] or A.locales.enUS[key] or key
end})

function A:SelectLocale(code)
    if code=="auto" then code=GetLocale() end
    self.locale=self.locales[code] and code or "enUS"
    local format=self.cfg.outputFormat
    for _,language in pairs(self.locales) do
        if strtrim(format)=="" or format==language.defaultFormat then
            self.cfg.outputFormat=self.L.defaultFormat
            break
        end
    end
end
