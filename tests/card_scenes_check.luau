--[[
	THE EVENT CARDS' 3D PLACES (BitLeveling: client/UI/HunterScenes + HunterProps), built on real
	Roblox instance types in the harness:
		lune run tests/card_scenes_check
	  1. every scene id a BitLeveling card names (its `art`) has a set of its own (not the
	     fallback), and every id the kit lists builds
	  2. each one builds by day and by night, in winter snow and in summer rain, without an error,
	     with a light, a sky and a place for you; at most BUDGET parts; no big neon (NeonRule)
	  3. a set is built once and copied after (the second banner of a place is a copy, and the
	     same size)
	  4. a place no set knows falls back to a set of its own kind (a home, a school, a Hunter's
	     place, a Gate), never an empty floor
	  5. the card's words pick the hour and the season (Shovel Duty is a snowy street, with you
	     shovelling it, among houses)
]]

local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Enum = roblox.Enum
-- (the UI rig's harness: its Clone makes a new instance, as Roblox's does, so a cached set is
-- copied and not moved)
local Rig = require("../tools/ui/rig")

local BUDGET = 400
local h = Rig.boot("pc", { pack = "BitLeveling", liveCity = false, seed = 5 })
local Harness = h.Harness
local Instance = h.Loader.globals.Instance

local failures = {}
local function check(cond: any, msg: string)
	if not cond then
		table.insert(failures, msg)
		print("  FAIL  " .. msg)
	end
end

local function driver()
	local Scenes = h.require(h.clientRoot.UI.HunterScenes)
	local NeonRule = h.require(h.sharedRoot.Hunter.NeonRule)

	-- 1. the cards' places
	local count = {}
	for _, e in (h.pack and h.pack.events) or {} do
		if type(e) == "table" and type(e.art) == "string" then
			count[e.art] = (count[e.art] or 0) + 1
		end
	end
	local ids = {}
	for id in count do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		return count[a] > count[b]
	end)
	check(#ids >= 20, "the BitLeveling cards name only " .. #ids .. " places")
	local cards = 0
	for _, id in ids do
		cards += count[id]
		check(Scenes.has(id), "the cards' place '" .. id .. "' (" .. count[id] .. " cards) has no set of its own")
	end
	print(string.format("  %d scene ids over %d cards, each with its own set", #ids, cards))

	-- 2. every set the kit has, at four hours and seasons
	local takes = {
		{ time = "day", season = "summer", weather = "clear", noLife = true },
		{ time = "night", season = "summer", weather = "clear", noLife = true },
		{ time = "day", season = "winter", weather = "snow", noLife = true },
		{ time = "dusk", season = "autumn", weather = "rain", noLife = true },
	}
	local biggest, biggestId = 0, ""
	local all = Scenes.ids()
	for _, id in all do
		for _, over in takes do
			local env = Scenes.envFor(id, nil, nil, over)
			local world = Instance.new("WorldModel")
			local ok, meta = pcall(Scenes.build, world, id, env, 1)
			check(ok and type(meta) == "table", "the set for '" .. id .. "' (" .. over.time .. ", " .. over.season .. ") didn't build: " .. tostring(meta))
			if ok and type(meta) == "table" then
				check(type(meta.at) == "table" and type(meta.light) == "table" and type(meta.sky) == "table", "the set for '" .. id .. "' has no place for you, light or sky")
				local parts, neon = 0, 0
				for _, d in world:GetDescendants() do
					if d:IsA("BasePart") then
						parts += 1
						if d.Material == Enum.Material.Neon and NeonRule.big(d.Size, d.Color, d.Transparency) then
							neon += 1
						end
					end
				end
				check(parts > 30, "the set for '" .. id .. "' is nearly empty (" .. parts .. " parts)")
				check(parts <= BUDGET, string.format("the set for '%s' (%s, %s) has %d parts (budget %d)", id, over.time, over.season, parts, BUDGET))
				check(neon == 0, "the set for '" .. id .. "' has " .. neon .. " big neon parts")
				if parts > biggest then
					biggest, biggestId = parts, id .. " " .. over.time .. "/" .. over.season
				end
			end
			world:Destroy()
		end
	end
	print(string.format("  %d sets x %d takes built; the biggest: %s (%d parts)", #all, #takes, biggestId, biggest))

	-- 3. built once, copied after
	Scenes.forget()
	local env = Scenes.envFor("street", nil, nil, { time = "day", season = "summer", weather = "clear", noLife = true })
	local w1, w2 = Instance.new("WorldModel"), Instance.new("WorldModel")
	local m1 = Scenes.build(w1, "street", env, 1)
	local m2 = Scenes.build(w2, "street", env, 2)
	check(m1.cached == false and m2.cached == true, "the second street banner should be a copy of the first")
	check(#w1:GetDescendants() == #w2:GetDescendants(), "a copied set isn't the same as the first one (" .. #w1:GetDescendants() .. " and " .. #w2:GetDescendants() .. ")")

	-- 4. a place no set knows: one of its own kind
	local fallback = {
		{ "grandma_house", "home" }, { "night_school", "school" }, { "guild_lounge", "hunter_plaza" },
		{ "blue_gate_lobby", "gate_cave" }, { "somewhere_new", "street" },
	}
	for _, f in fallback do
		local setId = Scenes.resolve(f[1])
		check(setId == f[2], "an unknown place '" .. f[1] .. "' should fall back to " .. f[2] .. ", not " .. tostring(setId))
		local world = Instance.new("WorldModel")
		local ok, meta = pcall(Scenes.build, world, f[1], nil, 1)
		check(ok and type(meta) == "table" and meta.parts > 30, "the fallback for '" .. f[1] .. "' didn't build a place")
	end

	-- 5. the card's words
	local shovel = Scenes.envFor("street", { title = "Shovel Duty", text = "Snow blocks the street again." }, nil, { noLife = true })
	check(shovel.season == "winter" and shovel.weather == "snow", "Shovel Duty's street should be snowy (" .. tostring(shovel.season) .. "/" .. tostring(shovel.weather) .. ")")
	check(shovel.pose == "shovel", "Shovel Duty should put a shovel in your hands")
	check(shovel.block == "houses", "Shovel Duty's street should be one of houses")
	local night = Scenes.envFor("market", { title = "The Night Market", text = "Lanterns over every stall." }, nil, { noLife = true })
	check(night.time == "night", "the Night Market should be at night (" .. tostring(night.time) .. ")")
	print("  " .. Scenes.stats.builds .. " builds, " .. Scenes.stats.copies .. " copies")
end

Harness.run(function()
	local ok, err = xpcall(driver, debug.traceback)
	check(ok, "the check itself failed: " .. tostring(err))
end, h, nil, 600)
if #failures > 0 then
	print(#failures .. " failure(s)")
	process.exit(1)
end
print("card scenes: all ok")
