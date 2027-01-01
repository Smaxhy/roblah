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
local Color3 = require("@lune/roblox").Color3
local Kit = {}
Kit.__index = Kit

function Kit.new(o: any): any
	local k = setmetatable({ Shapes = o.Shapes, tier = o.tier or "high", many = o.many or 1, pools = {}, emitters = {}, beams = {}, lights = {}, lives = {}, now = 0, state = {}, camera = nil, fov = 70, limbs = {}, V = o.V, CF = o.CF }, Kit)
	return k
end
-- one of the game's great bodies (client/Films/Bodies: the same pack, the same pieces as in the game)
function Kit:rig(id: string, o: any): any
	return self.Bodies.rig(self, id, o)
end
function Kit:pool(d: any): any
	local p = { def = d, n = d.n, cf = {}, s = {}, c = {}, t = {}, on = {}, top = 0 }
	local size = if d.mesh then self.Shapes.box(d.mesh).size else self.V(1, 1, 1)
	local V = self.V
	local base, baseT = d.color or Color3.new(1, 1, 1), d.clear or 0
	function p:set(i: number, cf: any, s: any, c: any, t: any)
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
-- (a stand-in Hunter: a dark coat, light edges, so the figure can be judged)
function Kit:body(list: any)
	self.limbs = list
	if not self.figure then
		self.figure = self:pool({ shape = "block", n = 12, mat = "Fabric", color = Color3.new(0.1, 0.11, 0.15) })
		self.face = self:pool({ shape = "ball", n = 2, mat = "SmoothPlastic", color = Color3.new(0.93, 0.78, 0.66) })
	end
	local V, CF, f = self.V, self.CF, self.figure
	local gold = Color3.new(0.92, 0.76, 0.42)
	f:set(1, list.torso, V(2, 2, 1))
	f:set(2, list.left, V(0.98, 2, 0.98))
	f:set(3, list.right, V(0.98, 2, 0.98))
	f:set(4, list.leftLeg, V(0.98, 2, 0.98), Color3.new(0.16, 0.16, 0.2))
	f:set(5, list.rightLeg, V(0.98, 2, 0.98), Color3.new(0.16, 0.16, 0.2))
	f:set(6, list.torso * CF.new(0, -0.78, 0), V(2.06, 0.22, 1.06), gold)
	f:set(7, list.left * CF.new(0, -0.8, 0), V(1.04, 0.22, 1.04), gold)
	f:set(8, list.right * CF.new(0, -0.8, 0), V(1.04, 0.22, 1.04), gold)
	f:set(9, list.torso * CF.new(0, 0.2, -0.5), V(0.5, 1.5, 0.06), Color3.new(0.86, 0.87, 0.9))
	f:set(10, list.head * CF.new(0, 0.42, 0.12), V(1.3, 0.55, 1.2), Color3.new(0.2, 0.14, 0.12))
	self.face:set(1, list.head, V(1.24, 1.2, 1.24))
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
		put(p.def.mesh)
		table.insert(pools, { mesh = p.def.mesh or "", shape = p.def.shape or "block", mat = p.def.mat or "SmoothPlastic", n = p.def.n, cast = p.def.cast ~= false, shine = p.def.shine or 0 })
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
		for k = 1, p.top do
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
				push(s.X)
				push(s.Y)
				push(s.Z)
				push(c.R)
				push(c.G)
				push(c.B)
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
		if l.now then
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
	fs.writeFile(file .. ".json", serde.encode("json", { n = out, total = total, particles = parts, beams = beams, lights = lights, lives = lives, env = env, cam = cam, fov = self.fov, t = self.now }))
	return total, #parts, #beams
end
return Kit
