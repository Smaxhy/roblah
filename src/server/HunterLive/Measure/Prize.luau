--[[
	THE WAY IN AND WHAT YOU COME OUT WITH (the Measure's first act: Games/BitLeveling/MeasureArc). Installed by
	HunterLive/Upgrades beside the Crown Gate's.

		local P = Prize.install({ S, sim, event, lifeOf, rankOf, classOf })
		P.view(session) -> { title, text, button, at }?      for the Hunter record (client/UI/LadderPanel)
		P.gateEnd(inst, outcome)     the Weigher is down: each Hunter's own piece, the flags, the title
		handler hwMeasure -> { ok, toast }    the card of wherever they are in it, now

	All of it is decided here: a client only says "the button".
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Prize = {}

function Prize.install(L: any): any
	local S, sim = L.S, L.sim
	local shared = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim"))
	local Arc = require(shared:WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("MeasureArc")) :: any
	local Weapons = require(shared:WaitForChild("Hunter"):WaitForChild("Weapons")) :: any
	local P: any = { Arc = Arc }
	P.call = require(script.Parent:WaitForChild("KingCall")).install({ S = S, event = L.event, lifeOf = L.lifeOf, Arc = Arc })

	local function rankOf(session: any, life: any): number
		local ok, r = pcall(function()
			return S.Engine.HunterWorld.playerRank(sim, life)
		end)
		return if ok and type(r) == "number" then r else 0
	end
	-- the most stars on the piece they have; 0: none
	function P.stars(life: any, id: string): number
		local best = 0
		for _, bag in { life.stash or {}, life.wardrobe or {}, life.gear or {} } do
			for _, x in bag do
				local base, stars = Weapons.parse(x)
				if base == id then
					best = math.max(best, stars or 0)
				end
			end
		end
		return best
	end

	local TEXT = {
		number = "One morning everybody in the street had a number over their head. Whatever counted them is still in the exam center.",
		centre = "The exam center is empty, and the orb in it is awake. Warden Seo has the key. Three halls, and what is behind them. Alone or with your party.",
	}
	-- act 2, The Debt: once the Weigher is down it is the next thing on that button; his raid stays under it
	local DEBT = {
		name = "Your level flickers, and people lose your name for a second. Something has started to write you down.",
		ledger = "At ten past three a Clerk reads your moves out under the street lamp, and leaves a door open behind it. Three halls of names, and whoever keeps the book. Alone or with your party.",
	}
	local function debtView(life: any): any
		local D = Arc.debt
		local at, wins = D.at(life), tonumber(life.flags.td_wins) or 0
		return {
			at = at, act = 2, title = if at == "again" then "The Auditor" else "The Debt", wins = wins,
			text = DEBT[at] or string.format("It fell %s. It has a new book. Every win puts a star on your Auditor's piece, up to %d. As often as you like, alone or with your party.", if wins <= 1 then "once" else wins .. " times", D.BEST),
			button = if at == "again" then "FACE THE AUDITOR AGAIN" elseif at == "ledger" then "FOLLOW THE CLERK" else "GO AND LOOK",
		}
	end
	-- act 3, Kings Without Worlds: its words are its own (MeasureKings.VIEW)
	local function kingsView(life: any): any
		local at, wins = Arc.kings.at(life), tonumber(life.flags.tk_wins) or 0
		local v = Arc.kings.VIEW[at]
		return { at = at, act = 3, title = v[1], wins = wins, text = string.gsub(v[2], "%%s", if wins <= 1 then "once" else wins .. " times"), button = v[3] }
	end
	function P.view(session: any): any
		local life = session and L.lifeOf(session)
		if not life or not Arc.LIVE or not life.flags or not life.flags.licensed then
			return nil
		end
		if not Arc.may(life, rankOf(session, life)) then
			return nil
		end
		local at = Arc.at(life)
		local wins = tonumber(life.flags.tm_wins) or 0
		return {
			last = if Arc.mayEnd(life) then Arc.last.view(life) else nil,
			climb = if Arc.mayClimb(life) then Arc.climb.view(life) else nil,
			kings = if Arc.mayKings(life, rankOf(session, life)) then kingsView(life) else nil,
			debt = if Arc.mayDebt(life, rankOf(session, life)) then debtView(life) else nil,
			at = at, title = if at == "again" then "The Weigher" else "The Number Over Your Head", wins = wins,
			text = TEXT[at] or string.format("It fell %s. It is back, with bigger weights. Every win puts a star on your Weigher's piece, up to %d. As often as you like, alone or with your party.", if wins <= 1 then "once" else wins .. " times", Arc.BEST),
			button = if at == "again" then "FACE THE WEIGHER AGAIN" elseif at == "centre" then "GO TO THE EXAM CENTER" else "GO AND LOOK",
		}
	end

	function P.open(player: Player, session: any, card: string?): any
		local life = L.lifeOf(session)
		if not life then
			return { ok = false, error = "No life to send." }
		end
		local report, err = sim:forceEvent(life, card or Arc.CARD[Arc.at(life)])
		if not report then
			return { ok = false, error = err or "The exam center is shut right now." }
		end
		if S.pushTo and S.lifeResponse then
			pcall(function()
				S.pushTo(player, S.lifeResponse(session, report))
			end)
		end
		return { ok = true, toast = "Its card is waiting in your life." }
	end
	function S.handlers.hwMeasure(player: Player, session: any, args: any): any
		local life = L.lifeOf(session)
		if not life then
			return { ok = false, error = "No life to send." }
		end
		if not Arc.may(life, rankOf(session, life)) then
			return { ok = false, error = "This one is for A-rank Hunters and up." }
		end
		if type(args) == "table" and args.act == 2 then
			if not Arc.mayDebt(life, rankOf(session, life)) then
				return { ok = false, error = "This one is for S-rank Hunters who have brought the Weigher down." }
			end
			return P.open(player, session, Arc.debt.CARD[Arc.debt.at(life)])
		end
		if type(args) == "table" and args.act == 3 then
			if not Arc.mayKings(life, rankOf(session, life)) then
				return { ok = false, error = "This one is for S-rank Hunters who have brought the Auditor down." }
			end
			return P.open(player, session, Arc.kings.card(life))
		end
		if type(args) == "table" and args.act == 4 then
			if not Arc.mayClimb(life) then
				return { ok = false, error = "Only somebody with a crown can set foot on the stair, once the Plumb Line is down." }
			end
			return P.open(player, session, Arc.climb.card(life, tonumber(args.floor)))
		end
		if type(args) == "table" and args.act == 5 then
			if not Arc.mayEnd(life) then
				return { ok = false, error = "The door is at the top of the stair. All five floors first." }
			end
			return P.open(player, session, Arc.last.card(life))
		end
		return P.open(player, session)
	end

	-- one Hunter's piece: the first at STARS, then a star more for every win, up to BEST
	function P.give(player: Player, session: any, act: any?): string?
		local Arc = act or Arc
		local life = L.lifeOf(session)
		if not life or not Arc.ARM then -- (act 5 leaves a chair, and no arm)
			return nil
		end
		local class = L.classOf and L.classOf(life) or "fighter"
		local id = Arc.ARM[class] or Arc.ARM.fighter
		local had = P.stars(life, id)
		local stars = if had == 0 then Arc.STARS else math.min(had + 1, Arc.BEST)
		if had >= Arc.BEST then
			return nil
		end
		local gear = Weapons.gearId(id, stars, false)
		local def = sim.pack.gear and sim.pack.gear[gear]
		if not def then
			return nil
		end
		life.stash = life.stash or {}
		table.insert(life.stash, gear)
		return def.name
	end
	-- a floor of The Climb: it is theirs, and how long it took if that is their best. (No piece of its own)
	function P.floor(inst: any, def: any)
		local secs = math.floor(os.clock() - (inst.boss and inst.boss.startedAt or os.clock()))
		for player, st in inst.players or {} do
			local session = S.sessions[player]
			local life = session and L.lifeOf(session)
			if life and life.flags and st ~= "fled" then
				local key = "tc_best_" .. def.floor
				local best = tonumber(life.flags[key])
				local first = false
				-- (a floor is won by whoever has a crown and has won the one below it. Whoever carried the lamp for
				-- them has the time, and the story)
				if Arc.climb.crowned(life) and Arc.climb.won(life) >= def.floor - 1 then
					life.flags["tc_floor_" .. def.floor] = true
					if Arc.climb.won(life) >= #Arc.climb.FLOORS and not life.flags.title_first_up then
						life.flags.title_first_up, first = true, true
					end
				end
				if secs > 0 and (not best or secs < best) then
					life.flags[key] = secs
				end
				pcall(function()
					L.event:FireClient(player, { fx = "story", who = "", tone = "good", line = string.format("Floor %d in %d:%02d.%s", def.floor, secs // 60, secs % 60, if first then " Nobody has ever stood here before. A title: First Up." elseif best and secs < best then " Your best yet." else "") })
				end)
			end
		end
	end
	function P.gateEnd(inst: any, outcome: string)
		local def = inst.storyDef
		if not def or not def.measure or outcome ~= "won" then
			return
		end
		if def.beneath then
			return -- (THE SYSTEM's is HunterLive/Beneath/Prize's)
		end
		if def.act == 4 then
			return P.floor(inst, def)
		end
		for player, st in inst.players or {} do
			local session = S.sessions[player]
			local life = session and L.lifeOf(session)
			if life and life.flags and st ~= "fled" then
				local act = Arc.actOf(def)
				local debt, own = act ~= Arc, act.PRIZE -- (own: act 3's words and flags)
				local title, wins = if debt then "title_paid_in_full" else "title_uncounted", if debt then "td_wins" else "tm_wins"
				title, wins = own and own.title or title, own and own.wins or wins
				local first = not life.flags[title]
				life.flags[wins] = (tonumber(life.flags[wins]) or 0) + 1
				life.flags[title] = true
				-- (whoever leads has had the card; a friend who came along has done it too, if they could have started it)
				if life.flags.licensed and (act.pick(life) or inst.trialLife == life or (def.act == 5 and Arc.mayEnd(life))) then
					life.flags[own and own.done or if debt then "td_paid" else "tm_weighed"] = true
				end
				local name = P.give(player, session, act)
				local who = if debt then "The Auditor" else "The Weigher"
				local line = if name then (if debt then "Under the last page: " else "In what was left of the scales: ") .. name .. "." else (if debt then "There was nothing under the pages you don't have already." else "There was nothing in the pans you don't have already.")
				if own then
					who, line = own.who, if name then own.found .. name .. "." else own.none
				end
				pcall(function()
					L.event:FireClient(player, { fx = "story", who = "", tone = "good", line = line .. (if first then (if own then own.named elseif debt then " And a title: Paid In Full." else " And a title: Uncounted.") else "") })
				end)
				local report = sim.newReport and sim.newReport() or { entries = {} }
				pcall(function()
					sim:applyResult(life, { log = if name then string.format("%s fell. In what was left of it you found %s.", who, name) elseif first and own and own.first then own.first else who .. " fell again." }, report)
				end)
				pcall(function()
					S.pushTo(player, S.lifeResponse(session, report))
				end)
				if def.act == 5 then
					P.chair(player, session, life)
				end
			end
		end
	end
	-- (act 5) its chair is empty, and everybody waits: the card comes by itself as soon as they are out of the Gate
	-- and nothing else is asked of them. (Never answered: the next year brings it, MeasureEnd.year)
	function P.chair(player: Player, session: any, life: any)
		if Arc.last.at(life) ~= "ending" then
			return
		end
		task.spawn(function()
			for _ = 1, 90 do
				task.wait(2)
				if not player.Parent or L.lifeOf(session) ~= life or Arc.last.at(life) ~= "ending" or life.pending == "te_end" then
					return
				end
				local D = S.HunterLive and S.HunterLive.dungeons
				if not (D and D.of(player)) and not life.battle and not life.pending and not life.run then
					P.open(player, session, "te_end")
					return
				end
			end
		end)
	end
	return P
end

return Prize
