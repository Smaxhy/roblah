const fs=require("fs"),path=require("path"),cp=require("child_process"),os=require("os")
const read=p=>fs.readFileSync(p,"utf8")
const h=read("tools/check-horizon.cjs")
const w=read("src/client/ChamberWalls.luau")
const sim=h.slice(h.indexOf("local mt={}"),h.indexOf("local cf={}"))+`local Vector3={new=v}
local clock=0
local os={clock=function() return clock end}
local workspace={GetServerTimeNow=os.clock}
local function noop()end
local queue={}
local task={delay=function(_,f)table.insert(queue,f)end}
local function flush() for _,f in queue do f() end table.clear(queue) end
local function require(x)return x end
local script={Parent={Jeju={height=function()return 5 end},WorldBoss={inside=function()return true end},
 EncounterScore={island=function(p)return {script="ABC",speed=1.36}end,bind=function(_,id)return id end,perform=function(_,at,_,_,_,emit)
 local o={struck={},radius=10} emit("circle",at,o,1) emit("circle",at,o,1)
 end}}}
@WALLS@
for half=30,170 do
 for _,cut in {-half+10,-14,0,18,half-10} do
 for _,s in intervals(half,tostring(cut)..",0") do
 assert(s[1]>=-half and s[2]<=half and s[2]>s[1])
 for _,x in {0,cut}do assert(s[2]<=x-14 or s[1]>=x+14)end
 end end end
print("705 portal clearance cases passed")`.replace("@WALLS@",()=>w.slice(w.indexOf("local function intervals"),w.indexOf("return function(folder")))
const dir=fs.mkdtempSync(path.join(os.tmpdir(),"depths-")),file=path.join(dir,"test.luau")
const ai=read("src/server/HunterLive/MonsterAI.luau")
const ab=read("src/shared/Hunter/Abilities.luau")
const test=`
${ai.slice(ai.indexOf("local function approach("),ai.indexOf("function MonsterAI.step("))}
local group={}
local mobs={}
for i=1,30 do
 local m={formation=group,model={Parent=true},hum={Health=5}}
 mobs[i]=m
 local dir,g,reserve=approach(m,1,v(1,0,0),.1,i>18)
 assert(dir and math.abs(dir.Magnitude-1)<.01)
 assert(reserve==(i>6 and i<=18))
 for j=1,i-1 do assert(mobs[j].lane~=m.lane) end
end
mobs[2].hum.Health=0
local _,_,reserve=approach(mobs[10],1,v(0,0,1),.2,false)
assert(not reserve and group[1][2].owner==mobs[10])
assert(approach(mobs[7],2,v(1,0,0),.3,false))
assert(approach(mobs[8],1,v(0,0,-1),2,false))
print("30 approaches, vacancy, expiry and target changes passed")
local filter={fits=function()return true end,subOf=noop}
local ranks=(function()
${read("src/shared/Hunter/Abilities_Ranks.luau")}
end)()
local script={Parent={WaitForChild=function()return filter end,FindFirstChild=function(_,id)if id=="Abilities_Ranks" then return ranks end end}}
local A=(function()
${ab}
end)()
local ids={${[...ab.slice(ab.indexOf("-- Paired disciplines"),ab.indexOf("local function school(id:")).matchAll(/\{"(\w+)","/g)].map(m=>JSON.stringify(m[1])).join(",")}}
assert(#ids==12)
for _,id in ids do
 local a=A.byId[id]
 assert(a and a.mult>0 and a.cd>0 and a.mana>0,id)
 assert(A.usable(a,a.class,{},a.tier),id)
 assert(not A.usable(a,a.class,{},a.tier-1),id)
 for _,problem in A.problems() do assert(not string.find(problem,id,1,true),problem) end
end
print("12 class techniques, rank gates, mana and damage passed")
local Dash=(function()
${read("src/client/Dash.luau")}
end)()
local ch={Dodges=2,GetAttribute=function(self,id)return self[id] end}
Dash.start({clock=function()return 1 end,character=function()return ch end})
assert(Dash.left()==2)
table.insert(Dash.st.back,3)
assert(Dash.left()==1)
ch.DodgeRefund=1
assert(Dash.left()==2)
print("Dodge refund passed")
local DungeonBuilder,OW,NO_OUTLINE,NATURAL={},20,{},{rock=true}
${(()=>{const src=read("src/server/HunterLive/DungeonBuilder.luau");return src.slice(src.indexOf("function DungeonBuilder.planOutline"),src.indexOf("local function outlineBusy"))})()}
for i=1,600 do
 local w,d=116+i%98,112+i%125
 local g={near={0},far={-18,18},right={41},left={d-36}}
 local room={index=i,kind="halls",S={wall={0,if i%2==1 then "rock" else "stone"}},W=w,D=d,H=47,gaps=g}
 DungeonBuilder.planOutline(room,function(a,b)return if a then (a+b)*.5 else .16 end)
 local cuts=room.outline.cut
 assert(cuts.nr<=22 and cuts.fl<=17 and cuts.fr<=w/2-37)
 for _,m in room.outline.masses do assert(math.abs(m.z-g[m.side][1])>=m.w/2+18) end
end
print("600 room outlines cleared split exits and side portals")
local function spread(spawns,count,here)
 local function nearestTo(list,p)
 local min=math.huge for _,a in list do min=math.min(min,(p-a).Magnitude)end return min end
 local list=table.clone(spawns)
 local order={}
 do
 ${(()=>{const src=read("src/server/HunterLive/Dungeon.luau");return src.slice(src.indexOf("-- Spread reinforcements"),src.indexOf("local kinds = packOf(inst, room, count, w * 7)"))})()}
 return order
end
local pads={v(0,0,4),v(32,0,0),v(-44,0,0),v(0,0,-40),v(0,0,64),v(0,0,67)}
local picks=spread(pads,4,{v()})
assert(#picks==4)
for i,p in picks do assert(p.Magnitude>24) for j=1,i-1 do assert((picks[j]-p).Magnitude>25) end end
print("Reinforcement pad clearance passed")

`
fs.writeFileSync(file,sim+test)
try{ cp.execFileSync("luau",[file],{stdio:"inherit"}) }finally{fs.unlinkSync(file);fs.rmdirSync(dir)}
