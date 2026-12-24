-- City dock sheets share one focus and one request at a time.
return function(gui,make,call,C,player,toast,mode)
 local old=gui:FindFirstChild("TravelDesk")
 if old then
    local same=old:GetAttribute("Mode")==mode
    old:Destroy()
    if same then return end
 end
 local Kit=require(script.Parent.UI.Kit)
 local shop=mode=="shop"
 local w=Kit.window({parent=gui,name="TravelDesk",title=if shop then "Potion shop" else "Bring a friend",size=Vector2.new(430,if shop then 420 else 480),zIndex=100})
 local panel=w.frame
 panel:SetAttribute("Mode",mode)
 local list=w.body
 local status=Kit.note(list,"One moment.",0)
 local busy=false
 local function button(title,i,fn,style)
    return (Kit.button({text=title,plain=true,style=style or "secondary",size=UDim2.new(1,0,0,46),textSize=14,order=i,zIndex=list.ZIndex+1,parent=list,onClick=function()
        if busy or not panel.Parent then return end
        busy=true
        local ok=pcall(fn)
        if not ok and panel.Parent then status.Text="Could not connect. Please try again." end
        busy=false
    end}))
 end
 if shop then
    local detail=Kit.note(list,"One extra potion for your next raid. Choose how to pay.",1)
    local cash,gems
    local function refresh(price)
        local result=call("hwApothecary",{buy=price})
        if not panel.Parent then return end
        if not result or not result.ok then status.Text=(result and result.error) or "Shop unavailable. Reopen to check your bag." return end
        status.Text=string.format("%s%s million won and %d crystals.",if result.packed then "Ready. One extra potion is packed. You have " else "You have ",tostring(result.money),result.crystals)
        cash.Visible=not result.packed and result.money>=2
        gems.Visible=not result.packed and result.crystals>=4
        if result.packed then detail.Text="You can pack one extra. It goes into your bag when a raid starts."
        elseif not cash.Visible and not gems.Visible then detail.Text="Save 2 million won or collect 4 crystals to buy a potion." end
    end
    cash=button("Buy 1 for 2 million won",2,function() refresh("won") end,"primary")
    gems=button("Buy 1 for 4 crystals",3,function() refresh("crystals") end)
    cash.Visible,gems.Visible=false,false
    Kit.note(list,"Drink to heal 24% of your health and 10% for friends within 18 studs. Wait 7 seconds between drinks. Once per run, a spare potion can save you at 18% health.",4)
    refresh(nil)
    return
 end
 status.Text="Looking for friends in this server…"
 button("Invite Roblox friends",1,function()
    local service=game:GetService("SocialService")
    if service:CanSendGameInviteAsync(player) and panel.Parent then service:PromptGameInvite(player) w.close()
    else status.Text="Invites unavailable. Friends can join from Roblox if their settings allow it." end
 end)
 button("Open party menu",2,function()
    w.close()
    require(script.Parent.UI.PartySheet).open(gui,call,{toast=toast,currency="million won"})
 end)
 local count=0
 for _,p in game:GetService("Players"):GetPlayers() do
    if p==player then continue end
    if not panel.Parent then return end
    local ok,yes=pcall(function() return player:IsFriendsWithAsync(p.UserId) end)
    if ok and yes and p.Parent and panel.Parent then
        count+=1
        button("Meet "..p.Name,count+2,function()
            local res=call("meetFriend",{uid=p.UserId})
            if res and res.ok then w.close() toast("Together! Open Party or head to a Gate.",C.good)
            else status.Text=(res and res.error) or "Can't meet right now." end
        end)
    end
 end
 if panel.Parent then status.Text=if count>0 then "Tap Meet to travel to a friend. Walk to a Gate together to start a raid." else "Invite a friend. Both enter the city, then reopen Friends to meet." end
end
