local Loader = require("./loader")
local process=require("@lune/process")
process.env.LIFESIM_GAME = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local pack = Loader.pack(root)
local Engine = Loader.require(root.Engine)
local sim = Engine.Sim.new(pack)
local HW=Engine.HunterWorld
-- live lives headless choosing random, print stats by age/rank
local seen={}
for seed=1,160 do
 local l=sim:newLife({seed=seed*7,birthEra="first_gen"})
 local g=0
 while l.alive and l.age<46 and g<3000 do
  g+=1
  if l.pending then local v=sim:view(l); local ch=v.event and v.event.choices; local pick=1; if ch then local en={} for i,c in ch do if c.enabled~=false then table.insert(en,c.id or i) end end; pick=en[1+(g*7+seed)%math.max(1,#en)] or 1 end; if not pcall(function() sim:choose(l,pick) end) then l.pending=nil end
  else
   -- train main stat activity twice
   l.battle=nil l.battleWith=nil l.run=nil
   pcall(function() sim:ageUp(l) end)
   local r=HW.playerRank(sim,l)
   if l.age==25 or l.age==35 or l.age==45 then
    local k=l.age.."_"..r
    seen[k]=seen[k] or {n=0}
    local t=seen[k] t.n+=1
    for s,v in l.stats do t[s]=(t[s] or 0)+v end
    t.maxh=(t.maxh or 0)+sim:maxHealthOf(l)
    t.money=(t.money or 0)+(l.money or 0)
   end
  end
 end
end
local ks={} for k in seen do table.insert(ks,k) end table.sort(ks)
for _,k in ks do local t=seen[k] local o={} for s,v in t do if s~="n" then table.insert(o,s.."="..math.floor(v/t.n)) end end table.sort(o) print(k,"n="..t.n,table.concat(o," ")) end
