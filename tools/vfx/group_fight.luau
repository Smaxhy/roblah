--[[
	A BIG GROUP FIGHT'S NUMBERS, tier by tier (tools/vfx/fx_harness: h.groupFight, 4 Hunters
	casting A- and S-rank moves and swinging, 20 monsters striking back, 9 s):
		lune run tools/vfx/group_fight.luau -- [--root=DIR]
	--root=DIR plays another checkout's code (an older one: the same fight "before").
	Prints, for the PC high tier, any other PC and a phone: the peak pooled parts, sprites,
	planes, lights, beam rigs and Highlights against their caps, the particles emitted in any one
	second, the solids and lines of client/FxPieces and the script's time.
]]
local process = require("@lune/process")
local H = require("./fx_harness")

local root = ""
for _, a in process.args do
	if string.sub(a, 1, 7) == "--root=" then
		root = string.sub(a, 8)
	end
end
local h = H.new({ tier = "high", root = root, step = 1 / 30 })
for _, q in { "high", "base", "low" } do
	h.CombatFx.forceTier = q
	pcall(h.CombatFx.refresh)
	local f = h.groupFight()
	print(string.format("%-4s %d moves, %d blows, %d monster strikes | peak solids %d/%d, lines %d/%d, parts %d/%d, sprites %d/%d, planes %d/%d, lights %d/%d, Highlights %d | particles %d in all, peak %d/s | %.2f ms a frame (Lune)",
		q, f.casts, f.blows, f.strikes, f.peak.solids, h.FxPieces.SOLID[q], f.peak.lines, h.FxPieces.LINES[q], f.peak.parts, f.partCap, f.peak.sprites, f.caps.sprites or 0, f.peak.planes, f.caps.planes or 0, f.peak.lights, f.lightCap,
		f.peak.highlights, f.particles, f.particlePeak, f.ms))
	if #f.errors > 0 then
		print("  errors: " .. f.errors[1])
	end
end
