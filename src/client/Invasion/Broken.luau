--[[
	WHAT GROWS OUT OF THE STREET AND WHAT IS TORN OUT OF IT (the Monarch Invasion, client): ice, red grass,
	slabs of the road, pieces of a wall. Kit.new hangs these on the kit.

	One wedge is a ramp, or a plank. So nothing here is one wedge: a crystal is four faces that meet over its
	middle, each in a shade of its own, with smaller ones broken off its side; a slab is a broken tile with the
	ground still hanging under it. And nothing just vanishes: it falls to pieces, and the pieces go.

		kit.crystal(o) -> bundle     o: tall, wide, color, deep, flat? (a blade of grass, not a needle), alpha?,
		                             material?, foot? (colour of what it broke through), lone? (nothing at its side)
		kit.slab(o) -> bundle        o: s (studs), color, wall? (a piece of a wall: plaster, and iron sticking out),
		                             bare? (nothing hangs under it: a piece of armor), rim? (its edge glows so)
		kit.spikes(at, r, n, o)      a patch of crystals: up, a moment, and to pieces (o: as kit.crystal, and
		                             lean, stay, turn, soil = true: earth at its foot and not frost)

	A bundle is one thing until it breaks:
		set(cf)      its foot (a crystal) or its middle (a slab) is there
		see(on)      shown or not
		fade(a)      how far you see through it, 0 to 1
		crumble(o)   it falls to pieces and is gone (o: floor = height of the street, push = how hard, by = color
		             of the little bits)
		gone()       at once

	A screen only holds so many: while a lot of it is up, new ones are made of fewer pieces (Broken.MANY).
]]
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)
local QUARTER = math.pi / 2
-- (a face's own shade: how far it goes toward the dark of its colour. So the edges read in any light)
local SHADE = { 0, 0.3, 0.46, 0.14 }

local Broken = {}
Broken.MANY = 330 -- (pieces up at once: over this, only the plain kind)

function Broken.add(kit: any)
	local out = 0 -- (pieces that are up now)
	local up: { [any]: number } = {} -- (the bundles, and how many pieces each has)
	local swept = 0
	-- 1: everything; 2: fewer; 3: as few as it takes
	local function detail(): number
		if kit.low() then
			return 3
		end
		local t = os.clock()
		if t - swept > 0.5 then
			-- (what went with the folder it stood in is not up any more)
			swept = t
			for b, n in up do
				local first = b.parts[1]
				if first and not first.p.Parent then
					up[b] = nil
					out = math.max(0, out - n)
				end
			end
		end
		return if out < Broken.MANY * 0.6 then 1 elseif out < Broken.MANY then 2 else 3
	end

	local function bundle(parent: any?): any
		local b: any = { parts = {}, cf = F(0, -400, 0), tall = 1, wide = 1 }
		local dead = false
		-- stands: it is a piece of something tall, and breaks into lumps along it
		function b.add(name: string, size: Vector3, off: CFrame, color: Color3, material: any?, alpha: number?, corner: boolean?, stands: any?)
			local p = kit.piece({ name = name, size = size, cf = b.cf * off, color = color, material = material, alpha = alpha, corner = corner, parent = parent })
			table.insert(b.parts, { p = p, off = off, size = size, alpha = alpha or 0, stands = stands })
			out += 1
			up[b] = #b.parts
		end
		function b.set(cf: CFrame)
			b.cf = cf
			if dead then
				return
			end
			for _, q in b.parts do
				q.p.CFrame = cf * q.off
			end
		end
		local shown = true
		function b.shown(): boolean
			return shown and not dead
		end
		function b.see(on: boolean)
			if on ~= shown and not dead then
				shown = on
				for _, q in b.parts do
					q.p.Transparency = if on then q.alpha else 1
				end
			end
		end
		function b.fade(a: number)
			for _, q in b.parts do
				q.p.Transparency = q.alpha + (1 - q.alpha) * a
			end
		end
		function b.gone()
			if not dead then
				dead, b.over = true, true
				if up[b] then
					up[b] = nil
					out = math.max(0, out - #b.parts)
				end
				for _, q in b.parts do
					q.p:Destroy()
				end
			end
		end
		function b.crumble(o: any?)
			if dead then
				return
			end
			local opt = o or {}
			local floor, push = opt.floor or b.cf.Position.Y, opt.push or 1
			local fly = {}
			for i, q in b.parts do
				local cf, size = b.cf * q.off, q.size
				if q.stands then
					-- (what was one tall face is now a lump of it, somewhere along its height)
					local s = q.stands
					local f = (s.i - 0.6) / s.n
					local w = math.max(0.5, s.wide * (1 - f) * 0.9)
					size = V(w, math.max(0.6, s.tall * 0.24), w * 0.8)
					cf = b.cf * s.off * F(0, s.tall * f, 0) * A(0, i * 1.7, 0)
				end
				q.p.Size = size
				q.p.CFrame = cf
				local a = i * 2.399 + cf.Position.X
				fly[i] = {
					p = q.p, cf = cf, size = size, low = math.min(size.X, size.Y, size.Z) * 0.35, step = 0,
					v = V(math.cos(a), 0, math.sin(a)) * (2 + 5 * math.random()) * push + V(0, 2 + 6 * math.random() * push, 0),
					spin = V(3 + 6 * math.random(), 2 * math.random(), 3 + 6 * math.random()),
				}
			end
			kit.run(function(age)
				if dead then
					return true
				end
				for _, q in fly do
					local p = q.cf.Position + q.v * age - V(0, 34 * age * age, 0)
					local y = floor + q.low
					if p.Y > y or not q.lies then
						if p.Y <= y then
							q.lies = V(p.X, y, p.Z)
						end
						q.at = CFrame.new(q.lies or p) * q.cf.Rotation * A(q.spin.X * age, q.spin.Y * age, q.spin.Z * age)
						q.p.CFrame = q.at
					end
					-- (it gets less in three steps, not every frame: a new size costs much more than a new place)
					local step = if age > 0.86 then 2 elseif age > 0.66 then 1 else 0
					if step > q.step then
						q.step = step
						q.p.Size = q.size * (if step == 1 then 0.62 else 0.3)
						if q.lies then
							q.p.CFrame = q.at - V(0, q.low * 0.4 * step, 0)
						end
					end
				end
				if age > 1.02 then
					b.gone()
					return true
				end
				return nil
			end, "crumble")
		end
		return b
	end

	-- one crystal: up to four faces whose tips meet over its middle. r: how far it reaches to its four sides
	local function facets(b: any, off: CFrame, r: { number }, tall: number, n: number, o: any, name: string)
		for k = 1, n do
			local a, c = r[k], r[k % 4 + 1]
			b.add(name, V(a, tall, c), off * A(0, (k - 1) * QUARTER, 0) * F(-a / 2, tall / 2, c / 2), o.color:Lerp(o.deep or BLACK, SHADE[k]), o.material, o.alpha, true,
				{ i = k, n = n, tall = tall, wide = (a + c) / 2, off = off })
		end
	end
	function kit.crystal(o: any): any
		local b = bundle(o.parent)
		local d = o.detail or detail()
		local tall, wide = o.tall, o.wide
		b.tall, b.wide = tall, wide
		-- (thin one way: a blade. Its foot goes under the ground, so it leans without lifting off)
		local thin = if o.flat then 0.3 else 0.8
		local r = {}
		for k = 1, 4 do
			r[k] = wide * 0.5 * (0.75 + 0.6 * math.random()) * (if k % 2 == 0 then thin else 1)
		end
		local sunk = F(0, -tall * 0.08, 0)
		facets(b, sunk, r, tall, if d == 1 then 4 elseif d == 2 then 3 else 2, o, "Ice")
		if not o.lone then
			-- what broke off its side as it came up: smaller, leaning away, and not all of them the same way
			for i = 1, if d == 1 then 2 elseif d == 2 then 1 else 1 do
				local t = tall * (if i == 1 then 0.52 else 0.34) * (0.8 + 0.4 * math.random())
				local w = wide * (if o.flat then 0.42 else 0.5)
				local turn = math.random() * 6.28
				b.add("Ice", V(w, t, w * thin), sunk * A(0, turn, 0) * F(wide * 0.3, 0, 0) * A(0, 0, -0.4 - 0.3 * math.random()) * F(-w / 2, t / 2, 0), o.color:Lerp(o.deep or BLACK, 0.12 + 0.25 * (i % 2)), o.material, o.alpha, true)
			end
			if d == 1 and o.foot then
				-- (the stone it pushed up)
				local s = wide * (0.8 + 0.5 * math.random())
				b.add("Stone", V(s * 0.8, s * 0.55, s), A(0, math.random() * 6.28, 0) * F(wide * 0.55, s * 0.08, 0) * A(0.3, 0, 0.35), o.foot, Enum.Material.Slate, 0, true)
			end
		end
		return b
	end

	-- a broken tile of the road (or a wall): four corners of different length round its middle, one bitten off
	function kit.slab(o: any): any
		local b = bundle(o.parent)
		local d = o.detail or detail()
		local s, color = o.s, o.color
		b.tall, b.wide = s, s
		local r = {}
		for k = 1, 4 do
			r[k] = s * (0.42 + 0.42 * math.random())
		end
		local thick = s * (if o.wall then 0.2 else 0.17) + 0.25
		local material = o.material or (if o.wall then Enum.Material.Concrete else Enum.Material.Asphalt)
		-- (a wedge lying on its side: its right angle at the middle, the two legs as long as r says)
		local function corner(k: number, y: number, t: number, grow: number, c: Color3, m: any, name: string)
			local a, z = r[k] * grow, r[(k + 2) % 4 + 1] * grow
			b.add(name, V(t, a, z), A(0, (k - 1) * QUARTER, 0) * F(0, y, 0) * A(0, 0, QUARTER) * F(0, a / 2, -z / 2), c, m)
		end
		for k = 1, if d == 1 then 4 elseif d == 2 then 3 else 2 do
			corner(k, 0.09 * (k % 3) * thick, thick * (0.85 + 0.3 * math.random()), 1, color:Lerp(BLACK, 0.05 + 0.12 * (k % 3)), material, "Slab")
		end
		if o.bare then
			if o.rim and d < 3 then
				corner(1, thick * 0.1, thick * 0.5, 1.12, o.rim, Enum.Material.Neon, "Rim")
			end
		elseif d < 3 then
			if o.wall then
				-- the room's own side of it, and the iron that held it
				local plaster = color:Lerp(Color3.fromRGB(196, 188, 176), 0.55) -- art: plaster
				corner(1, thick * 0.62, 0.24, 0.86, plaster, Enum.Material.SmoothPlastic, "Plaster")
				corner(2, thick * 0.62, 0.24, 0.8, plaster, Enum.Material.SmoothPlastic, "Plaster")
				for i = 1, if d == 1 then 2 else 1 do
					b.add("Iron", V(0.2, 0.2, s * 0.8), A(0, i * 1.9, 0) * F(0, 0, -s * 0.62) * A(0.3 * (i * 2 - 3), 0, 0), Color3.fromRGB(74, 66, 62), Enum.Material.Metal) -- art: rusty iron
				end
			else
				-- the ground that came up with it
				local soil = Color3.fromRGB(128, 116, 100) -- art: gravel under a road
				corner(1, -thick * 0.85, thick * 0.9, 0.72, soil, Enum.Material.Slate, "Ground")
				corner(3, -thick * 0.75, thick * 0.8, 0.62, soil:Lerp(BLACK, 0.14), Enum.Material.Slate, "Ground")
				if d == 1 then
					b.add("Ground", V(s * 0.4, thick * 1.6, s * 0.5), A(math.pi, 0, 0) * F(0, thick * 1.6, 0), soil:Lerp(BLACK, 0.24), Enum.Material.Slate, 0, true)
				end
			end
		end
		return b
	end

	-- A PATCH OF IT, all at once out of the ground; it stands a moment, and falls to pieces.
	-- hold: what the light at its foot hangs on (the caller lets it go)
	function kit.spikes(at: Vector3, r: number, n: number, o: any)
		local list = {}
		local many = if kit.low() then math.ceil(n / 2) else n
		local stay = o.stay or 0.5
		for i = 1, many do
			local a = i * 2.399 + (o.turn or 0)
			local way = V(math.cos(a), 0, math.sin(a))
			local d = r * math.sqrt((i - 0.5) / many)
			local tall = o.tall * (0.65 + 0.6 * math.random())
			local cf = CFrame.lookAt(at + way * d, at + way * (d + 1)) * A(math.rad(-(o.lean or 14) * (0.5 + math.random())), 0, 0) * A(0, math.random() * 6.28, 0)
			local color = if i % 3 == 0 then o.color2 or o.color else o.color
			local b = kit.crystal({ tall = tall, wide = o.wide * (0.9 + 0.5 * math.random()), color = color, deep = o.deep, flat = o.flat, material = o.material, alpha = o.alpha, foot = if i % 2 == 1 then o.foot or Color3.fromRGB(92, 94, 100) else nil }) -- art: broken street
			b.see(false)
			list[i] = { b = b, cf = cf, tall = tall, wait = d / math.max(1, r) * 0.08, ends = stay + 0.1 + 0.16 * math.random() }
		end
		-- frost on the stones round it, or the earth it threw up
		local h = kit.hold(at + V(0, 0.16, 0), "Foot")
		local wide = r * 1.5 + o.wide * 2
		local bed = kit.beam(h, V(-wide, 0, 0), V(wide, 0, 0), { name = "Foot", color = if o.soil then Color3.fromRGB(66, 46, 40) else (o.color2 or o.color):Lerp(WHITE, 0.4), tex = if o.soil then kit.TEX.smoke else kit.TEX.glow, face = false, w = wide * 2, alpha = 1, glow = if o.soil then 0 else 0.7, bright = 1 }) -- art: earth
		local left = many
		kit.run(function(age)
			for _, s in list do
				local t = age - s.wait
				if s.done or t < 0 then
					continue
				elseif t < 0.14 then
					-- (it shoots up a little too far, and settles)
					local k = t / 0.14
					s.b.see(true)
					s.b.set(s.cf * F(0, -s.tall * (1 - k) ^ 2 + s.tall * 0.06 * math.sin(k * math.pi), 0))
				elseif not s.up then
					s.up = true
					s.b.set(s.cf)
				elseif t > s.ends then
					s.done = true
					left -= 1
					s.b.crumble({ floor = at.Y, push = 0.8 })
				end
			end
			local k = if age < 0.12 then 1 - age / 0.12 else math.clamp((age - stay) / 0.8, 0, 1)
			bed.Transparency = NumberSequence.new(0.35 + 0.65 * k)
			if left <= 0 and age > stay + 0.9 then
				h:Destroy()
				return true
			end
			return nil
		end, "spikes")
	end
	-- what stands right before your lens is seen through (eye nil: nothing is any more)
	function kit.lens(eye: Vector3?, near: number, thin: number)
		for b in up do
			local close = false
			if eye and not b.over then
				local q = b.cf:PointToObjectSpace(eye)
				local r = b.wide * 0.5
				close = V(math.max(0, math.abs(q.X) - r), math.max(0, -q.Y, q.Y - b.tall), math.max(0, math.abs(q.Z) - r)).Magnitude < near
			end
			if close ~= (b.close == true) and b.shown() then
				b.close = close
				b.fade(if close then thin else 0)
			end
		end
	end
	-- (for tests, and the eye on the budget)
	function kit.broken(): number
		return out
	end
	-- all of it away at once, whole or in pieces
	function kit.clearBroken()
		for b in table.clone(up) do
			b.gone()
		end
		table.clear(up)
		out = 0
	end
end

return Broken
