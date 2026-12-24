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
		m.destroy()
	NOTHING HERE IS A BLOCK AND NOTHING NEEDS A PICTURE: every edge is a line of light (a Beam with no
	texture, which Roblox always draws), and the ground inside is dark see-through discs and flat darts
	pointing where the blow goes, that light up as it comes. It is never thinned: a player needs it.
]]
local FloorMarks = {}
local V, F = Vector3.new, CFrame.new
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local pi, sin, cos, tan, max, min, clamp, ceil, rad = math.pi, math.sin, math.cos, math.tan, math.max, math.min, math.clamp, math.ceil, math.rad
local THIN = 0.08 -- (how thick a flat piece is)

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
	local color: Color3 = o.color or Color3.fromRGB(255, 64, 76) -- art: the danger colour of a floor mark whose monster gave none
	local heavy = o.heavy == true
	local folder = Instance.new("Folder")
	folder.Name = o.name or "Telegraph"
	local dir = spec.dir or V(0, 0, -1)
	local seat = F(spec.at) * CFrame.Angles(0, math.atan2(-dir.X, -dir.Z), 0) -- (its -Z is the way it goes)
	local anchor = piece({ Name = "Mark", Size = V(0.2, 0.2, 0.2), CFrame = seat, Transparency = 1 }, folder)

	-- ── lines of light ──
	local lines: { any } = {}
	local function strand(role: string, w: number, bent: boolean): any
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a.Parent, b.Parent = anchor, anchor
		beam.Name = role
		beam.Attachment0, beam.Attachment1 = a, b
		beam.FaceCamera = true
		beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, 1, 2
		beam.Segments = if bent then 12 else 1
		beam.Width0, beam.Width1 = w, w
		beam.Color = ColorSequence.new(color:Lerp(WHITE, 0.25))
		beam.Parent = anchor
		local l = { beam = beam, a = a, b = b, role = role, base = if role == "Rim" then 0.05 else 0.25, t = -1 }
		table.insert(lines, l)
		return l
	end
	local function rod(role: string, w: number): (Vector3, Vector3) -> ()
		local l = strand(role, w, false)
		return function(p0: Vector3, p1: Vector3)
			l.a.Position, l.b.Position = p0, p1
		end
	end
	-- part of a circle round the middle, from angle t0 to t1 (0 is the way it goes)
	local function bow(role: string, w: number, t0: number, t1: number): (number) -> ()
		local n = max(1, ceil((t1 - t0) / (pi / 2) - 0.01))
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
		end
	end

	-- ── flat pieces on the floor ──
	local flats: { any } = {}
	local function flat(role: string, shape: Enum.PartType, lift: number): any
		local dark = role == "Outline"
		local base = if dark then (if heavy then 0.38 else 0.5) else (if heavy then 0.34 else 0.42)
		local p = piece({ Name = role, Shape = shape, Size = V(THIN, 0.1, 0.1), CFrame = seat, Color = if dark then color:Lerp(BLACK, 0.72) else color, Transparency = base }, folder)
		local f = { part = p, role = role, base = base, lift = lift, lit = nil }
		table.insert(flats, f)
		return f
	end
	local function disc(role: string, lift: number): (number) -> ()
		local f = flat(role, Enum.PartType.Cylinder, lift)
		f.part.CFrame = seat * F(0, lift, 0) * CFrame.Angles(0, 0, pi / 2)
		return function(r: number)
			f.part.Size = V(THIN, max(0.1, r * 2), max(0.1, r * 2))
		end
	end
	-- a flat dart: its point at `tip`, its foot `half` wide each way at `foot` (both on the floor, in the
	-- mark's own frame). Two flat wedges, back to back
	local function dart(role: string, lift: number): (Vector3, Vector3, number) -> { any }
		local l, r = flat(role, Enum.PartType.Wedge, lift), flat(role, Enum.PartType.Wedge, lift)
		return function(foot: Vector3, tip: Vector3, half: number)
			local way = tip - foot
			local len = max(0.1, way.Magnitude)
			local back = -way.Unit
			local mid = (foot + tip) / 2 + V(0, lift, 0)
			for i, f in { l, r } do
				local side = V(0, 1, 0):Cross(back) * (if i == 1 then 1 else -1)
				-- (a wedge thins toward its front, along its bottom edge: that edge is the dart's middle line)
				f.part.Size = V(THIN, max(0.05, half), len)
				f.part.CFrame = seat * CFrame.fromMatrix(mid + side * half / 2, side:Cross(back), side, back)
			end
			return { l, r }
		end
	end

	local wide = if heavy then 0.5 else 0.32
	local m: any = { folder = folder, anchor = anchor, kind = kind }
	local grow: (number) -> ()
	if kind == "lane" then
		local len, half = max(1, spec.length or 20), max(0.25, (spec.width or 4) / 2)
		for _, side in { -1, 1 } do
			rod("Rim", wide)(V(side * half, 0, 0), V(side * half, 0, -len))
		end
		rod("Rim", wide)(V(-half, 0, -len), V(half, 0, -len))
		local front = rod("Front", wide * 1.6)
		local n = clamp(math.floor(len / max(1.5, half * 1.5) + 0.5), 2, 8)
		local step = len / n
		local lit = {}
		for i = 1, n do
			local foot, tip = V(0, 0, -(i - 1) * step - step * 0.08), V(0, 0, -i * step + step * 0.08)
			dart("Outline", 0)(foot, tip, half * 0.92)
			lit[i] = { set = dart("Fill", 0.05), foot = foot, tip = tip }
		end
		grow = function(p: number)
			front(V(-half, 0.06, -len * p), V(half, 0.06, -len * p))
			for i, d in lit do
				local k = clamp(p * n - (i - 1), 0.02, 1)
				d.set(d.foot, d.foot:Lerp(d.tip, k), half * 0.92 * k)
			end
		end
	elseif kind == "cone" then
		local len = max(1, spec.length or 12)
		local all = rad(clamp(spec.angle or 60, 10, 340))
		for _, side in { -1, 1 } do
			rod("Rim", wide)(V(0, 0, 0), V(sin(side * all / 2), 0, -cos(all / 2)) * len)
		end
		bow("Rim", wide, -all / 2, all / 2)(len)
		local front = bow("Front", wide * 1.6, -all / 2, all / 2)
		-- (the ground inside: slices with their points at whoever strikes)
		local n = max(2, ceil(math.deg(all) / 34))
		local step = all / n
		local lit = {}
		for i = 1, n do
			local a = -all / 2 + step * (i - 0.5)
			local out = V(sin(a), 0, -cos(a))
			dart("Outline", 0)(out * len * cos(step / 2), V(0, 0, 0), len * sin(step / 2))
			lit[i] = { set = dart("Fill", 0.05), out = out }
		end
		grow = function(p: number)
			local l = max(0.2, len * p)
			front(l)
			for _, d in lit do
				d.set(d.out * l * cos(step / 2), V(0, 0, 0), l * sin(step / 2) * 0.92)
			end
		end
	elseif kind == "ring" then
		local outer = max(2, spec.radius or 14)
		local inner = clamp(spec.inner or outer * 0.6, 0.3, outer - 0.5)
		bow("Rim", wide, 0, 2 * pi)(outer)
		bow("Rim", wide * 0.7, 0, 2 * pi)(inner)
		local front = bow("Front", wide * 1.6, 0, 2 * pi)
		-- (teeth from the safe middle outward)
		local n = clamp(ceil(outer * 1.1), 12, 22)
		local half = inner * tan(pi / n) * 0.94
		local broad = max(half, (inner + outer) / 2 * tan(pi / n) * 0.8)
		local lit = {}
		for i = 1, n do
			local a = i / n * 2 * pi
			local out = V(sin(a), 0, -cos(a))
			dart("Outline", 0)(out * inner, out * outer, broad)
			lit[i] = { set = dart("Fill", 0.05), out = out }
		end
		grow = function(p: number)
			local r = inner + (outer - inner) * p
			front(r)
			for _, d in lit do
				d.set(d.out * inner, d.out * max(inner + 0.2, r), broad * (0.4 + 0.6 * p))
			end
		end
	else
		local r = max(0.5, spec.radius or 6)
		disc("Outline", 0)(r)
		bow("Rim", wide, 0, 2 * pi)(r)
		local fill, front = disc("Fill", 0.05), bow("Front", wide * 1.6, 0, 2 * pi)
		grow = function(p: number)
			local s = max(0.15, r * p)
			fill(s)
			front(s)
		end
	end
	local gone, bright, hot = 0, 1, 0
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
		grow(clamp(p, 0, 1))
	end
	m.beat = function(k: number, white: number)
		bright = clamp(k, 0, 1)
		light()
		if math.abs(white - hot) > 0.06 then
			hot = white
			local c = ColorSequence.new(color:Lerp(WHITE, clamp(white, 0, 1)))
			for _, l in lines do
				l.beam.Color = c
			end
		end
	end
	m.fade = function(a: number)
		gone = clamp(a, 0, 1)
		light()
		for _, f in flats do
			f.part.Transparency = f.base + (1 - f.base) * gone
		end
	end
	m.land = function(hit: boolean?)
		grow(1)
		for _, f in flats do
			if f.role == "Fill" then
				f.part.Color = color:Lerp(WHITE, if hit then 0.55 else 0.3)
				f.base = if hit then 0.25 else 0.45
				f.part.Transparency = f.base
			end
		end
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
