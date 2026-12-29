--[[
	WHO COMES INTO A GATE WITH YOU, AND WHOSE GATE IT IS (BitLeveling). The owner: "when u go into
	gates that not a random npc comes with u unless its ur guild". Live server, offline.
		lune run tests/who_comes_check
	  1. alone: nobody comes along, in an ordinary Gate and in a Red one
	  2. your own guild: nobody until you ask; then one or two by name, in the guild's uniform, with
	     their real class; remembered; a name that isn't on your list is ignored
	  3. your own party still comes, and theirs is the first place
	  4. a held Gate: its card says who, the fee and what you keep; two of its people stand outside,
	     its team waits while you are in there and nobody of it follows you in; cleared, it closes
	  5. a guild's own hall and its streets: its people with their weapons, one training, some walking,
	     what it hunts on the walls; the way to a Gate it holds; its master takes your application or
	     says your next step; two or three of them near its door, inside the street's limit of 120
	  6. rising in it; friends and rivals
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local LiveRig = require("./live_rig")

local env = LiveRig.boot({ players = 3 })
local roblox, Loader, S = env.roblox, env.Loader, env.S
local V3 = roblox.Vector3
local shared = env.shared
local failures = 0
local function check(ok: any, what: string, more: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if more ~= nil and not ok then ": " .. tostring(more) else ""))
	if not ok then
		failures += 1
	end
end
local HW = env.Engine.HunterWorld
local Guilds = Loader.require(shared.Games.BitLeveling.Guilds)
local People = Guilds.people

-- a licensed Hunter of 24 at a rank
local function hunter(seed: number, rank: number): any
	local l = env.newLife(seed)
	l.age, l.year = 24, 30
	for id, f in env.sim.pack.forms do
		if f.hunterRank == rank then
			l.form = id
			break
		end
	end
	l.flags.awakened, l.flags.licensed, l.flags.class_fighter = true, true, true
	l.pending, l.battle, l.battleWith, l.run, l.queue = nil, nil, nil, nil, {}
	return l
end
for i = 1, 3 do
	env.setLife(i, hunter(500 + i, 3))
end
check(HW.playerRank(env.sim, env.lives[1]) == 3, "a C-rank Hunter to try it with", HW.playerRank(env.sim, env.lives[1]))
local okLive, errLive = env.install()
check(okLive, "the live server installs", errLive)
if not okLive then
	process.exit(1)
end
env.flush()
local P = env.players
for i = 1, 3 do
	local r = S.handlers.hwWalk(P[i], env.sessions[i], { on = true })
	check(r and r.ok, "player " .. i .. " is in the city", r and r.error)
	env.advance(0.3)
end
local D = S.HunterLive.dungeons
local gates = S.HunterLive.gates
local life = env.lives[1]
Guilds.state(life)

-- a Gate gone into, its party stood up, and who is there
local nextId = 70000
local function enter(o: any?): (any, any)
	nextId += 1
	local b = { allies = o and o.allies or nil }
	life.battle = b
	local at = roblox.CFrame.new(V3.new(4000, 300, nextId % 1000 * 30))
	local inst: any = { raid = true, hostLife = life, id = nextId, layout = { entry = at } }
	for k, v in o or {} do
		if k ~= "allies" then
			inst[k] = v
		end
	end
	D.bringRecruits(inst, b)
	D.bringAllies(inst)
	life.battle = nil
	return inst, b
end
local function names(inst: any): string
	local out = {}
	for _, r in inst.allies or {} do
		table.insert(out, r.model and r.model.Name or "?")
	end
	return table.concat(out, ", ")
end

print("1. alone")
check(D.partnerFor == nil and D.SOLO_PARTNER == nil, "no partner is sent")
check(names((enter())) == "", "an ordinary Gate: nobody", names((enter())))
check(names((enter({ red = true }))) == "", "a Red Gate: nobody (its lost Hunters are found in there, and only then walk with you)")
check(People.bringable(life, 3).max == 0, "in no guild, there is nobody to ask")

print("2. your own guild")
local def = Guilds.byId.ironvale
Guilds.join(env.sim, life, "ironvale", {})
local b = People.bringable(life, 3)
check(b.max >= 1 and #b.list >= 2, string.format("in Ironvale: %d of its people can be asked, %d at a time", #b.list, b.max))
check(names((enter())) == "", "and still nobody comes until you ask")
local high = 0
for _, m in b.list do
	high = math.max(high, m.rank)
end
check(high <= 4, "nobody more than a rank over you")
People.setBring(life, 3, { "ironvale:99", "skyforge:1", b.list[1].key, b.list[1].key })
check(#life.gd.bring == 1 and life.gd.bring[1] == b.list[1].key, "names that aren't on your list are ignored", #life.gd.bring)
local inst = enter()
check(names(inst) == b.list[1].name, "asked: they come in, by name", names(inst))
local r = inst.allies and inst.allies[1]
check(r and r.model:GetAttribute("Class") == b.list[1].class and r.fighter and r.hum.MaxHealth > 100, "a Hunter of their class, on your side")
check(names((enter())) == b.list[1].name, "and again next time: it's remembered")
check(names((enter({ story = true }))) == "", "a story's Gate: only whom the story brings")
life.gd.vice = true
Guilds.ensure(env.sim, life)
local b5 = People.bringable(life, 3)
local master = nil
for _, m in b5.list do
	master = master or (if m.part == "master" then m else nil)
end
check(master ~= nil and b5.max == 2, "a Vice Master can ask the guild's master, and two at a time")
if master then
	People.setBring(life, 3, { master.key, b5.list[#b5.list].key })
	local i2, bb = enter()
	check(#(i2.allies or {}) == 2 and string.find(names(i2), master.name, 1, true) ~= nil, "both come", names(i2))
	local look = bb.allies[1].look
	check(look and look.person == "guild:ironvale:" .. master.name and look.overrides.top ~= nil and look.overrides.back == "long_cape", "in their own face and the guild's uniform", look and look.person)
	-- a full party has no room for more than fits
	local four = {}
	for k = 1, 3 do
		four[k] = { key = "ally:" .. k, name = "Friend " .. k, rank = 3, class = "fighter", hp = 100, maxHp = 100 }
	end
	print("3. your own party")
	local i3 = enter({ allies = four })
	check(#(i3.allies or {}) == 4 and i3.allies[1].model.Name == "Friend 1", "the friends you asked come first, and one of the guild in what room is left", names(i3))
end
People.setBring(life, 3, {})
check(life.gd.bring == nil and names((enter())) == "", "Nobody, chosen again: nobody")

-- someone you are close to (Games/BitLeveling/Bonds fills this list)
life.relations = life.relations or {}
local was = table.clone(life.relations)
table.insert(life.relations, { id = 9007, first = "Sora", last = "Yeo", kind = "friend", gender = "female", alive = true, age = 26, bond = 85, rank = 3, class = "healer" })
table.insert(life.relations, { id = 9008, first = "Minho", last = "Gil", kind = "friend", gender = "male", alive = true, age = 26, bond = 5, rank = 3, class = "tank" })
local bl = People.bringable(life, 3)
local close, first, guildFirst = env.sim.pack.bonds.canBring(life, 3), nil, nil
for i, m in bl.list do
	first = first or (if m.key == "bond:9007" and m.name == "Sora Yeo" then i else nil)
	guildFirst = guildFirst or (if m.part ~= "bond" then i else nil)
end
check(first and guildFirst and first < guildFirst and bl.list[1].key == close[1].key, "a person you are close to comes before the guild's, the closest first", tostring(first) .. " " .. tostring(guildFirst))
local stranger = false
for _, m in bl.list do
	stranger = stranger or m.key == "bond:9008"
end
check(not stranger, "somebody you hardly know isn't on it")
People.setBring(life, 3, { "bond:9007" })
local ib, bb2 = enter()
check(names(ib) == "Sora Yeo" and bb2.allies[1].rel == 9007 and ib.allies[1].ally and ib.allies[1].ally.rel == 9007, "and comes in when asked, still known as the one you're close to", names(ib))
People.setBring(life, 3, {})
life.relations = was

print("4. a Gate another guild holds")
life.gd.guild, life.gd.vice, life.career = "ironvale", nil, life.career
local Map = Loader.require(env.server.HunterLive.Map)
-- (a second of the city's clock, and of its Gates')
local function live(seconds: number)
	for _ = 1, math.ceil(seconds) do
		env.advance(1)
		gates.step()
	end
end
local site = Map.sites[3]
local inc = S.HunterLive.spawn({ site = site, rank = 3, kind = "gate" })
check(inc ~= nil, "a C-rank Gate opens in the city")
if inc then
	live(2)
	inc.auction, inc.unseen = nil, nil
	Guilds.setOwner(inc, Guilds.byId.crimson_kite)
	inc.readRank = 3
	-- (who waits in there, and the boss, are named to your screen while you still walk to the door)
	do
		local ch = P[1].Character
		ch:PivotTo(require("@lune/roblox").CFrame.new(inc.pos.X + 60, inc.pos.Y + 3, inc.pos.Z))
		gates.ahead()
		local list = string.split(P[1]:GetAttribute("GateKinds") or "", ",")
		local DT = env.sim.pack.dungeonTypes or Loader.require(env.shared.Games.BitLeveling.DungeonTypes)
		local boss = inc.dungeon and DT.bossFor(inc.dungeon, inc.rank)
		check(#list >= 3 and (boss == nil or table.find(list, boss) ~= nil), "sixty studs from its door, the models of who's inside and of its boss are asked for", table.concat(list, ",") .. " boss " .. tostring(boss))
	end
	local card, bring = gates.gateCard(life, inc)
	check(card.holder and card.holder.short == "Crimson Kite" and card.holder.logo ~= nil and card.fee and card.keep, "its card says who holds it, the fee and what you keep", card.fee)
	check(bring and #bring.list >= 2 and #bring.now == 0, "and who of your own guild could come: nobody picked")
	do -- (well under what the rank asks: the card says so; with what it asks, nothing)
		local Stats = Loader.require(shared.Hunter.Attributes)
		local main = Stats.CLASS_MAIN[S.HunterLive.power.sheet(life).class]
		local was = life.stats[main]
		life.stats[main] = 5
		live(1)
		local low = gates.gateCard(life, inc).under
		life.stats[main] = 400
		live(1)
		local fine = gates.gateCard(life, inc).under
		life.stats[main] = was
		check(low ~= nil and low.stat == Stats.NAMES[main] and low.have < low.usual and fine == nil, string.format("a Hunter well under it is told: %s %s, most here have %s", tostring(low and low.stat), tostring(low and low.have), tostring(low and low.usual)))
	end
	inc.assoc = true
	live(2)
	local guards = {}
	for _, g in inc.responders do
		if g.guard then
			table.insert(guards, g)
		end
	end
	check(#guards == 2 and guards[1].model:GetAttribute("Guild") == "crimson_kite" and guards[1].model.Name ~= "Hunter", "two of its people stand at the door, by name", #guards)
	-- a Hunter goes in: its team waits outside
	-- (the live Dungeon's step would walk this one's rooms: it's put away before each of its turns)
	local run = { gateKey = inc.key, done = false, players = {}, host = P[1] }
	local real = D.instances
	D.instances = { run }
	inc.at.raid = env.now() - inc.t0 + 1.5
	live(2)
	check(not inc.raidSent and not inc.inside, "while a Hunter is in there its team keeps out")
	D.instances = real
	local team = gates.team(inc, 4)
	check(team and #team == 4 and team[1].look ~= nil, "its team is four of its own people, dressed")
	inc.at.raid = env.now() - inc.t0
	live(2)
	check(inc.raidSent and #inc.raiders >= 3 and inc.raiders[1].model:GetAttribute("Guild") == "crimson_kite", "nobody in there: they go in themselves")
	inc.outcome, inc.resolved = "cleared", true
	live(2)
	local rec = Guilds.record.of(life, Guilds.byId.crimson_kite)
	check(rec.log[1] and rec.log[1].what == "cleared", "and it goes in the guild's record", rec.log[1] and rec.log[1].what)
end

print("5. the guilds' halls")
do
	local n, own = 0, nil
	for name, at in S.guildHallPlaces or {} do
		n += 1
		own = if name == "Ironvale hall" then at else own
	end
	local seoul = 0
	for _, g in Guilds.list do
		seoul += if People.turf(g) then 1 else 0
	end
	check(n == seoul and own ~= nil, string.format("every guild of Seoul has a door in the city (%d of %d)", n, seoul))
	local places = S.handlers.hwPlaces(P[1], env.sessions[1], {})
	check(places and places.ok and places.places["Ironvale hall"] ~= nil, "the way there can be shown", places and places.error)
	life.battle, life.run, life.pending = nil, nil, nil
	life.gd.guild = "ironvale"
	local err = S.enterGuildHall(P[1], Guilds.byId.ironvale)
	check(err == nil and P[1].Character:GetAttribute("AtHome") == true, "in through the door", err)
	local hall, inside = nil, {}
	for _, d in env.workspace:GetDescendants() do
		if d:IsA("ProximityPrompt") and d.Name == "GuildTalk" and d.Parent.Parent:GetAttribute("Guild") == "ironvale" then
			table.insert(inside, d)
			hall = d.Parent.Parent.Parent
		end
	end
	local list = People.members(Guilds.byId.ironvale)
	check(hall and #inside == #list, string.format("its %d people are in there, by name", #list), #inside)
	local close = 0
	for i, a in inside do
		for j = i + 1, #inside do
			if (a.Parent.Position - inside[j].Parent.Position).Magnitude < 2.6 then
				close += 1
			end
		end
	end
	check(close == 0, "nobody stands in anybody", close)
	-- (each with their own weapon, and something to do)
	local bare, struck, walks = {}, false, 0
	for _, a in inside do
		local rig = a.Parent.Parent
		if rig:GetAttribute("WeaponFamily") == nil and rig:GetAttribute("WeaponBase") == nil then
			table.insert(bare, rig.Name)
		end
		walks += if a.Parent.Anchored then 0 else 1
	end
	check(#bare == 0, "each of them has a weapon of their own", table.concat(bare, ", "))
	for _ = 1, 6 do
		env.advance(1)
		for _, a in inside do
			struck = struck or a.Parent.Parent:GetAttribute("ActionPose") ~= nil
		end
	end
	check(struck and walks >= 1, "one of them trains, and somebody is always walking about", walks)
	local plates = {}
	for _, d in env.workspace:GetDescendants() do
		if d.Name == "TrophyPlate" then
			for _, t in d:GetDescendants() do
				if t:IsA("TextLabel") then
					plates[t.Text] = true
				end
			end
		end
	end
	local Trophies = Loader.require(shared.Hunter.GuildTrophies)
	local missing = {}
	for _, theme in Guilds.byId.ironvale.specialty do
		if not plates[Trophies.NAMES[theme]] then
			table.insert(missing, theme)
		end
	end
	for theme in Guilds.THEMES do
		if not Trophies.NAMES[theme] then
			table.insert(missing, theme)
		end
	end
	check(#missing == 0, "what the guild hunts is on its walls (and there is a piece for every kind)", table.concat(missing, ", "))
	life.gd.hallYear = nil
	life.gd.met = life.gd.met or {}
	life.gd.met[list[5].name] = nil
	local rels = #life.relations
	local said, rep = Guilds.greet(env.sim, life, Guilds.byId.ironvale, list[5])
	check(type(said) == "string" and rep ~= nil and #life.relations == rels + 1 and life.relations[#life.relations].guild == "ironvale", "talk to one of your own: you know each other now", said)
	local _, rep2 = Guilds.greet(env.sim, life, Guilds.byId.ironvale, list[6])
	check(rep2 == nil and #life.relations == rels + 1, "one new face a year")
	check(select(2, Guilds.greet(env.sim, life, Guilds.byId.skyforge, People.members(Guilds.byId.skyforge)[2])) == nil, "another guild's people only talk")
end
print("5b. what they tell you, and what their master does for you")
do
	local iron = Guilds.byId.ironvale
	local list = People.members(iron)
	-- (more than a line each: everybody of every guild says several things, none of them the same for all)
	local lines, short = {}, {}
	for _, m in list do
		local own = {}
		for n = 1, 6 do
			local said = Guilds.greet(env.sim, life, Guilds.byId.skyforge, m, { n = n })
			own[said] = true
			lines[said] = true
		end
		local k = 0
		for _ in own do
			k += 1
		end
		if m.part ~= "master" and k < 4 then
			table.insert(short, m.name .. " " .. k)
		end
	end
	local total = 0
	for _ in lines do
		total += 1
	end
	check(#short == 0 and total >= #list * 2, string.format("each of them has their own few things to say (%d lines from %d people)", total, #list), table.concat(short, ", "))
	-- the way to a Gate they hold
	local gates = S.HunterLive.gates
	local inc = nil
	for _ = 1, 12 do
		if S.HunterLive.admin.open({ rank = 3 }, nil, "a test").ok then
			inc = S.HunterLive.incidents[#S.HunterLive.incidents]
			if not inc.unseen then
				break
			end
		end
	end
	gates.step()
	inc.owner, inc.ownerName, inc.ownerShort, inc.auction = "ironvale", iron.name, iron.short, nil
	inc.readRank = 6
	check(gates.held("ironvale") == inc, "the hall knows which Gate the guild holds now")
	-- (they send you to one you can go into: over your rank, they say so and mark nothing)
	local _, shut = gates.held("ironvale", life)
	check(shut == true, "an S-rank Gate isn't for this Hunter", shut)
	inc.readRank = 1
	local one, shut1 = gates.held("ironvale", life)
	check(one == inc and not shut1, "an E-rank one is", shut1)
	local post = nil
	for _, d in env.workspace:GetDescendants() do
		if d:IsA("ProximityPrompt") and d.Name == "GuildTalk" and d.Parent.Parent:GetAttribute("Guild") == "ironvale" then
			local m = People.members(iron)
			for _, who in m do
				if who.name == d.ObjectText and who.part == "officer" then
					post = post or d
				end
			end
		end
	end
	local before = #env.serverLog.one
	life.gd.met[post.ObjectText] = true
	life.gd.hallYear = life.year
	P[1].Character:PivotTo(roblox.CFrame.new(post.Parent.Position + V3.new(0, 0, 4)))
	post.Triggered:Fire(P[1])
	local way = nil
	for i = before + 1, #env.serverLog.one do
		local e = env.serverLog.one[i]
		way = way or (e.player == P[1] and type(e.data) == "table" and e.data.way)
	end
	local said = post.Parent:FindFirstChild("Said")
	check(said ~= nil and string.find(said:FindFirstChildOfClass("TextLabel").Text, "We hold the E-rank Gate at", 1, true) ~= nil, "whoever stands by the door tells you about it", said and said:FindFirstChildOfClass("TextLabel").Text)
	check(way and way.name == "Gate " .. inc.id and math.abs(way.at[1] - (inc.ground or inc.pos).X) < 1, "and the way there is on your screen", way and way.name)
	-- the master: told first, done when you ask again
	life.gd.guild, life.gd.app, life.career = nil, nil, nil
	life.gd.applied = {}
	life.actionsLeft, life.age = 3, 24
	local boss = People.members(iron)[1]
	local open = nil
	for _, g in Guilds.list do
		if not open and People.turf(g) and Guilds.canApply(env.sim, life, g.id) then
			open = g
		end
	end
	check(open ~= nil, "a guild that would take them")
	if open then
		local head = People.members(open)[1]
		local s1, r1, k1 = Guilds.greet(env.sim, life, open, head, { n = 1 })
		check(r1 == nil and k1 == "ask" and life.actionsLeft == 3 and string.find(s1, "again", 1, true) ~= nil, "its master says you may ask, and nothing is spent yet", s1)
		local s2, r2, k2 = Guilds.greet(env.sim, life, open, head, { n = 2, again = true })
		check(r2 ~= nil and k2 == "done" and life.actionsLeft == 2 and life.gd.app and life.gd.app.id == open.id, "ask again: your application is in, the same as from its page", s2)
		life.pending, life.queue, life.gd.app = nil, {}, nil
	end
	life.age = 15
	local s3, r3, k3 = Guilds.greet(env.sim, life, iron, boss, { n = 1, again = true })
	check(r3 == nil and k3 == nil and string.find(s3, "17", 1, true) ~= nil, "too young: the master says what it takes", s3)
	life.age = 24
	life.gd.guild = "ironvale"
	life.career = { id = "guild_hunter", rank = 1, years = 1, rankYears = 1 }
	life.gd.favour, life.gd.rose = 5, nil
	local s4, r4 = Guilds.greet(env.sim, life, iron, boss, { n = 1 })
	check(r4 == nil and string.find(s4, "Next for you", 1, true) ~= nil and string.find(s4, "favour", 1, true) ~= nil, "in your own guild: your next step, and what it needs", s4)
	life.gd.favour = 40
	local s5, _, k5 = Guilds.greet(env.sim, life, iron, boss, { n = 2 })
	local s6, r6 = Guilds.greet(env.sim, life, iron, boss, { n = 3, again = true })
	check(k5 == "ask" and r6 ~= nil and life.career.rank == 2, "earned it: yours when you ask again", s5 .. " / " .. s6)
	inc.outcome, inc.resolved, inc.closing = "cleared", true, true
end
print("5c. on their own streets")
do
	local Npcs = S.HunterLive.npcs
	local gates = S.HunterLive.gates
	S.leaveResidence(P[1])
	local at = S.guildDoors.spots.ironvale
	P[1].Character:PivotTo(roblox.CFrame.new(at + V3.new(0, 3, 200)))
	for i = 2, 3 do
		P[i].Character:PivotTo(roblox.CFrame.new(at + V3.new(0, 3, 205)))
	end
	for _ = 1, 24 do
		env.advance(0.5)
		gates.step()
	end
	local list = gates.street.here.ironvale
	local names, wrong = {}, 0
	for _, m in People.members(Guilds.byId.ironvale) do
		names[m.name] = m
	end
	for _, c in list do
		local m = names[c.model.Name]
		wrong += if m and m.part ~= "master" and c.model:GetAttribute("GuildLogo") and (c.model.PrimaryPart.Position - at).Magnitude < 130 then 0 else 1
	end
	check(#list == gates.street.want(Guilds.byId.ironvale) and wrong == 0, string.format("%d of its people are near its door", #list), wrong)
	check(#Npcs.civilians <= Npcs.MAX_CIVILIANS, "all of them inside the street's own limit", #Npcs.civilians)
	local crowd = 0
	for _, c in list do
		crowd += if c.model:GetAttribute("Rank") == nil and c.model:FindFirstChildWhichIsA("ProximityPrompt", true) == nil and c.model:GetAttribute("Kind") == nil then 1 else 0
	end
	check(crowd == #list, "nothing on them that would keep them drawn far off (what client/Graphics.isCrowd asks)", crowd)
	-- one of them is wanted at a Gate: off the street
	local Folk = Loader.require(env.server.HunterLive.GuildFolk)
	local c = list[1]
	local who = Folk.who(Guilds.byId.ironvale, names[c.model.Name])
	local r = Npcs.responder("hunter", at + V3.new(60, 1, 0), at, who.look, who.class)
	Folk.sign(r, who)
	gates.street.step(env.now())
	check(c.model.Parent == nil and table.find(Npcs.civilians, c) == nil and Folk.busy(who.key), "called to a Gate, they leave the street: nobody is in two places")
	-- a full street makes room, and is never over its limit
	Npcs.spawnCivilians(200, S.HunterLive.map and S.HunterLive.map.waypoints or Loader.require(env.server.HunterLive.Map).waypoints)
	for _ = 1, 10 do
		gates.street.step(env.now())
	end
	check(#Npcs.civilians <= Npcs.MAX_CIVILIANS and #list == gates.street.want(Guilds.byId.ironvale), "a full street makes room for them", #Npcs.civilians .. " " .. #list)
	-- everybody leaves: they go in
	for i = 1, 3 do
		P[i].Character:PivotTo(roblox.CFrame.new(at + V3.new(900, 3, 900)))
	end
	gates.street.step(env.now())
	gates.street.step(env.now())
	check(#list == 0, "nobody about: they go in", #list)
end
print("6. rising in it")
do
	life.gd.guild, life.gd.vice, life.gd.rose = "ironvale", nil, nil
	life.career = { id = "guild_hunter", rank = 1, years = 1, rankYears = 1 }
	life.gd.favour = 5
	local nx = Guilds.rise(env.sim, life)
	check(nx and not nx.ok and nx.need == 15, "a Recruit is told what the next place asks", nx and nx.why)
	check(select(2, Guilds.askRise(env.sim, life)) ~= nil and life.career.rank == 1, "and doesn't get it early")
	life.gd.favour = 20
	check(Guilds.askRise(env.sim, life) ~= nil and life.career.rank == 2 and life.gd.favour == 5 and Guilds.rankOf(life) == 2, "with the favour: a Member, and it is spent")
	life.gd.favour = 100
	check(Guilds.askRise(env.sim, life) == nil and life.career.rank == 2, "once a year")
	life.gd.rose, life.gd.loyalty, life.career.rank, life.age = nil, 70, 5, 30
	check(Guilds.askRise(env.sim, life) ~= nil and life.gd.vice == true and Guilds.rise(env.sim, life) == nil, "an Officer can have the vice master's chair, and that is the top")
	local bad = {}
	for _, g in Guilds.list do
		local fr = People.friends(g)
		if #fr < 1 then
			table.insert(bad, g.id)
		end
		for _, id in fr do
			if table.find(g.rivals or {}, id) or not table.find(People.friends(Guilds.byId[id]), g.id) then
				table.insert(bad, g.id .. "/" .. id)
			end
		end
	end
	check(#bad == 0, "every guild has a friend, never a rival, and it goes both ways", table.concat(bad, ", "))
	check(Guilds.gateFee(4, "friend") < Guilds.gateFee(4) and Guilds.gateFee(4, "rival") > Guilds.gateFee(4), "a friend's fee is less, a rival's is more")
	local pg = Guilds.page(env.sim, life, "crimson_kite")
	check(pg and pg.cleared > 0 and pg.standing.place >= 1 and pg.hall == "Crimson Kite hall", "a guild's page has its record, its place and its hall")
end

print(if failures == 0 then "\nNobody walks into a Gate with you unless you asked them." else string.format("\n%d failure(s)", failures))
process.exit(if failures > 0 then 1 else 0)
