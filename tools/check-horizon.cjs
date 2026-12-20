// Run from the repo root. Generates isolated Luau simulations without Studio or real saves.
const fs=require('fs'), os=require('os'), path=require('path'), cp=require('child_process')
const c='src/client/', h='src/server/HunterLive/'
const temp=fs.mkdtempSync(path.join(os.tmpdir(),'horizon-'))
const file=path.join(temp,'checks.luau')
const read=p=>fs.readFileSync(p=='checkHorizon.luau'?file:p,'utf8').replaceAll('\r','')
const write=(_,s)=>fs.writeFileSync(file,s)
const sim=`local mt={}
local function v(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},mt) end
mt.__add=function(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
mt.__sub=function(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
mt.__unm=function(a) return v(-a.X,-a.Y,-a.Z) end
mt.__mul=function(a,n) return v(a.X*n,a.Y*n,a.Z*n) end
function mt:Cross(b) return v(self.Y*b.Z-self.Z*b.Y,self.Z*b.X-self.X*b.Z,self.X*b.Y-self.Y*b.X) end
function mt:Dot(b) return self.X*b.X+self.Y*b.Y+self.Z*b.Z end
function mt:Lerp(b,t) return self+(b-self)*t end
mt.__index=function(a,k)
	if k=="Magnitude" then return math.sqrt(a:Dot(a)) end
	if k=="Unit" then return a*(1/a.Magnitude) end
	return mt[k]
end
local cf={}
local function matrix(p,r,u,z)
	return setmetatable({Position=p,R=r,U=u,B=z},cf)
end
local O,X,Y,Z=v(),v(1,0,0),v(0,1,0),v(0,0,1)
local function frame(x,y,z) return matrix(if type(x)=="table" then x else v(x,y,z),X,Y,Z) end
local function rot(a,b,c)
	local s,d=math.sin,math.cos
	return matrix(O,X,v(0,d(a),s(a)),v(0,-s(a),d(a)))*
		matrix(O,v(d(b),0,-s(b)),Y,v(s(b),0,d(b)))*
		matrix(O,v(d(c),s(c),0),v(-s(c),d(c),0),Z)
end
local function dir(a,b) return a.R*b.X+a.U*b.Y+a.B*b.Z end
cf.__mul=function(a,b)
	if b.X then return a.Position+dir(a,b) end
	return matrix(a.Position+dir(a,b.Position),dir(a,b.R),dir(a,b.U),dir(a,b.B))
end
cf.__index=cf
function cf:VectorToObjectSpace(b) return v(b:Dot(self.R),b:Dot(self.U),b:Dot(self.B)) end
function cf:ToEulerAnglesXYZ() return 0,0,math.atan2(self.R.Y,self.R.X) end
local Vector3,Vector2,Color3={new=v,zero=O},{new=v},{fromRGB=v,new=v}
local CFrame={new=frame,Angles=rot,identity=frame(),fromMatrix=matrix}
local Enum=setmetatable({},{__index=function() return setmetatable({},{__index=function(_,k)return k end}) end})
local NumberRange,NumberSequence,ColorSequence={new=v},{new=v},{new=v}
local Random={new=function(seed)
	local state=seed
	return {NextNumber=function(_,a,b)
		state=state*16807%2147483647
		local t=state/2147483647
		return if a then a+t*(b-a) else t end}
end}
local parts={}
local Instance={new=function(kind)
	local obj={kind=kind,SetAttribute=function(self,k,val) self[k]=val end,Destroy=function(self) self.dead=true end}
	if kind=="Part" or kind=="WedgePart" then table.insert(parts,obj) end
	return obj
end}

local UDim2={new=v,fromScale=v}
`
let ss=read('src/server/init.luau')
write('checkHorizon.luau',sim+`
Color3.fromHex=function() return v() end
Vector3.yAxis=v(0,1,0)
CFrame.lookAt=function(a,b)return frame(a)end
local render
local owns=false
local game={GetService=function()return {
    GetAttribute=function()return nil end,
    UserOwnsGamePassAsync=function(_,user,id)assert(id==75089933405510)return owns end,
    RenderStepped={Connect=function(_,cb) render=cb return {Disconnect=function()render=nil end}end}
} end}
local build=(function()
${read(h+'SaltwindIsland.luau')}
end)()
local island,city,host=build(O)
assert(city.places.Station and host.Parent==island and #parts<500)
print("Saltwind",#parts)
for _,p in parts do assert(p.Size.X>0 and p.Size.Y>0 and p.Size.Z>0) end
local wild=(function()
${read(h+'IslandWilds.luau')}
end)()
local mobs={}
local player={Character={GetPivot=function()return frame(O)end}}
local walk={[player]={}}
local count=0
local tick=wild({spawnMonster=function(rank,at,id)
    count+=1
    local m={model={PrimaryPart={Position=at}},hum={Health=10},def={},home=at}
    table.insert(mobs,m)
    return m
end,removeMonster=function(m)count-=1 end},{destination=function()return city end},walk,function()end)
tick(1) assert(count==2)
for n=2,10 do tick(n) end
assert(count==12)
mobs[1].hum.Health=0 tick(11) assert(count==11) tick(50) assert(count==12)
walk[player]=nil tick(51) assert(count==0)
print("Spawn, respawn and sleep passed")
local stage=(function()
${read(c+'UltimateStage.luau')}
end)()
local function part(p) p.Parent=true table.insert(parts,p) return p end
for _,name in {"fighter","assassin","ranger","healer","tanker","mage"} do
    for q=1,2 do
        table.clear(parts)
        stage({at=O,dir=Z,right=X,ground=function(a)return a end,pal={core=X,glow=Y},radius=15,me=true},{casterClass=name},{Z*14},.18,part,q)
        assert(#parts>4 and #parts<=24)
        for i=1,120 do if render then render(1/60) end end
        assert(not render)
        for _,p in parts do assert(p.Transparency>.99) end
    end
end
print("6 ultimates animated at both budgets")
local handlers={hello=function()return {ok=true} end}
local Crews={crewOf=function()end}
${ss.slice(ss.indexOf('local slotPassId='),ss.indexOf('function handlers.hello(player, session)'))}
local d={life={id=47,first='A',last='B',age=17,alive=true},hlProg=9}
local p={UserId=22}
local function ask(a) return handlers.characterSlots(p,{profile={Data=d}},a or {}) end
assert(#ask().rows==3 and not ask({slot=6}).ok)
owns=true
assert(#ask().rows==6 and ask({slot=6}).ok)
assert(not ask({slot=1,wipe='wrong'}).ok)
assert(not ask({slot=6,wipe='Empty'}).ok)
assert(ask({slot=1,wipe=ask().rows[1],lifeId='47'}).ok)
assert(not d.hunterSlots['1'] and not d.characterSlots['1'])
print("Pass gate, switching, active/stale protection and wipe passed")
`)

