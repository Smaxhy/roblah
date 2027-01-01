--[[
	THE WEAPON AND THE WINGS ARE ONE (BitLeveling, client, ORIGINAL; Hunter/ArchMonarch.MERGE). Whoever turns into the
	Arch Monarch with one of THE SYSTEM's six in hand (ArchArm on the character: its id) sees it come apart into its
	own stones. They go up behind the back, out through the six wings, and come home into the hand as something new:
	pale stone and deep violet where it was black, light only in its cracks and along its worn edges, and six small
	wings of its own. A small wing is lit when that element's big one is (ArchLit); the cracks carry the element that
	was used last (ArchHue), and once all six are lit, all six run through it. When the form ends it is stone again.

		Arms.on(ch, wait)     their form comes, and is there in `wait` seconds; none: it is on already
		Arms.off(ch)          it is over: stone again
		Arms.hit(ch, d)       a blow of it has landed: splinters of its own
		Arms.copy(ch, side?)  -> { move(cf, scale, clear), gone() }: it, as big as you like (the giant one)
		Arms.step(dt)         once a frame (it runs by itself while there is one)
		Arms.giant(ch, o)     a giant one comes down at o.at and is there in o.time seconds; false: not now. o.scale: how big;
		                      o.hang: how long of that it stands over them first; o.late: how long until it is seen
		Arms.aim(ch, at, time)   where the one that hangs comes down after all, and in how many seconds
		Arms.of(ch)           what is known of theirs (tests, pictures)

	Nothing is built by hand but the small wings: two wedges, a root and a line of light each, welded to the weapon's own
	pieces; so it is the same where no mesh may be built (Hunter/SolidKit). Everything else is the weapon's own parts
	with another color (client/KitDresser hands it on to what is drawn over them).
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local LifeSim = game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")
local Hunter = LifeSim:WaitForChild("Hunter")
local WeaponKit = require(Hunter:WaitForChild("WeaponKit")) :: any
local Data = require(Hunter:WaitForChild("ArchMonarch")) :: any

local V, CF = Vector3.new, CFrame.new
local A, rad = CFrame.Angles, math.rad
local rgb = Color3.fromRGB
local clamp, sin, cos, pi = math.clamp, math.sin, math.cos, math.pi
local Arms: any = {}
Arms.FLY = 0.72 -- (seconds after the wings burst open until it is whole in the hand)
Arms.RATE = { mine = 20, other = 8 } -- (colors a second)
Arms.FAR = 130 -- (studs from the camera: past it only the colors)

local KIND = Data.KINDS
local PALE, VIOLET, DEEP = rgb(226, 223, 240), rgb(86, 54, 146), rgb(54, 38, 92)
local REST = rgb(222, 212, 255) -- (the light of it before the first element)
-- what each color of the design is made of, and what becomes of it
local OF: { [string]: string } = {
	["32323e"] = "stone", ["14141b"] = "deep", ["1e1e26"] = "deep", ["9ca2b6"] = "edge", ["767a8c"] = "trim", ["a0a6b8"] = "cap",
	["2e283a"] = "grip", e2e8ff = "light", ["5e3e96"] = "violet", glow = "light", grip = "grip",
}
local NEW: { [string]: any } = {
	stone = { PALE, "SmoothPlastic", 0.02 }, trim = { VIOLET, "Metal", 0.05 }, cap = { rgb(120, 92, 180), "Metal", 0.08 }, grip = { DEEP, "SmoothPlastic", 0 },
	deep = { DEEP, "SmoothPlastic", 0 }, violet = { VIOLET, "SmoothPlastic", 0 }, edge = { nil, "Neon", 0 }, light = { nil, "Neon", 0 },
}
-- how much further apart its stones float (studs along the design, by the joint that carries them)
local APART: { [string]: { [string]: Vector3 } } = {
	bn_last_rule = { Core = V(0, 0.05, 0), Shards = V(0, 0.16, 0), Halo = V(0, 0.24, 0), Weight = V(0, 0.42, 0) },
	bn_shut_door = { Shards = V(0, -0.14, -0.1) }, bn_no_face = { Shards = V(0, 0.06, 0.1) },
	bn_broken_orbit = { Shards = V(0, 0.14, 0.03), Weight = V(0, -0.14, 0.03) }, bn_undo = { Shards = V(0, 0.16, 0), Weight = V(0, 0.1, 0), Tassel = V(0, 0.22, 0) },
}
-- THE SMALL WINGS: where each grows, in the design's own space (the tip +Y, the edge -Z): root, which way, how long
local function wing(k: number, side: number, at: Vector3, way: Vector3, long: number, lean: Vector3?): any
	return { k = k, side = side, at = at, way = way.Unit, long = long, lean = (lean or V(0, 1, 0)).Unit }
end
local WINGS: { [string]: { any } } = {}
do
	-- a greatsword: the guard is two wings of three
	WINGS.bn_last_rule = {}
	WINGS.bn_shut_door = {}
	WINGS.bn_broken_orbit = {}
	for i, e in { { 0.62, 0.95, 1.7 }, { 0.5, 0.46, 1.4 }, { 0.36, 0.02, 1.05 } } do
		for s = 0, 1 do
			local z = if s == 0 then -1 else 1
			table.insert(WINGS.bn_last_rule, wing(i + s * 3, 1, V(0, 0.55 + e[1] * 0.3, z * 0.42), V(0, e[2], z), e[3]))
		end
	end
	-- a tower shield: a wing opens on either side of it
	for i, e in { { 1.25, 0.85, 1.55 }, { 0.5, 0.42, 1.4 }, { -0.25, 0.08, 1.15 } } do
		for s = 0, 1 do
			local z = if s == 0 then -1 else 1
			table.insert(WINGS.bn_shut_door, wing(i + s * 3, 2, V(0.08, e[1], z * 0.86), V(0, e[2], z), e[3]))
		end
	end
	-- daggers: three along the back of each
	WINGS.bn_no_face = {}
	for side = 1, 2 do
		for i, e in { { 0.62, 0.62, 0.85 }, { 1.0, 0.95, 0.78 }, { 1.36, 1.5, 0.66 } } do
			table.insert(WINGS.bn_no_face, wing(i + (side - 1) * 3, side, V(0, e[1], 0.2), V(0, e[2], 1), e[3]))
		end
	end
	-- a longbow: three on either limb, swept back from where it shoots
	for i, e in { { 0.85, 0.35, 0.95 }, { 1.5, 0.7, 1.1 }, { 2.15, 1.2, 1.2 } } do
		for s = 0, 1 do
			local y = if s == 0 then 1 else -1
			table.insert(WINGS.bn_broken_orbit, wing(i + s * 3, 1, V(0, y * e[1], -0.36 + i * 0.1), V(0, y * e[2], -0.62), e[3], V(0, y, 0)))
		end
	end
	-- an orb: a crown of six round it. A bell: six over its shoulder
	WINGS.bn_bare_core, WINGS.bn_undo = {}, {}
	for k = 1, 6 do
		local a = (k - 0.5) / 6 * 2 * pi
		local out = V(cos(a), 0, sin(a))
		table.insert(WINGS.bn_bare_core, wing(k, 1, out * 0.86 + V(0, 0.16, 0), out + V(0, 0.95, 0), 0.95, V(0, 1, 0)))
		table.insert(WINGS.bn_undo, wing(k, 1, out * 0.5 + V(0, 0.62, 0), out + V(0, 0.55, 0), 0.85, V(0, 1, 0)))
	end
end
Arms.WINGS = WINGS

local function mine(ch: Model): boolean
	return Players.LocalPlayer ~= nil and ch == Players.LocalPlayer.Character
end
local function G(): any
	return (require(script.Parent) :: any)
end
local function hear(name: string, at: Vector3, share: number?)
	G().hear(name, at, share)
end
local function low(): boolean
	local g = G().kitOf()
	return g ~= nil and g.low()
end
local function hexOf(c: any): string
	return if type(c) == "table" then string.format("%02x%02x%02x", c[1], c[2], c[3]) else tostring(c)
end
local function material(name: string): Enum.Material
	return (Enum.Material :: any)[name]
end
local function smooth(k: number): number
	k = clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

-- ══ what they hold ══
-- { parts = { { p, role, color, mat, refl } }, sides = { [i] = { host, rel } }, joints = { { j, c0, by } }, trails, airs }
local function read(ch: Model, id: string): any?
	local d = WeaponKit.design(id)
	if not d then
		return nil
	end
	local got: any = { id = id, d = d, parts = {}, sides = {}, joints = {}, trails = {}, airs = {} }
	local hosts: { [number]: any } = {}
	for _, p in ch:GetDescendants() do
		if p:IsA("BasePart") then
			local role: string? = nil
			local tag, n = string.match(tostring(p:GetAttribute("KitPiece") or ""), ":(%u):(%d+)$")
			if tag then
				local m = d.meshes[tonumber(n) :: number]
				local side = tonumber(string.match(tostring(p:GetAttribute("MeshId")), "^Kit(%d)_")) or 1
				role = m and (OF[hexOf(m.colour)] or "trim") or nil
				if m and not m.pivot and (hosts[side] == nil or string.lower(m.piece) == "grip") then
					hosts[side] = { host = p, rel = CF(-m.at[1], -m.at[2], -m.at[3]) }
				end
			elseif p:GetAttribute("KitBlock") then
				role = OF[hexOf({ math.round(p.Color.R * 255), math.round(p.Color.G * 255), math.round(p.Color.B * 255) })] or (if p.Material == Enum.Material.Neon then "light" else "stone")
			end
			if role then
				table.insert(got.parts, { p = p, role = role, color = p.Color, mat = p.Material, refl = p.Reflectance })
			end
		elseif p:IsA("Motor6D") and string.sub(p.Name, -5) == "Float" then
			local name = string.sub(p.Name, 1, -6)
			local pv = d.pivots[name]
			if pv and p.Part0 and p.Part1 and p.Part1:GetAttribute("WeaponPivot") == name then
				table.insert(got.joints, { j = p, c0 = p.C0, by = (APART[id] or {})[name] })
				local hung = { host = p.Part0, rel = p.C0 * CF(-pv.at[1], -pv.at[2], -pv.at[3]), loose = true }
				if name == "Halo" and id == "bn_bare_core" then
					hung = { host = p.Part1, rel = CF(), loose = true } -- (the orb's own hoop carries them round)
				end
				if not hosts[1] or (name == "Halo" and hosts[1].loose) then
					hosts[1] = hung
				end
			end
		elseif p:IsA("Trail") and (p.Name == "WeaponTrail" or p.Name == "FormEdge") then
			table.insert(got.trails, { t = p, color = p.Color, life = p.Lifetime })
		elseif (p:IsA("ParticleEmitter") and string.sub(p.Name, 1, 6) == "Weapon") or (p:IsA("PointLight") and (p.Name == "WeaponLight" or p.Name == "FormEdgeLight")) then
			table.insert(got.airs, { e = p, color = (p :: any).Color })
		end
	end
	got.sides = hosts
	return if #got.parts > 0 then got else nil
end

-- ══ a small wing ══ (the tip ahead, -Z; its straight side down, -Y)
local function bare(p: BasePart, name: string)
	p.Name = name
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow, p.Anchored = false, false, false, true, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.LocalTransparencyModifier = 0
end
local function feather(w: any, full: boolean): any
	local L = w.long
	local h = 0.2 * L + 0.04
	local thick = 0.05 + 0.02 * L
	local list = {}
	local function put(class: string, size: Vector3, at: CFrame, role: string)
		local p = Instance.new(class) :: BasePart
		bare(p, "ArchFeather")
		p.Size = size
		table.insert(list, { p = p, at = at, role = role })
	end
	put("WedgePart", V(thick, h, L), CF(0, h / 2, -L / 2), "body")
	local long, slope = math.sqrt(h * h + L * L), math.atan2(h, L)
	put("Part", V(thick * 0.5, 0.035 + 0.012 * L, long), CF(0, h / 2 + 0.02, -L / 2) * A(-slope, 0, 0), "line")
	if full then
		put("WedgePart", V(thick * 0.8, h * 0.55, L * 0.6), CF(0, -h * 0.275, -L * 0.3) * A(0, 0, pi), "barb")
		put("WedgePart", V(thick * 1.7, h * 0.95, L * 0.34), CF(0, h * 0.475 - 0.02, -L * 0.17), "root")
	end
	return list
end
local function frameOf(w: any, open: number): CFrame
	-- (shut, it lies along the weapon; open, it stands out)
	local way = w.way * open + w.lean * (1 - open) * 1.001
	way = way.Unit
	local side = w.way:Cross(w.lean)
	side = if side.Magnitude > 0.05 then side.Unit else V(1, 0, 0)
	local up = side:Cross(way)
	return CFrame.fromMatrix(w.at, side, up.Unit, -way)
end

-- ══ one who holds one ══
local held: { [Model]: any } = {}
function Arms.of(ch: Model): any
	return held[ch]
end
local function strip(h: any)
	for _, f in h.wings or {} do
		for _, e in f.list do
			e.p:Destroy()
		end
	end
	h.wings = nil
end
local function grow(ch: Model, h: any)
	strip(h)
	local rows = WINGS[h.got.id]
	if not rows then
		return
	end
	local full = mine(ch) or not low()
	h.wings = {}
	for _, w in rows do
		local s = h.got.sides[w.side] or h.got.sides[1]
		if s and s.host.Parent then
			local f = { w = w, side = s, list = feather(w, full) }
			for _, e in f.list do
				local j = Instance.new("Weld")
				j.Name = "ArchFeatherWeld"
				j.Part0, j.Part1 = s.host, e.p
				j.Parent = e.p
				e.j = j
				e.p.Transparency = 1
				e.p.Parent = ch
			end
			table.insert(h.wings, f)
		end
	end
end
-- where everything of it is now: `open` of its small wings, `apart` of its stones
local function pose(h: any, t: number)
	for i, f in h.wings or {} do
		local k = clamp(h.open * 1.35 - 0.05 * i, 0, 1)
		local cf = f.side.rel * frameOf(f.w, k) * A(0.05 * sin(t * 1.7 + i * 0.9) * k, 0, 0)
		local hide = if k < 0.03 then 1 else 0
		for _, e in f.list do
			if f.hide ~= hide then
				e.p.Transparency = hide
			end
			e.j.C0 = cf * e.at
		end
		f.hide = hide
	end
	if h.spread ~= h.open then
		h.spread = h.open
		for _, j in h.got.joints do
			if j.by and j.j.Parent then
				j.j.C0 = j.c0 * CF(j.by * h.open)
			end
		end
	end
end
local function lightOf(h: any, i: number, t: number): Color3
	-- (all six: they run through it, one behind the other)
	if h.all then
		local x = (t * 0.55 + i * 0.37) % #KIND
		local a = math.floor(x)
		return Data.glow(KIND[a + 1]):Lerp(Data.glow(KIND[(a + 1) % #KIND + 1]), smooth(x - a))
	end
	return h.hue
end
-- its colors: `new` 0 (stone) .. 1 (one with the wings)
local function tint(h: any, t: number)
	local k = h.new
	for i, e in h.got.parts do
		local p = e.p
		if p.Parent then
			local n = NEW[e.role] or NEW.stone
			local lit = n[1] == nil
			local to = if lit then lightOf(h, i, t) else n[1]
			if e.role == "edge" then
				to = to:Lerp(PALE, 0.35)
			end
			p.Color = e.color:Lerp(to, k)
			local m = if k > 0.5 then material(n[2]) else e.mat
			if p.Material ~= m then
				p.Material = m
				p.Reflectance = if k > 0.5 then n[3] else e.refl
			end
		end
	end
	local lit = h.lit
	for _, f in h.wings or {} do
		local on = h.all or string.sub(lit, f.w.k, f.w.k) == "1"
		local own = Data.glow(KIND[f.w.k])
		for _, e in f.list do
			local p = e.p
			if e.role == "line" then
				p.Color = if on then own else REST:Lerp(VIOLET, 0.35)
				p.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
			elseif e.role == "root" then
				p.Color, p.Material = VIOLET, Enum.Material.Metal
			elseif e.role == "barb" then
				p.Color, p.Material = if on then VIOLET:Lerp(own, 0.45) else VIOLET, Enum.Material.SmoothPlastic
			else
				p.Color, p.Material = if on then PALE:Lerp(own, 0.22) else PALE, Enum.Material.SmoothPlastic
			end
		end
	end
	for i, e in h.got.trails do
		if e.t.Parent then
			if k > 0.5 then
				local c = lightOf(h, i * 2, t)
				e.t.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, PALE), ColorSequenceKeypoint.new(0.3, c), ColorSequenceKeypoint.new(1, VIOLET) })
				e.t.Lifetime = e.life * 1.5
			else
				e.t.Color, e.t.Lifetime = e.color, e.life
			end
		end
	end
	for i, e in h.got.airs do
		if e.e.Parent then
			local c = lightOf(h, i, t)
			e.e.Color = if k <= 0.5 then e.color elseif e.e:IsA("PointLight") then c else ColorSequence.new(c)
		end
	end
end

-- ══ a copy of it, as it is drawn ══
local AWAY = { WeldConstraint = true, Weld = true, Motor6D = true, Attachment = true, Trail = true, ParticleEmitter = true, PointLight = true, Beam = true }
local function drawn(ch: Model): { BasePart }
	local list = {}
	for _, p in ch:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.95 and p.LocalTransparencyModifier < 0.95 and (string.sub(p.Name, 1, 9) == "WeaponKit" or string.sub(p.Name, 1, 11) == "WeaponBlock" or p.Name == "Solid" or p.Name == "ArchFeather") then
			table.insert(list, p)
		end
	end
	return list
end
Arms.drawn = drawn
local function folder(): Instance
	local cam = Workspace.CurrentCamera
	local home = Arms.home
	if not home or not home.Parent then
		home = Instance.new("Folder")
		home.Name = "ArchArms"
		home.Parent = Workspace:FindFirstChild("LifeSimFx") or cam or Workspace
		Arms.home = home
	end
	return home
end
local function single(p: BasePart): BasePart
	local c = p:Clone()
	for _, x in c:GetChildren() do
		if AWAY[x.ClassName] or x:IsA("BasePart") then
			x:Destroy()
		end
	end
	c.Name = "ArchStone"
	c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow = true, false, false, false, false
	c.LocalTransparencyModifier = 0
	return c
end
local MAIN = { bn_shut_door = 2 } -- (of two different ones, the one it is known by: the shield)
local function nearest(h: any, at: Vector3): any
	local s = h.got.sides[1]
	for _, o in h.got.sides do
		if (o.host.Position - at).Magnitude < (s.host.Position - at).Magnitude then
			s = o
		end
	end
	return s
end
function Arms.copy(ch: Model, side: number?): any
	local h = held[ch]
	local s = h and (h.got.sides[side or MAIN[h.got.id] or 1] or h.got.sides[1])
	if not s or not s.host.Parent then
		return nil
	end
	local frame = s.host.CFrame * s.rel
	local parts: { any } = {}
	for _, p in drawn(ch) do
		-- (of two in two hands, the one that was asked for)
		if nearest(h, p.Position) == s then
			table.insert(parts, { src = p, at = frame:ToObjectSpace(p.CFrame), size = p.Size, tr = p.Transparency })
		end
	end
	table.sort(parts, function(a, b)
		return a.size.Magnitude > b.size.Magnitude
	end)
	local me: any = { n = 0 }
	local home = folder()
	for i = #parts, 1, -1 do
		local e = parts[i]
		if i > 46 then
			table.remove(parts, i)
		else
			e.p = single(e.src)
			me.n += 1
		end
	end
	-- (apart: how far its stones have flown from its middle, in its own studs)
	function me.move(cf: CFrame, scale: number?, clear: number?, apart: number?)
		local k, out = scale or 1, apart or 0
		for _, e in parts do
			if e.k ~= k then
				e.k = k
				e.p.Size = e.size * k
			end
			local at = e.at.Position
			if out > 0 then
				local off = at - me.mid
				at += (if off.Magnitude > 0.1 then off.Unit else V(0, 1, 0)) * out + V(0, 0, 0.6 * out * sin(e.size.X * 40))
			end
			e.p.CFrame = cf * (e.at.Rotation + at * k)
			e.p.Transparency = e.tr + (1 - e.tr) * clamp(clear or 0, 0, 1)
			if not e.p.Parent then
				e.p.Parent = home
			end
		end
	end
	-- (put by for the next time; and out again, in the colors it has by now)
	function me.rest()
		for _, e in parts do
			e.p.Parent = nil
		end
	end
	function me.wake()
		for _, e in parts do
			if e.src.Parent then
				e.p.Color, e.p.Material = e.src.Color, e.src.Material
			end
		end
	end
	function me.gone()
		for _, e in parts do
			e.p:Destroy()
		end
		table.clear(parts)
	end
	local lo, hi = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	for _, e in parts do
		lo, hi = lo:Min(e.at.Position - e.size / 2), hi:Max(e.at.Position + e.size / 2)
	end
	me.lo, me.hi, me.mid = lo, hi, (lo + hi) / 2
	return me
end

-- ══ it comes apart, and home ══
local function hide(h: any, ch: Model, on: boolean)
	-- (what is drawn: the camera's own fading works the same way, client/KitDresser)
	if on then
		h.away = {}
		for _, p in drawn(ch) do
			h.away[p] = true
			p.LocalTransparencyModifier = 1
		end
	elseif h.away then
		for p in h.away do
			if p.Parent then
				p.LocalTransparencyModifier = 0
			end
		end
		h.away = nil
	end
end
local function bow(a: Vector3, b: Vector3, c: Vector3, d: Vector3, k: number): Vector3
	-- (through b and c, without a corner)
	local k2, k3 = k * k, k * k * k
	return (b * 2 + (c - a) * k + (a * 2 - b * 5 + c * 4 - d) * k2 + (b * 3 - a - c * 3 + d) * k3) * 0.5
end
local function depart(ch: Model, h: any, wait: number)
	local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local torso = (ch:FindFirstChild("Torso") or ch:FindFirstChild("UpperTorso") or root) :: BasePart?
	local own = mine(ch)
	if not root or not torso then
		return
	end
	local stones: { any } = {}
	local list = drawn(ch)
	table.sort(list, function(a, b)
		return a.Size.Magnitude > b.Size.Magnitude
	end)
	for i, p in list do
		if i > (if own then 26 else 12) then
			break
		end
		local s = nearest(h, p.Position)
		table.insert(stones, { p = single(p), s = s, at = (s.host.CFrame * s.rel):ToObjectSpace(p.CFrame), from = p.Color, lit = p.Material == Enum.Material.Neon, k = (i - 1) % 6 + 1, turn = V(sin(i * 2.1), cos(i * 1.3), sin(i * 0.7)).Unit, late = (i % 5) * 0.035 })
	end
	hide(h, ch, true)
	-- (and crumbs, so that it is many: each a splinter of it)
	for i = 1, if own and not low() then 18 else 6 do
		local p = Instance.new("WedgePart")
		bare(p, "ArchStone")
		p.Anchored = true
		p.Size = V(0.1, 0.16 + (i % 4) * 0.07, 0.24 + (i % 3) * 0.1)
		p.Color, p.Material = rgb(50, 50, 62), Enum.Material.Slate
		local s = h.got.sides[i % math.max(1, #h.got.sides) + 1] or h.got.sides[1]
		table.insert(stones, { p = p, s = s, at = CF(0, 0.3 + (i % 9) * 0.28, 0) * A(i, i * 2, 0), from = p.Color, k = i % 6 + 1, turn = V(cos(i), sin(i * 1.9), cos(i * 0.6)).Unit, late = (i % 7) * 0.03, crumb = true })
	end
	h.stones = { list = stones, t = 0, wait = wait, time = wait + Arms.FLY, root = root, torso = torso, own = own }
	h.new, h.open = 0, 0
end
local function land(ch: Model, h: any)
	local S = h.stones
	h.stones = nil
	for _, e in S.list do
		e.p:Destroy()
	end
	hide(h, ch, false)
	h.new, h.openTo = 1, 1
	local s = h.got.sides[1]
	local at = if s and s.host.Parent then s.host.Position else S.root.Position
	hear("armHold", at, if S.own then 1 else 0.5)
	G().armHome(ch, S.own)
	Arms.hit(ch, { at = { at.X, at.Y, at.Z }, last = true, quiet = true })
end
local function fly(ch: Model, h: any, dt: number)
	local S = h.stones
	S.t += dt
	local t, wait = S.t, S.wait
	local back = S.torso.CFrame
	local home = folder()
	if not S.born and t >= wait then
		S.born = true
		hear("armColor", S.root.Position, if S.own then 1 else 0.5)
	end
	for i, e in S.list do
		local to = e.s.host.CFrame * e.s.rel * e.at
		local side = if e.k % 2 == 1 then -1 else 1
		local row = math.floor((e.k - 1) / 2) -- (the top pair, the middle, the low one)
		-- apart (round them, going up), to the root of its wing as it opens, out to its tip, and home
		local a = i * 2.4 + t * 1.5
		local off = (back * CF(cos(a) * (2.4 + (i % 3) * 0.5), 0.6 + (i % 5) * 0.55 + t * 0.7, sin(a) * 2.2 + 0.6)).Position
		local base = (back * CF(side * 0.8, 1.6 - row * 0.9, 1.5)).Position
		local tip = (back * CF(side * (7.4 - row * 1.1), 6.2 - row * 3.4, 2.6)).Position
		local t1, t2, t3 = wait * 0.42, wait, wait + Arms.FLY * 0.42
		local u = t - e.late
		local at: Vector3
		if u < t1 then
			at = to.Position:Lerp(off, smooth(u / t1))
		elseif u < t2 then
			at = bow(to.Position, off, base, tip, smooth((u - t1) / (t2 - t1)))
		elseif u < t3 then
			at = bow(off, base, tip, to.Position, (u - t2) / (t3 - t2))
		else
			local k = clamp((u - t3) / (S.time - t3 - e.late), 0, 1)
			at = bow(base, tip, to.Position, to.Position, k * k)
		end
		-- (turning while they are away; as they were when they are home)
		local away = smooth(u / (wait * 0.3)) * (1 - smooth((u - t3) / (S.time - t3 - 0.05)))
		local turn = CFrame.fromAxisAngle(e.turn, away * (1.1 + t * 2.2))
		e.p.CFrame = CF(at) * turn * to.Rotation
		-- (and the wing gives each its color)
		local k = smooth((u - t2) / (t3 - t2))
		local glow = Data.glow(KIND[e.k])
		e.p.Color = e.from:Lerp(if e.lit then glow else PALE:Lerp(glow, 0.45 * (1 - smooth((u - t3) / 0.25))), k)
		if e.crumb then
			e.p.Transparency = smooth((u - t3) / (S.time - t3))
			if k > 0.5 and e.p.Material ~= Enum.Material.Neon then
				e.p.Material = Enum.Material.Neon
			end
			if k > 0 then
				e.p.Color = e.from:Lerp(glow, k)
			end
		end
		if not e.p.Parent then
			e.p.Parent = home
		end
	end
	if t >= S.time then
		land(ch, h)
	end
end

-- ══ its own mark on whoever it strikes ══ three thin splinters across each other, and stone that flies (Arms.hit)
local splinters: { any }, marks: { any } = {}, {}
local LIFE = 0.3
local function fade(m: any, dt: number): boolean
	m.t += dt
	local k, big, face = m.t / LIFE, m.big, m.face
	if k >= 1 then
		for _, e in m.list do
			if #splinters < 40 then
				e.p.Parent = nil
				table.insert(splinters, e)
			else
				e.p:Destroy()
			end
		end
		return false
	end
	for i, e in m.list do
		if e.cut then
			-- (a line that opens from its middle and thins out)
			e.p.Size = V(0.06, math.max(0.02, 0.34 * big * (1 - k)), big * (1.6 + 4.4 * smooth(k * 3)))
			e.p.CFrame = face * A(0, 0, e.a) * CF(0, 0, 0.1 * i) * A(0, rad(90), 0)
			e.p.Transparency = smooth((k - 0.35) / 0.65)
		else
			local out = V(cos(e.a), 0.5 + 0.5 * sin(e.a * 1.7), 0)
			e.p.Size = V(0.08, 0.16, 0.34) * big
			e.p.CFrame = face * CF(out * (0.6 + 4.2 * k) * big - V(0, 3 * k * k, 0)) * A(e.a + 9 * k, e.a, 0)
			e.p.Transparency = smooth((k - 0.6) / 0.4)
		end
	end
	return true
end

-- ══ every frame ══
local running: any = nil
local falls: { any } = {} -- (the giant ones on their way: Arms.giant)
local function forget(ch: Model)
	local h = held[ch]
	held[ch] = nil
	if not h then
		return
	end
	if h.stones then
		for _, e in h.stones.list do
			e.p:Destroy()
		end
		h.stones = nil
	end
	hide(h, ch, false)
	for i = #falls, 1, -1 do
		if falls[i].ch == ch then
			table.remove(falls, i)
		end
	end
	if h.big then
		h.big.gone()
	end
	if h.bolt then
		h.bolt:Destroy()
	end
	strip(h)
end
Arms.forget = forget
local function gone(h: any): boolean
	local e = h.got.parts[1]
	return not e or e.p.Parent == nil or not (h.got.sides[1] and h.got.sides[1].host.Parent)
end
local function one(ch: Model, h: any, dt: number, now: number)
	local id = ch:GetAttribute("ArchArm")
	if h.going then
		-- (stone again, from the small wings in)
		h.open = math.max(0, h.open - dt / 0.3)
		h.new = math.max(0, h.new - dt / 0.55)
		pose(h, now)
		tint(h, now)
		if h.new <= 0 then
			forget(ch)
		end
		return
	end
	if gone(h) or (id ~= nil and id ~= h.got.id) then
		-- (another one in their hand, or the same one drawn anew: it is one with them at once)
		local got = if type(id) == "string" and ch:GetAttribute("WeaponBase") == id then read(ch, id) else nil
		if h.stones or not got then
			if h.stones then
				for _, e in h.stones.list do
					e.p:Destroy()
				end
				h.stones = nil
			end
			h.away = nil
		end
		if not got then
			strip(h)
			h.lost = true
			return
		end
		strip(h)
		if h.big then
			h.big.gone()
			h.big = nil
		end
		h.got, h.new, h.open, h.openTo, h.lost, h.spread = got, 1, 0, 1, false, nil
		grow(ch, h)
	elseif h.lost then
		return
	end
	if h.stones then
		fly(ch, h, dt)
		if h.stones then
			return
		end
	end
	local own = mine(ch)
	local want = if ch:GetAttribute("Sheathed") == true then 0.16 else h.openTo
	local was = h.open
	h.open += (want - h.open) * math.min(1, dt * (if want > h.open then 9 else 6))
	if math.abs(want - h.open) < 0.004 then
		h.open = want
	end
	h.at = (h.at or 0) + dt
	if h.open ~= was or h.at >= 1 / (if own then Arms.RATE.mine else Arms.RATE.other) then
		local lit = tostring(ch:GetAttribute("ArchLit") or "000000")
		local hue = ch:GetAttribute("ArchHue")
		local to = if type(hue) == "string" and Data.GLOW[hue] then Data.glow(hue) else REST
		h.hue = h.hue:Lerp(to, clamp(h.at * 7, 0, 1))
		h.lit, h.all = lit, lit == "111111"
		h.at = 0
		pose(h, now)
		tint(h, now)
	end
end
function Arms.step(dt: number)
	local now = os.clock()
	for ch, h in held do
		if not ch.Parent then
			forget(ch)
			continue
		end
		local ok, err = pcall(one, ch, h, dt, now)
		if not ok then
			warn("[ArchArms] " .. tostring(err))
			pcall(forget, ch)
		end
	end
	for i = #marks, 1, -1 do
		if not fade(marks[i], dt) then
			table.remove(marks, i)
		end
	end
	for i = #falls, 1, -1 do
		local ok, more = pcall(Arms.plunge, falls[i], dt)
		if not ok or not more then
			table.remove(falls, i)
		end
	end
	if next(held) == nil and #marks == 0 and #falls == 0 and running then
		running = nil
		RunService:UnbindFromRenderStep("ArchArms")
	end
end
local function run()
	if not running then
		running = true
		RunService:BindToRenderStep("ArchArms", Enum.RenderPriority.Character.Value + 51, Arms.step)
	end
end

function Arms.on(ch: Model, wait: number?)
	local id = ch:GetAttribute("ArchArm")
	if type(id) ~= "string" then
		return
	end
	local h = held[ch]
	if h then
		if not h.going then
			return
		end
		forget(ch)
	end
	local got = read(ch, id)
	if not got then
		return
	end
	h = { got = got, new = 1, open = 0, openTo = 1, hue = REST, lit = "000000", all = false }
	held[ch] = h
	grow(ch, h)
	local cam = Workspace.CurrentCamera
	local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local near = cam and root and (cam.CFrame.Position - root.Position).Magnitude < Arms.FAR
	if wait and near and root then
		depart(ch, h, wait)
		hear("armApart", root.Position, if mine(ch) then 1 else 0.5)
		if mine(ch) then
			G().still(wait)
		end
	end
	run()
end
function Arms.off(ch: Model)
	local h = held[ch]
	if not h or h.going then
		return
	end
	if h.stones then
		forget(ch)
		return
	end
	h.going = true
	local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		hear("armStone", root.Position, if mine(ch) then 1 else 0.5)
	end
end

-- ══ a giant one ══ it is there over them, comes down, stands in the ground a moment and falls to stones
-- (times: how much bigger; down: its tip first. A shield comes down on its lower edge with its face to you, a bow hangs
-- over them and looses)
local GIANT: { [string]: any } = {
	bn_last_rule = { 3.3, down = true, into = 0.9 }, bn_shut_door = { 3.6, into = 0.4 }, bn_no_face = { 4.6, down = true, into = 0.7 },
	bn_broken_orbit = { 3, loose = true }, bn_bare_core = { 4.6, down = true, into = 0.5 }, bn_undo = { 5.2, down = true, into = 0.3 },
}
Arms.GIANT = GIANT
local STAND, FALL = 0.3, 0.42
function Arms.plunge(g: any, dt: number): boolean
	g.t += dt
	if g.t < 0 then
		return g.ch.Parent ~= nil
	end
	local G0, big, t = g.row, g.big, g.t
	local k = g.row[1] * g.scale
	local hit = g.time
	-- (the light of it is the light of the one in the hand)
	if t >= (g.hue or 0) then
		g.hue = t + 0.12
		big.wake()
	end
	if t >= hit + STAND + FALL or not g.ch.Parent then
		big.rest()
		if g.bolt then
			g.bolt.Parent = nil
		end
		return false
	end
	local come = smooth(t / 0.16)
	local after = clamp((t - hit - STAND) / FALL, 0, 1)
	if G0.loose then
		-- (the bow over them, drawn; and what it looses)
		local at = g.at + V(0, 15 * g.scale, 0)
		big.move(CF(at) * g.face * A(rad(-90), 0, 0) * A(0, 0, rad(90)), k * (0.7 + 0.3 * come), math.max(1 - come, after), after * 0.5)
		local u = clamp((t - hit + 0.12) / 0.12, 0, 1)
		local p = g.bolt
		if u > 0 then
			local long = 13 * g.scale
			p.Size = V(0.5, 1.1, long) * (1 - 0.6 * after)
			p.CFrame = CFrame.lookAt(at:Lerp(g.at + V(0, long * 0.42, 0), u), g.at - V(0, 1, 0))
			p.Transparency = after
			p.Parent = folder()
		end
		return true
	end
	-- (its lowest point on the ground when it lands, and a little way into it)
	local foot = if G0.down then big.hi.Y else -big.lo.Y
	local low = (foot - G0.into) * k
	local from = math.max(0.1, g.hang)
	local u = clamp((t - from) / math.max(0.05, hit - from), 0, 1)
	local high = 30 * g.scale * (1 - u * u) + (if g.hang > 0 and t < from then 2 * smooth(t / from) else 2 * (1 - u) * (if g.hang > 0 then 1 else 0))
	-- (while it hangs there it turns once, slowly, and stands still before it falls)
	local lean = A(0, if g.hang > 0 then rad(75) * (1 - smooth(t / (from * 0.85))) else 0, 0) * A(0.1 * (1 - u), 0, 0.07)
	local cf = CF(g.at + V(0, low + high, 0)) * g.face * lean * (if G0.down then A(pi, 0, 0) else A(0, rad(90), 0))
	big.move(cf, k * (0.5 + 0.5 * come), math.max(1 - come, after * after), after * 1.3)
	return true
end
-- o: time (until it lands), scale (1: as the fourth blow calls it), at (the ground there)
function Arms.giant(ch: Model, o: any): boolean
	local h = held[ch]
	local row = h and GIANT[h.got.id]
	local cam = Workspace.CurrentCamera
	if not h or not row or h.stones or h.going or #falls >= 3 or not cam or (cam.CFrame.Position - o.at).Magnitude > Arms.FAR * 1.5 then
		return false
	end
	local scale = o.scale or 1
	for i, g in falls do
		if g.big == h.big then
			if g.scale >= scale then
				return false
			end
			table.remove(falls, i) -- (the bigger one takes its place)
			break
		end
	end
	h.big = h.big or Arms.copy(ch)
	if not h.big then
		return false
	end
	local off = cam.CFrame.Position - o.at
	local g = { ch = ch, big = h.big, row = row, at = o.at, t = -(o.late or 0), time = o.time or 0.45, hang = o.hang or 0, scale = scale, face = A(0, math.atan2(off.X, off.Z), 0), bolt = nil :: any }
	if row.loose then
		if not h.bolt then
			local p = Instance.new("WedgePart")
			bare(p, "ArchStone")
			p.Anchored, p.Material = true, Enum.Material.Neon
			h.bolt = p
		end
		h.bolt.Color, h.bolt.Parent = h.hue, nil
		g.bolt = h.bolt
	end
	table.insert(falls, g)
	run()
	return true
end

function Arms.aim(ch: Model, at: Vector3, time: number): boolean
	local h = held[ch]
	for _, g in falls do
		if h and g.big == h.big and g.hang > 0 then
			g.at, g.hang, g.time = at, math.max(0.1, g.t), math.max(0.1, g.t) + time
			return true
		end
	end
	return false
end

-- a blow of it has landed
function Arms.hit(ch: Model, d: any)
	local h = held[ch]
	if not h or type(d.at) ~= "table" then
		return
	end
	local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local cam = Workspace.CurrentCamera
	if not root or not cam or (cam.CFrame.Position - root.Position).Magnitude > Arms.FAR then
		return
	end
	local at = V(d.at[1], d.at[2] + 0.6, d.at[3])
	local to = at - root.Position
	at -= if to.Magnitude > 3 then to.Unit * 1.6 else V()
	local c = if Data.GLOW[d.kind] then Data.glow(d.kind) else REST
	local n = if mine(ch) and not low() then 3 else 2
	local big = if d.last then 1.5 else 1
	if not d.quiet then
		hear("armHit", at, (if mine(ch) then 1 else 0.45) * (if d.last then 1.25 else 0.8))
	end
	local face = CFrame.lookAt(at, cam.CFrame.Position)
	local list = {}
	local seed = os.clock() * 7
	for i = 1, n + 4 do
		local e = table.remove(splinters)
		if not e or not e.p then
			local p = Instance.new("WedgePart")
			bare(p, "ArchSplinter")
			p.Anchored = true
			e = { p = p }
		end
		local cut = i <= n
		e.cut, e.a = cut, seed + i * 2.1
		e.p.Color = if cut then c else PALE:Lerp(c, 0.3)
		e.p.Material = if cut then Enum.Material.Neon else Enum.Material.SmoothPlastic
		e.p.Parent = folder()
		table.insert(list, e)
	end
	table.insert(marks, { list = list, t = 0, n = n, big = big, face = face })
	run()
end
return Arms
