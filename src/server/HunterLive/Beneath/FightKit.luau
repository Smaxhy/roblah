--[[
	WHAT EVERY PART OF THE FIGHT WITH THE SYSTEM IS MADE OF (docs/DUNGEON_BENEATH.md; server/HunterLive/Beneath/Fight
	has the whole of it). One of these for each fight; nothing in here decides what happens, it only does it properly:

		local F = FightKit.new(X, B, inst, room, boss)
		F.after(secs, fn)              later, if the fight still goes on and nothing swept it (F.sweep)
		F.people() -> { p }            who stands in there: { player, at, over (which slab they are over, whole or not), dashing }
		F.mark(id, m, o)               one attack of Beneath/Attacks on the floor: o = { at, dir, r, long, wide, wind, struck, k,
		                               cover + from (what is built stops it), tall, cancel(), test(p), done(hit) }
		F.zone(id, m, wind, test, o)   the same for a shape the floor's marks don't know: test(p) -> bool, when it lands
		F.strike(id, m, player, k)     that blow, on one of them, now
		F.act(m, act, wind, aim)       what its body does (SysAct, SysWind, SysImpact, SysAim)
		F.slot(secs) -> bool           is there room for one more warning? (alone: one at a time)
		F.body(who, m) -> b            a body that the fight moves: b.at, b.face
		F.put(b, at, face, snap)   F.walk(b, to, speed)   F.leap(b, to, secs, high)   F.turn(b, to, most)
		F.stone(o) -> s                something of stone that stands there and can be broken: cover, a corner, a thread's end
		F.smash(s, quiet)              it breaks
		F.open(m, secs, mult)          it stands open
		F.slab(near, o) -> i?          a slab that holds, near a place: o = { free, skip, far, least, most }
		F.cancel()                     what is on its way is off (marks, and all that F.after was to do)
		F.sweep()                      everything that runs is off and everything of its that stands is gone
		F.stop()                       the same, for good
]]
local RunService = game:GetService("RunService")
local FightKit = {}
local V3 = Vector3.new

FightKit.FINE = 0.1 -- (seconds between two looks at what moves)
FightKit.EYES, FightKit.PACE = 0.5, 26
FightKit.AGAIN = 1.6 -- (seconds after a blow in which the next one on the same Hunter goes half as deep)
FightKit.PRESS = 2.2 -- (what you wear counts, but not to where nothing of its is felt: a blow is never less than this times
-- its `most` of your Health before your armor is taken off it)
FightKit.STONES = 26 -- (never more of them than this)

function FightKit.flat(a: Vector3, b: Vector3): number
	return V3(a.X - b.X, 0, a.Z - b.Z).Magnitude
end
function FightKit.toward(a: Vector3, b: Vector3, other: Vector3?): Vector3
	local d = V3(b.X - a.X, 0, b.Z - a.Z)
	return if d.Magnitude > 0.5 then d.Unit else other or V3(0, 0, 1)
end
-- how far a place is from a line between two others, seen from above
function FightKit.off(p: Vector3, a: Vector3, b: Vector3): number
	local d = V3(b.X - a.X, 0, b.Z - a.Z)
	local len = math.max(0.01, d.Magnitude)
	local u = d / len
	local t = math.clamp(V3(p.X - a.X, 0, p.Z - a.Z):Dot(u), 0, len)
	return FightKit.flat(p, a + u * t)
end
-- is it inside a figure of corners?
function FightKit.inside(p: Vector3, pts: { Vector3 }): boolean
	local yes, j = false, #pts
	for i = 1, #pts do
		local a, b = pts[i], pts[j]
		if (a.Z > p.Z) ~= (b.Z > p.Z) and p.X < (b.X - a.X) * (p.Z - a.Z) / (b.Z - a.Z) + a.X then
			yes = not yes
		end
		j = i
	end
	return yes
end

