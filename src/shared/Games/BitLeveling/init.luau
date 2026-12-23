-- A game made with the blueprint: Base.build turns its Spec (and the modules beside it) into a pack.
local Base = require(script.Parent.Parent:WaitForChild("Base"))
local pack = Base.build(require(script:WaitForChild("Spec")), script)
-- (v0.20) enchanted weapons ("w_<base>_<stars>+keen3") are gear too, built on demand (Hunter/Forge)
local hunter = script.Parent.Parent:FindFirstChild("Hunter")
-- (builds) stat builds and archetypes (Hunter/Builds), and wearables with stats in eleven new
-- gear slots (Hunter/Wearables): pack.builds, pack.wearables
local wearables = hunter and hunter:FindFirstChild("Wearables")
if wearables then
	require(wearables :: any).install(pack)
end
local forge = hunter and hunter:FindFirstChild("Forge")
if forge then
	require(forge :: any).installGear(pack)
	-- (the shop's shelf) weapons not always for sale come round a year at a time (Sim:onShelf)
	pack.gearShelf = (require(forge :: any) :: any).onShelf
	-- (weapon levels) a weapon grows with use: its level on the gear page and in the stash
	-- (Engine/View, Sim:stashView read pack.gearLevel)
	local levels = hunter:FindFirstChild("WeaponLevels")
	if levels then
		pack.gearLevel = (require(levels :: any) :: any).view
	end
end
-- (homes) places of your own: bought in the shop's HOMES tab, walked into in the city
pack.homes = require(script:WaitForChild("Homes"))
-- (the Hunter's Journey) the Journal, the legacy across lives and the collection book
pack.journey = require(script:WaitForChild("Journey"))
pack.legacy = require(script:WaitForChild("Legacy"))
-- (a life of its own) each life's own world, beginning and people, and new things for a player
-- who keeps playing (Variety.luau)
require(script:WaitForChild("Variety")).install(pack)
-- (a life's story) the question a life is about, the arc each act deals it, and the epilogue
-- (Story.luau, Events/Arc_Kit.luau)
require(script:WaitForChild("Story")).install(pack)
-- (the opening) the day the Gates opened and the family's tie to it, a mystery thread per life,
-- the NEXT GOAL, and what one life hands the next (Opening.luau, Events/Opening_Threads.luau)
require(script:WaitForChild("Opening")).install(pack)
-- (the world's story) the big arcs a life can choose to be in (Saltwind Island, the Old Crowns),
-- calls from abroad, people who ask you along on raids, family, the news, and the server's own
-- world events and chronicle (WorldStory.luau, Events/WS_*.luau)
require(script:WaitForChild("WorldStory")).install(pack)
-- (one life, one story) the eight chapters every other story hangs off, the cast, what a life
-- remembers and who comes because of it, and how much a year may hold (LifeStory.luau,
-- Memory.luau, Events/Life_*.luau)
require(script:WaitForChild("LifeStory")).install(pack)
-- (the life's loops) home, work, money, body and a name: bars that move every year, what comes
-- first, promotions that are asked for, and one card a year about what needs it most
-- (LifeLoops.luau, Events/Loop_*.luau)
require(script:WaitForChild("LifeLoops")).install(pack)
-- (the estate) the Hunter Association's standing and rules, mana crystals as crafting
-- materials and scrolls, and very expensive assets that do something (Estate.luau,
-- Association.luau, Crafting.luau, Assets.luau)
require(script:WaitForChild("Estate")).install(pack)
-- (the life creator) clothes a piece at a time: a top, bottoms and shoes, each in its colour
require(script:WaitForChild("Clothes")).install(pack)
-- (the life creator's WHERE step) the countries a life can be born in, the names people have
-- there (Sim:randomName reads pack.names.byCountry), and each city's card: how often Gates open,
-- and a few of its own guilds (Countries.luau, GuildList.luau)
do
	local Countries = require(script:WaitForChild("Countries"))
	pack.countries = Countries.view()
	pack.names.byCountry = Countries.names()
	local TIER = { top = 1, major = 2, mid = 3, small = 4 }
	local byHome = {}
	for _, g in require(script:WaitForChild("GuildList")) do
		byHome[g.home] = byHome[g.home] or {}
		table.insert(byHome[g.home], g)
	end
	for _, id in pack.districts.order do
		local d = pack.districts[id]
		d.gateWord = Countries.gateWord(d)
		d.toneWord = Countries.tones[d.newsTone or "calm"] or "Calm"
		local list = byHome[id] or {}
		table.sort(list, function(a, b)
			if TIER[a.tier] ~= TIER[b.tier] then
				return (TIER[a.tier] or 9) < (TIER[b.tier] or 9)
			end
			return a.name < b.name
		end)
		d.guilds = {}
		for i = 1, math.min(3, #list) do
			table.insert(d.guilds, list[i].name)
		end
	end
end
return pack
