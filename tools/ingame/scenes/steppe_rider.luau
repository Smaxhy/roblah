-- The Hollow Steppe: the rider steps up out of the Salt Mirror, and each of his moves once.
local MOVES = { "lance", "ring", "shards", "fall", "cross" }
local timeline: { any } = {
	{ t = -2.6, press = "V" },
	{ t = 0, call = function(K)
		local X = K.HL.arcs.steppe
		local L = X.land.LAKE
		X.put(K.me, L.x - 70, L.z + 10, X.land.at(L.x, L.z))
		X.rider.wake(K.me)
	end },
	{ t = 7, look = { at = "boss", pitch = -9, pace = 6 } },
}
for i, id in MOVES do
	table.insert(timeline, { t = 7.5 + (i - 1) * 5, call = function(K)
		local Z = K.HL.arcs.steppe.rider
		local hum = K.me.Character:FindFirstChildOfClass("Humanoid")
		hum.Health = hum.MaxHealth
		if id == "cross" then
			Z.two = true
		end
		Z.play(id, K.me)
		Z.rest = os.clock() + 1e6
	end })
	table.insert(timeline, { t = 7.6 + (i - 1) * 5, look = { at = "boss", pitch = -9, pace = 6 } })
end
return {
	seconds = 34, warm = 3, seed = 77, far = 2600,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 27, rank = 5 },
	place = { setup = function(K)
		K.h.admin({ op = "steppe", to = "mirror" })
	end },
	camera = { zoom = 26, pitch = -10 },
	timeline = timeline,
	music = false,
}
