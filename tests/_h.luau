local Rig = require("./scaling_rig")
local rig = Rig.new()
for _,c in {"healer","tanker"} do for r=1,6 do
 rig.dress({class=c,rank=r,kind="typical"}) local sh=rig.env.S.HunterLive.power.sheet(rig.life) print(c,r,rig.life.gear.weapon,sh.weapon.shape,sh.weapon.short,sh.weapon.why,"blowStat",sh.blowStat,"gear",sh.gear,sh.load.name,sh.build and sh.build.name) local o={} for k,v in sh.stats do table.insert(o,k.."="..math.floor(v)) end print(table.concat(o," ")) end end
