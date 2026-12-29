--[[
	THE NIGHT CARNIVAL'S WEAPONS AT WORK (BitLeveling, client): the drawings of what server/HunterLive/CarnivalGear
	does, one function for each `how`, given to client/GearFx beside client/GearFxMore's (its ON, EL and SOUND).
	K: GearFx's own helpers.
]]
local V = Vector3.new
local UP = V(0, 1, 0)
local F, A = CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local pi, sin, cos = math.pi, math.sin, math.cos
local PLASTIC = Enum.Material.SmoothPlastic

return function(ON: any, EL: any, SOUND: any, K: any)
	local v3, bodyOf, flat, ring, ease = K.v3, K.bodyOf, K.flat, K.ring, K.ease
	local X: any = nil
	local bind = K.bind
	K.bind = function(x: any, fx: any)
		X = x
		bind(x, fx)
	end
	local function few(P: any, low: number, full: number): number
		return if P.low then low else full
	end
	local function onFloor(P: any, at: Vector3, up: number?): Vector3
		return V(at.X, P.floor + (up or 0.05), at.Z)
	end
	local RED, PAPER = rgb(232, 72, 66), rgb(255, 232, 196)
	local EYE, IRIS = rgb(140, 255, 255), rgb(120, 76, 160)
	local DUST, SKIN = rgb(226, 190, 140), rgb(255, 228, 183)
	local MINT, WAX = rgb(96, 226, 200), rgb(255, 176, 92)
	local TAGS = { rgb(255, 170, 84), rgb(226, 110, 168) }

	-- a scrap of a ticket, tumbling away
	local function scrap(P: any, at: Vector3, way: Vector3, i: number, life: number)
		X.part(P, nil, { Name = "Scrap", Size = V(0.62, 0.04, 0.36), CFrame = F(at), Color = if i % 2 == 0 then RED else PAPER, Material = PLASTIC }, life, function(p, u)
			local t = u * life
			p.CFrame = F(at + way * (1 - (1 - u) ^ 2) - UP * t * t * 4) * A(t * 9 + i, i * 2.1 + t * 5, t * 7)
			p.Transparency = math.clamp((u - 0.7) / 0.3, 0, 1)
		end)
	end

	-- (a jagged red line in the air: it opens, it hangs, it shuts)
	EL.seam = "none"
	ON.seam = function(d, P, from)
		local to = v3(d.to)
		local way = to - from
		local n = few(P, 5, 9)
		local pts = {}
		for i = 0, n do
			local k = i / n
			pts[i + 1] = from + way * k + UP * ((if i % 2 == 0 then 0.55 else -0.55) * sin(k * pi) + 0.3 + (k - 0.5) * 1.6)
		end
		for i = 1, n do
			local fat = 0.75 * sin((i - 0.5) / n * pi) + 0.12
			X.line(P, pts[i], pts[i + 1], fat, fat, 0.5, { t0 = i * 0.012, grow = true, linger = true, color = RED, color1 = RED, bright = 2 })
			X.line(P, pts[i], pts[i + 1], fat * 0.3, fat * 0.3, 0.5, { t0 = i * 0.012, grow = true, linger = true, color = PAPER, color1 = PAPER, bright = 3 })
		end
		for i = 1, few(P, 2, 6) do
			scrap(P, from + way * (i / 7), ring(i, 6) * 1.8 + UP * 1.6, i, 0.7)
		end
		X.later(0.45, function()
			for i = 1, n do
				local m = from + way * ((i - 0.5) / n) + UP * 0.3
				X.line(P, m + UP * 1.5, m - UP * 1.5, 0.5, 0.04, 0.2, { t0 = math.abs(i - n / 2) * 0.012, grow = true, color = RED, color1 = PAPER, bright = 4 })
			end
			X.cut(P, from + way * 0.5 + UP * 0.3, way.Unit, way.Magnitude * 0.55, 0.45, 0.24, {})
		end)
	end
	SOUND.seam = { { "blade.draw", 0.3, 1.5 }, { "blade.hit", 0.35, 1.35, 0.45 } }

	-- (an eye opens over the fork, and looks)
	EL.eyeopen = "void"
	ON.eyeopen = function(d, P, from)
		local to = v3(d.to)
		local way = flat(to - from)
		local side = way:Cross(UP)
		local c = from + way * 2.4 + UP * 1.4
		-- its two lids, each a bow, apart from each other as it opens
		local n = few(P, 5, 9)
		for _, k in { -1, 1 } do
			for i = 1, n do
				local a, b = (i - 1) / n * pi, i / n * pi
				local f = function(x: number): Vector3
					return c + side * cos(x) * 1.9 + UP * k * sin(x) * 1.05
				end
				X.line(P, f(a), f(b), 0.24, 0.24, 0.55, { t0 = 0.02 + math.abs(i - n / 2) * 0.012, grow = true, linger = true, color = IRIS, color1 = IRIS, bright = 3 })
			end
		end
		X.core(P, c, 1.1, { rays = 0.9 })
		X.later(0.16, function()
			X.part(P, Enum.PartType.Ball, { Name = "Eye", Size = V(1, 1, 1), CFrame = F(c), Color = EYE, Material = Enum.Material.Neon }, 0.42, function(p, u)
				local s = 1.15 * math.min(1, u * 6) * (1 - math.max(0, u - 0.7) * 3.2)
				p.Size = V(1, 1, 1) * math.max(0.05, s)
			end)
			-- (and what it looks at: a straight look, wide at its far end)
			X.line(P, c, to + UP * 0.6, 0.5, 2.4, 0.34, { t0 = 0.04, grow = true, color = EYE, color1 = EYE, tr = 0.2, bright = 3 })
			X.line(P, c, to + UP * 0.6, 0.2, 0.7, 0.34, { t0 = 0.04, grow = true, color = PAPER, color1 = EYE, bright = 5 })
			for i = 1, few(P, 2, 5) do
				local g = onFloor(P, from:Lerp(to, i / 5))
				X.line(P, g - side * 2.6, g + side * 2.6, 0.05, 0.05, 0.4, { t0 = 0.05 + i * 0.03, grow = true, bend = way * 1.2, color = IRIS, color1 = EYE, bright = 3 })
			end
		end)
	end
	SOUND.eyeopen = { { "void.reverse", 0.3, 1.45 }, { "holy.chime", 0.3, 0.85, 0.18 } }

	-- (two rings of dust off a drum's two skins)
	EL.twoskins = "earth"
	ON.twoskins = function(d, P, at)
		local r = tonumber(d.radius) or 8
		local g = onFloor(P, at, 0.1)
		for k = 0, 1 do
			X.later(0.12 + 0.36 * k, function()
				-- the skin itself, struck: a disc that jumps
				X.part(P, Enum.PartType.Cylinder, { Name = "Skin", Size = V(0.16, 4, 4), CFrame = F(g) * A(0, 0, pi / 2), Color = SKIN, Material = PLASTIC }, 0.3, function(p, u)
					local w = 3.2 + 3.4 * ease(u)
					p.Size = V(0.16, w, w)
					p.CFrame = F(g + UP * (0.15 + 0.7 * sin(u * pi))) * A(0, 0, pi / 2)
					p.Transparency = 0.15 + 0.85 * u
				end)
				X.ring(P, g, r * 0.62, { up = false })
				X.ring(P, g, r, { t0 = 0.05 })
				X.dust(P, g, r * 0.7, { n = few(P, 4, 9) })
				for i = 1, few(P, 5, 12) do
					local w = ring(i, 12, k * 0.26)
					X.line(P, g + w * r * 0.3, g + w * r * 0.98 + UP * 0.3, 0.7, 0.04, 0.34, { t0 = i % 3 * 0.02, grow = true, bend = UP * 1.6, color = DUST, color1 = SKIN, bright = 2 })
				end
			end)
		end
	end
	SOUND.twoskins = { { "ab.boom", 0.42, 1.25, 0.12 }, { "ab.boom", 0.42, 0.95, 0.48 } }

	-- (an arrow's shadow: it runs along the floor, two ways)
	EL.threepaths = "wind"
	ON.threepaths = function(d, P, at)
		local from = v3(d.from)
		local way = flat(at - from)
		local list = { at + way * 7 }
		for _, e in d.ends or {} do
			table.insert(list, v3(e))
		end
		for i, to in list do
			local a, b = onFloor(P, at, 0.12), onFloor(P, to, 0.12)
			local off = (b - a):Cross(UP)
			off = if off.Magnitude > 0.1 then off.Unit * (if i % 2 == 0 then 1.4 else -1.4) else V(0, 0, 0)
			local function f(t: number): Vector3
				local k = math.clamp(t / 0.3, 0, 1)
				return a:Lerp(b, k) + off * sin(k * pi) + UP * (if i == 1 then 0 else k * k * 1.6)
			end
			X.tail(P, f, 0.34, { w = 0.9, lag = 0.2, color = rgb(38, 66, 84), color1 = MINT, tr = 0.1, bright = 1 })
			X.tail(P, f, 0.34, { w = 0.3, lag = 0.12, color = MINT, color1 = PAPER, bright = 5 })
			-- (a tine at the head of each)
			X.part(P, Enum.PartType.Wedge, { Name = "Tine", Size = V(0.14, 0.5, 1.5), CFrame = F(a), Color = PAPER, Material = PLASTIC }, 0.34, function(p, u)
				local t = u * 0.34
				local now, was = f(t), f(math.max(0, t - 0.03))
				p.CFrame = CFrame.lookAt(now, now + (if (now - was).Magnitude > 1e-3 then (now - was).Unit else way)) * A(0, pi, 0)
			end)
			if i > 1 then
				X.later(0.3, function()
					X.core(P, to, 0.9, { rays = 0.6 })
					X.sparks(P, to, 2, { n = few(P, 3, 6) })
				end)
			end
		end
	end
	SOUND.threepaths = { { "ab.whoosh", 0.28, 1.5 }, { "thrust.hit", 0.32, 1.35, 0.3 } }

	-- (three pipes, three breaths, each a step higher)
	EL.threepipes = "wind"
	ON.threepipes = function(d, P, from)
		local at = v3(d.at)
		local way = flat(at - from)
		local side = way:Cross(UP)
		for i = 1, 3 do
			local mouth = from + way * 1.9 + side * (i - 2) * 0.7 + UP * 0.7
			X.later(0.14 * i - 0.1, function()
				for j = 0, few(P, 1, 3) do
					local c = mouth:Lerp(at, j / 4)
					local r = 0.5 + j * 0.42
					-- a round breath, ring behind ring
					local n = few(P, 6, 10)
					for q = 1, n do
						local a, b = q / n * pi * 2, (q + 1) / n * pi * 2
						X.line(P, c + (side * cos(a) + UP * sin(a)) * r, c + (side * cos(b) + UP * sin(b)) * r, 0.2, 0.2, 0.2, { t0 = j * 0.025, linger = false, color = if i == 2 then WAX else MINT, color1 = PAPER, bright = 3 })
					end
				end
				X.line(P, mouth, at, 0.9, 0.3, 0.16, { grow = true, color = MINT, color1 = PAPER, tr = 0.25, bright = 3 })
			end)
			X.later(0.14 * i, function()
				X.core(P, at + side * (i - 2) * 0.8, 0.9, { rays = 0.6 })
				X.dust(P, at, 2.4, { n = few(P, 2, 5) })
			end)
		end
	end
	SOUND.threepipes = { { "bell.chime", 0.28, 0.8, 0.04 }, { "bell.chime", 0.28, 1.0, 0.18 }, { "bell.chime", 0.3, 1.26, 0.32 } }

	-- (a paper tag that hangs in the air on its string)
	local function tag(P: any, f: (number) -> Vector3, life: number, i: number)
		X.part(P, nil, { Name = "Tag", Size = V(0.72, 1.05, 0.08), CFrame = F(f(0)), Color = TAGS[i], Material = PLASTIC }, life, function(p, u)
			local t = u * life
			local at, was = f(t), f(math.max(0, t - 0.03))
			local fast = (at - was).Magnitude > 0.05
			p.CFrame = F(at) * A(if fast then t * 26 else 0.1, t * (if fast then 9 else 1.6) + i, 0.2 * sin(t * 5 + i))
			p.Transparency = math.clamp((u - 0.92) / 0.08, 0, 1)
		end)
	end
	local out: { [any]: any } = {}
	EL.tags = "fire"
	ON.tags = function(d, P, from)
		local to, mid = v3(d.to), v3(d.at)
		local life = tonumber(d.left) or 9
		local rec = { on = true }
		out[d.player] = rec
		for i, home in { from, to } do
			local function f(t: number): Vector3
				local k = ease(math.clamp(t / 0.3, 0, 1))
				return mid:Lerp(home, k) + UP * (1.2 * sin(k * pi) + 0.8 + 0.15 * sin(t * 3 + i))
			end
			-- (laid a second at a time: called back, they're gone at once)
			for s = 0, math.floor(life) - 1 do
				X.later(s, function()
					if rec.on then
						tag(P, function(t)
							return f(s + t)
						end, 1.04, i)
						local g = onFloor(P, home)
						X.line(P, g - V(0.9, 0, 0), g + V(0.9, 0, 0), 0.07, 0.07, 1, { linger = true, color = TAGS[i], tr = 0.35, bright = 2 })
					end
				end)
			end
		end
		-- the sweep they mark: an arc from the one to the other
		local n = few(P, 6, 12)
		local c = mid
		for i = 1, n do
			local function g(k: number): Vector3
				return onFloor(P, from:Lerp(to, k) + (from:Lerp(to, 0.5) - c) * sin(k * pi) * 0.8, 0.12)
			end
			X.line(P, g((i - 1) / n), g(i / n), 0.32, 0.32, 0.6, { t0 = i * 0.015, grow = true, linger = true, color = WAX, color1 = PAPER, bright = 3 })
		end
	end
	SOUND.tags = { { "ab.whoosh", 0.24, 1.55 } }
	EL.tagsBack = "fire"
	ON.tagsBack = function(d, P, at)
		if out[d.player] then
			out[d.player].on = false
			out[d.player] = nil
		end
		local _, root = bodyOf(d.player)
		local me = if root then root.Position else at
		for i, e in d.ends or {} do
			local from = v3(e) + UP * 0.8
			local side = flat(me - from):Cross(UP) * (if i == 1 then 1 else -1)
			local function f(t: number): Vector3
				local k = math.clamp(t / 0.3, 0, 1)
				return from:Lerp(me, k * (0.4 + 0.6 * k)) + side * 1.5 * sin(k * pi)
			end
			tag(P, f, 0.32, i)
			X.tail(P, f, 0.32, { w = 1.3, lag = 0.2, color = TAGS[i], color1 = WAX, bright = 3 })
			X.tail(P, f, 0.32, { w = 0.45, lag = 0.12, color = PAPER, color1 = TAGS[i], bright = 6 })
			X.cut(P, from:Lerp(me, 0.4), flat(me - from), 3, 0.5, 0.26, {})
		end
		X.later(0.3, function()
			X.sparks(P, me + UP, 2.4, { n = few(P, 4, 8) })
		end)
	end
	SOUND.tagsBack = { { "ab.whoosh.big", 0.35, 1.3 }, { "blade.hit", 0.34, 1.2, 0.22 } }
end
