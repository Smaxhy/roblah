--[[
	Duels: fight a friend. Where the live city runs (server/HunterLive), a duel is FOUGHT FOR REAL:
	both players' own characters are put in a sparring hall and have it out with every move they
	have (server/HunterLive/Arena.luau); when it's over, what it cost each of them goes back to
	their lives through Engine/Pvp.finish, the same way a duel in turns does.

	(v0.17) Without the live city, a duel is fought in turns (Engine/Pvp.luau): every turn both
	players choose (a way of fighting, Guard, Feint, Patch up, Yield), the choices stay hidden
	until both are in, and the turn plays out on both screens. After DUEL_WAIT seconds, a
	player who has chosen can go ahead (the other guards). Leaving the server mid-duel yields.
		handlers.duelAct { action, approach }    your move this turn
		handlers.duelGo {}                        go ahead without the other's move
	(turns mode: pack.raid.turns) duelAct takes { action = attack | skill | guard | potion | yield,
	skill?, timing = { hit?, guard? } } (Engine/Pvp: the engine clamps the taps). A sparring round
	with someone the game plays (an event choice's `spar`: life.duel = { npc = true, state }) is
	fought on the same screen: duelAct plays your move and theirs (Sim:sparAct).

	* You can challenge a linked friend or a crewmate who is online, alive and free (no open
	  decision, not on an expedition), both 14 or older. One duel per pair per year of life.
	* A friendly duel ends at first blood: the loser is hurt (never below 1 Fortitude), the
	  winner's nerve grows.
	* If both players turned on rough play, it's a blood duel: the loser can die.
	* Challenges expire after INVITE_SECONDS.
]]

local Players = game:GetService("Players")

local Duels = {}

local INVITE_SECONDS = 60
local COOLDOWN = 12 -- seconds between challenges from one player
local MIN_AGE = 14
local DUEL_WAIT = 25 -- (v0.17) seconds before someone who has chosen can go ahead

function Duels.install(S)
	local sim = S.sim
	local Engine = S.Engine
	local handlers = S.handlers
	local invites = {} -- [toUserId] = { [fromUserId] = { at, rough } }
	local lastSent = {} -- [userId] = os.clock()
	local fought = {} -- ["a:b"] = "ageA:ageB" of the last duel
	local Pvp = Engine.Pvp
	local active = {} -- (v0.17) ["a:b"] = { d = Pvp duel, a = userId, b = userId, since = os.clock() }
	local duelOf = {} -- [userId] = "a:b"

	local function pairKey(a: number, b: number): string
		if a < b then
			return a .. ":" .. b
		end
		return b .. ":" .. a
	end

	local function sameCrew(a: number, b: number): boolean
		local Crews = S.Crews
		local crew = Crews and Crews.crewOf(a)
		return crew ~= nil and table.find(crew.members, b) ~= nil
	end

	local function rough(data): boolean
		return data.settings ~= nil and data.settings.rough == true
	end

	-- why these two can't duel right now (nil = they can)
	-- (inWorld: a challenge made face to face in the live city, by walking up to someone: no need
	-- to be linked friends or crewmates for that)
	local function blocked(aId: number, aSession, bId: number, bSession, inWorld: boolean?): string?
		if aId == bId then
			return "You can't duel yourself."
		end
		if not bSession then
			return "They're not here right now."
		end
		local aData, bData = aSession.profile.Data, bSession.profile.Data
		local linked = aData.links[tostring(bId)] ~= nil and bData.links[tostring(aId)] ~= nil
		if not linked and not sameCrew(aId, bId) and not inWorld then
			return "You can only duel linked friends and crewmates."
		end
		local a, b = aData.life, bData.life
		if not (a and a.alive) then
			return "Start a life first."
		end
		if not (b and b.alive) then
			return "They're between lives."
		end
		if a.age < MIN_AGE or b.age < MIN_AGE then
			return "Duels are for ages " .. MIN_AGE .. " and up."
		end
		if a.pending or b.pending then
			return "Finish the decision on screen first."
		end
		if a.run or b.run then
			return "Not in the middle of an expedition."
		end
		if a.battle or a.battleWith or b.battle or b.battleWith then
			return "Not in the middle of a fight."
		end
		if a.duel or b.duel or duelOf[aId] or duelOf[bId] then
			return "One of you is already in a duel."
		end
		local key = pairKey(aId, bId)
		local ages = if aId < bId then a.age .. ":" .. b.age else b.age .. ":" .. a.age
		if fought[key] == ages then
			return "You two already fought this year. Age up first."
		end
		return nil
	end

	local function challenge(player, session, targetId: number?, inWorld: boolean?)
		if not targetId then
			return { ok = false, error = "Who do you want to duel?" }
		end
		if os.clock() - (lastSent[player.UserId] or -100) < COOLDOWN then
			return { ok = false, error = "Catch your breath first." }
		end
		local target, targetPlayer = S.sessionOf(targetId)
		local why = blocked(player.UserId, session, targetId, target, inWorld)
		if why then
			return { ok = false, error = why }
		end
		lastSent[player.UserId] = os.clock()
		local blood = rough(session.profile.Data) and rough(target.profile.Data)
		invites[targetId] = invites[targetId] or {}
		invites[targetId][player.UserId] = { at = os.clock(), rough = blood }
		local life = session.profile.Data.life
		S.pushTo(targetPlayer, {
			duelInvite = {
				userId = player.UserId,
				name = player.DisplayName,
				character = string.format("%s %s, %d", life.first, life.last, life.age),
				style = life.style and sim.pack.styles and sim.pack.styles[life.style] and sim.pack.styles[life.style].name or nil,
				rough = blood,
			},
		})
		return { ok = true, toast = "Challenge sent to " .. targetPlayer.DisplayName .. "." }
	end
	function handlers.duelChallenge(player, session, payload)
		return challenge(player, session, type(payload) == "table" and tonumber(payload.userId) or nil, false)
	end
	-- face to face in the live city (server/HunterLive: the prompt on a Hunter's character)
	S.Duels = {
		challengeInWorld = function(fromPlayer: Player, toPlayer: Player): any
			local session = S.sessions and S.sessions[fromPlayer]
			if not session then
				return { ok = false, error = "Not now." }
			end
			return challenge(fromPlayer, session, toPlayer.UserId, true)
		end,
	}

	-- (v0.17) A DUEL IN TURNS: who's in it, what each sees, and how it ends
	local function livesOf(entry)
		local sa, sb = S.sessionOf(entry.a), S.sessionOf(entry.b)
		local la = sa and sa.profile.Data.life
		local lb = sb and sb.profile.Data.life
		local lives = {}
		if la then
			lives[tostring(la.id)] = la
		end
		if lb then
			lives[tostring(lb.id)] = lb
		end
		return lives, la, lb
	end

	local function viewFor(entry, uid: number)
		local lives, la, lb = livesOf(entry)
		local life = if uid == entry.a then la else lb
		if not life then
			return nil
		end
		local v = Pvp.view(sim, entry.d, lives, tostring(life.id))
		if v then
			local waited = os.clock() - entry.since
			v.canGo = v.me.chosen and not v.them.chosen and waited >= DUEL_WAIT and not v.done and not entry.d.live
			v.goIn = math.max(0, math.ceil(DUEL_WAIT - waited))
			-- (fought for real: no duel screen, the fight is in the hall)
			v.live = entry.d.live or nil
		end
		return v
	end

	local function forget(entry)
		local key = pairKey(entry.a, entry.b)
		active[key] = nil
		if duelOf[entry.a] == key then
			duelOf[entry.a] = nil
		end
		if duelOf[entry.b] == key then
			duelOf[entry.b] = nil
		end
	end

	-- the end: what it did to both lives, the news, and the year's duel used up
	local function finish(entry)
		local lives, la, lb = livesOf(entry)
		local reports = Pvp.finish(sim, entry.d, lives)
		for _, life in lives do
			life.duel = nil
		end
		if la and lb then
			fought[pairKey(entry.a, entry.b)] = if entry.a < entry.b then la.age .. ":" .. lb.age else lb.age .. ":" .. la.age
			local winner = if entry.d.winner == tostring(la.id) then la else lb
			local loser = if winner == la then lb else la
			if S.City and S.City.news then
				pcall(S.City.news, string.format("%s %s %s %s in a %sduel, in %s.", winner.first, winner.last, if entry.d.blood and not loser.alive then "killed" else "beat", loser.first .. " " .. loser.last, if entry.d.blood then "blood " else "", Pvp.length(entry.d)), if entry.d.blood then "danger" else "good")
			end
		end
		forget(entry)
		return reports
	end

	-- every side gets its view; after the end, its life too
	local function broadcast(entry, actingUid: number?, reports)
		local mine = nil
		for _, uid in { entry.a, entry.b } do
			local session = S.sessionOf(uid)
			if session then
				local life = session.profile.Data.life
				local res
				if entry.d.done then
					res = S.lifeResponse(session, reports and life and reports[tostring(life.id)])
					res.duelDone = viewFor(entry, uid) or { done = true }
				else
					res = S.lifeResponse(session, nil)
					res.duel = viewFor(entry, uid)
				end
				if uid == actingUid then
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

	-- a duel fought for real is over (server/HunterLive/Arena): what it cost each of them, in
	-- their own Health, and Pvp.finish does the rest
	local function liveEnd(entry, r)
		if entry.d.done then
			return
		end
		local _, la, lb = livesOf(entry)
		local vital = sim.vital
		for _, pair in { { entry.a, la }, { entry.b, lb } } do
			local uid, life = pair[1], pair[2]
			if life then
				local side = entry.d.sides[tostring(life.id)]
				local p = Players:GetPlayerByUserId(uid)
				local share = (p and r.share and r.share[p]) or (if r.loser and r.loser.UserId == uid then 1 else 0)
				if side then
					side.taken = math.floor(share * (life.stats[vital] or 0) + 0.5)
					side.hp = math.max(0, side.start - side.taken)
				end
				if r.winner and r.winner.UserId == uid then
					entry.d.winner = tostring(life.id)
				end
			end
		end
		entry.d.done = true
		entry.d.seconds = r.seconds
		local reports = finish(entry)
		broadcast(entry, nil, reports)
	end

	local function startDuel(aPlayer: Player, aSession, bPlayer: Player, bSession, blood: boolean)
		local a, b = aSession.profile.Data.life, bSession.profile.Data.life
		local entry = { d = Pvp.start(sim, a, b, blood), a = aPlayer.UserId, b = bPlayer.UserId, since = os.clock() }
		local key = pairKey(entry.a, entry.b)
		active[key] = entry
		duelOf[entry.a] = key
		duelOf[entry.b] = key
		a.duel = { with = entry.b }
		b.duel = { with = entry.a }
		-- where the live city runs, it's fought for real: both are put in a sparring hall
		local arena = S.HunterLive and S.HunterLive.arena
		if arena then
			entry.d.live = true
			local ok = arena.start(aPlayer, aSession, bPlayer, bSession, {
				blood = blood,
				onEnd = function(r)
					liveEnd(entry, r)
				end,
			})
			if not ok then
				entry.d.live = nil
			end
		end
		-- each side sees the other's real figure across the duel screen (or, fought for real,
		-- across the ring)
		local resA = S.lifeResponse(aSession, nil)
		resA.duel = viewFor(entry, entry.a)
		resA.toast = bPlayer.DisplayName .. " accepted. " .. (if entry.d.live then "To the hall." else "Choose your move.")
		local resB = S.lifeResponse(bSession, nil)
		resB.duel = viewFor(entry, entry.b)
		return resA, resB
	end

	local function entryFor(player: Player, session)
		local key = duelOf[player.UserId]
		local entry = key and active[key]
		local life = session.profile.Data.life
		if not entry and life and life.duel and not life.duel.npc then
			-- a duel that ended without us (the server restarted, or the other side left)
			life.duel = nil
		end
		return entry, life
	end

	function handlers.duelAct(player, session, payload)
		if type(payload) ~= "table" or type(payload.action) ~= "string" then
			return { ok = false, error = "Bad request." }
		end
		local entry, life = entryFor(player, session)
		local timing = nil
		if type(payload.timing) == "table" then
			local function num(x: any): number?
				return if type(x) == "number" and x == x then x else nil
			end
			timing = { hit = num(payload.timing.hit), guard = num(payload.timing.guard) }
		end
		local extra = { skill = if type(payload.skill) == "string" then payload.skill else nil, timing = timing }
		-- (turns mode) a sparring round with someone the game plays
		if not entry and life and life.duel and life.duel.npc and life.duel.live then
			return { ok = false, error = "This fight is in the street: fight it there." }
		end
		if not entry and life and life.duel and life.duel.npc then
			local report, why = sim:sparAct(life, payload.action, extra)
			if not report then
				return { ok = false, error = why }
			end
			local res = S.lifeResponse(session, report)
			if report.duelDone then
				res.duelDone = report.duelDone
			else
				res.duel = sim:sparView(life)
			end
			return res
		end
		if not entry or not life then
			return { ok = false, error = "There's no duel going on." }
		end
		if entry.d.live then
			return { ok = false, error = "Fight it out in the hall." }
		end
		local lives = livesOf(entry)
		local approach = if type(payload.approach) == "string" then payload.approach else nil
		local both, why = Pvp.choose(sim, entry.d, lives, tostring(life.id), payload.action, approach, extra)
		if why then
			return { ok = false, error = why }
		end
		if both then
			Pvp.resolve(sim, entry.d, lives)
			entry.since = os.clock()
			local reports = if entry.d.done then finish(entry) else nil
			return broadcast(entry, player.UserId, reports) or { ok = true }
		end
		return broadcast(entry, player.UserId, nil) or { ok = true }
	end

	function handlers.duelGo(player, session, _payload)
		local entry = entryFor(player, session)
		if not entry then
			return { ok = false, error = "There's no duel going on." }
		end
		local v = viewFor(entry, player.UserId)
		if not v or not v.canGo then
			return { ok = false, error = "Give them a moment." }
		end
		Pvp.resolve(sim, entry.d, livesOf(entry))
		entry.since = os.clock()
		local reports = if entry.d.done then finish(entry) else nil
		return broadcast(entry, player.UserId, reports) or { ok = true }
	end

	-- a duel that outlived its server (or its other player) doesn't hold a life hostage
	local baseHello = handlers.hello
	if baseHello then
		function handlers.hello(player, session, payload)
			local life = session.profile.Data.life
			if life and life.duel and not life.duel.npc and not duelOf[player.UserId] then
				life.duel = nil
			end
			local res = baseHello(player, session, payload)
			local entry = duelOf[player.UserId] and active[duelOf[player.UserId]]
			if type(res) == "table" and entry then
				res.duel = viewFor(entry, player.UserId)
			elseif type(res) == "table" and life and life.duel and life.duel.npc then
				res.duel = sim:sparView(life)
			end
			return res
		end
	end

	-- (turns mode) a sparring round starts from a choice: its screen opens with the reply
	local baseChoose = handlers.choose
	if baseChoose then
		function handlers.choose(player, session, payload)
			local res = baseChoose(player, session, payload)
			local life = session.profile.Data.life
			if type(res) == "table" and res.ok and life and life.duel and life.duel.npc then
				-- (a Hunter-killer met while walking the city is fought there, for real:
				-- server/HunterLive/Killers; anywhere else, on the screen in turns)
				local K = S.HunterLive and S.HunterLive.killers
				local okK, live = false, nil
				if K then
					okK, live = pcall(K.start, player, session, life)
				end
				if okK and live then
					res.liveDuel = live
					res.toast = live.name .. " is here. Fight!"
				else
					res.duel = sim:sparView(life)
				end
			end
			return res
		end
	end

	function handlers.duelRespond(player, session, payload)
		local fromId = type(payload) == "table" and tonumber(payload.userId)
		local inv = fromId and invites[player.UserId] and invites[player.UserId][fromId]
		if not inv or os.clock() - inv.at > INVITE_SECONDS then
			if fromId and invites[player.UserId] then
				invites[player.UserId][fromId] = nil
			end
			return { ok = false, error = "That challenge has run out." }
		end
		invites[player.UserId][fromId] = nil
		local challenger, challengerPlayer = S.sessionOf(fromId)
		if payload.accept ~= true then
			if challengerPlayer then
				S.pushTo(challengerPlayer, { toast = player.DisplayName .. " turned down your duel." })
			end
			return { ok = true }
		end
		local why = blocked(fromId, challenger, player.UserId, session)
		if why or not challengerPlayer then
			return { ok = false, error = why or "They left." }
		end
		local resA, resB = startDuel(challengerPlayer, challenger, player, session, inv.rough)
		S.pushTo(challengerPlayer, resA)
		return resB
	end

	-- who you could duel right now (linked friends and crewmates who are online)
	function handlers.duelTargets(player, session)
		local out = {}
		local seen = {}
		local function consider(userId: number)
			if seen[userId] or userId == player.UserId then
				return
			end
			seen[userId] = true
			local other, otherPlayer = S.sessionOf(userId)
			if not otherPlayer then
				return
			end
			local life = other.profile.Data.life
			local why = blocked(player.UserId, session, userId, other)
			table.insert(out, {
				userId = userId,
				name = otherPlayer.DisplayName,
				character = if life and life.alive then string.format("%s %s, %d", life.first, life.last, life.age) else nil,
				appearance = if life and life.alive then sim:appearance(life) else nil,
				blocked = why,
				rough = rough(session.profile.Data) and rough(other.profile.Data),
			})
		end
		for key in session.profile.Data.links do
			local id = tonumber(key)
			if id then
				consider(id)
			end
		end
		local Crews = S.Crews
		local crew = Crews and Crews.crewOf(player.UserId)
		for _, id in (crew and crew.members) or {} do
			consider(id)
		end
		return { ok = true, targets = out }
	end

	Players.PlayerRemoving:Connect(function(p)
		invites[p.UserId] = nil
		lastSent[p.UserId] = nil
		-- (v0.17) leaving mid-duel is a yield
		local key = duelOf[p.UserId]
		local entry = key and active[key]
		if entry and not entry.d.done then
			local session = S.sessionOf(p.UserId)
			local life = session and session.profile.Data.life
			if life then
				pcall(function()
					local lives = livesOf(entry)
					Pvp.choose(sim, entry.d, lives, tostring(life.id), "yield", nil)
					Pvp.resolve(sim, entry.d, lives)
					local reports = finish(entry)
					broadcast(entry, p.UserId, reports)
				end)
			else
				-- their life is already gone from the server: the other side's duel just ends
				local otherId = if entry.a == p.UserId then entry.b else entry.a
				local otherSession = S.sessionOf(otherId)
				local otherLife = otherSession and otherSession.profile.Data.life
				if otherLife then
					otherLife.duel = nil
				end
				local op = Players:GetPlayerByUserId(otherId)
				if op then
					S.pushTo(op, { toast = p.DisplayName .. " left. The duel is over.", duelDone = { done = true, abandoned = true } })
				end
			end
			forget(entry)
		end
	end)

	S.duelViewFor = function(player: Player)
		local key = duelOf[player.UserId]
		local entry = key and active[key]
		return entry and viewFor(entry, player.UserId) or nil
	end
end

return Duels
