// Run from repository root with node and luau on PATH.
// Real chapter, condition and arc director code. Model each possible encounter outcome.
const fs=require('fs'),os=require('os'),path=require('path'),cp=require('child_process')
const src=n=>fs.readFileSync('src/shared/'+n+'.luau','utf8').replaceAll('\r','')
const game=n=>src('Games/BitLeveling/'+n)
const pack=(name,s)=>'local '+name+'=(function()\n'+s+'\nend)()\n'
let code=pack('Rng',src('Engine/Rng'))+pack('Util',src('Engine/Util'))+
pack('Conditions',src('Engine/Conditions').replace(/^local \w+ = require.*$/gm,''))+
pack('K',game('Events/Npc_Kit').replace(/local Roster = require.*/,'local Roster={}').replace(/local HW = require.*/,'local HW={foe=function() return {coins=2,base=10,coinPower=4} end}'))+
pack('C',game('Events/Chapter_Kit').replace(/local K = require.*/,''))+
['Island','Crowns'].map(n=>pack(n,game('Events/WS_'+n).replace(/^local [CK] = require.*$/gm,''))).join('')+
pack('WS',game('WorldStory').replace(/local Root = script[\s\S]*?local WS =/,'local WS =').replace(/local HW = require.*/,'local HW={addNews=function()end}').replace(/local Party = require.*/,'local Party={}').replace(/local W = require.*/,'local W={chronicle={}}'))+
pack('bosses',game('Bosses_World'))+pack('gates',game('WorldStoryDungeons'))+
`
local events={}
local by={}
for _,list in {Island,Crowns} do
 for _,e in list do
    assert(not by[e.id],e.id)
    by[e.id]=e table.insert(events,e)
    for _,c in e.choices do
        if c.story then assert(gates[c.story] and bosses[c.battle],e.id) end
    end
 end
end
local api=WS.install({events=events,traits={},story={}})
local function newLife(rank)
    local l={id=4,year=21,age=24,alive=true,history={},flags={},queue={},scheduled={},traits={},stats={},form="human"}
    if rank>0 then l.form=K.HUNTERS[rank] l.flags.licensed=true end
    local ws=api.state(l)
    ws.dealt=true ws.invAt=21 ws.farAt=21
    return l
end
local clues={}
for _,tid in {"locket","licence","letter","mark","compass"} do
 local l=newLife(4)
 l.flags["ot_t_"..tid]=true
 local ctx={}
 api.fillTokens({},l,ctx)
 assert(ctx.firstSignal and not clues[ctx.firstSignal])
 clues[ctx.firstSignal]=true
 for _,key in {"firstSignal","network","shelterClue","lastBell"} do assert(WS.TOKENS[key] and ctx[key]) end
 l.flags.ws_rollcall=true
 api.fillTokens({},l,ctx)
 assert(ctx.lastBell:find("footprints"))
end
print("Five childhood callbacks and the roll call passed")
local paths=0
local function play(l,arc,mode,correct,action,success,old)
    local ws=l.ws
    local prefix="ws_"..arc.."_"
    ws[arc.."Y"]=21
    if old then
        ws[arc]={done=true,n=4,due=22}
        l.flags[prefix.."on"]=true
    end
    api.year({},l,{})
    local id=table.remove(l.scheduled,1).event
    if old then assert(id:find("_signal"),id) end
    local len=0
    while id do
        len+=1 assert(len<=6,id)
        local e=by[id]
        assert(api.fits(l,id),id)
        l.history[id]=1
        local i=if mode==1 then 1 else #e.choices
        if id:find("_signal") then
            local clue=tonumber(id:sub(-1))
            i=if correct then clue else 3-clue
        elseif id:find("_hunt_") or id:find("_risk_") then
            assert((id:find("_hunt_")~=nil)==correct,id)
            i=math.min(action,#e.choices)
        end
        local choice=e.choices[i]
        local result=choice.result or (if success then choice.win else choice.lose)
        assert(result,id)
        for _,flag in result.setFlags or {} do l.flags[flag]=true end
        api.afterChoice({},l,e,choice,{})
        id=table.remove(l.queue,1)
    end
    assert(l.flags[prefix.."end"] and ws[arc].done,arc)
    assert((l.flags[prefix.."sealed"] or false)~=(l.flags[prefix.."blackout"] or false))
    assert(not l.flags[prefix.."sealed"] or (if arc=="isle" then l.flags.ws_compass or l.flags.ws_jacket else l.flags.ws_second or l.flags.ws_dial))
    paths+=1
end
for r=0,6 do for m=1,2 do for _,correct in {true,false} do for a=1,4 do for _,win in {true,false} do
    local l=newLife(r)
    play(l,"isle",m,correct,a,win,false)
    play(l,"crown",m,correct,a,win,false)
    play(newLife(r),"crown",m,correct,a,win,true)
    play(newLife(r),"isle",m,correct,a,win,true)
end end end end end
print("Arc routes",paths,"cards",#events)
`
let dir=fs.mkdtempSync(path.join(os.tmpdir(),'arc-test-'))
let f=path.join(dir,'arcs.luau')
try {fs.writeFileSync(f,code);cp.execFileSync('luau',[f],{stdio:'inherit'})}
finally {fs.unlinkSync(f);fs.rmdirSync(dir)}
