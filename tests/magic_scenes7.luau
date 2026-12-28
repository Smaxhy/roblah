--[[
	THE SCENES of Hunter/PlaysMagic7, the great spells of the schools, joined by tests/magic_scenes (its head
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
			return { { r.top[1] > 2.5, "they float", r.top[1] }, { r.share[1] > 0.95 and r.share[1] < 1.35, "risen it is worth all of it" }, { r.share[4] > 0.9, "for all of them" }, { math.abs(r.up[1]) < 1, "and they are down again", r.up[1] } }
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
		shots = { 0.75, 1.12, 4.14 }, words = { "A rune burns over every one of them.", "Hit one: it sets off the next, and the next.", "Press: all of them, and the sky with them." },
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
		shots = { 0.3, 2.28, 4.62 }, words = { "A storm stands over you wherever you go.", "It strikes you, and leaps on to all near.", "Press: the great bolt." },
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
			return { { r.share[1] > 0.7 and r.share[1] < 1.35, "in a big pool it is worth all of it" }, { r.share[1] + r.share[2] + r.share[3] + r.share[4] > 2.6, "and all of them stand in one", r.share[1] + r.share[2] + r.share[3] + r.share[4] } }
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
end
