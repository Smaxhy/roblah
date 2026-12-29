local Desk={}
local V,C,U=Vector3.new,Color3.fromRGB,UDim2
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local Theme=require(script.Parent.UI.Theme)
local Kit=require(script.Parent.UI.Kit)
-- (the battle's own colours are for the lights in the sky; the screen is UI/Kit's)
local slate,paper,honey,mint=C(35,49,71),C(232,239,248),C(255,196,109),C(102,240,208)
local panel,chip,beacon,token,sky,skyOrigin,warId,tickNo
local function close()
    if panel then panel.close() panel=nil end
end
function Desk.clear()
    close()
    if chip then chip:Destroy() chip=nil end
    if beacon then beacon:Destroy() beacon=nil end
    if sky then sky:Destroy() sky=nil end
    token=nil
end
function Desk.open(gui,call,toast)
    if panel and panel.frame.Parent then close() return end
    local w=Kit.window({parent=gui,name="StreetWar",title="Street war",size=Vector2.new(520,660),zIndex=94})
    panel=w
    local feed=w.body
    local order=0
    local function nextOrder() order+=1 return order end
    local locked=false
    local asking
    -- (UI/Kit ask: shapes while it comes, a line when it is slow, TRY AGAIN when it doesn't)
    asking=Kit.ask({parent=feed,shape="rows",count=4,go=false,closed=function() return panel~=w or not w.frame.Parent end,ask=function()
        return Kit.good(call("hwStreetWar",{mode="view"}))
    end,show=function(data)
    w.clear()
    order=0
    local status=Kit.note(feed,if data.id then "The city is under attack. Join your friends at the marked district." else "Start a battle in the streets. Everyone in this city can join.",nextOrder())
    if data.offer and not data.choice then
        status.Text="Who gets the train recording? Pick once for this life."
        for i,path in {"engineer","hunter"} do
            Kit.row({parent=feed,order=nextOrder(),title=if i==1 then "Station crew" else "Hunters",sub=if i==1 then "22% faster objectives" else "14% more damage to rogue leaders",open=true,onClick=function()
                if locked then return end
                locked=true
                local result=call("hwStreetWar",{mode="choose",path=path})
                locked=false
                if result and result.ok then asking.go()
                else toast(result and result.error or "Try again.") end
            end})
        end
    end
    -- (each chapter a card with its sign: what happens, whether you won it, one button)
    local SIGN={"act.run","act.mic","act.shield","misc.bell"}
    local cards,first={},true
    for i,row in data.rows do
        local active=i==data.chapter
        local able=active or not data.id
        local main=active or (able and not data.id and not row.done and first)
        if able and not row.done then first=false end
        table.insert(cards,{id=i,icon=SIGN[i] or "misc.fight",tint=if row.done then Theme.colors.good else Theme.tint.red,ring=if active then Theme.colors.accent else nil,title=i..". "..tostring(row.name),line=tostring(row.summary),
            tag=if active then {"Now",Theme.tint.red} elseif row.done then {"Won",Theme.colors.good} else nil,
            buttons=if able then {{if active then "Rally here" elseif row.done then "Play again" else "Start battle",function()
                if locked then return end
                locked=true
                local reply=call("hwStreetWar",{mode=if active then "join" else "start",id=data.id,chapter=i})
                locked=false
                if reply and reply.ok then if panel==w then close() end
                else toast(reply and reply.error or "Try again shortly.") end
            end,if main then "primary" else "secondary",name="Battle"..i}} else nil})
    end
    Kit.deals(feed,nextOrder(),cards,{name="Chapters",prefix="Chapter_",cols=1})
    end})
    asking.go()
end
local function shard(parent,cf,size,tint,shape,material)
    local o=Instance.new("Part")
    o.Anchored=true o.CanQuery=false o.CanCollide=false o.CanTouch=false o.CastShadow=false
    o.CFrame=cf o.Size=size o.Color=tint o.Material=material or Enum.Material.Neon
    if shape then o.Shape=shape end
    -- (light is light, never a lit block: client/FxShipped)
    if o.Material==Enum.Material.Neon then (require(script.Parent.FxShipped) :: any).wear(o) end
    o.Parent=parent
    return o
end
local CF,A=CFrame.new,CFrame.Angles
local FX=require(script.Parent.CombatFx)
local colors={C(255,192,100),C(90,205,255),C(217,142,255),C(90,247,186)}
local cues={"city.blat","volt.static","blade.draw","bell.hit"}
local danger=C(255,119,93)
local function animate(part,time,props)
    Tween:Create(part,TweenInfo.new(time,Enum.EasingStyle.Linear),props):Play()
end
local function fleeting(parent,frame,size,tint,time,to,alpha,material)
    local o=shard(parent,frame,size,tint,nil,material)
    o.Transparency=alpha or .12
    animate(o,time,{CFrame=to,Transparency=1})
    Debris:AddItem(o,time+.1)
    return o
end
local function destroyScene()
    if beacon then beacon:Destroy() beacon=nil end
    if sky then sky:Destroy() sky=nil end
    token=nil
end
-- The skyline belongs to the district, not the moving target.
local function skyline(parent,d,origin,shade,small)
    local anchor=Instance.new("Folder")
    anchor.Name="LineNineSky" anchor.Parent=parent
    if d.chapter==1 then
        -- The missing line crosses high above the evacuation route.
        for s=-1,1,2 do
            shard(anchor,CF(origin+V(0,38,16+s*3)),V(172,.25,.35),shade).Transparency=.53
        end
        for i=-3,3 do
            shard(anchor,CF(origin+V(i*24,37.6,16)),V(2,.6,11),shade).Transparency=.7
        end
    elseif d.chapter==2 then
        for s=-1,1,2 do
            local tip=origin+V(27*s,40,0)
            for side=-1,1,2 do
                shard(anchor,CF(tip+V(side*2,-11,0))*A(0,0,side*.17),V(.6,24,.6),shade).Transparency=.44
            end
            shard(anchor,CF(tip),V(2,2,2),paper,Enum.PartType.Ball)
        end
    elseif d.chapter==3 then
        -- Paired inspection drones track the escaping couriers.
        for s=-1,1,2 do
            local at=origin+V(21*s,29,-14*s)
            local hull=shard(anchor,CF(at),V(5,1.2,3),slate,Enum.PartType.Wedge,Enum.Material.Metal)
            shard(anchor,CF(at-V(0,.72,0)),V(1.3,.8,1.3),shade,Enum.PartType.Ball)
            for i=-1,1,2 do
                local rotor=shard(anchor,CF(at+V(3*i,.55,0))*A(0,0,math.pi*.5),V(.2,4.2,4.2),shade,Enum.PartType.Cylinder)
                rotor.Transparency=.5
            end
        end
    else
        -- Broken bronze bell suspended inside a gate.
        local at=origin+V(0,40,0)
        for _,row in {{3,4,7},{0,3,9},{-2,1.5,12},{-3, .45,13}} do
            local drum=shard(anchor,CF(at+V(0,row[1],0))*A(0,0,math.pi*.5),V(row[2],row[3],row[3]),if row[1]==-3 then shade else honey,Enum.PartType.Cylinder,if row[1]~=-3 then Enum.Material.Metal else nil)
        end
        shard(anchor,CF(at-V(0,4,0)),V(3,3,3),shade,Enum.PartType.Ball)
        for i=1,if small then 8 else 16 do
            local a=i*math.pi/(if small then 4 else 8)
            local piece=shard(anchor,CF(at)*A(0,0,a)*CF(0,12,0),V(3.3,.46,.65),shade)
            piece.Transparency=.24
        end
    end
    return anchor
end
local function signal(d,shade,small,sound)
    local at=skyOrigin
    if d.chapter==1 then
        if tickNo%8~=1 then return end
        -- Windows drift through the skyline as the phantom train passes.
        for car=0,if small then 1 else 2 do
            local base=CF(at+V(-53-23*car,42,16))
            local function train(offset,size,color,alpha)
                local frame=base*CF(offset)
                fleeting(sky,frame,size,color,3.7,frame+V(162,0,0),alpha)
            end
            train(V(),V(22,7,9),shade,.78)
            train(V(0,-2.7,0),V(22,.25,9.5),paper,.39)
            for j=-2,2 do train(V(j*4,1,0),V(3,2.3,9.1),shade,.24) end
        end
        sound("gate.swoosh",at+V(0,32,0),.31,.68)
    elseif d.chapter==2 and tickNo%3==1 then
        local a,b=at+V(-27,40,0),at+V(27,40,0)
        FX.bolt(a,b,{width=.46,life=.54,color=shade,jitter=.095})
        FX.shockRing(if tickNo%2==1 then a else b,shade,16,{dur=1.2,normal=Vector3.zAxis})
        if not d.leader then FX.streak(d.point+V(0,3,0),if tickNo%2==1 then a else b,shade,.24,.55) end
    elseif d.chapter==3 then
        local s=if tickNo%2==1 then -1 else 1
        local origin=at+V(21*s,28,-14*s)
        local towards=d.point+V(0,1.4,0)
        if (origin-towards).Magnitude>.1 then
            local rod=shard(sky,CFrame.lookAt((origin+towards)*.5,towards),V(.18,.18,(origin-towards).Magnitude),shade)
            rod.Transparency=.54
            animate(rod,.9,{Transparency=1}) Debris:AddItem(rod,1)
        end
    elseif d.chapter==4 and tickNo%5==1 then
        FX.shockRing(at+V(0,36,0),shade,34,{r0=5,dur=1.55})
        sound("bell.hit",at+V(0,20,0),.36,.59)
        for i=1,if small then 4 else 9 do
            local a=i*2.4
            local f=CF(at+V(math.sin(a)*8,34,math.cos(a)*8))*A(0,a,a)
            fleeting(sky,f,V(.45,1.6,.36),shade,2.2,(f+V(math.sin(a)*14,-29,math.cos(a)*14))*A(1,1,0))
        end
    end
    if d.danger and d.danger>0 and d.danger<=5 then
        if d.danger==5 or d.danger==2 then sound("gate.alarm",at,.36,1.1) end
        local offset=V(math.sin(d.time*7)*45,0,math.cos(d.time*7)*45)
        local start=at+V(0,83,0)+offset
        FX.bolt(start,start+V(-10,-36,8),{color=danger,width=.72,life=.48,jitter=.08})
    end
end
function Desk.update(gui,root,call,toast,sound,d)
    if d.clear then Desk.clear() return end
    if not chip or not chip.Parent then
        local T=Theme.colors
        chip=Kit.new("TextButton",{Name="Rally",Text="",AutoButtonColor=false,AnchorPoint=Vector2.new(.5,0),Position=U.new(.5,0,0,46),Size=U.new(.85,0,0,46),BackgroundColor3=T.panel,BackgroundTransparency=.1,BorderSizePixel=0,ZIndex=19,Parent=gui},{
            Kit.new("UISizeConstraint",{MaxSize=Vector2.new(380,46)}),Kit.corner(10),
        })
        chip.Activated:Connect(function()Desk.open(gui,call,toast)end)
        for i=1,2 do
            Kit.new("TextLabel",{Name="Line"..i,BackgroundTransparency=1,Position=U.fromOffset(12,if i==1 then 4 else 24),Size=U.new(1,-24,0,if i==1 then 20 else 17),Text="",FontFace=if i==1 then Theme.fonts.display else Theme.fonts.uiMedium,TextSize=if i==1 then 14 else 12,TextScaled=true,TextColor3=if i==1 then T.text else T.sub,ZIndex=20,Parent=chip},{Kit.new("UITextSizeConstraint",{MaxTextSize=if i==1 then 14 else 12,MinTextSize=12})})
        end
        Kit.stroke(T.strokeHi,1,Kit.KEYLINE).Parent=chip
    end
    local ch=game:GetService("Players").LocalPlayer.Character
    local pos=ch and ch.PrimaryPart
    local dist=if pos then (pos.Position-d.point).Magnitude else math.huge
    local cam=workspace.CurrentCamera
    local small=cam and cam.ViewportSize.X<820
    local shade=if d.rescue then honey elseif d.leader then danger else colors[d.chapter] or mint
    local clock=string.format("%d:%02d",math.floor(d.time/60),d.time%60)
    local arrow=""
    if dist>15 and pos and cam then
        local relative=cam.CFrame:VectorToObjectSpace((d.point-pos.Position)*V(1,0,1))
        -- (words: the diagonal arrows are not in every font)
        arrow=({"Ahead","Right","Behind","Left"})[math.floor(math.atan2(relative.X,-relative.Z)*2/math.pi+.5)%4+1]..", "..math.floor(dist).." m   "
    end
    local warn=d.danger and d.danger>0 and d.danger<=5
    chip.UIStroke.Color=if warn then danger else Theme.colors.strokeHi
    chip.UIStroke.Transparency=if warn then .2 else Kit.KEYLINE
    chip.Line1.TextColor3=Theme.colors.text
    chip.Line2.TextColor3=if warn then Theme.colors.bad else Theme.colors.sub
    chip.Line1.Text=if dist>155 then d.title..". Tap to join" else d.line
    chip.Line2.Text=if dist>155 then "Street war, chapter "..d.chapter.."   "..clock else
        arrow..clock.."   "..(if warn then "Collapse in "..d.danger.." s" else "Buildings lost: "..d.fall)
    if dist>230 then destroyScene() return end
    local center=d.point+V(0,if not d.rescue and (d.leader or d.chapter==3) then -2.5 else .31,0)
    if not sky or not sky.Parent or warId~=d.id then
        destroyScene()
        skyOrigin=d.origin or d.point
        warId=d.id tickNo=0
        sky=skyline(root,d,skyOrigin,colors[d.chapter] or mint,small)
    end
    local key=tostring(d.id)..tostring(d.leader)..tostring(d.rescue)
    if not beacon or not beacon.Parent or key~=token then
        if beacon then beacon:Destroy() end
        token=key
        beacon=Instance.new("Model") beacon.Name="LineNine"
        local r=if d.rescue then 10 elseif d.leader or d.chapter==3 then 4 else 12
        local n=if small then 12 else 24
        for i=1,n do
            local cf=CF(center)*A(0,i*math.pi*2/n,0)*CF(0,0,r)
            local edge=shard(beacon,cf,V(r*5.6/n,.16,.26),shade)
            if i%(n/6)==0 then
                local post=shard(beacon,cf+V(0,1.1,0),V(.18,2.2,.18),shade)
                post.Transparency=.48
            end
            edge.Transparency=.13
        end
        for s=-1,1,2 do
            shard(beacon,CF(center+V(s*.75,10,0))*A(0,0,s*.75),V(2.35,.42,.42),shade)
        end
        beacon.WorldPivot=CF(center)
        beacon.Parent=root
        sound(if d.leader then "gate.whomp" else cues[d.chapter],center,.72,.93)
        -- (only those who are there need it on the screen: client/Notices)
        toast(if d.rescue then "Hold the gold circle for three seconds to save a building." else d.sub,{notice=if dist<155 then "fight" else "news",key="war|"..key})
        if d.leader and not d.rescue then
            for i=1,6 do
                local f=CF(center)*A(0,i*math.pi/3,0)*CF(0,7,6)
                fleeting(sky,f,V(.5,14,1),shade,1.1,f+V(0,8,0))
            end
        end
    end
    if d.chapter==2 and not d.leader and (beacon:GetPivot().Position-center).Magnitude>4 then
        sound("bell.chime",center,.85,1.22)
        FX.sparks(center+V(0,2,0),shade,12)
    end
    beacon:PivotTo(CF(center))
    tickNo+=1
    signal(d,shade,small,sound)
end
return Desk

