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
	local shared = ReplicatedStorage:WaitForChild("LifeSim")
	local Arc = require(shared:WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("MeasureArc")) :: any
	local Weapons = require(shared:WaitForChild("Hunter"):WaitForChild("Weapons")) :: any
	local P: any = { Arc = Arc }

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
		number = "One morning everybody in the street had a number over their head. Whatever counted them is still in the exam centre.",
		centre = "The exam centre is empty, and the orb in it is awake. Warden Seo has the key. Three halls, and what is behind them. Alone or with your party.",
	}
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
			at = at, title = if at == "again" then "The Weigher" else "The Number Over Your Head", wins = wins,
			text = TEXT[at] or string.format("It fell %s. It is back, with bigger weights. Every win puts a star on your Weigher's piece, up to %d. As often as you like, alone or with your party.", if wins <= 1 then "once" else wins .. " times", Arc.BEST),
			button = if at == "again" then "FACE THE WEIGHER AGAIN" elseif at == "centre" then "GO TO THE EXAM CENTRE" else "GO AND LOOK",
		}
	end

	function P.open(player: Player, session: any, card: string?): any
		local life = L.lifeOf(session)
		if not life then
			return { ok = false, error = "No life to send." }
		end
		local report, err = sim:forceEvent(life, card or Arc.CARD[Arc.at(life)])
		if not report then
			return { ok = false, error = err or "The exam centre is shut right now." }
		end
		if S.pushTo and S.lifeResponse then
			pcall(function()
				S.pushTo(player, S.lifeResponse(session, report))
			end)
		end
		return { ok = true, toast = "Its card is waiting in your life." }
	end
	function S.handlers.hwMeasure(player: Player, session: any): any
		local life = L.lifeOf(session)
		if not life then
			return { ok = false, error = "No life to send." }
		end
		if not Arc.may(life, rankOf(session, life)) then
			return { ok = false, error = "This one is for A-rank Hunters and up." }
		end
		return P.open(player, session)
	end

	-- one Hunter's piece: the first at STARS, then a star more for every win, up to BEST
	function P.give(player: Player, session: any): string?
		local life = L.lifeOf(session)
		if not life then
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
	function P.gateEnd(inst: any, outcome: string)
		local def = inst.storyDef
		if not def or not def.measure or outcome ~= "won" then
			return
		end
		for player, st in inst.players or {} do
			local session = S.sessions[player]
			local life = session and L.lifeOf(session)
			if life and life.flags and st ~= "fled" then
				local first = not life.flags.title_uncounted
				life.flags.tm_wins = (tonumber(life.flags.tm_wins) or 0) + 1
				life.flags.title_uncounted = true
				-- (whoever leads has had the card; a friend who came along has done it too, if they could have started it)
				if life.flags.licensed and (Arc.pick(life) or inst.trialLife == life) then
					life.flags.tm_weighed = true
				end
				local name = P.give(player, session)
				local line = if name then "In what was left of the scales: " .. name .. "." else "There was nothing in the pans you don't have already."
				pcall(function()
					L.event:FireClient(player, { fx = "story", who = "", tone = "good", line = line .. (if first then " And a title: Uncounted." else "") })
				end)
				local report = sim.newReport and sim.newReport() or { entries = {} }
				pcall(function()
					sim:applyResult(life, { log = if name then string.format("The Weigher fell. In what was left of it you found %s.", name) else "The Weigher fell again." }, report)
				end)
				pcall(function()
					S.pushTo(player, S.lifeResponse(session, report))
				end)
			end
		end
	end
	return P
end

return Prize
