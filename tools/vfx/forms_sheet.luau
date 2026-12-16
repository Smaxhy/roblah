--[[
	CONTACT SHEET OF THE MOVE FORMS (client/MoveForms: each move's body by shape x element).
		lune run tools/vfx/forms_sheet.luau [id@t ...]     -> tools/vfx/shots/forms_dump.json
		python3 tools/vfx/render_fx.py forms               -> tools/vfx/shots/forms_sheet.png
	With no arguments: Crystal Prison, Crystal Garden, Crystal Wall, Storm Coat, Twin Thread and a
	move of every other element, each a moment after it goes off. `--only` draws the forms alone
	(none of the older layers), to judge the bodies by themselves.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local H = require("./fx_harness")

local h = H.new({ tier = "high", step = 1 / 30 })
local V = roblox.Vector3.new
local CASTER, TARGET = V(0, 3, 10), V(0, 3, -8)
local function P(v)
	return { v.X, v.Y, v.Z }
end
local only = false
local want = {}
for _, a in process.args do
	if a == "--only" then
		only = true
	else
		local id, t = string.match(a, "^([%w_]+)@([%d%.]+)$")
		table.insert(want, { id or a, tonumber(t) or 0.6 })
	end
end
if #want == 0 then
	want = {
		{ "crystal_magic_prison", 0.8 }, { "crystal_magic_garden", 0.6 }, { "crystal_magic_crystal_wall", 0.9 }, { "line_magic_twin_thread", 0.2 },
	}
	local seen = { mana = true }
	for _, ab in h.Abilities.list do
		if ab.name == "Storm Coat" then
			table.insert(want, 4, { ab.id, 0.8 })
		end
	end
	for _, shape in { "spikes", "wall", "bind", "eruption", "field", "nova", "cone", "pillar" } do
		for _, ab in h.Abilities.list do
			if ab.shape == shape and not seen[ab.element] and #want < 16 then
				seen[ab.element] = true
				table.insert(want, { ab.id, 0.55 })
				break
			end
		end
	end
end
local out = { scenes = {}, bursts = {}, texmap = {}, layout = { cols = 4, w = 420, h = 300 } }
for i, w in want do
	local ab = h.Abilities.byId[w[1]]
	if not ab then
		print("no move " .. w[1])
		continue
	end
	h.reset()
	h.casterModel = h.rig("crystal_longsword", CASTER, 2)
	local m = {
		fx = "ability", ability = ab.id, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot,
		player = 1, rank = 6, at = P(CASTER), dir = P((TARGET - CASTER).Unit), floor = 0, radius = ab.radius, range = ab.range,
		duration = ab.duration, to = P(TARGET), targets = { P(TARGET), P(TARGET + V(5, 0, 2)) }, healed = { P(CASTER) },
	}
	if only then
		local MF = h.optional("MoveForms")
		local pal = h.SkillFx.palette(ab.element)
		MF.play(m, { def = ab, at = CASTER, to = TARGET, dir = (TARGET - CASTER).Unit, right = (TARGET - CASTER).Unit:Cross(V(0, 1, 0)), floor = 0, pal = pal, tier = ab.tier,
			radius = ab.radius or 12, range = ab.range or 30, duration = ab.duration or 3, targets = { TARGET, TARGET + V(5, 0, 2) }, caster = function()
				return CASTER
			end }, { root = h.fxRoot })
	else
		h.SkillFx.play(m)
	end
	h.advance(w[2])
	local d = h.dump(string.format("%s (%s, %s)", ab.name, ab.shape, ab.element))
	d.cam = { { 16, 11, 16 }, { 0, 2.5, -2 } }
	table.insert(out.scenes, d)
end
local dir = "tools/vfx/shots"
if not fs.isDir(dir) then
	fs.writeDir(dir)
end
fs.writeFile(dir .. "/forms_dump.json", serde.encode("json", out))
print("wrote " .. dir .. "/forms_dump.json (" .. #out.scenes .. " scenes)")
