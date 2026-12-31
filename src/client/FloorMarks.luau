--[[
	WHERE A BLOW WILL LAND, MARKED ON THE FLOOR (BitLeveling, client). One look for all of them: the
	dungeon's own marks (client/CombatWorld) and the city's monsters' (client/MonsterAnim).
		local m = FloorMarks.new(kind, spec, parent, { color, heavy })
			kind "circle"  { at, radius }
			     "lane"    { at, dir, length, width }
			     "cone"    { at, dir, length, angle (degrees, all of it) }
			     "ring"    { at, radius, inner }
		m.grow(p)            0..1: how far the blow has come
		m.beat(k, white)     its edge: k 0..1 bright, `white` 0..1 whiter
		m.fade(a)            a 0 (all there) .. 1 (gone)
		m.land(hit)          the last moment: it flashes
		m.move(at)           with the ground it lies on
		m.destroy()
	NOTHING HERE IS A BLOCK AND NOTHING NEEDS A PICTURE: all of it is strokes of light (Beams with no
	texture, which Roblox always draws). Its edge is a bright line with a dark one along its inside, exactly where
	the blow reaches; the ground inside is strokes that lie there dark and light up, one after another,
	as the front of the blow passes over them: hoops in a circle, arrowheads down a lane, arcs out along
	a cone, teeth out of the safe middle of a ring (which is blue: get in there). They cover rather than add, so they read on a pale
	floor as on a dark one.
	It is never thinned: a player needs it, on every device.
]]
local FloorMarks = {}
local V, F = Vector3.new, CFrame.new
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local SAFE = Color3.fromRGB(96, 176, 255) -- art: where a ring doesn't land
local EMBER = Color3.fromRGB(255, 196, 96) -- art: a warm warning just before it lands
local pi, sin, cos, tan, max, min, clamp, ceil, rad = math.pi, math.sin, math.cos, math.tan, math.max, math.min, math.clamp, math.ceil, math.rad

local function piece(props: any, parent: Instance): any
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

