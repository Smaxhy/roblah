--[[
	MANA CRYSTALS AS MATERIALS (Games/BitLeveling/Crafting, server/HunterEstate, the Forge's CRAFT
	tab), on the real server with the walked city up.
		lune run tests/crafting_check
	  1. the data: grades and kinds; every recipe's inputs can be got (crystals drop, parts are
	     craftable from crystals alone, gear and scrolls exist); every scroll has a recipe
	  2. every recipe is really crafted from exactly what it says, and takes exactly that
	  3. what's missing is said in plain words, with where to get it
	  4. refining low grades up (and a refinery's better rate)
	  5. the benches: a forge, the Association's bench, a workshop of your own, a research lab
	  6. scrolls: mend, a ward and an unread escape scroll against a fatal wound, a weapon
	     enchant that counts down by Gates, the travelling smith, the hidden room
	  7. scrolls that teach respect class (Hunter/SkillFilter): a Mage can't read a Fighter's
	  8. a year's crafts are capped; a workshop adds slots; Gates give all six kinds
	  9. it all saves
]]
local serde = require("@lune/serde")
local Rig = require("./work_rig")

local finished = false
Rig.run("crafting_check", { hunters = { { "Hana", 501, 3, "fighter" }, { "Jun", 502, 2, "mage" } } }, function(t)
	local check, S, sim, h = t.check, t.S, t.sim, t.h
	local hana, jun = t.who[1], t.who[2]
	for _, w in t.who do
		local raw = w.call
		w.call = function(...)
			t.wait(0.35)
			return raw(...)
		end
	end
	local Estate = sim.pack.estate
	check(Estate ~= nil, "the estate is installed")
	if not Estate then
		return
	end
	local C, Assets = Estate.Crafting, Estate.Assets
	local Forge = h.require(h.sharedRoot.Hunter.Forge)
	local ALL = { at = { forge = true, assoc = true }, fx = Assets.fx({}) }
	local function fresh(class: string?, seed: number?): any
		local l = sim:newLife({ seed = seed or 900, difficulty = "normal" })
		l.age, l.form = 26, "hunter_s"
		l.flags.awakened, l.flags.licensed = true, true
		if class then
			l.flags["class_" .. class] = true
		end
		l.pending, l.queue, l.scheduled = nil, {}, {}
		l.money = 0
		l.stash, l.gear = {}, {}
		return l
	end
	-- give a life exactly what a recipe needs
	local function stock(l: any, r: any)
		for _, c in r.needs.crystals or {} do
			C.gain(l, if c[1] == "any" then "stone" else c[1], c[2], c[3])
		end
		for id, n in r.needs.parts or {} do
			C.addPart(l, id, n)
		end
		if r.needs.cores then
			Forge.gain(l, 0, r.needs.cores[1], r.needs.cores[2])
		end
		l.money += r.needs.money or 0
	end

	print("1. the data")
	do
		check(#C.KINDS == 6 and #C.LETTERS == 6, "crystals have six grades (E to S) and six kinds")
		local makes = {}
		for _, r in C.RECIPES do
			if r.gives.part then
				makes[r.gives.part[1]] = r
			end
		end
		local bad = {}
		local scrollMade = {}
		for _, r in C.RECIPES do
			for _, c in r.needs.crystals or {} do
				if not (c[1] == "any" or C.KIND[c[1]]) or c[2] < 1 or c[2] > 6 or c[3] < 1 then
					table.insert(bad, r.id .. ": crystals")
				end
			end
			for id in r.needs.parts or {} do
				local maker = makes[id]
				if not maker and C.PARTS[id] and C.PARTS[id].from then
					continue -- (it says where it comes from instead: an island arc)
				end
				if not maker then
					table.insert(bad, r.id .. ": no recipe makes " .. id)
				else
					-- a part is made from crystals (and at most parts that are themselves from crystals)
					for sub in maker.needs.parts or {} do
						if not makes[sub] or next(makes[sub].needs.parts or {}) ~= nil then
							table.insert(bad, r.id .. ": part chain too deep at " .. sub)
						end
					end
				end
			end
			if r.gives.gear and not sim.pack.gear[r.gives.gear] then
				table.insert(bad, r.id .. ": no such gear " .. r.gives.gear)
			end
			if r.gives.scroll then
				scrollMade[r.gives.scroll] = true
				if not C.SCROLLS[r.gives.scroll] then
					table.insert(bad, r.id .. ": no such scroll")
				end
			end
			if r.gives.weapon then
				for _, cls in C.CLASSES do
					local id = C.weaponFor(fresh(cls), r.gives.weapon)
					if not (id and sim.pack.gear[id]) then
						table.insert(bad, r.id .. ": no weapon for " .. cls)
					end
				end
			end
		end
		check(#bad == 0, string.format("all %d recipes ask only for things a Hunter can get", #C.RECIPES), table.concat(bad, "; "))
		local orphans = {}
		for id in C.SCROLLS do
			if not scrollMade[id] then
				table.insert(orphans, id)
			end
		end
		check(#orphans == 0, "every scroll has a recipe", table.concat(orphans, ", "))
		local kinds = { magic = 0, weapon = 0, dungeon = 0, consumable = 0 }
		for _, sc in C.SCROLLS do
			kinds[sc.kind] += 1
		end
		check(kinds.consumable >= 3, "consumables too: a ration, a tonic, incense")
		check(kinds.magic >= 3 and kinds.weapon >= 3 and kinds.dungeon >= 4, "magic scrolls, weapon scrolls and dungeon scrolls (escape, open map, travelling smith, hidden room)")
		local cats = {}
		for _, r in C.RECIPES do
			cats[r.cat] = (cats[r.cat] or 0) + 1
		end
		check((cats.part or 0) >= 5 and (cats.weapon or 0) >= 6 and (cats.armor or 0) >= 4 and (cats.charm or 0) >= 3 and (cats.scroll or 0) >= 10, "parts, weapons of every grade, armour, accessories and scrolls")
	end

	print("2. every recipe, crafted")
	do
		local failed = {}
		for _, r in C.RECIPES do
			local l = fresh(r.class or "fighter", 900 + r.order)
			stock(l, r)
			local ctx = { at = { forge = true, assoc = true }, fx = Assets.fx({}) }
			ctx.fx.lab = r.lab or 0
			local text, why = C.craft(sim, l, r.id, ctx)
			local got = false
			if r.gives.part then
				got = C.part(l, r.gives.part[1]) == r.gives.part[2] + ((r.needs.parts and r.needs.parts[r.gives.part[1]]) or 0) * 0
			elseif r.gives.scroll then
				got = C.scrollCount(l, r.gives.scroll) == 1
			else
				local id = r.gives.gear or C.weaponFor(l, r.gives.weapon)
				local def = sim.pack.gear[id]
				got = (l.gear and l.gear[def.slot] == id) or table.find(l.stash or {}, id) ~= nil or (l.wardrobe ~= nil and table.find(l.wardrobe, id) ~= nil)
			end
			local spent = C.total(l) == 0 and l.money == 0 and Forge.coresFrom(l, 1) == 0
			for id in r.needs.parts or {} do
				if C.part(l, id) ~= (if r.gives.part and r.gives.part[1] == id then r.gives.part[2] else 0) then
					spent = false
				end
			end
			if not (text and got and spent) then
				table.insert(failed, r.id .. " (" .. tostring(why or (if got then "inputs left over" else "nothing made")) .. ")")
			end
		end
		check(#failed == 0, string.format("all %d recipes craft from exactly what they list, and take exactly that", #C.RECIPES), table.concat(failed, "; "))
	end

	print("3. what's missing")
	do
		local l = fresh("fighter")
		local miss = C.missing(sim, l, C.RECIPE_BY_ID.w_c, ALL)
		local text = table.concat(miss, " | ")
		check(#miss >= 3 and string.find(text, "ingot", 1, true) and string.find(text, "Gate", 1, true) and string.find(text, "core", 1, true), "a recipe you can't make lists each thing missing and where to get it", text)
		local lab = C.missing(sim, l, C.RECIPE_BY_ID.w_s, ALL)
		check(string.find(table.concat(lab, " "), "research lab", 1, true) ~= nil, "a rare recipe says it needs a research lab")
		local _, why = C.craft(sim, l, "p_ingot", ALL)
		check(type(why) == "string" and string.find(why, "Stone", 1, true) and string.find(why, "refine", 1, true), "the refusal is the first thing missing, in plain words", why)
		local v = C.view(sim, l, ALL)
		check(#v.recipes == #C.RECIPES and #v.crystals == 6 and v.recipes[1].missing ~= nil and v.where ~= nil, "the CRAFT tab's view carries every recipe with what's missing")
	end

	print("4. refining")
	do
		local l = fresh("fighter")
		l.money = 100
		C.gain(l, "ember", 1, 7)
		check(C.refine(l, "ember", 1, nil) ~= nil and C.count(l, "ember", 1) == 3 and C.count(l, "ember", 2) == 1, "four of a grade refine into one of the next")
		local _, why = C.refine(l, "ember", 1, nil)
		check(type(why) == "string" and string.find(why, "takes 4", 1, true), "three aren't enough", why)
		check(C.refine(l, "ember", 1, { refineRatio = 1 }) ~= nil and C.count(l, "ember", 1) == 0, "with a refinery, three are")
		C.gain(l, "ember", 6, 9)
		check(C.refine(l, "ember", 6, nil) == nil, "S-grade is the top")
		check(l.money < 100, "refining has a small fee")
	end

	print("5. the benches")
	t.walk(hana)
	t.walk(jun)
	local desk = t.named("AssociationBench")[1]
	local stall = t.named("ForgeStall")[1]
	local counter = stall and stall:FindFirstChild("Counter")
	check(desk ~= nil and counter ~= nil, "the city has a forge and the Association's crafting bench")
	if not (desk and counter) then
		return
	end
	local far = desk.CFrame.Position + t.Vector3.new(400, 0, 400)
	do
		hana.life.money = 5000
		C.gain(hana.life, "stone", 3, 30)
		C.gain(hana.life, "frost", 3, 20)
		C.gain(hana.life, "shade", 3, 20)
		C.gain(hana.life, "ember", 3, 20)
		C.gain(hana.life, "radiant", 3, 20)
		C.gain(hana.life, "storm", 3, 20)
		t.put(hana.p, far)
		local r = hana.call("crCraft", { id = "p_ingot" })
		check(r and r.ok == false and string.find(tostring(r.error), "forge", 1, true), "away from a bench nothing is made, and the reason says where to go", r and r.error)
		check(r.craft and r.craft.at and not r.craft.at.forge and not r.craft.at.assoc, "the view says you're at no bench")
		t.put(hana.p, counter.CFrame.Position + t.Vector3.new(0, 0, 5))
		r = hana.call("crCraft", { id = "p_ingot" })
		check(r and r.ok and C.part(hana.life, "ingot") == 1 and r.craft.at.forge, "at the city's forge: an ingot from stone crystals", r and r.error)
		for _, id in { "p_paper", "p_paper", "p_ink", "p_ink", "p_ink", "p_ink" } do
			hana.call("crCraft", { id = id })
		end
		check(C.part(hana.life, "paper") == 2 and C.part(hana.life, "ink") == 4, "paper and ink for scrolls")
		r = hana.call("crCraft", { id = "s_hidden" })
		check(r and r.ok == false and string.find(tostring(r.error), "Association", 1, true), "some scrolls are made only at the Association's bench", r and r.error)
		t.put(hana.p, desk.CFrame.Position + t.Vector3.new(0, 0, 6))
		r = hana.call("crCraft", { id = "s_hidden" })
		check(r and r.ok and C.scrollCount(hana.life, "sc_hidden") == 1, "at the Association's bench", r and r.error)
		r = hana.call("crCraft", { id = "p_ingot" })
		check(r and r.ok == false, "(and parts are a forge's work, not the bench's)")
		-- a workshop of your own: the Forge, and forge recipes, wherever you are
		t.put(hana.p, far)
		Assets.state(hana.life).owned.workshop = { tier = 1 }
		r = hana.call("crCraft", { id = "p_ingot" })
		check(r and r.ok and S.estateForge(hana.p, hana.life) == true, "with a workshop of your own you craft anywhere", r and r.error)
		local fg = hana.call("fgOpen", {})
		check(fg and fg.forge and fg.forge.at == "own" and fg.forge.away == nil, "and the Forge itself works from anywhere")
		Assets.state(hana.life).owned.workshop = nil
		Assets.state(hana.life).owned.lab = { tier = 1 }
		hana.life.craftBook = nil
		C.addPart(hana.life, "paper", 1)
		r = hana.call("crCraft", { id = "s_edge" })
		check(r and r.ok and C.scrollCount(hana.life, "sc_edge") == 1, "a research lab lets you write scrolls anywhere", r and r.error)
		Assets.state(hana.life).owned.lab = nil
		local owner = hana.call("fgWorkshop", { job = "frames" })
		check(owner ~= nil, "(the owner's WORKSHOP tab still answers)")
	end

	print("6. scrolls")
	do
		local l = hana.life
		t.put(hana.p, far)
		-- mend
		C.giveScroll(l, "sc_mend", 1)
		l.stats[sim.vital] = 5
		local r = hana.call("crUse", { id = "sc_mend" })
		check(r and r.ok and l.stats[sim.vital] == sim:maxHealthOf(l) and C.scrollCount(l, "sc_mend") == 0, "a Scroll of Mending: full Health, and the scroll is gone", r and r.error)
		r = hana.call("crUse", { id = "sc_mend" })
		check(r and r.ok == false, "you can't read a scroll you don't have")
		-- a weapon enchant
		local before = C.damageMult(l)
		r = hana.call("crUse", { id = "sc_edge" })
		check(r and r.ok and math.abs(C.damageMult(l) - (before + 0.15)) < 1e-6 and sim:hasTrait(l, "scb_edge"), "a Whetstone Scroll: +15% weapon damage (the walked city and the cards both feel it)", r and r.error)
		C.giveScroll(l, "sc_edge", 1)
		r = hana.call("crUse", { id = "sc_edge" })
		check(r and r.ok == false and C.scrollCount(l, "sc_edge") == 1, "not twice at once (the second is kept)")
		for _ = 1, 3 do
			for _, fn in S.HunterLive.gateEndHooks do
				fn({ rank = 3, kind = "gate", players = { [hana.p] = "in", [jun.p] = "in" }, carried = {} }, "won")
			end
		end
		check(C.damageMult(l) == 1 and not sim:hasTrait(l, "scb_edge"), "it wears off after three Gates")
		-- the travelling smith
		C.giveScroll(l, "sc_smith", 1)
		check(S.estateForge(hana.p, l) == false, "(no forge out here)")
		r = hana.call("crUse", { id = "sc_smith" })
		check(r and r.ok and S.estateForge(hana.p, l) == true, "a Scroll of the Travelling Smith: the Forge works where you stand for a while", r and r.error)
		l.estate.smithUntil = nil
		-- the hidden room (outside a Gate: kept for the next one)
		r = hana.call("crUse", { id = "sc_hidden" })
		check(r and r.ok and l.estate.hidden == 1, "a Scroll of the Hidden Room read outside a Gate waits for your next one", r and r.error)
		local shards, total = Forge.mats(l).crystals, C.total(l)
		for _, fn in S.HunterLive.gateEndHooks do
			fn({ rank = 3, kind = "gate", players = { [hana.p] = "in", [jun.p] = "in" }, carried = {} }, "won")
		end
		check(l.estate.hidden == 0 and Forge.mats(l).crystals > shards and C.total(l) == total + 4, "and pays out when that Gate is cleared")
		-- escape: kept unread outside a Gate
		C.giveScroll(l, "sc_escape", 1)
		r = hana.call("crUse", { id = "sc_escape" })
		check(r and r.ok == false and C.scrollCount(l, "sc_escape") == 1, "an Escape Scroll isn't wasted outside a Gate", r and r.error)
		-- ...and unread, it pulls a life out of a wound that would end it (on a card)
		local doomed = fresh("fighter", 931)
		C.giveScroll(doomed, "sc_escape", 1)
		local rep = sim.newReport()
		sim:applyResult(doomed, { vitality = -99999, log = "The boss's blow lands." }, rep)
		check(doomed.alive and C.scrollCount(doomed, "sc_escape") == 0 and doomed.stats[sim.vital] > 0 and doomed.flags.estate_revived, "unread, it pulls you out of one raid that would end you")
		sim:applyResult(doomed, { vitality = -99999, log = "Again." }, sim.newReport())
		check(not doomed.alive, "once")
		local warded = fresh("fighter", 932)
		C.giveScroll(warded, "sc_ward", 1)
		check(C.useScroll(sim, warded, "sc_ward", ALL) ~= nil and warded.estate.wards == 1, "a Scroll of Warding sets a ward")
		sim:applyResult(warded, { vitality = -99999, log = "The boss's blow lands." }, sim.newReport())
		check(warded.alive and warded.estate.wards == nil, "the ward breaks instead of you")
		local plain = fresh("fighter", 933)
		sim:applyResult(plain, { vitality = -99999, log = "The boss's blow lands." }, sim.newReport())
		check(not plain.alive, "(a life with neither still falls)")
	end

	print("7. scrolls that teach respect class")
	do
		local mage, fighter = jun.life, hana.life
		C.giveScroll(mage, "sc_art_fighter", 1)
		C.giveScroll(mage, "sc_art_mage", 1)
		local traits0 = #(mage.traits or {})
		t.put(jun.p, far)
		local r = jun.call("crUse", { id = "sc_art_fighter" })
		check(r and r.ok == false and string.find(tostring(r.error), "Only a Fighter", 1, true) and C.scrollCount(mage, "sc_art_fighter") == 1 and #(mage.traits or {}) == traits0, "a Mage can't learn from a Fighter's scroll (and keeps it)", r and r.error)
		local want = C.teaches(sim, mage, C.SCROLLS.sc_art_mage)
		r = jun.call("crUse", { id = "sc_art_mage" })
		local def = want and sim.pack.traits[want]
		check(r and r.ok and want and sim:hasTrait(mage, want) and def.class == "mage" and def.category == "skill", "a Mage's scroll teaches a Mage their next class skill", r and r.error)
		local v = C.view(sim, mage, ALL)
		local shown = nil
		for _, sc in v.scrolls do
			if sc.id == "sc_art_fighter" then
				shown = sc
			end
		end
		check(shown and not shown.ok and shown.why ~= nil, "the CRAFT tab marks a scroll you can't learn from, with why")
		local miss = C.missing(sim, mage, C.RECIPE_BY_ID.s_art_fighter, ALL)
		check(string.find(table.concat(miss, " "), "Only a Fighter", 1, true) ~= nil, "and won't craft another class's scroll for you")
		local okF = C.relevant("fighter", C.SCROLLS.sc_art_fighter)
		local okN = C.relevant(nil, C.SCROLLS.sc_mastery)
		local okM = C.relevant("mage", C.SCROLLS.sc_mastery)
		check(okF and not okN and okM, "the rule is the shared one (Hunter/SkillFilter): your class's own, or open to every class")
		C.giveScroll(fighter, "sc_mastery", 1)
		check(C.useScroll(sim, fighter, "sc_mastery", ALL) ~= nil and sim:hasTrait(fighter, "sk_weapon_mastery"), "a Scroll of Weapon Mastery teaches the weapon skill")
		C.giveScroll(fighter, "sc_mastery", 1)
		check(C.useScroll(sim, fighter, "sc_mastery", ALL) == nil and C.scrollCount(fighter, "sc_mastery") == 1, "nothing is taught twice")
	end

	print("7b. a weapon from crystals alone: its parts are made on the way, or nothing is taken")
	do
		local l = fresh("fighter", 939)
		l.money = 5000
		for _, k in C.KINDS do
			C.gain(l, k, 3, 12)
		end
		Forge.mats(l).cores[3] = 2
		local total = C.total(l)
		local text, why = C.craft(sim, l, "w_c", ALL)
		check(text ~= nil and C.part(l, "ingot") == 0 and C.total(l) == total - 6 * 2 - 6, "a C weapon: six ingots and the crystals, in one press", why or text)
		check(C.craftsLeft(l, nil) == C.CRAFTS_PER_YEAR - 1, "and it is one craft of the year")
		local poor = fresh("fighter", 938)
		poor.money = 5000
		C.gain(poor, "stone", 3, 5)
		C.gain(poor, "frost", 3, 6)
		Forge.mats(poor).cores[3] = 2
		local had, money = C.total(poor), poor.money
		check(C.craft(sim, poor, "w_c", ALL) == nil and C.total(poor) == had and poor.money == money and C.part(poor, "ingot") == 0, "one part short: nothing is taken, nothing half made")
	end

	print("8. a year's crafts, and where crystals come from")
	do
		local l = fresh("fighter", 940)
		C.gain(l, "radiant", 1, 100)
		C.gain(l, "ember", 1, 100)
		C.gain(l, "stone", 1, 100)
		for _ = 1, 20 do
			C.craft(sim, l, "p_ingot", ALL)
		end
		check(C.part(l, "ingot") == 20 and C.craftsLeft(l, nil) == C.CRAFTS_PER_YEAR, "parts don't use up a year's crafts")
		local made = 0
		for _ = 1, 20 do
			if C.craft(sim, l, "n_ration", ALL) then
				made += 1
			end
		end
		check(made == C.CRAFTS_PER_YEAR, string.format("%d crafts a year", C.CRAFTS_PER_YEAR))
		local _, why = C.craft(sim, l, "n_ration", ALL)
		check(type(why) == "string" and string.find(why, "AGE UP", 1, true), "the cap says so", why)
		local ctx = { at = ALL.at, fx = Assets.fx({ estate = { owned = { workshop = { tier = 2 } } } }) }
		check(C.craftsLeft(l, ctx.fx) == 2 * C.SLOT_CRAFTS and C.craft(sim, l, "n_ration", ctx) ~= nil, "a workshop of your own adds slots")
		l.age += 1
		check(C.craftsLeft(l, nil) == C.CRAFTS_PER_YEAR, "a new year, a fresh count")
		local g = fresh("fighter", 941)
		for _ = 1, 6 do
			t.HW.loot(sim, g, { rank = 4, chance = 0.2 }, {})
		end
		local kinds = 0
		for _, k in C.KINDS do
			if C.have(g, k, 4) > 0 then
				kinds += 1
			end
		end
		check(kinds == 6, "Gates give every kind in turn, at the Gate's grade")
		local p = fresh("fighter", 942)
		for _ = 1, 6 do
			for _, fn in S.HunterLive.pickHooks do
				fn(hana.p, p, 2, 1)
			end
		end
		check(C.have(p, "any", 2) == 6 and C.have(p, "any", 3) == 0, "and so do crystals picked up in the walked city")
	end

	print("9. saving")
	do
		local l = hana.life
		local ok, text = pcall(serde.encode, "json", { mats = l.mats, scrolls = l.scrolls, buffs = l.scrollBuffs, book = l.craftBook, estate = l.estate })
		local back = ok and serde.decode("json", text)
		check(ok and back and back.mats.graded.stone[3] == l.mats.graded.stone[3] and back.scrolls.sc_escape == 1 and back.mats.parts.ingot == l.mats.parts.ingot, "crystals, parts, scrolls and what's working on you save and load as plain data", text)
		local keys = true
		for k in l.mats.graded do
			if type(k) ~= "string" then
				keys = false
			end
		end
		check(keys and #l.mats.graded.stone == 6, "(no sparse arrays: kinds by name, grades 1 to 6)")
	end
	finished = true
end)
-- (a check that stopped half way must not read as a pass)
if not finished then
	print("crafting_check: DID NOT FINISH")
	require("@lune/process").exit(1)
end