function FightKit.new(X: any, B: any, inst: any, room: any, boss: any): any
	local Lay = B.Lay
	local Attacks = B.Attacks
	local A = Attacks.byId
	local c = V3(room.layout.center.X, room.layout.floorY, room.layout.center.Z)
	local F: any = { X = X, B = B, inst = inst, room = room, boss = boss, m = boss.m, c = c, tiles = inst.tiles, Lay = Lay, A = A, Attacks = Attacks, gen = 0, told = {}, bodies = {}, stones = {}, slots = {}, live = {} :: { [string]: boolean }, marks = 0, echo = {}, seen = {}, flat = FightKit.flat, toward = FightKit.toward, off = FightKit.off, inside = FightKit.inside }
	local flat, toward = FightKit.flat, FightKit.toward
	local seed = (tonumber(inst.seed) or 0) * 7919 + math.floor(os.clock() * 1000) % 100003
	local rng = Random.new(seed)
	function F.random(lo: number?, hi: number?): number
		return if lo then rng:NextInteger(lo, hi or lo) else rng:NextNumber()
	end
	function F.pick(list: { any }): any
		return if #list > 0 then list[rng:NextInteger(1, #list)] else nil
	end
	function F.shuffle(list: { any }): { any }
		for i = #list, 2, -1 do
			local j = rng:NextInteger(1, i)
			list[i], list[j] = list[j], list[i]
		end
		return list
	end
	function F.place(x: number, z: number, up: number?): Vector3
		return V3(c.X + x, c.Y + (up or 0), c.Z + z)
	end

	-- ── time ──
	function F.on(): boolean
		return not F.over and not inst.done
	end
	function F.held(): boolean
		return room.holdUntil ~= nil
	end
	function F.after(secs: number, fn: () -> ())
		local gen = F.gen
		task.delay(secs, function()
			if F.on() and F.gen == gen and not F.held() then
				local ok, err = pcall(fn)
				if not ok then
					warn("[Beneath] the fight: " .. tostring(err))
				end
			end
		end)
	end
	-- (in part 3 everything of its is quicker)
	function F.wind(id: string): number
		return Attacks.wind(id, F.part == 3)
	end
	-- for a round blow that comes down on or beside somebody: never shorter than whoever stands deepest in it needs to see
	-- it and walk out (at a plain walk: FightKit.EYES seconds and FightKit.PACE studs a second)
	-- (a cone: the farther away, the wider it is where you stand)
	function F.windAt(id: string, at: Vector3, r: number?): number
		local wind = F.wind(id)
		local far = r or A[id].covers.r
		if A[id].covers.shape == "cone" then
			local half = math.sin(math.rad(A[id].covers.angle / 2))
			for _, p in F.people() do
				wind = math.max(wind, FightKit.EYES + (math.min(far, FightKit.flat(p.at, at)) * half + 1.6) / FightKit.PACE)
			end
			return wind
		end
		for _, p in F.people() do
			local d = FightKit.flat(p.at, at)
			if d < far then
				wind = math.max(wind, FightKit.EYES + (far + 1.6 - d) / FightKit.PACE)
			end
		end
		return wind
	end

	-- ── who is there ──
	function F.people(): { any }
		local out = X.playersAt(inst)
		for _, p in out do
			p.over = Lay.tileAt(p.at.X - c.X, p.at.Z - c.Z)
		end
		return out
	end
	function F.nearest(at: Vector3, list: { any }?): any
		local best, bd = nil, math.huge
		for _, p in list or F.people() do
			local d = flat(p.at, at)
			if d < bd then
				best, bd = p, d
			end
		end
		return best, bd
	end
	function F.count(): number
		return math.max(1, #X.playersAt(inst))
	end
	function F.whose(life: any): Player?
		for player in X.L.walking do
			local session = X.H.sessions[player]
			if session and life and X.L.lifeOf(session) == life then
				return player
			end
		end
		return nil
	end
	function F.say(line: string, tone: string?)
		X.say(inst, line, tone)
	end
	function F.once(key: string, line: string, tone: string?)
		if not F.told[key] then
			F.told[key] = true
			F.say(line, tone)
		end
	end
	function F.cue(cue: string, data: any?)
		B.cue(inst, cue, data)
	end
	-- A BREATH: it is a long fight, and nobody is meant to go through it on two potions. Everybody who stands gets some of
	-- their Health back (a share of all of it), and a potion more where a part of it is over
	function F.breath(share: number, potion: boolean?)
		for _, p in F.people() do
			pcall(function()
				local ch = p.player.Character
				local h = ch:FindFirstChildOfClass("Humanoid")
				local w = X.L.walking[p.player]
				if potion and w and (w.potions or 0) < 4 then
					w.potions = (w.potions or 0) + 1
					ch:SetAttribute("Potions", w.potions)
				end
				local got = math.min(h.MaxHealth - h.Health, h.MaxHealth * share)
				if h.Health > 0 and got > 1 then
					h.Health += got
					X.H.fxTo(inst, "potion", { player = p.player.UserId, at = F.v(p.at), amount = math.floor(got) })
				end
			end)
		end
	end
	function F.v(v: Vector3): { number }
		return { v.X, v.Y, v.Z }
	end

	-- ── what a body does ──
	function F.act(m: any, act: string, wind: number?, aim: Vector3?)
		pcall(function()
			local model = m.model
			model:SetAttribute("SysAim", aim)
			model:SetAttribute("SysWind", wind or 0)
			model:SetAttribute("SysImpact", workspace:GetServerTimeNow() + (wind or 0))
			model:SetAttribute("SysAct", act)
			model:SetAttribute("SysN", (model:GetAttribute("SysN") or 0) + 1) -- (the same act twice is two)
		end)
	end
	function F.acting(m: any): string?
		return m.model:GetAttribute("SysAct")
	end
	function F.form(m: any, form: string)
		pcall(function()
			m.model:SetAttribute("SysForm", form)
		end)
	end

	-- ── bodies ── (anchored: the server says where, client/Beneath/FightFx makes it one movement)
	function F.body(who: string, m: any): any
		local root = m.model.PrimaryPart
		local b: any = { who = who, m = m, at = V3(root.Position.X, c.Y, root.Position.Z), face = V3(0, 0, 1), up = math.max(1, root.Position.Y - c.Y), snaps = 0 }
		m.byHand, m.noTurn, m.leash = true, true, nil
		m.body = b
		pcall(function()
			root.Anchored = true
			m.model:AddTag("SysBody")
			m.model:SetAttribute("SysWho", who)
		end)
		F.bodies[b] = true
		return b
	end
	function F.put(b: any, at: Vector3, face: Vector3?, snap: boolean?)
		b.at = at
		b.face = face or b.face
		if snap then
			b.snaps += 1
		end
		pcall(function()
			local p = V3(at.X, at.Y + b.up, at.Z)
			local model = b.m.model
			model:PivotTo(CFrame.lookAt(p, p + b.face))
			model:SetAttribute("SysAt", p)
			model:SetAttribute("SysFace", b.face)
			if snap then
				model:SetAttribute("SysSnap", b.snaps)
			end
		end)
	end
	function F.turn(b: any, to: Vector3, most: number?)
		local want = toward(b.at, to, b.face)
		if want:Dot(b.face) < 0.998 then
			local a, z = math.atan2(b.face.X, b.face.Z), math.atan2(want.X, want.Z)
			local d = (z - a + math.pi) % (2 * math.pi) - math.pi
			a += math.clamp(d, -(most or 9), most or 9)
			F.put(b, b.at, V3(math.sin(a), 0, math.cos(a)))
		end
	end
	function F.walk(b: any, to: Vector3, speed: number)
		b.leap = nil
		b.goal, b.speed = to, speed
	end
	function F.stand(b: any)
		b.goal, b.leap = nil, nil
	end
	function F.leap(b: any, to: Vector3, secs: number, high: number?, done: (() -> ())?)
		b.goal = nil
		b.leap = { from = b.at, to = to, t0 = os.clock(), secs = math.max(0.05, secs), high = high or 0, done = done }
	end
	function F.drop(b: any)
		F.bodies[b] = nil
	end
	-- does the floor hold here?
	function F.holds(at: Vector3): boolean
		local i = Lay.tileAt(at.X - c.X, at.Z - c.Z)
		if not i then
			return false
		end
		if not F.tiles then
			return true
		end
		local _, y, yes = F.tiles.state(i)
		return yes == true and math.abs(y or 0) < 1
	end
	local function move(b: any, dt: number, now: number)
		local l = b.leap
		if l then
			local k = math.clamp((now - l.t0) / l.secs, 0, 1)
			local p = l.from:Lerp(l.to, k)
			F.put(b, V3(p.X, p.Y + math.sin(k * math.pi) * l.high, p.Z), nil)
			if k >= 1 then
				b.leap = nil
				if l.done then
					l.done()
				end
			end
		elseif b.goal then
			local d = V3(b.goal.X - b.at.X, 0, b.goal.Z - b.at.Z)
			local step = b.speed * dt
			if d.Magnitude <= step then
				F.put(b, V3(b.goal.X, b.at.Y, b.goal.Z), nil)
				b.goal = nil
				return
			end
			local to = b.at + d.Unit * step
			if b.floats or F.holds(to) then
				F.put(b, to, d.Unit)
			else
				b.goal, b.stuck = nil, now -- (the floor ends here: whoever walks it says what then)
			end
		end
	end

	-- ── slabs ──
	function F.slab(near: Vector3, o: any?): number?
		o = o or {}
		local T = F.tiles
		local taken = {}
		if o.free then
			for _, p in F.people() do
				if p.over then
					taken[p.over] = true
				end
			end
		end
		local best, bd = nil, math.huge
		for _, t in Lay.TILES do
			local s, _, holds = T.state(t.i)
			if holds and s == "on" and not taken[t.i] and not (o.skip and o.skip[t.i]) then
				local at = F.place(t.x, t.z)
				local d = flat(at, near)
				if d >= (o.least or 0) and d <= (o.most or math.huge) then
					d = if o.far then -d elseif o.any then F.random() else d
					if d < bd then
						best, bd = t.i, d
					end
				end
			end
		end
		return best
	end
	function F.top(i: number): Vector3
		return if F.tiles then F.tiles.top(i) else F.place(Lay.TILES[i].x, Lay.TILES[i].z)
	end
	-- a place on the floor that holds, as near to this one as there is (a little in from a slab's edge)
	function F.firm(at: Vector3): Vector3
		if F.holds(at) then
			return V3(at.X, c.Y, at.Z)
		end
		local i = F.slab(at)
		if not i then
			return c
		end
		local m = F.top(i)
		local d = V3(at.X - m.X, 0, at.Z - m.Z)
		return V3(m.X, c.Y, m.Z) + (if d.Magnitude > 1 then d.Unit * math.min(14, d.Magnitude) else V3(0, 0, 0))
	end

	-- ── warnings ── alone one at a time; the more of you, the more at once
	function F.most(): number
		local n = F.count()
		return if n <= 1 then 1 elseif n <= 4 then 2 else 3
	end
	function F.slot(secs: number): boolean
		local now = os.clock()
		for i = #F.slots, 1, -1 do
			if F.slots[i] <= now then
				table.remove(F.slots, i)
			end
		end
		if #F.slots >= F.most() then
			return false
		end
		table.insert(F.slots, now + secs)
		return true
	end
	function F.dmg(): number
		return boss.m.def.dmg
	end
	local function within(shape: string, at: Vector3, o: any, p: Vector3): boolean
		local off = V3(p.X - at.X, 0, p.Z - at.Z)
		if shape == "circle" then
			return off.Magnitude <= o.radius
		elseif shape == "ring" then
			return off.Magnitude <= o.radius and off.Magnitude >= (o.inner or 0)
		elseif shape == "line" then
			local along = off:Dot(o.dir)
			return along >= 0 and along <= o.length and (off - o.dir * along).Magnitude <= o.width / 2
		elseif shape == "cone" then
			return off.Magnitude <= o.radius and (off.Magnitude < 2 or off.Unit:Dot(o.dir) >= math.cos(math.rad((o.angle or 60) / 2)))
		end
		return false
	end
	F.within = within
	-- is something of stone between the two?
	function F.covered(from: Vector3, p: Vector3): boolean
		local d = V3(p.X - from.X, 0, p.Z - from.Z)
		local len = d.Magnitude
		if len < 2 then
			return false
		end
		local u = d / len
		for _, h in F.hides() do
			local rel = V3(h.x - from.X, 0, h.z - from.Z)
			local t = rel:Dot(u)
			if t > 0 and t < len and (rel - u * t).Magnitude <= h.r + 0.5 then
				return true
			end
		end
		return false
	end
	-- a mark on the floor that lands when its time is up: as Dungeon's own (the same two messages), and besides
	--   tall: how high over it somebody is still struck        cancel(): it doesn't land after all
	--   test(p): who of those inside is struck (somebody behind a wall isn't)
	local serial = 0
	function F.mark(id: string, m: any, o: any): number
		local row = A[id]
		local cov = row.covers
		local wind = o.wind or F.wind(id)
		if F.held() or not F.on() then
			return wind
		end
		local shape = o.shape or cov.shape
		local r = o.r or cov.r
		if shape == "slab" then
			shape, r = "circle", o.r or Lay.ACROSS / 2 + 0.5
		end
		local opts: any = { radius = if shape == "line" then nil else r }
		if shape == "line" then
			opts.length, opts.width, opts.dir = o.long or cov.long, o.wide or cov.wide, o.dir
		elseif shape == "cone" then
			opts.angle, opts.dir = o.angle or cov.angle, o.dir
		elseif shape == "ring" then
			opts.inner = o.inner or cov.inner
		end
		local at: Vector3 = o.at
		local k = o.k or 1
		local struck = o.struck or {}
		local tall = o.tall or 13
		serial += 1
		F.marks += 1
		local key = "sys" .. inst.id .. "_" .. serial
		inst.teles = inst.teles or {} -- (whoever fights beside you reads the same marks: Dungeon.dangerAt)
		inst.teles[key] = { shape = shape, at = at, opts = opts }
		local msg: any = { id = key, shape = shape, at = { at.X, at.Y, at.Z }, time = wind, source = "boss", radius = opts.radius, length = opts.length, width = opts.width, angle = opts.angle, inner = opts.inner, motion = o.motion or id, own = "system", plain = o.plain, who = row.who }
		if opts.dir then
			msg.dir = { opts.dir.X, 0, opts.dir.Z }
		end
		X.H.fxTo(inst, "telegraph", msg)
		if o.echo ~= false and (F.part or 1) >= 2 and m == boss.m then
			table.insert(F.echo, { id = id, shape = shape, o = { at = at, dir = opts.dir, r = r, inner = opts.inner, long = opts.length, wide = opts.width, angle = opts.angle } })
			if #F.echo > 8 then
				table.remove(F.echo, 1)
			end
		end
		F.live[key] = true
		task.delay(wind, function()
			if not F.live[key] then
				return -- (taken back: F.cancel)
			end
			F.live[key] = nil
			if inst.teles then
				inst.teles[key] = nil
			end
			if not F.on() or F.held() or X.hpOf(m) <= 0 or (o.cancel and o.cancel()) then
				X.H.fxTo(inst, "telegraphEnd", { id = key, hit = false })
				return
			end
			local hit = false
			for _, p in X.playersAt(inst) do
				if not struck[p.player] and within(shape, at, opts, p.at) and p.at.Y - at.Y < tall and p.at.Y - at.Y > -6 and not (o.cover and F.covered(o.from or at, p.at)) and not (o.test and not o.test(p)) then
					hit = true
					if F.strike(id, m, p.player, k) > 0 then
						struck[p.player] = true
					end
				end
			end
			for _, ally in X.npcs.beside(inst) do
				local root = ally.model and ally.model.Parent and ally.model.PrimaryPart
				if root and ally.hum.Health > 0 and not ally.knocked and within(shape, at, opts, root.Position) and not struck[ally] and X.npcs.hurtAlly and not (o.cover and F.covered(o.from or at, root.Position)) then
					struck[ally] = true
					pcall(X.npcs.hurtAlly, ally, F.dmg())
				end
			end
			local out = table.clone(msg)
			out.hit = hit
			X.H.fxTo(inst, "telegraphEnd", out)
			if o.done then
				o.done(hit)
			end
		end)
		return wind
	end
	F.lastBlow = {} :: { [Player]: number }
	function F.strike(id: string, m: any, player: Player, k: number?): number
		local row = A[id]
		-- (never down by two blows on top of one another: right after one, the next goes half as deep)
		local now = os.clock()
		if now - (F.lastBlow[player] or -99) < FightKit.AGAIN then
			k = (k or 1) * 0.5
		end
		m.bite = row.most * (k or 1)
		local ch = player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local hard = math.max(F.dmg() * row.share, (hum and hum.MaxHealth or 0) * row.most * FightKit.PRESS)
		local ok, took = pcall(X.L.strikePlayer, m, player, hard * (k or 1))
		m.bite = nil
		if not ok then
			warn("[Beneath] a blow failed: " .. tostring(took))
			return 0
		end
		if took > 0 then
			F.lastBlow[player] = now
		end
		return took
	end
	function F.zone(id: string, m: any, wind: number, test: (any) -> boolean, done: ((number) -> ())?)
		F.marks += 1
		F.after(wind, function()
			if X.hpOf(m) <= 0 then
				return
			end
			local n = 0
			for _, p in F.people() do
				if test(p) then
					n += 1
					F.strike(id, m, p.player)
				end
			end
			if done then
				done(n)
			end
		end)
	end
	function F.open(m: any, secs: number, mult: number?)
		m.exposedUntil, m.exposeMult = os.clock() + secs, mult or 1.35
		F.cue("sysOpen", { body = m.model, secs = secs })
	end

	-- ── things of stone ── not a monster, but struck like one: so many blows, whoever's they are
	local function column(model: Model, name: string, at: CFrame, wide: number, tall: number, color: Color3, lean: number, solid: boolean)
		-- (three blocks over one another: six sides, as the floor has; and a broken head of two wedges)
		local side = wide / math.sqrt(3)
		for k = 0, 2 do
			local p = Instance.new("Part")
			p.Name = name
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, solid, false, true
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			p.Material, p.Color = Enum.Material.Slate, color:Lerp(Color3.fromRGB(78, 76, 92), k * 0.08)
			p.Size = V3(wide - k * 0.02, tall - k * 0.03, side)
			p.CFrame = at * CFrame.new(0, tall / 2, 0) * CFrame.Angles(0, k * math.pi / 3, 0)
			p.Parent = model
		end
		for k = 0, 1 do
			local w = Instance.new("WedgePart")
			w.Name = name
			w.Anchored, w.CanCollide, w.CanTouch, w.CanQuery = true, false, false, false
			w.Material, w.Color = Enum.Material.Slate, color:Lerp(Color3.fromRGB(96, 94, 112), 0.25)
			w.Size = V3(wide * 0.6, wide * (0.3 + 0.3 * lean), wide * (0.48 - k * 0.14))
			w.CFrame = at * CFrame.new(0, tall + w.Size.Y / 2 - 0.05, 0) * CFrame.Angles(0, k * math.pi + lean * 2, 0) * CFrame.new(0, 0, -w.Size.Z / 2)
			w.Parent = model
		end
	end
	local STONE = Color3.fromRGB(46, 45, 55)
	function F.stone(o: any): any?
		if #F.stones >= FightKit.STONES then
			return nil
		end
		local at: Vector3 = o.at
		local wide, tall = o.wide or 3, o.tall or 6
		local cf = CFrame.new(at) * CFrame.Angles(0, o.yaw or 0, 0)
		local m = X.H.spawnInto(inst, room, at, nil, { summoned = true, make = function(): any
			local model = Instance.new("Model")
			model.Name = o.name or "Stone"
			local root = Instance.new("Part")
			root.Name = "HumanoidRootPart"
			root.Anchored, root.CanCollide, root.CanQuery, root.CanTouch, root.Transparency = true, false, false, false, 1
			root.Size = V3(o.long or wide, tall, wide)
			root.CFrame = cf * CFrame.new(0, tall / 2, 0)
			root.Parent = model
			if o.long then
				local n = math.max(2, math.floor(o.long / (wide * 0.86) + 0.5))
				for k = 1, n do
					local u = (k - 0.5) / n - 0.5
					local lean = (k * 0.37) % 1
					column(model, "Col", cf * CFrame.new(u * o.long, 0, ((k % 2) - 0.5) * wide * 0.16), wide, tall * (0.78 + 0.22 * ((k * 0.61) % 1)), o.color or STONE, lean, o.solid == true)
				end
			else
				column(model, "Col", cf, wide, tall, o.color or STONE, (at.X * 0.13) % 1, o.solid == true)
			end
			model.PrimaryPart = root
			local hum = Instance.new("Humanoid")
			hum.RigType = Enum.HumanoidRigType.R6
			hum.MaxHealth, hum.Health = o.hits or 3, o.hits or 3
			pcall(function()
				hum.BreakJointsOnDeath, hum.RequiresNeck = false, false
				hum.EvaluateStateMachine = false
			end)
			hum.DisplayName = ""
			hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			hum.Parent = model
			model:SetAttribute("SysStone", o.look or "pillar")
			model:SetAttribute("Hits", o.hits or 3)
			model:SetAttribute("UpFrom", workspace:GetServerTimeNow())
			model:SetAttribute("UpSecs", o.rise or 0)
			if o.to then
				model:SetAttribute("To", o.to)
			end
			model.Parent = X.npcs.folder
			model:AddTag("SysStone")
			local rec = { model = model, hum = hum, rank = 6, kind = "sys_stone", def = { id = "sys_stone", name = o.name or "Stone", rank = 6, family = "beneath", role = "thing", beh = "melee", hp = 1, dmg = 0, speed = 0, size = math.max(1, wide / 4), sp = {}, reach = 0, aggro = 0, cd = 99 }, incident = inst.incident, cool = math.huge, home = at, cds = {}, baseSpeed = 0 }
			table.insert(X.npcs.monsters, rec)
			return rec
		end })
		if not m then
			return nil
		end
		m.byHand, m.noTurn, m.leash, m.endless, m.formation, m.thing = true, true, nil, true, nil, true
		m.hum.MaxHealth, m.hum.Health, m.lastHp = o.hits or 3, o.hits or 3, o.hits or 3
		m.def.dmg = 0
		pcall(function()
			m.model:PivotTo(cf * CFrame.new(0, tall / 2, 0)) -- (spawnInto turns everything toward you; a wall stands as it was meant to)
		end)
		local s: any = { m = m, at = at, look = o.look or "pillar", done = o.done, i = Lay.tileAt(at.X - c.X, at.Z - c.Z), wide = wide, tall = tall, long = o.long, yaw = o.yaw or 0, solid = o.solid, dies = o.stays and os.clock() + o.stays or nil, from = os.clock() + (o.rise or 0) }
		local last: { [any]: number } = {}
		m.guard = function(_x: any, _amount: number, crit: boolean?, life: any): (number, boolean?)
			local now = os.clock()
			if s.gone or now < s.from or (o.none and o.none()) then
				return 0, true
			end
			local who = life or "somebody"
			if now - (last[who] or -9) < 0.16 then
				return 0, true
			end
			last[who] = now
			local n = if crit or m.byMove then 2 else 1
			pcall(function()
				m.model:SetAttribute("Hits", math.max(0, m.hum.Health - n))
			end)
			if m.hum.Health - n <= 0 then
				-- (after this blow: its end is the fight's to know)
				task.defer(function()
					F.smash(s)
				end)
			end
			return n, nil
		end
		table.insert(F.stones, s)
		if o.solid then
			-- what hides you, for the blows that ask for it (Attacks: covers.cover)
			s.hides = {}
			local n = if o.long then math.max(1, math.floor(o.long / 4)) else 1
			for k = 1, n do
				local p = cf * V3(if n > 1 then ((k - 0.5) / n - 0.5) * o.long else 0, 0, 0)
				table.insert(s.hides, { x = p.X, z = p.Z, r = if n > 1 then 2.4 else wide / 2 + 0.6 })
			end
			-- (it never comes up inside somebody: they are put beside it)
			F.after(o.rise or 0, function()
				F.beside(s)
			end)
		end
		return s
	end
	-- whoever stands where a wall is now: beside it, on the side they are nearer to
	function F.beside(s: any)
		if s.gone then
			return
		end
		local cf = CFrame.new(s.at) * CFrame.Angles(0, s.yaw, 0)
		for _, p in F.people() do
			local q = cf:PointToObjectSpace(p.at)
			local hx, hz = (s.long or s.wide) / 2 + 1.4, s.wide / 2 + 1.4
			if math.abs(q.X) < hx and math.abs(q.Z) < hz and q.Y < s.tall then
				local to
				if hz - math.abs(q.Z) < hx - math.abs(q.X) then
					to = cf * V3(q.X, q.Y, (if q.Z >= 0 then 1 else -1) * (hz + 0.6))
				else
					to = cf * V3((if q.X >= 0 then 1 else -1) * (hx + 0.6), q.Y, q.Z)
				end
				pcall(function()
					local ch = p.player.Character
					ch:PivotTo(CFrame.new(to) * ch:GetPivot().Rotation)
				end)
			end
		end
	end
	function F.hides(): { any }
		local out, now = {}, os.clock()
		for _, s in F.stones do
			if s.hides and not s.gone and now >= s.from then
				for _, h in s.hides do
					table.insert(out, h)
				end
			end
		end
		return out
	end
	-- has everybody something to get behind, no farther from them than they walk in time?
	function F.canHide(from: Vector3, far: number): boolean
		local all = F.hides()
		for _, p in F.people() do
			local yes = false
			for _, h in all do
				local at = V3(h.x, c.Y, h.z)
				local spot = at + FightKit.toward(from, at) * (h.r + 3)
				if FightKit.flat(p.at, spot) <= far and F.holds(spot) then
					yes = true
					break
				end
			end
			if not yes then
				return false
			end
		end
		return true
	end
	function F.smash(s: any, quiet: boolean?)
		if s.gone then
			return
		end
		s.gone = true
		local i = table.find(F.stones, s)
		if i then
			table.remove(F.stones, i)
		end
		F.cue("sysBreak", { at = F.v(s.at), tall = s.tall, wide = s.wide, long = s.long, yaw = s.yaw, look = s.look, quiet = quiet })
		s.m.fallen = true -- (nothing of a monster's end: it is a stone)
		pcall(function()
			s.m.hum.Health = 0
		end)
		pcall(X.npcs.removeMonster, s.m)
		local k = table.find(room.monsters or {}, s.m)
		if k then
			table.remove(room.monsters, k)
		end
		if s.done and not quiet and not F.over then
			local ok, err = pcall(s.done, s)
			if not ok then
				warn("[Beneath] a stone: " .. tostring(err))
			end
		end
	end
	function F.stonesOf(look: string): { any }
		local out = {}
		for _, s in F.stones do
			if s.look == look then
				table.insert(out, s)
			end
		end
		return out
	end

	-- ── what runs all the time ──
	F.fine = {} :: { [any]: (number, number) -> boolean? } -- (fn(now, dt): true: it is done)
	task.spawn(function()
		local last = os.clock()
		while F.on() do
			task.wait(FightKit.FINE)
			local now = os.clock()
			local dt = math.min(now - last, 0.5)
			last = now
			if F.held() or not F.on() then
				continue
			end
			for b in table.clone(F.bodies) do
				if b.m.model.Parent and (b.goal or b.leap) then
					move(b, dt, now)
				end
			end
			for key, fn in table.clone(F.fine) do
				local ok, done = pcall(fn, now, dt)
				if not ok then
					warn("[Beneath] the fight: " .. tostring(done))
				end
				if done or not ok then
					F.fine[key] = nil
				end
			end
		end
	end)
	-- (a stone whose slab is gone goes with it; and one whose time is up)
	function F.tend(now: number)
		for _, s in table.clone(F.stones) do
			local gone = false
			if s.i and F.tiles then
				local _, y, yes = F.tiles.state(s.i)
				gone = not yes or math.abs((y or 0)) > 1
			end
			if gone or (s.dies and now > s.dies) then
				F.smash(s, gone == false and s.look ~= "thread" or nil)
			end
		end
	end

	-- whatever is on its way is off: its marks go out
	function F.cancel()
		F.gen += 1
		F.slots = {}
		for key in F.live do
			if inst.teles then
				inst.teles[key] = nil
			end
			X.H.fxTo(inst, "telegraphEnd", { id = key, hit = false })
		end
		F.live = {}
	end
	function F.sweep()
		F.cancel()
		F.fine = {}
		F.echo = {}
		for _, s in table.clone(F.stones) do
			F.smash(s, true)
		end
		for b in F.bodies do
			b.goal, b.leap = nil, nil
		end
		F.cue("sysClear")
	end
	function F.stop()
		if F.over then
			return
		end
		F.sweep()
		F.over = true
	end
	return F
end

local _ = RunService
return FightKit
