--[[
	THE OPENING IN SEVEN SECONDS (client/Films "bridge"; the owner's text: docs/films/OPENING_BRIDGE.txt, who builds what:
	docs/OPENING_SEVEN.md). The numbers all its parts share: where things stand, and when what happens. Whoever needs
	another number changes it here, so that the hand, the road and the lens never disagree.

	THE PLACE, in the stage's own studs. The bridge runs along Z; its road is at y = 0. The Hunter stands at START and
	looks along -Z, down the road, to where the sky tears open (GATE). The river is far below. The city stands along the
	left (-X) and behind the gate. The sun is low over it, ahead and to the left: everything is lit warm from there, and
	what comes out of the tear is cold.
]]
local V = Vector3.new
local rgb = Color3.fromRGB

local Plan = {}
Plan.LENGTH = 7

Plan.ROAD = { half = 31, rail = 33, near = 120, far = -420, water = -96 } -- (half its width, its railing, how far it goes each way, the river)
Plan.TOWER = { z = { -236, 96 }, high = 176, x = 36 } -- (the two towers of the bridge; the great cables hang between them)
Plan.SUN = { toward = V(-0.74, 0.13, -0.66).Unit, color = rgb(255, 196, 132) } -- (from the stage to the sun)
Plan.START = V(0, 3, 0) -- (the Hunter's root)
Plan.CAR = V(9, 0, 15) -- (the one the lens sweeps past in the first moments)

-- the Gate: it stands across the road, a little aslant, taller than the bridge's road is wide; the road cuts off its foot
Plan.GATE = { at = V(2, 46, -66), high = 118, wide = 82, foot = -14, yaw = math.rad(-7) }

-- the hand that comes out of it (Beast): how large, and where it is when
Plan.HAND = {
	arm = 25, palm = 33, claw = 19, -- (the arm's thickness, the palm's width, a claw's length)
	grip = V(9, 0, -33), -- (the middle of the palm once it has come down on the road)
	rail = 1, -- (the side whose railing its outer claws tear off: +X)
	wrist = V(5, 24, -46), -- (where the blade goes in, at SLASH.hit)
}

-- what is where behind the tear (Beyond): far from the bridge, so that neither is ever in the other's picture
Plan.BEYOND = V(0, 900, 0) -- (the tunnel's mouth; it runs along -Z too)

-- ── when ──
Plan.T = {
	pass = 0.22, -- the car goes by the lens
	crack = 0.3, tear = 0.42, open = 0.86, wave = 0.5, reach = 0.72, -- a hairline; it rips; it is a gate; its blow over the road; his hand at the hilt
	burst = 1.02, slam = 1.36, crush = 1.5, rail = 1.62, eyes = 1.7, push = 1.95, -- the hand comes, strikes the road, closes, tears the railing; eyes behind it; it shoves
	lift = 2.2, sweep = 2.42, draw = 2.38, launch = 2.62, dodge = 2.86, charge = 3.05, -- it lifts and sweeps; he draws, goes off, slips under its claws; the blade fills
	jump = 3.4, turn = 3.58, slow = 3.86, hit = 3.92, fast = 4.12, blast = 4.24, thrown = 4.34, gone = 4.72, -- up; round; the breath before it; the cut, and time slows; time again; the blow; the hand flung back in
	land = 4.74, slide = 4.8, off = 5.14, dive = 5.5, -- he lands and slides; pushes off; goes through
	inside = 5.52, bolts = 5.66, gather = 6.0, white = 6.24, -- in the tunnel; lightning; it all runs together; white
	title = 6.3, melt = 6.78, done = 7, -- the name; it comes apart; the menu is there
}
-- time itself. The picture's own time is the clock's but for the cut: from the touch of the blade (`from`) it all but stands,
-- at `to` it lets go and runs, at `even` (the blow) it is where the clock is. So every key of Plan.T but `fast` is the same
-- moment in both, and what a part does "at T.blast" comes at T.blast by the clock.
Plan.SLOW = { from = 3.92, to = 4.12, even = 4.24, least = 0.14 }
local S = Plan.SLOW
local EASE = 0.04 -- (the breath it takes to slow down)
local held = S.from + EASE * (0.5 + 0.5 * S.least) + (S.to - S.from - EASE) * S.least -- (the picture's time when it lets go)
function Plan.time(T: number): number
	if T <= S.from or T >= S.even then
		return T
	elseif T < S.from + EASE then
		local k = T - S.from
		return S.from + k - (1 - S.least) * k * k / (2 * EASE)
	elseif T <= S.to then
		return held - (S.to - T) * S.least
	end
	-- (from a standstill to faster than it was, and there)
	local w = S.even - S.to
	local k = (T - S.to) / w
	local a, b = S.least * w, 1.6 * w
	return held * (1 - k * k * (3 - 2 * k)) + S.even * k * k * (3 - 2 * k) + a * k * (1 - k) * (1 - k) - b * k * k * (1 - k)
end

-- ── colors ──
Plan.C = {
	rim = rgb(126, 158, 255), deep = rgb(92, 62, 190), pale = rgb(224, 232, 255), dark = rgb(9, 8, 20), -- the tear
	hide = rgb(84, 78, 104), scale = rgb(128, 122, 144), claw = rgb(64, 58, 70), ember = rgb(150, 116, 255), eye = rgb(214, 196, 255), -- the beast
	steel = rgb(132, 66, 50), road = rgb(74, 70, 72), line = rgb(206, 190, 160), water = rgb(70, 76, 96), -- the bridge (its steel is painted rust-red)
	haze = rgb(246, 190, 146), sky = rgb(120, 132, 172),
}

return Plan
