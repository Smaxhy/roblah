--[[
	WHAT LIES ON A DUNGEON'S FLOOR (server/HunterLive/DungeonBuilder: rug, runner, pool, layRugs):
	  1. a rug is never one bare sheet of color: a hem, its field and a pattern on it; at most five in a hall, none
	     half under another, none over a hole or through a wall
	  2. the colors are worn ones, in every kind of place that has cloth on its floor
	  3. a market's hall has something in its middle to walk round, and the way through stays open beside it
	run: lune run tests/dungeon_cloth_check [place]
]]
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local V3 = roblox.Vector3
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = roblox.Instance, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function(_, name)
		return if name == "ReplicatedStorage" then { WaitForChild = function() return shared end } else {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local DB = Loader.require(server.HunterLive.DungeonBuilder)
local only = process.args[1]
local failed = 0
local function check(ok: any, what: string, more: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or more == nil then "" else ": " .. tostring(more)))
	failed += if ok then 0 else 1
end
local function strength(c: any): number
	local mx, mn = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
	return if mx <= 0 then 0 else (mx - mn) / mx * mx
end

local halls, rugs, many, bare, laps, holes, loud = 0, 0, "", "", "", "", ""
local markets, middles, blocked = 0, 0, ""
for _, t in DB.Types.list do
	if t.breakOnly or not t.ranks or not t.ranks[1] or (only and t.id ~= only) then
		continue
	end
	local kind = t.id
	local rugged = kind == "market" or kind == "papergarden" or kind == "opera"
	for _, seed in if kind == "market" then { 1, 2, 3, 4, 5, 6, 7, 8 } elseif rugged then { 3, 7, 77 } else { 7 } do
		local rank = t.ranks[1]
		local stages = DB.plan({ theme = kind, kind = "raid", rank = rank, seed = seed, stages = { { kind = "halls" }, { kind = "boss", boss = "minotaur" } } })
		local built = DB.build({ theme = kind, rank = rank, seed = seed, stages = stages, origin = V3.new(0, 0, 0) })
		for i, e in built.rooms do
			local where = string.format(" %s/%d/%d", kind, seed, i)
			local laid = e.rugs or {}
			halls += 1
			rugs += #laid
			if #laid > 5 then
				many ..= where
			end
			local model = built.model:FindFirstChild("Room" .. i)
			local cloth = {}
			for _, d in if model then model:GetDescendants() else {} do
				if d:IsA("BasePart") and d.Name == "FloorMark" and d.Material.Name == "Fabric" then
					table.insert(cloth, d)
				end
			end
			for a, q in laid do
				-- (how much is on it: five sheets, one over the other, and never two at one height)
				local n, heights = 0, {}
				for _, d in cloth do
					local p = d.CFrame.Position
					if math.abs(p.X - q.at.X) < 6.6 and math.abs(p.Z - q.at.Z) < 6.6 then
						n += 1
						heights[math.floor(p.Y * 500 + 0.5)] = true
					end
				end
				local levels = 0
				for _ in heights do
					levels += 1
				end
				if n < 5 or levels < 3 then
					bare ..= where .. "(" .. n .. ")"
				end
				for b = a + 1, #laid do
					if (laid[b].at - q.at).Magnitude < q.reach + laid[b].reach - 0.01 then
						laps ..= where
					end
				end
				for _, h in e.pits or {} do
					if q.at.X > h.x0 - q.reach and q.at.X < h.x1 + q.reach and q.at.Z > h.z0 - q.reach and q.at.Z < h.z1 + q.reach then
						holes ..= where
					end
				end
			end
			for _, d in cloth do
				if math.min(d.Size.X, d.Size.Z) > 5 and d.Transparency < 0.5 and strength(d.Color) > 0.56 then
					loud ..= string.format("%s %.0fx%.0f %d,%d,%d", where, d.Size.X, d.Size.Z, d.Color.R * 255, d.Color.G * 255, d.Color.B * 255)
				end
			end
			if kind == "market" and stages[i].kind == "halls" and stages[i].event ~= "vault" and not e.wide then
				markets += 1
				local first = e.stands and e.stands[1]
				if first then
					local off = math.abs(first.at.X - e.center.X)
					middles += if math.abs(first.at.Z - e.center.Z) < e.size.Y * 0.22 and off < 34 then 1 else 0
					if off < 15 then
						blocked ..= where
					end
				end
			end
		end
		built.model:Destroy()
	end
end
print(string.format("%d rooms, %d rugs", halls, rugs))
check(many == "", "never more than five rugs in a room", many)
check(bare == "", "every rug has a hem and a pattern on it", bare)
check(laps == "", "none half under another", laps)
check(holes == "", "none over a hole", holes)
check(loud == "", "no broad cloth in a bare bright color", loud)
if only == nil or only == "market" then
	check(rugs > 20, "the market has its rugs", rugs)
	check(markets > 0 and middles >= markets * 0.8, string.format("%d of %d market halls have something in the middle to walk round", middles, markets))
	check(blocked == "", "and the way through stays open beside it", blocked)
end
print(if failed == 0 then "dungeon_cloth_check: ok" else "dungeon_cloth_check: " .. failed .. " FAILED")
process.exit(if failed == 0 then 0 else 1)
