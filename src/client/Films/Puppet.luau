--!native
--!optimize 2
--[[
	HOW A GREAT BODY MOVES IN A FILM (client/Films): hands and feet are put where they belong, elbows and knees follow.
	For every body of the packs with the joints Torso, Head, ArmR/L, ForeR/L, (HandR/L), LegR/L, ShinR/L (Bodies.rig).

		local p = Puppet.new(r)
		p:stand({ at = CFrame, drop = 0, lean = CFrame?, head = CFrame?, sway = 0 })   the floor's middle under it (it
		                                looks along -Z), how far its hips sink, its chest's and its head's own turn
		p:hand("R", place, elbow?, turn?)     a hand to a place (in the world); the elbow goes toward `elbow`; the hand's own turn
		p:foot("R", place, knee?)             the sole to a place
		p:joint(name, CFrame)                 any other joint
		p:draw(i?)                            what wasn't said hangs or stands at rest
		p:grip("R") -> CFrame                 after draw: where the hand is, +Y along the forearm
	Lengths are in studs of the world. A body without legs (a robe) only stands.
]]
local V, CF = Vector3.new, CFrame.new
local max, min, sqrt, clamp = math.max, math.min, math.sqrt, math.clamp
local Puppet = {}
Puppet.__index = Puppet

function Puppet.new(r: any): any
	local p: any = setmetatable({ r = r, J = {} }, Puppet)
	local J = r.J
	-- where its hands and soles are, in its own rest
	local ends: { [string]: Vector3 } = {}
	for _, q in r.design and r.boxes or {} do
		ends[q[1]] = q[2]
	end
	p.ends = ends
	p.limb = {}
	for _, s in { "R", "L" } do
		for _, l in { { "Arm", "Fore", "Hand" }, { "Leg", "Shin", "Foot" } } do
			local a, b, c = J[l[1] .. s], J[l[2] .. s], J[l[3] .. s]
			if a and b then
				local tip = if c then c.at else ends[l[2] .. s] or (b.at + (b.at - a.at))
				p.limb[l[1] .. s] = { a = a, b = b, c = c, tip = tip, d1 = b.at - a.at, d2 = tip - b.at, arm = l[1] == "Arm" }
			end
		end
	end
	p.legs = p.limb.LegR ~= nil
	return p
end

function Puppet:stand(o: any)
	self.o = o
	self.want, self.J = {}, {}
	local r = self.r
	self.root = o.at * CF(0, -(o.drop or 0), 0)
	self.J.Torso = o.lean
	self.J.Head = o.head
	-- (the two frames limbs hang from, before anything is drawn)
	local t = r.J.Torso
	self.torso = self.root * CF(t.at * r.s)
	if o.lean then
		self.torso *= o.lean
	end
	if o.drop and o.drop ~= 0 or o.feet then
		-- (its feet stay where they stood)
		for _, s in { "R", "L" } do
			local l = self.limb["Leg" .. s]
			if l then
				self.want["Leg" .. s] = { (o.at * CF(V(l.tip.X, l.tip.Y, l.tip.Z) * r.s)).Position, nil }
			end
		end
	end
end
function Puppet:hand(s: string, at: Vector3, elbow: Vector3?, turn: CFrame?)
	self.want["Arm" .. s] = { at, elbow }
	if turn and self.limb["Arm" .. s] and self.limb["Arm" .. s].c then
		self.J["Hand" .. s] = turn
	end
end
function Puppet:foot(s: string, at: Vector3, knee: Vector3?)
	local l = self.limb["Leg" .. s]
	if l then
		self.want["Leg" .. s] = { at + V(0, l.tip.Y * self.r.s, 0), knee }
	end
end
function Puppet:joint(name: string, cf: CFrame)
	self.J[name] = cf
end

local function basis(y: Vector3, x: Vector3): CFrame
	y = y.Unit
	x = x - y * x:Dot(y)
	x = if x.Magnitude > 1e-4 then x.Unit else y:Cross(V(0.3, 0.1, 0.9)).Unit
	return CFrame.fromMatrix(V(0, 0, 0), x, y, x:Cross(y))
end
local X = V(1, 0, 0)
function Puppet:reach(name: string, want: any)
	local l, r = self.limb[name], self.r
	if not l then
		return
	end
	local base: CFrame = if l.a.parent == 0 then self.root else self.torso
	local S = (base * CF(l.a.off * r.s)).Position
	local a, b = l.d1.Magnitude * r.s, l.d2.Magnitude * r.s
	local to = want[1] - S
	local L = clamp(to.Magnitude, math.abs(a - b) + 0.01, (a + b) * 0.999)
	local u = if to.Magnitude > 1e-3 then to.Unit else V(0, -1, 0)
	-- the elbow goes back and out, the knee forward
	local side = base:VectorToWorldSpace(V(if string.sub(name, -1) == "R" then 1 else -1, 0, 0))
	local pole = want[2] or (if l.arm then side * 0.7 - base.LookVector * 0.7 + V(0, -0.4, 0) else base.LookVector + side * 0.18)
	local p = pole - u * pole:Dot(u)
	p = if p.Magnitude > 1e-3 then p.Unit else u:Cross(side).Unit
	local x = (a * a - b * b + L * L) / (2 * L)
	local y = sqrt(max(0, a * a - x * x))
	local E = S + u * x + p * y
	local T = S + u * L
	-- the bend turns about the body's own right at rest: forward for an elbow, back for a knee
	local n = if l.arm then p:Cross(u) else u:Cross(p)
	local R = base.Rotation
	local w1 = basis(E - S, n) * basis(l.d1, X):Inverse()
	self.J[l.a.name] = R:Inverse() * w1
	local w2 = basis(T - E, n) * basis(l.d2, X):Inverse()
	self.J[l.b.name] = w1:Inverse() * w2
end
function Puppet:draw(i: number?)
	for name, w in self.want do
		self:reach(name, w)
	end
	self.r:pose(self.J, self.root, i)
	self.i = i
end
function Puppet:grip(s: string): CFrame
	local l = self.limb["Arm" .. s]
	if not l then
		return self.torso or self.root
	end
	local r = self.r
	local fore = r:at(l.b.name, self.i)
	local tip = (fore * CF((l.tip - l.b.at) * r.s)).Position
	local d = tip - fore.Position
	return CFrame.fromMatrix(tip, fore.RightVector, d.Unit, fore.RightVector:Cross(d.Unit))
end
return Puppet
