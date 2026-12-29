--[[
	A SMALL FAKE OF THE SERVER'S COMBAT MESSAGES (BitLeveling).

	The combat HUD (client/UI/CombatHud.luau) is drawn from plain data, so it can be shown and
	tested before, and without, the server that will feed it: the screen rig takes its pictures
	from the scenes here, tests/ui_check builds them at a desktop's size and a phone's, and in
	Studio the dock's TEST HUD button plays the script through the same handler the real
	messages go through (client/HunterLive.luau).

		CombatDemo.scene(name) -> { identity, vitals, bar, cooldowns, dungeon, party, nearby, target, hits, moment }
			"city"      walking the city, a Gate near you
			"civilian"  the same street with no licence
			"raid"      inside a C-rank Gate: room 2 of 3, a target locked, the party
			"boss"      the boss room: its bar, its second phase, a move coming back
			"shout" "shout-full" the Measure's last stage: no numbers, and the shout half full or full
			"red"       a Red Gate's boss, low on Health and out of potions
			"duel"      another Hunter, in the open
			"game-struggle"  the boss room's phase change: WEAPONS LOCKED, three of you pushing
			"game-runes"     the same, a RUNE CIRCLE (the order shown, then stepped)
			"game-weakpoint" the same, WEAK POINTS (two of three hit)
			"won" "lost" "fled"   how a dungeon ends
		CombatDemo.show(hud, scene, dangerColor?)   puts a scene on a CombatHud
		CombatDemo.script(me?) -> { { at = seconds, message = <what the server would send> } ... }
			a whole raid, from the way in to GATE CLEARED: dungeon messages and fx
		CombatDemo.play(send, schedule?, me?)   feeds the script to send(message) on a timer

	The shapes are the server's own (server/HunterLive/Dungeon.luau `viewOf`, and the fx in
	server/HunterLive/init.luau): `{ dungeon = { id, state, title, rank, kind, theme, room = {
	index, count, kind, name, left, total }, objective, boss = { name, title, hp, maxHp, phase,
	phases }, potions, summary = { kills, seconds, dealt, taken } } }`, `{ dungeon = false }`, and
	`{ fx = "telegraph" | "telegraphEnd" | "dmg" | "swing" | "windup" | "dodge" | "dodged" |
	"block" | "parry" | "stagger" | "door" | "roomClear" | "bossPhase" | "potion" | "kill", ... }`.
	The party isn't in the server's message: the live client reads it off the other Hunters'
	characters, and a scene carries its own list.
]]

local CombatDemo = {}

