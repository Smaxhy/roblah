--[[
	WHAT A PERSON'S BODY DOES WHEN THEY NEITHER WALK NOR SWING (client; client/StreetMotion asks, for
	every person of the city and every Hunter who comes into a Gate with you).

	The server only says a word: the model's Doing (something that goes on: "drink", "sit", "talk") with
	DoingAt, or its ActionPose (once: "roll", "point", "taunt") with ActionAt. The body is drawn here,
	over the walk: an act that needs both legs waits until they stand; one that only needs the hands
	(a phone, a wave, a drink) goes on while they walk. What it takes in its hand is put there and
	taken away again (nobody but this client has it).

		Poses.over(r, model, B, dt, now, speed)     B: { R, L, RL, LL, T, H } CFrames, changed in place
		Poses.mine(id) -> boolean                   an ActionPose of these: StreetMotion swings nothing
		Poses.LOOP / Poses.ONCE                     { [id] = { legs?, prop?, dur? , f } }
	B's joints: arms R and L, legs RL and LL, the body T, the head H, each as StreetMotion's `set`
	takes them (turned in the body's own frame, arms and legs hanging down when nothing is turned).
	The model's LookAt (a Vector3, or a player's UserId): the head turns to it, as far as a neck goes.
	Hands: a second act for the hands alone, over the first or over the walk ("phone", "read", "eat",
	"umbrella": server/HunterLive/StreetLife).
]]
local Poses: any = {}
local Players = game:GetService("Players")
local A, C = CFrame.Angles, CFrame.new
local sin, pi, clamp, abs = math.sin, math.pi, math.clamp, math.abs

-- an arm: p forward and up, y in across the body, z out from it. side: 1 right, -1 left
local function arm(side: number, p: number, y: number?, z: number?): CFrame
	return A(0, side * (y or 0), 0) * A(p, 0, side * (z or 0.08))
end
local function leg(side: number, p: number, z: number?): CFrame
	return A(p, 0, side * (z or 0.05))
end
-- the body: dy down or up, lean forward, turned left, tipped to one side
local function body(dy: number?, lean: number?, left: number?, roll: number?): CFrame
	return C(0, dy or 0, 0) * A(-(lean or 0), left or 0, roll or 0)
end
local function head(up: number?, left: number?, roll: number?): CFrame
	return A(up or 0, left or 0, roll or 0)
