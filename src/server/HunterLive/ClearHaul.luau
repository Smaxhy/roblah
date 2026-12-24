--[[
	WHAT A GATE CAME TO (BitLeveling): the grade, the streak, the first of its rank, and everything a
	Hunter walks out with. The haul is never added up from messages: what they had is written down as
	they come in and taken off what they have at the end, so the plate says exactly what they got.

		local Haul = require(script.ClearHaul)({ S, lifeOf, Forge, sim, xpOf })
		Haul.start(inst, player)                     on the way in (once)
		Haul.won(inst, player, life, rank, base) -> crystals on top of `base`, paid by the caller
		Haul.lost(life)                              a fall: the streak is over
		Haul.view(inst, player, rec) -> the plate's `clear` (nil if the Gate wasn't cleared)

	Kept on the life: life.clears = { streak, best = { r1 = seconds }, first = { r1 = true } }.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Grade = require((ReplicatedStorage :: any):WaitForChild("LifeSim").Hunter.ClearGrade)

return function(L: any)
	local Haul = {}
	local function record(life: any): any
		if type(life.clears) ~= "table" then
			life.clears = {}
		end
		local c = life.clears
		c.streak = tonumber(c.streak) or 0
		c.best = if type(c.best) == "table" then c.best else {}
		c.first = if type(c.first) == "table" then c.first else {}
		return c
	end
	local function have(player: any): any
		local session = L.S.sessions[player]
		local life = session and L.lifeOf(session)
		if not life then
			return nil
		end
		local items = {}
		for _, id in life.stash or {} do
			items[id] = (items[id] or 0) + 1
		end
		for _, id in (type(life.wardrobe) == "table" and life.wardrobe) or {} do
			if type(id) == "string" then
				items[id] = (items[id] or 0) + 1
			end
		end
		for _, id in life.gear or {} do
			if type(id) == "string" then
				items[id] = (items[id] or 0) + 1
			end
		end
		return { life = life, money = tonumber(life.money) or 0, crystals = tonumber(L.Forge.mats(life).crystals) or 0, items = items, xp = L.xpOf(session) or 0 }
	end
	function Haul.start(inst: any, player: any)
		inst.had = inst.had or {}
		if inst.had[player] == nil then
			inst.had[player] = have(player) or false
		end
	end
	function Haul.lost(life: any)
		record(life).streak = 0
	end
	function Haul.won(inst: any, player: any, life: any, rank: number, base: number): number
		inst.clears = inst.clears or {}
		if inst.clears[player] or inst.kind == "practice" then
			return 0
		end
		local rec = inst.recs and inst.recs[player] or {}
		local ch = player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local seconds = math.floor((inst.endedAt or os.clock()) - (inst.startedAt or os.clock()))
		local own = inst.gradeBy or {} -- (a Red Gate's: RedForest)
		local letter, parts, par = Grade.of({ rooms = #inst.rooms, seconds = seconds, taken = rec.taken, health = hum and hum.MaxHealth or 100, falls = rec.downs, par = own.par, held = own.held, long = own.long })
		-- (carried through it: a grade to look at, but the bonuses are for who did the carrying)
		local carried = inst.carried and inst.carried[player] ~= nil
		local c = record(life)
		local key = (own.key or "r") .. rank
		local first = not carried and c.first[key] ~= true
		local best = tonumber(c.best[key])
		if not carried then
			c.streak += 1
			c.first[key] = true
			if best == nil or seconds < best then
				c.best[key] = seconds
			end
		end
		local bonus = {}
		local function add(what: string, share: number)
			local n = if carried then 0 else math.floor(base * share + 0.5)
			if n > 0 then
				bonus[what] = n
			end
			return n
		end
		local more = add("grade", Grade.BONUS[letter]) + add("streak", Grade.streak(c.streak)) + (if first then add("first", Grade.FIRST) else 0)
		inst.clears[player] = {
			grade = letter, parts = parts, par = par, seconds = seconds, streak = c.streak,
			record = (not carried and best ~= nil and seconds < best) or nil, bonus = bonus, first = first or nil,
		}
		return more
	end
	function Haul.view(inst: any, player: any): any
		local c = inst.clears and inst.clears[player]
		local had = inst.had and inst.had[player]
		if not c or not had then
			return nil
		end
		if not c.haul then
			local now = have(player)
			if not now or now.life ~= had.life then
				return nil
			end
			local items = {}
			for id, n in now.items do
				for _ = 1, n - (had.items[id] or 0) do
					table.insert(items, id)
				end
			end
			table.sort(items)
			c.haul = { money = now.money - had.money, crystals = now.crystals - had.crystals, items = items, xpFrom = had.xp, xpTo = now.xp }
		end
		return c
	end
	return Haul
end
