return function(parent,call,route,toast)
 local old=parent:FindFirstChild("Residences")
 if old then old:Destroy() return end
 local function make(class,props,par)
  local v=Instance.new(class)
  for k,x in props do v[k]=x end
  v.Parent=par return v
 end
 local ink=Color3.fromRGB(18,25,39)
 local mint=Color3.fromRGB(119,232,210)
 local white=Color3.fromRGB(232,239,255)
 local panel=make("Frame",{Name="Residences",Size=UDim2.fromScale(.88,.76),AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundColor3=ink,ZIndex=85},parent)
 make("UISizeConstraint",{MaxSize=Vector2.new(420,540)},panel)
 make("UICorner",{CornerRadius=UDim.new(0,14)},panel)
 make("UIStroke",{Color=mint,Transparency=.55},panel)
 local list=make("ScrollingFrame",{Size=UDim2.new(1,-26,1,-70),Position=UDim2.fromOffset(14,56),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=4,ZIndex=86},panel)
 local function close() panel:Destroy() end
 local order=0
 local function row(txt,fn,c)
  order+=1
  local b=make(fn and "TextButton" or "TextLabel",{LayoutOrder=order,Size=UDim2.new(1,-6,0,56),BackgroundTransparency=fn and 0 or 1,BackgroundColor3=Color3.fromRGB(35,47,67),TextColor3=c or white,Font=Enum.Font.GothamMedium,TextSize=15,TextWrapped=true,Text=txt,ZIndex=87},list)
  if fn then make("UICorner",{CornerRadius=UDim.new(0,8)},b) b.Activated:Connect(fn) end
  return b
 end
 local x=row("Close  ×",close,mint)
 x.Parent=panel x.Size=UDim2.fromOffset(83,34) x.Position=UDim2.new(1,-96,0,11)
 local title=row("HOME   /   GUILD",nil,mint)
 title.Parent=panel title.Position=UDim2.fromOffset(10,8) title.Size=UDim2.new(1,-112,0,40)
 local busy=false
 local function paint(op,id,uid)
  if busy then return end
  busy=true
  local d=call("hwGuildHome",{op=op,id=id,uid=uid})
  busy=false
  if not panel.Parent then return end
  if not d or not d.ok then toast(d and d.error or "Try again.") return end
  if op=="flat" or op=="hall" or op=="return" then close() return end
  list:ClearAllChildren()
  order=0
  list.CanvasPosition=Vector2.zero
  make("UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},list)
  if d.inside then row("Return to street",function() paint("return") end,mint)
  elseif d.near then
   row("Balance: "..tostring(d.balance).." million won")
   local function buy(id,txt)
    local button
    local confirm=false
    button=row(txt,function()
     if confirm then paint(id) else confirm=true button.Text="Confirm • "..txt end
    end,mint)
   end
   if d.shop then row("Corner shop owned • +2 million each year") else buy("shop","Corner shop • 15 million • earns 2 per year") end
   if d.lodge then row("Guild lodge owned • +5 million each year") elseif d.leader then buy("base","Guild lodge • 45 million • earns 5 per year") end
   row("Enter my apartment",function() paint("flat") end,mint)
   if d.name then row("Visit guild hall",function() paint("hall") end,mint) end
  else row("Find apartments & guild halls  →",function() close() route("Home") end,mint) end
  if d.name then
   row(d.name.."   /   "..(d.leader and "Leader" or "Member"),nil,mint)
   row("Guild war  →",function() close() require(script.Parent.GuildWar).open(parent,call,toast) end,mint)
   if d.refinery then row("Guild lodge • Trade 4 crystals for an extra raid potion at the refinery.") end
   if not d.inside then
    if d.rally then
     local count,total=0,0
     for _,v in d.rows do if not v.pending then total+=1 if v.ready then count+=1 end end end
     row(d.rally.."  •  "..count.."/"..total.." ready  •  "..d.seconds.."s",nil,mint)
     row(if d.ready then "Mark me unready" else "Ready for raid",function() paint("ready") end,mint)
     if not d.leader then row("Take City Line to "..d.rally,function() paint("travel") end) end
    end
    if d.leader then row("Meet at my station  •  3 min",function() paint("rally") end,mint) end
   end
  end
  row("Refresh guilds & requests",function() paint() end)
  row("Player guilds last until the leader leaves this server. Story guilds are separate.")
  for _,v in d.rows do
   if v.id then
    if v.pending then row(v.name.."   •   Request sent")
    else row(v.name.."     /     "..(v.taken and "Ask to join" or "Create guild"),function() paint(v.taken and "join" or "create",v.id) end) end
   elseif v.pending then
    row("Accept  "..v.name,function() paint("accept",nil,v.uid) end,mint)
    row("Decline  "..v.name,function() paint("deny",nil,v.uid) end)
   elseif d.leader and not v.owner then
    row((v.ready and "Ready  •  " or "").."Remove  "..v.name,function() paint("remove",nil,v.uid) end)
   else row((v.ready and "Ready  •  " or "")..v.name..(v.owner and "   •   Leader" or "")) end
  end
  if d.name then
   local b
   local armed=false
   b=row(d.leader and "Disband guild" or "Leave guild",function()
    if armed then paint("leave") else armed=true b.Text="Tap again to confirm" end
   end,Color3.fromRGB(255,154,144))
  end
 end
 paint()
end