--[[
	THE SCENES of Hunter/PlaysMagic3, joined by tests/magic_scenes (its head says what a scene is).
]]
return function(add: (any) -> (), between: ({ number }, { number }, number) -> { number })
	-- ══ current ══
	add({
		play = "current", form = "lash", name = "Riptide Lash", class = "mage", el = "water", tier = 4, slot = "R", foes = { { 0, -10 }, { 3, -15 }, { -2, -21 } }, aim = { 0, -30 }, press = { 1.1 }, seconds = 5,
		what = "off with them, then back",
		want = function(r)
			return { { r.share[1] > 0.75 and r.share[1] < 1.35, "carried off and brought back it is worth all of it" }, { r.at[3].Z > 2980, "and they end up before you", r.at[3].Z - 3000 } }
		end,
		shots = { 0.3, 1, 1.85 }, words = { "A stream runs out from you.", "It takes them along; you run fast in it.", "Press: it turns and brings them all back." },
		eye = { 19, 15, 10 }, look = { 0, 1, -16 },
	})
	add({
		play = "current", form = "lash", name = "Riptide Lash", class = "mage", el = "water", tier = 4, slot = "R", foes = { { 0, -10 } }, aim = { 0, -30 }, seconds = 5,
		what = "never turned",
		want = function(r)
			return { { r.share[1] > 0.6 and r.share[1] < 1.25, "it breaks at its far end" }, { r.at[1].Z < 2978, "and has carried it off", r.at[1].Z - 3000 } }
		end,
	})
	add({
		play = "current", form = "road", name = "Tailwind", class = "ranger", el = "wind", tier = 2, slot = "T", foes = { { 0, -12 }, { 4, -20 }, { -3, -26 } }, friend = { -3, -6 }, aim = { 0, -40 }, seconds = 8,
		walk = function(t)
			return if t < 1 then { 0, 0 } else { 0, -math.min(24, (t - 1) * 12) }
		end,
		what = "a friend beside you, three foes in the way",
		want = function(r)
			return { { r.share[1] > 0.4 and r.share[1] < 1.35, "what stands in it is hurt" }, { r.at[1].Z < 2970, "and swept to its end", r.at[1].Z - 3000 } }
		end,
		shots = { 0.3, 1.6, 3 }, words = { "A road of wind runs out from you.", "You race along it.", "Foes are swept to its end." },
		eye = { 20, 16, 12 }, look = { 0, 1, -18 },
	})

	-- ══ upturn ══
	add({
		play = "upturn", form = "drop", name = "Lift", class = "mage", el = "void", tier = 3, slot = "E", foes = { { 0, -16 }, { 3, -18 }, { -3, -14 } }, aim = { 0, -16 }, press = { 1 }, seconds = 4,
		what = "pressed as the ring shuts",
		want = function(r)
			return { { r.share[1] > 1.05 and r.share[1] < 1.35, "at the right moment it is worth more" }, { r.top[1] > 7, "they were high up", r.top[1] }, { math.abs(r.at[1].Y - r.at[2].Y) < 1.5, "and are down again" } }
		end,
		shots = { 0.35, 0.9, 1.22 }, words = { "They weigh nothing. Up they go.", "Watch the ring: press as it shuts.", "Down they come, far harder." },
		eye = { 15, 12, 7 }, look = { 0, 5, -15 },
	})
	add({
		play = "upturn", form = "drop", name = "Lift", class = "mage", el = "void", tier = 3, slot = "E", foes = { { 0, -16 } }, aim = { 0, -16 }, press = { 0.3 }, seconds = 4,
		what = "pressed far too soon",
		want = function(r)
			return { { r.share[1] > 0.6 and r.share[1] < 0.9, "too soon it is a plain fall" } }
		end,
	})
	add({
		play = "upturn", form = "drop", name = "Lift", class = "mage", el = "void", tier = 3, slot = "E", foes = { { 0, -16, big = true } }, aim = { 0, -16 }, press = { 1 }, seconds = 4,
		what = "a boss",
		want = function(r)
			return { { r.share[1] > 1.05 and r.share[1] < 1.35, "a big one is worth as much" }, { r.top[1] < 1, "and keeps its feet", r.top[1] } }
		end,
	})
	add({
		play = "upturn", form = "all", name = "Levitate All", class = "mage", el = "void", tier = 5, slot = "G", foes = { { 0, -12 }, { 14, -8 }, { -12, 6 }, { 6, 17 }, { -18, -14 } }, aim = { 0, -16 }, press = { 3.05 }, seconds = 6,
		what = "all the way up, then down",
		want = function(r)
			return { { r.share[1] > 1.1 and r.share[1] < 1.35 and r.share[5] > 1.1, "at its highest it is worth most" }, { r.top[2] > 10, "all of them float high up", r.top[2] } }
		end,
		shots = { 0.6, 2.9, 3.35 }, words = { "The street comes up in pieces, and they with it.", "Higher and higher.", "Press: all of it comes down." },
		eye = { 34, 24, 36 }, look = { 0, 7, -3 },
	})
	add({
		play = "upturn", form = "wind", name = "Falling Wind", class = "ranger", el = "wind", tier = 6, slot = "R", foes = { { 0, -18 }, { 5, -20 }, { -5, -15 } }, aim = { 0, -18 }, press = { 1.4 }, seconds = 4,
		what = "up after them, and down",
		want = function(r)
			return { { r.share[1] > 1 and r.share[1] < 1.35, "struck down from above" }, { r.here[2] < -8, "you are in the middle of them", r.here[2] } }
		end,
		shots = { 0.3, 1.3, 1.85 }, words = { "The wind falls on them.", "Then it throws them up. Press as the ring shuts.", "You are above them: down they all go." },
		eye = { 17, 13, 8 }, look = { 0, 6, -17 },
	})

	-- ══ phase ══
	add({
		play = "phase", form = "walk", name = "Phase Step", class = "mage", el = "mana", tier = 2, slot = "E", foes = { { 0, -9 }, { 6, -20 }, { -5, -23 } }, aim = { 0, -20 }, seconds = 4,
		walk = function(t)
			return if t < 0.25 then nil elseif t < 1 then between({ 0, -22 }, { 11, -19 }, (t - 0.25) / 0.75) elseif t < 1.9 then between({ 11, -19 }, { -10, -24 }, (t - 1) / 0.9) else between({ -10, -24 }, { -4, -21 }, (t - 1.9) / 0.5)
		end,
		struck = 1.4,
		what = "through all three, never still",
		want = function(r)
			return { { r.share[2] > 0.5 and r.share[3] > 0.5, "whoever you walk through is cut" }, { (r.lost or 1) < 0.05, "nothing touches you while you move", r.lost }, { r.share[2] < 1.35 and r.share[3] < 1.35, "and no more than its worth" } }
		end,
		shots = { 0.12, 1.3, 2.5 }, words = { "You step out of the world, through them.", "Keep moving: nothing can touch you.", "Then you are back, with a burst." },
		eye = { 17, 14, 3 }, look = { 1, 1, -18 },
	})
	add({
		play = "phase", form = "walk", name = "Phase Step", class = "mage", el = "mana", tier = 2, slot = "E", foes = { { 0, -9 } }, aim = { 0, -20 }, seconds = 4, struck = 1.4,
		what = "standing still in it",
		want = function(r)
			return { { (r.lost or 0) > 0.3, "whoever stands still is touched", r.lost } }
		end,
	})

	-- ══ burnin ══
	add({
		play = "burnin", form = "stare", name = "Furnace Bolt", class = "mage", el = "fire", tier = 5, foes = { { 0, -20 }, { 5, -22 }, { -4, -24 } }, aim = { 0, -20 }, seconds = 4,
		what = "held on one till it is white",
		want = function(r)
			return { { r.share[1] > 1.05 and r.share[1] < 1.35, "white hot it is worth all of it" }, { r.share[2] > 0.3 and r.share[2] < 0.7, "and the burst takes those beside it" } }
		end,
		shots = { 0.35, 1.45, 1.78 }, words = { "Hold it on one foe.", "Hotter and hotter: red, gold, white.", "It bursts wide." },
		eye = { 13, 9, 6 }, look = { 0, 3, -14 },
	})
	add({
		play = "burnin", form = "stare", name = "Furnace Bolt", class = "mage", el = "fire", tier = 5, foes = { { 0, -20 }, { 16, -18 } }, seconds = 4,
		aim = function(t)
			return if t % 0.6 < 0.3 then { 0, -20 } else { 16, -18 }
		end,
		what = "from one to the other and back",
		want = function(r)
			return { { math.max(r.share[1], r.share[2]) < 0.85, "going to and fro it never gets hot" } }
		end,
	})

	-- ══ weather ══
	add({
		play = "weather", form = "thunder", name = "Thunderhead", class = "mage", el = "lightning", tier = 5, slot = "R", foes = { { 0, -18 }, { 7, -22 }, { -7, -15 } }, aim = { 0, -18 }, hit = 0.5, seconds = 8,
		what = "with your own blows under it",
		want = function(r)
			return { { r.share[1] > r.share[2] * 1.5, "who you strike, it strikes" }, { r.share[1] < 1.35, "and no more than its worth" } }
		end,
		shots = { 0.7, 1.62, 3.05 }, words = { "A black cloud comes together over them.", "Strike one under it: lightning strikes it too.", "It stays for six seconds." },
		eye = { 22, 16, 13 }, look = { 0, 7, -18 },
	})
	add({
		play = "weather", form = "thunder", name = "Thunderhead", class = "mage", el = "lightning", tier = 5, slot = "R", foes = { { 0, -18 } }, aim = { 0, -18 }, seconds = 8,
		what = "left to itself",
		want = function(r)
			return { { r.share[1] > 0.5 and r.share[1] < 0.95, "by itself it strikes once a second" } }
		end,
	})
	add({
		play = "weather", form = "fog", name = "Miasma", class = "mage", el = "venom", tier = 2, slot = "R", foes = { { 0, -15 }, { 4, -17 }, { 12, -22 } }, aim = { 0, -15 }, seconds = 8,
		foeAt = function(i, t)
			-- (the first walks over to the third)
			return if i == 1 then between({ 0, -15 }, { 10, -20 }, (t - 1.5) / 1.5) else nil
		end,
		what = "one of them carries it to the rest",
		want = function(r)
			return { { r.share[1] > 0.9 and r.share[1] < 1.3, "the first has all of it" }, { r.share[2] > 0.5, "whoever stood by has it too" }, { r.share[3] > 0.3, "and whoever it walks up to" } }
		end,
		shots = { 0.5, 1.5, 3.4 }, words = { "A green cloud sticks to one foe.", "Whoever stands close has one too.", "It goes where they go, and spreads." },
		eye = { 14, 11, 4 }, look = { 5, 2, -17 },
	})

	-- ══ scissor ══
	add({
		play = "scissor", form = "chord", name = "Shatter Chord", class = "mage", el = "sound", tier = 3, foes = { { 0, -12 }, { 8, -14 }, { -7, -10 } }, aim = { 0, -16 }, seconds = 3,
		foeAt = function(i, t) -- (each where it is told to stand until the blades have closed)
			return if t < 0.24 then ({ { 0, -12 }, { 8, -14 }, { -7, -10 } })[i] else nil
		end,
		what = "one in the middle, two at the sides",
		want = function(r)
			return { { r.share[1] > 1 and r.share[1] < 1.35, "where they meet it cuts twice" }, { r.share[2] > 0.5 and r.share[2] < 0.75, "at the side it cuts once" }, { math.abs(r.at[2].X - 3000) < 5, "and is swept in", r.at[2].X - 3000 } }
		end,
		shots = { 0.1, 0.25, 0.42 }, words = { "Two blades of light, one on each side.", "They close, and sweep in whoever is there.", "Where they meet armor cracks." },
		eye = { 11, 12, 9 }, look = { 0, 2, -9 },
	})
end
