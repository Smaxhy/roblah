--[[
	THE SCENES of Hunter/PlaysMagic7 and 8, the great spells of the schools and the subclasses, joined by tests/magic_scenes (its head
	says what a scene is).
]]
return function(add: (any) -> (), _between: ({ number }, { number }, number) -> { number })
	-- ══ flood ══
	add({
		play = "flood", form = "drain", name = "Deluge", class = "mage", el = "water", tier = 6, slot = "G", foes = { { 0, -22 }, { 10, -30 }, { -12, -26 }, { 4, -38 } }, press = { 3.6 }, seconds = 8, still = 9,
		aim = function(t)
			return if t < 3 then { 0, -26 } else { 6, -20 }
		end,
		what = "let it rise, then the plug",
		want = function(r)
			return { { r.top[1] > 1.5, "they float", r.top[1] }, { r.share[1] > 0.95 and r.share[1] < 1.35, "risen it is worth all of it" }, { r.share[4] > 0.9, "for all of them" }, { math.abs(r.up[1]) < 1, "and they are down again", r.up[1] } }
		end,
		shots = { 1.2, 4.05, 4.5 }, words = { "The water rises. They float and can't walk.", "Press: it runs down one hole where you aim.", "And what went down comes up again." },
		eye = { 32, 19, 10 }, look = { 0, 3, -24 },
	})
	add({
		play = "flood", form = "drain", name = "Deluge", class = "mage", el = "water", tier = 6, slot = "G", foes = { { 0, -22 } }, aim = { 0, -26 }, press = { 0.5 }, seconds = 6, still = 9,
		what = "the plug far too soon",
		want = function(r)
			return { { r.share[1] > 0.4 and r.share[1] < 0.75, "a puddle does little" } }
		end,
	})

	-- ══ whiteout ══
	add({
		play = "whiteout", form = "drift", name = "Blizzard", class = "mage", el = "frost", tier = 6, slot = "G", foes = { { 0, -22 }, { 9, -28 }, { -10, -24 }, { 3, -36 } }, press = { 3.8 }, seconds = 8, still = 9,
		aim = function(t)
			return if t < 2 then { 10, -30 } else { -16, -30 }
		end,
		what = "frozen, then the gust",
		want = function(r)
			return { { r.share[1] > 0.9 and r.share[1] < 1.35, "frozen through it is worth all of it" }, { r.share[4] > 0.9, "for all of them" }, { math.abs(r.up[1]) < 1, "and they stand again", r.up[1] } }
		end,
		shots = { 1.1, 3.4, 4.16 }, words = { "The snow blows where you look.", "Long enough in it, and they are ice.", "Press: one gust breaks all of them." },
		eye = { 27, 16, 6 }, look = { 0, 3, -25 },
	})
	add({
		play = "whiteout", form = "drift", name = "Blizzard", class = "mage", el = "frost", tier = 6, slot = "G", foes = { { 0, -22 } }, aim = { 0, -30 }, press = { 0.8 }, seconds = 6, still = 9,
		what = "the gust far too soon",
		want = function(r)
			return { { r.share[1] > 0.38 and r.share[1] < 0.7, "nobody is ice yet: half of it" } }
		end,
	})

	-- ══ icepeak ══
	add({
		play = "icepeak", form = "slides", name = "Glacial Reign", class = "mage", el = "frost", tier = 6, slot = "G", foes = { { 0, -14 }, { 3, -22 }, { 15, -4 }, { -9, 12 } }, press = { 1, 1.9, 2.8 }, seconds = 8, still = 9,
		aim = function(t)
			return if t < 1.4 then { 1, -30 } elseif t < 2.3 then { 28, -7 } else { 1, -30 }
		end,
		what = "two down one side, one down the other",
		want = function(r)
			return { { r.share[1] > 0.6 and r.share[1] < 1.35, "two avalanches are most of it" }, { r.share[3] > 0.25, "the third goes where you look" }, { math.abs(r.up[1]) < 1, "and they are down again", r.up[1] } }
		end,
		shots = { 0.6, 1.45, 4 }, words = { "A peak of ice lifts you out of reach.", "Press: an avalanche, where you look.", "After three the whole peak breaks." },
		eye = { 36, 20, 16 }, look = { 0, 8, -8 },
	})
	add({
		play = "icepeak", form = "slides", name = "Glacial Reign", class = "mage", el = "frost", tier = 6, slot = "G", foes = { { 0, -16 } }, aim = { 0, -30 }, seconds = 8, still = 9,
		what = "never pressed",
		want = function(r)
			return { { r.share[1] > 0.4 and r.share[1] < 0.85, "what you keep back comes down by itself, weaker" } }
		end,
	})

	-- ══ runes ══
	add({
		play = "runes", form = "chain", name = "Arcane Cataclysm", class = "mage", el = "mana", tier = 6, slot = "G", foes = { { 0, -20 }, { 8, -26 }, { -8, -27 }, { 1, -34 }, { 12, -36 } }, aim = { 0, -26 }, hit = 0.9, press = { 3.4 }, seconds = 8, still = 9,
		what = "one blow sets off five",
		want = function(r)
			return { { r.share[1] > 0.85 and r.share[1] < 1.35, "twice and the last" }, { r.share[4] > 0.85, "it runs on to the farthest" } }
		end,
		shots = { 0.6, 1.12, 4.14 }, words = { "A rune burns over every one of them.", "Hit one: it sets off the next, and the next.", "Press: all of them, and the sky with them." },
		eye = { 29, 19, 4 }, look = { 0, 8, -26 },
	})
	add({
		play = "runes", form = "chain", name = "Arcane Cataclysm", class = "mage", el = "mana", tier = 6, slot = "G", foes = { { 0, -20 } }, aim = { 0, -26 }, seconds = 9, still = 9,
		what = "left alone",
		want = function(r)
			return { { r.share[1] > 0.55 and r.share[1] < 0.95, "alone it goes off once" } }
		end,
	})

	-- ══ circles ══
	add({
		play = "circles", form = "behind", name = "Grand Arcanum", class = "mage", el = "mana", tier = 6, slot = "G", foes = { { 0, -24 }, { 3, -34 }, { -2, -44 } }, aim = { 0, -40 }, hit = 0.5, press = { 4.6 }, seconds = 8, still = 9,
		what = "your blows, and all three as one",
		want = function(r)
			return { { r.share[1] > 0.95 and r.share[1] < 1.35, "with your blows it is worth all of it" }, { r.share[3] > 0.6, "the last goes through all of them" } }
		end,
		shots = { 0.7, 1.62, 5.14 }, words = { "Three great circles open behind you.", "Whatever you do, they do as well.", "Press: all three fire as one." },
		eye = { 20, 13, 17 }, look = { 0, 4, -10 },
	})
	add({
		play = "circles", form = "behind", name = "Grand Arcanum", class = "mage", el = "mana", tier = 6, slot = "G", foes = { { 0, -24 } }, aim = { 0, -40 }, seconds = 9, still = 9,
		what = "left alone",
		want = function(r)
			return { { r.share[1] > 0.6 and r.share[1] < 0.95, "a beam now and then, and the last" } }
		end,
	})

	-- ══ rink ══
	add({
		play = "rink", form = "skate", name = "Frost Domain", class = "mage", el = "frost", tier = 5, slot = "G", foes = { { 0, -11 }, { -2, -21 }, { 14, 2 }, { -14, 6 } }, aim = { 0, -30 }, press = { 3.8 }, seconds = 8, still = 9,
		walk = function(t)
			return if t < 0.6 then { 0, 0 } elseif t < 1.6 then { 1.5, -(t - 0.6) * 18 } elseif t < 2.6 then { 1.5 + (t - 1.6) * 12, -18 + (t - 1.6) * 20 } else { 13.5, 2 }
		end,
		what = "skated past two of them",
		want = function(r)
			return { { r.share[1] > 0.7 and r.share[1] < 1.35, "what you skate past gets most" }, { r.share[4] > 0.4, "and the ice takes the rest", r.share[4] }, { math.abs(r.up[1]) < 1, "and they stand again", r.up[1] } }
		end,
		shots = { 0.55, 1.3, 4.2 }, words = { "The floor turns to ice. They slip, you skate.", "Skate past one: off it slides.", "Press: the ice breaks under them." },
		eye = { 27, 19, 17 }, look = { 0, 1, -4 },
	})
	add({
		play = "rink", form = "skate", name = "Frost Domain", class = "mage", el = "frost", tier = 5, slot = "G", foes = { { 0, -11 } }, aim = { 0, -30 }, seconds = 8, still = 9,
		what = "stood still on it",
		want = function(r)
			return { { r.share[1] > 0.4 and r.share[1] < 0.75, "standing still it only breaks" } }
		end,
	})

	-- ══ liverod ══
	add({
		play = "liverod", form = "storm", name = "Thunderstorm", class = "mage", el = "lightning", tier = 6, slot = "G", foes = { { 0, -14 }, { 7, -20 }, { -6, -22 }, { 0, -30 } }, aim = { 0, -30 }, press = { 4.2 }, seconds = 8, still = 9,
		walk = function(t)
			-- (in among them, and round)
			return if t < 1.2 then { 0, -t * 13 } else { math.sin((t - 1.2) * 2.4) * 5, -19.6 + math.cos((t - 1.2) * 2.4) * 4 }
		end,
		what = "run right in among them",
		want = function(r)
			return { { r.share[1] > 0.85 and r.share[1] < 1.35, "in among them it is worth all of it" }, { r.share[3] > 0.8, "for each of them" } }
		end,
		shots = { 0.6, 1.78, 4.62 }, words = { "A storm stands over you wherever you go.", "It strikes you, and leaps on to all near.", "Press: the great bolt." },
		eye = { 27, 15, 4 }, look = { 0, 8, -17 },
	})
	add({
		play = "liverod", form = "storm", name = "Thunderstorm", class = "mage", el = "lightning", tier = 6, slot = "G", foes = { { 0, -11 } }, aim = { 0, -30 }, seconds = 8, still = 9,
		what = "stood still under it",
		want = function(r)
			return { { r.share[1] > 0.6 and r.share[1] < 1, "standing still it leaps less far and less hard" } }
		end,
	})

	-- ══ pools ══
	add({
		play = "pools", form = "join", name = "Venom Rain", class = "mage", el = "venom", tier = 5, slot = "G", foes = { { 0, -22 }, { 8, -27 }, { -9, -26 }, { 2, -34 } }, aim = { 0, -26 }, press = { 4.4 }, seconds = 8, still = 9,
		what = "left to join",
		want = function(r)
			return { { r.share[1] > 0.7 and r.share[1] < 1.35, "in a big pool it is worth all of it" }, { r.share[1] + r.share[2] + r.share[3] + r.share[4] > 2.4, "and all of them stand in one", r.share[1] + r.share[2] + r.share[3] + r.share[4] } }
		end,
		shots = { 0.9, 3.9, 4.84 }, words = { "Green rain, and every drop leaves a pool.", "Pools that touch are one, and bite harder.", "Press: all of them boil over." },
		eye = { 28, 19, 4 }, look = { 0, 6, -25 },
	})
	add({
		play = "pools", form = "join", name = "Venom Rain", class = "mage", el = "venom", tier = 5, slot = "G", foes = { { 0, -22 } }, aim = { 0, -26 }, press = { 0.9 }, seconds = 6, still = 9,
		what = "far too soon",
		want = function(r)
			return { { r.share[1] > 0.3 and r.share[1] < 0.75, "a few small ones do little" } }
		end,
	})

	-- ══ Hunter/PlaysMagic8 ══
	add({
		play = "mountain", form = "falls", name = "Mountain Fall", class = "mage", el = "earth", tier = 5, slot = "G", foes = { { 0, -26 }, { 8, -30 }, { -9, -28 }, { 2, -38 } }, press = { 1.3, 3.2 }, seconds = 8, still = 9,
		aim = function(t)
			return if t < 0.3 then { -10, -20 } else { 0, -29 }
		end,
		what = "dropped, then broken",
		want = function(r)
			return { { r.share[1] > 0.95 and r.share[1] < 1.35, "both together are worth all of it" }, { r.share[4] > 0.9, "for all of them" }, { math.abs(r.up[1]) < 1, "and they are down again", r.up[1] } }
		end,
		shots = { 1.1, 2.3, 3.6 }, words = { "A mountain hangs there, over where you aim.", "Press: it falls, and stands in the street.", "Press again: it breaks apart over them." },
		eye = { 40, 21, 14 }, look = { 0, 12, -26 },
	})
	add({
		play = "mountain", form = "falls", name = "Mountain Fall", class = "mage", el = "earth", tier = 5, slot = "G", foes = { { 0, -26 } }, aim = { 0, -26 }, seconds = 10, still = 12,
		what = "left alone",
		want = function(r)
			return { { r.share[1] > 0.7 and r.share[1] < 1.1, "it falls and crumbles by itself" } }
		end,
	})
	add({
		play = "whitesky", form = "movers", name = "White Sky", class = "mage", el = "lightning", tier = 6, slot = "G", foes = { { 0, -22 }, { 9, -28 }, { -10, -25 }, { 3, -36 } }, aim = { 0, -26 }, hit = 0.6, press = { 4 }, seconds = 8,
		foeAt = function(i, t)
			-- (two of them run about, two stand)
			return if i == 2 then { 9 + math.sin(t * 2.4) * 5, -28 } elseif i == 3 then { -10, -25 - math.sin(t * 2.4) * 5 } else nil
		end,
		what = "two run, one you hit, one stands",
		want = function(r)
			return { { r.share[1] > 0.9 and r.share[1] < 1.35, "whoever you hit is struck" }, { r.share[2] > 0.9 and r.share[3] > 0.9, "and whoever runs" }, { r.share[4] < r.share[2], "whoever stands gets less", r.share[4] } }
		end,
		shots = { 0.5, 1.98, 4.42 }, words = { "The sky turns white over them.", "It strikes whoever moves, and whoever you hit.", "Press: all of it, at once." },
		eye = { 32, 17, 6 }, look = { 0, 11, -26 },
	})
	add({
		play = "constellation", form = "draw", name = "Starfall Index", class = "mage", el = "mana", tier = 6, slot = "G", foes = { { 0, -26 }, { 5, -31 }, { -6, -29 }, { 1, -36 }, { 12, -26 } }, press = { 0.5, 0.95, 1.4, 1.85 }, seconds = 7, still = 9,
		aim = function(t)
			return if t < 0.25 then { -13, -22 } elseif t < 0.7 then { 13, -20 } elseif t < 1.15 then { 16, -36 } elseif t < 1.6 then { 0, -44 } else { -15, -38 }
		end,
		what = "drawn round all five",
		want = function(r)
			return { { r.share[1] > 0.7 and r.share[1] < 1.35, "inside it is worth all of it" }, { r.share[4] > 0.7 and r.share[5] > 0.7, "for all of them" } }
		end,
		shots = { 1.3, 2.5, 2.84 }, words = { "Each press sets a star where you aim.", "Five of them make a picture.", "It falls on everyone inside it." },
		eye = { 34, 27, 14 }, look = { 0, 6, -28 },
	})
	add({
		play = "constellation", form = "draw", name = "Starfall Index", class = "mage", el = "mana", tier = 6, slot = "G", foes = { { 0, -26 } }, aim = { 0, -26 }, seconds = 8, still = 9,
		what = "never pressed",
		want = function(r)
			return { { r.share[1] > 0.5 and r.share[1] < 0.95, "the stars set themselves round it, and it does less" } }
		end,
	})
	add({
		play = "leafpage", form = "falls", name = "The Falling Page", class = "mage", el = "mana", tier = 6, slot = "G", foes = { { 0, -26 }, { 5, -30 }, { -6, -28 }, { 1, -33 } }, press = { 2.8 }, seconds = 7, still = 1.95,
		aim = function(t)
			return if t < 1.9 then { 0, -28 } else { 22, -40 }
		end,
		what = "down on four, then turned",
		want = function(r)
			return { { r.share[1] > 1 and r.share[1] < 1.35, "landed and turned it is worth all of it" }, { r.at[1].X - 3000 > 4, "thrown where you look", r.at[1].X - 3000 }, { math.abs(r.up[1]) < 1, "and they are down again", r.up[1] } }
		end,
		shots = { 1.15, 2.3, 3.02 }, words = { "A page floats down. Steer it with your aim.", "Whoever is under it is stuck to it.", "Press: it turns, and throws them." },
		eye = { 34, 34, 16 }, look = { 3, 4, -28 },
	})
	add({
		play = "twinsuns", form = "meet", name = "A Second Sun", class = "mage", el = "fire", tier = 6, slot = "G", foes = { { 0, -26 }, { 9, -27 }, { -10, -25 }, { 2, -29 } }, aim = { 0, -26 }, press = { 2.12 }, seconds = 6, still = 0.05,
		what = "pressed as they meet",
		want = function(r)
			return { { r.share[1] > 1 and r.share[1] < 1.35, "in time it is worth all of it" }, { math.abs(r.at[2].X - 3000) < 8, "they are pushed together", r.at[2].X - 3000 } }
		end,
		shots = { 0.8, 1.75, 2.3 }, words = { "Two suns roll in from both sides.", "They push everyone together between them.", "Press as they meet: a far greater blast." },
		eye = { 8, 24, 24 }, look = { 0, 3, -26 },
	})
	add({
		play = "twinsuns", form = "meet", name = "A Second Sun", class = "mage", el = "fire", tier = 6, slot = "G", foes = { { 0, -26 } }, aim = { 0, -26 }, press = { 1.9 }, seconds = 6, still = 9,
		what = "a little too soon",
		want = function(r)
			return { { r.share[1] > 0.4 and r.share[1] < 0.95, "too soon it does less" } }
		end,
	})
	add({
		play = "bellows", form = "pump", name = "The Great Bellows", class = "mage", el = "fire", tier = 6, slot = "G", foes = { { 0, -12 }, { 4, -20 }, { -5, -26 }, { 0, -36 } }, aim = { 0, -40 }, press = { 0.6, 1.1, 1.6, 2.1 }, seconds = 6, still = 9,
		what = "pumped five times",
		want = function(r)
			return { { r.share[1] > 0.95 and r.share[1] < 1.35, "all five are worth all of it" }, { r.share[4] > 0.5, "and it reaches far", r.share[4] } }
		end,
		shots = { 0.75, 1.75, 2.26 }, words = { "Great bellows over your shoulders.", "Every press blows longer and hotter.", "The fifth is white." },
		eye = { 24, 14, 10 }, look = { 0, 3, -14 },
	})
	add({
		play = "horizon", form = "crosses", name = "The Last Arrow", class = "ranger", el = "physical", tier = 6, slot = "G", foes = { { 0, -14 }, { 3, -26 }, { -3, -38 }, { 2, 10 } }, aim = { 0, -50 }, seconds = 7, still = 9,
		what = "all the way round",
		want = function(r)
			return { { r.share[1] > 1 and r.share[1] < 1.35, "there and back it is worth all of it" }, { r.share[4] > 0.8, "and it takes those behind you" } }
		end,
		shots = { 0.35, 1.5, 2.86 }, words = { "Past the horizon it goes.", "Once round the world, over your head.", "It comes from behind you, as long as a street." },
		eye = { 30, 15, 14 }, look = { 0, 9, -10 },
	})
	add({
		play = "horizon", form = "crosses", name = "The Last Arrow", class = "ranger", el = "physical", tier = 6, slot = "G", foes = { { 0, -14 } }, aim = { 0, -50 }, press = { 0.5 }, seconds = 5, still = 9,
		what = "called at once",
		want = function(r)
			return { { r.share[1] > 0.6 and r.share[1] < 1, "called too soon it does less" } }
		end,
	})
	add({
		play = "skycrack", form = "shards", name = "Sky Breaker", class = "ranger", el = "lightning", tier = 6, slot = "G", foes = { { 0, -26 }, { 8, -31 }, { -9, -28 }, { 2, -38 } }, aim = { 0, -29 }, press = { 0.6, 1.2 }, seconds = 6, still = 9,
		what = "three into the sky",
		want = function(r)
			return { { r.share[1] > 0.9 and r.share[1] < 1.35, "bolts and shards are worth all of it" }, { r.share[4] > 0.6, "the shards fall on all of them" } }
		end,
		shots = { 0.42, 1.7, 2.36 }, words = { "You shoot at the sky, and it cracks.", "Each shot, and it cracks wider.", "The third breaks it. Its pieces come down." },
		eye = { 32, 13, 6 }, look = { 0, 13, -28 },
	})
	add({
		play = "ninth", form = "spear", name = "Spear of the Ninth Storm", class = "mage", el = "lightning", tier = 6, slot = "G", foes = { { 0, -24 }, { 6, -28 }, { -7, -26 } }, seconds = 7, still = 9,
		aim = function(t)
			return if t < 1.3 then { 0, -24 } elseif t < 1.9 then { 6, -28 } else { 0, -24 }
		end,
		what = "most in one, some in another",
		want = function(r)
			return { { r.share[1] > 0.7 and r.share[1] < 1.35, "whoever carries most is hit hardest" }, { r.share[1] > r.share[3], "and whoever carries none, least" } }
		end,
		shots = { 0.3, 1.9, 3.26 }, words = { "Eight spears of lightning behind you.", "They fly where you aim, and stay stuck.", "The ninth sets off every one of them." },
		eye = { 20, 13, 12 }, look = { 0, 6, -12 },
	})
	add({
		play = "icecrown", form = "closes", name = "Polar Crown", class = "mage", el = "frost", tier = 6, slot = "G", foes = { { 0, -12 }, { 12, -4 }, { -11, 5 }, { 3, 13 } }, aim = { 0, -30 }, press = { 1.2, 2.2, 3.2 }, seconds = 7, still = 0.05,
		what = "tighter, tighter, and burst",
		want = function(r)
			return { { r.share[1] > 0.95 and r.share[1] < 1.35, "all of it is worth all of it" }, { r.share[4] > 0.9, "on every side" }, { math.abs(r.up[1]) < 1, "and they are down again", r.up[1] } }
		end,
		shots = { 0.8, 2.55, 3.58 }, words = { "Points of ice all round. Nobody gets out.", "Press: the crown closes in on them.", "Press again: it bursts." },
		eye = { 27, 27, 19 }, look = { 0, 2, -2 },
	})
	add({
		play = "gusts", form = "turn", name = "The Great Gale", class = "ranger", el = "wind", tier = 6, slot = "G", foes = { { 0, -24 }, { 6, -28 }, { -7, -26 }, { 2, -33 } }, press = { 1, 2, 3 }, seconds = 7, still = 0.05,
		aim = function(t)
			return if t < 0.6 then { 0, -60 } elseif t < 1.6 then { 60, -30 } elseif t < 2.6 then { -60, -30 } else { 40, -60 }
		end,
		what = "four ways",
		want = function(r)
			return { { r.share[1] > 0.8 and r.share[1] < 1.35, "all four are worth all of it" }, { math.abs(r.up[1]) < 1, "and they are down again", r.up[1] } }
		end,
		shots = { 0.28, 1.28, 3.3 }, words = { "A great gust throws them where you look.", "Press: another, the way you look now.", "The fourth is a storm." },
		eye = { 30, 24, 8 }, look = { 0, 2, -30 },
	})
	add({
		play = "spearline", form = "between", name = "Caller's Spear", class = "mage", el = "lightning", tier = 5, slot = "G", foes = { { 2, -14 }, { 0, -20 }, { 6, -30 } }, aim = { 0, -34 }, press = { 4.4 }, seconds = 7, still = 9,
		walk = function(t)
			return if t < 1 then { 0, 0 } else { math.min(6, (t - 1) * 4), 0 }
		end,
		what = "kept them between",
		want = function(r)
			return { { r.share[1] > 0.8 and r.share[1] < 1.35, "in the line it is worth all of it" } }
		end,
		shots = { 0.42, 1.95, 4.72 }, words = { "The spear stands where you threw it.", "Lightning runs between it and you.", "Press: it comes back, through all of them." },
		eye = { 26, 15, -4 }, look = { 0, 5, -17 },
	})
end
