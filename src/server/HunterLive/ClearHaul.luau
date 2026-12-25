--[[
	WHAT A GATE CAME TO (BitLeveling): the grade, the streak, the first of its rank, and everything a
	Hunter walks out with. The haul is never added up from messages: what they had is written down as
	they come in and taken off what they have at the end, so the plate says exactly what they got.

		local Haul = require(script.ClearHaul)({ S, lifeOf, Forge, sim, xpOf })
		Haul.start(inst, player)                     on the way in (once)
		Haul.won(inst, player, life, rank, base) -> crystals on top of `base`, paid by the caller
		Haul.lost(life)                              a fall: the streak is over
		Haul.view(inst, player) -> the plate's `clear` (nil if the Gate wasn't cleared)
		Haul.now(inst, player) -> what they have more than they came in with, counted now:
		    { money, crystals, xpFrom, xpTo, items = { gearId }, list = { { id?, kind, name, rank?, n } } }
		Haul.tick(inst, player, potions) -> what came since the last tick, for one small line each
		Haul.out(inst, player, how) -> the card they get outside, however they left
	Nothing of it is kept from the first look: a chest opened after the boss counts like any other.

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
		for _, bag in { life.stash or {}, life.wardrobe or {}, life.gear or {} } do
			if type(bag) == "table" then
				for _, id in bag do
					if type(id) == "string" then
						items[id] = (items[id] or 0) + 1
					end
				end
			end
		end
		local mats = L.Forge.mats(life)
		return {
			life = life.id or life, money = tonumber(life.money) or 0, crystals = tonumber(mats.crystals) or 0, items = items, xp = L.xpOf(session) or 0,
			cores = table.clone(mats.cores), frames = tonumber(mats.frames) or 0, lenses = tonumber(mats.lenses) or 0,
		}
	end
	-- what `b` has over `a`
	local LETTER = { "E", "D", "C", "B", "A", "S" }
	local function over(a: any, b: any): any
		local items, list = {}, {}
		for id, n in b.items do
			local more = n - (a.items[id] or 0)
			for _ = 1, more do
				table.insert(items, id)
			end
			if more > 0 then
				local ok, def = pcall(L.gear or function() end, id)
				def = if ok and type(def) == "table" then def else {}
				local r = (def.weapon and def.weapon.grade) or (def.wearable and def.wearable.grade)
				table.insert(list, { kind = "item", id = id, name = tostring(def.name or id), rank = tonumber(r), n = more })
			end
		end
		table.sort(items)
		for r = 1, 6 do
			local more = (b.cores[r] or 0) - (a.cores[r] or 0)
			if more > 0 then
				table.insert(list, { kind = "core", name = LETTER[r] .. "-rank core", rank = r, n = more })
			end
		end
		for _, k in { "frames", "lenses" } do
			if b[k] > a[k] then
				table.insert(list, { kind = "part", name = if k == "frames" then "Frame" else "Lens", n = b[k] - a[k] })
			end
		end
		-- (the best of it first)
		table.sort(list, function(x, y)
			local p, q = (if x.kind == "item" then 10 else 0) + (x.rank or 0), (if y.kind == "item" then 10 else 0) + (y.rank or 0)
			return if p ~= q then p > q else x.name < y.name
		end)
		return { money = b.money - a.money, crystals = b.crystals - a.crystals, items = items, list = list, xpFrom = a.xp, xpTo = b.xp }
	end
	function Haul.start(inst: any, player: any)
		inst.had = inst.had or {}
		if not inst.had[player] then
			inst.had[player] = have(player)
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
	function Haul.now(inst: any, player: any): any
		local had, now = inst.had and inst.had[player], have(player)
		if not had or not now or now.life ~= had.life then
			return nil
		end
		return over(had, now), now
	end
	function Haul.view(inst: any, player: any): any
		local c = inst.clears and inst.clears[player]
		if not c then
			return nil
		end
		local haul, now = Haul.now(inst, player)
		if not haul then
			return nil
		end
		c.haul = haul
		-- (the plate has said all of this: no line for it)
		inst.told = inst.told or {}
		now.potions = inst.told[player] and inst.told[player].potions
		inst.told[player] = now
		return c
	end
	function Haul.tick(inst: any, player: any, potions: number?): any
		local all, now = Haul.now(inst, player)
		if not all then
			return nil
		end
		inst.told = inst.told or {}
		local was = inst.told[player] or inst.had[player]
		now.potions = potions
		inst.told[player] = now
		local d = over(was, now)
		local drunk = math.max(0, (potions or 0) - (was.potions or potions or 0))
		if d.money == 0 and d.crystals == 0 and #d.list == 0 and drunk == 0 then
			return nil
		end
		return {
			money = math.max(0, d.money), crystals = math.max(0, d.crystals), potions = drunk, list = d.list,
			total = { money = all.money, crystals = all.crystals, items = #all.items },
		}
	end
	-- how: "cleared", "out" (walked out), "lost" (fell, and lived), "shut" (the Gate let everyone go)
	function Haul.out(inst: any, player: any, how: string): any
		local c = inst.clears and inst.clears[player]
		local haul = Haul.now(inst, player)
		local st = inst.recs and inst.recs[player]
		return {
			id = inst.id, how = how, title = inst.title, rank = inst.rank, gate = inst.kind,
			seconds = math.floor((inst.endedAt or os.clock()) - (inst.startedAt or os.clock())), kills = tonumber(st and st.kills) or tonumber(inst.kills) or 0,
			clear = if how == "cleared" and c and haul then c else nil, haul = haul,
		}
	end
	return Haul
end
