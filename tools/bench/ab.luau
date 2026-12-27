local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local L = require("../../tests/loader")
local shared = L.preload(L.node("src/shared", "LifeSim", nil))
local A = L.require(shared.Hunter.Abilities)
local Scaling = L.require(shared.Hunter.Scaling)
for _, id in process.args do
	local ab = A.byId[id]
	local bits = {}
	for k, v in ab do
		table.insert(bits, tostring(k) .. "=" .. (if type(v) == "table" then "{..}" else tostring(v)))
	end
	table.sort(bits)
	print(table.concat(bits, " "))
	for r = 1, 6 do
		print("   rank", r, "ceiling of the whole", Scaling.weightOf(ab.slot, r), "for a quarter", Scaling.hitWeight(ab, ab.slot, r, 0.25))
	end
end
