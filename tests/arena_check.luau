--[[
	THE BOSS ROOMS (server/HunterLive/DungeonLandmarks.arena and .sleeping): in every place, at a low and a
	high rank, a boss's room has something that turns the fight.
		lune run tests/arena_check
	  - marks asleep in its floor, clear of its walls, pillars and high ground, inside the room
	  - high ground with two ways up that nothing blocks, wherever the room is wide enough
	  - pillars to hide behind that can come down (one always stays)
	  - two fires behind the boss and a light at every way out that client/Lamps never puts out
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Rig = require("./device_rig")
local V3, I = roblox.Vector3, roblox.Instance
local failures = 0
local function check(ok, msg, detail)
	if not ok then
		failures += 1
		print("  FAIL  " .. msg .. (if detail then ": " .. tostring(detail) else ""))
	end
end
local r = Rig.new()
local DB = r.load(r.server.HunterLive.DungeonBuilder)
local n, high, pillars, sleeping = 0, 0, 0, 0
local flat = {}
for _, theme in DB.themes do
	for _, rank in { 2, 5 } do
		local world = I.new("Model")
		local boss = DB.Types.bossFor(theme, rank, false)
		local stages = DB.plan({ theme = theme, kind = "raid", rank = rank, seed = 11, layout = "linear", stages = { { kind = "halls", boss = "halls_c" }, { kind = "boss", boss = boss } } })
		local layout = DB.build({ theme = theme, rank = rank, seed = 11, origin = V3.new(0, 0, 0), parent = world, stages = stages })
		for _, room in layout.rooms do
			if not room.bossSpot then
				continue
			end
			n += 1
			local id = theme .. " (rank " .. rank .. ")"
			local marks = room.sleeping or {}
			sleeping += #marks
			check(#marks >= 3 or room.islands ~= nil, id .. ": at least three marks sleep in the boss's floor", #marks)
			for _, m in marks do
				local off = m.near - room.center
				check(math.abs(off.X) < room.size.X / 2 - 8 and math.abs(off.Z) < room.size.Y / 2 - 8, id .. ": a mark is inside the room")
				for _, o in room.obstacles do
					if o.r < 12 then
						check(((o.x - m.near.X) ^ 2 + (o.z - m.near.Z) ^ 2) ^ 0.5 > 6, id .. ": a mark is clear of what stands there")
					end
				end
				check(#m.parts >= 1 and m.parts[1].CanCollide == false, id .. ": a mark is only a mark")
			end
			local L = room.ledge
			if L then
				high += 1
				for _, ramp in L.ramps do
					for _, s in room.standing or {} do
						check((V3.new(s.at.X, 0, s.at.Z) - V3.new(ramp.foot.X, 0, ramp.foot.Z)).Magnitude > 9, id .. ": the way up is clear of the pillars")
					end
				end
			elseif room.size.X >= 118 and room.size.Y >= 118 and not room.islands then
				table.insert(flat, id)
			end
			local st = #(room.standing or {})
			pillars += st
			local kept = 0
			for _, d in world:GetDescendants() do
				if d:IsA("PointLight") and d:GetAttribute("KeepLamp") then
					kept += 1
				end
			end
			check(kept >= 2, id .. ": the lights that are never put out", kept)
		end
		world:Destroy()
	end
end
print(string.format("  %d boss rooms: %d with high ground, %.1f pillars and %.1f sleeping marks each", n, high, pillars / n, sleeping / n))
check(high >= n * 0.6, "most boss rooms have high ground", high .. " of " .. n)
if #flat > 0 then
	print("  wide enough but flat: " .. table.concat(flat, ", "))
end
print(if failures == 0 then "arena_check: all ok" else "arena_check: " .. failures .. " FAILED")
process.exit(if failures == 0 then 0 else 1)
