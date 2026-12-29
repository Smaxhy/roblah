--[[
	BATTLES WITH FRIENDS (v0.16): the server side of turn-based boss fights (Engine/Battle.luau).

	* A fight starts when a player picks a choice with `battle` (handlers.choose). The fight
	  lives on that player's life (the host). Their crewmates on this server get an invitation:
	  "{name} is fighting {boss}. Join?" (only if they're free: alive, nothing open).
	* handlers.battleJoin { host, carried? }   a crewmate steps in. The boss gets more Health.
	  (BitLeveling) GOING IN CARRIED: a Hunter under the Gate's rank can come in only when
	  someone in the fight holds its rank (Engine/Carry). The invite says so ("You'll be carried:
	  reduced rewards", battleInvite.carry), and joining needs `carried = true` to say they saw it
	  (without it the reply is { ok = false, needCarry = true, carry }). Nobody to carry them:
	  no invite, and joining is refused.
	* handlers.battleAct { action, approach }   your move this turn. Every fighter chooses their
	  own; the turn resolves when everyone still standing has chosen.
	* handlers.battleGo {}            after BATTLE_WAIT seconds, anyone who has chosen can go
	  ahead without whoever hasn't (they guard).
	* (turns mode: pack.raid.turns, Engine/FightTurns) handlers.battleTurn { action, skill?,
	  order?, timing = { hit?, guard? } }   your choice this turn: attack, a skill, guard, a
	  potion, pull out; the timing taps are numbers 0..1 and the engine clamps them (nothing
	  beats a perfect tap). handlers.battleGame { result }   what happened in a boss moment
	  (hits, taps, a rune order, crystals broken): the engine scores it, clamped to a perfect
	  run, and an answer that comes in long after the game's time counts as timed out.
	Every fighter gets the new state pushed after every move; the one who acted gets it as the
	reply. A fighter who leaves the server is out of the fight; a host who leaves keeps the
	fight on their life and can finish it alone.
	* A Gate that is WALKED passes on instead (server/HunterLive/GatePass): S.fightWith says who is in
	  whose fight now, S.fightOut that somebody is out of theirs, S.fightOver that it has ended.
]]

local Players = game:GetService("Players")

local Battles = {}

local BATTLE_WAIT = 25

function Battles.install(S)
	local sim = S.sim
	local handlers = S.handlers
	local Battle = S.Engine.Battle

	local fightersOf = {} -- [hostUserId] = { userIds }, the host first
	local gameOpen = {} -- [hostUserId] = { game, at }: when the fight's boss moment opened
	local hostOf = {} -- [userId] = hostUserId, for anyone in someone's fight (the host too)
	local turnSince = {} -- [hostUserId] = os.clock() when the current turn opened
	local passedTo = {} -- [hostUserId] = who leads that fight now (a walked Gate that was passed on)

	local function lifeOfUser(userId: number)
		local session = S.sessionOf(userId)
		return session and session.profile.Data.life, session
	end

	-- the host's life, and every fighter's life by key
	local function gather(hostId: number)
		local hostLife = lifeOfUser(hostId)
		local lives, users = {}, {}
		for _, uid in fightersOf[hostId] or { hostId } do
			local life = lifeOfUser(uid)
			if life then
				lives[tostring(life.id)] = life
				users[tostring(life.id)] = uid
			end
		end
		return hostLife, lives, users
	end

	local function forget(hostId: number)
		for _, uid in fightersOf[hostId] or {} do
			if hostOf[uid] == hostId then
				hostOf[uid] = nil
			end
		end
		fightersOf[hostId] = nil
		turnSince[hostId] = nil
		gameOpen[hostId] = nil
		for was, now in passedTo do
			if now == hostId or was == hostId then
				passedTo[was] = nil
			end
		end
	end
	-- (a walked Gate, server/HunterLive/GatePass) who is in it, and whose fight it is from now on
	function S.fightWith(leadId: number, users: { number }, wasId: number?)
		if wasId and wasId ~= leadId then
			-- (and whoever led it before them)
			local before = { [wasId] = true }
			for was, now in passedTo do
				if now == wasId then
					before[was] = true
				end
			end
			forget(wasId)
			for was in before do
				passedTo[was] = leadId
			end
		end
		passedTo[leadId] = nil
		local list = { leadId }
		for _, uid in users do
			if uid ~= leadId then
				table.insert(list, uid)
			end
		end
		fightersOf[leadId] = list
		for _, uid in list do
			hostOf[uid] = leadId
		end
		turnSince[leadId] = turnSince[leadId] or os.clock()
	end
	-- somebody is out of it, and the others go on
	function S.fightOut(uid: number)
		local hostId = hostOf[uid]
		local list = hostId and hostId ~= uid and fightersOf[hostId]
		local i = list and table.find(list, uid)
		if i then
			table.remove(list, i)
			hostOf[uid] = nil
		end
	end
	-- and somebody who had lost the connection is back in it (HunterLive/GateSeats)
	function S.fightIn(leadId: number, uid: number)
		local list = fightersOf[leadId] or { leadId }
		fightersOf[leadId] = list
		if not table.find(list, uid) then
			table.insert(list, uid)
		end
		hostOf[leadId], hostOf[uid] = leadId, leadId
	end
	-- it has ended: everybody in it can be asked along again
	S.fightOver = forget

	-- who a player is fighting alongside: their own fight, or the one they joined
	local function hostFor(player: Player, life): number?
		if life and life.battle then
			if not fightersOf[player.UserId] then
				fightersOf[player.UserId] = { player.UserId }
				hostOf[player.UserId] = player.UserId
				turnSince[player.UserId] = os.clock()
			end
			return player.UserId
		end
		if life and life.battleWith then
			local host = hostOf[player.UserId]
			local hostLife = host and lifeOfUser(host)
			if hostLife and hostLife.battle and tostring(hostLife.id) == life.battleWith then
				return host
			end
			-- the fight they were in is gone (the host left, or the server restarted)
			life.battleWith = nil
		end
		return nil
	end

	local function viewFor(hostId: number, forUserId: number)
		local hostLife, lives = gather(hostId)
		local mine = lifeOfUser(forUserId)
		if not hostLife or not hostLife.battle or not mine then
			return nil
		end
		local v = Battle.view(sim, hostLife, lives, tostring(mine.id))
		if v then
			local waited = os.clock() - (turnSince[hostId] or os.clock())
			local me = nil
			for _, f in v.fighters do
				if f.me then
					me = f
				end
			end
			v.canGo = me ~= nil and me.acted and #v.waitingOn > 0 and waited >= BATTLE_WAIT
			v.goIn = math.max(0, math.ceil(BATTLE_WAIT - waited))
			v.withFriends = #(fightersOf[hostId] or {}) > 1
		end
		return v
	end

	-- every fighter's response: their life, their own entries, and the fight as they see it
	local function responseFor(hostId: number, uid: number, report, done)
		local session = S.sessionOf(uid)
		if not session then
			return nil
		end
		local res = S.lifeResponse(session, report)
		res.battle = if done then nil else viewFor(hostId, uid)
		res.battleDone = done
		return res
	end

	local function broadcast(hostId: number, reportsByKey, actingUserId: number?, done)
		local _hostLife, _lives, users = gather(hostId)
		local mine = nil
		for key, uid in users do
			local report = reportsByKey and reportsByKey[key]
			local res = responseFor(hostId, uid, report, done)
			if res then
				if uid == actingUserId then
					mine = res
				else
					local p = Players:GetPlayerByUserId(uid)
					if p then
						S.pushTo(p, res)
					end
				end
			end
		end
		return mine
	end

	-- after a turn: is it over?
	local function afterTurn(hostId: number, reports, actingUserId: number)
		local hostLife = lifeOfUser(hostId)
		local done = nil
		if hostLife and not hostLife.battle then
			done = hostLife.battleDone
		end
		turnSince[hostId] = os.clock()
		-- (turns mode) a boss moment just opened: its clock starts now
		local g = hostLife and hostLife.battle and hostLife.battle.game
		if g and not (gameOpen[hostId] and gameOpen[hostId].game == g) then
			gameOpen[hostId] = { game = g, at = os.clock() }
		end
		local mine = broadcast(hostId, reports, actingUserId, done)
		if done then
			forget(hostId)
		end
		return mine
	end

	-- ── (BitLeveling) GOING IN CARRIED (Engine/Carry) ──────────────────────────
	-- the Gate's rank: the walked dungeon's own, else its last stage's boss
	local Carry = S.Engine.Carry
	local HW = S.Engine.HunterWorld
	local function gateRankOf(hostId: number, hostLife: any): number
		local live = S.HunterLive and S.HunterLive.dungeons
		local hp = Players:GetPlayerByUserId(hostId)
		local inst = live and hp and live.of(hp)
		if inst and tonumber(inst.rank) then
			return inst.rank
		end
		local b = hostLife and hostLife.battle
		local stages = b and b.stages
		local last = if type(stages) == "table" and #stages > 0 then stages[#stages].boss else (b and b.boss)
		return Carry.rankOfDef(Battle.def(sim, last))
	end
	local function rankOfLife(life: any): number
		return if HW and life then HW.playerRank(sim, life) else 0
	end
	-- would this life be carried into the host's fight? (nil: no; false: it can't come in at all;
	-- else { gate, own, share, by, words })
	local function carryFor(hostId: number, life: any): any
		if not Carry then
			return nil
		end
		local hostLife = lifeOfUser(hostId)
		local gate = gateRankOf(hostId, hostLife)
		local own = rankOfLife(life)
		if Carry.gap(own, gate) <= 0 then
			return nil
		end
		local by, top = nil, 0
		for _, uid in fightersOf[hostId] or { hostId } do
			local other = lifeOfUser(uid)
			local rk = rankOfLife(other)
			if other and rk >= gate and rk > top then
				by, top = other.first or S.say("your crewmate"), rk
			end
		end
		if not by then
			return false
		end
		return { gate = gate, own = own, share = Carry.share(own, gate), by = by, words = Carry.words(own, gate, by) }
	end
	-- the fight's fighters: who of them is carried now (a member who holds the rank may have just come in)
	local function markCarried(hostId: number)
		local hostLife, lives = gather(hostId)
		local b = hostLife and hostLife.battle
		if not b or not Carry then
			return
		end
		local ranks = {}
		for key, l in lives do
			ranks[key] = rankOfLife(l)
		end
		local who = Carry.party(ranks, gateRankOf(hostId, hostLife)) or {}
		for _, f in b.fighters or {} do
			f.carried = who[f.key]
		end
	end

	-- crewmates who could step in: on this server, alive, nothing open
	local function invite(player: Player, life)
		local crew = S.Crews and S.Crews.crewOf and S.Crews.crewOf(player.UserId)
		if not crew then
			return
		end
		if not life.battle then
			return -- (walked, not played on cards: whoever comes along is asked in the city)
		end
		local def = Battle.def(sim, life.battle.boss)
		for _, uid in crew.members do
			if uid ~= player.UserId and not hostOf[uid] then
				local other = lifeOfUser(uid)
				local p = Players:GetPlayerByUserId(uid)
				if p and other and other.alive and not other.pending and not other.run and not other.battle and not other.battleWith and not other.duel then
					-- (a Gate over their rank: only with someone in there who holds it, and they're told)
					local carry = carryFor(player.UserId, other)
					if carry ~= false then
						S.pushTo(p, { battleInvite = { host = player.UserId, hostName = player.DisplayName, boss = def and def.name or "a boss", title = life.battle.title, walk = life.battle.physical == true, carry = carry } })
					end
				end
			end
		end
	end

	-- a fight starts from a choice: register it, and tell the crew
	local baseChoose = handlers.choose
	function handlers.choose(player, session, payload)
		local res = baseChoose(player, session, payload)
		local life = session.profile.Data.life
		if type(res) == "table" and res.ok and life and life.battle then
			passedTo[player.UserId] = nil -- (asked in by them now means this one)
			fightersOf[player.UserId] = { player.UserId }
			hostOf[player.UserId] = player.UserId
			turnSince[player.UserId] = os.clock()
			-- (BitLeveling) a raid is a place: the player's own character is put in its dungeon
			-- and fights it there (server/HunterLive/Dungeon.luau). Where there is no live world
			-- to walk in, the fight plays out as Engine/Battle's raid instead.
			local live = S.HunterLive
			if live and live.enterDungeon and live.enterDungeon(player, session) then
				res.dungeon = true
				res.battle = nil
			else
				res.battle = viewFor(player.UserId, player.UserId)
			end
			if session.gatePartyMode then
                if life.battle then life.battle.inviteOnly=true end
            else
                task.defer(invite, player, life)
            end
		end
		return res
	end

	function handlers.battleJoin(player, session, payload)
		if type(payload) ~= "table" or type(payload.host) ~= "number" then
			return { ok = false, error = "Bad request." }
		end
		local hostId = math.floor(payload.host)
		hostId = passedTo[hostId] or hostId -- (asked in by somebody who isn't in it any more: it's still on)
		local life = session.profile.Data.life
		if not life or not life.alive then
			return { ok = false, error = "Start a life first." }
		end
		-- (they were in it, and lost the connection: their own place in there is still theirs)
		local seats = S.HunterLive and S.HunterLive.dungeons and S.HunterLive.dungeons.seats
		if seats and life.gateSeat then
			local lead = Players:GetPlayerByUserId(hostId)
			local inst = lead and S.HunterLive.dungeons.of(lead)
			if inst and seats.holds(player, session, inst) then
				return seats.back(player, session)
			end
		end
		if life.pending or life.run or life.battle or life.battleWith or life.duel then
			return { ok = false, error = "Finish what you're doing first." }
		end
		local crew = S.Crews and S.Crews.crewOf and S.Crews.crewOf(player.UserId)
		local offer=S.raidOffers and S.raidOffers[player]
        local hostRecord=lifeOfUser(hostId)
        local invited=offer and offer.host==hostId and offer.untilTime>=os.clock() and hostRecord and hostRecord.battle==offer.battle
        if invited and (not life.flags.licensed or life.age<12 or not session.openingFinished) then
            return {ok=false,error="A Hunter licence is required."}
        end
		-- (BitLeveling) nobody walks into a Gate before Rank Day and a licence, a friend's Gate neither
		local closed = if sim.pack.hunterWorld then S.Engine.HunterWorld.cityClosed(sim, life) else nil
		if closed then
			return { ok = false, error = closed }
		end
        if not invited and hostRecord and hostRecord.battle and hostRecord.battle.inviteOnly then
            return {ok=false,error="This raid requires a current invitation."}
        end
        if not invited and (not crew or not table.find(crew.members, hostId)) then
			return { ok = false, error = S.say("You can only join your crew's fights.") }
		end
		local hostLife = lifeOfUser(hostId)
		if not hostLife or not hostLife.battle or not fightersOf[hostId] then
			return { ok = false, error = "That fight is over." }
		end
		-- (BitLeveling) over your rank: only carried, and only once you've said yes to it
		local carry = carryFor(hostId, life)
		if carry == false then
			return { ok = false, error = "That Gate is over your rank, and nobody in there holds its rank. Nobody can carry you in." }
		elseif carry and payload.carried ~= true then
			return { ok = false, needCarry = true, carry = carry, error = carry.words }
		end
		local ok, why = Battle.join(sim, hostLife, life)
		if not ok then
			return { ok = false, error = why }
		end
		if invited then S.raidOffers[player]=nil end
		table.insert(fightersOf[hostId], player.UserId)
		hostOf[player.UserId] = hostId
		markCarried(hostId)
		-- (BitLeveling) a walked raid: the crewmate goes through the same Gate in person
		if hostLife.battle.physical then
			local live = S.HunterLive
			if live and live.enterDungeon and live.enterDungeon(player, session) then
				return { ok = true, dungeon = true, toast = if carry then string.format("You go through the Gate after them. %s is carrying you: reduced rewards.", tostring(carry.by)) else "You go through the Gate after them." }
			end
		end
		local mine = broadcast(hostId, nil, player.UserId, nil)
		mine = mine or { ok = true }
		mine.toast = "You step into the fight."
		return mine
	end

	function handlers.battleAct(player, session, payload)
		if type(payload) ~= "table" or type(payload.action) ~= "string" then
			return { ok = false, error = "Bad request." }
		end
		local life = session.profile.Data.life
		local hostId = hostFor(player, life)
		if not hostId then
			return { ok = false, error = "There's no fight going on." }
		end
		local hostLife, lives = gather(hostId)
		local approach = if type(payload.approach) == "string" then payload.approach else nil
		local reports, why = Battle.act(sim, hostLife, lives, tostring(life.id), payload.action, approach)
		if not reports and why then
			return { ok = false, error = why }
		end
		if not reports then
			-- chosen; waiting for the others
			local mine = broadcast(hostId, nil, player.UserId, nil)
			mine = mine or { ok = true }
			return mine
		end
		local mine = afterTurn(hostId, reports, player.UserId)
		return mine or { ok = true }
	end

	function handlers.battleGo(player, session, _payload)
		local life = session.profile.Data.life
		local hostId = hostFor(player, life)
		if not hostId then
			return { ok = false, error = "There's no fight going on." }
		end
		local v = viewFor(hostId, player.UserId)
		if not v or not v.canGo then
			return { ok = false, error = "Give them a moment." }
		end
		local hostLife, lives = gather(hostId)
		-- (raid mode: going ahead plays on to the next checkpoint; whoever hasn't pressed fights on)
		-- (turns mode: one turn, and whoever hasn't chosen guards)
		local reports, why
		if hostLife and hostLife.battle and hostLife.battle.turns then
			reports, why = Battle.resolve(sim, hostLife, lives)
		elseif hostLife and hostLife.battle and hostLife.battle.auto then
			reports, why = Battle.run(sim, hostLife, lives)
		else
			reports, why = Battle.resolve(sim, hostLife, lives)
		end
		if not reports then
			return { ok = false, error = why }
		end
		return afterTurn(hostId, reports, player.UserId) or { ok = true }
	end

	-- (turns mode) a choice for this turn, with its taps
	local function num(x: any): number?
		return if type(x) == "number" and x == x then x else nil
	end
	function handlers.battleTurn(player, session, payload)
		if type(payload) ~= "table" or type(payload.action) ~= "string" then
			return { ok = false, error = "Bad request." }
		end
		local life = session.profile.Data.life
		local hostId = hostFor(player, life)
		if not hostId then
			return { ok = false, error = "There's no fight going on." }
		end
		local hostLife, lives = gather(hostId)
		local timing = if type(payload.timing) == "table" then { hit = num(payload.timing.hit), guard = num(payload.timing.guard) } else nil
		local choice = {
			action = payload.action,
			skill = if type(payload.skill) == "string" then payload.skill else nil,
			order = if type(payload.order) == "string" then payload.order else nil,
			timing = timing,
		}
		local reports, why = Battle.turn(sim, hostLife, lives, tostring(life.id), choice)
		if not reports and why then
			return { ok = false, error = why }
		end
		if not reports then
			local mine = broadcast(hostId, nil, player.UserId, nil)
			return mine or { ok = true }
		end
		return afterTurn(hostId, reports, player.UserId) or { ok = true }
	end

	-- (turns mode) a boss moment's result: only the fields a game has, as numbers
	function handlers.battleGame(player, session, payload)
		local life = session.profile.Data.life
		local hostId = hostFor(player, life)
		if not hostId then
			return { ok = false, error = "There's no fight going on." }
		end
		local raw = type(payload) == "table" and payload.result
		local input = nil
		if type(raw) == "table" then
			input = { hits = num(raw.hits), taps = num(raw.taps), broken = num(raw.broken), left = num(raw.left), mistakes = num(raw.mistakes), timedOut = raw.timedOut == true }
			if type(raw.order) == "table" then
				input.order = {}
				for i = 1, math.min(8, #raw.order) do
					input.order[i] = num(raw.order[i]) or -1
				end
			end
		end
		local hostLife, lives = gather(hostId)
		local open = gameOpen[hostId]
		local elapsed = if open and hostLife and hostLife.battle and open.game == hostLife.battle.game then os.clock() - open.at else nil
		local reports, why = Battle.game(sim, hostLife, lives, tostring(life.id), input, elapsed)
		if not reports and why then
			return { ok = false, error = why }
		end
		if not reports then
			local mine = broadcast(hostId, nil, player.UserId, nil)
			return mine or { ok = true }
		end
		return afterTurn(hostId, reports, player.UserId) or { ok = true }
	end

	-- someone leaves: out of any fight they joined (the host keeps theirs on their life)
	Players.PlayerRemoving:Connect(function(p)
		-- (a Gate that is walked goes to the next of them first, whichever of us hears it first)
		local live = S.HunterLive and S.HunterLive.dungeons
		if live and live.left then
			pcall(live.left, p)
		end
		local hostId = hostOf[p.UserId]
		if hostId and hostId ~= p.UserId and fightersOf[hostId] then
			local list = fightersOf[hostId]
			local i = table.find(list, p.UserId)
			if i then
				table.remove(list, i)
			end
			hostOf[p.UserId] = nil
		elseif hostId == p.UserId then
			-- the host left: the friends' side of the fight ends
			for _, uid in fightersOf[p.UserId] or {} do
				if uid ~= p.UserId then
					local other = lifeOfUser(uid)
					if other then
						other.battleWith = nil
					end
					local op = Players:GetPlayerByUserId(uid)
					if op then
						S.pushTo(op, { toast = p.DisplayName .. " left. The fight is over for you.", battle = false })
					end
				end
			end
			forget(p.UserId)
		end
	end)

	S.battleViewFor = function(player: Player, life)
		local hostId = hostFor(player, life)
		return hostId and viewFor(hostId, player.UserId) or nil
	end
end

return Battles
