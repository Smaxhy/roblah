--!strict
--[[
	HOW MUCH ROOM A HELD WEAPON NEEDS BESIDE THE ARM THAT HOLDS IT (BitLeveling, pure; Hunter/WeaponModels
	asks once when it's built and writes the answers on the wrist, client/PlayerAnim reads them each frame).
	(The owner: "some weapons when idle are inside the players arm".) An R6 arm is a block two studs long and
	one thick, without an elbow: a hammer laid back over the shoulder along that arm went right through it,
	a lance's cone sat in it, a big orb sank into it. How thick a weapon is, and how far from the fist, says
	at which angle it's clear:
		GripRoom.boxes(parts, frame, axis, flat, face, oneEdge?) -> { { from, to, down, wide }... }
			each piece along the weapon's line (studs from the fist), how far it reaches toward the arm it
			lies on (face: the side that is up then), and to any side
		GripRoom.lay(boxes) -> degrees     laid back over the shoulder on the arm's top (GripRoom.LIFT over its middle)
		GripRoom.open(boxes) -> degrees    held in the fist: the least angle between it and the arm
		GripRoom.stub(boxes) -> degrees?   the same for a short thick head, ready to fight
		GripRoom.under(points, sit) -> Vector3    what stands on the fist: how far it's lifted off an arm that slopes
			up behind it, at 20, 40 and 60 degrees
]]
local GripRoom = {}
GripRoom.LIFT = 0.42 -- (on the shoulder: this far over the middle of the fist, so it lies on the arm's top edge)
local ARM = 0.5 -- (half as thick as an arm)
local FIST = 0.56 -- (this much of the arm's end is the fist: a handle is in it)
local LONG = 1.9 -- (from the fist to past the shoulder)

function GripRoom.boxes(parts: { any }, frame: CFrame, axis: Vector3, flat: Vector3, face: Vector3, oneEdge: boolean?): { any }
	local out = {}
	local across = axis:Cross(flat)
	for _, p in parts do
		local rel = frame:ToObjectSpace(p.CFrame)
		local half = p.Size / 2
		local function reach(d: Vector3): number
			return math.abs(rel.RightVector:Dot(d)) * half.X + math.abs(rel.UpVector:Dot(d)) * half.Y + math.abs(rel.LookVector:Dot(d)) * half.Z
		end
		local at, r = rel.Position:Dot(axis), reach(axis)
		-- (a one-edged one lies on its back, its edge up; of any other either side may end up below)
		local side = rel.Position:Dot(face)
		local down = reach(face) + (if oneEdge then -side else math.abs(side))
		local wide = math.max(reach(flat) + math.abs(rel.Position:Dot(flat)), reach(across) + math.abs(rel.Position:Dot(across)))
		table.insert(out, { from = at - r, to = at + r, down = down, wide = wide })
	end
	return out
end

-- the least angle at which none of it is in the arm past the fist
local function clear(boxes: { any }, key: string, lift: number, least: number, most: number, give: number): number
	for deg = least, most, 2 do
		local s, c = math.sin(math.rad(deg)), math.cos(math.rad(deg))
		local good = true
		for _, b in boxes do
			local h = b[key]
			-- (its lower side: along the arm by s * c + h * s, over the arm's middle by s * s - h * c)
			local a = math.max(b.from, (FIST - h * s) / c)
			if a < b.to and a * c + h * s < LONG and lift + a * s - h * c < ARM - give then
				good = false
				break
			end
		end
		if good then
			return deg
		end
	end
	return most
end
function GripRoom.lay(boxes: { any }): number
	return clear(boxes, "down", GripRoom.LIFT, 8, 58, 0.06)
end
function GripRoom.open(boxes: { any }): number
	return clear(boxes, "wide", 0, 30, 88, 0.12)
end
-- a short one with a thick head (a hammer beside a shield): its angle, ready to fight; nil: any other
function GripRoom.stub(boxes: { any }): number?
	local tip, thick = 0, 0
	for _, b in boxes do
		tip = math.max(tip, b.to)
		if b.to > 0.6 then
			thick = math.max(thick, math.min(b.wide, b.down))
		end
	end
	return if tip < 2.1 and thick > 0.4 then GripRoom.open(boxes) else nil
end

function GripRoom.under(points: { Vector3 }, sit: Vector3): Vector3
	local function at(deg: number): number
		local t = math.tan(math.rad(deg))
		local up = 0
		for _, q in points do
			-- (Z: back, toward the shoulder)
			up = math.max(up, math.min(1.2, q.Z - sit.Z) * t - (q.Y - sit.Y))
		end
		return math.floor(math.min(up, 1.2) * 100 + 0.5) / 100
	end
	return Vector3.new(at(20), at(40), at(60))
end

return GripRoom
