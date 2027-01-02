--!nocheck
--[[
	A NEW HAIRCUT IS ONE NEW PIECE (Hunter/R6Rig.change, client/FigureReady.change): lune run tests/figure_change_check
	The creator and the wardrobe put a pick on the figure that stands there; they don't build another one.
	  1. any look changed into any other is, piece for piece, the figure built new (400 pairs)
	  2. a colour changes no piece at all; a haircut, a pair of boots, a face only its own
	  3. what comes off stays until what goes on is drawn, and then goes that moment
	  4. a small picture of a head (UI/LookPics) built without what's below it is the same picture
]]
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local Lib = require("./pose_lib")
local Loader = require("./loader")
local shared, client = Lib.setup()
local waiting: { thread } = {}
Loader.globals.task = {
	wait = function()
		table.insert(waiting, coroutine.running())
		coroutine.yield()
	end,
	spawn = function(f, ...)
		local t = coroutine.create(f)
		assert(coroutine.resume(t, ...))
	end,
	delay = function(_, f)
		table.insert(waiting, coroutine.create(f))
	end,
	defer = function() end,
}
local stub = setmetatable({}, { __index = function()
	return function()
		return { Connect = function() end }
	end
end })
Loader.globals.game = { GetService = function(_, n)
	if n == "ReplicatedStorage" then
		return { FindFirstChild = function() return shared end, WaitForChild = function() return shared end }
	end
	return stub
end }
Loader.clear() -- (loaded before there was a clock)
local function frame()
	local go = waiting
	waiting = {}
	for _, t in go do
		assert(coroutine.resume(t))
	end
end
local Looks, R6Rig = Loader.require(shared.Hunter.Looks), Loader.require(shared.Hunter.R6Rig)
local LookPics = Loader.require(client.UI.LookPics)
local fails = 0
local function check(ok: any, msg: string, list: { string }?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		fails += 1
		for i, l in list or {} do
			if i > 8 then break end
			print("        " .. l)
		end
	end
end
-- every piece it wears: what, where, how big, its colours
local function worn(m: any): { string }
	local out = {}
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p:GetAttribute("GarbMesh") and not p:GetAttribute("GarbLeaving") then
			local c, s = p.CFrame.Position, p.Size
			table.insert(out, string.format("%s %.1f %.1f %.1f  %.1f %.1f %.1f %s %s %s", p:GetAttribute("GarbMesh"), c.X + 50, c.Y + 50, c.Z + 50, s.X, s.Y, s.Z, p.Color:ToHex(), p.Material.Name, tostring(p:GetAttribute("GarbTint"))))
		end
	end
	table.sort(out)
	return out
end
local function firstApart(a: { string }, b: { string }): string?
	for i = 1, math.max(#a, #b) do
		if a[i] ~= b[i] then
			return tostring(a[i]) .. "  <>  " .. tostring(b[i])
		end
	end
	return nil
end
local function opts()
	return { npc = true, weapon = false, civilian = true, name = "Figure" }
end

local rng = 7
local function roll(a: number, b: number): number
	rng = (rng * 16807) % 2147483647
	return a + rng % (b - a + 1)
end
local wrong = {}
local stands = R6Rig.build(Looks.clean(Looks.random(roll)), opts())
for i = 1, 400 do
	local look = Looks.clean(Looks.random(roll))
	local new = R6Rig.build(look, opts())
	local want = worn(new)
	R6Rig.change(stands, new, function() return true end)
	-- (rounded to a tenth either way, a piece may have stayed a fiftieth off: a handful of lines)
	local have = worn(stands)
	if #have ~= #want then
		table.insert(wrong, i .. ": " .. #have .. " pieces for " .. #want)
	else
		local off = 0
		for k = 1, #want do
			if string.match(have[k], "^%S+") ~= string.match(want[k], "^%S+") then
				off += 1
			end
		end
		if off > 0 then
			table.insert(wrong, i .. ": " .. tostring(firstApart(have, want)))
		end
	end
end
check(#wrong == 0, "any look changed into any other is the figure built new (400 pairs)", wrong)

local base = Looks.clean({ top = "longsleeve", hair = "k_side_braid", bottom = "jeans", shoes = "sneakers" })
local counts = {}
local function pick(field: string, id: any): (number, number)
	local m = R6Rig.build(base, opts())
	return R6Rig.change(m, R6Rig.build(Looks.with(base, field, id), opts()), function() return true end)
end
for _, p in { { "topColor", "crimson", 0 }, { "bottomColor", "olive", 0 }, { "skin", "tan", 0 }, { "hairDye", "crimson", 0 }, { "hair", "k_braid", 2 }, { "shoes", "boots", 16 }, { "face", "grin", 14 } } do
	local on, off = pick(p[1], p[2])
	if on > p[3] or off > p[3] then
		table.insert(counts, string.format("%s %s: %d on, %d off", p[1], tostring(p[2]), on, off))
	end
end
check(#counts == 0, "a colour changes no piece, a haircut or a face only its own", counts)

do
	local m = R6Rig.build(base, opts())
	m.Parent = require("@lune/roblox").Instance.new("Folder")
	local there = false
	R6Rig.change(m, R6Rig.build(Looks.with(base, "hair", "k_braid"), opts()), function() return there end)
	local function hairs(): number
		local n = 0
		for _, p in m:GetChildren() do
			if p.Name == "HairShell" then
				n += 1
			end
		end
		return n
	end
	frame()
	frame()
	local meanwhile = hairs()
	there = true
	frame()
	check(meanwhile == 2 and hairs() == 1, string.format("the old hair stays until the new one is drawn (%d, then %d)", meanwhile, hairs()))
end

do
	local build = R6Rig.build
	local apart, n = {}, 0
	local function shape(m: any): { string }
		local out = {}
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				local c, s = p.CFrame.Position, p.Size
				table.insert(out, string.format("%s %s %.3f %.3f %.3f %.3f %.3f %.3f %s", p.Name, tostring(p:GetAttribute("GarbMesh")), c.X, c.Y, c.Z, s.X, s.Y, s.Z, p.Color:ToHex()))
			end
		end
		table.sort(out)
		return out
	end
	for field, shot in LookPics.SHOT do
		if #shot.keep ~= 1 or shot.keep[1] ~= "Head" then
			continue
		end
		for i, o in Looks[Looks.listOf(field)] do
			if i % 3 ~= 1 then
				continue
			end
			n += 1
			local quick = LookPics.figure(field, o.id, Looks.DEFAULT)
			R6Rig.build = function(l, x)
				x.headOnly = nil
				return build(l, x)
			end
			local whole = LookPics.figure(field, o.id, Looks.DEFAULT)
			R6Rig.build = build
			local d = firstApart(shape(quick), shape(whole))
			if d then
				table.insert(apart, field .. " " .. tostring(o.id) .. ": " .. d)
			end
		end
	end
	check(#apart == 0 and n > 50, string.format("a head built alone is the same picture (%d options)", n), apart)
end

print(if fails == 0 then "figure change: every check passed" else "figure change: " .. fails .. " FAILED")
process.exit(if fails > 0 then 1 else 0)
