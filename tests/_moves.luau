local Rig = require("./scaling_rig")
local rig = Rig.new()
for _,c in {"assassin","ranger","mage","tanker"} do for _,r in {5,6} do
 rig.dress({class=c,rank=r,kind="best",up=r==5 and 2 or 3}) local m=rig.measure()
 for _,s in {"Q","R","G"} do local ab=rig.Abilities.byId[m.names[s]] print(c,r,s,ab.id,ab.kind,ab.shape,"raw",ab.mult,"tick",ab.tick,"dur",ab.duration,"total",m[s],"top",m[s.."top"],"cd",ab.cd) end
end end
