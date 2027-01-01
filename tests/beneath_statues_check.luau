--[[
	NOBODY CAN TELL WHICH STATUE IS ALIVE (client/Beneath/Place, client/Beneath/Anim, Hunter/MonsterKit): a stone one beside
	a living one on the same plinth, the living one moved by client/MonsterAnim as in the game, for a while.
		lune run tests/beneath_statues_check
]]
local process = require("@lune/process")
local World = require("./system_world")
local CF, V3 = World.CF, World.V3
local Monsters = World.Loader.require(World.shared.Hunter.Monsters)
local Kit = World.Kit
local MonsterAnim = World.Loader.require(World.client.MonsterAnim)
local Place = World.Loader.require(World.client.Beneath.Place)
local Anim = World.Anim
pcall(MonsterAnim.noFx, true)
local bad, good = 0, 0
local function check(name: string, ok: any, note: any?)
	if ok then
		good += 1
	else
		bad += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if note ~= nil then "  (" .. tostring(note) .. ")" else ""))
end
local at = CF.new(40, 6, -90) * CF.Angles(0, 1.1, 0)
local G = {}
local stone = Place.vigil(G, at)
check("a stone one is made of the living one's body", stone ~= nil and stone:GetAttribute("MonsterDesign") == "sys_vigil")

local function parts(m: any): { any }
	local out = {}
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(out, d)
		end
	end
	return out
end
-- the living one: its feet on the same plinth
local function living(act: string, secs: number): any
	local m = Monsters.build("sys_vigil")
	local d = Kit.design("sys_vigil")
	local s = m.PrimaryPart.Size.Y / d.root.Y
	local root = m.PrimaryPart
	local to = at * CF.new(0, d.rootY * s, d.rootZ * s)
	local by = to * root.CFrame:Inverse()
	for _, p in parts(m) do
		p.CFrame = by * p.CFrame
	end
	local r = MonsterAnim.rig(m)
	m:SetAttribute("SysAct", act)
	for i = 0, math.floor(secs * 60) do
		World.clock = 50 + i / 60
		MonsterAnim.animate(r, 1 / 60, World.clock)
	end
	MonsterAnim.applyOffline(m, r)
	-- (applyOffline moves what hangs on joints; what is welded to those goes along, as it does in the game)
	for _, w in m:GetDescendants() do
		if w:IsA("Weld") then
			w.Part1.CFrame = w.Part0.CFrame * w.C0 * w.C1:Inverse()
		end
	end
	return m
end
local function apart(a: any, b: any): (number, string, number)
	local A, B = parts(a), parts(b)
	local most, who = 0, ""
	for i, p in A do
		local q = B[i]
		if not q or q.Name ~= p.Name then
			return math.huge, "other parts", #A
		end
		local e = (p.CFrame.Position - q.CFrame.Position).Magnitude + (p.CFrame.LookVector - q.CFrame.LookVector).Magnitude
		if e > most then
			most, who = e, p.Name
		end
	end
	return if #A == #B then most else math.huge, who, #A
end
for _, secs in { 1.5, 4.3 } do
	local most, who, n = apart(living("statue", secs), stone)
	check("after " .. secs .. " seconds every piece of both is in the same place", most < 0.06, string.format("%d pieces, %.3f studs at most, %s", n, most, who))
end
local same = true
local L = parts(living("statue", 1))
for i, p in parts(stone) do
	same = same and p.Color == L[i].Color and p.Material == L[i].Material and p.Size == L[i].Size and p.Transparency == L[i].Transparency
end
check("and has the same colors, materials and sizes", same)
local held = true
for _, p in parts(stone) do
	held = held and p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch
end
check("a stone one never moves, and nothing runs into it or hits it", held)
-- what the server asks of it (server/HunterLive/Beneath): acts this body has. One it doesn't know would be its plain blow
local n = 0
for name in string.gmatch(require("@lune/fs").readFile("src/server/HunterLive/Beneath/init.luau"), 'SetAttribute%("SysAct", "([%w_]+)"%)') do
	n += 1
	check("the server's \"" .. name .. "\" is an act of this body", Anim.ACTS.sys_vigil[name] ~= nil)
end
check("  (and the server does say so)", n >= 2, n)
print(string.format("beneath_statues_check: %d ok, %d failed", good, bad))
if bad > 0 then
	process.exit(1)
end
