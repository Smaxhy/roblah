-- City dock sheets share one focus and one request at a time.
return function(gui,make,call,C,player,toast,mode)
 local old=gui:FindFirstChild("TravelDesk")
 if old then
    local same=old:GetAttribute("Mode")==mode
    old:Destroy()
    if same then return end
 end
 local shop=mode=="shop"
 local panel=make("Frame",{Name="TravelDesk",Size=UDim2.fromScale(.92,.8),Position=UDim2.fromScale(.5,.5),AnchorPoint=Vector2.new(.5,.5),BackgroundColor3=C.panel,ZIndex=100},gui)
 panel:SetAttribute("Mode",mode)
 make("UICorner",{CornerRadius=UDim.new(0,14)},panel)
 make("UISizeConstraint",{MaxSize=Vector2.new(418,446)},panel)
 local function label(parent,text,sz,height)
    return make("TextLabel",{Size=UDim2.new(1,-12,0,height),Text=text,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,Font=Enum.Font.GothamMedium,TextColor3=Color3.fromRGB(224,240,252),TextSize=sz,BackgroundTransparency=1,ZIndex=101},parent)
 end
 label(panel,if shop then "Potion shop" else "Play together",19,48).Position=UDim2.fromOffset(16,0)
 local close=make("TextButton",{Text="Close ×",TextSize=15,TextColor3=C.accentHi,Font=Enum.Font.GothamBold,BackgroundTransparency=1,Position=UDim2.new(1,-85,0,0),Size=UDim2.fromOffset(80,48),ZIndex=102},panel)
 close.Activated:Connect(function() panel:Destroy() end)
 local list=make("ScrollingFrame",{BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,Size=UDim2.new(1,-28,1,-65),Position=UDim2.fromOffset(16,52),AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),ZIndex=101},panel)
 make("UIListLayout",{Padding=UDim.new(0,7),SortOrder=Enum.SortOrder.LayoutOrder},list)
 local status=label(list,"Checking…",15,62)
 local busy=false
 local function button(title,i,fn)
    local b=make("TextButton",{LayoutOrder=i,Text=title,Font=Enum.Font.GothamBold,TextSize=14,TextTruncate=Enum.TextTruncate.AtEnd,TextColor3=C.accentHi,BackgroundColor3=Color3.fromRGB(32,54,76),Size=UDim2.new(1,-8,0,49),ZIndex=102},list)
    make("UICorner",{CornerRadius=UDim.new(0,9)},b)
    b.Activated:Connect(function()
        if busy or not panel.Parent then return end
        busy=true
        local ok=pcall(fn)
        if not ok and panel.Parent then status.Text="Could not connect. Please try again." end
        busy=false
    end)
    return b
 end
 if shop then
    local detail=label(list,"One extra potion for your next raid. Choose how to pay.",14,46)
    detail.LayoutOrder=1
    local cash,gems
    local function refresh(price)
        local result=call("hwApothecary",{buy=price})
        if not panel.Parent then return end
        if not result or not result.ok then status.Text=(result and result.error) or "Shop unavailable. Reopen to check your bag." return end
        status.Text=string.format("%s\n%s million won   •   %d crystals",if result.packed then "Ready! One extra potion packed." else "Your wallet",tostring(result.money),result.crystals)
        cash.Visible=not result.packed and result.money>=2
        gems.Visible=not result.packed and result.crystals>=4
        if result.packed then detail.Text="You can pack one extra. It goes into your bag when a raid starts."
        elseif not cash.Visible and not gems.Visible then detail.Text="Save 2 million won or collect 4 crystals to buy a potion." end
    end
    cash=button("Buy 1   •   2 million won",2,function() refresh("won") end)
    gems=button("Buy 1   •   4 crystals",3,function() refresh("crystals") end)
    cash.Visible,gems.Visible=false,false
    label(list,"Drink to heal 24% of your health and 10% for friends within 18 studs. Wait 7 seconds between drinks. Once per run, a spare potion can save you at 18% health.",14,106).LayoutOrder=4
    refresh(nil)
    return
 end
 status.Text="Looking for friends in this server…"
 button("Invite Roblox friends",1,function()
    local service=game:GetService("SocialService")
    if service:CanSendGameInviteAsync(player) and panel.Parent then service:PromptGameInvite(player) panel:Destroy()
    else status.Text="Invites unavailable. Friends can join from Roblox if their settings allow it." end
 end)
 button("Open party menu",2,function()
    panel:Destroy()
    require(script.Parent.UI.PartySheet).open(gui,call,{toast=toast,currency="million won"})
 end)
 local count=0
 for _,p in game:GetService("Players"):GetPlayers() do
    if p==player then continue end
    if not panel.Parent then return end
    local ok,yes=pcall(function() return player:IsFriendsWithAsync(p.UserId) end)
    if ok and yes and p.Parent and panel.Parent then
        count+=1
        button("Meet @"..p.Name.."   →",count+2,function()
            local res=call("meetFriend",{uid=p.UserId})
            if res and res.ok then panel:Destroy() toast("Together! Open Party or head to a Gate.",C.good)
            else status.Text=(res and res.error) or "Can't meet right now." end
        end)
    end
 end
 if panel.Parent then status.Text=if count>0 then "Tap Meet to travel to a friend. Walk to a Gate together to start a raid." else "Invite a friend. Both enter the city, then reopen Friends to meet." end
end
