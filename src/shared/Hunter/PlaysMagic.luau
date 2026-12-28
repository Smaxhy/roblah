--[[
	PLAYS OF SHOT AND SPELL (BitLeveling, ORIGINAL): a pack of Hunter/PlaysMore. What each does is in
	server/HunterLive/PlaysMagic, how it looks in client/PlayFxMagic.

	Each asks something else of whoever uses it: steer it, choose them, stand far off, draw it, keep a
	friend by you, feed it. A form's `ask` says what in one or two words (Hunter/MovePlay.sig: two moves
	are alike when they play alike AND ask alike).

	More of them are in Hunter/PlaysMagic2 and on; this file joins them.
]]
local PLAYS: { [string]: any } = {}

-- ══ sent out, and flown by your aim ══
PLAYS.guided = {
	name = "Steer it", like = "projectile", dmg = 1.15, timing = "again", ask = "steer",
	def = { duration = 2.6, tick = 0.1 },
	forms = {
		comet = { ask = "steer grow", def = { range = 60, radius = 6.5, speed = 31 }, words = "It flies where you aim and grows until it touches something. Press to burst it early." },
		bird = { timing = "lasts", ask = "steer through", def = { range = 60, width = 3.6, speed = 42 }, words = "It flies through everything and turns with your aim. Bring it round to hit them again." },
		swarm = { like = "storm", timing = "lasts", ask = "steer stay", def = { range = 46, radius = 6, speed = 18, duration = 4 }, words = "It goes where you aim and eats what is there. Each one it finishes makes it bigger." },
		pillar = { like = "field", timing = "lasts", ask = "steer friend", def = { range = 40, radius = 6, speed = 17, duration = 4, mercy = true, heals = true, healMul = 0.8, hot = true }, words = "Walk a pillar of light with your aim. Foes in it burn, friends in it mend." },
	},
}
-- ══ held: your aim goes over them, and each it touches is marked ══
PLAYS.locks = {
	name = "Mark them", like = "volley", dmg = 1.15, timing = "hold", ask = "sweep",
	def = { hold = 1.2, count = 6 },
	forms = {
		darts = { ask = "sweep many", def = { range = 55 }, words = "Hold and pass your aim over them: each is marked, six marks in all. Let go to loose one for every mark." },
		stars = { like = "smite", ask = "sweep group", def = { range = 46, splash = 4.5 }, words = "Hold and hang stars over whoever you aim at. Let go and they fall." },
		hands = { like = "implode", ask = "sweep drag", def = { range = 40, count = 5 }, words = "Hold and lay a claw on each you aim at. Let go: all are dragged to one place." },
		stitch = { like = "motes", ask = "sweep friend", def = { range = 40, mercy = true, heals = true, healMul = 1 }, words = "Hold and pass your aim over friends and foes, six stitches. Let go: friends mend, foes are hit." },
	},
}
-- ══ the farther, the harder ══
PLAYS.longshot = {
	name = "From far off", like = "lance", dmg = 1.15, timing = "press", ask = "far",
	def = {},
	forms = {
		lane = { ask = "far line", def = { range = 66, width = 3 }, words = "Goes through everything in line. The farther off they stand, the harder it hits." },
		far = { like = "piercer", timing = "wait", ask = "far one", def = { range = 80, width = 2.4 }, words = "One foe. Close by it does little; from far off nothing hits harder." },
		still = { like = "needle", timing = "again", ask = "far stand", def = { range = 70, width = 2, duration = 3 }, words = "Stand still and your aim steadies. Press again to shoot: the steadier, the harder." },
	},
}
-- ══ your aim draws a line on the floor ══
PLAYS.paint = {
	name = "Draw it", like = "eruption", dmg = 1.15, timing = "wait", ask = "draw",
	def = { draw = 1, count = 15 },
	forms = {
		burst = { def = { range = 48, radius = 4.4 }, words = "Draw a line with your aim for a second. It goes off all along it, hardest where you drew the most." },
		rain = { like = "rain", ask = "draw far", def = { range = 54, radius = 4.6 }, words = "Draw a line with your aim. Arrows fall all along it, most where you drew the most." },
		river = { like = "field", timing = "lasts", ask = "draw lure", def = { range = 40, radius = 3.8, stays = 4, tick = 0.4 }, words = "Draw a line with your aim. It lies there for four seconds and hurts whoever stands in it." },
		wall = { like = "wall", timing = "lasts", ask = "draw keep", def = { range = 34, radius = 3.4, stays = 4, tick = 0.2 }, words = "Draw a line with your aim. A wall stands up along it and throws back whoever comes to it." },
	},
}
-- ══ tied to a friend, or to a small light when there is none ══
PLAYS.bond = {
	name = "Tied to a friend", like = "renew", dmg = 1.1, timing = "lasts", ask = "friend",
	def = { duration = 6, range = 40 },
	forms = {
		give = { ask = "friend blows", def = { mercy = true, heals = true, healMul = 1 }, words = "Tie a light to a friend. Every blow you land mends you both. Alone, the light fights at your side." },
		step = { like = "blink", timing = "again", ask = "friend move", def = { range = 34, radius = 7, duration = 4, mercy = true, heals = true, healMul = 0.7 }, words = "Step to a friend and mend you both. Alone, step out and leave a light: press to step back to it." },
		share = { like = "ward", ask = "friend endure", def = { duration = 7, guards = true }, words = "Tie yourself to a friend. What strikes either is split between you, and half of it is lost." },
		fetch = { like = "implode", timing = "press", ask = "friend save", def = { range = 44, radius = 8, guards = true }, words = "Pull a friend out of the fight to your side, and guard them. Alone, the light pulls a foe." },
	},
}
-- ══ what is struck in it makes it grow, three sizes ══
PLAYS.garden = {
	name = "It grows", like = "field", dmg = 1.1, timing = "lasts", ask = "feed",
	def = { duration = 7, tick = 0.5 },
	forms = {
		light = { ask = "feed stay", def = { radius = 11, mercy = true, heals = true, healMul = 0.9, hot = true }, words = "A garden of light that mends whoever is in it. Every blow landed by it makes it grow, twice." },
		vines = { ask = "feed hold", def = { range = 40, radius = 10, stun = 0.7 }, words = "Thorns that grow twice as you strike what is in them. Each time they grow they hold everything." },
		frost = { ask = "feed slow", def = { range = 42, radius = 10, slow = 0.6 }, words = "A field of frost that spreads as you strike what is in it. At its full size all of it freezes." },
		coals = { ask = "feed burst", def = { range = 40, radius = 9 }, words = "Coals that flare up as you strike what stands on them. Strike on, and they burst and are gone." },
	},
}

