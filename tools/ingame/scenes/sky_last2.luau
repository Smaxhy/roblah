-- The Shattered Sky: the Loadbearer's second part (a pad blows, all its sails are up), and its third: the quiet beat, the latch, and it sits down.
local V = require("@lune/roblox").Vector3
return {
	seconds = 48, warm = 17, seed = 92, far = 9000,
	hunter = { first = "Rowan", class = "fighter", gender = "f", age = 27, rank = 6 },
	place = { setup = function(K)
		K.h.admin({ op = "shattered", to = "sun" })
	end },
	camera = { zoom = 36, pitch = -2 },
	timeline = {
		{ t = -5.4, call = function(K)
			K.h.vtask.spawn(function()
				local X = K.HL.arcs.sky
				X.L.lifeOf(X.S.sessions[K.me]).flags.sky_met_loadbearer = true
				K.h.admin({ op = "shattered", to = "loadbearer2" })
			end)
		end },
		{ t = 0, look = { at = "boss", pitch = 4, pace = 6 } },
		{ t = 1, move = { to = "boss", stop = 26 } },
		{ t = 5.5, call = function(K)
			local Z = K.HL.arcs.sky.guard.of.loadbearer
			local q = Z.def.pads[2]
			K.me.Character:PivotTo(K.me.Character:GetPivot().Rotation + Z.mid + V.new(q[1] + 2, 3, q[2] + 3))
		end },
		{ t = 5.8, look = { at = "boss", pitch = 0, pace = 9 } },
		{ t = 11.5, call = function(K)
			local R = K.HL.arcs.sky.guard.of.loadbearer.more
			for i = 1, 4 do
				R.pads[i] = true
			end
		end },
		{ t = 17, move = { to = "boss", stop = 18 } },
		{ t = 17.5, look = { at = "boss", pitch = 6, pace = 6 } },
		{ t = 21, blows = 60, every = 0.4 },
		{ t = 30, call = function(K)
			-- (it is at its last)
			local Z = K.HL.arcs.sky.guard.of.loadbearer
			if Z.m and Z.state == "fight" then
				Z.m.hum.Health = math.min(Z.m.hum.Health, Z.m.hum.MaxHealth * 0.035)
				Z.more.spent = true
			end
		end },
	},
	music = false,
}
