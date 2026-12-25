--[[
	A BOSS ON THE HARDEST DIFFICULTY FIGHTS SMARTER (BitLeveling, server; pure: no services, so
	tests/extreme_boss_check walks people through its marks). The owner: "Extreme actually has to be
	pretty hard". A foe with only more Health and harder blows is no harder for somebody who reads
	every mark, so Spec's `foe.cunning` gives a Gate's boss four things a good player notices:

	  1. LESS WARNING. Every mark lands sooner (WARN), and never under LEAST seconds.
	  2. A SECOND MARK. From its second phase on, a plain move shuts one way out: the side you are
	     moving to, the ground behind a sweep, the gaps of a cross. There is always another way.
	  3. IT ANSWERS A ROLL. Roll or dash out of a mark and a quick blow follows to where you came
	     down. Walk out, turn it with a guard, or keep a second roll for it.

	  4. A KILLING STRING, at each new phase: six marks in a row that want three different answers.
	     One mistake takes most of your Health, never all of it. Then the boss is open.

	server/HunterLive/Dungeon (bossPattern) asks:
		BossCunning.wait(seconds) -> seconds
		BossCunning.shut(pick, c) -> { { shape, at, opts, after, share } }
			c = { here, there, dir, moving (the target's velocity), wait, phase, coin }
		BossCunning.answers(now, last, cast, rolledAt) -> boolean    did they roll out of this one?
]]
local C = {}

C.WARN = 0.88 -- (of the warning everyone else gets)
C.LEAST = 0.6
C.PHASE = 2 -- (its first phase teaches the plain moves)
-- the answer: this long after the blow, this much warning, this wide, this often
C.REPLY = { after = 0.22, warn = 0.76, radius = 9, every = 4.5, share = 1.1 }

-- at each new phase and then this often; when each mark is laid, and its warning; what it is worth
-- of the boss's blow, and the most of anybody's Health it can take
C.KILL = { every = 28, at = { 0, 0.9, 1.8, 2.8, 3.7, 4.6 }, warn = { 1, 0.95, 0.95, 1.05, 0.95, 0.95 }, share = 14, cap = 0.65, open = 3 }

-- such a boss kills by its string, so it needs less Health, and its plain blows (by Gate rank) are less
-- than Spec's `foe` alone would make them: about what they are on Medium, and many more of them
C.HP = 0.8
C.PLAIN = { 0.4, 0.49, 0.36, 0.37, 0.28, 0.42 }

function C.wait(seconds: number): number
	return math.max(math.min(seconds, C.LEAST), seconds * C.WARN)
end

local function perp(v: Vector3): Vector3
	return Vector3.new(-v.Z, 0, v.X)
end

function C.shut(pick: string, c: any): { any }
	if (c.phase or 1) < C.PHASE then
		return {}
	end
	local side = perp(c.dir)
	local moving = c.moving or Vector3.zero
	moving = Vector3.new(moving.X, 0, moving.Z)
	local lean = if moving:Dot(side) == 0 then (c.coin or 1) else math.sign(moving:Dot(side))
	if pick == "slam" then
		-- (a lane from under you the way you are running: turn, or cut across it)
		local way = if moving.Magnitude > 4 then moving.Unit else side * lean
		return { { shape = "line", at = c.there, opts = { dir = way, length = 40 + c.phase * 2, width = 16 }, after = c.wait + 0.3, share = 1.2 } }
	elseif pick == "charge" then
		-- (the lane beside it, on the side you lean to: step to the other)
		return { { shape = "line", at = c.here + side * lean * 13, opts = { dir = c.dir, length = 70, width = 14 }, after = c.wait + 0.3, share = 1.2 } }
	elseif pick == "sweep" then
		-- (and back again, behind it: don't stay where you ran to)
		return { { shape = "cone", at = c.here, opts = { dir = -c.dir, radius = 30, angle = 150 }, after = c.wait * 0.85 + 0.75, share = 1.1 } }
	elseif pick == "cross" then
		-- (the arms turn into the gaps: step back to where they were)
		local list = {}
		for k = -1, 1, 2 do
			local d = (c.dir + side * k).Unit
			table.insert(list, { shape = "line", at = c.here - d * 35, opts = { dir = d, length = 70, width = 10 }, after = c.wait * 1.1 + 0.8, share = 1.2 })
		end
		return list
	elseif pick == "ring" then
		-- (the safe middle is not safe for long: in, then out)
		return { { shape = "circle", at = c.here, opts = { radius = 13 }, after = c.wait * 1.3 + 0.85, share = 1.2 } }
	end
	return {}
end

-- cast, hits: when this move was marked and when it lands; rolledAt: their last roll or dash
function C.answers(now: number, last: number?, cast: number, rolledAt: number?): boolean
	return rolledAt ~= nil and rolledAt >= cast + 0.1 and rolledAt <= now and now - (last or -1e9) >= C.REPLY.every
end

-- THE KILLING STRING: six marks in a row, each laid by where you are by then. Out of the first, aside
-- from the second, STAND for the third (it is a ring round you), and the same three again. Each gives
-- fair warning: not one may be missed. It takes one bite of each Hunter at most, and a big one; then
-- the boss is spent and open.
-- k: which of them; p: where its target is now; moving: how they move
function C.killing(k: number, here: Vector3, p: Vector3, moving: Vector3): any
	local K = C.KILL
	local after = K.warn[k]
	local step = (k - 1) % 3 + 1
	if step == 2 then
		local lead = Vector3.new(moving.X, 0, moving.Z) * 0.5
		lead = if lead.Magnitude > 12 then lead.Unit * 12 else lead
		local aim = p + lead - here
		local dir = if aim.Magnitude > 0.5 then aim.Unit else Vector3.new(0, 0, -1)
		return { shape = "line", at = here, opts = { dir = dir, length = 90, width = 15 }, after = after }
	elseif step == 3 then
		return { shape = "ring", at = p, opts = { radius = 34, inner = 7 }, after = after }
	end
	return { shape = "circle", at = p, opts = { radius = 11 }, after = after }
end

return C
