--[[
	INSIDE A WAY ON (server/HunterLive/DungeonWays): what one kind looks like from its entrance: its sign, its first
	word, the first hall with what the board said in it, and the corner of the screen that keeps count.
		WAY=vein RIG_REAL=1 lune run tools/ingame/play way_in OUTDIR
]]
local process = require("@lune/process")
local WAY = process.env.WAY or "vein"
local function inst(K: any): any
	return K.HL.dungeons.of(K.me)
end
return {
	seconds = 14, seed = 11, warm = 0.4,
	hunter = { first = "Remy", class = process.env.CLASS or "fighter", preset = process.env.RANK or "typicalC", age = 22 },
	place = { setup = function(K)
		K.h.admin({ op = "wayGate", way = WAY })
		K.h.wait(0.6)
	end },
	camera = { zoom = 17, pitch = -10 },
	timeline = {
		{ t = 0.1, look = { at = function(K) return inst(K).rooms[1].layout.center end, pitch = -9, pace = 9 } },
		{ t = 5, move = { to = function(K) return inst(K).rooms[1].layout.center end, stop = 24 }, long = 2.6 },
		{ t = 8.4, call = function(K)
			-- (the hall whose thing this is, if it isn't the first)
			local i = inst(K)
			local way = i.way
			local at = way.things and way.things[1] and way.things[1].at or nil
			for _, r in i.rooms do
				if not at and (r.event == "vault" or r.event == "rescue" or (r.turn and r.turn.id == "duel")) then
					at = r.layout.center
				end
			end
			if at then
				local V3, CF = K.h.roblox.Vector3, K.h.roblox.CFrame
				local c = i.rooms[1].layout.center
				local d = V3.new(c.X - at.X, 0, c.Z - at.Z)
				d = if d.Magnitude > 1 then d.Unit else V3.new(0, 0, 1)
				K.me.Character:PivotTo(CF.new(V3.new(at.X, at.Y + 3, at.Z) + d * 20, V3.new(at.X, at.Y + 3, at.Z)))
				K.wayAt = at
			end
		end },
		{ t = 8.5, look = { at = function(K) return K.wayAt or inst(K).rooms[1].layout.center end, pitch = -10, pace = 9 } },
		{ t = 10.5, move = { to = function(K) return K.wayAt or inst(K).rooms[1].layout.center end, stop = 1 }, long = 1.6 },
	},
}
