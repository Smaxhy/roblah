--[[
	THE KINDS OF DUNGEON AND THEIR LAYOUTS (Games/BitLeveling/DungeonTypes, server/HunterLive/
	DungeonBuilder and its Themes/ folder, server/HunterLive/Dungeon, Engine/HunterWorld):
	  1. the catalogue: 50 or more kinds of place, each with its own name, lore, ranks, palette
	     (floor and walls no other place has), monsters that live there (Bestiary families, kinds
	     that exist, at every rank it opens at), hazard, mid-boss and boss (at every rank: in
	     Bosses.luau and BossScenes, its monster real and as tall as it says), layouts, codex page,
	     and its Gate's colours and rim
	  2. every kind built at every rank it opens at, with every layout it is laid out as (and as a
	     Red Gate's), within its part budget; the worst printed, by layout
	  3. every layout kind walked, live, start to finish, on a stand-in for the city: the way in
	     (cine gateEnter), each room woken by walking in, its waves cleared, its doors opened (a
	     fork's two, a maze room's dead ends, a dead end's chest), a fork's other side sealed, an
	     arena's rounds on one floor, a gauntlet run against its clock, a fall from the platforms
	     put back and paid for, a run of champions, the boss (cine bossIntro), the end (cine
	     gateCleared, the raid paid); the HUD's room count right the whole way
	  4. story and practice Gates are still walked as written (a chain, their own place)
	  5. Engine/HunterWorld gives every Gate a kind of place: over many lives every kind is
	     reached (the spread printed), Red Gates and Double Dungeons only fitting ones, each at a
	     rank it opens at; the raid card says what's inside and the news names it
		lune run tests/dungeon_types_check
	in parts, for a busy machine, the same rows: `part 1 4` to `part 4 4`, and `only <layout>` for each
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
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil and tostring(detail) ~= "" then ": " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end
local function list(t: { string }, n: number?): string
	local out = {}
	for i, v in t do
		if i > (n or 6) then
			table.insert(out, string.format("(+%d more)", #t - (n or 6)))
			break
		end
		table.insert(out, tostring(v))
	end
	return table.concat(out, "; ")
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
	for _ = 1, 50 do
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
			pcall(q.f, table.unpack(q.args, 1, q.args.n))
		end
	end
end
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
local Monsters = Loader.require(shared.Hunter.Monsters)
local Bestiary = Loader.require(shared.Hunter.Bestiary)
local Types = Loader.require(shared.Games.BitLeveling.DungeonTypes)
local BossScenes = Loader.require(shared.Games.BitLeveling.BossScenes)
local LoreExtra = Loader.require(shared.Games.BitLeveling.LoreExtra)
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local DB = Loader.require(server.HunterLive.DungeonBuilder)
local Dungeon = Loader.require(server.HunterLive.Dungeon)
-- (the owner's game counts down on the way in and pauses before each room wakes; these checks
-- walk the rooms on a test clock, so the waits are taken out here)
Dungeon.TUNING.ENTRY_WAIT, Dungeon.TUNING.APPROACH_WAIT = 0, 0
local MonsterAI = Loader.require(server.HunterLive.MonsterAI)

-- ── 1. the catalogue ─────────────────────────────────────────────────────────────
print("1. the kinds of dungeon")
local kinds = {}
for _, t in Types.list do
	if not t.breakOnly then
		table.insert(kinds, t)
	end
end
check(#kinds >= 50, string.format("%d kinds of dungeon (50 or more), and the street a break is fought in", #kinds))
do
	local have = {}
	for _, id in DB.themes do
		have[id] = true
	end
	local missing, names, seenName, looks, bad = {}, {}, {}, {}, {}
	local codex = {}
	for _, e in LoreExtra do
		codex[e.id] = e
	end
	for _, t in Types.list do
		if not have[t.id] then
			table.insert(missing, t.id)
		end
	end
	for _, id in DB.themes do
		if not Types.byId[id] then
			table.insert(missing, id .. " (not in the catalog)")
		end
	end
	check(#missing == 0, "every kind in the catalog is built by the builder, and every place the builder has is cataloged", list(missing))
	for _, t in kinds do
		local id = t.id
		local function no(what: string)
			table.insert(bad, id .. ": " .. what)
		end
		if seenName[t.name] then
			no("its name " .. t.name .. " is " .. seenName[t.name] .. "'s too")
		end
		seenName[t.name] = id
		if type(t.lore) ~= "string" or #t.lore < 40 or type(t.kind) ~= "string" then
			no("lore and what it is, in words")
		end
		if type(t.ranks) ~= "table" or #t.ranks == 0 then
			no("ranks")
		end
		local d = DB.describe(id)
		if not (d.title and d.lore and d.names and d.names.halls and #d.names.halls >= 3 and d.names.boss) then
			no("a title, lore and room names")
		end
		local hz = DB.HAZARDS[id]
		if not (hz and type(hz.name) == "string" and (hz.shape == "circle" or hz.shape == "line" or hz.shape == "drop") and type(hz.status) == "string") then
			no("a hazard")
		end
		local fams = t.families
		for _, f in fams or {} do
			if not Monsters.FAMILIES[f] or not Bestiary.FAMILIES[f] then
				no("a family that isn't in the Bestiary: " .. f)
			end
		end
		for _, r in t.ranks do
			local list = DB.monstersFor(id, r)
			if #list == 0 then
				no("no monsters at " .. RANKS[r])
			end
			for _, k in list do
				if not Monsters.DEFS[k] then
					no("a monster that doesn't exist: " .. k)
				end
			end
			local boss = Types.bossFor(id, r, false)
			local def = boss and pack.bosses[boss]
			local scene = boss and BossScenes.bosses[boss]
			if not (def and scene and Monsters.DEFS[scene.kind] and scene.theme == id) then
				no("no boss of its own at " .. RANKS[r] .. " (" .. tostring(boss) .. ")")
			elseif scene.rank ~= r then
				no(string.format("its %s boss %s is a %s-rank boss", RANKS[r], boss, RANKS[scene.rank] or "?"))
			end
			if scene and BossScenes.HEIGHT[scene.kind] and math.abs(BossScenes.HEIGHT[scene.kind] * scene.scale - scene.tall) > scene.tall * 0.03 then
				no(boss .. " is not as tall as it says")
			end
		end
		local mid = pack.bosses["mid_" .. id]
		if not (mid and mid.kind == "midboss" and Monsters.DEFS[mid.monster]) then
			no("a mid-boss")
		end
		if not codex["lx_dg_" .. id] then
			no("a codex page")
		end
		local look = Types.gateLook(id)
		if not (look and typeof(look.swirl) == "Color3" and typeof(look.rim) == "Color3" and type(look.hint) == "string") then
			no("its Gate's colors")
		end
		for _, l in t.layouts or {} do
			if not Types.LAYOUTS[l] then
				no("a layout nobody knows: " .. l)
			end
		end
		table.insert(names, id)
	end
	-- (the heights bosses are scaled by, against the models as they are built now)
	do
		local off = {}
		for kind, h in BossScenes.HEIGHT do
			local lo, hi = math.huge, -math.huge
			for _, p in Monsters.build(kind):GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 1 then
					local cf, z = p.CFrame, p.Size
					local half = (math.abs(cf.RightVector.Y) * z.X + math.abs(cf.UpVector.Y) * z.Y + math.abs(cf.LookVector.Y) * z.Z) / 2
					lo, hi = math.min(lo, cf.Position.Y - half), math.max(hi, cf.Position.Y + half)
				end
			end
			if math.abs((hi - lo) / h - 1) > 0.03 then
				table.insert(off, string.format("%s = %.3f", kind, hi - lo))
			end
		end
		check(#off == 0, "the bosses' models are as tall as BossScenes.HEIGHT says (put these there)", list(off, 40))
	end
	check(#bad == 0, string.format("each of the %d has its own name, lore, ranks, room names, hazard, monsters at every rank, a boss of its own at every rank (in Bosses and BossScenes, as tall as it says), a mid-boss, a codex page, its Gate's colors and layouts it knows", #kinds), list(bad, 10))
	-- (the Gate's rim: every hint is one the client draws)
	local src = fs.readFile("src/client/GateVfx.luau")
	local hints, unknownHint, swirls = {}, {}, {}
	for name in string.gmatch(src, "\n\t(%a+) = { n = ") do
		hints[name] = true
	end
	local sameLook = {}
	for _, t in kinds do
		local look = Types.gateLook(t.id)
		if look and not hints[look.hint] then
			table.insert(unknownHint, t.id .. " " .. tostring(look.hint))
		end
		local key = string.format("%d,%d,%d/%s", t.gate.swirl[1], t.gate.swirl[2], t.gate.swirl[3], t.gate.hint)
		if swirls[key] then
			table.insert(sameLook, t.id .. " = " .. swirls[key])
		end
		swirls[key] = t.id
	end
	check(#unknownHint == 0, "every kind's Gate rim is one client/GateVfx draws (GateVfx.HINTS)", list(unknownHint))
	check(#sameLook == 0, "no two kinds' Gates look the same (swirl and rim)", list(sameLook))
	-- palettes
	local seenLook = {}
	bad = {}
	for _, id in DB.themes do
		local l = DB.build({ theme = id, rank = 3, seed = 3, origin = Vector3.new(0, -900, 0), parent = I.new("Folder"), stages = { { kind = "halls" }, { kind = "boss", boss = "orc_warlord" } } })
		local floor, wall
		for _, d in l.model:GetDescendants() do
			if d:IsA("BasePart") and d.Name == "Floor" and not floor then
				floor = d
			elseif d:IsA("BasePart") and d.Name == "Wall" and not wall then
				wall = d
			end
		end
		local function c(p: any): string
			return if p then string.format("%s %d,%d,%d", p.Material.Name, math.floor(p.Color.R * 255), math.floor(p.Color.G * 255), math.floor(p.Color.B * 255)) else "?"
		end
		local k2 = c(floor) .. " / " .. c(wall)
		looks[id] = k2
		if seenLook[k2] then
			table.insert(bad, id .. " looks like " .. seenLook[k2])
		end
		seenLook[k2] = id
	end
	check(#bad == 0, string.format("no two of the %d places have the same floor and walls", #DB.themes), list(bad))
	local byRank = {}
	for r = 1, 6 do
		byRank[r] = {}
	end
	for _, t in kinds do
		for _, r in t.ranks do
			table.insert(byRank[r], t.id)
		end
	end
	for r = 1, 6 do
		print(string.format("        %s: %2d kinds  %s", RANKS[r], #byRank[r], table.concat(byRank[r], " ")))
		check(#byRank[r] >= 8, string.format("%s-rank Gates open onto %d kinds of place (8 or more)", RANKS[r], #byRank[r]))
	end
end

-- ── 2. every kind at every rank, every layout it has, in budget ──────────────────
print("2. every kind built at every rank it opens at, laid out every way it is laid out")
if not (process.args[1] == "only") then
	local over, broke, worst, used = {}, {}, {}, {}
	local count = 0
	local same, pairsN = {}, 0 -- (two halls of one shape in a row, and what stands in each)
	-- (a quarter of the kinds at a time, on a busy machine: ... dungeon_types_check part 1 4)
	local PART, OF = if process.args[1] == "part" then tonumber(process.args[2]) or 1 else 1, if process.args[1] == "part" then tonumber(process.args[3]) or 4 else 1
	-- (or only the places named: ... dungeon_types_check places funfair,opera)
	local NAMED = if process.args[1] == "places" then "," .. tostring(process.args[2]) .. "," else nil
	for kth, t in kinds do
		if kth % OF ~= PART % OF or (NAMED and not string.find(NAMED, "," .. t.id .. ",", 1, true)) then
			for _, kind in t.layouts do
				used[kind] = true
			end
			continue
		end
		for _, kind in t.layouts do
			used[kind] = true
			for _, rank in t.ranks do
				for _, gateKind in { "raid", "red" } do
					count += 1
					local plan = DB.plan({ rank = rank, kind = gateKind, seed = 7 + rank * 3 + #t.id, theme = t.id, layout = kind, stages = { { kind = "halls", boss = "halls_c" }, { kind = "boss", boss = Types.bossFor(t.id, rank, gateKind == "red") or "orc_warlord" } } })
					local into = I.new("Folder")
					local ok, layout = pcall(DB.build, { theme = t.id, rank = rank, seed = 5 + rank, origin = Vector3.new(0, -900, 0), parent = into, stages = plan, red = gateKind == "red" })
					if not ok then
						table.insert(broke, string.format("%s %s %s: %s", t.id, kind, RANKS[rank], tostring(layout)))
					else
						local budget = DB.budget(plan, rank)
						if layout.parts > budget then
							table.insert(over, string.format("%s %s %s %d > %d", t.id, kind, RANKS[rank], layout.parts, budget))
						end
						local got = layout.kind or "linear"
						if got ~= kind and not (kind == "rush" and rank < 5) and not (kind == "loop" and rank == 1 and got == "hub") and not (kind == "branch" and got == "linear") then
							table.insert(broke, string.format("%s asked %s, built %s", t.id, kind, got))
						end
						if #layout.rooms ~= #plan then
							table.insert(broke, string.format("%s %s: %d rooms for %d stages", t.id, kind, #layout.rooms, #plan))
						end
						local last = nil
						for _, room in layout.rooms do
							if room.ground then
								if last then
									pairsN += 1
									if last == room.ground then
										table.insert(same, string.format("%s %s %s: %s twice", t.id, kind, RANKS[rank], last))
									end
								end
								last = room.ground
							end
						end
						local share = layout.parts / budget
						if not worst[got] or share > worst[got].share then
							worst[got] = { share = share, text = string.format("%s %s-rank%s: %d parts of %d, %d lights", t.id, RANKS[rank], if gateKind == "red" then " Red Gate" else "", layout.parts, budget, layout.lights) }
						end
					end
					into:Destroy() -- (hundreds of Gates: never all of them at once)
				end
			end
		end
	end
	check(#broke == 0, string.format("%d builds: every kind, every rank, every layout it has, as a raid and a Red Gate", count), list(broke))
	check(#over == 0, "every one within its part budget (DungeonBuilder.budget)", list(over))
	check(#same == 0, string.format("courts, a maze's rooms and a tower's floors: the next one is never stood up like the last (%d in a row)", pairsN), list(same))
	for _, k in DB.LAYOUT_KINDS do
		check(used[k], "some kind of place is laid out as " .. k)
		if worst[k] then
			print(string.format("        the heaviest %-9s %s (%.0f%%)", k, worst[k].text, worst[k].share * 100))
		end
	end
end

-- ── 3. every layout walked ──────────────────────────────────────────────────────
-- a stand-in for the live city: monsters on plain bodies, players, the remote
local function fakeHum(hp: number, speed: number, model: any): any
	return {
		Health = hp, MaxHealth = hp, WalkSpeed = speed, HipHeight = 2, Parent = model,
		TakeDamage = function(self: any, n: number)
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
	put(root, CFrame.new(at + Vector3.new(0, 3, 0)))
	root.Parent = model
	model.PrimaryPart = root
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
	return { model = model, hum = fakeHum(100, 16, model), kind = kind, cool = 0 }
end
-- (who fights beside the Hunters: its party. Nobody is raised here)
function Npcs.beside(inst: any, _leads: boolean?): { any }
	return inst.allies or {}
end
function Npcs.removeResponder(r: any)
	pcall(function()
		r.model:Destroy()
	end)
end
local W = { sent = {}, all = {}, walking = {}, sessions = {}, finished = nil }
local S = {
	Engine = Engine, Content = pack, sessions = W.sessions,
	lifeResponse = function()
		return {}
	end,
	pushTo = function() end,
	HunterLive = { status = { apply = function() end } },
}
local L: any = {
	S = S, sim = sim, HW = HW, Npcs = Npcs, walking = W.walking,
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
		h.MaxHealth = 1000
		h.Health = 1000
		h.Parent = ch
		ch.Parent = workspace
		player.Character = ch
		W.walking[player] = W.walking[player] or {}
		return ch
	end,
	stopWalking = function() end,
	strikePlayer = function(_m: any, player: any, dmg: number): number
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.Health = math.max(1, h.Health - dmg)
		end
		return dmg
	end,
	dropCrystal = function() end,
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
local function standAt(player: any, p: Vector3)
	put(player.Character.HumanoidRootPart, CFrame.new(p + Vector3.new(0, 3, 0)))
end
local function standIn(player: any, layout: any)
	-- (just inside the way in, toward the middle)
	local near = layout.nearCF
	local at = if near then (near * CFrame.new(0, 0, -30)).Position else layout.center + Vector3.new(0, 0, layout.size.Y / 2 - 30)
	standAt(player, Vector3.new(at.X, layout.floorY, at.Z))
end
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
local function raidLife(seed: number, rank: number, typeId: string): any
	local life = hunter(seed, rank)
	local cfg = HW.config(pack)
	local _, mode = HW.modeOf(sim, life)
	local inc = HW.spawn(life, { cfg = cfg, mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = rank })
	inc.n = (HW.state(life).serial or 0) + 1
	inc.rank, inc.readRank = rank, rank
	inc.dungeon = typeId
	local id = "hw_raid_" .. RANKS[rank]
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
local function goIn(life: any): (any, any)
	players += 1
	local player = { Name = "Hunter" .. players, UserId = players, Parent = workspace }
	local session = { openingFinished = true, profile = { Data = { life = life } } }
	W.sessions[player] = session
	local ok = D.enter(player, session)
	local inst = if ok then D.of(player) else nil
	if inst and inst.layout.model then
		settle(inst.layout.model)
	end
	return inst, player
end

print("3. every layout walked, start to finish")
local WALK = {
	{ layout = "linear", theme = "toybox", rank = 1 },
	{ layout = "branch", theme = "mushroom", rank = 3 },
	{ layout = "descent", theme = "tomb", rank = 3 },
	{ layout = "climb", theme = "clockwork", rank = 4 },
	{ layout = "arena", theme = "colosseum", rank = 4 },
	{ layout = "maze", theme = "obsidian", rank = 5 },
	{ layout = "gauntlet", theme = "lavatube", rank = 4 },
	{ layout = "islands", theme = "skyisle", rank = 5 },
	{ layout = "rush", theme = "bastion", rank = 6 },
	{ layout = "hub", theme = "crypt", rank = 4 },
	{ layout = "loop", theme = "manor", rank = 4 },
	{ layout = "field", theme = "cavern", rank = 2 },
	{ layout = "shaft", theme = "mine", rank = 2 },
}
-- (one layout alone, while working on it: lune run tests/dungeon_types_check only <layout>)
local ONLY = if process.args[1] == "only" then process.args[2] elseif process.args[1] == "part" or process.args[1] == "places" then "none" else nil
for w, spec in WALK do
	if ONLY and spec.layout ~= ONLY then
		continue
	end
	local plan, layoutFor = DB.plan, DB.layoutFor
	DB.layoutFor = function()
		return spec.layout
	end
	local life = raidLife(9100 + w, spec.rank, spec.theme)
	local n0 = #W.sent
	local inst, player = goIn(life)
	DB.layoutFor = layoutFor
	local _ = plan
	local tag = string.format("%-8s (%s, %s)", spec.layout, spec.theme, RANKS[spec.rank])
	if not inst then
		check(false, tag .. ": can be gone into")
		continue
	end
	local okKind = inst.layoutKind == spec.layout and inst.theme == spec.theme
	check(okKind, tag .. ": walked as its layout, in its place", string.format("%s in %s", tostring(inst.layoutKind), tostring(inst.theme)))
	local enter = sentSince(n0, "cine")[1]
	check(enter and enter.kind == "gateEnter" and enter.sub == DB.describe(spec.theme).title, tag .. ": cine gateEnter names the place", enter and enter.sub)
	local bossId = inst.rooms[#inst.rooms].bossId
	check(bossId == Types.bossFor(spec.theme, spec.rank, false), tag .. ": the boss is the place's own (" .. tostring(bossId) .. ")")
	local fellHow, falls = "", 0
	local countOk, doorsOk, sealed, rounds, champions, annexChest, ran = true, true, false, 0, 0, false, false
	local guard = 0
	local lastAt = 0
	local anyOrder, waited, went = false, true, 0
	while not inst.done and guard < 900 do
		guard += 1
		local room = inst.rooms[inst.at]
		if not room then
			break
		end
		if room.state == "wait" and room.group and inst.layout.groups then
			-- (halls in any order: go into the last of them first; and with enough done, straight on)
			local g = inst.layout.groups[room.group]
			local to, past = room, nil
			for _, r2 in inst.rooms do
				if r2.group == room.group and r2.state == "wait" then
					to = r2
				elseif not past and r2.index > inst.at and r2.group ~= room.group then
					past = r2
				end
			end
			local shut = 0
			for _, d in g.doors do
				shut += if d.Parent then 1 else 0
			end
			if (g.done or 0) >= g.need then
				waited = waited and shut == 0
				to = past or to
			else
				waited = waited and shut == #g.doors
			end
			standIn(player, to.layout)
			step(1)
			local now2 = inst.rooms[inst.at]
			if to ~= room and now2 == to and now2.index == inst.at then
				anyOrder = true
			end
			room = now2
			went += 1
		end
		if room.state == "wait" then
			-- (a fork: the other side, now and then)
			local L2 = if room.alt and w % 2 == 0 then room.alt else room.layout
			standIn(player, L2)
			step(1)
			if room.alt and room.state == "active" and room.chose then
				sealed = true
			end
		end
		if room.state == "active" then
			player.Character.Humanoid.Health = player.Character.Humanoid.MaxHealth
			if inst.at ~= lastAt then
				lastAt = inst.at
				if room.arena and room.kind ~= "boss" then
					rounds += 1
				end
				if room.champion then
					champions += 1
				end
				-- (on the platforms, in every hall of them: step off one and fall. Past the first ten seconds, when
				-- a fall is free, and not straight after another)
				if room.layout.islands then
					local h, root = player.Character.Humanoid, player.Character.HumanoidRootPart
					local before, falls0 = h.Health, inst.falls or 0
					inst.startedAt, inst.fellAt = math.min(inst.startedAt, T.now - 20), nil
					-- (what it cost is read as the net puts you back: a hall may mend you in the same breath)
					local back, lost, free = D.fall.back, 0, nil
					D.fall.back = function(i: any, pl: any, to: any, f: any, line: any)
						local was = h.Health
						back(i, pl, to, f, line)
						lost, free = lost + (was - h.Health) / h.MaxHealth, f
					end
					standAt(player, room.layout.center + Vector3.new(0, -30, 0))
					step(1)
					-- (this rig keeps CFrame and Position apart: where it was put is the CFrame)
					local at = root.CFrame.Position
					D.fall.back = back
					put(root, root.CFrame)
					step(3)
					local solid = Dungeon.Fall.under(Dungeon.Fall.ground(inst), at)
					local caught = (inst.falls or 0) == falls0 + 1 and solid ~= nil and at.Y - solid < 5 and at.Y > room.layout.floorY - 2
					falls += 1
					if not caught or lost < 0.02 or lost > 0.15 then
						fellHow ..= string.format(" hall %d (%s): %d falls, %.1f over the floor, %.0f%% of Health (free: %s, Health %.0f then %.0f);", inst.at, tostring(room.event or (room.task and room.task.id) or "plain"), (inst.falls or 0) - falls0, at.Y - room.layout.floorY, lost * 100, tostring(free), before, h.Health)
					end
					standIn(player, room.layout)
				end
			end
			if inst.boss and inst.boss.room == room.index and room.holdUntil then
				T.now = room.holdUntil + 0.1
				step(1)
			end
			for _, m in alive(room) do
				m.hum.Health = 0
			end
			step(2)
			if room.state == "active" and (room.event == "collapse" or room.event == "gauntlet") then
				-- (through the way on)
				local ex = room.layout.exitCF
				standAt(player, (ex * CFrame.new(0, 0, -8)).Position)
				step(2)
				if room.event == "gauntlet" and room.state ~= "active" then
					ran = true
				end
			end
			if room.state == "active" and room.restUntil then
				T.now = room.restUntil + 0.1
				step(1)
			end
		end
		if room.state == "cleared" then
			-- (its doors are gone, a dead end's chest is there)
			if room.layout.door and room.layout.door.Parent then
				doorsOk = false
			end
			for _, d in room.layout.doors or {} do
				if d.Parent then
					doorsOk = false
				end
			end
			for _, a in room.annexes or {} do
				if a.kind == "chest" and a.opened then
					annexChest = true
				end
			end
			-- (the next room's arena round, after its quiet)
			local nxt = inst.rooms[inst.at]
			if nxt and nxt.readyAt then
				T.now = nxt.readyAt + 0.1
			end
		end
		local view = nil
		for k = #W.sent, math.max(1, #W.sent - 30), -1 do
			local d = W.sent[k].d
			if type(d) == "table" and type(d.dungeon) == "table" then
				view = d.dungeon
				break
			end
		end
		if view and view.room and view.room.count ~= #inst.rooms then
			countOk = false
		end
	end
	local cine = {}
	for _, d in sentSince(n0, "cine") do
		cine[d.kind] = true
	end
	check(inst.done and inst.state == "won" and life.battleDone and life.battleDone.outcome == "won", tag .. string.format(": walked to the end and won (%d rooms)", #inst.rooms), inst.state)
	check(cine.bossIntro and cine.gateCleared, tag .. ": cine bossIntro and gateCleared")
	check(countOk, tag .. ": the HUD's room count is the Gate's the whole way (" .. #inst.rooms .. ")")
	check(doorsOk, tag .. ": every cleared room's doors are open")
	if spec.layout == "branch" then
		check(sealed, tag .. ": walking into one side of the fork seals the other")
	elseif spec.layout == "arena" then
		check(rounds == #inst.rooms - 1 and inst.rooms[1].layout.center == inst.rooms[#inst.rooms].layout.center, tag .. string.format(": %d rounds on the one floor, then the boss", rounds))
	elseif spec.layout == "maze" then
		local annexes = 0
		for _, r in inst.rooms do
			annexes += #(r.annexes or {})
		end
		check(annexes > 0, tag .. string.format(": dead ends off the way through (%d)%s", annexes, if annexChest then ", a chest in one" else ""))
	elseif spec.layout == "gauntlet" then
		check(ran, tag .. ": a run against the clock, done by getting through")
	elseif spec.layout == "islands" then
		check(falls >= 3 and fellHow == "", tag .. string.format(": %d falls from the platforms, one in each hall of them: back on solid ground in a quarter of a second, once, for some Health", falls), falls .. " falls," .. fellHow)
	elseif spec.layout == "rush" then
		check(champions >= 3, tag .. string.format(": a run of champions (%d) before the boss", champions))
	elseif spec.layout == "climb" then
		local up = inst.rooms[#inst.rooms].layout.floorY > inst.rooms[1].layout.floorY + 30
		check(up, tag .. ": every floor above the last")
	elseif spec.layout == "hub" or spec.layout == "field" then
		check(anyOrder and went > 1, tag .. ": the halls are taken in the order you walk into them")
		check(waited, tag .. ": the way on stays shut until enough are done, then opens")
		if spec.layout == "field" then
			local left = 0
			for _, r in inst.rooms do
				left += if r.state == "skipped" then 1 else 0
			end
			check(left > 0, tag .. string.format(": %d grounds left alone on the way to the boss", left))
		end
	elseif spec.layout == "shaft" then
		local a, b = inst.rooms[1].layout, inst.rooms[2].layout
		local at = a.exitCF.Position
		check(b.floorY < a.floorY - 20 and math.abs(at.X - b.near.X) < 1 and math.abs(at.Z - b.near.Z) < 1, tag .. ": the hatch opens over the next floor's landing")
		check(D.hatchFor(inst, at + Vector3.new(10, 3, 0), b.center) ~= nil, tag .. ": a helper left above is sent to the hatch")
	elseif spec.layout == "descent" then
		local down = inst.rooms[#inst.rooms].layout.floorY < inst.rooms[1].layout.floorY - 30
		check(down, tag .. ": every hall below the last")
	end
	D.leave(player)
	step(30)
end

-- (run in parts, side by side, these two are part 1's: every row once over the lot)
local REST = process.args[1] == nil or process.args[1] == "part" and tonumber(process.args[2]) == 1 or process.args[2] == "none"
-- ── 4. story Gates ────────────────────────────────────────────────────────────────
print("4. story and practice Gates are walked as written")
if REST then
	local bad, n = {}, 0
	-- (the Gate behind the Crown is somewhere else every week: the place it has this week, not the first week's)
	local Crown = Loader.require(shared.Games.BitLeveling.CrownGates)
	local week = Crown.weeks[select(2, Crown.week(os.time()))]
	for _, src in { pack.storyDungeons or {}, pack.practiceGates or {} } do
		for id, story in src do
			n += 1
			local life = hunter(9300 + n, 3)
			local stages = {}
			for i = 1, #story.rooms do
				table.insert(stages, if i < #story.rooms then { kind = "halls", boss = "halls_c" } else { kind = "boss", boss = "orc_warlord" })
			end
			Battle.begin(sim, life, "orc_warlord", { stages = stages, story = id })
			local inst, player = goIn(life)
			if not inst then
				table.insert(bad, id .. ": couldn't go in")
				continue
			end
			-- (the endgame's raid is one of the four Monarchs' worlds, another one each hour)
			local place = if id == "crown_gate" then week.theme elseif id == "measure_3r" and string.sub(tostring(inst.theme), 1, 3) == "kw_" then nil else story.theme
			-- (the dungeon beneath is laid out its own way: HunterLive/Beneath)
			local laid = if id == "beneath_1" then "beneath" else "linear"
			if #inst.rooms ~= #story.rooms or inst.layoutKind ~= laid or (place and inst.theme ~= place) then
				table.insert(bad, string.format("%s: %d rooms (written %d), %s in %s", id, #inst.rooms, #story.rooms, tostring(inst.layoutKind), tostring(inst.theme)))
			end
			D.leave(player)
			step(30)
		end
	end
	check(n > 0 and #bad == 0, string.format("all %d: a chain of their own rooms, in their own place", n), list(bad))
end

-- ── 5. the incidents ────────────────────────────────────────────────────────────
print("5. every Gate the world opens opens onto a kind of place")
if REST then
	local cfg = HW.config(pack)
	local seen, bad, total, wrongKind = {}, {}, 0, {}
	local red, double = 0, 0
	for lifeN = 1, 120 do
		local life = hunter(20000 + lifeN, 3)
		local _, mode = HW.modeOf(sim, life)
		local district = sim:districtDef(life)
		for k = 1, 30 do
			local kind = if k % 10 == 0 then "red" elseif k % 10 == 5 then "double" else nil
			local inc = HW.spawn(life, { cfg = cfg, mode = mode, year = 3 + k % 10, district = district, districtId = life.district, rank = (k + lifeN) % 6 + 1, kind = kind })
			total += 1
			local t = inc.dungeon and Types.byId[inc.dungeon]
			if not t then
				table.insert(bad, "no place for a " .. RANKS[inc.rank] .. " " .. inc.kind)
				continue
			end
			seen[t.id] = (seen[t.id] or 0) + 1
			local opens = t.rankSet[inc.rank] or (inc.kind == "red" and t.redBosses and t.redBosses[inc.rank])
			if not opens then
				table.insert(bad, string.format("%s at %s", t.id, RANKS[inc.rank]))
			end
			if inc.kind == "red" then
				red += 1
				if not t.red then
					table.insert(wrongKind, t.id .. " as a Red Gate")
				end
			elseif inc.kind == "double" then
				double += 1
				if not t.double then
					table.insert(wrongKind, t.id .. " as a Double Dungeon")
				end
			end
			if inc.env ~= t.kind or inc.monster ~= t.foes then
				table.insert(bad, t.id .. ": the card's place and monsters aren't the place's")
			end
		end
	end
	local missing, spread = {}, {}
	for _, t in kinds do
		if not seen[t.id] and not t.plus then -- (above S: only an upgraded Hunter meets those, tests/dungeon_variety_check)
			table.insert(missing, t.id)
		end
		table.insert(spread, { id = t.id, n = seen[t.id] or 0 })
	end
	table.sort(spread, function(a, b)
		return a.n > b.n
	end)
	local line = {}
	for i, e in spread do
		table.insert(line, string.format("%s %d", e.id, e.n))
		if i % 9 == 0 then
			print("        " .. table.concat(line, ", "))
			line = {}
		end
	end
	if #line > 0 then
		print("        " .. table.concat(line, ", "))
	end
	check(#missing == 0, string.format("%d Gates over 120 lives reach every kind of place (%d Red Gates, %d Double Dungeons among them)", total, red, double), list(missing))
	check(#bad == 0, "each at a rank it opens at, the card's place and monsters its own", list(bad))
	check(#wrongKind == 0, "Red Gates and Double Dungeons open only onto places that can be one", list(wrongKind))
	-- the card and the news
	local life = hunter(31000, 3)
	local _, mode = HW.modeOf(sim, life)
	local inc = HW.spawn(life, { cfg = cfg, mode = mode, year = 5, district = sim:districtDef(life), districtId = life.district, rank = 3 })
	local tokens = HW.tokens(inc, cfg, "raid", life, 3)
	local t = Types.byId[inc.dungeon]
	check(t and string.find(tokens.gInside, t.name, 1, true) and (function()
		-- (the first sentence of its lore, when it is a short one: the codex page has the rest)
		local first = string.match(t.lore, "^(.-[%.!%?])%s") or t.lore
		return #first > 110 or string.find(tokens.gInside, first, 1, true) ~= nil
	end)() and #tokens.gInside < 170 and tokens.gDungeon == t.name, "the raid card's {gInside} names the place, with one short sentence of its lore", tokens.gInside)
	local raidText = sim.eventsById.hw_raid_C and sim.eventsById.hw_raid_C.text
	check(raidText and string.find(raidText, "{gInside}", 1, true), "the raid cards carry it (Events/Incidents)")
	inc.outcome = "cleared"
	local text = HW.headline(inc, cfg)
	check(t and string.find(text, t.name, 1, true), "the news names it: " .. text)
end

if failures > 0 then
	print(string.format("\n%d check(s) failed.", failures))
	process.exit(1)
end
print(string.format("\n%d kinds of dungeon, every one built, laid out and walked; every layout walked to its end; every Gate opens onto one.", #kinds))
