--[[
	A HALL'S FURNITURE NEVER HIDES THE FIGHT (client/HunterLive, every frame of a Gate). A desk, a blackboard, a paper crane
	or a banner that you can walk through doesn't push Roblox's camera in, so it stood right before the lens and was the
	whole picture, in a fight and in the last blow's own film. Whatever of the hall lies between the camera and you, or the
	one you fight, or right before the lens, is seen through until it doesn't any more. What is solid is left to the camera.

		ClearView.step(dt, { to = { Vector3 }, on })      to: the heads to keep in sight
		ClearView.clear()

	The parts are the server's; only LocalTransparencyModifier is touched (a dressed one hands it to its mesh: KitDresser).
	Each hall is filed once, by where its things stand, and looked through LOOK seconds apart.
]]
local Workspace = game:GetService("Workspace")
local ClearView = {}
ClearView.VEIL = 0.84 -- (what is left of it: an outline)
ClearView.NEAR = 2.6 -- (studs before the lens)
ClearView.WIDE = 1 -- (beside the line: a body's breadth)
ClearView.LOOK = 1 / 15
ClearView.CELL = 12
ClearView.MOST = 44 -- (a wall of cloth as long as the hall stays: seen through, there would be no hall)
ClearView.FAR = 34 -- (a far target isn't dug out of a forest)

local V3 = Vector3.new
local between: any = nil
local st: any = { halls = {}, seen = {}, want = {}, t = 0, find = 0 }
ClearView.st = st

local function key(x: number, z: number): number
	return x * 100003 + z
end
-- one hall's own list, by cells
local function file(hall: any): any
	local grid, n = {}, 0
	for _, p in hall:GetDescendants() do
		if p:IsA("BasePart") and not p.CanCollide and p.Transparency < 0.9 then
			local s = p.Size
			local big = math.max(s.X, s.Y, s.Z)
			if big >= 1.2 and big <= ClearView.MOST then
				n += 1
				local at, r, C = p.Position, s.Magnitude / 2, ClearView.CELL
				for x = math.floor((at.X - r) / C), math.floor((at.X + r) / C) do
					for z = math.floor((at.Z - r) / C), math.floor((at.Z + r) / C) do
						local k = key(x, z)
						grid[k] = grid[k] or {}
						table.insert(grid[k], p)
					end
				end
			end
		end
	end
	return { grid = grid, n = n, all = #hall:GetChildren() }
end
-- the halls there are now (a Gate builds some of them late); one filed a look, so no frame carries it all
local function find()
	local folder = Workspace:FindFirstChild("Dungeons")
	local here = {}
	local filed = false
	for _, gate in if folder then folder:GetChildren() else {} do
		for _, hall in gate:GetChildren() do
			if hall:IsA("Model") and hall:GetAttribute("Kind") ~= nil then
				local was = st.halls[hall]
				if not filed and (was == nil or math.abs(#hall:GetChildren() - was.all) > 12) then
					was, filed = file(hall), true
				end
				here[hall] = was
			end
		end
	end
	st.halls = here
	return filed
end

local function put(p: any, x: number)
	pcall(function()
		p.LocalTransparencyModifier = x
		for _, c in p:GetChildren() do
			if c:IsA("Decal") then
				(c :: any).LocalTransparencyModifier = x
			end
		end
	end)
end
function ClearView.clear()
	for p in st.seen do
		put(p, 0)
	end
	st.seen, st.want, st.halls = {}, {}, {}
end

local function look(eye: Vector3, to: { Vector3 })
	between = between or (require(script.Parent:WaitForChild("MonsterAnim")) :: any).between
	local want = {}
	local C = ClearView.CELL
	for _, head in to do
		local d = head - eye
		if d.Magnitude > ClearView.FAR then
			d = d.Unit * ClearView.FAR
		end
		local last = eye + d
		-- (a little short of them: what they stand in, or lean on, is part of the fight)
		local upto = 1 - math.min(0.4, 1.5 / math.max(1, d.Magnitude))
		for x = math.floor((math.min(eye.X, last.X) - 2) / C), math.floor((math.max(eye.X, last.X) + 2) / C) do
			for z = math.floor((math.min(eye.Z, last.Z) - 2) / C), math.floor((math.max(eye.Z, last.Z) + 2) / C) do
				for _, h in st.halls do
					for _, p in h.grid[key(x, z)] or {} do
						if not want[p] and p.Parent and p.Transparency < 0.9 and between(p, eye, last, upto, ClearView.NEAR, ClearView.WIDE, true) then
							want[p] = true
						end
					end
				end
			end
		end
	end
	st.want = want
end

function ClearView.step(dt: number, o: any)
	local cam = Workspace.CurrentCamera
	if not o.on or not cam then
		if next(st.seen) or next(st.halls) then
			ClearView.clear()
		end
		return
	end
	st.find -= dt
	if st.find <= 0 then
		st.find = if find() then 0.05 else 1
	end
	st.t += dt
	if st.t >= ClearView.LOOK then
		st.t = 0
		look(cam.CFrame.Position, o.to)
	end
	for p in st.want do
		st.seen[p] = st.seen[p] or 0
	end
	for p, x in st.seen do
		local to = if st.want[p] then ClearView.VEIL else 0
		if x ~= to then
			local now = if to > x then math.min(to, x + dt * 7) else math.max(to, x - dt * 3)
			put(p, now)
			st.seen[p] = if now > 0 or st.want[p] then now else nil
		elseif x == 0 and not st.want[p] then
			st.seen[p] = nil
		end
	end
end

return ClearView
