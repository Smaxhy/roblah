--[[
	A BIG GROUP FIGHT'S NUMBERS, tier by tier (tools/vfx/fx_harness: h.groupFight, 4 Hunters
	casting A- and S-rank moves and swinging, 20 monsters striking back, 9 s):
		lune run tools/vfx/group_fight.luau -- [--root=DIR] [--hunters=8]
	--root=DIR plays another checkout's code (an older one: the same fight "before").
	Prints, for the PC high tier, any other PC and a phone: the peak pooled parts, sprites,
	planes, lights, beam rigs and Highlights against their caps, the particles emitted in any one
	second, and the layer composer's own (client/FxLayers: layers drawn and dropped).
]]
local process = require("@lune/process")
local H = require("./fx_harness")

local root = ""
local crew = 4
for _, a in process.args do
	if string.sub(a, 1, 7) == "--root=" then
		root = string.sub(a, 8)
	elseif string.sub(a, 1, 10) == "--hunters=" then
		crew = tonumber(string.sub(a, 11)) or 4
	end
end
local h = H.new({ tier = "high", root = root, step = 1 / 30 })
for _, q in { "high", "base", "low" } do
	h.CombatFx.forceTier = q
	pcall(h.CombatFx.refresh)
	local f = h.groupFight(crew)
	local st = f.stats
	local fewest = math.huge
	for _, M in f.moves do
		if M.released then
			fewest = math.min(fewest, M.drawn + 1)
		end
	end
	print(string.format("%-4s %d moves, %d blows, %d monster strikes | peak parts %d/%d, sprites %d/%d, planes %d/%d, lights %d/%d, beam rigs %d, Highlights %d | particles %d in all, peak %d/s%s",
		q, f.casts, f.blows, f.strikes, f.peak.parts, f.partCap, f.peak.sprites, f.caps.sprites or 0, f.peak.planes, f.caps.planes or 0, f.peak.lights, f.lightCap,
		f.peak.rigs, f.peak.highlights, f.particles, f.particlePeak,
		if st then string.format(" | layers: %d drawn, %d dropped (pools full %d, a second's %d, a move's %d, below the tier %d), fewest a move drew %d, the composer's peak %d pieces/s",
			st.drawn, (st.byReason.pool or 0) + (st.byReason.second or 0) + (st.byReason.move or 0), st.byReason.pool or 0, st.byReason.second or 0, st.byReason.move or 0, st.byReason.quality or 0,
			if fewest == math.huge then 0 else fewest, st.peakSecond) else ""))
	if #f.errors > 0 then
		print("  errors: " .. f.errors[1])
	end
end
