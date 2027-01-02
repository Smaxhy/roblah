--[[
	A HALL OF YOUR OWN CLASS (server/HunterLive/Dungeon, Turns). The moves open one a Gate for everybody alike
	(DungeonLesson); this is the hall nobody else gets: one that falls to what only your class does (Hunter/ClassWays).
	It comes in the third Gate of a life, or the first one after that has room for it, and now and then later on.

	  fighter   SHIELDS UP          each of them in a shield: the last blow of a string breaks it, and shakes the rest
	  assassin  BACKS TURNED        they stand watch and look the other way: one blow from behind, and nobody hears it
	  ranger    A LONG WAY OFF      they come slowly: a weak spot found from afar bursts into all who walk beside it
	  mage      THREE DARK STONES   each new move lights one, the same twice puts them out; all three lit, the hall goes off
	  tanker    BEHIND YOUR BACK    two people hide in there: whoever you strike leaves them alone
	  healer    NOT GONE YET        somebody lies there: heal them, and they fight beside you to the end of the Gate
	  grave     AN OLD GRAVE        (a Gravecaller) the echo of something strong: raise it

	The rules of every turn hold (DungeonTurns): it holds nothing shut, whoever leaves it alone gets through with
	blows, and nobody is punished. Friends of another class fight in it as in any other hall.

		Mine.OF[key]                  words, and the numbers of its hall
		Mine.key(class, sub)          whose hall it is
		Mine.due(info) -> boolean     info = { raids, had (raids cleared when the last one came, or nil), seed }
		Mine.assign(inst, key, leave) -> true: one of its halls has it
		Mine.install(K) -> { did }    K: Turns' own hands (as DungeonLesson.install)
		  did(inst, player, what, m)  a Hunter did their class's own thing: "ender" (m), "behind" (m), "spot" (m), "move" (the
		                              move), "strike" (m), "raised". Said by server/HunterLive/Ways and Risen
]]
local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder

local Mine = {}
Mine.FIRST = 3 -- (the Gate of a life it comes in: 1, 2, 4 and 6 open a move, the fifth is a ride)
Mine.AGAIN = { after = 4, odds = 0.34 } -- (cleared Gates between two of them at least, and how often then)
Mine.OF = {
	fighter = {
		name = "Shields up", line = "Each of them hides in a shield. The last blow of a string breaks it.", hint = "finish a string on a shield",
		n = 5, shield = 0.9, share = 0.45, big = 0.1, reach = 13, open = 3, soft = 1.35,
	},
	assassin = {
		name = "Backs turned", line = "They haven't seen you. One blow from behind, and nobody hears a thing.", hint = "strike them from behind",
		n = 5, near = 6, hear = 24, till = 40, big = 0.4,
	},
	ranger = {
		name = "A long way off", line = "They come slowly. Hit one three times from afar, and it bursts into the rest.", hint = "hit one three times from afar",
		n = 6, slow = 0.5, reach = 15, share = 0.45, big = 0.14, back = 7,
	},
	mage = {
		name = "Three dark stones", line = "Each new move lights a stone. The same move twice puts them out.", hint = "three different moves light the stones",
		reach = 70, wide = 34, share = 0.55, big = 0.18, rest = 5, times = 3, after = 0.7,
	},
	tanker = {
		name = "Behind your back", line = "Two people hide in here. Whoever you strike leaves them alone.", hint = "strike the ones who go for them",
		n = 2, hold = 6, near = 6, every = 1.6, most = 6, pay = 3,
	},
	healer = {
		name = "Not gone yet", line = "Somebody is still breathing in there. Heal them, and they fight beside you.", hint = "heal the one on the floor",
		reach = 38,
	},
	grave = {
		name = "An old grave", line = "Something strong fell here long ago. Raise it.", hint = "raise what lies here",
	},
} :: { [string]: any }
Mine.ORDER = { "fighter", "assassin", "ranger", "mage", "tanker", "healer", "grave" }
function Mine.id(key: string): string
	return "mine_" .. key
