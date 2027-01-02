--[[
	THE MONARCH (the hourly invasion, server): forty studs tall, two forms, four different fights.

	ITS BODY is Hunter/MonsterPack's ("inv_<id>", a person in two forms). Like a world boss it is scaled up
	and stands in the street for real; Hunters' blows find it through a stand-in at the street under it (the
	"Core"), which carries its Humanoid: every blow, move, burn and parry of the game works on it unchanged.
	ITS HEALTH is a crowd's fight for whoever is there (WorkKit.fit), one Hunter alone or sixteen. It is not
	a wall: what is hard is what it does.
	EVERY ATTACK IS MARKED on the floor first and has its own way out, which the bar says in a few words
	(Lords.moves[...].tip). Each of the four has five of its own; the last of them comes only in the second
	form, fills the whole place and leaves a few BLUE CIRCLES. Whoever answers it well gets their turn: after
	it the Monarch is out of breath for a few seconds and takes a third more.

		M.ready(ev)           it stands there (made, on the ground), whatever part this is
		M.arrive(ev, now)     it is made high up and falls; M.falling(ev, now) sets it down at its moment
		M.wake(ev, now)       it fights           M.rest(ev)   nothing moves, nothing hurts
		M.second(ev)          its second form
		M.step(ev, now)       walks, picks an attack
		M.share(ev) -> 0..1   its Health
		M.felt(ev, amount, player)
		M.over(ev, won, now)  it falls, or it goes back up      M.gone(ev)   take away what is left of it

	A NEW ATTACK is one function in MOVES below and one line in Hunter/Invasion/Lords (its name and the way
	out). C is what it gets: C.here, C.there (somebody's feet), C.dir (toward them), C.mark(shape, at, o,
	after, share), C.safe(n, after), C.later(t, f), C.rng, C.second, C.folk (everybody close), C.run(far) (how far
	it is open that way), C.dash(after, far) (it goes there itself).
	THE CHARGE AND THE STAMP are every Monarch's: it doesn't choose them by turns, they answer what you do. Somebody
	runs, or shoots from far: it is there. Somebody stays under its feet: they find out why not to (Config.monarch.rush).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Monarch = {}

local function flatUnit(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.new(0, 0, -1)
end
local function turned(dir: Vector3, degrees: number): Vector3
	return CFrame.Angles(0, math.rad(degrees), 0):VectorToWorldSpace(dir)
end
local function yawOf(d: Vector3): number
	return math.atan2(-d.X, -d.Z)
end

-- ════════════════════════════ THE ATTACKS ════════════════════════════
-- Each returns how long it takes. share: of the Health of whoever it hits, before their guard and armor.
local MOVES: { [string]: (any) -> number } = {}

-- ── CORROW: everything he does keeps time, like a bell ──
function MOVES.swing(C: any): number
	-- the bell's tongue comes round: get behind him. In his second form he turns and does it again
	C.mark("cone", C.here, { radius = 64, angle = 140, dir = C.dir }, 1.3, 0.34)
	if C.second then
		C.mark("cone", C.here, { radius = 64, angle = 140, dir = -C.dir }, 2.2, 0.34)
		return 2.3
	end
	return 1.4
end
function MOVES.toll(C: any): number
	-- rings going out from him, one after another: step into each one after it has burst
	local rings = { { nil, 24 }, { 24, 46 }, { 46, 70 }, { 70, 96 } }
	local n = if C.second then 4 else 3
	local inward = C.second and C.count % 2 == 0
	for i = 1, n do
		local r = rings[if inward then n + 1 - i else i]
		C.mark(if r[1] then "ring" else "circle", C.here, { radius = r[2], inner = r[1] }, 1.3 + (i - 1) * 0.8, 0.3, "toll")
	end
	return 1.4 + (n - 1) * 0.8
end
function MOVES.handbells(C: any): number
	-- bells fall where you stand, and ring a second time, wider: keep moving
	local n = math.clamp(#C.folk + (if C.second then 3 else 2), 3, 9)
	for i = 1, n do
		local at = C.spot(i, 17)
		C.mark("circle", at, { radius = 11, look = "bell" }, 1.2 + i * 0.12, 0.24, "bell" .. i)
		C.mark("circle", at, { radius = 18, look = "ring" }, 2.4 + i * 0.12, 0.24, "bell" .. i)
	end
	return 2.6 + n * 0.12
end
function MOVES.pulse(C: any): number
	-- close to him it is quiet
	C.mark("ring", C.here, { radius = 98, inner = 17 }, 1.9, 0.42)
	return 2
end

-- ── ISAURA: thin, sharp and everywhere; there is always a gap ──
function MOVES.lance(C: any): number
	-- the long spear, three times, each at where somebody is by then: step to the side, not back
	for i = 0, (if C.second then 3 else 2) do
		C.later(i * 0.7, function()
			local there = C.spot(i + 1, 0)
			C.mark("line", C.here, { length = 140, width = 14, dir = flatUnit(there - C.here) }, 1.1, 0.3)
		end)
	end
	return if C.second then 3.3 else 2.6
end
function MOVES.rain(C: any): number
	-- drops all over the place, never two on one spot: walk between them
	local n = math.clamp(12 + #C.folk * 2 + (if C.second then 5 else 0), 14, 30)
	local taken = {}
	for i = 1, n do
		local at = C.spot(i, 34)
		for _ = 1, 6 do
			local near = false
			for _, o in taken do
				if (o - at).Magnitude < 12.5 then
					near = true
				end
			end
			if not near then
				break
			end
			at = C.spot(i, 44)
		end
		table.insert(taken, at)
		C.mark("circle", at, { radius = 7.5, look = "shard" }, 1.15 + i * 0.09, 0.2, "rain")
	end
	return 1.3 + n * 0.09
end
function MOVES.panes(C: any): number
	-- walls of glass, crossing: stand in a square between the lines. In her second form they come twice
	local turn = C.rng:NextNumber(0, 90)
	for wave = 0, (if C.second then 1 else 0) do
		for across = 0, 1 do
			local dir = turned(Vector3.new(0, 0, -1), turn + across * 90)
			local side = Vector3.new(-dir.Z, 0, dir.X)
			for k = -2, 2 do
				C.mark("line", C.here + side * ((k + wave * 0.5) * 27) - dir * 70, { length = 140, width = 10, dir = dir }, 1.7 + wave * 1.25, 0.32, "panes" .. wave)
			end
		end
	end
	return if C.second then 3.1 else 1.9
end
function MOVES.wheel(C: any): number
	-- four blades that turn: turn with them
	local a0, way = C.rng:NextNumber(0, 90), if C.rng:NextNumber() < 0.5 then 1 else -1
	for i = 0, 6 do
		C.later(i * 0.5, function()
			for b = 0, 3 do
				C.mark("line", C.here, { length = 98, width = 10, dir = turned(Vector3.new(0, 0, -1), a0 + b * 90 + way * i * 17) }, 1.15, 0.25, "wheel" .. math.floor(i / 2))
			end
		end)
	end
	return 4.3
end

-- ── MARROWEN: she cuts, in order; the ground she has just cut is safe ──
function MOVES.halves(C: any): number
	-- one side, then the other: stand on the side she cut first
	local side = if C.rng:NextNumber() < 0.5 then 90 else -90
	C.mark("cone", C.here, { radius = 80, angle = 178, dir = turned(C.dir, side) }, 1.45, 0.34)
	C.mark("cone", C.here, { radius = 80, angle = 178, dir = turned(C.dir, -side) }, 2.65, 0.34)
	return 2.8
end
function MOVES.seeds(C: any): number
	-- planted along a path, bursting in that order
	local n = if C.second then 11 else 8
	local at = C.there
	local dir = turned(C.dir, C.rng:NextNumber(60, 120) * (if C.rng:NextNumber() < 0.5 then 1 else -1))
	at -= dir * (n / 2) * 11
	for i = 1, n do
		C.mark("circle", at + dir * (i - 1) * 11, { radius = 13.5, look = "seed" }, 1.2 + i * 0.26, 0.24, "seeds")
		dir = turned(dir, C.rng:NextNumber(-16, 16))
	end
	return 1.4 + n * 0.26
end
function MOVES.reap(C: any): number
	-- the whole field, but not the ground at her feet: run in close
	C.mark("ring", C.here, { radius = 100, inner = 16 }, 1.85, 0.42)
	return 1.95
end
function MOVES.rows(C: any): number
	-- every other row, then the rows between
	local dir = turned(C.dir, C.rng:NextNumber(-30, 30))
	local side = Vector3.new(-dir.Z, 0, dir.X)
	for k = -4, 4 do
		C.mark("line", C.here + side * (k * 16) - dir * 76, { length = 152, width = 15.5, dir = dir }, if k % 2 == 0 then 1.6 else 2.9, 0.34, "rows" .. k % 2)
	end
	return 3.05
end

-- ── SAVERNE: heavy, slow and wet; what he throws comes back ──
function MOVES.anchor(C: any): number
	-- the anchor lands, then the chain pulls it home: leave the circle, then leave the chain
	local n = if C.second then 2 else 1
	for i = 1, n do
		local at = C.spot(i, 3)
		local dir = flatUnit(at - C.here)
		local far = math.clamp((Vector3.new(at.X, 0, at.Z) - Vector3.new(C.here.X, 0, C.here.Z)).Magnitude + 12, 30, 100)
		C.mark("circle", at, { radius = 21, look = "anchor" }, 1.4 + (i - 1) * 0.5, 0.36)
		C.mark("line", C.here, { length = far, width = 16, dir = dir, look = "chain" }, 2.45 + (i - 1) * 0.5, 0.3)
	end
	return 2.6 + (n - 1) * 0.5
end
function MOVES.tide(C: any): number
	-- a wave crosses the whole place; each row of it has one gap, and the gap wanders
	local dir = turned(C.dir, C.rng:NextNumber(-40, 40))
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local gap = C.rng:NextNumber(-22, 22)
	local W, rows = 74, 7
	for i = 1, rows do
		local base = C.here + dir * ((i - (rows + 1) / 2) * 17 - 6)
		gap = math.clamp(gap + C.rng:NextNumber(-13, 13), -40, 40)
		local after = 1.5 + i * 0.38
		for _, s in { -1, 1 } do
			local from = gap + s * 10
			local long = math.max(2, (if s > 0 then W - from else from + W))
			C.mark("line", base + side * from, { length = long, width = 16, dir = side * s, look = "wave" }, after, 0.32, "tide")
		end
	end
	return 1.7 + rows * 0.38
end
function MOVES.whirl(C: any): number
	-- first in close to him, then out
	C.mark("ring", C.here, { radius = 90, inner = 16 }, 1.75, 0.34, "whirl1")
	C.mark("circle", C.here, { radius = 31 }, 3.05, 0.36, "whirl2")
	return 3.2
end
function MOVES.geysers(C: any): number
	-- the street boils under your feet and follows: keep moving
	local n = math.clamp(#C.folk, 2, 6)
	for burst = 0, (if C.second then 5 else 4) do
		C.later(burst * 0.5, function()
			for i = 1, n do
				C.mark("circle", C.spot(i, if i > #C.folk then 24 else 2), { radius = 10, look = "geyser" }, 0.95, 0.2, "g" .. burst)
			end
		end)
	end
	return if C.second then 3.7 else 3.2
end

-- ── ALL FOUR OF THEM ──
function MOVES.rush(C: any): number
	-- down the street, straight at whoever is far away; the road opens behind it: get out of the line. In its second
	-- form it stamps where it stops
	local after = if C.second then 1.05 else 1.3
	local far, wall = C.run(math.clamp(C.gap + 12, C.long[1], C.long[2]))
	C.mark("line", C.here, { length = far + 24, width = 24, dir = C.dir }, after, 0.42)
	C.dash(after, far, wall)
	if C.second then
		C.mark("circle", C.here + C.dir * far, { radius = 27 }, after + 1.15, 0.34)
		return after + 1.3
	end
	return after + 0.6
end
function MOVES.stamp(C: any): number
	-- out from under it, then back in
	C.mark("circle", C.here, { radius = 24 }, if C.second then 0.95 else 1.15, 0.34, "in")
	C.mark("ring", C.here, { radius = 52, inner = 24 }, if C.second then 2 else 2.3, 0.34, "out")
	return if C.second then 2.1 else 2.4
end
Monarch.OWN = { rush = true, stamp = true }

-- ── THE LAST ONE OF EACH: the whole place, but for a few blue circles ──
local function everything(C: any): number
	local after = 4.6
	C.safe(math.clamp(2 + math.floor(#C.folk / 4), 2, 5), 13, after)
	C.mark("circle", C.here, { radius = 128, look = "all" }, after, 0.86, "all")
	C.tired = 5.5
	return after + 0.2
end
MOVES.lastbell, MOVES.shatter, MOVES.harvest, MOVES.flood = everything, everything, everything, everything
Monarch.MOVES = MOVES
-- (which ones are the great ones: they come at set moments of the second form, never by chance)
Monarch.GREAT = { lastbell = true, shatter = true, harvest = true, flood = true }

function Monarch.install(I: any): any
	local L, E, Kit, Config, rng = I.L, I.E, I.Kit, I.cfg, I.rng
	local S, Npcs, Map = L.S, L.Npcs, L.Map
	local Monsters = Npcs.Monsters
	local WorldBoss = require(script.Parent.Parent:WaitForChild("WorldBoss")) :: any
	local inside, extents = WorldBoss.inside, WorldBoss.extents
	local BossLooks: any = nil
	pcall(function()
		BossLooks = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):FindFirstChild("BossLooks") :: any)
	end)
	local RANK_DMG = L.RANK_DMG or { 14, 26, 50, 95, 170, 380 }
	local M: any = {}
	local serial = 0
	local CFG = Config.monarch
	local Scaling = require(I.shared.Parent:WaitForChild("Scaling")) :: any

	local function set(ev: any, name: string, value: any)
		pcall(function()
			ev.model:SetAttribute(name, value)
		end)
	end
	local function feet(ev: any): Vector3
		local r = ev.root
		local at = if r and not E.gone(r) then r.Position else ev.home
		return Vector3.new(at.X, ev.floorY, at.Z)
	end
	local function standAt(ev: any, at: Vector3, up: number)
		pcall(function()
			ev.model:PivotTo(CFrame.new(at.X, ev.floorY + ev.rootUp + up, at.Z) * CFrame.Angles(0, ev.yaw, 0))
		end)
	end
	local function face(ev: any, there: Vector3)
		local r = ev.root
		if not r or E.gone(r) then
			return
		end
		local d = Vector3.new(there.X - r.Position.X, 0, there.Z - r.Position.Z)
		if d.Magnitude > 1 then
			ev.yaw = yawOf(d.Unit)
			pcall(function()
				r.CFrame = CFrame.new(r.Position) * CFrame.Angles(0, ev.yaw, 0)
			end)
		end
	end

	-- ── ITS BODY ──
	local function build(ev: any)
		if ev.model and not E.gone(ev.model) then
			return
		end
		local lord = ev.lord
		local kind = "demon_noble"
		local info = BossLooks and BossLooks.info(lord.look)
		if info and Monsters.DEFS[info.kind] then
			kind = info.kind
		end
		local model, hum = Monsters.build(kind)
		model.Name = lord.name
		local hip = hum.HipHeight
		local scaled = pcall(function()
			model:ScaleTo(CFG.scale)
		end)
		-- (its legs carry the new height: if scaling left the hip where it was, it is set here)
		if scaled and math.abs(hum.HipHeight - hip) < 1e-3 then
			hum.HipHeight = hip * CFG.scale
		end
		if BossLooks then
			pcall(BossLooks.apply, model, lord.look, { rank = ev.rank })
		end
		local lo, hi = extents(model)
		local root = model.PrimaryPart :: BasePart
		ev.height, ev.rootUp = hi - lo, root.Position.Y - lo
		ev.model, ev.hum, ev.root = model, hum, root
		root.Anchored = true
		for name, v in { Boss = true, BossName = lord.name, Title = lord.title, Monarch = lord.id, LiveEvent = ev.id, Rank = ev.rank, Phase = 1 } do
			model:SetAttribute(name, v)
		end
		hum.DisplayName = lord.name
		hum.WalkSpeed = 0
		pcall(function()
			-- (its name and Health are the bar across the screen, not a tag over its head)
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			hum.BreakJointsOnDeath = false
		end)
		-- (toward the crowd)
		local c, n = Vector3.zero, 0
		for _, p in E.near(ev.home, Config.reach) do
			local r = E.rootOf(p)
			if r then
				c += r.Position
				n += 1
			end
		end
		ev.yaw = if n > 0 then yawOf(flatUnit(c / n - ev.home)) else rng:NextNumber(0, math.pi * 2)
		-- WHAT BLOWS FIND: a stand-in at the street under it, with its Humanoid
		local core = Instance.new("Model")
		core.Name = "MonarchCore"
		local part = Instance.new("Part")
		part.Name = "Core"
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.Transparency = 1
		part.Size = Vector3.new(4, 6, 4)
		part.CFrame = CFrame.new(ev.home.X, ev.floorY + 3, ev.home.Z)
		part.Parent = core
		core.PrimaryPart = part
		core:SetAttribute("LiveEvent", ev.id)
		core:SetAttribute("MonarchCore", true)
		ev.core, ev.coreModel = part, core
		local def = Monsters.DEFS[kind]
		local size = math.clamp(ev.height / 5.5, 5, 10)
		ev.proxy = {
			model = core, hum = hum, rank = ev.rank, kind = kind, incident = ev.incident, eventId = ev.id,
			boss = true, worldBoss = true, monarch = lord.id, cool = 0, busyUntil = math.huge, home = ev.home,
			def = { name = lord.name, family = def.family, size = size, dmg = RANK_DMG[ev.rank], speed = CFG.walk, reach = 5 + size * 2, aggro = 200, sp = {}, beh = "brute", cd = 2, range = 0 },
		}
		-- one blow never carries it past the scene, and nothing lands while it rests
		ev.proxy.guard = function(_m: any, amount: number): (number, boolean?)
			if not ev.active then
				return 0, true
			end
			if ev.stage == 1 then
				local room = hum.Health - hum.MaxHealth * CFG.half
				return math.clamp(M.through(ev, amount), 0, math.max(1, room + 1)), nil
			end
			return M.through(ev, amount), nil
		end
		-- (whatever becomes of the event, these go)
		ev.bag:add(function()
			M.gone(ev)
		end)
	end
	-- (Config.monarch.burn: how much of a blow goes through)
	function M.through(ev: any, amount: number): number
		local B, now = CFG.burn, os.clock()
		local heat = math.max(0, (ev.heat or 0) - (now - (ev.heatAt or now)) * B.per)
		ev.heatAt = now
		-- (its own breath, not a Hunter's mark on it: many skills expose what they hit)
		if amount <= 0 or (ev.tiredUntil or 0) > now then
			ev.heat = heat
			return amount
		end
		local share = amount / math.max(1, ev.hum.MaxHealth)
		local free = math.max(0, B.room - heat)
		local took = if share <= free then share else free + (share - free) * B.over
		ev.heat = math.min(B.room, heat + took)
		return took * ev.hum.MaxHealth
	end
	-- (in the world: with its stand-in, so nothing finds one without the other)
	local function show(ev: any)
		ev.model.Parent = Npcs.folder
		ev.coreModel.Parent = Npcs.folder
		pcall(function()
			ev.root:SetNetworkOwner(nil)
		end)
	end
	local function fit(ev: any)
		if ev.fitted then
			return
		end
		ev.fitted = true
		local dz = E.danger and E.danger()
		-- (WorkKit counts each Hunter as at most one of the Monarch's own rank. Here each is worth what
		-- Config.level says: the difference is told to it as so many more, or fewer)
		local top = Scaling.typicalUnit(ev.rank)
		local crowd = Scaling.typicalUnit(ev.crowd or ev.rank) / top
		Kit.fit(L, ev.proxy, {
			extra = function(): number
				local n = 0
				for _, p in E.near(ev.home, Config.reach) do
					local r = math.clamp(math.max(1, E.rankOfPlayer(p)), 1, 6)
					n += I.worth(ev, r) * crowd - math.min(1, Scaling.typicalUnit(r) / top)
				end
				return n
			end,
			rank = ev.rank, near = E.near(ev.home, Config.reach), floor = CFG.least, part = CFG.part,
			times = (dz and tonumber(dz.bossHp)) or 1,
		})
		I.level(ev, ev.proxy)
	end

	function M.share(ev: any): number
		local h = ev.hum
		return if h then math.clamp(h.Health / math.max(1, h.MaxHealth), 0, 1) else 1
	end

	-- it stands there: whatever part of the event this is (a jump of the mod menu, a broken fall)
	function M.ready(ev: any)
		build(ev)
		if not ev.model.Parent then
			show(ev)
		end
		ev.landsAt = nil
		standAt(ev, ev.home, 0)
		fit(ev)
	end

	-- ── IT COMES DOWN ──
	M.DROP = 210 -- how high it starts
	M.FALLS = { 3.4, 4.7 } -- of the arrival: when it lets go of the sky, when it lands
	function M.arrive(ev: any, now: number)
		build(ev)
		standAt(ev, ev.home, M.DROP)
		show(ev)
		fit(ev)
		local scale = ev.phaseLong / Config.time.arrival
		ev.landsAt = now + M.FALLS[2] * scale
		ev.letsGo = now + M.FALLS[1] * scale
		local t0 = I.serverNow()
		-- (every screen draws the fall itself, smoothly, from these moments: client/Invasion)
		I.tell({ arrive = { body = ev.model, at = Kit.v3t(ev.home), up = M.DROP, hip = ev.rootUp, from = t0 + M.FALLS[1] * scale, lands = t0 + M.FALLS[2] * scale, tall = ev.height, yaw = ev.yaw } })
	end
	function M.falling(ev: any, now: number)
		if not ev.landsAt then
			return
		end
		if now < ev.landsAt then
			local f = math.clamp((now - ev.letsGo) / math.max(0.1, ev.landsAt - ev.letsGo), 0, 1)
			standAt(ev, ev.home, M.DROP * (1 - f * f))
			return
		end
		ev.landsAt = nil
		standAt(ev, ev.home, 0)
		-- the street breaks, what stands near it falls, whoever stands under it is thrown clear
		I.Ruin.crater(ev, ev.home, 17)
		I.Ruin.fell(ev, ev.home, Config.ruins.arrival)
		I.Smash.blow(ev, "circle", Vector3.new(ev.home.X, ev.floorY, ev.home.Z), { radius = 62 }, 0.9)
		for _, p in E.near(ev.home, 46) do
			I.tell({ thrown = { from = Kit.v3t(ev.home), power = 72 } }, { p })
		end
		for _, c in Npcs.civilians do
			local r = c.model.PrimaryPart
			if r and c.state ~= "down" and c.state ~= "shelter" and Kit.flat(r.Position, ev.home) < 40 then
				Npcs.knockDown(c)
			end
		end
	end

	-- ── IT FIGHTS ──
	function M.wake(ev: any, now: number)
		M.ready(ev)
		ev.root.Anchored = false
		pcall(function()
			ev.root:SetNetworkOwner(nil) -- (the server walks it, not whoever stands nearest)
		end)
		if not table.find(Npcs.monsters, ev.proxy) then
			table.insert(Npcs.monsters, ev.proxy)
		end
		ev.active = true
		ev.known = 0
		ev.greatAt = if ev.stage >= 2 then now + 11 else math.huge
		ev.nextMove = now + (if ev.stage >= 2 then 1.6 else 2.4)
		ev.nextWalk = now
		ev.rushAt, ev.rushDue = now + (if ev.stage >= 2 then 5 else 7), now + (if ev.stage >= 2 then 7 else 11)
		ev.stampAt = now + 5
		-- a few of the Association hold it and keep people standing, when only a handful are there
		if Npcs.hunters and not ev.squad and #E.near(ev.home, Config.reach) < 6 then
			local ok, list = pcall(Npcs.hunters.squad, math.clamp(ev.rank, 3, 6), 3, Map.standSpot(ev.home, 52, rng:NextNumber(0, 6), 4) + Vector3.new(0, 3, 0), { tag = "monarch" })
			if ok and type(list) == "table" then
				ev.squad = list
				ev.bag:add(function()
					for _, r in list do
						pcall(Npcs.removeResponder, r)
					end
				end)
			end
		end
	end

	-- nothing moves, nothing hurts (the scene; the end)
	function M.rest(ev: any)
		ev.active = false
		ev.attack = nil
		ev.quietFrom = os.clock()
		if ev.hum then
			ev.hum.WalkSpeed = 0
			pcall(function()
				ev.root.Anchored = true
			end)
			set(ev, "Charging", nil)
			if ev.stage == 1 then
				ev.hum.Health = math.max(ev.hum.Health, ev.hum.MaxHealth * CFG.half)
			end
		end
		-- (what it left on people goes too: the scene is nobody's fall)
		for _, id in ev.floorMarks or {} do
			for _, p in I.near(ev) do
				E.send(p, { fx = "telegraphEnd", id = id, hit = false })
			end
		end
		ev.floorMarks = {}
	end

	function M.second(ev: any)
		set(ev, "Phase", 2)
		if ev.hum then
			ev.hum.Health = math.min(ev.hum.Health, ev.hum.MaxHealth * CFG.half)
		end
		standAt(ev, ev.home, 0)
	end

	-- a mark on the floor, and what happens to whoever still stands in it when its time comes.
	-- group: blows of one group hit a Hunter once, however many of them they stand in
	local function mark(ev: any, A: any, shape: string, at: Vector3, o: any, after: number, share: number, group: string?)
		serial += 1
		local id = 8600000 + serial
		local ground = Vector3.new(at.X, ev.floorY, at.Z)
		local msg: any = { fx = "telegraph", id = id, shape = shape, at = Kit.v3t(ground), time = after, source = "boss", radius = o.radius, inner = o.inner, length = o.length, width = o.width, angle = o.angle }
		if o.dir then
			msg.dir = { o.dir.X, 0, o.dir.Z }
		end
		for _, p in I.near(ev) do
			E.send(p, msg)
		end
		ev.floorMarks = ev.floorMarks or {}
		ev.floorMarks[id] = id
		-- (the Association's own step out of it too)
		pcall(function()
			local Z = Npcs.MonsterAI.zones
			if Z and not A.safe then
				table.insert(Z, { shape = if shape == "ring" then "circle" else shape, at = ground, r = if shape == "line" then (o.width or 10) / 2 else (o.radius or 12), dir = o.dir, len = o.length or o.radius, angle = (o.angle or 90) / 2, untilT = os.clock() + after + 0.1 })
			end
		end)
		task.delay(after, function()
			if not ev.floorMarks or not ev.floorMarks[id] then
				return -- (called off: the scene has begun, or it is over)
			end
			ev.floorMarks[id] = nil
			local live = ev.state == "running" and ev.active and I.ev == ev
			local struck = false
			if live then
				local hits = A.hits[group or id] or {}
				A.hits[group or id] = hits
				for _, p in E.near(ev.home, Config.reach) do
					local r = E.rootOf(p)
					local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
					if r and h and h.Health > 0 and not hits[p] and r.Position.Y < ev.floorY + 36 and inside(shape, ground, o, r.Position) and not M.sheltered(ev, r.Position) then
						hits[p] = true
						local ease = if ev.proxy.open then ev.proxy.open.ease else 1
						local weak = if (ev.proxy.weakUntil or 0) > os.clock() then (ev.proxy.weakMult or 1) else 1
						local t0 = os.clock()
						-- (somebody far below its rank is let off lighter; its greatest attack may take more than any one blow may)
						local small = E.rankOfPlayer(p) <= ev.rank - 2
						ev.proxy.bite = if Monarch.GREAT[A.key] and not small then Scaling.oneBlow(ev.rank) + CFG.great else nil
						local took = L.strikePlayer(ev.proxy, p, h.MaxHealth * share * CFG.blows[math.max(1, ev.stage)] * ease * weak * (if small then CFG.gentle else 1))
						ev.proxy.bite = nil
						local w = L.walking and L.walking[p]
						if w and (w.turnedAt or 0) >= t0 then
							ev.tally:guarded(p) -- (they stood there with their guard up, and it broke on it)
						end
						if took > 0 then
							struck = true
							A.struck[p] = true
							local St = S.HunterLive and S.HunterLive.status
							if ev.stage >= 2 and St and St.apply then
								pcall(St.apply, p, ev.lord.status, took)
							end
							local from = if shape == "line" then r.Position - (o.dir or Vector3.zAxis) * 6 else ground
							I.tell({ thrown = { from = Kit.v3t(from), power = 28 + 60 * share } }, { p })
						end
					end
				end
				for _, c in Npcs.civilians do
					local cr = c.model.PrimaryPart
					if cr and c.state ~= "down" and c.state ~= "shelter" and inside(shape, ground, o, cr.Position) then
						Npcs.knockDown(c)
					end
				end
				for _, r in Npcs.responders do
					local rr = r.model.PrimaryPart
					if rr and r.kind == "hunter" and r.hum.Health > 0 and inside(shape, ground, o, rr.Position) and not M.sheltered(ev, rr.Position) then
						if Npcs.loses then Npcs.loses(r, r.hum.MaxHealth * share * 0.5, ground) else r.hum:TakeDamage(r.hum.MaxHealth * share * 0.5) end
					end
				end
				set(ev, "Attacking", (ev.model:GetAttribute("Attacking") or 0) + 1)
				local okS, err = pcall(I.Smash.blow, ev, shape, ground, o, share)
				if not okS then
					warn("[Invasion] the street: " .. tostring(err))
				end
			end
			local land = if live then { shape = shape, at = msg.at, dir = msg.dir, radius = o.radius, inner = o.inner, length = o.length, width = o.width, angle = o.angle, look = o.look, move = A.key, stage = ev.stage } else nil
			for _, p in I.near(ev) do
				E.send(p, { fx = "telegraphEnd", id = id, hit = struck })
				if land then
					E.send(p, { monarch = { land = land } })
				end
			end
		end)
	end
	-- (the blue circles of its greatest attack)
	function M.sheltered(ev: any, at: Vector3): boolean
		for _, s in ev.shelters or {} do
			if Kit.flat(s, at) <= ev.shelterR + 1.5 then
				return true
			end
		end
		return false
	end

	-- one attack, start to end
	function M.attack(ev: any, key: string, now: number, aim: any?): boolean
		local f = MOVES[key]
		local here = feet(ev)
		local folk = {}
		for _, p in E.near(here, 190) do
			local r = E.rootOf(p)
			local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if r and h and h.Health > 0 then
				table.insert(folk, p)
			end
		end
		if not f or #folk == 0 then
			return false
		end
		local first = aim and table.find(folk, aim) or rng:NextInteger(1, #folk)
		local A: any = { key = key, hits = {}, struck = {}, t0 = now }
		local C: any = { rng = rng, here = here, folk = folk, second = ev.stage >= 2, count = ev.known }
		-- where one of them stands (each in turn), or somewhere near them
		function C.spot(i: number, loose: number): Vector3
			local r = E.rootOf(folk[(first + i - 2) % #folk + 1])
			local at = if r then r.Position else here
			return Vector3.new(at.X + rng:NextNumber(-loose, loose), ev.floorY, at.Z + rng:NextNumber(-loose, loose))
		end
		C.there = C.spot(1, 0)
		C.dir = flatUnit(C.there - here)
		C.gap, C.long = Kit.flat(C.there, here), CFG.rush.long
		function C.run(far: number): (number, any)
			return I.Smash.run(ev, here, C.dir, far)
		end
		-- (in its second form everything comes a little sooner)
		local quick = if C.second then 0.92 else 1
		local strikes = {}
		local at0 = 0
		-- (what falls out of the sky, or stands up out of the street, has to be on its way before it lands:
		-- a mark with a `look` is told to the screens as it is made)
		local coming: any = {}
		local lastStrike = 0
		function C.mark(shape: string, at: Vector3, o: any, after: number, share: number, group: string?)
			local when = math.floor((at0 + after * quick) * 100) / 100
			table.insert(strikes, when)
			mark(ev, A, shape, at, o, after * quick, share, group)
			-- (a blow of an attack that is already going on: its body has to know it too)
			if not coming and when > lastStrike + 0.01 then
				lastStrike = when
				I.tell({ strike = when, move = key }, I.near(ev))
			end
			if o.look then
				local row = { look = o.look, shape = shape, at = { at.X, ev.floorY, at.Z }, dir = if o.dir then { o.dir.X, 0, o.dir.Z } else nil, radius = o.radius, length = o.length, width = o.width, lands = I.serverNow() + after * quick, move = key }
				if coming then
					table.insert(coming, row)
				else
					I.tell({ soon = { row } }, I.near(ev))
				end
			end
		end
		function C.later(t: number, fn: () -> ())
			if t <= 0 then
				fn()
				return
			end
			-- (what the body does needs every blow's time now, also of the marks that come later)
			task.delay(t * quick, function()
				if ev.active and ev.attack == A and I.ev == ev then
					at0 = t * quick
					fn()
				end
			end)
		end
		-- (it goes there itself, as fast as its blow lands; the road opens behind it, and a wall in its way pays for it)
		function C.dash(after: number, far: number, wall: any)
			local dir = C.dir
			task.delay(after * quick - 0.12, function()
				if not (ev.active and ev.attack == A and I.ev == ev) then
					return
				end
				local t0, long = os.clock(), math.clamp(far / 150, 0.2, 0.6)
				local y = ev.floorY + ev.rootUp
				local done = false
				while not done and ev.active and I.ev == ev and ev.root and not E.gone(ev.root) do
					local k = math.clamp((os.clock() - t0) / long, 0, 1)
					local at = here + dir * far * (1 - (1 - k) ^ 2)
					ev.root.CFrame = CFrame.new(at.X, y, at.Z) * CFrame.Angles(0, yawOf(dir), 0)
					pcall(function()
						ev.root.AssemblyLinearVelocity = Vector3.zero
					end)
					done = k >= 1
					task.wait()
				end
				if ev.active and I.ev == ev then
					pcall(function()
						ev.hum:MoveTo(ev.root.Position)
					end)
					I.Smash.trample(ev, here + dir * far)
					I.Smash.rift(ev, here + dir * 9, here + dir * (far + 20), 9)
					if wall then
						I.Smash.wall(ev, wall, here + dir * far)
					end
				end
			end)
		end
		function C.safe(n: number, radius: number, after: number)
			ev.shelters, ev.shelterR = {}, radius
			A.safe = true
			local a0 = rng:NextNumber(0, math.pi * 2)
			local out = {}
			for i = 1, n do
				local spot = Map.standSpot(here, rng:NextNumber(38, 60), a0 + i / n * math.pi * 2, radius * 0.5)
				table.insert(ev.shelters, spot)
				table.insert(out, Kit.v3t(Vector3.new(spot.X, ev.floorY, spot.Z)))
			end
			I.tell({ safe = { at = out, radius = radius, seconds = after * quick } }, I.near(ev))
			task.delay(after * quick + 0.35, function()
				ev.shelters = nil
			end)
		end
		ev.attack = A
		face(ev, C.there)
		ev.hum.WalkSpeed = 0
		pcall(function()
			ev.hum:MoveTo(ev.root.Position)
		end)
		local long = f(C) * quick
		if #coming > 0 then
			I.tell({ soon = coming }, I.near(ev))
		end
		coming = nil
		table.sort(strikes)
		A.ends = now + long
		ev.known += 1
		set(ev, "MoveLen", strikes[1] or 1)
		set(ev, "Charging", key)
		task.delay(long, function()
			if ev.attack == A then
				ev.attack = nil
				set(ev, "Charging", nil)
				if Monarch.GREAT[key] and ev.active then
					-- (its greatest attack goes through a building as well)
					pcall(I.Ruin.fell, ev, ev.home, Config.ruins.great)
				end
				if C.tired and ev.active then
					-- it has put everything into that one: this is your turn
					ev.proxy.exposeMult, ev.proxy.exposedUntil = 1.34, os.clock() + C.tired
					ev.tiredUntil = ev.proxy.exposedUntil
					ev.nextMove = os.clock() + C.tired
					I.tell({ tired = C.tired }, I.near(ev))
				end
			end
		end)
		local say = ev.lord.moves[key]
		I.tell({ attack = { key = key, name = say and say.name, tip = say and say.tip, t0 = I.serverNow(), long = long, strikes = strikes, great = Monarch.GREAT[key], dir = Kit.v3t(C.dir * 10), there = Kit.v3t(C.there) } }, I.near(ev))
		ev.nextMove = now + long + (if C.second and not C.tired and rng:NextNumber() < CFG.chain then 0.15 else CFG.pace[if C.second then 2 else 1])
		return true
	end

	-- which one comes next: every one it knows once, in order, then any but the one it has just done
	local function choose(ev: any, now: number): (string, any)
		local list = if ev.stage >= 2 then ev.lord.last else ev.lord.first
		local great = nil
		local plain = {}
		for _, k in list do
			if Monarch.GREAT[k] then
				great = k
			else
				table.insert(plain, k)
			end
		end
		if great and now >= ev.greatAt then
			ev.greatAt = now + 34
			return great
		end
		-- somebody runs from it, or stands off and shoots: it comes. Somebody stays under its feet: the stamp
		local R, form = CFG.rush, if ev.stage >= 2 then 2 else 1
		local here = feet(ev)
		local who, far, near = nil, 0, math.huge
		for _, p in E.near(here, 170) do
			local r = E.rootOf(p)
			local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if r and h and h.Health > 0 then
				local d = Kit.flat(r.Position, here)
				near = math.min(near, d)
				if d > far then
					who, far = p, d
				end
			end
		end
		if who and now >= ev.rushAt and (far > R.far or now >= ev.rushDue) then
			ev.rushAt, ev.rushDue = now + R.every[form], now + R.due[form]
			return "rush", who
		end
		if near < R.close and now >= ev.stampAt then
			ev.stampAt = now + R.stamp[form]
			return "stamp", nil
		end
		local i = ev.turn or 0
		ev.turn = i + 1
		if i < #plain then
			return plain[i + 1]
		end
		local k = plain[rng:NextInteger(1, #plain)]
		if k == ev.lastMove then
			k = plain[table.find(plain, k) :: number % #plain + 1]
		end
		return k
	end

	function M.step(ev: any, now: number)
		if not ev.active or not ev.hum or E.gone(ev.model) then
			return
		end
		local here = feet(ev)
		pcall(function()
			ev.core.CFrame = CFrame.new(here.X, ev.floorY + 3, here.Z)
		end)
		-- (never off its feet, never off the square: something pushed it, or it was walked into a hole)
		if ev.root.Position.Y < ev.floorY + ev.rootUp - 12 or Kit.flat(here, ev.home) > CFG.leash + 40 then
			standAt(ev, ev.home, 0)
		end
		if ev.attack then
			return
		end
		if now >= ev.nextWalk then
			ev.nextWalk = now + 0.75
			pcall(I.Smash.trample, ev, here)
			local best, far = nil, math.huge
			for _, p in E.near(here, 240) do
				local r = E.rootOf(p)
				local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if r and h and h.Health > 0 then
					local d = Kit.flat(r.Position, here)
					if d < far then
						best, far = r.Position, d
					end
				end
			end
			if best then
				if far > CFG.near then
					local off = Vector3.new(best.X - ev.home.X, 0, best.Z - ev.home.Z)
					local goal = if off.Magnitude > CFG.leash then ev.home + off.Unit * CFG.leash else best
					-- (never down into the river: it waits on the bank)
					if not I.Smash.dry(goal, 12) then
						local R = Map.RIVER
						goal = Vector3.new(goal.X, goal.Y, if ev.home.Z < (R.wall0 + R.wall1) / 2 then R.wall0 - 12 else R.wall1 + 12)
					end
					ev.hum.WalkSpeed = CFG.walk * (if ev.stage >= 2 then 1.35 else 1)
					pcall(function()
						ev.hum:MoveTo(Vector3.new(goal.X, ev.floorY, goal.Z))
					end)
				else
					ev.hum.WalkSpeed = 0
					face(ev, best)
				end
			end
		end
		if now >= ev.nextMove then
			local key, aim = choose(ev, now)
			if M.attack(ev, key, now, aim) then
				ev.lastMove = key
			else
				ev.nextMove = now + 1
			end
		end
	end

	-- somebody struck it: that Hunter's own screen is told how much of it that was, so the blow feels as heavy
	-- as it is (client/Invasion/Impact). Many small ones in one moment are told as one
	function M.felt(ev: any, amount: number, player: any)
		if not player or amount <= 0 or not ev.hum then
			return
		end
		ev.blows = ev.blows or {}
		local sum = ev.blows[player]
		if sum then
			sum.n += amount
			return
		end
		ev.blows[player] = { n = amount }
		task.delay(0.05, function()
			local b = ev.blows and ev.blows[player]
			if b then
				ev.blows[player] = nil
				if player.Parent and ev.hum then
					I.tell({ blow = { n = math.floor(b.n), share = b.n / math.max(1, ev.hum.MaxHealth) } }, { player })
				end
			end
		end)
	end

	-- ── THE END ──
	function M.over(ev: any, won: boolean, _now: number)
		if not ev.model or E.gone(ev.model) then
			return
		end
		M.rest(ev)
		local at = feet(ev)
		if won then
			set(ev, "Dying", true)
			-- what it carried scatters over the street
			for k = 1, math.clamp(6 + 2 * #E.near(ev.home, Config.reach), 8, 20) do
				local a = k * 2.399
				local c = L.dropCrystal and L.dropCrystal(Vector3.new(at.X + math.cos(a) * (7 + k * 1.6), 0, at.Z + math.sin(a) * (7 + k * 1.6)), ev.rank, ev.floorY)
				if c then
					c:SetAttribute("Event", ev.id)
				end
			end
		else
			set(ev, "Leaving", true)
		end
		I.tell({ fall = { won = won, body = ev.model, at = Kit.v3t(at), t0 = I.serverNow(), tall = ev.height } })
		-- (its body goes a little before the end; the screens have drawn its fall by then)
		task.delay(math.max(1, ev.phaseLong - 6), function()
			M.gone(ev)
		end)
	end
	function M.gone(ev: any)
		ev.active = false
		ev.floorMarks, ev.shelters, ev.attack = nil, nil, nil
		if ev.proxy then
			Npcs.removeMonster(ev.proxy)
			ev.proxy = nil
		end
		local model = ev.model
		ev.model, ev.root = nil, nil
		if model then
			pcall(function()
				model:Destroy()
			end)
		end
	end
	return M
end

return Monarch
