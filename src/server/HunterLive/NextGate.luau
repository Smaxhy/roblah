--[[
	STRAIGHT ON TO THE NEXT GATE (the walked city and server/HunterLive/Dungeon). A cleared Gate has
	two lights in its boss room: EXIT, and NEXT GATE. The second is a real Gate standing open in the
	city, of about your own rank, that the roster lets you into; when none is, the Association posts
	one near where you will come out. Never a Red Gate or a Double Dungeon: those are met, not picked.
	Walk into it, or press NEXT GATE on the results (client/UI/CombatHud), and you are in that Gate, whole
	and ready. In a raid of several the leader's press takes everyone who has said yes (their own press);
	nobody else is moved. Whoever is still looking at their results then reads JOIN MINA on the same button,
	and one press brings them in beside her while the boss's door is open.
	The taxi has it too: "The nearest Gate", so nobody has to run across the city for a fight.

	THE WAYS ON. When two real Gates can be had there are two doors beside EXIT, and two cards on the results: each is
	one of those Gates with something of its own in it, said on its board before anybody goes in (Hunter/WaysOn: what
	kinds there are, what they pay, which two come up; server/HunterLive/DungeonWays: the doors, and the thing itself).
	The one that isn't taken closes, if it was opened for this. With one Gate only: one light, plain, as ever.

		local Next = NextGate.install(X)     from GateAccess.live, once the city stands
			X = { S, G, sim, Map, incidents, walking, lifeOf, prepare(inc, starter?), access(life, inc) -> acc, danger(inc) -> string, enter(player, inc, mode?) }
		Next.find(player, from?, post?, but?, fromGoal?) -> the Gate, or nil     (post: open one when there is none; but: never this one)
		Next.ways(player, inst, first) -> { { inc, way, id, color, posted }, ... } or nil     the two ways on
		Next.mouth(inc, from?)  -> CFrame     a few steps from it, facing it
		Next.go(player, inc?, join?, which?) -> (ok, why?) out of the cleared Gate and into the next (which: 1 or 2)
		Next.stay(player)       they had said yes, and stay after all
		Next.view(player, inst) -> { rank, word, lead?, me?, yes, others, gone?, ways? }     what that button says, and the two cards
		Next.out(player, inc?)  -> boolean    out of a cleared Gate, whole, with the boss's hoard
		Next.ride(player)       -> { ok, toast | error }     the taxi's
		Next.rode[player]       the Gate it took them to last
		Next.card(player, inc)  that Gate's card, as if they had walked up to it
		Next.road(player)       out of a cleared Gate: how far the next rank is
		Next.here(player, destination?)       -> what is in front of them, once they are put down by one
		Next.pull(player)       -> "LEVEL 5: YOUR POWER SLOT (R) OPENS", or the streak's pay
		Next.streak(life)       -> "3 IN A ROW: +10% CRYSTALS", what the next one pays on top
		Next.word(inc)          -> "D-RANK  ·  Low danger"
]]
local NextGate = {}

