// Run from the repository root with Luau on PATH. Roblox services are stubbed.
const fs=require('fs'),os=require('os'),path=require('path'),cp=require('child_process')
const read=p=>fs.readFileSync('src/'+p+'.luau','utf8').replaceAll('\r','')
const server=n=>read('server/HunterLive/'+n)
const between=(s,a,b)=>{const i=s.indexOf(a),j=s.indexOf(b,i+1);if(i<0||j<0)throw Error(a);return s.slice(i,j)}
const test=`
local now=1000
local os={clock=function() return now end,time=os.time}
local function noop() end
local function yes() return true end
local mt={}
local function v(x,y,z) return setmetatable({X=x,Y=y,Z=z},mt) end
mt.__add=function(a,b)return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
mt.__sub=function(a,b)return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
mt.__mul=function(a,b)return v(a.X*b,a.Y*b,a.Z*b)end
mt.__index=function(a,k) if k=="Magnitude" then return math.sqrt(a.X^2+a.Y^2+a.Z^2)end end
local Vector3={new=v,zero=v(0,0,0)}
local CFrame={new=function(x)return setmetatable({Position=x},{__mul=function(x)return x end}) end,Angles=noop,lookAt=function(x)return {Position=x}end}
local Color3={fromRGB=v}
local Enum={Material={},PartType={}}
local workspace={GetServerTimeNow=os.clock}
local Instance={new=function() return {SetAttribute=noop,Destroy=noop} end}
local queue={}
local task={delay=function(_,fn)table.insert(queue,fn)end}
local function flush() for _,fn in queue do fn() end table.clear(queue) end
local W={}
${between(read('shared/Games/BitLeveling/HunterWork'),'W.INVASION =','W.WORLDBOSS =')}
local mods={WorldBoss={inside=function() return true end},EncounterScore={bind=function(_,key)return {script=key} end}}
local script={Parent=mods}
local function require(mod)return mod end
mods.StreetWar=(function()
${server('StreetWar')}
end)()
mods.CrownSiege=(function()
${server('CrownSiege')}
end)()
local mobRank=(function()
${server('MobRank')}
end)()
local a,b={UserId=1,Parent=true},{UserId=2,Parent=true}
local sessions={[a]={flags={},stats={},mult=1},[b]={flags={},stats={},mult=15}}
local function same(x)return x end
local function rank()return 3 end
local function tune(m,_,r) mobRank(m,r) end
local function mob(pos)
    return {hum={MaxHealth=100,Health=100},def={dmg=100},guard=same,model={SetAttribute=noop,PrimaryPart={Position=pos},GetBoundingBox=function()return {Position=pos},v(10,20,10)end}}
end
-- a monster is as strong as its Gate, whoever walks in and with whatever strength
for _,who in {{a},{b},{a,b}} do
    local m=mob()
    tune(m,who,5) tune(m,who,5)
    assert(m.hum.Health==100 and m.hum.MaxHealth==100 and m.def.dmg==100 and m.veteran==5)
end
local S={handlers={},sessions=sessions}
local impacts,falls,cutscenes=0,0,0
local L={Npcs={},S=S,lifeOf=same,walking={},busy=noop,leaveHome=noop,tuneMob=tune,strikePlayer=function() impacts+=1 end}
local Kit={v3t=function(p)return {p.X,p.Y,p.Z}end,rootOf=function(p)return p.Character.root end,flat=function(x,y)return (x-y).Magnitude end,
    boss=function(_,_,_,kind,pos) return mob(pos) end,gone=function()return false end,kindsOf=function()return {"grunt"}end,topLoot=function()return {} end,schedule=noop}
for _,p in {a,b} do p.Character={root={Position=v(0,0,0)},FindFirstChildOfClass=function()return {MaxHealth=100,Health=100}end,PivotTo=function(ch,cf)ch.root.Position=cf.Position end} end
local Map={marks={plaza=v(0,0,0)},standSpot=function(pos)return pos+v(10,0,0)end,collapseNear=function(pos)falls+=1 return true,{center=pos,w=30,h=60,d=30} end}
local function people()return {a,b}end
local E={KINDS={},REWARD={},list={},handWait=function()return 0 end,crowdRank=rank,near=people,cityPlayers=people,rootOf=Kit.rootOf,inCity=yes,bigFree=yes,bigTake=noop,
    cine=function(_,d) assert(d.kind=="crownRise" or d.score) cutscenes+=1 end,send=noop,ownIncident=rank,shuffle=same,
    districts=function()return {{pos=v(0,0,0),label="A"},{pos=v(300,0,0),label="B"},{pos=v(650,0,0),label="C"}}end,
    scoreOf=function(ev,p)ev.scores[p]=ev.scores[p] or {pts=0,escort=0} return ev.scores[p]end,announce=noop,sweep=noop,alive=function()return 0 end,standings=function()return {} end}
L.events=E L.Map=Map
function E.begin(kind,ev,o)
    ev.parts={} ev.scores={} ev.id=4 ev.state="running"
    E.KINDS.invasion.start(ev,o)
    return ev
end
function E.finish(ev,outcome) ev.state=outcome E.KINDS.invasion.finish(ev,outcome) end
local function lifeOfPlayer(p)return sessions[p]end
local Npcs,arcCfg,A={},{},{}
local scaleTo,news,mark,damage,wreckAt,tell=noop,noop,noop,noop,noop,noop
local function spawn(ev,kind,rank,pos)return mob(pos)end
${between(server('Arcs'),'local IV = table.clone(W.INVASION)','local WB = W.WORLDBOSS')}
local function request(p,data)return S.handlers.hwSiege(p,sessions[p],data).ok end
local start={mode="start"}
assert(not request(a,start))
sessions[a].flags.ws_crown_end=true
assert(request(a,start) and not request(a,start))
local join={mode="join",id=4,phase="warn",index=2}
assert(request(b,join) and not request(b,join))
local ev=inv.ev
local function tick(n)now+=n E.KINDS.invasion.step(ev,now,.25)end
tick(25)
assert(not request(b,join) and falls==1)
local rescued=ev.fronts[1]
rescued.hp=60 rescued.hide.Position=rescued.hide.CFrame.Position
a.Character.root.Position=rescued.pos+v(10,2,0)
assert(inv.evacuate(a,rescued) and rescued.hp==74)
for i,f in ev.fronts do
    for wave=1,3 do
        if f.wave<wave then tick(24) end
        assert(f.wave==wave,"wave "..wave.." got "..f.wave)
        for _,m in f.monsters do m.hum.Health=0 end
    end
    tick(1)
    assert(f.state=="general")
    tick(7) flush()
    assert(impacts==i*2)
    f.general.hum.Health=0
    tick(1)
end
tick(1)
assert(ev.phase=="throne" and ev.held==3)
tick(1) tick(7) flush()
assert(impacts==8 and cutscenes==5)
local before=falls
ev.throne.general.hum.Health=50
tick(10)
assert(ev.throne.channel)
ev.throne.general.hum.Health=30
tick(1)
assert(not ev.throne.channel and falls==before)
tick(4) ev.throne.general.hum.Health=0 tick(1) flush()
assert(ev.state=="won" and impacts==8 and not inv.ev)
assert(not request(a,start))
now+=601 assert(request(a,start))
ev=inv.ev
tick(25)
for _,f in ev.fronts do f.hp=0 end
tick(150) tick(1)
assert(ev.state=="lost" and not inv.ev)
L.sim={newReport=function()return {}end,push=noop}
S.pushTo=noop S.lifeResponse=noop
assert(not request(a,{mode="reply",choice="strike"}))
sessions[a].flags.invasion_won=true
assert(not request(a,{mode="reply",choice="invalid"}))
assert(request(a,{mode="reply",choice="shelter"}))
assert(not request(a,{mode="reply",choice="strike"}))
assert(sessions[a].flags.channelChoice=="shelter")
print("Channel 30 locked, invalid and repeated choices passed")
print("Siege: eligibility, friend rally, stale travel, wave order, rescue, 4 casts, cancellation, win/loss and pressure passed")
do
local folder={WaitForChild=function(t,k)return t[k]end}
local script={Parent=folder}
${['Enchants','WeaponsMore','WeaponBuffs','Weapons','WeaponLevels','Forge'].map(n=>'folder.'+n+'=(function()\n'+read('shared/Hunter/'+n)+'\nend)()').join('\n')}
local F,G=folder.Forge,folder.Weapons
local base=next(G.byId)
local id=G.gearId(base,1,false,{{id="keen",lv=5}})
local life={alive=true,money=1e9,gear={weapon=id},mats={crystals=99999,cores=table.create(6,999)}}
local view=F.weaponView(life,id,true)
assert(view.addOk)
local new,why=F.addEnchant(life,id,"swift","keen")
assert(new,why)
assert(life.money==1e9-view.add.money)
local _,_,_,list=G.parse(new)
assert(#list==1 and list[1].id=="swift" and list[1].lv==5)
assert(not F.addEnchant(life,new,"keen","missing"))
for i=2,5 do new=assert(F.upgrade(life,new)) end
assert(not F.upgrade(life,new))
new=assert(F.addEnchant(life,new,"vigor"))
assert(not F.addEnchant(life,new,"swift","vigor"))
local function star(w,id,proc)
    local life={gear={weapon=id}}
    local HW={weapons=function()return G end}
    local Enchants=folder.Enchants
    local event={FireClient=noop}
    local amount,m=100,mob()
    ${between(server('init'),'if not proc and m.model and m.model.PrimaryPart then\n                        local id=life.gear','local path=life.flags.raidPath')}
    return amount
end
local w={}
for i=1,4 do assert(star(w,new,false)==100) end
assert(star(w,new,true)==100)
assert(math.abs(star(w,new,false)-180)<.001)
assert(star(w,new,false)==100)
assert(star(w,id,false)==100 and w.starHits==0)
print("Starfall: direct hits, enchant scaling, proc exclusion and reset passed")
life.money=0
assert(not F.addEnchant(life,new,"keen","vigor") and life.gear.weapon==new)
print("Forge: full slots, level preservation, charges, stars, duplicate and funds checks passed")
end
`
const folder=fs.mkdtempSync(path.join(os.tmpdir(),'siege-'))
const f=path.join(folder,'check.luau')
try{fs.writeFileSync(f,test);cp.execFileSync('luau',[f],{stdio:'inherit'})}finally{fs.unlinkSync(f);fs.rmdirSync(folder)}