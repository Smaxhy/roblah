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
		eye = { 8, 6, -9 }, look = { 0, 2.5, 0 },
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
end
