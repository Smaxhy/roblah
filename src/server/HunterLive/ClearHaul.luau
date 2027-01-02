--[[
	WHAT A GATE CAME TO (BitLeveling): the grade, the streak, the first of its rank, and everything a
	Hunter walks out with. The haul is never added up from messages: what they had is written down as
	they come in and taken off what they have at the end, so the plate says exactly what they got.

		local Haul = require(script.ClearHaul)({ S, lifeOf, classOf, Forge, gear, xpOf })
		Haul.start(inst, player)                     on the way in (once)
		Haul.won(inst, player, life, rank, base) -> crystals on top of `base`, paid by the caller
		Haul.lost(life)                              a fall: the streak is over
		Haul.view(inst, player) -> the plate's `clear` (nil if the Gate wasn't cleared)
		Haul.now(inst, player) -> what they have more than they came in with, counted now:
		    { money, crystals, xpFrom, xpTo, want = { level, text }?, items = { gearId }, list = { { id?, kind, name, rank?, n } } }
		    (on the plate and on the card outside each thing also says better, on and wear: Opened.mark)
		Haul.tick(inst, player, potions) -> what came since the last tick, for one small line each; and its list
		Haul.said(inst, player, potions) -> the same, but it was named already (a chest's pop-up): the sum only;
		                                 and the list all the same (the others hear of the best of it)
		Haul.out(inst, player, how) -> the card they get outside, however they left
	Nothing of it is kept from the first look: a chest opened after the boss counts like any other.

	Kept on the life: life.clears = { n (Gates), streak, best = { r1 = seconds }, first = { r1 = true } }.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Grade = require((_G.LifeSimTree or (ReplicatedStorage :: any):WaitForChild("LifeSim")).Hunter.ClearGrade)
local Milestones = require((_G.LifeSimTree or (ReplicatedStorage :: any):WaitForChild("LifeSim")).Hunter.Milestones)
local Progression = require((_G.LifeSimTree or (ReplicatedStorage :: any):WaitForChild("LifeSim")).Hunter.Progression)
local Opened = require((_G.LifeSimTree or (ReplicatedStorage :: any):WaitForChild("LifeSim")).Hunter.Opened) -- (what a bag has now over what it had)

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
		local now = Opened.have(life)
		now.xp = L.xpOf(session) or 0
		local ok, class = pcall(L.classOf, life)
		now.class = if ok and type(class) == "string" then Progression.classKey(class) else nil
		return now
	end
	-- what `b` has over `a`
	local function over(a: any, b: any): any
		local got = Opened.over(a, b, L.gear)
		got.xpFrom, got.xpTo = a.xp, b.xp
		-- (and what the road has for them next, to look forward to)
		got.want = Milestones.want((Progression.levelOf(b.xp or 0)), b.class)
		return got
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
		-- (a new Hunter's first two: the plate says only the grade, what they got and the way on. client/UI/CombatHud)
		c.n = (tonumber(c.n) or (if next(c.best) ~= nil then 2 else 0)) + 1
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
		-- (three Gates in one evening with a friend: whoever was carried through has it too, by their share)
		local F = L.S.HunterLive and L.S.HunterLive.friends
		local okE, evening = pcall(function()
			return F and F.evening and F.evening(player, inst)
		end)
		if okE and evening and evening.pay then
			local share = if carried then tonumber(inst.carried[player].share) or 1 else 1
			bonus.together = math.max(1, math.floor(base * Grade.TOGETHER.share * share + 0.5))
			more += bonus.together
		end
		-- (THE DOUBLE RANK-UP: what this Gate gives toward it. Only for who fought it: nobody carried, nobody who let
		-- the others do it, and no Gate somebody well over its rank walked through for them)
		local leap = nil
		local HW = L.S.Engine and L.S.Engine.HunterWorld
		if HW and HW.leapGate and L.S.sim and not carried and not inst.story and not inst.storyDef then
			local n, all, strong = 0, 0, false
			for p, r in inst.recs or {} do
				n += 1
				all += tonumber(r.dealt) or 0
				strong = strong or (p ~= player and (tonumber(r.rank) or 0) > rank)
			end
			if not strong and (tonumber(rec.dealt) or 0) >= all / math.max(1, n) * 0.4 then
				local okL, got = pcall(HW.leapGate, L.S.sim, life, rank, if (tonumber(rec.downs) or 0) > 0 then nil else letter, inst.dareWon == true)
				leap = if okL then got else nil
			end
		end
		inst.clears[player] = {
			leap = leap,
			few = c.n <= 2 or nil,
			grade = letter, parts = parts, par = par, seconds = seconds, streak = c.streak,
			record = (not carried and best ~= nil and seconds < best) or nil, bonus = bonus, first = first or nil,
			evening = if okE then evening or nil else nil,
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
	-- (the things that beat what you have on get an EQUIP on the plate: judged as you stand there)
	local function marked(player: any, haul: any?): any
		local session = L.S.sessions[player]
		local life = session and L.lifeOf(session)
		if haul and life and L.S.sim then
			Opened.mark(L.S.sim, life, haul.list, nil, true)
		end
		return haul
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
		c.haul = marked(player, haul)
		-- (the plate has said all of this: no line for it)
		inst.told = inst.told or {}
		now.potions = inst.told[player] and inst.told[player].potions
		inst.told[player] = now
		return c
	end
	function Haul.tick(inst: any, player: any, potions: number?): (any, any)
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
		}, d.list
	end
	-- what is in the bag now has been said (a chest's pop-up named it): no line for it, only the sum so far
	function Haul.said(inst: any, player: any, potions: number?): (any, any)
		local all, now = Haul.now(inst, player)
		if not all then
			return nil
		end
		inst.told = inst.told or {}
		local list = over(inst.told[player] or inst.had[player], now).list
		now.potions = potions
		inst.told[player] = now
		return { money = 0, crystals = 0, potions = 0, list = {}, total = { money = all.money, crystals = all.crystals, items = #all.items } }, list
	end
	-- how: "cleared", "out" (walked out), "lost" (fell, and lived), "shut" (the Gate let everyone go)
	function Haul.out(inst: any, player: any, how: string): any
		local c = inst.clears and inst.clears[player]
		local haul = marked(player, (Haul.now(inst, player)))
		local st = inst.recs and inst.recs[player]
		return {
			id = inst.id, how = how, title = inst.title, rank = inst.rank, gate = inst.kind,
			seconds = math.floor((inst.endedAt or os.clock()) - (inst.startedAt or os.clock())), kills = tonumber(st and st.kills) or tonumber(inst.kills) or 0,
			clear = if how == "cleared" and c and haul then c else nil, haul = haul,
		}
	end
	return Haul
end
