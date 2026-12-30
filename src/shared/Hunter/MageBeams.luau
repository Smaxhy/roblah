--[[
	MAGE BEAMS (BitLeveling): what a caster weapon's M1 looks like, as data.

	The play-test: "higher rank mage weapons need different beams, not all the same". Every caster
	family (staff, wand, orb, tome, fan, bell, harp...) has a beam of its own, and that beam
	changes as the weapon's rank climbs: an E-rank staff throws a straight bolt, a B-rank one a
	helix, an S-rank one a lance. The element (or the enchant) gives the colour, the material of
	the sheath and one accent.

		MageBeams.FAMILY[family] = { low, mid, high, head, tip, strands }
		    low / mid / high: the pattern at E-D, C-B and A-S rank
		    head: what leaves the weapon (spark, ring, orb, page, petal, chime, shard, gust, drop, halo)
		MageBeams.PATTERNS    straight, helix, forked, pulsed, lance, ribbon, orbs, rings, glyphs, braid
		MageBeams.spec(family, grade, element, opts?) -> a plain table (no functions):
		    { pattern, head, width, layers, strands, pieces, life, color = {r,g,b}, core = {r,g,b},
		      sheath (a Material's name), accent, jitter, key }
		    opts: { heavy, finisher, enchant = {r,g,b} }
		MageBeams.key(spec)   one string that says how it looks (tests compare these)

	client/MageBeamFx draws a spec. Nothing here touches an Instance.
]]
local MageBeams = {}

MageBeams.PATTERNS = { "straight", "helix", "forked", "pulsed", "lance", "ribbon", "orbs", "rings", "glyphs", "braid" }

-- every caster family: its three patterns by rank, what leaves the weapon, how many strands
MageBeams.FAMILY = {
	staff = { low = "straight", mid = "helix", high = "lance", head = "ring", strands = 2 },
	wand = { low = "straight", mid = "pulsed", high = "forked", head = "spark", strands = 1 },
	orb = { low = "orbs", mid = "pulsed", high = "helix", head = "orb", strands = 3 },
	crystal = { low = "pulsed", mid = "forked", high = "lance", head = "shard", strands = 3 },
	tome = { low = "glyphs", mid = "straight", high = "braid", head = "page", strands = 2 },
	codex = { low = "glyphs", mid = "braid", high = "lance", head = "page", strands = 3 },
	tablet = { low = "glyphs", mid = "pulsed", high = "rings", head = "page", strands = 4 },
	warfan = { low = "ribbon", mid = "forked", high = "braid", head = "gust", strands = 3 },
	censer = { low = "orbs", mid = "ribbon", high = "helix", head = "drop", strands = 2 },
	thurible = { low = "orbs", mid = "helix", high = "rings", head = "drop", strands = 3 },
	bell = { low = "rings", mid = "pulsed", high = "lance", head = "chime", strands = 2 },
	rod = { low = "straight", mid = "forked", high = "helix", head = "halo", strands = 2 },
	scepter = { low = "pulsed", mid = "lance", high = "braid", head = "halo", strands = 3 },
	crescent = { low = "ribbon", mid = "helix", high = "forked", head = "halo", strands = 2 },
	spellblade = { low = "ribbon", mid = "lance", high = "forked", head = "shard", strands = 2 },
	twinorbs = { low = "orbs", mid = "braid", high = "forked", head = "orb", strands = 2 },
	prism = { low = "forked", mid = "braid", high = "rings", head = "shard", strands = 3 },
	hourglass = { low = "pulsed", mid = "rings", high = "braid", head = "drop", strands = 4 },
	quill = { low = "glyphs", mid = "ribbon", high = "lance", head = "spark", strands = 1 },
	runegauntlet = { low = "pulsed", mid = "glyphs", high = "forked", head = "ring", strands = 4 },
	runestones = { low = "orbs", mid = "glyphs", high = "braid", head = "shard", strands = 4 },
	lotus = { low = "ribbon", mid = "orbs", high = "rings", head = "petal", strands = 5 },
	sundisc = { low = "rings", mid = "lance", high = "braid", head = "halo", strands = 2 },
	beads = { low = "orbs", mid = "rings", high = "pulsed", head = "orb", strands = 5 },
	vessel = { low = "pulsed", mid = "orbs", high = "ribbon", head = "drop", strands = 3 },
	dewwand = { low = "straight", mid = "orbs", high = "braid", head = "drop", strands = 2 },
	harp = { low = "rings", mid = "braid", high = "ribbon", head = "chime", strands = 4 },
	featherfan = { low = "ribbon", mid = "braid", high = "helix", head = "gust", strands = 4 },
	mirror = { low = "straight", mid = "rings", high = "forked", head = "shard", strands = 3 },
	parasol = { low = "rings", mid = "ribbon", high = "lance", head = "petal", strands = 3 },
}
-- a family with no row of its own (a new one): a plain caster's
MageBeams.DEFAULT = { low = "straight", mid = "pulsed", high = "helix", head = "spark", strands = 2 }

-- the element: colour of the sheath, colour of the core, the sheath's material, one accent, and
-- how much the beam wavers. The core is never pure white: a pale tint of the element.
MageBeams.ELEMENT = {
	none = { color = { 89, 210, 255 }, core = { 226, 244, 255 }, sheath = "Glass", accent = "motes", jitter = 0 },
	arcane = { color = { 89, 210, 255 }, core = { 226, 244, 255 }, sheath = "Glass", accent = "motes", jitter = 0 },
	mana = { color = { 90, 160, 255 }, core = { 222, 236, 255 }, sheath = "Glass", accent = "motes", jitter = 0 },
	fire = { color = { 255, 138, 60 }, core = { 255, 232, 190 }, sheath = "Neon", accent = "embers", jitter = 0.25 },
	frost = { color = { 142, 225, 255 }, core = { 236, 250, 255 }, sheath = "Ice", accent = "shards", jitter = 0 },
	lightning = { color = { 196, 200, 255 }, core = { 250, 246, 214 }, sheath = "Neon", accent = "kinks", jitter = 0.9 },
	wind = { color = { 130, 240, 190 }, core = { 232, 255, 244 }, sheath = "SmoothPlastic", accent = "swirl", jitter = 0.35 },
	earth = { color = { 196, 150, 92 }, core = { 255, 226, 178 }, sheath = "Slate", accent = "grit", jitter = 0.1 },
	water = { color = { 70, 160, 255 }, core = { 214, 240, 255 }, sheath = "Glass", accent = "drops", jitter = 0.2 },
	holy = { color = { 255, 222, 140 }, core = { 255, 248, 226 }, sheath = "Neon", accent = "halo", jitter = 0 },
	grave = { color = { 62, 222, 176 }, core = { 222, 255, 238 }, sheath = "SmoothPlastic", accent = "motes", jitter = 0.12 },
	void = { color = { 150, 84, 236 }, core = { 40, 16, 70 }, sheath = "SmoothPlastic", accent = "pull", jitter = 0.15 },
	venom = { color = { 140, 226, 92 }, core = { 226, 255, 196 }, sheath = "Glass", accent = "bubbles", jitter = 0.2 },
	life = { color = { 120, 230, 130 }, core = { 234, 255, 214 }, sheath = "Grass", accent = "leaves", jitter = 0.1 },
	sound = { color = { 204, 176, 255 }, core = { 246, 238, 255 }, sheath = "Glass", accent = "ripples", jitter = 0.3 },
	physical = { color = { 226, 220, 208 }, core = { 255, 244, 226 }, sheath = "Metal", accent = "sparks", jitter = 0 },
}

-- by rank (1 = E .. 6 = S): thicker, more layers, more pieces, longer on screen
MageBeams.RANK = {
	{ width = 0.10, layers = 1, pieces = 0.5, life = 0.20 },
	{ width = 0.13, layers = 1, pieces = 0.65, life = 0.21 },
	{ width = 0.16, layers = 2, pieces = 0.8, life = 0.23 },
	{ width = 0.20, layers = 2, pieces = 1.0, life = 0.25 },
	{ width = 0.25, layers = 3, pieces = 1.25, life = 0.28 },
	{ width = 0.31, layers = 4, pieces = 1.5, life = 0.32 },
}

function MageBeams.has(family: string?): boolean
	return family ~= nil and MageBeams.FAMILY[family] ~= nil
end

function MageBeams.spec(family: string?, grade: number?, element: string?, opts: any?): any
	local F = (family and MageBeams.FAMILY[family]) or MageBeams.DEFAULT
	local g = math.clamp(math.floor(tonumber(grade) or 1), 1, 6)
	local R = MageBeams.RANK[g]
	local E = MageBeams.ELEMENT[element or "none"] or MageBeams.ELEMENT.none
	local pattern = if g >= 5 then F.high elseif g >= 3 then F.mid else F.low
	local heavy = opts ~= nil and opts.heavy == true
	local finisher = opts ~= nil and opts.finisher == true
	local width = R.width * (if heavy then 2.2 elseif finisher then 1.5 else 1)
	local color = E.color
	if opts and type(opts.enchant) == "table" and #opts.enchant >= 3 then
		-- (an enchanted weapon: the enchant's own colour over the element's, half and half)
		color = {
			math.floor((E.color[1] + opts.enchant[1]) / 2),
			math.floor((E.color[2] + opts.enchant[2]) / 2),
			math.floor((E.color[3] + opts.enchant[3]) / 2),
		}
	end
	local spec = {
		family = family or "default", grade = g, element = element or "none",
		pattern = pattern, head = F.head, strands = F.strands + (if g >= 6 then 1 else 0),
		width = width, layers = R.layers + (if heavy then 1 else 0), pieces = R.pieces, life = R.life,
		color = { color[1], color[2], color[3] }, core = { E.core[1], E.core[2], E.core[3] },
		sheath = E.sheath, accent = E.accent, jitter = E.jitter,
		enchanted = opts ~= nil and opts.enchant ~= nil,
	}
	spec.key = MageBeams.key(spec)
	return spec
end

function MageBeams.key(spec: any): string
	return string.format("%s/%s/%d strands/%d layers/%.2f wide/%s/%s/%d,%d,%d", spec.pattern, spec.head, spec.strands, spec.layers, spec.width,
		spec.sheath, spec.accent, spec.color[1], spec.color[2], spec.color[3])
end

return MageBeams
