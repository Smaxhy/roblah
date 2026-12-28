--[[
	WEAPON TECHNIQUES (BitLeveling, ORIGINAL game content): a third set of skills for every one
	of the ninety weapon families ("wt_<family>_<slug>"), on top of the arts (Abilities_Weapons)
	and the arts II (Abilities_More). Merged into Hunter/Abilities in its own row form.

	Each family gets three, each opened by the WEAPON'S LEVEL (Hunter/WeaponLevels: 4, 8 and 14)
	and by RANK (the move's tier, as every move): a light one (Q or E, D-rank), a power or guard
	one (R or T, C-rank) and an ultimate (G, A-rank, which also needs Weapon Mastery).

	They are made to fit how the family fights (Hunter/WeaponGrips: its M1, its reach, its width,
	its range): a spear's reach a long thin line, a mace's a short wide slam, a bow's its range,
	a healer's weapon mends. Each fighting style has two of each kind, picked by the family's
	place in Weapons.FAMILY_ORDER, so families of one style don't all share the same three.

	The server's trait set says "@wlvGate" and "@wlv<n>" for the level of the weapon in hand
	(server/HunterLive traitSet); Abilities.usable checks ab.wlevel against it, and
	Abilities.lockReason says "Weapon level n".
]]

local Weapons = require(script.Parent:WaitForChild("Weapons"))
local WeaponGrips = require(script.Parent:WaitForChild("WeaponGrips"))

local MASTERY = "sk_weapon_mastery"
local LEVELS = { 4, 8, 14 }

local function called(name: string): string
	local last = string.match(name, "(%a+)$") or name
	if string.sub(last, -1) == "s" and string.sub(last, -2) ~= "us" then
		return name
	end
	return (if string.find("AEIOU", string.sub(name, 1, 1), 1, true) then "an " else "a ") .. name
end

local function r1(x: number): number
	return math.floor(x * 10 + 0.5) / 10
end

-- the fighting styles: each is { light = { a, b }, mid = { a, b }, big = { a, b } }, an entry
-- { slug, name, slot, shape, desc, extras(grip) }
local STYLES = {}
STYLES.blade = {
	light = {
		{ "edge_rush", "Edge Rush", "Q", "strike", "Three fast cuts on the closest foe.", function(g) return { hits = 3, range = r1(g.reach + 2) } end },
		{ "drawing_cut", "Drawing Cut", "E", "dash", "Dash past them and cut on the way.", function(g) return { range = r1(g.reach * 2.4), width = 4 } end },
	},
	mid = {
		{ "wide_arc", "Wide Arc", "R", "cone", "One wide cut across the whole front.", function(g) return { range = r1(g.reach * 1.6), arc = 0.35 } end },
		{ "rising_edge", "Rising Edge", "R", "slash", "Cut upward and throw them off their feet.", function(g) return { range = r1(g.reach + 3), launch = true } end },
	},
	big = {
		{ "edge_storm", "Edge Storm", "G", "orbit", "Spin with the blade out for three seconds.", function(g) return { radius = r1(g.reach + 4), duration = 3 } end },
		{ "far_cut", "Far-Reaching Cut", "G", "wave", "A cut that runs far down the street.", function(g) return { range = r1(g.reach * 5), width = 6 } end },
	},
}
STYLES.heavy = {
	light = {
		{ "crushing_blow", "Crushing Blow", "Q", "strike", "Two heavy blows that knock them back.", function(g) return { hits = 2, knock = 30, range = r1(g.reach + 2) } end },
		{ "jump_in", "Jump In", "E", "leap", "Jump in and land weapon first.", function(g) return { range = 24, radius = r1(g.reach) } end },
	},
	mid = {
		{ "ground_slam", "Ground Slam", "R", "shockwave", "Slam the ground; everything close is thrown.", function(g) return { radius = r1(g.reach * 1.8), stun = 0.4 } end },
		{ "guard_crack", "Guard Crack", "R", "strike", "One blow that cracks their guard open.", function(g) return { hits = 1, power = 1.3, expose = true, duration = 4, range = r1(g.reach + 2) } end },
	},
	big = {
		{ "quake_blow", "Quake Blow", "G", "spikes", "Bring it down; the street splits ahead.", function(g) return { range = r1(g.reach * 4), width = 7, stun = 0.8 } end },
		{ "sky_drop", "Sky Drop", "G", "smite", "Leap high and drop on one foe.", function(g) return { aerial = true, stun = 1, radius = r1(g.reach) } end },
	},
}
STYLES.pole = {
	light = {
		{ "long_thrust", "Long Thrust", "Q", "lance", "One straight thrust through a whole line.", function(g) return { range = r1(g.reach * 2), width = r1(g.width or 3) } end },
		{ "vaulting_charge", "Vaulting Charge", "E", "dash", "Charge forward, point first.", function(g) return { range = r1(g.reach * 2.5), width = r1((g.width or 3) + 1) } end },
	},
	mid = {
		{ "ring_sweep", "Ring Sweep", "R", "nova", "Sweep the haft round you in a full ring.", function(g) return { radius = r1(g.reach) } end },
		{ "pinning_strike", "Pinning Strike", "R", "strike", "Three thrusts that pin them in place.", function(g) return { hits = 3, range = r1(g.reach + 1), slow = 0.5, slowFor = 2 } end },
	},
	big = {
		{ "skewer_line", "Skewer Line", "G", "needle", "A thrust so fast it pierces the street.", function(g) return { range = r1(g.reach * 7) } end },
		{ "falling_point", "Falling Point", "G", "leap", "Leap up and come down point first.", function(g) return { range = 36, radius = r1(g.reach * 0.9), stun = 0.8 } end },
	},
}
STYLES.quick = {
	light = {
		{ "flurry", "Flurry", "Q", "strike", "Five quick hits on the closest foe.", function(g) return { hits = 5, range = r1(g.reach + 2) } end },
		{ "slip_behind", "Slip Behind", "E", "blink", "Step behind them in a blink.", function(_g) return { range = 18 } end },
	},
	mid = {
		{ "weak_spot", "Weak Spot", "R", "strike", "Find the soft spot and hit it twice.", function(g) return { hits = 2, power = 1.25, range = r1(g.reach + 2) } end },
		{ "low_whirl", "Low Whirl", "R", "nova", "Spin low and hit everything close.", function(g) return { radius = r1(g.reach + 3) } end },
	},
	big = {
		{ "thousand_hits", "Thousand Hits", "G", "strike", "So many hits they blur into one.", function(g) return { hits = 10, range = r1(g.reach + 3) } end },
		{ "shadow_pass", "Shadow Pass", "G", "chain", "Pass through every foe nearby, one by one.", function(_g) return { range = 30, chains = 5, jump = 16 } end },
	},
}
STYLES.lash = {
	light = {
		{ "crack", "Crack", "Q", "lance", "A sharp crack that reaches far.", function(g) return { range = r1(g.reach * 1.8), width = 2.5 } end },
		{ "snare", "Snare", "E", "implode", "Wrap them up and pull them in.", function(g) return { range = r1(g.reach * 2), radius = 8 } end },
	},
	mid = {
		{ "coil_sweep", "Coil Sweep", "R", "cone", "Sweep the whole front in one lash.", function(g) return { range = r1(g.reach * 1.4), arc = 0.3 } end },
		{ "binding_lash", "Binding Lash", "R", "strike", "Lash twice and slow them down.", function(g) return { hits = 2, slow = 0.5, slowFor = 3, range = r1(g.reach) } end },
	},
	big = {
		{ "lash_storm", "Lash Storm", "G", "orbit", "Whirl it round you; nothing gets close.", function(g) return { radius = r1(g.reach + 2), duration = 3 } end },
		{ "chain_lash", "Chain Lash", "G", "chain", "Lash from foe to foe down the street.", function(g) return { range = r1(g.reach * 3), chains = 5, jump = 14 } end },
	},
}
STYLES.shield = {
	light = {
		{ "shield_rush", "Shield Rush", "E", "dash", "Shield up, run through the line.", function(_g) return { range = 22, width = 6, knock = 40 } end },
		{ "stunning_bash", "Stunning Bash", "Q", "strike", "One hard bash that stuns.", function(g) return { hits = 1, stun = 0.6, range = r1(g.reach + 2) } end },
	},
	mid = {
		{ "brace", "Brace", "T", "ward", "Brace behind it; blows land soft.", function(_g) return { duration = 5 } end },
		{ "shield_call", "Shield Call", "T", "taunt", "Bang it; every foe near comes to you.", function(_g) return { radius = 26, duration = 4 } end },
	},
	big = {
		{ "moving_fortress", "Moving Fortress", "G", "dome", "Raise it over everyone near you.", function(_g) return { radius = 20, duration = 6 } end },
		{ "shield_crash", "Shield Crash", "G", "shockwave", "Drive it down; everything near goes flying.", function(_g) return { radius = 18, stun = 1 } end },
	},
}
STYLES.ranged = {
	light = {
		{ "triple_shot", "Triple Shot", "Q", "volley", "Three shots at once in a tight fan.", function(g) return { count = 3, arc = 0.4, range = g.range or 80 } end },
		{ "step_back", "Step Back Shot", "E", "blink", "Hop back and shoot as you land.", function(_g) return { back = true, range = 16, radius = 6, hit = 0.6 } end },
	},
	mid = {
		{ "piercing_shot", "Piercing Shot", "R", "needle", "One shot through every foe in a line.", function(g) return { range = g.range or 80 } end },
		{ "shot_rain", "Shot Rain", "R", "rain", "Shots fall on the spot you aim at.", function(g) return { range = r1((g.range or 80) * 0.6), radius = 12 } end },
	},
	big = {
		{ "storm_volley", "Storm Volley", "G", "volley", "A fan of shots fills the whole front.", function(g) return { count = 9, arc = 1.1, range = g.range or 80 } end },
		{ "marked_shot", "Marked Shot", "G", "smite", "Mark one foe, then hit it very hard.", function(g) return { range = g.range or 80, power = 1.3 } end },
	},
}
STYLES.magic = {
	light = {
		{ "quick_bolt", "Quick Bolt", "Q", "projectile", "A fast bolt at the nearest foe.", function(g) return { range = g.range or 100 } end },
		{ "mana_step", "Mana Step", "E", "blink", "Step a short way in a flash.", function(_g) return { range = 22 } end },
	},
	mid = {
		{ "mana_burst", "Mana Burst", "R", "pillar", "A burst of mana where you aim.", function(g) return { range = r1((g.range or 100) * 0.5), radius = 10 } end },
		{ "focused_beam", "Focused Beam", "R", "lance", "A straight beam through every foe in line.", function(g) return { range = r1((g.range or 100) * 0.7) } end },
	},
	big = {
		{ "spell_storm", "Spell Storm", "G", "storm", "A storm of magic over the spot you aim at.", function(g) return { range = r1((g.range or 100) * 0.6), radius = 18 } end },
		{ "falling_star", "Falling Star", "G", "meteor", "Call down a burning star.", function(g) return { range = r1((g.range or 100) * 0.6), radius = 16 } end },
	},
}
STYLES.heal = {
	light = {
		{ "quick_mend", "Quick Mend", "Q", "motes", "Close the small wounds of everyone near.", function(_g) return { radius = 18 } end },
		{ "bright_bonk", "Bright Bonk", "Q", "smite", "Bonk a foe with a flash of light.", function(_g) return { range = 30 } end },
	},
	mid = {
		{ "healing_veil", "Healing Veil", "T", "renew", "A veil that keeps mending those near.", function(_g) return { radius = 22 } end },
		{ "clear_light", "Clear Light", "T", "cleanse", "Wash away what ails everyone near.", function(_g) return { radius = 22 } end },
	},
	big = {
		{ "sanctum", "Sanctum", "G", "dome", "Light over everyone near; blows land soft.", function(_g) return { radius = 22, heals = true, healMul = 0.4 } end },
		{ "second_dawn", "Second Dawn", "G", "motes", "A great light that mends everyone near.", function(_g) return { radius = 34 } end },
	},
}

-- which style a family fights in, from its M1 (Hunter/WeaponGrips)
local STYLE_OF = {
	slash = "blade", cleave = "blade", dual = "blade",
	chop = "heavy", smash = "heavy",
	thrust = "pole", lance = "pole", polearm = "pole",
	stab = "quick", punch = "quick",
	lash = "lash",
	bash = "shield",
	shot = "ranged", throw = "ranged",
	cast = "magic", gust = "magic",
	heal = "heal",
}
local CLASS_ELEMENT = { fighter = "physical", mage = "mana", assassin = "physical", tanker = "earth", ranger = "wind", healer = "holy" }

local Techniques = { STYLES = STYLES, STYLE_OF = STYLE_OF, LEVELS = LEVELS }

function Techniques.styleOf(family: string): string
	local g = WeaponGrips.of(family)
	if g.heal then
		return "heal"
	end
	return STYLE_OF[g.m1 or "slash"] or "blade"
end

-- the element a family's arts already use (its first art set), else its class's
local elementOf: { [string]: string } = {}
pcall(function()
	local first = require(script.Parent:WaitForChild("Abilities_Weapons")) :: any
	for _, set in first.sets or {} do
		if set.base and set.base.family and set.base.element then
			elementOf[set.base.family] = elementOf[set.base.family] or set.base.element
		end
	end
end)

-- (one that plays in a way of its own is called what it does, not what its style's others are: a "Piercing
-- Shot" that circles its foe would only puzzle whoever reads it. Which plays how: Hunter/MovePlays)
local NAMED: { [string]: string } = {
	wt_shuriken_piercing_shot = "Circling Star",
	wt_boomerang_piercing_shot = "Round Flight",
	wt_twinorbs_focused_beam = "Circling Orb",
	wt_throwingaxes_triple_shot = "Circling Axe",
	wt_chakram_piercing_shot = "Closing Rings",
	wt_prism_focused_beam = "Closing Light",
	wt_sling_piercing_shot = "Great Slingstone",
	wt_runestones_focused_beam = "Great Runestone",
	wt_bolas_piercing_shot = "Three Iron Weights",
	wt_tablet_focused_beam = "Falling Tablets",
	wt_sling_triple_shot = "Three Heavy Stones",
	wt_javelin_triple_shot = "Javelin in the Sky",
	wt_sling_storm_volley = "Stone Out of the Sky",
	wt_crossbow_piercing_shot = "Throwback Bolt",
	wt_staff_mana_step = "Running Lances",
	wt_prism_mana_step = "Running Light",
	wt_orb_mana_step = "Orb Rush",
	wt_runestones_mana_step = "Runestone Rush",
	wt_tablet_mana_step = "Rune Road",
	wt_quill_mana_step = "Written Road",
	wt_javelin_storm_volley = "Javelin Run",
	wt_boomerang_storm_volley = "Boomerang Gale",
	wt_warfan_falling_star = "Great Fan Gale",
	wt_twinorbs_quick_bolt = "Answering Orbs",
	wt_crystal_quick_bolt = "Crystal Shell",
	wt_wand_quick_bolt = "Three Taps",
	wt_warfan_quick_bolt = "Turning Wind",
	wt_hourglass_quick_bolt = "Sinking Sand",
	wt_twinorbs_falling_star = "Stars in Line",
	wt_orb_focused_beam = "Burning Stare",
}
Techniques.NAMED = NAMED

local sets = {}
local order = Weapons.FAMILY_ORDER or {}
for i, fam in order do
	local f = Weapons.FAMILIES[fam]
	if not f then
		continue
	end
	local g = WeaponGrips.of(fam)
	local style = STYLES[Techniques.styleOf(fam)]
	-- (two of each kind per style: the family's place picks which, three bits of it)
	local pick = {
		style.light[(i % 2) + 1],
		style.mid[(math.floor(i / 2) % 2) + 1],
		style.big[(math.floor(i / 4) % 2) + 1],
	}
	local tiers = { 2, 3, 5 }
	local rows = {}
	for k, e in pick do
		local ex = e[6](g)
		ex.wlevel = LEVELS[k]
		if tiers[k] >= 5 then
			ex.unlock = MASTERY
		end
		local id = "wt_" .. fam .. "_" .. e[1]
		table.insert(rows, { id, NAMED[id] or f.name .. " " .. e[2], e[3], tiers[k], e[4], e[5], ex })
	end
	table.insert(sets, {
		base = { class = "any", classes = { f.class }, family = fam, familyName = called(f.name), group = "weapon", element = elementOf[fam] or CLASS_ELEMENT[f.class] or "physical" },
		rows = rows,
	})
end

Techniques.sets = sets
return Techniques
