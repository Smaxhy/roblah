--[[
	THE FILMS' OFFLINE HANDS (tools/films/shoot.luau): takes what a film sets, as client/Films/Kit does in
	Roblox, and writes it down for tools/films/view.html to draw. Same calls:
		kit:pool(def) -> p : p:set(i, cf, scale, color?, clear?) ; p:off(i)
		kit:emitter(def) -> e : e.at, e.rate, e:burst(n)
		kit:beam(def) -> b : b:set(p0, p1, bend0, bend1, w0, w1, color, clear) ; b:off()
		kit:light() -> l : l:set(pos, color, bright, range) ; l:off()
		kit:live(name, shape, def) -> m : m:set(cf, { Vector3 }, color?, clear?) ; m:off()
		kit:env(state), kit:cam(cf, fov), kit:body(list), kit:land(fn, reach)
]]
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Color3 = require("@lune/roblox").Color3
local Kit = {}
Kit.__index = Kit

function Kit.new(o: any): any
	local k = setmetatable({ Shapes = o.Shapes, tier = o.tier or "high", many = o.many or 1, pools = {}, emitters = {}, beams = {}, lights = {}, lives = {}, now = 0, state = {}, camera = nil, fov = 70, limbs = {}, V = o.V, CF = o.CF }, Kit)
	return k
end
-- one of the game's great bodies (client/Films/Bodies: the same pack, the same pieces as in the game)
function Kit:screen(): any
	local page = self.pageSize or { 1280, 720 }
	return { X = page[1], Y = page[2] }
end
function Kit:rig(id: string, o: any): any
	return self.Bodies.rig(self, id, o)
