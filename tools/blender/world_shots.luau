--[[
	WHAT THE PLACES LOOK LIKE, FOR world_shots.py: the city (the islands: island_shots.luau), and dungeons as
	a player walks them, dumped with every part, lamp, sign and mood (the light the game itself
	sets: Hunter/WorldMoods), and the cameras to look from.

		lune run tools/blender/world_shots.luau -- <out.json> city|dungeons|<theme,theme>  [rank]
		lune run tools/blender/world_shots.luau -- <out.json> shows [weights,stone,...|all] [rank]
		lune run tools/blender/world_shots.luau -- <out.json> rides [cart,barge,...|all] [rank]
		lune run tools/blender/world_shots.luau -- <out.json> own <place,place> [rank]      (its own big thing: HunterLive/DungeonOwnMore)
	then
		<venv>/bin/python tools/blender/world_shots.py <out.json> <folder> [shot,shot|all] [mood,mood]

	Parts are built by the game's own builders on real Roblox instance types.
]]

local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("../../tests/loader")
local I = roblox.Instance
local V3, CF = roblox.Vector3, roblox.CFrame

local RandomStub = {}
RandomStub.__index = RandomStub
function RandomStub.new(seed)
	return setmetatable({ s = (seed or 1) % 2147483647 + 1 }, RandomStub)
end
function RandomStub:NextNumber(a, b)
	self.s = (self.s * 48271) % 2147483647
	local r = self.s / 2147483647
	return (a or 0) + r * ((b or 1) - (a or 0))
end
function RandomStub:NextInteger(a, b)
	return a + math.floor(self:NextNumber() * (b - a + 1))
end

local workspace = I.new("Folder")
workspace.Name = "Workspace"
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, UDim = roblox.UDim, UDim2 = roblox.UDim2,
	Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = require("../../tests/cframe"), Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	Random = RandomStub, workspace = workspace,
	task = { spawn = function(f, ...)
		f(...)
	end, delay = function() end, defer = function() end, wait = function()
		return 0
	end },
	warn = print,
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals.game = { GetService = function(_, name)
	if name == "ReplicatedStorage" then
		return { WaitForChild = function()
			return shared
		end, FindFirstChild = function()
			return nil
		end }
	elseif name == "Workspace" then
		return workspace
	end
	return {}
end }
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))

local args = {}
for _, a in process.args do
	if a ~= "--" then
		table.insert(args, a)
	end
end
local out = args[1] or "tools/blender/out/shots.json"
local what = args[2] or "city"
local askedRank = tonumber(args[3])

local function shapeOf(p): string
	if p:IsA("WedgePart") then
		return "Wedge"
	elseif p:IsA("CornerWedgePart") then
		return "Corner"
	end
	return if p:IsA("Part") then tostring(p.Shape.Name) else "Block"
end
-- (setting Position moves the CFrame in Roblox; @lune/roblox keeps the two apart)
local function cframeOf(p)
	local cf = p.CFrame
	local ok, pos = pcall(function()
		return p.Position
	end)
	if ok and typeof(pos) == "Vector3" and pos.Magnitude > 1e-6 and cf.Position.Magnitude < 1e-6 then
		return CF.new(pos) * (cf - cf.Position)
	end
	return cf
end
local function r2(x)
	return math.floor(x * 1000 + 0.5) / 1000
end
-- which way a spotlight points
local function aim(host, light)
	if light:IsA("PointLight") then
		return nil
	end
	local n = V3.fromNormalId(light.Face)
	local d = cframeOf(host):VectorToWorldSpace(n)
	return { d.X, d.Y, d.Z }
