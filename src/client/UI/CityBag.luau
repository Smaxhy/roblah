local Bag={}
local Theme=require(script.Parent.Theme)
local Kit=require(script.Parent.Kit)
local C=Theme.colors
-- (docs/GUI.md: the same graphite, the same greys; gold only for a find)
local panel,white,dim,gold=C.panelHi,C.text,C.sub,C.money
local function box(parent,name,w,h)
    local f=Instance.new("Frame")
    f.Name=name f.BackgroundColor3=C.panel f.BorderSizePixel=0 f.ZIndex=22
    f.Size=UDim2.new(.92,0,.82,0) f.AnchorPoint=Vector2.new(.5,.5) f.Position=UDim2.fromScale(.5,.51)
    Instance.new("UISizeConstraint",f).MaxSize=Vector2.new(w,h)
    Instance.new("UICorner",f).CornerRadius=UDim.new(0,12)
    local line=Instance.new("UIStroke",f) line.Color=C.strokeHi line.Transparency=.72
    f.Parent=parent
    return f
end
local function label(f,txt,x,y,w,h,size,col,click)
    local b=Instance.new(if click then "TextButton" else "TextLabel")
    b.BackgroundTransparency=1 b.Text=txt b.TextColor3=col b.TextSize=size b.FontFace=if size>=16 then Theme.fonts.title else Theme.fonts.uiMedium
    b.TextXAlignment=Enum.TextXAlignment.Left b.TextTruncate=Enum.TextTruncate.AtEnd
    b.Size=UDim2.new(if w<0 then 1 else 0,w,0,h) b.Position=UDim2.fromOffset(x,y)
    b.ZIndex=24 b.Parent=f
    if click then b.Activated:Connect(click) end
    return b
end
-- the moment's words for a find: used by the reward and by tools/ui/states
function Bag.findSpec(data)
    local gains={}
    for word in string.gmatch((data.summary or "").."   •   ","(.-)   •   ") do
        if word~="" and #gains<3 then table.insert(gains,{text=word}) end
    end
    local color=Theme.colors.money
    pcall(function()
        local bare=string.match(data.gearId,"^[^+]+") -- (w_<base>_<stars>[_s]+enchants)
        color=require(script.Parent.ItemPreview).rarity(tonumber(string.match(bare,"_(%d)_?s?$")) or 1,string.match(bare,"_s$")~=nil).color
    end)
    return {
        kind="loot",kicker=if data.cache then "Weapon case" else "The boss's hoard",title=data.item or "A weapon",
        sub=if data.sold then "Sold for you: a duplicate, or a full bag." else "It is in your bag. Equip it to use it.",
        color=color,gains=gains,hold=2.4,zIndex=120,sound="unlock",
        badge=function(px)
            local slot=Instance.new("Frame")
            slot.Name="Find" slot.BackgroundTransparency=1 slot.Size=UDim2.fromOffset(px*1.9,px*1.9)
            require(script.Parent.ItemPreview).item(slot,data.gearId,{size=UDim2.fromScale(1,1),frame=false,tag=false,spin=true,zIndex=124})
            return slot
        end,
    }
end
function Bag.find(gui,data)
    local ok,shown=pcall(function()
        local Moments=require(script.Parent.Moments)
        if Moments.busy() then return false end
        Moments.play(gui,Bag.findSpec(data))
        return true
    end)
    return ok and shown==true
