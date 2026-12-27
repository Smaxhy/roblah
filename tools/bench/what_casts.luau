--[[
	WHAT ONE CLASS'S MOVES DO, AND WHICH THEY ARE: the hits a whole cast lands on one foe, added up.

		lune run tools/bench/what_casts assassin 5 best 0        class, rank (1 E .. 6 S), typical|best, form (0 to 3)
		lune run tools/bench/what_casts mage 5 best 2 3          the last number: how often it is measured

	For a row of tests/scaling_check that is over a limit: it says which move it was, on which key, how many
	hits it was and how big the biggest one, and how far it moves from one time to the next.
]]
local process = require("@lune/process")
local Rig = require("../../tests/scaling_rig")
local a = process.args
local class, rank, kind, up, times = a[1] or "mage", tonumber(a[2]) or 5, a[3] or "best", tonumber(a[4]) or 0, tonumber(a[5]) or 1
local rig = Rig.new()
for n = 1, times do
	rig.dress({ class = class, rank = rank, kind = kind, up = up })
	local m = rig.measure()
	local keys = {}
	for _, s in { "Q", "E", "R", "T", "G" } do
		table.insert(keys, string.format("%s %d (top %d)", s, m[s] or 0, m[s .. "top"] or 0))
	end
	print(string.format("%s %d %s form %d: %s", class, rank, kind, up, table.concat(keys, "  ")))
	if n == 1 then
		for _, slot in { "Q", "E", "R", "T", "G" } do
			local id = m.names and m.names[slot]
			local def = nil
			for _, ab in rig.Abilities.list do
				if ab.id == id then
					def = ab
				end
			end
			print(string.format("  %s  %s  %s", slot, tostring(id), if def then tostring(def.name) .. ", play " .. tostring(def.play) else ""))
		end
	end
end
