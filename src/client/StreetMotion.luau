-- Distance-budgeted R6 poses for live civilians and both sides of a Hunter battle.
-- (what they do when they neither walk nor swing: client/NpcPoses; how they carry and swing what they are
-- armed with: client/NpcArms)
local A=CFrame.Angles
local Poses=require(script.Parent:WaitForChild("NpcPoses"))
local Arms=require(script.Parent:WaitForChild("NpcArms"))
local Limp,said=nil,false
local B={}
local I=CFrame.identity or CFrame.new()
local said={}
local records=setmetatable({},{__mode="k"})
local function rig(model)
    local torso=model:FindFirstChild("Torso")
    local root=model:FindFirstChild("HumanoidRootPart")
    if not torso or not root then return end
    local r={root=root,phase=0,speed=0,time=0,hum=model:FindFirstChildOfClass("Humanoid")}
    for _,name in {"Right Hip","Left Hip","Right Shoulder","Left Shoulder","Neck","RootJoint"} do
        local joint=(if name=="RootJoint" then root else torso):FindFirstChild(name)
        if not joint then return end
        r[name]=joint
    end
    return r
end
local function set(r,name,cf)
    local j=r[name]
    local axis=j.C0.Rotation
    j.Transform=axis:Inverse()*cf*axis
end
return function(model,eye,dt,t)
    local root=model.PrimaryPart
    if not root or (root.CFrame.Position-eye).Magnitude>225 then return end
    local r=records[model]
    if not r or not r.root.Parent or not r.Neck.Parent then
        r=rig(model)
        records[model]=r
        if not r then return end
    end
    local at=root.CFrame.Position
    r.time+=dt
    if (at-eye).Magnitude>100 and r.time<.05 then return end
    dt=math.min(.14,r.time) r.time=0
    local delta=at-(r.pos or at)
    r.pos=at
    local length=Vector3.new(delta.X,0,delta.Z).Magnitude
    local speed=if length<6 then math.min(28,length/math.max(.001,dt)) else 0
    r.speed+=(speed-r.speed)*(1-math.exp(-dt*13))
    local k=math.clamp(r.speed/9,0,1)
    local run=math.clamp((r.speed-10)/9,0,1)
    r.phase+=math.min(16,r.speed*math.pi/(3.2+run*.85))*dt
    local wave=math.sin(r.phase)*k
    local stride=wave*(.58+.31*run)
    local breathe=math.sin(t*2.6+at.X*.02)*.034
    local clock=workspace:GetServerTimeNow()
    local action=model:GetAttribute("ActionPose")
    local age=if Poses.mine(action) then 9 else clock-(model:GetAttribute("ActionAt") or -10)
    local class=model:GetAttribute("Class")
    local down=model:GetAttribute("Down") or (r.hum and r.hum.Health<=0)
    local duration=if action=="ultimate" then 1.12 elseif action=="strike" then .54 else .8
    local a=math.clamp(age/duration,0,1)
    local power=if down then 0 else math.sin(a*math.pi)^2
    local turn=math.sin(2*math.pi*a)*power
    local hit=math.sin(math.pi*math.clamp((a-.32)/.46,0,1))
    if down then hit=0 end
    local dist=(at-eye).Magnitude
    local armed=not down and Arms.wants(model,dist)
    if armed then power,turn,hit=0,0,0 elseif r.arms then Arms.let(r) end
    local lean,yaw,right,left,spread=.21*run,0,0,0,.1
    if class=="ranger" then
        right=power*1.45+turn*.39 left=power*1.63
        yaw=-.48*power spread+=power*.36+turn*.24
    elseif class=="tanker" then
        left=1.24*power right=power*1.81-turn
        lean+=.32*hit yaw=.48*turn
    elseif class=="assassin" then
        right=power*.96+turn*1.4 left=power*.96-turn*1.4
        yaw=turn*1.26 lean+=.4*power spread+=.45*power
    elseif class=="healer" then
        left=power*1.85 right=left spread+=power*.93 lean-=.2*power
    elseif class=="mage" then
        left=power*1.06 right=power*2.24+turn*.74
        spread+=.3*power lean+=.23*hit-.2*turn
    else
        right=1.3*power+turn*1.5 left=.48*power
        yaw=-turn*1.25 spread+=power*.36 lean+=hit*.23
    end
    local jump=r.hum and r.hum.FloorMaterial==Enum.Material.Air and math.abs(root.AssemblyLinearVelocity.Y)>4
    local localDir=if length>.005 and length<6 then root.CFrame:VectorToObjectSpace(delta.Unit) else nil
    local blend=1-math.exp(-dt*15)
    r.forward=(r.forward or 1)+((if localDir then -localDir.Z else r.forward or 1)-(r.forward or 1))*blend
    r.side=(r.side or 0)+((if localDir then localDir.X else r.side or 0)-(r.side or 0))*blend
    local strafe=stride*r.side*.67
    stride*=r.forward
    local lift=.19*k*math.cos(r.phase)
    -- (down, or getting up again: client/Ragdoll has the body)
    if (down or r.limp or model:GetAttribute("RiseAt")) then
        Limp=Limp or require(script.Parent:WaitForChild("Ragdoll"))
        local ok,on=pcall(Limp.hold,model,root,r,nil,dt)
        r.limp=ok and on or nil
        if not ok and not said then said=true warn("[StreetMotion] lying down: "..tostring(on)) end
        if r.limp then return end
    end
    if down then
        set(r,"Right Hip",A(1,0,.1)) set(r,"Left Hip",A(-.61,0,-.2))
        set(r,"Right Shoulder",A(.51,0,.26)) set(r,"Left Shoulder",A(.64,0,-.23))
        set(r,"Neck",A(-.23,0,0))
        set(r,"RootJoint",CFrame.new(0,-1.26,0)*A(-.81+breathe,0,.15))
        return
    end
    if model:GetAttribute("WarDance") then
        local pose={}
        require(script.Parent.BossDance).motion(model,pose,function(out,joint,cf)
            out[joint]=cf
        end,workspace:GetServerTimeNow())
        if pose.Torso then
            set(r,"RootJoint",pose.Torso)
            set(r,"Neck",pose.Head)
            set(r,"Right Shoulder",pose.ArmR)
            set(r,"Left Shoulder",pose.ArmL)
            set(r,"Right Hip",pose.LegR)
            set(r,"Left Hip",pose.LegL)
            return
        end
    end
    local swing=stride*.83*(1-power)
    B.RL=CFrame.new(0,math.max(0,lift),0)*A(if jump then .74 else stride,0,.04+strafe)
    B.LL=CFrame.new(0,math.max(0,-lift),0)*A(if jump then -.4 else -stride,0,-.04-strafe)
    B.R=A(right+.12-swing+breathe,turn*.55,spread+run*.18)
    B.L=A(left+swing-breathe,0,-spread-run*.18)
    B.H=A(lean*.6+breathe,-wave*.1-yaw*.47,0)
    B.T=CFrame.new(0,math.abs(wave)*.13-.14*hit,0)*A(-lean,wave*.14+yaw,-wave*.048-r.side*k*.11)
    B.wR,B.wL=0,0
    if dist<130 then Poses.over(r,model,B,dt,clock,r.speed) end
    if armed then
        -- (the arms are the weapon's, but for a hand that is busy)
        B.R=I:Lerp(B.R,B.wR) B.L=I:Lerp(B.L,B.wL)
    end
    set(r,"Right Hip",B.RL)
    set(r,"Left Hip",B.LL)
    set(r,"Right Shoulder",B.R)
    set(r,"Left Shoulder",B.L)
    set(r,"Neck",B.H)
    set(r,"RootJoint",B.T)
    if armed then
        said.clock,said.speed,said.moving,said.swing,said.dist=clock,r.speed,k,swing,dist
        said.action,said.at=action,model:GetAttribute("ActionAt")
        Arms.over(r,model,B,dt,said)
    end
end
