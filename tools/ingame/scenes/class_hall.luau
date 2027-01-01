--[[
	A HALL OF ONE'S OWN CLASS (server/HunterLive/DungeonMine): awake, and then its class does what it is there for.
		HALL=mage FPS=4 RIG_REAL=1 lune run tools/ingame/play class_hall OUTDIR      HALL: a class, or grave
]]
local process = require("@lune/process")
local HALL = process.env.HALL or "fighter"
local CLASS = if HALL == "grave" then "mage" else HALL
local function inst(K: any): any
	return K.HL.dungeons.of(K.me)
end
local function hall(K: any): any
	for _, room in inst(K).rooms do
		if room.turn and string.sub(room.turn.id, 1, 5) == "mine_" then
			return room
		end
	end
	return nil
end
local function stand(K: any, at: any, face: any)
	local V3, CF = K.h.roblox.Vector3, K.h.roblox.CFrame
	K.me.Character:PivotTo(CF.lookAt(V3.new(at.X, at.Y, at.Z), V3.new(face.X, at.Y, face.Z)))
end
local function foes(K: any): { any }
	local out = {}
	for _, m in hall(K).monsters or {} do
		if m.hum.Health > 0 and m.model.PrimaryPart then
			table.insert(out, m)
		end
	end
	return out
end
local function behind(n: number): (any) -> ()
	return function(K: any)
		local w = hall(K).turn.watch
		local m = w and w[n] and w[n].m
		if m and m.model.PrimaryPart then
			local cf = m.model.PrimaryPart.CFrame
			local at = cf.Position - cf.LookVector * 5
			stand(K, K.h.roblox.Vector3.new(at.X, hall(K).layout.floorY + 3, at.Z), cf.Position)
			K.act.look({ look = { at = cf.Position, pitch = -14, pace = 20 } })
		end
	end
end
local ACT: any = {
	fighter = {
		{ t = 2.4, move = { to = "foe", stop = 5 } },
		{ t = 4.4, blows = 5, every = 0.36 },
		{ t = 7, move = { to = "foe", stop = 5 } },
		{ t = 7.6, blows = 5, every = 0.36 },
	},
	assassin = {
		{ t = 2.6, call = behind(1) }, { t = 3.4, press = "click" },
		{ t = 5, call = behind(2) }, { t = 5.8, press = "click" },
		{ t = 7.4, call = behind(3) }, { t = 8.2, press = "click" },
	},
	ranger = { { t = 2.2, blows = 12, every = 0.45 } },
	mage = {
		{ t = 2.4, call = function(K)
			local at = hall(K).turn.at
			for k, m in foes(K) do
				m.model:PivotTo(K.h.roblox.CFrame.new(at + K.h.roblox.Vector3.new(math.cos(k) * 15, 3, math.sin(k) * 15)))
			end
		end },
		{ t = 3, cast = "Q" }, { t = 4.6, cast = "E" }, { t = 6.2, cast = "R" },
	},
	tanker = {
		{ t = 3.4, move = { to = "foe", stop = 5 } },
		{ t = 5.4, blows = 5, every = 0.36 },
		{ t = 8, move = { to = "foe", stop = 5 } },
		{ t = 8.6, blows = 5, every = 0.36 },
	},
	healer = { { t = 3.4, cast = "R" } },
	grave = { { t = 3.4, call = function(K)
		K.HL.power.risen.raise(K.me)
	end } },
}
local timeline: { any } = {
	{ t = 0.1, look = { at = function(K)
		local r = hall(K)
		return if r.turn.at then r.turn.at elseif r.turn.folk then r.turn.folk[1].at else r.layout.center
	end, pitch = -14, pace = 8 } },
}
for _, a in ACT[HALL] do
	table.insert(timeline, a)
end
return {
	seconds = tonumber(process.env.LONG) or 11, seed = 21, warm = 0.6,
	hunter = { first = "Remy", class = CLASS, sub = if HALL == "grave" then "gravecaller" else nil, tier = if HALL == "grave" then 0 else nil, preset = if HALL == "grave" then nil else "start", rank = if HALL == "grave" then 1 else nil, age = 14 },
	place = { setup = function(K)
		K.h.admin({ op = "gateIn", rank = 1, goal = "clear", turn = "mine_" .. HALL, dungeon = process.env.PLACE })
		K.h.wait(1)
		local r = hall(K)
		if not r then
			print("  no hall of the class's own")
			return
		end
		for _ = 1, 120 do
			local i = inst(K)
			if r.turn.woke then
				break
			end
			if i.at < r.index then
				local now = i.rooms[i.at]
				stand(K, now.layout.center + K.h.roblox.Vector3.new(0, 3, 0), now.layout.near or now.layout.center)
				for _, m in table.clone(now.monsters or {}) do
					m.hum.Health = 0
				end
			else
				local L = r.layout
				local near = L.near or L.center
				local at = near + (L.center - near) * 0.4
				stand(K, K.h.roblox.Vector3.new(at.X, L.floorY + 3, at.Z), L.center)
			end
			K.h.wait(0.3)
		end
		print("  the hall: " .. r.turn.id, "awake", r.turn.woke, "over", r.turn.over, "broken", r.turn.broken)
		if r.turn.at then
			local L = r.layout
			local d = ((L.near or L.center) - r.turn.at) * K.h.roblox.Vector3.new(1, 0, 1)
			d = if d.Magnitude > 1 then d.Unit else K.h.roblox.Vector3.new(0, 0, 1)
			stand(K, r.turn.at + d * 17 + K.h.roblox.Vector3.new(0, 3, 0), r.turn.at)
		end
	end },
	camera = { zoom = 15, pitch = -14 },
	timeline = timeline,
}
