--[[
	FILM ACTING (BitLeveling, client): how the people and the giants of a filmed scene move, when the
	scene knows every moment of it beforehand (client/OpeningFilm).

	client/Actors builds them; this gives each a PART: keys on a timeline, worked out afresh every frame
	from the shot's own time. Nothing drifts, a dropped frame changes nothing, and any moment can be
	asked for (tests/opening_scene_check, tools/front/opening).

	WHY NOBODY IS STIFF. A pose is never simply left for the next: `ease` winds up ("wind"), stops past
	the mark and comes back ("over") or lands and rings ("hit"). The hips lead, the arms are read a
	moment later and the head a moment earlier, so one movement runs through a body. Under it there is
	breath, weight going from leg to leg, and a head that looks somewhere before the chest follows.
	The clothes feel how fast it goes and the wind (Hunter/GarbClient.felt).

		local p = Acting.person(actor, base, wind?)     base: the CFrame the scene's places are measured from
		p:cut({ at, pose, alive?, lift? })              a new shot: where (CFrame, or a function), how; no keys
		p:key(t0, t1, pose, ease?)                      its joints go to `pose` (client/PlayerAnim's form; what
		                                                it doesn't name stays; a function(s, u) is asked anew)
		p:go(t0, t1, to, ease?, { hop?, gait?, over?, turn? })   it goes there, stepping if gait is given
		p:along(t0, t1, fn(u, s) -> CFrame)             or wherever fn says (a fall, a swing)
		p:look(t0, t1, at?, much?)                      the head finds a point (a Vector3 or a function), then the chest
		p:reach("R" | "L", t0, t1, at, t2?, t3?)        that hand is on a point from t1 to t2, whatever the body does
		p:feel(t, mood)                                 from t on, its face says so (Hunter/Face.MOODS)
		p:step(s, dt)

		local g = Acting.giant(actor, base)             a monster of Hunter/Colossi's giants and golems
		g:cut({ at, pose }), g:key(t0, t1, { Torso = CFrame, ... }, ease?), g:go(...)
		g:grip("R" | "L", t0, t1, at, o?)               its fist goes there, the elbow after it
		g:look(t0, t1, at)                              its head turns to a point
		g:part("Head") -> CFrame, g:joint("ForeL") -> Vector3      where a piece, or its joint, is this frame
]]

local Acting = {}

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rad, sin, cos, clamp = math.rad, math.sin, math.cos, math.clamp
local IDENT = CFrame.identity

local Actors = require(script.Parent:WaitForChild("Actors")) :: any
local PA: any = nil
local Garb: any = nil
local function ready()
	if PA == nil then
		local ok, m = pcall(function()
			return require(script.Parent:FindFirstChild("PlayerAnim") :: any)
		end)
		PA = if ok then m else false
	end
	if not Garb then
		local ok, m = pcall(function()
			return require((game:GetService("ReplicatedStorage") :: any):FindFirstChild("LifeSim").Hunter.GarbClient)
		end)
		Garb = if ok then m else false
	end
end

-- ── how a movement goes ─────────────────────────────────────────────────────
local EASE: { [string]: (number) -> number } = {
	lin = function(k)
		return k
	end,
	["in"] = function(k)
		return k * k * k
	end,
	out = function(k)
		return 1 - (1 - k) ^ 3
	end,
	io = function(k)
		return k * k * (3 - 2 * k)
	end,
	-- a little the other way first
	wind = function(k)
		return k * k * (2.7 * k - 1.7)
	end,
	-- past it and back
	over = function(k)
		local j = k - 1
		return 1 + j * j * (2.9 * j + 1.9)
	end,
	-- there at once, and it rings
	hit = function(k)
		return 1 - math.exp(-6.5 * k) * cos(10 * k) * (1 - k)
	end,
}
Acting.EASE = EASE
local function ease(name: string?, k: number): number
	return (EASE[name or "io"] or EASE.io)(clamp(k, 0, 1))
end
Acting.ease = ease

local function resolve(v: any, s: number, u: number): any
	return if type(v) == "function" then v(s, u) else v
end

-- ── a person ────────────────────────────────────────────────────────────────
local Person = {}
Person.__index = Person

local LISTS = { "root", "neck", "ra", "la", "rl", "ll", "aim", "aimL", "legs" }
local REST = {
	root = { 0, 0, 0, 0, 0 }, neck = { 0, 0, 0 }, ra = { 3, 7, 0 }, la = { 6, 7, 0 }, rl = { 0, 4 }, ll = { 0, 4 },
	aim = { 0, 0, 0 }, aimL = { 0, 0, 0 }, legs = { -7, 5, 8, 6 }, plant = 1,
}
Acting.REST = REST

function Acting.person(actor: any, base: CFrame, wind: ((number) -> Vector3)?): any
	ready()
	local self: any = setmetatable({ a = actor, base = base, wind = wind, keys = {}, moves = {}, looks = {}, holds = {}, feels = {}, alive = 1, lift = 1, seed = actor.t or 0, t = actor.t or 0, start = nil, at = IDENT }, Person)
	self:cut({ at = IDENT, pose = REST })
	return self
end

local function whole(p: any): any
	local out: any = {}
	for _, k in LISTS do
		local r = (REST :: any)[k]
		local list = table.create(#r)
		for i = 1, #r do
			list[i] = if p[k] then (p[k][i] or 0) else r[i]
		end
		out[k] = list
	end
	-- (a pose that gives the legs from the hip isn't standing on anything)
	out.plant = p.plant or (if p.legs then 1 elseif p.rl or p.ll then 0 else 1)
	out.twoHand = p.twoHand
	return out
end

function Person:cut(o: any): any
	table.clear(self.keys)
	table.clear(self.moves)
	table.clear(self.looks)
	table.clear(self.holds)
	table.clear(self.feels)
	self.start = whole(resolve(o.pose or REST, 0, 0))
	self.home = o.at or IDENT
	self.alive = o.alive or 1
	self.lift = o.lift or 1
	self.last = nil
	self.felt = nil
	return self
end
function Person:key(t0: number, t1: number, pose: any, how: string?): any
	table.insert(self.keys, { t0 = t0, t1 = math.max(t1, t0 + 1e-3), pose = pose, ease = how or "io" })
	return self
end
function Person:go(t0: number, t1: number, to: any, how: string?, o: any?): any
	local q = o or {}
	table.insert(self.moves, { t0 = t0, t1 = math.max(t1, t0 + 1e-3), to = to, ease = how or "io", hop = q.hop, gait = q.gait, over = q.over, turn = q.turn })
	return self
end
function Person:along(t0: number, t1: number, fn: any): any
	table.insert(self.moves, { t0 = t0, t1 = math.max(t1, t0 + 1e-3), path = fn })
	return self
end
function Person:look(t0: number, t1: number, at: any, much: number?): any
	table.insert(self.looks, { t0 = t0, t1 = math.max(t1, t0 + 1e-3), at = at, much = much or 1 })
	return self
end
function Person:reach(side: string, t0: number, t1: number, at: any, t2: number?, t3: number?, o: any?): any
	table.insert(self.holds, { side = side, t0 = t0, t1 = math.max(t1, t0 + 1e-3), at = at, t2 = t2 or math.huge, t3 = t3 or (t2 and t2 + 0.2) or math.huge, much = (o and o.much) or 1 })
	return self
end

function Person:feel(t: number, mood: string): any
	table.insert(self.feels, { t = t, mood = mood })
	return self
end

local function blend(out: any, want: any, w: number)
	for _, k in LISTS do
		local src = want[k]
		if src then
			local dst = out[k]
			for i = 1, #dst do
				dst[i] += ((src[i] or 0) - dst[i]) * w
			end
		end
	end
	local plant = want.plant or (if want.legs then 1 elseif want.rl or want.ll then 0 else nil)
	if plant then
		out.plant += (plant - out.plant) * clamp(w, 0, 1)
	end
	if want.twoHand ~= nil then
		out.twoHand = want.twoHand
	end
end

-- (its pose at a moment, before anything is laid over it)
function Person:posed(s: number): any
	local out: any = { plant = self.start.plant, twoHand = self.start.twoHand }
	for _, k in LISTS do
		out[k] = table.clone(self.start[k])
	end
	for _, k in self.keys do
		if s > k.t0 then
			local u = (s - k.t0) / (k.t1 - k.t0)
			blend(out, resolve(k.pose, s, clamp(u, 0, 1)), ease(k.ease, u))
		end
	end
	return out
end

-- (where it stands at a moment, in the scene's own studs; how far it has walked; how much of it is a walk)
function Person:where(s: number): (CFrame, any?)
	local cf = resolve(self.home, s, 0)
	local gait: any = nil
	for _, m in self.moves do
		if s > m.t0 then
			local u = clamp((s - m.t0) / (m.t1 - m.t0), 0, 1)
			if m.path then
				cf = m.path(u, s)
				continue
			end
			local k = ease(m.ease, u)
			local to = resolve(m.to, s, u)
			local from = cf
			local way = to.Position - from.Position
			if m.gait then
				local flat = V(way.X, 0, way.Z)
				-- (it faces where it goes, and turns into it, not at once)
				if m.turn ~= false and flat.Magnitude > 0.5 then
					local face = CFrame.lookAt(Vector3.zero, flat.Unit)
					local on = clamp(u * (m.t1 - m.t0) / 0.18, 0, 1)
					local rot = from.Rotation:Lerp(face, ease("io", on))
					local done = clamp((u - 0.86) / 0.14, 0, 1)
					rot = rot:Lerp(to.Rotation, ease("io", done))
					cf = F(from.Position + way * k) * rot
				else
					cf = from:Lerp(to, k)
				end
				local secs = m.t1 - m.t0
				local edge = math.min(clamp((s - m.t0) / 0.14, 0, 1), clamp((m.t1 - s) / 0.16, 0, 1))
				gait = { far = way.Magnitude * k, much = edge, amp = m.gait, over = m.over, secs = secs }
			else
				cf = from:Lerp(to, k)
			end
			if m.hop then
				cf += V(0, m.hop * 4 * u * (1 - u), 0)
			end
		end
	end
	return cf, gait
end

local ARM_END, SIDES = V(0, -1, 0), { R = "Right", L = "Left" }
local LIMB: { [string]: string } = { Neck = "head", ["Right Shoulder"] = "R", ["Left Shoulder"] = "L" }

function Person:step(s: number, dt: number)
	local a = self.a
	if a.dead or not PA then
		return
	end
	self.t += dt
	local mood = nil
	for _, f in self.feels do
		mood = if s >= f.t then f.mood else mood
	end
	if mood then
		a:mood(mood)
	end
	if a.faceSwaps and #a.faceSwaps > 0 then
		a:_face(dt)
	end
	local t, seed = self.t, self.seed
	-- the hips now, the arms a moment later, the head a moment sooner
	local now = self:posed(s)
	local late, soon = self:posed(s - 0.055), self:posed(s + 0.05)
	now.ra, now.la, now.aim, now.aimL = late.ra, late.la, late.aim, late.aimL
	now.neck = soon.neck
	local at, gait = self:where(s)
	self.at = at
	if gait and gait.much > 0 then
		local step = Actors.stride(gait.far / ((if gait.amp > 1.2 then 1.5 else 1.15) * a.scale), gait.amp, nil)
		if gait.over then
			for k, v in gait.over do
				step[k] = v
			end
		end
		step.plant = 0
		blend(now, step, gait.much)
	end
	self.ran = if gait and gait.amp > 1.2 then gait.much else 0
	-- alive: breath, weight from leg to leg, a head that is never quite still
	local life = self.alive
	if life > 0 then
		local breath = sin(t * 2.1 + seed)
		local weight = math.noise(t * 0.31, seed) * 2
		now.root[1] += breath * 0.7 * life
		now.root[2] += math.noise(seed, t * 0.27) * 5 * life
		now.root[3] += weight * 1.6 * life
		now.neck[1] += (-breath * 0.6 + math.noise(t * 0.43, seed + 3) * 4) * life
		now.neck[2] += math.noise(t * 0.37, seed + 7) * 9 * life
		now.neck[3] -= weight * 1.4 * life
		now.ra[2] += (breath * 0.5 + 0.5) * 1.6 * life
		now.la[2] += (breath * 0.5 + 0.5) * 1.6 * life
		now.ra[1] += math.noise(t * 0.5, seed + 11) * 6 * life
		now.la[1] += math.noise(t * 0.46, seed + 13) * 6 * life
	end
	-- the head finds what it looks at; the chest comes round a moment later
	local ground = self.base * at
	for _, l in self.looks do
		if s > l.t0 then
			local head = ease("io", (s - l.t0) / (l.t1 - l.t0)) * l.much
			local chest = ease("io", (s - l.t0 - 0.14) / (l.t1 - l.t0 + 0.12)) * l.much
			local want = resolve(l.at, s, 0)
			if want then
				local rel = ground:PointToObjectSpace(want) - V(0, 4.6 * a.scale + (a.lift or 0), 0)
				local yaw = math.deg(math.atan2(rel.X, -rel.Z))
				local pitch = math.deg(math.atan2(rel.Y, math.max(0.1, math.sqrt(rel.X * rel.X + rel.Z * rel.Z))))
				local share = clamp(yaw - now.root[2], -90, 90) * 0.26
				now.root[2] += share * chest
				now.neck[2] += (clamp(yaw - now.root[2], -76, 76) - now.neck[2]) * head
				now.neck[1] += (clamp(-pitch - now.root[1], -46, 40) - now.neck[1]) * head
			else
				now.neck[2] += (0 - now.neck[2]) * head
				now.neck[1] += (0 - now.neck[1]) * head
			end
		end
	end
	a.ground = ground
	a:_put()
	a.now = now
	self:apply(now, s)
	-- what the clothes feel of it
	if Garb and Garb.felt then
		local here = (ground * F(0, 3 * a.scale, 0)).Position
		local v = if self.last and dt > 0 then (here - self.last) / dt else Vector3.zero
		self.last = here
		self.going = if self.going then self.going:Lerp(v, 1 - math.exp(-dt * 12)) else v
		local feel = self.going - (if self.wind then self.wind(t) else Vector3.zero)
		local e = Garb.felt[a.model]
		if e then
			e.v, e.lift = feel, self.lift
		else
			Garb.felt[a.model] = { v = feel, lift = self.lift }
		end
	end
end

function Person:apply(now: any, s: number)
	local a = self.a
	local an = a.anim
	-- (a drawn weapon in a hanging hand is carried its family's way: Actors.carried)
	local offs = PA.offsets(an, a:carried(now, self.ran or 0))
	local k = a.scale
	local base, motors = an.base, an.motors
	local rj = motors.RootJoint
	local function sized(o: CFrame): CFrame
		return if k ~= 1 then F(o.Position * k) * o.Rotation else o
	end
	-- (the chest as it stands this frame: the parts themselves only follow at the next one)
	local torso = if rj then a.root.CFrame * base.RootJoint * sized(offs.RootJoint) * rj.C1:Inverse() else a.root.CFrame
	if #self.holds > 0 and rj then
		-- (each arm turned the least way that puts its hand there)
		for _, h in self.holds do
			local w = ease("io", (s - h.t0) / (h.t1 - h.t0)) * (1 - ease("io", (s - h.t2) / math.max(1e-3, h.t3 - h.t2))) * h.much
			local name = SIDES[h.side] .. " Shoulder"
			local sh = motors[name]
			local want = if w > 0.001 then resolve(h.at, s, 0) else nil
			if want and sh and offs[name] then
				local j = torso * base[name]
				local hand = sized(offs[name]) * sh.C1:Inverse() * (ARM_END * k)
				local goal = j:PointToObjectSpace(want)
				if hand.Magnitude > 1e-3 and goal.Magnitude > 1e-3 then
					offs[name] = IDENT:Lerp(PA.turnTo(hand.Unit, goal.Unit), w) * offs[name]
				end
			end
		end
	end
	local limbs: any = { chest = torso.Position }
	for name, m in motors do
		local o = offs[name]
		if o then
			m.C0 = base[name] * sized(o)
			local what = LIMB[name]
			if what then
				local cf = torso * m.C0 * m.C1:Inverse()
				limbs[what] = if what == "head" then cf.Position else (cf * F(0, -1 * k, 0)).Position
			end
		end
	end
	self.limbs = limbs
end

-- (a place on it, this frame: the head's middle, a hand's end)
function Person:point(what: string): Vector3
	return (self.limbs and self.limbs[what]) or (self.a.ground * F(0, 3 * self.a.scale, 0)).Position
end
function Person:show(): any
	self.a:show()
	return self
end
function Person:hide(): any
	self.a:hide()
	self:rest()
	return self
end
function Person:rest()
	if Garb and Garb.felt then
		Garb.felt[self.a.model] = nil
	end
end

-- ── a giant ─────────────────────────────────────────────────────────────────
-- (Hunter/Colossi's own joints, turned here and by nobody else while the film is on)
local Giant = {}
Giant.__index = Giant

function Acting.giant(actor: any, base: CFrame): any
	ready()
	local self: any = setmetatable({ a = actor, base = base, keys = {}, moves = {}, holds = {}, looks = {}, joints = {}, order = {}, t = 0, alive = 1, at = IDENT, start = {}, extra = {} }, Giant)
	local function add(m: Motor6D)
		local name = string.gsub(m.Name, "Joint$", "")
		if not self.joints[name] then
			self.joints[name] = { m = m, base = m.C0, c1 = m.C1:Inverse(), from = m.Part0, to = m.Part1 }
		end
	end
	for _, d in actor.model:GetDescendants() do
		if d:IsA("Motor6D") and d.Part0 and d.Part1 then
			add(d)
		end
	end
	-- (each after the one it hangs from; `up` is that one's name, none for the root's own)
	for _ = 1, 12 do
		for name, j in self.joints do
			if not j.set then
				local on = j.from == actor.root
				for _, other in self.order do
					if self.joints[other].to == j.from then
						on, j.up = true, other
					end
				end
				if on then
					j.set = true
					table.insert(self.order, name)
				end
			end
		end
	end
	return self
end

function Giant:cut(o: any): any
	table.clear(self.keys)
	table.clear(self.moves)
	table.clear(self.holds)
	table.clear(self.looks)
	self.start = o.pose or {}
	self.home = o.at or IDENT
	self.alive = o.alive or 1
	return self
end
Giant.key = Person.key
Giant.go = Person.go
Giant.along = Person.along
Giant.look = Person.look -- (its head finds a point: on top of what the keys say, no further than it can turn)
-- (its fist's middle goes to a point; o: { t2, t3 = when it lets go, pole = where the elbow points, roll })
function Giant:grip(side: string, t0: number, t1: number, at: any, o: any?): any
	local q = o or {}
	table.insert(self.holds, { side = side, t0 = t0, t1 = math.max(t1, t0 + 1e-3), at = at, t2 = q.t2 or math.huge, t3 = q.t3 or math.huge, pole = q.pole, ease = q.ease or "io" })
	return self
end

function Giant:posed(s: number): any
	local out = table.clone(self.start)
	for _, k in self.keys do
		if s > k.t0 then
			local u = (s - k.t0) / (k.t1 - k.t0)
			local w = ease(k.ease, u)
			for name, cf in resolve(k.pose, s, clamp(u, 0, 1)) do
				out[name] = (out[name] or IDENT):Lerp(cf, w)
			end
		end
	end
	return out
end
Giant.where = Person.where

-- (its fist's middle from the forearm's own, in forearms' lengths)
local FIST_DOWN, FIST_OUT = 0.75, 0.09
local function fistOf(p: BasePart): CFrame
	return F(0, -p.Size.Y * FIST_DOWN, -p.Size.Y * FIST_OUT)
end

function Giant:step(s: number, dt: number)
	local a = self.a
	if a.dead then
		return
	end
	self.t += dt
	local t = self.t
	local now = self:posed(s)
	local life = self.alive
	if life > 0 then
		-- (a thing that size breathes slowly, and its head is never still)
		local breath = sin(t * 1.15)
		now.Torso = (now.Torso or IDENT) * A(rad(breath * 1.3 * life), 0, rad(sin(t * 0.7) * 0.8 * life))
		now.Head = (now.Head or IDENT) * A(rad(-breath * 1.6 * life), rad(math.noise(t * 0.4, 3) * 9 * life), rad(math.noise(t * 0.33, 9) * 5 * life))
	end
	self.at = self:where(s)
	a.ground = self.base * self.at
	a:_put()
	-- (every piece's place, from the root down: the arms need the chest's to reach from)
	local cf: { [string]: CFrame } = {}
	self.cf = cf
	local c0: { [string]: CFrame } = {}
	for _, name in self.order do
		local j = self.joints[name]
		c0[name] = j.base * (now[name] or IDENT)
		local on = if j.up then cf[j.up] else a.root.CFrame
		cf[name] = on * c0[name] * j.c1
		if name == "Head" then
			for _, l in self.looks do
				local want = if s > l.t0 then resolve(l.at, s, 0) else nil
				if want then
					local w = ease("io", (s - l.t0) / (l.t1 - l.t0)) * l.much
					local d = (want - cf[name].Position).Unit
					local off = math.deg(math.acos(clamp(cf[name].LookVector:Dot(d), -1, 1)))
					local rot = IDENT:Lerp(PA.turnTo(cf[name].LookVector, d), w * math.min(1, 62 / math.max(1, off))) * cf[name].Rotation
					c0[name] = F(c0[name].Position) * (on.Rotation:Inverse() * rot * j.c1.Rotation:Inverse())
					cf[name] = on * c0[name] * j.c1
				end
			end
		end
	end
	for _, h in self.holds do
		local w = ease(h.ease, (s - h.t0) / (h.t1 - h.t0)) * (1 - ease("io", (s - h.t2) / math.max(1e-3, h.t3 - h.t2)))
		if w > 0.001 then
			self:bend(h, w, c0, cf, resolve(h.at, s, 0))
		end
	end
	for name, c in c0 do
		self.joints[name].m.C0 = c
	end
end

-- (the upper arm and the forearm turned so the fist is where it should be, the elbow toward `pole`)
function Giant:bend(h: any, w: number, c0: any, cf: any, want: Vector3)
	local ARM, FORE = "Arm" .. h.side, "Fore" .. h.side
	local up, low = self.joints[ARM], self.joints[FORE]
	if not (up and low and low.up == ARM) then
		return
	end
	local chest = if up.up then cf[up.up] else self.a.root.CFrame
	local shoulder = (chest * up.base).Position
	local elbow0 = (cf[ARM] * low.base).Position
	local fist0 = (cf[FORE] * fistOf(low.to)).Position
	local l1, l2 = (elbow0 - shoulder).Magnitude, (fist0 - elbow0).Magnitude
	local way = want - shoulder
	local far = clamp(way.Magnitude, math.abs(l1 - l2) + 0.1, (l1 + l2) * 0.999)
	local d = way.Unit
	local pole = (resolve(h.pole, 0, 0) or (shoulder + V(0, -60, 0))) - shoulder
	local out = pole - d * pole:Dot(d)
	out = if out.Magnitude > 1e-3 then out.Unit else d:Cross(V(0, 1, 0)).Unit
	local x = (l1 * l1 - l2 * l2 + far * far) / (2 * far)
	local y = math.sqrt(math.max(0, l1 * l1 - x * x))
	local elbow = shoulder + d * x + out * y
	local fist = shoulder + d * far
	-- the upper arm
	local r1 = cf[ARM].Rotation
	local q1 = IDENT:Lerp(PA.turnTo((elbow0 - shoulder).Unit, (elbow - shoulder).Unit), w)
	local n1 = q1 * r1
	c0[ARM] = F(up.base.Position) * (chest.Rotation:Inverse() * n1 * up.c1.Rotation:Inverse())
	cf[ARM] = chest * c0[ARM] * up.c1
	-- the forearm, from where the elbow is now
	local e = (cf[ARM] * low.base).Position
	local fore = cf[ARM] * c0[FORE] * low.c1
	local down = (fore * fistOf(low.to)).Position - e
	local q2 = IDENT:Lerp(PA.turnTo(down.Unit, (fist - e).Unit), w)
	c0[FORE] = F(low.base.Position) * (cf[ARM].Rotation:Inverse() * (q2 * fore.Rotation) * low.c1.Rotation:Inverse())
	cf[FORE] = cf[ARM] * c0[FORE] * low.c1
end

function Giant:part(name: string): CFrame
	return (self.cf and self.cf[name]) or self.a.root.CFrame
end
-- (where a piece hangs from the one above it: an elbow, a shoulder)
function Giant:joint(name: string): Vector3
	local j = self.joints[name]
	return ((if j.up then self:part(j.up) else self.a.root.CFrame) * j.base).Position
end
function Giant:fist(side: string): CFrame
	local j = self.joints["Fore" .. side]
	return self:part("Fore" .. side) * (if j then fistOf(j.to) else IDENT)
end
Giant.show = Person.show
function Giant:hide(): any
	self.a:hide()
	return self
end
function Giant:rest() end

return Acting
