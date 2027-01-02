--[[
	THE CAMERA INSIDE A HOME (client/RoomCamera, client/PlayerCamera; the view: Hunter/RoomShell.view):
		lune run tests/room_camera_check [before | full | the number of one home]
	Every home, bare and with all its rooms: somebody stands at every free spot, above all with their back to a wall,
	a corner or a window, and looks round, up and down, at each zoom.
	  1. the camera is in the home: no wall, pane, floor or ceiling between your head and it, nor within the picture's corners
	  2. wherever it looks it sees something of the home or of what its windows show: never past, over or under that
	  3. it doesn't jump: a small turn moves it a small way
	before: with the camera and the view as they were (how many spots were wrong)
	one TIER X FLOOR Z YAW PITCH ZOOM: where the camera stood and where it stands now, for tools/ingame/home_shots
]]
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local V, CF = roblox.Vector3, roblox.CFrame
local BEFORE = process.args[1] == "before"
local FULL = process.args[1] == "full"
local ONLY = tonumber(process.args[1]) or (if process.args[1] == "one" then tonumber(process.args[2]) else nil)
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = roblox.Instance, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = V, CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	task = { spawn = function(f, ...)
		f(...)
	end, delay = function() end, defer = function() end, wait = function()
		return 0
	end },
	game = { GetService = function(_, name)
		return if name == "ReplicatedStorage" then { WaitForChild = function()
			return shared
		end } else {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Plans = Loader.require(shared.Hunter.HomePlans)
local Homes = Loader.require(server.HunterLive.Homes)
local RoomCamera = Loader.require(client.RoomCamera)
local HighCity = Loader.require(shared.Hunter.HighCity)
local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail then ": " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end
-- the boxes as plain numbers, in a grid
local CELL = 8
local function world(root: any): any
	local grid, all = {}, {}
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.98 then
			local c = { p.CFrame:GetComponents() }
			local s = p.Size
			local b = { p = p, x = c[1], y = c[2], z = c[3], r = { { c[4], c[7], c[10] }, { c[5], c[8], c[11] }, { c[6], c[9], c[12] } }, h = { s.X / 2, s.Y / 2, s.Z / 2 }, solid = p.CanCollide, clear = p.Transparency }
			local hx, hz = 0, 0
			for k = 1, 3 do
				hx += math.abs(b.r[k][1]) * b.h[k]
				hz += math.abs(b.r[k][3]) * b.h[k]
			end
			table.insert(all, b)
			for gx = (b.x - hx) // CELL, (b.x + hx) // CELL do
				for gz = (b.z - hz) // CELL, (b.z + hz) // CELL do
					local k = gx * 4096 + gz
					grid[k] = grid[k] or {}
					table.insert(grid[k], b)
				end
			end
		end
	end
	local stamp = 0
	local W = { all = all }
	-- solid: what stops a body; glass: a pane stops it too (else only what can't be looked through)
	function W.ray(from: any, dir: any, solid: boolean, glass: boolean): (number?, any, any)
		stamp += 1
		local ox, oy, oz, dx, dy, dz = from.X, from.Y, from.Z, dir.X, dir.Y, dir.Z
		local best, nx, ny, nz, who = 1, 0, 0, 0, nil
		-- (cell by cell along the line)
		local flat = math.sqrt(dx * dx + dz * dz)
		local steps = math.max(1, math.ceil(flat / CELL * 2))
		local last = nil
		for i = 0, steps do
			if (i - 1) / steps > best then
				break
			end
			local t = i / steps
			local cx, cz = (ox + dx * t) // CELL, (oz + dz * t) // CELL
			for gx = cx - 1, cx + 1 do
				for gz = cz - 1, cz + 1 do
					local k = gx * 4096 + gz
					if k == last then
						continue
					end
					for _, b in grid[k] or {} do
						if b.stamp == stamp then
							continue
						end
						b.stamp = stamp
						if solid and not b.solid or not glass and b.clear >= 0.25 then
							continue
						end
						local px, py, pz = ox - b.x, oy - b.y, oz - b.z
						local t0, t1, ax, sg = 0, best, 0, 0
						for q = 1, 3 do
							local r = b.r[q]
							local o, v, h = px * r[1] + py * r[2] + pz * r[3], dx * r[1] + dy * r[2] + dz * r[3], b.h[q]
							if math.abs(v) < 1e-9 then
								if math.abs(o) > h then
									t1 = -1
									break
								end
							else
								local a, c = (-h - o) / v, (h - o) / v
								local s = -1
								if a > c then
									a, c, s = c, a, 1
								end
								if a > t0 then
									t0, ax, sg = a, q, s
								end
								t1 = math.min(t1, c)
							end
						end
						-- (as the engine: what the line starts in isn't hit)
						if ax > 0 and t0 < t1 then
							best, who = t0, b
							local r = b.r[ax]
							nx, ny, nz = r[1] * sg, r[2] * sg, r[3] * sg
						end
					end
				end
			end
		end
		if who then
			return best * dir.Magnitude, V.new(nx, ny, nz), who.p
		end
		return nil, nil, nil
	end
	return W
end

local total, worstJump = { spots = 0, looks = 0 }, 0
for tier = 0, 6 do
	local plan = Plans[tier]
	if ONLY and tier ~= ONLY then
		continue
	end
	for _, rooms in if FULL or process.args[1] == "one" then { 0, 3 } else { 3 } do
		local root = roblox.Instance.new("Folder")
		local at = V.new(0, -900, 0)
		local home = Homes.build(root, tier, at, rooms, {})
		if BEFORE then
			-- (the box round the view is new)
			for _, p in home:GetDescendants() do
				if p.Name == "ViewFloor" or p.Name == "ViewLid" or p.Name == "ViewSky" and math.min(p.Size.X, p.Size.Z) == 1 then
					p:Destroy()
				end
			end
		end
		-- (up high each client builds the city round it: tests/high_view_check looks at that)
		local high = false
		for _, v in plan.views do
			high = high or v == "high"
		end
		local W = world(root)
		local function ray(from: any, dir: any): (number?, any, any)
			return W.ray(from, dir, true, true)
		end
		local through, void, jump, spots, looks = {}, {}, {}, 0, 0
		local function inside(p: any): boolean
			for _, r in plan.rooms do
				local y = at.Y + (r.y or 0)
				-- (over the parapet, half a stud thick, is still on the roof)
				local o = if r.out then 0.6 else 0.3
				if p.X > r.x0 - o and p.X < r.x1 + o and p.Z > r.z0 - o and p.Z < r.z1 + o and p.Y > y and p.Y < y + (if r.out then 60 else (r.h or 12) + 10) then
					return true
				end
			end
			return false
		end
		if process.args[1] == "one" then
			local a = {}
			for i = 3, 8 do
				a[i - 2] = tonumber(process.args[i]) or 0
			end
			if tier == tonumber(process.args[2]) and rooms == 3 then
				local head = at + V.new(a[1], a[2] + 4.5, a[3])
				local rot = CF.Angles(0, math.rad(a[4]), 0) * CF.Angles(math.rad(a[5]), 0, 0)
				local raw = head - rot.LookVector * a[6]
				local d = raw - head
				local hit = W.ray(head, d, true, false)
				for _, p in { if hit then head + d.Unit * math.max(0.5, hit - 0.7) else raw, RoomCamera.fit(head, raw, ray, rot) } do
					local e, t = p - at, p - at + rot.LookVector * 20
					print(string.format("eye:%.2f:%.2f:%.2f:%.2f:%.2f:%.2f", e.X, e.Y, e.Z, t.X, t.Y, t.Z))
				end
			end
			continue
		end
		for _, r in plan.rooms do
			local floor = at.Y + (r.y or 0)
			local xs, zs = {}, {}
			for _, e in { { xs, r.x0, r.x1 }, { zs, r.z0, r.z1 } } do
				for k = 0, 4 do
					table.insert(e[1], e[2] + 1.45 + (e[3] - e[2] - 2.9) * k / 4)
				end
			end
			for i, x in xs do
				for j, z in zs do
					-- (back to a wall, in a corner, at a window; and one in the middle)
					if not (i == 1 or i == 5 or j == 1 or j == 5 or i == 3 and j == 3) then
						continue
					end
					local foot = V.new(x, floor + 1, z)
					local free = true
					for _, d in { V.new(1, 0, 0), V.new(-1, 0, 0), V.new(0, 0, 1), V.new(0, 0, -1), V.new(0, 4.5, 0) } do
						free = free and not W.ray(foot, d, true, true)
					end
					for _, d in { V.new(0.9, 0, 0), V.new(-0.9, 0, 0), V.new(0, 0, 0.9), V.new(0, 0, -0.9) } do
						free = free and not W.ray(foot + V.new(0, 2.5, 0), d, true, true)
					end
					local under = W.ray(foot + V.new(0, 3, 0), V.new(0, -5, 0), true, true)
					if not free or not under or math.abs(under - 4) > 0.3 then
						continue
					end
					spots += 1
					local head = V.new(x, floor + 4.5, z)
					for yaw = 0, 345, if FULL then 30 else 60 do
						for _, pitch in { -62, -18, 6, 34 } do
							for _, zoom in { 5, 14, 42 } do
								if zoom == 42 and pitch ~= -18 then
									continue
								end
								looks += 1
								local rot = CF.Angles(0, math.rad(yaw + 7), 0) * CF.Angles(math.rad(pitch), 0, 0)
								local raw = head - rot.LookVector * zoom + rot.RightVector * 1.7 + V.new(0, if zoom == 5 then 2.1 else 0.3, 0)
								local pos
								if BEFORE then
									local d = raw - head
									local hit = W.ray(head, d, true, false)
									pos = if hit then head + d.Unit * math.max(0.5, hit - 0.7) else raw
								else
									pos = RoomCamera.fit(head, raw, ray, rot)
								end
								local where = string.format("%s at %.0f, %.0f looking %d, %d from %d", r.id, x, z, yaw, pitch, zoom)
								local bad = not inside(pos) or W.ray(head, pos - head, true, true) ~= nil
								if bad then
									where ..= if inside(pos) then " (something between)" else string.format(" (outside: %.1f, %.1f, %.1f)", pos.X, pos.Y - at.Y, pos.Z)
								end
								for _, sx in { -1, 1 } do
									for _, sy in { -1, 1 } do
										local corner = rot.LookVector * 0.5 + rot.RightVector * (0.82 * sx) + rot.UpVector * (0.35 * sy)
										local hit, _, what = W.ray(pos, corner, true, true)
										if hit then
											bad = true
											where ..= " (its edge in " .. what.Name .. ")"
										end
									end
								end
								if bad then
									table.insert(through, where)
								end
								-- what it sees: some of the picture, to its corners
								if (yaw // 30 + i + j) % 3 == 0 then
									for _, q in { { 0, 0 }, { -1.2, 0.68 }, { 1.2, 0.68 }, { -1.2, -0.68 }, { 1.2, -0.68 } } do
										local way = (rot.LookVector + rot.RightVector * q[1] + rot.UpVector * q[2]).Unit
										local hit, _, what = W.ray(pos, way * 400, false, false)
										if not hit and not high then
											table.insert(void, where)
											break
										end
										local _ = what
									end
								end
								-- a quarter of a degree more: as far as it came
								if zoom == 14 and not BEFORE then
									local rot2 = CF.Angles(0, math.rad(yaw + 7.25), 0) * CF.Angles(math.rad(pitch), 0, 0)
									local raw2 = head - rot2.LookVector * zoom + rot2.RightVector * 1.7 + V.new(0, 0.3, 0)
									local step = (RoomCamera.fit(head, raw2, ray, rot2) - pos).Magnitude
									worstJump = math.max(worstJump, step)
									if step > 5 then
										table.insert(jump, where .. string.format(": %.1f studs", step))
									end
								end
							end
						end
					end
				end
			end
		end
		total.spots += spots
		total.looks += looks
		local name = string.format("%s%s", plan.id, if rooms > 0 then " with all its rooms" else "")
		check(spots > 4 and #through == 0, string.format("%s: %d spots, %d looks: the camera stays in, %d do not", name, spots, looks, #through), table.concat(through, "\n        ", 1, math.min(6, #through)))
		if not high then
			check(#void == 0, string.format("  and no look leaves what its windows show, %d do", #void), void[1])
		end
		check(#jump <= looks * 0.01, string.format("  %d jumps at a small turn", #jump), jump[1])
	end
end
local _ = HighCity
if process.args[1] == "one" then
	process.exit(0)
end
print(string.format("%d spots, %d looks, the largest step at a quarter of a degree %.1f studs", total.spots, total.looks, worstJump))
print(if failures == 0 then "room_camera_check: all ok" else "room_camera_check: " .. failures .. " FAILED")
process.exit(if failures == 0 then 0 else 1)
