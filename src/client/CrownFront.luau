-- Local skyline and combat effects. Gameplay and building state belong to the server.
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local V,CF,A=Vector3.new,CFrame.new,CFrame.Angles
local palette={tide=Color3.fromRGB(72,221,255),stone=Color3.fromRGB(255,156,61),thorn=Color3.fromRGB(147,255,118),echo=Color3.fromRGB(213,130,255)}
local gold=Color3.fromRGB(255,209,111)
local Shipped=require(script.Parent:WaitForChild("FxShipped")) :: any
local function part(parent,cf,size,tint,alpha,mat,shape)
    local p=Instance.new("Part")
    p.Anchored=true p.CanCollide=false p.CanQuery=false p.CanTouch=false p.CastShadow=false
    p.Size=size p.CFrame=cf p.Color=tint p.Transparency=alpha or 0 p.Material=mat or Enum.Material.Neon
    if shape then p.Shape=shape end
    Shipped.dress(p) -- (light is light, a broken wall is broken: never a plain block)
    p.Parent=parent
    return p
end
local function move(p,duration,props,style)
    Tween:Create(p,TweenInfo.new(duration,style or Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props):Play()
    Debris:AddItem(p,duration+.05)
end
local function crown(root,row)
    local folder=Instance.new("Folder")
    folder.Name="Crown_"..row.key folder.Parent=root
    local base=CF(V(unpack(row.at))+V(0,54,0))
    local tint=palette[row.key]
    local disk=part(folder,base*A(0,0,math.pi/2),V(.55,38,38),Color3.fromRGB(18,9,37),.12,Enum.Material.SmoothPlastic,Enum.PartType.Cylinder)
    local rim=part(folder,disk.CFrame,V(.35,40,40),tint,.2,nil,Enum.PartType.Cylinder)
    Tween:Create(rim,TweenInfo.new(1.6,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Size=V(.4,46,46),Transparency=.8}):Play()
    for i=1,12 do
        local cf=base*A(0,i*math.pi/6,0)*CF(0,0,13)
        part(folder,cf*CF(0,2,0),V(7.6,1.6,1),tint,.12)
        local shard=part(folder,cf*CF(0,6,0)*A(.18,0,0),V(2.6,if i%2==0 then 9 else 6,1),if i%2==0 then gold else tint,.1,nil,Enum.PartType.CornerWedge)
        Tween:Create(shard,TweenInfo.new(1.4,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{CFrame=shard.CFrame+V(0,if i%2==0 then 4 else 1,0)}):Play()
    end
    return folder
end
local function effects(root,d,sound)
    local at=d.star or V(unpack(d.fall or d.impact.at))
    local tint=palette[d.key] or gold
    if d.fall then
        local w,h,z=unpack(d.size)
        for i=1,7 do
            local cf=CF(at+V(0,(i-.5)*h/7,0))
            -- (a storey in two halves that fit each other, so it stands whole and breaks across as it falls)
            local stone=Color3.fromRGB(66+i*3,76+i*3,95+i*3)
            local slab=part(root,cf,V(w,h/7,z),stone,0,Enum.Material.Concrete,Enum.PartType.Wedge)
            local half=part(root,cf*A(math.pi,0,0),V(w,h/7,z),stone:Lerp(Color3.new(),.14),0,Enum.Material.Concrete,Enum.PartType.Wedge)
            local dest=CF(at+V(i*.7,1+i*.3,0))*A(.045*i,0,-.071*i)
            local strip=part(root,cf,V(w+.2,.6,z+.2),tint,.23)
            local t=.48+i*.12
            move(slab,t,{CFrame=dest,Transparency=.88},Enum.EasingStyle.Exponential)
            move(half,t,{CFrame=dest*CF(0,1.5,-z*.22)*A(math.pi-.3,0,.1),Transparency=.88},Enum.EasingStyle.Exponential)
            move(strip,t,{CFrame=dest,Transparency=1})
        end
        -- (the dust it throws up round its foot: smoke, not balls)
        for i=1,4 do
            local foot=part(root,CF(at+V(math.sin(i*1.57)*w*.4,2,math.cos(i*1.57)*z*.4)),V(w*.4,2,z*.4),gold,1)
            local smoke=Instance.new("ParticleEmitter")
            smoke.Texture="rbxasset://textures/particles/smoke_main.dds"
            smoke.Color=ColorSequence.new(Color3.fromRGB(144,135,129))
            smoke.LightInfluence=1
            smoke.Lifetime=NumberRange.new(1.1,1.9)
            smoke.Speed=NumberRange.new(9,20)
            smoke.SpreadAngle=Vector2.new(75,75)
            smoke.Drag=2.5
            smoke.RotSpeed=NumberRange.new(-40,40)
            smoke.Size=NumberSequence.new(6,22)
            smoke.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.55),NumberSequenceKeypoint.new(.5,.7),NumberSequenceKeypoint.new(1,1)})
            smoke.Rate=0
            smoke.Parent=foot
            require(script.Parent:WaitForChild("FxWatch")).emit(smoke,7)
            Debris:AddItem(foot,2.2)
        end
        sound("gate.break",at,.85,.66)
        return
    end
    local o=d.impact
    local n=if d.star then 5 elseif o.shape=="line" then 12 else 18
    for i=1,n do
        local a=2*math.pi*i/n
        local cf=CF(at)*A(0,a,0)
        local size=V(1,9,1)
        if d.star then
            cf=cf*CF(0,0,2.5)*A(.8,0,0)
            size=V(.38,12,.38)
        elseif o.shape=="line" then
            local dir=V(unpack(o.dir))
            cf=CFrame.lookAt(at,at+dir)*CF(0,1,-o.length*(i-.5)/n)*A(.25,0,i*.11)
            size=V(5,9+i%4,4)
        elseif d.key=="thorn" then
            cf=cf*CF(0,0,o.radius*(if i%2==0 then .45 else .84))*A(-.45,0,.2)
            size=V(.9,13,.9)
        else
            local r=((o.inner or 0)+o.radius)/2
            if o.inner==nil then r=o.radius*.9 end
            cf=cf*CF(0,2,r)*A(-.26,0,0)
            size=V(r*.36,7,1.4)
        end
        local p=part(root,cf,size,tint,.17,nil,Enum.PartType.CornerWedge)
        move(p,if d.star then .32 else .56,{CFrame=cf+V(0,6,0),Transparency=1,Size=size*1.2})
    end
    sound(if d.star then "bell.ring" else "gate.break",at,.4,if d.star then 1.4 else 1)
