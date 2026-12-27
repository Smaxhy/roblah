--[[
	THE SCENES of tests/magic_play_check (and of its pictures, tools/vfx/play_sheet): one move each, as a
	person would play it. You stand at 0,0 and look along -Z; numbers are studs from there, x then z.

		play, form, slot = "Q", tier = 1, el (its element), class (whose hand draws it), touch
		foes = { { x, z, hp?, big? } }      friend = { x, z }: an NPC Hunter with 300 of 1,000 Health
		aim = { x, z } | (t) -> { x, z } | false (a phone that says nothing)
		press = { t... }   up = t (lets go)   hit = s (a plain blow of yours lands on the first foe so often)
		walk = (t) -> { x, z }   foeAt = (i, t) -> { x, z }   struck = t (a blow lands on you)   seconds
		after = { t, play, form, slot, tier }: another skill of theirs, used at t       high = (t) -> how far up they are
		what: the way it was played         want = (r) -> { { ok, says } }
		shots = { t... }, words = { one line under each }      the picture: three moments
]]
local Scenes = {}
local S: { any } = {}
Scenes.all = S
local function add(s: any)
	table.insert(S, s)
end
local function between(a: { number }, b: { number }, k: number): { number }
	k = math.clamp(k, 0, 1)
	return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k }
end

-- ══ guided ══
add({
	play = "guided", form = "comet", name = "Mana Bolt", class = "mage", el = "mana", foes = { { 0, -22 }, { 5, -25 }, { -5, -24 } }, aim = { 0, -22 },
	what = "straight at them",
	want = function(r)
		return { { r.share[1] > 0.55 and r.share[1] < 0.9, "thrown straight at them it is small" } }
	end,
})
add({
	play = "guided", form = "comet", name = "Mana Bolt", class = "mage", el = "mana", foes = { { 0, -22 }, { 5, -25 }, { -5, -24 } }, seconds = 5,
	aim = function(t)
		-- (out to the side, round behind them, and in)
		return if t < 0.7 then { 24, -10 } elseif t < 1.3 then { 22, -42 } elseif t < 1.7 then { -4, -44 } else { 0, -22 }
	end,
	what = "round them, then in",
	want = function(r)
		return { { r.share[1] > 1 and r.share[1] < 1.35, "flown round first it is worth far more" }, { r.share[2] > 0.9 and r.share[3] > 0.9, "and takes all three" } }
	end,
	shots = { 0.45, 1.5, 2.25 }, words = { "You throw it and steer it with your aim.", "It grows as long as it flies.", "Bring it in: it bursts on what it touches." },
	eye = { 17, 15, 17 }, look = { 3, 2, -17 },
})
add({
	play = "guided", form = "bird", name = "Fire Arrow", class = "ranger", el = "fire", tier = 3, foes = { { 0, -14 }, { 3, -20 }, { -2, -27 } }, seconds = 4,
	aim = function(t)
		return if t < 0.7 then { 1, -34 } elseif t < 1.3 then { 14, -16 } elseif t < 2 then { -10, -14 } else { 6, -30 }
	end,
	what = "through, and round again",
	want = function(r)
		return { { r.share[1] > 0.55 and r.share[2] > 0.55 and r.share[3] > 0.55, "it goes through all three" }, { r.share[1] + r.share[2] + r.share[3] > 2.3, "and again on the way back" } }
	end,
	shots = { 0.35, 1.15, 1.75 }, words = { "It flies through everything in its way.", "Turn your aim and it turns with you.", "Round it comes, through them again." },
	eye = { 17, 14, 13 }, look = { 1, 2, -17 },
})
add({
	play = "guided", form = "swarm", name = "Swarm", class = "ranger", el = "venom", tier = 4, slot = "R", foes = { { 0, -16 }, { 3, -18, hp = 40 }, { -8, -26 } }, seconds = 6,
	aim = function(t)
		return if t < 1.8 then { 1, -17 } else { -8, -26 }
	end,
	what = "over two, then a third",
	want = function(r)
		return { { r.share[1] > 0.2, "it eats what is under your aim" }, { r.share[3] > 0.2, "and follows it to the next" } }
	end,
	shots = { 0.6, 1.4, 3.3 }, words = { "It goes where you aim.", "It eats whoever is there, and grows on the dead.", "Move your aim: it moves on." },
})
add({
	play = "guided", form = "pillar", name = "Pillar of Light", class = "healer", el = "holy", tier = 2, slot = "R", foes = { { 0, -18 }, { 4, -16 } }, friend = { -9, -8 }, seconds = 6,
	aim = function(t)
		return if t < 1.7 then { 1, -17 } elseif t < 3 then { -9, -8 } else { -1, 0 }
	end,
	what = "over foes, a friend, yourself",
	want = function(r)
		return { { r.share[1] > 0.3, "it burns them" }, { r.friend > 6, "it mends a friend it stands on" }, { r.me > 6, "and you" } }
	end,
	shots = { 0.75, 1.5, 2.8 }, words = { "A pillar of light goes where you aim.", "Foes in it burn.", "Take it to a friend: whoever stands in it mends." },
	eye = { 19, 14, 17 }, look = { -2, 4, -10 },
})

