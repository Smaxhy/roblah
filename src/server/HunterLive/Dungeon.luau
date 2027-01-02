--[[
	DUNGEONS YOU WALK INTO (BitLeveling, server). A raid is not a menu: when a Hunter goes in
	(a raid card's GO IN, an emergency call answered, a Red Gate), their own character is put
	into a real dungeon built out of parts, and they fight through it themselves, in real time,
	with the weapon and the moves the live city already gives them (server/HunterLive/init.luau).

	A dungeon is a chain of ROOMS, one for each stage of the raid (Engine/Battle's stages: the
	Gate's halls, then the boss room; a Dungeon Break is one stage, in a street):
	  - a room wakes when someone walks into it: its monsters come out (Npcs.spawnMonster, a
	    pack of the Gate's own kind, more of them for more players), and the way back is the
	    only way out until they are dead;
	  - when the last one falls the room is CLEARED: the door to the next room opens and the
	    party catches its breath;
	  - the last room holds the BOSS (the stage's boss as a monster kind, far tougher than its
	    pack, with a pack of its own and blows that are marked on the floor before they land);
	    at each of its phase changes everyone in the room plays one short BOSS MOMENT together
	    (server/HunterLive/BossGames: WEAPONS LOCKED, WEAK POINTS, a RUNE CIRCLE, POWER
	    CRYSTALS, by its family): won, it staggers and is open; lost, it hurts or grows stronger;
	    never a lock, the timer always ends it;
	  - when the boss falls the Gate is cleared: what the raid gives lands on the life at once
	    (Engine/Battle.finish with "won": the card's own win), and the way out opens.
	Going down inside is real: a potion left in the pack is drunk for you at the last moment
	(two a dungeon); after that a Hunter who falls is out of the fight, and if nobody is left
	standing the raid is lost (Battle.finish "lost": for a life with nobody to carry it out,
	that is its end, with the boss's own cause). Leaving by the way you came in is pulling out
	("fled").

	The life's fight is still Engine/Battle's record (life.battle): it keeps the sim from doing
	anything else meanwhile, holds who is in it and the party's allies, and pays out at the end.
	It is marked `physical`, and is never played as turns.

	GEOMETRY comes from DungeonBuilder (a helper's module: themes built from real blocks) when
	it is there; until then, and if it fails, a plain grey-box chain of rooms stands in.

		local D = Dungeon.install(L)        -- L: the live city's own tools (see init.luau)
		D.enter(player, session) -> boolean -- the life has a battle: put the player in its dungeon
		D.of(player) -> instance?           -- the dungeon a player is in
		D.step(now)                         -- every quarter second
		D.onDown(player) -> boolean         -- their character fell: true when a dungeon took care of it
		D.leave(player)                     -- pull out
		D.potion(player) -> boolean
		D.lethal(player, damage) -> boolean -- a blow that would kill: true when a potion saved them
		D.left(player)                      -- the player left the server
		D.gameTap(player, now) -> boolean   -- a boss moment's tap (an attack while blades are locked)
		D.gameHit(player, pos, heavy, now) -> boolean -- a blow on a lit weak point or a crystal

	To clients (Remotes.HunterLive): { dungeon = view } on every change, { dungeon = false } when
	a player is back outside, and fx "door", "roomClear", "bossPhase", "telegraph", "telegraphEnd",
	"bossGame" ({ game = BossGames.view | false, result? = { kind, won, line } }), "gameHit".
]]

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dungeon = {}
local Tower = require(script.Parent:WaitForChild("Tower"))

local POTIONS = 2
local EXIT_AFTER = 45 -- seconds a cleared dungeon stays open for looting
local RANK_LETTER = { "E", "D", "C", "B", "A", "S" }

-- ── how hard, by the Gate's rank (tests/dungeon_scale_check prints what it comes to) ─────────
-- A walked raid's monsters have their kind's own numbers times CURVE_HP and CURVE_DMG: an S-rank
-- Gate's take 3.2 times as much putting down and hit a third harder; an E-rank Gate's are as
-- they are. A hall's first wave is PACK[rank] (two more for every extra player); when half of a
-- wave is down the next pours in (WAVES, as shares of the first: a third wave at A and S).
-- Story and practice Gates keep the counts and numbers their chapters were written for
-- (PACK_STORY, the curve left at 1).
local PACK = { 6, 7, 8, 10, 11, 13 }
local PACK_STORY = { 6, 7, 8, 9, 10, 11 }
local WAVES = { { 1, 0.5 }, { 1, 0.5 }, { 1, 0.5 }, { 1, 0.55 }, { 1, 0.55, 0.4 }, { 1, 0.6, 0.45 } }
-- (the numbers are Hunter/Scaling's, with the rest of the damage model: docs/BALANCE.md)
local Scaling = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Scaling")) :: any
local CURVE_HP = Scaling.RAID_HP
local CURVE_DMG = Scaling.RAID_DMG
-- elites: the most a hall holds (one more in a Red Gate or a Double Dungeon), the chance of each,
-- and the affixes a rank's elites can have (an S-rank elite has two)
local ELITES = { 0, 1, 1, 2, 2, 3 }
local ELITE_CHANCE = { 0, 0.55, 0.8, 0.75, 0.85, 0.9 }
-- what a Gate asks of you besides its boss (server/HunterLive/DungeonGoals)
local Lineups = require(script.Parent:WaitForChild("Lineups"))
local Shift = require(script.Parent:WaitForChild("DungeonShift")) :: any
local Friends = require(script.Parent:WaitForChild("DungeonFriends")) :: any
local Secrets = require(script.Parent:WaitForChild("DungeonSecrets")) :: any
local KillRun = require(script.Parent:WaitForChild("KillRun")) :: any
local DungeonGoals: any = nil
pcall(function()
	DungeonGoals = require(script.Parent.DungeonGoals)
end)

local AFFIXES = {
	{ "armored", "swift" },
	{ "armored", "swift", "vampiric", "volatile" },
	{ "armored", "swift", "vampiric", "volatile", "regenerating" },
	{ "armored", "swift", "vampiric", "volatile", "regenerating", "shielded", "berserk" },
	{ "armored", "swift", "vampiric", "volatile", "regenerating", "shielded", "berserk", "summoner" },
	{ "armored", "swift", "vampiric", "volatile", "regenerating", "shielded", "berserk", "summoner" },
}
-- the share of a pack that shoots or casts (when the place has kin who do)
local SUPPORT = { 0, 0.15, 0.22, 0.28, 0.32, 0.36 }
local SUPPORT_BEH = { ranged = true, caster = true, healer = true, summoner = true }
-- how a rank's monsters fight (server/HunterLive/MonsterAI reads m.tactics): aggro, how far
-- round a Hunter a pack spreads (flank), how much quicker they strike when they have company
-- (pressure), whether the badly hurt fall back to the pack (regroup) and casters keep running
-- (kite)
local TACTICS = {
	{ aggro = 1, flank = 0, pressure = 0 },
	{ aggro = 1, flank = 0.2, pressure = 0 },
	{ aggro = 1.1, flank = 0.4, pressure = 0.1 },
	{ aggro = 1.15, flank = 0.7, pressure = 0.18, regroup = true },
	{ aggro = 1.25, flank = 1, pressure = 0.25, regroup = true, kite = true },
	{ aggro = 1.35, flank = 1, pressure = 0.32, regroup = true, kite = true },
}
-- the party catches its breath between rooms (of each Hunter's Health)
local BREATH = { 0.18, 0.2, 0.22, 0.25, 0.28, 0.3 }
-- a boss: its kind's Health (after the curve) and blow, times these (and more Health for every
-- extra player); a walked raid's boss has at least BOSS_PHASES[rank] phases
-- (the user: "bosses much harder: more phases, telegraphed big attacks, enrage, adds")
local BOSS_HP = Scaling.BOSS.hp -- (by the Gate's rank)
local BOSS_DMG = Scaling.BOSS.dmg
local BOSS_SCALE = 1.9
local BOSS_PHASES = { 3, 3, 4, 4, 5, 6 }
-- ENRAGE: a boss fight that has gone on this long (seconds, by rank), or a boss nearly down,
-- and it stops holding back: harder blows, faster, its moves come quicker and land sooner
local ENRAGE_AFTER = Scaling.BOSS.enrage
local ENRAGE = { dmg = 1.45, speed = 1.2, gap = 0.6, wait = 0.8, at = 0.12 }
-- ADDS at every new phase (and a telegraphed signature blow: a big one, marked on the floor)
local PHASE_ADDS = { 2, 2, 3, 3, 4, 5 }
-- ENCHANTED BOSSES: a walked raid's end boss is sometimes ENCHANTED (by rank): it glows, has
-- more Health and harder blows, and its hoard is rarer (a weapon a rank up, three stars or more)
local ENCHANTED = { chance = { 0.05, 0.06, 0.08, 0.1, 0.12, 0.15 }, hp = 1.45, dmg = 1.25, reward = { name = "The Enchanted Hoard", pay = 3, minStars = 3, shinyBoost = 8, rankUp = 1 } }
-- RAID BOSSES (A and S): sometimes too strong to face alone. Far more Health, and a lone Hunter's
-- blows bite much less (two Hunters more, three or more in full; the raid's NPC party counts half)
local RAID_BOSS = { chance = { 0, 0, 0, 0.08, 0.16, 0.24 }, hp = 2.2, take = { 0.4, 0.7, 1 } }
-- THE DOUBLE DUNGEON is much harder: its monsters take more and hit harder, its end boss has a
-- phase more and more Health, and a WARDEN (a mid-boss) stands on each of its floors
local DOUBLE_HARD = { hp = 1.35, dmg = 1.2, bossHp = 1.3 }
-- A RED GATE (Games/BitLeveling/HunterWork.RED): sealed until its boss falls, its monsters take
-- more and hit harder, the breath between rooms is shorter, and THE RED HOARD waits by the boss
local RED = { hp = 1.25, dmg = 1.15, breath = 0.5, crystals = 2, reward = { name = "The Red Hoard", pay = 3.5, minStars = 3, shinyBoost = 6, rankUp = 1 }, rules = { "No way out until the boss falls.", "Less rest between rooms.", "Everything inside is stronger.", "The Red Hoard waits at the end: a rare weapon and more crystals." } }
pcall(function()
	local W = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("HunterWork"))
	if type(W.RED) == "table" then
		for k, v in W.RED do
			RED[k] = v
		end
	end
end)
Dungeon.RED = RED
-- a mid-boss (B and up): a named elite of the place (Bosses.luau mid_<theme>), half a boss
local MID_HP = Scaling.BOSS.mid
local MID_DMG = Scaling.BOSS.midDmg
local MID_SCALE = 1.55
-- how long the camera has a boss (and a mid-boss) to itself when its room wakes: its pack and it
-- are inert and can't be hurt until it's over (the client's cutscene can be skipped; this can't)
-- (a boss waits while it comes in: how each does and for how long is one table the client films from
-- too. Met before by everyone here, 1.5 seconds. A party ends it early when most of them ask to)
local Entrances = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("BossEntrances")) :: any
-- ── HIGH-DANGER: a life in the High-Danger world (Engine/HunterWorld.modeOf: "crisis") walks the
-- same Gate, worse. Its monsters (the boss and the mid-boss too) take DANGER.hp times as much
-- putting down and hit DANGER.dmg harder, on top of the curve; a hall holds DANGER.elites more
-- elite, each likelier (eliteChance more), and from C up an elite has two affixes (Normal: only
-- at S); the pack holds DANGER.potions potion (Normal: two; a chest tops it up to potionCap);
-- the breath between rooms is DANGER.breath of Normal's and a quiet room gives back DANGER.rest
-- of a Hunter's Health (Normal: 0.4). DungeonBuilder.plan adds a room with something in it and
-- skips the quiet room before the boss below S. Story and practice Gates keep their own numbers.
-- A Normal life's Gate is exactly as it was.
local DANGER = {
	hp = { 1.25, 1.25, 1.3, 1.35, 1.4, 1.45 },
	dmg = { 1.15, 1.15, 1.18, 1.2, 1.22, 1.25 },
	elites = 1,
	eliteChance = 0.15,
	secondAffixFrom = 3,
	potions = 1,
	potionCap = 2,
	breath = 0.6,
	rest = 0.25,
}
Dungeon.DANGER = DANGER
Dungeon.TUNING = {
	NEWS_EVERY = 22, -- (seconds in a boss fight with no phase and no moment, and a weak point shows: BossGames.quick)
	PACK = PACK, PACK_STORY = PACK_STORY, WAVES = WAVES, CURVE_HP = CURVE_HP, CURVE_DMG = CURVE_DMG, ELITES = ELITES,
	ELITE_CHANCE = ELITE_CHANCE, AFFIXES = AFFIXES, SUPPORT = SUPPORT, TACTICS = TACTICS, Goals = DungeonGoals, BREATH = BREATH,
	BOSS_HP = BOSS_HP, BOSS_DMG = BOSS_DMG, BOSS_PHASES = BOSS_PHASES, MID_HP = MID_HP, MID_DMG = MID_DMG, POTIONS = POTIONS,
	ENRAGE_AFTER = ENRAGE_AFTER, ENRAGE = ENRAGE, PHASE_ADDS = PHASE_ADDS, ENCHANTED = ENCHANTED, RAID_BOSS = RAID_BOSS, DOUBLE_HARD = DOUBLE_HARD,
	DANGER = DANGER,
	-- (the owner's pacing: a countdown on the way in, and a breath before each next room wakes. Both
	-- short: standing in an empty hall is dead time (tests/play_pace_check))
	ENTRY_WAIT = 3, APPROACH_WAIT = 0.2,
	-- (a hall cleared: everyone runs this much faster for this long, so the walk to the next is short; it ends as anything wakes)
	-- (and at a boss, once its entrance is over: CHARGE seconds of it)
	RUSH = 1.6, RUSH_FOR = 7, CHARGE = 2,
	-- (THE UNSTUCK SAFETY: a room whose monsters lose no Health for this long, with a Hunter in
	-- it, has them moved out into the open beside the Hunter; the third time in a row the pack
	-- is cleared so the way on opens. A boss is only ever moved and unshielded, never cleared.)
	UNSTUCK_AFTER = 25, UNSTUCK_CLEAR = 3,
	-- (a class trial's room: this many monsters at most, by the trial's tier)
	TRIAL_PACK = { 6, 7, 8 },
}
-- ── THIS GATE'S TWIST: a walked raid draws one by its seed (from C up, now and then a second),
-- so the same place plays differently from one run to the next. Each is said on the way in and
-- stays on the HUD under the objective. hp/dmg: the monsters' (bosses too); pack: more in every
-- wave; drops: a crystal likelier; chests: a chest likelier in every hall (of 100); elites: more.
local TWISTS = {
	{ id = "swarm", name = "Swarming", line = "More monsters in every wave, but each one is weaker.", hp = 0.8, pack = 2 },
	{ id = "veins", name = "Rich veins", line = "Monsters drop mana crystals far more often.", drops = 1.8 },
	{ id = "tough", name = "Hardened", line = "Monsters are tougher, and there are more chests.", hp = 1.25, chests = 15 },
	{ id = "fierce", name = "Fierce", line = "Monsters hit harder, but go down faster.", dmg = 1.25, hp = 0.85 },
	{ id = "hoard", name = "Hoard", line = "There are many more chests in here.", chests = 25 },
	{ id = "champions", name = "Champions", line = "More elites, and every crystal is likelier.", elites = 1, drops = 1.3 },
}
Dungeon.TWISTS = TWISTS
Dungeon.Early = require(script.Parent:WaitForChild("DungeonEarly")) :: any -- (a young Hunter's Gates: moods and the dare)
local function twistsFor(seed: number, rank: number): { any }
	if rank <= Dungeon.Early.TUNE.upTo then
		return { Dungeon.Early.mood(seed) } -- (E and D: one you can see)
	end
	local n = #TWISTS
	local a = (math.floor(seed) * 7 + 3) % n + 1
	local out = { TWISTS[a] }
	if rank >= 3 and (math.floor(seed / 7)) % 3 == 0 then
		local b = (a + 1 + math.floor(seed / 3) % (n - 1)) % n + 1
		if b ~= a then
			table.insert(out, TWISTS[b])
		end
	end
	return out
end
Dungeon.twistsFor = twistsFor
Dungeon.Turns = require(script.Parent:WaitForChild("DungeonTurns")) :: any
Dungeon.Ways = require(script.Parent:WaitForChild("DungeonWays")) :: any -- (what the next Gate was picked for)
Dungeon.Fall = require(script.Parent:WaitForChild("DungeonFall")) :: any
Dungeon.Ready = require(script.Parent:WaitForChild("GateReady")) :: any
Dungeon.Beneath = require(script.Parent:WaitForChild("Beneath")) :: any -- (the secret Gate under the others: THE SYSTEM)
Dungeon.First = require(script.Parent:WaitForChild("DungeonFirst")) :: any
-- (the one thing a layout is remembered by: a flood, a lift, a star through the roof)
Dungeon.Show = require(script.Parent:WaitForChild("DungeonShow")) :: any
Dungeon.Coins = require(script.Parent:WaitForChild("DungeonCoins")) :: any
Dungeon.Last = require(script.Parent:WaitForChild("DungeonLast")) :: any
Dungeon.Ride = require(script.Parent:WaitForChild("DungeonRide")) :: any
local function twist(inst: any, key: string, base: number): number
	local v = base
	for _, t in inst.twists or {} do
		local k = t[key]
		if k then
			v = if key == "pack" or key == "chests" or key == "elites" then v + k else v * k
		end
	end
	return v
end
Dungeon.twist = twist
-- (what a dungeon's own numbers come to: High-Danger on top of the curve, and the Gate's twist)
local function dangerHp(inst: any): number
	return twist(inst, "hp", if inst.danger then DANGER.hp[math.clamp(inst.rank, 1, 6)] else 1) * ((inst.foe and inst.foe.hp) or 1)
end
local function dangerDmg(inst: any): number
	return twist(inst, "dmg", if inst.danger then DANGER.dmg[math.clamp(inst.rank, 1, 6)] else 1) * ((inst.foe and inst.foe.dmg) or 1)
end
local function potionsOf(inst: any): number
	return if inst and inst.danger then DANGER.potions else POTIONS
end
local function breathOf(inst: any): number
	if inst.storyDef and inst.storyDef.oath and inst.storyDef.oath.id == "still" then
		return 0 -- (a Crown Gate's oath: Games/BitLeveling/CrownGates)
	end
	return (if inst.raid then BREATH[inst.rank] else 0.18) * (if inst.danger then DANGER.breath else 1) * (if inst.kind == "red" then RED.breath else 1)
end
Dungeon.potionsOf, Dungeon.breathOf = potionsOf, breathOf

-- ── a plain stand-in for the builder: a chain of square rooms out of big grey parts ─────────
local function greybox(spec: any): any
	local model = Instance.new("Model")
	model.Name = "Dungeon"
	local function part(name: string, size: Vector3, cf: CFrame, color: Color3, props: any?): BasePart
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = Enum.Material.Slate
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		for k, v in props or {} do
			(p :: any)[k] = v
		end
		p.Parent = model
		return p
	end
	local rooms = {}
	local z = 0
	local floorColor = Color3.fromRGB(58, 60, 70)
	local wallColor = Color3.fromRGB(40, 42, 52)
	local glow = if spec.red then Color3.fromRGB(255, 70, 70) else Color3.fromRGB(90, 160, 255)
	for i, st in spec.stages do
		local w = if st.kind == "boss" then 140 else if st.kind == "break" then 84 else 96
		local d = if st.kind == "boss" then 140 else if st.kind == "break" then 160 else 112
		local center = spec.origin + Vector3.new(0, 0, -(z + d / 2))
		part("Floor" .. i, Vector3.new(w, 4, d), CFrame.new(center - Vector3.new(0, 2, 0)), floorColor)
		part("Roof" .. i, Vector3.new(w + 8, 2, d + 8), CFrame.new(center + Vector3.new(0, 44, 0)), Color3.fromRGB(14, 14, 20), { CastShadow = false })
		part("WallL" .. i, Vector3.new(4, 44, d), CFrame.new(center + Vector3.new(-w / 2 - 2, 20, 0)), wallColor)
		part("WallR" .. i, Vector3.new(4, 44, d), CFrame.new(center + Vector3.new(w / 2 + 2, 20, 0)), wallColor)
		-- the near wall (behind the entry, or with the doorway from the room before)
		local gap = 20
		for _, side in { -1, 1 } do
			local span = (w - gap) / 2
			part("WallN" .. i, Vector3.new(span, 44, 4), CFrame.new(center + Vector3.new(side * (gap / 2 + span / 2), 20, d / 2 + 2)), wallColor)
			part("WallF" .. i, Vector3.new(span, 44, 4), CFrame.new(center + Vector3.new(side * (gap / 2 + span / 2), 20, -d / 2 - 2)), wallColor)
		end
		part("LintelN" .. i, Vector3.new(gap, 28, 4), CFrame.new(center + Vector3.new(0, 30, d / 2 + 2)), wallColor)
		part("LintelF" .. i, Vector3.new(gap, 28, 4), CFrame.new(center + Vector3.new(0, 30, -d / 2 - 2)), wallColor)
		if i == 1 then
			-- (nothing behind the first room but the way out)
			part("Back", Vector3.new(gap, 16, 2), CFrame.new(center + Vector3.new(0, 8, d / 2 + 6)), wallColor)
		end
		-- the sealed way on: a wall of light (the last room has a plain wall instead)
		local door = nil
		if i < #spec.stages then
			door = part("Door" .. i, Vector3.new(gap, 16, 1.5), CFrame.new(center + Vector3.new(0, 8, -d / 2 - 2)), glow, { Material = Enum.Material.ForceField, Transparency = 0.25 })
		else
			part("End", Vector3.new(gap, 16, 4), CFrame.new(center + Vector3.new(0, 8, -d / 2 - 2)), wallColor)
		end
		-- lights down both sides
		for k = 1, 4 do
			for _, side in { -1, 1 } do
				local lamp = part("Lamp", Vector3.new(1.5, 6, 1.5), CFrame.new(center + Vector3.new(side * (w / 2 - 1), 12, -d / 2 + (k - 0.5) * d / 4)), glow, { Material = Enum.Material.Neon, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
				local light = Instance.new("PointLight")
				light.Color = glow
				light.Range = 46
				light.Brightness = 1.6
				light.Parent = lamp
			end
		end
		local spawns = {}
		for a = 1, 12 do
			local ang = a / 12 * math.pi * 2
			local r = math.min(w, d) * (if a % 2 == 0 then 0.22 else 0.34)
			table.insert(spawns, center + Vector3.new(math.cos(ang) * r, 0, math.sin(ang) * r - d * 0.12))
		end
		table.insert(rooms, {
			index = i,
			kind = st.kind,
			center = center,
			size = Vector2.new(w, d),
			floorY = center.Y,
			spawns = spawns,
			bossSpot = if st.kind == "boss" then center + Vector3.new(0, 0, -d * 0.28) else nil,
			door = door,
			name = if st.kind == "boss" then "The Boss Room" elseif st.kind == "break" then "The Street" else ("The Halls" .. (if i > 1 then " (" .. i .. ")" else "")),
		})
		z += d + 4
	end
	local first = rooms[1]
	local entryPos = first.center + Vector3.new(0, 4, first.size.Y / 2 - 10)
	model.Parent = spec.parent
	return {
		model = model,
		entry = CFrame.lookAt(entryPos, first.center + Vector3.new(0, 4, 0)),
		exit = first.center + Vector3.new(0, 0, first.size.Y / 2 - 3),
		rooms = rooms,
		parts = #model:GetChildren(),
	}
end
Dungeon.greybox = greybox

function Dungeon.install(L: any)
	-- (a Hunter Level's own potions, Hunter/Milestones: Field Pack, Raid Pack)
	local function packOfPotions(player: any): number
		return if L.perk then (if L.perk(player, "potion") then 1 else 0) + (if L.perk(player, "potion2") then 1 else 0) else 0
	end
	local S, sim, HW, Npcs = L.S, L.sim, L.HW, L.Npcs
	local Engine = S.Engine
	-- money in words (Engine/Money): "12 million won", "1.25 billion won"
	local function cash(n: any): string
		local M = S and S.Engine and S.Engine.Money
		if M then
			return M.say(tonumber(n) or 0)
		end
		return tostring(n) .. " million won"
	end
	local Battle = Engine.Battle
	local Monsters = Npcs.Monsters
	local D = {}
	local instances: { [number]: any } = {}
	local byPlayer: { [Player]: any } = {}
	local serial = 0
	local teleId = 0
	-- GOING IN TOGETHER (the group's own parts: further down, "GOING IN TOGETHER"). What a view, the
	-- allies and the step ask of it is looked up here, once it's there.
	local G: any = {}
	-- (down, with the others fighting on: this long for a hand up, or the life ends)
	local BLEED_OUT = 40
	local Downed: any = require(script.Parent:WaitForChild("Downed"))
	local Limp: any = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Limp"))
	-- (being carried: Engine/Carry's rules)
	local Carry = Engine.Carry or require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Engine"):WaitForChild("Carry"))

	local folder = Instance.new("Folder")
	folder.Name = "Dungeons"
	folder.Parent = Workspace

	-- the builder, when the place has one (a ModuleScript beside this one)
	local Builder: any = nil
	do
		local mod = script.Parent:FindFirstChild("DungeonBuilder")
		if mod then
			local ok, m = pcall(require, mod)
			if ok and type(m) == "table" and type(m.build) == "function" then
				Builder = m
			else
				warn("[Dungeon] DungeonBuilder didn't load: " .. tostring(m))
			end
		end
	end
	-- THE PARTY (Engine/Party: the raid's allies, b.allies): the friends a Hunter raids with come
	-- in with them as Hunters of their own (an NPC each, dressed by a look seeded from who they
	-- are), fight the room's monsters beside them, follow them from room to room, and can be
	-- brought down. What they took goes back to the raid (a.hp, a.down) for Party.afterBattle.
	local Looks: any = nil
	pcall(function()
		Looks = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Looks"))
	end)
	local ALLY_HP = { 160, 260, 420, 700, 1100, 2000 }
	local MAX_ALLIES = 4
	local function lookFor(a: any): any
		-- a party member looks as they do on every screen (Party.lookOf: Hunter/Looks.forPerson)
		if Looks and Looks.forPerson and type(a.look) == "table" and a.look.person then
			local ok, l = pcall(Looks.forPerson, a.look.person, a.look.preset, a.look)
			if ok and l then
				return l
			end
		end
		if not Looks or not Looks.random then
			return nil
		end
		local seed = 7
		for i = 1, #tostring(a.key or a.name or "") do
			seed = (seed * 31 + string.byte(tostring(a.key or a.name), i)) % 2147483647
		end
		local r = Random.new(seed)
		return Looks.random(function(lo, hi)
			return r:NextInteger(lo, hi)
		end)
	end
	-- WHO COMES IN WITH YOU (the owner: "that not a random npc comes with u unless its ur guild"):
	-- your own party (Engine/Party), and the one or two of your own guild you asked along on the
	-- Gate's card (life.gd.bring: Games/BitLeveling/GuildPeople.allies; nobody until you say so).
	-- Nobody is sent along: alone is alone, and a guild that holds a Gate waits outside it.
	-- They fight with their real moves (server/HunterLive/Allies), in whatever room the raid's own
	-- party leaves. Not in a story's or a practice Gate.
	local GPeople: any = nil
	pcall(function()
		GPeople = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("GuildPeople"))
	end)
	function D.bringRecruits(inst: any, b: any): number
		local life = inst.hostLife
		if not (GPeople and inst.raid and life and not inst.story and not inst.practice and not inst.recruitsIn) then
			return 0
		end
		inst.recruitsIn = true
		local HW = S.Engine and S.Engine.HunterWorld
		local okR, rank = pcall(function()
			return HW.playerRank(S.sim, life)
		end)
		local have = if type(b.allies) == "table" then #b.allies else 0
		local list = GPeople.allies(life, if okR and rank then rank else 1, ALLY_HP, MAX_ALLIES - have)
		if #list == 0 then
			return 0
		end
		b.allies = if type(b.allies) == "table" then b.allies else {}
		for _, a in list do
			table.insert(b.allies, a)
		end
		inst.recruitLead = list[1].name
		return #list
	end
	-- (and whoever the way on said is waiting in there: Hunter/WaysOn "owed")
	local OWED_CLASS = { "fighter", "mage", "tanker", "ranger" }
	function D.bringOwed(inst: any, b: any)
		local who = inst.way and inst.way.id == "owed" and inst.way.who
		local have = if type(b.allies) == "table" then b.allies else {}
		if not who or #have >= MAX_ALLIES then
			return
		end
		b.allies = have
		table.insert(have, {
			key = "ally:way", name = who.name, class = who.class or OWED_CLASS[(inst.id % #OWED_CLASS) + 1], rank = inst.rank, power = 0, rel = who.rel,
			hp = 100, maxHp = 100, down = false, dealt = 0, healed = 0, blocked = 0, recruit = true, look = who.look,
		})
	end
	-- (one of them: a body of its own, or the one who already stands there. side: how far off beside you)
	local function standAlly(inst: any, a: any, at: Vector3, face: Vector3, side: number, row: number, body: any?): any?
		local ok, r = true, body
		if not r then
			ok, r = pcall(Npcs.responder, "hunter", at, face, lookFor(a))
		end
		if not ok or not r then
			return nil
		end
		local rank = math.clamp(tonumber(a.rank) or 1, 1, 6)
		r.kind = "hunter"
		r.fighter = true
		r.dungeon = inst.id
		r.ally = a
		r.rank = rank
		-- (server/HunterLive/Allies: its class's body, blows and part in the fight; the
		-- party's host is credited with what it puts down)
		local cls = Npcs.dressAlly and Npcs.dressAlly(r, rank, a.class)
		r.hostLife = inst.hostLife
		-- (somebody close fights better at your side: Games/BitLeveling/Bonds)
		local close = if sim.pack.bonds and a.rel then (sim.pack.bonds.beside(inst.hostLife, a.rel)) else 0
		r.blade = (r.blade or 1) * (1 + close)
		local maxHp = math.floor(ALLY_HP[rank] * ((cls and cls.hp) or 1) * (1 + close))
		r.hum.MaxHealth = maxHp
		r.hum.Health = maxHp * math.clamp((tonumber(a.hp) or 1) / math.max(1, tonumber(a.maxHp) or 1), 0.1, 1)
		-- (what the HUD is told: kept here, so a body that is gone can still be described)
		r.hpNow, r.maxNow = r.hum.Health, r.hum.MaxHealth
		r.model.Name = tostring(a.name or "Hunter")
		r.model:SetAttribute("Ally", tostring(a.name or "Hunter"))
		r.model:SetAttribute("Rank", rank)
		r.model:SetAttribute("Class", a.class)
		r.slot = math.sign(side) * 3.6
		r.row = row
		table.insert(inst.allies, r)
		return r
	end
	-- somebody you found in there comes along (DungeonMine: whom a Healer got back on their feet)
	function D.joinAlly(inst: any, a: any, r: any): boolean
		inst.allies = inst.allies or {}
		if inst.done or #inst.allies >= MAX_ALLIES or not (r and r.model and r.model.Parent and r.model.PrimaryPart) then
			return false
		end
		a.rank, a.power, a.hp, a.maxHp, a.down, a.recruit = inst.rank, 0, 70, 100, false, true
		a.dealt, a.healed, a.blocked = 0, 0, 0
		local n = #inst.allies + 1
		local at = r.model.PrimaryPart.Position
		local x = inst.extras and table.find(inst.extras, r)
		if x then
			table.remove(inst.extras, x)
		end
		r.hum.WalkSpeed = 20
		r.model:SetAttribute("Captive", nil)
		return standAlly(inst, a, at, at, if n % 2 == 0 then 1 else -1, math.floor((n - 1) / 2), r) ~= nil
	end
	local function bringAllies(inst: any)
		local b = inst.hostLife and inst.hostLife.battle
		if inst.alliesIn or not b or type(b.allies) ~= "table" or #b.allies == 0 or not Npcs.responder then
			return
		end
		inst.alliesIn = true
		inst.allies = {}
		local entry: CFrame = inst.layout.entry
		for i, a in b.allies do
			if i > MAX_ALLIES then
				break
			end
			local side = (if i % 2 == 0 then 1 else -1) * (4 + math.floor((i - 1) / 2) * 4)
			local at = (entry * CFrame.new(side, -3, 5 + math.floor((i - 1) / 2) * 3)).Position
			standAlly(inst, a, at, at + entry.LookVector * 20, side, math.floor((i - 1) / 2))
		end
	end
	D.bringAllies = bringAllies
	-- (each step) the allies' Health goes back to the raid; when nothing is left to fight in
	-- reach, they come after the host
	local function stepAllies(inst: any): boolean
		local changed = false
		for _, r in inst.allies or {} do
			local a = r.ally
			local alive = r.model ~= nil and r.model.Parent ~= nil and r.hum.Health > 0
			r.hpNow = if alive then r.hum.Health else 0
			if a then
				a.hp = if alive then math.floor((tonumber(a.maxHp) or 1) * r.hum.Health / math.max(1, r.hum.MaxHealth)) else 0
				if not alive and not a.down then
					a.down = true
					changed = true
					local root = r.model and r.model.PrimaryPart
					if root then
						L.fx("allyDown", { at = { root.Position.X, root.Position.Y, root.Position.Z }, name = a.name })
					end
					task.delay(3, function()
						pcall(Npcs.removeResponder, r)
					end)
				end
			end
			if alive and not r.knocked then
				-- (their lead: the host, or whoever is still on their feet once the host isn't)
				local host = (G.lead and G.lead(inst)) or inst.host
				inst.leadNow = host -- (AllyMind: whose trail they follow)
				local hroot = host and host.Character and host.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local root = r.model.PrimaryPart
				if hroot and root then
					local far = (hroot.Position - root.Position).Magnitude
					local anchor=hroot.Position + hroot.CFrame.RightVector * (r.slot or 4) - hroot.CFrame.LookVector * (5+4*(r.row or 0))
     local gap=(anchor-root.Position).Magnitude
     r.follow=if gap>(if r.follow then 2.5 else 7) or far<2 then anchor else nil
     local hatch=D.hatchFor and D.hatchFor(inst,root.Position,hroot.Position)
     if hatch then r.follow=hatch end
				end
			end
		end
		-- (their Health on the HUD, about once a second)
		local now = os.clock()
		if #(inst.allies or {}) > 0 and now - (inst.alliesToldAt or 0) >= 1 then
			inst.alliesToldAt = now
			changed = true
		end
		return changed
	end
	D.allyHp, D.stepAllies = ALLY_HP, stepAllies

	-- which monster stands for each boss, and how big (Games/<pack>/BossScenes, when there is one)
	local BossScenes: any = nil
	do
		local ok, m = pcall(function()
			local games = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):FindFirstChild("Games")
			local pack = games and games:FindFirstChild(tostring(S.Content.id))
			local mod = pack and pack:FindFirstChild("BossScenes")
			return mod and require(mod)
		end)
		if ok and type(m) == "table" then
			BossScenes = m
		end
	end

	local function rankOfDef(def: any): number
		-- (a boss of a monster family names its rank; a Gate's boss is its Gate's monster)
		if def and type(def.rank) == "number" then
			return math.clamp(math.floor(def.rank), 1, #RANK_LETTER)
		end
		local letter = def and type(def.enemy) == "string" and string.match(def.enemy, "^gate_(%a)$")
		for i, l in RANK_LETTER do
			if letter and string.upper(letter) == l then
				return i
			end
		end
		return 1
	end

	-- A STORY GATE (pack.storyDungeons[b.story], written by the game's chapters): the place it is
	-- (theme), each room's name and its monsters, the boss's monster and size, and what is SAID in
	-- there, at each moment: going in, a room waking, a room cleared, the boss room, each of the
	-- boss's phases, and the end. A line is { who, line, tone? }: who is a name, or "{ally}" (the
	-- first of the party who came in), "{ally2}", "{boss}" (the boss's name) or "{you}" (the
	-- Hunter's first name). The lines go to everyone inside (fx "story"), one after another.
	-- (the game's story Gates and its practice Gates, in one table)
	local storyDefs = {}
	for _, src in { (S.Content and S.Content.storyDungeons) or {}, (S.Content and S.Content.practiceGates) or {} } do
		for id, def in src do
			storyDefs[id] = def
		end
	end
	D.storyDefs = storyDefs
	local function storyOf(inst: any): any
		return inst.storyDef or (inst.story and storyDefs[inst.story])
	end
	-- a practice Gate or a class trial's: whoever falls in one is pulled out alive
	local function safeGate(inst: any): boolean
		local def = storyOf(inst)
		return inst.tower ~= nil or (def ~= nil and def.safe == true)
	end
	local function sayLines(inst: any, lines: any)
		if type(lines) ~= "table" or #lines == 0 then
			return
		end
		local names = {}
		for i, r in inst.allies or {} do
			names[i] = r.ally and r.ally.name
		end
		local you = inst.hostLife and inst.hostLife.first or "you"
		local bossName = (inst.boss and inst.boss.name) or (storyOf(inst) and storyOf(inst).bossName) or "the boss"
		local function fill(text: string): string
			text = string.gsub(text, "{ally2}", names[2] or names[1] or "your partner")
			text = string.gsub(text, "{ally}", names[1] or "your partner")
			text = string.gsub(text, "{boss}", bossName)
			text = string.gsub(text, "{you}", you)
			return text
		end
		local delay = 0
		for _, l in lines do
			if type(l) == "table" and type(l.line) == "string" then
				local who = fill(tostring(l.who or ""))
				-- (a line from a party member who isn't there is skipped)
				local missing = (l.who == "{ally}" and not names[1]) or (l.who == "{ally2}" and not names[2])
				if not missing then
					local line, tone = fill(l.line), l.tone
					local at = delay
					task.delay(at, function()
						if not inst.done or l.after then
							D.fxTo(inst, "story", { who = who, line = line, tone = tone, story = inst.story })
						end
					end)
					delay += math.clamp(#line / 22, 1.8, 5)
				end
			end
		end
	end
	D.sayLines = sayLines

	-- the monster that stands for a boss
	local function bossKind(bossId: string, rank: number): (string, number)
		local scene = BossScenes and (BossScenes[bossId] or (type(BossScenes.scenes) == "table" and BossScenes.scenes[bossId]))
		if type(scene) == "table" and type(scene.kind) == "string" and Monsters.DEFS[scene.kind] then
			return scene.kind, tonumber(scene.scale) or BOSS_SCALE
		end
		-- (no table: the rank's own leader, or its hardest hitter)
		local best, bestScore = nil, -1
		for _, kind in Monsters.KINDS[rank] or {} do
			local d = Monsters.DEFS[kind]
			local score = (if d.beh == "leader" then 1000 else if d.beh == "brute" then 500 else 0) + (d.hp or 0)
			if score > bestScore then
				best, bestScore = kind, score
			end
		end
		return best or (Monsters.KINDS[1][1]), BOSS_SCALE
	end

	-- [BossLooks hook] every boss and mid-boss wears its own look over its kind (Hunter/BossLooks)
	local BossLooks: any = nil
	pcall(function()
		BossLooks = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):FindFirstChild("BossLooks"))
	end)
	-- looks, lights, music: what fails is said once on this server, and the fight goes on without it
	local dressSaid: { [string]: boolean } = {}
	local function dress(what: string, fn: () -> ())
		local ok, err = pcall(fn)
		if not ok and not dressSaid[what] then
			dressSaid[what] = true
			warn("[Dungeon] " .. what .. ": " .. tostring(err))
		end
	end
	local function dressBoss(model: Model, bossId: string?, rank: number?, mid: boolean)
		if BossLooks and bossId then
			dress("the boss's looks", function()
				BossLooks.apply(model, bossId, { rank = rank, mid = mid })
			end)
		end
	end

	-- [BossGames] an end boss's phase change brings a short moment the Hunters play together
	-- (WEAPONS LOCKED, WEAK POINTS, RUNE CIRCLE, POWER CRYSTALS: server/HunterLive/BossGames)
	local BossGames: any = nil
	pcall(function()
		BossGames = require(script.Parent:WaitForChild("BossGames"))
	end)
	D.BossGames = BossGames
	-- [BossMind] a boss that reads the fight: who to go after, what to do, how to answer an
	-- ultimate (server/HunterLive/BossMind)
	local BossMind: any = nil
	pcall(function()
		BossMind = require(script.Parent:WaitForChild("BossMind"))
	end)
	D.BossMind = BossMind

	local room0Obstacles: (inst: any) -> { any }?
	-- how much is left in a monster: nothing once it has fallen (its body is cleared away a moment
	-- later, and a body that is gone can't be asked)
	local function hpOf(m: any): number
		if not m or m.fallen or m.gone then
			return 0
		end
		local ok, v = pcall(function()
			return m.hum.Health
		end)
		return if ok and type(v) == "number" then v else 0
	end
	D.hpOf = hpOf

	local function viewOf(inst: any, player: Player?): any
		-- (a party split at a fork: the side this player is on)
		local room = (G.roomFor and G.roomFor(inst, player)) or inst.rooms[inst.at]
		local left, total = 0, 0
		if room then
			total = room.total or 0
			for _, m in room.monsters or {} do
				if hpOf(m) > 0 then
					left += 1
				end
			end
		end
		local boss = nil
		if inst.boss then
			boss = { name = inst.boss.name, title = inst.boss.title, hp = math.max(0, math.floor(hpOf(inst.boss.m))), maxHp = inst.boss.maxHp or 1, phase = inst.boss.phase, phases = inst.boss.phases, mid = inst.boss.mid or nil, tired = inst.boss.tired }
            if not inst.game then
                boss.pressure,boss.guardState=require(script.Parent.GuardBreak).read(inst.boss,os.clock())
            end
			if inst.ga then -- (under its bar: what will make it go. And client/GotAwayFight keeps it in the picture)
				boss.ask, boss.away, boss.on = D.gotAway.ask(inst), inst.ga.row.id, inst.ga.step == "on"
			end
		end
		local objective = "Clear the room"
		local timer = nil
		if room and room.state == "active" then
			-- what this room asks of you
			if (room.event == "quiet" or room.event == "rules") and D.double then
				objective = D.double.objective(inst, room) or objective
			elseif room.event == "collapse" and room.collapseAt then
				timer = math.max(0, math.floor(room.collapseAt - os.clock()))
				objective = string.format("The roof is coming down: get through (%ds)", timer)
			elseif room.event == "gauntlet" and room.runAt then
				timer = math.max(0, math.floor(room.runAt - os.clock()))
				objective = string.format("Run! Reach the far end before it sweeps (%ds)", timer)
			elseif room.event == "ride" and D.ride and room.ride then
				local line, left = D.ride.line(room, os.clock())
				objective, timer = line or objective, left
			elseif room.event == "rest" then
				objective = "Catch your breath"
			elseif room.event == "vault" then
				objective = "Bring down the hoard's keepers"
			elseif room.event == "ambush" and room.dropping then
				objective = "Ambush! Get clear of the marks"
			elseif room.captive then
				objective = "Clear the room and free " .. tostring(room.captive.who.name)
			elseif inst.boss and inst.boss.mid and inst.boss.room == inst.at then
				objective = "Bring down " .. inst.boss.name
			elseif room.waves and #room.waves > 1 then
				objective = string.format("Clear the room (wave %d of %d)", room.wave or 1, #room.waves)
			end
			if room.arena and room.kind ~= "boss" and not (inst.boss and inst.boss.mid) then
				objective = string.format("Round %d of %d: hold the floor", room.index, #inst.rooms - 1)
			end
			-- (what this hall asks for the Gate's goal: server/HunterLive/DungeonGoals)
			if room.task and D.goals then
				objective = D.goals.line(inst, room, os.clock()) or objective
			end
			local also = room.turn and D.turns and D.turns.line(room)
			if also then
				objective = "Clear the room: " .. also -- (what else goes on in here: DungeonTurns)
			end
		end
		if inst.state == "enter" and inst.powers and L.powers.waiting(inst) then
			objective = "Pick a power for this Gate"
		elseif inst.state == "enter" then
			objective = "Get ready! Enemies arrive in "..math.max(0,math.ceil((inst.entryReadyAt or os.clock())-os.clock())).."s"
		elseif inst.state == "cleared" then
			objective = if inst.at < #inst.rooms then (D.newMove(inst, player) or D.groupLine(inst, room) or D.forkLine(room) or "The way is open: go on") elseif room and room.kind == "boss" then "Go on: the boss is next" else "The way is open: go on"
		elseif inst.state == "boss" then
			objective = "Bring down " .. (inst.boss and inst.boss.name or "the boss")
		elseif inst.state == "won" then
			objective = if player and D.hoardsLeft(inst, player) > 0 then "Open the boss's chest" else "Step into the EXIT light"
		elseif inst.state == "lost" then
			objective = "The raid is lost."
		end
		if inst.dare and D.early and (inst.state == "fight" or inst.state == "boss") and inst.at == inst.dare.to then
			objective = D.early.line(inst) or objective
		end
		if inst.beneath and D.beneath then
			objective = D.beneath.way.goal(inst) -- (won, and there is no way out)
		end
		if inst.storyDef and not inst.done and inst.state ~= "cleared" then
			objective = D.classTrial.objective(inst, room) or objective
		end
		if inst.state == "boss" and not inst.done and D.rules then
			objective = D.rules.objective(inst) or objective -- (what this boss asks of you now: BossRules)
			if boss and boss.hp <= 0 and left > 0 then
				objective = boss.name .. " is down. Finish the rest!"
			end
		end
		if inst.ga or inst.gaRun then
			objective = D.gotAway.line(inst) or objective
		end
		if inst.tower then
			objective = Tower.objective(inst, room, os.clock(), objective)
		end
		local w = player and L.walking[player]
		local out = {
			id = inst.id,
			state = inst.state,
			title = inst.title,
			safe = safeGate(inst) or nil,
			rank = inst.rank,
			mark = inst.mark, -- (S+, SS+ or SSS+: a Gate above S)
            kind=if inst.tower and inst.tower.weekly then "weekly" elseif inst.tower then "tower" elseif inst.kind=="red" and os.clock()-(inst.startedAt or 0)<2.4 then "raid" else inst.kind,
			tower = if inst.tower then {
				floor = inst.tower.floor, rule = inst.tower.rule, drill = inst.tower.drill, weekly = inst.tower.weekly ~= nil,
				left = Tower.seconds(room, os.clock()),
			} else nil,
            exitLocked=(not inst.done and (inst.kind=="red" or inst.kind=="double")) or inst.beneath~=nil,
			theme = inst.theme,
			-- (the life's world: "crisis" is High-Danger, and the HUD says so)
			mode = inst.mode,
			danger = inst.danger or nil,
			opens = if inst.lesson and not inst.lesson.done and not inst.done then true else nil, -- (a move opens in this one: DungeonLesson)
			-- (this run's twist, for the HUD: "Swarming · Rich veins")
			twists = (function()
				local names = {}
				for _, t in inst.twists or {} do
					table.insert(names, t.name)
				end
				return if #names > 0 then table.concat(names, " · ") else nil
			end)(),
			-- (count is the rooms of the Gate as walked, the boss room included: a long raid's halls
			-- are more than its card's stages)
			room = if room then {
				index = inst.at, count = #inst.rooms, kind = room.kind, name = room.name, left = left, total = total,
				wave = if room.waves and #room.waves > 1 then (room.wave or 1) else nil, waves = if room.waves and #room.waves > 1 then #room.waves else nil,
				event = room.event, mid = room.mid, timer = timer,
			} else nil,
			place = inst.place,
			picked = if inst.way and D.ways then D.ways.view(inst) else nil, -- (what it was picked for: DungeonWays; `way` is where to go now)
			objective = objective,
			goal = if inst.goal and inst.goal.id ~= "clear" then { id = inst.goal.id, name = inst.goal.name, line = inst.goal.card, done = inst.goal.done, of = inst.goal.of } else nil,
			boss = boss,
			potions = if w then (w.potions or 0) else nil,
			party = (function()
				local list = nil
				for _, r in inst.allies or {} do
					local a = r.ally
					if a then
						list = list or {}
						table.insert(list, { name = a.name, rank = a.rank, class = a.class, hp = if a.down then 0 else math.max(0, math.floor(r.hpNow or 0)), maxHp = math.floor(r.maxNow or 1), down = a.down == true or (r.knocked ~= nil and not inst.done) or nil, npc = true })
					end
				end
				return list
			end)(),
			summary = if inst.done then { kills = inst.kills, seconds = math.floor((inst.endedAt or os.clock()) - inst.startedAt), dealt = math.floor(inst.dealt), taken = math.floor(inst.taken) } else nil,
		}
		-- (going in together: the team, who is carried, a fork left open, being down, the results)
		if G.view then
			G.view(inst, player, out)
		end
		if inst.tower then return out end
		if inst.forest and D.red then
			D.red.view(inst, player, out)
		else
			D.wayMark = D.wayMark or require(script.Parent:WaitForChild("WayMark"))
			local okW, way = pcall(D.wayMark.of, D, inst, player, room)
			out.go = okW and way or nil -- (where to go now: client/WayMark. `way` is what the Gate was picked for: DungeonWays)
		end
		return out
	end

	-- (to everyone still in it: whoever pulled out and is back outside isn't told any more)
	local function tell(inst: any)
		for player in inst.players do
			if player.Parent and byPlayer[player] == inst then
				L.event:FireClient(player, { dungeon = viewOf(inst, player) })
			end
		end
	end
	local function fxTo(inst: any, kind: string, data: any)
		data.fx = kind
		inst.wordsUntil = if kind == "story" then os.clock() + 4 else inst.wordsUntil -- (NpcTalk: nobody talks over it)
		for player in inst.players do
			if player.Parent and byPlayer[player] == inst then
				L.event:FireClient(player, data)
			end
		end
	end
	D.fxTo, D.tell = fxTo, tell
	function D.tellOne(player: Player, data: any)
		L.event:FireClient(player, data)
	end

	-- a player's life, whether or not it is still alive (the end of a raid can be its end)
	local function lifeOfPlayer(player: Player): any
		local session = S.sessions[player]
		return session and session.profile and session.profile.Data and session.profile.Data.life, session
	end

	-- what a fall with no help costs: the life, or one of two (Easy)
	function G.fallCosts(player: Player, whose: string): string
		local life = lifeOfPlayer(player)
		local ok, lives = pcall(function()
			return sim:livesOf(life)
		end)
		if ok and lives and lives.left > 1 then
			return if whose == "their" then "they lose one of their lives" else "you lose one of your lives"
		end
		return if whose == "their" then "their life ends" else "this life ends"
	end

	-- everyone still on their feet in a dungeon
	local function standing(inst: any): { Player }
		local out = {}
		for player, st in inst.players do
			local ch = player.Character
			local h = ch and ch:FindFirstChildOfClass("Humanoid")
			if st == "in" and h and h.Health > 0 then
				table.insert(out, player)
			end
		end
		return out
	end
	-- the raid's NPC party still on its feet (not knocked down: server/HunterLive/Allies)
	local function alliesUp(inst: any): number
		local n = 0
		for _, r in inst.allies or {} do
			if r.model and r.model.Parent and r.hum.Health > 0 and not r.knocked then
				n += 1
			end
		end
		return n
	end
	D.alliesUp = alliesUp
	-- (the long game counts it for everyone still in the raid: Progress.count)
	local function countAll(inst: any, key: string, n: number?)
		if not L.progCount then
			return
		end
		for player, st in inst.players do
			if st == "in" or st == "down" then
				pcall(L.progCount, player, key, n)
			end
		end
	end

	-- ── a room wakes ────────────────────────────────────────────────────────────
	-- (elites, traps and what happens in a room: defined further down, with the telegraphs they use)
	local makeElite: (any, any, string, string?) -> ()
	local setTraps: (any, any) -> ()
	local startEvent: (any, any) -> ()
	local breakShield: (any) -> ()
	local function v3t(v: Vector3): { number }
		return { v.X, v.Y, v.Z }
	end
	-- a cutscene for everyone still in it (the cinematics client plays it; see the "cine" contract
	-- in docs/DUNGEONS.md). Anyone who pulled out isn't shown what they left.
	function D.pressGuard(player,m,points)
        local inst=byPlayer[player]
        if require(script.Parent.GuardBreak).hit(inst,m,player,points,os.clock()) then
            local root=m.model.PrimaryPart
            if root then fxTo(inst,"breakGuard",{at=v3t(root.Position),rank=inst.rank}) end
            tell(inst)
			return true
        end
		return false
    end
    local function cineTo(inst: any, data: any)
		data.fx = "cine"
        if (data.kind=="bossIntro" or data.kind=="midBoss" or data.kind=="bossPhase" or data.kind=="lastBlow") and inst.boss then
            local body=inst.boss.m.model
            data.encounter=game:GetService("HttpService"):GenerateGUID(false)
            if inst.intro then inst.intro.encounter=data.encounter end
            data.party=#standing(inst)
            data.body=body
            -- A rig being replaced should not interrupt room activation.
            local ok,frame,size=pcall(function()return body:GetBoundingBox()end)
            if ok and frame and size and size.Magnitude>0 then
                data.center=v3t(frame.Position)
                data.extent=v3t(size)
            elseif body.PrimaryPart then
                data.center=v3t(body.PrimaryPart.Position)
                data.extent=v3t(body.PrimaryPart.Size)
            end
        end
		for player, st in inst.players do
			if st ~= "fled" and player.Parent then
				L.event:FireClient(player, data)
			end
		end
	end
	D.cineTo = cineTo
	local function playersIn(inst: any): number
		local n = 0
		for _, st in inst.players do
			if st == "in" then
				n += 1
			end
		end
		return math.max(1, n)
	end
	-- how many real players a room was opened by: counted as the first thing in it comes in, and kept.
	-- Whoever falls, leaves or walks in later, what stands in there doesn't change (Scaling.PARTY)
	function D.crewOf(inst: any, room: any): number
		if not room then
			return playersIn(inst)
		end
		room.crew = room.crew or playersIn(inst)
		return room.crew
	end
	-- one of the pack made an elite or a boss, in a fight set for somebody stronger (Scaling.setFor)
	function D.raised(m: any, kind: string): number
		return if m.setFor then (Scaling.setFor(m.setFor, kind)) / (Scaling.setFor(m.setFor)) else 1
	end
	-- a room's Health and damage on top of the Gate's own numbers: only by how many opened it
	local function raidScale(inst: any, room: any?): (number, number)
		if inst.kind=="practice" then return 1, 1 end
		return Scaling.party(D.crewOf(inst, room)-1)
	end
	-- the halls' own share (Scaling.HALL): a guardian and a boss take it off again
	function D.hallOf(inst: any): (number, number)
		if not inst.raid or inst.kind == "double" or inst.kind == "break" or inst.kind == "red" then -- (a Red Gate's forest has kinds of its own)
			return 1, 1
		end
		return Scaling.HALL.hp[inst.rank] or 1, Scaling.HALL.dmg[inst.rank] or 1
	end
	D.raidScale = raidScale
	-- how many other real players are in the Gate with this one (Scaling.together)
	function D.others(userId: number): number
		for p, inst in byPlayer do
			if p.UserId == userId then
				return playersIn(inst) - 1
			end
		end
		return 0
	end
	-- what this Gate's difficulty makes of a boss (Scaling.EASE): nothing on Extreme, and a class trial,
	-- a drill and a life's first Gate keep numbers of their own
	function D.easeOf(inst: any): any
		if inst.tower then return Scaling.EASE.normal end
		if (inst.storyDef and not inst.storyDef.trial.exam) or inst.maiden or inst.practice or inst.kind == "practice" or (type(inst.story) == "string" and string.sub(inst.story, 1, 9) == "practice_") then
			return nil
		end
		local list = S.pack and S.pack.difficulties or sim.pack.difficulties
		for _, id in (list and list.order) or {} do
			if list[id] == inst.level then
				return Scaling.EASE[id]
			end
		end
		return nil
	end
	-- (a boss's Health and blow under it; mid: a mid-boss's)
	function D.easing(ease: any, rank: number, mid: boolean?, raidBoss: boolean?): (number, number)
		if not ease then
			return 1, 1
		elseif raidBoss then
			return Scaling.EASE_CROWD, Scaling.EASE_CROWD
		end
		return if mid then ease.mid else ease.hp[rank], ease.dmg[rank]
	end
	-- the life's raid follows its Hunter: the card stage the room stands for (a hall, or the boss
	-- room), so what it records at the end (whose cause, whose name) is where they were
	local function syncStage(inst: any, room: any)
		if inst.tower then return end
		local b = inst.hostLife and inst.hostLife.battle
		local i = room.card
		if b and type(b.stages) == "table" and i and b.stages[i] then
			b.stage = i
			b.boss = b.stages[i].boss
			b.name = b.stages[i].name
		end
	end

	-- A GATE'S SAY OVER A BLOW (server/HunterLive/init.luau's hurt asks m.guard first): a boss
	-- (or a mid-boss) still being introduced takes none; a shielded elite's bubble soaks it up until
	-- it breaks; a regenerating elite stops mending for a moment when it's hit (for longer after a
	-- heavy blow, a crit or a skill). Returns what gets through, and whether it was soaked.
	local function guardHit(m: any, amount: number, crit: boolean?): (number, boolean?)
		local now = os.clock()
		if (m.inertUntil or 0) > now then
			return 0, false
		end
		-- (a RAID BOSS: too strong to face alone; m.raidTake is kept by the step from who's fighting)
		if m.raidBoss then
			amount *= m.raidTake or RAID_BOSS.take[1]
		end
		-- (a boss bracing against an ultimate: BossMind's answer, a moment long)
		if (m.braceUntil or 0) > now and BossMind then
			amount *= BossMind.TUNE.brace.take
		end
		-- (a RUNE CIRCLE's shield: most of a blow is soaked until the circle is stepped in order)
		if m.gameShield then
			return amount * 0.2, true
		end
		-- (a long fight: it tires, and takes more. Scaling.TIRE, set by the room's step)
		if m.tired then
			amount *= m.tired
		end
		-- (no blow takes a boss past its next phase: Scaling.PHASE)
		if m.phaseAt then
			amount = math.min(amount, math.max(1, hpOf(m) - m.phaseAt + 0.5))
		end
		if m.regenerating then
			m.regenStop = math.max(m.regenStop or 0, now + (if crit or m.armorOpen then 6 else 1.5))
		end
		if (m.shieldHp or 0) > 0 then
			local soak = math.min(m.shieldHp, amount)
			m.shieldHp -= soak
			pcall(function()
				m.model:SetAttribute("Shield", math.floor(m.shieldHp))
			end)
			if m.shieldHp <= 0 then
				breakShield(m)
			end
			return amount - soak, true
		end
		return amount, nil
	end
	D.guardHit = guardHit

	-- one monster into a room: its home, its leash, what it steers round (MonsterAI.steer), how
	-- its rank fights, and a walked raid's numbers (CURVE_HP, CURVE_DMG)
	local function spawnInto(inst: any, room: any, at: Vector3, kind: string?, o: any?): any?
		if inst.kind=="double" and (not kind or not Monsters.DEFS[kind] or Monsters.DEFS[kind].rank~=6) then
            local roll={"threehead_hound","dragonkin","ice_elf_rimesinger","dragonkin_knight","elder_basilisk","cinder_giant"}
            kind=roll[1+(inst.id+room.index+(room.total or 0))%#roll]
        end
        local ok, m = pcall(function()
            if o and o.make then return o.make() end
            return if kind then Npcs.spawnMonster(inst.rank, at, inst.incident, kind, true) else Npcs.spawnMonster(inst.rank, at, inst.incident)
		end)
		if not ok or not m then
			return nil
		end
		if inst.kind~="practice" and not inst.practice then
			if L.tuneMob then L.tuneMob(m, inst.rank) end
			-- (a new Hunter's first Gates are gentler: Scaling.FIRST. Read once, as the Gate opens: the
			-- oldest hand of those who walked in)
			if not inst.firstHands then
				local eldest, PW = 0, S.HunterLive and S.HunterLive.power
				for _, p in standing(inst) do
					eldest = math.max(eldest, PW and S.sessions[p] and PW.gatesCleared(S.sessions[p]) or 99)
				end
				inst.firstHands = { Scaling.first(eldest, inst.rank) }
			end
			-- (a class trial and a Gate above S are set for somebody ready for them, whoever comes)
			m.setFor = if inst.storyDef then inst.storyDef.trial.lead else inst.setFor
			local setHp, setDmg = Scaling.setFor(m.setFor)
			m.def = table.clone(m.def)
			m.def.dmg *= inst.firstHands[2] * setDmg
			m.hum.MaxHealth *= inst.firstHands[1] * setHp
			m.hum.Health = m.hum.MaxHealth
		end
        m.dungeon = inst.id
        m.gateRank = inst.rank -- (what it is worth is the Gate's: HunterLive/Progress)
        if not room.formation then
            room.formation=setmetatable({},{__mode="k"})
            -- (a hall's pack has a mind, server/HunterLive/PackMind; practice, a class trial and the street a break
            -- pours into have rules of their own)
            room.formation.plain=if inst.practice or inst.kind=="practice" or inst.kind=="break" or inst.storyDef or inst.trial then true else nil
            room.formation.hot=room.hot
            room.formation.simple=not Dungeon.First.has(inst,"leader") or nil -- (no crown in it yet, and none plays dead)
            room.formation.tell=function(id: string)
                if D.PACK[id] and not room.packTold then
                    room.packTold=id
                    for player in inst.players do D.once(inst,player,"way_"..id,D.PACK[id]) end
                end
            end
        end
        m.formation=room.formation
        -- (it looks at whoever comes in, not at the far wall: Npcs.face)
        if Npcs.face and m.model then
            local from, best = room.layout.near or (room.layout.center + Vector3.new(0, 0, room.layout.size.Y / 2)), 260
            for _, player in standing(inst) do
                local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                local d = r and (r.Position - at).Magnitude or math.huge
                if d < best then from, best = r.Position, d end
            end
            pcall(Npcs.face, m.model, from)
        end
        m.doubleRaid=inst.kind=="double"
        m.home = at
		m.leash = { center = room.layout.center, size = room.layout.size }
		m.obstacles = room.layout.obstacles
		m.ledge = room.layout.ledge
		m.pits = room.layout.pits
		m.guard = guardHit
		m.wave = (o and o.wave) or 1
        if inst.raid and o and o.wave and o.wave>0 and not o.summoned then
            local crest=if room.layout.grove then "thorn" elseif inst.kind=="double" then "obsidian" elseif inst.kind=="red" then "cinder" else nil
            if crest then m.model:SetAttribute("RaidCrest",crest) end
        end
        if room.layout.grove then
            m.def=table.clone(m.def)
            m.def.aggro=410
            m.baseSpeed=(m.baseSpeed or m.hum.WalkSpeed)*(if m.wave==1 then 1.19 else 1.08)
            m.hum.WalkSpeed=m.baseSpeed
        end
		if o and o.summoned then
			m.summoned = true
		end
		if inst.raid then
			local hpMul, dmgMul = raidScale(inst, room)
			local hallHp, hallDmg = D.hallOf(inst)
			hpMul *= hallHp
			dmgMul *= hallDmg
			local hp=m.hum.MaxHealth*CURVE_HP[inst.rank]*hpMul
			m.hum.MaxHealth = hp
			m.hum.Health = hp
			m.def=table.clone(m.def)
			m.def.dmg *= CURVE_DMG[inst.rank] * dmgMul
			m.tactics = TACTICS[inst.rank]
			m.def.aggro = (m.def.aggro or 90) * m.tactics.aggro
		end
		if inst.tower then
			Tower.tune(inst, m, D.crewOf(inst, room))
		end
		m.ease = D.easeOf(inst) -- (Scaling.EASE: how much one blow may take)
		if inst.danger or inst.twists or inst.foe then
			local hp = m.hum.MaxHealth * dangerHp(inst)
			m.hum.MaxHealth = hp
			m.hum.Health = hp
			m.def.dmg *= dangerDmg(inst)
		end
		if inst.kind == "double" then
			-- (the Double Dungeon: much harder, DOUBLE_HARD)
			local hp = m.hum.MaxHealth * DOUBLE_HARD.hp
			m.hum.MaxHealth = hp
			m.hum.Health = hp
			m.def.dmg *= DOUBLE_HARD.dmg
		elseif inst.kind == "red" and inst.raid then
			-- (a Red Gate: everything inside is stronger, RED)
			local hp = m.hum.MaxHealth * RED.hp
			m.hum.MaxHealth = hp
			m.hum.Health = hp
			m.def.dmg *= RED.dmg
		end
		m.lastHp = m.hum.Health
		if inst.twists and D.early then
			D.early.born(inst, m)
		end
		-- (a mana surge in the room: everything in it is driven on by it)
		if room.surge then
			m.empoweredUntil = os.clock() + 9999
			pcall(function()
				m.model:SetAttribute("Empowered", true)
			end)
		end
		room.monsters = room.monsters or {}
		table.insert(room.monsters, m)
		room.total = (room.total or 0) + 1
		return m
	end
	D.spawnInto = spawnInto

	-- what a pack is made of: the monsters that live in this kind of place
	-- (DungeonBuilder.monstersFor), a room mostly one fighter with a second now and then, and from
	-- D up a share of the kin who shoot and cast (SUPPORT). A story room's are as written; a place
	-- with no list of its own (the street: whatever came out of the Gate) keeps the Gate's own pack.
	local function packOf(inst: any, room: any, n: number, salt: number): { any }
		local story = storyOf(inst)
		local sroom = story and story.rooms and story.rooms[room.index]
		local out = {}
		local kinds = room.kinds or inst.kinds or {}
		if type(sroom) == "table" and type(sroom.kinds) == "table" and #sroom.kinds > 0 then
			for i = 1, n do
				out[i] = if sroom.kinds[2] and i % 4 == 0 then sroom.kinds[2] else sroom.kinds[1]
			end
			return out
		end
		if not inst.raid then
			local seed = inst.tower and inst.tower.seed or inst.id
			local first = if #kinds > 0 then kinds[((seed + room.index * 3) % #kinds) + 1] else nil
			local second = if #kinds > 1 then kinds[((seed + room.index * 3 + 1) % #kinds) + 1] else nil
			for i = 1, n do
				out[i] = if second and i % 4 == 0 then second else first
			end
			return out
		end
		-- (a different line-up each hall, starting somewhere new each Gate: server/HunterLive/Lineups)
		local list, id = Lineups.pick(kinds, Monsters.DEFS, n, inst.id + room.index, inst.id * 5 + room.index * 3 + salt, SUPPORT[inst.rank] > 0)
		room.lineup = id
		return list
	end

	-- where everyone still standing is
	local function standingAt(inst: any): { Vector3 }
		local out = {}
		for _, player in standing(inst) do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				table.insert(out, root.Position)
			end
		end
		return out
	end
	local function nearestTo(list: { Vector3 }, p: Vector3): number
		local best = math.huge
		for _, q in list do
			best = math.min(best, (Vector3.new(q.X, p.Y, q.Z) - p).Magnitude)
		end
		return best
	end

	-- elites in a hall: by rank (ELITES, ELITE_CHANCE; a Red Gate or a Double Dungeon's halls
	-- always hold one, and one more), the affixes its rank allows (two at S). A story Gate keeps
	-- the old way: now and then one, from D up.
	local OLD_AFFIXES = AFFIXES[2]
	local function pickElites(inst: any, room: any)
		if room.kind == "boss" or inst.kind == "break" or (inst.rank < 2 and not inst.danger) then
			return
		end
		local pool = {}
		for _, m in room.monsters do
			if hpOf(m) > 0 and not m.elite and not m.mid and not m.boss then
				table.insert(pool, m)
			end
		end
		if #pool < 3 then
			return
		end
		local sealed = inst.kind == "red" or inst.kind == "double"
		if not inst.raid then
			local roll = ((inst.id * 13 + room.index * 7) % 100) / 100
			if roll < 0.55 or sealed then
				makeElite(inst, pool[((inst.id + room.index) % #pool) + 1], OLD_AFFIXES[((inst.id * 3 + room.index) % #OLD_AFFIXES) + 1])
			end
			return
		end
		-- (High-Danger: one more, each likelier, two affixes from C up)
		local want = ELITES[inst.rank] + (if sealed then 1 else 0) + (if inst.danger then DANGER.elites else 0) + math.floor(twist(inst, "elites", 0))
		local chance = ELITE_CHANCE[inst.rank] + (if inst.danger then DANGER.eliteChance else 0)
		local twoFrom = if inst.danger then DANGER.secondAffixFrom else 6
		local list = AFFIXES[inst.rank]
		local made = 0
		for k = 1, want do
			local roll = ((inst.id * 13 + room.index * 7 + k * 31) % 100) / 100
			if (sealed and k == 1) or roll < chance then
				local m = pool[((inst.id + room.index * 5 + k * 3) % #pool) + 1]
				if m and not m.elite then
					local i = (inst.id * 3 + room.index + k * 5) % #list
					local second = if inst.rank >= twoFrom and #list > 1 then list[((i + 3) % #list) + 1] else nil
					makeElite(inst, m, list[i + 1], second)
					made += 1
				end
			end
		end
		room.elites = made
	end

	-- a wave of a room's monsters: the first spread through the room (in a room with a ledge, its
	-- archers and casters up on it); the ones after pour in from as far from the Hunters as the
	-- room goes
	local function startWave(inst: any, room: any, w: number, count: number, spots: { Vector3 }?)
		local spawns = room.layout.spawns or {}
		if #spawns == 0 then
			if inst.tower then room.failedWave = true end
			return
		end
		local order = {}
		if inst.maiden and not spots then
			spots = Dungeon.First.near(room, count, standingAt(inst))
			room.hot = spots ~= nil or nil -- (they have seen you: PackMind)
		end
		if spots then
			order = spots
		elseif w == 1 then
			for i = 1, count do
				order[i] = spawns[math.clamp(math.floor((i - 0.5) * #spawns / count) + 1, 1, #spawns)]
			end
		else
			local here = standingAt(inst)
			local list = table.clone(spawns)
			table.sort(list, function(a: Vector3, b: Vector3): boolean
				return nearestTo(here, a) > nearestTo(here, b)
			end)
			-- Spread reinforcements across valid pads. Prefer clearance from living
            -- Hunters, then maximize spacing from the pads already selected.
            local gaps={}
            for i=1,math.min(count,#list) do
                local best,score=1,-math.huge
                for j,p in list do
                    local last=order[i-1]
                    if last then gaps[p]=math.min(gaps[p] or 90,(last-p).Magnitude) end
                    local clearance=nearestTo(here,p)
                    local value=math.min(65,clearance)+(gaps[p] or 0)*.8
                    if clearance<24 then value-=100 end
                    if value>score then best,score=j,value end
                end
                order[i]=table.remove(list,best)
            end
		end
		local kinds = packOf(inst, room, count, w * 7)
        if room.layout.grove then
            local packs={
                {"threehead_hound","winter_packlord","threehead_hound"},
                {"dark_elf_inquisitor","elder_basilisk","dragonkin_knight"},
                {"frost_giant","ice_elf_rimesinger","minotaur_champion","dragonkin_flamecaller"},
            }
            local pack=packs[w]
            for i=1,count do kinds[i]=pack[1+(i-1)%#pack] end
        end
		local high = room.layout.highSpawns or {}
		local h = 0
		for i = 1, (if inst.tower then count else math.min(count, #order)) do
			local at = order[1 + (i - 1) % #order]
			local d = kinds[i] and Monsters.DEFS[kinds[i]]
			if w == 1 and d and SUPPORT_BEH[d.beh] and h < #high then
				h += 1
				at = high[h]
			end
			local spawned = spawnInto(inst, room, at, kinds[i], { wave = w })
			if inst.tower and not spawned then room.failedWave = true end
		end
		room.wave = w
		room.waveSize = count
		if w == 1 then
			if not inst.tower then pickElites(inst, room) end
		else
			local c = room.layout.center
			fxTo(inst, "wave", { room = room.index, wave = w, waves = #room.waves, at = v3t(c) })
			-- (S-rank: the hall changes shape with it: server/HunterLive/DungeonShift)
			if room.layout.shift and D.shiftHands then
				pcall(Shift.wave, inst, room, D.shiftHands)
			end
			-- (a first Gate's come in by threes while its lesson is up: you see them, the plate counts them)
			if not inst.maiden then
				fxTo(inst, "story", { who = room.waveWho or string.format("Wave %d of %d", w, #room.waves), line = room.waveLine or (if w >= 3 then "And still more of them!" else "More of them pour in!"), tone = "danger" })
			end
		end
	end

	-- the camera has the boss for a moment: it and its pack are inert and can't be hurt (a
	-- ForceField no blow gets through, and its guard says so too), and its first move waits
	-- (mid = in the middle of a fight or at its end: the clock its anger runs on isn't started again)
	local function hold(inst: any, room: any, secs: number, midFight: boolean?)
		local untilT = os.clock() + secs
		for _, m in room.monsters or {} do
			m.inertUntil = untilT
			m.busyUntil = math.max(m.busyUntil or 0, untilT)
			m.cool = math.max(m.cool or 0, untilT + 0.4)
			m.filmUntil = untilT
			pcall(function()
				if not (m.model and m.model.Parent) then
					return -- (its body is gone already)
				end
				-- (it stops where it is: one that was on its way to somebody slid on through its own scene, a blow it had
				-- drawn back came in the middle of it, and its marked one lay under every pose it was given)
				local r = m.model.PrimaryPart
				if r and m.hum.Health > 0 and not r.Anchored then
					m.hum:MoveTo(r.CFrame.Position)
					local v = r.AssemblyLinearVelocity
					r.AssemblyLinearVelocity = Vector3.new(0, math.min(v.Y, 0), 0)
				end
				m.interruptAt = os.clock()
				if m.model:GetAttribute("Charging") == "blow" then
					m.model:SetAttribute("Charging", nil)
				end
				if m.model:GetAttribute("BossMotion") ~= "overture" then
					m.model:SetAttribute("BossImpact", nil)
				end
				local ff = Instance.new("ForceField")
				ff.Name = "Intro"
				ff.Visible = false
				ff.Parent = m.model
			end)
		end
		room.holdUntil = untilT
		if inst.boss then
			inst.boss.nextPattern = untilT + (if midFight then 1.2 else 2)
			inst.boss.startedAt = if midFight and inst.boss.startedAt then inst.boss.startedAt + secs else untilT
			if inst.boss.hurtAt then
				inst.boss.hurtAt += secs
			end
		end
		-- (and nothing at all can hurt a Hunter whose camera is on it)
		for _, player in standing(inst) do
			local w = L.walking[player]
			if w then
				w.introUntil = untilT + 0.6
				w.invulnUntil = math.max(w.invulnUntil or 0, w.introUntil)
			end
		end
		inst.intro = { room = room, untilT = untilT, votes = {}, midFight = midFight }
	end
	-- (it takes longer on somebody's screen than was thought: everything that waits goes on waiting. Never shorter.
	-- HunterLive/Beneath, whose films have to be built first, which takes one computer two seconds and another thirty)
	function D.holdOn(inst: any, untilT: number)
		local it = inst.intro
		if not it or it.over or inst.done or untilT <= it.untilT then
			return
		end
		local more, was = untilT - math.max(it.untilT, os.clock() - 1), it.untilT
		for _, m in it.room.monsters or {} do
			m.inertUntil = math.max(m.inertUntil or 0, untilT)
			m.filmUntil = math.max(m.filmUntil or 0, untilT)
			m.busyUntil = math.max(m.busyUntil or 0, untilT)
			m.cool = math.max(m.cool or 0, untilT + 0.4)
		end
		it.room.holdUntil = untilT
		if it.room.endUntil then
			it.room.endUntil = math.max(it.room.endUntil, untilT)
		end
		if inst.boss then
			inst.boss.nextPattern = math.max(inst.boss.nextPattern or 0, untilT + (if it.midFight then 1.2 else 2))
			inst.boss.startedAt = if it.midFight and inst.boss.startedAt then inst.boss.startedAt + more else untilT
		end
		for _, player in standing(inst) do
			local w = L.walking[player]
			if w and (w.introUntil or 0) >= was then
				w.introUntil = untilT + 0.6
				w.invulnUntil = math.max(w.invulnUntil or 0, w.introUntil)
			end
		end
		it.untilT = untilT
	end
	-- HOW IT COMES IN: its way, and how long it is held. A boss everyone here has met (on this life,
	-- by its id) only says its name.
	local function knows(inst: any, key: string): boolean
		local seen = true
		for _, player in standing(inst) do
			local ok, gw = pcall(function()
				local life = lifeOfPlayer(player)
				return life and HW.state(life)
			end)
			if ok and gw then
				gw.bossMet = gw.bossMet or {}
				if not gw.bossMet[key] then
					seen = false
					gw.bossMet[key] = true
				end
			else
				seen = false
			end
		end
		return seen
	end
	local function entrance(inst: any, id: string?, kind: string?, mid: boolean): (string, number, boolean)
		local way = Entrances.pick(id, kind, inst.theme, inst.id, mid)
		local seen = knows(inst, id or kind or "boss")
		return way, Entrances.seconds(way, seen, mid), seen
	end
	-- IT CHANGES: the fight stops for the scene (client/BossPhases), the same rules as its entrance.
	-- Returns how long it is held.
	local function phaseScene(inst: any, room: any, boss: any, line: string?): number
		local seen = knows(inst, string.format("%s#%d", tostring(boss.id or boss.kind), boss.phase))
		local own = Entrances.phaseSecs[boss.id or ""]
		seen = seen and not own
		local secs = own or (if seen then Entrances.PHASE_SEEN else Entrances.PHASE)
		hold(inst, room, secs, true)
		local root = boss.m.model.PrimaryPart
		cineTo(inst, { kind = "bossPhase", boss = boss.id, theme = inst.theme, seen = seen, at = if root then v3t(root.Position) else nil, score = boss.score, title = boss.name, line = line, phase = boss.phase, of = boss.phases, rank = inst.rank, monster = boss.kind, hold = secs, red = inst.kind == "red" or nil })
		return secs
	end
	-- THE LAST BLOW: whoever landed it, for everybody in the room (client/LastBlow). What is left of its
	-- pack stands still for it, nobody can be hurt, and the room is over when it is.
	local function lastBlow(inst: any, room: any, boss: any): number
		if boss.own then
			pcall(D.classTrial.measure.free, inst)
		end
		local by = boss.m.felledBy
		by = if by and inst.players[by] == "in" then by else nil
		local film = inst.storyDef and inst.storyDef.filmEnd
		if film then
			-- (the blow itself is seen first, then the film: server/HunterLive/Beneath)
			local blow = D.beneath.lastBlow(inst, boss, by)
			hold(inst, room, blow + film.most, true)
			room.endUntil = os.clock() + blow + film.most
			inst.filmedEnd = true
			task.delay(blow, function()
				D.beneath.film(inst, room, film)
			end)
			return blow + 0.3 -- (its body goes behind the black the film comes out of: whoever skips it doesn't find it standing there)
		end
		local seen = knows(inst, tostring(boss.id or boss.kind) .. "!")
		local secs = if seen then Entrances.FALL_SEEN else Entrances.FALL
		if secs > 0 then
			hold(inst, room, secs, true)
			room.endUntil = os.clock() + secs
			inst.filmedEnd = true
		end
		local root = boss.m.model.PrimaryPart
		cineTo(inst, { kind = "lastBlow", boss = boss.id, theme = inst.theme, seen = seen, at = if root then v3t(root.Position) else nil, score = boss.score, title = boss.name, killer = by and by.UserId or nil, who = if by then by.DisplayName else "The party", class = by and by.Character and by.Character:GetAttribute("Class") or nil, rank = inst.rank, monster = boss.kind, hold = if secs > 0 then secs else 1.5, red = inst.kind == "red" or nil })
		return secs
	end
	-- somebody would rather fight: more than half of those standing, and it is over for all of them
	function D.skipIntro(player: Player, encounter: any)
		local inst = byPlayer[player]
		local it = inst and inst.intro
		local now = os.clock()
		if not it or inst.done or inst.players[player] ~= "in" or now >= it.untilT - 0.5 or it.over or (encounter ~= nil and encounter ~= it.encounter) then
			return
		end
		it.votes[player] = true
		local all, yes = 0, 0
		for _, p in standing(inst) do
			all += 1
			yes += if it.votes[p] then 1 else 0
		end
		if yes * 2 <= all then
			cineTo(inst, { kind = "cineVote", encounter = it.encounter, votes = yes, of = math.floor(all / 2) + 1 })
			return
		end
		D.endIntro(inst)
	end
	-- (the scene is over for everybody: the fight goes on. Also HunterLive/Beneath, whose films say so themselves)
	function D.endIntro(inst: any)
		local it, now = inst.intro, os.clock()
		if not it or it.over or now >= it.untilT - 0.5 then
			return
		end
		it.over = true
		local free = now + 0.45
		for _, m in it.room.monsters or {} do
			m.inertUntil = free
			m.filmUntil = free
			if (m.busyUntil or 0) <= it.untilT then
				m.busyUntil = free
			end
			m.cool = math.min(m.cool or free, free + 0.4)
		end
		it.room.holdUntil = free
		if inst.boss then
			if it.midFight then
				inst.boss.startedAt = (inst.boss.startedAt or free) - math.max(0, it.untilT - free)
				if inst.boss.hurtAt then
					inst.boss.hurtAt -= math.max(0, it.untilT - free)
				end
				inst.boss.nextPattern = free + 1.2
			else
				inst.boss.nextPattern = free + 2
				inst.boss.startedAt = free
				for _, p in if L.rush then standing(inst) else {} do
					pcall(L.rush, p, Dungeon.TUNING.RUSH, 0.45 + Dungeon.TUNING.CHARGE)
				end
			end
		end
		if it.room.endUntil then
			it.room.endUntil = free
		end
		if inst.gameAt then
			inst.gameAt = free + 0.8
		end
		for _, p in standing(inst) do
			local w = L.walking[p]
			if w and w.introUntil and w.invulnUntil == w.introUntil then
				w.invulnUntil = free + 0.6
			end
		end
		it.untilT = free
		cineTo(inst, { kind = "cineEnd", encounter = it.encounter })
	end
	local function release(room: any)
		room.holdUntil = nil
		for _, m in room.monsters or {} do
			m.inertUntil = nil
			m.filmUntil = nil
			pcall(function()
				local ff = m.model:FindFirstChild("Intro")
				if ff then
					ff:Destroy()
				end
			end)
		end
	end

	-- the monster that stands for the place's mid-boss: the one Bosses.luau names, or the place's
	-- leader, or its toughest
	local function midKind(inst: any, def: any): string?
		if def and type(def.monster) == "string" and Monsters.DEFS[def.monster] then
			return def.monster
		end
		local best, score = nil, -1
		for _, k in inst.kinds or {} do
			local d = Monsters.DEFS[k]
			local s = (if d.beh == "leader" then 1e6 elseif d.role == "elite" then 5e5 else 0) + (d.hp or 0)
			if s > score then
				best, score = k, s
			end
		end
		return best
	end
	local function lookAt(room: any): { number }
		local near = room.layout.near or (room.layout.center + Vector3.new(0, 0, room.layout.size.Y / 2))
		return v3t(near + Vector3.new(0, 6, 0))
	end

	-- A MID-BOSS (B and up and some of C's, half way down a raid): a named elite of the place (Bosses.luau's
	-- mid_<theme>: its name, its title, its monster), half a boss, with a smaller pack and its
	-- own short introduction
	local function spawnMid(inst: any, room: any)
		local bosses = S.Content and S.Content.bosses
		local def = bosses and ((room.champion and bosses[room.champion]) or bosses["mid_" .. tostring(inst.theme)]) or nil
		local kind = midKind(inst, def)
		local at = room.layout.midSpot or room.layout.center
		if inst.kind=="double" and (not kind or not Monsters.DEFS[kind] or Monsters.DEFS[kind].rank~=6) then
            kind=if room.kind=="boss" then "hollow_king" else "minotaur_champion"
        end
        local m = spawnInto(inst, room, at, kind)
        if not m then
			return
		end
		local players = D.crewOf(inst, room) -- (as the room opened)
		local curve = (if inst.raid then CURVE_HP[inst.rank] else 1) * dangerHp(inst)
		local hallHp, hallDmg = D.hallOf(inst)
		local kindHp = m.hum.MaxHealth / curve / hallHp
		m.def.dmg /= hallDmg
		-- (like the boss: a guardian of this Gate, whatever body it wears. An A-rank's body in a C-rank Gate
		-- has a C-rank's Health and blows)
		local own = Monsters.DEFS[m.kind]
		if own and (own.rank or 0) > inst.rank and Monsters.RANK_HP then
			kindHp *= Monsters.RANK_HP[inst.rank] / Monsters.RANK_HP[own.rank]
			m.def.dmg *= Monsters.RANK_DMG[inst.rank] / Monsters.RANK_DMG[own.rank]
		end
		local floorHp = (Monsters.RANK_HP and Monsters.RANK_HP[inst.rank] or kindHp) * 1.4
		local hp = math.max(kindHp, floorHp) * curve * MID_HP * D.raised(m, "elite") * Scaling.bossParty(players) / raidScale(inst, if inst.raid then room else {crew=1})
		m.hum.MaxHealth = hp
		m.hum.Health = hp
		local floorDmg = (Monsters.RANK_DMG and Monsters.RANK_DMG[inst.rank] or m.def.dmg) * 1.2 * (if inst.raid then CURVE_DMG[inst.rank] else 1) * dangerDmg(inst)
		m.def.dmg = math.max(m.def.dmg, floorDmg) * MID_DMG
		do
			local eh, ed = D.easing(m.ease, inst.rank, true)
			m.hum.MaxHealth *= eh
			m.hum.Health = m.hum.MaxHealth
			m.def.dmg *= ed
			hp = m.hum.MaxHealth
		end
		m.def.reach = (m.def.reach or 6) * 1.3
		m.mid = true
		local scale = (def and tonumber(def.scale)) or MID_SCALE
		pcall(function()
			m.model:ScaleTo(scale)
		end)
		m.bulk = (m.def.size or 1) * (1 + (scale - 1) * 0.6) -- (how big it is to a blade: a boss's body is scaled up)
		m.model:SetAttribute("Size", m.bulk)
		dressBoss(m.model, room.champion or ("mid_" .. tostring(inst.theme)), inst.rank, true) -- [BossLooks hook]
		m.baseHip = m.hum.HipHeight -- (a dive climbs back to where THIS body stands)
		require(script.Parent.Footing).arm(m)
		local name = (def and def.name) or "The Keeper"
		local title = (def and def.title) or "It holds the middle of the Gate"
		-- (the camera finds a boss by these: Boss, and its monster Kind)
		m.model:SetAttribute("Boss", true)
		m.model:SetAttribute("Kind", kind)
		m.model:SetAttribute("MidBoss", true)
		m.model:SetAttribute("BossName", name)
		pcall(function()
			local hl = Instance.new("Highlight")
			hl.Name = "EliteGlow"
			hl.FillColor = Color3.fromRGB(255, 200, 90)
			hl.OutlineColor = Color3.fromRGB(255, 200, 90)
			hl.FillTransparency = 0.85
			hl.OutlineTransparency = 0.05
			hl.DepthMode = Enum.HighlightDepthMode.Occluded
			hl.Parent = m.model
		end)
		inst.boss = { m = m, def = def, name = name, score=require(script.Parent.EncounterScore).bind(m.model,room.champion or ("mid_"..tostring(inst.theme)),inst.theme,inst.rank,def and def.moves and def.moves[1] and def.moves[1].name), title = title, phase = 1, phases = 2, nextPattern = os.clock() + 5, maxHp = math.floor(hp), mid = true, room = room.index, kind = kind }
		if BossMind then
			inst.boss.mind = BossMind.new(inst.boss, m.def.family, inst.rank)
			m.mind = inst.boss.mind
		end
		D.mids.arm(m) -- (Tollbelly and Votive bring their own: server/HunterLive/CarnivalMids)
		local id = room.champion or ("mid_" .. tostring(inst.theme))
		local way, secs, seen = entrance(inst, id, kind, true)
		hold(inst, room, secs)
		local root = m.model.PrimaryPart
		cineTo(inst, { kind = "midBoss", boss = id, theme = inst.theme, staging = way, seen = seen, at = v3t(if root then root.Position else at), look = lookAt(room), score=inst.boss.score, title = name, sub = title, rank = inst.rank, monster = kind, scale = scale, hold = secs, red = inst.kind == "red" or nil })
	end

	D.spawnMid = spawnMid -- (tests/scale_fixed_check)

	-- THE BOSS: the stage's boss as a monster (far tougher than its pack, blows marked on the
	-- floor before they land), a walked raid's with more phases the higher the rank
	local function spawnBoss(inst: any, room: any)
		local story = storyOf(inst)
		local def = Battle.def(sim, room.bossId)
		local kind, scale = bossKind(room.bossId, inst.rank)
		if story and type(story.bossKind) == "string" and Monsters.DEFS[story.bossKind] then
			kind, scale = story.bossKind, tonumber(story.bossScale) or scale
		end
		local at = room.layout.bossSpot or room.layout.center
		if inst.kind=="double" and (not kind or not Monsters.DEFS[kind] or Monsters.DEFS[kind].rank~=6) then
            kind=if room.kind=="boss" then "hollow_king" else "minotaur_champion"
        end
        local m = spawnInto(inst, room, at, kind, if inst.storyDef then D.classTrial.body(inst, at) else nil)
        if not m then
			return
		end
		local players = D.crewOf(inst, room) -- (as the room opened)
		-- WHAT MAKES IT A BOSS COMES FIRST: its Health, its blows, its phases, and inst.boss. How it and
		-- its arena look comes after, each on its own (dress), so nothing that only decorates can ever
		-- leave a boss with an ordinary monster's Health.
		m.boss = true
		local foe=inst.foe or {}
		m.pierce = tonumber(foe.pierce)
		local hpScale=Scaling.bossParty(players)*D.raised(m,"boss")*math.min(foe.bossHp or 1, if m.setFor then Scaling.SET.foe else math.huge)
		if inst.raid and not story and players>=2 then
			-- Remove the pack HP multiplier already applied by spawnInto.
			hpScale/=(raidScale(inst,room))
		end
		do -- (and the halls' own share: Scaling.HALL is for the pack)
			local hallHp, hallDmg = D.hallOf(inst)
			hpScale /= hallHp
			m.def.dmg /= hallDmg
		end
		-- (a boss is a boss of this Gate, whatever body it wears: a B-rank Gate's isn't softer for being
		-- a C-rank's chief. Its kind's own size counts, between Scaling.BOSS.kind's two ends)
		local own=Monsters.DEFS[m.kind]
		if own then
			local share=own.hp/Monsters.RANK_HP[own.rank]
			hpScale*=math.clamp(share,Scaling.BOSS.kind[1],Scaling.BOSS.kind[2])*Monsters.RANK_HP[inst.rank]/own.hp
			m.def.dmg*=math.clamp(own.dmg/Monsters.RANK_DMG[own.rank],1.1,1.4)*Monsters.RANK_DMG[inst.rank]/own.dmg
		end
		local drill=type(inst.story)=="string" and string.sub(inst.story,1,9)=="practice_"
		local hp=m.hum.MaxHealth*BOSS_HP[inst.rank]*(if inst.raid then 1 elseif drill then Scaling.BOSS.practice else Scaling.BOSS.story)*hpScale
		m.hum.MaxHealth = hp
		m.hum.Health = hp
		if D.cunningOf(inst) then -- (Extreme: it kills by what it does, server/HunterLive/BossCunning)
			hp *= D.Cunning.HP
			m.def.dmg *= D.Cunning.PLAIN[inst.rank]
			m.hum.MaxHealth, m.hum.Health = hp, hp
		end
		m.def.dmg *= BOSS_DMG[inst.rank]*(foe.bossDmg or 1)*((foe.bossTilt or {})[inst.rank] or 1)*(if drill then Scaling.BOSS.practiceDmg else 1)
		m.def.reach = (m.def.reach or 6) * 1.5
		pcall(function()
			m.model:ScaleTo(scale)
		end)
		m.bulk = (m.def.size or 1) * (1 + (scale - 1) * 0.6) -- (how big it is to a blade: a boss's body is scaled up)
		m.model:SetAttribute("Size", m.bulk)
		if not (inst.storyDef and inst.storyDef.hunter) then dressBoss(m.model, room.bossId, inst.rank, false) end -- [BossLooks hook] (a rival wears their own)
		m.baseHip = m.hum.HipHeight
		require(script.Parent.Footing).arm(m)
		local name = (story and story.bossName) or (def and def.name) or "The boss"
		local title = (story and story.bossTitle) or (def and def.title)
		m.model:SetAttribute("Boss", true)
		m.model:SetAttribute("Kind", kind)
		m.model:SetAttribute("BossName", name)
		local phases = math.max(2, 1 + #((def and def.phases) or {}))
		if inst.raid then
			phases = if inst.maiden then Dungeon.First.PHASES else math.max(phases, BOSS_PHASES[inst.rank])
		end
		if m.ease then
			-- (a Gate's own boss has just these; a story's no more of them than it had)
			local most = m.ease.phases[inst.rank]
			phases = if inst.raid and not inst.maiden and not story then most else math.min(phases, most)
		end
		if inst.raid and not story then
			phases = math.min(phases, Dungeon.First.PHASES_THEN[inst.nth or 0] or phases)
		end
		-- ENCHANTED, a RAID BOSS, the Double Dungeon's (walked raids; never a story's or practice's)
		local enchanted, raidBoss = false, false
		if inst.raid and not story and not inst.maiden then
			-- (a raid boss only for two or more: alone it would be a wall nobody was told about)
			raidBoss = inst.forceRaidBoss == true or (inst.forceRaidBoss == nil and players >= 2 and math.random() < (RAID_BOSS.chance[inst.rank] or 0))
			enchanted = inst.forceEnchanted == true or (inst.forceEnchanted == nil and math.random() < (ENCHANTED.chance[inst.rank] or 0))
		end
		do -- (Easy, Medium and Hard: Scaling.EASE)
			local eh, ed = D.easing(m.ease, inst.rank, false, raidBoss)
			m.hum.MaxHealth *= eh
			m.hum.Health = m.hum.MaxHealth
			m.def.dmg *= ed
		end
		if inst.maiden then
			m.hum.MaxHealth *= Dungeon.First.BOSS_HP
			m.hum.Health = m.hum.MaxHealth
		end
		if inst.powers then
			-- (Hard and Extreme answer the powers picked on the way; a deal may want it bigger)
			m.hum.MaxHealth *= L.powers.bossHp(inst)
			m.hum.Health = m.hum.MaxHealth
		end
		if inst.kind == "double" then
			m.hum.MaxHealth *= DOUBLE_HARD.bossHp
			m.hum.Health = m.hum.MaxHealth
			phases += 1
		end
		if raidBoss then
			m.raidBoss = true
			m.raidTake = RAID_BOSS.take[1]
			m.hum.MaxHealth *= RAID_BOSS.hp
			m.hum.Health = m.hum.MaxHealth
			phases += 1
			title = "RAID BOSS · too strong to face alone"
			m.model:SetAttribute("RaidBoss", true)
		end
		if enchanted then
			m.hum.MaxHealth *= ENCHANTED.hp
			m.hum.Health = m.hum.MaxHealth
			m.def.dmg *= ENCHANTED.dmg
			name = if string.sub(name, 1, 4) == "The " then "The Enchanted " .. string.sub(name, 5) else "Enchanted " .. name
			title = (if raidBoss then "RAID BOSS · " else "") .. "ENCHANTED · it drops rarer things"
			m.model:SetAttribute("Enchanted", true)
			m.model:SetAttribute("BossName", name)
			pcall(function()
				local hl = Instance.new("Highlight")
				hl.Name = "Enchanted"
				hl.FillColor = Color3.fromRGB(190, 120, 255)
				hl.FillTransparency = 0.85
				hl.OutlineColor = Color3.fromRGB(190, 130, 250)
				hl.OutlineTransparency = 0.3
				hl.DepthMode = Enum.HighlightDepthMode.Occluded
				hl.Parent = m.model
			end)
		end
		if def and def.own then
			phases = 1 + #(def.phases or {}) -- (one that runs itself: server/HunterLive/Measure)
		end
		inst.boss = { own = def and def.own, m = m, def = def, id = room.bossId, name = name, title = title, phase = 1, phases = phases, nextPattern = os.clock() + 6, maxHp = math.floor(m.hum.MaxHealth), room = room.index, kind = kind,
			enchanted = enchanted or nil, raidBoss = raidBoss or nil, startedAt = os.clock() }
		if BossMind then
			inst.boss.mind = BossMind.new(inst.boss, m.def.family, inst.rank)
			m.mind = inst.boss.mind
		end
		if D.classTrial.measure and D.classTrial.measure.owns(inst.boss) then
			-- (it runs itself: no rage of everybody's, no weak point, no warning of either)
			inst.boss.enraged, inst.boss.warned, inst.newsEvery = true, true, math.huge
			m.top = true -- (Scaling.BOSS_BITE)
			local okO, whyO = pcall(D.classTrial.measure.boss, inst, room, inst.boss)
			if not okO then
				warn("[Dungeon] a boss of the Measure: " .. tostring(whyO))
			end
		end
		-- (hurt already, by whoever drove it off on the way: DungeonGoals' "stalker")
		local cut = (if D.goals then D.goals.bossCut(inst) else 0) + (inst.secretCut or 0) -- (or named: DungeonSecrets)
		if cut > 0 then
			m.hum.Health = m.hum.MaxHealth * (1 - cut)
		end
		-- (its fall is filmed: client/LastBlow, client/MonsterAnim. And how it comes in, and for how long
		-- the fight waits: the table client/BossStagings films from. No scene is worth a boss that fails)
		m.model:SetAttribute("FilmedEnd", true)
		-- (one found asleep makes no entrance: its name, quietly, and its way in is kept for next time)
		local asleep = (inst.mood and inst.mood.sleeps ~= nil) or nil
		local way, secs, seen = "dark", if asleep then Entrances.SEEN else 3, asleep or false
		if not asleep then
			dress("its way in", function()
				way, secs, seen = entrance(inst, room.bossId, kind, false)
			end)
		end
		if inst.storyDef then
			way = inst.storyDef.way or way -- (a person doesn't come in the way the card's monster would)
			secs = math.min(secs, 3) -- (a class trial's keeper, or a crown's: you came for the fight, and may come three times)
		end
		local film = inst.storyDef and inst.storyDef.film -- (THE SYSTEM's way in: server/HunterLive/Beneath, client/Films)
		hold(inst, room, if not film then secs elseif inst.noFilm then 1.5 else film.most) -- (noFilm: the mod menu, straight into the fight)
		if inst.mood and D.turns then
			pcall(D.turns.boss, inst, room, inst.boss, os.clock() + secs) -- (how it is found this time)
		end
		dress("the boss's music", function()
			inst.boss.score = require(script.Parent.EncounterScore).bind(m.model, room.bossId, inst.theme, inst.rank, def and def.moves and def.moves[1] and def.moves[1].name)
		end)
		dress("the arena's lights", function()
                local floor=room.layout.floorY
                if floor then
                    local hues={Color3.fromRGB(105,185,255),Color3.fromRGB(238,153,98),Color3.fromRGB(158,130,255),Color3.fromRGB(76,214,177)}
                    local hue=hues[(inst.id+inst.rank)%#hues+1]
                    for i=-1,1 do
                        local anchor=Instance.new("Part")
                        anchor.Name="ArenaLight" anchor.Anchored=true anchor.CanCollide=false anchor.CanTouch=false anchor.CanQuery=false anchor.Transparency=1
                        anchor.Position=Vector3.new(at.X+i*24,floor+15,at.Z+(if i==0 then 12 else -6))
                        local light=Instance.new("PointLight",anchor)
                        light.Range=44 light.Brightness=if i==0 then 1.55 else 1.1
                        light.Color=if i==0 then Color3.fromRGB(241,238,233) else hue
                        anchor.Parent=inst.layout.model or m.model.Parent
                        m.model.Destroying:Once(function() anchor:Destroy() end)
                    end
                end
		end)
		local root = m.model.PrimaryPart
		if film then
			if not inst.noFilm then
				D.beneath.film(inst, room, film)
			end
			return
		end
		cineTo(inst, { kind = "bossIntro", boss = room.bossId, theme = inst.theme, staging = way, seen = seen, asleep = asleep, at = v3t(if root then root.Position else at), look = lookAt(room), score=inst.boss.score, title = name, sub = title, rank = inst.rank, monster = kind, scale = scale, hold = secs, red = inst.kind == "red" or nil })
	end
	D.spawnBoss = spawnBoss

	-- what comes out when a room wakes, for so many Hunters: its waves, its traps, its event (a
	-- room of the chain, or the other side of a fork a split party took: GOING IN TOGETHER)
	local function fill(inst: any, room: any, players: number)
		room.state = "active"
		room.wokeAt = os.clock()
		room.monsters = {}
		room.total = 0
		if inst.tower then
			room.limit = inst.tower.limit
			room.waves = Tower.waves(inst, players)
			startWave(inst, room, 1, room.waves[1])
			return
		end
		if inst.storyDef and D.classTrial.fill(inst, room, players) then
			setTraps(inst, room)
			return
		end
		local story = storyOf(inst)
		local sroom = story and story.rooms and story.rooms[room.index]
		local spawns = room.layout.spawns or {}
		local n = math.min(#spawns, (if inst.raid then PACK else PACK_STORY)[inst.rank] + (if inst.raid then 4 else 2) * (players - 1) + math.floor(twist(inst, "pack", 0)))
		if room.kind == "boss" then
			n = math.max(2, math.floor(n * 0.4))
		end
		if type(sroom) == "table" and tonumber(sroom.count) then
			n = math.clamp(math.floor(tonumber(sroom.count) :: number), 1, math.max(1, #spawns))
		end
		-- (a class trial: a test of one Hunter, not a horde)
		if inst.trial then
			local cap = Dungeon.TUNING.TRIAL_PACK[math.clamp(math.floor(tonumber(inst.trial.tier) or 1), 1, 3)] + 2 * (players - 1)
			n = math.min(n, if room.kind == "boss" then math.max(2, math.floor(cap * 0.4)) else cap)
		end
		-- the waves: a walked raid's halls have WAVES of them; a trap corridor, a collapsing hall
		-- and a mid-boss's room one smaller one; a vault its keepers; a quiet room none
		room.waves = { n }
		if inst.raid and room.kind == "halls" then
			local ev = room.event
			if room.mid or ev == "corridor" or ev == "collapse" then
				room.waves = { math.max(2, math.floor(n * 0.6 + 0.5)) }
			elseif ev == "gauntlet" then
				-- (a run: a few of them on your heels, no more)
				room.waves = { math.max(2, math.floor(n * 0.35 + 0.5)) }
			elseif ev == "vault" or ev == "rest" or ev == "quiet" or ev == "rules" then
				room.waves = {}
			elseif ev == "ride" and D.ride then
				room.waves = D.ride.waves(n) -- (they come aboard one lot after the other)
			else
				-- Reinforce ordinary raids without changing story counts or trials.
                if not story and not inst.trial and n>0 then
                    local bonus=math.min(6,1+math.floor(inst.rank/2)+math.floor(players/2))
                    local opening=math.min(#spawns-n,math.ceil(bonus*.5))
                    n+=opening room.waves[1]=n
                    room.reinforce=bonus-opening
                end
                -- Overflow arrives later instead of stacking enemies on one spawn.
				if players>1 and n==#spawns and n>0 and not story and not inst.trial then
					local extra=math.min(n,math.max(0,PACK[inst.rank]+3*(players-1)+math.floor(twist(inst,"pack",0))-n))
					if extra>0 then table.insert(room.waves,extra) end
				end
				for k = 2, #WAVES[inst.rank] do
					local wave=math.max(2,math.floor(n*WAVES[inst.rank][k]+.5))
                    table.insert(room.waves,math.min(#spawns,wave+(if k==2 then room.reinforce or 0 else 0)))
				end
			end
		end
		if room.layout.grove then
            room.waves={math.min(n,4+players),math.min(n,5+players),math.min(n,6+players)}
        end
        if room.event == "surge" then
            room.surge = true
		end
		if inst.maiden then
			room.waves = Dungeon.First.waves(room, players) or room.waves -- (the first Gate of a life)
		end
		if room.layout.fork and room.layout.fork.calm then
			-- (a fork's easy way: as its board says)
			for i, w in room.waves or {} do
				room.waves[i] = math.max(2, math.floor(w * Builder.Forks.FEWER + 0.5))
			end
		end
		if inst.way and D.ways then
			D.ways.few(inst, room)
		end
		if inst.dare and D.early then
			D.early.waves(inst, room)
		end
		if room.fewer and room.waves and room.waves[1] then
			room.waves[1] = math.max(2, math.floor(room.waves[1] * room.fewer + 0.5)) -- (DungeonSecrets: the drawing)
		end
		if inst.powers and L.powers.foes(inst) > 1 then
			for i, w in room.waves do
				room.waves[i] = math.ceil(w * L.powers.foes(inst)) -- (Full House)
			end
		end
		if room.kind == "boss" and room.bossId and (Battle.def(sim, room.bossId) or {}).alone then
			room.waves = {} -- (one whose fight is all its own, the Night Carnival's host: nobody else in the room)
		end
		if room.task and D.goals then
			D.goals.fill(inst, room, n)
		end
		if room.waves[1] and room.event ~= "ambush" then
			startWave(inst, room, 1, room.waves[1])
		end
		setTraps(inst, room)
		startEvent(inst, room)
		if room.task and D.goals then
			D.goals.wake(inst, room, os.clock())
		end
		if room.turn and D.turns then
			D.turns.wake(inst, room, os.clock())
		end
		if D.early and inst.raid then
			local okE, errE = pcall(D.early.wake, inst, room)
			if not okE then
				warn("[Dungeon] the dare, in a hall: " .. tostring(errE))
			end
		end
		if D.coins then
			pcall(D.coins.wake, inst, room)
		end
		if inst.school then
			local okA, errA = pcall(D.school.wake, inst, room)
			if not okA then
				warn("[Dungeon] what school wanted, in a hall: " .. tostring(errA))
			end
		end
		if inst.way and D.ways then
			local okW, errW = pcall(D.ways.wake, inst, room, os.clock())
			if not okW then
				warn("[Dungeon] the way on, in a hall: " .. tostring(errW))
			end
		end
		if D.last then
			local okL, errL = pcall(D.last.wake, inst, room, os.clock())
			if not okL then
				warn("[Dungeon] what hangs over the hall: " .. tostring(errL))
			end
		end
	end
	G.fill = fill

	-- a room's monsters come out
	local function wake(inst: any, index: number)
		local room = inst.rooms[index]
		if not room or room.state ~= "wait" then
			return
		end
		inst.at = index
		if L.rush then
			for _, player in standing(inst) do
				pcall(L.rush, player, 1, 0) -- (the run is over: something is awake)
			end
		end
		syncStage(inst, room)
		fill(inst, room, playersIn(inst))
		local story = storyOf(inst)
		if room.mid then
			spawnMid(inst, room)
		end
		if room.kind == "boss" and room.bossId and not D.gotAway.takes(inst, room) then
			spawnBoss(inst, room)
			D.rules.begin(inst, room) -- (what it has that no other boss does: BossRules)
			if inst.storyDef then
				D.classTrial.boss(inst)
			end
			inst.state = "boss"
			if D.beneath then
				pcall(D.beneath.way.boss, inst)
			end
			for _, player in if L.rush then standing(inst) else {} do
				pcall(L.rush, player, Dungeon.TUNING.RUSH, math.max(0, (room.holdUntil or 0) - os.clock()) + Dungeon.TUNING.CHARGE)
			end
		else
			inst.state = if inst.ga then "boss" else "fight"
		end
		-- (a drop that is meant is said the first time a life meets one)
		do
			local id = if room.layout.islands then "islands" elseif room.layout.pits then "pits" elseif inst.layoutKind == "shaft" and index == 1 then "shaft" else nil
			for player in if id then inst.lifeRefs or {} else {} do
				D.once(inst, player, id, Dungeon.Fall.LINES[id])
			end
		end
		if inst.maiden then
			local line = Dungeon.First.line(room)
			if line then
				fxTo(inst, "story", { who = "", line = line, tone = "info" })
			end
		elseif index == 1 and inst.goal and inst.goal.id ~= "clear" then
			fxTo(inst, "story", { who = inst.goal.name, line = inst.goal.card, tone = "info" })
		end
		tell(inst)
		if story and story.beats then
			sayLines(inst, if room.kind == "boss" and story.beats.boss then story.beats.boss else story.beats.room and story.beats.room[index])
		end
	end

	-- a blow that is coming: marked on the floor, then it lands on whoever is still in it
	-- ── FALLING ROCK: a real stone from the roof. A dark shadow grows on the floor where it will
	-- land (the warning), the stone drops in the last moment, lands as rubble and is gone a few
	-- seconds later (or with the Gate: it hangs under the dungeon's model). Its harm is the
	-- telegraph's, at the same moment. Parts: "RockShadow", "FallingRock" (never solid: the rubble
	-- can't block a way through or a spawn).
	local ROCK_FALL = 0.45 -- (seconds from the roof to the floor)
	local ROCK_STAYS = 3 -- (seconds the rubble lies there before it fades)
	D.ROCK_FALL, D.ROCK_STAYS = ROCK_FALL, ROCK_STAYS
	local function tweenTo(part: Instance, time: number, props: { [string]: any }, accel: boolean?)
		local ok = pcall(function()
			local info = TweenInfo.new(time, if accel then Enum.EasingStyle.Quad else Enum.EasingStyle.Linear, Enum.EasingDirection.In)
			game:GetService("TweenService"):Create(part, info, props):Play()
		end)
		if not ok then
			for k, v in props do
				(part :: any)[k] = v
			end
		end
	end
	local function dropRock(inst: any, at: Vector3, radius: number, after: number, roofY: number?)
		local model = inst.layout and inst.layout.model
		if not model or not model.Parent then
			return
		end
		local size = math.clamp(radius * 0.9, 3, 14)
		local top = roofY or (at.Y + 40)
		local shadow = Instance.new("Part")
		shadow.Name = "RockShadow"
		shadow.Anchored, shadow.CanCollide, shadow.CanQuery, shadow.CanTouch, shadow.CastShadow = true, false, false, false, false
		shadow.Shape = Enum.PartType.Cylinder
		shadow.Material = Enum.Material.SmoothPlastic
		shadow.Color = Color3.fromRGB(12, 10, 10)
		shadow.Transparency = 0.75
		shadow.Size = Vector3.new(0.2, radius * 0.6, radius * 0.6)
		shadow.CFrame = CFrame.new(at + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
		shadow.Parent = model
		tweenTo(shadow, math.max(0.1, after), { Size = Vector3.new(0.2, radius * 2, radius * 2), Transparency = 0.35 })
		local rock = Instance.new("Part")
		rock.Name = "FallingRock"
		rock.Anchored, rock.CanCollide, rock.CanQuery, rock.CanTouch = true, false, false, false
		rock.Material = Enum.Material.Slate
		rock.Color = Color3.fromRGB(96, 88, 80)
		rock.Size = Vector3.new(size, size * 0.8, size * 1.1)
		local spin = CFrame.Angles(math.random() * 3, math.random() * 3, math.random() * 3)
		local land = CFrame.new(at + Vector3.new(0, size * 0.3, 0)) * spin
		rock.CFrame = CFrame.new(at.X, top - size / 2, at.Z) * spin
		rock.Transparency = 1
		-- (one box of slate was a plain block: broken pieces stand out of it at every side)
		local lumps = {}
		for i, l in { { 0.3, 0.16, 0.12, 0.78, 0.84, 0.72 }, { -0.28, -0.1, 0.24, 0.7, 0.9, 0.66 }, { 0.06, 0.2, -0.3, 0.84, 0.7, 0.62 }, { -0.12, -0.24, -0.2, 0.8, 0.66, 0.8 } } do
			local p = rock:Clone()
			p.Name = "RockLump"
			p.Color = rock.Color:Lerp(if i % 2 == 0 then Color3.fromRGB(62, 57, 54) else Color3.fromRGB(128, 118, 106), 0.4)
			p.Size = Vector3.new(size * l[4], size * 0.8 * l[5], size * 1.1 * l[6])
			local off = CFrame.new(size * l[1], size * l[2], size * l[3]) * CFrame.Angles(i * 1.9, i * 2.7, i * 1.3)
			p.CFrame = rock.CFrame * off
			p.Parent = rock
			lumps[p] = off
		end
		local function each(fn: (BasePart, CFrame) -> ())
			fn(rock, CFrame.identity)
			for p, off in lumps do
				fn(p, off)
			end
		end
		-- (it lies right where you stood: it is seen through while it is before your eyes, client/MonsterAnim)
		pcall(function()
			game:GetService("CollectionService"):AddTag(rock, "SeeThrough")
		end)
		rock.Parent = model
		task.delay(math.max(0, after - ROCK_FALL), function()
			if rock.Parent then
				each(function(p, off)
					p.Transparency = 0
					tweenTo(p, math.min(ROCK_FALL, after), { CFrame = land * off }, true)
				end)
			end
		end)
		task.delay(after, function()
			if shadow.Parent then
				shadow:Destroy()
			end
			if rock.Parent then
				each(function(p, off)
					p.CFrame = land * off
				end)
				task.delay(ROCK_STAYS, function()
					if rock.Parent then
						each(function(p)
							tweenTo(p, 0.8, { Transparency = 1 })
						end)
						task.delay(0.9, function()
							if rock.Parent then
								rock:Destroy()
							end
						end)
					end
				end)
			end
		end)
	end
	D.dropRock = dropRock

	-- is a point inside a telegraph's marked ground?
	local function insideTele(shape: string, at: Vector3, opts: any, p: Vector3): boolean
		local off = Vector3.new(p.X - at.X, 0, p.Z - at.Z)
		if shape == "circle" then
			return off.Magnitude <= opts.radius
		elseif shape == "ring" then
			return off.Magnitude <= opts.radius and off.Magnitude >= (opts.inner or 0)
		elseif shape == "line" then
			local along = off:Dot(opts.dir)
			local across = (off - opts.dir * along).Magnitude
			return along >= 0 and along <= opts.length and across <= opts.width / 2
		elseif shape == "cone" then
			return off.Magnitude <= opts.radius and (off.Magnitude < 2 or off.Unit:Dot(opts.dir) >= math.cos(math.rad((opts.angle or 60) / 2)))
		end
		return false
	end
	-- (server/HunterLive/Allies) the way out of marked ground for an NPC Hunter standing in it
	function D.dangerAt(instId: any, p: Vector3): Vector3?
		local inst = instances[instId]
		if not inst or not inst.teles then
			return nil
		end
		for _, t in inst.teles do
			if insideTele(t.shape, t.at, t.opts, p) then
				local away = Vector3.new(p.X - t.at.X, 0, p.Z - t.at.Z)
				if t.shape == "ring" and away.Magnitude < (t.opts.radius + (t.opts.inner or 0)) / 2 then
					return if away.Magnitude > 0.1 then -away.Unit else Vector3.new(1, 0, 0)
				end
				if t.shape == "line" and t.opts.dir then
					local side = Vector3.new(-t.opts.dir.Z, 0, t.opts.dir.X)
					return if away:Dot(side) >= 0 then side else -side
				end
				return if away.Magnitude > 0.1 then away.Unit else Vector3.new(1, 0, 0)
			end
		end
		return nil
	end
	-- up on a room's ledge (its floor is above the marks)
	function D.onHigh(inst: any, p: Vector3): boolean
		local room = inst.rooms and inst.rooms[inst.at]
		local L = room and room.layout and room.layout.ledge
		return L ~= nil and p.X >= L.x0 - 1 and p.X <= L.x1 + 1 and p.Z >= L.z0 - 1 and p.Z <= L.z1 + 1 and p.Y > L.y + 1.2
	end
	function D.atMost(player: Player, blow: number, most: number): number
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		return if h then math.min(blow, h.MaxHealth * most, h.Health * 0.9) else blow
	end
	local function telegraph(inst: any, shape: string, at: Vector3, opts: any, after: number, dmg: number, m: any)
		-- (the rest of a string its change or its fall broke off: nothing is marked while a scene runs)
		if (opts.source or "boss") == "boss" and inst.intro and os.clock() < inst.intro.untilT - 0.2 then
			return
		end
		-- (a line or a cone somebody marked without saying which way: the way they face. It would hit nobody, and break)
		if (shape == "line" or shape == "cone") and typeof(opts.dir) ~= "Vector3" then
			local root = m and m.model and m.model.PrimaryPart
			local look = if root then root.CFrame.LookVector else Vector3.new(0, 0, -1)
			opts.dir = if Vector3.new(look.X, 0, look.Z).Magnitude > 0.1 then Vector3.new(look.X, 0, look.Z).Unit else Vector3.new(0, 0, -1)
			warn(string.format("[Dungeon] a %s marked with no way to go: %s, %s", shape, tostring(opts.motion or opts.source or "a blow"), tostring(m and m.kind)))
		end
		teleId += 1
		local id = teleId
		inst.teles = inst.teles or {}
		inst.teles[id] = { shape = shape, at = at, opts = opts, m = m }
		local msg = { id = id, shape = shape, at = { at.X, at.Y, at.Z }, time = after, source = opts.source or "boss", radius = opts.radius, length = opts.length, width = opts.width, angle = opts.angle, inner = opts.inner, motion = opts.motion }
		if opts.dir then
			msg.dir = { opts.dir.X, opts.dir.Y, opts.dir.Z }
		end
		msg.own = opts.own -- (a boss that draws its marks its own way: client/MeasureLook)
		fxTo(inst, "telegraph", msg)
		task.delay(after, function()
			-- (hushed by an heir: what it was about to do doesn't come. HunterLive/AuthorityArts)
			if inst.done or not instances[inst.id] or (m and (hpOf(m) <= 0 or (m.hushedUntil or 0) > os.clock())) then
				if inst.teles then
					inst.teles[id] = nil
				end
				fxTo(inst, "telegraphEnd", { id = id, hit = false })
				return
			end
			local hitAny = false
			for _, player in standing(inst) do
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root then
					local off = Vector3.new(root.Position.X - at.X, 0, root.Position.Z - at.Z)
					local inside = false
					if (opts.source == "hazard" or shape == "ring") and D.onHigh(inst, root.Position) then
						-- (a wave along the floor, and what the floor itself does, pass under the high ground)
					elseif shape == "circle" then
						inside = off.Magnitude <= opts.radius
					elseif shape == "ring" then
						inside = off.Magnitude <= opts.radius and off.Magnitude >= (opts.inner or 0)
					elseif shape == "line" then
						local along = off:Dot(opts.dir)
						local across = (off - opts.dir * along).Magnitude
						inside = along >= 0 and along <= opts.length and across <= opts.width / 2
					elseif shape == "cone" then
						inside = off.Magnitude <= opts.radius and (off.Magnitude < 2 or off.Unit:Dot(opts.dir) >= math.cos(math.rad((opts.angle or 60) / 2)))
					end
					if inside and opts.cover and BossMind and BossMind.covered(opts.from or at, root.Position, opts.cover) then
						inside = false -- (behind a pillar)
					end
					if inside and not (opts.struck and opts.struck[player]) then
                        if opts.struck then opts.struck[player]=true end
						hitAny = true
						-- (a blow that breaks still ends its mark: nothing is left on the floor. `bite`: one of
						-- a killing string, worth `share` blows and capped at that much of anybody's Health)
						if m and opts.bite then
							m.bite = opts.bite
						end
						-- (most: a set piece takes no more than that share of anybody's Health, and never the last of it)
						local blow = dmg * (opts.share or 1)
						if opts.most then
							blow = D.atMost(player, blow, opts.most)
						end
						local okStrike, took = pcall(L.strikePlayer, m, player, blow)
						if m then
							m.bite = nil
						end
						if opts.bite and took == 0 then
							opts.struck[player] = nil -- (slipped or turned: the next one still counts)
						end
						if not okStrike then
							warn("[Dungeon] a marked blow failed: " .. tostring(took))
							took = nil
						end
						-- (a hazard leaves what it leaves: a burn, a chill, poison...)
						if opts.status and type(took) == "number" and took > 0 then
							local St = S.HunterLive and S.HunterLive.status
							if St and St.apply then
								pcall(St.apply, player, opts.status, took)
							end
						end
					end
				end
			end
			-- (and on the raid's NPC party standing in it: server/HunterLive/Allies; and on the raised)
			for _, r in Npcs.beside(inst) do
				local rr = r.model and r.model.Parent and r.model.PrimaryPart
				if rr and r.hum.Health > 0 and not r.knocked and insideTele(shape, at, opts, rr.Position) and Npcs.hurtAlly
				and not (opts.cover and BossMind and BossMind.covered(opts.from or at, rr.Position, opts.cover)) and not (opts.struck and opts.struck[r]) then
                    if opts.struck then opts.struck[r]=true end
					hitAny = true
					pcall(Npcs.hurtAlly, r, dmg)
				end
			end
			if inst.teles then
				inst.teles[id] = nil
			end
			if opts.motion then
                msg=table.clone(msg)
                msg.hit=hitAny
                msg.motion=opts.motion
                msg.score=opts.score
                msg.beat=opts.beat
                fxTo(inst,"telegraphEnd",msg)
            else
                fxTo(inst, "telegraphEnd", { id = id, hit = hitAny })
            end
		end)
	end
	D.telegraph = telegraph

	-- the pillars of the room the Gate is at (a boss uses them: BossMind's cover blow, a charge
	-- into one), or nil when it has none
	room0Obstacles = function(inst: any): { any }?
		local room = inst.rooms and inst.rooms[inst.at]
		local obs = room and room.layout and room.layout.obstacles
		if obs and #obs > 0 then
			return obs
		end
		return nil
	end

	-- THE ARENA IN A FIGHT (DungeonLandmarks: the marks asleep in a boss's floor, its great pillars).
	-- a pillar comes down: marked first, then gone, and out of what the monsters steer round and what
	-- hides you. One always stays: a blast that only a pillar stops still has an answer.
	function D.dropPillar(inst: any, layout: any, near: Vector3, m: any): boolean
		local list = layout.standing or {}
		local best, bd = nil, math.huge
		for i, s in list do
			local d = (s.at - near).Magnitude
			if d < bd then
				best, bd = i, d
			end
		end
		if not best or #list <= 1 then
			return false
		end
		local s = table.remove(list, best)
		telegraph(inst, "circle", s.at, { radius = 11, source = "hazard", status = "stun" }, 1.5, D.floorDmg(inst), m)
		task.delay(1.5, function()
			for i, o in layout.obstacles or {} do
				if math.abs(o.x - s.at.X) < 3 and math.abs(o.z - s.at.Z) < 3 then
					table.remove(layout.obstacles, i)
					break
				end
			end
			-- (its foot stays as rubble you can walk over; the rest goes in the dust)
			local foot = nil
			for _, p in s.parts do
				if p.Parent then
					if not foot and p:IsA("BasePart") and p.CanCollide then
						foot = p
						for k = 1, 3 do
							local q = Instance.new("Part")
							q.Name = "Rubble"
							q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = true, false, false, false, false
							q.Size = Vector3.new(4.5 - k * 0.7, 2.2, 3.4)
							q.Color, q.Material = p.Color, p.Material
							q.CFrame = CFrame.new(s.at + Vector3.new(math.cos(k * 2.1) * 3.4, 0.7, math.sin(k * 2.1) * 3.4)) * CFrame.Angles(k * 0.5, k * 1.3, 0.3)
							q.Parent = p.Parent
						end
					end
					p:Destroy()
				end
			end
		end)
		return true
	end

	-- the boss changes, and its floor with it: what slept there is awake, and a pillar falls
	function D.arenaTurn(inst: any, room: any, boss: any)
		local layout = room.layout
		local hz = Builder and Builder.HAZARDS and Builder.HAZARDS[inst.theme]
		if not boss.floorAwake and layout.sleeping and #layout.sleeping > 0 and Dungeon.First.has(inst, "floor") then
			local glow = (hz and hz.color) or Color3.fromRGB(255, 120, 70)
			-- (chalk, frost and bone light are nearly white: lit as strongly as fire they were bare white boards on the floor)
			local pale = math.clamp((math.min(glow.R, glow.G, glow.B) - 0.45) / 0.4, 0, 1)
			for _, s in layout.sleeping do
				for k, p in s.core or s.parts do
					if p.Parent then
						p.Color, p.Material, p.Transparency = glow:Lerp(Color3.new(0, 0, 0), 0.12 + 0.33 * pale), Enum.Material.Neon, 0.15 + 0.2 * pale
						if k == 1 then
							local l = Instance.new("PointLight")
							l.Color, l.Range, l.Brightness, l.Shadows = glow, 20, 1.6, false
							l:SetAttribute("DungeonLamp", true)
							l.Parent = p
						end
					end
				end
			end
			boss.floorAwake = true
			fxTo(inst, "story", { who = "", line = "The floor wakes: " .. string.lower(hz and hz.name or "falling rocks") .. "! " .. (if layout.ledge then "Keep off the marks, or take the high ground." else "Keep off the marks."), tone = "danger" })
		end
		boss.nextFloor = os.clock() + 4
		local mr = boss.m.model.PrimaryPart
		if mr then
			D.dropPillar(inst, layout, mr.Position, nil)
		end
	end

	-- awake, they go off now and then: the two nearest the Hunters, marked first
	function D.arenaStep(inst: any, room: any, boss: any, now: number)
		local list = room.layout.sleeping
		if not boss.floorAwake or not list or #list == 0 or now < (boss.nextFloor or 0) or inst.game then
			return
		end
		boss.nextFloor = now + math.max(5, 8.5 - inst.rank * 0.35 - (boss.phase - 2) * 0.6)
		local here = {}
		for _, player in standing(inst) do
			local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if r then
				table.insert(here, r.Position)
			end
		end
		if #here == 0 then
			return
		end
		local function far(s: any): number
			local d = math.huge
			for _, p in here do
				d = math.min(d, (Vector3.new(p.X, s.near.Y, p.Z) - s.near).Magnitude)
			end
			return d
		end
		local spots = table.clone(list)
		table.sort(spots, function(a: any, b: any): boolean
			return far(a) < far(b)
		end)
		local hz = Builder and Builder.HAZARDS and Builder.HAZARDS[inst.theme]
		local status = hz and hz.status or "stun"
		for i = 1, math.min(#spots, 2) do
			local s = spots[i]
			if s.shape == "line" then
				telegraph(inst, "line", s.at, { dir = s.dir, length = s.length, width = s.width, source = "hazard", status = status }, 1.5, D.floorDmg(inst), nil)
			else
				telegraph(inst, "circle", s.at, { radius = s.radius, source = "hazard", status = status }, 1.5, D.floorDmg(inst), nil)
			end
		end
	end

	-- [BossMind] its answer to an ultimate: brace (takes less, then it's open, then it answers),
	-- leap clear and charge the caster, or answer at once on the caster
	function D.bossReact(inst: any, boss: any, re: any, now: number)
		local m = boss.m
		if not m or hpOf(m) <= 0 or not BossMind then
			return
		end
		local B = BossMind.TUNE.brace
		boss.reactions = (boss.reactions or 0) + 1
		boss.lastReaction = re.kind
		boss.forceTarget = re.who
		if re.kind == "brace" then
			m.braceUntil = now + B.time
			pcall(function()
				m.model:SetAttribute("Bracing", true)
			end)
			fxTo(inst, "story", { who = "", line = boss.name .. " braces against the blow.", tone = "danger" })
			boss.queue = { "slam" }
			boss.nextPattern = math.max(boss.nextPattern or 0, now + B.time)
			task.delay(B.time, function()
				pcall(function()
					m.model:SetAttribute("Bracing", nil)
				end)
				if not inst.done and hpOf(m) > 0 then
					m.exposedUntil, m.exposeMult = os.clock() + B.openFor, math.max(m.exposeMult or 1, B.open)
				end
			end)
		elseif re.kind == "evade" then
			m.braceUntil = now + 0.9
			local r = m.model.PrimaryPart
			local who = re.who
			local wr = if type(who) == "table" and rawget(who, "model") ~= nil then (who.model and who.model.PrimaryPart) else (who.Character and who.Character:FindFirstChild("HumanoidRootPart"))
			if r and wr then
				local away = Vector3.new(r.Position.X - wr.Position.X, 0, r.Position.Z - wr.Position.Z)
				away = if away.Magnitude > 0.1 then away.Unit else Vector3.new(0, 0, 1)
				pcall(function()
					m.hum:MoveTo(r.Position + away * 16)
				end)
			end
			fxTo(inst, "story", { who = "", line = boss.name .. " leaps clear of it.", tone = "danger" })
			boss.queue = { "charge" }
			boss.nextPattern = math.min(boss.nextPattern or (now + 1), now + 1.2)
		else
			fxTo(inst, "story", { who = "", line = boss.name .. " turns on whoever did that.", tone = "danger" })
			boss.queue = { "chase" }
			boss.nextPattern = math.min(boss.nextPattern or (now + 1), now + 0.8)
		end
	end

	-- the boss's own blows, beyond what its kind does: marked ground, one pattern at a time
	-- EXTREME (server/HunterLive/BossCunning): its boss warns less, marks two places at once, answers
	-- a roll, and at each new phase does its KILLING STRING: six marks in a row, one mistake allowed
	D.Cunning = require(script.Parent:WaitForChild("BossCunning"))
	D.mids = require(script.Parent:WaitForChild("CarnivalMids"))
	function D.cunningOf(inst: any): boolean
		return inst.foe ~= nil and inst.foe.cunning == true and inst.raid ~= nil and inst.raid ~= false
			and not (inst.maiden or inst.practice or inst.storyDef)
	end
	function D.playerRoot(p: any): BasePart?
		local ch = p and p.Character
		return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	end
	function D.killingString(inst: any, boss: any, target: any, now: number)
		local C = D.Cunning
		local K, m = C.KILL, boss.m
		local last = K.at[#K.at] + K.warn[#K.warn]
		boss.killAt = now + K.every
		boss.strings = (boss.strings or 0) + 1
		m.busyUntil = math.max(m.busyUntil or 0, now + last) -- (its own arm rests meanwhile)
		boss.nextPattern = now + last + K.open + 0.5
		if boss.strings == 1 then
			fxTo(inst, "story", { who = "", line = "Killing string: out, aside, stand still. Then all again.", tone = "danger" })
		end
		local struck = {} -- (one bite of each of them, however many land)
		local phase, broke = boss.phase, false
		local function on(): boolean
			local t = os.clock()
			-- (its guard broken, a scene, or its fall: the rest never comes)
			broke = broke or inst.done or inst.boss ~= boss or hpOf(m) <= 0 or boss.phase ~= phase or (boss.open or 0) > t or (m.inertUntil or 0) > t
			return not broke
		end
		for k, at in K.at do
			task.delay(at, function()
				if not on() then
					return
				end
				local r, troot = m.model.PrimaryPart, nil
				if not table.find(standing(inst), target) then
					target = standing(inst)[1]
				end
				troot = D.playerRoot(target)
				if not r or not troot then
					return
				end
				local y = inst.rooms[inst.at].layout.floorY
				local v = troot.AssemblyLinearVelocity
				local z = C.killing(k, Vector3.new(r.Position.X, y, r.Position.Z), Vector3.new(troot.Position.X, y, troot.Position.Z), v)
				z.opts.struck, z.opts.bite, z.opts.share = struck, K.cap, K.share
				m.model:SetAttribute("BossMotion", if z.shape == "line" then "charge" elseif z.shape == "ring" then "ring" else "slam")
				m.model:SetAttribute("BossWind", z.after)
				m.model:SetAttribute("BossImpact", workspace:GetServerTimeNow() + z.after)
				telegraph(inst, z.shape, z.at, z.opts, z.after, m.def.dmg, m)
			end)
		end
		task.delay(last, function()
			if on() then
				m.exposedUntil, m.exposeMult = os.clock() + K.open, math.max(m.exposeMult or 1, 1.35)
				local r = m.model.PrimaryPart
				if r then
					fxTo(inst, "bossOpen", { at = v3t(r.Position), time = K.open })
				end
			end
		end)
	end
	-- a boss stands open for a while: more of every blow gets through (and, on all but Extreme, it
	-- stands still for it). quiet: shown on its body and its bar alone
	function D.openBoss(inst: any, boss: any, secs: number, quiet: boolean?, press: string?)
		local m = boss.m
		local r = m.model.PrimaryPart
		if inst.done or inst.boss ~= boss or hpOf(m) <= 0 or not r then
			return
		end
		local untilT = os.clock() + secs
		m.exposedUntil, m.exposeMult = untilT, math.max(m.exposeMult or 1, 1.35)
		if m.ease then
			m.busyUntil, m.cool = math.max(m.busyUntil or 0, untilT - 0.4), math.max(m.cool or 0, untilT)
			m.hum:MoveTo(r.Position)
		end
		fxTo(inst, "bossOpen", { at = { r.Position.X, r.Position.Y, r.Position.Z }, time = secs, quiet = quiet, press = press })
	end
	-- (they rolled out of it: a quick blow where they came down)
	function D.answerRoll(inst: any, boss: any, cast: number, wait: number)
		local C, m = D.Cunning, boss.m
		task.delay(wait + C.REPLY.after, function()
			local now = os.clock()
			if inst.done or inst.boss ~= boss or hpOf(m) <= 0 or inst.game or (boss.open or 0) > now or (m.busyUntil or 0) > now + 0.2 then
				return
			end
			for _, p in standing(inst) do
				local w, r = L.walking[p], D.playerRoot(p)
				if w and r and C.answers(now, boss.answeredAt, cast, w.lastDodge) then
					boss.answeredAt = now
					boss.nextPattern = math.max(boss.nextPattern or 0, now + C.REPLY.warn + 0.5)
					m.model:SetAttribute("BossMotion", "slam")
					m.model:SetAttribute("BossWind", C.REPLY.warn)
					m.model:SetAttribute("BossImpact", workspace:GetServerTimeNow() + C.REPLY.warn)
					telegraph(inst, "circle", Vector3.new(r.Position.X, inst.rooms[inst.at].layout.floorY, r.Position.Z), { radius = C.REPLY.radius }, C.REPLY.warn, m.def.dmg * C.REPLY.share, m)
					if not boss.toldAnswer then
						boss.toldAnswer = true
						fxTo(inst, "story", { who = "", line = "It strikes where you roll to. Walk out when you can.", tone = "danger" })
					end
					return
				end
			end
		end)
	end
	local function bossPattern(inst: any, now: number)
		local boss = inst.boss
		local m = boss.m
		local root = m.model.PrimaryPart
		local targets = standing(inst)
		if not root or #targets == 0 then
			return
		end
		-- [BossMind] who it goes after: the one it has its reasons for (threat, the healer, the
		-- one hanging back, the one nearly down, whoever taunted it); a random one without a mind
		local mind = boss.mind
		local function rootOfT(t: any): BasePart?
			-- (an NPC ally is a plain table with a body; a player is a Player)
			if type(t) == "table" and rawget(t, "model") ~= nil then
				return t.model.PrimaryPart
			end
			return t.Character and t.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		end
		local target: any = targets[math.random(1, #targets)]
		local why = nil
		if mind and BossMind then
			local fighters = {}
			local here0 = root.Position
			for _, p in targets do
				local pr = rootOfT(p)
				local ph = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if pr and ph then
					local alone = true
					for _, q in targets do
						local qr = q ~= p and rootOfT(q)
						if qr and (qr.Position - pr.Position).Magnitude < BossMind.TUNE.bunch then
							alone = false
						end
					end
					table.insert(fighters, { key = p, pos = pr.Position, share = ph.Health / math.max(1, ph.MaxHealth), class = p.Character:GetAttribute("Class"), dist = (pr.Position - here0).Magnitude, alone = alone })
				end
			end
			for _, r in Npcs.beside(inst, true) do
				local rr = rootOfT(r)
				if rr and r.hum.Health > 0 and not r.knocked then
					table.insert(fighters, { key = r, pos = rr.Position, share = r.hum.Health / math.max(1, r.hum.MaxHealth), class = r.class, dist = (rr.Position - here0).Magnitude, ally = true })
				end
			end
			local pv = Npcs.provoked and Npcs.provoked[m]
			local provoker = nil
			if pv and (pv.untilT or 0) > now then
				provoker = pv.player or pv.responder
			end
			-- (an answer to an ultimate goes to whoever cast it)
			if boss.forceTarget ~= nil then
				provoker = provoker or boss.forceTarget
				boss.forceTarget = nil
			end
			local f
			f, why = BossMind.pickTarget(mind, fighters, now, boss.phase, provoker)
			if f then
				target = f.key
			end
		end
		local troot = rootOfT(target)
		if not troot then
			return
		end
		local base = m.def.dmg
		local floorY = inst.rooms[inst.at].layout.floorY
		local here = Vector3.new(root.Position.X, floorY, root.Position.Z)
		local there = Vector3.new(troot.Position.X, floorY, troot.Position.Z)
		-- (two that hold a middle room with attacks of their own: server/HunterLive/CarnivalMids)
		if boss.mid and D.mids.SHOW[m.kind] then
			local ally = type(target) == "table" and rawget(target, "model") ~= nil
			if D.mids.turn(inst, boss, { kind = if ally then "responder" else "player", victim = target, pos = troot.Position, live = function(): Vector3?
				local r = rootOfT(target)
				return r and r.Position
			end }, now) then
				if boss.toldShow ~= boss.phase then
					boss.toldShow = boss.phase
					fxTo(inst, "story", { who = "", line = D.mids.SAY[m.kind][math.min(2, boss.toldShow)], tone = "danger" })
				end
				return
			end
		end
		local dir = there - here
		dir = if dir.Magnitude > 0.5 then dir.Unit else Vector3.new(0, 0, -1)
		local phase = boss.phase
		local rank = inst.rank
		-- what it can do grows with its phases: three moves at first, then more, then all of them;
		-- a walked raid's boss has more of them the higher the rank (BOSS_MOVES). A mid-boss knows
		-- the plain ones.
		local pool = { "slam", "charge", "sweep", "cross" }
		local full = inst.raid or D.rules.big(inst) -- (a crown's boss, and an SS+ or SSS+ trial's, hold nothing back either)
		if boss.mid then
			pool = { "slam", "charge", "sweep" }
			if phase >= 2 then
				table.insert(pool, "cross")
				if rank >= 5 then
					table.insert(pool, "chase")
				end
			end
		else
			if phase >= 2 then
				table.insert(pool, "ring")
				table.insert(pool, "stones")
				table.insert(pool, "summon")
				if full and rank >= 4 then
					table.insert(pool, "chase")
				end
			end
			if phase >= 3 then
				table.insert(pool, "light")
				table.insert(pool, "spin")
				if full and rank >= 5 then
					table.insert(pool, "nova")
					table.insert(pool, "lattice")
				end
			end
			if phase >= (if inst.raid then 4 else 3) and full and rank >= 6 then
				table.insert(pool, "meteor")
			end
			-- (a room with pillars: a blow across the whole room that only cover stops)
			if phase >= 2 and inst.raid and room0Obstacles(inst) then
				table.insert(pool, "cover")
			end
		end
		boss.pool = pool
		local pick = nil
		-- (a combo's next blow comes before anything else)
		if boss.queue and #boss.queue > 0 then
			pick = table.remove(boss.queue, 1)
			if not table.find(pool, pick) then
				pick = nil
			end
		end
		if pick == nil and mind and BossMind then
			local bunch = 0
			for _, p in targets do
				local pr = rootOfT(p)
				if p ~= target and pr and (pr.Position - troot.Position).Magnitude < BossMind.TUNE.bunch then
					bunch += 1
				end
			end
			local follow
			pick, follow = BossMind.pickMove(mind, pool, {
				dist = (troot.Position - root.Position).Magnitude, bunch = bunch, phase = phase, rank = rank,
				enraged = boss.enraged, lastMove = boss.lastMove, cover = room0Obstacles(inst) ~= nil,
			})
			boss.queue = follow
			boss.why = why
		end
		if pick == nil then
			pick = pool[math.random(1, #pool)]
			-- (never the same move twice running)
			if pick == boss.lastMove then
				pick = pool[(table.find(pool, pick) :: number % #pool) + 1]
			end
		end
		-- (a new phase opens with its SIGNATURE: a big blow marked on the floor, by rank)
		boss.beat=(boss.beat or 0)+1
        if inst.raid and not boss.signature and boss.beat%5==2 and not (boss.queue and #boss.queue>0) then
            local family=m.def.family
            local style=if family=="giants" or family=="golems" or family=="constructs" then 1
                elseif family=="dragonkin" or family=="drakes" or family=="elementals" then 2
                elseif family=="undead" or family=="dark_elves" then 3 else 4
            local attacks={"fault","prism","eclipse","talons"}
            pick=attacks[1+(style-1+math.floor(boss.beat/3))%4]
        end
        if boss.score and boss.beat%3==1 and not boss.signature then
            pick="overture"
            boss.queue={}
        end
        if inst.story=="ws_echo" or inst.story=="ws_breaker" then
            if boss.beat%3==2 and not boss.signature then
                pick=if inst.story=="ws_echo" then "redial" else "undertow"
                boss.queue={}
                boss.queue={}
            end
            boss.recorded=boss.lastSpot or there
            boss.lastSpot=there
        end
        if boss.signature then
            pick = boss.signature
			boss.signature = nil
		elseif D.cunningOf(inst) and not boss.mid and phase >= D.Cunning.PHASE and now >= (boss.killAt or 0) then
			D.killingString(inst, boss, target, now)
			return
		else
			-- (told: an heir has read what comes next, and that is what comes)
			pick = if boss.told and boss.told.beat == boss.beat then boss.told.pick else D.rules.pick(inst, pick)
		end
		boss.lastMove = pick
		boss.moves = boss.moves or {}
		boss.moves[pick] = (boss.moves[pick] or 0) + 1
		local wait = math.max(0.7, 1.25 - 0.12 * phase)
		if boss.enraged then
			-- (enraged is quicker, never unreadable)
			wait = math.max(0.65, wait * ENRAGE.wait)
		end
		local cunning = D.cunningOf(inst)
		if cunning then
			wait = D.Cunning.wait(wait)
		end
		local ease = m.ease
		if ease then
			wait *= ease.warn
		end
		wait = D.rules.warn(inst, wait, pick)
		local big = false
		local ownFor = nil -- (its own attack: how long it goes on)
		local function perp(v: Vector3): Vector3
			return Vector3.new(-v.Z, 0, v.X)
		end
		local layout = inst.rooms[inst.at].layout
		-- Publish the actual impact beat, so the animation can catch up after replication.
        local activeScore=boss.score
        if pick=="overture" and phase>=2 then
            boss.reprise=not boss.reprise
            if boss.reprise then activeScore=require(script.Parent.EncounterScore).encore(activeScore) end
        end
        if pick=="overture" then
            m.model:SetAttribute("Dance",activeScore.script)
            if cunning then
                activeScore=table.clone(activeScore)
                activeScore.speed=D.Cunning.wait(activeScore.speed)
            end
            wait=activeScore.speed
        elseif pick=="undertow" then wait=1.33 elseif pick=="redial" then wait=1.45 end
        m.model:SetAttribute("BossMotion",pick)
        m.model:SetAttribute("BossWind",wait)
        m.model:SetAttribute("BossImpact",workspace:GetServerTimeNow()+wait)
        if pick=="overture" then
            local score=activeScore
            fxTo(inst,"overture",{at=v3t(here),score=score})
            require(script.Parent.EncounterScore).perform(score,here,there,dir,function()
                if inst.done or inst.boss~=boss or hpOf(m)<=0 then return nil end
                local r=rootOfT(target)
                local far=nil
                for _,who in standing(inst) do
                    local other=rootOfT(who)
                    if other and (not far or (other.Position-here).Magnitude>(far-here).Magnitude) then far=other.Position end
                end
                return if r and r.Parent then r.Position else there,if r and r.Parent then r.AssemblyLinearVelocity*Vector3.new(1,0,1) else Vector3.zero,far
            end,function(shape,at,opts,delay)
                opts.motion="overture"
                opts.score=score
                telegraph(inst,shape,at,opts,delay,base*.93,m)
            end)
        elseif pick == "own" then
            ownFor = D.rules.perform(inst, target)
            big = true
        elseif pick=="redial" then
            -- The exchange calls your old position. The second ring closes
            -- everywhere outside the recording. Get back inside after the hit.
            local spot=boss.recorded
            fxTo(inst,"story",{who="The Borrowed Voice",line="Leave the small circle, then run back inside it!",tone="danger"})
            telegraph(inst,"circle",spot,{radius=12,motion=pick},1.45,base*1.15,m)
            telegraph(inst,"ring",spot,{radius=80,inner=14,motion=pick},3.15,base*1.1,m)
            big=true
        elseif pick=="undertow" then
            -- Two wakes race inward before the keel crushes the centre lane.
            local side=perp(dir)
            local start=there-dir*50
            fxTo(inst,"story",{who="Ferry pilot",line="Stay in the middle. Dodge sideways after the wakes hit!",tone="danger"})
            for k=1,2 do
                for _,s in {-1,1} do
                    telegraph(inst,"line",start+side*s*(37-12*k),{dir=dir,width=11,length=100,motion=pick},.85+k*.48,base*.92,m)
                end
            end
            telegraph(inst,"line",start,{dir=dir,width=14,length=100,motion=pick},3.05,base*1.38,m)
            big=true
        elseif pick=="fault" then
            -- A line tears open. The two shoulders break later, leaving the centre clear.
            local side=perp(dir)
            telegraph(inst,"line",here,{motion=pick,dir=dir,length=98,width=13},wait,base*1.25,m)
            for _,sign in {-1,1} do
                telegraph(inst,"line",here+side*sign*16,{motion=pick,dir=dir,length=98,width=12},wait+.84,base*1.15,m)
            end
        elseif pick=="prism" then
            -- Three parallel rays with traversable gaps that stay the same width up close.
            for k=-1,1 do
                telegraph(inst,"line",here+perp(dir)*k*21,{motion=pick,dir=dir,length=122,width=8},wait,base*1.42,m)
            end
            big=true
        elseif pick=="eclipse" then
            telegraph(inst,"ring",there,{motion=pick,radius=28,inner=14},wait,base*1.15,m)
            telegraph(inst,"circle",there,{motion=pick,radius=10},wait+.9,base*1.25,m)
        elseif pick=="talons" then
            -- Alternating diagonals through a snapshot, never tracking after the warning.
            for _,sign in {-1,1} do
                local v=(dir+perp(dir)*sign).Unit
                telegraph(inst,"line",there-v*37,{motion=pick,dir=v,length=74,width=10},wait+(sign+1)*.37,base*1.1,m)
            end
        elseif pick == "chase" then
            -- three slams that follow you: keep moving
			for k = 0, 2 do
				task.delay(k * 0.6, function()
					if inst.done or hpOf(m) <= 0 then
						return
					end
					local r = rootOfT(target)
					local spot = if r then Vector3.new(r.Position.X, floorY, r.Position.Z) else there
					telegraph(inst, "circle", spot, { radius = 10 }, wait, base * 1.2, m)
				end)
			end
		elseif pick == "nova" then
			-- rings going out from it one after another: step into each gap as it passes
			for k = 0, 2 do
				telegraph(inst, "ring", here, { radius = 14 + k * 14, inner = k * 14 }, wait + k * 0.55, base * 1.4, m)
			end
			big = true
		elseif pick == "lattice" then
			-- three lines across the room, then three the other way: stand in a gap
			local span = math.max(layout.size.X, layout.size.Y)
			local side = perp(dir)
			for k = -1, 1 do
				telegraph(inst, "line", here + side * (k * 22) - dir * span / 2, { dir = dir, length = span, width = 9 }, wait * 1.2, base * 1.3, m)
				telegraph(inst, "line", here + dir * (k * 22) - side * span / 2, { dir = side, length = span, width = 9 }, wait * 1.2 + 0.9, base * 1.3, m)
			end
			big = true
		elseif pick == "meteor" then
			-- the roof comes down all over the room, slowly: find the clear floor
			local half = Vector3.new(layout.size.X * 0.36, 0, layout.size.Y * 0.36)
			for _ = 1, 4 + rank do
				local spot = Vector3.new(layout.center.X + (math.random() * 2 - 1) * half.X, floorY, layout.center.Z + (math.random() * 2 - 1) * half.Z)
				telegraph(inst, "circle", spot, { radius = 12 }, wait * 1.8, base * 1.7, m)
			end
			telegraph(inst, "circle", there, { radius = 12 }, wait * 1.8, base * 1.7, m)
			big = true
		elseif pick == "slam" then
			-- a slam where you stand
			telegraph(inst, "circle", there, { radius = 12 + phase * 2 }, wait, base * 1.4, m)
		elseif pick == "charge" then
			-- a charge down a line (into a pillar, if you put one between you: it's stunned, open)
			telegraph(inst, "line", here, { dir = dir, length = 70, width = 12 }, wait, base * 1.6, m)
			local obs = room0Obstacles(inst)
			if obs and BossMind then
				task.delay(wait, function()
					if inst.done or hpOf(m) <= 0 then
						return
					end
					local r = rootOfT(target)
					if r and BossMind.covered(here, Vector3.new(r.Position.X, floorY, r.Position.Z), obs) then
						boss.crashes = (boss.crashes or 0) + 1
						m.exposedUntil, m.exposeMult = os.clock() + 3, math.max(m.exposeMult or 1, 1.5)
						boss.nextPattern = math.max(boss.nextPattern or 0, os.clock() + 3)
						local mr = m.model.PrimaryPart
						if mr then
							fxTo(inst, "bossOpen", { at = { mr.Position.X, mr.Position.Y, mr.Position.Z }, time = 3 })
						end
						fxTo(inst, "story", { who = "", line = boss.name .. " crashes into the pillar. Hit it now!", tone = "good" })
						-- (and the pillar doesn't stand up to it: cover is spent, not kept)
						D.dropPillar(inst, layout, (here + r.Position) / 2, nil)
					end
				end)
			end
		elseif pick == "cover" then
			-- a blast across the whole room: only a pillar between you and it keeps you safe
			local span = math.max(layout.size.X, layout.size.Y) * 1.2
			telegraph(inst, "circle", here, { radius = span, cover = room0Obstacles(inst), from = here }, wait * 2, base * 1.8, m)
			fxTo(inst, "story", { who = "", line = "Get behind a pillar!", tone = "danger" })
			big = true
		elseif pick == "sweep" then
			-- a sweep in front of it
			telegraph(inst, "cone", here, { dir = dir, radius = 30, angle = 110 }, wait * 0.85, base * 1.2, m)
		elseif pick == "cross" then
			-- two lines through it at once: stand between the arms
			telegraph(inst, "line", here - dir * 35, { dir = dir, length = 70, width = 10 }, wait * 1.1, base * 1.4, m)
			telegraph(inst, "line", here - perp(dir) * 35, { dir = perp(dir), length = 70, width = 10 }, wait * 1.1, base * 1.4, m)
		elseif pick == "ring" then
			-- a ring that leaves the middle safe: get close
			telegraph(inst, "ring", here, { radius = 46, inner = 14 }, wait * 1.3, base * 1.5, m)
			big = true
		elseif pick == "stones" then
			-- stones from the roof: several places at once
			for k = 1, 3 + phase do
				local t = targets[((k - 1) % #targets) + 1]
				local r = t.Character and t.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if r then
					local spot = Vector3.new(r.Position.X + math.random(-14, 14), floorY, r.Position.Z + math.random(-14, 14))
					telegraph(inst, "circle", spot, { radius = 9 }, wait + k * 0.25, base * 1.1, m)
				end
			end
		elseif pick == "spin" then
			-- three sweeps, each a third of the way round from the last: keep moving with it
			for k = 0, 2 do
				local a = k * (math.pi * 2 / 3)
				local d = Vector3.new(dir.X * math.cos(a) - dir.Z * math.sin(a), 0, dir.X * math.sin(a) + dir.Z * math.cos(a))
				telegraph(inst, "cone", here, { dir = d, radius = 34, angle = 100 }, wait + k * 0.55, base * 1.2, m)
			end
			big = true
		elseif pick == "light" then
			-- everything goes dark but one circle of light: get into it
			local half = Vector3.new(layout.size.X * 0.3, 0, layout.size.Y * 0.3)
			local safe = Vector3.new(layout.center.X + (math.random() * 2 - 1) * half.X, floorY, layout.center.Z + (math.random() * 2 - 1) * half.Z)
			telegraph(inst, "ring", safe, { radius = math.max(layout.size.X, layout.size.Y) * 1.2, inner = 11 }, wait * 2.2, base * 2.2, m)
			fxTo(inst, "story", { who = "", line = "Find the light.", tone = "danger" })
			big = true
		elseif pick == "summon" then
			-- it calls its own out of the walls
			local room = inst.rooms[inst.at]
			local kinds = inst.kinds or {}
			local alive = 0
			for _, x in room.monsters do
				if hpOf(x) > 0 and not x.boss then
					alive += 1
				end
			end
			local n = math.clamp(math.floor((2 + phase) * (if ease then ease.adds else 1) + 0.5) - alive, 0, 4)
			for k = 1, n do
				local at = room.layout.spawns[((boss.summons or 0) + k) % math.max(1, #room.layout.spawns) + 1]
				if at then
					local kind = if #kinds > 0 then kinds[((boss.summons or 0) + k) % #kinds + 1] else nil
					spawnInto(inst, room, at, kind, { summoned = true, wave = 0 })
				end
			end
			boss.summons = (boss.summons or 0) + n
			if n > 0 then
				fxTo(inst, "bossSummon", { n = n, at = { here.X, here.Y, here.Z } })
				tell(inst)
			end
		end
		if cunning and not boss.mid then
			local v = troot.AssemblyLinearVelocity
			for _, z in D.Cunning.shut(pick, { here = here, there = there, dir = dir, moving = v, wait = wait, phase = phase, coin = if boss.beat % 2 == 0 then 1 else -1 }) do
				telegraph(inst, z.shape, z.at, z.opts, z.after, base * z.share, m)
			end
			if not big and pick ~= "overture" and pick ~= "summon" then
				D.answerRoll(inst, boss, now, wait)
			end
		end
		-- after a big move it's open for a moment: the time to hit it
		-- (on all but Extreme for longer, and it stands still for it)
		local open = if ease then ease.open else 2
		if big then
			task.delay(ownFor or wait * 1.4, function()
				D.openBoss(inst, boss, open)
			end)
		end
		D.rules.after(inst, ownFor or wait)
		if ease then -- (one thing at a time: while a mark falls, its own arm stays down)
			m.cool = math.max(m.cool or 0, now + wait + 0.3)
		end
		-- (and the next one: quicker in each phase, quicker still at A and S; a mid-boss, slower)
		local gap = math.max(3.2, 7 - phase * 1.2) + math.random() * 1.5
		-- (a combo: the next blow follows close behind, still marked first)
		if boss.queue and #boss.queue > 0 then
			gap = math.min(gap, wait + 0.9 * (if ease then ease.pace else 1))
		end
		if inst.raid and not boss.mid then
			gap *= ({ 1, 1, 0.97, 0.93, 0.88, 0.82 })[rank]
		elseif boss.mid then
			gap *= 1.15
		end
		if boss.enraged then
			gap *= ENRAGE.gap
		end
		if ease then
			gap = math.max(gap * ease.pace, if big then (ownFor or wait * 1.4) + open + 0.3 else 0)
		end
		if ownFor then
			gap = math.max(gap, ownFor + 0.9)
			m.busyUntil = math.max(m.busyUntil or 0, now + ownFor) -- (its arm rests while the marks fall)
		end
		if pick=="overture" then gap=math.max(gap,wait+1.95) end
        if pick=="redial" or pick=="undertow" then gap=math.max(gap,4.1) end
        boss.nextPattern = now + gap
	end

	-- ADDS at a boss's new phase: n of the Gate's own monsters out of the walls (never more than
	-- the room can take: at most 4 + its rank alive beside the boss)
	function D.callAdds(inst: any, room: any, boss: any, n: number): number
		if not room or not room.layout or not room.layout.spawns or #room.layout.spawns == 0 then
			return 0
		end
		local alive = 0
		for _, x in room.monsters or {} do
			if hpOf(x) > 0 and not x.boss then
				alive += 1
			end
		end
		local kinds = inst.kinds or {}
		local made = 0
		for k = 1, math.clamp(n, 0, math.max(0, 4 + inst.rank - alive)) do
			local at = room.layout.spawns[((boss.summons or 0) + k) % #room.layout.spawns + 1]
			local kind = if #kinds > 0 then kinds[((boss.summons or 0) + k) % #kinds + 1] else nil
			if spawnInto(inst, room, at, kind, { summoned = true, wave = 0 }) then
				made += 1
			end
		end
		boss.summons = (boss.summons or 0) + made
		if made > 0 then
			local r = boss.m and boss.m.model and boss.m.model.PrimaryPart
			local here = if r then r.Position else room.layout.center
			fxTo(inst, "bossSummon", { n = made, at = { here.X, here.Y, here.Z } })
			-- (in a life's first Gate it stumbles in the same moment, and what to do then waited two seconds behind these words)
			if not inst.maiden then
				fxTo(inst, "story", { who = "", line = string.format("%s calls %d of its own out of the walls.", tostring(boss.name), made), tone = "danger" })
			end
			tell(inst)
		end
		return made
	end

	local function rewardCrystals(inst: any, at: Vector3, n: number, floorY: number)
		if L.dropCrystal then
			n=if n>=4 then 2 else 1
            for i = 1, n do
				local ang = i / n * math.pi * 2
				L.dropCrystal(at + Vector3.new(math.cos(ang) * 6, 0, math.sin(ang) * 6), inst.rank, floorY, inst.id)
			end
		end
	end

	-- ELITES: now and then a room has a monster that is more than the rest, outlined in its
	-- colour and named for what it is: ARMORED (light blows glance off it: a heavy blow, a crit or
	-- a skill gets through), SWIFT (faster, and its blows come with less warning), VAMPIRIC (every
	-- blow it lands mends it), VOLATILE (when it falls it bursts: get clear of the ring),
	-- REGENERATING (it mends all the time unless it's being hit: a heavy blow, a crit or a skill
	-- stops it for longer), SHIELDED (a bubble round it soaks up blows until it breaks, then it's
	-- open for a moment; the bubble comes back once, weaker), BERSERK (the more it's hurt, the
	-- faster it moves and strikes, and the less warning it gives) and SUMMONER (it calls up its
	-- kin, a pair at a time, with a ring on the floor first). Three times the Health, a little
	-- bigger, harder hitting. At S an elite has two affixes.
	local AFFIX = {
		armored = { name = "Armored", color = Color3.fromRGB(200, 205, 215) },
		swift = { name = "Swift", color = Color3.fromRGB(120, 230, 255) },
		vampiric = { name = "Vampiric", color = Color3.fromRGB(220, 60, 90) },
		volatile = { name = "Volatile", color = Color3.fromRGB(255, 150, 40) },
		regenerating = { name = "Regenerating", color = Color3.fromRGB(90, 230, 120) },
		shielded = { name = "Shielded", color = Color3.fromRGB(110, 180, 255) },
		berserk = { name = "Berserk", color = Color3.fromRGB(255, 70, 50) },
		summoner = { name = "Summoner", color = Color3.fromRGB(170, 90, 255) },
	}
	D.AFFIX = AFFIX
	-- a shielded elite's bubble: half its Health's worth, a ball of light welded round it
	local function raiseShield(inst: any, m: any, share: number)
		m.shieldMax = m.shieldMax or m.hum.MaxHealth * 0.5
		m.shieldHp = m.shieldMax * share
		local root = m.model.PrimaryPart
		if root then
			pcall(function()
				local size = 5 + (m.def.size or 1) * 4.5
				local p = Instance.new("Part")
				p.Name = "Bubble"
				p.Shape = Enum.PartType.Ball
				p.Size = Vector3.new(size, size, size)
				p.Material = Enum.Material.ForceField
				p.Color = AFFIX.shielded.color
				p.Transparency = 0.66 -- (the one in it, and the fight behind it, are seen through it)
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				p.CastShadow = false
				p.Massless = true
				p.Anchored = false
				p.CFrame = root.CFrame
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = root
				weld.Part1 = p
				weld.Parent = p
				p.Parent = m.model
				m.bubble = p
			end)
			fxTo(inst, "shield", { at = v3t(root.Position), up = true })
		end
		m.model:SetAttribute("Shield", math.floor(m.shieldHp))
	end
	breakShield = function(m: any)
		m.shieldHp = 0
		if m.bubble then
			pcall(function()
				m.bubble:Destroy()
			end)
			m.bubble = nil
		end
		pcall(function()
			m.model:SetAttribute("Shield", nil)
		end)
		-- (broken: open for a moment)
		m.exposedUntil, m.exposeMult = os.clock() + 3, math.max(m.exposeMult or 1, 1.5)
		if not m.shieldAgain then
			m.shieldAgain = os.clock() + 15
		end
		local inst = instances[m.dungeon]
		local root = m.model.PrimaryPart
		if inst and root then
			fxTo(inst, "shield", { at = v3t(root.Position), broke = true })
		end
	end
	-- what is said once in a life, the first time it happens (gw.drops: what this life has been told)
	D.PACK = {
		caught = "It never saw you coming. The first blow on one that sleeps or eats counts double.",
		leader = "Their leader is down: now the rest take more damage. Look for the crown.",
		-- (the ways they fight, HunterLive/PackWays: one of these a hall at most, each once in a life)
		ram = "It ran into the wall and is stuck. Hit it now!",
		burrow = "It came up in the wrong place and is dizzy. Hit it now!",
		heavy = "After a huge blow that misses, it has to catch its breath. That is your moment.",
		wall = "A raised shield takes half of a light blow. Use a heavy one, or hit it from behind.",
		feign = "Some only play dead: their eyes still glow. Hit them where they lie.",
		swarm = "The swarm missed you and lies in a heap. Hit them all at once!",
		horn = "One of them blows a horn for help. Hit it to stop it!",
		-- (HunterLive/PackWays2: what several of them do together)
		volley = "All of them draw at once: step between the rings. Then they reload, and that is your moment!",
		chain = "Two of them carry a line between them. Jump over it, or hit one of the two and it snaps.",
		rank = "Shoulder to shoulder they charge: step out of their lanes, and hit them from behind!",
		breath = "Its breath sweeps from one side to the other. Get behind it, and hit it when it coughs.",
		hop = "Hop, hop, HOP: step out of its ring and it lies flat. Then hit it!",
	}
	function D.once(inst: any, player: Player, id: string, line: string)
		local life = inst.lifeRefs and inst.lifeRefs[player]
		if not life or inst.players[player] ~= "in" then
			return
		end
		local gw = HW.state(life)
		gw.drops = if type(gw.drops) == "table" then gw.drops else {}
		if not gw.drops[id] then
			gw.drops[id] = true
			L.event:FireClient(player, { fx = "story", who = "", line = line, tone = "info" })
		end
	end
	makeElite = function(inst: any, m: any, affix: string, second: string?)
		local a = AFFIX[affix]
		if not a or m.elite then
			return
		end
		if second == affix or (second and not AFFIX[second]) then
			second = nil
		end
		m.elite = affix
		m.affixes = { affix, second }
		m.hum.MaxHealth *= Scaling.elite(inst.rank) * D.raised(m, "elite")
		m.hum.Health = m.hum.MaxHealth
		m.def.dmg *= Scaling.BOSS.eliteDmg
		local now = os.clock()
		for _, af in m.affixes do
			if af == "armored" then
				m.armor = 0.4
			elseif af == "swift" then
				m.swift = true
				m.hum.WalkSpeed *= 1.35
				m.baseSpeed = m.baseSpeed and m.baseSpeed * 1.35
				m.def.speed = (m.def.speed or m.hum.WalkSpeed) * 1.35
			elseif af == "vampiric" then
				m.vampiric = 0.06
			elseif af == "regenerating" then
				m.regenerating = true
				m.model:SetAttribute("Regenerating", true)
			elseif af == "berserk" then
				m.berserk = true
				m.berserkCd = m.def.cd or 1.1
				m.berserkSpeed = math.max(m.hum.WalkSpeed, m.baseSpeed or 0) -- (never the pace of one that was held just then)
				m.berserkSet = m.hum.WalkSpeed
			elseif af == "summoner" then
				m.summoner = true
				m.summonAt = now + 4
			end
		end
		pcall(function()
			m.model:ScaleTo(1.25 * (m.sizeBy or 1))
		end)
		m.baseHip = m.hum.HipHeight
		require(script.Parent.Footing).fit(m)
		if m.affixes[1] == "shielded" or m.affixes[2] == "shielded" then
			m.shielded = true
			raiseShield(inst, m, 1)
		end
		local hl = Instance.new("Highlight")
		hl.Name = "EliteGlow"
		hl.FillColor = a.color
		hl.OutlineColor = if second then AFFIX[second].color else a.color
		hl.FillTransparency = 0.82
		hl.OutlineTransparency = 0.1
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = m.model
		local def = Monsters.DEFS[m.kind]
		local words = a.name .. (if second then " " .. AFFIX[second].name else "")
		m.model:SetAttribute("Elite", affix)
		m.model:SetAttribute("Affixes", if second then affix .. "," .. second else affix)
		m.model:SetAttribute("EliteName", words .. " " .. tostring((def and def.name) or m.kind))
		local root = m.model.PrimaryPart
		if root then
			fxTo(inst, "elite", { affix = affix, second = second, name = words, at = { root.Position.X, root.Position.Y, root.Position.Z } })
		end
	end
	D.makeElite = makeElite

	-- what the affixes do over time (each step): a berserk one quickens as it's hurt, a
	-- regenerating one mends unless it's being hit, a shield comes back once, a summoner calls
	local function stepAffixes(inst: any, room: any, now: number, dt: number)
		for _, m in table.clone(room.monsters or {}) do
			if hpOf(m) <= 0 or not m.elite or (m.inertUntil or 0) > now then
				continue
			end
			local max = math.max(1, m.hum.MaxHealth)
			local f = m.hum.Health / max
			if m.berserk then
				local k = math.clamp(1 - f, 0, 1)
				m.berserkK = k
				m.def.cd = m.berserkCd * (1 - 0.45 * k)
				local want = m.berserkSpeed * (1 + 0.6 * k)
				-- (unless something else has its pace: a slow, a stun)
				if math.abs(m.hum.WalkSpeed - (m.berserkSet or m.berserkSpeed)) < 0.05 then
					m.hum.WalkSpeed = want
					m.berserkSet = want
				end
				m.def.speed = want
				m.baseSpeed = want
				m.model:SetAttribute("Berserk", math.floor(k * 10 + 0.5) / 10)
			end
			if m.regenerating and now >= (m.regenStop or 0) and m.hum.Health < max then
				(require(script.Parent.MonsterAI) :: any).mend(m, 0.025 * dt, true)
				m.lastHp = m.hum.Health
			end
			if m.shielded and m.shieldAgain and now >= m.shieldAgain and (m.shieldHp or 0) <= 0 then
				m.shieldAgain = math.huge -- (once)
				raiseShield(inst, m, 0.5)
			end
			if m.summoner and now >= (m.summonAt or math.huge) then
				m.summonAt = now + 11
				m.calls = m.calls or {}
				local live = 0
				for _, c in m.calls do
					if hpOf(c) > 0 then
						live += 1
					end
				end
				local root = m.model.PrimaryPart
				if live < 4 and root then
					local at = root.Position
					m.busyUntil = math.max(m.busyUntil or 0, now + 1.3)
					m.model:SetAttribute("Casting", "summon")
					L.fx("monster", { what = "summon", at = v3t(at), r = 6 + (m.def.size or 1) * 2, t = 1.3, c = { 170, 90, 255 } })
					task.delay(1.2, function()
						pcall(function()
							m.model:SetAttribute("Casting", nil)
						end)
						if inst.done or hpOf(m) <= 0 then
							return
						end
						local kinds = packOf(inst, room, 2, 13)
						for k = 1, 2 do
							local a = k * math.pi + math.random()
							local spot = Vector3.new(at.X + math.cos(a) * 7, room.layout.floorY, at.Z + math.sin(a) * 7)
							local add = spawnInto(inst, room, spot, kinds[k], { summoned = true, wave = m.wave })
							if add then
								table.insert(m.calls, add)
							end
						end
						tell(inst)
					end)
				end
			end
		end
	end

	-- TRAPS: a hall can have pressure plates that send spikes up through the floor every few
	-- seconds while its monsters are awake: the ring shows where, a moment before. (A walked
	-- raid's hit harder the higher the rank, with its monsters.)
	local TRAP_DMG = { 14, 24, 40, 70, 120, 220 }
	function D.floorDmg(inst: any): number
		return D.trapDmg(inst) * 0.8
	end
	local function trapDmg(inst: any): number
		return TRAP_DMG[math.clamp(inst.rank, 1, 6)] * (if inst.raid then CURVE_DMG[inst.rank] else 1) * dangerDmg(inst)
	end
	D.trapDmg = trapDmg
	-- THE FLOOR TRAPS of a hall: where they are is settled as the Gate opens, and each is an iron grate you can
	-- see from the door (its mark a second before it goes off is the second warning, not the only one)
	local TRAP_LIT = Color3.fromRGB(255, 150, 60)
	local function trapSpots(inst: any, room: any): { Vector3 }
		if room.trapAt then
			return room.trapAt
		end
		room.trapAt = {}
		if room.kind == "boss" or inst.kind == "break" or room.event == "rest" or room.event == "corridor" or room.event == "gauntlet" or room.event == "ride" or room.event == "quiet" or room.event == "rules" then
			return room.trapAt
		end
		local spawns = room.layout.spawns or {}
		local n = if inst.rank >= 3 then 2 else 1
		if inst.raid and inst.rank >= 5 then
			n = 3
		end
		for i = 1, n do
			local at = spawns[((inst.id * 7 + room.index * 5 + i * 3) % math.max(1, #spawns)) + 1]
			if at and not table.find(room.trapAt, at) then
				table.insert(room.trapAt, at)
			end
		end
		for _, at in room.trapAt do
			local floor = CFrame.new(at.X, room.layout.floorY or at.Y, at.Z)
			local function part(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, round: boolean?)
				local p = Instance.new("Part")
				p.Name = "TrapGrate"
				p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
				p.Shape = if round then Enum.PartType.Cylinder else Enum.PartType.Block
				p.Size, p.CFrame, p.Color, p.Material = size, cf, color, material
				p.Parent = inst.layout.model
			end
			local flat = CFrame.Angles(0, 0, math.rad(90))
			part(Vector3.new(0.14, 12.6, 12.6), floor * CFrame.new(0, 0.12, 0) * flat, Color3.fromRGB(92, 58, 34), Enum.Material.CorrodedMetal, true)
			part(Vector3.new(0.14, 11, 11), floor * CFrame.new(0, 0.17, 0) * flat, Color3.fromRGB(26, 24, 28), Enum.Material.Metal, true)
			for k = -1, 1 do
				part(Vector3.new(if k == 0 then 9 else 7, 0.1, 0.55), floor * CFrame.new(0, 0.26, k * 2.8), TRAP_LIT, Enum.Material.Neon)
			end
		end
		return room.trapAt
	end
	D.trapSpots = trapSpots
	setTraps = function(inst: any, room: any)
		room.traps = {}
		for i, at in trapSpots(inst, room) do
			table.insert(room.traps, { at = at, radius = 6, every = 6.5 + i * 1.3, nextT = os.clock() + 3 + i * 1.7 })
		end
	end
	local function stepTraps(inst: any, room: any, now: number)
		for _, t in room.traps or {} do
			if now >= t.nextT then
				t.nextT = now + t.every
				telegraph(inst, "circle", t.at, { radius = t.radius, source = "trap" }, 1.1, trapDmg(inst), nil)
			end
		end
	end

	-- ── WHAT HAPPENS IN A ROOM (room.event: DungeonBuilder.plan chose it, the builder dressed for it)
	--   ambush    the way back slams shut, and the room's monsters drop in from above (where each
	--             lands is marked a moment before, and it hurts to be under one)
	--   corridor  the trap corridor: its blade slots go off one after another, end to end
	--   hazard    the place's own (DungeonBuilder.HAZARDS): lava cracks erupt, ice slicks freeze,
	--             poison pools boil, rocks fall where you stand; each marked first
	--   collapse  the way on opens at once and the roof starts coming down: get out before it does
	--             (rocks fall where you stand, faster as the time runs out, and at the end what is
	--             still in there is buried)
	--   surge     mana surges: a Hunter's mana flows three times as fast in there, and the
	--             monsters are driven on by it (they hit harder and move faster)
	--   vault     a hoard and its keepers (elites, every one); chests to open when they're down
	--   rest      a quiet room: Health back, a potion for the road, and a moment to breathe
	--   rescue    a Hunter caged by the far wall: clear the room and they fight on with you
	-- Every one of them is marked before it lands (telegraph: a circle, a ring or a line).
	local RESCUED = { "Park Do-hyun", "Seo Ji-won", "Oh Tae-min", "Jang Mi-rae", "Noh Seung-woo", "Kwon Ha-eun", "Bae Joon-ho", "Shin Yu-ri" }
	local CLASSES = { "fighter", "tanker", "ranger", "mage", "healer", "assassin" }
	local function hazardOf(inst: any): any
		return Builder and Builder.HAZARDS and Builder.HAZARDS[inst.theme] or { id = "rocks", shape = "drop", status = "stun" }
	end
	local function sealBehind(inst: any, room: any): BasePart?
		local near = room.layout.near
		if not near or room.index <= 1 then
			return nil
		end
		local ow = (Builder and Builder.OPENING_WIDTH) or 20
		local oh = (Builder and Builder.OPENING_HEIGHT) or 16
		local p = Instance.new("Part")
		p.Name = "Seal"
		p.Anchored = true
		p.Size = Vector3.new(ow + 2, oh + 1, 1.6)
		p.CFrame = if room.layout.nearCF then room.layout.nearCF * CFrame.new(0, (oh + 1) / 2, -0.8) else CFrame.new(near + Vector3.new(0, (oh + 1) / 2, -0.8))
		p.Material = Enum.Material.Neon
		p.Color = if inst.kind == "red" then Color3.fromRGB(255, 52, 58) else Color3.fromRGB(255, 120, 80)
		p.Transparency = 0.35
		p.CastShadow = false
		p.Parent = inst.layout.model or folder
		return p
	end
	-- ── A DOUBLE DUNGEON, WALKED (DungeonBuilder's "double"; Games/BitLeveling/DungeonTypes.DOUBLE) ──
	-- Its first room is the place's own hall and nothing in it moves: the way on is the BLACK DOOR,
	-- pushed open by whoever holds its prompt (DD.push), and a long stair down into the Hollow. The
	-- Hollow's first room is THE ROOM OF THREE RULES: a moment after the first Hunter walks in, the
	-- way back closes behind them (a slab of black stone; anyone still on the stair is brought
	-- through; cine "doorCloses"), and the rules on its wall stand:
	--   lamps     the four lamps are lit in order (see the clue): a lamp out of order is broken
	--   bell      while the bell rings (every 16-22 s, never while the wardens are up) nobody moves
	--   watchers  the stone watchers along the walls are never struck (a blow on one, any blow)
	-- Breaking one PUNISHES the party: the lamps go out, a ring of cold falls where the one who broke
	-- it stands, and the wardens wake (a pack of the place's own monsters, to be put down before a
	-- lamp can be lit again). Following them OPENS THE WAY: the third lamp lit, the watchers crumble
	-- and the door on opens. There is no way out (Dungeon's leave refuses, as in a Red Gate) until
	-- the boss is down or the party falls. Each Hunter keeps their own: the rules read to them on
	-- their own (the board's prompt), what they broke on their own record, their own Hollow Cache
	-- at the end (DD.reward: personal loot, a carried Hunter's at their own rank), their own line on
	-- the life's record.
	local DOUBLE = (Builder and Builder.DOUBLE) or {
		name = "The Hollow Below", lamps = { "moon", "star", "sun" },
		rules = { { id = "lamps", text = "Light the lamps in order: moon, star, sun.", why = "A lamp was lit out of order." }, { id = "bell", text = "When the bell rings, stand still.", why = "Someone moved while the bell rang." }, { id = "watchers", text = "Never strike a watcher.", why = "Someone struck a watcher." } },
		reward = { name = "The Hollow Cache", minStars = 3, shinyBoost = 10, pay = 4 },
	}
	local DD: any = { BELL = { 16, 22 }, BELL_HOLD = 2.5, BELL_GRACE = 1, MOVE = 3, CLOSE_AFTER = 2.5, BREAK_COOL = 3 }
	D.double = DD
	DD.DOUBLE = DOUBLE
	local function ruleOf(id: string): any
		for _, r in DOUBLE.rules or {} do
			if r.id == id then
				return r
			end
		end
		return { id = id, text = id, why = "A rule was broken." }
	end
	local function rootOfPlayer(player: any): BasePart?
		local ch = player and player.Character
		return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	end
	local function flatGap(a: Vector3, b: Vector3): number
		return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	local function insideLayout(layout: any, p: Vector3): boolean
		local off = p - layout.center
		return math.abs(off.X) <= layout.size.X / 2 + 1 and math.abs(off.Z) <= layout.size.Y / 2 + 1
	end
	local function aliveIn(room: any): number
		local n = 0
		for _, m in room.monsters or {} do
			if hpOf(m) > 0 then
				n += 1
			end
		end
		return n
	end
	-- (the player whose life struck a blow)
	local function playerOfLife(inst: any, life: any): Player?
		if not life then
			return nil
		end
		for player in inst.players do
			local s = S.sessions[player]
			if s and s.profile and s.profile.Data and s.profile.Data.life == life then
				return player
			end
		end
		return nil
	end
	local function prompt(parent: Instance, action: string, object: string, hold: number, fn: (Player) -> ()): any
		local p = Instance.new("ProximityPrompt")
		p.ActionText = action
		p.ObjectText = object
		p.HoldDuration = hold
		p.MaxActivationDistance = 14
		p.RequiresLineOfSight = false
		p.Triggered:Connect(fn)
		p.Parent = parent
		return p
	end

	-- THE QUIET HALL: nothing comes; the black door waits to be pushed
	function DD.quiet(inst: any, room: any)
		room.waitPush = true
        if room.layout.grove and not room.huntDone then
            fxTo(inst,"story",{who="BLACKPINE",line="Survive three S-rank packs. Stay together and use the trees for cover.",tone="danger"})
            return
        end
		fxTo(inst, "story", { who = "", line = if room.huntDone then "The hunt ends. Push the black door." else "Nothing moves in here. No monsters, no sound. It's far too quiet.", tone = "plain" })
		task.delay(3.5, function()
			if not inst.done and not room.pushed then
				fxTo(inst, "story", { who = "", line = "At the far end there's a door of black stone, and cold coming off it.", tone = "plain" })
			end
		end)
		local door = room.door
		if door then
			room.pushPrompt = prompt(door, "Push the black door", "The Black Door", 1.5, function(player: Player)
				DD.push(inst, room, player)
			end)
		end
	end
	function DD.push(inst: any, room: any, player: Player): boolean
		if (room.layout.grove and not room.huntDone) or room.pushed or inst.done or byPlayer[player] ~= inst or inst.players[player] ~= "in" then
			return false
		end
		room.pushed = true
		room.pushedBy = player
		if room.pushPrompt then
			pcall(function()
				room.pushPrompt.Enabled = false
			end)
		end
		fxTo(inst, "story", { who = "", line = player.Name .. " pushes the black door. It grinds open on a long stair down into the cold.", tone = "danger" })
		tell(inst)
		return true
	end

	-- THE ROOM OF THREE RULES
	function DD.rulesStart(inst: any, room: any, now: number)
		room.rules = { phase = "closing", closeAt = now + DD.CLOSE_AFTER, lit = 0, breaks = 0, broken = {}, by = {}, rings = 0, watchers = {}, lamps = {} }
		fxTo(inst, "story", { who = "", line = "The stair ends in a room of black stone. It's cold enough to see your breath.", tone = "plain" })
		tell(inst)
	end
	-- the way back closes behind them; whoever is still on the stair is brought through
	function DD.close(inst: any, room: any, now: number)
		local st = room.rules
		st.phase = "posted"
		local L0 = room.layout
		local near = L0.near or (L0.center + Vector3.new(0, 0, L0.size.Y / 2))
		local dir = Vector3.new(L0.center.X - near.X, 0, L0.center.Z - near.Z)
		dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.new(0, 0, -1)
		local ow = (Builder and Builder.OPENING_WIDTH) or 20
		local oh = (Builder and Builder.OPENING_HEIGHT) or 16
		local slab = Instance.new("Part")
		slab.Name = "HollowSeal"
		slab.Anchored = true
		slab.Size = Vector3.new(ow + 2, oh + 1, 3)
		local sealPos = near + Vector3.new(0, (oh + 1) / 2, 0) - dir * 1.6
		slab.CFrame = CFrame.new(sealPos)
		slab.Color = Color3.fromRGB(18, 18, 24)
		slab.Material = Enum.Material.Basalt
		slab:SetAttribute("Seal", true)
		slab.Parent = inst.layout.model or folder
		room.closedSeal = slab
		for player, ps in inst.players do
			local root = rootOfPlayer(player)
			if ps == "in" and root and not insideLayout(L0, root.Position) then
				local to = near + dir * (12 + (player.UserId % 5) * 2) + Vector3.new(0, 3, 0)
				root.CFrame = CFrame.new(to)
				pcall(function()
					root.Position = to
				end)
				L.event:FireClient(player, { fx = "story", who = "", line = "Something pulls you down the last steps. The stone closes right behind you.", tone = "danger" })
			end
		end
		inst.sealedIn = true
		cineTo(inst, { kind = "doorCloses", at = v3t(sealPos), look = v3t(L0.center + Vector3.new(0, 6, 0)), title = "THE DOOR CLOSES", sub = DOUBLE.name, rank = inst.rank, hold = 3 })
		fxTo(inst, "sealed", { at = v3t(sealPos) })
		-- the rules, read out once the door is shut (and on the board, for anyone to read again)
		local lines = { { line = "Behind you the black stone has closed. There is no handle on this side.", tone = "danger" }, { line = "Words are cut into the far wall: THE RULES OF THIS ROOM.", tone = "plain" } }
		for k, r in DOUBLE.rules do
			table.insert(lines, { line = string.format("Rule %d: %s", k, if r.id=="lamps" and L0.rules and L0.rules.clue then L0.rules.clue else r.text), tone = "plain" })
		end
		local delay = 3.2
		for _, l in lines do
			task.delay(delay, function()
				if not inst.done then
					fxTo(inst, "story", { who = "", line = l.line, tone = l.tone })
				end
			end)
			delay += 2.2
		end
		-- the lamps take a hand to light; the board reads the rules to whoever asks
		for _, lamp in (L0.rules and L0.rules.lamps) or {} do
			local own = { id = lamp.id, flame = lamp.flame, lit = false, color = lamp.color, at = lamp.at }
			table.insert(st.lamps, own)
			if lamp.flame then
				own.prompt = prompt(lamp.flame, "Light the lamp", "The " .. string.upper(string.sub(lamp.id, 1, 1)) .. string.sub(lamp.id, 2) .. " lamp", 0.6, function(player: Player)
					DD.light(inst, room, lamp.id, player)
				end)
			end
		end
		local board = L0.rules and L0.rules.board
		if board then
			prompt(board, "Read the rules", "The Rules", 0, function(player: Player)
				DD.read(inst, player)
			end)
		end
		-- the watchers: the place's own monsters, gone to stone on their plinths (they never move)
		local spots = (L0.rules and L0.rules.watchers) or {}
		local kinds = packOf(inst, room, #spots, 53)
		for i, at in spots do
			local m = spawnInto(inst, room, at, kinds[i])
			if m then
				local k = table.find(room.monsters, m)
				if k then
					table.remove(room.monsters, k)
					room.total = math.max(0, (room.total or 1) - 1)
				end
				DD.stone(inst, room, m)
				table.insert(st.watchers, m)
			end
		end
		st.nextBell = now + 12
		tell(inst)
	end
	-- a watcher: stone, still, untouchable, and a rule
	function DD.stone(inst: any, room: any, m: any)
		m.watcher = true
		m.busyUntil = math.huge
		m.cool = math.huge
		m.def.aggro = 0
		m.def.dmg = 0
		m.hum.WalkSpeed = 0
		m.hum.MaxHealth = 1e6
		m.hum.Health = 1e6
		pcall(function()
			m.hum.DisplayName = "Watcher"
		end)
		m.guard = function(_m: any, _amount: number, _crit: boolean?, life: any): (number, boolean?)
			DD.breakRule(inst, room, "watchers", playerOfLife(inst, life))
			return 0, false
		end
		pcall(function()
			m.model:SetAttribute("Watcher", true)
			for _, p in m.model:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 1 then
					p.Color = Color3.fromRGB(70, 74, 86)
					p.Material = Enum.Material.Slate
				end
			end
			local hl = Instance.new("Highlight")
			hl.Name = "WatcherGlow"
			hl.FillTransparency = 1
			hl.OutlineColor = Color3.fromRGB(150, 200, 255)
			hl.OutlineTransparency = 0.4
			hl.DepthMode = Enum.HighlightDepthMode.Occluded
			hl.Parent = m.model
		end)
	end
	-- the rules read to one Hunter on their own
	function DD.read(inst: any, player: Player)
		if byPlayer[player] ~= inst then
			return
		end
        local room=inst.rooms[inst.at]
        local clue=room and room.layout.rules and room.layout.rules.clue
        for k,r in DOUBLE.rules do
            task.delay((k-1)*3.1,function()
                if byPlayer[player]==inst and not inst.done then
                    L.event:FireClient(player,{fx="story",who="RULE "..k,line=if r.id=="lamps" and clue then clue else r.text,tone="plain"})
                end
            end)
        end
	end
	function DD.light(inst: any, room: any, id: string, player: Player): boolean
		local st = room.rules
		if not st or st.phase ~= "posted" or room.solved or inst.done or byPlayer[player] ~= inst or inst.players[player] ~= "in" then
			return false
		end
		if aliveIn(room) > 0 then
			L.event:FireClient(player, { fx = "story", who = "", line = "Not while the wardens are up. Bring them down first.", tone = "danger" })
			return false
		end
		local lamp = nil
		for _, l in st.lamps do
			if l.id == id then
				lamp = l
			end
		end
		if not lamp or lamp.lit then
			return false
		end
		local order = (room.layout.rules and room.layout.rules.order) or DOUBLE.lamps or { "moon", "star", "sun" }
		if order[st.lit + 1] ~= id then
			return DD.breakRule(inst, room, "lamps", player)
		end
		lamp.lit = true
		st.lit += 1
		pcall(function()
			lamp.flame.Material = Enum.Material.Neon
			lamp.flame.Color = lamp.color or Color3.new(1, 1, 1)
			lamp.flame.Transparency = 0
			local l = Instance.new("PointLight")
			l.Name = "Lit"
			l.Color = lamp.color or Color3.new(1, 1, 1)
			l.Range = 30
			l.Brightness = 2
			l.Parent = lamp.flame
		end)
		fxTo(inst, "story", { who = "", line = string.format("%s lights the %s lamp (%d of %d).", player.Name, id, st.lit, #order), tone = "party" })
		if st.lit >= #order then
			DD.solve(inst, room)
		end
		tell(inst)
		return true
	end
	-- a rule broken: the lamps go out, cold falls where the one who broke it stands, the wardens wake
	function DD.breakRule(inst: any, room: any, id: string, player: Player?): boolean
		local st = room.rules
		local now = os.clock()
		if not st or st.phase ~= "posted" or room.solved or inst.done or now < (st.cool or 0) then
			return false
		end
		st.cool = now + DD.BREAK_COOL
		st.breaks += 1
		st.broken[id] = (st.broken[id] or 0) + 1
		inst.rulesBroken = (inst.rulesBroken or 0) + 1
		if player then
			st.by[player] = (st.by[player] or 0) + 1
		end
		st.lit = 0
		for _, lamp in st.lamps do
			lamp.lit = false
			pcall(function()
				lamp.flame.Material = Enum.Material.Glass
				lamp.flame.Color = Color3.fromRGB(44, 48, 60)
				lamp.flame.Transparency = 0.15
				local l = lamp.flame:FindFirstChild("Lit")
				if l then
					l:Destroy()
				end
			end)
		end
		local rule = ruleOf(id)
		fxTo(inst, "story", { who = "", line = tostring(rule.why) .. " The lamps go out. The wardens wake.", tone = "danger" })
		fxTo(inst, "ruleBroken", { rule = id, at = v3t(room.layout.center) })
		-- the cold, where the one who broke it stands
		local root = player and rootOfPlayer(player)
		if root then
			local p = root.Position
			telegraph(inst, "circle", Vector3.new(p.X, room.layout.floorY, p.Z), { radius = 9, source = "hazard", status = "weaken" }, 1.2, trapDmg(inst) * 1.5, nil)
		end
		-- the wardens: a pack of the place's own, by the watchers
		local spawns = room.layout.spawns or {}
		local n = math.min(#spawns, 2 + math.floor(inst.rank / 2) + math.max(0, playersIn(inst) - 1) + (if inst.danger then 1 else 0))
		local kinds = packOf(inst, room, n, 31 + st.breaks)
		for i = 1, n do
			spawnInto(inst, room, spawns[((st.breaks * 5 + i * 3) % #spawns) + 1], kinds[i], { wave = 1 })
		end
		st.nextBell = math.max(st.nextBell or 0, now + 8)
		tell(inst)
		return true
	end
	function DD.solve(inst: any, room: any)
		local st = room.rules
		room.solved = true
		st.phase = "solved"
		st.bell = nil
		for _, m in st.watchers do
			local r = m.model and m.model.PrimaryPart
			if r then
				fxTo(inst, "kill", { at = v3t(r.CFrame.Position), rank = inst.rank })
			end
			pcall(Npcs.removeMonster, m)
		end
		st.watchers = {}
		for _, lamp in st.lamps do
			if lamp.prompt then
				pcall(function()
					lamp.prompt.Enabled = false
				end)
			end
		end
		fxTo(inst, "story", { who = "", line = if st.breaks == 0 then "The four lamps burn together. The watchers crumble to dust, and the way on opens. You kept every rule." else "The four lamps burn together. The watchers crumble to dust, and the way on opens.", tone = "party" })
	end
	-- each step of the room: the door closing, the bell
	function DD.rulesStep(inst: any, room: any, now: number)
		local st = room.rules
		if not st then
			return
		end
		if st.phase == "closing" then
			if now >= st.closeAt then
				DD.close(inst, room, now)
			end
			return
		end
		if st.phase ~= "posted" or room.solved then
			return
		end
		-- (the lamps can't be lit while the wardens are up)
		local fighting = aliveIn(room) > 0
		for _, lamp in st.lamps do
			if lamp.prompt then
				local want = not fighting and not lamp.lit
				if lamp.prompt.Enabled ~= want then
					pcall(function()
						lamp.prompt.Enabled = want
					end)
				end
			end
		end
		local bell = st.bell
		if bell then
			if now >= bell.from and not bell.pos then
				bell.pos = {}
				for _, player in standing(inst) do
					local root = rootOfPlayer(player)
					if root then
						bell.pos[player] = root.Position
					end
				end
			elseif bell.pos and now <= bell.to and not bell.broke then
				for player, was in bell.pos do
					local root = rootOfPlayer(player)
					if root and inst.players[player] == "in" and flatGap(root.Position, was) > DD.MOVE then
						bell.broke = true
						DD.breakRule(inst, room, "bell", player)
						break
					end
				end
			end
			if now > bell.to then
				st.bell = nil
				st.nextBell = now + DD.BELL[1] + ((inst.id * 7 + st.rings * 5) % (DD.BELL[2] - DD.BELL[1] + 1))
				if not bell.broke then
					fxTo(inst, "story", { who = "", line = "The bell falls quiet. You can move again.", tone = "plain" })
				end
				tell(inst)
			end
		elseif fighting then
			st.nextBell = math.max(st.nextBell or 0, now + 6)
		elseif now >= (st.nextBell or math.huge) then
			st.rings += 1
			st.bell = { from = now + DD.BELL_GRACE, to = now + DD.BELL_GRACE + DD.BELL_HOLD }
			local bp = room.layout.rules and room.layout.rules.bell
			fxTo(inst, "bell", { at = v3t(if bp then bp.CFrame.Position else room.layout.center) })
			fxTo(inst, "story", { who = "", line = "The bell rings. Stand still!", tone = "danger" })
			tell(inst)
		end
	end
	-- what the room asks right now (the HUD's objective)
	function DD.objective(inst: any, room: any): string?
		if room.event == "quiet" then
			if room.layout.grove and not room.huntDone then return string.format("Survive Blackpine • S rank • Pack %d/3",room.wave or 1) end
            return if room.pushed then "The black door is open: go down" else "Find the way on: push the black door"
		end
		local st = room.rules
		if room.event ~= "rules" or not st then
			return nil
		end
		if st.phase == "closing" then
			return "Everyone in: the way back is closing"
		elseif room.solved then
			return "The way on is open"
		elseif aliveIn(room) > 0 then
			return "A rule was broken: bring down the wardens"
		elseif st.bell then
			return "The bell is ringing: STAND STILL"
		end
		return string.format("Follow the rules: light the lamps in order (%d of %d lit)", st.lit, #st.lamps)
	end
	-- THE END of a Double Dungeon walked out of: a line on each life's record (and its counts)
	function DD.record(inst: any, outcome: string)
		if inst.kind ~= "double" or outcome ~= "won" then
			return
		end
		local rules = nil
		for _, room in inst.rooms do
			if room.rules then
				rules = room.rules
			end
		end
		for player, st in inst.players do
			local life = if st ~= "fled" then lifeOfPlayer(player) else nil
			if life then
				local key = tostring(life.id)
				local report = inst.reports[key] or sim.newReport()
				inst.reports[key] = report
				local mine = rules and rules.by[player] or 0
				local line = if rules and rules.breaks == 0
					then "You walked out of a Double Dungeon. Under the first hall there was a second, and three rules on its wall. Nobody broke one."
					elseif mine == 1 then "You walked out of a Double Dungeon. Under the first hall there was a second, and three rules on its wall. You broke one of them once, and it cost you."
					elseif mine > 1 then string.format("You walked out of a Double Dungeon. Under the first hall there was a second, and three rules on its wall. You broke them %d times, and it cost you.", mine)
					else "You walked out of a Double Dungeon. Under the first hall there was a second, and three rules on its wall. Not everyone kept them."
				sim:applyResult(life, { log = line }, report)
				pcall(function()
					local gw = HW.state(life)
					gw.counts = gw.counts or {}
					gw.counts.doubleWalked = (gw.counts.doubleWalked or 0) + 1
					-- (the title "The Second Hall", on the player's record)
					if L.progCount then
						pcall(L.progCount, player, "doubleClears", 1)
					end
					if rules and rules.breaks == 0 then
						gw.counts.doubleClean = (gw.counts.doubleClean or 0) + 1
					end
				end)
			end
		end
	end

	startEvent = function(inst: any, room: any)
		local ev = room.event
		if not ev or not inst.raid then
			return
		end
		local now = os.clock()
		-- (a Double Dungeon's two rooms: DD, above)
		if ev == "quiet" then
			DD.quiet(inst, room)
			return
		elseif ev == "rules" then
			DD.rulesStart(inst, room, now)
			return
		end
		local c = room.layout.center
		local floorY = room.layout.floorY
		if ev == "ambush" then
			-- the way back slams shut; where they'll land is marked, then they drop in
			room.seal = sealBehind(inst, room)
			fxTo(inst, "sealed", { at = v3t(room.layout.near or c) })
			fxTo(inst, "story", { who = "", line = "The way back slams shut. Something is coming down from above!", tone = "danger" })
			local here = standingAt(inst)
			local list = table.clone(room.layout.spawns or {})
			-- (round the Hunters, but never right on top of them)
			table.sort(list, function(a: Vector3, b: Vector3): boolean
				local da, db = nearestTo(here, a), nearestTo(here, b)
				return (if da < 12 then da + 1000 else da) < (if db < 12 then db + 1000 else db)
			end)
			local count = room.waves[1] or 0
			local spots = {}
			for i = 1, math.min(count, #list) do
				spots[i] = list[i]
				telegraph(inst, "circle", Vector3.new(list[i].X, floorY, list[i].Z), { radius = 6, source = "ambush" }, 1.4, trapDmg(inst) * 0.8, nil)
			end
			room.dropping = true
			task.delay(1.4, function()
				room.dropping = false
				if inst.done or room.state ~= "active" then
					return
				end
				startWave(inst, room, 1, #spots, spots)
				tell(inst)
			end)
		elseif ev == "corridor" then
			room.blades = room.layout.hazards or {}
			room.bladeK = 1
			room.nextBlade = now + 2
		elseif ev == "gauntlet" then
			-- A RUN: the way on opens now, the blades go off faster and faster, and at the end of
			-- the clock the whole run is swept; get to the far end before it is
			room.blades = room.layout.hazards or {}
			room.bladeK = 1
			room.nextBlade = now + 1.5
			local d = room.layout.size.Y
			room.runFor = math.clamp(10 + d / 11, 22, 52)
			room.runAt = now + room.runFor
			if room.door then
				local dp = room.door.Position
				room.door:Destroy()
				room.door = nil
				fxTo(inst, "door", { room = room.index, at = v3t(dp) })
			end
			fxTo(inst, "story", { who = "", line = "The run is armed. Get to the far end before it sweeps clean!", tone = "danger" })
		elseif ev == "hazard" then
			room.nextHazard = now + 3
		elseif ev == "ride" and D.ride then
			D.ride.start(inst, room, now)
		elseif ev == "collapse" then
			-- the way on is open from the start: the time it gives you is the room's length
			local d = room.layout.size.Y
			room.collapseFor = math.clamp(16 + d / 9, 28, 60)
			room.collapseAt = now + room.collapseFor
			room.nextRock = now + 2.5
			if room.door then
				local dp = room.door.Position
				room.door:Destroy()
				room.door = nil
				fxTo(inst, "door", { room = room.index, at = v3t(dp) })
			end
			fxTo(inst, "story", { who = "", line = "The roof is giving way. Get through before it comes down!", tone = "danger" })
		elseif ev == "surge" then
			fxTo(inst, "story", { who = "", line = "Mana surges in here. Yours flows fast. So does theirs.", tone = "danger" })
		elseif ev == "vault" then
			-- its keepers: elites, every one
			local n = math.min(#(room.layout.spawns or {}), 2 + math.floor(inst.rank / 2))
			local kinds = packOf(inst, room, n, 21)
			local spawns = room.layout.spawns or {}
			local list = AFFIXES[inst.rank]
			for i = 1, n do
				local m = spawnInto(inst, room, spawns[math.clamp(math.floor((i - 0.5) * #spawns / n) + 1, 1, #spawns)], kinds[i], { wave = 1 })
				if m then
					makeElite(inst, m, list[((inst.id + i * 3) % #list) + 1])
				end
			end
			room.wave = 1
			fxTo(inst, "story", { who = "", line = "A hoard. And something left to keep it.", tone = "danger" })
		elseif ev == "rest" then
			-- a moment to breathe: Health back, a potion for the road
			room.restUntil = now + 4
			for _, player in standing(inst) do
				local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
				if h then
					h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * (if inst.danger then DANGER.rest else 0.4))
				end
				local w = L.walking[player]
				if w and (w.potions or 0) < potionsOf(inst) + packOfPotions(player) and not (L.powers and L.powers.dry(player)) then
					w.potions = (w.potions or 0) + 1
					pcall(function()
						player.Character:SetAttribute("Potions", w.potions)
					end)
				end
			end
			fxTo(inst, "rest", { at = v3t(room.layout.restSpot or c) })
			fxTo(inst, "story", { who = "", line = "A quiet room. Nothing moves in here. Catch your breath.", tone = "party" })
		elseif ev == "rescue" then
			-- a Hunter in a cage: they shout, and they can't be reached by what's in here till it's over
			local spot = room.layout.cageSpot
			if spot and Npcs.responder then
				local k = (inst.id * 7 + room.index) % #RESCUED + 1
				local who = inst.way and D.ways and D.ways.captive(inst) or { name = RESCUED[k], key = "rescued:" .. inst.id .. ":" .. room.index, class = CLASSES[(inst.id + room.index) % #CLASSES + 1], rank = inst.rank }
				local ok, r = pcall(Npcs.responder, "hunter", spot + Vector3.new(0, 3, 0), c, lookFor(who))
				if ok and r then
					r.kind = "captive"
					r.fighter = false
					r.hum.WalkSpeed = 0
					r.model.Name = who.name
					r.model:SetAttribute("Captive", who.name)
					room.captive = { r = r, who = who }
					inst.extras = inst.extras or {}
					table.insert(inst.extras, r)
					fxTo(inst, "story", { who = who.name, line = who.calls or "Over here! Get rid of them and get me out of this!", tone = "party" })
				end
			end
		end
	end

	-- each step of an awake room's event
	local function stepEvent(inst: any, room: any, now: number)
		local ev = room.event
		if not ev or not inst.raid or room.holdUntil then
			return
		end
		if ev == "rules" then
			DD.rulesStep(inst, room, now)
			return
		elseif ev == "quiet" then
			return
		elseif ev == "ride" then
			if D.ride then
				D.ride.step(inst, room, now)
			end
			return
		end
		local layout = room.layout
		local floorY = layout.floorY
		local here = standingAt(inst)
		local function inRoom(p: Vector3): boolean
			local off = p - layout.center
			return math.abs(off.X) <= layout.size.X / 2 + 1 and math.abs(off.Z) <= layout.size.Y / 2 + 1
		end
		local hz = hazardOf(inst)
		local dmg = trapDmg(inst)
		-- rocks where you stand (a falling-rocks hazard, a collapsing roof)
		local roofY = floorY + (tonumber(layout.height) or 40) - 1
		local function rocks(n: number, radius: number, after: number, mult: number)
			local k = 0
			for _, p in here do
				if inRoom(p) and k < n then
					k += 1
					local j = Vector3.new(math.random(-6, 6), 0, math.random(-6, 6))
					local at = Vector3.new(p.X, floorY, p.Z) + j
					telegraph(inst, "circle", at, { radius = radius, source = "hazard", status = "stun" }, after, dmg * mult, nil)
					-- (and a real stone comes down on the mark)
					dropRock(inst, at, radius, after, roofY)
				end
			end
		end
		if ev == "corridor" then
			local blades = room.blades or {}
			if #blades > 0 and now >= (room.nextBlade or 0) then
				room.nextBlade = now + 0.7
				local b = blades[room.bladeK]
				room.bladeK = room.bladeK % #blades + 1
				telegraph(inst, "line", b.at, { dir = b.dir, length = b.length, width = b.width or 6, source = "trap", status = "bleed" }, 1.0, dmg * 1.1, nil)
			end
		elseif ev == "hazard" then
			if now >= (room.nextHazard or 0) then
				room.nextHazard = now + math.max(3.2, 6 - inst.rank * 0.35) + math.random() * 1.5
				local list = layout.hazards or {}
				if hz.shape == "drop" or (list[1] and list[1].shape == "drop") then
					rocks(2, 7, 1.3, 0.9)
				else
					-- a few of the marked spots go off: the ones nearest the Hunters first
					local spots = table.clone(list)
					table.sort(spots, function(a: any, b: any): boolean
						return nearestTo(here, a.at) < nearestTo(here, b.at)
					end)
					for i = 1, math.min(#spots, if hz.shape == "line" then 2 else 3) do
						local h = spots[i]
						if h.shape == "line" then
							telegraph(inst, "line", h.at, { dir = h.dir, length = h.length, width = h.width or 8, source = "hazard", status = hz.status }, 1.3, dmg * 1.2, nil)
						elseif h.shape == "circle" then
							telegraph(inst, "circle", h.at, { radius = h.radius, source = "hazard", status = hz.status }, 1.3, dmg * 0.9, nil)
						end
					end
				end
			end
		elseif ev == "gauntlet" then
			local left = (room.runAt or now) - now
			local blades = room.blades or {}
			if #blades > 0 and now >= (room.nextBlade or 0) and left > 0 then
				room.nextBlade = now + (if left < 8 then 0.3 else 0.45)
				local bl = blades[room.bladeK]
				room.bladeK = room.bladeK % #blades + 1
				telegraph(inst, "line", bl.at, { dir = bl.dir, length = bl.length, width = bl.width or 6, source = "trap", status = "bleed" }, 0.9, dmg * 1.1, nil)
			end
			if left <= 0 and not room.swept then
				room.swept = true
				fxTo(inst, "story", { who = "", line = "The run sweeps clean!", tone = "danger" })
				local maxHp = 0
				for _, player in standing(inst) do
					local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
					maxHp = math.max(maxHp, h and h.MaxHealth or 0)
				end
				telegraph(inst, "line", layout.center + Vector3.new(0, 0, layout.size.Y / 2), { dir = Vector3.new(0, 0, -1), length = layout.size.Y, width = layout.size.X, source = "trap", status = "bleed" }, 1.2, math.max(dmg * 3, maxHp * 0.35), nil)
			end
			if math.floor(left) ~= room.toldLeft then
				room.toldLeft = math.floor(left)
				if room.toldLeft % 5 == 0 or room.toldLeft <= 5 then
					tell(inst)
				end
			end
		elseif ev == "collapse" then
			local left = (room.collapseAt or now) - now
			if now >= (room.nextRock or 0) and left > 2 then
				room.nextRock = now + math.max(0.9, 2.4 * left / (room.collapseFor or 40) + 0.6)
				rocks(2, 7, 1.2, 0.8)
			end
			if left <= 3.2 and not room.warned then
				room.warned = true
				fxTo(inst, "story", { who = "", line = "It's coming down!", tone = "danger" })
				local radius = math.min(layout.size.X, layout.size.Y) / 2 + 4
				local maxHp = 0
				for _, player in standing(inst) do
					local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
					maxHp = math.max(maxHp, h and h.MaxHealth or 0)
				end
				telegraph(inst, "circle", Vector3.new(layout.center.X, floorY, layout.center.Z), { radius = radius, source = "collapse", status = "stun" }, math.max(0.5, left), math.max(dmg * 3, maxHp * 0.45), nil)
				-- (the roof itself: big stones all over the floor, each with its shadow first)
				local half = Vector3.new(layout.size.X / 2 - 12, 0, layout.size.Y / 2 - 12)
				for k = 1, 9 do
					local fx, fz = ((k * 37) % 100) / 100 * 2 - 1, ((k * 61 + 23) % 100) / 100 * 2 - 1
					local at = Vector3.new(layout.center.X + fx * half.X, floorY, layout.center.Z + fz * half.Z)
					dropRock(inst, at, 10, math.max(0.5, left) + (k % 3) * 0.15, roofY)
				end
			end
			-- (once the countdown is shown, it's kept fresh)
			if math.floor(left) ~= room.toldLeft then
				room.toldLeft = math.floor(left)
				if room.toldLeft % 5 == 0 or room.toldLeft <= 5 then
					tell(inst)
				end
			end
		elseif ev == "surge" then
			for _, player in standing(inst) do
				local ch = player.Character
				local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root then
					local want = if inRoom(root.Position) then 3 else nil
					if ch:GetAttribute("ManaSurge") ~= want then
						ch:SetAttribute("ManaSurge", want)
					end
				end
			end
		end
	end
	D.stepEvent = stepEvent
	local function endSurge(inst: any)
		for player in inst.players do
			pcall(function()
				if player.Character then
					player.Character:SetAttribute("ManaSurge", nil)
				end
			end)
		end
	end

	-- CHESTS: a cleared hall sometimes leaves one, and the boss always does (a bigger one). Each
	-- Hunter in there can open it once: mana crystals' worth of money, sometimes a potion for
	-- the road, and rarely a weapon (the boss's hoard more often, two stars or more: Hunter/Drops).
	local CHEST_PAY = { 1, 2, 4, 8, 16, 40 }
	-- what came in since the last look: one small line each at the side (client/UI/Pickups), and the sum so
	-- far. said: a pop-up has named it already, so only the sum moves
	function D.haulNews(inst: any, player: Player, said: boolean?): any
		if not L.haul then
			return nil
		end
		local w = L.walking[player]
		local ok, news, list = pcall(if said then L.haul.said else L.haul.tick, inst, player, w and w.potions)
		if ok and news then
			news.fx = "got"
			L.event:FireClient(player, news)
			-- (with friends: the best thing of it, by its name, on the others' side too. Never money or stones)
			local top = G.isGroup(inst) and list and list[1]
			if top and top.kind == "item" then
				for _, p in standing(inst) do
					if p ~= player then
						L.event:FireClient(p, { fx = "mateGot", name = G.nameOf(player), item = { kind = "item", id = top.id, name = top.name, rank = top.rank } })
					end
				end
			end
		elseif not ok then
			warn("[Dungeon] the haul: " .. tostring(news))
		end
		return ok and news or nil
	end
	local Drops = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")).Hunter.Drops) :: any
	local ChestStand = require(script.Parent:WaitForChild("ChestStand")) :: any
	local function spawnChest(inst: any, at: Vector3, floorY: number, big: boolean, rare: string?)
		-- (how it looks and which way it stands: HunterLive/ChestStand; it opens on each player's own screen: client/ChestShow)
		local model, body = ChestStand.chest(inst, at, floorY, big, rare, folder)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Open"
		prompt.ObjectText = if rare == "enchanted" then ENCHANTED.reward.name elseif rare == "red" then tostring(RED.reward.name) elseif rare then tostring((DOUBLE.reward or {}).name or "A rare cache") elseif big then "The boss's hoard" else "A chest"
		prompt.HoldDuration = 0.6
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = body
		model:SetAttribute("Chest", if rare then rare elseif big then "boss" else "room")
		local chest = { model = model, opened = {}, big = big, body = body, inst = inst, rare = rare }
		inst.chests = inst.chests or {}
		table.insert(inst.chests, chest)
		prompt.Triggered:Connect(function(player: Player)
			D.openChest(chest, player)
		end)
		return chest
	end
	D.spawnChest = spawnChest
	-- where a boss's chests stand: a row across the way you came in, the first in the middle, 11 studs apart, none in a
	-- wall and none in the way out
	function D.hoardSpots(room: any, at: Vector3, n: number): { Vector3 }
		local layout = room.layout
		local c = layout.center
		local near = layout.near or (c + Vector3.new(0, 0, layout.size.Y / 2))
		local way = Vector3.new(near.X - c.X, 0, near.Z - c.Z)
		way = if way.Magnitude > 1 then way.Unit else Vector3.new(0, 0, 1)
		local side = Vector3.new(-way.Z, 0, way.X)
		local halfX, halfZ = layout.size.X / 2 - 5, layout.size.Y / 2 - 5
		local exit = c:Lerp(Vector3.new(near.X, c.Y, near.Z), 0.45)
		local function good(p: Vector3): boolean
			return math.abs(p.X - c.X) <= halfX and math.abs(p.Z - c.Z) <= halfZ and Vector3.new(p.X - exit.X, 0, p.Z - exit.Z).Magnitude >= 10
		end
		local out = { at }
		for _, off in { side * 11, side * -11, side * 22, side * -22, way * -11, way * 11 } do
			if #out >= n then
				break
			elseif good(at + off) then
				table.insert(out, at + off)
			end
		end
		while #out < n do -- (no room at all: they still all come)
			table.insert(out, at + side * (4 * #out))
		end
		return table.move(out, 1, n, 1, {})
	end
	-- a Hunter opens a chest (each once): money, sometimes a weapon, sometimes a potion
	function D.openChest(chest: any, player: Player): boolean
		local inst = chest.inst
		local big = chest.big
		if byPlayer[player] ~= inst or chest.opened[player] or chest.locked then
			return false
		end
        if inst.players[player]~="in" then return false end
		local session = S.sessions[player]
		local life = session and L.lifeOf(session)
		if not life or not life.alive then
			return false
		end
        chest.opened[player]=true
        local prompt=chest.body:FindFirstChildWhichIsA("ProximityPrompt")
		local w = L.walking[player]
		-- (what you picked up off the floor a moment ago keeps its small line: said before this is counted)
		D.haulNews(inst, player)
		local had = S.opened.have(life)
		local report = sim.newReport and sim.newReport() or { entries = {} }
		-- (a carried Hunter's chest is worth what it would be at their own rank: Engine/Carry)
		local lootRank, mult = G.lootOf(inst, player)
		mult *= sim:lootMult(life) -- (the difficulty's loot)
		local pay = math.max(1, math.floor(CHEST_PAY[math.clamp(lootRank, 1, 6)] * (if big then 3 else 1) * mult * (inst.haul or 1) + 0.5))
		local result: any = { money = pay, log = if big then string.format("You opened the boss's hoard: %s in mana stones.", cash(pay)) else string.format("You found a chest in the Gate: %s in mana stones.", cash(pay)) }
		local wayMore = nil
		if chest.way then
			-- THE WAY'S OWN CHEST: what was on the board, and nothing else (server/HunterLive/DungeonWays)
			local okW, wayPay, more = pcall(D.ways.open, chest, player, session, life, result)
			if not okW then
				chest.opened[player] = nil
				warn("[Dungeon] the way's chest: " .. tostring(wayPay))
				return false
			end
			pay, wayMore = result.money, more
		elseif chest.rare == "enchanted" then
			-- THE ENCHANTED HOARD (an enchanted boss put down): a weapon a rank up, three stars or
			-- more, a better chance of a shiny one, and more stones (ENCHANTED.reward)
			local R = ENCHANTED.reward
			pay = math.max(1, math.floor(pay * R.pay + 0.5))
			result.money = pay
			result.loot = { rank = math.min(6, lootRank + (R.rankUp or 0)), chance = 1, minStars = R.minStars, shinyBoost = R.shinyBoost }
			result.log = string.format("You opened %s: %s in mana stones, and a weapon still humming with the boss's enchantment.", R.name, cash(pay))
		elseif chest.rare == "red" then
			-- THE RED HOARD (a Red Gate's boss put down): a weapon a rank up, three stars or more, a
			-- better chance of a shiny one, and more stones (RED.reward)
			local R = RED.reward
			pay = math.max(1, math.floor(pay * (tonumber(R.pay) or 3.5) + 0.5))
			result.money = pay
			result.loot = { rank = math.min(6, lootRank + (tonumber(R.rankUp) or 0)), chance = 1, minStars = tonumber(R.minStars) or 3, shinyBoost = tonumber(R.shinyBoost) or 6 }
			result.log = string.format("You opened %s: %s in red mana stones, and a weapon nobody outside has seen.", tostring(R.name or "the Red Hoard"), cash(pay))
			pcall(function()
				local gw = HW.state(life)
				gw.counts = gw.counts or {}
				gw.counts.redHoards = (gw.counts.redHoards or 0) + 1
			end)
		elseif chest.rare == "hollow" then
			-- THE HOLLOW CACHE (a Double Dungeon walked out of): a weapon of three stars or more, every
			-- time, a far better chance of a shiny one, and more stones (DungeonTypes.DOUBLE.reward)
			local R = DOUBLE.reward or {}
			pay = math.max(1, math.floor(pay * (tonumber(R.pay) or 4) + 0.5))
			result.money = pay
			result.loot = { rank = lootRank, chance = 1, minStars = tonumber(R.minStars) or 3, shinyBoost = tonumber(R.shinyBoost) or 10 }
			result.log = string.format("You opened %s: %s in cold mana stones, and a weapon that has waited a long time down there for someone.", tostring(R.name or "the Hollow Cache"), cash(pay))
			pcall(function()
				local gw = HW.state(life)
				gw.counts = gw.counts or {}
				gw.counts.hollowCaches = (gw.counts.hollowCaches or 0) + 1
			end)
		elseif math.random() < Drops.chest(lootRank, big, life.stats.luck) * sim:lootMult(life) then
			-- (a boss's hoard weapon is two stars or more)
			result.loot = { rank = lootRank, chance = 1, minStars = if big then 2 else nil }
			result.log ..= " And a weapon."
		end
		if result.loot then
			-- (what only this kind of place keeps: Weapons.PLACE, and the things to wear of the same places)
			result.loot.theme = inst.theme
		end
		local paid, whyNot = pcall(function()
			sim:applyResult(life, result, report)
		end)
		if not paid then
			-- (nothing was given: it stays shut, to be tried again)
			chest.opened[player] = nil
			warn("[BitLeveling] a chest could not be opened: " .. tostring(whyNot))
			return false
		end
		if L.onChest and not chest.way then
			local okC, errC = pcall(L.onChest, player, session, report)
			if not okC then
				warn("[BitLeveling] a chest's crystals: " .. tostring(errC))
			end
		end
		local gotPotion = false
		if w and not inst.done and (w.potions or 0) < (if inst.danger then DANGER.potionCap else 3) and not (L.powers and L.powers.dry(player)) and math.random() < (if big then 1 else 0.35) then
			w.potions = (w.potions or 0) + 1
			gotPotion = true
			if player.Character then
				player.Character:SetAttribute("Potions", w.potions)
			end
		end
		local res = S.lifeResponse(session, report)
		-- WHAT WAS IN IT, in the moment the lid goes: every thing the bag really got, on one pop-up
		S.opened.tell(player, life, had, {
			more = wayMore,
			title = if chest.way then string.upper(chest.wayName) elseif chest.rare then string.upper(prompt and prompt.ObjectText or "A rare cache") elseif big then "THE BOSS'S HOARD" else "CHEST OPENED",
			what = if big or chest.rare then "hoard" else "chest", rank = if result.loot then result.loot.rank else lootRank, report = report, potions = if gotPotion then 1 else 0,
			chest = ChestStand.id(chest.model), -- (which one: it opens on their screen, and then says it)
		})
		ChestStand.opened(chest.model, player)
		D.haulNews(inst, player, true)
        -- (alone in here: an opened chest has nothing more to ask)
        if not G.isGroup(inst) and prompt then prompt.Enabled=false end
        res.toast=nil
		S.pushTo(player, res)
		local p = chest.body.CFrame.Position
		G.note(inst, player, { chests = 1, money = pay, weapons = if result.loot then 1 else 0, potions = if gotPotion then 1 else 0 })
		if G.isGroup(inst) then
			-- PERSONAL LOOT: everyone opens each chest for themselves. What you found is told to
			-- you alone; the chest stays shut for the others, its prompt gone only for you.
			L.event:FireClient(player, { fx = "loot", what = "chest", big = big or nil, at = { p.X, p.Y, p.Z }, pay = pay, weapon = result.loot ~= nil or nil, potion = gotPotion or nil, carried = inst.carried and inst.carried[player] ~= nil or nil })
			tell(inst)
			return true
		end
		fxTo(inst, "chest", { player = player.UserId, big = big or nil, at = { p.X, p.Y, p.Z }, pay = pay, weapon = result.loot ~= nil or nil, potion = gotPotion or nil })
		tell(inst)
		return true
	end

	-- THE EXIT once a Gate is cleared: a doorway of light in the boss room. Walk into it, or
	-- press E at it, to leave at once (the Gate still closes by itself after EXIT_AFTER).
	local wasWalking: { [Player]: boolean } = {}
	local function exitGate(inst: any)
		local last = inst.rooms[#inst.rooms]
		if not last or not last.layout or inst.exitGate then
			return
		end
		local c = last.layout.center
		local near = last.layout.near or (c + Vector3.new(0, 0, last.layout.size.Y / 2))
		-- (between the room's middle and the way it was entered, on the floor)
		local at = c:Lerp(Vector3.new(near.X, c.Y, near.Z), 0.45)
		local floorY = (last.layout.floorY or (c.Y - 1))
		local ring = Instance.new("Part")
		ring.Name = "ExitGate"
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = true
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(1.2, 11, 11)
		ring.CFrame = CFrame.new(at.X, floorY + 6, at.Z) * CFrame.Angles(0, math.rad(90), 0)
		ring.Material = Enum.Material.Neon
		ring.Color = Color3.fromRGB(120, 230, 190)
		ring.Transparency = 0.55
		local pad = Instance.new("Part")
		pad.Name = "ExitPad"
		pad.Anchored = true
		pad.CanCollide = false
		pad.Shape = Enum.PartType.Cylinder
		pad.Size = Vector3.new(0.3, 12, 12)
		pad.CFrame = CFrame.new(at.X, floorY + 0.2, at.Z) * CFrame.Angles(0, 0, math.rad(90))
		pad.Material = Enum.Material.SmoothPlastic
		pad.Color = Color3.fromRGB(70, 160, 130)
		pad.Transparency = 0.35
		local light = Instance.new("PointLight")
		light.Color = ring.Color
		light.Range = 18
		light.Brightness = 1.2
		light.Parent = ring
		local sign = Instance.new("BillboardGui")
		sign.Size = UDim2.fromOffset(180, 46)
		sign.StudsOffset = Vector3.new(0, 7.5, 0)
		sign.AlwaysOnTop = true
		sign.MaxDistance = 160
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBlack
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(235, 255, 248)
		label.TextStrokeTransparency = 0.4
		label.Text = "EXIT"
		label.Parent = sign
		sign.Parent = ring
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Leave the Gate"
		prompt.ObjectText = "Exit"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 16
		prompt.RequiresLineOfSight = false
		prompt.Parent = ring
		local function out(player: Player?)
			if player and byPlayer[player] == inst and inst.done then
				D.leave(player)
			end
		end
		prompt.Triggered:Connect(out)
		-- (whoever stood here as the boss fell isn't thrown out of the hall: they walk off it first)
		inst.lights = { { at = Vector3.new(at.X, floorY, at.Z), off = {}, go = out } }
		-- (walking into the light: D.stepLights)
		local holder = inst.layout.model or workspace
		pad.Parent = holder
		ring.Parent = holder
		inst.exitGate = ring
		inst.exitPrompt = prompt
		local led = inst.host and S.sessions[inst.host]
		inst.outSpot = led and led.gateSpot or nil
		D.nextOffer(inst, ring)
		if inst.way and D.ways then
			local okW, errW = pcall(D.ways.over, inst, at, floorY)
			if not okW then
				warn("[Dungeon] the way on, at its end: " .. tostring(errW))
			end
		end
		-- (one way out, not two: the door they came in by goes)
		if inst.portal then
			inst.portal:Destroy()
			inst.portal = nil
		end
		if D.memory then
			local okM, err = pcall(D.memory.waits, inst, at, floorY)
			if not okM then
				warn("[MemoryGates] " .. tostring(err))
			end
		end
		-- (what to do now, one line: the chest if there is one, or the light. The plate comes after the chest)
		local hoard = false
		for _, chest in inst.chests or {} do
			hoard = hoard or chest.big == true
		end
		fxTo(inst, "story", { who = "", line = (if hoard then "The Gate is cleared. The boss's chest is yours. " else "The Gate is cleared. ") .. (if inst.ways then "Two ways on, or EXIT." else "EXIT takes you out."), tone = "good" })
	end
	D.exitGate = exitGate

	-- (a Red Gate is a forest of its own: server/HunterLive/RedForest, set up at the end of install)
	local Red: any = nil
	-- NEXT GATE (server/HunterLive/NextGate): a second answer at the one way out, straight into the next Gate open to
	-- whoever led the raid. Not from a story's, a trial's or a street's. (It had a light of its own once, the same ring
	-- as the EXIT in another blue: the owner saw two exits)
	function D.nextOffer(inst: any, ring: BasePart): boolean
		local Next = S.HunterLive and S.HunterLive.gates and S.HunterLive.gates.next
		-- (whoever led it, or whoever is still in there)
		local host = if inst.host and byPlayer[inst.host] == inst then inst.host else G.lead(inst)
		if not Next or not inst.raid or not host or byPlayer[host] ~= inst or not wasWalking[host] then
			return false
		end
		for p in inst.players do
			local s = S.sessions[p]
			if s and inst.gateKey then
				s.gatesDone = s.gatesDone or {}
				s.gatesDone[inst.gateKey] = true -- (it stands a while yet: nobody is sent back into it)
			end
		end
		local session = S.sessions[host]
		local ok, inc = pcall(Next.find, host, session and session.gateSpot and session.gateSpot.Position, true)
		if not ok or not inc then
			return false
		end
		inst.nextGate = inc
		-- (two of them, each with its board: DungeonWays.doors; the ring keeps EXIT alone)
		local okW, ways = pcall(Next.ways, host, inst, inc)
		if not okW then
			warn("[Dungeon] the ways on: " .. tostring(ways))
		end
		inst.ways = if okW then ways else nil
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "NextGate"
		prompt.ActionText, prompt.ObjectText = "Go straight in", "Next Gate  ·  " .. Next.word(inc)
		prompt.KeyboardKeyCode, prompt.GamepadKeyCode = Enum.KeyCode.J, Enum.KeyCode.DPadRight
		prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
		prompt.UIOffset = Vector2.new(0, -78)
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 16
		prompt.RequiresLineOfSight = false
		local going: { [Player]: boolean } = {}
		-- (plate: pressed on the results, where the answer is read too)
		-- (which: one of the two ways on, 1 or 2; a yes to the leader's way needs none)
		local function on(player: Player?, plate: any, join: boolean?, which: number?)
			if not player or byPlayer[player] ~= inst or not inst.done or going[player] then
				return
			end
			going[player] = true
			task.spawn(function()
				local okG, went, why, waits = pcall(Next.go, player, inst.nextGate, join, which)
				if not okG or not went then
					going[player] = nil
					if byPlayer[player] == inst and not (plate == true and waits) then
						L.event:FireClient(player, { fx = if plate == true then "nextNo" else "story", who = "", line = if okG then why else "That Gate has just closed.", tone = "info" })
					end
				end
				if not okG then
					warn("[Dungeon] the next Gate: " .. tostring(went))
				end
			end)
		end
		inst.goOn = on
		prompt.Triggered:Connect(function(player: Player)
			on(player)
		end)
		inst.nextPrompt = prompt
		if inst.ways and D.ways then
			local okD, errD = pcall(function()
				local exit = Vector3.new(ring.Position.X, ring.Position.Y - 6, ring.Position.Z)
				local center = inst.rooms[#inst.rooms].layout.center
				inst.wayDoors = {}
				for k, spot in D.ways.spots(inst, exit) do
					local door = D.ways.door(ring.Parent, spot, center, inst.ways[k])
					inst.wayDoors[k] = door
					door.prompt.Triggered:Connect(function(player: Player)
						on(player, nil, nil, k)
					end)
					table.insert(inst.lights, { at = door.at, off = {}, go = function(player: Player)
						on(player, nil, nil, k)
					end })
				end
			end)
			if okD then
				if inst.exitPrompt then
					inst.exitPrompt.MaxActivationDistance = 10 -- (EXIT asks at EXIT, a door at its door: never both)
				end
				-- (and its word is as big as their boards from anywhere in the hall: it lay over them from afar)
				local word = ring:FindFirstChildOfClass("BillboardGui")
				if word then
					word.Size, word.StudsOffset = UDim2.fromScale(10, 3.6), Vector3.new(0, 7.8, 0)
					word.DistanceLowerLimit = 26
					word:AddTag("NearBoard")
				end
				return true
			end
			warn("[Dungeon] the doors of the ways on: " .. tostring(errD))
			inst.ways = nil
		end
		prompt.Parent = ring
		return true
	end
	-- NEXT GATE on the results plate (init's action "nextGate"). stay: they had said yes, and stay after all.
	-- join: the button said JOIN, so nothing else will do
	function D.goOn(player: Player, stay: boolean?, join: boolean?, which: any?)
		local inst = byPlayer[player]
		local Next = S.HunterLive.gates and S.HunterLive.gates.next
		if not inst or not inst.done or not Next or (which ~= nil and which ~= 1 and which ~= 2) then
			return
		elseif stay then
			Next.stay(player)
		elseif inst.goOn then
			inst.goOn(player, true, join, which)
		end
	end
	-- on to the next one, home by the plate's button, out by the exit, the Gate closing, a lost connection: a boss's
	-- hoard they haven't opened is opened for them. Nobody loses theirs because somebody else pressed first, or
	-- because the results lay over it
	-- (the boss's chests this Hunter hasn't opened yet: the results wait for them, client/UI/CombatHud stepEnding)
	function D.hoardsLeft(inst: any, player: Player): number
		local n = 0
		if inst.state == "won" and inst.players[player] == "in" then
			for _, chest in inst.chests or {} do
				n += if chest.big and not chest.opened[player] and chest.model.Parent then 1 else 0
			end
		end
		return n
	end
	function D.takeHoard(player: Player)
		local inst = byPlayer[player]
		if not inst or not inst.done or inst.state ~= "won" then
			return
		end
		for _, chest in table.clone(inst.chests or {}) do
			if chest.big and not chest.opened[player] then
				local ok, err = pcall(D.openChest, chest, player)
				if not ok then
					warn("[Dungeon] a hoard on the way out: " .. tostring(err))
				end
			end
		end
	end
	-- (a light takes whoever walks into it, once they have been off it)
	local LIGHT_IN = 4
	function D.stepLights(inst: any)
		for _, l in inst.lights or {} do
			for player in inst.players do
				local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if r then
					local d = Vector3.new(r.Position.X - l.at.X, 0, r.Position.Z - l.at.Z).Magnitude
					if d > 9 then
						l.off[player] = true
					elseif d < LIGHT_IN and l.off[player] and l.go and math.abs(r.Position.Y - l.at.Y) < 9 then
						-- (measured, not touched: a Hunter's body parts have touch switched off, so
						-- Roblox never says they walked into anything)
						task.spawn(l.go, player)
					end
				end
			end
		end
	end

	-- the end: what the raid gives or costs lands on every life in it (Engine/Battle.finish)
	local function finish(inst: any, outcome: string)
		if inst.tower then
			D.tower.close(inst, "The climb ended.")
			return
		end
		if inst.done then
			return
		end
		local apart = if G.pass then G.pass.apart(inst) else {} -- (whoever left it early has had their part)
		pcall(D.gotAway.over, inst, outcome) -- (the one that got away: its chase, its den)
		if (inst.boss and inst.boss.own) or inst.measureHands then
			pcall(D.classTrial.measure.free, inst) -- (nobody stays up in a pan, or without a move)
		end
		-- (a boss moment still running ends with the fight)
		inst.gameAt = nil
		if inst.game and BossGames then
			BossGames.stop(inst.game)
			inst.game = nil
			fxTo(inst, "bossGame", { game = false })
		end
        -- A fallen Hunter is retired even if the remaining party finishes the raid.
		do
			local st = storyOf(inst)
			if st and st.beats and st.beats[if inst.pulledOut then "lost" else outcome] then
				local lines = {}
				for _, l in st.beats[if inst.pulledOut then "lost" else outcome] do
					if type(l) == "table" then
						local c = table.clone(l)
						c.after = true -- (said after it's over)
						table.insert(lines, c)
					end
				end
				sayLines(inst, lines)
			end
		end
		if inst.hostLife and sim.pack.mainStories and sim.pack.mainStories.leave then
			sim.pack.mainStories.leave(inst.hostLife)
		end
		if sim.pack.carry then
			for player in inst.players do
				sim.pack.carry.leave(lifeOfPlayer(player))
			end
		end
		if D.school and outcome == "won" then
			pcall(D.school.over, inst)
		end
		inst.done = true
		inst.state = outcome
		inst.ended = table.clone(inst.players) -- (who was there to the end, and how: going home after it is no leaving)
		if D.seats then
			D.seats.over(inst, outcome) -- (whoever lost the connection in here: how it ended, and their halls)
		end
		inst.endedAt = os.clock()
		if inst.forest and inst.lifeRefs then
			for player in inst.players do -- (however it ended, nothing holds their place in there any more)
				local held = inst.lifeRefs[player]
				if held then
					held.redSeat = nil
				end
			end
		end
		-- (a Red Gate cleared from the inside: the title "Out of the Red", and the life's count)
		if outcome == "won" and inst.kind == "red" then
			for player, st in inst.players do
				if st == "in" or st == "down" then
					pcall(function()
						local life = lifeOfPlayer(player)
						local gw = life and HW.state(life)
						if gw then
							gw.counts = gw.counts or {}
							gw.counts.redWalked = (gw.counts.redWalked or 0) + 1
						end
					end)
				end
			end
			countAll(inst, "redClears", 1)
		end
		-- (the live city's long game: XP for a Gate cleared, pulled out of or lost)
		if L.onFinish then
			pcall(L.onFinish, inst, outcome)
		end
		local hostLife = inst.hostLife
		local b = hostLife and hostLife.battle
		if b then
			local lives = {}
			local alone = true
			for player in inst.players do
				local life = inst.lifeRefs and inst.lifeRefs[player]
				if life then
					lives[tostring(life.id)] = life
				end
			end
			lives[tostring(hostLife.id)] = hostLife
			local n = 0
			for _ in lives do
				n += 1
			end
			alone = n <= 1 and not (b.allies and #b.allies > 0)
			-- where everyone stood: their Health goes back to their life, as a share of what it holds
			for player, st in inst.players do
				local life = lifeOfPlayer(player)
				if life and inst.lifeRefs and inst.lifeRefs[player] == life then
					local ch = player.Character
					local h = ch and ch:FindFirstChildOfClass("Humanoid")
					local ratio = if h and h.Health > 0 then h.Health / math.max(1, h.MaxHealth) else 0
					local max = sim:maxHealthOf(life)
					local f = nil
					for _, x in b.fighters do
						if x.key == tostring(life.id) then
							f = x
						end
					end
					if f then
						f.down = st == "down"
						f.fled = st == "fled"
						-- (carried through it: their share of the raid's pay, Engine/Battle.finish)
						f.carry = G.shareOf(inst, player)
						f.carried = f.carry
						if inst.forest and inst.forest.share then
							f.carried = (f.carried or 1) * inst.forest.share
							f.shareWord = string.format("You held out. Living through it pays %d%% of what both of them dead would have.", math.floor(inst.forest.share * 100 + 0.5))
						end
					end
                    if st ~= "down" and life.alive then
						life.stats[sim.vital] = math.max(1, math.floor(max * math.max(ratio, if st == "down" then 0.05 else 0.02)))
					end
				end
			end
			-- (whoever carried a Hunter through it: the carry bonus, on their life)
			G.carryBonus(inst, outcome)
			-- (a Double Dungeon walked out of: a line on each one's record)
			if D.double then
				pcall(D.double.record, inst, outcome)
			end
			local reports = Battle.finish(sim, hostLife, lives, outcome, inst.reports)
			-- (pack.ways: through it with nobody beside you)
			if outcome == "won" and n == 1 and #(inst.allies or {}) == 0 and sim.pack.ways then
				pcall(sim.pack.ways.deed, hostLife, "alone")
			end
			local gone = {}
			for player in inst.players do
				local life, session = lifeOfPlayer(player)
				if life and inst.lifeRefs and inst.lifeRefs[player] == life and session and player.Parent then
					local mine = reports and reports[tostring(life.id)] or nil
					local res = S.lifeResponse(session, mine)
					-- (this Hunter's own: the bank's tenth is a line on their results plate, and who
					-- waited up is a small notice, kept by client/Notices till the fight is over)
					if mine and mine.loan then
						inst.loans = inst.loans or {}
						inst.loans[player] = mine.loan
					end
					if mine and mine.homeWord and life.alive then
						res.notice = { level = "small", key = "homeWord", text = mine.homeWord }
					end
					res.battleDone = life.battleDone or { outcome = outcome }
					res.dungeonDone = { outcome = outcome }
					if not life.alive and L.fell then
						-- (whoever is still on this list came in alive, and who bled out before this has left it:
						-- the life ended in here. YOU DIED first, then the life's own end)
						table.insert(gone, player)
						L.fell(player, session, nil, "dungeon", res)
					else
						S.pushTo(player, res)
					end
				end
			end
			for _, player in gone do
				D.forget(player)
			end
		end
		-- whatever is still alive in there goes with the Gate (a fork's other side too)
		for _, room in inst.rooms do
			for _, m in room.monsters or {} do
				if hpOf(m) > 0 then
					pcall(D.zero, m.hum) -- (its body may be gone already)
				end
			end
			for _, m in (room.side and room.side.monsters) or {} do
				if hpOf(m) > 0 then
					pcall(D.zero, m.hum) -- (its body may be gone already)
				end
			end
		end
		inst.closeAt = os.clock() + (if outcome == "won" then EXIT_AFTER + (inst.openFor or 0) else 6) -- (openFor: Beneath/Prize, a film still to come)
		if outcome == "won" and not (D.beneath and D.beneath.way.found(inst)) then
			pcall(exitGate, inst)
		end
		if inst.storyDef then
			D.classTrial.over(inst, outcome)
		end
		endSurge(inst)
		for player, st in apart do
			inst.players[player] = st
		end
		if S.fightOver and inst.host then
			S.fightOver(inst.host.UserId) -- (all of them can be asked along again: server/Battles)
		end
		if inst.powers and L.powers.over then
			L.powers.over(inst) -- (three cards nobody picked from don't stay over a Gate that is done)
		end
		if outcome == "won" and not inst.storyDef then
			G.upAtEnd(inst)
		end
		G.clearMarks(inst)
		-- the end as the camera sees it (the cinematics client): the boss room, cleared or lost
		if (outcome == "won" or outcome == "lost") and not inst.freeUntil then -- (a class trial won has its crowning)
			local last = inst.rooms[#inst.rooms]
			local c = if last then last.layout.center else Vector3.zero
			cineTo(inst, { kind = if outcome == "won" then "gateCleared" else "gateFailed", at = v3t(c), title = inst.title, rank = inst.rank, red = inst.kind == "red" or nil, quiet = inst.filmedEnd })
		end
		tell(inst)
	end
	D.finish = finish

	-- back outside: to the city's streets if that is where they came from, else to their life
	-- WHAT YOU GOT: the one card everybody gets outside, however they left (client/UI/GateCard). It's
	-- counted before they are moved, and said once they stand outside. how: only where the Gate's own
	-- state doesn't say it (carried out while the others fight on)
	local function gotCard(inst: any, player: Player, how: string?): any
		if not inst or inst.tower or not L.haul then
			return nil
		end
		local life = lifeOfPlayer(player)
		if not life or not life.alive then
			return nil -- (YOU DIED has the screen)
		end
		local way = how or (if inst.players[player] == "fled" then "out" elseif inst.state == "won" then "cleared" elseif inst.state == "lost" then "lost" elseif inst.state == "fled" then "out" else "shut")
		local ok, card = pcall(L.haul.out, inst, player, way)
		if not ok then
			warn("[Dungeon] what they got: " .. tostring(card))
			card = { id = inst.id, how = way, title = inst.title, rank = inst.rank } -- (the card says that much, never nothing)
		end
		card.fx = "gotOut"
		local session = S.sessions[player]
		card.on = session and session.goesOn or nil -- (straight into the next one: nobody has to close a card first)
		return card
	end
	local function putOutside(player: Player, how: string?)
		local from = byPlayer[player]
		local card = gotCard(from, player, how)
		byPlayer[player] = nil
		if L.powers then
			L.powers.stop(player)
		end
		local session = S.sessions[player]
		local w = L.walking[player]
		if w then
			w.dungeon, w.potions = nil, nil
		end
		if player.Parent and session then
			local life = session.profile and session.profile.Data and session.profile.Data.life
			if wasWalking[player] and life and life.alive then
				-- (a cleared Gate only: one that was lost or run from may be about to break)
				local spot = if from and from.state == "won" then session.gateSpot or from.outSpot else nil
				task.spawn(pcall, function() player:RequestStreamAroundAsync(if spot then spot.Position else require(script.Parent:WaitForChild("Map")).spawns[1]) end) -- (streaming: the streets, as you come back to them)
				-- (where the Gate they went into stands, not across the city from it)
				session.backAt, session.gateSpot = spot, nil
				local okC, errC = pcall(L.spawnCharacter, player, session)
				session.backAt = nil
				if not okC then
					error(errC)
				end
				local w2 = L.walking[player]
				if w2 then
					w2.dungeon, w2.potions = nil, nil
				end
			else
				L.stopWalking(player)
				L.event:FireClient(player, { walk = false })
			end
		end
		wasWalking[player] = nil
		if player.Parent then
			L.event:FireClient(player, { dungeon = false })
			if card then
				L.event:FireClient(player, card)
			end
			local N = from and from.state == "won" and S.HunterLive.gates and S.HunterLive.gates.next
			if N and N.road then
				pcall(N.road, player)
			end
		end
	end

	local function destroy(inst: any)
		if inst.done then
			for player in table.clone(inst.players) do
				if byPlayer[player] == inst then
					D.takeHoard(player)
				end
			end
		end
		instances[inst.id] = nil
		for _, room in inst.rooms do
			for _, m in room.monsters or {} do
				pcall(Npcs.removeMonster, m)
			end
			-- (a Double Dungeon's watchers, never counted among the room's monsters)
			for _, m in (room.rules and room.rules.watchers) or {} do
				pcall(Npcs.removeMonster, m)
			end
		end
		if D.goals then
			D.goals.stop(inst)
		end
		if D.turns then
			D.turns.stop(inst)
		end
		-- (a fork's other side, where a split party fought; the marks where Hunters fell)
		G.cleanup(inst)
		for _, r in inst.allies or {} do
			pcall(Npcs.removeResponder, r)
		end
		inst.allies = {}
		-- (a Hunter still caged, the seals: they go with the Gate)
		for _, r in inst.extras or {} do
			pcall(Npcs.removeResponder, r)
		end
		inst.extras = {}
		if D.last then
			pcall(D.last.stop, inst)
		end
		if D.coins then
			pcall(D.coins.stop, inst)
		end
		if inst.dare and inst.dare.model then
			pcall(function()
				inst.dare.model:Destroy()
			end)
		end
		for _, c in inst.chests or {} do
			pcall(function()
				c.model:Destroy()
			end)
		end
		inst.chests = {}
		for player in inst.players do
			if byPlayer[player] == inst then
				putOutside(player)
			end
		end
		if inst.layout.model then
			inst.layout.model:Destroy()
		end
		if inst.portal then
			inst.portal:Destroy()
		end
	end

	-- the way out (and, once the Gate is cleared, the way home)
	local function portal(inst: any)
		local p = Instance.new("Part")
		p.Name = "WayOut"
		p.Anchored = true
		p.CanCollide = false
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(1, 13, 13)
		p.CFrame = CFrame.new(inst.layout.exit + Vector3.new(0, 7, 0)) * CFrame.Angles(0, math.rad(90), 0)
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(90, 160, 255)
		p.Transparency = 0.35
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Leave the Gate"
		prompt.ObjectText = "The way out"
		prompt.HoldDuration = 1
		prompt.MaxActivationDistance = 14
		prompt.RequiresLineOfSight = false
		prompt.Parent = p
		prompt.Triggered:Connect(function(player: Player)
			D.leave(player)
		end)
		p.Parent = folder
		inst.portal = p
	end

	-- a new dungeon for a life's raid
	local function create(player: Player, session: any, life: any, tower: any?): any?
		local b = tower or life.battle
		if not b then
			return nil
		end
		serial += 1
		local id = serial -- the builder can yield before this Gate is registered
		local stages = {}
		for _, st in b.stages or { { boss = b.boss, kind = (Battle.def(sim, b.boss) or {}).kind or "boss", name = b.name } } do
			table.insert(stages, { kind = st.kind or "boss", boss = st.boss, name = st.name })
		end
		local last = stages[#stages]
		local lastDef = Battle.def(sim, last.boss)
		local rank = if tower then tower.rank else rankOfDef(lastDef)
		local kind = if tower then "practice" elseif last.kind == "break" then "break" else "raid"
		local event = b.eventId and sim.eventsById[b.eventId]
		local record=event and HW.state(life).byEvent[event.id]
        local hidden=record and record.inc and record.inc.kind
        if hidden=="red" or (event and string.match(event.id, "^hw_red_")) then
			kind = "red"
		elseif hidden=="double" or (event and string.match(event.id, "^hw_double_")) then
			rank=6
            kind = "double" -- (a dungeon inside the dungeon: sealed too)
		end
		-- (far from the city and from each other: a long S-rank Gate runs 4,500 studs and more
		-- down -Z, and its widest rooms and sky take 600 across)
		local origin = if tower then Tower.origin(tower.slot) else Vector3.new(6000 + (id % 8) * 900, -1600, 6000 + math.floor(id / 8) % 4 * 5600)
		-- (the seed: the life, the Gate, the turn, and this run's own salt, so walking the same
		-- place again isn't the same walk; D.salt pins it, for the checks)
		local salt = if D.salt ~= nil then D.salt else (os.time() % 9973) * 13 + math.random(0, 999)
		local spec = { rank = rank, seed = (tonumber(life.id) or 0) * 31 + id * 7 + (b.turn or 0) + salt, origin = origin, parent = folder, stages = stages, red = kind == "red" }
		if tower and tower.seed then spec.seed = tower.seed end
		local story = b.story and storyDefs[b.story]
		-- (a class with trials of its own walks those: Games/BitLeveling/ClassTrials)
		local ownTrial = if story and story.trial then D.classTrial.pick(L.classOf and L.classOf(life), story, b.story, sim, life) else nil
		story = ownTrial or story
		-- A CLASS TRIAL is measured against the Hunter walking it: it is built at their own rank
		-- (never under the rank its step asks for: B, A, S), with the trial's own multipliers on
		-- top. It used to be an S-rank Gate for everyone, so a B- or A-rank Hunter met rooms of
		-- eleven S-rank monsters they could barely scratch and was stuck in the first hall.
		if kind~="double" and story and type(story.trial) == "table" then
			local tier = math.clamp(math.floor(tonumber(story.trial.tier) or 1), 1, 3)
			local mine = HW.playerRank(sim, life) or rank
			-- (a rank exam is set by the rank it lets you out of: Games/BitLeveling/RankExams)
			rank = if story.trial.exam then story.trial.rank else math.clamp(math.max(mine, 3 + tier), 1, 6)
			spec.rank = rank
		end
		-- THE PLACE: the kind of place the incident's Gate opened onto (Engine/HunterWorld picks one
		-- for every Gate: Games/BitLeveling/DungeonTypes), else the boss's own (BossScenes), else
		-- the Gate's kind and rank. A story or practice Gate is where its chapter says.
		-- (a story whose halls are shaped by what is asked in them: MeasureArc)
		if story and story.stages then
			for i, st in story.stages do
				if stages[i] and stages[i].kind ~= "boss" then
					stages[i].shape, stages[i].drop, stages[i].name = st.shape or stages[i].shape, st.drop, st.name or stages[i].name
				end
			end
		end
		local typeId, plus = nil, nil :: number?
		do
			local gw = life.gw
			local slot = gw and gw.byEvent and b.eventId and gw.byEvent[b.eventId]
			typeId = (slot and slot.inc and slot.inc.dungeon) or b.dungeon
			-- (a Gate above S: its own places, Scaling.PLUS)
			plus = if story == nil and rank == 6 and kind == "raid" then tonumber((slot and slot.inc and slot.inc.plus) or b.plus) else nil
		end
		local raid = not tower and story == nil and kind ~= "break"
		-- THE WORLD the host's life lives in: High-Danger ("crisis") makes a raid or a break worse
		-- (DANGER); a story or practice Gate is as written
		local mode = "normal"
		pcall(function()
			mode = HW.modeOf(sim, life) or "normal"
		end)
		local danger = not tower and mode == "crisis" and story == nil
		if Builder then
			pcall(function()
				spec.theme = (story and type(Builder.themes) == "table" and (table.find(Builder.themes, story.theme) or (Builder.storyThemes or {})[story.theme]) and story.theme) or Builder.themeFor({ boss = if last.kind == "boss" then last.boss else nil, kind = kind, rank = rank, dungeon = typeId })
			end)
		end
		-- THE BOSS of a place the incident chose is the place's own (DungeonTypes.bossFor: the
		-- original boss that lives there, or the place's own boss at the Gate's rank). The life's
		-- raid is told: its last stage is that boss, so what it records (whose name, whose cause)
		-- is the one fought.
		local Types = Builder and Builder.Types
		if raid and typeId and spec.theme == typeId and Types and Types.bossFor and last.kind == "boss" then
			local want = Types.bossFor(typeId, rank, kind == "red")
			local def = want and Battle.def(sim, want)
			local scene = want and BossScenes and (BossScenes.bosses and BossScenes.bosses[want])
			if want and want ~= last.boss and def and scene and scene.kind and Monsters.DEFS[scene.kind] then
				last.boss = want
				local bs = b.stages
				if type(bs) == "table" and bs[#bs] and bs[#bs].kind == "boss" then
					bs[#bs].boss = want
					if b.stage == #bs then
						b.boss = want
					end
				elseif b.boss and not bs then
					b.boss = want
				end
			end
		end
		-- THE WALK (DungeonBuilder.plan): a raid's halls become HALLS[rank] rooms with what happens in
		-- them, a mid-boss from B up, laid out as the place lays its rooms out (a chain, a fork, a
		-- descent, a tower, an arena, a maze, a gauntlet, platforms, a run of champions); a story or
		-- practice Gate, and a break, are walked as written. Each room keeps the card stage it
		-- stands for (room.card), for the life's raid.
		-- (a Hunter's first: short, a plain line, the same goal every time: DungeonFirst)
		local maiden = raid and not (b.practice or D.forceGoal or D.forceLayout) and Dungeon.First.is(HW, life, rank, kind)
		-- (the way on they picked: only for the Gate it was picked for, and only once: NextGate, DungeonWays)
		local picked, wayPlan = session and session.wayOn, nil :: any
		if session and not tower then
			session.wayOn = nil
		end
		picked = if picked and D.ways and raid and kind == "raid" and not maiden and not b.practice and not plus and (picked.key == nil or picked.key == (record and record.key)) then picked else nil
		wayPlan = picked and D.ways.plan(picked, rank) or {}
		-- (a short Gate that opens a move, or owes a hall for one, has room for nothing else)
		local plain = raid and D.turns and L.lesson and not maiden and kind == "raid" and not (b.practice or story or D.forceTurn) and (D.forceGoal or "clear") == "clear" and (Dungeon.Turns.Lesson.busy(rank, { due = L.lesson.due(life), owed = HW.state(life).slotHall }) or rank <= 2 and HW.state(life).mineHall == nil and D.hallDue(life, spec.seed) ~= nil) or nil
		if raid and Builder and type(Builder.plan) == "function" then
			local ok, planned = pcall(Builder.plan, { first = if maiden then Dungeon.First.HALLS else nil, layout = if maiden then Dungeon.First.LAYOUT else D.forceLayout or wayPlan.layout, event = wayPlan.event, plain = plain, rank = rank, kind = kind, seed = spec.seed, stages = stages, theme = spec.theme, mode = if danger then "crisis" else "normal",
				-- (a practice Gate has neither: they are as they always were)
				ride = if b.practice or plain then false elseif D.forceRide ~= nil or story then D.forceRide else Dungeon.First.ride(HW, life, rank), drop = if b.practice then false else Builder.Drops.may(HW.state(life).counts, D.forceDrop), steps = if b.practice then false else nil })
			if ok and type(planned) == "table" and #planned >= #stages then
				stages = planned
				spec.stages = stages
			end
		end
		spec.layout = if tower then "linear" else D.forceLayout -- (the mod menu's pick, or nil)
		local layout = nil
		-- A RED GATE is one open forest, not rooms (a story's own Gates stay as written)
		if Red and kind == "red" and raid then
			local ok, res = pcall(Red.layout, spec)
			if ok and type(res) == "table" then
				layout = res
				last.card = #stages
				stages = { last }
				spec.stages, spec.theme = stages, "redforest"
			else
				warn("[Dungeon] the red forest failed, using rooms: " .. tostring(res))
			end
		end
		if story and story.beneath then
			layout, spec.theme = Dungeon.Beneath.layout(spec), story.theme
		end
		if Builder and not layout then
			local ok, res = pcall(function()
				spec.theme = spec.theme or Builder.themeFor({ boss = if last.kind == "boss" then last.boss else nil, kind = kind, rank = rank })
				if story and b.story == "ws_isle_beach" then
					local coast = script.Parent:FindFirstChild("SaltwindCoast")
					if coast then
						local built, island = pcall(function() return require(coast)(spec) end)
						if built then return island end
						warn("[Saltwind] restoring normal dungeon: " .. tostring(island))
					end
				end
				-- (B-rank: about seven Gates in ten are two places, one behind the other)
				if raid and rank == 4 and kind == "raid" and Types and Types.firstOf and spec.first == nil then
					spec.first = Types.firstOf(spec.theme, rank, spec.seed)
				end
				return Builder.build(spec)
			end)
			if ok and type(res) == "table" and res.rooms and #res.rooms == #stages then
				layout = res
			else
				warn("[Dungeon] the builder failed, using the plain rooms: " .. tostring(res))
			end
		end
		layout = layout or greybox(spec)
		-- (it took some frames, and whoever it is for has gone meanwhile: nothing of it stays)
		if not tower and D.slow.Breath.gave() and D.slow.gone(player, session, life, b) then
			if layout.model then
				layout.model:Destroy()
			end
			return nil
		end
		local inst = {
			id = id,
			incident = 900000 + id,
			host = player,
			hostLife = life,
			-- (the fight this Gate was made for: when the life's fight is replaced, by the mod menu
			-- or anything else, this Gate is stale and closes without paying out, see D.step)
			battle = if tower then nil else b,
			tower = tower,
			practice = if tower then true else nil,
			rank = rank,
			kind = kind,
			plus = plus,
			theme = spec.theme or "plain",
			kinds = (Builder and spec.theme and Builder.monstersFor and (function()
				local ok, list = pcall(Builder.monstersFor, spec.theme, rank)
				return if ok and type(list) == "table" then list else nil
			end)()) or {},
			title = (story and story.title) or b.title or (lastDef and lastDef.title) or "A Gate",
			place = (Builder and spec.theme and Builder.describe and (function()
				local ok, d = pcall(Builder.describe, spec.theme)
				return if ok and type(d) == "table" then d.title else nil
			end)()) or "The Gate",
			story = if story then b.story else nil,
			-- (a walked raid: its rank's numbers, waves and rooms; a story Gate keeps its own)
			raid = raid,
			maiden = maiden or nil,
			fresh = if raid and kind == "raid" and not (story or b.practice) then Dungeon.First.no(HW, life, rank) else nil, -- (their first or second: DungeonFirst.FROM)
			nth = if raid and kind == "raid" and not (story or b.practice) then Dungeon.First.nth(HW, life, rank) else nil,
			way = picked or nil,
			mode = mode,
			danger = danger or nil,
			foe = if tower then nil else (sim:difficultyDef(life) or {}).foe, -- (its monsters' Health and blows; G.harden raises it)
			level = sim:difficultyDef(life),
			layout = layout,
			rooms = {},
			at = 1,
			state = "enter",
			players = {},
			reports = {},
			kills = 0,
			dealt = 0,
			taken = 0,
			startedAt = os.clock(),
			-- (the live Gate it was walked into from, and the Big Hunt it belongs to: Hunts)
			gateKey = record and record.key or nil,
			hunt = record and record.inc and record.inc.bigHunt or nil,
			readRank = record and record.inc and record.inc.readRank or nil, -- (what it looked like from outside)
		}
		local fights = 0
		inst.layoutKind = layout.kind or "linear"
		for i, r in layout.rooms do
			local st = stages[i]
			table.insert(inst.rooms, {
				index = i, kind = st.kind, bossId = if st.kind == "boss" then st.boss else nil, layout = r, door = r.door, state = "wait",
				name = if st.kind ~= "boss" and st.name then st.name else r.name, card = st.card or i,
				event = if raid then st.event else nil, mid = raid and st.mid == true or nil,
				-- (a fork: the other side, chosen between when one is walked into; a maze room's dead
				-- ends; an arena's rounds share its one floor; a champion of a boss rush)
				group = r.group,
				kinds = if r.place and Builder and Builder.monstersFor then Builder.monstersFor(r.place, rank) else nil, place = r.place,
				alt = r.alt, annexes = r.annexes, arena = r.arena, champion = raid and st.champion or nil,
			})
			if r.islands then
				inst.islands = true
			end
			inst.rooms[i].name = r.name or inst.rooms[i].name
			if st.kind == "halls" and st.event ~= "rest" and st.event ~= "vault" then
				fights += 1
			end
			local sr = story and story.rooms and story.rooms[i]
			if type(sr) == "table" and type(sr.name) == "string" then
				inst.rooms[i].name = sr.name
			end
		end
		for _, room in inst.rooms do
			pcall(D.trapSpots, inst, room) -- (its grates are in the floor before anybody walks in)
		end
		-- WHAT IT ASKS OF YOU (server/HunterLive/DungeonGoals): one goal, not one of the last few this
		-- Hunter had; a story's, a trial's, a Red Gate's and a Double Dungeon's are their own
		if raid and D.goals and kind ~= "red" and kind ~= "double" and not (b.practice or inst.practice) then
			local ok, err = pcall(function()
				local gw = HW.state(life)
				gw.gateGoals = if type(gw.gateGoals) == "table" then gw.gateGoals else {}
				local id = D.forceGoal or maiden and Dungeon.First.GOAL or picked and D.ways.goal(picked, rank, inst.layoutKind) or plain and "clear" or DungeonGoals.choose({ rank = rank, layout = inst.layoutKind, seed = spec.seed, recent = gw.gateGoals })
				local g = DungeonGoals.assign(inst, id)
				table.insert(gw.gateGoals, g.id)
				while #gw.gateGoals > 4 do
					table.remove(gw.gateGoals, 1)
				end
			end)
			if not ok then
				warn("[Dungeon] no goal for this Gate: " .. tostring(err))
			end
		end
		if raid and kind ~= "red" and kind ~= "double" and not (b.practice or inst.practice) then
			pcall(D.secrets.place, inst)
			if D.coins and not maiden and Dungeon.First.has(inst, "coins") then
				local okC, errC = pcall(D.coins.place, inst)
				if not okC then
					warn("[Dungeon] the lucky coins: " .. tostring(errC))
				end
			end
		end
		-- (a move that opens in this Gate, and the hall made for it: server/HunterLive/DungeonLesson. A drill, a trial
		-- and a Double Dungeon open none: the next Gate does)
		if raid and D.turns and L.lesson and kind ~= "red" and kind ~= "double" and not (b.practice or inst.practice) and not (story and story.trial) and not D.forceTurn then
			local ok, err = pcall(function()
				local gw = HW.state(life)
				gw.slotHall = Dungeon.Turns.Lesson.assign(inst, { due = L.lesson.due(life), owed = gw.slotHall })
			end)
			if not ok then
				warn("[Dungeon] no move to learn in this Gate: " .. tostring(err))
			end
		end
		-- (the hall only your class gets: server/HunterLive/DungeonMine. In the third Gate of a life, and now and then after)
		if raid and D.turns and kind == "raid" and not maiden and not (b.practice or inst.practice or story or inst.still) and not D.forceTurn then
			local ok, err = pcall(function()
				local key = D.hallDue(life, spec.seed)
				local gw = HW.state(life)
				local raids = tonumber((gw.counts or {}).raids) or 0
				if key and Dungeon.Turns.Mine.assign(inst, key, if raids + 1 == Dungeon.Turns.Mine.FIRST then 1 else 0) then
					gw.mineHall = raids
					gw.mineOf = key
				end
			end)
			if not ok then
				warn("[Dungeon] no hall of their own class: " .. tostring(err))
			end
		end
		if picked then
			local ok, err = pcall(D.ways.shape, inst)
			if not ok then
				warn("[Dungeon] the way on: " .. tostring(err))
			end
		end
		-- WHAT ELSE HAPPENS IN THERE (server/HunterLive/DungeonTurns): the halls the goal left alone
		-- each get something of their own, never one of the last few this Hunter had
		if raid and D.turns and kind ~= "red" and kind ~= "double" and not maiden and not (b.practice or inst.practice) and not (story and story.trial) then
			local ok, err = pcall(function()
				local gw = HW.state(life)
				gw.gateTurns = if type(gw.gateTurns) == "table" then gw.gateTurns else {}
				-- (a quiet Gate is quiet: no crowd shouting in it, no riddle)
				for _, id in if inst.still and not D.forceTurn then {} else Dungeon.Turns.assign(inst, spec.seed, gw.gateTurns, D.forceTurn) do
					table.insert(gw.gateTurns, id)
				end
				while #gw.gateTurns > 5 do
					table.remove(gw.gateTurns, 1)
				end
				local found = inst.mood -- (as the board said it would be: DungeonWays)
				inst.mood = found or Dungeon.Turns.mood(rank, spec.seed, gw.gateMood)
				-- (a Hunter's second and third Gate: the two best sights first: DungeonFirst.THEN)
				if not D.forceTurn and not found then
					local mood = Dungeon.First.after(inst, HW.state(life).counts)
					for _, m in Dungeon.Turns.MOODS do
						inst.mood = if m.id == mood then m else inst.mood
					end
				end
				gw.gateMood = if inst.mood then inst.mood.id else gw.gateMood
			end)
			if not ok then
				warn("[Dungeon] no turns for this Gate: " .. tostring(err))
			end
			if not story and D.show then
				local fine, why = pcall(D.show.place, inst, D.forceShow)
				if not fine then
					warn("[Dungeon] nothing to remember this Gate by: " .. tostring(why))
				end
			end
		end
		-- THE HAUL stays about what it was: a longer Gate has more monsters, each a little less likely
		-- to leave a crystal (a third more crystals than a short Gate's, and an elite's or a boss's
		-- as ever), and its halls leave about as many chests between them (a vault's are extra)
		if raid then
			local expect = 0
			for _, room in inst.rooms do
				if room.kind == "halls" and room.event ~= "rest" and room.event ~= "vault" then
					local n = PACK[rank]
					if room.mid or room.event == "corridor" or room.event == "collapse" then
						expect += n * 0.6
					else
						for _, k in WAVES[rank] do
							expect += n * k
						end
					end
				end
			end
			inst.dropChance = math.clamp(0.3 * PACK_STORY[rank] * 1.35 / math.max(1, expect), 0.05, 0.3)
			inst.chestOdds = math.clamp(math.floor(110 / math.max(1, fights)), 18, 50)
			-- (this run's twist: a story Gate, a break and a Double Dungeon keep theirs as written)
			if kind ~= "double" then
				inst.twists = if maiden then { Dungeon.First.TWIST } else twistsFor(spec.seed, rank)
				inst.dropChance = math.min(0.6, twist(inst, "drops", inst.dropChance))
				inst.chestOdds = math.min(90, twist(inst, "chests", inst.chestOdds))
			end
		end
		-- (above S: an S-rank raid's numbers times Scaling.PLUS, said first on the way in, and a haul to match)
		local over = plus and Scaling.PLUS[plus]
		if over and raid then
			local P = Types and Types.PLUS and Types.PLUS[plus] or {}
			inst.mark = P.mark
			inst.haul = over.haul
			inst.place = string.format("%s Gate: %s", tostring(P.mark), tostring(inst.place))
			inst.twists = inst.twists or {}
			table.insert(inst.twists, 1, { id = "plus", name = tostring(P.mark), line = tostring(P.line), hp = over.hp, dmg = over.dmg })
			inst.setFor = over.set
			inst.dropChance = math.min(0.75, inst.dropChance * over.haul)
			inst.chestOdds = math.min(90, inst.chestOdds + 10 * plus)
		end
		-- (the kinds of place this Hunter has just walked: the next Gate is another one)
		if raid and kind ~= "double" and typeId then
			pcall(HW.noteKind, life, spec.theme)
		end
		-- (two places: said on the way in, and both are walked for the codex)
		if raid and spec.first and layout.rooms[1] and layout.rooms[1].place then
			local T1, T2 = Types.byId[spec.first], Types.byId[spec.theme]
			inst.first = spec.first
			inst.twists = inst.twists or {}
			table.insert(inst.twists, 1, { id = "two", name = "Two places", line = string.format("The way in is %s. Past it, it opens into %s.", tostring(T1 and T1.kind or "one place"), tostring(T2 and T2.kind or "another")) })
			if sim.unlockCodex then
				pcall(sim.unlockCodex, sim, life, { "lx_dg_" .. spec.first })
			end
		end
		-- (a class trial's sealed Gate, Games/BitLeveling/TrialGates: far harder than its rank,
		-- said on the way in as the run's twist)
		if story and type(story.trial) == "table" then
			local tr = story.trial
			inst.trial = tr
			inst.setFor = tonumber(tr.lead) or Scaling.SET.trial[math.clamp(math.floor(tonumber(tr.tier) or 1), 1, 3)] -- (lead: written for somebody by name)
			inst.twists = { { id = "trial", name = tr.name or (if tr.exam then "Rank exam" else "Sealed Gate"), line = tostring(tr.line or "Everything in here is far stronger than its rank."), hp = tonumber(tr.hp) or 1.5, dmg = tonumber(tr.dmg) or 1.3 } }
		end
		b.physical = true
		b.checkpoint = nil
		-- (a power each, for whoever comes in: server/HunterLive/GatePowers. A Red Gate, a trial and a
		-- drill are their own)
		inst.powers = L.powers ~= nil and Dungeon.First.has(inst, "powers") and raid and kind ~= "red" and not (b.practice or inst.practice) and not (story and story.trial)
		-- (the codex's page on the place: opened by walking into one, LoreExtra lx_dg_<place>)
		if not tower and spec.theme and sim.unlockCodex then
			pcall(sim.unlockCodex, sim, life, { "lx_dg_" .. tostring(spec.theme) })
		end
		if ownTrial then
			inst.storyDef = ownTrial
			if ownTrial.beneath then
				Dungeon.Beneath.begin(inst)
			end
			D.classTrial.begin(inst, life)
		end
		instances[inst.id] = inst
		portal(inst)
		if layout.forest then
			inst.title, inst.twists, inst.place = b.title or inst.title, nil, "The Gate"
			Red.open(inst)
		end
		return inst
	end

    local function layRecords(inst)
        if inst.records or not inst.layout.model or #inst.rooms<3 or inst.kind=="double" or inst.maiden then return end
        local tales={
            {"The night shift","The miners punched out at midnight. Their lamps kept descending for six hours.","The cage came back full of wet leaves. No one here has ever seen a tree.","The roots have grown around the brake. The miners stopped the lift from bringing something up."},
            {"Last train","A child's ticket is stamped tomorrow. There is no station on this side of the Gate.","Someone scratched a timetable into the wall. Every arrival matches a missing hunter.","The conductor crossed out the final stop and signed your name. You tear out the page."},
            {"Borrowed voices","The scout recorded her own voice asking for help three rooms ahead.","Her notes say the echo gets one word wrong. Tonight it called her by her old name.","A cracked crystal repeats the call. Inside it, the scout has left directions home."},
            {"An empty throne","A torn banner lists the names of twelve kings. The ink is still wet.","Eleven crowns sit in a circle. The smallest has been repaired with copper wire.","The twelfth king was a child. The others stayed behind to hold the door for her."},
            {"The lighthouse","A salt-stained ledger records a shipwreck a hundred miles inland.","The keeper wrote that he turned the light away from the city every night.","The beam was a lure. The keeper led the fleet into the Gate and sank it here."},
        }
        local tale=tales[math.random(#tales)]
        inst.records={}
        for step,index in {1,math.ceil(#inst.rooms/2),#inst.rooms} do
            local layout=inst.rooms[index].layout
            local pos=layout.near or layout.center
            local arena=inst.rooms[index].arena or (inst.rooms[1].layout.center-layout.center).Magnitude<1
            if arena then
                local angle=step*math.pi*2/3
                local radius=math.min(layout.size.X,layout.size.Y)*.23
                pos=layout.center+Vector3.new(math.cos(angle)*radius,0,math.sin(angle)*radius)
            end
            local beacon=Instance.new("Part")
            beacon.Name="Field recording "..step
            beacon.Anchored=true
            beacon.CanCollide=false
            beacon.CanTouch=false
            beacon.Material=Enum.Material.Neon
            beacon.Color=Color3.fromRGB(100,224,255)
            beacon.Size=Vector3.new(.45,1.3,.45)
            beacon.CFrame=CFrame.new(pos.X+3,layout.floorY+2.2,pos.Z)*CFrame.Angles(0,.6,.35)
            beacon.Parent=inst.layout.model
            local q=Instance.new("ProximityPrompt")
            q.ActionText="Recover recording"
            q.ObjectText=tale[1].."  "..step.."/3"
            q.HoldDuration=.35
            q.RequiresLineOfSight=false
            q.MaxActivationDistance=12
            q.Parent=beacon
            q.Enabled=index<=(inst.at or 1)
            beacon.Transparency=if q.Enabled then 0 else 1
            local function recover(player)
                if index>(inst.at or 1) or inst.done or byPlayer[player]~=inst or inst.players[player]~="in" then return end
                local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                local life=lifeOfPlayer(player)
                if not root or (root.Position-beacon.Position).Magnitude>14 or not life or not life.alive or inst.lifeRefs[player]~=life then return end
                local notes=inst.records[player] or {}
                inst.records[player]=notes
                local message=tale[step+1]
                if not notes[step] then
                    notes[step]=true
                    if notes[1] and notes[2] and notes[3] then
                        D.haulNews(inst, player)
                        local had=S.opened.have(life)
                        life.mats.crystals=(life.mats.crystals or 0)+2+inst.rank
                        S.opened.tell(player,life,had,{title=string.upper(tale[1]).."  ·  COMPLETE",what="gift",rank=inst.rank})
                        D.haulNews(inst, player, true)
                    end
                end
                L.event:FireClient(player,{fx="story",who=tale[1].."  "..step.."/3",line=message})
            end
            q.Triggered:Connect(recover)
            inst.scanners=inst.scanners or {}
            inst.scanners[step]={part=beacon,read=recover,stage=index,prompt=q}
        end
    end
	-- who waits behind a Gate nobody has gone into yet, and its boss: what its place and rank say
	function D.kindsFor(typeId: string?, rank: number, kind: string?): { string }
		local out: { string } = {}
		pcall(function()
			local theme = if kind == "red" then "redforest" else Builder.themeFor({ kind = kind or "raid", rank = rank, dungeon = typeId })
			for _, k in Builder.monstersFor(theme, rank) or {} do
				table.insert(out, k)
			end
			local boss = typeId and Builder.Types and Builder.Types.bossFor(typeId, rank, kind == "red")
			if boss then
				table.insert(out, boss)
			end
		end)
		return out
	end
	-- who waits in it, bosses too, each once
	function D.kindsIn(inst: any): { string }
		local out: { string } = {}
		local function add(kind: any)
			if type(kind) == "string" and not table.find(out, kind) then
				table.insert(out, kind)
			end
		end
		for _, k in inst.kinds or {} do add(k) end
		for _, room in inst.rooms or {} do
			for _, k in room.kinds or {} do add(k) end
			add(room.bossId)
			-- (whoever it brings into its scene, and the body it stands in if it has none of its own)
			local scene = room.bossId and BossScenes and BossScenes[room.bossId]
			if type(scene) == "table" then
				add(scene.minion)
				add(scene.kind)
			end
		end
		return out
	end
	local function place(player: Player, session: any, inst: any, previous: any?)
		local life = L.lifeOf(session)
		pcall(function() player:RequestStreamAroundAsync(inst.layout.entry.Position, 3) end) -- (streaming: the dungeon is there before you are)
		if inst.tower and (byPlayer[player] ~= previous or not player.Parent or S.sessions[player] ~= session or life ~= L.lifeOf(session) or not life.alive or life.battle or life.battleWith or life.pending or inst.done) then
			return
		end
		local ch = L.spawnCharacter(player, session, if inst.forest then inst.forest.entryOf(player) else inst.layout.entry)
		if not ch then error("Could not place Hunter in Gate") end
		D.fall.hold(player, ch) -- (still for a moment: the floor under them is on its way to their screen)
  local w = L.walking[player]
  if w then
   w.potionReady=0
   w.savedOnce=false
   w.potions = if inst.tower and inst.tower.dry then 0 else potionsOf(inst) + packOfPotions(player)
   if inst.raid and life and life.flags.raidBrew then
       w.potions+=1
       life.flags.raidBrew=nil
   end
			w.dungeon = inst.id
			w.invulnUntil = os.clock() + 8
			inst.entryReadyAt = inst.entryReadyAt or (os.clock() + (if inst.raid and inst.rank <= Dungeon.Early.TUNE.upTo and not inst.fresh then Dungeon.Early.TUNE.wait else Dungeon.TUNING.ENTRY_WAIT))
		end
		if ch then
			ch:SetAttribute("Dungeon", inst.id)
			ch:SetAttribute("Potions",if w then w.potions else potionsOf(inst))
			-- a Gate is begun whole. (The life's own Health is what the last Gate left of it: nothing in the city gives it
			-- back, so the next one was begun with half a bar.) Whoever comes back into the same Gate has what they had
			inst.begun = inst.begun or {}
			if life and not inst.tower and not inst.begun[player] then
				inst.begun[player] = true
				life.stats[sim.vital] = math.max(life.stats[sim.vital] or 0, sim:maxHealthOf(life))
			end
			-- the life's own Health, as a share of the body it has here
			local h = ch:FindFirstChildOfClass("Humanoid")
			if h and life then
				local ratio = math.clamp((life.stats[sim.vital] or 0) / math.max(1, sim:maxHealthOf(life)), 0.01, 1)
				h.Health = if inst.tower then h.MaxHealth else h.MaxHealth * ratio
			end
		end
		inst.lifeRefs = inst.lifeRefs or {}
		inst.lifeRefs[player] = life
		inst.players[player] = "in"
		byPlayer[player] = inst
		pcall(function() player:SetAttribute("GateKinds", table.concat(D.kindsIn(inst), ",")) end) -- (client/KitDresser: their models, ahead)
		L.event:FireClient(player, { walk = true })
        layRecords(inst)
		-- the way in, as the camera sees it: from the entry, toward the first room
		do
			local e = inst.layout.entry.Position
			local first = inst.rooms[1] and inst.rooms[1].layout
			local toward = if first then first.center + Vector3.new(0, 6, 0) else e + Vector3.new(0, 0, -40)
			-- (the folded exam centre, the first time: client/MeasureScenes)
			local film = D.classTrial.measure.arrive(inst, life, w, e, first)
			-- (a life's first Gate: what is in it, on the card. Said a moment later it came in the middle of the first blows)
			L.event:FireClient(player, film or { fx = "cine", kind = "gateEnter", line = if inst.maiden then Dungeon.First.TWIST.line else nil, at = v3t(e), look = v3t(toward), title = inst.title, sub = inst.place, rank = inst.rank, red = nil, danger = inst.danger or nil })
            if inst.forest and life then
                Red.stamp(inst, life)
            end
            if inst.kind=="red" and not inst.forest then
                task.delay(2.4,function()
                    if byPlayer[player]~=inst or inst.done then return end
                    L.event:FireClient(player,{fx="sealed",at=v3t(e)})
                    L.event:FireClient(player,{fx="story",who="RED GATE",tone="danger",line="The exit has sealed. Defeat the boss to get home."})
                    -- (the rules of a Red Gate, said once on the way in: the HUD's rules card)
                    L.event:FireClient(player,{redGate={title="RED GATE",rules=RED.rules,hoard=RED.reward.name}})
                end)
            end
		end
		if inst.tower then
			tell(inst)
			return
		end
		-- (High-Danger: said once, on the way in)
		if inst.danger then
			L.event:FireClient(player, { fx = "story", who = "", line = "HIGH-DANGER: what lives in here is stronger, there are more elites, and you carry one potion.", tone = "danger" })
		end
		-- (this run's twist, said once the way in has been shown)
		if inst.twists and #inst.twists > 0 and not inst.maiden then
			local lines = {}
			for _, t in inst.twists do
				table.insert(lines, t.name .. ": " .. t.line)
			end
			task.delay(if inst.danger then 7 else 4.5, function()
				if byPlayer[player] == inst and not inst.done then
					L.event:FireClient(player, { fx = "story", who = "This Gate", line = table.concat(lines, " "), tone = "info" })
				end
			end)
		end
		-- (who remembers them, and what their trade does in here: server/HunterLive/MemoryGates)
		if D.memory then
			pcall(D.memory.enters, inst, player)
		end
		-- (what somebody at school wants out of this one: server/HunterLive/AfterSchool)
		if D.school then
			local okA, errA = pcall(D.school.enters, inst, player)
			if not okA then
				warn("[Dungeon] what school wanted, at the door: " .. tostring(errA))
			end
		end
		if inst.way and D.ways then
			local okW, errW = pcall(D.ways.enters, inst, player)
			if not okW then
				warn("[Dungeon] the way on, at its door: " .. tostring(errW))
			end
		end
		-- (the host's raid party comes in behind them)
		if player == inst.host then
			local hb = inst.hostLife and inst.hostLife.battle
			if hb and inst.story then
				pcall(D.gotAway.party, inst, hb)
			end
			-- (and the Hunters of your own guild you asked along: Games/BitLeveling/GuildPeople)
			if hb and not inst.alliesIn then
				pcall(D.bringRecruits, inst, hb)
				pcall(D.bringOwed, inst, hb)
				if inst.recruitLead and not inst.recruitSaid then
					inst.recruitSaid = true
					fxTo(inst, "story", { who = inst.recruitLead, line = "You asked, so here I am. Lead the way.", tone = "info" })
				end
			end
			bringAllies(inst)
			-- (what you let be sold is in your own team's hands: MainStories.blade)
			if inst.allies and inst.allies[1] and not inst.bladeAsked then
				inst.bladeAsked = true
				local ms = sim.pack.mainStories
				local ok, how, says, why = pcall(function()
					if ms and ms.blade then
						return ms.blade(inst.hostLife)
					end
					return nil
				end)
				if ok and how then
					local who = inst.allies[1]
					for _, r in inst.allies do
						local cls = r.ally and r.ally.class
						if how == "lent" then
							r.blade = ms.BLADE.lent
						elseif cls == "fighter" or cls == "tanker" or cls == "assassin" then
							who = r
							break
						end
					end
					if how == "snap" then
						who.blade = ms.BLADE.snap
					end
					if says then
						sayLines(inst, { { who = who.ally and who.ally.name or "Your partner", line = says, tone = if how == "snap" then "danger" else "good" }, { who = "Because", line = why, tone = "info" } })
					end
				end
			end
			-- (said once, so a Gate a rank up is a choice and not a surprise)
			if inst.raid and not storyOf(inst) and not inst.underdogSaid then
				inst.underdogSaid = true
				local over = inst.rank - (HW.playerRank(sim, inst.hostLife) or 1)
				if over >= 1 then
					fxTo(inst, "story", { who = "Gate reading", tone = "info", line = if over >= 2 then "This Gate is two ranks over you. Nobody would blame you for walking out."
						else "This Gate is a rank over you. Read every mark. Leave if it turns." })
				end
			end
			-- (a story Gate: what's said on the way in)
			local st = storyOf(inst)
			if st and st.beats and not inst.enterSaid then
				inst.enterSaid = true
				-- (a main story's: what you did, and when, is said first)
				local ms = sim.pack.mainStories
				local ok, why = pcall(function()
					return ms and ms.enter and ms.enter(sim, inst.hostLife, inst.story)
				end)
				if ok and why then
					local lines = { why }
					for _, l in st.beats.enter or {} do
						table.insert(lines, l)
					end
					sayLines(inst, lines)
				else
					sayLines(inst, st.beats.enter)
				end
			elseif not inst.enterSaid and inst.hostLife then
				-- (the long night: who came, what each of them does, and whose place is empty)
				inst.enterSaid = true
				local ms = sim.pack.mainStories
				local ok, lines = pcall(function()
					return ms and ms.night and ms.night(inst.hostLife)
				end)
				if ok and lines and #lines > 0 then
					sayLines(inst, lines)
				end
			end
		end
		-- (what each Hunter's own life brings in with them, once: pack.carry, said to them alone)
		local cw = L.walking[player]
		if cw and cw.carried ~= inst.id and sim.pack.carry then
			cw.carried = inst.id
			local mine = lifeOfPlayer(player)
			local ok, line = pcall(sim.pack.carry.enter, mine, inst.rank, mine and HW.playerRank(sim, mine) or 1)
			if ok and line and not inst.forest then
				line.fx = "story"
				task.delay(6, function() -- (after who's with you, and what the Gate is)
					if player.Parent and byPlayer[player] == inst and not inst.done then
						L.event:FireClient(player, line)
					end
				end)
			end
		end
		-- (going in together: their own record of the run, and who is carried now)
		G.onEnter(inst, player)
		if L.entered then
			L.entered(player, inst)
		end
		if inst.powers then
			L.powers.start(inst, player)
		end
		do -- (from one Gate straight into the next no new body is made)
			local session = S.sessions[player]
			local life = session and session.profile and session.profile.Data and session.profile.Data.life
			if life then
				Dungeon.First.mark(HW, life, if inst.maiden then inst.rank elseif L.rankOf then L.rankOf(session) else inst.rank, player.Character)
			end
		end
		tell(inst)
	end

	function D.of(player: Player): any
		return byPlayer[player]
	end

	-- somebody is still standing in it (its books also keep whoever left early)
	function D.anyoneIn(inst: any): boolean
		for p in inst.players do
			if byPlayer[p] == inst then
				return true
			end
		end
		return false
	end

	-- a Gate whose fight is no longer the life's fight (the mod menu started another, a card
	-- cleared it): nothing in it may pay out or end the life's new fight
	function D.stale(inst: any): boolean
		return inst ~= nil and not inst.done and inst.battle ~= nil and inst.hostLife ~= nil and inst.hostLife.battle ~= inst.battle
	end
	-- close a stale Gate: everyone in it is put back outside, nobody is paid, nothing is lost. (Somebody
	-- else is still up in there: it's theirs from now on, and only the one whose fight it was goes out)
	function D.abandon(inst: any)
		if inst.tower then
			D.tower.close(inst, "The climb ended.")
			return
		end
		if not inst.done and inst.host and D.stale(inst) and G.pass and G.pass.stale(inst) then
			return
		end
		inst.done = true
		inst.state = "abandoned"
		if D.seats then
			D.seats.over(inst, "shut")
		end
		inst.endedAt = os.clock()
		inst.closeAt = os.clock()
		for player in inst.players do
			if sim.pack.carry then
				sim.pack.carry.leave(lifeOfPlayer(player))
			end
			if byPlayer[player] == inst then
				pcall(G.unmark, inst, player)
				pcall(putOutside, player)
			end
		end
		inst.players = {}
		pcall(destroy, inst)
	end

	-- THE WAY IN, WHILE THE PLACE IS BUILT (server/HunterLive/Breath: over some frames, or everybody in the city
	-- stood still for it). The Hunter stands at the Gate, nothing can touch them, their screen says so
	-- (client/WorkBoards "gateWait"); a second press, and a friend who comes after, wait for the same one
	D.slow = { Breath = require(script.Parent:WaitForChild("Breath")) :: any, building = {} :: { [string]: boolean }, held = setmetatable({}, { __mode = "k" }) :: any }
	function D.slow.gone(player: Player, session: any, life: any, b: any): boolean
		local now = byPlayer[player]
		return player.Parent == nil or S.sessions[player] ~= session or L.lifeOf(session) ~= life or not life.alive or life.battle ~= b or (now ~= nil and not now.done)
	end
	function D.slow.hold(player: Player)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local w = L.walking[player]
		local hold = { root = root, walk = w, safe = w and w.invulnUntil }
		D.slow.held[player] = hold
		if root then
			root.Anchored = true
		end
		if w then
			hold.own = os.clock() + 45
			w.invulnUntil = hold.own
		end
		L.event:FireClient(player, { gateWait = true })
	end
	function D.slow.letGo(player: Player)
		local hold = D.slow.held[player]
		if not hold then
			return
		end
		D.slow.held[player] = nil
		-- (inside they have a new body, and the way in keeps that one safe by itself)
		if hold.root and player.Character and hold.root:IsDescendantOf(player.Character) and not byPlayer[player] then
			hold.root.Anchored = false
		end
		if hold.walk and hold.walk.invulnUntil == hold.own then
			hold.walk.invulnUntil = hold.safe
		end
		if player.Parent then
			L.event:FireClient(player, { gateWait = false })
		end
	end

	-- the life has gone into a Gate: its own dungeon, or the one of the friend it joined
	function D.enter(player: Player, session: any): boolean
		if not session.openingFinished then return false end
		local life = L.lifeOf(session)
		if not life or not life.alive then
			return false
		end
		-- (no child walks into a Gate, whatever card or friend asks: everything of a Hunter's starts at 12)
		if (tonumber(life.age) or 0) < 12 then
			return false
		end
		-- (it is being built this moment: theirs, pressed twice, or the friend's they go in after)
		local whose = if life.battle then tostring(life.id) else tostring(life.battleWith)
		if D.slow.building[whose] then
			local untilTime = os.clock() + 40
			while D.slow.building[whose] and os.clock() < untilTime do
				task.wait()
			end
			if D.slow.building[whose] or player.Parent == nil or S.sessions[player] ~= session or L.lifeOf(session) ~= life then
				return false
			end
			return D.enter(player, session)
		end
		-- (they had a place in a Gate they lost the connection in, and take this one instead)
		if life.gateSeat and D.seats then
			D.seats.gaveUp(player, session)
		end
		-- (a life with a seat in a Red Gate: back into that forest, or nowhere yet)
		local seat = nil
		if Red then
			seat = Red.enter(player, session, life)
			if seat == false then
				return false
			end
		end
		local old = byPlayer[player]
		local was: boolean? = nil
		if old and D.stale(old) then
			-- (a Gate left over from a fight that's gone: out of it, then into the life's real one)
			was = wasWalking[player]
			D.abandon(old)
			old = nil
		end
		if old then
			if not old.done then
    if not player.Character or player.Character:GetAttribute("Dungeon")~=old.id then place(player,session,old) end
    L.event:FireClient(player, { walk = true, dungeon = viewOf(old, player) })
				return true
			end
			-- still standing in a Gate that is over: they leave it for the next one
			was = wasWalking[player]
			-- (straight on to the next one: the card for this one waits for them outside)
			D.takeHoard(player)
			local card = gotCard(old, player)
			if card then
				L.event:FireClient(player, card)
			end
		end
		-- (the floor of the old one stays under them until the new one is there)
		local function outOfOld()
			if old and byPlayer[player] == old then
				old.players[player] = nil
				byPlayer[player] = nil
				if not D.anyoneIn(old) then
					destroy(old)
				end
			end
		end
		local inst, fresh = seat or nil, false
		if inst then
			-- (their own seat)
		elseif life.battle then
			for _, i in instances do
				if i.hostLife == life and not i.done then
					inst = i
				end
			end
			if not inst then
				local b = life.battle
				local before = b.physical
				D.slow.building[whose] = true
				b.physical = true -- (walked already: nobody fights it on a card while it is built)
				local ok, made = pcall(D.slow.Breath.slowly, function()
					D.slow.hold(player)
				end, create, player, session, life)
				if not ok or not made then
					D.slow.building[whose] = nil
					-- (the connection is gone: it is still a walked one, and they are put back in when they return)
					if player.Parent ~= nil then
						b.physical = before
					end
					D.slow.letGo(player)
					if not ok then
						error(made, 0)
					end
					return false
				end
				inst, fresh = made, true
			end
		elseif life.battleWith then
			for _, i in instances do
				if tostring(i.hostLife.id) == life.battleWith and not i.done then
					inst = i
				end
			end
		end
		outOfOld()
		if not inst then
			return false
		end
		wasWalking[player] = if was ~= nil then was else L.walking[player] ~= nil
		local ok, err = pcall(place, player, session, inst)
		if fresh then
			D.slow.building[whose] = nil
			D.slow.letGo(player)
			if not ok and not D.anyoneIn(inst) then
				destroy(inst) -- (nobody ever came in: an empty Gate isn't left standing)
			end
		end
		if not ok then
			error(err, 0)
		end
		return true
	end

	-- pulling out: the way you came in
	function D.leave(player: Player)
		local inst = byPlayer[player]
		if inst and inst.tower then
			D.tower.out(inst, player, false)
			return
		end
		if not inst then
			return
		end
		if inst.done then
			-- (the Gate is cleared, or lost: just going home)
			D.takeHoard(player)
			inst.players[player] = nil
			putOutside(player)
			if not D.anyoneIn(inst) then
				destroy(inst)
			else
				tell(inst) -- (who leads on from here may be somebody else now)
			end
			return
		end
		-- a Red Gate has sealed behind them: the only way out is through
		if inst.kind == "red" or inst.kind == "double" then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			L.event:FireClient(player, { fx = "story", who = "", line = if inst.kind == "double" then "The door you came through has closed. It doesn't open from this side." elseif inst.forest then "There is no way back. Live through it, or kill them both." else "The Gate has sealed behind you. The only way out is through its boss.", tone = "danger" })
			if root then
				L.event:FireClient(player, { fx = "sealed", at = { root.Position.X, root.Position.Y, root.Position.Z } })
			end
			return
		end
		-- (down, with the others still fighting: you wait for a hand up; nobody walks out of it)
		if inst.players[player] == "down" then
			local left = math.max(0, math.ceil((inst.downAt and inst.downAt[player] or os.clock()) + BLEED_OUT - os.clock()))
			L.event:FireClient(player, { fx = "story", who = "", line = string.format("You're down. A teammate has %d seconds to help you up. If nobody does, %s.", left, if safeGate(inst) then "you are pulled out, alive" else G.fallCosts(player, "your")), tone = "danger" })
			return
		end
		inst.players[player] = "fled"
		local life = lifeOfPlayer(player)
		-- (pack.ways: walking out while somebody is still on the floor in there)
		local behind = #standing(inst) > 0
		for _, r in inst.allies or {} do
			behind = behind or r.knocked ~= nil
		end
		if behind and life and sim.pack.ways then
			pcall(sim.pack.ways.deed, life, "left")
		end
		-- (going in together: you leave on your own, with what you got; the others are told, and fight on)
		if not G.goesOn(inst, player, "%s pulled out.") then
			G.onLeave(inst, player)
			finish(inst,"fled")
		end
		putOutside(player)
		inst.players[player] = "fled"
	end

	-- a Hunter whose life ended in there leaves the raid's books (the city takes them out)
	function D.zero(hum: any)
		hum.Health = 0
	end
	function D.forget(player: Player)
		local inst = byPlayer[player]
		if inst and inst.tower then
			D.tower.out(inst, player, true)
			return
		end
		if inst then
			G.unmark(inst, player)
			inst.players[player] = nil
			if inst.recs and inst.recs[player] then
				inst.recs[player].fell = true
			end
			if inst.downAt then
				inst.downAt[player] = nil
			end
			local heir = player == inst.host and not inst.done and G.pass and G.pass.pass(inst, player)
			if heir then
				G.pass.leads(inst, heir)
			end
		end
		byPlayer[player] = nil
		wasWalking[player] = nil
	end

	-- their character fell in there
	function D.onDown(player: Player): boolean
		local inst = byPlayer[player]
		if inst and inst.tower then
			D.tower.out(inst, player, false)
			return true
		end
		if not inst then
			return false
		end
        if inst.done then return false end
        if not inst.lifeRefs or inst.lifeRefs[player] ~= lifeOfPlayer(player) then return false end
        if inst.players[player]=="down" then return true end
        inst.players[player]="down"
        if inst.storyDef then D.classTrial.fell(inst,player) end
        -- (someone who can still help them up: another player, or the raid's own NPC party, Allies)
        if #standing(inst)>0 or alliesUp(inst)>0 then
            G.onDown(inst,player)
            tell(inst)
            return true
        end
        G.note(inst,player,{downs=1})
        local life,session=lifeOfPlayer(player)
        -- (a SAFE Gate, a practice one or a class trial's: the wardens pull them out, alive)
        if life and life.alive and not safeGate(inst) then
            local report=sim.newReport()
            sim:kill(life,report,"Fell inside "..tostring(inst.title or "a Gate"))
            inst.reports[tostring(life.id)]=report
            if #standing(inst)>0 then
                local res=S.lifeResponse(session,report)
                res.applyAll=true
                S.pushTo(player,res)
            end
        end
		if #standing(inst) == 0 then
			finish(inst, "lost")
		else
			tell(inst)
		end
		return true
	end

	-- a potion: two a dungeon
	-- (dry: they are short of MP, so it is worth drinking at full Health too)
	function D.potion(player: Player, dry: boolean?): boolean
		local inst = byPlayer[player]
		local w = L.walking[player]
		local ch = player.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
        if not inst or inst.done or inst.players[player]~="in" or not w or not h or h.Health<=0 or (w.potions or 0)<=0 or (L.powers and L.powers.dry(player)) or (inst.storyDef and inst.storyDef.oath and inst.storyDef.oath.id=="potions") then return false end
        local allies={}
        for _,ally in standing(inst) do
            if ally~=player and (ally.Character:GetPivot().Position-ch:GetPivot().Position).Magnitude<=18 then
                local ah=ally.Character:FindFirstChildOfClass("Humanoid")
                if ah and ah.Health<ah.MaxHealth then table.insert(allies,ah) end
            end
        end
        if (w.potionReady or 0)>os.clock() or (h.Health>=h.MaxHealth and #allies==0 and not dry) then return false end
        w.potionReady=os.clock()+7
        w.potions-=1
        for _,ah in allies do ah.Health=math.min(ah.MaxHealth,ah.Health+ah.MaxHealth*.10) end
        local heal=math.min(h.MaxHealth-h.Health,h.MaxHealth*.24)
        h.Health=math.min(h.MaxHealth,h.Health+heal)
		ch:SetAttribute("Potions", w.potions)
		local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			fxTo(inst, "potion", { player = player.UserId, at = { root.Position.X, root.Position.Y, root.Position.Z }, amount = math.floor(heal) })
		end
		tell(inst)
		return true
	end

	-- a blow that would kill: a potion still in the pack is drunk for them, at the last moment
	-- somebody bound to you, on their feet beside you: once a Gate they take it instead, and go down
	-- (Games/BitLeveling/Bonds). Help them up in time, or it's for real.
	local function firstOf(player: Player): string
		local life = lifeOfPlayer(player)
		return tostring(life and life.first or player.DisplayName)
	end
	local function stepsIn(inst: any, player: Player, w: any, h: any): boolean
		local bonds = sim.pack.bonds
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not bonds or not inst or inst.done or not w or not h or not root or w.boundSaved == inst.id then
			return false
		end
		for _, r in inst.allies or {} do
			local rr = r.model and r.model.PrimaryPart
			if r.ally and r.ally.rel and rr and r.hum.Health > 0 and not r.knocked and (rr.Position - root.Position).Magnitude <= 60 then
				local mine = lifeOfPlayer(player)
				local _, rel = nil, nil
				if (r.relLife or r.hostLife) == mine then -- (whose people they are: a number in that one life)
					_, rel = bonds.beside(mine, r.ally.rel)
				end
				if rel and bonds.stepOf(rel.bond) >= 5 then
					w.boundSaved = inst.id
					pcall(function()
						r.model:PivotTo(root.CFrame * CFrame.new(0, 0, -3))
					end)
					h.Health = math.max(1, h.MaxHealth * 0.25)
					w.invulnUntil = os.clock() + 1.5
					if Npcs.hurtAlly then
						pcall(Npcs.hurtAlly, r, 1e9)
					end
					fxTo(inst, "story", { who = rel.first, line = string.format("%s stepped in front of %s. Get them up!", rel.first, firstOf(player)), tone = "danger" })
					tell(inst)
					return true
				end
			end
		end
		return false
	end
	-- THE MOVE THE TWO OF YOU DO: your ultimate, with somebody close at your side, once a Gate. They do
	-- it with you, on the same spot (server/HunterLive/Allies joint).
	local function together(inst: any, player: Player)
		local bonds, w = sim.pack.bonds, L.walking[player]
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not bonds or not Npcs.jointAlly or not w or not root or inst.done or w.jointAt == inst.id then
			return
		end
		local life = lifeOfPlayer(player)
		local best, bond, name = nil, -1, nil
		for _, r in inst.allies or {} do
			local rr = r.model and r.model.PrimaryPart
			if r.ally and r.ally.rel and (r.relLife or r.hostLife) == life and rr and r.hum.Health > 0 and not r.knocked and (rr.Position - root.Position).Magnitude <= 80 then
				local _, rel = bonds.beside(life, r.ally.rel)
				local move = rel and bonds.joint(life, rel)
				if move and rel.bond > bond then
					best, bond, name = r, rel.bond, move
				end
			end
		end
		if not best then
			return
		end
		w.jointAt = inst.id
		local rel = select(2, bonds.beside(life, best.ally.rel))
		task.delay(0.35, function()
			if inst.done or not root.Parent then
				return
			end
			local ok, n = pcall(Npcs.jointAlly, best, root, 1 + (bonds.beside(life, best.ally.rel)))
			fxTo(inst, "story", { who = firstOf(player) .. " and " .. tostring(rel and rel.first or best.ally.name), line = tostring(name) .. "!", tone = "good" })
			inst.jointHit = if ok then n else 0
		end)
	end
	D.together, D.stepsIn = together, stepsIn
	function D.lethal(player: Player, _damage: number): boolean
		local inst = byPlayer[player]
		local w = L.walking[player]
		-- (Last Light, Hunter/Milestones: once a Gate, on its own, before any potion)
		if inst and w and not inst.done and w.lastLight ~= inst.id and L.perk and L.perk(player, "last_light") then
			local own = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if own then
				w.lastLight = inst.id
				own.Health = math.max(1, own.MaxHealth * 0.1)
				w.invulnUntil = os.clock() + 1.2
				return true
			end
		end
		local ch = player.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		if not inst or inst.done or not w or not h or (w.potions or 0) <= 0 or (L.powers and L.powers.dry(player)) or (inst.storyDef and inst.storyDef.oath and inst.storyDef.oath.id == "potions") then
			return stepsIn(inst, player, w, h)
		end
		if w.savedOnce then return stepsIn(inst, player, w, h) end
        w.savedOnce=true
        w.potionReady=os.clock()+7
        w.potions -= 1
        h.Health = math.max(1, h.MaxHealth * 0.18)
		w.invulnUntil = os.clock() + 1.2
		ch:SetAttribute("Potions", w.potions)
		local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			fxTo(inst, "potion", { player = player.UserId, at = { root.Position.X, root.Position.Y, root.Position.Z }, amount = math.floor(h.MaxHealth * 0.18), saved = true })
		end
		tell(inst)
		return true
	end

	-- what a player did to a monster, and what was done to them (for the summary)
	function D.dealt(player: Player, amount: number, killed: boolean, m: any?)
		local inst = byPlayer[player]
		if m then
			m.lastBy = player
		end
		if inst and m and m.caught and not m.caughtTold then
			m.caughtTold = true
			D.once(inst, player, "caught", D.PACK.caught)
		end
		-- (the boss remembers who hurts it: BossMind's threat)
		if m and m.mind and BossMind then
			BossMind.noteDealt(m.mind, player, amount, os.clock())
		end
		if inst then
			inst.dealt += amount
			if killed then
				inst.kills += 1
				pcall(D.run.kill, inst, player, m, os.clock())
			end
			-- (and on their own record: the group's results)
			G.note(inst, player, { dealt = amount, kills = if killed then 1 else 0 })
		end
	end
	-- whose hall this Gate has (server/HunterLive/DungeonMine), or nil: a Gravecaller's own, else their class's. Once
	-- somebody is a Gravecaller, theirs is due at once (gw.mineOf: which one it was the last time)
	function D.classHall(life: any): string?
		return Dungeon.Turns.Mine.key(L.classOf and L.classOf(life), if L.graveOf and L.graveOf(life) then "gravecaller" else nil)
	end
	function D.hallDue(life: any, seed: number): string?
		local gw, Mine = HW.state(life), Dungeon.Turns.Mine
		local key = D.classHall(life)
		local had = if key == "grave" and gw.mineOf ~= "grave" then nil else gw.mineHall
		return if key and Mine.due({ raids = tonumber((gw.counts or {}).raids) or 0, had = had, seed = seed }) then key else nil
	end
	-- a Hunter did what only their class does (server/HunterLive/Ways, Risen)
	function D.noteWay(player: Player, what: string, m: any)
		local inst = byPlayer[player]
		if inst and D.turns then
			D.turns.mine.did(inst, player, what, m)
		end
	end
	-- a move cast in a Gate (server/HunterLive castAbility): the boss sees heals and ultimates
	function D.noteCast(player: Player, ab: any)
		local inst = byPlayer[player]
		local mind = inst and inst.boss and inst.boss.mind
		if mind and BossMind then
			BossMind.noteCast(mind, player, ab, os.clock())
		end
		if inst and ab and ab.slot == "G" then
			together(inst, player)
		end
		if inst and D.turns then
			local ok, err = pcall(D.turns.lesson.cast, inst, player, ab)
			if not ok then
				warn("[Dungeon] a move learned: " .. tostring(err))
			end
			D.turns.mine.did(inst, player, "move", ab)
		end
		if inst and D.classTrial.measure and D.classTrial.measure.cast then
			D.classTrial.measure.cast(inst, player, ab) -- (one that writes down what you do: Measure/Auditor)
		end
	end
	-- nearly gone, once a Gate: what you carried in gets you up (pack.carry)
	local function carried(inst: any, player: Player)
		local carry, w = sim.pack.carry, L.walking[player]
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not carry or not w or not h or inst.done or w.carryTurned == inst.id or h.Health <= 0 or h.Health > h.MaxHealth * carry.LOW then
			return
		end
		w.carryTurned = inst.id
		local life = lifeOfPlayer(player)
		local ok, t = pcall(carry.turn, life)
		if not ok or not t then
			return
		end
		h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * t.heal)
		local mana = L.manaOf and L.manaOf(player, S.sessions[player])
		if mana and t.mana > 0 then
			mana.cur = math.min(mana.max, mana.cur + mana.max * t.mana)
		end
		local root = player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			fxTo(inst, "potion", { player = player.UserId, at = { root.Position.X, root.Position.Y, root.Position.Z }, amount = math.floor(h.MaxHealth * t.heal) })
		end
		L.event:FireClient(player, { fx = "story", who = t.who, line = t.line, tone = t.tone })
	end
	function D.took(player: Player, amount: number)
		local inst = byPlayer[player]
		if inst then
			inst.taken += amount
			G.note(inst, player, { taken = amount })
			carried(inst, player)
			if inst.school then
				pcall(D.school.took, inst, player, amount)
			end
		end
	end

	function D.left(player: Player)
		local inst = byPlayer[player]
		D.tower.forget(player)
		if inst and inst.tower then
			D.tower.out(inst, player, true)
			return
		end
		if inst and inst.done then
			D.takeHoard(player)
		end
		-- (the connection is gone, and somebody else is still up in there: they go on)
		if inst and not inst.done and not inst.forest and G.isGroup(inst) and G.dropped(inst, player) then
			byPlayer[player] = nil
			wasWalking[player] = nil
			return
		end
		if sim.pack.carry then
			sim.pack.carry.leave(lifeOfPlayer(player))
		end
		byPlayer[player] = nil
		wasWalking[player] = nil
		-- (out of a red forest nobody walks: a dropped connection keeps its place for a while)
		if inst and inst.forest and Red.drop(player, inst) then
			return
		end
		if inst then
			if not inst.done and (player==inst.host or inst.players[player]=="in" or inst.players[player]=="down") then
                inst.players[player]="fled"
                G.onLeave(inst,player)
                if player==inst.host or #standing(inst)==0 then
					finish(inst, "fled")
				end
			end
			inst.players[player] = nil
		end
	end

	-- ── LAID-OUT GATES (DungeonBuilder.plan's layouts) ────────────────────────────
	-- is a point inside a room (its floor's box, up to its roof: a tower's floors are stacked)
	local function insideRoom(layout: any, p: Vector3, mx: number?, mz: number?): boolean
		local off = p - layout.center
		return math.abs(off.X) < layout.size.X / 2 - (mx or 2) and math.abs(off.Z) < layout.size.Y / 2 - (mz or 6) and off.Y > -6 and off.Y < (layout.height or 60)
	end
	D.insideRoom = insideRoom
	-- is a point through a room's way on (past the wall it's in, or up or down a storey from it)
	local function beyondExit(layout: any, p: Vector3): boolean
		local exit = layout.exitCF
		if exit then
			return (p - exit.Position):Dot(exit.LookVector) > 2 or p.Y > layout.floorY + (layout.height or 60) + 2 or p.Y < layout.floorY - 8
		end
		return p.Z <= layout.center.Z - layout.size.Y / 2 - 2
	end
	D.beyondExit = beyondExit
	-- HALLS IN ANY ORDER (DungeonBuilder's hub and open cave: room.group, and what the group opens):
	-- the hall walked into is the next one, whichever it is; the doors open when enough are done, and
	-- whoever walks through one of those is done with the rest.
	local function groupOf(inst: any, room: any): any?
		local g = room and room.group and inst.layout and inst.layout.groups
		return g and g[room.group] or nil
	end
	function D.groupLine(inst: any, room: any): string?
		local g = groupOf(inst, room)
		if not g then
			return nil
		end
		local done, need = g.done or 0, g.need
		if done >= need then
			return "The way on is open. More to clear here if you want it"
		end
		return if done == 0 then "Pick any way in" else string.format("Pick the next: %d of %d done", done, need)
	end
	-- (a move just opened and its stone one stands there: that first. "Go on" beside "try it on the stone one" was two
	-- things to do at once)
	function D.newMove(inst: any, player: any): string?
		local les = inst.lesson
		return if les and les.stone and player and les.who and les.who[player] then "Try your new move on the stone one" else nil
	end
	-- (two doors, and what is behind each: DungeonForks)
	function D.forkLine(room: any): string?
		if not room or not room.alt or room.chose or not room.layout.fork or not room.alt.fork then
			return nil
		end
		return Builder.Forks.line(room.layout.fork, room.alt.fork)
	end
	local function chooseNext(inst: any, room: any): any
		local g = room and room.state == "wait" and groupOf(inst, room)
		if not g then
			return room
		end
		local open = (g.done or 0) >= g.need
		local found, past = nil, nil
		for _, player in standing(inst) do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				for i = inst.at, #inst.rooms do
					local r = inst.rooms[i]
					if r.state == "wait" and insideRoom(r.layout, root.Position) then
						if r == room then
							return room
						elseif r.group == room.group then
							found = found or i
						elseif open then
							past = past or i
						end
						break
					elseif r.group ~= room.group then
						-- (only the first hall past the group)
						break
					end
				end
			end
		end
		if past and not found then
			for i = inst.at, past - 1 do
				inst.rooms[i].state = "skipped"
			end
			inst.at = past
			tell(inst)
			return inst.rooms[past]
		elseif found then
			local a, b = inst.at, found
			local ra, rb = inst.rooms[a], inst.rooms[b]
			inst.rooms[a], inst.rooms[b] = rb, ra
			ra.index, rb.index = b, a
			ra.approachAt = nil
			return rb
		end
		return room
	end
	local function groupDone(inst: any, room: any)
		local g = groupOf(inst, room)
		if not g then
			return
		end
		g.done = (g.done or 0) + 1
		if g.done == g.need then
			for _, d in g.doors do
				if d.Parent then
					local dp = d.Position
					pcall(function()
						d:Destroy()
					end)
					fxTo(inst, "door", { room = room.index, at = v3t(dp) })
				end
			end
			fxTo(inst, "story", { who = "", line = if g.need < g.of then "A way on has opened. You can still clear the rest first." else "The great door opens.", tone = "party" })
		end
	end
	-- (a shaft: a helper left on a floor above goes to the hatch and drops after you)
	local function hatchFor(inst: any, from: Vector3, to: Vector3): Vector3?
		if inst.layoutKind ~= "shaft" or from.Y - to.Y < 14 then
			return nil
		end
		for _, r in inst.rooms do
			local L = r.layout
			if r.state == "cleared" and L.exitCF and from.Y >= L.floorY - 1 and from.Y < L.floorY + (L.height or 40) then
				return L.exitCF.Position
			end
		end
		return nil
	end
	D.hatchFor = hatchFor
	-- A FORK: whichever side is walked into is the room; the way into the other is sealed
	-- (the side walked into becomes the room; the other is handed back)
	local function takeSide(inst: any, room: any, chosen: any): any
		room.chose = true
		local other = if chosen == room.alt then room.layout else room.alt
		if chosen == room.alt then
			room.layout = chosen
			room.door = chosen.door
			if inst.raid then
				room.event = chosen.event
			end
			room.name = chosen.name or room.name
		end
		return other
	end
	-- (the way into the other side, sealed)
	local function sealOther(inst: any, other: any)
		local at = other and other.nearCF
		if at then
			local ow = (Builder and Builder.OPENING_WIDTH) or 20
			local oh = (Builder and Builder.OPENING_HEIGHT) or 16
			local p = Instance.new("Part")
			p.Name = "Seal"
			p.Anchored = true
			p.Size = Vector3.new(ow + 2, oh + 1, 1.6)
			p.CFrame = at * CFrame.new(0, (oh + 1) / 2, -0.8)
			p.Material = Enum.Material.Neon
			p.Color = Color3.fromRGB(150, 120, 255)
			p.Transparency = 0.35
			p.CastShadow = false
			p.Parent = inst.layout.model or folder
			fxTo(inst, "sealed", { at = v3t(at.Position) })
			fxTo(inst, "story", { who = "", line = "Behind you, the other way closes. This is the way you chose.", tone = "plain" })
		end
	end
	local function chooseSide(inst: any, room: any, chosen: any)
		-- (going in together: a party's fork stays open a moment, and can split; GOING IN TOGETHER)
		if G.isGroup(inst) then
			G.openFork(inst, room, takeSide(inst, room, chosen))
			return
		end
		sealOther(inst, takeSide(inst, room, chosen))
	end
	-- FALLING (server/HunterLive/DungeonFall): whoever is under the floor, in any Gate, is put back
	-- where they last stood: Hunters, whoever walks with them, monsters and bosses
	-- KNOCKED OVER THE EDGE (DungeonDrops): an ordinary foe is gone, and what it had lies where it stood; a strong
	-- one hauls itself out again, hurt. One that only walked in is put back like anybody
	function D.overEdge(inst: any, m: any, to: Vector3)
		local thrown = os.clock() - (m.overAt or -99) < 4
		local strong = m.elite or m.mid or m.boss or m.turned
		local by, near = nil, 90
		for _, player in standing(inst) do
			local root = rootOfPlayer(player)
			local d = root and (root.Position - to).Magnitude or 999
			if d < near then
				by, near = player, d
			end
		end
		if m.lastBy and inst.players[m.lastBy] == "in" then
			by = m.lastBy
		end
		-- (what is two ranks and more above whoever threw it is no ordinary foe to them: a new Hunter with a heavy
		-- hammer doesn't clear an A-rank hall into a hole)
		local life = by and lifeOfPlayer(by)
		local hw = S.Engine and S.Engine.HunterWorld
		if life and hw and not strong then
			local ok, rank = pcall(hw.playerRank, sim, life)
			strong = ok and inst.rank - (rank or 1) >= Builder.Drops.OVER
		end
		if not thrown and not (m.elite or m.mid or m.boss or m.turned) or strong and os.clock() - (m.climbedAt or -99) < Builder.Drops.AGAIN then
			return -- (it only walked in, or it has only just climbed out: put back, and that is all)
		end
		if strong then
			m.climbedAt = os.clock()
			D.edgeHurt(m, m.hum.MaxHealth * (if m.boss or m.mid then 0.03 else Builder.Drops.CLIMB), by, true)
			fxTo(inst, "drop", { what = "climb", at = v3t(to) })
			return
		end
		inst.dropped = (inst.dropped or 0) + 1
		fxTo(inst, "drop", { what = "gone", at = v3t(to) })
		D.edgeHurt(m, m.hum.MaxHealth * 3, by, true)
		if m.hum.Health > 0 then
			m.hum.Health = 0
		end
	end
	if Builder and Npcs.MonsterAI then
		Builder.Drops.guide(Npcs.MonsterAI, Npcs.aiCtx)
	end
	D.fall = Dungeon.Fall.install({
		standing = standing,
		bodies = function(inst: any): { any }
			local out = {}
			for _, room in { inst.rooms[inst.at], (inst.rooms[inst.at] or {}).side } do
				for _, m in room.monsters or {} do
					if hpOf(m) > 0 then
						table.insert(out, { model = m.model, home = m.home, gone = function()
							m.gone = true
						end, over = if m.pits then function(to: Vector3)
							D.overEdge(inst, m, to)
						end else nil })
					end
				end
				for _, w in room.task or {} do
					if typeof(w) == "table" and rawget(w, "hum") and typeof(w.model) == "Instance" then
						table.insert(out, { model = w.model })
					end
				end
			end
			for _, r in inst.allies or {} do
				if r.model then
					table.insert(out, { model = r.model })
				end
			end
			return out
		end,
		fx = fxTo,
		say = function(player: Player, line: string)
			L.event:FireClient(player, { fx = "story", who = "", line = line, tone = "danger" })
		end,
		tell = tell,
		stream = function(player: Player, at: Vector3)
			task.spawn(function()
				pcall(function()
					(player :: any):RequestStreamAroundAsync(at, 3)
				end)
			end)
		end,
	})

	-- ── BOSS MOMENTS (server/HunterLive/BossGames): an end boss's phase change, played together ──
	-- The moment starts a breath after the phase's banner; while it runs the boss's marked-ground
	-- patterns wait (WEAPONS LOCKED holds it still; a RUNE CIRCLE shields it). Its end applies
	-- what winning or losing does, and the fight goes on either way.
	local function tellGame(inst: any, now: number)
		local g = inst.game
		if not g then
			return
		end
		local v = BossGames.view(g, now)
		inst.gameKey = table.concat({ tostring(v.progress), tostring(v.need), tostring(v.round), tostring(v.watching), tostring(v.wrong) }, "|")
		inst.gameToldAt = now
		fxTo(inst, "bossGame", { game = v })
	end
	-- (every way a boss mends counts toward one limit for the whole fight: MonsterAI.MEND)
	D.mendBoss = function(m: any, share: number)
		(require(script.Parent.MonsterAI) :: any).mend(m, share, true)
	end
	local function startGame(inst: any, room: any, boss: any, phase: number, now: number, quick: boolean?)
		local m = boss.m
		local root = m.model.PrimaryPart
		if not BossGames or not root or hpOf(m) <= 0 or not Dungeon.First.has(inst, "moment") then
			return
		end
		local layout = room.layout
		local size = layout.size or Vector2.new(60, 60)
		local ok, g = pcall(BossGames.start, {
			def = boss.def or { name = boss.name, monster = boss.kind },
			id = boss.id or boss.kind,
			phase = phase,
			quick = quick,
			root = root,
			center = layout.center,
			floorY = layout.floorY,
			span = math.min(size.X, size.Y) / 2,
			players = standing(inst),
			now = now,
			parent = inst.layout.model or folder,
			seed = (tonumber(inst.id) or 1) * 31 + phase,
			mend = function(share: number)
				if hpOf(m) > 0 then
					D.mendBoss(m, share)
				end
			end,
		})
		if not ok or not g then
			return
		end
		inst.game = g
		if g.kind == "struggle" then
			-- blades locked: it holds still and strikes nothing till the moment is over
			m.busyUntil = math.max(m.busyUntil or 0, g.endAt)
			m.cool = math.max(m.cool or 0, g.endAt + 0.4)
			m.interruptAt = now
			g.speedWas = m.hum.WalkSpeed
			m.hum.WalkSpeed = 0
		elseif g.kind == "runes" then
			m.gameShield = true
			pcall(function()
				m.model:SetAttribute("Shield", 1)
			end)
		end
		boss.newsAt = now
		if not quick then
			boss.nextPattern = math.max(boss.nextPattern or 0, g.endAt + 1.5)
		end
		tellGame(inst, now)
	end
	local function endGame(inst: any, boss: any, res: any, now: number)
		local g = inst.game
		inst.game = nil
		if not g then
			return
		end
		local m = boss and boss.m
		local e = BossGames.effects(g, res)
		if g.speedWas and m and hpOf(m) > 0 then
			-- (its own pace, not what it had as the blades met: turned a moment before, that was none, and it stood there for good)
			m.hum.WalkSpeed = if g.speedWas > 0 then g.speedWas else m.baseSpeed or m.def.speed
			if m.holds then
				(require(script.Parent.MonsterAI) :: any).pace(m, now)
			end
		end
		if m and hpOf(m) > 0 then
			local hum = m.hum
			if e.stagger then
				m.busyUntil = math.max(m.busyUntil or 0, now + e.stagger)
				m.cool = math.max(m.cool or 0, now + e.stagger)
				m.interruptAt = now
				local was = hum.WalkSpeed
				hum.WalkSpeed = 0
				task.delay(e.stagger, function()
					if hpOf(m) > 0 and hum.WalkSpeed == 0 then
						hum.WalkSpeed = if was > 0 then was else m.def.speed
					end
				end)
				boss.nextPattern = math.max(boss.nextPattern or 0, now + e.stagger + 1)
				local root = m.model.PrimaryPart
				if root then
					fxTo(inst, "stagger", { at = v3t(root.Position) })
				end
			end
			if e.expose then
				m.exposeMult, m.exposedUntil = e.expose, now + (e.exposeFor or 6)
			end
			if e.shieldOff then
				m.gameShield = nil
				pcall(function()
					m.model:SetAttribute("Shield", nil)
				end)
			end
			if e.burst then
				hum.Health = math.max(1, hum.Health - hum.MaxHealth * e.burst)
			end
			if e.heal then
				D.mendBoss(m, e.heal)
			end
			if e.buff then
				m.def.dmg *= e.buff
			end
			if e.hurt then
				for _, player in g.players do
					local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
					if h and h.Health > 0 and byPlayer[player] == inst then
						pcall(L.strikePlayer, m, player, h.MaxHealth * e.hurt)
					end
				end
			end
		end
		BossGames.stop(g)
		boss.newsAt = now
		inst.gameLast = { kind = g.kind, won = e.won == true, quick = g.quick, timedOut = res and res.timedOut or nil, at = now }
		-- (a quick one missed goes without a word)
		fxTo(inst, "bossGame", { game = false, result = if g.quick and not e.won then nil else { kind = g.kind, won = e.won == true, line = e.line } })
		tell(inst)
	end
	local function stepGame(inst: any, boss: any, now: number)
		local g = inst.game
		if not g then
			if inst.gameAt and now >= inst.gameAt then
				local phase = inst.gamePhase
				inst.gameAt, inst.gamePhase = nil, nil
				local room = inst.rooms[boss.room]
				if room then
					startGame(inst, room, boss, phase, now)
				end
			end
			return
		end
		if hpOf(boss.m) <= 0 then
			-- (brought down mid-moment: it's over, nothing more to it)
			inst.game = nil
			BossGames.stop(g)
			fxTo(inst, "bossGame", { game = false })
			return
		end
		local where = {}
		for _, player in g.players do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and byPlayer[player] == inst and inst.players[player] == "in" then
				where[player] = root.Position
			end
		end
		local res = BossGames.step(g, now, where)
		if res then
			endGame(inst, boss, res, now)
			return
		end
		local v = BossGames.view(g, now)
		local key = table.concat({ tostring(v.progress), tostring(v.need), tostring(v.round), tostring(v.watching), tostring(v.wrong) }, "|")
		-- (a new round, the order shown, a wrong rune: told at once; the meter filling: at most
		-- every BossGames.TELL_EVERY, not once per tap of every Hunter; nothing new: once a second)
		local since = now - (inst.gameToldAt or 0)
		if key ~= inst.gameKey and (BossGames.urgent(inst.gameKey, key) or since >= BossGames.TELL_EVERY) or since >= 1 then
			tellGame(inst, now)
		end
	end
	-- a tap from a Hunter (their attack, or the HUD's PUSH): true when a moment took it
	function D.gameTap(player: Player, now: number?): boolean
		local inst = byPlayer[player]
		local g = inst and inst.game
		if not g or inst.players[player] ~= "in" then
			return false
		end
		return BossGames.tap(g, player, now or os.clock())
	end
	-- a blow landed (where the Hunter stands): true when it struck a weak point or a crystal
	function D.gameHit(player: Player, pos: Vector3, heavy: boolean?, now: number?): boolean
		local inst = byPlayer[player]
		local g = inst and inst.game
		if not g or inst.players[player] ~= "in" then
			return false
		end
		local t = now or os.clock()
		local hit = BossGames.hit(g, player, pos, heavy, t)
		if hit then
			if g.flash and g.flash.t == t then
				fxTo(inst, "gameHit", { at = v3t(g.flash.at), kind = g.kind })
			end
			tellGame(inst, t)
		end
		return hit
	end

	-- an awake room, each step: its traps and its event, what falls in it (and what it leaves), its
	-- waves, its boss, a run through it. True when it's done (nothing left, nothing still to come).
	-- (a room of the chain, or the other side of a fork a split party took: GOING IN TOGETHER)
	-- THE UNSTUCK SAFETY (TUNING.UNSTUCK_AFTER): see stepActive. A monster in a wall, under the
	-- floor, behind a pillar or still wearing an intro's shield can't hold a Hunter in a room.
	local function unstick(inst: any, room: any, now: number, left: number)
		if left <= 0 or room.holdUntil or inst.game or (room.task and D.goals and D.goals.quiet(room)) then
			room.hpSeen, room.progressAt = nil, now
			return
		end
		local total = 0
		for _, m in room.monsters do
			local hp = hpOf(m)
			if hp > 0 then
				total += hp
			end
		end
		-- (a Hunter has to be in the room for it to count)
		local c, size = room.layout.center, room.layout.size
		local here: { Vector3 } = {}
		for _, p in standingAt(inst) do
			if math.abs(p.X - c.X) <= size.X / 2 + 12 and math.abs(p.Z - c.Z) <= size.Y / 2 + 12 then
				table.insert(here, p)
			end
		end
		if room.hpSeen == nil or total < room.hpSeen - 0.5 or left < (room.leftSeenAt or left) or #here == 0 then
			if room.hpSeen ~= nil and (total < room.hpSeen - 0.5 or left < (room.leftSeenAt or left)) then
				room.unstuck = 0
			end
			room.hpSeen, room.leftSeenAt, room.progressAt = total, left, now
			return
		end
		room.hpSeen, room.leftSeenAt = total, left
		if now - (room.progressAt or now) < Dungeon.TUNING.UNSTUCK_AFTER then
			return
		end
		room.progressAt = now
		room.unstuck = (room.unstuck or 0) + 1
		local floorY = room.layout.floorY or c.Y
		-- (never in a class trial: standing still would win its halls)
		if room.unstuck >= Dungeon.TUNING.UNSTUCK_CLEAR and not inst.storyDef then
			-- the pack is cleared: the way on opens (a boss stays, out in the open)
			local cleared = 0
			for _, m in room.monsters do
				if hpOf(m) > 0 and not m.boss and not m.mid then
					m.summoned = true
					m.hum.Health = 0
					cleared += 1
				end
			end
			if cleared > 0 then
				fxTo(inst, "story", { who = "", line = "The last of them fall back into the dark. The way on is open.", tone = "info" })
			end
			room.unstuck = 0
		end
		-- every one still standing is put on open floor beside a Hunter, awake and hittable
		local k = 0
		for _, m in room.monsters do
			if hpOf(m) > 0 then
				k += 1
				local by = here[(k - 1) % #here + 1]
				local best, bd = nil, math.huge
				for _, sp in room.layout.spawns or {} do
					local d = (Vector3.new(sp.X, by.Y, sp.Z) - by).Magnitude
					local taken = room.unstuckAt and room.unstuckAt[sp] == room.progressAt
					if d >= 10 and d < bd and not taken then
						best, bd = sp, d
					end
				end
				if best and bd <= 60 then
					room.unstuckAt = room.unstuckAt or {}
					room.unstuckAt[best] = room.progressAt
				else
					local a = k * 2.4
					best = Vector3.new(math.clamp(by.X + math.cos(a) * 14, c.X - size.X / 2 + 6, c.X + size.X / 2 - 6), floorY, math.clamp(by.Z + math.sin(a) * 14, c.Z - size.Y / 2 + 6, c.Z + size.Y / 2 - 6))
				end
				m.inertUntil = nil
				m.busyUntil = now
				m.home = Vector3.new(best.X, floorY, best.Z)
				pcall(function()
					local ff = m.model:FindFirstChild("Intro")
					if ff then
						ff:Destroy()
					end
					m.model:PivotTo(CFrame.new(best.X, floorY + 4, best.Z))
				end)
			end
		end
		if room.unstuck > 0 then
			fxTo(inst, "story", { who = "", line = "Something drives them out into the open.", tone = "info" })
		end
		inst.unstuckCount = (inst.unstuckCount or 0) + 1
	end
	D.unstick = unstick

	local function stepActive(inst: any, room: any, now: number, dt: number): boolean
		local left = 0
		if room.holdUntil and now >= room.holdUntil then
			release(room)
		end
		if not room.holdUntil then
			stepTraps(inst, room, now)
			stepEvent(inst, room, now)
			if room.task and D.goals then
				D.goals.step(inst, room, now, dt)
			end
			if room.turn and D.turns then
				D.turns.step(inst, room, now, dt)
			end
			if D.early and inst.raid then
				D.early.step(inst, room, now)
			end
			if room.last and D.last then
				D.last.step(inst, room, now)
			end
			stepAffixes(inst, room, now, dt)
		end
		local waveLeft = 0
		for _, m in table.clone(room.monsters) do
			-- (its body is gone, into the void or by a mishap, and it still has Health: it would keep the hall, or the
			-- whole Gate if it's the boss, shut for ever)
			if hpOf(m) > 0 and not (m.model and m.model.Parent and m.model.PrimaryPart) then
				m.noBody = m.noBody or now
				if now - m.noBody > 3 then
					pcall(function()
						m.hum.Health = 0
					end)
					m.gone = hpOf(m) > 0 or nil
				end
			else
				m.noBody = nil
			end
			if not m.fallen and hpOf(m) <= 0 then
				-- it comes apart where it fell; sometimes it leaves a crystal
				m.fallen = true
				local root = m.model and m.model.PrimaryPart
				if root and m.elite and table.find(m.affixes or { m.elite }, "volatile") then
					-- (a volatile elite bursts: the ring shows how far)
					telegraph(inst, "circle", root.Position, { radius = 10, source = "elite" }, 1.1, m.def.dmg * 2, nil)
				end
				if root then
					local p = root.Position
					L.fx("kill", { at = { p.X, p.Y, p.Z }, rank = m.rank, kind = m.kind })
                    local chance = if m.boss then 1 elseif m.mid then .55 elseif m.elite then .28 else .075
                    -- (the one with the crown, put down while most of its pack still stood: it leaves its crystal for
                    -- certain, a good one. server/HunterLive/PackMind)
                    local led = m.lead and Npcs.MonsterAI.ask(m.formation, "fellFirst", m) == true
                    if not inst.tower and L.dropCrystal and not m.summoned and (led or math.random()<chance) then
                        L.dropCrystal(p,m.rank,room.layout.floorY,inst.id,if m.boss then "boss" elseif m.mid then "mid" elseif m.elite or led then "elite" else nil)
                    end
                    for player in if led then inst.lifeRefs or {} else {} do
                        D.once(inst, player, "leader", D.PACK.leader)
                    end
				end
				local stays = 0.8
				if inst.boss and inst.boss.m == m and not inst.boss.mid and not room.isSide and root then
					local okL, secs = pcall(lastBlow, inst, room, inst.boss)
					if okL then
						stays = math.max(stays, secs + 0.4)
					else
						warn("[Dungeon] the last blow: " .. tostring(secs))
					end
				end
				task.delay(stays, function()
					pcall(Npcs.removeMonster, m)
				end)
			end
			if hpOf(m) > 0 then
				left += 1
				if m.wave == room.wave then
					waveLeft += 1
				end
				-- (a monster stays in its room: it doesn't follow you out through a door)
				local root = m.model and m.model.PrimaryPart
				if root and m.leash then
					local off = root.Position - m.leash.center
					if math.abs(off.X) > m.leash.size.X / 2 + 6 or math.abs(off.Z) > m.leash.size.Y / 2 + 6 or off.Y < -14 then
						pcall(function()
							m.model:PivotTo(CFrame.new(m.home + Vector3.new(0, 4, 0)))
						end)
					end
				end
			end
		end
		pcall(unstick, inst, room, now, left)
		-- WAVES: half of this one down, and the next pours in
		local waves = room.waves or {}
		if room.layout.grove and not room.huntDone and (room.wave or 1)>=#waves and left==0 then
            room.huntDone=true
            D.double.quiet(inst,room)
            tell(inst)
        end
        if (not inst.tower or Tower.waveDue(room, now)) and (not room.layout.grove or left==0) and not room.holdUntil and not room.dropping and (room.wave or 1) < #waves and waveLeft <= math.floor((room.waveSize or 0) / 2) then
			startWave(inst, room, (room.wave or 1) + 1, waves[(room.wave or 1) + 1])
			left = 0
			for _, m in room.monsters do
				if hpOf(m) > 0 then
					left += 1
				end
			end
			tell(inst)
		end
		local boss = if room.isSide then nil else inst.boss
		if boss and boss.ga then
			D.gotAway.fight(inst, room, boss, now) -- (this life's own monster: server/HunterLive/GotAway)
		elseif boss and boss.room == room.index then
			local m = boss.m
			local bossHp = hpOf(m)
			D.rules.step(inst, room, now, dt)
			if bossHp > 0 and not room.holdUntil then
				-- its phases: harder as it is hurt (where they come: the boss's own, or evenly
				-- spread when its rank gives it more than it names)
				local ratio = bossHp / math.max(1, boss.maxHp or 1)
				local want = 1
				local named = (boss.def and boss.def.phases) or {}
				local gentle = m.ease ~= nil and inst.raid and not boss.mid
				m.phaseAt = nil
				for i = 1, boss.phases - 1 do
					local cut = if #named >= boss.phases - 1 and named[i] and named[i].at then named[i].at else (1 - i / boss.phases)
					if ratio <= cut then
						want = i + 1
					elseif gentle and not m.phaseAt then
						m.phaseAt = cut * (boss.maxHp or 1)
					end
				end
				-- (IT TIRES: Scaling.TIRE, from its first hurt)
				if inst.raid and not boss.mid and not boss.own and not boss.raidBoss then
					local tire = if m.ease then m.ease.tire elseif D.cunningOf(inst) then Scaling.TIRE.extreme else nil
					if tire and (boss.hurtAt or ratio < 1) then
						boss.hurtAt = boss.hurtAt or now
						local k = Scaling.tired(tire, now - boss.hurtAt)
						m.tired = if k > 1 then k else nil
						-- (said in tenths: its bar is told again no more often than that)
						local said = math.floor((k - 1) * 10) * 10
						if said ~= (boss.tired or 0) then
							boss.tired = said
							tell(inst)
						end
					end
				end
				-- (a RAID BOSS: how much a blow bites depends on how many are fighting it)
				if boss.raidBoss then
					local n = #standing(inst) + 0.5 * alliesUp(inst)
					m.raidTake = RAID_BOSS.take[math.clamp(math.floor(n), 1, #RAID_BOSS.take)]
				end
				-- (a fair warning before the clock runs out)
				if not boss.mid and not boss.enraged and not boss.warned and Dungeon.First.has(inst, "rage") and (inst.raid or D.rules.big(inst)) and boss.startedAt and now - boss.startedAt >= ENRAGE_AFTER[inst.rank] - 15 then
					boss.warned = true
					fxTo(inst, "story", { who = "", line = boss.name .. " is getting angry. Bring it down in the next 15 seconds!", tone = "danger" })
				end
				-- [BossMind] an ultimate cast at it: it answers (now and then; never while it's
				-- staggered or open: that's the Hunters' moment)
				if boss.mind and not boss.own and BossMind and not inst.game and (m.busyUntil or 0) <= now and (m.exposedUntil or 0) <= os.clock() then
					local re = BossMind.react(boss.mind, now)
					if re then
						pcall(D.bossReact, inst, boss, re, now)
					end
				end
				-- ENRAGE: too long a fight, or nearly down
				if not boss.mid and not boss.enraged and Dungeon.First.has(inst, "rage") and (inst.raid or D.rules.big(inst)) and ((boss.startedAt and now - boss.startedAt >= ENRAGE_AFTER[inst.rank]) or ratio <= ENRAGE.at) then
					boss.enraged = true
					boss.title = "ENRAGED · " .. tostring(boss.title or "")
					m.def.dmg *= if m.ease then m.ease.rage else ENRAGE.dmg
					m.hum.WalkSpeed *= ENRAGE.speed
					m.baseSpeed = m.baseSpeed and m.baseSpeed * ENRAGE.speed -- (and it stays that fast after a slow)
					m.model:SetAttribute("Enraged", true)
					fxTo(inst, "bossPhase", { phase = boss.phase, name = boss.name, line = "Its blows come faster and hit harder.", enraged = true })
					boss.nextPattern = math.min(boss.nextPattern, now + 0.8)
				end
				-- (in the middle of a leap, or under the floor: it comes down first, two seconds at the most. Its scene
				-- was filmed round a boss in the air, and it dropped out of the picture)
				if want > boss.phase and (m.model:GetAttribute("Airborne") or m.model:GetAttribute("Burrowed")) then
					boss.landBy = boss.landBy or now + 2
					want = if now < boss.landBy then boss.phase else want
				end
				if want > boss.phase then
					boss.landBy = nil
					boss.phase = want
					boss.killAt = 0
					-- (its blows grow with its phases: by Scaling.BOSS.phases in all, however many it has)
					m.def.dmg *= Scaling.BOSS.phases ^ (1 / math.max(1, (boss.phases or 2) - 1))
					m.enraged = true
					m.hum.WalkSpeed *= 1.12
					m.baseSpeed = m.baseSpeed and m.baseSpeed * 1.12
					-- (a walked raid's end boss: ADDS pour in, and its next blow is its SIGNATURE)
					if inst.raid and not boss.mid and not boss.own then
						local okT, why = pcall(D.arenaTurn, inst, room, boss)
						if not okT then
							warn("[Dungeon] the arena didn't turn: " .. tostring(why))
						end
						pcall(D.callAdds, inst, room, boss, math.floor(((PHASE_ADDS[inst.rank] or 2) + math.max(0, want - 2)) * (if m.ease then m.ease.adds else 1) + 0.5))
						boss.signature = if inst.rank >= 6 then (if want >= boss.phases then "meteor" else "lattice") elseif inst.rank >= 5 then "lattice" elseif inst.rank >= 4 then "nova" elseif inst.rank >= 3 then "spin" else "ring"
					elseif D.rules.big(inst) then
						boss.signature = if inst.rank >= 6 and want >= boss.phases then "meteor" elseif want >= 3 then "lattice" else "nova"
					end
					local line = (inst.storyDef and D.classTrial.phaseLine(inst, want)) or (named[want - 1] and named[want - 1].line)
					if not line and inst.raid and not boss.mid and want >= 3 then
						line = if want >= boss.phases then boss.name .. " stops holding anything back." else boss.name .. " changes. The air in the room goes heavy."
					end
					-- (an end boss changes on camera, the fight held; a mid-boss says it and goes on)
					local held = 0
					if boss.mid then
						fxTo(inst, "bossPhase", { phase = want, name = boss.name, line = line, mid = true })
					else
						held = phaseScene(inst, room, boss, line)
						-- (out of reach for just that long, and it shows; then open: Scaling.PHASE)
						if gentle then
							held += Scaling.PHASE.after
							local untilT = now + held
							m.inertUntil, m.busyUntil = math.max(m.inertUntil or 0, untilT), math.max(m.busyUntil or 0, untilT)
							m.cool = math.max(m.cool or 0, untilT)
						end
						if held > 0 then
							fxTo(inst, "bossGuard", { time = held })
						end
						-- (a life's first boss, on any difficulty: longer, and what to do with it is said. DungeonLesson.STUMBLE)
						local first = inst.maiden and D.turns
						if gentle or first then
							local open = if first then Dungeon.Turns.Lesson.STUMBLE.secs else Scaling.PHASE.open
							task.delay(held, D.openBoss, inst, boss, open, not first, first and Dungeon.Turns.Lesson.STUMBLE.slot or nil)
							if first then
								task.delay(held, D.turns.lesson.stumble, inst, boss, open)
							end
							held += open
						end
					end
					local st = storyOf(inst)
					if st and st.beats and st.beats.phase and not boss.mid then
						sayLines(inst, st.beats.phase[want])
					end
					boss.nextPattern = now + 1.5 + held
					-- [BossGames] an end boss's new phase: a moment for everyone in the room, a
					-- breath after the banner (after the one still running, if there is one)
					if BossGames and not boss.mid and not boss.own and Dungeon.First.has(inst, "moment") then
						inst.gamePhase = want
						inst.gameAt = math.max(now + (if held > 0 then held + 0.8 else 1.5), if inst.game then inst.game.endAt + 2 else 0)
						boss.nextPattern = math.max(boss.nextPattern, inst.gameAt + 0.5)
					end
				end
				-- (nothing new for a while, between two phases: a WEAK POINT shows, five seconds)
				boss.newsAt = if boss.newsAt and boss.newsPhase == boss.phase then boss.newsAt else now
				boss.newsPhase = boss.phase
				if BossGames and inst.raid and not inst.maiden and not boss.mid and not D.rules.last(inst) and not inst.game and not inst.gameAt and now - boss.newsAt >= (inst.newsEvery or Dungeon.TUNING.NEWS_EVERY)
					and (m.busyUntil or 0) <= now and not m.gameShield and now >= (boss.open or 0) then
					startGame(inst, room, boss, boss.phase, now, true)
				end
				if BossGames and not boss.mid and (inst.game or inst.gameAt) then
					stepGame(inst, boss, now)
				end
				if boss.floorAwake then
					pcall(D.arenaStep, inst, room, boss, os.clock())
				end
				if boss.own then
					D.classTrial.measure.step(inst, room, boss, now)
				elseif now >= boss.nextPattern and not inst.game and now>=(boss.open or 0)-1.2 then
					bossPattern(inst, now)
				end
				local _,status=require(script.Parent.GuardBreak).read(boss,now)
                if now - (inst.toldAt or 0) > 0.25 and (inst.bossHp ~= math.floor(bossHp) or status~=boss.lastStatus) then
                    boss.lastStatus=status
					inst.bossHp = math.floor(bossHp)
					inst.toldAt = now
					tell(inst)
				end
			elseif bossHp <= 0 then
				if BossGames and (inst.game or inst.gameAt) then
					-- (brought down with a moment running or about to: it's over)
					inst.gameAt, inst.gamePhase = nil, nil
					stepGame(inst, boss, now)
				end
				-- (its pack fights on: the screen kept its last 1% and "Bring it down" till the room was clear)
				if inst.bossHp ~= 0 or left ~= room.leftSeen then
					inst.bossHp, room.leftSeen = 0, left
					tell(inst)
				end
			end
		elseif left ~= room.leftSeen then
			room.leftSeen = left
			tell(inst)
		end
		-- a collapsing room is done when everyone is through it, or when it comes down (a
		-- gauntlet's run the same: through the way on, or out of time)
		local runEnd = if room.event == "collapse" then room.collapseAt elseif room.event == "gauntlet" then room.runAt else nil
		if runEnd and inst.raid and not room.runDone then
			local here = G.posIn(inst, room)
			local over = 0
			for _, p in here do
				over += if beyondExit(room.layout, p) then 1 else 0
			end
			-- (a friend who stands still at the entrance holds nobody up: six seconds, and it goes on)
			room.firstOver = if over > 0 then room.firstOver or now else nil
			local through = over > 0 and (over == #here or now - room.firstOver >= 6)
			if through or now >= runEnd + (if room.event == "gauntlet" then 1.5 else 0) then
				room.runDone = true
				for _, m in room.monsters do
					if hpOf(m) > 0 then
						-- (buried: nothing to collect)
						m.summoned = true
						m.hum.Health = 0
					end
				end
				left = 0
				room.waves = {}
				if room.event == "collapse" and now >= runEnd then
					fxTo(inst, "collapse", { room = room.index, at = v3t(room.layout.center) })
				end
			end
		end
		if inst.storyDef then
			return D.classTrial.step(inst, room, now, dt, left)
		end
		local waiting = (room.task ~= nil and D.goals ~= nil and D.goals.holds(room)) or room.dropping or (room.endUntil ~= nil and now < room.endUntil) or (room.restUntil ~= nil and now < room.restUntil) or (room.event == "quiet" and not room.pushed) or (room.event == "rules" and not room.solved) or (room.wave or 1) < #(room.waves or {}) or (room.event == "gauntlet" and inst.raid and room.runAt ~= nil and not room.runDone)
		waiting = waiting or (room.event == "ride" and D.ride ~= nil and D.ride.holds(room))
		return left == 0 and not waiting
	end

	-- a Hunter freed: they thank you and walk out (a room's cage, or the cage on the other side of a
	-- fork a split party took)
	local function freeCaptive(inst: any, room: any)
		if room.captive then
			local cap = room.captive
			room.captive = nil
			local r, who = cap.r, cap.who
			if room.layout.cage then
				pcall(function()
					room.layout.cage:Destroy()
				end)
			end
			if r and r.model and r.model.Parent and r.hum.Health > 0 then
				-- (nobody comes along that you didn't ask: they hand over their potion, and walk out)
				r.model:SetAttribute("Captive", nil)
				inst.rescued = (inst.rescued or 0) + 1
				inst.freed = inst.freed or {}
				table.insert(inst.freed, { name = who.name, class = who.class })
				for _, p in standing(inst) do
					local w = L.walking[p]
					if w and (w.potions or 0) < potionsOf(inst) + packOfPotions(p) and not (L.powers and L.powers.dry(p)) then
						w.potions = (w.potions or 0) + 1
						pcall(function()
							p.Character:SetAttribute("Potions", w.potions)
						end)
					end
				end
				fxTo(inst, "rescued", { name = who.name, at = v3t(r.model.PrimaryPart and r.model.PrimaryPart.Position or r.model:GetPivot().Position) })
				fxTo(inst, "story", { who = who.name, line = who.says or "Thank you. Take my potion, you need it more. I know the way out.", tone = "party" })
				pcall(function()
					r.hum.WalkSpeed = 15
					r.hum:MoveTo(inst.layout.entry.Position)
				end)
				task.delay(5, function()
					Npcs.removeResponder(r)
				end)
			end
		end
	end

	-- ── GOING IN TOGETHER ────────────────────────────────────────────────────────
	-- Hunters who walk a Gate together each keep their own way through it (docs/BITLEVELING.md,
	-- "Going in together"; tests/group_dungeon_check):
	--   * their own loadout, target and moves: nothing here touches them; a healer's heals and a
	--     Tanker's Provoke reach whoever is near (server/HunterLive/init's playersIn, Npcs.provoked);
	--   * A FORK stays open FORK_OPEN seconds once someone walks into one side: whoever walks into
	--     the other side meanwhile takes it, and fights what's in it with whoever went that way
	--     (the party splits; both ways meet in the hall past them). Nobody does: it's sealed, as
	--     ever. The fork's room is done once both sides are (or once nobody is left on the other);
	--   * PERSONAL LOOT: each Hunter opens each chest for themselves, and a crystal or a weapon
	--     cache that falls is there for everyone in the party to take (D.claimDrop): nobody's
	--     find is taken from anyone else;
	--   * LEAVING ALONE: anyone may pull out, with what they got; the others fight on. The run ends
	--     when the boss falls, or when nobody is left standing in it;
	--   * HELP UP: where a Hunter fell, a teammate holds a prompt (REVIVE_HOLD seconds) to get them
	--     back on their feet with REVIVE_HP of their Health. Nobody is put out for falling: they wait
	--     for a hand, or leave with what they got;
	--   * BEING CARRIED (Engine/Carry): a Hunter under the Gate's rank, in a party that holds it (a
	--     player, or the raid's own party), is carried for the rest of the run: monsters look past
	--     them, no blow takes more than Carry.CAP of their Health, their own blows are worth
	--     Carry.DMG, their loot is their own rank's (times Carry.LOOT), their XP a share
	--     (server/HunterLive/Progress), and whoever carried them through a cleared Gate gets a bonus;
	--   * THE RESULTS: each Hunter's own record (kills, damage, loot, XP, the carry bonus), in the
	--     view at the end (results) and to anyone who pulls out early (fx "groupResults").
	local FORK_OPEN = 15
	local REVIVE_HOLD = 3
	local REVIVE_HP = 0.35
	Dungeon.FORK_OPEN, Dungeon.REVIVE_HOLD, Dungeon.REVIVE_HP, Dungeon.BLEED_OUT = FORK_OPEN, REVIVE_HOLD, REVIVE_HP, BLEED_OUT
	Npcs.CARRIED_AGGRO = Carry.AGGRO

	local function nameOf(player: any): string
		local ok, n = pcall(function()
			return player.DisplayName
		end)
		if ok and type(n) == "string" and n ~= "" then
			return n
		end
		local ok2, n2 = pcall(function()
			return player.Name
		end)
		return if ok2 and type(n2) == "string" then n2 else "A Hunter"
	end
	G.nameOf = nameOf
	local function rootPos(player: any): Vector3?
		local ch = player and player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		return root and root.Position
	end
	-- (a line to everyone in there but one)
	local function sayToOthers(inst: any, player: any, line: string, tone: string?)
		for p in inst.players do
			if p ~= player and p.Parent and byPlayer[p] == inst then
				L.event:FireClient(p, { fx = "story", who = "", line = line, tone = tone or "party" })
			end
		end
	end

	-- two or more Hunters have come into it
	function G.isGroup(inst: any): boolean
		return (inst.everN or 0) >= 2
	end
	-- who the raid's own party follows: the host, or whoever is still on their feet
	function G.lead(inst: any): any
		local h = inst.host
		if h and inst.players[h] == "in" then
			local ch = h.Character
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				return h
			end
		end
		return standing(inst)[1] or h
	end

	-- THE RECORD: each Hunter's own run
	function G.rec(inst: any, player: any): any
		inst.recs = inst.recs or {}
		local r = inst.recs[player]
		if not r then
			r = { userId = player.UserId, name = nameOf(player), rank = 0, kills = 0, dealt = 0, taken = 0, money = 0, weapons = 0, potions = 0, crystals = 0, chests = 0, xp = 0, downs = 0, revives = 0 }
			inst.recs[player] = r
			inst.recOrder = inst.recOrder or {}
			table.insert(inst.recOrder, player)
		end
		return r
	end
	function G.note(inst: any, player: any, add: any)
		if not inst or not player then
			return
		end
		local r = G.rec(inst, player)
		for k, v in add do
			if type(v) == "number" then
				r[k] = (r[k] or 0) + v
			end
		end
	end
	-- the best thing they found in there. Asked for every Hunter by every Hunter: looked up once a second
	function G.bestOf(inst: any, p: any): any
		inst.bests = inst.bests or {}
		local b = inst.bests[p]
		if L.haul and byPlayer[p] == inst and (not b or os.clock() - b.at > 1) then
			local ok, haul = pcall(L.haul.now, inst, p)
			local top = ok and haul and haul.list and haul.list[1]
			b = { at = os.clock(), v = if top and top.kind == "item" then { name = top.name, rank = top.rank } else b and b.v }
			inst.bests[p] = b
		end
		return b and b.v
	end
	-- SAY THANKS on the results: once a Gate, to everybody who was in it
	function D.thank(player: Player)
		local inst = byPlayer[player]
		inst = if inst and inst.done and G.isGroup(inst) then inst else nil
		if not inst or (inst.thanks and inst.thanks[player]) then
			return
		end
		inst.thanks = inst.thanks or {}
		inst.thanks[player] = true
		for _, p in inst.recOrder or {} do
			if p ~= player and p.Parent and inst.ended and inst.ended[p] then
				-- (the results say it by the name; without them, one line)
				L.event:FireClient(p, { fx = "story", ends = true, who = "", line = nameOf(player) .. " says thanks.", tone = "party" })
			end
		end
		tell(inst)
	end
	function G.results(inst: any, viewer: any): { any }
		local list = {}
		for _, p in inst.recOrder or {} do
			local r = inst.recs[p]
			local c = inst.carried and inst.carried[p]
			table.insert(list, {
				name = r.name, userId = r.userId, rank = r.rank,
				kills = r.kills, dealt = math.floor(r.dealt), taken = math.floor(r.taken),
				money = r.money, chests = r.chests, crystals = r.crystals, weapons = r.weapons, potions = r.potions,
				xp = r.xp, downs = r.downs, revives = r.revives,
				state = inst.players[p] or (inst.ended and inst.ended[p]) or (if D.seats and D.seats.away(inst, p) then "away" elseif r.fell then "fell" else "gone"),
				best = G.bestOf(inst, p), -- (their best find, by its name)
				thanks = (inst.thanks and inst.thanks[p] and p ~= viewer) or nil,
				-- (carried: the share of the pay they keep, in %)
				carried = if c then math.floor(c.share * 100 + 0.5) else nil,
				bonus = r.bonus,
				me = (p == viewer) or nil,
			})
		end
		return list
	end

	-- BEING CARRIED: on the body (monsters look past it: Npcs; the HUD's tag)
	function G.dress(inst: any, player: any)
		local c = inst.carried and inst.carried[player]
		local ch = player.Character
		if ch then
			pcall(function()
				ch:SetAttribute("Carried", if c and not inst.done then c.gap else nil)
			end)
		end
	end
	-- who is carried now (once carried, carried for the rest of the run)
	function G.recarry(inst: any)
		local ranks = {}
		local top, topName = 0, nil
		for p, st in inst.players do
			if st ~= "fled" then
				local rk = G.rec(inst, p).rank
				ranks[p] = rk
				if rk > top then
					top, topName = rk, nameOf(p)
				end
			end
		end
		local b = inst.hostLife and inst.hostLife.battle
		for i, a in (b and type(b.allies) == "table" and b.allies) or {} do
			if not a.down then
				local rk = math.clamp(math.floor(tonumber(a.rank) or 0), 0, 6)
				ranks["ally:" .. i] = rk
				if rk > top then
					top, topName = rk, tostring(a.name or "your party")
				end
			end
		end
		local gate = math.clamp(math.floor(tonumber(inst.rank) or 1), 1, 6)
		inst.carried = inst.carried or {}
		for key, share in Carry.party(ranks, gate) or {} do
			if type(key) ~= "string" and not inst.carried[key] then
				local own = ranks[key]
				inst.carried[key] = { own = own, gap = Carry.gap(own, gate), share = share, dmg = Carry.dmg(own, gate), by = topName }
				G.dress(inst, key)
				local line = Carry.words(own, gate, topName)
				L.event:FireClient(key, { fx = "carried", line = line, gap = Carry.gap(own, gate), share = math.floor(share * 100 + 0.5) })
				L.event:FireClient(key, { fx = "story", who = "", line = line, tone = "party" })
				sayToOthers(inst, key, string.format("%s is being carried: stay close, the Gate is over their rank.", nameOf(key)))
			end
		end
	end
	-- someone came in: their record, who is carried now, and the others are told
	function G.onEnter(inst: any, player: any)
		inst.ever = inst.ever or {}
		if not inst.ever[player] then
			inst.ever[player] = true
			inst.everN = (inst.everN or 0) + 1
		end
		local rec = G.rec(inst, player)
		if not rec.from then
			-- (the halls that were behind them already: what is counted for them starts here)
			rec.from = 0
			for _, room in inst.rooms do
				rec.from += if room.state == "cleared" then 1 else 0
			end
		end
		local session = S.sessions[player]
		if session and L.rankOf then
			local ok, rk = pcall(L.rankOf, session)
			if ok and type(rk) == "number" then
				rec.rank = rk
			end
		end
		if G.isGroup(inst) and inst.players[player] == "in" then
			sayToOthers(inst, player, string.format("%s is in with you. You all hit %d%% harder.", rec.name, math.floor((Scaling.together(playersIn(inst) - 1) - 1) * 100 + 0.5)))
		end
		G.recarry(inst)
		G.dress(inst, player)
		G.harden(inst, player, session)
	end
	-- TOGETHER, ON THE HARDEST DIFFICULTY ANY OF THEM PLAYS (the owner's rule): the monsters, the
	-- bosses and the loot are that difficulty's for everyone. It never goes down again in this Gate,
	-- whoever leaves. Each life keeps its own lives, and its own road to Monarch.
	local function hardness(def: any): number
		local list = S.pack and S.pack.difficulties or sim.pack.difficulties
		for i, id in (list and list.order) or {} do
			if list[id] == def then
				return i
			end
		end
		return 0
	end
	function G.harden(inst: any, player: any, session: any)
		local life = session and L.lifeOf(session)
		local def = life and sim:difficultyDef(life)
		if not def or inst.kind == "practice" or player == inst.host then
			return
		end
		if hardness(def) <= hardness(inst.level) then
			if hardness(def) < hardness(inst.level) then
				L.event:FireClient(player, { fx = "story", who = "This Gate", line = string.format("%s for all of you: %gx loot, %d%% more damage per friend.", inst.level.name, inst.level.loot or 1, Scaling.TOGETHER.each * 100), tone = "danger" })
			end
			return
		end
		-- (a boss already up stays the boss it is, and so does the Gate around it, and its loot)
		local up = inst.boss and inst.boss.m
		if up and up.hum and up.hum.Health > 0 then
			L.event:FireClient(player, { fx = "story", who = "This Gate", line = string.format("The boss is already up. This Gate stays on %s: %gx loot.", inst.level.name, inst.level.loot or 1), tone = "info" })
			return
		end
		local was, now = inst.foe or {}, def.foe or {}
		inst.level, inst.foe = def, def.foe
		local ease = D.easeOf(inst)
		-- (what is already standing gets up to it too, keeping the share of Health it has left)
		local hp, dmg = (now.hp or 1) / (was.hp or 1), (now.dmg or 1) / (was.dmg or 1)
		for _, room in inst.rooms do
			for _, m in room.monsters or {} do
				if m.hum and m.hum.Health > 0 and not m.ally then
					m.ease = ease
					m.hum.MaxHealth *= hp
					m.hum.Health *= hp
					m.def = table.clone(m.def)
					m.def.dmg *= dmg
				end
			end
		end
		for p in inst.players do
			if p.Parent and byPlayer[p] == inst then
				L.event:FireClient(p, { fx = "story", who = "This Gate", line = string.format("%s, as %s plays: %gx loot, %d%% more damage per friend.", def.name, nameOf(player), def.loot or 1, Scaling.TOGETHER.each * 100), tone = "danger" })
			end
		end
	end
	-- (what is found in a Gate is found at the Gate's difficulty)
	sim.lootFor = function(life: any): any
		for p, inst in byPlayer do
			if inst.level and lifeOfPlayer(p) == life then
				return inst.level
			end
		end
		return nil
	end
	-- what a chest is worth to this Hunter: the rank it pays at, and a multiplier
	function G.lootOf(inst: any, player: any): (number, number)
		local gate = math.clamp(math.floor(tonumber(inst.rank) or 1), 1, 6)
		local c = inst.carried and inst.carried[player]
		if c then
			return Carry.lootRank(c.own, gate), Carry.LOOT
		end
		return gate, 1
	end
	-- a carried Hunter's share of the raid's pay (Engine/Battle.finish), or nil
	function G.shareOf(inst: any, player: any): number?
		local c = inst.carried and inst.carried[player]
		return c and c.share or nil
	end
	-- how many were carried through it (and stayed to the end), counted for the bonus
	function G.carriedCount(inst: any, outcome: string): number
		if outcome ~= "won" or not inst.carried then
			return 0
		end
		local n = 0
		for p in inst.carried do
			local st = inst.players[p]
			if st ~= nil and st ~= "fled" then
				n += 1
			end
		end
		return math.min(n, Carry.MAX_BONUS)
	end
	D.carriedCount = G.carriedCount
	-- THE CARRY BONUS: whoever holds the Gate's rank and carried Hunters through it gets a token
	-- from the Association (Carry.TOKEN, a carried Hunter), and a line on their Hunter Record
	-- (HunterWorld's counts.carries; Engine/Party.fame counts it). Their Hunter XP for it is
	-- server/HunterLive/Progress's (gateEnd).
	function G.carryBonus(inst: any, outcome: string)
		local n = G.carriedCount(inst, outcome)
		if n <= 0 then
			return
		end
		local gate = math.clamp(math.floor(tonumber(inst.rank) or 1), 1, 6)
		for p, st in inst.players do
			if st ~= "fled" and not inst.carried[p] and G.rec(inst, p).rank >= gate then
				local life = lifeOfPlayer(p)
				if life then
					local money = Carry.TOKEN[gate] * n
					local key = tostring(life.id)
					local report = inst.reports[key] or sim.newReport()
					inst.reports[key] = report
					sim:applyResult(life, { money = money, log = string.format("You carried %d Hunter%s through a %s-rank Gate. The Association pays %s for it.", n, if n == 1 then "" else "s", RANK_LETTER[gate], cash(money)) }, report)
					local ok, wst = pcall(HW.state, life)
					if ok and type(wst) == "table" then
						wst.counts = wst.counts or {}
						wst.counts.carries = (wst.counts.carries or 0) + n
					end
					local rec = G.rec(inst, p)
					rec.bonus = rec.bonus or {}
					rec.bonus.money = money
					rec.bonus.carried = n
				end
			end
		end
	end

	-- HELP UP: where they fell, a prompt for a teammate to hold
	function G.unmark(inst: any, player: any)
		local mk = inst.marks and inst.marks[player]
		if mk then
			inst.marks[player] = nil
			Downed.drop(player)
		end
	end
	function G.onDown(inst: any, player: any)
		G.note(inst, player, { downs = 1 })
		local npcHelp = alliesUp(inst) > 0
		if not (G.isGroup(inst) or npcHelp) or (#standing(inst) == 0 and not npcHelp) then
			return
		end
		local here = rootPos(player)
		local room = inst.rooms[inst.at]
		local at = here or (room and room.layout.center) or inst.layout.entry.Position
		G.unmark(inst, player)
		local floorY = if inst.forest then inst.forest.onGround(at).Y elseif Downed.whereOf(player) then at.Y - 3 elseif room then room.layout.floorY else at.Y - 3
		local p = Downed.offer({
			key = player, player = player, who = player.UserId, name = nameOf(player), dungeon = inst.id, parent = folder, -- (beside the chests: the clients look for it there)
			at = Vector3.new(at.X, floorY + 0.2, at.Z), total = BLEED_OUT, hold = REVIVE_HOLD,
			can = function(helper: any): boolean
				return byPlayer[helper] == inst and inst.players[helper] == "in" and not inst.done
			end,
			done = function(helper: any)
				D.revive(helper, player)
			end,
		})
		inst.marks = inst.marks or {}
		inst.marks[player] = p
		fxTo(inst, "down", { player = player.UserId, name = nameOf(player), at = v3t(at) })
		local safe = safeGate(inst)
		sayToOthers(inst, player, string.format("%s is down. Go and help them up: hold the prompt where they fell. %d seconds, or %s.", nameOf(player), BLEED_OUT, if safe then "they are pulled out" else G.fallCosts(player, "their")), "danger")
		-- (plate: the HUD's own plate says it, with the time and who is on their way: UI/CombatHud paintDown)
		L.event:FireClient(player, { fx = "story", plate = true, who = "", line = string.format("You're down. A teammate has %d seconds to help you up. If nobody does, %s.", BLEED_OUT, if safe then "you are pulled out, alive" else G.fallCosts(player, "your")), tone = "danger" })
		-- (nobody came: the life ends where it fell; a practice Gate only pulls you out)
		inst.downAt = inst.downAt or {}
		local at0 = os.clock()
		inst.downAt[player] = at0
		task.delay(BLEED_OUT, function()
			-- (not while a scene holds the fight: nobody could come to them, and the last one may end it well for them too)
			while inst.intro and not inst.intro.over and os.clock() < inst.intro.untilT and not inst.done do
				task.wait(0.5)
			end
			if inst.done or inst.players[player] ~= "down" or (inst.downAt and inst.downAt[player]) ~= at0 then
				return
			end
			G.bleedOut(inst, player)
		end)
	end
	-- (they won't wait for a hand: what the end of the time brings, now)
	function D.giveUp(player: any)
		local inst = byPlayer[player]
		if inst and not inst.done and inst.players[player] == "down" and inst.downAt and inst.downAt[player] then
			G.bleedOut(inst, player)
		end
	end
	function G.bleedOut(inst: any, player: any)
		G.unmark(inst, player)
		inst.downAt[player] = nil
		local st = storyOf(inst)
		local life, session = lifeOfPlayer(player)
		if (st and st.safe) or not (life and session and life.alive) or not L.fell then
			-- (a practice Gate: carried out, alive)
			G.carriedOut(inst, player)
			return
		end
		local report = sim.newReport()
		local letter = RANK_LETTER[math.clamp(math.floor(tonumber(inst.rank) or 1), 1, 6)] or ""
		local cause = string.format("Fell inside %s %s-rank Gate, and nobody reached them in time", if letter == "E" or letter == "A" or letter == "S" then "an" else "a", letter)
		-- (the record says how it happened in here, and what it costs: Engine/HunterWorld)
		if HW and HW.fellInFight then
			HW.fellInFight(sim, life, report, { rank = inst.rank, where = inst.title or "a Gate", inGate = true, cause = cause, how = "You went down inside the Gate, and nobody reached you in time. One life is one life: a fall in a fight ends it." })
		else
			sim:kill(life, report, cause)
		end
		life.redSeat = nil -- (a Red Gate keeps a seat for who it holds: this one is out of it)
		if life.alive then
			-- (another life to spend: Easy. Carried out, like out of a practice Gate)
			local res = S.lifeResponse(session, report)
			res.toast = "You got back up. This was one of your lives."
			S.pushTo(player, res)
			G.carriedOut(inst, player)
			return
		end
		G.note(inst, player, { fell = 1 })
		inst.players[player] = nil
		-- (they led it: whoever is still up does now)
		local heir = player == inst.host and G.pass and G.pass.pass(inst, player)
		byPlayer[player] = nil
		wasWalking[player] = nil
		if heir then
			G.pass.leads(inst, heir, string.format("%s fell. Nobody reached them in time.", nameOf(player)))
		else
			sayToOthers(inst, player, string.format("%s fell. Nobody reached them in time.", nameOf(player)), "danger")
		end
		tell(inst)
		L.fell(player, session, report, "dungeon")
		if #standing(inst) == 0 and not heir then
			finish(inst, "lost")
		end
	end
	-- pulled out of it alive, with nobody there in time: the others go on, or it's over for all of them
	function G.carriedOut(inst: any, player: any)
		inst.players[player] = "fled"
		if not G.goesOn(inst, player, "%s was pulled out, alive.") then
			finish(inst, "lost")
		end
		putOutside(player, "lost")
		inst.players[player] = "fled"
	end
	-- a teammate gets them back on their feet (where they fell, a share of their Health)
	local standUp: (inst: any, downed: Player, at: Vector3, byName: string?, helper: Player?, share: number?) -> boolean
	function D.revive(helper: Player, downed: Player): boolean
		local inst = byPlayer[downed]
		if not inst or inst.done or helper == downed or byPlayer[helper] ~= inst then
			return false
		end
		if inst.players[downed] ~= "down" or inst.players[helper] ~= "in" then
			return false
		end
		local hch = helper.Character
		local hh = hch and hch:FindFirstChildOfClass("Humanoid")
		if not hh or hh.Health <= 0 or not S.sessions[downed] then
			return false
		end
		local mk = inst.marks and inst.marks[downed]
		if not mk or not mk.Parent or not hch.PrimaryPart or (hch.PrimaryPart.Position-mk.Position).Magnitude>13 then return false end
		local at = (mk and mk.Position) or rootPos(helper) or inst.layout.entry.Position
		return standUp(inst, downed, at, nameOf(helper), helper, nil)
	end
	-- (healers) the Hunters down within reach of a point in a Gate: { { player, at } }
	function D.downedNear(inst0: any, pos: Vector3, radius: number): { any }
		local out = {}
		local inst = if type(inst0) == "table" then inst0 else instances[inst0]
		if not inst or inst.done then
			return out
		end
		for p, state in inst.players do
			if state == "down" then
				local mk = inst.marks and inst.marks[p]
				local at = mk and mk.Position
				if at and (at - pos).Magnitude <= radius then
					table.insert(out, { player = p, at = at })
				end
			end
		end
		return out
	end
	-- (a healer's revive, or the party's own healer) gets a downed Hunter up without anyone
	-- HOW YOU DO IT (pack.ways): what a Hunter does in here is remembered as who they are
	local function deed(player: any, key: string)
		local ways = sim.pack.ways
		local life = ways and lifeOfPlayer(player)
		if life then
			pcall(ways.deed, life, key)
		end
	end
	-- holding the prompt: byName is who did it, share a bigger share of Health for a big heal
	function D.reviveBy(downed: Player, byName: string, share: number?, helper: Player?): boolean
		local inst = byPlayer[downed]
		if not inst or inst.done or inst.players[downed] ~= "down" or not S.sessions[downed] then
			return false
		end
		local mk = inst.marks and inst.marks[downed]
		local at = (mk and mk.Position) or inst.layout.entry.Position
		return standUp(inst, downed, at, byName, helper, share)
	end
	-- ONE OF THE PARTY'S NPC HUNTERS, helped up by a player (server/HunterLive/Allies has them on their feet
	-- already): they say thank you by name, and it counts for who you are and for the two of you, once a Gate for
	-- each of them, however often they fall
	function D.helpedAlly(r: any, helper: Player)
		local inst = byPlayer[helper]
		local life = lifeOfPlayer(helper)
		local name = (r.ally and r.ally.name) or "Your ally"
		if not inst or not life then
			return
		end
		L.event:FireClient(helper, { fx = "revived", by = helper.UserId, name = name })
		sayToOthers(inst, helper, string.format("%s helped %s back up.", nameOf(helper), name), "party")
		r.helpedBy = r.helpedBy or {}
		if not r.helpedBy[helper] then
			r.helpedBy[helper] = true
			G.note(inst, helper, { revives = 1 })
			deed(helper, "helped")
			local bonds = sim.pack.bonds
			if bonds and r.ally and r.ally.rel and (r.relLife or r.hostLife) == life then
				local _, rel = bonds.beside(life, r.ally.rel)
				if rel then
					rel.bond = math.min(100, (tonumber(rel.bond) or 50) + 2)
				end
			end
		end
		tell(inst)
	end
	D.instanceOf = function(id: any): any
		return instances[id]
	end
	standUp = function(inst: any, downed: Player, at: Vector3, byName: string?, helper: Player?, share: number?): boolean
		local session = S.sessions[downed]
		if not session then
			return false
		end
		-- (owner) the life that went down in here is still the one alive
		if inst.lifeRefs and inst.lifeRefs[downed] ~= lifeOfPlayer(downed) or (inst.lifeRefs and inst.lifeRefs[downed] and not inst.lifeRefs[downed].alive) then
			return false
		end
		inst.players[downed] = "reviving"
		-- (they get up from where and how they lie: server/HunterLive/Downed)
		local lies = Downed.whereOf(downed)
		if lies then
			Downed.again(downed)
		end
		local ch = L.spawnCharacter(downed, session, lies or CFrame.new(at + Vector3.new(0, 3, 0)))
		if not ch then
			inst.players[downed] = "down"
			return false
		end
		if byPlayer[downed] ~= inst then
			return false -- (out of it while their body was being made)
		end
		G.unmark(inst, downed)
		inst.players[downed] = "in"
		local w = L.walking[downed]
		if w then
			w.dungeon = inst.id
			-- (a breath to find their feet)
			w.invulnUntil = os.clock() + (if lies then Limp.RISE else 0) + 2
			if lies then
				w.stunUntil = math.max(w.stunUntil or 0, os.clock() + Limp.RISE)
			end
		end
		ch:SetAttribute("Dungeon", inst.id)
		ch:SetAttribute("Potions", (w and w.potions) or 0)
		local h = ch:FindFirstChildOfClass("Humanoid")
		if h then
			h.Health = h.MaxHealth * math.max(REVIVE_HP, share or 0)
		end
		G.dress(inst, downed)
		if helper then
			G.note(inst, helper, { revives = 1 })
			deed(helper, "helped")
		end
		fxTo(inst, "revived", { player = downed.UserId, by = if helper then helper.UserId else nil, name = nameOf(downed), byName = byName, over = (byName == nil) or nil, at = v3t(at) })
		-- (the two of them have it as "Kai helped you up" and "Kai is back on their feet")
		for p in inst.players do
			if byName and p ~= downed and p ~= helper and p.Parent and byPlayer[p] == inst then
				L.event:FireClient(p, { fx = "story", who = "", line = string.format("%s helped %s back up.", byName, nameOf(downed)), tone = "party" })
			end
		end
		tell(inst)
		return true
	end

	-- THE BOSS IS DEAD, and somebody still lies on the floor: they get up beside the others. The win is theirs too,
	-- and nobody could help them any more (a Gate that is over has no prompts)
	function G.upAtEnd(inst: any)
		for player, st in table.clone(inst.players) do
			if st == "down" and player.Parent and byPlayer[player] == inst then
				local mk = inst.marks and inst.marks[player]
				local at = (mk and mk.Position) or rootPos(player) or inst.layout.entry.Position
				task.spawn(function()
					local ok, up = pcall(standUp, inst, player, at)
					if ok and up and inst.ended then
						inst.ended[player] = "in"
					elseif not ok then
						warn("[Dungeon] getting up at the end: " .. tostring(up))
					end
				end)
			end
		end
	end

	-- LEAVING ALONE: the others are told; the one who left gets their own results
	function G.onLeave(inst: any, player: any)
		G.unmark(inst, player)
		G.dress(inst, player)
		if G.isGroup(inst) and #standing(inst) > 0 then
			sayToOthers(inst, player, string.format("%s pulled out, with what they found. The rest of you fight on.", nameOf(player)))
		end
	end
	-- OUT OF IT, AND THE OTHERS GO ON (GatePass): who leads now if it was theirs, then their own part of it,
	-- settled at once: free for the next Gate while this one is still being fought. False: nobody is left up
	function G.goesOn(inst: any, player: any, how: string): boolean
		local heir = nil
		if player == inst.host then
			heir = G.pass and G.pass.pass(inst, player)
			if not heir then
				return false
			end
		elseif #standing(inst) == 0 and alliesUp(inst) == 0 then
			return false
		end
		if heir then
			G.unmark(inst, player)
			G.dress(inst, player)
			G.pass.leads(inst, heir, string.format(how, nameOf(player)))
		else
			G.onLeave(inst, player)
		end
		G.pass.out(inst, player)
		G.sendResults(inst, player, "fled")
		tell(inst)
		return true
	end
	-- THE CONNECTION IS GONE (D.left), with somebody else still up in there: they go on. It's no death, and no
	-- Gate anybody ran from. False: nobody is left up in it, and it ends
	function G.dropped(inst: any, player: any): boolean
		local st = inst.players[player]
		local life = inst.lifeRefs and inst.lifeRefs[player]
		if not life or not G.pass or (inst.settled and inst.settled[player]) then
			return false
		end
		inst.players[player] = nil
		local heir = nil
		if player == inst.host then
			heir = G.pass.pass(inst, player)
		end
		if not heir and (player == inst.host or (#standing(inst) == 0 and alliesUp(inst) == 0)) then
			inst.players[player] = st
			return false
		end
		local share = G.pass.health(inst, player, life)
		G.unmark(inst, player)
		life.battleWith = nil
		if S.fightOut then
			S.fightOut(player.UserId)
		end
		D.seats.keep(inst, player, life, st, { share = share, walked = wasWalking[player] == true })
		local lost = string.format("%s lost the connection.", nameOf(player))
		if heir then
			G.pass.leads(inst, heir, lost)
		else
			sayToOthers(inst, player, lost)
		end
		tell(inst)
		return true
	end
	function G.sendResults(inst: any, player: any, state: string)
		if not G.isGroup(inst) or not player.Parent then
			return
		end
		L.event:FireClient(player, { fx = "groupResults", outcome = state, title = inst.title, rank = inst.rank, results = G.results(inst, player) })
	end

	-- A FORK, SPLIT: the other side stays open for a moment
	function G.openFork(inst: any, room: any, other: any)
		if not other or #standing(inst) < 2 then
			sealOther(inst, other)
			return
		end
		room.split = { untilT = os.clock() + FORK_OPEN, other = other, open = true }
		fxTo(inst, "fork", { left = FORK_OPEN, at = v3t(other.center), room = room.index, name = other.name })
		fxTo(inst, "story", { who = "", line = string.format("The way forks. The other side stays open for %d seconds: whoever goes that way fights it on their own, and you meet past it.", FORK_OPEN), tone = "plain" })
	end
	function G.closeFork(inst: any, room: any)
		local split = room.split
		if split and split.open then
			split.open = false
			room.split = nil
			sealOther(inst, split.other)
			tell(inst)
		end
	end
	-- which side a standing Hunter is on (where they stand; walking back round counts)
	local function sideWho(inst: any, room: any, side: any)
		for _, p in standing(inst) do
			local at = rootPos(p)
			if at then
				if insideRoom(side.layout, at) then
					side.who[p] = true
				elseif insideRoom(room.layout, at) then
					side.who[p] = nil
				end
			end
		end
	end
	-- where the Hunters on this side of a split fork stand (no split: everyone standing)
	function G.posIn(inst: any, room: any): { Vector3 }
		local side = if room.isSide then room elseif room.side and room.side.state == "active" then room.side else nil
		local out = {}
		for _, p in standing(inst) do
			local at = rootPos(p)
			if at then
				local onSide = side ~= nil and side.who[p] == true
				if onSide == (room.isSide == true) then
					table.insert(out, at)
				end
			end
		end
		return out
	end
	-- the side a Hunter is fighting on, when it's the other one
	function G.roomFor(inst: any, player: any): any
		local room = inst.rooms[inst.at]
		local side = room and room.side
		if player and side and side.who[player] then
			return side
		end
		return nil
	end
	-- the other side, cleared: what it leaves, and its own way on
	local function openSideDoor(inst: any, side: any)
		local door = side.door
		side.door = nil
		if door and door.Parent then
			local dp = door.Position
			pcall(function()
				door:Destroy()
			end)
			fxTo(inst, "door", { room = side.index, at = v3t(dp), side = true })
		end
	end
	function G.sideCleared(inst: any, room: any, side: any, abandoned: boolean?)
		side.state = "cleared"
		local at, floorY = side.layout.center, side.layout.floorY
		if side.seal then
			pcall(function()
				side.seal:Destroy()
			end)
			side.seal = nil
		end
		if side.surge then
			endSurge(inst)
		end
		if side.holdUntil then
			release(side)
		end
		if abandoned then
			for _, m in side.monsters do
				if hpOf(m) > 0 then
					m.summoned = true
					m.hum.Health = 0
				end
			end
			sayToOthers(inst, nil, "Nobody is left on the other side of the fork. What was still in there goes back into the dark.", "plain")
		else
			freeCaptive(inst, side)
			if side.event == "vault" then
				for k, spot in side.layout.chestSpots or { at } do
					if k <= (if inst.rank >= 5 then 3 else 2) then
						pcall(spawnChest, inst, spot, floorY, false)
					end
				end
				rewardCrystals(inst, at, 2, floorY)
			elseif side.event ~= "rest" and side.event ~= "collapse" then
				if ((inst.id * 11 + side.index * 17 + 7) % 100) < math.max(55,inst.chestOdds or 40) then
					pcall(spawnChest, inst, at + Vector3.new(0, 0, 6), floorY, false)
				end
			end
			fxTo(inst, "roomClear", { room = side.index, at = v3t(at), side = true })
			local breath = breathOf(inst)
			for _, p in standing(inst) do
				if side.who[p] then
					local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
					if h then
						h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * breath)
					end
					L.event:FireClient(p, { fx = "story", who = "", line = if room.state == "active" then "Your side is clear. The way on is open: the others are still fighting on theirs." else "Your side is clear. The way on is open.", tone = "party" })
				else
					L.event:FireClient(p, { fx = "story", who = "", line = "The other side of the fork is clear.", tone = "party" })
				end
			end
		end
		openSideDoor(inst, side)
		tell(inst)
	end
	-- each step of a fork's room: the other side taken while it's open, closed when it isn't,
	-- fought while it's awake
	function G.stepFork(inst: any, room: any, now: number, dt: number)
		local split = room.split
		if not split then
			return
		end
		if split.open then
			local went = {}
			for _, p in standing(inst) do
				local at = rootPos(p)
				if at and insideRoom(split.other, at) then
					table.insert(went, p)
				end
			end
			if #went > 0 then
				split.open = false
				local other = split.other
				local side = {
					index = room.index, kind = room.kind, layout = other, door = other.door, state = "wait",
					name = other.name or room.name, card = room.card, event = if inst.raid then other.event else nil,
					isSide = true, who = {}, monsters = {},
				}
				local names = {}
				for _, p in went do
					side.who[p] = true
					table.insert(names, nameOf(p))
				end
				room.side = side
				fill(inst, side, #went)
				fxTo(inst, "fork", { split = true, at = v3t(other.center), room = room.index, name = side.name, who = names })
				fxTo(inst, "story", { who = "", line = string.format("The party splits: %s took the other way.", table.concat(names, " and ")), tone = "party" })
				tell(inst)
			elseif now >= split.untilT then
				G.closeFork(inst, room)
				return
			end
		end
		local side = room.side
		if side and side.state == "active" then
			sideWho(inst, room, side)
			if stepActive(inst, side, now, dt) then
				G.sideCleared(inst, room, side)
			end
		end
	end
	-- the fork's room is cleared on this side: is it done? (not while the other side still fights)
	function G.holdFork(inst: any, room: any, now: number): boolean
		local split = room.split
		if not split then
			return false
		end
		if split.open then
			-- (nobody took the other way: it closes now)
			G.closeFork(inst, room)
			return false
		end
		local side = room.side
		if not side or side.state ~= "active" then
			return false
		end
		if #G.posIn(inst, side) == 0 then
			-- (nobody is left on the other side: a moment, then it's let go)
			side.emptySince = side.emptySince or now
			if now - side.emptySince >= 8 then
				G.sideCleared(inst, room, side, true)
				return false
			end
		else
			side.emptySince = nil
		end
		if not room.heldSaid then
			room.heldSaid = true
			for _, p in standing(inst) do
				if not side.who[p] then
					L.event:FireClient(p, { fx = "story", who = "", line = "This side is clear. The others are still fighting on theirs: wait, or go back round and help.", tone = "party" })
				end
			end
			tell(inst)
		end
		return true
	end
	-- the fork's room done: whatever is left of a split
	function G.sideDone(inst: any, room: any)
		if room.split and room.split.open then
			G.closeFork(inst, room)
		end
		local side = room.side
		if side and side.state == "active" then
			G.sideCleared(inst, room, side, true)
		end
	end

	-- WHAT A HUNTER SEES of the others (viewOf, for each of them)
	function G.view(inst: any, player: any, out: any)
		if not player then
			return
		end
		-- (what they had coming in, and what it all came to: server/HunterLive/ClearHaul)
		if L.haul then
			local ok, c = pcall(if inst.done then L.haul.view else L.haul.start, inst, player)
			if ok then
				out.clear = c
			else
				warn("[Dungeon] haul: " .. tostring(c))
			end
			-- (lost, or left: no grade, but what they have from it all the same)
			if inst.done and not out.clear then
				local okN, haul = pcall(L.haul.now, inst, player)
				out.got = if okN then haul else nil
			end
		end
		local c = inst.carried and inst.carried[player]
		if c then
			out.carried = { gap = c.gap, share = math.floor(c.share * 100 + 0.5), own = c.own, by = c.by }
		end
		local down = inst.players[player] == "down"
		if down then
			out.down = true
			out.downLeft = math.max(0, math.ceil((inst.downAt and inst.downAt[player] or os.clock()) + BLEED_OUT - os.clock())) -- (shown by the fight HUD)
			out.npcHelp = alliesUp(inst) > 0 or nil
		end
		out.loan = inst.done and inst.loans and inst.loans[player] or nil
		if inst.done then
			local left = D.hoardsLeft(inst, player)
			out.hoard = if left > 0 then left else nil
		end
		if inst.done and inst.nextGate then
			local okN, nx = pcall(S.HunterLive.gates.next.view, player, inst) -- (NEXT GATE on the results)
			out.next = if okN then nx else nil
		end
		if not G.isGroup(inst) then
			return
		end
		local team = {}
		for _, p in inst.recOrder or {} do
			local st = inst.players[p]
			if st then
				local ch = p.Character
				local h = ch and ch:FindFirstChildOfClass("Humanoid")
				local r = inst.recs[p]
				local cc = inst.carried and inst.carried[p]
				-- (down: where they lie and how long is left, for the red mark: client/FriendMarks downs)
				local mk = if st == "down" and inst.marks then inst.marks[p] else nil
				table.insert(team, {
					name = r.name, userId = r.userId, rank = r.rank,
					hp = if st == "in" and h then math.max(0, math.floor(h.Health)) else 0,
					maxHp = if h then math.max(1, math.floor(h.MaxHealth)) else 1,
					state = st, carried = if cc then cc.gap else nil, me = (p == player) or nil,
					at = if mk then v3t(mk.CFrame.Position) else nil,
					left = if mk and inst.downAt and inst.downAt[p] then math.max(0, math.ceil(inst.downAt[p] + BLEED_OUT - os.clock())) else nil,
				})
			end
		end
		out.team = team
		local room = inst.rooms[inst.at]
		local split = room and room.split
		if split and not inst.done then
			if split.open then
				out.fork = { open = true, left = math.max(0, math.ceil(split.untilT - os.clock())), name = split.other.name }
			elseif room.side then
				local mine = room.side.who[player] == true
				out.fork = { split = true, mine = mine or nil, otherLeft = (function()
					local n = 0
					for _, m in (if mine then room.monsters else room.side.monsters) or {} do
						if hpOf(m) > 0 then
							n += 1
						end
					end
					return n
				end)() }
				if room.side.state == "active" and inst.state ~= "boss" then
					local myRoom = if mine then room.side else room
					local left = 0
					for _, m in myRoom.monsters or {} do
						if hpOf(m) > 0 then
							left += 1
						end
					end
					if left == 0 then
						out.objective = "Your side is clear: wait for the others, or go back round and help"
					end
				end
			end
		end
		if down and not inst.done then
			out.objective = if #standing(inst) > 0 then string.format("You're down: a teammate has %d seconds to help you up, or %s", BLEED_OUT, if safeGate(inst) then "you are pulled out" else G.fallCosts(player, "your")) else "You're down"
		end
		if inst.done then
			out.results = G.results(inst, player)
			out.thanked = (inst.thanks and inst.thanks[player]) or nil
		end
	end

	-- the marks where Hunters fell, and the tag on whoever was carried, at the end
	function G.clearMarks(inst: any)
		for p in inst.marks or {} do
			G.unmark(inst, p)
		end
		for p in inst.carried or {} do
			G.dress(inst, p)
		end
	end
	-- a Gate going away: the other side of a fork, where a split party fought
	function G.cleanup(inst: any)
		for _, room in inst.rooms do
			local side = room.side
			if side then
				for _, m in side.monsters or {} do
					pcall(Npcs.removeMonster, m)
				end
				if side.seal then
					pcall(function()
						side.seal:Destroy()
					end)
				end
			end
		end
		G.clearMarks(inst)
	end

	-- PERSONAL LOOT: a crystal or a weapon cache that fell in a Gate (its "Dungeon" attribute):
	-- may this Hunter take it, does it stay for the others, and what is it worth to them (the rank
	-- it pays at, a multiplier: a carried Hunter's are their own rank's, times Carry.LOOT).
	-- server/HunterLive/init's pickUp asks; a drop in the street is as ever.
	function D.claimDrop(player: Player, c: Instance): (boolean, boolean, number?, number?)
		local id = c:GetAttribute("Dungeon")
		if id == nil then
			return true, false, nil, 1
		end
		local inst = byPlayer[player]
		if not inst or inst.id ~= id then
			-- (a Gate's drop is for those in it, while it's there)
			return instances[id] == nil, false, nil, 1
		end
		local rank = tonumber(c:GetAttribute("Rank")) or inst.rank
		local cc = inst.carried and inst.carried[player]
		local r2, mult = nil, 1
		if cc then
			r2, mult = math.max(1, math.min(rank, cc.own)), Carry.LOOT
		end
		if not G.isGroup(inst) then
			return true, false, r2, mult
		end
		local taken = tostring(c:GetAttribute("TakenBy") or ",")
		if string.find(taken, "," .. tostring(player.UserId) .. ",", 1, true) then
			return false, true, nil, nil
		end
		taken ..= tostring(player.UserId) .. ","
		c:SetAttribute("TakenBy", taken)
		-- (it stays till everyone still in there has had theirs)
		local keep = false
		for p, st in inst.players do
			if st ~= "fled" and p.Parent and not string.find(taken, "," .. tostring(p.UserId) .. ",", 1, true) then
				keep = true
			end
		end
		return true, keep, r2, mult
	end
	-- what a Hunter took in there (on their record; in a party, a popup of their own)
	function D.gained(player: Player, kind: string, pay: number?, rank: number?)
		local inst = byPlayer[player]
		if not inst then
			return
		end
		if kind == "weapon" then
			G.note(inst, player, { weapons = 1 })
		else
			G.note(inst, player, { crystals = 1, money = pay or 0 })
		end
		if G.isGroup(inst) then
			L.event:FireClient(player, { fx = "loot", what = kind, pay = pay, rank = rank, carried = (inst.carried and inst.carried[player] ~= nil) or nil })
		end
	end
	-- a blow on a carried Hunter: never more than Carry.CAP of their Health
	function D.shieldCarried(victim: Player, amount: number, maxHp: number): number
		local inst = byPlayer[victim]
		local c = inst and not inst.done and inst.carried and inst.carried[victim]
		if not c then
			return amount
		end
		return math.min(amount, math.max(1, (maxHp or 0) * Carry.CAP))
	end
	-- what a carried Hunter's own blows are worth on a Gate's monster (1: anyone else's)
	function D.carryDmgOf(life: any, m: any): number
		local inst = m and m.dungeon and instances[m.dungeon]
		if not inst or not inst.carried or not life then
			return 1
		end
		for p, c in inst.carried do
			if lifeOfPlayer(p) == life then
				return c.dmg or 1
			end
		end
		return 1
	end
	-- is this Hunter carried in the Gate they're in ({ own, gap, share, dmg, by }), and in which
	function D.carryOf(player: Player): (any, any)
		local inst = byPlayer[player]
		return inst and inst.carried and inst.carried[player], inst
	end
	-- Hunter XP that came while in there (server/HunterLive/Progress's grant): on their record
	function D.noteXp(player: Player, gain: number, why: string, inst0: any?)
		local inst = inst0 or byPlayer[player]
		if not inst or not inst.recs or not inst.recs[player] or (gain or 0) <= 0 then
			return
		end
		local r = inst.recs[player]
		r.xp += gain
		if why == "carry" then
			r.bonus = r.bonus or {}
			r.bonus.xp = (r.bonus.xp or 0) + gain
		end
	end
	D.group = G

	-- a room is done: what it leaves, the way on, a breath
	local function roomDone(inst: any, room: any, now: number)
		if inst.tower then
			D.tower.clear(inst, room, now)
			return
		end
		room.state = "cleared"
		if room.task and D.goals then
			D.goals.cleared(inst, room)
		end
		if inst.school then
			pcall(D.school.cleared, inst, room)
		end
		if room.turn and D.turns then
			D.turns.mine.cleared(inst, room)
			D.turns.cleared(inst, room)
		end
		if inst.lesson and D.turns then
			pcall(D.turns.lesson.cleared, inst, room)
		end
		if D.friends then
			pcall(D.friends.cleared, inst, room)
		end
		local paid = false -- (a dare won)
		if D.early and inst.raid then
			local okE, p = pcall(D.early.cleared, inst, room, now)
			if okE then
				paid = p
			else
				warn("[Dungeon] the dare: " .. tostring(p))
			end
		end
		local at = room.layout.center
		local floorY = room.layout.floorY
		if inst.powers then
			local okP, errP = pcall(L.powers.cleared, inst, room, standing(inst))
			if not okP then
				warn("[Dungeon] the powers: " .. tostring(errP))
			end
			if L.powers.has(inst, "crowd") then
				rewardCrystals(inst, at, 1, floorY) -- (the deal's own pay)
			end
		end
		fxTo(inst, "roomClear", { room = room.index, at = v3t(at) })
		if D.beneath then
			pcall(D.beneath.way.cleared, inst, room) -- (a hidden quest may come: HunterLive/Beneath/Way)
		end
		local st = storyOf(inst)
		if st and st.beats and st.beats.cleared then
			sayLines(inst, st.beats.cleared[room.index])
		end
		if inst.storyDef then
			D.classTrial.cleared(inst, room)
		end
		if room.seal then
			pcall(function()
				room.seal:Destroy()
			end)
			room.seal = nil
		end
		if room.surge then
			endSurge(inst)
		end
		if room.holdUntil then
			release(room)
		end
		if room.kind == "boss" or inst.at >= #inst.rooms then
			local endBoss = inst.boss
			rewardCrystals(inst, room.layout.bossSpot or at, math.floor((3 + inst.rank) * (if inst.kind == "red" then RED.crystals else 1)), floorY)
			-- WHAT THE BOSS LEAVES, side by side where it stood, before the win is told (the results wait for them): its
			-- hoard in the middle, and beside it an enchanted boss's own, rarer; Bigger Game's second; a Double Dungeon's
			-- Hollow Cache; a Red Gate's Red Hoard. Each Hunter's own to open
			local hoards: { any } = { false }
			if endBoss and not endBoss.mid and endBoss.enchanted then
				table.insert(hoards, "enchanted")
			end
			if inst.kind == "double" then
				table.insert(hoards, "hollow")
			end
			if inst.kind == "red" then
				table.insert(hoards, "red")
			end
			if inst.powers and L.powers.has(inst, "game") then
				table.insert(hoards, false)
			end
			if inst.way and D.ways then
				table.insert(hoards, "way") -- (what the board said it pays, in a chest of its own)
			end
			for i, spot in D.hoardSpots(room, room.layout.bossSpot or at, #hoards) do
				local okC, chest = pcall(spawnChest, inst, spot, floorY, true, if hoards[i] ~= "way" then hoards[i] or nil else nil)
				if okC and hoards[i] == "way" then
					local okW, errW = pcall(D.ways.chest, inst, chest)
					if not okW then
						warn("[Dungeon] the way's own chest: " .. tostring(errW)) -- (it still opens: only its look is missing)
					end
				end
			end
			-- (an enchanted boss, a raid boss, the Double Dungeon's last floor: the long game counts them)
			if endBoss and not endBoss.mid then
				if endBoss.enchanted then
					countAll(inst, "enchanted")
				end
				if endBoss.raidBoss then
					countAll(inst, "raidBosses")
				end
			end
			if inst.kind == "double" then
				countAll(inst, "doubleBosses")
			end
			finish(inst, "won")
			if inst.kind == "red" then
				countAll(inst, "redGates")
			end
			return
		end
		-- a mid-boss down: its bar goes, and it leaves a chest and crystals
		if inst.boss and inst.boss.mid and inst.boss.room == room.index then
			if inst.kind == "double" then
				countAll(inst, "doubleBosses") -- (a WARDEN of a Double Dungeon's floor)
			end
			rewardCrystals(inst, room.layout.midSpot or at, 2, floorY)
			pcall(spawnChest, inst, (room.layout.midSpot or at) + Vector3.new(0, 0, 8), floorY, false)
			inst.boss = nil
		elseif room.event == "vault" then
			-- the hoard: a chest each spot, crystals besides
			for k, spot in room.layout.chestSpots or { at } do
				if k <= (if inst.rank >= 5 then 3 else 2) then
					pcall(spawnChest, inst, spot, floorY, false)
				end
			end
			rewardCrystals(inst, at, 2, floorY)
		elseif room.event ~= "rest" and room.event ~= "collapse" and room.event ~= "quiet" and room.event ~= "rules" and room.event ~= "ride" then
			-- sometimes a hall leaves a chest (about as many in a long Gate as in a short one); mostly it has been
			-- hanging over the hall all along (room.prized: server/HunterLive/DungeonLast)
			if room.prized == nil and ((inst.id * 11 + room.index * 17) % 100) < (inst.chestOdds or 40) then
				pcall(spawnChest, inst, at + Vector3.new(0, 0, if paid then -6 else 6), floorY, false)
			elseif not paid and inst.raid and inst.rank <= Dungeon.Early.TUNE.upTo and not room.prized then
				rewardCrystals(inst, at, 1, floorY) -- (at E and D no won hall leaves nothing)
			end
		end
		freeCaptive(inst, room)
		if D.last then
			local okL, errL = pcall(D.last.cleared, inst, room)
			if not okL then
				warn("[Dungeon] the last hall: " .. tostring(errL))
			end
		end
		inst.state = "cleared"
		if room.door then
			local dp = room.door.Position
			room.door:Destroy()
			room.door = nil
			fxTo(inst, "door", { room = room.index, at = v3t(dp) })
		end
		-- (every other way out of it opens too: a fork's two, a maze room's dead ends, and what a
		-- dead end keeps is there to take)
		for _, d in room.layout.doors or {} do
			if d.Parent then
				local dp = d.Position
				pcall(function()
					d:Destroy()
				end)
				fxTo(inst, "door", { room = room.index, at = v3t(dp) })
			end
		end
		for _, a in room.annexes or {} do
			if a.door and a.door.Parent then
				pcall(function()
					a.door:Destroy()
				end)
			end
			if a.kind == "chest" and a.chestSpot and not a.opened then
				a.opened = true
				pcall(spawnChest, inst, a.chestSpot, a.floorY or floorY, false)
			end
		end
		-- (a fork a split party took both ways of: the other side's way on, and what it leaves)
		G.sideDone(inst, room)
		-- the party catches its breath
		local breath = breathOf(inst)
		for _, player in standing(inst) do
			local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if h then
				h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * breath)
			end
		end
		inst.at += 1
		groupDone(inst, room)
		if L.rush then
			for _, player in standing(inst) do
				if inst.raid and inst.rank <= Dungeon.Early.TUNE.upTo then
					pcall(L.rush, player, Dungeon.Early.TUNE.rush, Dungeon.Early.TUNE.rushFor) -- (quicker yet, and longer: E and D)
				else
					pcall(L.rush, player, Dungeon.TUNING.RUSH, Dungeon.TUNING.RUSH_FOR)
				end
			end
		end
		-- AN ARENA: the next round on the same floor, after a moment's quiet
		local nxt = inst.rooms[inst.at]
		if nxt and nxt.arena then
			nxt.readyAt = now + 4
			local rounds = #inst.rooms - 1
			fxTo(inst, "story", { who = "", line = if nxt.kind == "boss" then "The floor shakes. Something is coming down into the arena." else string.format("Round %d of %d. Get ready.", inst.at, rounds), tone = if nxt.kind == "boss" then "danger" else "plain" })
		end
		tell(inst)
	end

	-- (S-rank halls that change shape, and E-rank's friendly faces)
	D.shiftHands = {
		glow = Color3.fromRGB(255, 206, 110),
		say = function(inst: any, line: string, tone: string)
			fxTo(inst, "story", { who = "", line = line, tone = tone })
		end,
		busy = function(inst: any, room: any, x: number, z: number, r: number): boolean
			for _, p in standingAt(inst) do
				if Vector3.new(p.X - x, 0, p.Z - z).Magnitude < r then
					return true
				end
			end
			for _, m in room.monsters or {} do
				local root = m.model and m.model.PrimaryPart
				if root and hpOf(m) > 0 and Vector3.new(root.Position.X - x, 0, root.Position.Z - z).Magnitude < r + 2 then
					return true
				end
			end
			return false
		end,
		moved = function(inst: any, room: any)
			fxTo(inst, "shift", { room = room.index, at = v3t(room.layout.center) })
		end,
	}
	do
		local kind: any = {
			folder = folder, crystals = rewardCrystals, standing = standing,
			at = function(player: any): Vector3?
				local r = rootOfPlayer(player)
				return r and r.Position
			end,
			model = function(inst: any): Instance
				return inst.layout.model
			end,
			say = function(inst: any, line: string, tone: string, who: string?)
				fxTo(inst, "story", { who = who or "", line = line, tone = tone })
			end,
			heal = function(inst: any, player: Player, share: number)
				local ch = player.Character
				local h = ch and ch:FindFirstChildOfClass("Humanoid")
				local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
				if h and h.Health > 0 then
					local n = math.min(h.MaxHealth - h.Health, h.MaxHealth * share)
					h.Health += n
					if root and n >= 1 then
						fxTo(inst, "potion", { player = player.UserId, at = v3t(root.Position), amount = math.floor(n) })
					end
				end
			end,
			creature = function(kind: string): Model?
				return if Monsters.DEFS[kind] then (Monsters.build(kind)) else nil
			end,
		}
		D.friends, D.secrets = Friends.install(kind), Secrets.install(kind)
		D.MAX_ALLIES, D.lookFor = MAX_ALLIES, lookFor
		D.memory = require(script.Parent.MemoryGates).install(kind, D, L)
		D.run = KillRun.install({
			rush = L.rush or function() end,
			crystal = function(inst: any, player: Player, m: any?)
				local mr = m and m.model.PrimaryPart
				local at = if mr then mr.Position else kind.at(player)
				local room = inst.rooms[inst.at]
				if at and room then
					rewardCrystals(inst, at, 1, room.layout.floorY)
				end
			end,
			say = function(player: Player, line: string)
				L.event:FireClient(player, { fx = "story", who = "", line = line, tone = "party", minor = true })
			end,
		})
	end

	-- the goals' own hands on all this (server/HunterLive/DungeonGoals)
	if DungeonGoals then
		local hands = {
			Npcs = Npcs, Scaling = Scaling, Monsters = Monsters, folder = folder, spawn = spawnInto, pack = packOf, standing = standing, hp = hpOf, tell = tell, fx = L.fx,
			dmg = trapDmg, crystals = rewardCrystals, elite = makeElite, chest = spawnChest, beyond = beyondExit,
			at = function(player: any): Vector3?
				local r = rootOfPlayer(player)
				return r and r.Position
			end,
			far = function(inst: any, room: any, n: number): { Vector3 }
				local here = standingAt(inst)
				local list = table.clone(room.layout.spawns or {})
				table.sort(list, function(a: Vector3, b: Vector3): boolean
					return nearestTo(here, a) > nearestTo(here, b)
				end)
				local out = {}
				for i = 1, math.min(n, #list) do
					out[i] = list[i]
				end
				return out
			end,
			say = function(inst: any, line: string, tone: string, who: string?)
				fxTo(inst, "story", { who = who or "", line = line, tone = tone })
			end,
			mark = function(inst: any, shape: string, at: Vector3, opts: any, after: number, dmg: number)
				telegraph(inst, shape, at, opts, after, dmg, nil)
			end,
			lift = function(inst: any, player: Player, to: Vector3)
				D.fall.back(inst, player, to, false, "The ground went, and you were thrown clear. Keep running!")
			end,
			maxHp = function(inst: any): number
				local most = 0
				for _, player in standing(inst) do
					local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
					most = math.max(most, h and h.MaxHealth or 0)
				end
				return most
			end,
			affixes = function(inst: any): { string }
				return AFFIXES[inst.rank]
			end,
			allyHp = function(inst: any): number
				return ALLY_HP[inst.rank]
			end,
			door = function(inst: any, room: any)
				if room.door then
					local dp = room.door.Position
					room.door:Destroy()
					room.door = nil
					fxTo(inst, "door", { room = room.index, at = v3t(dp) })
				end
			end,
			steer = function(m: any, from: Vector3, to: Vector3): Vector3
				if not (m.obstacles or m.ledge) then
					return to
				end
				return require(script.Parent.MonsterAI).steer(m, from, to)
			end,
			npc = function(inst: any, at: Vector3, face: Vector3, k: number): any?
				local class = CLASSES[(inst.id + k) % #CLASSES + 1]
				local ok, r = pcall(Npcs.responder, "hunter", at, face, lookFor({ key = "goal:" .. inst.id .. ":" .. k, class = class }))
				if not ok or not r then
					return nil
				end
				r.model.Name = RESCUED[(inst.id * 3 + k) % #RESCUED + 1]
				r.npcClass = class
				inst.extras = inst.extras or {}
				table.insert(inst.extras, r)
				return r
			end,
			bossBody = function(inst: any): (string, number, string)
				local last = inst.rooms[#inst.rooms]
				local kind, scale = bossKind(last.bossId or "", inst.rank)
				local def = last.bossId and Battle.def(S.sim, last.bossId)
				return kind, scale, (def and def.name) or "It"
			end,
			family = function(id: string?): string
				return if id then "the " .. string.gsub(id, "_", " ") else "the others"
			end,
			-- (the turns': a blow of whoever set it off, a stone from the roof, and a sight for this Gate alone)
			hurt = function(m: any, amount: number, player: any?, exact: boolean?)
				local life = player and lifeOfPlayer(player)
				if life and L.hurt and pcall(L.hurt, m, amount, life, nil, true, nil, nil, nil, nil, exact) then
					return
				end
				m.hum.Health = math.max(0, m.hum.Health - amount)
			end,
			rock = function(inst: any, at: Vector3, radius: number, after: number)
				dropRock(inst, at, radius, after)
			end,
			-- (a share of a Hunter's Health, as a blow: never the last of it)
			knock = function(_inst: any, player: Player, share: number)
				pcall(L.strikePlayer, nil, player, D.atMost(player, math.huge, share))
			end,
			-- (another lot of them at once, one with something about it)
			more = function(inst: any, room: any, n: number)
				local had = #(room.monsters or {})
				startWave(inst, room, #room.waves, n)
				local list = AFFIXES[inst.rank]
				local m = room.monsters[had + 1]
				if m and list and #list > 0 then
					makeElite(inst, m, list[(inst.id % #list) + 1])
				end
			end,
			send = function(inst: any, fx: string, d: any)
				fxTo(inst, fx, d)
			end,
			-- (the halls of one's own class: server/HunterLive/DungeonMine)
			shield = function(inst: any, m: any, hp: number)
				m.shieldMax = hp
				raiseShield(inst, m, 1)
			end,
			unshield = function(m: any)
				breakShield(m)
			end,
			-- (how many moves they have on their bar)
			moves = function(player: Player): number
				local n = 0
				for _, slot in { "Q", "E", "R", "T", "G" } do
					n += if L.lesson and L.lesson.move(player, slot) then 1 else 0
				end
				return n
			end,
			join = function(inst: any, who: any, r: any): boolean
				return D.joinAlly(inst, who, r)
			end,
			grave = function(_inst: any, player: Player, at: Vector3, kind: string?): boolean
				local U = L.risen and L.risen()
				return U ~= nil and kind ~= nil and U.lay ~= nil and U.lay(player, at, kind)
			end,
			-- (a slot opens: server/HunterLive/DungeonLesson. Who has which is the server's own: init.luau L.lesson)
			openSlot = function(player: Player, want: string?): string?
				return L.lesson and L.lesson.open(player, want)
			end,
			oweHall = function(player: Player, slot: string)
				local life = lifeOfPlayer(player)
				if life then
					HW.state(life).slotHall = Dungeon.Turns.Lesson.owed(HW.state(life).slotHall, slot)
				end
			end,
			fresh = function(player: Player, slot: string)
				if L.lesson then
					L.lesson.fresh(player, slot)
				end
			end,
			slotSaid = function(_inst: any, player: Player, slot: string, stone: boolean)
				L.event:FireClient(player, { fx = "slotOpen", slot = slot, stone = stone, id = L.lesson and L.lesson.move(player, slot) })
			end,
			-- (a share of a Hunter's Health back, and their mana at many times its pace for a moment)
			mend = function(inst: any, player: Player, share: number, mana: number?)
				local ch = player.Character
				local h = ch and ch:FindFirstChildOfClass("Humanoid")
				local root = rootOfPlayer(player)
				if not ch or not h or h.Health <= 0 then
					return
				end
				local n = math.min(h.MaxHealth - h.Health, h.MaxHealth * share)
				if n >= 1 then
					h.Health += n
					if root then
						fxTo(inst, "potion", { player = player.UserId, at = v3t(root.Position), amount = math.floor(n) })
					end
				end
				if mana and mana > 1 then
					ch:SetAttribute("ManaSurge", mana)
					task.delay(4, function()
						if ch.Parent and ch:GetAttribute("ManaSurge") == mana then
							ch:SetAttribute("ManaSurge", nil)
						end
					end)
				end
			end,
		}
		D.goals = DungeonGoals.install(hands)
		D.edgeHurt = hands.hurt
		D.turns = Dungeon.Turns.install(hands)
		D.ways = Dungeon.Ways.install(setmetatable({
			L = L, D = D, goals = DungeonGoals, turns = Dungeon.Turns, cash = cash,
			scrolls = (function()
				local names = {}
				for id, d in (require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")).Games.BitLeveling.Crafting) :: any).SCROLLS do
					names[id] = d.name
				end
				return names
			end)(),
		}, { __index = hands }))
		D.school = (require(script.Parent:WaitForChild("AfterSchool")) :: any).install(setmetatable({ L = L, D = D }, { __index = hands }))
		D.last = Dungeon.Last.install(setmetatable({
			outdoors = function(inst: any, room: any?): boolean
				return Builder ~= nil and Builder.describe((room and room.layout.place) or inst.theme).outdoors == true
			end,
		}, { __index = hands }))
		D.coins = Dungeon.Coins.install(hands)
		D.early = Dungeon.Early.install(setmetatable({
			L = L, D = D,
			easeId = function(inst: any): string?
				local ease = D.easeOf(inst)
				for id, e in Scaling.EASE do
					if e == ease then
						return id
					end
				end
				return nil
			end,
		}, { __index = hands }))
		D.show = Dungeon.Show.install(setmetatable({
			outdoors = function(inst: any, room: any?): boolean
				return Builder ~= nil and Builder.describe((room and room.layout.place) or inst.theme).outdoors == true
			end,
			-- (a share of a Hunter's Health, as a blow: it can be slipped or blocked, and never takes the last of it)
			knock = function(_inst: any, player: Player, share: number)
				pcall(L.strikePlayer, nil, player, D.atMost(player, math.huge, share))
			end,
		}, { __index = hands }))
		-- (a hall that goes somewhere: server/HunterLive/DungeonRide)
		D.ride = Dungeon.Ride.install(setmetatable({
			knock = function(_inst: any, player: Player, share: number)
				pcall(L.strikePlayer, nil, player, D.atMost(player, math.huge, share))
			end,
			seal = sealBehind,
			aboard = function(_inst: any, player: Player, at: Vector3)
				local root = rootOfPlayer(player)
				if root then
					root.CFrame = CFrame.new(at)
				end
			end,
			-- (and the party's own: where(at) says where one should be, or nil)
			friends = function(inst: any, where: (Vector3) -> Vector3?)
				for _, r in inst.allies or {} do
					local root = if r.ally and not r.ally.down and r.model then r.model.PrimaryPart else nil
					local to = root and where(root.CFrame.Position)
					if to then
						r.model:PivotTo(CFrame.new(to))
					end
				end
			end,
		}, { __index = hands }))
	end

	-- (whoever has fallen out of the Gate is put back where they last stood)
	local function keepUp(inst: any, now: number)
		local ok, err = pcall(D.fall.step, inst, now)
		if not ok and not inst.fallSaid then
			inst.fallSaid = true
			warn("[Dungeon] the ground: " .. tostring(err))
		end
	end
	-- (each part by itself, and each Gate: what goes wrong in one used to stop the bosses and the halls of all the others,
	-- four times a second. It is still said: D.step)
	local oops: any = nil
	local function part(fn: (...any) -> ...any, ...: any): any
		local ok, out = pcall(fn, ...)
		if not ok then
			oops = oops or out
			return nil
		end
		return out
	end
	local function stepGates(now: number, list: { any })
		for _, inst in list do
			if inst.tower and D.tower.step(inst, now) then
				continue
			end
			-- (the life's fight was replaced under this Gate: everyone walks out, nothing is paid,
			-- and the new fight is left alone; Battle.finish here would end the wrong fight)
			if D.stale(inst) then
				D.abandon(inst)
				continue
			end
			if not inst.done and part(stepAllies, inst) then
				tell(inst)
			end
			-- (whatever came into their bag since, from anything in here: one small line each)
			if L.haul and now >= (inst.haulAt or 0) then
				inst.haulAt = now + 0.4
				for player in inst.players do
					if byPlayer[player] == inst and player.Parent then
						if D.haulNews(inst, player) and inst.done then
							L.event:FireClient(player, { dungeon = viewOf(inst, player) }) -- (its plate counts it too)
						end
					end
				end
			end
			if inst.done then
				if inst.freeUntil then
					part(D.classTrial.stepFree, inst, now)
				end
				if inst.beneath then
					D.beneath.way.step(inst, now)
				end
				if now >= (inst.closeAt or 0) then
					destroy(inst)
				else
					D.stepLights(inst)
				end
				continue
			end
			local dt = math.clamp(now - (inst.steppedAt or now), 0, 1)
			inst.steppedAt = now
			pcall(D.run.step, inst, now)
			if inst.forest then
				local ok, err = pcall(inst.forest.step, now, dt)
				if not ok then
					-- (a forest that breaks lets everyone go, with nothing lost)
					warn("[RedForest] " .. tostring(err))
					inst.forest.faults = (inst.forest.faults or 0) + 1
					if inst.forest.faults > 12 then
						inst.forest.broken = true
						Red.release(inst, "The Gate would not hold its shape. You are back in the street, and nothing is lost.")
					end
				end
				if not inst.done and not inst.forest.broken then
					keepUp(inst, now)
				end
				continue
			end
			if inst.goal and D.goals then
				part(D.goals.tick, inst, now, dt)
			end
			pcall(D.gotAway.tick, inst, now)
			if inst.show then
				part(D.show.tick, inst, now, dt)
			end
			if inst.lesson then
				part(D.turns.lesson.step, inst, now)
			end
			if inst.dare and D.early then
				local ok, err = pcall(D.early.rest, inst, now, dt)
				if not ok then
					warn("[Dungeon] the dare's ring: " .. tostring(err))
					inst.dare = nil
				end
			end
			if inst.secret then
				local ok, err = pcall(D.secrets.step, inst, now, dt)
				if not ok then
					warn("[Dungeon] the loose stone: " .. tostring(err))
					inst.secret = nil
				end
			end
			if inst.school then
				local okA, errA = pcall(D.school.tick, inst, now)
				if not okA then
					warn("[Dungeon] what school wanted: " .. tostring(errA))
					inst.school = nil
				end
			end
			if inst.way and D.ways then
				local okW, errW = pcall(D.ways.tick, inst, now)
				if not okW and not inst.waySaid then
					inst.waySaid = true
					warn("[Dungeon] the way on: " .. tostring(errW))
				end
			end
			if inst.coins then
				local okC, errC = pcall(D.coins.step, inst, now)
				if not okC then
					warn("[Dungeon] the lucky coins: " .. tostring(errC))
					inst.coins = nil
				end
			end
			if inst.powers then
				local okP, errP = pcall(L.powers.step, inst, now)
				if not okP and not inst.powersSaid then
					inst.powersSaid = true
					warn("[Dungeon] the powers: " .. tostring(errP))
				end
			end
			local room = chooseNext(inst, inst.rooms[inst.at])
			-- nobody left inside (everyone gone): the raid is over
			local anyone, downWaiting = false, false
			for player, st in inst.players do
				if st == "in" and player.Parent then
					anyone = true
                    if inst.scanners and now>=(inst.nextScan and inst.nextScan[player] or 0) then
                        inst.nextScan=inst.nextScan or {}
                        inst.nextScan[player]=now+.3
                        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                        local found=inst.records[player]
                        if root then
                            for step,record in inst.scanners do
                                if record.stage>inst.at then continue end
                                if not record.prompt.Enabled then
                                    record.prompt.Enabled=true
                                    record.part.Transparency=0
                                end
                                if (not found or not found[step]) and (root.Position-record.part.Position).Magnitude<=6 then
                                    record.read(player)
                                end
                            end
                        end
                    end
				elseif st == "down" and player.Parent then
					downWaiting = true
				end
			end
			-- (a Hunter down with the raid's NPC party still on its feet: they can still be
			-- helped up, so the raid goes on: server/HunterLive/Allies)
			if not anyone and downWaiting and alliesUp(inst) > 0 then
				anyone = true
			end
			if not anyone then
				if now - inst.startedAt > 5 then
					finish(inst, "fled")
				end
				continue
			end
			keepUp(inst, now)
			-- the first room wakes a moment after you arrive; the others when someone walks in (an
			-- arena's next round when the floor has had a moment's quiet; a fork's when someone walks
			-- into either side, and the other side is sealed)
			if room and room.state == "wait" then
				local go = false
				if not go then
					for _, player in standing(inst) do
						local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
						if root then
							-- (the breath is taken on the way to its door, not standing inside it)
							local near = room.layout.near
							if near and not room.approachAt and (root.Position - near).Magnitude < 24 then
								room.approachAt = now + Dungeon.TUNING.APPROACH_WAIT
							end
							if insideRoom(room.layout, root.Position) then
								go = true
							elseif room.alt and not room.chose and insideRoom(room.alt, root.Position) then
								chooseSide(inst, room, room.alt)
								go = true
							end
						end
					end
				end
				if inst.at == 1 then
     -- (whoever is still picking their first power is waited for, GatePowers.TUNE.HOLD at most)
     go = now >= (inst.entryReadyAt or math.huge) and #standing(inst)>0 and not (inst.powers and L.powers.waiting(inst))
    elseif go then
     -- (a boss's room: its entrance is the breath)
     room.approachAt = room.approachAt or now + (if room.kind == "boss" then 0 else Dungeon.TUNING.APPROACH_WAIT)
     go = now >= room.approachAt
    end
    if room.readyAt and now < room.readyAt then
					go = false
				end
				if go and Dungeon.Ready.waiting(inst, room, now) then
					go = false -- (its monsters' models are still being made on somebody's device: seconds at most, GateReady)
				end
				if go then
					if room.alt and not room.chose then
						chooseSide(inst, room, room.layout)
					end
					wake(inst, inst.at)
				end
			elseif room and room.state == "active" then
				-- (a fork a split party took both ways of: the other side is fought too, and the
				-- room isn't done till both sides are: GOING IN TOGETHER)
				G.stepFork(inst, room, now, dt)
				if stepActive(inst, room, now, dt) and not G.holdFork(inst, room, now) and not D.gotAway.holds(inst, room, now) then
					roomDone(inst, room, now)
				end
			end
		end
	end
	function D.step(now: number)
		if Red then
			part(Red.watch, now)
		end
		for id, inst in table.clone(instances) do
			if instances[id] == inst then
				if inst.tower then
					local ok, err = pcall(stepGates, now, { inst })
					if not ok then
						oops = oops or err
						D.tower.close(inst, "The floor could not stay open.")
					end
				else
					part(stepGates, now, { inst })
				end
			end
		end
		local why = oops
		oops = nil
		if why then
			error(why, 0)
		end
	end

	-- (what is under it all: server/HunterLive/Beneath)
	D.beneath = Dungeon.Beneath.install(D, {
		L = L, S = S, sim = sim, HW = HW, Battle = Battle, Monsters = Monsters, standing = standing, lifeOf = lifeOfPlayer, hpOf = hpOf, spawnInto = spawnInto,
		fxTo = fxTo, nameOf = nameOf, telegraph = telegraph, v3t = v3t, EXIT_AFTER = EXIT_AFTER,
		random = function(): number
			return math.random()
		end,
		playersAt = function(inst: any): { any }
			local out = {}
			for _, player in standing(inst) do
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if root then
					table.insert(out, { player = player, at = root.Position })
				end
			end
			return out
		end,
		stream = function(player: Player, at: Vector3)
			task.spawn(pcall, function()
				(player :: any):RequestStreamAroundAsync(at, 4)
			end)
		end,
	})
	-- (a class's own trial: what its halls ask, its keeper's guards, the crown)
	D.classTrial = require(script.Parent:WaitForChild("ClassTrial")).install({
		D = D, L = L, sessions = S.sessions, fxTo = fxTo, tell = tell, standing = standing, spawnInto = spawnInto, hpOf = hpOf, guardHit = guardHit, removeMonster = Npcs.removeMonster, npcs = Npcs, Monsters = Monsters,
	})
	-- (what makes a boss at S and above hard: it learns, a thing of its own, an attack of its own, a last tenth)
	D.rules = require(script.Parent:WaitForChild("BossRules")).install({
		L = L, classTrial = D.classTrial, ASK = require(script.Parent:WaitForChild("ClassTrial")).ASK, fxTo = fxTo, tell = tell, standing = standing, spawnInto = spawnInto, hpOf = hpOf, guardHit = guardHit,
		telegraph = telegraph, v3t = v3t, openBoss = D.openBoss, cunningOf = D.cunningOf, Cunning = D.Cunning,
		difficulties = function(): any
			return S.pack and S.pack.difficulties or sim.pack.difficulties
		end,
	})
	D.instances = instances
	D.tower = Tower.install({
		L = L, S = S, D = D, types = Builder and Builder.Types, byPlayer = byPlayer, wasWalking = wasWalking,
		create = create, place = place, putOutside = putOutside, destroy = destroy, tell = tell, standing = standing,
	})
	G.pass = require(script.Parent:WaitForChild("GatePass")).install({
		L = L, D = D, S = S, sim = sim, byPlayer = byPlayer, lifeOfPlayer = lifeOfPlayer, standing = standing, alliesUp = alliesUp,
		nameOf = nameOf, tell = tell, unmark = G.unmark, putOutside = putOutside,
	})
	D.seats = require(script.Parent:WaitForChild("GateSeats")).install({
		L = L, D = D, S = S, sim = sim, byPlayer = byPlayer, standing = standing, nameOf = nameOf, tell = tell, dress = G.dress, wasWalking = wasWalking, fall = D.fall,
	})
	D.roomDone = roomDone -- (the mod menu: server/AdminTools/Gates)
	D.gotAway = require(script.Parent:WaitForChild("GotAway")).install({
		D = D, L = L, S = S, sim = sim, HW = HW, Npcs = Npcs, Monsters = Monsters, Scaling = Scaling, BOSS_HP = BOSS_HP, BOSS_DMG = BOSS_DMG, spawnInto = spawnInto, standing = standing, hpOf = hpOf, tell = tell,
		fxTo = fxTo, cineTo = cineTo, v3t = v3t, hold = hold, lookAt = lookAt, insideTele = insideTele, lookFor = lookFor, chest = spawnChest, crystals = rewardCrystals,
	})
	D.folder = folder
	do
		local ok, res = pcall(function()
			return require(script.Parent:WaitForChild("RedForest")).install({
				L = L, D = D, S = S, sim = sim, HW = HW, Npcs = Npcs, Monsters = Monsters, Scaling = Scaling, instances = instances, byPlayer = byPlayer,
				standing = standing, hpOf = hpOf, tell = tell, fxTo = fxTo, cineTo = cineTo, telegraph = telegraph, v3t = v3t, finish = finish, spawnChest = spawnChest, rewardCrystals = rewardCrystals,
				dangerHp = dangerHp, dangerDmg = dangerDmg, tactics = TACTICS, unmark = G.unmark,
			})
		end)
		if ok then
			Red = res
			D.red = res -- (the mod menu: D.red.skip(inst, "last" | "elf" | "bear" | "blizzard" | "out"))
		else
			warn("[Dungeon] the red forest didn't load: " .. tostring(res))
		end
	end
	return D
end

return Dungeon