end
local F={}
local Theme=require(script.Parent.UI.Theme)
local Kit=require(script.Parent.UI.Kit)
local UC=Theme.colors
local panel,header,brief,chip
local buttons,skies={},{}
local state,locked,stamp=nil,false,0
local story=nil
function F.clear()
    stamp+=1
    for k,v in skies do v:Destroy() skies[k]=nil end
    if panel then panel.Visible=false chip.Visible=false end
    state=nil
    story=nil
end
function F.on(gui,root,call,toast,sound,d)
    if d.incoming then
        sound("bell.ring",nil,.8,.84)
        toast("Open Defend City to answer your younger self.",{notice="important",title="CHANNEL 30",key="channel30"})
        return
    end
    if d.message then toast(d.message,{notice="say"}) return end
    if d.star or d.fall or d.impact then effects(root,d,sound) return end
    if d.closed then F.clear() return end
    if not panel then
        chip=Kit.new("TextButton",{Name="DefendCity",Text="DEFEND CITY",AutoButtonColor=true,Visible=false,AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,47),Size=UDim2.fromOffset(190,36),BackgroundColor3=UC.panel,BackgroundTransparency=.1,BorderSizePixel=0,TextColor3=UC.text,FontFace=Theme.fonts.display,TextSize=14,ZIndex=56,Parent=gui},{Kit.corner(10),Kit.stroke(UC.strokeHi,1,Kit.KEYLINE)})
        chip.Activated:Connect(function() panel.Visible=not panel.Visible end)
        panel=Kit.panel({Name="OldCrowns",AutomaticSize=Enum.AutomaticSize.None,Size=UDim2.fromOffset(360,330),AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Visible=false,ZIndex=56,Parent=gui})
        local scale=Instance.new("UIScale",panel)
        local function resize()
            scale.Scale=math.clamp(math.min(gui.AbsoluteSize.X/376,gui.AbsoluteSize.Y/354),.55,1)
        end
        resize()
        gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
        header=Kit.new("TextLabel",{Name="Title",BackgroundTransparency=1,Position=UDim2.fromOffset(16,12),Size=UDim2.fromOffset(280,30),Text="The Old Crowns",FontFace=Theme.fonts.title,TextSize=22,TextColor3=UC.text,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=57,Parent=panel})
        ;(require(script.Parent.UI.Layers) :: any).toggle(panel,{shade=UC.shade,see=.34}) -- (one window at a time: it stayed over the next one)
        Kit.closeButton(panel,function() panel.Visible=false end,58).Position=UDim2.new(1,-6,0,6)
        brief=Kit.new("TextLabel",{Name="Brief",BackgroundTransparency=1,Position=UDim2.fromOffset(16,46),Size=UDim2.fromOffset(328,70),Text="",FontFace=Theme.fonts.ui,TextSize=13,TextColor3=UC.sub,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,ZIndex=57,Parent=panel})
        for i=1,3 do
            local b
            b=Kit.button({name="Choice"..i,text="",plain=true,style="secondary",size=UDim2.fromOffset(328,58),position=UDim2.fromOffset(16,124+(i-1)*66),textSize=13,zIndex=57,parent=panel,onClick=function()
                if locked or not b.Visible then return end
                if story then
                    if i==3 then panel.Visible=false return end
                    locked=true
                    local result=call("hwSiege",{mode="reply",choice=if i==1 then "shelter" else "strike"})
                    locked=false
                    if not result or not result.ok then toast(result and result.error or "Try again.") return end
                    story=nil
                    if state then toast(result.note) return end
                    sound("holy.chime",nil,.76,1.08)
                    header.Text="The call has ended"
                    brief.Size=UDim2.fromOffset(328,180)
                    brief.Text=result.note
                    for _,other in buttons do other.Visible=false end
                    return
                end
                local row=state and state.rows[i]
                if row and (row.state=="held" or row.state=="lost") then return end
                locked=true
                local res=call("hwSiege",if row then {mode="join",id=state.id,phase=state.phase,index=i} else {mode="start"})
                locked=false
                if not res or not res.ok then toast(res and res.error or "Please try again.") return end
                if res.data then F.on(gui,root,call,toast,sound,res.data) else panel.Visible=false end
            end})
            buttons[i]=b
        end
    end
    if d.open then
        local res=call("hwSiege",{mode="view"})
        if not res or not res.ok then toast(res and res.error or "Please try again.") return end
        d=res.data or {story=res.story}
        panel.Visible=true
    end
    stamp+=1
    local token=stamp
    if d.rows then task.delay(6,function() if stamp==token then F.clear() end end) end
    story=d.story
    brief.Size=UDim2.fromOffset(328,70)
    if story then
        state=nil
        chip.Visible=false
        header.Text="Channel 30: "..story.voice
        brief.Text=story.line
        for i,line in {"Count the footsteps on the way out.\nRescues repair 22 ward HP.","Break the crown when it rings.\n+20% damage during siege charges.","Let it ring. Decide later."} do
            buttons[i].Text=line buttons[i].Visible=true buttons[i].TextColor3=UC.text
        end
        return
    end
    state=if d.rows then d else nil
    chip.Visible=state~=nil
    local final=d.phase=="throne"
    header.Text=if final then "The Borrowed Voice" else "The Old Crowns"
    chip.Text=(if final then "PLAZA" else "DEFEND CITY").."   "..math.floor((d.time or 0)/60)..string.format(":%02d",(d.time or 0)%60)
    brief.Text=if not state then "Finished Old Crowns? Call an invasion for this server. Friends can join from Defend City. Hold two districts to reach the plaza."
        elseif final then "Rally to Central Plaza. When both circles glow, stand in the clear strip between them."
        else "Tap a district to rally. Beat three waves and its Crown. Send people to safety to repair the ward. Hold two districts."
    local keep={}
    local urgent=false
    for i,b in buttons do
        local row=d.rows and d.rows[i]
        b.Visible=row~=nil or (not state and i==1)
        if not row then b.Text="CALL INVASION" continue end
        local done=row.state=="lost" or row.state=="held"
        if not done then
            keep[row.key]=true
            if not skies[row.key] then skies[row.key]=crown(root,row) end
        end
        b.TextColor3=if done then UC.faint else UC.text
        if row.siegeTime then
            local me=game:GetService("Players").LocalPlayer.Character
            if me and (me:GetPivot().Position-V(unpack(row.at))).Magnitude<170 then
                chip.Text="Hit to "..row.goal.."% HP   "..row.siegeTime.." s"
                urgent=true
            end
        end
        local info=if done then string.upper(row.state) elseif row.boss then row.boss.."  "..row.percent.."%" elseif row.delay>0 then "Breach in "..row.delay.."s" else "Wave "..math.max(1,row.wave).."/3"
        b.Text="<b>"..row.label.."</b>   "..row.count.." here"..(if final or done then "" else "   Ward "..row.hp.."%").."\n"..info
    end
    chip.TextColor3=if urgent then UC.bad else UC.text
    for k,v in skies do if not keep[k] then v:Destroy() skies[k]=nil end end
end
return F
