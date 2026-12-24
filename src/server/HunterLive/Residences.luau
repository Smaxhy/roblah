-- The guild halls and the player guilds of this server. Story guilds stay independent.
-- (your own home is a place you own like any other: server/HunterLive/PlaceRooms)
return function(S,Map,world,walking,canVisit)
 local P=game:GetService("Players")
 local groups,member,rooms,visits,slots,last={},{},{},{},{},{}
 -- (what a guild is called and looks like, and where that is kept: server/HunterLive/GuildBook.
 -- g = { id, owner, name, logo, book = its record in the leader's save, requests })
 local GuildBook=require(script.Parent:WaitForChild("GuildBook"))
 local GuildLogo=require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("GuildLogo"))
 local npcNames=nil
 local Book=GuildBook.new({
  filter=function(p,text) return S.filterText(p,text) end,
  studio=game:GetService("RunService"):IsStudio(),
  store=S.guildStore, -- (the offline tests' own)
  taken=function(plain)
   if not npcNames then
    npcNames={association="The Hunter Association",hunterassociation="The Hunter Association",system="The System"}
    pcall(function()
     local Guilds=require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("Guilds"))
     for _,g in Guilds.list do
      for _,n in {g.name,g.short} do if type(n)=="string" then npcNames[GuildBook.plain(n)]=g.name end end
     end
    end)
   end
   return npcNames[plain]
  end,
 })
 S.cityGuild=function(player) return member[player] end
 -- (guild wars: server/HunterLive/GuildWars reads a guild's name, its members and the others)
 S.cityGuildName=function(g) return g and g.name end
 S.guildLogoOk=GuildLogo.ok -- (a logo another server sent: server/Worldwide)
 -- (for every client: the tag over a member's head, the boards)
 local function mark(p)
  local g=member[p]
  p:SetAttribute("GuildName",g and g.name or nil)
  p:SetAttribute("GuildLogo",g and GuildLogo.text(g.logo) or nil)
  -- (and the banners of their places in the street: server/HunterLive/PlaceRooms)
  local homes=S.HunterLive and S.HunterLive.homes
  if homes and homes.sync and p.Parent then pcall(homes.sync,p) end
 end
 local function join(p,g)
  member[p]=g mark(p)
  if g.owner~=p then
   for _,other in groups do other.requests[p]=nil end
   g.book.members[tostring(p.UserId)]=p.DisplayName
  end
 end
 local function save(g)
  local s=S.sessions[g.owner]
  if s then s.profile.Data.guild=g.book s.profile.Data.guildClosed=nil end
 end
 -- (whose war it is: a guild in one keeps its name, its logo and its people)
 local function warOf(g)
  local ok,w=pcall(function() return require(script.Parent:WaitForChild("GuildWars")).warOf(g) end)
  return ok and w or nil
 end
 S.cityGuildMembers=function(g) local out={} for who,v in member do if v==g then table.insert(out,who) end end return out end
 S.cityGuilds=function() return groups end
 local function leaveRoom(p)
  local r=visits[p]
  visits[p]=nil
  if r and p.Character==r.ch and walking[p] and not walking[p].dungeon then
   p.Character:PivotTo(r.cf)
  end
 end
 S.leaveResidence=leaveRoom
 S.updateResidence=function(p,ch)
    if visits[p] then visits[p].ch=ch end
 end
 local function removeRoom(key)
  local room=rooms[key]
  if not room then return end
  for p,r in visits do if r.key==key then leaveRoom(p) end end
  slots[room.i]=nil rooms[key]=nil room.model:Destroy()
 end
 -- off this server's list. (The leader's save keeps the guild: it is back when they are.)
 local function leaveGuild(p)
  local g=member[p]
  if not g then return end
  if visits[p] and visits[p].key==g then leaveRoom(p) end
  member[p]=nil
  if g.ready then g.ready[p]=nil end
  if g.owner==p then
   removeRoom(g)
   groups[g.id]=nil
   for who,v in member do if v==g then member[who]=nil mark(who) end end
  end
  if p.Parent then mark(p) end
 end
 S.guildLeave=leaveGuild -- (they are off this server)
 -- somebody walks into the city: their own guild opens with everybody of it who is here; or the
 -- guild they belong to takes them in. The saved name goes through the filter again first.
 local arriving={}
 local function open(p,book)
  local said,down=Book.words(p,book.name)
  if not p.Parent or member[p] then return end
  if not said and not down then
   -- (Roblox no longer allows it: a plain one, and a new one is free)
   Book.free(p,book.name)
   book.name,book.given,book.named=GuildLogo.name(p.UserId),true,0
   said=book.name
  end
  if not book.logo then book.logo,book.drawn=GuildLogo.default(p.UserId),0 end
  local i=1 while groups[i] do i+=1 end
  local g={id=i,owner=p,name=said or GuildLogo.name(p.UserId),logo=book.logo,book=book,requests={}}
  groups[i]=g join(p,g) save(g)
  for _,who in P:GetPlayers() do
   if who~=p and not member[who] and book.members[tostring(who.UserId)] then join(who,g) end
  end
  if down then
   -- (nobody sees a name that wasn't checked: asked again in a minute)
   task.delay(60,function()
    if groups[i]~=g then return end
    local again=Book.words(p,book.name)
    if again and groups[i]==g then
     g.name=again
     for who,v in member do if v==g then mark(who) end end
    end
   end)
  end
 end
 function S.guildArrive(p)
  if arriving[p] or member[p] then return end
  local s=S.sessions[p]
  if not s then return end
  arriving[p]=true
  local ok,err=pcall(function()
   local book=GuildBook.read(s.profile.Data)
   local life=s.profile.Data.life
   if not book and not s.profile.Data.guildClosed and life and life.flags and life.flags.ownsGuildLodge then
    -- (a guild from before names and logos: its leader has the lodge. Given ones, free to change)
    book={v=1,name=GuildLogo.name(p.UserId),logo=GuildLogo.default(p.UserId),made=os.time(),named=0,drawn=0,members={},given=true}
   end
   if book then open(p,book) return end
   for _,g in groups do
    if g.book.members[tostring(p.UserId)] then join(p,g) return end
   end
  end)
  arriving[p]=nil
  if not ok then warn("[Guild] "..tostring(err)) end
 end
 P.PlayerRemoving:Connect(function(p)
  visits[p]=nil last[p]=nil arriving[p]=nil leaveGuild(p)
  for _,g in groups do g.requests[p]=nil end
 end)
 local function visit(p,g)
  local key=g
  local ch=p.Character
  if not rooms[key] then
   local src=Map.residenceTemplate
   if not src then return "Residence is loading." end
   local i=1 while slots[i] do i+=1 end
   local m=src:Clone()
   local floor=m:FindFirstChild("Floor")
   if not floor then m:Destroy() return "Floor unavailable." end
   local pos=Vector3.new(3400+i*90,.6,1800)
   m:PivotTo(m:GetPivot()+pos-floor.Position)
   local color,tinted=GuildLogo.color(g.logo),{}
   local function part(name,at,size,c)
    local v=Instance.new("Part") v.Anchored=true v.Name=name v.Size=size
    v.Position=pos+at v.Color=c v.Material=Enum.Material.SmoothPlastic v.Parent=m
    if c==color then table.insert(tinted,v) end
    return v
   end
   local V=Vector3.new
   -- An enclosed street below each private apartment, separate from city gameplay.
   local function facade(name,x,y,z,w,h,d,hex,mat)
       local v=part(name,V(x,y,z),V(w,h,d),Color3.fromHex(hex))
       v.Material=mat or Enum.Material.Concrete
       return v
   end
   facade("Foundation",0,-.35,0,20,.5,16,"73665c",Enum.Material.Brick)
   facade("Road",0,-1.1,0,84,1,220,"343b45",Enum.Material.Asphalt)
   facade("Pavement",0,-.43,0,32,.32,26,"999da2")
   for _,side in {-1,1} do
       facade("Window sill",0,1.28,side*8,20,2.55,.3,"384353")
       -- A single silhouette replaces the inaccessible street of window parts.
       facade("Neighbouring roofs",0,16,side*36,74,32,12,"39475b")
       for j=-2,2 do
           facade("Dormer",j*14,32,side*36,11,3+(j+2)%3*4,12,"475568")
       end
   end
   facade("Porch",13,-.2,0,6,.45,10,"727782")
   for j=-4,4 do
       facade("Crosswalk",19,-.56,j*1.35,5,.05,.67,"ebe3ce")
   end
   for _,side in {-1,1} do
       facade("Planter",13,.12,side*7,4,1.35,3,"a47254",Enum.Material.Brick)
       facade("Hedge",13,1.15,side*7,3.8,1.1,2.8,"417359",Enum.Material.Grass)
       facade("Street light",16,4,side*11,.22,9,.22,"3d4349",Enum.Material.Metal)
       facade("Lantern",16,8.6,side*11,.65,1,.65,"ffe3a2",Enum.Material.Neon)
   end
   for _,side in {-1,1} do facade("Rail",13,1.55,side*5,6,3.1,.14,"303944",Enum.Material.Metal) end
   local slate=Color3.fromRGB(28,38,53)
   m.Name="Guild hall"
   local pane=part("Window",V(10,4,0),V(.2,8,8),color)
   pane.Transparency=.65 pane.Material=Enum.Material.Glass
   for _,side in {-1,1} do
    local window=part("Glass",V(0,5,8*side),V(20,5,.15),color)
    window.Transparency=.7 window.Material=Enum.Material.Glass
   end
   do
    for _,v in m:GetChildren() do if table.find({"Bed","Quilt","Pillow","Desk","Seat","Monitor","Screen","Keyboard","Headboard","Throw"},v.Name) then v:Destroy() end end
    part("Council table",V(-3,1.35,0),V(4,2.4,9),slate)
    for _,z in {-3,0,3} do for _,x in {-6.5,.5} do part("Stool",V(x,.85,z),V(1.7,1.6,1.7),color) end end
   end
   local owner=S.sessions[g.owner]
   local deed=owner and owner.profile.Data.life
   if deed and deed.flags.ownsGuildLodge then
    m.Name="Guild lodge"
    for _,side in {-1,1} do
     part("Banner",V(-9.45,5,side*6),V(.18,7,2.4),color)
     part("Gold trim",V(-9.3,2,side*6),V(.15,.55,2.4),Color3.fromRGB(246,192,87))
     part("Bench",V(4,1,side*6),V(6,1.8,2),slate)
    end
    part("Map",V(-3,2.6,0),V(3,.12,5),color)
     local bench=part("Refinery",V(1,1.7,-6),V(3,3,2),slate)
     local core=part("Core",V(1,3.8,-6),V(.85,1.2,.85),color)
     core.Material=Enum.Material.Neon
     core.CanCollide=false
     core.CFrame*=CFrame.Angles(.2,.6,.4)
     local brew=Instance.new("ProximityPrompt",bench)
     brew.ObjectText="Guild refinery • 4 crystals"
     brew.ActionText="Brew extra raid potion"
     brew.HoldDuration=.75
     brew.MaxActivationDistance=6
     brew.RequiresLineOfSight=false
     brew.Triggered:Connect(function(who)
        local visit=visits[who]
        local session=S.sessions[who]
        local life=session and session.profile.Data.life
        if not visit or visit.key~=g or member[who]~=g or not life or not life.alive or life.battle or not walking[who] or walking[who].dungeon then return end
        local ch=who.Character
        if not ch or visit.ch~=ch or (ch:GetPivot().Position-bench.Position).Magnitude>8 then return end
        local report=S.sim.newReport()
        local msg
        if life.flags.raidBrew then msg="Your next raid already has an extra potion."
        elseif not life.mats or (life.mats.crystals or 0)<4 then msg="You need four crystals to brew a potion."
        else
            life.mats.crystals-=4
            life.flags.raidBrew=true
            msg="Four crystals spent. One extra potion will be packed for your next raid."
        end
        S.sim:push(life,report,{kind="log",text=msg})
        S.pushTo(who,S.lifeResponse(session,report))
        local notice=Instance.new("BillboardGui",core)
        notice.Size=UDim2.fromOffset(214,44)
        notice.StudsOffset=V(0,2,0)
        local text=Instance.new("TextLabel",notice)
        text.Size=UDim2.fromScale(1,1)
        text.TextWrapped=true text.TextSize=13 text.TextColor3=Color3.new(1,1,1)
        text.BackgroundColor3=slate text.Text=who.DisplayName.." • "..msg
        game:GetService("Debris"):AddItem(notice,3)
     end)
   end
   -- The front door opens to an enclosed garden, separate from the public map.
   pane.CanCollide=false
   pane.Transparency=1
   pane.CanQuery=false
   for _,s in {-1,1} do
       facade("Garden wall",8,8,s*27,38,17,.7,"394e5d")
       facade("Garden screen",s*26,9,0,.45,19,55,"344452")
       facade("Lower screen",s*(-18),8,s*27,16,17,.7,"394e5d")
       facade("Raised border",23,.6,12*s,5,1.8,24,"855344",Enum.Material.Brick)
       for j=1,6 do
           local h=2+(j*3)%5
           facade("Bamboo",23,1.5+h/2,s*j*3.5,.28,h,.28,"687547",Enum.Material.Wood)
           facade("Crown",23,1.5+h,s*j*3.5,3.4,3.7,3.4,"53876b",Enum.Material.Grass).Shape=Enum.PartType.Ball
       end
       facade("Veranda",1,-.25,17*s,24,.5,16,"9e6743",Enum.Material.WoodPlanks)
       for _,x in {-10,12} do
           for _,z in {10,24} do facade("Post",x,5,z*s,.6,10,.6,"574139",Enum.Material.Wood) end
       end
       if not (deed and deed.flags.guildTower and s==1) then for j=-5,5 do facade("Sun shade",1+j*2.15,10,17*s,.65,.55,16,"604a40",Enum.Material.Wood) end end
       facade("Eave",1,9.7,10*s,24,.6,.7,"ba9457")
       facade("Pendant",1,8.7,10*s,1,1.5,1,"ffd697",Enum.Material.Neon)
   end
   local function tableSet(z)
       facade("Tea table",1,1.15,z,6,.4,4,"5a3b34",Enum.Material.Wood)
       for _,s in {-1,1} do
           facade("Trestle",1,.6,z+s*1.6,5,.9,.4,"544137")
           facade("Floor cushion",1,.33,z+s*3.5,5,.55,1.9,"397575",Enum.Material.Fabric)
           facade("Cup",s+1,1.63,z,.48,.54,.48,"fff2cd",Enum.Material.Marble)
       end
   end
   tableSet(-17)
   if deed and deed.flags.guildTower then
       -- Stair treads rise 0.7 studs, with an open landing above the war room.
       for j=1,14 do
           facade("Tower stair",14, .35*j-.5,7+j,4,.7*j,j==14 and 2 or 1,"ba915d",Enum.Material.Wood)
       end
       facade("Watch floor",1,9,17,24,.6,16,"284152",Enum.Material.Metal)
       for _,s in {-1,1} do
           facade("Parapet",1,11,17+s*7.6,24,3.5,.7,"556675")
           for _,x in {-10,12} do
               facade("Spire",x,15,17+s*7,1,12,1,"d5ad64")
               part("Standard",V(x,18,17+s*5),V(.16,4,4),color)
           end
       end
       facade("West rail",-10.5,11,17,.6,3.5,15,"556675")
       facade("East rail",12.6,11,14,.6,3.5,9,"556675")
       local board=facade("War board",1,10.5,17,8,2.4,5,"624638",Enum.Material.Wood)
       local plans=Instance.new("ProximityPrompt",board)
       plans.Name="TowerWarBoard"
       plans.ObjectText="Command table"
       plans.ActionText="Guild wars"
       plans.RequiresLineOfSight=false
       plans.MaxActivationDistance=9
       for j=-1,1 do part("Control point",V(1+j*2.5,12,17),V(.8,.8,.8),color).Material=Enum.Material.Neon end
   else tableSet(17) end
   local plate=part("Crest",V(-9.65,5.8,0),V(.2,5,9),slate)
   -- (its colours, its logo and its name; done again when the leader changes them)
   local function dress()
    color=GuildLogo.color(g.logo)
    for _,v in tinted do v.Color=color end
    for _,v in m:GetDescendants() do if v.Name=="GuildLogoSign" then v:Destroy() end end
    for _,v in tinted do
     if v.Name=="Banner" or v.Name=="Standard" then
      GuildLogo.on(v,Enum.NormalId.Right,g.logo,60)
      if v.Name=="Standard" then GuildLogo.on(v,Enum.NormalId.Left,g.logo,60) end
     end
    end
    local gui=Instance.new("SurfaceGui") gui.Name="GuildLogoSign" gui.Face=Enum.NormalId.Right gui.CanvasSize=Vector2.new(450,250) gui.LightInfluence=.35
    GuildLogo.draw(gui,g.logo,{size=160,position=UDim2.fromScale(.5,.36),anchor=Vector2.new(.5,.5)})
    local label=Instance.new("TextLabel") label.Name="GuildName" label.AnchorPoint=Vector2.new(.5,1) label.Position=UDim2.fromScale(.5,.97) label.Size=UDim2.fromScale(.94,.24) label.BackgroundTransparency=1
    label.TextColor3=Color3.fromRGB(236,230,218) label.TextScaled=true label.Font=Enum.Font.GothamBold
    label.Text=g.name label.Parent=gui
    gui.Parent=plate
   end
   dress()
   local light=Instance.new("PointLight",plate) light.Brightness=1.6 light.Range=24 light.Color=Color3.fromRGB(255,230,190)
   local exit=Instance.new("ProximityPrompt",pane) exit.ObjectText="Front door" exit.ActionText="Return to street" exit.RequiresLineOfSight=false
   exit.Triggered:Connect(function(who) if visits[who] and visits[who].key==key then leaveRoom(who) end end)
   m.Parent=world
   slots[i]=true rooms[key]={model=m,i=i,pos=pos,dress=dress}
  end
  visits[p]={ch=ch,key=key,cf=ch:GetPivot()}
  ch:PivotTo(CFrame.lookAt(rooms[key].pos+Vector3.new(5,3.3,0),rooms[key].pos+Vector3.new(0,3.3,0)))
 end
 local function homes() return S.HunterLive and S.HunterLive.homes end
 function S.handlers.hwGuildHome(p,s,a)
  a=if type(a)=="table" then a else {}
  local function fail(msg) return {ok=false,error=msg} end
  -- (the maker window says it under the name: client/UI/GuildMaker)
  local function refuse(msg) return {ok=true,refused=msg} end
  if not walking[p] or not p.Character or not canVisit(p) then return fail("Return to the city first.") end
  if visits[p] and visits[p].ch~=p.Character then visits[p]=nil end
  local g=member[p]
  local life=s.profile.Data.life
  if not life or not life.alive then return fail("Start a life first.") end
  local pos=p.Character:GetPivot().Position
  local city=Map.destination(pos)
  local entry=if city then city.places.Home else Map.home
  local atDoor=entry~=nil and (pos-entry).Magnitude<=18
  local op=a.op
  local said=nil
  if op then
   if os.clock()-(last[p] or -10)<.35 then return fail("Wait a moment.") end
   last[p]=os.clock()
  end
  if op=="tower" then
   if not g or g.owner~=p or not life.flags.ownsGuildLodge then return fail("Buy a guild lodge first.") end
   if visits[p] or not atDoor then return fail("Visit a guild entrance first.") end
   if life.pending or life.battle or life.run or life.duel then return fail("Finish your activity first.") end
   if life.flags.guildTower then return fail("The watchtower is already built.") end
   if life.money<120 then return fail("You need 120 million won.") end
   life.money-=120
   life.flags.guildTower=true
   removeRoom(g)
   local report=S.sim.newReport()
   S.sim:push(life,report,{kind="log",text="Built a guild watchtower beside the lodge.",deltas={money=-120}})
   S.pushTo(p,S.lifeResponse(s,report))
  elseif op=="shop" or op=="base" then
   if visits[p] or not atDoor then return fail("Buy property at the residence.") end
   if life.pending or life.battle or life.run then return fail("Finish the current event first.") end
   local shop=op=="shop"
   local flag=if shop then "ownsCornerShop" else "ownsGuildLodge"
   local cost=if shop then 15 else 45
   if life.flags[flag] then return fail("Already owned.") end
   if not shop and (not g or g.owner~=p) then return fail("Only a guild leader can buy the lodge.") end
   if life.money<cost then return fail("You need "..cost.." million won.") end
   life.money-=cost
   life.flags[flag]=true
   if not shop then removeRoom(g) end
   local report=S.sim.newReport()
   S.sim:push(life,report,{kind="log",text=if shop then "You bought the corner shop. It pays 2 million won each birthday." else "Your guild has a lodge. The shop downstairs pays 5 million won a year.",deltas={money=-cost}})
   S.pushTo(p,S.lifeResponse(s,report))
  elseif op=="rally" or op=="ready" or op=="travel" then
   if not g or visits[p] then return fail("Return to the street with your guild.") end
   if op=="rally" then
    if g.owner~=p then return fail("Only the leader can set a station.") end
    local nearest,dist=nil,16
    for name,stop in Map.stops do
     local d=(p.Character:GetPivot().Position-stop.pos).Magnitude
     if d<dist then nearest,dist=name,d end
    end
    if not nearest then return fail("Stand at the City Line station you want to share.") end
    g.rally=nearest g.untilAt=os.clock()+180 g.ready={[p]=true}
   elseif not g.rally or os.clock()>g.untilAt then
    return fail("The meetup has ended.")
   elseif op=="travel" then
    local r=S.handlers.hwTrain(p,s,{to=g.rally})
    if not r.ok then return r end
    if member[p]~=g then return fail("Guild changed.") end
   else
    g.ready[p]=not g.ready[p]
   end
  elseif op=="return" then
   leaveRoom(p)
   if homes() then homes().leave(p) end
  elseif op=="flat" then
   local api=homes()
   if not api then return fail("Your home isn't ready yet.") end
   leaveRoom(p)
   local ok,why=api.enter(p)
   if not ok then return fail(why) end
  elseif op=="hall" then
   if not g then return fail("Join a guild first.") end
   if not atDoor then return fail("Follow the marker to the guild houses first.") end
   local err=visit(p,g)
   if err then return fail(err) end
  elseif op=="create" then
   if g then return refuse("You are in a guild already.") end
   if s.profile.Data.guild then
    S.guildArrive(p)
    if member[p] then return refuse("You already lead "..member[p].name..".") end
   end
   if not GuildLogo.ok(a.logo) then return refuse("Pick a logo from the list.") end
   if arriving[p] then return refuse("One moment.") end
   local logo=GuildLogo.read(a.logo)
   arriving[p]=true
   local okC,done,why=pcall(function()
    local name,no=Book.check(p,a.name)
    if not name then return nil,no end
    if not p.Parent or member[p] then return nil,"Try again." end
    local kept,taken=Book.keep(p,name)
    if not kept then return nil,taken end
    if not p.Parent or member[p] then Book.free(p,name) return nil,"Try again." end
    local i=1 while groups[i] do i+=1 end
    local now=os.time()
    for _,other in groups do other.requests[p]=nil end
    local new={id=i,owner=p,name=name,logo=logo,requests={},book={v=1,name=name,logo=logo,made=now,named=now,drawn=now,members={}}}
    groups[i]=new join(p,new) save(new)
    return new
   end)
   arriving[p]=nil
   if not okC or not done then return refuse(okC and why or "That didn't work. Try again.") end
   g=done said=g.name.." is founded."
  elseif op=="edit" then
   -- a new name, a new logo, or both
   if not g or g.owner~=p then return refuse("Only the leader can change these.") end
   if warOf(g) then return refuse("Not in the middle of a guild war.") end
   local book,now=g.book,os.time()
   local logo=nil
   if a.logo~=nil then
    if not GuildLogo.ok(a.logo) then return refuse("Pick a logo from the list.") end
    logo=if GuildLogo.same(a.logo,g.logo) then nil else GuildLogo.read(a.logo)
   end
   if logo and now-book.drawn<GuildBook.LOGO_WAIT then return refuse("Give it a minute before the next logo.") end
   local name=if type(a.name)=="string" and a.name~="" and a.name~=g.name then a.name else nil
   if name then
    local left=GuildBook.NAME_WAIT-(now-book.named)
    if left>0 then return refuse(string.format("One new name a day. You can change it in %d hours.",math.ceil(left/3600))) end
    local new,no=Book.check(p,name)
    if not new then return refuse(no) end
    if member[p]~=g then return refuse("Your guild changed. Look again.") end
    local kept,taken=Book.keep(p,new,if book.given then nil else book.name)
    if not kept then return refuse(taken) end
    if member[p]~=g then return refuse("Your guild changed. Look again.") end
    g.name,book.name,book.named,book.given=new,new,now,nil
   end
   if logo then g.logo,book.logo,book.drawn=logo,logo,now end
   if name or logo then
    save(g)
    for who,v in member do if v==g then mark(who) end end
    if rooms[g] then rooms[g].dress() end
    said=if name then "Your guild is called "..g.name.." now." else g.name.." has a new logo."
   end
  elseif op=="join" then
   local v=type(a.id)=="number" and groups[a.id]
   if g then return fail("Leave your guild first.") end
   if not v then return fail("This guild has closed.") end
   for _,other in groups do other.requests[p]=nil end
   v.requests[p]=true
   said="Asked "..v.name..". Their leader has to let you in."
  elseif op=="leave" then
   if g and warOf(g) then return fail("Not in the middle of a guild war.") end
   if g and g.owner==p then
    -- (closed for good: its name is free again)
    if not g.book.given then Book.free(p,g.book.name) end
    s.profile.Data.guild=nil
    s.profile.Data.guildClosed=true -- (its lodge doesn't open another one by itself)
   elseif g then
    g.book.members[tostring(p.UserId)]=nil
   end
   leaveGuild(p) g=nil
  elseif op=="accept" or op=="deny" or op=="remove" then
   if not g or g.owner~=p or type(a.uid)~="number" then return fail("Leader only.") end
   local who=P:GetPlayerByUserId(a.uid)
   if not who or who==p then return fail("Player unavailable.") end
   if op=="remove" then
    if member[who]==g then g.book.members[tostring(who.UserId)]=nil leaveGuild(who) end
   elseif g.requests[who] then
    g.requests[who]=nil
    if op=="accept" and not member[who] then join(who,g) end
   end
  end
  local out={ok=true,shop=life.flags.ownsCornerShop,lodge=life.flags.ownsGuildLodge,balance=life.money,inside=visits[p]~=nil or (homes()~=nil and homes().isHome(p)),near=atDoor,rows={},name=g and g.name,logo=g and g.logo,leader=g and g.owner==p,said=said}
  out.inHall=visits[p]~=nil
  if g and g.owner==p then
   out.given=g.book.given
   out.nameWait=math.max(0,GuildBook.NAME_WAIT-(os.time()-g.book.named))
  end
  if g then
   local leader=S.sessions[g.owner]
   local deed=leader and leader.profile.Data.life
   out.refinery=deed and deed.flags.ownsGuildLodge
   out.tower=deed and deed.flags.guildTower
   if g.rally and g.untilAt>os.clock() then
    out.rally=g.rally out.seconds=math.ceil(g.untilAt-os.clock())
    out.ready=g.ready[p]==true
   end
   for _,who in P:GetPlayers() do
    if member[who]==g or (g.owner==p and g.requests[who] and not member[who]) then
     table.insert(out.rows,{name=who.DisplayName,uid=who.UserId,ready=out.rally and g.ready[who] or false,pending=not member[who],owner=who==g.owner})
    end
   end
  else
   for i,v in groups do
    local n=0 for _,w in member do if w==v then n+=1 end end
    table.insert(out.rows,{id=i,name=v.name,logo=v.logo,people=n,leader=v.owner.DisplayName,pending=v.requests[p]})
   end
   table.sort(out.rows,function(x,y) return x.id<y.id end)
  end
  return out
 end
end