// Exercise the actual server prompts, answer windows and payout without live services.
const fs=require('fs'),os=require('os'),path=require('path'),cp=require('child_process')
const src=fs.readFileSync('src/server/HunterLive/NightCrossing.luau','utf8')
const test=`
local now=0
local os={clock=function()return now end}
local mt={}
local function v(x,y,z)return setmetatable({X=x,Y=y,Z=z},mt)end
mt.__add=function(a,b)return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
mt.__sub=function(a,b)return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
mt.__index=function(a,k) if k=="Magnitude" then return math.sqrt(a.X^2+a.Y^2+a.Z^2)end end
local Vector3={new=v}
local Color3={fromRGB=v}
local Enum={Material={},PartType={}}
local triggers={}
local Instance={new=function(kind)
    local obj={}
    obj.Triggered={Connect=function(_,cb)triggers[obj.ObjectText]={fn=cb,obj=obj} end}
    return obj
end}
local start=(function()
${src}
end)()
local L={Map={routes={{id="Saltwind",center=v(0,0,0),places={}}}},S={sessions={},lifeResponse=function()return {} end,pushTo=function()end},
world={},event={},walking={},sim={newReport=function()return {}end,push=function()end},
Forge={gain=function(life,n,r)life.paid+=n if r then life.core+=1 end end},lifeOf=function(s)return s end}
local function player(done)
    local p={Parent=true,Character={PrimaryPart={Position=v(0,6,395)},FindFirstChildOfClass=function()return {Health=100}end}}
    L.S.sessions[p]={flags={ws_isle_end=done},paid=0,core=0}
    L.walking[p]={}
    return p
end
local a,b,c=player(true),player(false),player(false)
local signals={}
function L.event:FireClient(p,msg)
    local d=msg.crossing
    p.last=d.mode
    if p==a then
        if d.mode=="cue" then table.insert(signals,d.index) end
        if d.mode=="mistake" or d.mode=="sail" then signals={} end
    end
end
local step=start(L)
local function advance(t)now+=t step(now)end
local function hit(p,key)
    local trigger=triggers[key]
    p.Character.PrimaryPart.Position=trigger.obj.Parent.Position
    trigger.fn(p)
end
local open="Channel 30 • 1–6 players"
local bells={"Moon","Sun","Star"}
hit(b,open) assert(b.last=="note")
hit(a,open) hit(b,open) hit(c,open)
c.Character.PrimaryPart.Position=v(99,0,0)
advance(13) assert(c.last=="clear")
local function listen(i)
    for _=1,12 do
        if a.last=="answer" then break end
        advance(1.3)
    end
    assert(a.last=="answer" and #signals==i+2)
end
local function play(solo)
    for round=1,3 do
        listen(round)
        local seq=table.clone(signals)
        for k=1,#seq do
            local p=if not solo and k==2 then b else a
            local key=bells[seq[if round==3 then #seq+1-k else k]]
            advance(.55)
            hit(p,key)
            hit(p,key)
        end
        if round<3 then assert(a.last=="sail") advance(3) end
    end
    assert(a.last=="win")
end
listen(1)
a.Character.PrimaryPart.Position=v(99,0,0)
triggers[bells[signals[1]]].fn(a)
assert(a.last=="answer")
hit(a,bells[signals[1]%3+1]) assert(a.last=="mistake")
play(false)
assert(L.S.sessions[a].paid==24 and L.S.sessions[b].paid==24 and L.S.sessions[c].paid==0)
hit(a,open) assert(a.last=="note")
advance(31) signals={} hit(a,open) advance(13) play(true)
assert(L.S.sessions[a].paid==28 and L.S.sessions[a].core==1)
advance(31) signals={} hit(a,open) advance(13)
for i=1,3 do listen(1) hit(a,bells[signals[1]%3+1]) end
assert(a.last=="lost")
advance(9) signals={} hit(a,open) advance(13) listen(1) advance(50)
assert(a.last=="lost" and L.S.sessions[a].paid==28)
print("Crossing: solo, co-op, eligibility, range, mistakes, reverse, timeouts, cooldown, payout passed")
`
const folder=fs.mkdtempSync(path.join(os.tmpdir(),'crossing-'))
const f=path.join(folder,'check.luau')
try{fs.writeFileSync(f,test);cp.execFileSync('luau',[f],{stdio:'inherit'})}finally{fs.unlinkSync(f);fs.rmdirSync(folder)}
