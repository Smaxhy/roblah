--[[
	THE WAY INTO EVERY HALL IS FREE (server/HunterLive/DungeonBuilder and all that dresses its rooms).
		lune run tests/doorways_check [layout]       every layout in every kind of place that has it, its first and last rank
	A tower's ramp comes in near the corner of a hall. The arena's cut-off corners stood just there: behind every tower's
	door to the boss was a wall, with a foot of air beside it. Here a Hunter walks straight on through each way in and
	each way out, seven studs wide and sixteen deep: nothing solid may stand in it but its own door.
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
	TweenInfo = { new = function() return {} end }, -- (what is tweened is there at once)
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end }
		end
		if name == "TweenService" then
			return { Create = function(_, p: any, _info: any, props: any)
				return { Play = function()
					for k, v in props do
						p[k] = v
					end
				end }
			end }
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local DB = Loader.require(server.HunterLive.DungeonBuilder)
local Types = DB.Types
local RANKS = { "E", "D", "C", "B", "A", "S" }

-- a Gate of a kind, a layout and a rank, as the city's would be laid out
local function gate(id: string, layout: string, r: number, seed: number): any
	local stages = DB.plan({ theme = id, rank = r, seed = seed, layout = layout, stages = { { kind = "halls" }, { kind = "boss", boss = "minotaur" } } })
	local L = DB.build({ theme = id, rank = r, seed = seed, layout = layout, stages = stages, origin = Vector3.new(0, 0, 0) })
	local inst: any = { id = 1, theme = id, layout = L, rooms = {}, rank = r }
	for i, e in L.rooms do
		local st = stages[i]
		table.insert(inst.rooms, { index = i, kind = if st.kind == "boss" then "boss" else "halls", layout = e, event = st.event, mid = st.mid, group = e.group, alt = e.alt, state = "wait" })
	end
	return inst
end

local ONLY = process.args[1]
local ways, bad = 0, {}
for _, layout in DB.LAYOUT_KINDS do
	if ONLY and ONLY ~= layout then
		continue
	end
	local had, blocked = 0, 0
	for _, t in Types.list do
		if t.breakOnly or not table.find(t.layouts or {}, layout) then
			continue
		end
		local first, last = t.ranks[1], t.ranks[#t.ranks]
		for _, r in if first == last then { first } else { first, last } do
			local inst = gate(t.id, layout, r, 977 + r * 13 + #t.id)
			local solid = {}
			for _, d in inst.layout.model:GetDescendants() do
				if d:IsA("BasePart") and d.CanCollide and d:GetAttribute("Floor") ~= true then
					table.insert(solid, d)
				end
			end
			for i, room in inst.rooms do
				local L = room.layout
				for _, w in { { "in", L.nearCF, i > 1 }, { "out", L.exitCF, i < #inst.rooms } } do
					local cf = w[2] :: any
					if not w[3] or not cf or math.abs(cf.LookVector.Y) > 0.5 then
						continue -- (the first is the Gate's own; a hatch goes down)
					end
					had += 1
					local what = {}
					for _, p in solid do
						if p == L.door or L.doors and table.find(L.doors, p) then
							continue
						end
						local half, hit = p.Size / 2, 0
						for z = 0, 16, 2 do
							for x = -3, 3, 3 do
								local pt = cf * Vector3.new(x, 0, z)
								local q = p.CFrame:PointToObjectSpace(Vector3.new(pt.X, L.floorY + 3.5, pt.Z))
								if math.abs(q.X) < half.X and math.abs(q.Y) < half.Y and math.abs(q.Z) < half.Z then
									hit += 1
								end
							end
						end
						if hit > 0 then
							table.insert(what, string.format("%s %.0fx%.0fx%.0f", p.Name, p.Size.X, p.Size.Y, p.Size.Z))
						end
					end
					if #what > 0 then
						blocked += 1
						table.insert(bad, string.format("%s %s %s, hall %d of %d, the way %s: %s", layout, t.id, RANKS[r] or r, i, #inst.rooms, w[1], table.concat(what, ", ")))
					end
				end
			end
			inst.layout.model:Destroy()
		end
	end
	ways += had
	print(string.format("  %s  %s: %d of %d ways free", if blocked == 0 then "ok  " else "FAIL", layout, had - blocked, had))
end
for _, line in bad do
	print("        " .. line)
end
print(if #bad == 0 then string.format("\ndoorways_check: all ok (%d ways)", ways) else string.format("\ndoorways_check: %d FAILED", #bad))
process.exit(if #bad == 0 then 0 else 1)
