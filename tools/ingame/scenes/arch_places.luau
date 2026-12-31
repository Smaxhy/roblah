--[[
	THE ARCH MONARCH WHERE PEOPLE MEET HIM, as scenes (README.md; arch_monarch and arch_colosseum are the long ones):

		arch_hall    a pack in a Gate's hall: the coming, plain blows, a step aside, two moves
		arch_city    a Gate has broken in the street: the coming under open sky, blows, up into the air and down again
		arch_isle    the last fight on Saltwind
		arch_room    at home, in a small room: the wings draw in, and the view stays free

	Each has a small file of its own beside this one.
]]
local O: any = {}
local WHO = { first = "Rowan", class = "fighter", monarch = "furnace", tier = 3, arch = true, met = true }
-- beside the nearest of them, facing it
local function goNear(K: any, far: number, boss: boolean?)
	local V3, CF = K.h.roblox.Vector3, K.h.roblox.CFrame
	local best, bd = nil, math.huge
	local r = K.body()
	for _, m in K.HL.npcs.monsters do
		pcall(function()
			local p = m.model.PrimaryPart.CFrame.Position
			local d = (p - r.CFrame.Position).Magnitude - (if m.boss or m.worldBoss or m.raidBoss then 1e6 else 0)
			if m.hum.Health > 0 and d < bd and (not boss or m.boss or m.worldBoss or m.raidBoss) then
				best, bd = p, d
			end
		end)
	end
	if not best then
		print("  nobody to go to")
		return
	end
	-- (from the side with the most room behind them: the camera stands there)
	local way, most = V3.new(0, 0, 1), -1
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		local d = V3.new(math.sin(a), 0, math.cos(a))
		local free = 0
		for _, y in { 5, 9, 14 } do
			local wall = K.h.Loader.globals.TestRaycast(best + V3.new(0, y, 0), d * (far + 34), nil)
			free += if wall then (wall.Position - best).Magnitude else far + 34
		end
		if free > most + 0.5 then
			way, most = d, free
		end
	end
	local from = best + way * far
	local hit = K.h.Loader.globals.TestRaycast(from + V3.new(0, 40, 0), V3.new(0, -90, 0), nil)
	local at = if hit then hit.Position + V3.new(0, 3, 0) else from
	K.me.Character:PivotTo(CF.new(at) * CF.Angles(0, math.atan2(at.X - best.X, at.Z - best.Z), 0))
	K.h.wait(0.6)
end
-- the hands: Z, a string to its end, a step aside, a move, another string; `sky`: up and down again
local function show(to: string, stop: number, sky: boolean?): { any }
	local tl: { any } = {
		{ t = -1.4, look = { at = if to == "boss" then "boss" else "foes", pitch = -12, off = 14, pace = 3 } },
		{ t = 0.4, cast = "Z", tries = 1 },
		{ t = 2, move = { to = to, stop = stop } },
		{ t = 3, blows = 5, every = 0.36 },
		{ t = 5.2, cast = "Q", tries = 4 },
		{ t = 6.8, move = { side = 1 }, long = 0.4 },
		{ t = 6.85, press = "C" },
		{ t = 7.4, move = { to = to, stop = stop } },
		{ t = 8, blows = 3, every = 0.36 },
		{ t = 9.2, blow = "heavy" },
		{ t = 10.4, cast = "R", tries = 4 },
	}
	if sky then
		table.insert(tl, { t = 12.4, cast = "T", tries = 3 })
		table.insert(tl, { t = 14.4, press = "T" })
	end
	return tl
end
O.arch_hall = {
	seconds = 13, seed = 77, warm = 1.5, hunter = { first = "Rowan", class = "fighter", monarch = "furnace", tier = 3, arch = true },
	place = { gate = { rank = 6 }, room = 2 },
	camera = { zoom = 19, pitch = -13 },
	timeline = show("foe", 6),
}
O.arch_city = {
	seconds = 17, seed = 17, warm = 2, hunter = WHO,
	place = { setup = function(K: any)
		K.h.admin({ op = "liveEvent", kind = "break", rank = 6 })
		-- (an S-rank one takes a while to open: until somebody stands there)
		for _ = 1, 60 do
			K.h.wait(1)
			if #K.HL.npcs.monsters >= 3 then
				break
			end
		end
		K.h.wait(1.5)
		goNear(K, 26)
	end },
	camera = { zoom = 20, pitch = -11 },
	timeline = show("foe", 6, true),
}
O.arch_isle = {
	seconds = 14, seed = 19, warm = 2, hunter = WHO,
	place = { setup = function(K: any)
		K.h.admin({ op = "isle", arc = "saltwind", act = 4 })
		for _ = 1, 120 do
			K.h.wait(1)
			local R = K.HL.arcs.islands
			local up = false
			pcall(function()
				up = R.run.ops.bossUp() and not R.run.ops.acts.filming()
			end)
			if up then
				break
			end
		end
		K.h.wait(2)
		goNear(K, 34, true)
	end },
	camera = { zoom = 21, pitch = -10 },
	timeline = show("boss", 9),
}
O.arch_room = {
	seconds = 9, seed = 5, warm = 2, hunter = WHO,
	camera = { zoom = 12, pitch = -12 },
	timeline = {
		{ t = 0.4, cast = "Z", tries = 1 },
		{ t = 3.4, blows = 4, every = 0.36 },
		{ t = 5.4, look = { yaw = 90, pace = 5 } },
		{ t = 7, look = { yaw = 180, pace = 5 } },
	},
}
return O
