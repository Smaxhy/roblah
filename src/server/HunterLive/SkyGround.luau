--[[
	WHAT FEET NEED IN THE SHATTERED SKY (BitLeveling, server): the flat faces of the islands, the stones between them and
	what stands in your way, as few plain parts as it takes. They stand up round whoever is there and are put away a minute
	after the last one left. How it all looks is client/SkyWorld's: it lies over these and hides them.

		Ground.new(parent, { onIsle, offIsle }) -> G
		G.need(x, z, now)          the ground round a place, at once
		G.look(now, { { pos } })   once a second: up where somebody is or goes, away where nobody has been for a minute
		G.close()
		Ground.isle(root, I) Ground.road(root, R)   one of each (tools and checks)
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Hunter = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter")
local Land = require(Hunter:WaitForChild("SkyLand")) :: any
local Look = require(Hunter:WaitForChild("SkyLook")) :: any

local Ground = {}
Ground.REACH = 1150 -- studs from a rim: so near somebody has to be for it to stand
Ground.KEEP = 60 -- seconds it stays when nobody is
Ground.LIP = 2.5 -- (the ground reaches a little over the edge that is drawn, never under it)
local V, A = Vector3.new, CFrame.Angles

local function part(root: Instance, name: string, class: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, seen: boolean?): any
	local p = Instance.new(class) :: any
	p.Name = name
	p.Anchored, p.CanTouch = true, false
	p.Size, p.CFrame = size, cf
	p.Color, p.Material = color, mat
	if seen == false then
		p.Transparency = 1
		p.CastShadow = false
	end
	p.Parent = root
	return p
end

-- a flat three-cornered piece of ground with its face at y: two wedges lying on their sides
local function corner(root: Instance, a: Vector3, b: Vector3, c: Vector3, color: Color3, mat: Enum.Material)
	local ab, ac, bc = b - a, c - a, c - b
	if ab:Dot(ab) > ac:Dot(ac) and ab:Dot(ab) > bc:Dot(bc) then
		a, c = c, a
	elseif ac:Dot(ac) > bc:Dot(bc) then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local high = math.abs(ab:Dot(up))
	local down = V(0, -Land.THICK / 2, 0)
	for _, q in { { a:Lerp(b, 0.5), right, back, math.abs(ab:Dot(back)) }, { a:Lerp(c, 0.5), -right, -back, math.abs(ac:Dot(back)) } } do
		if q[4] > 0.05 and high > 0.05 then
			part(root, "SkyGround", "WedgePart", V(Land.THICK, high, q[4]), CFrame.fromMatrix(q[1] + down, q[2], up, q[3]), color, mat)
		end
	end
end

-- what of a thing stops you: { size, middle (from its foot), turn? }
local STOPS: { [string]: { any } } = {
	leanwood = { { V(3.4, 13, 3.4), V(0, 6.5, 0) } },
	ribbonplum = { { V(3.6, 11, 3.6), V(0, 5.5, 0) } },
	rimepine = { { V(3, 16, 3), V(0, 8, 0) } },
	charwall = { { V(28, 17, 8.5), V(0, 8.5, 0) } },
	icewall = { { V(33, 20, 12), V(0, 10, 1) } },
	beacon = { { V(3.4, 9, 3.4), V(0, 4.5, 0) } },
	waylamp = { { V(1.6, 13, 1.6), V(0, 6.5, 0) } },
	chartchest = { { V(6.4, 4.4, 4.5), V(0, 2.2, 0) } },
	wharf = { { V(21, 1.2, 30), V(0, 4.65, 0) }, { V(1.4, 9.6, 1.4), V(-9.9, 4.8, -14) }, { V(1.4, 9.6, 1.4), V(9.9, 4.8, -14) } },
	couriercamp = { { V(1, 9, 11), V(-10.4, 4, 1.5), 0.55 }, { V(1, 9, 11), V(-3.2, 4, 1.5), -0.55 }, { V(1, 9, 11), V(3.2, 4, 1.5), 0.55 }, { V(1, 9, 11), V(10.4, 4, 1.5), -0.55 } },
	saltarch = { { V(4, 18, 4.4), V(-9.4, 9, 0) }, { V(4, 18, 4.4), V(9.4, 9, 0) } },
	dawnarch = { { V(6.6, 28, 7), V(-15, 14, 0) }, { V(6.6, 28, 7), V(15, 14, 0) } },
	wellruin = { { V(17, 2.4, 17), V(0, 1.2, 0) } },
	skybell = { { V(18, 1.6, 15), V(0, 0.8, 0) }, { V(2.4, 16, 2.4), V(-6.6, 8, -4.6) }, { V(2.4, 16, 2.4), V(6.6, 8, -4.6) }, { V(2.4, 16, 2.4), V(-6.6, 8, 4.6) }, { V(2.4, 16, 2.4), V(6.6, 8, 4.6) } },
}
do
	-- (the Court of Loads: eight pillars; its floor is the ground's)
	local list = {}
	for _, q in { { 67.5, 116.9 }, { 116.9, 67.5 } } do
		for _, s in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
			table.insert(list, { V(8.6, 42, 8.6), V(q[1] * s[1], 49, q[2] * s[2]) })
		end
	end
	STOPS.loadcourt = list
end
Ground.STOPS = STOPS

function Ground.isle(root: Instance, I: any): any
	local model = Instance.new("Model")
	model.Name = I.id
	local P = Look.PAINT[I.region]
	local mat = (Enum.Material :: any)[P.mat]
	local at = Land.world(I.x, I.y, I.z)
	local n = #I.rim
	local function out(k: number): Vector3
		local p = I.rim[(k - 1) % n + 1]
		local r = math.sqrt(p[1] ^ 2 + p[2] ^ 2)
		local s = (r + Ground.LIP) / r
		return at + V(p[1] * s, 0, p[2] * s)
	end
	for k = 1, n do
		corner(model, at, out(k), out(k + 1), if k % 2 == 0 then P.top else P.top:Lerp(P.top2, 0.25), mat)
	end
	for _, t in Land.things(I.id) do
		local cf = CFrame.new(at + V(t.x, t.y, t.z)) * A(0, t.turn, 0)
		for _, q in STOPS[t.k] or {} do
			part(model, "SkyThing", "Part", q[1] * t.s, cf * CFrame.new(q[2] * t.s) * A(0, 0, q[3] or 0), P.body, Enum.Material.SmoothPlastic, false)
		end
	end
	model.Parent = root
	return model
end

function Ground.road(root: Instance, R: any): any
	local model = Instance.new("Model")
	model.Name = "Road" .. R.n
	local P = Look.PAINT[R.region]
	for _, s in R.stones do
		local r = Land.STONE[s.kind].r
		local p = part(model, "SkyStone", "Part", V(3, r * 2, r * 2), CFrame.new(Land.ORIGIN + s.p - V(0, 1.5, 0)) * A(0, 0, math.pi / 2), P.top, Enum.Material.SmoothPlastic) :: any
		p.Shape = Enum.PartType.Cylinder
		p:SetAttribute("Road", R.n)
		p:SetAttribute("Stone", s.n)
	end
	model.Parent = root
	return model
end

function Ground.new(parent: Instance, o: any?): any
	local root = Instance.new("Folder")
	root.Name = "ShatteredSky"
	root.Parent = parent
	local G: any = { root = root, by = {} }
	local on = o or {}
	local function off(x: number, z: number, I: any): number
		return math.sqrt((x - I.x) ^ 2 + (z - I.z) ^ 2) - I.r
	end
	local function up(key: any, build: () -> any, now: number, I: any?): any
		local t = G.by[key]
		if not t then
			t = { model = build(), isle = I }
			G.by[key] = t
			if I and on.onIsle then
				on.onIsle(t)
			end
		end
		t.till = now + Ground.KEEP
		return t
	end
	function G.need(x: number, z: number, now: number?)
		local t = now or os.clock()
		for _, I in Land.ISLANDS do
			if off(x, z, I) < 260 then
				up(I.id, function()
					return Ground.isle(root, I)
				end, t, I)
			end
		end
	end
	function G.look(now: number, who: { any })
		local made = 0
		for _, w in who do
			local x, _, z = Land.of(w.pos)
			local list = {}
			for _, I in Land.ISLANDS do
				local d = off(x, z, I)
				if d < Ground.REACH then
					table.insert(list, { d = d, I = I })
				end
			end
			table.sort(list, function(a, b)
				return a.d < b.d
			end)
			for _, q in list do
				-- (a few a second, what is near at once: nobody waits for ground)
				if G.by[q.I.id] or q.d < 300 or made < 2 then
					made += if G.by[q.I.id] then 0 else 1
					up(q.I.id, function()
						return Ground.isle(root, q.I)
					end, now, q.I)
				end
			end
		end
		for _, R in Land.ROADS do
			local a, b = G.by[R.from], G.by[R.to]
			if (a and a.till > now) and (b and b.till > now) then
				-- (a road goes with the first of its two islands)
				up(R, function()
					return Ground.road(root, R)
				end, now).till = math.min(a.till, b.till)
			end
		end
		for key, t in G.by do
			if t.till <= now then
				G.by[key] = nil
				if t.isle and on.offIsle then
					on.offIsle(t)
				end
				t.model:Destroy()
			end
		end
	end
	function G.stands(id: string): boolean
		return G.by[id] ~= nil
	end
	function G.count(): number
		return #root:GetDescendants()
	end
	function G.close()
		root:Destroy()
		G.by = {}
	end
	return G
end

return Ground
