-- Visual traffic only. Server time keeps both banks in sync without replicating motion.
local V,CF,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local function ferry(i)
    local boat=Instance.new("Model")
    boat.Name="River shuttle"
    local paint=({C(177,65,43),C(21,119,131),C(61,86,148),C(189,124,47)})[i]
    local ivory,glass,foam=C(232,220,187),C(29,59,74),C(175,230,233)
    local function add(name,x,y,z,w,h,d,color,yaw,alpha,neon)
        local p=Instance.new("Part")
        p.Name=name p.Size=V(w,h,d)
        p.Anchored=true p.CastShadow=false p.CanCollide=false p.CanTouch=false p.CanQuery=false
        p.CFrame=CF(x,y,z)*A(0,yaw or 0,0)
        p.Color=color p.Transparency=alpha or 0
        p.Material=if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
        p.Parent=boat
        return p
    end
    boat.PrimaryPart=add("Keel",0,0,0,27,2.8,9,paint)
    add("Bow",13,0,0,6.35,2.78,6.35,paint,math.pi/4)
    add("Deck",0,1.5,0,27,.35,9.4,ivory)
    add("Saloon",-1,3,0,18,3,7.6,glass)
    add("Canopy",-1,4.7,0,20,.48,9,ivory)
    add("Pilot house",4,5.6,0,6,1.4,6,glass)
    add("Pilot roof",4,6.4,0,7,.32,7,paint)
    add("Running light",6,6.8,0,1,.5,.5,ivory,0,0,true)
    for s=-1,1,2 do
        for x=-9,7,4 do add("Frame",x,3,s*3.8,.36,3,.25,ivory) end
        add("Rail",0,2,s*4.46,26,.46,.22,paint)
        add("Nav lamp",10,2.4,s*4.4,.65,.5,.5,if s>0 then C(92,255,171) else C(255,98,70),0,0,true)
        add("Wake",-10,.15,s*6,37,.08,.7,foam,s*.14,.49)
        add("Foam",-26,.14,s*6,23,.07,1.3,foam,s*.12,.74)
    end
    return boat
end
return function()
    local fleet={}
    local elapsed,interval=0,.7
    game:GetService("RunService").Heartbeat:Connect(function(dt)
        elapsed+=dt
        if elapsed<interval then return end
        elapsed=0 interval=.7
        local world=workspace:FindFirstChild("BitLevelingLive")
        local route=world and world:GetAttribute("RiverRoute")
        local cam=workspace.CurrentCamera
        local pos=cam and cam.CFrame.Position
        local active=route and pos and math.abs(pos.Z-route.Z)<520 and math.abs(pos.Y-route.Y)<460
        local t=workspace:GetServerTimeNow()
        for i=1,4 do
            local s=if i%2==0 then -1 else 1
            local at=active and V(s*((t*(16+s*2)+math.floor((i-1)/2)*route.X)%(route.X*2)-route.X),
                route.Y,route.Z+s*13)
            local boat=fleet[i]
            if at and (at-pos).Magnitude<470 then
                interval=1/24
                if not boat then boat=ferry(i) fleet[i]=boat end
                boat:PivotTo(CF(at)*A(0,if s==1 then 0 else math.pi,0)*A(.018*math.sin(t*1.5+i),0,0))
                if not boat.Parent then boat.Parent=workspace end
            elseif boat and boat.Parent then boat.Parent=nil end
        end
    end)
end
