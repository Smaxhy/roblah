--[[
	TWO WAYS ON (server/HunterLive/DungeonWays, NextGate): a cleared Gate, its two doors beside EXIT, the results with
	their two cards, and a walk to one of the doors.
		PAIR=vein,rival RIG_REAL=1 lune run tools/ingame/play way_doors OUTDIR      RANK: the Hunter's preset
]]
local process = require("@lune/process")
local PAIR = string.split(process.env.PAIR or "vein,rival", ",")
local function inst(K: any): any
	return K.HL.dungeons.of(K.me)
end
local function door(K: any, k: number): any
	local d = inst(K) and inst(K).wayDoors and inst(K).wayDoors[k]
	return d and d.at
end
local function hoard(K: any): any
	local at = inst(K).rooms[#inst(K).rooms].layout.center
	for _, ch in inst(K).chests or {} do
		at = if ch.big then ch.body.Position else at
	end
	return at
end
-- (in front of it, on the hall's side)
local function stand(K: any, at: any, far: number)
	local V3, CF = K.h.roblox.Vector3, K.h.roblox.CFrame
	local c = inst(K).rooms[#inst(K).rooms].layout.center
	local d = V3.new(c.X - at.X, 0, c.Z - at.Z)
	d = if d.Magnitude > 4 then d.Unit else V3.new(0, 0, -1)
	local y = inst(K).wayDoors[1].at.Y + 3
	K.me.Character:PivotTo(CF.lookAt(V3.new(at.X, y, at.Z) + d * far, V3.new(at.X, y, at.Z)))
end
return {
	seconds = 16, seed = 11, warm = 0.5,
	hunter = { first = "Remy", class = process.env.CLASS or "fighter", preset = process.env.RANK or "start", age = 16 },
	place = { setup = function(K)
		K.HL.forceWays = PAIR
		K.h.admin({ op = "wayGate", doors = true })
		K.h.wait(1)
	end },
	camera = { zoom = 17, pitch = -12 },
	timeline = {
		-- (the results over it all, and then the hall by itself)
		{ t = 0.1, call = function(K)
			local V3, CF = K.h.roblox.Vector3, K.h.roblox.CFrame
			local i = inst(K)
			if not door(K, 1) then
				print("  no doors")
				return
			end
			local c = i.rooms[#i.rooms].layout.center
			local mid = (door(K, 1) + door(K, 2)) / 2
			local to = V3.new(c.X - mid.X, 0, c.Z - mid.Z).Unit
			local chest = nil
			for _, ch in i.chests or {} do
				chest = if ch.big then ch.body.Position else chest
			end
			local at = mid + to * (if chest then math.max(34, (chest - mid):Dot(to) + 16) else 34)
			if chest then
				print(string.format("  the chest %.0f from EXIT", (chest - i.exitGate.Position).Magnitude))
			end
			K.me.Character:PivotTo(CF.lookAt(V3.new(at.X, mid.Y + 3, at.Z), V3.new(mid.X, mid.Y + 3, mid.Z)))
			print(string.format("  doors %.0f apart", (door(K, 1) - door(K, 2)).Magnitude))
		end },
		{ t = 0.2, look = { at = function(K) return (door(K, 1) + door(K, 2)) / 2 end, pitch = -9, pace = 9 } },
		{ t = 9.5, press = "Escape" },
		{ t = 9.6, call = function(K)
			local hud = K.h.client and K.h.client.HunterLive and K.h.client.HunterLive.hud
			if hud and hud.closeSummary then
				hud:closeSummary()
			end
		end },
		-- what each of them asks: a door, EXIT, the boss's chest
		{ t = 10, call = function(K) stand(K, door(K, 1), 6) end },
		{ t = 10.1, look = { at = function(K) return door(K, 1) end, pitch = -8, pace = 20 } },
		{ t = 12, call = function(K) stand(K, inst(K).exitGate.Position, 7) end },
		{ t = 12.1, look = { at = function(K) return inst(K).exitGate.Position end, pitch = -8, pace = 20 } },
		{ t = 14, call = function(K) stand(K, hoard(K), 7) end },
		{ t = 14.1, look = { at = hoard, pitch = -8, pace = 20 } },
	},
}
