--[[
	THE KETTLE PUP (BitLeveling, client): the smallest of the kettlekin, who came down from Kettlehorn's crater after
	whoever let the big one sleep. A round black pot on two feet, a copper lid that never sits quite straight, something
	warm inside. When you stand still it taps: three quick, one late, and the lid jumps at the last.

		SmallPup.new(kit) -> { parts, place(cf, o) }      kit: client/SmallFriend's (part, egg, low)
		    cf   where its feet are, looking along -Z
		    o    { t, step, pace, still }: seconds, where a stride is, 0..1 how much it walks, how long it has stood
		SmallPup.beat(still) -> foot 0..1, lid 0..1        the song, by how long it has stood (tests)
]]
local SmallPup = {}
SmallPup.TALL = 1.7
SmallPup.ROUND = 5.2 -- (seconds from one song to the next)

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, abs, pi, max = math.sin, math.abs, math.pi, math.max
local rgb = Color3.fromRGB
local FAR = F(0, -900, 0)
local BEATS = { 1.2, 1.5, 1.8, 2.6 }

function SmallPup.beat(still: number): (number, number)
	if still < 1 then
		return 0, 0
	end
	local t = still % SmallPup.ROUND
	local foot, lid = 0, 0
	for i, at in BEATS do
		local u = (t - (at - 0.16)) / 0.24 -- (up, and down on the beat)
		if u > 0 and u < 1 then
			foot = sin(u * pi)
		end
		local d = t - at
		if d > 0 then
			lid = max(lid, sin(math.clamp(d / (if i == 4 then 0.5 else 0.16), 0, 1) * pi) * (if i == 4 then 1 else 0.22))
		end
	end
	return foot, lid
end

function SmallPup.new(K: any): any
	local ROCK, DARK, COPPER, GREEN = rgb(66, 58, 64), rgb(44, 38, 44), rgb(196, 116, 70), rgb(112, 158, 136) -- art: basalt, copper that lay in the sea
	local HOT, WHITE = rgb(255, 150, 58), rgb(255, 224, 150) -- art: what is warm in there
	local NEON = Enum.Material.Neon
	local me: any = { parts = {} }
	local function egg(size: Vector3, color: Color3, material: any?, clear: number?): any
		local p = K.egg(size, FAR, color, material, clear)
		table.insert(me.parts, { p = p })
		return p
	end
	local belly, foot0, rim = egg(V(1.22, 1.06, 1.16), ROCK), egg(V(0.98, 0.5, 0.94), DARK), egg(V(1.04, 0.2, 1.0), COPPER)
	local lid, knob, warm = egg(V(0.94, 0.34, 0.9), COPPER), egg(V(0.22, 0.24, 0.22), GREEN), egg(V(0.84, 0.16, 0.8), HOT, NEON)
	local eyes, glints, feet, ears = {}, {}, {}, {}
	for s = -1, 1, 2 do
		eyes[s], glints[s] = egg(V(0.17, 0.24, 0.12), HOT, NEON), egg(V(0.08, 0.1, 0.08), WHITE, NEON)
		feet[s] = egg(V(0.38, 0.26, 0.52), DARK)
		ears[s] = egg(V(0.13, 0.34, 0.34), GREEN) -- (the lugs a pot is carried by)
	end
	local seams = {}
	for i = 1, if K.low then 2 else 4 do
		seams[i] = egg(V(0.055, 0.34 - 0.04 * i, 0.06), HOT, NEON)
	end
	local puffs = {}
	for i = 1, if K.low then 1 else 3 do
		puffs[i] = egg(V(0.3, 0.3, 0.3), rgb(236, 238, 242), nil, 1) -- art: steam
	end
	function me.place(cf: CFrame, o: any)
		local t, pace = o.t or 0, o.pace or 0
		local still = if pace > 0.2 then 0 else o.still or 0
		local tap, jump = SmallPup.beat(still)
		local step = o.step or 0
		local lean = sin(step) * 0.16 * pace
		local breath = 1 + 0.02 * sin(t * 2.1)
		-- (walking it rocks from foot to foot; tapping it leans off the foot that taps)
		local body = cf * F(0, 0.7 + abs(sin(step)) * 0.08 * pace - 0.04 * jump, 0) * A(-0.1 * pace, 0, lean + 0.07 * tap)
		belly.CFrame, belly.Size = body, V(1.22 / breath, 1.06 * breath, 1.16 / breath)
		foot0.CFrame = body * F(0, -0.38, 0)
		rim.CFrame = body * F(0, 0.42, 0)
		warm.CFrame = body * F(0, 0.47, 0)
		local open = 0.05 + 0.03 * sin(t * 5.3) + 0.12 * pace * abs(sin(step * 2)) + jump
		local top = body * F(0, 0.52 + 0.34 * jump, 0.06 * jump) * A(-0.5 * open, 0.4 * jump, 0.1 + 0.16 * open)
		lid.CFrame, knob.CFrame = top * F(0, 0.03, 0), top * F(0, 0.24, 0)
		local blink = if (t * 0.31) % 1 < 0.035 then 0.12 else 1
		for s = -1, 1, 2 do
			local eye = body * A(0, s * -0.36, 0) * F(0, 0.12, -0.55)
			eyes[s].CFrame, eyes[s].Size = eye, V(0.17, 0.24 * blink, 0.12)
			glints[s].CFrame = eye * F(-0.02, 0.05 * blink, -0.05)
			local swing = sin(step) * s
			local up = max(0, swing) * 0.2 * pace + (if s == 1 then tap * 0.24 else 0)
			feet[s].CFrame = cf * F(s * 0.3, 0.13 + up, -0.12 - math.cos(step) * s * 0.26 * pace) * A(0.9 * up, s * -0.14, 0)
			ears[s].CFrame = body * F(s * 0.63, 0.14, 0)
		end
		local glow = 0.72 + 0.28 * sin(t * 2.1)
		for i, q in seams do
			q.CFrame = body * A(0, (i - (#seams + 1) / 2) * 0.62 + pi * (i % 2), 0) * F(0, -0.16 + 0.05 * (i % 2), -0.555) * A(0.16, 0, 0.35 * (if i % 2 == 0 then 1 else -1))
			q.Color = HOT:Lerp(WHITE, 0.35 * glow + 0.4 * jump)
		end
		warm.Color = HOT:Lerp(WHITE, 0.3 * glow + 0.5 * jump)
		for i, q in puffs do
			local u = (t * 0.55 + i / #puffs) % 1
			q.CFrame = body * F(0.12 * sin(t * 1.7 + i * 2), 0.7 + 1.2 * u + 0.3 * jump, 0.1)
			local w = 0.16 + 0.42 * u
			q.Size = V(w, w, w)
			q.Transparency = 0.5 + 0.5 * u
		end
	end
	return me
end

return SmallPup
