local roblox = require("@lune/roblox")
local Loader = require("./loader")
local I, V3 = roblox.Instance, roblox.Vector3
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, UDim = roblox.UDim, UDim2 = roblox.UDim2,
	Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = require("./cframe"), Color3 = roblox.Color3, Enum = roblox.Enum,
	warn = print, game = { GetService = function() return {} end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Land = Loader.require(server.HunterLive.IslandLand)
for _, m in { "SaltwindIsland", "Jeju" } do
	local M = Loader.require(server.HunterLive[m]); M.east = 1500
	local t = os.clock(); local lw, ll = 0, os.clock(); local land = M.land(function() local c = os.clock(); lw = math.max(lw, c - ll); ll = os.clock() end); print("land worst", lw * 1000); local t1 = os.clock()
	local root = I.new("Model")
	local last, worst, n = t1, 0, 0
	local B = Land.builder(root, V3.zero, function() local c = os.clock(); if c - last > 0.0025 then print("   slow", (c - last) * 1000, #root:GetDescendants(), root:GetDescendants()[#root:GetDescendants()].Name) end worst = math.max(worst, c - last); last = os.clock(); n += 1 end)
	M.build(B)
	local t2 = os.clock()
	print(m, "land", (t1 - t) * 1000, "build", (t2 - t1) * 1000, "worst slice", worst * 1000, "slices", n)
	local L = 0
	for _, p in land.paths do local l = 0; for i = 1, #p.nodes - 1 do local a, b = p.nodes[i], p.nodes[i + 1]; l += math.sqrt((a[1]-b[1])^2 + (a[3]-b[3])^2) end; L += l; print("   ", p.id, p.w, math.floor(l), p.cave, p.bridge) end
	print("total path", L)
end
