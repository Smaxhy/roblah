--[[
	THE WAYS' OWN SIGNS (BitLeveling, ORIGINAL; the words and the pay: Hunter/WaysOn). One small sculpture for each
	kind of way, the same one everywhere: over its door in a cleared Gate and just inside the Gate it leads to
	(server/HunterLive/DungeonWays), and on its card on the results (client/UI/WayCards), so a Hunter who picked the
	two swords walks past the two swords.

		WayShapes.build(id, color?, scale?) -> Model     about 5 studs wide and high (times scale), its middle at 0, its face to +Z
		WayShapes.LIST[id]                       its parts: { shape, size, place, turn?, color, glow? }

	Nothing in it can be walked into or clicked. 16 parts at the most.
]]
local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material

local WayShapes = {}

-- shape: b box, s ball, c cylinder (stands up), w wedge. color: 1 the way's own, 2 pale, 3 dark, 4 steel, 5 gold,
-- 6 wood, 7 red, 8 blue, 9 skin. glow: it shines
local LIST: { [string]: { any } } = {
	-- five crystals out of one root
	vein = {
		{ "s", V3(3.6, 1.1, 2.4), V3(0, -2, 0), nil, 3 },
		{ "b", V3(0.95, 3.8, 0.95), V3(0, 0, 0), V3(0, 45, 0), 1, true }, { "w", V3(0.95, 0.9, 0.95), V3(0, 2.3, 0), V3(0, 45, 0), 2, true },
		{ "b", V3(0.7, 2.6, 0.7), V3(-1, -0.7, 0.1), V3(0, 30, 24), 1, true }, { "b", V3(0.7, 2.4, 0.7), V3(1.05, -0.8, 0.1), V3(0, 60, -28), 1, true },
		{ "b", V3(0.5, 1.6, 0.5), V3(-1.75, -1.35, 0.3), V3(0, 20, 48), 2, true }, { "b", V3(0.5, 1.5, 0.5), V3(1.8, -1.4, 0.3), V3(0, 70, -50), 2, true },
	},
	-- two swords crossed before a round shield
	arms = {
		{ "c", V3(3.7, 0.4, 3.7), V3(0, 0, -0.35), V3(90, 0, 0), 3 }, { "c", V3(3, 0.5, 3), V3(0, 0, -0.3), V3(90, 0, 0), 1 }, { "s", V3(0.9, 0.9, 0.6), V3(0, 0, 0), nil, 5 },
		{ "b", V3(0.5, 4.2, 0.16), V3(0.35, 0.5, 0.25), V3(0, 0, -45), 4 }, { "b", V3(0.5, 4.2, 0.16), V3(-0.35, 0.5, 0.45), V3(0, 0, 45), 4 },
		{ "b", V3(1.5, 0.3, 0.35), V3(-1.2, -1.05, 0.25), V3(0, 0, -45), 5 }, { "b", V3(1.5, 0.3, 0.35), V3(1.2, -1.05, 0.45), V3(0, 0, 45), 5 },
		{ "b", V3(0.3, 1, 0.3), V3(-1.65, -1.5, 0.25), V3(0, 0, -45), 6 }, { "b", V3(0.3, 1, 0.3), V3(1.65, -1.5, 0.45), V3(0, 0, 45), 6 },
	},
	-- somebody small behind bars
	known = {
		{ "c", V3(4, 0.4, 2.6), V3(0, -2.2, 0), nil, 3 }, { "c", V3(4, 0.4, 2.6), V3(0, 2.1, 0), nil, 3 },
		{ "b", V3(0.26, 4.2, 0.26), V3(-1.7, 0, 0.6), nil, 4 }, { "b", V3(0.26, 4.2, 0.26), V3(-0.6, 0, 1.15), nil, 4 }, { "b", V3(0.26, 4.2, 0.26), V3(0.6, 0, 1.15), nil, 4 }, { "b", V3(0.26, 4.2, 0.26), V3(1.7, 0, 0.6), nil, 4 },
		{ "s", V3(1.2, 1.2, 1.2), V3(0, 0.45, 0), nil, 9 }, { "b", V3(1.5, 1.4, 0.8), V3(0, -0.85, 0), nil, 1, true }, { "b", V3(0.4, 1.5, 0.4), V3(1, 0.4, 0.2), V3(0, 0, -24), 1, true },
	},
	-- a checkered flag
	rival = {
		{ "c", V3(0.32, 5.2, 0.32), V3(-1.9, 0, 0), nil, 4 }, { "s", V3(0.6, 0.6, 0.6), V3(-1.9, 2.7, 0), nil, 5 },
		{ "b", V3(1.2, 0.95, 0.16), V3(-1.1, 1.8, 0), nil, 2 }, { "b", V3(1.2, 0.95, 0.16), V3(0.1, 1.9, 0.08), V3(0, -10, 0), 1, true }, { "b", V3(1.2, 0.95, 0.16), V3(1.3, 1.8, 0), V3(0, 10, 0), 2 },
		{ "b", V3(1.2, 0.95, 0.16), V3(-1.1, 0.85, 0), nil, 1, true }, { "b", V3(1.2, 0.95, 0.16), V3(0.1, 0.95, 0.08), V3(0, -10, 0), 2 }, { "b", V3(1.2, 0.95, 0.16), V3(1.3, 0.85, 0), V3(0, 10, 0), 1, true },
		{ "b", V3(1.2, 0.95, 0.16), V3(-1.1, -0.1, 0), nil, 2 }, { "b", V3(1.2, 0.95, 0.16), V3(0.1, 0, 0.08), V3(0, -10, 0), 1, true }, { "b", V3(1.2, 0.95, 0.16), V3(1.3, -0.1, 0), V3(0, 10, 0), 2 },
	},
	-- a map, rolled at both ends, with a red cross on its empty half
	unmapped = {
		{ "b", V3(3.9, 3, 0.14), V3(0, 0, 0), nil, 2 }, { "c", V3(0.62, 3.5, 0.62), V3(-2.1, 0, 0.1), nil, 1 }, { "c", V3(0.62, 3.5, 0.62), V3(2.1, 0, 0.1), nil, 1 },
		{ "b", V3(0.9, 0.18, 0.1), V3(-1.2, 0.8, 0.12), V3(0, 0, 30), 6 }, { "b", V3(0.9, 0.18, 0.1), V3(-0.8, 0.1, 0.12), V3(0, 0, -50), 6 }, { "b", V3(0.7, 0.18, 0.1), V3(-0.3, -0.5, 0.12), V3(0, 0, 10), 6 },
		{ "b", V3(1.3, 0.3, 0.12), V3(0.95, -0.4, 0.14), V3(0, 0, 45), 7, true }, { "b", V3(1.3, 0.3, 0.12), V3(0.95, -0.4, 0.14), V3(0, 0, -45), 7, true },
	},
	-- a clock with a crack through it
	breaking = {
		{ "c", V3(4.4, 0.5, 4.4), V3(0, 0, -0.2), V3(90, 0, 0), 3 }, { "c", V3(3.7, 0.5, 3.7), V3(0, 0, -0.1), V3(90, 0, 0), 2 },
		{ "b", V3(0.32, 1.7, 0.16), V3(0, 0.75, 0.25), nil, 3 }, { "b", V3(0.32, 1.2, 0.16), V3(0.45, 0.35, 0.28), V3(0, 0, -52), 3 }, { "s", V3(0.5, 0.5, 0.4), V3(0, 0, 0.3), nil, 7 },
		{ "b", V3(0.26, 1.6, 0.2), V3(-0.9, -0.5, 0.3), V3(0, 0, 32), 1, true }, { "b", V3(0.26, 1.3, 0.2), V3(-0.75, -1.5, 0.3), V3(0, 0, -20), 1, true }, { "b", V3(0.26, 1.2, 0.2), V3(-1.55, 0.35, 0.3), V3(0, 0, 65), 1, true },
		{ "s", V3(1, 1, 1), V3(-1.5, 2.2, -0.1), nil, 1, true }, { "s", V3(1, 1, 1), V3(1.5, 2.2, -0.1), nil, 1, true },
	},
	-- the moon, and three letters of sleep
	quiet = {
		{ "s", V3(3.2, 3.2, 0.9), V3(-0.7, -0.3, 0), nil, 2, true }, { "s", V3(2.9, 2.9, 1.1), V3(0.15, 0.15, 0.15), nil, 3 },
		{ "b", V3(1.2, 0.28, 0.2), V3(1.5, 0.3, 0.7), nil, 1, true }, { "b", V3(1.4, 0.28, 0.2), V3(1.5, -0.2, 0.7), V3(0, 0, 45), 1, true }, { "b", V3(1.2, 0.28, 0.2), V3(1.5, -0.7, 0.7), nil, 1, true },
		{ "b", V3(0.8, 0.22, 0.2), V3(2, 2, 0.7), nil, 1, true }, { "b", V3(0.95, 0.22, 0.2), V3(2, 1.66, 0.7), V3(0, 0, 45), 1, true }, { "b", V3(0.8, 0.22, 0.2), V3(2, 1.32, 0.7), nil, 1, true },
	},
	-- a horned skull and three claw marks
	hunt = {
		{ "s", V3(2.7, 2.3, 1.8), V3(0, 0.1, 0), nil, 2 }, { "b", V3(1.5, 1.1, 1.2), V3(0, -1.3, 0.2), nil, 2 },
		{ "s", V3(0.75, 0.75, 0.5), V3(-0.62, 0.1, 0.75), nil, 7, true }, { "s", V3(0.75, 0.75, 0.5), V3(0.62, 0.1, 0.75), nil, 7, true },
		{ "b", V3(0.2, 0.7, 0.2), V3(-0.4, -1.75, 0.75), nil, 3 }, { "b", V3(0.2, 0.7, 0.2), V3(0, -1.75, 0.75), nil, 3 }, { "b", V3(0.2, 0.7, 0.2), V3(0.4, -1.75, 0.75), nil, 3 },
		{ "b", V3(0.6, 1.5, 0.6), V3(-1.6, 1.1, 0), V3(0, 0, 48), 1 }, { "w", V3(0.5, 1.3, 0.6), V3(-2.3, 2.1, 0), V3(0, 90, 12), 1 }, { "b", V3(0.6, 1.5, 0.6), V3(1.6, 1.1, 0), V3(0, 0, -48), 1 }, { "w", V3(0.5, 1.3, 0.6), V3(2.3, 2.1, 0), V3(0, -90, -12), 1 },
	},
	-- three people, hand in hand
	captives = {
		{ "s", V3(1.1, 1.1, 1.1), V3(0, 1.7, 0), nil, 9 }, { "b", V3(1.2, 2, 0.7), V3(0, 0.1, 0), nil, 1, true }, { "b", V3(1, 1.3, 0.6), V3(0, -1.6, 0), nil, 3 },
		{ "s", V3(0.9, 0.9, 0.9), V3(-1.75, 0.75, 0), nil, 9 }, { "b", V3(1, 1.6, 0.6), V3(-1.75, -0.6, 0), nil, 8 }, { "b", V3(0.8, 0.9, 0.55), V3(-1.75, -1.85, 0), nil, 3 },
		{ "s", V3(0.9, 0.9, 0.9), V3(1.75, 0.75, 0), nil, 9 }, { "b", V3(1, 1.6, 0.6), V3(1.75, -0.6, 0), nil, 7 }, { "b", V3(0.8, 0.9, 0.55), V3(1.75, -1.85, 0), nil, 3 },
		{ "b", V3(0.9, 0.28, 0.28), V3(-0.95, -0.35, 0.2), V3(0, 0, 14), 9 }, { "b", V3(0.9, 0.28, 0.28), V3(0.95, -0.35, 0.2), V3(0, 0, -14), 9 },
	},
	-- a heap of coins and a cup on top of it
	hoard = {
		{ "s", V3(4.6, 1.9, 3), V3(0, -1.7, 0), nil, 5 }, { "s", V3(2.9, 1.6, 2.2), V3(0.2, -0.9, 0), nil, 1 },
		{ "c", V3(1.1, 0.24, 1.1), V3(-1.4, -0.7, 0.8), V3(62, 0, 20), 1, true }, { "c", V3(1.1, 0.24, 1.1), V3(1.5, -0.85, 0.8), V3(70, 0, -24), 1, true }, { "c", V3(1.1, 0.24, 1.1), V3(0.1, -1.1, 1.3), V3(66, 0, 4), 1, true },
		{ "c", V3(0.9, 0.24, 0.9), V3(0.1, 0, 0), nil, 5 }, { "c", V3(0.3, 0.9, 0.3), V3(0.1, 0.5, 0), nil, 5 }, { "s", V3(1.7, 1.7, 1.7), V3(0.1, 1.5, 0), nil, 5 }, { "c", V3(1.75, 0.3, 1.75), V3(0.1, 2.1, 0), nil, 1, true },
		{ "s", V3(0.55, 0.55, 0.5), V3(0.1, 1.45, 0.75), nil, 7, true },
	},
	-- a paw
	pup = {
		{ "s", V3(2.6, 2.2, 0.9), V3(0, -0.9, 0), nil, 1 }, { "s", V3(1.05, 1.35, 0.8), V3(-1.7, 0.35, 0), V3(0, 0, 24), 1 }, { "s", V3(1.05, 1.45, 0.8), V3(-0.62, 1.25, 0), V3(0, 0, 8), 1 }, { "s", V3(1.05, 1.45, 0.8), V3(0.62, 1.25, 0), V3(0, 0, -8), 1 }, { "s", V3(1.05, 1.35, 0.8), V3(1.7, 0.35, 0), V3(0, 0, -24), 1 },
		{ "s", V3(1.7, 1.3, 0.5), V3(0, -0.95, 0.35), nil, 2 },
	},
	-- two of them, back to back, one yours
	owed = {
		{ "s", V3(1.15, 1.15, 1.15), V3(-0.95, 1.5, 0), nil, 9 }, { "b", V3(1.3, 1.9, 0.75), V3(-0.95, -0.05, 0), nil, 8 }, { "b", V3(1.1, 1.3, 0.65), V3(-0.95, -1.65, 0), nil, 3 },
		{ "s", V3(1.15, 1.15, 1.15), V3(0.95, 1.5, 0), nil, 9 }, { "b", V3(1.3, 1.9, 0.75), V3(0.95, -0.05, 0), nil, 1, true }, { "b", V3(1.1, 1.3, 0.65), V3(0.95, -1.65, 0), nil, 3 },
		{ "b", V3(0.24, 3.4, 0.14), V3(-2.1, 0.5, 0.3), V3(0, 0, 18), 4 }, { "b", V3(0.24, 3.4, 0.14), V3(2.1, 0.5, 0.3), V3(0, 0, -18), 4 }, { "b", V3(0.8, 0.22, 0.3), V3(-1.78, -0.7, 0.3), V3(0, 0, 18), 5 }, { "b", V3(0.8, 0.22, 0.3), V3(1.78, -0.7, 0.3), V3(0, 0, -18), 5 },
	},
	-- a helmet with a plume
	champion = {
		{ "s", V3(2.9, 2.9, 2.6), V3(0, 0.2, 0), nil, 4 }, { "b", V3(2.8, 1.7, 2.4), V3(0, -0.9, 0), nil, 4 }, { "b", V3(2.1, 0.34, 0.3), V3(0, 0.05, 1.25), nil, 3 }, { "b", V3(0.32, 1.7, 0.3), V3(0, -0.8, 1.25), nil, 3 },
		{ "b", V3(3.1, 0.3, 2.7), V3(0, -1.7, 0), nil, 5 }, { "b", V3(0.4, 1.2, 0.5), V3(0, 1.9, 0.4), nil, 5 },
		{ "s", V3(0.7, 1.7, 1.2), V3(0, 2.4, 0.2), nil, 1, true }, { "s", V3(0.7, 1.7, 1.4), V3(0, 2.1, -0.7), V3(-40, 0, 0), 1, true }, { "s", V3(0.6, 1.5, 1.1), V3(0, 1.3, -1.5), V3(-70, 0, 0), 1, true },
	},
	-- three standing stones, each with its note
	stones = {
		{ "b", V3(1.15, 3, 0.8), V3(-1.7, -0.7, 0), V3(0, 8, 5), 3 }, { "b", V3(1.3, 4.1, 0.9), V3(0, -0.2, -0.1), nil, 3 }, { "b", V3(1.15, 2.6, 0.8), V3(1.7, -0.9, 0), V3(0, -8, -6), 3 },
		{ "s", V3(0.62, 0.62, 0.4), V3(-1.65, 0.1, 0.45), nil, 1, true }, { "s", V3(0.7, 0.7, 0.4), V3(0, 0.9, 0.42), nil, 2, true }, { "s", V3(0.62, 0.62, 0.4), V3(1.65, -0.35, 0.45), nil, 1, true },
		{ "b", V3(0.2, 1, 0.2), V3(-1.35, 0.6, 0.5), nil, 1, true }, { "b", V3(0.2, 1.1, 0.2), V3(0.3, 1.5, 0.5), nil, 2, true }, { "b", V3(0.2, 1, 0.2), V3(1.95, 0.15, 0.5), nil, 1, true },
		{ "c", V3(4.6, 0.3, 2.2), V3(0, -2.3, 0), nil, 6 },
	},
	-- a red flag and a blue one, crossed
	feud = {
		{ "c", V3(0.3, 5.4, 0.3), V3(0.2, -0.2, 0), V3(0, 0, 34), 6 }, { "c", V3(0.3, 5.4, 0.3), V3(-0.2, -0.2, 0.3), V3(0, 0, -34), 6 },
		{ "b", V3(2, 1.4, 0.14), V3(-1.75, 1.3, 0), V3(0, 0, 34), 7, true }, { "w", V3(0.14, 0.7, 1.4), V3(-2.9, 0.55, 0), V3(0, 90, 34), 7, true },
		{ "b", V3(2, 1.4, 0.14), V3(1.75, 1.3, 0.3), V3(0, 0, -34), 8, true }, { "w", V3(0.14, 0.7, 1.4), V3(2.9, 0.55, 0.3), V3(0, -90, -34), 8, true },
		{ "s", V3(0.9, 0.9, 0.7), V3(0, -0.35, 0.35), nil, 1, true },
	},
}
WayShapes.LIST = LIST

