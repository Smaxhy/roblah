-- The Hollow Steppe: you ring the bell at the Edge, the Last Drover comes, and what he does while he keeps his ground.
local MOVES = { "sweep", "bell", "herd" }
local timeline: { any } = {
	{ t = 0.4, call = function(K)
		local Z = K.HL.arcs.steppe.drover
		Z.ready = 0
		K.HL.arcs.steppe.here[K.me] = K.me.Character.HumanoidRootPart
		print("ring", Z.ring(K.me))
	end },
	{ t = 6.4, look = { at = "boss", pitch = -9, pace = 6 } },
}
for i, id in MOVES do
	local t = 7.2 + (i - 1) * 4.6
	table.insert(timeline, { t = t, call = function(K)
		local Z = K.HL.arcs.steppe.drover
		local hum = K.me.Character:FindFirstChildOfClass("Humanoid")
		hum.Health = hum.MaxHealth
		Z.play(id, K.me)
		Z.rest = os.clock() + 1e6
	end })
	table.insert(timeline, { t = t + 0.1, look = { at = "boss", pitch = -9, pace = 6 } })
end
return {
	seconds = 21, warm = 3, seed = 78, far = 2600,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 27, preset = "perfectS" },
	place = { setup = function(K)
		-- (an S-rank made on the spot is celebrated first: not in this film)
		local C = K.h.require(K.h.clientRoot.Cinematics)
		K.h.wait(0.6)
		C.abort()
		C.forget()
		local hum = K.me.Character:FindFirstChildOfClass("Humanoid")
		hum.Health = hum.MaxHealth
		K.h.admin({ op = "steppe", to = "edge" })
		local Z = K.HL.arcs.steppe.drover
		Z.set(K.me, Z.mid + K.h.roblox.Vector3.new(-13, 4.5, 3), Z.mid)
	end },
	camera = { zoom = 24, pitch = -8 },
	timeline = timeline,
	music = false,
}
