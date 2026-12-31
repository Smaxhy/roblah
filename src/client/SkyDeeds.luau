--[[
	WHAT YOU DO WITH YOUR HANDS IN THE SHATTERED SKY, AS YOU SEE IT (BitLeveling, client; beside SkyWorld). The server
	keeps what is true (HunterLive/SkyDeeds) and sends { deed = ... }; everything here is only your own picture of it:

		mirrors   three salt mirrors on Reef Door, each with the ray it throws; the last one's goes all the way to the camp
		trail     a ring of bubbles in the next pool, and bubbles on their way to it
		cart      Miri's wind cart on its way through the trees; a dark bird that comes down on it; the bell that is lit
		gust pick the upper road's, and the firs round Snowquill: client/SkyTasks
		guard     what the fight with a guardian writes on the ground (HunterLive/SkyGuard): a notch, a fall

		Deeds.tell(d)        Deeds.step(now, dt, me?)        Deeds.stop()
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Hunter = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
local Deeds: any = {}
local V, A = Vector3.new, CFrame.Angles
local sin, cos, pi, min, max = math.sin, math.cos, math.pi, math.min, math.max
local rgb = Color3.fromRGB
local LIGHT, WARM, SEA, GOLD = rgb(150, 226, 255), rgb(255, 236, 190), rgb(120, 230, 240), rgb(255, 206, 104) -- art: light on salt, right light, the reef's water, a lit bell

local state: any = nil -- { kind, parts = { part }, ... }

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function v3(t: any): Vector3?
	return if type(t) == "table" and type(t[1]) == "number" and type(t[2]) == "number" and type(t[3]) == "number" then V(t[1], t[2], t[3]) else nil
end
local function sound(name: string, at: Vector3?, o: any?)
	pcall(function()
		client("WorldSfx").play(name, at, o or {})
	end)
end
local function ring(at: Vector3, c: Color3, r: number)
	pcall(function()
		client("CombatFx").groundRing(at, c, r)
	end)
end

-- a shape as a part of ours, gone with the rest of it. lit: it shines
local function make(st: any, shape: any, lit: boolean?): any
	local World = client("SkyWorld")
	local p = World and (if lit then World.sign(shape) else World.solid(shape))
	if not p then
		return nil
	end
	if state ~= st then
		p:Destroy()
		return nil
	end
	p.CanCollide, p.CanQuery, p.CanTouch, p.Anchored = false, false, false, true
	p.Name = "SkyDeed"
	p:SetAttribute("Mid", p:GetAttribute("Mid") or Vector3.zero)
	table.insert(st.parts, p)
	p.Parent = Workspace
	return p
end
-- a shape's own zero at cf, so many times its size
local function set(p: any, cf: CFrame, s: number?)
	if p then
		local k = s or 1
		p.Size = (p:GetAttribute("Full") or p.Size) * k
		p.CFrame = cf * CFrame.new(p:GetAttribute("Mid") * k)
	end
end
-- light from one place to another
local function ray(p: any, from: Vector3, to: Vector3, wide: number)
	if p then
		local d = to - from
		local long = max(0.1, d.Magnitude)
		local full = p:GetAttribute("Full")
		p.Size = V(full.X * wide, full.Y * wide, long)
		p.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -long / 2)
	end
end

function Deeds.stop()
	local st = state
	state = nil
	for _, p in st and st.parts or {} do
		p:Destroy()
	end
end
local function start(kind: string): any
	if state and state.kind == kind then
		return state
	end
	Deeds.stop()
	local st: any = { kind = kind, parts = {}, t = 0 }
	state = st
	return st
end

-- ── mirrors ───────────────────────────────────────────────────────────────────
local SHOW: { [string]: (any) -> () } = {}
local STEP: { [string]: (any, number, number) -> () } = {}
local function yawTo(from: Vector3, to: Vector3): number
	return math.atan2(-(to.X - from.X), -(to.Z - from.Z))
end
function SHOW.mirrors(d: any)
	local st = start("mirrors")
	local fresh = st.list == nil
	local pad = d.look == "pad" -- (air pads: the same work, with arrows on the ground and wind for light)
	st.high = if pad then 2.4 else 6
	st.list = st.list or {}
	for i, q in d.list or {} do
		local at, to = v3(q.at), v3(q.to)
		if at and to then
			local m = st.list[i] or { at = at, yaw = nil }
			st.list[i] = m
			m.to = to
			local want = yawTo(at, to) + (tonumber(q.turn) or 0) * pi / 4
			m.yaw = m.yaw or want
			-- (it turns on, the short way round)
			m.want = m.yaw + ((want - m.yaw + pi) % (2 * pi) - pi)
			if not fresh and math.abs(m.want - m.yaw) > 0.05 then
				sound("earth.scrape", at, { volume = 0.6, pitch = 1.3 })
			end
			if not q.lit then
				m.lit = nil
			elseif not m.lit then
				m.lit, m.litAt = true, st.t
				if not fresh then
					sound("holy.ding", at, { volume = 1 })
					ring(at, WARM, 16)
				end
			end
		end
	end
	if fresh then
		task.spawn(function()
			local Look = require(Hunter:WaitForChild("SkyLook")) :: any
			for _, m in st.list do
				m.foot = make(st, if pad then Look.padFoot() else Look.mirrorFoot())
				m.body = make(st, if pad then Look.pad() else Look.mirror())
				m.face = make(st, if pad then Look.padFace(LIGHT) else Look.mirrorFace(LIGHT), true)
				m.ray = make(st, Look.ray(LIGHT), true)
				if state ~= st then
					return
				end
				set(m.foot, CFrame.new(m.at))
				if m.ray then
					m.ray.Transparency = 0.55
				end
			end
			-- (where the first one has its light from: straight out of the sun)
			st.sun = if pad then nil else make(st, Look.ray(WARM), true)
			if st.sun then
				st.sun.Transparency = 0.6
				ray(st.sun, st.list[1].at + V(-90, 210, 60), st.list[1].at + V(0, 6, 0), 2.6)
			end
		end)
	end
end
function STEP.mirrors(st: any, now: number, dt: number)
	local on = true -- (a mirror throws light only when it gets some: the first from the sun, the next from the one before)
	for _, m in st.list do
		m.yaw += (m.want - m.yaw) * min(1, dt * 7)
		local cf = CFrame.new(m.at) * A(0, m.yaw, 0)
		set(m.body, cf)
		set(m.face, cf)
		if m.face then
			m.face.Color = if m.lit then WARM else LIGHT
		end
		if m.ray then
			local from = m.at + V(0, st.high, 0)
			local look = cf.LookVector
			if m.lit and on then
				-- (it runs all the way, in a moment)
				local k = min(1, (st.t - m.litAt) / 0.7)
				ray(m.ray, from, from:Lerp(m.to + V(0, st.high, 0), k), 1.5 + 0.15 * sin(now * 5))
				m.ray.Color, m.ray.Transparency = WARM, 0.35
			else
				ray(m.ray, from, from + V(look.X, 0, look.Z).Unit * 46, 1.2)
				m.ray.Color, m.ray.Transparency = LIGHT, if on or m.lit then 0.5 else 0.8
			end
		end
		on = on and m.lit == true
	end
end

-- ── a trail of bubbles ────────────────────────────────────────────────────────
function SHOW.trail(d: any)
	local at = v3(d.at)
	if not at then
		return
	end
	local st = start("trail")
	st.at, st.from, st.last, st.r = at, v3(d.from), d.last == true, tonumber(d.r) or 9
	st.holds = tonumber(d.hold)
	st.holdAt = if st.holds then st.t else nil
	st.since = st.t
	if not st.ready then
		st.ready = true
		task.spawn(function()
			local Look = require(Hunter:WaitForChild("SkyLook")) :: any
			st.ring = make(st, Look.ring(SEA, 9), true)
			st.fill = make(st, Look.ring(WARM, 9), true)
			st.rise, st.go = {}, {}
			for i = 1, 14 do
				local b = make(st, Look.bubble(SEA))
				if state ~= st then
					return
				end
				if b then
					b.CastShadow, b.Transparency = false, 0.35
					table.insert(if i <= 7 then st.rise else st.go, b)
				end
			end
		end)
	end
	sound("water.bubble", at, { volume = 0.8, pitch = 1.1 })
end
function STEP.trail(st: any, now: number, _dt: number)
	local at = st.at
	if not st.rise then
		return
	end
	set(st.ring, CFrame.new(at + V(0, 0.5, 0)) * A(0, now * 0.7, 0), st.r / 9)
	if st.fill then
		-- (the time you stand in it: a gold ring that grows from the middle to the edge)
		local k = if st.holdAt then math.clamp((st.t - st.holdAt) / st.holds, 0.02, 1) else 0.02
		st.fill.Transparency = if st.holdAt then 0 else 1
		set(st.fill, CFrame.new(at + V(0, 0.6, 0)) * A(0, -now * 1.4, 0), k * st.r / 9)
	end
	for i, b in st.rise do
		local k = (now * 0.42 + i * 0.143) % 1
		local a = i * 2.4 + now * 0.5
		local wide = st.r * (0.35 + 0.35 * ((i * 0.37) % 1))
		set(b, CFrame.new(at + V(cos(a) * wide, 0.4 + k * (if st.last then 13 else 9), sin(a) * wide)), (0.5 + 0.5 * ((i * 0.61) % 1)) * min(1, k * 6) * min(1, (1 - k) * 5))
	end
	for i, b in st.go do
		if st.from then
			-- (one behind the other, from the pool before to this one)
			local k = (now * 0.3 + i / #st.go) % 1
			local p = st.from:Lerp(at, k)
			set(b, CFrame.new(p + V(sin(i * 5 + now) * 1.6, 2.4 + sin(k * pi) * 2.6, cos(i * 3 + now) * 1.6)), 0.95 * min(1, k * 8) * min(1, (1 - k) * 8))
			b.Transparency = 0.35
		else
			b.Transparency = 1
		end
	end
end

-- ── the cart ──────────────────────────────────────────────────────────────────
function SHOW.cart(d: any)
	local from, to = v3(d.from), v3(d.to)
	if not from or not to then
		return
	end
	local st = start("cart")
	if st.dive and d.state ~= "dive" and d.state ~= "cover" then
		-- (it turned away: up and off)
		st.off, st.offAt = st.birdAt, st.t
	end
	st.from, st.to, st.k, st.state, st.rolls, st.speed = from, to, tonumber(d.k) or 0, d.state, d.rolls == true, tonumber(d.speed) or 11
	if d.state == "dive" or d.state == "cover" then
		if not st.dive then
			st.dive, st.left = st.t, tonumber(d.left) or 9
			sound("flier.flap", from, { volume = 1.2, pitch = 0.7 })
		end
	else
		st.dive = nil
	end
	st.bell = tonumber(d.bell)
	if st.bell then
		local list = {}
		pcall(function()
			local Rules, Land = require(Hunter:WaitForChild("SkyRules")) :: any, require(Hunter:WaitForChild("SkyLand")) :: any
			for _, q in Rules.QUESTS do
				for _, s in q.steps do
					if s.go == "cart" then
						local I = Land.BY[s.isle]
						for i, b in s.bells do
							list[i] = Land.world(I.x + b[1], I.y, I.z + b[2])
						end
					end
				end
			end
		end)
		st.bellAt = list[st.bell]
	else
		st.bellAt = nil
	end
	if d.state == "shut" and not st.shutAt then
		st.shutAt = st.t
		sound("move.whoosh", to, { volume = 1 })
	end
	if not st.ready then
		st.ready = true
		task.spawn(function()
			local Look = require(Hunter:WaitForChild("SkyLook")) :: any
			st.body = make(st, Look.cart())
			st.wheel1, st.wheel2 = make(st, Look.wheel()), make(st, Look.wheel())
			st.cover = make(st, Look.cover())
			st.bird = make(st, Look.bird())
			st.mark = make(st, Look.ring(GOLD, 12), true)
			st.beam = make(st, Look.beam(GOLD, 2.4, 90), true)
			st.shade = make(st, Look.ring(rgb(196, 74, 116), 9), true) -- art: the bird's own red
			if st.beam then
				st.beam.Transparency = 0.45
			end
		end)
	end
end
local GONE = CFrame.new(0, -2000, 0)
function STEP.cart(st: any, now: number, dt: number)
	local d = st.to - st.from
	local long = max(0.1, d.Magnitude)
	if st.rolls then
		st.k = min(long, st.k + st.speed * dt)
	end
	-- (the picture follows what is true, softly)
	st.show = if st.show and math.abs(st.show - st.k) < 20 then st.show + (st.k - st.show) * min(1, dt * 6) else st.k
	local at = st.from + d.Unit * min(st.show, long)
	st.yaw = st.yaw or yawTo(st.from, st.to)
	st.yaw += ((yawTo(st.from, st.to) - st.yaw + pi) % (2 * pi) - pi) * min(1, dt * 2.5)
	local shake = if st.state == "cover" then sin(now * 31) * 0.03 elseif st.rolls then sin(now * 9) * 0.012 else 0
	local cf = CFrame.new(at) * A(0, st.yaw, 0) * A(shake * 0.6, 0, shake)
	set(st.body, cf)
	st.spun = (st.spun or 0) - (if st.rolls then st.speed * dt / 1.95 else 0)
	set(st.wheel1, cf * CFrame.new(3.1, 1.95, 0.6) * A(st.spun, 0, 0))
	set(st.wheel2, cf * CFrame.new(-3.1, 1.95, 0.6) * A(st.spun, 0, 0))
	if st.cover then
		-- (folded back behind it, until somebody pulls it over)
		local k = if st.shutAt then min(1, (st.t - st.shutAt) / 0.5) else 0
		st.cover.Transparency = if st.shutAt then 0 else 1
		set(st.cover, cf * CFrame.new(0, 3.7, 4.1) * A(1.7 * (1 - k * k), 0, 0))
	end
	-- the bird: high up round it, lower and lower, and at the end right down
	if st.bird then
		if st.dive then
			local k = math.clamp((st.t - st.dive) / st.left, 0, 1)
			local r, h = 26 * (1 - k) ^ 0.6 + 2, 58 * (1 - k) ^ 0.8 + 5
			local a = k * 11
			local p = at + V(cos(a) * r, h, sin(a) * r)
			local ahead = at + V(cos(a + 0.2) * r, h - 2 - 8 * k, sin(a + 0.2) * r)
			st.birdAt = p
			set(st.bird, CFrame.lookAt(p, ahead) * A(0, 0, 0.5 + 0.12 * sin(now * 7)), 1.1)
		elseif st.off and st.t - st.offAt < 2.2 then
			local k = st.t - st.offAt
			local p = st.off + V(18 * k, 9 * k + 14 * k * k, 26 * k)
			set(st.bird, CFrame.lookAt(p, p + V(18, 22, 26)) * A(0, 0, 0.5 * sin(k * 11)), 1.1)
		else
			st.off = nil
			set(st.bird, GONE)
		end
	end
	if st.shade then
		-- (on the ground: how long you have. The ring closes round the cart)
		local k = if st.dive then math.clamp((st.t - st.dive) / st.left, 0, 1) else 0
		set(st.shade, if st.dive then CFrame.new(at + V(0, 0.5, 0)) * A(0, now, 0) else GONE, 2 - 1.3 * k)
	end
	local lit = st.bellAt
	if st.state == "cover" then
		lit = at
	end
	set(st.mark, if lit and st.dive then CFrame.new(lit + V(0, 0.55, 0)) * A(0, now * 1.2, 0) else GONE, 1 + 0.06 * sin(now * 6))
	set(st.beam, if lit and st.dive then CFrame.new(lit) else GONE)
end

-- ── the upper road's (client/SkyTasks) ──
local Tasks: any = nil
local tools = { SHOW = SHOW, STEP = STEP, start = start, make = make, set = set, ray = ray, ring = ring, sound = sound, v3 = v3, yawTo = yawTo, client = client, GONE = GONE, now = function(): any
	return state
end }
pcall(function()
	Tasks = client("SkyTasks")
	Tasks.install(tools)
end)
pcall(function()
	client("SkyEarly").install(tools, Tasks) -- (Kessa's round: the first ten islands)
end)
local Final: any = nil -- (the last fight: client/SkyLast)
pcall(function()
	Final = client("SkyLast")
end)

-- ── what the server says ──────────────────────────────────────────────────────
function Deeds.tell(d: any)
	local name = d.deed
	local at = v3(d.at)
	if name == "none" then
		Deeds.light = d.light == true
		if not (state and state.idle) then
			Deeds.stop()
		end
	elseif name == "ring" then
		-- (a bell somebody rang, whatever for)
		sound("bell.ring", nil, { volume = 0.9, pitch = 1.15 })
	elseif name == "pop" and at then
		sound("water.splash", at, { volume = 0.8, pitch = 1.3 })
		ring(at, SEA, 12)
	elseif name == "up" and at then
		sound("water.splash", at, { volume = 1.3, pitch = 0.8 })
		ring(at, SEA, 22)
	elseif name == "spill" and at then
		sound("frost.shatter", at, { volume = 1 })
		ring(at, GOLD, 18)
		if state and state.kind == "cart" then
			state.off, state.offAt, state.dive = state.birdAt, state.t, nil
			state.k, state.show = 0, nil
		end
	elseif Tasks and Tasks.TELL[name] then
		Tasks.TELL[name](d, at)
	elseif type(name) == "string" and SHOW[name] then
		if state and state.idle and state.kind ~= name then
			Deeds.stop()
		elseif state then
			state.idle = nil
		end
		SHOW[name](d)
	end
end
-- the fight with a guardian
function Deeds.guard(d: any)
	local at = v3(d.at)
	if Tasks then
		Tasks.guard(d)
	end
	if Final then
		Final.guard(d)
	end
	if d.come and at then
		local body = d.body
		if body and not d.long then
			-- (what looked like a heap of old stones gets up)
			task.spawn(function()
				local t0 = os.clock()
				while body.Parent do
					local k = math.clamp((os.clock() - t0 - 0.7) / 2.2, 0, 1)
					body:SetAttribute("SkyRise", k * k * (3 - 2 * k))
					if k >= 1 then
						break
					end
					game:GetService("RunService").Heartbeat:Wait()
				end
				body:SetAttribute("SkyRise", nil)
			end)
		end
		sound("earth.scrape", at, { volume = 1.4, pitch = 0.6 })
	elseif d.notch and at then
		sound("golem.smash", at, { volume = 1.5, pitch = 0.7 })
		sound("bell.ring", at, { volume = 1.1, pitch = 0.6 + 0.15 * (tonumber(d.notch) or 1) })
		ring(at, WARM, 34)
		pcall(function()
			client("CombatFx").flash(at + V(0, 8, 0), WARM, 12)
		end)
	elseif d.gone and at then
		sound("aquatic.whale", at, { volume = 1.1, pitch = 0.7 })
	end
end
-- the mirrors stand on Reef Door for everybody; whose light it already is sees it run
local look = 0
local function idle(now: number, me: Vector3?)
	if now < look or (state and not state.idle) then
		return
	end
	look = now + 0.7
	local Rules, Land = require(Hunter:WaitForChild("SkyRules")) :: any, require(Hunter:WaitForChild("SkyLand")) :: any
	local s = nil
	for _, q in Rules.QUESTS do
		s = if q.steps[1].go == "mirrors" then q.steps[1] else s
	end
	local I = s and Land.BY[s.isle]
	if not I then
		return
	end
	local far = if me then (me - Land.world(I.x, I.y, I.z)).Magnitude else math.huge
	if state and far > 900 then
		Deeds.stop()
	elseif not state and far < 750 then
		local home = Land.BY[s.last]
		local done = Deeds.light == true
		local list = {}
		for i, m in s.at do
			local nxt = s.at[i + 1]
			local to = if nxt then Land.world(I.x + nxt[1], I.y, I.z + nxt[2]) else Land.world(home.x, home.y, home.z)
			local at = Land.world(I.x + m[1], I.y, I.z + m[2])
			list[i] = { at = { at.X, at.Y, at.Z }, to = { to.X, to.Y, to.Z }, turn = if done then 0 else s.start[i], lit = done }
		end
		SHOW.mirrors({ list = list })
		state.idle = true
	end
end
function Deeds.step(now: number, dt: number, me: Vector3?)
	pcall(idle, now, me)
	local st = state
	if st then
		st.t += dt
		STEP[st.kind](st, now, dt)
	end
	if Tasks then
		Tasks.step(now, dt)
	end
	if Final then
		Final.step(now, dt)
	end
end
-- (for tests)
function Deeds.now(): any
	return state
end

return Deeds
