-- The Shattered Sky: the end of it. The Loadbearer is at its last, its chest opens, one blow in there, and it sits down.
return {
	seconds = 25, warm = 17, seed = 93, far = 9000,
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
				K.h.admin({ op = "shattered", to = "loadbearer3" })
				-- (she stays on her feet for the picture)
				for _ = 1, 60 do
					local hum = K.me.Character and K.me.Character:FindFirstChildOfClass("Humanoid")
					if hum and hum.Health > 0 then
						hum.Health = hum.MaxHealth
					end
					K.h.vtask.wait(0.5)
				end
			end)
		end },
		{ t = 0, look = { at = "boss", pitch = 5, pace = 6 } },
		{ t = 0.5, call = function(K)
			local Z = K.HL.arcs.sky.guard.of.loadbearer
			if Z.m and Z.state == "fight" then
				Z.m.hum.Health = math.min(Z.m.hum.Health, Z.m.hum.MaxHealth * 0.0299)
				-- (its quiet beat comes at once, and its chest opens)
				Z.more.spent, Z.more.quietAt, Z.more.n = true, K.h.now() + 1.5, 2
			end
		end },
		{ t = 1, move = { to = "boss", stop = 4 } },
		{ t = 5.4, blows = 14, every = 0.4 },
	},
	music = false,
}
