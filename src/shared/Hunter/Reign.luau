--[[
	WHAT ONLY ONE MONARCH CAN DO (BitLeveling, ORIGINAL game content). Plain data, no Roblox globals.

	Each subclass (Hunter/Subclasses) has one thing nobody else has: blades left standing, roots that
	drink. It starts small with the first class upgrade and is whole with the crown:

	  S+     what the end of a string of blows does
	  SS+    a second rule on top
	  SSS+   the Monarch: more of it, a cost, and six moves that all use it

		Reign.byId[subclass] = {
		    id        the Monarch's id (Hunter/Subclasses)
		    name      what the thing is called
		    steps     { S+, SS+, SSS+ }: said in the class upgrade panel and at the crowning
		    cost      its weakness, said plainly
		    how       two or three short lines for the first time you hold it
		    hud       { kind = "pips" | "bar", label, color }: the one small widget (client/UI/ReignHud)
		    max       how much of it each step holds
		    moves     { [move id] = "form" }, crown = { [move id] = "form" }   (which of its moves play how)
		    play      its forms, as Hunter/MovePlay writes them; crownPlay the ultimate's
		}
		Reign.join(MovePlay, MovePlays)   puts the plays and the moves' rows where Abilities reads them
		Reign.PLAY(id), Reign.CROWN(id)   the plays' names: "reign_edges", "reign_edges_crown"

	What it does is server/HunterLive/Reigns; what it looks like is client/ReignFx. A move's damage is
	its own share and nothing more: what its blades or roots do later is part of it, played well.
]]
local Reign = {}
local byId: { [string]: any } = {}
Reign.byId = byId

-- ══ FIGHTER: standing blades ═════════════════════════════════════════════════
byId.blade_master = {
	id = "edges",
	name = "Standing Blades",
	steps = {
		"The end of a light string leaves a blade standing behind your foe (3 at most). The end of a heavy string calls them all back to your hand, through whatever is in the way.",
		"Up to 6 blades, and those your strings leave cut half as deep again. Dodge beside one and it throws itself at the nearest foe, and the dodge comes back.",
		"Up to 10 blades, and six moves that place them, jump to them, cut along them and hide behind them.",
	},
	cost = "Your steel is out there, not on you: each blade standing makes blows hurt you 2% more.",
	how = { "Light strings leave blades.", "Heavy strings call them home.", "Put your foe between you and them." },
	hud = { kind = "pips", label = "BLADES", color = { 205, 222, 255 } },
	max = { 3, 6, 10 },
	moves = {
		mo_edges_edge_of_edges = "cuts",
		mo_edges_ten_thousand_steps = "steps",
		mo_edges_blade_prison = "prison",
		mo_edges_every_blade_bows = "bow",
		mo_edges_horizon_draw = "line",
	},
	crown = { mo_edges_thousand_edge_verdict = "verdict" },
	play = {
		name = "Standing blades", like = "slash", dmg = 1.2, timing = "press", ask = "place",
		def = {},
		forms = {
			cuts = { def = { range = 13, arc = 0 }, words = "Three cuts, and two blades left standing behind them. The heavy end of a string calls them back through your foes." },
			steps = { like = "dash", timing = "again", ask = "move", def = { range = 46, width = 5, presses = 3, window = 2.2 }, words = "Step to the standing blade nearest your aim, cutting everything on the way, and take it back. Press again for the next one. With none standing: a short dash that leaves one where you were." },
			prison = { like = "bind", timing = "wait", ask = "aim", def = { range = 42, radius = 8, stun = 2.2 }, words = "Five blades land round the foe you aim at and hold it. They stay standing." },
			bow = { like = "ward", timing = "lasts", ask = "read", def = { duration = 7, radius = 20 }, words = "Two blades drop beside you, and every blade standing turns to guard you: each takes one blow and breaks, and cuts whoever struck." },
			line = { like = "lance", ask = "aim", def = { range = 80, width = 3 }, words = "One long cut to where you aim, then another that runs from blade to blade, through all of them. Where you left them is where it goes." },
		},
	},
	crownPlay = {
		name = "Every blade at once", like = "cataclysm", dmg = 1.6, timing = "wait", ask = "place",
		def = {},
		forms = {
			verdict = { def = { radius = 60, delay = 2.2, cdMul = 1.5 }, words = "Your blades rise over the whole district. Three waves fall, and then every one comes home at once. The more were standing, the harder it lands. Afterwards your hands are empty: no new blades for six seconds." },
		},
	},
}

