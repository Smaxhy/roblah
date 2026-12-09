--[[
	THE LAYER AUDIT: what every move really draws, layer by layer and phase by phase.
		lune run tools/vfx/layer_audit.luau -- [--tier=high|base|low] [--root=DIR] [--out=DIR]
		                                       [--tag=NAME] [--only=id,id] [--weapons]
	Plays each of the moves (Hunter/Abilities: schools, classes, arts, weapon arts, techniques,
	Monarch moves) through the real client code on a clock (tools/vfx/fx_harness): its cast when it
	has one, the move itself, a construct's ticks or a storm's bolts, then on to the end of its
	linger. Every instance made, particle emitted and CombatFx draw call is put down to the layer
	that made it (the innermost named primitive: SkillFx's slash, disc, ring..., a CombatFx call
	such as coreFlash or shockRing, or one of FxLayers' kinds) and the phase it belongs to:
		windup   made while it gathers (SkillFx.cast) or by a recipe's wind-up layers
		release  at the hands as it's loosed (the release beat) or in its first instant
		travel   between the release and where it lands (a projectile's flight, a beam's reach)
		impact   where it lands (an impact beat, a flourish) or round the landing time
		linger   what's still being drawn after the impact (embers, scorch, auras fading)
	A LAYER is one primitive in one phase (two core flashes at the impact count once: a recipe's
	layers are what the eye reads as separate). "beat" layers are the ones every move shares
	(the release and impact beats, the cast's gathering); "own" are the move's own drawing (its
	shape or signature effect and its element's flourish); "recipe" are FxLayers' layers.
	Writes <out>/<tag>_moves.tsv (a row a move), <tag>_recipes.tsv (a row a recipe: shape x
	element, or a signature effect) and <tag>_summary.txt (the counts).
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local H = require("./fx_harness")

local OPT = { tier = "high", root = "", out = "tools/vfx/shots", tag = nil :: string?, only = nil :: any, weapons = false }
for _, a in process.args do
	if string.sub(a, 1, 7) == "--tier=" then
		OPT.tier = string.sub(a, 8)
	elseif string.sub(a, 1, 7) == "--root=" then
		OPT.root = string.sub(a, 8)
	elseif string.sub(a, 1, 6) == "--out=" then
		OPT.out = string.sub(a, 7)
	elseif string.sub(a, 1, 6) == "--tag=" then
		OPT.tag = string.sub(a, 7)
	elseif string.sub(a, 1, 7) == "--only=" then
		OPT.only = {}
		for id in string.gmatch(string.sub(a, 8), "[^,]+") do
			OPT.only[id] = true
		end
	elseif a == "--weapons" then
		OPT.weapons = true
	elseif a == "--nocap" then
		OPT.nocap = true
	end
end
local TAG = OPT.tag or OPT.tier

local h = H.new({ tier = OPT.tier, root = OPT.root, step = 1 / 30 })
local Abilities, SkillFx, WeaponFx = h.Abilities, h.SkillFx, h.WeaponFx
local FxRecipes = h.optional("FxRecipes") -- (nil in an older checkout)
if OPT.nocap and h.FxLayers then
	-- (to measure what a move spends with no budget at all)
	for _, c in h.FxLayers.CAPS do
		c.move, c.second = 1e9, 1e9
	end
end
local V = roblox.Vector3.new
local CASTER = V(0, 3, 10)
local TARGET = V(0, 3, -8)
local function P(v)
	return { v.X, v.Y, v.Z }
end
local SELF = { nova = true, shockwave = true, aura = true, haste = true, dome = true, ward = true, renew = true, cleanse = true, taunt = true, motes = true, orbit = true, field = true }
local function message(ab: any): any
	return {
		fx = "ability", ability = ab.id, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot,
		player = 1, rank = 6, at = P(CASTER), dir = { 0, 0, -1 }, floor = 0,
		radius = ab.radius, range = ab.range, duration = ab.duration,
		to = P(TARGET), from = P(CASTER), target = P(TARGET),
		targets = { P(TARGET), P(TARGET + V(4, 0, 2)), P(TARGET + V(-4, 0, -1)) },
		healed = { P(CASTER) }, allies = { P(CASTER) }, hits = ab.hits or 3, style = ab.construct and ab.construct.style,
	}
end
-- when the move lands, after its release (SkillFx's own reckoning)
local function landWait(ab: any): number
	local wait = 0.08
	if ab.kind == "projectile" then
		local self = SELF[ab.shape] or ab.center == "self"
		local at = if self then CASTER else TARGET
		wait = math.clamp((at - CASTER).Magnitude / (ab.speed or 130), 0.05, 1.2)
	elseif type(ab.delay) == "number" then
		wait = math.clamp(ab.delay, 0.05, 1.5)
	end
	return wait
end
local PHASES = { "windup", "release", "travel", "impact", "linger" }
local VISUAL_KINDS = { part = true, beam = true, emitter = true, trail = true, light = true, highlight = true, pieces = true, particles = true }

-- one move on the clock: { phases = { [phase] = { [src] = { pieces, particles, ctx } } }, ... }
local function playMove(ab: any): any
	h.reset()
	if h.FxLayers and h.FxLayers.resetStats then
		h.FxLayers.resetStats()
	end
	h.casterModel = h.rig(if ab.element == "holy" or ab.element == "life" then "deep_gate_staff" else "crystal_longsword", CASTER)
	local cast = ab.cast or 0
	local release = cast
	local land = release + landWait(ab)
	local stop = land + 3.2
	local rec = h.rec
	rec.on = true
	local errs = {}
	h.onError = function(e)
		table.insert(errs, tostring(e))
	end
	if cast > 0 then
		local ok, err = pcall(SkillFx.cast, { fx = "abilityCast", ability = ab.id, element = ab.element, tier = ab.tier, slot = ab.slot, player = 1, at = P(CASTER), cast = cast, floor = 0 })
		if not ok then
			table.insert(errs, tostring(err))
		end
	end
	h.at(release, function()
		SkillFx.play(message(ab))
	end)
	if ab.kind == "construct" then
		h.at(release + 0.6, function()
			SkillFx.tick({ fx = "abilityTick", ability = ab.id, player = 1, at = P(TARGET + V(3, 0, 6)), to = P(TARGET), hit = true, floor = 0 })
		end)
		h.at(release + 1.4, function()
			SkillFx.tick({ fx = "abilityTick", ability = ab.id, player = 1, done = true })
		end)
	elseif ab.shape == "storm" then
		for i = 1, 2 do
			h.at(release + 0.5 * i, function()
				SkillFx.tick({ fx = "abilityTick", ability = ab.id, player = 1, at = P(TARGET), floor = 0, targets = { P(TARGET + V(2, 0, 2)), P(TARGET + V(-3, 0, -2)) } })
			end)
		end
	end
	h.advance(stop)
	rec.on = false
	local out: any = { phases = {}, made = 0, particles = 0, perSecond = 0, errs = errs, times = { cast = cast, release = release, land = land } }
	for _, p in PHASES do
		out.phases[p] = {}
	end
	local stamps = {}
	for _, ev in rec.events do
		if not VISUAL_KINDS[ev.kind] and ev.kind ~= "camera" then
			continue
		end
		local phase = ev.phase
		if not phase then
			local t = ev.t
			phase = if t < release - 1e-6 then "windup" elseif t < release + 0.1 then "release" elseif t < land - 0.03 then "travel" elseif t < land + 0.45 then "impact" else "linger"
		end
		local bucket = out.phases[phase]
		local L = bucket[ev.src]
		if not L then
			L = { pieces = 0, particles = 0, ctx = ev.ctx or "own", camera = ev.kind == "camera", calls = 0 }
			bucket[ev.src] = L
		end
		L.calls += 1
		if ev.kind == "particles" then
			L.particles += ev.n
			out.particles += ev.n
		elseif ev.kind ~= "camera" then
			L.camera = false
			L.pieces += ev.n
			out.made += ev.n
			table.insert(stamps, { t = ev.t, n = ev.n })
		end
	end
	-- the most pieces made in any one second
	table.sort(stamps, function(a, b)
		return a.t < b.t
	end)
	local j, sum = 1, 0
	for i = 1, #stamps do
		sum += stamps[i].n
		while stamps[i].t - stamps[j].t > 1 do
			sum -= stamps[j].n
			j += 1
		end
		out.perSecond = math.max(out.perSecond, sum)
	end
	out.left = h.live()
	out.fxStats = if h.FxLayers and h.FxLayers.stats then h.FxLayers.stats() else nil
	h.onError = nil
	return out
end

-- what each primitive is, to the eye: the move's own shape, a flash, a ring, sparks...
-- (a move whose own drawing is one ROLE, whatever number of calls it makes, reads as one layer)
local ROLE_OF = {
	flash = "flash", coreFlash = "flash", glowAt = "flash", light = "light", spotBurst = "light",
	disc = "ring", ring = "ring", shockRing = "ring", groundRing = "ring", ringPlane = "ring",
	rune = "glyph", glyph = "glyph", needles = "sparks", sparkSpray = "sparks", sparks = "sparks",
	chunks = "debris", debris = "debris", shards = "debris", crystals = "debris", decal = "mark",
	flourish = "element", explosion = "element", implode = "element", rays = "element", motes = "element",
	elementBurst = "element", puff = "element", emitAt = "element", gather = "charge", charge = "charge",
	dust = "smoke", smokePuff = "smoke", dustKick = "smoke", afterimage = "afterimage", ghost = "afterimage",
	ironGhost = "afterimage", sphere = "shell", distortion = "shell", cinematic = "cinematic", impact = "flash",
}
local function roleOf(src: string): string
	local kind = string.match(src, "^layer:(.+)$")
	if kind then
		local FxLayers = h.FxLayers
		return (FxLayers and FxLayers.ROLE and FxLayers.ROLE[kind]) or kind
	end
	local name = string.match(src, "%.([%w_]+)$") or src
	return ROLE_OF[name] or "core"
end
-- a move's layers counted three ways
local function count(r: any): any
	local c = { total = 0, own = 0, beat = 0, recipe = 0, camera = 0, phases = 0, ownPhases = 0, names = {}, roles = 0, ownRoles = 0, ownRoleNames = {}, kinds = {}, nKinds = 0, rPhases = 0, ownDrew = false }
	local ownRoleSeen = {}
	for _, p in PHASES do
		local any, anyOwn = false, false
		local names = {}
		local roleSeen = {}
		for src, L in r.phases[p] do
			if L.camera then
				c.camera += 1
				continue
			end
			if L.pieces + L.particles <= 0 then
				continue -- (a call that drew nothing on this tier)
			end
			any = true
			c.total += 1
			local kind = string.match(src, "^layer:(.+)$")
			if kind and not c.kinds[kind] then
				c.kinds[kind] = true
				c.nKinds += 1
			elseif L.ctx == "own" then
				c.ownDrew = true
			end
			c[L.ctx] = (c[L.ctx] or 0) + 1
			if L.ctx ~= "beat" then
				anyOwn = true
			end
			table.insert(names, src)
			local role = roleOf(src)
			if not roleSeen[role] then
				roleSeen[role] = true
				c.roles += 1
			end
			if L.ctx ~= "beat" and not ownRoleSeen[role] then
				ownRoleSeen[role] = true
				c.ownRoles += 1
				table.insert(c.ownRoleNames, role)
			end
		end
		table.sort(names)
		c.names[p] = names
		if any then
			c.phases += 1
		end
		-- (the phases the recipe's layers and the move's own shape drew in)
		for src, L in r.phases[p] do
			if not L.camera and L.pieces + L.particles > 0 and (L.ctx == "recipe" or L.ctx == "own") then
				c.rPhases += 1
				break
			end
		end
		if anyOwn then
			c.ownPhases += 1
		end
	end
	table.sort(c.ownRoleNames)
	return c
end

local rows, recipes = {}, {}
local hist = { total = {}, own = {}, phases = {}, roles = {}, ownRoles = {}, recipe = {}, rPhases = {}, static = {} }
local skippedBy, skippedN, fxErr = {}, 0, {}
local byTier = {}
local started = os.clock()
local list = {}
for _, ab in Abilities.list do
	if not OPT.only or OPT.only[ab.id] then
		table.insert(list, ab)
	end
end
local errors = {}
for i, ab in list do
	local r = playMove(ab)
	local c = count(r)
	for _, e in r.errs do
		table.insert(errors, ab.id .. ": " .. e)
	end
	local key = if ab.fx then "sig:" .. ab.fx else ab.shape .. ":" .. tostring(ab.element)
	local row = {
		ab.id, ab.group, ab.shape, ab.element, ab.tier, ab.slot, if ab.fx then "sig" else "shape", ab.cast or 0,
		c.total, c.own + c.recipe, c.beat, c.camera, c.phases, c.ownPhases, r.made, r.particles, r.perSecond,
		c.roles, c.ownRoles, table.concat(c.ownRoleNames, " "),
	}
	for _, p in PHASES do
		table.insert(row, table.concat(c.names[p], " "))
	end
	-- (vfx layers) the recipe: its layers this tier draws (its own shape counted as one), and
	-- what it really drew
	local static = 0
	if FxRecipes then
		static = #FxRecipes.forTier(FxRecipes.resolve(ab), OPT.tier)
	end
	local drawnLayers = c.nKinds + (if c.ownDrew then 1 else 0)
	table.insert(row, drawnLayers)
	table.insert(row, c.rPhases)
	table.insert(row, static)
	local kinds = {}
	for k in c.kinds do
		table.insert(kinds, k)
	end
	table.sort(kinds)
	table.insert(row, table.concat(kinds, " "))
	local spent = if r.fxStats then r.fxStats.maxMove else 0
	table.insert(row, spent)
	hist.recipe[math.min(drawnLayers, 20)] = (hist.recipe[math.min(drawnLayers, 20)] or 0) + 1
	hist.rPhases[c.rPhases] = (hist.rPhases[c.rPhases] or 0) + 1
	hist.static[static] = (hist.static[static] or 0) + 1
	if r.fxStats then
		for why, n in r.fxStats.byReason do
			skippedBy[why] = (skippedBy[why] or 0) + n
			skippedN += n
		end
		if r.fxStats.lastError then
			table.insert(fxErr, ab.id .. ": " .. r.fxStats.lastError)
		end
	end
	table.insert(rows, table.concat(row, "\t"))
	if not recipes[key] then
		recipes[key] = { key = key, n = 0, ex = ab.id, c = c, made = r.made }
	end
	recipes[key].n += 1
	local own = c.own + c.recipe
	hist.total[math.min(c.total, 20)] = (hist.total[math.min(c.total, 20)] or 0) + 1
	hist.own[math.min(own, 20)] = (hist.own[math.min(own, 20)] or 0) + 1
	hist.phases[c.phases] = (hist.phases[c.phases] or 0) + 1
	hist.roles[c.roles] = (hist.roles[c.roles] or 0) + 1
	hist.ownRoles[c.ownRoles] = (hist.ownRoles[c.ownRoles] or 0) + 1
	local bt = byTier[ab.tier] or { n = 0, total = 0, own = 0, min = 99, max = 0, made = 0, maxMade = 0, perSecond = 0, roles = 0, ownRoles = 0, phases = 0, rec = 0, rMin = 99, rMax = 0, st = 0, stMin = 99, stMax = 0, rPh = 0, rPhMin = 9 }
	bt.rec += drawnLayers
	bt.rMin, bt.rMax = math.min(bt.rMin, drawnLayers), math.max(bt.rMax, drawnLayers)
	bt.st += static
	bt.stMin, bt.stMax = math.min(bt.stMin, static), math.max(bt.stMax, static)
	bt.rPh += c.rPhases
	bt.rPhMin = math.min(bt.rPhMin, c.rPhases)
	bt.spent = (bt.spent or 0) + spent
	bt.spentMax = math.max(bt.spentMax or 0, spent)
	bt.roles += c.roles
	bt.ownRoles += c.ownRoles
	bt.phases += c.phases
	bt.n += 1
	bt.total += c.total
	bt.own += own
	bt.min = math.min(bt.min, c.total)
	bt.max = math.max(bt.max, c.total)
	bt.made += r.made
	bt.maxMade = math.max(bt.maxMade, r.made)
	bt.perSecond = math.max(bt.perSecond, r.perSecond)
	byTier[ab.tier] = bt
	if i % 50 == 0 then
		print(string.format("  %d / %d moves (%.0f s)", i, #list, os.clock() - started))
	end
end

-- the weapons' blows (WeaponFx.swing: a basic attack and a heavy, a family per style)
local weaponRows = {}
if OPT.weapons then
	local okW, Weapons = pcall(function()
		return require("../../tests/loader").require(h.shared.Hunter.Weapons)
	end)
	local bases = {}
	if okW and Weapons and Weapons.FAMILIES then
		local seen = {}
		for _, def in Weapons.list or {} do
			local fam = def.family
			if fam and not seen[fam] then
				seen[fam] = true
				table.insert(bases, { family = fam, base = def.id })
			end
		end
	end
	table.sort(bases, function(a, b)
		return a.family < b.family
	end)
	for _, w in bases do
		for _, heavy in { false, true } do
			h.reset()
			local okR, m = pcall(h.rig, w.base, V(0, 3, 0), 2)
			if not okR then
				continue
			end
			h.rec.on = true
			pcall(WeaponFx.swing, m, { power = 20, combo = if heavy then nil else 1, heavy = heavy, direction = V(0, 0, -1), sound = false })
			h.advance(0.12)
			pcall(WeaponFx.hit, V(0, 3, -3), WeaponFx.elementOf(m), 20, { heavy = heavy, dir = V(0, 0, -1), sound = false })
			h.advance(2.5)
			h.rec.on = false
			local srcs, made = {}, 0
			for _, ev in h.rec.events do
				if ev.kind ~= "camera" and ev.n > 0 and VISUAL_KINDS[ev.kind] then
					srcs[ev.src] = true
					if ev.kind ~= "particles" then
						made += ev.n
					end
				end
			end
			local names = {}
			for s in srcs do
				table.insert(names, s)
			end
			table.sort(names)
			local nRec = 0
			for _, nm in names do
				if string.sub(nm, 1, 6) == "layer:" then
					nRec += 1
				end
			end
			table.insert(weaponRows, table.concat({ w.family, WeaponFx.styleOf(m), if heavy then "heavy" else "basic", #names, made, nRec, table.concat(names, " ") }, "\t"))
		end
	end
end

fs.writeDir(OPT.out)
local head = { "id", "group", "shape", "element", "tier", "slot", "drawn_by", "cast", "layers", "own_layers", "beat_layers", "camera_cues", "phases", "own_phases", "pieces", "particles", "pieces_per_s_peak", "roles", "own_roles", "own_role_names" }
for _, p in PHASES do
	table.insert(head, p)
end
for _, x in { "recipe_layers_drawn", "recipe_phases_drawn", "recipe_layers_this_tier", "recipe_kinds_drawn", "recipe_pieces" } do
	table.insert(head, x)
end
fs.writeFile(OPT.out .. "/" .. TAG .. "_moves.tsv", table.concat(head, "\t") .. "\n" .. table.concat(rows, "\n") .. "\n")
local rl = {}
for _, r in recipes do
	table.insert(rl, r)
end
table.sort(rl, function(a, b)
	return a.key < b.key
end)
local rlines = { "recipe\tmoves\texample\tlayers\town_layers\tphases\tpieces\twindup\trelease\ttravel\timpact\tlinger" }
for _, r in rl do
	local c = r.c
	table.insert(rlines, table.concat({ r.key, r.n, r.ex, c.total, c.own + c.recipe, c.phases, r.made, table.concat(c.names.windup, " "), table.concat(c.names.release, " "), table.concat(c.names.travel, " "), table.concat(c.names.impact, " "), table.concat(c.names.linger, " ") }, "\t"))
end
fs.writeFile(OPT.out .. "/" .. TAG .. "_recipes.tsv", table.concat(rlines, "\n") .. "\n")
if #weaponRows > 0 then
	fs.writeFile(OPT.out .. "/" .. TAG .. "_weapons.tsv", "family\tstyle\tblow\tlayers\tpieces\trecipe_layers\tlayer_names\n" .. table.concat(weaponRows, "\n") .. "\n")
end
local S = {}
local function line(s)
	table.insert(S, s)
	print(s)
end
line(string.format("LAYER AUDIT (%s tier%s): %d moves, %d recipes (shape x element, or a signature effect)", OPT.tier, if OPT.root ~= "" then ", " .. OPT.root else "", #list, #rl))
local function histLine(name, t)
	local parts = {}
	for k = 0, 20 do
		if t[k] then
			table.insert(parts, string.format("%d:%d", k, t[k]))
		end
	end
	line(string.format("  %-28s %s", name, table.concat(parts, "  ")))
end
histLine("layers (all) -> moves", hist.total)
histLine("own+recipe layers -> moves", hist.own)
histLine("phases with a layer -> moves", hist.phases)
histLine("roles (all) -> moves", hist.roles)
histLine("own roles -> moves", hist.ownRoles)
local function atMost(t, k)
	local s = 0
	for x, n in t do
		if x <= k then
			s += n
		end
	end
	return s
end
line(string.format("  moves with 1-2 layers in all: %d; with 1-2 layers of their own (beats aside): %d; under 5 layers: %d; under 3 phases: %d",
	atMost(hist.total, 2) - (hist.total[0] or 0), atMost(hist.own, 2), atMost(hist.total, 4), atMost(hist.phases, 2)))
line(string.format("  by role (core shape, flash, ring, sparks, glyph, element, debris, mark, smoke, trail, afterimage...): moves whose own drawing is 1 role: %d, 1-2 roles: %d; moves under 5 roles in all: %d",
	atMost(hist.ownRoles, 1), atMost(hist.ownRoles, 2), atMost(hist.roles, 4)))
for t = 1, 6 do
	local bt = byTier[t]
	if bt then
		line(string.format("  tier %s: %3d moves  layers avg %.1f (min %d, max %d)  own avg %.1f  roles avg %.1f  own roles avg %.1f  phases avg %.1f  pieces avg %.0f (max %d)  peak pieces/s %d",
			Abilities.TIER_LETTER[t], bt.n, bt.total / bt.n, bt.min, bt.max, bt.own / bt.n, bt.roles / bt.n, bt.ownRoles / bt.n, bt.phases / bt.n, bt.made / bt.n, bt.maxMade, bt.perSecond))
	end
end
if FxRecipes then
	histLine("RECIPE layers drawn -> moves", hist.recipe)
	histLine("recipe layers this tier -> moves", hist.static)
	histLine("recipe phases drawn -> moves", hist.rPhases)
	line(string.format("  recipe: moves drawing under 5 layers: %d, under 3 phases: %d, under 3 layers: %d", atMost(hist.recipe, 4), atMost(hist.rPhases, 2), atMost(hist.recipe, 2)))
	for t = 1, 6 do
		local bt = byTier[t]
		if bt then
			line(string.format("  recipe tier %s: layers this tier avg %.1f (%d-%d)  drawn avg %.1f (%d-%d)  phases avg %.1f (min %d)  composer pieces avg %.0f (max %d)",
				Abilities.TIER_LETTER[t], bt.st / bt.n, bt.stMin, bt.stMax, bt.rec / bt.n, bt.rMin, bt.rMax, bt.rPh / bt.n, bt.rPhMin, bt.spent / bt.n, bt.spentMax))
		end
	end
	local sk = {}
	for why, n in skippedBy do
		table.insert(sk, why .. " " .. n)
	end
	table.sort(sk)
	line(string.format("  layers skipped (solo, by reason): %d (%s); layer errors: %d%s", skippedN, table.concat(sk, ", "), #fxErr, if #fxErr > 0 then " (" .. table.concat(fxErr, "; ", 1, math.min(#fxErr, 4)) .. ")" else ""))
end
line(string.format("  errors: %d%s", #errors, if #errors > 0 then " (" .. table.concat(errors, "; ", 1, math.min(#errors, 4)) .. ")" else ""))
line(string.format("  (%.0f s)", os.clock() - started))
fs.writeFile(OPT.out .. "/" .. TAG .. "_summary.txt", table.concat(S, "\n") .. "\n")