local LOOT = {
	{ kind = "item", id = "w_crystal_longsword_1", name = "Crystal Longsword", rank = 3, n = 1 }, { kind = "item", id = "wr_starlit_signet", name = "Starlit Signet", rank = 2, n = 1 },
	{ kind = "core", name = "C-rank core", rank = 3, n = 1 },
}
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
		objective = "Clear the room",
		potions = 2,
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
		s.party = PARTY
		s.target = { name = "Orc Raider", rank = 3, hp = 212, maxHp = 540, locked = true }
		s.hits = 14
	elseif name == "boss" then
		s.vitals = { hp = 236, maxHp = 420, mana = 60, manaMax = 320, potions = 1, dodges = 0, dodgeMax = 2, blocking = true, combo = 4 }
		s.dungeon = dungeon({ state = "boss", room = { index = 3, count = 3, kind = "boss", name = "The boss room", left = 1, total = 1 }, objective = "Bring down Orc Warlord", boss = { name = "Orc Warlord", title = "Chief of the war band", hp = 5120, maxHp = 9600, phase = 2, phases = 3 }, potions = 1 })
		s.party = PARTY
		s.cooldowns = { Q = { left = 1.2, length = 4 }, R = { left = 6.8, length = 8 }, G = { left = 31, length = 60 } }
		s.hits = 27
		s.moment = { title = "PHASE 2", sub = "Orc Warlord", danger = true }
	elseif string.sub(name, 1, 5) == "game-" then
		-- a boss moment at the boss's phase change (server/HunterLive/BossGames.view's shape)
		s.vitals = { hp = 300, maxHp = 420, mana = 148, manaMax = 320, potions = 1, dodges = 2, dodgeMax = 2, blocking = false, combo = 0 }
		s.dungeon = dungeon({ state = "boss", room = { index = 3, count = 3, kind = "boss", name = "The boss room", left = 1, total = 1 }, objective = "Bring down Orc Warlord", boss = { name = "Orc Warlord", title = "Chief of the war band", hp = 3310, maxHp = 9600, phase = 2, phases = 3 }, potions = 1 })
		s.party = PARTY
		s.cooldowns = {}
		local kind = string.sub(name, 6)
		if kind == "runes" then
			s.game = { kind = "runes", family = "undead", title = "RUNE CIRCLE", tip = "Watch the runes on the floor light up, then step on them in the same order!", phase = 2, time = 20.2, left = 13.4, hunters = 3, progress = 2, need = 4 }
		elseif kind == "weakpoint" then
			s.game = { kind = "weakpoint", family = "brute", title = "WEAK POINTS", tip = "Hit the scar on its arm when it glows, from its side!", phase = 3, time = 15.5, left = 6.1, hunters = 1, progress = 2, need = 3, round = 3 }
		else
			s.game = { kind = "struggle", family = "brute", title = "WEAPONS LOCKED", tip = "It has locked blades with you! Attack fast to push it back!", phase = 2, time = 6, left = 3.6, hunters = 3, progress = 31, need = 44 }
		end
	elseif name == "shout" or name == "shout-full" then
		s.vitals = { hp = 236, maxHp = 420, mana = 160, manaMax = 320, potions = 1, dodges = 1, dodgeMax = 2, blocking = false, combo = 4 }
		s.dungeon = dungeon({ state = "boss", rank = 6, room = { index = 2, count = 2, kind = "boss", name = "The Last Room", left = 1, total = 1 }, title = "Nobody's Number", objective = if name == "shout" then "It can't count you" else "One blow. Yours.", boss = { name = "The Measure", title = "It has counted everybody", hp = 190, maxHp = 9000, phase = 4, phases = 4 }, potions = 1 })
		s.party = PARTY
		s.hits = 27
		s.uncounted = { share = if name == "shout" then 0.46 else 1, ready = name ~= "shout", down = false }
	elseif name == "red" then
		s.vitals = { hp = 72, maxHp = 420, mana = 12, manaMax = 320, potions = 0, dodges = 2, dodgeMax = 2, blocking = false, combo = 1, status = "burn,chill" }
		s.dungeon = dungeon({ id = 77, state = "boss", title = "A Red Gate", rank = 4, kind = "red", room = { index = 4, count = 4, kind = "boss", name = "The throne in the snow", left = 1, total = 1 }, objective = "Bring down Wraith Lord", boss = { name = "Wraith Lord", title = "What the reading missed", hp = 1340, maxHp = 14200, phase = 3, phases = 3 }, potions = 0 })
		s.party = { PARTY[1] }
		s.cooldowns = {}
	elseif name == "tank" then
		-- (a Tanker with a ward up: the guard bar)
		s.identity = { rank = 3, class = "tanker", name = "Seo-yun Han", weapon = "Bulwark" }
		s.bar = bar(Abilities, "tanker", 3)
		s.vitals = { hp = 512, maxHp = 760, mana = 130, manaMax = 260, potions = 2, dodges = 2, dodgeMax = 2, blocking = false, combo = 1, guardCut = 45, guardLeft = 5.2, guardTime = 8 }
		s.dungeon = dungeon({ state = "boss", room = { index = 3, count = 3, kind = "boss", name = "The boss room", left = 1, total = 1 }, objective = "Bring down Orc Warlord", boss = { name = "Orc Warlord", title = "Chief of the war band", hp = 7120, maxHp = 9600, phase = 1, phases = 3 }, potions = 2 })
		s.party = { PARTY[2], PARTY[3] }
	elseif name == "heal" then
		-- (a Healer: who needs you most is marked)
		s.identity = { rank = 3, class = "healer", name = "Seo-yun Han", weapon = "Mercy Lantern" }
		s.bar = bar(Abilities, "healer", 3)
		s.vitals = { hp = 300, maxHp = 360, mana = 210, manaMax = 420, potions = 1, dodges = 2, dodgeMax = 2, blocking = false, combo = 0 }
		s.dungeon = dungeon({})
		s.party = { { name = "Han Jae-won", class = "tanker", rank = 4, hp = 290, maxHp = 820 }, { name = "Kwon Ji-ho", class = "assassin", rank = 3, hp = 310, maxHp = 380 }, PARTY[3] }
		s.target = { name = "Orc Raider", rank = 3, hp = 212, maxHp = 540, locked = false }
	elseif name == "duel" then
		s.dungeon = { id = 90, state = "fight", title = "Duel", rank = 3, kind = "duel", objective = "First to fall.", opponent = { name = "Kwon Ji-ho", title = "C-rank Assassin", hp = 268, maxHp = 400, phase = 1, phases = 1 } }
		s.cooldowns = {}
		s.hits = 5
	elseif name == "won" or name == "lost" or name == "fled" then
		s.dungeon = dungeon({ state = name, objective = if name == "won" then "The Gate is cleared. Take what's here, and leave by the way you came in." elseif name == "lost" then "The raid is lost." else "Clear the room", room = { index = 3, count = 3, kind = "boss", name = "The boss room", left = if name == "won" then 0 else 1, total = 1 }, summary = { kills = if name == "won" then 31 else 18, seconds = if name == "won" then 412 else 233, dealt = if name == "won" then 28640 else 12110, taken = if name == "won" then 1930 else 3410 } })
		if name == "won" then
			s.dungeon.clear = {
				grade = "A", parts = { time = 1, hits = 0.7, falls = 1 }, par = 540, seconds = 372, streak = 3, record = true,
				bonus = { grade = 5, streak = 2 }, haul = { money = 42, crystals = 41, items = { "w_crystal_longsword_1", "wr_starlit_signet" }, xpFrom = 5200, xpTo = 6900, list = LOOT },
			}
		end
		s.party = PARTY
		s.vitals.hp = if name == "lost" then 0 else 188
	end
	return s
