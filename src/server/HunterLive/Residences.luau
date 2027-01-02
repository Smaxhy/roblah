-- The player guilds of this server and the places they own: the hall, the lodge, the watchtower
-- (shared/Hunter/GuildPlace draws them). Story guilds stay independent.
-- (your own home is a place you own like any other: server/HunterLive/PlaceRooms)
return function(S,Map,world,walking,canVisit)
 local P=game:GetService("Players")
 local groups,member,rooms,visits,slots,last={},{},{},{},{},{}
 -- (what a guild is called and looks like, and where that is kept: server/HunterLive/GuildBook.
 -- g = { id, owner, name, logo, book = its record in the leader's save, requests }
 -- rooms[g] = { hall = room, lodge = room, tower = room }, visits[p] = { ch, key = g, kind, room, cf })
 local GuildBook=require(script.Parent:WaitForChild("GuildBook"))
 local Shared=(_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter")
 local GuildLogo=require(Shared:WaitForChild("GuildLogo"))
 local GuildPlace=require(Shared:WaitForChild("GuildPlace"))
 local Folk=require(script.Parent:WaitForChild("GuildFolk"))
 local GuildDoors=require(script.Parent:WaitForChild("GuildDoors"))
 local Guilds=require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("Guilds"))
 local PlaceLook=require(Shared:WaitForChild("PlaceLook"))
 local HomeSlots=require(script.Parent:WaitForChild("Homes"))
 local UNDER=64 -- (their rooms lie past the last of the players' own: Homes.slotAt)
 local function homes() return S.HunterLive and S.HunterLive.homes end
 local npcNames=nil
 local Book=GuildBook.new({
  filter=function(p,text) return S.filterText(p,text) end,
  studio=game:GetService("RunService"):IsStudio(),
  store=S.guildStore, -- (the offline tests' own)
  taken=function(plain)
   if not npcNames then
    npcNames={association="The Hunter Association",hunterassociation="The Hunter Association",system="The System"}
    pcall(function()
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
 local settle -- (below, with the rooms)
 -- back to where they went in from
 local function leaveRoom(p)
  local r=visits[p]
  visits[p]=nil
  if not r then return end
  if r.ch then r.ch:SetAttribute("AtHome",nil) end
  if r.ch and p.Character==r.ch and walking[p] and not walking[p].dungeon then
   r.ch:PivotTo(r.cf)
   local api=homes()
   if api and api.land then api.land(p,r.cf) end
  end
  settle(r.room)
 end
 S.leaveResidence=leaveRoom
 S.updateResidence=function(p,ch)
  if visits[p] then visits[p].ch=ch ch:SetAttribute("AtHome",true) end
 end
 -- all of a guild's rooms: whoever is in one stands in the street again
 local function removeRoom(g)
  local set=rooms[g]
  if not set then return end
  for p,r in table.clone(visits) do if r.key==g then leaveRoom(p) end end
  rooms[g]=nil
  for _,room in set do slots[room.slot]=nil room.model:Destroy() end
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
  -- (a guild from before levels: what its leader has done counts, up to level 3)
  if not book.deeds then
   local ok,n=pcall(function()
    local s=S.sessions[p]
    return (S.HunterLive.progress.stateOf(s).stats.gates or 0)+15*((s.profile.Data.life.gw or {}).wins or 0)
   end)
   if ok then book.deeds=math.clamp(math.floor(n),0,100) end
  end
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
  local r=visits[p]
  visits[p]=nil last[p]=nil arriving[p]=nil leaveGuild(p)
  if r then settle(r.room) end
  for _,g in groups do g.requests[p]=nil end
 end)
 -- ── the guild's own places: the hall it always has, the lodge and the tower it buys. Each is built the
 -- first time somebody goes in, under the city, as far along as the guild is (shared/Hunter/GuildPlace)
 local function deedOf(g)
  local owner=S.sessions[g.owner]
  return owner and owner.profile.Data.life
 end
 local function has(g,kind)
  local life=deedOf(g)
  local f=life and life.flags or {}
  if kind=="lodge" then return f.ownsGuildLodge and true or false end
  if kind=="tower" then return (f.ownsGuildLodge and f.guildTower) and true or false end
  return kind=="hall"
 end
 -- how many doors its rooms have to the others (GuildPlace)
 local function doorsOf(g,kind)
  if kind=="hall" then return if has(g,"lodge") then 1 else 0 end
  return if kind=="lodge" and has(g,"tower") then 2 else 1
 end
 local function crowd(room)
  local n=room.coming
  for _,r in visits do if r.room==room then n+=1 end end
  return n
 end
 local function drop(g,kind)
  local room=rooms[g] and rooms[g][kind]
  if not room then return end
  rooms[g][kind]=nil slots[room.slot]=nil room.model:Destroy()
 end
 -- (nobody left in it: gone a moment later, once whoever stepped out stands in the street)
 settle=function(room)
  task.delay(2,function()
   local g=room.guild
   if rooms[g] and rooms[g][room.kind]==room and crowd(room)==0 then drop(g,room.kind) end
  end)
 end
 -- its colours, its logo and its name; done again when the leader changes them
 local function dress(g,room)
  local plan,color=room.plan,GuildLogo.cloth(g.logo)
  for _,t in plan.tinted do t.part.Color=color:Lerp(Color3.fromRGB(44,48,58),t.dark) end
  for _,v in room.model:GetDescendants() do if v.Name=="GuildLogoSign" then v:Destroy() end end
  for _,f in plan.flags do for _,face in f.faces do GuildLogo.on(f.part,face,g.logo,60) end end
  local gui=Instance.new("SurfaceGui") gui.Name="GuildLogoSign" gui.Face=plan.plate.face gui.CanvasSize=Vector2.new(450,250) gui.LightInfluence=.35 gui.MaxDistance=90
  GuildLogo.draw(gui,g.logo,{size=160,position=UDim2.fromScale(.5,.36),anchor=Vector2.new(.5,.5)})
  local label=Instance.new("TextLabel") label.Name="GuildName" label.AnchorPoint=Vector2.new(.5,1) label.Position=UDim2.fromScale(.5,.97) label.Size=UDim2.fromScale(.94,.24) label.BackgroundTransparency=1
  label.TextColor3=Color3.fromRGB(236,230,218) label.TextScaled=true label.Font=Enum.Font.GothamBold
  label.Text=g.name label.Parent=gui
  gui.Parent=plan.plate.part
 end
 -- the board by the hall's door: how far the guild is
 local function tally(g,room)
  local d=room.plan.deeds
  if not d then return end
  if g.npc then
   -- (a guild of the world: the Gates it has cleared, and its place among them all)
   local rec=Guilds.record.of(g.eyes,g.npc)
   local place=Guilds.record.standing(g.eyes,g.npc)
   PlaceLook.words(d.part,d.face,rec.cleared.." GATES\n"..rec.lost.." lost\n"..place.place.." of "..place.of.." in the world",Color3.fromRGB(236,230,218),40)
   return
  end
  for _,v in d.part:GetChildren() do if v:IsA("SurfaceGui") then v:Destroy() end end
  local level,nextAt=GuildPlace.levelOf(g.book.deeds)
  local n=g.book.deeds or 0
  PlaceLook.words(d.part,d.face,"LEVEL "..level.."\n"..n..(if n==1 then " deed" else " deeds").."\n"..(if nextAt then (nextAt-n).." to level "..(level+1) else "As high as it goes"),Color3.fromRGB(236,230,218),40)
 end
 local visit
 local function prompt(host,name,action,object,far,hold)
  local v=Instance.new("ProximityPrompt")
  v.Name,v.ActionText,v.ObjectText=name,action,object
  v.HoldDuration=hold or .2
  v.MaxActivationDistance=far
  v.RequiresLineOfSight=false
  -- (J, clear of the fight's keys, like every other door you own)
  v.KeyboardKeyCode,v.GamepadKeyCode=Enum.KeyCode.J,Enum.KeyCode.DPadRight
  v.Parent=host
  return v
 end
 local function build(g,kind)
  local slot=1 while slots[slot] do slot+=1 end
  slots[slot]=true
  local level=GuildPlace.levelOf(g.book.deeds)
  local plan=GuildPlace.build(nil,HomeSlots.slotAt(UNDER+slot),kind,level,{crest=GuildLogo.cloth(g.logo),lodge=has(g,"lodge"),tower=has(g,"tower"),hunts=if g.npc then g.npc.specialty else nil})
  local room={guild=g,kind=kind,slot=slot,level=level,plan=plan,model=plan.model,coming=0}
  -- (in that room, on their feet, as near as the prompt says)
  local function here(who,host,far)
   local v=visits[who]
   local ch=who.Character
   return v~=nil and v.room==room and (g.npc or member[who]==g) and walking[who]~=nil and not walking[who].dungeon and ch~=nil and v.ch==ch and (ch:GetPivot().Position-host.Position).Magnitude<=far
  end
  prompt(plan.door,"GuildExit","Return to street","Front door",9).Triggered:Connect(function(who)
   if visits[who] and visits[who].room==room then leaveRoom(who) end
  end)
  for _,d in plan.side do
   local names={hall="To the guild hall",lodge=if kind=="tower" then "Down to the lodge" else "To the lodge",tower="Up to the watchtower"}
   prompt(d.host,"GuildDoor","Go through",names[d.to],9).Triggered:Connect(function(who)
    if not here(who,d.host,12) then return end
    local err=visit(who,g,d.to)
    if err then S.pushTo(who,{toast=err}) end
   end)
  end
  if plan.refinery then
   local bench,core=plan.refinery,plan.core
   prompt(bench,"GuildRefinery","Brew extra raid potion","Guild refinery • 4 crystals",7,.75).Triggered:Connect(function(who)
    local session=S.sessions[who]
    local life=session and session.profile.Data.life
    if not here(who,bench,9) or not life or not life.alive or life.battle then return end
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
    for _,v in core:GetChildren() do if v:IsA("BillboardGui") then v:Destroy() end end
    local notice=Instance.new("BillboardGui")
    notice.Size=UDim2.fromOffset(214,44)
    notice.StudsOffset=Vector3.new(0,2.4,0)
    local text=Instance.new("TextLabel",notice)
    text.Size=UDim2.fromScale(1,1)
    text.TextWrapped=true text.TextSize=13 text.TextColor3=Color3.new(1,1,1)
    text.BackgroundColor3=Color3.fromRGB(28,38,53) text.Text=who.DisplayName.." • "..msg
    notice.Parent=core
    game:GetService("Debris"):AddItem(notice,3)
   end)
  end
  if plan.board then
   -- (the client opens the guild wars on it: client/HunterLive)
   prompt(plan.board,"TowerWarBoard","Guild wars","Command table",9)
  end
  dress(g,room)
  tally(g,room)
  local api=homes()
  if g.npc then
   -- (its own people, by name: press one to talk. Yours come to know you, one a year. Whoever is out at a
   -- Gate or in a war isn't at the table; the master always is)
   local here_={}
   for _,m in Guilds.people.members(g.npc) do
    if m.part=="master" or not Folk.busy(m.key) then table.insert(here_,m) end
   end
   GuildDoors.people(plan,level,g.npc,here_,function(def,m) return Folk.who(def,m).look end,{folder=S.HunterLive and S.HunterLive.npcs and S.HunterLive.npcs.folder,greet=function(who,m,o)
    local s=S.sessions[who]
    local life=s and s.profile.Data.life
    if not life or not life.alive or not visits[who] or visits[who].room~=room then return nil end
    local gates=S.HunterLive and S.HunterLive.gates
    local inc,shut=nil,nil
    if o.guide and gates and gates.held then inc,shut=gates.held(g.npc.id,life) end
    o.gate=if inc then {label=inc.label,rank=inc.readRank,shut=shut} else nil
    local said,report,kind=Guilds.greet(S.sim,life,g.npc,m,o)
    if report then S.pushTo(who,S.lifeResponse(s,report)) end
    if kind=="way" and inc then gates.point(who,inc) end
    -- ("Then show me": the test is the next thing you see, not a card that waits at home)
    if kind=="done" and life.gd.app and gates and gates.showTest then
     task.delay(2,function() if S.sessions[who]==s and visits[who] and visits[who].room==room then gates.showTest(who,s) end end)
    end
    return said,kind
   end})
  elseif api and api.stand then
   for _,who in plan.staff do api.stand(plan.model,"guild_"..kind,who.name,who.cf) end
  end
  plan.model.Parent=world
  return room
 end
 -- into one of them, from the street or from the next room
 visit=function(p,g,kind)
  kind=if kind=="hall" or kind=="lodge" or kind=="tower" then kind elseif has(g,"lodge") then "lodge" else "hall"
  if not has(g,kind) then return "Your guild hasn't got one yet." end
  local ch=p.Character
  rooms[g]=rooms[g] or {}
  local set=rooms[g]
  local room=set[kind]
  -- (the guild has come further, or bought the house next door: built again when nobody is in it)
  if room and crowd(room)==0 and (room.level~=GuildPlace.levelOf(g.book.deeds) or #room.plan.side~=doorsOf(g,kind)) then
   drop(g,kind) room=nil
  end
  if not room then room=build(g,kind) set[kind]=room end
  -- (streaming: the room is there before you are, so nobody drops through its floor)
  room.coming+=1
  pcall(function() p:RequestStreamAroundAsync(room.plan.at,3) end)
  room.coming-=1
  if not p.Parent or p.Character~=ch or not walking[p] or walking[p].dungeon or (not g.npc and member[p]~=g) or rooms[g]~=set or set[kind]~=room then
   settle(room)
   return "Try again."
  end
  local was=visits[p]
  visits[p]={ch=ch,key=g,kind=kind,room=room,cf=if was then was.cf else ch:GetPivot()}
  ch:PivotTo(room.plan.spawn)
  ch:SetAttribute("AtHome",true)
  if was then settle(was.room) end
  return nil
 end
 -- the guilds of the world have a hall each: a door in their own streets, their people inside
 local npcGuilds={}
 local function enterHall(p,def)
  local s=S.sessions[p]
  local life=s and s.profile.Data.life
  if not life or not life.alive then return "Start a life first." end
  if not walking[p] or not p.Character or not canVisit(p) then return "Return to the city first." end
  if visits[p] then
   if visits[p].ch==p.Character then return nil end
   visits[p]=nil
  end
  local g=npcGuilds[def.id]
  if not g then
   local n=def.name
   g={id="npc:"..def.id,npc=def,name=string.upper(string.sub(n,1,1))..string.sub(n,2),logo=Guilds.people.logo(def),book={deeds=GuildPlace.LEVELS[GuildDoors.TIER_LEVEL[def.tier] or 1],members={}},requests={}}
   npcGuilds[def.id]=g
  end
  g.eyes=life -- (whose years its board counts: whoever came in first)
  return visit(p,g,"hall")
 end
 local doorsOk,doorsErr=pcall(function() S.guildDoors=GuildDoors.install(S,Map,world,enterHall) end)
 if not doorsOk then warn("[Residences] the guilds' doors: "..tostring(doorsErr)) end
 S.enterGuildHall=enterHall
 -- what a guild has done together: every Gate one of them clears (Progress), every war it wins
 -- (GuildWars). Enough of it and the guild is a level higher: its hall, its lodge and its tower grow
 function S.guildDeed(p,n)
  local g=member[p]
  if not g then return end
  local before=GuildPlace.levelOf(g.book.deeds)
  g.book.deeds=math.min(99999,(g.book.deeds or 0)+n)
  save(g)
  for _,room in rooms[g] or {} do tally(g,room) end
  local level=GuildPlace.levelOf(g.book.deeds)
  if level>before then
   for who,v in member do
    if v==g then pcall(S.pushTo,who,{toast=g.name.." is a level "..level.." guild. "..GuildPlace.GROWS[level]}) end
   end
  end
 end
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
   local report=S.sim.newReport()
   S.sim:push(life,report,{kind="log",text="Built a guild watchtower beside the lodge.",deltas={money=-120}})
   S.pushTo(p,S.lifeResponse(s,report))
  elseif op=="shop" then
   -- (a place like any other now: its own page, to buy it or to look after it)
   local own=S.sim.pack.estate and S.sim.pack.estate.Assets.tierOf(life,"corner_shop")>0
   S.pushTo(p,{openPlaces=if own then {id="corner_shop"} else {buy="corner_shop"}})
  elseif op=="base" then
   if visits[p] or not atDoor then return fail("Buy property at the residence.") end
   if life.pending or life.battle or life.run then return fail("Finish the current event first.") end
   if life.flags.ownsGuildLodge then return fail("Already owned.") end
   if not g or g.owner~=p then return fail("Only a guild leader can buy the lodge.") end
   if life.money<45 then return fail("You need 45 million won.") end
   life.money-=45
   life.flags.ownsGuildLodge=true
   local report=S.sim.newReport()
   S.sim:push(life,report,{kind="log",text="Your guild has a lodge. The shop downstairs pays 5 million won a year.",deltas={money=-45}})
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
   local err=visit(p,g,a.part)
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
    local new={id=i,owner=p,name=name,logo=logo,requests={},book={v=1,name=name,logo=logo,made=now,named=now,drawn=now,members={},deeds=0}}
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
    for _,room in rooms[g] or {} do dress(g,room) end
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
  local out={ok=true,shop=S.sim.pack.estate~=nil and S.sim.pack.estate.Assets.tierOf(life,"corner_shop")>0,lodge=life.flags.ownsGuildLodge,balance=life.money,inside=visits[p]~=nil or (homes()~=nil and homes().isHome(p)),near=atDoor,rows={},name=g and g.name,logo=g and g.logo,leader=g and g.owner==p,said=said}
  out.inHall=visits[p] and visits[p].kind or nil
  if g and g.owner==p then
   out.given=g.book.given
   out.nameWait=math.max(0,GuildBook.NAME_WAIT-(os.time()-g.book.named))
  end
  if g then
   local leader=S.sessions[g.owner]
   local deed=leader and leader.profile.Data.life
   out.level,out.nextAt=GuildPlace.levelOf(g.book.deeds)
   out.deeds=g.book.deeds or 0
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