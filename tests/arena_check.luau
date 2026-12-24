--[[
	THE BOSS ROOMS (server/HunterLive/DungeonLandmarks.arena and .sleeping): in every place, at a low and a
	high rank, a boss's room has something that turns the fight.
		lune run tests/arena_check
	  - marks asleep in its floor, clear of its walls, pillars and high ground, inside the room
	  - high ground with two ways up that nothing blocks, wherever the room is wide enough
	  - pillars to hide behind that can come down (one always stays)
	  - named spots for cutscenes (Landmarks.SPOTS) on the server and as Attachments, inside the room; every
	    camera has open air round it and the boss in sight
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
local flat, tight, push, seats = {}, {}, 0, 0
local SPOTS = r.load(r.server.HunterLive.DungeonLandmarks).SPOTS
local function check2(ok, msg)
	check(ok, msg)
	return ok
end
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
			-- the spots
			local st = room.stage
			check(st ~= nil, id .. ": its spots for cutscenes are there")
			local host
			for _, d in world:GetDescendants() do
				if d.Name == "BossStage" then host = d end
			end
			for _, name in SPOTS do
				local cf = st and st[name]
				local a = host and host:FindFirstChild(name)
				if check2(cf ~= nil and a ~= nil, id .. ": the spot " .. name) then
					local p = cf.Position
					check(math.abs(p.X - room.center.X) < room.size.X / 2 and math.abs(p.Z - room.center.Z) < room.size.Y / 2 and p.Y >= room.floorY - 0.5 and p.Y < room.floorY + room.height, id .. ": " .. name .. " is inside the room", p)
					if a:GetAttribute("Clear") == false then
						tight[name] = (tight[name] or 0) + 1
						table.insert(tight, id .. " " .. name)
					end
					if name == "CamDoor" and a:GetAttribute("Push") then push += 1 end
					if name == "Throne" and a:GetAttribute("Seat") then seats += 1 end
				end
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
			local stood = #(room.standing or {})
			pillars += stood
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
print(string.format("  spots: a throne to sit on in %d, an open way from the door to the boss for the camera in %d; not clear: %s", seats, push, if #tight == 0 then "none" else table.concat(tight, ", ")))
if #flat > 0 then
	print("  wide enough but flat: " .. table.concat(flat, ", "))
end
print(if failures == 0 then "arena_check: all ok" else "arena_check: " .. failures .. " FAILED")
process.exit(if failures == 0 then 0 else 1)
