--[[
	WHERE TO GO IN THE SHATTERED SKY (BitLeveling, client). One goal at a time, the server's word: a tall blue light stands
	over it, a row of blue arrows runs over the ground from your feet towards it (over an island to the road it takes, and
	on every stone to the next one), and the line at the top has its name.

		Guide.goal(at?, name?, isle?)        nil: none
		Guide.step(now, eye, look, me)       each picture
		Guide.next(me, goal) -> place?, far  pure: where the arrows point now (the world's), and how far that is
		Guide.item(what?, at?)               the thing a quest is about: it lies there, or (no place) it is on your back
		Guide.stop()
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Hunter = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
local Land = require(Hunter:WaitForChild("SkyLand")) :: any
local Guide: any = { state = {} }
local st = Guide.state
local V = Vector3.new
local MOST, GAP = 7, 11
local BLUE = Color3.fromRGB(96, 178, 255) -- art: the blue of every sign of ours

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end

-- the stone (or the end of a road) somebody is on: road, which step of it
local function onRoad(x: number, y: number, z: number): (any, number)
	for _, R in Land.ROADS do
		local mid = (R.a + R.b) / 2
		if (x - mid.X) ^ 2 + (z - mid.Z) ^ 2 < ((R.b - R.a).Magnitude / 2 + 20) ^ 2 then
			for k, s in R.stones do
				if (x - s.p.X) ^ 2 + (z - s.p.Z) ^ 2 < 24 ^ 2 and math.abs(y - s.p.Y) < 40 then
					return R, k + 1
				end
			end
		end
	end
	return nil, 0
end
function Guide.next(me: Vector3, goal: any): (Vector3?, number)
	local x, y, z = Land.of(me)
	local gx, _, gz = Land.of(goal.at)
	local I = Land.at(x, z)
	local to: Vector3? = nil
	if I and math.abs(y - I.y) < 60 then
		if not goal.isle or goal.isle == I.id then
			to = V(gx, I.y, gz)
		else
			local R, mine = Land.way(I.id, goal.isle)
			if R then
				local steps = Land.steps(R)
				-- (first to where its road begins, then out onto the first stone)
				local edge, stone = if mine then steps[1] else steps[#steps], if mine then steps[2] else steps[#steps - 1]
				local near = (x - edge.X) ^ 2 + (z - edge.Z) ^ 2 < 22 ^ 2
				to = if near then stone else edge
			end
		end
	else
		local R, k = onRoad(x, y, z)
		if R and goal.isle then
			local up
			if goal.isle == R.to then
				up = true
			elseif goal.isle == R.from then
				up = false
			else
				up = Land.way(R.from, goal.isle) == R
			end
			local steps = Land.steps(R)
			to = steps[math.clamp(k + (if up then 1 else -1), 1, #steps)]
		end
	end
	if not to then
		return nil, 0
	end
	local at = Land.ORIGIN + to
	return at, V(at.X - me.X, 0, at.Z - me.Z).Magnitude
end

local arrows: { any } = {}
local beam: any = nil
local pointer: any = nil
local function make()
	if st.made then
		return
	end
	st.made = true
	task.spawn(function()
		pcall(function()
			local Look = require(Hunter:WaitForChild("SkyLook")) :: any
			local World = client("SkyWorld")
			local from = World.sign(Look.arrow(BLUE))
			if from then
				for k = 1, MOST do
					local a = if k == 1 then from else from:Clone()
					a.Name = "WayArrow"
					arrows[k] = a
				end
			end
			local inner, outer = World.sign(Look.beam(BLUE:Lerp(Color3.new(1, 1, 1), 0.45), 0.5, 300)), World.sign(Look.beam(BLUE, 1.7, 300)) -- art: a light in the air
			if inner and outer then
				inner.Transparency, outer.Transparency = 0.2, 0.6
				beam = { inner, outer }
			end
			-- (and right over it a pin that points down)
			pointer = World.sign(Look.pin(BLUE))
			if pointer then
				pointer.Name = "GoalPin"
			end
		end)
	end)
end
local function hide()
	for _, a in arrows do
		a.Parent = nil
	end
	for _, b in beam or {} do
		b.Parent = nil
	end
	if pointer then
		pointer.Parent = nil
	end
end
function Guide.goal(at: Vector3?, name: string?, isle: string?)
	st.goal = if at then { at = at, name = name or "", isle = isle } else nil
	local Line = client("SteppeHud")
	if Line then
		Line.goal(at, name)
	end
	if at then
		make()
	else
		hide()
	end
end

-- what they carry, or what lies there for them
local thing: any = nil
function Guide.item(what: string?, at: Vector3?)
	st.what, st.at = what, at
	if thing and thing:GetAttribute("What") ~= what then
		thing:Destroy()
		thing = nil
	end
	if what and not thing then
		task.spawn(function()
			pcall(function()
				local Look = require(Hunter:WaitForChild("SkyLook")) :: any
				local make_ = Look[what]
				local p = make_ and client("SkyWorld").solid(make_())
				if p and st.what == what and not thing then
					p.Name = "SkyThing"
					p:SetAttribute("What", what)
					thing = p
				elseif p then
					p:Destroy()
				end
			end)
		end)
	end
end
local function carry(now: number)
	if not thing then
		return
	end
	if st.at then
		thing.CFrame = CFrame.new(st.at + V(0, math.sin(now * 2) * 0.35, 0)) * CFrame.Angles(0.15, now * 0.9, 0)
		thing.Size = thing:GetAttribute("Full") * 1.5
		thing.Parent = Workspace
		return
	end
	local ch = game:GetService("Players").LocalPlayer.Character
	local torso = ch and ch:FindFirstChild("Torso")
	if torso then
		-- (tied on behind them, across the back)
		thing.CFrame = torso.CFrame * CFrame.new(0, 0.25, 1.05) * CFrame.Angles(0, 0, 0.5)
		thing.Size = thing:GetAttribute("Full") * 0.8
		thing.Parent = Workspace
	else
		thing.Parent = nil
	end
end

function Guide.step(now: number, eye: Vector3, look: Vector3, me: Vector3?)
	local Line = client("SteppeHud")
	if Line then
		if not st.line then
			st.line = true
			local places = {}
			for _, id in Land.ORDER do
				local R = Land.REGIONS[id]
				local I = Land.BY[R.hub]
				table.insert(places, { x = I.x, z = I.z, r = 420, name = R.name })
			end
			Line.use({ of = Land.of, places = places })
			Line.show()
		end
		Line.step(eye, look, now)
	end
	carry(now)
	local g = st.goal
	if not g or not me then
		hide()
		return
	end
	if beam then
		local far = (g.at - me).Magnitude
		for k, b in beam do
			-- (near by it is only a thread: it never stands in front of who you talk to)
			local wide = math.clamp(far / 90, 0.35, 5)
			local full = b:GetAttribute("Full")
			b.Size = V(full.X * wide, full.Y, full.Z * wide)
			b.CFrame = CFrame.new(g.at + V(0, 150 + (if far < 40 then 7 else 0), 0)) * CFrame.Angles(0, now * (if k == 1 then 0.4 else -0.3), 0)
			b.Parent = Workspace
		end
	end
	if pointer then
		local far = (g.at - me).Magnitude
		local s = math.clamp(far / 40, 0.55, 3)
		pointer.Size = pointer:GetAttribute("Full") * s
		pointer.CFrame = CFrame.new(g.at + V(0, 6.6 + s * 2 + math.sin(now * 3.4) * 0.5, 0)) * CFrame.Angles(0, now * 1.6, 0)
		pointer.Parent = Workspace
	end
	if #arrows == 0 then
		return
	end
	if now >= (st.lookAt or 0) then
		st.lookAt = now + 0.12
		st.to, st.far = Guide.next(me, g)
	end
	local to = st.to
	if not to or st.far < 14 then
		for _, a in arrows do
			a.Parent = nil
		end
		return
	end
	local x, y, z = Land.of(me)
	local I = Land.at(x, z)
	local dir = V(to.X - me.X, 0, to.Z - me.Z).Unit
	-- (on a stone there is room for one; on an island they run on ahead)
	local ground = if I and math.abs(y - I.y) < 60 then Land.ORIGIN.Y + I.y else nil
	local turn = CFrame.lookAt(Vector3.zero, dir)
	for k, a in arrows do
		local d = (k - 1) * GAP + 8 + (now * 7) % GAP
		local at = V(me.X, 0, me.Z) + dir * d
		local ax, _, az = Land.of(at)
		local show = d < st.far - 3 and (ground ~= nil and Land.at(ax, az) == I)
		if not ground and k == 1 and to then
			at = V(me.X, 0, me.Z) + dir * 5
			show = true
		end
		if show then
			local lift = if ground then ground + 0.5 else me.Y - 3 + 0.6
			if not ground then
				local R, n = onRoad(x, y, z)
				lift = if R then Land.ORIGIN.Y + Land.steps(R)[n].Y + 0.6 else lift
				if not R then
					show = false
				end
			end
			local s = if k == 1 then 0.75 else 1
			a.Size = a:GetAttribute("Full") * s
			a.CFrame = CFrame.new(at.X, lift, at.Z) * turn
			-- (they come up out of the ground at your feet and fade far ahead)
			local clear = math.clamp((d - MOST * GAP * 0.62) / (MOST * GAP * 0.45), 0.05, 1)
			-- (nor right under the camera, where a thin line fills half the picture: whoever looks back has them behind)
			local gap = (eye - V(at.X, lift, at.Z)).Magnitude
			a.Transparency = math.max(clear, math.clamp((26 - gap) / 9, 0, 1))
			show = show and gap > 17
		end
		a.Parent = if show then Workspace else nil
	end
end
function Guide.stop()
	hide()
	for _, a in arrows do
		a:Destroy()
	end
	for _, b in beam or {} do
		b:Destroy()
	end
	table.clear(arrows)
	if pointer then
		pointer:Destroy()
		pointer = nil
	end
	if thing then
		thing:Destroy()
		thing = nil
	end
	beam = nil
	table.clear(st)
	local Line = client("SteppeHud")
	if Line then
		Line.goal(nil)
		Line.hide()
		Line.use(nil)
	end
end

return Guide
