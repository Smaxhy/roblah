--!optimize 2
--[[
	SPLINTERS (BitLeveling, client): what a crystal breaks into. Real pieces of it (Hunter/ChestLooks' "shard1":
	our own mesh, or its plain points where a place builds no meshes): they burst out, fall, hop once off the
	floor and are gone. A monster's mana, a crystal picked up, a vein that was mined.

		Shards.burst(pos, color, count, k?, floorY?)     k: how big. floorY: where they land (else by `pos`)
		Shards.step(dt)                                  a frame (it starts by itself)
		Shards.count()                                   how many fly now

	They are kept and used again, never more than MAX at once.
]]
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Looks = require((ReplicatedStorage :: any):WaitForChild("LifeSim").Hunter.ChestLooks) :: any

local Shards = {}
Shards.MAX = 60
Shards.FALL = 26 -- studs a second, a second

local V3 = Vector3.new
local WHITE = Color3.new(1, 1, 1)
local AWAY = CFrame.new(0, -500, 0)
local live: { any } = {}
local kept: { any } = {} -- { list, size, real }
local home: Instance? = nil
local running = false

local function folder(): Instance
	if not home or home.Parent == nil then
		local f = Instance.new("Folder")
		f.Name = "Shards"
		f.Parent = Workspace
		home = f
		table.clear(kept)
	end
	return home :: Instance
end
-- one splinter, as big as it is made (its size is set by the burst)
local function piece(): any
	local real = Looks.pieces("shard1")
	for i = #kept, 1, -1 do
		local s = kept[i]
		if s.real == (real ~= nil) then
			return table.remove(kept, i)
		end
		-- (its mesh is made now: the plain ones aren't wanted any more)
		for _, e in s.list do
			e.part:Destroy()
		end
		table.remove(kept, i)
	end
	local list = {}
	if real then
		for _, r in real do
			table.insert(list, { part = r.part:Clone(), cf = r.cf, size = r.part.Size })
		end
	else
		Looks.arm("shard1")
		for _, r in Looks.solids("shard1", {}) do
			table.insert(list, { part = r.part, cf = r.cf, size = r.part.Size })
		end
	end
	for _, e in list do
		local p = e.part
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Glass
		p.Parent = folder()
	end
	return { list = list, real = real ~= nil }
end
local function put(s: any, cf: CFrame, k: number)
	for _, e in s.list do
		e.part.CFrame = cf * CFrame.new(e.cf.Position * k) * e.cf.Rotation
		if s.at ~= k then
			e.part.Size = e.size * k
		end
	end
	s.at = k
end

function Shards.burst(pos: Vector3, color: Color3, count: number, k: number?, floorY: number?)
	local size = k or 1
	for i = 1, math.min(count, Shards.MAX - #live) do
		local s = piece()
		local tone = i % 3
		for _, e in s.list do
			e.part.Color = if tone == 0 then color:Lerp(WHITE, 0.5) elseif tone == 1 then color else color:Lerp(Color3.new(0, 0, 0), 0.3)
			e.part.Transparency = if tone == 1 then 0.2 else 0.05
		end
		local a = (i + math.random()) / count * math.pi * 2
		local out = 3 + math.random() * 5
		local b = {
			s = s, k = size * (0.34 + math.random() * 0.4), at = pos, floor = floorY or pos.Y - 3,
			v = V3(math.cos(a) * out, 6 + math.random() * 7, math.sin(a) * out) * math.sqrt(size),
			turn = CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6),
			spin = V3(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 18, t = 0, life = 0.75 + math.random() * 0.45,
		}
		table.insert(live, b)
		put(s, CFrame.new(pos) * b.turn, b.k)
	end
	if not running then
		running = true
		RunService.Heartbeat:Connect(Shards.step)
	end
end
function Shards.step(dt: number)
	for i = #live, 1, -1 do
		local b = live[i]
		b.t += dt
		if b.t >= b.life or b.s.list[1].part.Parent == nil then
			put(b.s, AWAY, b.k)
			table.insert(kept, b.s)
			table.remove(live, i)
			continue
		end
		b.v -= V3(0, Shards.FALL * dt, 0)
		b.at += b.v * dt
		if b.at.Y < b.floor + 0.1 and b.v.Y < 0 then
			b.at = V3(b.at.X, b.floor + 0.1, b.at.Z)
			b.v = V3(b.v.X * 0.45, -b.v.Y * 0.34, b.v.Z * 0.45)
			b.spin *= 0.4
		end
		b.turn *= CFrame.Angles(b.spin.X * dt, b.spin.Y * dt, b.spin.Z * dt)
		-- (it shrinks away at its end)
		local last = math.clamp((b.life - b.t) / 0.25, 0, 1)
		put(b.s, CFrame.new(b.at) * b.turn, b.k * math.max(0.05, math.floor(last * 8) / 8))
	end
end
function Shards.count(): number
	return #live
end

return Shards
