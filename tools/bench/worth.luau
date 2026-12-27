local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local L = require("../../tests/loader")
local shared = L.preload(L.node("src/shared", "LifeSim", nil))
local A = L.require(shared.Hunter.Abilities)
for _, id in process.args do
	local ab = A.byId[id]
	if ab then
		local bits = {}
		for _, k in { "class", "slot", "rank", "kind", "mult", "radius", "range", "hits", "secs", "every", "pulses", "tick", "cost", "cd", "shield", "heal", "play", "shape", "sub", "guard" } do
			local v = ab[k]
			if v ~= nil then
				if type(v) == "table" then
					local t = {}
					for a, b in v do table.insert(t, tostring(a) .. "=" .. tostring(b)) end
					v = "{" .. table.concat(t, ",") .. "}"
				end
				table.insert(bits, k .. "=" .. tostring(v))
			end
		end
		print(id, table.concat(bits, " "))
	end
end