local PACK: any = {
	plays = PLAYS,
	-- (what a slot says of it: twelve words at most)
	short = {
		["guided.comet"] = "Steer it with your aim. It grows until it touches.",
		["guided.bird"] = "Flies through them and turns with your aim. Bring it round.",
		["guided.swarm"] = "Goes where you aim and eats there. Kills make it bigger.",
		["guided.pillar"] = "Walk a pillar of light: foes burn, friends mend.",
		["locks.darts"] = "Hold, pass your aim over them, let go: one for each.",
		["locks.stars"] = "Hold and hang stars over them. Let go: they fall.",
		["locks.hands"] = "Hold and mark them. Let go: all are dragged together.",
		["locks.stitch"] = "Hold, aim at friends and foes. Let go: mend and hit.",
		["longshot.lane"] = "Through all in line. The farther off, the harder.",
		["longshot.far"] = "One foe. The farther off it stands, the harder.",
		["longshot.still"] = "Stand still to steady it, then press to shoot.",
		["paint.burst"] = "Draw a line with your aim. It bursts all along it.",
		["paint.rain"] = "Draw a line with your aim. Arrows fall all along it.",
		["paint.river"] = "Draw a line. It lies there and hurts whoever stands in it.",
		["paint.wall"] = "Draw a line. A wall stands up and throws them back.",
		["bond.give"] = "Tie a light to a friend: your blows mend you both.",
		["bond.step"] = "Step to a friend and mend both. Alone: press to return.",
		["bond.share"] = "Split every blow with a friend. Half of it is lost.",
		["bond.fetch"] = "Pull a friend to your side and guard them.",
		["garden.light"] = "It mends you, and grows with every blow you land by it.",
		["garden.vines"] = "Thorns. Strike what is in them: they grow and hold.",
		["garden.frost"] = "Frost. Strike what is in it: it spreads, then freezes all.",
		["garden.coals"] = "Coals. Strike what is on them: they flare, then all burst.",
	} :: { [string]: string },
	carry = {} :: { [string]: boolean },
	moves = {
		-- the first hour: a Mage's, a Ranger's, a Healer's
		mana_bolt = "guided comet",
		fire_arrow = "guided bird",
		pillar_of_light = "guided pillar",
		multishot = "locks darts",
		mend = "locks stitch",
		piercing_arrow = "longshot lane",
		arrow_rain = "paint rain",
		venom_spray = "paint river",
		soothing_light = "bond give",
		light_step = "bond step",
		sanctuary = "garden light",
	} :: { [string]: string },
}
-- the rest of the pack, a file for every few plays
for _, name in { "PlaysMagic2", "PlaysMagic3", "PlaysMagic4", "PlaysMagic5", "PlaysMagic6", "PlaysMagic7", "PlaysMagic8" } do
	local more = require(script.Parent:WaitForChild(name)) :: any
	for _, part in { "plays", "short", "carry", "moves" } do
		for key, v in more[part] or {} do
			assert(PACK[part][key] == nil, name .. ": " .. part .. " " .. key .. " is there already")
			PACK[part][key] = v
		end
	end
end

return PACK
