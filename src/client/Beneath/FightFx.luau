--!optimize 2
--[[
	THE FIGHT WITH THE SYSTEM, SEEN AND HEARD (docs/DUNGEON_BENEATH.md; server/HunterLive/Beneath/Fight and its parts).
	The server decides everything; this only draws what it says, and can be left out without changing anything.

	WHAT COMES IN
		marks on the floor     telegraph / telegraphEnd with own = "system" (client/HunterLive hands them on: Fx.mark,
		                       Fx.land). The mark itself is the game's own (client/CombatWorld, FloorMarks): a player
		                       knows it. What the attack looks like as it comes and as it lands: FightLooks[its id]
		cues                   { fx = "beneath", cue = "sys..." }: FightCues[cue]
		what stands there      tagged SysBody (moved smoothly here between two places of the server's), SysStone (it
		                       comes up out of the floor, shakes when it is struck), SysCopy
	WHAT IT IS MADE OF: broken stone that flies and lies still, spikes the floor throws up, cracks, thin lines
	(FightShapes). Everything is an entry in one list with seconds of its own (run), stepped once a frame by time.
	What stays on till somebody says so is in `kept`, and Fx.clear puts it out.

		Fx.start(cfg)   Fx.on(d)   Fx.mark(d)   Fx.land(d)   Fx.mine(id) -> bool
		Fx.step(dt)     its own loop calls it (and the checks)          Fx.clear()   Fx.stop()
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local Tags = game:GetService("CollectionService")
local Shared = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Beneath")
local Lay = require(Shared:WaitForChild("Lay")) :: any
local Attacks = require(Shared:WaitForChild("Attacks")) :: any
local Shapes = require(script.Parent:WaitForChild("FightShapes")) :: any

local Fx: any = { LOOK = {}, CUE = {}, clock = 0 }
local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local rad, sin, cos, pi, min, max, clamp, sqrt, abs = math.rad, math.sin, math.cos, math.pi, math.min, math.max, math.clamp, math.sqrt, math.abs
local UP = V(0, 1, 0)
local PALE, VIOLET, STONE, BONE = Shapes.PALE, Shapes.VIOLET, Shapes.STONE, Shapes.BONE

-- ═════ SMALL THINGS ═════
local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any).Parent:WaitForChild(name, 5))
	end)
	return if ok then m else nil
end
Fx.client = client
local C: any = nil -- client/CombatFx
local function cfx(): any
	if C == nil then
		C = client("CombatFx") or false
	end
	return C or nil
end
Fx.cfx = cfx
local lastSound: { [string]: number } = {}
function Fx.sound(name: string, at: any, vol: number?, pitch: number?)
	-- (six blades in one row are one sound)
	if Fx.clock - (lastSound[name] or -9) < 0.07 then
		return
	end
	lastSound[name] = Fx.clock
	if Fx.heard then
		Fx.heard(name) -- (checks)
	end
	local S = client("WorldSfx")
	if S then
		pcall(S.play, name, at, { volume = vol or 1, pitch = pitch or 1, cast = true })
	end
end
local sound = Fx.sound
function Fx.shake(at: Vector3, k: number, r: number)
	local F = cfx()
	if F then
		pcall(F.shakeAt, at, k, r)
	end
end
function Fx.dust(at: Vector3, size: number, n: number)
	local F = cfx()
	if F then
		pcall(F.dust, at, size, max(1, math.ceil(n * Shapes.level().bits)), Color3.fromRGB(120, 116, 138))
	end
end
-- a light that goes out by itself. Never more of them than this computer gets
local glows: { number } = {}
function Fx.glow(at: Vector3, color: Color3, bright: number, range: number, secs: number)
	for i = #glows, 1, -1 do
		if glows[i] < Fx.clock then
			table.remove(glows, i)
		end
	end
	local F = cfx()
	if F and #glows < Shapes.level().lights / 2 then
		table.insert(glows, Fx.clock + secs)
		pcall(F.light, at, color, bright, range, range * 0.4, secs)
	end
end
function Fx.v3(a: any): Vector3
	return if typeof(a) == "Vector3" then a else V(a[1], a[2], a[3])
end
local v3 = Fx.v3
local R = Random.new(7)
function Fx.rnd(a: number?, b: number?): number
	return if a then R:NextNumber(a, b) else R:NextNumber()
end
local rnd = Fx.rnd
function Fx.out(a: number): Vector3
	return V(cos(a), 0, sin(a))
end
local out = Fx.out
function Fx.flat(d: Vector3): Vector3
	local f = V(d.X, 0, d.Z)
	return if f.Magnitude > 0.01 then f.Unit else V(0, 0, 1)
end
local flat = Fx.flat
function Fx.side(d: Vector3): Vector3
	return V(-d.Z, 0, d.X)
end
local side = Fx.side
function Fx.soft(k: number): number
	return k * k * (3 - 2 * k)
end
local function bits(n: number): number
	return max(1, math.ceil(n * Shapes.level().bits - 0.001))
