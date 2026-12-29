const fs=require('node:fs'),cp=require('node:child_process'),os=require('node:os'),path=require('node:path')
const read=p=>fs.readFileSync(path.join(__dirname,p),'utf8').replaceAll('\r','')
const m=read('../src/client/Movement.luau'),s=read('../src/client/Slipstream.luau'),t=read('check-reign.cjs')
const code=`
${t.slice(t.indexOf('local mt={}'),t.indexOf('\ndo\n',t.indexOf('return mt[k]')))}
local Movement,Vector3={},{new=v}
${m.slice(m.indexOf('function Movement.intent'),m.indexOf('function Movement.start'))}

${m.slice(m.indexOf("local function canFly"),m.indexOf("local function land()")).replace(": Model?","")}
local chTest={HunterLive=true,CanFly=true,GetAttribute=function(self,key)return self[key]end}
assert(canFly(chTest))
for _,key in {"Arena","Dungeon","InGate"} do
    chTest[key]=true
    assert(not canFly(chTest))
    chTest[key]=nil
end
chTest.CanFly=false
assert(not canFly(chTest))
local function restart(level,elapsed,cooling)
    local f,ch={},{}
    local battery={[ch]={level=level,at=0,cooling=cooling}}
    local os={clock=function()return elapsed end}
    ${s.slice(s.indexOf("local saved=battery"),s.indexOf("local last=0"))}
    return charge,cooling
end
local level,locked=restart(.1,1,true)
assert(locked and math.abs(level-.26)<.001)
local full,cold=restart(.1,8,true)
assert(full==1 and not cold)
print("Flight: dungeon, arena, permission loss and boost retention passed")
local aim=v(.6,.8,0)
local run=v(1,0,0)
local side=v(0,0,1)
assert(Movement.intent(run,aim,0,80).Y>60)
assert(Movement.intent(run*(-1),aim,0,80).Y==0)
assert(Movement.intent(side,aim,0,80).Z==80)
assert(Movement.intent(run,aim,-1,80).Y< -50)
assert(Movement.intent(run*(-1),aim,1,80).Y>50)
assert(Movement.intent(run*.5,aim,0,80).Magnitude<40.01)
local noop=function()end
${t.slice(t.indexOf('local wall=false'),t.indexOf('$'+'{(()=>{const a=read(\'client/Slipstream'))}
${s.slice(s.indexOf('local charge='),s.indexOf('play("wind.burst"'))}
${s.slice(s.indexOf('f.glide=function'),s.lastIndexOf('\nend'))}
for _,hz in {20,30,60,144} do
    f.boost=true
    for i=1,hz do f.lv.VectorVelocity=f.glide(1/hz,run*80,80) end
    assert(f.lv.VectorVelocity.Magnitude>125)
    f.braking=true
    for i=1,math.ceil(hz*.22) do f.lv.VectorVelocity=f.glide(1/hz,run*0,80) end
    assert(f.lv.VectorVelocity.Magnitude<1)
    f.braking=false
    f.landing=true
    local y=320
    for i=1,hz*10 do
        f.lv.VectorVelocity=f.glide(1/hz,v(0,Movement.descent(y,80),0),80)
        assert(not f.surge)
        y+=f.lv.VectorVelocity.Y/hz
        if y<=3.75 then break end
    end
    assert(y>3 and y<=3.75 and math.abs(f.lv.VectorVelocity.Y)<6)
    f.landing=false
end
print("Flight: pitch, strafe, analog speed, climb, dive, touch boost, braking and descent passed at 20-144 Hz")
`
const dir=fs.mkdtempSync(path.join(os.tmpdir(),'flight-')),file=path.join(dir,'checks.luau')
try{fs.writeFileSync(file,code);cp.execFileSync('luau',[file],{stdio:'inherit'})}
finally{fs.unlinkSync(file);fs.rmdirSync(dir)}
