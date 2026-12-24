-- Layer the pose after Animator and remove our offset before the next pose.
local Theme=require(script.Parent:WaitForChild("UI"):WaitForChild("Theme"))
local Run=game:GetService("RunService")
local Debris=game:GetService("Debris")
local Fx=require(script.Parent.CombatFx)
local Sfx=require(script.Parent.WorldSfx)
local V,A=Vector3.new,CFrame.Angles
local function play(cue,root,volume,pitch)
    if root.Parent then pcall(Sfx.play,cue,root.Position,{volume=volume,pitch=pitch}) end
end
local function pulse(root,color)
    local att=Instance.new("Attachment")
    att.Parent=root
    local p=Instance.new("ParticleEmitter")
    p.Rate=0
    p.Texture="rbxasset://textures/particles/sparkles_main.dds"
    p.LightEmission=.95
    p.Speed=NumberRange.new(18,38)
    p.Lifetime=NumberRange.new(.19,.42)
    p.SpreadAngle=Vector2.new(160,160)
    p.Color=ColorSequence.new(color,Color3.new(1,1,1))
    p.Size=NumberSequence.new(.6,0)
    p.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.15,.1),NumberSequenceKeypoint.new(1,1)})
    p.Parent=att
    require(script.Parent:WaitForChild("FxWatch")).emit(p,18)
    Debris:AddItem(att,.6)
