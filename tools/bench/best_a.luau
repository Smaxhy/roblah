local process = require("@lune/process")
local Rig = require("../../tests/scaling_rig")
local rig = Rig.new({ quiet = true })
local rank = tonumber(process.args[1]) or 5
for i = 2, #process.args do
	local class = process.args[i]
	rig.dress({ class = class, rank = rank, kind = "best", up = 0 })
	local m = rig.measure()
	local bits = {}
	for _, k in { "Q", "E", "R", "T", "G" } do
		table.insert(bits, string.format("%s %.0f (top %.0f %s)", k, m[k] or 0, m[k .. "top"] or 0, tostring(m.names[k])))
	end
	print(string.format("%-9s %s blow %.0f crit %.0f  %s", class, Rig.LETTER[rank], m.blow, m.crit, table.concat(bits, "  ")))
end
