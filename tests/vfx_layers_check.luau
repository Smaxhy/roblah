--[[
	EVERY MOVE IN LAYERS: each move's recipe of effect layers across its phases (client/FxRecipes)
	and the composer that draws them (client/FxLayers), through the real client effect code on
	@lune/roblox instances and a clock (tools/vfx/fx_harness):
		lune run tests/vfx_layers_check
	  - the recipes: every one of the moves resolves to at least 5 layers across at least 3 phases
	    (wind-up, release, travel, impact, linger) on a PC, at most 12; a phone keeps at least 3
	    (it drops the cheap-to-miss ones first); a higher tier never has fewer, the tiers' averages
	    rise E to S, and S-rank, ultimates and Monarchs' moves have 8 to 12. Every layer is one the
	    composer can draw; every element has an impact of its own (not just a colour)
	  - on the clock, a move of every element at every tier, on each quality tier (a PC at a high
	    graphics level, any other PC, a phone): what it really draws is at least 5 layers in at
	    least 3 phases (a phone 3), with no error, and once what lingers has gone nothing is left:
	    no pooled part, beam rig, sprite, plane or light out, no glow on the caster, no move still
	    live, no loose instance
	  - a weapon's blow in every style: an inner bright arc, a glow arc and a dust kick over its own
	    coloured one; a heavy blow an afterimage and debris; an enchant tints them
	  - a big group fight (4 Hunters casting and swinging, 20 monsters striking back) on each tier:
	    every pool stays under its cap, Highlights under the composer's, the budget drops layers
	    when the screen is full (priority 3 first) and every move still draws its priority-1
	    layers; when it's over nothing is left
	  - everything dropped mid-move (FxLayers.cleanup): nothing pending draws afterwards
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local H = require("../tools/vfx/fx_harness")

local fails = 0
local function check(ok, msg, detail)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end

local h = H.new({ tier = "high", step = 1 / 30 })
local Abilities, SkillFx, WeaponFx, CombatFx, FxLayers = h.Abilities, h.SkillFx, h.WeaponFx, h.CombatFx, h.FxLayers
local FxRecipes = h.optional("FxRecipes")
check(FxLayers ~= nil and FxRecipes ~= nil, "client/FxLayers and client/FxRecipes load")
if not FxLayers or not FxRecipes then
	process.exit(1)
end
local V = roblox.Vector3.new
local C3 = roblox.Color3.fromRGB
local CASTER = V(0, 3, 10)
local TARGET = V(0, 3, -8)
local function P(v)
	return { v.X, v.Y, v.Z }
end
local errors: { string } = {}
h.onError = function(e)
	table.insert(errors, tostring(e))
end

-- ══ THE RECIPES ══════════════════════════════════════════════════════════════════════
local bad, phone, big, unknown, scale, ults, awake = {}, {}, {}, {}, {}, {}, {}
local byTier = { {}, {}, {}, {}, {}, {} }
for _, ab in Abilities.list do
	local r = FxRecipes.resolve(ab)
	for _, L in r.layers do
		if L.kind ~= "core" and not FxLayers.KIND[L.kind] then
			unknown[L.kind] = true
		end
	end
	local cap = if ab.slot == "G" then FxRecipes.MAX_LAYERS_ULT else FxRecipes.MAX_LAYERS
	for _, q in { "base", "high" } do
		local list = FxRecipes.forTier(r, q)
		if #list < FxRecipes.MIN_LAYERS or FxRecipes.phasesOf(list) < FxRecipes.MIN_PHASES or #list > cap then
			table.insert(bad, string.format("%s %s: %d layers, %d phases", ab.id, q, #list, FxRecipes.phasesOf(list)))
		end
	end
	local low = FxRecipes.forTier(r, "low")
	if #low < FxRecipes.PHONE_MIN or FxRecipes.phasesOf(low) < 3 then
		table.insert(phone, string.format("%s: %d layers, %d phases", ab.id, #low, FxRecipes.phasesOf(low)))
	end
	local hi = FxRecipes.forTier(r, "high")
	if ab.slot == "G" then
		-- (an ultimate: its own four acts, gather, go off, land with a quake, linger)
		local quake = false
		for _, L in r.layers do
			if L.kind == "hitFlash" and L.cue and L.cue.quake and L.cue.cinematic then
				quake = true
			end
		end
		if #hi < FxRecipes.ULT_MIN_LAYERS or #hi > FxRecipes.MAX_LAYERS_ULT or FxRecipes.phasesOf(hi) < FxRecipes.ULT_MIN_PHASES or not quake then
			table.insert(ults, string.format("%s %d layers, %d phases, quake %s", ab.id, #hi, FxRecipes.phasesOf(hi), tostring(quake)))
		end
	elseif (ab.tier >= 6 or ab.monarch) and (#hi < 8 or #hi > 12) then
		table.insert(big, ab.id .. " " .. #hi)
	end
	-- (its awakened mode, mastery V: more layers, its own look)
	local aw = FxRecipes.resolve(ab, "awakened")
	if not aw.awakened or aw.count <= r.count and r.count < FxRecipes.MAX_LAYERS_ULT or aw.count > FxRecipes.MAX_LAYERS_ULT then
		table.insert(awake, string.format("%s %d -> %d", ab.id, r.count, aw.count))
	end
	table.insert(byTier[ab.tier], #FxRecipes.forTier(r, "high"))
	-- (the same move a tier up never has fewer)
	local prev = 0
	for t = 1, 6 do
		local copy = table.clone(ab)
		copy.id = nil
		copy.tier = t
		local n = FxRecipes.resolve(copy).count
		if n < prev then
			table.insert(scale, ab.id .. " at " .. t)
		end
		prev = n
	end
end
local names = {}
for k in unknown do
	table.insert(names, k)
end
check(#names == 0, "every layer in every recipe is one the composer draws", table.concat(names, ", "))
check(#bad == 0, string.format("every move (%d) resolves to %d-%d layers across at least %d phases on a PC (base and high)", #Abilities.list, FxRecipes.MIN_LAYERS, FxRecipes.MAX_LAYERS, FxRecipes.MIN_PHASES), bad[1])
check(#phone == 0, string.format("on a phone every move keeps at least %d layers across 3 phases", FxRecipes.PHONE_MIN), phone[1])
check(#big == 0, "S-rank moves and Monarchs' moves have 8 to 12 layers", big[1])
check(#ults == 0, string.format("every ultimate (G) is drawn big: %d-%d layers over at least %d phases, the screen quakes and the cinematic plays", FxRecipes.ULT_MIN_LAYERS, FxRecipes.MAX_LAYERS_ULT, FxRecipes.ULT_MIN_PHASES), ults[1])
check(#awake == 0, "every move's awakened mode (mastery V) is drawn with more layers than the move as written", awake[1])
do
	-- (and in other colours: no element's awakened palette is its plain one)
	local same = {}
	for el, E in Abilities.ELEMENTS do
		local A = Abilities.AWAKENED[el]
		if not A or (A.core[1] == E.core[1] and A.core[2] == E.core[2] and A.core[3] == E.core[3]) then
			table.insert(same, el)
		end
	end
	check(#same == 0, "every element's awakened mode has a palette of its own", table.concat(same, ", "))
end
check(#scale == 0, "a move a tier higher never has fewer layers", scale[1])
local avgs, rising = {}, true
for t = 1, 6 do
	local s = 0
	for _, n in byTier[t] do
		s += n
	end
	avgs[t] = s / math.max(1, #byTier[t])
	if t > 1 and avgs[t] <= avgs[t - 1] then
		rising = false
	end
end
check(rising, string.format("the tiers' layers rise E to S (high: %.1f %.1f %.1f %.1f %.1f %.1f)", avgs[1], avgs[2], avgs[3], avgs[4], avgs[5], avgs[6]))
do
	local seen, dup = {}, {}
	for el, E in FxRecipes.ELEMENT do
		if seen[E.impact] then
			table.insert(dup, el .. "/" .. seen[E.impact])
		end
		seen[E.impact] = el
	end
	check(#dup == 0, "every element lands with an impact of its own (fire's flames, frost's shards, lightning's forks, wind's spirals, earth's rocks, the void's tendrils...)", dup[1])
	local q = { low = 0, base = 0, high = 0 }
	local r = FxRecipes.resolve(Abilities.byId.inferno or Abilities.list[#Abilities.list])
	for k in q do
		q[k] = #FxRecipes.forTier(r, k)
	end
	check(q.low < q.base and q.base <= q.high, string.format("a phone drops the cheap-to-miss layers first (an S-rank ultimate: phone %d, PC %d, PC high %d)", q.low, q.base, q.high))
end

-- ══ ON THE CLOCK ══════════════════════════════════════════════════════════════════════
local SELF = { nova = true, shockwave = true, aura = true, haste = true, dome = true, ward = true, renew = true, cleanse = true, taunt = true, motes = true, orbit = true, field = true }
local function message(ab: any, from: Vector3?, to: Vector3?, player: number?, targets: { any }?): any
	local a, b = from or CASTER, to or TARGET
	return {
		fx = "ability", ability = ab.id, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot,
		player = player or 1, rank = 6, at = P(a), dir = P((b - a).Unit), floor = 0,
		radius = ab.radius, range = ab.range, duration = ab.duration,
		to = P(b), from = P(a), target = P(b),
		targets = targets or { P(b), P(b + V(4, 0, 2)), P(b + V(-4, 0, -1)) },
		healed = { P(a) }, allies = { P(a) }, hits = ab.hits or 3, style = ab.construct and ab.construct.style,
	}
end
local function setTier(t: string)
	CombatFx.forceTier = t
	pcall(CombatFx.refresh)
end
-- what's left out once everything has faded
local function leftovers(): string?
	local L = h.live()
	local st = FxLayers.stats()
	local bits = {}
	for _, k in { "pooledParts", "sprites", "planes", "rigs", "lightsOn", "highlights", "loose" } do
		if (L[k] or 0) > 0 then
			local what = ""
			if k == "loose" then
				what = " (" .. tostring(L.looseList[1]) .. ")"
			elseif k == "highlights" then
				for _, d in h.workspace:GetDescendants() do
					if d:IsA("Highlight") then
						what = string.format(" (%s on %s, enabled %s)", d.Name, if d.Parent then d.Parent.Name else "-", tostring(d.Enabled))
						break
					end
				end
			end
			table.insert(bits, k .. " " .. L[k] .. what)
		end
	end
	if st.active > 0 then
		table.insert(bits, "moves still live " .. st.active)
	end
	return if #bits > 0 then table.concat(bits, ", ") else nil
end
-- the moves played: for each element, a move at each tier it has (and every Monarch's S-rank)
local sample, have = {}, {}
for _, ab in Abilities.list do
	local key = tostring(ab.element) .. ":" .. ab.tier
	if not have[key] or (ab.monarch and ab.tier >= 5 and not have["mon:" .. ab.monarch]) then
		have[key] = true
		if ab.monarch and ab.tier >= 5 then
			have["mon:" .. ab.monarch] = true
		end
		table.insert(sample, ab)
	end
end
-- one move start to finish; what it drew: the layers (its kinds, and its own shape) and phases
local function playOne(ab: any): (number, number, string?)
	h.reset()
	FxLayers.resetStats()
	table.clear(errors)
	h.casterModel = h.rig("crystal_longsword", CASTER, 2)
	local cast = ab.cast or 0
	local madeBefore = SkillFx.made
	if cast > 0 then
		SkillFx.cast({ fx = "abilityCast", ability = ab.id, element = ab.element, tier = ab.tier, slot = ab.slot, player = 1, at = P(CASTER), cast = cast, floor = 0 })
	end
	h.at(cast, function()
		SkillFx.play(message(ab))
	end)
	if ab.kind == "construct" then
		h.at(cast + 0.6, function()
			SkillFx.tick({ fx = "abilityTick", ability = ab.id, player = 1, at = P(TARGET + V(3, 0, 6)), to = P(TARGET), hit = true, floor = 0 })
		end)
		h.at(cast + 1.4, function()
			SkillFx.tick({ fx = "abilityTick", ability = ab.id, player = 1, done = true })
		end)
	end
	-- (on past where it lands, what lingers after it (a meteor's own crater fades for 6 s), and a
	-- ward's or a field's own duration)
	local wait = 0.08
	if ab.kind == "projectile" then
		wait = math.clamp((TARGET - CASTER).Magnitude / (ab.speed or 130), 0.05, 1.2)
	elseif type(ab.delay) == "number" then
		wait = math.clamp(ab.delay, 0.05, 1.5)
	end
	h.advance(cast + wait + 7.5 + math.clamp(tonumber(ab.duration) or 0, 0, 12))
	local st = FxLayers.stats()
	local own = SkillFx.made > madeBefore
	local recipe = FxRecipes.resolve(ab)
	local kinds, phases, seenP = 0, 0, {}
	if own then
		kinds += 1
		seenP.release = true
	end
	for _, L in recipe.layers do
		if L.kind ~= "core" and (st.byKind[L.kind] or 0) > 0 then
			kinds += 1
			seenP[L.phase] = true
		end
	end
	for _ in seenP do
		phases += 1
	end
	local err = st.lastError or errors[1]
	return kinds, phases, err
end
local TIERS = { high = { min = 5 }, base = { min = 5 }, low = { min = FxRecipes.PHONE_MIN } }
for _, q in { "high", "base", "low" } do
	setTier(q)
	local short, flat, errs, left = {}, {}, {}, {}
	local total = 0
	for _, ab in sample do
		local kinds, phases, err = playOne(ab)
		total += kinds
		if kinds < TIERS[q].min then
			table.insert(short, ab.id .. " " .. kinds)
		end
		if phases < 3 then
			table.insert(flat, ab.id .. " " .. phases)
		end
		if err then
			table.insert(errs, ab.id .. ": " .. err)
		end
		local l = leftovers()
		if l then
			table.insert(left, ab.id .. ": " .. l)
		end
	end
	check(#short == 0 and #flat == 0, string.format("%s: each of %d moves (every element, every tier) draws at least %d layers in at least 3 phases (avg %.1f)", q, #sample, TIERS[q].min, total / #sample), short[1] or flat[1])
	check(#errs == 0, string.format("%s: no layer errors", q), errs[1])
	check(#left == 0, string.format("%s: after what lingers nothing is left (pooled parts, rigs, sprites, planes, lights, body glow, live moves)", q), left[1])
end

-- ══ AN NPC TEAMMATE'S MOVE, AND AN AWAKENED ONE ════════════════════════════════════════
-- (server/HunterLive/Allies sends its moves with no player; an awakened move (mastery V) comes
-- with awakened = true and is drawn in its own colours with its own extra layers)
setTier("high")
do
	local errs, more = {}, 0
	for _, id in { "cleave", "mend", "little_star", "rebirth", "world_cleaver", "frost_nova" } do
		local ab = Abilities.byId[id]
		if ab then
			for _, mode in { "npc", "awakened" } do
				h.reset()
				FxLayers.resetStats()
				table.clear(errors)
				h.casterModel = h.rig("crystal_longsword", CASTER, 2)
				local m = message(ab)
				if mode == "npc" then
					m.player, m.npc = nil, true
				else
					m.awakened = true
				end
				h.at(0, function()
					SkillFx.play(m)
				end)
				h.advance(8 + math.clamp(tonumber(ab.duration) or 0, 0, 12))
				local st = FxLayers.stats()
				local err = st.lastError or errors[1]
				if err then
					table.insert(errs, id .. " (" .. mode .. "): " .. tostring(err))
				end
				local l = leftovers()
				if l then
					table.insert(errs, id .. " (" .. mode .. ") left: " .. l)
				end
				local plain = FxRecipes.resolve(ab).count
				if mode == "awakened" and (FxRecipes.resolve(ab, "awakened").count > plain or plain >= FxRecipes.MAX_LAYERS_ULT) then
					more += 1
				end
			end
		end
	end
	check(#errs == 0, "an NPC teammate's move (no player) and an awakened move draw without errors and leave nothing behind", errs[1])
	check(more >= 6, "and the awakened ones draw more layers than the move as written, up to the cap (" .. more .. ")")
	local fire, fireAw = SkillFx.palette("fire"), SkillFx.palette("fire", true)
	check(fire.core ~= fireAw.core and fireAw.awakened == true, "an awakened move's palette is its own (fire burns blue-white)")
end

-- ══ A WEAPON'S BLOW ═══════════════════════════════════════════════════════════════════
setTier("high")
do
	local missing = {}
	for style in FxRecipes.SWING_STYLES do
		for _, heavy in { false, true } do
			h.reset()
			FxLayers.resetStats()
			local m = h.rig("crystal_longsword", V(0, 3, 0), 2)
			h.casterModel = m
			pcall(function()
				(m :: any):SetAttribute("WeaponStyle", style)
			end)
			pcall(WeaponFx.swing, m, { power = 20, combo = if heavy then nil else 1, heavy = heavy, direction = V(0, 0, -1), sound = false })
			h.advance(0.5)
			local st = FxLayers.stats()
			local want = { "dustKick" }
			if FxRecipes.SWING_STYLES[style] ~= "none" then
				table.insert(want, "innerArc")
				table.insert(want, "glowArc")
			end
			if heavy then
				table.insert(want, "afterimage")
				table.insert(want, "heavyDebris")
			end
			for _, k in want do
				if (st.byKind[k] or 0) == 0 then
					table.insert(missing, style .. (if heavy then " heavy: " else ": ") .. k)
				end
			end
		end
	end
	check(#missing == 0, "every weapon style's blow lays an inner bright arc, a glow arc and a dust kick over its own; a heavy one an afterimage and debris", missing[1])
	h.reset()
	local ench = C3(120, 255, 200)
	local M = FxLayers.swing({ origin = V(0, 3, 0), dir = V(0, 0, -1), right = V(1, 0, 0), up = V(0, 1, 0), reach = 4, scale = 1, stars = 2, style = "slash", pal = { color = C3(220, 230, 255), light = C3(255, 255, 255), deep = C3(60, 70, 90) }, heavy = true, enchant = ench })
	check(M ~= nil and M.tint == ench and M.drawn >= 4, string.format("an enchanted heavy blow is drawn in its enchant's tint (%d layers)", if M then M.drawn else 0))
	h.advance(3)
	check(leftovers() == nil, "and nothing is left after a blow", leftovers())
end

-- ══ THE GROUP FIGHT: 4 Hunters, 20 monsters (tools/vfx/fx_harness: h.groupFight) ══════════
local fight = {}
for _, q in { "high", "base", "low" } do
	setTier(q)
	local f = h.groupFight()
	fight[q] = f
	local peak, st, caps = f.peak, f.stats, f.caps
	check(peak.parts <= f.partCap and peak.sprites <= caps.sprites and peak.planes <= caps.planes and peak.lights <= f.lightCap and peak.highlights <= FxLayers.CAPS[q].highlights,
		string.format("%s: a 4-Hunter, 20-monster fight keeps every pool under its cap: parts %d/%d, sprites %d/%d, planes %d/%d, lights %d/%d, body glows %d/%d",
			q, peak.parts, f.partCap, peak.sprites, caps.sprites, peak.planes, caps.planes, peak.lights, f.lightCap, peak.highlights, FxLayers.CAPS[q].highlights))
	local dropped = (st.byReason.second or 0) + (st.byReason.move or 0) + (st.byReason.pool or 0)
	local fewest = math.huge
	for _, M in f.moves do
		if M.released then
			fewest = math.min(fewest, M.drawn + 1)
		end
	end
	f.dropped, f.fewest = dropped, fewest
	check((st.byKind.hitFlash or 0) >= f.casts and (st.byKind.muzzle or 0) >= f.casts and fewest >= TIERS[q].min,
		string.format("%s: every one of the %d moves still draws its priority-1 layers (hit flash %d, muzzle %d; the fewest layers a move drew: %d); the budget dropped %d layers (the pools full %d, a second's %d, a move's %d)",
			q, f.casts, st.byKind.hitFlash or 0, st.byKind.muzzle or 0, fewest, dropped, st.byReason.pool or 0, st.byReason.second or 0, st.byReason.move or 0))
	check(st.lastError == nil and #f.errors == 0, string.format("%s: no errors in the fight", q), st.lastError or f.errors[1])
	h.advance(15)
	check(leftovers() == nil, string.format("%s: when it's over nothing is left", q), leftovers())
end

-- ══ DROPPED MID-MOVE ═══════════════════════════════════════════════════════════════════
setTier("high")
do
	h.reset()
	FxLayers.resetStats()
	local ab = Abilities.byId.inferno or Abilities.list[#Abilities.list]
	h.casterModel = h.rig("crystal_longsword", CASTER, 2)
	SkillFx.cast({ fx = "abilityCast", ability = ab.id, element = ab.element, tier = ab.tier, slot = ab.slot, player = 1, at = P(CASTER), cast = math.max(0.6, ab.cast or 0), floor = 0 })
	h.advance(0.1)
	local drawn = FxLayers.stats().drawn
	FxLayers.cleanup()
	CombatFx.cleanup()
	h.advance(5)
	check(FxLayers.stats().drawn == drawn and leftovers() == nil, string.format("a fight's end (FxLayers.cleanup) drops what was pending: nothing more drawn (%d), nothing left", FxLayers.stats().drawn - drawn), leftovers())
end

-- ══ THE NUMBERS FOR THE RECORD ═════════════════════════════════════════════════════════
print("")
for _, q in { "high", "base", "low" } do
	local f = fight[q]
	if f then
		print(string.format("%-4s group fight (4 Hunters, 20 monsters: %d moves, %d blows, %d monster strikes): peak parts %d/%d, sprites %d/%d, planes %d/%d, lights %d/%d, beam rigs %d, body glows %d | composer: %d layers drawn, %d dropped (pools full %d, a second's %d, a move's %d), fewest a move drew %d, peak %d pieces/s (cap %d) | particles peak %d/s",
			q, f.casts, f.blows, f.strikes, f.peak.parts, f.partCap, f.peak.sprites, f.caps.sprites, f.peak.planes, f.caps.planes, f.peak.lights, f.lightCap, f.peak.rigs, f.peak.highlights,
			f.stats.drawn, f.dropped or 0, f.stats.byReason.pool or 0, f.stats.byReason.second or 0, f.stats.byReason.move or 0, f.fewest or 0, f.stats.peakSecond, FxLayers.CAPS[q].second, f.particlePeak))
	end
end
print("")
if fails > 0 then
	print(fails .. " check(s) failed")
	process.exit(1)
end
print("Every move is drawn in layers across its phases, more for a bigger move, a phone keeps the ones that matter, every cap holds and nothing is left behind.")
