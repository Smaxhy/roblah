-- Authored poses. Right/left reach, torso pitch/yaw, jaw, arm spread,
-- camera azimuth, elevation, target height, lens, direction hint.
local poses={
 A={1.45,.38,-.22,.24,0,.16,-.42,.54,.6,47,"Step sideways"},
 B={1.8,1.8,-.45,0,.23,.1,.15,.87,.32,68,"Leave the circle"},
 C={1.1,.25,.1,-.84,.1,.81,-.94,.31,.45,61,"Cross the bar"},
 D={-.3,-.3,-.57,.12,.48,1.1,.71,1.04,.38,72,"Get behind the fan"},
 E={.8,.8,.38,0,.45,1.28,0,.18,.66,59,"Avoid the ring"},
 F={.14,.14,-.33,0,.96,.46,-.19,.35,.75,46,"Move behind"},
 G={1.64,1.64,.02,.35,0,.08,.82,.67,.51,52,"Stay between lines"},
 H={1.82,-.27,-.16,.91,.18,.55,.61,.29,.55,56,"Dodge diagonally"},
 I={-.48,.67,-.58,0,.25,.19,.19,.14,.27,73,"Back away"},
 J={1.3,1.3,-.25,0,.87,-.41,-.28,.48,.68,48,"Avoid the jaws"},
 K={.4,1.45,.22,-.35,.32,.39,-.61,.86,.46,54,"Leave the trail"},
 L={-.2,1.53,.12,.88,.16,.72,.96,.44,.63,60,"Move right"},
 M={2.16,2.16,.41,0,.36,.5,-.17,1.12,.65,65,"Avoid the drops"},
 N={.55,.55,.08,.15,.76,.08,.08,.58,.72,43,"Sidestep"},
 O={.68,1.74,.31,.52,.23,.65,-.88,.77,.61,62,"Wait inside"},
 P={1.48,1.48,-.14,-.21,.13,.95,.48,.51,.52,55,"Stay between rays"},
 Q={2.21,.28,-.41,-.27,.25,.09,-.67,.22,.34,70,"Avoid the far ring"},
 R={1.53,-.2,.12,-.88,.16,.72,-.96,.44,.63,60,"Move left"},
 S={1.13,1.11,-.09,.68,.21,.33,.94,.58,.57,57,"Stay between rails"},
 T={.68,1.92,.15,-.62,.36,.57,.38,.92,.59,49,"Dodge the triangle"},
 U={.24,1.04,-.06,.66,.55,.16,-.55,.67,.38,59,"Watch behind you"},
 V={-.34,-.34,.27,.22,.46,1.31,.72,.21,.52,66,"Stay in the gap"},
 W={1.72,.44,-.36,-.12,.19,.22,.06,.29,.39,64,"Leave the lane"},
 X={-.27,1.82,-.16,-.91,.18,.55,-.74,.27,.51,56,"Dodge diagonally"},
 Y={1.97,.72,.26,.52,.17,1.12,.51,1.01,.48,69,"Avoid the spokes"},
 Z={.25,2.27,.14,-.29,.38,.07,-.21,.72,.76,51,"Leave the zigzag"},
}
local D={poses=poses}
function D.motion(model,pose,add,now)
 local sequence=model:GetAttribute("Dance")
 if not sequence then return end
 local attack=model:GetAttribute("BossMotion")=="overture" and model:GetAttribute("BossImpact")
 local t=if attack then now-attack+.46 else now-(model:GetAttribute("Overture") or 0)
 local step=if attack then .8 else .67
 if t<0 or t>=step*3 then return end
 local i=math.floor(t/step)+1
 local a=poses[sequence:sub(i,i)]
 local k=t/step%1
 local pull=math.sin(math.pi*k)^2
 local strike=math.sin(2*math.pi*k)*pull
 local twist=a[4]*pull
 local pitch=a[3]*pull+.17*strike
 local A=CFrame.Angles
 add(pose,"Body",A(pitch,twist*.55,strike*.09))
 add(pose,"Torso",A(pitch*.86,twist*.63,0))
 add(pose,"Head",A(-pitch*.47+a[5]*strike,-twist*.7,0))
 add(pose,"Neck",A(.4*strike,twist*.42,0))
 add(pose,"Jaw",A(a[5]*pull,0,0))
 for n,s in {"R","L"} do
    local side=if n==1 then 1 else -1
    local limb=A(a[n]*pull,side*strike*.22,side*a[6]*pull)
    add(pose,"Arm"..s,limb)
    add(pose,"Arm"..s.."2",limb)
    add(pose,"Fore"..s,A(-.5*a[n]*pull,0,0))
    add(pose,"Leg"..s,A(side*strike*.34,0,0))
    add(pose,"Wing"..s,A(.13*pull,side*strike,side*a[6]*pull*.76))
 end
