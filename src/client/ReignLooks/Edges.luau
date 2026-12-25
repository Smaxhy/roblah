--[[
	STANDING BLADES, DRAWN (Hunter/Reign: blade_master). Steel, with a pale edge; nothing glows.
]]
local V = Vector3.new
local STEEL = Color3.fromRGB(206, 216, 232)
local EDGE = Color3.fromRGB(240, 246, 255)
local GRIP = Color3.fromRGB(44, 52, 82)

return function(G: any): any
	local X = G.X
	local solid, stand, of, sound = G.solid, G.stand, G.of, G.sound
	-- a long sword, point down in the ground: both sides of the blade, guard, grip, pommel
	local SWORD = {
		{ V(0.36, 4.4, 0.2), CFrame.new(-0.18, 2.1, 0), STEEL, Enum.Material.Metal, "fang" },
		{ V(0.36, 4.4, 0.2), CFrame.new(0.18, 2.1, 0), EDGE, Enum.Material.SmoothPlastic, "tooth" },
		{ V(1.6, 0.26, 0.26), CFrame.new(0, 4.36, 0), GRIP, Enum.Material.Metal, "rod" },
		{ V(0.22, 1.1, 0.22), CFrame.new(0, 5, 0), GRIP, Enum.Material.SmoothPlastic, "rod" },
		{ V(0.42, 0.42, 0.42), CFrame.new(0, 5.6, 0), STEEL, Enum.Material.Metal, "ball" },
	}
	local function sword(life: number): { BasePart }
		local out = {}
		for _, s in SWORD do
			table.insert(out, solid({ Size = s[1], Color = s[3], Material = s[4], As = s[5], CFrame = CFrame.new(0, -500, 0) }, life))
		end
		return out
	end
	local function lay(parts: { BasePart }, cf: CFrame)
		for i, s in SWORD do
			if parts[i] then
				G.put(parts[i], cf * s[2])
			end
		end
	end
	-- a sword lying along its flight, point first
	local function flying(at: Vector3, dir: Vector3): CFrame
		return CFrame.lookAt(at, at + dir) * CFrame.Angles(math.rad(90), 0, 0) * CFrame.new(0, -2.5, 0)
	end

	local edges: { [string]: (any) -> () } = {}
	function edges.gone(d)
		G.goneAll(d, 0.4)
	end
	function edges.blade(d)
		local at = G.K.v3(d.at)
		local ground = V(at.X, (d.floor or at.Y - 3), at.Z)
		local lean = CFrame.Angles(math.rad(6 + (d.n % 5) * 3), (d.n * 2.4) % 6.28, 0)
		local rest = CFrame.new(ground - V(0, 0.9, 0)) * lean
		local parts = sword((d.left or 25) + 3)
		stand(d, d.n, parts, d.left or 25, function(h, _dt, t)
			-- (it drops in, hums once, and stands still: nothing to move after that)
			local k = math.clamp(t / 0.12, 0, 1)
			lay(h.parts, rest + V(0, (1 - k * k) * 14, 0))
			if k >= 1 then
				h.step = nil
				G.K.disc(ground + V(0, 0.1, 0), 2.2, EDGE, 0.25)
				sound("blade.hit", at, 0.3, 1.25)
			end
		end)
	end
	local function fly(d: any, id: number, to: Vector3, time: number, atEnd: (() -> ())?)
		local h = of(d, id)
		if not h then
			return
		end
		local from = h.parts[1] and h.parts[1].Position or to
		local dir = to - from
		if dir.Magnitude < 0.5 then
			G.gone(d, id, 0.1)
			return
		end
		h.t = 0
		h.untilT = os.clock() + time + 0.4
		h.step = function(x: any, _dt: number, t: number)
			local k = math.clamp(t / time, 0, 1)
			lay(x.parts, flying(from:Lerp(to, k * k), dir.Unit))
			if k >= 1 then
				x.step = nil
				G.gone(d, id, 0.08)
				if atEnd then
					atEnd()
				end
			end
		end
		G.K.slash(from, to, EDGE, 0.5, time + 0.12)
	end
	function edges.home(d)
		local to = G.K.v3(d.to)
		for _, id in d.ids or {} do
			fly(d, id, to, 0.16)
		end
		if #(d.ids or {}) > 0 then
			sound("blade.swish", to, 0.55, 0.85)
		end
	end
	function edges.thrown(d)
		local to = G.K.v3(d.to)
		for _, id in d.ids or {} do
			fly(d, id, to, 0.12, function()
				G.K.flash(to, EDGE, 3, 0.15, false)
			end)
		end
		sound("blade.swish", to, 0.5, 1.15)
	end
	function edges.broke(d)
		for _, id in d.ids or {} do
			local h = of(d, id)
			if h and d.to then
				local at = h.parts[1].Position
				G.K.slash(at, G.K.v3(d.to), EDGE, 0.7, 0.18)
				X.sparks(G.lookAt(d, at, "steel", STEEL), at, 3)
				sound("blade.hit", at, 0.5, 0.9)
			end
			G.gone(d, id, 0.08)
		end
	end
	function edges.taken(d)
		for _, id in d.ids or {} do
			G.gone(d, id, 0.1)
		end
	end
	function edges.rise(d)
		for _, id in d.ids or {} do
			local h = of(d, id)
			if h then
				local from = h.parts[1].Position
				h.t, h.untilT = 0, os.clock() + 2.4
				h.step = function(x: any, _dt: number, t: number)
					lay(x.parts, CFrame.new(from + V(0, math.min(30, t * t * 14), 0)))
				end
			end
		end
	end

	local moves = {
		cut = function(d, I)
			local P = G.look(I)
			local k = d.k or 1
			local tilt = ({ 0.5, -0.5, 0.04 })[k]
			local side = V(-I.dir.Z, 0, I.dir.X)
			X.cut(P, I.at + I.dir * 7 + V(0, 1, 0), (side + V(0, tilt, 0)).Unit, I.radius * (0.55 + k * 0.14), 0.5 + k * 0.2, 0.26)
			if k == 3 then
				X.sparks(P, I.at + I.dir * I.radius, 5, { dir = I.dir, spread = 34 })
			end
		end,
		step = function(_d, I)
			local P = G.look(I)
			X.smear(P, I.at, I.to)
			X.cut(P, (I.at + I.to) / 2 + V(0, 1, 0), I.dir, (I.to - I.at).Magnitude / 2 + 2, 0.45, 0.24)
		end,
		mark = function(d, I, T)
			X.gather(G.look(I), I.at + V(0, 1, 0), d.time or 0.4, { R = I.radius })
			T.stand(d, "mark", T.edge(I, I.at, I.radius, d.time or 0.4), d.time or 0.4)
		end,
		shut = function(d, I, T)
			T.drop(d.n, "mark", 0.1)
			X.blow(G.look(I), I.at, 3, { R = I.radius * 0.8 })
		end,
		bow = function(_d, I)
			local P = G.look(I)
			X.ring(P, I.at, 6)
			X.ring(P, I.at, 5, { up = true, t0 = 0.08 })
		end,
		line = function(_d, I)
			local P = G.look(I)
			X.split(P, I.at + V(0, 1, 0), I.to + V(0, 1, 0))
		end,
		lattice = function(d, I)
			local P = G.look(I)
			for i = 2, #(d.path or {}) do
				local a, b = G.K.v3(d.path[i - 1]), G.K.v3(d.path[i])
				X.cut(P, (a + b) / 2 + V(0, 1, 0), (b - a).Unit, (b - a).Magnitude / 2 + 1, 0.4, 0.3, { t0 = i * 0.03 })
			end
		end,
	}
	local crown = {
		rise = function(d, I, T)
			X.dim(G.look(I), 0.7, d.time or 2)
			X.gather(G.look(I), I.at + V(0, 24, 0), d.time or 2, { R = 40, big = 1.8 })
			T.stand(d, "edge", T.edge(I, I.at, I.radius, d.time or 2), d.time or 2)
		end,
		fall = function(d, I, T)
			-- (steel out of the sky, denser for each blade that was standing)
			local P = G.look(I)
			X.skyRain(P, I.at, I.radius, math.floor((10 + (d.had or 0) * 3) * P.q))
			if d.k == 3 then
				T.drop(d.n, "edge", 0.2)
				X.blow(P, I.at, 6, { spikes = "blade" })
			end
		end,
		home = function(d, I)
			local P = G.look(I)
			local to = G.K.v3(d.to)
			for i = 1, math.floor((10 + (d.had or 0) * 2) * P.q) do
				local a = i * 2.399
				local r = I.radius * (0.4 + 0.6 * (i % 5) / 4)
				X.line(P, I.at + V(math.cos(a) * r, 1.5, math.sin(a) * r), to + V(0, 1, 0), 0.5, 0.1, 0.3)
			end
			X.core(P, to + V(0, 1, 0), 5)
		end,
	}

	local function form(_ch, root, tier)
		-- (whole swords fanned behind the back, like the spokes of a wheel half risen: the middle one
		-- longest, all of them out of one dark boss)
		local out, D = G.dresser(root)
		local n = ({ 3, 5, 7 })[tier]
		for i = 1, n do
			local off = i - (n + 1) / 2
			local long = 4.4 - math.abs(off) * 0.34
			local cf = CFrame.new(0, 0.5, 1) * CFrame.Angles(math.rad(-9), 0, off * math.rad(25))
			D.leaf(V(0.72, long, 0.16), cf * CFrame.new(0, 1.55 + long / 2, 0), STEEL, EDGE)
			D.add("rod", V(1.1, 0.18, 0.18), cf * CFrame.new(0, 1.5, 0), GRIP)
			D.add("rod", V(0.18, 0.8, 0.18), cf * CFrame.new(0, 1.05, 0), GRIP)
		end
		D.add("disc", V(1.7, 1.7, 0.2), CFrame.new(0, 0.5, 0.86), GRIP)
		D.add("disc", V(0.9, 0.9, 0.3), CFrame.new(0, 0.5, 0.88), EDGE)
		return out
	end
	return { world = edges, moves = moves, crown = crown, form = form, element = "physical", spikes = "blade" }
end
