-- WHAT THE SYSTEM LEAVES BEHIND, WORN: the ring behind the back, and the weapon of the class in CLASS=... , looked at from all round.
local process = require("@lune/process")
local class = process.env.CLASS or "fighter"
return {
	seconds = 8, warm = 14, seed = 91, far = 900,
	hunter = { first = "Rowan", class = class, age = 27, rank = 6 },
	place = { setup = function(K)
		local life = K.life or K.S.sessions[K.me].profile.Data.life
		local Gate = K.h.require(K.h.sharedRoot.Games.BitLeveling.BeneathGate)
		local WT = K.h.require(K.h.sharedRoot.Hunter.Weapons)
		life.stash = life.stash or {}
		for _, g in { WT.gearId(Gate.ARM[class], 5, false), Gate.RING } do
			table.insert(life.stash, g)
			K.h.wait(1)
			local r = K.h.call("equipGear", { id = g })
			print("  on: " .. g .. " " .. tostring(r and (r.error or r.ok)))
		end
	end },
	camera = { zoom = 13, pitch = -6 },
	timeline = {
		{ t = -5, look = { yaw = 150, pitch = -6, pace = 9 } },
		{ t = 0, look = { yaw = 20, pitch = -6, pace = 1.4 } },
		{ t = 4, look = { yaw = -150, pitch = -6, pace = 1.4 } },
	},
	music = false,
}
