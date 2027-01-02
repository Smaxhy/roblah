--[[
	SOLID SHAPES FOR MOVES (BitLeveling, client): crystals with real facets, icicles, boulders.

	A corner wedge of glass is a grey triangle; a crystal is flat faces meeting at edges, each
	catching the light its own way. These are built here from a few numbers (no upload): each shape
	is a handful of flat faces, made once at start into an EditableMesh and a MeshPart, then
	cloned. Every face carries its own shade of the part's colour, so the facets read in any light.

	It needs the same setting the mesh kit and the effect pictures do ("Allow Mesh / Image APIs").
	Where that's off, GemMesh.template gives nil and client/CombatFx.livePart uses the plain Shape.

		GemMesh.start()              once (client/CombatFx.init calls it); never errors
		GemMesh.template(name)       a 1x1x1 MeshPart to clone, or nil
		GemMesh.ready()              are they built?
		GemMesh.geometry(name)       { { corners, shade } } (tools/vfx draws them; tests measure them)

	The shapes (all in a 1x1x1 box, standing on -Y, pointing +Y):
	  spire     a six-sided crystal, cut to a point off its middle   (stands, grows)
	  double    a crystal with a point at each end                   (flies, falls, breaks off)
	  cluster   one tall spire and four leaning off its foot         (the heart of a big one)
	  icicle    a thin crooked needle with two more off its side     (frost)
	  boulder   a broken stone                                       (earth)
	  slabA, slabB   a piece of floor broken out of it, standing on its cut end (client/FxPieces.ground)
	  petal     a leaf of light, bowed outward (toward +Z), its tip up         (a healer's flower)
	  fang      a thorn that bends as it goes up (toward +Z)                   (void, venom, bone)
]]
local GemMesh = {}

local V = Vector3.new
local cos, sin, pi = math.cos, math.sin, math.pi

type Face = { corners: { Vector3 }, shade: number }
local SHAPES: { [string]: { Face } } = {}

-- one flat face: its corners in order round it, turned to face away from `mid`
local function face(out: { Face }, mid: Vector3, shade: number, corners: { Vector3 })
	local n = (corners[2] - corners[1]):Cross(corners[3] - corners[1])
	local c = Vector3.zero
	for _, v in corners do
		c += v
	end
	c /= #corners
	if n:Dot(c - mid) < 0 then
		local back = {}
		for i = #corners, 1, -1 do
			table.insert(back, corners[i])
		end
		corners = back
	end
	table.insert(out, { corners = corners, shade = shade })
end
-- a crystal: six sides, a cut top. at: turned and set down with this CFrame
local SIDE = { 1, 0.62, 0.86, 0.5, 0.93, 0.7 }
local TOP = { 0.78, 1, 0.66, 0.9, 0.58, 1 }
local SHOULDER = { 0.14, 0.24, 0.06, 0.19, 0.28, 0.1 }
local function spire(out: { Face }, at: CFrame, r: number, h: number, twist: number)
	local low, high = {}, {}
	for i = 1, 6 do
		local a = (i - 1) / 6 * 2 * pi + twist
		local wide = if i % 2 == 0 then 1 else 0.88
		low[i] = at * V(cos(a) * r * 0.74 * wide, 0, sin(a) * r * 0.74 * wide)
		high[i] = at * V(cos(a) * r * wide, h * (0.5 + SHOULDER[i]), sin(a) * r * wide)
	end
	local tip = at * V(r * 0.2, h, -r * 0.14)
	local mid = at * V(0, h * 0.5, 0)
	for i = 1, 6 do
		local j = i % 6 + 1
		face(out, mid, SIDE[i], { low[i], low[j], high[j], high[i] })
		face(out, mid, TOP[i], { high[i], high[j], tip })
	end
	face(out, mid, 0.5, low)
end
local function double(out: { Face })
	local a1, a2 = {}, {}
	for i = 1, 6 do
		local a = (i - 1) / 6 * 2 * pi
		local wide = if i % 2 == 0 then 0.5 else 0.43
		a1[i] = V(cos(a) * wide * 0.86, -0.16 - (i % 3) * 0.03, sin(a) * wide * 0.86)
		a2[i] = V(cos(a) * wide, 0.1 + (i % 3) * 0.05, sin(a) * wide)
	end
	for i = 1, 6 do
		local j = i % 6 + 1
		face(out, Vector3.zero, SIDE[i], { a1[i], a1[j], a2[j], a2[i] })
		face(out, Vector3.zero, TOP[i], { a2[i], a2[j], V(0.05, 0.5, 0.03) })
		face(out, Vector3.zero, TOP[j] * 0.8, { a1[i], a1[j], V(-0.04, -0.5, 0.02) })
	end
end
-- a thin needle of ice through three rings that don't line up
local function needle(out: { Face }, at: CFrame, r: number, h: number, bend: number)
	local rings = {}
	for k, ring in { { 0, 1, 0 }, { 0.36, 0.66, bend }, { 0.68, 0.36, -bend * 0.6 } } do
		rings[k] = {}
		for i = 1, 4 do
			local a = (i - 1) / 4 * 2 * pi + k * 0.5
			rings[k][i] = at * V(cos(a) * r * ring[2] + ring[3], h * ring[1], sin(a) * r * ring[2])
		end
	end
	local tip = at * V(bend * 0.4, h, 0)
	for k = 1, 3 do
		for i = 1, 4 do
			local j = i % 4 + 1
			local shade = if (i + k) % 2 == 0 then 1 else 0.68
			local mid = at * V(0, h * (k * 0.33 - 0.16), 0)
			if k < 3 then
				-- (two triangles: the rings are turned against each other, so no flat four corners)
				face(out, mid, shade, { rings[k][i], rings[k][j], rings[k + 1][j] })
				face(out, mid, shade * 0.86, { rings[k][i], rings[k + 1][j], rings[k + 1][i] })
			else
				face(out, mid, shade, { rings[3][i], rings[3][j], tip })
			end
		end
	end
end
local function boulder(out: { Face })
	local JIT = { 0.42, 0.5, 0.36, 0.48, 0.5, 0.38, 0.46, 0.33 }
	local c, k = {}, 0
	for x = -1, 1, 2 do
		for y = -1, 1, 2 do
			for z = -1, 1, 2 do
				k += 1
				c[string.format("%d%d%d", x, y, z)] = V(x * JIT[k] * 0.86, y * JIT[(k + 2) % 8 + 1] * 0.86, z * JIT[(k + 5) % 8 + 1] * 0.86)
			end
		end
	end
	local shade = 0
	for _, axis in { { V(1, 0, 0), "x" }, { V(0, 1, 0), "y" }, { V(0, 0, 1), "z" } } do
		for s = -1, 1, 2 do
			local middle = axis[1] * s * 0.5 + V(0.05, -0.04, 0.03) * s
			local ring = {}
			for _, uv in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
				local key = if axis[2] == "x" then string.format("%d%d%d", s, uv[1], uv[2]) elseif axis[2] == "y" then string.format("%d%d%d", uv[1], s, uv[2]) else string.format("%d%d%d", uv[1], uv[2], s)
				table.insert(ring, c[key])
			end
			for i = 1, 4 do
				shade += 1
				face(out, Vector3.zero, 0.62 + (shade * 7 % 10) * 0.042, { ring[i], ring[i % 4 + 1], middle })
			end
		end
	end
end

-- a plate broken out of a floor: its outline ragged, its edges cut back all round
local OUTLINE = {
	slabA = { { -0.5, -0.5 }, { 0.42, -0.5 }, { 0.5, -0.12 }, { 0.26, 0.02 }, { 0.22, 0.26 }, { -0.06, 0.5 }, { -0.2, 0.12 }, { -0.44, -0.02 } },
	slabB = { { -0.4, -0.5 }, { 0.5, -0.5 }, { 0.38, -0.16 }, { 0.46, 0.16 }, { 0.3, 0.5 }, { 0.04, 0.16 }, { -0.2, 0.2 }, { -0.5, -0.16 } },
}
local function slab(out: { Face }, name: string)
	local front, back, rim = {}, {}, {}
	for i, p in OUTLINE[name] do
		local cut = if i % 2 == 0 then 0.8 else 0.9
		front[i] = V(p[1] * cut, p[2] * (if p[2] < 0 then 1 else cut), 0.5)
		rim[i] = V(p[1], p[2], 0.12 - (i % 3) * 0.12)
		back[i] = V(p[1] * 0.88, p[2] * (if p[2] < 0 then 1 else 0.9), -0.5)
	end
	-- (fans round a middle that isn't quite flat, so the big faces catch light in planes)
	local fm, bm = V(0.03, -0.06, 0.62), V(-0.04, -0.04, -0.56)
	local n = #front
	for i = 1, n do
		local j = i % n + 1
		face(out, V(0, 0, 0), 0.86 + (i * 5 % 4) * 0.045, { front[i], front[j], fm })
		face(out, V(0, 0, 0), 0.62 + (i * 3 % 4) * 0.05, { back[i], back[j], bm })
		face(out, V(0, 0, 0), 0.7 + (i * 7 % 5) * 0.06, { front[i], front[j], rim[j] })
		face(out, V(0, 0, 0), 0.66 + (i * 7 % 5) * 0.06, { front[i], rim[j], rim[i] })
		face(out, V(0, 0, 0), 0.5 + (i * 3 % 5) * 0.05, { rim[i], rim[j], back[j] })
		face(out, V(0, 0, 0), 0.5 + (i * 3 % 5) * 0.05, { rim[i], back[j], back[i] })
	end
end
local function petal(out: { Face })
	local rows = {}
	local N = 6
	for k = 0, N do
		local t = k / N
		local w = 0.5 * math.sin(pi * math.clamp(t * 0.93 + 0.05, 0, 1) ^ 0.82) ^ 0.75
		local z = -0.42 + 0.9 * t ^ 1.7
		rows[k] = { V(-w, t - 0.5, z + w * 0.34), V(0, t - 0.5, z), V(w, t - 0.5, z + w * 0.34) }
	end
	rows[N] = { V(0, 0.5, 0.48), V(0, 0.5, 0.48), V(0, 0.5, 0.48) }
	for k = 0, N - 1 do
		local a, b = rows[k], rows[k + 1]
		for i = 1, 2 do
			local shade = (if i == 1 then 1 else 0.86) * (0.74 + 0.26 * k / (N - 1))
			for side = -1, 1, 2 do
				-- (both sides of a leaf: the one toward the middle of the flower is the lighter)
				local c = (a[i] + a[i + 1] + b[i] + b[i + 1]) / 4 + V(0, 0, side)
				local s2 = shade * (if side > 0 then 0.8 else 1)
				local lift = V(0, 0, -side * 0.012)
				face(out, c, s2, { a[i] + lift, a[i + 1] + lift, b[i + 1] + lift })
				if k < N - 1 then
					face(out, c, s2, { a[i] + lift, b[i + 1] + lift, b[i] + lift })
				end
			end
		end
	end
end
local function fang(out: { Face })
	local rings = {}
	local N = 4
	for k = 0, N - 1 do
		local t = k / N
		rings[k] = {}
		for i = 1, 5 do
			local a = (i - 1) / 5 * 2 * pi + 0.3
			local r = 0.3 * (1 - t) ^ 0.75
			rings[k][i] = V(cos(a) * r, t - 0.5, -0.2 + sin(a) * r + 0.66 * t * t)
		end
	end
	local tip = V(0, 0.5, 0.48)
	for k = 0, N - 1 do
		local mid = V(0, (k + 0.5) / N - 0.5, -0.2 + 0.66 * ((k + 0.5) / N) ^ 2)
		for i = 1, 5 do
			local j = i % 5 + 1
			local shade = SIDE[i] * (0.8 + 0.2 * k / N)
			if k < N - 1 then
				face(out, mid, shade, { rings[k][i], rings[k][j], rings[k + 1][j] })
				face(out, mid, shade * 0.93, { rings[k][i], rings[k + 1][j], rings[k + 1][i] })
			else
				face(out, mid, shade, { rings[k][i], rings[k][j], tip })
			end
		end
	end
end

local BUILD: { [string]: ({ Face }) -> () } = {
	spire = function(out)
		spire(out, CFrame.new(0, -0.5, 0), 0.5, 1, 0.3)
	end,
	double = double,
	cluster = function(out)
		spire(out, CFrame.new(0, -0.5, 0), 0.22, 1, 0.2)
		for i, s in { { 0.66, 24 }, { 0.5, 34 }, { 0.6, 28 }, { 0.42, 40 } } do
			local a = (i - 1) * pi / 2 + 0.5
			spire(out, CFrame.new(cos(a) * 0.09, -0.5, sin(a) * 0.09) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, -math.rad(s[2])), 0.13, s[1], i * 0.7)
		end
	end,
	icicle = function(out)
		needle(out, CFrame.new(0, -0.5, 0), 0.24, 1, 0.09)
		needle(out, CFrame.new(0.12, -0.5, 0.05) * CFrame.Angles(0, 0, -0.36), 0.14, 0.62, -0.05)
		needle(out, CFrame.new(-0.1, -0.5, -0.08) * CFrame.Angles(0.2, 0, 0.44), 0.12, 0.46, 0.05)
	end,
	boulder = boulder,
	petal = petal,
	fang = fang,
	slabA = function(out)
		slab(out, "slabA")
	end,
	slabB = function(out)
		slab(out, "slabB")
	end,
}
GemMesh.NAMES = { "spire", "double", "cluster", "icicle", "boulder", "slabA", "slabB", "petal", "fang" }

function GemMesh.geometry(name: string): { Face }?
	if not SHAPES[name] and BUILD[name] then
		local out: { Face } = {}
		BUILD[name](out)
		SHAPES[name] = out
	end
	return SHAPES[name]
end

local made: { [string]: MeshPart } = {}
local alive: { any } = {}
local state = "idle"
GemMesh.on = false -- (with client/FxSprites.ours: shapes made on the device only when a tester asks)
function GemMesh.ready(): boolean
	return GemMesh.on and state == "ready"
end
function GemMesh.template(name: string): MeshPart?
	return if GemMesh.on then made[name] else nil
end

local worked = false
local function build(assets: any, name: string): MeshPart?
	-- (no room for a moment is no reason to go without for the whole visit: Hunter/MeshTry asks again)
	local em = (require((game:GetService("ReplicatedStorage") :: any):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("MeshTry")) :: any).make(function()
		return assets:CreateEditableMesh()
	end, { worked = worked })
	if not em then
		return nil
	end
	local shades: { [number]: any } = {}
	for _, f in GemMesh.geometry(name) :: { Face } do
		local c = f.corners
		-- (corners of its own for every face: nothing is smoothed across an edge)
		local ids = {}
		for i, v in c do
			ids[i] = em:AddVertex(v)
		end
		local n = (c[2] - c[1]):Cross(c[3] - c[1]).Unit
		local nid = em:AddNormal(n)
		if not shades[f.shade] then
			shades[f.shade] = em:AddColor(Color3.new(f.shade, f.shade, f.shade), 1)
		end
		local cid = shades[f.shade]
		for i = 2, #c - 1 do
			local t = em:AddTriangle(ids[1], ids[i], ids[i + 1])
			em:SetFaceNormals(t, { nid, nid, nid })
			em:SetFaceColors(t, { cid, cid, cid })
		end
	end
	-- (the editable mesh stays: it is what the part draws, and all of them together are under 700 triangles)
	table.insert(alive, em)
	local p = assets:CreateMeshPartAsync((Content :: any).fromObject(em), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Performance })
	pcall(function()
		(p :: any).DoubleSided = true -- (Hunter/MeshTry.both)
	end)
	worked = true
	p.Name = "FxPart"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.SmoothPlastic
	p:SetAttribute("Gem", name)
	return p
end
function GemMesh.start()
	if state ~= "idle" then
		return
	end
	state = "building"
	task.spawn(function()
		local ok = pcall(function()
			local assets = game:GetService("AssetService")
			for _, name in GemMesh.NAMES do
				made[name] = assert(build(assets, name), "no room")
				task.wait()
			end
		end)
		state = if ok then "ready" else "unavailable"
		if not ok then
			made = {}
		end
	end)
end

return GemMesh