let cine=read(c+'Cinematics.luau')
let piece=(a,b)=>cine.slice(cine.indexOf(a),cine.indexOf(b,cine.indexOf(a)+1))
write("checkHorizon.luau",read('checkHorizon.luau')+`
local Cinematics={MAX={bossIntro=3,midBoss=2.2},mode=function()return "full"end}
local UP=Y
local LETTERS={"E","D","C","B","A","S"}
local function v3(p)return p end
local function flat(p)return v(p.X,0,p.Z).Unit end
local function nothing()return nil end
local rankOf=function(n)return n end
local ignoreList,bounds,modelNear,cast=nothing,nothing,nothing,nothing
local script={Parent={}}
Color3.fromHSV=v
local dance=(function()
${read(c+'BossDance.luau')}
end)()
local function require()return dance end
${piece('local function clearEye','Cinematics.clearEye =')}
${piece('local MOVES =','-- round a centre')}
${piece('local Plan = {}','-- the whole plan sped')}
${piece('local function bossLook','DIRECT.bossIntro =')}
local DIRECT={}
local function lerp(a,b,t)return a+(b-a)*t end
${piece('function MOVES.whip','function MOVES.hold')}
${piece('DIRECT.crownRise=','DIRECT.eventStart =')}
local book=(function()
${read('src/shared/Hunter/BossBook.luau')}
end)()
local count=0
for key,entry in book do
    if not (key:match("^ws_echo_") or key:match("^ws_tide_") or key:match("^ws_thorn_") or key:match("^ws_stone_")) then continue end
    local cam={cam=frame(0,8,0),camAhead=Z*20,camFov=70,root=true,alive=true,me=Z*2}
    local data={rank=6,at=Z*35,extent=v(20,30,20),center=v(0,15,35),siegeBoss=true,score={form=1,sign=1,hue=.67,variant=.3,arc=.4,script=entry[1]}}
    for _,kind in {"worldBoss","crownRise"} do
        local p=newPlan(kind)
        DIRECT[kind](data,cam,p)
        assert(#p.shots==3 and #p.cues>=2)
        for _,shot in p.shots do
            for _,t in {0,.5,1} do
                local eye,target=shot.move(t)
                assert(eye.X==eye.X and (eye-target).Magnitude>1)
            end
        end
    end
    count+=1
end
assert(count==24)
print("Crown skyline and 24 boss reveals passed")
for _,mid in {true,false} do
    local cam={cam=frame(0,8,0),camAhead=Z*20,camFov=70,root=true,alive=true,me=Z*2}
    local data={rank=6,at=Z*205,extent=v(11,18,11),center=v(0,9,205),score={form=1,sign=1,hue=.67,variant=.3,arc=.4,script="ABC"}}
    local p=newPlan("gate")
    bossLook(data,cam,p,mid)
    assert(#p.shots==3 and #p.cues==5)
    for _,shot in p.shots do
        local eye,target=shot.move(.5)
        assert(eye.X==eye.X and (eye-target).Magnitude>1)
    end
    cam.short=true
    local q=newPlan("gate")
    bossLook(data,cam,q,mid)
    assert(q.screenOnly)
end
print("Late body and short setting passed for both boss intro plans")
`)

try { cp.execFileSync("luau",[file],{stdio:"inherit"}) }
finally { fs.unlinkSync(file); fs.rmdirSync(temp) }
