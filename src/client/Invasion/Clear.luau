--[[
	WHAT STANDS BETWEEN THE CAMERA AND YOU GOES THIN (the Monarch Invasion, client).

	A fight in a street full of fallen houses: a standing wall made Roblox's camera jump to the back of your head, and
	the loose pieces (torn edges, hanging floors, a tower's top), which no camera minds, filled the whole picture. So
	what lies on the line from the camera to you, or right before the lens, is seen through as long as it lies there.
	Only this screen, only what the Monarch broke (its folder in the world); a house that still stands is a wall as ever.
]]
local V = Vector3.new
local AXES = { "X", "Y", "Z" }

local Clear = {}
Clear.THIN = 0.8 -- how much of it goes
Clear.NEAR = 95 -- nothing farther from the camera than this is asked (a tower's top is long)
Clear.LENS = 5 -- studs before the lens where nothing may be

-- does the line from a to b go through this part, made `r` bigger on every side?
local function crosses(p: any, a: Vector3, b: Vector3, r: number): boolean
	local cf, size = p.CFrame, p.Size
	local o: any, e: any = cf:PointToObjectSpace(a), cf:PointToObjectSpace(b)
	local t0, t1 = 0, 1
	for _, x in AXES do
		local from, go, half = o[x], e[x] - o[x], size[x] * 0.5 + r
		if math.abs(go) < 1e-4 then
			if math.abs(from) > half then
				return false
			end
		else
			local k0, k1 = (-half - from) / go, (half - from) / go
			if k0 > k1 then
				k0, k1 = k1, k0
			end
			t0, t1 = math.max(t0, k0), math.min(t1, k1)
			if t0 > t1 then
				return false
			end
		end
	end
	return true
end
Clear.crosses = crosses

function Clear.new(env: any): any
	local it: any = {}
	local thin: { [any]: { k: number, want: number } } = {}
	local pieces: { [any]: { at: number, list: { any } } } = {}
	local folder: any = nil
	local nextAt = 0

	local function set(p: any, k: number)
		pcall(function()
			p.LocalTransparencyModifier = k * Clear.THIN
		end)
	end
	local function listOf(m: any, t: number): { any }
		local own = pieces[m]
		if not own or t > own.at + 3 then
			own = { at = t, list = {} }
			-- (somebody mending the street is not in the way)
			if not m:FindFirstChildOfClass("Humanoid") then
				for _, d in m:GetDescendants() do
					if d:IsA("BasePart") and d.Transparency < 0.9 and d.Size.Magnitude > 2.4 then
						table.insert(own.list, d)
					end
				end
			end
			pieces[m] = own
		end
		return own.list
	end
	local function look(t: number)
		if not folder or not folder.Parent then
			folder = workspace:FindFirstChild("MonarchInvasion", true)
			table.clear(pieces)
		end
		local cam = workspace.CurrentCamera
		local root = env.kit.me()
		for _, s in thin do
			s.want = 0
		end
		if not (folder and cam and root) then
			return
		end
		local who = root.CFrame.Position
		local eye, way = cam.CFrame.Position, cam.CFrame.LookVector
		local head, feet = who + V(0, 1.6, 0), who - V(0, 1.6, 0)
		if (eye - who).Magnitude > Clear.NEAR then
			return -- (a scene of its own: the camera isn't behind you)
		end
		for m in pieces do
			if not m.Parent then
				pieces[m] = nil
			end
		end
		for _, m in folder:GetChildren() do
			if m:IsA("Model") then
				for _, p in listOf(m, t) do
					local at, big = p.CFrame.Position, p.Size.Magnitude
					-- (never the ground you both stand on)
					if p.Parent and at.Y + math.min(p.Size.Y, big * 0.5) * 0.5 > who.Y - 2.4 and (at - eye).Magnitude < 60 + big * 0.5 and (crosses(p, eye, head, 0.4) or crosses(p, eye, feet, 0.2) or crosses(p, eye, eye + way * Clear.LENS, 1.6)) then
						local s = thin[p] or { k = 0, want = 0 }
						s.want = 1
						thin[p] = s
					end
				end
			end
		end
	end
	function it.step(_self: any, dt: number)
		local t = os.clock()
		if t >= nextAt then
			nextAt = t + 0.1
			look(t)
		end
		for p, s in thin do
			if s.k ~= s.want then
				s.k = if s.want > s.k then math.min(1, s.k + dt * 9) else math.max(0, s.k - dt * 5)
				set(p, s.k)
			end
			if s.want == 0 and s.k == 0 or not p.Parent then
				thin[p] = nil
			end
		end
	end
	it.thin = thin -- (tests)
	function it.clear(_self: any)
		for p in thin do
			set(p, 0)
		end
		table.clear(thin)
		table.clear(pieces)
		folder = nil
	end
	return it
end

return Clear
