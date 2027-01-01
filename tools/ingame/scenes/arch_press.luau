-- What a tester does: in a Gate, the mod menu's "Awake", and Z at once. What is built for it is thrown away first, so it's
-- asked for as on that first time. MESH_TIME=0.3 a slow computer, MESH_FULL=never or =30 no memory left for meshes;
-- BREAK=2.5 something in it goes wrong that second. Logged: what the wings are made of, second by second
local env = require("@lune/process").env
local breaks = tonumber(env.BREAK)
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
		if t > 0 and not K.fresh then
			K.fresh = true
			local World = require("../world")
			World.scene = World.now()
			A.forget(K.me.Character)
			A.ready(K.me.Character)
		end
		if breaks and t > breaks and not K.broken then
			local x = A.of(K.me.Character)
			if x and x.X then
				K.broken = true
				local was = x.X.step
				x.X.step = function(...)
					x.X.step = was
					error("made up, for the scene")
				end
			end
		end
		local w = A.of(K.me.Character)
		local line = w and string.format("kit: ready %s, on %s, failed %s, %s", tostring(w.ready), tostring(w.on), tostring(w.failed), w.kit and string.format("meshes %s, stand-ins %s, parts %s, why %s, tier %s", tostring(w.kit.report.meshes), tostring(w.kit.report.standIns), tostring(w.kit.report.parts), tostring(w.kit.report.why), tostring(w.kit.tier)) or "") or "no kit"
		if line ~= K.saidW then K.saidW = line print(string.format("  %5.2f s  %s", t, line)) end
	end,
	music = false,
}
