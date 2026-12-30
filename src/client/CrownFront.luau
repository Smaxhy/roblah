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
--[[ THE WINDOW "Defend the city" (UI/Kit's one window; Kit.ask: soft shapes while the answer is on its way, a
line when it is slow, TRY AGAIN when it doesn't come). It shows one of three things: nobody attacks (what it
is, and one button that calls it), the three districts with a way to each, or the call on channel 30. While
the attack is on the server says how it stands every second: the words and the bars change in their places,
and the page is only made again when a district is won, lost or its boss comes. ]]
local up:any=nil       -- the window that is open: { w, ask, sign, rows }
local chip:any=nil     -- DEFEND CITY, over the street while the attack is on (client/HudSlots gives it its place)
local skies={}
local state:any,stamp=nil,0
local locked=false
local env:any=nil      -- { gui, root, call, toast, sound }

local function gone(): boolean
    return up==nil or not up.w.frame.Parent
end
local function close()
    local u=up
    up=nil
    if u then u.w.close() end
end
function F.clear()
    stamp+=1
    for k,v in skies do v:Destroy() skies[k]=nil end
    if chip then chip.Visible=false end
    state=nil
    if not gone() then close() end
end

-- how a district stands, in a few words -> words, how full its bar is, the bar's colour
local function told(row:any): (string,number,Color3)
    if row.state=="held" then return "Won. It is safe now.",1,UC.good end
    if row.state=="lost" then return "Lost. Help the others.",0,UC.bad end
    if row.siegeTime then return "Hit it down to "..tostring(row.goal).."% in "..row.siegeTime.." s, or a tower falls!",(row.percent or 0)/100,UC.bad end
    if row.boss then return row.boss..": "..tostring(row.percent).."% health left",(row.percent or 0)/100,UC.bad end
    if row.delay>0 then return "They break in here in "..row.delay.." s",(row.hp or 0)/100,UC.accent end
    return "Wave "..math.max(1,row.wave).." of 3. Shield "..row.hp.."%",(row.hp or 0)/100,UC.accent
end
local function there(row:any): string
    return if row.count==1 then "1 Hunter here" else row.count.." Hunters here"
end
local function clock(t:number?): string
    return string.format("%d:%02d",math.floor((t or 0)/60),(t or 0)%60)
end
-- (one press at a time, and what comes back goes on the page)
local function press(payload:any,then_:(any)->())
    if locked then return end
    locked=true
    local res=env.call("hwSiege",payload)
    locked=false
    if not res or not res.ok then
        env.toast(res and res.error or "No answer. Try again.")
        return
    end
    then_(res)
end

-- nobody attacks: what it is, and one button that starts it
local function quiet(w:any,can:boolean)
    local list=w.body
    Kit.note(list,"Three Crown monsters break into three districts. Everyone in this city fights together.",1)
    Kit.section(list,"How you win",2)
    for i,step in {{"Go to a district","Beat three waves there, then its Crown"},{"Bring people to safety","It repairs the district's shield"},{"Win two districts","Then the last fight starts at the plaza"}} do
        Kit.row({parent=list,name="Step"..i,order=2+i,title=i..". "..step[1],sub=step[2]})
    end
    Kit.note(list,if can then "Friends in this city can join from here." else "To call it, finish The Old Crowns in your life first. You can join one that a friend calls.",9)
    Kit.button({name="CallInvasion",text="Call the invasion",style="primary",enabled=can,size=UDim2.new(1,0,0,56),order=10,zIndex=list.ZIndex+1,parent=list,onClick=function()
        press({mode="start"},function(res)
            if res.data then F.on(env.gui,env.root,env.call,env.toast,env.sound,res.data) end
        end)
    end})
end

-- the call on channel 30: what they ask, two answers, or later
local function ring(w:any,story:any)
    local list=w.body
    w.title.Text="Channel 30: "..story.voice
    Kit.note(list,story.line,1)
    for i,c in {{"shelter","Count the footsteps on the way out.","From now on people you save repair more of the shield"},{"strike","Break the crown when it rings.","From now on you hit a Crown 20% harder while it charges"}} do
        Kit.row({parent=list,name="Choice"..i,order=1+i,title=c[2],sub=c[3],open=true,onClick=function()
            press({mode="reply",choice=c[1]},function(res)
                if state or gone() then env.toast(res.note) return end
                env.sound("holy.chime",nil,.76,1.08)
                w.clear()
                w.title.Text="The call has ended"
                Kit.note(list,res.note,1)
                Kit.button({name="Done",text="Done",style="primary",size=UDim2.new(1,0,0,44),order=2,zIndex=list.ZIndex+1,parent=list,onClick=close})
            end)
        end})
    end
    Kit.button({name="Choice3",text="Decide later",style="ghost",size=UDim2.new(1,0,0,44),order=9,zIndex=list.ZIndex+1,parent=list,onClick=close})
end

-- the attack: how long it still goes, and a card for each district with the way there
local function sign(d:any): string
    local out={tostring(d.phase)}
    for _,row in d.rows do table.insert(out,row.label..row.state..tostring(row.boss)..tostring(row.siegeTime~=nil)) end
    return table.concat(out,"|")
