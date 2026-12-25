--[[
	THE MODELS' DATA STAYS WITH THE SERVER AND COMES WHEN IT'S NEEDED (server/ModelParts,
	Hunter/PackParts). Offline.
		lune run tests/model_parts_check
	1. start: each pack's data leaves Shared, its index and designs stay; how much is sent before a
	   player's game starts, before and after
	2. answer: only names on the packs' own lists, a full answer says so, too many are put off
	3. a client: asked once and kept, a whole figure in few requests, yours before the street's
	4. a request that fails: twice more, then it's over for a while, and nothing breaks
	5. the readers (Garb, MonsterKit, the pictures) get the same meshes this way
	6. a monster met before its model is here is a shadow in a mist: never plain blocks, never unseen
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local task = require("@lune/task")
local Loader = require("./loader")
local failures = 0
local function check(ok: any, what: string, more: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if more ~= nil and not ok then ": " .. tostring(more) else ""))
	if not ok then
		failures += 1
	end
end
local PACKS = { "GarbPack", "KitPack", "WeaponPack", "MonsterPack", "FxTexturePack" }
local H = "src/shared/Hunter/"

-- a small stand-in for the instances ModelParts moves about
local Inst = {}
Inst.__index = Inst
local function inst(class: string, name: string): any
	return setmetatable({ ClassName = class, Name = name, kids = {}, attrs = {} }, {
		__index = function(self, k)
			return if k == "Parent" then rawget(self, "up") else Inst[k]
		end,
		__newindex = function(self, k, v)
			if k == "Parent" then
				local up = rawget(self, "up")
				if up then
					table.remove(up.kids, table.find(up.kids, self))
				end
				rawset(self, "up", v)
				if v then
					table.insert(v.kids, self)
				end
			else
				rawset(self, k, v)
			end
		end,
	})
end
function Inst.FindFirstChild(self: any, name: string): any
	for _, k in self.kids do
		if k.Name == name then
			return k
		end
	end
	return nil
end
function Inst.GetChildren(self: any): { any }
	return table.clone(self.kids)
end
function Inst.IsA(self: any, c: string): boolean
	return self.ClassName == c
end
function Inst.SetAttribute(self: any, k: string, v: any)
	self.attrs[k] = v
end
function Inst.GetAttribute(self: any, k: string): any
	return self.attrs[k]
end

print("1. what goes with the game")
local before, after = 0, 0
local shared, hunter = inst("Folder", "LifeSim"), inst("Folder", "Hunter")
hunter.Parent = shared
local sizes: { [any]: number } = {}
for _, name in PACKS do
	local index = inst("ModuleScript", name)
	index.Parent = hunter
	index.path = H .. name .. "/init"
	sizes[index] = #fs.readFile(H .. name .. "/init.luau")
	for _, f in fs.readDir(H .. name) do
		if f ~= "init.luau" and string.sub(f, -5) == ".luau" then
			local m = inst("ModuleScript", string.sub(f, 1, -6))
			m.path = H .. name .. "/" .. m.Name
			m.Parent = index
			sizes[m] = #fs.readFile(H .. name .. "/" .. f)
		end
	end
end
for _, n in sizes do
	before += n
end
local storage = inst("ServerStorage", "ServerStorage")
local leaving: any = nil
Loader.globals.Instance = { new = function(c: string)
	return inst(c, c)
end }
Loader.globals.game = { GetService = function(_, s: string)
	if s == "ServerStorage" then
		return storage
	end
	return { PlayerRemoving = { Connect = function(_, fn)
		leaving = fn
	end } }
end }
local realRequire = Loader.require
local ModelParts = Loader.require(Loader.preload(Loader.node("src/server", "Server", nil)).ModelParts)
local sharedNode = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
-- (its data modules, read from the real files)
local loaded: { [string]: any } = {}
local function data(m: any): any
	loaded[m.path] = loaded[m.path] or realRequire(sharedNode.Hunter[string.match(m.path, "Hunter/(.-)/") :: string][m.Name])
	return loaded[m.path]
end
ModelParts.reader = data
ModelParts.start(shared)
for _, name in PACKS do
	local index = hunter:FindFirstChild(name)
	after += sizes[index]
	for _, m in index:GetChildren() do
		after += sizes[m]
	end
end
print(string.format("        %.2f MB of models before, %.2f MB after", before / 1e6, after / 1e6))
check(after < 0.4 * before and before > 20e6, "about a third of it goes with the game")
local stay = {}
for _, name in PACKS do
	for _, m in hunter:FindFirstChild(name):GetChildren() do
		table.insert(stay, m.Name)
	end
	local served = table.find(ModelParts.PACKS, name)
	check((hunter:FindFirstChild(name):GetAttribute("Served") == true) == (served ~= nil), name .. (if served then " says its data is with the server" else " goes whole"))
	for _, m in hunter:FindFirstChild(name):GetChildren() do
		if served and ModelParts.isData(m.Name) then
			check(false, "its data went too", m.Name)
		end
	end
end
check(table.find(stay, "Far01") and table.find(stay, "Designs01") and table.find(stay, "Index") and table.find(stay, "Weapons01") and table.find(stay, "Kit01"), "people's simpler shapes, the designs, the weapons and the kit go with the game")

print("2. the server's answers")
local G = Loader.require(sharedNode.Hunter.GarbPack).pieces
local rows, want = {}, {}
for name, d in G do
	for _, r in d do
		if type(r) == "table" and type(r[1]) == "string" and #rows < 41 then
			table.insert(rows, { "GarbPack", r[2], name .. "." .. r[1] })
			table.insert(want, r[3])
		end
	end
end
local A = { Name = "A" }
local out = ModelParts.answer(A, { rows[1], { "GarbPack", rows[1][2], "no_such" }, { "Config", "x", "y" }, { "GarbPack", "init", "pieces" }, { 1, 2, 3 }, "x" })
check(type(out) == "table" and type(out[1]) == "string" and #out[1] >= want[1], "a real name: its text")
check(out[2] == false and out[3] == false and out[4] == false and out[5] == false and out[6] == false, "anything else: no such part")
check(ModelParts.answer(A, nil) == nil and ModelParts.answer(A, {}) == nil and ModelParts.answer(A, table.create(65, rows[1])) == nil, "not a request: nothing")
local later = false
for _ = 1, 80 do
	later = later or ModelParts.answer(A, { rows[1] }) == "later"
end
check(later, "too many at once: later")
check(type(ModelParts.answer({ Name = "B" }, { rows[1] })) == "table", "one player's hurry doesn't hold another up")
if leaving then
	leaving(A)
end

print("3. a client")
Loader.globals.task = task
local Hunter = sharedNode.Hunter
local PackParts = Loader.require(Hunter.PackParts)
PackParts.away = function(f: any): boolean
	return f ~= nil and table.find(ModelParts.PACKS, f.Name) ~= nil
end
local calls, asked, order, fail = 0, {}, {}, 0
local P = { Name = "P" }
PackParts.PAUSE = { 0.05, 0.05 }
PackParts.invoke = function(list: any): any
	calls += 1
	task.wait(0.01)
	if fail > 0 then
		fail -= 1
		error("the line dropped", 0)
	end
	for _, r in list do
		local k = r[1] .. "/" .. r[3]
		asked[k] = (asked[k] or 0) + 1
		table.insert(order, k)
	end
	leaving(P) -- (the limit is the server's own test, above)
	return ModelParts.answer(P, list)
end
for i = 11, 40 do
	PackParts.want("GarbPack", { { rows[i][2], rows[i][3], want[i] } }, PackParts.LATER)
end
for i = 1, 10 do
	PackParts.want("GarbPack", { { rows[i][2], rows[i][3], want[i] } }, PackParts.YOU)
end
local t = PackParts.text("GarbPack", rows[40][2], rows[40][3], want[40])
check(type(t) == "string", "what is asked for comes")
local first = true
for i = 1, 10 do
	first = first and (table.find(order, "GarbPack/" .. rows[i][3]) or 99) <= 11
end
check(first, "yours before the street's")
for i = 1, 40 do
	PackParts.text("GarbPack", rows[i][2], rows[i][3], want[i])
end
local most = 0
for _, n in asked do
	most = math.max(most, n)
end
check(most == 1, "each part once, however often it's looked at", most)
check(calls <= 12, "many in one request", calls)

print("4. when it fails")
calls, fail = 0, 2
local other = rows[41]
check(PackParts.text(other[1], other[2], other[3]) ~= nil and calls == 3, "two misses, then it comes", calls)
calls, fail = 0, 99
check(PackParts.text("GarbPack", rows[1][2], "gone.main") == nil and calls == 3, "three misses: it's over", calls)
check(PackParts.settled("GarbPack", rows[1][2], "gone.main") and PackParts.text("GarbPack", rows[1][2], "gone.main") == nil and calls == 3, "and not asked again at once")
fail = 0

print("5. the same meshes, asked for")
local roblox = require("@lune/roblox")
for _, n in { "Vector3", "Vector2", "CFrame", "Color3", "Enum", "ColorSequence", "NumberSequence", "UDim2" } do
	Loader.globals[n] = (roblox :: any)[n]
end
local Garb = Loader.require(Hunter.Garb)
local good = 0
local keys = {}
for i = 1, 12 do
	keys[i] = rows[i][3]
end
Garb.want(keys, 1)
for _, k in keys do
	local s = if Garb.fetch(k, 1) then Garb.shape(k) else nil
	good += if s and s.nv > 0 and s.nt == Garb.row(k)[6] then 1 else 0
end
check(good == 12, "clothes", good)
local Mk = Loader.require(Hunter.MonsterKit)
local id = Mk.ids()[1]
local d = Mk.design(id)
local okS, s = pcall(Mk.shapeOf, d.meshes[1].mesh)
check(okS and s ~= nil, "a monster", s)
local Pack = Loader.require(Hunter.FxTexturePack)
Pack.want({ "glow" })
local okP, px = pcall(Pack.decode, "glow", { verify = true })
check(okP and px ~= nil, "an effect's picture", px)

print("6. met before its model is here")
do
	local ws = roblox.Instance.new("Folder")
	local model = roblox.Instance.new("Model")
	local root = roblox.Instance.new("Part")
	root.Name, root.Parent = "HumanoidRootPart", model
	local arm = roblox.Instance.new("Part")
	arm.Name, arm.Parent = "Arm", model
	Loader.globals.workspace = ws
	for _, n in { "NumberRange", "NumberSequenceKeypoint" } do
		Loader.globals[n] = (roblox :: any)[n]
	end
	Loader.globals.Instance = roblox.Instance
	Loader.clear()
	local Mk2 = Loader.require(Hunter.MonsterKit)
	Mk2.veil(model)
	check(model:FindFirstChild("Shadow") == nil, "in a picture on a screen: as it was")
	model.Parent = ws
	Mk2.veil(model)
	local dark = model:FindFirstChild("Shadow")
	check(dark and dark.FillTransparency == 0 and root:FindFirstChild("Veil") ~= nil, "in the world: a dark shadow in a mist, not its plain blocks")
	check(arm.Transparency == 0 and root.Transparency == 0, "and never unseen: what can hit you is there to see")
	model.Parent = nil
	task.wait(0.2)
	check(model:FindFirstChild("Shadow") == nil, "gone with it")
	-- (more of them than the engine draws shadows for)
	Mk2.SHADOWS = 0
	local own = roblox.Color3.fromRGB(200, 60, 40)
	arm.Color = own
	model.Parent = ws
	Mk2.veil(model)
	check(model:FindFirstChild("Shadow") == nil and arm.Color ~= own and arm.Color.R < 0.1 and arm.Transparency == 0, "in a crowd: its body is painted as dark, never its plain blocks")
	model.Parent = nil
	task.wait(0.2)
	check(arm.Color == own, "and has its own colours back after")
end

print(if failures == 0 then "\nThe models' data comes when it's needed." else string.format("\n%d failure(s)", failures))
process.exit(if failures > 0 then 1 else 0)
