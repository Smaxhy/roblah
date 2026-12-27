--[[
	DONE WITH YOUR HANDS: the three things a story card can ask you to do yourself
	(Engine/Scenes, client/UI/PlayedHands). Pure rules, the same on the server and on the screen:
	the screen draws them and sends what was pressed; the server plays the same thing over with
	those presses and says how well it went. So what is sent is never a score.

		hold    a door that has to stay shut, a rope, a beam: hold to push, let go to rest, and
		        stay inside the band while it wanders
		beat    a rhythm: a child to calm, a pipe to knock on. Press on the beat
		trace   a line to follow: a signature, a seam, the way out through the smoke

	Hands.plan(spec, seed, skill) -> plan      spec = { how, level = 1..3, seconds, shape }
	                                           skill = 0..1, what this life brings to it: a wider
	                                           band, a longer beat, a broader line
	Hands.judge(plan, raw) -> score 0..1       raw = a flat list of whole numbers:
	        hold    the steps at which it was pressed, let go, pressed...
	        beat    the moments of the presses, in thousandths of a second
	        trace   x, y, x, y... in thousandths of the pad's height; -1, -1 is "pen up"
	Hands.grade(score) -> "good" | "fair" | "poor"
	Hands.asleep(raw) -> true when nothing was pressed at all (the life does it by itself then)
]]

local Hands = {}

