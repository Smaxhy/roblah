const fs=require("fs"),path=require("path"),cp=require("child_process"),os=require("os")
const read=p=>fs.readFileSync("src/"+p+".luau","utf8").replaceAll("\r","")
const src=n=>read("server/HunterLive/"+n)
const wrap=s=>"(function()\n"+s+"\nend)()"
const mock=fs.readFileSync("tools/check-boss-sequences.cjs","utf8")
const co=read("client/ColossusAnim"),cin=read("client/Cinematics")
const test=mock.slice(mock.indexOf("local mt={}"),mock.indexOf("local NumberRange"))+`
local V=Vector3.new
local B=${wrap(src("CityBlocks"))}
local plots={}
local function building(_,p,w,d,h)
 assert(math.abs(p.X)+w/2<=45 and math.abs(p.Z)+d/2<=45 and h>=20)
 assert(math.abs(p.X)-w/2>=8)
 table.insert(plots,{p=p,w=w,d=d})
 return {}
end
local function deco(o)
 assert(o.Size.X>0 and o.Size.Y>0 and o.Size.Z>0)
 return o
end
for i=0,16 do for j=0,16 do
 local c={i=i,j=j,district={id="guild"}}
 table.clear(plots)
 B.court({},V(),c,building,deco,function(l,h)return h end)
 assert(c.lanes and #plots==4)
 for _,p in plots do assert(math.abs(p.p.Z)-p.d/2>=8) end
end end
local station={district={}}
B.station({},V(),station,building,deco,function()end)
assert(station.spine)
print("289 court plots and station checked")
local Guard=${wrap(src("GuardBreak"))}
for n=1,8 do
 local m={hum={Health=100}}
 local b={m=m}
 local inst={boss=b,players={}}
 for i=1,n do inst.players[i]="in" end
 inst.players[9]="fled"
 assert(not Guard.hit(inst,m,9,4,1))
 assert(not Guard.hit(inst,m,1,4,1))
 assert(b.guardMax==8+(n-1)*2)
 assert(not Guard.hit(inst,m,1,4,1.1) and b.guardPoints==4)
 inst.game=true assert(not Guard.hit(inst,m,1,4,2)) inst.game=nil
 local t=3
 while not Guard.hit(inst,m,1,2,t) do t+=1 assert(t<20) end
 assert(m.breakUntil==t+3.2 and Guard.read(b,t)==100)
 assert(not Guard.hit(inst,m,1,4,t+4))
 assert(select(2,Guard.read(b,t+7))=="ready")
end
print("Guard break, puzzles and recovery for 1-8 players passed")
local ColossusAnim={rig=function(model)
 if not model.ready then return end
 return {root=model.PrimaryPart,joints={1}}
end,step=function(r,dt)r.total=(r.total or 0)+dt end}
${co.slice(co.indexOf("local tracked:"),co.indexOf("-- ── offline"))}
local a={PrimaryPart={Parent=true,CFrame=CFrame.new(500,0,0)}}
local b={PrimaryPart={Parent=true,CFrame=CFrame.new(500,0,0)},ready=true}
for j=1,120 do
 if j==4 then a.ready=true end
 for _,model in {a,b}do ColossusAnim.drive(model,1/60,j/60,V()) end
end
assert(tracked[a].total>1.6 and tracked[b].total>1.98)
a.PrimaryPart={Parent=true,CFrame=CFrame.new(0,0,10)}
ColossusAnim.drive(a,1/60,3,V())
assert(tracked[a].root==a.PrimaryPart)
print("Two distant bosses, late streaming and root replacement passed")
local task={delay=function(_,fn,...)fn(...) end}
local A=${wrap(src("EncounterScore").replace(/local book=require.*/,"local book={}"))}
for _,key in {"vesra","haeryun"} do
 for _,hot in {false,true}do
 local score=A.island({key=key},hot)
 local beats={}
 A.perform(score,V(),V(15,0,0),V(1,0,0),function()return V(),V(),V(60,0,0)end,function(shape,at,o,delay)
 assert(o.struck and delay>1 and (o.radius or o.length))
 assert(not beats[o.beat] or beats[o.beat]==o.struck)
 beats[o.beat]=o.struck
 end)
 for j=1,3 do assert(beats[score.script:sub(j,j)] and score.hints[j]) end
 end
end
print("Four island attack sequences passed")
local settings={cutscenes="full",cineLength="short"}
local Cinematics={settings=function()return settings end}
local function mod()return {cineLength="short"} end
${cin.slice(cin.indexOf("function Cinematics.mode()"),cin.indexOf("-- the longest any"))}
${cin.slice(cin.indexOf("local function isShort()"),cin.indexOf("\nend",cin.indexOf("local function isShort()"))+4)}
assert(not isShort())
settings.cutscenes="short" assert(isShort())
settings.cutscenes="off" assert(Cinematics.mode()=="off")
print("Cutscene preference priority passed")
do
local now=0
local os={clock=function() return now end}
local CFrame={new=function(p)return {Position=p} end}
local function noop()end
local V=Vector3.new
local root={Position=V()}
local p={Parent=true,UserId=87,Character={FindFirstChildOfClass=function()return {Health=100,MaxHealth=100} end,PivotTo=function(_,cf)root.Position=cf.Position end}}
local l={flags={}}
local S={sessions={[p]=l},handlers={}}
local reward=0
local function spawn()
 local m={hum={MoveTo=noop,Health=100,MaxHealth=100},def={},model={Parent=true,SetAttribute=noop,PrimaryPart={Position=V()},GetBoundingBox=function()return {Position=V()},V(3,5,3)end},guard=noop}
 return m
end
local E={KINDS={},list={},cityPlayers=function()return {p}end,crowdRank=function()return 3 end,
near=function()return {p}end,rootOf=function()return root end,inCity=function()return true end,
ownIncident=function()return 123 end,send=noop,announce=noop,cine=noop,bigTake=noop,bigWait=function()return 0 end,
trackMonster=function(ev,m)table.insert(ev.monsters,m)end}
local L={walking={[p]={}},events=E,S=S,lifeOf=function(x)return x end,leaveHome=noop,busy=noop,
 Forge={gain=function(_,n)reward+=n end},Npcs={hunters={spawn=spawn,friendly=spawn,remove=noop},removeResponder=noop},
 Map={marks={plaza=V()},collapseNear=function()return true,{center=V(),w=30,h=100,d=30}end,
 standSpot=function(_,r,a)return V(math.cos(a)*r,0,math.sin(a)*r)end}}
local Kit={v3t=function(v)return {v.X,v.Y,v.Z}end,flat=function(a,b)return (a-b).Magnitude end,grant=noop}
local id=0
function E.begin(k,e,o)
 id+=1 e.id=id e.kind=k e.t0=now e.monsters={} E.list={e} E.KINDS[k].start(e,o) return e
end
function E.finish(e,result)
 E.KINDS[e.kind].finish(e,result) E.list={} e.outcome=result
end
local workspace={GetServerTimeNow=function()return now end}
local marks={}
local task={delay=function(_,cb)table.insert(marks,cb)end}
local script={Parent={WorldBoss={inside=function()return true end}}}
local require=function(x)return x end
local hit=0
L.strikePlayer=function()hit+=1 end
local install=${wrap(src("StreetWar"))}
install(L,Kit,function(ev) local m=spawn() E.trackMonster(ev,m)return m end,function(x)return x end)
local function act(a)return S.handlers.hwStreetWar(p,l,a) end
local K=E.KINDS.streetWar
assert(not act({mode="choose",path="hunter"}).ok)
for chapter=1,5 do
 local j=math.min(chapter,4)
 assert(act({mode="start",chapter=j}).ok)
 local ev=E.list[1]
 assert(not act({mode="start",chapter=2}).ok)
 assert(not act({mode="join",id=ev.id+1}).ok)
 assert(not act({mode="join",id=ev.id}).ok)
 now+=17
 K.step(ev,now,.25)
 assert(ev.awake and ev.lost==1 and #ev.friends==3)
 if chapter==5 then
    now=ev.nextFall-8 K.step(ev,now,.25)
    root.Position=assert(ev.evac)
    for i=1,12 do now+=.25 K.step(ev,now,.25) end
    assert(ev.saved==1 and ev.lost==1 and not ev.evac)
    now+=300 K.step(ev,now,.25) assert(ev.outcome=="lost" and reward==112)
    break
 end
 for i=1,180 do
    for _,m in ev.monsters do m.hum.Health=0 end
    root.Position=ev.point now+=.25
    K.step(ev,now,.25)
    if ev.chief then break end
 end
 assert(ev.chief and #ev.monsters>=9)
 root.Position=V(10,0,0) now+=6.5
 K.step(ev,now,.5)
 assert(#marks>=2)
 for _,fn in marks do fn() end table.clear(marks)
 assert(hit==chapter)
 K.hurt(ev,ev.chief,70,p)
 ev.chief.hum.Health=1 now+=.5 K.step(ev,now,.5)
 assert(ev.rage)
 ev.chief.hum.Health=0 now+=.5 K.step(ev,now,.5)
 assert(ev.outcome=="won" and reward==chapter*28 and l.flags["lineReport"..j])
 if chapter==1 then assert(act({mode="choose",path="engineer"}).ok) assert(not act({mode="choose",path="hunter"}).ok) end
 now+=450
end
print("Four live war chapters, finale, journal, stale rally, choice lock and loss passed")

end
`
const dir=fs.mkdtempSync(path.join(os.tmpdir(),"avenues-")),file=path.join(dir,"test.luau")
fs.writeFileSync(file,test)
try{cp.execFileSync("luau",[file],{stdio:"inherit"})}finally{fs.unlinkSync(file);fs.rmdirSync(dir)}
