-- Layer the pose after Animator and remove our offset before the next pose.
local Run=game:GetService("RunService")
local Debris=game:GetService("Debris")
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
    p:Emit(18)
    Debris:AddItem(att,.6)
end
local offsets={
    RightShoulder={-.6,0,.38},LeftShoulder={-.72,0,-.42},
    RightHip={.3,0,.08},LeftHip={-.3,0,-.08},Waist={-.15,0,0},Neck={.55,0,0},
    ["Right Shoulder"]={0,0,-.68},["Left Shoulder"]={0,0,.68},
    ["Right Hip"]={0,0,.26},["Left Hip"]={0,0,.28},
}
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
    local post=Run.PreSimulation:Connect(function()
        local k=f.power or 0
        for j,o in joints do
            if not j.Parent then continue end
            original[j]=j.Transform
            local tilt=if j.Name=="Neck" and j.Part0 and j.Part0.Name=="Torso" then -1 else 1
            j.Transform=j.Transform:Lerp(A(o[1]*tilt,o[2],o[3]),k*.93)
        end
    end)
    local meter=Instance.new("TextLabel")
    meter.Name="Airspeed"
    meter.Position=UDim2.fromScale(.5,.78)
    meter.AnchorPoint=Vector2.new(.5,1)
    meter.Size=UDim2.fromOffset(198,25)
    meter.Font=Enum.Font.GothamBold meter.TextSize=12 meter.BackgroundTransparency=.22
    meter.BackgroundColor3=Color3.fromRGB(10,22,36) meter.TextColor3=color meter.Text=""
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
    local charge=1
    local cooling,surge=false,false
    local last=0
    play("wind.burst",root,.66,1.14)
    pulse(root,color)
    f.stop=function()
        pre:Disconnect() post:Disconnect() restore()
        play("air.flick",root,.6,.79)
        if root.Parent then root.AssemblyLinearVelocity*=.32 end
    end
    f.glide=function(dt,desired,speed)
        local moving=desired.Magnitude>1
        local boosting=moving and ch:GetAttribute("Sprinting")==true and not cooling
        charge=math.clamp(charge+dt*(if boosting then -.23 elseif desired.Y< -10 then .36 else .16),0,1)
        if charge<=0 then cooling=true elseif charge>=.6 then cooling=false end
        if boosting and not surge and os.clock()-last>.8 then
            last=os.clock()
            play("wind.big",root,.55,1.23)
            pulse(root,color)
        elseif not moving and (f.power or 0)>.82 and os.clock()-last>.65 then
            last=os.clock()
            play("wind.suck",root,.44,1.22)
        end
        surge=boosting
        local top=speed*(if boosting then 1.65 else 1)*(1+math.clamp(-desired.Y/speed,0,1)*.23)
        if moving then desired=desired.Unit*top*math.min(1,desired.Magnitude/speed) end
        local v=f.lv.VectorVelocity:Lerp(desired,1-math.exp(-dt*(if moving then 6.4 else 14)))
        if v.Magnitude>1 then
            local hit=workspace:Spherecast(root.Position,1.25,v.Unit*(2.4+v.Magnitude*math.clamp(dt*2,.07,.21)),query)
            if hit and v:Dot(hit.Normal)<0 then
                v-=hit.Normal*v:Dot(hit.Normal)
            end
        end
        f.power=math.clamp(v.Magnitude/speed,0,1)
        meter.Text=string.format("%s   %d studs/s   •   %d%%",if cooling then "RECHARGE" elseif boosting then "BOOST" elseif moving then "GLIDE" else "HOVER",math.floor(v.Magnitude),math.floor(charge*100))
        return v
    end
end
