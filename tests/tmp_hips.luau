local Loader = require("./loader")
local roblox = require("@lune/roblox")
Loader.globals = { Instance = roblox.Instance, Vector3 = roblox.Vector3, CFrame = require("./cframe"), Color3 = roblox.Color3, Enum = roblox.Enum, UDim2 = roblox.UDim2, UDim=roblox.UDim, Vector2=roblox.Vector2, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, PhysicalProperties = roblox.PhysicalProperties, Font = roblox.Font, warn = print, Random = { new = function() return { NextNumber = function(_, a, b) return ((a or 0) + (b or 1)) / 2 end, NextInteger = function(_, a) return a end } end }, task = { spawn = function(f, ...) f(...) end, delay = function() end, defer = function() end, wait = function() return 0 end } }
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals.game = { GetService = function(_, n) if n == "ReplicatedStorage" then return { WaitForChild = function() return shared end, FindFirstChild = function() return shared end } end return {} end }
local M = Loader.require(shared.Hunter.Monsters)
local small, rows = 0, {}
for _, id in M.ORDER do
	local ok, m = pcall(M.build, id)
	if ok and m and m.PrimaryPart then
		local h = m:FindFirstChildOfClass("Humanoid")
		local d = M.DEFS[id]
		local r = m.PrimaryPart.Size
		table.insert(rows, { id, d.role, d.beh, r.Y, h.HipHeight, d.size })
	end
end
table.sort(rows, function(a, b) return a[5] < b[5] end)
local n = 0
for i, r in rows do
	if r[5] < 1 then n += 1 end
	if i % 9 == 1 then print(string.format("%-26s %-8s %-8s root %5.2f hip %5.2f size %.2f", r[1], tostring(r[2]), tostring(r[3]), r[4], r[5], r[6])) end
end
print(#rows, "with a hip under 1:", n)
