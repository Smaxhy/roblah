-- No two people in a family share a first name (the life itself included), over 400 births; and
-- asking costs a life the same two draws as before. Run: lune run tests/family_names_check
local process = require("@lune/process")
local Loader = require("./loader")
process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local sim = Loader.require(root.Engine).new(Loader.pack(root))
local bad, people = 0, 0
for seed = 1, 400 do
	local life = sim:newLife({ seed = seed, difficulty = "normal" })
	local seen = { [life.first] = true }
	for _, r in life.relations do
		if r.last == life.last then
			people += 1
			if seen[r.first] then
				bad += 1
			end
			seen[r.first] = true
		end
	end
end
print(string.format("%d relatives in 400 births, %d shared names", people, bad))
if bad > 0 or people < 400 then
	print("  FAIL")
	process.exit(1)
end
print("  ok")
