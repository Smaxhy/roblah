--[[
	NO MODEL HAS A SIDE TO LOSE. The owner's pictures of December 30: close up the near sides of sleeves, armour,
	weapons and houses were gone and you looked inside them. Every MeshPart the game makes while it runs is
	drawn from both sides (Hunter/MeshTry.both).
	  1. every file that makes one says so (once for each place it makes one, or in the one place all pass through)
	  2. MeshTry.both does it, and a part that can't be told doesn't stop anything
	  3. what is see-through for a moment gives a hidden block back hidden
	Run: lune run tests/both_sides_check
]]
local fs = require("@lune/fs")
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
end
local makers, missing = 0, {}
local function walk(dir: string)
	for _, f in fs.readDir(dir) do
		local p = dir .. "/" .. f
		if fs.isDir(p) then
			if not string.find(f, "Pack") then
				walk(p)
			end
		elseif string.sub(f, -5) == ".luau" and not string.find(f, "Pack") then
			local code = {}
			for line in string.gmatch(fs.readFile(p) .. "\n", "(.-)\n") do
				table.insert(code, (string.gsub(line, "%-%-.*$", "")))
			end
			local text = table.concat(code, "\n")
			if string.find(text, ":CreateMeshPartAsync(", 1, true) then
				makers += 1
				if not (string.find(text, "MeshTry.both(", 1, true) or string.find(text, ".DoubleSided = true", 1, true)) then
					table.insert(missing, p)
				end
			end
		end
	end
end
walk("src/client")
walk("src/shared")
walk("src/server")
check(makers >= 7, "the makers of models are found", makers)
check(#missing == 0, "each draws its models from both sides", table.concat(missing, ", "))

local Loader = require("./loader")
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local MeshTry = Loader.require(shared.Hunter.MeshTry)
local part = {}
check(MeshTry.both(part) == part and part.DoubleSided == true, "a model is told to")
local locked = table.freeze({})
check(MeshTry.both(locked) == locked, "one that can't be told is still handed on")
check(MeshTry.both(nil) == nil, "no model, no error")

local ash = fs.readFile("src/client/LavaAnim.luau")
check(string.find(string.gsub(ash, "%s+", " "), 'not p:GetAttribute("KitHidden") then p.LocalTransparencyModifier = if veil', 1, true), "a beast's coat of ash leaves its hidden blocks hidden")
print(if failed == 0 then "both_sides_check: all good" else "both_sides_check: " .. failed .. " FAILED")
if failed > 0 then
	error("both_sides_check failed")
end