-- ══ locks ══
local function over(list: { { number } }, each: number): (number) -> { number }
	return function(t)
		return list[math.min(#list, math.floor(t / each) + 1)]
	end
end
add({
	play = "locks", form = "darts", name = "Multishot", class = "ranger", el = "physical", tier = 2, foes = { { -9, -16 }, { -3, -21 }, { 4, -19 }, { 10, -15 } }, seconds = 3,
	aim = over({ { -9, -16 }, { -3, -21 }, { 4, -19 }, { 10, -15 } }, 0.22), up = 1,
	what = "over all four, let go",
	want = function(r)
		local least = math.min(r.share[1], r.share[2], r.share[3], r.share[4])
		return { { least > 0.5, "each one marked is hit" } }
	end,
	shots = { 0.3, 0.95, 1.2 }, words = { "Hold: six darts hang over your head.", "Pass your aim over them: one goes to each.", "Let go: they all come down." },
	eye = { 15, 13, 14 }, look = { 0, 3, -13 },
})
add({
	play = "locks", form = "darts", name = "Multishot", class = "ranger", el = "physical", tier = 2, foes = { { 0, -20, big = true } }, seconds = 3, aim = { 0, -20 },
	what = "all six on one, held to the end",
	want = function(r)
		return { { r.share[1] > 0.9 and r.share[1] < 1.35, "all of them on one big one is worth it too" } }
	end,
})
add({
	play = "locks", form = "darts", name = "Multishot", class = "ranger", el = "physical", tier = 2, foes = { { 3, -14 }, { -4, -18 } }, seconds = 3, aim = false,
	what = "a phone that sends no aim",
	want = function(r)
		return { { r.share[1] > 0.5 and r.share[2] > 0.5, "with no aim it takes those ahead, one after another" } }
	end,
})
add({
	play = "locks", form = "stars", name = "Falling Stars", class = "mage", el = "holy", tier = 4, slot = "R", foes = { { -8, -18 }, { 0, -22 }, { 2, -24 }, { 8, -16 } }, seconds = 3,
	aim = over({ { -8, -18 }, { 1, -23 }, { 2, -24 }, { 8, -16 } }, 0.22), up = 1,
	what = "over all four, let go",
	want = function(r)
		return { { r.share[2] > 0.7 and r.share[3] > 0.7, "those who stand together feel each other's star" } }
	end,
	shots = { 0.5, 0.95, 1.22 }, words = { "Hold: stars hang over whoever you aim at.", "Up to six of them.", "Let go: they fall." },
})
add({
	play = "locks", form = "hands", name = "Grave Hands", class = "mage", el = "void", tier = 4, slot = "R", foes = { { -11, -17 }, { 0, -26 }, { 12, -18 } }, seconds = 3,
	aim = function(t)
		return if t < 0.24 then { -11, -17 } elseif t < 0.48 then { 0, -26 } elseif t < 0.8 then { 12, -18 } else { 0, -14 }
	end, up = 1.1,
	what = "three, dragged to one place",
	want = function(r)
		local d = math.max(math.abs(r.at[1].X - 3000), math.abs(r.at[3].X - 3000))
		return { { d < 6, "they are dragged to where you aim as you let go", d } }
	end,
	shots = { 0.7, 1.12, 1.35 }, words = { "Hold: a claw waits over each you aim at.", "Aim at one place and let go.", "All of them are dragged there." },
	eye = { 15, 13, 14 }, look = { 0, 3, -13 },
})
add({
	play = "locks", form = "stitch", name = "Mend", class = "healer", el = "life", foes = { { 5, -17 }, { -4, -22 } }, friend = { -8, -9 }, seconds = 3,
	aim = function(t)
		return if t < 0.55 then { -8, -9 } elseif t < 0.8 then { -4, -22 } elseif t < 1 then { 5, -17 } else { 0.5, 0.5 }
	end,
	what = "a friend, two foes, yourself",
	want = function(r)
		return { { r.friend > 5, "the friend you chose is mended" }, { r.share[1] > 0.5 and r.share[2] > 0.5, "the foes you chose are hit" }, { r.me > 5, "and you, if you chose yourself" } }
	end,
	shots = { 0.35, 1.15, 1.52 }, words = { "Hold and aim at a friend: a needle goes to them.", "Then at foes. One thread runs through all of you.", "Let go: friends mend, foes are hit." },
	eye = { 15, 12, 13 }, look = { -1, 3, -11 },
})
add({
	play = "locks", form = "stitch", name = "Mend", class = "healer", el = "life", foes = { { 1, -12 } }, friend = { 4, 0 }, seconds = 4, aim = false,
	what = "a phone that sends no aim",
	want = function(r)
		return { { r.friend > 5, "with no aim it finds whoever is hurt" }, { r.share[1] > 0.5, "and hits a foe" }, { r.me > 5, "and mends you" } }
	end,
})

-- ══ longshot ══
add({
	play = "longshot", form = "lane", name = "Piercing Arrow", class = "ranger", el = "physical", foes = { { 0, -9 }, { 0, -26 }, { 0.6, -46 } }, aim = { 0, -40 }, seconds = 3,
	what = "three in one line",
	want = function(r)
		return { { r.share[1] < 0.75 and r.share[3] > 1.05 and r.share[3] < 1.35, "the farthest is hit hardest" }, { r.share[2] > r.share[1] + 0.1, "the middle one between" } }
	end,
	shots = { 0.1, 0.18, 0.32 }, words = { "One arrow, through everything in line.", "It grows as it goes.", "The farthest is hit the hardest." },
	eye = { 24, 12, 6 }, look = { 0, 2, -24 },
})
add({
	play = "longshot", form = "far", name = "Long Shot", class = "ranger", el = "wind", tier = 4, slot = "R", foes = { { 0, -58 } }, aim = { 0, -58 }, seconds = 3,
	what = "from sixty studs",
	want = function(r)
		return { { r.share[1] > 1.1 and r.share[1] < 1.35, "from far off nothing hits harder" } }
	end,
	shots = { 0.3, 0.6, 0.8 }, words = { "The bow comes back.", "One arrow, one foe.", "The farther off it stands, the harder it is hit." },
	eye = { 24, 12, 8 }, look = { 0, 2, -28 },
})
add({
	play = "longshot", form = "still", name = "Still Shot", class = "ranger", el = "physical", tier = 3, foes = { { 0, -34 } }, aim = { 0, -34 }, seconds = 4, press = { 1.5 },
	what = "standing still",
	want = function(r)
		return { { r.share[1] > 1.1 and r.share[1] < 1.35, "stand still and it is worth all of it" } }
	end,
	shots = { 0.3, 1.35, 1.7 }, words = { "Two lines show where it might go.", "Stand still: they close.", "Press: the steadier, the harder." },
	eye = { 15, 10, 14 }, look = { 0, 2, -12 },
})
add({
	play = "longshot", form = "still", name = "Still Shot", class = "ranger", el = "physical", tier = 3, foes = { { 0, -34 } }, aim = { 0, -34 }, seconds = 4, press = { 1.5 },
	walk = function(t)
		return { math.sin(t * 3) * 6, 0 }
	end,
	what = "running about",
	want = function(r)
		return { { r.share[1] < 0.75, "on the run it is worth half" } }
	end,
})

-- ══ paint ══
add({
	play = "paint", form = "rain", name = "Arrow Rain", class = "ranger", el = "physical", slot = "R", foes = { { -12, -20 }, { -2, -17 }, { 9, -22 } }, seconds = 4,
	aim = function(t)
		return between({ -15, -21 }, { 13, -20 }, t)
	end,
	what = "a line through all three",
	want = function(r)
		return { { math.min(r.share[1], r.share[2], r.share[3]) > 0.7, "everyone along the line is hit" } }
	end,
	shots = { 0.75, 1.32, 1.75 }, words = { "Draw a line on the floor with your aim.", "Arrows come down all along it.", "Everyone on it is hit." },
	eye = { 11, 15, 11 }, look = { -1, 2, -17 },
})
add({
	play = "paint", form = "rain", name = "Arrow Rain", class = "ranger", el = "physical", slot = "R", foes = { { 0, -20 } }, seconds = 4,
	aim = function(t)
		return { math.sin(t * 13) * 3.6, -20 + math.cos(t * 9) * 3 }
	end,
	what = "scribbled over one",
	want = function(r)
		return { { r.share[1] > 1.05 and r.share[1] < 1.35, "all of the line on one foe is worth the most" } }
	end,
})
add({
	play = "paint", form = "burst", name = "Drawn Fire", class = "mage", el = "frost", tier = 3, slot = "R", foes = { { -8, -16 }, { 0, -22 }, { 8, -16 } }, seconds = 4,
	aim = function(t)
		return if t < 0.5 then between({ -10, -14 }, { 0, -24 }, t * 2) else between({ 0, -24 }, { 10, -14 }, t * 2 - 1)
	end,
	what = "a bend through all three",
	want = function(r)
		return { { math.min(r.share[1], r.share[2], r.share[3]) > 0.7, "everyone along the line is hit" } }
	end,
	shots = { 0.9, 1.25, 1.6 }, words = { "Draw a line with your aim.", "It goes off, end to end.", "Hardest where you drew the most." },
	eye = { 11, 15, 11 }, look = { 0, 2, -15 },
})
add({
	play = "paint", form = "river", name = "Venom Spray", class = "assassin", el = "venom", slot = "R", foes = { { -5, -14 }, { 4, -15 } }, seconds = 7,
	aim = function(t)
		return between({ -11, -13 }, { 11, -16 }, t)
	end,
	what = "a line under both",
	want = function(r)
		return { { math.min(r.share[1], r.share[2]) > 0.6, "it goes on hurting whoever stands in it" } }
	end,
	shots = { 0.8, 1.6, 4 }, words = { "Draw a line on the floor with your aim.", "It stays there, and it bites.", "Four seconds: draw it where they will stand." },
	eye = { 11, 14, 10 }, look = { 0, 1, -13 },
})
add({
	play = "paint", form = "wall", name = "Drawn Wall", class = "tanker", el = "earth", tier = 3, slot = "R", foes = { { 0, -11 } }, seconds = 7,
	aim = function(t)
		return between({ -12, -10 }, { 12, -10 }, t)
	end,
	what = "a wall across",
	want = function(r)
		return { { r.share[1] > 0.4, "whoever comes to it is hit" } }
	end,
	shots = { 0.8, 1.35, 5.2 }, words = { "Draw a line on the floor with your aim.", "A wall stands up all along it.", "It throws them back, then falls on them." },
	eye = { 13, 13, 11 }, look = { 0, 2, -9 },
})

-- ══ bond ══
add({
	play = "bond", form = "give", name = "Soothing Light", class = "healer", el = "holy", foes = { { 2, -8 } }, friend = { -9, -4 }, aim = { -9, -4 }, hit = 0.5, seconds = 7,
	what = "to a friend, striking",
	want = function(r)
		return { { r.friend > 14 and r.friend < 26, "your blows mend the friend you are tied to" }, { r.me > 14, "and you as much" }, { r.share[1] > 0.7, "and the light strikes too" } }
	end,
	shots = { 0.35, 1.1, 2.1 }, words = { "A cord of light ties you to a friend.", "Strike: from every blow light runs to both of you.", "Six seconds. Keep striking." },
	eye = { 12, 10, 13 }, look = { -3, 3, -4 },
})
add({
	play = "bond", form = "give", name = "Soothing Light", class = "healer", el = "holy", foes = { { 2, -9 } }, aim = { 2, -9 }, seconds = 7,
	what = "alone, doing nothing",
	want = function(r)
		return { { r.share[1] > 0.4 and r.share[1] < 0.8, "alone, the small light strikes for you" }, { r.me > 2 and r.me < 8, "and mends you a little" } }
	end,
})
add({
	play = "bond", form = "step", name = "Light Step", class = "healer", el = "holy", slot = "E", foes = { { -12, -18 } }, friend = { -9, -16 }, aim = { -9, -16 }, seconds = 3,
	what = "to a friend",
	want = function(r)
		local d = math.abs(r.here[1] - r.friendAt[1]) + math.abs(r.here[2] - r.friendAt[2])
		return { { d < 6, "you are at their side", d }, { r.friend > 5 and r.me > 5, "and both of you mend" } }
	end,
	shots = { 0.12, 0.3, 0.55 }, words = { "Aim at a friend.", "You are at their side at once.", "Both of you mend, and light bursts round you." },
	eye = { 12, 10, 8 }, look = { -5, 3, -9 },
})
add({
	play = "bond", form = "step", name = "Light Step", class = "healer", el = "holy", slot = "E", foes = { { 2, -19 } }, aim = { 2, -19 }, press = { 1.2 }, seconds = 4,
	what = "alone: in, and back",
	want = function(r)
		local d = math.abs(r.here[1]) + math.abs(r.here[2])
		return { { d < 2, "pressed again you are back at the light you left", d }, { r.share[1] > 0.5, "it burst where you went" }, { r.me > 5, "and it mended you" } }
	end,
	shots = { 0.2, 0.9, 1.4 }, words = { "Alone: step in, and light bursts there.", "The light you left waits, tied to you.", "Press: back to it, and mended." },
	eye = { 14, 10, 11 }, look = { 0, 3, -8 },
})
add({
	play = "bond", form = "share", name = "Shared Oath", class = "tanker", el = "earth", tier = 3, slot = "T", foes = { { 2, -7 } }, friend = { -9, -5 }, aim = { -9, -5 }, struck = 1, seconds = 8,
	what = "to a friend, then struck",
	want = function(r)
		return { { r.lost and r.lost < 0.5, "a blow on you is split", r.lost } }
	end,
	shots = { 0.5, 1.12, 3 }, words = { "You and a friend are tied together.", "A blow on one is split between you.", "Half of it is lost on the way." },
	eye = { 12, 10, 13 }, look = { -3, 3, -4 },
})
add({
	play = "bond", form = "fetch", name = "Fetch", class = "healer", el = "holy", tier = 4, slot = "E", foes = { { -14, -26 }, { -10, -28 } }, friend = { -12, -25 }, aim = { -12, -25 }, seconds = 3,
	what = "a friend out of a fight",
	want = function(r)
		local d = math.abs(r.friendAt[1]) + math.abs(r.friendAt[2])
		return { { d < 8, "they are at your side", d }, { (r.friendGuard or 1) < 0.8, "and guarded", r.friendGuard } }
	end,
	shots = { 0.08, 0.2, 0.45 }, words = { "Aim at a friend in trouble.", "They are pulled out of it, to your side.", "And a guard is up round them." },
	eye = { 13, 11, 12 }, look = { -5, 3, -9 },
})

-- ══ garden ══
add({
	play = "garden", form = "light", name = "Sanctuary", class = "healer", el = "holy", slot = "R", foes = { { 1, -7 } }, friend = { -5, -3 }, aim = { 0, -8 }, hit = 0.3, seconds = 9,
	what = "struck beside it",
	want = function(r)
		return { { r.share[1] > 0.9 and r.share[1] < 1.4, "it burns them, more as it grows" }, { r.friend > 20 and r.friend < 45, "it mends whoever is in it", r.friend } }
	end,
	shots = { 0.6, 1.9, 4 }, words = { "A flower of light opens round you and mends.", "Strike them by it: it opens wider.", "And once more. It mends twice as much now." },
	eye = { 16, 15, 17 }, look = { 0, 2, -2 },
})
add({
	play = "garden", form = "vines", name = "Garden of Thorns", class = "healer", el = "life", tier = 4, slot = "R", foes = { { 0, -16 }, { 4, -19 } }, aim = { 1, -17 }, hit = 0.3, seconds = 9,
	what = "fed",
	want = function(r)
		return { { r.share[1] > 0.95 and r.share[1] < 1.4, "it grows as you strike" } }
	end,
	shots = { 0.6, 1.9, 4 }, words = { "Thorns come up where you aim.", "Strike what is in them: they grow and hold.", "Twice. Then nothing gets out." },
	eye = { 15, 14, 8 }, look = { 1, 2, -16 },
})
add({
	play = "garden", form = "frost", name = "Field of Frost", class = "mage", el = "frost", tier = 3, slot = "R", foes = { { 0, -16 }, { 4, -19 } }, aim = { 1, -17 }, hit = 0.3, seconds = 9,
	what = "fed",
	want = function(r)
		return { { r.share[1] > 0.95 and r.share[1] < 1.4, "it grows as you strike" } }
	end,
	shots = { 0.6, 1.9, 4 }, words = { "Frost spreads where you aim.", "Strike what is in it: it spreads wider.", "At its full size everything freezes." },
	eye = { 15, 14, 8 }, look = { 1, 2, -16 },
})
add({
	play = "garden", form = "coals", name = "Bed of Coals", class = "mage", el = "fire", tier = 3, slot = "R", foes = { { 0, -16 }, { 4, -19 } }, aim = { 1, -17 }, seconds = 9,
	what = "left alone",
	want = function(r)
		return { { r.share[1] > 0.5 and r.share[1] < 0.85, "left alone it stays small" } }
	end,
})
add({
	play = "garden", form = "coals", name = "Bed of Coals", class = "mage", el = "fire", tier = 3, slot = "R", foes = { { 0, -16 }, { 4, -19 } }, aim = { 1, -17 }, hit = 0.3, seconds = 9,
	what = "fed",
	want = function(r)
		return { { r.share[1] > 1.1 and r.share[1] < 1.5, "it grows as you strike, then bursts" } }
	end,
	shots = { 0.6, 1.9, 3.1 }, words = { "Coals lie where you aim.", "Strike what stands on them: they flare up.", "Once more: they burst." },
	eye = { 15, 14, 8 }, look = { 1, 2, -16 },
})

-- ══ prelude ══
add({
	play = "prelude", form = "free", name = "Spell Skip", class = "mage", el = "mana", tier = 2, slot = "E", foes = { { 0, -5 }, { 3, -4 }, { 1, -24 } }, aim = { 1, -24 }, seconds = 5,
	after = { 1.2, "guided", "comet", "R", 3 },
	what = "back out of it, then a skill",
	want = function(r)
		return { { r.here[2] > 9, "you are out of their reach", r.here[2] }, { r.share[1] > 0.8 and r.share[2] > 0.8, "it bursts where you stood" }, { (r.paid or 9) <= 0, "the next skill costs nothing", r.paid } }
	end,
	shots = { 0.35, 1, 1.35 }, words = { "Skip back: light bursts where you stood.", "Three stars wait at your shoulder.", "Your next skill takes them. It costs no MP." },
	eye = { 19, 14, 29 }, look = { 1, 2, 4 },
})
add({
	play = "prelude", form = "wide", name = "Evasive Roll", class = "ranger", el = "physical", tier = 1, slot = "E", foes = { { 0, -6 }, { 12, -18 }, { -4, -22 } }, aim = { 4, -18 }, seconds = 5,
	after = { 1.2, "garden", "frost", "R", 1 },
	what = "aside, then a wide one",
	want = function(r)
		local n = r.casts[2]
		return { { n and n.ab.radius > 14, "the next skill is half as wide again", n and n.ab.radius }, { math.abs(r.here[1]) > 8, "you are out of the way", r.here[1] } }
	end,
	shots = { 0.3, 1, 1.75 }, words = { "Roll aside.", "A ring stays about you: something wide is ready.", "Your next skill reaches half as far again." },
	eye = { 18, 15, 20 }, look = { 3, 2, -6 },
})
add({
	play = "prelude", form = "twice", name = "Battle Focus", class = "ranger", el = "mana", tier = 1, slot = "T", foes = { { 0, -16 }, { 3, -18 } }, aim = { 0, -16 }, seconds = 6,
	after = { 1.2, "longshot", "lane", "Q", 1 },
	what = "then a skill, twice",
	want = function(r)
		return { { #r.casts == 3 and r.casts[3].encore == true, "the next skill goes off a second time", #r.casts }, { r.casts[3] and r.casts[3].dmg < r.casts[2].dmg * 0.5, "at less than half" } }
	end,
	shots = { 0.6, 1.3, 1.9 }, words = { "An echo of you wakes.", "Use a skill.", "The echo does it again." },
	eye = { 14, 11, 12 }, look = { 0, 3, -6 },
})

-- ══ poles ══
add({
	play = "poles", form = "fold", name = "Arcane Step", class = "mage", el = "mana", tier = 2, slot = "E", foes = { { -3, -7 }, { 3, -12 }, { -2, -18 } }, aim = { 0, -17 }, seconds = 3,
	what = "through three of them",
	want = function(r)
		local together = math.abs(r.at[1].Z - r.at[3].Z)
		return { { r.here[2] < -18, "you are past them", r.here[2] }, { together < 7, "and they stand together", together }, { r.share[1] > 1 and r.share[1] < 1.3, "three of them: hit harder" } }
	end,
	shots = { 0.14, 0.32, 0.6 }, words = { "Step through them.", "What you passed is pulled together.", "The more of them, the harder." },
	eye = { 20, 14, 8 }, look = { 0, 2, -12 },
})
add({
	play = "poles", form = "fold", name = "Arcane Step", class = "mage", el = "mana", tier = 2, slot = "E", foes = { { 0, -10, big = true } }, aim = { 0, -10 }, seconds = 3,
	what = "through a boss",
	want = function(r)
		return { { r.share[1] > 0.95, "one that can't be moved is torn at instead" } }
	end,
})
add({
	play = "poles", form = "iron", name = "Two Magnets", class = "mage", el = "earth", tier = 3, slot = "R", foes = { { -9, -16 }, { 0, -18 }, { 8, -21 } }, press = { 1 }, seconds = 5,
	aim = function(t)
		return if t < 0.6 then { -13, -15 } else { 12, -22 }
	end,
	what = "one each side of them",
	want = function(r)
		return { { r.share[1] > 1.1 and r.share[1] < 1.3, "all between them slams together" }, { math.abs(r.at[1].X - r.at[3].X) < 7, "in the middle" } }
	end,
	shots = { 0.5, 1.12, 1.5 }, words = { "Set a pole.", "Press: the other pole.", "Everything between them slams together." },
	eye = { 16, 15, 12 }, look = { 0, 2, -16 },
})
add({
	play = "poles", form = "storm", name = "Storm Poles", class = "mage", el = "lightning", tier = 4, slot = "R", foes = { { -6, -16 }, { 6, -18 } }, press = { 0.8 }, seconds = 8,
	aim = function(t)
		return if t < 0.6 then { -13, -15 } else { 13, -19 }
	end,
	foeAt = function(i) -- (they stay where they are: left to themselves one now and then walks out of it)
		return ({ { -6, -16 }, { 6, -18 } })[i]
	end,
	what = "a line they stand in",
	want = function(r)
		return { { r.share[1] > 1 and r.share[1] < 1.35, "whoever stays in the line burns" } }
	end,
	shots = { 0.5, 1.3, 3 }, words = { "Set a pole.", "Press: lightning runs to the second.", "It burns there for four seconds." },
	eye = { 16, 14, 12 }, look = { 0, 3, -16 },
})
add({
	play = "poles", form = "silk", name = "Silk Lines", class = "ranger", el = "venom", tier = 4, slot = "R", foes = { { -6, -16 }, { 6, -18 } }, friend = { 0, -15 }, press = { 0.8 }, seconds = 8,
	aim = function(t)
		return if t < 0.6 then { -13, -15 } else { 13, -19 }
	end,
	foeAt = function(i) -- (they stay where they are: left to themselves one now and then walks out of it)
		return ({ { -6, -16 }, { 6, -18 } })[i]
	end,
	what = "a web across their way",
	want = function(r)
		return { { r.share[1] > 1 and r.share[1] < 1.35, "whoever stays in the web is worn down" } }
	end,
	shots = { 0.5, 1.3, 3 }, words = { "Set a pole.", "Press: a web hangs between the two.", "Foes crawl in it, friends run." },
	eye = { 16, 14, 12 }, look = { 0, 3, -16 },
})

-- ══ figure ══
local CORNERS = { { -9, -12 }, { 9, -13 }, { 10, -28 }, { -9, -27 } }
local function corner(t: number): { number }
	return CORNERS[math.clamp(math.floor(t / 0.5 + 0.5) + 1, 1, 4)]
end
add({
	play = "figure", form = "lines", name = "Star Lines", class = "mage", el = "holy", tier = 2, slot = "R", foes = { { 0, -19 }, { 4, -23 }, { -11, -20 } }, aim = corner, press = { 0.5, 1, 1.5 }, seconds = 5,
	foeAt = function(i)
		return ({ { 0, -19 }, { 4, -23 }, { -11, -20 } })[i]
	end,
	what = "four corners round them",
	want = function(r)
		return { { r.share[1] > 1.15 and r.share[1] < 1.3 and r.share[2] > 1.15, "what is inside burns twice" }, { r.share[3] > 0.7 and r.share[3] < 1.1, "what is on a line burns once" } }
	end,
	shots = { 1.2, 1.7, 2.12 }, words = { "Set four stars, a press each.", "The lines between them burn.", "Then everything inside." },
	eye = { 16, 20, 10 }, look = { 0, 1, -17 },
})
add({
	play = "figure", form = "lines", name = "Star Lines", class = "mage", el = "holy", tier = 2, slot = "R", foes = { { 0, -19 }, { 4, -23 } }, aim = { 0, -19 }, seconds = 6,
	what = "one star, and nothing more",
	want = function(r)
		return { { r.share[1] > 0.5 and r.share[1] < 0.8, "one star alone still bursts" } }
	end,
})
add({
	play = "figure", form = "fall", name = "Arrow Shower", class = "ranger", el = "physical", tier = 1, slot = "G", foes = { { 0, -19 }, { 4, -23 }, { -4, -17 } }, aim = corner, press = { 0.5, 1, 1.5 }, seconds = 6,
	what = "four corners round them",
	want = function(r)
		return { { r.share[1] > 1.15 and r.share[1] < 1.35 and r.share[3] > 1.15, "arrows fall on all inside" } }
	end,
	shots = { 1.2, 2.1, 3 }, words = { "Mark four corners, a press each.", "Arrows fall on everything inside.", "Wave after wave." },
	eye = { 16, 20, 10 }, look = { 0, 2, -17 },
})

-- ══ halves ══
add({
	play = "halves", form = "sunmoon", name = "Smite", class = "healer", el = "holy", tier = 1, foes = { { 0, -15 }, { 3, -17 } }, aim = { 0, -15 }, press = { 1.4 }, seconds = 4,
	what = "the sun, then the moon",
	want = function(r)
		return { { r.share[1] > 1.7 and r.share[1] < 2.1, "both halves on one foe burst (two casts)" } }
	end,
	shots = { 0.4, 1.52, 1.8 }, words = { "This time the sun falls where you aim.", "Next time a moon flies from you.", "Whoever has both: a burst." },
	eye = { 14, 11, 10 }, look = { 0, 3, -10 },
})
add({
	play = "halves", form = "tide", name = "Purifying Wave", class = "healer", el = "holy", tier = 2, slot = "E", foes = { { 0, -7 }, { 6, -6 } }, friend = { -6, -3 }, aim = { 0, -7 }, press = { 1.4 }, seconds = 4,
	what = "out, then in",
	want = function(r)
		return { { r.share[1] > 1.7 and r.share[1] < 2.1, "both waves burst (two casts)" }, { r.friend > 2 and r.me > 2, "the second one mends" } }
	end,
	shots = { 0.3, 1.5, 1.85 }, words = { "This time a wave throws them back.", "Next time it comes in with them, and mends you.", "Whoever has both: a burst." },
	eye = { 15, 14, 14 }, look = { 0, 2, -3 },
})
add({
	play = "halves", form = "seed", name = "Seed and Bloom", class = "healer", el = "life", tier = 3, foes = { { 0, -15 }, { 5, -17 }, { -5, -13 } }, aim = { 0, -15 }, press = { 1.4 }, seconds = 4,
	what = "planted, then in bloom",
	want = function(r)
		return { { r.share[1] > 1.7 and r.share[1] < 2.2 and r.share[3] > 1.7, "every seed blooms (two casts)" }, { r.me > 3, "and mends you" } }
	end,
	shots = { 0.6, 1.5, 1.8 }, words = { "This time you plant seeds in them.", "Next time every seed blooms, wherever they are.", "And you mend with every flower." },
	eye = { 14, 12, 8 }, look = { 0, 3, -11 },
})

-- ══ glide ══
local function up(t: number): number
	return if t < 0.4 then t / 0.4 * 11 elseif t < 3 then 11 - (t - 0.4) * 2.2 else math.max(0, 5.3 - (t - 3) * 30)
end
add({
	play = "glide", form = "kite", name = "Gale Step", class = "ranger", el = "wind", tier = 1, slot = "E", foes = { { 0, -14 }, { 3, -22 }, { -6, -18 } }, aim = { 0, -14 }, press = { 0.8, 1.4, 2 }, seconds = 5, high = up,
	what = "three blades from the air",
	want = function(r)
		return { { r.share[1] > 0.7 and r.share[1] < 1.2, "each press sends one down" } }
	end,
	shots = { 0.45, 0.92, 1.5 }, words = { "The wind lifts you.", "Press: a blade of wind down where you aim.", "Three of them before you land." },
	eye = { 24, 13, 17 }, look = { 0, 9, -5 },
})
add({
	play = "glide", form = "wings", name = "Wings of Light", class = "healer", el = "holy", tier = 3, slot = "E", foes = { { 0, -14 }, { 3, -20 } }, friend = { -3, -9 }, aim = { 0, -30 }, press = { 2.6 }, seconds = 5, high = up,
	walk = function(t)
		return { 0, -math.min(16, t * 7) }
	end,
	what = "over a friend, then over them",
	want = function(r)
		return { { r.share[1] > 0.6 and r.share[1] < 1.35, "they burn as you pass over" }, { r.friend > 3, "your friend mends" } }
	end,
	shots = { 0.45, 1.6, 2.95 }, words = { "Wings of light carry you.", "Friends under you mend, foes burn.", "Press: dive on them." },
	eye = { 22, 12, 6 }, look = { 0, 6, -11 },
})

-- ══ triad ══
add({
	play = "triad", form = "songs", name = "Soft Light", class = "healer", el = "life", tier = 1, slot = "T", foes = { { 0, -7 }, { 5, -5 } }, friend = { -6, -3 }, aim = { 0, -7 }, press = { 0.8, 1.7, 2.6 }, seconds = 5,
	what = "mend, guard, strike",
	want = function(r)
		return { { r.friend > 2 and r.me > 2, "the first mends all of you" }, { (r.friendGuard or 1) < 0.8, "the second guards" }, { r.share[1] > 1, "the third strikes" } }
	end,
	shots = { 0.5, 1.85, 2.72 }, words = { "Three notes over your head, a press each.", "The first mends you all, the second guards you.", "The third strikes." },
	eye = { 13, 12, 14 }, look = { 0, 4, -2 },
})
add({
	play = "triad", form = "elements", name = "Three Elements", class = "mage", el = "mana", tier = 3, slot = "Q", foes = { { 0, -15 }, { 4, -18 }, { -4, -19 } }, aim = { 0, -15 }, press = { 0.6, 1.3, 2 }, seconds = 5,
	what = "all three on one",
	want = function(r)
		return { { r.share[1] > 1.2 and r.share[1] < 1.4, "all three on one foe burst" } }
	end,
	shots = { 0.45, 1.5, 2.3 }, words = { "Fire, frost and lightning over your head.", "Each press throws the next.", "All three on one foe: a burst." },
	eye = { 14, 11, 10 }, look = { 0, 3, -9 },
})

-- (Hunter/PlaysMagic3's are in a file of their own)
require("./magic_scenes3")(add, between)

function Scenes.list(_MovePlay: any): { any }
	return S
end
return Scenes
