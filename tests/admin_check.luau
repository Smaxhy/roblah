--[[
	THE MOD MENU'S SERVER (server/Admin.luau), BitLeveling: what it offers and what every action
	does to a life, on a small server of one admin in Studio (the walked city's own actions, a
	Gate in the street, the taxi, a move's effect, are tests/admin_ui_check's: they need the city).

	  1. the catalog: nothing of the old game (the City's rarities, styles, trainers, techniques,
	     factions, turn-based bosses), no {token} and no title without a word in an event's name
	     (the "3:40" the owner saw), and everything the Hunter tabs pick from
	  2. the old game's actions are gone (a Color, old blood, techniques, trainers, styles...)
	  3. every Hunter action, checked on the life and the Hunter record: rank, class, level,
	     mastery, stars, limits, the Leveler, Rank Day, Licence Day, a Gate card, a world arc,
	     weapons by class, chests, money, titles, a home, a ride, guilds, an event, healing
	  4. only an admin

		lune run tests/admin_check
]]

local process = require("@lune/process")
local Loader = require("./loader")

process.env.LIFESIM_PACK = "BitLeveling"
-- (the menu takes so many presses a second and no more: here every press comes after the last one's rest)
local realClock, extra = os.clock, 0
Loader.globals.os = setmetatable({ clock = function()
	return realClock() + extra
end }, { __index = os })
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Engine = Loader.require(root.Engine)
local pack = Loader.pack(root)
local HW = Loader.require(root.Engine.HunterWorld)
local Weapons = Loader.require(root.Hunter.Weapons)
local Progression = Loader.require(root.Hunter.Progression)
local Abilities = Loader.require(root.Hunter.Abilities)
local hunterMods = {
	Progression = Progression,
	Abilities = Abilities,
	Unlocks = Loader.require(root.Hunter.Unlocks),
	Looks = Loader.require(root.Hunter.Looks),
	Accessories = Loader.require(root.Hunter.Accessories),
}
local sim = Engine.new(pack)

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then "  (" .. tostring(detail) .. ")" else ""))
	if not ok then
		failures += 1
	end
end

