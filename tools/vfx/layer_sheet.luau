--[[
	THE LAYERED MOVES, FRAME BY FRAME: a move's wind-up, release, impact and linger drawn as four
	frames in a row, a row a move, for tools/vfx/render_fx.py to draw (it doesn't draw Roblox's
	particles as Roblox does, nor its lights, so judge the layering, timing and colour by it):
		lune run tools/vfx/layer_sheet.luau -- [--tag=after] [--root=DIR] [--tier=high|base|low]
		python3 tools/vfx/render_fx.py layers_moves_a_after   (and _moves_b_, _moves_c_, _weapons_)
	--root=DIR plays another checkout's code (an older one: the same moves "before"), --tier the
	quality tier (default high). Each page is one dump: tools/vfx/shots/layers_<page>_<tag>_dump.json.
	The camera looks across the line from the caster (0, 3, 10) to the target (0, 3, -8).
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local H = require("./fx_harness")

local OPT = { tag = "after", root = "", tier = "high", only = nil :: string? }
for _, a in process.args do
	if string.sub(a, 1, 6) == "--tag=" then
		OPT.tag = string.sub(a, 7)
	elseif string.sub(a, 1, 7) == "--root=" then
		OPT.root = string.sub(a, 8)
	elseif string.sub(a, 1, 7) == "--tier=" then
		OPT.tier = string.sub(a, 8)
	elseif string.sub(a, 1, 7) == "--page=" then
		OPT.only = string.sub(a, 8)
	end
end

local h = H.new({ tier = OPT.tier, root = OPT.root, step = 1 / 60 })
local Abilities, SkillFx, WeaponFx = h.Abilities, h.SkillFx, h.WeaponFx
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
-- where it lands, and how long after its release (SkillFx's own reckoning)
local function lands(ab: any): (Vector3, number)
	local self = SELF[ab.shape] or ab.center == "self"
	local at = if self then CASTER else TARGET
	local wait = 0.08
	if ab.kind == "projectile" then
		wait = math.clamp((at - CASTER).Magnitude / (ab.speed or 130), 0.05, 1.2)
	elseif type(ab.delay) == "number" then
		wait = math.clamp(ab.delay, 0.05, 1.5)
	end
	return at, wait
end
-- the camera: off to the side, both ends of the move in the frame (or close on the caster)
local function cam(at: Vector3, near: boolean?): any
	if near then
		return { { at.X + 9, at.Y + 6, at.Z + 9 }, { at.X, at.Y + 0.4, at.Z - 1.5 } }
	end
	local mid = (CASTER + at) / 2
	local span = (CASTER - at).Magnitude
	local f = math.clamp(span / 18, 0.8, 1.4)
	return { { mid.X + 17 * f, mid.Y + 10 * f, mid.Z + 7 * f }, { mid.X, mid.Y - 0.5, mid.Z } }
end

-- a move's four frames: { tag, t, run, cam }
local function frames(id: string): { any }
	local ab = Abilities.byId[id]
	assert(ab, "no move " .. id)
	local cast = ab.cast or 0
	local at, wait = lands(ab)
	local self = at == CASTER
	local function run()
		h.casterModel = h.rig(if ab.element == "holy" or ab.element == "life" then "deep_gate_staff" else "crystal_longsword", CASTER, 2)
		if cast > 0 then
			SkillFx.cast({ fx = "abilityCast", ability = id, element = ab.element, tier = ab.tier, slot = ab.slot, player = 1, at = P(CASTER), cast = cast, floor = 0 })
		end
		h.at(cast, function()
			SkillFx.play(message(ab))
		end)
	end
	local tierL = ({ "E", "D", "C", "B", "A", "S" })[ab.tier] or "?"
	local name = string.format("%s (%s %s, %s-rank%s)", ab.name or id, ab.element, ab.shape, tierL, if ab.slot == "G" then " ult" elseif ab.monarch then " Monarch" else "")
	local c = cam(at, self)
	return {
		{ name .. " / wind-up", if cast > 0 then math.max(0.1, cast * 0.7) else 0.03, run, c },
		{ name .. " / release", cast + 0.07, run, c },
		{ name .. " / impact", cast + wait + 0.09, run, c },
		{ name .. " / linger", cast + wait + 0.95, run, c },
	}
end
-- a weapon's blow: the swing, the strike, the hit, what's left
local function blow(base: string, heavy: boolean, label: string): { any }
	local function run()
		local m = h.rig(base, V(0, 3, 0), 3)
		h.casterModel = m
		pcall(WeaponFx.swing, m, { power = 30, combo = if heavy then nil else 1, heavy = heavy, direction = V(0, 0, -1), sound = false, hit = true })
		h.at(0.1, function()
			pcall(WeaponFx.hit, V(0, 3, -3.2), WeaponFx.elementOf(m), 30, { heavy = heavy, dir = V(0, 0, -1), sound = false })
		end)
	end
	local c = { { 9, 6.5, 6 }, { 0, 2.2, -2 } }
	local name = label .. (if heavy then " heavy" else " basic")
	return {
		{ name .. " / swing", 0.03, run, c },
		{ name .. " / strike", 0.08, run, c },
		{ name .. " / hit", 0.16, run, c },
		{ name .. " / after", 0.6, run, c },
	}
end

local PAGES = {
	moves_a = { "fireball", "frost_nova", "ice_spikes", "thunder_spear", "chain_lightning", "entangling_roots" },
	moves_b = { "gravity_well", "meteor", "mon_legia_mountains_grip", "wa_warfan_gale", "singularity", "aegis" },
	-- (the thinnest before: one layer of their own each, tools/vfx/layer_audit.luau's list)
	moves_c = { "cleave", "blade_flurry", "wind_blades", "fan_of_knives", "swift_feet", "mon_rakan_endless_stride" },
	weapons = {},
}
local ORDER = { "moves_a", "moves_b", "moves_c", "weapons" }
local WEAPONS = { { "ogre_greatsword", true, "Greatsword (fire)" }, { "quarry_breaker", true, "Warhammer (earth)" }, { "crystal_longsword", false, "Longsword" } }
fs.writeDir("tools/vfx/shots")
for _, pageName in ORDER do
	if OPT.only and OPT.only ~= pageName then
		continue
	end
	local scenes = {}
	if pageName == "weapons" then
		for _, w in WEAPONS do
			for _, f in blow(w[1], w[2], w[3]) do
				table.insert(scenes, f)
			end
		end
	else
		for _, id in PAGES[pageName] do
			for _, f in frames(id) do
				table.insert(scenes, f)
			end
		end
	end
	table.clear(h.bursts)
	local out = { scenes = {}, bursts = h.bursts, texmap = {}, layout = { cols = 4, w = 400, h = 250 } }
	for i, s in scenes do
		h.reset()
		h.scene = i
		local c = s[4]
		pcall(function()
			h.camera.CFrame = roblox.CFrame.lookAt(V(c[1][1], c[1][2], c[1][3]), V(c[2][1], c[2][2], c[2][3]))
		end)
		h.capture = true
		local ok, err = pcall(s[3])
		if not ok then
			print("  (" .. s[1] .. ": " .. tostring(err) .. ")")
		end
		h.advance(s[2])
		h.capture = false
		local d = h.dump(s[1])
		d.t = s[2]
		d.cam = c
		d.missing = not ok or nil
		out.scenes[i] = d
		local lay = if h.FxLayers then h.FxLayers.stats() else nil
		print(string.format("%-8s %-64s %3d parts %3d beams %3d sprites%s", pageName, string.sub(s[1], 1, 64), #d.parts, #d.beams, if d.sprites then #d.sprites else 0, if lay then string.format("  layers drawn %d", lay.drawn) else ""))
		if h.FxLayers and h.FxLayers.resetStats then
			h.FxLayers.resetStats()
		end
	end
	local path = "tools/vfx/shots/layers_" .. pageName .. "_" .. OPT.tag .. "_dump.json"
	fs.writeFile(path, serde.encode("json", out))
	print(path)
end