end
local function dump(root)
	local parts, lights, signs = {}, {}, {}
	local parents, nextId = {}, 0
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") then
			local role = p:GetAttribute("WorldRole")
			if p.Transparency < 0.97 then
				if parents[p.Parent] == nil then
					nextId += 1
					parents[p.Parent] = nextId
				end
				local c = { cframeOf(p):GetComponents() }
				for i, v in c do
					c[i] = r2(v)
				end
				table.insert(parts, {
					p.Name, { r2(p.Size.X), r2(p.Size.Y), r2(p.Size.Z) }, c,
					{ math.floor(p.Color.R * 255 + 0.5), math.floor(p.Color.G * 255 + 0.5), math.floor(p.Color.B * 255 + 0.5) },
					p.Material.Name, shapeOf(p), r2(p.Transparency), parents[p.Parent], role or 0, p:GetAttribute("WorldTurn") or 0,
					if p:GetAttribute("WorldCover") then 1 else 0, if p:GetAttribute("WorldHost") then 1 else 0,
				})
			end
		elseif p:IsA("Light") then
			local host = p.Parent
			if host and host:IsA("BasePart") and p.Enabled and p.Brightness > 0.01 then
				local at = cframeOf(host).Position
				table.insert(lights, { at = { at.X, at.Y, at.Z }, color = { p.Color.R, p.Color.G, p.Color.B }, range = p.Range, brightness = p.Brightness, spot = p:IsA("SpotLight") or p:IsA("SurfaceLight"),
					angle = if p:IsA("PointLight") then 360 else p.Angle, lamp = p:GetAttribute("DungeonLamp") == true, key = p:GetAttribute("KeyLight") == true, dir = aim(host, p) })
			end
		elseif p:IsA("Beam") and p.Attachment0 and p.Attachment1 then
			-- (a shaft of light: drawn as a card that faces the camera, fading down)
			local host = cframeOf(p.Attachment0.Parent)
			local a, z = (host * p.Attachment0.CFrame).Position, (host * p.Attachment1.CFrame).Position
			local c = p.Color.Keypoints[1].Value
			table.insert(signs, { beam = true, text = "", from = { a.X, a.Y, a.Z }, to = { z.X, z.Y, z.Z }, w0 = p.Width0, w1 = p.Width1, color = { c.R, c.G, c.B }, clear = p.Transparency.Keypoints[1].Value })
		elseif p:IsA("SurfaceGui") and p.Parent and p.Parent:IsA("BasePart") then
			local label = nil
			for _, d in p:GetDescendants() do
				if d:IsA("TextLabel") and d.Text ~= "" then
					label = d
					break
				end
			end
			-- (a guild's logo is drawn from frames: each one a thin tile on its sign, as Hunter/GuildLogo lays them)
			for _, logo in p:GetChildren() do
				if logo.Name == "GuildLogo" then
					local host = p.Parent
					local face, hs = V3.fromNormalId(p.Face), host.Size
					local side = math.abs(face.X) > 0.5
					local w, h, deep = if side then hs.Z else hs.X, hs.Y, if side then hs.X else hs.Z
					local px = if logo.Size.X.Offset > 0 then logo.Size.X.Offset * h / p.CanvasSize.Y else math.min(w, h)
					local base = cframeOf(host) * CF.new(face * (deep / 2)) * CF.Angles(0, if side then -face.X * math.pi / 2 elseif face.Z > 0.5 then math.pi else 0, 0)
					local cy = (0.5 - logo.Position.Y.Scale) * h
					for _, f in logo:GetChildren() do
						if f:IsA("Frame") then
							local corner = f:FindFirstChildOfClass("UICorner")
							local fw, fh = f.Size.X.Scale * px, f.Size.Y.Scale * px
							local round = corner and corner.CornerRadius.Scale >= 0.45 and math.abs(fw - fh) < 0.05 * fw
							-- (looking at the face, right is -X of a frame that looks out of it)
							local cf = base * CF.new((0.5 - f.Position.X.Scale) * px, cy + (0.5 - f.Position.Y.Scale) * px, -0.02 - f.ZIndex * 0.012) * CF.Angles(0, 0, math.rad(f.Rotation))
							local size = { r2(fw), r2(fh), 0.01 }
							if round then
								cf, size = cf * CF.Angles(0, math.rad(90), 0), { 0.01, r2(fw), r2(fh) }
							end
							local c = { cf:GetComponents() }
							for i, v in c do
								c[i] = if i <= 3 then math.floor(v * 1e5 + 0.5) / 1e5 else v
							end
							parents[logo] = parents[logo] or nextId + 1
							nextId = math.max(nextId, parents[logo])
							table.insert(parts, { "LogoTile", size, c, { math.floor(f.BackgroundColor3.R * 255 + 0.5), math.floor(f.BackgroundColor3.G * 255 + 0.5), math.floor(f.BackgroundColor3.B * 255 + 0.5) }, "SmoothPlastic", if round then "Cylinder" else "Block", 0, parents[logo], 0, 0, 0, 0 })
						end
					end
				end
			end
			if label then
				local host = p.Parent
				local c = { cframeOf(host):GetComponents() }
				table.insert(signs, { text = label.Text, color = { label.TextColor3.R, label.TextColor3.G, label.TextColor3.B }, bg = { label.BackgroundColor3.R, label.BackgroundColor3.G, label.BackgroundColor3.B },
					clear = label.BackgroundTransparency, face = p.Face.Name, size = { host.Size.X, host.Size.Y, host.Size.Z }, cf = c, canvas = { p.CanvasSize.X, p.CanvasSize.Y } })
			end
		end
	end
	return parts, lights, signs
end

-- the light the game sets (nil in a source tree from before Hunter/WorldMoods: world_shots.py has the old numbers)
local Moods = nil
pcall(function()
	Moods = Loader.require(shared.Hunter.WorldMoods)
end)
local function rgb(c)
	return { c.R, c.G, c.B }
end
local function plain(m)
	local t = {}
	for k, v in m do
		t[k] = if typeof(v) == "Color3" then rgb(v) elseif type(v) == "table" then plain(v) else v
	end
	return t
end

local places = {}
local function shot(id, from, to, fov, o)
	local s = { id = id, from = { from.X, from.Y, from.Z }, to = { to.X, to.Y, to.Z }, fov = fov or 70 }
	for k, v in o or {} do
		s[k] = v
	end
	return s
end

if what == "city" then
	local Map = Loader.require(server.HunterLive.Map)
	local root = I.new("Folder")
	local city = Map.build(root)
	local parts, lights, signs = dump(city)
	local L = Map.marks
	local plaza, hq, tv, bridge = L.plaza, L.hq_entrance, L.tv_tower, L.grand_bridge
	local e = Map.HALF
	local shops, home, flats = Map.blockCenter(3, 5), Map.home, Map.blockCenter(3, 2)
	local shed = shops
	for _, site in Map.sites do
		if string.find(site.id, "warehouse_", 1, true) then
			shed = site.pos
			break
		end
	end
	local shots = {
		shot("hq_street", hq + V3.new(34, 6, -62), hq + V3.new(-4, 26, 10)),
		shot("hq_door", hq + V3.new(-6, 6, -26), hq + V3.new(2, 10, 20)),
		shot("spawn", (Map.stops.Association and Map.stops.Association.pos or hq) + V3.new(8, 4, 12), hq + V3.new(0, 12, 0)),
		shot("way", (Map.stops.Association and Map.stops.Association.pos or hq) + V3.new(-16, 4, 9), (Map.stops.Association and Map.stops.Association.pos or hq) + V3.new(30, 2, -3)),
		shot("plaza", hq + V3.new(-60, 7, -24), plaza + V3.new(10, 22, -90)),
		shot("market", L.market_gate + V3.new(34, 7, 5), L.market_gate + V3.new(-200, 9, 0)),
		shot("market_in", L.market_gate + V3.new(-70, 6, 3), L.market_gate + V3.new(-300, 8, 0)),
		shot("street", shops + V3.new(74, 6, 86), shops + V3.new(52, 20, -30)),
		shot("street_down", Map.crossing(7, 5) + V3.new(-9, 6, 40), Map.crossing(7, 5) + V3.new(4, 26, -200)),
		shot("guild", Map.crossing(12, 3) + V3.new(-8, 7, 34), Map.blockCenter(12, 1) + V3.new(10, 110, 0), 72),
		shot("homes", flats + V3.new(74, 6, 80), flats + V3.new(30, 22, -20)),
		shot("home", home + V3.new(34, 6, 16), home + V3.new(-6, 4, -2)),
		shot("station", (L.lineNine or shops) + V3.new(26, 6, -34), (L.lineNine or shops) + V3.new(-4, 10, 26)),
		shot("forge", L.forge + V3.new(17, 4, 12), L.forge + V3.new(-24, 3, -6)),
		shot("industry", shed + V3.new(3, 6, 22), shed + V3.new(-4, 10, -70)),
		shot("river", V3.new(bridge.X - 170, Map.RIVER.promY + 6, (Map.RIVER.wall0 + Map.RIVER.water0) / 2), V3.new(bridge.X, 34, bridge.Z + 20)),
		shot("park", tv + V3.new(-250, 9, -160), tv + V3.new(0, 110, 0)),
		shot("harbor", Map.blockCenter(13, 9) + V3.new(-62, 7, 62), Map.blockCenter(15, 10) + V3.new(0, 26, 0)),
		shot("southbank", Map.crossing(3, 14) + V3.new(-9, 6, 44), Map.crossing(3, 14) + V3.new(16, 20, -120)),
		shot("newtown", Map.crossing(14, 14) + V3.new(-9, 6, 44), Map.crossing(14, 14) + V3.new(20, 24, -120)),
		shot("roof", Map.blockCenter(5, 6) + V3.new(0, 74, 60), Map.blockCenter(12, 1) + V3.new(0, 60, 0)),
		shot("roof_west", Map.blockCenter(2, 9) + V3.new(0, 66, 20), V3.new(-e - 300, 70, 160)),
		shot("edge_street", V3.new(-e + 19, 6, 60), V3.new(-e - 60, 26, -190)),
		shot("edge_north", Map.crossing(5, 0) + V3.new(0, 7, 40), Map.crossing(5, 0) + V3.new(-40, 40, -260)),
		shot("edge_corner", V3.new(e - 40, 6, e - 60), V3.new(e + 200, 50, e + 160)),
		shot("river_end", V3.new(-e + 260, 8, bridge.Z + 6), V3.new(-e - 300, 20, bridge.Z)),
		shot("aerial", plaza + V3.new(-640, 420, 760), plaza + V3.new(60, 40, -140), 60, { far = true }),
		shot("map", V3.new(-200, 2100, 2500), V3.new(0, 0, 60), 58, { far = true }),
	}
	for _, c in Map.routes do
		if c.id ~= "Jeju" and c.id ~= "Saltwind" then
			table.insert(shots, shot("rail_" .. string.lower(string.gsub(c.id, " ", "")), c.center + V3.new(14, 7, 120), c.center + V3.new(0, 26, -120)))
		end
	end
	local moods = {}
	if Moods then
		for _, m in { { "day", 13, "clear" }, { "evening", 17.6, "clear" }, { "night", 22.5, "clear" }, { "rain", 14, "rain" }, { "fog", 9, "fog" } } do
			for _, where in { "city", "jeju", "saltwind" } do
				moods[(if where == "city" then "" else where .. "_") .. m[1]] = plain(Moods.outdoor(where, m[2], m[3]))
			end
		end
	end
	table.insert(places, { id = "city", kind = "city", parts = parts, lights = lights, signs = signs, shots = shots, moods = moods })
	print("city", #parts, "parts", #lights, "lights", #signs, "signs")
elseif what == "places" then
	-- what players own, from the street (Hunter/PlaceLook): six to a street, every kind, by tier
	local PL = Loader.require(shared.Hunter.PlaceLook)
	local rows = {
		{ "market", { { "cafe", 2 }, { "gear_shop", 2 }, { "workshop", 3 }, { "crystal_firm", 1 }, { "clinic", 2 }, { "studio", 2 } } },
		{ "harbor", { { "warehouse", 2 }, { "refinery", 3 }, { "private_gate", 2 }, { "aircraft", 1 }, { "island", 1 }, { "guards", 2 } } },
		{ "guild", { { "training_hall", 2 }, { "lab", 2 }, { "academy", 2 }, { "guild_tower", 2 }, { "holdings", 1 }, { "home_estate", 1 } } },
		{ "grows", { { "workshop", 1 }, { "workshop", 2 }, { "cafe", 1 }, { "fence" }, { "guild_tower", 1, works = true }, { "guild_tower", 3 } } },
	}
	for _, row in rows do
		local root = I.new("Folder")
		for i, q in row[2] do
			local at = CF.new((i - 3.5) * PL.W, 0, 0)
			if q[1] == "fence" then
				PL.fence(root, at, { text = "FOR SALE" })
			else
				PL.outside(root, at, q[1], q[2], { detail = args[3] or "full", name = q[1], owner = "Mina", works = q.works, crest = roblox.Color3.fromRGB(196, 74, 66) })
			end
		end
		local ground = I.new("Part")
		ground.Size, ground.CFrame, ground.Color = V3.new(220, 1, 120), CF.new(0, -0.5, 20), roblox.Color3.fromRGB(120, 122, 126)
		ground.Parent = root
		local parts, lights, signs = dump(root)
		table.insert(places, { id = row[1], kind = "city", parts = parts, lights = lights, signs = signs, shots = {
			shot("left", V3.new(-46, 15, 66), V3.new(-42, 14, 0), 74),
			shot("right", V3.new(46, 15, 66), V3.new(42, 14, 0), 74),
		}, moods = if Moods then { day = plain(Moods.outdoor("city", 13, "clear")) } else {} })
	end
	for id, k in PL.KINDS do
		for t = 1, #k.h do
			local n = {}
			for _, d in { "full", "lite", "far" } do
				table.insert(n, PL.triangles(PL.outside(nil, CF.new(), id, t, { detail = d, works = false }).model))
			end
			print(id, t, table.concat(n, " / "))
		end
	end
elseif what == "logos" then
	-- a guild's logo on its members' own doors (client/PlaceSets does the same)
	local PL, GL = Loader.require(shared.Hunter.PlaceLook), Loader.require(shared.Hunter.GuildLogo)
	local root = I.new("Folder")
	for i, q in { { "guild_tower", 3, "shield.bend.crown.gold.wine" }, { "training_hall", 2, "hex.ring.wolf.ice.indigo" }, { "cafe", 2, "round.plain.paw.wine.cream" } } do
		local logo = GL.read(q[3]) or GL.default(i * 7)
		local set = PL.outside(root, CF.new((i - 2) * PL.W, 0, 0), q[1], q[2], { detail = "full", name = q[1], owner = "Mina", works = false, crest = GL.cloth(logo) })
		for _, d in set.model:GetDescendants() do
			if d:IsA("BasePart") and d.Name == "Banner" then
				d.Color = GL.cloth(logo):Lerp(roblox.Color3.new(0, 0, 0), 0.35)
				GL.on(d, roblox.Enum.NormalId.Back, logo, 110)
			end
		end
	end
	local ground = I.new("Part")
	ground.Size, ground.CFrame, ground.Color = V3.new(220, 1, 120), CF.new(0, -0.5, 20), roblox.Color3.fromRGB(120, 122, 126)
	ground.Parent = root
	local parts, lights, signs = dump(root)
	table.insert(places, { id = "logos", kind = "city", parts = parts, lights = lights, signs = signs, shots = {
		shot("street", V3.new(4, 9, 62), V3.new(0, 15, 0), 72),
		shot("near", V3.new(-30, 14, 46), V3.new(-34, 26, 8), 62),
	}, moods = if Moods then { day = plain(Moods.outdoor("city", 13, "clear")) } else {} })
elseif what == "insides" then
	-- the same places from the inside (Hunter/PlaceInside), with something on the set spots
	local PI = Loader.require(shared.Hunter.PlaceInside)
	local only = args[3]
	for id in PI.ROOM do
		if only and not string.find("," .. only .. ",", "," .. id .. ",", 1, true) then
			continue
		end
		local t = math.min(2, #Loader.require(shared.Hunter.PlaceLook).HEIGHT[id])
		local root = I.new("Folder")
		local p = PI.build(root, V3.new(0, 0, 0), id, t, { owner = "Mina", title = "MINA'S " .. string.upper(string.gsub(id, "_", " ")), crest = roblox.Color3.fromRGB(196, 74, 66) })
		for k, cf in p.spots do
			PI.standing(root, cf, ({ "t_stone_king", "w_x", "f_armour" })[k], { name = "Stone King" })
		end
		if args[4] == "trouble" then
			PI.broken(root, p.trouble, id) -- (what goes wrong: only when asked for)
		end
		local parts, lights, signs = dump(root)
		print(id, t, #parts, "parts", PI.triangles(root), "triangles")
		table.insert(places, { id = id, kind = "dungeon", parts = parts, lights = lights, signs = signs, shots = {
			-- (from the door; a hall and a wing once more, back to where its second floor or room is)
			shot("in", V3.new(p.w * 0.2, 7.4, p.d / 2 - 2), V3.new(-p.w * 0.06, 4.4, -p.d / 2 + 4), 86),
			if p.shape ~= "hangar" then shot("out", V3.new(-p.w * 0.36, 10.5, -p.d / 2 + 4), V3.new(p.w * 0.26, 5, p.d / 2 - 3), 84) else nil,
		}, moods = if Moods then { inside = plain(Moods.interior("home")) } else {} })
	end
elseif what == "guildplaces" then
	-- a guild's hall, lodge and watchtower (Hunter/GuildPlace), new and as far as they go. args[3]: levels
	local GP, GL = Loader.require(shared.Hunter.GuildPlace), Loader.require(shared.Hunter.GuildLogo)
	local PL = Loader.require(shared.Hunter.PlaceLook)
	local logo = GL.read("shield.bend.wolf.gold.wine") or GL.default(7)
	local EYES = {
		hall = { { "in", { 5, 7, -4, 1 }, { -1, 5, 0, -1 }, 84 }, { "back", { -10, 9, 5, -1 }, { 5, 4, -4, 1 }, 84 } },
		lodge = { { "in", { 9, 8, 15, 0 }, { -9, 6, -10, 0 }, 88 }, { "up", { 16, 15, -11, 0 }, { -13, 5, 12, 0 }, 86 } },
		tower = { { "in", { 9, 8, 10, 0 }, { -3, 3.5, -6, 0 }, 86 }, { "deck", { 8, 19, 9, 0 }, { -4, 15, -9, 0 }, 86 } },
	}
	for _, kind in GP.KINDS do
		for _, level in string.split(args[3] or "1,4", ",") do
			local root = I.new("Folder")
			local lv = tonumber(level) or 1
			local p = GP.build(root, V3.new(0, 0, 0), kind, lv, { crest = GL.cloth(logo), lodge = lv > 1 or kind ~= "hall", tower = lv > 1 })
			for _, t in p.tinted do
				t.part.Color = GL.cloth(logo):Lerp(roblox.Color3.fromRGB(44, 48, 58), t.dark)
			end
			for _, f in p.flags do
				for _, face in f.faces do
					GL.on(f.part, face, logo, 60)
				end
			end
			GL.on(p.plate.part, p.plate.face, logo, 60)
			if p.deeds then
				PL.words(p.deeds.part, p.deeds.face, "LEVEL " .. lv .. "\n9 deeds\n6 to level 2", roblox.Color3.fromRGB(236, 230, 218), 40)
			end
			local hd = 18 + lv * 2
			local parts, lights, signs = dump(root)
			print(kind, lv, #parts, "parts", GP.triangles(root), "triangles")
			local shots = {}
			for _, e in EYES[kind] do
				-- (the fourth number: how much of the hall's own half length is added)
				table.insert(shots, shot(e[1], V3.new(e[2][1], e[2][2], e[2][3] + e[2][4] * hd), V3.new(e[3][1], e[3][2], e[3][3] + e[3][4] * hd), e[4]))
			end
			table.insert(places, { id = kind .. level, kind = "dungeon", parts = parts, lights = lights, signs = signs, shots = shots, moods = if Moods then { inside = plain(Moods.interior("home")) } else {} })
		end
	end
elseif what == "shop" then
	-- the corner shop in its court: old Min's, then yours at each tier
	local PL = Loader.require(shared.Hunter.PlaceLook)
	local root = I.new("Folder")
	PL.fence(root, CF.new(-30, 0, 0), { id = "corner_shop", detail = "full", text = "FOR SALE\nCorner Shop\n15 million" })
	for t, name in { "Corner Shop", "24-Hour Store", "Night Market" } do
		PL.outside(root, CF.new(-30 + t * 20, 0, 0), "corner_shop", t, { detail = args[3] or "full", name = name, owner = "Mina", works = false, crest = roblox.Color3.fromRGB(196, 74, 66) })
	end
	local ground = I.new("Part")
	ground.Size, ground.CFrame, ground.Color = V3.new(160, 1, 90), CF.new(0, -0.5, 10), roblox.Color3.fromRGB(150, 146, 138)
	ground.Parent = root
	local parts, lights, signs = dump(root)
	table.insert(places, { id = "shop", kind = "city", parts = parts, lights = lights, signs = signs, shots = {
		shot("street", V3.new(4, 11, 48), V3.new(0, 11, 0), 78),
	}, moods = if Moods then { day = plain(Moods.outdoor("city", 13, "clear")) } else {} })
elseif what == "pieces" then
	-- what stands on set spots, and the four kinds of trouble (Hunter/PlaceInside), in a row
	local PI = Loader.require(shared.Hunter.PlaceInside)
	local root = I.new("Folder")
	for k, item in { "f_armour", "t_stone_king", "f_plant", "f_lamp", "f_books", "f_tank", "f_clock", "f_piano", "f_globe", "f_fountain", "f_statue" } do
		PI.standing(root, CF.new((k - 6) * 6.4, 0, 0) * CF.Angles(0, math.pi, 0), item, { name = "Stone King" })
	end
	for k, id in { "home", "studio", "warehouse", "guards" } do
		PI.broken(root, CF.new((k - 2.5) * 12, 0, 16), id)
	end
	local ground = I.new("Part")
	ground.Size, ground.CFrame, ground.Color = V3.new(120, 1, 80), CF.new(0, -0.5, 0), roblox.Color3.fromRGB(168, 158, 146)
	ground.Parent = root
	local parts, lights, signs = dump(root)
	table.insert(places, { id = "pieces", kind = "city", parts = parts, lights = lights, signs = signs, moods = if Moods then { day = plain(Moods.outdoor("city", 13, "clear")) } else {}, shots = {
		shot("left", V3.new(-20, 8, 20), V3.new(-19, 3.5, 0), 74), shot("right", V3.new(18, 8, 20), V3.new(18, 3.5, 0), 74), shot("trouble", V3.new(0, 10, 38), V3.new(0, 1.5, 15), 62),
	} })
elseif what == "stands" then
	-- what stands out on the halls' floors (HunterLive/DungeonStands), piece by piece, a Hunter's height beside them.
	-- args[3]: "cavern,forge"; two places to a picture
	local Stands = Loader.require(server.HunterLive.DungeonStands)
	local list = string.split(args[3], ",")
	for n = 1, #list, 2 do
		local root = I.new("Folder")
		local x, ids = 0, {}
		for q = n, math.min(n + 1, #list) do
			table.insert(ids, list[q])
			for _, kind in Stands.KIND[list[q]] do
				local function put(solid: boolean)
					return function(size, cf, color, mat, name, shape, shadow, _long, clear)
						local p = I.new("Part")
						if shape then
							p.Shape = shape
						end
						p.Name, p.Anchored, p.CanCollide, p.CastShadow = name, true, solid, shadow == true
						p.Size, p.CFrame, p.Color, p.Material, p.Transparency = size, cf, color, mat or roblox.Enum.Material.SmoothPlastic, clear or 0
						p.Parent = root
					end
				end
				local c = { solid = put(true), deco = put(false), lamp = function(cf, size, color, range)
					put(false)(V3.new(size, size, size), cf, color, roblox.Enum.Material.Neon, "Glow", roblox.Enum.PartType.Ball)
					local l = I.new("PointLight")
					l.Color, l.Range, l.Brightness = color, range or 32, 1.6
					l.Parent = root:GetChildren()[#root:GetChildren()]
				end }
				kind[5](c, CF.new(x + kind[1], 0, 0))
				print(list[q], string.format("half %d by %d, %d parts, %d tall", kind[1], kind[2], kind[3], kind[4]))
				x += kind[1] * 2 + 5
			end
		end
		local man = I.new("Part")
		man.Size, man.CFrame, man.Color = V3.new(2, 5, 1), CF.new(-2, 2.5, -4), roblox.Color3.fromRGB(90, 130, 200)
		man.Parent = root
		local floor = I.new("Part")
		floor.Size, floor.CFrame, floor.Color = V3.new(x + 60, 1, 90), CF.new(x / 2, -0.5, 0), roblox.Color3.fromRGB(84, 80, 88)
		floor.Parent = root
		local parts, lights, signs = dump(root)
		local mid = V3.new((x - 5) / 2, 5, 0)
		table.insert(places, { id = table.concat(ids, "_"), kind = "city", parts = parts, lights = lights, signs = signs, moods = if Moods then { day = plain(Moods.outdoor("city", 13, "clear")) } else {}, shots = {
			shot("a", mid + V3.new(-4, 9, -(x * 0.62 + 6)), mid, 58),
		} })
	end
elseif what == "smithy" then
	-- the forge by tier, and the enchanting circle with stones in its sockets (Hunter/ForgePlace)
	local FP = Loader.require(shared.Hunter.ForgePlace)
	local R6 = Loader.require(shared.Hunter.R6Rig)
	for t = 1, 3 do
		local root = I.new("Folder")
		local set = FP.forge(root, CF.new(0, 0, 0), t, {})
		local okR, why = pcall(function()
			local rig = R6.build(FP.SMITH.look, { npc = true, civilian = true, weapon = false })
			FP.hammer(rig)
			for _, d in rig:GetDescendants() do
				if d:IsA("BasePart") then
					d.CFrame = set.smith * d.CFrame -- (Lune's models have no PivotTo)
				end
			end
			rig.Parent = root
		end)
		if not okR then
			print("no smith:", why)
		end
		local parts, lights, signs = dump(root)
		print("forge", t, FP.triangles(set.model), "triangles", #parts, "parts")
		table.insert(places, { id = "forge" .. t, kind = "dungeon", parts = parts, lights = lights, signs = signs, shots = {
			shot("front", V3.new(1.5, 6.2, 12), V3.new(-0.6, 4, -4), 66),
			shot("near", V3.new(4.5, 5.6, 6.5), V3.new(-1.6, 3.2, -2.5), 62),
		}, moods = if Moods then { inside = plain(Moods.interior("home")) } else {} })
	end
	do
		-- the stall in the street (near and far), a home's corner, and what only the best forge has
		local root = I.new("Folder")
		local set = FP.stall(root, CF.new(0, 0, 0), 2, {})
		FP.stall(root, CF.new(24, 0, 0), 2, { far = true })
		FP.stall(root, CF.new(-20, 0, 0), 2, { room = true })
		local rig = R6.build(FP.SMITH.look, { npc = true, civilian = true, weapon = false })
		FP.hammer(rig)
		for _, d in rig:GetDescendants() do
			if d:IsA("BasePart") then
				d.CFrame = set.smith * d.CFrame
			end
		end
		rig.Parent = root
		local fire = FP.beacon(root, CF.new(48, 8, 0), {})
		FP.beacon(root, CF.new(62, 8, 0), { far = true })
		print("stall", FP.triangles(set.model), "beacon", FP.triangles(fire.model))
		local parts, lights, signs = dump(root)
		table.insert(places, { id = "stall", kind = "dungeon", parts = parts, lights = lights, signs = signs, shots = {
			shot("street", V3.new(3, 6.2, 14), V3.new(0, 5.4, -2), 66),
			shot("all", V3.new(20, 14, 52), V3.new(20, 7, 0), 74),
		}, moods = if Moods then { inside = plain(Moods.interior("home")) } else {} })
	end
	local root = I.new("Folder")
	local set = FP.circle(root, CF.new(0, 0, 0), { slots = 5 })
	local cols = { { 255, 120, 60 }, { 122, 170, 255 }, { 84, 220, 236 }, { 214, 30, 52 } }
	for i, c in cols do
		FP.crystal(root, set.sockets[i], roblox.Color3.fromRGB(c[1], c[2], c[3]), i + 1)
	end
	print("circle", FP.triangles(root), "triangles")
	local parts, lights, signs = dump(root)
	table.insert(places, { id = "circle", kind = "dungeon", parts = parts, lights = lights, signs = signs, shots = {
		shot("front", V3.new(2, 8.5, 15), V3.new(0, 2.6, -1), 58),
	}, moods = if Moods then { inside = plain(Moods.interior("home")) } else {} })
elseif what == "furniture" then
	-- the set pieces a player buys (Hunter/PlaceInside.standing), nine of them against a wall
	local PI = Loader.require(shared.Hunter.PlaceInside)
	local root = I.new("Folder")
	for k, item in { "f_records", "f_cat", "f_telescope", "f_arcade", "f_drinks", "f_crystal", "f_throne", "f_plant", "f_globe" } do
		PI.standing(root, CF.new((k - 5) * 5.6, 0, 0) * CF.Angles(0, math.pi, 0), item, { name = "" })
	end
	for _, q in { { V3.new(60, 1, 40), V3.new(0, -0.5, 16), roblox.Color3.fromRGB(158, 118, 82) }, { V3.new(60, 14, 1), V3.new(0, 7, -2.4), roblox.Color3.fromRGB(176, 190, 170) } } do
		local p = I.new("Part")
		p.Size, p.CFrame, p.Color = q[1], CF.new(q[2]), q[3]
		p.Parent = root
	end
	local parts, lights, signs = dump(root)
	table.insert(places, { id = "furniture", kind = "city", parts = parts, lights = lights, signs = signs, moods = if Moods then { day = plain(Moods.outdoor("city", 13, "clear")) } else {}, shots = {
		shot("left", V3.new(-11, 6.4, 20), V3.new(-11, 3.6, 0), 62), shot("right", V3.new(11, 6.4, 20), V3.new(11, 3.6, 0), 62),
	} })
elseif what == "homes" then
	-- the inside of each home (Hunter/HomePlans): coming in, and the whole floor with its roof off.
	-- args: which homes ("1,2,3"; all of them if left out), how many rooms added, how it is done up (0..3), its colours
	local Homes = Loader.require(server.HunterLive.Homes)
	local PI = Loader.require(shared.Hunter.PlaceInside)
	local FP = Loader.require(shared.Hunter.ForgePlace)
	local HL = Loader.require(shared.Hunter.HomeLook)
	local only, added = args[3], tonumber(args[4]) or 3
	for tier = 0, Homes.TOP do
		if only and only ~= "all" and not string.find("," .. only .. ",", "," .. tier .. ",", 1, true) then
			continue
		end
		local root = I.new("Folder")
		local m, p = Homes.build(root, tier, V3.new(0, 0, 0), added, { finish = tonumber(args[5]), look = args[6], logo = "shield.bend.flame.gold.wine", ride = "gw_ride_sports", crest = roblox.Color3.fromRGB(196, 74, 66), owner = "MINA" })
		if Homes.dressBoard then
			local HD = Loader.require(shared.Games.BitLeveling.Homes)
			local nid = HL.ORDER[math.min(6, tier + 1)]
			Homes.dressBoard(p, { title = HD[nid].name, line = "$" .. HD[nid].price, adds = HD[nid].adds }, nid)
		end
		for k, cf in p.spots do
			PI.standing(root, cf, ({ "t_stone_king", "t_tide", "t_ash_queen", "f_clock", "t_tide", "f_globe", "t_moth" })[k], { name = "Stone King" })
		end
		for _, d in m:GetDescendants() do
			if d.Name == "ForgeBench" then
				FP.stall(root, d.CFrame * CF.new(0, -0.7, 0), Homes.forgeTier(tier, added), { room = true, lights = false })
			end
		end
		local moods = if Moods then { inside = plain(Moods.interior("home")) } else {}
		local s = p.spawn
		local parts, lights, signs = dump(root)
		print("home", tier, #parts, "parts", PI.triangles(root), "triangles")
		local at = (s * CF.new(0, 3.4, 3)).Position
		-- (and from a corner of its biggest room)
		local big = nil
		for _, r in p.plan.rooms do
			if not r.out and (big == nil or (r.x1 - r.x0) * (r.z1 - r.z0) > (big.x1 - big.x0) * (big.z1 - big.z0)) then
				big = r
			end
		end
		-- (the corner with the least standing in the way of it)
		local corner, least = V3.new(0, 0, 0), math.huge
		if big then
			local mid = V3.new((big.x0 + big.x1) / 2, (big.y or 0) + 5, (big.z0 + big.z1) / 2)
			for _, c in { V3.new(big.x1 - 2, (big.y or 0) + 7.4, big.z1 - 2), V3.new(big.x0 + 2, (big.y or 0) + 7.4, big.z1 - 2), V3.new(big.x1 - 2, (big.y or 0) + 7.4, big.z0 + 2), V3.new(big.x0 + 2, (big.y or 0) + 7.4, big.z0 + 2) } do
				local n = 0
				for _, d in root:GetDescendants() do
					if d:IsA("BasePart") and d.Transparency < 1 and d.Size.Magnitude < 30 then
						for i = 0, 5 do
							local at_ = c:Lerp(mid, i / 9)
							local l = d.CFrame:PointToObjectSpace(at_)
							if math.abs(l.X) < d.Size.X / 2 + 1 and math.abs(l.Y) < d.Size.Y / 2 + 1 and math.abs(l.Z) < d.Size.Z / 2 + 1 then
								n += 6 - i
							end
						end
					end
				end
				if n < least then
					corner, least = c, n
				end
			end
		end
		table.insert(places, { id = "home" .. tier, kind = "dungeon", parts = parts, lights = lights, signs = signs, moods = moods, shots = {
			shot("in", at, (s * CF.new(if tier == 0 then -8 else -2, 0.6, -20)).Position, 84),
			if big then shot("big", corner, V3.new((big.x0 + big.x1) / 2, (big.y or 0) + 4.2, (big.z0 + big.z1) / 2), 84) else nil,
		} })
		-- (the roof off: everything under eleven high, and nothing of the view)
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") and (d.Name == "Ceiling" or string.sub(d.Name, 1, 4) == "View" or string.sub(d.Name, 1, 4) == "Lamp" or d.CFrame.Position.Y - d.Size.Y / 2 > (if tier == 2 then 17 else 11.6)) then
				d:Destroy()
			elseif d:IsA("BasePart") and d.Name == "Wall" and d.CFrame.Position.Y + d.Size.Y / 2 > 9 and tier ~= 2 then
				local lo = d.CFrame.Position.Y - d.Size.Y / 2
				if lo > 8 then
					d:Destroy()
				else
					d.Size = V3.new(d.Size.X, 9 - lo, d.Size.Z)
					d.CFrame = CF.new(d.CFrame.Position.X, (9 + lo) / 2, d.CFrame.Position.Z)
				end
			end
		end
		local cut, _, cutSigns = dump(root)
		local x0, z0, x1, z1 = Loader.require(shared.Hunter.RoomShell).bounds(p.plan)
		local mid, far = V3.new((x0 + x1) / 2, 0, (z0 + z1) / 2), math.max(x1 - x0, (z1 - z0) * 1.25)
		table.insert(places, { id = "cut" .. tier, kind = "city", parts = cut, lights = {}, signs = cutSigns, moods = if Moods then { day = plain(Moods.outdoor("city", 13, "clear")) } else {}, shots = {
			shot("above", mid + V3.new(far * 0.1, far * 0.86, far * 0.62), mid + V3.new(0, 0, far * 0.04), 58),
		} })
	end
elseif what == "homesout" then
	-- the six homes from the street (Hunter/HomeLook): just bought, and with every room added
	local HL = Loader.require(shared.Hunter.HomeLook)
	for i, id in HL.ORDER do
		if args[4] and args[4] ~= id then
			continue
		end
		for _, lv in { 1, 2, 4 } do
			if (tonumber(args[3]) or lv) ~= lv or (lv == 2 and not args[4]) then
				continue
			end
			local root = I.new("Folder")
			HL.outside(root, CF.new(0, 0, 0), id, lv, { detail = "full", name = Loader.require(shared.Games.BitLeveling.Homes)[id].name, owner = "Mina", crest = roblox.Color3.fromRGB(196, 74, 66), works = lv == 1 and not args[4], finish = if args[4] then lv - 1 else 0 })
			if args[4] and lv == 4 then
				local GL = Loader.require(shared.Hunter.GuildLogo)
				for _, d in root:GetDescendants() do
					if d:IsA("BasePart") and d.Name == "Banner" then
						GL.on(d, roblox.Enum.NormalId.Back, "shield.bend.crown.gold.wine", 110)
					end
				end
			end
			local ground = I.new("Part")
			ground.Size, ground.CFrame, ground.Color = V3.new(220, 1, 160), CF.new(0, -0.5, 20), roblox.Color3.fromRGB(150, 150, 146)
			ground.Parent = root
			local z = HL.SIZE[id]
			local parts, lights, signs = dump(root)
			local far = math.max(z.w * 0.62, z.h * 0.76)
			table.insert(places, { id = "out" .. i .. (if lv == 1 then "a" elseif lv == 4 then "b" else "ab"), kind = "city", parts = parts, lights = lights, signs = signs, shots = {
				shot("street", V3.new(far * 0.42, math.max(9, z.h * 0.3), 18 + far), V3.new(0, z.h * 0.46, 0), 62),
			}, moods = if Moods then { day = plain(Moods.outdoor("city", 13, "clear")) } else {} })
		end
		local n = {}
		for _, d in { "full", "lite", "far" } do
			table.insert(n, HL.triangles(HL.outside(nil, CF.new(), id, 4, { detail = d, name = "x", owner = "Mina" }).model))
		end
		print(id, table.concat(n, " / "))
	end
elseif what == "shows" or what == "rides" or what == "own" then
	-- what each of the six layouts met most is remembered by (HunterLive/DungeonShow and client/DungeonShow),
	-- caught in the middle of it. args[3]: which ones; args[4]: a rank
	local function nothing() end
	Loader.overrides["src/client/CombatFx.luau"] = setmetatable({}, { __index = function()
		return nothing
	end })
	Loader.overrides["src/client/WorldSfx.luau"] = setmetatable({}, { __index = function()
		return nothing
	end })
	roblox.implementMethod("Model", "PivotTo", function(m: any, to: any)
		local pivot = m.PrimaryPart.CFrame
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.CFrame = to * pivot:ToObjectSpace(d.CFrame)
			end
		end
	end)
	local frame = nil
	local eye = { CFrame = CF.new() } -- (the camera of the picture)
	local services: any = {
		Workspace = { CurrentCamera = eye },
		RunService = { RenderStepped = { Connect = function(_, f: any)
			frame = f
			return { Disconnect = function()
				frame = nil
			end }
		end } },
		TweenService = { Create = function(_, p: any, _i: any, props: any)
			return { Play = function()
				for k, v in props do
					p[k] = v
				end
			end }
		end },
	}
	local get = Loader.globals.game.GetService
	Loader.globals.game = { GetService = function(self: any, name: string)
		return services[name] or get(self, name)
	end }
	Loader.globals.TweenInfo = { new = function()
		return {}
	end }
	local DB = Loader.require(server.HunterLive.DungeonBuilder)
	local Show = Loader.require(server.HunterLive.DungeonShow)
	local View = Loader.require(client.DungeonShow)
	local R6 = Loader.require(shared.Hunter.R6Rig)
	local PL = Loader.require(shared.Hunter.PersonLooks)
	local SIX = {
		{ "weights", "branch", "manor" }, { "stone", "maze", "tomb" }, { "keeper", "hub", "crypt" }, { "star", "field", "cavern" }, { "lift", "descent", "mine" }, { "flood", "linear", "cavern" },
	}
	local RideView = nil
	if what == "rides" then
		-- (the halls that go somewhere: HunterLive/DungeonRide and client/DungeonRide, one of each)
		RideView = Loader.require(client.DungeonRide)
		SIX = {
			{ "cart", "linear", "mine" }, { "train", "linear", "subway" }, { "barge", "linear", "ruin" }, { "sled", "linear", "ice" },
			{ "wagon", "linear", "fort" }, { "slag", "descent", "forge" }, { "raft", "islands", "skyisle" }, { "belt", "linear", "toybox" },
		}
	end
	local OwnView, OwnG = nil, nil
	if what == "own" then
		OwnView = Loader.require(client.DungeonOwnFx)
		SIX = {}
		for _, place in string.split(args[3], ",") do
			table.insert(SIX, { place, "linear", place })
		end
	end
	for k, row in SIX do
		local id, kind, theme = row[1], row[2], row[3]
		if args[3] and args[3] ~= "all" and not string.find("," .. args[3] .. ",", "," .. id .. ",", 1, true) then
			continue
		end
		local rank = tonumber(args[4]) or if RideView or OwnView then math.max(2, DB.Types.byId[theme].ranks[1]) else 2
		local world = I.new("Model")
		local stages = DB.plan({ theme = theme, kind = "raid", rank = rank, seed = 7 + k, layout = kind, ride = RideView ~= nil, stages = { { kind = "halls" }, { kind = "boss", boss = "minotaur" } } })
		local layout = DB.build({ theme = theme, rank = rank, seed = 7 + k, origin = V3.new(0, 0, 0), parent = world, stages = stages })
		local inst: any = { id = 1, theme = theme, layout = layout, rooms = {}, rank = rank }
		for i, e in layout.rooms do
			local st = stages[i]
			table.insert(inst.rooms, { index = i, kind = if st.kind == "boss" then "boss" else "halls", layout = e, event = st.event, mid = st.mid, group = e.group, alt = e.alt, state = "wait" })
		end
		local folk, cues = {}, {}
		local X = {
			standing = function()
				return folk
			end,
			at = function(p: any)
				return p.at
			end,
			hp = function()
				return if OwnView then 1 else 0
			end,
			send = function(_i: any, _fx: string, d: any)
				table.insert(cues, d)
			end,
			say = nothing, mark = nothing, hurt = nothing, dmg = function()
				return 1
			end,
			outdoors = function()
				return DB.describe(theme).outdoors == true
			end,
			knock = nothing,
		}
		local S = Show.install(X)
		local why = if RideView or OwnView then nil else S.place(inst, id)
		if OwnView then
			local Turns = Loader.require(server.HunterLive.DungeonTurns)
			OwnG = Turns.install(X).G.own
		end
		local s = inst.show
		if RideView then
			for _, r in inst.rooms do
				s = if r.event == "ride" then { room = r } else s
			end
			why = "no ride in it"
		elseif OwnView then
			for _, r in inst.rooms do
				if r.kind == "halls" and r.event ~= "ride" and #r.layout.spawns > 8 and not (s and s.room.event == nil and r.event) then
					s = { room = r }
				end
			end
		end
		if not s then
			print(id, theme, "nothing:", why)
			continue
		end
		local function hunter(at: any, look: any, n: number)
			local ok, err = pcall(function()
				local rig = R6.build(PL.of and PL.of({ id = "show" .. n }) or {}, { npc = true, weapon = n % 2 == 1, rank = 2 + n })
				local to = CF.lookAt(at + V3.new(0, 3, 0), V3.new(look.X, at.Y + 3, look.Z))
				for _, d in rig:GetDescendants() do
					if d:IsA("BasePart") then
						d.CFrame = to * d.CFrame
					end
				end
				rig.Parent = world
			end)
			if not ok then
				print("no hunter:", string.sub(tostring(err), 1, 120))
			end
		end
		local clock = 100
		local function tick(n: number)
			for _ = 1, n do
				clock += 0.25
				S.tick(inst, clock, 0.25)
			end
		end
		-- (the client's half: every cue so far, played for that many seconds)
		local function play(secs: number)
			for _, d in cues do
				View.play(d, { root = world })
			end
			cues = {}
			for _ = 1, math.floor(secs * 30) do
				if frame then
					frame(1 / 30)
				end
			end
		end
		local shots = {}
		local L = (s.room or inst.rooms[2]).layout
		if RideView then
			-- (four moments of it: under way, the log, the fork, the treasure track)
			local c = V3.new(L.center.X, L.floorY, L.center.Z)
			local D = L.size.Y
			eye.CFrame = CF.new(c + V3.new(0, 12, D * 0.4))
			local function cue(w: string, d: any)
				d.what, d.id, d.room, d.kind, d.wide = w, 1, 1, L.ride, L.wide
				d.at, d.size = { c.X, c.Y, c.Z }, { L.size.X, L.height, D }
				RideView.play(d, { root = world })
			end
			local moment = args[5] or "log"
			cue("go", { since = 5 })
			play(3)
			if moment == "log" then
				cue("log", { wait = 1, secs = 2.3 })
				play(1.75)
			elseif moment == "fork" then
				cue("fork", { secs = 7 })
				play(0.6)
			elseif moment == "gold" or moment == "quick" then
				cue("took", { side = if moment == "gold" then -1 else 1 })
				play(1.4)
			end
			hunter(c + V3.new(-5, 0, D * 0.24), c - V3.new(5, 0, D), 1)
			hunter(c + V3.new(9, 0, D * 0.16), c - V3.new(-9, 0, D), 2)
			table.insert(shots, shot(id .. "_" .. moment, c + V3.new(3, 13, D * 0.24 + 24), c + V3.new(-2, 3, -D * 0.12), 78))
			table.insert(shots, shot(id .. "_side", c + V3.new(-L.size.X * 0.34, 11, D * 0.32), c + V3.new(L.size.X * 0.7, -2, -D * 0.18), 78))
		elseif OwnView then
			local e = Loader.require(server.HunterLive.DungeonOwn).OF[theme]
			local room = s.room
			room.monsters, room.turn = {}, { id = "own", own = e }
			local c = V3.new(L.center.X, L.floorY, L.center.Z)
			folk = { { at = c + V3.new(0, 3, L.size.Y * 0.3) } }
			OwnG.wake(inst, room, room.turn, 100)
			for t = 1, 12 do
				room.monsters = if e.how == "tide" then { { boss = true, hum = { Health = 1, MaxHealth = 1 }, model = { PrimaryPart = { Position = c, CFrame = CF.new(c) } }, def = {}, leaveBe = true } } else {}
				OwnG.step(inst, room, room.turn, 100 + t * 0.25, 0.25)
			end
			for _, d in cues do
				if d.what ~= "tide" or not s.tide then
					s.tide = s.tide or d.what == "tide"
					OwnView.play(d, { root = world })
				end
			end
			for _ = 1, math.floor((if e.how == "tide" then 2.75 elseif e.how == "swing" then 1.42 else 1.4) * 30) do
				if frame then
					frame(1 / 30)
				end
			end
			hunter(c + V3.new(-7, 0, math.min(L.size.Y * 0.3, 40)), c, 1)
			hunter(c + V3.new(14, 0, math.min(L.size.Y * 0.2, 28)), c, 2)
			table.insert(shots, shot("a", c + V3.new(4, 14, math.min(L.size.Y * 0.44, 62)), c + V3.new(0, 8, 0), 80))
		elseif id == "weights" then
			s.room.state = "cleared"
			folk = { { at = s.spots[1] + V3.new(0, 3, 0) } }
			tick(9)
			hunter(s.spots[1] + V3.new(0, 0.8, 0), s.frame.Position, 1)
			hunter((s.frame * CF.new(5, 0, 15)).Position, s.frame.Position, 2)
			table.insert(shots, shot("weights", (s.frame * CF.new(12, 11, 50)).Position, (s.frame * CF.new(-2, 8, 0)).Position, 74))
		elseif id == "stone" then
			s.room.state = "active"
			tick(10)
			play(1.6 + (s.first + 2) / 36)
			local at = s.way + s.dir * 24
			hunter(at, at + s.dir * 20, 1)
			table.insert(shots, shot("stone", s.way + s.dir * 44 + V3.new(-s.dir.Z, 0, s.dir.X) * 7 + V3.new(0, 7, 0), s.way + V3.new(0, 6, 0), 74))
		elseif id == "keeper" then
			local kp = s.keepers[1]
			kp.group.done = args[5] == "open" and kp.group.need or math.max(1, kp.group.need - 1)
			tick(1)
			if args[5] == "open" then
				for _, d in kp.group.doors do
					d:Destroy()
				end
			end
			hunter((kp.frame * CF.new(-5, 0, 26)).Position, kp.frame.Position, 1)
			table.insert(shots, shot("keeper", (kp.frame * CF.new(9, 9, 56)).Position, (kp.frame * CF.new(0, 18, 0)).Position, 74))
		elseif id == "star" then
			local r = inst.rooms[2]
			s.room, s.spot, s.lands = r, r.layout.center, 0
			r.state = "active"
			s.at = 0
			tick(1)
			play(0.1)
			local c = r.layout.center
			hunter(c + V3.new(12, 0, 14), c, 1)
			hunter(c + V3.new(-15, 0, 10), c, 2)
			table.insert(shots, shot("star", c + V3.new(8, 11, 48), c + V3.new(0, 8, 0), 74))
		else
			s.room.state = "active"
			local c = V3.new(L.center.X, L.floorY, L.center.Z)
			-- (from where the most of the hall is in view)
			local best, room_ = nil, -1
			for k = 0, 23 do
				local a = k * math.pi / 12
				local d = V3.new(math.sin(a) * L.size.X * 0.36, 0, math.cos(a) * L.size.Y * 0.38)
				local least = 99
				for t = 0, 1.2, 0.05 do
					local q = c + d * (1 - t)
					for _, o in L.obstacles or {} do
						least = math.min(least, math.sqrt((o.x - q.X) ^ 2 + (o.z - q.Z) ^ 2) - o.r)
					end
				end
				if least > room_ then
					best, room_ = d, least
				end
			end
			local from = c + best + V3.new(0, 12, 0)
			eye.CFrame = CF.new(from)
			for _ = 1, if id == "flood" then 5 else 2 do
				tick(18)
				play(4.5)
			end
			if id == "flood" then
				View.play({ what = "wave", at = { c.X, c.Y, c.Z }, size = { L.size.X, 40, L.size.Y }, way = 1, id = 1 }, { root = world })
				play(1.7)
			end
			hunter(c + best * 0.3 + V3.new(best.Z, 0, -best.X).Unit * 7, c - best, 1)
			hunter(c + best * 0.1 - V3.new(best.Z, 0, -best.X).Unit * 9, c - best, 2)
			table.insert(shots, shot(id, from, c - best * 0.4 + V3.new(0, 6, 0), 78))
		end
		local parts, lights, signs = dump(world)
		local tint = layout.model:GetAttribute("RoomTint")
		table.insert(places, { id = "show_" .. id, kind = "dungeon", tint = tint and rgb(tint), parts = parts, lights = lights, signs = signs, shots = shots, rank = rank,
			moods = if Moods then { inside = plain(Moods.dungeon(theme, tint)) } else {} })
		print(id, theme, #parts .. " parts", "in the hall: " .. #L.holder:GetDescendants(), "running: " .. table.concat(View.running(), ","))
		View.stop()
		world:Destroy()
	end
else
	local DB = Loader.require(server.HunterLive.DungeonBuilder)
	local BossScenes = Loader.require(shared.Games.BitLeveling.BossScenes)
	local Walls, Art = nil, nil
	pcall(function()
		Walls = Loader.require(client.ChamberWalls)
	end)
	pcall(function()
		Art = Loader.require(client.ChamberArt)
	end)
	local BOSS = { cavern = "goblin_chief", mine = "kobold_tunnel_boss", nest = "brood_mother", fort = "orc_warlord", crypt = "bone_captain", ruin = "naga_matriarch", grove = "elf_huntmaster", ice = "frost_bear", forge = "forge_lord", hive = "hive_matron", throne = "demon_noble", snowfield = "frost_jarl", ridge = "wyvern_queen", lair = "dragonkin_tyrant" }
	local rankOf = {}
	for _, t in DB.Types.list do
		if t.ranks and t.ranks[1] then
			rankOf[t.id] = t.ranks[1]
			BOSS[t.id] = BOSS[t.id] or DB.Types.bossFor(t.id, t.ranks[1], false)
		end
	end
	local list = if what == "dungeons" then DB.themes else string.split(what, ",")
	for _, theme in list do
		local world = I.new("Model")
		local boss = BOSS[theme]
		local rank = askedRank or (boss and BossScenes.bosses[boss] and BossScenes.bosses[boss].rank) or rankOf[theme] or 3
		local street = theme == "street"
		local stages = if street then { { kind = "break" } } else DB.plan({ theme = theme, kind = "raid", rank = rank, seed = tonumber(process.env.SHOT_SEED) or 7, layout = process.env.SHOT_LAYOUT, drop = process.env.SHOT_DROP ~= nil or nil, ride = if process.env.SHOT_DROP then false else nil, stages = { { kind = "halls", boss = "halls_c" }, { kind = "boss", boss = boss } } })
		if process.env.SHOT_PLAIN then -- (its own halls with nothing happening in them: how each is dressed)
			for _, st in stages do
				st.event, st.ride = nil, nil
			end
		end
		local layout = DB.build({ theme = theme, rank = rank, seed = tonumber(process.env.SHOT_SEED) or 7, origin = V3.new(0, 0, 0), parent = world, stages = stages })
		local shots = {}
		for i, room in layout.rooms do
			local w, d = room.size.X, room.size.Y
			local zn = room.center.Z + d / 2
			if i <= 4 or room.bossSpot then
				local id = if room.bossSpot then "boss" else "room" .. i
				table.insert(shots, shot(id, V3.new(room.center.X + math.min(9, w * 0.12), room.floorY + 9, zn - math.min(12, d * 0.1)), V3.new(room.center.X - w * 0.05, room.floorY + 8, zn - d * 0.72), 74))
			end
		end
		-- ("pit": a hall whose floor ends in places, from its way in and from up in a corner; "fork": the two doors of
		-- one, from the middle of the hall before them; "stair": the way up to the boss)
		for i, room in layout.rooms do
			local w, d = room.size.X, room.size.Y
			local zn = room.center.Z + d / 2
			if room.pits then
				table.insert(shots, shot("pit", V3.new(room.center.X + 5, room.floorY + 11, zn - 10), V3.new(room.center.X - 3, room.floorY + 1, zn - d * 0.55), 78))
				table.insert(shots, shot("pitdown", V3.new(room.center.X - w * 0.36, room.floorY + 22, zn - d * 0.14), V3.new(room.center.X + w * 0.1, room.floorY - 4, zn - d * 0.55), 80))
			end
			if room.alt and i > 1 then
				local from = layout.rooms[i - 1]
				table.insert(shots, shot("fork", V3.new(from.center.X + 2, from.floorY + 10, from.center.Z + from.size.Y * 0.12), V3.new(from.center.X, from.floorY + 13, from.center.Z - from.size.Y / 2), 72))
			end
			if room.bossSpot and i > 1 then
				local near = room.near or V3.new(room.center.X, room.floorY, zn)
				table.insert(shots, shot("stair", V3.new(near.X + 4, near.Y - (near.Y - layout.rooms[i - 1].floorY) + 9, layout.rooms[i - 1].center.Z - layout.rooms[i - 1].size.Y / 2 + 14), V3.new(near.X, near.Y + 9, near.Z), 70))
			end
		end
		-- ("look1" to "look4": down over a hall from under its roof, in one of its corners: how its floor is laid out)
		for i = 1, math.min(4, #layout.rooms) do
			local room = layout.rooms[i]
			if not room.bossSpot then
				local w, d = room.size.X, room.size.Y
				table.insert(shots, shot("look" .. i, V3.new(room.center.X - w * 0.4, room.floorY + 25, room.center.Z + d * 0.43), V3.new(room.center.X + w * 0.08, room.floorY - 3, room.center.Z - d * 0.05), 84))
			end
		end
		-- ("hall": from the way through, as high as a player's camera is, where the most of what stands out on a
		-- hall's floor is in view: server/HunterLive/DungeonStands)
		do
			local best, cam, look = 0, nil, nil
			for i, room in layout.rooms do
				if room.bossSpot or room.kind ~= "halls" then
					continue
				end
				local walls = {}
				local model = layout.model:FindFirstChild("Room" .. i)
				for _, d in if model then model:GetDescendants() else {} do
					if d:IsA("BasePart") and d.CanCollide and d.Size.Y > 13 and math.max(d.Size.X, d.Size.Z) > 10 then
						table.insert(walls, d)
					end
				end
				local function open(a: any, b: any): boolean
					for t = 0.04, 0.8, 0.04 do
						local at = a + (b - a) * t
						for _, w in walls do
							local l = w.CFrame:PointToObjectSpace(at)
							if math.abs(l.X) < w.Size.X / 2 + 2 and math.abs(l.Y) < w.Size.Y / 2 + 1 and math.abs(l.Z) < w.Size.Z / 2 + 2 then
								return false
							end
						end
					end
					return true
				end
				local zn, d = room.center.Z + room.size.Y / 2, room.size.Y
				for k = 0.08, 0.6, 0.04 do
					for _, off in { 0, -9, 9 } do
						local from = V3.new(room.center.X + off, room.floorY + 13, zn - d * k)
						local seen, mid = 0, V3.new(0, 0, 0)
						for _, q in room.stands or {} do
							local to = q.at + V3.new(0, 7, 0)
							local dz, dx = from.Z - to.Z, math.abs(from.X - to.X)
							if dz > 34 and dx < dz * 0.8 and open(from, to) then
								local worth = 60 / math.max(60, dz)
								seen += worth
								mid += to * worth
							end
						end
						if seen > best + 0.01 then
							best, cam, look = seen, from, mid / seen
						end
					end
				end
			end
			if cam then
				table.insert(shots, shot("hall", cam, V3.new(look.X, look.Y - 2, look.Z), 76))
			end
			for _, room in layout.rooms do
				if room.bossSpot then
					local w, d = room.size.X, room.size.Y
					table.insert(shots, shot("arena", V3.new(room.center.X + 6, room.floorY + 15, room.center.Z + d / 2 - 16), V3.new(room.center.X - 2, room.floorY + 7, room.center.Z - d * 0.2), 78))
				end
			end
		end
		-- ("coin1" to "coin3": the lucky coins, from the way through: server/HunterLive/DungeonCoins; "last": the hall before
		-- the boss, its door and the fires up to it: server/HunterLive/DungeonLast)
		if not street then
			local inst: any = { id = 7, raid = true, layout = layout, rooms = {} }
			for i, e in layout.rooms do
				local st = stages[i]
				table.insert(inst.rooms, { index = i, kind = if st.kind == "boss" then "boss" else "halls", layout = e, event = st.event, mid = st.mid, alt = e.alt })
			end
			Loader.require(server.HunterLive.DungeonCoins).install({}).place(inst)
			for k, z in (inst.coins or {}).list or {} do
				local L = inst.rooms[z.room].layout
				table.insert(shots, shot("coin" .. k, V3.new(L.center.X + (if z.at.X > L.center.X then -4 else 4), L.floorY + 11, math.min(z.at.Z + 34, L.center.Z + L.size.Y / 2 - 6)), z.at, 74))
			end
			local L = layout.rooms[#layout.rooms - 1]
			if L then
				table.insert(shots, shot("last", V3.new(L.center.X + 4, L.floorY + 11, L.center.Z - L.size.Y * 0.08), V3.new(L.far.X, L.floorY + 9, L.far.Z), 74))
			end
		end
		-- the detail the client adds to the room you are in
		for _, room in layout.model:GetChildren() do
			if room:GetAttribute("ArtSize") and Walls then
				local fam = Art and Art.familyOf and Art.familyOf(theme)
				local ok, err = pcall(function()
					if not fam then
						return
					end
					local holder = I.new("Folder")
					holder.Parent = world
					local hue = Art and Art.hueOf and Art.hueOf(theme) or layout.model:GetAttribute("RoomTint") or roblox.Color3.fromRGB(99, 212, 230)
					Walls(holder, room, fam, theme, hue, false)
					if Art and Art.draw then
						Art.draw(holder, room, fam, theme, false)
					end
				end)
				if not ok then
					print("  (no client detail: " .. string.sub(tostring(err), 1, 90) .. ")")
					Walls = nil
				end
			end
		end
		local parts, lights, signs = dump(world)
		local tint = layout.model:GetAttribute("RoomTint")
		local moods = {}
		if Moods then
			moods.inside = plain(Moods.dungeon(theme, tint))
			moods.boss = plain(Moods.bossRoom(Moods.dungeon(theme, tint)))
		end
		table.insert(places, { id = theme, kind = "dungeon", tint = tint and rgb(tint), parts = parts, lights = lights, signs = signs, shots = shots, moods = moods, rank = rank, layout = stages[1].layout })
		-- (what stands out on each room's floor: server/HunterLive/DungeonStands)
		local out = {}
		for i, room in layout.rooms do
			table.insert(out, string.format("%s%s:%d", if room.bossSpot then "boss" else tostring(room.kind), if room.event then "/" .. tostring(room.event) else "", #(room.stands or {})))
		end
		print(theme, "rank " .. rank, stages[1].layout or "linear", #layout.rooms .. " rooms", #parts .. " parts", #lights .. " lights", table.concat(out, " "))
		world:Destroy()
	end
end
fs.writeFile(out, serde.encode("json", { places = places }, false))
print("wrote " .. out)
