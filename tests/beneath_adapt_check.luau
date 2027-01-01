--[[
	WHAT THE SYSTEM LEARNS, AND HOW LONG IT WARNS (server/HunterLive/Beneath/Adapt, shared/Beneath/Attacks): sums only.
		lune run tests/beneath_adapt_check
]]
local V = require("@lune/roblox").Vector3
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local bad, good = 0, 0
local function check(ok: any, name: string, note: any?)
	good += if ok then 1 else 0
	bad += if ok then 0 else 1
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if note ~= nil then "  (" .. tostring(note) .. ")" else ""))
end
local clock = 100
local function load(path: string): any
	return luau.load(fs.readFile(path), { debugName = path, environment = { Vector3 = V, Color3 = require("@lune/roblox").Color3, os = { clock = function() return clock end } } })()
end
local Adapt = load("src/server/HunterLive/Beneath/Adapt.luau")
local A = load("src/shared/Beneath/Attacks.luau")
local function new()
	return Adapt.new({ now = function() return clock end })
end

print("THE SAME MOVE")
local M = new()
local said = {}
for k = 1, 5 do
	said[k] = M.cast("Kai", "slam", "Slam")
end
check(said[1] == nil and said[2] == nil and said[3] == nil, "three times is nothing")
check(said[4] == "move", "the fourth time it knows, and says so once", tostring(said[4]) .. ", " .. tostring(said[5]))
check(said[5] == nil and M.takes("Kai", "slam") == Adapt.TUNE.move.takes, "that one does far less", M.takes("Kai", "slam"))
check(M.takes("Kai", "dash") == 1 and M.takes("Mira", "slam") == 1, "every other move, and everybody else, as ever")
M.cast("Kai", "dash")
M.cast("Kai", "dash")
check(M.takes("Kai", "slam") < 1, "one other move twice: it still knows")
M.cast("Kai", "rise")
check(M.takes("Kai", "slam") == 1, "two other moves, and it has forgotten")
for _ = 1, 3 do
	M.cast("Kai", "slam")
end
check(M.takes("Kai", "slam") == 1, "from then on it counts anew")
M = new()
for k = 1, 30 do
	M.cast("Kai", if k % 2 == 0 then "a" else "b")
end
check(#M.habits("Kai") == 0, "two moves in turn are no habit")

print("THE SAME DISTANCE")
M = new()
local function stay(who: string, d: number, secs: number): string?
	local told_ = nil
	for _ = 1, math.floor(secs / 0.1 + 0.5) do
		clock += 0.1
		told_ = M.at(who, d) or told_
	end
	return told_
end
check(stay("Kai", 10, Adapt.TUNE.range.secs - 1) == nil, "near for a while: nothing")
check(stay("Kai", 10, 2) == "near" and M.has("Kai", "near"), "for too long: it knows")
stay("Kai", 30, Adapt.TUNE.range.back - 1)
check(M.has("Kai", "near"), "a few steps back don't make it forget")
stay("Kai", 30, 2)
check(not M.has("Kai", "near"), "but staying somewhere else does")
check(stay("Kai", 80, Adapt.TUNE.range.secs + 1) == "far", "and far off it is the other way round")
check(stay("Mira", 30, 60) == nil, "in the middle there is nothing to learn")

print("THE SAME WAY OUT")
M = new()
local face = V.new(0, 0, -1) -- it stands at -z; to the right of somebody who looks at it is +x
local function dodge(x: number, z: number): string?
	return M.dodged("Kai", V.new(x, 0, z), face)
end
check(dodge(1, 0) == nil and dodge(1, 0.2) == nil, "twice to the right: nothing")
check(dodge(1, 0) == "right" and M.side("Kai") == "right", "three times: it knows the side", M.side("Kai"))
check(dodge(-1, 0) == nil and M.side("Kai") == nil, "once the other way, and it has forgotten")
M = new()
for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 1, 0 }, { -1, 0 }, { 0, -1 }, { 1, 0 }, { 0, 1 } } do
	M.dodged("Kai", V.new(d[1], 0, d[2]), face)
end
check(M.side("Kai") == nil, "now here, now there: no habit")
M.dodged("Kai", V.new(0, 0, 0), face)
M.drop("Kai")
check(#M.habits("Kai") == 0, "somebody who is gone is forgotten")

print("HOW LONG IT WARNS")
local n, least, fastest, most = 0, 99, 99, 0
local seven = {}
for id, a in A.byId do
	if type(a) == "table" and a.wind then
		n += 1
		least = math.min(least, a.wind)
		fastest = math.min(fastest, a.fast or a.wind)
		if a.power then
			table.insert(seven, a.name)
		end
		if not a.loud then
			most = math.max(most, a.most or 0)
		end
		if a.part < 3 and a.wind < 0.9 then
			check(false, "part 1 and 2 warn for 0.9 s: " .. id, a.wind)
		end
		if a.id ~= id and type(id) == "string" then
			check(false, "its name in the list: " .. id)
		end
	end
end
check(n >= 30, "every attack is in the list", n)
check(fastest >= 0.75, "nothing at all comes with less than 0.75 s of warning", fastest)
check(#seven == 7, "seven powers", table.concat(seven, ", "))
check(most < 0.62, "nothing but the two or three loud ones takes more than six tenths of a full bar", most)
print(string.format("beneath_adapt_check: %d ok, %d failed", good, bad))
require("@lune/process").exit(if bad > 0 then 1 else 0)
