-- what each class does at one rank, from the live server's own hits
local process = require("@lune/process")
local Rig = require("../../tests/scaling_rig")
local rank = tonumber(process.args[1]) or 2
local rig = Rig.new({ quiet = true })
for _, class in Rig.CLASSES do
	if process.args[2] and process.args[2] ~= class then continue end
	for _, r in { rank, rank + 1 } do
		if r < 1 or r > 6 then continue end
		rig.dress({ class = class, rank = r, kind = "typical", up = 0 })
		local m = rig.measure()
		local bits = {}
		for _, k in { "blow", "crit", "Q", "E", "R", "T", "G" } do
			local v = m[k]
			table.insert(bits, k .. " " .. (if type(v) == "number" then string.format("%.0f", v) else tostring(v)))
		end
		local moves = {}
		for s, id in m.names or {} do table.insert(moves, tostring(s) .. "=" .. tostring(id) .. string.format("(top %.0f cost %.2f)", m[s .. "top"] or 0, m.cost[s] or 0)) end
		print(string.format("%-9s %s  %s  %s", class, Rig.LETTER[r], table.concat(bits, "  "), table.concat(moves, " ")))
	end
end