end
Fx.bits = bits

-- ═════ ONE LIST OF WHAT MOVES ═════
local jobs: { any } = {}
Fx.jobs = jobs
-- f(k 0..1, dt, seconds so far); done() however it ends
local function run(secs: number, f: (number, number, number) -> any, done: (() -> ())?): any
	local j = { t = 0, d = max(0.01, secs), f = f, done = done }
	table.insert(jobs, j)
	return j
end
Fx.run = run
function Fx.later(secs: number, f: () -> ())
	local ended = false
	run(secs, function(k)
		if k >= 1 and not ended then
			ended = true
			if not Fx.stopping then
				f()
			end
		end
	end)
end
local function finish(j: any)
	if j.over then
		return
	end
	j.over = true
	if j.done then
		local ok, err = pcall(j.done)
		if not ok then
			warn("[FightFx] " .. tostring(err))
		end
	end
end
Fx.finish = finish
local kept: { [any]: () -> () } = {} -- (what stays on till somebody says so: its way out)
Fx.kept = kept
local function drop(key: any)
	local off = kept[key]
	if off then
		kept[key] = nil
		off()
	end
end
Fx.drop = drop
function Fx.keep(key: any, off: () -> ())
	drop(key)
	kept[key] = off
end

-- ═════ THE PLATE ═════ where it is, how high its floor, and what each slab is doing
function Fx.centre(): Vector3
	if Fx.at then
		return Fx.at
	end
	for _, m in Tags:GetTagged("BeneathSlab") do
		if m:GetAttribute("I") == 1 and m.PrimaryPart and m:IsDescendantOf(Workspace) then
			local p = m.PrimaryPart
			local o = p.CFrame.Position
			Fx.at = V(o.X, o.Y + p.Size.Y / 2 - (m:GetAttribute("Y") or 0), o.Z)
			return Fx.at
		end
	end
	return Vector3.zero
end
local centre = Fx.centre
function Fx.slabAt(i: number): (Vector3, any)
	local t = Lay.TILES[i]
	local c = centre()
	return V(c.X + t.x, c.Y, c.Z + t.z), t
end
local slabs: { [number]: any } = {}
function Fx.slabState(i: number): (string, number)
	local m = slabs[i]
	if not m or not m.Parent then
		for _, s in Tags:GetTagged("BeneathSlab") do
			if s:IsDescendantOf(Workspace) then
				slabs[s:GetAttribute("I") or 0] = s
			end
		end
		m = slabs[i]
	end
	return m and m:GetAttribute("S") or "on", m and m:GetAttribute("Y") or 0
end
-- is there any floor there to throw stones from, and how high?
function Fx.there(p: Vector3): (boolean, number)
	local c = centre()
	local i = Lay.tileAt(p.X - c.X, p.Z - c.Z)
	if not i then
		return false, 0
	end
	local s, y = Fx.slabState(i)
	return s == "on" or s == "warn" or s == "mend" or s == "lift", c.Y + y
end
local there = Fx.there

-- ═════ STONE ═════
-- broken stone out of a place. o: size, kind, color, speed, up, dir (that way, half round it), from (how wide it starts),
-- secs, g, light
function Fx.burst(at: Vector3, n: number, o_: any?)
	local o = o_ or {}
	local list = {}
	local g = o.g or 74
	local look = { color = o.color or STONE, light = o.light }
	for _ = 1, bits(n) do
		local p = Shapes.any(o.kind or "shard")
		if not p then
			break
		end
		local a = rnd(0, 2 * pi)
		local d = out(a)
		if o.dir then
			d = (o.dir + d * 0.55).Unit
		end
		local s = (o.size or 1) * rnd(0.5, 1.15)
		local e = {
			p = p, s = s, at = at + d * rnd(0, o.from or 1) + UP * 0.3, v = d * (o.speed or 20) * rnd(0.45, 1.1) + UP * (o.up or 24) * rnd(0.6, 1.15),
			r = ANG(rnd(0, 6), rnd(0, 6), rnd(0, 6)), w = V(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)) * 9,
		}
		table.insert(list, e)
		Shapes.put(p, CF(e.at) * e.r, s, look)
	end
	if #list == 0 then
		return
	end
	run(o.secs or 1.5, function(k, dt)
		for _, e in list do
			if not e.lies then
				e.v -= UP * g * dt
				e.at += e.v * dt
				if e.v.Y < 0 then
					local yes, y = there(e.at)
					if yes and e.at.Y < y + 0.2 and e.at.Y > y - 6 then
						e.at = V(e.at.X, y + 0.2, e.at.Z)
						if e.v.Y > -16 or e.hit then
							e.lies = true
						else
							e.hit = true
							e.v = V(e.v.X * 0.4, -e.v.Y * 0.24, e.v.Z * 0.4)
							e.w *= 0.5
						end
					end
				end
				e.r = ANG(e.w.X * dt, e.w.Y * dt, e.w.Z * dt) * e.r
			end
			if k > 0.72 or not e.lies then
				Shapes.put(e.p, CF(e.at) * e.r, if k > 0.72 then e.s * max(0.02, 1 - (k - 0.72) / 0.28) else e.s, look)
			end
		end
	end, function()
		for _, e in list do
			Shapes.give(e.p)
		end
	end)