end
local offsets={
    RightShoulder={-.6,0,.38},LeftShoulder={-.72,0,-.42},
    RightHip={.3,0,.08},LeftHip={-.3,0,-.08},Waist={-.15,0,0},Neck={.55,0,0},
    ["Right Shoulder"]={0,0,-.68},["Left Shoulder"]={0,0,.68},
    ["Right Hip"]={0,0,.26},["Left Hip"]={0,0,.28},
}
local battery=setmetatable({},{__mode="k"})
return function(f,ch,gui,color)
    local root=f.root
    local joints={}
    for _,j in ch:GetDescendants() do
        if j:IsA("Motor6D") and offsets[j.Name] then joints[j]=offsets[j.Name] end
    end
    local original={}
    local function restore()
        for j,cf in original do if j.Parent then j.Transform=cf end end
        table.clear(original)
    end
    local pre=Run.PreAnimation:Connect(restore)
    local thrust,flare=0,0
    local post=Run.PreSimulation:Connect(function(dt)
        thrust+=((if f.surge then 1 else 0)-thrust)*(1-math.exp(-dt*9))
        flare+=((if f.braking or f.landing then 1 else 0)-flare)*(1-math.exp(-dt*11))
        local breath=math.sin(os.clock()*3.2)*(1-(f.power or 0))
        if not f.ao.Enabled then return end
        local k=f.power or 0
        for j,o in joints do
            if not j.Parent then continue end
            original[j]=j.Transform
            local tilt=if j.Name=="Neck" and j.Part0 and j.Part0.Name=="Torso" then -1 else 1
            local bank=f.bank or 0
            local side=if j.Name:find("Right") then 1 else -1
            local x,y,z=o[1]*tilt*k,o[2],o[3]*k
            if j.Name:find("Shoulder") then
                local reach=if side==1 then thrust*3 else -.35*thrust
                local spread=.26+flare*.78+breath*.08+bank*side*.35
                if j.Name:find(" ") then z+=reach*side y+=spread*side
                else x+=reach z+=spread*side end
            elseif j.Name=="Neck" then
                x+=tilt*(thrust*.28+breath*.035)
                z=-bank*.46
            elseif j.Name=="Waist" then
                z=bank*.26
            else
                local tuck=(if side==1 then .07 else .38)+breath*.08+flare*.19
                if j.Name:find(" ") then z+=tuck*side else x+=tuck end
            end
            j.Transform=j.Transform:Lerp(A(x,y,z),.76+.2*k)
        end
    end)
    local meter=Instance.new("TextLabel")
    meter.Name="Airspeed"
    f.meter=meter
    meter.Position=UDim2.fromScale(.5,.78)
    meter.AnchorPoint=Vector2.new(.5,1)
    meter.Size=UDim2.fromOffset(198,25)
    meter.Font=Enum.Font.GothamBold meter.TextSize=12 meter.BackgroundTransparency=.22
    meter.BackgroundColor3=Theme.tint.panelLo meter.TextColor3=color meter.Text=""
    Instance.new("UICorner",meter)
    meter.Parent=gui
    table.insert(f.parts,meter)
    for _,sign in {-1,1} do
        local function attach(x,y)
            local a=Instance.new("Attachment")
            a.Position=V(sign*x,y,.45)
            a.Parent=root
            table.insert(f.parts,a)
            return a
        end
        local t=Instance.new("Trail")
        t.Attachment0=attach(1.25,.35)
        t.Attachment1=attach(1.66,.18)
        t.Color=ColorSequence.new(Color3.new(1,1,1),color)
        t.WidthScale=NumberSequence.new(1,0)
        t.Transparency=NumberSequence.new(.23,1)
        t.LightEmission=.9 t.FaceCamera=true t.Enabled=false
        t.Parent=root table.insert(f.parts,t)
    end
    local query=RaycastParams.new()
    query.FilterType=Enum.RaycastFilterType.Exclude
    query.FilterDescendantsInstances={ch}
    query.RespectCanCollide=true
    f.probe=function()
        local hit=workspace:Raycast(root.Position,V(0,-540,0),query)
        return if hit then hit.Distance else nil
    end
    local bar=Instance.new("Frame")
    bar.BorderSizePixel=0
    bar.BackgroundColor3=color
    bar.Position=UDim2.new(0,0,1,0)
    bar.Parent=meter
    local update=0
    f.draw=function(dt,v,charge,cooling)
        update-=dt
        if update>0 then return end
        update=.11
        bar.Size=UDim2.new(charge,0,0,3)
        bar.BackgroundColor3=if cooling then Theme.tint.orange else color
        local status=if f.landing then "LANDING" elseif f.braking then "BRAKE" elseif cooling then "RECHARGE" elseif f.surge then "BOOST" elseif v.Y < -22 then "DIVE" elseif v.Magnitude>2 then "GLIDE" else "HOVER"
        meter.Text=string.format("%s    %d studs/s    %d%%",status,math.floor(v.Magnitude),math.floor(charge*100))
        if f.surge and v.Magnitude>55 then
            local offset=root.CFrame.RightVector*3.2+root.CFrame.UpVector*math.sin(os.clock()*15)
            for _,sign in {-1,1} do
                local p=root.Position+offset*sign
                Fx.streak(p,p-v*.075,color,.085,.16)
            end
        end
    end
    f.ring=function(dir)
        Fx.shockRing(root.Position,color,8,{normal=dir,dur=.38,segs=12})
    end
    local saved=battery[ch]
    if saved then
        f.initial=math.min(1,saved.level+.16*(os.clock()-saved.at))
        f.cooldown=saved.cooling and f.initial<.6
    end
    local charge=f.initial or 1
    local cooling,surge=f.cooldown or false,false
    local last=0
    play("wind.burst",root,.66,1.14)
    pulse(root,color)
    Fx.shockRing(root.Position-V(0,2.4,0),color,9,{dur=.38})
    f.stop=function()
        battery[ch]={at=os.clock(),level=charge,cooling=cooling}
        pre:Disconnect() post:Disconnect() restore()
        if f.touchdown and root.Parent then
            Fx.shockRing(root.Position-V(0,f.clearance-.35,0),color,12,{dur=.48})
            pulse(root,color)
            play("wind.burst",root,.53,.78)
        end
        play("air.flick",root,.6,.79)
        if root.Parent then root.AssemblyLinearVelocity*=.32 end
    end
    f.glide=function(dt,desired,speed)
        local moving=desired.Magnitude>1
        local boosting=moving and not f.landing and not f.braking and (f.boost or ch:GetAttribute("Sprinting")==true) and not cooling
        f.surge=boosting
        charge=math.clamp(charge+dt*(if boosting then -.23 elseif desired.Y< -10 then .36 else .16),0,1)
        if charge<=0 then cooling=true elseif charge>=.6 then cooling=false end
        if boosting and not surge and os.clock()-last>.8 then
            last=os.clock()
            play("wind.big",root,.55,1.23)
            if f.ring then f.ring(desired.Unit) end
            pulse(root,color)
        elseif not moving and (f.power or 0)>.82 and os.clock()-last>.65 then
            last=os.clock()
            play("wind.suck",root,.44,1.22)
            if f.ring and f.lv.VectorVelocity.Magnitude>1 then f.ring(f.lv.VectorVelocity.Unit) end
        end
        surge=boosting
        local dive=if f.landing then 0 else math.clamp(-desired.Y/speed,0,1)
        f.carry=if moving and not f.landing then math.max(dive,(f.carry or 0)*math.exp(-dt*2.5)) else 0
        local top=speed*(if boosting then 1.65 else 1)*(1+f.carry*.23)
        if moving then desired=desired.Unit*top*math.min(1,desired.Magnitude/speed) end
        local v=f.lv.VectorVelocity:Lerp(desired,1-math.exp(-dt*(if f.braking then 25 elseif f.landing then 17 elseif moving and f.lv.VectorVelocity:Dot(desired)<0 then 11 elseif moving then 6.4 else 14)))
        if v.Magnitude>1 then
            local hit=workspace:Spherecast(root.Position,1.25,v.Unit*((if f.landing then .45 else 2.4)+v.Magnitude*math.clamp(dt*2,.07,.21)),query)
            if hit and v:Dot(hit.Normal)<0 then
                v-=hit.Normal*v:Dot(hit.Normal)
            end
        end
        f.power=math.clamp(v.Magnitude/speed,0,1)
        if f.draw then f.draw(dt,v,charge,cooling) end
        return v
    end
end