end
function Kit:pool(d: any): any
	local p = { def = d, n = d.n, cf = {}, s = {}, c = {}, t = {}, on = {}, top = 0 }
	local size = if d.mesh then self.Shapes.box(d.mesh).size else self.V(1, 1, 1)
	local V = self.V
	local base, baseT = d.color or Color3.new(1, 1, 1), d.clear or 0
	-- (as in the game: a pool that isn't there, with meshes or without them, costs nothing)
	local bare = process.env.PLAIN == "1"
	p.none = d.instead ~= nil and not bare or d.only == true and d.mesh ~= nil and bare
	function p:set(i: number, cf: any, s: any, c: any, t: any)
		if p.none then
			return
		end
		if i > d.n then
			error("pool " .. tostring(d.mesh or d.shape) .. " holds " .. d.n .. ", asked for " .. i)
		end
		p.on[i], p.cf[i], p.s[i], p.c[i], p.t[i] = true, cf, if type(s) == "number" then V(s, s, s) else s, c or base, t or baseT
		p.top = math.max(p.top, i)
	end
	function p:off(i: number)
		p.on[i] = false
	end
	function p:clear(from: number?)
		for i = from or 1, p.top do
			p.on[i] = false
		end
	end
	p.size = size
	table.insert(self.pools, p)
	return p
end
function Kit:emitter(d: any): any
	local e: any = { def = d, at = d.at, rate = d.rate or 0, live = {}, owed = 0, k = 0, id = #self.emitters + 1 }
	function e:burst(n: number)
		e.owed += n
	end
	function e:clear()
		table.clear(e.live)
	end
	table.insert(self.emitters, e)
	return e
end
function Kit:beam(d: any): any
	local b: any = { def = d or {} }
	function b:set(p0, p1, c0, c1, w0, w1, color, clear)
		b.now = { p0, p1, c0, c1, w0, w1, color, clear or 0 }
	end
	function b:off()
		b.now = nil
	end
	table.insert(self.beams, b)
	return b
end
function Kit:light(): any
	local l: any = {}
	function l:set(p, c, b, r)
		l.now = { p, c, b, r }
	end
	function l:off()
		l.now = nil
	end
	table.insert(self.lights, l)
	return l
end
function Kit:live(name: string, shape: any, d: any): any
	local m: any = { name = name, shape = shape, def = d or {} }
	function m:set(cf, v, c, t)
		m.now = { cf, v, c or (d and d.color) or Color3.new(1, 1, 1), t or 0 }
	end
	function m:off()
		m.now = nil
	end
	table.insert(self.lives, m)
	return m
end
function Kit:env(s: any)
	for a, b in s do
		self.state[a] = b
	end
end
function Kit:cam(cf: any, fov: number)
	self.camera, self.fov = cf, fov
end
-- (stand-in Hunters. In the game the player's own body is copied, with what it wears and holds; these show that the
-- pictures work with more than one: --who=1 a dark coat and a long blade, 2 a pale hood and a staff, 3 bare hands, 4 two daggers, 5 a blade for two hands, 6 a bow)
local C = function(r, g, b)
	return Color3.new(r / 255, g / 255, b / 255)
end
local DRESS = {
	{ hold = "one", tip = 4.1, tail = 0.8, coat = C(38, 41, 54), trim = C(196, 168, 104), leg = C(46, 48, 60), boot = C(28, 28, 34), hair = C(58, 40, 32), skin = C(236, 196, 166), chest = C(206, 210, 222), glove = C(30, 30, 38), long = true },
	{ hold = "pole", tip = 3.9, tail = 2.9, coat = C(206, 208, 220), trim = C(96, 132, 196), leg = C(70, 84, 120), boot = C(96, 70, 52), hair = C(226, 214, 186), skin = C(196, 142, 108), chest = C(84, 108, 168), glove = C(206, 208, 220), robe = true },
	{ hold = "fist", tip = 0, tail = 0, coat = C(168, 52, 50), trim = C(30, 30, 36), leg = C(38, 46, 74), boot = C(222, 222, 226), hair = C(24, 22, 26), skin = C(224, 178, 140), chest = C(232, 232, 236), glove = C(44, 44, 52) },
	{ hold = "dual", tip = 2.3, tail = 0.5, left = true, coat = C(40, 78, 66), trim = C(30, 30, 36), leg = C(38, 46, 74), boot = C(222, 222, 226), hair = C(24, 22, 26), skin = C(224, 178, 140), chest = C(232, 232, 236), glove = C(44, 44, 52) },
	{ hold = "two", tip = 6.2, tail = 1.6, left = false, coat = C(92, 50, 74), trim = C(30, 30, 36), leg = C(38, 46, 74), boot = C(222, 222, 226), hair = C(24, 22, 26), skin = C(224, 178, 140), chest = C(232, 232, 236), glove = C(44, 44, 52) },
	{ hold = "bow", tip = 3.2, tail = 3.2, left = false, coat = C(64, 88, 52), trim = C(30, 30, 36), leg = C(38, 46, 74), boot = C(222, 222, 226), hair = C(24, 22, 26), skin = C(224, 178, 140), chest = C(232, 232, 236), glove = C(44, 44, 52) },
}
function Kit:gear(): any
	self.armed = true
	local d = DRESS[self.who or 1]
	return { hold = d.hold, tip = d.tip, tail = d.tail, left = d.left == true }
end
function Kit:panel(list: any?)
	self.words = list
end
function Kit:body(list: any)
	self.limbs = list
	local d = DRESS[self.who or 1]
	if not self.figure then
		self.figure = self:pool({ shape = "block", n = 40, mat = "Fabric", color = d.coat })
		self.face = self:pool({ shape = "ball", n = 2, mat = "SmoothPlastic", color = d.skin })
		self.steel = self:pool({ shape = "block", n = 12, mat = "Metal", color = C(214, 220, 234), shine = 0.3 })
		self.gem = self:pool({ shape = "ball", n = 2, mat = "Neon", color = C(150, 190, 255), cast = false })
	end
	local V, CF, f = self.V, self.CF, self.figure
	local n = 0
	local function put(at: any, size: any, c: any)
		n += 1
		f:set(n, at, size, c)
	end
	local T = list.torso
	put(T, V(2, 2, 1), d.coat)
	put(T * CF.new(0, 0.12, -0.5), V(0.62, 1.6, 0.07), d.chest)
	put(T * CF.new(-0.42, 0.1, -0.52), V(0.12, 1.75, 0.08), d.trim)
	put(T * CF.new(0.42, 0.1, -0.52), V(0.12, 1.75, 0.08), d.trim)
	put(T * CF.new(0, -0.82, 0), V(2.06, 0.26, 1.08), d.boot)
	put(T * CF.new(0, -0.82, -0.54), V(0.34, 0.3, 0.08), d.trim)
	put(T * CF.new(0, 0.94, 0.06), V(1.5, 0.24, 1.14), d.trim)
	if d.long or d.robe then -- (the coat's tails hang over the legs)
		for _, s in { -1, 1 } do
			put((if s < 0 then list.leftLeg else list.rightLeg) * CF.new(s * 0.04, if d.robe then 0.2 else 0.45, 0.06), V(1.08, if d.robe then 1.6 else 1.1, 1.14), d.coat)
			put((if s < 0 then list.leftLeg else list.rightLeg) * CF.new(s * 0.04, if d.robe then -0.56 else -0.06, 0.06), V(1.1, 0.12, 1.16), d.trim)
		end
	end
	for _, s in { -1, 1 } do
		local arm, leg = if s < 0 then list.left else list.right, if s < 0 then list.leftLeg else list.rightLeg
		put(arm, V(0.98, 2, 0.98), d.coat)
		put(arm * CF.new(0, 0.86, 0), V(1.12, 0.36, 1.12), d.trim)
		put(arm * CF.new(0, -0.62, 0), V(1.04, 0.16, 1.04), d.trim)
		put(arm * CF.new(0, -0.86, 0), V(1.02, 0.34, 1.02), d.glove)
		put(leg, V(0.98, 2, 0.98), d.leg)
		put(leg * CF.new(0, -0.72, -0.04), V(1.05, 0.6, 1.1), d.boot)
	end
	local H = list.head
	self.face:set(1, H, V(1.22, 1.22, 1.22))
	put(H * CF.new(0, 0.44, 0.08), V(1.34, 0.5, 1.26), d.hair)
	put(H * CF.new(0, 0.1, 0.5), V(1.3, 0.9, 0.42), d.hair)
	for _, s in { -1, 1 } do
		put(H * CF.new(s * 0.56, 0.16, 0.16), V(0.26, 0.7, 0.8), d.hair)
		put(H * CF.new(s * 0.2, 0.06, -0.58), V(0.13, 0.24, 0.08), C(24, 24, 32))
		put(H * CF.new(s * 0.32, 0.36, -0.5) * CF.Angles(0, 0, s * -0.3), V(0.5, 0.24, 0.3), d.hair)
	end
	if d.robe then
		put(H * CF.new(0, 0.2, 0.34), V(1.5, 1.5, 0.9), d.coat)
	end
	local W = list.weapon
	if W then
		if d.hold == "pole" then
			self.steel:set(1, W * CF.new(0, 0.3, 0), V(0.2, 6.2, 0.2), C(120, 92, 70))
			self.steel:set(2, W * CF.new(0, 3.5, 0), V(0.9, 0.16, 0.24), C(222, 190, 110))
			self.steel:set(3, W * CF.new(-0.42, 3.9, 0), V(0.14, 0.9, 0.2), C(222, 190, 110))
			self.steel:set(4, W * CF.new(0.42, 3.9, 0), V(0.14, 0.9, 0.2), C(222, 190, 110))
			self.gem:set(1, W * CF.new(0, 3.95, 0), 0.5)
		elseif d.hold == "bow" then
			for i = -3, 3 do
				self.steel:set(i + 4, W * CF.new(0, i * 0.92, 0.09 * i * i) * CF.Angles(-i * 0.13, 0, 0), V(0.2, 1, 0.26 - 0.02 * math.abs(i)), C(150, 104, 66))
			end
			self.steel:set(8, W * CF.new(0, 0, 0.86), V(0.04, 6.1, 0.04), C(232, 232, 226))
		elseif d.hold == "dual" then
			for i, H in { W, list.weaponL } do
				self.steel:set(i * 3 - 2, H * CF.new(0, 0, 0), V(0.2, 0.9, 0.24), C(40, 36, 44))
				self.steel:set(i * 3 - 1, H * CF.new(0, 0.5, 0), V(0.2, 0.12, 0.6), C(214, 184, 110))
				self.steel:set(i * 3, H * CF.new(0, 1.4, 0), V(0.1, 1.8, 0.34))
			end
		elseif d.hold == "two" then
			self.steel:set(1, W * CF.new(0, -0.6, 0), V(0.24, 2, 0.28), C(40, 36, 44))
			self.steel:set(2, W * CF.new(0, 0.5, 0), V(0.3, 0.2, 1.5), C(214, 184, 110))
			self.steel:set(3, W * CF.new(0, 3.3, 0), V(0.14, 5.4, 0.9))
			self.steel:set(4, W * CF.new(0, 3.1, 0.1), V(0.2, 5, 0.2), C(120, 128, 150))
		else
			self.steel:set(1, W * CF.new(0, -0.25, 0), V(0.2, 1.1, 0.26), C(40, 36, 44))
			self.steel:set(2, W * CF.new(0, 0.34, 0), V(0.22, 0.14, 0.86), C(214, 184, 110))
			self.steel:set(3, W * CF.new(0, 2.1, 0), V(0.1, 3.4, 0.4))
			self.steel:set(4, W * CF.new(0, 3.86, 0.06) * CF.Angles(0.5, 0, 0), V(0.1, 0.5, 0.26))
			self.steel:set(5, W * CF.new(0, 2.1, 0.05), V(0.14, 3.2, 0.1), C(120, 128, 150))
		end
	end
end
function Kit:land(fn: any, o: any)
	self.landFn, self.landO = fn, o
end
function Kit:water(o: any)
	self.state.water = o
end

-- ── the particles, stepped as the engine would ──
local function h(i: number, j: number): number
	local s = math.sin(i * 12.9898 + j * 78.233) * 43758.5453
	return s - math.floor(s)
end
local function curve(c: any, k: number): number
	if type(c) == "number" then
		return c
	end
	for i = 2, #c do
		if k <= c[i][1] then
			local a, b = c[i - 1], c[i]
			return a[2] + (b[2] - a[2]) * (k - a[1]) / math.max(1e-6, b[1] - a[1])
		end
	end
	return c[#c][2]
end
Kit.curve = curve
function Kit:step(dt: number)
	local V, CF = self.V, self.CF
	self.now += dt
	for _, e in self.emitters do
		local d = e.def
		for i = #e.live, 1, -1 do
			local q = e.live[i]
			q.age += dt
			if q.age > q.life then
				e.live[i] = e.live[#e.live]
				e.live[#e.live] = nil
			else
				local drag = d.drag or 0
				local f = 2 ^ (-drag * dt)
				q.v = q.v * f + (d.accel or V(0, 0, 0)) * dt
				q.p += q.v * dt
				q.r += q.w * dt
			end
		end
		e.k += (e.rate or 0) * dt * self.many
		local n = math.floor(e.k) + math.floor(e.owed * self.many + 0.5)
		e.k -= math.floor(e.k)
		e.owed = 0
		if e.at then
			for _ = 1, n do
				e.n = (e.n or 0) + 1
				local s = e.n + e.id * 1000
				local size = d.box or V(0, 0, 0)
				local at = e.at:PointToWorldSpace(V((h(s, 1) - 0.5) * size.X, (h(s, 2) - 0.5) * size.Y, (h(s, 3) - 0.5) * size.Z))
				local a, b = math.rad((d.spread or { 0, 0 })[1]) * (h(s, 4) * 2 - 1), math.rad((d.spread or { 0, 0 })[2]) * (h(s, 5) * 2 - 1)
				local sp = d.speed[1] + (d.speed[2] - d.speed[1]) * h(s, 6)
				local dir
				if d.side then
					local w = h(s, 5) * 2 * math.pi
					local up = math.rad(d.spread[2]) * h(s, 4)
					dir = V(math.cos(w) * math.cos(up), math.sin(up), math.sin(w) * math.cos(up))
				elseif d.ball then
					local z, w = h(s, 4) * 2 - 1, h(s, 5) * 2 * math.pi
					dir = V(math.sqrt(1 - z * z) * math.cos(w), z, math.sqrt(1 - z * z) * math.sin(w))
				else
					dir = (e.at * CF.Angles(a, 0, b)):VectorToWorldSpace(V(0, 1, 0))
				end
				table.insert(e.live, { p = at, v = dir * sp, age = 0, life = d.life[1] + (d.life[2] - d.life[1]) * h(s, 7), r = (d.rot or { 0, 360 })[1] + ((d.rot or { 0, 360 })[2] - (d.rot or { 0, 360 })[1]) * h(s, 8), w = (d.spin or { 0, 0 })[1] + ((d.spin or { 0, 0 })[2] - (d.spin or { 0, 0 })[1]) * h(s, 9), k = 0.8 + 0.4 * h(s, 10) })
			end
		end
	end
end

-- ── writing it down ──
local function round(x: number): number
	return math.floor(x * 1000 + 0.5) / 1000
end
function Kit:head(dir: string)
	local meshes = {}
	local function put(name: string)
		if name and not meshes[name] then
			local m = self.Shapes.get(name)
			local v, c = {}, {}
			for i, p in m.v do
				table.insert(v, round(p.X * 10) / 10)
				v[#v] = math.floor(p.X * 100000 + 0.5) / 100000
				table.insert(v, math.floor(p.Y * 100000 + 0.5) / 100000)
				table.insert(v, math.floor(p.Z * 100000 + 0.5) / 100000)
				table.insert(c, round(m.c[i].R))
				table.insert(c, round(m.c[i].G))
				table.insert(c, round(m.c[i].B))
			end
			meshes[name] = { v = v, c = c, t = m.t }
		end
	end
	local pools = {}
	for _, p in self.pools do
		-- (PLAIN=1: where no mesh can be made, as client/Films/Kit stands in for them)
		local plain = process.env.PLAIN == "1" and p.def.mesh ~= nil
		if not plain then
			put(p.def.mesh)
		end
		table.insert(pools, { mesh = if plain then "" else p.def.mesh or "", shape = if plain then p.def.like or "ball" else p.def.shape or "block", mat = p.def.mat or "SmoothPlastic", n = p.def.n, cast = p.def.cast ~= false, shine = p.def.shine or 0 })
	end
	local lives = {}
	for _, l in self.lives do
		local c = {}
		for _, q in l.shape.c do
			table.insert(c, round(q.R))
			table.insert(c, round(q.G))
			table.insert(c, round(q.B))
		end
		table.insert(lives, { t = l.shape.t, c = c, n = #l.shape.v, mat = l.def.mat or "SmoothPlastic", shine = l.def.shine or 0 })
	end
	local land = nil
	if self.landFn then
		local reach, step = self.landO.reach, self.landO.step or 8
		local n = math.floor(reach * 2 / step)
		local ys, cs, ws = {}, {}, {}
		for j = 0, n do
			for i = 0, n do
				local x, z = -reach + i * step, -reach + j * step
				local y, c, w = self.landFn(x, z)
				table.insert(ys, round(y))
				table.insert(cs, round(c.R))
				table.insert(cs, round(c.G))
				table.insert(cs, round(c.B))
				table.insert(ws, if w then round(w) else -999)
			end
		end
		land = { n = n, step = step, reach = reach, y = ys, c = cs, w = ws }
	end
	fs.writeFile(dir .. "/head.json", serde.encode("json", { meshes = meshes, pools = pools, lives = lives, land = land }))
end
function Kit:shot(file: string)
	local out, total = {}, 0
	local data = {}
	local function push(x: number)
		data[#data + 1] = x
	end
	for i, p in self.pools do
		local n = 0
		local mid = if p.def.mesh then self.Shapes.box(p.def.mesh).mid else self.V(0, 0, 0)
		local plain = process.env.PLAIN == "1" and p.def.mesh ~= nil
		local full = if plain then self.Shapes.box(p.def.mesh).size else self.V(1, 1, 1)
		local tone = { 1, 1, 1 }
		if plain then
			local sum, n = { 0, 0, 0 }, 0
			for _, q in self.Shapes.get(p.def.mesh).c do
				sum[1] += q.R
				sum[2] += q.G
				sum[3] += q.B
				n += 1
			end
			tone = { sum[1] / n, sum[2] / n, sum[3] / n }
		end
		for k = 1, if plain and p.def.only or p.def.instead and process.env.PLAIN ~= "1" then 0 else p.top do
			if p.on[k] and p.t[k] < 0.995 then
				n += 1
				local s = p.s[k]
				local cf = p.cf[k]
				local c = p.c[k]
				-- (12 numbers of the frame, then size, color, clearness)
				local x, y, z, a, b, cc, d, e, f, g, hh, ii = cf:GetComponents()
				local mx, my, mz = mid.X * s.X, mid.Y * s.Y, mid.Z * s.Z
				push(x + a * mx + b * my + cc * mz)
				push(y + d * mx + e * my + f * mz)
				push(z + g * mx + hh * my + ii * mz)
				push(a)
				push(b)
				push(cc)
				push(d)
				push(e)
				push(f)
				push(g)
				push(hh)
				push(ii)
				push(s.X * full.X)
				push(s.Y * full.Y)
				push(s.Z * full.Z)
				push(c.R * tone[1])
				push(c.G * tone[2])
				push(c.B * tone[3])
				push(p.t[k])
			end
		end
		table.insert(out, n)
		total += n
	end
	local buf = buffer.create(#data * 4)
	for i, x in data do
		buffer.writef32(buf, (i - 1) * 4, x)
	end
	fs.writeFile(file .. ".bin", buf)
	local parts = {}
	for _, e in self.emitters do
		local d = e.def
		for _, q in e.live do
			local k = q.age / q.life
			local s = curve(d.size, k) * q.k
			local al = 1 - curve(d.clear or 0, k)
			if al > 0.01 then
				local c = if d.colors then self.Ramp(d.colors, k) else d.color
				table.insert(parts, { round(q.p.X), round(q.p.Y), round(q.p.Z), round(s), round(math.rad(q.r)), round(c.R * (d.bright or 1)), round(c.G * (d.bright or 1)), round(c.B * (d.bright or 1)), round(al), d.emission or 0, d.tex or "glow", d.squash or 0 })
			end
		end
	end
	local beams = {}
	for _, b in self.beams do
		local q = b.now
		if q and q[8] < 0.99 then
			local pts = {}
			for i = 0, 14 do
				local t = i / 14
				local u = 1 - t
				local c0, c1 = q[1] + q[3], q[2] - q[4]
				local p = q[1] * (u * u * u) + c0 * (3 * u * u * t) + c1 * (3 * u * t * t) + q[2] * (t * t * t)
				table.insert(pts, round(p.X))
				table.insert(pts, round(p.Y))
				table.insert(pts, round(p.Z))
			end
			table.insert(beams, { p = pts, w0 = q[5], w1 = q[6], c = { q[7].R, q[7].G, q[7].B }, a = 1 - q[8], e = b.def.emission or 0.6, fade = b.def.fade or 0 })
		end
	end
	local lights = {}
	for _, l in self.lights do
		if l.now then
			table.insert(lights, { p = { l.now[1].X, l.now[1].Y, l.now[1].Z }, c = { l.now[2].R, l.now[2].G, l.now[2].B }, b = l.now[3], r = l.now[4] })
		end
	end
	local lives = {}
	for _, l in self.lives do
		-- (PLAIN=1: what moves by itself is there in tiles where it says how it lies, and else not at all)
		if l.now and (process.env.PLAIN ~= "1" or l.def.grid) then
			local v = {}
			for _, p in l.now[2] do
				local q = l.now[1]:PointToWorldSpace(p)
				table.insert(v, round(q.X))
				table.insert(v, round(q.Y))
				table.insert(v, round(q.Z))
			end
			table.insert(lives, { v = v, c = { l.now[3].R, l.now[3].G, l.now[3].B }, t = l.now[4] })
		else
			table.insert(lives, { off = true })
		end
	end
	local function plain(b: any): any
		if type(b) == "table" then
			local t = {}
			for k, x in b do
				t[k] = plain(x)
			end
			return t
		end
		return if typeof(b) == "Color3" then { b.R, b.G, b.B } elseif typeof(b) == "Vector3" or (type(b) == "userdata" and pcall(function() return b.X end)) then { b.X, b.Y, b.Z } else b
	end
	local env = plain(self.state)
	local cam = { self.camera:GetComponents() }
	-- (what is written, laid out for a screen of this size: view.html makes it larger or smaller with the picture)
	local page = self.pageSize or { 1280, 720 }
	local words = { w = page[1], h = page[2], blocks = {} }
	for _, b in self.words or {} do
		table.insert(words.blocks, plain((self.Lettering :: any).at(b, page[1], page[2])))
	end
	fs.writeFile(file .. ".json", serde.encode("json", { n = out, total = total, particles = parts, beams = beams, lights = lights, lives = lives, env = env, cam = cam, fov = self.fov, t = self.now, words = words }))
	return total, #parts, #beams
end
return Kit
