--[[
	HOW OFTEN A CLASS'S OWN TRIAL IS WON (Games/BitLeveling/ClassTrials), one try from the first hall,
	played with fixed seeds from the live server's own blows (tests/scaling_rig) and the Gate's own
	numbers. The bar (the owner's): a build that earned the try, in skilled hands, wins about half; a
	typical build one time in ten or twenty, somebody who only mashes (almost) never; three to six
	minutes. It is a model of a player, not a
	player: it says where the numbers sit, not how it feels.
	Run: lune run tests/class_trial_odds            (say "why" for where they fall; "scan" to find
	the trial.dmg a well-built Hunter beats half the time; "fit mage 0.5" to find hp and dmg)
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local why = process.args[1] == "why"
local rig = Rig.new({ cframe = true })
local env = rig.env
local check, L, shared = env.check, env.Loader, env.shared
local Scaling = L.require(shared.Hunter.Scaling)
local Monsters = L.require(shared.Hunter.Monsters)
local Strings = L.require(shared.Hunter.ComboStrings)
local Trials = L.require(shared.Games.BitLeveling.ClassTrials)
local CT = L.require(env.server.HunterLive.ClassTrial)
local TUNE = L.require(env.server.HunterLive.Dungeon).TUNING
-- (THE LAST TENTH, from the SS+ trial on: server/HunterLive/BossRules. No blow takes the keeper past it, it
-- is three marked blows in some five seconds, none over half of a Health bar, and then it stands open)
local TOP = L.require(env.server.HunterLive.BossRules).TUNE
local LAST = { blows = 3, secs = 4.8, most = L.require(env.server.HunterLive.BossMoves).LAST_MOST }
local DB = L.require(env.server.HunterLive.DungeonBuilder)
local PW = env.S.HunterLive.power
local BACK = env.S.HunterLive.buffs.ROLE.backstab - 1 -- (an Assassin's, from behind)

local pack = { hp = 0, dmg = 0, cd = 0 }
do
	local n = 0
	for _, theme in DB.themes do
		for _, k in DB.monstersFor(theme, 6) do
			local d = Monsters.DEFS[k]
			if d.rank == 6 and d.beh ~= "leader" and d.role ~= "elite" then
				pack.hp += d.hp
				pack.dmg += d.dmg
				pack.cd += d.cd
				n += 1
			end
		end
	end
	pack.hp /= n
	pack.dmg /= n
	pack.cd /= n
end
-- (MP and each class's own way as the server counts them: Hunter/ClassWays; the same model as
-- tests/scaling_check's fights. A Monarch's own rule is not in it: it is a little on top)
local Ways = L.require(shared.Hunter.ClassWays)
local MANA = rig.Abilities.MANA
local KEYS = { "G", "R", "E", "T", "Q" }
local BEHIND, FAR = 0.45, 0.75
local function measure(class: string, kind: string, up: number): any
	if kind == "earned" then
		-- (three quarters of everything: a good S-grade weapon, forged and levelled halfway, a full kit)
		rig.dress({ class = class, rank = 6, kind = "best", up = up, stats = 0.75, level = 650, wlevel = 12, weapon = rig.Weapons.gearId(rig.weapon(Rig.FAMILY[class], 6), 3, false, { { id = "keen", lv = 3 }, { id = "ruin", lv = 3 }, { id = "precision", lv = 3 } }) })
	else
		rig.dress({ class = class, rank = 6, kind = kind, up = up })
	end
	-- (a crit or a second beat more or less moves what a cast is worth, and the odds are steep: an earned
	-- build's is the middle of three casts of each move)
	local m = rig.measure()
	if kind == "earned" then
		local b, c = rig.measure(), rig.measure()
		local function middle(x: any, y: any, z: any)
			for k, v in x do
				if type(v) == "number" and type(y[k]) == "number" and type(z[k]) == "number" then
					local l = { v, y[k], z[k] }
					table.sort(l)
					x[k] = l[2]
				elseif type(v) == "table" and type(y[k]) == "table" and type(z[k]) == "table" then
					middle(v, y[k], z[k])
				end
			end
		end
		middle(m, b, c)
	end
	local cs = env.S.HunterLive.combatOf(rig.life)
	m.class = class
	m.taken = PW.taken(rig.life, { cs.tough, env.S.HunterLive.progress.taken(rig.player, rig.session) })
	m.haste, m.critChance, m.critMult = cs.haste, cs.crit, cs.critMult
	m.lead = PW.lead(rig.session, 6)
	m.cd = {}
	for _, s in KEYS do
		m.cd[s] = tonumber(rig.player.Character:GetAttribute("Cooldown" .. s)) or 20
	end
	return m -- (what each move costs, of a full bar, and what it heals: the rig's own m.cost, m.heals, m.dry)
end
-- the hands (tests/scaling_check's own, and `answer`: how many of the blows they avoid are slipped
-- or turned in the window; `reads`: how much of the time they do what the line at the top says)
local EXPERT = { strings = { "LLLH", "HH", "LLH", "LLLH", "LH" }, slip = 0.04, late = 0.04, swing = 0.72, mark = 0.09, melee = 0.02, trash = 0.06, move = 0.9, answer = 0.75, reads = 0.95 }
local SKILLED = { strings = { "LLLH", "LLLL", "LH", "LLLH", "LLLL", "HH" }, slip = 0.15, late = 0.1, swing = 0.62, mark = 0.2, melee = 0.05, trash = 0.13, move = 0.8, answer = 0.5, reads = 0.8 }
local MASHER = { mash = true, slip = 0, late = 0, swing = 0.62, mark = 0.3, melee = 0.07, trash = 0.2, move = 0.6, answer = 0.05, reads = 0 }
-- (nobody plays the same twice: a try is played somewhere between the two)
local function day(R: () -> number): any
	local k, h = R(), table.clone(SKILLED)
	for key, v in SKILLED do
		if type(v) == "number" then
			h[key] = v + (EXPERT[key] - v) * k
		end
	end
	return h
end
local SELF = { fighter = 1.05, mage = 1.1, assassin = 1.1, tanker = 1.3, ranger = 1.05, healer = 1.1 }
local NEAR = { fighter = 1, assassin = 1, tanker = 1, mage = 0.5, ranger = 0.4, healer = 0.6 }
local POTIONS = 2
local worst = 0
local function rng(seed: number): () -> number
	local s = seed * 7919 % 2147483647 + 1
	return function(): number
		s = s * 48271 % 2147483647
		return s / 2147483647
	end
end

-- (the difficulty it is tried on: the S+ trial opens on Medium, the two after it need Hard)
local LEVELS = L.require(shared.Games.BitLeveling.Spec).difficulties
local FOE: any = {}
local function onLevel(id: string)
	FOE = (LEVELS[id] or {}).foe or {}
end
local function opensOn(tier: number): string
	return if tier <= (LEVELS.normal.upgrades or 1) then "normal" else "crisis"
end
local function try(class: string, tier: number, m: any, hands: any, seed: number, log: any?): (boolean, number, number)
	local def = Trials[class][tier]
	local R = rng(seed)
	for _ = 1, 5 do
		R()
	end
	if hands == "day" then
		hands = day(R)
	end
	local lead = def.trial.lead -- (whoever walks in)
	local php, pdmg = Scaling.setFor(lead)
	local HP = TUNE.CURVE_HP[6] * php * def.trial.hp * (FOE.hp or 1)
	local DMG = TUNE.CURVE_DMG[6] * pdmg * def.trial.dmg * (FOE.dmg or 1)
	local full = m.health * SELF[class]
	local u = { mp = 1, hp = full, potions = POTIONS, sick = 0, blowAt = 0, castAt = -9, cd = { Q = 0, E = 1, R = 2, T = 5, G = 8 } }
	local t = 0
	local way, V = { n = 0 } :: any, Ways.of[class].v
	local function earn(share: number, ofString: boolean?)
		u.mp = math.min(1, u.mp + Ways.earned(share, m.faster or 0, ofString and u.mp < Ways.LOW))
	end
	-- (a Fighter's Fury: how much of it, and one more)
	local function fury(): number
		return if class == "fighter" and (way.furyTo or 0) > t then way.fury or 0 else 0
	end
	local function rouse()
		if class == "fighter" then
			way.fury, way.furyTo = math.min(V.furyMost, fury() + 1), t + V.furyFor
		end
	end
	-- (a Mage's ward stands before their Health)
	local function hurt(n: number)
		local w = if (way.wardTo or 0) > t then math.min(n, way.ward or 0) else 0
		way.ward = (way.ward or 0) - w
		n -= w
		-- (a Fighter's Fury takes its share last, as the server does it)
		n *= 1 - fury() * Ways.of.fighter.v.furyGuard
		if n > 0 then
			rouse()
		end
		u.hp -= n
	end
	local st, seen, si, sk, clicks = Strings.new(), {}, 1, 0, 0
	local cap = Scaling.oneBlow(6)
	local unit = m.blow / 1.3
	local dashAt = 0
	local bite = 1
	local function foe(kind: string?, hp: number, cd: number?): any
		local d = kind and Monsters.DEFS[kind]
		return { hp = (if d then d.hp else pack.hp) * HP * hp, dmg = (if d then d.dmg else pack.dmg) * DMG * bite, cd = if d then d.cd else pack.cd, at = t + 1 + R() * 2, mark = t + 5 + R() * 3, at0 = t, open = 0, big = d ~= nil }
	end
	for i, s in def.stages do
		local foes: { any } = {}
		bite = s.dmg or 1
		local turn, held, kills, last, sent, sentAt, gapAt = 0, 0, 0, t, 0, 0, nil :: number?
		local marked: any, markT, thing, mendT = nil, 0, if s.goal == "tend" then 62 else 100, 0
		local boss: any = nil
		local rule: string? = nil
		local phase, phaseAt, step, handDown = 1, t, 1, nil :: number?
		local hand: any = nil
		local start = t
		local hp0, po0 = u.hp, u.potions
		if i == #def.stages then
			boss = foe(nil, 1.6 * Scaling.setFor(lead, "boss") / php * Scaling.BOSS.hp[6] * Scaling.BOSS.story)
			boss.most = boss.hp
			boss.dmg *= 1.3 * Scaling.BOSS.dmg[6]
			boss.boss = true
			foes = { boss }
			rule = def.keeper[1].rule
		end
		while true do
			t += 0.1
			u.mp = math.min(1, u.mp + 0.1 * MANA.regen * (1 + (m.faster or 0)) * (if t - u.castAt > Ways.CAST_CALM then 1 else Ways.CAST_REGEN))
			if t - start > 700 then
				return false, i, t
			end
			-- what the hall asks
			for k = #foes, 1, -1 do
				if foes[k].hp <= 0 then
					local f = table.remove(foes, k)
					earn(if f.big then Ways.EARN.elite else Ways.EARN.kill)
					if s.goal == "chain" then
						kills = if t - last > s.gap then 1 else kills + 1
						last = t
					elseif s.goal == "seals" then
						-- (walked into the ring first, by hands that mean to)
						kills += if R() < 0.3 + 0.5 * hands.reads then 1 else 0
					elseif s.goal == "marks" then
						if f == marked then
							kills += 1
							marked = nil
						else
							kills = math.max(0, kills - 1)
						end
					end
					if f == hand then
						handDown = t
						if boss then
							boss.open = t + 12
						end
					end
				end
			end
			if boss then
				if boss.hp <= 0 then
					break
				end
				local want = math.min(#def.keeper, 1 + math.floor((1 - boss.hp / boss.most) * #def.keeper))
				if want > phase then
					boss.dmg *= Scaling.BOSS.phases ^ ((want - phase) / math.max(1, #def.keeper - 1))
					phase, phaseAt, step = want, t, 1
					if hand then
						hand.hp = 0
					end
				end
				if tier >= 2 and not boss.endAt and boss.hp <= boss.most * TOP.LAST then
					boss.endAt = t + TOP.GATHER + LAST.secs
					boss.mark, boss.at = boss.endAt + TOP.PAUSE + 1, boss.endAt + TOP.PAUSE
				elseif boss.endAt and not boss.ended and t >= boss.endAt then
					boss.ended = true
					boss.open = math.max(boss.open, t + TOP.PAUSE)
					for _ = 1, LAST.blows do
						-- (warned of for longer than any other mark of its)
						if R() < hands.mark * 0.7 then
							hurt(math.min(boss.dmg * 1.4 * m.taken, full * LAST.most))
						end
					end
				end
				if not boss.mad and (t - start > Scaling.BOSS.enrage[6] or boss.hp < boss.most * TUNE.ENRAGE.at) then
					boss.mad = true
					boss.dmg *= TUNE.ENRAGE.dmg
				end
				local p = def.keeper[phase]
				if p.rule == "mix" then
					if t - phaseAt > (p.every or 12) then
						phaseAt = t
						step += 1
						boss.open = 0
					end
					rule = p.rules[(step - 1) % #p.rules + 1]
				else
					rule = p.rule
				end
				if rule == "hand" and (not hand or (handDown and t - (handDown :: number) > 12)) then
					hand = foe("minotaur_champion", 2.2)
					handDown = nil
					table.insert(foes, hand)
				end
			elseif s.goal == "duel" then
				if #foes == 0 then
					if turn >= #s.foes then
						break
					end
					gapAt = gapAt or t + 1.6
					if t >= (gapAt :: number) then
						gapAt = nil
						turn += 1
						rule = if s.rule == "mix" then s.rules[(turn - 1) % #s.rules + 1] else s.rule
						for _ = 1, s.foes[turn] do
							table.insert(foes, foe(s.kind, s.hp))
						end
					end
				end
			else
				if s.goal == "marks" then
					if marked and t > markT then
						marked = nil
					end
					if not marked and #foes > 0 then
						marked, markT = foes[1 + math.floor(R() * #foes * 0.999)], t + s.gap
					end
					if kills >= s.count then
						break
					end
				elseif s.goal == "seals" then
					if kills >= s.count then
						break
					end
				elseif s.goal == "lamps" then
					-- (a lamp: the walk there and the wait; the light finds you now and then)
					held += 0.1
					if held >= 5.5 / hands.move then
						held = 0
						if R() < 0.12 + (1 - hands.reads) * 0.8 then
							kills = math.max(0, kills - 1)
							for _ = 1, 2 do
								table.insert(foes, foe(nil, s.hp or 1))
							end
						else
							kills += 1
						end
					end
					if kills >= s.count then
						break
					end
				elseif s.goal == "guard" or s.goal == "tend" then
					-- (they go for the thing until they're called off: a hit, or a taunt)
					local loose = 0
					for _, f in foes do
						if t > (f.on or 0) then
							if R() < 0.1 / 1.6 * (0.35 + hands.reads) * (if class == "tanker" then 2 else 1) then
								f.on = t + 3.5
							elseif t > f.at0 + 3 then
								loose += 1
							end
						end
					end
					if s.goal == "guard" then
						thing -= loose * s.bite * 0.1 / 1.5
					else
						thing -= (s.drain + loose * s.bite / s.count / 1.5) * 0.1
						if t >= mendT and thing < 75 and R() < 0.05 + hands.reads * 0.2 then
							mendT = t + 4.5
							thing = math.min(100, thing + 22)
						end
					end
					held += 0.1
					if thing <= 0 then
						thing, held, foes = if s.goal == "tend" then 62 else 100, 0, {}
						sentAt = t + 3
					end
					if held >= s.time then
						break
					end
				elseif s.goal == "hold" then
					-- (knocked or driven out of it now and then: hands.trash of the time)
					held = math.max(0, held + (if R() > hands.trash * 1.5 then 0.1 else -0.15))
					if held >= s.time then
						break
					end
				else
					if kills > 0 and t - last > s.gap then
						kills = 0
					end
					if kills >= s.count then
						break
					end
				end
				if #foes < s.alive and t >= sentAt then
					sentAt = t + 0.9
					sent += 1
					table.insert(foes, foe(nil, s.hp or 1))
				end
			end
			-- the Hunter
			local aim = if hand and hand.hp > 0 then hand elseif marked and marked.hp > 0 and R() < hands.reads then marked else foes[1]
			if aim then
				local r = if aim == hand then nil else rule
				local reads = hands.reads
				if r == "turn" then
					aim.open = if R() < reads then t + 0.1 else 0
				end
				local letGo: () -> ()
				local function land(amount: number, all: boolean?)
					for k, f in foes do
						if f == aim or (all and k <= 3) then
							local rr = if f == hand then nil else rule
							local shut = rr and rr ~= "none" and t > f.open
							f.hp -= amount * (if shut then CT.SHUT else 1)
							if f.boss and tier >= 2 and not f.ended then
								f.hp = math.max(f.hp, f.most * (if f.endAt then TOP.HELD else TOP.LAST - 0.001))
							end
							f.on, f.hitT = t + 3.5, t
						end
					end
				end
				function letGo()
					local g = way.g or 0
					if g >= V.start then
						land(unit * 1.3 * V.big * g, true)
						way.g = 0
						u.hp = math.min(full, u.hp + full * V.mend * g)
					end
				end
				if r == "dash" and t > aim.open and t >= dashAt and R() < 0.06 * (reads + 0.1) then
					dashAt = t + 2.2
					aim.open = t + CT.OPEN
				end
				if t > aim.open and r then
					-- (the ways in that are a place to stand, a wait, or a gift: how often good hands have it)
					local found = false
					if r == "far" or r == "seal" then
						found = R() < 0.045 * reads + 0.004
					elseif r == "back" then
						found = R() < 0.055 * reads + 0.006
					elseif r == "still" then
						found = R() < 0.065 * reads + 0.004
					elseif r == "quiet" then
						found = t - (aim.hitT or 0) >= 2
					elseif r == "gift" and t >= (u.gift or 0) and R() < 0.3 * reads + 0.02 then
						u.gift = t + 6.5
						u.hp = math.min(full, u.hp + full * 0.05)
						found = true
					end
					if found then
						aim.open = t + CT.OPEN
					end
				end
				-- (waiting for its swing, or for it to forget: they don't throw much at a shut guard)
				local eager = if (r == "answer" or r == "block") and t > aim.open and not hands.mash then 0.5 elseif r == "quiet" and t > aim.open and R() < reads then 0 else 1
				if t >= u.blowAt then
					if R() < hands.swing * eager then
						local input, how = "L", {}
						if hands.mash then
							clicks += 1
							how.flail = clicks > 3
						else
							sk += 1
							if sk > #hands.strings[si] then
								si, sk = si % #hands.strings + 1, 1
							end
							if sk > 1 and R() < hands.slip then
								Strings.reset(st)
								sk = 1
							end
							input = string.sub(hands.strings[si], sk, sk)
							if r == "heavy" and t > aim.open and R() < reads then
								input = "H"
							end
						end
						local at = math.max(math.max(u.blowAt, t - 0.1), Strings.readyAt(st, m.family, input, m.haste, m.weapon, how))
						local flow = Strings.flow(st, at)
						local mv = Strings.next(st, m.family, input, at, m.haste, m.weapon, how)
						if mv.fin then
							Strings.varied(st, mv.path, at + mv.last)
						end
						if (r == "string" and mv.fin and #mv.path >= 3) or (r == "heavy" and (input == "H" or (mv.fin and not mv.light))) then
							aim.open = math.max(aim.open, t + CT.OPEN)
						end
						local edge, sure, ender = 0, m.critChance, mv.fin and not hands.mash
						if class == "assassin" and R() < BEHIND * (if hands.mash then 0.4 else 1) then
							edge += BACK
							sure += 0.1 + (if (way.rush or 0) > t then V.crit else 0)
							earn(V.behindMp)
							u.hp = math.min(full, u.hp + full * V.keep)
							if (way.rush or 0) > t then
								way.n += 1
								if way.n % V.shadowEvery == 0 then
									land(unit * 1.3 * V.shadow)
								end
							end
						elseif class == "ranger" and R() < FAR then
							way.n += 1
							edge += 0.15 + (if way.n % V.every == 0 then V.edge else 0) + (if (way.open or 0) > t then V.open else 0)
							if way.n % V.every == 0 then
								earn(V.mp)
								u.hp = math.min(full, u.hp + full * V.keep)
								way.open = t + V.openFor
							end
						elseif class == "fighter" and ender then
							rouse()
							if (way.ender or 0) > t then
								edge += V.ender
								way.ender = 0
							end
							way.follow = t + V.window
						elseif class == "mage" then
							earn(V.blowMp)
							u.hp = math.min(full, u.hp + full * V.drink)
						elseif class == "healer" and ender then
							way.n = math.min(V.marks4, way.n + (if mv.light then 1 else 2))
						end
						if ender then
							earn((if mv.light then Ways.EARN.ender else Ways.EARN.heavy) * (if class == "fighter" then V.enderMp else 1), true)
							if class == "tanker" and not mv.light then
								letGo()
							end
						end
						if class == "fighter" then
							edge += fury() * V.fury
						end
						land(unit * mv.mult / m.tempo * (1 + Strings.FLOW.each * flow * 0.75) * (1 + Scaling.soft(edge, 0.5, 0.7)) * (if R() < sure then m.critMult else 1), #foes > 1 and r == nil)
						u.blowAt = math.max(at + mv.wait, at + mv.last + (hands.late or 0.1))
					else
						u.blowAt = t + 0.55
						Strings.reset(st)
						sk, clicks = 99, 0
					end
				end
				for _, k in KEYS do
					if t < u.cd[k] or R() >= 0.15 or (rule and rule ~= "cast" and t > aim.open and R() < hands.reads) then
						continue
					end
					local cost, more, hollow = m.cost[k] or 0.2, 0, 1
					-- (measured on someone at 2% Health, where a Healer's do half as much again)
					local heal = ((m.heals or {})[k] or 0) / (if class == "healer" then 1 + V.more else 1)
					if class == "fighter" and (way.follow or 0) > t then
						cost *= 1 - V.cheaper
						more += V.moment
					elseif class == "mage" then
						more += way.n * V.each
						if way.n >= V.most and (k == "R" or k == "G") then
							cost *= 1 - V.cheaper
						end
					end
					-- (someone who plays: keeps the bar for an ultimate that is nearly back, waits for a
					-- string's end to follow up, and heals when it is needed or when it will burst)
					if not hands.mash and ((k ~= "G" and k ~= "Q" and u.cd.G - t < 6 and u.mp - cost < (m.cost.G or 0) * 0.8)
						or (class == "fighter" and (way.follow or 0) <= t and R() < 0.8)
						or (heal > 0.02 and (m[k] or 0) <= (m.dry[k] or 0) * 1.05 and u.hp > full * 0.7 and way.n < 3)
						or ((m[k] or 0) <= 0 and heal <= 0)) then
						continue
					end
					if u.mp < cost or (k == "Q" and Ways.hollow(u.mp, 1, cost)) then
						if k ~= "Q" then
							continue
						end
						cost, hollow = 0, Ways.HOLLOW
					end
					u.cd[k] = t + m.cd[k]
					if R() < hands.move then
						u.mp -= cost
						u.castAt = t
						if r == "cast" then
							aim.open = t + CT.OPEN
						end
						local dmg = m[k] or 0
						if heal > 0.02 then
							if (way.wearyAt or 0) < t then
								way.weary = 0
							end
							local got = heal * (1 - math.min(V.wearyMost, (way.weary or 0) * V.weary)) * V.own
							way.weary, way.wearyAt = (way.weary or 0) + 1, t + V.wearyFor
							local need = math.min(got, 1 - u.hp / full) / heal
							u.hp = math.min(full, u.hp + full * got * hollow * (if u.hp < full * V.low then 1 + V.more else 1))
							dmg = (m.dry[k] or 0) + (dmg - (m.dry[k] or 0)) * (1 - need)
							if way.n > 0 then
								land(unit * 1.3 * V.burst * way.n)
								earn(V.burstMp * way.n)
								way.n = 0
							end
						end
						local edge = 0
						if class == "assassin" and R() < BEHIND then
							edge += BACK + (if (way.rush or 0) > t then Ways.of.assassin.more.behindMove else 0)
						elseif class == "ranger" and R() < FAR then
							edge += 0.15 + (if R() < 1 / V.every then V.edge else 0)
						elseif class == "fighter" then
							edge += fury() * V.fury
						end
						land(dmg * hollow * (1 + Scaling.soft(more, 0.4, 0.4)) * (1 + Scaling.soft(edge, 0.5, 0.7)) * (if #foes > 1 and not boss then 0.6 else 1), marked == nil)
						if class == "fighter" then
							way.ender = t + V.enderFor
							if (way.follow or 0) > t then
								way.n += 1
								way.follow = 0
								u.hp = math.min(full, u.hp + full * V.keep)
								if way.n % V.echoEvery == 0 then
									land(dmg * hollow * V.echo)
								end
							end
						elseif class == "assassin" and k == "E" then
							way.rush = t + V.last
						elseif class == "mage" then
							if way.n >= V.most and (k == "R" or k == "G") then
								land(dmg * V.echo)
								way.n = 1
								way.ward, way.wardTo = full * V.keep, t + V.keepFor
							else
								way.n = if way.was == k then 1 else math.min(V.most, way.n + 1)
							end
							way.was = k
							if R() < 0.6 then
								earn(cost * V.back)
							end
						elseif class == "tanker" and k == "R" then
							letGo()
						end
					end
				end
			end
			-- them (bigHit: the worst single blow, of their Health)
			for _, f in foes do
				if t >= f.at then
					f.at = t + (if f.boss then 1.3 else f.cd * 0.8 + 0.3)
					local odds = if f.boss then hands.melee else hands.trash * (if f.big then 0.8 else 1)
					if R() < odds * NEAR[class] then
						hurt(math.min(f.dmg * m.taken, full * cap))
						if class == "tanker" then
							way.g = math.min(1, (way.g or 0) + Ways.grudge(math.min(f.dmg * m.taken / full, cap)) * V.own)
						end
					elseif class == "tanker" and not hands.mash and rule ~= "block" and R() < 0.35 then
						-- (a Tanker meets it with their guard, and turns some of it)
						local parry = R() < 0.25
						way.g = math.min(1, (way.g or 0) + (if parry then 0.34 else Ways.grudge(f.dmg * 0.78 * 0.6 / m.health)))
						earn(if parry then Ways.EARN.parry + V.parryMp else V.blockMp)
						if not parry then
							hurt(math.min(f.dmg * m.taken * (if class == "tanker" then 0.22 else 0.3), full * cap)) -- (what comes through a guard)
						end
					elseif rule == "answer" and R() < hands.answer * (if f.boss then 0.35 else 0.8) then
						f.open = t + CT.OPEN
					elseif rule == "block" and R() < hands.reads * (if f.boss then 0.5 else 0.85) then
						-- (taken on a guard: a part of it comes through)
						f.open = t + CT.OPEN
						hurt(math.min(f.dmg * m.taken * (if class == "tanker" then 0.22 else 0.3), full * cap))
					end
				end
				if f.big or f.boss then
					if t >= f.mark then
						f.mark = t + (if f.boss then math.max(3.2, 7 - phase * 1.2) + R() * 1.5 else 6 + R() * 3)
						if R() < hands.mark then
							hurt(math.min(f.dmg * 1.35 * m.taken, full * cap))
							worst = math.max(worst, math.min(f.dmg * 1.35 * m.taken, full * cap) / full)
						elseif not hands.mash and R() < 0.33 then
							earn(Ways.EARN.dodge)
							if class == "assassin" then
								way.rush = t + V.last
								u.hp = math.min(full, u.hp + full * V.slip)
							end
						end
					end
				end
			end
			if u.hp <= 0 then
				-- (a Healer won't have it, once in a while; then a potion left in the pack, once: Dungeon.lethal)
				if class == "healer" and (way.saveAt or 0) <= t then
					way.saveAt = t + V.saveOwn
					u.hp = full * V.save
				elseif u.potions > 0 and not way.potion then
					way.potion = true
					u.potions -= 1
					u.sick = t + 7
					u.hp = full * 0.18
				else
					return false, i, t
				end
			end
			if u.hp < full * 0.35 and u.potions > 0 and t > u.sick then
				u.potions -= 1
				u.sick = t + 6
				u.hp = math.min(full, u.hp + full * 0.45)
				earn(Ways.EARN.potion)
			end
		end
		if log then
			local e = log[i] or { t = 0, hp = 0, n = 0 }
			log[i] = e
			e.t += t - start
			e.hp += (hp0 - u.hp) / full + (po0 - u.potions) * 0.45
			e.n += 1
		end
		u.hp = math.min(full, u.hp + full * 0.18)
	end
	return true, #def.stages, t
end
local N = 60
local function many(class: string, tier: number, m: any, hands: any): (number, number, string)
	local won, time, fell, log = 0, 0, {}, {}
	for i = 1, N do
		local ok, at, t = try(class, tier, m, hands, i * 37 + tier, log)
		if ok then
			won += 1
			time += t
		else
			fell[at] = (fell[at] or 0) + 1
		end
	end
	local out = {}
	for i = 1, #Trials[class][tier].stages do
		local e = log[i]
		table.insert(out, string.format("%d (%s)", fell[i] or 0, if e then string.format("%.0fs, %.0f%% of their Health", e.t / e.n, e.hp / e.n * 100) else "-"))
	end
	return won / N, if won > 0 then time / won / 60 else 0, table.concat(out, "/")
end
local ONLY = process.args[2]
print("one try from the first hall, many times over")
for _, class in Rig.CLASSES do
	if Trials[class] and (not ONLY or ONLY == class) then
		for tier = 1, 3 do
			onLevel(opensOn(tier))
			local best, typical, top = measure(class, "earned", tier - 1), measure(class, "typical", tier - 1), measure(class, "best", tier - 1)
			local tp = many(class, tier, top, "day")
			if process.args[1] == "fit" then
				-- (both at once: their Health for how long it takes, their blows for a well-built Hunter's half)
				local T = Trials[class][tier].trial
				-- (a third word: so many minutes more or less than that)
				local minutes = ({ 3.9, 4.3, 4.8 })[tier] + (tonumber(process.args[3]) or 0)
				T.most = math.floor(best.lead * 10 + 0.5) / 10 -- (a better build than it asks for is simply stronger than it)
				local was = string.format("%.2f, %.2f, %.2f", T.hp, T.dmg, T.lead)
				local function half()
					local lo, hi = 0.6, 9
					for _ = 1, 8 do
						T.dmg = (lo + hi) / 2
						if many(class, tier, best, "day") > 0.5 then
							lo = T.dmg
						else
							hi = T.dmg
						end
					end
				end
				for round = 1, 2 do
					for _ = 1, if round == 1 then 3 else 2 do
						half()
						local at, mins = many(class, tier, best, "day")
						-- (never won at all says nothing about how long it takes: shorter, and again)
						T.hp = if at < 0.15 then T.hp * 0.6 else math.clamp(T.hp * (minutes / math.max(1, mins)) ^ 1.2, 0.2, 9)
					end
					half()
				end
				half()
				T.hp, T.dmg = math.floor(T.hp * 100 + 0.5) / 100, math.floor(T.dmg * 100 + 0.5) / 100
				N = 240
				local at, mins, fell = many(class, tier, best, "day")
				local typ, tmins = many(class, tier, typical, "day")
				print(string.format("%s %d: hp = %.2f, dmg = %.2f, lead = %.2f, most = %.1f (was %s): earned %.0f%% in %.1f minutes, typical %.0f%% in %.1f, mashing %.0f%%, the best hands %.0f%%, the lesser %.0f%%, a perfect build %.0f%% (leads %.1f, %.1f, %.1f)", class, tier, T.hp, T.dmg, T.lead, T.most, was, at * 100, mins, typ * 100, tmins, many(class, tier, best, MASHER) * 100, many(class, tier, best, EXPERT) * 100, many(class, tier, best, SKILLED) * 100, many(class, tier, top, "day") * 100, best.lead, typical.lead, top.lead))
				print("        fell in hall " .. fell)
				N = 60
				continue
			end
			if process.args[1] == "scan" then
				-- (the size of their blows that a well-built Hunter beats half the time, at a few sizes of
				-- their Health: a trial is five or six minutes, and a typical build loses it)
				local T = Trials[class][tier].trial
				local own, hp = T.dmg, T.hp
				for _, k in { 1.2, 1, 0.8, 0.65, 0.5, 0.38 } do
					T.hp = math.floor(hp * k * 100 + 0.5) / 100
					local lo, hi = 0.6, 9
					for _ = 1, 8 do
						T.dmg = (lo + hi) / 2
						if many(class, tier, best, "day") > 0.5 then
							lo = T.dmg
						else
							hi = T.dmg
						end
					end
					T.dmg = math.floor((lo + hi) / 2 * 100 + 0.5) / 100
					N = 120
					local at, mins, fell = many(class, tier, best, "day")
					print(string.format("%s %d: hp %.2f, dmg %.2f (now %.2f, %.2f): earned %.0f%% in %.1f minutes, typical %.0f%%, mashing %.0f%%, the best hands %.0f%%, the lesser %.0f%%", class, tier, T.hp, T.dmg, hp, own, at * 100, mins, many(class, tier, typical, "day") * 100, many(class, tier, best, MASHER) * 100, many(class, tier, best, EXPERT) * 100, many(class, tier, best, SKILLED) * 100))
					N = 60
					if k == 1 then
						print(string.format("        a full bar's share: Q %.0f%%, E %.0f%%, R %.0f%%, T %.0f%%, G %.0f%%; fell in hall %s", (best.cost.Q or 0) * 100, (best.cost.E or 0) * 100, (best.cost.R or 0) * 100, (best.cost.T or 0) * 100, (best.cost.G or 0) * 100, fell))
					end
				end
				T.dmg, T.hp = own, hp
				continue
			end
			N = 120
			local a, mins, fell = many(class, tier, best, "day")
			local e = many(class, tier, best, EXPERT)
			local sk = many(class, tier, best, SKILLED)
			local ty = many(class, tier, typical, "day")
			local ma = many(class, tier, best, MASHER)
			local harder = 1
			if opensOn(tier) == "normal" then
				onLevel("crisis")
				harder = many(class, tier, best, "day")
				onLevel("normal")
				check(harder < a, string.format("%s %d: on Hard it is harder (%.0f%% of an earned build's tries)", class, tier, harder * 100))
			end
			-- (the live blows are measured anew each run, and a trial's odds are steep: a tenth either way is that)
			check(a >= 0.35 and a <= 0.65 and mins >= 3 and mins <= 6, string.format("%s %d on %s: earned and skilled %.0f%% (%.1f minutes)", class, tier, LEVELS[opensOn(tier)].name, a * 100, mins))
			check(ty <= 0.15 and ma <= 0.03, string.format("%s %d: a typical build %.0f%%, mashing with the best one %.0f%%", class, tier, ty * 100, ma * 100))
			print(string.format("        the best hands %.0f%%, the lesser %.0f%%, a perfect build %.0f%% (ahead of a typical Hunter x%.1f; a typical build x%.1f, a perfect one x%.1f)%s", e * 100, sk * 100, tp * 100, best.lead, typical.lead, top.lead, if why then string.format("; worst blow %.0f%%", worst * 100) .. "; fell in hall " .. fell else ""))
		end
	end
end
if env.fails() > 0 then
	print(string.format("class_trial_odds: %d FAILED", env.fails()))
	process.exit(1)
end
print("class_trial_odds: all ok")
