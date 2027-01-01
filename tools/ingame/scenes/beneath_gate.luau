--[[
	THE WAY OUT IS GONE, AND THEN THERE IS A WAY DOWN (client/Beneath/GateScene): an S-rank Gate is won, and what comes next.
		RIG_REAL=1 lune run tools/ingame/play beneath_gate OUTDIR      FILM=short: without the camera; CLASS
]]
local process = require("@lune/process")
return {
	seconds = tonumber(process.env.SECS) or 15, warm = 1, seed = 17, far = 900,
	hunter = { first = "Rowan", class = process.env.CLASS or "fighter", age = 27, rank = 6, form = "hunter_s" },
	place = { setup = function(K)
		if process.env.FILM == "short" then
			K.h.require(K.h.clientRoot.UI.Kit).cineLength = "short"
		end
		K.HL.dungeons.beneath.way.force = true
		local r = K.h.admin({ op = "wayGate", doors = true })
		print("  won: " .. tostring(r and (r.error or r.toast or r.ok)))
	end },
	camera = { zoom = 17, pitch = -10 },
	timeline = {
		{ t = 0.1, call = function(K)
			local i = K.HL.dungeons.of(K.me)
			print("  in: " .. tostring(i and i.def and i.def.id) .. ", below: " .. tostring(i and i.beneath and i.beneath.at))
			local room = i.rooms[#i.rooms].layout
			local V3, CF = K.h.roblox.Vector3, K.h.roblox.CFrame
			local c, near = room.center, room.near or room.center
			local y = K.me.Character:GetPivot().Position.Y
			local to = V3.new(c.X - near.X, 0, c.Z - near.Z)
			to = if to.Magnitude > 1 then to.Unit else V3.new(0, 0, -1)
			local at = V3.new(c.X, math.max(y, room.floorY + 3), c.Z) + to * 4
			K.me.Character:PivotTo(CF.lookAt(at, at + to))
		end },
		{ t = 11, call = function(K)
			local i = K.HL.dungeons.of(K.me)
			print("  then: " .. tostring(i and i.beneath and i.beneath.at))
		end },
	},
	music = false,
}