end
function Bag.reward(gui,data)
    local prev=gui:FindFirstChild("Spoils")
    if prev then prev:Destroy() end
    -- (a weapon out of a boss's hoard is worth the stage: the weapon itself, turning)
    if data.big and data.gearId and Bag.find(gui,data) then return end
    local f=box(gui,"Spoils",452,if data.gearId then 194 else 130)
    f.ZIndex=110
    f.AnchorPoint=Vector2.new(.5,0) f.Position=UDim2.fromScale(.5,.12)
    local head=if data.cache then "Weapon case" elseif data.big then "The boss's hoard" else "Chest opened"
    label(f,head,16,8,-70,28,18,white)
    Kit.closeButton(f,function() f:Destroy() end,24).Position=UDim2.new(1,-4,0,2)
    local offset=16
    if data.gearId then
        local slot=Instance.new("Frame",f)
        slot.Size=UDim2.fromOffset(94,94) slot.Position=UDim2.fromOffset(14,42)
        slot.BackgroundColor3=panel slot.ZIndex=24 Instance.new("UICorner",slot)
        offset=120
        task.spawn(function()
            local ok=pcall(function() require(script.Parent.ItemPreview).weapon(slot,data.gearId,{size=UDim2.fromScale(1,1)}) end)
            if not ok and slot.Parent then label(slot,"▲",28,16,60,55,36,gold) end
        end)
    end
    local title=label(f,data.item or "Supplies",offset,36,-offset-12,54,16,white)
    title.TextWrapped=true
    local info=label(f,data.summary or "",offset,91,-offset-12,36,13,dim)
    info.TextWrapped=true
    if data.gearId then label(f,if data.sold then "Sold for you: a duplicate, or a full bag." else "It is in your bag. Equip it to use it.",16,145,-28,32,13,dim) end
    local scale=Instance.new("UIScale",f) scale.Scale=.82
    game:GetService("TweenService"):Create(scale,TweenInfo.new(.24,Enum.EasingStyle.Back),{Scale=1}):Play()
    game:GetService("Debris"):AddItem(f,8)
end
function Bag.home(gui,d,call)
    local prev=gui:FindFirstChild("HomeBrief")
    if prev then prev:Destroy() end
    local f=box(gui,"HomeBrief",438,354)
    f.Size=UDim2.fromScale(.85,.91)
    f.ZIndex=80
    local title=label(f,"",18,10,-70,30,18,white)
    local function close() f:Destroy() end
    Kit.closeButton(f,close,24).Position=UDim2.new(1,-6,0,4)
    local list=Instance.new("ScrollingFrame",f)
    list.Name="HomeActions"
    list.Position=UDim2.fromOffset(14,48) list.Size=UDim2.new(1,-28,1,-57)
    list.BackgroundTransparency=1 list.BorderSizePixel=0 list.ScrollBarThickness=4 list.ZIndex=23
    list.ScrollBarImageColor3=C.strokeHi list.CanvasSize=UDim2.new() list.AutomaticCanvasSize=Enum.AutomaticSize.Y
    local function page(name,tip)
        title.Text=name list:ClearAllChildren() list.CanvasPosition=Vector2.zero
        local note=label(list,tip,4,0,-12,48,14,dim)
        note.TextWrapped=true
        return note
    end
    local busy=false
    local function action(name,txt,y,fn,primary)
        local b=label(list,txt,1,y,-9,45,14,if primary then C.onAccent else white,function()
            if busy then return end
            busy=true
            local ok,err=pcall(fn)
            busy=false
            if not ok then warn("[Home] "..tostring(err)) end
        end)
        b.Name=name b.TextWrapped=true b.TextXAlignment=Enum.TextXAlignment.Center
        b.BackgroundTransparency=0 b.BackgroundColor3=if primary then C.accent else panel Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
        return b
    end

    local function upgrades()
        local h=d.house or {}
        local offer=h.offer
        local note=page("Apartment, level "..(h.level or 0).." of 3","You have "..(h.balance or 0).." million won. Upgrades last for this life.")
        local details=label(list,if offer then offer.name..": "..offer.benefit else "Fully upgraded. Each clear earns an extra crystal, frame and lens.",3,54,-8,55,15,gold)
        details.TextWrapped=true
        if offer then
            local confirmed=false
            local buy
            buy=action("Buy","Upgrade for "..offer.cost.." million won",120,function()
                if not confirmed then confirmed=true buy.Text="Confirm: "..offer.cost.." million won" return end
                local res=call("hwGuildHome",{op="upgrade",level=h.level})
                if res and res.ok then d.house=res upgrades()
                else note.Text=(res and res.error) or "Try again." confirmed=false buy.Text="Upgrade for "..offer.cost.." million won" end
            end,true)
        end
        action("Done","Close",173,close)
    end
    upgrades()
end
function Bag.toggle(gui,call)
    local old=gui:FindFirstChild("CityBag")
    if old then old:Destroy() return end
    local f=box(gui,"CityBag",530,508)
    f.Active=true
    local map=gui:FindFirstChild("CityMap")
    if map then map:Destroy() end
    local search=Instance.new("TextBox",f)
    search.Name="Search" search.PlaceholderText="Search by item, slot or rarity"
    search.ClearTextOnFocus=false search.Text="" search.TextColor3=white search.PlaceholderColor3=dim
    search.TextSize=14 search.FontFace=Theme.fonts.uiMedium search.BackgroundColor3=C.panelLo
    search.Position=UDim2.fromOffset(14,86) search.Size=UDim2.new(1,-28,0,33) search.ZIndex=24
    Instance.new("UICorner",search)
    local matches={}
    local function close() f:Destroy() end
    label(f,"Your bag",18,9,-90,32,20,white)
    Kit.closeButton(f,close,25).Position=UDim2.new(1,-6,0,4)
    local info=label(f,"One moment.",18,42,-30,22,13,white)
    local hint=label(f,"Crystals upgrade weapons and enchants at a forge.",18,64,-30,22,12,dim)
    local list=Instance.new("ScrollingFrame",f)
    list.Position=UDim2.fromOffset(12,126) list.Size=UDim2.new(1,-24,1,-138)
    list.BackgroundTransparency=1 list.BorderSizePixel=0 list.ScrollBarThickness=3 list.ZIndex=23
    list.CanvasSize=UDim2.new() list.AutomaticCanvasSize=Enum.AutomaticSize.Y
    local busy=false
    local materials=""
    local function filter()
        local query=string.lower(search.Text)
        local count=0
        for row,keywords in matches do
            row.Visible=string.find(keywords,query,1,true)~=nil
            if row.Visible then count+=1 end
        end
        hint.Text=if count==0 then (if query=="" then "No equipment yet." else "No matching items.") else tostring(count)..(if count==1 then " item" else " items")..", "..materials
        list.CanvasPosition=Vector2.zero
    end
    search:GetPropertyChangedSignal("Text"):Connect(filter)
    local function refresh()
        local data=call("hwBag")
        if not f.Parent then return end
        if not data or not data.ok then info.Text=(data and data.error) or "Bag unavailable" return end
        local cores=0
        for _,n in data.cores do cores+=tonumber(n) or 0 end
        info.Text=string.format("%d crystals    %d cores    %s won",data.crystals,cores,if data.money>=1000 then string.format("%.3g billion",data.money/1000) else tostring(data.money).." million")
        table.clear(matches)
        materials=string.format("%d frames, %d lenses",data.frames or 0,data.lenses or 0)
        table.sort(data.rows,function(a,b)
            if (a.equipped==true)~=(b.equipped==true) then return a.equipped==true end
            return a.name<b.name
        end)
        list:ClearAllChildren()
        local layout=Instance.new("UIListLayout",list) layout.Padding=UDim.new(0,5) layout.SortOrder=Enum.SortOrder.LayoutOrder
        if #data.rows==0 then hint.Text="No equipment yet." end
        for i,item in data.rows do
            local row=Instance.new("Frame",list) row.BackgroundColor3=panel row.LayoutOrder=i row.Size=UDim2.new(1,-6,0,56) row.ZIndex=23
            matches[row]=string.lower(table.concat({item.name,item.slot or "",tostring(item.rarity or ""),if item.equipped then "worn" else "stored"}," "))
            Instance.new("UICorner",row).CornerRadius=UDim.new(0,8)
            local col=if item.equipped then C.accent elseif item.stars==3 then gold else dim
            label(row,if item.slot=="weapon" then "▲" elseif item.slot=="charm" then "★" else "◇",10,0,28,56,20,col)
            label(row,item.name,42,5,-126,24,14,white)
            local meta=string.upper(tostring(item.rarity or item.slot or "gear"))
            if item.stars then meta..="   "..string.rep("★",item.stars).."   Power "..tostring(item.shown or math.floor((item.power or 0)*10+.5)) end
            if item.level then meta..="   Lv "..tostring(item.level) end
            label(row,meta,42,29,-126,20,11,col)
            local function swap()
                if busy or (item.equipped and not item.wearable) then return end
                busy=true
                local res=call(if item.equipped then "wearRemove" elseif item.wearable then "wearEquip" else "equipGear",{id=item.id,slot=item.slot})
                if f.Parent then
                    if res and res.ok then hint.Text=(if item.equipped then "Removed " else "Equipped ")..item.name refresh()
                    else hint.Text=(res and res.error) or "Could not equip this item." end
                end
                busy=false
            end
            label(row,if item.equipped then (if item.wearable then "REMOVE" else "WORN") else "EQUIP",0,0,66,56,12,col,swap).Position=UDim2.new(1,-69,0,0)
        end
        filter()
    end
    refresh()
end
function Bag.titles(gui,call)
    local old=gui:FindFirstChild("CityTitles")
    if old then old:Destroy() return end
    local f=box(gui,"CityTitles",440,430)
    local function close() f:Destroy() end
    label(f,"Titles",16,8,-96,33,20,white)
    Kit.closeButton(f,close,25).Position=UDim2.new(1,-6,0,4)
    local hint=label(f,"One moment.",16,44,-30,24,13,dim)
    local list=Instance.new("ScrollingFrame",f)
    list.Position=UDim2.fromOffset(12,78) list.Size=UDim2.new(1,-24,1,-88)
    list.BackgroundTransparency=1 list.BorderSizePixel=0 list.ScrollBarThickness=3 list.ZIndex=23
    list.CanvasSize=UDim2.new() list.AutomaticCanvasSize=Enum.AutomaticSize.Y
    local busy=false
    local function paint(res)
        if not f.Parent then return end
        local state=res and res.prog and res.prog.state
        if not state then hint.Text=(res and res.error) or "No record yet." return end
        list:ClearAllChildren()
        local layout=Instance.new("UIListLayout",list) layout.Padding=UDim.new(0,6) layout.SortOrder=Enum.SortOrder.Name
        local defs=require(game.ReplicatedStorage.LifeSim.Hunter.Progression).titleById
        local count=0
        for id,owned in state.titles or {} do
            local def=defs[id]
            if not owned or not def then continue end
            count+=1
            local worn=state.title==id
            local button=label(list,"   "..def.name..(if worn then "   (worn, tap to take off)" else ""),0,0,-8,44,14,if worn then C.accent else white,function()
                if busy then return end
                busy=true
                local result=call("hwProgTitle",if worn then {} else {id=id})
                busy=false
                paint(result)
            end)
            button.Name=(if worn then "0" else "1")..def.name
            button.BackgroundTransparency=0 button.BackgroundColor3=panel
            Instance.new("UICorner",button).CornerRadius=UDim.new(0,8)
        end
        hint.Text=if count==0 then "Earn titles by completing milestones in the skill tree." else tostring(count).." unlocked. Tap a title to wear it."
    end
    paint(call("hwProg"))
end
return Bag