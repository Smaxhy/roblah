--[[
	THE ARCH MONARCH (BitLeveling, ORIGINAL). The last thing a Hunter can become, and a secret one: six wings,
	one of every element. It is a form like the others (Hunter/Forms, tier 4: Z), above every crown.

	WHO: only the Leveler (Rank Day: the orb could not read them), at Hunter Level 700, with a crown at SSS+,
	after the last act of the Measure. Then six bosses, each brought down while the crown's own form is on:
	every one of them lights a wing. Kept with the life: life.hlArch = { n } or { open, seen }.

	WHILE IT IS ON (a full minute):
	  - EVERY BLOW: a wing strikes with your hand, a cut of the next element right through whoever is before you;
	    the end of a string goes all the way round, and a feather of every lit wing flies after the foes near you
	  - NOTHING STOPS THEM: less than half of a blow gets through (two fifths), they mend all the while, and once in each form the wings
	    close round them where they would have fallen (Arch.STAND)
	  - Q, E, R each hold TWO elements and turn over after every cast: sand / stone, ice / water, fire / leaf
	  - each element that was used lights its wing. All six lit: G becomes SIX LIVING LANDS, ready at once
	    (before that, G is the crown's own ultimate)
	  - T: up into the clouds, the wings shut, and down like a comet. Harder for each wing that is lit
	  - under the open sky they can fly, whatever their class
	The first time it plays as a film (client/Films, "sixwings"), then it is a second and a half like any form.

		Arch.KINDS                       the elements in the order of the wings
		Arch.KEYS[slot] = { kind, kind }, Arch.MOVE[kind] = the move's id, Arch.LANDS, Arch.DIVE
		Arch.needs(life, level, up, over) -> { { say, ok } }, all ok?        what is still missing
		Arch.of(life) -> "open" | "asleep"
	The server: HunterLive/Arch. The client: ArchFx.
]]
local Arch = {}

Arch.NAME = "Arch Monarch"
Arch.TITLE = "The Arch Monarch"
Arch.TIER = 4
Arch.KINDS = { "sand", "water", "ice", "fire", "leaf", "stone" } -- (client/Films/SixWings has them in this order)
Arch.WORD = { sand = "Sand", water = "Water", ice = "Ice", fire = "Fire", leaf = "Leaf", stone = "Stone" }
Arch.GLOW = {
	sand = { 255, 206, 120 }, water = { 90, 206, 255 }, ice = { 190, 238, 255 },
	fire = { 255, 128, 40 }, leaf = { 134, 226, 96 }, stone = { 176, 96, 255 },
}
function Arch.glow(kind: string): Color3 -- (numbers above: the tests read this file without Roblox)
	return Color3.fromRGB(table.unpack(Arch.GLOW[kind]))
end
Arch.ELEMENT = { sand = "wind", water = "water", ice = "frost", fire = "fire", leaf = "life", stone = "earth" }

-- ══ who may become it ══
Arch.NEED = { level = 700, up = 3, wings = 6 }
function Arch.of(life: any): string
	local a = type(life) == "table" and life.hlArch
	return if type(a) == "table" and a.open then "open" else "asleep"
end
function Arch.lit(life: any): number
	local a = type(life) == "table" and life.hlArch
	return if type(a) == "table" then (if a.open then Arch.NEED.wings else math.clamp(tonumber(a.n) or 0, 0, Arch.NEED.wings)) else 0
end
-- (over: the last act of the Measure is behind them, Games/BitLeveling/MeasureEnd.ended)
function Arch.needs(life: any, level: number, up: number, over: boolean): ({ any }, boolean)
	local flags = type(life) == "table" and life.flags or {}
	local list = {
		{ say = "You are the Leveler", ok = flags.leveler == true },
		{ say = string.format("Hunter Level %d", Arch.NEED.level), ok = level >= Arch.NEED.level },
		{ say = "A crown at SSS+", ok = up >= Arch.NEED.up },
		{ say = "The Measure is over", ok = over == true },
	}
	local all = true
	for _, x in list do
		all = all and x.ok
	end
	return list, all
end

-- ══ the form ══ (a row of Hunter/Forms.TIERS)
Arch.FORM = { mark = "ARCH", word = "ARCH MONARCH", time = 60, power = 1.5, cool = 0.3, cost = 0.3, mp = 0.6,
	-- (what a move asks of these classes' MP, where it isn't `cost`: and `by`: set so that the form does 2.2 to 2.8 times
	-- what each class's own crown does a second. tests/arch_check 5, every class; its Hunter walks back to the foe)
	costBy = { tanker = 0.2 },
	by = { fighter = 2.5, tanker = 1.25, mage = 1.7, assassin = 1.35, ranger = 1.3, healer = 1.9 } }
Arch.SAFE = 1.9 -- (its coming takes a little longer than a crown's: 1.2 to the burst)
Arch.BURST = 1.2
Arch.FILM = 24 -- (seconds nothing can touch them while the film plays, the first time)
Arch.QUIET = 90 -- (no foe this near: a quiet place for it)

-- ══ its moves ══
local V = "arch_"
Arch.KEYS = { Q = { "sand", "stone" }, E = { "ice", "water" }, R = { "fire", "leaf" } }
Arch.MOVE = { sand = V .. "sandstorm", stone = V .. "basalt", ice = V .. "spears", water = V .. "flood", fire = V .. "caldera", leaf = V .. "great_tree" }
Arch.DIVE, Arch.LANDS = V .. "comet", V .. "six_lands"
Arch.REST = 20 -- (seconds before the six lands can be called again; the wings can be lit again meanwhile)
Arch.TURN = 0.2 -- (a key turns over this long after its cast)
Arch.VOLLEY = { worth = 1.3, range = 60, wait = 0.25, gap = 0.6 } -- (plain blows a feather is worth; how far; how soon)
-- a wing strikes with every blow: plain blows it is worth, how far, how wide (the cosine of half of it), how soon
-- after the hand. `round`: the last blow of a string, all the way round them
Arch.CUT = { worth = 0.65, range = 24, wide = 0.2, wait = 0.1, round = 28, last = 1.3, most = 14,
	-- (a Fighter lives by the string, and a Healer's own blows are small: their wings strike harder)
	by = { fighter = 1.7, tanker = 1.3, assassin = 0.8, ranger = 0.8, healer = 1.15 } }
-- what gets through to them (on top of all they wear), what comes back of their Health each second, and the bud: once
-- in each form, where they would have fallen, the wings shut round them. Back to `up` of it, `safe` seconds, and what
-- they throw off as they open (plain blows, studs)
Arch.STAND = { through = 0.4, mend = 0.02, bud = { up = 0.75, safe = 2.5, at = 1.1, worth = 8, radius = 34 } }

-- THE WEAPON AND THE WINGS ARE ONE: whoever turns with THE SYSTEM's weapon of their class in hand (Hunter/Measure/Arms: `over`)
-- holds it as light for as long as the form lasts, and what it is worth counts `gear` times. And the one thing only the
-- two together can do: every fourth blow that strikes calls down a GIANT one on whoever was struck, `worth` plain blows to
-- all around them, no sooner than every `gap` seconds
-- (line: the one line of it, on the fight's screen; card: on the weapon's own card; page: on the form's page)
Arch.MERGE = { gear = 1.04, line = "Every fourth blow calls down a giant one",
	card = { "One with the six wings", "Turn into the Arch Monarch with it in hand: it changes, and every fourth blow calls down a giant one." },
	page = "<b>Turn with THE SYSTEM's weapon in hand</b> and the two are one: stronger, in the color of the element you used last, and every fourth blow calls down a giant one.",
	giant = { every = 4, worth = 1.2, radius = 13, wait = 0.45, gap = 1.1, most = 12, by = { fighter = 0.7, assassin = 2 } } }

-- one row each: id, name, key, element, the play's form, what it hits for (x its key's)
Arch.ROWS = {
	{ Arch.MOVE.sand, "Sandstorm", "Q", "wind", "sand", 1.6 },
	{ Arch.MOVE.stone, "Keys of Basalt", "Q", "earth", "stone", 1.6 },
	{ Arch.MOVE.ice, "Field of Spears", "E", "frost", "ice", 1.6 },
	{ Arch.MOVE.water, "The Sea Stands Up", "E", "water", "water", 1.6 },
	{ Arch.MOVE.fire, "Caldera", "R", "fire", "fire", 1.1 },
	{ Arch.MOVE.leaf, "The Great Tree", "R", "life", "leaf", 1.6 },
	{ Arch.DIVE, "Comet", "T", "mana", "dive", 1.4 },
	{ Arch.LANDS, "Six Living Lands", "G", "mana", "lands", nil },
}
Arch.PLAY = {
	name = "Six wings", like = "cataclysm", dmg = 1.75, timing = "wait", ask = "aim",
	def = { heals = false },
	forms = {
		sand = { like = "wave", ask = "aim", def = { range = 30, radius = 9, duration = 2.4, tick = 0.4 }, words = "A wall of sand rises behind you and rolls to where you aim. It takes your foes along, and holds them in one storm." },
		stone = { like = "wave", ask = "aim", def = { range = 34, width = 6, count = 8 }, words = "Pillars of basalt shoot out of the ground, one behind the other, all the way to where you aim. Then the rocks they threw up come down." },
		ice = { ask = "place", def = { range = 34, radius = 11, delay = 1.5 }, words = "A field of ice spears stabs up where you aim and freezes what it hits. A moment later all of it shatters." },
		water = { like = "wave", ask = "aim", def = { range = 34, width = 9, delay = 0.35 }, words = "A wave as high as a house breaks over everything in front of you. Then it runs back, and takes them with it." },
		fire = { ask = "place", def = { range = 36, radius = 10, duration = 3, tick = 0.3 }, words = "A volcano breaks out of the ground where you aim. For three seconds it throws burning rocks at your foes." },
		leaf = { ask = "place", def = { range = 30, radius = 13, duration = 4.5, tick = 0.5 }, words = "A great tree grows where you aim. Its petals cut your foes and mend everyone of yours under it, and it goes out in a storm of them." },
		dive = { like = "leap", timing = "again", ask = "aim", def = { range = 44, radius = 11, duration = 2 }, words = "Up into the clouds, out of reach. Aim, press again, and you come down like a comet. Every wing that is lit makes it hit harder." },
		lands = { ask = "place", timing = "wait", def = { radius = 24, count = 6, tick = 0.5 }, words = "The ground breaks into six living lands, and each strikes in its turn: sand, sea, ice, fire, the great tree, stone. Then one beat of six wings sweeps it all away." },
	},
}
-- (each measured on one S Gate's boss, tests/arch_check 4: eight to fifteen of a hundred for a key, about eighteen for
-- the comet, about forty for the lands)
Arch.POWER = { sand = 1, stone = 0.35, ice = 0.82, water = 1.45, fire = 0.24, leaf = 0.8, dive = 0.21, lands = 0.62 } -- (all of them x1.35 on top: Abilities.pathPower)

function Arch.wingOf(class: string?): number
	return Arch.CUT.by[class or ""] or 1
end
function Arch.movesOf(ult: string?): { [string]: string }
	local out: { [string]: string } = { T = Arch.DIVE }
	for slot, k in Arch.KEYS do
		out[slot] = Arch.MOVE[k[1]]
	end
	out.G = ult :: string
	return out
end
-- the other element of the same key
function Arch.other(slot: string, kind: string): string
	local k = Arch.KEYS[slot]
	return if k[1] == kind then k[2] else k[1]
end
return Arch
