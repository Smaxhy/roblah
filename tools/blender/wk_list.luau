-- every weapon in the game as JSON (id, name, family, grade, element, colours, desc), for tools/blender/wk_each.py:
--   lune run tools/blender/wk_list.luau out.json
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("../../tests/loader")
process.env.LIFESIM_PACK = "BitLeveling"
Loader.globals = { Color3 = roblox.Color3, Vector3 = roblox.Vector3, CFrame = roblox.CFrame, game = { GetService = function() return {} end } }
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local W = Loader.require(shared.Hunter.Weapons)
local out = {}
for _, w in W.list do
	local c = {}
	for i, x in w.c or {} do
		c[i] = if type(x) == "table" then x else { math.floor(x.R*255+.5), math.floor(x.G*255+.5), math.floor(x.B*255+.5) }
	end
	table.insert(out, { id = w.id, name = w.name, family = w.family, grade = w.grade, element = w.element, c = c, p = w.p, desc = w.desc, unique = w.unique, named = w.named, kit = w.kit })
end
fs.writeFile(process.args[1], serde.encode("json", out))
