const fs=require('fs'),os=require('os'),path=require('path'),cp=require('child_process')
const read=p=>fs.readFileSync('src/'+p+'.luau','utf8').replaceAll('\r','')
const test=`
local now=100
local os={clock=function()return now end}
local function noop()end
local folder={WaitForChild=function(t,k)return t[k]end,FindFirstChild=function(t,k)return t[k]end}
local script={Parent=folder}
local function require(x)return x end
${['Enchants','WeaponsMore','WeaponBuffs','Weapons','Subclasses','SkillFilter','Abilities_Subclass','Abilities_Monarchs','Abilities'].map(n=>'folder.'+n+'=(function()\n'+read('shared/Hunter/'+n)+'\nend)()').join('\n')}
local A=folder.Abilities
local install=(function()
${read("server/HunterLive/CrownPaths")}
end)()
local tier=2
local U={subOf=function()return "blade_master" end,tierOf=function()return tier end,formOf=noop,inGate=noop,move_attrs=noop}
local life={flags={}}
local L={lifeOf=function()return life end,S={handlers={}},unsafe=noop,refresh=noop}
local R=install(L,U,folder.Subclasses,A)
function U.view(s)
 local v={tier=tier,title="Base"}
 R.view(v,s)
 return v
end
local p,s={},{}
local function pick(id)
 now+=20
 return L.S.handlers.hwMonarch(p,s,{path=id}).ok
end
assert(not pick("beastcaller"))
tier=3
assert(not pick("bogus"))
L.unsafe=function()return true end
assert(not pick("beastcaller"))
L.unsafe=noop
local paths=U.view(s).paths
assert(#paths==18,#paths)
for _,x in paths do
    assert(pick(x.id))
    assert(not L.S.handlers.hwMonarch(p,s,{path=x.id}).ok)
    local set={["@sub_blade_master"]=true,["@up3"]=true,["@selectedCrown"]=true,["@crown_"..x.id]=true}
    local bar=A.resolveBar("fighter",R.bar(s,life),set,6)
    for _,slot in A.SLOTS do
        local ab=A.byId[bar[slot]]
        assert(ab and ab.subclass==x.id and ab.ascendant,x.id.." "..slot.." "..tostring(bar[slot]))
    end
    for _,ab in A.visible("fighter",set) do if ab.ascendant then assert(ab.subclass==x.id) end end
    assert(A.usable(A.byId.mo_host_marching_host,"fighter",set,6)==(x.id=="beastcaller"))
end
assert(pick("beastcaller"))
R.bar(s,life).Q="test"
assert(pick("wildheart") and R.bar(s,life).Q~="test")
assert(pick("beastcaller") and R.bar(s,life).Q=="test")
assert(pick("original") and R.bar(s,life)==nil)
print("18 Monarch paths, 90 slots, combat lock, cooldown, switch and restore passed")
do
local mt={}
local function v(x,y,z)return setmetatable({X=x,Y=y,Z=z},mt) end
mt.__mul=function(a,k)return v(a.X*k,a.Y*k,a.Z*k)end
mt.__sub=function(a,b)return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
mt.__add=function(a,b)return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
function mt:Dot(b)return self.X*b.X+self.Y*b.Y+self.Z*b.Z end
function mt:Lerp(b,k)return self+(b-self)*k end
mt.__index=function(a,k)
 if k=="Magnitude" then return math.sqrt(a:Dot(a)) end
 if k=="Unit" then return a*(1/a.Magnitude) end
 return mt[k]
end
do
local Stories=(function()
${read('server/HunterLive/OffDuty')}
end)()
local root={Position=v(0,0,0)}
local marks={market_gate=v(26,0,0),plaza=v(100,0,0),hq_entrance=v(-80,0,0)}
local S={handlers={},pushTo=noop,lifeResponse=noop}
local rewards=0
Stories.install(S,{newReport=function()return {}end,push=noop},{marks=marks},function(s)return s end,function()return root end,{gain=function(_,n,r,c)assert(n==18 and r==4 and c==1) rewards+=1 end})
local player={}
for choice=1,2 do
    local life={flags={}}
    for id=1,2 do
        local function get(answer,n)return S.handlers.hwStories(player,life,{id=id,n=n,answer=answer})end
        for n=1,6 do
            root.Position=v(0,0,0)
            local row=get()
            assert(row.n==n and not row.here and not get(choice,n).ok)
            root.Position=row.point
            row=get()
            assert(not get(choice,n-1).ok)
            local answer=choice
            if row.length then
                assert(not get("999",n).ok)
                answer=if id==1 then "132" elseif n==4 then string.reverse(row.notes) else row.notes
            end
            local r=get(answer,n)
            assert(r.ok and r.note and r.done==(n==6))
        end
        assert(get().ending and get(1,6).ending)
    end
end
assert(rewards==4)
print("Two stories, four endings, cooking, music, range, stale and duplicate checks passed")
end
do
local player={Character={FindFirstChild=function()return true end}}
local root={Position=v(0,0,0),CFrame={RightVector=v(1,0,0),LookVector=v(0,0,1)}}
local castWalk={dungeon=123}
local castRoom,castCharacter=123,player.Character
local h,life,walking={Health=100},{flags={}},{[player]=castWalk}
local active,msg={},{}
local ab=folder.Abilities.byId.mo_host_vanguard_call
assert(ab.kind=="construct" and ab.army==3)
local pos,look,dmg=root.Position,v(0,0,1),100
local fx,v3t=noop,function(x)return x end
local function flat(x)return x.Unit end
function mt:Cross(b)return v(self.Y*b.Z-self.Z*b.Y,self.Z*b.X-self.X*b.Z,self.X*b.Y-self.Y*b.X)end
local Vector3={new=v,yAxis=v(0,1,0)}
local function m(id,x)return {dungeon=id,pos=v(x,0,6),def={size=1}} end
local Npcs={monsters={m(999,0),m(123,-3),m(123,0),m(123,3)}}
local function monsterPos(target)return target.pos end
local function clearDistance(_,_,d)return d end
local hits=0
local function hurt(t)assert(t.dungeon==123) hits+=1 end
${(()=>{const a=read('server/HunterLive/init');return a.slice(a.indexOf('local cfg = ab.construct or {}'),a.indexOf('table.insert(active, e)',a.indexOf('local cfg = ab.construct or {}'))+'table.insert(active, e)'.length)})()}
end
assert(#active==3)
for _,unit in active do unit:step(1) end
assert(hits==3 and active[1].focus~=active[2].focus)
castWalk.dungeon=nil
for _,unit in active do unit:step(3) assert(unit.untilT==3) end
assert(hits==3)
print("Summon formation, separate targeting, hit and dungeon exit checks passed")
end
local wall=false
local workspace={Spherecast=function() if wall then return {Normal=v(-1,0,0)} end end}
local play,pulse=noop,noop
local f={lv={VectorVelocity=v(0,0,0)}}
local meter,root,query={},{Position=v(0,0,0)},{}
local boost=false
local ch={GetAttribute=function()return boost end}
${(()=>{const a=read('client/Slipstream');return a.slice(a.indexOf('local charge='),a.indexOf('play("wind.burst"'))+a.slice(a.indexOf('f.glide=function'),a.lastIndexOf('\nend'))})()}
local function go(dir,n)
 for i=1,n do
    now+=1/60
    f.lv.VectorVelocity=f.glide(1/60,dir,80)
 end
 return f.lv.VectorVelocity.Magnitude
end
local run=v(80,0,0)
assert(go(run,90)>79)
boost=true
assert(go(run,60)>125)
assert(go(run,225)<90)
wall=true
assert(go(run,5)<.001)
wall=false
assert(go(v(0,0,0),280)<.01)
assert(go(run,60)>125)
assert(go(v(0,0,0),30)<.2)
print("Flight: acceleration, exhaustion, wall slide, recharge, boost and brake passed")
end
do
local result
local MonsterAI={start=function(_,id)result=id return true end}
local ctx={rand=function()return .2 end}
local m={veteran=5,hum={Health=40,MaxHealth=100},cds={}}
local function counter(dist)
    result=nil
    ${(()=>{const a=read('server/HunterLive/MonsterAI');return a.slice(a.indexOf('if m.veteran and not m.summoned'),a.indexOf('-- a special, if one is ready'))})()}
end
counter(5) assert(result==nil)
for i,dist in {6,20,45} do
    now+=14
    counter(dist) assert(result==({"stomp","quake","boulder"})[i])
    counter(dist) assert(result==nil)
end
print("Veteran close, mid, ranged attacks and cooldowns passed")
end
`
const folder=fs.mkdtempSync(path.join(os.tmpdir(),'paths-'))
const f=path.join(folder,'check.luau')
try{fs.writeFileSync(f,test);cp.execFileSync('luau',[f],{stdio:'inherit'})}finally{fs.unlinkSync(f);fs.rmdirSync(folder)}