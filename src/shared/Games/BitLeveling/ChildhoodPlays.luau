--[[
	A CHILDHOOD YOU PLAY: the places and the people (BitLeveling, ORIGINAL GAME CONTENT; docs/EARLY_MID.md part 1).
	Plain data for three hands: server/HunterLive/ChildhoodPlace builds `street` from the city's pieces,
	server/HunterLive/Childhood checks where the child has been against `marks`, and client/ChildhoodPlays plays it.
	The words of the cards these take the place of are Events/Childhood_Cards; the rules are Childhood.luau.

	A SPOT is { x, s, y? } in studs: x to the right of the middle of the road, s down the street from where you start.

	A PLAY
		id       its card. That card's choices ARE the endings: 1, 2, 3
		street   what stands there (ChildhoodPlace: THING)
		sky      the light it's played in (client/Childhood: SKIES)
		start    where you stand first
		people   who is there: { role = "pal" | "rival" | "kin" } of this life, or somebody of this street
		         (name, look = a preset, scale)
		marks    spots the server watches: { x, s, r }: have you been there?
		ends     what each ending asks for: marks you must have been at. The last one asks for nothing
		hops     where somebody running the middle of the street has to jump, or duck: { s, half, high }
]]

local P = {}

-- ── eight: the siren ────────────────────────────────────────────────────────
P.siren = {
	{
		id = "ch_siren_1",
		sky = "dusk", siren = "ember",
		street = {
			seed = 11, length = 236, looks = { "shops", "brick", "shops", "apartment" }, heights = { 22, 36 }, side = { s = 126, w = 30, x = 1 },
			things = {
				{ "flags", s = 26, y = 15 }, { "flags", s = 52, y = 16 },
				{ "stall", x = -17.4, s = 14, n = 1 }, { "stall", x = 17.4, s = 31, n = 2 }, { "stall", x = -17.4, s = 48, n = 3 },
				{ "vending", x = 21, s = 9 }, { "tree", x = 18, s = 54 }, { "bench", x = -19, s = 30 },
				-- (somebody's stall went over: all of it in the road)
				{ "stall", x = -16, s = 82, n = 4 }, { "crates", x = -4.4, s = 82, w = 12.6 }, { "barrier", x = 7.2, s = 82, w = 10, h = 2.4 }, { "stall", x = 17.6, s = 82, n = 5 },
				{ "car", x = -9.4, s = 104, yaw = 0, style = "sedan" }, { "car", x = 9.6, s = 98, yaw = 24, style = "hatch" },
				{ "cone", x = 22, s = 116 }, { "cone", x = 21, s = 134 },
				{ "shutters", s = 158, low = 4.5, text = "MARKET HALL" }, { "hall", s = 160, to = 228 },
				{ "stall", x = -17.4, s = 178, n = 2 }, { "stall", x = 17.4, s = 190, n = 3 }, { "stall", x = -17.4, s = 200, n = 5 }, { "stall", x = -17.4, s = 215, n = 1 },
				{ "crates", x = 17, s = 176, w = 6, y = 0.6 },
				{ "shelter", s = 236, text = "SHELTER 7", h = 44 },
			},
		},
		start = { 3, 2 },
		people = {
			a = { role = "pal" },
			b = { name = "Bo", look = "chef", scale = 0.94, slow = true },
		},
		-- (where they are when it matters)
		spots = { a = { -13, 163 }, b = { 15.5, 199, 0.6 }, calm = { 14.6, 34 } },
		marks = { a = { -13, 163, 9 }, b = { 15.5, 199, 9 }, door = { 0, 242, 9 } },
		ends = { { "a" }, { "b" }, {} },
		hops = { { 82, 5, 3.4 }, { 158, 4, -1 } },
		gate = { 140, 126 }, beast = { "ashen_lycan", 1.7 }, fromRoof = { -20, 150 },
		hunter = "halden",
	},
	{
		id = "ch_siren_2",
		sky = "rain", siren = "storm",
		street = {
			seed = 23, length = 230, looks = { "brick", "apartment", "brick", "shops" }, heights = { 26, 42 }, side = { s = 146, w = 30, x = -1 },
			things = {
				{ "stop", x = 17.6, s = 24 }, { "tree", x = -18, s = 12 }, { "tree", x = -18, s = 44 }, { "tree", x = 18, s = 50 }, { "vending", x = -21, s = 26 },
				{ "puddle", x = -4, s = 14, w = 9 }, { "puddle", x = 6, s = 36, w = 12 }, { "puddle", x = -7, s = 58, w = 10 }, { "puddle", x = 3, s = 128, w = 13 }, { "puddle", x = -5, s = 186, w = 11 },
				-- (your own school bus, across the whole road; the way round is over what it hit)
				{ "bus", x = -2.4, s = 78, yaw = 90 }, { "crates", x = 18, s = 78, w = 9.6, y = 0.6 }, { "barrier", x = -20.2, s = 78, w = 5.6, y = 0.6, h = 3 },
				{ "car", x = 9, s = 108, yaw = -18, style = "van" }, { "car", x = -9.4, s = 116, yaw = 4, style = "suv" },
				{ "cone", x = -22, s = 134 }, { "cone", x = -21, s = 158 },
				-- (scaffold: up, along, down)
				{ "scaffold", decks = {
					{ -17.2, 166, 2.8, 11, 6 }, { -6, 166, 2.8, 11, 6 }, { 5.2, 166, 2.8, 11, 6 }, { 17, 166, 2.8, 11.6, 6 },
					{ -17.2, 172.4, 5.6, 11, 6.4 }, { -6, 172.4, 5.6, 11, 6.4 }, { 5.2, 172.4, 5.6, 11, 6.4 }, { 17, 172.4, 5.6, 11.6, 6.4 },
				} },
				{ "rubble", x = 0, s = 178, w = 34, n = 7 },
				{ "stop", x = 17.6, s = 206 }, { "bench", x = -19, s = 200 }, { "planter", x = -18, s = 214 },
				{ "shelter", s = 230, text = "SCHOOL SHELTER", h = 40 },
			},
		},
		start = { 2, 2 },
		people = {
			a = { role = "pal" },
			b = { name = "Pip", look = "student", scale = 0.52, child = true },
		},
		spots = { a = { -14, 158, 0.6 }, b = { 17.4, 205, 0.7 }, calm = { 17.2, 23, 0.7 } },
		marks = { a = { -14, 158, 9 }, b = { 17.4, 205, 9 }, door = { 0, 236, 9 } },
		ends = { { "a" }, { "b" }, {} },
		hops = { { 78, 5, 3.4 }, { 169, 8, 6.4 } },
		gate = { -140, 146 }, beast = { "lizardman_crocguard", 1.45 }, fromRoof = { 20, 164 },
		hunter = "quist",
	},
	{
		id = "ch_siren_3",
		sky = "morning", siren = "ash",
		street = {
			seed = 37, length = 232, looks = { "apartment", "apartment", "brick" }, heights = { 34, 52 }, side = { s = 112, w = 30, x = 1 },
			things = {
				{ "tree", x = -18, s = 8, k = 1.4 }, { "tree", x = 18, s = 22, k = 1.3 }, { "tree", x = -18, s = 38, k = 1.5 }, { "tree", x = 18, s = 58, k = 1.2 }, { "bench", x = 19, s = 36 }, { "bench", x = -19, s = 22 },
				{ "planter", x = -18, s = 56 }, { "hydrant", x = 14.6, s = 46 },
				-- (the moving men left it all in the road)
				{ "crates", x = -10, s = 74, w = 24 }, { "crates", x = 13, s = 75, w = 20 },
				{ "car", x = 8.6, s = 60, yaw = 6, style = "van", color = Color3.fromRGB(222, 226, 230) },
				{ "car", x = -9, s = 96, yaw = -30, style = "hatch" }, { "cone", x = 22, s = 100 }, { "cone", x = 21, s = 124 },
				{ "barrier", x = 0, s = 136, w = 46, h = 2.6 },
				{ "scaffold", decks = {
					{ -17, 152, 2.8, 11.4, 6 }, { -5.6, 152, 2.8, 11.2, 6 }, { 5.8, 152, 2.8, 11.2, 6 }, { 17.2, 152, 2.8, 11.4, 6 },
				} },
				{ "tree", x = -18, s = 176, k = 1.3 }, { "tree", x = 18, s = 186, k = 1.4 }, { "bench", x = 19, s = 204 }, { "planter", x = -18, s = 204 }, { "vending", x = 21, s = 214 },
				{ "car", x = -9.2, s = 190, yaw = 0, style = "suv" },
				{ "shelter", s = 232, text = "SHELTER 12", h = 60 },
			},
		},
		start = { -3, 2 },
		people = {
			a = { role = "rival" },
			b = { role = "kin", name = "your neighbor", look = "office", slow = true },
			with = { role = "pal" },
		},
		spots = { a = { -14, 143, 0.6 }, b = { 17.5, 197, 0.6 }, calm = { 14.8, 40, 0.6 } },
		marks = { a = { -14, 143, 9 }, b = { 17.5, 197, 9 }, door = { 0, 238, 9 } },
		ends = { { "a" }, { "b" }, {} },
		hops = { { 74.5, 5, 3.4 }, { 136, 4, 3.2 }, { 152, 6, 3.6 } },
		gate = { 140, 112 }, beast = { "ogre", 1.15 }, fromRoof = { -20, 140 },
		hunter = "orr",
	},
} :: { any }

-- who comes at the last moment. They are this life's own from then on: they stand at the back on Rank Day, and
-- one of them is in a Gate with you, one day
P.HUNTERS = {
	halden = { name = "Ada Halden", short = "Halden", preset = "sable", class = "fighter", weapon = "ogre_greatsword", look = { hair = "k_braid", hairDye = "ash", skin = "tan", face = "daring", figure = "feminine" }, color = Color3.fromRGB(255, 196, 96),
		says = "Nice running, kid. I've got this one." },
	quist = { name = "Nara Quist", short = "Quist", preset = "vesper", class = "assassin", weapon = "shadowglass", look = { hair = "k_bob", hairDye = "navy", skin = "light", face = "focused", figure = "feminine" }, color = Color3.fromRGB(120, 220, 255),
		says = "Eyes shut, all of you. Done. Open." },
	orr = { name = "Bastian Orr", short = "Orr", preset = "tor", class = "tanker", weapon = "bulwark", look = { hair = 0, hairDye = "jet", skin = "umber", face = "resolute", beard = "full" }, color = Color3.fromRGB(150, 200, 255),
		says = "Stand behind me. That's all you have to do." },
}

P.byId = {} :: { [string]: any }
for _, moment in { "street", "siren", "race" } do
	for v, play in P[moment] or {} do
		play.moment, play.v = moment, v
		P.byId[play.id] = play
	end
end

return P
