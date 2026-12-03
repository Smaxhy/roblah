local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local Vector3 = roblox.Vector3
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function() return shared end }
		end
		return {}
	end },
	warn = print,
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local DB = Loader.require(server.HunterLive.DungeonBuilder)
local Types = DB.Types
local only = process.args[1]
local worst = {}
for _, t in Types.list do
	if t.breakOnly or (only and only ~= t.id) then
		continue
	end
	for _, kind in t.layouts do
		for _, rank in t.ranks do
			for _, red in { false, true } do
				local plan = DB.plan({ rank = rank, kind = if red then "red" else "raid", seed = 11 + rank, theme = t.id, layout = kind, stages = { { kind = "halls", boss = "halls_c" }, { kind = "boss", boss = "orc_warlord" } } })
				local ok, layout = pcall(DB.build, { theme = t.id, rank = rank, seed = 5, origin = Vector3.new(0, -900, 0), parent = I.new("Folder"), stages = plan })
				if not ok then
					print(string.format("%-10s %-9s %d FAIL %s", t.id, kind, rank, tostring(layout)))
				else
					local budget = DB.budget(plan, rank)
					local share = layout.parts / budget
					if layout.parts > budget then
						print(string.format("%-10s %-9s %d OVER %d / %d", t.id, kind, rank, layout.parts, budget))
					end
					local key = kind
					if not worst[key] or share > worst[key].share then
						worst[key] = { share = share, text = string.format("%s %s rank %d: %d parts of %d, %d lights", t.id, kind, rank, layout.parts, budget, layout.lights) }
					end
				end
			end
		end
	end
end
for k, w in worst do
	print(string.format("worst %-9s %s (%.0f%%)", k, w.text, w.share * 100))
end
