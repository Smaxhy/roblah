local Rig = require("./scaling_rig")
local rig = Rig.new()
for _,c in {"healer","assassin","tanker"} do for _,r in {5} do
 rig.dress({class=c,rank=r,kind="best",up=2})
 local env=rig.env
 for _=1,60 do env.tick(1) end
 rig.dummy(r,9)
 local at=#env.serverLog.all+1
 env.serverLog.onServer(rig.player,"skill",{slot="G",aim={3000,4,2991}})
 for _=1,60 do env.tick(.25) end
 local h={} local n,s=0,0 for i=at,#env.serverLog.all do local e=env.serverLog.all[i] if e.fx=="dmg" and e.kind=="monster" then n+=1 s+=e.amount table.insert(h,e.amount..(e.crit and "c" or "")..(e.element or "")) end end
 local id=rig.player.Character:GetAttribute("AbilityIdG") local ab=rig.Abilities.byId[id]
 print(c,id,ab.shape,ab.kind,ab.mult,ab.tick,ab.duration,ab.army,"burn",ab.burn,"n",n,"sum",s,table.concat(h," "))
end end