Hands.STEP = 1 / 30
Hands.ASPECT = 2.4 -- (a line's pad is this much wider than it is high)
Hands.MOST = { hold = 160, beat = 160, trace = 900 } -- numbers in one answer, at most
Hands.HOW = { hold = 1, beat = 1, trace = 1 }
Hands.SHAPES = { signature = 1, river = 1, seam = 1, badge = 1, way = 1 }
Hands.GOOD, Hands.FAIR = 0.68, 0.38

local TAU = math.pi * 2

-- numbers out of a seed, always the same ones
local function dice(seed: number)
	local x = math.floor(math.abs(seed)) % 2147483646 + 1
	return function(): number
		x = (x * 48271) % 2147483647
		return (x - 1) / 2147483646
	end
end

-- how strong a life is at it, from the number it goes by (a stat of 0 to 100)
function Hands.skill(stat: any): number
	return math.clamp((tonumber(stat) or 25) / 100, 0, 1)
end

function Hands.grade(score: number): string
	return if score >= Hands.GOOD then "good" elseif score >= Hands.FAIR then "fair" else "poor"
end

function Hands.asleep(raw: any): boolean
	return type(raw) ~= "table" or #raw == 0
end

-- ── the line to follow ──
local LINES: { [string]: { { number } } } = {
	-- (x from 0 to ASPECT, y from 0 to 1; a curve is drawn through them)
	signature = { { 0.16, 0.62 }, { 0.36, 0.18 }, { 0.52, 0.3 }, { 0.4, 0.74 }, { 0.66, 0.78 }, { 0.86, 0.42 }, { 1.02, 0.7 }, { 1.22, 0.42 }, { 1.4, 0.7 }, { 1.62, 0.46 }, { 1.86, 0.68 }, { 2.26, 0.5 } },
	river = { { 0.12, 0.5 }, { 0.46, 0.22 }, { 0.82, 0.5 }, { 1.12, 0.8 }, { 1.48, 0.56 }, { 1.8, 0.24 }, { 2.28, 0.44 } },
	seam = { { 0.14, 0.74 }, { 0.4, 0.28 }, { 0.68, 0.74 }, { 0.96, 0.28 }, { 1.24, 0.74 }, { 1.52, 0.28 }, { 1.8, 0.74 }, { 2.26, 0.3 } },
	badge = { { 1.2, 0.12 }, { 1.62, 0.24 }, { 1.7, 0.56 }, { 1.2, 0.9 }, { 0.7, 0.56 }, { 0.78, 0.24 }, { 1.16, 0.12 } },
}

local function curve(points: { { number } }): { { number } }
	-- a smooth line through the points, then cut into marks an even way apart
	local fine = {}
	local n = #points
	for i = 1, n - 1 do
		local a, b, c, d = points[math.max(1, i - 1)], points[i], points[i + 1], points[math.min(n, i + 2)]
		for k = 0, 11 do
			local t = k / 12
			local t2, t3 = t * t, t * t * t
			local p = {}
			for axis = 1, 2 do
				p[axis] = 0.5 * ((2 * b[axis]) + (c[axis] - a[axis]) * t + (2 * a[axis] - 5 * b[axis] + 4 * c[axis] - d[axis]) * t2 + (3 * b[axis] - a[axis] - 3 * c[axis] + d[axis]) * t3)
			end
			table.insert(fine, p)
		end
	end
	table.insert(fine, { points[n][1], points[n][2] })
	local total = 0
	for i = 2, #fine do
		total += math.sqrt((fine[i][1] - fine[i - 1][1]) ^ 2 + (fine[i][2] - fine[i - 1][2]) ^ 2)
	end
	local marks = math.clamp(math.floor(total / 0.055), 24, 72)
	local gap = total / (marks - 1)
	local out = { { fine[1][1], fine[1][2] } }
	local left = gap
	for i = 2, #fine do
		local ax, ay, bx, by = fine[i - 1][1], fine[i - 1][2], fine[i][1], fine[i][2]
		local len = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
		local at = 0
		while len - at >= left and #out < marks do
			at += left
			local t = if len > 0 then at / len else 0
			table.insert(out, { ax + (bx - ax) * t, ay + (by - ay) * t })
			left = gap
		end
		left -= len - at
	end
	if #out < marks then
		table.insert(out, { fine[#fine][1], fine[#fine][2] })
	end
	return out
end

function Hands.plan(spec: any, seed: number, skill: number?): any
	local how = if Hands.HOW[spec.how] then spec.how else "hold"
	local level = math.clamp(math.floor(tonumber(spec.level) or 1), 1, 3)
	local s = math.clamp(tonumber(skill) or 0.25, 0, 1)
	local roll = dice(seed)
	local plan: any = { how = how, level = level, skill = s, seconds = math.clamp(tonumber(spec.seconds) or 8, 4, 16) }
	if how == "hold" then
		plan.steps = math.floor(plan.seconds / Hands.STEP + 0.5)
		plan.grace = 27 -- (nearly a second to find the band before it counts)
		plan.half = ({ 0.19, 0.165, 0.14 })[level] * (0.88 + 0.5 * s)
		local slow, quick = 5.6 - level * 0.5 + roll() * 0.8, 2.7 - level * 0.2 + roll() * 0.5
		plan.wave = { slow = slow, quick = quick, a = roll() * TAU, b = roll() * TAU, big = 0.2 + 0.03 * level, small = 0.05 + 0.02 * level }
	elseif how == "beat" then
		local gap = ({ 0.92, 0.78, 0.66 })[level]
		plan.lead = 1.6
		plan.beats = {}
		local n = math.max(5, math.floor((plan.seconds - plan.lead) / gap))
		for i = 0, n - 1 do
			-- (a rest now and then: never at the start, never two together)
			local rest = level > 1 and i > 2 and i < n - 1 and plan.rested ~= i - 1 and roll() < 0.18
			if rest then
				plan.rested = i
			else
				table.insert(plan.beats, plan.lead + i * gap)
			end
		end
		plan.rested = nil
		plan.gap = gap
		plan.seconds = plan.lead + (n - 1) * gap + 0.6
		plan.near = 0.15 * (0.95 + 0.35 * s)
		plan.wide = 0.27 * (0.95 + 0.35 * s)
	else
		local points = LINES[spec.shape or ""]
		if not points then
			-- the way out: another one every time
			points = { { 0.12, 0.35 + roll() * 0.3 } }
			local up = roll() < 0.5
			for i = 1, 5 do
				up = not up
				table.insert(points, { 0.12 + i * 0.41, if up then 0.16 + roll() * 0.2 else 0.64 + roll() * 0.2 })
			end
		end
		plan.line = curve(points)
		plan.wide = ({ 0.115, 0.095, 0.08 })[level] * (0.92 + 0.4 * s)
	end
	return plan
end

-- ── hold: one step of it ──
function Hands.holdStart(): any
	return { k = 0, at = 0.35, v = 0, held = false, inside = 0, counted = 0, ok = false }
end
-- where the middle of the band is at step k
function Hands.band(plan: any, k: number): number
	local w = plan.wave
	local t = k * Hands.STEP
	return 0.5 + w.big * math.sin(TAU * t / w.slow + w.a) + w.small * math.sin(TAU * t / w.quick + w.b)
end
function Hands.holdStep(plan: any, st: any, held: boolean)
	st.k += 1
	st.held = held
	st.v = math.clamp(st.v + (if held then 3.4 else -2.7) * Hands.STEP, -0.85, 0.95)
	st.at += st.v * Hands.STEP
	if st.at <= 0 then
		st.at, st.v = 0, 0
	elseif st.at >= 1 then
		st.at, st.v = 1, 0
	end
	st.ok = math.abs(st.at - Hands.band(plan, st.k)) <= plan.half
	if st.k > plan.grace then
		st.counted += 1
		if st.ok then
			st.inside += 1
		end
	end
end
function Hands.holdScore(st: any): number
	return if st.counted > 0 then st.inside / st.counted else 0
end

-- ── trace: how far along, and how careful ──
function Hands.traceStart(): any
	return { done = 0, near = 0, total = 0, x = nil :: number?, y = nil :: number? }
end
local function off(line: { { number } }, x: number, y: number, from: number, to: number): number
	local best = math.huge
	for i = math.max(1, from), math.min(#line, to) do
		local d = (line[i][1] - x) ^ 2 + (line[i][2] - y) ^ 2
		if d < best then
			best = d
		end
	end
	return math.sqrt(best)
end
function Hands.traceTo(plan: any, st: any, x: number?, y: number?)
	if not x or not y then
		st.x, st.y = nil, nil
		return
	end
	-- (a quick finger leaves gaps: what lies between two places was passed too)
	local fx, fy = st.x or x, st.y or y
	local dist = math.sqrt((x - fx) ^ 2 + (y - fy) ^ 2)
	local bits = math.clamp(math.ceil(dist / 0.03), 1, 40)
	for b = 1, bits do
		local px, py = fx + (x - fx) * b / bits, fy + (y - fy) * b / bits
		-- (up to two marks may be cut short; never a whole bend)
		for _ = 1, 3 do
			local got = false
			for ahead = 1, 3 do
				local m = plan.line[st.done + ahead]
				if m and math.sqrt((m[1] - px) ^ 2 + (m[2] - py) ^ 2) <= plan.wide then
					st.done += ahead
					got = true
					break
				end
			end
			if not got then
				break
			end
		end
		st.total += 1
		if off(plan.line, px, py, st.done - 8, st.done + 8) <= plan.wide * 1.35 then
			st.near += 1
		end
	end
	st.x, st.y = x, y
end
function Hands.traceScore(plan: any, st: any): number
	if st.total == 0 then
		return 0
	end
	local far = st.done / #plan.line
	local care = st.near / st.total
	return math.clamp(far * (0.4 + 0.6 * care), 0, 1)
end
function Hands.traceDone(plan: any, st: any): boolean
	return st.done >= #plan.line - 1
end

-- ── beat: which presses met which beats ──
function Hands.beatMatch(plan: any, presses: { number }): ({ number }, number)
	-- (for each beat, how well it was met: 1, 0.6 or 0; and how many presses met none)
	local met = {}
	for i in plan.beats do
		met[i] = 0
	end
	local stray = 0
	for _, ms in presses do
		local t = ms / 1000
		local best, gap = nil, math.huge
		for i, at in plan.beats do
			local d = math.abs(at - t)
			if met[i] == 0 and d < gap then
				best, gap = i, d
			end
		end
		if best and gap <= plan.near then
			met[best] = 1
		elseif best and gap <= plan.wide then
			met[best] = 0.6
		else
			stray += 1
		end
	end
	return met, stray
end
function Hands.beatScore(plan: any, presses: { number }): number
	local met, stray = Hands.beatMatch(plan, presses)
	local sum = 0
	for _, v in met do
		sum += v
	end
	return math.clamp((sum - stray * 0.35) / math.max(1, #met), 0, 1)
end

-- is this a list of whole numbers the screen could have sent?
function Hands.clean(plan: any, raw: any): { number }?
	if type(raw) ~= "table" then
		return nil
	end
	local n = #raw
	if n > Hands.MOST[plan.how] then
		return nil
	end
	local out = table.create(n)
	local last = -1
	for i = 1, n do
		local v = raw[i]
		if type(v) ~= "number" or v ~= v or v ~= math.floor(v) or math.abs(v) > 100000 then
			return nil
		end
		if plan.how ~= "trace" then
			-- (time only goes forward)
			if v < last or v < 0 then
				return nil
			end
			last = v
		end
		out[i] = v
	end
	return out
end

function Hands.judge(plan: any, raw: any): number?
	local list = Hands.clean(plan, raw)
	if not list then
		return nil
	end
	if plan.how == "hold" then
		local st = Hands.holdStart()
		local i, held = 1, false
		for k = 1, plan.steps do
			while list[i] and list[i] <= k do
				held = not held
				i += 1
			end
			Hands.holdStep(plan, st, held)
		end
		return Hands.holdScore(st)
	elseif plan.how == "beat" then
		return Hands.beatScore(plan, list)
	end
	local st = Hands.traceStart()
	for i = 1, #list - 1, 2 do
		local x, y = list[i], list[i + 1]
		if x < 0 or y < 0 then
			Hands.traceTo(plan, st, nil, nil)
		else
			Hands.traceTo(plan, st, x / 1000, y / 1000)
		end
	end
	return Hands.traceScore(plan, st)
end

return Hands
