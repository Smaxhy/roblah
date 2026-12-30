--[[
	PLAYS OF MENDING, the first part (BitLeveling, ORIGINAL): what a Healer has on the keys in the first
	hours, and what every Hunter may learn of it. Joined by Hunter/PlaysMagic; what each does is in
	server/HunterLive/PlaysMagic4, how it looks in client/PlayFxMagic4.

	A heal here is something you do: stand still for it, run past them with it, hold it on them, breathe with
	it, catch it. And each is worth pressing with nobody hurt: what can't mend guards, or strikes.
]]
local PLAYS: { [string]: any } = {}

-- ══ it goes on as long as you stand still ══
PLAYS.poise = {
	name = "Stand still for it", like = "motes", dmg = 1.05, timing = "again", ask = "stand still",
	def = { mercy = true, heals = true },
	forms = {
		wrap = { def = { range = 13, radius = 8, healMul = 0.85 }, words = "Stand still: each turn of the bandage mends more, you or the friend beside you. Step away and it tears. The last one snaps at foes close by." },
	},
}
-- ══ you run, and whoever you pass gets your wind ══
PLAYS.windrun = {
	name = "Run past them", like = "haste", dmg = 1.7, timing = "again", ask = "run past",
	def = { mercy = true, heals = true },
	forms = {
		pass = { def = { range = 20, radius = 6.5, duration = 5, healMul = 0.8 }, words = "You run like the wind. Each friend you pass runs with you and mends; each foe you pass is spun round. Press: one long leap." },
	},
}
-- ══ a line you hold on somebody; it runs on to the next ══
PLAYS.lifeline = {
	name = "Hold the line", like = "needle", dmg = 1.15, timing = "hold", ask = "stay on friends",
	def = { mercy = true, heals = true },
	forms = {
		chain = { def = { range = 34, hold = 2.6, tick = 0.2, healMul = 0.7 }, words = "Hold a line of green light on a friend or a foe. Keep it there and it runs on to the next, and the next: friends on it mend, foes burn." },
	},
}
-- ══ in time with it ══
PLAYS.pace = {
	name = "In time with it", like = "cleanse", dmg = 1.1, timing = "again", ask = "rhythm",
	def = { mercy = true, heals = true },
	forms = {
		breath = { def = { radius = 18, duration = 3.1 }, words = "Three rings close on you, one after another. Press as each one shuts: a deep breath, and all of you mend. In time with all three, your heads are clear." },
	},
}
-- ══ a dome with a will of its own ══
PLAYS.dome = {
	name = "A dome", like = "dome", dmg = 1.6, timing = "again", ask = "stay inside",
	def = { shelter = true, guards = true, allies = true },
	forms = {
		keepout = { def = { radius = 12, duration = 5.5 }, words = "A dome of light throws every foe out, and throws them back when they try again. Stay inside and blows land softer. Press: it bursts outward." },
	},
}
-- ══ a foe that is yours for a moment ══
PLAYS.mercy = {
	name = "Mercy", like = "curse", dmg = 1.4, timing = "again", ask = "turn foe",
	def = { mercy = true, heals = true },
	forms = {
		seal = { def = { range = 45, radius = 11, duration = 5, healMul = 0.55 }, words = "Seal a foe with light: it fights for you, and each of its blows mends whoever is hurt most. Press: the seal breaks. A boss only strikes softer." },
	},
}
-- ══ as it was ══
PLAYS.rewind = {
	name = "As it was", like = "renew", dmg = 1.4, timing = "again", ask = "after hurt",
	def = { mercy = true, heals = true },
	forms = {
		wounds = { def = { radius = 18, duration = 3.2, healMul = 1.5 }, words = "The clock runs back: what you and your friends lost in the last six seconds flows back in. Nothing lost? Then it is a skin of light. Press: all of it at once." },
	},
}
-- ══ light to be picked ══
PLAYS.harvest = {
	name = "Gather the light", like = "nova", dmg = 1.6, timing = "again", ask = "pick up",
	def = { mercy = true, heals = true },
	forms = {
		burst = { def = { radius = 14, duration = 6, healMul = 0.6 }, words = "Light bursts out of you. A spark hangs where each foe was hit: walk through it and mend, you or a friend. Press: they all fly to you, through whoever is in the way." },
	},
}

local PACK = {
	plays = PLAYS,
	short = {
		["poise.wrap"] = "Stand still: each turn mends more. Walk and it tears.",
		["windrun.pass"] = "Run past friends: they run and mend. Press: one long leap.",
		["lifeline.chain"] = "Hold it on somebody: it runs on. Friends mend, foes burn.",
		["pace.breath"] = "Press as each ring shuts: a deep breath mends you all.",
		["dome.keepout"] = "A dome that throws foes out. Press: it bursts outward.",
		["mercy.seal"] = "A foe fights for you, and its blows mend. Press: it breaks.",
		["rewind.wounds"] = "What you just lost flows back. Press: all at once.",
		["harvest.burst"] = "Each foe hit leaves a spark. Walk through it, or call them.",
	} :: { [string]: string },
	carry = { poise = true, windrun = true, pace = true, dome = true, rewind = true } :: { [string]: boolean },
	moves = {
		first_aid = "poise wrap",
		helping_wind = "windrun pass",
		mending_arts_mending_beam = "lifeline chain",
		clear_mind = "pace breath",
		barrier = "dome keepout",
		mercy_seal = "mercy seal",
		regeneration = "rewind wounds",
		radiant_burst = "harvest burst",
	} :: { [string]: string },
}
-- (the rest of what mends, sings, calls and guards, a file for every few plays)
for _, name in { "PlaysBloom", "PlaysSongs", "PlaysHosts", "PlaysHoly", "PlaysCraft", "PlaysWard", "PlaysTimber", "PlaysGrave" } do
	local more = require(script.Parent:WaitForChild(name)) :: any
	for _, part in { "plays", "short", "carry", "moves" } do
		for key, v in more[part] or {} do
			assert((PACK :: any)[part][key] == nil, name .. ": " .. part .. " " .. key .. " is there already")
			;(PACK :: any)[part][key] = v
		end
	end
	-- (one more way to play what another file has: "pace.round")
	for key, form in more.forms or {} do
		local play, name_ = string.match(key, "^([%w_]+)%.([%w_]+)$")
		assert(play and PACK.plays[play] and PACK.plays[play].forms[name_] == nil, name .. ": " .. key)
		PACK.plays[play].forms[name_] = form
	end
end

return PACK