end
-- the floor throws up spikes. spots: { { at, wait, size?, lean? (a way) } }. They stand a moment and go down again
function Fx.erupt(spots: { any }, o_: any?)
	local o = o_ or {}
	local list = {}
	local most = bits(#spots)
	local every = max(1, #spots / most)
	local long = 0
	local look = { color = o.color or STONE, light = o.light }
	for k = 1, most do
		local e = spots[math.floor((k - 1) * every) + 1]
		local yes, y
		if e then
			yes, y = there(e.at)
		end
		if yes then
			local p = Shapes.take(o.kind or "spike")
			if not p then
				break
			end
			local at = V(e.at.X, y, e.at.Z)
			local lean = e.lean or out(rnd(0, 6)) * 0.3
			local up = (UP + lean * rnd(0.2, 0.6)).Unit
			local cf = CFrame.lookAt(at, at + up) * ANG(-pi / 2, 0, 0) * ANG(0, rnd(0, 6), 0)
			table.insert(list, { p = p, cf = cf, wait = e.wait or 0, s = (e.size or 1) * (o.size or 1) * rnd(0.75, 1.15) })
			long = max(long, e.wait or 0)
			Shapes.put(p, cf * CF(0, -60, 0), 0.02, look)
		end
	end
	if #list == 0 then
		return
	end
	local rise, stand, sink = o.rise or 0.09, o.stand or 0.5, 0.4
	run(long + rise + stand + sink, function(_, _, t)
		for _, e in list do
			local a = t - e.wait
			if a > 0 and not (e.up and a < rise + stand) then
				local k = if a < rise then sqrt(a / rise) elseif a < rise + stand then 1 else max(0, 1 - (a - rise - stand) / sink)
				e.up = k >= 1
				Shapes.put(e.p, e.cf * CF(0, -12 * e.s * (1 - k), 0), if k <= 0 then 0.02 else e.s, look)
			end
		end
	end, function()
		for _, e in list do
			Shapes.give(e.p)
		end
	end)
end
-- spots down a line, outward from its start in so many seconds
function Fx.along(q: any, n: number, secs: number, size: number?): { any }
	local list = {}
	local s = side(q.dir)
	for i = 1, n do
		local u = (i - 0.5) / n
		table.insert(list, { at = q.at + q.dir * (q.long * u) + s * rnd(-0.36, 0.36) * q.wide, wait = u * secs, size = size, lean = (q.dir + s * rnd(-0.8, 0.8)) * 0.7 })
	end
	return list
end
function Fx.round(at: Vector3, r: number, n: number, secs: number?, size: number?, inner: number?): { any }
	local list = {}
	local a0 = rnd(0, 6)
	for i = 1, n do
		local a = a0 + i / n * 2 * pi
		local u = if inner then rnd(inner, r) else r * rnd(0.55, 0.95)
		table.insert(list, { at = at + out(a) * u, wait = (secs or 0) * (u / max(1, r)), size = size, lean = out(a) })
	end
	return list
end

-- ═════ THIN LINES ═════
-- a line that is there for a moment and thins away
function Fx.flash(a: Vector3, b: Vector3, color: Color3, w: number, secs: number, w1: number?)
	local l = Shapes.line()
	if not l then
		return
	end
	l.set(a, b)
	l.look(color, w, 0, w1)
	run(secs, function(k)
		l.look(color, w * (1 - k * 0.8), k * k, w1 and w1 * (1 - k * 0.8))
	end, l.off)
end
local flash = Fx.flash
-- a beam: a pale core in a thin violet one
function Fx.beam(a: Vector3, b: Vector3, w: number)
	flash(a, b, PALE, w, 0.4)
	flash(a, b, VIOLET, w * 2.4, 0.26)
end
-- cracks that run out over the floor from a place, light in them for a moment. dir: only that way (and how wide, degrees)
function Fx.cracks(at: Vector3, r: number, n: number, o_: any?)
	local o = o_ or {}
	local a0 = if o.dir then math.atan2(o.dir.Z, o.dir.X) else rnd(0, 6)
	local wide = if o.dir then rad(o.angle or 50) else 2 * pi
	for i = 1, max(2, bits(n)) do
		local a = if o.dir then a0 + (rnd() - 0.5) * wide else a0 + i / n * 2 * pi
		local p = at + out(a) * (o.inner or 0)
		local long = (r - (o.inner or 0)) * rnd(0.6, 1)
		local parts = {}
		for k = 1, 3 do
			a += rnd(-0.5, 0.5)
			local q = p + out(a) * long / 3
			local yes, y = there(q)
			if not yes then
				break
			end
			local l = Shapes.line()
			if not l then
				break
			end
			q = V(q.X, y + 0.25, q.Z)
			table.insert(parts, { l = l, a = V(p.X, y + 0.25, p.Z), b = q, k = k })
			l.set(parts[#parts].a, parts[#parts].a)
			p = q
		end
		local color = o.color or if i % 3 == 0 then VIOLET else PALE
		local secs = o.secs or 0.9
		run(secs, function(k, _, t)
			for _, e in parts do
				local u = clamp(t / 0.05 - (e.k - 1), 0, 1)
				e.l.set(e.a, e.a:Lerp(e.b, u))
				local w = (o.w or 1) * (1 - k * 0.6)
				e.l.look(color, (0.55 - e.k * 0.1) * w, clamp(k * 1.3 - 0.2, 0, 1), (0.45 - e.k * 0.1) * w)
			end
		end, function()
			for _, e in parts do
				e.l.off()
			end
		end)
	end
end
-- lines that stay: a list with its own hand on them
function Fx.lines(n: number): any
	local list = {}
	for i = 1, n do
		local l = Shapes.line()
		if not l then
			break
		end
		list[i] = l
	end
	return list
end
function Fx.off(list: any)
	for _, l in list do
		l.off()
	end
end
local lines, off = Fx.lines, Fx.off
-- a circle of straight pieces
function Fx.circle(list: any, at: Vector3, r: number, turn: number?, part: number?)
	local n = #list
	for i, l in list do
		local a, b = (i - 1) / n * 2 * pi + (turn or 0), i / n * 2 * pi + (turn or 0)
		if part and (i - 0.5) / n > part then
			l.beam.Enabled = false
		else
			l.set(at + out(a) * r, at + out(b) * r)
		end
	end
end
local circle = Fx.circle
-- a slab's own six sides, a little in
function Fx.hex(list: any, at: Vector3, k: number)
	for i, l in list do
		local x0, z0 = Lay.corner(i)
		local x1, z1 = Lay.corner(i % 6 + 1)
		l.set(at + V(x0 * k, 0, z0 * k), at + V(x1 * k, 0, z1 * k))
	end
end
function Fx.slash(at: Vector3, dir: Vector3, r: number, span: number, tilt: number, color: Color3)
	local F = cfx()
	if F then
		pcall(F.slashArc, CFrame.lookAt(at, at + dir) * ANG(0, 0, rad(tilt)), { radius = r, span = span, width = 0.7, color = color, core = PALE, dur = 0.3 })
	end
end
-- a thin circle that runs out over the floor (or in: r1 < r0)
function Fx.ringOut(at: Vector3, r0: number, r1: number, secs: number, color: Color3, w: number)
	local list = lines(18)
	run(secs, function(k)
		circle(list, at + UP * 0.35, r0 + (r1 - r0) * (1 - (1 - k) ^ 2))
		for _, l in list do
			l.look(color, w * (1 - k * 0.7), k * k)
		end
	end, function()
		off(list)
	end)
end

-- ═════ THE BODIES ═════
local function bodyOf(who: string): any
	for _, m in Tags:GetTagged("SysBody") do
		if m:GetAttribute("SysWho") == who and m:IsDescendantOf(Workspace) then
			return m
		end
	end
	return nil
end
Fx.bodyOf = bodyOf
-- a place on a body: one of its attachments, or so far up it
function Fx.spot(m: any, name: string, k: number?): Vector3
	local ok, p = pcall(function()
		local a = if name ~= "" then m:FindFirstChild(name, true) else nil
		if a and a:IsA("Attachment") then
			return a.WorldPosition
		end
		local who = m:GetAttribute("SysWho") or "system"
		local tall = Lay.TALL[who] or 6
		return m.PrimaryPart.CFrame.Position + UP * (tall * (k or 0.6) - (if Lay.TALL[who] then tall / 2 else 3))
	end)
	return if ok and p then p else centre() + UP * 10
end
-- (the server moves them ten times a second: here it is one movement)
local bodies: { [any]: any } = {}
Fx.bodies = bodies
-- THE HOLLOW gives no light, and on black stone nobody finds it: while it isn't doing anything a thin pale edge is round
-- it, and a thin line round its feet. As it goes into a shadow both go out
local function rim(m: any, b: any, dt: number)
	local act = m:GetAttribute("SysAct")
	local over = Workspace:GetServerTimeNow() - (m:GetAttribute("SysImpact") or 0) > 0.15 -- (its blow has landed)
	local seen = act ~= "sink" and act ~= "under" and act ~= "down" and (over or act == "hol_hands")
	b.rimK = clamp((b.rimK or 0) + (if seen then dt * 3 else -dt * 9), 0, 1)
	if not b.rim then
		local hl = Instance.new("Highlight")
		hl.Name = "SysRim"
		hl.FillTransparency, hl.OutlineColor, hl.OutlineTransparency = 1, PALE, 1
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = m
		b.rim, b.feet = hl, Fx.lines(10)
	end
	if b.rimK ~= b.rimWas then
		b.rimWas = b.rimK
		b.rim.OutlineTransparency = 1 - 0.75 * b.rimK
	end
	local yes, y = there(b.at)
	Fx.circle(b.feet, V(b.at.X, (if yes then y else centre().Y) + 0.3, b.at.Z), 4.2, Fx.clock * 0.3)
	for _, l in b.feet do
		l.look(PALE, 0.16, 1 - 0.6 * b.rimK)
	end
end
local function unrim(b: any)
	if b.feet then
		Fx.off(b.feet)
		b.feet = nil
	end
	if b.rim then
		b.rim:Destroy()
		b.rim = nil
	end
end
local function stepBodies(dt: number)
	for m, b in bodies do
		local root = m.PrimaryPart
		if not m.Parent or not root then
			bodies[m] = nil
			unrim(b)
			continue
		end
		if b.at and m:GetAttribute("SysWho") == "hollow" then
			rim(m, b, dt)
		end
		local at, face = m:GetAttribute("SysAt"), m:GetAttribute("SysFace")
		if not at or not face then
			continue
		end
		local snap = m:GetAttribute("SysSnap")
		if snap ~= b.snap or not b.at then
			b.snap, b.at, b.face, b.goal = snap, at, face, at
			root.CFrame = CFrame.lookAt(at, at + face)
			continue
		end
		if at ~= b.goal then
			-- (it takes as long as till the next place comes: that is an even walk)
			b.p0, b.goal, b.t = b.at, at, 0
		elseif (b.t or 1) >= 1 and face:Dot(b.face) > 0.9999 then
			if b.moved then
				b.moved = nil
				root.CFrame = CFrame.lookAt(at, at + face)
			end
			continue
		end
		b.moved = true
		b.t = min(1, (b.t or 1) + dt / 0.105)
		b.at = (b.p0 or b.at):Lerp(at, b.t)
		local f = b.face:Lerp(face, 1 - math.exp(-dt * 12))
		b.face = if f.Magnitude > 0.05 then f.Unit else face
		root.CFrame = CFrame.lookAt(b.at, b.at + b.face)
	end
end

-- ── stones that stand there ──
local stones: { [any]: any } = {}
Fx.stones = stones
local function dress(m: any, s: any, root: any, name: string, flat_: boolean?)
	local n = 0
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p ~= root then
			pcall(function()
				p.LocalTransparencyModifier = 1
			end)
			if p.ClassName == "Part" then
				n += 1
				if n % 3 == 1 then
					local own = Shapes.own(name)
					local size = p.Size
					table.insert(s.parts, {
						p = own,
						cf = if flat_ then p.CFrame * CF(0, size.Y / 2, 0) else p.CFrame * CF(0, -size.Y / 2, 0) * ANG(0, (#s.parts % 6) * pi / 3, 0),
						size = if name == "span" then 1 elseif name == "column" then V(size.X / 7, size.Y / 16.6, size.X / 7) * own.size else V(size.X / 2.6, size.Y / 9, size.X / 2.6) * own.size,
					})
				end
			end
		end
	end
end
local function undress(s: any)
	for _, e in s.parts do
		Shapes.give(e.p)
	end
	s.parts = {}
end
local DRESS = { color = STONE, light = PALE }
local function stoneIn(m: any)
	local root = m.PrimaryPart
	if stones[m] or not root then
		return
	end
	local look = m:GetAttribute("SysStone") or "pillar"
	local s: any = { m = m, look = look, parts = {}, from = m:GetAttribute("UpFrom") or 0, secs = m:GetAttribute("UpSecs") or 0, hits = m:GetAttribute("Hits"), lines = {} }
	stones[m] = s
	-- (the server stands up three blocks and a broken head for each column: ours goes over them, just as wide and as high)
	dress(m, s, root, if look == "pillar" or look == "wall" then "column" else "obelisk")
	s.at = root.CFrame.Position - UP * root.Size.Y / 2
	s.tall, s.long = root.Size.Y, max(root.Size.X, root.Size.Z)
	sound("earth.rumble", s.at, 0.7, 1.1)
	if look == "thread" then
		-- three strands, from it up to what it pulls on
		s.lines = lines(3)
		s.to = m:GetAttribute("To")
	elseif look == "corner" then
		s.lines = lines(6)
	end
end
Fx.stoneIn = stoneIn
local function stepStones(now: number)
	local clock = Fx.clock
	for m, s in stones do
		if not m.Parent then
			stones[m] = nil
			off(s.lines)
			undress(s)
			continue
		end
		local k = if s.secs > 0 then clamp((now - s.from) / s.secs, 0, 1) else 1
		local hits = m:GetAttribute("Hits")
		if hits ~= s.hits then
			s.hits = hits
			s.shook = clock
			Fx.burst(s.at + UP * s.tall * 0.55, 4, { size = 0.4, speed = 15, up = 14, secs = 0.9 })
			sound("golem.crack", s.at, 0.8, 1.1)
		end
		local sh = s.shook and clock - s.shook or 9
		if k < 1 or sh < 0.3 or not s.up then
			if k < 1 and not s.dusty then
				s.dusty = true
				Fx.dust(s.at, 2.4, 6)
				Fx.burst(s.at, if s.long > 8 then 10 else 4, { size = 0.5, speed = 14, up = 20, from = s.long / 2, secs = 1.1 })
				Fx.cracks(s.at, s.long * 0.5 + 6, 5, { inner = 2 })
			end
			local down = s.tall * (1 - sqrt(k)) * 1.02
			local x = if sh < 0.3 then sin(clock * 90) * 0.22 * (1 - sh / 0.3) elseif k < 1 then sin(clock * 70) * 0.12 else 0
			for _, e in s.parts do
				Shapes.put(e.p, CF(x, -down, 0) * e.cf, e.size, DRESS)
			end
			s.up = k >= 1 and sh >= 0.3
		end
		if s.look == "thread" and s.to then
			local top = s.at + UP * s.tall * k
			local to = s.to + UP * 0.5
			for i, l in s.lines do
				local a = clock * 2.6 + i * 2.1
				l.set(top + out(a) * 0.5, top + (to + UP * 26 - top) * k + out(a * 0.7) * 1.2)
				l.look(if i == 1 then PALE else VIOLET, 0.24, 0.1 + 0.25 * (0.5 + 0.5 * sin(clock * 9 + i)))
			end
		elseif s.look == "corner" then
			circle(s.lines, s.at + UP * 0.25, 3.4, clock * 0.8)
			for _, l in s.lines do
				l.look(PALE, 0.2, 0.25)
			end
		end
	end
end

-- ── the Architect's bridges ── (the same: our stone over the server's blocks)
local bridges: { [any]: any } = {}
Fx.bridges = bridges
local function bridgeIn(m: any)
	if bridges[m] then
		return
	end
	local s: any = { parts = {} }
	bridges[m] = s
	dress(m, s, nil, "span", true)
	for _, e in s.parts do
		Shapes.put(e.p, e.cf, 1, DRESS)
	end
end
local function stepBridges()
	for m, s in bridges do
		if not m.Parent then
			bridges[m] = nil
			undress(s)
		end
	end
end

-- ── the copies ── (made of light, with a thin pale edge; they are never quite there, and each lacks a piece: it was
-- copied from somebody who lost one fight, and that is all it knows of them)
local copies: { [any]: any } = {}
local LACKS = { "Left Arm", "Left Leg", "Right Leg", "Left Arm" }
local VEIL = Color3.fromRGB(122, 104, 214)
local function copyIn(m: any)
	if copies[m] then
		return
	end
	local hl = Instance.new("Highlight")
	hl.Name = "SysCopyEdge"
	hl.FillColor, hl.OutlineColor = Shapes.DEEP, PALE
	hl.FillTransparency, hl.OutlineTransparency = 0.6, 0.15
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = m
	local n = 0
	for _ in copies do
		n += 1
	end
	copies[m] = { hl = hl, seed = rnd(0, 9), lacks = LACKS[n % #LACKS + 1], done = {}, look = 0, scans = 0, bits = {} }
end
-- its colors, and what it lacks (what it wears comes a moment after it)
local function copyLook(m: any, c: any)
	local limb = m:FindFirstChild(c.lacks)
	for _, p in m:GetDescendants() do
		if c.done[p] then
			continue
		end
		c.done[p] = true
		pcall(function()
			if p:IsA("BasePart") then
				if p.Transparency >= 1 then
					return
				end
				p.Color = p.Color:Lerp(VEIL, 0.62)
				local off = false
				if limb then
					local q = limb.CFrame:PointToObjectSpace(p.CFrame.Position)
					local h = limb.Size / 2
					off = p == limb or (abs(q.X) < h.X + 0.25 and abs(q.Y) < h.Y + 0.25 and abs(q.Z) < h.Z + 0.35 and p.Size.Magnitude < 3.2)
				end
				p.LocalTransparencyModifier = if off then 1 else 0.22
			elseif p:IsA("Shirt") or p:IsA("Pants") then
				p.Color3 = VEIL
			elseif p:IsA("Decal") then
				p.Color3 = VEIL
			end
		end)
	end
	if limb and #c.bits == 0 then
		for k = 1, 3 do
			c.bits[k] = Shapes.own("shard" .. k)
		end
	end
	c.limb = limb
end
local function copyOut(c: any)
	for _, p in c.bits do
		Shapes.give(p)
	end
	c.bits = {}
end
local BIT = { color = BONE, light = PALE }
local function stepCopies()
	local clock = Fx.clock
	for m, c in copies do
		if not m.Parent then
			copies[m] = nil
			copyOut(c)
			continue
		end
		if c.scans < 6 and clock >= c.look then
			c.look, c.scans = clock + 0.35, c.scans + 1
			copyLook(m, c)
		end
		local bad = m:GetAttribute("SysAct") == "misses"
		local f = sin(clock * 23 + c.seed) * sin(clock * 7.3 + c.seed)
		c.hl.FillTransparency = if bad then (if f > 0 then 0.95 else 0.1) else 0.58 + 0.12 * f
		c.hl.OutlineTransparency = if bad then 0.5 + 0.5 * f else 0.15
		if c.limb and c.limb.Parent then
			for k, p in c.bits do
				-- (where the piece would be: small splinters that can't find their place)
				Shapes.put(p, c.limb.CFrame * CF(0.25 * sin(clock * 2.1 + k * 2), 0.75 - k * 0.5 + 0.15 * sin(clock * 3 + k), 0.25 * sin(clock * 1.7 + k)) * ANG(clock * (1 + k * 0.3), clock * 1.3 + k, 0), 0.24 + 0.05 * k, BIT)
			end
		end
	end
end

-- ═════ THE MARKS ═════
local live: { [any]: any } = {}
Fx.live = live
function Fx.mine(id: any): boolean
	return live[id] ~= nil
end
-- a line that goes past the plate's edge ends there
local function clip(d: any): any
	local c = centre()
	if d.shape ~= "line" or not d.length or d.length < 60 or c == Vector3.zero then
		return d
	end
	local at, dir = v3(d.at), v3(d.dir)
	local rel = V(at.X - c.X, 0, at.Z - c.Z)
	local b = rel:Dot(dir)
	local r = Lay.REACH - 6
	local q = b * b - (rel:Dot(rel) - r * r)
	if q <= 0 then
		return d
	end
	local t0, t1 = max(0, -b - sqrt(q)), min(d.length, -b + sqrt(q))
	if t1 - t0 < 8 then
		return d
	end
	local o = table.clone(d)
	local p = at + dir * t0
	o.at, o.length = { p.X, p.Y, p.Z }, t1 - t0
	return o
end
function Fx.mark(d: any)
	Fx.awake()
	local row = Attacks.byId[d.motion or ""]
	local e = clip(d)
	local q: any = {
		id = d.id, motion = d.motion, at = v3(e.at), dir = if e.dir then flat(v3(e.dir)) else V(0, 0, 1), r = e.radius or (e.width or 8) / 2, inner = e.inner, long = e.length or 0, wide = e.width or 0,
		angle = e.angle or 60, time = max(0.05, tonumber(d.time) or 1), shape = d.shape, body = bodyOf(d.who or (row and row.who) or "system"),
	}
	if live[d.id] and live[d.id].off then
		live[d.id].off(false)
	end
	live[d.id] = q
	if d.plain then
		-- (what this one covers is everything but what is behind something: that is drawn instead)
		q.plain = true
	else
		e = if e == d then table.clone(d) else e
		e.calm = true -- (no sparks and no lamp for each: there can be nine of them)
		local W = client("CombatWorld")
		if W then
			W.telegraph(e)
		end
	end
	local look = Fx.LOOK[d.motion or ""]
	if look then
		if look.tell then
			look.tell(q)
		end
		if look.wind then
			sound(look.wind[1], q.at, look.wind[2], look.wind[3])
		end
	end
end
function Fx.land(d: any)
	local q = live[d.id]
	if not q then
		return
	end
	live[d.id] = nil
	local landed = d.shape ~= nil
	if not q.plain then
		local W = client("CombatWorld")
		if W then
			W.telegraphEnd({ id = d.id, hit = d.hit, own = "system" })
		end
	end
	if q.off then
		q.off(landed)
	end
	local look = Fx.LOOK[q.motion or ""]
	if landed and look then
		if look.hit then
			sound(look.hit[1], q.at, look.hit[2], look.hit[3])
		end
		if look.land then
			look.land(q, d.hit)
		end
	end
end

-- the whole floor is marked: one mark, and it is the floor. -> its way out: off(landed)
function Fx.floorMark(secs: number): ((boolean) -> ())?
	local FM = client("FloorMarks")
	if not FM then
		return nil
	end
	local ok, mk = pcall(FM.new, "circle", { at = centre() + UP * 0.16, radius = Lay.REACH - 8 }, Shapes.folder(), { color = Color3.fromRGB(255, 64, 76), heavy = true })
	if not ok then
		return nil
	end
	local j = run(secs, function(k)
		mk.grow(k)
	end)
	return function(landed: boolean)
		j.over = true
		mk.land(landed)
		run(0.3, function(k)
			mk.fade(k)
		end, function()
			mk.destroy()
		end)
	end
end

-- ═════ WORDS ═════ are its own interface's (client/Beneath/Panel, which hears the same cues). Without it: the game's own line
function Fx.write(title: string, sub: string?, secs: number?)
	if Fx.panel and Fx.panel() then
		return
	end
	pcall(function()
		client("Notices").fight({ rank = 3, title = title, sub = sub, color = PALE, hold = secs or 2.2 })
	end)
end

-- ═════ GRAY ═════ (in its field nothing of yours answers, and nothing has any color)
local gray: any = nil
local function stepHush(dt: number)
	local want, k = Fx.hush or 0, Fx.hushK or 0
	if k == want then
		if want == 0 and gray then
			gray:Destroy()
			gray = nil
		end
		return
	end
	k = if want > k then min(want, k + dt * 4) else max(want, k - dt * 3)
	Fx.hushK = k
	if not gray then
		gray = Instance.new("ColorCorrectionEffect")
		gray.Name = "SysHush"
		gray.Parent = Lighting
	end
	-- (gray, but a red mark on the floor stays red)
	gray.Saturation, gray.Contrast = -0.5 * k, 0.05 * k
end

-- ═════ ITS LOOP ═════
local lookAt = 0
function Fx.step(dt: number)
	Fx.clock += dt
	if Fx.clock > lookAt then
		lookAt = Fx.clock + 0.3
		local white = false
		for _, m in Tags:GetTagged("Beneath") do
			white = white or m:GetAttribute("SysPlace") == "white"
		end
		Shapes.white, Shapes.floorY = white, Fx.centre().Y
	end
	for _, j in table.clone(jobs) do
		if not j.over then
			j.t += dt
			local ok, err = pcall(j.f, clamp(j.t / j.d, 0, 1), dt, min(j.t, j.d))
			if not ok then
				warn("[FightFx] " .. tostring(err))
			end
			if j.t >= j.d or not ok then
				finish(j)
			end
		end
	end
	for i = #jobs, 1, -1 do
		if jobs[i].over then
			table.remove(jobs, i)
		end
	end
	stepBodies(dt)
	stepStones(Workspace:GetServerTimeNow())
	stepBridges()
	stepCopies()
	stepHush(dt)
end
function Fx.clear()
	for key in table.clone(kept) do
		drop(key)
	end
	Fx.fall = nil
	Fx.hush = 0
end
function Fx.busy(): boolean
	return next(bodies) ~= nil or next(stones) ~= nil or next(copies) ~= nil or next(bridges) ~= nil or next(live) ~= nil or #jobs > 0 or (Fx.hushK or 0) > 0
end
local loop: any = nil
function Fx.awake()
	if loop or Fx.byHand then
		return
	end
	task.spawn(Shapes.build)
	local quiet = 0
	loop = RunService.RenderStepped:Connect(function(dt)
		Fx.step(min(dt, 0.1))
		-- (nobody of theirs is there any more: it goes to sleep, and takes its things with it)
		quiet = if Fx.busy() then 0 else quiet + dt
		if quiet > 4 then
			Fx.stop()
		end
	end)
end
function Fx.stop()
	if loop then
		loop:Disconnect()
		loop = nil
	end
	Fx.stopping = true
	Fx.clear()
	for id, q in table.clone(live) do
		live[id] = nil
		if q.off then
			q.off(false)
		end
	end
	for _, j in table.clone(jobs) do
		finish(j)
	end
	table.clear(jobs)
	for _, s in stones do
		off(s.lines)
		undress(s)
	end
	table.clear(stones)
	table.clear(bridges)
	for _, c in copies do
		copyOut(c)
		c.hl:Destroy()
	end
	table.clear(copies)
	for _, b in bodies do
		unrim(b)
	end
	table.clear(bodies)
	table.clear(slabs)
	Fx.at, Fx.hushK = nil, 0
	if gray then
		gray:Destroy()
		gray = nil
	end
	Shapes.stop()
	Fx.stopping = nil
end
function Fx.on(d: any)
	local f = Fx.CUE[d.cue]
	if f then
		Fx.awake()
		f(d)
		local M = client("MovieSfx")
		if M then
			pcall(M.moment, d.cue, d.at, d.secs or d.time)
		end
	end
end
function Fx.start(cfg: any)
	Fx.cfg = cfg
	Fx.panel = function()
		local ok, B = pcall(function()
			return require(script.Parent :: any) :: any
		end)
		return ok and B.part and B.part("Panel") or nil
	end
	local function watch(tag: string, f: (any) -> ())
		local function add(m: any)
			if m:IsDescendantOf(Workspace) then
				Fx.awake()
				f(m)
			end
		end
		Tags:GetInstanceAddedSignal(tag):Connect(add)
		for _, m in Tags:GetTagged(tag) do
			add(m)
		end
	end
	watch("SysBody", function(m)
		bodies[m] = bodies[m] or {}
	end)
	watch("SysStone", stoneIn)
	watch("SysCopy", copyIn)
	watch("SysBridge", bridgeIn)
end

(require(script.Parent:WaitForChild("FightLooks")) :: any)(Fx);
(require(script.Parent:WaitForChild("FightCues")) :: any)(Fx)

return Fx
