--[[
	PLAYING WITH FRIENDS, IN THE CITY AND AT A GATE (BitLeveling, server). Who counts as one here: your
	Roblox friends on this server, and whoever is in your party.

	  ONE PARTY      friends on one server are one party at once (server/Crews gather). Somebody who left
	                 it isn't put back, and a party made by asking is only ever asked into
	  WHERE THEY ARE told to each of them once a second, while they walk (client/FriendMarks: the mark
	                 over a friend, their dot on the map). Only to friends: nobody else's screen has it
	  CALL HERE      asks a friend to come to you; their yes brings them (frCall, frAnswer)
	  GO THERE       to them, or in beside them if they are in a Gate (frGo)
	  TO A GATE      a press has brought you beside a friend in the street: one card asks whether the two of
	                 you want a Gate. The taxi takes you there, its card opens, and your friend has their
	                 JOIN line (frGate). Once in a while for each friend, never while they are at a Gate
	  JOIN           you step up to a Gate and each friend gets one line. Pressed while you stand there:
	                 they are put next to you and go in with you. Pressed after: they come in beside you,
	                 as long as the boss's door is shut (frJoin; server/HunterLive/GateAccess says atGate)
	  GO BACK TO     the first button on their title (frBack; frBackTo asks what it says): into the Gate
	                 they lost the connection in (server/HunterLive/GateSeats), else to the friend they
	                 were with last, while that friend is out in the city or in a Gate they can still join

		local F = WithFriends.install(L)   L: HunterLive's table for the city's work (init's WL)
		F.step(now)
		F.atGate(player, inc)              they stand at it, its card is open
		F.may(player, other) -> boolean    may one go to the other (a friend, or of one party)
		F.mates(player) -> { player }
		F.late(inst) -> why?               nil: somebody can still join this Gate
		F.backTo(player, session) -> { id, name, line, gate? }?      what their title's first button says
		F.way(player, other) -> words, go?     where that friend is, and whether one press (frGo) takes you there
		F.near(player) -> { name }             the friends a press takes you to: the title's WITH FRIENDS says so
		F.goal(player) -> string                       the evening's goal in one sentence, while it is to be had
		F.evening(player, inst) -> { n, of, pay }?     a Gate won with a friend beside them: the how manieth of this
		                                   evening's three, and whether it pays (ClearHaul won, once a Gate)
		WithFriends.clean(data)            as a save is opened: Data.lastWith = { id, name, t }, and
		                                   Data.evening = { n, t, paid } (so many Gates, the last one, the last pay)
]]

local Players = game:GetService("Players")

local Grade = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("ClearGrade")) :: any

local WithFriends = {}

