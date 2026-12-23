// Run from the repo root with Node and Luau on PATH. Uses local source, no place or account.
const fs=require('fs'), path=require('path'), {execFileSync}=require('child_process')
const h="src/server/HunterLive/"
const read=p=>fs.readFileSync(p,"utf8").replaceAll("\r","")
const mock=`
local mt={}
local function v(x,y,z)return setmetatable({X=x,Y=y,Z=z},mt)end
mt.__add=function(a,b)return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
mt.__sub=function(a,b)return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
mt.__mul=function(a,n)return v(a.X*n,a.Y*n,a.Z*n)end
mt.__index=function(a,k) if k=="Magnitude" then return math.sqrt(a.X^2+a.Y^2+a.Z^2) end end
local O,X,Y=v(0,0,0),v(1,0,0),v(0,1,0)
local Vector3={new=v}
local Color3={fromRGB=v}
local Enum={Material={Neon=1}}
`
const dir=fs.mkdtempSync(path.join(require('os').tmpdir(),'citadel-'))
function write(name,s){
 const file=path.join(dir,name)
 fs.writeFileSync(file,s)
 try{execFileSync('luau',[file],{stdio:'inherit'})}finally{fs.unlinkSync(file)}
}
try {
let names="Enchants WeaponsMore WeaponBuffs Weapons WeaponGrips WeaponLevels Forge Subclasses SkillFilter Abilities_Classes Abilities_Ranks Abilities_Weapons Abilities_Subclass Abilities_More Abilities_Monarchs Abilities_Techniques MonarchMoves TechniqueMoves Abilities".split(" ")
let qa=mock+'local mods={}\nlocal script={Parent={WaitForChild=function(_,k) return k end,FindFirstChild=function(_,k) if mods[k] then return k end end}}\nlocal function require(k) return assert(mods[k],k) end\n'
for(let m of names){let p='src/shared/Hunter/'+m+'.luau';if(fs.existsSync(p))qa+='mods.'+m+'=(function()\n'+read(p)+'\nend)()\n'}
for(let m of ['Surge','Tide'])qa+='local '+m+'=(function()\n'+read(h+m+'.luau')+'\nend)()\n'
let cards=read("src/shared/Games/BitLeveling/Events/Arc_Childhood.luau")
qa+='local out={}\n'+cards.slice(cards.indexOf('-- The bell can'),cards.lastIndexOf('return out'))+"local A=require(\"Abilities\")\nlocal problems=A.problems()\nassert(#problems==0,problems[1])\nfor _,id in {\"breakers_edge\",\"undertow_bell\",\"last_passenger\",\"gull_wing\",\"harbour_oath\",\"lantern_fleet\"} do\n local ab=A.byId[id]\n assert(ab and ab.slot==\"G\" and ab.tier==5 and A.usable(ab,ab.class,{},5),id)\n assert(not A.usable(ab,ab.class,{},4))\n assert(not A.usable(ab,ab.class,{[\"@levelGate\"]=true},5))\n assert(A.usable(ab,ab.class,{[\"@levelGate\"]=true,[\"@level12\"]=true},5))\n local w={}\n local step=function(slot,time,hit) return Surge.step(w,ab.class,slot,time,hit) end\n step(\"Q\",0,false) assert(not w.surge)\n step(\"Q\",0,true) step(\"Q\",1,true) assert(not step(\"G\",2))\n step(\"R\",3,true) assert(step(\"G\",4)) assert(not step(\"G\",5))\n step(\"Q\",6,true) step(\"T\",7,true) assert(not step(\"G\",27))\n step(\"R\",28,true) step(\"E\",29,true) w.dungeon=\"other\" assert(not step(\"G\",30))\n step(\"E\",31,true) step(\"T\",43,true) assert(not step(\"G\",44))\n print(id,ab.mana,ab.cd)\nend\nlocal events={}\nfor _,e in out do events[e.id]=e end\nassert(events.tide_tin.always and events.tide_tin.weight>0 and events.tide_tin.when.minAge==3)\nlocal n=0\nlocal function visit(id,f,year)\n local e=assert(events[id])\n for _,c in e.choices do\n  local flags=table.clone(f)\n  for _,flag in c.result.setFlags do flags[flag]=true end\n  local s=c.result.schedule\n  if s then visit(s.event,flags,year+s.inYears)\n  else\n   assert(year==9)\n   n+=1\n   local l={flags=flags,age=17,scheduled={}}\n   local town={id=\"Busan\",places={Overlook=O}}\n   local island={id=\"Jeju\",places={Orchard=O,Beacon=X*80}}\n   assert(not Tide.act(l,Tide.view(l,town,Y*10),\"Overlook\"))\n   assert(Tide.act(l,Tide.view(l,town,O),\"Overlook\"))\n   assert(not Tide.act(l,Tide.view(l,town,O),\"Overlook\"))\n   assert(Tide.act(l,Tide.view(l,island,O),\"Orchard\"))\n   local step=Tide.view(l,island,X*80)\n   assert(not Tide.act(l,step,\"Beacon\",\"other\"))\n   assert(Tide.act(l,step,\"Beacon\",step.rope))\n   assert(not Tide.act(l,Tide.view(l,island,X*80),\"Beacon\",step.rope))\n   assert(l.mats.crystals==3 and #l.scheduled==1 and events[l.scheduled[1].event] and l.scheduled[1].age==18)\n  end\n end\nend\nvisit(\"tide_tin\",{},3)\nassert(n==8)\nprint(\"Eight story paths, map proximity, reward and six surge classes passed\")\n"

write('citadelTest.luau',qa+"\nlocal Forge=mods.Forge\nlocal Weapons=mods.Weapons\nlocal list=Weapons.gearList()\nlocal count=0\nlocal gear={vest={slot=\"armor\",name=\"Vest\"}}\nfor _,row in list do\n local base,stars,shiny=Weapons.parse(row.id)\n assert(base and stars<=5,row.id)\n gear[row.id]=row\n count+=1\nend\nForge.installGear({gear=gear})\nlocal life={alive=true,gear={weapon=list[1].id,armor=\"vest\"},flags={},money=1e10,mats={crystals=1000000,cores={200,200,200,200,200,200}},stash={}}\nfor i=1,4 do\n local id,err=Forge.upgrade(life,life.gear.weapon)\n assert(id,err)\n assert(gear[id])\n local _,stars=Weapons.parse(id)\n assert(stars==i+1)\nend\nassert(not Forge.upgrade(life,life.gear.weapon))\nfor _,key in {\"undertow\",\"reprise\",\"vigor\",\"keen\",\"leech\"} do\n local id,err=Forge.addEnchant(life,life.gear.weapon,key)\n assert(id,err)\n assert(gear[id])\nend\nassert(not Forge.addEnchant(life,life.gear.weapon,\"thorns\"))\nlocal info=Forge.view(life)\nassert(info.weapons[1].stars==5)\nfor _,r in Forge.armorView(life,gear).rows do\n for n=0,4 do\n  local a={gear=\"vest\",ward=r.key,level=n}\n  assert(Forge.inscribe(life,gear,a))\n  assert(not Forge.inscribe(life,gear,a))\n end\n assert(Forge.ward(life,r.key)==5)\nend\nlife.gear.armor=nil\nassert(Forge.ward(life,\"eye\")==0)\nprint(\"Forge passed\",count,\"weapons, five stars, 5 enchants, 30 armour ranks and stale requests\")\n")
let snippet=(file,start,end)=>{let s=read(h+file+'.luau').replaceAll('\r',''),i=s.indexOf(start),j=s.indexOf(end,i+start.length);if(i<0||j<0)throw Error(start);return s.slice(i,j)}
let check=mock+`
local sim={}
local HW={playerRank=function(_,l)return l end}
local function standing(i) return i.players end
`+snippet('Dungeon','local function playersIn(inst','D.raidScale = raidScale')+`
local function hp(inst)
 local m={hum={MaxHealth=raidScale(inst)}}
 local BOSS_HP=12
 local players=playersIn(inst)
 local story=false
 `+snippet('Dungeon','local hpScale=1+.6','m.hum.MaxHealth = hp')+`
 return hp
end
for i=1,6 do
 for host=1,6 do
 local inst={raid=true,rank=i,hostLife=host,players={"in"}}
 local base=hp(inst)
 for j=2,8 do
  table.insert(inst.players,"in")
  assert(math.abs(hp(inst)/base-(2+.6*(j-2)))<.00001)
 end
 end
end
print("252 party scaling checks")
local function testWar(now,side,a,b)
 local war={points={{},{},{}},relayStart=0,score={a=0,b=0}}
 for _,p in war.points do p.owner=side end
 local presence=table.create(3,{a=a,b=b})
 local GW={other=function(s) return if s=="a" then "b" else "a" end,RULES={holdScore=1}}
 local dt=1
 `+snippet('GuildWars','local active=1+math.floor((now-war.relayStart)','if #evs > 0 then')+`
 return war.beacon,war.score[side]
end
for i=0,8 do
 local t=i*25
 local k,bonus=testWar(t,"a",2,0)
 assert(k==1+i%3 and bonus==1)
 assert(select(2,testWar(t,"b",1,1))==0)
 assert(select(2,testWar(t,"b",0,0))==0)
 assert(select(2,testWar(t,"b",0,1))==1)
end
print("36 war rotation and contest checks")
local function checkMaster(r,roll)
 local GW={masterRank=function()return 3 end,STRENGTH={mid={masterStrength=1}},news=function() end}
 local function topRank()return r end
 local function news()end
 local math={random=function()return roll end}
 local spawned
 local function spawnFoe(w,s) spawned=s return {model={SetAttribute=function() end}} end
 `+snippet('GuildWars','local function master(war','-- TWO PLAYER GUILDS')+`
 local w={id=1,field=O,fieldName="place",b={guild={id="g",short="a"}}}
 master(w)
 return spawned
end
assert(checkMaster(5,1).strength==3.2 and checkMaster(6,1).rank==6 and checkMaster(4,1).rank==3 and checkMaster(6,2).rank==3)
print("Rogue and regular master checks")
local now=1
local os={clock=function()return now end}
local function noop()end
local P={PlayerRemoving={Connect=noop},GetPlayers=function()return {} end}
local game={GetService=function()return P end}
local start=(function()
`+read(h+'Residences.luau')+`
end)()
local pos=O
local p={Character={GetPivot=function()return {Position=pos} end}}
local life={flags={},alive=true,money=170}
local session={profile={Data={life=life}}}
local S={handlers={},sessions={[p]=session},sim={newReport=function()return {} end,push=noop},lifeResponse=noop,pushTo=noop}
local map={home=O,destination=function(v) if v.X==200 then return {places={Home=X*200}} end end}
start(S,map,{}, {[p]={}},function()return true end)
local function call(op)
 now+=1
 return S.handlers.hwGuildHome(p,session,{op=op,id=1})
end
assert(not call("base").ok)
assert(call("create").leader)
assert(not call("tower").ok)
pos=X*50
assert(not call("base").ok)
pos=X*200
assert(call("base").lodge)
assert(not call("base").ok)
assert(call("tower").tower and life.money==5)
assert(not call("tower").ok and life.money==5)
print("Guild property checks")
`
write("citadelExtras.luau",check)
let rogueCheck=mock+`
local os={clock=function()return 0 end}
local math={random=function() return 1 end,floor=math.floor,max=math.max}
local join
local Instance={new=function(kind) return {Triggered={Connect=function(_,fn)join=fn end},Destroy=function()end} end}
local create=(function()
`+read(h+'RogueHunt.luau')+`
end)()
local npc,opts,amount,removed=nil,nil,0,0
local function spawn(s,at,o)
 opts=o
 npc={hum={Health=10,MaxHealth=10},model={Parent=true},guard=function(m,d,c,l)return if o.hurtBy(l) then d else 0 end}
 return npc
end
local p={Character={PrimaryPart={Position=O},FindFirstChildOfClass=function()return {Health=100}end}}
local l={alive=true,rank=4}
local function arc()return {arc="jeju",ops={stage=2},places={["Cape light"]=O}}end
local run=arc()
local step=create({walking={[p]={}},run=function()return run end,Map={},S={sessions={[p]=l},lifeResponse=function()return {}end,pushTo=function()end},lifeOf=function(s)return s end,rankOf=function(s)return s.rank end,npc={spawn=spawn,remove=function()removed+=1 end},Forge={gain=function(_,n)amount+=n end},sim={newReport=function()return {}end,push=function()end},toast=function()end})
step(181)
assert(not npc)
l.rank=5
step(362)
assert(npc and not opts.only("player",p))
p.Character.PrimaryPart.Position=X*20
join(p)
assert(not opts.only("player",p))
p.Character.PrimaryPart.Position=O
join(p)
assert(opts.only("player",p) and npc.guard(npc,5,false,l)==5)
assert(npc.guard(npc,5,false,{})==0)
npc.hum.Health=0
step(364)
opts.onDeath()
assert(amount==30)
step(965)
run=arc()
step(966)
join(p)
step(1266)
assert(removed==1 and amount==30)
print("Rogue event rank, opt-in, distance, expiry, payout and duplicate protection passed")
`
write('rogueTest.luau',rogueCheck)
const bpath="../../shared/Engine/Battle"
const joins=`
local sim={pack={hunterWorld=true}}
local Battle={def=function()return {hp=100} end,turnsHp=function(_,hp)return hp end}
local RECOVERS,MAX_FIGHTERS=2,4
local function addLog()end
`+snippet(bpath,"local function fighterOf","local function active")+snippet(bpath,"local function newFighter","-- (raid mode) a stage")+snippet(bpath,"function Battle.join","-- the clash spec of a strike")+`
local host={id=1,battle={fighters={{key="1"}},hp=100,maxHp=100}}
for i=2,8 do
 assert(Battle.join(sim,host,{id=i}))
 assert(host.battle.maxHp==200+(i-2)*60)
end
assert(not Battle.join(sim,host,{id=9}))
`+snippet("Dungeon","local function playersIn(inst","-- (the owner's raid scaling")+`
local inst={players={"in"},boss={scaledPlayers=1,m={hum={Health=50,MaxHealth=100}}}}
local function update()
`+snippet("Dungeon","-- A late arrival scales","inst.ever = inst.ever")+`
end
for i=2,8 do
 inst.players[i]="in"
 update()
 local h=inst.boss.m.hum
 assert(math.abs(h.MaxHealth-(200+(i-2)*60))<.001 and h.Health==.5*h.MaxHealth)
 local before=h.Health
 inst.players[i]="out"
 update()
 inst.players[i]="in"
 update()
 assert(h.Health==before)
end
print("Eight-player join, ninth refusal, late scaling and re-entry checks passed")
`
write("eightTest.luau",joins)

const plates=snippet('../../shared/Games/BitLeveling/Gear','-- Paired Gate sets','local weaponItems')
const hits=snippet('Arena','if not inst.blood then\n\t\t\tlocal _,aroot','if (proxy.exposedUntil')
write("combat.luau",mock+`
local list={}
local Weapons={GRADES={"E","D","C","B","A","S"}}
`+plates+`
assert(#list==12)
local seen={}
for _,a in list do
 assert(not seen[a.id] and a.slot=="armor" and a.toughness>.6 and a.toughness<1)
 seen[a.id]=true
end
local function attack(ax,dx,blood)
 local inst={center=O,blood=blood}
 local root={Position=X*dx}
 local attacker=true
 local function humOf(p) return {},{Position=X*ax} end
 local dmg=1
 `+hits+`
 return dmg
end
assert(attack(7,16,false)==1.18 and attack(15,17,false)==1 and attack(7,11,false)==1 and attack(7,15,true)==1)
print("12 armour definitions and friendly ring control checks passed")
`)
}finally{fs.rmdirSync(dir)}