local FIXED = {
	[3] = rgb(52, 56, 74), [4] = rgb(196, 206, 222), [5] = rgb(236, 184, 74), [6] = rgb(120, 86, 58), [7] = rgb(236, 78, 74), [8] = rgb(82, 138, 246), [9] = rgb(236, 190, 156),
}
local SHAPE = { s = Enum.PartType.Ball, c = Enum.PartType.Cylinder, b = Enum.PartType.Block }

function WayShapes.build(id: string, color: Color3?, scale: number?): Model
	local k = scale or 1
	local own = color or rgb(120, 190, 255)
	local pale = own:Lerp(rgb(255, 250, 240), 0.72)
	local m = Instance.new("Model")
	m.Name = "WaySign_" .. id
	for i, e in LIST[id] or LIST.vein do
		local shape, size, at, turn, c, glow = e[1], e[2] * k, e[3] * k, e[4], e[5], e[6]
		local p: any
		if shape == "w" then
			p = Instance.new("WedgePart")
		else
			p = Instance.new("Part")
			-- (a ball that isn't round is a sphere mesh: a Ball part is always as wide as it is high)
			if shape == "s" and (size.X ~= size.Y or size.Y ~= size.Z) then
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = p
			else
				p.Shape = SHAPE[shape]
			end
		end
		p.Name = "Sign" .. i
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		local cf = CFrame.new(at) * (if turn then CFrame.fromEulerAnglesYXZ(math.rad(turn.X), math.rad(turn.Y), math.rad(turn.Z)) else CFrame.identity)
		if shape == "c" then
			-- (Roblox's cylinder lies along X)
			p.Size, p.CFrame = V3(size.Y, size.X, size.Z), cf * CFrame.Angles(0, 0, math.rad(90))
		else
			p.Size, p.CFrame = size, cf
		end
		p.Color = if c == 1 then own elseif c == 2 then pale else FIXED[c]
		p.Material = if glow then M.Neon elseif c == 4 or c == 5 then M.Metal elseif c == 6 then M.Wood else M.SmoothPlastic
		if glow then
			p.Color = p.Color:Lerp(rgb(0, 0, 0), 0.12) -- (neon burns out to white: a shade darker keeps its color)
		end
		p.Parent = m
	end
	return m
end

return WayShapes
