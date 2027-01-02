-- A game made with the blueprint: Base.build turns its Spec (and the modules beside it) into a pack.
local Pause = require(script.Parent.Parent:WaitForChild("Pause")) -- (the server's start gives way between two of these)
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
Pause.give()
-- (a life's story) the question a life is about, the arc each act deals it, and the epilogue
-- (Story.luau, Events/Arc_Kit.luau)
require(script:WaitForChild("Story")).install(pack)
Pause.give()
-- (the opening) the day the Gates opened and the family's tie to it, a mystery thread per life,
-- the NEXT GOAL, and what one life hands the next (Opening.luau, Events/Opening_Threads.luau)
require(script:WaitForChild("Opening")).install(pack)
Pause.give()
-- (the world's story) the big arcs a life can choose to be in (Saltwind Island, the Old Crowns),
-- calls from abroad, people who ask you along on raids, family, the news, and the server's own
-- world events and chronicle (WorldStory.luau, Events/WS_*.luau)
require(script:WaitForChild("WorldStory")).install(pack)
Pause.give()
-- (the Monarchs against the Measure) the endgame's own story, from rank A on (MeasureArc.luau, Events/Measure_*.luau)
require(script:WaitForChild("MeasureArc")).install(pack)
Pause.give()
-- (one life, one story) the eight chapters every other story hangs off, the cast, what a life
-- remembers and who comes because of it, and how much a year may hold (LifeStory.luau,
-- Memory.luau, Events/Life_*.luau)
require(script:WaitForChild("LifeStory")).install(pack)
Pause.give()
-- (the life's loops) home, work, money, body and a name: bars that move every year, what comes
-- first, promotions that are asked for, and one card a year about what needs it most
-- (LifeLoops.luau, Events/Loop_*.luau)
require(script:WaitForChild("LifeLoops")).install(pack)
Pause.give()
-- (how you do it, and what it opens) kind or hard, bold or careful, straight or crooked; and the
-- doors a choice opens and shuts, with the reason kept (Ways.luau, WaysData.luau, Events/Ways_*.luau)
require(script:WaitForChild("Ways")).install(pack)
Pause.give()
-- (a year worth pressing for) what you put away for a later birthday, what the next years hold, and a little growth of
-- your own every year (Birthday.luau, Events/Birthdays.luau)
require(script:WaitForChild("Birthday")).install(pack)
Pause.give()
-- (your people in the street) who of this life stands in the walked city, and what they say
-- (LifeStreet.luau; server/HunterLive/LifePeople)
require(script:WaitForChild("LifeStreet")).install(pack)
Pause.give()
-- (the main stories) one long story at a time, eight years or so each, in the city and on cards,
-- and one knot under them that ties your family to your rival (MainStories.luau, MainData_*.luau)
do
	local deck = require(script:WaitForChild("MainDeck"))
	require(script:WaitForChild("MainStories")).install(pack, deck.data, deck.meta)
	Pause.give()
	-- (who comes back: the child you carried out, the one you walked past, the empty chair)
	require(script:WaitForChild("Returns")).install(pack)
	Pause.give()
	-- (words left on the city, and the next life that walks past them)
	require(script:WaitForChild("Marks")).install(pack)
	Pause.give()
	-- (how the Measure ended, and what the next lives have from it: MeasureEnd.luau)
	require(script:WaitForChild("MeasureEnd")).install(pack)
	Pause.give()
	-- (what of your life goes into a Gate with you, and what a close one does at home)
	require(script:WaitForChild("Carry")).install(pack)
	Pause.give()
	-- (who you saved or walked away from, in the Gate with you; what a trade does there; and what it
	-- does at home: MemoryGates.luau, server/HunterLive/MemoryGates)
	require(script:WaitForChild("MemoryGates")).install(pack)
	Pause.give()
	-- (what a bond gives, in five steps: Bonds.luau, Events/Bond_Cards)
	require(script:WaitForChild("Bonds")).install(pack)
	Pause.give()
	-- (what your choices do: a Gate you let go is cleared by somebody else, or breaks, in a street with
	-- people in it, and it's remembered: Fallout.luau, Events/Fallout_*)
	require(script:WaitForChild("Fallout")).install(pack)
	Pause.give()
	-- (the Night Carnival: about one life in four has this for its long story: Carnival.luau, Events/Carnival_Cards)
	require(script:WaitForChild("Carnival")).install(pack, require(script:WaitForChild("CarnivalDeck")))
	Pause.give()
	-- (the Shattered Sky's story, from fourteen on: SkyStory.luau, Events/SkyStory_Cards; the land itself: Hunter/SkyLand)
	require(script:WaitForChild("SkyStory")).install(pack, require(script:WaitForChild("SkyStoryDeck")))
	Pause.give()
	-- (every life has one monster of its own that comes back: GotAway.luau, server/HunterLive/GotAway)
	require(script:WaitForChild("GotAway")).install(pack)
	Pause.give()
end
-- (the cards that matter) which cards are another kind of card, lit from their edges (Matters.luau)
require(script:WaitForChild("Matters")).install(pack)
Pause.give()
-- the short stories you play: one for every stage of a life (Tales.luau, Events/Tale_*), and the ones
-- that start with somebody in the walked city (StreetTales.luau)
require(script:WaitForChild("Tales")).install(pack)
Pause.give()
require(script:WaitForChild("StreetTales")).install(pack)
Pause.give()
-- (somebody of yours tells you about a land you have never seen, D-rank to B: RoadOut.luau, server/HunterLive/RoadOut)
require(script:WaitForChild("RoadOut")).install(pack)
Pause.give()
-- (old cards that matter, played now and then instead of read: Played.luau)
require(script:WaitForChild("Played")).install(pack)
Pause.give()
-- (the estate) the Hunter Association's standing and rules, mana crystals as crafting
-- materials and scrolls, and very expensive assets that do something (Estate.luau,
-- Association.luau, Crafting.luau, Assets.luau)
require(script:WaitForChild("Estate")).install(pack)
Pause.give()
-- (the family: who they are, what they do for you, and what your choices do to them: Family.luau,
-- Events/Family_*. After Bonds, Carry and Estate, whose words it adds to)
require(script:WaitForChild("Family")).install(pack)
Pause.give()
require(script:WaitForChild("Carnival")).late(pack)
Pause.give()
require(script:WaitForChild("SkyStory")).late(pack)
Pause.give()
-- (a childhood you play: the street at five, the siren at eight, the race at eleven: Childhood.luau,
-- ChildhoodPlays.luau, Events/Childhood_Cards; server/HunterLive/Childhood, client/Childhood)
require(script:WaitForChild("Childhood")).install(pack)
Pause.give()
-- (and who comes back to say so, in the walked city, with something for you to wear: ChildhoodLater.luau)
require(script:WaitForChild("ChildhoodLater")).install(pack)
Pause.give()
-- (school tomorrow, a Gate tonight: what somebody at school wants out of your next Gate: AfterSchool.luau,
-- Events/After_School; server/HunterLive/AfterSchool)
require(script:WaitForChild("AfterSchool")).install(pack)
Pause.give()
-- (who sells at the Auction House beside the players: MarketFolk.luau, server/AuctionHouse/City)
pack.marketFolk = require(script:WaitForChild("MarketFolk"))
-- (the life creator) clothes a piece at a time: a top, bottoms and shoes, each in its colour
require(script:WaitForChild("Clothes")).install(pack)
Pause.give()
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
