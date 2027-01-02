--[[
	THE LONG GAME, ON THE SERVER (BitLeveling). Hunter/Progression.luau is the data and the
	rules; this is the one place that applies them to a player. It alone grants XP, levels a
	Hunter up and gives the points, counts a move's mastery when it is used in a fight, hands out
	titles for what was done, and keeps all of it in profile.Data.hlProg: the player's, not a
	life's, so it goes on from life to life.

	server/HunterLive/init.luau installs it (L: the live city's own tools) and calls it at the
	moments that matter; the fight asks it what this Hunter's moves and blows are worth now:

		P.moveFor(player, session, ab, class) -> move   the move as this Hunter casts it (charted
		                                                stars, its mastery, the title worn)
		P.edge(player, session, manaShare) -> x         damage that depends on the moment (low on
		                                                Health, full of MP)
		P.combat(player, session, cs) -> cs             a blow's numbers (init's combatOf) with the
		                                                stars' and the title's damage and telling blows
		P.taken(player, session) -> x                   how much of a blow the stars let through
		P.blocked(session, blocked) -> x                a raised guard, with the stars' guard
		P.shares(session) -> blow, move                 the stars' damage as shares (Hunter/Scaling)
		P.mana(session, max, regen) -> max, regen       the pool, with the stars'
		P.joined(player, session, model)                a body in the city: its Health and pace, the
		                                                life's titles, the record to the client
		P.used(player, session, ab)                     a move went off (mastery and XP, in a fight)
		P.hurt(m, amount, life) / P.kill(m, life)       a blow on a monster / the one that ended it
		P.crystal(player, session, rank) -> x           a crystal picked up (XP, shards; what it sells for, x)
		P.cache(player, session, rank)                  a weapon cache opened
		P.help(player, session)                         a frozen bystander got moving
		P.respond(player, session)                      an incident answered
		P.down(player)                                  brought down in the street
		P.incidentEnd(inc)                              a Gate in the street closed (stood by it, held its break)
		P.gateEnd(inst, outcome)                        a Gate walked into ended (Dungeon.finish: won, fled, lost)
		                                                (group: a Hunter carried through it gets a
		                                                share of its XP, capped a day, never a level;
		                                                whoever carried them a bonus: Engine/Carry)

	Handlers (the Request remote), every payload checked here:
		hwProg                        -> { ok, prog = view }
		hwProgChart { star }          chart a star: the Gate's, or the life's own class's
		hwProgRelease { tree, pay }   release a constellation; pay "shards" (mana shards) or "money"
		hwProgTitle { id? }           wear an earned title (none: take it off)

	To the player (Remotes.HunterLive): { prog = { level, xp, into, need, available, gain?, why?,
	levelUp?, titles? = { ids just earned }, mastery? = { id, pts, rank, up, awakened }, view? } }.
	`view` (the whole record, as hwProg's) comes when a body walks out and after every change the
	player makes; the rest are what just happened.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Progress = {}

function Progress.install(L: any): any
	local S, sim, HW = L.S, L.sim, L.HW
	-- money in words (Engine/Money): "12 million won", "1.25 billion won"
	local function cash(n: any): string
		local M = S and S.Engine and S.Engine.Money
		if M then
			return M.say(tonumber(n) or 0)
		end
		return tostring(n) .. " million won"
	end
	local event = L.event
	local walking = L.walking
	local lifeOf, rankOf, classOf, barOf = L.lifeOf, L.rankOf, L.classOf, L.barOf
	local Npcs = L.Npcs
	local Milestones = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Milestones")) :: any
	local body: (player: Player, session: any, fresh: boolean) -> ()
	local Scaling = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Scaling")) :: any
	local Progression = L.Progression or require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Progression"))
	local XP = Progression.XP
	local M = Progression.MASTERY
	local P = {}

	-- ── the record, made safe once a session, and what it gives (worked out again on a change) ──
	local cache: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
	local function entry(session: any): any
		local data = session.profile.Data
		local c = cache[session]
		if not c or c.state ~= data.hlProg then
			local st = Progression.clean(data.hlProg)
			data.hlProg = st
			c = { state = st }
			cache[session] = c
		end
		return c
	end
	local function stateOf(session: any): any
		return entry(session).state
	end
	local function classKeyOf(session: any): string
		local life = lifeOf(session)
		return Progression.classKey(if life and rankOf(session) > 0 then classOf(life) else nil)
	end
	local function plainOf(B: any, mods: { any }): boolean
		if #mods > 0 then
			return false
		end
		for _, key in Progression.EFFECT_KEYS.flat do
			if (B[key] or 0) ~= 0 then
				return false
			end
		end
		for key in Progression.EFFECT_KEYS.nested do
			if next(B[key]) ~= nil then
				return false
			end
		end
		return true
	end
	-- (B, mods, plain: a Hunter with nothing that changes a number)
	local function bonusesOf(session: any): (any, { any }, boolean)
		local c = entry(session)
		local key = classKeyOf(session)
		-- (the class upgrade the rank lets count: server/HunterLive/Upgrades, Hunter/Ladder)
		local cap = if L.upCap then L.upCap(session) else nil
		if c.B == nil or c.key ~= key or c.dirty or c.cap ~= cap then
			-- a class's chart that no longer fits beside the Gate gives its newest stars back first
			Progression.fit(c.state, key)
			c.B, c.mods = Progression.bonuses(c.state, key, cap)
			c.key, c.dirty, c.cap = key, false, cap
			c.plain = plainOf(c.B, c.mods)
		end
		return c.B, c.mods, c.plain
	end
	local function changed(session: any)
		entry(session).dirty = true
	end
	local function bump(st: any, key: string, n: number?)
		st.stats[key] = math.min(1e9, (st.stats[key] or 0) + (n or 1))
	end

	local function playerOfLife(life: any): (Player?, any)
		if not life then
			return nil, nil
		end
		for player in walking do
			local session = S.sessions[player]
			if session and lifeOf(session) == life then
				return player, session
			end
		end
		return nil, nil
	end
	local function rootOf(player: Player): BasePart?
		local ch = player.Character
		return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	end
	local function healthShare(player: Player): number
		local ch = player.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		return if h and h.MaxHealth > 0 then h.Health / h.MaxHealth else 1
	end
	local function monsterNear(pos: Vector3, radius: number): boolean
		for _, m in Npcs.monsters do
			local mr = m.model and m.model.PrimaryPart
			if mr and m.hum.Health > 0 and (mr.Position - pos).Magnitude <= radius then
				return true
			end
		end
		return false
	end

	-- (the Leveler: a life whose orb could not read it, Games/BitLeveling's Rank Day; it has no
	-- level ceiling)
	local function levelerOf(session: any): boolean
		local life = lifeOf(session)
		return life ~= nil and type(life.flags) == "table" and life.flags.leveler == true
	end
	local function ceilingOf(session: any): number
		return Progression.ceilingOf(rankOf(session), levelerOf(session))
	end
	-- ── what a record has done, for titles (the record's own facts, and the life's) ──
	local function factsOf(session: any, st: any): any
		local key = classKeyOf(session)
		local life = lifeOf(session)
		-- (techniques this life knows join the record's list, found across lives)
		for _, id in (life and life.traits) or {} do
			if type(id) == "string" and string.sub(id, 1, 6) == "sk_tq_" and #id <= 48 then
				st.seen[id] = true
			end
		end
		local f = Progression.facts(st, key)
		f.atCeiling = if f.level >= ceilingOf(session) then 1 else 0
		if life then
			local rank = rankOf(session)
			local flags = life.flags or {}
			local counts = (HW.state(life) or {}).counts or {}
			f.lifeRank = rank
			f.lifeAge = life.age or 0
			f.lifeRaids = counts.raids or 0
			f.lifeSaved = counts.saved or 0
			f.lifeRed = if flags.hw_was_red or (counts.red or 0) > 0 then 1 else 0
			f.lifeDouble = if flags.hw_was_double or (counts.double or 0) > 0 then 1 else 0
			f.lifeY10 = if flags.tq_y10 then 1 else 0
			f.lifeY20 = if flags.tq_y20 then 1 else 0
			f.lowVet = if rank == 1 and flags.tq_y10 then 1 else 0
			local mentors, schools = 0, 0
			for _, flag in { "tq_paeng", "tq_eom", "tq_bae" } do
				if flags[flag] then
					mentors += 1
				end
			end
			for _, flag in { "tq_ex_japan", "tq_ex_usa", "tq_ex_china", "tq_ex_india", "tq_ex_europe" } do
				if flags[flag] then
					schools += 1
				end
			end
			f.lifeMentors, f.lifeSchools = mentors, schools
			-- (Rank Day and after: the Leveler, a re-assessment, an S-rank's limit broken)
			f.lifeLeveler = if flags.leveler then 1 else 0
			f.lifeReassessed = if flags.reassessed then 1 else 0
			f.lifeLimit = if flags.limit_broken then 1 else 0
			-- (the open world: first in an arc that was won, a guild war won, the Association's
			-- standing: the life's facts count beside the record's)
			f.queensbane = math.max(f.queensbane or 0, if flags.title_queensbane then 1 else 0)
			f.crownbreaker = math.max(f.crownbreaker or 0, if flags.title_crownbreaker then 1 else 0)
			f.uncounted = math.max(f.uncounted or 0, if flags.title_uncounted then 1 else 0)
			f.nobodysNumber = math.max(f.nobodysNumber or 0, if flags.title_nobodys_number then 1 else 0)
			f.uncorrected = math.max(f.uncorrected or 0, if flags.title_uncorrected then 1 else 0)
			f.knownAbove = math.max(f.knownAbove or 0, if flags.title_known_above then 1 else 0)
			f.firstUp = math.max(f.firstUp or 0, if flags.title_first_up then 1 else 0)
			f.offTheLine = math.max(f.offTheLine or 0, if flags.title_off_the_line then 1 else 0)
			f.paidInFull = math.max(f.paidInFull or 0, if flags.title_paid_in_full then 1 else 0)
			f.gaEnded = math.max(f.gaEnded or 0, if flags.title_ga_ended then 1 else 0)
			f.gaFreed = math.max(f.gaFreed or 0, if flags.title_ga_freed then 1 else 0)
			f.gaThird = math.max(f.gaThird or 0, if flags.title_ga_third then 1 else 0)
			f.warWins = math.max(f.warWins or 0, (type(life.gw) == "table" and tonumber(life.gw.wins)) or 0)
			f.redClears = math.max(f.redClears or 0, tonumber(counts.redWalked) or 0)
			f.doubleClears = math.max(f.doubleClears or 0, tonumber(counts.doubleWalked) or 0)
			local okT, _, tier = pcall(function()
				return S.Content.estate.Association.standing(life)
			end)
			f.assocTier = if okT and type(tier) == "number" then tier else 0
			-- five awakened moves on the bar
			local class = classOf(life)
			if class and rank > 0 then
				local n = 0
				for _, id in barOf(session, life, class) do
					if Progression.masteryRank(st.mastery[id]) >= M.awaken then
						n += 1
					end
				end
				f.barAwakened = n
			end
		end
		return f
	end
	-- the titles just earned (the first one is worn at once, if none is)
	local function earnTitles(session: any): { string }
		local st = stateOf(session)
		local new = Progression.earnTitles(st, factsOf(session, st), os.time())
		if #new > 0 and not st.title then
			st.title = new[1]
			changed(session)
		end
		return new
	end

	-- ── what the client is told ──
	local function summary(session: any): any
		local st = stateOf(session)
		local level, into, need = Progression.levelOf(st.xp)
		return { level = level, xp = st.xp, into = into, need = need, available = Progression.available(st, classKeyOf(session)), shards = st.shards }
	end
	function P.xpOf(session: any): number
		return tonumber(stateOf(session).xp) or 0
	end
	local bountyView: (Player?, any) -> { any } -- (the bounty board, further down)
	local function view(session: any): any
		local st = stateOf(session)
		bonusesOf(session) -- (fits the class's chart first)
		local key = classKeyOf(session)
		local out = summary(session)
		out.bounties = bountyView(nil, session)
		out.max = Progression.MAX_LEVEL
		out.road = Milestones.road(out.level, 4)
		-- (the soft ceiling of the life's rank, and whether this is the Leveler, who has none)
		out.ceiling = ceilingOf(session)
		out.leveler = levelerOf(session) or nil
		out.heir = (P.leveler and P.leveler.heir and P.leveler.heir(session)) or nil -- (the player's, whatever this life is)
		out.points = Progression.points(st)
		out.classKey = key
		out.rank = rankOf(session)
		local spent, respec = {}, {}
		for _, id in Progression.TREE_ORDER do
			spent[id] = Progression.spent(st, id)
			if spent[id] > 0 then
				respec[id] = Progression.respecCost(st, id)
			end
		end
		out.spent, out.respec = spent, respec
		out.state = { xp = st.xp, gift = st.gift, shards = st.shards, alloc = st.alloc, asc = st.asc, mastery = st.mastery, titles = st.titles, title = st.title, stats = st.stats }
		out.facts = factsOf(session, st)
		local life = lifeOf(session)
		out.money = if life then math.floor(tonumber(life.money) or 0) else nil
		local class = life and classOf(life)
		out.bar = if class and out.rank > 0 then barOf(session, life, class) else nil
		-- (who is looking, for Hunter/SkillFilter on the client: only what fits them is drawn)
		out.sub = Progression.subOf(st, key)
		out.up = (type(st.up) == "table" and tonumber(st.up[key])) or 0
		out.family = if life and L.familyOf then L.familyOf(life) else nil
		return out
	end
	local function push(player: Player, msg: any)
		pcall(function()
			event:FireClient(player, { prog = msg })
		end)
	end
	local function titleName(st: any): string?
		local t = st.title and Progression.titleById[st.title]
		return t and t.name
	end
	-- the level and the title worn, on the character (and the title under the name over its head)
	local function badge(player: Player, session: any)
		local ch = player.Character
		if ch and ch:GetAttribute("HunterLive") then
			local st = stateOf(session)
			local title = titleName(st)
            local spec=nil
            for _,id in st.alloc[classKeyOf(session)] or {} do
                local n=Progression.nodes[id]
                if n and n.subclass then spec=n.name end
            end
            ch:SetAttribute("HunterSubclass",spec)
            if spec then title=if title then spec.." · "..title else spec end
            ch:SetAttribute("HunterLevel", (Progression.levelOf(st.xp)))
			ch:SetAttribute("HunterTitle", title)
			local hum = ch:FindFirstChildOfClass("Humanoid")
			if hum then
				local base = ch:GetAttribute("NameBase")
				if type(base) ~= "string" then
					base = hum.DisplayName
					ch:SetAttribute("NameBase", base)
				end
				hum.DisplayName = if title then base .. " · " .. title else base
			end
		end
	end

	-- XP: the stars' and the title's share on top; a level up, and the titles it brought, in the
	-- same message. `extra` rides along (a mastery rank). Returns what was given.
	-- THE BOUNTY BOARD: the Association posts three bounties a day (UTC), the same three for a
	-- Hunter all day, different tomorrow; each is counted from the moment it's posted, and pays
	-- XP, mana shards and money the moment it's done. Kept in profile.Data.hlBounty.
	local BOUNTIES = {
		{ id = "kills", name = "Clear the streets", how = "Put down %d monsters, anywhere.", stat = "kills", need = { 20, 30, 45 } },
		{ id = "elites", name = "The marked ones", how = "Bring down %d elites in Gates.", one = "Bring down an elite in a Gate.", stat = "elites", need = { 1, 2, 3 } },
		{ id = "boss", name = "Boss bounty", how = "Bring down %d Gate bosses.", one = "Bring down a Gate boss.", stat = "bosses", need = { 1, 1, 2 } },
		{ id = "gates", name = "Close a Gate", how = "Clear %d Gates you walk into.", one = "Clear a Gate you walk into.", stat = "gates", need = { 1, 2, 3 } },
		{ id = "crystals", name = "Collection run", how = "Gather %d mana crystals.", stat = "crystals", need = { 6, 10, 15 } },
		{ id = "helped", name = "Good citizen", how = "Get %d frozen bystanders moving.", stat = "helped", need = { 2, 3, 5 } },
		{ id = "chests", name = "Treasure hunter", how = "Open %d chests in Gates.", one = "Open a chest in a Gate.", stat = "chests", need = { 1, 2, 3 } },
		{ id = "practice", name = "Keep sharp", how = "Clear the practice Gate %d times.", one = "Clear the practice Gate once.", stat = "practice", need = { 1, 1, 2 } },
	}
	P.BOUNTIES = BOUNTIES
	-- (its XP by what the board's day asks, times your rank's share: a board that paid a new Hunter 1,100 XP
	-- took them from level 1 to 12 with one card, and every slot opened at once)
	local BOUNTY_PAY = { xp = { 400, 700, 1100 }, share = Progression.XP.bounty, shards = { 3, 5, 8 }, money = { 1, 3, 8, 20, 50, 140 } }
	local function bountyXp(session: any, tier: number): number
		return math.floor(BOUNTY_PAY.xp[tier] * (BOUNTY_PAY.share[math.clamp(rankOf(session), 1, 6)] or 1) + 0.5)
	end
	local paying = false
	local function today(): number
		return math.floor(os.time() / 86400)
	end
	-- today's board for this Hunter (made when first asked for, each day)
	local function board(player: Player?, session: any): any
		local data = session.profile.Data
		local b = data.hlBounty
		local day = today()
		if type(b) ~= "table" or b.day ~= day or type(b.list) ~= "table" then
			local st = stateOf(session)
			local uid = if player then player.UserId else 0
			local picks, order = {}, {}
			for i = 1, #BOUNTIES do
				order[i] = i
			end
			-- (a shuffle seeded by the day and the Hunter: the same three all day)
			local seed = (day * 7919 + uid * 104729) % 2147483647
			for i = #order, 2, -1 do
				seed = (seed * 48271) % 2147483647
				local j = (seed % i) + 1
				order[i], order[j] = order[j], order[i]
			end
			for k = 1, 3 do
				local def = BOUNTIES[order[k]]
				local tier = ((seed + k * 31) % 3) + 1
				table.insert(picks, { id = def.id, tier = tier, need = def.need[tier], base = st.stats[def.stat] or 0 })
			end
			b = { day = day, list = picks }
			data.hlBounty = b
		end
		return b
	end
	bountyView = function(player: Player?, session: any): { any }
		local b = board(player, session)
		local st = stateOf(session)
		local out = {}
		for _, e in b.list do
			local def
			for _, d in BOUNTIES do
				if d.id == e.id then
					def = d
				end
			end
			if def then
				local have = math.clamp((st.stats[def.stat] or 0) - (e.base or 0), 0, e.need)
				table.insert(out, { id = e.id, name = def.name, how = if e.need == 1 and def.one then def.one else string.format(def.how, e.need), have = have, need = e.need, done = e.paid == true, tier = e.tier, xp = bountyXp(session, e.tier), shards = BOUNTY_PAY.shards[e.tier] })
			end
		end
		return out
	end
	P.bountyView = bountyView
	local grant: (Player, any, number, string, any?) -> number
	-- pays any bounty that's done (from grant, after every counted thing)
	local function checkBounties(player: Player, session: any)
		if paying then
			return
		end
		local b = board(player, session)
		local st = stateOf(session)
		for _, e in b.list do
			if not e.paid then
				local def
				for _, d in BOUNTIES do
					if d.id == e.id then
						def = d
					end
				end
				if def and (st.stats[def.stat] or 0) - (e.base or 0) >= e.need then
					e.paid = true
					paying = true
					st.shards = (st.shards or 0) + BOUNTY_PAY.shards[e.tier]
					local life = lifeOf(session)
					local pay = BOUNTY_PAY.money[math.clamp(rankOf(session), 1, 6)] * e.tier
					if life and sim.applyResult then
						local report = sim.newReport and sim.newReport() or { entries = {} }
						pcall(function()
							sim:applyResult(life, { money = pay, log = string.format("The Association paid out a bounty: %s (%s).", def.name, cash(pay)) }, report)
						end)
					end
					grant(player, session, bountyXp(session, e.tier), "bounty", { bounty = { id = e.id, name = def.name, money = pay, shards = BOUNTY_PAY.shards[e.tier] }, bounties = bountyView(player, session) })
					paying = false
				end
			end
		end
	end
	P.checkBounties = checkBounties
	-- a chest opened in a Gate (server/HunterLive/Dungeon, through init)
	function P.chest(player: Player, session: any)
		bump(stateOf(session), "chests")
		checkBounties(player, session)
	end

	-- ── (group) BEING CARRIED through a Gate over your rank (Engine/Carry; server/HunterLive/
	-- Dungeon's GOING IN TOGETHER): your share of the XP, no more than the day's carried XP
	-- (Carry.DAY_XP, by your own rank: profile.Data.hlCarry), and never a Hunter Level from it.
	-- A bounty's pay isn't the Gate's, so it's as ever. ──
	local Carry = S.Engine and S.Engine.Carry or require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Engine"):WaitForChild("Carry"))
	local function dungeons(): any
		return (S.HunterLive and S.HunterLive.dungeons) or L.dungeons
	end
	-- (gateEnd says who it's for: a Hunter who pulled out is no longer in the Gate)
	local carryNow: any, carryInst: any = nil, nil
	local foeNow: any = nil -- (what fell, while its XP is given)
	local function carryOf(player: Player): (any, any)
		if carryInst then
			return carryNow, carryInst
		end
		local D = dungeons()
		if D and D.carryOf then
			return D.carryOf(player)
		end
		return nil, nil
	end
	local function carriedGain(session: any, st: any, c: any, gain: number, why: string?): number
		local own = tonumber(c.own) or 1
		gain = math.floor(gain * Progression.carried(own, own + (tonumber(c.gap) or 0), tonumber(c.share) or 1, why) + 0.5)
		local data = session.profile.Data
		local day = today()
		local rec = data.hlCarry
		if type(rec) ~= "table" or rec.day ~= day then
			rec = { day = day, xp = 0 }
			data.hlCarry = rec
		end
		gain = math.min(gain, math.max(0, Carry.dayCap(c.own) - (tonumber(rec.xp) or 0)))
		local level = Progression.levelOf(st.xp)
		gain = if level >= Progression.MAX_LEVEL then 0 else math.min(gain, math.max(0, Progression.totalFor(level + 1) - 1 - st.xp))
		rec.xp = (tonumber(rec.xp) or 0) + gain
		return gain
	end
	P.carriedGain = carriedGain

	-- THE FOUR SLOTS (Hunter/Abilities.slotGate): a Gate opens them one at a time (HunterLive/DungeonLesson);
	-- whoever has the levels without the Gates has them at Abilities.slotLevel. -> true: it was shut until now
	local Slots = Progression.Abilities
	function P.openSlot(player: Player, session: any, slot: string): boolean
		local st = stateOf(session)
		st.open = if type(st.open) == "table" then st.open else {}
		if st.open[slot] or not Slots.slotGate[slot] then
			return false
		end
		st.open[slot] = true
		local life = lifeOf(session)
		if life and L.barNow then
			pcall(L.barNow, player, session)
		end
		return true
	end
	function P.slotName(slot: string): string
		return (Slots.SLOT_INFO[slot] or {}).name or slot
	end
	-- the slot this Hunter's next Gate opens ("E" .. "G"), or nil
	function P.slotDue(session: any): string?
		local st = stateOf(session)
		local life = lifeOf(session)
		local counts = life and (HW.state(life) or {}).counts
		local n = math.max(tonumber(counts and counts.raids) or 0, tonumber((st.stats or {}).gates) or 0) + 1
		for _, slot in Slots.LESSONS do
			if not (st.open or {})[slot] then
				return if n >= Slots.slotGate[slot] then slot else nil
			end
		end
		return nil
	end

	grant = function(player: Player, session: any, amount: number, why: string, extra: any?): number
		local st = stateOf(session)
		local B = bonusesOf(session)
		-- (a Leveler is paid by how far it stood over them: HunterLive/Leveler)
		local lev = P.leveler and P.leveler.of(session)
		if lev then
			amount = P.leveler.worth(player, session, amount, why, foeNow, carryInst)
		end
		-- (a training hall, an island, a relic: Games/BitLeveling/Assets, through server/HunterEstate)
		local own = 0
		if S.estateFx then
			local okE, fxE = pcall(S.estateFx, lifeOf(session))
			own = if okE and type(fxE) == "table" then fxE.xp or 0 else 0
		end
		local gain = math.max(0, math.floor(amount * math.max(0, 1 + (B.xp or 0) + own) + 0.5))
		-- (group) carried: a share, capped (above)
		local carried, inGate = nil, nil
		if why ~= "bounty" then
			carried, inGate = carryOf(player)
		end
		if carried then
			gain = carriedGain(session, st, carried, gain, why)
		end
		-- (past the life's rank's ceiling only a tenth counts; the Leveler has no ceiling)
		local raw = gain
		gain = Progression.ceilingGain(st.xp, gain, rankOf(session), levelerOf(session))
		if lev then
			gain = P.leveler.wall(session, st.xp, gain)
		end
		local capped = gain < raw and not lev
		local before = Progression.levelOf(st.xp)
		st.xp = math.min(Progression.totalFor(Progression.MAX_LEVEL), st.xp + gain)
		local msg = summary(session)
		msg.gain, msg.why = gain, why
		if msg.level > before then
			msg.levelUp = msg.level
		end
		-- (something real every few levels, and the next thing on the road: Hunter/Milestones)
		if msg.level > before then
			local got = {}
			for _, slot in Slots.LESSONS do
				if msg.level >= Slots.slotLevel[slot] and P.openSlot(player, session, slot) then
					table.insert(got, string.format("Your %s (%s) is open.", Slots.SLOT_INFO[slot].name, slot))
				end
			end
			for l = before + 1, msg.level do
				for _, text in Milestones.at(l) do
					table.insert(got, text)
				end
				if Milestones.GEAR[l] and L.gear then
					pcall(L.gear, player, session, Milestones.GEAR[l])
				end
				local g = Milestones.gift(l)
				if g then
					st.shards = math.min(1e7, (st.shards or 0) + g.shards)
					local life = lifeOf(session)
					if life and L.gift then
						L.gift(life, g.crystals, math.clamp(rankOf(session), 1, 6), if g.core then 1 else 0)
					end
				end
			end
			msg.brought = if #got > 0 then got else nil
			msg.shards = st.shards
			body(player, session, false)
		end
		msg.nextUp = Milestones.next(msg.level)
		if carried then
			msg.carried = true -- (group: the client says it was a carried share)
		end
		if lev then
			local wall = P.leveler.stands(session)
			msg.wall = if wall then { at = wall.at, name = wall.name } else nil
		end
		if capped then
			msg.ceiling = ceilingOf(session) -- (the client says the rank's ceiling slowed it)
		end
		-- (group) on their record of the Gate they're in, for the results
		if why ~= "bounty" then
			local D = dungeons()
			if D and D.noteXp then
				pcall(D.noteXp, player, gain, why, inGate)
			end
		end
		local new = earnTitles(session)
		if #new > 0 then
			msg.titles = new
			msg.available = Progression.available(st, classKeyOf(session))
			msg.title = st.title
			badge(player, session)
		elseif msg.levelUp then
			badge(player, session)
		end
		for k, v in extra or {} do
			msg[k] = v
		end
		if gain > 0 or msg.titles or extra then
			push(player, msg)
		end
		-- (every counted thing comes through here: a bounty may be done now)
		if not paying then
			checkBounties(player, session)
		end
		return gain
	end
	P.grant = grant
	P.stateOf = stateOf
	P.view = view
	-- something the record counts happened somewhere else (a revive, an enchanted or a raid boss
	-- put down, a boss on each floor of a Double Dungeon): counted, and titles looked at again
	function P.count(player: Player, session: any, key: string, n: number?)
		if type(key) ~= "string" or #key > 24 then
			return
		end
		local st = stateOf(session)
		bump(st, key, n)
		local new = earnTitles(session)
		if #new > 0 then
			push(player, { titles = new, title = st.title, available = Progression.available(st, classKeyOf(session)) })
			badge(player, session)
		end
	end
	P.ceilingOf = ceilingOf
	-- (the class upgrades, server/HunterLive/Upgrades: the record, and a change to it)
	P.stateOf, P.changed, P.classKeyOf, P.view, P.push = stateOf, changed, classKeyOf, view, push

	-- ── the fight asks ──
	function P.moveFor(_player: Player, session: any, ab: any, class: string?): any
		local st = stateOf(session)
		local B, mods, plain = bonusesOf(session)
		local rank = Progression.masteryRank(st.mastery[ab.id])
		if plain and rank <= 1 then
			return ab
		end
		return Progression.effective(ab, B, mods, rank, class)
	end
	function P.edge(player: Player, session: any, manaShare: number?): number
		local B, _, plain = bonusesOf(session)
		if plain then
			return 1
		end
		local x = 1
		if B.dmgLow ~= 0 and healthShare(player) < 0.35 then
			x += B.dmgLow
		end
		if B.dmgFull ~= 0 and (manaShare or 0) >= 0.8 then
			x += B.dmgFull
		end
		return math.max(0.25, x)
	end
	function P.combat(player: Player, session: any, cs: any): any
		local B, _, plain = bonusesOf(session)
		if plain then
			return cs
		end
		local out = table.clone(cs)
		local share = 0
		if L.manaOf then
			local m = L.manaOf(player, session)
			share = if m and m.max > 0 then m.cur / m.max else 0
		end
		-- (sums for Hunter/Scaling's groups: what was charted is training, the moment's is apart)
		out.training = (cs.training or 0) + B.dmg + B.attack
		out.moment = P.edge(player, session, share) - 1
		out.critSum = (cs.critSum or 0) + B.crit
		out.crit = Scaling.critChance(out.critSum)
		return out
	end
	-- what the chart, the title and the upgrade add to a blow and to a move, as shares
	function P.shares(session: any): (number, number)
		local B, _, plain = bonusesOf(session)
		if plain then
			return 0, 0
		end
		return B.dmg + B.attack, B.dmg + B.dmgOwn
	end
	function P.healthShare(session: any): number
		return bonusesOf(session).health
	end
	-- how much of a blow the stars let through (one factor of several: Scaling.through)
	function P.taken(player: Player, session: any): number
		local B, _, plain = bonusesOf(session)
		if plain then
			return 1
		end
		local x = 1 - B.tough
		if B.toughLow ~= 0 and healthShare(player) < 0.35 then
			x -= B.toughLow
		end
		return math.max(0.2, x)
	end
	-- a raised guard turns aside 70% of a blow from the front; the stars' guard, more
	function P.blocked(session: any, blocked: boolean?): number
		local B, _, plain = bonusesOf(session)
		if plain or not blocked or B.guard == 0 then
			return 1
		end
		return (1 - math.clamp(0.7 * (1 + B.guard), 0.3, 0.9)) / 0.3
	end
	function P.mana(session: any, max: number, regen: number): (number, number)
		local B, _, plain = bonusesOf(session)
		if plain or (B.mana == 0 and B.regen == 0) then
			return max, regen
		end
		return math.max(1, math.floor(max * math.max(0.25, 1 + B.mana) + 0.5)), regen * math.max(0.25, 1 + B.regen)
	end

	-- the stars' own share of the pace (init.luau PW.pace)
	function P.pace(session: any): number
		local B, _, plain = bonusesOf(session)
		return if plain then 1 else math.clamp(1 + B.speed, 0.5, 1.5)
	end

	-- a body's Health and pace, with the stars' (spawn: at once; after a change: keeping the share)
	body = function(player: Player, session: any, fresh: boolean)
		local ch = player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if not ch or not hum or not ch:GetAttribute("HunterLive") then
			return
		end
		local B = bonusesOf(session)
		local prank = rankOf(session)
		local maxHp = if L.bodyHealth then L.bodyHealth(session) else math.max(1, math.floor((L.RANK_HP[prank] or 100) * math.max(0.25, 1 + B.health) + 0.5))
		local pace = (L.RANK_SPEED[prank] or 16) * math.clamp(1 + B.speed, 0.5, 1.5) * (if L.speedMult then L.speedMult(session) else 1)
		if fresh then
			hum.MaxHealth = maxHp
			hum.Health = maxHp
			hum.WalkSpeed = pace
		elseif math.abs(hum.MaxHealth - maxHp) >= 1 then
			local share = if hum.MaxHealth > 0 then hum.Health / hum.MaxHealth else 1
			hum.MaxHealth = maxHp
			hum.Health = math.max(1, maxHp * share)
		end
		local w = walking[player]
		if w and not fresh and w.baseSpeed and math.abs(w.baseSpeed - pace) > 0.01 then
			local f = if w.baseSpeed > 0 then hum.WalkSpeed / w.baseSpeed else 1
			w.baseSpeed = pace
			hum.WalkSpeed = pace * f
		end
	end

	-- (a change to the record from outside: a class upgrade)
	P.after = function(player: Player, session: any)
		changed(session)
		body(player, session, false)
		-- (and the titles it brought: Ascended, Sovereign, Crown of the Class)
		local new = earnTitles(session)
		if #new > 0 then
			push(player, { titles = new, title = stateOf(session).title, available = Progression.available(stateOf(session), classKeyOf(session)) })
		end
		badge(player, session)
	end
	-- (the life changed somewhere else: a guild war won, the Association's standing, an arc's
	-- first place): the titles are looked at again
	function P.recheck(player: Player, session: any)
		local new = earnTitles(session)
		if #new > 0 then
			local st = stateOf(session)
			push(player, { titles = new, title = st.title, available = Progression.available(st, classKeyOf(session)) })
			badge(player, session)
		end
		return new
	end
	function P.joined(player: Player, session: any, model: Model)
		local _, _, plain = bonusesOf(session)
		if not plain then
			body(player, session, true)
		end
		local _ = model
		local new = earnTitles(session)
		badge(player, session)
		local msg = summary(session)
		msg.view = view(session)
		if #new > 0 then
			msg.titles = new
			msg.title = stateOf(session).title
		end
		push(player, msg)
	end

	-- ── what earns it ──
	local hurtBy: { [any]: { [Player]: number } } = setmetatable({}, { __mode = "k" }) :: any
	local lastLanded: { [Player]: number } = {}
	local fought: { [number]: { [Player]: boolean } } = {}
	function P.hurt(m: any, amount: number, life: any)
		local player = playerOfLife(life)
		if not player or amount <= 0 then
			return
		end
		local t = hurtBy[m]
		if not t then
			t = {}
			hurtBy[m] = t
		end
		t[player] = (t[player] or 0) + amount
		lastLanded[player] = os.clock()
		local inc = tonumber(m.incident)
		if inc and inc < 900000 then
			fought[inc] = fought[inc] or {}
			fought[inc][player] = true
		end
	end
	local function shareOf(session: any): number
		return XP.share[math.clamp(rankOf(session), 1, 6)] or 1
	end
	function P.kill(m: any, life: any)
		local killer, session = playerOfLife(life)
		m.felledBy = killer -- (whose last blow it was: HunterLive/Dungeon films it)
		local rank = math.clamp(math.floor(tonumber(m.rank) or 1), 1, 6)
		-- (in a Gate it is as strong as its Gate, whoever it is: an A-rank's name at the end of an E-rank Gate was worth
		-- five levels at once)
		local at = math.clamp(math.min(rank, tonumber(m.gateRank) or rank), 1, 6)
		local worth = XP.kill[at] * (if m.summoned then XP.summon else 1) * (if m.boss then XP.boss elseif m.elite then XP.elite else 1)
		if m.dungeon and not m.boss and not m.elite and XP.dungeonKill then
			worth *= (XP.dungeonKill[at] or 1) * (if (tonumber(m.wave) or 1) > 1 then XP.laterWave or 1 else 1)
		end
		if killer and session then
			local st = stateOf(session)
			bump(st, "kills")
			-- (group: what a carried Hunter brings down isn't theirs to boast of, on the record's
			-- ranks, bosses and elites, the titles that come of them)
			if not carryOf(killer) then
				bump(st, "k" .. rank)
				if m.boss then
					bump(st, "bosses")
				end
				if m.elite then
					bump(st, "elites")
				end
			end
			foeNow = m
			local ok, err = pcall(grant, killer, session, worth, if m.boss then "boss" else "kill")
			foeNow = nil
			if not ok then
				error(err)
			end
		end
		-- the others who hurt it badly enough
		local max = math.max(1, m.hum and m.hum.MaxHealth or 1)
		local by: { [Player]: number } = hurtBy[m] or {}
		for p, dealt in by do
			local s2 = S.sessions[p]
			if p ~= killer and s2 and walking[p] and dealt >= max * XP.assistShare then
				bump(stateOf(s2), "assists")
				foeNow = m
				local ok, err = pcall(grant, p, s2, worth * XP.assist, "assist")
				foeNow = nil
				if not ok then
					error(err)
				end
			end
		end
		hurtBy[m] = nil
	end
	function P.used(player: Player, session: any, ab: any)
		local root = rootOf(player)
		if not root then
			return
		end
		local inFight = (L.inDuel and L.inDuel(player)) or monsterNear(root.Position, XP.fightRadius)
		if not inFight then
			return
		end
		bump(stateOf(session), "casts")
		if ab.slot == "G" then
			bump(stateOf(session), "ults")
		end
		local t0 = os.clock()
		-- (whether it landed is known a moment later: a bolt has to get there)
		task.delay(1.4, function()
			if not player.Parent or S.sessions[player] ~= session then
				return
			end
			local st = stateOf(session)
			local B = bonusesOf(session)
			local landed = (ab.mult or 0) <= 0 or (lastLanded[player] or 0) >= t0
			local before = st.mastery[ab.id] or 0
			local add = (M.perCast[ab.slot] or 1) * (if landed then M.landed else 1) * math.max(0, 1 + B.mastery)
			local now = math.floor(math.min(1e6, before + add) * 10 + 0.5) / 10
			st.mastery[ab.id] = now
			local r0, r1 = Progression.masteryRank(before), Progression.masteryRank(now)
			local info = { id = ab.id, pts = now, rank = r1, up = r1 > r0, awakened = r1 >= M.awaken and r0 < M.awaken }
			if info.awakened then
				info.name = Progression.evolvedName(ab.id)
			end
			grant(player, session, (XP.cast[ab.slot] or 2) * (if landed then 2 else 1) * shareOf(session), "cast", { mastery = info })
		end)
	end
	function P.crystal(player: Player, session: any, rank: number): number
		local r = math.clamp(math.floor(tonumber(rank) or 1), 1, 6)
		local st = stateOf(session)
		bump(st, "crystals")
		st.shards = math.min(1e7, st.shards + (Progression.SHARDS.crystal[r] or 1))
		grant(player, session, XP.crystal[r], "crystal")
		local B = bonusesOf(session)
		return math.max(0, 1 + B.crystal)
	end
	function P.cache(player: Player, session: any, _rank: number): number -- (the mana shards it had)
		local st = stateOf(session)
		bump(st, "caches")
		st.shards = math.min(1e7, st.shards + Progression.SHARDS.cache)
		grant(player, session, XP.cache * shareOf(session), "cache")
		return Progression.SHARDS.cache
	end
	function P.help(player: Player, session: any)
		local st = stateOf(session)
		bump(st, "helped")
		if rankOf(session) <= 0 then
			bump(st, "civHelped")
		end
		grant(player, session, XP.help * shareOf(session), "help")
	end
	-- a year older, on the life's own screens (server/init: +1 YEAR). was: the age before it
	function P.year(player: Player, session: any, was: number)
		local life = lifeOf(session)
		local rank = rankOf(session)
		if not life or not life.alive or rank <= 0 or not life.flags.licensed or life.age <= was then
			return
		end
		local st = stateOf(session)
		if Progression.levelOf(st.xp) >= XP.yearTo or (tonumber(life.flags.field_year) or 0) >= life.age then
			return
		end
		life.flags.field_year = life.age
		grant(player, session, XP.year[math.clamp(rank, 1, 6)], "year")
	end
	function P.respond(player: Player, session: any)
		bump(stateOf(session), "responds")
		grant(player, session, XP.respond * shareOf(session), "respond")
	end
	function P.down(player: Player)
		local session = S.sessions[player]
		if session then
			bump(stateOf(session), "downs")
			earnTitles(session)
		end
	end
	-- a Gate in the street has closed: who stood by it to the end, who held its break
	function P.incidentEnd(inc: any)
		local who = fought[inc.id]
		fought[inc.id] = nil
		local rank = math.clamp(math.floor(tonumber(inc.rank) or 1), 1, 6)
		local red = inc.kind == "red"
		for player in walking do
			local session = S.sessions[player]
			local root = rootOf(player)
			if session and root then
				local st = stateOf(session)
				if inc.breakOut and who and who[player] and inc.outcome ~= "zone_lost" then
					bump(st, "breaks")
					grant(player, session, XP.held[rank] * (if red then XP.red else 1), "held")
				elseif inc.resolved and not inc.breakOut and inc.pos and (root.Position - inc.pos).Magnitude <= XP.watchRadius then
					bump(st, "clears")
					if red then
						bump(st, "reds")
					end
					grant(player, session, XP.watch[rank] * (if red then XP.red else 1), "watch")
				end
			end
		end
	end
	-- a Gate walked into has ended (Dungeon.finish): cleared, pulled out of, or lost
	function P.gateEnd(inst: any, outcome: string)
		local rank = math.clamp(math.floor(tonumber(inst.rank) or 1), 1, 6)
		local red = inst.kind == "red"
		-- (the Association's practice Gate is safe, and worth less: a Gate of its own, not a raid)
		local practice = type(inst.story) == "string" and S.Content and type(S.Content.practiceGates) == "table" and S.Content.practiceGates[inst.story] ~= nil
		local worth = XP.gate[rank] * (if red then XP.red else 1) * (if practice then XP.practice else 1)
		-- (group) how many were carried through it, for the carriers' bonus
		local D = dungeons()
		local carriedN = if D and D.carriedCount then D.carriedCount(inst, outcome) else 0
		for player, st0 in inst.players or {} do
			local session = S.sessions[player]
			if session then
				local st = stateOf(session)
				-- (group) carried: their share of it (grant), and the record's Gates aren't theirs
				local carried = inst.carried and inst.carried[player]
				carryNow, carryInst = carried, inst
				local ok, err = pcall(function()
					if practice and outcome == "won" and st0 ~= "fled" then
						bump(st, "practice")
						grant(player, session, worth, "practice")
					elseif outcome == "won" and st0 ~= "fled" then
						if not carried then
							bump(st, "gates")
							-- (their guild's as well: a deed, two from C, three from S)
							if S.guildDeed then
								S.guildDeed(player, 1 + rank // 3)
							end
							if inst.kind == "break" then
								bump(st, "breaks")
							end
							if red then
								bump(st, "reds")
							end
						end
						grant(player, session, worth, "gate")
						-- (group) THE CARRY BONUS: a carrier of the Gate's rank, a share of its XP for each
						-- Hunter carried through it, and the count on their record
						if not carried and carriedN > 0 and rankOf(session) >= rank then
							bump(st, "carries", carriedN)
							grant(player, session, XP.gate[rank] * Carry.BONUS_XP * carriedN, "carry")
						end
					elseif st0 == "fled" or outcome == "fled" then
						grant(player, session, worth * XP.gateFled, "fled")
					else
						grant(player, session, worth * XP.gateLost, "lost")
					end
				end)
				carryNow, carryInst = nil, nil
				if not ok then
					warn("[Progress] gateEnd: " .. tostring(err))
				end
			end
		end
	end

	-- the halls somebody cleared before their connection went, of a Gate that ended without them (GateSeats).
	-- t: their ticket { rank, red?, carried? }; share: of what a clear of it is worth
	function P.halls(player: Player, session: any, t: any, share: number): number
		-- (carried in there: the same share as every other pay of that Gate)
		carryNow, carryInst = if t.carried then { own = math.clamp(rankOf(session), 1, 6), share = t.carried } else nil, { rank = t.rank }
		local ok, n = pcall(grant, player, session, XP.gate[math.clamp(t.rank, 1, 6)] * (if t.red then XP.red else 1) * share, "halls")
		carryNow, carryInst = nil, nil
		if not ok then
			error(n)
		end
		return n
	end

	-- ── the player's own choices (every payload checked) ──
	local handlers = S.handlers
	local function answer(session: any, extra: any?): any
		local out = { ok = true, prog = view(session) }
		for k, v in extra or {} do
			out[k] = v
		end
		return out
	end
	local function after(player: Player, session: any)
		changed(session)
		body(player, session, false)
		badge(player, session)
	end
	-- (the mod menu, server/Admin) the record was changed from outside: worked out again and sent
	function P.refresh(player: Player, session: any)
		after(player, session)
		local out = summary(session)
		out.view = view(session)
		push(player, out)
	end
	function handlers.hwProg(player, session)
		-- (anything the record has already done that it hasn't been given yet)
		if #earnTitles(session) > 0 then
			after(player, session)
		end
		return answer(session)
	end
	function handlers.hwProgChart(player, session, payload)
		local id = type(payload) == "table" and payload.star or nil
		if type(id) ~= "string" or #id > 16 then
			return { ok = false, error = "No such star." }
		end
		local st = stateOf(session)
		bonusesOf(session)
		local ok, why = Progression.allocate(st, classKeyOf(session), id)
		if not ok then
			return { ok = false, error = why or "You can't chart that star." }
		end
		after(player, session)
		local new = earnTitles(session)
		local node = Progression.nodes[id]
		return answer(session, { toast = string.format("Charted: %s.", node.name), titles = if #new > 0 then new else nil })
	end
	-- an ascendant star up a rank (the endgame: Progression.ascend)
	function handlers.hwProgAscend(player, session, payload)
		local id = type(payload) == "table" and payload.star or nil
		if type(id) ~= "string" or #id > 16 then
			return { ok = false, error = "No such star." }
		end
		local st = stateOf(session)
		bonusesOf(session)
		local ok, why = Progression.ascend(st, classKeyOf(session), id)
		if not ok then
			return { ok = false, error = why or "You can't raise that star." }
		end
		after(player, session)
		local new = earnTitles(session)
		local star = Progression.ascendant[id]
		return answer(session, { toast = string.format("%s: rank %d.", star.name, Progression.ascRank(st, id)), titles = if #new > 0 then new else nil })
	end
	function handlers.hwProgRelease(player, session, payload)
		local tree = type(payload) == "table" and payload.tree or nil
		local pay = type(payload) == "table" and payload.pay or nil
		if type(tree) ~= "string" or not Progression.trees[tree] then
			return { ok = false, error = "No such constellation." }
		end
		if pay ~= "shards" and pay ~= "money" then
			return { ok = false, error = "Pay with mana shards or with money." }
		end
		local st = stateOf(session)
		if Progression.spent(st, tree) <= 0 then
			return { ok = false, error = "Nothing is charted there." }
		end
		local cost = Progression.respecCost(st, tree)
		if pay == "shards" then
			if st.shards < cost.shards then
				return { ok = false, error = string.format("That takes %d mana shards; you have %d.", cost.shards, st.shards) }
			end
			st.shards -= cost.shards
		else
			local life = lifeOf(session)
			if not life or life.pending or life.battle then
				return { ok = false, error = "Your life can't pay for it right now." }
			end
			if (tonumber(life.money) or 0) < cost.money then
				return { ok = false, error = string.format("That takes %s.", cash(cost.money)) }
			end
			local report = sim.newReport and sim.newReport() or { entries = {} }
			sim:applyResult(life, { money = -cost.money, log = "You paid the Association's assessors to redraw your field chart from the beginning." }, report)
			if S.pushTo and S.lifeResponse then
				S.pushTo(player, S.lifeResponse(session, report))
			end
		end
		local n = Progression.respec(st, tree)
		after(player, session)
		return answer(session, { toast = string.format("%s is reset: %d point%s back.", Progression.trees[tree].name, n, if n == 1 then "" else "s") })
	end
	function handlers.hwProgTitle(player, session, payload)
		local id = type(payload) == "table" and payload.id or nil
		local st = stateOf(session)
		if id == nil then
			st.title = nil
		elseif type(id) ~= "string" or not st.titles[id] or not Progression.titleById[id] then
			return { ok = false, error = "You haven't earned that title." }
		else
			st.title = id
		end
		after(player, session)
		return answer(session)
	end

	Players.PlayerRemoving:Connect(function(player)
		lastLanded[player] = nil
	end)
	return P
end

return Progress
