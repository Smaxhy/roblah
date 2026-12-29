--[[
	WHAT EVERYBODY GETS (the Monarch Invasion, server). Whoever did at least 1% of the fight (struck, healed or
	guarded) is paid: money, XP and shards by how big their part was. When it is won, everybody also has one roll
	for something of the Monarch's own, for the class they play (Hunter/Invasion/Regalia): one in eight for whoever
	did the most, one in twelve for the next two, one in forty for the rest, and never one they have already. And
	the first three have first pick of an ordinary weapon. All of it is on the one plate: no other pop-up.
	The chances are Config.spoils.

		Sp.greet(ev)             as it arrives: the first line it has for whoever knows it (Games/BitLeveling/MeasureKings)
		Sp.pay(ev, outcome)      once, as it ends; each Hunter gets their own plate: { monarch = { result = {...} } }
]]
local Spoils = {}

function Spoils.install(I: any): any
	local L, E, Kit, Config, rng = I.L, I.E, I.Kit, I.cfg, I.rng
	local S = L.S
	local cfg = Config.spoils
	local Sp: any = {}

	local function cash(n: number): string
		return if S.sim and S.sim.money then S.sim:money(n) else tostring(n)
	end

	local Kings = require(I.shared.Parent.Parent:WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("MeasureKings")) :: any
	local End = require(I.shared.Parent.Parent:WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("MeasureEnd")) :: any
	-- (somebody who has been through its world with it, or against it, is spoken to first: client/Invasion/Body)
	function Sp.greet(ev: any)
		for player, session in S.sessions do
			pcall(function()
				local life = L.lifeOf(session)
				-- (whoever let all four go: it isn't here for them)
				player:SetAttribute("KingGreets", life and (if End.friends(life) then End.GREETS[ev.lord.id] else Kings.greets(life, ev.lord.id)) or nil)
			end)
		end
	end

	local Regalia = require(I.shared:WaitForChild("Regalia")) :: any
	local Weapons = require(I.shared.Parent:WaitForChild("Weapons")) :: any
	local RARE = { rare = { 90, 170, 255 }, epic = { 180, 110, 255 }, legendary = { 255, 200, 90 }, unreal = { 255, 110, 150 } }

	-- what is found in what is left of a Monarch. pay.items: rows of the plate { name, text, color }
	function Sp.treasure(ev: any, _player: any, session: any, r: any, n: number, pay: any, own: number)
		local life = L.lifeOf(session)
		local sim = L.sim
		if not life or not S.opened then
			return
		end
		local gear = sim.pack.gear or {}
		-- FIRST PICK: a weapon, for the best three (alone you are always the best: then one time in three)
		local pick = cfg.pick[r.place]
		if pick and (n >= 3 or rng:NextNumber() < cfg.alone) then
			local had = S.opened.have(life)
			local report = sim.newReport()
			local rank = math.clamp(math.min(ev.rank, own + 1), 1, 6)
			sim:applyResult(life, { loot = { rank = rank, chance = 1, minStars = pick.minStars, shinyBoost = pick.shiny } }, report)
			for _, it in S.opened.card(life, had, { title = "", report = report }).list do
				if it.kind == "item" then
					local def = gear[it.id]
					table.insert(pay.items, { id = it.id, name = it.name, text = string.format("First pick, #%d. %s", r.place, it.line or ""), color = def and RARE[def.rarity] or RARE.rare })
				end
			end
		end
		-- SOMETHING OF THE MONARCH'S OWN
		if rng:NextNumber() >= (cfg.own[r.place] or cfg.own[#cfg.own]) then
			return
		end
		local class = nil
		for _, c in Regalia.CLASSES do
			if life.flags["class_" .. c] then
				class = c
			end
		end
		local function has(kind: string, id: string): boolean
			for _, bag in { life.stash or {}, life.wardrobe or {}, life.gear or {} } do
				for _, x in bag do
					if x == id or (kind == "weapon" and type(x) == "string" and Weapons.parse(x) == id) then
						return true
					end
				end
			end
			return false
		end
		local got = class and Regalia.roll(function()
			return rng:NextNumber()
		end, ev.lord.id, class, has, own < 5)
		if not got then
			return
		end
		local f = Regalia.byId[ev.lord.id]
		if got.kind == "weapon" then
			local id = Weapons.gearId(got.id, cfg.stars, false)
			if not gear[id] then
				return
			end
			life.stash = life.stash or {}
			table.insert(life.stash, id)
			table.insert(pay.items, 1, { id = id, own = true, name = gear[id].name, text = string.format("Its power is %s. Hold it, and its three moves are yours.", Regalia.GIFT[ev.lord.id].name), color = f.color })
		elseif gear[got.id] and sim:giveGear(life, got.id, {}) then
			local text = if own < 5 then "Yours from A-rank on. Four pieces lend you its moves." else "Four pieces of it lend you its own three moves."
			table.insert(pay.items, 1, { id = got.id, own = true, name = gear[got.id].name, text = text, color = f.color })
		end
		pay.own = got
	end

	function Sp.pay(ev: any, outcome: string)
		if ev.paid then
			return
		end
		ev.paid = {}
		local won = outcome == "won"
		local list = ev.tally:ranking()
		local top = ev.tally:top(5)
		local part = if won then 1 elseif outcome == "lost" then cfg.lost else cfg.lost * 0.5
		-- (who took part, and what they did on average, each for their own rank)
		local n, all = 0, 0
		for _, r in list do
			if r.effort >= cfg.effort then
				n += 1
				all += r.effort
			end
		end
		for _, r in list do
			local player = r.player
			local session = player.Parent and S.sessions[player]
			if session and r.effort >= cfg.effort then
				local own = math.clamp(math.max(1, E.rankOfPlayer(player)), 1, 6)
				if won then
					pcall(Kings.beat, L.lifeOf(session), ev.lord.id) -- (who comes to their roof one day)
				end
				local rel = math.clamp(r.effort / (all / n), 0.3, 2.5)
				local f = (0.5 + 0.5 * rel) * part
				local pay = {
					xp = math.floor(cfg.xp[math.clamp(ev.rank, 1, 6)] * f + 0.5),
					money = math.max(1, math.floor(E.REWARD.money[own] * cfg.money * f + 0.5)),
					shards = math.max(0, math.floor(cfg.shards * rel * part + 0.5)),
					why = "event", stats = { events = 1 },
				}
				pay.log = string.format("%s came down over the city. You were there. The Association paid you %s.", ev.lord.name, cash(pay.money))
				if End.friends(L.lifeOf(session)) then
					pay.log = string.format("%s came down over the city, saw you, and looked at its boots. You walked it back to its door. The Association paid you %s, and asked no questions.", ev.lord.name, cash(pay.money))
				end
				pay.summary = { id = ev.id, kind = "monarch", title = ev.title, outcome = outcome, money = pay.money, shards = pay.shards, place = r.place, of = n }
				pcall(E.give, player, session, pay)
				ev.paid[player] = pay
				pay.items = {}
				if won and Sp.treasure then
					local ok, err = pcall(Sp.treasure, ev, player, session, r, n, pay, own)
					if not ok then
						warn("[Invasion] spoils: " .. tostring(err))
					end
					if #pay.items > 0 then
						-- (into the life's own story, and their bag on the screen is brought up to date)
						local names = {}
						for _, it in pay.items do
							table.insert(names, it.name)
						end
						Kit.grant(L, player, { log = string.format("%s fell. In what was left you found: %s.", ev.lord.name, table.concat(names, ", ")) })
					end
				end
			end
		end
		-- the plate: to each their own (whoever only watched sees how it ended and who did the most)
		for _, p in E.cityPlayers() do
			local mine = nil
			for _, r in list do
				if r.player == p then
					mine = r
				end
			end
			local pay = ev.paid[p]
			local rows = {}
			for i, t in top do
				rows[i] = { name = t.name, dealt = t.dealt, me = (mine ~= nil and mine.place == i) or nil }
			end
			E.send(p, { monarch = { result = {
				won = won, outcome = outcome, lord = ev.lord.id, rank = ev.rank, line = ev.lord.says[if won then "won" else "lost"],
				place = mine and mine.place, of = math.max(n, #list), dealt = mine and math.floor(mine.dealt) or 0, best = mine and math.floor(mine.best) or 0, helped = mine and math.floor(mine.helped) or 0,
				share = mine and mine.share or 0, top = rows,
				money = pay and pay.money, xp = pay and pay.xp, shards = pay and pay.shards, items = pay and pay.items,
				seconds = math.floor(I.serverNow() - ev.opened),
			} } })
		end
	end
	return Sp
end

return Spoils
