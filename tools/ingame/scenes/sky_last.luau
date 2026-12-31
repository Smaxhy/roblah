-- The Shattered Sky: the Loadbearer lifts its head on the Loadcourt (its own film); then part one: the pins go into the floor.
return {
	seconds = 30, warm = 17, seed = 91, far = 9000,
	hunter = { first = "Rowan", class = "fighter", gender = "f", age = 27, rank = 6 },
	place = { setup = function(K)
		K.h.admin({ op = "shattered", to = "sun" })
	end },
	camera = { zoom = 34, pitch = -4 },
	timeline = {
		{ t = -0.8, call = function(K)
			K.h.vtask.spawn(function()
				K.h.admin({ op = "shattered", to = "loadbearer" })
			end)
		end },
		{ t = 13.6, look = { at = "boss", pitch = 2, pace = 6 } },
		{ t = 14, move = { to = "boss", stop = 20 } },
		{ t = 18.5, blows = 8, every = 0.4 },
		{ t = 22, call = function(K)
			local Z = K.HL.arcs.sky.guard.of.loadbearer
			local q = Z.def.pins[1]
			K.me.Character:PivotTo(K.me.Character:GetPivot().Rotation + Z.mid + require("@lune/roblox").Vector3.new(q[1] - 5, 3, q[2] + 6))
			K.h.vtask.delay(1.2, function()
				Z.more.pin(K.me, 1)
			end)
		end },
		{ t = 22.3, look = { at = "boss", pitch = 4, pace = 9 } },
	},
	music = false,
}
