--[[
	A CHILDHOOD YOU PLAY (docs/EARLY_MID.md part 1): the three walked moments, at five, eight and eleven.
		lune run tests/childhood_check          everything, about a minute
		lune run tests/childhood_check rules    lives year by year: dealt, answered like cards, remembered, 28 plain cards at most
		lune run tests/childhood_check places   every street stands, and every ending can be reached on foot and only there
		lune run tests/childhood_check play     the real server and client: walked, skipped, read, left in the middle
]]
local process = require("@lune/process")
local what = process.args[1] or "all"
local fails = 0
local function check(ok: any, words: string, detail: any?)
	fails += if ok then 0 else 1
	print((if ok then "  ok    " else "  FAIL  ") .. words .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end
local MOMENTS = { { "street", 5 }, { "siren", 8 }, { "race", 11 } }

if what == "all" or what == "rules" then
	local V = require("./variety_lib")
	local Loader = require("./loader")
	local ctx = V.boot()
	local sim, pack = ctx.sim, ctx.pack
	local HW = ctx.Engine.HunterWorld
	local kid = pack.childhood
	local Plays = kid.plays
	print("RULES")
	-- 1. the data: every play has its card, its endings, its people and its spots
	local bad = {}
	for id, play in Plays.byId do
		local e = sim.eventsById[id]
		if not e then
			table.insert(bad, id .. ": no card")
		elseif #e.choices ~= #play.ends then
			table.insert(bad, id .. ": " .. #e.choices .. " choices, " .. #play.ends .. " endings")
		elseif #play.ends[#play.ends] ~= 0 then
			table.insert(bad, id .. ": its last ending asks for something")
		end
		for _, keys in play.ends do
			for _, k in keys do
				if not play.marks[k] then
					table.insert(bad, id .. ": no mark " .. k)
				end
			end
		end
	end
	check(#bad == 0, "every play has a card with as many choices as it has endings", table.concat(bad, "; "))
	for _, m in MOMENTS do
		check(#Plays[m[1]] >= 3, string.format("%d versions of %s", #Plays[m[1]], m[1]))
	end

	-- 2. lives, year by year. n: which ending is taken, in turn
	local LIVES = tonumber(process.args[2]) or 36
	local had, versions, plain, most, hunter, wrong, undone = 0, {}, 0, 0, {}, {}, {}
	local notes, back, said = 0, {}, 0
	for i = 1, LIVES do
		local life = V.startLife(ctx, V.newProfile("Yoon"), 61000 + i * 37, { birthEra = ({ "under", "first_gen", "gate_year" })[i % 3 + 1] })
		local cards = 0
		local function clear()
			for _ = 1, 30 do
				local id = life.pending
				if not id then
					return
				end
				local play = Plays.byId[id]
				local v = sim:view(life)
				local n = nil
				if play then
					had += 1
					versions[id] = (versions[id] or 0) + 1
					local w = v.pending.walk
					-- (the siren needs Gates: somebody born before them waits for it, up to ten)
					local late = life.age - kid.AGES[play.moment]
					if not w or w.moment ~= play.moment or w.age ~= life.age or late < 0 or late > (if play.moment == "siren" then 2 else 0) then
						table.insert(wrong, id .. " has no walk, at " .. life.age)
					end
					for key, p in (w and w.people) or {} do
						if type(p.name) ~= "string" or p.name == "" or string.find(p.name, "{", 1, true) then
							table.insert(wrong, id .. ": nobody is " .. key)
						end
					end
					if string.find(v.pending.text, "{", 1, true) then
						table.insert(wrong, id .. ": " .. v.pending.text)
					end
					n = (i + life.age) % #play.ends + 1
				else
					if life.age < 12 then
						cards += 1
					end
					local text = v.pending and v.pending.text or ""
					if string.find(text, "day of the siren", 1, true) then
						notes += 1
					end
					for _, c in (v.pending and v.pending.choices) or {} do
						if c.enabled then
							n = n or c.index
						end
					end
				end
				if not n or not sim:choose(life, n) then
					life.pending = nil
				end
				if play then
					local d = kid.did(life, play.moment)
					if not d or d.n ~= n or d.age ~= life.age then
						table.insert(undone, id)
					end
				end
				if life.battle then
					Loader.finishBattle(sim, life)
				end
				if life.run then
					Loader.finishRun(sim, life)
				end
				life.duel = nil
			end
		end
		clear()
		while life.alive and life.age < 12 do
			life.stats.vitality = math.max(life.stats.vitality, 60)
			Loader.ageUp(sim, life)
			if life.age < 12 and (HW.playerRank(sim, life) > 0 or life.flags.licensed or life.flags.awakened or life.battle) then
				table.insert(hunter, life.age)
			end
			clear()
		end
		plain += cards
		most = math.max(most, cards)
		for _, m in MOMENTS do
			if life.alive and not kid.did(life, m[1]) and not (m[1] == "siren" and (life.year or 0) < 2) then
				table.insert(wrong, "no " .. m[1] .. " in life " .. i)
			end
		end
		if i <= 14 then
			-- (what comes back, later)
			while life.alive and life.age < 24 do
				life.stats.vitality = math.max(life.stats.vitality, 70)
				Loader.ageUp(sim, life)
				if life.pending and string.sub(life.pending, 1, 8) == "ch_echo_" then
					back[life.pending] = (back[life.pending] or 0) + 1
				end
				clear()
			end
		end
		for _, role in { "pal", "rival" } do
			local rel = pack.lifeStory.cast(sim, life, role)
			local n, text = nil, nil
			if rel then
				n, text = pack.lifeStreet.line(life, role, rel)
			end
			if n and pack.lifeStreet.SAY[role][n][1].kid then
				said += 1
				if string.find(text, "{", 1, true) then
					table.insert(wrong, text)
				end
			end
		end
	end
	check(had >= LIVES * 3 - 2, string.format("three moments in each of %d lives (%d in all)", LIVES, had), had)
	check(#wrong == 0, "each at its age, with this life's own people in it", wrong[1])
	local seen = 0
	for _ in versions do
		seen += 1
	end
	check(seen >= 8, string.format("%d of the 9 versions were dealt", seen))
	check(#undone == 0, "what you did is on the life", undone[1])
	check(#hunter == 0, "nothing of a Hunter before twelve", hunter[1])
	check(plain / LIVES <= 28, string.format("%.1f plain cards before twelve, a life (%d at most in one)", plain / LIVES, most))
	check(notes > LIVES * 0.5, "whoever came for you says so on Rank Day", notes)
	local e = 0
	for _, c in back do
		e += c
	end
	check(e >= math.min(14, LIVES) * 0.8, string.format("%d cards about it, years later, in %d lives", e, math.min(14, LIVES)))
	check(said >= LIVES, "the friend and the rival talk about it", said)

	-- 3. an old save: a life that began before there was any of this
	local life = V.startLife(ctx, V.newProfile("Yoon"), 999, {})
	life.kid, life.pending, life.queue = nil, nil, {}
	life.age = 12
	local ok, why = pcall(function()
		sim:view(life)
		for _ = 1, 6 do
			for _ = 1, 20 do
				if not life.pending then
					break
				end
				if not sim:choose(life, 1) then
					life.pending = nil
				end
			end
			Loader.ageUp(sim, life)
		end
	end)
	check(ok and kid.did(life, "siren") == nil, "an old save goes on, without what it never had", why)
	life.kid = "?"
	check(pcall(kid.state, life) and type(life.kid) == "table", "and a broken one is mended")
end

if fails > 0 then
	print("childhood_check: " .. fails .. " FAILED")
	process.exit(1)
end
print("childhood_check: all good")
