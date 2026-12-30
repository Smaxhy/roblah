--[[
	THE SKY WHALE, SEEN (BitLeveling, client). Tidehome swims round the ring for ever; where it is comes from the clock
	(Hunter/SkyPath), so every screen has it in the same place. This lays its body there each picture, moves its fins, its
	jaw and its tail, and keeps whoever rides standing on its deck.

		Whale.step(now, dt, eye)
		Whale.stop()
		Whale.now() -> CFrame (the world's), phase
		Whale.held = clock?          a film shows it at another moment
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Hunter = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
local Land = require(Hunter:WaitForChild("SkyLand")) :: any
local Path = require(Hunter:WaitForChild("SkyPath")) :: any
local Whale: any = {}
local V, A = Vector3.new, CFrame.Angles
local sin = math.sin

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function sound(name: string, at: any, o: any)
	pcall(function()
		client("WorldSfx").play(name, at, o)
	end)
end
local g: any = nil

function Whale.clock(): number
	local early = 0
	local f = ReplicatedStorage:FindFirstChild("BitLevelingCity")
	if f then
		early = tonumber(f:GetAttribute("WhaleEarly")) or 0
	end
	return Whale.held or Path.clock(Workspace:GetServerTimeNow(), early) -- (held: the first visit's film has it, client/SkyFilm)
end
function Whale.ready(): boolean
	return g ~= nil and g.folder ~= nil
end
function Whale.now(): (CFrame, any)
	local cf, ph = Path.at(Whale.clock())
	return cf + Land.ORIGIN, ph
end

local function build()
	g = { list = {}, t = 0, fold = 0 }
	local G = g
	task.spawn(function()
		local ok, err = pcall(function()
			local World = client("SkyWorld")
			local list = World.kit("tidehome")
			if g ~= G or not list or #list == 0 then
				return
			end
			local folder = Instance.new("Folder")
			folder.Name = "Tidehome"
			local by: { [string]: any } = {}
			local left = table.clone(list)
			-- (a joint after the one it hangs on)
			while #left > 0 do
				local n = #left
				for i = #left, 1, -1 do
					local q = left[i]
					if not q.up or by[q.up] then
						local row = { n = q.n, up = q.up and by[q.up], at = q.at, off = if q.up then q.at - by[q.up].at else q.at, parts = {} }
						for _, k in { "body", "light" } do
							if q[k] then
								local p = q[k]:Clone()
								p.Name = q.n
								p.Parent = folder
								table.insert(row.parts, { p = p, mid = CFrame.new(p:GetAttribute("Mid") or Vector3.zero) })
							end
						end
						by[q.n] = row
						table.insert(G.list, row)
						table.remove(left, i)
					end
				end
				if #left == n then
					break
				end
			end
			if g ~= G then
				folder:Destroy()
				return
			end
			G.folder = folder
			folder.Parent = Workspace
		end)
		if not ok then
			warn("[Sky] " .. tostring(err))
		end
	end)
end
-- how each joint is turned
local function pose(n: string, t: number, go: number, fold: number): CFrame
	local beat = t * (0.9 + 0.5 * go)
	if n == "FinL" or n == "FinR" then
		local side = if n == "FinL" then 1 else -1
		-- (at a wharf it lays them along itself)
		return A(sin(beat - 0.6) * 0.1 * go, 0, side * (sin(beat) * (0.16 + 0.22 * go) * (1 - fold) + 1.0 * fold))
	elseif n == "Tail1" then
		return A(sin(beat - 0.9) * (0.05 + 0.09 * go), sin(t * 0.31) * 0.05, 0)
	elseif n == "Tail2" then
		return A(sin(beat - 1.6) * (0.07 + 0.13 * go), sin(t * 0.31 - 0.6) * 0.06, 0)
	elseif n == "FlukeL" or n == "FlukeR" then
		return A(sin(beat - 2.2) * 0.12, 0, (if n == "FlukeL" then 1 else -1) * sin(beat - 2.4) * 0.16)
	elseif n == "Head" then
		return A(sin(beat + 0.7) * 0.035 * (0.5 + go), sin(t * 0.23) * 0.05, 0)
	elseif n == "Jaw" then
		return A(-(0.03 + 0.03 * sin(t * 0.7)) - 0.16 * math.clamp(sin(t * 0.21) * 6 - 5, 0, 1), 0, 0)
	end
	return CFrame.identity
end

function Whale.step(now: number, dt: number, eye: Vector3)
	if not g then
		build()
	end
	local G = g
	local cf, ph = Whale.now()
	-- whoever rides stands where the server gave them a place, also between two of its words
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		local seat = ch and tonumber(ch:GetAttribute("OnWhale"))
		local q = seat and Path.SEATS[seat]
		local root = q and ch:FindFirstChild("HumanoidRootPart")
		if root and root.Anchored then
			root.CFrame = cf * CFrame.new(q[1], q[2] + 3, q[3])
		end
	end
	if not G.folder then
		return
	end
	G.t += dt
	local far = (cf.Position - eye).Magnitude
	G.fold += ((if ph.dock or (ph.left < 4) then 1 else 0) - G.fold) * (1 - math.exp(-dt * 1.2))
	-- (far away it need not move every picture)
	G.skip = (G.skip or 0) + 1
	if far > 900 and G.skip % 2 == 1 then
		return
	end
	local go = ph.go or 0
	for _, row in G.list do
		row.cf = (if row.up then row.up.cf else cf) * CFrame.new(row.off) * pose(row.n, G.t, go, G.fold)
		for _, q in row.parts do
			q.p.CFrame = row.cf * q.mid
		end
	end
	-- it sings as it comes in
	local key = if ph.dock then "in" .. ph.leg elseif ph.left < 9 then "near" .. ph.leg else nil
	if key and key ~= G.key and far < 900 then
		sound("aquatic.whale", G.list[1].parts[1].p, { volume = if ph.dock then 1.1 else 2, pitch = if ph.dock then 0.72 else 0.6, range = 900 })
		if ph.dock then
			sound("wind.burst", G.list[1].parts[1].p, { volume = 0.8, pitch = 0.6 })
		end
	end
	G.key = key or G.key
end
function Whale.stop()
	if g then
		if g.folder then
			g.folder:Destroy()
		end
		g = nil
	end
end
local _ = V
return Whale
