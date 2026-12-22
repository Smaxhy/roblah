// Run with node tools/check-boss-sequences.cjs and luau on PATH.
// Exercise the server and client together outside Studio. Physics, replication,
// camera collision, audio and rendering still need a real play session.
const fs = require("node:fs")
const path = require("node:path")
const os = require("node:os")
const {spawnSync} = require("node:child_process")
const read = p => fs.readFileSync(path.join(__dirname, "..", "src", p+".luau"), "utf8")
const wrap = body => "(function()\n"+body+"\nend)()"
const hunter = "server/HunterLive/"
const game = "shared/Games/BitLeveling/"
const roster = read(hunter+"WorldBoss").split("WorldBoss.RAID_TAKE")[0]
const ids = [...roster.matchAll(/\{\s*id\s*=\s*"(\w+)"/g)].map(m=>m[1])
if (!ids.length) throw Error("World boss roster missing")
const script = [
String.raw`local mt={}
local function v(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0,R=x,G=y,B=z},mt) end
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
	local obj={GetDescendants=function()return {}end,IsA=function(self,t)return kind==t end,kind=kind,SetAttribute=function(self,k,val) self[k]=val end,Destroy=function(self) self.dead=true end}
	if kind=="Part" or kind=="WedgePart" then table.insert(parts,obj) end
	return obj
end}

local UDim2={new=v,fromScale=v,fromOffset=v}

mt.__div=function(a,b)return a*(1/b)end
function cf:PointToObjectSpace(b)return self:VectorToObjectSpace(b-self.Position)end
local script={}
local UDim={new=v}
local BrickColor={new=v}
local game={}
local workspace={GetServerTimeNow=os.clock}
local queue={}
local task={delay=function(t,fn,i) table.insert(queue,{t,fn,i}) end}
`,
  "local score="+wrap(read(hunter+"EncounterScore").replace(/local book=require.*/,()=> "local book="+wrap(read("shared/Hunter/BossBook")))),
  "local keys={"+ids.map(id=>JSON.stringify(id)).join(",")+"}",
  "local types="+wrap(read(game+"DungeonTypes")),
  "local scenes="+wrap(read(game+"BossScenes").replaceAll('require(script.Parent:WaitForChild("DungeonTypes"))','types')),
  'for key in scenes.bosses do if not table.find(keys,key) then table.insert(keys,key) end end',
  "local dance="+wrap(read("client/BossDance")),
String.raw`Vector3.yAxis=Y
local routes={}
local total=0
for seq,route in dance.routes do
    assert(not routes[route],route)
    routes[route]=true
    total+=1
    local actor={GetAttribute=function()return nil end}
    local plan={subject=actor}
    dance.direct(plan,seq,O,X,15,Y)
    for beat=1,3 do
        for _,k in {0,.23,.5,.84,1} do
            plan.stage(beat,k)
            assert(#plan.props==12)
            for _,part in plan.props do
                assert(part.Size.X>0 and part.Size.Y>0 and part.Size.Z>0)
                assert(part.CFrame.Position.Magnitude<45)
                assert(part.Transparency>=0 and part.Transparency<=1)
            end
        end
    end
    plan.stage(2,.45)
    local moved=0
    dance.motion(actor,{},function()moved+=1 end,10)
    assert(moved>0)
    for _,clean in plan.cleanup do clean() end
    assert(plan.props[1].Parent.dead)
    dance.motion(actor,{},function()error("pose after skip")end,10)
end
assert(total==375)
print("Scene geometry, actor timing and skip cleanup",total)
local found={}
for _,theme in types.list do table.insert(keys,"mid_"..theme.id) end
local seen={}
for _,id in keys do
 local model=Instance.new("Model")
 local p=score.bind(model,id,"ice",6)
 assert(score.book[id],id)
 local alt=score.encore(p)
 if alt.reprise then
    assert(alt.script~=p.script and dance.routes[alt.script] and #alt.hints==3)
    local hits={}
    score.cast(alt,O,Z*25,Z,function(shape,at,o,t)
        assert(t>=1 and at.Magnitude<150)
        hits[o.struck]=true
    end)
    local n=0 for _ in hits do n+=1 end assert(n==3)
 end
 assert(p.hints and #p.hints==3,id)
 assert(not found[p.script],id)
 found[p.script]=true
 assert(dance.hint(p.script) and dance.routes[p.script])
 local n=0
 local stub={shot=function(_,t,move) n+=1 assert(t>0) end}
 dance.shots(stub,{dolly=function(a,b,c,d) assert((b-d).Magnitude>1) end},p.script,O,Z,X,16,28,X,Y,70,2.4,function(_,p)return p end)
 assert(n==3)
 function model:GetAttribute(key) return self[key] end
 model.Overture=0
 for j=1,3 do
    local i=0
    dance.motion(model,{},function() i+=1 end,(j-.5)*.67)
    assert(i>=10)
 end
 local count=0
 assert(not seen[p.variant],id) seen[p.variant]=true
 score.cast(p,O,Z*25,Z,function(shape,at,opts,t)
  count+=1
  assert(t>1 and t<3.5 and at.Magnitude<150)
  if shape=="line" then assert(math.abs(opts.dir.Magnitude-1)<.001) end
 end)
 assert(count>=3)
 local calls=0
 function stub:at(t,fn) assert(t>0 and t<2.4) fn() end
 dance.cues(stub,p,O,X,15,Y,2.4,function(path,what,pt)
    assert(path=="CombatFx" and pt)
    calls+=1
 end,function(id,at)assert(id and at)end)
 assert(calls>=6)
 local emitted={}
 local function fire(shape,at,opts,delay)
    assert(opts.beat and opts.struck and delay==p.speed)
    table.insert(emitted,opts)
 end
 queue={}
 score.perform(p,O,Z*25,Z,function()return Z*20,X*3,X*32 end,fire)
 assert(#queue==2)
 for _,t in queue do t[2](t[3]) end
 assert(#emitted==count)
 local groups={}
 for _,o in emitted do groups[o.struck]=true end
 local n=0 for _ in groups do n+=1 end
 assert(n==3)
 queue={}
 score.perform(p,O,Z*25,Z,function()return nil end,function() error("attack after death") end)
 for _,t in queue do t[2](t[3]) end
end
print("Unique boss profiles tested",#keys)`
].join("\n")
const dir = fs.mkdtempSync(path.join(os.tmpdir(), "hunter-sequences-"))
const file = path.join(dir,"check.luau")
try {
  fs.writeFileSync(file,script)
  const run=spawnSync("luau",[file],{stdio:"inherit"})
  if(run.error) throw run.error
  process.exitCode=run.status ?? 1
} finally {
  if(fs.existsSync(file)) fs.unlinkSync(file)
  fs.rmdirSync(dir)
}
