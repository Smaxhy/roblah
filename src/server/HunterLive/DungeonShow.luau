--[[
	THE ONE THING YOU REMEMBER (every walked raid Gate, E to S: server/HunterLive/Dungeon).

	Each of the seven layouts met most has one thing of its own that a Hunter runs into on the way:

		branch    WEIGHTS  the way on is a stone door hung on two weights in the floor. Stand on one and it
		                   comes up partway, and sinks again as you run for it; two people, and it stays up
		maze      STONE    a round stone as wide as the doorway comes through the wall behind you and rolls
		                   through the cell you're fighting in, over whatever stands in its lane
		hub       KEEPER   a great stone face over the way on, its hands across the door. Each wing you finish
		                   wakes it a little more; when it's awake it lets go
		field     STAR     the roof breaks, and a star falls into the middle of the fight and stays, burning
		descent   LIFT     the floor of a hall is a lift: it goes down while you fight, and every so often it
		                   drops a length, and they all lose their footing
		linear    FLOOD    water breaks in and climbs while you fight; waves go across it, and it all runs
		                   out when the hall is yours
		climb     RAMP     round stones roll down the long way up to the boss, a lane at a time, with
		                   coins to run for between them (server/HunterLive/DungeonRamp)

	(a place it doesn't suit has another of them: no flood in a forge, no lift under an open sky)

		Show.OF[layout] -> id                Show.idFor(layout, theme, outdoors) -> id
		Show.install(X) -> { place(inst), tick(inst, now, dt) }        X: what DungeonGoals.install gets, and
		                                     outdoors(theme)
		inst.show = { id, room, done, ... }  (one a Gate; nil in a story's, a trial's, a Red Gate, the first Gate)

	THE RULES: one Hunter alone can do each of them. It never keeps anybody: the door of two weights takes a
	crate or a fallen foe for one of them, can be lifted by hand (which costs Health), and gives way by itself
	in the end. Missing it costs Health and never the last of it (`most`); never a hole, never a fall; what can
	hurt is red on the floor first; nothing more to fight and nothing to read but one line at the weights. What moves and sounds is drawn by each
	player's own game (client/DungeonShow): this says when, and what it does to those who stand there.
]]
local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
local TweenService = game:GetService("TweenService")

local Show = {}
Show.OF = { branch = "weights", maze = "stone", hub = "keeper", field = "star", descent = "lift", linear = "flood", climb = "ramp" }
Show.ORDER = { "weights", "stone", "keeper", "star", "lift", "flood", "ramp" }
Show.TUNE = {
	-- (up, down: studs a second; one, all: how high for one weight, for both; give: seconds until it gives way)
	-- (heave: seconds after the hall is yours until a shoulder against the door moves it, how long that takes, and the
	-- share of a Hunter's Health it costs. push: studs a second a crate goes ahead of whoever walks into it)
	weights = {
		reach = 5.6, up = 10, down = 2.1, one = 11.5, all = 16.4, give = 40, apart = { 26, 22, 30, 18 }, back = { 22, 18, 26, 14 },
		heave = { 8, 2.5, 0.12 }, push = 11, crate = 5, lanes = { 14, 12, 10, 8 },
	},
	-- (most: no more than this share of anybody's Health for one blow, and never the last of it)
	stone = { after = 2, warn = 1.6, speed = 36, width = 13, least = 30, share = 0.45, big = 0.14, dmg = 1.5, most = 0.3 },
	star = { after = 5, warn = 2.4, radius = 17, share = 0.4, big = 0.12, dmg = 1.4, crystals = 2, most = 0.3 },
	lift = { after = 2.2, every = 9, stop = 1.5, beat = 5 },
	-- (a wave: `swell` seconds against the wall, then across in `cross`; a Hunter it catches with both feet down loses
	-- `most` of their Health; `over`: how far off the ground lets it pass under you)
	flood = { after = 1.6, rise = 22, high = 1.9, every = 9, stop = 1.2, share = 0.08, beat = 5, swell = 0.7, cross = 2.2, most = 0.07, over = 1.8 },
}
Show.DRY = { forge = true, saltflat = true, snowfield = true, ice = true, lavatube = true, caldera = true, street = true, toybox = true }
-- (nothing in there leaves bones)
Show.BONELESS = { toybox = true, slime = true, forge = true, pantry = true }
-- (halls whose floor, or whose clock, is already what they're about)
local NOT_IN = { corridor = true, collapse = true, gauntlet = true, vault = true, rest = true, quiet = true, rules = true, ride = true }

function Show.idFor(layout: string, theme: string, outdoors: boolean): string?
	local id = Show.OF[layout]
	if id == "flood" and Show.DRY[theme] then
		id = "lift"
	end
	if id == "lift" and outdoors then
		id = "star"
	end
	return id
end

local function flat(a: Vector3, b: Vector3): number
	return V3(a.X - b.X, 0, a.Z - b.Z).Magnitude
end
local function v3t(p: Vector3): { number }
	return { p.X, p.Y, p.Z }
end
-- how far the nearest thing standing in a hall is from here
local function clear(L: any, p: Vector3): number
	local best = math.huge
	for _, o in L.obstacles or {} do
		best = math.min(best, math.sqrt((o.x - p.X) ^ 2 + (o.z - p.Z) ^ 2) - o.r)
	end
	return best
end
local function inside(L: any, p: Vector3, margin: number): boolean
	return math.abs(p.X - L.center.X) <= L.size.X / 2 - margin and math.abs(p.Z - L.center.Z) <= L.size.Y / 2 - margin
end

-- the way on at the hall's own side of its wall: on the floor, looking out (a layout's exitCF is the far side)
local WALL = 6 -- (DungeonBuilder's WT)
local function wayOn(L: any): CFrame
	return CFrame.new(L.exitCF.Position.X, L.floorY, L.exitCF.Position.Z) * L.exitCF.Rotation * CFrame.new(0, 0, WALL)
end

function Show.install(X: any): any
	local T = Show.TUNE
	local G: any = {}
	local H: any = {}

	local function part(inst: any, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, o: any?): BasePart
		o = o or {}
		local p = Instance.new(if o.wedge then "WedgePart" else "Part") :: BasePart
		p.Name = name
		p.Anchored = true
		p.CanCollide, p.CanTouch, p.CanQuery = o.solid == true, false, o.solid == true
		p.CastShadow = o.shadow == true
		p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat
		if o.shape then
			(p :: any).Shape = o.shape
		end
		p.Transparency = o.clear or 0
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if o.role then
			p:SetAttribute("WorldRole", o.role)
		end
		p:SetAttribute("Show", true)
		p.Parent = inst.layout.model
		return p
	end
	local function lamp(p: BasePart, color: Color3, range: number, bright: number): PointLight
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = color, range, bright, false
		l:SetAttribute("DungeonLamp", true)
		l:SetAttribute("KeepLamp", true)
		l.Parent = p
		return l
	end
	local function tween(p: Instance, props: any, secs: number, style: Enum.EasingStyle?, way: Enum.EasingDirection?)
		TweenService:Create(p, TweenInfo.new(math.clamp(secs, 0.05, 10), style or Enum.EasingStyle.Linear, way or Enum.EasingDirection.Out), props):Play()
	end
	local function people(inst: any): { any }
		local out = {}
		for _, player in X.standing(inst) do
			local p = X.at(player)
			if p then
				table.insert(out, { player = player, at = p })
			end
		end
		return out
	end
	local function nearestTo(inst: any, p: Vector3): any?
		local best, bd = nil, math.huge
		for _, w in people(inst) do
			local d = flat(w.at, p)
			if d < bd then
				best, bd = w.player, d
			end
		end
		return best
	end
	local function alive(room: any): { any }
		local out = {}
		for _, m in room.monsters or {} do
			if X.hp(m) > 0 and m.model.PrimaryPart then
				table.insert(out, m)
			end
		end
		return out
	end
	local function posOf(m: any): Vector3
		return m.model.PrimaryPart.Position
	end
	-- off its feet for a moment (never a boss: its own scenes decide that)
	local function stagger(m: any, now: number, secs: number)
		if m.boss or m.mid then
			return
		end
		m.busyUntil = math.max(m.busyUntil or 0, now + secs)
		m.cool = math.max(m.cool or 0, now + secs + 0.2)
		m.lureAt, m.lureUntil = posOf(m), math.max(m.lureUntil or 0, now + secs)
	end
	local function crush(inst: any, m: any, share: number, big: number, by: any)
		if m.boss or m.mid then
			return
		end
		X.hurt(m, m.hum.MaxHealth * (if m.elite or m.turned then big else share), by)
	end
	local function cue(inst: any, what: string, d: any)
		d.what, d.id = what, inst.id
		X.send(inst, "show", d)
	end
	local function awake(room: any): boolean
		return room.state == "active" and not room.holdUntil
	end
	local function plainHall(inst: any, i: number): boolean
		local r = inst.rooms[i]
		local L = r and r.layout
		return L ~= nil and r.kind == "halls" and not r.mid and not r.champion and not r.alt and not L.grove and not L.islands and not L.arena
			and not NOT_IN[r.event or ""] and #(L.spawns or {}) >= 4
	end

	-- ── THE DOOR OF TWO WEIGHTS ──
	-- (where a crate can stand, and a free lane from there onto one of the weights, with room behind it to push from)
	function H.crateFor(L: any, frame: CFrame, spots: { Vector3 }): any?
		local K = T.weights
		for _, len in K.lanes do
			for k, at in spots do
				for step = 0, 7 do
					local dir = (frame.Rotation * CFrame.Angles(0, step * math.pi / 4, 0)).LookVector
					local ok = true
					for d = 0, len + 5, 1.5 do
						local p = at - dir * d
						local q = frame:PointToObjectSpace(p)
						-- (never in the way of the door, nor over the other weight)
						if not inside(L, p, 4) or clear(L, p) < K.crate / 2 + 0.6 or math.abs(q.X) < 13 and q.Z < 14 or flat(p, spots[3 - k]) < 10 then
							ok = false
							break
						end
					end
					-- (nothing drops in where it stands)
					local start = at - dir * len
					for _, p in if ok then L.spawns or {} else {} do
						ok = ok and flat(p, start) > K.crate / 2 + 4
					end
					if ok then
						return { k = k, to = at, dir = dir, len = len, left = len }
					end
				end
			end
		end
		return nil
	end
	G.weights = {
		place = function(inst: any): (any?, string?)
			local tries = {}
			for i = 1, #inst.rooms - 1 do
				local r = inst.rooms[i]
				local L = r.layout
				if plainHall(inst, i) and L.shape ~= "wing" and L.door and L.door.Name ~= "Hatch" and not L.doors and L.exitCF and (L.height or 0) >= 33 then
					-- (where a fork meets again, before any other)
					local meets = inst.rooms[i - 1] and inst.rooms[i - 1].alt ~= nil
					table.insert(tries, { room = r, at = if meets then i else i + 100 })
				end
			end
			table.sort(tries, function(a: any, b: any): boolean
				return a.at < b.at
			end)
			for _, t in tries do
				local L = t.room.layout
				local frame = wayOn(L)
				local spots = {}
				for side = -1, 1, 2 do
					for _, back in T.weights.back do
						for _, x in T.weights.apart do
							local p = (frame * CFrame.new(side * x, 0, back)).Position
							if not spots[side] and inside(L, p, 7) and clear(L, p) > 5.5 then
								spots[side] = p
							end
						end
					end
				end
				if spots[-1] and spots[1] then
					return { room = t.room, frame = frame, spots = { spots[-1], spots[1] }, crate = H.crateFor(L, frame, { spots[-1], spots[1] }) }
				end
			end
			return nil, if #tries == 0 then "no hall with a single way on" else "no room for the weights"
		end,
		build = function(inst: any, s: any)
			local gold, stone = rgb(255, 196, 92), rgb(96, 90, 98)
			local K = T.weights
			s.h, s.parts, s.weights = 0, {}, {}
			local function slab(name: string, size: Vector3, off: CFrame, color: Color3, mat: Enum.Material, o: any?)
				local p = part(inst, name, size, s.frame * off, color, mat, o)
				table.insert(s.parts, { part = p, off = off })
				return p
			end
			-- (it hangs on the hall's side of the way through, clear of its arch)
			s.slab = slab("WeightDoor", V3(21, 16.4, 2), CFrame.new(0, 8.2, 3), stone, M.Slate, { solid = true, shadow = true })
			for k = 0, 2 do
				slab("WeightBand", V3(21.6, 1.3, 2.6), CFrame.new(0, 2.2 + k * 6, 3), rgb(58, 54, 60), M.Metal)
			end
			for side = -1, 1, 2 do
				slab("WeightBoss", V3(3.4, 3.4, 0.6), CFrame.new(side * 5.4, 11.2, 4.2) * CFrame.Angles(0, 0, math.rad(45)), rgb(74, 68, 74), M.Metal)
				slab("WeightStud", V3(1.6, 1.6, 0.5), CFrame.new(side * 5.4, 11.2, 4.6) * CFrame.Angles(0, 0, math.rad(45)), gold, M.Neon)
				slab("WeightTooth", V3(5, 1.8, 1.8), CFrame.new(side * 7.6, -0.4, 3), rgb(58, 54, 60), M.Metal)
			end
			for k, at in s.spots do
				local side = if k == 1 then -1 else 1
				local w: any = { at = at, on = false }
				part(inst, "WeightRing", V3(0.5, 12, 12), CFrame.new(at + V3(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2), rgb(66, 62, 68), M.Slate, { shape = CYL })
				w.plate = part(inst, "WeightPlate", V3(0.7, 9.6, 9.6), CFrame.new(at + V3(0, 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2), stone, M.Metal, { shape = CYL })
				w.glow = part(inst, "WeightGlow", V3(0.3, 4.4, 4.4), CFrame.new(at + V3(0, 0.78, 0)) * CFrame.Angles(0, 0, math.pi / 2), gold, M.Neon, { shape = CYL, clear = 0.35 })
				w.lamp = lamp(w.glow, gold, 18, 1.2)
				-- (a line in the floor from the plate to the door: what it is tied to)
				local foot = (s.frame * CFrame.new(side * 9, 0, 5)).Position
				local d = V3(foot.X - at.X, 0, foot.Z - at.Z)
				local len = math.max(2, d.Magnitude - 6)
				w.line = part(inst, "WeightLine", V3(0.7, 0.12, len), CFrame.lookAt(at + d.Unit * (6 + len / 2) + V3(0, 0.1, 0), foot + V3(0, 0.1, 0)), gold, M.Neon, { clear = 0.7 })
				-- (and the stone on its chain beside the door, that comes down as the door goes up)
				w.hang = CFrame.new(side * 14.4, 21, 3.2)
				w.stone = part(inst, "WeightStone", V3(4, 5.4, 4), s.frame * w.hang, rgb(82, 77, 84), M.Slate, { role = "rock_mass" })
				w.chain = part(inst, "WeightChain", V3(0.7, 9, 0.7), s.frame * w.hang * CFrame.new(0, 7, 0), rgb(120, 112, 104), M.Metal, { role = "chain" })
				s.weights[k] = w
			end
			-- (a crate as heavy as a Hunter, in a groove that ends at one of the weights: walk into it and it goes)
			local c = s.crate
			if c then
				local y = s.room.layout.floorY
				local mid = c.to - c.dir * (c.len / 2 + 2.4)
				part(inst, "CrateGroove", V3(3.4, 0.16, c.len + 1), CFrame.lookAt(V3(mid.X, y + 0.06, mid.Z), V3(mid.X, y + 0.06, mid.Z) + c.dir), rgb(52, 48, 54), M.Slate)
				part(inst, "CrateLine", V3(0.6, 0.12, c.len - 2), CFrame.lookAt(V3(mid.X, y + 0.14, mid.Z), V3(mid.X, y + 0.14, mid.Z) + c.dir), gold, M.Neon, { clear = 0.45 })
				c.y = y + 0.9 + K.crate / 2
				c.part = part(inst, "WeightCrate", V3(K.crate, K.crate, K.crate), H.crateAt(c), rgb(128, 96, 62), M.WoodPlanks, { solid = true, shadow = true, role = "crate" })
				for side = -1, 1, 2 do
					local band = part(inst, "CrateBand", V3(K.crate + 0.2, 0.5, K.crate + 0.2), c.part.CFrame * CFrame.new(0, side * 1.7, 0), rgb(198, 148, 74), M.Metal)
					c.bands = c.bands or {}
					table.insert(c.bands, { part = band, y = side * 1.7 })
				end
				local at = c.part.CFrame.Position
				c.block = { x = at.X, z = at.Z, r = K.crate * 0.7 }
				table.insert(s.room.layout.obstacles or {}, c.block)
			end
		end,
		tick = function(inst: any, s: any, now: number, dt: number)
			local room = s.room
			local K = T.weights
			local here = people(inst)
			H.crate(inst, s, here, dt)
			H.bodies(inst, s, room)
			if room.state ~= "cleared" and room.state ~= "skipped" then
				return
			end
			if not s.since then
				s.since = now
				X.say(inst, if s.crate then "The door hangs on two weights. A crate can be one." else "The door hangs on two weights. Stand on one, then run for it.", "info")
				cue(inst, "clunk", { at = v3t((s.frame * CFrame.new(0, 6, 3)).Position) })
			end
			local on, through, under = 0, false, false
			local shoulder = nil
			for _, w in here do
				local q = s.frame:PointToObjectSpace(w.at)
				if q.Z < -3 and q.Z > -70 and math.abs(q.X) < 60 and math.abs(q.Y) < 24 then
					through = true
				elseif math.abs(q.X) < 11.5 and q.Z <= 7.5 then
					under = true
				end
				if math.abs(q.X) < 10 and q.Z > 2 and q.Z < 9.5 and math.abs(q.Y) < 8 then
					shoulder = w
				end
			end
			for _, w in s.weights do
				local down = w.body ~= nil
				for _, p in here do
					if flat(p.at, w.at) <= K.reach and math.abs(p.at.Y - w.at.Y) < 9 then
						down = true
					end
				end
				if down ~= w.on then
					w.on = down
					w.glow.Transparency = if down then 0 else 0.35
					w.line.Transparency = if down then 0.1 else 0.7
					w.lamp.Brightness = if down then 2.6 else 1.2
					tween(w.plate, { CFrame = CFrame.new(w.at + V3(0, if down then 0.28 else 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2) }, 0.15)
					cue(inst, "press", { at = v3t(w.at + V3(0, 1, 0)), on = down })
				end
				on += if down then 1 else 0
			end
			s.held = math.max(s.held or 0, on)
			if through or on >= 2 or now - s.since > K.give then
				s.lock = true
			end
			-- (nobody at the weights, and somebody leaning on the door: it can be lifted by hand too, and that hurts)
			if not s.lock and shoulder and on == 0 and s.h <= 0 and now - s.since > K.heave[1] then
				if not s.heaves then
					s.heaves = now
					cue(inst, "heave", { at = v3t(shoulder.at), secs = K.heave[2] })
				elseif now - s.heaves >= K.heave[2] then
					s.lock, s.forced = true, true
					X.knock(inst, shoulder.player, K.heave[3])
				end
			elseif s.heaves then
				s.heaves = nil
			end
			local goal = if s.lock then K.all elseif on == 1 then K.one else 0
			local h = s.h
			if goal > h then
				h = math.min(goal, h + K.up * dt)
			elseif goal < h and not under then
				h = math.max(goal, h - K.down * dt)
			end
			local way = if h > s.h then 1 elseif h < s.h then -1 else 0
			if way ~= 0 then
				for _, p in s.parts do
					tween(p.part, { CFrame = s.frame * CFrame.new(0, h, 0) * p.off }, dt * 1.1)
				end
				for _, w in s.weights do
					tween(w.stone, { CFrame = s.frame * w.hang * CFrame.new(0, -h * 0.75, 0) }, dt * 1.1)
				end
			end
			local foot = v3t((s.frame * CFrame.new(0, 1, 3)).Position)
			if way ~= (s.way or 0) then
				s.way = way
				if way ~= 0 then
					cue(inst, "grind", { at = foot, up = way > 0 })
				elseif h <= 0 then
					cue(inst, "thud", { at = foot })
				end
			end
			s.h = h
			if s.lock and h >= K.all then
				s.done, s.openAt = true, now - s.since
				cue(inst, "open", { at = v3t((s.frame * CFrame.new(0, 12, 3)).Position) })
				for _, w in s.weights do
					w.glow.Transparency, w.line.Transparency = 0, 0.1
				end
			end
		end,
	}

	-- ── THE STONE ──
	-- (its lane in a hall: from one end of a line through its way on to the first thing in the way, or the wall)
	local function lane(L: any, from: Vector3, dir: Vector3, most: number): number
		local r = T.stone.width / 2 - 0.5
		local d = 0
		while d < most do
			local p = from + dir * (d + 2)
			if clear(L, p) < r or not inside(L, p, 1) then
				return d
			end
			d += 2
		end
		return most
	end
	G.stone = {
		place = function(inst: any): (any?, string?)
			local best, bestLen = nil, T.stone.least
			for i = 1, #inst.rooms - 2 do
				local a, b = inst.rooms[i], inst.rooms[i + 1]
				if not plainHall(inst, i + 1) or a.kind ~= "halls" or not a.layout.exitCF or math.abs(a.layout.floorY - b.layout.floorY) > 0.5 then
					continue
				end
				local out = a.layout.exitCF.LookVector
				local door = wayOn(a.layout).Position
				-- (back from the way on into the first cell, as far as it is free; then on across the second)
				local back = lane(a.layout, door - out * 3, -out, if math.abs(out.X) > 0.5 then a.layout.size.X else a.layout.size.Y)
				local way = V3(b.layout.near.X, b.layout.floorY, b.layout.near.Z)
				local on = lane(b.layout, way + out * 5, out, if math.abs(out.X) > 0.5 then b.layout.size.X else b.layout.size.Y)
				if back >= 24 and on + 5 >= bestLen and b.layout.nearCF and b.layout.nearCF.LookVector:Dot(out) > 0.9 then
					best, bestLen = { room = b, from = door - out * (back + 1), way = way, dir = out, first = (way - door).Magnitude + back + 1, on = on + 5 }, on + 5
				end
			end
			return best, "no two cells with a free lane through both"
		end,
		tick = function(inst: any, s: any, now: number)
			local K = T.stone
			if not s.at then
				if awake(s.room) then
					s.at = now + K.after
				elseif s.room.state == "cleared" then
					s.done = true
				end
				return
			end
			if not s.rolls and now >= s.at then
				s.rolls = now + K.warn
				local total = s.first + s.on
				cue(inst, "stone", { at = v3t(s.from), to = v3t(s.way + s.dir * s.on), wait = K.warn, secs = total / K.speed, r = K.width / 2 })
				-- (red all along its lane, each length of it for as long as the stone needs to get there)
				s.hits = {}
				local struck = {} -- (once over anybody, however far they run along it)
				local d = 0
				while d < total - 4 do
					local len = math.min(34, total - d)
					local after = K.warn + (d + len / 2) / K.speed
					X.mark(inst, "line", s.from + s.dir * d, { dir = s.dir, length = len, width = K.width, source = "hazard", most = K.most, struck = struck }, after, X.dmg(inst) * K.dmg)
					table.insert(s.hits, { at = now + after, from = d, to = d + len })
					d += len
				end
			end
			for _, h in s.hits or {} do
				if not h.gone and now >= h.at then
					h.gone = true
					for _, m in alive(s.room) do
						local off = posOf(m) - s.from
						local along, side = off:Dot(s.dir), math.abs(off:Dot(V3(-s.dir.Z, 0, s.dir.X)))
						if along >= h.from - 3 and along <= h.to + 3 and side <= K.width / 2 + (m.def.size or 1) then
							s.crushed = (s.crushed or 0) + 1
							crush(inst, m, K.share, K.big, nearestTo(inst, posOf(m)))
							stagger(m, now, 1.4)
						end
					end
				end
			end
			if s.rolls and now >= s.rolls + (s.first + s.on) / K.speed + 0.5 then
				s.done = true
			end
		end,
	}

	-- ── THE DOORKEEPER ──
	G.keeper = {
		place = function(inst: any): (any?, string?)
			local groups = inst.layout.groups
			local list = {}
			for _, group in groups or {} do
				for _, r in inst.rooms do
					local L = r.layout
					local door = group.doors and #group.doors == 1 and group.doors[1]
					if door and L.exitCF and not L.wing and (L.height or 0) >= 38 and flat(door.CFrame.Position, L.exitCF.Position) < 6 then
						table.insert(list, { group = group, room = r, frame = wayOn(L) })
						break
					end
				end
			end
			return if #list > 0 then { room = list[1].room, keepers = list } else nil, "no hub with one great door"
		end,
		build = function(inst: any, s: any)
			local stone, darker, glow = rgb(112, 106, 114), rgb(82, 77, 86), rgb(255, 176, 84)
			for _, k in s.keepers do
				local f = k.frame
				k.shown, k.move = 0, {}
				local function put(name: string, size: Vector3, x: number, y: number, z: number, color: Color3, turn: CFrame?, o: any?): BasePart
					return part(inst, name, size, f * CFrame.new(x, y, z) * (turn or CFrame.identity), color, if o and o.neon then M.Neon else M.Slate, o)
				end
				local A = CFrame.Angles
				-- the head, over the arch: a brow, cheeks, a nose, a jaw that rests on the lintel, a crown of slabs
				put("KeeperHead", V3(15, 12, 5), 0, 27.5, 3.4, stone, nil, { shadow = true })
				put("KeeperBrow", V3(15.6, 2.6, 7), 0, 30.4, 4.2, darker, A(math.rad(-10), 0, 0))
				put("KeeperNose", V3(2.6, 5, 2.6), 0, 26.8, 6.6, darker, A(math.rad(-9), 0, 0))
				put("KeeperJaw", V3(11, 3.4, 6.4), 0, 21.4, 4.2, darker)
				put("KeeperLip", V3(6.4, 0.9, 1), 0, 23.4, 6.5, darker)
				for side = -1, 1, 2 do
					put("KeeperCheek", V3(3, 7.4, 5.8), side * 6.6, 25, 4, darker, A(0, 0, math.rad(side * 6)))
					put("KeeperEar", V3(2, 5, 3.4), side * 8.4, 27.6, 3, stone)
					put("KeeperShoulder", V3(9, 6.4, 6), side * 14.4, 19.6, 3.4, stone, A(0, 0, math.rad(side * -14)), { shadow = true })
				end
				for i = -2, 2 do
					put("KeeperCrown", V3(2.6, 5.4 - math.abs(i), 3.4), i * 3, 35 - math.abs(i) * 0.7, 3.6, darker, A(0, 0, math.rad(i * -5)))
				end
				k.eyes = {}
				for side = -1, 1, 2 do
					put("KeeperSocket", V3(4, 2.2, 1), side * 3.6, 28, 5.7, rgb(28, 25, 30))
					table.insert(k.eyes, put("KeeperEye", V3(2.8, 1, 0.7), side * 3.6, 28, 6.2, rgb(70, 60, 58), A(0, 0, math.rad(side * -6))))
				end
				-- the arms and the two hands across the way: these are what moves
				for side = -1, 1, 2 do
					local function limb(name: string, size: Vector3, x: number, y: number, z: number, color: Color3, turn: CFrame?)
						local base = CFrame.new(side * x, y, z) * (turn or CFrame.identity)
						table.insert(k.move, { part = part(inst, name, size, f * base, color, M.Slate, { shadow = name == "KeeperHand" }), base = base, side = side })
					end
					limb("KeeperArm", V3(4.8, 12, 4.8), 12.6, 13.4, 4.4, stone, A(0, 0, math.rad(side * -20)))
					limb("KeeperWrist", V3(5.6, 2, 5.6), 10.4, 8.4, 4.6, darker, A(0, 0, math.rad(side * -20)))
					limb("KeeperHand", V3(6.4, 6, 3), 6.2, 7.6, 4.6, stone, A(0, 0, math.rad(side * -8)))
					for i = 0, 3 do
						limb("KeeperFinger", V3(5.4, 1.35, 2.2), 2.7, 5.4 + i * 1.6, 5, if i % 2 == 0 then darker else stone, A(0, 0, math.rad(side * (i - 1.5) * 5)))
					end
				end
				k.glow = glow
			end
		end,
		tick = function(inst: any, s: any, _now: number)
			local all = true
			for _, k in s.keepers do
				local g = k.group
				local done = math.min(g.done or 0, g.need)
				-- (the hub's own hall counts: it stirs from the first thing done in it)
				if done > k.shown then
					k.shown = done
					local share = done / g.need
					local open = share >= 1
					local secs = if open then 1.6 else 1.1
					for _, l in k.move do
						-- (a little up and apart for each wing; at the last, right off the door and out to its sides)
						local up, out, turn = share * 3.2, share * 2.2, share * 6
						if open then
							up, out, turn = 7.5, 11, 24
						end
						tween(l.part, { CFrame = k.frame * CFrame.new(l.side * out, up, if open then 0.8 else 0) * l.base * CFrame.Angles(0, 0, math.rad(l.side * -turn)) }, secs, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
					end
					for i, eye in k.eyes do
						if open or share >= i / 2 - 0.01 or i == 1 then
							eye.Material, eye.Color = M.Neon, k.glow
							if not eye:FindFirstChildOfClass("PointLight") then
								lamp(eye, k.glow, 26, 1.6)
							end
							if open then
								eye.Color = rgb(255, 226, 150)
								tween(eye, { Size = V3(3.6, 1.7, 0.9) }, 0.3);
								(eye:FindFirstChildOfClass("PointLight") :: PointLight).Brightness = 3
							end
						end
					end
					cue(inst, if open then "wake" else "stir", { at = v3t((k.frame * CFrame.new(0, 26, 6)).Position), foot = v3t((k.frame * CFrame.new(0, 1, 5)).Position), k = done, of = g.need })
				end
				all = all and k.shown >= g.need
			end
			s.done = all
		end,
	}

	-- ── THE STAR ──
	G.star = {
		place = function(inst: any): any?
			local group = inst.layout.groups and inst.layout.groups[1]
			if inst.layout.kind == "field" and group then
				-- (into whichever ground is being fought for when half of them are done)
				return { group = group, half = math.max(1, math.floor(group.need / 2)) }
			end
			return H.middle(inst)
		end,
		tick = function(inst: any, s: any, now: number)
			local K = T.star
			if not s.at then
				if s.group and (s.group.done or 0) < s.half then
					return
				end
				for i, r in inst.rooms do
					if awake(r) and (s.group and plainHall(inst, i) or r == s.room) and #alive(r) > 0 then
						s.room, s.at = r, now + K.after
						break
					end
				end
				if not s.at and inst.rooms[#inst.rooms].state == "active" then
					s.done = true -- (they went past it)
				end
				return
			end
			local L = s.room.layout
			if not s.lands then
				if s.room.state ~= "active" then
					s.at = nil -- (over before it came: the next ground, then)
					s.done = not s.group
					return
				elseif now >= s.at then
					local mid, n = V3(0, 0, 0), 0
					for _, m in alive(s.room) do
						mid += posOf(m)
						n += 1
					end
					mid = if n > 0 then mid / n else L.center
					local best, bd = nil, math.huge
					for _, p in L.spawns do
						local d = flat(p, mid) + (if clear(L, p) < 7 then 200 else 0)
						if d < bd then
							best, bd = p, d
						end
					end
					s.spot = V3((best :: Vector3).X, L.floorY, (best :: Vector3).Z)
					s.lands = now + K.warn
					X.mark(inst, "circle", s.spot, { radius = K.radius, source = "hazard", most = K.most }, K.warn, X.dmg(inst) * K.dmg)
					cue(inst, "star", { at = v3t(s.spot), up = (L.height or 40) - 1, secs = K.warn, open = X.outdoors(inst, s.room) })
				end
				return
			end
			if now >= s.lands and not s.done then
				s.done = true
				for _, m in alive(s.room) do
					if flat(posOf(m), s.spot) <= K.radius + (m.def.size or 1) then
						s.crushed = (s.crushed or 0) + 1
						crush(inst, m, K.share, K.big, nearestTo(inst, s.spot))
						stagger(m, now, 1.6)
					end
				end
				-- (what's left of it: five shards in the ground, a broken ring of rock, and its light)
				local pale, deep = rgb(176, 226, 255), rgb(112, 176, 255)
				for k = 0, 4 do
					local a = k * math.pi * 2 / 4
					local tilt = if k == 0 then CFrame.Angles(0.08, 0, 0.1) else CFrame.Angles(0, a, 0) * CFrame.Angles(0.5, 0, 0)
					local h = if k == 0 then 18 else 11 - k * 0.8
					local shard = part(inst, "StarShard", V3(h * 0.3, h, h * 0.3), CFrame.new(s.spot) * tilt * CFrame.new(0, h / 2 - 1, 0), if k % 2 == 0 then pale else deep, M.Neon, { role = "crystal_shard", clear = 0.05 })
					if k == 0 then
						lamp(shard, rgb(150, 205, 255), 54, 3)
						shard:SetAttribute("StarHeart", true)
					end
				end
				for k = 1, 9 do
					local a = k * math.pi * 2 / 9
					local size = 2.8 + (k * 7 % 5) * 0.6
					part(inst, "StarRim", V3(size * 1.3, size, size), CFrame.new(s.spot + V3(math.cos(a) * 9.6, size * 0.22, math.sin(a) * 9.6)) * CFrame.Angles(0.4, -a, 0.3), rgb(88, 84, 92), M.Slate, { role = "rock_mass" })
				end
				cue(inst, "land", { at = v3t(s.spot), r = K.radius })
				if X.crystals then
					X.crystals(inst, s.spot, K.crystals, L.floorY)
				end
			end
		end,
	}

	-- (a hall of the way's middle, one with nothing else of its own going on if there is one)
	function H.middle(inst: any): any?
		local best, score = nil, math.huge
		for i, r in inst.rooms do
			if plainHall(inst, i) and not r.layout.chasms and not (r.task and inst.goal and inst.goal.id == "fall") then
				local s = math.abs(i - (#inst.rooms + 1) / 2) + (if r.task then 3 else 0) + (if r.turn then 1.5 else 0) + (if i == 1 then 1 else 0) + (if r.event == "hazard" then 4 else 0)
				if s < score then
					best, score = r, s
				end
			end
		end
		return best and { room = best }
	end
	local function box(L: any): any
		return { at = v3t(V3(L.center.X, L.floorY, L.center.Z)), size = { L.size.X, L.height or 40, L.size.Y } }
	end
	-- what a hall does for as long as it's fought in: begun a moment after it wakes, over with the last of them
	local function running(inst: any, s: any, now: number, K: any): boolean
		if not s.t0 then
			if awake(s.room) then
				s.t0 = now + K.after
			elseif s.room.state == "cleared" then
				s.done = true
			end
			return false
		end
		if s.room.state ~= "active" then
			s.done = true
			if s.on then
				cue(inst, "over", box(s.room.layout))
			end
			return false
		end
		return now >= s.t0
	end

	-- ── THE LIFT ──
	G.lift = {
		place = function(inst: any): any?
			return H.middle(inst)
		end,
		tick = function(inst: any, s: any, now: number)
			local K = T.lift
			if not running(inst, s, now, K) then
				return
			end
			-- (told again every few seconds: whoever comes in late is in a lift too)
			if now >= (s.beatAt or 0) then
				s.on, s.beatAt = true, now + K.beat
				s.next = s.next or now + K.every
				local d = box(s.room.layout)
				d.since = now - s.t0
				cue(inst, "lift", d)
			end
			if now >= s.next then
				s.next = now + K.every
				s.jolts = (s.jolts or 0) + 1
				cue(inst, "jolt", box(s.room.layout))
				for _, m in alive(s.room) do
					stagger(m, now, K.stop)
				end
			end
		end,
	}

	-- ── THE FLOOD ──
	G.flood = {
		place = function(inst: any): any?
			return H.middle(inst)
		end,
		tick = function(inst: any, s: any, now: number)
			local K = T.flood
			if not running(inst, s, now, K) then
				return
			end
			local L = s.room.layout
			if now >= (s.beatAt or 0) then
				s.on, s.beatAt = true, now + K.beat
				s.next = s.next or now + K.every
				local d = box(L)
				d.since, d.rise, d.high = now - s.t0, K.rise, K.high
				cue(inst, "flood", d)
			end
			-- (the wave itself, on whoever is in the water as it goes by: off the ground it runs under them)
			local w = s.wave
			for _, p in if w then people(inst) else {} do
				local along = (L.size.Y / 2 - 4 - w.way * (p.at.Z - L.center.Z)) / (L.size.Y - 8)
				local when = w.from + math.clamp(along, 0, 1) * K.cross
				if p.at.Y - L.floorY - 3 > K.over then
					w.up[p.player] = now
				end
				if now >= when and not w.past[p.player] then
					w.past[p.player] = true
					if now - (w.up[p.player] or 0) > 0.3 then
						s.caught = (s.caught or 0) + 1
						X.knock(inst, p.player, K.most)
					end
				end
			end
			if w and now > w.from + K.cross + 0.5 then
				s.wave = nil
			end
			if now >= s.next then
				s.next = now + K.every
				s.jolts = (s.jolts or 0) + 1
				local way = if s.jolts % 2 == 1 then 1 else -1
				local d = box(L)
				d.way, d.wait, d.secs = way, K.swell, K.cross
				cue(inst, "wave", d)
				s.wave = { from = now + K.swell, way = way, up = {}, past = {} }
				local by = nearestTo(inst, L.center)
				for _, m in alive(s.room) do
					crush(inst, m, K.share, K.share * 0.5, by)
					stagger(m, now, K.stop)
				end
			end
		end,
	}

	-- ── what else can be a weight ──
	function H.crateAt(c: any): CFrame
		local p = c.to - c.dir * c.left
		return CFrame.lookAt(V3(p.X, c.y, p.Z), V3(p.X, c.y, p.Z) + c.dir)
	end
	function H.pressed(inst: any, w: any, by: string)
		w.body = by
	end
	-- (a crate goes ahead of whoever walks into its back, and stays where it is once it's on the weight)
	function H.crate(inst: any, s: any, here: { any }, dt: number)
		local c = s.crate
		if not c or c.left <= 0 or s.weights[c.k].body then
			return
		end
		local K = T.weights
		local at = (H.crateAt(c) :: CFrame).Position
		local half = K.crate / 2
		local pushed, stop = false, false
		for _, w in here do
			local off = V3(w.at.X - at.X, 0, w.at.Z - at.Z)
			local along, across = off:Dot(c.dir), math.abs(off:Dot(V3(-c.dir.Z, 0, c.dir.X)))
			if math.abs(w.at.Y - s.room.layout.floorY) < 8 and across < half + 1 then
				if along < 0 and along > -(half + 2.4) then
					pushed = true
				elseif along >= 0 and along < half + 1.6 then
					stop = true -- (somebody stands before it)
				end
			end
		end
		if not pushed or stop then
			if c.moving then
				c.moving = false
			end
			return
		end
		if not c.moving then
			c.moving = true
			cue(inst, "push", { at = v3t(at) })
		end
		c.left = math.max(0, c.left - K.push * dt)
		local cf = H.crateAt(c)
		tween(c.part, { CFrame = cf }, dt * 1.1)
		for _, b in c.bands do
			tween(b.part, { CFrame = cf * CFrame.new(0, b.y, 0) }, dt * 1.1)
		end
		c.block.x, c.block.z = cf.Position.X, cf.Position.Z
		if c.left <= 0 then
			H.pressed(inst, s.weights[c.k], "crate")
		end
	end
	-- (whatever falls on a weight stays on it)
	function H.bodies(inst: any, s: any, room: any)
		s.near = s.near or {}
		for m, k in s.near do
			if X.hp(m) <= 0 or not table.find(room.monsters or {}, m) then
				s.near[m] = nil
				local w = s.weights[k]
				if not w.body then
					H.pressed(inst, w, "body")
					if not Show.BONELESS[inst.theme] then
						part(inst, "WeightRemains", V3(5.4, 1.8, 5.4), CFrame.new(w.at + V3(0, 1.5, 0)) * CFrame.Angles(0, k * 2, 0), rgb(214, 204, 184), M.SmoothPlastic, { role = "bone_pile" })
					end
				end
			end
		end
		for _, m in alive(room) do
			local p = posOf(m)
			s.near[m] = nil
			for k, w in s.weights do
				if flat(p, w.at) <= T.weights.reach + 1.4 then
					s.near[m] = k
				end
			end
		end
	end

	-- ── THE RAMP TO THE BOSS ──
	G.ramp = require(script.Parent:WaitForChild("DungeonRamp")).install(X, { part = part, lamp = lamp, people = people, cue = cue, v3t = v3t })

	-- (nothing, or what was in its way)
	function H.place(inst: any, force: string?): string?
		local id = force or Show.idFor(inst.layout.kind, inst.theme, X.outdoors(inst, nil))
		if not id then
			return "not one of the seven"
		end
		local s, why = G[id].place(inst)
		if not s and not force then
			-- (its halls have no room for its own: a floor that sinks, or a star under an open sky)
			id = Show.idFor("descent", inst.theme, X.outdoors(inst, nil)) :: string
			s = G[id].place(inst)
		end
		if not s then
			return why or "no hall for it"
		end
		s.id = id
		inst.show = s
		if G[id].build then
			local ok, err = pcall(G[id].build, inst, s)
			if not ok then
				warn("[DungeonShow] " .. tostring(err))
				H.clear(inst)
				return tostring(err)
			end
		end
		return nil
	end
	-- (gone, whatever state it was in: the way on is never left shut)
	function H.clear(inst: any)
		inst.show = nil
		for _, p in inst.layout.model:GetChildren() do
			if p:GetAttribute("Show") then
				p:Destroy()
			end
		end
	end
	function H.tick(inst: any, now: number, dt: number)
		local s = inst.show
		if not s or s.done or inst.done then
			return
		end
		local ok, err = pcall(G[s.id].tick, inst, s, now, dt)
		if not ok then
			warn("[DungeonShow] " .. tostring(err))
			H.clear(inst)
		end
	end
	return H
end

return Show
