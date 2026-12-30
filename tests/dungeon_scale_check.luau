--[[
	BIGGER, LONGER, HARDER GATES (server/HunterLive/DungeonBuilder.luau's plan and sizes,
	server/HunterLive/Dungeon.luau's rooms, waves, elites, events and bosses, MonsterAI's tactics):
	  1. the walk by rank: how many halls (E 3, D 4, C 5, B 6, A 8, S 10, a Red Gate one more),
	     then the boss room; a mid-boss from B up (two at S); the rooms' shapes and events; every
	     room standing for a stage of the raid's card
	  2. the sizes by rank (1.6 times the old rooms at E, 2.5 at S; taller with rank) and the
	     part budget of the longest Gates (printed: parts and lights by rank)
	  3. a Gate walked, live, on @lune/roblox instances with a stand-in for the city (its
	     monsters are the bestiary's numbers on plain bodies), on a clock the test moves:
	       - going in sends the camera its way in (cine gateEnter); the HUD's room count is the
	         Gate's as walked
	       - a hall's monsters come in waves: half of one down and the next pours in (a third at
	         A and S); a raid's monsters have the rank's numbers
	       - a mid-boss holds a room from B up, with its own introduction (cine midBoss); a boss
	         has its own (cine bossIntro), with more phases the higher the rank; while the
	         camera has them (hold) they and their pack neither attack nor take any harm, and
	         after it they do both
	       - the end: cine gateCleared (or gateFailed), and the raid pays the life
	  4. every elite affix doing what it says (shielded, berserk, regenerating, summoner,
	     armored, volatile...), two at S
	  5. every room event: the place's hazard (marked first, then it lands and leaves its
	     status), the trap corridor, the ambush, the collapsing hall, the mana surge, the vault,
	     the quiet room, the caged Hunter
	  6. story and practice Gates walked exactly as written: their rooms, names and counts, no
	     waves, their monsters' own numbers
	  7. monsters steer round pillars and up ramps (MonsterAI.steer), and a Gate's tactics
	  8. the scaling, printed: by rank, the rooms, the packs, what a monster takes to put down
	     and what it hits for, and a rough walk of a hall and of the boss for a Hunter of the
	     Gate's rank (decently geared) and for one a rank under
		lune run tests/dungeon_scale_check
	Exit code 1 on any failure.
]]

local roblox = require("@lune/roblox")
local process = require("@lune/process")
local fs = require("@lune/fs")
local Loader = require("./loader")
local I = roblox.Instance
local Vector3, CFrame = roblox.Vector3, roblox.CFrame

process.env.LIFESIM_PACK = "BitLeveling"
local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end
local RANKS = { "E", "D", "C", "B", "A", "S" }

-- ── the world: Roblox's types, a clock the test moves, tasks it runs ─────────────
local T = { now = 1000, queue = {} }
local workspace = I.new("Folder")
workspace.Name = "Workspace"
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local replicated = { WaitForChild = function(_, name)
	if name == "LifeSim" then
		return shared
	end
	error("no " .. tostring(name))
end, FindFirstChild = function(_, name)
	return if name == "LifeSim" then shared else nil
end }
-- (@lune/roblox has the classes but no events: a prompt is a stand-in that can be triggered)
local prompts = {}
local function newInstance(class: string, parent: any?): any
	if class == "ProximityPrompt" then
		local p: any = { ClassName = class }
		p.Triggered = { Connect = function(_, fn)
			p.fire = fn
			return { Disconnect = function() end }
		end }
		table.insert(prompts, p)
		return p
	end
	local x = I.new(class)
	if parent then
		x.Parent = parent
	end
	return x
end
local sceneId=0
Loader.globals = {
	workspace = {GetServerTimeNow = function() return T.now end},
	Instance = { new = newInstance }, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = Vector3,
	CFrame = CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function(_, name)
		if name == "HttpService" then
			return {GenerateGUID=function() sceneId+=1 return "scene_"..sceneId end}
		elseif name == "ReplicatedStorage" then
			return replicated
		elseif name == "Workspace" then
			return workspace
		end
		return {}
	end },
	os = setmetatable({ clock = function()
		return T.now
	end }, { __index = os }),
	task = {
		delay = function(t, f, ...)
			table.insert(T.queue, { at = T.now + (t or 0), f = f, args = table.pack(...) })
		end,
		spawn = function(f, ...)
			f(...)
		end,
		defer = function(f, ...)
			f(...)
		end,
		wait = function()
			return 0
		end,
	},
	Random = { new = function(seed: number?)
		local st: any = { s = (seed or 7) % 2147483647 + 1 }
		function st:NextNumber(a: number?, b: number?): number
			self.s = (self.s * 48271) % 2147483647
			return (a or 0) + self.s / 2147483647 * ((b or 1) - (a or 0))
		end
		function st:NextInteger(a: number, b: number): number
			return a + math.floor(self:NextNumber() * (b - a + 1))
		end
		return st
	end },
	warn = function(...)
		print("  (warn) " .. table.concat(table.pack(...) :: any, " "))
	end,
}
local function runDue()
	local guard = 0
	while guard < 50 do
		guard += 1
		local due, keep = {}, {}
		for _, q in T.queue do
			if q.at <= T.now then
				table.insert(due, q)
			else
				table.insert(keep, q)
			end
		end
		T.queue = keep
		if #due == 0 then
			return
		end
		for _, q in due do
			local ok, err = pcall(q.f, table.unpack(q.args, 1, q.args.n))
			if not ok then
				print("  (task failed) " .. tostring(err))
			end
		end
	end
end

-- (@lune/roblox keeps a part's Position apart from its CFrame: the engine works one out from the
-- other. Here, whatever is placed or built has both.)
local function put(part: any, cf: any)
	part.CFrame = cf
	part.Position = cf.Position
end
local function settle(root: any)
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			d.Position = d.CFrame.Position
		end
	end
end

local Engine = Loader.require(shared.Engine)
local pack = Loader.pack(shared)
local sim = Engine.new(pack)
local HW = Loader.require(shared.Engine.HunterWorld)
local Battle = Engine.Battle
local Weapons = Loader.require(shared.Hunter.Weapons)
local Monsters = Loader.require(shared.Hunter.Monsters)
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local DB = Loader.require(server.HunterLive.DungeonBuilder)
local Dungeon = Loader.require(server.HunterLive.Dungeon)
-- (the owner's game counts down on the way in and pauses before each room wakes; these checks
-- walk the rooms on a test clock, so the waits are taken out here)
Dungeon.TUNING.ENTRY_WAIT, Dungeon.TUNING.APPROACH_WAIT = 0, 0
local MonsterAI = Loader.require(server.HunterLive.MonsterAI)
local TUNE = Dungeon.TUNING
local BOSS = { cavern = "goblin_chief", mine = "kobold_tunnel_boss", nest = "brood_mother", fort = "orc_warlord", crypt = "bone_captain", ruin = "naga_matriarch", grove = "elf_huntmaster", ice = "frost_bear", forge = "forge_lord", hive = "hive_matron", throne = "demon_noble", snowfield = "frost_jarl", ridge = "wyvern_queen", lair = "dragonkin_tyrant" }

