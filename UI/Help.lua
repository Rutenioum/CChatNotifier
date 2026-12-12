local _,A=...
local W,L=A.W,A.L
function A:BuildHelp(page)
    local body=W.text(page,4,0,480,L.syntax.."\n\n"..L.escape.."\n|cff70e8b2"..L.example..
        "|r\n\n"..L.tokens.."\n\n"..self.commands)
    body:SetSpacing(3)
end
