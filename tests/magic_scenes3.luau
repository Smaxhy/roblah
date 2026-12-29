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
		still = 0.05,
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
		still = 2.3,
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
		still = 9,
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
		still = 9,
		what = "from one to the other and back",
		want = function(r)
			return { { math.max(r.share[1], r.share[2]) < 0.85, "going to and fro it never gets hot" } }
		end,
	})

	-- ══ weather ══
	add({
		play = "weather", form = "thunder", name = "Thunderhead", class = "mage", el = "lightning", tier = 5, slot = "R", foes = { { 0, -18 }, { 7, -22 }, { -7, -15 } }, aim = { 0, -18 }, hit = 0.5, seconds = 8,
		still = 9,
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
		still = 0.24,
		what = "one in the middle, two at the sides",
		want = function(r)
			return { { r.share[1] > 1 and r.share[1] < 1.35, "where they meet it cuts twice" }, { r.share[2] > 0.5 and r.share[2] < 0.75, "at the side it cuts once" }, { math.abs(r.at[2].X - 3000) < 5, "and is swept in", r.at[2].X - 3000 } }
		end,
		shots = { 0.1, 0.25, 0.42 }, words = { "Two blades of light, one on each side.", "They close, and sweep in whoever is there.", "Where they meet armor cracks." },
		eye = { 11, 12, 9 }, look = { 0, 2, -9 },
	})

	-- ══ pitfall ══
	add({
		play = "pitfall", form = "mire", name = "Mire", class = "mage", el = "earth", tier = 2, slot = "R", foes = { { 0, -16 }, { 4, -19 }, { -4, -14 } }, aim = { 0, -16 }, press = { 2.5 }, seconds = 6, still = 9,
		what = "left to sink, then set",
		want = function(r)
			return { { r.share[1] > 1.05 and r.share[1] < 1.35, "deep in it, it is worth all of it" }, { r.low[1] < -0.8, "they stood deep in it", r.low[1] }, { math.abs(r.up[1]) < 0.1, "and are out of it afterwards", r.up[1] } }
		end,
		shots = { 0.7, 2.7, 3.02 }, words = { "The floor turns to mud: they sink.", "Press: it sets like stone round them.", "Then it breaks." },
		eye = { 14, 11, 4 }, look = { 0, 1, -16 },
	})
	add({
		play = "pitfall", form = "mire", name = "Mire", class = "mage", el = "earth", tier = 2, slot = "R", foes = { { 0, -16 } }, aim = { 0, -16 }, press = { 0.4 }, seconds = 6, still = 9,
		what = "set far too soon",
		want = function(r)
			return { { r.share[1] > 0.4 and r.share[1] < 0.65, "too soon it holds only their feet" } }
		end,
	})
	add({
		play = "pitfall", form = "well", name = "Gravity Well", class = "mage", el = "void", tier = 2, slot = "R", foes = { { 0, -16 }, { 4, -19 }, { -4, -14 } }, aim = { 0, -16 }, press = { 2.5 }, seconds = 6,
		what = "weighed down, then turned over",
		want = function(r)
			return { { r.share[1] > 1.05 and r.share[1] < 1.35, "turned over late it is worth all of it" }, { r.top[1] > 5, "they fall up", r.top[1] }, { math.abs(r.up[1]) < 0.6, "and down again", r.up[1] } }
		end,
		shots = { 1.2, 2.95, 3.2 }, words = { "Everything there is far too heavy to move.", "Press: it turns over. They fall up.", "And down." },
		eye = { 14, 11, 4 }, look = { 0, 3, -16 },
	})
	add({
		play = "pitfall", form = "crack", name = "Tremor", class = "mage", el = "earth", tier = 1, slot = "R", foes = { { 0, -8 }, { 8, -5 }, { -7, -9 }, { 3, 9 } }, aim = { 0, -8 }, press = { 0.9 }, seconds = 4, still = 9,
		what = "down with them, then open",
		want = function(r)
			return { { r.share[1] > 1.05 and r.share[1] < 1.35 and r.share[4] > 1.05, "all round you, both times" }, { r.low[2] < -1, "they fall into it", r.low[2] } }
		end,
		shots = { 0.16, 0.7, 1.05 }, words = { "Stamp: a crack runs to each of them.", "They are off their feet.", "Press: the ground opens under them." },
		eye = { 15, 14, 14 }, look = { 0, 1, -3 },
	})

	-- ══ catcher ══
	add({
		play = "catcher", form = "hand", name = "Hurl Away", class = "mage", el = "void", tier = 4, foes = { { 0, -24 }, { 3, -5 } }, aim = { 0, -24 }, struck = 0.8, press = { 1.3 }, seconds = 4, still = 9,
		what = "a shot caught, and thrown back",
		want = function(r)
			return { { (r.lost or 1) < 0.02, "the shot never reaches you", r.lost }, { r.share[1] > 0.4 and r.share[1] < 0.7, "and goes back with the stones" }, { r.share[2] > 0.55 and r.share[2] < 0.7, "who stood near was thrown off" } }
		end,
		shots = { 0.15, 1, 1.52 }, words = { "Everything near flies away.", "Your open hand stops what is shot at you.", "Press: all of it goes back." },
		eye = { 13, 10, 11 }, look = { 0, 3, -9 },
	})
	add({
		play = "catcher", form = "gust", name = "Gust Burst", class = "mage", el = "wind", tier = 1, slot = "R", foes = { { 0, -20 }, { 4, -5 } }, aim = { 0, -20 }, struck = 1, seconds = 5, still = 9,
		what = "a shot turned round",
		want = function(r)
			return { { (r.lost or 1) < 0.02, "the shot never reaches you", r.lost }, { r.share[1] > 0.1, "it hits whoever sent it" }, { r.share[2] > 0.9 and r.share[2] < 1.35, "who stays close is blown off again" } }
		end,
		shots = { 0.12, 1.12, 3.1 }, words = { "Wind throws them all back.", "It stays round you: a shot turns round.", "At the end it blows once more." },
		eye = { 13, 10, 11 }, look = { 0, 3, -7 },
	})

	-- ══ overhead ══
	add({
		play = "overhead", form = "weight", name = "Press", class = "mage", el = "void", tier = 1, foes = { { 0, -14 }, { 3, -16 } }, aim = { 0, -14 }, press = { 0.6, 1.2 }, seconds = 4, still = 9,
		what = "one, two, three",
		want = function(r)
			return { { r.share[1] > 1.05 and r.share[1] < 1.3, "three presses are worth all of it" }, { r.low[1] < -0.8, "it is pressed into the floor", r.low[1] }, { math.abs(r.up[1]) < 0.1, "and gets up again", r.up[1] } }
		end,
		shots = { 0.5, 1.1, 1.5 }, words = { "A weight falls on one foe.", "Press: another, heavier.", "The third flattens it." },
		eye = { 11, 9, 1 }, look = { 0, 3.5, -14 },
	})
	add({
		play = "overhead", form = "weight", name = "Press", class = "mage", el = "void", tier = 1, foes = { { 0, -14 } }, aim = { 0, -14 }, seconds = 5, still = 9,
		what = "left alone",
		want = function(r)
			return { { r.share[1] > 0.6 and r.share[1] < 0.9, "by themselves they fall lighter" } }
		end,
	})
	add({
		play = "overhead", form = "stone", name = "Great Stone Shot", class = "mage", el = "earth", tier = 4, slot = "E", foes = { { 0, -26 }, { 1, -14 } }, aim = { 0, -26 }, struck = 0.7, press = { 1.3 }, seconds = 4, still = 9,
		what = "behind it, then fired",
		want = function(r)
			return { { (r.lost or 1) < 0.2, "it stops what comes from there", r.lost }, { r.share[2] > 0.45, "it goes through the first" }, { r.share[1] > 1 and r.share[1] < 1.35, "and bursts where you aim" } }
		end,
		shots = { 0.6, 1.48, 1.7 }, words = { "A great stone turns before you: it is your cover.", "Press: off it goes, through what is small.", "It bursts where you aim." },
		eye = { 15, 10, 9 }, look = { 0, 3, -13 },
	})
	add({
		play = "overhead", form = "arrow", name = "Meteor Shot", class = "ranger", el = "physical", tier = 5, slot = "R", foes = { { 0, -22 }, { 4, -25 }, { -26, -20 } }, aim = { 0, -22 }, hit = 2.9, seconds = 6, still = 9,
		what = "called down by a blow",
		want = function(r)
			return { { r.share[1] > 1 and r.share[1] < 1.35, "it comes down on who you hit" }, { r.share[2] > 0.5 and r.share[2] < 0.95, "and on who stands by" }, { r.share[3] < 0.05, "not on who is far off" } }
		end,
		shots = { 1.2, 3.18, 3.36 }, words = { "Your arrow stays up in the sky, and grows.", "Hit somebody: it comes down on them.", "The longer it was up there, the harder." },
		eye = { 24, 15, 14 }, look = { 0, 10, -17 },
	})
	add({
		play = "overhead", form = "rock", name = "Meteor", class = "mage", el = "fire", tier = 5, slot = "G", foes = { { 0, -22 }, { 6, -26 }, { -9, -18 } }, aim = { 0, -22 }, press = { 3.1 }, seconds = 8, still = 9,
		what = "grown, then let fall",
		want = function(r)
			return { { r.share[1] > 1 and r.share[1] < 1.35, "grown big it is worth all of it" }, { r.share[3] > 0.5, "wide enough for all of them" } }
		end,
		shots = { 0.7, 3.4, 3.72 }, words = { "A burning rock hangs in the sky, over where you aim.", "It grows. Press: down it comes.", "The floor burns after it." },
		eye = { 34, 17, 20 }, look = { 0, 11, -18 },
	})
	add({
		play = "overhead", form = "rock", name = "Meteor", class = "mage", el = "fire", tier = 5, slot = "G", foes = { { -14, -20 }, { 16, -30 } }, aim = { 16, -30 }, press = { 0.5 }, seconds = 8, still = 9,
		what = "far too soon",
		want = function(r)
			return { { r.share[2] > 0.35 and r.share[2] < 0.8, "small still, it does little" }, { r.share[1] < 0.3, "and is not wide" } }
		end,
	})

	-- ══ cell ══
	add({
		play = "cell", form = "ice", name = "Frozen Prison", class = "mage", el = "frost", tier = 4, slot = "R", foes = { { 0, -18 }, { 7, -20 }, { -6, -14 }, { 2, -25 } }, aim = { 0, -18 }, press = { 2.3 }, seconds = 6,
		what = "shut, then shattered",
		want = function(r)
			return { { math.abs(r.at[2].X - 3000) < 4, "they are pushed together", r.at[2].X - 3000 }, { r.share[1] > 0.9 and r.share[1] < 1.35, "shut, it is worth all of it" }, { r.share[2] > 0.9, "for each of them" } }
		end,
		shots = { 0.45, 1.75, 2.42 }, words = { "Walls of ice stand up round them.", "They walk inward, and push them together.", "Press: it shatters." },
		eye = { 19, 16, 3 }, look = { 0, 3, -17 },
	})
	add({
		play = "cell", form = "ice", name = "Frozen Prison", class = "mage", el = "frost", tier = 4, slot = "R", foes = { { 0, -18 } }, aim = { 0, -18 }, press = { 0.3 }, seconds = 5,
		what = "broken before it is shut",
		want = function(r)
			return { { r.share[1] > 0.3 and r.share[1] < 0.75, "too soon it does little" } }
		end,
	})
	add({
		play = "cell", form = "water", name = "Water Prison", class = "mage", el = "water", tier = 3, slot = "R", foes = { { 0, -14 }, { 3, -17 }, { 14, -24 } }, press = { 2.6 }, seconds = 6,
		aim = function(t)
			return if t < 0.6 then { 0, -15 } else { 13, -23 }
		end,
		what = "carried off, and burst",
		want = function(r)
			return { { r.top[1] > 1.5, "they float in it", r.top[1] }, { r.at[1].X - 3000 > 7, "and go where you aim", r.at[1].X - 3000 }, { r.share[1] > 0.6 and r.share[1] < 1.35, "it hurts all the while" }, { r.share[3] > 0.45, "whoever it comes upon is in it too" }, { math.abs(r.up[1]) < 0.6, "and they are down again", r.up[1] } }
		end,
		shots = { 0.6, 2, 2.72 }, words = { "A ball of water swallows them.", "It floats where you aim, with them in it.", "Press: it bursts." },
		eye = { 23, 14, 6 }, look = { 7, 3, -18 },
	})
	add({
		play = "cell", form = "crystal", name = "Crystal Prison", class = "mage", el = "mana", tier = 4, foes = { { 0, -14 }, { 5, -17 }, { -5, -12 } }, aim = { 0, -14 }, hit = 0.45, seconds = 6, still = 9,
		what = "fed with five blows",
		want = function(r)
			return { { r.share[1] > 1 and r.share[1] < 1.35, "full, it is worth all of it" }, { r.share[2] > 0.6 and r.share[2] < 0.95, "and it goes to all around" } }
		end,
		shots = { 0.35, 1.5, 2.55 }, words = { "Crystal grows over one foe.", "Every blow you land on it grows one more.", "Full, it bursts with all of them." },
		eye = { 13, 10, 0 }, look = { 0, 3, -14 },
	})

	-- ══ stormeye ══
	add({
		play = "stormeye", form = "calm", name = "Clear Light", class = "healer", el = "holy", tier = 3, foes = { { 0, -11 }, { 10, 4 }, { -3, -4 } }, friend = { 3, 3 }, aim = { 0, -11 }, seconds = 7, still = 0.4,
		what = "with a friend beside you",
		want = function(r)
			return { { r.friend and r.friend > 0.1, "your friend mends", r.friend }, { r.me and r.me > 0.1, "you mend", r.me }, { r.share[1] > 0.5 and r.share[1] < 1.35, "whoever stands in the petals burns" } }
		end,
		shots = { 0.35, 1.6, 3.4 }, words = { "A flower of light opens round you.", "In its middle all of you mend.", "Its petals burn foes, and throw them out." },
		eye = { 17, 15, 17 }, look = { 0, 1, -1 },
	})
	add({
		play = "stormeye", form = "fire", name = "Inferno", class = "mage", el = "fire", tier = 6, slot = "G", foes = { { 0, -8 }, { 10, 3 }, { -14, -8 } }, aim = { 0, -10 }, press = { 3.1 }, seconds = 7, still = 9,
		what = "wide, then blown out",
		want = function(r)
			return { { r.share[1] > 0.9 and r.share[1] < 1.35, "near you it is worth all of it" }, { r.share[3] > 0.6, "and wide enough by then for one far off" } }
		end,
		shots = { 0.7, 2.9, 3.3 }, words = { "Fire goes round you. Where you stand it is calm.", "Wider and wider.", "Press: all of it goes out at once." },
		eye = { 26, 20, 28 }, look = { 0, 3, -3 },
	})
	add({
		play = "stormeye", form = "arrows", name = "Arrow Storm", class = "ranger", el = "physical", tier = 5, slot = "G", foes = { { 0, -12 }, { 11, 4 }, { 0, -30 } }, aim = { 0, -12 }, seconds = 8, still = 9,
		walk = function(t)
			return { 0, -math.clamp(t - 1, 0, 4) * 4 }
		end,
		what = "walking with it",
		want = function(r)
			return { { r.share[1] > 0.6 and r.share[1] < 1.35, "all round you they are hit" }, { r.share[3] > 0.3, "and where you walk it goes too" } }
		end,
		shots = { 0.8, 2.12, 6.12 }, words = { "Arrows go round over your head.", "They come down all round you, never on you.", "Walk: it walks with you. Every fourth time all fall." },
		eye = { 26, 19, 24 }, look = { 0, 6, -6 },
	})

	-- ══ tread (Hunter/PlaysMagic5) ══
	add({
		play = "tread", form = "boom", name = "Sonic Boom", class = "mage", el = "sound", tier = 2, slot = "R", foes = { { 0, -49 }, { 6, -46 }, { -8, -42 } }, aim = { 0, -90 }, press = { 2.3 }, seconds = 5,
		walk = function(t)
			return { 0, -20 * math.clamp(t - 0.1, 0, 2.2) }
		end,
		what = "at a full run",
		want = function(r)
			return { { r.share[1] > 1 and r.share[1] < 1.35, "at full speed it is worth all of it" }, { r.share[3] > 0.9, "for all of them" }, { r.at[1].Z - 3000 < -53, "and they fly off", r.at[1].Z - 3000 } }
		end,
		shots = { 0.8, 1.9, 2.42 }, words = { "You run, and sound piles up before you.", "Faster and faster, till it lies on one heap.", "Press: it breaks." },
		eye = { 21, 9, -14 }, look = { 0, 2, -30 },
	})
	add({
		play = "tread", form = "boom", name = "Sonic Boom", class = "mage", el = "sound", tier = 2, slot = "R", foes = { { 0, -8 } }, aim = { 0, -20 }, press = { 0.6 }, seconds = 5,
		what = "standing still",
		want = function(r)
			return { { r.share[1] > 0.4 and r.share[1] < 0.7, "standing still it does half" } }
		end,
	})
	add({
		play = "tread", form = "lances", name = "Gale Lances", class = "ranger", el = "wind", tier = 6, slot = "E", foes = { { -9, -10 }, { 9, -16 }, { -8, -26 }, { 10, -32 } }, aim = { 0, -80 }, seconds = 6,
		walk = function(t)
			return { 0, -14 * math.clamp(t - 0.2, 0, 3) }
		end,
		what = "running between them",
		want = function(r)
			return { { r.share[1] > 0.25 and r.share[2] > 0.25 and r.share[3] > 0.25 and r.share[4] > 0.25, "whoever is at your side is hit" }, { r.share[1] < 1.35 and r.share[4] < 1.35, "none for more than it is worth" } }
		end,
		shots = { 0.3, 0.66, 1.62 }, words = { "Lances of wind wait at both your sides.", "Two lances fly out, one from each side.", "Run on: seven times two." },
		eye = { 24, 19, 6 }, look = { 0, 1, -18 },
	})

	-- ══ bundle ══
	add({
		play = "bundle", form = "cord", name = "Bolas Tangle", class = "ranger", el = "physical", tier = 2, slot = "E", foes = { { 0, -20 }, { 7, -22 }, { -6, -25 }, { 3, -13 } }, aim = { 0, -20 }, press = { 1.7 }, seconds = 5,
		what = "tied one by one, then dragged",
		want = function(r)
			local far = 0
			for i = 1, 4 do
				far = math.max(far, math.sqrt((r.at[i].X - 3000) ^ 2 + (r.at[i].Z - 3000) ^ 2))
			end
			return { { far < 12, "all of them end up before you", far }, { r.share[1] > 0.8 and r.share[1] < 1.35, "and it is worth all of it" }, { r.share[4] > 0.5, "for the others too" } }
		end,
		shots = { 0.55, 1.55, 2.12 }, words = { "The cord wraps one foe.", "It pulls in the next one, and the next.", "Press: the whole bundle comes to you." },
		eye = { 17, 13, 4 }, look = { 1, 1.5, -14 },
	})

	-- ══ kindle ══
	add({
		play = "kindle", form = "ball", name = "Fireball", class = "mage", el = "fire", tier = 1, foes = { { 0, -22 }, { 4, -24 }, { -13, -20 } }, aim = { 2, -22 }, press = { 1.4 }, seconds = 5, still = 9,
		what = "twice on the same foe",
		want = function(r)
			return { { r.share[1] > 1.6 and r.share[1] < 2.3, "the second time it blows up" }, { r.share[3] > 0.25 and r.share[3] < 0.5, "and lights the one beside them" } }
		end,
		shots = { 0.2, 1, 1.86 }, words = { "A ball of fire flies at them.", "It bursts, and sets them alight.", "Hit one that burns: it blows up." },
		eye = { 15, 11, -6 }, look = { -1, 2, -20 },
	})

	-- ══ crossing ══
	add({
		play = "crossing", form = "notes", name = "Dissonance", class = "mage", el = "sound", tier = 3, slot = "R", foes = { { 0, -14 }, { 7, -14 }, { 2, -25 } }, aim = { 0, -14 }, seconds = 5, still = 9,
		what = "the foe in the middle",
		want = function(r)
			return { { r.share[1] > 0.95 and r.share[1] < 1.35, "between the two it is worth all of it" }, { r.share[3] < 0.7, "and near one of them only half" } }
		end,
		shots = { 0.42, 0.66, 2.36 }, words = { "A second note stands behind them.", "Rings go out from it and from you.", "Where they meet it grinds. Three times." },
		eye = { 22, 15, -4 }, look = { 0, 1, -14 },
	})

	-- ══ shove ══
	add({
		play = "shove", form = "push", whose = "hand_of_command_push", name = "Push", class = "mage", el = "void", tier = 3, slot = "E", foes = { { 0, -9 }, { 5, -11 }, { -5, -10 }, { 1, -15 } }, aim = { 0, -20 }, press = { 1.2 }, seconds = 5,
		what = "off, and back again",
		want = function(r)
			local far = 0
			for i = 1, 4 do
				far = math.max(far, math.sqrt((r.at[i].X - 3000) ^ 2 + (r.at[i].Z - 3000) ^ 2))
			end
			return { { far < 13, "they all come back to you", far }, { r.share[1] > 0.95 and r.share[1] < 1.5, "and it is worth all of it" } }
		end,
		shots = { 0.2, 1.4, 1.68 }, words = { "A great hand pushes. All of them fly back.", "Press: it closes and brings them back.", "All of them, in one heap." },
		eye = { 18, 11, 7 }, look = { 0, 2, -12 },
	})
	add({
		play = "shove", form = "push", whose = "hand_of_command_push", name = "Push", class = "mage", el = "void", tier = 3, slot = "E", foes = { { 0, -9 }, { 5, -11 } }, aim = { 0, -20 }, seconds = 5,
		what = "only pushed",
		want = function(r)
			return { { r.at[1].Z - 3000 < -20, "they lie far off", r.at[1].Z - 3000 }, { r.share[1] > 0.4, "and it did half" } }
		end,
	})

	-- ══ weakspot ══
	add({
		play = "weakspot", form = "eye", name = "Eagle Eye", class = "ranger", el = "wind", tier = 3, slot = "T", foes = { { 0, -9 }, { 6, -12 }, { -6, -11 } }, aim = { 0, -12 }, hit = 0.6, seconds = 8, still = 9,
		hitOn = function(_t, lit)
			return lit
		end,
		what = "always on the lit one",
		want = function(r)
			local all = r.share[1] + r.share[2] + r.share[3]
			return { { all > 1.3 and all < 1.9, "five weak spots found", all }, { r.share[1] > 0.3 and r.share[2] > 0.3 and r.share[3] > 0.3, "and the light goes from one to the next" } }
		end,
		shots = { 0.5, 1.12, 1.24 }, words = { "An eye opens. Everything slows down.", "A light shows one foe's weak spot.", "Hit that foe: it goes right through." },
		eye = { 13, 9, 7 }, look = { 0, 3, -7 },
	})

	-- ══ circler ══
	add({
		play = "circler", form = "ring", name = "Chakram Ring", class = "assassin", el = "physical", tier = 2, foes = { { 0, -12 }, { 9, -17 }, { -7, -20 } }, aim = { 0, -12 }, press = { 1.2, 2.4 }, seconds = 7, still = 9,
		what = "sent on twice",
		want = function(r)
			return { { r.share[1] > 0.4 and r.share[1] < 1.35, "round the first" }, { r.share[2] > 0.3, "then the next" }, { r.share[3] > 0.3, "and the one after that" } }
		end,
		shots = { 0.9, 1.3, 1.9 }, words = { "The ring circles the foe it hits.", "Press: it goes on to the next.", "Round and round, cutting." },
		eye = { 15, 11, 3 }, look = { 1, 2, -13 },
	})

	-- ══ taps ══
	add({
		play = "taps", form = "rod", name = "Rod Tap", class = "healer", el = "holy", tier = 1, foes = { { 0, -12 }, { 8, -15 }, { -7, -17 } }, aim = { 0, -12 }, press = { 0.9, 1.8 }, seconds = 5, still = 9,
		what = "three taps, three foes",
		want = function(r)
			return { { r.share[1] > 1.2 and r.share[1] < 1.5, "the first is lit, and again by the third tap" }, { r.share[2] > 1.2 and r.share[3] > 1.2, "and so is each of the others" } }
		end,
		shots = { 0.3, 1.6, 2.42 }, words = { "Tap: light falls on one foe.", "Tap again: on the next. The light stays.", "The third tap lights all of them." },
		eye = { 15, 11, 5 }, look = { 0, 3, -12 },
	})
	add({
		play = "taps", form = "rod", name = "Rod Tap", class = "healer", el = "holy", tier = 1, foes = { { 0, -12 } }, aim = { 0, -12 }, press = { 0.9, 1.8 }, seconds = 5, still = 9,
		what = "three taps, one foe",
		want = function(r)
			return { { r.share[1] > 2.5 and r.share[1] < 3.6, "one foe takes each of them" } }
		end,
	})

	-- ══ kneel ══
	add({
		play = "kneel", form = "decree", name = "Royal Decree", class = "healer", el = "holy", tier = 2, slot = "E", foes = { { 0, -14 }, { 7, -17 }, { -6, -18 } }, press = { 0.6, 1.1 }, seconds = 5, still = 9,
		aim = function(t)
			return if t < 0.5 then { 0, -14 } elseif t < 1 then { 7, -17 } else { -6, -18 }
		end,
		what = "three of them",
		want = function(r)
			return { { r.low[1] < -0.8, "they go down on their knees", r.low[1] }, { r.share[1] > 0.9 and r.share[1] < 1.35, "all of it for each" }, { r.share[3] > 0.9, "for the last one too" }, { math.abs(r.up[1]) < 0.5, "and up again after", r.up[1] } }
		end,
		shots = { 0.3, 1.35, 2 }, words = { "Point at a foe: it kneels.", "Then the next, and one more.", "The great sceptre comes down on them." },
		eye = { 17, 11, 4 }, look = { 0, 4, -13 },
	})

	-- ══ turnover ══
	add({
		play = "turnover", form = "glass", name = "Falling Sand", class = "mage", el = "earth", tier = 3, foes = { { 0, -18 }, { 3, -20 }, { -3, -16 } }, aim = { 0, -18 }, press = { 2.35 }, seconds = 6, still = 9,
		what = "turned late",
		want = function(r)
			return { { r.low[1] < -1, "it buries their legs", r.low[1] }, { r.share[1] > 1 and r.share[1] < 1.35, "turned late it is worth all of it" }, { math.abs(r.up[1]) < 0.5, "and they stand again after", r.up[1] } }
		end,
		shots = { 0.6, 2.1, 2.82 }, words = { "A great glass stands over them.", "The sand buries their legs.", "Turned: all of it falls at once." },
		eye = { 21, 12, 3 }, look = { 0, 6, -17 },
	})
	add({
		play = "turnover", form = "glass", name = "Falling Sand", class = "mage", el = "earth", tier = 3, foes = { { 0, -18 } }, aim = { 0, -18 }, press = { 0.3 }, seconds = 5, still = 9,
		what = "turned at once",
		want = function(r)
			return { { r.share[1] > 0.4 and r.share[1] < 0.8, "too soon there is little in it" } }
		end,
	})

	-- ══ the great ones (Hunter/PlaysMagic6) ══
	add({
		play = "encore", form = "book", name = "Closing Chapter", class = "mage", el = "mana", tier = 5, slot = "G", foes = { { 0, -30 }, { 9, -36 }, { -10, -27 }, { 3, -42 } }, aim = { 0, -32 }, seconds = 8, still = 9,
		what = "three empty pages",
		want = function(r)
			return { { r.share[1] > 1 and r.share[1] < 1.35, "three pages and the slam" }, { r.share[4] > 0.6, "and it is wide" } }
		end,
		shots = { 0.75, 1.02, 4.1 }, words = { "A great book opens over them.", "An empty page: three beams.", "Then it slams shut on all of them." },
		eye = { 30, 17, 12 }, look = { 0, 8, -26 },
	})
	add({
		play = "prism", form = "fan", name = "Spectrum", class = "mage", el = "holy", tier = 5, slot = "G", foes = { { 0, -26 }, { 14, -28 }, { -15, -24 }, { 2, -44 } }, aim = { 0, -30 }, seconds = 6, still = 9,
		what = "held to the end",
		want = function(r)
			return { { r.share[1] > 1 and r.share[1] < 1.35, "held, it is worth all of it" }, { r.share[2] > 0.05 and r.share[2] < 0.6, "at the side they are only brushed" } }
		end,
		shots = { 0.5, 2, 3.6 }, words = { "Seven beams, wide as a fan.", "Hold: they close on one point.", "Let go: one white flash, and a rainbow stands where it went." },
		eye = { 22, 21, 14 }, look = { 0, 1, -18 },
	})
	add({
		play = "prism", form = "fan", name = "Spectrum", class = "mage", el = "holy", tier = 5, slot = "G", foes = { { 0, -26 } }, aim = { 0, -30 }, up = 0.3, seconds = 5, still = 9,
		what = "let go at once",
		want = function(r)
			return { { r.share[1] > 0.4 and r.share[1] < 0.7, "a flash, and not much more" } }
		end,
	})
	add({
		play = "cyclone", form = "drag", name = "Tempest", class = "mage", el = "wind", tier = 6, slot = "G", foes = { { 0, -14 }, { 7, -20 }, { -6, -24 }, { 12, -30 }, { 2, -34 } }, press = { 3.2 }, seconds = 7,
		aim = function(t)
			return if t < 2.6 then { math.sin(t * 2) * 8, -14 - t * 8 } else { 24, -34 }
		end,
		what = "steered through a crowd",
		want = function(r)
			return { { r.top[1] > 3, "they go round in it", r.top[1] }, { r.at[1].X - 3000 > 14, "and are hurled where you aim", r.at[1].X - 3000 }, { r.share[1] > 0.7 and r.share[1] < 1.35, "it hurts all the way" }, { math.abs(r.up[1]) < 1, "and they are down again", r.up[1] } }
		end,
		shots = { 0.7, 2.4, 3.86 }, words = { "A cyclone goes where you look.", "It takes up everyone it meets.", "Press: it hurls them where you aim." },
		eye = { 34, 20, 14 }, look = { 5, 7, -24 },
	})
	add({
		play = "swallow", form = "point", name = "Singularity", class = "mage", el = "void", tier = 6, slot = "G", foes = { { 0, -26 }, { 10, -32 }, { -12, -24 }, { 3, -40 }, { -6, -36 } }, aim = { 0, -28 }, hit = 0.4, seconds = 8,
		what = "fed with your blows",
		want = function(r)
			return { { r.share[1] > 1 and r.share[1] < 1.36, "fed, it is worth all of it" }, { r.share[4] > 0.9, "for each of them" }, { math.abs(r.up[1]) < 1, "and they are down again", r.up[1] } }
		end,
		shots = { 0.8, 3.9, 4.86 }, words = { "A point of nothing pulls them in.", "Every blow you land feeds it.", "It lets go of all of it at once." },
		eye = { 27, 17, -2 }, look = { 0, 5, -28 },
	})
	add({
		play = "swallow", form = "point", name = "Singularity", class = "mage", el = "void", tier = 6, slot = "G", foes = { { 0, -26 }, { 10, -32 } }, aim = { 0, -28 }, seconds = 8,
		what = "left alone",
		want = function(r)
			return { { r.share[1] > 0.6 and r.share[1] < 0.95, "alone it does a good part" } }
		end,
	})
	add({
		play = "toll", form = "bell", name = "Tolling Bell", class = "mage", el = "sound", tier = 5, slot = "G", foes = { { 0, -28 }, { 9, -33 }, { -10, -25 }, { 4, -40 } }, aim = { 0, -28 }, press = { 0.85, 1.8, 2.75, 3.7 }, seconds = 7, still = 9,
		what = "four in time",
		want = function(r)
			return { { r.share[1] > 1.1 and r.share[1] < 1.4, "in time it is worth all of it" } }
		end,
		shots = { 0.6, 0.98, 3.84 }, words = { "A giant bell swings over them.", "In time with it, it tolls far louder.", "Four times. The last is the greatest." },
		eye = { 31, 16, 2 }, look = { 0, 9, -27 },
	})
	add({
		play = "toll", form = "bell", name = "Tolling Bell", class = "mage", el = "sound", tier = 5, slot = "G", foes = { { 0, -28 } }, aim = { 0, -28 }, press = { 0.45, 1.35 }, seconds = 7, still = 9,
		what = "out of time",
		want = function(r)
			return { { r.share[1] > 0.6 and r.share[1] < 0.8, "out of time it only tolls" } }
		end,
	})
	add({
		play = "orbits", form = "orrery", name = "The Orrery", class = "mage", el = "mana", tier = 6, slot = "G", foes = { { 0, -14 }, { 10, 9 }, { -3, -34 } }, aim = { 0, -30 }, seconds = 9, still = 9,
		what = "let be",
		want = function(r)
			return { { r.share[1] > 0.8 and r.share[1] < 1.35, "in the line and in the circle" }, { r.share[3] > 0.6, "far off, in the line" }, { r.share[2] < 0.4, "behind you only the stars" } }
		end,
		shots = { 0.8, 1.7, 2.12 }, words = { "Three stars circle you, and burn what they touch.", "They come together.", "In one line they fire where you look." },
		eye = { 27, 22, 22 }, look = { 0, 1, -8 },
	})
	add({
		play = "arcway", form = "vault", name = "Thunder Vault", class = "mage", el = "lightning", tier = 6, slot = "G", foes = { { 0, -24 }, { 11, -30 }, { -12, -27 }, { 5, -40 }, { -8, -42 } }, aim = { 0, -24 }, press = { 2.4 }, seconds = 7, still = 9,
		what = "eight leaps over five",
		want = function(r)
			return { { r.share[1] > 0.7 and r.share[1] < 1.35, "leaps and roof" }, { r.share[5] > 0.7, "for each of them" } }
		end,
		shots = { 0.75, 2.1, 2.72 }, words = { "Lightning leaps from foe to foe. A pillar stays.", "Arches join them: a roof.", "Press: the whole roof comes down." },
		eye = { 34, 20, 2 }, look = { 0, 7, -30 },
	})
	add({
		play = "sunrise", form = "dawn", name = "Red Dawn", class = "mage", el = "fire", tier = 5, slot = "G", foes = { { 0, -24 }, { 14, -32 }, { -14, -20 }, { 4, -44 } }, aim = { 0, -40 }, seconds = 8, still = 9,
		what = "waited till noon",
		want = function(r)
			return { { r.share[1] > 0.95 and r.share[1] < 1.35, "at noon it is worth all of it" }, { r.share[3] > 0.9, "and as wide as the field" } }
		end,
		shots = { 0.9, 2.9, 4.6 }, words = { "The sun comes up. Its light sets them alight.", "The higher it climbs, the hotter.", "Noon: all that burn burst." },
		eye = { 21, 14, 24 }, look = { 0, 8, -34 },
	})
	add({
		play = "sunrise", form = "dawn", name = "Red Dawn", class = "mage", el = "fire", tier = 5, slot = "G", foes = { { 0, -24 } }, aim = { 0, -40 }, press = { 1 }, seconds = 6, still = 9,
		what = "noon far too soon",
		want = function(r)
			return { { r.share[1] > 0.5 and r.share[1] < 0.95, "early it does less" } }
		end,
	})
	add({
		play = "flights", form = "arrows", name = "Thousand Arrows", class = "ranger", el = "physical", tier = 5, slot = "G", foes = { { 0, -34 }, { 10, -40 }, { -11, -30 }, { 3, -48 } }, aim = { 0, -36 }, press = { 0.3, 0.6, 0.9, 1.2, 1.5, 1.8, 2.1 }, seconds = 8, still = 9,
		what = "eight flights",
		want = function(r)
			return { { r.share[1] > 1.05 and r.share[1] < 1.35, "eight flights are worth all of it" }, { r.share[4] > 1, "for all of them" } }
		end,
		shots = { 1.66, 2.75, 3.7 }, words = { "Every press sends up one more flight.", "They hang over the whole field.", "Then all of them come down." },
		eye = { 27, 17, 12 }, look = { 0, 11, -26 },
	})
	add({
		play = "flights", form = "arrows", name = "Thousand Arrows", class = "ranger", el = "physical", tier = 5, slot = "G", foes = { { 0, -34 } }, aim = { 0, -36 }, seconds = 8, still = 9,
		what = "never pressed",
		want = function(r)
			return { { r.share[1] > 0.6 and r.share[1] < 0.95, "a few flights go by themselves" } }
		end,
	})
	add({
		play = "overcast", form = "skies", name = "The Sky Falls", class = "mage", el = "lightning", tier = 5, slot = "G", foes = { { 0, -24 }, { 12, -30 }, { -13, -22 }, { 3, -40 } }, aim = { 0, -26 }, hit = 0.4, press = { 4.2 }, seconds = 7, still = 9,
		what = "loaded with your blows",
		want = function(r)
			return { { r.share[1] > 1.1 and r.share[1] < 1.36, "loaded it is worth all of it" }, { r.share[4] > 0.8, "and it falls on all of them" } }
		end,
		shots = { 0.9, 3.72, 4.62 }, words = { "The clouds go black.", "Every blow loads them, and calls one bolt.", "Press: all of its lightning at once." },
		eye = { 4, 7, 15 }, look = { 0, 8, -24 },
	})
	add({
		play = "windwall", form = "front", name = "Endless Gale", class = "ranger", el = "wind", tier = 5, slot = "G", foes = { { 0, -12 }, { 16, -20 }, { -18, -16 }, { 6, -30 } }, aim = { 0, -60 }, seconds = 7,
		walk = function(t)
			return { 0, -22 * math.clamp(t - 0.3, 0, 2) }
		end,
		what = "you run in it",
		want = function(r)
			return { { r.at[1].Z - 3000 < -45, "they are swept to the far end", r.at[1].Z - 3000 }, { r.share[1] > 0.8 and r.share[1] < 1.35, "it hurts all the way" }, { r.share[2] > 0.8 and r.share[3] > 0.8, "as wide as a street" }, { math.abs(r.up[1]) < 1, "and they are down again", r.up[1] } }
		end,
		shots = { 0.75, 1.7, 3.6 }, words = { "A wall of wind comes from behind you.", "It sweeps them off. You run in it.", "At the far end it breaks." },
		eye = { 44, 22, 14 }, look = { 0, 4, -40 },
	})
end
