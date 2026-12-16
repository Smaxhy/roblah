-- Private apartments and player guilds for this server. Story guilds stay independent.
return function(S,Map,world,walking,canVisit)
 local P=game:GetService("Players")
 local groups,member,rooms,visits,slots,last={},{},{},{},{},{}
 local names={"◆ Jade","▲ Ember","◇ Dawn","● Tide","■ Grove","★ Dusk"}
 local palette={0x24b397,0xf17348,0xf1bc52,0x459ad3,0x74b869,0xac85f2}
 S.cityGuild=function(player) return member[player] end
 -- (guild wars: server/HunterLive/GuildWars reads a guild's name, its members and the others)
 S.cityGuildName=function(g) return g and names[g.id] end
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
 local function leaveGuild(p)
  local g=member[p]
  if not g then return end
  if visits[p] and visits[p].key==g then leaveRoom(p) end
  member[p]=nil
  if g.ready then g.ready[p]=nil end
  if g.owner==p then
   removeRoom(g)
   groups[g.id]=nil
   for who,v in member do if v==g then member[who]=nil end end
  end
 end
 P.PlayerRemoving:Connect(function(p)
  visits[p]=nil last[p]=nil removeRoom(p) leaveGuild(p)
  for _,g in groups do g.requests[p]=nil end
 end)
 local upgrades={
    {name="Study",cost=120,benefit="Gain 1 Intelligence each birthday and 1 crystal per clear."},
    {name="Private forge",cost=450,benefit="Craft at home. Earn 8M won per year and 1 frame per clear."},
    {name="Master workshop",cost=1500,benefit="Earn 35M won per year and 1 lens per clear."}
 }
 local function ownsRoom(p,room,range,at)
    local v=visits[p]
    return room and rooms[p]==room and v and v.key==p and v.ch==p.Character and walking[p] and canVisit(p)
        and p.Character and (p.Character:GetPivot().Position-at).Magnitude<=range
 end
 -- (the home forge: your own apartment, tier 2 or better, standing at the anvil)
 S.atPrivateForge=function(p,life)
    local room=rooms[p]
    if not room or not life or not life.flags or (life.flags.homeTier or 0)<2 then return false end
    local forge=room.forge
    return forge~=nil and forge.Parent~=nil and ownsRoom(p,room,10,forge.Position) and true or false
 end
 local function decorate(room,tier)
    room.forge=nil
    local prev=room.model:FindFirstChild("Upgrades")
    if prev then prev:Destroy() end
    local items=Instance.new("Model",room.model) items.Name="Upgrades"
    local function fit(name,x,y,z,w,h,d,color,mat)
        local v=Instance.new("Part")
        v.Name=name v.Size=Vector3.new(w,h,d) v.Position=room.pos+Vector3.new(x,y,z)
        v.Color=Color3.fromHex(color) v.Material=mat or Enum.Material.Wood
        v.Anchored=true v.CanCollide=false v.Parent=items
        return v
    end
    if tier>=1 then
        for _,h in {3.8,5.1} do fit("Oak shelf",2,h,7.36,5,.12,.79,"6f452d") end
        for i=0,11 do
            local height=.62+(i%4)*.11
            fit("Book",.05+i*.34,3.87+height/2,7.32,.29,height,.52,({"27435c","ac7147","284f4b","dbbf94"})[i%4+1])
        end
        fit("Stem",5.95,1.9,6.1,.09,3.8,.09,"bb8f51",Enum.Material.Metal)
        local v=fit("Linen lamp",5.95,4,6.1,1.15,.88,1.15,"ffdb9a",Enum.Material.Neon)
        local light=Instance.new("PointLight",v) light.Range=10 light.Brightness=.8 light.Color=v.Color
    end
    if tier>=2 then
        local anvil=fit("HomeForge",7.8,2.77,-6.84,2.2,.43,1.05,"344154",Enum.Material.Metal)
        room.forge=anvil
        fit("ForgeEmber",7.8,2.81,-6.3,1.6,.083,.05,"ff922e",Enum.Material.Neon)
        local prompt=Instance.new("ProximityPrompt",anvil)
        prompt.ActionText="Craft and enchant" prompt.ObjectText="Private forge"
        prompt.KeyboardKeyCode=Enum.KeyCode.J prompt.MaxActivationDistance=7 prompt.RequiresLineOfSight=false
        prompt.Triggered:Connect(function(owner)
            local session=S.sessions[owner]
            local life=session and session.profile.Data.life
            if life and life.alive and S.atPrivateForge(owner,life) then S.HunterForge.openFor(owner) end
        end)
        fit("Workbench",7.8,2,-6.8,3.3,.24,1.65,"81573d")
        for _,x in {6.5,9} do fit("Steel leg",x,1,-6.8,.22,2,1.32,"253447",Enum.Material.Metal) end
        for i=1,3 do
            fit("Component tray",6.4+i*.72,2.4,-6.8,.65,.52,.9,"263842",Enum.Material.Metal)
            fit("Tray label",6.4+i*.72,2.44,-6.34,.4,.11,.04,"72d5c6",Enum.Material.Neon)
        end
    end
    if tier>=3 then
        for _,x in {-8,8} do
            fit("Planter",x,1,6.5,1.2,1.85,1.2,"be8869",Enum.Material.Slate)
            for i=-2,2 do
                local leaf=fit("Leaf",x+i*.26,2.8,6.5,.4,2.3,.48,if i%2==0 then "336354" else "52866b",Enum.Material.Grass)
                leaf.Orientation=Vector3.new(0,0,-18*i)
            end
        end
        fit("Cove",0,7.45,7.64,18,.07,.07,"ffd098",Enum.Material.Neon)
    end
 end
 local function visit(p,g)
  local key=g or p
  local ch=p.Character
  if not rooms[key] then
   local src=world:FindFirstChild("Hunter Residence",true)
   if not src then return "Residence is loading." end
   local i=1 while slots[i] do i+=1 end
   local m=src:Clone()
   local floor=m:FindFirstChild("Floor")
   if not floor then m:Destroy() return "Floor unavailable." end
   local pos=Vector3.new(3400+i*84,.6,250)
   m:PivotTo(m:GetPivot()+pos-floor.Position)
   local color=Color3.fromHex(string.format("%06x",palette[g and g.id or 4]))
   local function part(name,at,size,c)
    local v=Instance.new("Part") v.Anchored=true v.Name=name v.Size=size
    v.Position=pos+at v.Color=c v.Material=Enum.Material.SmoothPlastic v.Parent=m return v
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
       for j=-4,4 do facade("Lane stripe",j*9,-.575,side*20,4,.04,.16,"e9cf87") end
       for j=-1,1 do
           local h=30+((j*7+i*5+side*2)%4)*7
           local x=j*26
           facade("Townhouse",x,h/2-.6,side*39,24,h,17,({"606975","935f4c","536978"})[j+2],Enum.Material.Brick)
           facade("Roof edge",x,h-.6,side*39,24.5,.55,17.5,"34414a")
           for floorN=1,math.floor(h/7) do
               for col=-1,1 do
                   facade("Window",x+col*7,floorN*7-3.6,side*30.4,4,3.5,.17,if (col+floorN+j)%5==0 then "dcb779" else "2c4056",Enum.Material.Glass)
               end
           end
       end
       facade("Side wing",side*34,18.4,0,14,38,53,"677079")
       for j=-2,2 do
           for k=0,4 do facade("Bay window",side*26.9,k*7+3,j*10,.15,3.5,6,"354c61",Enum.Material.Glass) end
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
   m.Name=if g then "Guild hall" else "Private studio"
   if not g then
    local linen=Color3.fromRGB(228,211,183)
    local timber=Color3.fromRGB(131,89,61)
    local function fit(name,x,y,z,w,h,d,c,mat)
        local obj=part(name,V(x,y,z),V(w,h,d),c)
        obj.Material=mat or Enum.Material.Wood
        return obj
    end
    fit("Kitchen",2,1.35,-6.7,8,2.6,2,timber)
    fit("Worktop",2,2.73,-6.7,8.2,.16,2.2,linen,Enum.Material.Marble)
    for i=0,3 do
        fit("Panel",-1+2*i,1.45,-5.66,1.91,2.21,.08,slate)
        fit("Handle",-1+2*i,2.15,-5.56,.68,.09,.11,linen,Enum.Material.Metal)
    end
    fit("Basin",3.9,2.84,-6.7,2.2,.08,1.4,slate,Enum.Material.Metal)
    fit("Tap",3.9,3.3,-7.3,.14,.95,.14,linen,Enum.Material.Metal)
    fit("Spout",3.9,3.73,-7,.14,.14,.65,linen,Enum.Material.Metal)
    fit("Sofa",2,.75,5.5,6,1.45,2.5,color,Enum.Material.Fabric)
    fit("Back",2,2,6.6,6,1.45,.5,color,Enum.Material.Fabric)
    for _,x in {0,2,4} do fit("Cushion",x,1.56,5.3,1.92,.26,2,linen,Enum.Material.Fabric) end
   end
   local pane=part("Window",V(10,4,0),V(.2,8,8),color)
   pane.Transparency=.65 pane.Material=Enum.Material.Glass
   for _,side in {-1,1} do
    local window=part("Glass",V(0,5,8*side),V(20,5,.15),color)
    window.Transparency=.7 window.Material=Enum.Material.Glass
   end
   if g then
    for _,v in m:GetChildren() do if table.find({"Bed","Quilt","Pillow","Desk","Seat","Monitor","Screen","Keyboard","Headboard","Throw"},v.Name) then v:Destroy() end end
    part("Council table",V(-3,1.35,0),V(4,2.4,9),slate)
    for _,z in {-3,0,3} do for _,x in {-6.5,.5} do part("Stool",V(x,.85,z),V(1.7,1.6,1.7),color) end end
   end
   local owner=g and S.sessions[g.owner]
   local deed=owner and owner.profile.Data.life
   if g and deed and deed.flags.ownsGuildLodge then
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
   local plate=part("Crest",V(-9.65,5.8,0),V(.2,5,9),slate)
   local gui=Instance.new("SurfaceGui",plate) gui.Face=Enum.NormalId.Right
   local label=Instance.new("TextLabel",gui) label.Size=UDim2.fromScale(1,1) label.BackgroundTransparency=1
   label.TextColor3=color label.TextScaled=true label.Font=Enum.Font.GothamBold
   label.Text=if g then names[g.id] else p.DisplayName
   local light=Instance.new("PointLight",plate) light.Brightness=1.6 light.Range=24 light.Color=Color3.fromRGB(255,230,190)
   if not g then
       local desk=m:FindFirstChild("Desk",true)
       if desk then
           local prompt=Instance.new("ProximityPrompt",desk)
           prompt.ActionText="Renovate" prompt.ObjectText="Apartment desk"
           prompt.KeyboardKeyCode=Enum.KeyCode.R prompt.MaxActivationDistance=7 prompt.RequiresLineOfSight=false
           prompt.Triggered:Connect(function(owner)
               if owner~=p or not ownsRoom(owner,rooms[p],9,desk.Position) then return end
               local h=S.handlers.hwGuildHome(owner,S.sessions[owner],{})
               if h.ok then game.ReplicatedStorage.LifeSim.Remotes.HunterLive:FireClient(owner,{apartment=h}) end
           end)
       end
   end
   local exit=Instance.new("ProximityPrompt",pane) exit.ObjectText="Front door" exit.ActionText="Return to street" exit.RequiresLineOfSight=false
   exit.Triggered:Connect(function(who) if visits[who] and visits[who].key==key then leaveRoom(who) end end)
   m.Parent=world
   slots[i]=true rooms[key]={model=m,i=i,pos=pos}
  end
  if not g then
      local room=rooms[key]
      local old=room.model:FindFirstChild("RaidShelf")
      if old then old:Destroy() end
      local shelf=Instance.new("Model",room.model) shelf.Name="RaidShelf"
      local life=S.sessions[p].profile.Data.life
      decorate(room,life.flags.homeTier or 0)
      local wins=tonumber(life.flags.raidWins) or 0
      local elite=tonumber(life.flags.eliteWins) or 0
      local function piece(size,offset,material,color)
          local v=Instance.new("Part") v.Anchored=true v.CanCollide=false
          v.Size=size v.Position=room.pos+offset v.Material=material v.Color=color v.Parent=shelf
          return v
      end
      local brass=Color3.fromRGB(205,152,79)
      piece(Vector3.new(6,.2,1.1),Vector3.new(2,4.7,-7.2),Enum.Material.Wood,Color3.fromRGB(79,48,38))
      for i,milestone in {1,3,5,10,20} do
          local x=2+(i-3)*1.1
          piece(Vector3.new(.78,.15,.65),Vector3.new(x,4.86,-7.2),Enum.Material.Metal,brass)
          if wins>=milestone then
              local gem=piece(Vector3.new(.55,.55,.55),Vector3.new(x,5.42,-7.2),Enum.Material.Neon,if elite>=i then brass else Color3.fromRGB(64,186,188))
              gem.Orientation=Vector3.new(45,0,45)
          end
      end
  end
  visits[p]={ch=ch,key=key,cf=ch:GetPivot()}
  ch:PivotTo(CFrame.lookAt(rooms[key].pos+Vector3.new(5,3.3,0),rooms[key].pos+Vector3.new(0,3.3,0)))
 end
 function S.handlers.hwGuildHome(p,s,a)
  a=if type(a)=="table" then a else {}
  local function fail(msg) return {ok=false,error=msg} end
  if not walking[p] or not p.Character or not canVisit(p) then return fail("Return to the city first.") end
  if visits[p] and visits[p].ch~=p.Character then visits[p]=nil end
  local g=member[p]
  local life=s.profile.Data.life
  if not life or not life.alive then return fail("Start a life first.") end
  local op=a.op
  if op then
   if os.clock()-(last[p] or -10)<.35 then return fail("Wait a moment.") end
   last[p]=os.clock()
  end
  if op=="upgrade" then
    local level=life.flags.homeTier or 0
    local nextTier=upgrades[level+1]
    local room=rooms[p]
    if not room or not visits[p] or visits[p].key~=p or (p.Character:GetPivot().Position-room.pos).Magnitude>16 then return fail("Visit your private home first.") end
    if life.battle or life.battleWith or life.pending or life.run then return fail("Finish your current activity first.") end
    if not nextTier or a.level~=level then return fail("This offer has changed.") end
    if life.money<nextTier.cost then return fail("You need "..nextTier.cost.." million won.") end
    life.money-=nextTier.cost
    life.flags.homeTier=level+1
    decorate(room,level+1)
    local report=S.sim.newReport()
    S.sim:push(life,report,{kind="log",text="Upgraded your apartment: "..nextTier.name,deltas={money=-nextTier.cost}})
    S.pushTo(p,S.lifeResponse(s,report))
  elseif op=="shop" or op=="base" then
   if visits[p] or not Map.home or (p.Character:GetPivot().Position-Map.home).Magnitude>18 then return fail("Buy property at the residence.") end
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
  elseif op=="return" then leaveRoom(p)
  elseif op=="flat" or op=="hall" then
   if op=="hall" and not g then return fail("Join a guild first.") end
   if not Map.home or (p.Character:GetPivot().Position-Map.home).Magnitude>18 then return fail("Follow the Home marker to the residence first.") end
   local err=visit(p,if op=="hall" then g else nil)
   if err then return fail(err) end
  elseif op=="create" or op=="join" then
   if g or type(a.id)~="number" or not names[a.id] then return fail("Choose an available crest.") end
   local v=groups[a.id]
   if op=="create" then
    if v then return fail("That crest is taken.") end
    for _,other in groups do other.requests[p]=nil end
    g={owner=p,id=a.id,requests={}} groups[a.id]=g member[p]=g
   elseif v then
    for _,other in groups do other.requests[p]=nil end
    v.requests[p]=true
   else return fail("This guild has closed.") end
  elseif op=="leave" then leaveGuild(p) g=nil
  elseif op=="accept" or op=="deny" or op=="remove" then
   if not g or g.owner~=p or type(a.uid)~="number" then return fail("Leader only.") end
   local who=P:GetPlayerByUserId(a.uid)
   if not who or who==p then return fail("Player unavailable.") end
   if op=="remove" then
    if member[who]==g then leaveGuild(who) end
   elseif g.requests[who] then
    g.requests[who]=nil
    if op=="accept" and not member[who] then for _,other in groups do other.requests[who]=nil end member[who]=g end
   end
  end
  local out={ok=true,shop=life.flags.ownsCornerShop,lodge=life.flags.ownsGuildLodge,balance=life.money,inside=visits[p]~=nil,near=Map.home and (p.Character:GetPivot().Position-Map.home).Magnitude<=18,rows={},name=g and names[g.id],leader=g and g.owner==p}
  out.inHall=visits[p] and visits[p].key~=p or false
  out.level=life.flags.homeTier or 0
  out.offer=upgrades[out.level+1]
  if g then
   local leader=S.sessions[g.owner]
   local deed=leader and leader.profile.Data.life
   out.refinery=deed and deed.flags.ownsGuildLodge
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
   for i,n in names do local v=groups[i] table.insert(out.rows,{id=i,name=n,taken=v~=nil,pending=v and v.requests[p]}) end
  end
  return out
 end
end