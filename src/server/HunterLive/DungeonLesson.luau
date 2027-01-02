--[[
	EACH MOVE HAS ITS GATE (server/HunterLive/Dungeon, Turns): the first Gate opens the Move slot (E), the second
	the Power (R), the fourth the Guard (T), the sixth the Ultimate (G). Hunter/Abilities.slotGate has the numbers,
	Progression's record which are open, Progress.openSlot opens one.

	  1. a hall is down and the slot opens: one line, and its button lights up (client/UI/SlotOpen)
	  2. ONE TRY on something that stands still: a foe of stone by the way on. It falls to that move alone, and
	     gives the move and its MP straight back
	  3. A HALL MADE FOR IT, later in the same Gate, or the first free one of the next:
	       E  they throw from the far end. E breaks their aim: they drop their arms and stand open
	       R  they sleep in a heap. R takes the whole heap at once
	       T  one of them winds up a great blow. T as it falls turns it back on them
	       G  all of them at once. G clears the floor
	The hall is a turn like any other (DungeonTurns): it holds nothing shut, and whoever forgets the move gets
	through with blows and a dodge. A Gate gives one slot at most. A slot missed (a story's Gate, a friend's Red
	Gate) opens in the next Gate that can.

		Lesson.SLOTS[slot]            words, and the numbers of its hall
		Lesson.assign(inst, info)     info = { due, owed }: the slot this Gate opens, those whose halls are still owed ("ER")
		Lesson.busy(rank, info)       a Gate of two halls that needs them both for this: no goal, no hoard, no ride in it
		                              -> the slot whose hall is owed to the next Gate, or nil
		Lesson.install(K) -> L        K: Turns' own hands (X, alive, plain, posOf, ...)
		  L.cleared(inst, room)       a hall is down
		  L.cast(inst, player, ab)    somebody in there used a move
		  L.stumble(inst, boss, secs) a life's first boss stands open: {E} on it is a great blow, once
		  L.stop(inst)
]]
local V3, rgb = Vector3.new, Color3.fromRGB

