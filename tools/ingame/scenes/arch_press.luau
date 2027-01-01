-- what the owner does: in a Gate, the mod menu's "Awake", and Z at once
return {
	seconds = 12, warm = 2, seed = 77,
	hunter = { first = "Rowan", class = "fighter", monarch = "furnace", tier = 3, arch = true, met = true },
	place = { gate = { rank = 6, dungeon = "celestial", layout = "climb", boss = true }, ordinary = true, powers = 5, moments = false, tough = 9 },
	camera = { zoom = 16, pitch = -10 },
	timeline = {
		{ t = -1.9, look = { yaw = 20, pitch = -8, pace = 3 } },
		{ t = 0.5, cast = "Z", tries = 1 },
		{ t = 3, look = { yaw = 60, pitch = -8, pace = 0.6 } },
	},
	step = function(K, t)
		local A = K.h.require(K.h.clientRoot.ArchFx)
		local w = A.of(K.me.Character)
		local line = w and string.format("kit: ready %s, on %s, failed %s, %s", tostring(w.ready), tostring(w.on), tostring(w.failed), w.kit and string.format("meshes %s, stand-ins %s, parts %s, why %s, tier %s", tostring(w.kit.report.meshes), tostring(w.kit.report.standIns), tostring(w.kit.report.parts), tostring(w.kit.report.why), tostring(w.kit.tier)) or "") or "no kit"
		if line ~= K.saidW then K.saidW = line print(string.format("  %5.2f s  %s", t, line)) end
	end,
	music = false,
}
