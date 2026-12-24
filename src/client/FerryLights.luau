-- Night Crossing. Render the ship locally. No frame-by-frame network updates.
local Theme=require(script.Parent:WaitForChild("UI"):WaitForChild("Theme"))
local V,F,A=Vector3.new,CFrame.new,CFrame.Angles
local colors={Color3.fromRGB(123,206,255),Color3.fromRGB(255,197,96),Color3.fromRGB(124,250,184)}
local offsets={V(-31,7,411),V(0,7,439),V(31,7,411)}
local names={"MOON","SUN","STAR"}
local state
local function close()
    if not state then return end
    state.step:Disconnect()
    state.ui:Destroy()
    state.model:Destroy()
    state=nil
end
local function make(parent,kind,props)
    local obj=Instance.new(kind)
    for k,v in props do obj[k]=v end
    obj.Parent=parent
    return obj
end
local function begin(gui,folder,O,sea)
    -- (sea: how far the water lies below the bells' own level)
    sea=sea or 0
    local ink=Color3.fromRGB(15,27,45)
    local white=Color3.fromRGB(243,247,255)
    local ui=make(gui,"Frame",{AnchorPoint=Vector2.new(.5,0),Position=UDim2.fromScale(.5,.095),
        Size=UDim2.new(.83,0,0,91),BackgroundColor3=ink,BackgroundTransparency=.07,ZIndex=70})
    make(ui,"UISizeConstraint",{MaxSize=Vector2.new(418,91)})
    make(ui,"UICorner",{CornerRadius=UDim.new(0, 12)})
    local function label(y,h,size)
        return make(ui,"TextLabel",{Position=UDim2.fromOffset(6,y),Size=UDim2.new(1,-12,0,h),Text="",
            Font=Enum.Font.GothamBold,TextSize=size,TextColor3=white,TextWrapped=true,BackgroundTransparency=1,ZIndex=71})
    end
    local s={ui=ui,top=label(1,20,12),line=label(20,39,15),keys={},markers={},goal=0,progress=0}
    s.top.TextColor3=colors[3]
    local model=make(folder,"Folder",{Name="Rescue ferry"})
    s.model=model
    for i,point in offsets do
        local k=label(60,24,12)
        k.Size=UDim2.new(1/3,-8,0,24)
        k.Position=UDim2.new((i-1)/3,4,0,60)
        k.TextColor3=colors[i] k.Text=names[i]
        k.BackgroundColor3=colors[i]
        make(k,"UICorner",{CornerRadius=UDim.new(0, 5)})
        s.keys[i]=k
        local peg=make(model,"Part",{Size=V(.1,.1,.1),Position=O+point+V(0,4,0),Anchored=true,
            CanTouch=false,CanCollide=false,CanQuery=false,Transparency=1})
        local flag=make(peg,"BillboardGui",{Size=UDim2.fromOffset(66,22),AlwaysOnTop=true,MaxDistance=135})
        s.markers[i]=make(flag,"TextLabel",{Text=names[i],TextColor3=colors[i],Font=Enum.Font.GothamBold,
            TextSize=12,BackgroundColor3=ink,BackgroundTransparency=.2,Size=UDim2.fromScale(1,1)})
    end
    local ship=make(model,"Model",{Name="Channel 30"})
    local function piece(x,y,z,w,h,d,color,light,angle)
        return make(ship,"Part",{Anchored=true,CastShadow=false,CanCollide=false,CanTouch=false,CanQuery=false,
            Size=V(w,h,d),CFrame=F(O+V(x,y+sea,z+542))*A(0,angle or 0,0),Color=color,
            Material=if light then Enum.Material.Neon else Enum.Material.SmoothPlastic})
    end
    local hull=piece(0,1.5,0,17,4,32,ink)
    ship.PrimaryPart=hull
    piece(0,3.6,0,17.5,.6,33,colors[2])
    piece(0,6,1,14,5,23,white)
    piece(0,8.65,1,15,.5,24,ink)
    piece(0,10,-4,10,3.5,8,white)
    piece(0,10,-8.1,9,1.8,.3,colors[1],true)
    piece(0,12,-4,11,.55,9,ink)
    piece(0,14,-4,.28,5,.28,white)
    piece(0,16.5,-4,.75,.75,.75,colors[2],true)
    for _,sign in {-1,1} do
        piece(sign*4.2,2,-17,9,3,5,ink,false,sign*.29)
        for i=-3,3 do piece(sign*7.1,6.4,1+i*3, .26,2,2,colors[2],true) end
        piece(sign*4.4,10,8,2,5,3,ink)
        piece(sign*4.4,12,8,2.1,.5,3.1,colors[2])
        piece(sign*10,.17,8,.55,.14,31,colors[1],true,sign*.14).Transparency=.52
    end
    make(hull,"PointLight",{Brightness=1.25,Color=colors[2],Range=23})
    s.flare=make(hull,"ParticleEmitter",{Rate=0,Speed=NumberRange.new(14,29),SpreadAngle=Vector2.new(45,45),
        Acceleration=V(0,-28,0),Lifetime=NumberRange.new(1.4,2.3),Color=ColorSequence.new(colors[2],colors[3]),
        LightEmission=1,Size=NumberSequence.new(.8,0),Transparency=NumberSequence.new(.03,1)})
    local nextText=0
    s.step=game:GetService("RunService").RenderStepped:Connect(function(dt)
        local now=os.clock()
        if not gui.Parent or not ui.Parent or not model.Parent or now>s.expires then close() return end
        if now>=nextText then
            nextText=now+.1
            s.top.Text="CHANNEL 30   /   "..s.tag.."   •   "..math.max(0,math.ceil(s.untilTime-now)).."s"
        end
        s.progress+=(s.goal-s.progress)*(1-math.exp(-dt*1.45))
        local k=s.progress
        ship:PivotTo(F(O+V(6*math.sin(k*math.pi),1.5+sea+.24*math.sin(now*2),542-85*k))*A(0,-.12*math.sin(k*math.pi),.025*math.sin(now*1.75)))
    end)
    return s
end
return function(gui,folder,d,sound,toast)
    if d.mode=="clear" then close() return end
    if d.mode=="note" then toast(d.text,{notice="say"}) return end
    if not state then state=begin(gui,folder,d.origin,d.sea) end
    local s=state
    local done=d.mode=="win" or d.mode=="lost"
    s.tag=if done then "RETURN" elseif d.round==0 then "BOARDING" else d.round.."/3   •   "..(3-d.errors).." lives"
    s.untilTime=os.clock()+d.seconds
    s.expires=s.untilTime+(if done then 0 else 4)
    s.line.Text=d.text
    if d.mode=="listen" or d.mode=="mistake" then s.notes={} end
    if d.mode=="cue" and s.notes then table.insert(s.notes,names[d.index]) end
    if d.mode=="answer" and d.round==1 and s.notes then
        s.line.Text="Hold at each bell  •  "..table.concat(s.notes," → ")
    end
    if d.mode=="win" then
        for i=1,3 do task.delay(i*.7,function()
            if state==s and s.flare.Parent then s.flare:Emit(28) end
        end) end
    end
    s.line.TextColor3=if d.mode=="mistake" or d.mode=="lost" then Theme.tint.red else Color3.new(1,1,1)
    if d.mode=="sail" then s.goal=d.round/3 elseif d.mode=="win" then s.goal=1 end
    for i,k in s.keys do
        local active=d.index==i
        k.BackgroundTransparency=if active then 0 else .88
        k.TextColor3=if active then Theme.tint.panel else colors[i]
        s.markers[i].TextSize=if active then 17 else 12
        s.markers[i].TextColor3=if active then Color3.new(1,1,1) else colors[i]
    end
    if d.index then
        sound("bell.chime",d.origin+offsets[d.index],.9,({.8,1,1.3})[d.index])
    elseif done or d.mode=="mistake" then
        sound("bell.ring",d.origin+V(0,7,411),1,if d.mode=="win" then 1.3 else .66)
    end
end
