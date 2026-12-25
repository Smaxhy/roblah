--[[
	EXTREME IS HARD FOR SOMEBODY GOOD TOO: two kinds of people walk and roll through a boss's
	marks, as everyone meets them and as Extreme's boss lays them (server/HunterLive/BossCunning).
	Pure, a few seconds:
		lune run tests/extreme_boss_check
	It proves that every mark leaves a way out for somebody quick, and says how much more often
	each kind of player is caught. scaling_check fights Extreme's bosses with those numbers (CAUGHT).
]]
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local V3 = roblox.Vector3
Loader.globals = { Vector3 = V3 }
local C = Loader.require(Loader.node("src/server/HunterLive/BossCunning.luau", "BossCunning", nil))
local HANDS = require("./extreme_hands")
local fails = 0
local function check(ok: any, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	fails += if ok then 0 else 1
end
local seed = 77
local function R(): number
	seed = (seed * 16807) % 2147483647
	return seed / 2147483647
end
local function perp(v: any): any
	return V3.new(-v.Z, 0, v.X)
end
local function turn(d: any, a: number): any
	return V3.new(d.X * math.cos(a) - d.Z * math.sin(a), 0, d.X * math.sin(a) + d.Z * math.cos(a))
end
-- (as Dungeon's insideTele)
local function inside(z: any, p: any): boolean
	local off, o = V3.new(p.X - z.at.X, 0, p.Z - z.at.Z), z.opts
	if z.shape == "circle" then
		return off.Magnitude <= o.radius
	elseif z.shape == "ring" then
		return off.Magnitude <= o.radius and off.Magnitude >= (o.inner or 0)
	elseif z.shape == "line" then
		local along = off:Dot(o.dir)
		return along >= 0 and along <= o.length and (off - o.dir * along).Magnitude <= o.width / 2
	end
	return off.Magnitude <= o.radius and (off.Magnitude < 2 or off.Unit:Dot(o.dir) >= math.cos(math.rad(o.angle / 2)))
end
-- the moves every boss has, as Dungeon's bossPattern lays them
local function marks(pick: string, c: any): { any }
	local list, here, there, dir, w = {}, c.here, c.there, c.dir, c.wait
	local function add(shape: string, at: any, opts: any, after: number)
		table.insert(list, { shape = shape, at = at, opts = opts, after = after, share = 1.4 })
	end
	if pick == "slam" then
		add("circle", there, { radius = 12 + c.phase * 2 }, w)
	elseif pick == "charge" then
		add("line", here, { dir = dir, length = 70, width = 12 }, w)
	elseif pick == "sweep" then
		add("cone", here, { dir = dir, radius = 30, angle = 110 }, w * 0.85)
	elseif pick == "cross" then
		add("line", here - dir * 35, { dir = dir, length = 70, width = 10 }, w * 1.1)
		add("line", here - perp(dir) * 35, { dir = perp(dir), length = 70, width = 10 }, w * 1.1)
	elseif pick == "ring" then
		add("ring", here, { radius = 46, inner = 14 }, w * 1.3)
	elseif pick == "stones" then
		for k = 1, 3 + c.phase do
			add("circle", there + V3.new(R() * 28 - 14, 0, R() * 28 - 14), { radius = 9 }, w + k * 0.25)
		end
	elseif pick == "spin" then
		for k = 0, 2 do
			add("cone", here, { dir = turn(dir, k * math.pi * 2 / 3), radius = 34, angle = 100 }, w + k * 0.55)
		end
	elseif pick == "eclipse" then
		add("ring", there, { radius = 28, inner = 14 }, w)
		add("circle", there, { radius = 10 }, w + 0.9)
	end
	return list
end
local MOVES = { "slam", "charge", "sweep", "cross", "ring", "stones", "spin", "eclipse" }
-- two kinds of people, set so that a plain mark lands as often as scaling_check's hands say (its
-- SKILLED and EXPERT). see: seconds until they move; miss: how often they don't see it in time at all;
-- second: how often they notice a second mark before it lands; busy: seconds they still owe a
-- swing; walk: how often they walk out where they can, and keep the roll
local PEOPLE = {
	quick = { see = { 0.2, 0.3 }, miss = 0, second = 1, busy = 0, walk = 0.5 }, -- (nobody: does everything right)
	expert = { see = { 0.2, 0.36 }, miss = 0.1, second = 0.85, busy = 0.16, walk = 0.55 },
	ordinary = { see = { 0.28, 0.6 }, miss = 0.16, second = 0.65, busy = 0.34, walk = 0.25 },
}
local WALK, ROLL, ROLLT, STEP = 24, 46, 0.34, 0.04
-- where a plan ends up safe: leave at `t0` along `d`, rolling or not; the first mark it is caught in
local function plan(p: any, t0: number, d: any, roll: number?, list: { any }, upto: number): (boolean, number)
	local room = math.huge
	for _, z in list do
		if z.after >= t0 - STEP then
			local dt = z.after - t0
			local rolling = roll and math.clamp(dt - roll, 0, ROLLT) or 0
			local at = p + d * math.min(upto, (math.max(0, dt - rolling) * WALK + rolling * ROLL))
			-- (nothing touches them for 0.42 s from the press)
			local free = roll ~= nil and dt >= roll and dt <= roll + 0.42
			if inside(z, at) and not free then
				return false, 0
			end
			room = math.min(room, dt)
		end
	end
	return true, room
end
local function way(p: any, t0: number, list: { any }, rolls: number, walkFirst: boolean): any?
	local best = nil
	for _, how in if walkFirst then { false, true } else { true, false } do
		if not how or rolls > 0 then
			for k = 0, 15 do
				local d = turn(V3.new(1, 0, 0), k * math.pi / 8)
				for _, upto in { 0, 8, 16, 60 } do
					for _, at in if how then { 0, 0.12, 0.25, 0.4 } else { 0 } do
						if (upto > 0 or not how) and plan(p, t0, d, if how then at else nil, list, upto) then
							best = best or { d = d, roll = if how then at else nil, upto = upto }
						end
					end
				end
			end
		end
		if best then
			break
		end
	end
	return best
end
-- one cast at one person: how much of a plain mark they take from the move, whether they rolled
-- out of it, and how much of the answer to that roll
local function cast(kind: any, pick: string, how: string, phase: number, near: boolean): (number, boolean, number)
	local wait = math.max(0.7, 1.25 - 0.12 * phase)
	wait = if how == "plain" then wait else C.wait(wait)
	local a = R() * math.pi * 2
	local there = V3.new(math.cos(a), 0, math.sin(a)) * (if near then 6 + R() * 5 else 18 + R() * 12)
	local moving = if R() < 0.55 then turn(V3.new(1, 0, 0), R() * math.pi * 2) * WALK * 0.7 else V3.zero
	local c = { here = V3.zero, there = there, dir = there.Unit, moving = moving, wait = wait, phase = phase, coin = if R() < 0.5 then 1 else -1 }
	local first = marks(pick, c)
	local all = table.clone(first)
	if how == "shut" then
		for _, z in C.shut(pick, c) do
			table.insert(all, z)
		end
	end
	local t0 = kind.see[1] + R() * (kind.see[2] - kind.see[1]) + R() * kind.busy
	local seen = if #all > #first and R() > kind.second then first else all
	local got = if R() < kind.miss then nil else way(there, t0, seen, 2, R() < kind.walk)
	local took, p = 0, there
	for _, z in all do
		local dt = z.after - t0
		local at, free = there, false
		if got and dt > 0 then
			local rolling = got.roll and math.clamp(dt - got.roll, 0, ROLLT) or 0
			at = there + got.d * math.min(got.upto, math.max(0, dt - rolling) * WALK + rolling * ROLL)
			free = got.roll ~= nil and dt >= got.roll and dt <= got.roll + 0.42
		end
		if inside(z, at) and not free then
			took += 1
		end
		p = at
	end
	local rolled, answer = got ~= nil and got.roll ~= nil and took == 0, 0
	if rolled then
		local z = { shape = "circle", at = p, opts = { radius = C.REPLY.radius }, after = C.REPLY.warn }
		local t1 = kind.see[1] + R() * (kind.see[2] - kind.see[1]) + R() * kind.busy * 0.5
		if R() < kind.miss * 1.5 or not way(p, t1, { z }, 1, true) then
			answer = 1
		end
	end
	return math.min(took, 1), rolled, answer
end
-- the killing string: does one of its six marks catch them
local function killing(kind: any, near: boolean): (boolean, number)
	local a = R() * math.pi * 2
	local p = V3.new(math.cos(a), 0, math.sin(a)) * (if near then 6 + R() * 5 else 18 + R() * 12)
	local moving, rolls = V3.zero, { -99, -99 }
	for k = 1, #C.KILL.at do
		local t = C.KILL.at[k]
		local z = C.killing(k, V3.zero, p, moving)
		local upto = C.KILL.at[k + 1] or (t + z.after)
		-- (they know by now that more is coming: nobody is in the middle of a swing after the first)
		local t0 = kind.see[1] + R() * (kind.see[2] - kind.see[1]) + (if k == 1 then R() * kind.busy else 0)
		-- (still going the way they went until they see it)
		local from = p + moving * math.min(t0, 0.3) * (if k % 3 == 0 then 1 else 0.5)
		local left = (if t - rolls[1] > 2.4 then 1 else 0) + (if t - rolls[2] > 2.4 then 1 else 0)
		local got = if R() < kind.miss * (if k % 3 == 0 then 1.5 else 1) then nil else way(from, t0, { z }, left, R() < kind.walk)
		if not got and inside(z, from) then
			return true, k
		end
		if got then
			if got.roll then
				local i = if t - rolls[1] > 2.4 then 1 else 2
				rolls[i] = t
			end
			local dt = math.max(0, upto - t - t0)
			local rolling = got.roll and math.clamp(dt - got.roll, 0, ROLLT) or 0
			local gone = math.min(got.upto, math.max(0, dt - rolling) * WALK + rolling * ROLL)
			p = from + got.d * gone
			moving = if gone >= got.upto then V3.zero else got.d * WALK
		else
			p = from
		end
	end
	return false, 0
end
local N = tonumber(require("@lune/process").args[1]) or 160
local CAUGHT: any = {}
print("how many of its marks land, of a hundred")
for _, id in { "quick", "ordinary", "expert" } do
	CAUGHT[id] = {}
	for _, how in { "plain", "quick", "shut" } do
		local sum, rolls, answers, n, bits = 0, 0, 0, 0, {}
		for _, pick in MOVES do
			local one = 0
			if how ~= "shut" or #C.shut(pick, { here = V3.zero, there = V3.new(9, 0, 0), dir = V3.new(1, 0, 0), wait = 1, phase = 3, coin = 1 }) > 0 then
				for i = 1, N do
					local t, r, a = cast(PEOPLE[id], pick, how, 2 + i % 3, i % 3 ~= 0)
					one += t
					rolls += if r then 1 else 0
					answers += a
				end
				sum += one
				n += N
				table.insert(bits, string.format("%s %.0f", pick, one / N * 100))
			end
		end
		CAUGHT[id][how] = sum / n
		CAUGHT[id].rolls, CAUGHT[id].answer = rolls / n, answers / math.max(1, rolls)
		print(string.format("  %-9s %-8s %3.0f   (rolled out of %.0f, caught by the answer %.0f%%)   %s", id, how, sum / n * 100, rolls / n * 100, answers / math.max(1, rolls) * 100, table.concat(bits, "  ")))
	end
end
for _, id in { "quick", "ordinary", "expert" } do
	local n, at = 0, { 0, 0, 0, 0, 0, 0 }
	for i = 1, N * 4 do
		local hit, k = killing(PEOPLE[id], i % 3 ~= 0)
		if hit then
			n += 1
			at[k] += 1
		end
	end
	CAUGHT[id].killing = n / N / 4
	print(string.format("  %-9s the killing string catches %.0f%%   (by its first to its last: %.0f, %.0f, %.0f, %.0f, %.0f, %.0f)", id, n / N / 4 * 100, at[1] / N / 4 * 100, at[2] / N / 4 * 100, at[3] / N / 4 * 100, at[4] / N / 4 * 100, at[5] / N / 4 * 100, at[6] / N / 4 * 100))
end
for _, id in { "ordinary", "expert" } do
	local off = {}
	for key, want in HANDS[id] do
		if math.abs(CAUGHT[id][key] - want) > 0.07 then
			table.insert(off, string.format("%s %.2f, not %.2f", key, CAUGHT[id][key], want))
		end
	end
	check(#off == 0, "what scaling_check fights with is what happens here: " .. id .. (if #off > 0 then " (" .. table.concat(off, ", ") .. ")" else ""))
end
do
	local q = CAUGHT.quick
	check(q.plain <= 0.03 and q.quick <= 0.03 and q.shut <= 0.05 and q.answer <= 0.03 and q.killing <= 0.08, string.format("somebody who does everything right gets out of all of it (%.0f, %.0f, %.0f, %.0f and %.0f of a hundred land)", q.plain * 100, q.quick * 100, q.shut * 100, q.answer * 100, q.killing * 100))
	check(CAUGHT.expert.killing >= CAUGHT.expert.quick * 2, "not missing one of six is what's hard, also for somebody good")
end
do
	local K = C.KILL
	check(K.cap < 0.7 and #K.at == #K.warn and #K.at == 6, string.format("a killing string takes %.0f%% of anybody's Health at most, once", K.cap * 100))
	local fair = true
	for k, w in K.warn do
		fair = fair and w >= 0.9 and (k == 1 or K.at[k] >= K.at[k - 1] + 0.85)
	end
	check(fair, "each of its marks gives nearly a second")
	check(C.wait(1) < 1 and C.wait(0.62) >= C.LEAST and C.wait(0.5) == 0.5, "less warning, and never less than there is time to see")
	check(#C.shut("slam", { here = V3.zero, there = V3.new(9, 0, 0), dir = V3.new(1, 0, 0), wait = 1, phase = 1, coin = 1 }) == 0, "its first phase only teaches the plain moves")
	check(C.answers(10, nil, 8, 9) and not C.answers(10, 7, 8, 9) and not C.answers(10, nil, 8, 7) and not C.answers(10, nil, 8, nil), "a roll out of this move is answered, an older one isn't, and never twice running")
end
print(fails == 0 and "extreme_boss_check: all good" or "extreme_boss_check: " .. fails .. " FAILED")
require("@lune/process").exit(if fails == 0 then 0 else 1)