end
function Mine.key(class: string?, sub: string?): string?
	return if sub == "gravecaller" then "grave" elseif class and Mine.OF[class] then class else nil
end
function Mine.due(info: any): boolean
	local gate = (tonumber(info.raids) or 0) + 1
	if not info.had then
		return gate >= Mine.FIRST
	end
	return gate - 1 - info.had >= Mine.AGAIN.after and Random.new((math.floor(tonumber(info.seed) or 1) * 2659 + 31) % 2147483647):NextNumber() < Mine.AGAIN.odds
end
-- (a hall that is only a fight: the first of a short Gate, one in the middle of a long one. `leave`: how many such
-- halls must be left after it: the third Gate's own moment wants the one behind, GotAway.hallFor)
local GIVES = { ambush = true, surge = true, hazard = true }
function Mine.assign(inst: any, key: string, leave: number?): boolean
	local best, value, free = nil, -1, 0
	local want = if #inst.rooms <= 4 then 1 else #inst.rooms / 2
	for _, room in inst.rooms do
		local n = #((room.layout or {}).spawns or {})
		if room.kind == "halls" and not (room.turn or room.task or room.mid or room.alt or room.champion or (room.layout or {}).grove) and n >= 5 and (room.event == nil or GIVES[room.event]) then
			free += 1
			-- (a hall with an event of its own gives it up only when no other is free)
			local v = 50 - math.abs(room.index - want) + (if room.event then 0 else 100)
			if v > value then
				best, value = room, v
			end
		end
	end
	if best and free <= (leave or 0) then
		return false
	end
	-- (none at all: the goal lets its last hall go, if it has another: as DungeonTurns.assign does)
	local goal = inst.goal
	if not best and goal and (goal.of or 0) > 1 then
		for _, room in inst.rooms do
			if room.task and room.task.k == goal.of and #((room.layout or {}).spawns or {}) >= 5 then
				room.task, best = nil, room
				goal.of -= 1
				for _, other in inst.rooms do
					if other.task then
						other.task.of = goal.of
					end
				end
				break
			end
		end
	end
	if not best then
		return false
	end
	best.event = nil
	best.turn = { id = Mine.id(key), mine = key }
	inst.turns = inst.turns or {}
	table.insert(inst.turns, best.turn.id)
	return true
end

function Mine.install(K: any): any
	local Downed = require(script.Parent:WaitForChild("Downed")) :: any
	local Limp = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Limp")) :: any
	local X = K.X
	local H: any = {}
	local G: any = {}
	local flat, people, nearest, alive, plain, posOf, hush, boom, blast, named, unname = K.flat, K.people, K.nearest, K.alive, K.plain, K.posOf, K.hush, K.boom, K.blast, K.named, K.unname
	local GOLD, BLUE, GREEN, RED = rgb(255, 206, 110), rgb(120, 210, 255), rgb(150, 236, 170), rgb(255, 96, 84)
	local function live(m: any): boolean
		return X.hp(m) > 0 and m.model.PrimaryPart ~= nil
	end
	local function put(m: any, at: Vector3, look: Vector3?)
		local root = m.model and m.model.PrimaryPart
		if root then
			local p = V3(at.X, root.Position.Y, at.Z)
			root.CFrame = if look and flat(look, p) > 0.5 then CFrame.lookAt(p, V3(look.X, p.Y, look.Z)) else CFrame.new(p) * (root.CFrame - root.CFrame.Position)
			m.home = root.Position
		end
	end
	-- (somebody walks out the way you came)
	local function leave(r: any, at: Vector3, room: any)
		if r and r.model.Parent then
			local door = room.layout.near or room.layout.center
			r.kind = "freed"
			r.hum.WalkSpeed = 18
			r.hum:MoveTo(V3(door.X, at.Y, door.Z))
			task.delay(5, pcall, X.Npcs.removeResponder, r)
		end
	end
	local function out(room: any): Vector3
		local L = room.layout
		return if L.exitCF then L.exitCF.Position else L.far or L.center
	end
	-- the open spots of a hall from its way in to its way on: 0 at the door, 1 at the far end
	local function along(room: any): { { at: Vector3, u: number } }
		local L = room.layout
		local from, to = L.near or L.center, out(room)
		local way = V3(to.X - from.X, 0, to.Z - from.Z)
		local long = math.max(1, way.Magnitude)
		local list = {}
		for _, s in L.spawns or {} do
			table.insert(list, { at = s, u = V3(s.X - from.X, 0, s.Z - from.Z):Dot(way.Unit) / long })
		end
		return list
	end

	-- ── FIGHTER: SHIELDS UP ──
	G.fighter = {
		wake = function(inst: any, room: any, turn: any)
			local W = Mine.OF.fighter
			turn.up = {}
			for k, m in plain(room) do
				if k > W.n then
					break
				end
				X.shield(inst, m, m.hum.MaxHealth * W.shield)
				turn.up[m] = true
			end
			turn.over = next(turn.up) == nil
		end,
		step = function(_inst: any, _room: any, turn: any)
			local left = false
			for m in turn.up do
				left = left or (live(m) and (m.shieldHp or 0) > 0)
			end
			turn.over = not left
		end,
		ender = function(inst: any, room: any, turn: any, who: any, m: any, now: number)
			local W = Mine.OF.fighter
			if not m or not turn.up[m] or (m.shieldHp or 0) <= 0 then
				return false
			end
			turn.up[m] = nil
			X.unshield(m)
			local at = posOf(m)
			boom(at + V3(0, 2, 0), W.reach, GOLD, inst, "gong")
			-- (the shield flies to pieces: whoever stands beside it feels it, and stands open)
			for _, o in alive(room) do
				if flat(posOf(o), at) <= W.reach then
					hush(o, now + W.open)
					o.exposeMult, o.exposedUntil = math.max(if (o.exposedUntil or 0) > now then o.exposeMult or 1 else 1, W.soft), now + W.open
				end
			end
			blast(room, at, W.reach, W.share, W.big, 0, who.player, inst)
			return true
		end,
	}

	-- ── ASSASSIN: BACKS TURNED ──
	local function hears(turn: any, at: Vector3?, far: number, now: number)
		for _, s in turn.watch do
			if not s.up and (at == nil or flat(posOf(s.m), at) <= far) then
				s.up = true
				s.m.leaveBe, s.m.lureUntil = nil, 0
				if live(s.m) then
					s.m.model:SetAttribute("PackAct", "start")
					s.m.model:SetAttribute("PackAt", workspace:GetServerTimeNow())
				end
			end
		end
	end
	G.assassin = {
		wake = function(_inst: any, room: any, turn: any, now: number)
			local W = Mine.OF.assassin
			local list, spots = plain(room), along(room)
			-- (spread over the hall, all of them looking at the way on)
			table.sort(spots, function(a, b)
				return a.u < b.u
			end)
			turn.watch, turn.till = {}, now + W.till
			local gate = out(room)
			local taken: { Vector3 } = {}
			for k = 1, math.min(W.n, #list) do
				local want, best, value = 0.3 + 0.55 * (k - 1) / math.max(1, math.min(W.n, #list) - 1), nil, math.huge
				for _, s in spots do
					local v = math.abs(s.u - want) * 60
					for _, t in taken do
						v += math.max(0, 11 - flat(t, s.at)) * 5
					end
					if v < value then
						best, value = s.at, v
					end
				end
				local m = list[k]
				if best then
					table.insert(taken, best)
					put(m, best, V3(gate.X, best.Y, gate.Z))
				end
				hush(m, now + 0.8)
				m.leaveBe = true -- (the party's own Hunters don't give you away)
				m.model:SetAttribute("PackAct", "guard")
				m.model:SetAttribute("PackAt", workspace:GetServerTimeNow() - 5)
				table.insert(turn.watch, { m = m, hp = X.hp(m), look = m.model.PrimaryPart and m.model.PrimaryPart.CFrame.LookVector })
			end
			turn.over = #turn.watch == 0
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			local W = Mine.OF.assassin
			local here = people(inst)
			local left = 0
			for _, s in turn.watch do
				local m = s.m
				if s.up or not live(m) then
					continue
				end
				left += 1
				local root = m.model.PrimaryPart
				hush(m, now + 0.6)
				if s.look and root.CFrame.LookVector:Dot(s.look) < 0.97 then
					root.CFrame = CFrame.lookAt(root.Position, root.Position + s.look) -- (it looks where it was told to)
				end
				local w1 = if X.hp(m) < s.hp - 0.5 then nearest(here, root.Position) else nil
				if w1 and root.CFrame.LookVector:Dot(V3(w1.at.X - root.Position.X, 0, w1.at.Z - root.Position.Z)) < 0 then
					G.assassin.behind(inst, room, turn, w1, m) -- (a move from behind is as quiet as a blow)
					continue
				elseif X.hp(m) < s.hp - 0.5 then
					-- (struck, and not from behind: it cries out)
					hears(turn, root.Position, W.hear, now)
					boom(root.Position + V3(0, 3, 0), 6, RED, inst, "crack")
					continue
				end
				for _, w in here do
					local to = V3(w.at.X - root.Position.X, 0, w.at.Z - root.Position.Z)
					if to.Magnitude <= W.near and to.Magnitude > 0.1 and root.CFrame.LookVector:Dot(to.Unit) > 0.35 then
						hears(turn, root.Position, W.hear, now) -- (you walked right in front of it)
						break
					end
				end
			end
			if now >= turn.till then
				hears(turn, nil, 0, now)
			end
			turn.over = left == 0
		end,
		behind = function(inst: any, _room: any, turn: any, who: any, m: any)
			local W = Mine.OF.assassin
			for _, s in turn.watch do
				if s.m == m and not s.up then
					s.up = true
					m.leaveBe, m.lureUntil = nil, 0
					if live(m) then
						local at = posOf(m)
						X.hurt(m, m.hum.MaxHealth * (if m.elite then W.big else 1.05), who.player, true)
						boom(at + V3(0, 1, 0), 5, rgb(150, 130, 220), inst, "pop")
						X.crystals(inst, at, 1, at.Y - 2)
					end
					return true
				end
			end
			return false
		end,
		stop = function(turn: any)
			for _, s in turn.watch or {} do
				s.m.leaveBe = nil
			end
		end,
	}

	-- ── RANGER: A LONG WAY OFF ──
	G.ranger = {
		wake = function(_inst: any, room: any, turn: any)
			local W = Mine.OF.ranger
			local spots = along(room)
			table.sort(spots, function(a, b)
				return a.u > b.u
			end)
			turn.row = {}
			local door = room.layout.near or room.layout.center
			for k, m in plain(room) do
				if k > W.n then
					break
				end
				if spots[k] then
					put(m, spots[k].at, V3(door.X, spots[k].at.Y, door.Z))
				end
				turn.row[m] = m.hum.WalkSpeed
				m.hum.WalkSpeed *= W.slow
				m.paceWas = nil -- (this is its pace here, whatever its pack was up to: PackMind.stride)
			end
			turn.over = next(turn.row) == nil
		end,
		step = function(_inst: any, _room: any, turn: any)
			local left = 0
			for m, pace in turn.row do
				if live(m) then
					left += 1
					if m.hum.WalkSpeed > pace * Mine.OF.ranger.slow + 0.5 then
						m.hum.WalkSpeed = pace * Mine.OF.ranger.slow
					end
				end
			end
			turn.over = left <= 1
		end,
		spot = function(inst: any, room: any, _turn: any, who: any, m: any, now: number)
			local W = Mine.OF.ranger
			if not m or not m.model.PrimaryPart then
				return false
			end
			local at = posOf(m)
			boom(at + V3(0, 2, 0), W.reach, GOLD, inst)
			for _, o in alive(room) do
				if not (o.boss or o.mid) and flat(posOf(o), at) <= W.reach then
					hush(o, now + 0.8) -- (and it stops them in their tracks)
				end
			end
			blast(room, at, W.reach, W.share, W.big, 0, who.player, inst)
			return true
		end,
		stop = function(turn: any)
			for m, pace in turn.row or {} do
				if live(m) then
					m.hum.WalkSpeed = math.max(m.hum.WalkSpeed, pace)
				end
			end
		end,
	}

	-- ── MAGE: THREE DARK STONES ──
	local DARK = rgb(54, 58, 74)
	local TINT = { fire = rgb(255, 128, 48), frost = rgb(150, 220, 255), lightning = rgb(170, 170, 255), wind = rgb(170, 240, 210), earth = rgb(214, 160, 96), water = rgb(70, 170, 240), holy = rgb(255, 232, 160), void = rgb(170, 110, 255), venom = rgb(150, 226, 90), life = rgb(130, 236, 150), blood = rgb(230, 70, 90) } :: { [string]: Color3 }
	local function dark(turn: any)
		turn.lit, turn.last = 0, nil
		for _, s in turn.stones do
			s.ball.Color, s.ball.Material = DARK, M.Slate
			s.lamp.Enabled = false
		end
	end
	G.mage = {
		wake = function(inst: any, room: any, turn: any)
			local at = K.middle(room)
			turn.stones, turn.at, turn.times = {}, at, 0
			for k = 1, 3 do
				local a = k / 3 * math.pi * 2 + math.pi / 2
				local p = at + V3(math.cos(a) * 7.5, 0, math.sin(a) * 7.5)
				K.part(inst, turn, "ClassStone", V3(0.7, 4.6, 4.6), CFrame.new(p + V3(0, 0.35, 0)) * CFrame.Angles(0, 0, math.pi / 2), rgb(70, 72, 86), M.Slate, CYL)
				K.part(inst, turn, "ClassStone", V3(3.4, 1.5, 1.5), CFrame.new(p + V3(0, 2.2, 0)) * CFrame.Angles(0, 0, math.pi / 2), rgb(86, 88, 104), M.Slate, CYL)
				local ball = K.part(inst, turn, "ClassStone", V3(2.6, 2.6, 2.6), CFrame.new(p + V3(0, 5, 0)), DARK, M.Slate, BALL)
				K.lamp(ball, BLUE, 18, 1.4)
				turn.stones[k] = { ball = ball, lamp = ball:FindFirstChildOfClass("PointLight"), at = p }
			end
			dark(turn)
		end,
		step = function(_inst: any, _room: any, turn: any, now: number)
			if turn.dark and now >= turn.dark then
				turn.dark = nil
				dark(turn)
			end
		end,
		move = function(inst: any, room: any, turn: any, who: any, ab: any, now: number)
			local W = Mine.OF.mage
			if turn.dark or type(ab) ~= "table" or flat(turn.at, who.at) > W.reach then
				return false
			end
			-- (one move and no more, in a life whose slots wait for its years: then each cast of it is a new one)
			if turn.last == ab.id and X.moves(who.player) > 1 then
				dark(turn)
			end
			turn.last = ab.id
			turn.lit += 1
			local s = turn.stones[turn.lit]
			local c = TINT[tostring(ab.element)] or BLUE
			s.ball.Color, s.ball.Material = c, M.Neon
			s.lamp.Color, s.lamp.Enabled = c, true
			boom(s.at + V3(0, 5, 0), 5, c, inst, "pop")
			if turn.lit >= 3 then
				turn.times += 1
				turn.dark = if turn.times >= W.times then math.huge else now + W.after + W.rest
				for _, m in alive(room) do
					if not (m.boss or m.mid) and flat(posOf(m), turn.at) <= W.wide then
						hush(m, now + W.after + 0.5)
					end
				end
				task.delay(W.after, function()
					if inst.done or turn.over then
						return
					end
					for _, o in turn.stones do
						boom(o.at + V3(0, 3, 0), W.wide * 0.5, o.ball.Color, inst, if o == s then nil else "crack")
					end
					blast(room, turn.at, W.wide, W.share, W.big, 0, who.player, inst)
					turn.over = turn.times >= W.times -- (they have given what they had)
				end)
			end
			return true
		end,
	}

	-- ── TANKER: BEHIND YOUR BACK ──
	G.tanker = {
		wake = function(inst: any, room: any, turn: any, now: number)
			local W = Mine.OF.tanker
			turn.folk, turn.held, turn.next = {}, {}, now + 2
			local face = room.layout.near or room.layout.center
			for k, at in K.spots(room, W.n, 14) do
				local r = X.npc(inst, at + V3(0, 3, 0), face, k + room.index * 3)
				if r then
					-- (nobody can hurt them: what is at stake is what they thank you with)
					r.kind, r.fighter = "captive", false
					r.hum.WalkSpeed = 0
					r.model:SetAttribute("Captive", r.model.Name)
					table.insert(turn.folk, { r = r, at = at, hits = 0, words = K.label(r.model.PrimaryPart or r.root, "Help!", GOLD, 4) })
				end
			end
			turn.over = #turn.folk == 0
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			local W = Mine.OF.tanker
			local blow = now >= turn.next
			if blow then
				turn.next = now + W.every
			end
			local hit: { [any]: boolean } = {}
			for k, m in plain(room) do
				if (turn.held[m] or 0) > now then
					continue
				end
				local f = turn.folk[(k - 1) % #turn.folk + 1]
				local at = posOf(m)
				m.lureAt, m.lureUntil = X.steer(m, at, f.at), now + 0.6
				if flat(at, f.at) <= W.near + (m.def.size or 1) then
					hush(m, now + 0.5)
					hit[f] = blow or nil
				end
			end
			for f in hit do
				f.hits += 1 -- (however many are at them: they are one heap of trouble)
				boom(f.at + V3(0, 3, 0), 4, RED, inst, "pop")
			end
			for _, f in turn.folk do
				f.words.Text = if f.hits == 0 then "Help!" elseif f.hits < W.most then "They're on me!" else "It hurts!"
				f.words.TextColor3 = if f.hits == 0 then GOLD else RED
			end
			-- (not over between one lot of them and the next: only with the hall)
		end,
		strike = function(_inst: any, _room: any, turn: any, _who: any, m: any, now: number)
			if not m or m.boss or m.mid then
				return false
			end
			local new = (turn.held[m] or 0) <= now
			turn.held[m] = now + Mine.OF.tanker.hold
			if new then
				m.lureUntil = 0
			end
			return new
		end,
		won = function(inst: any, room: any, turn: any)
			local W = Mine.OF.tanker
			local whole = 0
			for _, f in turn.folk do
				f.words.Text = ""
				if f.hits < W.most then
					whole += 1
				end
				leave(f.r, f.at, room)
				X.crystals(inst, f.at, if f.hits == 0 then W.pay else 1, f.at.Y)
			end
			local f = turn.folk[1]
			X.say(inst, if whole == #turn.folk then "Nothing got past you. Here, take these!" else "We're still alive. Thank you!", "party", f and f.r.model.Name)
		end,
		stop = function(turn: any)
			for m in turn.held or {} do
				m.lureUntil = 0
			end
		end,
	}

	-- ── HEALER: NOT GONE YET ──
	G.healer = {
		wake = function(inst: any, room: any, turn: any)
			local at = K.spots(room, 1, 0)[1] or K.middle(room)
			local r = X.npc(inst, at + V3(0, 3, 0), room.layout.near or at, room.index * 5 + 1)
			if not r then
				turn.over = true
				return
			end
			r.kind, r.fighter = "captive", false
			r.hum.WalkSpeed = 0
			r.model:SetAttribute("Captive", r.model.Name)
			Downed.lay(r.model)
			turn.r, turn.at = r, at
			turn.words = K.label(r.model.PrimaryPart or r.root, "Heal me!", GREEN, 3.5)
		end,
		step = function() end,
		move = function(inst: any, room: any, turn: any, who: any, ab: any)
			if turn.over or type(ab) ~= "table" or not H.heals(ab) or flat(who.at, turn.at) > Mine.OF.healer.reach then
				return false
			end
			turn.over = true
			turn.words.Text = ""
			local r = turn.r
			local name = r.model.Name
			boom(turn.at + V3(0, 2, 0), 9, GREEN, inst)
			Downed.raise(r.model)
			task.delay(Limp.RISE + 0.1, function()
				if inst.done or not r.model.Parent then
					return
				end
				r.model:SetAttribute("Captive", nil)
				local joined = X.join(inst, { name = name, class = r.npcClass or "fighter", key = "healed:" .. inst.id }, r)
				if joined then
					turn.r = nil
				else
					leave(r, turn.at, room)
				end
				X.say(inst, if joined then "I can stand. I'm with you!" else "I can stand. Thank you!", "party", name)
			end)
			return true
		end,
		stop = function(turn: any)
			-- (nobody healed them: they get out by themselves once it's quiet)
			if turn.r and not turn.over and turn.r.model.Parent then
				turn.words.Text = ""
				Downed.raise(turn.r.model)
				task.delay(3, pcall, X.Npcs.removeResponder, turn.r)
			end
		end,
	}
	function H.heals(ab: any): boolean
		return ab.kind == "heal" or (tonumber(ab.heal) or 0) > 0
	end

	-- ── GRAVECALLER: AN OLD GRAVE ──
	G.grave = {
		wake = function(inst: any, room: any, turn: any)
			local at = K.spots(room, 1, 0)[1] or K.middle(room)
			turn.at = at
			local m = K.richest(plain(room))
			local laid = false
			for _, w in people(inst) do
				laid = X.grave(inst, w.player, at, m and m.kind) or laid
			end
			turn.over = not laid
			if laid then
				boom(at + V3(0, 1, 0), 7, rgb(170, 226, 206), inst, "gong")
			end
		end,
		step = function() end,
		raised = function(_inst: any, _room: any, turn: any)
			turn.over = true
			return true
		end,
	}

	for _, key in Mine.ORDER do
		local g = G[key]
		K.turns[Mine.id(key)] = {
			wake = function(inst: any, room: any, turn: any, now: number)
				turn.mine = key
				g.wake(inst, room, turn, now)
			end,
			step = function(inst: any, room: any, turn: any, now: number)
				if not turn.over then
					g.step(inst, room, turn, now)
				end
			end,
			stop = g.stop,
		}
	end
	function H.did(inst: any, player: any, what: string, m: any): boolean
		local room = inst.rooms and inst.rooms[inst.at]
		local turn = room and room.state == "active" and room.turn
		local g = turn and turn.mine and turn.woke and not turn.over and not turn.broken and G[turn.mine]
		if inst.done or not g or not g[what] then
			return false
		end
		local at = X.at(player)
		if not at then
			return false
		end
		local ok, did = pcall(g[what], inst, room, turn, { player = player, at = at }, m, os.clock())
		if not ok then
			warn("[Dungeon] a hall of one's own class (" .. turn.mine .. "): " .. tostring(did))
			return false
		end
		if did then
			turn.used = (turn.used or 0) + 1
		end
		return did == true
	end
	-- (a hall is down, before the turn puts its things away)
	function H.cleared(inst: any, room: any)
		local turn = room.turn
		local g = turn and turn.mine and turn.woke and not turn.broken and G[turn.mine]
		if g and g.won and not turn.thanked then
			turn.thanked = true
			local ok, err = pcall(g.won, inst, room, turn)
			if not ok then
				warn("[Dungeon] the thanks for a hall: " .. tostring(err))
			end
		end
	end
	H.G = G
	return H
end

return Mine