end

-- (what came into the bag a moment ago: the small lines at the side)
CombatDemo.GOT = { money = 24, crystals = 6, potions = 1, list = { LOOT[1] }, total = { money = 31, crystals = 14, items = 1 } }

-- put a scene on a HUD (the rig's pictures and the tests): everything it carries, then half a
-- second of frames so the sweeps are drawn and the line across the middle is fully there
function CombatDemo.show(hud: any, scene: any, danger: Color3?)
	hud:setVisible(true)
	hud:setIdentity(scene.identity)
	hud:setVitals(scene.vitals)
	hud:setBar(scene.bar)
	for slot, cd in scene.cooldowns or {} do
		hud:setCooldown(slot, cd.left, cd.length)
	end
	hud:setNearby(scene.nearby)
	if scene.dungeon then
		-- (a boss moment's scene is well into the boss room: its welcome was said long ago)
		hud:setDungeon(scene.dungeon, scene.game ~= nil)
	end
	hud:setParty(scene.party)
	hud:setTarget(scene.target)
	if hud.setUncounted then
		hud:setUncounted(scene.uncounted)
	end
	if scene.dungeon and scene.dungeon.state == "fight" and scene.dungeon.kind ~= "duel" and hud.got then
		hud:got(CombatDemo.GOT)
	end
	if scene.game and hud.setGame then
		hud:setGame(scene.game)
	end
	if (scene.hits or 0) > 0 then
		hud:hit(scene.hits)
	end
	if scene.moment then
		hud:moment({ title = scene.moment.title, sub = scene.moment.sub, color = if scene.moment.danger then danger else nil, hold = 2 })
	end
	for _ = 1, 30 do
		hud:step(1 / 60)
	end
	if hud.haul then
		hud.haul:finish() -- (a still picture: the whole haul)
	end
end

-- a whole raid, as the server would tell it (`me`: the UserId the blows are said to be by and on)
function CombatDemo.script(me: number?): { any }
	local out = {}
	local you = me or 0
	local function at(t: number, message: any)
		table.insert(out, { at = t, message = message })
	end
	local base = { id = 41, title = "The Guro Station Gate", rank = 3, kind = "raid", theme = "cave", potions = 2 }
	local function d(over: any): any
		local m = table.clone(base)
		for k, v in over do
			m[k] = v
		end
		return { dungeon = m }
	end
	local function hall(index: number, name: string, left: number, total: number, state: string, objective: string): any
		return d({ state = state, room = { index = index, count = 3, kind = "halls", name = name, left = left, total = total }, objective = objective })
	end
	at(0, hall(1, "The first hall", 0, 0, "enter", "Go in"))
	at(2.6, hall(1, "The first hall", 6, 6, "fight", "Clear the room"))
	-- a chain of four on the first of them, the last one staggering it
	for i = 1, 4 do
		local t = 3.2 + i * 0.4
		at(t, { fx = "dmg", at = { i - 3, 5, -8 }, amount = 60 + i * 13, kind = "monster", crit = if i == 4 then true else nil })
		at(t, { fx = "swing", at = { 0, 3, -4 }, dir = { 0, 0, -1 }, rank = 3, hit = true, player = you, element = "frost", power = 1.4, targets = { { i - 3, 3, -8 } }, combo = i })
	end
	at(4.8, { fx = "stagger", at = { 1, 3, -8 } })
	at(5, { fx = "kill", at = { 1, 3, -8 }, rank = 3, kind = "orc" })
	at(5.1, hall(1, "The first hall", 5, 6, "fight", "Clear the room"))
	-- a heavy blow wound up, then landing on three
	at(5.6, { fx = "windup", player = you, at = { 0, 3, 0 }, time = 0.45, element = "frost" })
	at(6.05, { fx = "swing", at = { 0, 3, -4 }, dir = { 0, 0, -1 }, rank = 3, hit = true, player = you, element = "frost", power = 2.2, targets = { { -2, 3, -7 }, { 0, 3, -9 }, { 3, 3, -7 } }, heavy = true })
	for i = 1, 3 do
		at(6.05, { fx = "dmg", at = { i * 2 - 4, 5, -8 }, amount = 230 + i * 9, kind = "monster" })
	end
	at(6.3, hall(1, "The first hall", 2, 6, "fight", "Clear the room"))
	-- one gets through; the next is dodged, the one after blocked, the last turned
	at(7.2, { fx = "dmg", at = { 0, 6, 0 }, amount = 48, kind = "player", player = you })
	at(8, { fx = "dodge", player = you, at = { 0, 3, 0 }, dir = { 1, 0, 0 } })
	at(8.1, { fx = "dodged", player = you, at = { 6, 3, 0 } })
	at(8.8, { fx = "block", player = you, at = { 6, 3, 0 } })
	at(8.8, { fx = "dmg", at = { 6, 6, 0 }, amount = 14, kind = "player", player = you })
	at(9.6, { fx = "parry", player = you, at = { 6, 3, 0 } })
	at(9.6, { fx = "stagger", at = { 8, 3, -4 } })
	at(10.4, { fx = "roomClear", room = 1, at = { 0, 0, -10 } })
	at(10.4, hall(1, "The first hall", 0, 6, "cleared", "The way is open: go on"))
	at(10.6, { fx = "door", room = 1, at = { 0, 0, -30 } })
	at(13, hall(2, "The second hall", 8, 8, "fight", "Clear the room"))
	at(15, { fx = "roomClear", room = 2, at = { 0, 0, -70 } })
	at(15, hall(2, "The second hall", 0, 8, "cleared", "The way is open: go on"))
	local function boss(hp: number, phase: number, left: number?): any
		return d({ state = "boss", room = { index = 3, count = 3, kind = "boss", name = "The boss room", left = left or 4, total = 4 }, objective = "Bring down Orc Warlord", boss = { name = "Orc Warlord", title = "Chief of the war band", hp = hp, maxHp = 9600, phase = phase, phases = 3 } })
	end
	at(17.5, boss(9600, 1))
	-- its heavy blows are marked on the floor before they land: a line, a cone, a ring, a circle
	at(19, { fx = "telegraph", id = 3, shape = "line", at = { 0, 0, -20 }, dir = { 0, 0, 1 }, length = 60, width = 10, time = 1.1, source = "boss" })
	at(20.1, { fx = "telegraphEnd", id = 3, hit = false })
	at(20.5, boss(8100, 1))
	at(21.5, boss(6300, 2))
	at(21.5, { fx = "bossPhase", phase = 2, name = "Orc Warlord", line = "The Warlord throws down his shield." })
	at(23, { fx = "telegraph", id = 4, shape = "ring", at = { 0, 0, -12 }, radius = 30, inner = 10, time = 1.3, source = "boss" })
	at(24.3, { fx = "telegraphEnd", id = 4, hit = false })
	at(24.6, { fx = "telegraph", id = 5, shape = "cone", at = { 0, 0, -12 }, dir = { 0, 0, 1 }, radius = 26, angle = 70, time = 0.9, source = "boss" })
	at(25.5, { fx = "telegraphEnd", id = 5, hit = true })
	at(25.5, { fx = "dmg", at = { 0, 6, 0 }, amount = 0, kind = "player", player = you, saved = true })
	at(25.5, { fx = "potion", player = you, at = { 0, 3, 0 }, amount = 147, saved = true })
	at(25.6, d({ state = "boss", room = { index = 3, count = 3, kind = "boss", name = "The boss room", left = 2, total = 4 }, objective = "Bring down Orc Warlord", boss = { name = "Orc Warlord", title = "Chief of the war band", hp = 4800, maxHp = 9600, phase = 2, phases = 3 }, potions = 1 }))
	at(26.5, boss(3000, 3, 1))
	at(26.5, { fx = "bossPhase", phase = 3, name = "Orc Warlord", line = "He stops speaking. He only swings." })
	at(27.5, { fx = "telegraph", id = 6, shape = "circle", at = { 2, 0, -4 }, radius = 12, time = 1, source = "boss" })
	at(28.5, { fx = "telegraphEnd", id = 6, hit = false })
	at(29, boss(600, 3, 1))
	at(30, { fx = "kill", at = { 0, 3, -12 }, rank = 3, kind = "orc" })
	at(30.2, { fx = "roomClear", room = 3, at = { 0, 0, -12 } })
	at(30.2, d({ state = "won", room = { index = 3, count = 3, kind = "boss", name = "The boss room", left = 0, total = 4 }, objective = "The Gate is cleared. Take what's here, and leave by the way you came in.", boss = { name = "Orc Warlord", title = "Chief of the war band", hp = 0, maxHp = 9600, phase = 3, phases = 3 }, potions = 1, summary = { kills = 18, seconds = 30, dealt = 14820, taken = 62 } }))
	at(38, { dungeon = false })
	return out
end

-- feed the script to `send`, each message at its moment (schedule: task.delay, or a rig's own)
function CombatDemo.play(send: (any) -> (), schedule: ((number, () -> ()) -> ())?, me: number?)
	local later = schedule or function(t: number, f: () -> ())
		task.delay(t, f)
	end
	for _, step in CombatDemo.script(me) do
		later(step.at, function()
			send(step.message)
		end)
	end
end

return CombatDemo
