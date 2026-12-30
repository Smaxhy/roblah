--[[
	WALKED GATES, HIGH-DANGER AND DOUBLE (server/HunterLive/Dungeon.luau, DungeonBuilder.luau;
	Games/BitLeveling/DungeonTypes.DOUBLE), on @lune/roblox instances with a stand-in for the city:
	  1. High-Danger: a High-Danger life's Gate (HW.modeOf "crisis") has monsters with more Health
	     and a harder blow, more elites (two affixes from C up), one potion, less breath between
	     rooms, more rooms with something in them and no quiet room below S; the way in and the HUD
	     say HIGH-DANGER; a Normal life's Gate is exactly as it was
	  2. a Double Dungeon planned and built: the quiet hall, the black door, the long stair down,
	     the Hollow (its own palette), the room of three rules (the board, four lamps, a bell,
	     four watchers), within the part budget; the rules short and original
	  3. walked by two: nothing in the quiet hall, no way out, the black door pushed, the way back
	     closing behind them (cine doorCloses; a straggler brought through), the rules read out and
	     read on request to one; each rule broken and punished (the wardens, the cold, the lamps
	     out), the lamps lit in order to open the way, the Hollow's halls and boss, the Hollow Cache
	     opened by each for themselves, each life's own line on its record
	  4. the party falls in the rules room: no way out till then, and the watchers go with it
	  5. the Double Dungeons that open on the Blackpine instead: three S-rank packs in the forest,
	     then the black door
		lune run tests/walked_check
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
Loader.globals = {
	Instance = { new = newInstance }, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = Vector3,
	CFrame = CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	-- (the server's own clock: a boss's entrance is timed by it)
	workspace = { GetServerTimeNow = function()
		return T.now
	end },
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return replicated
		elseif name == "Workspace" then
			return workspace
		elseif name == "HttpService" then
			return { GenerateGUID = function()
				T.guid = (T.guid or 0) + 1
				return "guid-" .. T.guid
			end }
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
	root.Name = "HumanoidRootPart"
	put(root, CFrame.new(at))
	root.Parent = model
	model.PrimaryPart = root
	model.Parent = workspace
	local r = { model = model, hum = fakeHum(100, 16, model), kind = kind, cool = 0 }
	table.insert(Npcs.responders, r)
	return r
end
-- (who fights beside the Hunters: its party. Nobody is raised here)
function Npcs.beside(inst: any, _leads: boolean?): { any }
	return inst.allies or {}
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
do
	-- (what a chest held, counted and said: HunterLive's own install puts it there before the Gates)
	local ok, why = pcall(function()
		Loader.require(server.Opened).install(S)
	end)
	if not ok or not S.opened then
		print("  (rig) no server/Opened: " .. tostring(why))
		S.opened = { have = function() return {} end, tell = function() end }
	end
end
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


-- (every monster of a room put down; the boss's hold sat out)
local function clearRoom(inst: any, room: any, player: any)
	for _ = 1, 40 do
		if room.state ~= "active" or inst.done then
			return
		end
		if player.Character then
			player.Character.Humanoid.Health = player.Character.Humanoid.MaxHealth
		end
		for _, m in alive(room) do
			m.hum.Health = 0
		end
		T.now = math.max(T.now, (room.holdUntil or 0) + 0.1, (room.restUntil or 0) + 0.1)
		step(2)
		if room.state == "active" and (room.event == "collapse" or room.event == "gauntlet") then
			put(player.Character.HumanoidRootPart, CFrame.new(room.layout.center - Vector3.new(0, -3, room.layout.size.Y / 2 + 20)))
			step(1)
		end
	end
end
local function promptNamed(action: string, from: number?): any
	local found = nil
	for k = from or 1, #prompts do
		local p = prompts[k]
		if p.ActionText == action then
			found = p
		end
	end
	return found
end
local function moveTo(player: any, p: Vector3)
	put(player.Character.HumanoidRootPart, CFrame.new(p))
end

-- ── 1. HIGH-DANGER: the same Gate, worse ─────────────────────────────────────────
print("1. High-Danger: a walked raid's monsters, elites, potions and breath")
do
	local Z = Dungeon.DANGER
	check(type(Z) == "table" and #Z.hp == 6 and #Z.dmg == 6 and Z.potions < TUNE.POTIONS and Z.breath < 1 and Z.elites >= 1 and Z.eliteChance > 0, "Dungeon.DANGER: Health and damage by rank, one more elite, likelier, fewer potions, less breath")
	local okHp, okDmg = true, true
	for r = 1, 6 do
		if not (Z.hp[r] > 1 and (r == 1 or Z.hp[r] >= Z.hp[r - 1])) then
			okHp = false
		end
		if not (Z.dmg[r] > 1 and (r == 1 or Z.dmg[r] >= Z.dmg[r - 1])) then
			okDmg = false
		end
	end
	check(okHp and okDmg, "every rank's monsters take more putting down and hit harder, more so the higher the rank")
	-- the plan: one more room with something in it, no quiet room below S; Normal is as it was
	local card = { { kind = "halls", boss = "halls_c", name = "goblins" }, { kind = "boss", boss = "orc_warlord" } }
	local same, more, noRest = true, 0, true
	local evN, evC = 0, 0
	for rank = 1, 6 do
		for seed = 1, 20 do
			local a = DB.plan({ rank = rank, kind = "raid", seed = seed, stages = card })
			local b = DB.plan({ rank = rank, kind = "raid", seed = seed, stages = card, mode = "normal" })
			local c = DB.plan({ rank = rank, kind = "raid", seed = seed, stages = card, mode = "crisis" })
			for i, st in a do
				local o = b[i]
				if not o or o.event ~= st.event or o.shape ~= st.shape or o.mid ~= st.mid then
					same = false
				end
			end
			local na, nc = 0, 0
			for i, st in a do
				if st.event and st.event ~= "rest" and st.event ~= "vault" and st.event ~= "rescue" then
					na += 1
				end
			end
			for i, st in c do
				if st.event and st.event ~= "rest" and st.event ~= "vault" and st.event ~= "rescue" then
					nc += 1
				end
				-- (the easy side of a fork may be one: you choose it, DungeonForks)
				if st.event == "rest" and rank < 6 and not st.branch then
					noRest = false
				end
			end
			evN += na
			evC += nc
			if nc > na then
				more += 1
			end
		end
	end
	check(same, "Normal plans exactly as before (mode \"normal\" or none: the same rooms, shapes and events)")
	check(evC > evN and more > 60, string.format("High-Danger plans more rooms with something in them (%d against %d over 120 Gates)", evC, evN))
	check(noRest, "High-Danger has no quiet room before the boss below S")
	-- walked: the same C-rank Gate for a Normal life and a High-Danger one
	local function walk(mode: string): (any, any, any)
		local life = raidLife(9100, 3)
		HW.state(life).mode = mode
		local n0 = #W.sent
		local inst, player = goIn(life, 3)
		return inst, player, n0
	end
	-- (no hall of these two has a turn of its own: one of them, the twins, has twice the Health on purpose)
	local assign = Dungeon.Turns.assign
	Dungeon.Turns.assign = function(): any
		return {}
	end
	local nInst, nPlayer = walk("normal")
	local dInst, dPlayer, d0 = walk("crisis")
	Dungeon.Turns.assign = assign
	check(nInst and dInst and nInst.mode == "normal" and not nInst.danger and dInst.mode == "crisis" and dInst.danger == true, "the dungeon takes the host life's world (HW.modeOf): normal, and crisis for High-Danger")
	if nInst and dInst then
		local nw, dw = W.walking[nPlayer], W.walking[dPlayer]
		check(nw.potions == TUNE.POTIONS and dw.potions == Z.potions and dPlayer.Character:GetAttribute("Potions") == Z.potions, string.format("potions: %d in Normal, %d in High-Danger", nw.potions, dw.potions))
		-- the tag: the way in and the HUD
		local cine, view, said = nil, nil, false
		for _, d in sentSince(d0) do
			if d.fx == "cine" and d.kind == "gateEnter" then
				cine = d
			elseif type(d.dungeon) == "table" then
				view = d.dungeon
			elseif d.fx == "story" and string.find(d.line or "", "HIGH%-DANGER") then
				said = true
			end
		end
		check(cine and cine.danger == true and view and view.danger == true and view.mode == "crisis" and said, "the way in says HIGH-DANGER (cine gateEnter danger, the HUD's view danger and mode, a line)")
		-- the first hall's monsters: Health and blow
		step(14)
		local nRoom, dRoom = nInst.rooms[1], dInst.rooms[1]
		local okNum = true
		local seen, off = 0, {}
		local function say(m, hp, dmg)
			table.insert(off, string.format("%s %s: Health %.1f of %.1f, blow %.2f of %.2f", tostring(m.kind), tostring(m.affix or m.captain or m.arrived or ""), m.hum.MaxHealth, hp, m.def.dmg, dmg))
		end
		for _, m in alive(dRoom) do
			if not m.elite and not m.mid and not m.boss then
				local def = Monsters.DEFS[m.kind]
				-- (and this run's twist on top: Dungeon.twist)
				local dHp, dDmg = D.raidScale(dInst, dRoom)
				local hHp, hDmg = D.hallOf(dInst) -- (a hall's own share: Scaling.HALL)
				dHp *= hHp
				dDmg *= hDmg
				local want = def.hp * TUNE.CURVE_HP[3] * Z.hp[3] * Dungeon.twist(dInst, "hp", 1) * dHp
				if math.abs(m.hum.MaxHealth - want) > 1 or math.abs(m.def.dmg - def.dmg * TUNE.CURVE_DMG[3] * Z.dmg[3] * Dungeon.twist(dInst, "dmg", 1) * dDmg) > 0.01 then
					okNum = false
					say(m, want, def.dmg * TUNE.CURVE_DMG[3] * Z.dmg[3] * Dungeon.twist(dInst, "dmg", 1) * dDmg)
				end
				seen += 1
			end
		end
		for _, m in alive(nRoom) do
			if not m.elite and not m.mid and not m.boss then
				local def = Monsters.DEFS[m.kind]
				if math.abs(m.hum.MaxHealth - def.hp * TUNE.CURVE_HP[3] * Dungeon.twist(nInst, "hp", 1) * (D.hallOf(nInst)) * (D.raidScale(nInst, nRoom))) > 1 then
					okNum = false
					say(m, def.hp * TUNE.CURVE_HP[3] * Dungeon.twist(nInst, "hp", 1) * (D.hallOf(nInst)) * (D.raidScale(nInst, nRoom)), 0)
				end
			end
		end
		check(seen > 0 and okNum, string.format("a High-Danger C-rank Gate's monsters: %.2fx Health and %.2fx damage on top of the curve; Normal's as before", Z.hp[3], Z.dmg[3]), table.concat(off, " | "))
		-- the breath: let a hall clear and see what comes back
		local function breathOf(inst: any, player: any): number
			local room = inst.rooms[inst.at]
			local h = player.Character.Humanoid
			h.Health = h.MaxHealth * 0.3
			local before = h.Health
			for _, m in alive(room) do
				m.hum.Health = 0
			end
			for _ = 1, 30 do
				if room.state ~= "active" then
					break
				end
				for _, m in alive(room) do
					m.hum.Health = 0
				end
				h.Health = before
				step(2)
			end
			return (h.Health - before) / h.MaxHealth
		end
		local nb, db = breathOf(nInst, nPlayer), breathOf(dInst, dPlayer)
		check(math.abs(nb - TUNE.BREATH[3]) < 0.01 and math.abs(db - TUNE.BREATH[3] * Z.breath) < 0.01, string.format("the breath between rooms: %.0f%% of Health in Normal, %.0f%% in High-Danger", nb * 100, db * 100))
		leave(nPlayer)
		leave(dPlayer)
	end
	-- elites over many halls: likelier, more of them, two affixes from C up
	local function elites(mode: string, rank: number): (number, number, number)
		local made, two, halls = 0, 0, 0
		for k = 1, 6 do
			local life = raidLife(9300 + k * 7 + rank, rank)
			HW.state(life).mode = mode
			local inst, player = goIn(life, rank)
			if inst then
				step(14)
				local room = inst.rooms[inst.at]
				halls += 1
				for _, m in room.monsters or {} do
					if m.elite then
						made += 1
						if m.affixes and m.affixes[2] then
							two += 1
						end
					end
				end
				leave(player)
			end
		end
		return made, two, halls
	end
	local nm, n2 = elites("normal", 4)
	local dm, d2 = elites("crisis", 4)
	check(dm > nm and d2 > 0 and n2 == 0, string.format("B-rank halls: %d elites in Normal (%d with two affixes), %d in High-Danger (%d with two)", nm, n2, dm, d2))
end

-- ── 2. A DOUBLE DUNGEON: planned and built ──────────────────────────────────────
print("2. a Double Dungeon, planned and built: the quiet hall, the black door, the Hollow, the rules")
local DOUBLE = Loader.require(shared.Games.BitLeveling.DungeonTypes).DOUBLE
do
	check(type(DOUBLE) == "table" and #DOUBLE.rules == 3 and #DOUBLE.lamps == 3 and type(DOUBLE.palette) == "table" and type(DOUBLE.reward) == "table", "DungeonTypes.DOUBLE: the Hollow's name, palette, three rules, the lamps' order, the reward")
	-- the rules are short, original and kind to read: nothing from a canon temple
	local banned = { "god", "worship", "statue", "commandment", "pray", "praise", "kneel", "cartenon", "temple", "kill", "blood", "die" }
	local okWords, okShort = true, true
	for _, r in DOUBLE.rules do
		local t = string.lower(r.text .. " " .. (r.why or ""))
		for _, w in banned do
			if string.find(t, "%f[%a]" .. w .. "%f[%A]") then
				okWords = false
			end
		end
		if #r.text > 48 then
			okShort = false
		end
	end
	check(okWords and okShort, "the rules are short (48 letters at most) and original: no gods, no statues, no worship, no commandments, nothing gory")
	local card = { { kind = "halls", boss = "halls_b", name = "goblins" }, { kind = "boss", boss = "orc_warlord" } }
	local okPlan = true
	for rank = 1, 6 do
		for seed = 1, 10 do
			local plan = DB.plan({ rank = rank, kind = "double", seed = seed, stages = card })
			if #plan ~= DB.HALLS[rank] + 2 or plan[1].event ~= "quiet" or plan[2].event ~= "rules" or plan[#plan].kind ~= "boss" or plan[1].layout ~= "double" or plan[1].level ~= 1 or plan[2].level ~= 2 or plan[#plan].level ~= 2 then
				okPlan = false
			end
		end
	end
	check(okPlan, "planned: the quiet hall, the room of three rules, the Hollow's halls (one more than the rank's), its boss room; laid out \"double\"")
	local over, okLook, okBuilt = {}, true, true
	local partsBy = {}
	for _, rank in { 1, 3, 6 } do
		for _, theme in { "cavern", "crypt", "snowfield", "tomb" } do
			local plan = DB.plan({ rank = rank, kind = "double", seed = rank * 3 + #theme, stages = card })
			local layout = DB.build({ theme = theme, rank = rank, seed = rank + #theme, origin = Vector3.new(0, -900, 0), parent = I.new("Folder"), stages = plan, kind = "double" })
			partsBy[rank] = math.max(partsBy[rank] or 0, layout.parts)
			if layout.parts > DB.budget(plan, rank) then
				table.insert(over, string.format("%s %s %d > %d", RANKS[rank], theme, layout.parts, DB.budget(plan, rank)))
			end
			local r1, r2 = layout.rooms[1], layout.rooms[2]
			if layout.kind ~= "double" or not layout.double or #layout.rooms ~= #plan or r1.level ~= 1 or r2.level ~= 2 then
				okBuilt = false
			end
			-- down: the Hollow lies well under the first floor
			if not (r1.floorY - r2.floorY >= 40) then
				okBuilt = false
			end
			if not (r1.door and r1.door:GetAttribute("BlackDoor") == true) or not r1.quiet then
				okBuilt = false
			end
			-- the rules room's set
			local R = r2.rules
			if not R or not R.board or #R.lamps ~= 4 or #(R.order or {}) ~= 4 or not R.bell or #R.watchers ~= 4 then
				okBuilt = false
			else
				local gui = R.board:FindFirstChild("Rules")
				local rows = 0
				for _, c in (gui and gui:GetChildren()) or {} do
					if c:IsA("TextLabel") and string.find(c.Name, "^Rule") then
						rows += 1
					end
				end
				if rows ~= 3 then
					okBuilt = false
				end
				-- (never standing in the order they're lit in)
				local ord = R.order or DOUBLE.lamps
				local inOrder = true
				for k = 1, 4 do
					inOrder = inOrder and R.lamps[k].id == ord[k]
				end
				if inOrder then
					okBuilt = false
				end
			end
			-- the Hollow's own look: its walls are the palette's, the first hall's are the place's
			local pw = DOUBLE.palette.wall
			local function wallsOf(holder: any): (number, number)
				local hollow, other = 0, 0
				for _, p in holder:GetDescendants() do
					if p:IsA("BasePart") and p.Name == "Wall" then
						local c = p.Color
						local close = math.abs(c.R * 255 - pw[1] * 1.3) < 3 and math.abs(c.G * 255 - pw[2] * 1.3) < 3 and math.abs(c.B * 255 - pw[3] * 1.3) < 3
						if close then
							hollow += 1
						else
							other += 1
						end
					end
				end
				return hollow, other
			end
			local h1, o1 = wallsOf(r1.holder)
			local h2, o2 = wallsOf(r2.holder)
			-- (the stair down to the Hollow is the Hollow's own: its two side walls are black stone)
			if not (h2 > 0 and o2 == 0 and o1 > h1 and h1 <= 2) then
				okLook = false
			end
		end
	end
	check(okBuilt, "built: the quiet hall up top with the black door, a long stair down (40 studs or more), the rules room with its board (three rules), four lamps (never in order), a bell and four watchers' plinths")
	check(okLook, "the Hollow has its own palette (black stone, cold light, silver), the quiet hall the place's own")
	check(#over == 0, string.format("within the part budget (the most: E %d, C %d, S %d parts)", partsBy[1] or 0, partsBy[3] or 0, partsBy[6] or 0), table.concat(over, "; "))
end

-- (a Double Dungeon opens on the quiet hall or on the Blackpine, by its Gate's own roll: Gates are
-- walked until one opens the way a section needs; the ones that don't, their Hunter falls in)
local function doubleGate(base: number, rank: number, grove: boolean): any
	for k = 0, 15 do
		local life = raidLife(base + k * 7, rank, "hw_double_")
		local p0, n0 = #prompts, #W.sent
		local inst, player = goIn(life, rank)
		if inst and (inst.rooms[1].layout.grove == true) == grove then
			return { inst = inst, player = player, life = life, p0 = p0, n0 = n0 }
		elseif inst then
			player.Character.Humanoid.Health = 0
			D.onDown(player)
			for _ = 1, 40 do
				if inst.done then
					break
				end
				step(4)
			end
			T.now += 60
			step(4)
		end
	end
	return nil
end

-- ── 3. A DOUBLE DUNGEON, WALKED BY TWO ───────────────────────────────────────────
print("3. a Double Dungeon walked by two Hunters: the door closes, the rules, the way on, the reward")
;(function()
	local G = doubleGate(9500, 3, false)
	local inst, host, hostLife, p0, n0 = G and G.inst, G and G.player, G and G.life, G and G.p0, G and G.n0
	check(inst ~= nil and inst.kind == "double" and inst.layoutKind == "double", "a Double Dungeon's card walked in: a Double Dungeon, laid out as one", inst and inst.layoutKind)
	if not inst then
		return
	end
	-- a second Hunter comes in with the host
	local friendLife = hunter(9499, 3)
	friendLife.battleWith = tostring(hostLife.id)
	local inst2, friend = goIn(friendLife, 3)
	check(inst2 == inst, "a second Hunter walks in with the host")
	-- the quiet hall: nothing comes
	step(14)
	local r1 = inst.rooms[1]
	check(r1.state == "active" and #alive(r1) == 0 and r1.waitPush, "the quiet hall: nothing in it, the way on waits")
	local view = nil
	for _, d in sentSince(n0) do
		if type(d.dungeon) == "table" then
			view = d.dungeon
		end
	end
	check(view and string.find(view.objective or "", "black door"), "the HUD says what to do: push the black door", view and view.objective)
	-- no way out
	local nL = #W.sent
	D.leave(host)
	step(2)
	local refused = false
	for _, d in sentSince(nL) do
		if d.fx == "story" and string.find(d.line or "", "closed") then
			refused = true
		end
	end
	check(D.of(host) == inst and inst.players[host] == "in" and refused, "there is no way out: pulling out is refused")
	step(40)
	check(r1.state == "active", "the quiet hall waits as long as nobody pushes the door")
	local push = promptNamed("Push the black door", p0)
	check(push ~= nil and push.fire ~= nil, "the black door has a prompt: Push the black door")
	if push then
		push.fire(host)
	end
	step(4)
	check(r1.state == "cleared" and r1.pushed and r1.door == nil, "pushed: the black door opens on the stair down")
	-- down into the Hollow: the host walks in, the friend dawdles on the stair
	local r2 = inst.rooms[2]
	local nC = #W.sent
	moveTo(host, r2.layout.center + Vector3.new(0, 3, r2.layout.size.Y / 2 - 20))
	moveTo(friend, r1.layout.center + Vector3.new(0, 3, 0))
	step(2)
	check(r2.state == "active" and r2.rules and r2.rules.phase == "closing", "the room of three rules wakes when someone walks in")
	step(14)
	local fr = friend.Character.HumanoidRootPart.Position
	local inside = math.abs(fr.X - r2.layout.center.X) <= r2.layout.size.X / 2 and math.abs(fr.Z - r2.layout.center.Z) <= r2.layout.size.Y / 2
	check(r2.rules.phase == "posted" and r2.closedSeal and r2.closedSeal.Parent ~= nil and inside, "the way back closes behind them; whoever was still on the stair is brought through")
	local cines, posted = 0, false
	for _, d in sentSince(nC) do
		if d.fx == "cine" and d.kind == "doorCloses" and type(d.at) == "table" and type(d.look) == "table" then
			cines += 1
		end
		if d.fx == "story" and string.find(d.line or "", "Rule 3") then
			posted = true
		end
	end
	check(cines == 2, "the door-closes cutscene plays for both (cine doorCloses: at, look)", cines)
	-- (the rules are read out a moment later, one line every couple of seconds)
	step(50)
	for _, d in sentSince(nC) do
		if d.fx == "story" and string.find(d.line or "", "Rule 3") then
			posted = true
		end
	end
	check(posted, "the rules are read out once the door has shut")
	local st = r2.rules
	check(#st.watchers == 4 and #alive(r2) == 0, "four watchers stand on their plinths, not counted among the room's monsters")
	local w1 = st.watchers[1]
	local okStill = w1 and w1.watcher and w1.busyUntil == math.huge and w1.def.aggro == 0 and w1.model:GetAttribute("Watcher") == true
	check(okStill, "a watcher never moves or attacks (inert, no aggro), and is marked for the client")
	-- each reads the rules for themselves
	local nR = #W.sent
	local read = promptNamed("Read the rules", p0)
	if read then
		read.fire(friend)
	end
	-- (the owner's board reads one rule every 3 seconds, each headed RULE n)
	step(32)
	local toFriend, toHost = 0, 0
	for k = nR + 1, #W.sent do
		local s = W.sent[k]
		if s.d.fx == "story" and (string.find(s.d.line or "", "^Rule") or string.find(s.d.who or "", "^RULE")) then
			if s.p == friend then
				toFriend += 1
			else
				toHost += 1
			end
		end
	end
	check(read and toFriend == 3 and toHost == 0, "the board reads the rules to whoever asks, and only to them")
	-- RULE 3: never strike a watcher
	local nB = #W.sent
	local through = w1.guard(w1, 500, false, friendLife)
	check(through == 0 and st.breaks == 1 and st.broken.watchers == 1 and st.by[friend] == 1, "a blow on a watcher does nothing to it, and breaks the third rule (the striker's on record)")
	local marked, said = false, false
	for _, d in sentSince(nB) do
		if d.fx == "telegraph" and d.source == "hazard" then
			marked = true
		end
		if d.fx == "story" and string.find(d.line or "", "wardens wake") then
			said = true
		end
	end
	check(#alive(r2) > 0 and marked and said, string.format("punished: the wardens wake (%d of them), cold falls where the striker stands", #alive(r2)))
	-- the lamps can't be lit while the wardens are up
	-- (the owner shuffles the lamp order each run and the board gives a clue: the room's own order)
	local ORDER = (r2.layout.rules and r2.layout.rules.order) or DOUBLE.lamps
	check(not D.double.light(inst, r2, ORDER[1], host), "while the wardens are up, no lamp can be lit")
	for _, m in alive(r2) do
		m.hum.Health = 0
	end
	T.now += 4
	step(4)
	-- RULE 1: a lamp out of order
	check(D.double.light(inst, r2, ORDER[1], host) and st.lit == 1, "the first lamp (the room's first) lights")
	D.double.light(inst, r2, ORDER[3], host)
	check(st.breaks == 2 and st.broken.lamps == 1 and st.lit == 0 and #alive(r2) > 0, "a lamp out of order breaks the first rule: the lamps go out, the wardens wake")
	for _, m in alive(r2) do
		m.hum.Health = 0
	end
	T.now += 4
	step(4)
	-- RULE 2: the bell
	st.nextBell = T.now
	local nBell = #W.sent
	step(2)
	local rang = false
	for _, d in sentSince(nBell) do
		if d.fx == "bell" then
			rang = true
		end
	end
	check(rang and st.bell ~= nil, "the bell rings (fx bell), and everyone must stand still")
	step(4)
	moveTo(host, host.Character.HumanoidRootPart.Position + Vector3.new(6, 0, 0))
	step(2)
	check(st.breaks == 3 and st.broken.bell == 1 and st.by[host] == 2 and st.by[friend] == 1, "moving while it rings breaks the second rule (the host, who moved, has now broken two)")
	for _, m in alive(r2) do
		m.hum.Health = 0
	end
	T.now += 6
	step(6)
	-- the bell again, everyone still: nothing broken
	st.nextBell = T.now
	step(16)
	check(st.breaks == 3 and st.bell == nil, "standing still while it rings breaks nothing")
	-- following them opens the way
	for k, id in ORDER do
		D.double.light(inst, r2, id, if k == 2 then friend else host)
	end
	check(r2.solved and st.lit == #ORDER and #ORDER == 4 and #st.watchers == 0, "the lamps lit in order (by either Hunter): solved, and the watchers crumble")
	step(4)
	check(r2.state == "cleared" and r2.door == nil, "the way on opens")
	-- the Hollow's halls and its boss
	local guard = 0
	while not inst.done and guard < 60 do
		guard += 1
		local room = inst.rooms[inst.at]
		if not room then
			break
		end
		if room.state == "wait" or room.state == "cleared" then
			local at = room.layout.center + Vector3.new(0, 3, room.layout.size.Y / 2 - 30)
			moveTo(host, at)
			moveTo(friend, at + Vector3.new(4, 0, 0))
			step(2)
		end
		clearRoom(inst, room, host)
		step(2)
	end
	check(inst.done and inst.state == "won", "the Hollow's halls and its boss: the Gate is cleared", inst.state)
	-- the reward: the Hollow Cache, each opens their own
	local cache = nil
	for _, c in inst.chests or {} do
		if c.rare == "hollow" then
			cache = c
		end
	end
	check(cache ~= nil and cache.model:GetAttribute("Chest") == "hollow", "a rare reward stands by the boss: the Hollow Cache")
	if cache then
		local logs0 = #hostLife.log
		check(D.openChest(cache, host) and D.openChest(cache, friend) and not D.openChest(cache, host), "each Hunter opens it for themselves, once")
		local gotRare = false
		for k = logs0 + 1, #hostLife.log do
			if string.find(tostring(hostLife.log[k].text), "Hollow Cache") then
				gotRare = true
			end
		end
		check(gotRare and (HW.state(hostLife).counts.hollowCaches or 0) == 1, "it pays out a rare weapon (three stars or more) and the record counts it")
	end
	-- the record: each life's own line
	local function noted(life: any, pat: string): boolean
		for _, e in life.log do
			if string.find(tostring(e.text), pat) then
				return true
			end
		end
		return false
	end
	check(noted(hostLife, "You broke them 2 times") and noted(friendLife, "You broke one of them once") and (HW.state(hostLife).counts.doubleWalked or 0) == 1 and (HW.state(friendLife).counts.doubleWalked or 0) == 1, "each life's record notes the Double Dungeon, with the rules they broke themselves")
	leave(host)
	leave(friend)
end)()

-- ── 4. a Double Dungeon lost in the rules room: nothing left behind ───────────────
print("4. a Double Dungeon where the party falls: no way out till then, nothing left behind")
;(function()
	local G = doubleGate(9650, 2, false)
	local inst, player, p0 = G and G.inst, G and G.player, G and G.p0
	if not inst then
		check(false, "a Double Dungeon to walk")
		return
	end
	step(14)
	local push = promptNamed("Push the black door", p0)
	if push then
		push.fire(player)
	end
	step(4)
	local r2 = inst.rooms[2]
	moveTo(player, r2.layout.center + Vector3.new(0, 3, r2.layout.size.Y / 2 - 20))
	step(20)
	local watchers = table.clone(r2.rules and r2.rules.watchers or {})
	check(#watchers == 4, "the watchers stand")
	D.leave(player)
	step(2)
	check(D.of(player) == inst and not inst.done, "still no way out")
	player.Character.Humanoid.Health = 0
	D.onDown(player)
	for _ = 1, 30 do
		step(4)
	end
	check(inst.done and inst.state == "lost", "the party falls: the raid is lost", inst.state)
	T.now += 60
	step(4)
	local left = 0
	for _, m in watchers do
		if table.find(Npcs.monsters, m) then
			left += 1
		end
	end
	check(left == 0, "the watchers go with the Gate")
end)()

-- ── 5. Blackpine: the other first floor of a Double Dungeon ───────────────────────
print("5. Blackpine: a Double Dungeon that starts in the forest, S-rank whatever the card says")
;(function()
	local G = doubleGate(9800, 2, true)
	local inst, player = G and G.inst, G and G.player
	check(inst ~= nil, "some Double Dungeons open on the Blackpine")
	if not inst then
		return
	end
	local p0 = #prompts
	step(14)
	local r1 = inst.rooms[1]
	local low, seen, waves = {}, 0, {}
	local function look()
		for _, m in alive(r1) do
			seen += 1
			waves[m.wave or 0] = true
			if (tonumber(m.model:GetAttribute("Rank")) or m.rank or 0) < 6 then
				table.insert(low, tostring(m.kind or m.model.Name) .. " " .. tostring(m.model:GetAttribute("Rank")))
			end
		end
	end
	look()
	check(#(r1.waves or {}) == 3 and seen >= 4, string.format("three packs, the first of %d", seen))
	check(not D.double.push(inst, r1, player), "the black door can't be pushed while they hunt you")
	for _ = 1, 60 do
		if r1.huntDone then
			break
		end
		player.Character.Humanoid.Health = player.Character.Humanoid.MaxHealth
		for _, m in alive(r1) do
			m.hum.Health = 0
		end
		T.now += 1
		step(2)
		look()
	end
	check(r1.huntDone and waves[1] and waves[2] and waves[3], "all three come, one after another, and end")
	check(#low == 0, "every one of them is S-rank", low[1])
	local push = promptNamed("Push the black door", p0)
	check(push ~= nil and push.fire ~= nil, "then the black door has its prompt")
	if push then
		push.fire(player)
		step(4)
		check(r1.pushed, "and opens")
	end
end)()

print(if failures == 0 then "\nall walked-Gate checks passed" else string.format("\n%d FAILED", failures))
process.exit(if failures == 0 then 0 else 1)
