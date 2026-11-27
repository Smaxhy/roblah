local process = require("@lune/process")
local serde = require("@lune/serde")
local Loader = require("./loader")
process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local pack = Loader.pack(root)
for _, id in process.args do
	for _, e in pack.events do
		if e.id == id then
			print(serde.encode("json", e, true))
		end
	end
end