-- a small server: one player, an admin in Studio
local handlers = {}
local life = sim:newLife({ seed = 31, difficulty = "normal" })
life.age = 24
life.flags = life.flags or {}
life.money = 0
local pushed = {}
local target = { UserId = 77, Name = "Tester", DisplayName = "Tester", Character = nil }
local data = { life = life, links = {}, cosmetics = {}, unlocked = {}, hlProg = nil }
local session = { profile = { Data = data } }
local S = {
	sim = sim, Content = pack, handlers = handlers, Engine = Engine, Hunter = hunterMods,
	Config = { admin = { studio = true } }, sessions = { [target] = session },
	pushTo = function(_, payload)
		table.insert(pushed, payload)
	end,
	metaView = function()
		return {}
	end,
	recordDeath = function() end,
	lanternFor = function() end,
}
local studio = true
Loader.globals = {
	game = {
		GetService = function(_, name)
			if name == "RunService" then
				return { IsStudio = function()
					return studio
				end }
			elseif name == "Players" then
				return { GetPlayerByUserId = function(_, id)
					return if id == 77 then target else nil
				end, GetPlayers = function()
					return { target }
				end }
			end
			return {}
		end,
		CreatorType = "Group", CreatorId = 0,
	},
	Enum = { CreatorType = { User = "User", Group = "Group" } },
	os = Loader.globals.os, -- (the clock from above goes for the server too)
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local okA, Admin = pcall(Loader.require, server.Admin)
check(okA, "the mod menu's server loads", Admin)
local okI, errI = pcall(function()
	Admin.install(S)
end)
check(okI, "and installs", errI)
if not (okA and okI) then
	process.exit(1)
end

local function admin(payload)
	extra += 1
	payload.target = payload.target or 77
	local ok, res = pcall(handlers.admin, target, session, payload)
	if not ok then
		return { ok = false, error = "threw: " .. tostring(res) }
	end
	return res
end
local function unpend()
	life.pending = nil
	life.battle = nil
end

print("1. the catalog")
do
	local res = handlers.adminState(target)
	local cat = res.ok and res.admin and res.admin.catalog
	check(cat ~= nil, "the menu's state comes with the catalog")
	cat = cat or {}
	-- the old game's lists
	for _, key in { "styles", "trainers", "techniques", "factions", "careers", "bosses" } do
		check(cat[key] == nil, "no " .. key .. " list (the old game's)")
	end
	-- the rarities as BitLeveling names them
	local names = {}
	for _, t in cat.tiers or {} do
		names[t.id] = t.name
	end
	check(names.legendary == "One in a Generation" and names.unreal == "One in the World", "the talents' rarities are BitLeveling's", tostring(names.legendary) .. " / " .. tostring(names.unreal))
	local talentWords = true
	for _, t in cat.talents or {} do
		if t.affinity ~= nil then
			talentWords = false
		end
	end
	check(#(cat.talents or {}) > 20 and talentWords, "talents come without a sin", #(cat.talents or {}))
	-- event names: no {token}, none that is only numbers, the 3:40 card's real title
	local bad, raw, sawWatch = {}, {}, false
	for _, e in cat.events or {} do
		if not string.find(e.name, "%a") then
			table.insert(bad, e.name)
		end
		if string.find(e.name, "{", 1, true) or string.find(e.name, "}", 1, true) then
			table.insert(raw, e.name)
		end
		if e.name == "The Stopped Watch" then
			sawWatch = true
		end
	end
	check(#cat.events > 1000, "every event can be made to happen", #cat.events)
	check(#bad == 0, "no event's name is only numbers (the 3:40 the owner saw)", table.concat(bad, ", "))
	check(#raw == 0, "no event's name shows a {token}", table.concat(raw, ", "))
	check(sawWatch, "the nurse's watch card is The Stopped Watch now")
	check(Admin.cleanTitle("A Call from Abroad: {nc}") == "A Call from Abroad" and Admin.cleanTitle("3:40") == nil, "a title loses its tokens; numbers alone are no title")
	-- what the Hunter tabs pick from
	check(#(cat.classes or {}) == 6, "six classes", #(cat.classes or {}))
	check(#(cat.titles or {}) >= 100, "the titles", #(cat.titles or {}))
	check(#(cat.homes or {}) == 6, "six homes", #(cat.homes or {}))
	check(#(cat.rides or {}) >= 8, "the rides", #(cat.rides or {}))
	check(#(cat.guilds or {}) >= 100, "the guilds", #(cat.guilds or {}))
	check(#(cat.dungeons or {}) >= 50, "the kinds of place behind a Gate", #(cat.dungeons or {}))
	-- (by name: a new island or event adds its own here, and one that goes missing is told by its name)
	local there, gone = {}, {}
	for _, k in cat.live or {} do
		there[k.id] = (there[k.id] or 0) + 1
	end
	for _, id in { "saltwind", "jeju", "kettlehorn", "islandNext", "islandEnd", "monarch", "monarchNext", "monarchEnd", "corrow", "isaura", "marrowen", "saverne", "invasion", "bigHunt", "break", "worldBoss", "gateStorm", "crystalRain", "redAlarm", "patrol" } do
		if there[id] ~= 1 then
			table.insert(gone, id)
		end
	end
	check(#gone == 0 and #(cat.arcs or {}) == 2, "the city's eight events, the three island arcs and the Monarch Invasion with their next part and end, its four Monarchs, and the two story arcs", if #gone > 0 then table.concat(gone, ", ") else #(cat.arcs or {}))
	check(#(cat.elements or {}) >= 10, "the elements", #(cat.elements or {}))
	local live = 0
	for _, we in cat.worldEvents or {} do
		if we.live then
			live += 1
		end
	end
	check(live >= 6, "the world events say which have a city side", live)
end

print("2. the old game's actions are gone")
for _, op in { "color", "bloodYears", "technique", "trainer", "style", "rep", "career", "lifespan", "office" } do
	local res = admin({ op = op, id = "x", value = 10 })
	check(not res.ok and res.error == "Unknown action.", op .. ": not an action any more", res.error)
end

print("3. the Hunter's actions")
do
	-- rank and class
	local res = admin({ op = "rank", rank = 3 })
	check(res.ok and life.form == "hunter_c" and life.flags.awakened and life.flags.licensed and life.flags.aw_done, "rank C: awakened, licensed, a C-rank Hunter", res.error or life.form)
	check(HW.state(life).class ~= nil, "with a class when they had none", HW.state(life).class)
	res = admin({ op = "class", id = "mage" })
	check(res.ok and life.flags.class_mage and not life.flags.class_fighter and HW.state(life).class == "mage", "class: Mage (and not a Fighter any more)", res.error)
	res = admin({ op = "rank", rank = 6 })
	check(res.ok and life.form == "hunter_s", "rank S", res.error)

	-- the Hunter record
	res = admin({ op = "level", level = 1000 })
	check(res.ok and Progression.levelOf(data.hlProg.xp) == 1000, "Hunter Level 1,000", res.error)
	res = admin({ op = "level", level = 250 })
	check(res.ok and Progression.levelOf(data.hlProg.xp) == 250, "and back to 250", res.error)
	res = admin({ op = "mastery", rank = 5 })
	local mageMoves, atFive = 0, 0
	for _, ab in Abilities.forClass("mage") do
		mageMoves += 1
		if Progression.masteryRank(data.hlProg.mastery[ab.id]) == 5 then
			atFive += 1
		end
	end
	check(res.ok and mageMoves > 0 and atFive == mageMoves, "every Mage move at mastery V (awakened)", tostring(atFive) .. "/" .. tostring(mageMoves))
	res = admin({ op = "mastery", rank = 10 })
	check(res.ok and Progression.masteryRank(data.hlProg.mastery[Abilities.forClass("mage")[1].id]) == 10, "and at X", res.error)
	-- skill points: so many more to spend, they stay with the save, and only given ones can be taken back
	local function free()
		return Progression.available(Progression.clean(data.hlProg), "mage")
	end
	local before = free()
	res = admin({ op = "points", amount = 25 })
	check(res.ok and free() == before + 25 and data.hlProg.gift == 25, "25 skill points to spend", res.error or tostring(free() - before))
	check(string.find(res.toast or "", "+25 skill points", 1, true) ~= nil and string.find(res.toast, tostring(before + 25), 1, true) ~= nil, "and the menu says how many there are now", res.toast)
	res = handlers.adminState(target)
	local shown
	for _, p in (res.admin or {}).players or {} do
		shown = shown or (p.life and p.life.points)
	end
	check(shown == before + 25, "the menu's row shows them", tostring(shown))
	local star
	for id, node in Progression.nodes do
		if node.tree == "general" and node.root and not Progression.has(data.hlProg, id) then
			star = id
		end
	end
	if star then
		check(Progression.canAllocate(Progression.clean(data.hlProg), "mage", star), "a star can be charted with them", star)
	end
	res = admin({ op = "points", amount = -100000 })
	check(res.ok and free() == before and data.hlProg.gift == nil, "taken back: only what was given", tostring(free()))
	res = admin({ op = "points", every = true })
	check(res.ok and Progression.lacking(data.hlProg, "mage") == 0 and free() > before, "enough for every star", tostring(free()))
	res = admin({ op = "points", every = true })
	check(res.ok and Progression.lacking(data.hlProg, "mage") == 0, "asked again: nothing more is given", res.toast)
	res = admin({ op = "points", amount = 0 / 0 })
	check(res.ok, "a number that isn't one does nothing", res.error)
	res = admin({ op = "points", amount = -100000 })
	res = admin({ op = "stars", ranks = 10 })
	check(res.ok and Progression.available(data.hlProg, "mage") >= 0, "stars set by hand are paid for", tostring(Progression.available(data.hlProg, "mage")))
	check(Progression.fit(Progression.clean(data.hlProg), "mage") == 0, "so the next look at them takes none away")
	local starsOk = #Progression.ASC_ORDER.general > 0
	for _, tree in { "general", "mage" } do
		for _, id in Progression.ASC_ORDER[tree] do
			if Progression.ascRank(data.hlProg, id) ~= 10 then
				starsOk = false
			end
		end
	end
	check(res.ok and starsOk, "every ascendant star of the general sky and the Mage's at rank 10", res.error)
	res = admin({ op = "title", id = "all" })
	local titles = 0
	for _ in data.hlProg.titles do
		titles += 1
	end
	check(res.ok and titles == #Progression.TITLES, "every title", titles)
	res = admin({ op = "title", id = Progression.TITLES[3].id })
	check(res.ok and data.hlProg.title == Progression.TITLES[3].id, "a title, worn", res.error)

	-- limits and the Leveler
	life.form = "hunter_c"
	res = admin({ op = "limit999" })
	check(res.ok and sim:statCap(life, "strength") >= 999 and life.flags.limit_broken, "limits at 999 (for a C-rank too)", sim:statCap(life, "strength"))
	res = admin({ op = "maxStats", value = 999 })
	check(res.ok and life.stats.strength == 999 and life.stats.agility == 999, "every stat 999", life.stats.strength)
	res = admin({ op = "leveler" })
	check(res.ok and life.flags.leveler == true, "the Leveler", res.error)
	res = admin({ op = "leveler", on = false })
	check(res.ok and life.flags.leveler == nil, "and not", res.error)

	-- Rank Day and Licence Day
	unpend()
	res = admin({ op = "rankDay", rank = 5 })
	check(res.ok and life.pending == "aw_rankday_A" and HW.state(life).rankDay and HW.state(life).rankDay.rank == 5, "Rank Day again: the orb reads A, the card is up", tostring(res.error) .. " " .. tostring(life.pending))
	check(life.flags.class_mage or life.flags.class_fighter or HW.state(life).class ~= nil, "with a class dealt", HW.state(life).class)
	unpend()
	res = admin({ op = "rankDay", leveler = true })
	check(res.ok and life.pending == "aw_leveler" and life.flags.leveler, "Rank Day: the Leveler", tostring(res.error) .. " " .. tostring(life.pending))
	unpend()
	life.form = "hunter_b"
	res = admin({ op = "licenceDay" })
	check(res.ok and life.pending == "rd_licence" and not life.flags.licensed, "License Day: the letter is up", tostring(res.error) .. " " .. tostring(life.pending))
	unpend()
	life.flags.licensed = true

	-- a Gate card, a world arc, any event
	for _, sit in { "raid", "red", "double", "break", "city" } do
		unpend()
		res = admin({ op = "gateCard", situation = sit, rank = 4, dungeon = "crypt" })
		check(res.ok and type(life.pending) == "string" and string.match(life.pending, "^hw_" .. sit .. "_") ~= nil, "a Gate card: " .. sit, tostring(res.error) .. " " .. tostring(life.pending))
	end
	unpend()
	res = admin({ op = "arc", id = "isle" })
	check(res.ok and life.pending == "ws_isle_dark_h" and life.ws.isle and life.ws.isle.n == 1, "Saltwind Island begins (the Hunter's card)", tostring(res.error) .. " " .. tostring(life.pending))
	unpend()
	res = admin({ op = "arc", id = "crown" })
	check(res.ok and life.pending == "ws_crown_omen_h", "the Old Crowns begin", tostring(res.error) .. " " .. tostring(life.pending))
	res = admin({ op = "event", id = "rd_limit_break", force = true })
	check(res.ok and life.pending == "rd_limit_break", "any event, over the card that was open", tostring(res.error) .. " " .. tostring(life.pending))
	unpend()

	-- gear, money, home, ride
	local before = {}
	for _, id in life.stash or {} do
		before[id] = (before[id] or 0) + 1
	end
	local w0 = life.gear and life.gear.weapon
	res = admin({ op = "weapon", grade = 6, stars = 2, shiny = true, class = "tanker" })
	local got = nil
	if life.gear and life.gear.weapon ~= w0 then
		got = life.gear.weapon
	end
	for _, id in life.stash or {} do
		if (before[id] or 0) > 0 then
			before[id] -= 1
		else
			got = id
		end
	end
	local base, stars, shiny = Weapons.parse(got or "")
	check(res.ok and base and Weapons.classOf(base) == "tanker" and stars == 2 and shiny, "a weapon of the class asked for: a Tanker's, S-rank, two stars, Shiny", got)
	local m0 = life.money
	res = admin({ op = "money", amount = 10000 })
	check(res.ok and life.money == m0 + 10000 and string.find(res.toast or "", "billion", 1, true) ~= nil, "money in billions", res.toast)
	res = admin({ op = "chest", grade = 4 })
	check(res.ok and life.money > m0 + 10000, "a good chest, opened for them", res.error)
	res = admin({ op = "home", id = "home_penthouse" })
	check(res.ok and life.home and life.home.id == "home_penthouse", "a home", res.error)
	res = admin({ op = "ride", id = "gw_ride_heli" })
	local hasRide = false
	for _, id in life.stash or {} do
		if id == "gw_ride_heli" then
			hasRide = true
		end
	end
	for _, id in life.gear or {} do
		if id == "gw_ride_heli" then
			hasRide = true
		end
	end
	check(res.ok and hasRide, "a ride", res.error)
	res = admin({ op = "ride", id = "gw_ride_nothing" })
	check(not res.ok, "not a ride: no")

	-- guilds
	local G = pack.hunterWorld.guilds
	local gid = G.list[1].id
	res = admin({ op = "guild", id = gid })
	check(res.ok and G.guildOf(life) and G.guildOf(life).id == gid, "join a guild", res.error)
	res = admin({ op = "guild", leave = true })
	check(res.ok and G.guildOf(life) == nil, "leave it", res.error)
	unpend()
	res = admin({ op = "guild", found = true })
	check(res.ok and life.pending == "sg_guild_found", "found their own (the Association's form is up)", tostring(res.error) .. " " .. tostring(life.pending))
	unpend()

	-- heal, unlock the wardrobe, back to Unawakened
	life.stats[sim.vital] = 5
	res = admin({ op = "heal" })
	check(res.ok and life.stats[sim.vital] >= sim:maxHealthOf(life), "healed", life.stats[sim.vital])
	res = admin({ op = "unlockAll" })
	local r6 = 0
	for k in data.cosmetics do
		if string.sub(k, 1, 3) == "r6:" or string.sub(k, 1, 6) == "r6set:" then
			r6 += 1
		end
	end
	check(res.ok and r6 > 200, "unlock every look: the R6 wardrobe too", r6)
	res = admin({ op = "rank", rank = 0 })
	check(res.ok and life.form == "human" and not life.flags.licensed, "back to Unawakened", res.error)

	-- the city's actions need the city: they say so
	for _, op in { "gateSpawn", "teleport", "abilityFx", "chestDrop" } do
		res = admin({ op = op, to = "plaza", class = "mage" })
		check(not res.ok and type(res.error) == "string", op .. ": no live city here, and it says so", res.error)
	end
	res = admin({ op = "liveEvent", kind = "worldBoss" })
	check(not res.ok and res.error == "The live city isn't running.", "a city event: the same", res.error)

	-- a life pushed after each change, with what happened
	local last = pushed[#pushed]
	check(last ~= nil and last.life ~= nil, "every change goes to the player's screen")
end

print("4. only an admin")
studio = false
local res = admin({ op = "level", level = 1000 })
check(not res.ok and res.error == "Not allowed.", "not an admin: nothing", res.error)
res = handlers.adminState(target)
check(not res.ok, "and no catalog")

print(string.format("\nadmin_check: %s", if failures == 0 then "all good" else failures .. " FAILED"))
if failures > 0 then
	process.exit(1)
end
