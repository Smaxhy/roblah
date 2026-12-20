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
 local panel=make("Frame",{Name="Residences",Size=UDim2.fromScale(.94,.87),AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundColor3=ink,ZIndex=85},parent)
 make("UISizeConstraint",{MaxSize=Vector2.new(500,620)},panel)
 make("UICorner",{CornerRadius=UDim.new(0,14)},panel)
 make("UIStroke",{Color=mint,Transparency=.55},panel)
 local list=make("ScrollingFrame",{Size=UDim2.new(1,-26,1,-122),Position=UDim2.fromOffset(14,108),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=4,ZIndex=86},panel)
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
 local page="Home"
 local tabs={}
 for i,label in {"Home","Guild","Roster"} do
  local b=make("TextButton",{Size=UDim2.new(1/3,-12,0,44),Position=UDim2.new((i-1)/3,6,0,56),Text=label,TextSize=14,Font=Enum.Font.GothamBold,ZIndex=88},panel)
  make("UICorner",{CornerRadius=UDim.new(0,10)},b)
  tabs[label]=b
 end
 local busy=false
 local function paint(op,id,uid)
  if busy then return end
  busy=true
  local ok,d=pcall(call,"hwGuildHome",{op=op,id=id,uid=uid})
  if not ok then d=nil end
  busy=false
  if not panel.Parent then return end
  if not d or not d.ok then toast(d and d.error or "Try again.") return end
  if op=="flat" or op=="hall" or op=="return" then close() return end
  list:ClearAllChildren()
  order=0
  list.CanvasPosition=Vector2.zero
  make("UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},list)
  if op=="create" then page="Guild" elseif op=="leave" then page="Roster" end
  title.Text=if page=="Home" then "Garden Court" else d.name or "Player guilds"
  for label,b in tabs do
   b.BackgroundColor3=if page==label then mint else Color3.fromRGB(36,51,73)
   b.TextColor3=if page==label then ink else white
  end
  if page=="Home" then
  if d.inside then
   row(if d.inHall then "Guild hall • Meet at the council table or visit the terrace." else "Home level "..d.level.." • Use the desk to upgrade your apartment.")
   row("Return to street",function() paint("return") end,mint)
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
   if d.leader and d.lodge and not d.tower then buy("tower","Build watchtower • 120 million • Guild lookout") end
   row("Enter my apartment",function() paint("flat") end,mint)
   if d.name then row(if d.tower then "Enter guild lodge & watchtower" elseif d.refinery then "Enter guild lodge" else "Visit guild hall",function() paint("hall") end,mint) end
  else row("Find the guild entrance  →",function() close() route("Home") end,mint) end
   row("Visit Garden Court in Seoul or the guild entrance in any rail city. Home upgrades stay with this life.")
   return
  end
  if page=="Guild" and not d.name then
   row("Join a team for raids and wars. Pick a free crest to lead or ask an existing guild to let you in.")
  end
  if page=="Guild" and d.name then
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
  if page=="Guild" and d.name then
   row("Open Roster to see requests and members. Your guild lasts until the leader leaves this server.")
   return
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
  if page=="Roster" and d.name then
   local b
   local armed=false
   b=row(d.leader and "Disband guild" or "Leave guild",function()
    if armed then paint("leave") else armed=true b.Text="Tap again to confirm" end
   end,Color3.fromRGB(255,154,144))
  end
 end
 for label,b in tabs do
  b.Activated:Connect(function()
   if busy or label==page then return end
   page=label
   paint()
  end)
 end
 paint()
end