function FloorMarks.new(kind: string, spec: any, parent: Instance?, o: any?): any
	o = o or {}
	local color: Color3 = o.color or Color3.fromRGB(255, 64, 76) -- art: the warning on the floor
	local heavy = o.heavy == true
	-- (as it comes it gets hotter: a warm one goes to the yellow of a flame, never to white. White rings all over the
	-- floor said nothing, and a player couldn't tell a warning from a move of their own)
	local hotter = if color.R > color.B + 0.12 then EMBER else WHITE
	local folder = Instance.new("Folder")
	folder.Name = o.name or "Telegraph"
	local dir = spec.dir or V(0, 0, -1)
	local seat = F(spec.at) * CFrame.Angles(0, math.atan2(-dir.X, -dir.Z), 0) -- (its -Z is the way it goes)
	local anchor = piece({ Name = "Mark", Size = V(0.2, 0.2, 0.2), CFrame = seat, Transparency = 1 }, folder)

	-- ── strokes ──
	-- Rim: the edge. Shade: the dark line inside it. Front: how far it has come. Fill: the ground inside, dark
	-- until the front has passed. Safe: the middle of a ring, where nothing lands (blue, and it stays so)
	local deep = color:Lerp(BLACK, 0.72)
	local lines: { any } = {}
	local BASE = { Rim = 0, Front = 0.1, Shade = 0.15, Fill = 0.45, Safe = 0.12 }
	local function strand(role: string, w: number, bent: boolean): any
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a.Parent, b.Parent = anchor, anchor
		local dark = role == "Shade" or role == "Fill"
		beam.Name = role
		beam.Attachment0, beam.Attachment1 = a, b
		beam.FaceCamera = true
		beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, if dark then 0 else 0.35, if dark then 1 else 1.25 -- (2 burned every color out to white or pale yellow)
		beam.Segments = if not bent then 1 elseif role == "Fill" then 9 else 12
		beam.Width0, beam.Width1 = w, w
		-- (it turns to face you, so its lower half would be in the floor: it is drawn that much nearer to you)
		beam.ZOffset = w * 0.65 + (if role == "Rim" then 0.32 elseif role == "Front" then 0.2 else 0)
		beam.Color = ColorSequence.new(if dark then deep elseif role == "Safe" then SAFE else color:Lerp(hotter, 0.1))
		beam.Parent = anchor
		local l = { beam = beam, a = a, b = b, role = role, base = BASE[role], t = -1, lit = false }
		table.insert(lines, l)
		return l
	end
	local function rod(role: string, w: number): ((Vector3, Vector3) -> (), any)
		local l = strand(role, w, false)
		return function(p0: Vector3, p1: Vector3)
			l.a.Position, l.b.Position = p0, p1
		end, l
	end
	-- part of a circle round the middle, from angle t0 to t1 (0 is the way it goes)
	local function bow(role: string, w: number, t0: number, t1: number): ((number) -> (), { any })
		-- (the edge in quarters, which is a true circle; what lies inside it in thirds)
		local n = max(1, ceil((t1 - t0) / (if role == "Fill" then pi * 2 / 3 else pi / 2) - 0.01))
		local step = (t1 - t0) / n
		local list = {}
		for i = 1, n do
			list[i] = strand(role, w, true)
		end
		local bend = 4 / 3 * tan(step / 4)
		return function(r: number)
			for i, l in list do
				local a, b = t0 + step * (i - 1), t0 + step * i
				l.a.CFrame = CFrame.fromMatrix(V(sin(a), 0, -cos(a)) * r, V(cos(a), 0, sin(a)), V(0, 1, 0))
				l.b.CFrame = CFrame.fromMatrix(V(sin(b), 0, -cos(b)) * r, V(cos(b), 0, sin(b)), V(0, 1, 0))
				l.beam.CurveSize0, l.beam.CurveSize1 = r * bend, r * bend
			end
		end, list
	end
	-- (the edge, and a dark line close along its inner side: a pale floor needs it)
	local wide = if heavy then 0.48 else 0.34
	local under = wide * 0.85
	local step = (wide + under) / 2
	local function edgeRod(p0: Vector3, p1: Vector3, inward: Vector3)
		rod("Shade", under)(p0 + inward * step, p1 + inward * step)
		rod("Rim", wide)(p0, p1)
	end
	local function edgeBow(t0: number, t1: number, r: number, inward: number)
		bow("Shade", under, t0, t1)(max(0.1, r + inward * step))
		bow("Rim", wide, t0, t1)(r)
	end
	-- the strokes inside: { at = how far the blow has come when it passes, list }
	local fills: { any } = {}
	local function within(at: number, list: { any })
		table.insert(fills, { at = at, list = list })
	end
	local function tone(l: any, lit: boolean, white: number?, base: number?)
		l.lit = lit
		l.base = base or (if lit then 0.1 else BASE.Fill)
		l.beam.LightEmission, l.beam.Brightness = if lit then 0.25 else 0, if lit then 1.2 else 1
		l.beam.Color = ColorSequence.new(if lit then color:Lerp(hotter, white or 0.1) else deep)
	end

	local m: any = { folder = folder, anchor = anchor, kind = kind }
	local grow: (number) -> ()
	if kind == "lane" then
		local len, half = max(1, spec.length or 20), max(0.25, (spec.width or 4) / 2)
		for _, side in { -1, 1 } do
			edgeRod(V(side * half, 0, 0), V(side * half, 0, -len), V(-side, 0, 0))
		end
		edgeRod(V(-half, 0, -len), V(half, 0, -len), V(0, 0, 1))
		local front = rod("Front", min(1, wide * 1.6, half * 2 / 6.4))
		-- (arrowheads down the middle of it, their points the way it goes)
		local deepness = min(half * 0.8, len * 0.4)
		local n = clamp(math.floor(len / 2.1), 2, 11)
		-- (never so thick that a leg of one reads as a block)
		local w = min(clamp(len / n * 0.42, 0.4, 0.95), V(half * 0.9, 0, deepness).Magnitude / 6.4)
		for i = 1, n do
			local tip = deepness + (len - deepness) * (i - 0.4) / n
			local pair = {}
			for j, side in { -1, 1 } do
				local set, l = rod("Fill", w)
				set(V(side * half * 0.9, 0, -(tip - deepness)), V(0, 0, -tip))
				pair[j] = l
			end
			within(tip / len, pair)
		end
		grow = function(p: number)
			front(V(-half, 0.04, -len * p), V(half, 0.04, -len * p))
		end
	elseif kind == "cone" then
		local len = max(1, spec.length or 12)
		local all = rad(clamp(spec.angle or 60, 10, 340))
		for _, side in { -1, 1 } do
			edgeRod(V(0, 0, 0), V(sin(side * all / 2), 0, -cos(all / 2)) * len, V(-side * cos(all / 2), 0, -sin(all / 2)))
		end
		edgeBow(-all / 2, all / 2, len, -1)
		local front = bow("Front", min(1, wide * 1.6), -all / 2, all / 2)
		-- (arcs that go out from whoever strikes)
		local n = clamp(math.floor(len / 2.1), 2, 9)
		local w = clamp(len / n * 0.42, 0.4, 0.95)
		for i = 1, n do
			local at = i / (n + 0.6)
			local r = len * at
			local set, list = bow("Fill", w, -all / 2 * 0.95, all / 2 * 0.95)
			set(r)
			within(at, list)
		end
		grow = function(p: number)
			front(max(0.2, len * p))
		end
	elseif kind == "ring" then
		local outer = max(2, spec.radius or 14)
		local inner = clamp(spec.inner or outer * 0.6, 0.3, outer - 0.5)
		local band = outer - inner
		m.hole = inner
		edgeBow(0, 2 * pi, outer, -1)
		edgeBow(0, 2 * pi, inner, 1)
		-- (the middle is the place to be, and says so: a blue ring in there, and four arrowheads into it. A red net over
		-- half a hall with a gap in it read as danger all over)
		if inner >= 4 then
			bow("Safe", wide, 0, 2 * pi)(inner - wide - under - 0.5)
			local big = clamp(inner * 0.16, 0.7, 2.2)
			for i = 1, 4 do
				local a = i / 4 * 2 * pi + pi / 4
				local out, across = V(sin(a), 0, -cos(a)), V(cos(a), 0, sin(a))
				for _, side in { -1, 1 } do
					rod("Safe", wide * 0.8)(out * (inner * 0.52 + big) + across * side * big, out * inner * 0.52)
				end
			end
		end
		local front = bow("Front", min(1, wide * 1.6), 0, 2 * pi)
		local hoops = clamp(math.floor(band / 1.9), 0, 6)
		for i = 1, hoops do
			local at = i / (hoops + 0.7)
			local set, list = bow("Fill", clamp(band * 0.12, 0.35, 0.8), 0, 2 * pi)
			set(inner + band * at)
			within(at, list)
		end
		-- (teeth from the safe middle outward)
		local teeth = {}
		local n = clamp(ceil(outer * 0.9), 10, 18)
		for i = 1, n do
			local a = i / n * 2 * pi
			local set, l = rod("Fill", clamp(band * 0.24, 0.5, 0.98))
			l.beam.Width1 = 0.3
			tone(l, true)
			teeth[i] = { set = set, out = V(sin(a), 0, -cos(a)) }
		end
		grow = function(p: number)
			local r = inner + band * p
			front(r)
			for _, d in teeth do
				d.set(d.out * inner, d.out * max(inner + 0.1, r))
			end
		end
	else
		local r = max(0.5, spec.radius or 6)
		edgeBow(0, 2 * pi, r, -1)
		local front = bow("Front", min(1, wide * 1.6), 0, 2 * pi)
		local n = clamp(math.floor(r / 1.9), 1, 8)
		local w = clamp(r / n * 0.44, 0.35, 0.95)
		for i = 1, n do
			local at = i / (n + 0.7)
			local set, list = bow("Fill", w, 0, 2 * pi)
			set(r * at)
			within(at, list)
		end
		grow = function(p: number)
			front(max(0.15, r * p))
		end
	end
	local gone, bright, hot, over = 0, 1, 0, false
	local function light()
		for _, l in lines do
			local t = 1 - (1 - l.base) * (1 - gone) * (if l.role == "Rim" then bright else 1)
			if math.abs(t - l.t) > 0.02 or (t >= 1 and l.t < 1) then
				l.t = t
				l.beam.Transparency = NumberSequence.new(clamp(t, 0, 1))
			end
		end
	end
	m.grow = function(p: number)
		p = clamp(p, 0, 1)
		grow(p)
		local new = false
		for _, f in fills do
			local lit = p >= f.at
			if (f.lit == true) ~= lit and not over then
				f.lit, new = lit, true
				for _, l in f.list do
					tone(l, lit)
				end
			end
		end
		if new then
			light()
		end
	end
	m.beat = function(k: number, white: number) -- (white: how hot, 0 to 1)
		bright = clamp(k, 0, 1)
		light()
		if math.abs(white - hot) > 0.06 then
			hot = white
			-- (never quite white: on a pale floor it would be gone)
			local c = ColorSequence.new(color:Lerp(hotter, clamp(white, 0, 1) * 0.8))
			for _, l in lines do
				if l.role == "Rim" or l.role == "Front" then
					l.beam.Color = c
				end
			end
		end
	end
	m.fade = function(a: number)
		gone = clamp(a, 0, 1)
		light()
	end
	m.land = function(hit: boolean?)
		m.grow(1)
		over = true
		for _, l in lines do
			if l.role == "Fill" then
				tone(l, true, if hit then 0.6 else 0.3, if hit then 0 else 0.3)
			end
		end
		light()
	end
	-- (the ground it lies on moves: all of its strokes hang on one point)
	m.move = function(at: Vector3)
		anchor.CFrame = F(at) * seat.Rotation
	end
	m.destroy = function()
		folder:Destroy()
	end
	light()
	m.grow(0)
	folder.Parent = parent
	return m
end

return FloorMarks
