--[[
	STATS, BUILDS, SKILL JOBS AND THE ROAD (Hunter/Attributes, SkillKit, Milestones; server/HunterLive/
	Power), on the live server:
		lune run tests/build_check
	  1. every weapon family has letters on one or two stats; a high-grade weapon asks for them
	  2. each stat does something in a fight: ten more of it changes a number the server uses
	  3. short of what a weapon asks: it can be held, loses part of its power, its special effect
	     sleeps, and the reason is given; the same for armour
	  4. build points: one a level, spent and refused by the rules, taken back for a fee; they count
	     in the life's own checks
	  5. three builds a class can really be completed, by a Hunter of that rank, and give their bonus
	  6. every move has a job; the default bar covers open, build, spend, guard and finish for every
	     class at every rank; every combo pays off on the server; Focus is built and spent
	  7. mastery III changes how a move behaves; the road has something every few levels
	  8. old saves: maxed and empty Hunters of every class and rank still load and fight; no one is
	     ever locked out of holding a weapon
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new()
local env = rig.env
local check, L, shared, S = env.check, env.Loader, env.shared, env.S
local A = L.require(shared.Hunter.Attributes)
local Scaling = L.require(shared.Hunter.Scaling)
local Kit = L.require(shared.Hunter.SkillKit)
local Milestones = L.require(shared.Hunter.Milestones)
local Abilities, Weapons, P = rig.Abilities, rig.Weapons, rig.P
local PW = S.HunterLive.power
local player, session = rig.player, rig.session

print("1. letters and needs")
do
	local bad, even, n = {}, 0, 0
	for id, fam in Weapons.FAMILIES do
		local l = A.letters(id, fam)
		local c, sum = 0, 0
		for _, letter in l do
			c += 1
			sum += Scaling.LETTER[letter]
		end
		n += 1
		if c < 1 or c > 2 or sum < 1.15 or sum > 1.3 then
			table.insert(bad, id .. " " .. A.lettersText(l))
		end
		if c == 2 then
			even += 1
		end
	end
	check(#bad == 0 and n == 90, n .. " families scale on one or two stats, none worth much more than another", table.concat(bad, ", "))
	local e = A.weaponNeeds(A.letters("sword", Weapons.FAMILIES.sword), 1, 1)
	local s = A.weaponNeeds(A.letters("sword", Weapons.FAMILIES.sword), 6, 1)
	check(next(e) == nil and s.strength == 240 and s.agility and s.agility < s.strength, "an E-grade sword asks nothing; an S-grade one Strength 240 and some Agility")
	local item = env.pack.gear[Weapons.gearId(rig.weapon("sword", 6), 1, false)]
	check(string.find(item.effect, "Scales on STR A", 1, true) ~= nil and string.find(item.effect, "Needs Strength 240", 1, true) ~= nil, "and its card says so", item.effect)
end

print("2. what each stat does")
do
	rig.dress({ class = "fighter", rank = 4, kind = "typical" })
	local v = PW.view(session)
	local dull = {}
	for _, s in v.stats do
		if s.ten == "" or string.find(s.ten, "Nothing", 1, true) then
			table.insert(dull, s.name)
		end
	end
	check(#v.stats == 7 and #dull == 0, "ten more of any stat gives something, in numbers", table.concat(dull, ", "))
	for _, s in v.stats do
		print("        10 more " .. s.name .. ": " .. s.ten)
	end
	-- (the same claim, from the server's own fight numbers)
	local life = rig.life
	local function numbers(stat: string?): any
		life.stats[stat or "none"] = if stat then (life.stats[stat] or 0) + 60 else nil
		PW.clear(life)
		local cs = S.HunterLive.combatOf(life)
		local out = { blow = PW.unit(life, "attack"), haste = cs.haste, crit = cs.crit, critMult = cs.critMult, move = PW.unit(life, "skill"), earn = PW.sheet(life).effects.earn, size = PW.sheet(life).effects.size, heal = PW.sheet(life).effects.heal, ally = PW.sheet(life).effects.ally, stagger = PW.staggerOf(life), status = PW.statusOf(life), mana = env.Engine.HunterWorld.mana(env.sim, life).max }
		if stat then
			life.stats[stat] -= 60
		end
		PW.clear(life)
		return out
	end
	local base = numbers(nil)
	local str, agi, int, mp, luck, cha = numbers("strength"), numbers("agility"), numbers("intelligence"), numbers("willpower"), numbers("luck"), numbers("charisma")
	check(str.blow > base.blow * 1.05 and str.stagger > base.stagger, string.format("60 more Strength: a sword hits %.0f%% harder and staggers longer", (str.blow / base.blow - 1) * 100))
	check(agi.haste < base.haste and agi.blow > base.blow, "Agility: quicker blows, and a sword's second letter")
	check(int.move > base.move and int.earn > base.earn and int.size > base.size, string.format("Intelligence: a Fighter's moves %.0f%% stronger, wider, and more MP from a hit", (int.move / base.move - 1) * 100))
	check(mp.mana > base.mana * 1.2, string.format("Mana: a bar %.0f%% deeper", (mp.mana / base.mana - 1) * 100))
	check(mp.heal > base.heal and mp.status > base.status, "Mana: better healing, longer burns and slows")
	check(luck.crit > base.crit and luck.critMult > base.critMult, "Luck: crits a little more often, and harder")
	check(cha.ally > base.ally, "Charisma: the Hunters beside you hit harder")
end

print("3. short of what it asks")
do
	rig.dress({ class = "fighter", rank = 2, kind = "typical", grade = 6 })
	local life = rig.life
	local w = PW.sheet(life).weapon
	check(w.short > 0 and type(w.why) == "string", "a D-rank with an S-grade blade is short: " .. tostring(w.why))
	local low = PW.unit(life, "attack")
	life.stats.strength, life.stats.agility = 400, 400
	PW.clear(life)
	check(PW.sheet(life).weapon.short == 0, "and isn't once the stats are there")
	life.stats.strength, life.stats.agility = 77, 37
	PW.clear(life)
	check(low > Scaling.typicalUnit(2) * 0.6 and Scaling.lost(w.short) > 0.15 and Scaling.lost(1) <= 0.7, string.format("it still works, %d%% of its power gone (never more than 70%%)", Scaling.lost(w.short) * 100))
	local cmp = PW.compare(life, life.gear.weapon)
	check(cmp and not cmp.met and cmp.lost and #cmp.needs > 0, "the Build page shows what is missing and what is lost")
	local res = S.handlers.hwBuildWeapon(player, session, { id = Weapons.gearId(rig.weapon("sword", 2), 1, false) })
	check(res.ok and res.weapon.met and type(res.weapon.change) == "number", string.format("and what another weapon would do for you (%s%% a blow)", tostring(res.weapon and res.weapon.change)))
	check(S.handlers.hwBuildWeapon(player, session, { id = "w_nothing_1" }).ok == false and S.handlers.hwBuildWeapon(player, session, 5).ok == false, "a made-up weapon is refused")
	life.gear.armor = "vault_shell6"
	PW.clear(life)
	local ar = PW.sheet(life).armour
	check(ar and ar.short > 0 and string.find(ar.why or "", "Vitality", 1, true) ~= nil and PW.sheet(life).load.id ~= "light", "heavy S-grade armor asks for Vitality, and weighs (" .. PW.sheet(life).load.name .. ")")
end

print("4. build points")
do
	rig.dress({ class = "fighter", rank = 3, kind = "typical", unspent = true, level = 70 })
	local life = rig.life
	life.money, life.pending, life.battle = 100, nil, nil
	local v = S.handlers.hwBuild(player, session).build
	-- (two a level up to 10 and one after, less one every fifth level past 50: what a level 70 has)
	local ALL = 76
	check(v.points.left == ALL and v.points.spent == 0, "level 70: " .. ALL .. " points", v.points.left)
	local before = PW.unit(life, "attack")
	local r = S.handlers.hwBuildSpend(player, session, { stat = "strength", n = 50 })
	check(r.ok and life.trained and life.trained.strength == 50 and PW.unit(life, "attack") > before * 1.1, "50 into Strength: every blow is a tenth harder or more", r.error)
	check(S.handlers.hwBuildSpend(player, session, { stat = "strength", n = 50 }).build.points.left == ALL - math.min(ALL, A.CAP[3]) and life.trained.strength == math.min(ALL, A.CAP[3]), "a stat takes what is left, up to its cap")
	check(S.handlers.hwBuildSpend(player, session, { stat = "strength", n = 1 }).ok == false, "and then there is nothing left to spend")
	check(S.handlers.hwBuildSpend(player, session, { stat = "greed", n = 1 }).ok == false and S.handlers.hwBuildSpend(player, session, "x").ok == false and S.handlers.hwBuildSpend(player, session, { stat = "luck", n = -5 }).ok == false, "nonsense is refused")
	local need = env.pack.wearables.clash(env.sim, life, "strength", false).stat
	check(need >= 35, "half of each counts in the life's own checks (" .. need .. ")")
	life.money = 0
	check(S.handlers.hwBuildReset(player, session).ok == false, "taking them back costs a little")
	life.money = 100
	r = S.handlers.hwBuildReset(player, session)
	check(r.ok and life.money == 100 - A.RESPEC[3] and r.build.points.left == ALL and life.trained == nil, "and gives every one back (" .. A.RESPEC[3] .. " million won at C-rank)")
	-- (an edited save: more points than the level gives)
	session.profile.Data.hlProg.pts.fighter = { strength = 9999, luck = 0 / 0, evil = 5 }
	PW.sync(session)
	check(life.trained.strength == math.min(ALL, A.CAP[3]) and life.trained.evil == nil, "a tampered record is held to the rules")
	check(A.points(100) == 100 and A.points(1000) == 400 and A.nextPoint(100) == 103, "one a level to 100, then one every three (400 at 1,000)")
end

print("5. builds")
do
	local missing = {}
	local made = {}
	for _, b in A.BUILDS do
		-- a Hunter of B-rank who means it: the two stats, the weapon, the coat
		rig.dress({ class = b.class, rank = 4, kind = "typical", unspent = true, level = 130 })
		local life = rig.life
		for _, k in A.STATS do
			life.stats[k] = 40
		end
		life.stats[b.main] = 125
		life.stats[b.second] = 70
		life.maxHealthBonus = if b.main == "vitality" or b.second == "vitality" then 150 else nil
		session.profile.Data.hlProg.pts = { [P.classKey(b.class)] = { [b.main] = 75, [b.second] = 35 } }
		PW.sync(session)
		local done = false
		for _, w in Weapons.list do
			if not done and w.grade <= 4 and w.class == b.class then
				life.gear.weapon = Weapons.gearId(w.id, 1, false)
				life.buildPick = b.id
				for _, kind in { "gw_nightsilk", "gw_bear_coat", "gw_plate" } do
					life.gear.armor = kind
					PW.clear(life)
					local sh = PW.sheet(life)
					if A.checkBuild(b, sh.ctx) then
						done = true
						made[b.id] = sh
						break
					end
				end
			end
		end
		if not done then
			table.insert(missing, b.name)
		else
			local sh = made[b.id]
			local key, v = next(b.live)
			if sh.build == nil or (sh.live[key] or 0) < v * 0.99 then
				table.insert(missing, b.name .. " (its bonus isn't on: " .. tostring(sh.build and sh.build.name) .. ")")
			end
		end
	end
	check(#missing == 0, #A.BUILDS .. " builds can all be completed at B-rank, and the bonus is on", table.concat(missing, ", "))
	rig.dress({ class = "fighter", rank = 4, kind = "typical" })
	local v = PW.view(session)
	check(#v.builds == 3 and #v.builds[1].rows == 4 and v.builds[1].bonus ~= "", "the page shows the class's three, each condition ticked or not")
end

print("6. jobs, combos, Focus")
do
	local bad = Kit.problems(Abilities.list)
	check(#bad == 0, "every move has a job", table.concat(bad, "; "))
	local holes = {}
	for _, class in Rig.CLASSES do
		for r = 1, 6 do
			rig.dress({ class = class, rank = r, kind = "typical" })
			local ch = player.Character
			local jobs, hurts = {}, 0
			for _, slot in Abilities.SLOTS do
				local ab = Abilities.byId[ch:GetAttribute("AbilityId" .. slot) or ""]
				if ab then
					jobs[Kit.jobOf(ab)] = true
					if (ab.mult or 0) > 0 then
						hurts += 1
					end
				end
			end
			for _, j in { "build", "guard", "finish" } do
				if not jobs[j] then
					table.insert(holes, class .. " " .. Rig.LETTER[r] .. " has nothing to " .. j)
				end
			end
			if not jobs.open and not jobs.control then
				table.insert(holes, class .. " " .. Rig.LETTER[r] .. " can't open")
			end
			if hurts < 2 then
				table.insert(holes, class .. " " .. Rig.LETTER[r] .. " can't fight alone")
			end
		end
	end
	check(#holes == 0, "every class's own bar, at every rank, opens, builds, guards and finishes, and can fight alone", table.concat(holes, "; "))
	-- the combos, on the server
	rig.dress({ class = "mage", rank = 5, kind = "typical" })
	local ch = player.Character
	local send = env.serverLog.onServer
	local bar = {}
	local function cast(slot: string, set: (any) -> ()): (number, boolean)
		for _ = 1, 90 do
			env.tick(1)
		end
		ch:PivotTo(env.roblox.CFrame.new(3000, 4, 3000)) -- (the last cast may have carried them off)
		local m = rig.dummy(5, 8)
		set(m)
		local at = #env.serverLog.all + 1
		send(player, "skill", { slot = slot, aim = { 3000, 4, 2992 } })
		for _ = 1, 24 do
			env.tick(0.25)
		end
		local top, combo = 0, false
		for i = at, #env.serverLog.all do
			local e = env.serverLog.all[i]
			if e.fx == "dmg" and e.kind == "monster" and not e.crit then
				top = math.max(top, e.amount)
			elseif e.fx == "proc" and e.combo then
				combo = true
			end
		end
		return top, combo
	end
	local _ = bar
	local spend = Abilities.byId[ch:GetAttribute("AbilityIdR") or ""]
	if spend and Kit.jobOf(spend) == "spend" then
		ch:SetAttribute("x", nil)
		-- (crits are left out: where every blow of a cast was one, it is cast again)
		local function plainly(set: (any) -> ()): (number, boolean)
			local top, combo = cast("R", set)
			for _ = 1, 5 do
				if top > 0 then
					break
				end
				top, combo = cast("R", set)
			end
			return top, combo
		end
		local plain = plainly(function() end)
		local marked, paid = plainly(function(m)
			m.exposedUntil, m.exposeMult = env.now() + 30, 1.0001
		end)
		check(paid and marked > plain * 1.12, string.format("%s on a marked foe: %d, against %d", spend.name, marked, plain))
	end
	local rows = {}
	for _, c in Kit.COMBOS do
		local hit = { element = c.by.element, job = c.by.job, heavy = c.by.heavy, aerial = c.by.aerial }
		if Kit.payoff({ [c.needs] = true }, hit) ~= c then
			table.insert(rows, c.id)
		end
	end
	check(#rows == 0, #Kit.COMBOS .. " combos, each reached by its own state and move", table.concat(rows, ", "))
	-- Focus from the chain's last blow
	for _ = 1, 20 do
		env.tick(1)
	end
	ch:SetAttribute("Focus", 0)
	rig.dress({ class = "fighter", rank = 4, kind = "typical" })
	ch = player.Character
	rig.dummy(4, 5)
	for _ = 1, 8 do
		send(player, "attack", { aim = { 3000, 4, 2990 } })
		env.tick(0.45)
		env.tick(0.45)
	end
	check((ch:GetAttribute("Focus") or 0) >= 1 and (ch:GetAttribute("FocusMax") or 0) >= 4, "the last blow of a chain gives Focus (" .. tostring(ch:GetAttribute("Focus")) .. " of " .. tostring(ch:GetAttribute("FocusMax")) .. ")")
	-- and it fades when it isn't spent (it used to stay on the screen for good)
	for _ = 1, 20 do
		env.tick(1)
	end
	check((ch:GetAttribute("Focus") or 0) == 0, "unspent Focus fades and leaves the screen (" .. tostring(ch:GetAttribute("Focus")) .. " left after 20 seconds)")
end

print("7. mastery and the road")
do
	local flat, seen = {}, {}
	for _, id in { "mana_bolt", "piercing_arrow", "slam", "blade_flurry", "arc_jump", "shoulder_charge", "arcane_step", "whirlwind", "mend", "mana_shield", "war_cry", "provoke", "arcane_guardian" } do
		local ab = Abilities.byId[id]
		if ab then
			local two, three = P.effective(ab, nil, nil, 2, ab.class), P.effective(ab, nil, nil, 3, ab.class)
			seen[ab.kind] = true
			local moved = false
			for k, v in three do
				if k ~= "mult" and k ~= "rank" and k ~= "mast" and k ~= "twist" and k ~= "cd" and k ~= "heal" and k ~= "guard" and two[k] ~= v then
					moved = true
				end
			end
			if not moved or type(three.twist) ~= "string" then
				table.insert(flat, id)
			end
		end
	end
	check(#flat == 0, "at mastery III a move behaves differently, not only harder", table.concat(flat, ", "))
	check(Milestones.longestGap(100) <= 5 and Milestones.longestGap(300) <= 5 and #Milestones.at(301) > 0 and #Milestones.at(777) > 0, "something real every 5 levels to 300, and at every one past it")
	local x = Milestones.next(57)
	-- (every level to 60 has something since the slower first hour: it was 60 while 56 to 59 were empty)
	check(x and x.level == 58 and #x.text > 5, "and the next thing is always named: level " .. tostring(x and x.level) .. ", " .. tostring(x and x.text))
	-- the server gives it
	rig.dress({ class = "fighter", rank = 3, kind = "typical", level = 24 })
	local life = rig.life
	life.mats = nil
	local st = session.profile.Data.hlProg
	st.xp = P.totalFor(25) - 5
	local n = #env.serverLog.one
	S.HunterLive.progress.grant(player, session, 50, "test")
	local msg = nil
	for i = n + 1, #env.serverLog.one do
		local d = env.serverLog.one[i].data
		if d.prog and d.prog.levelUp then
			msg = d.prog
		end
	end
	local g = Milestones.gift(25)
	check(msg and msg.brought and life.mats and life.mats.crystals == g.crystals and life.mats.cores[3] == 1 and msg.nextUp and msg.nextUp.level == 26, "level 25 brings its crystals and its core, and says what the next one will (26 has something of its own now)", msg and table.concat(msg.brought or {}, "; ") .. " / " .. tostring(msg.nextUp and msg.nextUp.level) .. " / " .. tostring(life.mats and life.mats.crystals) .. " of " .. tostring(g.crystals) .. " / " .. tostring(life.mats and life.mats.cores[3]))
	check(PW.perk(session, "dodge_focus") and not PW.perk(session, "potion"), "perks come at their level and not before")
end

print("8. old saves")
do
	-- what a record from before all this looks like: everything maxed, no points, no build, no letters
	local best = {}
	for _, id in { "keen", "ruin", "swift", "leech", "vigor" } do
		table.insert(best, { id = id, lv = 5 })
	end
	local broke, weaker = {}, {}
	for _, class in Rig.CLASSES do
		for r = 1, 6 do
			for _, stats in { 1, 0.04 } do
				rig.dress({ class = class, rank = r, kind = "best", up = if r == 6 then 3 else 0, stats = stats, unspent = true, weapon = Weapons.gearId(rig.weapon(Rig.FAMILY[class], 6), 5, false, best) })
				local life = rig.life
				session.profile.Data.hlProg.pts = nil
				life.trained, life.buildOn, life.buildPick = nil, nil, nil
				PW.clear(life)
				local where = class .. " " .. Rig.LETTER[r] .. (if stats == 1 then " maxed" else " with no stats")
				local ok, err = pcall(function()
					local v = S.handlers.hwBuild(player, session)
					assert(v.ok and v.build.weapon, "no Build page")
					local hum = player.Character:FindFirstChildOfClass("Humanoid")
					assert(hum.MaxHealth > 50 and hum.MaxHealth == hum.MaxHealth, "no Health")
					local held = PW.unit(life, "attack")
					local id = life.gear.weapon
					life.gear.weapon = nil
					PW.clear(life)
					local fists = PW.unit(life, "attack")
					life.gear.weapon = id
					PW.clear(life)
					assert(held == held and fists == fists, "not a number")
					if held <= fists then
						table.insert(weaker, where)
					end
				end)
				if not ok then
					table.insert(broke, where .. ": " .. tostring(err))
				end
			end
		end
	end
	check(#broke == 0, "maxed and empty Hunters of every class and rank from before load, walk and fight", table.concat(broke, "; "))
	check(#weaker == 0, "and a five-star S-grade weapon in hand, asked for or not, always beats bare hands", table.concat(weaker, ", "))
	-- a record with odd things in it
	local st = P.clean({ xp = 5e9, pts = { fighter = { strength = "lots" }, nobody = { luck = 3 } }, up = { fighter = 9 }, mastery = { cleave = 1e9 } })
	check(st.pts.fighter ~= nil and next(st.pts.fighter) == nil and st.pts.nobody == nil and st.up.fighter == 3, "a record with nonsense in it is cleaned, not refused")
	check(next(P.clean({ xp = 100 }).pts) == nil, "and one from before has no points spent")
	-- something every class can hold, at the lowest stats a Hunter can have
	local locked = {}
	for _, class in Rig.CLASSES do
		local free = 0
		for _, w in Weapons.list do
			if w.class == class then
				local _, needs = Weapons.scaling(w.id, 1)
				if A.short(needs, {}) == 0 then
					free += 1
				end
			end
		end
		if free == 0 then
			table.insert(locked, class)
		end
	end
	check(#locked == 0, "every class has weapons that ask for nothing", table.concat(locked, ", "))
	rig.dress({ class = "mage", rank = 1, kind = "typical", grade = 6, stats = 0.04 })
	local ok = env.sim:equipGear(rig.life, Weapons.gearId(rig.weapon("wand", 6), 1, false))
	local _ = ok
	check(rig.life.gear.weapon ~= nil and PW.sheet(rig.life).weapon.short > 0, "a requirement never stops anyone holding a weapon, it only says what is lost")
end

local loud = {}
for _, w in env.warnings do
	if string.find(w, "power:", 1, true) or string.find(w, "ability", 1, true) or string.find(w, "HunterLive]", 1, true) and not string.find(w, "destroyed", 1, true) then
		table.insert(loud, string.sub(w, 1, 200))
	end
end
check(#loud == 0, "and nothing complained", loud[1])
if env.fails() > 0 then
	print(string.format("\n%d check(s) failed.", env.fails()))
	process.exit(1)
end
print("\nStats that matter, builds that can be finished, moves that know what they're for.")
