--!native
--!optimize 2
--[[
	THE HUNTER IN A FILM (client/Films): R6, blocky, in the player's own clothes and with their own weapon.
		local hunter = Hunter.new(kit, POSES, o)      POSES = { { time, { joint = degrees } } ... }: one smooth line a joint
		hunter.at(root CFrame, t, more?) -> { torso, head, left, right, leftLeg, rightLeg, weapon }    also set on the kit
	Joints, in degrees; what isn't named is at rest:
		rx whole body back(+)/forward(-) · rz to its left(+) · ty the chest round to its left(+), the legs stay
		la ra arms forward · ls rs arms out · lc rc arms across the body · ll rl legs forward · lo ro legs out · hx head up · hy head to its left
		wx the weapon's point: 0 straight ahead of the arm, 90 along it · wz round the arm
	o.draw      when the weapon leaves the back (else it is in the hand all along)
	hunter.hold: what kind of weapon it is ("one" "two" "pole" "dual" "shield" "fist" "bow" "focus" "thrown")
	hunter.tip, hunter.grip, hunter.fist   places, after at()
	hunter.pose(root, t, more?)   the same table as at(), only worked out: where a blade was a moment ago
]]
local F = require(script.Parent:WaitForChild("FilmMath"))
local V, CF = Vector3.new, CFrame.new
local A = CFrame.Angles
local rad = math.rad
local Hunter = {}
Hunter.STILL = { rx = 0, rz = 0, ty = 0, la = 2, ra = 4, ls = 4, rs = 4, lc = 0, rc = 0, ll = 0, rl = 0, lo = 2, ro = 2, hx = 0, hy = 0, wx = 12, wz = 0 }

function Hunter.new(kit: any, poses: { any }, o: any?): any
	o = o or {}
	local P: any = {}
	for joint, still in Hunter.STILL do
		local keys = {}
		for _, p in poses do
			local x = p[2][joint]
			table.insert(keys, { p[1], if x == nil then still else x })
		end
		P[joint] = F.at(keys)
	end
	local gear = if kit.gear then kit:gear() else nil
	local long, tail = if gear then gear.tip else 3.4, if gear then gear.tail else 0.6
	local Q: any = { P = P, hold = gear and gear.hold or "one", long = long, armed = long > 0.5 }
	-- across the back: its middle between the shoulders (a pole's too), a blade's hilt over the right one
	local mid = math.max(0, (long - tail) / 2 - 1.25)
	local BACK = CF(0.82, 0.95, 0.66) * A(0, 0, rad(142)) * A(0, rad(4), 0) * CF(0, -mid * (if gear and gear.hold == "pole" then 1 else 0.35), 0)
	local BACKL = CF(-0.82, 0.95, 0.74) * A(0, 0, rad(-142)) * A(0, rad(4), 0)
	-- (where everything of him would be at that second: sums only, nothing is moved by it)
	function Q.pose(root: CFrame, t: number, more: any?): any
		more = more or {}
		local function a(j: string): number
			return P[j](t) + (more[j] or 0)
		end
		local hips = root * A(0, 0, rad(a("rz"))) * A(rad(a("rx")), 0, 0)
		local twist = a("ty")
		-- (the chest turns about its own middle; the legs hang from hips that hardly turn with it)
		local torso = hips * A(0, rad(twist), 0)
		local low = hips * A(0, rad(twist * 0.18), 0)
		local head = torso * CF(0, 1, 0) * A(rad(a("hx")), rad(a("hy")), 0) * CF(0, 0.5, 0)
		local function arm(s: number, p: string, q: string, c: string): CFrame
			return torso * CF(s, 0.5, 0) * A(0, rad(s * a(c)), 0) * A(0, 0, s * rad(a(q))) * A(rad(a(p)), 0, 0) * CF(s * 0.5, -0.5, 0)
		end
		local function leg(s: number, p: string, q: string): CFrame
			return low * CF(s * 0.5, -1, 0) * A(0, 0, s * rad(a(q))) * A(rad(a(p)), 0, 0) * CF(0, -1, 0)
		end
		local L: any = { torso = torso, head = head, left = arm(-1, "la", "ls", "lc"), right = arm(1, "ra", "rs", "rc"), leftLeg = leg(-1, "ll", "lo"), rightLeg = leg(1, "rl", "ro") }
		local k = if o.draw then F.ease.io(F.span(o.draw, o.draw + 0.09, t)) else 1
		local function hold(hand: CFrame, back: CFrame, s: number): CFrame
			local inHand = hand * CF(0, -1, 0) * A(0, rad(s * a("wz")), 0) * A(rad(-90 - a("wx")), 0, 0)
			return if k <= 0 then torso * back elseif k >= 1 then inHand else (torso * back):Lerp(inHand, k)
		end
		if Q.armed then
			L.weapon = hold(L.right, BACK, 1)
		end
		if gear and gear.left then
			L.weaponL = hold(L.left, BACKL, -1)
		end
		return L
	end
	function Q.at(root: CFrame, t: number, more: any?): any
		local L = Q.pose(root, t, more)
		kit:body(L)
		Q.limbs = L
		Q.fist = (L.right * CF(0, -1, 0)).Position
		-- (with nothing to point, his fist is the end of him)
		Q.grip = L.weapon or L.right * CF(0, -1, 0)
		Q.tip = if L.weapon then L.weapon * V(0, long, 0) else L.right * V(0, -1.1, 0)
		return L
	end
	return Q
end
return Hunter
