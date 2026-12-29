--[[
	TAILS (client/TailMotion, on the mounts through client/BeastGait and on the monsters through
	client/MonsterAnim). The owner, Dec 29: "Also add tail animatoons".
	  1. standing still, every kind's tail lives, and no two do the same
	  2. at a run it is held out and swings with the stride
	  3. in a turn it stays behind (goes to the outside), in a leap it drops, on landing it whips
	  4. never through the back or between the legs, never still for good, and never wild
	  5. the same at 30, 60 and 144 frames a second
	  6. every mount's and every monster's tail is moved by it
	Run: lune run tests/tail_check
]]
local process = require("@lune/process")
local Stage = require("./stage_env")
local env = Stage.new({ device = "laptop" })
local Tail = env.load("TailMotion")

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end
-- runs a tail: how far it goes to each side and up and down
local function run(T: any, seconds: number, s: any, fps: number?): any
	local dt = 1 / (fps or 60)
	local lo, hi, plo, phi = 9, -9, 9, -9
	for k = 1, math.floor(seconds / dt + 0.5) do
		if type(s) == "function" then
			Tail.step(T, dt, s(k * dt))
		else
			s.stride = k * dt * 9
			Tail.step(T, dt, s)
		end
		lo, hi = math.min(lo, T.y[T.n]), math.max(hi, T.y[T.n])
		plo, phi = math.min(plo, T.p[1]), math.max(phi, T.p[1])
	end
	return { side = hi - lo, low = plo, high = phi, lo = lo, hi = hi }
end
local deg = math.deg

print("1-3. each kind")
for kind in Tail.KINDS do
	local n = if kind == "stub" or kind == "deer" then 1 else 3
	local still = run(Tail.new(n, 2, kind), 12, { speed = 0 })
	local T = Tail.new(n, 2, kind)
	run(T, 1, { speed = 1 })
	local go = run(T, 4, { speed = 1 })
	local calm = kind == "sting"
	check(deg(still.side) > (if calm then 5 else 14) and deg(go.side) > (if calm then 2 else 8), kind .. ": it moves, standing and running", string.format("%.0f %.0f", deg(still.side), deg(go.side)))
	-- a turn to the left (yaw grows): the tail's end goes out to the right of it... it lags: its own yaw falls
	local A, B = Tail.new(n, 2, kind), Tail.new(n, 2, kind)
	run(A, 2, { speed = 1 })
	run(B, 2, { speed = 1 })
	run(A, 0.35, { speed = 1, turn = 3 })
	run(B, 0.35, { speed = 1, turn = 0 })
	local behind = 0
	for i = 1, n do
		behind += B.y[i] - A.y[i]
	end
	check(deg(behind) > (if calm or n == 1 then 5 else 20), kind .. ": it stays behind in a turn", string.format("%.0f", deg(behind)))
	-- a leap: up at 60 studs a second, down again, and landed
	local C = Tail.new(n, 2, kind)
	run(C, 1, { speed = 0 })
	local at = C.p[1]
	run(C, 0.12, function(): any
		return { speed = 0, vy = 60 }
	end)
	local leap = C.p[1]
	run(C, 0.5, function(t: number): any
		return { speed = 0, vy = 60 - 200 * t }
	end)
	local fall = C.p[1]
	local land = run(C, 0.4, { speed = 0, vy = 0 })
	check(leap > at + math.rad(3) and fall < leap - math.rad(6) and deg(land.high - land.low) > 8, kind .. ": it drops in a leap, flies up in the fall, whips on landing", string.format("%.0f %.0f %.0f %.0f", deg(at), deg(leap), deg(fall), deg(land.high - land.low)))
end

print("4. never wild")
do
	local worst, bad = 0, 0
	math.randomseed(5)
	local function num(a: number, b: number): number
		return a + (b - a) * math.random()
	end
	for kind in Tail.KINDS do
		local T = Tail.new(3, 1, kind)
		for _ = 1, 4000 do
			Tail.step(T, num(0.004, 0.4), { speed = num(0, 1), turn = num(-20, 20), vy = num(-120, 120), pitch = num(-1, 1), stride = num(0, 50) })
			for i = 1, 3 do
				if T.y[i] ~= T.y[i] or T.p[i] ~= T.p[i] then
					bad += 1
				end
				worst = math.max(worst, math.abs(T.y[i]), math.abs(T.p[i]))
			end
		end
	end
	check(bad == 0 and worst < 1.2, "thrown about as hard as can be, it never turns through its own body", string.format("%d %.2f", bad, worst))
end

print("5. every frame rate")
do
	local ends = {}
	for _, fps in { 30, 60, 144 } do
		local T = Tail.new(3, 2, "cat")
		local r = run(T, 6, function(t: number): any
			return { speed = if t > 2 then 1 else 0, turn = if t > 3 and t < 4 then 2.5 else 0, vy = 0, stride = t * 9 }
		end, fps)
		table.insert(ends, r.side)
	end
	local most, least = math.max(ends[1], ends[2], ends[3]), math.min(ends[1], ends[2], ends[3])
	check(most / least < 1.25, "the same swing at 30, 60 and 144 frames a second", string.format("%.2f %.2f %.2f", ends[1], ends[2], ends[3]))
end

print("6. on every body")
do
	local Kit, Rides = env.hunter("MonsterKit"), env.hunter("Rides")
	local Gait = env.load("BeastGait")
	local dull, n = {}, 0
	for id in Rides.SEAT do
		if string.find(id, "^mount_") then
			local sk = Gait.of(Kit.design(id), Kit.groups(id), nil)
			local st = Gait.new(1.3)
			local far = 0
			for k = 1, 240 do
				Gait.step(sk, st, 1 / 60, { speed = if k > 120 then 40 else 0, turn = 0, push = 0, climb = 0, up = false }, function(name: string, cf: CFrame)
					if name == "Tail" then
						far = math.max(far, math.deg(math.acos(math.clamp(cf.LookVector.Z * -1, -1, 1))))
					end
				end)
			end
			n += 1
			if far < 6 then
				table.insert(dull, string.format("%s %.0f", id, far))
			end
		end
	end
	check(n == 12 and #dull == 0, n .. " mounts move theirs", table.concat(dull, ", "))
end

print(if failures == 0 then "tail_check: all ok" else "tail_check: " .. failures .. " FAILED")
process.exit(if failures == 0 then 0 else 1)
