--[[
	HOW FAR A BLOW IS FROM A MONSTER'S BODY (BitLeveling). The owner: "some bosses are also bugged hitbox wise".
	Blows and skills measured to a monster's middle and allowed its kind's size round it. A boss's body is
	scaled up two or three times and its middle hangs ten studs over the floor, so a skill went off inside
	it and hit nothing. What counts now is its root's own box: the size of the body as it stands there.

		FoeBody.half(m) -> half its width, height and depth (its root's box, as scaled)
		FoeBody.off(m, from) -> from `from` to the nearest point of the body: along the floor, up or down
		FoeBody.across(m, dir) -> how far the body reaches to a side of its middle, along `dir`
	m = { model, def = { size } } (a duel's stand-in too: a Hunter's own root).
]]
local FoeBody = {}
FoeBody.MOST = 30 -- (studs: a broken part's size can't fill a hall)

function FoeBody.half(m: any): Vector3
	local root = m.model and m.model.PrimaryPart
	local s = if root then root.Size else Vector3.new(2, 2, 1)
	return Vector3.new(math.min(s.X / 2, FoeBody.MOST), math.min(s.Y / 2, FoeBody.MOST), math.min(s.Z / 2, FoeBody.MOST))
end

-- the flat gap (0 when `from` is over or under the body) and the gap in height
function FoeBody.off(m: any, from: Vector3): (number, number)
	local root = m.model.PrimaryPart
	local h = FoeBody.half(m)
	local p = root.CFrame:PointToObjectSpace(from)
	local x, z = math.max(0, math.abs(p.X) - h.X), math.max(0, math.abs(p.Z) - h.Z)
	return math.sqrt(x * x + z * z), math.max(0, math.abs(from.Y - root.Position.Y) - h.Y)
end

function FoeBody.across(m: any, dir: Vector3): number
	local cf, h = m.model.PrimaryPart.CFrame, FoeBody.half(m)
	return math.abs(cf.RightVector:Dot(dir)) * h.X + math.abs(cf.LookVector:Dot(dir)) * h.Z
end

return FoeBody
