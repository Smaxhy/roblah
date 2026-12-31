--[[
	THE LIGHT OF EVERY PLACE (Hunter/WorldMoods, client/WorldLight, client/DungeonMood). The owner:
	"some areas are too dark or the game doesn't look aesthetically pleasing".
		lune run tests/world_light_check
		lune run tests/world_light_check -- table      every dungeon's numbers

	  1. every dungeon theme has a mood of its own, and no two look alike
	  2. nothing you can walk on is darker than the floor: with no lamp at all (WorldMoods.FLOOR), and
	     in the built dungeons, spot by spot, with the lamps the builder hung (WorldMoods.LIT for most
	     of it), on High and on Low graphics (which cuts the small lamps and shortens the rest)
	  3. a monster stands out of the floor, and a red warning mark out of both
	  4. the streets, the pavement, the grass and the sand, every half hour, in every weather, in the
	     city and on the islands
	  5. one writer: while you walk only client/WorldLight sets the Lighting service
	  6. neon and bloom stay restrained
	The numbers are a reading of Roblox's light (WorldMoods.floorLight), not Roblox: Studio decides.
	Exit code 1 on any failure.
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local V3 = roblox.Vector3
local C = roblox.Color3.fromRGB

local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil or tostring(detail) == "" then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end
local function first(t: { string }, n: number?): string
	return table.concat(t, "; ", 1, math.min(#t, n or 8)) .. (if #t > (n or 8) then string.format(" (and %d more)", #t - (n or 8)) else "")
end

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
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local lighting = I.new("Lighting")
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = V3, CFrame = roblox.CFrame, Color3 = roblox.Color3,
	Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	task = { spawn = function(f, ...)
		f(...)
	end, delay = function() end, defer = function() end, wait = function()
		return 0
	end },
	warn = print,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end, FindFirstChild = function()
				return nil
			end }
		elseif name == "Lighting" then
			return lighting
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Moods = Loader.require(shared.Hunter.WorldMoods)
local DB = Loader.require(server.HunterLive.DungeonBuilder)
local show = table.find(process.args, "table") ~= nil

print("1. a mood for every place")
do
	local missing, twins = {}, {}
	local seen = {}
	for _, id in DB.themes do
		local T = Moods.THEMES[id]
		if not T then
			table.insert(missing, id)
		else
			local key = tostring(T.shadow) .. tostring(T.air) .. tostring(T.tint)
			if seen[key] then
				table.insert(twins, id .. " = " .. seen[key])
			end
			seen[key] = id
		end
	end
	check(#missing == 0, string.format("all %d dungeon themes have a mood of their own", #DB.themes), first(missing))
	check(#twins == 0, "and no two are the same", first(twins))
	-- (a new Hunter's Gates, E and D: a wall far from any lamp is seen, in the boss's room a little less)
	local black = {}
	for _, id in DB.themes do
		for _, kind in { "plain", "red" } do
			local m = Moods.dungeon(id, nil, if kind == "red" then "red" else nil)
			local y, b = Moods.floorLight(Moods.easy(m), Moods.DARK_WALL), Moods.floorLight(Moods.easy(Moods.bossRoom(m)), Moods.DARK_WALL)
			if y < 0.165 or b < 0.095 or y > 0.45 then
				table.insert(black, string.format("%s %.3f, its boss's room %.3f", id, y, b))
			end
		end
	end
	check(#black == 0, "in a Gate of E or D rank no wall is black, however far from a lamp", first(black))
	local red, plain = Moods.dungeon("crypt", nil, "red"), Moods.dungeon("crypt")
	check(red.ambient.R > red.ambient.B and plain.ambient.B > plain.ambient.R, "a Red Gate burns red over a cold crypt")
	local un = Moods.dungeon("a theme nobody wrote yet", C(255, 120, 60))
	check(un.ambient.R > un.ambient.B, "a theme with no entry takes its lamps' hue")
end

print("2. the floor of a dungeon")
local function luma(c)
	return c.R * 0.2126 + c.G * 0.7152 + c.B * 0.0722
end
local PLAIN = { boss = "orc_warlord" }
do
	local dark, unlit, poor, low, contrast = {}, {}, {}, {}, {}
	local worst, spots = 1, 0
	for n, id in DB.themes do
		local mood = Moods.dungeon(id)
		-- the darkest floor the builder will lay, and no lamp near
		local base = Moods.floorLight(Moods.bossRoom(mood), DB.walkable(C(20, 20, 22))) -- (a boss's room is the dimmest)
		if base < Moods.FLOOR then
			table.insert(unlit, string.format("%s %.3f", id, base))
		end
		local street = id == "street"
		local stages = if street then { { kind = "break" } } else { { kind = "halls" }, { kind = "halls", shape = if n % 2 == 0 then "pillars" else "gallery" }, { kind = "boss", boss = PLAIN.boss } }
		local world = I.new("Model")
		local layout = DB.build({ theme = id, rank = 2 + n % 4, seed = 11 + n, origin = V3.new(0, 0, 0), parent = world, stages = stages })
		local lamps, floors = {}, {}
		for _, d in world:GetDescendants() do
			if d:IsA("Light") and d.Parent:IsA("BasePart") then
				table.insert(lamps, { at = d.Parent.CFrame.Position, color = d.Color, range = d.Range, brightness = d.Brightness })
			elseif d:IsA("BasePart") and d:GetAttribute("Floor") then
				table.insert(floors, d)
			end
		end
		for _, f in floors do
			if luma(f.Color) < DB.FLOOR_MIN - 0.01 then
				table.insert(dark, id .. " " .. f.Name)
				break
			end
		end
		local lit, total, lowest, lowLit = 0, 0, 1, 1
		local lowMood = table.clone(mood)
		lowMood.lampRange = mood.lampRange * 0.7
		for _, room in layout.rooms do
			for _, p in room.spawns do
				local near, nearLow = {}, {}
				for _, l in lamps do
					local d = (l.at - p).Magnitude
					if d < 60 then
						local e = { color = l.color, range = l.range, brightness = l.brightness, distance = d }
						table.insert(near, e)
						if l.range > 10 then
							table.insert(nearLow, { color = l.color, range = l.range * 0.7, brightness = l.brightness, distance = d })
						end
					end
				end
				local color = if #floors > 0 then floors[1].Color else C(110, 110, 110)
				local y = Moods.floorLight(if room.bossSpot then Moods.bossRoom(mood) else mood, color, near)
				total += 1
				spots += 1
				lit += if y >= Moods.LIT then 1 else 0
				lowest = math.min(lowest, y)
				lowLit = math.min(lowLit, Moods.floorLight(if room.bossSpot then Moods.bossRoom(lowMood) else lowMood, color, nearLow))
			end
		end
		worst = math.min(worst, lowest)
		if lit / math.max(1, total) < 0.8 or lowest < Moods.FLOOR then
			table.insert(poor, string.format("%s %d%% lit, darkest %.3f", id, lit / math.max(1, total) * 100, lowest))
		end
		if lowLit < Moods.FLOOR then
			table.insert(low, string.format("%s %.3f", id, lowLit))
		end
		-- a monster: a dark hide (a third as light as skin) must part from the floor by a third of the floor's light
		local floorY = Moods.floorLight(mood, if #floors > 0 then floors[1].Color else C(110, 110, 110))
		local hide = Moods.floorLight(mood, C(58, 54, 56))
		local mark = luma(C(255, 66, 48)) * luma(mood.grade.tint)
		if floorY - hide < 0.05 or mark - floorY < 0.08 then
			table.insert(contrast, string.format("%s floor %.2f hide %.2f mark %.2f", id, floorY, hide, mark))
		end
		if show then
			print(string.format("      %-11s no lamp %.3f   darkest %.3f   lit %3d%%   Low %.3f   a dark monster %.3f   %d lamps", id, base, lowest, lit / math.max(1, total) * 100, lowLit, hide, #lamps))
		end
		world:Destroy()
	end
	check(#dark == 0, "every floor, ramp, ledge and stair is laid light enough to read", first(dark))
	check(#unlit == 0, string.format("with every lamp out, a floor still comes out at %.2f or more", Moods.FLOOR), first(unlit))
	check(#poor == 0, string.format("in the built dungeons no spot a monster can stand on is darker than that, and most of it is lit (%d spots, the darkest %.3f)", spots, worst), first(poor))
	check(#low == 0, "Low graphics (shorter lamps, no small ones) doesn't make a place dark", first(low))
	check(#contrast == 0, "a dark monster reads against the floor, and a red warning mark over it", first(contrast))
end

print("3. indoors")
for _, k in { "home", "hall" } do
	local y = Moods.floorLight(Moods.interior(k), C(150, 104, 72))
	check(y >= Moods.FLOOR + 0.04, string.format("%s: a wooden floor comes out at %.2f with no lamp", k, y))
end

print("4. the city and the islands by the hour")
do
	local GROUND = { asphalt = C(80, 82, 88), pavement = C(150, 150, 146), grass = C(74, 128, 66), sand = C(205, 183, 146) }
	local bad, jumps, dayLow, nightHigh = {}, {}, 1, 0
	for _, where in { "city", "jeju", "saltwind", "busan", "tokyo", "taipei", "new york", "singapore", "reykjavik", "dubai" } do
		local last = nil
		for half = 0, 47 do
			local h = half / 2
			for _, w in { "clear", "rain", "fog" } do
				local m = Moods.outdoor(where, h, w)
				for name, c in GROUND do
					local y = Moods.floorLight(m, c, nil, true)
					if y < Moods.FLOOR then
						table.insert(bad, string.format("%s %s %04.1f %s %.3f", where, name, h, w, y))
					end
				end
				if m.exposure > 0.3 or m.air.density > 0.55 or m.brightness > 3 then
					table.insert(bad, string.format("%s %04.1f %s: out of range", where, h, w))
				end
				if w == "clear" then
					local y = Moods.floorLight(m, GROUND.pavement, nil, true) + m.brightness * 0.1
					if last and math.abs(y - last) > 0.09 then
						table.insert(jumps, string.format("%s at %04.1f", where, h))
					end
					last = y
					if h == 13 then
						dayLow = math.min(dayLow, y)
					elseif h == 0 then
						nightHigh = math.max(nightHigh, y)
					end
				end
			end
		end
	end
	check(#bad == 0, "no ground is ever darker than the floor, day or night, rain or fog, anywhere", first(bad))
	check(#jumps == 0, "and the light never jumps between one half hour and the next", first(jumps))
	check(dayLow - nightHigh > 0.1, string.format("a day still looks like day and a night like night (%.2f and %.2f)", dayLow, nightHigh))
	local eve, noon, night = Moods.outdoor("city", 17.7, "clear"), Moods.outdoor("city", 13, "clear"), Moods.outdoor("city", 0, "clear")
	check(eve.air.color.R > eve.air.color.B + 0.25 and noon.air.color.B > noon.air.color.R and night.outdoor.B > night.outdoor.R + 0.15, "the evening is warm, the noon is clear, the night is blue")
	-- (a street in chaos: smoke in the air, and still a street you can read)
	local dull = {}
	for half = 0, 47 do
		for _, w in { "clear", "rain", "fog" } do
			local was, m = Moods.outdoor("city", half / 2, w), Moods.smoke(Moods.outdoor("city", half / 2, w), 1)
			local function warm(c: any): number
				return math.max(c.R, c.G, c.B) - math.min(c.R, c.G, c.B)
			end
			for name, c in GROUND do
				if Moods.floorLight(m, c, nil, true) < Moods.FLOOR then
					table.insert(dull, string.format("%s %04.1f %s too dark", name, half / 2, w))
				end
			end
			if not (m.air.density > was.air.density - 1e-6 and m.air.haze > was.air.haze + 1 and m.air.density <= 0.55 and warm(m.air.color) <= math.max(0.09, warm(was.air.color))) then
				table.insert(dull, string.format("%04.1f %s: no smoke in it", half / 2, w))
			end
		end
	end
	check(#dull == 0, "smoke over a street in chaos grays the air at any hour, and never the ground", first(dull))
	local plainNoon = Moods.smoke(Moods.outdoor("city", 13, "clear"), 0)
	check(plainNoon.air.density == noon.air.density and plainNoon.air.color == noon.air.color, "and a calm street has none")
end

print("4b. a place's own stage")
do
	Moods.place("testisle", { air = C(255, 200, 160), airK = 0.5, tint = C(255, 250, 240) })
	Moods.stage("testisle", "black", { hour = 0, ambient = C(2, 2, 2), outdoor = C(2, 2, 2), air = { color = C(200, 40, 40) } })
	local plainMood, m = Moods.outdoor("TestIsle", 13, "clear"), Moods.outdoor("TestIsle", 13, "clear", "black")
	check(plainMood.air.color.R > Moods.outdoor("city", 13, "clear").air.color.R, "a place added by name leans the hour its own way")
	check(m.clock == 0 and m.air.color == C(200, 40, 40) and m.air.density == Moods.outdoor("TestIsle", 0, "clear").air.density, "a stage holds its hour and lays its colors over the rest")
	check(Moods.floorLight(m, C(150, 150, 146), nil, true) >= Moods.FLOOR, "and can't make the ground unreadable, even asking for black")
	local dim = {}
	for name in Moods.STAGES do
		for _, where in { "city", "jeju", "saltwind" } do
			if Moods.floorLight(Moods.outdoor(where, 12, "clear", name), C(80, 82, 88), nil, true) < Moods.FLOOR then
				table.insert(dim, where .. " " .. name)
			end
		end
	end
	check(#dim == 0, "the ready-made stages (storm, siege, dread, dawn, victory) keep the floor too", first(dim))
end

print("5. one writer")
do
	local wrote = {}
	for _, file in { "HunterLive", "CityHud", "DungeonMood", "ChamberArt", "ChamberWalls", "GateVfx", "Movement", "PlayerCamera" } do
		local src = fs.readFile("src/client/" .. file .. ".luau")
		for _, p in { "ClockTime", "OutdoorAmbient", "Ambient", "Brightness", "ExposureCompensation", "FogEnd" } do
			if string.find(src, "Lighting%." .. p .. "%s*[%+%-]?=[^=]") then
				table.insert(wrote, file .. " sets " .. p)
			end
		end
	end
	check(#wrote == 0, "nothing else sets the light while you walk", first(wrote))
	local hl = fs.readFile("src/client/HunterLive.luau")
	check(string.find(hl, "WorldLight.begin()", 1, true) and string.find(hl, "WorldLight.finish", 1, true), "the walk hands the light to client/WorldLight and gets it back")
	local mood = fs.readFile("src/client/DungeonMood.luau")
	check(string.find(mood, 'WorldLight.enter(theme, accent, kind, tonumber(model:GetAttribute("Rank")))', 1, true) ~= nil, "and which rank: the first two are lit for somebody new")
	check(string.find(mood, "WorldLight.enter(", 1, true) and string.find(mood, "WorldLight.leave()", 1, true), "client/DungeonMood says which dungeon")
end

print("6. restraint")
do
	local hot = {}
	for _, m in { Moods.dungeon("lavatube"), Moods.dungeon("cavern"), Moods.outdoor("city", 22, "clear"), Moods.interior("home") } do
		if m.bloom.intensity > 0.13 or m.bloom.threshold < 1.7 then
			table.insert(hot, "bloom")
		end
	end
	check(#hot == 0, "bloom stays inside client/LightGuard's limits everywhere")
	local pushy = {}
	for id in Moods.THEMES do
		local m = Moods.dungeon(id)
		if m.grade.saturation > 0.2 or m.grade.contrast > 0.14 then
			table.insert(pushy, id)
		end
	end
	check(#pushy == 0, "no grade pushes the colors hard", first(pushy))
end

print(if fails == 0 then "\nall good" else "\n" .. fails .. " FAILED")
if fails > 0 then
	process.exit(1)
end