-- ── 1. the walk by rank ─────────────────────────────────────────────────────────
print("1. the walk by rank")
do
	local card = { { kind = "halls", boss = "halls_c", name = "goblins" }, { kind = "boss", boss = "orc_warlord" } }
	for rank = 1, 6 do
		local seen = { shapes = {}, events = {} }
		local okCount, okMid, okCard, okFirst = true, true, true, true
		local cMids = 0
		for seed = 1, 30 do
			for _, kind in { "raid", "red" } do
				local plan = DB.plan({ rank = rank, kind = kind, seed = seed, stages = card })
				local halls = DB.HALLS[rank] + (if kind == "red" then 1 else 0)
				if #plan ~= halls + 1 or plan[#plan].kind ~= "boss" then
					okCount = false
				end
				local mids = 0
				for i, st in plan do
					if st.mid then
						mids += 1
					end
					if not (card[st.card] and (st.kind == "boss") == (card[st.card].kind == "boss")) then
						okCard = false
					end
					if i < #plan then
						seen.shapes[st.shape or "?"] = true
						if st.event then
							seen.events[st.event] = true
						end
					end
				end
				-- (some of the C-rank ones too, never its Red Gates: DungeonBuilder.MID_C)
				if rank == 3 and kind == "raid" then
					cMids += mids
					okMid = okMid and mids <= 1
				elseif mids ~= (if rank >= 6 then 2 elseif rank >= 4 then 1 else 0) then
					okMid = false
				end
				if plan[1].event or plan[1].mid then
					okFirst = false
				end
			end
		end
		local shapes, events = {}, {}
		for k in seen.shapes do
			table.insert(shapes, k)
		end
		for k in seen.events do
			table.insert(events, k)
		end
		table.sort(shapes)
		table.sort(events)
		check(okCount, string.format("%s: %d halls (a Red Gate %d), then the boss room", RANKS[rank], DB.HALLS[rank], DB.HALLS[rank] + 1))
		check(okMid, string.format("%s: %s", RANKS[rank], if rank >= 6 then "two mid-bosses" elseif rank >= 4 then "a mid-boss half way" elseif rank == 3 then "a mid-boss in some (" .. cMids .. " of 30)" else "no mid-boss"))
		check(rank ~= 3 or (cMids >= 6 and cMids <= 18), RANKS[rank] .. ": about two Gates in five, where it is met first", cMids)
		check(okCard and okFirst, RANKS[rank] .. ": every room stands for a stage of the card; the first is a plain hall")
		print(string.format("        shapes: %s | events: %s", table.concat(shapes, ", "), table.concat(events, ", ")))
	end
	-- a break, a card with no boss room: walked as they are
	local brk = DB.plan({ rank = 4, kind = "break", seed = 3, stages = { { kind = "break", boss = "break_b" } } })
	check(#brk == 1 and brk[1].kind == "break", "a break is still one room, its street")
	local deeper = DB.plan({ rank = 2, kind = "raid", seed = 3, stages = { { kind = "halls", boss = "halls_d" }, { kind = "halls", boss = "halls_d" }, { kind = "halls", boss = "halls_d" }, { kind = "halls", boss = "halls_d" }, { kind = "halls", boss = "halls_d" }, { kind = "boss", boss = "brood_mother" } } })
	check(#deeper == 6, "a card with more halls than its rank's walk keeps them all")
end

-- ── 2. the sizes, the parts ────────────────────────────────────────────────────
print("2. sizes by rank, and the budget")
do
	local prevArea, prevBoss, prevH = 0, 0, 0
	local okGrow = true
	for rank = 1, 6 do
		local area, n, h, boss = 0, 0, 0, 0
		for i = 1, 40 do
			local rand = (function()
				local s = i * 7 + rank
				return function(a: number?, b: number?): number
					s = (s * 48271) % 2147483647
					local r = s / 2147483647
					return if a and b then a + (b - a) * r else r
				end
			end)()
			local w, d, hh = DB.roomSize("halls", rank, rand, i, nil, "hall")
			area += w * d
			h += hh
			n += 1
			local bw, bd = DB.roomSize("boss", rank, rand, 2, 14)
			boss += bw * bd
		end
		area, h, boss = area / n, h / n, boss / n
		-- (the old plain hall: about 99 x 108)
		local k = math.sqrt(area / (99 * 108))
		print(string.format("        %s: a hall about %.0f x %.0f (%.2fx the old), walls %.0f; a boss room about %.0f across", RANKS[rank], math.sqrt(area * 96 / 104), math.sqrt(area * 104 / 96), k, h, math.sqrt(boss)))
		if area <= prevArea or boss <= prevBoss or h <= prevH then
			okGrow = false
		end
		if rank == 1 then
			check(k >= 1.55 and k <= 1.75, string.format("E: halls about 1.6 times the old rooms (%.2f)", k))
		elseif rank == 6 then
			check(k >= 2.35 and k <= 2.65, string.format("S: halls about 2.5 times the old rooms (%.2f)", k))
		end
		prevArea, prevBoss, prevH = area, boss, h
	end
	check(okGrow, "every rank's halls and boss rooms are bigger and taller than the rank's below")
	-- the longest Gates of every rank, built: within the budget
	local over = {}
	for rank = 1, 6 do
		local most, lights, at = 0, 0, ""
		for _, theme in { "cavern", "mine", "fort", "crypt", "grove", "throne", "snowfield" } do
			local plan = DB.plan({ rank = rank, kind = "red", seed = rank * 5 + #theme, stages = { { kind = "halls", boss = "halls_c" }, { kind = "boss", boss = BOSS[theme] } } })
			local layout = DB.build({ theme = theme, rank = rank, seed = rank + #theme, origin = Vector3.new(0, -900, 0), parent = I.new("Folder"), stages = plan })
			if layout.parts > DB.budget(plan, rank) then
				table.insert(over, string.format("%s %s %d > %d", RANKS[rank], theme, layout.parts, DB.budget(plan, rank)))
			end
			if layout.parts > most then
				most, lights, at = layout.parts, layout.lights, theme
			end
		end
		print(string.format("        %s: the longest Gate (%d rooms) is %d parts and %d lights at most (%s)", RANKS[rank], DB.HALLS[rank] + 2, most, lights, at))
	end
	check(#over == 0, "every Gate is within its part budget", table.concat(over, "; "))
end

-- ── a stand-in for the live city: monsters on plain bodies, players, the remote ──────
local function fakeHum(hp: number, speed: number, model: any): any
	return {
		Health = hp,
		MaxHealth = hp,
		WalkSpeed = speed,
		HipHeight = 2,
		Parent = model,
		TakeDamage = function(self: any, n: number)
			-- (as in Roblox: a ForceField takes the whole of it)
			if model:FindFirstChildOfClass("ForceField") then
				return
			end
			self.Health = math.max(0, self.Health - n)
		end,
		MoveTo = function(self: any, p: Vector3)
			self.goal = p
		end,
	}
end
local Npcs: any = { Monsters = Monsters, monsters = {}, responders = {} }
function Npcs.spawnMonster(rank: number, at: Vector3, incident: number, kind: string?, _exact: boolean?): any
	local list = Monsters.KINDS[math.clamp(rank, 1, 6)]
	kind = if kind and Monsters.DEFS[kind] then kind else list[1]
	local def = Monsters.DEFS[kind :: string]
	local model = I.new("Model")
	model.Name = kind :: string
	local root = I.new("Part")
	root.AssemblyLinearVelocity = Vector3.zero
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1) * def.size
	put(root, CFrame.new(at + Vector3.new(0, 4 * def.size + 1, 0)))
	root.Parent = model
	model.PrimaryPart = root
	model:SetAttribute("Kind", kind)
	model.Parent = workspace
	local m = { model = model, hum = fakeHum(def.hp, def.speed, model), rank = def.rank, kind = kind, def = table.clone(def), incident = incident, cool = 0, home = at }
	MonsterAI.prepare(m, T.now)
	table.insert(Npcs.monsters, m)
	return m
end
function Npcs.removeMonster(m: any)
	local i = table.find(Npcs.monsters, m)
	if i then
		table.remove(Npcs.monsters, i)
	end
	pcall(function()
		m.model:Destroy()
	end)
end
function Npcs.responder(kind: string, at: Vector3, _face: Vector3, _look: any?): any
	local model = I.new("Model")
	local root = I.new("Part")
	root.AssemblyLinearVelocity = Vector3.zero
	root.Name = "HumanoidRootPart"
	put(root, CFrame.new(at))
	root.Parent = model
	model.PrimaryPart = root
	model.Parent = workspace
	local r = { model = model, hum = fakeHum(100, 16, model), kind = kind, cool = 0 }
	table.insert(Npcs.responders, r)
	return r
end
-- (who stands in there with you: this stand-in has nobody, server/HunterLive/Npcs)
function Npcs.beside(_inst: any, _leads: boolean?): { any }
	return {}
end
function Npcs.removeResponder(r: any)
	local i = table.find(Npcs.responders, r)
	if i then
		table.remove(Npcs.responders, i)
	end
	pcall(function()
		r.model:Destroy()
	end)
end

local W = { sent = {}, all = {}, strikes = {}, statuses = {}, crystals = 0, finished = nil, walking = {}, sessions = {} }
local S = {
	Engine = Engine,
	Content = pack,
	sessions = W.sessions,
	lifeResponse = function()
		return {}
	end,
	pushTo = function() end,
	HunterLive = { status = { apply = function(_player: any, status: string, _took: number)
		table.insert(W.statuses, status)
	end } },
}
local RANK_HP = { 160, 260, 420, 700, 1100, 2000 }
do
	-- (the live city's own tables, read from its source: a Hunter's Health and blow by rank)
	local src = fs.readFile("src/server/HunterLive/init.luau")
	local hp = string.match(src, "local RANK_HP = { %[0%] = %d+, ([%d, ]+) }")
	local function nums(s: string?): { number }
		local out = {}
		for n in string.gmatch(s or "", "%d+") do
			table.insert(out, tonumber(n) :: number)
		end
		return out
	end
	RANK_HP = nums(hp)
	-- (a typical Hunter's share of damage, by rank: Hunter/Scaling)
	W.RANK_DMG = Loader.require(shared.Hunter.Scaling).units()
end
local L: any = {
	S = S,
	sim = sim,
	HW = HW,
	Npcs = Npcs,
	walking = W.walking,
	event = {
		FireClient = function(_, player: any, data: any)
			table.insert(W.sent, { p = player, d = data })
		end,
		FireAllClients = function(_, data: any)
			table.insert(W.all, data)
		end,
	},
	lifeOf = function(session: any): any
		return session and session.profile.Data.life
	end,
	rankOf = function()
		return 3
	end,
	spawnCharacter = function(player: any, _session: any, cf: any): any
		local ch = I.new("Model")
		ch.Name = player.Name
		local root = I.new("Part")
		root.AssemblyLinearVelocity = Vector3.zero
	root.Name = "HumanoidRootPart"
		put(root, cf or CFrame.new(0, 3, 0))
		root.Parent = ch
		ch.PrimaryPart = root
		local h = I.new("Humanoid")
		h.MaxHealth = RANK_HP[player.rank or 3]
		h.Health = h.MaxHealth
		h.Parent = ch
		ch.Parent = workspace
		player.Character = ch
		W.walking[player] = W.walking[player] or {}
		return ch
	end,
	stopWalking = function() end,
	strikePlayer = function(m: any, player: any, dmg: number): number
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.Health = math.max(1, h.Health - dmg)
		end
		table.insert(W.strikes, { m = m, player = player, dmg = dmg })
		return dmg
	end,
	dropCrystal = function()
		W.crystals += 1
	end,
	fx = function(kind: string, data: any)
		data.fx = kind
		table.insert(W.all, data)
	end,
	onFinish = function(_inst: any, outcome: string)
		W.finished = outcome
	end,
	onChest = function() end,
}
local D = Dungeon.install(L)
D.forceGoal = "clear" -- (an ordinary Gate, fought through; what a Gate can ask for: tests/gate_goals_check)

local function step(n: number)
	for _ = 1, n do
		T.now += 0.25
		runDue()
		D.step(T.now)
	end
end
local function sentSince(from: number, fx: string?): { any }
	local out = {}
	for k = from + 1, #W.sent do
		local d = W.sent[k].d
		if type(d) == "table" and (fx == nil or d.fx == fx) then
			table.insert(out, d)
		end
	end
	return out
end
local function alive(room: any): { any }
	local out = {}
	for _, m in room.monsters or {} do
		if D.hpOf(m) > 0 then
			table.insert(out, m)
		end
	end
	return out
end
local function standIn(player: any, room: any, z: number?)
	local c = room.layout.center
	local at = c + Vector3.new(0, 3, room.layout.size.Y / 2 - (z or 30))
	put(player.Character.HumanoidRootPart, CFrame.new(at))
end

-- a Hunter, a raid card of a rank, and going in
local function hunter(seed: number, rank: number): any
	local life = sim:newLife({ seed = seed, difficulty = "normal" })
	life.age, life.year, life.form = 26, 8, "hunter_" .. string.lower(RANKS[rank])
	life.flags.awakened, life.flags.licensed, life.flags.class_fighter = true, true, true
	life.pending, life.queue, life.scheduled = nil, {}, {}
	for _, key in { "strength", "agility", "intelligence", "willpower", "charisma" } do
		life.stats[key] = math.floor(sim:statCap(life, key) * 0.5)
	end
	life.stats.vitality = sim:maxHealthOf(life)
	HW.state(life).mode = "normal"
	return life
end
local function raidLife(seed: number, rank: number, prefix: string?): any
	local life = hunter(seed, rank)
	local cfg = HW.config(pack)
	local _, mode = HW.modeOf(sim, life)
	local inc = HW.spawn(life, { cfg = cfg, mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = rank })
	inc.n = (HW.state(life).serial or 0) + 1
	inc.rank, inc.readRank = rank, rank
	local id = (prefix or "hw_raid_") .. RANKS[rank]
	HW.queueCard(sim, life, id, inc, "raider")
	sim:advance(life, sim.newReport())
	local go = nil
	for i, c in sim.eventsById[id].choices do
		if c.go then
			go = i
		end
	end
	sim:choose(life, go, nil)
	return life
end
local players = 0
local function goIn(life: any, rank: number): (any, any)
	players += 1
	local player = { Name = "Hunter" .. players, UserId = players, Parent = workspace, rank = rank }
	local session = { openingFinished = true, profile = { Data = { life = life } } }
	W.sessions[player] = session
	local ok = D.enter(player, session)
	local inst = if ok then D.of(player) else nil
	if inst and inst.layout.model then
		settle(inst.layout.model)
	end
	return inst, player
end
local function leave(player: any)
	D.leave(player)
	step(30)
end

-- ── 3. a Gate walked ───────────────────────────────────────────────────────────
print("3. a B-rank Gate walked: the way in, waves, a mid-boss, the boss, the end")
do
	local life = raidLife(7001, 4)
	local n0 = #W.sent
	local inst, player = goIn(life, 4)
	check(inst ~= nil and inst.raid == true and inst.rank == 4, "a B-rank raid can be gone into, and it is walked as a raid", inst and inst.rank)
	if inst then
		check(#inst.rooms == DB.HALLS[4] + 1 and inst.rooms[#inst.rooms].kind == "boss", string.format("it has %d halls and its boss room (%d rooms)", DB.HALLS[4], #inst.rooms))
		local enter = sentSince(n0, "cine")
		local e = enter[1]
		check(e and e.kind == "gateEnter" and type(e.at) == "table" and #e.at == 3 and type(e.look) == "table" and #e.look == 3 and type(e.title) == "string" and type(e.sub) == "string" and e.rank == 4, "going in sends the camera its way in (cine gateEnter: at, look, title, sub, rank)", e and e.sub)
		local view = nil
		for _, d in sentSince(n0) do
			if type(d.dungeon) == "table" then
				view = d.dungeon
			end
		end
		check(view and view.room and view.room.count == #inst.rooms and view.room.index == 1, "the HUD's room count is the Gate's as walked", view and view.room and view.room.count)
		-- the halls: each wakes when walked into; waves; cleared; on
		local sawWave, sawMid, midHeld, midOpen, curveOk, sawThird = false, false, false, false, true, false
		local maxWave = 0
		local guard = 0
		while inst.rooms[inst.at] and inst.rooms[inst.at].kind ~= "boss" and guard < 400 and not inst.done do
			guard += 1
			local room = inst.rooms[inst.at]
			if room.state == "wait" then
				standIn(player, room)
				step(1)
			end
			if room.state == "active" then
				player.Character.Humanoid.Health = player.Character.Humanoid.MaxHealth
				-- (a raid's monsters have the rank's numbers; the one a hall's turn has picked out, a
				-- gilded one or a bounty, is stronger on purpose: server/HunterLive/DungeonTurns)
				for _, m in alive(room) do
					if not m.elite and not m.mid and not m.boss and not m.summoned and not m.turned and math.abs(m.hum.MaxHealth - Monsters.DEFS[m.kind].hp * TUNE.CURVE_HP[4] * Dungeon.twist(inst, "hp", 1) * (D.hallOf(inst)) * (D.raidScale(inst))) > 1 then
						curveOk = false
					end
				end
				local b = inst.boss
				if b and b.mid and b.room == room.index and not sawMid then
					sawMid = true
					local cine = nil
					for _, d in sentSince(n0, "cine") do
						if d.kind == "midBoss" then
							cine = d
						end
					end
					local m = b.m
					check(cine and type(cine.hold) == "number" and cine.hold <= 4.1 and cine.hold >= 1.5 and cine.staging and cine.title == b.name and type(cine.sub) == "string" and type(cine.at) == "table" and type(cine.look) == "table" and cine.monster == m.kind, "a mid-boss room: cine midBoss, its name, title, monster and hold", cine and cine.title)
					check(m.model:GetAttribute("Boss") == true and m.model:GetAttribute("Kind") == m.kind and m.model:GetAttribute("BossName") == b.name, "the mid-boss is marked for the camera (Boss, Kind) and named")
					check(type(b.name) == "string" and pack.bosses["mid_" .. inst.theme] ~= nil and b.name == pack.bosses["mid_" .. inst.theme].name, "it is the place's own mid-boss (Bosses.luau mid_" .. inst.theme .. ": " .. tostring(b.name) .. ")")
					-- held: it takes nothing, and does nothing
					local hp0 = m.hum.Health
					local through = D.guardHit(m, 5000)
					m.hum:TakeDamage(5000)
					midHeld = through == 0 and m.hum.Health == hp0 and m.model:FindFirstChild("Intro") ~= nil
					T.now += (cine and cine.hold or 4) + 0.1
					step(1)
					local through2 = D.guardHit(m, 10)
					midOpen = through2 == 10 and m.model:FindFirstChild("Intro") == nil
				end
				-- half of the wave down: the next
				local list = alive(room)
				local w0 = room.wave or 1
				local kill = math.max(1, math.ceil(#list / 2) + 1)
				for k = 1, math.min(kill, #list) do
					list[k].hum.Health = 0
				end
				step(2)
				if (room.wave or 1) > w0 then
					sawWave = true
					maxWave = math.max(maxWave, room.wave)
				end
				if (room.wave or 0) >= 3 then
					sawThird = true
				end
				if room.state == "active" and room.event == "collapse" then
					-- (a collapsing hall: through it)
					put(player.Character.HumanoidRootPart, CFrame.new(room.layout.center - Vector3.new(0, -3, room.layout.size.Y / 2 + 20)))
					step(1)
				end
				if room.state == "active" and room.restUntil then
					T.now = room.restUntil + 0.1
					step(1)
				end
			end
		end
		check(sawWave, string.format("a hall's monsters come in waves: half of one down, and the next pours in (up to wave %d)", maxWave))
		check(sawMid and midHeld, "while the camera has the mid-boss, it takes no harm (its guard and a ForceField)")
		check(midOpen, "and after its hold, blows get through")
		check(curveOk, string.format("a B-rank raid's monsters have %.2fx their kind's Health (times this run's twist and the owner's solo/party scaling)", TUNE.CURVE_HP[4]))
		-- (this run's twist: one or two, the same for the same seed, and not the same for every seed)
		do
			local seen, same = {}, true
			for seed = 1, 60 do
				local a, b = Dungeon.twistsFor(seed, 4), Dungeon.twistsFor(seed, 4)
				same = same and #a == #b and a[1] == b[1]
				for _, t in a do
					seen[t.id] = true
				end
			end
			local kinds = 0
			for _ in seen do
				kinds += 1
			end
			-- ("Two places" is said with them when the way in is another kind of place: it's no twist)
			local drawn = 0
			for _, t in inst.twists or {} do
				drawn += if t.id == "two" then 0 else 1
			end
			check(type(inst.twists) == "table" and drawn >= 1 and drawn <= 2 and type(inst.twists[1].name) == "string", "a walked raid draws a twist for the run (" .. tostring(inst.twists and inst.twists[1] and inst.twists[1].name) .. ")")
			check(same and kinds == #Dungeon.TWISTS, string.format("the same seed draws the same twist, and every twist comes up (%d of %d)", kinds, #Dungeon.TWISTS))
		end
		local _ = sawThird
		-- the boss room
		local room = inst.rooms[inst.at]
		local nB = #W.sent
		local nA = #W.all
		standIn(player, room)
		step(1)
		local boss = inst.boss
		local due = Loader.require(shared.Hunter.Scaling).EASE.normal.phases[4]
		check(room.kind == "boss" and boss and not boss.mid and boss.phases >= due, string.format("the boss room wakes with its boss, %s phases (at least %d at B on Medium)", tostring(boss and boss.phases), due))
		local cine = nil
		for _, d in sentSince(nB, "cine") do
			if d.kind == "bossIntro" then
				cine = d
			end
		end
		-- (one found asleep makes no entrance: its name, and a moment)
		check(cine and type(cine.hold) == "number" and cine.hold <= 7.5 and (cine.hold >= 4 or cine.asleep) and cine.staging and cine.title == boss.name and type(cine.at) == "table" and type(cine.look) == "table" and cine.rank == 4 and cine.monster == boss.kind and type(cine.scale) == "number", "cine bossIntro: at the boss, looking at the way in, its name, title, rank, monster, scale and hold", cine and cine.title)
		if boss then
			local m = boss.m
			check(m.model:GetAttribute("Boss") == true and m.model:GetAttribute("Kind") == m.kind, "the boss is marked for the camera (Boss, Kind)")
			-- during the hold: no harm in, no harm out
			local hp0 = m.hum.Health
			local through = D.guardHit(m, 1e6)
			m.hum:TakeDamage(1e6)
			local ctx = { now = T.now, onHit = function()
				W.hitDuringHold = true
			end, targets = function()
				return {}
			end, allies = function()
				return {}
			end, fx = function() end, move = function()
				W.movedDuringHold = true
			end, rand = function()
				return 0.1
			end }
			local proot = player.Character.HumanoidRootPart
			put(proot, CFrame.new(m.model.PrimaryPart.Position + Vector3.new(0, 0, 3)))
			MonsterAI.step(m, player, "player", proot.Position, 3, ctx)
			step(math.floor((cine.hold - 0.6) / 0.25))
			local bossMarks = 0
			for _, d in sentSince(nB, "telegraph") do
				if d.source == "boss" then
					bossMarks += 1
				end
			end
			check(through == 0 and m.hum.Health == hp0 and not W.hitDuringHold and not W.movedDuringHold and bossMarks == 0 and (m.blows or 0) == 0, "while the camera has the boss (3.5 s), it takes no harm and makes no move: no blow, no step, no marked ground")
			-- after: patterns, and it can be hurt
			-- (which pattern it opens with and when is the boss's own choice: it is watched until
			-- its first marked blow, for up to two minutes, not for a fixed 40 seconds)
			bossMarks = 0
			for _ = 1, 120 do
				step(1)
				bossMarks = 0
				for _, d in sentSince(nB, "telegraph") do
					if d.source == "boss" then
						bossMarks += 1
					end
				end
				if bossMarks > 0 then
					break
				end
			end
			-- (what the hold did was take every blow whole and unsoaked: 0, false. After it a
			-- blow gets through, or is soaked by something of the fight's own: an elite's shield,
			-- a rune circle, a brace against an ultimate, a raid boss's share. Those come and go
			-- with the dice; the hold being over does not)
			local got, soaked = D.guardHit(m, 10)
			check(bossMarks > 0 and (got > 0 or soaked == true) and (m.inertUntil or 0) <= T.now, string.format("after the hold it fights (%d marked blows) and can be hurt (%s of a blow of 10 gets through%s)", bossMarks, tostring(got), if soaked then ", the rest soaked" else ""))
			-- its phases
			local phases = {}
			for f = 1, 9 do
				m.hum.Health = m.hum.MaxHealth * (1 - f / 10)
				step(1)
				phases[boss.phase] = true
				-- (each change is shown first, the fight held for it)
				while inst.intro and T.now < inst.intro.untilT do
					step(1)
				end
			end
			local count = 0
			for _ in phases do
				count += 1
			end
			check(count == boss.phases, string.format("hurt, it goes through all %d of its phases", boss.phases))
			for _ = 1, 10 do -- (its last blow is shown first: 3.1 s)
				for _, x in alive(room) do
					x.hum.Health = 0
				end
				step(2)
			end
			local done = nil
			for _, d in sentSince(nB, "cine") do
				if d.kind == "gateCleared" then
					done = d
				end
			end
			check(inst.done and inst.state == "won" and done and type(done.at) == "table" and done.title == inst.title and done.rank == 4, "bringing it down clears the Gate: cine gateCleared at the boss room")
			check(life.battle == nil and life.battleDone and life.battleDone.outcome == "won" and W.finished == "won", "and the raid pays the life (" .. tostring(life.battleDone and life.battleDone.boss) .. ")")
			local _ = nA
			-- (the owner asked for a way out once it's cleared: a doorway of light in the boss room)
			local gate = inst.exitGate
			local prompt = inst.exitPrompt
			local last = inst.rooms[#inst.rooms]
			local inBoss = gate ~= nil and last ~= nil and math.abs(gate.CFrame.Position.X - last.layout.center.X) <= last.layout.size.X / 2 + 1 and math.abs(gate.CFrame.Position.Z - last.layout.center.Z) <= last.layout.size.Y / 2 + 1
			check(gate ~= nil and gate.Parent ~= nil and prompt ~= nil and inBoss, "a cleared Gate shows an EXIT doorway in the boss room, with a prompt to leave")
			if prompt and prompt.fire then
				prompt.fire(player)
			end
			check(D.of(player) == nil, "pressing the EXIT prompt takes the Hunter out at once")
		end
		leave(player)
	end
	-- a Gate lost: cine gateFailed
	local life2 = raidLife(7002, 2)
	local inst2, p2 = goIn(life2, 2)
	if inst2 then
		local n = #W.sent
		step(12)
		p2.Character.Humanoid.Health = 0
		D.onDown(p2)
		local failed = false
		for _, d in sentSince(n, "cine") do
			if d.kind == "gateFailed" then
				failed = true
			end
		end
		check(inst2.done and inst2.state == "lost" and failed, "a Gate lost: cine gateFailed")
		leave(p2)
	end
	-- the A and S Gates: a third wave
	for _, rank in { 5, 6 } do
		local lifeA = raidLife(7010 + rank, rank)
		local instA, pA = goIn(lifeA, rank)
		if instA then
			local waves = 0
			for _, r in instA.rooms do
				if r.kind == "halls" and not r.event and not r.mid then
					r.state = r.state
				end
			end
			step(12)
			local room = instA.rooms[1]
			waves = #(room.waves or {})
			check(waves == 3, string.format("%s: a plain hall has three waves (%d)", RANKS[rank], waves))
			-- two affixes on an S elite
			if rank == 6 then
				local two = false
				for _, r in instA.rooms do
					for _, m in r.monsters or {} do
						if m.affixes and m.affixes[2] then
							two = true
						end
					end
				end
				check(two, "S: its elites have two affixes")
			end
			leave(pA)
		end
	end
end

-- a Gate made to order: the walk's plan and its place, for a moment
local function ordered(theme: string, rank: number, rooms: { any }, seed: number): (any, any)
	local plan, themeFor = DB.plan, DB.themeFor
	DB.plan = function(info: any): { any }
		local out = {}
		for i, r in rooms do
			local c = table.clone(r)
			c.kind = c.kind or "halls"
			c.card = if c.kind == "boss" then #info.stages else 1
			c.boss = if c.kind == "boss" then info.stages[#info.stages].boss else info.stages[1].boss
			c.shape = c.shape or "hall"
			out[i] = c
		end
		return out
	end
	DB.themeFor = function()
		return theme
	end
	local life = raidLife(seed, rank)
	local inst, player = goIn(life, rank)
	DB.plan, DB.themeFor = plan, themeFor
	return inst, player
end

-- ── 4. elites ─────────────────────────────────────────────────────────────────
print("4. elites: every affix")
do
	local inst, player = ordered("fort", 5, { { shape = "hall" }, { kind = "boss" } }, 7101)
	if inst then
		step(12)
		local room = inst.rooms[1]
		local spot = room.layout.spawns[1]
		local function fresh(kind: string?): any
			local m = D.spawnInto(inst, room, spot, kind or "orc")
			m.hum.MaxHealth, m.hum.Health = 1000, 1000
			return m
		end
		-- shielded: the bubble soaks blows, breaks, leaves it open, and comes back once
		local m = fresh()
		D.makeElite(inst, m, "shielded")
		local shield = m.shieldHp
		local through = D.guardHit(m, shield * 0.4)
		check(shield > 0 and through == 0 and math.abs(m.shieldHp - shield * 0.6) < 1e-3 and m.model:FindFirstChild("Bubble") ~= nil, string.format("shielded: a bubble of %.0f soaks blows up", shield))
		local n = #W.sent
		through = D.guardHit(m, shield)
		local broke = false
		for _, d in sentSince(n, "shield") do
			if d.broke then
				broke = true
			end
		end
		check(math.abs(through - shield * 0.4) < 1e-3 and m.shieldHp == 0 and m.model:FindFirstChild("Bubble") == nil and broke and (m.exposedUntil or 0) > T.now, "it breaks (what's left of the blow gets through), and it is open for a moment")
		T.now += 16
		step(1)
		check((m.shieldHp or 0) > 0 and m.shieldHp <= shield * 0.5 + 1e-3 and m.model:FindFirstChild("Bubble") ~= nil, "it comes back once, at half")
		-- berserk: quicker the more it's hurt
		m = fresh()
		D.makeElite(inst, m, "berserk")
		local cd0, speed0, wind0 = m.def.cd, m.hum.WalkSpeed, MonsterAI.windOf(m)
		m.hum.Health = m.hum.MaxHealth * 0.15
		step(1)
		check(m.def.cd < cd0 * 0.7 and m.hum.WalkSpeed > speed0 * 1.4 and MonsterAI.windOf(m) < wind0, string.format("berserk: hurt, it strikes faster (%.2f s from %.2f), moves faster (%.0f from %.0f), winds up quicker", m.def.cd, cd0, m.hum.WalkSpeed, speed0))
		-- regenerating: mends unless it's being hit
		m = fresh()
		D.makeElite(inst, m, "regenerating")
		m.hum.Health = m.hum.MaxHealth * 0.5
		local h0 = m.hum.Health
		step(8)
		local mended = m.hum.Health - h0
		D.guardHit(m, 1, true)
		local h1 = m.hum.Health
		step(8)
		check(mended > m.hum.MaxHealth * 0.03 and math.abs(m.hum.Health - h1) < 1e-3, string.format("regenerating: it mends (%.0f in two seconds), and a crit stops it for a while", mended))
		-- summoner: calls a pair up, marked first
		m = fresh()
		D.makeElite(inst, m, "summoner")
		local before = #room.monsters
		local nA = #W.all
		T.now = m.summonAt + 0.01
		step(1)
		local ring = false
		for k = nA + 1, #W.all do
			if W.all[k].fx == "monster" and W.all[k].what == "summon" then
				ring = true
			end
		end
		step(6)
		local called = 0
		for k = before + 1, #room.monsters do
			if room.monsters[k].summoned then
				called += 1
			end
		end
		check(ring and called == 2, string.format("summoner: a ring on the floor, then two of its kin (%d)", called))
		-- armored and volatile (as before)
		m = fresh()
		D.makeElite(inst, m, "armored")
		check(m.armor ~= nil and m.armor < 1, "armored: light blows glance off it")
		m = fresh()
		D.makeElite(inst, m, "volatile")
		local nV = #W.sent
		m.hum.Health = 0
		step(1)
		local burst = false
		for _, d in sentSince(nV, "telegraph") do
			if d.source == "elite" then
				burst = true
			end
		end
		check(burst, "volatile: when it falls it bursts, the ring marked first")
		m = fresh()
		D.makeElite(inst, m, "swift", "vampiric")
		check(m.swift and m.vampiric and m.model:GetAttribute("Affixes") == "swift,vampiric" and string.find(m.model:GetAttribute("EliteName"), "Swift Vampiric", 1, true) ~= nil, "two affixes: both, and named for both (" .. tostring(m.model:GetAttribute("EliteName")) .. ")")
		leave(player)
	end
end

-- ── 5. the rooms where something happens ───────────────────────────────────────
print("5. hazards and events")
-- (these halls are ordered with an event in each: no hall's turn may take one's place,
-- server/HunterLive/DungeonTurns; the turns have tests/gate_turns_check)
local assign = Dungeon.Turns.assign
Dungeon.Turns.assign = function(): any
	return {}
end
do
	local function marks(from: number, source: string): { any }
		local out = {}
		for _, d in sentSince(from, "telegraph") do
			if d.source == source then
				table.insert(out, d)
			end
		end
		return out
	end
	-- the forge's lava cracks: marked, then they erupt and burn
	local inst, player = ordered("forge", 4, { { shape = "hall", event = "hazard" }, { kind = "boss" } }, 7201)
	if inst then
		local n = #W.sent
		step(12)
		local room = inst.rooms[1]
		local lines = room.layout.hazards or {}
		check(#lines > 0 and lines[1].shape == "line", string.format("the forge's hazard room has lava cracks marked on its floor (%d)", #lines))
		-- (stand on one)
		local h = lines[1]
		if h then
			put(player.Character.HumanoidRootPart, CFrame.new(h.at + h.dir * (h.length / 2) + Vector3.new(0, 3, 0)))
		end
		W.statuses = {}
		-- (which crack goes off when is the room's own choice, and the room's monsters shove:
		-- the Hunter is kept standing on this crack until it has gone off under them, for up
		-- to two minutes, not for a fixed 30 seconds)
		for _ = 1, 120 do
			if h then
				put(player.Character.HumanoidRootPart, CFrame.new(h.at + h.dir * (h.length / 2) + Vector3.new(0, 3, 0)))
				local hm = player.Character:FindFirstChildOfClass("Humanoid")
				if hm then
					hm.Health = hm.MaxHealth
				end
			end
			step(1)
			if table.find(W.statuses, "burn") ~= nil then
				break
			end
		end
		local ms = marks(n, "hazard")
		local landed = table.find(W.statuses, "burn") ~= nil
		check(#ms > 0 and ms[1].shape == "line" and ms[1].time >= 1, string.format("they erupt marked first (%d lines, %.1f s warning)", #ms, ms[1] and ms[1].time or 0))
		check(landed, "and standing in one when it goes off burns")
		leave(player)
	end
	for _, t in { { "ice", "circle", "chill" }, { "nest", "circle", "poison" }, { "mine", "drop", "stun" } } do
		local i2, p2 = ordered(t[1], 3, { { shape = "hall", event = "hazard" }, { kind = "boss" } }, 7202 + #t[1])
		if i2 then
			local n = #W.sent
			step(12)
			standIn(p2, i2.rooms[1], 60)
			step(30)
			local ms = marks(n, "hazard")
			check(#ms > 0 and ms[1].shape == "circle", string.format("%s: its hazard (%s) is marked before it lands (%d marks)", t[1], DB.HAZARDS[t[1]].name, #ms))
			leave(p2)
		end
	end
	-- the trap corridor: slot after slot, marked
	inst, player = ordered("crypt", 4, { { shape = "corridor", event = "corridor" }, { kind = "boss" } }, 7210)
	if inst then
		local n = #W.sent
		step(12)
		step(16)
		local ms = marks(n, "trap")
		local rolling = #ms >= 4 and ms[1].shape == "line"
		for k = 2, #ms do
			if ms[k].at[3] == ms[k - 1].at[3] then
				rolling = false
			end
		end
		check(rolling, string.format("the trap corridor: its blade slots go off one after another, each marked (%d)", #ms))
		leave(player)
	end
	-- an ambush: the way back shut, the drop marked, then they're there
	inst, player = ordered("fort", 4, { { shape = "hall" }, { shape = "hall", event = "ambush" }, { kind = "boss" } }, 7220)
	if inst then
		step(12)
		local first = inst.rooms[1]
		for _, m in alive(first) do
			m.hum.Health = 0
		end
		step(4)
		for _, m in alive(first) do
			m.hum.Health = 0
		end
		step(4)
		local room = inst.rooms[2]
		local n = #W.sent
		standIn(player, room)
		step(1)
		local ms = marks(n, "ambush")
		check(room.seal ~= nil and room.seal.CanCollide and #ms > 0 and #alive(room) == 0, string.format("ambush: the way back slams shut and where they'll drop is marked (%d)", #ms))
		step(7)
		check(#alive(room) == #ms, string.format("and then they drop in (%d)", #alive(room)))
		for _ = 1, 4 do
			for _, m in alive(room) do
				m.hum.Health = 0
			end
			step(3)
		end
		check(room.state == "cleared" and room.seal == nil, "cleared, the way back opens again")
		leave(player)
	end
	-- a collapsing hall: the way on open at once, rocks where you stand, through and it's done
	inst, player = ordered("cavern", 5, { { shape = "gallery", event = "collapse" }, { shape = "hall" }, { kind = "boss" } }, 7230)
	if inst then
		local n = #W.sent
		step(12)
		local room = inst.rooms[1]
		check(room.door == nil and room.collapseAt ~= nil, "a collapsing hall: the way on opens at once, and the time is counting")
		standIn(player, room, 60)
		step(16)
		check(#marks(n, "hazard") > 0, "rocks come down where you stand, marked first")
		-- (real stones: a shadow grows where one will land, it drops, lies as rubble, and is gone)
		local function named(name: string): { BasePart }
			local out = {}
			for _, d in inst.layout.model:GetDescendants() do
				if d.Name == name and d:IsA("BasePart") then
					table.insert(out, d)
				end
			end
			return out
		end
		check(#named("FallingRock") > 0, string.format("the roof's stones are real parts in the hall (%d lying there)", #named("FallingRock")))
		do
			local at = room.layout.center + Vector3.new(30, 0, 0)
			at = Vector3.new(at.X, room.layout.floorY, at.Z)
			local r0, s0 = #named("FallingRock"), #named("RockShadow")
			D.dropRock(inst, at, 7, 1.2, room.layout.floorY + room.layout.height - 1)
			local rocksNow, shadowsNow = named("FallingRock"), named("RockShadow")
			local mine = rocksNow[#rocksNow]
			check(#shadowsNow == s0 + 1 and #rocksNow == r0 + 1 and mine.CFrame.Position.Y > at.Y + 20 and mine.Transparency == 1 and not mine.CanCollide, "a stone starts hidden up by the roof, its shadow already on the floor (the warning)")
			step(5)
			local landed = mine.Parent ~= nil and math.abs(mine.CFrame.Position.Y - at.Y) < 8 and mine.Transparency == 0
			check(landed and #named("RockShadow") <= s0, "when its mark goes off it has landed, and its shadow is gone")
			step(math.ceil((D.ROCK_STAYS + 1.2) / 0.25))
			check(mine.Parent == nil, "a few seconds later the rubble is cleared away")
		end
		local view = nil
		for _, d in sentSince(n) do
			if type(d.dungeon) == "table" then
				view = d.dungeon
			end
		end
		check(view and view.room and view.room.timer ~= nil and string.find(view.objective, "coming down", 1, true) ~= nil, "the HUD has the countdown (" .. tostring(view and view.objective) .. ")")
		put(player.Character.HumanoidRootPart, CFrame.new(inst.rooms[2].layout.center + Vector3.new(0, 3, 0)))
		local c0 = W.crystals
		step(2)
		check(room.state == "cleared" and #alive(room) == 0 and W.crystals == c0, "through it: it comes down behind you, burying what's left (and what it had)")
		leave(player)
	end
	-- a mana surge: your mana flows, theirs too
	inst, player = ordered("throne", 4, { { shape = "hall", event = "surge" }, { kind = "boss" } }, 7240)
	if inst then
		step(12)
		local room = inst.rooms[1]
		standIn(player, room, 60)
		step(1)
		local driven = #alive(room) > 0
		for _, m in alive(room) do
			if not ((m.empoweredUntil or 0) > T.now) then
				driven = false
			end
		end
		check(player.Character:GetAttribute("ManaSurge") == 3 and driven, "a mana surge: a Hunter's mana flows three times as fast in there, and its monsters are driven on")
		for _ = 1, 4 do
			for _, m in alive(room) do
				m.hum.Health = 0
			end
			step(3)
		end
		check(room.state == "cleared" and player.Character:GetAttribute("ManaSurge") == nil, "cleared, it's over")
		leave(player)
	end
	-- a quiet room, a vault, a cage
	inst, player = ordered("grove", 4, { { shape = "rest", event = "rest" }, { shape = "vault", event = "vault" }, { shape = "hall", event = "rescue" }, { kind = "boss" } }, 7250)
	if inst then
		player.Character.Humanoid.Health = player.Character.Humanoid.MaxHealth * 0.3
		W.walking[player].potions = 0
		step(12)
		local room = inst.rooms[1]
		check(#alive(room) == 0 and player.Character.Humanoid.Health >= player.Character.Humanoid.MaxHealth * 0.69 and W.walking[player].potions == 1, "a quiet room: nothing in it, Health back and a potion for the road")
		step(18)
		check(room.state == "cleared", "and after a breath, the way on")
		local vault = inst.rooms[2]
		standIn(player, vault)
		step(1)
		local keepers = alive(vault)
		local allElite = #keepers >= 2
		for _, m in keepers do
			if not m.elite then
				allElite = false
			end
		end
		check(allElite, string.format("a vault: its keepers, every one an elite (%d)", #keepers))
		local chests = #(inst.chests or {})
		for _ = 1, 3 do
			for _, m in alive(vault) do
				m.hum.Health = 0
			end
			step(3)
		end
		check(vault.state == "cleared" and #(inst.chests or {}) >= chests + 2, string.format("cleared, its hoard: %d chests", #(inst.chests or {}) - chests))
		local cage = inst.rooms[3]
		standIn(player, cage)
		step(1)
		local cap = cage.captive
		check(cap and cap.r.kind == "captive" and cap.r.fighter == false, "a caged Hunter, out of the fight till it's over (" .. tostring(cap and cap.who.name) .. ")")
		for _ = 1, 4 do
			for _, m in alive(cage) do
				m.hum.Health = 0
			end
			step(3)
		end
		check(cage.state == "cleared" and #(inst.allies or {}) == 0 and inst.freed and inst.freed[1] and inst.freed[1].name == cap.who.name and cage.layout.cage.Parent == nil, "cleared: the cage goes, they thank you and leave: nobody comes along")
		leave(player)
	end
end

-- ── 6. story and practice Gates ────────────────────────────────────────────────
print("6. story and practice Gates are walked as written")
Dungeon.Turns.assign = assign
do
	local bad = {}
	local n = 0
	for _, src in { pack.storyDungeons or {}, pack.practiceGates or {} } do
		for id, story in src do
			n += 1
			local life = hunter(8000 + n, 3)
			local stages = {}
			for i = 1, #story.rooms do
				table.insert(stages, if i < #story.rooms then { kind = "halls", boss = "halls_c" } else { kind = "boss", boss = "orc_warlord" })
			end
			Battle.begin(sim, life, "orc_warlord", { stages = stages, story = id })
			local inst, player = goIn(life, 3)
			if not inst then
				table.insert(bad, id .. ": couldn't go in")
				continue
			end
			if #inst.rooms ~= #story.rooms or inst.raid then
				table.insert(bad, string.format("%s: %d rooms, written %d", id, #inst.rooms, #story.rooms))
			end
			-- (the Crown's Gate and its Rival: written week by week and class by class in CrownGates; what
			-- the door holds today is on the run itself, and every number in it is its own)
			local crown = id == "crown_gate" or id == "crown_rival"
			-- (the third act's Gate is a finished world of the Monarch who calls: its rooms are that one's, MeasureKings)
			local kings = id == "measure_3" or id == "measure_3r"
			if crown or kings then
				if not inst.storyDef or #inst.storyDef.rooms ~= #inst.rooms then
					table.insert(bad, id .. ": it isn't what is written for today")
				end
				story = inst.storyDef or story
			end
			for i, r in story.rooms do
				if type(r.name) == "string" and inst.rooms[i] and inst.rooms[i].name ~= r.name then
					table.insert(bad, id .. ": room " .. i .. " is " .. tostring(inst.rooms[i].name))
				end
			end
			step(12)
			local room = inst.rooms[1]
			local sr = story.rooms[1]
			if sr.count and not crown and #(room.monsters or {}) ~= sr.count then
				table.insert(bad, string.format("%s: room 1 has %d, written %d", id, #(room.monsters or {}), sr.count))
			end
			if #(room.waves or {}) > 1 or room.event then
				table.insert(bad, id .. ": waves or an event in a written room")
			end
			-- class trials (TrialGates) are made stronger on purpose: `trial.hp` times their own numbers
			-- (and set once for somebody ready for it, by its tier: inst.setFor, Scaling.setFor)
			local exam = type(story.trial) == "table" and story.trial.exam
			local want = if type(story.trial) == "table" and not exam then (story.trial.hp or 1) * Loader.require(shared.Hunter.Scaling).setFor(story.trial.lead or inst.setFor) else 1
			-- (a written room may ask for more of its own: `hp` times)
			want *= tonumber(sr.hp) or 1
			for _, m in room.monsters or {} do
				-- (a rank exam is set at the rank you hold: whatever lives in it is worth that rank)
				if exam then
					local times = m.hum.MaxHealth / Monsters.RANK_HP[story.trial.rank]
					if not m.elite and (times < 0.45 or times > 2) then
						table.insert(bad, string.format("%s: %s has %.1f times its rank's Health", id, m.kind, times))
						break
					end
				elseif not m.elite and not crown and math.abs(m.hum.MaxHealth - Monsters.DEFS[m.kind].hp * want) > math.max(1, Monsters.DEFS[m.kind].hp * want * 0.02) then
					table.insert(bad, string.format("%s: %s has %.0f Health, its own is %.0f", id, m.kind, m.hum.MaxHealth, Monsters.DEFS[m.kind].hp * want))
					break
				end
			end
			leave(player)
		end
	end
	check(n > 0 and #bad == 0, string.format("all %d: their rooms, names and counts as written, no waves, their monsters' own numbers", n), table.concat(bad, "; "))
end

-- ── 7. steering, and tactics ───────────────────────────────────────────────────
print("7. monsters find their way: round pillars, up ramps; and fight by rank")
do
	local m = { def = { size = 1 }, obstacles = { { x = 0, z = -20, r = 4 } } }
	local wp = MonsterAI.steer(m, Vector3.new(0, 3, 0), Vector3.new(0, 3, -40))
	check(math.abs(wp.X) >= 5 and wp.Z < 0 and wp.Z > -40, string.format("a pillar between it and you: it goes round (%.0f, %.0f)", wp.X, wp.Z))
	local clear = MonsterAI.steer(m, Vector3.new(30, 3, 0), Vector3.new(30, 3, -40))
	check(clear.X == 30 and clear.Z == -40, "nothing in the way: straight there")
	local ledge = { x0 = 40, x1 = 60, z0 = -80, z1 = -20, y = 8, ramps = { { foot = Vector3.new(10, 0, -30), top = Vector3.new(44, 8, -30) } } }
	local mm = { def = { size = 1 }, ledge = ledge }
	local up = MonsterAI.steer(mm, Vector3.new(0, 3, -60), Vector3.new(50, 11, -60))
	check(up == ledge.ramps[1].foot, "you up on a ledge: first to its ramp")
	local top = MonsterAI.steer(mm, Vector3.new(12, 3, -30), Vector3.new(50, 11, -60))
	check(top == ledge.ramps[1].top, "at the ramp's foot: up it")
	local okT = true
	for r = 2, 6 do
		local a, b = TUNE.TACTICS[r - 1], TUNE.TACTICS[r]
		if b.aggro < a.aggro or b.flank < a.flank or b.pressure < a.pressure then
			okT = false
		end
	end
	check(okT and TUNE.TACTICS[6].kite and TUNE.TACTICS[4].regroup and TUNE.TACTICS[1].flank == 0, "a Gate's monsters fight harder by rank: further aggro, a wider flank, pressure, regrouping, kiting")
	-- pressure: with company on you, it strikes again sooner
	local function orc(x: number): any
		local o = Npcs.spawnMonster(3, Vector3.new(x, 0, 0), 4242, "orc", true)
		put(o.model.PrimaryPart, CFrame.new(x, 3, 0))
		o.tactics = TUNE.TACTICS[6]
		o.def.sp = {}
		return o
	end
	local a, b2, c = orc(1), orc(-1), orc(0)
	local ctx = { now = T.now, onHit = function() end, targets = function()
		return {}
	end, allies = function(me: any, _r: number)
		local out = {}
		for _, o in { a, b2, c } do
			if o ~= me then
				table.insert(out, o)
			end
		end
		return out
	end, fx = function() end, move = function() end, rand = function()
		return 0.9
	end, whereIs = function()
		return Vector3.new(0, 3, 2)
	end }
	c.cool, c.busyUntil = 0, 0
	MonsterAI.step(c, {}, "civilian", Vector3.new(0, 3, 2), 2, ctx)
	check((c.pressed or 0) == 1 and c.cool - T.now < c.def.cd, string.format("pressure: with two of its pack on you, it comes again sooner (%.2f s, not %.2f)", c.cool - T.now, c.def.cd))
	for _, o in { a, b2, c } do
		Npcs.removeMonster(o)
	end
	MonsterAI.reset()
end

-- ── 8. the numbers ─────────────────────────────────────────────────────────────
print("8. the scaling, by rank (a rough walk: a Hunter at half their rank's caps, a two-star weapon of its grade)")
do
	-- a Hunter's chained blows (Hunter/Scaling: a typical Hunter's, the chain of four), at a fair share of the time spent striking, and on more than one at once
	local UPTIME, SPLASH, LAND, ENGAGED = 0.6, 2.0, 0.25, 3
	local function hunterOf(rank: number): (number, number)
		local life = hunter(9000 + rank, rank)
		local _ = life
		-- (the one damage model: a typical Hunter's unit of damage; a chain is 5.2 of them in 1.94 s)
		-- (and a typical Hunter's Vitality and armour: how much of a blow gets through, by rank)
		local through = ({ 0.8, 0.78, 0.74, 0.66, 0.6, 0.53 })[rank]
		return 2.68 * W.RANK_DMG[rank], RANK_HP[rank] * 1.25 / through
	end
	-- a rank's pack: the places' own monsters of the rank and the one under (a place with none of
	-- that rank sends the nearest it has: those aren't this rank's numbers, and aren't counted)
	local HALL = Loader.require(shared.Hunter.Scaling).HALL
	local function packOf(rank: number): (number, number, number)
		local hp, dmg, cd, n = 0, 0, 0, 0
		for _, theme in DB.themes do
			for _, k in DB.monstersFor(theme, rank) do
				local d = Monsters.DEFS[k]
				if d.rank <= rank and d.rank >= rank - 1 then
					hp += d.hp
					dmg += d.dmg
					cd += d.cd
					n += 1
				end
			end
		end
		-- (a hall's share of it: Scaling.HALL. The boss takes it off again)
		return hp / n * TUNE.CURVE_HP[rank] * HALL.hp[rank], dmg / n * TUNE.CURVE_DMG[rank] * HALL.dmg[rank], cd / n
	end
	local function hall(gate: number, who: number): (number, number)
		local dps, hp = hunterOf(who)
		local mhp, mdmg, cd = packOf(gate)
		local count = 0
		for _, w in TUNE.WAVES[gate] do
			count += math.floor(TUNE.PACK[gate] * w + 0.5)
		end
		local ttk = mhp / (dps * UPTIME * SPLASH)
		local engaged = 0
		local left = count
		for _ = 1, count do
			engaged += math.min(left, ENGAGED) * ttk
			left -= 1
		end
		return count * ttk, engaged * mdmg * LAND / cd / hp
	end
	print("        rank  halls  room (W x D)  pack (waves)   HP x  hit x | TTK one  blow %HP | a hall: time  harm %HP | a rank under: time  harm %HP | boss: HP      time")
	local prevBlow, sameOk, underOk, blows = 0, true, true, {}
	for rank = 1, 6 do
		local dps, hp = hunterOf(rank)
		local mhp, mdmg = packOf(rank)
		local t1, harm1 = hall(rank, rank)
		local t2, harm2 = hall(rank, math.max(1, rank - 1))
		local waves = {}
		for _, w in TUNE.WAVES[rank] do
			table.insert(waves, tostring(math.floor(TUNE.PACK[rank] * w + 0.5)))
		end
		local bossHp = mhp / HALL.hp[rank] * 1.6 * TUNE.BOSS_HP[rank]
		local bossT = bossHp / (dps * 0.5)
		local k = DB.SCALE[rank]
		print(string.format("        %s     %2d     %3.0f x %3.0f     %-12s  %.2f  %.2f | %5.2f s  %5.1f%%  | %6.1f s  %5.0f%%       | %6.1f s  %5.0f%%             | %8.0f %5.0f s", RANKS[rank], DB.HALLS[rank], 96 * k, 110 * k, table.concat(waves, "+"), TUNE.CURVE_HP[rank], TUNE.CURVE_DMG[rank], mhp / dps, mdmg / hp * 100, t1, harm1 * 100, t2, harm2 * 100, bossHp, bossT))
		blows[rank] = mdmg / hp
		if harm1 >= 1 then
			sameOk = false
		end
		if rank > 1 and harm2 < harm1 * 1.8 then
			underOk = false
		end
		prevBlow = mdmg / hp
	end
	local _ = prevBlow
	check(sameOk, "a Hunter of the Gate's rank, decently geared, comes through a hall hurt but standing (under their whole Health in harm, before potions and breathers)")
	check(underOk, "a Hunter a rank under takes far more harm (nearly twice or more): above your rank it's dangerous")
	check(blows[6] > blows[1] * 1.4, string.format("an S-rank monster's blow is a bigger share of an S-rank Hunter's Health than an E's is of an E's (%.1f%% against %.1f%%)", blows[6] * 100, blows[1] * 100))
end

if failures > 0 then
	print(string.format("\n%d check(s) failed.", failures))
	process.exit(1)
end
print("\nBigger, longer, harder Gates: the walk by rank, waves, mid-bosses, held introductions, affixes, events, story Gates as written.")
