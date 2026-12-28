--[[
	THROWN (BitLeveling, server): the last blow of a string, or a move that knocks, takes an ordinary foe
	off its feet and sends it somewhere. Until now it was given one push the ground ate at once, and the
	foe stood where it had stood. No damage is done here, and none is changed.

	  flies      4 to 9 studs along the blow in about a quarter of a second, then lies there long enough
	             for a dash or the next string to catch it (HOLD), then gets up
	  the wall   stops it: it comes back off it a little and stays down longer
	  the next   foe in its way goes over with it (two at the most, and they don't knock over others)

	  never      out of its room, over an edge, or to where there is no floor: the way is looked at first
	             and cut short, and if it still ends up without a floor under it, it is put back where it
	             stood. It is the same monster with the same Health, so its room counts it as before
	             (but over the edge of a drop that is there for it, m.pits, it goes: DungeonDrops, and what
	             that costs it is DungeonFall's and Dungeon's to say)
	  never      the same foe twice in AGAIN seconds: a party can't bat one about, away from each other
	  never      more than AIR of them at once near each other: the rest only stagger
	An elite is pushed as it always was; a boss, a mid-boss and another Hunter are not moved.

		Thrown.go(m, dir, knock, env, most?) -> boolean   false: it isn't one to throw (push it as before)
		    most: no further than this (a shot's range: the next one still reaches it)
		    env = { clear(from, dir, studs) -> studs free of walls, near(at, r) -> { m }, stun(m, s), fx(kind, data),
		            floor(at, deep) -> boolean      solid ground within `deep` studs under it }
		Thrown.stumble(m, past, env) -> seconds      a perfect dodge: its blow met nothing, and it lurches on
		    after it, past where you stood, open to the counter string (an elite for less long; a boss
		    and another Hunter keep their feet). Once in STUMBLE_AGAIN seconds for each
	What it looks like is client/MonsterAnim's: the model's "Flung" attribute says so.
]]
local Thrown = {}

Thrown.LEAST = 7.5 -- (a knock under this is only a push)
Thrown.HOLD = 1.05 -- seconds on its back, from the blow
Thrown.WALL = 1.35 -- (and off a wall)
Thrown.OVER = 0.75 -- (and one that was knocked over)
Thrown.AGAIN = 1.5
Thrown.AIR = 5
Thrown.TIME = 0.26 -- seconds in the air
Thrown.EVERY = 0.05
Thrown.NEAR, Thrown.PAST = 5, 4 -- (a drop this much further off still takes it; and it goes this far out over it)
Thrown.STUMBLE, Thrown.STUMBLE_ELITE = 0.8, 0.5 -- seconds open
Thrown.STUMBLE_AGAIN = 4

local flying: { [any]: any } = {}

function Thrown.distance(knock: number): number
	return math.clamp(knock * 0.28, 4, 9)
end
-- is it one that can be thrown at all
function Thrown.can(m: any): boolean
	local mr = m.model and m.model.PrimaryPart
	if not mr or mr.Anchored then
		return false -- (what is fixed where it stands)
	end
	return not (m.boss or m.mid or m.elite or m.rival or m.npcHunter or m.disguised) and m.hum ~= nil and m.hum.Health > 0 and (m.def == nil or (m.def.size or 1) < 3.2)
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
local serial = 0
local function say(m: any, dir: Vector3, seconds: number, how: string)
	serial = (serial + 1) % 1000
	pcall(function()
		m.model:SetAttribute("Flung", string.format("%d|%.2f|%.2f|%.2f|%s", serial, dir.X, dir.Z, seconds, how))
	end)
end
local function inside(m: any, p: Vector3): boolean
	local L = m.leash
	if not L then
		return true
	end
	local off = p - L.center
	return math.abs(off.X) < L.size.X / 2 - 2 and math.abs(off.Z) < L.size.Y / 2 - 2
end

-- is this over one of the holes in its hall (DungeonDrops; the world's own x and z)
local function overPit(m: any, p: Vector3): boolean
	for _, h in m.pits or {} do
		if p.X > h.x0 and p.X < h.x1 and p.Z > h.z0 and p.Z < h.z1 then
			return true
		end
	end
	return false
end
-- how far it can really go that way: walls, the room's edge, the end of the floor. -> studs, wall?, over an edge?
function Thrown.way(m: any, from: Vector3, dir: Vector3, want: number, env: any): (number, boolean, boolean?)
	local free = env.clear(from, dir, want + 1.5)
	local wall = free < want
	local far = math.min(want, free)
	local at = 1.5
	local good = 0
	-- (how high it stands: a big one's middle is eight studs up, and was taken for one over a hole)
	local deep = 5
	while deep < 40 and not env.floor(from, deep) do
		deep += 3
	end
	deep += 4
	while at <= far + 1e-3 do
		local p = from + dir * at
		if m.pits and overPit(m, p) then
			return at + Thrown.PAST, false, true
		end
		if not inside(m, p) or not env.floor(p, deep) then
			return good, false -- (it stops short of it: an edge is not a wall)
		end
		good = at
		at += 1.5
	end
	return far, wall
end

-- one step of its flight; true while it is still in the air
function Thrown.step(t: any, dt: number): boolean
	local m, env = t.m, t.env
	local mr = m.model.PrimaryPart
	if not mr or not m.model.Parent then
		return false
	end
	t.age += dt
	local gone = flat(mr.Position - t.from):Dot(t.dir)
	-- (whoever stands in its way goes over)
	if t.over < 2 then
		for _, o in env.near(mr.Position, 2.2) do
			if o ~= m and not t.met[o] and t.over < 2 then
				t.met[o] = true
				local old = o.model and o.model.PrimaryPart
				if old and Thrown.can(o) and t.now() - (o.thrownAt or -9) > Thrown.AGAIN then
					o.thrownAt = t.now()
					t.over += 1
					env.stun(o, Thrown.OVER)
					local v, _ = t.dir, nil
					old.AssemblyLinearVelocity = v * (if (Thrown.way(o, old.Position, t.dir, 3, env)) > 1.4 then 13 else 0) + Vector3.new(0, 9, 0)
					say(o, t.dir, Thrown.OVER, "over")
					env.fx("thrown", { at = { old.Position.X, old.Position.Y, old.Position.Z }, dir = { t.dir.X, 0, t.dir.Z }, id = o.hitId, over = true })
				end
			end
		end
	end
	if gone >= t.far - 0.35 or t.age >= t.time then
		if t.wall then
			mr.AssemblyLinearVelocity = -t.dir * 9 + Vector3.new(0, 7, 0)
			env.stun(m, Thrown.WALL - t.age)
			say(m, t.dir, Thrown.WALL - t.age, "wall")
			env.fx("thrown", { at = { mr.Position.X, mr.Position.Y, mr.Position.Z }, dir = { t.dir.X, 0, t.dir.Z }, id = m.hitId, wall = true })
		else
			mr.AssemblyLinearVelocity = t.dir * 4 + Vector3.new(0, math.min(0, mr.AssemblyLinearVelocity.Y), 0)
		end
		return false
	end
	-- (quick off the blow, slower as it comes down)
	local u = t.age / t.time
	local v = t.dir * t.speed * (1.25 - 0.5 * u)
	mr.AssemblyLinearVelocity = Vector3.new(v.X, mr.AssemblyLinearVelocity.Y, v.Z)
	return true
end

-- it has come down: is there a floor under it? If not, back to where it stood
function Thrown.settle(t: any): boolean
	local m = t.m
	local mr = m.model.PrimaryPart
	if not mr or not m.model.Parent or m.hum.Health <= 0 or t.edge then
		return true
	end
	if t.env.floor(mr.Position, 14 + (m.def and m.def.size or 1) * 3) and inside(m, mr.Position) and mr.Position.Y > t.from.Y - 9 then
		return true
	end
	pcall(function()
		mr.AssemblyLinearVelocity = Vector3.zero
		m.model:PivotTo(t.stood)
	end)
	return false
end

function Thrown.begin(m: any, dir: Vector3, knock: number, env: any, most: number?): any?
	if knock < Thrown.LEAST or not Thrown.can(m) or dir.Magnitude < 0.1 then
		return nil
	end
	local mr = m.model.PrimaryPart
	local now = (env.now or os.clock) :: () -> number
	if not mr or now() - (m.thrownAt or -9) < Thrown.AGAIN then
		return nil
	end
	local n = 0
	for t in flying do
		if (t.from - mr.Position).Magnitude < 90 then
			n += 1
		end
	end
	if n >= Thrown.AIR then
		return nil
	end
	dir = dir.Unit
	local want = Thrown.distance(knock)
	if most then
		want = math.min(want, most)
		if want < 1.2 then
			return nil
		end
	end
	local far, wall, edge = Thrown.way(m, mr.Position, dir, want + (if m.pits and not most then Thrown.NEAR else 0), env)
	if m.pits and not edge then
		far, wall = Thrown.way(m, mr.Position, dir, want, env)
	end
	if far < 1.2 and not wall then
		return nil -- (it stands at an edge: a stagger, no more)
	end
	m.thrownAt, m.thrownFar = now(), math.max(0.4, far)
	if edge then
		m.overAt = now() -- (Dungeon: it didn't walk in)
		want = far
	end
	local t = { m = m, env = env, edge = edge, dir = dir, from = mr.Position, stood = m.model:GetPivot(), far = math.max(0.4, far), wall = wall, time = math.max(0.1, Thrown.TIME * math.clamp(far / want, 0.3, 1) + 0.04), speed = math.min(want / Thrown.TIME, 62), age = 0, over = 0, met = {}, now = now }
	flying[t] = true
	env.stun(m, Thrown.HOLD)
	mr.AssemblyLinearVelocity = dir * t.speed * 1.25 + Vector3.new(0, 15, 0)
	say(m, dir, Thrown.HOLD, "fly")
	return t
end
function Thrown.stumble(m: any, past: Vector3, env: any): number
	local mr = m.model and m.model.PrimaryPart
	local now = ((env.now or os.clock) :: () -> number)()
	if not mr or m.boss or m.rival or m.npcHunter or not m.hum or m.hum.Health <= 0 or now - (m.stumbledAt or -9) < Thrown.STUMBLE_AGAIN then
		return 0
	end
	local dir = flat(past - mr.Position)
	if dir.Magnitude < 0.3 or dir.Magnitude > 16 then
		return 0 -- (a shot from across the room: nobody stumbles after an arrow)
	end
	dir = dir.Unit
	m.stumbledAt = now
	local s = if m.elite or m.mid then Thrown.STUMBLE_ELITE else Thrown.STUMBLE
	env.stun(m, s)
	if (Thrown.way(m, mr.Position, dir, 3, env)) > 1.4 then
		mr.AssemblyLinearVelocity = dir * 16 + Vector3.new(0, mr.AssemblyLinearVelocity.Y, 0)
	end
	say(m, dir, s, "stumble")
	return s
end
function Thrown.over(t: any)
	flying[t] = nil
end
function Thrown.count(): number
	local n = 0
	for _ in flying do
		n += 1
	end
	return n
end

function Thrown.go(m: any, dir: Vector3, knock: number, env: any, most: number?): boolean
	local t = Thrown.begin(m, dir, knock, env, most)
	if not t then
		return false
	end
	local function on()
		local ok, more = pcall(Thrown.step, t, Thrown.EVERY)
		if ok and more then
			task.delay(Thrown.EVERY, on)
			return
		end
		Thrown.over(t)
		task.delay(0.55, function()
			pcall(Thrown.settle, t)
		end)
	end
	task.delay(Thrown.EVERY, on)
	return true
end

return Thrown
