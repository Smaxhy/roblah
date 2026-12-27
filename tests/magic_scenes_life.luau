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
end
