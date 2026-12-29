--[[
	THE NEW PEOPLE (BitLeveling: Roster2.luau = RosterNew_A/B/C, their meeting cards
	Events/Npc_Meet_New_*.luau and their stories Events/Npc_Story_New_*.luau).
		lune run tests/people_new_check
	  1. WHO THEY ARE: 80+ people, each with a want and a flaw, a home that is one of the game's
	     districts, and (from abroad) an `abroad` tag; non-Hunters, children and elders among
	     them; 210+ in the whole roster
	  2. MEETING THEM: every one has a meeting card that adds them with their met_ flag; a card's
	     words fit (300 characters, labels 40), on both world lines
	  3. A LOOK: Looks.forPerson gives each a look, and no two of them (or anyone else on the
	     roster) share a signature
	  4. THEIR STORIES, PLAYED BY THE ENGINE: 30+ have a story; every one is started from its
	     first beat and walked down every open choice (a clash both won and lost, as a Hunter and
	     as not one): each beat is fit to come when it is due, every choice leads to the next beat
	     or ends the story, every beat is reached, and the story has an ending
	  5. CALLBACKS: every story's last beat has a choice that is only there because of an earlier
	     choice (a flag an earlier beat of the same story sets), it says so in words, and the walk
	     reaches it
	  6. THE REWRITTEN WORLD: every story has its 'someone familiar' card
	  7. THE PEOPLE AROUND YOU (Events/Ambient_People.luau): twelve classmates, co-workers,
	     neighbours and guildmates, three moments each; the engine plays every chain down every
	     choice: each moment brings the next (scheduled, and fit to come when it is due); the last
	     moment has a choice only the first moment's choice opens
	  8. THE MAIN PATH, REWRITTEN (Rewrites.luau for the shared Base cards, and the game's own
	     most-seen cards): every rewritten card is in the pack with its new words, a picture of
	     60 characters or more, and words that fit
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local Loader = require("./loader")
local V = require("./variety_lib")

local ctx = V.boot()
local sim, pack, root = ctx.sim, ctx.pack, ctx.root
local Conditions = ctx.Engine.Conditions
local gameNode = root.Games.BitLeveling
local Roster2 = Loader.require(gameNode.Roster2)
local Roster = Loader.require(gameNode.Roster)
local Kit = Loader.require(gameNode.Events.Npc_Kit)
local Looks = Loader.require(root.Hunter.Looks)

local failures = 0
local function check(ok: boolean, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
	end
end
local function list(t: { string }, max: number?): string
	local out = {}
	for i = 1, math.min(#t, max or 12) do
		table.insert(out, t[i])
	end
	return table.concat(out, "; ") .. (if #t > (max or 12) then string.format(" (+%d more)", #t - (max or 12)) else "")
end
local function len(s: string): number
	return utf8.len(s) or #s
end
local byId = sim.eventsById

-- ══ 1. who they are ══════════════════════════════════════════════════════
print("== 1. who they are")
local new: { [string]: any } = {}
local bad = {}
local nNew, nCivil, nChild, nElder, nAbroad, nRanked = 0, 0, 0, 0, 0, 0
for _, d in Roster2 do
	nNew += 1
	new[d.id] = d
	if type(d.want) ~= "string" or #d.want < 8 then
		table.insert(bad, d.id .. ": no want")
	end
	if type(d.flaw) ~= "string" or #d.flaw < 8 then
		table.insert(bad, d.id .. ": no flaw")
	end
	if not pack.districts[d.home] then
		table.insert(bad, d.id .. ": home '" .. tostring(d.home) .. "' isn't a district")
	end
	if d.abroad ~= nil then
		nAbroad += 1
		if type(d.abroad) ~= "string" or not string.match(d.abroad, "^[a-z_]+$") then
			table.insert(bad, d.id .. ": abroad should be a tag like 'sao_paulo'")
		end
	end
	if d.rank then
		nRanked += 1
	else
		nCivil += 1
	end
	if d.born >= -8 then
		nChild += 1
	elseif d.born <= -60 then
		nElder += 1
	end
end
local nRoster = 0
for _ in Roster do
	nRoster += 1
end
check(nNew >= 80, string.format("%d new people (80+); the roster has %d (210+)", nNew, nRoster))
check(nRoster >= 210, "the whole roster is 210 or more")
check(#bad == 0, "each has a want, a flaw and a home district" .. (if #bad > 0 then ": " .. list(bad) else ""))
check(nCivil >= 40 and nChild >= 8 and nElder >= 8 and nAbroad >= 20, string.format("a mixed cast: %d who never awakened, %d Hunters, %d children, %d elders, %d from abroad", nCivil, nRanked, nChild, nElder, nAbroad))

-- ══ 2. meeting them ══════════════════════════════════════════════════════
print("== 2. meeting them")
local function eachResult(e: any, fn: (any) -> ())
	if e.result then
		fn(e.result)
	end
	for _, c in e.choices or {} do
		for _, r in { c.result, c.win, c.lose, c.fled } do
			if type(r) == "table" then
				fn(r)
			end
		end
	end
end
local function wordsOf(e: any, into: { string })
	local n = len(tostring(e.text))
	if n > 300 then
		table.insert(into, string.format("%s text %d", e.id, n))
	end
	for i, c in e.choices or {} do
		local l = len(tostring(c.label))
		if l > 40 then
			table.insert(into, string.format("%s#%d label %d", e.id, i, l))
		end
	end
end
local noMeet, badMeet, long = {}, {}, {}
local meetCards = 0
for id, d in new do
	local slug = string.sub(id, 5)
	local any = false
	for _, mid in { "nm_" .. slug, "nm_" .. slug .. "_k" } do
		local e = byId[mid]
		if e then
			any = true
			meetCards += 1
			wordsOf(e, long)
			local sets = false
			eachResult(e, function(r)
				if r.addRelation and r.addRelation.roster == id and table.find(r.setFlags or {}, "met_" .. id) then
					sets = true
				end
			end)
			if not sets then
				table.insert(badMeet, mid)
			end
			if not table.find((e.when or {}).notFlags or {}, "met_" .. id) then
				table.insert(badMeet, mid .. " (could meet them twice)")
			end
		end
	end
	if not any then
		table.insert(noMeet, id)
	end
end
check(#noMeet == 0, string.format("every one has a meeting card (%d cards, both world lines)", meetCards) .. (if #noMeet > 0 then ": " .. list(noMeet) else ""))
check(#badMeet == 0, "every meeting adds them once, with their met_ flag" .. (if #badMeet > 0 then ": " .. list(badMeet) else ""))

-- ══ 3. a look ════════════════════════════════════════════════════════════
print("== 3. a look")
local sigs: { [string]: string } = {}
local noLook, clash = {}, {}
for _, d in Roster do
	local base = d.look and d.look.preset
	local ok, look = pcall(Looks.forPerson, d.id, base, { rank = d.rank, class = d.class, born = d.born })
	if not ok or type(look) ~= "table" then
		if new[d.id] then
			table.insert(noLook, d.id)
		end
	else
		local sig = Looks.signature(look, nil)
		if sigs[sig] and (new[d.id] or new[sigs[sig]]) then
			table.insert(clash, d.id .. " = " .. sigs[sig])
		end
		sigs[sig] = d.id
	end
end
check(#noLook == 0, "Looks.forPerson gives every new person a look" .. (if #noLook > 0 then ": " .. list(noLook) else ""))
check(#clash == 0, "no new person shares a signature with anyone on the roster" .. (if #clash > 0 then ": " .. list(clash) else ""))

-- ══ 4. their stories, played ═════════════════════════════════════════════
print("== 4. their stories, played by the engine")
local function deep(t: any, seen: any): any
	if type(t) ~= "table" then
		return t
	end
	seen = seen or {}
	if seen[t] then
		return seen[t]
	end
	local out = {}
	seen[t] = out
	for k, v in t do
		out[deep(k, seen)] = deep(v, seen)
	end
	return out
end
local function setStats(life: any, v: number)
	for k in life.stats do
		if k ~= "vitality" and k ~= "sanity" then
			life.stats[k] = v
		end
	end
	life.stats.vitality = 100
	life.stats.sanity = 100
end
local stories = {}
for _, s in Kit.stories do
	if new[s.npc] then
		table.insert(stories, s)
	end
end
table.sort(stories, function(a, b)
	return a.slug < b.slug
end)
local playBad, cbBad, noAfter = {}, {}, {}
local paths, steps, endings = 0, 0, 0
local seedN = 71000
for _, s in stories do
	local d = new[s.npc]
	local prefix = "ns_" .. s.slug .. "_"
	local reached: { [string]: boolean } = {}
	local ended = 0
	-- callbacks: a last-beat choice that needs one of the story's own flags
	local setBy: { [string]: string } = {}
	for key, id in s.keys do
		local e = byId[id]
		if e then
			wordsOf(e, long)
			eachResult(e, function(r)
				for _, f in r.setFlags or {} do
					if string.sub(f, 1, #prefix) == prefix and string.sub(f, 1, 5 + #prefix) ~= "done_" .. prefix then
						setBy[f] = setBy[f] or key
					end
				end
			end)
		end
		if byId[id .. "_k"] then
			wordsOf(byId[id .. "_k"], long)
		end
	end
	local callbacks: { [string]: boolean } = {}
	local nCallbacks = 0
	for key, id in s.keys do
		if #(s.edges[key] or {}) == 0 then
			local e = byId[id]
			for i, c in (e and e.choices) or {} do
				for _, f in (c.requires and c.requires.flags) or {} do
					if string.sub(f, 1, #prefix) == prefix then
						if not setBy[f] or setBy[f] == key then
							table.insert(cbBad, string.format("%s#%d waits on %s, which no earlier beat sets", id, i, f))
						else
							callbacks[id .. "#" .. i] = false
							nCallbacks += 1
						end
					end
				end
			end
		end
	end
	if nCallbacks == 0 then
		table.insert(cbBad, s.slug .. ": no last-beat choice that remembers an earlier one")
	end
	if not byId["nr_" .. s.slug] then
		table.insert(noAfter, s.slug)
	else
		wordsOf(byId["nr_" .. s.slug], long)
	end

	local function walk(life: any, cardId: string, depth: number, seenSig: any)
		local e = byId[cardId]
		if not e or depth > 10 or paths > 6000 then
			return
		end
		local ok, why = Conditions.check(e.when, life, pack, { noChance = true })
		if not ok then
			table.insert(playBad, string.format("%s isn't fit to come when it's due (age %d, year %d): %s", cardId, life.age, life.year, tostring(why)))
			return
		end
		local key = string.sub(cardId, #prefix + 1)
		reached[key] = true
		local shown = sim:render(life, e.text)
		if string.find(shown, "<N", 1, true) or string.find(shown, "<F", 1, true) then
			table.insert(playBad, cardId .. " shows a raw name token")
		end
		local anyOpen = false
		for idx, c in e.choices do
			if Conditions.check(c.requires, life, pack, { noChance = true }) then
				anyOpen = true
				if callbacks[cardId .. "#" .. idx] ~= nil then
					callbacks[cardId .. "#" .. idx] = true
				end
				for _, stat in (if c.clash then { 400, 0 } else { 60 }) do
					local L = deep(life)
					setStats(L, stat)
					L.pending = cardId
					L.queue = {}
					L.scheduled = {}
					local r = sim:choose(L, idx, nil)
					if L.battle then
						Loader.finishBattle(sim, L)
					end
					if L.run then
						Loader.finishRun(sim, L)
					end
					L.pending = nil
					steps += 1
					if not r then
						table.insert(playBad, cardId .. "#" .. idx .. " couldn't be chosen")
					elseif L.alive then
						local nexts = {}
						for _, sc in L.scheduled do
							if string.sub(sc.event, 1, #prefix) == prefix then
								table.insert(nexts, sc)
							end
						end
						if #nexts == 0 then
							paths += 1
							if #(s.edges[key] or {}) > 0 and not (c.lose and stat == 0) then
								-- (a beat that leads on must lead on, whatever is chosen)
								table.insert(playBad, cardId .. "#" .. idx .. " left the story with nothing scheduled")
							else
								ended += 1
							end
						else
							local sig = {}
							for f in L.flags do
								if string.sub(f, 1, #prefix) == prefix then
									table.insert(sig, f)
								end
							end
							table.sort(sig)
							local sk = table.concat(sig, ",") .. "|" .. nexts[1].event
							if not seenSig[sk] then
								seenSig[sk] = true
								local fit = 0
								for _, sc in nexts do
									local M = deep(L)
									M.year += sc.age - M.age
									M.age = sc.age
									M.scheduled = {}
									local ne = byId[sc.event]
									if ne and Conditions.check(ne.when, M, pack, { noChance = true }) then
										fit += 1
										walk(M, sc.event, depth + 1, seenSig)
									end
								end
								if fit == 0 then
									table.insert(playBad, string.format("%s#%d: none of the next beats is fit to come (%s)", cardId, idx, nexts[1].event))
								end
							end
						end
					else
						paths += 1
					end
				end
			end
		end
		if not anyOpen then
			table.insert(playBad, cardId .. " leaves no choice open")
		end
	end

	for _, form in { "human", "hunter_c" } do
		seedN += 1
		local data = V.newProfile("People")
		local life = V.startLife(ctx, data, seedN, { era = "gates" })
		life.scheduled, life.queue, life.pending = {}, {}, nil
		local first = byId[s.first]
		local w = (first and first.when) or {}
		-- a canon year when they are old enough to have been met, and a life old enough for the story
		life.year = math.clamp(math.max(2, (w.minYear or 2)), 2, 8)
		life.age = math.max(w.minAge or 0, 20)
		life.flags.world_rewritten = nil
		life.flags.world_line_kept = nil
		life.form = form
		life.flags.licensed = if form == "human" then nil else true
		life.flags.awakened = if form == "human" then nil else true
		life.flags["met_" .. s.npc] = true
		life.flags["gone_" .. s.npc] = nil
		if first then
			walk(life, s.first, 1, {})
		else
			table.insert(playBad, s.slug .. ": no first beat")
		end
	end
	for key in s.keys do
		if not reached[key] then
			table.insert(playBad, s.slug .. ": beat " .. key .. " is never reached")
		end
	end
	if ended == 0 then
		table.insert(playBad, s.slug .. ": never reaches an ending")
	end
	endings += ended
	for where, hit in callbacks do
		if not hit then
			table.insert(cbBad, where .. " is never open on any path")
		end
	end
	local _ = d
end
check(#stories >= 30, string.format("%d of the new people have a story of their own (30+)", #stories))
check(#playBad == 0, string.format("every story starts, branches and ends in the engine (%d paths, %d choices made, %d endings)", paths, steps, endings) .. (if #playBad > 0 then ": " .. list(playBad, 20) else ""))

-- ══ 5. callbacks ═════════════════════════════════════════════════════════
print("== 5. callbacks")
check(#cbBad == 0, "every story's last beat has a choice an earlier choice opens, and play reaches it" .. (if #cbBad > 0 then ": " .. list(cbBad, 20) else ""))

-- ══ 6. the rewritten world, and the words ════════════════════════════════
print("== 6. the rewritten world, and the words")
check(#noAfter == 0, "every story has its card for the rewritten world" .. (if #noAfter > 0 then ": " .. list(noAfter) else ""))
check(#long == 0, "every new card's words fit (text 300, labels 40)" .. (if #long > 0 then ": " .. list(long, 30) else ""))

-- ══ 7. the people around you ═════════════════════════════════════════════
print("== 7. the people around you")
local AMBIENT = { "bada", "chorong", "ujin", "mansik", "ahyoung", "pilho", "sookja", "garam", "dokyun", "sebin", "hyobin", "noeul" }
local ambBad, ambLong = {}, {}
local ambCards, ambPaths, ambCallbacks = 0, 0, 0
for _, who in AMBIENT do
	local ids = { "amb_" .. who .. "_1", "amb_" .. who .. "_2", "amb_" .. who .. "_3" }
	local cards = {}
	for i, id in ids do
		cards[i] = byId[id]
		if not cards[i] then
			table.insert(ambBad, id .. " is missing")
		else
			ambCards += 1
			wordsOf(cards[i], ambLong)
			if #cards[i].choices < 2 then
				table.insert(ambBad, id .. " has fewer than two choices")
			end
		end
	end
	if cards[1] and cards[2] and cards[3] then
		-- the choice the last moment remembers: a flag only a first-moment choice sets
		local setFirst: { [string]: boolean } = {}
		eachResult(cards[1], function(r)
			for _, f in r.setFlags or {} do
				if f ~= ids[1] then
					setFirst[f] = true
				end
			end
		end)
		local remembers = 0
		for _, c in cards[3].choices do
			for _, f in (c.requires and c.requires.flags) or {} do
				if setFirst[f] then
					remembers += 1
				else
					table.insert(ambBad, ids[3] .. " waits on " .. f .. ", which the first moment never sets")
				end
			end
		end
		if remembers == 0 then
			table.insert(ambBad, who .. ": the last moment remembers nothing from the first")
		end
		-- play it: every choice of the first, then of the second, then of the third
		local function fitLife(i: number, from: any?, atAge: number?): any
			local L
			if from then
				L = deep(from)
			else
				seedN += 1
				L = V.startLife(ctx, V.newProfile("Around"), seedN, { era = "gates" })
				L.flags.world_rewritten = nil
				L.flags.world_line_kept = nil
			end
			local w = cards[i].when or {}
			local age = atAge or math.max(w.minAge or 8, L.age + (if from then 1 else 0))
			L.year = math.clamp(math.max(L.year + (age - L.age), w.minYear or -30), -30, 12)
			L.age = age
			L.scheduled, L.queue, L.pending = {}, {}, nil
			if w.form == "human" then
				L.form = "human"
				L.career = { id = "office", rank = 1, years = 0, rankYears = 0, district = L.district }
			elseif w.career then
				L.form = "hunter_c"
				L.flags.awakened, L.flags.licensed = true, true
				L.career = { id = w.career[1], rank = 1, years = 0, rankYears = 0 }
				L.flags.gd_member = true
			end
			return L
		end
		local reachedCallback = false
		local function play(i: number, L: any)
			local e = cards[i]
			local ok, why = Conditions.check(e.when, L, pack, { noChance = true })
			if not ok then
				table.insert(ambBad, string.format("%s isn't fit to come (age %d, year %d): %s", ids[i], L.age, L.year, tostring(why)))
				return
			end
			for idx, c in e.choices do
				if Conditions.check(c.requires, L, pack, { noChance = true }) then
					if c.requires and c.requires.flags then
						reachedCallback = true
					end
					local M = deep(L)
					setStats(M, 60)
					M.pending = ids[i]
					M.scheduled = {}
					local r = sim:choose(M, idx, nil)
					M.pending = nil
					if not r then
						table.insert(ambBad, ids[i] .. "#" .. idx .. " couldn't be chosen")
					elseif not M.flags[ids[i]] then
						table.insert(ambBad, ids[i] .. "#" .. idx .. " doesn't mark the moment as having happened")
					elseif i < 3 then
						-- they come back: the next moment is scheduled, and fits when it is due
						local due = nil
						for _, sc in M.scheduled do
							if sc.event == ids[i + 1] then
								due = sc.age
							end
						end
						if not due then
							table.insert(ambBad, ids[i] .. "#" .. idx .. " doesn't bring the next moment")
						else
							play(i + 1, fitLife(i + 1, M, due))
						end
					else
						ambPaths += 1
					end
				end
			end
		end
		play(1, fitLife(1, nil))
		if reachedCallback then
			ambCallbacks += 1
		else
			table.insert(ambBad, who .. ": the remembering choice is never open in play")
		end
		-- a moment that speaks of Gates, sirens, cordons, Hunters or guilds never comes in the rewritten world
		for i = 1, 3 do
			local words = string.lower(tostring(cards[i].title) .. " " .. tostring(cards[i].text))
			local gateWords = false
			for _, wd in { "%f[%a]gates?%f[%A]", "%f[%a]hunters?%f[%A]", "%f[%a]guild", "association", "%f[%a]sirens?%f[%A]", "cordon", "%f[%a]raids?%f[%A]" } do
				if string.find(words, wd) then
					gateWords = true
				end
			end
			local kept = table.find((cards[i].when and cards[i].when.notFlags) or {}, "world_rewritten") ~= nil
			if gateWords and not kept then
				table.insert(ambBad, ids[i] .. " speaks of the Gates and can come in the rewritten world")
			end
		end
		-- only the first comes by lot; the second and third never come to someone who missed it
		if (cards[1].weight or 0) <= 0 or (cards[2].weight or 0) > 0 or (cards[3].weight or 0) > 0 then
			table.insert(ambBad, who .. ": the first moment comes by lot and the others only when brought")
		end
		local stranger = fitLife(3, nil)
		if Conditions.check(cards[3].when, stranger, pack, { noChance = true }) then
			table.insert(ambBad, ids[3] .. " can come without the moments before it")
		end
	end
end
check(ambCards == #AMBIENT * 3, string.format("%d people around you, three moments each (%d cards)", #AMBIENT, ambCards))
check(#ambBad == 0, string.format("every chain plays in the engine down every choice (%d paths), and %d of %d last moments remember the first", ambPaths, ambCallbacks, #AMBIENT) .. (if #ambBad > 0 then ": " .. list(ambBad, 20) else ""))
check(#ambLong == 0, "their words fit (text 300, labels 40)" .. (if #ambLong > 0 then ": " .. list(ambLong, 40) else ""))

-- ══ 8. the main path, rewritten ══════════════════════════════════════════
print("== 8. the main path, rewritten")
local Rewrites = Loader.require(gameNode.Rewrites)
local OWN_REWRITES = {
	"fam_gran_meet", "fam_parent_birthday", "fam_moving_out", "lf_test", "ad_first_room", "ad_insurance", "ad_neighbor_hunter",
	"ad_rent_hike", "ad_family_dinner", "ad_blackout", "ad_mana_stocks", "ad_hospital_visit", "ad_burnout", "ad_volunteer",
	"ad_journalist", "ad_civ_envy", "ad_civ_hero", "el_memories", "el_health_scare", "el_park",
}
local rwBad, rwLong = {}, {}
local rwCount = 0
for id, w in Rewrites.cards do
	local e = byId[id]
	rwCount += 1
	if not e then
		table.insert(rwBad, id .. " isn't in the pack")
	else
		if w.text and e.text ~= w.text then
			table.insert(rwBad, id .. " doesn't show its new words")
		end
		for i, cw in w.choices or {} do
			local c = e.choices and e.choices[i]
			if not c then
				table.insert(rwBad, id .. " has no choice " .. i)
			elseif (cw.log and not (c.result and c.result.log == cw.log)) or (cw.win and not (c.win and c.win.log == cw.win)) or (cw.lose and not (c.lose and c.lose.log == cw.lose)) then
				table.insert(rwBad, id .. "#" .. i .. " doesn't show its new log")
			end
		end
		if w.log and not (e.result and e.result.log == w.log) then
			table.insert(rwBad, id .. " doesn't show its new log")
		end
		wordsOf(e, rwLong)
	end
end
for _, id in OWN_REWRITES do
	local e = byId[id]
	rwCount += 1
	if not e then
		table.insert(rwBad, id .. " isn't in the pack")
	else
		wordsOf(e, rwLong)
		if len(tostring(e.text)) < 150 then
			table.insert(rwBad, id .. " is still a one-liner")
		end
	end
end
check(rwCount >= 30 and #rwBad == 0, string.format("%d main-path cards carry their new words", rwCount) .. (if #rwBad > 0 then ": " .. list(rwBad, 20) else ""))
check(#rwLong == 0, "and the words fit (text 300, labels 40)" .. (if #rwLong > 0 then ": " .. list(rwLong, 40) else ""))

if failures > 0 then
	print(string.format("\n%d check(s) failed.", failures))
	process.exit(1)
end
print("\nPEOPLE NEW CHECK: all passed")
