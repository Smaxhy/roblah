--[[
	A SMALL FAKE OF THE SERVER'S COMBAT MESSAGES (BitLeveling).

	The combat HUD (client/UI/CombatHud.luau) is drawn from plain data, so it can be shown and
	tested before, and without, the server that will feed it: the screen rig takes its pictures
	from the scenes here, tests/ui_check builds them at a desktop's size and a phone's, and in
	Studio the dock's TEST HUD button plays the script through the same handler the real
	messages go through (client/HunterLive.luau).

		CombatDemo.scene(name) -> { identity, vitals, bar, cooldowns, dungeon, nearby, target, hits, moment }
			"city"      walking the city, a Gate near you
			"civilian"  the same street with no licence
			"raid"      inside a C-rank Gate: room 2 of 3, a target locked, the party
			"boss"      the boss room: its bar, its second phase, a move coming back
			"red"       a Red Gate's boss, low on Health and out of potions
			"duel"      another Hunter, in the open
			"won" "lost" "fled"   how a dungeon ends
		CombatDemo.script() -> { { at = seconds, message = <what the server would send> } ... }
			a whole raid, from the way in to GATE CLEARED: dungeon messages and fx
		CombatDemo.play(send, schedule?)   feeds the script to send(message) on a timer

	The shapes are the server's (server/HunterLive): `{ dungeon = { id, state, title, rank, kind,
	room = { index, count, kind, name, left, total }, objective, boss = { name, title, hp, maxHp,
	phase, phases }, potions, party = { { name, class, rank, hp, maxHp, down } }, summary } }` and
	`{ fx = "telegraph" | "telegraphEnd" | "dmg" | "bossPhase" | "roomClear" | ... }`.
]]

local CombatDemo = {}

local PARTY = {
	{ name = "Han Jae-won", class = "tanker", rank = 4, hp = 610, maxHp = 820 },
	{ name = "Seo Ye-rin", class = "healer", rank = 3, hp = 300, maxHp = 380 },
	{ name = "Bae Tae-oh", class = "mage", rank = 3, hp = 0, maxHp = 340, down = true },
}

local function dungeon(over: any): any
	local d = {
		id = 41,
		state = "fight",
		title = "The Guro Station Gate",
		rank = 3,
		kind = "raid",
		theme = "cave",
		room = { index = 2, count = 3, kind = "halls", name = "The second hall", left = 7, total = 12 },
		objective = "Clear the hall. The boss room's doors open when it's empty.",
		potions = 2,
		party = PARTY,
	}
	for k, v in over do
		d[k] = v
	end
	return d
end

-- (moves a C-rank Fighter really has: Hunter/Abilities resolves the bar when it can)
local function bar(Abilities: any?, class: string, rank: number): any
	local slots = { Q = "power_strike", E = "shoulder_charge", R = "whirlwind", T = "iron_guard", G = "cataclysm" }
	if Abilities and Abilities.resolveBar then
		local ok, got = pcall(Abilities.resolveBar, class, nil, {}, rank)
		if ok and type(got) == "table" and next(got) ~= nil then
			slots = got
		end
	end
	return { class = class, rank = rank, slots = slots }
end

function CombatDemo.scene(name: string, Abilities: any?): any
	local hunter = { rank = 3, class = "fighter", name = "Seo-yun Han", weapon = "Frostbite Saber  ·  frost" }
	local s: any = {
		identity = hunter,
		vitals = { hp = 300, maxHp = 420, mana = 148, manaMax = 320, potions = 2, dodges = 1, dodgeMax = 2, blocking = false, combo = 2 },
		bar = bar(Abilities, "fighter", 3),
		cooldowns = { R = { left = 3.4, length = 8 } },
		hits = 0,
	}
	if name == "city" then
		s.vitals = { hp = 420, maxHp = 420, mana = 320, manaMax = 320, dodges = 2, dodgeMax = 2, blocking = false, combo = 0 }
		s.cooldowns = {}
		s.nearby = { title = "Dungeon Break", kind = "B-RANK  ·  84 m", rank = 4, danger = true, canRespond = true, text = "The market street by Guro Station. Minotaurs are loose between the buildings." }
	elseif name == "civilian" then
		s.identity = { rank = 0, name = "Seo-yun Han" }
		s.vitals = { hp = 88, maxHp = 100 }
		s.bar = { slots = {} }
		s.cooldowns = {}
		s.nearby = { title = "A Gate near you", kind = "C-RANK  ·  120 m", rank = 3, danger = false, canRespond = true, text = "Hongdae's main street. Police are taping it off." }
	elseif name == "raid" then
		s.dungeon = dungeon({})
		s.target = { name = "Orc Raider", rank = 3, hp = 212, maxHp = 540, locked = true }
		s.hits = 14
	elseif name == "boss" then
		s.vitals = { hp = 236, maxHp = 420, mana = 60, manaMax = 320, potions = 1, dodges = 0, dodgeMax = 2, blocking = true, combo = 4 }
		s.dungeon = dungeon({ state = "boss", room = { index = 3, count = 3, kind = "boss", name = "The boss room", left = 1, total = 1 }, objective = "Bring down the Orc Warlord.", boss = { name = "Orc Warlord", title = "Chief of the war band", hp = 5120, maxHp = 9600, phase = 2, phases = 3 }, potions = 1 })
		s.cooldowns = { Q = { left = 1.2, length = 4 }, R = { left = 6.8, length = 8 }, G = { left = 31, length = 60 } }
		s.hits = 27
		s.moment = { title = "PHASE 2", sub = "Orc Warlord", danger = true }
	elseif name == "red" then
		s.vitals = { hp = 72, maxHp = 420, mana = 12, manaMax = 320, potions = 0, dodges = 2, dodgeMax = 2, blocking = false, combo = 1 }
		s.dungeon = dungeon({ id = 77, state = "boss", title = "A Red Gate", rank = 4, kind = "red", room = { index = 4, count = 4, kind = "boss", name = "The throne in the snow", left = 1, total = 1 }, objective = "The way out won't open until it's dead.", boss = { name = "Wraith Lord", title = "What the reading missed", hp = 1340, maxHp = 14200, phase = 3, phases = 3 }, potions = 0, party = { PARTY[1] } })
		s.cooldowns = {}
	elseif name == "duel" then
		s.dungeon = { id = 90, state = "fight", title = "Duel", rank = 3, kind = "duel", objective = "First to fall.", opponent = { name = "Kwon Ji-ho", title = "C-rank Assassin", hp = 268, maxHp = 400, phase = 1, phases = 1 } }
		s.cooldowns = {}
		s.hits = 5
	elseif name == "won" or name == "lost" or name == "fled" then
		s.dungeon = dungeon({ state = name, room = { index = 3, count = 3, kind = "boss", name = "The boss room", left = if name == "won" then 0 else 1, total = 1 }, summary = { kills = if name == "won" then 31 else 18, seconds = if name == "won" then 412 else 233, dealt = if name == "won" then 28640 else 12110, taken = if name == "won" then 1930 else 3410 } })
		s.vitals.hp = if name == "lost" then 0 else 188
	end
	return s
end

-- a whole raid, as the server would tell it
function CombatDemo.script(): { any }
	local out = {}
	local function at(t: number, message: any)
		table.insert(out, { at = t, message = message })
	end
	local base = { id = 41, title = "The Guro Station Gate", rank = 3, kind = "raid", theme = "cave", potions = 3, party = { PARTY[1], PARTY[2] } }
	local function d(over: any): any
		local m = table.clone(base)
		for k, v in over do
			m[k] = v
		end
		return { dungeon = m }
	end
	at(0, d({ state = "enter", room = { index = 1, count = 3, kind = "halls", name = "The first hall", left = 6, total = 6 }, objective = "Clear the hall." }))
	at(2.6, d({ state = "fight", room = { index = 1, count = 3, kind = "halls", name = "The first hall", left = 6, total = 6 }, objective = "Clear the hall." }))
	at(3.2, { fx = "telegraph", id = 1, shape = "cone", at = { 0, 0, -14 }, dir = { 0, 0, 1 }, length = 16, angle = 70, time = 1.1, source = "monster" })
	at(4.3, { fx = "telegraphEnd", id = 1, hit = false })
	for i = 1, 5 do
		at(4 + i * 0.5, { fx = "dmg", at = { i - 3, 3, -8 }, amount = 60 + i * 13, crit = i == 4, kind = "monster", player = 0 })
		at(4.1 + i * 0.5, d({ state = "fight", room = { index = 1, count = 3, kind = "halls", name = "The first hall", left = 6 - i, total = 6 }, objective = "Clear the hall." }))
	end
	at(7, { fx = "telegraph", id = 2, shape = "circle", at = { 2, 0, -4 }, radius = 7, time = 0.9, source = "monster" })
	at(7.9, { fx = "telegraphEnd", id = 2, hit = true })
	at(7.9, { fx = "dmg", at = { 0, 3, 0 }, amount = 48, kind = "player", player = 0 })
	at(8.6, { fx = "roomClear", room = 1 })
	at(8.6, d({ state = "cleared", room = { index = 1, count = 3, kind = "halls", name = "The first hall", left = 0, total = 6 }, objective = "Go on through the door." }))
	at(11, d({ state = "fight", room = { index = 2, count = 3, kind = "halls", name = "The second hall", left = 8, total = 8 }, objective = "Clear the hall." }))
	at(13, d({ state = "cleared", room = { index = 2, count = 3, kind = "halls", name = "The second hall", left = 0, total = 8 }, objective = "The boss room's doors are ahead." }))
	local function boss(hp: number, phase: number): any
		return d({ state = "boss", room = { index = 3, count = 3, kind = "boss", name = "The boss room", left = 1, total = 1 }, objective = "Bring down the Orc Warlord.", boss = { name = "Orc Warlord", title = "Chief of the war band", hp = hp, maxHp = 9600, phase = phase, phases = 3 }, potions = 2 })
	end
	at(15.5, boss(9600, 1))
	at(17, { fx = "telegraph", id = 3, shape = "line", at = { 0, 0, -20 }, dir = { 0, 0, 1 }, length = 30, width = 6, time = 1.4, source = "boss" })
	at(18.4, { fx = "telegraphEnd", id = 3, hit = false })
	at(18.5, boss(8100, 1))
	at(19.5, boss(6300, 2))
	at(19.5, { fx = "bossPhase", phase = 2, name = "Orc Warlord" })
	at(21, { fx = "telegraph", id = 4, shape = "ring", at = { 0, 0, -12 }, radius = 18, width = 7, time = 1.6, source = "boss" })
	at(22.6, { fx = "telegraphEnd", id = 4, hit = false })
	at(23, boss(3000, 3))
	at(23, { fx = "bossPhase", phase = 3, name = "Orc Warlord" })
	at(25, boss(600, 3))
	at(26.5, d({ state = "won", room = { index = 3, count = 3, kind = "boss", name = "The boss room", left = 0, total = 1 }, objective = "The Gate will close within the hour.", boss = { name = "Orc Warlord", title = "Chief of the war band", hp = 0, maxHp = 9600, phase = 3, phases = 3 }, summary = { kills = 15, seconds = 27, dealt = 14820, taken = 480 } }))
	at(34, { dungeon = false })
	return out
end

-- feed the script to `send`, each message at its moment (schedule: task.delay, or a rig's own)
function CombatDemo.play(send: (any) -> (), schedule: ((number, () -> ()) -> ())?)
	local later = schedule or function(t: number, f: () -> ())
		task.delay(t, f)
	end
	for _, step in CombatDemo.script() do
		later(step.at, function()
			send(step.message)
		end)
	end
end

return CombatDemo
