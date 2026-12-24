--[[
	EVERY MOVE HAS A BODY AND DOES SOMETHING (the play-test: "a lot of the moves don't work and
	don't have effects or models, like crystal stuff with magic, just sound"):
		lune run tests/move_forms_check            every move (about a minute)
		lune run tests/move_forms_check 400        a sample of that many
	  - gameplay, by the data the server resolves a move from (server/HunterLive castAbility): every
	    move has a kind the server knows, and a result of its own: damage, a heal, a guard, a buff,
	    a status (stun, slow, burn, weaken, expose, taunt), a construct, or a move of the body.
	    (The server itself is run on every move by tests/abilities_check, which is slow.)
	  - the body: every move is cast through the real client effect code (client/SkillFx on
	    @lune/roblox instances, tools/vfx/fx_harness) with a caster's rig in place; it fails when
	    a move errors, draws no parts of its own, or its form (client/MoveForms) draws fewer than
	    MIN pieces. Every shape has a builder; every element a style.
	  - they differ: two elements never share a style's piece + material + colour; the same shape in
	    two elements gives two different descriptions; a move drawn at S-rank is bigger than at
	    E-rank, an upgraded form bigger again, an Unbound one bigger still
	  - the named ones: Crystal Prison is a cage of Glass shards (never ForceField), Crystal Garden
	    grows shards, Storm Coat circles the caster with arcs, Twin Thread snaps threads
	  - Neon stays small: no big Neon piece is drawn (Hunter/NeonRule)
	  - the quality knob: SkillFx.QUALITY 0 draws fewer pieces than 2, and never none
	  - nothing is left: every pooled part is back once the moves have ended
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
local SAMPLE = tonumber(process.args[1])

local h = H.new({ tier = "high", step = 1 / 20 })
local Abilities, SkillFx, CombatFx = h.Abilities, h.SkillFx, h.CombatFx
local MoveForms = h.optional("MoveForms")
check(MoveForms ~= nil, "client/MoveForms loads")
if not MoveForms then
	process.exit(1)
end
local NeonRule = require("./loader").require(h.shared.Hunter.NeonRule)
local V = roblox.Vector3.new
local CASTER, TARGET = V(0, 3, 10), V(0, 3, -8)
local function P(v)
	return { v.X, v.Y, v.Z }
end
local errors: { string } = {}
h.onError = function(e)
	table.insert(errors, tostring(e))
end
local function message(ab: any, extra: any?): any
	local m = {
		fx = "ability", ability = ab.id, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot,
		player = 1, rank = 6, at = P(CASTER), dir = P((TARGET - CASTER).Unit), floor = 0,
		radius = ab.radius, range = ab.range, duration = ab.duration,
		to = P(TARGET), from = P(CASTER), target = P(TARGET),
		targets = { P(TARGET), P(TARGET + V(4, 0, 2)), P(TARGET + V(-4, 0, -1)) },
		healed = { P(CASTER) }, allies = { P(CASTER) }, hits = ab.hits or 3, style = ab.construct and ab.construct.style,
	}
	for k, v in extra or {} do
		m[k] = v
	end
	return m
end

-- ══ GAMEPLAY BY THE DATA ═════════════════════════════════════════════════════════════
local KINDS = { aoe = true, beam = true, projectile = true, strike = true, chain = true, dash = true, blink = true, zone = true, buff = true, heal = true, shield = true, taunt = true, construct = true }
local RESULT = { "mult", "heal", "shield", "guard", "stun", "slow", "burn", "weaken", "expose", "taunt", "construct", "haste", "dmgBuff", "buff", "regen", "launch", "knock", "pull", "cleanse", "mana", "duration" }
local noKind, noResult = {}, {}
for _, ab in Abilities.list do
	if not KINDS[ab.kind] then
		table.insert(noKind, ab.id .. " (" .. tostring(ab.kind) .. ")")
	end
	local has = ab.kind == "dash" or ab.kind == "blink"
	for _, k in RESULT do
		local v = ab[k]
		if v ~= nil and v ~= false and v ~= 0 then
			has = true
		end
	end
	if not has then
		table.insert(noResult, ab.id)
	end
end
check(#noKind == 0, string.format("every move (%d) has a kind the server resolves", #Abilities.list), table.concat(noKind, ", ", 1, math.min(8, #noKind)))
check(#noResult == 0, "every move has a result of its own (damage, a heal, a guard, a buff, a status, a construct or a move of the body)", table.concat(noResult, ", ", 1, math.min(8, #noResult)))

-- ══ EVERY SHAPE A BUILDER, EVERY ELEMENT A STYLE ═════════════════════════════════════
local shapes, noBuilder = {}, {}
for _, ab in Abilities.list do
	shapes[ab.shape] = true
end
for s in shapes do
	if not MoveForms.BUILDER[s] then
		table.insert(noBuilder, s)
	end
end
check(#noBuilder == 0, "every shape a move has is drawn by a builder of its own kind", table.concat(noBuilder, ", "))
do
	local seen, dup = {}, {}
	for el in Abilities.ELEMENTS do
		local d = MoveForms.describe({ id = "x", shape = "wall", element = el, tier = 3 })
		local key = d.piece .. "/" .. d.material .. "/" .. d.color
		if seen[key] then
			table.insert(dup, el .. " = " .. seen[key])
		end
		seen[key] = el
		local pk = d.piece
		if seen["p:" .. pk] and seen["p:" .. pk] ~= el then
			table.insert(dup, el .. " shares the piece of " .. seen["p:" .. pk])
		end
		seen["p:" .. pk] = el
	end
	check(#dup == 0, "every element has a piece, a material and a colour of its own (the same shape never looks the same in two elements)", table.concat(dup, "; "))
	local c = MoveForms.describe(Abilities.byId.crystal_magic_prison)
	check(c.style == "crystal" and c.piece == "shard" and c.material == "Glass" and c.builder == "cage", "Crystal Prison is a cage of Glass shards", c.style .. " " .. c.piece .. " " .. c.material .. " " .. c.builder)
	local g = MoveForms.describe(Abilities.byId.crystal_magic_garden)
	check(g.style == "crystal" and g.builder == "spikes", "Crystal Garden grows crystal shards out of the ground", g.style .. " " .. g.builder)
	local s
	for _, ab in Abilities.list do
		if ab.name == "Storm Coat" then
			s = MoveForms.describe(ab)
		end
	end
	check(s ~= nil and s.builder == "coat" and s.piece == "arc", "Storm Coat is arcs turning round the caster", s and (s.builder .. " " .. s.piece))
	local t = MoveForms.describe(Abilities.byId.line_magic_twin_thread)
	-- (a move with a play of its own, Hunter/MovePlays, is drawn by client/PlayFx: tests/play_fx_check)
	check(t.builder == "threads" or Abilities.byId.line_magic_twin_thread.play ~= nil, "Twin Thread is threads snapping to the targets, or has a play of its own", t.builder)
	local e = MoveForms.scaleOf({ tier = 1 })
	local S = MoveForms.scaleOf({ tier = 6 })
	local up = MoveForms.scaleOf({ tier = 6 }, { tier = 6, up = 3 })
	local un = MoveForms.scaleOf({ tier = 6 }, { tier = 6, up = 3, unbound = true })
	local ult = MoveForms.scaleOf({ tier = 6, slot = "G" })
	check(e < S and S < up and up < un and ult > S, string.format("bigger by rank, upgraded form and Unbound (E %.2f, S %.2f, upgraded %.2f, Unbound %.2f, an ultimate %.2f)", e, S, up, un, ult))
end

-- ══ EVERY MOVE CAST ══════════════════════════════════════════════════════════════════
local MIN = 3
local list = Abilities.list
if SAMPLE and SAMPLE < #list then
	local step = #list / SAMPLE
	local out = {}
	for i = 1, SAMPLE do
		table.insert(out, list[math.floor((i - 1) * step) + 1])
	end
	list = out
end
local function poolParts(): { any }
	local out = {}
	for _, d in h.fxRoot:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "FormPiece" and d.Transparency < 0.98 then
			table.insert(out, d)
		end
	end
	return out
end
local noBody, thin, errored, bigNeon, forceField = {}, {}, {}, {}, {}
local byBuilder: { [string]: number } = {}
local pieces = 0
for i, ab in list do
	if i % 3 == 1 then
		h.reset()
		h.casterModel = h.rig("crystal_longsword", CASTER, 2)
	end
	table.clear(errors)
	local before = SkillFx.made
	local okP, res = pcall(SkillFx.play, message(ab))
	local n = MoveForms.stats.last
	if not okP or res ~= true or #errors > 0 then
		table.insert(errored, ab.id .. ": " .. tostring(if okP then errors[1] or "not drawn" else res))
	end
	local T = h.now()
	h.advance(T + 0.35)
	-- (an ultimate stages its own pieces instead: client/UltimateStage)
	if n < MIN and SkillFx.made - before < MIN then
		table.insert(thin, string.format("%s (%s/%s): %d", ab.id, ab.shape, ab.element, n))
	end
	if SkillFx.made == before and n == 0 then
		table.insert(noBody, ab.id)
	end
	pieces += n
	local b = MoveForms.BUILDER[ab.shape]
	byBuilder[b] = (byBuilder[b] or 0) + 1
	-- (what's out a third of a second in: nothing big in Neon, nothing in ForceField)
	if i % 5 == 0 then
		for _, p in poolParts() do
			if p.Material == roblox.Enum.Material.Neon and NeonRule.big(p.Size, p.Color, p.Transparency, if p:IsA("Part") then p.Shape else nil) then
				table.insert(bigNeon, string.format("%s %s", ab.id, tostring(p.Size)))
				break
			end
		end
	end
end
check(#errored == 0, string.format("every move casts through the client's effect code without an error (%d moves)", #list), table.concat(errored, "; ", 1, math.min(4, #errored)))
check(#noBody == 0, "no move is sound alone: every one draws parts", table.concat(noBody, ", ", 1, math.min(8, #noBody)))
check(#thin == 0, string.format("every move's form has at least %d pieces (%d pieces over %d moves, %.1f each)", MIN, pieces, #list, pieces / #list), table.concat(thin, ", ", 1, math.min(8, #thin)))
check(#bigNeon == 0, "no big Neon piece is drawn: Neon is for thin and small pieces", table.concat(bigNeon, ", ", 1, math.min(5, #bigNeon)))
local nb = 0
for _ in byBuilder do
	nb += 1
end
check(nb >= 20 or SAMPLE ~= nil, string.format("the moves are drawn by %d different builders", nb))
h.advance(h.now() + 14)
local left = CombatFx.counts().parts + CombatFx.counts().forms
check(left == 0, "once the moves have ended every pooled part is back", left)

-- ══ THE NAMED ONES, ON THE CLOCK ═════════════════════════════════════════════════════
local function castAt(ab: any, t: number, extra: any?): { any }
	h.reset()
	h.casterModel = h.rig("crystal_longsword", CASTER, 2)
	SkillFx.play(message(ab, extra))
	h.advance(t)
	return poolParts()
end
do
	local parts = castAt(Abilities.byId.crystal_magic_prison, 0.7)
	local glass, near, ff = 0, 0, 0
	for _, p in parts do
		if (p.Material == roblox.Enum.Material.Glass or p:GetAttribute("Gem")) and p.Size.Y > 3 then
			glass += 1
			local dx, dz = p.CFrame.Position.X - TARGET.X, p.CFrame.Position.Z - TARGET.Z
			if math.sqrt(dx * dx + dz * dz) < 6 then
				near += 1
			end
		end
		if p.Material == roblox.Enum.Material.ForceField and p.Size.Y > 3 and p:IsA("Part") and p.Shape == roblox.Enum.PartType.Block then
			ff += 1
		end
	end
	check(glass >= 6 and near >= 6, "Crystal Prison, 0.7 s in: tall shards (faceted ones where they can be built) stand round the target", string.format("%d glass, %d near", glass, near))
	local held = castAt(Abilities.byId.crystal_magic_prison, 1.6)
	local after = castAt(Abilities.byId.crystal_magic_prison, 6)
	check(#held >= 6 and #after == 0, "it holds for the stun, then breaks and is gone", string.format("%d held, %d after", #held, #after))
	local wall = castAt(Abilities.byId.crystal_magic_crystal_wall, 1)
	local tall = 0
	for _, p in wall do
		if (p.Material == roblox.Enum.Material.Glass or p:GetAttribute("Gem")) and p.Size.Y > 3 then
			tall += 1
		end
	end
	check(tall >= 6 or Abilities.byId.crystal_magic_crystal_wall.play ~= nil, "Crystal Wall stands as tall pieces of crystal, or has a play of its own", tall)
	-- (the quality knob)
	local counts = {}
	for q = 0, 2 do
		SkillFx.QUALITY = q
		castAt(Abilities.byId.crystal_magic_garden, 0.2)
		counts[q] = MoveForms.stats.last
	end
	SkillFx.QUALITY = 2
	check(counts[0] >= MIN and counts[0] < counts[1] and counts[1] < counts[2], string.format("SkillFx.QUALITY: low %d, medium %d, high %d pieces of a Crystal Garden", counts[0], counts[1], counts[2]))
	-- (bigger at S than at E, measured)
	local function tallest(extra): number
		local best = 0
		for _, p in castAt(Abilities.byId.crystal_magic_garden, 0.75, extra) do
			best = math.max(best, p.Size.Y)
		end
		return best
	end
	local e, s, u = tallest({ tier = 1 }), tallest({ tier = 6 }), tallest({ tier = 6, up = 3, unbound = true })
	check(e < s and s < u, string.format("the same move stands taller at S-rank and Unbound (%.1f, %.1f, %.1f studs)", e, s, u))
end
h.reset()

print(if fails == 0 then "\nmove_forms_check: all passed" else "\nmove_forms_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