WithFriends.TUNE = {
	every = 1, -- seconds between two words on where everyone is
	again = 6, -- (said again after this long even if nobody moved: a word can get lost)
	party = 3, -- seconds between two looks at who isn't in their friends' party yet
	ask = 90, -- "are they friends?" is asked again after this long, when it was no (or never came)
	call = 45, -- a call waits this long for its answer
	recall = 25, -- before the same friend can be called again (Notices wouldn't show it sooner)
	no = 60, -- and after they said not now
	door = 90, -- how long somebody at a Gate is waited for
	near = 34, -- studs: they're here already
	far = 60, -- in a Gate, further off than this: you come in beside your friend, not at the way in
	space = 2600, -- further apart than this is another place (another city, a Gate's own halls)
	most = 8,
	with = 120, -- studs: this near each other, they are playing together
	last = 1800, -- seconds the friend they were with last is somebody to go back to
	offer = 600, -- seconds before "a Gate together?" is asked again beside the same friend
	farAgain = 20, -- seconds between two looks for that friend on other servers, while the title asks
}
-- the friend they were with last, and the evening's Gates, as a save is opened: those, or nothing
function WithFriends.clean(data: any)
	local e = data.evening
	if e ~= nil then
		local function when(v: any): number?
			v = tonumber(v)
			return if v and v == v and v >= 0 and v <= os.time() + 60 then math.floor(v) else nil
		end
		local n, t = type(e) == "table" and tonumber(e.n) or nil, type(e) == "table" and when(e.t) or nil
		data.evening = if n and n == n and t then { n = math.clamp(math.floor(n), 0, Grade.TOGETHER.gates - 1), t = t, paid = when(e.paid) } else nil
	end
	local w = data.lastWith
	if w == nil then
		return
	end
	local id, t = type(w) == "table" and tonumber(w.id) or nil, type(w) == "table" and tonumber(w.t) or nil
	if not id or not t or id < 1 or id ~= math.floor(id) or os.time() - t > WithFriends.TUNE.last then
		data.lastWith = nil
	else
		data.lastWith = { id = id, name = string.sub(tostring(w.name or "A friend"), 1, 40), t = math.floor(t) }
	end
end
local LETTERS = { "E", "D", "C", "B", "A", "S" }

function WithFriends.install(L: any): any
	local S = L.S
	local T = WithFriends.TUNE
	local F: any = {}
	local event = L.event

	local function nameOf(p: any): string
		return tostring(p.DisplayName or p.Name)
	end
	local function lifeOf(p: any): any
		local session = S.sessions[p]
		return session and L.lifeOf(session)
	end
	local function rootOf(p: any): any
		local ch = p.Character
		return ch and ch:FindFirstChild("HumanoidRootPart")
	end
	local function instOf(p: any): any
		return L.dungeons and L.dungeons.of(p)
	end
	-- (a Gate that is over holds nobody: they can be asked along, and a press takes them out of it on the way)
	local function inGate(p: any): boolean
		local inst = instOf(p)
		return inst ~= nil and not inst.done
	end
	local function stepOut(p: any)
		local inst = instOf(p)
		if inst and inst.done then
			local N = L.gates and L.gates.next
			if N and N.out then
				N.out(p)
			else
				L.dungeons.leave(p)
			end
		end
	end
	local function dueling(p: any): boolean
		return (L.arena and L.arena.of and L.arena.of(p)) ~= nil and L.arena.of(p) ~= false
	end
	local function atHome(p: any): boolean
		return p.Character ~= nil and p.Character:GetAttribute("AtHome") ~= nil and p.Character:GetAttribute("AtHome") ~= false
	end
	local function here(uid: any): any
		local p = tonumber(uid) and Players:GetPlayerByUserId(tonumber(uid) :: number)
		return if p and S.sessions[p] then p else nil
	end
	local function no(why: string): any
		return { ok = false, error = why }
	end
	-- (the places of whoever lost the connection in a Gate: HunterLive/GateSeats)
	local function seats(): any
		local X = L.dungeons and L.dungeons.seats
		if X and not X.busy then
			X.busy, X.leaveHome = L.busy, L.leaveHome -- (this table has them; the Gates' own doesn't)
		end
		return X
	end
	local function holds(p: any, inst: any?): boolean
		local X = seats()
		return X ~= nil and S.sessions[p] ~= nil and X.holds(p, S.sessions[p], inst)
	end

	-- ── who is a friend (Roblox is asked once for each two, in the background) ──
	local known: { [string]: { yes: boolean?, at: number, busy: boolean? } } = {}
	-- (Studio's own test players, numbered -1 and -2, are nobody's friends on Roblox: there they are each other's)
	local function friends(a: any, b: any): boolean
		if a.UserId < 0 and b.UserId < 0 then
			return true
		end
		local lo, hi = math.min(a.UserId, b.UserId), math.max(a.UserId, b.UserId)
		local k = lo .. "/" .. hi
		local r = known[k]
		if not r or (not r.yes and not r.busy and os.clock() - r.at > T.ask) then
			local n: any = { yes = r and r.yes, at = os.clock(), busy = true }
			known[k] = n
			task.spawn(function()
				local ok, yes = pcall(function()
					return a:IsFriendsWithAsync(b.UserId)
				end)
				n.busy, n.at = nil, os.clock()
				if ok then
					n.yes = yes == true
				end
			end)
			r = n
		end
		return (r :: any).yes == true
	end
	local function crewOf(p: any): any
		return S.Crews and S.Crews.crewOf and S.Crews.crewOf(p.UserId)
	end
	function F.may(a: any, b: any): boolean
		if a == b then
			return false
		end
		local crew = crewOf(a)
		return (crew ~= nil and table.find(crew.members, b.UserId) ~= nil) or friends(a, b)
	end
	function F.mates(p: any): { any }
		local out = {}
		for _, q in Players:GetPlayers() do
			if q ~= p and S.sessions[q] and #out < T.most and F.may(p, q) then
				table.insert(out, q)
			end
		end
		return out
	end

	-- ── three Gates in one evening ──
	-- (the goal, in one sentence, as friends come together; had already: what else a party is good to know)
	local function had(p: any): boolean
		local session = S.sessions[p]
		local e = session and session.profile and session.profile.Data and session.profile.Data.evening
		local paid = type(e) == "table" and tonumber(e.paid) or nil
		return paid ~= nil and os.time() - paid < Grade.TOGETHER.again
	end
	function F.goal(p: any): string
		return if had(p) then " In a Gate everyone gets their own drops."
			else string.format(" Win %d Gates together tonight for extra crystals.", Grade.TOGETHER.gates)
	end
	function F.evening(p: any, inst: any): any
		local session = S.sessions[p]
		local data = session and session.profile and session.profile.Data
		local with = false
		for q, st in inst.players do
			with = with or (q ~= p and st ~= "fled" and q.Parent ~= nil and F.may(p, q))
		end
		if not data or not with then
			return nil
		end
		local T3, now = Grade.TOGETHER, os.time()
		local e = if type(data.evening) == "table" then data.evening else {}
		local paid = tonumber(e.paid)
		if paid and now - paid < T3.again then
			return nil -- (this evening's is had)
		end
		local n = (if now - (tonumber(e.t) or 0) < T3.gap then tonumber(e.n) or 0 else 0) + 1
		local pay = n >= T3.gates
		data.evening = { n = if pay then 0 else n, t = now, paid = if pay then now else paid }
		return { n = n, of = T3.gates, pay = pay or nil }
	end

	-- ── one party at once ──
	F.toldOf = setmetatable({}, { __mode = "k" }) :: any -- (who has read that they are one party with a friend)
	local function say(p: any, text: string)
		S.pushTo(p, { notice = { key = "friendparty", level = "say", tone = "good", icon = "tab.crew", text = text } })
	end
	local function living(p: any): boolean
		local session = S.sessions[p]
		local life = session and session.openingFinished and L.lifeOf(session)
		return life ~= nil and life ~= false and life.alive == true
	end
	local function gather()
		local C = S.Crews
		if not C or not C.gather then
			return
		end
		for _, p in Players:GetPlayers() do
			if not living(p) or crewOf(p) or (C.apart and C.apart[p.UserId]) then
				continue
			end
			for _, q in Players:GetPlayers() do
				if q == p or not living(q) or (C.apart and C.apart[q.UserId]) or not friends(p, q) then
					continue
				end
				-- (a party made by asking stays theirs to ask into: they may be growing up together)
				local crew = crewOf(q)
				if crew and (crew.syncAge ~= false or crew.run) then
					continue
				end
				C.gather(if crew then crew.leader else q.UserId, { q.UserId, p.UserId }, p.UserId)
				if crewOf(p) then
					-- (and what the evening is for. server/Together has such a line for a party made by asking)
					say(p, "You and " .. nameOf(q) .. " are one party." .. F.goal(p))
					say(q, nameOf(p) .. " is in your party." .. F.goal(q))
					F.toldOf[p], F.toldOf[q] = true, true
					break
				end
			end
		end
	end

	-- ── where everyone is ──
	-- may somebody still walk into this Gate? nil: yes
	function F.late(inst: any): string?
		if not inst or inst.done then
			return "It's over in there."
		elseif inst.kind == "red" or inst.kind == "double" or inst.forest then
			return "That Gate has sealed. Nobody can follow."
		elseif inst.kind == "practice" then
			return "They're practicing."
		elseif inst.state == "boss" then
			return "The boss's door has shut behind them."
		end
		return nil
	end
	-- (what is said of a friend who isn't in the same place, and whether they can be joined there)
	local function placeOf(p: any): (string, boolean?)
		local inst = instOf(p)
		if inst then
			return string.format("In a Gate, %s-rank", LETTERS[math.clamp(math.floor(tonumber(inst.rank) or 1), 1, 6)]), F.late(inst) == nil
		elseif dueling(p) then
			return "In a duel"
		elseif not L.walking[p] then
			return "Not out in the city"
		elseif atHome(p) then
			return "At home"
		end
		return "In " .. (if L.travel and L.travel.where then tostring((L.travel.where(p))) else "the city")
	end
	F.placeOf = placeOf
	local told: { [any]: { sig: string, at: number }? } = setmetatable({}, { __mode = "k" }) :: any
	local function tellWhere(now: number)
		for _, p in Players:GetPlayers() do
			if not L.walking[p] or not S.sessions[p] then
				told[p] = nil
				continue
			end
			local mine, my = instOf(p), rootOf(p)
			local list, sig = {}, ""
			for _, q in F.mates(p) do
				local r = rootOf(q)
				local e: any = { u = q.UserId, n = nameOf(q) }
				if my and r and L.walking[q] and instOf(q) == mine and not dueling(q) and not atHome(q) and (r.Position - my.Position).Magnitude < T.space then
					e.x, e.y, e.z = math.floor(r.Position.X + 0.5), math.floor(r.Position.Y + 0.5), math.floor(r.Position.Z + 0.5)
				else
					local w, join = placeOf(q)
					e.w, e.j = w, join or (instOf(q) ~= nil and holds(p, instOf(q))) or nil
				end
				table.insert(list, e)
				sig ..= string.format("%d:%s:%s:%s;", e.u, if e.x then math.floor(e.x / 2) .. "," .. math.floor(e.y / 2) .. "," .. math.floor(e.z / 2) else "", e.w or "", tostring(e.j))
			end
			local was = told[p]
			if (was or #list > 0) and (not was or was.sig ~= sig or now - was.at > T.again) then
				told[p] = if #list > 0 then { sig = sig, at = now } else nil
				event:FireClient(p, { mates = list })
			end
		end
	end

	-- ── going to a friend ──
	-- (why their life can't go anywhere now)
	local function tied(p: any, session: any): string?
		local life = L.lifeOf(session)
		if not session.openingFinished or not life or not life.alive then
			return "Start a life first."
		elseif not life.flags or not life.flags.licensed or (life.age or 0) < 12 then
			return "You need your Hunter license first."
		elseif life.pending or life.battle or life.battleWith or life.run or life.duel then
			return "Finish what's in front of you first."
		end
		return nil
	end
	local function beside(p: any, q: any)
		local inst = instOf(q)
		local hold = 1.2
		pcall(function()
			hold = (require(script.Parent:WaitForChild("DungeonFall")) :: any).HOLD
		end)
		task.delay(hold + 0.25, function()
			local a, b = rootOf(p), rootOf(q)
			if not inst or inst.done or instOf(p) ~= inst or instOf(q) ~= inst or not a or not b or (a.Position - b.Position).Magnitude < T.far then
				return
			end
			pcall(function()
				p:RequestStreamAroundAsync(b.Position, 2)
			end)
			b = rootOf(q)
			if instOf(p) == inst and instOf(q) == inst and b and p.Character then
				p.Character:PivotTo(b.CFrame * CFrame.new(3, 1, 4))
				local w = L.walking[p]
				if w then
					w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + 3)
				end
			end
		end)
	end
	-- into the Gate a friend is in, beside them
	local function join(p: any, session: any, q: any): any
		local inst = instOf(q)
		if inst and holds(p, inst) then
			return seats().back(p, session) -- (they have a place in it already)
		end
		local why = F.late(inst) or tied(p, session)
		if why then
			return no(why)
		end
		if inGate(p) then
			return no("You're in a Gate yourself.")
		end
		local host = inst.host
		local battle = inst.hostLife and inst.hostLife.battle
		if not host or not battle or not S.raidOffers or not S.handlers.battleJoin then
			return no("Nobody can follow them in there.")
		end
		stepOut(p)
		S.raidOffers[p] = { host = host.UserId, battle = battle, untilTime = os.clock() + 20 }
		local ok, res = pcall(S.handlers.battleJoin, p, session, { host = host.UserId, carried = true })
		S.raidOffers[p] = nil
		if not ok or type(res) ~= "table" then
			return no("The Gate didn't take you. Try again.")
		end
		if res.ok then
			beside(p, q)
		end
		return res
	end
	F.join = join
	local function go(p: any, session: any, q: any): any
		if instOf(q) then
			return join(p, session, q)
		end
		local why = tied(p, session)
		if why then
			return no(why)
		elseif dueling(q) then
			return no(nameOf(q) .. " is in a duel.")
		elseif not L.walking[q] then
			return no(nameOf(q) .. " isn't out in the city.")
		elseif atHome(q) then
			return no(nameOf(q) .. " is at home. Meet them outside.")
		end
		stepOut(p)
		if L.walking[p] then
			why = L.busy and L.busy(p)
			if why then
				return no(why)
			end
			local a, b = rootOf(p), rootOf(q)
			if a and b and not atHome(p) and (a.Position - b.Position).Magnitude < T.near then
				return { ok = true, near = true, toast = "You're right by them." }
			end
			if atHome(p) and L.leaveHome then
				pcall(L.leaveHome, p)
			end
		end
		local res = S.handlers.meetFriend(p, session, { uid = q.UserId })
		if type(res) == "table" and res.ok and not res.toast then
			if F.offer(p, session, q) then
				res.asked = true -- (the card says who they are with)
			else
				res.toast = "You're with " .. nameOf(q) .. "."
			end
		end
		return res
	end

	local function mate(p: any, uid: any): (any, any)
		local q = here(uid)
		if not q or q == p then
			return nil, no("They aren't on this server.")
		elseif not F.may(p, q) then
			return nil, no("You can only do that with a friend.")
		end
		return q, nil
	end

	-- ── beside a friend, and now? ──
	-- (two friends stood in the street, no Gate open near them, and nothing said what to do: tests watched 25 seconds
	-- of it. The taxi goes to one, and opens one when there is none)
	local offered: { [any]: { [number]: number } } = setmetatable({}, { __mode = "k" }) :: any
	local function hunts(p: any): boolean
		local life = lifeOf(p)
		return not not (life and life.alive and life.flags.licensed and life.age >= 12)
	end
	-- the card goes to the one who came, instead of "You're with Kai." -> was it sent?
	function F.offer(p: any, session: any, q: any): boolean
		local now, mine = os.clock(), offered[p] or {}
		if now - (mine[q.UserId] or -math.huge) < T.offer or not L.walking[p] or not hunts(p) or not hunts(q) or tied(p, session) or not F.free(q) or F.waits(q) then
			return false
		end
		mine[q.UserId] = now
		offered[p] = mine
		event:FireClient(p, { gateOffer = { u = q.UserId, n = nameOf(q), goal = if had(p) then nil else Grade.TOGETHER.gates } })
		return true
	end
	function S.handlers.frGate(p, session, payload)
		local q, bad = mate(p, type(payload) == "table" and payload.uid)
		if bad then
			return bad
		end
		local N = L.gates and L.gates.next
		local why = if not hunts(p) then "You need your Hunter license first." else tied(p, session)
		if why then
			return no(why)
		elseif inGate(p) then
			return no("You're in a Gate.")
		elseif not N or not S.handlers.hwTravel then
			return no("No Gate is open for you right now.")
		elseif F.waits(q) or instOf(q) then
			return S.handlers.frJoin(p, session, payload) -- (they have found one meanwhile: that one)
		end
		stepOut(p)
		N.rode[p] = nil
		local res = S.handlers.hwTravel(p, session, { to = "gate" })
		local inc = N.rode[p]
		if type(res) ~= "table" or not res.ok or not inc then
			return res or no("The taxi didn't come. Try again.")
		end
		-- (its card is what there is to read there: the taxi's own words would lie over it)
		N.card(p, inc)
		return { ok = true }
	end

	-- ── calling a friend over ──
	local calls: { [any]: { [any]: number } } = setmetatable({}, { __mode = "k" }) :: any -- [who is called][by whom] = when
	local refused: { [any]: { [any]: number } } = setmetatable({}, { __mode = "k" }) :: any
	local function mark(t: any, a: any, b: any, v: number?)
		t[a] = t[a] or setmetatable({}, { __mode = "k" })
		t[a][b] = v
	end
	function S.handlers.frCall(p, _session, payload)
		local q, bad = mate(p, type(payload) == "table" and payload.uid)
		if bad then
			return bad
		end
		local now = os.clock()
		if atHome(p) then
			return no("Step outside first, then call.")
		elseif not L.walking[p] or instOf(p) or dueling(p) then
			return no("Do that out in the city.")
		elseif instOf(q) then
			return no(nameOf(q) .. " is in a Gate.")
		elseif dueling(q) then
			return no(nameOf(q) .. " is in a duel.")
		elseif now - (refused[q] and refused[q][p] or -math.huge) < T.no then
			return no(nameOf(q) .. " can't come right now.")
		elseif now - (calls[q] and calls[q][p] or -math.huge) < T.recall then
			return no("You just called them.")
		end
		local a, b = rootOf(p), rootOf(q)
		if a and b and L.walking[q] and not atHome(q) and (a.Position - b.Position).Magnitude < T.near then
			return no("They're right here.")
		end
		mark(calls, q, p, now)
		event:FireClient(q, { friendCall = { u = p.UserId, n = nameOf(p) } })
		return { ok = true, toast = "You called " .. nameOf(q) .. "." }
	end
	function S.handlers.frAnswer(p, session, payload)
		local q, bad = mate(p, type(payload) == "table" and payload.uid)
		if bad then
			return bad
		end
		local at = calls[p] and calls[p][q]
		if not at or os.clock() - at > T.call then
			return no("That call is over.")
		end
		mark(calls, p, q, nil)
		if payload.yes ~= true then
			mark(refused, p, q, os.clock())
			S.pushTo(q, { toast = nameOf(p) .. " can't come right now." })
			return { ok = true }
		end
		local res = go(p, session, q)
		if type(res) == "table" and res.ok and not res.dungeon then
			S.pushTo(q, { toast = nameOf(p) .. " is here." })
		end
		return res
	end
	function S.handlers.frGo(p, session, payload)
		local q, bad = mate(p, type(payload) == "table" and payload.uid)
		if bad then
			return bad
		end
		if inGate(p) then
			return no("You're in a Gate.")
		end
		return go(p, session, q)
	end

	-- ── into one Gate ──
	-- [who stands at one] = { inc, at, with = { [player] = true }, told = { [player] = true } }
	local doors: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
	local toldOf: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any -- [a Gate gone into] = who has had their line
	local function free(p: any): boolean
		local session = S.sessions[p]
		return session ~= nil and tied(p, session) == nil and not inGate(p) and not dueling(p)
	end
	F.free = free
	-- do they stand at a Gate, waiting for whoever comes along?
	function F.waits(p: any): boolean
		local d = doors[p]
		return d ~= nil and os.clock() - d.at <= T.door
	end
	local function line(to: any, by: any, rank: any, inside: boolean)
		local r = math.clamp(math.floor(tonumber(rank) or 1), 1, 6)
		local own = 0
		pcall(function()
			own = L.rankOf(S.sessions[to])
		end)
		local level = nil
		pcall(function()
			level = L.gates and L.gates.harder and L.gates.harder(lifeOf(by), lifeOf(to))
		end)
		event:FireClient(to, { gateMate = { u = by.UserId, n = nameOf(by), r = LETTERS[r], inside = inside or nil, over = own < r or nil, level = level } })
	end
	local function names(d: any): { string }
		local out = {}
		for q in d.with do
			if q.Parent then
				table.insert(out, nameOf(q))
			end
		end
		table.sort(out)
		return out
	end
	function F.with(p: any): { string }
		return if doors[p] then names(doors[p]) else {}
	end
	function F.atGate(p: any, inc: any)
		local d = doors[p]
		if not d or d.inc ~= inc then
			d = { inc = inc, with = setmetatable({}, { __mode = "k" }), told = setmetatable({}, { __mode = "k" }) }
			doors[p] = d
		end
		d.at = os.clock()
		for _, q in F.mates(p) do
			if not d.told[q] and free(q) then
				d.told[q] = true
				line(q, p, inc.readRank or inc.rank, false)
			end
		end
		event:FireClient(p, { gateWith = names(d) })
	end
	function S.handlers.frJoin(p, session, payload)
		local q, bad = mate(p, type(payload) == "table" and payload.uid)
		if bad then
			return bad
		end
		if instOf(q) then
			return join(p, session, q)
		end
		local d = doors[q]
		if not d or os.clock() - d.at > T.door or not L.walking[q] then
			return no(nameOf(q) .. " has left that Gate.")
		end
		local res = go(p, session, q)
		if type(res) ~= "table" or not res.ok then
			return res
		end
		d.with[p] = true
		S.pushTo(q, { toast = nameOf(p) .. " goes in with you." })
		event:FireClient(q, { gateWith = names(d) })
		return { ok = true, toast = "You go in with " .. nameOf(q) .. "." }
	end
	-- (whoever has gone in: those who said yes go with them, the rest get their one line)
	local function doorstep(now: number)
		for _, p in Players:GetPlayers() do
			local inst = instOf(p)
			local d = doors[p]
			if inst and inst.host == p and not inst.done and not toldOf[inst] then
				local had = if d and now - d.at < T.door then d.told else setmetatable({}, { __mode = "k" })
				toldOf[inst] = had
				doors[p] = nil
				for q in (d and d.with) or {} do
					local session = S.sessions[q]
					if q.Parent and session then
						task.spawn(function()
							local res = join(q, session, p)
							if not res.ok then
								S.pushTo(q, { toast = res.error or "They have gone in without you." })
							end
						end)
					end
				end
				-- (a fight its whole party is asked into already: server/Battles)
				local open = inst.hostLife and inst.hostLife.battle and inst.hostLife.battle.inviteOnly ~= true
				if F.late(inst) == nil then
					for _, q in F.mates(p) do
						local crew = crewOf(p)
						local asked = (open and crew and table.find(crew.members, q.UserId)) or holds(q, inst)
						if not had[q] and not asked and free(q) then
							had[q] = true
							line(q, p, inst.rank, true)
						end
					end
				end
			elseif d and (now - d.at > T.door or not L.walking[p]) then
				doors[p] = nil
			end
		end
	end

	-- ── GO BACK TO MINA: the first button on the title ──
	-- (who they are playing with now: the nearest friend by them, or in the same Gate. Kept in their save, so it is
	-- known when they come back)
	local function withWhom()
		for _, p in Players:GetPlayers() do
			local session, a = S.sessions[p], rootOf(p)
			local data = session and session.profile and session.profile.Data
			if not data or not L.walking[p] or not a then
				continue
			end
			local best, near = nil, T.with
			for _, q in F.mates(p) do
				local b = rootOf(q)
				if b and L.walking[q] and instOf(q) == instOf(p) then
					local d = if instOf(p) then 0 else (a.Position - b.Position).Magnitude
					if d < near then
						best, near = q, d
					end
				end
			end
			if best then
				data.lastWith = { id = best.UserId, name = string.sub(nameOf(best), 1, 40), t = os.time() }
			end
		end
	end
	-- (the friend they were with, and whether a press can bring them there now)
	local function lastMate(p: any, session: any): any
		local data = session.profile and session.profile.Data
		local w = data and data.lastWith
		local q = type(w) == "table" and os.time() - (tonumber(w.t) or 0) < T.last and here(w.id) or nil
		if not q or q == p or not F.may(p, q) or not L.walking[q] or dueling(q) or atHome(q) then
			return nil
		end
		return if instOf(q) and F.late(instOf(q)) then nil else q
	end
	-- (that friend on another server: their note says where, asked for in the background and pushed when it's known)
	local elsewhere: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any -- [player] = { id, at, busy, view?, dest? }
	local function away(p: any, session: any): any
		local data = session.profile and session.profile.Data
		local w, Far = data and data.lastWith, S.FriendServers
		if type(w) ~= "table" or os.time() - (tonumber(w.t) or 0) >= T.last or Players:GetPlayerByUserId(w.id) or not Far or not Far.lookup or Far.cant() then
			elsewhere[p] = nil
			return nil
		end
		local e = elsewhere[p]
		if not e or e.id ~= w.id then
			e = { id = w.id, at = -math.huge }
			elsewhere[p] = e
		end
		if not e.busy and os.clock() - e.at >= T.farAgain then
			e.busy = true
			task.spawn(function()
				local ok, v = pcall(Far.lookup, e.id)
				local travel = S.HunterLive and S.HunterLive.travel
				local view = nil
				if ok and type(v) == "table" and v.city and not v.vip and v.job ~= Far.jobId and travel and travel.isFriend and travel.isFriend(p, e.id) then
					view = { id = e.id, name = string.sub(tostring(v.name or w.name), 1, 40), line = "In " .. tostring(v.city) .. ", on another server." }
					e.dest = if v.own then { own = v.own } else { job = v.job, place = v.place }
				end
				e.busy, e.at = nil, os.clock()
				local new = (view ~= nil) ~= (e.view ~= nil)
				e.view = view
				if new and S.sessions[p] == session and elsewhere[p] == e and not L.walking[p] then
					S.pushTo(p, { backTo = F.backTo(p, session) or false })
				end
			end)
		end
		return e.view
	end
	function F.backTo(p: any, session: any): any
		local X = seats()
		local life = L.lifeOf(session)
		if not life or not life.alive or instOf(p) then
			return nil
		end
		local v = X and X.look(p, session)
		if v then
			return v
		end
		if not life.flags or not life.flags.licensed or (life.age or 0) < 12 or life.pending or life.battle or life.battleWith or life.run or life.duel then
			return nil
		end
		local q = lastMate(p, session)
		return if q then { id = q.UserId, name = nameOf(q), line = (placeOf(q)) .. ". You go straight to them." } else away(p, session)
	end
	-- A FRIEND ON THIS VERY SERVER is one press away (client/UI/FriendsPlay): where they are, and whether frGo
	-- would take you there now
	function F.way(p: any, q: any): (string, boolean?)
		local session, words, join = S.sessions[p], placeOf(q)
		if not session or tied(p, session) or inGate(p) or dueling(p) then
			return words, nil
		elseif instOf(q) then
			return words, join or holds(p, instOf(q)) or nil
		elseif not L.walking[q] or dueling(q) or atHome(q) then
			return words, nil
		end
		local a, b = rootOf(p), rootOf(q)
		if L.walking[p] and not atHome(p) and a and b and (a.Position - b.Position).Magnitude < T.near then
			return "Right by you", nil
		end
		return words, true
	end
	function F.near(p: any): { string }
		local out = {}
		for _, q in F.mates(p) do
			local _, go_ = F.way(p, q)
			if go_ then
				table.insert(out, nameOf(q))
			end
		end
		table.sort(out)
		return out
	end
	-- (whoever isn't out in the city: what their title says of their friends, sent when it has changed)
	local shown: { [any]: string } = setmetatable({}, { __mode = "k" }) :: any
	local function tellTitle()
		for _, p in Players:GetPlayers() do
			local session = S.sessions[p]
			if L.walking[p] or not session then
				shown[p] = nil
				continue
			end
			local ok, v = pcall(F.backTo, p, session)
			local back, near = if ok then v else nil, F.near(p)
			local sig = (if back then tostring(back.id) .. tostring(back.gate) else "") .. "|" .. table.concat(near, "|")
			if shown[p] ~= sig then
				local first = shown[p] == nil
				shown[p] = sig
				if not first or sig ~= "|" then
					S.pushTo(p, { backTo = back or false, near = near })
				end
			end
		end
	end
	-- (it comes with the first answer the app gets, so the button is there with the title)
	do
		local hello = S.handlers.hello
		function S.handlers.hello(p, session, payload)
			local res = hello(p, session, payload)
			if type(res) == "table" and res.ok then
				local ok, v = pcall(F.backTo, p, session)
				res.backTo = if ok then v else nil
				local okN, near = pcall(F.near, p)
				res.near = if okN then near else nil
			end
			return res
		end
	end
	function S.handlers.frBackTo(p, session)
		return { ok = true, backTo = F.backTo(p, session) or false, near = F.near(p) }
	end
	function S.handlers.frBack(p, session)
		local X = seats()
		local life = L.lifeOf(session)
		if X and life and life.gateSeat then
			return X.back(p, session)
		end
		if instOf(p) then
			return no("You're in a Gate.")
		end
		local q = lastMate(p, session)
		local e = not q and elsewhere[p]
		if e and e.view and e.dest and not tied(p, session) then
			local why = S.FriendServers.send({ p }, e.dest, { caller = p, back = true })[p]
			return if why then no(why) else { ok = true, teleporting = true }
		end
		if not q then
			return no("They have gone. You can find your friends with the Friends button.")
		end
		return go(p, session, q)
	end

	-- ── every beat ──
	local lastWhere, lastParty = 0, 0
	function F.step(_now: number?)
		local now = os.clock()
		doorstep(now)
		if seats() then
			seats().step(now)
		end
		if now - lastWhere >= T.every then
			lastWhere = now
			tellWhere(now)
		end
		if now - lastParty >= T.party then
			lastParty = now
			gather()
			withWhom()
			tellTitle()
		end
	end
	F.gather, F.tellWhere, F.doorstep = gather, tellWhere, doorstep
	return F
end

return WithFriends