-- ══ HEALER: roots that drink ═════════════════════════════════════════════════
byId.lifebinder = {
	id = "bloom",
	name = "Living Roots",
	steps = {
		"The end of a string plants roots under your foe. They hurt what stands in them, and you drink: Health back for every foe they hold, wherever you are nearby.",
		"Two patches of roots. Health you drink past full grows into bark, which takes blows before you do.",
		"Six patches, thick bark, and six moves paid for in blood. The roots pay you back, if you keep foes standing in them.",
	},
	cost = "Your moves cost Health. They can never kill you, but close to the end they come out weaker.",
	how = { "Moves cost Health.", "Roots under foes give it back.", "Full Health grows bark." },
	hud = { kind = "bar", label = "BARK", color = { 128, 240, 122 } },
	max = { 1, 2, 6 },
	bark = { 0, 0.15, 0.4 }, -- (the most bark, as a share of Health)
	drink = { 0.003, 0.004, 0.005 }, -- (Health back each half second for each foe held)
	moves = {
		mo_bloom_thorned_bloom = "seed",
		mo_bloom_petal_road = "road",
		mo_bloom_evergreen_grove = "grove",
		mo_bloom_root_prison = "bound",
		mo_bloom_bloom_unending = "bark",
	},
	crown = { mo_bloom_city_in_bloom = "city" },
	play = {
		name = "Living roots", like = "projectile", dmg = 1.2, timing = "lasts", ask = "place",
		def = { heals = false },
		forms = {
			seed = { ask = "aim", def = { range = 46, radius = 8, duration = 6, blood = 0.03 }, words = "Costs a little Health. A seed bursts in the foe you aim at, and roots spread from it that drink for you." },
			road = { like = "dash", ask = "move", def = { range = 26, width = 5, duration = 6, blood = 0.03 }, words = "Costs a little Health. Run on petals, and roots grow all along your path: a line that drinks from foes and mends friends." },
			grove = { like = "field", timing = "again", def = { range = 40, radius = 16, duration = 9, blood = 0.07 }, words = "Costs Health. A grove grows where you aim and drinks for you. Press again to reap it: all it had left comes at once, half of it as Health." },
			bound = { like = "bind", ask = "aim", def = { range = 40, radius = 12, duration = 5, stun = 2, blood = 0.05 }, words = "Costs Health. Roots tie up to four foes together. While they hold, a blow on one is felt by the others." },
			bark = { like = "ward", timing = "again", ask = "read", def = { radius = 12, duration = 8, blood = 0.15 }, words = "Pay blood and grow twice as much bark. Press again to burst it: thorns fly out, and what was left becomes Health for everyone near you." },
		},
	},
	crownPlay = {
		name = "The district in bloom", like = "cataclysm", dmg = 1.6, timing = "lasts", ask = "place",
		def = { heals = false },
		forms = {
			city = { def = { radius = 60, duration = 8, stun = 2, blood = 0.2, cdMul = 1.5 }, words = "Costs a fifth of your Health. Roots come up under every foe in the district and hold them, and drink for eight seconds. Then all of it flowers at once." },
		},
	},
}

-- (the rest of them: Hunter/ReignsMore)
for sub, r in require(script.Parent:WaitForChild("ReignsMore")) do
	byId[sub] = r
end

function Reign.PLAY(id: string): string
	return "reign_" .. id
end
function Reign.CROWN(id: string): string
	return "reign_" .. id .. "_crown"
end
function Reign.join(MovePlay: any, MovePlays: any)
	local Forms = require(script.Parent:WaitForChild("Forms")) :: any -- (what the form alone has)
	Forms.join(MovePlay, MovePlays)
	for _, r in byId do
		for name, play in { [Reign.PLAY(r.id)] = r.play, [Reign.CROWN(r.id)] = r.crownPlay } do
			MovePlay.PLAYS[name] = play
			for id, form in if play == r.play then r.moves else r.crown do
				MovePlays[id] = name .. " " .. form
			end
		end
	end
end
-- the step a class upgrade gives, in words
function Reign.step(sub: string?, tier: number): string?
	local r = sub and byId[sub]
	return r and r.steps[math.clamp(tier, 1, 3)] or nil
end

return Reign
