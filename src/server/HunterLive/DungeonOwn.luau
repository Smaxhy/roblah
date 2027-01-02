--[[
	WHAT ONLY THIS PLACE DOES (server/HunterLive/DungeonTurns, the turn called "own").

	Every kind of dungeon has one thing of its own that no hall of any other place has: the train on the
	Endless Line comes when you ring for it, the apples in the Windfall Orchard fall on whoever stands
	under them, what falls in the Bone Vaults gets up again on your side. A Gate has it in ONE of its
	halls (and now and then in the boss's), so a place is told apart by how it plays, not by its walls.

		Own.OF[place]      = { how, name, line (said once), hint (on the HUD), ... what it looks like }
		Own.HOW            = the ways it can work (below)
		Own.install(K)     -> { [how] = { wake, step, stop? } }   K: DungeonTurns' own tools

	The rules are the turns': nothing to hold or wait for, nothing solid, never a punishment for leaving
	it alone, every blow marked before it lands, all of it on this hall's open floor.

	  rails    ring, and something heavy crosses where most of them stand
	  shake    run into it and what hangs above comes down on whoever is near
	  light    a drifting light: touch it, and it mends you and gives your mana back
	  pods     run through them before they hatch; what's in them slows whatever stands close
	  maw      something under the floor goes for the biggest crowd
	  gust     it throws all of them in one heap
	  echo     what you do to one of them happens to the next one as well
	  risen    what falls gets up again, on your side for a while
	  called   the one they're calling for: drop it next, and something is thrown down to you
	  beat     a lit ring: be in it when it strikes, and it strikes out from you
	  wheel    a wheel of fortune: run into it, and it lands on something. Most of it is good
	  still    every so often everything in the hall stops but you
	  hands, bounce, tide, swing    the four big ones: server/HunterLive/DungeonOwnMore
]]
local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder

local More = require(script.Parent.DungeonOwnMore)

local Own = {}
Own.HOW = { "rails", "shake", "light", "pods", "maw", "gust", "echo", "risen", "called", "beat", "wheel", "still", "hands", "bounce", "tide", "swing" }
Own.WIDE = { hands = true, swing = true } -- (these want the hall with the widest open floor)
-- how wide that is: the biggest circle with nothing standing in it (layout.obstacles), about its middle third
function Own.open(L: any): number
	local best = 0
	if L.islands or L.chasms then
		return best
	end
	for i = -3, 3 do
		for j = -3, 3 do
			local x, z = L.center.X + i * L.size.X / 14, L.center.Z + j * L.size.Y / 14
			local least = math.min(L.size.X / 2 - math.abs(x - L.center.X), L.size.Y / 2 - math.abs(z - L.center.Z))
			for _, o in L.obstacles or {} do
				least = math.min(least, math.sqrt((o.x - x) ^ 2 + (o.z - z) ^ 2) - o.r)
			end
			best = math.max(best, least)
		end
	end
	return best
end
Own.BOSS = { shake = true, light = true, beat = true, still = true, hands = true, bounce = true, swing = true } -- (those that are good in a boss's room too)
Own.TUNE = {
	rails = { uses = 4, rest = 6.5, warn = 1.4, width = 15, across = 0.9, share = 0.36, big = 0.11, dmg = 1 },
	shake = { n = 4, fall = 0.7, reach = 14, share = 0.4, big = 0.13, boss = 0.035 },
	light = { n = 3, drift = 6, near = 5, mend = 0.14, mana = 8, again = 6, most = 9 },
	pods = { n = 7, hatch = 15, near = 4.5, reach = 11, share = 0.14, big = 0.05, slow = 2.4, most = 3 },
	maw = { every = 6.2, warn = 1.5, radius = 10, share = 0.36, big = 0.11, dmg = 0.95 },
	gust = { every = 8.5, pull = 1.5, stun = 1.5, speed = 58, off = 18 },
	echo = { share = 0.35, big = 0.2, reach = 45 },
	risen = { every = 2, most = 2, stay = 11, bite = 0.13, big = 0.05 },
	called = { clock = 10, gap = 1.6, mend = 0.1, pays = 4 },
	beat = { first = 2.8, every = 4.2, radius = 8, reach = 24, share = 0.2, big = 0.07, boss = 0.02, mana = 6, most = 14 },
	wheel = { spins = 3, turn = 1.6, rest = 4, stop = 3.2, reach = 24, share = 0.42, big = 0.13, mend = 0.35, mana = 8, coins = 3 },
	still = { every = 8, hold = 2.6, boss = 1.1, most = 7 },
	-- (the four big ones never finish anybody by themselves: this much of one's Health between them, and the rest is yours)
	cap = 0.7,
	-- (time for a whole round of the long hand and of the short one, and the other way; of: how long the short one is)
	hands = { long = 7, short = 10, of = 0.62, width = 5, share = 0.3, big = 0.1, boss = 0.02, again = 2.6, stun = 0.7 },
	bounce = { n = 5, near = 5.4, rest = 2.2, up = 88, most = 1.7, reach = 15, share = 0.36, big = 0.12, boss = 0.03, stun = 0.9, mana = 6 },
	tide = { n = 5, first = 1.2, warn = 1.6, cross = 1.9, stay = 1.4, rest = 3.6, most_ = 8, share = 0.34, big = 0.11, stun = 1.5, wet = 0.05, mend = 0.05, mana = 7 },
	swing = { time = 3.8, low = 3, head = 8, half = 7, width = 13, share = 0.36, big = 0.12, boss = 0.03, again = 1.5, stun = 0.8 },
}

local OF: any = {
	-- ── rails: { body = { size, up, color, mat, ball?/cyl?, off? } ... } moves from wall to wall ──
	subway = { "rails", "The late train", "A platform bell. Ring it, and the train that never stops comes through.", "ring for the train", call = "Ring for the train",
		body = { { V3(34, 11, 12), 6, rgb(176, 184, 196), M.Metal }, { V3(34.2, 3, 12.2), 8, rgb(255, 232, 170), M.Neon }, { V3(1, 4, 9), 5, rgb(255, 250, 220), M.Neon, off = 17 } } },
	mine = { "rails", "The runaway cart", "They never fixed the brake on that ore cart. Kick the switch.", "kick the switch", call = "Kick the switch",
		body = { { V3(12, 5, 8), 4, rgb(120, 84, 58), M.WoodPlanks }, { V3(10, 3, 6.4), 7.6, rgb(110, 210, 255), M.Neon }, { V3(13, 1, 8.6), 2, rgb(80, 80, 88), M.Metal } } },
	luggage = { "rails", "All of it at once", "Pull the cord and every trolley in the station goes at the same time.", "pull the cord", call = "Pull the cord",
		body = { { V3(10, 7, 6), 5, rgb(168, 104, 66), M.Leather }, { V3(8, 5, 5), 4, rgb(86, 120, 150), M.Leather, off = 12 }, { V3(8, 9, 6), 6, rgb(190, 160, 96), M.Leather, off = -12 } } },
	pantry = { "rails", "A cheese, rolling", "One wedge holds that whole cheese up there. Kick it out.", "kick the wedge out", call = "Kick the wedge",
		body = { { V3(7, 15, 15), 7.5, rgb(246, 200, 96), M.SmoothPlastic, cyl = true, roll = true }, { V3(7.2, 6, 6), 7.5, rgb(255, 226, 150), M.SmoothPlastic, cyl = true, roll = true } } },
	kingsroad = { "rails", "The king's carriage", "Lift the rope, and a dead king's carriage goes by. It stops for nobody.", "lift the rope", call = "Lift the rope",
		body = { { V3(16, 9, 9), 7, rgb(60, 44, 78), M.SmoothPlastic }, { V3(16.4, 1, 9.4), 11.6, rgb(240, 200, 104), M.Metal }, { V3(10, 7, 3), 5, rgb(170, 220, 255), M.Neon, off = 15, clear = 0.35 } } },
	quarry = { "rails", "A block on rollers", "A whole cut block, on rollers, with one chain on it. Break the chain.", "break the chain", call = "Break the chain",
		body = { { V3(16, 11, 13), 7, rgb(170, 160, 146), M.Limestone }, { V3(17, 1.4, 12), 1.2, rgb(110, 80, 54), M.Wood } } },
	warcamp = { "rails", "The war wagon", "Their war wagon is loaded and it's pointed at them. Let the brake off.", "let the brake off", call = "Let the brake off",
		body = { { V3(18, 7, 10), 6, rgb(116, 54, 44), M.WoodPlanks }, { V3(3, 3, 12), 5, rgb(150, 150, 158), M.Metal, off = 10 }, { V3(1, 9, 5), 13, rgb(190, 60, 50), M.Fabric } } },


	-- ── shake: { post = {height, thick, color, mat}, load = {n, size, color, mat} } ──
	orchard = { "shake", "Ripe ones", "The trees are full. Run into a trunk and get out from under it. Well, they won't.", "run into a tree", post = { 15, 2.6, rgb(116, 82, 56), M.Wood }, load = { 7, 4.4, rgb(230, 70, 60), M.SmoothPlastic, crown = rgb(120, 178, 76) } },
	cavern = { "shake", "Loose crystal", "Those columns hum. Knock one, and what's growing above it lets go.", "knock a humming column", post = { 14, 3, rgb(126, 116, 124), M.Slate }, load = { 6, 4, rgb(120, 214, 255), M.Neon, sharp = true } },
	bamboo = { "shake", "Bent canes", "Canes bent over and tied down. Run into the knot.", "run into the knots", post = { 11, 1.6, rgb(150, 178, 90), M.Wood }, load = { 7, 3.4, rgb(176, 204, 110), M.Wood, sharp = true } },
	library = { "shake", "Overdue", "Shelves stacked by somebody who never meant to come back. Lean on one.", "lean on a stack", post = { 13, 4, rgb(74, 54, 46), M.WoodPlanks }, load = { 8, 3.2, rgb(226, 120, 60), M.Fabric, flat = true } },
	jungle = { "shake", "Old jars", "Clay jars hung in the vines a thousand years ago. The vines are tired.", "tug on a vine", post = { 14, 1.4, rgb(82, 122, 60), M.Grass }, load = { 5, 4.6, rgb(190, 112, 70), M.Brick } },
	upturned = { "shake", "The street above", "There's a street over your head, and it's held on by lamp posts.", "knock a lamp post", post = { 16, 1.4, rgb(80, 86, 96), M.Metal }, load = { 6, 5, rgb(150, 150, 156), M.Concrete, sharp = true } },
	crevasse = { "shake", "Icicles", "Icicles as long as a bus, and the ice they hang from sings when you hit it.", "hit the singing ice", post = { 13, 3, rgb(180, 220, 244), M.Glacier }, load = { 7, 4, rgb(200, 238, 255), M.Ice, sharp = true } },
	ice = { "shake", "Icicles", "The roof is all icicles. Those pillars go right up into it.", "run into a frozen pillar", post = { 13, 3, rgb(196, 226, 246), M.Ice }, load = { 7, 4, rgb(214, 242, 255), M.Ice, sharp = true } },

	-- ── light: { size, color } ──
	grove = { "light", "The lantern moths", "Moths with lamps in them. They like you. Touch one.", "touch the lantern moths", rgb(255, 214, 120), 2.2 },
	sanctum = { "light", "Moonlight, loose", "Bits of moonlight that came off the trees. Walk into one.", "walk into the moonlight", rgb(190, 214, 255), 2.6 },
	papergarden = { "light", "Paper cranes", "Somebody folded a wish into every one of them. Catch a crane.", "catch a paper crane", rgb(255, 252, 236), 2.2, M.SmoothPlastic },
	bog = { "light", "Honest wisps", "Everybody says not to follow the lights in a bog. These ones mean well.", "follow a wisp", rgb(150, 255, 150), 2.2 },

	-- ── pods: { color, mat, size } ──
	nest = { "pods", "Egg sacs", "Egg sacs, and they're moving. Run through them. Yes, really.", "burst the egg sacs", rgb(226, 222, 206), M.Fabric, 4, rgb(150, 255, 90) },
	hive = { "pods", "Sealed cells", "Those cells are nearly done. Break them while they're still wax.", "break the wax cells", rgb(240, 180, 70), M.SmoothPlastic, 4.2, rgb(255, 214, 80) },
	roost = { "pods", "Somebody's eggs", "Wyvern eggs, warm ones. You don't want to be here when they aren't eggs.", "break the wyvern eggs", rgb(196, 172, 140), M.Slate, 4.8, rgb(255, 150, 90) },
	thornmaze = { "pods", "Rosebuds", "Buds as big as you, about to open. Something is curled up in each one.", "break the buds open", rgb(210, 50, 80), M.Fabric, 4, rgb(255, 110, 140) },

	-- ── maw: teeth { color, mat } ──
	burrows = { "maw", "It hears you", "Something is under the sand. It goes for wherever there's the most of you.", "keep them in a crowd, and stay out of it", rgb(236, 214, 170), M.Limestone },
	den = { "maw", "The old one", "They dug their den on top of something older. It snaps at crowds.", "keep them in a crowd, and stay out of it", rgb(236, 226, 204), M.Limestone },
	saltflat = { "maw", "Under the mirror", "There's a second you in the salt, looking up. It's hungry for company.", "keep them in a crowd, and stay out of it", rgb(236, 244, 250), M.Salt },
	tomb = { "maw", "The hungry floor", "The floor of this tomb opens where most of the weight is. They built it that way.", "keep them in a crowd, and stay out of it", rgb(214, 178, 110), M.Sandstone },
	lair = { "maw", "Breath from below", "There's a second dragon, under the floor. It breathes on crowds.", "keep them in a crowd, and stay out of it", rgb(255, 120, 50), M.Neon },

	-- ── gust: { color } ──
	stormpeak = { "gust", "The eye of it", "The storm picks them up and puts them down in one place. Be there.", "hit the heap when the storm drops them", rgb(200, 190, 255) },
	ridge = { "gust", "Off the shoulder", "The mountain shrugs, and everything that isn't holding on slides together.", "hit the heap when they slide together", rgb(230, 236, 244) },
	rift = { "gust", "It closes a little", "The hole in the world pulls. They all end up on top of each other.", "hit the heap when it lets go", rgb(180, 90, 255) },
	dyingstar = { "gust", "Too heavy", "The star breathes in, and nothing in here can stand apart.", "hit the heap when it breathes out", rgb(255, 190, 110) },
	snowfield = { "gust", "Whiteout", "The snow comes in sideways and sweeps them all into one drift.", "hit the drift they end up in", rgb(236, 246, 255) },


	-- ── echo: { color } ──
	mirror = { "echo", "And the one beside it", "In here, what you do to one of them happens to its neighbor too.", "every blow lands twice in here", rgb(220, 230, 255), M.Glass },
	glasswood = { "echo", "It carries", "Hit one, and the glass carries it to the next.", "every blow lands twice in here", rgb(180, 240, 220), M.Glass },
	obsidian = { "echo", "Two edges", "Black glass cuts both ways. Every blow in here has a second edge.", "every blow lands twice in here", rgb(150, 110, 190), M.Glass },
	choir = { "echo", "They repeat it", "The faces on the wall say everything twice. So do you, in here.", "every blow lands twice in here", rgb(244, 230, 190), M.Marble },

	-- ── risen: { color } ──
	graveyard = { "risen", "Not staying down", "What falls in here gets up again, and it's forgotten whose side it was on.", "what falls gets up on your side", rgb(150, 255, 190) },
	crypt = { "risen", "Old promises", "The dead here owe somebody one more fight. Today that's you.", "what falls gets up on your side", rgb(120, 255, 200) },
	lichtower = { "risen", "His mistake", "The lich taught this hall to raise the dead. He never said for whom.", "what falls gets up on your side", rgb(140, 220, 255) },
	manor = { "risen", "The staff", "The house has its own people. Anything that falls in here joins them.", "what falls gets up on your side", rgb(220, 200, 255) },

	-- ── called: { who, color } ──
	colosseum = { "called", "What the crowd wants", "The stands are full after all. They're shouting for one of them.", "drop the one they're shouting for", "The crowd wants this one", rgb(255, 200, 90) },
	market = { "called", "Today's special", "Someone behind the stalls is shouting prices. For them. By name.", "drop the one with the price on it", "Today's special", rgb(255, 214, 90) },


	-- ── wheel, still: { color } ──
	funfair = { "wheel", "The wheel of fortune", "Three free spins. Run into it. Everyone's a winner, it says, nearly.", "spin the wheel", rgb(255, 206, 90) },
	carnival = { "still", "The bell between acts", "When the bell rings, every puppet in here has to stop. You are not a puppet.", "they stop when the bell rings", rgb(255, 206, 120) },
	lastshow = { "called", "They all point at one", "The seats are full of puppets, and every hand points at the same one. Drop that one.", "drop the one they point at", "They point at this one", rgb(255, 150, 130) },
	nightschool = { "still", "The bell", "When the bell goes, nobody in here may move. Nobody said that about you.", "they freeze when the bell rings", rgb(255, 240, 190) },

	-- ── beat: { color } ──
	throne = { "beat", "The old order", "The tower still gives orders. Stand where the light is and they're yours.", "stand in the light when it strikes", rgb(190, 110, 255) },
	eclipse = { "beat", "What's left of the sun", "The sun is out, but not quite. Stand in the last of it.", "stand in the light when it strikes", rgb(255, 170, 80) },
	firstgate = { "beat", "The first one", "Every Gate there ever was breathes in time with this one. Stand in it.", "stand in the light when it breathes", rgb(120, 220, 255) },
	worldspine = { "beat", "A pulse", "The spine still has a pulse. Stand on it when it comes past.", "stand in the light when it beats", rgb(255, 130, 130) },
	roots = { "beat", "Sap rising", "The tree's heart beats once in a while. Stand where it shows.", "stand in the light when it beats", rgb(160, 255, 130) },

	-- ── the four big ones (server/HunterLive/DungeonOwnMore): { colour, look or stone, material, role } ──
	forge = { "swing", "The great hammer", "The hammer broke its stops years ago and has been going ever since. Get them under it.", "get them in the hammer's way", rgb(255, 140, 60), "hammer" },
	citadel = { "swing", "A loose bell", "One of the great bells came off its beam. It still swings. Get them in its way.", "get them in the bell's way", rgb(170, 220, 255), "bell" },
	fort = { "swing", "The gate log", "A log on two chains, made to stop a crowd at a gate. They're the crowd now.", "get them in the log's way", rgb(255, 190, 110), "log" },
	opera = { "swing", "The chandelier", "It has been about to fall for a hundred years. Until then it swings.", "get them in the chandelier's way", rgb(255, 226, 150), "chandelier" },
	cathedral = { "swing", "The hanging shard", "The biggest crystal in here hangs on a thread, and it sings as it goes by.", "get them in the shard's way", rgb(200, 170, 255), "shard" },
	wreck = { "swing", "Her anchor", "The ship still rolls, and her anchor is loose in the hold. It goes where she goes.", "get them in the anchor's way", rgb(150, 236, 220), "anchor" },
	bastion = { "swing", "The full ladle", "A ladle of hot brass going to and fro on its chain. Nobody put the lid on.", "get them in the ladle's way", rgb(255, 150, 60), "ladle" },
	giant = { "swing", "Somebody's swing", "A giant's child left a stone on a rope, and it's still going.", "get them in the stone's way", rgb(226, 200, 160), "stone" },
	clockwork = { "hands", "The hands", "You're standing on a clock, and it's right. What the hands pass over, they strike.", "get them in the way of the hands", rgb(255, 196, 96), "brass" },
	hourglass = { "hands", "The long shadow", "This floor is a sundial. Its shadow goes round, and takes what it crosses.", "get them in the shadow's way", rgb(255, 214, 132), "sand" },
	celestial = { "hands", "Sun hand, moon hand", "The sun has a hand on this floor and the moon has another. They go round.", "get them in the way of the hands", rgb(255, 236, 170), "sun" },
	observatory = { "hands", "The orrery", "Two arms of brass with planets on the ends, going round. Planets are heavy.", "get them in the planets' way", rgb(150, 200, 255), "planet" },
	mushroom = { "bounce", "Bouncy caps", "Those flat caps are springy. Run onto one, and come down on somebody.", "bounce on the caps, land on them", rgb(224, 92, 84), M.SmoothPlastic, rgb(255, 232, 206), "mushroom_cap" },
	slime = { "bounce", "The wobbly bits", "Some of this floor is more of a trampoline. Run onto it, and land on them.", "bounce, and land on them", rgb(110, 226, 140), M.Glass, rgb(200, 255, 190) },
	toybox = { "bounce", "Toy drums", "Toy drums as wide as a room. Jump on one, and come down on somebody.", "bounce on the drums, land on them", rgb(232, 84, 84), M.SmoothPlastic, rgb(255, 224, 120) },
	caldera = { "bounce", "Steam vents", "The mountain blows off steam through the floor. Stand on it and you go too.", "ride a vent up, land on them", rgb(74, 60, 60), M.Basalt, rgb(255, 130, 60) },
	lavatube = { "bounce", "Hot air", "Hot air comes up through the crust. It'll carry you up. Down is up to you.", "ride a vent up, land on them", rgb(66, 54, 56), M.Basalt, rgb(255, 150, 70) },
	skyisle = { "bounce", "Updrafts", "The wind comes up through the floor here. It throws you, and you land hard.", "ride the wind up, land on them", rgb(214, 226, 240), M.Marble, rgb(150, 220, 255) },
	starfall = { "bounce", "Light as anything", "The star took the weight out of bits of this floor. Step there and see.", "step on the light floor, land on them", rgb(60, 66, 110), M.Slate, rgb(170, 200, 255) },
	drowned = { "tide", "The drains back up", "The drains fill all at once. Get on a lit stone when the water comes. They won't.", "water coming: get on a lit stone", rgb(70, 150, 140), rgb(120, 132, 128) },
	ruin = { "tide", "The lake comes in", "There's a lake on the other side of that wall, and it visits. Get on a lit stone.", "water coming: get on a lit stone", rgb(70, 176, 170), rgb(136, 150, 140), M.Limestone },
	coral = { "tide", "The tide", "The sea was here first, and it comes back to look. Get on a lit stone.", "water coming: get on a lit stone", rgb(80, 190, 214), rgb(236, 150, 140), M.Limestone },
	lilypond = { "tide", "The pond gets up", "Every so often the pond stands up and has a look. Get on a lit stone.", "water coming: get on a lit stone", rgb(110, 190, 220), rgb(120, 180, 96), M.Grass },
	leviathan = { "tide", "It swallows", "You're inside it, and it swallows. Get on a lit stone when it does.", "it swallows: get on a lit stone", rgb(190, 110, 120), rgb(236, 220, 200), M.Limestone },
	glasssea = { "tide", "The sea remembers", "This sea has never moved. It moves now. Get on a lit stone.", "water coming: get on a lit stone", rgb(90, 130, 190), rgb(150, 164, 190) },
}
Own.OF = {}
for place, e in OF do
	Own.OF[place] = { place = place, how = e[1], name = e[2], line = e[3], hint = e[4], a = e[5], b = e[6], c = e[7], d = e[8], call = e.call, body = e.body, post = e.post, load = e.load }
end

-- whose hall is this? (a Gate of two places: the first half's is the other's)
function Own.of(inst: any, room: any): any?
	return Own.OF[(room.layout or {}).place or inst.theme]
end

function Own.install(K: any): any
	local T, X = Own.TUNE, K.X
	local G: any = {}
	local flat, people, nearest, alive, plain, posOf, part, lamp, label, named, unname, boom, blast, hush, spots, glide =
		K.flat, K.people, K.nearest, K.alive, K.plain, K.posOf, K.part, K.lamp, K.label, K.named, K.unname, K.boom, K.blast, K.hush, K.spots, K.glide

	local function floorOf(room: any): number
		return room.layout.floorY or room.layout.center.Y
	end
	-- where most of them stand: a point, and how many within r of it
	local function densest(list: { Vector3 }, r: number): (Vector3?, number)
		local best, most = nil, 0
		for _, p in list do
			local n, sum = 0, V3()
			for _, q in list do
				if flat(p, q) <= r then
					n += 1
					sum += q
				end
			end
			if n > most then
				best, most = sum / n, n
			end
		end
		return best, most
	end
	local function places(room: any): { Vector3 }
		local out = {}
		for _, m in alive(room) do
			table.insert(out, posOf(m))
		end
		return out
	end

	-- ── RAILS ──
	-- a lane from wall to wall that no pillar stands in, as near as there is one to where they are
	local function lane(room: any): number
		local L = room.layout
		local half = T.rails.width / 2
		local lo, hi = L.center.Z - L.size.Y / 2 + half + 3, L.center.Z + L.size.Y / 2 - half - 3
		local list = places(room)
		local best, value = L.center.Z, -math.huge
		for k = 0, 16 do
			local z = lo + (hi - lo) * k / 16
			local v = 0
			for _, p in list do
				v += math.max(0, 1 - math.max(0, math.abs(p.Z - z) - half) / 14)
			end
			for _, o in L.obstacles or {} do
				if math.abs(o.z - z) < half * 0.6 + (o.r or 2) then
					v -= 0.7
				end
			end
			if v > value then
				best, value = z, v
			end
		end
		return best
	end
	G.rails = {
		wake = function(inst: any, room: any, turn: any)
			turn.posts, turn.uses, turn.ready, turn.hits = {}, T.rails.uses, 0, 0
			for _, at in spots(room, 2, 24) do
				local pole = part(inst, turn, "Call", V3(1, 6, 1), CFrame.new(at + V3(0, 3, 0)), rgb(70, 70, 78), M.Metal)
				local knob = part(inst, turn, "Call", V3(2.6, 2.6, 2.6), CFrame.new(at + V3(0, 6.6, 0)), rgb(255, 206, 90), M.Neon, BALL)
				lamp(knob, rgb(255, 206, 110), 16, 1.2)
				table.insert(turn.posts, { at = at, knob = knob, pole = pole, words = label(knob, turn.own.call, rgb(255, 226, 150), 3) })
			end
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			local L = room.layout
			local b = turn.blow
			if b and now >= b.at then
				local k = math.clamp((now - b.at) / T.rails.across, 0, 1)
				if not b.parts then
					b.parts = {}
					local to = V3(b.way * (L.size.X - 16), 0, 0)
					for _, s in turn.own.body do
						local spin = CFrame.new()
						local from = CFrame.new(b.from + V3(b.way * (8 + (s.off or 0)), s[2], 0)) * (if s.cyl and s.roll then CFrame.Angles(0, math.pi / 2, 0) else spin)
						local p = part(inst, turn, "Crossing", s[1], from, s[3], s[4], if s.ball then BALL elseif s.cyl then CYL else nil, s.clear)
						glide(p, from + to, T.rails.across)
						table.insert(b.parts, p)
					end
					boom(b.from + V3(b.way * 6, 5, 0), 14, rgb(210, 200, 190), inst, "pass")
				end
				-- (whatever is in the way goes as it gets there)
				for _, m in alive(room) do
					local p = posOf(m)
					if not b.hit[m] and math.abs(p.Z - b.from.Z) <= T.rails.width / 2 + (m.def.size or 1) and (p.X - b.from.X) * b.way <= L.size.X * k + 6 then
						b.hit[m] = true
						if not m.boss and not m.mid then
							turn.hits += 1
							X.hurt(m, m.hum.MaxHealth * (if m.elite or m.turned then T.rails.big else T.rails.share), b.by)
							hush(m, now + 0.8)
						end
					end
				end
				if k >= 1 then
					boom(V3(L.center.X + b.way * (L.size.X / 2 - 6), floorOf(room) + 4, b.from.Z), 13, rgb(210, 200, 190), inst)
					for _, p in b.parts do
						p:Destroy()
					end
					for _, p in b.mouths do
						p:Destroy()
					end
					turn.blow = nil
				end
				return
			end
			local open = not b and turn.uses > 0 and now >= turn.ready
			if turn.open ~= open then
				turn.open = open
				for _, p in turn.posts do
					p.words.Text = if open then turn.own.call elseif turn.uses <= 0 then "That was the last" else "..."
					p.knob.Color = if open then rgb(255, 206, 90) else rgb(120, 110, 96)
				end
			end
			if not open then
				return
			end
			for _, p in turn.posts do
				local w, d = nearest(people(inst), p.at)
				if w and d < 4.8 then
					turn.uses -= 1
					turn.ready = now + T.rails.warn + T.rails.across + T.rails.rest
					local z, way = lane(room), if p.at.X > L.center.X then -1 else 1
					local from = V3(L.center.X - way * L.size.X / 2, floorOf(room), z)
					turn.blow = { at = now + T.rails.warn, from = from, way = way, by = w.player, hit = {}, mouths = {} }
					for _, side in { -1, 1 } do
						-- (it comes out of the dark and goes back into it)
						table.insert(turn.blow.mouths, part(inst, turn, "Mouth", V3(0.6, 15, T.rails.width + 2), CFrame.new(L.center.X + side * (L.size.X / 2 - 0.6), floorOf(room) + 7.5, z), rgb(8, 8, 12), M.SmoothPlastic))
						table.insert(turn.blow.mouths, part(inst, turn, "Mouth", V3(0.7, 0.6, T.rails.width + 2.4), CFrame.new(L.center.X + side * (L.size.X / 2 - 0.8), floorOf(room) + 15.2, z), rgb(255, 170, 70), M.Neon))
					end
					X.mark(inst, "line", from, { dir = V3(way, 0, 0), length = L.size.X, width = T.rails.width, source = "hazard" }, T.rails.warn, X.dmg(inst) * T.rails.dmg)
					boom(p.at + V3(0, 6, 0), 5, rgb(255, 206, 110), inst, "ring")
					return
				end
			end
		end,
	}

	-- ── SHAKE ──
	G.shake = {
		wake = function(inst: any, room: any, turn: any)
			turn.list, turn.hits = {}, 0
			local P, L = turn.own.post, turn.own.load
			for k, at in spots(room, T.shake.n, 20) do
				local trunk = part(inst, turn, "Shake", V3(P[1], P[2], P[2]), CFrame.new(at + V3(0, P[1] / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2), P[3], P[4], CYL)
				local top = {}
				for i = 1, L[1] do
					local ang, r = i / L[1] * math.pi * 2 + k, 2.6 + (i % 3) * 2.2
					local size = if L.sharp then V3(L[2] * 0.5, L[2] * 1.7, L[2] * 0.5) elseif L.flat then V3(L[2], L[2] * 0.4, L[2] * 0.8) else V3(L[2], L[2], L[2])
					local cf = CFrame.new(at + V3(math.cos(ang) * r, P[1] - 1 + (i % 2) * 1.6, math.sin(ang) * r)) * CFrame.Angles(0, ang, if L.flat then 0.3 else 0)
					table.insert(top, part(inst, turn, "Load", size, cf, L[3], L[4], if L.sharp or L.flat then nil else BALL, if L[4] == M.Glass or L[4] == M.Ice then 0.25 else 0))
				end
				if L.crown then
					for i = 1, 3 do
						local ang = i / 3 * math.pi * 2
						part(inst, turn, "Crown", V3(9, 9, 9), CFrame.new(at + V3(math.cos(ang) * 3.4, P[1] + 3 + i, math.sin(ang) * 3.4)), L.crown, M.Grass, BALL)
					end
				end
				local ring = part(inst, turn, "Ring", V3(0.2, 10, 10), CFrame.new(at + V3(0, 0.15, 0)) * CFrame.Angles(0, 0, math.pi / 2), L[3], M.Neon, CYL, 0.75)
				turn.list[k] = { at = at, trunk = trunk, top = top, ring = ring }
			end
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			local here = people(inst)
			for _, s in turn.list do
				if not s.at2 then
					local w, d = nearest(here, s.at)
					if w and d < 4.8 then
						s.at2, s.by = now + T.shake.fall, w.player
						boom(s.at + V3(0, 3, 0), 5, turn.own.load[3], inst, "kick")
						for i, p in s.top do
							local ang, r = i * 2.4, 3 + (i % 4) * 2.4
							glide(p, CFrame.new(s.at + V3(math.cos(ang) * r, 1.4, math.sin(ang) * r)), T.shake.fall)
						end
						s.ring:Destroy()
					end
				elseif not s.gone and now >= s.at2 then
					s.gone = true
					turn.hits += blast(room, s.at, T.shake.reach, T.shake.share, T.shake.big, T.shake.boss, s.by, inst)
					boom(s.at + V3(0, 2, 0), T.shake.reach, turn.own.load[3], inst, "drop")
					for _, p in s.top do
						p:Destroy()
					end
				end
			end
		end,
	}

	-- ── LIGHT ──
	G.light = {
		wake = function(inst: any, room: any, turn: any)
			turn.list, turn.got = {}, 0
			for k, at in spots(room, T.light.n, 16) do
				local size = turn.own.b
				local body = part(inst, turn, "Light", V3(size, size, size), CFrame.new(at + V3(0, 3.4, 0)), turn.own.a, turn.own.c or M.Neon, BALL)
				local halo = part(inst, turn, "Light", V3(size, size, size) * 2.4, body.CFrame, turn.own.a, M.ForceField, BALL, 0.2)
				lamp(body, turn.own.a, 22, 1.5)
				turn.list[k] = { at = at, body = body, halo = halo, k = k }
			end
		end,
		step = function(inst: any, room: any, turn: any, now: number, dt: number)
			local here = people(inst)
			for _, l in turn.list do
				if l.back then
					if now >= l.back and turn.got + 1 <= T.light.most then
						l.back = nil
						local list = room.layout.spawns
						l.at = V3(list[(l.k * 5 + turn.got * 3) % #list + 1].X, l.at.Y, list[(l.k * 5 + turn.got * 3) % #list + 1].Z)
						l.body.Transparency, l.halo.Transparency = 0, 0.2
						l.body.CFrame, l.halo.CFrame = CFrame.new(l.at + V3(0, 3.4, 0)), CFrame.new(l.at + V3(0, 3.4, 0))
					end
					continue
				end
				local w, d = nearest(here, l.at)
				if w and d < T.light.near then
					turn.got += 1
					l.back = now + T.light.again
					l.body.Transparency, l.halo.Transparency = 1, 1
					X.mend(inst, w.player, T.light.mend, T.light.mana)
					boom(l.at + V3(0, 3, 0), 5, turn.own.a, inst, "light")
				else
					local ang = now * 0.35 + l.k * 2.1
					local to = l.at + V3(math.cos(ang), 0, math.sin(ang)) * T.light.drift * math.min(dt, 0.3)
					if K.inside(room, to) then
						l.at = to
					end
					local cf = CFrame.new(l.at + V3(0, 3.4 + math.sin(now * 1.6 + l.k) * 0.7, 0))
					glide(l.body, cf, dt)
					glide(l.halo, cf, dt)
				end
			end
		end,
	}

	-- ── PODS ──
	G.pods = {
		wake = function(inst: any, room: any, turn: any, now: number)
			turn.list, turn.hatched, turn.popped = {}, 0, 0
			for k, at in spots(room, T.pods.n, 8) do
				local s = turn.own.c * (0.85 + (k % 3) * 0.14)
				local body = part(inst, turn, "Pod", V3(s, s, s), CFrame.new(at + V3(0, s * 0.42, 0)), turn.own.a, turn.own.b, BALL)
				local heart = part(inst, turn, "Pod", V3(s, s, s) * 0.45, CFrame.new(at + V3(0, s * 0.8, 0)), turn.own.d, M.Neon, BALL)
				if k % 2 == 1 then
					lamp(heart, turn.own.d, 12, 0.9)
				end
				turn.list[k] = { at = at, body = body, heart = heart, s = s, till = now + T.pods.hatch + k * 0.7 }
			end
		end,
		step = function(inst: any, room: any, turn: any, now: number, dt: number)
			local here = people(inst)
			for k, p in turn.list do
				if p.gone then
					continue
				end
				local w, d = nearest(here, p.at)
				if w and d < T.pods.near then
					p.gone = true
					turn.popped += 1
					boom(p.at + V3(0, 2, 0), T.pods.reach, turn.own.d, inst, "pop")
					blast(room, p.at, T.pods.reach, T.pods.share, T.pods.big, nil, w.player)
					for _, m in alive(room) do
						if not m.boss and not m.mid and flat(posOf(m), p.at) <= T.pods.reach then
							hush(m, now + T.pods.slow)
						end
					end
				elseif now >= p.till then
					p.gone = true
					if turn.hatched < T.pods.most then
						turn.hatched += 1
						local kinds = X.pack(inst, room, 1, 70 + k)
						X.spawn(inst, room, p.at, kinds[1], { wave = room.wave or 1, summoned = true })
						boom(p.at + V3(0, 2, 0), 5, turn.own.d, inst, "crack")
					end
				else
					-- (the nearer it is to opening, the harder it shakes)
					local near = math.clamp(1 - (p.till - now) / 8, 0, 1)
					glide(p.body, CFrame.new(p.at + V3(math.sin(now * 23 + k) * 0.35 * near, p.s * 0.42 + math.sin(now * 2 + k) * 0.12, 0)), dt)
				end
				if p.gone then
					p.body:Destroy()
					p.heart:Destroy()
				end
			end
		end,
	}

	-- ── MAW ──
	G.maw = {
		wake = function(_inst: any, _room: any, turn: any, now: number)
			turn.next, turn.hits = now + 2, 0
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			local b = turn.blow
			if b then
				if not b.teeth and now >= b.at then
					b.teeth = {}
					for k = 1, 9 do
						local ang = k / 9 * math.pi * 2
						local at = b.spot + V3(math.cos(ang), 0, math.sin(ang)) * (T.maw.radius - 2)
						local lean = CFrame.lookAt(at, b.spot) * CFrame.Angles(-0.45, 0, 0)
						local p = part(inst, turn, "Tooth", V3(1.8, 9 + (k % 3) * 2, 1.8), lean * CFrame.new(0, -7, 0), turn.own.a, turn.own.b)
						glide(p, lean * CFrame.new(0, 4, 0), 0.18)
						b.teeth[k] = { p = p, down = lean * CFrame.new(0, -9, 0) }
					end
					turn.hits += blast(room, b.spot, T.maw.radius, T.maw.share, T.maw.big, nil, b.by)
					boom(b.spot + V3(0, 2, 0), T.maw.radius, turn.own.a, inst, "gulp")
				elseif b.teeth and now >= b.at + 0.7 and not b.back then
					b.back = true
					for _, t in b.teeth do
						glide(t.p, t.down, 0.4)
					end
				elseif b.back and now >= b.at + 1.3 then
					for _, t in b.teeth do
						t.p:Destroy()
					end
					turn.blow = nil
				end
				return
			end
			if now < turn.next or #alive(room) == 0 then
				return
			end
			turn.next = now + T.maw.every
			local list, here = places(room), people(inst)
			for _, w in here do
				table.insert(list, w.at)
			end
			local at, n = densest(list, T.maw.radius)
			if at and n >= 2 then
				local w = nearest(here, at)
				turn.blow = { at = now + T.maw.warn, spot = V3(at.X, floorOf(room), at.Z), by = w and w.player }
				X.mark(inst, "circle", turn.blow.spot, { radius = T.maw.radius, source = "hazard" }, T.maw.warn, X.dmg(inst) * T.maw.dmg)
			end
		end,
	}

	-- ── GUST ──
	G.gust = {
		wake = function(_inst: any, _room: any, turn: any, now: number)
			turn.next, turn.heaps = now + 2.2, 0
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			local b = turn.blow
			if b then
				local over = now >= b.till
				for _, m in alive(room) do
					if not m.boss and not m.mid and not m.leaveBe then
						if not over then
							m.lureAt, m.lureUntil, m.busyUntil = X.steer(m, posOf(m), b.spot), b.till + 0.1, b.till
							m.cool = math.max(m.cool or 0, b.till)
							m.hum.WalkSpeed = T.gust.speed
						else
							m.hum.WalkSpeed = m.baseSpeed or 14
							hush(m, now + T.gust.stun)
						end
					end
				end
				if over then
					turn.heaps += 1
					boom(b.spot + V3(0, 3, 0), 15, turn.own.a, inst, "drop")
					b.disc:Destroy()
					turn.blow = nil
				end
				return
			end
			local list = alive(room)
			if now < turn.next or #list < 2 then
				return
			end
			local here = people(inst)
			if #here == 0 then
				return
			end
			turn.next = now + T.gust.every
			-- (a heap where you can get at it: open floor, a few steps from somebody)
			local w = here[(turn.heaps % #here) + 1]
			local best, off = nil, math.huge
			for _, s in room.layout.spawns do
				local d = math.abs(flat(s, w.at) - T.gust.off)
				if d < off then
					best, off = s, d
				end
			end
			local spot = V3(best.X, floorOf(room), best.Z)
			local disc = part(inst, turn, "Heap", V3(0.3, 4, 4), CFrame.new(spot + V3(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2), turn.own.a, M.Neon, CYL, 0.6)
			turn.blow = { till = now + T.gust.pull, spot = spot, disc = disc }
			boom(spot + V3(0, 3, 0), 30, turn.own.a, inst, "gust")
		end,
		stop = function(turn: any)
			turn.blow = nil
		end,
	}

	-- ── ECHO ──
	G.echo = {
		wake = function(inst: any, room: any, turn: any)
			turn.last, turn.hits = {}, 0
			for _, at in spots(room, 3, 22) do
				part(inst, turn, "Pane", V3(5, 10, 0.4), CFrame.new(at + V3(0, 6, 0)) * CFrame.Angles(0.06, at.X, 0), turn.own.a, turn.own.b, nil, if turn.own.b == M.Glass then 0.45 else 0)
				part(inst, turn, "Pane", V3(5.6, 0.7, 1.2), CFrame.new(at + V3(0, 0.6, 0)) * CFrame.Angles(0, at.X, 0), turn.own.a, M.Neon, nil, 0.2)
			end
		end,
		step = function(inst: any, room: any, turn: any)
			local list = alive(room)
			local here, shown = people(inst), 0
			for _, m in room.monsters do
				local was, is = turn.last[m], X.hp(m)
				if was and was - is > 0.5 and m.model.PrimaryPart then
					local at, best, bd = posOf(m), nil, T.echo.reach
					for _, o in list do
						local d = if o ~= m and not o.leaveBe then flat(posOf(o), at) else math.huge
						if d < bd and X.hp(o) > 0 then
							best, bd = o, d
						end
					end
					if best then
						local w = nearest(here, at)
						turn.hits += 1
						X.hurt(best, (was - is) * (if best.elite or best.mid or best.turned then T.echo.big else T.echo.share), w and w.player)
						if shown < 3 then
							shown += 1
							boom(posOf(best) + V3(0, 1, 0), 4, turn.own.a, inst, "echo")
						end
					end
				end
			end
			-- (an echo has no echo)
			for _, m in room.monsters do
				turn.last[m] = X.hp(m)
			end
		end,
	}

	-- ── RISEN ──
	G.risen = {
		wake = function(_inst: any, _room: any, turn: any)
			turn.seen, turn.fell, turn.mine, turn.rose = {}, 0, {}, 0
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			for _, m in room.monsters do
				if X.hp(m) > 0 then
					if m.model.PrimaryPart then
						turn.seen[m] = posOf(m)
					end
				elseif turn.seen[m] then
					local at = turn.seen[m]
					turn.seen[m] = nil
					turn.fell += 1
					if not m.boss and turn.fell % T.risen.every == 1 and #turn.mine < T.risen.most and #alive(room) > 0 then
						local w = nearest(people(inst), at)
						local a = K.ally(inst, turn, at, m.kind, "On your side", turn.own.a, 1)
						if a then
							a.till, a.by, a.bite, a.big = now + T.risen.stay, w and w.player, T.risen.bite, T.risen.big
							turn.rose += 1
							table.insert(turn.mine, a)
							-- (said as it gets up; after that its glow says it. Two of them side by side lay their words
							-- on each other all through the fight)
							task.delay(3, function()
								pcall(function()
									a.words.Text = ""
								end)
							end)
							boom(at + V3(0, 1, 0), 7, turn.own.a, inst, "rise")
						end
					end
				end
			end
			for i = #turn.mine, 1, -1 do
				if not K.fightsFor(inst, room, turn.mine[i], now) then
					table.remove(turn.mine, i)
				end
			end
		end,
		stop = function(turn: any)
			for _, a in turn.mine or {} do
				pcall(X.Npcs.removeMonster, a.m)
			end
			turn.mine = {}
		end,
	}

	-- ── CALLED ──
	G.called = {
		wake = function(_inst: any, _room: any, turn: any, now: number)
			turn.next, turn.won, turn.k = now + 1.5, 0, 0
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			local c = turn.now
			if c then
				if X.hp(c.m) <= 0 then
					turn.now, turn.next = nil, now + T.called.gap
					turn.won += 1
					local w = nearest(people(inst), c.at)
					if turn.won <= T.called.pays then
						X.crystals(inst, c.at, 1, floorOf(room))
					end
					for _, h in people(inst) do
						X.mend(inst, h.player, T.called.mend, T.beat.mana)
					end
					boom((if w then w.at else c.at) + V3(0, 3, 0), 6, turn.own.b, inst, "cheer")
				elseif now >= c.till then
					unname(c.m)
					c.m.model:SetAttribute("EliteName", nil)
					turn.now, turn.next = nil, now + T.called.gap
				else
					c.at = posOf(c.m)
					c.words.Text = string.format("%s  %d", turn.own.a, math.ceil(c.till - now))
				end
				return
			end
			if now < turn.next then
				return
			end
			-- (one within reach of somebody, not the same one twice while there is another)
			local list, here = plain(room), people(inst)
			local best, bd = nil, math.huge
			for _, m in list do
				local _, d = nearest(here, posOf(m))
				d += if m == turn.last then 60 else 0
				if d < bd then
					best, bd = m, d
				end
			end
			if best then
				turn.last = best
				turn.now = { m = best, at = posOf(best), till = now + T.called.clock, words = named(best, turn.own.a, turn.own.b, true) }
			end
		end,
		stop = function(turn: any)
			if turn.now and X.hp(turn.now.m) > 0 then
				pcall(unname, turn.now.m)
			end
		end,
	}

	-- ── BEAT ──
	G.beat = {
		wake = function(inst: any, room: any, turn: any, now: number)
			turn.list, turn.k, turn.hits, turn.with = spots(room, 6, 14), 1, 0, 0
			if #turn.list == 0 then
				turn.over = true
				return
			end
			local r = T.beat.radius
			local lie = CFrame.Angles(0, 0, math.pi / 2)
			turn.rim = part(inst, turn, "Beat", V3(0.16, r * 2, r * 2), CFrame.new(turn.list[1] + V3(0, 0.12, 0)) * lie, turn.own.a, M.Neon, CYL, 0.78)
			turn.heart = part(inst, turn, "Beat", V3(0.2, 1, 1), CFrame.new(turn.list[1] + V3(0, 0.18, 0)) * lie, turn.own.a, M.Neon, CYL, 0.4)
			lamp(turn.rim, turn.own.a, 26, 1.6)
			-- (the first one soon: a hall at E is over in ten seconds)
			turn.at = now + T.beat.first
			K.tween(turn.heart, { Size = V3(0.2, r * 2, r * 2) }, T.beat.first)
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			if turn.over or now < turn.at then
				return
			end
			local spot = turn.list[(turn.k - 1) % #turn.list + 1]
			for _, w in people(inst) do
				if flat(w.at, spot) <= T.beat.radius + 1 then
					turn.with += 1
					turn.hits += blast(room, w.at, T.beat.reach, T.beat.share, T.beat.big, T.beat.boss, w.player, inst)
					X.mend(inst, w.player, 0, T.beat.mana)
					boom(w.at, T.beat.reach, turn.own.a, inst, "beat")
				end
			end
			turn.k += 1
			if turn.k > T.beat.most then
				turn.over = true
				turn.rim:Destroy()
				turn.heart:Destroy()
				return
			end
			-- (and it's somewhere else)
			spot = turn.list[(turn.k - 1) % #turn.list + 1]
			local lie = CFrame.Angles(0, 0, math.pi / 2)
			turn.at = now + T.beat.every
			turn.rim.CFrame = CFrame.new(spot + V3(0, 0.12, 0)) * lie
			turn.heart.CFrame, turn.heart.Size = CFrame.new(spot + V3(0, 0.18, 0)) * lie, V3(0.2, 1, 1)
			K.tween(turn.heart, { Size = V3(0.2, T.beat.radius * 2, T.beat.radius * 2) }, T.beat.every)
		end,
	}
	-- ── WHEEL ──
	local FACES = { { "stop", "They all stop" }, { "coins", "Three crystals" }, { "mend", "Your Health and mana" }, { "burst", "A big bang" }, { "more", "Two more of them" } }
	G.wheel = {
		wake = function(inst: any, room: any, turn: any)
			local at = K.middle(room)
			turn.at, turn.spins, turn.ready, turn.k, turn.got = at, T.wheel.spins, 0, (inst.id * 3 + room.index) % 5, {}
			part(inst, turn, "Wheel", V3(2, 9, 2), CFrame.new(at + V3(0, 4.5, 1.6)), rgb(120, 84, 56), M.Wood)
			turn.rim = part(inst, turn, "Wheel", V3(1, 13, 13), CFrame.new(at + V3(0, 9, 0.4)) * CFrame.Angles(0, math.pi / 2, 0), rgb(248, 232, 204), M.WoodPlanks, CYL)
			turn.spokes = {}
			for k = 1, 5 do
				turn.spokes[k] = part(inst, turn, "Wheel", V3(3.6, 5.4, 0.5), CFrame.new(at + V3(0, 9, -0.3)) * CFrame.Angles(0, 0, k / 5 * math.pi * 2) * CFrame.new(0, 3.4, 0), ({ rgb(120, 200, 255), rgb(255, 206, 90), rgb(120, 230, 150), rgb(255, 120, 80), rgb(150, 90, 170) })[k], M.SmoothPlastic)
			end
			-- (the fields stand still and the needle goes round)
			turn.hub, turn.ang = CFrame.new(at + V3(0, 9, -0.9)), 0
			turn.needle = part(inst, turn, "Needle", V3(0.8, 5.4, 0.4), turn.hub * CFrame.new(0, 2.7, 0), rgb(40, 34, 44), M.Metal)
			part(inst, turn, "Wheel", V3(0.7, 2, 2), turn.hub * CFrame.Angles(0, math.pi / 2, 0), rgb(255, 224, 140), M.Neon, CYL)
			local pin = part(inst, turn, "Wheel", V3(1.2, 2.4, 0.9), CFrame.new(at + V3(0, 16.6, -0.4)), rgb(255, 224, 140), M.Neon)
			lamp(pin, rgb(255, 214, 120), 24, 1.6)
			turn.words = label(pin, "Spin it", rgb(255, 226, 150), 3)
		end,
		step = function(inst: any, room: any, turn: any, now: number, dt: number)
			if turn.lands then
				-- (in short steps: a tween goes straight from one place to the next, and would cut the circle)
				local k = math.clamp((now + dt - turn.from) / T.wheel.turn, 0, 1)
				local ang = turn.ang + (turn.to - turn.ang) * (1 - (1 - k) ^ 2)
				glide(turn.needle, turn.hub * CFrame.Angles(0, 0, ang) * CFrame.new(0, 2.7, 0), dt)
				if now < turn.lands then
					return
				end
				turn.lands, turn.ang = nil, turn.to
				local face = FACES[turn.k + 1]
				local what, w = face[1], nearest(people(inst), turn.at)
				turn.got[what] = true
				turn.words.Text = face[2]
				boom(turn.at + V3(0, 9, 0), 7, rgb(255, 214, 120), inst, "cheer")
				if what == "stop" then
					for _, m in alive(room) do
						if not m.boss and not m.mid then
							hush(m, now + T.wheel.stop)
						end
					end
				elseif what == "coins" then
					X.crystals(inst, turn.at + V3(0, 0, -5), T.wheel.coins, floorOf(room))
				elseif what == "mend" then
					for _, h in people(inst) do
						X.mend(inst, h.player, T.wheel.mend, T.wheel.mana)
					end
				elseif what == "burst" then
					boom(turn.at + V3(0, 3, 0), T.wheel.reach, rgb(255, 120, 80), inst)
					blast(room, turn.at, T.wheel.reach, T.wheel.share, T.wheel.big, nil, w and w.player)
				else
					-- (nearly everyone: and they drop what they came with)
					for k, kind in X.pack(inst, room, 2, 40 + turn.spins) do
						local a = k * math.pi
						X.spawn(inst, room, turn.at + V3(math.cos(a) * 8, 0, math.sin(a) * 8 - 4), kind, { wave = room.wave or 1, summoned = true })
					end
					X.crystals(inst, turn.at + V3(0, 0, -5), 1, floorOf(room))
				end
				return
			end
			if turn.spins <= 0 or now < turn.ready then
				return
			end
			if turn.open ~= turn.spins then
				turn.open = turn.spins
				turn.words.Text = string.format("Spin it  %d", turn.spins)
			end
			local _, d = nearest(people(inst), turn.at)
			if d < 5.5 then
				turn.spins -= 1
				turn.lands, turn.ready = now + T.wheel.turn, now + T.wheel.turn + T.wheel.rest
				-- (never the same twice in one hall)
				turn.k = (turn.k + 1 + (inst.id + turn.spins) % 2) % 5
				while turn.got[FACES[turn.k + 1][1]] do
					turn.k = (turn.k + 1) % 5
				end
				turn.words.Text = "..."
				boom(turn.at + V3(0, 9, 0), 5, rgb(255, 214, 120), inst, "ring")
				-- (three fifths of a turn at the least, one and a half at the most)
				local one, field = math.pi * 2, (turn.k + 1) / 5 * math.pi * 2
				turn.from, turn.to = now, turn.ang + one * 0.6 + (field - turn.ang - one * 0.6) % one
			end
		end,
	}

	-- ── STILL ──
	G.still = {
		wake = function(_inst: any, _room: any, turn: any, now: number)
			turn.next, turn.times = now + 2.6, 0
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			if turn.till then
				if now >= turn.till then
					turn.till = nil
					for _, m in alive(room) do
						local g = m.model:FindFirstChild("Still")
						if g then
							g:Destroy()
						end
					end
				end
				return
			end
			if now < turn.next or turn.times >= T.still.most or #alive(room) == 0 then
				return
			end
			turn.times += 1
			turn.next, turn.till = now + T.still.every, now + T.still.hold
			boom(K.middle(room) + V3(0, 6, 0), 60, turn.own.a, inst, "gong")
			for _, m in alive(room) do
				hush(m, now + (if m.boss or m.mid then T.still.boss else T.still.hold))
				if not m.boss and not m.mid then
					local hl = Instance.new("Highlight")
					hl.Name = "Still"
					hl.FillColor, hl.FillTransparency = turn.own.a, 0.65
					hl.DepthMode = Enum.HighlightDepthMode.Occluded
					hl.OutlineColor = turn.own.a
					hl.Parent = m.model
				end
			end
		end,
	}
	for how, g in More(K, T) do
		G[how] = g
	end
	return G
end

return Own
