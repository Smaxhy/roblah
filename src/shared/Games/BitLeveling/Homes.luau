--[[
	HOMES (BitLeveling, ORIGINAL GAME CONTENT): places of your own, from a rooftop room to an
	estate. Engine/Market runs them (pack.homes): the price, the upkeep a year, what living there
	does for you, and selling the old place for half when you move.

	Each home also has:
		storage   more room in the stash and the wardrobe (Engine/Bag)
		tier      1..6: how big its rooms are in the walked city (server/HunterLive/Homes builds
		          the inside, bigger at every tier: a bigger home is a bigger place)
		adds      what it has that the one before it hasn't (the UPGRADE board in every home)
		rest      a night in its bed: { more damage in your next Gate, for how many minutes }
		bond      how much closer your family and friends grow a year for living there
		train     stat points a year (its gym, its yard, its hall)
		income    what it earns a year (million won): Engine/Market pays it
		(Property.living says all of it in words, for the page and the board)
	Every home has a forge and a gear rack inside (Hunter/HomePlans), and its own house on the street
	(Hunter/HomeLook).
]]

local homes = {
	order = { "home_rooftop", "home_officetel", "home_apartment", "home_townhouse", "home_penthouse", "home_estate" },
	-- (BitLeveling) the shop's HOMES tab sells these (Engine/View: v.homes)
	shop = true,
}

homes.home_rooftop = {
	name = "Rooftop Room",
	desc = "One room on top of an old building, with a flat roof all to yourself. Hot in summer, cold in winter, and the view is free.",
	price = 40, upkeep = 1, safety = 0.05, storage = 10, tier = 1, rest = { 0.05, 4 }, bond = 1,
	adds = "The whole flat roof is yours: a garden, a view, your forge in the open air.",
}
homes.home_officetel = {
	name = "Officetel Studio",
	desc = "A small studio in a tall building near the station. A desk, a bed, a window, and a guard downstairs.",
	price = 180, upkeep = 3, safety = 0.1, storage = 20, tier = 2, rest = { 0.06, 4 }, bond = 1,
	adds = "A tall room with a bed loft up a stair, a bathroom, a kitchen and a balcony.",
}
homes.home_apartment = {
	name = "River Apartment",
	desc = "Three rooms high up, with a long balcony that looks over the river. The building has its own gym.",
	price = 900, upkeep = 8, safety = 0.2, hideout = 0.1, storage = 30, tier = 3, rest = { 0.06, 5 }, bond = 2, train = 1,
	adds = "Eight rooms, a children's room and a long balcony over the river.",
}
homes.home_townhouse = {
	name = "Hillside Townhouse",
	desc = "Two floors on a quiet hill, a garden at the back and a garage beside the house.",
	price = 3000, upkeep = 20, safety = 0.3, hideout = 0.2, storage = 40, tier = 4, rest = { 0.07, 5 }, bond = 3, train = 1,
	adds = "Two floors, a fireplace, a back garden and a garage for your ride.",
}
homes.home_penthouse = {
	name = "Sky Penthouse",
	desc = "The top floor of a glass tower. A private lift, a terrace and the whole city under your feet.",
	price = 12000, upkeep = 60, safety = 0.4, hideout = 0.3, storage = 50, tier = 5, rest = { 0.08, 6 }, bond = 3, train = 2,
	adds = "A hall of glass two floors high, a gallery, a pool on the terrace, a ride bay.", renown = 1,
}
homes.home_estate = {
	name = "Hunter's Estate",
	desc = "Walls, a gate, a lawn and a training hall of your own. Guild heads come here to talk business.",
	price = 50000, upkeep = 200, safety = 0.5, hideout = 0.4, storage = 60, tier = 6, rest = { 0.1, 6 }, bond = 4, train = 2, income = 150,
	adds = "A great hall, a trophy hall, a training hall, a garage and grounds with a fountain.", renown = 2,
}

return homes
