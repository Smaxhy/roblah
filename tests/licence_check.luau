--[[
	THE HUNTER LICENCE AT 12 (the owner: "be able to get ur license at 12 with no other hassle just
	easy way to get ur licence").
		lune run tests/licence_check [lives, 300]
	  1. the cards: every way home from Rank Day but "Not now" has the licence in it; no card, goal
	     or button says exam, fee or sixteen
	  2. N lives (every era, difficulty and district the game deals), three kinds of player: one says yes on
	     Rank Day, one takes the other answer, one says "Not now" and presses GET MY LICENCE later.
	     Every awakened one is licensed in the very card that read them, or at one press
	  3. nobody is stuck: every year from 12 on, in a world with Gates, a life is licensed, or has
	     the button, or has its Rank Day card in front of it (or no Association to ask yet)
	  4. old saves: 14, a rank and no licence: the button at once, the letter once, never again; a
	     lost Rank Day card comes back; nothing before 12; nothing in a world without Gates
	(the server's one press, the class weapon, the city's door: tests/flows_check, section 2)
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local V = require("./variety_lib")
local ctx = V.boot()
local sim, HW, Rng = ctx.sim, ctx.HW, ctx.Rng
local N = tonumber(process.args[1]) or 300

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
		if detail ~= nil and detail ~= "" then
			print("        " .. tostring(detail))
		end
	end
end
local function has(list: any, x: string): boolean
	return type(list) == "table" and table.find(list, x) ~= nil
end
local function isOrb(id: any): boolean
	return type(id) == "string" and (string.match(id, "^aw_rankday_%u$") ~= nil or id == "aw_leveler" or string.match(id, "^aw_wake_%u$") ~= nil)
end

print("1. the cards")
do
	local bad, seen = {}, 0
	for _, e in sim.pack.events do
		if not (isOrb(e.id) or e.id == "rd_licence" or e.id == "hn_register_late") then
			continue
		end
		seen += 1
		local words = e.title .. " " .. e.text
		local yes, no = 0, 0
		for i, c in e.choices do
			local r = c.result or {}
			words ..= " " .. c.label .. " " .. (c.hint or "") .. " " .. (r.log or "")
			if has(r.setFlags, "licensed") then
				yes += 1
				if has(r.setFlags, "unregistered") or (isOrb(e.id) and not r.form) then
					table.insert(bad, e.id .. " choice " .. i .. ": licensed, but")
				end
			else
				no += 1
			end
		end
		if yes < 1 or not has((e.choices[1].result or {}).setFlags, "licensed") or no > 1 then
			table.insert(bad, e.id .. ": the first answer gives the licence, and one at most doesn't")
		end
		local low = string.lower((string.gsub(string.gsub(words, "[Ee]xam centre", ""), "[Nn]o exam", "")))
		if string.find(low, "exam", 1, true) or string.find(low, "sixteen", 1, true) or string.find(low, "at 16", 1, true) then
			table.insert(bad, e.id .. ": talks of an exam or of sixteen")
		end
	end
	check(seen >= 15 and #bad == 0, string.format("%d cards: the first answer is the licence, no exam, no fee, no waiting year", seen), table.concat(bad, "; "))
	local act = nil
	for _, a in sim.pack.activities do
		if a.id == "bl_register" then
			act = a
		end
	end
	check(act and act.minAge == 12 and (act.cost or 0) == 0, "and the DO row: from 12, free", act and act.minAge)
end

print(string.format("2. and 3. %d lives", N))
do
	local KINDS = { "yes", "other", "later" }
	local ranked, inCard, byButton, stuck, early, unasked, twice = 0, 0, 0, {}, {}, {}, {}
	local ages: { [number]: number } = {}
	local byKind = { yes = 0, other = 0, later = 0 }
	for i = 1, N do
		local kind = KINDS[(i - 1) % 3 + 1]
		local eras = { nil, "first_gen", "gate_born" }
		local data = V.newProfile("Lee")
		local ok, life = pcall(V.startLife, ctx, data, 52000 + i * 131, { era = eras[i % 3 + 1], difficulty = if i % 5 == 0 then "crisis" else "normal" })
		if not ok then
			life = sim:newLife({ seed = 52000 + i * 131 })
		end
		local letters, wasRanked, got = 0, false, false
		local function answer()
			local guard = 0
			while life.alive and life.pending and guard < 60 do
				guard += 1
				local ev = sim.eventsById[life.pending]
				local before = life.flags.licensed
				local open = {}
				for n in ev and ev.choices or {} do
					local okc, on = pcall(sim.choiceState, sim, life, ev, n)
					if not okc or on ~= false then
						table.insert(open, n)
					end
				end
				local pick = open[Rng.int(life, 1, math.max(1, #open))] or 1
				local orb = isOrb(ev and ev.id)
				if orb then
					pick = if kind == "yes" then 1 elseif kind == "other" then 2 else 3
				elseif ev and ev.id == "rd_licence" then
					letters += 1
					pick = 2
				elseif ev and ev.id == "hn_register_late" then
					pick = 2
				end
				sim:choose(life, pick, nil)
				if life.battle then
					life.battle = nil
				end
				if orb and HW.playerRank(sim, life) >= 1 and not wasRanked then
					wasRanked = true
					ranked += 1
					ages[life.age] = (ages[life.age] or 0) + 1
					if kind ~= "later" then
						if not before and life.flags.licensed then
							inCard += 1
							got = true
						else
							table.insert(unasked, string.format("life %d (%s) at %d", i, kind, life.age))
						end
					end
				end
			end
		end
		answer()
		local pressAt = 12 + i % 9
		local years = 0
		while life.alive and life.age < 30 and years < 40 do
			years += 1
			sim:ageUp(life)
			if life.age < 12 and (life.flags.licensed or HW.canLicence(sim, life)) then
				table.insert(early, tostring(i))
			end
			answer()
			if not life.alive then
				break
			end
			if life.age >= 12 and not life.flags.world_rewritten then
				local orbWaits = isOrb(life.pending)
				for _, id in life.queue do
					orbWaits = orbWaits or isOrb(id)
				end
				if not (life.flags.licensed or HW.canLicence(sim, life) or orbWaits or (life.year or 0) < 1) then
					table.insert(stuck, string.format("life %d, age %d, year %s, form %s, aw_done %s", i, life.age, tostring(life.year), tostring(life.form), tostring(life.flags.aw_done)))
				end
				if HW.canLicence(sim, life) and life.age >= pressAt then
					local logs = #life.log
					local okL = HW.getLicence(sim, life, sim.newReport())
					if okL and life.flags.licensed and not life.flags.unregistered and not HW.canLicence(sim, life) and #life.log > logs and HW.cityClosed(sim, life) == nil then
						byButton += 1
						got = true
					else
						table.insert(unasked, string.format("life %d: the button at %d did nothing", i, life.age))
					end
				end
			end
		end
		if letters > 0 and kind == "later" then
			table.insert(twice, tostring(i))
		end
		if wasRanked and got then
			byKind[kind] += 1
		end
	end
	local at = {}
	for a, n in ages do
		table.insert(at, { a, n })
	end
	table.sort(at, function(x, y)
		return x[1] < y[1]
	end)
	local words = {}
	for _, r in at do
		table.insert(words, r[1] .. ":" .. r[2])
	end
	print("        read by the orb at (age:lives) " .. table.concat(words, " "))
	check(ranked >= N * 0.9 and #unasked == 0, string.format("%d awakened: %d licensed in the card that read them, %d by GET MY LICENCE", ranked, inCard, byButton), table.concat(unasked, "; "))
	check(byKind.yes + byKind.other + byKind.later >= ranked - 5 and byKind.later > N * 0.25, "every one of them ended up licensed (those few who died first aside)", string.format("%d + %d + %d of %d", byKind.yes, byKind.other, byKind.later, ranked))
	check((ages[12] or 0) == ranked, "every one of them at twelve, whenever they were born", table.concat(words, " "))
	check(#stuck == 0, "nobody is stuck: a licence, a button or a Rank Day card, every year from 12", #stuck .. ": " .. table.concat(stuck, "; ", 1, math.min(5, #stuck)))
	check(#early == 0, "and nobody has one before 12", table.concat(early, ", "))
	check(#twice == 0, "who said Not now isn't asked again by a letter", table.concat(twice, ", "))
end

print("4. old saves and lost cards")
do
	local function fresh(age: number): any
		local life = sim:newLife({ seed = 771, birthEra = "gate_born" })
		life.pending = nil
		life.queue = {}
		life.age = age
		life.year = 12
		return life
	end
	local life = fresh(14)
	life.form = "hunter_c"
	HW.state(life)
	life.flags.aw_done, life.flags.rank_day, life.flags.awakened, life.flags.unregistered = true, true, true, true
	check(HW.canLicence(sim, life) and sim:view(life).hw.canLicence == true, "a save of 14 with a rank and no licence has the button at once")
	local g = sim.pack.opening.nextGoal(sim, life, nil)
	check(sim:view(life).nextGoal ~= nil and (life.flags.ot_open == nil or g.action == "getLicence"), "NEXT GOAL is that button", g and g.text)
	HW.awakening(sim, life, sim.pack.hunterWorld)
	check(has(life.queue, "rd_licence"), "and the letter comes on its next birthday")
	life.queue = {}
	HW.awakening(sim, life, sim.pack.hunterWorld)
	check(not has(life.queue, "rd_licence"), "once")
	table.insert(life.queue, "rd_licence")
	check(HW.getLicence(sim, life, sim.newReport()) and not has(life.queue, "rd_licence"), "a press takes the waiting letter away")
	check(HW.getLicence(sim, life, sim.newReport()) == false, "and there's only one licence")
	local lost = fresh(13)
	lost.flags.aw_done, lost.flags.rank_day = true, true
	lost.flags["hw_on_aw_rankday_D"] = true
	check(HW.cityClosed(sim, lost) == "Answer your Rank Day card first.", "a lost Rank Day card: the door says what's missing", HW.cityClosed(sim, lost))
	HW.awakening(sim, lost, sim.pack.hunterWorld)
	check(lost.queue[1] == "aw_rankday_D", "and the card comes back, with the rank it had", lost.queue[1])
	local kid = fresh(11)
	kid.form = "hunter_e"
	check(not HW.canLicence(sim, kid) and HW.getLicence(sim, kid, sim.newReport()) == false, "eleven is too young")
	local quiet = fresh(20)
	quiet.form = "hunter_e"
	quiet.flags.world_rewritten = true
	check(not HW.canLicence(sim, quiet), "and a world without Gates has no licence to give")
end

print(if failures == 0 then "licence_check: all ok" else string.format("licence_check: %d FAILED", failures))
process.exit(if failures == 0 then 0 else 1)
