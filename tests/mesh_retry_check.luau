--[[
	A MESH THAT COULDN'T BE MADE IS MADE LATER (Hunter/MeshTry, Hunter/KitFromData's weapons).
	Seen in play: weapons without their models for the whole visit. While a player joins, Roblox
	has no room for a moment (CreateEditableMesh gives nil), or a call fails once. Here the
	stand-in says no for a while, now and then, or for good.
		lune run tests/mesh_retry_check
]]
local process = require("@lune/process")
local Loader = require("./loader")
local roblox: any = require("@lune/roblox")
local I = roblox.Instance
local task = require("@lune/task")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
process.env.LIFESIM_PACK = "BitLeveling"
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, Vector2 = roblox.Vector2, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector3 = Vector3,
	CFrame = CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Content = { fromObject = function(o)
		return { object = o }
	end },
	task = task,
	warn = print,
}

local fails = 0
local function check(ok: any, what: string)
	print((if ok then "  ok    " else "  FAIL  ") .. what)
	if not ok then fails += 1 end
end

local mode: (string) -> string? = function() return nil end
local refusing = false
local n = 0
local function mesh()
	local em: any = {}
	local c = 0
	local function id() c += 1 return c end
	setmetatable(em, { __index = function(_, k)
		if k == "BatchAdd" or k == "BatchSetFaceAttributes" then return nil end
		return id
	end })
	return em
end
local assets = {
	CreateEditableMesh = function()
		if refusing then error("EditableMesh is not enabled for this experience", 0) end
		n += 1
		return if mode("mesh") then nil else mesh()
	end,
	CreateDataModelContentAsync = function(_, c)
		if mode("content") then return false, nil end
		return true, c
	end,
	CreateMeshPartAsync = function()
		if mode("part") then error("couldn't create", 0) end
		return I.new("MeshPart")
	end,
}
local mb = 500
Loader.globals.game = { GetService = function(_, name)
	if name == "AssetService" then return assets end
	if name == "Stats" then return { GetTotalMemoryUsageMb = function() return mb end } end
	return { FindFirstChild = function() end, IsClient = function() return false end }
end }

local function fresh(): (any, any, any)
	Loader.clear()
	local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
	return Loader.require(shared.Hunter.KitFromData), Loader.require(shared.Hunter.MeshLibrary), Loader.require(shared.Hunter.KitCodec)
end
local function some(KitCodec: any, count: number): { string }
	local names = {}
	for name in KitCodec.arms() do table.insert(names, name) end
	table.sort(names)
	local out = {}
	for i = 1, count do out[i] = names[i * 37 % #names + 1] end
	return out
end
local function run(what: string, count: number, want: (number, number, any) -> boolean, note: string)
	local K, L, Codec = fresh()
	K.ARMS_BUDGET = 1
	local names = some(Codec, count)
	for _, name in names do K.arm(name) end
	local t0 = os.clock()
	local function got(): number
		local c = 0
		for _, name in names do
			if L.arms and L.arms:FindFirstChild(name) then c += 1 end
		end
		return c
	end
	while os.clock() - t0 < 25 and got() < count and not (refusing and os.clock() - t0 > 2) do
		task.wait(0.05)
	end
	check(want(got(), count, K), string.format("%s: %d of %d weapon meshes came%s", what, got(), count, note))
end

local all = function(a, b) return a == b end
run("nothing wrong", 40, all, "")
do
	local t0 = os.clock()
	mode = function(k) return if k == "mesh" and os.clock() - t0 < 1.5 then "no" else nil end
	run("no room for the first second and a half", 24, all, " once there was room")
end
local seed = 5
local function odds(k: number): boolean
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648 < k
end
mode = function(k) return if k == "part" and odds(0.4) then "no" else nil end
run("two in five of the parts fail", 40, all, "")
mode = function() return if odds(0.3) then "no" else nil end
run("anything fails three times in ten", 40, all, "")
mode = function() return nil end
mb = 500
do
	local K = fresh()
	check(K.MEM_GROWTH >= 2000, "a loaded city's memory doesn't stop the models")
end
-- (then nothing is asked for again, Roblox's own shapes stand in for all of it, Hunter/SolidKit, and it is said once)
refusing = true
local said, tries = 0, 0
local function heard(...)
	local line = table.concat({ ... }, " ")
	said += if string.find(line, "allowed here", 1, true) or string.find(line, "may be built here", 1, true) or string.find(line, "weapon meshes:", 1, true) then 1 else 0
	print(line)
end
Loader.globals.warn, Loader.globals.print = heard, heard
local make = assets.CreateEditableMesh
assets.CreateEditableMesh = function(...)
	tries += 1
	return make(...)
end
run("not allowed in this game at all", 10, function(a, _, K)
	local before = tries
	task.wait(1.5)
	return a == 0 and K.solid == true and K.arms() and said == 1 and before > 0 and tries == before
end, ", all in plain shapes instead; it says so once and stops asking")
print(string.format("        (asked %d times, said %d times)", tries, said))

print(if fails == 0 then "What couldn't be made at once is made later." else "mesh_retry_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
