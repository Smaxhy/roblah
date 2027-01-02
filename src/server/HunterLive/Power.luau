--[[
	WHAT A HUNTER BRINGS TO A FIGHT (server side of Hunter/Scaling and Hunter/Attributes). This
	gathers a life's stats, points, weapon, armour, skills and build once, keeps the answer for
	half a second, and hands it to everything that needs a number: the blows and moves in
	server/HunterLive/init.luau, a body's
	Health (init and Progress), damage taken, and the Build page.

		local PW = Power.install(L)      L: { S, sim, HW, lifeOf, rankOf, classOf, live, skills,
		                                 schools, prog, up }  (live: what is worn and dealt)
		PW.sheet(life) -> sheet          everything below, for this life now
		PW.unit(life, kind, more)        one share of damage: kind "attack" | "skill";
		                                 more = { training, rise, moment } (sums of shares)
		PW.live(life)                    what is worn, dealt and completed (init's buildLive)
		PW.lead(session, rank)           this Hunter's unit over a typical one's of that rank
		PW.health(session)               a body's Health
		PW.taken(life, more)             the share of a blow that gets through (points in more)
		PW.ceiling(life)                 rank and upgrade, for Scaling.landed
		PW.sync(session)                 the points spent, onto the life (life.trained)
		PW.view(session)                 the Build page
		PW.compare(life, gearId)         what another weapon would do for this Hunter

	Handlers: hwBuild -> { ok, build = view }, hwBuildSpend { stat, n }, hwBuildReset,
	hwBuildPick { id } (which complete build is on),
	hwBuildWeapon { id } -> { ok, weapon }. Every payload is checked here.

	FOR THE STORY'S CARDS (Games/BitLeveling/Events), nothing new to learn:
		result.strength = 4               raises the stat a weapon scales on, as it always did
		when.min = { charisma = 60 }      the life's own stat and half its trained points
		when.build = "warleader"          a named build complete (a list, or true for any)
		life.trained, life.buildOn        the points spent, and the build that is on
		Attributes.LINES[stat]            what a stat is for, in a Gate and in life, in words
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Power = {}

function Power.install(L: any): any
	local hunter = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter")
	local Scaling = require(hunter:WaitForChild("Scaling")) :: any
	local Attributes = require(hunter:WaitForChild("Attributes")) :: any
	local Progression = require(hunter:WaitForChild("Progression")) :: any
	local Forge = require(hunter:WaitForChild("Forge")) :: any
	local Leveler = require(hunter:WaitForChild("Leveler")) :: any
	local Heir = require(hunter:WaitForChild("Authority")) :: any
	local Milestones = require(hunter:WaitForChild("Milestones")) :: any
	local WeaponFeel = require(hunter:WaitForChild("WeaponFeel")) :: any
	local WeaponTraits = require(hunter:WaitForChild("WeaponTraits")) :: any
	local ClassWays = require(hunter:WaitForChild("ClassWays")) :: any
	local Abilities = require(hunter:WaitForChild("Abilities")) :: any
	local Enchants = Forge.Enchants
	local S, sim, HW = L.S, L.sim, L.HW
	local PW: any = { Scaling = Scaling, Attributes = Attributes }

	local VITAL_SHARE = 0.22 -- (the life's Vitality is its body, 100 to 800: this much of its ceiling is the stat)
	local cache: any = setmetatable({}, { __mode = "k" })
	local sessionOfLife: any = setmetatable({}, { __mode = "k" })
	local function sessionOf(life: any): any
		local hit = sessionOfLife[life]
		if hit and L.lifeOf(hit) == life then
			return hit
		end
		for _, session in S.sessions do
			if L.lifeOf(session) == life then
				sessionOfLife[life] = session
				return session
			end
		end
		return nil
	end
	local function recordOf(session: any): any
		return session and session.profile and session.profile.Data.hlProg
	end
	local function levelOf(session: any): number
		local st = recordOf(session)
		return (Progression.levelOf(st and st.xp or 0))
	end
	PW.sessionOf, PW.levelOf = sessionOf, levelOf
	-- does this Hunter's level hold a perk (Hunter/Milestones)?
	function PW.perk(session: any, id: string): boolean
		return session ~= nil and Milestones.has(levelOf(session), id)
	end
	-- what a heavy blow of this weapon is worth, in light ones (Scaling.HEAVY)
	function PW.heavyBlow(family: string?, weaponId: any): number
		return Scaling.heavyBlow(WeaponFeel.heavy(family, weaponId, 1).recover)
	end
	-- how many Gates this Hunter has walked into and cleared, in any life (Scaling.first)
	function PW.gatesCleared(session: any): number
		local st = recordOf(session)
		return (st and type(st.stats) == "table" and tonumber(st.stats.gates)) or 0
	end
	-- the easing of a new Hunter's first Gates, for one of them (Health, blows)
	function PW.first(player: any, gateRank: number): (number, number)
		return Scaling.first(PW.gatesCleared(S.sessions[player]), gateRank)
	end
	local function classKey(life: any): string?
		local c = L.classOf(life)
		return if c then Progression.classKey(c) else nil
	end
	-- a Leveler's own record (Hunter/Leveler), or nil for every other Hunter
	function PW.levOf(session: any): any?
		local life, st = L.lifeOf(session), recordOf(session)
		return if life and type(life.flags) == "table" and life.flags.leveler == true and st and type(st.lev) == "table" then st.lev else nil
	end
	-- how many points this Hunter has in all, what one stat can take, and the level the next comes at
	function PW.allow(session: any): (number, number, number?)
		local level, usual = levelOf(session), Attributes.CAP[math.clamp(L.rankOf(session), 0, 6)]
		local lev = PW.levOf(session)
		if not lev then
			return Attributes.points(level), usual, Attributes.nextPoint(level)
		end
		return math.max(Attributes.points(level), Leveler.points(level, lev)), Leveler.cap(usual, lev), if level < Progression.MAX_LEVEL then level + 1 else nil
	end
	-- what only a Leveler has on top, as shares of a blow and of Health: what they overcame, and an heir's path
	function PW.ownOf(life: any): (number, number)
		if not (type(life) == "table" and type(life.flags) == "table" and life.flags.leveler == true) then
			return 0, 0
		end
		local session = sessionOf(life)
		local st = recordOf(session)
		local own, health = Leveler.own(st and type(st.lev) == "table" and st.lev.over or 0)
		if life.flags.sys_heir == true then
			local a, b = Heir.share(session.profile.Data.authority, st and (Progression.levelOf(st.xp)) or 1)
			own += a
			health += b
		end
		return own, health
	end
	-- the points spent, as this rank may use them, onto the life (so the life's checks count them)
	function PW.sync(session: any)
		local life = L.lifeOf(session)
		if not life then
			return
		end
		local st = recordOf(session)
		local key = classKey(life)
		local pts = st and key and type(st.pts) == "table" and st.pts[key] or nil
		local total, cap = PW.allow(session)
		life.trained = if pts and next(pts) ~= nil then Attributes.clean(pts, levelOf(session), L.rankOf(session), total, cap) else nil
		cache[life] = nil
		-- (which build is complete, for the life's cards: Engine/Conditions `build`)
		local on = PW.sheet(life).build
		life.buildOn = on and on.id or nil
	end
	function PW.clear(life: any)
		if life then
			cache[life] = nil
		end
	end

	-- the stats a fight counts: the life's own, what is worn, the points
	local function statsOf(life: any, live: any): any
		local out = {}
		local worn = live.stats or {}
		local trained = life.trained or {}
		local usual = if type(life.flags) == "table" and life.flags.leveler == true then Attributes.CAP[math.clamp(HW.playerRank(sim, life), 0, 6)] else nil
		for _, k in Attributes.STATS do
			local own = math.max(0, tonumber(life.stats and life.stats[k]) or 0)
			if k == "vitality" then
				local ok, max = pcall(function()
					return sim:maxHealthOf(life)
				end)
				own = (if ok then max else 100) * VITAL_SHARE
			end
			out[k] = own + (tonumber(worn[k]) or 0) + (if usual then Leveler.felt(trained[k], usual) else tonumber(trained[k]) or 0)
		end
		return out
	end
	-- a weapon id read for this Hunter: its letters, what it asks, what is missing, its group
	local function weaponOf(life: any, id: any, stats: any): any
		local Weapons = HW.weapons()
		local base, stars, shiny, list = nil, nil, nil, nil
		if Weapons and type(id) == "string" then
			base, stars, shiny, list = Weapons.parse(id)
		end
		if not base then
			return { letters = Attributes.BARE, needs = {}, short = 0, power = 0, level = 0, enchant = 0 }
		end
		local def = Weapons.byId[base]
		local fam = Weapons.FAMILIES[def.family]
		local letters = Attributes.letters(def.family, fam)
		local needs = Attributes.weaponNeeds(letters, def.grade, stars)
		local short, why = Attributes.short(needs, stats)
		local en = Enchants.live(list)
		-- (the marks its first stat has passed, and the passive an A or S weapon wakes)
		local steps, stepStat, stepNext = Attributes.stepsOf(letters, stats)
		local met = short <= 0
		return {
			steps = steps, stepStat = stepStat, stepNext = stepNext, met = met and next(needs) ~= nil,
			trait = WeaponTraits.of(base), traitRank = WeaponTraits.rank(steps, met),
			id = id, base = base, stars = stars, grade = def.grade, family = def.family, shape = fam.shape, class = def.class,
			letters = letters, needs = needs, short = short, why = why,
			power = Weapons.power(base, stars, shiny), over = def.over ~= nil,
			level = if Forge.Levels then Forge.Levels.mult(life, id) - 1 else 0,
			enchant = en.dmg - 1,
		}
	end
	local function scrollOf(life: any): number
		local ok, v = pcall(function()
			return if sim.pack.estate then sim.pack.estate.Crafting.damageMult(life) - 1 else 0
		end)
		return if ok and type(v) == "number" then v else 0
	end
	local function gearOf(life: any, w: any): number
		return Scaling.gearGroup({ rank = math.max(1, HW.playerRank(sim, life)), power = w.power, level = w.level, enchant = w.enchant, steps = w.steps, met = w.met, short = w.short, scroll = scrollOf(life), over = w.over })
	end
	-- the armour worn: its weight, what it asks
	local function armourOf(life: any, stats: any): any
		local ar = Attributes.armourOf(life.gear and life.gear.armor)
		if not ar then
			return nil
		end
		local needs = Attributes.armourNeeds(ar, stats)
		local short, why = Attributes.short(needs, stats)
		return { kind = ar.kind, grade = ar.grade, weight = ar.weight, needs = needs, short = short, why = why }
	end

	-- what is worn and dealt, with the named build's part and the load's on top (the same keys,
	-- held to the same caps: Hunter/Wearables LIVE_CAP). Everything in the fight reads this one.
	-- (life: a home to come back to, or a trade, helps a little: pack.lifeLoops.edge. Each key it may
	-- use, and the most of it)
	local LIFE_EDGE = { guardPts = 0.1, heal = 0.14, mana = 0.14, fortune = 0.1 }
	local BOND_EDGE = { dmg = 0.15, skill = 0.15, crit = 0.1, haste = 0.1, hp = 0.15, guardPts = 0.12, heal = 0.15, mana = 0.15, fortune = 0.15 }
	local function merged(raw: any, build: any, load: any, life: any): any
		local out = table.clone(raw)
		local caps = L.caps or {}
		local loops = sim.pack.lifeLoops
		if loops and loops.edge then
			local ok, edge = pcall(loops.edge, life)
			for k, most in LIFE_EDGE do
				local v = ok and type(edge) == "table" and tonumber(edge[k]) or nil
				if v then
					out[k] = math.min(caps[k] or 9, (tonumber(out[k]) or 0) + math.clamp(v, -most, most))
				end
			end
		end
		-- (what the people close to you give, each through its own cap: pack.bonds.gate)
		if sim.pack.bonds then
			local ok, more = pcall(sim.pack.bonds.gate, life)
			for k, most in BOND_EDGE do
				local v = ok and type(more) == "table" and tonumber(more[k]) or nil
				if v then
					out[k] = math.min(caps[k] or 9, (tonumber(out[k]) or 0) + math.clamp(v, 0, most))
				end
			end
		end
		for k, v in (build and build.live) or {} do
			out[k] = math.min(caps[k] or 9, (tonumber(out[k]) or 0) + v)
		end
		if load.haste ~= 0 then
			out.haste = (out.haste or 0) + load.haste
			out.speed = (out.speed or 0) + load.speed
			out.dodge = (out.dodge or 0) + load.dodge
		end
		return out
	end
	local NONE: any = nil
	local function make(life: any): any
		local raw = L.live(life)
		local stats = statsOf(life, raw)
		local rank = HW.playerRank(sim, life)
		local class = L.classOf(life)
		local w = weaponOf(life, life.gear and life.gear.weapon, stats)
		local ar = armourOf(life, stats)
		local ctx = { rank = rank, stats = stats, letters = w.letters, shape = w.shape, armour = ar and ar.kind }
		local build = if class and rank > 0 then Attributes.complete(class, ctx, life.buildPick) else nil
		local blow = Scaling.statGroup(w.letters, stats, rank, class)
		local effects = Attributes.effects(stats, rank, class)
		local load = Attributes.load(ar, w.shape, stats)
		return {
			live = merged(raw, build, load, life),
			rank = rank, class = class, stats = stats, weapon = w, armour = ar, ctx = ctx, build = build,
			effects = effects,
			load = load,
			blowStat = blow,
			-- (a move is mostly the Hunter's own craft: Attributes.moveStat)
			moveStat = Attributes.moveStat(class, stats, w.letters, rank),
			gear = gearOf(life, w),
			own = (PW.ownOf(life)),
		}
	end
	function PW.sheet(life: any): any
		if type(life) ~= "table" then
			if not NONE then
				NONE = { live = { resist = {}, stats = {}, guard = 1 }, rank = 1, stats = {}, weapon = { letters = Attributes.BARE, needs = {}, short = 0 }, effects = Attributes.effects({}), load = Attributes.LOADS[2], blowStat = 0, moveStat = 0, gear = 0 }
			end
			return NONE
		end
		local now = os.clock()
		local hit = cache[life]
		local gear = life.gear or {}
		if hit and now - hit.at < 0.5 and hit.weapon == gear.weapon and hit.armor == gear.armor and hit.form == life.form then
			return hit.v
		end
		local ok, v = pcall(make, life)
		if not ok then
			warn("[BitLeveling] power: " .. tostring(v))
			return PW.sheet(nil)
		end
		cache[life] = { at = now, weapon = gear.weapon, armor = gear.armor, form = life.form, v = v }
		return v
	end
	function PW.live(life: any): any
		return PW.sheet(life).live
	end
	-- what is left on a foe lasts this much longer (Mana, and some builds); a heavy blow staggers
	-- this much longer (Strength, and some builds)
	function PW.statusOf(life: any): number
		local sh = PW.sheet(life)
		return 1 + (sh.effects.status or 0) + (sh.live.status or 0)
	end
	function PW.staggerOf(life: any): number
		local sh = PW.sheet(life)
		return 1 + (sh.effects.stagger or 0) + (sh.live.stagger or 0)
	end
	-- how much faster these legs run (Agility)
	function PW.run(life: any): number
		local sh = PW.sheet(life)
		return math.clamp(math.clamp(Scaling.usual(sh.class, sh.rank, "agility") / 330, 0, 0.45) + (sh.effects.run or 0), 0, 0.6)
	end
	-- does the weapon in hand (the armour worn) give its special effect?
	function PW.meets(life: any): boolean
		return PW.sheet(life).weapon.short <= 0
	end

	local function training(life: any, sh: any, kind: string): number
		local live = sh.live
		local n = (live.dmg or 0)
		if kind == "skill" then
			n += (live.skill or 0) + (sh.effects.move or 0)
			if sh.class then
				n += L.skills(life, sh.class) * 0.03
			end
		else
			n += (live.attack or 0) + (sh.effects.blow or 0)
		end
		return n
	end
	-- [life] while its six wings are out (HunterLive/Arch): how many times what is in their hand counts (1, or ArchMonarch.MERGE)
	PW.wings = setmetatable({}, { __mode = "k" }) :: any
	function PW.unit(life: any, kind: string, more: any?): (number, any)
		local sh = PW.sheet(life)
		local m = more or {}
		return Scaling.unit({
			rank = math.max(1, m.rank or sh.rank),
			hands = ClassWays.hands(sh.class, kind, sh.rank) * Scaling.EDGE.blow,
			stat = if kind == "skill" then sh.moveStat else sh.blowStat,
			gear = (1 + sh.gear) * (life and PW.wings[life] or 1) - 1,
			training = training(life, sh, kind) + (m.training or 0),
			rise = m.rise or 0,
			moment = m.moment or 0,
			own = sh.own,
		})
	end
	-- the shares a fight's own numbers add (init's combatOf, the stars, the upgrade)
	local function standing(session: any, life: any): (number, number, number)
		local cs = L.combat(life)
		local attack = cs.training or 0
		local skill = 0
		local Prog, Up = L.prog(), L.up()
		if Prog and Prog.shares then
			local a, b = Prog.shares(session)
			attack += a
			skill += b
		end
		local rise = 0
		if Up then
			rise = Up.rise(session)
		end
		return attack, skill, rise
	end
	-- this Hunter's strength over a typical one's of `rank` (1: just what the Gate is made for)
	function PW.lead(session: any, rank: number): number
		local life = L.lifeOf(session)
		if not life then
			return 1
		end
		local attack, skill, rise = standing(session, life)
		local a = PW.unit(life, "attack", { training = attack, rise = rise })
		local b = PW.unit(life, "skill", { training = skill, rise = rise + 0.1 })
		-- (quick hands and telling blows count as strength too; a typical Hunter's are taken off)
		local cs = L.combat(life)
		local sure = (1 + cs.crit * (cs.critMult - 1)) / 1.13 * (0.95 / math.max(0.5, cs.haste))
		return (a + b) / 2 * math.max(1, sure) / Scaling.EDGE.blow / Scaling.typicalUnit(rank)
	end

	function PW.health(session: any, as: any?): number
		local life = L.lifeOf(session)
		local sh = as or PW.sheet(life)
		if not life then
			return Scaling.health(0, 0, 0)
		end
		local more = (sh.live.hp or 0) + (L.enchants(life).hp - 1) + (sh.effects.hp or 0)
		local Prog, Up = L.prog(), L.up()
		if Prog and Prog.healthShare then
			more += Prog.healthShare(session)
		end
		if Up then
			more += Up.body(session).health - 1
		end
		if life.flags and life.flags.raidPath == "Vanguard" then
			more += 0.1
		end
		more += select(2, PW.ownOf(life))
		more += (if PW.perk(session, "body") then 0.05 else 0) + (if PW.perk(session, "body2") then 0.05 else 0)
		return math.floor(Scaling.health(sh.rank, sh.stats.vitality, more, sh.class) * Scaling.EDGE.health + 0.5)
	end
	-- factors: a list of "this much gets through" factors (0.85: 15% less); each becomes points
	function PW.taken(life: any, factors: { number }): number
		local points = 0
		for _, f in factors do
			points += Scaling.points(f)
		end
		local sh = PW.sheet(life)
		points += (sh.live.guardPts or 0) + (sh.effects.guardPts or 0)
		return Scaling.through(points)
	end
	function PW.ceiling(life: any): (number, number)
		local session = sessionOf(life)
		local Up = L.up()
		return math.max(1, PW.sheet(life).rank), if session and Up then Up.tierOf(session) else 0
	end

	-- (how many times that is its room right now: a weapon above S, and six wings)
	function PW.room(life: any): number
		local R, over = Scaling.ROOM, PW.sheet(life).weapon.over
		return if life and PW.wings[life] then (if over then R.both else R.wings) elseif over then R.over else 1
	end

	-- ══ the Build page ═══════════════════════════════════════════════════════════════════════
	local function pct(x: number): number
		return math.floor(x * 1000 + 0.5) / 10
	end
	local function blowOf(session: any, life: any, sh: any): number
		local attack, _, rise = standing(session, life)
		return Scaling.unit({ rank = math.max(1, sh.rank), hands = ClassWays.hands(sh.class, "attack", sh.rank) * Scaling.EDGE.blow, stat = sh.blowStat, gear = sh.gear, training = training(life, sh, "attack") + attack, rise = rise, own = sh.own })
	end
	local function moveOf(session: any, life: any, sh: any): number
		local _, skill, rise = standing(session, life)
		return Scaling.unit({ rank = math.max(1, sh.rank), hands = ClassWays.hands(sh.class, "skill", sh.rank) * Scaling.EDGE.blow, stat = sh.moveStat, gear = sh.gear, training = training(life, sh, "skill") + skill, rise = rise, own = sh.own })
	end
	-- what a weapon would do in this Hunter's hands: { name?, letters, needs, why, blow, now, change }
	function PW.compare(life: any, gearId: any): any
		local session = sessionOf(life)
		local sh = PW.sheet(life)
		if not session or type(gearId) ~= "string" or not sim.pack.gear[gearId] then
			return nil
		end
		local w = weaponOf(life, gearId, sh.stats)
		if not w.base then
			return nil
		end
		local other = table.clone(sh)
		other.weapon = w
		other.blowStat = Scaling.statGroup(w.letters, sh.stats, sh.rank, sh.class)
		other.moveStat = Attributes.moveStat(sh.class, sh.stats, w.letters, sh.rank)
		other.gear = gearOf(life, w)
		local now, would = blowOf(session, life, sh), blowOf(session, life, other)
		local nowMove, wouldMove = moveOf(session, life, sh), moveOf(session, life, other)
		local need = {}
		for _, k in Attributes.STATS do
			if w.needs[k] then
				table.insert(need, { stat = k, name = Attributes.NAMES[k], need = w.needs[k], have = math.floor(sh.stats[k]), ok = sh.stats[k] >= w.needs[k] })
			end
		end
		return {
			id = gearId, letters = Attributes.lettersText(w.letters), needs = need, met = w.short <= 0, why = w.why,
			lost = if w.short > 0 then math.floor(Scaling.lost(w.short) * 100 + 0.5) else nil,
			blow = math.floor(would * 1.3 + 0.5), now = math.floor(now * 1.3 + 0.5), move = math.floor(wouldMove + 0.5), nowMove = math.floor(nowMove + 0.5),
			-- (the number on its page, the marks its stat has passed, and its passive)
			rating = Scaling.rating(w.power, w.level, w.enchant), steps = w.steps, stepsMost = #Attributes.STEPS,
			stepStat = w.stepStat and Attributes.NAMES[w.stepStat], stepHave = w.stepStat and math.floor(sh.stats[w.stepStat]) or nil, stepNext = w.stepNext,
			stepName = if w.steps > 0 then Attributes.STEP_NAMES[w.steps] else nil, stepGives = math.floor(Scaling.STEP * 100 + 0.5),
			passive = WeaponTraits.view(w.base, w.traitRank),
			change = pct(would / math.max(1, now) - 1), moveChange = pct(wouldMove / math.max(1, nowMove) - 1),
		}
	end
	-- ── WHAT CHANGED IN THESE HANDS ──
	-- a Hunter's own four numbers: a blow, a move, Health and MP. Taken before and after a point, a
	-- year, a training or a thing put on, they make the one line that says what it did.
	function PW.comma(n: number): string
		local t = tostring(math.floor(n + 0.5))
		local out = string.gsub(string.gsub(string.reverse(t), "(%d%d%d)", "%1,"), ",$", "")
		return string.reverse(out)
	end
	function PW.hands(session: any): any
		local life = L.lifeOf(session)
		if not life or not life.alive or L.rankOf(session) <= 0 then
			return nil
		end
		PW.sync(session)
		local sh = PW.sheet(life)
		return {
			hit = math.floor(blowOf(session, life, sh) * 1.3 + 0.5), move = math.floor(moveOf(session, life, sh) + 0.5),
			health = PW.health(session), mp = if L.pool then L.pool(session) else 0,
		}
	end
	-- "Hit 812 -> 868, Health 4,100 -> 4,100": nothing if nothing moved (all: say it anyway)
	function PW.handsLine(was: any, now: any, all: boolean?): string?
		if not was or not now then
			return nil
		end
		local bits, moved = {}, false
		for _, x in { { "hit", "Hit", true }, { "move", "Move", false }, { "health", "Health", true }, { "mp", "MP", false } } do
			local a, b = was[x[1]], now[x[1]]
			moved = moved or a ~= b
			if x[3] or a ~= b then
				table.insert(bits, string.format("%s %s -> %s", x[2], PW.comma(a), PW.comma(b)))
			end
		end
		return if moved or all then table.concat(bits, ", ") else nil
	end
	-- (the fields a stat has of its own, as a row says them; `add` in view)
	local GIVES = {
		strength = { { "stagger", "stuns +%.1f%%" }, { "knock", "throws %.1f%% further" } },
		agility = { { "haste", "blows %.1f%% quicker" }, { "run", "run +%.1f%%" }, { "crit", "crit chance +%.1f%%" }, { "dodge", "dodges back %.1f%% sooner" } },
		intelligence = { { "size", "moves %.1f%% wider" }, { "earn", "MP per hit +%.1f%%" } },
		vitality = { { "guardPts", "%.1f%% less taken" }, { "resist", "stuns on you %.1f%% shorter" } },
		willpower = { { "regen", "MP back %.1f%% sooner" }, { "heal", "healing +%.1f%%" } },
		luck = { { "critMore", "crits hit +%.1f%%" }, { "fortune", "crystals sell for +%.1f%%" } },
		charisma = { { "ally", "Hunters beside you +%.1f%%" } },
	}
	function PW.view(session: any): any
		local life = L.lifeOf(session)
		if not life then
			return nil
		end
		PW.sync(session)
		local sh = PW.sheet(life)
		local level = levelOf(session)
		local key = classKey(life)
		local pts = life.trained or {}
		local total, cap, nextAt = PW.allow(session)
		local spent = Attributes.spent(pts)
		local rows = {}
		local blow, move, hp = blowOf(session, life, sh), moveOf(session, life, sh), PW.health(session)
		local mp = if L.pool then L.pool(session) else 0
		for _, k in Attributes.STATS do
			-- what +1 gives: every number worked out again with one more
			local more = table.clone(sh)
			more.stats = table.clone(sh.stats)
			more.stats[k] += 10
			more.blowStat = Scaling.statGroup(sh.weapon.letters, more.stats, sh.rank, sh.class)
			more.weapon = weaponOf(life, life.gear and life.gear.weapon, more.stats)
			more.gear = gearOf(life, more.weapon)
			more.moveStat = Attributes.moveStat(sh.class, more.stats, sh.weapon.letters, sh.rank)
			-- (as this player reads it: what it is now and what it would be, then what else it does)
			local gives = {}
			local function turn(label: string, was: number, now: number)
				if now > was + 0.4 and now > was * 1.0005 then
					local w, n = PW.comma(was), PW.comma(now)
					-- (never "41 -> 41": less than one whole point is told in percent)
					table.insert(gives, if w ~= n then string.format("%s %s -> %s", label, w, n) else string.format("%s +%.1f%%", label, (now / math.max(1, was) - 1) * 100))
				end
			end
			local effects = Attributes.effects(more.stats, sh.rank, sh.class)
			more.effects = effects
			turn("hit", blow * 1.3, blowOf(session, life, more) * 1.3)
			turn("move", move, moveOf(session, life, more))
			if k == "vitality" then
				turn("Health", hp, PW.health(session, more))
			end
			if k == "willpower" and mp > 0 then
				local r = math.max(1, sh.rank)
				turn("MP", mp, mp * Abilities.manaPool(r, more.stats.willpower, sh.class) / math.max(1, Abilities.manaPool(r, sh.stats.willpower, sh.class)))
			end
			local a, b = effects, sh.effects
			local function add(field: string, text: string)
				local d = (a[field] or 0) - (b[field] or 0)
				if d > 0.0009 then
					table.insert(gives, string.format(text, d * 100))
				end
			end
			for _, x in GIVES[k] or {} do
				add(x[1], x[2])
			end
			local n, on, coming, at = Attributes.marksOf(k, sh.stats[k])
			table.insert(rows, {
				id = k, name = Attributes.NAMES[k], short = Attributes.SHORT[k], value = math.floor(sh.stats[k] + 0.5),
				points = pts[k] or 0, cap = cap, letter = sh.weapon.letters[k],
				gate = Attributes.LINES[k][1], life = Attributes.LINES[k][2],
				-- (what a Hunter of this class and rank usually has; the marks, passed and coming)
				usual = if sh.rank > 0 then math.floor(Scaling.usual(sh.class, sh.rank, k)) else nil,
				marks = n, mark = on and (on.name .. ": " .. on.line) or nil, nextMark = coming and string.format("At %d, %s: %s", at, coming.name, coming.line) or nil,
				ten = if #gives > 0 then table.concat(gives, ", ") else "Nothing more for this weapon.",
			})
		end
		local builds = {}
		for _, b in Attributes.buildsOf(sh.class) do
			local done, conditions, share = Attributes.checkBuild(b, sh.ctx)
			table.insert(builds, { id = b.id, name = b.name, how = b.how, bonus = Attributes.buildText(b), rows = conditions, share = share, done = done, on = sh.build ~= nil and sh.build.id == b.id })
		end
		local wid = life.gear and life.gear.weapon
		return {
			level = level, road = Milestones.road(level, 3), class = sh.class, classKey = key, rank = sh.rank,
			-- (the powers they keep in every Gate: server/HunterLive/KeepPower)
			keep = PW.keep and PW.keep.list(session) or nil,
			points = { total = total, spent = spent, left = math.max(0, total - spent), cap = cap, next = nextAt, reset = if spent <= 0 then nil elseif PW.perk(session, "respec") then 0 else Attributes.RESPEC[math.clamp(sh.rank, 0, 6)] },
			stats = rows, builds = builds,
			build = sh.build and { id = sh.build.id, name = sh.build.name, bonus = Attributes.buildText(sh.build) } or nil,
			weapon = if type(wid) == "string" then PW.compare(life, wid) else nil,
			armour = sh.armour and { kind = sh.armour.kind, met = sh.armour.short <= 0, why = sh.armour.why, lost = if sh.armour.short > 0 then math.floor(Scaling.lost(sh.armour.short) * 100 + 0.5) else nil } or nil,
			load = sh.load,
			-- (the class's own way of fighting, and what its moves go by: Hunter/ClassWays)
			way = ClassWays.view(sh.class, sh.rank), moveLine = if sh.class then Attributes.moveLine(sh.class) else nil,
			totals = { blow = math.floor(blow * 1.3 + 0.5), move = math.floor(move + 0.5), health = hp },
		}
	end

	-- (the Forge's page asks for the same: what this weapon does in these hands)
	Forge.inHands = PW.compare
	local handlers = S.handlers
	local function answer(session: any, extra: any?): any
		local out: any = { ok = true, build = PW.view(session) }
		for k, v in extra or {} do
			out[k] = v
		end
		return out
	end
	local function changed(player: Player, session: any)
		PW.sync(session)
		if L.changed then
			L.changed(player, session)
		end
	end
	function handlers.hwBuild(_player, session)
		if not L.lifeOf(session) then
			return { ok = false, error = "No life to look at." }
		end
		return answer(session)
	end
	function handlers.hwBuildSpend(player, session, payload)
		local life = L.lifeOf(session)
		local st = recordOf(session)
		local key = life and classKey(life)
		local stat = type(payload) == "table" and payload.stat or nil
		local n = math.clamp(math.floor(tonumber(type(payload) == "table" and payload.n) or 1), 1, 50)
		if not life or not st or not key or L.rankOf(session) <= 0 then
			return { ok = false, error = "Awaken and get a class first." }
		end
		if type(stat) ~= "string" or not Attributes.NAMES[stat] then
			return { ok = false, error = "No such stat." }
		end
		st.pts = type(st.pts) == "table" and st.pts or {}
		local total, cap = PW.allow(session)
		local pts = Attributes.clean(st.pts[key], levelOf(session), nil, total, math.max(cap, Attributes.CAP[6]))
		local left = total - Attributes.spent(pts)
		if left <= 0 then
			return { ok = false, error = "No points left. The next comes with your Hunter Level.", build = PW.view(session) }
		end
		local room = cap - (pts[stat] or 0)
		if room <= 0 then
			return { ok = false, error = string.format(if PW.levOf(session) then "%s can take %d points. A wall down gives it more room." else "%s can take %d points at your rank.", Attributes.NAMES[stat], cap), build = PW.view(session) }
		end
		n = math.min(n, left, room)
		local was = PW.hands(session)
		pts[stat] = (pts[stat] or 0) + n
		st.pts[key] = pts
		changed(player, session)
		-- (one line on the page, over the stats: what it did)
		return answer(session, { did = string.format("%s +%d. %s", Attributes.NAMES[stat], n, PW.handsLine(was, PW.hands(session), true) or "") })
	end
	function handlers.hwBuildReset(player, session)
		local life = L.lifeOf(session)
		local st = recordOf(session)
		local key = life and classKey(life)
		if not life or not st or not key or type(st.pts) ~= "table" or Attributes.spent(st.pts[key]) <= 0 then
			return { ok = false, error = "Nothing is spent." }
		end
		if life.pending or life.battle then
			return { ok = false, error = "Finish what's on your card first." }
		end
		local cost = if PW.perk(session, "respec") then 0 else Attributes.RESPEC[math.clamp(L.rankOf(session), 0, 6)]
		if (tonumber(life.money) or 0) < cost then
			return { ok = false, error = "That takes " .. Forge.cash(cost) .. "." }
		end
		local n = Attributes.spent(st.pts[key])
		life.money -= cost
		st.pts[key] = {}
		changed(player, session)
		return answer(session, { toast = if cost > 0 then string.format("%d points back, for %s.", n, Forge.cash(cost)) else string.format("%d points back.", n) })
	end
	-- which of the complete builds is on (none: the one this Hunter leans to most)
	function handlers.hwBuildPick(player, session, payload)
		local life = L.lifeOf(session)
		local id = type(payload) == "table" and payload.id or nil
		local b = type(id) == "string" and Attributes.buildById[id] or nil
		if not life or not b or b.class ~= L.classOf(life) then
			return { ok = false, error = "No such build." }
		end
		life.buildPick = b.id
		changed(player, session)
		return answer(session, { toast = b.name .. " it is." })
	end
	function handlers.hwBuildWeapon(_player, session, payload)
		local life = L.lifeOf(session)
		local id = type(payload) == "table" and payload.id or nil
		if not life or type(id) ~= "string" or #id > 200 then
			return { ok = false, error = "No such weapon." }
		end
		local w = PW.compare(life, id)
		return if w then { ok = true, weapon = w } else { ok = false, error = "No such weapon." }
	end
	return PW
end

return Power
