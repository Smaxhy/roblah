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
local theme = process.args[1] or "cavern"
for _, kind in DB.LAYOUT_KINDS do
	for _, rank in { 1, 4, 6 } do
		local plan = DB.plan({ rank = rank, kind = "raid", seed = 11 + rank, theme = theme, layout = kind, stages = { { kind = "halls", boss = "halls_c" }, { kind = "boss", boss = "orc_warlord" } } })
		local ok, layout = pcall(DB.build, { theme = theme, rank = rank, seed = 5, origin = Vector3.new(0, -900, 0), parent = I.new("Folder"), stages = plan })
		if not ok then
			print(string.format("%-9s %d FAIL %s", kind, rank, tostring(layout)))
		else
			local kinds = {}
			for _, st in plan do
				table.insert(kinds, (st.shape or st.kind) .. (if st.event then "/" .. st.event else "") .. (if st.mid then "*" else "") .. (if st.branch then "<>" else ""))
			end
			print(string.format("%-9s %d %-8s %5d parts / budget %5d  %d rooms: %s", kind, rank, layout.kind, layout.parts, DB.budget(plan, rank), #layout.rooms, table.concat(kinds, " ")))
		end
	end
end
