-- City dock sheets share one focus and one request at a time. "friends" is the same window the
-- title menu opens (UI/FriendsPlay), with GO for a friend who is on this server.
return function(gui,make,call,C,player,toast,mode)
 local old=gui:FindFirstChild("TravelDesk")
 if old then
    local same=old:GetAttribute("Mode")==mode
    old:Destroy()
    if same then return end
 end
 if mode=="friends" then
    require(script.Parent.UI:WaitForChild("FriendsPlay")).open(gui,call,{name="TravelDesk",mode=mode,toast=toast,meet=function(uid,close)
        local res=call("frGo",{uid=uid})
        if res and res.ok then close() if not res.asked then toast(res.toast or "You're with them.",C.good) end
        elseif res and res.error then toast(res.error) end
    end})
    return
 end
 local Kit=require(script.Parent.UI.Kit)
 local Theme=require(script.Parent.UI.Theme)
 local Money=require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Engine"):WaitForChild("Money"))
 local shop=mode=="shop"
 local w=Kit.window({parent=gui,name="TravelDesk",title=if shop then "Potion shop" else "Bring a friend",size=Vector2.new(430,if shop then 420 else 480),zIndex=100})
 local panel=w.frame
 panel:SetAttribute("Mode",mode)
 local list=w.body
 if not shop then return end
 -- (UI/Kit ask: shapes while it comes, a line when it is slow, TRY AGAIN when it doesn't)
 local busy=false
 local asking
 local function buy(how)
    if busy or not panel.Parent then return end
    busy=true
    local result,why=Kit.good(call("hwApothecary",{buy=how}))
    busy=false
    if not panel.Parent then return end
    if result then asking.set(result) else toast(why or "That didn't go through. Try again.") end
 end
 asking=Kit.ask({parent=list,shape="rows",count=3,go=false,ask=function()
    return Kit.good(call("hwApothecary",{}))
 end,show=function(d)
    w.clear()
    local won,crystals=tonumber(d.money) or 0,tonumber(d.crystals) or 0
    Kit.tiles(list,1,{
        {"cur.ahn",Money.say(won),"to spend",Theme.colors.money},
        {"cur.lunacy",tostring(crystals),if crystals==1 then "crystal" else "crystals",Theme.tint.blue},
    },2)
    if d.packed then
        Kit.note(list,"One extra potion is packed. It goes into your bag when a raid starts. You can carry one at a time.",2)
    else
        local able=won>=2 or crystals>=4
        Kit.note(list,if able then "One extra potion for your next raid. Choose how to pay." else "A potion costs 2 million won or 4 crystals. Monsters drop crystals, and every cleared Gate pays.",2)
        Kit.button({name="BuyWon",text="Buy 1 for 2 million won",plain=true,style="primary",enabled=won>=2,size=UDim2.new(1,0,0,44),textSize=14,order=3,zIndex=list.ZIndex+1,parent=list,onClick=function() buy("won") end})
        Kit.button({name="BuyCrystals",text="Buy 1 for 4 crystals",plain=true,style="secondary",enabled=crystals>=4,size=UDim2.new(1,0,0,44),textSize=14,order=4,zIndex=list.ZIndex+1,parent=list,onClick=function() buy("crystals") end})
    end
    Kit.note(list,"A potion heals 24% of your health, and 10% for friends within 18 m. Wait 7 seconds between two. Once a run, one you have left saves you when you are nearly down.",5)
 end})
 asking.go()
end
