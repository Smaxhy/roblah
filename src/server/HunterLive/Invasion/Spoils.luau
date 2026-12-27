--[[
	WHAT EVERYBODY GETS (the Monarch Invasion, server). Whoever did at least 1% of the fight (struck, healed or
	guarded) is paid: money, XP and shards by how big their part was. The top half opens a chest, the top three
	a better one. And everybody has one roll for something of the Monarch's own, for the class they play
	(Hunter/Invasion/Regalia): rare, about one in twelve for the top three, one in sixty for the rest.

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

	function Sp.pay(ev: any, outcome: string)
		if ev.paid then
			return
		end
		ev.paid = {}
		local won = outcome == "won"
		local list = ev.tally:ranking()
		local top = ev.tally:top(5)
		local part = if won then 1 elseif outcome == "lost" then cfg.lost else cfg.lost * 0.5
		local n = 0
		for _, r in list do
			if r.share >= cfg.share then
				n += 1
			end
		end
		for _, r in list do
			local player = r.player
			local session = player.Parent and S.sessions[player]
			if session and r.share >= cfg.share then
				local own = math.clamp(math.max(1, E.rankOfPlayer(player)), 1, 6)
				local rel = math.clamp(r.share * n, 0.3, 2.5)
				local f = (0.5 + 0.5 * rel) * part
				local pay = {
					xp = math.floor(cfg.xp[math.clamp(ev.rank, 1, 6)] * f + 0.5),
					money = math.max(1, math.floor(E.REWARD.money[own] * cfg.money * f + 0.5)),
					shards = math.max(0, math.floor(cfg.shards * rel * part + 0.5)),
					why = "event", stats = { events = 1 },
				}
				pay.log = string.format("%s came down over the city. You were there. The Association paid you %s.", ev.lord.name, cash(pay.money))
				pay.summary = { id = ev.id, kind = "monarch", title = ev.title, outcome = outcome, money = pay.money, shards = pay.shards, place = r.place, of = n }
				pcall(E.give, player, session, pay)
				ev.paid[player] = pay
				pay.items = {}
				if won and Sp.treasure then
					local ok, err = pcall(Sp.treasure, ev, player, session, r, n, pay)
					if not ok then
						warn("[Invasion] spoils: " .. tostring(err))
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
				money = pay and pay.money, xp = pay and pay.xp, shards = pay and pay.shards, items = pay and pay.items, chest = pay and pay.chest,
				seconds = math.floor(I.serverNow() - ev.opened),
			} } })
		end
		_ = Kit
		_ = rng
	end
	return Sp
end

return Spoils
