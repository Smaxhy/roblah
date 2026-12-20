-- One animation clock per cast. All local geometry expires even on interruption.
local V,A,F=Vector3.new,CFrame.Angles,CFrame.new
local pi,sin,cos=math.pi,math.sin,math.cos
local run=game:GetService("RunService")
return function(I,d,targets,delay,part,quality)
    local class=d.casterClass or I.def.class
    local goal=targets[1]
    if class=="tanker" or class=="healer" then goal=I.at end
    local base=CFrame.lookAt(I.ground(goal),I.ground(goal)+I.dir)
    local bright,core=I.pal.glow,I.pal.core
    local dark=core:Lerp(Color3.fromRGB(12,16,33),.77)
    local count=if quality<=1 or not I.me then 6 else 12
    local r=math.clamp(I.radius*.75,7,19)
    local length=delay+1.22
    local tracks={}
    local function piece(name,size,color,pose,ball)
        local p=part({Name=name,Size=size,Color=color,Material=if color==dark then Enum.Material.Metal else Enum.Material.Neon,
            Shape=if ball then Enum.PartType.Ball else Enum.PartType.Block,Transparency=1,CFrame=base},length+.2)
        table.insert(tracks,{p,pose})
    end
    for i=1,count do
        local a=i*2*pi/count
        local radial=base*A(0,a,0)
        local odd=i%2==0
        if class=="fighter" then
            -- A broken basalt arena erupts outwards in two waves.
            local h=if odd then 6 else 9
            local function rise(t)
                local k=math.clamp((t-(if odd then 0 else .11))*3,0,1)
                return radial*F(0,-h*.54+sin(k*pi)*h,-r*(.32+k*.7))*A(-k*.9,0,.24*sin(a))
            end
            piece("Fault slab",V(2.6,h,2.3),dark,rise)
            piece("Magma seam",V(2.7,.42,2.4),bright,function(t) return rise(t)*F(0,h*.39,0) end)
        elseif class=="assassin" then
            -- Two intersecting crescent blades, animated tip to tail.
            for _,s in {-1,1} do
                piece("Moon knife",V(.12,.16+sin(i*pi/count)*.68,2*r/count),if s==1 then bright else core,function(t)
                    local k=math.clamp((t+.1-i*.012-(s+1)*.085)*2.25,0,1)
                    return base*F(0,3,0)*A(0,0,s*.76)*A(0,k*4.8-2.4-i*1.7/count,0)*F(-r*.68,0,0),if k==0 or k==1 then 1 else .05
                end)
            end
        elseif class=="ranger" then
            local hit=targets[(i-1)%#targets+1]
            local dst=hit+V(sin(a)*i*.33,-1,cos(a)*i*.33)
            local src=I.at+I.right*(sin(a)*5)+V(0,4+cos(a)*3,0)
            local function arrow(t)
                local k=math.clamp((t+delay-i*.023)/(delay+.26),0,1)
                local pos=src:Lerp(dst,k)+V(0,48*k*(1-k),0)
                return CFrame.lookAt(pos,pos+(dst-src)+V(0,48-96*k,.01))
            end
            piece("Falcon shaft",V(.14,.14,3.4),core,arrow)
            piece("Falcon head",V(.68,.68,1.5),bright,function(t) return arrow(t)*F(0,0,-1.7)*A(0,0,.78) end,true)
        elseif class=="healer" then
            piece("Lotus petal",V(2.6,8,.68),if odd then core else bright,function(t)
                local k=math.clamp(t*2.3,0,1)
                return radial*A(1.3*k*(if odd then .65 else 1),0,0)*F(0,4.4,-1),.45
            end,true)
            piece("Pollen",V(.46,.46,.46),bright,function(t) return base*A(0,a+t*2,0)*F(0,1+t*(7+i*.45),-4) end,true)
        elseif class=="tanker" then
            local function shield(t)
                local k=math.clamp(t*3.7,0,1)
                return base*A(0,a+(1-k)^2,0)*F(0,3.4-(1-k)^3*8,-r)*A(0,0,math.pi/4)
            end
            piece("Aegis",V(4,4,.55),dark,shield)
            piece("Shield crest",V(2,2,.65),bright,shield)
        else
            -- Eclipse. Orbiting shards collapse, then scatter.
            piece("Orbit shard",V(.62,3,.62),if odd then bright else core,function(t)
                local k=math.clamp(t*2,0,1)
                return base*F(0,5,0)*A(.45,a+t*5,.5)*F(0,cos(3*a+t*4)*2,-r*(1-k+math.max(t-.5,0)*2))*A(t*3,0,.8)
            end)
        end
    end
    if class=="mage" then
        piece("Black sun",V(7,7,7),dark,function(t) return base*F(0,5+math.max(-t,0)*12,0),math.clamp((t-.35)*5,0,1) end,true)
        piece("Corona",V(8,8,8),bright,function(t) return base*F(0,5+math.max(-t,0)*12,0),.72 end,true)
    end
    local age=0
    local conn
    conn=run.RenderStepped:Connect(function(dt)
        age+=dt
        if age>=length then conn:Disconnect() return end
        local t=age-delay
        local fade=math.clamp((t-.69)*2,0,1)
        for _,track in tracks do
            local p=track[1]
            if p.Parent then
                local cf,alpha=track[2](t)
                p.CFrame=cf
                p.Transparency=math.max(alpha or .09,fade)
            end
        end
    end)
end
