--[[
	WHAT A BIG BODY STANDS ON (BitLeveling, server). A boss's root is as big as the body you see (Hunter/FoeBody: that
	is where it is hit), and it was also what bumped into walls: a queen of ants is 13 wide and 41 long, and turning
	in a doorway or between two pillars she caught on both. So a wide one's root bumps into nothing any more, and an
	upright round post under its middle does it instead (as Hunter/Steady does for a Hunter's own body): it turns on
	the spot, goes where a way is, and leaves you a way past. The hit area stays the whole body.

		Footing.fit(m)         after it is made, scaled or given another body. Measured, never by name
		Footing.arm(m)         and once it is what it will be: its own blow comes from its edge, not from its middle
		Footing.slip(list)     each step: who has stood against a post for a moment gets through it (never shut in a corner)
		Footing.keep(m, pos)   where it may go: far enough off the walls that nobody is shut in a corner behind it
		m.footing = { part, r } or nil (a body narrow enough as it is)
]]
local Footing = {}
-- (from: the widest side a body may have and still walk as it is. The post: so much of its narrow side, least and
-- most, how high. past: how far a blow goes beyond the front of the body. free: what stays open between the post and a wall. slip: how long you are
-- held up by one)
Footing.TUNE = { from = 7, share = 0.66, least = 3, most = 11, high = 12, past = 4, free = 4.5, slip = 0.8 }

local holder: Instance? = nil
-- (what the checks put in their place)
local clockOf: () -> number = os.clock
local playersOf: () -> { any } = function()
	return game:GetService("Players"):GetPlayers()
end
function Footing.test(o: any)
	clockOf, playersOf = o.now, o.players
end
local function folder(): Instance
	if not holder or not holder.Parent then
		local f = Instance.new("Folder")
		f.Name = "MonsterFootings"
		f.Parent = workspace
		holder = f
	end
	return holder :: Instance
end

local function clear(m: any)
	local F = m.footing
	if F then
		m.footing = nil
		F.part:Destroy()
	end
end

function Footing.fit(m: any): any?
	local root = m.model and m.model.PrimaryPart
	if not root then
		return nil
	end
	local T, s = Footing.TUNE, root.Size
	if math.max(s.X, s.Z) <= T.from then
		if m.footing then
			clear(m)
			root.CanCollide = true
		end
		return nil
	end
	local wide = math.clamp(math.min(s.X, s.Z) * T.share, T.least, T.most)
	local high = math.clamp(s.Y, 4, T.high)
	local F = m.footing
	if F and F.part.Parent and math.abs(F.r * 2 - wide) < 0.05 and math.abs(F.high - high) < 0.05 and math.abs(F.of - s.Y) < 0.05 then
		return F
	end
	clear(m)
	local ok, err = pcall(function()
		local p = Instance.new("Part")
		p.Name = "Footing"
		p.Shape = Enum.PartType.Cylinder -- (it lies along its X: stood on end)
		p.Size = Vector3.new(high, wide, wide)
		p.Transparency, p.CastShadow = 1, false
		p.CanTouch, p.CanQuery, p.Massless = false, false, true
		p.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 0, 100, 1) -- (slides along what it touches)
		p.CFrame = root.CFrame * CFrame.new(0, (high - s.Y) / 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
		local w = Instance.new("Weld")
		w.Part0, w.Part1 = root, p
		w.C0 = CFrame.new(0, (high - s.Y) / 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
		w.Parent = p
		p.CanCollide = true
		-- (beside the monsters, not in the model: whatever fades, dresses or measures a body goes through its parts)
		p.Parent = folder()
		m.footing = { part = p, r = wide / 2, high = high, of = s.Y }
		root.CanCollide = false
	end)
	if not ok then
		root.CanCollide = true
		warn("[Footing] " .. tostring(err))
		return nil
	end
	if not m.footed then
		m.footed = true
		-- (it gets another body, or grows: measured again. It goes: its post too)
		pcall(function()
			root:GetPropertyChangedSignal("Size"):Connect(function()
				if m.model and m.model.Parent then
					Footing.fit(m)
				end
			end)
			root.Destroying:Connect(function()
				clear(m)
			end)
		end)
	end
	return m.footing
end

-- (a blow was measured from its middle: with a body this big a boss stood against you and never swung)
function Footing.arm(m: any)
	Footing.fit(m)
	local root = m.model and m.model.PrimaryPart
	if root and m.def then
		m.def.reach = math.max(m.def.reach or 6, root.Size.Z / 2 + Footing.TUNE.past)
	end
end

-- (its post may stand in the mouth of a nook you ran into: a Hunter it has held up for a moment walks past it)
function Footing.slip(monsters: { any })
	local now, near = clockOf(), nil
	for _, m in monsters do
		local F = m.footing
		local root = F and m.model and m.model.PrimaryPart
		if not root then
			continue
		end
		if not near then
			near = {}
			for _, p in playersOf() do
				local ch = p.Character
				local r = ch and ch:FindFirstChild("HumanoidRootPart")
				if r then
					table.insert(near, { ch, r.Position })
				end
			end
		end
		F.held = F.held or {}
		local at = root.Position
		for _, q in near do
			local ch, d = q[1], Vector3.new(q[2].X - at.X, 0, q[2].Z - at.Z).Magnitude
			local h = F.held[ch]
			if d < F.r + 2.4 then
				h = h or { since = now }
				F.held[ch] = h
				local box = not h.free and now - h.since >= Footing.TUNE.slip and (ch:FindFirstChild("Solid") or ch:FindFirstChild("Torso"))
				if box then
					local free = Instance.new("NoCollisionConstraint")
					free.Part0, free.Part1 = F.part, box
					free.Parent = F.part
					h.free = free
				end
			elseif h and d > F.r + 4 then
				if h.free then
					h.free:Destroy()
				end
				F.held[ch] = nil
			end
		end
	end
end

function Footing.keep(m: any, pos: Vector3): Vector3
	local F, L = m.footing, m.leash
	if not F or not L then
		return pos
	end
	local s = m.model.PrimaryPart and m.model.PrimaryPart.Size
	local off = math.max(F.r + Footing.TUNE.free, if s then math.min(s.X, s.Z) / 2 + 1 else 0)
	if s then
		-- (a long one's tail stays out of the wall too, as far as its own blow still gets into the corners)
		off = math.max(off, math.min(math.max(s.X, s.Z) / 2 + 0.5, ((m.def and m.def.reach or 0) + 2) / 1.42 + 1.4))
	end
	local hx, hz = math.max(4, L.size.X / 2 - off), math.max(4, L.size.Y / 2 - off)
	return Vector3.new(math.clamp(pos.X, L.center.X - hx, L.center.X + hx), pos.Y, math.clamp(pos.Z, L.center.Z - hz, L.center.Z + hz))
end

return Footing
