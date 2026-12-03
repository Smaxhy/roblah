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

-- how many monsters a room holds, by the Gate's rank (plus two for every extra player)
local PACK = { 6, 7, 8, 9, 10, 11 }
-- a boss: its kind's Health and blow, times these (and more Health for every extra player)
local BOSS_HP = 9
local BOSS_DMG = 1.5
local BOSS_SCALE = 1.9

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
			boss = { name = inst.boss.name, title = inst.boss.title, hp = math.max(0, math.floor(hpOf(inst.boss.m))), maxHp = inst.boss.maxHp or 1, phase = inst.boss.phase, phases = inst.boss.phases }
		end
		local objective = "Clear the room"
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
			room = if room then { index = inst.at, count = #inst.rooms, kind = room.kind, name = room.name, left = left, total = total } else nil,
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

	-- a room's monsters come out
	-- (elites and traps: defined further down, with the telegraphs they use)
	local makeElite: (any, any, string) -> ()
	local setTraps: (any, any) -> ()
	local AFFIX_ORDER = { "armored", "swift", "vampiric", "volatile" }
	local function wake(inst: any, index: number)
		local room = inst.rooms[index]
		if not room or room.state ~= "wait" then
			return
		end
		room.state = "active"
		inst.at = index
		local players = 0
		for _, st in inst.players do
			if st == "in" then
				players += 1
			end
		end
		local n = math.min(#room.layout.spawns, PACK[inst.rank] + 2 * math.max(0, players - 1))
		room.monsters = {}
		if room.kind == "boss" then
			n = math.max(2, math.floor(n * 0.4))
		end
		-- the monsters that live in this kind of place (DungeonBuilder.monstersFor): a room is
		-- mostly one of them, with one or two of a second; a place with no list of its own (the
		-- street: whatever came out of the Gate) keeps the Gate's own pack
		local kinds = inst.kinds or {}
		local story = storyOf(inst)
		local sroom = story and story.rooms and story.rooms[index]
		if type(sroom) == "table" and type(sroom.kinds) == "table" and #sroom.kinds > 0 then
			kinds = sroom.kinds
		end
		if type(sroom) == "table" and tonumber(sroom.count) then
			n = math.clamp(math.floor(tonumber(sroom.count) :: number), 1, #room.layout.spawns)
		end
		local first = if #kinds > 0 then kinds[((inst.id + room.index * 3) % #kinds) + 1] else nil
		local second = if #kinds > 1 then kinds[((inst.id + room.index * 3 + 1) % #kinds) + 1] else nil
		if type(sroom) == "table" and type(sroom.kinds) == "table" and #sroom.kinds > 0 then
			first, second = sroom.kinds[1], sroom.kinds[2]
		end
		for i = 1, n do
			local at = room.layout.spawns[((i - 1) % #room.layout.spawns) + 1]
			local kind = if second and i % 4 == 0 then second else first
			local m = if kind then Npcs.spawnMonster(inst.rank, at, inst.incident, kind, true) else Npcs.spawnMonster(inst.rank, at, inst.incident)
			m.dungeon = inst.id
			m.home = at
			m.leash = { center = room.layout.center, size = room.layout.size }
			table.insert(room.monsters, m)
		end
		room.total = #room.monsters
		-- an elite, now and then (not on the way into a break, and not in an E-rank Gate)
		if room.kind ~= "boss" and inst.kind ~= "break" and inst.rank >= 2 and #room.monsters >= 3 then
			local roll = ((inst.id * 13 + room.index * 7) % 100) / 100
			if roll < 0.55 or inst.kind == "red" or inst.kind == "double" then
				local m = room.monsters[((inst.id + room.index) % #room.monsters) + 1]
				makeElite(inst, m, AFFIX_ORDER[((inst.id * 3 + room.index) % #AFFIX_ORDER) + 1])
			end
		end
		setTraps(inst, room)
		if room.kind == "boss" and room.bossId then
			local def = Battle.def(sim, room.bossId)
			local kind, scale = bossKind(room.bossId, inst.rank)
			if story and type(story.bossKind) == "string" and Monsters.DEFS[story.bossKind] then
				kind, scale = story.bossKind, tonumber(story.bossScale) or scale
			end
			local at = room.layout.bossSpot or room.layout.center
			local m = Npcs.spawnMonster(inst.rank, at, inst.incident, kind, true)
			m.dungeon = inst.id
			m.home = at
			m.boss = true
			m.leash = { center = room.layout.center, size = room.layout.size }
			local hp = m.hum.MaxHealth * BOSS_HP * (1 + 0.6 * math.max(0, players - 1))
			m.hum.MaxHealth = hp
			m.hum.Health = hp
			m.def.dmg *= BOSS_DMG
			m.def.reach = (m.def.reach or 6) * 1.5
			pcall(function()
				m.model:ScaleTo(scale)
			end)
			m.model:SetAttribute("Boss", true)
			m.model:SetAttribute("BossName", (story and story.bossName) or (def and def.name) or "The boss")
			table.insert(room.monsters, m)
			room.total += 1
			local phases = 1 + #((def and def.phases) or {})
			inst.boss = { m = m, def = def, name = (story and story.bossName) or (def and def.name) or "The boss", title = (story and story.bossTitle) or (def and def.title), phase = 1, phases = math.max(2, phases), nextPattern = os.clock() + 6, maxHp = math.floor(m.hum.MaxHealth) }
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
						L.strikePlayer(m, player, dmg)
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
		-- what it can do grows with its phases: three moves at first, then more, then all of them
		local pool = { "slam", "charge", "sweep", "cross" }
		if phase >= 2 then
			table.insert(pool, "ring")
			table.insert(pool, "stones")
			table.insert(pool, "summon")
		end
		if phase >= 3 then
			table.insert(pool, "light")
			table.insert(pool, "spin")
		end
		local pick = pool[math.random(1, #pool)]
		-- (never the same move twice running)
		if pick == boss.lastMove then
			pick = pool[(table.find(pool, pick) :: number % #pool) + 1]
		end
		boss.lastMove = pick
		local wait = math.max(0.7, 1.25 - 0.12 * phase)
		local big = false
		local function perp(v: Vector3): Vector3
			return Vector3.new(-v.Z, 0, v.X)
		end
		if pick == "slam" then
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
			local layout = inst.rooms[inst.at].layout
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
					local ok, add = pcall(function()
						return if kind then Npcs.spawnMonster(inst.rank, at, inst.incident, kind, true) else Npcs.spawnMonster(inst.rank, at, inst.incident)
					end)
					if ok and add then
						add.dungeon = inst.id
						add.home = at
						add.summoned = true
						add.leash = { center = room.layout.center, size = room.layout.size }
						table.insert(room.monsters, add)
						room.total = (room.total or 0) + 1
					end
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
		boss.nextPattern = now + math.max(3.2, 7 - phase * 1.2) + math.random() * 1.5
	end

	local function rewardCrystals(inst: any, at: Vector3, n: number, floorY: number)
		if L.dropCrystal then
			for i = 1, n do
				local ang = i / n * math.pi * 2
				L.dropCrystal(at + Vector3.new(math.cos(ang) * 6, 0, math.sin(ang) * 6), inst.rank, floorY)
			end
		end
	end

	-- ELITES: now and then a room has one monster that is more than the rest, outlined in its
	-- colour and named for what it is: ARMORED (light blows glance off it: a heavy blow, a crit or
	-- a skill gets through), SWIFT (faster, and its blows come with less warning), VAMPIRIC (every
	-- blow it lands mends it), VOLATILE (when it falls it bursts: get clear of the ring). Three
	-- times the Health, a little bigger, harder hitting.
	local AFFIX = {
		armored = { name = "Armored", color = Color3.fromRGB(200, 205, 215) },
		swift = { name = "Swift", color = Color3.fromRGB(120, 230, 255) },
		vampiric = { name = "Vampiric", color = Color3.fromRGB(220, 60, 90) },
		volatile = { name = "Volatile", color = Color3.fromRGB(255, 150, 40) },
	}
	D.AFFIX = AFFIX
	makeElite = function(inst: any, m: any, affix: string)
		local a = AFFIX[affix]
		if not a or m.elite then
			return
		end
		m.elite = affix
		m.hum.MaxHealth *= 3
		m.hum.Health = m.hum.MaxHealth
		m.def.dmg *= 1.4
		if affix == "armored" then
			m.armor = 0.4
		elseif affix == "swift" then
			m.swift = true
			m.hum.WalkSpeed *= 1.35
			m.def.speed = (m.def.speed or m.hum.WalkSpeed) * 1.35
		elseif affix == "vampiric" then
			m.vampiric = 0.06
		end
		pcall(function()
			m.model:ScaleTo(1.25)
		end)
		local hl = Instance.new("Highlight")
		hl.Name = "EliteGlow"
		hl.FillColor = a.color
		hl.OutlineColor = a.color
		hl.FillTransparency = 0.82
		hl.OutlineTransparency = 0.1
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = m.model
		local def = Monsters.DEFS[m.kind]
		m.model:SetAttribute("Elite", affix)
		m.model:SetAttribute("EliteName", a.name .. " " .. tostring((def and def.name) or m.kind))
		local root = m.model.PrimaryPart
		if root then
			fxTo(inst, "elite", { affix = affix, name = a.name, at = { root.Position.X, root.Position.Y, root.Position.Z } })
		end
	end
	D.makeElite = makeElite

	-- TRAPS: a hall can have pressure plates that send spikes up through the floor every few
	-- seconds while its monsters are awake: the ring shows where, a moment before
	local TRAP_DMG = { 14, 24, 40, 70, 120, 220 }
	setTraps = function(inst: any, room: any)
		if room.kind == "boss" or inst.kind == "break" then
			return
		end
		local spawns = room.layout.spawns or {}
		local n = if inst.rank >= 3 then 2 else 1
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
				telegraph(inst, "circle", t.at, { radius = t.radius, source = "trap" }, 1.1, TRAP_DMG[math.clamp(inst.rank, 1, 6)], nil)
			end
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
		local origin = Vector3.new(6000 + (serial % 6) * 1400, -1600, 6000 + math.floor(serial / 6) % 6 * 1400)
		local spec = { rank = rank, seed = (tonumber(life.id) or 0) * 31 + serial * 7 + (b.turn or 0), origin = origin, parent = folder, stages = stages, red = kind == "red" }
		local story = b.story and storyDefs[b.story]
		local layout = nil
		if Builder then
			local ok, res = pcall(function()
				spec.theme = (story and type(Builder.themes) == "table" and table.find(Builder.themes, story.theme) and story.theme) or Builder.themeFor({ boss = if last.kind == "boss" then last.boss else nil, kind = kind, rank = rank })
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
			story = if story then b.story else nil,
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
		for i, r in layout.rooms do
			local st = stages[i]
			table.insert(inst.rooms, { index = i, kind = st.kind, bossId = if st.kind == "boss" then st.boss else nil, layout = r, door = r.door, state = "wait", name = if st.kind ~= "boss" and st.name then st.name else r.name })
			inst.rooms[i].name = r.name or inst.rooms[i].name
			local sr = story and story.rooms and story.rooms[i]
			if type(sr) == "table" and type(sr.name) == "string" then
				inst.rooms[i].name = sr.name
			end
		end
		b.physical = true
		b.checkpoint = nil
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
			-- the first room wakes a moment after you arrive; the others when someone walks in
			if room and room.state == "wait" then
				local go = inst.at == 1 and now - inst.startedAt > 2.5
				if not go then
					for _, player in standing(inst) do
						local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
						if root then
							local off = root.Position - room.layout.center
							if math.abs(off.X) < room.layout.size.X / 2 - 2 and math.abs(off.Z) < room.layout.size.Y / 2 - 6 then
								go = true
							end
						end
					end
				end
				if go then
					wake(inst, inst.at)
				end
			elseif room and room.state == "active" then
				local left = 0
				stepTraps(inst, room, now)
				for _, m in room.monsters do
					if not m.fallen and hpOf(m) <= 0 then
						-- it comes apart where it fell; sometimes it leaves a crystal
						m.fallen = true
						local root = m.model.PrimaryPart
						if root and m.elite == "volatile" then
							-- (a volatile elite bursts: the ring shows how far)
							telegraph(inst, "circle", root.Position, { radius = 10, source = "elite" }, 1.1, m.def.dmg * 2, nil)
						end
						if root then
							local p = root.Position
							L.fx("kill", { at = { p.X, p.Y, p.Z }, rank = m.rank, kind = m.kind })
							if L.dropCrystal and not m.summoned and math.random() < (if m.boss then 1 else 0.3) then
								L.dropCrystal(p, m.rank, room.layout.floorY)
							end
						end
						task.delay(0.8, function()
							pcall(Npcs.removeMonster, m)
						end)
					end
					if hpOf(m) > 0 then
						left += 1
						-- (a monster stays in its room: it doesn't follow you out through a door)
						local root = m.model.PrimaryPart
						if root and m.leash then
							local off = root.Position - m.leash.center
							if math.abs(off.X) > m.leash.size.X / 2 + 6 or math.abs(off.Z) > m.leash.size.Y / 2 + 6 then
								pcall(function()
									m.model:PivotTo(CFrame.new(m.home + Vector3.new(0, 4, 0)))
								end)
							end
						end
					end
				end
				local boss = inst.boss
				if boss and room.kind == "boss" then
					local m = boss.m
					local bossHp = hpOf(m)
					if bossHp > 0 then
						-- its phases: harder as it is hurt
						local ratio = bossHp / math.max(1, boss.maxHp or 1)
						local want = 1
						for i = 1, boss.phases - 1 do
							local at = (boss.def and boss.def.phases and boss.def.phases[i] and boss.def.phases[i].at) or (1 - i / boss.phases)
							if ratio <= at then
								want = i + 1
							end
						end
						if want > boss.phase then
							boss.phase = want
							m.def.dmg *= 1.2
							m.enraged = true
							m.hum.WalkSpeed *= 1.12
							local line = boss.def and boss.def.phases and boss.def.phases[want - 1] and boss.def.phases[want - 1].line
							fxTo(inst, "bossPhase", { phase = want, name = boss.name, line = line })
							local st = storyOf(inst)
							if st and st.beats and st.beats.phase then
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
				if left == 0 then
					room.state = "cleared"
					local at = room.layout.center
					fxTo(inst, "roomClear", { room = inst.at, at = { at.X, at.Y, at.Z } })
					local st = storyOf(inst)
					if st and st.beats and st.beats.cleared then
						sayLines(inst, st.beats.cleared[inst.at])
					end
					if room.kind == "boss" or inst.at >= #inst.rooms then
						rewardCrystals(inst, room.layout.bossSpot or at, 3 + inst.rank, room.layout.floorY)
						finish(inst, "won")
						pcall(spawnChest, inst, room.layout.bossSpot or at, room.layout.floorY, true)
					else
						-- sometimes a hall leaves a chest
						if ((inst.id * 11 + inst.at * 17) % 100) < 40 then
							pcall(spawnChest, inst, at + Vector3.new(0, 0, 6), room.layout.floorY, false)
						end
						inst.state = "cleared"
						if room.door then
							local dp = room.door.Position
							room.door:Destroy()
							room.door = nil
							fxTo(inst, "door", { room = inst.at, at = { dp.X, dp.Y, dp.Z } })
						end
						-- the party catches its breath
						for _, player in standing(inst) do
							local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
							if h then
								h.Health = math.min(h.MaxHealth, h.Health + h.MaxHealth * 0.18)
							end
						end
						inst.at += 1
						tell(inst)
					end
				end
			end
		end
	end

	D.instances = instances
	D.folder = folder
	return D
end

return Dungeon
