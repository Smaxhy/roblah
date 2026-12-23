local Rig = require("./scaling_rig")
local process = require("@lune/process")
local rig = Rig.new()
local classes = if process.args[1] then { process.args[1] } else Rig.CLASSES
print("class rank kind up | blow crit | Q | R | G (biggest single number) | health")
for _, c in classes do
	for r = 1, 6 do
		for _, k in { "typical", "best" } do
			local ups = if k == "best" then ({ {0}, {0}, {0}, {1}, {0,2}, {0,3} })[r] else { 0 }
			for _, up in ups do
				rig.dress({ class = c, rank = r, kind = k, up = up })
				local m = rig.measure()
				print(string.format("%-8s %s %-7s +%d | %8d %8d | %9d | %9d | %10d (%d) | %6d  %s/%s/%s", c, Rig.LETTER[r], k, up, m.blow, m.crit, m.Q, m.R, m.G, m.Gtop, m.health, tostring(m.names.Q), tostring(m.names.R), tostring(m.names.G)))
			end
		end
	end
end
for i, w in rig.env.warnings do
	if i < 6 then print("warn", w) end
end