end
local function smooth(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- up in `a` seconds, held, down over the last `b` before `dur`
local function hold(t: number, a: number, dur: number, b: number): number
	return smooth(t / a) * (1 - smooth((t - (dur - b)) / b))
end
-- there, a rest, and back: a look that stops at each end
local function rests(x: number): number
	return clamp(sin(x) * 1.9, -1, 1)
end

-- ══ WHAT GOES ON ══ f(P, t, s): t seconds in, s this person's own number (0 to 1)
local L: any = {}
Poses.LOOP = L
L.look = { f = function(P, t, s)
	local q = rests(t * 1.25 + s * 6)
	P.H = head(0.05 + 0.08 * sin(t * 0.7), 0.95 * q)
	P.T = body(0, 0.02, 0.16 * q)
	if s > 0.45 then -- (a hand over the eyes)
		P.L = arm(-1, 2.32, 0.72, 0.05)
	else
		P.R = arm(1, 0.12, 0, 0.12)
		P.L = arm(-1, 0.12, 0, 0.12)
	end
end }
L.drink = { prop = "flask", f = function(P, t)
	local k = hold(t % 3.4, 0.55, 2.7, 0.5)
	P.L = arm(-1, 0.75 + 1.5 * k, 0.3 + 0.42 * k)
	P.H = head(0.42 * k, 0)
	P.T = body(0, -0.09 * k)
end }
L.wipe = { f = function(P, t)
	local k = sin(t * 4.6)
	P.R = arm(1, 1.12, 0.5)
	P.L = arm(-1, 1.18 + 0.05 * k, 0.32 + 0.36 * k)
	P.H = head(-0.34, 0.1 * k)
	P.T = body(0, 0.09)
end }
L.stretch = { f = function(P, t)
	local k = hold(t % 2.8, 0.6, 2.6, 0.5)
	local b = sin(t * 2.5) * 0.17 * k
	P.R = arm(1, 2.95 * k, 0, 0.22 * k)
	P.L = arm(-1, 2.95 * k, 0, 0.22 * k)
	P.T = body(0.03 * k, -0.15 * k, 0, b)
	P.RL, P.LL = leg(1, -0.15 * k, 0.1 - b), leg(-1, -0.15 * k, 0.1 + b)
	P.H = head(0.3 * k, 0, -b * 0.5)
end }
-- (these bodies have no knees: one leg ahead, one behind, and down)
local function kneeling(P: any, lean: number, dy: number?)
	local d = dy or -0.94
	local a = math.acos(clamp((2 + d) / 2, 0.1, 1))
	P.T = body(d, lean)
	P.RL, P.LL = leg(1, a + lean, 0.06), leg(-1, -a + lean, 0.08)
end
L.kneel = { legs = true, f = function(P, t, s)
	kneeling(P, 0.12)
	P.R = arm(1, 1.0, 0.12)
	P.L = arm(-1, 0.42 + 0.06 * sin(t * 2.1), 0.05)
	P.H = head(-0.12 + 0.2 * smooth(sin(t * 0.8 + s * 5)), 0.6 * rests(t * 0.8 + s * 6))
end }
L.check = { legs = true, f = function(P, t)
	kneeling(P, 0.2)
	local k = sin(t * 6.2)
	P.R = arm(1, 1.0 + 0.14 * k, 0.42)
	P.L = arm(-1, 1.0 - 0.14 * k, 0.42)
	P.H = head(-0.42, 0.12 * sin(t * 1.4))
end }
L.help = { legs = true, f = function(P, t)
	kneeling(P, 0.42)
	local k = sin(t * 5.2)
	P.R = arm(1, 1.12 + 0.12 * k, 0.24)
	P.L = arm(-1, 1.12 + 0.12 * k, 0.24)
	P.H = head(-0.2, 0.1 * sin(t * 1.7))
end }
-- (mending somebody who stands before them: both palms out, slowly round each other)
L.mend = { f = function(P, t)
	local a = t * 2.1
	P.R = arm(1, 1.42 + 0.14 * sin(a), 0.2 + 0.1 * math.cos(a))
	P.L = arm(-1, 1.42 - 0.14 * sin(a), 0.2 + 0.1 * math.cos(a))
	P.T = body(0, 0.1 + 0.03 * sin(t * 1.4))
	P.H = head(-0.1, 0.08 * sin(t * 1.1))
end }
L.sit = { legs = true, f = function(P, t, s)
	P.T = body(-1.5, -0.12 + 0.015 * sin(t * 1.7))
	P.RL, P.LL = leg(1, 1.46, 0.14), leg(-1, 1.42, 0.2)
	if s > 0.5 then
		P.R = arm(1, -0.72, 0, 0.3)
		P.L = arm(-1, 0.86, 0.15)
	else
		P.R = arm(1, 0.92, 0.16)
		P.L = arm(-1, 0.88, 0.18)
	end
	P.H = head(0.06 - 0.16 * smooth(sin(t * 0.5 + s * 9)), 0.7 * rests(t * 0.6 + s * 7))
end }
-- (asleep in the swarm's glass: arms folded close, the chin down, hardly breathing. Saltwind's old street)
L.held = { legs = true, f = function(P, t, s)
	P.R = arm(1, 1.2, 0.9, -0.04)
	P.L = arm(-1, 1.05, 0.95, -0.04)
	P.RL, P.LL = leg(1, 0.1, 0.02), leg(-1, -0.02, 0.02)
	P.T = body(0.05 * sin(t * 0.6 + s * 6), 0.03)
	P.H = head(-0.42 + 0.03 * sin(t * 0.8 + s * 5), 0.12 * sin(t * 0.21 + s * 9))
end }
-- (on somebody's back: arms over their shoulders, knees round their sides)
L.carried = { legs = true, f = function(P, t, s)
	P.R = arm(1, 1.5, 0.3, -0.08)
	P.L = arm(-1, 1.42, 0.3, -0.08)
	P.RL, P.LL = leg(1, 1.24, 0.34), leg(-1, 1.18, 0.34)
	P.T = body(0, 0.16)
	P.H = head(-0.06 + 0.05 * sin(t * 2.4), if s > 0.5 then 0.5 else -0.5)
end }
-- arms crossed, the weight on one leg
local function crossed(P: any)
	P.R = arm(1, 1.32, 0.98, 0)
	P.L = arm(-1, 1.12, 0.86, 0)
end
L.lean = { f = function(P, t, s)
	crossed(P)
	P.T = body(0, -0.03, 0.12, 0.05)
	P.RL, P.LL = leg(1, 0.02, 0.0), leg(-1, 0.22, 0.12)
	P.H = head(0.02, 0.75 * rests(t * 0.7 + s * 6))
end }
L.warm = { f = function(P, t)
	local k = sin(t * 9.5)
	local blow = smooth(sin(t * 1.3) * 2 - 0.8)
	P.R = arm(1, 1.32 + 0.09 * k + 0.45 * blow, 0.5)
	P.L = arm(-1, 1.32 - 0.09 * k + 0.45 * blow, 0.5)
	P.T = body(0, 0.1 + 0.04 * blow)
	P.H = head(-0.22, 0)
end }
-- two who talk: DoingK says whose turn comes first; one speaks with a hand, the other listens
L.talk = { f = function(P, t, s, model)
	local first = (model:GetAttribute("DoingK") or 1) == 1
	local turn_ = (t + (if first then 0 else 2.6)) % 5.2
	local k = hold(turn_, 0.35, 2.6, 0.35)
	local beat = sin(t * 6.3 + s * 5) * 0.2 + sin(t * 9.7) * 0.1
	if k > 0.02 then
		P.L = arm(-1, 0.2 + (0.95 + beat) * k, 0.28 * k + beat * 0.4)
		P.R = arm(1, 0.2 + (0.35 - beat * 0.8) * k, 0.2 * k)
		P.H = head(0.05 * k * sin(t * 7.1), 0.12 * sin(t * 1.9))
		P.T = body(0, 0.05 * k, 0.1 * sin(t * 1.6))
	else
		if s > 0.4 then
			crossed(P)
		end
		P.H = head(-0.06 - 0.12 * smooth(sin(t * 2.4) * 3 - 2), 0.05, 0.07)
		P.T = body(0, 0, 0, 0.03)
	end
end }

-- the city's
L.phone = { prop = "phone", hands = true, f = function(P, t)
	P.R = arm(1, 1.22 + 0.02 * sin(t * 7), 0.42)
	P.H = head(-0.36, 0.06 * sin(t * 0.9))
end }
L.film = { prop = "phone", f = function(P, t)
	P.R = arm(1, 1.72 + 0.03 * sin(t * 1.9), 0.2)
	P.L = arm(-1, 1.5, 0.52)
	P.H = head(0.06, -0.06)
	P.T = body(0, -0.05, 0.06 * sin(t * 0.8))
end }
L.shade = { f = function(P, t)
	P.L = arm(-1, 2.34, 0.72, 0.05)
	P.H = head(0.24, 0.3 * rests(t * 0.8))
	P.T = body(0, -0.08)
end }
L.clap = { f = function(P, t)
	local k = sin(t * 15)
	P.R, P.L = arm(1, 1.4, 0.36 + 0.16 * k), arm(-1, 1.4, 0.36 + 0.16 * k)
	P.H = head(0.08, 0)
end }
L.cheer = { f = function(P, t, s)
	local k = abs(sin(t * 5.6 + s))
	P.R = arm(1, 2.5 + 0.45 * k, 0, 0.14)
	P.L = if s > 0.5 then arm(-1, 2.5 + 0.45 * k, 0, 0.14) else arm(-1, 0.5 * k)
	P.T = body(0.34 * k, -0.06)
	P.H = head(0.2, 0)
end }
L.read = { prop = "book", hands = true, f = function(P, t)
	P.R, P.L = arm(1, 1.16, 0.34), arm(-1, 1.16, 0.34)
	P.H = head(-0.34, 0.14 * rests(t * 1.6))
end }
L.eat = { prop = "bun", hands = true, f = function(P, t)
	local k = smooth(sin(t * 2.2) * 2)
	P.L = arm(-1, 0.95 + 1.2 * k, 0.4 + 0.28 * k)
	P.H = head(-0.05 - 0.05 * sin(t * 9) * (1 - k), 0)
end }
L.bench = { legs = true, f = function(P, t, s, model)
	-- (on a seat: SeatY says how high it is over the ground)
	local y = (tonumber(model:GetAttribute("SeatY")) or 1.9) - 2
	-- (they stand before it, SeatBack from where they sit)
	P.T = C(0, 0, tonumber(model:GetAttribute("SeatBack")) or 0) * body(y + 0.05, -0.06 + 0.012 * sin(t * 1.6))
	P.RL, P.LL = leg(1, 1.5, 0.04), leg(-1, 1.5, 0.06)
	P.R, P.L = arm(1, 0.78, 0.1), arm(-1, 0.82, 0.12)
	P.H = head(-0.05, 0.75 * rests(t * 0.55 + s * 6))
end }
L.queue = { f = function(P, t, s)
	local k = rests(t * 0.5 + s * 6)
	P.T = body(0, 0, 0.05 * k, 0.05 * k)
	P.RL, P.LL = leg(1, 0.05 * k, 0.05), leg(-1, -0.05 * k, 0.05)
	P.H = head(-0.02, 0.5 * rests(t * 0.9 + s * 4))
	if s > 0.62 then
		crossed(P)
	elseif s < 0.3 then -- (hands on the hips)
		P.R, P.L = arm(1, 0.1, 0, 0.55), arm(-1, 0.1, 0, 0.55)
	end
end }
L.hide = { legs = true, f = function(P, t)
	kneeling(P, 0.5, -1.15)
	P.R, P.L = arm(1, 2.65, 0.5), arm(-1, 2.65, 0.5)
	P.H = head(-0.45 + 0.03 * sin(t * 21), 0)
end }
L.umbrella = { hands = true, prop = "umbrella", f = function(P, t)
	P.R = arm(1, 1.42 + 0.02 * sin(t * 2.2), 0.2)
end }
L.sweep = { prop = "broom", f = function(P, t)
	local k = sin(t * 2.7)
	P.R, P.L = arm(1, 0.95, 0.35 + 0.3 * k), arm(-1, 1.12, 0.62 - 0.26 * k)
	P.T = body(0, 0.16, 0.24 * k)
	P.H = head(-0.25, -0.1 * k)
end }
-- (a shop window: a hand to the chin, then a step nearer)
L.window = { f = function(P, t, s)
	local k = smooth(sin(t * 0.7 + s * 4) * 2)
	P.T = body(0, 0.1 + 0.12 * k, 0.1 * sin(t * 0.4 + s * 5))
	P.H = head(-0.16 - 0.1 * k, 0.55 * rests(t * 0.6 + s * 7))
	P.R = arm(1, 2.05, 0.62, 0)
	P.L = arm(-1, 0.86, 0.92, 0)
end }
-- (behind a counter: over the goods, a wave to whoever passes, back to the goods)
L.sell = { f = function(P, t, s)
	local round = (t + s * 7) % 7.5
	local call = hold(round, 0.3, 2.3, 0.35)
	local k = sin(t * 3.4)
	P.R = arm(1, 1.02 + 0.12 * k + (1.5 + 0.35 * sin(t * 9)) * call, 0.34 * (1 - call), 0.1 + 0.3 * call)
	P.L = arm(-1, 1.02 - 0.12 * k, 0.4)
	P.T = body(0, 0.16 * (1 - call), 0.18 * sin(t * 0.8))
	P.H = head(-0.24 * (1 - call) + 0.12 * call, 0.4 * rests(t * 0.7 + s * 3))
end }
L.press = { f = function(P, t) -- (a finger on the machine, then down to take what falls out)
	local k = smooth((t - 1.1) * 3)
	P.R = arm(1, 1.55 - 0.5 * k, 0.12)
	P.T = body(-0.15 * k, 0.05 + 0.5 * k)
	P.H = head(-0.05 - 0.2 * k, 0)
end }
-- (two at practice before their guild's door: one comes on with three, the other takes them on both arms,
-- and then the other way round; DoingK says which of the two, the server's clock keeps them together)
L.spar = { legs = true, f = function(P, _, _, model)
	local now = workspace:GetServerTimeNow()
	local k = tonumber(model:GetAttribute("DoingK")) or 1
	local round = now / 2.6
	local n = math.floor(round)
	local x = (round - n) * 3.4 -- (three blows, and a breath)
	local i = math.floor(x)
	local q = x - i
	local hit = if i > 2 then 0 else smooth(q / 0.3) * (1 - smooth((q - 0.44) / 0.42))
	local bob = 0.035 * sin(now * 7.4 + k * 2)
	P.RL, P.LL = leg(1, -0.36 - 0.1 * hit, 0.1), leg(-1, 0.4 + 0.12 * hit, 0.1)
	if (n + k) % 2 == 0 then
		local right = i ~= 1
		P.T = C(0, 0, -0.42 * hit) * body(-0.1 + bob, 0.1 + 0.18 * hit, (if right then 0.55 else -0.5) * hit)
		P.R = arm(1, if right then 1.95 - 0.38 * hit else 2.05, if right then 0.5 - 0.42 * hit else 0.62, 0)
		P.L = arm(-1, if right then 2.05 else 1.95 - 0.38 * hit, if right then 0.62 else 0.5 - 0.42 * hit, 0)
		P.H = head(0.04, (if right then -0.4 else 0.36) * hit)
	else
		P.T = C(0, 0, 0.3 * hit) * body(-0.1 + bob, 0.06 - 0.24 * hit, (if i == 1 then 0.2 else -0.2) * hit)
		P.R = arm(1, 2.02 + 0.12 * hit, 0.62, 0)
		P.L = arm(-1, 2.12 + 0.12 * hit, 0.66, 0)
		P.H = head(-0.08 - 0.1 * hit, 0)
	end
end }
L.puff = { legs = true, f = function(P, t, s) -- (out of breath: bent over, hands on their knees)
	local b = sin(t * 5.2 + s)
	P.T = body(-0.12 + 0.02 * b, 0.6 + 0.05 * b)
	P.R, P.L = arm(1, 0.98, 0.04, 0.12), arm(-1, 0.98, 0.04, 0.12)
	P.RL, P.LL = leg(1, 0.6 + 0.05 * b, 0.12), leg(-1, 0.6 + 0.05 * b, 0.12)
	P.H = head(0.3 + 0.08 * b, 0.35 * rests(t * 0.5 + s * 5))
end }
L.guard = { f = function(P, t, s) -- (somebody at a post: hands together in front, eyes about)
	P.R, P.L = arm(1, 0.52, 0.62), arm(-1, 0.5, 0.6)
	P.RL, P.LL = leg(1, 0, 0.12), leg(-1, 0, 0.12)
	P.H = head(0.02, 0.7 * rests(t * 0.55 + s * 6))
end }

-- ══ ONCE ══ f(P, k, t, s): k from 0 to 1 over dur
local O: any = {}
Poses.ONCE = O
O.roll = { dur = 0.52, legs = true, sharp = true, f = function(P, k)
	local a = smooth(k)
	local down = sin(pi * clamp(k * 1.08, 0, 1))
	P.T = body(-1.3 * smooth(down * 1.5), a * 2 * pi)
	P.RL, P.LL = leg(1, 2.0 * smooth(down * 1.6)), leg(-1, 1.7 * smooth(down * 1.6))
	P.R, P.L = arm(1, 1.7 * down, 0.55 * down), arm(-1, 1.7 * down, 0.55 * down)
	P.H = head(-0.75 * down, 0)
end }
O.brace = { dur = 1.45, legs = true, f = function(P, k, t)
	local jolt = math.exp(-abs(t - 0.75) * 9) * 0.12
	P.T = body(-0.42 - jolt, 0.3 + jolt, -0.3)
	P.RL, P.LL = leg(1, -0.62 + 0.3, 0.12), leg(-1, 0.72 + 0.3, 0.12)
	P.L = arm(-1, 1.5, 0.34)
	P.R = arm(1, -0.5, 0, 0.25)
	P.H = head(0.12, 0.28)
end }
O.taunt = { dur = 1.05, f = function(P, k)
	-- (the weapon on the shield, twice, and a shout)
	local knock = abs(sin(clamp(k * 1.35, 0, 1) * pi * 2))
	P.T = body(-0.16, 0.2, 0.1)
	P.L = arm(-1, 1.36, 0.55)
	P.R = arm(1, 2.35 - 1.0 * knock, -0.1 + 0.75 * knock)
	P.H = head(0.32, 0)
end }
O.point = { dur = 1.9, hands = true, f = function(P, k)
	P.L = arm(-1, 1.56, -0.06)
	P.T = body(0, 0.06, -0.14)
	P.H = head(0.04, if k > 0.42 then 0.95 else -0.05)
end }
O.wave = { dur = 1.7, hands = true, f = function(P, _, t)
	P.L = arm(-1, 2.72, 0, 0.3 + 0.34 * sin(t * 11))
	P.H = head(0.12, 0.1)
end }
O.call = { dur = 1.0, hands = true, f = function(P) -- (a hand beside the mouth)
	P.L = arm(-1, 2.05, 0.42)
	P.H = head(0.2, 0)
	P.T = body(0, 0.1)
end }
O.nod = { dur = 0.8, hands = true, f = function(P, k)
	P.H = head(-0.34 * abs(sin(k * pi * 2)), 0)
end }
O.shrug = { dur = 1.1, hands = true, f = function(P)
	P.R, P.L = arm(1, 0.72, -0.32, 0.3), arm(-1, 0.72, -0.32, 0.3)
	P.H = head(0.05, 0, 0.16)
end }
O.bow = { dur = 1.5, f = function(P, k)
	local d = sin(k * pi)
	P.T = body(0, 0.72 * d)
	P.RL, P.LL = leg(1, 0.72 * d), leg(-1, 0.72 * d)
	P.R, P.L = arm(1, 0.3 * d, 0.1), arm(-1, 0.3 * d, 0.1)
	P.H = head(-0.2 * d, 0)
end }
O.start = { dur = 0.55, sharp = true, f = function(P, k) -- (a start: hands up, half a step back)
	local d = sin(k * pi)
	P.T = body(0.12 * d, -0.24 * d)
	P.R, P.L = arm(1, 1.15 * d, 0.2, 0.25), arm(-1, 1.15 * d, 0.2, 0.25)
	P.H = head(0.16 * d, 0)
end }
O.laugh = { dur = 1.4, hands = true, f = function(P, _, t)
	local k = abs(sin(t * 13)) * 0.06
	P.T = body(k * 0.6, -0.12 + k)
	P.L = arm(-1, 1.05, 0.62)
	P.H = head(0.24 + k, 0)
end }
-- the weapon over the shoulder and away, and out again (the server moves it halfway through)
O.stow = { dur = 0.62, hands = true, f = function(P, k)
	local d = sin(clamp(k * 1.1, 0, 1) * pi)
	P.R = arm(1, 2.95 * d, 0.32 * d)
	P.T = body(0, -0.05 * d, 0.14 * d)
	P.H = head(0, -0.3 * d)
end }
O.draw = { dur = 0.46, hands = true, sharp = true, f = function(P, k)
	local d = 1 - smooth(clamp((k - 0.35) / 0.65, 0, 1))
	P.R = arm(1, 0.7 + 2.2 * d, 0.32 * d)
	P.T = body(-0.08 * (1 - d), 0.1, 0.16 * d)
end }
-- their moves (server/HunterLive/AllyMoves): what the body does with each kind of them
O.gather = { dur = 1.25, legs = true, f = function(P, k, t) -- (held back at the hip, and it shakes)
	local q = sin(t * 41) * 0.018 * k
	P.T = body(-0.26, 0.2 + q, -0.55)
	P.RL, P.LL = leg(1, -0.5 + 0.2, 0.12), leg(-1, 0.62 + 0.2, 0.12)
	P.R = arm(1, -0.85 + q, 0, 0.3)
	P.L = arm(-1, 1.28 + q, 0.35)
	P.H = head(0.12, 0.5)
end }
O.aim = { dur = 1.15, f = function(P, k, t) -- (a string drawn to the cheek)
	P.T = body(0, 0.02, -0.72)
	P.L = arm(-1, 1.62, -0.7 + 0.008 * sin(t * 30))
	P.R = arm(1, 1.55, 0.98 - 0.5 * smooth(k * 2.4), 0.2)
	P.H = head(0.02, 0.68)
end }
O.loose = { dur = 0.42, sharp = true, f = function(P, k)
	local d = 1 - smooth(k)
	P.T = body(0, -0.1 * d, -0.6 * d)
	P.L = arm(-1, 1.62 * d + 0.1, -0.6 * d)
	P.R = arm(1, 1.1 * d, -0.8 * d, 0.5 * d)
	P.H = head(0.04, 0.55 * d)
end }
O.thrust = { dur = 0.46, legs = true, sharp = true, f = function(P, k)
	local d = sin(pi * clamp(k * 1.05, 0, 1)) ^ 0.6
	P.T = body(-0.3 * d, 0.34 * d, 0.5 * d)
	P.RL, P.LL = leg(1, (0.95 + 0.34) * d), leg(-1, (-0.95 + 0.34) * d)
	P.R = arm(1, (1.6 + 0.34) * d, -0.42 * d)
	P.L = arm(-1, -0.8 * d, 0, 0.3 * d)
	P.H = head(0.24 * d, -0.4 * d)
end }
O.raise = { dur = 0.95, f = function(P, k, t)
	local d = hold(t, 0.16, 0.95, 0.3)
	P.T = body(0.05 * d, -0.16 * d, -0.1 * d)
	P.R = arm(1, 3.02 * d, 0.06, 0.1)
	P.L = arm(-1, 0.75 * d, -0.2 * d, 0.5 * d)
	P.H = head(0.42 * d, 0)
end }
O.throw = { dur = 0.52, sharp = true, f = function(P, k)
	local a = smooth(k * 2.1)
	P.T = body(-0.08 * a, -0.18 + 0.52 * a, -0.5 + 0.85 * a)
	P.R = arm(1, 3.35 - 2.5 * a, 0.5 * a)
	P.L = arm(-1, 1.35 * (1 - a), 0.1, 0.2)
	P.H = head(0.1, 0.35 * (1 - a))
end }
O.push = { dur = 0.66, sharp = true, f = function(P, k)
	local d = smooth(k * 3.4)
	P.T = body(-0.06 * d, -0.1 + 0.36 * d)
	P.R = arm(1, 1.05 + 0.75 * d, 0.62 * (1 - d) + 0.04)
	P.L = arm(-1, 1.05 + 0.75 * d, 0.62 * (1 - d) + 0.04)
	P.H = head(0.12, 0)
end }
O.slam = { dur = 0.56, legs = true, sharp = true, f = function(P, k)
	local a = smooth(k * 2.5)
	local lean = -0.22 + 0.98 * a
	P.T = body(-0.52 * a, lean)
	P.RL, P.LL = leg(1, lean + 0.42 * a, 0.12), leg(-1, lean - 0.6 * a, 0.12)
	P.R, P.L = arm(1, 3.15 - 2.0 * a, 0.2), arm(-1, 3.15 - 2.0 * a, 0.3)
	P.H = head(-0.1 + 0.3 * a, 0)
end }
O.spin = { dur = 0.5, legs = true, sharp = true, f = function(P, k)
	local d = sin(pi * k)
	P.T = body(-0.2 * d, 0.14 * d, 2 * pi * smooth(k * 1.08))
	P.RL, P.LL = leg(1, 0.35 * d, 0.3 * d), leg(-1, -0.35 * d, 0.3 * d)
	P.R, P.L = arm(1, 0.35 * d, 0, 1.5 * d), arm(-1, 0.2 * d, 0, 1.15 * d)
	P.H = head(0.02, 0.3 * d)
end }
O.leap = { dur = 0.72, legs = true, f = function(P, k, t)
	local d = hold(t, 0.14, 0.72, 0.16)
	P.T = body(0, -0.16 * d)
	P.RL, P.LL = leg(1, 1.05 * d), leg(-1, -0.62 * d)
	P.R, P.L = arm(1, 3.0 * d, 0.12), arm(-1, 2.3 * d, 0, 0.35 * d)
	P.H = head(-0.18 * d, 0)
end }
O.ram = { dur = 1.35, sharp = true, f = function(P) -- (shoulder first; the legs run as they run)
	P.T = body(-0.16, 0.46, -0.5)
	P.L = arm(-1, 1.35, 0.72)
	P.R = arm(1, -0.65, 0, 0.32)
	P.H = head(0.34, 0.44)
end }
O.plant = { dur = 0.85, legs = true, f = function(P, k, t)
	kneeling(P, 0.42 * hold(t, 0.16, 0.85, 0.2), -0.94 * hold(t, 0.16, 0.85, 0.24))
	P.R, P.L = arm(1, 1.0, 0.16), arm(-1, 0.7, 0.1)
	P.H = head(-0.2, 0)
end }

-- (how somebody stands who has nothing to do: at a post, or like anybody who waits)
Poses.STAND = { ["Police Officer"] = "guard", ["Association Staff"] = "guard" }

-- WHOSE MOVE: the ones who come with you use the same moves as you (server/HunterLive/AllyMoves), under
-- an id below every player's. Their body, for client/SkillFx and client/PlayFx
local bodies: { [number]: Model } = setmetatable({}, { __mode = "v" }) :: any
function Poses.body(id: any): Model?
	if type(id) ~= "number" or id > -1000 then
		return nil
	end
	local had = bodies[id]
	if had and had.Parent then
		return had
	end
	local world = workspace:FindFirstChild("BitLevelingLive")
	local folder = world and world:FindFirstChild("LiveNPCs")
	for _, m in if folder then folder:GetChildren() else {} do
		if m:GetAttribute("CastId") == id then
			bodies[id] = m :: any
			return m :: any
		end
	end
	return nil
end
-- on Low one move of theirs is drawn at a time: the one that went off first, until it is done
local shown: any, shownUntil = nil, 0
function Poses.quiet(d: any): boolean
	if not d.n or not (d.fx == "play" or d.fx == "ability" or d.fx == "abilityTick") then
		return false
	end
	local ok, tier = pcall(function()
		return (require(script.Parent:WaitForChild("CombatFx")) :: any).tier()
	end)
	if not ok or tier ~= "low" then
		return false
	end
	local now = os.clock()
	if shown ~= d.n and now < shownUntil then
		return true
	end
	shown = d.n
	shownUntil = math.max(if shown == d.n then shownUntil else 0, now + clamp(tonumber(d.left) or 0.9, 0.9, 5))
	return false
end

function Poses.mine(id: any): boolean
	return id ~= nil and O[id] ~= nil
end

-- ══ WHAT THEY HOLD ══ small and round; on the client only, gone with the act
local function bit(model: Instance, limb: BasePart, props: any, at: CFrame): BasePart
	local p = Instance.new("Part")
	p.Name = "Held"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, false, true, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Shape = props.shape or Enum.PartType.Block
	p.Size, p.Color, p.Material = props.size, props.color, props.material or Enum.Material.SmoothPlastic
	p.Transparency = props.clear or 0
	if props.round then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	end
	p.CFrame = limb.CFrame * at
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = limb, p, at
	w.Parent = p
	p.Parent = model
	return p
end
local RGB = Color3.fromRGB
local UP = A(0, 0, pi / 2) -- (a cylinder stands along the arm)
local CLOTHS = { RGB(178, 52, 60), RGB(52, 92, 168), RGB(46, 128, 98), RGB(214, 176, 74), RGB(96, 72, 142), RGB(44, 48, 58) }
Poses.PROP = {
	flask = function(m: any, armOf: any)
		local a = armOf("Left Arm")
		return a and {
			bit(m, a, { shape = Enum.PartType.Cylinder, size = Vector3.new(0.62, 0.46, 0.46), color = RGB(120, 128, 138), material = Enum.Material.Metal }, C(0, -1.02, -0.42) * UP),
			bit(m, a, { shape = Enum.PartType.Cylinder, size = Vector3.new(0.2, 0.2, 0.2), color = RGB(74, 58, 44) }, C(0, -0.62, -0.42) * UP),
		}
	end,
	phone = function(m: any, armOf: any)
		local a = armOf("Right Arm")
		return a and {
			bit(m, a, { size = Vector3.new(0.44, 0.09, 0.82), color = RGB(22, 24, 30), material = Enum.Material.Glass }, C(0, -1.06, -0.18) * A(-0.2, 0, 0)),
			bit(m, a, { size = Vector3.new(0.37, 0.03, 0.7), color = RGB(176, 214, 255), material = Enum.Material.Neon, clear = 0.25 }, C(0, -1.01, -0.18) * A(-0.2, 0, 0)),
		}
	end,
	book = function(m: any, armOf: any)
		local a = armOf("Left Arm")
		return a and {
			bit(m, a, { size = Vector3.new(0.86, 0.1, 0.62), color = RGB(118, 52, 48), material = Enum.Material.Fabric }, C(0.42, -1.05, -0.1) * A(-0.5, 0.3, 0)),
			bit(m, a, { size = Vector3.new(0.78, 0.06, 0.55), color = RGB(240, 234, 216) }, C(0.42, -0.98, -0.1) * A(-0.5, 0.3, 0)),
		}
	end,
	bun = function(m: any, armOf: any)
		local a = armOf("Left Arm")
		return a and { bit(m, a, { round = true, size = Vector3.new(0.52, 0.4, 0.52), color = RGB(214, 158, 92) }, C(0, -1.12, -0.2)) }
	end,
	umbrella = function(m: any, armOf: any, s: number)
		local a = armOf("Right Arm")
		local color = CLOTHS[math.floor(s * #CLOTHS) + 1] or CLOTHS[1]
		-- (the arm points ahead: its own forward is up)
		local top = C(0, -1, -0.1) * A(-1.42, 0, 0)
		return a and {
			bit(m, a, { shape = Enum.PartType.Cylinder, size = Vector3.new(3.3, 0.11, 0.11), color = RGB(60, 52, 48) }, top * C(0, 1.35, 0) * UP),
			bit(m, a, { round = true, size = Vector3.new(5, 1.25, 5), color = color, material = Enum.Material.Fabric }, top * C(0, 2.75, 0)),
			bit(m, a, { round = true, size = Vector3.new(0.22, 0.4, 0.22), color = RGB(60, 52, 48) }, top * C(0, 3.45, 0)),
		}
	end,
	broom = function(m: any, armOf: any)
		local a = armOf("Right Arm")
		local base = C(0, -1, 0) * A(-0.72, 0, 0)
		return a and {
			bit(m, a, { shape = Enum.PartType.Cylinder, size = Vector3.new(4.2, 0.13, 0.13), color = RGB(176, 138, 88), material = Enum.Material.Wood }, base * C(0, -0.7, 0) * UP),
			bit(m, a, { round = true, size = Vector3.new(0.9, 0.9, 0.42), color = RGB(206, 176, 96), material = Enum.Material.Fabric }, base * C(0, -2.85, 0)),
		}
	end,
}
local function put(r: any, model: any, id: string?, s: number)
	if r.held == id then
		return
	end
	for _, p in r.heldParts or {} do
		p:Destroy()
	end
	r.held, r.heldParts = id, nil
	local make = id and Poses.PROP[id]
	if make then
		local ok, list = pcall(make, model, function(name: string)
			return model:FindFirstChild(name)
		end, s)
		r.heldParts = if ok then list else nil
	end
end

local KEYS = { "R", "L", "RL", "LL", "T", "H" }
local function lay(B: any, P: any, w: number, legs: boolean)
	for _, k in KEYS do
		local want = P[k]
		if want and (legs or (k ~= "RL" and k ~= "LL")) then
			B[k] = if w >= 0.995 then want else B[k]:Lerp(want, w)
			-- (how far an arm is taken: what it holds is somebody else's to know, client/NpcArms)
			if k == "R" then
				B.wR = math.max(B.wR or 0, w)
			elseif k == "L" then
				B.wL = math.max(B.wL or 0, w)
			end
		end
	end
end
local function seed(model: any): number
	local h = 7
	local n = model.Name .. tostring(model:GetAttribute("Seed") or "")
	for i = 1, #n do
		h = (h * 31 + string.byte(n, i)) % 9973
	end
	return h / 9973
end
local scratch: any = {}
local EYES = { drink = true, wipe = true, check = true, help = true, mend = true, hide = true, stretch = true, press = true }

-- `now`: the server's clock, as DoingAt and ActionAt are written
function Poses.over(r: any, model: any, B: any, dt: number, now: number, speed: number)
	local s = r.seed
	if not s then
		-- (many share a name: where they first stood makes them their own person)
		local at = r.root.CFrame.Position
		s = (seed(model) + (abs(at.X) * 0.317 + abs(at.Z) * 0.173)) % 1
		r.seed = s
	end
	-- the head turns to what they look at
	local at = model:GetAttribute("LookAt")
	if type(at) == "number" then
		local who = Players:GetPlayerByUserId(at)
		local eyes = who and who.Character and who.Character:FindFirstChild("Head")
		at = eyes and eyes.CFrame.Position
	end
	local yaw, up = 0, 0
	if at then
		local p = r.root.CFrame:PointToObjectSpace(at)
		if p.Z < 0.4 * abs(p.X) then
			yaw = clamp(math.atan2(-p.X, -p.Z), -1.2, 1.2)
			up = clamp(math.atan2(p.Y - 1.4, math.sqrt(p.X * p.X + p.Z * p.Z)), -0.5, 0.6)
		end
	end
	if at or (r.lookW or 0) > 0.01 then
		local k = 1 - math.exp(-dt * 7)
		r.lookYaw = (r.lookYaw or 0) + (yaw - (r.lookYaw or 0)) * k
		r.lookUp = (r.lookUp or 0) + (up - (r.lookUp or 0)) * k
		r.lookW = (r.lookW or 0) + ((if at then 1 else 0) - (r.lookW or 0)) * k
	end
	-- what goes on: in over a third of a second, out as fast; from one to another through standing
	local act = model:GetAttribute("Doing")
	local def = act and L[act]
	local want = if def and (def.hands or speed < 2.2) then act else nil
	local since = now - (model:GetAttribute("ActionAt") or -10)
	-- (nothing to do, and hands free: nobody stands like a post for long)
	r.calm = if speed < 0.4 and since > 4 then (r.calm or 0) + dt else 0
	if not want and r.calm > 2 + s * 2 and (not model:GetAttribute("WeaponBase") or model:GetAttribute("Sheathed")) then
		want = Poses.STAND[model.Name] or "queue"
	end
	local w = r.actW or 0
	if want ~= r.act then
		w -= dt / 0.24
		if w <= 0 then
			w, r.act, r.actT = 0, want, now
			r.prop = want and L[want].prop
			put(r, model, r.prop or r.second and L[r.second].prop, s)
		end
	elseif want then
		w = math.min(1, w + dt / 0.32)
	end
	r.actW = w
	if r.act and w > 0 then
		table.clear(scratch)
		L[r.act].f(scratch, math.max(0, now - (r.act == act and model:GetAttribute("DoingAt") or r.actT or now)), s, model)
		lay(B, scratch, smooth(w), speed < 2.2)
	end
	-- the hands alone: a phone on a bench, a book on the way
	local second = model:GetAttribute("Hands")
	if second and not (L[second] and L[second].hands) then
		second = nil
	end
	local w2 = r.handW or 0
	if second ~= r.second then
		w2 -= dt / 0.24
		if w2 <= 0 then
			w2, r.second, r.secondT = 0, second, now
			put(r, model, r.prop or second and L[second].prop, s)
		end
	elseif second then
		w2 = math.min(1, w2 + dt / 0.32)
	end
	r.handW = w2
	if r.second and w2 > 0 then
		table.clear(scratch)
		L[r.second].f(scratch, now - (r.secondT or now) + s * 9, s, model)
		-- (who walks with an umbrella looks where they go; who reads looks down)
		scratch.T = nil
		lay(B, scratch, smooth(w2), false)
	end
	-- (the look goes over what they do, but for the work that needs their eyes)
	if (r.lookW or 0) > 0.01 and not (r.act and w > 0.5 and EYES[r.act]) then
		B.H = B.H:Lerp(B.T.Rotation:Inverse():Lerp(A(0, 0, 0), 0.4) * head(r.lookUp, r.lookYaw), r.lookW)
	end
	-- once
	local once = O[model:GetAttribute("ActionPose") or ""]
	if once then
		local t = since
		if t >= 0 and t < once.dur then
			table.clear(scratch)
			once.f(scratch, t / once.dur, t, s)
			local inn = if once.sharp then 0.06 else 0.15
			local e = smooth(t / inn) * (1 - smooth((t - (once.dur - 0.16)) / 0.16))
			-- (a roll takes the legs whatever they were doing; anything else leaves a runner's alone)
			lay(B, scratch, e, once.sharp and once.legs or speed < 4)
		end
	end
end

return Poses
