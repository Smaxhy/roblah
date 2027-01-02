--[[
	THE BOSS'S SET (BitLeveling, client): what a filmed boss scene is built with. client/Cinematics
	plays the plan; the ideas themselves are in client/BossStagings, one function each. This file
	is the kit they share:

		local C = BossSet.new(d, S, P, api, model, info)
	C.H, C.R           how tall and how wide the boss is, in studs
	C:p(f, s, u)       a point: f toward you, s to the side, u up, all in heights of the boss
	C:spot(name)       a named spot of its room (server/HunterLive: Landmarks.stage), or nil
	C:shot(seconds, from, to, at, at2, o)         the camera, in order (o: ease, fov, roll, blur, dof, keep)
	C:outside(shot)                               that shot is never taken from inside its body (client/LastBlow asks for each)
	C:move(t0, t1, CFrame, ease)                  its whole body goes there (from where it stands; feet down)
	C:pose(t0, t1, { Torso = CFrame, ... }, ease) its limbs go there, over its own idling
	C:still(t0, t1)                               its own idling stops (a statue, a sleeper)
	C:at(t, f)                                    something happens
	C:fx(name, ...)                               client/FxPieces, in this boss's colours
	C:block(size, cf, color, material, class)     a piece of the set; gone after the scene
	C:sword, C:shield, C:throne, C:book...        whole things for it (client/BossProps)
	C:throw(part, velocity, spin, seconds)        a piece, or a whole thing, flies, falls and lies there
	C:lights(k)                                   the room's own lights, 0 out to 1 as they were
	C:eyes(k)                                     its eyes, 0 shut to 1 open
	C:stone(color, material) / C:unstone(k)       it is made of stone; and is itself again up to there (0 to 1)
	C:actor(actor)                                somebody who is in the scene too (client/Actors): stepped here
	C:lens(at, dist, up, yaws)                    where a lens stands so nothing is between it and `at`
	C:frame(seconds, a, b, o)                     a shot that fills the picture, whatever its size (what, yaw, up, fill)
	C:burn(t0, t1[, {tone, most}])                it goes out as light, all of it at once (most: how much of it
	                                              the light may cover before the last blink, 0.55 when left out)
	C:finish(t, o)                                its face as it roars, its name over the whole of it, and
	                                              the camera goes back to you, without a cut

	The boss's root is the server's and never moves here: only its joints do, on this client, and they
	are let go of the moment the scene ends or is skipped. Whatever is changed is put back in one place
	(P.cleanup). Low devices get a third of the pieces (C.few) and none of the haze.
]]
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local BossSet = {}
local Stage = {}
Stage.__index = Stage

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local IDENT = CFrame.identity
local BLACK = Color3.new(0, 0, 0)

local function optional(name: string): any
	local ok, m = pcall(function()
		return require(script.Parent:FindFirstChild(name) :: any)
	end)
	return if ok then m else nil
end
-- (what stands and lies in a scene: a blade, a throne, a book, each a thing of many pieces)
require(script.Parent:WaitForChild("BossProps"))(Stage)
local ClearView: any = optional("ClearView")
local Dance: any = nil
local Pieces: any = nil
local Shipped: any = nil
local Figure: any = nil

local function rx(d: number): CFrame
	return A(math.rad(d), 0, 0)
end
local function rz(d: number): CFrame
	return A(0, 0, math.rad(d))
