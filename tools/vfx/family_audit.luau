--[[
	THE FAMILY AUDIT (Hunter/Monsters): which kinds in a family look alike. Every kind is built on
	@lune/roblox instances; its shape is the set of what it is made of, with the colours and the
	kind's own size taken out (each part: its name, its shape, its size and place over the kind's
	size). Two kinds of one family are TOO ALIKE when they are made of the same pieces (one has
	nothing the other hasn't) and their shapes overlap almost wholly: a recolour, or the same body
	scaled. tests/unique_models_check holds the bestiary to none.
		lune run tools/vfx/family_audit.luau          the pairs too alike, and every family's closest
		lune run tools/vfx/family_audit.luau --all    every pair's overlap
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("../../tests/loader")
local I = roblox.Instance
local noop = function() end
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, NumberSequence = roblox.NumberSequence,
	NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	task = { delay = noop, spawn = noop, wait = function() return 0 end },
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function() return shared end, FindFirstChild = function() return nil end }
		end
		return {}
	end },
}
local Monsters = Loader.require(shared.Hunter.Monsters)
local Shape = require("./family_shape")

local all = table.find(process.args, "--all") ~= nil
local res = Shape.audit(Monsters)
print(string.format("THE FAMILY AUDIT: %d kinds in %d families, %d pairs compared", res.kinds, res.families, res.pairs))
print(string.format("  too alike (same pieces, shape overlap >= %.2f): %d", res.threshold, #res.alike))
for _, p in res.alike do
	print(string.format("    %-14s %-22s ~ %-22s overlap %.2f", p.family, p.a, p.b, p.sim))
end
print("  each family's closest pair:")
for _, f in res.closest do
	print(string.format("    %-14s %-22s ~ %-22s overlap %.2f%s", f.family, f.a, f.b, f.sim, if f.same then "  (same pieces)" else ""))
end
if all then
	for _, p in res.all do
		print(string.format("    %-14s %-22s ~ %-22s %.2f%s", p.family, p.a, p.b, p.sim, if p.same then " same" else ""))
	end
end
