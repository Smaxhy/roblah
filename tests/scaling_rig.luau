--[[
	HUNTERS TO MEASURE (a rig for tests/scaling_check and tools/scaling_table): a typical and a
	best-in-slot Hunter of any class and rank, put into a life on the live server (tests/live_rig),
	and what their blows and moves really do to a practice dummy there. Nothing here works out
	damage: every number is read from the server's own "dmg" messages.

		local Rig = require("./scaling_rig")
		local rig = Rig.new()                          boots the live server
		rig.dress({ class, rank, kind = "typical" | "best", up = 0..3 })
		rig.measure()  -> { blow, chain, heavy, crit, Q, R, G, health, taken, mult }
]]
local LiveRig = require("./live_rig")
local process = require("@lune/process")

local Rig = {}
local LETTER = { "E", "D", "C", "B", "A", "S" }
Rig.LETTER = LETTER
Rig.CLASSES = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
Rig.MAIN = { fighter = "strength", mage = "intelligence", assassin = "agility", tanker = "vitality", ranger = "agility", healer = "willpower" }
Rig.SECOND = { fighter = "vitality", mage = "willpower", assassin = "strength", tanker = "strength", ranger = "intelligence", healer = "intelligence" }
-- a weapon family a class is likely to hold
Rig.FAMILY = { fighter = "sword", mage = "staff", assassin = "daggers", tanker = "hammer", ranger = "bow", healer = "rod" }
-- (E, D and C: the middle of what a new Hunter has there, tests/first_hour_check. They were 14, 35 and 70 while a
-- Gate at E paid for ten levels; RIG_LEVELS="14,35,70" measures those again)
Rig.LEVEL = { typical = { 6, 15, 35, 130, 230, 380 }, best = { 150, 250, 400, 550, 750, 1000 } }

do
	local at = 0
	for n in string.gmatch(process.env.RIG_LEVELS or "", "%d+") do
		at += 1
		Rig.LEVEL.typical[at] = tonumber(n)
	end
end

