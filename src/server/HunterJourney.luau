--[[
	THE HUNTER'S JOURNEY on the server (BitLeveling): the Journal and the Legacy book's requests,
	and the live city's records feeding the Journal. The rules are shared code
	(Games/BitLeveling/Journey.luau, Legacy.luau, Collection.luau); this only asks them.

	Handlers (Request remote), each answers { ok, journal?, legacy?, toast? | error }:
		jnOpen     {}                       the Journal (and the Legacy book behind its third tab)
		jnClaim    { id, pick? }            claim a ready quest (pick: which of its choices)
		           { all = "main" | "side" } every ready one of that page that asks nothing (claimed: their ids)
		jnSeen     {}                       the Journal's new rows have been seen
		lgOpen     {}                       the Legacy book
		lgChoose   { perks?, heirloom?, birthplace? }
		                                    what the next life of this house starts with
	The life's own screen keeps up: a claim pushes the life response (money, stats, the feed).

	THE LIVE CITY'S RECORDS. The walked city keeps a player's records in data.hlProg.stats
	(server/HunterLive/Progress.luau). A life's Journal counts what they grew by since the life
	began (Journey.liveStats reads them; Legacy.onLifeStart snapshots them at birth). A Gate
	walked into and cleared (Progress.gateEnd, wrapped here) also adds its dungeon type to the
	collection book, when the Gate says which (inst.dungeonType, inst.typeId or inst.theme).

	The three hooks in server/init.luau (one line each): Legacy.birthplace before a life is born,
	Legacy.onLifeStart when it is, Legacy.onLifeEnd in recordDeath.
]]

local HunterJourney = {}

function HunterJourney.install(S)
	local Content = S.Content
	local Journey = Content.journey
	local Legacy = Content.legacy
	if not Journey or not Legacy then
		return
	end
	local sim = S.sim

	local function lifeOf(session: any): any
		local life = session and session.profile.Data.life
		return if life and life.alive then life else nil
	end
	local function sessionOfLife(life: any): any
		for _, session in S.sessions do
			if session.profile and session.profile.Data.life == life then
				return session
			end
		end
		return nil
	end
	-- the live city's records for a life (Journey.measure turns them into this life's growth)
	Journey.liveStats = function(life: any): any
		local session = sessionOfLife(life)
		local prog = session and session.profile.Data.hlProg
		return if type(prog) == "table" and type(prog.stats) == "table" then prog.stats else nil
	end

	local function journalOf(life: any): any
		return if life then Journey.view(sim, life) else nil
	end
	local function legacyOf(session: any): any
		return Legacy.view(sim, session.profile.Data, lifeOf(session))
	end

	local handlers = S.handlers
	function handlers.jnOpen(_player, session)
		local life = lifeOf(session)
		if life then
			Journey.check(sim, life, nil)
		end
		return { ok = true, journal = journalOf(life), legacy = legacyOf(session) }
	end
	function handlers.jnSeen(_player, session)
		local life = lifeOf(session)
		if life then
			Journey.seen(life)
		end
		return { ok = true }
	end
	function handlers.jnClaim(player, session, payload)
		local life = lifeOf(session)
		if not life then
			return { ok = false, error = "You need a living life to claim a quest." }
		end
		local all = if type(payload) == "table" and (payload.all == "main" or payload.all == "side") then payload.all else nil
		if type(payload) ~= "table" or (not all and type(payload.id) ~= "string") then
			return { ok = false, error = "Bad request." }
		end
		if life.pending or life.run or life.battle then
			return { ok = false, error = "Not now: finish what's in front of you first.", journal = journalOf(life) }
		end
		local report = sim.newReport()
		if all then
			-- (twenty done quests were forty presses. One that asks you to choose stays for you)
			local claimed, view = {}, journalOf(life)
			for _, r in (view and view[all]) or {} do
				if r.state == "ready" and not r.choice and #claimed < 60 and not (life.pending or life.run or life.battle) then
					if (Journey.claim(sim, life, r.id, nil, report)) then
						table.insert(claimed, r.id)
					end
				end
			end
			if #claimed == 0 then
				return { ok = false, error = "Nothing to claim here now.", journal = journalOf(life) }
			end
			Journey.check(sim, life, report)
			S.pushTo(player, S.lifeResponse(session, report))
			return { ok = true, journal = journalOf(life), claimed = claimed, celebrate = true }
		end
		local ok, lines = Journey.claim(sim, life, payload.id, tonumber(payload.pick), report)
		if not ok then
			return { ok = false, error = lines, journal = journalOf(life) }
		end
		-- what the claim unlocked can open more quests at once
		Journey.check(sim, life, report)
		S.pushTo(player, S.lifeResponse(session, report))
		return { ok = true, journal = journalOf(life), toast = table.concat(lines, " "), lines = lines, celebrate = true }
	end
	function handlers.lgOpen(_player, session)
		return { ok = true, legacy = legacyOf(session) }
	end
	function handlers.lgChoose(_player, session, payload)
		local ok, why = Legacy.choose(sim, session.profile.Data, payload)
		if not ok then
			return { ok = false, error = why, legacy = legacyOf(session) }
		end
		return { ok = true, legacy = legacyOf(session), toast = "Saved for your house's next life." }
	end

	-- a Gate walked into in the live city: its dungeon type, and the Journal moves on
	local live = S.HunterLive
	local prog = live and live.progress
	if prog and type(prog.gateEnd) == "function" then
		local inner = prog.gateEnd
		prog.gateEnd = function(inst: any, outcome: string, ...: any)
			inner(inst, outcome, ...)
			local ok, err = pcall(function()
				for player, st in (inst and inst.players) or {} do
					local session = S.sessions[player]
					local life = lifeOf(session)
					if life then
						-- (a Gate dressed as one of the dungeon kinds wears its id as its theme; a
						-- Hunter carried through it in a group did not walk it themselves)
						local kind = inst.dungeonType or inst.typeId or inst.theme
						local carried = inst.carried and inst.carried[player]
						if outcome == "won" and st ~= "fled" and not carried and Journey.isDungeonKind(kind) then
							local jr = Journey.state(life)
							jr.c.dt = jr.c.dt or {}
							jr.c.dt[kind] = true
						end
						local report = sim.newReport()
						Journey.check(sim, life, report)
						if #report.entries > 0 then
							S.pushTo(player, S.lifeResponse(session, report))
						end
					end
				end
			end)
			if not ok then
				warn("HunterJourney: " .. tostring(err))
			end
		end
	end
	S.HunterJourney = HunterJourney
end

return HunterJourney
