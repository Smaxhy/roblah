--[[
	WHAT HAPPENS TO THE CITY (BitLeveling, client), seen from the street, with people in it:

		CityScenes.opens(P, S, d, api)     a Gate tears open: three people in the road, a hair of light over
		                                   them, one face as it opens, and they run past the lens
		CityScenes.crown(P, S, d, api)     the old crowns come: the sky over the plaza parts and a crown of
		                                   black iron comes down out of it
		CityScenes.duel(P, S, d, api)      the count-in of a duel: past your own shoulder to the other, their
		                                   face, yours, and the ground between you
	Each writes the plan (shots, cues, P.tick) and returns true; false when it can't be staged here (then
	client/Cinematics films it the plain way). Nobody real is moved: people here are the scene's own, and in
	a duel both of you are doubles, the real ones only not drawn while it runs.
]]
local CityScenes = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rad, sin, cos, pi, max, min = math.rad, math.sin, math.cos, math.pi, math.max, math.min
local rgb = Color3.fromRGB
local M = Enum.Material
local WHITE = Color3.new(1, 1, 1)
local BLUE, RED, GOLD, IRON = rgb(120, 180, 255), rgb(255, 70, 60), rgb(255, 196, 104), rgb(44, 40, 54)

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end
local function smooth(k: number): number
	return k * k * (3 - 2 * k)
end
local function v3(t: any): Vector3?
	if typeof(t) == "Vector3" then
		return t
	end
	return if type(t) == "table" and tonumber(t[1]) and tonumber(t[2]) and tonumber(t[3]) then V(t[1], t[2], t[3]) else nil
end
local function level(v: Vector3): Vector3?
	local q = V(v.X, 0, v.Z)
	return if q.Magnitude > 0.05 then q.Unit else nil
end

