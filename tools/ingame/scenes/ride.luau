--[[
	THE FIFTH GATE'S RIDE (server/HunterLive/DungeonRide, DungeonFirst.ride): the halls before it are won before the
	film begins, then the player of scenes/early walks aboard, fights, jumps what slides down the deck and takes the
	left way at the fork.
		RIG_REAL=1 lune run tools/ingame/play ride OUTDIR      PLACE: a kind of place (nightschool: a train; cavern: a
		                                                       wagon; ruin: a barge); CLASS: any class; NTH: another of the five
]]
local process = require("@lune/process")
local early = (require("./early") :: any)
local PLACE, CLASS, NTH = process.env.PLACE, process.env.CLASS or "fighter", tonumber(process.env.NTH) or 5
return {
	seconds = 46, seed = 15, warm = 0.6, fps = 4,
	hunter = { first = "Remy", class = CLASS, preset = "start", age = 13 },
	place = { setup = function(K: any)
		K.h.admin({ op = "moveGate", nth = NTH, dungeon = PLACE })
		K.h.wait(1)
		local D = K.HL.dungeons
		local at = nil
		for k, room in (D.of(K.me) or { rooms = {} }).rooms do
			at = if room.event == "ride" then k else at
			print("  hall " .. k, room.kind, room.event, room.turn and room.turn.id)
		end
		-- (every hall before it falls as it wakes)
		for _ = 1, 400 do
			local i = D.of(K.me)
			if not i or not at or i.at >= at then
				break
			end
			local room = i.rooms[i.at]
			local lay = room.layout
			local V3 = K.h.roblox.Vector3
			local c = lay.center
			K.me.Character:PivotTo(K.h.roblox.CFrame.new(c.X, (lay.floorY or c.Y) + 3, c.Z))
			if room.state == "active" then
				for _, m in table.clone(room.monsters or {}) do
					m.hum.Health = 0
				end
				if room.task then
					room.task.over = true
				end
				local _ = V3
			end
			K.h.wait(0.3)
		end
		local i = D.of(K.me)
		if i and i.at == at then
			local lay = i.rooms[at].layout
			local d = K.h.roblox.Vector3.new(lay.near.X - lay.center.X, 0, lay.near.Z - lay.center.Z).Unit
			local p = lay.near + d * 8 + K.h.roblox.Vector3.new(0, 3, 0)
			K.me.Character:PivotTo(K.h.roblox.CFrame.lookAt(p, K.h.roblox.Vector3.new(lay.center.X, p.Y, lay.center.Z)))
		else
			print("  no ride:", i and i.at, at)
		end
	end },
	camera = { zoom = 15, pitch = -14 },
	timeline = {},
	step = early.bot({}),
}
