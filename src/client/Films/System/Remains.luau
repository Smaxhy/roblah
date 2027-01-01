--!native
--!optimize 2
--[[
	WHAT IS LEFT OF THE SYSTEM (films "systemend" and "inherit"): its pieces don't fall. Each lets go of the others and comes
	to hang round him, in the dark.
		local remains = Remains.new(actor)           its body, posed already this frame
		remains(t, let, age, o?)                     let(i) 0..1: how far the i-th piece has gone from the body to its place;
		                                             age: for how long they have been turning. o = { turn = about him, in
		                                             radians; out = studs farther off; sink = studs lower }
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local V, CF = Vector3.new, CFrame.new
local A = CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi
local h, hs, hv = F.h, F.hs, F.hv

-- told from where he stands, as the last picture of the ending sees it: { to the right, up, away }
local MID = V(0, 5, 3)
local AWAY = V(-6, 0, -19).Unit
local RIGHT = AWAY:Cross(V(0, 1, 0))
local ROUND: { [string]: any } = {
	Head = { 6.6, 1.2, 8 }, ForeR = { -7.6, -2.6, 6 }, Chest = { 15, 2.5, 15 }, SplitR = { 12, 7, 11 }, SplitL = { -13, 0, 15 }, Core = { 5.5, 6.4, 15 }, ArmR = { -11, 8, 18 }, ForeL = { 10.5, -3.2, 6 }, ArmL = { 15, 9, 17 },
	Torso = { 2.5, -5, 15 }, Body = { -4, -7, 12 }, LegR = { -15, -5, 20 }, ShinR = { -10, -6, 9 }, LegL = { 15, -6, 19 }, ShinL = { 8, -7, 10 },
}
-- (these stay with what they belong to)
local WITH = { Index = true, Middle = true, Rest = true, Thumb = true, Hand = true, Gaze = true, Foot = true, CoreRing = true }

local Remains = {}
function Remains.new(sys: any): any
	local r = sys.r
	local order = {}
	for _, j in r.J do
		table.insert(order, j)
	end
	table.sort(order, function(a: any, b: any): boolean
		return a.k < b.k
	end)
	return function(t: number, let: (number) -> number, age: number, o: any?)
		local W = r.W[1]
		local old = table.clone(W)
		local round = CF(MID) * A(0, o and o.turn or 0, 0)
		local out, sink = o and o.out or 0, o and o.sink or 0
		for i, j in order do
			local part = string.match(j.name, "^%a%l+") or j.name
			local cf = old[j.k]
			if j.parent ~= 0 and (WITH[part] or WITH[j.name] or string.match(j.name, "^Ring%d%a")) then
				W[j.k] = W[j.parent] * (old[j.parent]:Inverse() * cf)
				continue
			end
			local k = let(i)
			local to = ROUND[j.name]
			local ringed = string.match(j.name, "^Ring(%d)$")
			if ringed then
				to = { 3 * hs(i, 52), 5 + 2 * hs(i, 53), 19 + 3 * (tonumber(ringed) :: number) }
			elseif not to then
				local a = i * 2.4
				to = { 13 * cos(a), 1 + 8 * sin(a), 4 + 13 * h(i, 54) }
			end
			local p = RIGHT * to[1] + V(0, to[2] + 0.4 * sin(t * 0.8 + i) - sink, 0) + AWAY * to[3]
			p += (p * V(1, 0, 1)).Unit * out
			local turn
			if j.name == "Head" then
				turn = CFrame.lookAt(p, V(0, -1, 1)).Rotation * A(0.1, 0.2, 0.24)
			elseif j.name == "ForeR" then
				turn = CFrame.lookAt(p, V(0, -1, 0)).Rotation * A(1.9, 0, 0.3)
			else
				turn = cf.Rotation * A(0.5 * hs(i, 55), 0.7 * hs(i, 56), 0.5 * hs(i, 57))
			end
			W[j.k] = cf:Lerp(round * (CF(p) * turn), k) * CFrame.fromAxisAngle(hv(i), 0.09 * age * k) + V(0, 2.5 * sin(k * pi), 0)
		end
		r:draw(1)
	end
end
return Remains
