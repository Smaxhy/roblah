--[[
	LAYERED EFFECT RECIPES (BitLeveling): what every move is drawn with, as data. A move's effect
	is a RECIPE of LAYERS across five PHASES, the way an anime action game builds a skill out of
	many stacked pieces rather than one shape:

		windup   charge pulling in, a glow on the weapon, a magic circle on the ground, light rising
		release  the move's own shape (client/SkillFx) with a muzzle flash, a soft glow shell round
		         it, afterimages, the element's own release flourish
		travel   ribbons and trails following it, sparks shed along the way, light that follows
		impact   a hit flash and sparks, the element's own impact (forked bolts, ice shards, spiral
		         streaks, rock chunks, smoke tendrils...), shockwave rings, debris and dust
		linger   what stays: scorch, frost, static, smoke, embers, an aura fading out

	Pure data and a resolver (no instances): client/FxLayers draws a recipe; the tests and
	tools/vfx/layer_audit.luau read it.

		FxRecipes.resolve(ab, mode?)          -> recipe { layers = { layer }, count, phases, family, ... }
		                                         (mode "awakened": the move's awakened mode)
		FxRecipes.forTier(recipe, quality)    -> the layers drawn on "low" (a phone), "base" or "high"
		FxRecipes.swing(style, o)             -> a weapon blow's recipe (o: heavy, fin, stars, enchanted)
		FxRecipes.KINDS[kind]                 -> a kind's defaults (role, phase, anchor, pri, min, cost)
		FxRecipes.ELEMENT[el], FAMILY[family], FAMILY_OF[shape], LADDER

	A LAYER: { kind, role, phase, delay, dur, at (anchor), color, scale, ease, pri, min, cost }
		kind    what draws it (client/FxLayers.KIND[kind]); "core" is the move's own shape, drawn
		        by SkillFx itself
		role    what it is to the eye (flash, ring, sparks, glyph, trail, debris, smoke...)
		at      its anchor: caster, feet, hands, weapon, path (the line to where it lands), target,
		        ground (the floor under the target)
		color   from the move's element palette: core, glow, dark, white, hot (white into core)
		scale   x the tier's own (E 0.85 .. S 1.55) x how hard this landing hit
		ease    how it moves: out, in, inOut, back, linear
		pri     1 kept everywhere, 2 kept unless the budget is spent, 3 the first to go
		min     the lowest quality that draws it: "low" (a phone too), "base" (a PC), "high" (a PC at
		        a high graphics level)
		cost    about how many pooled pieces it takes on a PC (the budget's estimate)

	THE LADDER (visual layers; camera cues such as shake and hit-stop come on top and aren't
	counted): every move 7 (its magic circle, its shape, the muzzle flash, the hit flash, the
	element's impact, the shockwave, the element's residue) and a move with a cast its gather
	too; then one more a tier from D, in the order the move needs them: a move that flies or
	reaches its ribbon, the glow shell, the shape family's own layer, the element's release or
	travel flourish, the family's second (debris and dust where it hits), and an instant move
	last a snap of gather. E 7-8, D 8-9, C 9-10, B 10-11, A 11-12, S 12, never over 12; an
	ultimate (G) or a Monarch's move below S gets one or two more, and then an ultimate its own
	four acts (up to 16 layers: gather, go off, land with a quake, linger); an awakened move
	(mastery V) its own new look on top (up to 16 too). A phone keeps the layers
	marked for it (at least 3 everywhere) and drops the rest first.
]]

local FxRecipes = {}

FxRecipes.PHASES = { "windup", "release", "travel", "impact", "linger" }
FxRecipes.QUALITY = { low = 1, base = 2, high = 3 }
FxRecipes.MAX_LAYERS = 12
-- an ULTIMATE (G) is the class's big moment and an AWAKENED move (mastery V) a new mode of the
-- move: both draw past the usual cap, in at least four phases (see "the ultimate" and "the
-- awakened mode" in FxRecipes.resolve)
FxRecipes.MAX_LAYERS_ULT = 16
FxRecipes.ULT_MIN_LAYERS = 13
FxRecipes.ULT_MIN_PHASES = 4
FxRecipes.MIN_LAYERS = 5
FxRecipes.MIN_PHASES = 3
FxRecipes.PHONE_MIN = 3
-- the tier's own scale (E .. S)
FxRecipes.TIER_SCALE = { 0.85, 0.95, 1.05, 1.2, 1.35, 1.55 }

-- ── the kinds: what each draws, and its defaults ──
-- role, phase, at, dur, color, ease, pri, min, cost
local function K(role, phase, at, dur, color, ease, pri, min, cost): any
	return { role = role, phase = phase, at = at, dur = dur, color = color, ease = ease, pri = pri, min = min, cost = cost }
end
local KINDS: { [string]: any } = {
	-- every move
	core = K("core", "release", "hands", 0.4, "core", "out", 1, "low", 0), -- (SkillFx draws it)
	gather = K("charge", "windup", "hands", 0.3, "glow", "in", 1, "low", 10),
	glyph = K("glyph", "windup", "feet", 0.5, "core", "out", 2, "low", 14),
	muzzle = K("flash", "release", "hands", 0.18, "core", "out", 1, "low", 8),
	hitFlash = K("flash", "impact", "target", 0.2, "core", "out", 1, "low", 10),
	shockwave = K("ring", "impact", "ground", 0.38, "core", "out", 1, "low", 16),
	glowShell = K("shell", "release", "path", 0.35, "glow", "out", 2, "base", 3),
	-- the shape families' own
	ribbon = K("trail", "travel", "path", 0.3, "glow", "linear", 2, "low", 8),
	shed = K("sparks", "travel", "path", 0.3, "glow", "linear", 3, "base", 10),
	skyMark = K("glyph", "windup", "ground", 0.5, "glow", "out", 2, "base", 6),
	beacon = K("column", "impact", "ground", 0.6, "glow", "out", 3, "base", 4),
	pulseShell = K("shell", "release", "feet", 0.35, "core", "out", 2, "base", 2),
	afterimage = K("afterimage", "release", "caster", 0.4, "glow", "out", 2, "base", 7),
	zoneMark = K("glyph", "release", "ground", 1.2, "core", "out", 2, "base", 6),
	shell = K("shell", "release", "caster", 0.8, "glow", "out", 2, "base", 2),
	bodyGlow = K("aura", "windup", "caster", 0.6, "glow", "inOut", 2, "base", 1),
	risingLight = K("column", "release", "feet", 0.7, "glow", "out", 3, "base", 6),
	summonMark = K("glyph", "release", "target", 0.8, "core", "out", 2, "base", 6),
	debris = K("debris", "impact", "ground", 0.9, "dark", "out", 3, "base", 10),
	fadingAura = K("aura", "linger", "target", 1.6, "glow", "inOut", 3, "base", 3),
	embers = K("motes", "linger", "target", 1.4, "glow", "out", 3, "base", 6),
	crown = K("aura", "release", "caster", 0.9, "core", "out", 2, "base", 6),
	-- the elements' impacts (each its own, not a colour)
	flameBurst = K("element", "impact", "target", 0.6, "core", "out", 1, "low", 10),
	iceShards = K("element", "impact", "target", 0.6, "glow", "out", 1, "low", 10),
	forkStrike = K("element", "impact", "target", 0.35, "glow", "out", 1, "low", 6),
	spiral = K("element", "impact", "target", 0.55, "glow", "out", 1, "low", 10),
	rockChunks = K("element", "impact", "ground", 0.8, "dark", "out", 1, "low", 10),
	splash = K("element", "impact", "target", 0.6, "glow", "out", 1, "low", 8),
	lightRays = K("element", "impact", "target", 0.55, "glow", "out", 1, "low", 8),
	tendrils = K("element", "impact", "target", 0.7, "dark", "out", 1, "low", 10),
	bubbleCloud = K("element", "impact", "target", 0.8, "glow", "out", 1, "low", 8),
	runeBurst = K("element", "impact", "target", 0.5, "glow", "out", 1, "low", 8),
	bloom = K("element", "impact", "target", 0.8, "core", "out", 1, "low", 8),
	pulseRings = K("element", "impact", "target", 0.45, "glow", "out", 1, "low", 10),
	crossCut = K("element", "impact", "target", 0.3, "glow", "out", 1, "low", 6),
	-- the elements' release flourishes (a move that doesn't travel) and travel trails (one that does)
	flameLick = K("element", "release", "hands", 0.4, "core", "out", 2, "base", 4),
	frostBreath = K("element", "release", "hands", 0.5, "glow", "out", 2, "base", 4),
	forks = K("element", "release", "hands", 0.25, "glow", "out", 2, "base", 4),
	gust = K("element", "release", "hands", 0.45, "glow", "out", 2, "base", 6),
	groundCrack = K("element", "release", "feet", 0.8, "dark", "out", 2, "base", 6),
	surge = K("element", "release", "hands", 0.5, "glow", "out", 2, "base", 4),
	halo = K("element", "release", "caster", 0.6, "glow", "out", 2, "base", 4),
	tendrilsOut = K("element", "release", "caster", 0.6, "dark", "out", 2, "base", 8),
	spit = K("element", "release", "hands", 0.45, "core", "out", 2, "base", 4),
	runeRing = K("element", "release", "hands", 0.45, "glow", "out", 2, "base", 6),
	leaves = K("element", "release", "hands", 0.7, "core", "out", 2, "base", 6),
	soundRing = K("element", "release", "hands", 0.35, "glow", "out", 2, "base", 6),
	steelGlint = K("element", "release", "weapon", 0.25, "white", "out", 2, "base", 3),
	pathTrail = K("element", "travel", "path", 0.3, "glow", "linear", 2, "base", 6),
	flicker = K("element", "travel", "path", 0.3, "glow", "linear", 2, "base", 4),
	spiralTrail = K("element", "travel", "path", 0.3, "glow", "linear", 2, "base", 10),
	-- the elements' residue (what lingers)
	smolder = K("residue", "linger", "ground", 1.6, "dark", "out", 2, "low", 6),
	frostSpread = K("residue", "linger", "ground", 1.8, "glow", "out", 2, "low", 8),
	staticArcs = K("residue", "linger", "target", 1.1, "glow", "linear", 2, "low", 6),
	gustSwirl = K("residue", "linger", "ground", 1.2, "glow", "out", 2, "low", 6),
	dustSettle = K("residue", "linger", "ground", 1.6, "dark", "out", 2, "low", 6),
	puddle = K("residue", "linger", "ground", 1.6, "core", "out", 2, "low", 6),
	sigil = K("residue", "linger", "ground", 1.5, "glow", "out", 2, "low", 6),
	rift = K("residue", "linger", "ground", 1.5, "dark", "out", 2, "low", 6),
	miasma = K("residue", "linger", "ground", 1.8, "core", "out", 2, "low", 6),
	glyphFade = K("residue", "linger", "ground", 1.4, "glow", "out", 2, "low", 6),
	petals = K("residue", "linger", "target", 1.6, "core", "out", 2, "low", 6),
	echo = K("residue", "linger", "target", 1.0, "glow", "out", 2, "low", 6),
	-- a weapon's blow
	innerArc = K("arc", "release", "weapon", 0.22, "white", "out", 1, "low", 2),
	glowArc = K("shell", "release", "weapon", 0.34, "glow", "out", 2, "base", 2),
	dustKick = K("smoke", "release", "feet", 0.7, "dark", "out", 2, "low", 4),
	heavyDebris = K("debris", "impact", "ground", 0.8, "dark", "out", 3, "base", 6),
}
FxRecipes.KINDS = KINDS
-- each kind's role (tools/vfx/layer_audit.luau groups by it)
local ROLE: { [string]: string } = {}
for k, v in KINDS do
	ROLE[k] = v.role
end
FxRecipes.ROLE = ROLE

-- ── the elements: an impact, a release flourish, a travel trail and a residue each ──
-- (ice is frost, light is holy, shadow and dark are void, poison is venom, arcane is mana)
FxRecipes.ELEMENT = {
	fire = { impact = "flameBurst", release = "flameLick", travel = "pathTrail", residue = "smolder" },
	frost = { impact = "iceShards", release = "frostBreath", travel = "pathTrail", residue = "frostSpread" },
	lightning = { impact = "forkStrike", release = "forks", travel = "flicker", residue = "staticArcs" },
	wind = { impact = "spiral", release = "gust", travel = "spiralTrail", residue = "gustSwirl" },
	earth = { impact = "rockChunks", release = "groundCrack", travel = "pathTrail", residue = "dustSettle" },
	water = { impact = "splash", release = "surge", travel = "pathTrail", residue = "puddle" },
	holy = { impact = "lightRays", release = "halo", travel = "pathTrail", residue = "sigil" },
	void = { impact = "tendrils", release = "tendrilsOut", travel = "pathTrail", residue = "rift" },
	venom = { impact = "bubbleCloud", release = "spit", travel = "pathTrail", residue = "miasma" },
	mana = { impact = "runeBurst", release = "runeRing", travel = "pathTrail", residue = "glyphFade" },
	life = { impact = "bloom", release = "leaves", travel = "pathTrail", residue = "petals" },
	sound = { impact = "pulseRings", release = "soundRing", travel = "pathTrail", residue = "echo" },
	physical = { impact = "crossCut", release = "steelGlint", travel = "pathTrail", residue = "dustSettle" },
}
FxRecipes.ALIAS = { ice = "frost", light = "holy", shadow = "void", dark = "void", poison = "venom", arcane = "mana", none = "physical" }
function FxRecipes.element(el: string?): string
	local e = el and (FxRecipes.ALIAS[el] or el) or "mana"
	return if FxRecipes.ELEMENT[e] then e else "mana"
end

-- ── the shape families: how a move gets where it's going, and what that adds ──
-- travels: it flies or reaches (a travel phase); hits: it lands on something (debris)
FxRecipes.FAMILY = {
	bolt = { a = "ribbon", b = "shed", travels = true, hits = true, shell = "line" },
	beam = { a = "ribbon", b = "debris", travels = true, hits = true, shell = "line" },
	sky = { a = "skyMark", b = "beacon", hits = true, shell = "column" },
	burst = { a = "pulseShell", b = "debris", hits = true, shell = "sphere", self = true },
	melee = { a = "afterimage", b = "debris", hits = true, shell = "arc" },
	zone = { a = "zoneMark", b = "fadingAura", hits = true, shell = "ground" },
	guard = { a = "shell", b = "risingLight", self = true, shell = "sphere" },
	boon = { a = "bodyGlow", b = "risingLight", self = true, shell = "sphere" },
	summon = { a = "summonMark", b = "beacon", hits = true, shell = "column" },
}
FxRecipes.FAMILY_OF = {
	projectile = "bolt", volley = "bolt", chain = "bolt",
	lance = "beam", wave = "beam", spikes = "beam",
	meteor = "sky", smite = "sky", pillar = "sky", storm = "sky", rain = "sky",
	nova = "burst", shockwave = "burst", implode = "burst", eruption = "burst", cone = "burst", curse = "burst",
	slash = "melee", strike = "melee", dash = "melee", leap = "melee", blink = "melee",
	field = "zone", wall = "zone", orbit = "zone",
	dome = "guard", ward = "guard", taunt = "guard",
	aura = "boon", haste = "boon", motes = "boon", renew = "boon", cleanse = "boon",
	construct = "summon",
}
function FxRecipes.familyOf(shape: string?): string
	return FxRecipes.FAMILY_OF[shape or ""] or "burst"
end

-- ── a layer from a kind, with its own numbers ──
local function layer(kind: string, o: any?): any
	local d = KINDS[kind]
	if not d then
		error("FxRecipes: no kind " .. tostring(kind))
	end
	local L = { kind = kind, role = d.role, phase = d.phase, delay = 0, dur = d.dur, at = d.at, color = d.color, scale = 1, ease = d.ease, pri = d.pri, min = d.min, cost = d.cost }
	for k, v in o or {} do
		L[k] = v
	end
	return L
end
FxRecipes.layer = layer

-- the ladder: which layers a move gets as its tier rises (E 1 .. S 6)
FxRecipes.LADDER = { "base (7, and a cast's gather)", "ribbon or glow shell", "glow shell or family a", "element release/travel", "family b", "an instant move's gather" }

-- ── a move's recipe ──
local cache: { [string]: any } = {}
-- mode: nil (the move as written) or "awakened" (its awakened mode, mastery V: a new look)
function FxRecipes.resolve(ab: any, mode: string?): any
	local awakened = mode == "awakened" or (type(ab) == "table" and ab.evolved == true)
	local key = if type(ab) == "table" and ab.id then ab.id .. (if awakened then "#aw" else "") else nil
	if key and cache[key] then
		return cache[key]
	end
	local def = ab or {}
	local tier = math.clamp(math.floor(tonumber(def.tier) or 1), 1, 6)
	local el = FxRecipes.element(def.element)
	local famName = FxRecipes.familyOf(def.shape)
	local fam = FxRecipes.FAMILY[famName]
	local E = FxRecipes.ELEMENT[el]
	local cast = tonumber(def.cast) or 0
	local ult = def.slot == "G"
	local monarch = def.monarch ~= nil
	local s = FxRecipes.TIER_SCALE[tier]
	local L = {}
	local function add(kind: string, o: any?)
		local l = layer(kind, o)
		l.scale *= s
		table.insert(L, l)
		return l
	end
	-- ── every move (6) ──
	add("core", { dur = 0.4 })
	add("muzzle", { ring = tier >= 2 })
	add("hitFlash", { cue = { shake = tier >= 3, hitstop = tier >= 4, cinematic = tier >= 6 or ult } })
	add(E.impact)
	add("shockwave", { rings = if tier >= 6 then 3 elseif tier >= 3 then 2 else 1, dust = tier >= 3 })
	add(E.residue, { embers = tier >= 2 })
	-- ── its wind-up: the magic circle on every move (turning over a cast, or opened as an instant
	-- one fires: kept everywhere when it's the only wind-up), the element drawn in to the hands
	-- over a cast ──
	add("glyph", { phase = "windup", dur = if cast > 0 then cast + 0.2 else 0.45, front = tier >= 4 or ult, closing = tier >= 6 or ult, pri = if cast > 0 then 2 else 1 })
	if cast > 0 then
		add("gather", { dur = cast })
	end
	-- ── up the ladder: one more a tier from D, in the order the move needs them ──
	-- one that flies or reaches its ribbon first; then the glow shell, the family's own, the
	-- element's release or travel flourish and the family's second layer (debris and dust where
	-- it hits); an instant move last a snap of gather (0.12 s) at the hands as it fires
	local ladder: { any } = {}
	if fam.travels then
		table.insert(ladder, { "ribbon" })
	end
	table.insert(ladder, { "glowShell", { shell = fam.shell } })
	if fam.a ~= "ribbon" then
		-- (a body glow and a sky move's mark come with the wind-up when there is one)
		table.insert(ladder, { fam.a, if fam.a == "bodyGlow" or fam.a == "skyMark" then { phase = if cast > 0 then "windup" else "release" } else nil })
	end
	table.insert(ladder, if fam.travels then { E.travel, { phase = "travel" } } else { E.release })
	table.insert(ladder, { fam.b })
	if cast <= 0 then
		table.insert(ladder, { "gather", { dur = 0.12, snap = true } })
	end
	for i = 1, math.min(tier - 1, #ladder) do
		add(ladder[i][1], ladder[i][2])
	end
	-- an ultimate or a Monarch's move gets more, up to the cap: what lingers glows, the Monarch's
	-- own mark, the next rung of its ladder
	local extra = {}
	if ult then
		table.insert(extra, { "embers" })
	end
	if monarch then
		table.insert(extra, { "crown" })
	end
	if (ult or monarch) and ladder[tier] then
		table.insert(extra, ladder[tier])
	end
	local have = {}
	for _, l in L do
		have[l.kind] = true
	end
	for _, x in extra do
		if #L >= FxRecipes.MAX_LAYERS then
			break
		end
		if not have[x[1]] then
			have[x[1]] = true
			add(x[1], x[2])
		end
	end
	-- ── the ultimate: the class's big moment, in four acts. It GATHERS (the body glows, a pillar
	-- of light climbs round the caster, the mark on the ground opens), it GOES OFF (a crown of
	-- light, a pulse shell), it LANDS (a column where it hits, three rings, debris, the screen
	-- quakes and the cinematic plays) and it LINGERS (an aura fading, embers) ──
	local cap = FxRecipes.MAX_LAYERS
	if ult or awakened then
		cap = FxRecipes.MAX_LAYERS_ULT
	end
	local function more(list: { any })
		local have2 = {}
		for _, l in L do
			have2[l.kind] = true
		end
		for _, x in list do
			if #L >= cap then
				break
			end
			if not have2[x[1]] then
				have2[x[1]] = true
				add(x[1], x[2])
			end
		end
	end
	if ult then
		more({
			{ "bodyGlow", { phase = "windup", dur = math.max(0.6, cast + 0.3), ult = true } },
			{ "risingLight", { phase = "windup", dur = math.max(0.7, cast + 0.4), scale = 1.3, ult = true } },
			{ "skyMark", { phase = "windup", ult = true } },
			{ "crown", { phase = "release", scale = 1.2, ult = true } },
			{ "pulseShell", { phase = "release", ult = true } },
			{ "beacon", { phase = "impact", scale = 1.4, pri = 2, ult = true } },
			{ "debris", { phase = "impact", ult = true } },
			{ "fadingAura", { phase = "linger", ult = true } },
			{ "embers", { phase = "linger" } },
		})
	end
	-- ── the awakened mode (mastery V): the move's new form. Another palette (the client's
	-- Abilities.AWAKENED colours), afterimages of the caster, a crown, a pulse, three rings and a
	-- glow that stays: it reads as a different move at a glance ──
	if awakened then
		more({
			{ "afterimage", { phase = "release", awakened = true } },
			{ "crown", { phase = "release", awakened = true } },
			{ "pulseShell", { phase = "release", awakened = true } },
			{ "bodyGlow", { phase = "windup", awakened = true } },
			{ "beacon", { phase = "impact", awakened = true } },
			{ "embers", { phase = "linger", awakened = true } },
			{ "fadingAura", { phase = "linger", awakened = true } },
		})
	end
	if ult or awakened then
		for _, l in L do
			if l.kind == "hitFlash" then
				l.cue = { shake = true, hitstop = true, cinematic = l.cue.cinematic or ult, quake = ult or nil, awakened = awakened or nil }
			elseif l.kind == "shockwave" then
				l.rings = 3
				l.dust = true
			elseif l.kind == "glyph" then
				l.front, l.closing = true, true
			end
		end
	end
	-- a move that flies or reaches has a travel phase; one that doesn't puts its travel layers
	-- along the line at the release
	if not fam.travels then
		for _, l in L do
			if l.phase == "travel" then
				l.phase = "release"
			end
		end
	end
	local phases, seen = {}, {}
	for _, p in FxRecipes.PHASES do
		for _, l in L do
			if l.phase == p and not seen[p] then
				seen[p] = true
				table.insert(phases, p)
			end
		end
	end
	local recipe = {
		id = def.id, element = el, family = famName, shape = def.shape, tier = tier, ult = ult, monarch = monarch, cast = cast, awakened = awakened,
		-- (centred on the caster: its own say where it has one, an eruption or implosion lands
		-- where it's aimed)
		travels = fam.travels == true, self = if def.center ~= nil then def.center == "self" else fam.self == true,
		layers = L, count = #L, phases = phases,
	}
	if key then
		cache[key] = recipe
	end
	return recipe
end

-- the layers a quality tier draws ("low" a phone, "base" a PC, "high" a PC at a high graphics level)
function FxRecipes.forTier(recipe: any, quality: string?): { any }
	local q = FxRecipes.QUALITY[quality or "base"] or 2
	local out = {}
	for _, l in recipe.layers do
		if (FxRecipes.QUALITY[l.min] or 1) <= q then
			table.insert(out, l)
		end
	end
	return out
end
-- how many phases a list of layers spans
function FxRecipes.phasesOf(layers: { any }): number
	local seen, n = {}, 0
	for _, l in layers do
		if not seen[l.phase] then
			seen[l.phase] = true
			n += 1
		end
	end
	return n
end

-- ── a weapon's blow: layered slashes ──
-- an inner white-hot arc inside the coloured one (client/WeaponFx draws that), a coloured rim
-- just outside it (the glowArc kind), dust kicked at the feet; a heavy blow or a chain's
-- finisher adds an afterimage of the wielder and debris with a cloud of dust (client/WeaponFx's
-- flair draws its rings). An enchant tints the rim and the dust's sparks (FxLayers.swing).
FxRecipes.SWING_STYLES = { slash = "arc", smash = "ground", thrust = "line", punch = "arc", lash = "arc", bash = "ground", gust = "arc", shot = "line", throw = "line", spell = "line", heal = "none" }
function FxRecipes.swing(style: string?, o: any?): any
	local opts = o or {}
	local shapeOf = FxRecipes.SWING_STYLES[style or "slash"] or "arc"
	local L = {}
	if shapeOf ~= "none" then
		table.insert(L, layer("innerArc", { line = shapeOf == "line", ground = shapeOf == "ground" }))
		table.insert(L, layer("glowArc", { line = shapeOf == "line", ground = shapeOf == "ground" }))
	end
	table.insert(L, layer("dustKick", { scale = if opts.heavy then 1.4 else 1 }))
	if opts.heavy or opts.fin then
		-- (client/WeaponFx's flair already draws the rings across the ground)
		table.insert(L, layer("afterimage", { dur = 0.32 }))
		table.insert(L, layer("heavyDebris", { scale = if opts.heavy then 1.3 else 1 }))
	end
	return { style = style, layers = L, count = #L }
end

return FxRecipes