NextGate.TUNE = {
	over = 0, under = 1, -- (how far from your own rank it may be)
	soon = 40, -- (seconds: a Gate the raid team is about to enter is nobody's next)
	out = 17, -- studs from its middle: clear of the light that takes you in (7)
	near = 14, far = 45, -- (ground to stand on: a sidewalk point no nearer and no further than this)
	levels = 60, -- (the next gift is said up to here: Hunter/Milestones, the road to a B-rank's middle)
	known = 2.5, -- (a kind of place they were in lately counts as so many ranks further off)
	per = 240, -- studs further off is worth one rank nearer your own
}
local LETTERS = { "E", "D", "C", "B", "A", "S" }

function NextGate.install(X: any): any
	local S, Map = X.S, X.Map
	local T = NextGate.TUNE
	local Next: any = {}
	local Pacing = require(script.Parent:WaitForChild("Pacing")) :: any
	local pacer = Pacing.new()
	local Hunter = (_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter")
	local Grade = require(Hunter:WaitForChild("ClearGrade")) :: any
	local Progression = require(Hunter:WaitForChild("Progression")) :: any
	local Miles = require(Hunter:WaitForChild("Milestones")) :: any
	local WaysOn = require(Hunter:WaitForChild("WaysOn")) :: any
	local Weapons = require(Hunter:WaitForChild("Weapons")) :: any

	local function lifeOf(player: any): any
		local session = S.sessions[player]
		return session and X.lifeOf(session)
	end
	local function flat(a: Vector3, b: Vector3): number
		return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	-- may this one be walked into, now, by them?
	function Next.fits(life: any, inc: any, rank: number): boolean
		if not inc or not table.find(X.incidents, inc) or inc.closing or inc.broken or inc.sealed or inc.auction or inc.unseen or inc.raidSent or (inc.kind or "gate") ~= "gate" then
			return false
		end
		local r = inc.readRank or 1
		if r > rank + T.over or r < rank - T.under then
			return false
		end
		if inc.at and inc.at.raid and inc.at.raid - (os.clock() - inc.t0) < T.soon then
			return false
		end
		local ok, acc = pcall(X.access, life, inc)
		return ok and type(acc) == "table" and acc.ok == true and acc.route ~= "emergency"
	end
	function Next.find(player: any, from: Vector3?, post: boolean?, but: any?, fromGoal: boolean?): any
		local life = lifeOf(player)
		if not life or not life.alive then
			return nil
		end
		local rank = S.Engine.HunterWorld.playerRank(X.sim, life)
		if not rank or rank < 1 or not life.flags.licensed then
			return nil
		end
		local at = from or Map.home or Map.spawns[1]
		-- Only the life screen guides a new player to the short E-rank Gate. The
		-- taxi, party choices and doors after a win still use the Hunter's real rank.
		local starter = fromGoal and S.Content.opening and S.Content.opening.guideStep(life) == 1
		if starter then
			rank = 1
		end
		local best, score = nil, math.huge
		local session = S.sessions[player]
		local done = session and session.gatesDone or {}
		local kinds = S.Engine.HunterWorld.kindsOf(life)
		for _, inc in X.incidents do
			if fromGoal then
				X.prepare(inc)
				if starter and (inc.rank ~= 1 or inc.owner or inc.inside) then
					continue
				end
			end
			-- (never one they've already cleared, or already answered)
			if inc ~= but and Next.fits(life, inc, rank) and not done[inc.key or ""] and not (inc.responded and inc.responded[player.UserId]) then
				-- (a place they haven't been to lately is worth a walk)
				local s = flat(inc.pos, at) / T.per + (rank - (inc.readRank or 1)) + (if table.find(kinds, inc.dungeon or "") then T.known else 0)
				if s < score then
					best, score = inc, s
				end
			end
		end
		if best or not post then
			return best
		end
		local avoid = {}
		for _, inc in X.incidents do
			table.insert(avoid, inc.pos)
		end
		local site = Pacing.pickSite(pacer, Map, { by = at, hour = 12, avoid = avoid })
		if not site then
			return nil
		end
		local postedRank = if but then math.min(rank, pacer.cfg.posted.top) else math.min(rank, Pacing.postedRank(pacer, rank))
		local inc = S.HunterLive.spawn({ site = site, rank = postedRank, kind = "gate", posted = true, new = life })
		if inc and fromGoal then
			X.prepare(inc, starter)
		end
		return inc
	end
	-- what this Hunter could do with now (Hunter/WaysOn.NEED: those ways come more often)
	local function needs(player: any, life: any, rank: number, inst: any): any
		local out: any = {}
		pcall(function()
			local base, stars = Weapons.parse(life.gear and life.gear.weapon)
			local w = base and Weapons.byId[base]
			out.weapon = w == nil or w.grade < rank or (stars or 1) < 2
		end)
		pcall(function()
			local mats = life.mats or {}
			out.crystals = (tonumber(mats.crystals) or 0) < 15 * rank
			out.parts = (tonumber(mats.parts and mats.parts.ingot) or 0) < 2
		end)
		pcall(function()
			local api = S.Content and S.Content.opening
			local up = api and api.rankUp and api.rankUp(X.sim, life)
			out.rank = up ~= nil and (tonumber(up.progress) or 0) >= 0.55
		end)
		local rec = inst.recs and inst.recs[player]
		local book = type(life.gw) == "table" and life.gw.ways
		out.people = type(book) == "table" and (tonumber(book.alone) or 0) >= 2
		out.rest = rec ~= nil and (tonumber(rec.downs) or 0) > 0 or (tonumber(type(life.clears) == "table" and life.clears.streak) or 0) <= 1 and (tonumber(life.flags.raidWins) or 0) > 1
		return out
	end
	function Next.ways(player: any, inst: any, first: any): any
		local D = S.HunterLive.dungeons
		local W, life = D.ways, lifeOf(player)
		if not W or not life or S.HunterLive.oneWay then
			return nil
		end
		local session = S.sessions[player]
		local second = Next.find(player, session.gateSpot and session.gateSpot.Position, true, first)
		if not second or second == first then
			return nil
		end
		local gw = S.Engine.HunterWorld.state(life)
		gw.ways = if type(gw.ways) == "table" then gw.ways else {}
		local book = gw.ways
		book.seen = if type(book.seen) == "table" then book.seen else {}
		local rank = math.min(first.readRank or 1, second.readRank or 1)
		local people = W.people(X.sim, life)
		local ids = if S.HunterLive.forceWays then S.HunterLive.forceWays else WaysOn.pair({
			rank = rank, rival = people.rival, known = people.known, owed = people.owed, need = needs(player, life, rank, inst),
			alone = book.alone, seen = book.seen, last = book.last, was = inst.way and inst.way.id or book.was,
		}, Random.new())
		if not ids[1] or not ids[2] then
			return nil
		end
		book.last = { ids[1], ids[2] }
		local out = {}
		for k, inc in { first, second } do
			local id = ids[k]
			out[k] = { inc = inc, id = id, way = W.make(X.sim, life, id, people), color = WaysOn.DEFS[id].color, posted = inc.posted and os.clock() - (inc.t0 or 0) < 3 or nil } -- (posted: opened for this, a moment ago)
			for key, v in Next.wayWords(player, out[k]) do
				out[k][key] = v
			end
		end
		return out
	end
	-- a way's board, as this Hunter reads it (the weapon on it is one of their own class)
	function Next.wayWords(player: any, o: any): any
		local W, life = S.HunterLive.dungeons.ways, lifeOf(player)
		local name, line = WaysOn.words(o.id, o.way.who and o.way.who.name)
		local risk = table.find(WaysOn.DANGER, X.danger(o.inc)) or 1
		return {
			name = name, line = line, rank = LETTERS[math.clamp(o.inc.readRank or 1, 1, 6)], word = WaysOn.DANGER[WaysOn.danger(risk, o.id)],
			risk = WaysOn.danger(risk, o.id), pay = W.payWords(o.id, o.inc.readRank or 1, life),
		}
	end
	-- (on ground somebody stands on: where they stood to go in, else the pavement nearest it, on its
	-- own level; a rooftop's or a park's has none near, and it's a few steps off, on the Gate's ground)
	function Next.mouth(inc: any, from: Vector3?): CFrame
		local at: Vector3? = nil
		if from and flat(from, inc.pos) >= T.near and flat(from, inc.pos) <= T.far then
			at = from
		else
			local best = T.far
			for _, p in Map.waypoints or {} do
				local d = flat(p, inc.pos)
				if d >= T.near and d < best and math.abs(p.Y - inc.pos.Y) < 6 then
					at, best = p + Vector3.new(0, 3, 0), d
				end
			end
		end
		if not at then
			local d = if from then Vector3.new(from.X - inc.pos.X, 0, from.Z - inc.pos.Z) else Vector3.zero
			at = inc.pos + (if d.Magnitude > 1 then d.Unit else Vector3.new(0.6, 0, 0.8)) * T.out + Vector3.new(0, 3, 0)
		end
		local spot = at :: Vector3
		return CFrame.new(spot) * CFrame.Angles(0, math.atan2(spot.X - inc.pos.X, spot.Z - inc.pos.Z), 0)
	end
	function Next.word(inc: any): string
		return string.format("%s-RANK  ·  %s danger", LETTERS[math.clamp(inc.readRank or 1, 1, 6)], X.danger(inc)) .. (if inc.ownerShort then "  ·  held by " .. inc.ownerShort else "")
	end

	-- what going straight on is worth: Gates in a row without a fall pay more (Hunter/ClearGrade)
	function Next.streak(life: any): string?
		local n = (tonumber(type(life) == "table" and type(life.clears) == "table" and life.clears.streak) or 0) + 1
		local more = Grade.streak(n)
		return if more > 0 then string.format("%d IN A ROW: +%d%% CRYSTALS", n, math.floor(more * 100 + 0.5)) else nil
	end

	-- the last line on the light: a move this Gate opens; while every level gives something new, the next one's
	-- gift; then the streak
	function Next.stars(life: any, inc: any): string?
		local HW = S.Engine and S.Engine.HunterWorld
		local need = HW and HW.leapNeed and life and HW.leapNeed(X.sim, life)
		local read = inc and tonumber(inc.readRank)
		if not need or not read or read < need.rank - 2 then
			return nil
		end
		return if read > need.rank - 2 then string.format("OVER YOUR RANK: %d STARS FOR A DOUBLE RANK-UP (%d OF %d)", need.above, need.stars, need.of) else string.format("GRADE A: %d STAR FOR A DOUBLE RANK-UP (%d OF %d)", need.clean, need.stars, need.of)
	end
	function Next.pull(player: any, inc: any?): string?
		local session = S.sessions[player]
		local Prog = S.HunterLive and S.HunterLive.progress
		local slot = session and Prog and Prog.slotDue and Prog.slotDue(session)
		if slot then
			return string.format("UNLOCK %s IN THIS GATE", string.upper(Prog.slotName(slot)))
		end
		local up = session and Prog and Miles.next((Progression.levelOf(Prog.xpOf(session))))
		if up and up.level <= T.levels then
			return string.format("LEVEL %d: %s", up.level, string.upper(string.match(up.text, "^[^:.]+") or up.text))
		end
		-- (two ranks at once: how many stars this one brings, Engine/HunterWorld.leapNeed)
		return Next.stars(lifeOf(player), inc) or Next.streak(lifeOf(player))
	end

	local function nameOf(p: any): string
		return tostring(p.DisplayName or p.Name)
	end
	-- out of a cleared Gate, whole, to the mouth of the next (the boss's hoard is opened for whoever hadn't)
	local function out(player: any, inc: any?): boolean
		local session = S.sessions[player]
		local D = S.HunterLive.dungeons
		if D.takeHoard then
			D.takeHoard(player)
		end
		session.gateSpot = if inc then Next.mouth(inc) else session.gateSpot
		session.goesOn = true
		local left, why = pcall(D.leave, player)
		session.goesOn = nil -- (whatever happened: the next Gate they walk out of has its card again)
		if not left then
			error(why, 0)
		end
		local ch = player.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		if h then
			-- (out in the city their Health would come back on its own: nobody has to stand and wait)
			h.Health = h.MaxHealth
		end
		return h ~= nil
	end
	Next.out = out
	-- whose press takes this party on
	local function leadOf(inst: any, player: any): any
		return if inst.host and inst.host.Parent and S.HunterLive.dungeons.of(inst.host) == inst then inst.host else player
	end
	-- (the leader has gone on without them, and the next boss's door is still open)
	local function ahead(inst: any): any
		local D, F = S.HunterLive.dungeons, S.HunterLive.friends
		local p = inst.wentOn
		local to = p and p.Parent and D.of(p)
		return if to and to ~= inst and F and F.late(to) == nil then p else nil
	end
	function Next.view(player: any, inst: any): any
		local inc = inst.nextGate
		if not inc or not inst.done then
			return nil
		end
		local D = S.HunterLive.dungeons
		local onward = inst.onward or {}
		local yes, others = {}, {}
		for p in inst.players do
			if p ~= player and p.Parent and D.of(p) == inst then
				table.insert(if onward[p] then yes else others, nameOf(p))
			end
		end
		table.sort(yes)
		table.sort(others)
		local lead, gone = leadOf(inst, player), ahead(inst)
		local okP, pull = pcall(Next.pull, player, inc)
		local life = lifeOf(player)
		return {
			guideStep = life and S.Content.opening and S.Content.opening.guideStep(life),
			pull = if okP then pull else nil, -- (what one more brings: the next level's gift, or the streak's pay)
			rank = LETTERS[math.clamp(inc.readRank or 1, 1, 6)], word = X.danger(inc),
			lead = if lead ~= player then nameOf(lead) else nil, me = onward[player] or nil,
			yes = yes, others = others, gone = if gone then nameOf(gone) else nil,
			ways = (function()
				if not inst.ways then
					return nil
				end
				local list = {}
				for k, o in inst.ways do
					local w = Next.wayWords(player, o)
					w.id, w.color, w.fee = o.id, o.color, o.inc.ownerShort and ("held by " .. o.inc.ownerShort) or nil
					list[k] = w
				end
				return list
			end)(),
		}
	end
	function Next.stay(player: any)
		local D = S.HunterLive.dungeons
		local inst = D.of(player)
		if inst and inst.onward and inst.onward[player] then
			inst.onward[player] = nil
			D.tell(inst)
		end
	end
	-- a press on the light, or on the plate -> did it take them, or why not (and whether that is their yes, waiting
	-- for the leader's). The leader's takes whoever said yes.
	-- join: they pressed JOIN MINA, and nothing else will do.
	function Next.go(player: any, inc: any?, join: boolean?, which: number?): (boolean, string?, boolean?)
		local D = S.HunterLive.dungeons
		local inst = D and D.of(player)
		local life = lifeOf(player)
		if not inst or not inst.done or not S.sessions[player] or not life or not life.alive then
			return false, "Not from here."
		end
		local front = ahead(inst)
		if front then
			-- (in beside them)
			if not out(player, inst.nextGate) then
				return false, "Not from here."
			end
			local res = S.HunterLive.friends.join(player, S.sessions[player], front)
			if type(res) == "table" and not res.ok and S.pushTo then
				S.pushTo(player, { toast = res.error or "They have gone in without you." })
			end
			return true, nil
		end
		if join then
			inst.wentOn = nil
			D.tell(inst)
			return false, "The boss's door has shut in there. Go to a Gate of your own?"
		end
		local lead = leadOf(inst, player)
		inst.onward = inst.onward or {}
		if lead ~= player then
			if not inst.onward[player] then
				inst.onward[player] = true
				D.tell(inst)
				-- (said once a Gate, however often they change their mind; the leader's button has it as it stands)
				inst.saidReady = inst.saidReady or {}
				if not inst.saidReady[player] then
					inst.saidReady[player] = true
					D.tellOne(lead, { fx = "story", ends = true, who = "", line = nameOf(player) .. " is ready for the next Gate.", tone = "party" })
				end
			end
			return false, string.format("You're in. %s leads: you go when they press it.", nameOf(lead)), true
		end
		-- (which way: the first, if nobody said)
		local o = inst.ways and (inst.ways[which or 1] or inst.ways[1])
		inc = if o then o.inc else inc
		local rank = S.Engine.HunterWorld.playerRank(X.sim, life) or 1
		if not Next.fits(life, inc, rank) then
			local session = S.sessions[player]
			inc = Next.find(player, session.gateSpot and session.gateSpot.Position, true, o and inst.ways[if which == 2 then 1 else 2].inc)
		end
		if not inc then
			return false, "No Gate is open for you right now. One will be soon."
		end
		local with = {}
		for other in inst.onward do
			if other ~= player and other.Parent and D.of(other) == inst then
				table.insert(with, other)
			end
		end
		if not out(player, inc) then
			return false, "Not from here."
		end
		if o then
			-- (what it was picked for goes in with them: Dungeon.create takes it, once. The other one closes behind
			-- them if it was opened for this, with nobody at it)
			local way = table.clone(o.way)
			way.key = inc.key
			S.sessions[player].wayOn = way
			pcall(function()
				local book = S.Engine.HunterWorld.state(life).ways
				book.was = o.id
				book.alone = if WaysOn.PEOPLE[o.id] then 0 else math.min(9, (tonumber(book.alone) or 0) + 1)
				book.seen[o.id] = (tonumber(book.seen[o.id]) or 0) + 1
			end)
			for _, other in inst.ways do
				local g = other.inc
				if other ~= o and other.posted and g ~= inc and not g.closing and not g.inside and next(g.responded or {}) == nil then
					g.closing, g.resolved = true, true
					g.closeAt = os.clock() - g.t0 + 8
				end
			end
		end
		-- (a guild holds it and takes a fee: alone, its card says so first)
		X.enter(player, inc, if #with == 0 and X.access(life, inc).route == "paid" then nil else "solo")
		local battle = life.battle
		for _, other in with do
			local s = S.sessions[other]
			if s and out(other, inc) and battle and S.raidOffers and S.handlers.battleJoin then
				S.raidOffers[other] = { host = player.UserId, battle = battle, untilTime = os.clock() + 40 }
				local ok, res = pcall(S.handlers.battleJoin, other, s, { host = player.UserId, carried = true })
				local why = if not ok then "They have gone in without you." elseif type(res) == "table" and res.ok == false then res.error else nil
				if why and S.pushTo then
					S.pushTo(other, { toast = why })
				end
			end
		end
		-- (whoever is still in here: their button says JOIN now)
		local to = D.of(player)
		if to and to ~= inst and D.anyoneIn(inst) then
			inst.wentOn = player
			D.tell(inst)
		end
		return true, nil
	end

	-- out of a cleared Gate: one line on the next rank, or that its letter has come (said once)
	function Next.road(player: any)
		local session, life = S.sessions[player], lifeOf(player)
		local api = S.Content and S.Content.opening
		if not life or not life.alive or not S.pushTo then
			return
		end
		if life.flags.hw_reassess_waiting then
			if session.letterSaid ~= life then
				session.letterSaid = life
				for _, L in { "C", "B", "A" } do
					if life.flags["hw_on_aw_double_" .. L] then
						S.pushTo(player, { notice = { key = "rankroad", level = "important", tone = "good", title = "DOUBLE RANK-UP", text = string.format("The letter is at home: straight to %s-rank. Press MY LIFE.", L) } })
						return
					end
				end
				S.pushTo(player, { notice = { key = "rankroad", level = "important", tone = "good", title = "A LETTER FOR YOU", text = "The Association wants to measure you again: a higher rank. It's at home. Press MY LIFE." } })
			end
			return
		end
		session.letterSaid = nil
		local up = api and api.rankUp and api.rankUp(X.sim, life)
		if up then
			S.pushTo(player, { notice = { key = "rankroad", level = "say", tone = "info", text = up.text .. "." } })
		end
	end

	-- (put down by one: what it is, and how to go in)
	function Next.here(player: any, destination: any?): string
		local ch = player.Character
		local root = ch and ch.PrimaryPart
		local inc = root and (destination or Next.find(player, root.Position))
		if inc and flat(inc.pos, root.Position) <= T.far + 5 then
			return string.format("%s. Walk up and hold the entry button.", Next.word(inc))
		end
		return "No Gate is open for you right now. One will be soon."
	end

	Next.rode = setmetatable({}, { __mode = "k" }) :: any
	function Next.card(player: any, inc: any)
		X.enter(player, inc)
	end
	-- the taxi to a Gate: near its mouth
	function Next.ride(player: any): any
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local inc = root and Next.find(player, root.Position, true)
		if not inc then
			return { ok = false, error = "No Gate is open for you right now. One will be soon." }
		end
		local cf = Next.mouth(inc)
		pcall(function()
			player:RequestStreamAroundAsync(cf.Position, 3)
		end)
		if player.Character ~= ch or not X.walking[player] or X.walking[player].dungeon then
			return { ok = false, error = "Trip canceled." }
		end
		ch:PivotTo(cf)
		root.AssemblyLinearVelocity = Vector3.zero
		Next.rode[player] = inc
		return { ok = true, toast = "The taxi drops you at the Gate. " .. Next.word(inc) .. "." }
	end
	return Next
end

return NextGate
