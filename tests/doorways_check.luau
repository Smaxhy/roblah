--[[
	THE WAY INTO EVERY HALL IS FREE (server/HunterLive/DungeonBuilder and all that dresses its rooms).
		lune run tests/doorways_check                every layout in every kind of place that has it: its first or its last rank
		lune run tests/doorways_check <layout> [all] only that one; all: at both ranks
		lune run tests/doorways_check part 1 4       a quarter of them, for a busy machine
	A tower's ramp comes in near the corner of a hall. The arena's cut-off corners stood just there: behind every tower's
	door to the boss was a wall, with a foot of air beside it. Here a Hunter walks straight on through each way in and
	each way out, seven studs wide and sixteen deep: nothing solid may stand in it.
	Left out: whatever opens (the attribute "Door"), and an arena's rounds, which are fought on one floor: nobody walks
	from one to the next.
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

local PART, OF = 1, 1
if process.args[1] == "part" then
	PART, OF = tonumber(process.args[2]) or 1, tonumber(process.args[3]) or 4
end
local ONLY, BOTH = if process.args[1] ~= "part" then process.args[1] else nil, process.args[2] == "all"
local ways, bad, turn = 0, 0, 0
for _, layout in DB.LAYOUT_KINDS do
	if ONLY and ONLY ~= layout then
		continue
	end
	local had, blocked = 0, 0
	for _, t in Types.list do
		if t.breakOnly or not table.find(t.layouts or {}, layout) then
			continue
		end
		turn += 1
		if turn % OF ~= PART % OF then
			continue
		end
		local first, last = t.ranks[1], t.ranks[#t.ranks]
		for _, r in if first == last then { first } elseif BOTH then { first, last } elseif turn % 2 == 0 then { first } else { last } do
			local inst = gate(t.id, layout, r, 977 + r * 13 + #t.id)
			local solid = {}
			for _, d in inst.layout.model:GetDescendants() do
				if d:IsA("BasePart") and d.CanCollide and d:GetAttribute("Floor") ~= true and d:GetAttribute("Door") ~= true then
					local size, cf = d.Size, d.CFrame
					table.insert(solid, { p = d, cf = cf, at = cf.Position, size = size, half = size / 2, far = size.Magnitude / 2 + 13 })
				end
			end
			for i, room in inst.rooms do
				local L = room.layout
				if L.arena then
					continue
				end
				for _, w in { { "in", L.nearCF, i > 1 }, { "out", L.exitCF, i < #inst.rooms } } do
					local cf = w[2] :: any
					if not w[3] or not cf or math.abs(cf.LookVector.Y) > 0.5 then
						continue -- (the first is the Gate's own; a hatch goes down)
					end
					had += 1
					local what, pts = {}, {}
					for z = 0, 16, 2 do
						for x = -3, 3, 3 do
							local pt = cf * Vector3.new(x, 0, z)
							table.insert(pts, Vector3.new(pt.X, L.floorY + 3.5, pt.Z))
						end
					end
					local mid = pts[14] -- (the middle of them)
					for _, q in solid do
						if (q.at - mid).Magnitude > q.far then
							continue
						end
						for _, pt in pts do
							local o = q.cf:PointToObjectSpace(pt)
							-- (a ramp is a slope that rises toward its +Z: over it there is air, and its foot is walked on)
							local top = if q.p:IsA("WedgePart") then q.half.Y * (o.Z / q.half.Z) else q.half.Y
							if math.abs(o.X) < q.half.X and o.Y > -q.half.Y and o.Y < top and math.abs(o.Z) < q.half.Z then
								local deep = (cf:PointToObjectSpace(pt)).Z
								table.insert(what, string.format("%s %.0fx%.0fx%.0f, %.0f in", q.p.Name, q.size.X, q.size.Y, q.size.Z, deep))
								break
							end
						end
					end
					if #what > 0 then
						blocked += 1
						print(string.format("        %s %s %s, hall %d of %d%s, the way %s: %s", layout, t.id, RANKS[r] or r, i, #inst.rooms, if room.kind == "boss" then " (boss)" elseif room.event then " (" .. tostring(room.event) .. ")" else "", w[1], table.concat(what, "; ")))
					end
				end
			end
			inst.layout.model:Destroy()
		end
	end
	ways += had
	bad += blocked
	print(string.format("  %s  %s: %d of %d ways free", if blocked == 0 then "ok  " else "FAIL", layout, had - blocked, had))
end
print(if bad == 0 then string.format("\ndoorways_check: all ok (%d ways)", ways) else string.format("\ndoorways_check: %d FAILED", bad))
process.exit(if bad == 0 then 0 else 1)
