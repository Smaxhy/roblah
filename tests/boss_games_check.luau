--[[
	BOSS MOMENTS IN WALKED FIGHTS (server/HunterLive/BossGames.luau; Dungeon.luau's end boss;
	WorldBoss.luau's moments are played in tests/events_check). On @lune/roblox instances and a
	clock the test moves:
	  1. every boss family has 2 or 3 moments, the same as the life-sim's turn fights
	     (Engine/FightTurns.GAMES), and each phase change brings the next one
	  2. WEAPONS LOCKED (struggle): won alone and in fours (more Hunters, more pushes needed),
	     failed, timed out; taps faster than the limit don't count; nobody outside it can tap
	  3. WEAK POINTS: the lit point hit from its side, in order; a blow from the far side or out
	     of reach doesn't count; one miss is allowed, two lose it; nothing done ends it; the points
	     turn with the boss; a colossus's stand at a Hunter's reach over the floor
	  4. RUNE CIRCLE: the order is shown first (steps then don't count), then stepped; a wrong
	     rune starts the order again (one already lit is no mistake); four Hunters share the steps
	  5. POWER CRYSTALS: they mend the boss while standing; blows break them (a heavy one counts
	     double); out of reach doesn't count; broken all, won; standing at the end, lost
	  6. what winning and losing does (stagger, open, shield off, blast; hurt, angrier, mended),
	     and every moment ends by its time whatever is done: never a lock; stop() takes its parts
	  7. a walked Gate's end boss (Dungeon, on the harness of tests/dungeon_scale_check): its
	     phase changes bring the moments (fx bossGame to every Hunter in it), played through
	     D.gameTap and D.gameHit: alone (a brute: WEAPONS LOCKED won, WEAK POINTS let go) and with
	     four Hunters (a construct: WEAK POINTS and RUNE CIRCLE won together, POWER CRYSTALS let
	     go); while one runs its marked-ground blows wait; what it does is applied; bringing the
	     boss down mid-moment ends it and leaves no parts
	  8. the scenes of an end boss (its entrance, its change, the last blow), on the server's side:
	     held as long as told, nobody hurt or moved, no blow marked; one voice doesn't skip it for
	     four, three do, once; somebody leaving mid-scene leaves nobody stuck; a boss everyone has
	     met is short; the room is over only after the fall
		lune run tests/boss_games_check
	Exit code 1 on any failure.
]]

local roblox = require("@lune/roblox")
local process = require("@lune/process")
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
local function newInstance(class: string, parent: any?): any
	if class == "ProximityPrompt" then
		local p: any = { ClassName = class }
		p.Triggered = { Connect = function(_, fn)
			p.fire = fn
			return { Disconnect = function() end }
		end }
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
	TweenInfo = { new = function(...)
		return { ... }
	end },
	game = { GetService = function(_, name)
		if name == "TweenService" then
			-- (a part that glides: it is where it is going at once)
			return { Create = function(_, on, _info, props)
				return { Cancel = function() end, Play = function()
					for k, v in props do
						on[k] = v
					end
				end }
			end }
		elseif name == "HttpService" then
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
-- (@lune/roblox keeps a part's Position apart from its CFrame: here whatever is placed has both)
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
local function flat(v: any): any
	return Vector3.new(v.X, 0, v.Z)
end

local Engine = Loader.require(shared.Engine)
local pack = Loader.pack(shared)
local sim = Engine.new(pack)
local HW = Loader.require(shared.Engine.HunterWorld)
local FightTurns = Loader.require(shared.Engine.FightTurns)
local Monsters = Loader.require(shared.Hunter.Monsters)
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local BossGames = Loader.require(server.HunterLive.BossGames)
local Dungeon = Loader.require(server.HunterLive.Dungeon)
-- (the owner's game counts down on the way in and pauses before each room wakes; these checks
-- walk the rooms on a test clock, so the waits are taken out here)
Dungeon.TUNING.ENTRY_WAIT, Dungeon.TUNING.APPROACH_WAIT = 0, 0
local NEWS_EVERY = Dungeon.TUNING.NEWS_EVERY
Dungeon.TUNING.NEWS_EVERY = 1e9 -- (the quick ones have a section of their own: 6b, 7b)
local MonsterAI = Loader.require(server.HunterLive.MonsterAI)
local TUNE = BossGames.TUNE

-- ── a moment on its own: a boss body, Hunters, a parent ─────────────────────────────
local function hunters(n: number, tag: string?): { any }
	local out = {}
	for i = 1, n do
		out[i] = { Name = (tag or "H") .. i }
	end
	return out
end
local function newGame(kind: string, players: { any }, o: any?): (any, any, any)
	o = o or {}
	local parent = I.new("Folder")
	local root = I.new("Part")
	root.Size = o.size or Vector3.new(6, 10, 6)
	put(root, CFrame.new(0, o.rootY or 5, 0))
	local mended = { share = 0, calls = 0 }
	local g = BossGames.start({
		def = o.def or { name = "Test Boss" },
		id = o.id or "test_boss",
		phase = o.phase or 2,
		kind = kind,
		root = root,
		center = Vector3.new(0, 0, 0),
		floorY = 0,
		span = o.span or 60,
		players = players,
		now = T.now,
		parent = parent,
		seed = o.seed or 11,
		pointRadius = o.pointRadius,
		pointLift = o.pointLift,
		quick = o.quick,
		mend = function(share: number)
			mended.share += share
			mended.calls += 1
		end,
	})
	return g, parent, mended
end
local function pointAt(g: any, i: number): any
	return g.pointParts[i].CFrame.Position
end
-- where to stand to hit point i: just past it, on its own side
local function sideOf(g: any, i: number, out: number?): any
	local at = pointAt(g, i)
	local mid = g.root.Position
	local dir = flat(at - mid).Unit
	return at + dir * (out or 2)
end

-- ── 1. the families ───────────────────────────────────────────────────────────────
print("1. every boss family's moments")
do
	local okList, okKinds, okOrder = true, true, true
	for family, list in FightTurns.GAMES do
		if #list < 2 or #list > 3 then
			okList = false
		end
		for phase = 2, #list + 3 do
			local kind, fam = BossGames.kindFor({ family = family }, nil, phase)
			local want = list[((phase - 2) % #list) + 1]
			if kind ~= want or fam ~= family then
				okOrder = false
			end
			if not table.find(BossGames.KINDS, kind) or not BossGames.WORDS[kind] then
				okKinds = false
			end
		end
	end
	check(okList, "every family has 2 or 3 moments (the turn fights' table, Engine/FightTurns.GAMES)")
	check(okOrder, "each phase change brings the family's next moment, in order (and round again)")
	check(okKinds, "every moment is one the walked fight knows (struggle, weak points, runes, crystals), with its words")
	-- the Gates' own bosses
	local seen = {}
	for _, id in { "orc_warlord", "bone_captain", "brood_mother", "frost_jarl", "forge_lord", "naga_matriarch", "dragonkin_tyrant", "demon_noble" } do
		local def = pack.bosses[id]
		if def then
			local kind, fam = BossGames.kindFor(def, id, 2)
			seen[fam] = true
			print(string.format("        %s (%s): %s first", def.name or id, fam, kind))
		end
	end
	local n = 0
	for _ in seen do
		n += 1
	end
	check(n >= 6, string.format("the Gates' end bosses fall into their families (%d families among 8 bosses)", n))
	check(select(2, BossGames.kindFor(pack.bosses.orc_warlord, "orc_warlord", 2)) == "brute" and select(2, BossGames.kindFor(pack.bosses.bone_captain, "bone_captain", 2)) == "undead", "an orc warlord is a brute, a bone captain undead")
	check(FightTurns.familyOf(pack.bosses.frost_jarl, "frost_jarl") == "giant" and FightTurns.familyOf({ name = "The Pearl Tyrant", place = "coral" }, "x") == "aquatic" and FightTurns.familyOf(pack.bosses.bat_matriarch, "bat_matriarch") == "beast", "a word counts from its start: a giant or a tyrant is never an ant; a bat matriarch is a beast")
	-- the same boss is the same family at every rank (a theme boss: by its name, then its place)
	local byName, mixed = {}, {}
	for id, def in pack.bosses do
		if string.sub(id, 1, 3) == "tb_" and def.name then
			local f = FightTurns.familyOf(def, id)
			if byName[def.name] and byName[def.name] ~= f then
				table.insert(mixed, def.name)
			end
			byName[def.name] = f
		end
	end
	check(#mixed == 0, "a theme boss is the same family at every rank it comes at", table.concat(mixed, ", "))
end

-- ── 2. WEAPONS LOCKED ─────────────────────────────────────────────────────────────
print("2. WEAPONS LOCKED (struggle)")
do
	local rate = TUNE.struggle.rate
	-- alone: twenty pushes in time
	local solo = hunters(1)
	local g, parent = newGame("struggle", solo)
	check(g.title == "WEAPONS LOCKED" and g.need == TUNE.struggle.need and g.n == 1 and #parent:GetChildren() == 0, string.format("alone: %d pushes to win in %d s (no parts: it's on the HUD)", g.need, g.time))
	local t, res = T.now, nil
	for _ = 1, g.need do
		t += 1 / rate
		BossGames.tap(g, solo[1], t)
		res = res or BossGames.step(g, t, {})
	end
	check(res and res.won == true and res.perfect == true and g.done, "pushed fast enough: won (and in the first half of the time: perfect)")
	check(not BossGames.tap(g, solo[1], t + 1) and g.taps == g.need, "once it's over, a tap isn't the moment's any more")
	-- four of them: more pushes, all of them count
	local four = hunters(4)
	local g4 = newGame("struggle", four)
	check(g4.need == TUNE.struggle.need + 3 * TUNE.struggle.perHunter and g4.n == 4, string.format("with four Hunters it needs %d pushes", g4.need))
	t = T.now
	local r4 = nil
	while not r4 and t < T.now + g4.time do
		t += 1 / rate
		for _, p in four do
			BossGames.tap(g4, p, t)
		end
		r4 = BossGames.step(g4, t, {})
	end
	check(r4 and r4.won == true and t - T.now < g4.time * 0.5, string.format("four Hunters pushing win it together (in %.1f s)", t - T.now))
	local g5 = newGame("struggle", hunters(7))
	check(g5.n == 4 and g5.need == g4.need, "more than four: counted as four")
	local gHard = newGame("struggle", solo, { phase = 3 })
	check(gHard.need == TUNE.struggle.need + TUNE.struggle.hard, "a later phase change needs a few more")
	-- taps faster than the limit don't count; nobody outside it can tap
	local gR = newGame("struggle", solo)
	local took = 0
	for _ = 1, 100 do
		if BossGames.tap(gR, solo[1], T.now + 0.5) then
			took += 1
		end
	end
	check(gR.taps == 1 and took == 100, "a hundred taps at once count as one (they're all the moment's: no blow lands)")
	local tt = T.now + 1
	for _ = 1, 60 do
		tt += 0.01
		BossGames.tap(gR, solo[1], tt)
	end
	check(gR.taps <= 1 + math.ceil(0.6 * rate) + 1, string.format("tapping 100 times a second counts at most %d a second (%d counted in 0.6 s)", rate, gR.taps - 1))
	local outsider = { Name = "Outsider" }
	check(not BossGames.tap(gR, outsider, T.now + 2) and gR.taps <= 1 + math.ceil(0.6 * rate) + 1, "a Hunter who isn't in it can't push")
	-- failed: too few; timed out: nothing
	local gF = newGame("struggle", solo)
	for k = 1, 8 do
		BossGames.tap(gF, solo[1], T.now + k * 0.2)
	end
	local rF = BossGames.step(gF, T.now + gF.time - 0.01, {})
	local rF2 = BossGames.step(gF, T.now + gF.time + 0.01, {})
	check(rF == nil and rF2 and rF2.won == false and rF2.timedOut == true, "too few pushes: when the time is up, it's lost")
	local gT = newGame("struggle", four)
	local rT = BossGames.step(gT, T.now + gT.time + 0.01, {})
	check(rT and rT.won == false and rT.timedOut and BossGames.view(gT, T.now + gT.time).done, "nobody does anything: it ends by its time, lost")
	local v = BossGames.view(g4, T.now + 1)
	check(v.kind == "struggle" and v.title == "WEAPONS LOCKED" and v.need == g4.need and v.progress == g4.taps and v.hunters == 4 and type(v.left) == "number" and type(v.tip) == "string", "the HUD gets the title, the tip, the pushes, the time left and how many are in it")
end

-- ── 3. WEAK POINTS ────────────────────────────────────────────────────────────────
print("3. WEAK POINTS")
do
	local solo = hunters(1)
	local g, parent = newGame("weakpoint", solo, { def = { family = "construct" } })
	check(g.title == "WEAK POINTS" and g.rounds == TUNE.weakpoint.rounds and #g.pointParts == g.points and #parent:GetChildren() == g.points, string.format("%d glowing points on its body, %d rounds of %.1f s", g.points, g.rounds, g.window))
	check(string.find(g.tip, "its glowing core", 1, true) ~= nil, "in the family's own words (a construct: its glowing core)", g.tip)
	-- the lit one glows, the rest are dim
	BossGames.step(g, T.now + 0.1, {})
	local lit = g.order[1]
	check(g.pointParts[lit].Transparency == 0 and g.pointParts[(lit % g.points) + 1].Transparency > 0.3, "the lit point glows; the rest are dim")
	-- the far side, out of reach, the wrong point: nothing
	local mid = g.root.Position
	local far = mid - flat(pointAt(g, lit) - mid).Unit * 4
	check(not BossGames.hit(g, solo[1], far, false, T.now + 0.2), "a blow from the far side of it doesn't count")
	local away = pointAt(g, lit) + flat(pointAt(g, lit) - mid).Unit * (TUNE.weakpoint.reach + g.pointRadius + 1)
	check(not BossGames.hit(g, solo[1], away, false, T.now + 0.2), "nor one out of reach")
	check(BossGames.hit(g, solo[1], away + flat(mid - away).Unit * 0.5, true, T.now + 0.21) and g.hits == 1, "a heavy blow reaches a little further")
	-- the rest in order
	local t = T.now + 0.3
	local res = nil
	while not g.result and t < T.now + 20 do
		local k = g.order[g.round]
		t += 0.4
		BossGames.hit(g, solo[1], sideOf(g, k), false, t)
		res = BossGames.step(g, t, {})
	end
	check(res and res.won == true and res.perfect == true and g.hits == g.rounds, "every lit point hit from its side, in order: won, perfect")
	-- one miss is allowed, two lose it
	local g1 = newGame("weakpoint", solo, { seed = 5 })
	t = T.now
	BossGames.step(g1, t, {})
	t += g1.window + 0.01
	BossGames.step(g1, t, {})
	check(g1.round == 2 and g1.mistakes == 1, "a round let go: it moves on to the next point")
	local r1 = nil
	while not r1 and t < T.now + 30 do
		t += 0.3
		BossGames.hit(g1, solo[1], sideOf(g1, g1.order[g1.round]), false, t)
		r1 = BossGames.step(g1, t, {})
	end
	check(r1 and r1.won == true and r1.perfect == false, "one point missed, the rest hit: still won")
	local g2 = newGame("weakpoint", solo, { seed = 6 })
	t = T.now
	BossGames.step(g2, t, {})
	local r2 = nil
	for _ = 1, 2 do
		t += g2.window + 0.01
		r2 = r2 or BossGames.step(g2, t, {})
	end
	while not r2 and t < T.now + 30 do
		t += 0.3
		BossGames.hit(g2, solo[1], sideOf(g2, g2.order[g2.round]), false, t)
		r2 = BossGames.step(g2, t, {})
	end
	check(r2 and r2.won == false, "two missed: lost")
	local gT = newGame("weakpoint", solo, { seed = 8 })
	local rT, tt = nil, T.now
	while not rT and tt < T.now + gT.time + 1 do
		tt += 0.25
		rT = BossGames.step(gT, tt, {})
	end
	check(rT and rT.won == false and tt <= gT.endAt + 0.01, "nothing done: it ends by its time, lost")
	-- four Hunters: a round more
	local four = hunters(4)
	local g4 = newGame("weakpoint", four)
	check(g4.rounds == TUNE.weakpoint.rounds + 1, "with three or four Hunters it has a round more")
	t = T.now
	local r4 = nil
	while not r4 and t < T.now + 30 do
		t += 0.3
		local k = g4.order[g4.round]
		BossGames.hit(g4, four[(g4.round % 4) + 1], sideOf(g4, k), false, t)
		r4 = BossGames.step(g4, t, {})
	end
	check(r4 and r4.won == true, "four Hunters take the points between them: won")
	check(not BossGames.hit(g4, { Name = "Outsider" }, sideOf(g4, 1), false, t), "a Hunter who isn't in it can't hit them")
	-- the points turn with the boss
	local gF = newGame("weakpoint", solo)
	local p1 = pointAt(gF, 1)
	put(gF.root, CFrame.new(10, 5, 0) * CFrame.Angles(0, math.rad(90), 0))
	BossGames.step(gF, T.now + 0.1, {})
	local q1 = pointAt(gF, 1)
	check((flat(q1) - Vector3.new(10, 0, 0)).Magnitude > 1 and math.abs((flat(q1) - Vector3.new(10, 0, 0)).Magnitude - flat(p1).Magnitude) < 0.01 and (q1 - p1).Magnitude > 5, "the points move and turn with it")
	-- a colossus: its points at a Hunter's reach
	local gC = newGame("weakpoint", solo, { size = Vector3.new(30, 60, 30), rootY = 30, pointRadius = 12, pointLift = 4 })
	local low = true
	for i = 1, gC.points do
		if math.abs(pointAt(gC, i).Y - 4) > 0.01 then
			low = false
		end
	end
	check(low and math.abs(flat(pointAt(gC, 1)).Magnitude - 12) < 0.01, "a colossus's points stand round its feet at a Hunter's reach (4 over the floor)")
	BossGames.stop(gC)
end

-- ── 4. RUNE CIRCLE ────────────────────────────────────────────────────────────────
print("4. RUNE CIRCLE")
local function onPad(g: any, i: number): any
	return g.padAt[i] + Vector3.new(0, 3, 0)
end
do
	local solo = hunters(1)
	local g, parent = newGame("runes", solo)
	check(g.title == "RUNE CIRCLE" and g.pads == TUNE.runes.pads and #parent:GetChildren() == g.pads and #g.order == g.pads, string.format("%d runes on the floor round the boss, in a shuffled order", g.pads))
	-- the order is shown, one rune at a time
	local shown = true
	for k = 1, #g.order do
		local t = g.startAt + (k - 1) * TUNE.runes.each + 0.1
		BossGames.step(g, t, {})
		if g.padParts[g.order[k]].Transparency ~= 0 then
			shown = false
		end
	end
	check(shown and BossGames.view(g, g.startAt + 0.1).watching == true, "first the runes light up one by one, in the order (the HUD says WATCH)")
	-- a step while it's showing doesn't count
	BossGames.step(g, g.startAt + 0.2, { [solo[1]] = onPad(g, g.order[1]) })
	check(g.progress == 0, "stepping on one while they're shown doesn't count")
	-- then stepped: a wrong one starts again; one already lit is no mistake
	local t = g.startAt + g.showFor + 0.1
	BossGames.step(g, t, { [solo[1]] = Vector3.new(0, 3, 0) })
	t += 0.2
	BossGames.step(g, t, { [solo[1]] = onPad(g, g.order[1]) })
	t += 0.2
	BossGames.step(g, t, { [solo[1]] = onPad(g, g.order[2]) })
	check(g.progress == 2, "stepped in the order: two of them lit")
	t += 0.2
	BossGames.step(g, t, { [solo[1]] = onPad(g, g.order[1]) })
	check(g.progress == 2 and g.mistakes == 0, "stepping back on one already lit is no mistake")
	t += 0.2
	BossGames.step(g, t, { [solo[1]] = onPad(g, g.order[4]) })
	check(g.progress == 0 and g.mistakes == 1 and BossGames.view(g, t).wrong == true, "a wrong rune: the order starts again (and the HUD says so)")
	local res = nil
	for k = 1, #g.order do
		t += 0.3
		res = BossGames.step(g, t, { [solo[1]] = onPad(g, g.order[k]) })
	end
	check(res and res.won == true and res.perfect == false, "then all of them in the order: won")
	-- four Hunters share the steps
	local four = hunters(4)
	local g4 = newGame("runes", four)
	check(g4.pads == TUNE.runes.pads + 1, "with three or four Hunters there's a rune more")
	t = g4.startAt + g4.showFor + 0.1
	local where = {}
	for k, p in four do
		where[p] = Vector3.new(k * 2, 3, 0)
	end
	BossGames.step(g4, t, where)
	local r4 = nil
	for k = 1, #g4.order do
		t += 0.3
		where[four[((k - 1) % 4) + 1]] = onPad(g4, g4.order[k])
		r4 = BossGames.step(g4, t, where)
	end
	check(r4 and r4.won == true and r4.perfect == true, "four Hunters take the runes in turn: won")
	-- an outsider's steps don't count; nothing done: lost; stepped wrong: lost
	local gO = newGame("runes", solo)
	t = gO.startAt + gO.showFor + 0.1
	BossGames.step(gO, t, { [{ Name = "Outsider" }] = onPad(gO, gO.order[1]) })
	check(gO.progress == 0, "a Hunter who isn't in it can't step them")
	local rT = BossGames.step(gO, gO.endAt + 0.01, {})
	check(rT and rT.won == false and rT.timedOut == true, "nothing done: it ends by its time, lost")
	local gW = newGame("runes", solo, { seed = 9 })
	t = gW.startAt + gW.showFor + 0.1
	local wrong = gW.order[#gW.order]
	BossGames.step(gW, t, { [solo[1]] = onPad(gW, wrong) })
	local rW = BossGames.step(gW, gW.endAt + 0.01, { [solo[1]] = onPad(gW, wrong) })
	check(rW and rW.won == false and gW.mistakes >= 1, "stepped wrong, and the time runs out: lost")
end

-- ── 5. POWER CRYSTALS ─────────────────────────────────────────────────────────────
print("5. POWER CRYSTALS")
do
	local solo = hunters(1)
	local g, parent, mended = newGame("crystals", solo, { def = { family = "insect" } })
	check(g.title == "POWER CRYSTALS" and g.count == TUNE.crystals.count and g.hitsEach == TUNE.crystals.hits and #parent:GetChildren() == g.count, string.format("%d crystals rise round the room, %d blows each", g.count, g.hitsEach))
	check(string.find(g.tip, "glowing nests", 1, true) ~= nil, "in the family's own words (an insect's: glowing nests)", g.tip)
	BossGames.step(g, T.now, {})
	BossGames.step(g, T.now + 1, {})
	local one = mended.share
	check(math.abs(one - TUNE.crystals.mend * g.count) < 1e-6, string.format("while they stand they give it nothing back (%.2f%% of its Health a second with %d)", one * 100, g.count))
	check(TUNE.crystals.mend == 0 and TUNE.fail.heal == 0 and TUNE.fail.crystalHeal == 0, "no boss moment gives a boss Health back")
	local at1 = g.crystalAt[1]
	check(not BossGames.hit(g, solo[1], at1 + Vector3.new(TUNE.crystals.reach + 4, 0, 0), true, T.now + 1), "a blow out of reach doesn't count")
	check(BossGames.hit(g, solo[1], at1 + Vector3.new(2, 3, 0), false, T.now + 1.1) and g.crystalHp[1] == g.hitsEach - 1, "a blow by it chips it")
	check(BossGames.hit(g, solo[1], at1 + Vector3.new(2, 3, 0), true, T.now + 1.2) and g.crystalHp[1] == 0 and g.broken == 1 and #parent:GetChildren() == g.count - 1, "a heavy blow counts double: broken, it's gone")
	BossGames.step(g, T.now + 2, {})
	check(math.abs((mended.share - one) - TUNE.crystals.mend * (g.count - 1)) < 1e-6, "fewer standing, less mending")
	local res = nil
	local t = T.now + 2
	for i = 2, g.count do
		while g.crystalHp[i] > 0 do
			t += 0.3
			BossGames.hit(g, solo[1], g.crystalAt[i] + Vector3.new(-2, 3, 1), false, t)
		end
	end
	res = BossGames.step(g, t, {})
	check(res and res.won == true and #parent:GetChildren() == 0, "broken all: won")
	-- four Hunters: a crystal more, tougher
	local four = hunters(4)
	local g4 = newGame("crystals", four)
	check(g4.count == TUNE.crystals.count + 1 and g4.hitsEach == TUNE.crystals.hits + 3, string.format("with four Hunters: %d crystals, %d blows each", g4.count, g4.hitsEach))
	t = T.now
	local r4 = nil
	while not r4 and t < T.now + g4.time do
		t += 0.6 -- (a blow each, about as fast as Hunters swing)
		for k, p in four do
			local i = ((k - 1) % g4.count) + 1
			if g4.crystalHp[i] <= 0 then
				for j = 1, g4.count do
					if g4.crystalHp[j] > 0 then
						i = j
					end
				end
			end
			BossGames.hit(g4, p, g4.crystalAt[i] + Vector3.new(1, 3, 1), false, t)
		end
		r4 = BossGames.step(g4, t, {})
	end
	check(r4 and r4.won == true, string.format("four Hunters break them together (in %.1f s of %d)", t - T.now, g4.time))
	local gT = newGame("crystals", solo)
	BossGames.hit(gT, solo[1], gT.crystalAt[1] + Vector3.new(1, 3, 0), true, T.now + 0.5)
	local rT = BossGames.step(gT, gT.endAt + 0.01, {})
	check(rT and rT.won == false and rT.timedOut == true, "crystals standing when the time is up: lost")
end

-- ── 6. what it does; never a lock; its parts go ───────────────────────────────────
print("6. what winning and losing does")
do
	local W, F = TUNE.win, TUNE.fail
	local okWin, okLose, okEnd, okLines = true, true, true, true
	for _, kind in BossGames.KINDS do
		local g = newGame(kind, hunters(2))
		local won = BossGames.effects(g, { won = true, kind = kind })
		if not (won.won and won.stagger and won.stagger >= W.stagger and won.expose == W.expose and won.exposeFor == W.exposeFor and not won.hurt and not won.heal and not won.buff) then
			okWin = false
		end
		if kind == "runes" and not won.shieldOff then
			okWin = false
		end
		if kind == "crystals" and won.burst ~= W.burst then
			okWin = false
		end
		local lost = BossGames.effects(g, { won = false, kind = kind })
		if lost.won or not lost.shieldOff or not (lost.hurt or lost.heal or lost.buff) or lost.stagger or lost.expose then
			okLose = false
		end
		if (kind == "struggle" and lost.hurt ~= F.hurt) or (kind == "weakpoint" and not (lost.hurt == F.weakHurt and lost.buff == F.buff)) or (kind == "runes" and (lost.heal ~= nil or lost.buff ~= F.buff)) or (kind == "crystals" and not (lost.heal == nil and lost.buff == F.crystalBuff)) then
			okLose = false
		end
		for _, line in { won.line, lost.line } do
			if type(line) ~= "string" or #line == 0 or #line > 60 then
				okLines = false
			end
		end
		-- never a lock: whatever is (not) done, the step after its end ends it
		local g2, parent = newGame(kind, hunters(3))
		local r = BossGames.step(g2, g2.endAt + 0.01, {})
		if not (r and g2.done and g2.endAt - g2.startAt <= 30) then
			okEnd = false
		end
		BossGames.stop(g2)
		if #parent:GetChildren() ~= 0 or #g2.parts ~= 0 then
			okEnd = false
		end
		BossGames.stop(g)
	end
	check(okWin, "won: it staggers and is open (takes more) for a while; a rune circle breaks its shield; crystals burst on it")
	check(okLose, "lost: the Hunters are hurt (a share of their Health), or its blows grow; it never mends, and its shield never stays")
	check(okEnd, "every moment ends by its own time (30 s at most), and stop() takes all its parts away")
	check(okLines, "each end has a short line to say")
end

-- ── 7. a walked Gate's end boss ───────────────────────────────────────────────────
local function fakeHum(hp: number, speed: number, model: any): any
	return {
		Health = hp,
		MaxHealth = hp,
		WalkSpeed = speed,
		HipHeight = 2,
		Parent = model,
		TakeDamage = function(self: any, n: number)
			if model:FindFirstChildOfClass("ForceField") then
				return
			end
			self.Health = math.max(0, self.Health - n)
		end,
		MoveTo = function(self: any, p: any)
			self.goal = p
		end,
	}
end
local Npcs: any = { Monsters = Monsters, monsters = {}, responders = {} }
function Npcs.spawnMonster(rank: number, at: any, incident: number, kind: string?, _exact: boolean?): any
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
function Npcs.responder(kind: string, at: any, _face: any, _look: any?): any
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

local Wd = { sent = {}, all = {}, strikes = {}, walking = {}, sessions = {} }
local S = {
	Engine = Engine,
	Content = pack,
	sessions = Wd.sessions,
	lifeResponse = function()
		return {}
	end,
	pushTo = function() end,
	HunterLive = { status = { apply = function() end } },
}
local L: any = {
	S = S,
	sim = sim,
	HW = HW,
	Npcs = Npcs,
	walking = Wd.walking,
	event = {
		FireClient = function(_, player: any, data: any)
			table.insert(Wd.sent, { p = player, d = data })
		end,
		FireAllClients = function(_, data: any)
			table.insert(Wd.all, data)
		end,
	},
	lifeOf = function(session: any): any
		return session and session.profile.Data.life
	end,
	rankOf = function()
		return 4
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
		h.MaxHealth = 700
		h.Health = h.MaxHealth
		h.Parent = ch
		ch.Parent = workspace
		player.Character = ch
		Wd.walking[player] = Wd.walking[player] or {}
		return ch
	end,
	stopWalking = function() end,
	strikePlayer = function(m: any, player: any, dmg: number): number
		-- (as the live city's own does: nothing touches a Hunter who can't be hurt right now)
		local w = Wd.walking[player]
		if w and (w.invulnUntil or 0) > T.now then
			return 0
		end
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.Health = math.max(1, h.Health - dmg)
		end
		table.insert(Wd.strikes, { m = m, player = player, dmg = dmg, at = T.now })
		return dmg
	end,
	dropCrystal = function() end,
	fx = function(kind: string, data: any)
		data.fx = kind
		table.insert(Wd.all, data)
	end,
	onFinish = function(inst: any, outcome: string)
		Wd.finished = outcome
	end,
	onChest = function() end,
}
local D = Dungeon.install(L)
D.forceGoal = "clear" -- (an ordinary Gate, fought through; what a Gate can ask for: tests/gate_goals_check)
check(D.BossGames ~= nil and type(D.gameTap) == "function" and type(D.gameHit) == "function", "the Dungeon has its boss moments (D.gameTap, D.gameHit)")

local function step(n: number)
	for _ = 1, n do
		T.now += 0.25
		runDue()
		D.step(T.now)
	end
end
local function sentSince(from: number, fx: string?): { any }
	local out = {}
	for k = from + 1, #Wd.sent do
		local e = Wd.sent[k]
		if type(e.d) == "table" and (fx == nil or e.d.fx == fx) then
			table.insert(out, { p = e.p, d = e.d })
		end
	end
	return out
end
local function aliveIn(room: any): { any }
	local out = {}
	for _, m in room.monsters or {} do
		if D.hpOf(m) > 0 then
			table.insert(out, m)
		end
	end
	return out
end
local RANKS = { "E", "D", "C", "B", "A", "S" }
local function hunterLife(seed: number, rank: number): any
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
local function raidLife(seed: number, rank: number): any
	local life = hunterLife(seed, rank)
	local cfg = HW.config(pack)
	local _, mode = HW.modeOf(sim, life)
	local inc = HW.spawn(life, { cfg = cfg, mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = rank })
	inc.n = (HW.state(life).serial or 0) + 1
	inc.rank, inc.readRank = rank, rank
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
local count = 0
local function goIn(life: any): (any, any)
	count += 1
	local player = { Name = "Hunter" .. count, UserId = 900 + count, Parent = workspace }
	local session = { openingFinished = true, profile = { Data = { life = life } } }
	Wd.sessions[player] = session
	local ok = D.enter(player, session)
	local inst = if ok then D.of(player) else nil
	if inst and inst.layout.model then
		settle(inst.layout.model)
	end
	return inst, player
end
local function rootOf(p: any): any
	return p.Character and p.Character:FindFirstChild("HumanoidRootPart")
end
local function heal(players: { any })
	for _, p in players do
		local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.Health = h.MaxHealth
		end
	end
end
local function standAll(players: { any }, room: any, z: number?)
	for k, p in players do
		local c = room.layout.center
		put(rootOf(p), CFrame.new(c + Vector3.new((k - 2) * 3, 3, room.layout.size.Y / 2 - (z or 30))))
	end
end
-- the halls up to the boss room, cleared by hand
local function toBoss(inst: any, players: { any }): boolean
	local guard = 0
	while inst.rooms[inst.at] and inst.rooms[inst.at].kind ~= "boss" and guard < 600 and not inst.done do
		guard += 1
		local room = inst.rooms[inst.at]
		heal(players)
		if room.state == "wait" then
			standAll(players, room)
			step(1)
		end
		if room.state == "active" then
			for _, m in aliveIn(room) do
				m.hum.Health = 0
			end
			step(2)
			if room.state == "active" and room.event == "collapse" then
				for _, p in players do
					put(rootOf(p), CFrame.new(room.layout.center - Vector3.new(0, -3, room.layout.size.Y / 2 + 20)))
				end
				step(1)
			end
			if room.state == "active" and room.restUntil then
				T.now = room.restUntil + 0.1
				step(1)
			end
		end
	end
	return inst.rooms[inst.at] and inst.rooms[inst.at].kind == "boss" and not inst.done
end
-- the boss room woken, its hold over
local function wakeBoss(inst: any, players: { any }): any
	local room = inst.rooms[inst.at]
	standAll(players, room)
	step(1)
	-- (the way to its door takes its seconds, longer after some halls than after others)
	for _ = 1, 60 do
		if room.state ~= "wait" then
			break
		end
		heal(players)
		step(1)
	end
	step(math.ceil((inst.intro.untilT - T.now + 0.5) / 0.25))
	return inst.boss
end
-- hurt it till the next phase comes, then till its moment starts
local function nextMoment(inst: any, players: { any }): any
	local boss = inst.boss
	local m = boss.m
	local want = boss.phase + 1
	for _ = 1, 200 do
		if boss.phase >= want then
			break
		end
		m.hum.Health = math.max(1, m.hum.Health - m.hum.MaxHealth * 0.02)
		heal(players)
		step(1)
	end
	for _ = 1, 40 do
		if inst.game then
			break
		end
		heal(players)
		step(1)
	end
	return inst.game
end
-- play the moment running, the way the Hunters would (their blows, their steps, their pushes)
local function play(inst: any, players: { any })
	local g = inst.game
	local guard = 0
	if g and g.kind == "runes" then
		for k, p in players do
			put(rootOf(p), CFrame.new(g.center + Vector3.new((k - 2) * 2, 3, 0)))
		end
	end
	while inst.game == g and g and guard < 400 do
		guard += 1
		heal(players)
		if g.kind == "struggle" then
			for _, p in players do
				D.gameTap(p, T.now)
			end
		elseif g.kind == "weakpoint" then
			local lit = g.order[g.round]
			if lit then
				local at = g.pointParts[lit].CFrame.Position
				local mid = g.root.Position
				local stand = at + flat(at - mid).Unit * 2
				local p = players[(g.round % #players) + 1]
				put(rootOf(p), CFrame.new(stand))
				D.gameHit(p, stand, false, T.now)
			end
		elseif g.kind == "runes" then
			if T.now - g.startAt >= g.showFor then
				local want = g.order[g.progress + 1]
				if want then
					local p = players[(g.progress % #players) + 1]
					put(rootOf(p), CFrame.new(g.padAt[want] + Vector3.new(0, 3, 0)))
				end
			end
		else
			for i, at in g.crystalAt do
				if g.crystalHp[i] > 0 then
					for _, p in players do
						local stand = at + Vector3.new(2, 3, 0)
						put(rootOf(p), CFrame.new(stand))
						D.gameHit(p, stand, true, T.now)
					end
					break
				end
			end
		end
		step(1)
	end
end
-- let it run out, nobody doing a thing for it (each standing well away from any rune)
local function letGo(inst: any, players: { any })
	local g = inst.game
	local guard = 0
	for k, p in players do
		put(rootOf(p), CFrame.new(g.center + Vector3.new((k - 2) * 2, 3, 0)))
	end
	while inst.game == g and g and guard < 400 do
		guard += 1
		heal(players)
		step(1)
	end
end
local function bossMarks(from: number): number
	local n = 0
	for _, e in sentSince(from, "telegraph") do
		if e.d.source == "boss" then
			n += 1
		end
	end
	return n
end
local function gameFx(from: number, player: any): ({ any }, { any })
	local on, off = {}, {}
	for _, e in sentSince(from, "bossGame") do
		if e.p == player then
			if type(e.d.game) == "table" then
				table.insert(on, e.d)
			elseif e.d.game == false then
				table.insert(off, e.d)
			end
		end
	end
	return on, off
end

print("6b. the quick one, and what losing may mend")
do
	local g = newGame("weakpoint", hunters(1), { quick = true, phase = 4 })
	check(g.title == "WEAK POINT" and g.rounds == 1 and g.time <= 5.5, "one point, five seconds, however late in the fight", g.time)
	local lit = pointAt(g, g.order[1])
	local out = lit + flat(lit - Vector3.new(0, 5, 0)).Unit * 2
	check(BossGames.hit(g, g.players[1], out, false, T.now + 1), "a blow from its side strikes it")
	local r = BossGames.step(g, T.now + 1.1, {})
	local e = BossGames.effects(g, r)
	check(r and r.won and e.stagger and e.stagger < TUNE.win.stagger and e.expose > 1 and not e.burst, "hit: a short stagger, and it takes more for a moment")
	local m = newGame("weakpoint", hunters(1), { quick = true })
	local lost = BossGames.step(m, m.endAt + 0.01, {})
	local le = BossGames.effects(m, lost)
	check(lost and lost.won == false and not le.hurt and not le.heal and not le.buff, "missed: nothing, and nobody is told off")
	for _, kind in { "runes", "crystals" } do
		for _, n in { 1, 4 } do
			local c, _, mended = newGame(kind, hunters(n))
			local res = nil
			for t = 0, 400 do
				res = res or BossGames.step(c, T.now + t * 0.1, {})
			end
			local all = mended.share + (BossGames.effects(c, res).heal or 0)
			check(res and not res.won and all <= 0.0201, string.format("%s left alone by %d: the boss mends %.1f%% in all (2%% at most)", kind, n, all * 100))
		end
	end
end

print("7. a walked Gate's end boss, alone (a brute)")
do
	local life = raidLife(8101, 4)
	local inst, player = goIn(life)
	local players = { player }
	check(inst ~= nil and inst.raid and inst.rank == 4, "a B-rank raid, walked alone")
	if inst then
		check(toBoss(inst, players), "the halls cleared, the boss room")
		local boss = wakeBoss(inst, players)
		check(boss and not boss.mid and boss.phases >= 3, string.format("its end boss: %s phases", tostring(boss and boss.phases)))
		if boss then
			boss.def = table.clone(boss.def or { name = boss.name })
			boss.def.family = "brute"
			local m = boss.m
			-- the first change: WEAPONS LOCKED
			local n0 = #Wd.sent
			local lay = inst.rooms[inst.at].layout
			local asleep, standing0, obstacles0 = lay.sleeping or {}, #(lay.standing or {}), #(lay.obstacles or {})
			local neon = roblox.Enum.Material.Neon
			check(#asleep >= 3 and (asleep[1].core or asleep[1].parts)[1].Material ~= neon and not boss.floorAwake, "the floor's danger sleeps through the first phase", #asleep)
			local g = nextMoment(inst, players)
			-- THE ARENA TURNS (Dungeon.arenaTurn): its floor wakes, a pillar comes down
			check(boss.floorAwake == true and (asleep[1].core or asleep[1].parts)[1].Material == neon, "the boss changes and the marks in the floor light up")
			check(standing0 < 2 or #lay.standing == standing0 - 1, "a pillar is brought down (one always stays)", standing0 .. " to " .. #(lay.standing or {}))
			local L = lay.ledge
			if L then
				local up = Vector3.new((L.x0 + L.x1) / 2, L.y + 3, (L.z0 + L.z1) / 2)
				check(D.onHigh(inst, up) and not D.onHigh(inst, up - Vector3.new(0, 5, 0)), "on the high ground a wave along the floor passes under you")
			end
			check(g and g.kind == "struggle" and g.n == 1 and g.players[1] == player, "its first phase change brings WEAPONS LOCKED, for the Hunter in the room", g and g.kind)
			if g and g.kind == "struggle" then
				local on = gameFx(n0, player)
				check(#on >= 1 and on[1].game.title == "WEAPONS LOCKED" and on[1].game.hunters == 1 and on[1].game.need == g.need, "the Hunter is told (fx bossGame: the title, the tip, the pushes, the time)")
				check(m.hum.WalkSpeed == 0 and (m.busyUntil or 0) >= g.endAt - 0.01, "while blades are locked the boss holds still")
				local hp0 = m.hum.Health
				local nT = #Wd.sent
				play(inst, players)
				local _, off = gameFx(nT, player)
				check(inst.game == nil and inst.gameLast and inst.gameLast.kind == "struggle" and inst.gameLast.won == true, "pushed back with the Hunter's attacks: won", inst.gameLast and inst.gameLast.won)
				check(off[1] and off[1].result and off[1].result.won == true and type(off[1].result.line) == "string", "the moment's end is told, with its line")
				check(bossMarks(nT) == 0, "no marked-ground blow from it while the moment ran")
				check((m.busyUntil or 0) > T.now and (m.exposedUntil or 0) > T.now and m.exposeMult == TUNE.win.expose and #sentSince(nT, "stagger") >= 1, "won: it staggers, and is open for a while (takes more)")
				local through = D.guardHit(m, 100)
				check(through == 100 and m.hum.Health <= hp0, "(and the Hunter's blows land as ever)")
				step(math.ceil((TUNE.win.struggleStagger + 0.5) / 0.25))
				check(m.hum.WalkSpeed > 0, "after the stagger it moves again")
				check(standing0 < 2 or #lay.obstacles == obstacles0 - 1, "the fallen pillar is out of everyone's way and hides nobody", obstacles0 .. " to " .. #lay.obstacles)
				-- (awake, the floor goes off now and then, marked first)
				local nF = #Wd.sent
				for _ = 1, 60 do
					heal(players)
					step(1)
				end
				local marks = 0
				for _, e in sentSince(nF, "telegraph") do
					marks += if e.d.source == "hazard" then 1 else 0
				end
				check(marks >= 2, "in its second phase the floor goes off, marked first", marks)
			end
			-- the next: WEAK POINTS, let go
			local dmg0 = m.def.dmg
			local strikes0 = #Wd.strikes
			local g2 = nextMoment(inst, players)
			local dmgAtPhase = m.def.dmg
			check(g2 and g2.kind == "weakpoint", "its next phase change brings WEAK POINTS", g2 and g2.kind)
			if g2 then
				local hp1 = player.Character.Humanoid.Health
				letGo(inst, players)
				check(inst.game == nil and inst.gameLast and inst.gameLast.won == false, "nobody hits them: when its time is up, it's lost")
				local hurt = 0
				for k = strikes0 + 1, #Wd.strikes do
					if Wd.strikes[k].dmg == player.Character.Humanoid.MaxHealth * TUNE.fail.weakHurt then
						hurt += 1
					end
				end
				check(hurt == 1 and math.abs(m.def.dmg - dmgAtPhase * TUNE.fail.buff) < 1e-6 and dmgAtPhase > dmg0, string.format("lost: the Hunter is hurt (%d%% of their Health) and its blows grow (x%.2f)", TUNE.fail.weakHurt * 100, TUNE.fail.buff))
				local _ = hp1
				check(#inst.layout.model:GetDescendants() > 0 and #g2.parts == 0, "its glowing points are gone")
			end
			-- nothing new for a while: the quick one shows, and missed it goes without a word
			do
				Dungeon.TUNING.NEWS_EVERY = NEWS_EVERY
				local from, nQ, hp0 = T.now, #Wd.sent, player.Character.Humanoid.Health
				boss.newsAt = T.now
				while not inst.game and T.now - from < NEWS_EVERY + 20 do
					heal(players)
					step(1)
				end
				local q = inst.game
				check(q and q.quick and T.now - from >= NEWS_EVERY, string.format("%.0f s with nothing new: a weak point shows", T.now - from), q and q.kind)
				local last, dmg1 = inst.gameLast, m.def.dmg
				while inst.game == q and q and T.now - from < NEWS_EVERY + 40 do
					heal(players)
					step(1)
				end
				local on, off = gameFx(nQ, player)
				check(inst.gameLast ~= last and inst.gameLast.quick and not inst.gameLast.won and m.def.dmg == dmg1, "nobody hits it: it is gone and nothing got worse")
				check(#on >= 1 and #off == 1 and off[1].result == nil, "and nothing is said about it", #off)
				local _ = hp0
				Dungeon.TUNING.NEWS_EVERY = 1e9
			end
			-- brought down mid-moment
			inst.gamePhase, inst.gameAt = 2, T.now
			step(1)
			local g3 = inst.game
			check(g3 ~= nil, "(a moment running)")
			local nE = #Wd.sent
			for _ = 1, 10 do -- (the last blow is shown first: 3.1 s)
				for _, x in aliveIn(inst.rooms[inst.at]) do
					x.hum.Health = 0
				end
				step(2)
			end
			local _, off = gameFx(nE, player)
			check(inst.game == nil and inst.done and inst.state == "won" and #off >= 1 and (g3 == nil or #g3.parts == 0), "the boss brought down mid-moment: the moment ends with it, the Gate is cleared, no parts left")
		end
		D.leave(player)
		step(30)
	end
end

print("8. a walked Gate's end boss, with four Hunters (a construct)")
do
	local host = raidLife(8201, 4)
	local inst, p1 = goIn(host)
	local players = { p1 }
	if inst then
		for k = 2, 4 do
			local life = hunterLife(8201 + k, 4)
			life.battleWith = tostring(host.id)
			local inst2, p = goIn(life)
			if inst2 == inst then
				table.insert(players, p)
			end
		end
	end
	check(inst ~= nil and #players == 4, "four Hunters walk one B-rank Gate", #players)
	if inst and #players == 4 then
		check(toBoss(inst, players), "the halls cleared, the boss room")
		local boss = wakeBoss(inst, players)
		if boss then
			boss.def = table.clone(boss.def or { name = boss.name })
			boss.def.family = "construct"
			boss.def.phases = nil
			boss.phases = 4
			local m = boss.m
			-- WEAK POINTS, together
			local n0 = #Wd.sent
			local g = nextMoment(inst, players)
			check(g and g.kind == "weakpoint" and g.n == 4 and g.rounds == TUNE.weakpoint.rounds + 1, "WEAK POINTS for the four of them (a round more)", g and g.kind)
			local told = 0
			for _, p in players do
				local on = gameFx(n0, p)
				if on[1] and on[1].game.hunters == 4 then
					told += 1
				end
			end
			check(told == 4, "every Hunter in the room is told, and sees all four of them in it")
			if g and g.kind == "weakpoint" then
				local nT = #Wd.sent
				play(inst, players)
				check(inst.gameLast and inst.gameLast.kind == "weakpoint" and inst.gameLast.won == true and #sentSince(nT, "gameHit") >= g.rounds, "the four of them take the points in turn: won (a WEAK POINT! for each)", inst.gameLast and inst.gameLast.won)
				check((m.exposedUntil or 0) > T.now, "won: it's open")
			end
			step(math.ceil((TUNE.win.stagger + 0.5) / 0.25))
			-- RUNE CIRCLE, together
			local g2 = nextMoment(inst, players)
			check(g2 and g2.kind == "runes" and g2.pads == TUNE.runes.pads + 1, "then the RUNE CIRCLE (a rune more for four)", g2 and g2.kind)
			if g2 and g2.kind == "runes" then
				local through = D.guardHit(m, 100)
				check(m.gameShield == true and through < 100 and m.model:GetAttribute("Shield") == 1, string.format("while it stands its shield takes most of a blow (%d of 100 get through)", through))
				play(inst, players)
				check(inst.gameLast and inst.gameLast.kind == "runes" and inst.gameLast.won == true, "they step the runes in the order between them: won", inst.gameLast and inst.gameLast.won)
				check(not m.gameShield and m.model:GetAttribute("Shield") == nil and D.guardHit(m, 100) >= 100, "won: the shield breaks")
			end
			step(math.ceil((TUNE.win.stagger + 0.5) / 0.25))
			-- POWER CRYSTALS, let go
			local g3 = nextMoment(inst, players)
			check(g3 and g3.kind == "crystals" and g3.count == TUNE.crystals.count + 1, "then POWER CRYSTALS (a crystal more for four)", g3 and g3.kind)
			if g3 and g3.kind == "crystals" then
				local hpLow = m.hum.Health
				local dmg0 = m.def.dmg
				letGo(inst, players)
				check(inst.gameLast and inst.gameLast.kind == "crystals" and inst.gameLast.won == false, "nobody breaks them: lost")
				check(m.hum.Health <= hpLow and math.abs(m.def.dmg - dmg0 * TUNE.fail.crystalBuff) < 1e-6, string.format("lost: it gets nothing back (%.0f -> %.0f) and its blows grow", hpLow, m.hum.Health))
			end
			for _ = 1, 10 do -- (the last blow is shown first: 3.1 s)
				for _, x in aliveIn(inst.rooms[inst.at]) do
					x.hum.Health = 0
				end
				step(2)
			end
			check(inst.done and inst.state == "won" and inst.game == nil, "brought down: the Gate is cleared")
		end
	end
end

print("9. an end boss's scenes hold the fight, for everyone the same")
do
	local Ent = Loader.require(shared.Games.BitLeveling.BossEntrances)
	local function cines(from: number, kind: string): { any }
		local out = {}
		for _, e in sentSince(from, "cine") do
			if e.d.kind == kind then
				table.insert(out, e)
			end
		end
		return out
	end
	local function held(inst: any, players: { any }): (boolean, number)
		local safe, untilT = true, inst.intro.untilT
		for _, p in players do
			local w = Wd.walking[p]
			safe = safe and w ~= nil and (w.invulnUntil or 0) >= untilT and (w.introUntil or 0) >= untilT
		end
		for _, m in aliveIn(inst.rooms[inst.at]) do
			safe = safe and (m.inertUntil or 0) >= untilT and m.model:FindFirstChild("Intro") ~= nil
		end
		return safe, untilT
	end
	-- run a scene to its end: nothing marked, nobody struck, nobody moved
	local function through(inst: any, players: { any }): (boolean, number)
		local n, s, t0 = #Wd.sent, #Wd.strikes, T.now
		local at = {}
		for _, p in players do
			at[p] = rootOf(p).CFrame.Position
		end
		while T.now + 0.25 < inst.intro.untilT and not inst.done do
			step(1)
		end
		local calm = bossMarks(n) == 0 and #Wd.strikes == s and #sentSince(n, "bossGame") == 0
		for _, p in players do
			calm = calm and (rootOf(p).CFrame.Position - at[p]).Magnitude < 0.01
		end
		local moved = 0
		for _, p in players do
			moved = math.max(moved, (rootOf(p).CFrame.Position - at[p]).Magnitude)
		end
		return calm, T.now - t0, string.format("%d marks, %d blows, %d moments, moved %.2f, %.2f s", bossMarks(n), #Wd.strikes - s, #sentSince(n, "bossGame"), moved, T.now - t0)
	end
	local function moods(): { any }
		return Loader.require(server.HunterLive.DungeonTurns).MOODS
	end
	local function party(seed: number, met: boolean, asleep: boolean?): (any, { any })
		local host = raidLife(seed, 4)
		local lives = { host }
		local inst, p1 = goIn(host)
		if inst then
			-- (how it is found is dealt by the Gate's seed: one found asleep makes no entrance. The row at the end asks for that one)
			inst.mood = nil
			for _, m in if asleep then moods() else {} do
				inst.mood = if m.sleeps then m else inst.mood
			end
		end
		local players = { p1 }
		for k = 2, 4 do
			local life = hunterLife(seed + k, 4)
			life.battleWith = tostring(host.id)
			local inst2, p = goIn(life)
			if inst and inst2 == inst then
				table.insert(players, p)
				table.insert(lives, life)
			end
		end
		if met then
			for _, life in lives do
				HW.state(life).bossMet = setmetatable({}, { __index = function()
					return true
				end })
			end
		end
		return inst, players
	end
	local function wake(inst: any, players: { any }): number
		local n = #Wd.sent
		standAll(players, inst.rooms[inst.at])
		step(1)
		return n
	end
	local function change(inst: any, players: { any }): number
		local n, want = #Wd.sent, inst.boss.phase + 1
		for _ = 1, 200 do
			if inst.boss.phase >= want then
				break
			end
			inst.boss.m.hum.Health = math.max(1, inst.boss.m.hum.Health - inst.boss.m.hum.MaxHealth * 0.02)
			heal(players)
			step(1)
		end
		return n
	end

	local inst, players = party(8301, false)
	check(inst ~= nil and #players == 4, "(four Hunters, a boss none of them has met)", #players)
	if inst and #players == 4 and toBoss(inst, players) then
		-- the entrance
		local n = wake(inst, players)
		local boss = inst.boss
		local c = cines(n, "bossIntro")
		local d = c[1] and c[1].d
		check(#c == 4 and d.hold == Ent.seconds(d.staging, false, false) and d.hold >= 4 and d.hold <= 7.5 and not d.seen, "its entrance goes to all four, as long as its own way takes", d and tostring(d.staging) .. " " .. tostring(d.hold))
		local safe, untilT = held(inst, players)
		check(safe and math.abs(untilT - T.now - d.hold) < 0.3, "while it runs nobody can be hurt, and the boss and its pack hold still and can't be hurt either")
		local nV = #Wd.sent
		D.skipIntro(players[1], nil)
		local v = cines(nV, "cineVote")
		check(not inst.intro.over and inst.intro.untilT == untilT and #v == 4 and v[1].d.votes == 1 and v[1].d.of == 3, "one of four would rather fight: all see 1 of 3, it plays on")
		D.skipIntro(players[1], nil)
		check(not inst.intro.over, "(asking twice is still one)")
		D.skipIntro(players[2], nil)
		D.skipIntro(players[3], nil)
		check(inst.intro.over == true and (boss.m.inertUntil or 0) <= T.now + 0.5 and (Wd.walking[players[4]].invulnUntil or 0) <= T.now + 1.1, "three of four: it ends for all of them, and the fight is on in half a second")
		for _ = 1, 6 do
			step(1)
		end
		check(boss.m.model:FindFirstChild("Intro") == nil and T.now > (boss.m.inertUntil or 0), "and the boss can be hurt again")
		-- the change
		n = change(inst, players)
		c = cines(n, "bossPhase")
		d = c[1] and c[1].d
		check(#c == 4 and d.hold == Ent.PHASE and d.phase == 2, "it changes: the scene goes to all four", d and d.hold)
		safe = held(inst, players)
		local calm, took, how = through(inst, players)
		check(safe and calm and took >= Ent.PHASE - 0.6, "held for it: nobody hurt, nobody moved, no blow marked, no moment started", tostring(safe) .. ", " .. tostring(how))
		for _ = 1, 40 do
			if inst.game then
				break
			end
			heal(players)
			step(1)
		end
		check(inst.game ~= nil, "and the fight goes on after it")
		-- somebody leaves in the middle of the next one
		n = change(inst, players)
		if #cines(n, "bossPhase") > 0 then
			D.leave(players[4])
			D.skipIntro(players[1], nil)
			D.skipIntro(players[2], nil)
			check(inst.intro.over == true, "one leaves mid-scene: two of the three left are enough")
		else
			check(false, "a third phase to change to")
		end
		table.remove(players, 4)
		for _ = 1, 8 do
			step(1)
		end
		check((boss.m.inertUntil or 0) < T.now, "and nothing is left standing still")
		-- the last blow
		n = #Wd.sent
		local room = inst.rooms[inst.at]
		boss.m.felledBy = players[2]
		players[2].DisplayName = "Hunter Two"
		local rest = nil
		for _, x in aliveIn(room) do
			if x ~= boss.m and not rest then
				rest = x -- (one of its pack fights on)
			elseif x ~= boss.m then
				x.hum.Health = 0
			end
		end
		boss.m.hum.Health = 0
		step(1)
		if rest then
			local view = nil
			for i = n + 1, #Wd.sent do
				local v = type(Wd.sent[i].d) == "table" and Wd.sent[i].d.dungeon
				view = if type(v) == "table" then v else view
			end
			check(view and view.boss and view.boss.hp == 0 and string.find(tostring(view.objective), "Finish the rest", 1, true) ~= nil, "its pack fights on: the screen says it is down, and what is left to do", view and view.objective)
		else
			print("  note  nobody of its pack was left to fight on")
		end
		c = cines(n, "lastBlow")
		d = c[1] and c[1].d
		check(#c == 3 and d.who == "Hunter Two" and d.killer == players[2].UserId and d.hold == Ent.FALL, "the last blow: everyone left sees who did it", d and d.who)
		check(not inst.done and boss.m.model.Parent ~= nil, "the Gate isn't over while it falls, and its body is there for the scene")
		calm = through(inst, players)
		check(calm, "nobody is hurt or moved meanwhile")
		for _ = 1, 12 do
			for _, x in aliveIn(room) do
				x.hum.Health = 0
			end
			step(1)
		end
		local g = cines(n, "gateCleared")
		check(inst.done and inst.state == "won" and g[1] and g[1].d.quiet == true, "then the Gate is cleared, in words only")
	else
		check(false, "the way to its room")
	end

	local inst2, four = party(8401, true)
	if inst2 and #four == 4 and toBoss(inst2, four) then
		local n = wake(inst2, four)
		local d = (cines(n, "bossIntro")[1] or {}).d
		check(d and d.seen == true and d.hold <= 1.8, "a boss all four have met only says its name", d and d.hold)
		step(12)
		n = change(inst2, four)
		d = (cines(n, "bossPhase")[1] or {}).d
		check(d and d.seen == true and d.hold == Ent.PHASE_SEEN, "and changes in a breath", d and d.hold)
	else
		check(false, "the second party's way to its room")
	end

	local inst3, them = party(8501, false, true)
	if inst3 and #them == 4 and toBoss(inst3, them) then
		local n = wake(inst3, them)
		local d = (cines(n, "bossIntro")[1] or {}).d
		check(d and d.asleep == true and d.hold == Ent.SEEN, "one found asleep makes no entrance: its name, and you may walk up to it", d and tostring(d.asleep) .. " " .. tostring(d.hold))
	else
		check(false, "the third party's way to its room")
	end
end

print(if failures == 0 then "\nboss_games_check: all ok" else string.format("\nboss_games_check: %d FAILED", failures))
if failures > 0 then
	process.exit(1)
end
