--!nonstrict
--[[
	BACK TO YOUR FRIENDS (BitLeveling, server). Whoever loses the connection in a Gate has their place kept in it
	for as long as somebody is still up in there (server/HunterLive/GatePass has the others go on). They come
	back to it with one press: beside their friends, with the Health, the potions and the powers they had.

	THE TICKET is saved on the life, in the step their connection goes:
		life.gateSeat = { key, job, inst, rank, title, halls, rooms, red?, carried?, t, with = { { id, name } } }
	It is used once. Going back in takes it, and so does being paid for the halls: nobody is paid for a Gate
	twice, on whichever server they come back.
	THE PLACE is this server's memory (seats[userId]): all the Gate had under their name.

	WHEN THE GATE IS OVER FIRST: what they picked up is on their life already; they get the XP for the halls
	that were cleared while they were in it, and one line with how it ended and who finished it.

		local X = GateSeats.install(H)        (server/HunterLive/Dungeon, with its hands)
		X.keep(inst, player, life, state)     their connection is gone
		X.holds(player, session, inst?)       is there a place of theirs (in this Gate)?
		X.look(player, session) -> view?      { id, name, line, gate = true }: what the title says; nil: nothing
		X.back(player, session) -> res        in beside them, or to the server they're on
		X.over(inst, outcome)                 the Gate has ended
		X.gaveUp(player, session)             they went into another Gate instead: paid, and the place is free
		X.step(now)                           each second: whose Gate is over, whose is on another server
		GateSeats.clean(data)                 as a save is opened: a ticket is a ticket, or it is gone
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local GateSeats = {}
GateSeats.TUNE = {
	HALLS = 0.75, -- of the XP of a clear, for all of its halls (never less than walking out of it pays)
	UP = 0.15, -- whoever was down when the line went comes back with this much of their Health
	SAFE = 3, -- nothing hurts them in the first seconds back
	KEEP = 3 * 3600, -- a ticket older than this is only worth its halls
	AGAIN = 20, -- a Gate on another server is asked about again after this long
	STREAM = 3, -- seconds the hall has to reach their screen before they stand in it
}
-- what a Hunter in a Gate has used up, or not (L.walking)
local MARKS = { "potions", "savedOnce", "boundSaved", "memPotion", "carried", "carryTurned", "jointAt", "lastLight" }
local LETTERS = { "E", "D", "C", "B", "A", "S" }

-- ── the saved ticket ──
local function whole(v: any, least: number, most: number): number?
	v = tonumber(v)
	return if v and v == v and v >= least and v <= most then math.floor(v) else nil
end
local function ticketOf(t: any): any
	if type(t) ~= "table" or type(t.key) ~= "string" or #t.key > 120 or type(t.job) ~= "string" or #t.job > 80 then
		return nil
	end
	local rank, rooms, at = whole(t.rank, 1, 6), whole(t.rooms, 1, 60), whole(t.t, 0, 1e11)
	if not rank or not rooms or not at then
		return nil
	end
	local with = {}
	for _, w in if type(t.with) == "table" then t.with else {} do
		local id = type(w) == "table" and whole(w.id, 1, 1e15)
		if id and #with < 4 then
			table.insert(with, { id = id, name = string.sub(tostring(w.name or "A friend"), 1, 40) })
		end
	end
	local carried = tonumber(t.carried)
	return {
		key = t.key, job = t.job, inst = whole(t.inst, 0, 1e9) or 0, rank = rank, rooms = rooms, halls = math.min(rooms, whole(t.halls, 0, 60) or 0),
		title = string.sub(tostring(t.title or "A Gate"), 1, 80), red = t.red == true or nil, t = at, with = with,
		carried = if carried and carried > 0 and carried <= 1 then carried else nil,
		own = if type(t.own) == "string" and #t.own < 80 then t.own else nil, place = whole(t.place, 1, 1e15),
	}
end
function GateSeats.clean(data: any)
	local function one(life: any)
		if type(life) == "table" and life.gateSeat ~= nil then
			life.gateSeat = if life.alive then ticketOf(life.gateSeat) else nil
		end
	end
	if type(data) ~= "table" then
		return
	end
	one(data.life)
	for _, life in if type(data.characterSlots) == "table" then data.characterSlots else {} do
		one(life)
	end
end

-- everything a Gate keeps under one Player's name, under another's (they left, and came back as a new one):
-- whatever a chest, a hall or a rule of its own remembers about them. The lives, the layout and the monsters'
-- own numbers aren't gone through
local SKIP = { layout = true, hostLife = true, lifeRefs = true, battle = true, trialLife = true, level = true, foe = true, reports = true, model = true, def = true, host = true, settled = true }
-- (a table of our own, weak or not; no thing that only looks like one)
local function plain(v: any): boolean
	if type(v) ~= "table" then
		return false
	end
	local mt: any = getmetatable(v)
	return mt == nil or (type(mt) == "table" and mt.__index == nil)
end
function GateSeats.rename(inst: any, was: any, now: any)
	local seen: { [any]: boolean } = {}
	local function walk(t: any, deep: number)
		if seen[t] or deep > 6 then
			return
		end
		seen[t] = true
		local mine = t[was]
		if mine ~= nil then
			t[was] = nil
			t[now] = mine
		end
		for k, v in t do
			if v == was then
				t[k] = now
			elseif not SKIP[k] and plain(v) then
				walk(v, deep + 1)
			end
		end
	end
	walk(inst, 0)
end

function GateSeats.install(H: any): any
	local X: any = { ticketOf = ticketOf }
	local T = GateSeats.TUNE
	local L, D, S, sim, byPlayer = H.L, H.D, H.S, H.sim, H.byPlayer
	local XP = (require((_G.LifeSimTree or (ReplicatedStorage :: any):WaitForChild("LifeSim")).Hunter.Progression) :: any).XP
	local job = ""
	pcall(function()
		job = tostring(game.JobId)
	end)
	local seats: { [number]: any } = {} -- [userId] = { key, inst?, over?, ... }
	local afar: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any -- [player] = { key, at, busy, view?, dest? }
	X.seats = seats
	local count = 0

	local function lifeOf(session: any): any
		return session and L.lifeOf(session)
	end
	local function ticket(session: any): (any, any)
		local life = lifeOf(session)
		local t = life and life.gateSeat
		return if type(t) == "table" then t else nil, life
	end
	local function inside(inst: any, p: any): boolean
		return p ~= nil and p.Parent ~= nil and byPlayer[p] == inst and inst.players[p] ~= nil and inst.players[p] ~= "fled"
	end
	-- the halls cleared since they came in
	local function hallsOf(inst: any, player: any): number
		local n = 0
		for _, r in inst.rooms do
			if r.state == "cleared" then
				n += 1
			end
		end
		local rec = inst.recs and inst.recs[player]
		return math.max(0, n - (tonumber(rec and rec.from) or 0))
	end
	X.hallsOf = hallsOf
	-- whoever they would go back to: the friend they were with, else whoever leads now
	local function mateIn(s: any): any
		for _, id in s.with do
			local p = Players:GetPlayerByUserId(id)
			if inside(s.inst, p) then
				return p
			end
		end
		return if inside(s.inst, s.inst.host) then s.inst.host else nil
	end
	-- (their place on this server, while the Gate still stands)
	local function placeOf(player: any, session: any): any
		local t = ticket(session)
		local s = t and seats[player.UserId]
		return if s and s.key == t.key and s.inst and not s.inst.done then s else nil
	end

	-- ── THE CONNECTION IS GONE (Dungeon's G.dropped; the save is still open) ──
	function X.keep(inst: any, player: any, life: any, state: string, was: any)
		count += 1
		local crew = S.Crews and S.Crews.crewOf and S.Crews.crewOf(player.UserId)
		local with, names = {}, {}
		local function add(p: any)
			if p ~= player and inside(inst, p) and #with < 4 and not table.find(with, p.UserId) then
				table.insert(with, p.UserId)
				table.insert(names, { id = p.UserId, name = string.sub(H.nameOf(p), 1, 40) })
			end
		end
		-- (your party first, then whoever leads, then the rest)
		for _, p in inst.recOrder or {} do
			if crew and table.find(crew.members, p.UserId) then
				add(p)
			end
		end
		add(inst.host)
		for _, p in inst.recOrder or {} do
			add(p)
		end
		local w = L.walking[player]
		local c = inst.carried and inst.carried[player]
		local session = S.sessions[player]
		local s: any = {
			key = string.format("%s/%d/%d/%d/%d", string.sub(job, 1, 40), inst.id, player.UserId, os.time(), count),
			inst = inst, old = player, life = tostring(life.id), with = with, walked = was.walked, spot = session and session.gateSpot or nil,
			share = was.share, power = if L.powers and L.powers.hold then L.powers.hold(player) else nil, w = {},
		}
		for _, k in MARKS do
			s.w[k] = w and w[k]
		end
		if not s.share then
			-- (they were down: it is never a death. They come back on their feet, only just)
			s.share = T.UP
			life.stats[sim.vital] = math.max(1, math.floor(sim:maxHealthOf(life) * T.UP))
		end
		seats[player.UserId] = s
		local F = S.FriendServers
		life.gateSeat = {
			key = s.key, job = job, own = F and F.own or nil, place = F and F.placeId or nil, inst = inst.id, rank = math.clamp(math.floor(tonumber(inst.rank) or 1), 1, 6),
			title = string.sub(tostring(inst.title or "A Gate"), 1, 80), halls = hallsOf(inst, player), rooms = #inst.rooms, red = inst.kind == "red" or nil,
			carried = c and c.share or nil, t = os.time(), with = names,
		}
		-- (where the others are, and in which Gate, for whoever comes back on another server)
		if F and F.note then
			for p in inst.players do
				if inside(inst, p) then
					task.spawn(F.note, p)
				end
			end
		end
	end

	function X.holds(player: any, session: any, inst: any?): boolean
		local s = placeOf(player, session)
		return s ~= nil and (inst == nil or s.inst == inst)
	end
	-- (the results of the ones inside: this one lost the connection, and may be back)
	function X.away(inst: any, player: any): boolean
		local s = seats[player.UserId]
		return s ~= nil and s.inst == inst and s.old == player
	end

	function X.look(player: any, session: any): any
		local s = placeOf(player, session)
		if s then
			local q = mateIn(s)
			if not q then
				return nil
			end
			return {
				id = q.UserId, name = H.nameOf(q), gate = true,
				line = if s.inst.state == "boss" then string.format("%s-rank Gate, at the boss. Your place is kept.", LETTERS[s.inst.rank] or "E")
					else string.format("%s-rank Gate, hall %d of %d. Your place is kept.", LETTERS[s.inst.rank] or "E", s.inst.at, #s.inst.rooms),
			}
		end
		local a, t = afar[player], ticket(session)
		return if a and t and a.key == t.key then a.view else nil
	end

	-- ── BACK IN ──
	local function no(why: string): any
		return { ok = false, error = why }
	end
	local function tied(session: any, life: any): string?
		if not session.openingFinished or not life.alive then
			return "Start a life first."
		elseif life.battle or life.battleWith or life.run or life.duel then
			return "Finish what's in front of you first."
		end
		return nil
	end
	function X.back(player: any, session: any): any
		local t, life = ticket(session)
		if not t then
			return no("That Gate is over.")
		end
		local why = tied(session, life)
		if why then
			return no(why)
		end
		local s = placeOf(player, session)
		if not s then
			-- (their friends are on another server: to them, and in from there)
			local a = afar[player]
			if a and a.key == t.key and a.dest and S.FriendServers then
				local whys = S.FriendServers.send({ player }, a.dest, { caller = player, back = true })
				return if whys[player] then no(whys[player]) else { ok = true, teleporting = true }
			end
			-- (the line about it is on its way: it says how it ended, and what they get)
			X.settle(player, session)
			return { ok = true, over = true }
		end
		local busy = L.walking[player] and X.busy and X.busy(player)
		if busy then
			return no(busy)
		end
		if s.coming then
			return no("On your way.")
		end
		s.coming = true
		local inst = s.inst
		local walkedNow = L.walking[player] ~= nil
		if player.Character and player.Character:GetAttribute("AtHome") and X.leaveHome then
			pcall(X.leaveHome, player)
		end
		-- beside a friend on their feet; nobody up: where the fight is
		local function spot(): CFrame
			local q = mateIn(s)
			local all = H.standing(inst)
			if not q or not table.find(all, q) then
				q = all[1]
			end
			local root = q and q.Character and q.Character:FindFirstChild("HumanoidRootPart")
			if root then
				return root.CFrame * CFrame.new(3, 1, 4)
			end
			local room = inst.rooms[inst.at]
			return CFrame.new((if room then room.layout.center else inst.layout.entry.Position) + Vector3.new(0, 4, 0))
		end
		pcall(function()
			player:RequestStreamAroundAsync(spot().Position, T.STREAM)
		end)
		-- (a card that waits in their life opens after this)
		local ok, ch = false, nil
		local G = sim.pack.hunterWorld and sim.pack.hunterWorld.guilds
		local aside = nil
		if placeOf(player, session) == s and not tied(session, life) then
			if life.pending and G and G.setAside then
				aside = G.setAside(sim, life, nil)
			end
			ok, ch = pcall(L.spawnCharacter, player, session, spot())
		end
		s.coming = nil
		-- (all of that takes a moment, and the Gate can end in it)
		if not ok or not ch or placeOf(player, session) ~= s or tied(session, life) or not player.Parent then
			if not ok then
				warn("[GateSeats] back in: " .. tostring(ch))
			end
			if aside and G and G.putBack then
				G.putBack(life, aside)
			end
			if ch and L.stopWalking and player.Parent and not walkedNow then
				pcall(L.stopWalking, player)
				L.event:FireClient(player, { walk = false })
			end
			return no(if placeOf(player, session) then "The Gate didn't take you. Try again." else "That Gate is over.")
		end
		-- their ticket is used, and their place is theirs again: all in one step
		life.gateSeat = nil
		seats[player.UserId] = nil
		GateSeats.rename(inst, s.old, player)
		inst.lifeRefs[s.old] = nil
		inst.lifeRefs[player] = life
		inst.players[s.old] = nil
		inst.players[player] = "in"
		byPlayer[player] = inst
		H.wasWalking[player] = s.walked
		session.gateSpot = s.spot
		life.battleWith = tostring(inst.hostLife.id)
		if S.fightIn then
			S.fightIn(inst.host.UserId, player.UserId)
		end
		-- (the people of theirs who fight in there know their own again)
		for _, r in inst.allies or {} do
			if r.relLife and tostring(r.relLife.id) == tostring(life.id) then
				r.relLife = life
			end
		end
		local w = L.walking[player]
		if w then
			for _, k in MARKS do
				w[k] = s.w[k]
			end
			w.potionReady = 0
			w.dungeon = inst.id
			w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + T.SAFE)
		end
		ch:SetAttribute("Dungeon", inst.id)
		ch:SetAttribute("Potions", w and w.potions or 0)
		local h = ch:FindFirstChildOfClass("Humanoid")
		if h then
			h.Health = math.max(1, h.MaxHealth * s.share)
		end
		H.fall.hold(player, ch)
		pcall(function()
			player:SetAttribute("GateKinds", table.concat(D.kindsIn(inst), ","))
		end)
		L.event:FireClient(player, { walk = true })
		H.dress(inst, player)
		if L.powers and L.powers.give then
			L.powers.give(player, s.power)
		end
		if S.Crews and S.Crews.gather and S.Crews.crewOf and not S.Crews.crewOf(player.UserId) then
			-- (one party again: leaving the server took them out of it)
			local q = mateIn({ with = s.with, inst = inst }) or inst.host
			pcall(S.Crews.gather, inst.host.UserId, { q.UserId, player.UserId })
		end
		for p in inst.players do
			if p.Parent and byPlayer[p] == inst then
				L.event:FireClient(p, { fx = "story", who = "", tone = "party", line = if p == player then string.format("You're back in. %s leads.", H.nameOf(inst.host)) else H.nameOf(player) .. " is back." })
			end
		end
		H.tell(inst)
		return { ok = true, dungeon = true }
	end

	-- ── IT IS OVER ──
	local function list(names: { string }): string
		if #names <= 1 then
			return names[1] or ""
		elseif #names == 2 then
			return names[1] .. " and " .. names[2]
		end
		return names[1] .. " and " .. (#names - 1) .. " more"
	end
	function X.over(inst: any, outcome: string)
		local who = nil
		for _, s in seats do
			if s.inst == inst then
				if not who then
					who = {}
					for _, p in inst.recOrder or {} do
						if inst.players[p] == "in" or inst.players[p] == "down" then
							table.insert(who, H.nameOf(p))
						end
					end
					if #who == 0 and outcome == "fled" and inst.host then
						who[1] = H.nameOf(inst.host)
					end
				end
				s.over = { how = outcome, who = list(who) }
				s.inst, s.old, s.power, s.w = nil, nil, nil, nil -- (the Gate itself is let go)
			end
		end
		-- (somebody may be looking at their title on another server: this Gate isn't there any more)
		local F = S.FriendServers
		if who and F and F.note then
			for _, p in inst.recOrder or {} do
				if p.Parent and byPlayer[p] == inst then
					task.spawn(F.note, p)
				end
			end
		end
	end
	local function words(o: any, t: any, gain: number): string
		local how = "That Gate is over."
		if o and o.who ~= "" then
			how = if o.how == "won" then o.who .. " cleared that Gate." elseif o.how == "fled" then o.who .. " walked out of that Gate." else "That Gate was lost."
		elseif o and (o.how == "won" or o.how == "lost") then
			how = if o.how == "won" then "That Gate was cleared." else "That Gate was lost."
		end
		if gain <= 0 then
			return how
		end
		return string.format("%s You get %d XP%s.", how, gain, if t.halls == 1 then " for the hall you cleared" elseif t.halls > 1 then string.format(" for your %d halls", t.halls) else "")
	end
	-- their halls, paid, and what happened: the ticket goes first, so whatever breaks, it is never paid again
	function X.settle(player: any, session: any): boolean
		local t, life = ticket(session)
		if not t then
			return false
		end
		life.gateSeat = nil
		afar[player] = nil
		local s = seats[player.UserId]
		local o = nil
		if s and s.key == t.key then
			seats[player.UserId] = nil
			o = s.over
		end
		if not life.alive then
			return false
		end
		local P = S.HunterLive and S.HunterLive.progress
		local gain = 0
		if P and P.halls then
			local ok, n = pcall(P.halls, player, session, t, math.max(XP.gateFled, T.HALLS * t.halls / math.max(1, t.rooms)))
			if ok then
				gain = tonumber(n) or 0
			else
				warn("[GateSeats] the halls' XP: " .. tostring(n))
			end
		end
		local line = words(o, t, gain)
		S.pushTo(player, { backTo = false, gateOver = line })
		return true
	end
	function X.gaveUp(player: any, session: any)
		if ticket(session) then
			X.settle(player, session)
		end
	end

	-- ── a Gate on another server: does it still stand? (their friends' notes say which one they are in) ──
	local function ask(player: any, session: any, t: any)
		local a = afar[player]
		if not a or a.key ~= t.key then
			a = { key = t.key, at = -math.huge }
			afar[player] = a
		end
		if a.busy or os.clock() - a.at < T.AGAIN then
			return
		end
		a.busy = true
		task.spawn(function()
			local F = S.FriendServers
			local found, who = nil, nil
			if F and F.lookup and os.time() - t.t < T.KEEP then
				for _, m in t.with do
					local ok, v = pcall(F.lookup, m.id)
					if ok and type(v) == "table" and v.job == t.job and v.gate == t.inst then
						found, who = v, m
						break
					end
				end
			end
			a.busy, a.at = nil, os.clock()
			if S.sessions[player] ~= session or ticket(session) ~= t or afar[player] ~= a then
				return
			end
			if not found then
				X.settle(player, session)
				return
			end
			local new = a.view == nil
			a.dest = if found.own then { own = found.own } else { job = found.job, place = found.place }
			a.view = { id = who.id, name = tostring(found.name or who.name), gate = true, line = string.format("%s-rank Gate. Your place is kept.", LETTERS[t.rank]) }
			if new then
				S.pushTo(player, { backTo = a.view })
			end
		end)
	end

	-- each second: whose Gate is over, and whose name is on the button now
	local nextAt = 0
	local said: { [any]: string } = setmetatable({}, { __mode = "k" }) :: any
	function X.step(now: number)
		if now < nextAt then
			return
		end
		nextAt = now + 1
		for player, session in S.sessions do
			local t = ticket(session)
			if not t or not session.openingFinished or byPlayer[player] then
				said[player] = nil
				continue
			end
			if placeOf(player, session) then
				local v = X.look(player, session)
				local sig = if v then v.name .. v.line else ""
				if said[player] ~= nil and said[player] ~= sig then
					S.pushTo(player, { backTo = v or false })
				end
				said[player] = sig
			elseif t.job ~= job then
				ask(player, session, t)
			else
				X.settle(player, session)
			end
		end
	end
	return X
end

return GateSeats
