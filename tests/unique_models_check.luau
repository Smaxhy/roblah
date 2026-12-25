--[[
	EVERY BOSS ITS OWN, AND NO KIND A RECOLOUR (Hunter/BossLooks over Hunter/Monsters), on
	@lune/roblox instances:
		lune run tests/unique_models_check
	  1. every boss has a look written for it: each place's boss at every rank it opens at, every
	     mid-boss, the classic bosses, the story's Gate bosses and the world bosses (their kinds as
	     server/HunterLive/WorldBoss's roster has them)
	  2. no two bosses look alike: a signature (its kind, its pieces, its palette) of its own, and
	     no two of the same kind with the same pieces in other colours
	  3. a look stays in its part budget (mid 30, boss 48, world 60) at its own rank and at S,
	     nothing it asks for dropped; the worst of each kind of boss is printed
	  4. a look goes on any kind: every kind dressed (a place's look, a mid-boss's and a made-up
	     id's) still stands on its root with its joints, every piece welded, massless, not
	     colliding; dressed again, it isn't doubled; its moving pieces hang on joints MonsterAnim
	     turns (Spin1.., LookWingR/L), and MonsterAnim rigs and animates them
	  5. the bosses are dressed where they are stood up: the Dungeon's boss and mid-boss, the
	     world bosses
	  6. the bestiary's families: no two kinds of a family are the same pieces in the same places
	     (tools/vfx/family_shape: an overlap of 0.8 or more of the same pieces is a recolour)
	Exit code 1 on any failure.
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local process = require("@lune/process")
local Loader = require("./loader")
local Shape = require("../tools/vfx/family_shape")
local I = roblox.Instance

local warnings = {}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	warn = function(...)
		table.insert(warnings, table.concat({ ... }, " "))
	end,
	task = { spawn = function() end, delay = function() end, wait = function() return 0 end },
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end, FindFirstChild = function()
				return nil
			end }
		elseif name == "Players" then
			return { GetPlayers = function()
				return {}
			end, LocalPlayer = nil }
		elseif name == "RunService" then
			return { RenderStepped = { Connect = function() end }, Heartbeat = { Connect = function() end } }
		end
		return {}
	end },
}
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Monsters = Loader.require(shared.Hunter.Monsters)
local BossLooks = Loader.require(shared.Hunter.BossLooks)
local Types = Loader.require(shared.Games.BitLeveling.DungeonTypes)
local Bosses = Loader.require(shared.Games.BitLeveling.Bosses)
local BossScenes = Loader.require(shared.Games.BitLeveling.BossScenes)
local okAnim, MonsterAnim = pcall(function()
	return Loader.require(client.MonsterAnim)
end)

local failures = 0
local function check(ok: boolean, msg: string, detail: string?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail and detail ~= "" then ": " .. detail else ""))
	if not ok then
		failures += 1
	end
