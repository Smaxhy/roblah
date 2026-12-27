--[[
	HOLSTERS (BitLeveling): where a weapon sits on the body when it is put away, whatever body it is.
	Hunter/WeaponGrips.CARRY says the place and the way it points; this lays it down there: the
	weapon is brought in until it TOUCHES what is really on the back or the hip (a slim or a heavy
	build, a coat, a pack, a cape, a quiver, the shield already there), then tipped the few degrees
	that let it lie along a cape's fall instead of standing off it. So nothing floats and nothing
	sinks in, for every weapon and every outfit.

	WeaponModels fits each weapon once when it is put in the hand (against the bare body) and again,
	against everything worn, each time it is put away (WeaponModels.sheathe).

		Holsters.solids(model, side?)          what is on the body: boxes in the Torso's space
		Holsters.fit(slot, axis, flat, boxes, solids) -> C0 (the wrist in the Torso's space), gap
			boxes: the weapon's own { cf, half } in the wrist's space (all: and what floats round it)
]]

local Holsters = {}

export type Box = { cf: CFrame, half: Vector3 }

local LIMBS = { Torso = true, Head = true, ["Right Leg"] = true, ["Left Leg"] = true }
-- never something to lie on: hair, the face, light effects, what hangs in front or swings about
local SKIP = { "Hair", "Face", "Braid", "Weapon", "Aura", "Halo", "Wing", "Tail", "Scarf" }
local THIN = 0.04
local FLOOR = -2.9 -- (the feet are at -3 in the Torso's space)
local ARM_END = -0.94 -- (the arms' ends are at -1)

local function skipped(name: string): boolean
	for _, s in SKIP do
		if string.sub(name, 1, #s) == s then
			return true
		end
	end
	return false
end

-- a cape's box is all the air under its fall: the cloth itself runs from the shoulders to its hem
local function fall(cf: CFrame, half: Vector3): Box
	local top = Vector3.new(cf.X, cf.Y + half.Y, math.min(cf.Z + half.Z, 0.62))
	local low = Vector3.new(cf.X, cf.Y - half.Y, cf.Z + half.Z - 0.06)
	local d = top - low
	local up = d.Unit
	local right = Vector3.new(1, 0, 0)
	return { cf = CFrame.fromMatrix((top + low) / 2, right, up, right:Cross(up)), half = Vector3.new(half.X * 0.94, d.Magnitude / 2, 0.06) }
end

function Holsters.solids(model: Model, bare: boolean?): { Box }
	local torso = model:FindFirstChild("Torso")
	local out: { Box } = {}
	if not (torso and torso:IsA("BasePart")) then
		return out
	end
	local inv = torso.CFrame:Inverse()
	-- (the limbs where the body stands straight: a stride under way when it's put away doesn't matter)
	table.insert(out, { cf = CFrame.new(), half = Vector3.new(1, 1, 0.5) })
	table.insert(out, { cf = CFrame.new(0.5, -2, 0), half = Vector3.new(0.5, 1, 0.5) })
	table.insert(out, { cf = CFrame.new(-0.5, -2, 0), half = Vector3.new(0.5, 1, 0.5) })
	table.insert(out, { cf = CFrame.new(0, 1.5, 0), half = Vector3.new(0.6, 0.6, 0.62) })
	if bare then
		return out
	end
	local legR, legL = model:FindFirstChild("Right Leg"), model:FindFirstChild("Left Leg")
	for _, p in model:GetChildren() do
		if not p:IsA("BasePart") or p:IsA("MeshPart") or p:GetAttribute("WorldPiece") or LIMBS[p.Name] then
			continue
		end
		local worn = p:GetAttribute("WeaponPiece")
		local w = p:FindFirstChildWhichIsA("WeldConstraint") or p:FindFirstChildWhichIsA("Weld")
		local on = w and (if w.Part0 == p then w.Part1 else w.Part0)
		if on == nil or (skipped(p.Name) and not worn) then
			continue
		end
		local rel: CFrame
		if on == torso then
			rel = inv * p.CFrame
		elseif not worn and (on == legR or on == legL) then
			rel = CFrame.new(if on == legR then 0.5 else -0.5, -2, 0) * on.CFrame:ToObjectSpace(p.CFrame)
		else
			continue
		end
		local h = p.Size / 2
		local a, b = math.min(h.X, h.Y, h.Z), math.max(h.X, h.Y, h.Z)
		if h.X + h.Y + h.Z - a - b < 0.1 then
			continue -- (a cord, a seam, a button)
		end
		if (p:GetAttribute("KitOnly") or p:GetAttribute("OutfitShape")) and h.Z > 0.16 and h.Y > 0.9 and rel.Z > 0.3 then
			table.insert(out, fall(rel, h))
		else
			table.insert(out, { cf = rel, half = h })
		end
	end
	return out
end

-- a solid made ready for lines along `d`: its axes and half sizes as plain numbers, and how far each
-- axis runs along d (an attach fits a weapon in a fraction of a millisecond this way)
local function ready(b: Box, d: Vector3): { number }
	local c, r, u, l = b.cf.Position, b.cf.RightVector, b.cf.UpVector, b.cf.LookVector
	local h = b.half
	return { c.X, c.Y, c.Z, r.X, r.Y, r.Z, h.X, r:Dot(d), u.X, u.Y, u.Z, h.Y, u:Dot(d), l.X, l.Y, l.Z, h.Z, l:Dot(d) }
end
-- where a line through (x, y, z) along d last leaves a solid, measured from there (nil: misses it)
local function leaves(s: { number }, x: number, y: number, z: number): number?
	x -= s[1]
	y -= s[2]
	z -= s[3]
	local near, far = -math.huge, math.huge
	for k = 4, 14, 5 do
		local o = x * s[k] + y * s[k + 1] + z * s[k + 2]
		local h, d = s[k + 3], s[k + 4]
		if d < 1e-6 and d > -1e-6 then
			if o > h or o < -h then
				return nil
			end
		else
			local t0, t1 = (-h - o) / d, (h - o) / d
			if t0 > t1 then
				t0, t1 = t1, t0
			end
			if t0 > near then
				near = t0
			end
			if t1 < far then
				far = t1
			end
			if near > far then
				return nil
			end
		end
	end
	return far
end

-- the points of the weapon's boxes that could touch: the four long edges of each, every 0.45 studs
local function points(boxes: { Box }): { Vector3 }
	local out = {}
	for _, b in boxes do
		local h = b.half
		local long = math.max(h.X, h.Y, h.Z)
		local n = math.clamp(math.ceil(long * 2 / 0.45), 1, 8)
		for i = 0, n do
			local t = -1 + 2 * i / n
			for _, u in { -1, 1 } do
				for _, v in { -1, 1 } do
					local q = if long == h.Y then Vector3.new(h.X * u, h.Y * t, h.Z * v) elseif long == h.X then Vector3.new(h.X * t, h.Y * u, h.Z * v) else Vector3.new(h.X * u, h.Y * v, h.Z * t)
					table.insert(out, b.cf:PointToWorldSpace(q))
				end
			end
		end
	end
	return out
end

local function frameOf(a: Vector3, b: Vector3): CFrame
	local y = b - a * b:Dot(a)
	if y.Magnitude < 1e-4 then
		local ref = if math.abs(a.X) < 0.9 then Vector3.new(1, 0, 0) else Vector3.new(0, 1, 0)
		y = ref - a * ref:Dot(a)
	end
	y = y.Unit
	return CFrame.fromMatrix(Vector3.zero, a, y, a:Cross(y))
end

-- the turn a slot asks for: the weapon's line along the slot's, its flat side against the body
function Holsters.turn(slot: any, axis: Vector3, flat: Vector3): CFrame
	return frameOf(slot.dir, slot.flat) * frameOf(axis, flat):Inverse()
end

function Holsters.fit(slot: any, axis: Vector3, flat: Vector3, boxes: { Box }, solids: { Box }, all: { Box }?): (CFrame, number)
	local pts = points(boxes)
	local allPts = if all and #all ~= #boxes then points(all) else pts
	local base = Holsters.turn(slot, axis, flat)
	local p = slot.place
	-- the way out of the body: straight back, or straight out from a hip
	local out = if slot.out then slot.out elseif p.side then Vector3.new(p.side, 0, 0) else Vector3.new(0, 0, 1)
	local back = math.abs(out.Z) > 0.5
	local best, bestGap = CFrame.new(), math.huge
	-- (only what reaches out as far as the bare body can hold a weapon off it)
	local face = if back then 0.5 else 1
	local walls = {}
	for k, b in solids do
		local far = b.cf.Position:Dot(out) + math.abs(b.cf.RightVector:Dot(out)) * b.half.X + math.abs(b.cf.UpVector:Dot(out)) * b.half.Y + math.abs(b.cf.LookVector:Dot(out)) * b.half.Z
		if k <= 4 or far > face + 0.015 then
			table.insert(walls, ready(b, out))
		end
	end
	-- (the back: tipped up to 14 degrees to lie along a cape or a pack; a hip: a little, to follow a skirt)
	local tips = if back then { 0, -3.5, -7, -10.5, -14, 3.5 } else { 0, 4, 8, -4 }
	for _, tip in tips do
		local rot = (if back then CFrame.Angles(math.rad(tip), 0, 0) else CFrame.Angles(0, 0, math.rad(tip) * out.X)) * base
		local lo, hi = Vector3.new(1, 1, 1) * math.huge, Vector3.new(1, 1, 1) * -math.huge
		local turned = table.create(#pts)
		for i, q in pts do
			local r = rot:VectorToWorldSpace(q)
			turned[i] = r
			lo, hi = Vector3.new(math.min(lo.X, r.X), math.min(lo.Y, r.Y), math.min(lo.Z, r.Z)), Vector3.new(math.max(hi.X, r.X), math.max(hi.Y, r.Y), math.max(hi.Z, r.Z))
		end
		local mid = (lo + hi) / 2
		-- placed across the body: by its middle, or by one point of it (`at` studs from the grip
		-- toward the tip: a sword's guard, just ahead of the hand that hangs there)
		local shift: Vector3
		if p.at then
			local a = rot:VectorToWorldSpace(axis * p.at)
			shift = Vector3.new((p.x or 0) - a.X, p.y - a.Y, (p.z or 0) - a.Z)
		else
			shift = Vector3.new((p.x or 0) - mid.X, (p.y or 0) - mid.Y, (p.z or 0) - mid.Z)
			if p.maxY then
				local top = hi.Y
				if allPts ~= pts then
					for _, q in allPts do
						top = math.max(top, rot:VectorToWorldSpace(q).Y)
					end
				end
				shift = Vector3.new(shift.X, p.maxY - top, shift.Z)
			end
		end
		-- (never under the floor; and at a hip, under the arm that hangs there)
		if lo.Y + shift.Y < FLOOR then
			shift += Vector3.new(0, FLOOR - lo.Y - shift.Y, 0)
		end
		if p.at then
			local top = -math.huge
			for _, r in turned do
				if math.abs(r.Z + shift.Z) < 0.5 then
					top = math.max(top, r.Y + shift.Y)
				end
			end
			if top > ARM_END then
				shift -= Vector3.new(0, math.min(0.55, top - ARM_END), 0)
			end
		end
		shift -= out * shift:Dot(out)
		-- brought in along `out` until the first point touches
		local need = -math.huge
		local over = {}
		for _, r in turned do
			local q = r + shift
			local across = q - out * q:Dot(out)
			local surf: number? = nil
			local ax, ay, az = across.X, across.Y, across.Z
			for _, s in walls do
				local t = leaves(s, ax, ay, az)
				if t and (surf == nil or t > surf) then
					surf = t
				end
			end
			if surf then
				local own = q:Dot(out)
				need = math.max(need, surf - own)
				table.insert(over, own - surf)
			end
		end
		if need == -math.huge then
			need = (if back then 0.5 else 1) - lo:Dot(out)
		end
		need += THIN / 2
		-- how far it stands off, on the whole (its nearer half: the far side of a thick piece doesn't count)
		local gap = 0
		if #over > 0 then
			table.sort(over)
			local n = math.max(1, math.floor(#over * 0.4))
			for i = 1, n do
				gap += over[i] + need
			end
			gap = gap / n + math.abs(tip) * 0.004
		end
		if gap < bestGap - 1e-4 then
			best, bestGap = CFrame.new(shift + out * need) * rot, gap
		end
		if bestGap < 0.12 then
			break -- (it lies well enough as it is)
		end
	end
	return best, bestGap
end

-- a part's box in another part's space
function Holsters.boxIn(frame: CFrame, cf: CFrame, size: Vector3): Box
	return { cf = frame:Inverse() * cf, half = size / 2 }
end

return Holsters
