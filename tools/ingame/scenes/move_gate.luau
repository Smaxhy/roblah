--[[
	A GATE OPENS A MOVE (server/HunterLive/DungeonLesson): the first hall falls, the line and the button say it, a
	stone one to try it on, and the hall made for the move.
		SLOT=R RIG_REAL=1 lune run tools/ingame/play move_gate OUTDIR      SLOT: E, R, T or G; CLASS: any class
]]
local process = require("@lune/process")
local SLOT = process.env.SLOT or "R"
local CLASS = process.env.CLASS or "fighter"
local function inst(K: any): any
	return K.HL.dungeons.of(K.me)
end
local function fell(K: any)
	local i = inst(K)
	for _, m in table.clone(i.rooms[i.at].monsters or {}) do
		m.hum.Health = 0
	end
end
local function stand(K: any, at: any, face: any)
	local V3, CF = K.h.roblox.Vector3, K.h.roblox.CFrame
	K.me.Character:PivotTo(CF.lookAt(V3.new(at.X, at.Y, at.Z), V3.new(face.X, at.Y, face.Z)))
end
local function stone(K: any): any
	local les = inst(K).lesson
	return les and les.stone and les.stone.at
end
local made: any = nil
return {
	seconds = 24, seed = 21, warm = 0.6,
	hunter = { first = "Remy", class = CLASS, preset = "start", age = 14 },
	place = { setup = function(K)
		K.h.admin({ op = "moveGate", slot = SLOT, dungeon = process.env.PLACE })
		K.h.wait(1)
		-- (the first hall falls before the film begins: it wakes when it likes, and asks for a power first)
		for _ = 1, 60 do
			local i = inst(K)
			if not i or i.at > 1 or i.rooms[1].state == "cleared" then
				break
			end
			local lay = i.rooms[1].layout
			stand(K, (lay.near or lay.center) + (lay.center - (lay.near or lay.center)) * 0.4 + K.h.roblox.Vector3.new(0, 3, 0), lay.center)
			if i.rooms[1].state == "active" then
				fell(K)
			end
			K.h.wait(0.3)
		end
	end },
	camera = { zoom = 15, pitch = -13 },
	timeline = {
		{ t = 0.2, look = { at = "foes", pitch = -12, pace = 3 } },
		{ t = 0.6, press = "One" }, -- (the power they are asked for on the way in)
		{ t = 3.2, call = function(K)
			local s = stone(K)
			if s then
				local c = inst(K).rooms[inst(K).at].layout.center
				local V3 = K.h.roblox.Vector3
				local d = V3.new(c.X - s.X, 0, c.Z - s.Z)
				d = if d.Magnitude > 1 then d.Unit else V3.new(0, 0, 1)
				stand(K, s + d * 15 + V3.new(0, 3, 0), s)
			else
				print("  no stone one")
			end
		end },
		-- (past it, to one side: right behind the Hunter's back nobody sees it)
		{ t = 3.3, look = { at = function(K)
			local s, me = stone(K), K.me.Character:GetPivot().Position
			if not s then
				return nil
			end
			local d = (s - me) * K.h.roblox.Vector3.new(1, 0, 1)
			d = if d.Magnitude > 1 then d.Unit else K.h.roblox.Vector3.new(0, 0, 1)
			return s + K.h.roblox.Vector3.new(-d.Z, 0, d.X) * 6
		end, pitch = -10, pace = 6 } },
		{ t = 4.6, move = { to = function(K) return stone(K) end, stop = 7 }, long = 1.5 },
		{ t = 6.6, cast = SLOT },
		{ t = 10, call = function(K)
			local i = inst(K)
			for _, room in i.rooms do
				if room.turn and room.turn.slot then
					made = room
				end
			end
			if not made then
				print("  no hall made for a move")
				return
			end
			for n = i.at, made.index - 1 do
				local room = i.rooms[n]
				for _, m in room.monsters or {} do
					m.hum.Health = 0
				end
			end
			local V3 = K.h.roblox.Vector3
			-- (well inside: a hall wakes as somebody walks into it)
			local at = made.layout.near + (made.layout.center - made.layout.near) * 0.4
			stand(K, V3.new(at.X, made.layout.floorY + 3, at.Z), made.layout.center)
		end },
		{ t = 10.1, look = { at = "foes", pitch = -12, pace = 5 } },
		{ t = 11.5, move = { to = "foe", stop = if SLOT == "R" then 11 else 6 } },
		{ t = if SLOT == "T" then 16.6 elseif SLOT == "G" then 16 else 14.5, cast = SLOT },
		{ t = 18, blows = 3, every = 0.36 },
	},
	step = function(K: any, _t: number)
		-- (the T hall: pressed as the red fills)
		local turn = made and made.turn
		if turn and SLOT == "T" and turn.blow and not turn.pressed and turn.blow.at - K.World.now() < 0.9 then
			turn.pressed = true
			K.press("T")
		end
	end,
}
