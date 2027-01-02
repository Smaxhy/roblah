--[[
	BOSS MOMENTS IN A WALKED FIGHT (BitLeveling, server). At each phase change of the end boss of
	a walked Gate (server/HunterLive/Dungeon) and of a world boss (server/HunterLive/WorldBoss),
	the Hunters in the fight play one short moment together (1 to 4 of them; with more it only
	goes quicker). The boss's family picks it, as in the life-sim's turn fights
	(Engine/FightTurns.GAMES and familyOf):

	  WEAPONS LOCKED  struggle   the boss locks blades with you and holds still: every Hunter in
	                             the fight attacks fast (or taps PUSH) to push it back before time
	                             runs out. Won: it staggers, and is open (takes more) for a while.
	  WEAK POINTS     weakpoint  glowing points stand out on its body and light up one at a time,
	                             in order: hit the lit one, from its side, before it moves on. Won:
	                             it staggers and is open.
	  RUNE CIRCLE     runes      runes on the floor light up in an order while its shield goes up:
	                             step on them in the same order to break the shield (a wrong one
	                             starts the order again). Won: the shield breaks.
	  POWER CRYSTALS  crystals   crystals rise round the room and feed it (it mends while any is
	                             standing): break them all. Won: they burst, and it takes the blast.

	  WEAK POINT      quick      between two phases, when nothing new has come for a while: one glowing
	                             point, five seconds. Hit it and it staggers; miss it and nothing happens.

	Failing costs Health or makes the boss stronger, and never locks the fight: the moment always
	ends when its time is up, and the fight goes on as before. The server decides everything:
	taps are limited per Hunter (TUNE.struggle.rate a second), a blow counts from where the
	Hunter stands, a step from where their character is.

		local g = BossGames.start(o)     o = { def, id, phase, kind?, quick?, root = the boss's BasePart,
		                                   center, floorY, span (room to use round the centre),
		                                   players = { Player }, now, parent, seed, mend = fn(share),
		                                   pointRadius?, pointLift? (a colossus's weak points: how
		                                   far round it, and how high over the floor) }
		BossGames.tap(g, player, now) -> boolean            a tap (true: the moment took it)
		BossGames.hit(g, player, pos, heavy, now) -> boolean a blow (a weak point, a crystal)
		BossGames.step(g, now, where) -> result?           where = { [player] = Vector3 };
		                                                     result = { won, perfect, timedOut, kind }
		BossGames.view(g, now) -> table                      what the HUD shows (CombatHud:setGame)
		BossGames.effects(g, result) -> table                what winning or losing does; the
		                                                     caller (Dungeon, WorldBoss) applies it
		BossGames.stop(g)                                    its parts go
	tests/boss_games_check.luau plays every kind won, failed and timed out, alone and in fours.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FightTurns: any = nil
pcall(function()
	FightTurns = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Engine"):WaitForChild("FightTurns"))
end)

local BossGames = {}

BossGames.KINDS = { "struggle", "weakpoint", "runes", "crystals" }

-- the numbers (a later phase change is a little harder: `hard` = phase - 2)
BossGames.TUNE = {
	struggle = { time = 6, need = 20, perHunter = 12, hard = 4, rate = 12 },
	weakpoint = { rounds = 3, window = 4.5, minWindow = 3.2, reach = 9 },
	runes = { pads = 4, each = 0.9, time = 16, padRadius = 4.5, ring = 26 },
	crystals = { count = 3, hits = 3, time = 14, perCrystal = 2, reach = 8, ring = 24, mend = 0 }, -- (they never mend it: the owner, "they keep healing")
	quick = { window = 5, stagger = 1.6, expose = 1.35, exposeFor = 4 },
	win = { stagger = 3, struggleStagger = 4, expose = 1.5, exposeFor = 8, burst = 0.05 },
	fail = { hurt = 0.15, weakHurt = 0.08, buff = 1.1, heal = 0, crystalHeal = 0, crystalBuff = 1.12 }, -- (a lost moment makes it angrier; it gives nothing back)
}
local T = BossGames.TUNE

BossGames.WORDS = {
	-- (one short line each: what to do, nothing else)
	struggle = { title = "WEAPONS LOCKED", tip = "Attack fast to push it back!" },
	weakpoint = { title = "WEAK POINTS", tip = "Hit the glowing spot before it moves!" },
	runes = { title = "RUNE CIRCLE", tip = "Watch the runes, then step on them in order!" },
	crystals = { title = "POWER CRYSTALS", tip = "Break the crystals feeding it!" },
}
local RUNE_COLORS = {
	Color3.fromRGB(255, 96, 96),
	Color3.fromRGB(255, 206, 92),
	Color3.fromRGB(110, 220, 140),
	Color3.fromRGB(96, 168, 255),
	Color3.fromRGB(200, 130, 255),
}
local GOLD = Color3.fromRGB(255, 206, 110)
local DIM = Color3.fromRGB(70, 76, 104)
local CRYSTAL = Color3.fromRGB(120, 230, 220)
local WRONG = Color3.fromRGB(255, 64, 76)

-- ── small helpers ──────────────────────────────────────────────────────────────
local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
local function flatDist(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end
local function rngOf(seed: number?): () -> number
	local s = math.floor(math.abs(seed or 7)) % 2147483646 + 1
	return function(): number
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end
local function pickInt(r: () -> number, a: number, b: number): number
	return math.min(b, a + math.floor(r() * (b - a + 1)))
end
local function count(players: { any }): number
	return math.clamp(#players, 1, 4)
end
local function isIn(g: any, player: any): boolean
	return g.who[player] == true
end

-- the family's moments, by phase (the same table as the turn fights')
function BossGames.kindFor(def: any, id: string?, phase: number): (string, string)
	local family = "brute"
	if FightTurns and FightTurns.familyOf then
		local ok, f = pcall(FightTurns.familyOf, def, id)
		if ok and type(f) == "string" then
			family = f
		end
	end
	local list = (FightTurns and FightTurns.GAMES and FightTurns.GAMES[family]) or { "struggle", "weakpoint" }
	local idx = ((math.max(2, phase) - 2) % #list) + 1
	return list[idx], family
end

local function part(g: any, props: any): BasePart?
	local ok, p = pcall(function()
		local x = Instance.new("Part")
		x.Anchored = true
		x.CanCollide = false
		x.CastShadow = false
		x.Material = Enum.Material.Neon
		for k, v in props do
			x[k] = v
		end
		-- (the moment's own marks are the one bright thing to aim at: kept Neon, Hunter/NeonRule)
		x:SetAttribute("NeonOK", true)
		x.Parent = g.parent
		return x
	end)
	if ok and p then
		table.insert(g.parts, p)
		return p
	end
	return nil
end
-- (written only when it changes: a step paints every mark, and an unchanged write still costs)
local painted: { [any]: string } = setmetatable({}, { __mode = "k" }) :: any
local function paint(p: BasePart?, color: Color3, transparency: number)
	if p then
		local key = string.format("%.3f,%.3f,%.3f,%.2f", color.R, color.G, color.B, transparency)
		if painted[p] == key then
			return
		end
		painted[p] = key
		pcall(function()
			p.Color = color
			p.Transparency = transparency
		end)
	end
end
local function destroy(p: Instance?)
	if p then
		pcall(function()
			p:Destroy()
		end)
	end
end

-- ── starting one ───────────────────────────────────────────────────────────────
function BossGames.start(o: any): any
	local now = o.now or os.clock()
	local phase = math.max(2, o.phase or 2)
	local kind, family = if o.quick then "weakpoint" else o.kind, nil
	if not kind then
		kind, family = BossGames.kindFor(o.def, o.id, phase)
	end
	if not family then
		local _, f = BossGames.kindFor(o.def, o.id, phase)
		family = f
	end
	local hard = if o.quick then 0 else math.clamp(phase - 2, 0, 2)
	local players = o.players or {}
	local n = count(players)
	local who = {}
	for _, p in players do
		who[p] = true
	end
	local words = BossGames.WORDS[kind] or BossGames.WORDS.struggle
	local thing = FightTurns and FightTurns.FAMILY_THING and FightTurns.FAMILY_THING[family] and FightTurns.FAMILY_THING[family][kind] or nil
	local tip = words.tip
	if kind == "weakpoint" and thing then
		tip = "Hit " .. thing .. " when it glows, from its side!"
	elseif kind == "crystals" and thing then
		tip = "Break the " .. thing .. "! They are feeding it."
	end
	local r = rngOf(o.seed or math.floor(now * 1000))
	local g: any = {
		kind = kind,
		family = family,
		phase = phase,
		hard = hard,
		title = words.title,
		tip = tip,
		startAt = now,
		players = players,
		n = n,
		who = who,
		parts = {},
		parent = o.parent,
		root = o.root,
		center = o.center or (o.root and o.root.Position) or Vector3.new(0, 0, 0),
		floorY = o.floorY or (o.center and o.center.Y) or 0,
		span = o.span or 30,
		mend = o.mend,
		mended = 0,
		quick = o.quick == true or nil,
		done = false,
		mistakes = 0,
	}
	if kind == "struggle" then
		local t = T.struggle
		g.time = t.time
		g.need = t.need + t.perHunter * (n - 1) + t.hard * hard
		g.taps = 0
		g.lastTap = {}
	elseif kind == "weakpoint" then
		local t = T.weakpoint
		g.points = 4 + (if hard >= 1 then 1 else 0)
		g.rounds = if g.quick then 1 else t.rounds + (if n >= 3 or hard >= 1 then 1 else 0)
		g.enough = math.max(1, g.rounds - 1)
		g.window = if g.quick then T.quick.window else math.max(t.minWindow, t.window - 0.4 * hard)
		g.time = g.rounds * g.window + (if g.quick then 0.1 else 1.5)
		g.title = if g.quick then "WEAK POINT" else g.title
		g.hits = 0
		g.round = 1
		g.roundAt = now
		g.order = {}
		local last = 0
		for i = 1, g.rounds do
			local k = pickInt(r, 1, g.points)
			if k == last then
				k = (k % g.points) + 1
			end
			g.order[i] = k
			last = k
		end
		-- the points round its body, at chest height, in its own frame (they turn with it)
		local size = (o.root and o.root.Size) or Vector3.new(4, 4, 4)
		g.pointRadius = o.pointRadius or math.max(2.5, math.max(size.X, size.Z) * 0.6)
		g.pointSize = math.clamp(g.pointRadius * 0.55, 1.6, 6)
		-- (a colossus: its points stand at a Hunter's reach over the floor, round its feet)
		g.pointLift = o.pointLift
		g.pointParts = {}
		g.offsets = {}
		for i = 1, g.points do
			local a = (i - 1) / g.points * math.pi * 2
			g.offsets[i] = Vector3.new(math.sin(a) * g.pointRadius, if g.pointLift then 0 else size.Y * 0.15, -math.cos(a) * g.pointRadius)
			g.pointParts[i] = part(g, { Name = "WeakPoint" .. i, Shape = Enum.PartType.Ball, Size = Vector3.new(g.pointSize, g.pointSize, g.pointSize), Color = DIM, Transparency = 0.45 })
		end
		BossGames.follow(g)
	elseif kind == "runes" then
		local t = T.runes
		g.pads = t.pads + (if n >= 3 or hard >= 1 then 1 else 0)
		local order = {}
		for i = 1, g.pads do
			order[i] = i
		end
		for i = #order, 2, -1 do
			local j = pickInt(r, 1, i)
			order[i], order[j] = order[j], order[i]
		end
		g.order = order
		g.showFor = t.each * #order + 0.6
		g.time = g.showFor + t.time
		g.progress = 0
		g.onPad = {}
		g.padParts = {}
		g.padAt = {}
		local ring = math.min(g.span * 0.45, t.ring)
		for i = 1, g.pads do
			local a = (i - 1) / g.pads * math.pi * 2
			local at = Vector3.new(g.center.X + math.sin(a) * ring, g.floorY, g.center.Z - math.cos(a) * ring)
			g.padAt[i] = at
			g.padParts[i] = part(g, {
				Name = "RunePad" .. i,
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.4, t.padRadius * 2, t.padRadius * 2),
				CFrame = CFrame.new(at + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.rad(90)),
				Color = RUNE_COLORS[((i - 1) % #RUNE_COLORS) + 1]:Lerp(Color3.new(0, 0, 0), 0.55),
				Transparency = 0.35,
			})
		end
	else
		local t = T.crystals
		g.count = t.count + (if n >= 3 then 1 else 0)
		g.hitsEach = math.min(6, t.hits + (n - 1))
		g.time = t.time + t.perCrystal * g.count
		g.broken = 0
		g.crystalHp = {}
		g.crystalParts = {}
		g.crystalAt = {}
		local ring = math.min(g.span * 0.42, t.ring)
		local turn = r() * math.pi
		for i = 1, g.count do
			local a = turn + (i - 1) / g.count * math.pi * 2
			local at = Vector3.new(g.center.X + math.sin(a) * ring, g.floorY, g.center.Z - math.cos(a) * ring)
			g.crystalAt[i] = at
			g.crystalHp[i] = g.hitsEach
			g.crystalParts[i] = part(g, {
				Name = "PowerCrystal" .. i,
				Size = Vector3.new(2.6, 6, 2.6),
				CFrame = CFrame.new(at + Vector3.new(0, 3.2, 0)) * CFrame.Angles(0, a, math.rad(45)),
				Color = CRYSTAL,
				Transparency = 0.1,
			})
		end
	end
	g.endAt = now + g.time
	return g
end

-- (weak points ride on the boss as it moves and turns)
function BossGames.follow(g: any)
	if g.kind ~= "weakpoint" then
		return
	end
	local root = g.root
	local cf = nil
	pcall(function()
		cf = root.CFrame
	end)
	if not cf then
		return
	end
	if g.pointLift then
		-- (turned with it, but level, at the floor's height plus the lift)
		local look = flat(cf.LookVector)
		local yaw = if look.Magnitude > 1e-3 then math.atan2(-look.X, -look.Z) else 0
		local at = cf.Position
		cf = CFrame.new(at.X, g.floorY + g.pointLift, at.Z) * CFrame.Angles(0, yaw, 0)
	end
	-- (one write each, and only when the boss has moved: a standing boss's points aren't sent again)
	local last = g.followedAt
	if last and (last.Position - cf.Position).Magnitude < 0.05 and last.LookVector:Dot(cf.LookVector) > 0.9999 then
		return
	end
	g.followedAt = cf
	for i, p in g.pointParts do
		pcall(function()
			p.CFrame = cf * CFrame.new(g.offsets[i])
		end)
	end
end

local function pointPos(g: any, i: number): Vector3?
	local p = g.pointParts and g.pointParts[i]
	local ok, v = pcall(function()
		return p.CFrame.Position
	end)
	return if ok then v else nil
end

-- ── a tap (WEAPONS LOCKED): true when the moment took it ─────────────────────────
function BossGames.tap(g: any, player: any, now: number): boolean
	if not g or g.done or g.kind ~= "struggle" or not isIn(g, player) then
		return false
	end
	-- (any tap of a locked Hunter is the moment's, even one too quick to count: no blow lands
	-- while blades are locked)
	local last = g.lastTap[player] or -math.huge
	if now - last >= 1 / T.struggle.rate - 1e-6 then
		g.lastTap[player] = now
		g.taps += 1
		if g.taps >= g.need then
			g.result = { won = true, perfect = now - g.startAt <= g.time * 0.5, kind = g.kind }
		end
	end
	return true
end

-- ── a blow (WEAK POINTS, POWER CRYSTALS) ────────────────────────────────────────
function BossGames.hit(g: any, player: any, pos: Vector3, heavy: boolean?, now: number): boolean
	if not g or g.done or g.result or not isIn(g, player) then
		return false
	end
	if g.kind == "weakpoint" then
		local lit = g.order[g.round]
		local at = lit and pointPos(g, lit)
		if not at then
			return false
		end
		-- from its side: nearer that point than the boss's middle, within a blow's reach
		local mid = nil
		pcall(function()
			mid = g.root.Position
		end)
		mid = mid or g.center
		local reach = T.weakpoint.reach + g.pointRadius + (if heavy then 3 else 0)
		local toYou, toPoint = flat(pos - mid), flat(at - mid)
		local side = toYou.Magnitude > 0.5 and toPoint.Magnitude > 0.1 and toYou.Unit:Dot(toPoint.Unit) > 0.35
		if side and flatDist(pos, at) <= reach then
			g.hits += 1
			g.flash = { at = at, good = true, t = now }
			g.round += 1
			g.roundAt = now
			if g.round > g.rounds then
				g.result = { won = g.hits >= g.enough, perfect = g.hits >= g.rounds, kind = g.kind }
			end
			return true
		end
		return false
	elseif g.kind == "crystals" then
		local best, bd = nil, math.huge
		for i, at in g.crystalAt do
			if g.crystalHp[i] > 0 then
				local d = flatDist(pos, at)
				if d < bd then
					best, bd = i, d
				end
			end
		end
		if best and bd <= T.crystals.reach + (if heavy then 3 else 0) then
			g.crystalHp[best] = math.max(0, g.crystalHp[best] - (if heavy then 2 else 1))
			local p = g.crystalParts[best]
			if g.crystalHp[best] <= 0 then
				g.broken += 1
				destroy(p)
				g.flash = { at = g.crystalAt[best], good = true, t = now }
				if g.broken >= g.count then
					g.result = { won = true, perfect = now - g.startAt <= g.time * 0.6, kind = g.kind }
				end
			else
				paint(p, CRYSTAL, 0.1 + 0.6 * (1 - g.crystalHp[best] / g.hitsEach))
			end
			return true
		end
	end
	return false
end

-- ── each step: the order shown, the rounds, the steps, the time ──────────────────
function BossGames.step(g: any, now: number, where: { [any]: Vector3 }?): any?
	if not g or g.done then
		return nil
	end
	local dt = math.clamp(now - (g.lastStep or now), 0, 1)
	g.lastStep = now
	if g.kind == "weakpoint" then
		BossGames.follow(g)
		-- the lit one: the round's; the rest dim
		if not g.result and now - g.roundAt >= g.window then
			g.round += 1
			g.roundAt = now
			g.mistakes += 1
			if g.round > g.rounds then
				g.result = { won = g.hits >= g.enough, perfect = false, kind = g.kind }
			end
		end
		local lit = g.order[g.round]
		for i, p in g.pointParts do
			paint(p, if i == lit then GOLD else DIM, if i == lit then 0 else 0.45)
		end
	elseif g.kind == "runes" then
		local showing = now - g.startAt < g.showFor
		if showing then
			local k = math.floor((now - g.startAt) / T.runes.each) + 1
			local lit = g.order[k]
			for i, p in g.padParts do
				local c = RUNE_COLORS[((i - 1) % #RUNE_COLORS) + 1]
				paint(p, if i == lit then c else c:Lerp(Color3.new(0, 0, 0), 0.55), if i == lit then 0 else 0.35)
			end
		else
			local wrongFor = g.wrongAt and now - g.wrongAt < 0.6
			for i, p in g.padParts do
				local c = RUNE_COLORS[((i - 1) % #RUNE_COLORS) + 1]
				local done = false
				for k = 1, g.progress do
					if g.order[k] == i then
						done = true
					end
				end
				paint(p, if wrongFor then WRONG elseif done then c else c:Lerp(Color3.new(0, 0, 0), 0.55), if done or wrongFor then 0 else 0.35)
			end
			-- steps: a Hunter onto a pad (once each time they step on it)
			if not g.result then
				for player, pos in where or {} do
					if isIn(g, player) then
						local on = nil
						for i, at in g.padAt do
							if flatDist(pos, at) <= T.runes.padRadius and math.abs(pos.Y - g.floorY) <= 8 then
								on = i
							end
						end
						if on ~= g.onPad[player] then
							g.onPad[player] = on
							if on then
								local want = g.order[g.progress + 1]
								if on == want then
									g.progress += 1
									if g.progress >= #g.order then
										g.result = { won = true, perfect = g.mistakes == 0, kind = g.kind }
										break
									end
								elseif not table.find({ table.unpack(g.order, 1, g.progress) }, on) then
									-- a wrong rune: the order starts again (standing on one already
									-- lit is no mistake)
									g.progress = 0
									g.mistakes += 1
									g.wrongAt = now
								end
							end
						end
					end
				end
			end
		end
	elseif g.kind == "crystals" then
		local standing = g.count - g.broken
		if standing > 0 and g.mend and not g.result then
			local share = math.min(T.crystals.mend * standing * dt, T.fail.heal - g.mended)
			if share > 0 then
				g.mended += share
				pcall(g.mend, share)
			end
		end
	end
	if not g.result and now >= g.endAt then
		local won = false
		if g.kind == "weakpoint" then
			won = g.hits >= g.enough
		end
		g.result = { won = won, perfect = false, timedOut = true, kind = g.kind }
	end
	if g.result then
		g.done = true
		g.endedAt = now
		return g.result
	end
	return nil
end

-- how often the HUD is told a moment's meter moved (seconds): a struggle's taps come in at a
-- dozen a second from each Hunter, and each one was a message to everyone in the fight
BossGames.TELL_EVERY = 0.12
-- (two of the callers' keys "progress|need|round|watching|wrong": anything but the progress
-- changed, so it's told at once)
function BossGames.urgent(was: string?, now: string): boolean
	if type(was) ~= "string" then
		return true
	end
	local a = string.split(was, "|")
	local b = string.split(now, "|")
	for i = 2, math.max(#a, #b) do
		if a[i] ~= b[i] then
			return true
		end
	end
	return false
end

-- what the HUD shows (client/UI/CombatHud.luau setGame)
function BossGames.view(g: any, now: number): any
	local v: any = {
		kind = g.kind,
		family = g.family,
		title = g.title,
		tip = g.tip,
		phase = g.phase,
		time = g.time,
		left = math.max(0, math.floor((g.endAt - now) * 10 + 0.5) / 10),
		hunters = g.n,
	}
	if g.kind == "struggle" then
		v.progress, v.need = g.taps, g.need
	elseif g.kind == "weakpoint" then
		v.progress, v.need = g.hits, g.rounds
		v.round = math.min(g.round, g.rounds)
	elseif g.kind == "runes" then
		v.progress, v.need = g.progress, #g.order
		v.watching = now - g.startAt < g.showFor or nil
		if v.watching then
			v.showLeft = math.max(0, math.floor((g.showFor - (now - g.startAt)) * 10 + 0.5) / 10)
		end
		v.wrong = (g.wrongAt and now - g.wrongAt < 0.6) or nil
	else
		v.progress, v.need = g.broken, g.count
	end
	if g.result then
		v.done = true
		v.won = g.result.won == true
	end
	return v
end

-- what winning or losing does (Dungeon and WorldBoss apply it to their boss and Hunters):
--   stagger = seconds it stands stunned; expose = its blows-taken multiplier, for exposeFor s;
--   shieldOff = its rune shield goes; burst = a share of its Health it loses; hurt = a share of
--   each Hunter's Health they lose; heal = a share of its Health it mends; buff = its blows'
--   multiplier from now on; line = one short line to say
function BossGames.effects(g: any, result: any): any
	local W, F = T.win, T.fail
	if g.quick then
		if result and result.won then
			return { won = true, stagger = T.quick.stagger, expose = T.quick.expose, exposeFor = T.quick.exposeFor, line = "Right in the weak spot! Hit it now!" }
		end
		return { won = false } -- (missed: the spot is gone, and that is all)
	end
	if result and result.won then
		local e: any = { won = true, stagger = W.stagger, expose = W.expose, exposeFor = W.exposeFor }
		if g.kind == "struggle" then
			e.stagger = W.struggleStagger
			e.line = "You push it back! It staggers. Hit it now!"
		elseif g.kind == "weakpoint" then
			e.line = "Its weak point cracks! It staggers. Hit it now!"
		elseif g.kind == "runes" then
			e.shieldOff = true
			e.line = "The rune circle breaks its shield! Hit it now!"
		else
			e.burst = W.burst
			e.line = "The crystals burst, and it takes the blast!"
		end
		return e
	end
	local e: any = { won = false, shieldOff = true }
	if g.kind == "struggle" then
		e.hurt = F.hurt
		e.line = "It throws you back!"
	elseif g.kind == "weakpoint" then
		e.hurt, e.buff = F.weakHurt, F.buff
		e.line = "It roars. It's angrier now!"
	elseif g.kind == "runes" then
		e.buff = F.buff
		e.line = "The circle fades. It comes out angrier!"
	else
		local standing = math.max(0, (g.count or 0) - (g.broken or 0))
		e.heal = if F.crystalHeal > 0 then math.clamp(F.crystalHeal * standing, 0, math.max(0, F.heal - (g.mended or 0))) else nil
		e.buff = F.crystalBuff
		e.line = "The crystals pour their power into it!"
	end
	return e
end

function BossGames.stop(g: any)
	if not g then
		return
	end
	g.done = true
	for _, p in g.parts do
		destroy(p)
	end
	g.parts = {}
end

return BossGames
