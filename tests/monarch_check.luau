--[[
	THE MONARCH CLASSES (BitLeveling, NON-CANON): Games/BitLeveling/MonarchSkills.luau (the
	authorities), Hunter/MonarchMoves.luau (their moves in the live city), Events/Monarch_*.luau
	(the reign), Fates.luau (how a reign ends).
		lune run tests/monarch_check [lives per Monarch]
	  1. five Monarchs who died in canon, and only those; every authority is a skill of its
	     Monarch, says "(non-canon)" and can only be claimed with that Monarch's crown
	  2. the moves: 14 or more a Monarch on all five slots, each opened by one of its own
	     authorities; nobody without the authority can use one, and the bar never offers one
	  3. the top of a Monarch's moves outclasses an ordinary S-rank move, within reason
	  4. the reign's cards: 60 or more, every one marked "(non-canon)"; none of the names that
	     must never be used; nothing says the dead are raised
	  5. reigns played out: the crown is taken through the game's own card, authorities are
	     claimed over the years on the DO tab, the reign's cards come, reigns end in their fates,
	     and every life still saves
	(The moves' effects and their casts on a live server are in tests/abilities_check, which
	runs every move in the table, these included.)
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local serde = require("@lune/serde")
local Loader = require("./loader")

process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Engine = Loader.require(root.Engine)
local pack = Loader.pack(root)
local Rng = Engine.Rng
local sim = Engine.new(pack)
local MonarchSkills = Loader.require(root.Games.BitLeveling.MonarchSkills)
local MonarchMoves = Loader.require(root.Hunter.MonarchMoves)
local Abilities = Loader.require(root.Hunter.Abilities)

local N = tonumber(process.args[1]) or 8
local failures = 0
local function check(ok: boolean, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
	end
end
local function info(msg: string)
	print("  ..    " .. msg)
end
local function some(list: { string }, n: number?): string
	return table.concat(list, ", ", 1, math.min(#list, n or 6))
end

local KEYS = { "rakan", "sillad", "querehsha", "legia", "tarnak" }
-- (never the player's: the Shadow Monarch is Sung Jinwoo's; the others are alive in canon's
-- war or its Rulers' business; and the System is nobody's but his)
local NEVER = { "Ashborn", "Antares", "Baran", "Yogumunt", "Jinwoo", "Jin%-Woo", "Shadow Monarch", "shadow soldier", "Arise", "the System", "Architect" }
local RAISED = { "raise the dead", "raised the dead", "raises the dead", "undead army", "their souls", "necromanc" }

-- ══ 1. the authorities ═══════════════════════════════════════════════════════
print("== 1. the Monarchs and their authorities")
do
	local keys = {}
	for k in MonarchSkills.byMonarch do
		table.insert(keys, k)
	end
	table.sort(keys)
	local want = table.clone(KEYS)
	table.sort(want)
	check(table.concat(keys, ",") == table.concat(want, ","), "five Monarchs who died in canon, and only those (" .. table.concat(keys, ", ") .. ")")
	local total, thin, bad = 0, {}, {}
	for _, k in KEYS do
		local list = MonarchSkills.byMonarch[k] or {}
		total += #list
		if #list < 16 then
			table.insert(thin, k .. " " .. #list)
		end
		for _, id in list do
			local def = pack.traits[id]
			if not def then
				table.insert(bad, id .. ": not in the game's traits")
			elseif def.category ~= "skill" or def.monarch ~= k then
				table.insert(bad, id .. ": not a skill of " .. k)
			elseif not string.find(string.lower(def.desc or ""), "non%-canon") then
				table.insert(bad, id .. ": doesn't say non-canon")
			end
		end
	end
	check(total >= 80 and #thin == 0, string.format("%d authorities, 16 or more a Monarch", total) .. (if #thin > 0 then " (thin: " .. some(thin) .. ")" else ""))
	check(#bad == 0, "every authority is a skill of its Monarch and says (non-canon)" .. (if #bad > 0 then ": " .. some(bad) else ""))

	-- claimed on the DO tab, and only under that Monarch's crown
	local learnable, loose = {}, {}
	for _, act in MonarchSkills.activities do
		local r = act.result
		local id = r and r.addTrait
		if type(id) == "string" then
			learnable[id] = true
			local flags = (act.when and act.when.flags) or {}
			local k = pack.traits[id] and pack.traits[id].monarch
			if not (k and table.find(flags, "fate_monarch_" .. k) and table.find(flags, "sgm_crowned")) then
				table.insert(loose, act.id .. ": no crown needed")
			end
			if not (act.when.notFlags and table.find(act.when.notFlags, "mr_reign_over")) then
				table.insert(loose, act.id .. ": still claimable after the crown is given back")
			end
		end
		if not string.find(string.lower(act.desc or ""), "non%-canon") then
			table.insert(loose, act.id .. ": doesn't say non-canon")
		end
	end
	local unreachable = {}
	for _, k in KEYS do
		for _, id in MonarchSkills.byMonarch[k] do
			-- (the first of the first path comes with the crown itself)
			if not learnable[id] and id ~= MonarchSkills.first[k] then
				table.insert(unreachable, id)
			end
		end
	end
	check(#loose == 0, "every claim needs its own Monarch's crown and a reign still held" .. (if #loose > 0 then ": " .. some(loose) else ""))
	check(#unreachable == 0, "every authority can be claimed (or comes with the crown)" .. (if #unreachable > 0 then ": " .. some(unreachable) else ""))
	local firsts = {}
	for _, k in KEYS do
		local f = MonarchSkills.first[k]
		if not (f and pack.traits[f] and pack.traits[f].monarch == k) then
			table.insert(firsts, k)
		end
	end
	check(#firsts == 0, "each crown brings its Monarch's first authority" .. (if #firsts > 0 then " (not: " .. some(firsts) .. ")" else ""))
end

-- ══ 2. the moves ═════════════════════════════════════════════════════════════
print("== 2. the Monarchs' moves in the live city")
local monMoves = {}
local formMoves = {} -- (not an authority's: a transformation opens these itself, Hunter/Forms. Section 2b)
do
	local per, slots, bad = {}, {}, {}
	for _, ab in Abilities.list do
		if ab.inForm then
			table.insert(formMoves, ab)
		elseif ab.monarch then
			table.insert(monMoves, ab)
			per[ab.monarch] = (per[ab.monarch] or 0) + 1
			slots[ab.monarch] = slots[ab.monarch] or {}
			slots[ab.monarch][ab.slot] = true
			local def = ab.unlock and pack.traits[ab.unlock]
			if not def then
				table.insert(bad, ab.id .. ": opened by nothing")
			elseif def.monarch ~= ab.monarch then
				table.insert(bad, ab.id .. ": opened by another Monarch's authority")
			end
			if not string.find(string.lower(ab.desc or ""), "non%-canon") then
				table.insert(bad, ab.id .. ": doesn't say non-canon")
			end
			if ab.tier < 3 then
				table.insert(bad, ab.id .. ": below C tier")
			end
		end
	end
	local thin = {}
	for _, k in KEYS do
		local n = 0
		for _ in slots[k] or {} do
			n += 1
		end
		if (per[k] or 0) < 14 or n < 5 then
			table.insert(thin, string.format("%s %d moves on %d slots", k, per[k] or 0, n))
		end
	end
	check(#monMoves >= 70 and #thin == 0, string.format("%d Monarch moves, 14 or more each, on all five slots", #monMoves) .. (if #thin > 0 then " (thin: " .. some(thin) .. ")" else ""))
	check(#bad == 0, "each is opened by one of its own Monarch's authorities, at C tier or above, and says (non-canon)" .. (if #bad > 0 then ": " .. some(bad) else ""))
	check(#Abilities.problems() == 0, "the whole move table is sound with them in it")
	local groups = 0
	for _, g in Abilities.groups() do
		if g.kind == "monarch" then
			groups += 1
		end
	end
	check(groups == 5, string.format("the loadout has a filter for each Monarch (%d)", groups))

	-- without the authority: unusable by every class at S-rank with every ordinary skill, and
	-- never on the bar; with it: usable
	local ordinary = {}
	for id, def in pack.traits do
		if type(def) == "table" and def.category == "skill" and not def.monarch then
			ordinary[id] = true
		end
	end
	local leaked, onBar, dead = {}, {}, {}
	for _, class in Abilities.CLASSES do
		for _, ab in monMoves do
			if Abilities.usable(ab, class, ordinary, 6) then
				table.insert(leaked, class .. "/" .. ab.id)
			end
			local with = table.clone(ordinary)
			with[ab.unlock] = true
			if not Abilities.usable(ab, class, with, 6) then
				table.insert(dead, class .. "/" .. ab.id)
			end
		end
		for slot, id in Abilities.resolveBar(class, nil, ordinary, 6) do
			if Abilities.byId[id].monarch then
				table.insert(onBar, class .. "/" .. slot .. "=" .. id)
			end
		end
	end
	check(#leaked == 0, "no Hunter without the authority can use a Monarch's move" .. (if #leaked > 0 then ": " .. some(leaked) else ""))
	check(#onBar == 0, "and the skill bar never offers one" .. (if #onBar > 0 then ": " .. some(onBar) else ""))
	check(#dead == 0, "a vessel with the authority can use it, whatever their class" .. (if #dead > 0 then ": " .. some(dead) else ""))
	local _ = MonarchMoves
end

-- ══ 2b. the moves only a form has ═══════════════════════════════════════════
-- (Hunter/Forms: S+ and up change G, SS+ and up two more keys. The form opens them by itself, through a
-- key of the server's own, "@" and the move's id, that no authority, skill or crown is. That the button
-- gets the move and that pressing it lands, for every class and tier and all eighteen Monarchs, is
-- played on the live server in tests/form_check 3 and 4)
print("== 2b. the moves only a form has")
do
	local Forms = Loader.require(root.Hunter.Forms)
	local every = {}
	for id, def in pack.traits do
		if type(def) == "table" then
			every[id] = true
		end
	end
	for k = 1, 3 do
		every["@up" .. k] = true
	end
	local families: { any } = { false }
	for f in Loader.require(root.Hunter.Weapons).FAMILIES do
		table.insert(families, f)
	end
	local open, shut, barred, asked = {}, {}, {}, {}
	local reigns: { any } = { false }
	for id in Forms.REIGN do
		table.insert(reigns, id)
	end
	for _, class in Abilities.CLASSES do
		for _, ab in formMoves do
			if Abilities.usable(ab, class, every, 6) then
				table.insert(open, class .. "/" .. ab.id)
			end
		end
		for slot, id in Abilities.resolveBar(class, nil, every, 6) do
			if Abilities.byId[id].inForm then
				table.insert(barred, class .. "/" .. slot .. "=" .. id)
			end
		end
		-- (what the form puts on this class's keys, at each tier and with each crown: each of them exists,
		-- is for that key, and opens with the form's own key)
		for tier = 1, 3 do
			for _, reign in if tier == 3 then reigns else { false } do
				for slot, id in Forms.movesOf(class, reign or nil, tier) do
					local ab = Abilities.byId[id]
					asked[id] = true
					-- (what the server's trait set says of an upgraded Hunter with the form on, and any weapon)
					local has: { [string]: boolean } = { [Forms.unlock(id)] = true }
					for k = 1, tier do
						has["@up" .. k] = true
					end
					for _, f in families do
						if not ab or ab.slot ~= slot or not Abilities.usable(ab, class, has, 6, f or nil) then
							table.insert(shut, class .. "/" .. tier .. "/" .. slot .. "=" .. id .. " with " .. tostring(f or "no weapon"))
							break
						end
					end
				end
			end
		end
	end
	-- (the Arch Monarch's: two elements lie on each key and turn over; tests/arch_check plays them)
	local Arch = Loader.require(root.Hunter.ArchMonarch)
	for _, r in Arch.ROWS do
		asked[r[1]] = true
	end
	local never = {}
	for _, ab in formMoves do
		if not asked[ab.id] then
			table.insert(never, ab.id)
		end
	end
	check(#formMoves >= 36 and #never == 0, string.format("%d moves only a form has, and each is put on somebody's key", #formMoves) .. (if #never > 0 then " (never: " .. some(never) .. ")" else ""))
	check(#open == 0, "none opens with every skill, authority and upgrade there is, only with the form" .. (if #open > 0 then ": " .. some(open) else ""))
	check(#barred == 0, "and the skill bar never offers one" .. (if #barred > 0 then ": " .. some(barred) else ""))
	check(#shut == 0, "with the form on, every class can use each one on its own key: at every tier, under every crown, with every kind of weapon" .. (if #shut > 0 then ": " .. some(shut) else ""))
end

-- ══ 3. scale ═════════════════════════════════════════════════════════════════
print("== 3. above an ordinary S-rank move, within reason")
do
	local bestOrd, bestMon = 0, {}
	for _, ab in Abilities.list do
		if ab.slot == "G" and ab.tier == 6 then
			if ab.inForm then
				continue
			elseif ab.monarch then
				bestMon[ab.monarch] = math.max(bestMon[ab.monarch] or 0, ab.mult)
			else
				bestOrd = math.max(bestOrd, ab.mult)
			end
		end
	end
	-- (a Monarch's ultimate that also stuns, guards or weakens may hit a little under the best
	-- ordinary one; the hardest-hitting are over it)
	local low, high, over = {}, {}, 0
	for _, k in KEYS do
		local m = bestMon[k] or 0
		if m < bestOrd * 0.85 then
			table.insert(low, string.format("%s x%.1f", k, m))
		end
		if m > bestOrd * 1.6 then
			table.insert(high, string.format("%s x%.1f", k, m))
		end
		if m > bestOrd then
			over += 1
		end
	end
	info(string.format("the best ordinary S-rank ultimate hits for x%.1f; the Monarchs' best: rakan x%.1f, sillad x%.1f, querehsha x%.1f, legia x%.1f, tarnak x%.1f",
		bestOrd, bestMon.rakan or 0, bestMon.sillad or 0, bestMon.querehsha or 0, bestMon.legia or 0, bestMon.tarnak or 0))
	check(#low == 0 and over >= 2, string.format("every Monarch's best ultimate stands with the best ordinary one (%d hit harder than it)", over) .. (if #low > 0 then " (below: " .. some(low) .. ")" else ""))
	-- the quick slot too: a Monarch's top quick move against the best ordinary one
	local ordQ, monQ = 0, 0
	for _, ab in Abilities.list do
		if ab.slot == "Q" and ab.tier == 6 then
			if ab.inForm then
				continue
			elseif ab.monarch then
				monQ = math.max(monQ, ab.mult)
			else
				ordQ = math.max(ordQ, ab.mult)
			end
		end
	end
	check(monQ > ordQ, string.format("the Monarchs' top quick move outclasses the ordinary one (x%.1f against x%.1f)", monQ, ordQ))
	check(#high == 0, "and none is past 1.6 times it" .. (if #high > 0 then " (over: " .. some(high) .. ")" else ""))
	-- a Monarch's costs match: the top moves cost more mana than any ordinary move of the slot
	local cheap = {}
	for _, slot in Abilities.SLOTS do
		local ordMana = 0
		for _, ab in Abilities.list do
			if ab.slot == slot and not ab.monarch then
				ordMana = math.max(ordMana, ab.mana)
			end
		end
		for _, ab in monMoves do
			if ab.slot == slot and ab.tier == 6 and ab.mana < ordMana * 0.8 then
				table.insert(cheap, ab.id)
			end
		end
	end
	check(#cheap == 0, "a Monarch's top moves cost mana to match" .. (if #cheap > 0 then " (cheap: " .. some(cheap) .. ")" else ""))
end

-- ══ 4. the reign's cards ═════════════════════════════════════════════════════
print("== 4. the reign's cards")
local reignCards = {}
do
	local function textsOf(e: any): { string }
		local out = { e.title or "", e.text or "" }
		local function fromResult(r: any)
			if type(r) == "table" then
				if type(r.log) == "string" then
					table.insert(out, r.log)
				elseif type(r.log) == "table" then
					for _, l in r.log do
						if type(l) == "string" then
							table.insert(out, l)
						end
					end
				end
				if type(r.die) == "string" then
					table.insert(out, r.die)
				end
			end
		end
		fromResult(e.result)
		for _, c in e.choices or {} do
			table.insert(out, c.label or "")
			table.insert(out, c.hint or "")
			fromResult(c.result)
			fromResult(c.win)
			fromResult(c.lose)
			fromResult(c.fled)
		end
		for _, v in e.variants or {} do
			if type(v) == "table" then
				table.insert(out, v.text or "")
				table.insert(out, v.title or "")
			end
		end
		return out
	end
	local unmarked, named, raised = {}, {}, {}
	for _, e in pack.events do
		if string.sub(e.id, 1, 3) == "mr_" then
			table.insert(reignCards, e)
			local all = table.concat(textsOf(e), " \n ")
			if not string.find(string.lower((e.title or "") .. " " .. (e.text or "")), "non%-canon") then
				table.insert(unmarked, e.id)
			end
			for _, w in NEVER do
				if string.find(all, w) then
					table.insert(named, e.id .. " (" .. w .. ")")
				end
			end
			local lower = string.lower(all)
			for _, w in RAISED do
				if string.find(lower, w, 1, true) then
					table.insert(raised, e.id .. " (" .. w .. ")")
				end
			end
		end
	end
	check(#reignCards >= 60, string.format("%d reign cards (60 or more)", #reignCards))
	check(#unmarked == 0, "every reign card says (non-canon) in its title or text" .. (if #unmarked > 0 then ": " .. some(unmarked) else ""))
	-- the same for the authorities' and the moves' words
	for _, k in KEYS do
		for _, id in MonarchSkills.byMonarch[k] do
			local def = pack.traits[id]
			local all = (def.name or "") .. " " .. (def.desc or "")
			for _, w in NEVER do
				if string.find(all, w) then
					table.insert(named, id .. " (" .. w .. ")")
				end
			end
		end
	end
	for _, ab in monMoves do
		local all = ab.name .. " " .. (ab.desc or "")
		for _, w in NEVER do
			if string.find(all, w) then
				table.insert(named, ab.id .. " (" .. w .. ")")
			end
		end
		local lower = string.lower(all)
		for _, w in RAISED do
			if string.find(lower, w, 1, true) then
				table.insert(raised, ab.id .. " (" .. w .. ")")
			end
		end
	end
	check(#named == 0, "none of the names that are never the player's (the Shadow Monarch's, the living Monarchs', the System's)" .. (if #named > 0 then ": " .. some(named) else ""))
	check(#raised == 0, "nothing raises the dead: followers and constructs are mana" .. (if #raised > 0 then ": " .. some(raised) else ""))
	-- the reign fates exist and are non-canon
	local reignFates, wrong = 0, {}
	for _, f in Engine.HunterWorld.fatesOf(pack) do
		if string.sub(f.id, 1, 11) == "fate_reign_" then
			reignFates += 1
			if f.canon ~= false and not string.find(string.lower((f.desc or "") .. (f.hint or "")), "non%-canon") then
				table.insert(wrong, f.id)
			end
		end
	end
	check(reignFates >= 5 and #wrong == 0, string.format("%d reign fates, each non-canon", reignFates) .. (if #wrong > 0 then " (not marked: " .. some(wrong) .. ")" else ""))
end

-- ══ 5. reigns played out ═════════════════════════════════════════════════════
print(string.format("== 5. %d reigns a Monarch, played out", N))
do
	local function answer(life: any, prefer: ((any, { number }) -> number?)?)
		local g = 0
		while life.alive and life.pending and g < 30 do
			g += 1
			local ev = sim.eventsById[life.pending]
			local open = {}
			for i, c in (ev and ev.choices) or {} do
				if Engine.Conditions.check(c.requires, life, pack, { noChance = true }) then
					table.insert(open, i)
				end
			end
			if #open == 0 then
				life.pending = nil
				break
			end
			local pick = (prefer and ev and prefer(ev, open)) or open[Rng.int(life, 1, #open)]
			sim:choose(life, pick, nil)
			local turns = 0
			while life.battle and turns < 60 do
				turns += 1
				local key = tostring(life.id)
				Engine.Battle.act(sim, life, { [key] = life }, key, "flee")
			end
		end
	end
	local function authorities(life: any): number
		local n = 0
		for _, t in life.traits or {} do
			local def = pack.traits[t]
			if def and def.monarch then
				n += 1
			end
		end
		return n
	end

	local errors, unsaved = {}, 0
	local crowned, started, endings = 0, 0, {}
	local learned, most, years = 0, 0, 0
	local seenCards = {}
	local perMonarch = {}
	for _, k in KEYS do
		local best = 0
		for i = 1, N do
			local ok, err = pcall(function()
				-- a life that lives to be a grown Hunter (try seeds until one does)
				-- (and to Gate Year 13 or later, as the game's own opener asks: after the war)
				local life = nil
				for try = 0, 60 do
					local l = sim:newLife({ seed = 52000 + i * 131 + try * 17 + #k, difficulty = "normal" })
					local guard = 0
					while l.alive and (l.age < 22 or l.year < 13) and l.age < 40 and guard < 80 do
						guard += 1
						answer(l)
						if l.alive then
							sim:ageUp(l)
						end
					end
					answer(l)
					if l.alive and l.year >= 13 and not l.pending and not l.battle and not l.run then
						life = l
						break
					end
				end
				if not life then
					return
				end
				-- the kept world line, an S-rank licence, and the path's third beat behind them:
				-- then the crown card itself, answered the game's own way
				life.flags.world_line_kept = true
				life.flags.world_rewritten = nil
				life.flags.licensed = true
				life.flags.sg_kept_arc = true
				life.flags.sgm_any = true
				sim:setForm(life, "hunter_s", {})
				for _, s in { "strength", "agility", "intelligence", "vitality", "willpower" } do
					life.stats[s] = math.max(life.stats[s] or 0, 70)
				end
				local crownId = "sg_mon_" .. k .. "_04"
				life.flags["done_" .. crownId] = nil
				local rep, why = sim:forceEvent(life, crownId)
				if not rep then
					error("the crown card wouldn't come: " .. tostring(why))
				end
				sim:choose(life, 1, nil) -- "Take the crown"
				if not (life.flags["fate_monarch_" .. k] and life.flags.sgm_crowned) then
					error("taking the crown didn't crown")
				end
				crowned += 1
				if not table.find(life.traits, MonarchSkills.first[k]) then
					error("the crown didn't bring the first authority")
				end
				-- the reign: every year, answer what comes, claim what can be claimed, practise
				-- (the year-after card offers to leave this world at once: these reigns stay, to be played)
				local function stay(ev: any, open: { number }): number?
					if ev.id == "sg_mon_epilogue" then
						for _, idx in open do
							local c = ev.choices[idx]
							if not (c.result and c.result.die) then
								return idx
							end
						end
					end
					return nil
				end
				local start = life.age
				local guard = 0
				while life.alive and guard < 26 and not life.flags.mr_reign_over do
					guard += 1
					answer(life, stay)
					if not life.alive then
						break
					end
					for _, act in MonarchSkills.activities do
						if life.alive and not life.pending and string.sub(act.id, 1, 10) == "learn_mon_" then
							local visible, enabled = sim:activityState(life, act)
							if visible and enabled then
								sim:doActivity(life, act.id)
								answer(life)
							end
						end
					end
					for id in life.history do
						if string.sub(id, 1, 3) == "mr_" then
							seenCards[id] = true
						end
					end
					if life.alive then
						sim:ageUp(life)
					end
				end
				for id in life.history do
					if string.sub(id, 1, 3) == "mr_" then
						seenCards[id] = true
					end
				end
				if life.flags["mr_" .. k .. "_held"] or life.history["mr_" .. k .. "_01"] then
					started += 1
				end
				local n = authorities(life)
				learned += n
				best = math.max(best, n)
				most = math.max(most, n)
				years += life.age - start
				for f in life.flags do
					if string.sub(f, 1, 11) == "fate_reign_" then
						endings[f] = (endings[f] or 0) + 1
					end
				end
				local okSave = pcall(function()
					serde.decode("json", serde.encode("json", life))
				end)
				if not okSave then
					unsaved += 1
				end
			end)
			if not ok then
				table.insert(errors, k .. " #" .. i .. ": " .. tostring(err))
			end
		end
		perMonarch[k] = best
	end
	check(#errors == 0, "every reign plays without an error" .. (if #errors > 0 then ": " .. some(errors, 3) else ""))
	check(crowned >= N * 5 * 0.8, string.format("the crown card crowns (%d of %d lives)", crowned, N * 5))
	check(started >= crowned * 0.8, string.format("the reign's first card comes the year after (%d of %d)", started, crowned))
	local kinds = {}
	for f, n in endings do
		table.insert(kinds, string.sub(f, 12) .. " " .. n)
	end
	table.sort(kinds)
	local nCards = 0
	for _ in seenCards do
		nCards += 1
	end
	info(string.format("%.1f authorities a reign on average, %d at most; %.1f years a reign; %d different reign cards seen; endings: %s",
		learned / math.max(1, crowned), most, years / math.max(1, crowned), nCards, if #kinds > 0 then table.concat(kinds, ", ") else "none"))
	local weak = {}
	for _, k in KEYS do
		if (perMonarch[k] or 0) < 10 then
			table.insert(weak, k .. " " .. tostring(perMonarch[k]))
		end
	end
	check(learned / math.max(1, crowned) >= 6 and #weak == 0, "authorities are claimed over the years of a reign (6 or more on average; a long reign reaches 10 or more for every Monarch)" .. (if #weak > 0 then " (weak: " .. some(weak) .. ")" else ""))
	check(#kinds >= 3, string.format("reigns end in different ways (%d of the reign fates reached)", #kinds))
	check(nCards >= 40, string.format("the reign's cards are seen in play (%d different)", nCards))
	check(unsaved == 0, "every reign still saves")
end

if failures > 0 then
	print(string.format("\n%d check(s) failed.", failures))
	process.exit(1)
end
print("\nFive crowns, their authorities, their moves and their reigns all hold (non-canon).")
