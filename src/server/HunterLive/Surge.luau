-- One charge per encounter, earned through contact. A repeated hit never extends it.
local Surge = {}
local names = {
    fighter="Fault Line", mage="Falling Star", assassin="Second Shadow",
    tanker="Harbour Wall", healer="First Light", ranger="Winter Flight",
}
function Surge.step(w, class, slot, now, landed)
    local s=w.surge
    if s and (s.untilT<=now or s.room~=w.dungeon or s.class~=class) then
        w.surge=nil
        s=nil
    end
    if not names[class] then return end
    if slot=="G" then
        if s and s.ready then
            w.surge=nil
            return names[class]
        end
    elseif landed and (slot=="Q" or slot=="E" or slot=="R") or (slot=="T" and s) then
        if not s then
            w.surge={first=slot,untilT=now+12,room=w.dungeon,class=class}
            return nil,{first=slot,seconds=12}
        elseif not s.ready and s.first~=slot then
            s.ready=true
            s.untilT=now+20
            return nil,{name=names[class],seconds=20}
        end
    end
end
return Surge
