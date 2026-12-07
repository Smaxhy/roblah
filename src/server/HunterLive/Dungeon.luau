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

	To clients (Remotes.HunterLive): { dungeon = view } on every change, { dungeon = false } when
	a player is back outside, and fx "door", "roomClear", "bossPhase", "telegraph", "telegraphEnd".
]]

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dungeon = {}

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
local CURVE_HP = { 1, 1.1, 1.3, 1.65, 2.2, 3.2 }
local CURVE_DMG = { 1, 1, 1.04, 1.12, 1.22, 1.36 }
-- elites: the most a hall holds (one more in a Red Gate or a Double Dungeon), the chance of each,
-- and the affixes a rank's elites can have (an S-rank elite has two)
local ELITES = { 0, 1, 1, 2, 2, 3 }
local ELITE_CHANCE = { 0, 0.55, 0.8, 0.75, 0.85, 0.9 }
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
local BOSS_HP = 9
local BOSS_DMG = 1.5
local BOSS_SCALE = 1.9
local BOSS_PHASES = { 2, 2, 3, 3, 4, 4 }
-- a mid-boss (B and up): a named elite of the place (Bosses.luau mid_<theme>), half a boss
local MID_HP = 4.5
local MID_DMG = 1.3
local MID_SCALE = 1.55
-- how long the camera has a boss (and a mid-boss) to itself when its room wakes: its pack and it
-- are inert and can't be hurt until it's over (the client's cutscene can be skipped; this can't)
local HOLD_BOSS, HOLD_MID = 3.5, 2.5
Dungeon.HOLD_BOSS, Dungeon.HOLD_MID = HOLD_BOSS, HOLD_MID
Dungeon.TUNING = {
	PACK = PACK, PACK_STORY = PACK_STORY, WAVES = WAVES, CURVE_HP = CURVE_HP, CURVE_DMG = CURVE_DMG, ELITES = ELITES,
	ELITE_CHANCE = ELITE_CHANCE, AFFIXES = AFFIXES, SUPPORT = SUPPORT, TACTICS = TACTICS, BREATH = BREATH,
	BOSS_HP = BOSS_HP, BOSS_DMG = BOSS_DMG, BOSS_PHASES = BOSS_PHASES, MID_HP = MID_HP, MID_DMG = MID_DMG, POTIONS = POTIONS,
}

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
	local S, sim, HW, Npcs = L.S, L.sim, L.HW, L.Npcs
	local Engine = S.Engine
	local Battle = Engine.Battle
	local Monsters = Npcs.Monsters
	local D = {}
	local instances: { [number]: any } = {}
	local byPlayer: { [Player]: any } = {}
	local serial = 0
	local teleId = 0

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
		Looks = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Looks"))
	end)
	local ALLY_HP = { 160, 260, 420, 700, 1100, 2000 }
	local MAX_ALLIES = 4
	local function lookFor(a: any): any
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
			local ok, r = pcall(Npcs.responder, "hunter", at, at + entry.LookVector * 20, lookFor(a))
			if ok and r then
				local rank = math.clamp(tonumber(a.rank) or 1, 1, 6)
				r.fighter = true
				r.dungeon = inst.id
				r.ally = a
				r.rank = rank
				r.hum.MaxHealth = ALLY_HP[rank]
				r.hum.Health = ALLY_HP[rank] * math.clamp((tonumber(a.hp) or 1) / math.max(1, tonumber(a.maxHp) or 1), 0.1, 1)
				-- (what the HUD is told: kept here, so a body that is gone can still be described)
				r.hpNow, r.maxNow = r.hum.Health, r.hum.MaxHealth
				r.model.Name = tostring(a.name or "Hunter")
				r.model:SetAttribute("Ally", tostring(a.name or "Hunter"))
				r.model:SetAttribute("Rank", rank)
				r.model:SetAttribute("Class", a.class)
				r.slot = side
				table.insert(inst.allies, r)
			end
		end
	end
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
			if alive then
				local host = inst.host
				local hroot = host and host.Character and host.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local root = r.model.PrimaryPart
				if hroot and root then
					local far = (hroot.Position - root.Position).Magnitude
					r.follow = if far > 14 then hroot.Position + hroot.CFrame.RightVector * (r.slot or 4) - hroot.CFrame.LookVector * 4 else nil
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
	D.allyHp = ALLY_HP

	-- which monster stands for each boss, and how big (Games/<pack>/BossScenes, when there is one)
	local BossScenes: any = nil
	do
		local ok, m = pcall(function()
			local games = ReplicatedStorage:WaitForChild("LifeSim"):FindFirstChild("Games")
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
		return inst.story and storyDefs[inst.story]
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
		BossLooks = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):FindFirstChild("BossLooks"))
	end)
	local function dressBoss(model: Model, bossId: string?, rank: number?, mid: boolean)
		if BossLooks and bossId then
			pcall(BossLooks.apply, model, bossId, { rank = rank, mid = mid })
		end
	end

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
		local room = inst.rooms[inst.at]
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
			boss = { name = inst.boss.name, title = inst.boss.title, hp = math.max(0, math.floor(hpOf(inst.boss.m))), maxHp = inst.boss.maxHp or 1, phase = inst.boss.phase, phases = inst.boss.phases, mid = inst.boss.mid or nil }
		end
		local objective = "Clear the room"
		local timer = nil
		if room and room.state == "active" then
			-- what this room asks of you
			if room.event == "collapse" and room.collapseAt then
				timer = math.max(0, math.floor(room.collapseAt - os.clock()))
				objective = string.format("The roof is coming down: get through (%ds)", timer)
			elseif room.event == "gauntlet" and room.runAt then
				timer = math.max(0, math.floor(room.runAt - os.clock()))
				objective = string.format("Run! Reach the far end before it sweeps (%ds)", timer)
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
		end
		if inst.state == "enter" then
			objective = "Go in"
		elseif inst.state == "cleared" then
			objective = if inst.at < #inst.rooms then "The way is open: go on" else "Cleared"
		elseif inst.state == "boss" then
			objective = "Bring down " .. (inst.boss and inst.boss.name or "the boss")
		elseif inst.state == "won" then
			objective = "The Gate is cleared. Take what's here, and leave by the way you came in."
		elseif inst.state == "lost" then
			objective = "The raid is lost."
		end
		local w = player and L.walking[player]
		return {
			id = inst.id,
			state = inst.state,
			title = inst.title,
			rank = inst.rank,
			kind = inst.kind,
			theme = inst.theme,
			-- (count is the rooms of the Gate as walked, the boss room included: a long raid's halls
			-- are more than its card's stages)
			room = if room then {
				index = inst.at, count = #inst.rooms, kind = room.kind, name = room.name, left = left, total = total,
				wave = if room.waves and #room.waves > 1 then (room.wave or 1) else nil, waves = if room.waves and #room.waves > 1 then #room.waves else nil,
				event = room.event, mid = room.mid, timer = timer,
			} else nil,
			place = inst.place,
			objective = objective,
			boss = boss,
			potions = if w then (w.potions or 0) else nil,
			party = (function()
				local list = nil
				for _, r in inst.allies or {} do
					local a = r.ally
					if a then
						list = list or {}
						table.insert(list, { name = a.name, rank = a.rank, class = a.class, hp = if a.down then 0 else math.max(0, math.floor(r.hpNow or 0)), maxHp = math.floor(r.maxNow or 1), down = a.down == true or nil, npc = true })
					end
				end
				return list
			end)(),
			summary = if inst.done then { kills = inst.kills, seconds = math.floor((inst.endedAt or os.clock()) - inst.startedAt), dealt = math.floor(inst.dealt), taken = math.floor(inst.taken) } else nil,
		}
	end

	local function tell(inst: any)
		for player in inst.players do
			if player.Parent then
				L.event:FireClient(player, { dungeon = viewOf(inst, player) })
			end
		end
	end
	local function fxTo(inst: any, kind: string, data: any)
		data.fx = kind
		for player in inst.players do
			if player.Parent then
				L.event:FireClient(player, data)
			end
		end
	end
	D.fxTo = fxTo

	-- a player's life, whether or not it is still alive (the end of a raid can be its end)
	local function lifeOfPlayer(player: Player): any
		local session = S.sessions[player]
		return session and session.profile and session.profile.Data and session.profile.Data.life, session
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
	local function cineTo(inst: any, data: any)
		data.fx = "cine"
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
	-- the life's raid follows its Hunter: the card stage the room stands for (a hall, or the boss
	-- room), so what it records at the end (whose cause, whose name) is where they were
	local function syncStage(inst: any, room: any)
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
		local ok, m = pcall(function()
			return if kind then Npcs.spawnMonster(inst.rank, at, inst.incident, kind, true) else Npcs.spawnMonster(inst.rank, at, inst.incident)
		end)
		if not ok or not m then
			return nil
		end
		m.dungeon = inst.id
		m.home = at
		m.leash = { center = room.layout.center, size = room.layout.size }
		m.obstacles = room.layout.obstacles
		m.ledge = room.layout.ledge
		m.guard = guardHit
		m.wave = (o and o.wave) or 1
		if o and o.summoned then
			m.summoned = true
		end
		if inst.raid then
			local hp = m.hum.MaxHealth * CURVE_HP[inst.rank]
			m.hum.MaxHealth = hp
			m.hum.Health = hp
			m.def.dmg *= CURVE_DMG[inst.rank]
			m.tactics = TACTICS[inst.rank]
			m.def.aggro = (m.def.aggro or 90) * m.tactics.aggro
		end
		m.lastHp = m.hum.Health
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
		local kinds = inst.kinds or {}
		if type(sroom) == "table" and type(sroom.kinds) == "table" and #sroom.kinds > 0 then
			for i = 1, n do
				out[i] = if sroom.kinds[2] and i % 4 == 0 then sroom.kinds[2] else sroom.kinds[1]
			end
			return out
		end
		if not inst.raid then
			local first = if #kinds > 0 then kinds[((inst.id + room.index * 3) % #kinds) + 1] else nil
			local second = if #kinds > 1 then kinds[((inst.id + room.index * 3 + 1) % #kinds) + 1] else nil
			for i = 1, n do
				out[i] = if second and i % 4 == 0 then second else first
			end
			return out
		end
		local fighters, support = {}, {}
		for _, k in kinds do
			local d = Monsters.DEFS[k]
			if d and SUPPORT_BEH[d.beh] then
				table.insert(support, k)
			else
				table.insert(fighters, k)
			end
		end
		if #fighters == 0 then
			fighters = support
		end
		local base = inst.id + room.index * 3 + salt
		local first = if #fighters > 0 then fighters[(base % #fighters) + 1] else nil
		local second = if #fighters > 1 then fighters[((base + 1) % #fighters) + 1] else nil
		local share = SUPPORT[inst.rank]
		local every = if share > 0 and #support > 0 then math.max(2, math.floor(1 / share + 0.5)) else nil
		local s = 0
		for i = 1, n do
			if every and i % every == 0 then
				s += 1
				out[i] = support[((base + s) % #support) + 1]
			elseif second and i % 4 == 0 then
				out[i] = second
			else
				out[i] = first
			end
		end
		return out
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
		if room.kind == "boss" or inst.kind == "break" or inst.rank < 2 then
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
		local want = ELITES[inst.rank] + (if sealed then 1 else 0)
		local list = AFFIXES[inst.rank]
		local made = 0
		for k = 1, want do
			local roll = ((inst.id * 13 + room.index * 7 + k * 31) % 100) / 100
			if (sealed and k == 1) or roll < ELITE_CHANCE[inst.rank] then
				local m = pool[((inst.id + room.index * 5 + k * 3) % #pool) + 1]
				if m and not m.elite then
					local i = (inst.id * 3 + room.index + k * 5) % #list
					local second = if inst.rank >= 6 then list[((i + 3) % #list) + 1] else nil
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
			return
		end
		local order = {}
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
			local pick = math.min(#list, math.max(count, math.floor(#list * 0.4)))
			for i = 1, count do
				order[i] = list[math.clamp(math.floor((i - 0.5) * pick / count) + 1, 1, #list)]
			end
		end
		local kinds = packOf(inst, room, count, w * 7)
		local high = room.layout.highSpawns or {}
		local h = 0
		for i = 1, math.min(count, #order) do
			local at = order[i]
			local d = kinds[i] and Monsters.DEFS[kinds[i]]
			if w == 1 and d and SUPPORT_BEH[d.beh] and h < #high then
				h += 1
				at = high[h]
			end
			spawnInto(inst, room, at, kinds[i], { wave = w })
		end
		room.wave = w
		room.waveSize = count
		if w == 1 then
			pickElites(inst, room)
		else
			local c = room.layout.center
			fxTo(inst, "wave", { room = room.index, wave = w, waves = #room.waves, at = v3t(c) })
			fxTo(inst, "story", { who = "", line = if w >= 3 then "And still more of them!" else "More of them pour in!", tone = "danger" })
		end
	end

	-- the camera has the boss for a moment: it and its pack are inert and can't be hurt (a
	-- ForceField no blow gets through, and its guard says so too), and its first move waits
	local function hold(inst: any, room: any, secs: number)
		local untilT = os.clock() + secs
		for _, m in room.monsters or {} do
			m.inertUntil = untilT
			m.busyUntil = math.max(m.busyUntil or 0, untilT)
			m.cool = math.max(m.cool or 0, untilT + 0.4)
			pcall(function()
				local ff = Instance.new("ForceField")
				ff.Name = "Intro"
				ff.Visible = false
				ff.Parent = m.model
			end)
		end
		room.holdUntil = untilT
		if inst.boss then
			inst.boss.nextPattern = untilT + 2
		end
	end
	local function release(room: any)
		room.holdUntil = nil
		for _, m in room.monsters or {} do
			m.inertUntil = nil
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

	-- A MID-BOSS (B and up, half way down a raid): a named elite of the place (Bosses.luau's
	-- mid_<theme>: its name, its title, its monster), half a boss, with a smaller pack and its
	-- own short introduction
	local function spawnMid(inst: any, room: any)
		local bosses = S.Content and S.Content.bosses
		local def = bosses and ((room.champion and bosses[room.champion]) or bosses["mid_" .. tostring(inst.theme)]) or nil
		local kind = midKind(inst, def)
		local at = room.layout.midSpot or room.layout.center
		local m = spawnInto(inst, room, at, kind)
		if not m then
			return
		end
		local players = playersIn(inst)
		local curve = if inst.raid then CURVE_HP[inst.rank] else 1
		local kindHp = m.hum.MaxHealth / curve
		local floorHp = (Monsters.RANK_HP and Monsters.RANK_HP[inst.rank] or kindHp) * 1.4
		local hp = math.max(kindHp, floorHp) * curve * MID_HP * (1 + 0.5 * (players - 1))
		m.hum.MaxHealth = hp
		m.hum.Health = hp
		local floorDmg = (Monsters.RANK_DMG and Monsters.RANK_DMG[inst.rank] or m.def.dmg) * 1.2 * (if inst.raid then CURVE_DMG[inst.rank] else 1)
		m.def.dmg = math.max(m.def.dmg, floorDmg) * MID_DMG
		m.def.reach = (m.def.reach or 6) * 1.3
		m.mid = true
		local scale = (def and tonumber(def.scale)) or MID_SCALE
		pcall(function()
			m.model:ScaleTo(scale)
		end)
		dressBoss(m.model, room.champion or ("mid_" .. tostring(inst.theme)), inst.rank, true) -- [BossLooks hook]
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
		inst.boss = { m = m, def = def, name = name, title = title, phase = 1, phases = 2, nextPattern = os.clock() + 5, maxHp = math.floor(hp), mid = true, room = room.index, kind = kind }
		hold(inst, room, HOLD_MID)
		local root = m.model.PrimaryPart
		cineTo(inst, { kind = "midBoss", at = v3t(if root then root.Position else at), look = lookAt(room), title = name, sub = title, rank = inst.rank, monster = kind, scale = scale, hold = HOLD_MID, red = inst.kind == "red" or nil })
	end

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
		local m = spawnInto(inst, room, at, kind)
		if not m then
			return
		end
		local players = playersIn(inst)
		m.boss = true
		local hp = m.hum.MaxHealth * BOSS_HP * (1 + 0.6 * (players - 1))
		m.hum.MaxHealth = hp
		m.hum.Health = hp
		m.def.dmg *= BOSS_DMG
		m.def.reach = (m.def.reach or 6) * 1.5
		pcall(function()
			m.model:ScaleTo(scale)
		end)
		dressBoss(m.model, room.bossId, inst.rank, false) -- [BossLooks hook]
		local name = (story and story.bossName) or (def and def.name) or "The boss"
		local title = (story and story.bossTitle) or (def and def.title)
		m.model:SetAttribute("Boss", true)
		m.model:SetAttribute("Kind", kind)
		m.model:SetAttribute("BossName", name)
		local phases = math.max(2, 1 + #((def and def.phases) or {}))
		if inst.raid then
			phases = math.max(phases, BOSS_PHASES[inst.rank])
		end
		inst.boss = { m = m, def = def, name = name, title = title, phase = 1, phases = phases, nextPattern = os.clock() + 6, maxHp = math.floor(m.hum.MaxHealth), room = room.index, kind = kind }
		hold(inst, room, HOLD_BOSS)
		local root = m.model.PrimaryPart
		cineTo(inst, { kind = "bossIntro", at = v3t(if root then root.Position else at), look = lookAt(room), title = name, sub = title, rank = inst.rank, monster = kind, scale = scale, hold = HOLD_BOSS, red = inst.kind == "red" or nil })
	end

	-- a room's monsters come out
	local function wake(inst: any, index: number)
		local room = inst.rooms[index]
		if not room or room.state ~= "wait" then
			return
		end
		room.state = "active"
		room.wokeAt = os.clock()
		inst.at = index
		syncStage(inst, room)
		room.monsters = {}
		room.total = 0
		local players = playersIn(inst)
		local story = storyOf(inst)
		local sroom = story and story.rooms and story.rooms[index]
		local spawns = room.layout.spawns or {}
		local n = math.min(#spawns, (if inst.raid then PACK else PACK_STORY)[inst.rank] + 2 * (players - 1))
		if room.kind == "boss" then
			n = math.max(2, math.floor(n * 0.4))
		end
		if type(sroom) == "table" and tonumber(sroom.count) then
			n = math.clamp(math.floor(tonumber(sroom.count) :: number), 1, math.max(1, #spawns))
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
			elseif ev == "vault" or ev == "rest" then
				room.waves = {}
			else
				for k = 2, #WAVES[inst.rank] do
					table.insert(room.waves, math.max(2, math.floor(n * WAVES[inst.rank][k] + 0.5)))
				end
			end
		end
		if room.event == "surge" then
			room.surge = true
		end
		if room.waves[1] and room.event ~= "ambush" then
			startWave(inst, room, 1, room.waves[1])
		end
		setTraps(inst, room)
		startEvent(inst, room)
		if room.mid then
			spawnMid(inst, room)
		end
		if room.kind == "boss" and room.bossId then
			spawnBoss(inst, room)
			inst.state = "boss"
		else
			inst.state = "fight"
		end
		tell(inst)
		if story and story.beats then
			sayLines(inst, if room.kind == "boss" and story.beats.boss then story.beats.boss else story.beats.room and story.beats.room[index])
		end
	end

	-- a blow that is coming: marked on the floor, then it lands on whoever is still in it
	local function telegraph(inst: any, shape: string, at: Vector3, opts: any, after: number, dmg: number, m: any)
		teleId += 1
		local id = teleId
		local msg = { id = id, shape = shape, at = { at.X, at.Y, at.Z }, time = after, source = opts.source or "boss", radius = opts.radius, length = opts.length, width = opts.width, angle = opts.angle, inner = opts.inner }
		if opts.dir then
			msg.dir = { opts.dir.X, opts.dir.Y, opts.dir.Z }
		end
		fxTo(inst, "telegraph", msg)
		task.delay(after, function()
			if inst.done or not instances[inst.id] or (m and hpOf(m) <= 0) then
				fxTo(inst, "telegraphEnd", { id = id, hit = false })
				return
			end
			local hitAny = false
			for _, player in standing(inst) do
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root then
					local off = Vector3.new(root.Position.X - at.X, 0, root.Position.Z - at.Z)
					local inside = false
					if shape == "circle" then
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
					if inside then
						hitAny = true
						local took = L.strikePlayer(m, player, dmg)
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
			fxTo(inst, "telegraphEnd", { id = id, hit = hitAny })
		end)
	end
	D.telegraph = telegraph

	-- the boss's own blows, beyond what its kind does: marked ground, one pattern at a time
	local function bossPattern(inst: any, now: number)
		local boss = inst.boss
		local m = boss.m
		local root = m.model.PrimaryPart
		local targets = standing(inst)
		if not root or #targets == 0 then
			return
		end
		local target = targets[math.random(1, #targets)]
		local troot = target.Character and target.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not troot then
			return
		end
		local base = m.def.dmg
		local floorY = inst.rooms[inst.at].layout.floorY
		local here = Vector3.new(root.Position.X, floorY, root.Position.Z)
		local there = Vector3.new(troot.Position.X, floorY, troot.Position.Z)
		local dir = there - here
		dir = if dir.Magnitude > 0.5 then dir.Unit else Vector3.new(0, 0, -1)
		local phase = boss.phase
		local rank = inst.rank
		-- what it can do grows with its phases: three moves at first, then more, then all of them;
		-- a walked raid's boss has more of them the higher the rank (BOSS_MOVES). A mid-boss knows
		-- the plain ones.
		local pool = { "slam", "charge", "sweep", "cross" }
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
				if inst.raid and rank >= 4 then
					table.insert(pool, "chase")
				end
			end
			if phase >= 3 then
				table.insert(pool, "light")
				table.insert(pool, "spin")
				if inst.raid and rank >= 5 then
					table.insert(pool, "nova")
					table.insert(pool, "lattice")
				end
			end
			if phase >= 4 and inst.raid and rank >= 6 then
				table.insert(pool, "meteor")
			end
		end
		local pick = pool[math.random(1, #pool)]
		-- (never the same move twice running)
		if pick == boss.lastMove then
			pick = pool[(table.find(pool, pick) :: number % #pool) + 1]
		end
		boss.lastMove = pick
		boss.moves = boss.moves or {}
		boss.moves[pick] = (boss.moves[pick] or 0) + 1
		local wait = math.max(0.7, 1.25 - 0.12 * phase)
		local big = false
		local function perp(v: Vector3): Vector3
			return Vector3.new(-v.Z, 0, v.X)
		end
		local layout = inst.rooms[inst.at].layout
		if pick == "chase" then
			-- three slams that follow you: keep moving
			for k = 0, 2 do
				task.delay(k * 0.6, function()
					if inst.done or hpOf(m) <= 0 then
						return
					end
					local r = target.Character and target.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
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
			-- a charge down a line
			telegraph(inst, "line", here, { dir = dir, length = 70, width = 12 }, wait, base * 1.6, m)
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
			local n = math.clamp(2 + phase - alive, 0, 4)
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
		-- after a big move it's open for a moment: the time to hit it
		if big then
			task.delay(wait * 1.4, function()
				if not inst.done and hpOf(m) > 0 then
					m.exposedUntil, m.exposeMult = os.clock() + 2, math.max(m.exposeMult or 1, 1.35)
					local r = m.model.PrimaryPart
					if r then
						fxTo(inst, "bossOpen", { at = { r.Position.X, r.Position.Y, r.Position.Z }, time = 2 })
					end
				end
			end)
		end
		-- (and the next one: quicker in each phase, quicker still at A and S; a mid-boss, slower)
		local gap = math.max(3.2, 7 - phase * 1.2) + math.random() * 1.5
		if inst.raid and not boss.mid then
			gap *= ({ 1, 1, 0.97, 0.93, 0.88, 0.82 })[rank]
		elseif boss.mid then
			gap *= 1.15
		end
		boss.nextPattern = now + gap
	end

	local function rewardCrystals(inst: any, at: Vector3, n: number, floorY: number)
		if L.dropCrystal then
			for i = 1, n do
				local ang = i / n * math.pi * 2
				L.dropCrystal(at + Vector3.new(math.cos(ang) * 6, 0, math.sin(ang) * 6), inst.rank, floorY)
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
				local size = 7 + (m.def.size or 1) * 5
				local p = Instance.new("Part")
				p.Name = "Bubble"
				p.Shape = Enum.PartType.Ball
				p.Size = Vector3.new(size, size, size)
				p.Material = Enum.Material.ForceField
				p.Color = AFFIX.shielded.color
				p.Transparency = 0.3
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
		m.hum.MaxHealth *= 3
		m.hum.Health = m.hum.MaxHealth
		m.def.dmg *= 1.4
		local now = os.clock()
		for _, af in m.affixes do
			if af == "armored" then
				m.armor = 0.4
			elseif af == "swift" then
				m.swift = true
				m.hum.WalkSpeed *= 1.35
				m.def.speed = (m.def.speed or m.hum.WalkSpeed) * 1.35
			elseif af == "vampiric" then
				m.vampiric = 0.06
			elseif af == "regenerating" then
				m.regenerating = true
				m.model:SetAttribute("Regenerating", true)
			elseif af == "berserk" then
				m.berserk = true
				m.berserkCd = m.def.cd or 1.1
				m.berserkSpeed = m.hum.WalkSpeed
				m.berserkSet = m.hum.WalkSpeed
			elseif af == "summoner" then
				m.summoner = true
				m.summonAt = now + 4
			end
		end
		pcall(function()
			m.model:ScaleTo(1.25)
		end)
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
				m.hum.Health = math.min(max, m.hum.Health + max * 0.025 * dt)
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
	local function trapDmg(inst: any): number
		return TRAP_DMG[math.clamp(inst.rank, 1, 6)] * (if inst.raid then CURVE_DMG[inst.rank] else 1)
	end
	setTraps = function(inst: any, room: any)
		if room.kind == "boss" or inst.kind == "break" or room.event == "rest" or room.event == "corridor" or room.event == "gauntlet" then
			return
		end
		local spawns = room.layout.spawns or {}
		local n = if inst.rank >= 3 then 2 else 1
		if inst.raid and inst.rank >= 5 then
			n = 3
		end
		room.traps = {}
		for i = 1, n do
			local at = spawns[((inst.id * 7 + room.index * 5 + i * 3) % math.max(1, #spawns)) + 1]
			if at then
				table.insert(room.traps, { at = at, radius = 6, every = 6.5 + i * 1.3, nextT = os.clock() + 3 + i * 1.7 })
			end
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
	startEvent = function(inst: any, room: any)
		local ev = room.event
		if not ev or not inst.raid then
			return
		end
		local now = os.clock()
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
					h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * 0.4)
				end
				local w = L.walking[player]
				if w and (w.potions or 0) < POTIONS then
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
				local who = { name = RESCUED[k], key = "rescued:" .. inst.id .. ":" .. room.index, class = CLASSES[(inst.id + room.index) % #CLASSES + 1], rank = inst.rank }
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
					fxTo(inst, "story", { who = who.name, line = "Over here! Get rid of them and get me out of this!", tone = "party" })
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
		local function rocks(n: number, radius: number, after: number, mult: number)
			local k = 0
			for _, p in here do
				if inRoom(p) and k < n then
					k += 1
					local j = Vector3.new(math.random(-6, 6), 0, math.random(-6, 6))
					telegraph(inst, "circle", Vector3.new(p.X, floorY, p.Z) + j, { radius = radius, source = "hazard", status = "stun" }, after, dmg * mult, nil)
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
	-- the road, sometimes a weapon (a boss's chest, often).
	local CHEST_PAY = { 1, 2, 4, 8, 16, 40 }
	local function spawnChest(inst: any, at: Vector3, floorY: number, big: boolean)
		local model = Instance.new("Model")
		model.Name = if big then "BossChest" else "Chest"
		local s = if big then 1.6 else 1
		local base = Vector3.new(at.X, floorY, at.Z)
		local function part(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material): BasePart
			local p = Instance.new("Part")
			p.Name = name
			p.Anchored = true
			p.Size = size * s
			p.CFrame = cf
			p.Color = color
			p.Material = material
			p.TopSurface = Enum.SurfaceType.Smooth
			p.BottomSurface = Enum.SurfaceType.Smooth
			p.Parent = model
			return p
		end
		local wood = Color3.fromRGB(110, 70, 42)
		local metal = if big then Color3.fromRGB(214, 172, 70) else Color3.fromRGB(120, 124, 132)
		local body = part("Body", Vector3.new(4, 2.2, 2.6), CFrame.new(base + Vector3.new(0, 1.1 * s, 0)), wood, Enum.Material.Wood)
		model.PrimaryPart = body
		local lid = part("Lid", Vector3.new(4.1, 0.9, 2.7), CFrame.new(base + Vector3.new(0, 2.65 * s, 0)), wood:Lerp(Color3.new(0, 0, 0), 0.1), Enum.Material.Wood)
		for _, x in { -1.4, 0, 1.4 } do
			part("Band", Vector3.new(0.3, 3.2, 2.8), CFrame.new(base + Vector3.new(x * s, 1.6 * s, 0)), metal, Enum.Material.Metal).CanCollide = false
		end
		part("Lock", Vector3.new(0.6, 0.7, 0.3), CFrame.new(base + Vector3.new(0, 2.1 * s, 1.4 * s)), metal, Enum.Material.Metal).CanCollide = false
		local glow = part("Glow", Vector3.new(3.6, 0.2, 2.2), CFrame.new(base + Vector3.new(0, 2.25 * s, 0)), if big then Color3.fromRGB(255, 210, 120) else Color3.fromRGB(140, 200, 255), Enum.Material.Neon)
		glow.CanCollide = false
		glow.Transparency = 0.35
		local light = Instance.new("PointLight")
		light.Color = glow.Color
		light.Range = if big then 16 else 10
		light.Brightness = 1.4
		light.Parent = glow
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Open"
		prompt.ObjectText = if big then "The boss's hoard" else "A chest"
		prompt.HoldDuration = 0.6
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = body
		model:SetAttribute("Chest", if big then "boss" else "room")
		model.Parent = folder
		local chest = { model = model, opened = {}, big = big, body = body, lid = lid, scale = s, inst = inst }
		inst.chests = inst.chests or {}
		table.insert(inst.chests, chest)
		prompt.Triggered:Connect(function(player: Player)
			D.openChest(chest, player)
		end)
		return chest
	end
	D.spawnChest = spawnChest
	-- a Hunter opens a chest (each once): money, sometimes a weapon, sometimes a potion
	function D.openChest(chest: any, player: Player): boolean
		local inst = chest.inst
		local big = chest.big
		if byPlayer[player] ~= inst or chest.opened[player] then
			return false
		end
		chest.opened[player] = true
		local session = S.sessions[player]
		local life = session and L.lifeOf(session)
		if not life then
			return false
		end
		local w = L.walking[player]
		local report = sim.newReport and sim.newReport() or { entries = {} }
		local pay = CHEST_PAY[math.clamp(inst.rank, 1, 6)] * (if big then 3 else 1)
		local result: any = { money = pay, log = if big then string.format("You opened the boss's hoard: %d million won in mana stones.", pay) else string.format("You found a chest in the Gate: %d million won in mana stones.", pay) }
		if math.random() < (if big then 0.55 else 0.12) then
			result.loot = { rank = inst.rank, chance = 1 }
			result.log ..= " And a weapon."
		end
		sim:applyResult(life, result, report)
		if L.onChest then
			pcall(L.onChest, player, session)
		end
		local gotPotion = false
		if w and not inst.done and (w.potions or 0) < 3 and math.random() < (if big then 1 else 0.35) then
			w.potions = (w.potions or 0) + 1
			gotPotion = true
			if player.Character then
				player.Character:SetAttribute("Potions", w.potions)
			end
		end
		local res = S.lifeResponse(session, report)
		if gotPotion then
			res.toast = "A potion, too."
		end
		S.pushTo(player, res)
		local p = chest.body.Position
		fxTo(inst, "chest", { player = player.UserId, big = big or nil, at = { p.X, p.Y, p.Z }, pay = pay, weapon = result.loot ~= nil or nil, potion = gotPotion or nil })
		-- (the lid swings back for whoever looks)
		if not chest.lidOpen then
			chest.lidOpen = true
			local sc = chest.scale
			pcall(function()
				chest.lid.CFrame = chest.lid.CFrame * CFrame.new(0, 0.6 * sc, -1.2 * sc) * CFrame.Angles(math.rad(-70), 0, 0)
			end)
		end
		tell(inst)
		return true
	end

	-- the end: what the raid gives or costs lands on every life in it (Engine/Battle.finish)
	local function finish(inst: any, outcome: string)
		if inst.done then
			return
		end
		-- (a SAFE Gate, the practice Gate: falling there is being pulled out, never the end)
		if outcome == "lost" and storyOf(inst) and storyOf(inst).safe then
			for player, st in inst.players do
				if st == "down" then
					inst.players[player] = "fled"
				end
			end
			inst.pulledOut = true
			outcome = "fled"
		end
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
		inst.done = true
		inst.state = outcome
		inst.endedAt = os.clock()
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
				local life = lifeOfPlayer(player)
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
				if life then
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
					end
					if st == "down" and outcome == "lost" and alone then
						-- nobody to carry them out
						local def = Battle.def(sim, b.boss)
						local report = sim.newReport()
						sim:applyResult(life, { [sim.vital] = -(max * 4), cause = (def and def.cause) or "Killed inside a Gate" }, report)
						inst.reports[tostring(life.id)] = report
					else
						life.stats[sim.vital] = math.max(1, math.floor(max * math.max(ratio, if st == "down" then 0.05 else 0.02)))
					end
				end
			end
			local reports = Battle.finish(sim, hostLife, lives, outcome, inst.reports)
			for player in inst.players do
				local life, session = lifeOfPlayer(player)
				if life and session and player.Parent then
					local res = S.lifeResponse(session, reports and reports[tostring(life.id)] or nil)
					res.battleDone = life.battleDone or { outcome = outcome }
					res.dungeonDone = { outcome = outcome }
					S.pushTo(player, res)
				end
			end
		end
		-- whatever is still alive in there goes with the Gate
		for _, room in inst.rooms do
			for _, m in room.monsters or {} do
				if hpOf(m) > 0 then
					m.hum.Health = 0
				end
			end
		end
		inst.closeAt = os.clock() + (if outcome == "won" then EXIT_AFTER else 6)
		endSurge(inst)
		-- the end as the camera sees it (the cinematics client): the boss room, cleared or lost
		if outcome == "won" or outcome == "lost" then
			local last = inst.rooms[#inst.rooms]
			local c = if last then last.layout.center else Vector3.zero
			cineTo(inst, { kind = if outcome == "won" then "gateCleared" else "gateFailed", at = v3t(c), title = inst.title, rank = inst.rank, red = inst.kind == "red" or nil })
		end
		tell(inst)
	end
	D.finish = finish

	-- back outside: to the city's streets if that is where they came from, else to their life
	local wasWalking: { [Player]: boolean } = {}
	local function putOutside(player: Player)
		byPlayer[player] = nil
		local session = S.sessions[player]
		local w = L.walking[player]
		if w then
			w.dungeon, w.potions = nil, nil
		end
		if player.Parent and session then
			local life = session.profile and session.profile.Data and session.profile.Data.life
			if wasWalking[player] and life and life.alive then
				task.spawn(pcall, function() player:RequestStreamAroundAsync(require(script.Parent:WaitForChild("Map")).spawns[1]) end) -- (streaming: the streets, as you come back to them)
				L.spawnCharacter(player, session)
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
		end
	end

	local function destroy(inst: any)
		instances[inst.id] = nil
		for _, room in inst.rooms do
			for _, m in room.monsters or {} do
				pcall(Npcs.removeMonster, m)
			end
		end
		for _, r in inst.allies or {} do
			pcall(Npcs.removeResponder, r)
		end
		inst.allies = {}
		-- (a Hunter still caged, the seals: they go with the Gate)
		for _, r in inst.extras or {} do
			pcall(Npcs.removeResponder, r)
		end
		inst.extras = {}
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
	local function create(player: Player, session: any, life: any): any?
		local b = life.battle
		if not b then
			return nil
		end
		serial += 1
		local stages = {}
		for _, st in b.stages or { { boss = b.boss, kind = (Battle.def(sim, b.boss) or {}).kind or "boss", name = b.name } } do
			table.insert(stages, { kind = st.kind or "boss", boss = st.boss, name = st.name })
		end
		local last = stages[#stages]
		local lastDef = Battle.def(sim, last.boss)
		local rank = rankOfDef(lastDef)
		local kind = if last.kind == "break" then "break" else "raid"
		local event = b.eventId and sim.eventsById[b.eventId]
		if event and string.match(event.id, "^hw_red_") then
			kind = "red"
		elseif event and string.match(event.id, "^hw_double_") then
			kind = "double" -- (a dungeon inside the dungeon: sealed too)
		end
		-- (far from the city and from each other: a long S-rank Gate runs 4,500 studs and more
		-- down -Z, and its widest rooms and sky take 600 across)
		local origin = Vector3.new(6000 + (serial % 8) * 900, -1600, 6000 + math.floor(serial / 8) % 4 * 5600)
		local spec = { rank = rank, seed = (tonumber(life.id) or 0) * 31 + serial * 7 + (b.turn or 0), origin = origin, parent = folder, stages = stages, red = kind == "red" }
		local story = b.story and storyDefs[b.story]
		-- THE PLACE: the kind of place the incident's Gate opened onto (Engine/HunterWorld picks one
		-- for every Gate: Games/BitLeveling/DungeonTypes), else the boss's own (BossScenes), else
		-- the Gate's kind and rank. A story or practice Gate is where its chapter says.
		local typeId = nil
		do
			local gw = life.gw
			local slot = gw and gw.byEvent and b.eventId and gw.byEvent[b.eventId]
			typeId = (slot and slot.inc and slot.inc.dungeon) or b.dungeon
		end
		local raid = story == nil and kind ~= "break"
		if Builder then
			pcall(function()
				spec.theme = (story and type(Builder.themes) == "table" and table.find(Builder.themes, story.theme) and story.theme) or Builder.themeFor({ boss = if last.kind == "boss" then last.boss else nil, kind = kind, rank = rank, dungeon = typeId })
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
		if raid and Builder and type(Builder.plan) == "function" then
			local ok, planned = pcall(Builder.plan, { rank = rank, kind = kind, seed = spec.seed, stages = stages, theme = spec.theme })
			if ok and type(planned) == "table" and #planned >= #stages then
				stages = planned
				spec.stages = stages
			end
		end
		local layout = nil
		if Builder then
			local ok, res = pcall(function()
				spec.theme = spec.theme or Builder.themeFor({ boss = if last.kind == "boss" then last.boss else nil, kind = kind, rank = rank })
				return Builder.build(spec)
			end)
			if ok and type(res) == "table" and res.rooms and #res.rooms == #stages then
				layout = res
			else
				warn("[Dungeon] the builder failed, using the plain rooms: " .. tostring(res))
			end
		end
		layout = layout or greybox(spec)
		local inst = {
			id = serial,
			incident = 900000 + serial,
			host = player,
			hostLife = life,
			rank = rank,
			kind = kind,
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
			inst.chestOdds = math.clamp(math.floor(80 / math.max(1, fights)), 12, 40)
		end
		b.physical = true
		b.checkpoint = nil
		-- (the codex's page on the place: opened by walking into one, LoreExtra lx_dg_<place>)
		if spec.theme and sim.unlockCodex then
			pcall(sim.unlockCodex, sim, life, { "lx_dg_" .. tostring(spec.theme) })
		end
		instances[inst.id] = inst
		portal(inst)
		return inst
	end

	local function place(player: Player, session: any, inst: any)
		local life = L.lifeOf(session)
		pcall(function() player:RequestStreamAroundAsync(inst.layout.entry.Position, 3) end) -- (streaming: the dungeon is there before you are)
		local ch = L.spawnCharacter(player, session, inst.layout.entry)
		local w = L.walking[player]
		if w then
			w.potions = POTIONS
			w.dungeon = inst.id
		end
		if ch then
			ch:SetAttribute("Dungeon", inst.id)
			ch:SetAttribute("Potions", POTIONS)
			-- the life's own Health, as a share of the body it has here
			local h = ch:FindFirstChildOfClass("Humanoid")
			if h and life then
				local ratio = math.clamp((life.stats[sim.vital] or 0) / math.max(1, sim:maxHealthOf(life)), 0.15, 1)
				h.Health = h.MaxHealth * ratio
			end
		end
		inst.players[player] = "in"
		byPlayer[player] = inst
		L.event:FireClient(player, { walk = true })
		-- the way in, as the camera sees it: from the entry, toward the first room
		do
			local e = inst.layout.entry.Position
			local first = inst.rooms[1] and inst.rooms[1].layout
			local toward = if first then first.center + Vector3.new(0, 6, 0) else e + Vector3.new(0, 0, -40)
			L.event:FireClient(player, { fx = "cine", kind = "gateEnter", at = v3t(e), look = v3t(toward), title = inst.title, sub = inst.place, rank = inst.rank, red = inst.kind == "red" or nil })
		end
		-- (the host's raid party comes in behind them)
		if player == inst.host then
			bringAllies(inst)
			-- (a story Gate: what's said on the way in)
			local st = storyOf(inst)
			if st and st.beats and not inst.enterSaid then
				inst.enterSaid = true
				sayLines(inst, st.beats.enter)
			end
		end
		tell(inst)
	end

	function D.of(player: Player): any
		return byPlayer[player]
	end

	-- the life has gone into a Gate: its own dungeon, or the one of the friend it joined
	function D.enter(player: Player, session: any): boolean
		local life = L.lifeOf(session)
		if not life or not life.alive then
			return false
		end
		local old = byPlayer[player]
		local was: boolean? = nil
		if old then
			if not old.done then
				return true
			end
			-- still standing in a Gate that is over: they leave it for the next one
			was = wasWalking[player]
			old.players[player] = nil
			byPlayer[player] = nil
			if next(old.players) == nil then
				destroy(old)
			end
		end
		local inst = nil
		if life.battle then
			for _, i in instances do
				if i.hostLife == life and not i.done then
					inst = i
				end
			end
			inst = inst or create(player, session, life)
		elseif life.battleWith then
			for _, i in instances do
				if tostring(i.hostLife.id) == life.battleWith and not i.done then
					inst = i
				end
			end
		end
		if not inst then
			return false
		end
		wasWalking[player] = if was ~= nil then was else L.walking[player] ~= nil
		place(player, session, inst)
		return true
	end

	-- pulling out: the way you came in
	function D.leave(player: Player)
		local inst = byPlayer[player]
		if not inst then
			return
		end
		if inst.done then
			-- (the Gate is cleared, or lost: just going home)
			inst.players[player] = nil
			putOutside(player)
			local anyone = false
			for _ in inst.players do
				anyone = true
			end
			if not anyone then
				destroy(inst)
			end
			return
		end
		-- a Red Gate has sealed behind them: the only way out is through
		if inst.kind == "red" or inst.kind == "double" then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			L.event:FireClient(player, { fx = "story", who = "", line = if inst.kind == "double" then "The door you came through has closed. It doesn't open from this side." else "The Gate has sealed behind you. The only way out is through its boss.", tone = "danger" })
			if root then
				L.event:FireClient(player, { fx = "sealed", at = { root.Position.X, root.Position.Y, root.Position.Z } })
			end
			return
		end
		inst.players[player] = "fled"
		local life = lifeOfPlayer(player)
		if #standing(inst) == 0 then
			finish(inst, if life == inst.hostLife or true then "fled" else "lost")
		else
			-- (the others fight on; this one's part ends when the raid does)
			tell(inst)
		end
		putOutside(player)
		inst.players[player] = "fled"
	end

	-- their character fell in there
	function D.onDown(player: Player): boolean
		local inst = byPlayer[player]
		if not inst then
			return false
		end
		if inst.done then
			return true
		end
		inst.players[player] = "down"
		if #standing(inst) == 0 then
			finish(inst, "lost")
		else
			tell(inst)
		end
		return true
	end

	-- a potion: two a dungeon
	function D.potion(player: Player): boolean
		local inst = byPlayer[player]
		local w = L.walking[player]
		local ch = player.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		if not inst or not w or not h or h.Health <= 0 or (w.potions or 0) <= 0 or h.Health >= h.MaxHealth then
			return false
		end
		w.potions -= 1
		local heal = h.MaxHealth * 0.4
		h.Health = math.min(h.MaxHealth, h.Health + heal)
		ch:SetAttribute("Potions", w.potions)
		local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			fxTo(inst, "potion", { player = player.UserId, at = { root.Position.X, root.Position.Y, root.Position.Z }, amount = math.floor(heal) })
		end
		tell(inst)
		return true
	end

	-- a blow that would kill: a potion still in the pack is drunk for them, at the last moment
	function D.lethal(player: Player, _damage: number): boolean
		local inst = byPlayer[player]
		local w = L.walking[player]
		local ch = player.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		if not inst or inst.done or not w or not h or (w.potions or 0) <= 0 then
			return false
		end
		w.potions -= 1
		h.Health = math.max(h.Health, h.MaxHealth * 0.35)
		w.invulnUntil = os.clock() + 1.2
		ch:SetAttribute("Potions", w.potions)
		local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			fxTo(inst, "potion", { player = player.UserId, at = { root.Position.X, root.Position.Y, root.Position.Z }, amount = math.floor(h.MaxHealth * 0.35), saved = true })
		end
		tell(inst)
		return true
	end

	-- what a player did to a monster, and what was done to them (for the summary)
	function D.dealt(player: Player, amount: number, killed: boolean)
		local inst = byPlayer[player]
		if inst then
			inst.dealt += amount
			if killed then
				inst.kills += 1
			end
		end
	end
	function D.took(player: Player, amount: number)
		local inst = byPlayer[player]
		if inst then
			inst.taken += amount
		end
	end

	function D.left(player: Player)
		local inst = byPlayer[player]
		byPlayer[player] = nil
		wasWalking[player] = nil
		if inst then
			if not inst.done and inst.players[player] == "in" then
				inst.players[player] = "fled"
				if #standing(inst) == 0 then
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
	-- A FORK: whichever side is walked into is the room; the way into the other is sealed
	local function chooseSide(inst: any, room: any, chosen: any)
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
	-- PLATFORMS: a Hunter below a floor of islands has fallen: put back where they last stood, for
	-- a share of their Health (never the last of it)
	local FALL_COST = 0.15
	Dungeon.FALL_COST = FALL_COST
	local function fallCheck(inst: any)
		inst.safe = inst.safe or {}
		for _, player in standing(inst) do
			local ch = player.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				local p = root.Position
				for _, room in inst.rooms do
					local L = room.layout
					if L.islands then
						local off = p - L.center
						if math.abs(off.X) <= L.size.X / 2 + 4 and math.abs(off.Z) <= L.size.Y / 2 + 8 then
							if off.Y < -12 then
								local back = inst.safe[player] or (L.near + Vector3.new(0, 0, 0))
								pcall(function()
									(ch :: any):PivotTo(CFrame.new(back + Vector3.new(0, 4, 0)))
								end)
								pcall(function()
									local r2: any = root
									r2.CFrame = CFrame.new(back + Vector3.new(0, 4, 0))
									r2.Position = back + Vector3.new(0, 4, 0)
								end)
								local h = ch:FindFirstChildOfClass("Humanoid")
								if h then
									h.Health = math.max(1, h.Health - h.MaxHealth * FALL_COST)
								end
								inst.falls = (inst.falls or 0) + 1
								fxTo(inst, "fell", { player = player.UserId, at = v3t(back) })
								fxTo(inst, "story", { who = "", line = "You fell. The Gate threw you back where you stood, and it hurt.", tone = "danger" })
								tell(inst)
							elseif off.Y > -1.5 and off.Y < 9 then
								for _, r in L.islands do
									if p.X >= r.x0 + 1 and p.X <= r.x1 - 1 and p.Z >= r.z0 + 1 and p.Z <= r.z1 - 1 then
										inst.safe[player] = Vector3.new(p.X, L.floorY, p.Z)
										break
									end
								end
							end
						end
					end
				end
			end
		end
	end

	-- a room is done: what it leaves, the way on, a breath
	local function roomDone(inst: any, room: any, now: number)
		room.state = "cleared"
		local at = room.layout.center
		local floorY = room.layout.floorY
		fxTo(inst, "roomClear", { room = room.index, at = v3t(at) })
		local st = storyOf(inst)
		if st and st.beats and st.beats.cleared then
			sayLines(inst, st.beats.cleared[room.index])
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
			rewardCrystals(inst, room.layout.bossSpot or at, 3 + inst.rank, floorY)
			finish(inst, "won")
			pcall(spawnChest, inst, room.layout.bossSpot or at, floorY, true)
			return
		end
		-- a mid-boss down: its bar goes, and it leaves a chest and crystals
		if inst.boss and inst.boss.mid and inst.boss.room == room.index then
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
		elseif room.event ~= "rest" and room.event ~= "collapse" then
			-- sometimes a hall leaves a chest (about as many in a long Gate as in a short one)
			if ((inst.id * 11 + room.index * 17) % 100) < (inst.chestOdds or 40) then
				pcall(spawnChest, inst, at + Vector3.new(0, 0, 6), floorY, false)
			end
		end
		-- a Hunter freed: they fight on with you to the end of it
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
				local rank = math.clamp(inst.rank, 1, 6)
				r.kind = "hunter"
				r.fighter = true
				r.dungeon = inst.id
				r.rank = rank
				r.hum.MaxHealth = ALLY_HP[rank]
				r.hum.Health = ALLY_HP[rank] * 0.6
				r.hum.WalkSpeed = 16
				r.ally = { name = who.name, rank = rank, class = who.class, hp = 0, maxHp = ALLY_HP[rank], rescued = true }
				r.hpNow, r.maxNow = r.hum.Health, r.hum.MaxHealth
				r.model:SetAttribute("Captive", nil)
				r.model:SetAttribute("Ally", who.name)
				r.model:SetAttribute("Rank", rank)
				r.slot = if #(inst.allies or {}) % 2 == 0 then 6 else -6
				inst.allies = inst.allies or {}
				table.insert(inst.allies, r)
				inst.rescued = (inst.rescued or 0) + 1
				fxTo(inst, "rescued", { name = who.name, at = v3t(r.model.PrimaryPart and r.model.PrimaryPart.Position or at) })
				fxTo(inst, "story", { who = who.name, line = "I owe you one. I'll see this Gate through with you.", tone = "party" })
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
		-- the party catches its breath
		local breath = if inst.raid then BREATH[inst.rank] else 0.18
		for _, player in standing(inst) do
			local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if h then
				h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * breath)
			end
		end
		inst.at += 1
		-- AN ARENA: the next round on the same floor, after a moment's quiet
		local nxt = inst.rooms[inst.at]
		if nxt and nxt.arena then
			nxt.readyAt = now + 4
			local rounds = #inst.rooms - 1
			fxTo(inst, "story", { who = "", line = if nxt.kind == "boss" then "The floor shakes. Something is coming down into the arena." else string.format("Round %d of %d. Get ready.", inst.at, rounds), tone = if nxt.kind == "boss" then "danger" else "plain" })
		end
		tell(inst)
	end

	function D.step(now: number)
		for _, inst in instances do
			if not inst.done and stepAllies(inst) then
				tell(inst)
			end
			if inst.done then
				if now >= (inst.closeAt or 0) then
					destroy(inst)
				end
				continue
			end
			local dt = math.clamp(now - (inst.steppedAt or now), 0, 1)
			inst.steppedAt = now
			local room = inst.rooms[inst.at]
			-- nobody left inside (everyone gone): the raid is over
			local anyone = false
			for player, st in inst.players do
				if st == "in" and player.Parent then
					anyone = true
				end
			end
			if not anyone then
				if now - inst.startedAt > 5 then
					finish(inst, "fled")
				end
				continue
			end
			-- (platforms over nothing: whoever falls is put back where they last stood)
			if inst.islands then
				fallCheck(inst)
			end
			-- the first room wakes a moment after you arrive; the others when someone walks in (an
			-- arena's next round when the floor has had a moment's quiet; a fork's when someone walks
			-- into either side, and the other side is sealed)
			if room and room.state == "wait" then
				local go = inst.at == 1 and now - inst.startedAt > 2.5
				if not go then
					for _, player in standing(inst) do
						local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
						if root then
							if insideRoom(room.layout, root.Position) then
								go = true
							elseif room.alt and not room.chose and insideRoom(room.alt, root.Position) then
								chooseSide(inst, room, room.alt)
								go = true
							end
						end
					end
				end
				if room.readyAt and now < room.readyAt then
					go = false
				end
				if go then
					if room.alt and not room.chose then
						chooseSide(inst, room, room.layout)
					end
					wake(inst, inst.at)
				end
			elseif room and room.state == "active" then
				local left = 0
				if room.holdUntil and now >= room.holdUntil then
					release(room)
				end
				if not room.holdUntil then
					stepTraps(inst, room, now)
					stepEvent(inst, room, now)
					stepAffixes(inst, room, now, dt)
				end
				local waveLeft = 0
				for _, m in table.clone(room.monsters) do
					if not m.fallen and hpOf(m) <= 0 then
						-- it comes apart where it fell; sometimes it leaves a crystal
						m.fallen = true
						local root = m.model.PrimaryPart
						if root and m.elite and table.find(m.affixes or { m.elite }, "volatile") then
							-- (a volatile elite bursts: the ring shows how far)
							telegraph(inst, "circle", root.Position, { radius = 10, source = "elite" }, 1.1, m.def.dmg * 2, nil)
						end
						if root then
							local p = root.Position
							L.fx("kill", { at = { p.X, p.Y, p.Z }, rank = m.rank, kind = m.kind })
							local chance = if m.boss or m.mid then 1 elseif m.elite then 0.5 else (inst.dropChance or 0.3)
							if L.dropCrystal and not m.summoned and math.random() < chance then
								L.dropCrystal(p, m.rank, room.layout.floorY)
							end
						end
						task.delay(0.8, function()
							pcall(Npcs.removeMonster, m)
						end)
					end
					if hpOf(m) > 0 then
						left += 1
						if m.wave == room.wave then
							waveLeft += 1
						end
						-- (a monster stays in its room: it doesn't follow you out through a door)
						local root = m.model.PrimaryPart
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
				-- WAVES: half of this one down, and the next pours in
				local waves = room.waves or {}
				if not room.holdUntil and not room.dropping and (room.wave or 1) < #waves and waveLeft <= math.floor((room.waveSize or 0) / 2) then
					startWave(inst, room, (room.wave or 1) + 1, waves[(room.wave or 1) + 1])
					left = 0
					for _, m in room.monsters do
						if hpOf(m) > 0 then
							left += 1
						end
					end
					tell(inst)
				end
				local boss = inst.boss
				if boss and boss.room == room.index then
					local m = boss.m
					local bossHp = hpOf(m)
					if bossHp > 0 and not room.holdUntil then
						-- its phases: harder as it is hurt (where they come: the boss's own, or evenly
						-- spread when its rank gives it more than it names)
						local ratio = bossHp / math.max(1, boss.maxHp or 1)
						local want = 1
						local named = (boss.def and boss.def.phases) or {}
						for i = 1, boss.phases - 1 do
							local cut = if #named >= boss.phases - 1 and named[i] and named[i].at then named[i].at else (1 - i / boss.phases)
							if ratio <= cut then
								want = i + 1
							end
						end
						if want > boss.phase then
							boss.phase = want
							m.def.dmg *= 1.2
							m.enraged = true
							m.hum.WalkSpeed *= 1.12
							local line = named[want - 1] and named[want - 1].line
							if not line and inst.raid and not boss.mid and want >= 3 then
								line = if want >= boss.phases then boss.name .. " stops holding anything back." else boss.name .. " changes. The air in the room goes heavy."
							end
							fxTo(inst, "bossPhase", { phase = want, name = boss.name, line = line, mid = boss.mid or nil })
							local st = storyOf(inst)
							if st and st.beats and st.beats.phase and not boss.mid then
								sayLines(inst, st.beats.phase[want])
							end
							boss.nextPattern = now + 1.5
						end
						if now >= boss.nextPattern then
							bossPattern(inst, now)
						end
						if now - (inst.toldAt or 0) > 0.25 and inst.bossHp ~= math.floor(bossHp) then
							inst.bossHp = math.floor(bossHp)
							inst.toldAt = now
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
					local through = #standing(inst) > 0
					for _, p in standingAt(inst) do
						if not beyondExit(room.layout, p) then
							through = false
						end
					end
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
				local waiting = room.dropping or (room.restUntil ~= nil and now < room.restUntil) or (room.wave or 1) < #(room.waves or {}) or (room.event == "gauntlet" and inst.raid and room.runAt ~= nil and not room.runDone)
				if left == 0 and not waiting then
					roomDone(inst, room, now)
				end
			end
		end
	end

	D.instances = instances
	D.folder = folder
	return D
end

return Dungeon
