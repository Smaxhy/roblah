--[[
	Everything there is to wear, as scenes for tools/avatar/body_tris.
		lune run tools/avatar/body_lists -- <folder>     -> tops, bottoms, armor, sets, worn, crowns, head, hair, acc (.looks.json)
]]
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("../../tests/loader")
local Lib = require("../../tests/pose_lib")
local shared: any = Lib.setup()
local Looks = Loader.require(shared.Hunter.Looks)
local GarbSets = Loader.require(shared.Hunter.GarbSets)
local Accessories = Loader.require(shared.Hunter.Accessories)
local dir = process.args[#process.args]
local BASE = { skin = "light", hair = 0, top = "tee", topColor = "royal", trim = "gold", bottom = "jeans", bottomColor = "crimson", shoes = "sneakers", armorColor = "white", backColor = "forest", figure = "masculine" }
local function save(name: string, list: { any }) fs.writeFile(dir .. "/" .. name .. ".looks.json", serde.encode("json", list)) print(name, #list) end
local function with(x: any): any local l = table.clone(BASE) for k, v in x do l[k] = v end return l end
local function cell(label: string, x: any, opts: any?, crown: any?): any return { label = label, look = with(x), opts = opts, crown = crown } end
local tops, bottoms, armor, sets, worn, crowns, head, hair, acc = {}, {}, {}, {}, {}, {}, {}, {}, {}
for i, t in Looks.TOPS do table.insert(tops, cell(t.id, { top = t.id, figure = if i % 2 == 0 then "feminine" else "masculine", build = ({ "slim", "regular", "heavy" })[i % 3 + 1] })) end
for _, b in Looks.BOTTOMS do
	for _, t in { "tee", "longsleeve", "robe", "coat" } do table.insert(bottoms, cell(b.id .. "+" .. t, { bottom = b.id, top = t })) end
end
for i, s in Looks.SHOES do
	for _, b in { "jeans", "slacks", "breeches" } do table.insert(bottoms, cell(s.id .. "+" .. b, { shoes = s.id, bottom = b })) end
end
for i, g in Looks.GLOVES do
	for _, t in { "tee", "longsleeve", "coat" } do table.insert(bottoms, cell(g.id .. "+" .. t, { gloves = g.id, top = t })) end
end
for _, a in Looks.ARMOR do
	for _, t in { "longsleeve", "duster" } do table.insert(armor, cell(a.id .. "+" .. t, { armor = a.id, top = t })) end
end
for _, b in Looks.BACK do table.insert(armor, cell(b.id, { back = b.id })) table.insert(armor, cell(b.id .. "+hoodie", { back = b.id, top = "hoodie" })) end
for _, c in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
	for rank = 1, 6 do
		for style, g in Looks.gearSets(c, rank) do table.insert(sets, { label = c .. rank .. "." .. style, look = Looks.wearSet(with({}), g), opts = { class = c, rank = rank } }) end
	end
end
for _, p in Looks.PRESETS do table.insert(sets, { label = p.id, look = Looks.applyPreset(with({}), p.id) }) end
local names = {}
for id in GarbSets.WORN_ARMOR do table.insert(names, id) end
table.sort(names)
for _, id in names do for _, t in { "tee", "robe" } do table.insert(worn, cell(id .. "+" .. t, { top = t }, { armorGear = id })) end end
for _, class in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
	for _, c in Looks.crownSets(class) do table.insert(crowns, { label = c.id, look = with({}), crown = c.id }) end
end
for _, h in Looks.HEADWEAR do
	for _, k in { 0, "k_braid" } do table.insert(head, cell(h.id .. "+" .. k, { headwear = h.id, hair = k })) end
end
for _, h in Looks.EXTRAS do table.insert(head, cell(h.id, { extra = h.id })) end
for _, h in Looks.BEARD do table.insert(head, cell(h.id, { beard = h.id })) end
for _, h in Looks.HAIR do table.insert(hair, cell(h.name, { hair = h.id })) end
-- every accessory there is (a life's gear, body gear, the Gates' and a childhood's), on the plain figure
-- and with what it has to get along with: hair, hoods, robes, plates, builds
local ids, seen = {}, {}
local function add(id: string) if Accessories.find(id) and not seen[id] then seen[id] = true table.insert(ids, id) end end
for _, a in Accessories.list do add(a.id) end
for _, p in Loader.require(shared.Hunter.BodyGear).list do add(p.look) end
for name in Loader.require(shared.Hunter.WearablesGate).LOOKS do add("acc_" .. name) end
for _, p in Loader.require(shared.Hunter.WearablesKid).PIECES do add("acc_" .. string.sub(p[1], 4)) end
local HEAD = { head = true, face = true, ear = true }
local CTX = {
	{ "plain", {} }, { "robe", { top = "archmage", figure = "feminine", build = "slim" } }, { "heavy", { top = "duster", build = "heavy" } },
	{ "plate", { armor = "plate", top = "longsleeve" } },
	{ "long", { hair = "k_braid", figure = "feminine" }, true }, { "side", { hair = "k_side_braid", figure = "feminine" }, true }, { "buns", { hair = "k_twin_buns" }, true },
	{ "afro", { hair = "k_afro" }, true }, { "buzz", { hair = "k_buzz" }, true },
}
for _, id in ids do
	local a = Accessories.find(id)
	for _, c in CTX do
		if c[3] and not HEAD[a.spot] and a.spot ~= "neck" and a.spot ~= "aura" and a.spot ~= "float" then continue end
		table.insert(acc, { label = id, ctx = c[1], look = with(c[2]), opts = { accessories = { id } }, diff = true, spot = a.spot, kind = a.kind })
	end
end
save("tops", tops) save("bottoms", bottoms) save("armor", armor) save("sets", sets) save("worn", worn) save("crowns", crowns) save("head", head) save("hair", hair) save("acc", acc)