end
local function front(w:any,d:any)
    local list=w.body
    local final=d.phase=="throne"
    local now=sign(d)
    if up.sign~=now or not (up.left and up.left.Parent) then
        up.sign=now
        w.clear()
        w.title.Text=if final then "The last fight" else "Defend the city"
        up.left=Kit.note(list,"",1)
        local items={}
        for i,row in d.rows do
            local words,fill,color=told(row)
            local over=row.state=="held" or row.state=="lost"
            table.insert(items,{id=i,title=row.label,line=words,icon="act.shield",tint=palette[row.key],dim=over,
                bar={fill,nil,color},facts=if over then nil else {{there(row),UC.sub}},
                buttons=if over then nil else {{"Go there",function()
                    press({mode="join",id=state and state.id,phase=state and state.phase,index=i},close)
                end,if final then "primary" else "secondary",name="Go"..i}}})
        end
        up.grid,up.rows=Kit.deals(list,2,items,{name="Districts",prefix="District_",cols=1})
        Kit.note(list,if final then "When both circles glow, stand in the clear ring between them." else "Win two of the three. Beat three waves in a district and its Crown comes.",3)
    end
    up.left.Text=(if final then "Everybody to the plaza! " else "")..clock(d.time).." left"
    for i,row in d.rows do
        local h=up.rows[i]
        if h then
            local words,fill,color=told(row)
            if h.line then h.line.Text=words end
            if h.bar then h.bar.set(fill,true) h.bar.fill.BackgroundColor3=color end
            local facts=h.frame:FindFirstChild("Facts")
            local fact=facts and facts:FindFirstChild("Fact1")
            local label=fact and (if fact:IsA("TextLabel") then fact else fact:FindFirstChildWhichIsA("TextLabel",true))
            if label then label.Text=there(row) end
        end
    end
end
local function draw(d:any)
    local w=up.w
    if d.rows then front(w,d) return end
    up.sign=nil
    w.clear()
    w.title.Text="Defend the city"
    if d.story then ring(w,d.story) else quiet(w,d.can~=false) end
end
local function openWindow()
    if not gone() then return end
    local w=Kit.window({parent=env.gui,name="OldCrowns",title="Defend the city",size=Kit.FRAME.card,zIndex=94,onClose=function() if up then up=nil end end})
    up={w=w,rows={}}
    local mine=up
    up.ask=Kit.ask({parent=w.body,shape="rows",count=4,go=false,closed=function() return up~=mine or not w.frame.Parent end,ask=function()
        local res,why=Kit.good(env.call("hwSiege",{mode="view"}))
        if not res then return nil,why end
        return res.data or {story=res.story,can=res.can~=false}
    end,show=function(d)
        -- (both at once: the fight is on, and somebody is on the line)
        if d.rows then F.on(env.gui,env.root,env.call,env.toast,env.sound,d) else draw(d) end
    end})
    up.ask.go()
end

function F.on(gui,root,call,toast,sound,d)
    env={gui=gui,root=root,call=call,toast=toast,sound=sound}
    if d.incoming then
        sound("bell.ring",nil,.8,.84)
        toast("Open Defend City to answer your younger self.",{notice="important",title="CHANNEL 30",key="channel30"})
        return
    end
    if d.message then toast(d.message,{notice="say"}) return end
    if d.star or d.fall or d.impact then effects(root,d,sound) return end
    if d.closed then F.clear() return end
    if not chip or not chip.Parent then
        chip=Kit.new("TextButton",{Name="DefendCity",Text="DEFEND CITY",AutoButtonColor=true,Visible=false,AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,47),Size=UDim2.fromOffset(190,36),BackgroundColor3=UC.panel,BackgroundTransparency=.1,BorderSizePixel=0,TextColor3=UC.text,FontFace=Theme.fonts.display,TextSize=14,ZIndex=56,Parent=gui},{Kit.corner(10),Kit.stroke(UC.strokeHi,1,Kit.KEYLINE)})
        chip.Activated:Connect(function() if gone() then openWindow() else close() end end)
    end
    if d.open then openWindow() return end
    if not d.rows then return end
    -- (no news of it for six seconds: it is over, or you are somewhere else)
    stamp+=1
    local token=stamp
    task.delay(6,function() if stamp==token then F.clear() end end)
    state=d
    chip.Visible=true
    chip.Text=(if d.phase=="throne" then "TO THE PLAZA" else "DEFEND CITY").."   "..clock(d.time)
    local keep={}
    local urgent=false
    for _,row in d.rows do
        if row.state~="lost" and row.state~="held" then
            keep[row.key]=true
            if not skies[row.key] then skies[row.key]=crown(root,row) end
        end
        if row.siegeTime then
            local me=game:GetService("Players").LocalPlayer.Character
            if me and (me:GetPivot().Position-V(unpack(row.at))).Magnitude<170 then
                chip.Text="Hit to "..row.goal.."% HP   "..row.siegeTime.." s"
                urgent=true
            end
        end
    end
    chip.TextColor3=if urgent then UC.bad else UC.text
    for k,v in skies do if not keep[k] then v:Destroy() skies[k]=nil end end
    if not gone() and up.ask.shown then draw(d) elseif not gone() then up.ask.set(d) end
end
return F