end
function D.hint(sequence)
 return poses[sequence:sub(1,1)][11].."   /   "..poses[sequence:sub(2,2)][11].."   /   "..poses[sequence:sub(3,3)][11]
end
function D.shots(P,moves,seq,origin,front,side,height,range,start,aim,fov,len,clear)
 local up=Vector3.yAxis
 local prev,last,lens=start,aim,fov
 for i=1,3 do
    local a=poses[seq:sub(i,i)]
    local look=origin+up*(height*a[9])
    local point=clear(look,origin+(front*math.cos(a[7])+side*math.sin(a[7]))*range+up*math.max(2,height*a[8]))
    local duration=if i==1 then len*.31 elseif i==2 then len*.34 else len*.35
    P:shot(duration,moves.dolly(prev,point,last,look),{ease=if i==1 then "inOut" else "smooth",fov={lens,a[10]}})
    prev,last,lens=point,look,a[10]
 end
end
-- Stroke paths on a 3 by 3 grid. Each beat writes one part of a boss seal.
-- Directors own cue lifetimes so skipping an intro cancels the remaining strokes.
local marks={
 A="72946",B="24862",C="456",D="1793",E="147896321",F="75159",
 G="147963",H="753",I="258",J="15953",K="15369",L="74123",
 M="15937",N="15853",O="84268",P="75259",Q="12369",R="96321",
 S="98521",T="789852",U="741369",V="729",W="71539",X="951",Y="75859",Z="7913",
}
local voices={A="heavy.hit",B="earth.crack",C="heavy.hit",D="gate.red",E="bell.ring",F="gate.red",G="heavy.hit",H="frost.shatter",I="earth.crack",J="heavy.hit",K="earth.crack",L="heavy.hit",M="earth.crack",N="gate.red",O="bell.ring",P="frost.shatter",Q="earth.crack",R="heavy.hit",S="frost.shatter",T="bell.ring",U="gate.red",V="gate.red",W="earth.crack",X="heavy.hit",Y="bell.ring",Z="frost.shatter"}
function D.seal(code,center,side,size,tint,fx,sound)
 local last=nil
 for n in marks[code]:gmatch("%d") do
    local index=tonumber(n)-1
    local point=center+side*((index%3-1)*size)+Vector3.yAxis*((math.floor(index/3)-1)*size)
    if last then
        if code=="Z" or code=="Y" then fx("CombatFx","bolt",last,point,{color=tint,width=.22,life=.39,jitter=.05})
        else fx("CombatFx","streak",last,point,tint,math.clamp(size*.085,.12,.65),.49) end
    end
    last=point
 end
 fx("CombatFx","sparks",last,tint,4)
 sound(voices[code],center)
end
function D.cues(plan,score,base,side,h,tint,duration,fx,sound)
 local size=math.clamp(h*.15,1.4,8)
 for i=1,3 do
    local code=score.script:sub(i,i)
    local offset=if i==2 then 0 else (i-2)*size*2.8
    local center=base+side*offset+Vector3.yAxis*(if i==2 then h*1.13 else h*.67)
    plan:at(duration*(.21+(i-1)*.29),function()
        D.seal(code,center,side,size,tint,fx,sound)
    end)
 end
end
return D