end
-- ITS ROAR: chest out, arms thrown down and wide, its face at you (never at the ceiling: a low lens saw
-- a chin). Then what it does with its body while its name is up: bent at you, ready
BossSet.ROAR = { Torso = rx(-7), Body = rx(8), Head = rx(-2), Jaw = rx(36), ArmR = rx(-26) * rz(30), ArmL = rx(-26) * rz(-30), WingR = rz(40), WingL = rz(-40) }
BossSet.GLARE = { Torso = rx(-15), Body = rx(2), Head = rx(3), Jaw = rx(8), ArmR = rx(12) * rz(17), ArmL = rx(22) * rz(-17), WingR = rz(18), WingL = rz(-18) }
-- (the end's own times: the roar, the name, the way home)
BossSet.FACE, BossSet.NAME, BossSet.HOME = 0.5, 1.2, 0.8

local function flat(v: Vector3): Vector3?
	local f = V(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else nil
end

function BossSet.new(d: any, S: any, P: any, api: any, model: Model, info: any): any
	Dance = Dance or optional("BossDance")
	if Pieces == nil then
		Pieces = optional("FxPieces") or false
		Shipped = optional("FxShipped") or false
		Figure = optional("FxFigure") or false
	end
	local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart") :: any
	if not root then
		return nil
	end
	local self: any = setmetatable({ d = d, S = S, P = P, api = api, model = model, root = root, info = info }, Stage)
	local B = api.bounds(model)
	if not B then
		return nil
	end
	local here = root.CFrame.Position
	local floor = api.groundY(V(here.X, B.bottom + 1, here.Z), P.ignore)
	-- (one that hovers is measured from the floor under it)
	floor = if math.abs(floor - B.bottom) < math.max(8, (info.hover or 0) + 6) then floor else B.bottom
	-- (a loose piece far under it isn't its foot: then the floor is what its own middle stands over)
	local tall = info.tall or (B.top - B.bottom)
	if B.bottom < here.Y - tall * 1.05 - (info.hover or 0) then
		floor = api.groundY(here, P.ignore)
		if here.Y - floor > tall * 1.1 + (info.hover or 0) then
			floor = here.Y - tall * 0.5 -- (over a pit: not the bottom of it)
		end
	end
	-- (one still under the street says where the street is)
	floor = info.floor or floor
	self.floor = floor
	self.H = math.clamp(info.tall or (B.top - B.bottom), 5, 60)
	self.R = math.clamp(math.max(B.size.X, B.size.Z) * 0.5, 1.5, self.H * 1.1)
	-- (one of a place's own that rides over the floor is looked at where it is: nobody wrote down how high, and the lens
	-- looked at the floor under it. The picture was its hem, and in its own entrance its head was cut off)
	if not info.hover and B.bottom - floor > 1 then
		info.hover = math.min(B.bottom - floor, self.H)
		self.ride = info.hover
	end
	-- (how wide the picture is for its height: an upright phone sees half as wide as it is tall)
	self.aspect = 16 / 9
	pcall(function()
		local v = Workspace.CurrentCamera.ViewportSize
		if v.X > 50 and v.Y > 50 then
			self.aspect = math.clamp(v.X / v.Y, 0.4, 16 / 9)
		end
	end)
	self.foot = V(here.X, floor, here.Z)
	self.rise = here.Y - floor
	-- (which way it faces: its own front, for everybody in the party, unless its back is to you; in a fight, always
	-- its own. The server turns it to whoever comes in: Npcs.face)
	local toYou = flat(S.me - here) or V(0, 0, 1)
	local own = flat(root.CFrame.LookVector) or toYou
	self.front = if info.live or own:Dot(toYou) > -0.3 then own else toYou
	self.toYou = toYou
	self.side = self.front:Cross(UP).Unit * (info.hand or 1)
	self.hue = info.hue
	self.low = false
	pcall(function()
		-- (client/Graphics writes the level in force on you)
		self.low = ((game:GetService("Players") :: any).LocalPlayer :: any):GetAttribute("Graphics") == "low"
	end)
	pcall(function()
		self.low = self.low or (optional("CombatFx") :: any).quality().low == true
	end)
	self.few = if self.low then 0.34 else 1
	self.t = 0
	self.moves, self.poses, self.stills = {}, {}, {}
	self.flying = {}
	self.cast = {}
	self.dim, self.lit01 = 1, 1
	self.rng = Random.new(math.floor(math.abs(here.X * 7 + here.Z * 13)) % 100000 + 1)
	if Pieces then
		pcall(function()
			self.look = Pieces.look({ at = self.foot, dir = self.front, hue = info.hue, accent = info.accent, me = true, tier = if info.rank >= 6 then 6 else 5, floor = floor })
		end)
	end
	-- the one state the joints are read from (client/MonsterAnim asks BossDance.staged each frame)
	self.state = { joints = {}, body = nil, still = 0 }
	if Dance then
		Dance.stage(model, self.state)
	end
	-- (the boss went, killed or cleared away: false, and Cinematics ends it)
	P.tick = function(t: number, dt: number): boolean
		if not model.Parent then
			return false
		end
		self:tick(t, dt)
		return true
	end
	P.cleanup = P.cleanup or {}
	table.insert(P.cleanup, function()
		self:over()
	end)
	return self
end

-- ── where ───────────────────────────────────────────────────────────────────────────────
-- (what looks at its chest or its face rides up with it; what is at its feet stays on the floor)
function Stage:up(u: number): Vector3
	return UP * ((self.ride or 0) * math.clamp(u * 2, 0, 1))
end
function Stage:p(f: number, s: number, u: number): Vector3
	return self.foot + (self.front * f + self.side * s + UP * u) * self.H + self:up(u)
end
-- (the same, from the outside of its body: no lens inside a wide boss)
function Stage:out(f: number, s: number, u: number): Vector3
	local wide = math.max(0, self.R - self.H * 0.35)
	local d = self.front * f + self.side * s
	local way = if d.Magnitude > 1e-3 then d.Unit else self.front
	return self.foot + (d + UP * u) * self.H + way * wide + self:up(u)
end
-- how far it is that way before a wall (or `most`)
function Stage:room(from: Vector3, way: Vector3, most: number): number
	return self.api.probe(from, way, most, self.P.ignore)
end
-- a named spot of the room -> its CFrame and its holder (Attributes: Seat, Clear, Open...), or nil:
-- it may not have streamed in, and the islands' places have none
function Stage:spot(name: string): (CFrame?, Instance?)
	if self.spots == nil then
		self.spots = false
		pcall(function()
			local near = math.huge
			for _, q in Workspace:GetDescendants() do
				if q.Name == "BossStage" and q:IsA("BasePart") then
					local b = q:FindFirstChild("Boss")
					local far = b and (b.WorldCFrame.Position - self.foot).Magnitude or math.huge
					if far < 40 and far < near then
						self.spots, near = q, far
					end
				end
			end
		end)
	end
	local a = self.spots and self.spots:FindFirstChild(name)
	return a and a.WorldCFrame, a
end

-- ── the camera ──────────────────────────────────────────────────────────────────────────
function Stage:above(eye: Vector3): Vector3
	local y = self.api.groundY(eye + UP * 5, self.P.ignore)
	return if y > eye.Y - 0.3 and y < eye.Y + 8.5 then V(eye.X, y + 0.8, eye.Z) else eye
end
-- (a pillar right beside the lens was half the picture: a few feet away from whatever solid stands next to it)
local BESIDE = 3
function Stage:beside(eye: Vector3, at: Vector3): Vector3
	local d = V(at.X - eye.X, 0, at.Z - eye.Z)
	if d.Magnitude < 1 then
		return eye
	end
	local ahead = d.Unit
	local side = V(-ahead.Z, 0, ahead.X)
	local push = 0
	for s = -1, 1, 2 do
		for _, way in { side * s, (side * s + ahead).Unit } do
			local free = self:room(eye, way, BESIDE)
			if free < BESIDE - 0.05 then
				push = if math.abs(BESIDE - free) > math.abs(push) then -s * (BESIDE - free) else push
			end
		end
	end
	if push == 0 then
		return eye
	end
	-- (only as far as there is room on the other side)
	local way = side * math.sign(push)
	return eye + way * math.min(math.abs(push), math.max(0, self:room(eye, way, BESIDE + 1) - 1))
end
function Stage:shot(dur: number, from: Vector3, to: Vector3, at: Vector3, at2: Vector3?, o: any?)
	o = o or {}
	local eye0, eye1 = from, to
	if not o.keep then
		-- (a wall behind the lens: the shot moves in, each end on its own line, so it still glides)
		eye0 = self.api.clearEye(at, from, self.P.ignore)
		eye1 = self.api.clearEye(at2 or at, to, self.P.ignore)
		eye0, eye1 = self:beside(eye0, at), self:beside(eye1, at2 or at)
	end
	-- (a step up in the floor: a low lens stands on it, never in it)
	eye0, eye1 = self:above(eye0), self:above(eye1)
	self.P:shot(dur, self.api.MOVES.dolly(eye0, eye1, at, at2 or at), { ease = o.ease or "smooth", fov = o.fov, roll = o.roll, blur = o.blur, dof = o.dof, collide = false })
	-- (where it was meant to be, before any wall: see Stage:outside)
	local made = self.P.shots[#self.P.shots]
	made.want = { move = made.move, from = from, to = to, at = at, at2 = at2 or at }
	self.t += dur
	self.lastEye, self.lastAt, self.lastFov = eye1, at2 or at, o.fov and (o.fov[2] or o.fov[1]) or 60
	return self
end
function Stage:at(t: number, f: () -> ())
	self.P:at(t, f)
	return self
end
-- how much of its own body (a raised axe, a wing, a shoulder) and of the room is between a lens and `at`
function Stage:between(eye: Vector3, at: Vector3, near: number): number
	local d = eye - at
	local len = d.Magnitude
	if len < 0.1 then
		return 9
	end
	local free = self.api.probe(at, d, len, self.P.ignore)
	local score = if free < len - 0.6 then 3 * (1 - free / len) + 1 else 0
	local least = self.H * 0.05
	-- (one still under the street: where its parts are going to be)
	local down = at - (self.lifted or Vector3.zero)
	for _, q in self:skin() do
		local size = q.Size
		if size.Magnitude > least and (q.CFrame.Position - down).Magnitude > near then
			local a = q.CFrame:PointToObjectSpace(down)
			local v = q.CFrame:VectorToObjectSpace(d)
			local lo, hi = near / len, 1
			for _, ax in { "X", "Y", "Z" } do
				local o, w, h = (a :: any)[ax], (v :: any)[ax], (size :: any)[ax] * 0.5
				if math.abs(w) < 1e-5 then
					if math.abs(o) > h then
						hi = -1
					end
				else
					local t1, t2 = (-h - o) / w, (h - o) / w
					lo, hi = math.max(lo, math.min(t1, t2)), math.min(hi, math.max(t1, t2))
				end
			end
			if hi > lo then
				score += 0.35 + math.min(1, size.Magnitude / self.H)
			end
		end
	end
	return score
end
-- all there is of it, for measuring only. (MKShown: a block out of sight while its shape comes, Hunter/MonsterKit: it is
-- there all the same)
function Stage:bulk(): { BasePart }
	if not self.bulkParts then
		self.bulkParts = {}
		for _, q in self.model:GetDescendants() do
			if q:IsA("BasePart") and math.min(q.Transparency, tonumber(q:GetAttribute("MKShown")) or 1) < 0.95 then
				table.insert(self.bulkParts, q)
			end
		end
	end
	return self.bulkParts
end
-- is a lens there inside a piece of it (2), or is one right before the glass (1)? `grown`: how near is too near
function Stage:within(eye: Vector3, at: Vector3?, grown: number, reach: number?): (number, number)
	local way = if at then at - eye else Vector3.zero
	local near = math.min(reach or 5, way.Magnitude * 0.4)
	local ahead = if at and near > 0.1 then way.Unit * near else nil
	local least, worst, out = self.H * 0.05, 0, 0
	-- (the way out of it: away from its own middle, on the level)
	local off = (eye - self.foot) * V(1, 0, 1)
	local away = if off.Magnitude > 0.5 then off.Unit else self.front
	for _, q in self:bulk() do
		local size = q.Size
		local long = size.Magnitude
		if long > least and (q.CFrame.Position - eye).Magnitude < long * 0.5 + near + grown * 2 then
			local o = q.CFrame:PointToObjectSpace(eye)
			local hx, hy, hz = size.X * 0.5 + grown, size.Y * 0.5 + grown, size.Z * 0.5 + grown
			if math.abs(o.X) < hx and math.abs(o.Y) < hy and math.abs(o.Z) < hz then
				local w = q.CFrame:VectorToObjectSpace(away)
				local k = math.huge
				for _, ax in { { o.X, w.X, hx }, { o.Y, w.Y, hy }, { o.Z, w.Z, hz } } do
					if math.abs(ax[2]) > 1e-4 then
						k = math.min(k, ((if ax[2] > 0 then ax[3] else -ax[3]) - ax[1]) / ax[2])
					end
				end
				worst, out = 2, math.max(out, k)
			elseif ahead and worst == 0 then
				local w = q.CFrame:VectorToObjectSpace(ahead)
				local lo, hi = 0, 1
				for _, ax in { { o.X, w.X, hx }, { o.Y, w.Y, hy }, { o.Z, w.Z, hz } } do
					if math.abs(ax[2]) < 1e-5 then
						hi = if math.abs(ax[1]) > ax[3] then -1 else hi
					else
						local t1, t2 = (-ax[3] - ax[1]) / ax[2], (ax[3] - ax[1]) / ax[2]
						lo, hi = math.max(lo, math.min(t1, t2)), math.min(hi, math.max(t1, t2))
					end
				end
				if hi > lo then
					worst = 1
				end
			end
		end
	end
	return worst, out
end
-- how far its body reaches from its middle, that way
function Stage:span(way: Vector3): number
	local far, least = 0, self.H * 0.05
	for _, q in self:bulk() do
		local size, cf = q.Size, q.CFrame
		if size.Magnitude > least then
			local half = math.abs(cf.RightVector:Dot(way)) * size.X + math.abs(cf.UpVector:Dot(way)) * size.Y + math.abs(cf.LookVector:Dot(way)) * size.Z
			far = math.max(far, (cf.Position - self.foot):Dot(way) + half * 0.5)
		end
	end
	return far
end
-- NO PICTURE FROM INSIDE IT. A shot is worked out from how tall and how wide a boss is; a wing thrown wide, a shield
-- like a door or a pillar at its back (it pulls the lens in) can still leave the lens in the middle of it. As the shot
-- begins, with the body as it stands then: if either end or its middle is in a piece of it, the whole shot is turned
-- round what it looks at, or taken from farther off, till it is clear. Then, whatever it does, the lens is let out
local TURNS = { 20, -20, 40, -40, 62, -62, 88, -88, 116, -116, 150, -150 }
function Stage:outside(shot: any)
	local was, want = shot.move, shot.want
	want = if want and want.move == was then want else nil
	local deg, far = 0, 1
	local chosen, let, over = false, 0, nil :: number?
	local function place(k: number, turn: number, more: number): (Vector3, Vector3, number)
		if turn == 0 and more == 1 then
			local e, a = was(k)
			local meant = if want then (want.from:Lerp(want.to, k) - a).Magnitude else (e - a).Magnitude
			return e, a, 1 - math.clamp((e - a).Magnitude / math.max(1, meant), 0, 1)
		end
		local e, a
		if want then
			e, a = want.from:Lerp(want.to, k), want.at:Lerp(want.at2, k)
		else
			e, a = was(k)
		end
		local d = CFrame.fromAxisAngle(UP, math.rad(turn)):VectorToWorldSpace(e - a) * more
		local to = V(a.X + d.X, math.max(a.Y + d.Y, self.floor + 0.8), a.Z + d.Z)
		local got = self:above(self.api.clearEye(a, to, self.P.ignore))
		return got, a, 1 - math.clamp((got - a).Magnitude / math.max(1, d.Magnitude), 0, 1)
	end
	local function bad(turn: number, more: number): number
		local n = 0
		for _, k in { 0, 0.3, 0.55, 0.8, 1 } do
			local e, a, pulled = place(k, turn, more)
			local w = self:within(e, a, 0.9)
			n += (if w == 2 then 10 elseif w == 1 then 4 else 0) + pulled * 2
		end
		return n
	end
	shot.move = function(k: number)
		if not chosen then
			chosen = true
			-- (one that is fine as it was meant stays so: riding the arrow in ends close to its chest, and turned
			-- away from there it ended behind an arm)
			local fine = true
			for i = 0, 12 do
				-- (and not pulled in by something solid: so close it sees nothing but a chest)
				local e, a, pulled = place(i / 12, 0, 1)
				fine = fine and pulled < 0.35 and self:within(e, a, 0.3, 3.2) == 0
			end
			local least = if fine then 0 else bad(0, 1)
			if least >= 4 then
				for _, more in { 1, 1.35 } do
					for i, turn in TURNS do
						local n = bad(turn, more) + i * 0.08 + (more - 1)
						if n < least then
							deg, far, least = turn, more, n
						end
					end
					if least < 3 then
						break
					end
				end
			end
		end
		local e, a = place(k, deg, far)
		-- (and if it leans into the lens, or an arm comes by)
		local need, at = 0, e
		local off = (e - self.foot) * V(1, 0, 1)
		local away = if off.Magnitude > 0.5 then off.Unit else self.front
		for _ = 1, 4 do
			local w, out = self:within(at, nil, 0.5)
			if w < 2 then
				break
			end
			need += out + 0.05
			at = e + away * need
		end
		-- (or falls right before it: over it, then)
		local rise = if self:within(at, a, 0.7) > 0 then self.H * 0.4 else 0
		-- (its first picture is up there at once: an arm was right before the glass in it)
		local had = over or rise
		local up = had + (rise - had) * (if rise > had then 0.45 else 0.2)
		over = up
		let = if need > let then need else let + (need - let) * 0.12
		if let > 0.05 then
			e = self:above(e + away * math.max(0, math.min(let, self.api.probe(e, away, let + 1, self.P.ignore) - 1)))
		end
		if up > 0.05 then
			e += UP * math.max(0, math.min(up, self.api.probe(e, UP, up + 1, self.P.ignore) - 1))
		end
		return e, a
	end
end
-- where to stand to see `at` from `dist` away and `up` over it: of these angles off its front (degrees,
-- + to its side), the first with nothing in the way, or the one with the least
function Stage:lens(at: Vector3, dist: number, up: number, yaws: { number }?): (Vector3, number, number)
	local best, bestYaw, least = nil, 0, math.huge
	for i, yaw in yaws or { 24, -24, 38, -38, 10, -10, 52, -52 } do
		local a = math.rad(yaw)
		local eye = at + (self.front * math.cos(a) + self.side * math.sin(a)) * dist + UP * up
		if eye.Y < self.floor + 0.7 then
			eye = V(eye.X, self.floor + 0.7, eye.Z)
		end
		local score = self:between(eye, at, self.H * 0.17) + i * 0.02
		if score < least then
			best, bestYaw, least = eye, yaw, score
		end
	end
	return best or at + self.front * dist, bestYaw, least
end
-- (its head's own size: a bear's is as long as it is wide, a bat's is mostly ears)
function Stage:skull(): Vector3
	local j = self:joint("Head")
	local p = j and j.Part1
	local s = if p then p.Size else V(1, 1, 1) * (self.H * 0.2)
	return V(math.min(s.X, self.H * 0.6), math.min(s.Y, self.H * 0.6), math.min(s.Z, self.H * 0.6))
end
-- a shot by what is in it: a.what "face", "chest" or "whole"; a.fill how much of the picture's height it
-- takes; a.yaw off its front; a.up how high the lens is over what it looks at (heights of the boss);
-- a.off to push it to one side of the picture (-1 to 1). It goes from a to b
-- (its head sits down behind its own chest or shield, which are one piece: seen from over them. Or it
-- wears a beast's head over its face: from under that)
local HIGH: { [string]: number } = { hc_warden = 0.85, trial_boss_2 = 0.45, ice_elf_warchief = -0.32, wb_bastion = 0.3, wb_tessera = 0.25, wb_stormcrown = 0.5 }
function Stage:frame(dur: number, a: any, b: any?, o: any?)
	o = o or {}
	local fov = o.fov or { 46, 42 }
	local over = HIGH[self.info.id or ""] or 0
	local function stand(q: any, deg: number, yaws: any): (Vector3, Vector3, number)
		local what = q.what or "whole"
		local lift = (self.info.hover or 0)
		local head = self:where("Head")
		local skull = self:skull()
		local tall = if what == "face" then math.max(self.H * 0.34, skull.Y * 1.35, skull.Z * 1.15) elseif what == "chest" then self.H * 0.55 else self.H * 1.06
		local at = if what == "face" then V(self.foot.X, head.Y, self.foot.Z) + self.front * math.clamp((head - self.foot):Dot(self.front), -self.R, self.R)
			elseif what == "chest" then self.foot + UP * (self.H * 0.66 + lift)
			else self.foot + UP * (self.H * 0.5 + lift)
		-- (a very tall hat, two long blades before the face: a scene may say where the face is, and how much more room it wants)
		local own = if what == "face" then self.faceAt else nil
		if own then
			at -= UP * (self.H * (own.down or 0))
			tall *= own.wide or 1
		end
		-- (one that is wider than it is tall is framed by its width: the picture is 16 by 9)
		local wide = if what == "whole" then math.min(self.R, self.H) * 2 / 1.7 else 0
		local narrow = self.aspect < 1
		if narrow then
			-- (upright: by its width too, a face and a body, or half of it stood outside)
			wide = math.min((if what == "face" then skull.X * 1.2 elseif what == "chest" then self.H * 0.4 else math.min(self.R * 1.5, self.H * 0.8)) / self.aspect, tall * 1.8)
		end
		local dist = math.max(tall, wide) / (q.fill or 0.8) * 0.5 / math.tan(math.rad(deg) * 0.5)
		if what ~= "face" then
			dist += math.min(self.R, self.H * 0.6) * 0.5
		end
		local eye, yaw, inWay = self:lens(at, dist, (q.up or 0) * self.H + (if what == "face" then dist * over else 0), yaws)
		-- (a door for a chest, a shield, a crown as wide as a well: its face is seen from over it)
		if what == "face" and over == 0 and inWay > 0.5 then
			for _, more in { 0.3, 0.55 } do
				local e, y, w = self:lens(at, dist, (q.up or 0) * self.H + dist * more, yaws)
				if w < inWay - 0.3 then
					eye, yaw, inWay, over = e, y, w, more
				end
			end
		end
		local right = (at - eye).Unit:Cross(UP)
		local aim = at - right * ((q.off or 0) * (if narrow then 0.25 else 1) * dist * math.tan(math.rad(deg) * 0.5) * 0.9)
		return eye, aim, yaw
	end
	local first = a.yaw
	local e0, t0, yaw = stand(a, fov[1], first and { first, -first, first * 0.5, -first * 0.5, first * 1.6, -first * 1.6 })
	local e1, t1 = e0, t0
	if b then
		-- (the same side of it: a lens never crosses over between the ends of one shot)
		local own = b.yaw or a.yaw
		e1, t1 = stand(b, fov[2] or fov[1], { if own then math.abs(own) * (if yaw < 0 then -1 else 1) else yaw * 0.8 })
	end
	self:shot(dur, e0, e1, t0, t1, { ease = o.ease or "out", fov = fov, roll = o.roll, blur = o.blur, dof = o.dof })
	if a.what == "face" then
		-- (wherever its head goes, bent down or thrown back, the lens goes with it, a little behind)
		local shot = self.P.shots[#self.P.shots]
		local was, home = shot.move, self:where("Head")
		local lag: Vector3? = nil
		shot.move = function(k: number)
			local eye, aim = was(k)
			local head = self:where("Head")
			local go = head - home
			lag = if lag then (lag :: Vector3):Lerp(go, 0.35) else go
			local off = lag :: Vector3
			local at = eye + off
			if at.Y < self.floor + 0.8 then
				at = V(at.X, self.floor + 0.8, at.Z)
			end
			return at, aim + off
		end
	elseif a.what ~= "chest" then
		-- (it may rear up in it: its head is never cut off by the top of the picture)
		local shot = self.P.shots[#self.P.shots]
		local was = shot.move
		local half = math.rad(math.min(fov[1], fov[2] or fov[1])) * 0.5
		local over = math.max(self:skull().Y * 0.75, self.H * 0.1)
		shot.move = function(k: number)
			local eye, aim = was(k)
			local top = self:where("Head") + UP * over
			local function pitch(p: Vector3): number
				local d = p - eye
				return math.atan2(d.Y, (d * V(1, 0, 1)).Magnitude)
			end
			local need = pitch(top) - half * 0.74 - pitch(aim)
			if need > 0 then
				local d = aim - eye
				local along = d * V(1, 0, 1)
				local up = math.min(math.rad(50), pitch(aim) + need)
				aim = eye + along + UP * (along.Magnitude * math.tan(up))
			end
			return eye, aim
		end
	end
	return self
end

-- ── the body ────────────────────────────────────────────────────────────────────────────
-- (keys in time: each goes from the one before it to its own by t1)
local function key(list: { any }, t0: number, t1: number, v: any, ease: string?)
	-- (in the order they happen, not the order they were written in: a scene that set its end first had its last
	-- pose left on it as it ended)
	local at = #list + 1
	while at > 1 and list[at - 1].t0 > t0 do
		at -= 1
	end
	table.insert(list, at, { t0 = t0, t1 = math.max(t0 + 1e-3, t1), v = v, ease = ease or "smooth" })
end
function Stage:move(t0: number, t1: number, cf: CFrame, ease: string?)
	key(self.moves, t0, t1, cf, ease)
	return self
end
function Stage:pose(t0: number, t1: number, joints: { [string]: CFrame }, ease: string?)
	key(self.poses, t0, t1, joints, ease)
	return self
end
function Stage:still(t0: number, t1: number)
	table.insert(self.stills, { t0, t1 })
	return self
end
-- turned about its own feet, then set down somewhere: right, up and back of where it stands (studs)
function Stage:feet(offset: Vector3, turn: CFrame?): CFrame
	return F(offset) * F(0, -self.rise, 0) * (turn or IDENT) * F(0, self.rise, 0)
end
-- a place in the room, as a move for the body: its feet at `at`, facing `way`
function Stage:stand(at: Vector3, way: Vector3?, turn: CFrame?): CFrame
	local w = flat(way or self.front) or self.front
	local world = CFrame.fromMatrix(at + UP * self.rise, w:Cross(UP), UP, -w)
	return self.root.CFrame:Inverse() * world * F(0, -self.rise, 0) * (turn or IDENT) * F(0, self.rise, 0)
end

local function value(list: { any }, t: number, blend: (any, any, number) -> any, zero: any, ease: any): any
	local v = zero
	for _, k in list do
		if t < k.t0 then
			break
		end
		-- (one that begins before the last is over takes it from wherever it is by then: it used to wait for it, and
		-- was half way through itself the moment it came: an arm half round in one frame)
		v = if t >= k.t1 then k.v else blend(v, k.v, ease(k.ease, (t - k.t0) / (k.t1 - k.t0)))
	end
	return v
end
local function mix(a: CFrame, b: CFrame, k: number): CFrame
	return a:Lerp(b, k)
end
-- EVERY BODY ANSWERS. The poses are written for a body with a torso and two arms (or a beast's Body); a spider, a
-- worm, a hive or a thing of tentacles had none of those joints, and stood there through its own roar. What it is
-- asked to do goes to what it has: fore legs for arms, its first segments for a torso, its mandibles for a jaw.
local function part(cf: CFrame?, k: number): CFrame?
	return cf and IDENT:Lerp(cf, k)
end
function Stage:fits(joints: { [string]: CFrame }): { [string]: CFrame }
	local has = self.has
	if not has or (self.hasN or 0) < 1 then
		has = {}
		self.hasN = 0
		for _, j in self.model:GetDescendants() do
			if j:IsA("Motor6D") and string.sub(j.Name, -5) == "Joint" then
				has[string.sub(j.Name, 1, -6)] = true
				self.hasN += 1
			end
		end
		self.has = has
	end
	if (has.Torso or next(joints) == nil) and (has.ArmR or has.Orb1) and (has.Jaw or not has.MandL) then
		return joints
	end
	local out = table.clone(joints)
	local function give(name: string, cf: CFrame?)
		if cf and has[name] and not out[name] then
			out[name] = cf
		end
	end
	if not has.Torso then
		give("Body", part(joints.Torso, 0.5))
	end
	if not has.Torso and not has.Body then
		local b = joints.Body or joints.Torso
		for i = 1, 3 do
			give("Seg" .. i, part(b, 0.3))
		end
	end
	if not has.Head and has.Body and joints.Head then
		out.Body = (out.Body or IDENT) * part(joints.Head, 0.35)
	end
	if not has.ArmR then
		for _, s in { "R", "L" } do
			local arm = joints["Arm" .. s]
			give("Leg" .. s .. "1", part(arm, 0.32))
			give("Wing" .. s, part(arm, 0.25))
		end
		for i = 1, 8 do
			give("Tent" .. i, part(if i % 2 == 0 then joints.ArmL else joints.ArmR, 0.35))
		end
	end
	if not has.Jaw and has.MandL and joints.Jaw then
		local open = math.clamp(select(1, joints.Jaw:ToOrientation()), -0.8, 0.8)
		give("MandL", A(0, 0, -math.abs(open) * 0.7))
		give("MandR", A(0, 0, math.abs(open) * 0.7))
	end
	return out
end
local function mixAll(a: any, b: any, k: number): any
	local out = {}
	for n, cf in a do
		out[n] = cf:Lerp(b[n] or IDENT, k)
	end
	for n, cf in b do
		if not a[n] then
			out[n] = IDENT:Lerp(cf, k)
		end
	end
	return out
end

-- a small thing of the room's own (a crate, a bedroll, a candle) right in front of the lens isn't drawn
-- while it is there: at that distance it would be all there is to see
local NEAR = 3.2
BossSet.REST = 0.18 -- (seconds its own idling takes to come to rest, and to start again twice that)
function Stage:clearRoom()
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local eye = cam.CFrame.Position
	local by = self.inWay or {}
	self.inWay = by
	pcall(function()
		if not self.nearBy then
			local o = OverlapParams.new()
			o.FilterType = Enum.RaycastFilterType.Exclude
			local not_ = { self.model, self.S.folder }
			for _, p in Players:GetPlayers() do
				if p.Character then
					table.insert(not_, p.Character)
				end
			end
			o.FilterDescendantsInstances = not_
			o.MaxParts = 16
			self.nearBy = o
		end
		for _, q in Workspace:GetPartBoundsInRadius(eye, NEAR, self.nearBy) do
			if q.Size.Magnitude < 12 and math.min(q.Size.X, q.Size.Z) < 7 then
				local had = false
				for _, w in by do
					had = had or w[1] == q
				end
				if not had then
					table.insert(by, { q, q.LocalTransparencyModifier })
					q.LocalTransparencyModifier = 1
				end
			end
		end
	end)
	for i = #by, 1, -1 do
		local w = by[i]
		if (w[1].CFrame.Position - eye).Magnitude > NEAR + w[1].Size.Magnitude * 0.5 + 0.6 then
			w[1].LocalTransparencyModifier = w[2]
			table.remove(by, i)
		end
	end
end
-- what circles a boss (Hunter/BossLooks: orbs, books, candles) is not drawn while it is between the
-- lens and the boss: a shot is never of the back of an orb
function Stage:clearLens()
	self:clearRoom()
	-- (and the hall's own furniture between the lens and it, or whoever it is about: client/ClearView)
	pcall(function()
		local heads = { self:where("Head"), self.foot + UP * (self.H * 0.45) }
		for _, a in self.cast do
			if a.root and a.root.Parent then
				table.insert(heads, a.root.Position + UP * 1.4)
			end
		end
		ClearView.film(heads)
	end)
	if self.hidden then
		return
	end
	if not self.orbits then
		self.orbits = {}
		for _, q in self.model:GetDescendants() do
			if q:IsA("BasePart") and (q.Name == "LookOrbit" or q.Name == "LookVoidRing" or q.Name == "LookFlame") then
				table.insert(self.orbits, q)
			end
		end
	end
	if #self.orbits == 0 then
		return
	end
	local eye = Workspace.CurrentCamera.CFrame.Position
	local far = math.max(1, (self:where("Head") - eye).Magnitude)
	for _, q in self.orbits do
		local d = (q.CFrame.Position - eye).Magnitude
		q.LocalTransparencyModifier = 1 - math.clamp((d / far - 0.72) / 0.14, 0, 1)
	end
end
function Stage:tick(t: number, dt: number)
	if self.done then
		return
	end
	-- (it can be taken away in the middle of its own scene: the round ended, the last one left)
	local _, here = pcall(function()
		return self.model.Parent ~= nil
	end)
	here = here == true
	if here then
		self:clearLens()
	end
	local st = self.state
	local ease = self.api.ease
	st.body = if #self.moves > 0 then value(self.moves, t, mix, IDENT, ease) else nil
	st.joints = if #self.poses > 0 then value(self.poses, t, mixAll, {}, ease) else {}
	local still = 0
	for _, s in self.stills do
		if t >= s[1] and t < s[2] then
			-- (it comes to rest over a moment: switched off in one frame, whatever its arms were doing jumped
			-- half way round. One that is still from a scene's first frame is so from the cut)
			still = math.max(still, if s[1] <= 0.05 then 1 else math.min(1, (t - s[1]) / BossSet.REST))
		elseif t >= s[2] and t < s[2] + 0.35 then
			still = math.max(still, 1 - (t - s[2]) / 0.35)
		end
	end
	st.still = still
	if (self.alive01 or still > 0) and not self.stoned and not self.hidden then
		-- (its own idling is off while it is still and while its name is up; it breathes)
		local b = math.sin(t * 4.2) * 1.6
		st.joints = table.clone(st.joints)
		st.joints.Torso = (st.joints.Torso or IDENT) * rx(b)
		st.joints.Head = (st.joints.Head or IDENT) * rx(-b * 0.7)
	end
	st.joints = self:fits(st.joints)
	self.said = false
	self:late(dt)
	if self.each then
		self.each(t, dt)
	end
	if here then
		self:shine(t, dt)
	end
	for _, a in self.cast do
		pcall(a.step, a, dt)
	end
	-- the pieces in the air (one that comes at the lens is gone before it fills the picture)
	local eye = Workspace.CurrentCamera and Workspace.CurrentCamera.CFrame.Position
	for i = #self.flying, 1, -1 do
		local q = self.flying[i]
		q.t += dt
		q.v += V(0, -q.g, 0) * dt
		q.at += q.v * dt
		q.turn = q.turn * A(q.spin.X * dt, q.spin.Y * dt, q.spin.Z * dt)
		local lie = self.floor + q.half
		local down = false
		if q.at.Y < lie and q.v.Y < 0 then
			q.at = V(q.at.X, lie, q.at.Z)
			if q.v.Magnitude > 14 and q.hops < 2 then
				q.hops += 1
				q.v = V(q.v.X * 0.45, -q.v.Y * 0.28, q.v.Z * 0.45)
				q.spin *= 0.5
			else
				down = true
			end
		end
		if q.set then
			self:put(q.set, F(q.at) * q.turn)
		else
			q.part.CFrame = F(q.at) * q.turn
		end
		if eye then
			-- (one that comes at the lens, or between it and the boss's face, isn't drawn)
			local size = q.big
			local head = self:where("Head")
			local d = head - eye
			local along = math.clamp((q.at - eye):Dot(d) / math.max(1, d:Dot(d)), 0, 1)
			local off = (q.at - (eye + d * along)).Magnitude
			local hit = (q.at - eye).Magnitude < size * 1.1 + self.H * 0.2 or (along > 0.02 and along < 0.8 and off < size * 0.7 + self.H * 0.1 * along)
			local gone = if hit then 1 else 0
			if q.set then
				if q.gone ~= gone then
					q.gone = gone
					for _, e in q.set.parts do
						e.p.LocalTransparencyModifier = gone
					end
				end
			else
				q.part.LocalTransparencyModifier = gone
			end
		end
		if down or q.t > q.life then
			table.remove(self.flying, i)
		end
	end
end

-- who else is in it (client/Actors): stepped with the scene, gone with it
function Stage:actor(a: any): any
	if a then
		table.insert(self.cast, a)
	end
	return a
end
-- one of its own people (a real monster of the game, `tall` studs), standing at `at`, facing `way`; nil
-- when it can't be built (then nobody stands there: never a stand-in made of blocks)
function Stage:extra(kind: string?, at: Vector3, way: Vector3, tall: number): any
	local Actors = optional("Actors")
	if not Actors or not kind then
		return nil
	end
	local ok, a = pcall(Actors.monster, self.S.folder, kind)
	if not ok or not a then
		return nil
	end
	local B = self.api.bounds(a.model)
	local k = math.clamp(tall / math.max(1, if B then B.top - B.bottom else 6), 0.5, 2.4)
	pcall(function()
		a.model:ScaleTo(k)
		a.rise *= k
	end)
	a.tall = tall
	a:place(CFrame.lookAt(at, at + way))
	return self:actor(a)
end
-- THE FILM'S OWN LIGHT. The room goes down; one lamp stands where the lens is, off to a side, and one in
-- the boss's colour behind it, high: an edge of light all round it, and a dark room behind. They follow the
-- lens from shot to shot. In the last second the room comes back
-- (whose head is all white hair, bone, ice or ivory. A model's colours are painted into its mesh, so
-- nothing on the part says so: how much of the light it can do without in close)
local WHITE: { [string]: number } = {
	labyrinth_lord = 0.85, frost_jarl = 0.95, bat_matriarch = 0.6, frost_bear = 0.45, lich_archivist = 0.6, bone_captain = 0.5,
	ice_elf_warchief = 0.6, hc_white_sow = 0.7, hc_hrodmar = 0.7, hc_sivhra = 0.5, hc_hrimgar = 0.7, hollow_king = 0.2, trial_boss_2 = 0.7,
}
function Stage:shine(t: number, dt: number)
	if self.plain then
		return
	end
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local H = self.H
	local left = (self.homeAt or math.huge) - t / (self.P.scaled or 1)
	local want = if left <= 0 then math.clamp(1 + left / 0.6, 0, 1) else 1
	-- (lower still from its roar on: what the room does by then is done)
	-- (in close on a pale head the room's lamps and the ones it carries go down with ours)
	local close = 1 - math.clamp(((cam.CFrame.Position - self:where("Head")).Magnitude / H - 0.45) / 0.6, 0, 1)
	local glare = close * (WHITE[self.info.id or ""] or 0) * want
	-- (what it carries in light, rings of sound, a fire in its hands, isn't between the lens and its face)
	if not self.brands then
		self.brands = {}
		for _, q in self:skin() do
			if q.Material == Enum.Material.Neon and math.min(q.Size.X, q.Size.Y, q.Size.Z) > H * 0.08 then
				table.insert(self.brands, q)
			end
		end
	end
	if not self.hidden and (close > 0.02 or self.thin) then
		self.thin = close > 0.02
		local eye, head = cam.CFrame.Position, self:where("Head")
		for _, q in self.brands do
			q.LocalTransparencyModifier = if (q.CFrame.Position - eye).Magnitude < (head - eye).Magnitude then 0.92 * close else 0
		end
	end
	self.dim = (1 - (if self.alive01 then 0.66 else 0.5) * want) * (1 - 0.7 * glare)
	if not self.own then
		self.own = {}
		for _, l in self.model:GetDescendants() do
			if l:IsA("Light") then
				table.insert(self.own, { l = l, b = l.Brightness })
			end
		end
	end
	for _, e in self.own do
		if glare > 0.01 or e.low then
			e.low = glare > 0.01
			pcall(function()
				e.l.Brightness = e.b * (1 - 0.85 * glare)
			end)
		end
	end
	if not self.said then
		self:lights(self.lit01 or 1)
	end
	if not self.rim then
		local tone = (self.info.glow or self.hue) :: Color3
		self.rim = self:lamp(self:p(-0.5, 0.5, 1.2), tone:Lerp(Color3.new(1, 1, 1), 0.15), H * 2.2, 0)
		self.fill = self:lamp(self:p(1, 0.6, 0.9), Color3.new(1, 1, 1):Lerp(tone, 0.12), H * 2.4, 0)
		if self.fill then
			self.fill.Shadows = false
		end
		-- (a pale one, bone or snow, takes far less light before there is nothing left of it but white)
		local sum, all = 0, 0
		for _, q in self:skin() do
			local w = q.Size.X * q.Size.Y + q.Size.Y * q.Size.Z + q.Size.Z * q.Size.X
			sum += (q.Color.R * 0.3 + q.Color.G * 0.55 + q.Color.B * 0.15) * w
			all += w
		end
		self.pale = 1 - 0.62 * math.clamp((if all > 0 then sum / all else 0.4) * 1.5 - 0.35, 0, 1)
	end
	if not (self.rim and self.fill) then
		return
	end
	local mid = self:where("Torso")
	local d = cam.CFrame.Position - mid
	local out = flat(d) or self.front
	local right = UP:Cross(out).Unit * (if (self.rimSide or 0) == 0 then 1 else self.rimSide)
	local up = math.max(self.floor + H * 0.3, mid.Y)
	local base = V(mid.X, up, mid.Z);
	(self.rim.Parent :: any).CFrame = F(base - out * (self.R * 0.8 + H * 0.5) - right * (H * 0.4) + UP * (H * 0.6));
	(self.fill.Parent :: any).CFrame = F(base + out * (self.R * 0.5 + H * 0.65) + right * (H * 0.62) + UP * (H * 0.35))
	self.flare = math.max(0, (self.flare or 0) - dt * 2.2)
	local room = if self.lit01 < 0.12 then 0.12 else 1
	local pale = self.pale * (1 - 0.85 * glare)
	self.rim.Brightness = (2.3 + 1.3 * self.flare) * pale * want * math.clamp(d.Magnitude / (H * 0.9), 0.45, 1) * (if self.dark01 then 0.4 else 1)
	self.fill.Brightness = 0.42 * pale * want * room * math.clamp(d.Magnitude / (H * 1.3), 0.25, 1)
end

-- ── the set ─────────────────────────────────────────────────────────────────────────────
function Stage:block(size: Vector3, cf: CFrame, color: Color3, material: any?, class: string?, tr: number?, round: boolean?): any
	local ok, p = pcall(function()
		local q = Instance.new(class or "Part") :: any
		q.Name = "Set"
		q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch = true, false, false, false
		q.CastShadow = not self.low and size.Magnitude > 3
		q.TopSurface, q.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		q.Size, q.CFrame, q.Color, q.Material = size, cf, color, material or Enum.Material.Slate
		q.Transparency = tr or 0
		q.Parent = self.S.folder
		return q
	end)
	-- (a piece that is light is drawn as light, not as a lit block: a Beam on it, or it stays as it is)
	if ok and Shipped and not round and p.Material == Enum.Material.Neon then
		pcall(Shipped.wear, p)
	end
	return if ok then p else nil
end
-- (the same, round: an egg, a drop, a heap of snow. how: "pool", water, goo or molten rock lying there;
-- "glow", light on the floor and nothing else)
function Stage:round(size: Vector3, cf: CFrame, color: Color3, material: any?, tr: number?, how: string?): any
	local lit = material == Enum.Material.Neon
	local lava = lit and how == "pool"
	local p = self:block(size, cf, color, if lava then Enum.Material.CrackedLava else material, nil, tr, not lit or how ~= nil)
	-- (one that is light and drawn as light needs no shape of its own)
	if p and not p:GetAttribute("Worn") then
		local sm = Instance.new("SpecialMesh")
		sm.MeshType = Enum.MeshType.Sphere
		sm.Parent = p
		-- (a smooth ball of glass is a smooth ball: water is its edge, its drift, its light)
		if Figure and (how or (material == Enum.Material.Glass and size.X >= 1)) then
			local white = Color3.new(1, 1, 1)
			local hue = if lit then color else color:Lerp(white, 0.35)
			pcall(Figure.dress, p, how or "orb", { hue, hue:Lerp(white, 0.65), color:Lerp(BLACK, 0.6) }, self.low or how == nil)
		end
	end
	return p
end
-- a stretch of the room full of driven snow, dust or mist: smoke all through `size`, blown along its X.
-- bank.thick(k): how much of it there is now, 0..1 (what is out already thins with it)
function Stage:bank(size: Vector3, cf: CFrame, color: Color3, o: any?): any
	o = o or {}
	local p = self:block(size, cf, color, Enum.Material.SmoothPlastic, nil, 1)
	if not (p and Shipped) then
		return nil
	end
	local ok, pe = pcall(function()
		local e = Instance.new("ParticleEmitter")
		e.Name = "Bank"
		e.Texture = Shipped.shown(Shipped.TEX.smoke)
		e.Color = ColorSequence.new(color)
		e.LightInfluence, e.LightEmission = 0.3, 0
		e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
		e.EmissionDirection = Enum.NormalId.Right
		e.SpreadAngle = Vector2.new(6, 6)
		e.Speed = NumberRange.new(o.speed or 14, (o.speed or 14) * 1.8)
		e.Lifetime = NumberRange.new(0.9, 1.5)
		e.Rate = (o.rate or 30) * (if self.low then 0.5 else 1)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6), NumberSequenceKeypoint.new(1, 10) })
		e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-30, 30)
		e.Transparency = NumberSequence.new(1)
		e.Parent = p
		return e
	end)
	if not ok then
		return nil
	end
	local bank, was = { part = p, emitter = pe }, -1
	function bank.thick(k: number)
		k = math.clamp(k, 0, 1)
		if math.abs(k - was) > 0.02 then
			was = k
			pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 1 - k), NumberSequenceKeypoint.new(0.75, 1 - k), NumberSequenceKeypoint.new(1, 1) })
		end
	end
	return bank
end
-- (p: a part, or a thing of client/BossProps: all of its pieces go together)
function Stage:throw(p: any, vel: Vector3, spin: number?, life: number?, gravity: number?)
	if not p then
		return
	end
	local set = if type(p) == "table" then p else nil
	local part = if set then set.parts[1] and set.parts[1].p else p
	if not part then
		return
	end
	local r = self.rng
	local s = spin or 6
	local cf: CFrame = if set then set.cf else part.CFrame
	local size: Vector3 = part.Size
	if set then
		-- (it turns about its own middle, and lies on the thickest of its pieces)
		local mid, big = Vector3.zero, 0
		for _, e in set.parts do
			local m = e.p.Size.Magnitude
			mid += e.p.CFrame.Position * m
			big += m
		end
		local here = F(mid / math.max(1e-3, big)) * (cf - cf.Position)
		for _, e in set.parts do
			e.at = here:ToObjectSpace(e.p.CFrame)
			if e.p.Size.Magnitude > size.Magnitude then
				size = e.p.Size
			end
		end
		cf, set.cf = here, here
	end
	table.insert(self.flying, { part = part, set = set, big = size.Magnitude, at = cf.Position, turn = cf - cf.Position, v = vel, spin = V(r:NextNumber(-s, s), r:NextNumber(-s, s), r:NextNumber(-s, s)), t = 0, life = life or 4, g = gravity or 60, half = math.min(size.X, size.Y, size.Z) * 0.5, hops = 0 })
end
-- a handful of rough pieces: n of them, near `at` (spread studs), thrown `way` (studs a second)
function Stage:shards(at: Vector3, n: number, size: number, color: Color3, material: any, way: Vector3, spread: number?, o: any?)
	o = o or {}
	local r = self.rng
	for _ = 1, math.max(1, math.floor(n * self.few + 0.5)) do
		local s = size * r:NextNumber(0.35, 1.1)
		local off = V(r:NextNumber(-1, 1), r:NextNumber(-0.6, 1), r:NextNumber(-1, 1)) * (spread or 1)
		-- (broken off something: a wedge or a corner, never a whole block)
		local cut = r:NextNumber()
		local class = if material == Enum.Material.Neon then nil elseif cut < 0.5 then "WedgePart" else "CornerWedgePart"
		local p = self:block(V(s * r:NextNumber(0.4, 1), s * r:NextNumber(0.25, 0.6), s * r:NextNumber(0.8, 1.6)), F(at + off) * A(r:NextNumber(0, 6), r:NextNumber(0, 6), r:NextNumber(0, 6)), color:Lerp(BLACK, r:NextNumber(0, 0.28)), material, class)
		local v = way * r:NextNumber(0.5, 1.15) + (if off.Magnitude > 0.05 then off.Unit else UP) * (o.wild or way.Magnitude * 0.45)
		self:throw(p, v, 9, 3.5, o.g)
	end
end
function Stage:lamp(at: Vector3, color: Color3, range: number, bright: number): any
	local p = self:block(V(0.2, 0.2, 0.2), F(at), color, Enum.Material.SmoothPlastic, nil, 1)
	if not p then
		return nil
	end
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = color, math.min(60, range), bright
	l.Shadows = not self.low
	-- (on Low two lamps light the scene; the rest are there for whoever holds them, and dark)
	self.lamps = (self.lamps or 0) + 1
	l.Enabled = not self.low or self.lamps <= 2
	l.Parent = p
	return l
end
-- (a blow's broken floor and its spikes stay round its feet: at a skill's full reach they stood up
-- between a low camera and the boss, big dark blocks and nothing else)
function Stage:fx(name: string, ...: any): any
	self.api.call("SceneSfx", "fx", name, ...)
	if Pieces and self.look then
		if name == "blow" then
			local at, weight, o = ...
			local own = table.clone(o or {})
			local R, t0 = own.R or self.H * 0.7, (own.t0 or 0) + (if own.frame then Pieces.FRAME or 0 else 0)
			local breaks, spikes = own.ground ~= false, own.spikes
			own.ground, own.spikes = false, nil
			local ok, why = pcall(function()
				Pieces.blow(self.look, at, weight, own)
				if breaks then
					Pieces.ground(self.look, at, math.min(R * 0.8, self.H * 0.36), { t0 = t0, tall = 0.5, n = 0.6 })
				end
				if spikes then
					Pieces.spikes(self.look, at, math.min(R, self.H * 0.42), spikes, { t0 = t0 + 0.05 })
				end
			end)
			if not ok then
				warn("[BossSet] blow: " .. tostring(why))
			end
			return nil
		end
		if name == "ground" then
			-- (the same for a floor broken on its own: low, and fewer)
			local at, R, o = ...
			local own = table.clone(o or {})
			own.tall, own.n = own.tall or 0.5, own.n or 0.6
			pcall(Pieces.ground, self.look, at, R, own)
			return nil
		end
		local ok, r = pcall(Pieces[name], self.look, ...)
		if not ok then
			warn("[BossSet] " .. name .. ": " .. tostring(r))
		end
		return if ok then r else nil
	end
	return nil
end
function Stage:sound(name: string, at: Vector3?, o: any?)
	self.api.sound(name, at or self.foot, o or { rank = self.info.rank })
end
-- the floor cracks: light in the seams, its own stone broken up
function Stage:cracks(at: Vector3, color: Color3, reach: number, n: number)
	if self.api.cracks then
		pcall(self.api.cracks, self.S.folder, at, color, math.clamp(reach, 8, 110), if self.low then math.ceil(n * 0.4) else n)
	end
end
function Stage:shake(k: number)
	self.api.call("CombatFx", "shake", k)
end
function Stage:roar(k: number?)
	local m = self.model
	self.roared = { was = m:GetAttribute("Casting") }
	pcall(function()
		m:SetAttribute("Casting", "roar")
	end)
	self.api.call("MonsterAnim", "voice", m, "roar", { volume = k or 1.4 })
	self.api.call("SceneSfx", "heard")
	task.delay(1.1, function()
		self:hush()
	end)
end
function Stage:hush()
	local r = self.roared
	self.roared = nil
	if r then
		pcall(function()
			if self.model:GetAttribute("Casting") == "roar" then
				self.model:SetAttribute("Casting", r.was)
			end
		end)
	end
end

-- ── the room's own lights ───────────────────────────────────────────────────────────────
local function theirs(self: any): { any }
	if self.lit then
		return self.lit
	end
	local list = {}
	pcall(function()
		for _, l in Workspace:GetDescendants() do
			if l:IsA("PointLight") or l:IsA("SpotLight") or l:IsA("SurfaceLight") then
				local p = l.Parent
				-- (a blow's flash, out of CombatFx's pool, is no lamp: dimmed and "put back" in the middle of it,
				-- it burned on in the empty air after the scene)
				if p and (p.Name == "FlareLight" or p.Name == "FlareSpot") then
					continue
				end
				local at = p and (if p:IsA("BasePart") then p.CFrame.Position elseif p:IsA("Attachment") then p.WorldPosition else nil)
				if at and (at - self.foot).Magnitude < 130 and not l:IsDescendantOf(self.model) and not (self.S.folder and l:IsDescendantOf(self.S.folder)) and not (self.S.char and l:IsDescendantOf(self.S.char)) then
					table.insert(list, { l = l, b = l.Brightness, far = (at - self.foot).Magnitude, at = at })
				end
			end
		end
	end)
	table.sort(list, function(a, b)
		return a.far < b.far
	end)
	self.lit = list
	return list
end
-- k for all of them; or f(light: { at, far }, i, n) -> k for each
function Stage:lights(k: any)
	local list = theirs(self)
	self.said = true
	self.lit01 = if type(k) == "number" then k else 1
	for i, e in list do
		local x = (if type(k) == "function" then k(e, i, #list) else k) * (self.dim or 1)
		pcall(function()
			e.l.Brightness = e.b * x
		end)
	end
end

-- ── its eyes, its skin ──────────────────────────────────────────────────────────────────
function Stage:joint(name: string): any
	self.jointOf = self.jointOf or {}
	if self.jointOf[name] == nil then
		local j = self.model:FindFirstChild(name .. "Joint", true)
		self.jointOf[name] = if j and j:IsA("Motor6D") then j else false
	end
	return self.jointOf[name] or nil
end
-- where its head (or a hand) is right now
function Stage:where(name: string): Vector3
	self.seenAt = self.seenAt or {}
	-- (gone in the middle of it: where it was)
	local ok, at = pcall(function()
		local j = self:joint(name) or self:joint("Head") or self:joint("Body") or self:joint("Torso")
		local p = j and j.Part1
		return if p then p.CFrame.Position + (self.lifted or Vector3.zero) else self:p(0, 0, 0.85)
	end)
	if ok then
		self.seenAt[name] = at
	end
	return self.seenAt[name] or self.foot + UP * (self.H * 0.85)
end
local function eyesOf(self: any): { any }
	if self.eyeParts then
		return self.eyeParts
	end
	local out = {}
	pcall(function()
		local head = self:joint("Head") or self:joint("Body") or self:joint("Torso")
		local hp = head and head.Part1
		for _, q in self.model:GetDescendants() do
			if q:IsA("BasePart") and q.Material == Enum.Material.Neon and q.Size.Magnitude < self.H * 0.2 then
				if string.find(string.lower(q.Name), "eye") or (hp and (q.CFrame.Position - hp.CFrame.Position).Magnitude < math.max(1.5, hp.Size.Magnitude * 0.8)) then
					table.insert(out, q)
				end
			end
		end
	end)
	self.eyeParts = out
	return out
end
function Stage:eyes(k: number)
	for _, q in eyesOf(self) do
		q.LocalTransparencyModifier = 1 - k
	end
	if not self.eyeLight and k > 0 then
		self.eyeLight = self:lamp(self:where("Head"), self.info.glow or self.hue, self.H * 0.7, 0)
	end
	if self.eyeLight then
		self.eyeLight.Brightness = 2.2 * k;
		(self.eyeLight.Parent :: any).CFrame = F(self:where("Head") + self.front * (self.H * 0.09))
	end
end
function Stage:skin(): { BasePart }
	if not self.skinParts then
		self.skinParts = {}
		local all = self.model:GetDescendants()
		-- (its shape can come between this and the film's first frame: Stage:late compares with what was here now)
		self.many = #all
		for _, q in all do
			if q:IsA("BasePart") and q.Transparency < 0.98 then
				table.insert(self.skinParts, q)
			end
		end
	end
	return self.skinParts
end
-- ITS SHAPE MAY COME WHILE THE FILM RUNS (Hunter/MonsterKit takes its blocks away at once and lays its shape a
-- moment later): what comes late is gone, or stone, or shut, like the rest of it
function Stage:late(dt: number)
	self.lookAgain = (self.lookAgain or 0) - dt
	if self.lookAgain > 0 then
		return
	end
	self.lookAgain = 0.1
	local many = #self.model:GetDescendants()
	if many == self.many then
		return
	end
	local first = self.many == nil
	self.many = many
	self.bulkParts = nil
	if first or not self.skinParts then
		return
	end
	local had = self.skinParts
	self.skinParts, self.eyeParts = nil, nil
	for _, q in self:skin() do
		if not table.find(had, q) then
			if self.hideBy then
				q.LocalTransparencyModifier = 1 - math.clamp(self.hideBy(q), 0, 1)
			end
			if self.stoned then
				self:petrify(q)
			end
		end
	end
end
-- (f gives each part how much of it is there, 0 to 1; nil shows it all again)
function Stage:hide(f: ((BasePart) -> number)?)
	self.hidden, self.hideBy = f ~= nil, f
	for _, q in self:skin() do
		q.LocalTransparencyModifier = if f then 1 - math.clamp(f(q), 0, 1) else 0
	end
end
-- the same body again as it stands this moment, in stone, with its feet at `at`: one of a row of statues
-- (nil when it can't be copied: then nobody stands there, never a figure made of blocks)
function Stage:statue(at: Vector3, color: Color3, material: any): any
	local ok, m = pcall(function()
		local was = self.model.Archivable
		self.model.Archivable = true
		local c = self.model:Clone()
		self.model.Archivable = was
		-- (it is nobody: no name, no health bar, no mind, nothing that moves)
		c.Name = "Statue"
		for _, tag in c:GetTags() do
			c:RemoveTag(tag)
		end
		for name in c:GetAttributes() do
			c:SetAttribute(name, nil)
		end
		c:SetAttribute("Statue", true)
		local off = at - self.foot
		local own, mine = self.model:GetDescendants(), c:GetDescendants()
		local same = #own == #mine
		for i, d in mine do
			if d:IsA("BasePart") then
				local okL, hidden = pcall(function()
					return same and own[i].LocalTransparencyModifier > 0.9
				end)
				if okL and hidden then
					d.Transparency = 1 -- (hidden on this screen under its mesh, client/KitDresser: here too)
				end
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
				d.CastShadow = not self.low
				d.Color, d.Material = color:Lerp(BLACK, self.rng:NextNumber(0, 0.16)), material
				if d:IsA("MeshPart") and d.TextureID ~= "" then
					d.TextureID = ""
				end
				d.CFrame += off
			elseif not (d:IsA("DataModelMesh") or d:IsA("Model") or d:IsA("Folder")) then
				d:Destroy()
			end
		end
		c.Parent = self.S.folder
		return c
	end)
	return if ok then m else nil
end
function Stage:petrify(q: BasePart)
	local stone = self.stoned
	local e: any = { q = q, c = q.Color, m = q.Material, u = math.clamp((q.CFrame.Position.Y - self.floor) / self.H, 0, 1.2) }
	pcall(function()
		e.tex = (q :: any).TextureID
	end)
	table.insert(self.was, e)
	pcall(function()
		q.Color = stone.color:Lerp(BLACK, self.rng:NextNumber(0, 0.16))
		q.Material = stone.material
		if e.tex and e.tex ~= "" then
			(q :: any).TextureID = ""
		end
	end)
end
function Stage:stone(color: Color3, material: any)
	self.was = {}
	self.stoned = { color = color, material = material }
	for _, q in self:skin() do
		self:petrify(q)
	end
end
-- (its skin comes back from the top of its head down as k goes 0 to 1; each: what falls off there)
function Stage:unstone(k: number, each: ((Vector3, number) -> ())?)
	local left = {}
	for _, e in self.was or {} do
		if 1.2 - e.u <= k * 1.25 then
			pcall(function()
				e.q.Color, e.q.Material = e.c, e.m
				if e.tex and e.tex ~= "" then
					(e.q :: any).TextureID = e.tex
				end
			end)
			if each and k < 1 then
				each(e.q.CFrame.Position, e.q.Size.Magnitude)
			end
		else
			table.insert(left, e)
		end
	end
	self.was = left
	if k >= 1 then
		self.stoned = nil
	end
end

-- IT COMES APART: a pose that is all of it in a heap on the floor, in its own pieces (its own arms, legs
-- and head, not stones thrown in for them), head to the front. nil: a body with nothing to come apart.
function Stage:apart(front: Vector3?): { [string]: CFrame }?
	local ahead = flat(front or self.front) or self.front
	local list: { any }, set: { [string]: CFrame } = {}, {}
	for _, j in self.model:GetDescendants() do
		if j:IsA("Motor6D") and string.sub(j.Name, -5) == "Joint" and j.Part0 and j.Part1 then
			table.insert(list, { j = j, name = string.sub(j.Name, 1, -6), done = false })
		end
	end
	if #list < 4 then
		return nil
	end
	local goals: { any } = { { self.root, self.root.CFrame } }
	local function goalOf(part: any): CFrame?
		for _, g in goals do
			if g[1] == part then
				return g[2]
			end
		end
		return nil
	end
	local r, H = self.rng, self.H
	for _ = 1, 8 do
		local moved = false
		for _, e in list do
			local base = if e.done then nil else goalOf(e.j.Part0)
			if base then
				e.done, moved = true, true
				local part = e.j.Part1
				local size = part.Size
				local head = string.find(e.name, "^Head") ~= nil
				local core = e.name == "Torso" or e.name == "Body" or e.name == "Abdomen"
				local limb = false
				for _, w in { "^Arm", "^Leg", "^Wing", "^Fore", "^Shin" } do
					limb = limb or string.find(e.name, w) ~= nil
				end
				local goal: CFrame
				if (head or core or limb) and size.Magnitude > H * 0.1 then
					local off = (part.CFrame.Position - self.foot) * V(1, 0, 1)
					local face = self.root.CFrame.Rotation * A(0, r:NextNumber(-0.7, 0.7), 0)
					if core then
						goal = F(self.foot + off * 0.6 + UP * (size.Y * 0.42)) * face * A(math.rad(16), 0, math.rad(r:NextNumber(-14, 14)))
					elseif head then
						goal = F(self.foot + ahead * (self.R * 0.75 + size.Z * 0.6) + ahead:Cross(UP) * (self.R * 0.3) + UP * (size.X * 0.45)) * face * A(0, 0, math.rad(38))
					else
						local far = if off.Magnitude > 0.2 then off.Unit else self.side
						local at = self.foot + off * 1.2 + far * (self.R * r:NextNumber(0.15, 0.4)) + ahead * (self.R * r:NextNumber(-0.2, 0.45))
						goal = F(at + UP * math.max(math.min(size.X, size.Y, size.Z) * 0.5, 0.2)) * face * A(math.rad(if size.Y >= size.Z then r:NextNumber(78, 100) else r:NextNumber(-12, 12)), 0, 0)
					end
				else
					goal = base * e.j.C0 * e.j.C1:Inverse()
				end
				table.insert(goals, { part, goal })
				set[e.name] = e.j.C0:Inverse() * base:Inverse() * goal * e.j.C1
			end
		end
		if not moved then
			break
		end
	end
	return set
end

-- IT GOES OUT AS LIGHT: its own colour comes up through it (a Highlight), white at the last, and then all
-- of it goes at once, in a burst. (It used to go piece by piece, and its boots stood there without it)
function Stage:burn(t0: number, t1: number, o: any?)
	local H = self.H
	local tone = ((o and o.tone) or self.info.glow or self.hue) :: Color3
	local most = (o and o.most) or 0.55
	local white = Color3.new(1, 1, 1)
	local gone = t1 - 0.12
	local prev = self.each
	local mote, burst = 0, false
	self.each = function(t: number, dt: number)
		if prev then
			prev(t, dt)
		end
		if t < t0 then
			return
		end
		if not self.glowing then
			pcall(function()
				local h = Instance.new("Highlight")
				h.Name = "Burn"
				h.FillColor, h.OutlineColor = tone, tone:Lerp(white, 0.5)
				h.FillTransparency, h.OutlineTransparency = 1, 1
				h.DepthMode = Enum.HighlightDepthMode.Occluded
				h.Adornee = self.model
				h.Parent = self.S.folder or self.model
				self.glowing = h
			end)
		end
		local k = math.clamp((t - t0) / math.max(0.05, gone - t0), 0, 1)
		local h = self.glowing
		if h then
			-- (it glows in its own colour, its own shape still in it; all white only for the last blink)
			local last = math.clamp((t - gone + 0.09) / 0.09, 0, 1)
			h.FillTransparency = 1 - most * k * k - (if o then 0.35 else 0.45) * last
			h.OutlineTransparency = 1 - math.min(1, k * 2)
			h.FillColor = tone:Lerp(white, 0.25 * k + 0.6 * last)
			if t >= t1 then
				h.Enabled = false
			end
		end
		mote += dt
		if k < 1 and mote > (if self.low then 0.16 else 0.05) then
			mote = 0
			self:shards(self:p(0, 0, 0.1 + 0.8 * self.rng:NextNumber()), 2, H * 0.022, tone, Enum.Material.Neon, UP * (H * 0.9), self.R * 0.7, { g = -H * 0.8, wild = 4 })
		end
		if t >= gone then
			local out = 1 - math.clamp((t - gone) / (t1 - gone), 0, 1)
			self:hide(function()
				return out
			end)
			if not burst then
				burst = true
				self.flare = 1
				local at = self:where("Torso")
				at = V(at.X, math.max(at.Y, self.floor + H * 0.12), at.Z)
				self:fx("ring", self.foot, H * 1.1)
				self:fx("sparks", at, H * 0.7)
				self:fx("shafts", V(at.X, self.floor, at.Z), H * 0.8)
				self:shards(at, 22, H * 0.035, tone:Lerp(white, 0.4), Enum.Material.Neon, UP * (H * 1.1), self.R * 0.8, { g = -H * 0.4, wild = H * 0.7 })
				self:sound("boss.debris", self.foot)
				self:sound("holy.chime", self.foot, { rank = 1, volume = 0.5 })
				self:shake(0.35)
				if self.onBurst then
					self.onBurst(at)
				end
			end
		end
	end
	return self
end

-- ── the end ─────────────────────────────────────────────────────────────────────────────
-- everything put back, at once (also when it is skipped, or you fell, or the boss is gone)
function Stage:over()
	if self.done then
		return
	end
	self.done = true
	pcall(function()
		self:unstone(9)
	end)
	-- (what fell is gone for good, client/LastBlow: it is not given back whole for client/MonsterAnim to put away again)
	-- (nor what walked off in it, self.leaves: the server takes it away a moment later, and it stood there again till then)
	-- (asked carefully: a boss already taken away may not answer, and the room's lamps come after this)
	local asked, gone = pcall(function()
		return self.model:GetAttribute("Fallen") == true
	end)
	local fell = self.leaves == true or (asked and gone)
	pcall(function()
		if self.leaves then
			self:hide(function()
				return 0
			end)
		elseif self.hidden and not fell then
			self:hide(nil)
		end
	end)
	for _, q in if fell then {} else self.brands or {} do
		pcall(function()
			q.LocalTransparencyModifier = 0
		end)
	end
	for _, e in self.own or {} do
		if e.low then
			pcall(function()
				e.l.Brightness = e.b
			end)
		end
	end
	for _, w in self.inWay or {} do
		pcall(function()
			w[1].LocalTransparencyModifier = w[2]
		end)
	end
	for _, q in if fell then {} else self.orbits or {} do
		pcall(function()
			q.LocalTransparencyModifier = 0
		end)
	end
	for _, q in if fell then {} else self.eyeParts or {} do
		pcall(function()
			q.LocalTransparencyModifier = 0
		end)
	end
	if self.lit then
		self.dim = 1
		self:lights(1) -- (the room's own: also when what came has gone. At 0 the hall stayed dark for the rest of the Gate)
	end
	for _, a in self.cast do
		pcall(a.destroy, a)
	end
	self.cast = {}
	if self.glowing then
		pcall(self.glowing.Destroy, self.glowing)
	end
	self:hush()
	-- (what was still in the air when it was skipped goes with it)
	for _, q in self.flying do
		pcall(function()
			q.part:Destroy()
			for _, e in (q.set or { parts = {} }).parts do
				e.p:Destroy()
			end
		end)
	end
	self.flying = {}
	if self.stop then
		pcall(self.stop)
	end
	if Dance then
		Dance.unstage(self.model, self.state)
	end
end
-- HOW EVERY ONE ENDS. At `t` it roars, and the lens is at its face, from the side where nothing of its own
-- is in the way; then all of it, off to one side of the picture, and its name beside it; then the lens flies
-- back over your shoulder to where your own camera stands, still on the boss: when it's yours again nothing
-- has jumped (client/Cinematics handBack). Whatever shot was running at `t` is cut there. o.plain: only the
-- name and the way home (client/LastBlow); o.face, o.name, o.back: the seconds each takes (0: without it)
function Stage:finish(t: number, o: any?)
	local S, api, P = self.S, self.api, self.P
	o = o or {}
	local named = t
	if not o.plain then
		-- (the shot that was running is cut at the roar)
		while #P.shots > 0 and P.shots[#P.shots].t0 >= t - 0.05 do
			P.length -= P.shots[#P.shots].dur
			table.remove(P.shots)
		end
		local last = P.shots[#P.shots]
		if last then
			local cut = math.max(0.05, t - last.t0)
			if cut < last.dur then
				local move, share = last.move, cut / last.dur
				last.move = function(k: number)
					return move(k * share)
				end
				if last.fov and last.fov[2] then
					last.fov = { last.fov[1], last.fov[1] + (last.fov[2] - last.fov[1]) * share }
				end
			end
			P.length += cut - last.dur
			last.dur = cut
		end
		self.t = P.length
		t = P.length
		local face, name = o.face or BossSet.FACE, o.name or BossSet.NAME
		local home = o.back or BossSet.HOME
		named = t + face
		local stop = named + name + home
		local lift = self.info.hover or 0
		self:pose(t, t + 0.12, BossSet.ROAR, "out")
		self:pose(named + name * 0.45, named + name * 0.8, BossSet.GLARE, "inOut")
		self:pose(stop - 0.5, stop - 0.05, {}, "inOut")
		self:still(t - 0.05, stop - 0.4)
		self:at(t, function()
			self.alive01 = true
			self.flare = 1
		end)
		self:at(stop - 0.45, function()
			self.alive01 = nil
		end)
		if face > 0 then
			self:frame(face, { what = "face", yaw = 26, up = -0.1, fill = 0.7 }, { what = "face", up = -0.07, fill = 0.92 }, { ease = "outExpo", fov = { 40, 36 }, roll = { -5, -2 } })
		end
		self:at(named, function()
			self.flare = 1
			self:shake(0.45)
			self:fx("impactFrame", self:p(0, 0, 0.6), { self.model })
			self:fx("ring", self.foot, self.H * 1.15)
		end)
		self:frame(name, { what = "whole", yaw = 32, up = -0.34 - lift / self.H * 0.5, fill = 0.8, off = 0.42 }, { what = "whole", up = -0.3 - lift / self.H * 0.5, fill = 0.88, off = 0.4 }, { ease = "outExpo", fov = { 52, 48 }, roll = { 3, 0 } })
	end
	P.hit = named
	P:at(named, function()
		api.card(self.info.card)
		api.call("UiSounds", "play", "bossStart")
	end)
	local focus = S.me + UP * 1.5
	local dir = flat(self.foot - S.me) or -self.front
	local dist = math.clamp((S.cam.Position - focus).Magnitude, 6, 40)
	local yours = focus - dir * dist + UP * (dist * 0.32)
	local from, at0, fov0 = self.lastEye, self.lastAt, self.lastFov
	local back = o.back or BossSet.HOME
	if o.cut then
		-- (not flown home: cut to low behind you, and it settles where your camera is)
		local side = dir:Cross(UP)
		from, at0, fov0 = focus - dir * (dist * 0.72) + side * (dist * 0.1) + UP * (dist * 0.06), focus + UP * 0.6, S.camFov - 6
	end
	self.homeAt = P.length + back * 0.35
	local way = yours - from
	local free = api.probe(from, way, way.Magnitude, self.P.ignore) >= way.Magnitude - 0.5
	if free then
		-- (a low arc, so it never goes through you)
		local bow = UP * math.min(5, way.Magnitude * 0.1) + dir:Cross(UP) * math.min(4, way.Magnitude * 0.08)
		self.P:shot(back, function(k: number)
			return from:Lerp(yours, k) + bow * math.sin(math.pi * k), at0:Lerp(focus, k * k)
		end, { ease = "inOut", fov = { fov0, S.camFov }, collide = false })
	else
		local shoulder = focus - dir * math.min(5, dist * 0.6) + dir:Cross(UP) * 1.4 + UP * 1.3
		self.P:shot(back, api.MOVES.dolly(shoulder, yours, at0, focus), { ease = "inOut", fov = { 58, S.camFov }, focus = focus })
	end
	self.t += back
	self.homeAt = P.length - back * 0.65 + 0.6
	self.P.handBack = { face = self.foot }
	self.P.linger = 3
end

return BossSet