local Lesson = {}
Lesson.SLOTS = {
	E = {
		name = "Throwers", line = "They throw from the far end. {E} gets you to them, and breaks their aim.", hint = "{E} breaks their aim",
		n = 3, first = 2, every = 3.1, warn = 1.2, width = 6.5, long = 74, share = 0.12, near = 10, reach = 60, open = 3, soft = 1.6,
	},
	R = {
		name = "A heap of them", line = "They sleep in a heap. Walk up to it and press {R}.", hint = "{R} on the heap",
		wake = 16, near = 6.5, reach = 30, wide = 13, share = 0.6, big = 0.25,
	},
	T = {
		name = "The big swing", line = "One of them winds up a great blow. Press {T} as the red fills.", hint = "{T} when the red fills",
		first = 3, every = 7, warn = 2, radius = 15, step = 13, share = 0.3, early = 1.4, back = 0.35, big = 0.15, open = 3.4, soft = 1.6, hp = 1.6,
	},
	G = {
		name = "All of them at once", line = "All of them at once, and a strong one with them. Press {G} in the middle of it.", hint = "{G} in the middle of them",
		more = 4, reach = 26, share = 0.45, big = 0.2, after = 0.9,
	},
}
-- (THE FIRST BOSS STUMBLES: at half it stands open, and the move they have just been given is the answer. One great
-- blow, and the move is back at once. Whoever doesn't press it hits an open boss: nothing is lost)
Lesson.STUMBLE = { secs = 5, slot = "E", reach = 60, share = 0.12, late = 0.6 } -- (its words, under the bar: client/HunterLive bossOpen)
Lesson.TUNE = { stays = 45, reach = 36, falls = 0.45, off = 15, side = 9, crystals = 2 }
-- ({E}: the client writes the player's own key there, on a phone the button's name: UI/CombatHud keyed)
local ORDER = { "E", "R", "T", "G" }
Lesson.ORDER = ORDER
function Lesson.id(slot: string): string
	return "made_" .. slot
end

-- ── which halls ──
local GIVES = { ambush = true, surge = true, hazard = true }
local function free(inst: any, after: number): { any }
	local out = {}
	for _, room in inst.rooms do
		if room.index > after and room.kind == "halls" and not room.task and not room.mid and not room.alt and not room.champion and not (room.layout or {}).grove
			and (room.event == nil or GIVES[room.event]) and #((room.layout or {}).spawns or {}) >= 5 and not (room.turn and string.sub(room.turn.id, 1, 5) == "made_") then
			table.insert(out, room)
		end
	end
	return out
end
local function make(inst: any, room: any, slot: string)
	inst.turns = inst.turns or {}
	local k = room.turn and table.find(inst.turns, room.turn.id)
	if k then
		table.remove(inst.turns, k)
	end
	room.event = nil
	room.turn = { id = Lesson.id(slot), slot = slot }
	table.insert(inst.turns, room.turn.id)
end
-- (none free: the goal lets its last hall go, if it has another)
local function ask(inst: any, after: number): any
	local goal = inst.goal
	if not goal or (goal.of or 0) <= 1 then
		return nil
	end
	for _, room in inst.rooms do
		if room.task and room.task.k == goal.of and room.index > after and #((room.layout or {}).spawns or {}) >= 5 then
			room.task = nil
			goal.of -= 1
			for _, other in inst.rooms do
				if other.task then
					other.task.of = goal.of
				end
			end
			return room
		end
	end
	return nil
end
-- (letters, the oldest first. One hall each, and the Gate that opens a move keeps one for that)
function Lesson.owed(had: string?, slot: string?): string?
	local out = ""
	for s in string.gmatch((had or "") .. (slot or ""), "[ERTG]") do
		out ..= if string.find(out, s, 1, true) then "" else s
	end
	return if out == "" then nil else out
end
function Lesson.busy(rank: number, info: any): boolean
	return rank <= 1 and (info.due ~= nil or info.owed ~= nil)
end
function Lesson.assign(inst: any, info: any): string?
	local due = info.due
	local owed = string.gsub(info.owed or "", due or " ", "") -- (they left that Gate before it opened)
	local at = 0
	local most = #free(inst, 0) - (if due then 1 else 0)
	for _ = 1, math.min(#owed, math.max(1, most)) do
		local room = free(inst, at)[1]
		if room and room.index < #inst.rooms then
			make(inst, room, string.sub(owed, 1, 1))
			at, owed = room.index, string.sub(owed, 2)
		end
	end
	-- after the first hall that is a fight, or the one made for the move before it. (Whoever is with them may have
	-- one of their own due, so the moment is kept even when the one whose Gate it is has none)
	for _, room in inst.rooms do
		if room.index >= math.max(at, 1) and room.kind == "halls" and room.event ~= "rest" and room.event ~= "vault" and room.event ~= "ride" then
			inst.lesson = { at = room.index }
			break
		end
	end
	if due and inst.lesson then
		local room = free(inst, inst.lesson.at)[1] or ask(inst, inst.lesson.at)
		if room then
			make(inst, room, due)
			inst.lesson.made = due
		else
			owed ..= due
		end
	end
	return Lesson.owed(owed)
end

function Lesson.install(K: any): any
	local X = K.X
	local L: any = {}
	local G: any = {}
	local T = Lesson.TUNE
	local flat, people, nearest, alive, plain, posOf, hush, boom, blast, named, unname = K.flat, K.people, K.nearest, K.alive, K.plain, K.posOf, K.hush, K.boom, K.blast, K.named, K.unname
	local BLUE, GOLD, RED = rgb(120, 210, 255), rgb(255, 206, 110), rgb(255, 96, 84)
	-- open for a moment: it stands where it is and takes more
	local function open(m: any, secs: number, soft: number, now: number)
		hush(m, now + secs)
		m.exposeMult, m.exposedUntil = math.max(m.exposeMult or 1, soft), math.max(m.exposedUntil or 0, now + secs)
	end
	local function put(m: any, at: Vector3)
		local root = m.model and m.model.PrimaryPart
		if root then
			root.CFrame = CFrame.new(at.X, root.Position.Y, at.Z) * (root.CFrame - root.CFrame.Position)
			m.home = root.Position
		end
	end

	-- ── E: THE THROWERS ──
	G.E = {
		wake = function(inst: any, room: any, turn: any, now: number)
			local W = Lesson.SLOTS.E
			local list = plain(room)
			-- (side by side by the far wall, not one in each corner of a big hall)
			local L0 = room.layout
			local first = X.far(inst, room, 1)[1]
			local spawns, far = table.clone(L0.spawns or {}), {}
			table.sort(spawns, function(a: Vector3, b: Vector3): boolean
				return first ~= nil and flat(a, first) < flat(b, first)
			end)
			for _, s in spawns do
				local clear = true
				for _, o in far do
					clear = clear and flat(s, o) >= 8
				end
				if clear and #far < W.n then
					table.insert(far, s)
				end
			end
			turn.throwers = {}
			for k = 1, math.min(W.n, #list) do
				local m = list[k]
				if far[k] then
					put(m, far[k])
				end
				m.turned = m.turned or "thrower"
				named(m, "Thrower", BLUE, true, true)
				table.insert(turn.throwers, { m = m, next = now + W.first + k * 0.9 })
			end
			turn.over = #turn.throwers == 0
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			local W = Lesson.SLOTS.E
			local here = people(inst)
			for _, t in turn.throwers do
				local m = t.m
				if t.done then
					continue
				elseif X.hp(m) <= 0 or not m.model.PrimaryPart then
					t.done = true
					continue
				end
				local at = posOf(m)
				local w, d = nearest(here, at)
				if w and (d <= W.near or now < (m.exposedUntil or 0)) then
					-- (somebody is on top of it: it fights like the rest)
					t.done = true
					m.lureUntil = 0
					m.turned = nil
					unname(m)
					continue
				end
				-- (it keeps its place at the far wall)
				hush(m, now + 0.6)
				if w and now >= t.next then
					t.next = now + W.every
					local way = V3(w.at.X - at.X, 0, w.at.Z - at.Z)
					way = if way.Magnitude > 1 then way.Unit else V3(0, 0, 1)
					X.mark(inst, "line", V3(at.X, room.layout.floorY or at.Y - 3, at.Z), { dir = way, length = math.min(W.long, d + 14), width = W.width, source = m.def.name }, W.warn, X.maxHp(inst) * W.share)
				end
			end
		end,
		cast = function(inst: any, _room: any, turn: any, who: any, now: number)
			local W = Lesson.SLOTS.E
			local n = 0
			for _, t in turn.throwers do
				if not t.done and X.hp(t.m) > 0 and flat(posOf(t.m), who.at) <= W.reach then
					n += 1
					open(t.m, W.open, W.soft, now)
					boom(posOf(t.m), 7, BLUE, inst, "crack")
				end
			end
			return n > 0
		end,
	}

	-- ── R: THE HEAP ──
	-- (a heap lies. They stood upright in it, wide awake, under the word "Zzz": client/PackMoves draws the act)
	local function lie(m: any, k: number)
		local model = m.model
		local act = if k % 3 == 0 then "sleep" else "heap"
		if model and model:GetAttribute("PackAct") ~= act then
			model:SetAttribute("PackAct", act)
			model:SetAttribute("PackAt", workspace:GetServerTimeNow() - 30)
		end
	end
	local function getUp(m: any)
		local model = m.model
		if model and model.Parent then
			model:SetAttribute("PackAct", if X.hp(m) > 0 then "start" else nil)
			model:SetAttribute("PackAt", workspace:GetServerTimeNow())
		end
	end
	G.R = {
		wake = function(_inst: any, room: any, turn: any, now: number)
			local W = Lesson.SLOTS.R
			local list = plain(room)
			local at = K.middle(room)
			turn.heap, turn.at, turn.till = {}, at, now + W.wake
			for k, m in list do
				local a = k * 2.399
				local r = math.min(6.5, 1.6 + 1.5 * math.sqrt(k))
				put(m, at + V3(math.cos(a) * r, 0, math.sin(a) * r))
				turn.heap[k] = { m = m, hp = X.hp(m) }
				lie(m, k)
			end
			turn.over = #turn.heap < 2
			if turn.heap[1] then
				turn.words = K.label(turn.heap[1].m.model.PrimaryPart, "Zzz", BLUE, 9)
			end
		end,
		step = function(inst: any, _room: any, turn: any, now: number)
			local W = Lesson.SLOTS.R
			if turn.up then
				return
			end
			local up = now >= turn.till
			for _, h in turn.heap do
				up = up or X.hp(h.m) < h.hp - 0.5
			end
			local _, d = nearest(people(inst), turn.at)
			up = up or d <= W.near
			if up and not turn.cast then
				-- (awake: they are slow to their feet. And the plate stops saying "R on the heap": there is none)
				turn.up, turn.over = true, true
				for _, h in turn.heap do
					h.m.lureUntil = 0
					getUp(h.m)
				end
				if turn.words then
					pcall(function()
						turn.words.Parent:Destroy()
					end)
				end
				boom(turn.at, 9, rgb(190, 190, 200), inst, "crack")
				return
			end
			for k, h in turn.heap do
				if X.hp(h.m) > 0 then
					hush(h.m, now + 0.6)
					lie(h.m, k)
				end
			end
		end,
		cast = function(inst: any, room: any, turn: any, who: any, now: number)
			local W = Lesson.SLOTS.R
			if turn.up or turn.cast or flat(turn.at, who.at) > W.reach then
				return false
			end
			turn.cast = true
			for _, h in turn.heap do
				hush(h.m, now + 1.4)
			end
			task.delay(0.5, function()
				if inst.done then
					return
				end
				boom(turn.at + V3(0, 2, 0), W.wide, GOLD, inst)
				blast(room, turn.at, W.wide, W.share, W.big, 0, who.player, inst)
				turn.cast, turn.till = nil, 0
			end)
			return true
		end,
	}

	-- ── T: THE BIG SWING ──
	G.T = {
		wake = function(_inst: any, room: any, turn: any, now: number)
			local W = Lesson.SLOTS.T
			local m = K.richest(plain(room))
			if not m then
				turn.over = true
				return
			end
			m.turned = "swinger"
			K.toughen(m, W.hp)
			named(m, "The big swing", RED, true)
			turn.m, turn.next, turn.guard = m, now + W.first, {}
		end,
		step = function(inst: any, room: any, turn: any, now: number)
			local W = Lesson.SLOTS.T
			local m, b = turn.m, turn.blow
			if b and now >= b.at then
				turn.blow = nil
				local held = nil
				for _, w in people(inst) do
					if flat(w.at, b.where) <= W.radius then
						if turn.guard[w.player] and turn.guard[w.player] >= b.from - 0.2 then
							held = w
						else
							X.knock(inst, w.player, W.share)
						end
					end
				end
				if held then
					turn.held = (turn.held or 0) + 1
					boom(held.at, W.radius, GOLD, inst, "gong")
					blast(room, held.at, W.radius + 4, W.back, W.big, 0, held.player, inst)
					for _, o in alive(room) do
						if flat(posOf(o), held.at) <= W.radius + 8 then
							open(o, W.open, W.soft, now)
						end
					end
					X.send(inst, "word", { at = { held.at.X, held.at.Y + 6, held.at.Z }, text = "TURNED BACK!" })
				end
				turn.next = now + W.every
				return
			end
			if not m or X.hp(m) <= 0 or not m.model.PrimaryPart then
				turn.over = b == nil
				return
			end
			if b then
				hush(m, b.at + 0.2)
			elseif now >= turn.next then
				-- (it has to have walked up to somebody: the blow falls all round it)
				local at = posOf(m)
				local w, d = nearest(people(inst), at)
				if w and d <= W.step then
					local where = V3(at.X, room.layout.floorY or at.Y - 3, at.Z)
					turn.blow = { from = now, at = now + W.warn, where = where }
					hush(m, now + W.warn + 0.2)
					X.mark(inst, "circle", where, { radius = W.radius, source = "hazard" }, W.warn, 0)
				end
			end
		end,
		cast = function(_inst: any, _room: any, turn: any, who: any, now: number)
			turn.guard[who.player] = now
			local b = turn.blow
			return b ~= nil and b.at - now <= Lesson.SLOTS.T.early
		end,
	}

	-- ── G: ALL OF THEM AT ONCE ──
	G.G = {
		wake = function(inst: any, room: any, _turn: any)
			X.more(inst, room, Lesson.SLOTS.G.more)
		end,
		step = function() end,
		cast = function(inst: any, room: any, _turn: any, who: any, now: number)
			local W = Lesson.SLOTS.G
			local n = 0
			for _, m in alive(room) do
				if flat(posOf(m), who.at) <= W.reach then
					n += 1
					hush(m, now + W.after + 0.4)
				end
			end
			if n < 3 then
				return false
			end
			task.delay(W.after, function()
				local at = X.at(who.player) or who.at
				if not inst.done then
					boom(at, W.reach, GOLD, inst)
					blast(room, at, W.reach, W.share, W.big, 0, who.player, inst)
				end
			end)
			return true
		end,
	}
	L.G = G
	-- (as DungeonTurns runs its own)
	for _, slot in ORDER do
		K.turns[Lesson.id(slot)] = {
			wake = function(inst: any, room: any, turn: any, now: number)
				turn.slot = slot
				G[slot].wake(inst, room, turn, now)
			end,
			step = function(inst: any, room: any, turn: any, now: number)
				if not turn.over then
					G[slot].step(inst, room, turn, now)
				end
			end,
		}
	end

	-- ── ONE TRY ──
	local function away(les: any, now: boolean?)
		local s = les.stone
		les.stone = nil
		if s and s.m.model and s.m.model.Parent then
			if now then
				pcall(X.Npcs.removeMonster, s.m)
			else
				s.m.hum.Health = 0
			end
		end
	end
	local function stand(inst: any, room: any, les: any)
		local nxt = inst.rooms[room.index + 1]
		local L0 = room.layout
		local floorY = L0.floorY or L0.center.Y
		local out = if nxt and nxt.layout and nxt.layout.near then nxt.layout.near else (L0.exitCF and L0.exitCF.Position) or L0.center
		local way = V3(L0.center.X - out.X, 0, L0.center.Z - out.Z)
		-- (a step into the hall from the way on, on ground somebody can stand on, and not on top of anybody)
		-- (and beside the line they run along: right on it, their own back hid it)
		way = if way.Magnitude > 1 then way.Unit else V3(0, 0, 1)
		local want = out + way * T.off + V3(-way.Z, 0, way.X) * T.side
		local at, best = nil, math.huge
		for _, s in L0.spawns or {} do
			local _, d = nearest(people(inst), s)
			local v = flat(s, want) + math.max(0, 8 - d) * 3
			if v < best then
				at, best = s, v
			end
		end
		local kind = (inst.kinds or {})[1]
		local spot = at or L0.center
		local ok, m = pcall(X.Npcs.spawnMonster, inst.rank, V3(spot.X, floorY, spot.Z), inst.incident, kind, true)
		if not ok or not m or not m.model.PrimaryPart then
			return
		end
		m.inertUntil, m.leaveBe, m.dungeon = math.huge, true, inst.id
		m.turned = "practice"
		-- (a statue as tall as a Hunter at the least: the first kind of a place can be a beetle)
		local tall = 5
		pcall(function()
			tall = m.model:GetExtentsSize().Y
			if tall < 5 then
				m.model:ScaleTo(math.min(3, 5 / tall))
				tall = m.model:GetExtentsSize().Y
			end
		end)
		-- (blows chip at it: the move is what breaks it)
		m.hum.MaxHealth *= 40
		m.hum.Health = m.hum.MaxHealth
		m.lastHp = m.hum.Health
		local hl = Instance.new("Highlight")
		hl.Name = "TurnGlow"
		hl.FillColor, hl.FillTransparency, hl.OutlineColor = rgb(150, 150, 158), 0.5, BLUE
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = m.model
		m.model:SetAttribute("EliteName", "Practice stone")
		K.label(m.model.PrimaryPart, "TRY IT ON ME", BLUE, tall / 2 + 2.5)
		local stands = m.model.PrimaryPart.Position
		les.stone = { m = m, at = V3(stands.X, floorY, stands.Z), till = os.clock() + T.stays }
	end
	function L.cleared(inst: any, room: any)
		local les = inst.lesson
		if not les or les.at ~= room.index or les.done or room.index >= #inst.rooms then
			return
		end
		les.done, les.who = true, {}
		local any = false
		for _, player in X.standing(inst) do
			local ok, slot = pcall(X.openSlot, player)
			if ok and slot then
				les.who[player] = slot
				any = true
				if slot ~= les.made then
					X.oweHall(player, slot)
				end
			end
		end
		if any then
			stand(inst, room, les)
			for player, slot in les.who do
				X.slotSaid(inst, player, slot, les.stone ~= nil)
			end
			X.tell(inst)
		end
	end
	function L.step(inst: any, now: number)
		local les = inst.lesson
		local s = les and les.stone
		if not s then
			return
		end
		if not s.m.model.Parent or not s.m.model.PrimaryPart or X.hp(s.m) <= 0 then
			les.stone = nil
			X.tell(inst)
			return
		end
		s.m.lureAt, s.m.lureUntil = s.at, now + 1
		local room = inst.rooms[inst.at]
		if now >= s.till or (room and room.state == "active") then
			away(les, true)
			X.tell(inst)
		end
	end
	function L.stumble(inst: any, boss: any, secs: number)
		local W = Lesson.STUMBLE
		if inst.done or inst.boss ~= boss or X.hp(boss.m) <= 0 or not boss.m.model.PrimaryPart then
			return
		end
		hush(boss.m, os.clock() + secs - 0.3)
		inst.stumble = { m = boss.m, till = os.clock() + secs + W.late, took = {} }
	end
	function L.cast(inst: any, player: any, ab: any)
		if inst.done or type(ab) ~= "table" then
			return
		end
		local now, at = os.clock(), X.at(player)
		if not at then
			return
		end
		local st = inst.stumble
		if st and ab.slot == Lesson.STUMBLE.slot and now < st.till and not st.took[player] and X.hp(st.m) > 0 and st.m.model.PrimaryPart and flat(at, posOf(st.m)) <= Lesson.STUMBLE.reach then
			st.took[player] = true
			task.delay(T.falls + (ab.cast or 0), function()
				if not inst.done and X.hp(st.m) > 0 and st.m.model.PrimaryPart then
					boom(posOf(st.m), 11, BLUE, inst)
					X.hurt(st.m, st.m.hum.MaxHealth * Lesson.STUMBLE.share, player, true)
				end
				X.fresh(player, ab.slot)
			end)
		end
		local les = inst.lesson
		local s = les and les.stone
		if s and les.who[player] == ab.slot and flat(at, s.at) <= T.reach then
			les.tried = true
			local m = s.m
			les.stone = nil
			task.delay(T.falls + (ab.cast or 0), function()
				if m.model.Parent and m.model.PrimaryPart then
					boom(posOf(m), 8, BLUE, inst)
					X.crystals(inst, s.at, T.crystals, s.at.Y)
					unname(m)
					m.hum.MaxHealth /= 40
					m.hum.Health = math.min(m.hum.Health, m.hum.MaxHealth)
					X.hurt(m, m.hum.MaxHealth * 1.05, player, true)
					if m.hum.Health > 0 then
						m.hum.Health = 0
					end
				end
				-- (the hall made for it is next: it comes back at once, and the MP with it)
				X.fresh(player, ab.slot)
			end)
			X.tell(inst)
			return
		end
		local room = inst.rooms[inst.at]
		local turn = room and room.state == "active" and room.turn
		if turn and turn.slot == ab.slot and turn.woke and not turn.over and G[turn.slot].cast then
			local ok, did = pcall(G[turn.slot].cast, inst, room, turn, { player = player, at = at }, now)
			if not ok then
				warn("[Dungeon] the hall made for " .. ab.slot .. ": " .. tostring(did))
			elseif did then
				turn.used = (turn.used or 0) + 1
			end
		end
	end
	function L.stop(inst: any)
		if inst.lesson then
			away(inst.lesson, true)
		end
	end
	return L
end

return Lesson
