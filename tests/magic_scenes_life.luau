--[[
	THE SCENES of what mends, sings, calls and guards (Hunter/PlaysMagic4 and on): tests/magic_scenes adds
	them to its own. The words of a scene are explained there.
]]
return function(add: (any) -> (), between: ({ number }, { number }, number) -> { number })
	-- ══ poise ══
	add({
		play = "poise", form = "wrap", name = "First Aid", class = "healer", el = "life", tier = 1, foes = { { 0, -6 }, { 5, -5 } }, seconds = 3,
		what = "standing still to the end",
		want = function(r)
			return { { r.me > 8 and r.me < 18, "four turns mend you", r.me }, { r.share[1] > 0.8 and r.share[1] < 1.2, "and the last one snaps at whoever is close" } }
		end,
		shots = { 0.55, 1.35, 1.8 }, words = { "Stand still: a bandage winds round you.", "Each turn mends more than the one before.", "The last one snaps, and foes fly off." },
		eye = { 9, 7, 9 }, look = { 0, 2, -1 },
	})
	add({
		play = "poise", form = "wrap", name = "First Aid", class = "healer", el = "life", tier = 1, foes = { { 0, -16 } }, friend = { -4, -2 }, aim = { -4, -2 }, seconds = 3,
		what = "for a friend, then walking off",
		walk = function(t)
			return { 0, if t < 1 then 0 else math.min(14, (t - 1) * 14) }
		end,
		want = function(r)
			return { { r.friend > 2 and r.friend < 8, "two turns, then it tears", r.friend }, { r.me < 0.1, "all of it is theirs" } }
		end,
	})
	-- ══ windrun ══
	add({
		play = "windrun", form = "pass", name = "Helping Wind", class = "healer", el = "wind", tier = 2, slot = "E", foes = { { 5, -14 }, { -3, -34 } }, friend = { -4, -22 }, aim = { 0, -80 }, press = { 2.2 }, seconds = 6,
		walk = function(t)
			return if t < 2.2 then { 0, -t * 12 } else nil
		end,
		what = "past a foe, a friend, and a leap",
		want = function(r)
			return { { r.share[1] > 0.2, "who you pass is spun aside" }, { r.share[2] > 0.3, "the leap goes through the next" }, { r.friend > 3 and r.me > 1, "a friend you pass mends, and so do you" }, { r.here[2] < -40, "and it takes you far", r.here[2] } }
		end,
		shots = { 0.6, 1.75, 2.3 }, words = { "You run like the wind.", "Whoever you pass runs with you, and mends.", "Press: one long leap." },
		eye = { 22, 13, -6 }, look = { -1, 2, -18 },
	})
	-- ══ lifeline ══
	add({
		play = "lifeline", form = "chain", name = "Mending Line", class = "healer", el = "life", tier = 2, slot = "R", foes = { { 1, -20 }, { 9, -26 } }, friend = { -5, -11 }, aim = { -5, -11 }, up = 2.5, seconds = 4,
		what = "on a friend, and it runs on",
		want = function(r)
			return { { r.friend > 8 and r.friend < 20, "they mend as long as you hold it", r.friend }, { r.share[1] > 0.4 and r.share[2] > 0.3, "it runs on to the foes behind" }, { r.me > 0.5, "and what it takes from them comes to you" } }
		end,
		shots = { 0.45, 1.5, 2.55 }, words = { "Hold a line of light on a friend.", "Keep it there: it runs on, and on.", "Friends on it mend, foes burn. Let go: it snaps." },
		eye = { 15, 12, 10 }, look = { 0, 2.5, -13 },
	})
	add({
		play = "lifeline", form = "chain", name = "Mending Line", class = "healer", el = "life", tier = 2, slot = "R", foes = {}, aim = { 0, -20 }, up = 2.5, seconds = 4,
		what = "with nobody there",
		want = function(r)
			return { { r.me > 5, "it winds round you", r.me } }
		end,
	})
	-- ══ pace ══
	add({
		play = "pace", form = "breath", name = "Clear Mind", class = "healer", el = "holy", tier = 2, slot = "T", foes = { { 0, -10 }, { 7, -7 } }, friend = { -5, -4 }, press = { 0.95, 1.9, 2.85 }, seconds = 4,
		what = "in time with all three",
		want = function(r)
			return { { r.friend > 12 and r.friend < 23, "three deep breaths mend you all", r.friend }, { r.share[1] > 0.9 and r.share[1] < 1.2, "and roll over whoever is near" } }
		end,
		shots = { 0.4, 1.05, 3.0 }, words = { "Three rings close on you.", "Press as each one shuts: a deep breath.", "In time with all three, your heads are clear." },
		eye = { 15, 14, 15 }, look = { 0, 1, -2 },
	})
	add({
		play = "pace", form = "breath", name = "Clear Mind", class = "healer", el = "holy", tier = 2, slot = "T", foes = { { 0, -10 } }, friend = { -5, -4 }, press = { 0.4, 1.3 }, seconds = 4,
		what = "too soon, too soon, not at all",
		want = function(r)
			return { { r.friend > 5 and r.friend < 10, "half as much", r.friend }, { r.share[1] > 0.4 and r.share[1] < 0.6, "and half the wave" } }
		end,
	})
	-- ══ dome ══
	add({
		play = "dome", form = "keepout", name = "Barrier", class = "healer", el = "holy", tier = 3, slot = "T", foes = { { 0, -7 }, { 8, -3 }, { -20, -20 } }, friend = { -5, 3 }, press = { 3 }, seconds = 5,
		foeAt = function(i, t)
			-- (the third walks up to it, twice)
			return if i == 3 and ((t > 0.8 and t < 1) or (t > 2 and t < 2.2)) then { -9, -6 } else nil
		end,
		what = "out, out again, and a burst",
		want = function(r)
			local d = math.sqrt((r.at[1].X - 3000) ^ 2 + (r.at[1].Z - 3000) ^ 2)
			return { { r.share[1] > 0.7 and r.share[1] < 1.2, "they are thrown out, and the burst takes them", r.share[1] }, { d > 13, "nobody stays inside", d }, { r.share[3] > 0.2, "who comes back is thrown out again" }, { (r.friendGuard or 1) < 0.75, "whoever is inside is hurt less" } }
		end,
		shots = { 0.5, 1.02, 3.12 }, words = { "A bud of light shuts over you: out with them all.", "Who tries to come in is thrown back.", "Press: it opens, and they fly." },
		eye = { 22, 17, 24 }, look = { 0, 4, -2 },
	})
	-- ══ mercy ══
	add({
		play = "mercy", form = "seal", name = "Mercy Seal", class = "healer", el = "holy", tier = 4, slot = "E", foes = { { 0, -20 }, { 7, -26 }, { -8, -27 } }, friend = { -7, -4 }, aim = { 0, -20 }, press = { 4.3 }, seconds = 6,
		what = "it fights the others, then breaks",
		want = function(r)
			return { { r.share[2] + r.share[3] > 1 and r.share[2] + r.share[3] < 2.4, "it strikes the others for you", r.share[2] + r.share[3] }, { r.friend > 3, "each blow mends whoever is hurt most", r.friend }, { r.share[1] > 0.5 and r.share[1] < 1, "and the seal breaks" } }
		end,
		shots = { 0.4, 1.65, 4.4 }, words = { "A halo on a foe: it is yours for a while.", "It fights for you, and its blows mend.", "Press: the seal breaks." },
		eye = { 17, 12, -2 }, look = { 0, 3, -20 },
	})
	add({
		play = "mercy", form = "seal", name = "Mercy Seal", class = "healer", el = "holy", tier = 4, slot = "E", foes = { { 0, -14, big = true } }, aim = { 0, -14 }, struck = 1, press = { 3 }, seconds = 6,
		what = "on a boss",
		want = function(r)
			return { { r.share[1] > 0.6 and r.share[1] < 1, "a boss is only broken open", r.share[1] }, { r.me > 1, "what it does to you mends", r.me }, { (r.lost or 1) < 0.95, "and its blows are softer", r.lost } }
		end,
	})
	add({
		play = "mercy", form = "seal", name = "Mercy Seal", class = "healer", el = "holy", tier = 4, slot = "E", foes = { { 0, -14 } }, aim = { 0, -14 }, seconds = 6,
		what = "one alone",
		want = function(r)
			return { { r.me > 4, "it kneels, and gives you what it was", r.me }, { r.share[1] > 0.4 and r.share[1] < 1, "which costs it", r.share[1] } }
		end,
	})
	-- ══ rewind ══
	add({
		play = "rewind", form = "wounds", name = "Regeneration", class = "healer", el = "holy", tier = 4, slot = "R", foes = { { 0, -8 }, { 7, -9 } }, friend = { -6, -3 }, seconds = 5,
		what = "a friend is hurt, you are not",
		want = function(r)
			return { { r.friend > 15 and r.friend < 40, "what they lost flows back", r.friend }, { r.share[1] > 0.45 and r.share[1] < 0.8, "whoever is near is burnt", r.share[1] } }
		end,
	})
	add({
		play = "rewind", form = "wounds", name = "Regeneration", class = "healer", el = "holy", tier = 4, slot = "R", foes = { { 0, -8 }, { 7, -9 } }, friend = { -6, -3 }, press = { 1.5 }, seconds = 5,
		what = "all of it at once",
		want = function(r)
			return { { r.friend > 15 and r.friend < 40, "all of it, sooner", r.friend }, { r.share[1] > 0.6 and r.share[1] < 1.1, "and a burst", r.share[1] } }
		end,
		shots = { 0.45, 1.2, 1.7 }, words = { "A clock runs back under you.", "What you lost of late flows back in.", "Press: all of it at once." },
		eye = { 13, 13, 11 }, look = { -1, 1, -3 },
	})
	-- ══ harvest ══
	add({
		play = "harvest", form = "burst", name = "Radiant Burst", class = "healer", el = "holy", tier = 2, slot = "R", foes = { { 0, -9 }, { 9, -6 }, { -9, -7 } }, friend = { -4, 4 }, press = { 2.6 }, seconds = 5,
		walk = function(t)
			return if t < 0.8 then { 0, 0 } else { math.min(9, (t - 0.8) * 9), -math.min(5.5, (t - 0.8) * 5.5) }
		end,
		what = "through one, then the rest called",
		want = function(r)
			return { { r.share[1] > 0.8 and r.share[1] < 1.2, "the sparks cut their way to you", r.share[1] }, { r.me > 8, "each of them mends", r.me } }
		end,
		shots = { 0.7, 1.75, 2.8 }, words = { "Each foe the light hits leaves a spark.", "Walk through one: it mends you, or a friend.", "Press: the rest fly to you." },
		eye = { 15, 13, 15 }, look = { 1, 2, -4 },
	})
	-- ══ bed ══
	add({
		play = "bed", form = "again", name = "Bloom Burst", class = "healer", el = "life", tier = 4, foes = { { 1, -15 }, { 5, -18 }, { -18, -8 } }, friend = { -14, -5 }, press = { 1.3 }, seconds = 4,
		aim = function(t)
			return if t < 1 then { 0, -15 } else { -16, -6 }
		end,
		what = "one, then another",
		want = function(r)
			return { { r.share[1] > 0.8 and r.share[1] < 1.2, "the first bed bursts again with the second", r.share[1] }, { r.share[3] > 0.5 and r.share[3] < 0.8, "the second takes its own" }, { r.friend > 3, "and whoever stands in it mends", r.friend } }
		end,
		shots = { 0.35, 1.1, 1.62 }, words = { "Flowers burst out where you aim.", "They stay there as a bed.", "The next one sets off every bed you have." },
		eye = { 12, 16, 11 }, look = { -6, 1, -10 },
	})
	-- ══ grove ══
	add({
		play = "grove", form = "road", name = "Grove Road", class = "healer", el = "life", tier = 5, slot = "E", foes = { { 0, -12 }, { 2, -22 }, { 3, -34 } }, friend = { -3, -8 }, press = { 2.6 }, seconds = 8,
		walk = function(t)
			return if t > 0.7 and t < 2.6 then { 0, -34 + (t - 0.7) * 12 } else nil
		end,
		what = "along it, back on it, and it blooms",
		want = function(r)
			return { { r.share[1] > 0.8 and r.share[1] < 1.35, "it runs through them, and blooms under them", r.share[1] }, { r.me > 5, "each few steps on it mend you", r.me }, { r.friend > 4, "and whoever stands on it", r.friend } }
		end,
		shots = { 0.22, 1.6, 2.8 }, words = { "A road of flowers takes you along.", "Friends on it run, and mend with each step.", "Press: the whole road blooms." },
		eye = { 24, 16, 4 }, look = { 0, 2, -17 },
	})
	-- ══ season ══
	add({
		play = "season", form = "year", name = "Spring Comes Again", class = "healer", el = "life", tier = 4, slot = "G", foes = { { 0, -14 }, { 12, -20 }, { -16, -24 }, { 20, 8 } }, friend = { -8, -4 }, seconds = 11,
		what = "left alone",
		want = function(r)
			return { { r.share[1] > 0.9 and r.share[1] < 1.35, "winter, thaw and spring each take their part", r.share[1] }, { r.friend > 30, "and everybody mends", r.friend } }
		end,
		shots = { 1.2, 2.15, 4.5 }, words = { "Winter falls: they stand frozen.", "The thaw washes them away.", "Spring: all of you mend, the fallen get up." },
		eye = { 34, 30, 40 }, look = { 0, 3, -8 },
	})
	add({
		play = "season", form = "year", name = "Spring Comes Again", class = "healer", el = "life", tier = 4, slot = "G", foes = { { 0, -14 }, { 12, -20 } }, friend = { -8, -4 }, press = { 1.3, 1.9 }, seconds = 9,
		what = "hurried on",
		want = function(r)
			return { { r.share[1] > 0.9 and r.share[1] < 1.35, "the same, sooner", r.share[1] }, { r.friend > 30, "and everybody mends", r.friend } }
		end,
	})
	-- ══ bud ══
	add({
		play = "bud", form = "world", name = "The World in Bloom", class = "healer", el = "life", tier = 5, slot = "G", foes = { { 0, -30 }, { 9, -38 }, { -14, -26 }, { 12, -20 } }, friend = { -7, -5 }, aim = { 0, -30 }, hit = 0.35, press = { 4.6 }, seconds = 9,
		what = "fed, then opened",
		want = function(r)
			return { { r.share[2] > 0.9 and r.share[2] < 1.35, "it drinks from them, then opens over them", r.share[2] }, { r.friend > 25, "and all of you mend", r.friend } }
		end,
		shots = { 1.2, 4.2, 5.2 }, words = { "A bud as tall as a house holds them all.", "Every blow you land there fills it.", "Press: it opens." },
		eye = { 38, 27, 30 }, look = { 0, 9, -24 },
	})
	add({
		play = "bud", form = "world", name = "The World in Bloom", class = "healer", el = "life", tier = 5, slot = "G", foes = { { 0, -30 } }, aim = { 0, -30 }, seconds = 10,
		what = "left alone",
		want = function(r)
			return { { r.share[1] > 0.6 and r.share[1] < 1.1, "it opens by itself, smaller", r.share[1] }, { r.me > 15, "and mends you", r.me } }
		end,
	})
	-- ══ forest ══
	add({
		play = "forest", form = "wake", name = "The Forest Wakes", class = "healer", el = "life", tier = 6, slot = "G", foes = { { 0, -24 }, { 6, -30 }, { -18, -22 }, { 16, -8 } }, friend = { -9, -8 }, press = { 1.3, 2 }, seconds = 12,
		aim = function(t)
			return if t < 1 then { -20, -14 } elseif t < 1.7 then { 20, -16 } else { 0, -42 }
		end,
		what = "three trees round them",
		want = function(r)
			return { { r.share[1] > 0.5 and r.share[1] < 1.35, "whoever is between them is taken", r.share[1] }, { r.friend > 25, "and friends by them mend for a while", r.friend } }
		end,
		shots = { 1.2, 2.3, 3.4 }, words = { "A great tree stands up where you aim.", "Press: another, and a third.", "The ground between them wakes." },
		eye = { 46, 36, 40 }, look = { 0, 8, -20 },
	})
	-- ══ gale ══
	add({
		play = "gale", form = "breath", name = "Breath of Spring", class = "healer", el = "life", tier = 6, slot = "G", foes = { { 0, -18 }, { 16, -24 }, { -22, 6 } }, friend = { -8, -4 }, press = { 2.2 }, seconds = 10,
		what = "held long, then let out",
		want = function(r)
			return { { r.share[1] > 0.8 and r.share[1] < 1.35, "the longer held, the harder", r.share[1] }, { r.friend > 45, "and it mends whoever it goes over", r.friend } }
		end,
		shots = { 1.1, 2.1, 2.75 }, words = { "You breathe in: all of it leans toward you.", "Hold it as long as you dare.", "Press: a gale of petals over the field." },
		eye = { 36, 26, 38 }, look = { 0, 4, -6 },
	})
	add({
		play = "gale", form = "breath", name = "Breath of Spring", class = "healer", el = "life", tier = 6, slot = "G", foes = { { 0, -18 }, { 16, -24 } }, friend = { -8, -4 }, press = { 1.3 }, seconds = 9,
		what = "let out at once",
		want = function(r)
			return { { r.share[1] > 0.5 and r.share[1] < 0.95, "let out early it is weaker", r.share[1] } }
		end,
	})
	-- ══ second ══
	add({
		play = "second", form = "chance", name = "Second Chance", class = "healer", el = "life", tier = 4, slot = "G", foes = { { 0, -9 }, { 6, -12 }, { 26, -30 } }, friend = { -7, -3 }, press = { 4 }, seconds = 10,
		walk = function(t)
			return if t > 1 and t < 4 then { math.min(24, (t - 1) * 12), -math.min(26, (t - 1) * 13) } else nil
		end,
		what = "far off, and back",
		want = function(r)
			return { { math.abs(r.here[1]) < 3 and math.abs(r.here[2]) < 3, "you are back where you stood", r.here[1] }, { r.share[1] > 0.7 and r.share[1] < 1.35, "and whoever stands there is thrown off", r.share[1] }, { r.friend > 20, "all of you mend", r.friend } }
		end,
		shots = { 1.1, 3.6, 4.25 }, words = { "Each of you leaves a light.", "Go as far as you like: it waits.", "Press, or fall: you are back at it." },
		eye = { 24, 20, 26 }, look = { 5, 2, -9 },
	})
	add({
		play = "second", form = "chance", name = "Second Chance", class = "healer", el = "life", tier = 4, slot = "G", foes = { { 0, -9 } }, friend = { -7, -3 }, seconds = 11,
		what = "never needed",
		want = function(r)
			return { { r.friend > 15, "the light goes to them", r.friend } }
		end,
	})
	-- ══ chalice ══
	add({
		play = "chalice", form = "font", name = "Second Life", class = "healer", el = "life", tier = 5, slot = "G", foes = { { 0, -11 }, { 8, -16 }, { -14, -12 } }, friend = { -7, 4 }, hit = 0.35, press = { 4.4 }, seconds = 9,
		what = "filled, then poured",
		want = function(r)
			return { { r.share[2] > 0.7 and r.share[2] < 1.35, "it burns them as it comes down", r.share[2] }, { r.friend > 40, "and it mends you all", r.friend } }
		end,
		shots = { 1.2, 4, 5.05 }, words = { "A cup of light hangs over you.", "Every blow you land fills it.", "Press: it pours out over all of you." },
		eye = { 36, 24, 40 }, look = { 0, 12, -4 },
	})
	-- ══ lull ══
	add({
		play = "lull", form = "song", name = "Lullaby", class = "healer", el = "sound", tier = 4, slot = "R", foes = { { 0, -11 }, { 7, -15 }, { -6, -17 } }, friend = { -4, -7 }, aim = { 0, -14 }, up = 2.6, hit = 3.05, seconds = 8,
		what = "sung to sleep, one of them struck",
		want = function(r)
			return { { r.share[1] > 0.75 and r.share[1] < 1.3, "a blow on a sleeper lands far harder", r.share[1] }, { r.share[2] > 0.4 and r.share[2] < 0.9 and r.share[2] < r.share[1], "the others sleep on, and wake by themselves", r.share[2] }, { r.friend > 3, "who listens mends", r.friend } }
		end,
		shots = { 0.9, 2.3, 3.2 }, words = { "Hold it, and sing to all ahead of you.", "They grow drowsy, and sleep.", "Your blow lands far harder, and wakes only that one." },
		eye = { 15, 11, 9 }, look = { 0, 3, -9 },
	})
	-- ══ pace, round ══
	add({
		play = "pace", form = "round", name = "Keeper's Canon", class = "healer", el = "sound", tier = 4, foes = { { 0, -16 }, { 3, -19 } }, friend = { -5, -3 }, aim = { 1, -17 }, press = { 0.5, 1, 1.5, 2, 2.5, 3 }, seconds = 5,
		what = "every beat",
		want = function(r)
			return { { r.share[1] > 1 and r.share[1] < 1.35, "two voices on every beat", r.share[1] }, { r.friend + r.me > 6, "and each mends whoever is hurt most", r.friend + r.me } }
		end,
		shots = { 0.3, 1.18, 2.7 }, words = { "Six notes, one to each beat.", "Press as the ring shuts: a second voice joins.", "Each voice strikes, and mends a friend." },
		eye = { 14, 10, 9 }, look = { 0, 2, -8 },
	})
	add({
		play = "pace", form = "round", name = "Keeper's Canon", class = "healer", el = "sound", tier = 4, foes = { { 0, -16 } }, aim = { 0, -16 }, seconds = 5,
		what = "listening to it",
		want = function(r)
			return { { r.share[1] > 0.5 and r.share[1] < 0.75, "six notes in one voice", r.share[1] } }
		end,
	})
	-- ══ note ══
	add({
		play = "note", form = "carry", name = "Resonance", class = "healer", el = "sound", tier = 4, slot = "R", foes = { { 0, -14 }, { 9, -18 }, { -4, -24 } }, friend = { -5, -2 }, aim = { 0, -14 }, press = { 2.2 }, seconds = 5,
		what = "from foe to foe, then all",
		want = function(r)
			return { { r.share[1] > 0.4 and r.share[2] > 0.4 and r.share[3] > 0.4, "it goes to each of them" }, { r.share[1] + r.share[2] + r.share[3] > 1.9 and r.share[1] + r.share[2] + r.share[3] < 3.4, "and all of them ring", r.share[1] + r.share[2] + r.share[3] } }
		end,
		shots = { 0.28, 1.6, 2.35 }, words = { "A note jumps from foe to foe, louder each time.", "Whoever it touched keeps humming.", "Press: all of them ring at once." },
		eye = { 16, 12, 8 }, look = { 1, 2, -13 },
	})
	add({
		play = "note", form = "carry", name = "Resonance", class = "healer", el = "sound", tier = 4, slot = "R", foes = { { 0, -14 } }, aim = { 0, -14 }, seconds = 7,
		what = "one alone, and nobody presses",
		want = function(r)
			return { { r.share[1] > 0.7 and r.share[1] < 1.2, "it goes to and fro", r.share[1] }, { r.me > 3, "and mends you as it comes back", r.me } }
		end,
	})
	add({
		play = "note", form = "glass", name = "Shatter Note", class = "healer", el = "sound", tier = 5, slot = "R", foes = { { 0, -10 }, { 6, -14 }, { -6, -13 } }, aim = { 0, -12 }, up = 1.05, seconds = 3,
		what = "let go as the rings meet",
		want = function(r)
			return { { r.share[1] > 1.1 and r.share[1] < 1.35, "it all shatters", r.share[1] } }
		end,
		shots = { 0.5, 1.02, 1.2 }, words = { "Hold it: glass grows round every foe ahead.", "Wait until the two rings meet.", "Let go: it shatters." },
		eye = { 13, 9, 8 }, look = { 0, 2.5, -9 },
	})
	add({
		play = "note", form = "glass", name = "Shatter Note", class = "healer", el = "sound", tier = 5, slot = "R", foes = { { 0, -10 } }, aim = { 0, -12 }, up = 0.4, seconds = 3,
		what = "let go too soon",
		want = function(r)
			return { { r.share[1] > 0.4 and r.share[1] < 0.6, "it only cracks", r.share[1] } }
		end,
	})
	add({
		play = "note", form = "answer", name = "Chorus Call", class = "healer", el = "sound", tier = 5, foes = { { 0, -9 }, { 2, -17 }, { -1, -25 } }, friend = { -4, 2 }, seconds = 3,
		what = "three in a row",
		want = function(r)
			return { { r.share[1] > 1 and r.share[1] < 1.35, "whoever stands between takes the answers too", r.share[1] }, { r.share[3] > 0.7 and r.share[3] < 1, "the last one only its own", r.share[3] }, { r.friend > 5, "each answer mends you and yours", r.friend } }
		end,
		shots = { 0.2, 0.72, 0.95 }, words = { "You call out.", "Each foe it reached answers.", "Its line runs to you, through all between." },
		eye = { 17, 12, 6 }, look = { 0, 2, -11 },
	})
	add({
		play = "note", form = "ride", name = "Echoing Round", class = "healer", el = "sound", tier = 6, slot = "E", foes = { { 0, -16 }, { -15, -26 }, { -3, -21 } }, friend = { -17, -6 }, press = { 0.9, 1.8 }, seconds = 7,
		aim = function(t)
			return if t < 0.5 then { 0, -14 } elseif t < 1.4 then { -14, -24 } else { -14, -6 }
		end,
		what = "three leaps",
		want = function(r)
			return { { r.share[1] > 0.45 and r.share[1] < 1.35, "you land on them, and it rings again behind you", r.share[1] }, { r.here[1] < -8, "and you are far off", r.here[1] }, { r.friend > 2, "a friend where you land mends", r.friend } }
		end,
		shots = { 0.12, 1.3, 2.15 }, words = { "You leap on a note.", "It stays where you landed.", "With each leap, all of them ring again." },
		eye = { 16, 18, 10 }, look = { -7, 1, -15 },
	})
	-- ══ street ══
	add({
		play = "street", form = "ring", name = "The Ringing Street", class = "healer", el = "sound", tier = 6, slot = "R", foes = { { 0, -12 }, { 5, -15 } }, friend = { -8, -4 }, seconds = 10,
		walk = function(t)
			local a = t * 1.25
			return if t < 8 then { math.sin(a) * 9, -10 + math.cos(a) * 9 } else nil
		end,
		what = "round and round them",
		want = function(r)
			return { { r.share[1] > 0.8 and r.share[1] < 1.35, "every step rings, every fourth all of them", r.share[1] }, { r.me > 5, "and mends", r.me } }
		end,
		shots = { 1.2, 1.75, 2.05 }, words = { "Each step leaves a key, and it rings.", "Three of them wait behind you.", "The fourth rings them all." },
		eye = { 22, 17, 14 }, look = { 2, 1, -7 },
	})
	add({
		play = "street", form = "ring", name = "The Ringing Street", class = "healer", el = "sound", tier = 6, slot = "R", foes = { { 0, -6 } }, seconds = 10,
		what = "standing still",
		want = function(r)
			return { { r.share[1] > 0.4 and r.share[1] < 0.7, "less, but it rings", r.share[1] } }
		end,
	})
	-- ══ peal ══
	add({
		play = "peal", form = "hymn", name = "Hymn of Return", class = "healer", el = "sound", tier = 6, slot = "G", foes = { { 0, -13 }, { 14, -20 }, { -20, -14 } }, friend = { -7, -2 }, hit = 0.4, seconds = 9,
		what = "struck full",
		want = function(r)
			return { { r.share[2] > 1 and r.share[2] < 1.35, "your blows ring again in the last stroke", r.share[2] }, { r.friend > 25, "and all you lost comes back", r.friend } }
		end,
		shots = { 1.0, 2.35, 3.65 }, words = { "A bell as big as a house swings over you.", "Each stroke brings back more of what you lost.", "The last one brings it all, and rings your blows again." },
		eye = { 40, 24, 44 }, look = { 0, 14, -6 },
	})
	add({
		play = "peal", form = "hymn", name = "Hymn of Return", class = "healer", el = "sound", tier = 6, slot = "G", foes = { { 0, -13 } }, seconds = 9,
		what = "left alone",
		want = function(r)
			return { { r.share[1] > 0.7 and r.share[1] < 1, "three strokes", r.share[1] }, { r.me > 20, "and it mends you", r.me } }
		end,
	})
	-- ══ squire ══
	add({
		play = "squire", form = "knight", name = "Knight Call", class = "ranger", el = "mana", tier = 4, slot = "R", foes = { { 0, -12 }, { 6, -17 }, { -8, -22 } }, after = { 1.2, "pace", "breath", "Q", 4 }, press = { 2.4, 4.8 }, hit = 0.6, seconds = 14,
		aim = function(t)
			return if t < 4 then { 1, -13 } else { -8, -22 }
		end,
		what = "with a skill, blows, and two leaps",
		want = function(r)
			return { { r.share[1] > 0.7 and r.share[1] < 1.35, "he strikes with you, and leaps where you aim", r.share[1] }, { r.share[3] > 0.15, "the second leap goes to the third of them", r.share[3] } }
		end,
		shots = { 0.8, 1.5, 2.85 }, words = { "A knight walks at your side.", "He strikes with every skill you use.", "Press: he leaps where you aim." },
		eye = { 13, 9, 9 }, look = { 0, 3, -7 },
	})
	add({
		play = "squire", form = "warden", name = "Guardian of Spring", class = "healer", el = "life", tier = 6, slot = "E", foes = { { 0, -10 }, { 5, -14 } }, friend = { -5, -4 }, struck = 1.5, press = { 3, 4.5 }, aim = { 1, -11 }, seconds = 16,
		what = "a blow for you, and its roots",
		want = function(r)
			return { { (r.lost or 1) < 0.3, "it takes the blow for you", r.lost }, { r.share[1] > 0.6 and r.share[1] < 1.35, "hits back, and holds them", r.share[1] }, { r.friend > 5, "and tends whoever is near", r.friend } }
		end,
		shots = { 0.8, 1.72, 3.35 }, words = { "A walking tree stands by you.", "It steps in front of a blow, and hits back.", "Press: its roots hold foes, and mend friends." },
		eye = { 17, 12, 13 }, look = { 0, 4, -5 },
	})
	add({
		play = "squire", form = "stag", name = "The Great Stag", class = "ranger", el = "mana", tier = 4, slot = "G", foes = { { 0, -18 }, { 7, -26 }, { -12, -22 } }, press = { 1.6, 2.7 }, seconds = 12,
		aim = function(t)
			return if t < 1.6 then { 2, -40 } elseif t < 2.7 then { -6, -10 } else { -4, -34 }
		end,
		what = "steered, and turned twice",
		want = function(r)
			return { { r.share[1] > 0.55 and r.share[1] < 1.35, "it runs them down again and again", r.share[1] }, { r.share[3] > 0.33, "and the ground jumps under all of them", r.share[3] } }
		end,
		shots = { 0.55, 1.25, 4.72 }, words = { "A giant stag comes up behind you.", "It charges where you aim. Press to wheel it.", "At the end it rears, and the ground jumps." },
		eye = { 34, 24, 30 }, look = { 0, 5, -14 },
	})
	add({
		play = "squire", form = "court", name = "The Wild Court", class = "ranger", el = "mana", tier = 6, slot = "G", foes = { { 0, -20, hp = 1e12 }, { 12, -26 }, { -13, -22 }, { 5, -33 } }, aim = { 0, -24 }, press = { 1.2, 2.4, 3.6, 4.8 }, seconds = 10,
		what = "one after another",
		want = function(r)
			return { { r.share[1] > 0.7 and r.share[1] < 1.35, "gathered, stomped, charged", r.share[1] }, { r.share[2] > 0.5, "all of them", r.share[2] } }
		end,
		shots = { 0.9, 2.95, 5.3 }, words = { "Wolf, bear, hawk and stag stand round you.", "The wolf drives them together, the bear stomps.", "The hawk dives, and all four charge." },
		eye = { 32, 21, 26 }, look = { 0, 4, -11 },
	})
	add({
		play = "squire", form = "court", name = "The Wild Court", class = "ranger", el = "mana", tier = 6, slot = "G", foes = { { 0, -16 } }, seconds = 18,
		what = "without a word",
		want = function(r)
			return { { r.share[1] > 0.5 and r.share[1] < 1, "they go by themselves, for less", r.share[1] } }
		end,
	})
	-- ══ march ══
	add({
		play = "march", form = "riders", name = "Vanguard Riders", class = "ranger", el = "mana", tier = 6, slot = "E", foes = { { 0, -10 }, { 5, -17 }, { -4, -26 } }, press = { 0.6 }, seconds = 4,
		what = "with them",
		want = function(r)
			local d = 0
			for i = 1, 3 do
				d = math.max(d, math.abs(r.at[i].X - 3000))
			end
			return { { r.share[1] > 0.9 and r.share[1] < 1.35, "driven along, and ridden down", r.share[1] }, { d < 5, "all of them in one heap", d }, { r.here[2] < -25, "and you are there", r.here[2] } }
		end,
		shots = { 0.35, 0.95, 1.68 }, words = { "Five riders come up behind you.", "They drive everything ahead of them.", "Into one heap, and ride it down." },
		eye = { 34, 19, 8 }, look = { 0, 2, -19 },
	})
	add({
		play = "march", form = "column", name = "The Host Marches", class = "ranger", el = "mana", tier = 5, slot = "G", foes = { { 0, -14 }, { 8, -17 }, { -9, -22 } }, friend = { -4, 4 }, press = { 5 }, seconds = 11,
		walk = function(t)
			return if t < 5 then { 0, -t * 1.6 } else nil
		end,
		what = "behind them, then the charge",
		want = function(r)
			return { { r.share[1] > 0.7 and r.share[1] < 1.35, "a wall that walks, then runs", r.share[1] }, { (r.friendGuard or 1) < 0.85 or r.friendGuard == nil, "who is behind it is safer", r.friendGuard } }
		end,
		shots = { 1, 3.6, 5.9 }, words = { "Eight walk in front of you.", "They push foes back; behind them you are safer.", "Press: they charge." },
		eye = { 30, 21, 20 }, look = { 0, 4, -16 },
	})
	add({
		play = "march", form = "waves", name = "The Marching Host", class = "ranger", el = "mana", tier = 6, slot = "G", foes = { { 0, -22 }, { 16, -26 }, { -18, -24 }, { 6, -40 } }, press = { 2.9 }, seconds = 10,
		aim = function(t)
			return if t < 1 then { 0, -40 } elseif t < 2 then { 16, -34 } elseif t < 2.8 then { -18, -34 } else { 0, -42 }
		end,
		what = "three ranks, then the rest",
		want = function(r)
			return { { r.share[1] > 0.6 and r.share[1] < 1.35, "rank after rank, and all at once", r.share[1] }, { r.share[3] > 0.4, "each where you aimed", r.share[3] } }
		end,
		shots = { 1.5, 3.6, 4.7 }, words = { "A gate opens behind you.", "Rank after rank marches where you aim.", "All at once, and then their weapons go up." },
		eye = { 42, 30, 34 }, look = { 0, 5, -16 },
	})
	-- ══ lantern ══
	add({
		play = "lantern", form = "stand", name = "Sanctum Field", class = "healer", el = "holy", tier = 4, slot = "R", foes = { { 0, -14 }, { 5, -17 }, { -6, -19 } }, friend = { 3, -6 }, aim = { 0, -13 }, press = { 6.2 }, hit = 0.7, hurt = 0.4, seconds = 9,
		walk = function(t)
			return if t < 1 then { 0, 0 } elseif t < 2.6 then { 0, -(t - 1) * 6.5 } else { 0, -9 }
		end,
		what = "you fetch a flame, and then all of it",
		want = function(r)
			return { { r.share[1] > 0.7 and r.share[1] < 1.35, "it burns them, and so do you", r.share[1] }, { r.me > 5, "a flame mends you", r.me } }
		end,
		shots = { 1.2, 2.75, 6.32 }, words = { "A tall lantern stands where you aim.", "Walk under it: it mends, and your blows burn.", "Press: all it has left goes out at once." },
		eye = { 21, 14, 8 }, look = { 0, 4, -10 },
	})
	add({
		play = "lantern", form = "stand", name = "Sanctum Field", class = "healer", el = "holy", tier = 4, slot = "R", foes = { { 0, -14 } }, aim = { 0, -13 }, seconds = 11,
		what = "left alone",
		want = function(r)
			return { { r.share[1] > 0.6 and r.share[1] < 1.35, "it burns the foe under it, and bursts by itself", r.share[1] } }
		end,
	})
	add({
		play = "lantern", form = "road", name = "Lantern Road", class = "healer", el = "holy", tier = 3, slot = "E", foes = { { 5, -8 }, { -6, -14 }, { 6, -22 } }, friend = { 2, 5 }, press = { 2.8 }, hurt = 0.4, seconds = 7,
		walk = function(t)
			return if t > 1.2 and t < 2.2 then { 0, -30 + (t - 1.2) * 11 } elseif t >= 2.2 then { 0, -18.5 } else nil
		end,
		what = "back through them, then all together",
		want = function(r)
			return { { r.share[1] > 0.4 and r.share[1] < 1.35, "they burn who stands near", r.share[1] }, { r.me > 3, "and mend you", r.me } }
		end,
		shots = { 0.6, 1.75, 3.06 }, words = { "You run, and lanterns light up behind you.", "Whoever walks through one takes its light.", "Press: all that still burn go off together." },
		eye = { 24, 16, 2 }, look = { 0, 2, -15 },
	})
	-- ══ sun ══
	add({
		play = "sun", form = "noon", name = "Noonfall", class = "healer", el = "holy", tier = 5, slot = "R", foes = { { 0, -16 }, { 6, -19 }, { -18, -22 } }, press = { 4.2 }, seconds = 7,
		aim = function(t)
			return if t < 2.6 then { 2, -17 } else { -2 - (t - 2.6) * 4, -18 }
		end,
		what = "kept on them, then let fall",
		want = function(r)
			return { { r.share[1] > 0.6 and r.share[1] < 1.35, "hotter all the time", r.share[1] } }
		end,
		shots = { 0.8, 2.6, 4.62 }, words = { "A small sun hangs where you aim.", "The longer they stand under it, the hotter.", "Press: it falls on them." },
		eye = { 22, 13, 10 }, look = { 0, 5, -13 },
	})
	add({
		play = "sun", form = "dawn", name = "Daybreak Over the City", class = "healer", el = "holy", tier = 5, slot = "G", foes = { { 0, -22 }, { 16, -30 }, { -20, -26 }, { 8, 12 } }, friend = { -6, 5 }, press = { 2.6 }, hurt = 0.35, seconds = 9,
		what = "noon, on time",
		want = function(r)
			return { { r.share[1] > 0.8 and r.share[1] < 1.35, "first light, noon, and the warm hours", r.share[1] }, { r.share[4] > 0.8, "behind you too", r.share[4] }, { r.friend > 25, "and it mends them all", r.friend } }
		end,
		shots = { 1.1, 2.4, 2.85 }, words = { "The sun comes up over the whole field.", "Its light burns foes and mends friends.", "Press as the ring closes: noon." },
		eye = { 30, 26, 46 }, look = { 0, 12, -22 },
	})
	add({
		play = "sun", form = "hymn", name = "Dawn Hymn", class = "healer", el = "holy", tier = 4, slot = "T", foes = { { 0, -14 }, { 5, -18 } }, friend = { -4, 2 }, press = { 5.2 }, hurt = 0.4, seconds = 9,
		what = "five seconds of patience",
		want = function(r)
			return { { r.share[1] > 0.45 and r.share[1] < 1.35, "all of it on that foe", r.share[1] }, { r.me > 6 and r.friend > 6, "and it mended you both", r.me } }
		end,
		shots = { 1.2, 4.6, 5.66 }, words = { "A little sun grows while you don't strike.", "It mends your team, and grows.", "Your first blow sends it at that foe." },
		eye = { 17, 11, 15 }, look = { 0, 6, -5 },
	})
	-- ══ grace ══
	add({
		play = "grace", form = "wings", name = "Grace", class = "healer", el = "holy", tier = 6, slot = "G", foes = { { 0, -15 }, { 12, -20 }, { -14, -18 } }, friend = { -5, 3 }, struck = 1.4, press = { 3.4 }, hurt = 0.1, seconds = 9,
		what = "a blow that would have been the last",
		want = function(r)
			return { { r.here ~= nil and r.me > 20, "nobody under them falls", r.me }, { r.friend > 25, "everyone is pulled back", r.friend }, { r.share[1] > 0.4 and r.share[1] < 1.35, "and they are thrown off", r.share[1] } }
		end,
		shots = { 0.75, 1.75, 3.62 }, words = { "Huge wings open over your team.", "No blow can bring anyone down.", "Press: they beat once." },
		eye = { 26, 19, 44 }, look = { 0, 9, -8 },
	})
	-- ══ rebirth ══
	add({
		play = "rebirth", form = "seed", name = "Rebirth", class = "healer", el = "life", tier = 6, slot = "G", foes = { { 0, -15 }, { 12, -20 }, { -14, -18 } }, friend = { -5, 3 }, struck = 1.2, press = { 2.9 }, hurt = 0.3, seconds = 9,
		what = "you wait inside, then rise",
		want = function(r)
			return { { (r.lost or 1) < 0.2, "blows only feed it", r.lost }, { r.me > 25 and r.friend > 25, "everyone heals", r.friend }, { r.share[1] > 0.5 and r.share[1] < 1.35, "and foes are blown back", r.share[1] } }
		end,
		shots = { 0.9, 2.6, 3.35 }, words = { "You fold into a seed of light.", "Blows only feed it.", "You rise with wings, and everyone heals." },
		eye = { 27, 17, 36 }, look = { 0, 7, -7 },
	})
	-- ══ orchard ══
	add({
		play = "orchard", form = "grove", name = "Evergreen Sanctum", class = "healer", el = "life", tier = 6, slot = "G", foes = { { 0, -24 }, { 18, -20 }, { -22, -16 } }, friend = { -8, 4 }, press = { 6.4 }, hurt = 0.2, seconds = 13,
		walk = function(t)
			return if t < 2 then { 0, 0 } elseif t < 4.4 then { -(t - 2) * 3, (t - 2) * 7 } else { -6, 17 }
		end,
		what = "you eat one, and shake the rest down",
		want = function(r)
			return { { r.me > 5 or r.friend > 5, "fruit for whoever is there", r.me }, { r.share[1] > 0.4 and r.share[1] < 1.35, "and some for the foes", r.share[1] } }
		end,
		shots = { 1.2, 4.5, 6.75 }, words = { "An orchard grows round you.", "Walk to a golden fruit and eat.", "Press: every ripe fruit falls." },
		eye = { 38, 27, 52 }, look = { 0, 6, -4 },
	})
	-- ══ heels ══
	add({
		play = "heels", form = "nick", name = "Blink", class = "fighter", el = "mana", tier = 3, slot = "E", foes = { { 0, -16 }, { 5, -20 } }, aim = { 0, -12 }, struck = 0.3, hit = 0.55, press = { 1.1 }, seconds = 4,
		what = "a blow that hits air, and back again",
		want = function(r)
			return { { (r.lost or 1) < 0.02, "nobody was there", r.lost }, { r.share[1] > 0.6 and r.share[1] < 1.35, "and the next blow lands twice", r.share[1] }, { r.here[2] > -4, "back where you were", r.here[2] } }
		end,
		shots = { 0.12, 0.42, 0.66 }, words = { "Gone, and there where you aim.", "A blow in that moment hits air: MP back.", "Your next blow lands twice." },
		eye = { 13, 7, 0 }, look = { 0, 3, -10 },
	})
	add({
		play = "heels", form = "far", name = "Swift Feet", class = "fighter", el = "wind", tier = 1, slot = "E", foes = { { 0, -34 }, { 3, -37 } }, press = { 1.4 }, aim = { 0, -34 }, seconds = 5, hit = 2.1,
		walk = function(t)
			return if t < 1.35 then { 0, -t * 14 } else nil
		end,
		what = "a run, a burst, a blow",
		want = function(r)
			return { { r.share[1] > 0.4 and r.share[1] < 1.35, "all of the wind in one blow", r.share[1] } }
		end,
		shots = { 1.2, 1.46, 2.16 }, words = { "You run far faster, and gather wind.", "Press: one burst of speed.", "Your next blow has all of it." },
		eye = { 17, 9, -14 }, look = { 0, 3, -24 },
	})
	-- ══ poise ══
	add({
		play = "poise", form = "skin", name = "Mana Armor", class = "fighter", el = "mana", tier = 2, slot = "T", foes = { { 0, -6 }, { 5, -7 } }, struck = 1, press = { 2.4 }, seconds = 5,
		what = "MP pays for the blow",
		want = function(r)
			return { { (r.lost or 1) < 0.25, "the blow costs MP", r.lost }, { r.share[1] > 0.4 and r.share[1] < 1.35, "and bursts off you", r.share[1] } }
		end,
		shots = { 0.6, 1.12, 2.52 }, words = { "Mana lies over your skin.", "A blow costs MP, not Health.", "Press: it bursts off you." },
		eye = { 9, 6, 8 }, look = { 0, 3, -2 },
	})
	add({
		play = "poise", form = "dare", name = "Challenge", class = "tanker", el = "physical", tier = 1, slot = "R", foes = { { 0, -9 }, { 7, -10 }, { -8, -8 } }, struck = 1, press = { 2.6 }, hurt = 0.3, seconds = 5,
		what = "with little Health left",
		want = function(r)
			return { { (r.lost or 1) < 0.6, "blows take less", r.lost }, { r.share[1] > 0.6 and r.share[1] < 1.35, "and you hit back harder", r.share[1] } }
		end,
		shots = { 0.25, 1.16, 2.74 }, words = { "You dare them: all come at you.", "The lower your Health, the harder you hit back.", "Press: a roar throws them off." },
		eye = { 14, 9, 11 }, look = { 0, 3, -4 },
	})
	add({
		play = "poise", form = "calm", name = "Unhurried", class = "tanker", el = "earth", tier = 3, slot = "T", foes = { { 0, -7 }, { 5, -8 } }, struck = 2.2, press = { 4.2 }, seconds = 7,
		what = "you stand still",
		want = function(r)
			return { { (r.lost or 1) < 0.35, "a layer takes the blow", r.lost }, { r.share[1] > 0.5 and r.share[1] < 1.35, "and all of it flies off", r.share[1] } }
		end,
		shots = { 1.9, 2.34, 4.36 }, words = { "Stand still: stone grows over you.", "Each layer takes a blow.", "Press: all of it flies off." },
		eye = { 11, 7, 10 }, look = { 0, 3, -3 },
	})
	-- ══ dome ══
	add({
		play = "dome", form = "bubble", name = "Mana Barrier", class = "fighter", el = "mana", tier = 2, slot = "T", foes = { { 5, -12 }, { 9, -15 } }, friend = { -6, -8 }, press = { 1.2 }, seconds = 9,
		aim = function(t)
			return if t < 1 then { -6, -8 } else { 5, -12 }
		end,
		what = "one for a friend, one round a foe",
		want = function(r)
			return { { (r.friendGuard or 1) < 0.9 or r.friendGuard == nil, "a friend is safe", r.friendGuard }, { r.share[1] > 0.4 and r.share[1] < 1.35, "a foe is shut in, and it bursts", r.share[1] } }
		end,
		shots = { 0.7, 2.2, 3.92 }, words = { "A bubble for a friend: blows do little.", "One more: a foe is shut in.", "At its end it bursts." },
		eye = { 15, 10, 7 }, look = { 0, 3, -9 },
	})
	-- ══ pace ══
	add({
		play = "pace", form = "forge", name = "Masterwork", class = "fighter", el = "fire", tier = 5, slot = "G", foes = { { 0, -24, hp = 1e12 }, { 6, -27 } }, aim = { 0, -24 }, press = { 1.42, 2.32, 3.22 }, seconds = 8,
		what = "three on the beat",
		want = function(r)
			return { { r.share[1] > 1 and r.share[1] < 1.35, "a perfect blow", r.share[1] } }
		end,
		shots = { 1.05, 1.5, 4.35 }, words = { "An anvil under your foe, a hammer over it.", "Press as the ring closes: a stroke on the beat.", "Then the master blow." },
		eye = { 40, 22, 6 }, look = { 0, 8, -20 },
	})
	add({
		play = "pace", form = "forge", name = "Masterwork", class = "fighter", el = "fire", tier = 5, slot = "G", foes = { { 0, -24 } }, aim = { 0, -24 }, seconds = 8,
		what = "without a press",
		want = function(r)
			return { { r.share[1] > 0.55 and r.share[1] < 1, "it falls all the same", r.share[1] } }
		end,
	})
	add({
		play = "pace", form = "walk", name = "Shift Worker's Pace", class = "fighter", el = "life", tier = 1, slot = "T", foes = { { 3, -16 } }, press = { 4.6 }, hurt = 0.4, seconds = 6,
		walk = function(t)
			return { 0, -math.min(t, 4.4) * 13 }
		end,
		what = "you keep walking, then rest",
		want = function(r)
			return { { r.me > 6, "your wounds close", r.me } }
		end,
		shots = { 1.2, 3, 4.75 }, words = { "Keep walking: every few steps mend you.", "A bit more each time.", "Press: rest, and take it all at once." },
		eye = { 17, 11, -8 }, look = { 0, 2, -26 },
	})
	-- ══ what stands before others ══
	add({
		play = "poise", form = "front", name = "Standing Order", class = "tanker", el = "physical", tier = 1, slot = "T", foes = { { 0, -14 }, { 3, -16 }, { -4, -15 } }, friend = { 1, 5 }, struck = 1, press = { 2.2 }, seconds = 5, aim = { 0, -16 },
		what = "a friend behind it, then forward",
		want = function(r)
			return { { (r.lost or 1) < 0.5, "a blow from the front comes softly", r.lost }, { (r.friendGuard or 1) < 0.8, "and whoever is behind is covered", r.friendGuard }, { r.share[1] > 0.4 and r.share[1] < 1.35, "it runs them down", r.share[1] } }
		end,
		shots = { 0.6, 1.1, 2.42 }, words = { "A wall that turns with you.", "What comes from the front rings on it.", "Press: the wall runs forward." },
		eye = { 15, 9, 7 }, look = { 0, 3, -6 },
	})
	add({
		play = "street", form = "rounds", name = "Rounds", class = "tanker", el = "holy", tier = 1, slot = "T", foes = { { 6, -26 }, { -5, -30 } }, friend = { -5, -9 }, press = { 3.4 }, hurt = 0.6, seconds = 6,
		walk = function(t)
			return { 0, -math.min(t, 2.6) * 11 }
		end,
		what = "past a friend, past two foes, all at once",
		want = function(r)
			return { { r.friend > 5, "a friend is healed as you pass", r.friend }, { r.share[1] > 0.4 and r.share[1] < 1.35, "a foe is burned", r.share[1] } }
		end,
		shots = { 1, 2.3, 3.5 }, words = { "Pass a friend: healed, and again a moment later.", "Pass a foe: burned, and again a moment later.", "Press: all of them at once." },
		eye = { 19, 13, -8 }, look = { 0, 2, -18 },
	})
	add({
		play = "street", form = "rounds", name = "Rounds", class = "tanker", el = "holy", tier = 1, slot = "T", foes = { { 40, -60 } }, hurt = 0.5, seconds = 10,
		walk = function(t)
			return { 0, -t * 9 }
		end,
		what = "alone",
		want = function(r)
			return { { r.me > 4, "the walk alone does you good", r.me } }
		end,
	})
	add({
		play = "signature", form = "three", name = "Signature", class = "fighter", el = "mana", tier = 2, slot = "G", foes = { { 0, -12 }, { 8, -10 }, { -8, -11 } }, seconds = 6,
		what = "nothing before it",
		want = function(r)
			return { { r.share[1] > 0.55 and r.share[1] < 1.2, "three strike, then all of it", r.share[1] } }
		end,
		shots = { 0.52, 1.1, 3.1 }, words = { "Three rings of light: one for each skill.", "Each steps out of you and strikes.", "Then all of it goes outward." },
		eye = { 24, 16, 16 }, look = { 0, 4, -5 },
	})
	add({
		play = "dome", form = "rain", name = "Rain Canopy", class = "mage", el = "water", tier = 6, slot = "G", foes = { { 0, -14 }, { 10, -12 }, { -12, -10 } }, friend = { 5, 4 }, struck = 2, press = { 4 }, seconds = 7,
		what = "over all of them, then one wave",
		want = function(r)
			return { { (r.lost or 1) < 0.6, "blows are soft under it", r.lost }, { r.share[1] > 0.5 and r.share[1] < 1.35, "and it sweeps them out", r.share[1] } }
		end,
		shots = { 1.2, 4.3, 4.66 }, words = { "A dome of falling rain: soft blows, slow foes.", "Press: the rain turns.", "One wave sweeps them out." },
		eye = { 44, 30, 40 }, look = { 0, 7, 0 },
	})
	add({
		play = "dome", form = "feathers", name = "Sanctum of Feathers", class = "healer", el = "wind", tier = 5, slot = "G", foes = { { 0, -14 }, { 9, -12 } }, friend = { -5, 2 }, struck = 1.6, press = { 3.4 }, hurt = 0.6, seconds = 7,
		what = "a blow, a feather back, then all",
		want = function(r)
			return { { (r.lost or 1) < 0.7, "blows are softer", r.lost }, { r.share[1] > 0.5 and r.share[1] < 1.35, "each blow is answered", r.share[1] }, { r.friend > 5, "they are healed", r.friend } }
		end,
		shots = { 1.2, 1.76, 3.62 }, words = { "Great feathers turn round your team.", "Struck: a feather flies back.", "Press: all that are left fly out." },
		eye = { 26, 17, 20 }, look = { 0, 4, -3 },
	})
	add({
		play = "dome", form = "parasol", name = "Parasol Sanctum", class = "healer", el = "wind", tier = 5, slot = "G", foes = { { 0, -16 }, { 10, -14 } }, friend = { -4, 3 }, struck = 1.6, press = { 3.6 }, hurt = 0.6, seconds = 7,
		what = "it catches, spins and throws",
		want = function(r)
			return { { (r.lost or 1) < 0.6, "blows fall on it", r.lost }, { r.share[1] > 0.5 and r.share[1] < 1.35, "and fly out again", r.share[1] }, { r.friend > 5, "they are healed", r.friend } }
		end,
		shots = { 1.2, 3.9, 4.16 }, words = { "A parasol as big as a house.", "Press: it spins.", "All it caught flies out." },
		eye = { 32, 22, 26 }, look = { 0, 7, -2 },
	})
	add({
		play = "chalice", form = "dew", name = "Clear Light", class = "healer", el = "water", tier = 3, slot = "T", foes = { { 0, -10 }, { 6, -11 } }, friend = { -6, -3 }, struck = 2.6, press = { 5.2 }, hurt = 0.5, seconds = 8,
		what = "drops gather, one is spilled, the rest fall",
		want = function(r)
			return { { (r.lost or 1) < 0.5, "a drop takes most of a blow", r.lost }, { r.friend > 6, "all near are healed", r.friend }, { r.share[1] > 0.4 and r.share[1] < 1.35, "and foes washed back", r.share[1] } }
		end,
		shots = { 2.4, 2.72, 5.6 }, words = { "Drops of dew gather over you.", "A blow costs a drop, not you.", "Press: they fall on everyone near." },
		eye = { 13, 9, 11 }, look = { 0, 3, -4 },
	})
	add({
		play = "chalice", form = "cup", name = "Bright Bonk", class = "healer", el = "holy", tier = 2, slot = "Q", foes = { { 0, -9 }, { 4, -11 } }, friend = { -7, -8 }, hit = 0.9, press = { 2.4 }, hurt = 0.9, seconds = 5,
		aim = function(t)
			return if t < 2 then { 0, -9 } else { -7, -8 }
		end,
		what = "bonk, a blow, a cup for a friend",
		want = function(r)
			return { { r.share[1] > 0.4 and r.share[1] < 1.35, "a bonk", r.share[1] }, { r.friend > 1.5, "a friend gets the cup", r.friend } }
		end,
		shots = { 0.1, 1.3, 2.62 }, words = { "A cup as big as a barrel: bonk.", "Your blows fill the one at your side.", "Press: you pour it out where you aim." },
		eye = { 13, 8, 6 }, look = { 0, 3, -7 },
	})
	add({
		play = "chalice", form = "cup", name = "Bright Bonk", class = "healer", el = "holy", tier = 2, slot = "Q", foes = { { 0, -7 } }, press = { 2 }, hit = 0.8, hurt = 0.3, seconds = 5,
		what = "alone and hurt: you drink it",
		want = function(r)
			return { { r.me > 2.5, "it heals you", r.me }, { r.share[1] > 0.4 and r.share[1] < 1.35, "and it was a bonk", r.share[1] } }
		end,
	})
	add({
		play = "mercy", form = "flash", name = "Mirror Flash", class = "healer", el = "holy", tier = 2, slot = "Q", foes = { { 0, -10 }, { 4, -12 } }, struck = 1.4, hurt = 0.5, seconds = 4,
		what = "dazzled, it strikes, and you are well",
		want = function(r)
			return { { (r.lost or 1) < 0.02, "its blow does nothing", r.lost }, { r.me > 2.5, "it heals you", r.me }, { r.share[1] > 0.8 and r.share[1] < 1.35, "and comes back at it", r.share[1] } }
		end,
		shots = { 0.12, 0.9, 1.62 }, words = { "A flash: the foe sees only itself.", "Little mirrors turn round its head.", "Its next blow heals you, and comes back at it." },
		eye = { 12, 7, 6 }, look = { 0, 3, -5 },
	})
	-- ══ what falls and what walks (Hunter/PlaysTimber), and older moves that play another way now ══
	-- (`whose`: the real move, for the picture: tools/vfx/play_sheet draws it as that one)
	add({
		play = "timber", form = "fall", name = "Timberfall", whose = "timberfall", class = "fighter", el = "physical", tier = 5, slot = "G", foes = { { 0, -8 }, { 3, -24 }, { -4, -38 } }, aim = { 0, -40 }, press = { 0.7, 1.1, 1.5 }, seconds = 6,
		what = "three chops, and it falls on all in a line",
		want = function(r)
			return { { r.share[1] > 0.8 and r.share[1] < 1.35, "chopped, and struck", r.share[1] }, { r.share[2] > 0.5 and r.share[3] > 0.5, "and everyone far down the line", r.share[3] } }
		end,
		shots = { 0.55, 1.16, 1.9, 2.24 }, words = { "A great tree stands up in front of you.", "Each press is a chop, and so is a blow.", "It falls the way you aim.", "On everything in its way." },
		eye = { 34, 20, 22 }, look = { 0, 9, -14 },
	})
	add({
		play = "timber", form = "fall", name = "Timberfall", class = "fighter", el = "physical", tier = 5, slot = "G", foes = { { 0, -8 }, { 22, -8 } }, aim = { 24, -8 }, hit = 0.6, seconds = 8,
		what = "by your blows, and round to the side",
		want = function(r)
			return { { r.share[2] > 0.4, "it falls to the side you aim at", r.share[2] }, { r.share[1] > 0.6 and r.share[1] < 1.35, "blows chop it too", r.share[1] } }
		end,
	})
	add({
		play = "dome", form = "fortress", name = "Moving Fortress", whose = "wt_towershield_moving_fortress", class = "tanker", el = "earth", tier = 5, slot = "G", foes = { { 0, -14 }, { 12, -24 }, { -9, -30 } }, friend = { 4, 5 }, struck = 1.2, press = { 4.2 }, seconds = 7,
		walk = function(t)
			return if t > 1.4 and t < 3.9 then { 0, -1 } else nil
		end,
		what = "it walks into them, takes blows, flies apart",
		want = function(r)
			return { { (r.lost or 1) < 0.6, "walls take most of a blow", r.lost }, { r.share[1] > 0.5 and r.share[1] < 1.35, "foes are pushed, then struck", r.share[1] } }
		end,
		shots = { 0.9, 3.2, 4.38, 4.6 }, words = { "Walls and towers stand up round you.", "They walk where you walk, and push foes.", "Press: the walls fly outward.", "Harder for every blow they took." },
		eye = { 40, 30, 34 }, look = { 0, 2, -8 },
	})
	add({
		play = "march", form = "riders", name = "Stone Host", whose = "mo_mountain_stone_host", class = "tanker", el = "earth", tier = 6, slot = "E", foes = { { 0, -10 }, { 5, -17 }, { -4, -26 } }, press = { 0.6 }, seconds = 4,
		what = "five of stone",
		want = function(r)
			return { { r.share[1] > 0.6 and r.share[1] < 1.35, "driven along", r.share[1] } }
		end,
		shots = { 0.45, 1.0, 1.68 }, words = { "Five of stone come up behind you.", "They drive everything ahead of them.", "Into one heap." },
		eye = { 34, 19, 8 }, look = { 0, 2, -19 },
	})
	add({
		play = "march", form = "riders", name = "Captain's Charge", whose = "tq_assault_captains_charge", class = "fighter", el = "physical", tier = 5, slot = "G", foes = { { 0, -14 }, { 9, -24 }, { -8, -36 } }, press = { 0.6 }, seconds = 4,
		what = "a whole street of them",
		want = function(r)
			return { { r.share[1] > 0.6 and r.share[1] < 1.35, "ridden down", r.share[1] } }
		end,
		shots = { 0.45, 1.0, 1.7 }, words = { "Riders come up behind you.", "Everything goes ahead of them.", "And they ride it down." },
		eye = { 44, 26, 12 }, look = { 0, 2, -24 },
	})
	add({
		play = "march", form = "column", name = "Shield Wall", whose = "shield_wall", class = "tanker", el = "physical", tier = 2, slot = "T", touch = "covers", foes = { { 0, -12 }, { 6, -16 } }, friend = { -4, 4 }, struck = 1.4, press = { 4 }, seconds = 10,
		what = "shield bearers walk ahead",
		want = function(r)
			return { { (r.lost or 1) < 0.85, "behind them you are safer", r.lost }, { r.share[1] > 0.4 and r.share[1] < 1.35, "and they charge", r.share[1] } }
		end,
		shots = { 0.9, 2.4, 4.7 }, words = { "Shield bearers walk in front of you.", "They push foes back.", "Press: they charge." },
		eye = { 24, 15, 14 }, look = { 0, 3, -8 },
	})
	add({
		play = "march", form = "waves", name = "Iron Legion", whose = "mon_tarnak_iron_legion", class = "tanker", el = "earth", tier = 6, slot = "R", touch = "opened", foes = { { 0, -16 }, { 7, -20 }, { -8, -26 } }, press = { 2.9 }, seconds = 10,
		what = "rank after rank of iron",
		want = function(r)
			return { { r.share[1] > 0.4 and r.share[1] < 1.35, "rank after rank strikes", r.share[1] } }
		end,
		shots = { 0.7, 1.9, 4.0 }, words = { "A gate opens behind you.", "Rank after rank marches out.", "Press: the rest go all at once." },
		eye = { 34, 20, 14 }, look = { 0, 3, -14 },
	})
	add({
		play = "squire", form = "knight", name = "Walker's Shade", whose = "sc_phantom_walker_shade", class = "assassin", el = "void", tier = 4, slot = "T", touch = "drawn", foes = { { 0, -10 }, { 5, -13 } }, press = { 1.6, 3.4 }, seconds = 8,
		what = "your shade leaps where you aim",
		want = function(r)
			return { { r.share[1] > 0.3 and r.share[1] < 1.35, "it strikes where you aim", r.share[1] } }
		end,
		shots = { 0.9, 1.86, 2.2 }, words = { "A shade walks at your side.", "Press: it leaps where you aim.", "It strikes with your skills." },
		eye = { 16, 9, 8 }, look = { 0, 3, -5 },
	})
	add({
		play = "stormeye", form = "arrows", name = "Storm of Axes", whose = "wt_throwingaxes_storm_volley", class = "fighter", el = "physical", tier = 5, slot = "G", foes = { { 0, -14 }, { 10, -8 }, { -12, -16 } }, seconds = 8,
		what = "axes, not arrows",
		want = function(r)
			return { { r.share[1] > 0.4 and r.share[1] < 1.35, "they rain on all near", r.share[1] } }
		end,
		shots = { 0.8, 2.1, 3.0 }, words = { "Axes whirl round over you.", "They fall on all near, never on you.", "And walk where you walk." },
		eye = { 34, 20, 26 }, look = { 0, 7, -4 },
	})
	add({
		play = "guided", form = "comet", name = "Comet Lance", whose = "comet_lance", class = "fighter", el = "physical", tier = 5, slot = "G", foes = { { 0, -34 }, { 8, -36 }, { -7, -30 } }, aim = { 0, -36 }, seconds = 4,
		what = "a comet you steer",
		want = function(r)
			return { { r.share[1] > 0.5 and r.share[1] < 1.35, "it grows until it touches", r.share[1] } }
		end,
		shots = { 0.35, 0.7, 1.0 }, words = { "It flies where you aim.", "And grows until it touches.", "Then it bursts." },
		eye = { 36, 20, 6 }, look = { 0, 3, -20 },
	})
	add({
		play = "current", form = "lash", name = "King Wave", whose = "sc_tidewall_kings_wave", class = "tanker", el = "water", tier = 6, slot = "G", touch = "shoved", foes = { { 0, -12 }, { 7, -18 }, { -6, -24 } }, press = { 1.8 }, seconds = 6,
		what = "there and back",
		want = function(r)
			return { { r.share[1] > 0.5 and r.share[1] < 1.35, "carried off and brought back", r.share[1] } }
		end,
		shots = { 0.7, 2.1, 2.7 }, words = { "A stream carries them off.", "Press: it turns.", "And brings them all back to you." },
		eye = { 38, 24, 14 }, look = { 0, 2, -18 },
	})
	add({
		play = "juggle", form = "rise", name = "Crushing Descent", whose = "crushing_descent", class = "fighter", el = "earth", tier = 3, slot = "G", foes = { { 0, -7 }, { 6, -10 }, { -5, -11 } }, press = { 0.7, 1.55 }, seconds = 4,
		what = "up, higher, down on the crowd",
		want = function(r)
			return { { r.share[1] > 0.5 and r.share[1] < 1.35, "up, higher, down", r.share[1] }, { r.share[2] > 0.2, "on the crowd", r.share[2] } }
		end,
		shots = { 0.3, 1.0, 1.78 }, words = { "Up with it.", "Higher.", "And down on the crowd." },
		eye = { 24, 14, 12 }, look = { 0, 6, -7 },
	})
	-- ══ the last of the beast caller's ══
	add({
		play = "march", form = "banner", name = "Banner of Hosts", whose = "sc_beastcaller_banner_of_hosts", class = "ranger", el = "mana", tier = 6, slot = "G", foes = { { 0, -16 }, { 9, -24 }, { -8, -30 } }, friend = { -6, 3 }, hit = 0.5, press = { 5.2 }, aim = { 0, -34 }, seconds = 11,
		what = "eight gathered, and let go",
		want = function(r)
			return { { r.share[1] > 0.8 and r.share[1] < 1.35, "all of them ride it down", r.share[1] }, { r.share[3] > 0.5, "and those behind it", r.share[3] } }
		end,
		shots = { 0.7, 3.2, 5.9 }, words = { "A banner as tall as a house.", "Each blow brings one more to it.", "Press: all of them charge." },
		eye = { 40, 24, 24 }, look = { 0, 8, -12 },
	})
	add({
		play = "march", form = "banner", name = "Banner of Hosts", whose = "sc_beastcaller_banner_of_hosts", class = "ranger", el = "mana", tier = 6, slot = "G", foes = { { 0, -16 } }, press = { 1.2 }, aim = { 0, -20 }, seconds = 5,
		what = "let go at once, with one of them",
		want = function(r)
			return { { r.share[1] > 0.4 and r.share[1] < 0.8, "one knight alone is worth far less", r.share[1] } }
		end,
	})
	add({
		play = "march", form = "waves", name = "Host Horn", whose = "sc_beastcaller_host_horn", class = "ranger", el = "mana", tier = 4, slot = "R", foes = { { 0, -16 }, { 5, -22 } }, press = { 3 }, aim = { 0, -18 }, seconds = 8,
		what = "rank after rank, at the horn",
		want = function(r)
			return { { r.share[1] > 0.4 and r.share[1] < 1.35, "they march where you aim", r.share[1] } }
		end,
		shots = { 0.6, 1.7, 3.6 }, words = { "The horn opens a gate behind you.", "Rank after rank marches out.", "Press: the rest go all at once." },
		eye = { 30, 18, 18 }, look = { 0, 4, -8 },
	})
	add({
		play = "pincer", form = "pincer", name = "Pack Circle", whose = "sc_beastcaller_pack_circle", class = "ranger", el = "mana", tier = 3, slot = "R", foes = { { 0, -14 }, { 3, -16 } }, aim = { 1, -15 }, press = { 0.8 }, seconds = 4,
		what = "from both sides",
		want = function(r)
			return { { r.share[1] > 0.35 and r.share[1] < 1.35, "they meet in the middle", r.share[1] } }
		end,
		shots = { 0.35, 0.7, 1.0 }, words = { "Small beasts run in from both sides.", "Press as they meet.", "And they pounce." },
		eye = { 20, 12, 12 }, look = { 0, 3, -10 },
	})
	-- ══ healers whose two moves of one kind are two kinds now ══
	add({
		play = "kneel", form = "decree", name = "Exorcism", whose = "sc_exorcist_exorcism", class = "healer", el = "holy", tier = 3, slot = "G", touch = "opened", foes = { { 0, -12 }, { 8, -14 }, { -8, -13 }, { 14, -22 }, { -14, -24 } }, seconds = 6,
		aim = function(t)
			local at = { { 0, -12 }, { 8, -14 }, { -8, -13 }, { 14, -22 }, { -14, -24 } }
			return at[math.min(5, 1 + math.floor(math.max(0, t - 0.1) / 0.4))]
		end,
		press = { 0.6, 1.0, 1.4, 1.8 },
		what = "one after another on their knees",
		want = function(r)
			return { { r.share[1] > 0.6 and r.share[1] < 1.35, "it kneels, and the light falls", r.share[1] }, { r.share[4] > 0.4 and r.share[5] > 0.4, "five of them, not three", r.share[5] } }
		end,
		shots = { 0.3, 1.9, 2.5 }, words = { "Point: a foe kneels.", "And the next, up to six.", "Then a sceptre of light falls on all." },
		eye = { 36, 22, 14 }, look = { 0, 5, -14 },
	})
	add({
		play = "street", form = "ring", name = "Song of the City", whose = "sc_choirwarden_song_of_the_city", class = "healer", el = "sound", tier = 6, slot = "G", foes = { { 0, -14 }, { 10, -20 }, { -9, -26 } }, friend = { 5, -4 }, hurt = 0.4, seconds = 9,
		walk = function(t)
			return { 0, -13 * math.min(t, 2.6) + 13 * math.max(0, t - 3) }
		end,
		what = "a whole street that rings",
		want = function(r)
			return { { r.friend > 5, "everyone near is healed", r.friend }, { r.share[1] > 0.4 and r.share[1] < 1.35, "and foes hear it", r.share[1] } }
		end,
		shots = { 0.6, 1.4, 1.95 }, words = { "Every step you take rings.", "It heals your team and hurts foes.", "Every fourth step: all of them again." },
		eye = { 46, 30, 16 }, look = { 0, 3, -14 },
	})
	add({
		play = "sun", form = "noon", name = "Radiant Judgement", whose = "radiant_judgement", class = "healer", el = "holy", tier = 5, slot = "G", touch = "mends", foes = { { 0, -22 }, { 9, -26 }, { -8, -20 } }, aim = { 0, -22 }, press = { 3.2 }, seconds = 7,
		what = "a sun over all of them, and down it comes",
		want = function(r)
			return { { r.share[1] > 0.3 and r.share[1] < 1.35, "it burns, then falls", r.share[1] } }
		end,
		shots = { 1.0, 2.9, 3.56 }, words = { "A sun hangs where you aim.", "It grows hotter all the time.", "Press: it falls." },
		eye = { 46, 28, 14 }, look = { 0, 10, -20 },
	})
	add({
		play = "dome", form = "rain", name = "Calm Water", whose = "calm_water", class = "healer", el = "water", tier = 2, slot = "T", touch = "mends", foes = { { 0, -9 }, { 7, -10 } }, friend = { 4, 3 }, struck = 2, press = { 4 }, hurt = 0.4, seconds = 7,
		what = "a small rain over the team",
		want = function(r)
			return { { (r.lost or 1) < 0.8, "blows are soft under it", r.lost } }
		end,
		shots = { 1.2, 4.3, 4.6 }, words = { "Cool rain falls round your team.", "Press: the rain turns.", "One wave sweeps foes out." },
		eye = { 22, 15, 18 }, look = { 0, 4, -2 },
	})
	add({
		play = "orchard", form = "grove", name = "Saint's Garden", whose = "sc_lifebinder_saint_garden", class = "healer", el = "life", tier = 4, slot = "T", foes = { { 0, -14 } }, friend = { 9, 6 }, press = { 5.4 }, hurt = 0.4, seconds = 9,
		walk = function(t)
			return if t < 0.3 then { 0, 0 } else { -3 * math.min(1, (t - 0.3) * 3), 1.8 * math.min(1, (t - 0.3) * 3) }
		end,
		what = "a small garden, and its fruit",
		want = function(r)
			return { { r.me > 1.5, "fruit mends you", r.me }, { r.friend > 1.5, "and your friend", r.friend } }
		end,
		shots = { 0.9, 2.6, 5.8 }, words = { "A small garden grows round you.", "Its fruit turns gold: walk to one.", "Press: it all falls." },
		eye = { 30, 20, 22 }, look = { 0, 3, -2 },
	})
	add({
		play = "garden", form = "light", name = "Green Mend", whose = "sc_lifebinder_green_mend", class = "healer", el = "life", tier = 3, slot = "T", foes = { { 1, -7 } }, friend = { -5, -3 }, aim = { 0, -8 }, hit = 0.3, hurt = 0.4, seconds = 9,
		what = "it grows as you strike",
		want = function(r)
			return { { r.me > 3 and r.friend > 3, "it mends you both", r.friend } }
		end,
		shots = { 0.6, 1.9, 4 }, words = { "Green light opens round you and mends.", "Strike a foe by it: it opens wider.", "It mends twice as much now." },
		eye = { 16, 15, 17 }, look = { 0, 2, -2 },
	})
	add({
		play = "paint", form = "rain", name = "Sun Shower", whose = "sun_shower", class = "healer", el = "holy", tier = 5, slot = "R", touch = "mends", foes = { { -9, -20 }, { 0, -17 }, { 9, -21 } }, friend = { 5, -5 }, hurt = 0.4, seconds = 4,
		aim = function(t)
			local k = math.clamp(t / 0.9, 0, 1)
			return { -13 + 26 * k, -20 }
		end,
		what = "a line of light over all of them",
		want = function(r)
			return { { math.min(r.share[1], r.share[2], r.share[3]) > 0.35, "it falls on all of them", r.share[1] }, { r.friend > 2, "and mends your team", r.friend } }
		end,
		shots = { 0.75, 1.32, 1.75 }, words = { "Draw a line on the floor with your aim.", "Warm light falls all along it.", "Foes burn, and your team mends." },
		eye = { 20, 17, 13 }, look = { 0, 3, -15 },
	})
	add({
		play = "windwall", form = "front", name = "Life Wave", whose = "life_wave", class = "healer", el = "life", tier = 5, slot = "R", touch = "mends", foes = { { 0, -12 }, { 6, -20 }, { -6, -16 } }, friend = { 4, -5 }, aim = { 0, -60 }, hurt = 0.4, seconds = 6,
		what = "a wall of life rolls out",
		want = function(r)
			return { { r.share[1] > 0.35 and r.share[1] < 1.35, "it sweeps them off", r.share[1] }, { r.friend > 2, "and mends your team", r.friend } }
		end,
		shots = { 0.6, 1.3, 2.3 }, words = { "A wave of life rolls out from behind you.", "It sweeps foes off.", "At the far end it breaks." },
		eye = { 34, 18, 14 }, look = { 0, 4, -22 },
	})
end