function Rig.new(opts: any?): any
	process.env.LIFESIM_PACK = "BitLeveling"
	local env = LiveRig.boot({ players = opts and opts.players or 1, civilians = 1, cframe = opts and opts.cframe, firstDelay = opts and opts.firstDelay })
	env.Config.hunterLive.events = false -- (no city events in the middle of a measurement)
	local ok, err = env.install()
	assert(ok, tostring(err))
	env.flush()
	local L, shared = env.Loader, env.shared
	local P = L.require(shared.Hunter.Progression)
	local Weapons = L.require(shared.Hunter.Weapons)
	local Abilities = L.require(shared.Hunter.Abilities)
	local Wear = L.require(shared.Hunter.Wearables)
	local Builds = L.require(shared.Hunter.Builds)
	local Sub = L.require(shared.Hunter.Subclasses)
	local Skills = L.require(shared.Games.BitLeveling.Skills)
	local WL = L.require(shared.Hunter.WeaponLevels)
	local Feel = L.require(shared.Hunter.WeaponFeel)
	local Npcs = L.require(env.server.HunterLive.Npcs)
	local rig: any = { env = env, P = P, Weapons = Weapons, Abilities = Abilities, Npcs = Npcs, Wear = Wear, Builds = Builds }
	local sim, S = env.sim, env.S
	local player, session = env.players[1], env.sessions[1]
	local V3 = env.roblox.Vector3
	rig.player, rig.session = player, session

	local function capOf(rank: number): number
		return if rank >= 6 then 500 else 100 + ({ 25, 55, 95, 150, 230 })[rank]
	end
	rig.capOf = capOf
	-- a weapon of a family and grade (the family's nearest)
	function rig.weapon(family: string, grade: number): string
		local best, gap = nil, 99
		for _, w in Weapons.list do
			if w.family == family and not w.unique then
				local d = math.abs(w.grade - grade)
				if d < gap then
					best, gap = w.id, d
				end
			end
		end
		return best :: string
	end
	-- the weapon whose own grade is the best for this class
	local function weaponOfClass(class: string, grade: number, want: string?): string
		local fam = want or Rig.FAMILY[class]
		local id = rig.weapon(fam, grade)
		if Weapons.byId[id].grade == grade then
			return id
		end
		for _, w in Weapons.list do
			if w.class == class and w.grade == grade and not w.unique then
				return w.id
			end
		end
		return id
	end

	local function chart(level: number, key: string, up: number, best: boolean): any
		local st = P.newState()
		st.xp = P.totalFor(level)
		if best then
			for id in P.titleById do
				st.titles[id] = 1
			end
			st.title = "sss_crown"
			local top, score = nil, -1
			for id, t in P.titleById do
				local s = (t.bonus and (t.bonus.dmg or 0) or 0)
				if s > score then
					top, score = id, s
				end
			end
			st.title = top
		end
		st.up = { [key] = up }
		-- the class first, damage first, then the Gate's
		local function worth(id: string): number
			local n = P.nodes[id]
			local w = 0
			for k, v in n.effect or {} do
				if string.sub(k, 1, 3) == "dmg" or k == "attack" or k == "crit" then
					if type(v) == "table" then
						for _, x in v do
							w += x
						end
					else
						w += v
					end
				end
			end
			return w / (n.cost or 1)
		end
		for _, tree in { key, "general" } do
			local list = table.clone(P.trees[tree].nodes)
			table.sort(list, function(a, b)
				local wa, wb = worth(a), worth(b)
				return if wa ~= wb then wa > wb else a < b
			end)
			local again = true
			while again do
				again = false
				for _, id in list do
					if P.canAllocate(st, key, id) and P.allocate(st, key, id) then
						again = true
						break
					end
				end
			end
		end
		if best then
			for _ = 1, 400 do
				local took = false
				for id, star in P.ascendant do
					if P.canAscend(st, key, id) and P.ascend(st, key, id) then
						took = true
					end
				end
				if not took then
					break
				end
			end
		end
		return st
	end

	-- put a Hunter together and walk them into the city
	-- (sx: every stat times this, the gear as it is: 0.5 a life that let them lie, 1.8 one that trained)
	function rig.dress(o: any): any
		local class, rank, best = o.class, o.rank, o.kind == "best"
		local up = o.up or 0
		local life = env.newLife(4000 + rank * 10)
		life.alive, life.age = true, 30
		life.pending, life.battle = nil, nil
		for _, c in Rig.CLASSES do
			life.flags["class_" .. c] = nil
		end
		life.flags["class_" .. class] = true
		life.flags.licensed = true
		life.flags.classKitIssued = true
		life.form = "hunter_" .. string.lower(LETTER[rank])
		life.traits = {}
		life.talent = nil
		local main, second = Rig.MAIN[class], Rig.SECOND[class]
		local cap = capOf(rank)
		for _, k in { "strength", "agility", "intelligence", "vitality", "willpower", "charisma", "luck" } do
			life.stats[k] = math.floor(cap * math.min(1, (o.sx or 1) * (o.stats or (if best then 1 elseif o.kind == "weak" then (if k == main then 0.36 elseif k == second then 0.25 else 0.18) elseif k == main then 0.5 elseif k == second then 0.35 else 0.22))))
		end
		-- (o.low: a life that never trained for it, whatever its rank. Random lives played to 44 have 33 to 50
		-- in their main stat and about as much in the others)
		if o.low then
			for _, k in { "strength", "agility", "intelligence", "willpower", "charisma", "luck" } do
				life.stats[k] = if k == main then 45 elseif k == second then 40 else 35
			end
		end
		life.stats.vitality = math.max(life.stats.vitality, 100)
		-- skills: everything the rank allows (best), or the class's first path (typical)
		for _, id in Skills.traits.order do
			local d = Skills.traits[id]
			if d and d.category == "skill" and (d.rank or 1) <= rank then
				local mine = d.class == class or (best and (d.craft or (type(d.classes) == "table" and table.find(d.classes, class) ~= nil)))
				if mine and (best or (d.step or 1) <= (if o.green then 1 else 6)) then
					table.insert(life.traits, id)
				end
			end
		end
		-- the build it was dealt: the class's own
		life.build = { v = 1, p = main, w = "charisma" }
		local arch = Builds.archetypeFor(class, life.build)
		if arch then
			life.build.arch = arch.id
			table.insert(life.traits, Builds.traitId(arch.id))
		end
		-- the weapon
		local weak = o.kind == "weak" -- (last rank's plain weapon, never forged, and half the training)
		local base = weaponOfClass(class, o.grade or (if best then 6 elseif weak then math.max(1, rank - 1) else rank), o.family)
		local gear
		if best then
			gear = Weapons.gearId(base, 5, true, {
				{ id = "keen", lv = 5 }, { id = "infuse", param = "fire", lv = 5 }, { id = "ruin", lv = 5 }, { id = "precision", lv = 5 }, { id = "gatebreaker", lv = 5 }, { id = "momentum", lv = 5 },
			})
		else
			gear = if weak then Weapons.gearId(base, 1, false, nil) else Weapons.gearId(base, if rank >= 4 then 2 else 1, false, if rank >= 3 then { { id = "keen", lv = 1 } } else nil)
		end
		if o.weapon ~= nil then
			gear = o.weapon or nil
		end
		life.gear = { weapon = gear }
		life.weaponXp = {}
		if gear then
			local xp = 0
			for lv = 1, (o.wlevel or (if best then WL.MAX elseif weak then 2 else 2 + rank)) - 1 do
				xp += WL.need(lv)
			end
			life.weaponXp[gear] = xp
		end
		life.gear.armor = if o.green then nil elseif best then "vault_mantle" .. math.min(6, rank + (if o.over then 1 else 0)) else "vault_shell" .. math.max(1, rank - 1)
		-- what's worn: the pieces with the most damage on them (best), a plain set a grade down (typical)
		for _, slot in Wear.SLOTS do
			local top, score = nil, -1
			for _, w in Wear.list do
				local g = if best then math.min(6, rank + 1) else math.max(1, rank - 1)
				if w.slot == slot.kind and w.grade <= g and (w.class == class or w.class == "any") and life.gear["ear"] ~= w.id and life.gear["ring"] ~= w.id then
					local def = env.pack.gear[w.id]
					local s
					if best then
						local lv = def.live or {}
						s = (lv.dmg or 0) * 6 + (lv.crit or 0) * 4 + (lv.critMult or 0) * 2 + (lv.skill or 0) * 5 + ((def.wear and def.wear[main]) or 0) * 0.02 + (if w.synergy and life.build.arch == w.synergy then 1 else 0)
					else
						s = if w.grade == g and w.rarity == "common" then 1 else 0
					end
					if s > score then
						top, score = w.id, s
					end
				end
			end
			if top and not o.green and (best or slot.id == "head" or slot.id == "neck" or slot.id == "hands" or slot.id == "ring") then
				life.gear[slot.id] = top
			end
		end
		local key = P.classKey(class)
		local level = o.level or (if best then Rig.LEVEL.best[rank] else Rig.LEVEL.typical[rank])
		local st = chart(level, key, up, best)
		-- (their six Gates are behind them: every slot is open, whatever the level. o.open: only these)
		st.open = o.open or { E = true, R = true, T = true, G = true }
		local mastery = if best then 7500 else ({ 20, 60, 140, 200, 300, 300 })[rank]
		for _, ab in Abilities.list do
			st.mastery[ab.id] = mastery
		end
		-- the build points of that level: two in three to the main stat, the rest behind it
		do
			local okA, Attributes = pcall(function()
				return L.require(shared.Hunter.Attributes)
			end)
			if okA and not o.unspent then
				local n, most = Attributes.points(level), Attributes.CAP[rank]
				local a = math.min(most, math.floor(n * 0.67 + 0.5))
				st.pts = { [key] = { [main] = a, [second] = math.min(most, n - a) } }
			end
		end
		session.profile.Data.hlProg = st
		session.profile.Data.hlBar = nil
		if rig.onDress then
			rig.onDress(life, st, o)
		end
		if o.inside then -- (they stand in a Gate, and go on standing there: another life, the same place)
			env.setLife(1, life)
			life.battle = rig.life.battle
			rig.life, rig.o = life, o
			return life
		end
		if player.Character then
			S.handlers.hwWalk(player, session, { on = false })
			env.flush()
			player.Character = nil
		end
		-- (nothing of the last Hunter's stays on this one: the longest buff there is, Focus, stacks and
		-- cooldowns all run out first; rig.hardest leaves every one of them on)
		for _ = 1, 16 do
			env.tick(3)
		end
		env.setLife(1, life)
		local r = S.handlers.hwWalk(player, session, { on = true })
		assert(r and r.ok, tostring(r and r.error))
		for _ = 1, 4 do
			env.tick(0.5)
		end
		player.Character:PivotTo(env.roblox.CFrame.new(3000, 4, 3000))
		rig.life, rig.o = life, o
		return life
	end

	local function clear()
		for _, m in table.clone(Npcs.monsters) do
			pcall(Npcs.removeMonster, m)
		end
		table.clear(Npcs.monsters)
	end
	-- a dummy that never dies and never hits, `d` studs ahead
	-- (beside: another next to the one that stands there)
	function rig.dummy(rank: number, d: number?, kind: string?, beside: boolean?): any
		if not beside then
			clear()
		end
		local m = Npcs.spawnMonster(rank, V3.new(3000, 1, 3000 - (d or 6)), 1, kind or "orc", true)
		m.rank = rank
		m.hum.MaxHealth, m.hum.Health = 1e13, 1e13
		m.def = table.clone(m.def)
		m.def.dmg = 0
		return m
	end
	local function sumDmg(from: number, plainOnly: boolean?): (number, number, number)
		local total, n, top = 0, 0, 0
		for i = from, #env.serverLog.all do
			local e = env.serverLog.all[i]
			if e.fx == "dmg" and e.kind == "monster" and not (plainOnly and e.crit) then
				total += e.amount
				n += 1
				top = math.max(top, e.amount)
			end
		end
		return total, n, top
	end
	rig.sumDmg = sumDmg
	-- everything this Hunter does, on a dummy of their own rank (or `rank`)
	function rig.measure(rank: number?): any
		local out: any = {}
		local r = rank or rig.o.rank
		local send = env.serverLog.onServer
		local ch = player.Character
		out.health = math.floor(ch:FindFirstChildOfClass("Humanoid").MaxHealth)
		-- plain chain: four blows, crits left out
		local real = math.random
		local per, seen = {}, {}
		local critMult = env.S.HunterLive.combatOf(rig.life).critMult
		local critTop = 0
		for step = 1, 40 do
			local m = rig.dummy(r)
			m.hum.Health = m.hum.MaxHealth
			-- (hurt, so nothing they heal is over and strikes by itself: Hunter/ClassWays)
			ch:FindFirstChildOfClass("Humanoid").Health = out.health * 0.5
			-- (and calm: one string after the other fills a Fighter's Fury, which whoever plays a fight out with these
			-- numbers adds by themselves. A blow is measured without it)
			do
				local ways = env.S.HunterLive.power.ways
				local _, _, _, st = ways.of(player, rig.life)
				if st then
					st.fury, st.furyUntil = 0, 0
				end
			end
			local at = #env.serverLog.all + 1
			send(player, "attack", { aim = { 3000, 4, 2990 } })
			env.tick(0.35)
			env.tick(0.35)
			-- (which step it was: read once it has been struck. After a finisher that found nothing the
			-- server keeps the next press until the body is ready, so at the press it isn't said yet)
			local st = ch:GetAttribute("Combo")
			-- (the biggest number of the press is the blow: what an enchant, a passive or an ally adds
			-- beside it is smaller, and may come first)
			local big, crit = 0, false
			for i = at, #env.serverLog.all do
				local e = env.serverLog.all[i]
				if e.fx == "dmg" and e.kind == "monster" and e.amount > big and e.by == player.UserId then
					big, crit = e.amount, e.crit == true
				end
			end
			if crit then
				critTop = math.max(critTop, big)
			end
			if big > 0 and st and st >= 1 then
				seen[st] = seen[st] or {}
				table.insert(seen[st], { n = if crit then big / critMult else big, crit = crit })
			end
			-- (each weapon at its own tempo: Hunter/WeaponFeel)
			local wait = Feel.blow(ch:GetAttribute("WeaponFamily"), st or 1, ch:GetAttribute("AttackHaste") or 1).wait
			env.tick(math.max(0.12, wait - 0.7 + 0.06))
		end
		out.family, out.weapon = ch:GetAttribute("WeaponFamily"), ch:GetAttribute("WeaponBase")
		out.tempo = Feel.of(out.family).tempo
		local _ = real
		-- (one share of the weapon, by the step that shows it cleanest: a build that crits most of the
		-- time may leave a step only its Starfalls. The chain's four blows average 1.3 of it)
		local unit = math.huge
		-- (the middle one of what each step did: every fifth hit of a five-star weapon is a Starfall, and
		-- a press that finds nothing leaves only what was burning)
		-- (crits count, as what they would have been: some builds hardly do anything else)
		for st, list in seen do
			table.sort(list, function(a, b)
				return a.n < b.n
			end)
			local mid = list[math.ceil(#list / 2)].n
			per[st] = mid
			for _, x in list do
				if not x.crit and math.abs(x.n / mid - 1) < 0.2 then
					per[st] = x.n
					break
				end
			end
		end
		-- (the smallest that a second step bears out: one that only ever showed what was burning, or an
		-- enchant beside a blow that missed, is a fifth of the truth and made this red by chance)
		local units = {}
		for k = 1, 4 do
			if per[k] then
				table.insert(units, per[k] / ({ 1, 1.1, 1.3, 1.8 })[k])
			end
		end
		table.sort(units)
		for k, u in units do
			if units[k + 1] and units[k + 1] < u * 1.35 then
				unit = u
				break
			end
		end
		unit = if unit < math.huge then unit else units[1] or unit
		out.blow = if unit < math.huge then unit * 1.3 else 0
		out.per = per
		out.crit = critTop
		-- the bar's best move of each slot
		local names = {}
		out.cost, out.heals, out.dry = {}, {}, {}
		-- one cast, everything it did: hum at `health` of its full when it begins
		local hum = ch:FindFirstChildOfClass("Humanoid")
		local function castOnce(slot: string, health: number): (number, number, number)
			for _ = 1, 60 do
				env.tick(1)
			end
			for _ = 1, 120 do
				if ch:GetAttribute("Mana") and ch:GetAttribute("Mana") >= (ch:GetAttribute("ManaMax") or 0) - 1 then
					break
				end
				env.tick(1)
			end
			hum.Health = hum.MaxHealth * health
			local was = hum.Health
			-- (back where they stood: the last move may have carried them off)
			ch:PivotTo(env.roblox.CFrame.new(3000, 4, 3000))
			local m = rig.dummy(r, 7)
			m.exposedUntil, m.weakUntil = 0, 0
			local at = #env.serverLog.all + 1
			local from = #env.serverLog.one + 1
			send(player, "skill", { slot = slot, aim = { 3000, 4, 2991 } })
			for i = from, #env.serverLog.one do
				local e = env.serverLog.one[i].data
				if type(e) == "table" and type(e.mana) == "table" and type(e.cooldown) == "table" then
					out.cost[slot] = math.max(0, e.mana.max - e.mana.cur) / e.mana.max
					out.pool = e.mana.max
				end
			end
			-- (a move that waits for its key again gets it, a moment after each time it asks)
			local plays, asked = env.S.HunterLive.power.plays, 0
			for k = 1, 150 do
				env.tick(0.1)
				if plays and k >= 6 and k % 5 == 0 and asked < 4 and plays.waiting(player, slot) then
					asked += 1
					send(player, "skill", { slot = slot, aim = { 3000, 4, 2991 } })
				end
			end
			local total, _, top = sumDmg(at)
			return total, top, (hum.Health - was) / hum.MaxHealth
		end
		for _, slot in { "Q", "E", "R", "T", "G" } do
			local total, top = castOnce(slot, 1)
			out[slot] = total
			out[slot .. "top"] = top
			names[slot] = ch:GetAttribute("AbilityId" .. slot)
			-- (a Healer's, again when they need it: what it heals, and what it does when nothing is over)
			if rig.o.class == "healer" then
				if not out.rest then
					-- (what comes back by itself in that time is no heal)
					local _, _, rest = castOnce("none", 0.02)
					out.rest = math.max(0, rest)
				end
				local dmg, _, healed = castOnce(slot, 0.02)
				out.heals[slot], out.dry[slot] = math.max(0, healed - out.rest - 0.01), math.min(dmg, total)
			end
		end
		hum.Health = hum.MaxHealth
		do
			local max = ch:GetAttribute("ManaMax") or 1
			out.faster = (ch:GetAttribute("ManaRegen") or 0) / (max * Abilities.MANA.regen) - 1
		end
		out.names = names
		clear()
		return out
	end
	-- THE HARDEST SINGLE BLOW this Hunter can land at all: every move they can put on their bar, with
	-- everything that can be on at once. A form of tier `form` (Hunter/Forms: an S-rank's, so more than an
	-- A-rank can have), the strongest buff any move lends
	-- (a friend's too), full Focus and MP, low Health (rage); the foe a boss, exposed, broken, weak,
	-- burning, slowed, nearly beaten, seen from behind and from far. Cast until it was a crit.
	--   -> biggest, what did it, how many moves were tried, how often each landed
	function rig.hardest(form: number?): (number, string, number, { [string]: number })
		local H, U = env.S.HunterLive.power.playHelpers, env.S.HunterLive.upgrades
		local Forms = L.require(shared.Hunter.Forms)
		local ch = player.Character
		local hum = ch:FindFirstChildOfClass("Humanoid")
		local send = env.serverLog.onServer
		local realForm = U.formOf
		if form then
			U.formOf = function()
				return Forms.TIERS[form].power
			end
		end
		local lent = 1
		for _, ab in Abilities.list do
			lent = math.max(lent, ab.buff and ab.buff.dmg or 1)
		end
		local top, what, tried, by = 0, "", 0, {}
		for _, ab in Abilities.list do
			if (ab.mult or 0) > 0 and (ab.class == rig.o.class or ab.class == "any") then
				local r = S.handlers.hwSkillBar(player, session, { slot = ab.slot, id = ab.id })
				if r and r.ok and ch:GetAttribute("AbilityId" .. ab.slot) == ab.id then
					tried += 1
					local best, crits, landed = 0, 0, 0
					-- (an ultimate until it was a crit twice; the rest, that can never be the hardest, once)
					local most, want = if ab.slot == "G" then 10 else 4, if ab.slot == "G" then 2 else 1
					for try = 1, most do
						env.tick(2)
						for k in H.cools[player] or {} do
							H.cools[player][k] = 0
						end
						local mana = H.mana(player)
						mana.cur = mana.max
						hum.Health = hum.MaxHealth * 0.3
						ch:PivotTo(env.roblox.CFrame.new(3000, 4, 3000))
						H.addBuff(player, { dmg = lent }, 30)
						env.S.HunterLive.power.focus(player, 9)
						rig.life.flags.raidPath = "Arcanist"
						local m = rig.dummy(rig.o.rank, if try % 3 == 0 then math.max(7, math.min(40, (ab.range or 10) - 4)) else 7)
						m.boss = true
						m.hum.Health = m.hum.MaxHealth * 0.2
						local late = os.clock() + 1e6
						m.exposedUntil, m.exposeMult, m.breakUntil, m.weakUntil, m.slowUntil = late, 1.5, late, late, late
						m.burning = { untilT = late, dps = 0, next = late }
						local root = m.model.PrimaryPart
						if try % 3 ~= 1 then
							m.model:PivotTo(env.roblox.CFrame.lookAt(root.Position, root.Position + V3.new(0, 0, -1))) -- (its back turned)
						end
						local at = #env.serverLog.all + 1
						local aim = { 3000, 4, root.Position.Z }
						send(player, "skill", { slot = ab.slot, aim = aim })
						local plays, asked = env.S.HunterLive.power.plays, 0
						for k = 1, 90 do
							env.tick(0.1)
							if plays and k >= 6 and k % 5 == 0 and asked < 4 and plays.waiting(player, ab.slot) then
								asked += 1
								send(player, "skill", { slot = ab.slot, aim = aim })
							end
						end
						local crit = false
						for i = at, #env.serverLog.all do
							local e = env.serverLog.all[i]
							if e.fx == "dmg" and e.kind == "monster" then
								crit = crit or e.crit == true
								best = math.max(best, e.amount)
								landed += 1
							end
						end
						crits += if crit then 1 else 0
						if crits >= want or (try >= 3 and best == 0) then
							break
						end
					end
					by[ab.id] = best
					if best > top then
						top, what = best, ab.name .. " (" .. ab.slot .. ")"
					end
				end
			end
		end
		U.formOf = realForm
		clear()
		return top, what, tried, by
	end
	-- WHOLE CASTS OF A HEALER WHO ISN'T HURT: every heal of theirs is past full Health, so each tick of it throws
	-- a light as well (Hunter/ClassWays, Overflow). Every R and G they can use once, on one foe that is exposed,
	-- broken and slowed, with the strongest buff there is.
	-- calm: nothing of that, the same dummy the other casts are measured on (rig.measure).
	-- -> the most one cast landed in all, which, how many moves threw lights, what each landed, threw and would have
	-- landed without a light, and the most of those whose lights added anything
	function rig.overflow(calm: boolean?): (number, string, number, { [string]: { number } }, { top: number, what: string })
		local Scaling = L.require(shared.Hunter.Scaling)
		local whole, own = Scaling.whole, 0
		Scaling.whole = function(had: any, who: any, amount: number, r: number, u: number?, light: boolean?, share: number?): number
			own += if light then 0 else amount
			return whole(had, who, amount, r, u, light, share)
		end
		local lit = { top = 0, what = "" }
		local H = env.S.HunterLive.power.playHelpers
		local PW = env.S.HunterLive.power
		local ch = player.Character
		local hum = ch:FindFirstChildOfClass("Humanoid")
		local send = env.serverLog.onServer
		local lent = 1
		for _, ab in Abilities.list do
			lent = math.max(lent, ab.buff and ab.buff.dmg or 1)
		end
		local top, what, threw, by = 0, "", 0, {}
		for _, ab in Abilities.list do
			if (ab.slot == "R" or ab.slot == "G") and (ab.mult or 0) > 0 and (ab.class == rig.o.class or ab.class == "any") then
				local r = S.handlers.hwSkillBar(player, session, { slot = ab.slot, id = ab.id })
				if r and r.ok and ch:GetAttribute("AbilityId" .. ab.slot) == ab.id then
					-- (what the last one left mending is over: its lights are its own)
					for _ = 1, 12 do
						env.tick(1)
					end
					for k in H.cools[player] or {} do
						H.cools[player][k] = 0
					end
					local mana = H.mana(player)
					mana.cur = mana.max
					ch:PivotTo(env.roblox.CFrame.new(3000, 4, 3000))
					local m = rig.dummy(rig.o.rank, 7)
					if not calm then
						H.addBuff(player, { dmg = lent }, 30)
						PW.focus(player, 9)
						m.boss = true
						local late = os.clock() + 1e6
						m.exposedUntil, m.exposeMult, m.breakUntil, m.weakUntil, m.slowUntil = late, 1.5, late, late, late
					end
					own = 0
					local at, lights = #env.serverLog.all + 1, tonumber(ch:GetAttribute("WayCount")) or 0
					local aim = { 3000, 4, m.model.PrimaryPart.Position.Z }
					send(player, "skill", { slot = ab.slot, aim = aim })
					local asked = 0
					for k = 1, 110 do
						hum.Health = hum.MaxHealth
						env.tick(0.1)
						if k >= 6 and k % 5 == 0 and asked < 4 and PW.plays.waiting(player, ab.slot) then
							asked += 1
							send(player, "skill", { slot = ab.slot, aim = aim })
						end
					end
					local sum = 0
					for i = at, #env.serverLog.all do
						local e = env.serverLog.all[i]
						if e.fx == "dmg" and e.kind == "monster" then
							sum += e.amount
						end
					end
					lights = (tonumber(ch:GetAttribute("WayCount")) or 0) - lights
					threw += if lights >= 5 then 1 else 0
					by[ab.id] = { sum, lights, own }
					if sum > own * 1.002 and sum > lit.top then
						lit.top, lit.what = sum, ab.name .. " (" .. ab.slot .. ")"
					end
					if sum > top then
						top, what = sum, ab.name .. " (" .. ab.slot .. ")"
					end
				end
			end
		end
		clear()
		Scaling.whole = whole
		return top, what, threw, by, lit
	end
	return rig
end
return Rig
