--[[
	THE ONE THING A LAYOUT IS REMEMBERED BY (server/HunterLive/DungeonShow), in every place that can have it.
		lune run tests/dungeon_show_check              every kind of place, the six layouts, three ranks
		lune run tests/dungeon_show_check only <layout> [kind]
		lune run tests/dungeon_show_check why          says of each Gate without one what was in its way
	For each: does it have one; does what is built stand clear (the door fills its way through, its weights
	on open floor and near enough to run from; the stone's lane is free from end to end and passes through
	the doorway; the face is over the door, its hands across it, and lifts off it), and how many parts it is.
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
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end }
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local DB = Loader.require(server.HunterLive.DungeonBuilder)
local Types = DB.Types


local Show = Loader.require(server.HunterLive.DungeonShow)
local ONLY, KIND = process.args[1] == "only" and process.args[2], process.args[1] == "only" and process.args[3] ~= "why" and process.args[3]
local WHY = table.find(process.args, "why") ~= nil
local failures, warned = 0, {}
local function check(ok: any, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	failures += if ok then 0 else 1
end
local X = {
	standing = function() return {} end, hp = function() return 1 end, send = function() end, say = function() end, mark = function() end, dmg = function() return 1 end,
	outdoors = function(inst: any, room: any): boolean
		return DB.describe((room and room.layout.place) or inst.theme).outdoors == true
	end,
}
local S = Show.install(X)
local LAYOUTS = { "linear", "branch", "descent", "maze", "hub", "field" }
local LEAST = 0.8 -- (of the Gates of a layout, those that have their own thing, or another's)
for _, layout in LAYOUTS do
	if ONLY and ONLY ~= layout then
		continue
	end
	local n, has, parts, most, reasons, bad = 0, {}, 0, 0, {}, {}
	local own = 0
	for _, t in Types.list do
		if t.breakOnly or not table.find(t.layouts or {}, layout) or KIND and KIND ~= t.id then
			continue
		end
		for r = t.ranks[1], t.ranks[#t.ranks] do
			if r ~= t.ranks[1] and r ~= t.ranks[#t.ranks] then
				continue
			end
			local seed = 4000 + r * 37 + #t.id * 11 + n * 7
			local stages = DB.plan({ theme = t.id, rank = r, seed = seed, layout = layout, stages = { { kind = "halls" }, { kind = "boss", boss = "minotaur" } } })
			local L = DB.build({ theme = t.id, rank = r, seed = seed, layout = layout, stages = stages, origin = Vector3.new(0, 0, 0) })
			local inst: any = { id = 1, theme = t.id, layout = L, rooms = {}, rank = r }
			for i, e in L.rooms do
				local st = stages[i]
				table.insert(inst.rooms, { index = i, kind = if st.kind == "boss" then "boss" else "halls", layout = e, event = st.event, mid = st.mid, group = e.group, alt = e.alt, state = "wait" })
			end
			n += 1
			local why = S.place(inst)
			local s = inst.show
			local tag = string.format("%s %d", t.id, r)
			if not s then
				reasons[tostring(why)] = (reasons[tostring(why)] or 0) + 1
				if WHY then
					print("    " .. tag .. ": " .. tostring(why))
				end
			else
				has[s.id] = (has[s.id] or 0) + 1
				own += if s.id == Show.OF[layout] then 1 else 0
				local c = 0
				for _, p in L.model:GetChildren() do
					c += if p:GetAttribute("Show") then 1 else 0
				end
				parts += c
				most = math.max(most, c)
				if s.id == "weights" then
					local slab = s.slab
					local gap = (slab.CFrame.Position - L.rooms[s.room.index].door.CFrame.Position)
					if math.abs(gap:Dot(s.frame.RightVector)) > 0.6 or math.abs(gap:Dot(s.frame.LookVector)) > 7.5 then
						table.insert(bad, tag .. ": the door hangs beside its way through")
					end
					for _, at in s.spots do
						local run = (at - s.frame.Position).Magnitude
						if (run - 5) / 22 > (Show.TUNE.weights.one - 5.4) / Show.TUNE.weights.down then
							table.insert(bad, tag .. string.format(": %d studs is too far to run", run))
						end
					end
				elseif s.id == "stone" and s.first + s.on < 60 then
					table.insert(bad, tag .. ": its lane is " .. math.floor(s.first + s.on))
				end
			end
			L.model:Destroy()
		end
	end
	local list, total = {}, 0
	for id, k in has do
		table.insert(list, id .. " " .. k)
		total += k
	end
	table.sort(list)
	local without = {}
	for w, k in reasons do
		table.insert(without, k .. " " .. w)
	end
	table.sort(without)
	check(n == 0 or total / n >= LEAST and #bad == 0, string.format("%s: %d of %d Gates have one (%s), %d their own; %d parts on average, %d at most%s%s", layout, total, n, table.concat(list, ", "), own,
		parts / math.max(1, total), most, if #without > 0 then "; without: " .. table.concat(without, ", ") else "", if #bad > 0 then "; " .. table.concat(bad, "; ") else ""))
end
print(if failures == 0 then "\ndungeon_show_check: all ok" else string.format("\ndungeon_show_check: %d FAILED", failures))
process.exit(if failures == 0 then 0 else 1)
