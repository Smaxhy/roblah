--[[
	THE CITY'S PEOPLE LIVE WHERE YOU ARE (BitLeveling, server). Seventy people spread over the whole city
	were nobody: one in two minutes came past you, and none of them looked up. Nobody is added here; the
	same people are about the players now, and have something to do.

	  THE CIRCLE   whoever walks far from everybody comes round a corner near one of you: most in the
	               shopping streets, fewer at night and in the rain
	  ERRANDS      a bench, a stall and its queue, a chat by a door, a shop window, the bus, the drinks
	               machine, a broom before opening; and on the way a phone, a book or a bun
	  YOU          heads turn as you pass, the more the higher your rank; they step aside for somebody
	               who runs or has a weapon out
	  A GATE       they look up first, then do what their nature says (Npcs.react), and those further
	               off stop to see it; whoever comes out of one is seen, and they know what rank it was
	  RAIN         umbrellas; the others stand under an awning till it's over
	  WORDS        one line near you every 20 to 40 seconds, about what is so (server/HunterLive/NpcLines)

		StreetLife.install(L) -> X        L = { S, Npcs, Map, walking, lifeOf, rankOf, incidents }
		X.step(now)                       (HunterLive's beat, four times a second: each thing in its turn)
		X.turn(c, now) -> boolean         Npcs.stepCivilians, for each one who walks: true, it is seen to
		X.drop(c)                         what they were doing is over: they run, they were hit, they go
		X.opened(pos, radius)             a Gate opened: those further off stop to look (Npcs.react)
		X.gateEnd(inst, outcome)          a walked Gate ended: "won", "fled", "lost"
		X.spare("seat" | "shop", from, near, far, look?)   a place kept for somebody with a story
	A person: c.plan = { kind, at, face, doing, hands?, phase "go" | "do", till }, c.act = what the plan is
	(tests read it). On the body: Doing, Hands, SeatY, LookAt (client/NpcPoses draws them).
	No window, no sound, no alert, and nothing to press.
]]
local Players = game:GetService("Players")

local StreetLife = {
	NEAR = 150, -- the circle round each player
	FAR = 225, -- further than this from everybody: free to be somewhere else
	HIDDEN = 165, -- so far off they may just be there; nearer only behind a corner
	STILL = 0.55, -- the share of them who stand, sit or queue (the others walk)
	LINE = { 20, 40 }, -- seconds between two lines near one player
	SPEAK = 34, -- how near somebody must be to be heard
}
-- how many are about in a place, by how busy it is (Map.DISTRICTS.busy: 1 to 3)
function StreetLife.want(busy: number, hour: number, rain: boolean): number
	local n = 7 + 7 * busy
	n *= if hour >= 22 or hour < 5 then 0.36 elseif hour < 6.5 or hour >= 20 then 0.66 else 1
	return math.floor(n * (if rain then 0.75 else 1) + 0.5)
end

local function flat(a: Vector3, b: Vector3): number
	local x, z = a.X - b.X, a.Z - b.Z
	return math.sqrt(x * x + z * z)
end

function StreetLife.install(L: any): any
	local S, Npcs, Map, walking = L.S, L.Npcs, L.Map, L.walking
	local City = require(script.Parent:WaitForChild("CityLife")) :: any
	local Talk = require(script.Parent:WaitForChild("NpcTalk")) :: any
	local Lines = (require(script.Parent:WaitForChild("NpcLines")) :: any).street
	local rng = Random.new()
	local X: any = { here = {}, count = { moved = 0, plans = 0, looks = 0, aside = 0, lines = 0 } }
	local mine: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any -- [player]

	local function chance(p: number): boolean
		return rng:NextNumber() < p
	end
	local function serverNow(): number
		return workspace:GetServerTimeNow()
	end

	-- ══ THE PLACES ══ found once, when somebody first walks here: [cell] = { place }
	local CELL = 60
	local places: { [string]: { any } } = nil :: any
	local ways: { [string]: { number } } = {}
	local function key(x: number, z: number): string
		return math.floor(x / CELL) .. ":" .. math.floor(z / CELL)
	end
	local function put(p: any)
		local k = key(p.at.X, p.at.Z)
		places[k] = places[k] or {}
		p.used = {}
		table.insert(places[k], p)
	end
	local function survey()
		places = {}
		for _, shop in Map.shops or {} do
			local dir = shop.dir
			put({ type = "shop", at = shop.door + dir * 3, door = shop.door, dir = dir, side = Vector3.new(-dir.Z, 0, dir.X) })
		end
		for _, s in Map.seats or {} do
			-- (a park bench's back is at +Z, or turned a quarter: they face the other way)
			local face = if s.alongX then Vector3.new(0, 0, -1) else Vector3.new(-1, 0, 0)
			put({ type = "seat", at = s.at, dir = face, side = Vector3.new(-face.Z, 0, face.X), y = s.y or 1.3, bus = s.bus, half = if s.bus then 2.2 else 3.2, deep = if s.bus then 0.6 else 1.5 })
		end
		for _, s in Map.stalls or {} do
			put({ type = "stall", at = s.at, dir = s.dir, side = Vector3.new(-s.dir.Z, 0, s.dir.X), queue = {} })
		end
		for _, s in Map.vendings or {} do
			put({ type = "drinks", at = s.at, dir = s.dir, side = Vector3.new(-s.dir.Z, 0, s.dir.X) })
		end
		for i, w in Map.waypoints do
			local k = key(w.X, w.Z)
			ways[k] = ways[k] or {}
			table.insert(ways[k], i)
		end
	end
	local function around(of: any, at: Vector3, r: number, fn: (any) -> ())
		local n = math.ceil(r / CELL)
		local cx, cz = math.floor(at.X / CELL), math.floor(at.Z / CELL)
		for x = cx - n, cx + n do
			for z = cz - n, cz + n do
				for _, p in of[x .. ":" .. z] or {} do
					fn(p)
				end
			end
		end
	end

	-- ══ WHO IS ABOUT ══ once a beat: every player who is outside, every one of the street's people
	local folk: { any } = {} -- { c, at, gap (to the nearest player), who (that player) }
	local function lookRound(now: number)
		local here = {}
		for player, w in walking do
			local ch = player.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if root and not w.dungeon and not ch:GetAttribute("AtHome") then
				local at = root.CFrame.Position
				if math.abs(at.X) < Map.WALL and math.abs(at.Z) < Map.WALL and at.Y > -24 and at.Y < 60 then
					local m = mine[player]
					if not m then
						m = { at = at, t = now, speed = 0, line = now + 9 }
						mine[player] = m
					end
					local dt = now - m.t
					if dt > 0.05 then
						local v = flat(at, m.at) / dt
						m.speed = if v < 90 then m.speed + (v - m.speed) * 0.6 else 0
						m.at, m.t = at, now
					end
					local session = S.sessions[player]
					local look = root.CFrame.LookVector
					m.player, m.ch, m.w = player, ch, w
					m.look = Vector3.new(look.X, 0, look.Z)
					m.rank = math.clamp(tonumber(session and L.rankOf(session)) or 1, 1, 6)
					m.armed = ch:GetAttribute("WeaponBase") ~= nil and ch:GetAttribute("Sheathed") ~= true
					m.fights = now - (w.lastAttack or -1e9) < 7
					m.grand = (tonumber(ch:GetAttribute("FormTier")) or 0) >= 2 -- (server/HunterLive/CrownStreet has words for them)
					table.insert(here, m)
				end
			end
		end
		X.here = here
		folk = {}
		for _, c in Npcs.civilians do
			local root = c.model.PrimaryPart
			if root and c.model.Parent and c.hum.Health > 0 then
				local at = root.CFrame.Position
				local gap, who = math.huge, nil
				for _, m in here do
					local d = flat(at, m.at)
					if d < gap then
						gap, who = d, m
					end
				end
				table.insert(folk, { c = c, at = at, gap = gap, who = who })
			end
		end
	end
	local function free(c: any): boolean
		return c.state == "walk" and not c.plan and not c.evac and not c.near and not c.called
	end

	-- ══ WHAT THEY DO ══
	local function hands(c: any, what: string?)
		if c.hands ~= what then
			c.hands = what
			c.model:SetAttribute("Hands", what)
		end
	end
	local function lookAt(c: any, at: any, till: number)
		c.lookAt, c.lookTill = at, till
		c.model:SetAttribute("LookAt", at)
	end
	function X.once(c: any, pose: string)
		c.model:SetAttribute("ActionPose", pose)
		c.model:SetAttribute("ActionAt", serverNow())
	end
	local function go(c: any, to: Vector3, now: number)
		-- (told once, and again every three seconds: a MoveTo gives up after eight)
		if c.goTo == nil or flat(c.goTo, to) > 0.4 or now - (c.goT or 0) > 3 then
			c.goTo, c.goT = to, now
			c.hum:MoveTo(to)
		end
	end
	X.go = go
	local function loose(c: any)
		local root = c.model.PrimaryPart
		if c.held and root then
			c.held = nil
			root.Anchored = false
			pcall(function()
				root:SetNetworkOwner(nil)
			end)
		end
	end
	function X.drop(c: any)
		local p = c.plan
		if not p then
			return
		end
		c.plan, c.act, c.goTo = nil, nil, nil
		c.model:SetAttribute("Doing", nil)
		if p.place then
			for slot, who in p.place.used do
				if who == c then
					p.place.used[slot] = nil
				end
			end
			local q = p.place.queue
			local i = q and table.find(q, c)
			if i then
				table.remove(q, i)
				-- (the next in the line move up)
				for k = i, #q do
					local o = q[k].plan
					if o then
						o.at, o.phase, o.k = X.queueAt(p.place, k), "go", k
						o.giveUp = os.clock() + 12
						loose(q[k])
					end
				end
			end
		end
		hands(c, nil)
		loose(c)
		if p.with and p.with.plan and p.with.plan.with == c then
			p.with.plan.with = nil
			p.with.plan.till = math.min(p.with.plan.till or 0, os.clock() + 1.5)
		end
		c.rest = os.clock() + rng:NextNumber(14, 45)
	end
	-- there: they stand (or sit) as the place wants it, and nobody shoves them off it
	local function settle(c: any, p: any, now: number)
		local root = c.model.PrimaryPart
		p.phase, c.act = "do", p.kind
		p.till = p.till or now + p.for_
		c.hum:MoveTo(root.CFrame.Position)
		c.goTo = nil
		local y = root.CFrame.Position.Y
		local at = Vector3.new(p.at.X, y, p.at.Z)
		if flat(at, root.CFrame.Position) > 2.4 then
			at = root.CFrame.Position
		end
		root.Anchored = true
		c.held = true
		root.CFrame = CFrame.lookAt(at, at + p.face)
		if p.y then
			c.model:SetAttribute("SeatY", p.y)
			c.model:SetAttribute("SeatBack", p.back)
		end
		c.model:SetAttribute("DoingK", p.k)
		c.model:SetAttribute("DoingAt", serverNow())
		c.model:SetAttribute("Doing", p.doing)
		hands(c, p.hands)
		Npcs.animate(c.model, "idle")
	end
	local function plan(c: any, p: any, now: number): any
		c.plan = p
		p.phase = "go"
		p.giveUp = now + flat(c.model.PrimaryPart.CFrame.Position, p.at) / 4 + 5
		X.count.plans += 1
		return p
	end
	-- they stop where they are, for a moment, and look at something
	function X.gaze(c: any, at: Vector3, seconds: number, doing: string?, once: string?, after: number?)
		if c.plan and c.plan.phase == "do" then
			if c.plan.kind ~= "gaze" then
				lookAt(c, at + Vector3.new(0, 2, 0), os.clock() + seconds)
			end
			return
		end
		X.drop(c)
		local now = os.clock()
		local root = c.model.PrimaryPart
		local pos = root.CFrame.Position
		local face = Vector3.new(at.X - pos.X, 0, at.Z - pos.Z)
		if face.Magnitude < 0.5 then
			return
		end
		c.plan = { kind = "gaze", at = pos, face = face.Unit, doing = doing, for_ = seconds, phase = "go", giveUp = now + 9, once = once, wait = now + (after or 0) }
		lookAt(c, at + Vector3.new(0, 2, 0), now + seconds + (after or 0))
	end

	-- where the k-th in a stall's line stands: the first before the counter, the others beside
	function X.queueAt(place: any, k: number): Vector3
		return place.at + place.dir * (4.5 + 0.35 * (k - 1)) + place.side * (1.2 - 2.9 * (k - 1))
	end
	local function clear(from: Vector3, to: Vector3): boolean
		return Npcs.spotClear(to, 12) and Npcs.pathClear(from, to) and (Map.lineOpen == nil or Map.lineOpen(from, to, 0.6))
	end
	local PASTIME = { "phone", "phone", "read", "eat" }
	-- something to do for somebody who walks: the places near them, by the hour and the weather
	local function errand(q: any, now: number, rain: boolean, hour: number): boolean
		local c, at = q.c, q.at
		local best, bw = nil, 0
		around(places, at, 42, function(p)
			local d = flat(p.at, at)
			if d > 42 or d < 3 or p.kept then
				return
			end
			local w, how = 0, nil
			if p.type == "shop" then
				if rain then
					w, how = 5, "roof"
				elseif hour >= 6 and hour < 9.5 and not p.used.broom then
					w, how = 2.4, "sweep"
				elseif hour >= 9 and hour < 21 then
					local r = rng:NextNumber()
					how = if r < 0.45 then "window" elseif r < 0.7 then "lean" else "talk"
					w = 2
				else
					how = if chance(0.6) then "talk" else "lean"
					w = 1.2
				end
			elseif p.type == "seat" then
				w, how = (if rain and not p.bus then 0 elseif hour >= 22 or hour < 6 then 0.8 else 4.2), "sit"
			elseif p.type == "stall" then
				if hour >= 7 and hour < 23 then
					how = if p.used.seller then "queue" else "sell"
					w = if p.used.seller then (if #p.queue < 3 then 4 else 0) else 6
				end
			elseif p.type == "drinks" and not p.used.front then
				w, how = 1.4, "drink"
			end
			w *= rng:NextNumber()
			if w > bw and how then
				best, bw = { p = p, how = how }, w
			end
		end)
		if not best then
			return false
		end
		local p, how: string = best.p, best.how
		local o: any = { place = p, kind = how, k = 1 }
		local slot: any = how
		if how == "sit" then
			-- (one of three on a bench, two at the bus)
			local n = if p.bus then 2 else 3
			local s = rng:NextInteger(1, n)
			slot = nil
			for k = 0, n - 1 do
				local i = (s + k - 1) % n + 1
				if not p.used[i] then
					slot = i
					break
				end
			end
			if not slot then
				return false
			end
			o.at = p.at + p.side * ((slot - (n + 1) / 2) * p.half) + p.dir * (p.deep + 0.7)
			o.face, o.doing, o.y, o.back = p.dir, "bench", p.y, p.deep + 0.35
			o.hands = if chance(0.55) then PASTIME[rng:NextInteger(1, #PASTIME)] else nil
			o.for_ = rng:NextNumber(25, 70)
		elseif how == "queue" then
			o.k = #p.queue + 1
			o.at, o.face, o.doing, o.for_ = X.queueAt(p, o.k), -p.dir, "queue", 60
			slot = nil
		elseif how == "sell" then
			slot = "seller"
			o.at, o.face, o.doing, o.for_ = p.at - p.dir * 3.5, p.dir, "sell", rng:NextNumber(150, 280)
		elseif how == "drink" then
			slot = "front"
			o.at, o.face, o.doing, o.for_ = p.at + p.dir * 2.7, -p.dir, "press", rng:NextNumber(9, 14)
			o.next_ = { at = 2.2, doing = "drink", face = p.dir }
		elseif how == "roof" then
			local s = rng:NextInteger(-2, 2)
			slot = "r" .. s
			o.at, o.face, o.doing, o.for_ = p.door + p.dir * 2.1 + p.side * (s * 2.9), p.dir, if chance(0.5) then "warm" else "queue", rng:NextNumber(30, 80)
		elseif how == "sweep" then
			slot = "broom"
			o.at, o.face, o.doing, o.for_ = p.door + p.dir * 4 + p.side * 2, -p.side, "sweep", rng:NextNumber(20, 45)
		elseif how == "window" then
			local s = if chance(0.5) then 1 else -1
			slot = "w" .. s
			o.at, o.face, o.doing, o.for_ = p.door + p.dir * 2.6 + p.side * (s * 5.6), -p.dir, "window", rng:NextNumber(5, 12)
		elseif how == "lean" then
			o.at, o.face, o.doing, o.for_ = p.door + p.dir * 1.25 + p.side * 7.2, p.dir, "lean", rng:NextNumber(18, 50)
			o.hands = if chance(0.4) then "phone" else nil
		else -- (two who meet and talk)
			local other, od = nil, 60
			for _, f in folk do
				if f.c ~= c and free(f.c) and f.gap < StreetLife.NEAR then
					local d = flat(f.at, p.at)
					if d < od then
						other, od = f, d
					end
				end
			end
			local mid = p.door + p.dir * 5.4 - p.side * 6.5
			if not other or p.used.talk or not clear(at, mid) or not clear(other.at, mid) then
				return false
			end
			o.at, o.face, o.doing, o.for_ = mid + p.side * 1.45, -p.side, "talk", rng:NextNumber(22, 55)
			local b = { place = p, kind = "talk", k = 2, at = mid - p.side * 1.45, face = p.side, doing = "talk", for_ = o.for_, with = c }
			o.with = other.c
			p.used.talk = c
			plan(c, o, now)
			plan(other.c, b, now)
			return true
		end
		if (slot and p.used[slot]) or not clear(at, o.at) then
			return false
		end
		if slot then
			p.used[slot] = c
		end
		if how == "queue" then
			table.insert(p.queue, c)
		end
		plan(c, o, now)
		return true
	end

	-- A PLACE KEPT for somebody with a story to tell (server/HunterLive/LifePeople): a whole bench, or the
	-- spot by a shop's door, `near` to `far` from here, one the player is already looking at if there is
	-- one. Nobody of the street's own takes it till it's let go.
	--   -> { at (their feet), face, y?, back? (SeatY, SeatBack), let() } | nil
	function X.spare(what: string, from: Vector3, near: number, far: number, look: Vector3?): any
		if not places then
			survey()
		end
		local best, score = nil, math.huge
		around(places, from, far, function(p)
			local d = flat(p.at, from)
			if p.type ~= what or p.bus or p.kept or next(p.used) ~= nil or d < near or d > far then
				return
			end
			local to = p.at - from
			local s = d + (if look and to.X * look.X + to.Z * look.Z < 0 then 60 else 0)
			if s < score and Npcs.spotClear(p.at, 12) then
				best, score = p, s
			end
		end)
		if not best then
			return nil
		end
		local p = best
		p.kept = true
		local spot: any = { let = function()
			p.kept = nil
		end }
		if what == "seat" then
			spot.at, spot.face, spot.y, spot.back = p.at + p.dir * (p.deep + 0.7), p.dir, p.y, p.deep + 0.35
		else
			spot.at, spot.face = p.door + p.dir * 2.6 + p.side * 1.6, -p.dir
		end
		return spot
	end

	-- one of them, a quarter second on. true: this module has them, not the walking graph
	function X.turn(c: any, now: number): boolean
		local root = c.model.PrimaryPart
		if c.lookTill and now > c.lookTill then
			c.lookAt, c.lookTill = nil, nil
			c.model:SetAttribute("LookAt", nil)
		end
		local a = c.aside
		if a then
			if now < a.till then
				go(c, a.to, now)
				return true
			end
			c.aside, c.goTo = nil, nil
			c.hum.WalkSpeed = a.speed
		end
		local p = c.plan
		if not p then
			return false
		end
		if p.phase == "go" then
			if p.wait then
				-- (a moment before it reaches them)
				if now >= p.wait then
					p.wait = nil
					settle(c, p, now)
					if p.once then
						X.once(c, p.once)
					end
				end
				return true
			end
			local d = flat(root.CFrame.Position, p.at)
			if d < 1.1 or (d < 2.4 and now > p.giveUp - 3) then
				settle(c, p, now)
				if p.kind == "queue" then
					p.till = if p.k == 1 then now + rng:NextNumber(5, 9) else now + 60
				end
			elseif now > p.giveUp then
				X.drop(c)
			else
				go(c, p.at, now)
			end
			return true
		end
		local n = p.next_
		if n and now > p.till - p.for_ + n.at then
			p.next_ = nil
			root.CFrame = CFrame.lookAt(root.CFrame.Position, root.CFrame.Position + n.face)
			c.model:SetAttribute("DoingAt", serverNow())
			c.model:SetAttribute("Doing", n.doing)
		end
		if now > p.till or (p.kind == "talk" and not p.with) or (p.kind == "spar" and not p.with) then
			local bought = p.kind == "queue" and p.k == 1
			local after, face = p.after, p.face
			X.drop(c)
			if after then
				-- (hands on their knees, a moment, before they walk on)
				c.plan = { kind = "gaze", at = root.CFrame.Position, face = face, doing = after, for_ = rng:NextNumber(3.5, 6), phase = "go", giveUp = now + 9, wait = now, once = if chance(0.5) then "nod" else nil }
				return true
			end
			if bought then
				hands(c, "eat")
				c.handsTill = now + rng:NextNumber(18, 30)
			end
			Npcs.animate(c.model, "walk")
			return false
		end
		return true
	end

	-- ══ THE CIRCLE ══ two a second at most, from where nobody is to where somebody is
	local function hidden(at: Vector3): boolean
		for _, m in X.here do
			local d = flat(at, m.at)
			if d < 60 then
				return false
			end
			if d < StreetLife.HIDDEN and (Map.lineOpen == nil or Map.lineOpen(m.at, at, 0)) then
				return false
			end
		end
		return true
	end
	local function place(c: any, i: number, m: any, now: number)
		local w = Map.waypoints[i]
		local root = c.model.PrimaryPart
		local to = CFrame.lookAt(w + Vector3.new(0, 3.2, 0), Vector3.new(m.at.X, w.Y + 3.2, m.at.Z))
		if not pcall(function()
			c.model:PivotTo(to)
		end) then
			root.CFrame = to
		end
		c.wp, c.prevWp, c.target, c.goTo, c.home = i, nil, nil, nil, w
		-- (their first streets lead your way)
		c.toward, c.towardTill = m, now + 40
		c.rest = now + rng:NextNumber(0, 14)
		hands(c, nil)
		X.count.moved += 1
	end
	local function circle(now: number, rain: boolean, hour: number)
		local spare = {}
		for _, q in folk do
			if q.gap > StreetLife.FAR and free(q.c) and not q.c.aside then
				table.insert(spare, q)
			end
		end
		local taken = 0
		for _, m in X.here do
			local n = 0
			for _, q in folk do
				if flat(q.at, m.at) < StreetLife.NEAR and q.c.state ~= "down" then
					n += 1
				end
			end
			local d = Map.districtAt and Map.districtAt(m.at)
			m.want = StreetLife.want(d and d.busy or 1, hour, rain)
			-- (a street a Gate broke in: fewer people, or hardly any: server/HunterLive/CityOrder)
			if L.order and d and L.order.level(d.id) > 0 then
				m.want = math.max(1, math.floor(m.want * L.order.people(d.id) + 0.5))
				-- (who is too many goes home, one by one: away from here at the next corner)
				if n > m.want then
					for _, q in folk do
						if q.who == m and q.gap < StreetLife.NEAR and free(q.c) and not (q.c.away and now < (q.c.awayTill or 0)) then
							q.c.away, q.c.awayTill = m.at, now + 40
							break
						end
					end
				end
			end
			m.have = n
			-- (at once when you have just come: a street isn't empty for its first minute)
			local need = math.min(m.want - n, if n < m.want * 0.5 then 5 else 2)
			if need > 0 and #spare > 0 then
				local list = {}
				around(ways, m.at, StreetLife.NEAR, function(i)
					local g = flat(Map.waypoints[i], m.at)
					if g > 62 and g < StreetLife.NEAR + 25 then
						table.insert(list, i)
					end
				end)
				for _ = 1, need * 6 do
					if need <= 0 or #spare == 0 or #list == 0 then
						break
					end
					local i = list[rng:NextInteger(1, #list)]
					local at = Map.waypoints[i]
					local open = Npcs.spotClear(at, 20) and hidden(at)
					for _, q in folk do
						open = open and flat(q.at, at) > 7
					end
					if open then
						local q = table.remove(spare, #spare)
						q.at, q.gap, q.who = at, flat(at, m.at), m
						place(q.c, i, m, now)
						need -= 1
						taken += 1
					end
				end
			end
		end
		return taken
	end
	-- the ones who walk get something to do, or something in their hands
	local function errands(now: number, rain: boolean, hour: number)
		for _, m in X.here do
			local still, all, who = 0, 0, {}
			for _, q in folk do
				if q.who == m and q.gap < StreetLife.NEAR then
					all += 1
					if q.c.plan then
						still += 1
					elseif free(q.c) and not q.c.aside and (q.c.rest or 0) < now then
						table.insert(who, q)
					end
				end
			end
			if #who > 0 and still < all * (if rain then 0.7 else StreetLife.STILL) then
				-- (two tries a second: the first streets fill fast)
				for _ = 1, if still < all * 0.25 then 3 else 1 do
					local i = rng:NextInteger(1, #who)
					local q = who[i]
					if q and free(q.c) and not errand(q, now, rain, hour) then
						q.c.rest = now + rng:NextNumber(3, 8)
					end
				end
			end
		end
		for _, q in folk do
			local c = q.c
			if c.hands and not c.plan and (now > (c.handsTill or 0) or (c.hands == "umbrella" and not rain)) then
				hands(c, nil)
			end
			if q.gap < StreetLife.FAR and not c.plan and c.state == "walk" and not c.hands then
				if rain and c.wet == nil then
					c.wet = chance(0.75)
				end
				if rain and c.wet then
					hands(c, "umbrella")
					c.handsTill = now + 1e6
				elseif not rain then
					c.wet = nil
					if chance(0.02) then
						hands(c, PASTIME[rng:NextInteger(1, #PASTIME)])
						c.handsTill = now + rng:NextNumber(14, 40)
					end
				end
			end
		end
	end

	-- ══ YOU ══ (E to S: how far off they notice, and how many do)
	local REACH = { 11, 13, 15, 18, 21, 24 }
	local NOTICE = { 0.55, 0.62, 0.72, 0.85, 1, 1 }
	local function you(now: number)
		for _, m in X.here do
			if m.fights then
				continue
			end
			for _, q in folk do
				local c = q.c
				if q.who ~= m or q.gap > REACH[m.rank] or c.state ~= "walk" then
					continue
				end
				local off = Vector3.new(q.at.X - m.at.X, 0, q.at.Z - m.at.Z)
				-- (in your way, and you run or your weapon is out: a step to the side)
				if q.gap < 13 and not c.plan and not c.aside and (m.speed > 14 or (m.armed and m.speed > 3)) and m.look.Magnitude > 0.1 then
					local ahead = off:Dot(m.look.Unit)
					local side = Vector3.new(-m.look.Z, 0, m.look.X).Unit
					local lat = off:Dot(side)
					if ahead > 1 and math.abs(lat) < 3.2 then
						c.aside = { to = q.at + side * ((if lat < 0 then -1 else 1) * (4.4 - math.abs(lat))), till = now + 1.3, speed = c.hum.WalkSpeed }
						c.hum.WalkSpeed = 13
						c.goTo = nil
						X.count.aside += 1
						lookAt(c, m.player.UserId, now + 2.4)
						c.lookAgain = now + 16
						if chance(0.5) then
							X.once(c, "start")
						end
						m.pushed = now
						continue
					end
				end
				if now < (c.lookAgain or 0) then
					continue
				end
				c.lookAgain = now + rng:NextNumber(16, 34)
				if not chance(NOTICE[m.rank]) then
					continue
				end
				X.count.looks += 1
				lookAt(c, m.player.UserId, now + rng:NextNumber(2, 3.6))
				if m.grand then
					continue
				end
				-- (a nod for a Hunter; from B up some of them stop for it, and from A up there's a phone out)
				if m.rank >= 4 and not c.plan and now > (m.gazed or 0) and chance(0.12 * (m.rank - 2)) then
					m.gazed = now + 7
					X.gaze(c, m.at, rng:NextNumber(2.4, 4), if m.rank >= 5 and chance(0.55) then "film" else nil, if chance(0.5) then "bow" else "nod")
				elseif chance(0.22) then
					X.once(c, if chance(0.7) then "nod" else "wave")
				end
			end
		end
	end

	-- ══ A GATE ══
	-- it opened: those who are too far to run stop, and look over the roofs at it
	function X.opened(pos: Vector3, radius: number)
		for _, c in Npcs.civilians do
			local root = c.model.PrimaryPart
			if root and c.state == "walk" and not c.evac and not c.near and c.hum.Health > 0 then
				local d = flat(root.CFrame.Position, pos)
				if d >= radius and d < radius + 150 then
					X.gaze(c, pos + Vector3.new(0, 7, 0), rng:NextNumber(4, 8), if chance(0.5) then "film" elseif chance(0.6) then "shade" else nil, if chance(0.3) then "point" else "start", 0.4 + d / 170 + rng:NextNumber(0, 0.6))
					c.away, c.awayTill = pos, os.clock() + 90
				end
			end
		end
	end
	function X.gateEnd(inst: any, outcome: string)
		for player in inst.players or {} do
			local m = mine[player]
			if not m then
				m = { at = Vector3.zero, t = 0, speed = 0, line = 0 }
				mine[player] = m
			end
			m.gate = { rank = math.clamp(tonumber(inst.rank) or 1, 1, 6), won = outcome == "won", t = os.clock() }
		end
	end
	-- you are out again: those who saw the light go out turn to you
	local function back(m: any, now: number)
		local g = m.gate
		if not g or g.seen then
			return
		end
		if now - g.t > 120 then
			m.gate = nil
			return
		end
		g.seen, g.out = true, now
		m.line = math.min(m.line, now + rng:NextNumber(1.5, 3))
		if not g.won then
			return
		end
		local n = 0
		table.sort(folk, function(a, b)
			return a.gap < b.gap
		end)
		for _, q in folk do
			local c = q.c
			if n >= 1 + g.rank * 2 or q.gap > 95 then
				break
			end
			if q.who == m and (c.state == "walk" or c.state == "film") and not c.evac and (Map.lineOpen == nil or Map.lineOpen(q.at, m.at, 0)) then
				n += 1
				if c.state == "film" then
					Npcs.settleDown(c) -- (they put the phone away and clap)
				end
				X.gaze(c, m.at, rng:NextNumber(3, 6), if chance(0.6) then "clap" elseif chance(0.4) then "cheer" else "film", nil, rng:NextNumber(0.2, 1.4))
			end
		end
	end

	-- ══ WORDS ══
	local LETTER = { "E", "D", "C", "B", "A", "S" }
	local function guildName(player: any, life: any): string?
		local ok, g = pcall(function()
			return S.cityGuildName and S.cityGuildName(player)
		end)
		if ok and type(g) == "string" and #g > 0 then
			return g
		end
		local id = life and life.gd and life.gd.guild
		local Guilds = S.HunterLive.guildList
		if Guilds == nil then
			local okG, mod = pcall(function()
				return require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("Guilds")) :: any
			end)
			Guilds = okG and mod or false
			S.HunterLive.guildList = Guilds
		end
		local def = id and Guilds and Guilds.byId and Guilds.byId[id]
		return def and def.name
	end
	-- what there is to say near this player now: { weight, words, when }
	local function topics(m: any, now: number, rain: boolean, hour: number): { any }
		local out = {}
		local function add(w: number, words: any, when: string)
			if words and #words > 0 then
				table.insert(out, { w = w, words = words, when = when })
			end
		end
		local near, broken = false, false
		for _, inc in L.incidents or {} do
			local d = inc.pos and flat(inc.pos, m.at) or 1e9
			if d < 330 then
				near = true
				broken = broken or (inc.broke == true or inc.broken == true)
			end
		end
		if broken then
			add(10, Lines.broke, "broke")
			return out
		end
		local g = m.gate
		if g and g.out and now - g.out < 150 then
			add(9, if g.won then Lines.won else Lines.lost, if g.won then "won" else "lost")
		end
		if near then
			add(5, Lines.open, "open")
			m.sawGate = now
		elseif now - (m.sawGate or -1e9) < 60 then
			add(4, Lines.calm, "calm")
		end
		if m.armed then
			add(3, Lines.armed, "armed")
		end
		if now - (m.pushed or -1e9) < 3 then
			add(9, Lines.ran, "ran")
		end
		if not m.grand then
			add(2.6, Lines.rank[m.rank], "rank")
		end
		if m.guild == nil then
			local session = S.sessions[m.player]
			m.guild = guildName(m.player, session and L.lifeOf(session)) or false
			m.guildT = now
		elseif now - m.guildT > 60 then
			m.guild = nil
		end
		if m.guild then
			add(1.6, Lines.guild, "guild")
		end
		if rain then
			add(3, Lines.rain, "rain")
		elseif City.weather == "fog" then
			add(2.4, Lines.fog, "fog")
		end
		add(2.2, if hour >= 22 or hour < 5 then Lines.night elseif hour < 9 then Lines.morning elseif hour >= 11.5 and hour < 13.5 then Lines.noon elseif hour >= 17.5 then Lines.evening else nil, "hour")
		local d = Map.districtAt and Map.districtAt(m.at)
		local how = if L.order and d then L.order.level(d.id) else 0
		if how > 0 then
			add(6, Lines.after[how], "after")
		else
			add(2.4, d and Lines.place[d.id], "place")
		end
		return out
	end
	local function fill(line: string, m: any): string
		local s = string.gsub(line, "{gate}", LETTER[m.gate and m.gate.rank or 1])
		s = string.gsub(s, "{guild}", tostring(m.guild or "your guild"))
		s = string.gsub(s, "{rank}", LETTER[m.rank])
		return s
	end
	local function fresh(line: string, now: number): boolean
		return now - (Talk.last[line] or -1e9) > Talk.AGAIN
	end
	local function said(m: any, at: Vector3, now: number, extra: number)
		X.count.lines += 1
		-- (everybody who heard it has had their line)
		for _, o in X.here do
			if o == m or flat(o.at, at) < 60 then
				o.line = now + extra + rng:NextNumber(StreetLife.LINE[1], StreetLife.LINE[2])
			end
		end
	end
	local function speak(m: any, now: number, rain: boolean, hour: number): boolean
		if m.fights or (m.w.inFight and true) then
			return false
		end
		-- somebody before you and near enough to be read
		local best, bs, pair = nil, math.huge, nil
		local seller = nil
		for _, q in folk do
			local c = q.c
			if q.who == m and q.gap < StreetLife.SPEAK and q.gap > 3 and c.state ~= "down" and not c.evac then
				local head = c.model:FindFirstChild("Head")
				if head and head:FindFirstChild("Saying") then
					return false -- (somebody has the word)
				end
				local off = Vector3.new(q.at.X - m.at.X, 0, q.at.Z - m.at.Z)
				local ahead = if m.look.Magnitude > 0.1 and off.Magnitude > 0.1 then off.Unit:Dot(m.look.Unit) else 1
				if ahead > 0 or q.gap < 15 then
					local s = q.gap - 10 * ahead
					if s < bs then
						best, bs = q, s
					end
					local p = c.plan
					if p and p.kind == "talk" and p.phase == "do" and p.with and p.with.plan and p.with.plan.phase == "do" then
						pair = q
					elseif p and p.kind == "sell" and p.phase == "do" then
						seller = q
					end
				end
			end
		end
		if not best then
			return false
		end
		local list = topics(m, now, rain, hour)
		if #list > 0 and list[1].when ~= "broke" then
			if pair then
				table.insert(list, { w = 5, when = "pair", who = pair })
			end
			if seller then
				table.insert(list, { w = 3, words = Lines.seller, when = "seller", who = seller })
			end
		end
		for _ = 1, 3 do
			local sum = 0
			for _, t in list do
				sum += t.w
			end
			local r = rng:NextNumber() * sum
			local pick, pi = nil, 0
			for i, t in list do
				r -= t.w
				if r <= 0 then
					pick, pi = t, i
					break
				end
			end
			if not pick then
				return false
			end
			table.remove(list, pi)
			if pick.when == "pair" then
				local n = #Lines.pairs
				local s = rng:NextInteger(1, n)
				for k = 0, n - 1 do
					local two = Lines.pairs[(s + k - 1) % n + 1]
					if fresh(two[1], now) then
						local a = pick.who.c
						local b = a.plan.with
						-- (the one whose hand is up first says it)
						if a.plan.k == 2 then
							a, b = b, a
						end
						if Talk.bubble(a.model, two[1]) then
							Talk.note(two[1], a, "pair", now)
							task.delay(2.5, function()
								if b.model.Parent and b.plan and b.plan.kind == "talk" and Talk.bubble(b.model, two[2]) then
									Talk.note(two[2], b, "pair", os.clock())
								end
							end)
							said(m, pick.who.at, now, 3)
							return true
						end
						return false
					end
				end
			else
				local pool = {}
				for _, line in pick.words do
					if fresh(line, now) then
						table.insert(pool, line)
					end
				end
				if #pool > 0 then
					local line = pool[rng:NextInteger(1, #pool)]
					local who = pick.who or best
					if Talk.bubble(who.c.model, fill(line, m)) then
						Talk.note(line, who.c, pick.when, now)
						if pick.when ~= "hour" and pick.when ~= "place" and pick.when ~= "seller" and pick.when ~= "rain" then
							lookAt(who.c, m.player.UserId, now + 3.4)
						end
						said(m, who.at, now, 0)
						return true
					end
				end
			end
		end
		return false
	end

	-- ══ THE BEAT ══ four times a second, one thing each
	local beat = 0
	function X.step(now: number)
		beat = beat % 4 + 1
		if beat % 2 == 1 then
			lookRound(now)
		end
		if #X.here == 0 then
			return
		end
		if not places then
			survey()
		end
		local rain, hour = City.weather == "rain", tonumber(City.clock) or 12
		if beat == 1 then
			circle(now, rain, hour)
			you(now)
		elseif beat == 2 then
			errands(now, rain, hour)
		elseif beat == 3 then
			you(now)
			for _, m in X.here do
				back(m, now)
			end
			if X.yard then
				-- (a fault of theirs sends only them home)
				local ok, err = pcall(X.yard.step, now)
				if not ok then
					warn("[StreetLife] the guilds' people: " .. tostring(err))
					X.yard = nil
				end
			end
		else
			for _, m in X.here do
				if now > m.line then
					if not speak(m, now, rain, hour) then
						m.line = now + 2
					end
				end
			end
		end
	end

	X.free, X.lookAt, X.hands, X.plan = free, lookAt, hands, plan
	-- somebody has this to say to you (words: a list; the first that wasn't heard lately). Your own clock
	-- of lines runs on from it
	function X.say(m: any, c: any, words: { string }, when: string, now: number): boolean
		local pool = {}
		for _, line in words do
			if fresh(line, now) then
				table.insert(pool, line)
			end
		end
		local line = pool[rng:NextInteger(1, math.max(1, #pool))]
		if not line or not Talk.bubble(c.model, fill(line, m)) then
			return false
		end
		Talk.note(line, c, when, now)
		said(m, c.model.PrimaryPart.CFrame.Position, now, 0)
		return true
	end
	-- (a guild's people at their own door, and the ones who come up to you)
	do
		local ok, mod = pcall(function()
			return (require(script.Parent:WaitForChild("GuildYard")) :: any).new(setmetatable({ life = X }, { __index = L }))
		end)
		if ok then
			X.yard = mod
		else
			warn("[StreetLife] the guilds' people: " .. tostring(mod))
		end
	end
	Npcs.life = X
	return X
end

return StreetLife
