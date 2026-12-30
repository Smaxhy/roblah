-- The Hollow Steppe: the Last Drover changes twice, runs, breaks the rock, drives the whole herd over it, and falls.
local function to(share: number)
	return function(K)
		local Z = K.HL.arcs.steppe.drover
		Z.m.hum.Health = Z.m.hum.MaxHealth * share
		Z.busy = os.clock()
	end
end
local function play(id: string)
	return function(K)
		local Z = K.HL.arcs.steppe.drover
		local hum = K.me.Character:FindFirstChildOfClass("Humanoid")
		hum.Health = hum.MaxHealth
		Z.play(id, K.me)
		Z.rest = os.clock() + 1e6
	end
end
local function look(t: number): any
	return { t = t, look = { at = "boss", pitch = -9, pace = 6 } }
end
return {
	seconds = 38, warm = 3, seed = 79, far = 2600,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 27, preset = "perfectS" },
	place = { setup = function(K)
		-- (an S-rank made on the spot is celebrated first: not in this film)
		local C = K.h.require(K.h.clientRoot.Cinematics)
		K.h.wait(0.6)
		C.abort()
		C.forget()
		local hum = K.me.Character:FindFirstChildOfClass("Humanoid")
		hum.Health = hum.MaxHealth
		K.h.admin({ op = "steppe", to = "drover" })
	end },
	camera = { zoom = 24, pitch = -8 },
	timeline = {
		{ t = 3.6, call = to(0.67) }, look(7.2), { t = 7.6, call = play("drive") }, look(7.8), { t = 11.6, call = play("round") }, look(12),
		{ t = 18.6, call = to(0.34) }, look(22.4), { t = 25.4, call = play("over") }, look(26), { t = 32, call = function(K)
			local Z = K.HL.arcs.steppe.drover
			Z.m.felledBy = K.me
			Z.by[K.me] = 5
			Z.m.hum.Health = 0
		end },
	},
	music = false,
}
