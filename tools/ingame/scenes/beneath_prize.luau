-- WHAT THE SYSTEM LEAVES BEHIND, WORN: the ring behind the back, and the weapon of the class in CLASS=... , looked at from all round.
local process = require("@lune/process")
local class = process.env.CLASS or "fighter"
return {
	seconds = tonumber(process.env.SECS) or 8, warm = 14, seed = 91, far = 900,
	hunter = { first = "Rowan", class = class, age = 27, rank = 6, form = "hunter_s" },
	place = { setup = function(K)
		local life = K.life or K.S.sessions[K.me].profile.Data.life
		local Gate = K.h.require(K.h.sharedRoot.Games.BitLeveling.BeneathGate)
		life.form = "hunter_s"
		local WT = K.h.require(K.h.sharedRoot.Hunter.Weapons)
		life.stash, life.wardrobe = life.stash or {}, life.wardrobe or {}
		local arm = WT.gearId(Gate.ARM[class], 5, false)
		table.insert(life.stash, arm)
		table.insert(life.wardrobe, Gate.RING)
		K.h.wait(1)
		for what, r in { [arm] = K.h.call("equipGear", { id = arm }), [Gate.RING] = K.h.call("wearEquip", { id = Gate.RING }) } do
			print("  on: " .. what .. " " .. tostring(r and (r.error or r.ok)))
		end
		K.h.wait(1)
		local ch = K.me.Character
		print("  worn: " .. tostring(ch and ch:GetAttribute("Wearables")))
		local seen = {}
		for _, d in if ch then ch:GetDescendants() else {} do
			local role = d:GetAttribute("GarbRole") or d:GetAttribute("MeshRole") or d:GetAttribute("Role")
			if role and string.find(tostring(role), "ring") or string.find(d.Name, "ring") then
				table.insert(seen, d:GetFullName() .. "=" .. tostring(role))
			end
		end
		print("  the ring on the body: " .. table.concat(seen, ", "))
	end },
	camera = { zoom = 13, pitch = -6 },
	timeline = {
		{ t = -5, look = { yaw = 150, pitch = -6, pace = 9 } },
		{ t = 0, look = { yaw = 20, pitch = -6, pace = 1.4 } },
		{ t = 4, look = { yaw = -150, pitch = -6, pace = 1.4 } },
	},
	music = false,
}