end
local function list(t: { string }, n: number?): string
	local out = {}
	for i = 1, math.min(#t, n or 8) do
		table.insert(out, t[i])
	end
	return table.concat(out, "; ") .. (if #t > (n or 8) then string.format(" (+%d more)", #t - (n or 8)) else "")
end
local LETTERS = { "E", "D", "C", "B", "A", "S" }

-- ── 1. every boss has its own look ──
print("== every boss has a look of its own")
local ids = BossLooks.ids()
local have = {}
for _, id in ids do
	have[id] = true
end
local byGroup = {}
local unwritten, noKind = {}, {}
for _, id in ids do
	local info = BossLooks.info(id)
	local r = BossLooks.recipe(id)
	if not info or r.group == "unknown" then
		table.insert(unwritten, id)
	else
		byGroup[info.group] = (byGroup[info.group] or 0) + 1
		if not Monsters.DEFS[info.kind] then
			table.insert(noKind, id .. " " .. tostring(info.kind))
		end
	end
end
check(#unwritten == 0, "every boss BossLooks knows has a recipe written for it (none made up from its id)", list(unwritten))
check(#noKind == 0, "every boss stands on a monster kind that exists", list(noKind))
-- the places: every rank each opens at
local places, missingPlace = 0, {}
for _, t in Types.list do
	if t.boss and t.boss.kind then
		places += 1
		for _, r in Types.ownBossRanks(t) do
			local id = Types.bossId(t.id, r)
			if not have[id] then
				table.insert(missingPlace, id)
			end
		end
	end
end
local noRecipe = {}
for _, t in Types.list do
	if t.boss and t.boss.kind and not BossLooks.PLACE[t.id] then
		table.insert(noRecipe, t.id)
	end
end
check(#noRecipe == 0, string.format("all %d places with a boss have a look of their own", places), list(noRecipe))
check(#missingPlace == 0, string.format("every place's boss at every rank it opens at is dressed (%d)", byGroup.place or 0), list(missingPlace))
-- the mid-bosses: every mid_<place> Bosses names
local mids, missingMid = 0, {}
for id, b in Bosses do
	if type(id) == "string" and string.match(id, "^mid_") and type(b) == "table" and b.monster then
		mids += 1
		if not have[id] or not BossLooks.MID[string.sub(id, 5)] then
			table.insert(missingMid, id)
		end
	end
end
check(#missingMid == 0 and mids >= 54, string.format("all %d mid-bosses have a smaller look of their own", mids), list(missingMid))
-- the classic and story bosses: every boss with a scene that isn't a place's
local named, missingNamed = 0, {}
for id, scene in BossScenes.bosses do
	if not string.match(id, "^tb_") and type(scene) == "table" and scene.kind then
		named += 1
		if not BossLooks.BOSS[id] then
			table.insert(missingNamed, id)
		end
	end
end
check(#missingNamed == 0, string.format("all %d classic and story bosses have their own (%d classic, %d story)", named, byGroup.classic or 0, byGroup.story or 0), list(missingNamed))
check((byGroup.classic or 0) >= 22 and (byGroup.story or 0) >= 12, "at least 22 classic bosses and 12 story bosses")
-- the world bosses, as the server's roster has them
local src = fs.readFile("src/server/HunterLive/WorldBoss.luau")
local roster, wrong = 0, {}
for wid, kind in string.gmatch(src, '{ id = "([%w_]+)", kind = "([%w_]+)"') do
	roster += 1
	local w = BossLooks.WORLD[wid]
	if not w or w.kind ~= kind then
		table.insert(wrong, wid .. " (" .. kind .. ")")
	end
end
check(roster >= 6 and #wrong == 0, string.format("all %d world bosses have their own, on the kind the roster gives them", roster), list(wrong))

-- ── 2. no two alike ──
print("== no two bosses alike")
local sigs, dups = {}, {}
local own, ownDups = {}, {}
for _, id in ids do
	local sig = BossLooks.signature(id)
	if sigs[sig] then
		table.insert(dups, sigs[sig] .. " = " .. id)
	end
	sigs[sig] = id
	-- (the same kind with the same pieces of its own, in other colours: one place's ranks apart)
	local info = BossLooks.info(id)
	local r = BossLooks.recipe(id, 1)
	local keys = {}
	for _, spec in ipairs(r.recipe) do
		table.insert(keys, (string.gsub(spec, "%^%d", "")))
	end
	table.sort(keys)
	local k = (info and info.kind or "?") .. "|" .. table.concat(keys, ",")
	-- (a place's boss and a world-story boss are one look at every rank)
	local who = string.match(id, "^tb_(.+)_%a$") or string.match(id, "^(ws_.+)_%a$") or id
	if own[k] and own[k] ~= who then
		table.insert(ownDups, own[k] .. " = " .. who)
	end
	own[k] = who
end
check(#dups == 0, string.format("%d bosses, %d signatures (kind | pieces | palette): none shared", #ids, #ids - #dups), list(dups))
check(#ownDups == 0, "no two bosses of one kind wear the same pieces in other colours", list(ownDups))
-- a place's ranks grow: each rank up adds to the look
local flat = {}
for _, t in Types.list do
	local ranks = (t.boss and Types.ownBossRanks(t)) or {}
	for i = 2, #ranks do
		local a = BossLooks.recipe(Types.bossId(t.id, ranks[i - 1]), ranks[i - 1])
		local b = BossLooks.recipe(Types.bossId(t.id, ranks[i]), ranks[i])
		if #b.pieces <= #a.pieces then
			table.insert(flat, t.id .. " " .. LETTERS[ranks[i]])
		end
	end
end
check(#flat == 0, "a place's boss is grander at each higher rank it opens at", list(flat))

-- ── 3. budgets ──
print("== part budgets")
local over, worst = {}, {}
for _, id in ids do
	local info = BossLooks.info(id)
	if info and Monsters.DEFS[info.kind] then
		for _, rank in { info.rank, 6 } do
			local model = Monsters.build(info.kind)
			local ok, added, dropped = pcall(BossLooks.apply, model, id, { rank = rank, force = true, mid = info.group == "mid" })
			local budget = BossLooks.BUDGET[if info.group == "mid" then "mid" elseif info.group == "world" then "world" else "boss"]
			if not ok then
				table.insert(over, id .. " errors: " .. tostring(added))
			elseif added > budget or (dropped or 0) > 0 then
				table.insert(over, string.format("%s at %s: %d parts (%d dropped)", id, LETTERS[rank], added, dropped or 0))
			end
			if ok and rank == info.rank then
				local w = worst[info.group]
				if not w or added > w.n then
					worst[info.group] = { id = id, n = added, budget = budget }
				end
			end
		end
	end
end
check(#over == 0, "every look fits its budget at its own rank and at S, nothing dropped", list(over))
for _, g in { "place", "mid", "classic", "story", "world" } do
	local w = worst[g]
	if w then
		print(string.format("        worst %-8s %-22s %2d parts of %d", g, w.id, w.n, w.budget))
	end
end

-- ── 4. on any kind ──
print("== a look goes on any kind")
local broken = {}
local function joints(model: Model): { [string]: any }
	local j = {}
	for _, x in model:GetDescendants() do
		if x:IsA("Motor6D") then
			j[x.Name] = x
		end
	end
	return j
end
local spins, wings = 0, 0
-- (a look with a model of its own, Hunter/MonsterKit, takes the whole body's place: then it is the
-- NEW body's joints that must be whole, and the animator must be on them: below)
local MonsterKit = Loader.require(shared.Hunter.MonsterKit)
for i, kind in Monsters.ORDER do
	for _, id in { "tb_colosseum_s", "mid_clockwork", "tb_rift_s", "zz_nameless_" .. kind } do
		local model = Monsters.build(kind)
		local before = joints(model)
		local ok, added = pcall(BossLooks.apply, model, id, { rank = 6, mid = string.match(id, "^mid_") ~= nil })
		if not ok then
			table.insert(broken, kind .. " " .. id .. ": " .. tostring(added))
			continue
		end
		local root = model.PrimaryPart
		local after = joints(model)
		local why = nil
		if not root or not root.Parent then
			why = "lost its root"
		end
		if MonsterKit.forBoss(id) then
			local top = 0
			for name, j in after do
				if not (j.Part0 and j.Part1 and j.Part0:IsDescendantOf(model) and j.Part1:IsDescendantOf(model)) then
					why = "its new body's " .. name .. " joins nothing"
				elseif j.Part0 == root then
					top += 1
				end
			end
			if top == 0 then
				why = "its new body hangs on no root"
			end
		else
			for name in before do
				if not after[name] then
					why = "lost joint " .. name
				end
			end
		end
		if model:GetAttribute("BossLook") ~= id or not model:GetAttribute("BossDetail") then
			why = "not marked as dressed"
		end
		local n = 0
		for _, x in model:GetDescendants() do
			if x:IsA("BasePart") and x:GetAttribute("BossPiece") and not x:GetAttribute("KitWeapon") then
				n += 1
				if x.CanCollide or not x.Massless or x.Anchored then
					why = x.Name .. " collides, weighs or is anchored"
				end
				local held = false
				for _, c in x:GetChildren() do
					if c:IsA("WeldConstraint") and c.Part1 == x and c.Part0 and c.Part0:IsDescendantOf(model) then
						held = true
					end
				end
				for _, m in model:GetDescendants() do
					if m:IsA("Motor6D") and m.Part1 == x and m.Part0 and m.Part0:IsDescendantOf(model) then
						held = true
					end
				end
				if not held then
					why = x.Name .. " hangs on nothing"
				end
			elseif x:IsA("Motor6D") and x:GetAttribute("BossPiece") then
				if string.match(x.Name, "^Spin%dJoint$") then
					spins += 1
				elseif x.Name == "LookWingRJoint" or x.Name == "LookWingLJoint" then
					wings += 1
				else
					why = "a look joint MonsterAnim doesn't know: " .. x.Name
				end
			end
		end
		if n ~= added then
			why = string.format("%d pieces, said %d", n, added)
		end
		-- dressed again: the same, not doubled
		local again = BossLooks.apply(model, id, { rank = 6, force = true, mid = string.match(id, "^mid_") ~= nil })
		local m2 = 0
		for _, x in model:GetDescendants() do
			if x:IsA("BasePart") and x:GetAttribute("BossPiece") and not x:GetAttribute("KitWeapon") then
				m2 += 1
			end
		end
		if again ~= added or m2 ~= added then
			why = string.format("dressed twice: %d then %d (%d there)", added, again, m2)
		end
		if why then
			table.insert(broken, kind .. " as " .. id .. ": " .. why)
		end
	end
	local _ = i
end
check(#broken == 0, string.format("every one of %d kinds takes a place's look, a mid-boss's and a made-up one, and keeps its root and joints", #Monsters.ORDER), list(broken))
check(spins > 0 and wings > 0, string.format("moving pieces hang on Spin and LookWing joints (%d and %d)", spins, wings))
-- MonsterAnim: rigs a dressed boss with its look's joints, and turns them
if okAnim and MonsterAnim and MonsterAnim.rig and MonsterAnim.animate then
	local bad = {}
	for _, id in { "tb_rift_s", "tb_toybox_e", "tb_clockwork_s", "wb_cinderjaw" } do
		local info = BossLooks.info(id)
		local model = Monsters.build(info.kind)
		BossLooks.apply(model, id, { rank = 6 })
		local r = MonsterAnim.rig(model)
		if not r or r.look ~= id then
			table.insert(bad, id .. " not rigged with its look")
			continue
		end
		local ok, err = pcall(function()
			for t = 0, 2, 0.25 do
				MonsterAnim.animate(r, 1 / 30, t)
			end
		end)
		if not ok then
			table.insert(bad, id .. ": " .. tostring(err))
		elseif r.joints.Spin1 and r.joints.Spin1.Transform == roblox.CFrame.identity then
			table.insert(bad, id .. " its Spin1 stands still")
		end
	end
	-- a kind the client has rigged, then stood up as a boss with a body of its own: the client's
	-- rule (the look changed: rig again) leaves it on joints that are there, moving, with no error
	local seen, stiff = 0, {}
	for _, id in BossLooks.ids() do
		local info = BossLooks.info(id)
		if info and MonsterKit.forBoss(id) then
			seen += 1
			local model = Monsters.build(info.kind)
			local old = MonsterAnim.rig(model)
			BossLooks.apply(model, id, { rank = 6 })
			local r = old
			if not old or old.look ~= model:GetAttribute("BossLook") then
				r = MonsterAnim.rig(model)
			end
			local why = if not r then "no rig" elseif r == old then "still on its old rig" else nil
			for name, j in if r then r.joints else {} do
				if not (j.Parent and j:IsDescendantOf(model) and j.Part0 and j.Part1 and j.Part0:IsDescendantOf(model) and j.Part1:IsDescendantOf(model)) then
					why = "holds on to " .. name .. ", which is gone"
				end
			end
			if not why then
				-- (seen first, then it strikes: a blow counted before it is seen isn't played)
				local moved = {}
				local ok, err = pcall(function()
					MonsterAnim.animate(r, 1 / 30, 0)
					model:SetAttribute("Attacking", (model:GetAttribute("Attacking") or 0) + 1)
					for k = 1, 24 do
						MonsterAnim.animate(r, 1 / 30, k / 30)
						for name, j in r.joints do
							if (j.Transform.Position - roblox.Vector3.zero).Magnitude > 0.02 or j.Transform.LookVector.Z > -0.999 or j.Transform.UpVector.Y < 0.999 then
								moved[name] = true
							end
						end
					end
				end)
				local n = 0
				for _ in moved do
					n += 1
				end
				why = if not ok then tostring(err) elseif n < 2 then "stiff: " .. n .. " joints move" else nil
			end
			if why then
				table.insert(stiff, id .. ": " .. why)
			end
		end
	end
	check(#stiff == 0 and seen > 0, string.format("%d bosses with a body of their own: the animator is on the joints of the body they end up with, and moves them", seen), list(stiff))
	check(#bad == 0, "client/MonsterAnim rigs a dressed boss and turns what goes round it", list(bad))
else
	check(false, "client/MonsterAnim loads", tostring(MonsterAnim))
end

-- ── 5. dressed where they're stood up ──
print("== dressed where they're stood up")
local dungeon = fs.readFile("src/server/HunterLive/Dungeon.luau")
local world = fs.readFile("src/server/HunterLive/WorldBoss.luau")
local function between(s: string, a: string, b: string): string
	local i = string.find(s, a, 1, true)
	local j = i and string.find(s, b, i + #a, true)
	return if i and j then string.sub(s, i, j) else ""
end
local mid = between(dungeon, "local function spawnMid", "inst.boss = {")
local boss = between(dungeon, "local function spawnBoss", "inst.boss = {")
check(string.find(dungeon, "[BossLooks hook]", 1, true) ~= nil and string.find(dungeon, "BossLooks.apply", 1, true) ~= nil, "server/HunterLive/Dungeon has the BossLooks hook")
check(string.find(mid, "dressBoss(m.model", 1, true) ~= nil, "the Dungeon dresses its mid-boss")
check(string.find(boss, "dressBoss(m.model, room.bossId", 1, true) ~= nil, "the Dungeon dresses its boss by its id")
check(string.find(world, 'BossLooks.apply, model, "wb_"', 1, true) ~= nil, "server/HunterLive/WorldBoss dresses each world boss")

-- ── 6. the families ──
print("== the bestiary's families")
local audit = Shape.audit(Monsters)
local alike = {}
for _, row in audit.alike do
	table.insert(alike, string.format("%s: %s ~ %s %.2f", row.family, row.a, row.b, row.sim))
end
check(#alike == 0, string.format("%d kinds in %d families, %d pairs: none the same pieces in the same places", audit.kinds, audit.families, audit.pairs), list(alike))

if #warnings > 0 then
	print("warnings: " .. list(warnings, 6))
end
if failures > 0 then
	print(string.format("\n%d check(s) failed.", failures))
	process.exit(1)
end
print("\nEvery boss its own, and no kind a recolour.")
