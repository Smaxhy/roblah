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
-- (a hall further in: DEEP=1 walks there first and starts the film in it)
local DEEP = process.env.DEEP ~= nil
local function stand(K: any, at: any, room: any, far: number)
	local V3, CF = K.h.roblox.Vector3, K.h.roblox.CFrame
	local c = room.layout.center
	local d = V3.new(c.X - at.X, 0, c.Z - at.Z)
	d = if d.Magnitude > 1 then d.Unit else V3.new(0, 0, 1)
	K.me.Character:PivotTo(CF.lookAt(V3.new(at.X, at.Y + 3, at.Z) + d * far, V3.new(at.X, at.Y + 3, at.Z)))
	K.wayAt = at
end
local function there(K: any): any
	return K.wayAt or inst(K).rooms[1].layout.center
end
return {
	seconds = if DEEP then 9 else 14, seed = 11, warm = 0.4,
	hunter = { first = "Remy", class = process.env.CLASS or "fighter", preset = process.env.RANK or "typicalC", age = 22 },
	place = { setup = function(K)
		K.h.admin({ op = "wayGate", way = WAY })
		K.h.wait(0.6)
		local i = inst(K)
		if not DEEP or not i then
			return
		end
		local deep = #i.rooms
		for n, r in i.rooms do
			print(string.format("  hall %d: %s, %s", n, tostring(r.event), tostring(r.turn and r.turn.id)))
			deep = if r.event == "rescue" or r.event == "vault" and WAY == "unmapped" then n else deep
		end
		for _ = 2, deep do
			K.h.admin({ op = "gateNext" })
			K.h.wait(0.3)
		end
		for _ = 1, 20 do
			if i.rooms[deep].state == "active" then
				break
			end
			K.h.wait(0.3)
		end
		local L = i.rooms[deep].layout
		stand(K, L.cageSpot or L.center, i.rooms[deep], 24)
	end },
	camera = { zoom = 17, pitch = -10 },
	timeline = if DEEP then {
		{ t = 0.1, look = { at = there, pitch = -9, pace = 20 } },
		{ t = 4, move = { to = there, stop = 9 }, long = 1.2 },
		{ t = 5.5, look = { at = there, pitch = -7, pace = 9 } },
	} else {
		{ t = 0.1, look = { at = there, pitch = -9, pace = 9 } },
		{ t = 5, move = { to = there, stop = 24 }, long = 2.6 },
		{ t = 8.4, call = function(K)
			-- (what the board said, if some of it lies in the first hall)
			local i = inst(K)
			local first = i.way.things and i.way.things[1]
			if first then
				stand(K, first.at, i.rooms[1], 20)
			end
		end },
		{ t = 8.5, look = { at = there, pitch = -10, pace = 9 } },
		{ t = 10.5, move = { to = there, stop = 6 }, long = 1.6 },
	},
}
