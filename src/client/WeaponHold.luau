--!strict
--[[
	HOW A WEAPON IS CARRIED WHILE NOBODY IS FIGHTING (BitLeveling, client; client/PlayerAnim asks every frame).
	(The owner: "Make sure the weapons are held properly aswell all weapons spears swordsetc".) In a fight each
	family has its stance. Between fights it was a third of that stance over a hanging arm, so a sword or a
	lance stuck straight out in front like a pointing stick. Now each is carried the way somebody who knows it
	would, standing, running and at a full sprint:

	  low       a one-handed blade, an axe, a mace: down at the side, its tip just off the floor; on the run
	            it trails behind
	  pair      the same in both hands
	  shoulder  a greatsword, a hammer, a scythe: on the right shoulder, one hand on it; in a sprint it trails
	  plant     a spear, a halberd, a staff: upright, its butt on the floor; on the run level at the side
	  couch     a lance: upright in the fist; on the run couched, its point ahead
	  point     a wand, a scepter, a fan, a hand crossbow: at the side, pointing at the floor ahead
	  rifle     an arbalest: across the body in both hands, its nose down
	  held      an orb, a book, a harp: on the raised fist in front of the chest; a bell, a lantern hangs
	            from it (upright whatever the arm does: PlayerAnim's wrist, in a fight too)
	  bow       in the left hand at the side, its string to the body
	  shield    the shield at the side, the sword low; phalanx: beside it a spear, planted
	  arms      tonfas, throwing rings, an armshield: on the forearms, as they were made
	  small     a knife or a star to throw: as it was made, the arm hanging
	  fists     worn: the arms are the walk's own

	A way is { still, go, fast? }: standing (and a slow walk), a run, a sprint. Each: ra / la the arm's turn
	(degrees, client/PlayerAnim's own: { fwd, out, twist }; none: the walk's own swing), aim { pitch, yaw }
	where the tip points, swing how much of the walk's swing the weapon's arm keeps, two the other hand on it.
		WeaponHold.wayOf(family, grips, kind) -> its name
		WeaponHold.pose(p, way, arms, w, go, fast, moving)     into the frame's pose p, weighted w
		WeaponHold.settle(d, hand, tip, tail, floor)           a direction turned so neither end is under the floor
]]
local WeaponHold = {}

WeaponHold.LIFT = 0.42 -- (on the shoulder it lies on the arm's top, this far over the middle of the fist: Hunter/GripRoom.LIFT)

local BACK = -168 -- (behind and a little down: past the feet, under the sky)
local WAYS: { [string]: any } = {
	low = {
		still = { ra = { 4, 9, 0 }, aim = { -52, 10 }, swing = 0.4 },
		go = { ra = { -26, 13, 0 }, aim = { BACK, 8 }, swing = 0.3 },
		fast = { ra = { -44, 15, 0 }, aim = { BACK, 8 }, swing = 0.12 },
	},
	pair = {
		still = { ra = { 4, 11, 0 }, la = { 4, 11, 0 }, aim = { -50, 16 }, swing = 0.4 },
		go = { ra = { -28, 15, 0 }, la = { -28, 15, 0 }, aim = { BACK, 10 }, swing = 0.3 },
		fast = { ra = { -48, 17, 0 }, la = { -48, 17, 0 }, aim = { BACK, 10 }, swing = 0.1 },
	},
	shoulder = {
		still = { ra = { 58, 4, 0 }, aim = { 128, 4 }, swing = 0.06, rest = 1 },
		go = { ra = { 70, 4, 0 }, aim = { 128, 4 }, swing = 0.08, rest = 1 },
		fast = { ra = { 4, 16, 0 }, aim = { BACK + 360, 8 }, swing = 0.1 }, -- (over the shoulder and down behind; the arm a little ahead, or a scythe's long end runs through it)
	},
	plant = {
		still = { ra = { 46, 12, 0 }, aim = { 88, 2 }, swing = 0.1, plant = 1 },
		go = { ra = { 2, 11, 0 }, aim = { 7, 0 }, swing = 0.3 },
		fast = { ra = { -8, 13, 0 }, aim = { 10, 0 }, swing = 0.2 },
	},
	couch = {
		still = { ra = { 44, 10, 0 }, aim = { 86, 3 }, swing = 0.1, upright = true },
		go = { ra = { 12, 9, 0 }, aim = { 5, -3 }, swing = 0.12 },
		fast = { ra = { 32, 10, 0 }, aim = { 2, -3 }, swing = 0.08 },
	},
	point = {
		still = { ra = { 8, 9, 0 }, aim = { -42, 6 }, swing = 0.6 },
		go = { ra = { -6, 12, 0 }, aim = { -34, 8 }, swing = 0.55 },
		fast = { ra = { -34, 14, 0 }, aim = { BACK, 8 }, swing = 0.25 },
	},
	rifle = {
		still = { ra = { 12, -10, 0 }, aim = { -24, -34 }, swing = 0.05, two = 1 },
		go = { ra = { 20, -12, 0 }, aim = { -8, -38 }, swing = 0.1, two = 1 },
	},
	held = {
		still = { ra = { 58, 4, 0 }, swing = 0.12 },
		go = { ra = { 62, 6, 0 }, swing = 0.12 },
		fast = { ra = { 88, 6, 0 }, swing = 0.08 }, -- (the body leans: the arm has to come up more to stay as high)
	},
	heldpair = {
		still = { ra = { 54, 8, 0 }, la = { 54, 8, 0 }, swing = 0.12 },
		go = { ra = { 60, 10, 0 }, la = { 60, 10, 0 }, swing = 0.12 },
		fast = { ra = { 86, 12, 0 }, la = { 86, 12, 0 }, swing = 0.08 },
	},
	bow = {
		still = { la = { 8, 11, 0 }, aim = { 64, 6 }, swing = 0.4 },
		go = { la = { -4, 13, 0 }, aim = { 34, 6 }, swing = 0.35 },
		fast = { la = { -30, 14, 0 }, aim = { 24, 6 }, swing = 0.15 },
	},
	shield = {
		still = { ra = { 4, 9, 0 }, la = { 16, 8, 0 }, aim = { -50, 8 }, swing = 0.35 },
		go = { ra = { -22, 13, 0 }, la = { 42, -2, 0 }, aim = { BACK, 8 }, swing = 0.2 },
		fast = { ra = { -40, 15, 0 }, la = { 34, 4, 0 }, aim = { BACK, 8 }, swing = 0.12 },
	},
	phalanx = {
		still = { ra = { 46, 12, 0 }, la = { 16, 8, 0 }, aim = { 88, 2 }, swing = 0.1, plant = 1 },
		go = { ra = { 2, 11, 0 }, la = { 42, -2, 0 }, aim = { 7, 0 }, swing = 0.2 },
		fast = { ra = { -8, 13, 0 }, la = { 34, 4, 0 }, aim = { 10, 0 }, swing = 0.12 },
	},
	arms = {
		still = { ra = { 6, 11, 0 }, la = { 6, 11, 0 }, swing = 0.5 },
		go = { ra = { 18, 12, 0 }, la = { 18, 12, 0 }, swing = 0.6 },
	},
	small = {
		still = { ra = { 6, 8, 0 }, swing = 0.7 },
		go = { ra = { 0, 10, 0 }, swing = 0.7 },
	},
	fists = {},
}
WeaponHold.WAYS = WAYS

local OF_KIND = {
	blade = "low", heavy = "low", dagger = "low", dual = "pair", twohand = "shoulder", spear = "plant", staff = "plant", lance = "couch",
	wand = "point", focus = "held", bow = "bow", shield = "shield", thrown = "small", fists = "fists",
}
local OF_FAMILY = { warclub = "shoulder", parasol = "shoulder", daggers = "pair", sai = "pair", karambit = "pair", arbalest = "rifle", javelin = "plant", shieldspear = "phalanx", tonfa = "arms", chakram = "arms", spikeshield = "arms", twinorbs = "heldpair" }
function WeaponHold.wayOf(family: string?, grip: any?, kind: string?): string
	local own = family and (OF_FAMILY :: any)[family]
	if own then
		return own
	end
	if grip and grip.hold == "dual" then
		return if grip.stance == "focus" then "heldpair" else "pair"
	end
	return (OF_KIND :: any)[(grip and grip.stance) or kind or "blade"] or "low"
end

-- how much of each: standing, running, sprinting
local function mix(way: any, go: number, fast: number): { any }
	local f = if way.fast then fast else 0
	local g = math.max(0, go - f)
	return { { way.still, 1 - g - f }, { way.go, g }, { way.fast, f } }
end
local ARMS = { "ra", "la" }
function WeaponHold.pose(p: any, way: any, arms: any, w: number, go: number, fast: number, moving: number)
	if w < 0.001 or not way or not way.still then
		return
	end
	local parts = mix(way, go, fast)
	local two, rest, plant = 0, 0, 0
	for _, arm in ARMS do
		local x, y, z, share, swing = 0, 0, 0, 0, 0
		for _, part in parts do
			local k, a = part[2], part[1] and part[1][arm]
			if k > 0 and a then
				x += a[1] * k
				y += a[2] * k
				z += a[3] * k
				swing += part[1].swing * k
				share += k
			end
		end
		if share > 0 then
			-- (what the walk swings this arm, kept in part; and what the pose had, as far as this doesn't hold it)
			local own, walk = p[arm], arms[arm]
			local k = w * share
			own[1] = own[1] * (1 - k) + (x + walk[1] * swing) * w
			own[2] = own[2] * (1 - k) + (y + walk[2] * swing) * w
			own[3] = own[3] * (1 - k) + (z + walk[3] * swing) * w
		end
	end
	-- (from ahead to behind the tip goes round the side, never down through the floor)
	local behind = 0
	for _, part in parts do
		if part[1] and part[1].aim and part[1].aim[1] == BACK then
			behind += part[2]
		end
	end
	local round = 78 * 4 * behind * (1 - behind)
	for _, part in parts do
		local k, s = part[2], part[1]
		if k > 0 and s then
			if s.aim then
				local pitch = s.aim[1]
				p.aim[1] += pitch * k * w
				p.aim[2] += k * w
				p.aim[3] = (p.aim[3] or 0) + (s.aim[2] + round) * k * w
				p.aimL[1] += pitch * k * w
				p.aimL[2] += k * w
				p.aimL[3] = (p.aimL[3] or 0) + (s.aim[2] + round) * k * w
			end
			two += (s.two or 0) * k
			rest += (s.rest or 0) * k
			plant += (s.plant or 0) * k
		end
	end
	p.twoHand = (p.twoHand or 1) * (1 - w * (1 - two))
	p.pull = 1 - w * (1 - two)
	p.rest = rest * w
	p.prop = plant * w * (1 - moving)
	p.easy = w
	p.upright = way.still.upright -- (in the fist, its thick end beside the arm: the arm makes room, client/PlayerAnim)
end

-- NEITHER END UNDER THE FLOOR: `d` (a unit direction, the body's own space) tipped up or down as far as it
-- takes. hand: where the fist is; tip and tail: how far the weapon reaches past it, ahead and behind
function WeaponHold.settle(d: Vector3, hand: Vector3, tip: number, tail: number, floor: number): Vector3
	local y = d.Y
	if tip > 0.1 then
		y = math.max(y, math.min(0.3, (floor + 0.2 - hand.Y) / tip))
	end
	if tail > 0.1 and y > 0 then
		y = math.min(y, math.max(0.2, (hand.Y - floor - 0.02) / tail))
	end
	if math.abs(y - d.Y) < 1e-4 then
		return d
	end
	local flat = Vector3.new(d.X, 0, d.Z)
	flat = if flat.Magnitude > 0.02 then flat.Unit else Vector3.new(0, 0, -1)
	return flat * math.sqrt(math.max(0, 1 - y * y)) + Vector3.new(0, y, 0)
end

return WeaponHold
