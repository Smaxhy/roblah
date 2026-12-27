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
end
