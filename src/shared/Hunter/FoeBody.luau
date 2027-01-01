--[[
	HOW FAR A BLOW IS FROM A MONSTER'S BODY (BitLeveling). The owner: "some bosses are also bugged hitbox wise".
	Blows and skills measured to a monster's middle and allowed its kind's size round it. A boss's body is
	scaled up two or three times and its middle hangs ten studs over the floor, so a skill went off inside
	it and hit nothing. What counts now is its root's own box: the size of the body as it stands there.

		FoeBody.half(m) -> half its width, height and depth (its root's box, as scaled)
		FoeBody.off(m, from) -> from `from` to the nearest point of the body: along the floor, up or down
		FoeBody.arm(m), FoeBody.toward(m, from) -> a hand of it that lies on the ground; the way to its nearest part
		FoeBody.number(m, by) -> { x, y, z } where the number of a blow is shown (by: who struck, a UserId)
		FoeBody.across(m, dir) -> how far the body reaches to a side of its middle, along `dir`
		FoeBody.beside(list, at, back, way) -> `at`, or the nearest free place next to the body that is there:
		                          a leap at a boss ended with the Hunter standing inside it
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
	local gap, over = math.sqrt(x * x + z * z), math.max(0, math.abs(from.Y - root.Position.Y) - h.Y)
	-- (a giant's fist that lies on the ground before you is him too)
	local arm = FoeBody.arm(m)
	if arm then
		local q = math.max(0, math.sqrt((from.X - arm.X) ^ 2 + (from.Z - arm.Z) ^ 2) - arm.r)
		if q < gap then
			return q, math.max(0, math.abs(from.Y - arm.Y - 6) - 10)
		end
	end
	return gap, over
end
-- a foe as a client knows it: its model, and the part its body hangs on (client/BlowSteer, client/HitFeel). They
-- handed over the part alone once, and every blow of yours died on it without a word: no turn, no step in
function FoeBody.seen(model: any, root: any): any
	return { model = { PrimaryPart = root, GetAttribute = function(_: any, name: string): any
		return model:GetAttribute(name)
	end } }
end
-- the attribute "Arms" on a model, "x y z r": a hand of it that can be struck where it lies (IslandBellows)
function FoeBody.arm(m: any): any?
	if type(m.model) == "table" and m.model.GetAttribute == nil then
		return nil -- (only a place, no model)
	end
	local word = m.model:GetAttribute("Arms")
	if type(word) ~= "string" then
		return nil
	end
	local x, y, z, r = string.match(word, "^(%S+) (%S+) (%S+) (%S+)$")
	return if x then { X = tonumber(x) or 0, Y = tonumber(y) or 0, Z = tonumber(z) or 0, r = tonumber(r) or 0 } else nil
end
-- which way its nearest part lies from here (to face it: a fist beside you, not the middle of him far off)
function FoeBody.toward(m: any, from: Vector3): Vector3
	local root = m.model.PrimaryPart
	local arm = FoeBody.arm(m)
	if arm and (from.X - arm.X) ^ 2 + (from.Z - arm.Z) ^ 2 < (from.X - root.Position.X) ^ 2 + (from.Z - root.Position.Z) ^ 2 then
		return Vector3.new(arm.X - from.X, 0, arm.Z - from.Z)
	end
	return Vector3.new(root.Position.X - from.X, 0, root.Position.Z - from.Z)
end

-- where the number of a blow is shown: over its head; on a giant, where the Hunter struck it (over his middle nobody
-- who stands at his feet has it in the picture)
FoeBody.GIANT = 5
function FoeBody.number(m: any, by: number?): { number }
	local root = m.model.PrimaryPart
	local at, size = root.Position, m.def and m.def.size or 1
	if size > FoeBody.GIANT and by then
		local ok, p = pcall(function()
			return game:GetService("Players"):GetPlayerByUserId(by)
		end)
		local ch = ok and p and p.Character
		local me = ch and ch:FindFirstChild("HumanoidRootPart")
		if me then
			local way = FoeBody.toward(m, me.Position)
			local gap = FoeBody.off(m, me.Position)
			local far = math.min(way.Magnitude, gap + 2)
			local to = if way.Magnitude > 0.1 then me.Position + way.Unit * far else at
			return { to.X, me.Position.Y + 5 + math.min(12, gap * 0.12), to.Z }
		end
	end
	return { at.X, at.Y + 2 + size * 2, at.Z }
end

function FoeBody.across(m: any, dir: Vector3): number
	local cf, h = m.model.PrimaryPart.CFrame, FoeBody.half(m)
	return math.abs(cf.RightVector:Dot(dir)) * h.X + math.abs(cf.LookVector:Dot(dir)) * h.Z
end

-- back: which way is out when `at` is its very middle. way(from, dir, far) -> how far it is free that way
FoeBody.ROOM = 1.8 -- (from the body to the one who stands beside it)
local TURNS = { 0, 0.7, -0.7, 1.4, -1.4, 2.1, -2.1, math.pi }
function FoeBody.beside(list: { any }, at: Vector3, back: Vector3, way: (Vector3, Vector3, number) -> number): Vector3
	for _ = 1, 3 do
		local m, deep = nil, FoeBody.ROOM
		for _, o in list do
			local gap, over = FoeBody.off(o, at)
			if gap < deep and over < 8 then
				m, deep = o, gap
			end
		end
		if not m then
			return at
		end
		local mid = m.model.PrimaryPart.Position
		local out = Vector3.new(at.X - mid.X, 0, at.Z - mid.Z)
		out = if out.Magnitude > 0.5 then out.Unit else back
		local free: Vector3? = nil
		for _, a in TURNS do
			local c, s = math.cos(a), math.sin(a)
			local dir = Vector3.new(out.X * c - out.Z * s, 0, out.X * s + out.Z * c)
			local far = 0.5
			while far < FoeBody.MOST * 2 and FoeBody.off(m, at + dir * far) < FoeBody.ROOM do
				far += 0.5
			end
			if way(at, dir, far) >= far - 0.05 then
				free = at + dir * far
				break
			end
		end
		if not free then
			return at
		end
		at = free
	end
	return at
end

return FoeBody
