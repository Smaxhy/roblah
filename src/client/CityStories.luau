-- Two city stories. A destination uses the same direction arrow as the map.
local Audio=require(script.Parent.WorldSfx)
local M={}
local active
function M.close()
    if active then active:Destroy() active=nil end
end
function M.open(gui,call,toast,route,start)
    if active then M.close() if not start then return end end
    local ink=Color3.fromRGB(19,29,44)
    local white=Color3.fromRGB(244,242,234)
    local amber=Color3.fromRGB(255,198,119)
    local mint=Color3.fromRGB(117,229,203)
    local box=Instance.new("Frame")
    active=box
    box.Name="CityStories" box.BackgroundColor3=ink box.ZIndex=93
    box.AnchorPoint=Vector2.new(.5,.5) box.Position=UDim2.fromScale(.5,.5)
    box.Size=UDim2.fromOffset(386,412) box.Parent=gui
    Instance.new("UICorner",box).CornerRadius=UDim.new(0,18)
    local scale=Instance.new("UIScale",box)
    local function resize()scale.Scale=math.min(1,gui.AbsoluteSize.X/404,gui.AbsoluteSize.Y/426)end
    resize()
    local conn=gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    box.Destroying:Connect(function()conn:Disconnect() end)
    local function item(button,text,x,y,w,h,color,size)
        local b=Instance.new(if button then "TextButton" else "TextLabel")
        b.BackgroundTransparency=if button then 0 else 1
        b.BackgroundColor3=Color3.fromRGB(35,52,74)
        b.TextColor3=color b.Text=text b.TextSize=size or 15 b.TextWrapped=true
        b.Font=if button then Enum.Font.GothamBold else Enum.Font.GothamMedium
        b.Position=UDim2.fromOffset(x,y) b.Size=UDim2.fromOffset(w,h) b.ZIndex=94
        if not button then b.TextXAlignment=Enum.TextXAlignment.Left end
        Instance.new("UICorner",b).CornerRadius=UDim.new(0,10)
        b.Parent=box
        return b
    end
    local head=item(false,"CITY STORIES",20,9,310,38,amber,19)
    item(true,"×",334,10,40,36,white,21).Activated:Connect(M.close)
    local who=item(false,"",20,52,346,28,mint,15)
    local words=item(false,"",20,83,346,118,white,16)
    words.TextYAlignment=Enum.TextYAlignment.Top
    local hint=item(false,"",20,202,346,39,amber,13)
    local buttons={}
    local version=0
    local function reset()
        version+=1
        for _,b in buttons do b:Destroy() end
        table.clear(buttons)
        hint.Text=""
    end
    local function option(i,text,cb)
        local b=item(true,text,16,244+(i-1)*54,354,48,white,14)
        buttons[i]=b
        b.Activated:Connect(cb)
        return b
    end
    local function ask(data)
        local r=call("hwStories",data)
        if active~=box then return nil end
        if not r or not r.ok then hint.Text=r and r.error or "Try again." return nil end
        return r
    end
    local menu,show
    function menu()
        reset()
        local r=ask({})
        if not r then return end
        head.Text="CITY STORIES"
        who.Text="After hours   /   Seoul"
        words.Text="Pick a story. Follow the arrow to meet someone, then open Stories again. You can leave and come back without ageing up."
        for i,row in r.list do
            option(i,row.name.."   •   "..(if row.ending then "Read ending" else row.place.."   "..row.n.." / "..row.total),function()show(i)end)
        end
    end
    function show(id)
        reset()
        local r=ask({id=id})
        if not r then return end
        head.Text=r.name
        if r.ending then
            who.Text="Your ending" words.Text=r.ending
            option(1,"Other stories",menu)
            return
        end
        who.Text=r.n.." / 6    "..r.who
        words.Text=r.text
        if not r.here then
            hint.Text="In Seoul, follow the arrow and open Stories again."
            option(1,"Show route to "..r.place,function()
                route(r.place,r.point,id)
                M.close()
            end)
            option(2,"Other stories",menu)
            return
        end
        route(nil)
        local answer=""
        local locked=false
        local rev=version
        local function tone(k)
            Audio.play(if r.notes then "bell.chime" else "bell.hit",nil,{volume=.65,pitch=({.76,.96,1.21})[k]})
            local b=buttons[k]
            b.BackgroundColor3=Color3.fromRGB(36,131,116)
            task.delay(.28,function()if b.Parent then b.BackgroundColor3=Color3.fromRGB(35,52,74) end end)
        end
        local function demo()
            if not r.notes then return end
            locked=true
            hint.Text="Watch and listen…"
            for j=1,#r.notes do
                task.wait(.54)
                if active~=box or version~=rev then return end
                tone(tonumber(r.notes:sub(j,j)))
            end
            task.wait(.35)
            if active~=box or version~=rev then return end
            hint.Text=if r.n==4 then "Your turn. Play it backwards." else "Your turn. Repeat the melody."
            locked=false
        end
        for k,label in r.choices do
            option(k,label,function()
                if locked then return end
                if r.length then
                    tone(k)
                    answer..=tostring(k)
                    hint.Text="Played "..#answer.." / "..r.length
                    if #answer<r.length then return end
                end
                locked=true
                local result=ask({id=id,n=r.n,answer=if r.length then answer else k})
                if not result then
                    answer="" locked=false
                    if r.notes then locked=true task.wait(1) if active==box and rev==version then demo() end end
                    return
                end
                reset()
                Audio.play("holy.chime",nil,{volume=.55})
                words.Text=result.note
                who.Text=if result.done then "Your ending" else r.who
                if result.done then option(1,"Other stories",menu)
                else option(1,"Continue",function()show(id)end) option(2,"Other stories",menu) end
            end)
        end
        demo()
    end
    if start then show(start) else menu() end
end
return M