-- the scene's own things: blocks, lights, effects, people; all of it goes with P's folder
local function kit(P: any, S: any, api: any, hue: Color3, element: string?): any
	local Actors, Pieces = client("Actors"), client("FxPieces")
	if not (Actors and S.folder) then
		return nil
	end
	local ignore = table.clone(S.ignore or {})
	P.ignore = ignore
	local K: any = { ignore = ignore, ticks = {}, cast = {}, Actors = Actors }
	local look: any = nil
	K.look = function(at: Vector3, floor: number)
		if Pieces then
			local ok, l = pcall(Pieces.look, { at = at, dir = V(0, 0, -1), hue = hue, me = true, tier = 5, floor = floor, element = element or "arcane" })
			look = if ok then l else nil
			K.low = look ~= nil and look.low == true
		end
	end
	K.fx = function(name: string, ...)
		api.call("SceneSfx", "fx", name, ...)
		if look and Pieces then
			local ok, why = pcall(Pieces[name], look, ...)
			if not ok then
				warn("[CityScenes] " .. name .. ": " .. tostring(why))
			end
		end
	end
	K.room = function(from: Vector3, way: Vector3, most: number): number
		return api.probe(from, way, most, ignore)
	end
	-- the way out from `from` with room for a lens: as near to `want` as the street allows
	K.way = function(from: Vector3, want: Vector3, most: number): (Vector3, number)
		local best, got, free = want, -math.huge, 0
		for _, turn in { 0, 20, -20, 40, -40, 65, -65, 90, -90, 125, -125, 180 } do
			local w = A(0, rad(turn), 0):VectorToWorldSpace(want)
			local r = min(K.room(from, w, most), most)
			local mark = r - math.abs(turn) * 0.03
			if mark > got + 0.5 then
				best, got, free = w, mark, r
			end
		end
		return best, free
	end
	K.part = function(size: Vector3, cf: CFrame, color: Color3, material: any, clear: number?, class: string?): BasePart
		local p = Instance.new(class or "Part") :: any
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Name = "Set"
		p.Size, p.CFrame, p.Color, p.Material, p.Transparency = size, cf, color, material, clear or 0
		p.Parent = S.folder
		if material == M.Neon then
			-- (light, never a lit block: client/FxShipped lays a Beam along it, which follows the part)
			pcall(function()
				(require((script.Parent :: any).FxShipped) :: any).wear(p, false, "rod", true)
			end)
		end
		return p
	end
	K.light = function(at: Vector3, color: Color3, bright: number, range: number): any
		local holder = K.part(V(0.2, 0.2, 0.2), F(at), color, M.SmoothPlastic, 1)
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range, l.Shadows = color, bright, range, false
		l.Parent = holder
		return l
	end
	K.every = function(f)
		table.insert(K.ticks, f)
	end
	K.over = function(t0: number, t1: number, f: (number) -> ())
		local done = false
		K.every(function(t: number)
			if t >= t0 and not done then
				local k = clamp01((t - t0) / max(1e-3, t1 - t0))
				f(k)
				done = k >= 1
			end
		end)
	end
	-- these bodies aren't drawn (they stand where they stand: the lens may be in one of them) until
	-- the function it gives back is called; the scene's end calls it too
	K.unseen = function(bodies: { any }): () -> ()
		local was: { [BasePart]: number } = {}
		local lit, ties, over = {}, {}, false
		local function set(q: any, to: number)
			q.LocalTransparencyModifier = to
		end
		local function take(q: any)
			if q:IsA("BasePart") then
				if was[q] == nil then
					local ok, n = pcall(function()
						return if q:GetAttribute("KitHidden") then 0 else q.LocalTransparencyModifier
					end)
					was[q] = if ok then n or 0 else 0
					pcall(set, q, 1)
				end
			elseif (q:IsA("ParticleEmitter") or q:IsA("Light") or q:IsA("Beam") or q:IsA("Trail")) and q.Enabled then
				-- (and what burns on them: an aura with nobody in it is a ghost)
				table.insert(lit, q)
				q.Enabled = false
			end
		end
		for _, body in bodies do
			for _, q in body:GetDescendants() do
				take(q)
			end
			-- (a boss is still being dressed when his film begins: what he puts on in it is hidden too, or he stands there twice)
			pcall(function()
				table.insert(ties, body.DescendantAdded:Connect(take))
			end)
		end
		K.every(function()
			-- (Roblox's own camera writes it too: said again every frame)
			if not over then
				for q in was do
					pcall(set, q, 1)
				end
			end
		end)
		local function show()
			if not over then
				over = true
				for _, tie in ties do
					tie:Disconnect()
				end
				for q, n in was do
					-- (a block that wears a model stays hidden under it: client/KitDresser)
					pcall(set, q, if q:GetAttribute("KitHidden") then 1 else n)
				end
				for _, q in lit do
					pcall(function()
						(q :: any).Enabled = true
					end)
				end
			end
		end
		P.cleanup = P.cleanup or {}
		table.insert(P.cleanup, show)
		return show
	end
	-- somebody from the street: a face and clothes of their own (Hunter/Looks)
	K.person = function(seed: string, at: Vector3, face: Vector3): any
		local dress = nil
		pcall(function()
			local shared = game:GetService("ReplicatedStorage"):FindFirstChild("LifeSim")
			local Looks = require((shared :: any).Hunter.Looks) :: any
			dress = (Looks.forPerson(seed, nil, { civilian = true, crowd = true, mixed = true }))
		end)
		local ok, a = pcall(Actors.person, S.folder, { name = seed, look = dress, civilian = true })
		if not (ok and a and a.root) then
			return nil
		end
		a:place(CFrame.lookAt(at, at + face))
		table.insert(K.cast, a)
		return a
	end
	P.tick = function(t: number, dt: number)
		for _, a in K.cast do
			if not a.dead then
				a:step(dt)
			end
		end
		for _, f in K.ticks do
			f(t, dt)
		end
	end
	return K
end

-- ── A GATE TEARS OPEN ────────────────────────────────────────────────
CityScenes.OPENS = 4.3
local RIP = 1.95 -- (when it opens)
function CityScenes.opens(P: any, S: any, d: any, api: any): boolean
	local red = d.red == true
	local hue = if red then RED else BLUE
	local K = kit(P, S, api, hue, if red then "fire" else "arcane")
	if not K then
		return false
	end
	local at = v3(d.at) or (S.me + S.facing * 40)
	local floor = api.groundY(at + UP * 3, K.ignore)
	at = V(at.X, floor, at.Z)
	local g = api.gateNear and api.gateNear(at) or nil
	local size = (g and g.size) or (8 + d.rank * 3)
	local core = if g and g.core then g.core.CFrame.Position else at + UP * (size / 2 + 1.5)
	K.look(core, floor)
	local out, free = K.way(at + UP * 3, level(S.me - at) or -S.facing, 40)
	if free < 20 then
		return false
	end
	local side = out:Cross(UP).Unit
	local r = min(size * 0.5 + 5, free - 17)
	local show = K.unseen({ S.char }) -- (you: seen at the end of it, from behind)
	-- three of them, in the road, about their own business
	local where = { at + out * (r + 3.4) - side * 2.6, at + out * (r + 4) + side * 0.9, at + out * r + side * 5.4 }
	local a, b, c = K.person("gate:ana", where[1], side), K.person("gate:ben", where[2], -side), K.person("gate:cho", where[3] + side * 5, -side)
	if not (a and b and c) then
		return false
	end
	a:snap("ease")
	b:snap("relax")
	a:mood("smile")
	b:mood("calm")
	c:walk(where[3], 0.95, {})
	-- (it isn't there yet: held shut until it rips)
	if g and g.vfx then
		pcall(function()
			g.vfx.scale = 0.001
			g.vfx.opening = { t = -RIP, d = 0.7 }
		end)
	end

	-- 1. from the road, behind them: a hair of light over their heads, and the street goes to it
	local lens = at + out * min(r + 14.5, free - 1.5) + side * 0.6 + UP * 2.1
	P:shot(1.3, api.MOVES.dolly(lens, lens - out * 2.6 + UP * 0.2, at + out * (r + 3) + UP * 4.2, core - UP * size * 0.12), { ease = "smooth", fov = { 56, 60 } })
	local hair = K.part(V(0.12, 0.2, 0.12), F(core), hue:Lerp(WHITE, 0.55), M.Neon, 0.05)
	local glow = K.light(core, hue, 0, size * 2.6)
	K.over(0.25, RIP, function(k)
		local h = size * (0.12 + 0.8 * smooth(k))
		hair.Size = V(0.1 + 0.16 * k, h, 0.1 + 0.16 * k)
		hair.CFrame = F(core) * A(0, 0, sin(k * 31) * 0.02)
		glow.Brightness = 3.2 * k * (0.8 + 0.2 * sin(k * 60))
	end)
	P:at(0.2, function()
		api.sound("void.suck", core, { volume = 0.7, pitch = 0.8 })
	end)
	-- (what lies in the road lifts and goes to it: leaves, tickets, a page)
	local n = if K.low then 8 else 20
	local TINT = { rgb(214, 208, 190), rgb(176, 132, 74), rgb(150, 98, 58), rgb(228, 226, 220) }
	for i = 1, n do
		local q = i * 2.399
		local from = at + V(cos(q), 0, sin(q)) * (3.5 + (i * 7 % 11)) + out * (r * 0.4) + UP * 0.06
		local leaf = K.part(V(0.34 + i % 3 * 0.12, 0.03, 0.24 + i % 2 * 0.14), F(from) * A(0, q, 0), TINT[i % 4 + 1], M.SmoothPlastic)
		leaf.Name = "Leaf"
		local t0 = 0.35 + (i % 7) * 0.12
		K.over(t0, t0 + 1.35, function(k)
			local e = k * k
			local spin = q + e * 7
			local ring = V(cos(spin), 0, sin(spin)) * (1 - e) * 2.2
			leaf.CFrame = F(from:Lerp(core, e) + ring + UP * sin(k * pi) * 2) * A(k * 9 + i, k * 7, q)
			leaf.Transparency = if k > 0.94 then 1 else 0
		end)
	end
	P:at(0.55, function()
		a:look(core)
		a:mood("surprised")
	end)
	P:at(0.72, function()
		b:face(at, 7)
		b:look(core)
		b:pose("wonder", 7)
	end)
	P:at(0.9, function()
		c:face(at, 6)
		c:look(core)
		c:pose("wonder", 6)
		a:face(at, 6)
	end)

	-- 2. one face, and what it sees is on it
	local bHead = where[2] + UP * 4.55
	P:shot(0.65, api.MOVES.dolly(bHead - out * 3.5 + side * 1.5 - UP * 0.5, bHead - out * 2.9 + side * 1.1 - UP * 0.3, bHead, bHead + UP * 0.06), { ease = "smooth", fov = { 46, 40 }, dof = { at = bHead, radius = 3, far = 0.6 } })
	local onFace = K.light(where[2] - out * 5 + UP * 6.5, hue:Lerp(WHITE, 0.35), 0, 15)
	K.over(1.2, RIP, function(k)
		onFace.Brightness = 0.4 + 1.3 * k * k
	end)
	P:at(1.5, function()
		b:mood("afraid")
	end)

	-- 3. it opens
	P:at(RIP, function()
		hair.Transparency = 1
		onFace.Brightness = 0
		api.flash(if red then rgb(255, 210, 200) else rgb(222, 236, 255), 0.7, 0.28)
		if g and g.vfx then
			pcall(g.vfx.surge, g.vfx, 2.4)
		end
		api.call("CombatFx", "shake", 0.9)
		K.fx("ring", at + UP * 0.1, size * 1.5)
		K.fx("ring", core, size * 0.9, { up = true, t0 = 0.05 })
		K.fx("shockwall", at, size * 0.85)
		K.fx("dust", at, size * 0.9, { n = 14 })
		K.fx("sparks", core, size * 0.6, { n = 24, dir = out, spread = 75 })
		api.sound("gate.open", core, { rank = d.rank })
		for i, who in { a, b, c } do
			who:pose("flinch", 22)
			who:mood("shout")
			who:look(nil)
		end
	end)
	K.over(RIP, RIP + 0.9, function(k)
		glow.Brightness = 6 - 3.4 * k
	end)
	local low = at + out * min(r + 12, free - 2) - side * 2.2 + UP * 0.85
	P:shot(1.35, api.MOVES.dolly(low, low + out * 0.8 + UP * 0.25, core - UP * size * 0.05, core), { ease = "out", fov = { 74, 68 }, roll = { -4, -1 } })
	P:at(RIP + 0.3, function()
		-- (away from it, on both sides of the lens)
		for i, who in { a, b, c } do
			local s = ({ -9.5, 6.5, 11 })[i]
			local to = at + out * min(r + 22, free + 6) + side * s
			who:walk(to, (to - where[i]).Magnitude / (15 + i), { run = true })
			who:mood("afraid")
		end
		api.sound("city.panic", at + out * 12 + UP * 3, { duration = 4 })
	end)
	P:at(RIP + 0.2, function()
		api.card(P.words)
	end)

	-- 4. up, till you see how big it is against the street
	-- (from behind you, if you can see it from where you stand: your own camera takes over from there)
	local mine = level(S.me - at)
	local far = V(S.me.X - at.X, 0, S.me.Z - at.Z).Magnitude
	local eyes = S.me + UP * 2.5
	if mine and far > size * 0.5 + 6 and far < 80 and K.room(eyes, core - eyes, far) > far - size * 0.5 - 2 then
		local back = min(10.5, K.room(eyes, mine, 12) - 1)
		if back > 4 then
			local off = mine:Cross(UP).Unit * 2.2
			local e4 = S.me + mine * back + off + UP * 3.4
			P:shot(1, api.MOVES.dolly(e4 - mine * 3 - UP * 3.6, e4, core, core - UP * size * 0.1), { ease = "out", fov = { 60, 66 }, focus = eyes })
			P.handBack = { face = at }
			mine = nil :: any
		end
	else
		mine = V(0, 0, 0)
	end
	if mine then
		local roof = at + out * min(free - 2, size * 1.1 + 13) + side * 2 + UP * (size * 0.95 + 5)
		P:shot(1, api.MOVES.dolly(low + UP * 2.2 + out * 1.4, roof, core, core - UP * 1), { ease = "inOut", fov = { 66, 62 } })
	end
	P:at(3.3, show)
	P.grade = function(t: number)
		local k = clamp01((t - RIP) / 0.15) * (1 - clamp01((t - 3.5) / 0.8))
		return { sat = -0.12 + 0.22 * k, con = 0.08 + 0.1 * k, tint = WHITE:Lerp(hue:Lerp(WHITE, 0.72), 0.35 + 0.5 * k) }
	end
	return true
end

-- ── THE OLD CROWNS ──────────────────────────────────────────────────
CityScenes.CROWN = 4.6
function CityScenes.crown(P: any, S: any, d: any, api: any): boolean
	local K = kit(P, S, api, GOLD, "holy")
	if not K then
		return false
	end
	local at = v3(d.at) or S.me
	local floor = api.groundY(at + UP * 3, K.ignore)
	at = V(at.X, floor, at.Z)
	K.look(at + UP * 50, floor)
	local out, free = K.way(at + UP * 3, level(S.me - at) or -S.facing, 60)
	local side = out:Cross(UP).Unit
	local HIGH, R = 58, 26
	local top = at + UP * (HIGH + 30)
	-- (their sky: the city keeps it while they are here, server/HunterLive/CrownSiege)
	local WL = client("WorldLight")
	pcall(function()
		local shared = game:GetService("ReplicatedStorage"):FindFirstChild("LifeSim")
		local Moods = require((shared :: any).Hunter.WorldMoods) :: any
		WL.scene(nil, Moods.outdoor("city", 18.6, nil, "siege"))
	end)
	P.cleanup = P.cleanup or {}
	table.insert(P.cleanup, function()
		if WL then
			pcall(WL.scene, nil)
		end
	end)
	local show = K.unseen({ S.char })
	-- the hole in the sky: a dark round water with a burning edge; broken cloud turning round it
	local hole = K.part(V(0.6, 2, 2), F(top) * A(0, 0, pi / 2), rgb(6, 4, 12), M.SmoothPlastic, 0, "Part")
	hole.Shape = Enum.PartType.Cylinder
	local n = if K.low then 14 else 26
	local rim, cloud = {}, {}
	for i = 1, n do
		rim[i] = K.part(V(1, 0.5, 0.5), F(top), GOLD:Lerp(WHITE, 0.25), M.Neon)
	end
	-- (its edge burns, and the cloud is smoke: lit blocks and grey wedges this size are lit blocks and grey wedges)
	local Lit, Pieces = client("FxShipped"), client("FxPieces")
	for _, q in rim do
		if Lit then
			Lit.wear(q)
		end
	end
	for i = 1, n do
		local tint = rgb(34, 30, 48):Lerp(rgb(92, 74, 70), i % 5 / 6)
		cloud[i] = K.part(V(1, 1, 1), F(top), tint, M.SmoothPlastic, if Pieces then 1 else 0.1, "WedgePart")
		if Pieces then
			Pieces.fog({ low = K.low }, cloud[i], tint, 10, { thick = 0.8, rate = 5 })
		end
	end
	K.every(function(t: number)
		local k = smooth(clamp01((t - 0.25) / 1.1))
		local r = max(0.6, R * 1.35 * k)
		hole.Size = V(0.6, r * 2, r * 2)
		for i, q in rim do
			local a = i / n * 2 * pi + t * 0.35
			q.Size = V(0.7 + 0.5 * (i % 3), 0.5, 2 * pi * r / n * 0.86)
			q.CFrame = F(top - UP * 0.4) * A(0, a, 0) * F(r, 0, 0)
		end
		for i, q in cloud do
			local a = i / n * 2 * pi - t * 0.18 + (i % 3) * 0.1
			local far = r + 5 + (i * 5 % 9)
			q.Size = V(3 + i % 4, 4 + (i % 3) * 3, 9 + (i % 5) * 3)
			q.CFrame = F(top + UP * (1.5 + i % 4 * 1.4)) * A(0, a, 0) * F(far, 0, 0) * A(rad(80), rad(i * 37), 0)
			if not Pieces then
				q.Transparency = 1 - 0.92 * k
			end
		end
	end)
	-- the crown: a band and nine teeth of black iron, light in their seams
	local crown = {}
	local TEETH = 9
	for i = 1, TEETH do
		local a = i / TEETH * 2 * pi
		local tall = if i % 3 == 0 then 21 else 14
		local w = 2 * pi * R * 0.62 / TEETH
		table.insert(crown, { p = K.part(V(1.6, 5, w * 1.04), F(top), IRON, M.Metal), cf = A(0, a, 0) * F(R * 0.62, 0, 0) })
		for _, s in { -1, 1 } do
			table.insert(crown, { p = K.part(V(1.4, tall, w * 0.42), F(top), IRON:Lerp(WHITE, 0.05), M.Metal, 0, "WedgePart"), cf = A(0, a, 0) * F(R * 0.62, 2.5 + tall / 2, s * w * 0.21) * A(0, if s > 0 then pi else 0, 0) })
		end
		table.insert(crown, { p = K.part(V(0.5, tall * 0.62, 0.34), F(top), GOLD, M.Neon), cf = A(0, a, 0) * F(R * 0.62 + 0.75, tall * 0.3, 0) })
		table.insert(crown, { p = K.part(V(0.4, 0.5, w * 0.9), F(top), GOLD, M.Neon), cf = A(0, a, 0) * F(R * 0.62 + 0.85, -1.4, 0) })
	end
	local fire = K.light(at + UP * HIGH, GOLD, 0, 60)
	-- (and from outside, on the iron the lens looks at)
	local onIron = { K.light(at + out * 36 + side * 16 + UP * (HIGH - 10), rgb(255, 214, 170), 0, 60), K.light(at - out * 34 + UP * (HIGH + 16), rgb(255, 214, 170), 0, 60) }
	K.every(function(t: number)
		local k = clamp01((t - 1) / 1.9)
		local e = 1 - (1 - k) ^ 3
		local base = F(at + UP * (HIGH + 30 - 30 * e)) * A(rad(5 * sin(t * 0.9)), t * 0.22, rad(4 * cos(t * 0.8)))
		for _, q in crown do
			q.p.CFrame = base * q.cf
			q.p.Transparency = if t < 0.95 then 1 else 0
		end
		fire.Brightness = 4 * e
		for _, l in onIron do
			l.Brightness = 4.5 * e
		end
	end)

	-- 1. somebody in the plaza, pointing; the sky opens over them
	local r1 = min(22, free - 6)
	local stand = at + out * r1 + side * 2.2
	local who = K.person("crown:mina", stand, -out)
	local lens = at + out * min(r1 + 8.5, free - 1.5) - side * 0.6 + UP * 2.2
	if who then
		who:snap("ease")
		P:at(0.3, function()
			who:look(top)
			who:pose("wonder", 7)
			who:mood("surprised")
		end)
		P:at(0.75, function()
			who:pose("point", 9)
			who:mood("afraid")
		end)
	end
	P:shot(1.35, api.MOVES.dolly(lens, lens - out * 1.6 - UP * 1.1, stand - side * 1.4 - out * 6 + UP * 5, at + UP * 47), { ease = "inOut", fov = { 58, 78 } })
	P:at(0.25, function()
		api.sound("cine.whiteout", top, { volume = 0.5, pitch = 0.75 })
		api.sound("bell.ring", top, { rank = 5 })
	end)

	-- 2. it comes down, past the lens
	local mid = at + UP * (HIGH - 8)
	local e2 = at + out * min(free, 58) + side * 9 + UP * 17
	P:shot(1.75, api.MOVES.dolly(e2, e2 - side * 12 - out * 4 + UP * 5, at + UP * (HIGH + 14), at + UP * (HIGH + 4)), { ease = "smooth", fov = { 60, 52 }, roll = { 5, 0 } })
	P:at(1.35, function()
		api.sound("boss.quake", mid, { volume = 0.6, pitch = 0.8 })
		K.fx("shafts", at + UP * (HIGH + 6), 20)
	end)
	P:at(1.55, function()
		api.card(P.words)
	end)

	-- 3. from its height, down on the roofs it has come for
	P:at(3.1, show)
	P:at(2.9, function()
		api.call("CombatFx", "shake", 1.1)
		api.sound("cine.gong", mid, { volume = 0.9, pitch = 0.8 })
		K.fx("shockwall", at, 30)
		K.fx("ring", at + UP * 0.2, 34)
		K.fx("shafts", at + UP * 14, 26)
		K.fx("dust", at, 22, { n = 16 })
		if who then
			who:pose("flinch", 18)
		end
	end)
	local e3 = at + UP * (HIGH + 17) - out * 36 + side * 7
	P:shot(1.6, api.MOVES.dolly(e3, e3 + UP * 3 - out * 6, at + out * 18 + UP * 8, at + out * 30), { ease = "smooth", fov = { 64, 70 } })
	P.grade = function(t: number)
		local k = clamp01(t / 0.9)
		return { sat = -0.2 * k, con = 0.1 + 0.12 * k, bri = -0.05 * k, tint = WHITE:Lerp(rgb(255, 226, 186), 0.8 * k) }
	end
	P.vignette = function(t: number)
		return 0.3 * clamp01(t / 0.5)
	end
	P.handBack = { keep = true }
	return true
end

-- ── THE DUEL ─────────────────────────────────────────────────────
CityScenes.DUEL = 2.85
function CityScenes.duel(P: any, S: any, d: any, api: any): boolean
	local them = d.char
	local foe = them and them:FindFirstChild("HumanoidRootPart")
	if not (S.char and S.root and foe) then
		return false
	end
	local K = kit(P, S, api, GOLD, "physical")
	if not K then
		return false
	end
	local okA, a = pcall(K.Actors.double, S.folder, S.char)
	local okB, b = pcall(K.Actors.double, S.folder, them)
	if not (okA and okB and a and b and a.root and b.root) then
		return false
	end
	table.insert(K.cast, a)
	table.insert(K.cast, b)
	table.insert(K.ignore, them)
	local mine, yours = S.me, foe.CFrame.Position
	local axis = level(yours - mine) or S.facing
	local side = axis:Cross(UP).Unit
	local g1, g2 = V(mine.X, api.groundY(mine, K.ignore), mine.Z), V(yours.X, api.groundY(yours, K.ignore), yours.Z)
	local dist = (g2 - g1).Magnitude
	local mid = (g1 + g2) / 2
	K.look(mid, mid.Y)
	a:place(CFrame.lookAt(g1, g1 + axis))
	b:place(CFrame.lookAt(g2, g2 - axis))
	a:snap("proud")
	b:snap("proud")
	a:mood("resolute")
	b:mood("stern")
	P.cleanup = P.cleanup or {}
	-- (while the doubles act the two of you aren't drawn)
	K.unseen({ S.char, them })
	table.insert(P.cleanup, function()
		pcall(a.destroy, a)
		pcall(b.destroy, b)
	end)

	-- (a lamp for each face: an arena at night is dark)
	K.light(g2 + UP * 6.5 - axis * 4.5 + side * 3, rgb(255, 232, 206), 1.5, 13)
	K.light(g1 + UP * 6.5 + axis * 4.5 - side * 3, rgb(214, 228, 255), 0.9, 13)
	K.light(g2 + UP * 5 + axis * 3.5, rgb(150, 180, 255), 1.6, 10)
	-- 1. from behind you: them, small, at the end of it. Both of you draw
	local e1 = g1 - axis * 7.2 + side * 4 + UP * 2.6
	P:shot(0.95, api.MOVES.dolly(e1, e1 + axis * 1.5 - side * 0.3 + UP * 0.3, g2 - side * 2.4 + UP * 2.6, g2 - side * 1.6 + UP * 3), { ease = "smooth", fov = { 50, 43 }, collide = false })
	P:at(0.05, function()
		api.card(P.words)
	end)
	P:at(0.22, function()
		a:stance(13)
		K.fx("dust", g1, 2.6, { n = 5 })
		api.sound("blade.draw", g1 + UP * 3, { volume = 0.8 })
	end)
	P:at(0.42, function()
		b:stance(13)
		K.fx("dust", g2, 2.6, { n = 5 })
		api.sound("blade.draw", g2 + UP * 3, { volume = 0.6, pitch = 0.92 })
	end)
	-- 2. their face
	local h2 = g2 + UP * 4.5
	P:shot(0.62, api.MOVES.dolly(h2 - axis * 4 + side * 1.4 - UP * 0.4, h2 - axis * 3.3 + side * 1.1 - UP * 0.2, h2 - UP * 0.1, h2), { ease = "smooth", fov = { 40, 35 }, collide = false, dof = { at = h2, radius = 3, far = 0.55 } })
	P:at(1.2, function()
		b:mood("daring")
	end)
	-- 3. yours
	local h1 = g1 + UP * 4.5
	P:shot(0.5, api.MOVES.dolly(h1 + axis * 4 - side * 1.6 - UP * 0.4, h1 + axis * 3.3 - side * 1.3 - UP * 0.2, h1 - UP * 0.1, h1), { ease = "smooth", fov = { 40, 35 }, collide = false, dof = { at = h1, radius = 3, far = 0.55 } })
	P:at(1.7, function()
		a:mood("fierce")
	end)
	-- 4. the two of you and the ground between: a wind off each, and where they meet
	local away = min(dist * 0.5 + 6.5, max(8, K.room(mid + UP * 3, side, dist * 0.5 + 8) - 1.5))
	local e4 = mid + side * away
	P:shot(0.78, api.MOVES.dolly(e4 + UP * 4.4, e4 - side * 1.6 + UP * 1.5, mid + UP * 2.8, mid + UP * 3.2), { ease = "outExpo", fov = { 64, 58 } })
	P:at(2.02, function()
		for i = -2, 2 do
			local off = side * i * 1.1 + UP * (0.5 + math.abs(i) * 0.55)
			K.fx("line", g1 + axis * 2 + off, mid - axis * 1 + off * 0.5, 0.5, 0.12, 0.42, { grow = true, brush = true, color = rgb(160, 200, 255) })
			K.fx("line", g2 - axis * 2 + off, mid + axis * 1 + off * 0.5, 0.5, 0.12, 0.42, { grow = true, brush = true, color = rgb(255, 176, 110) })
		end
		K.fx("dust", g1 + axis * 2, 3, { n = 6 })
		K.fx("dust", g2 - axis * 2, 3, { n = 6 })
		api.sound("wind.burst", mid, { volume = 0.7 })
	end)
	P:at(2.24, function()
		K.fx("ring", mid + UP * 0.12, min(9, dist * 0.3))
		K.fx("ring", mid + UP * 3, min(6, dist * 0.2), { up = true })
		K.fx("sparks", mid + UP * 1.5, 5, { n = 26 })
		K.fx("dust", mid, 5, { n = 10 })
		api.call("CombatFx", "shake", 0.5)
	end)
	P.grade = function(t: number)
		local k = clamp01(t / 0.3)
		return { sat = -0.18 * k, con = 0.16 * k, tint = WHITE:Lerp(rgb(255, 238, 214), 0.7 * k) }
	end
	P.handBack = { face = yours }
	return true
end

CityScenes.kit = kit -- (client/SaltwindFilm is made with it too)
return CityScenes
