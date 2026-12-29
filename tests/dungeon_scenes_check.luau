--[[
	THE HALLS' SCENES (server/HunterLive/DungeonScenes): what the places met most look like, held to the
	rules a hall has. Each of them in every layout of its own, at two ranks:
	  1. every one of these places gets its scene, and a Gate of it keeps to its part budget
	  2. nothing of a scene hangs or stands where a fight is (lower than a jump, away from the walls)
	  3. nothing of a scene stands in a way through
	  4. nothing of a scene hangs on a wall that isn't there (a side open to the next ground)
		lune run tests/dungeon_scenes_check [place]
	Exit code 1 on any failure.
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = Vector3,
	CFrame = CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end }
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local DB = Loader.require(server.HunterLive.DungeonBuilder)
local Types = DB.Types
local Scenes = Loader.require(server.HunterLive.DungeonScenes)
local failures = 0
local function check(ok: any, msg: string, detail: string?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail and detail ~= "" then ": " .. detail else ""))
	if not ok then
		failures += 1
	end
end
local OW, OH = DB.OPENING_WIDTH, DB.OPENING_HEIGHT
local LOW, EDGE = 13.5, 14 -- (over a head in mid-jump; how far from a wall something may stand)

-- every part a scene drew, with its room
local drawn = {}
local own = Scenes.hall
Scenes.hall = function(b, room, ...)
	local before = #b.into:GetChildren()
	local n = own(b, room, ...)
	if n then
		local list = {}
		for k, p in b.into:GetChildren() do
			if k > before then
				table.insert(list, p)
			end
		end
		table.insert(drawn, { room = room, list = list, n = n })
	end
	return n
end

for id in Scenes.KIND do
	if process.args[1] and process.args[1] ~= id then
		continue
	end
	local t = Types.byId[id]
	local bad, builds, halls, least, most, over = {}, 0, 0, math.huge, 0, 0
	local function say(s: string)
		if #bad < 6 then
			table.insert(bad, s)
		end
	end
	for li, lay in t.layouts do
		for k = 1, math.min(2, #t.ranks) do
			local rank = t.ranks[if k == 1 then 1 else #t.ranks]
			if (lay == "loop" or lay == "islands") and rank == 1 then
				rank = 2
			end
			local plan = DB.plan({ rank = rank, kind = "raid", seed = 31 + li * 7 + k * 101, theme = id, layout = lay, stages = { { kind = "halls", boss = "halls_c" }, { kind = "boss", boss = Types.bossFor(id, rank, false) } } })
			drawn = {}
			local parent = I.new("Folder")
			local ok, layout = pcall(DB.build, { theme = id, rank = rank, seed = 5 + rank + li * 17, origin = Vector3.new(0, -900, 0), parent = parent, stages = plan })
			builds += 1
			local tag = lay .. " rank " .. rank
			if not ok then
				say(tag .. ": " .. tostring(layout))
				continue
			end
			local count = 0
			for _, d in layout.model:GetDescendants() do
				if d:IsA("BasePart") then
					count += 1
				end
			end
			local budget = DB.budget(plan, rank)
			over = math.max(over, count / budget)
			if count > budget then
				say(string.format("%s: %d parts of %d", tag, count, budget))
			end
			for _, q in drawn do
				halls += 1
				least, most = math.min(least, q.n), math.max(most, q.n)
				local room = q.room
				-- (each way through: a box from the floor to its lintel, a stride deep on this side)
				local mouths = {}
				for side, gaps in room.gaps or { near = { 0 }, far = { 0 } } do
					if type(gaps) == "table" then
						for _, g in gaps do
							local lr = side == "left" or side == "right"
							table.insert(mouths, { x = if lr then (if side == "left" then -1 else 1) * room.W / 2 else g, z = if lr then g elseif side == "near" then 0 else room.D, lr = lr })
						end
					end
				end
				for _, p in q.list do
					if p.Transparency >= 0.6 or p.Name == "FloorMark" then
						continue
					end
					local h, cf = p.Size / 2, p.CFrame
					-- (points all over the part, in the room's own measure)
					for sx = -1, 1 do
						for sy = -1, 1 do
							for sz = -1, 1 do
								local w = cf * Vector3.new(sx * h.X, sy * h.Y, sz * h.Z)
								local x, y, z = w.X - room.cx, w.Y - room.floorY, room.zNear - w.Z
								if y > 0.5 and y < LOW and math.abs(x) < room.W / 2 - EDGE and z > EDGE and z < room.D - EDGE then
									say(string.format("%s: %s stands in the hall (%d across, %d up, %d in)", tag, p.Name, x, y, z))
								end
								for _, m in mouths do
									local along = if m.lr then z - m.z else x - m.x
									local out = if m.lr then math.abs(x - m.x) else math.abs(z - m.z)
									if y > 0.5 and y < OH - 1.5 and math.abs(along) < OW / 2 - 1 and out < 9 then
										say(string.format("%s: %s stands in a way through (%d up)", tag, p.Name, y))
									end
								end
								if room.open then
									for side in room.open do
										local gone = side == "left" and x < -room.W / 2 + 1 or side == "right" and x > room.W / 2 - 1 or side == "far" and z > room.D - 1 or side == "near" and z < 1
										if gone and sx == 0 and sy == 0 and sz == 0 and p.Name ~= "Haunch" and p.Name ~= "SkyLights" and p.Name ~= "RoofRib" then
											say(string.format("%s: %s hangs on a side with no wall (%s)", tag, p.Name, side))
										end
									end
								end
							end
						end
					end
				end
			end
			parent:Destroy()
		end
	end
	check(#bad == 0 and halls > 0 and most >= 30, string.format("%-12s %d Gates, %d halls of %d to %d parts, at most %d%% of a Gate's budget", id, builds, halls, least, most, over * 100), table.concat(bad, "; "))
end
print(if failures == 0 then "\ndungeon_scenes_check: all ok" else string.format("\ndungeon_scenes_check: %d FAILED", failures))
process.exit(if failures == 0 then 0 else 1)
