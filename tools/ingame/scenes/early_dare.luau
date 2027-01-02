--[[
	THE DARE (server/HunterLive/DungeonEarly): the ring of light by the way out of a won hall, and somebody stepping in.
		DARE=giant FPS=4 RIG_REAL=1 lune run tools/ingame/play early_dare OUTDIR      DARE: clock, giant, kept, horde
]]
local process = require("@lune/process")
local function inst(K: any): any
	return K.HL.dungeons.of(K.me)
end
local function stand(K: any, at: any, face: any)
	local V3, CF = K.h.roblox.Vector3, K.h.roblox.CFrame
	K.me.Character:PivotTo(CF.lookAt(V3.new(at.X, at.Y, at.Z), V3.new(face.X, at.Y, face.Z)))
end
return {
	seconds = tonumber(process.env.LONG) or 7, seed = 21, warm = 0.6,
	hunter = { first = "Remy", class = "fighter", preset = "start", age = 14 },
	place = { setup = function(K)
		local V3 = K.h.roblox.Vector3
		local Early = K.HL.dungeons.early.Early
		Early.forceDare = process.env.DARE or "giant"
		K.h.admin({ op = "gateIn", rank = tonumber(process.env.RANK) or 1, goal = "clear", dungeon = process.env.PLACE })
		K.h.wait(1)
		local i = inst(K)
		i.fresh, i.lesson, i.gaPlan = nil, nil, { what = "none" }
		for _ = 1, 200 do
			local now = i.rooms[i.at]
			if i.dare and i.dare.state == "open" then
				break
			end
			now.event, now.task, now.turn = nil, nil, nil
			stand(K, now.layout.center + V3.new(0, 3, 0), now.layout.near or now.layout.center)
			for _, m in table.clone(now.monsters or {}) do
				m.hum.Health = 0
			end
			K.h.wait(0.2)
		end
		print("  the ring: ", i.dare and i.dare.id, i.dare and i.dare.state)
		if i.dare then
			local L = i.rooms[i.at].layout
			local d = (L.center - i.dare.at) * V3.new(1, 0, 1)
			stand(K, i.dare.at + d.Unit * 17 + V3.new(-d.Unit.Z, 0, d.Unit.X) * 9 + V3.new(0, 3, 0), i.dare.at + V3.new(-d.Unit.Z, 0, d.Unit.X) * 9)
		end
	end },
	camera = { zoom = 15, pitch = -12 },
	timeline = {
		{ t = 0.1, look = { at = function(K)
			return inst(K).dare.at
		end, pitch = -12, pace = 8 } },
		{ t = 3, call = function(K)
			stand(K, inst(K).dare.at + K.h.roblox.Vector3.new(0, 3, 0), K.me.Character.PrimaryPart.CFrame.Position + (inst(K).dare.at - K.me.Character.PrimaryPart.CFrame.Position) * 2)
		end },
	},
}
