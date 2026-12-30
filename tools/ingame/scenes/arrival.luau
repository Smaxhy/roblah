-- A BOSS'S ARRIVAL: you walk into the last hall of an S-rank lair; there is a hill of gold in it, and it breathes.
-- (its hall wakes a second into the film: until then you are on your way in)
local function at(K: any): any
	local inst = K.HL.dungeons.of(K.me)
	local room = inst.rooms[#inst.rooms]
	local c, size = room.layout.center, room.layout.size
	local V3 = K.h.roblox.Vector3
	local p = V3.new(c.X, room.layout.floorY or c.Y, c.Z + size.Y * 0.34)
	local hit = K.h.Loader.globals.TestRaycast(p + V3.new(0, 6, 0), V3.new(0, -30, 0), nil)
	return (if hit then hit.Position else p) + V3.new(0, 3.6, 0)
end
return {
	seconds = 10, warm = 1, seed = 77,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 27, monarch = "furnace", tier = 3 },
	place = { gate = { rank = 6, dungeon = "lair", layout = "linear", goal = "clear" }, ordinary = true, moments = false },
	setup = function(K: any)
		-- (the powers picked on the way here, so their cards aren't in the picture)
		for i = 1, 5 do
			K.h.call("hwPower", { pick = (i - 1) % 3 + 1 })
			K.h.wait(0.3)
		end
		local to = at(K)
		local V3, CF = K.h.roblox.Vector3, K.h.roblox.CFrame
		K.me.Character:PivotTo(CF.lookAt(to + V3.new(0, 0, 44), to))
		K.h.wait(0.4)
	end,
	-- (its name comes 5.7 s in)
	music = { bpm = 96, hit = 5.7, parts = { { t = 1.2, level = 1 }, { t = 5.7, level = 3 }, { t = 8.6, level = 2 } } },
	camera = { zoom = 17, pitch = -7, yaw = 0 },
	timeline = {
		{ t = 0.2, move = { to = at, stop = 1 } },
		{ t = 1, admin = { op = "gateBoss" } },
	},
}
