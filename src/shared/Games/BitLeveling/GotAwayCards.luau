--[[
	THE ONE THAT GOT AWAY, IN YOUR LIFE (BitLeveling, ORIGINAL GAME CONTENT): the two cards it has (GotAwayTales' words),
	the Gates behind them, and what a life remembers of it.

		ga_c_<id>     C-rank: it has somebody of yours. Go now, alone (they are at the end, and there is a clock); get
		              help first (two who met it are at your side, a shorter clock, and nobody is lost if you fall); or
		              give it what it wants (they walk free at the first door, and it is stronger at its den)
		ga_den_<id>   B-rank: its den, the last time

		Cards.cards, Cards.gates         Events/GotAway_Cards and Spec.storyDungeons read them
		Cards.install(pack, GA)          pack.gotAway gets: year (Carnival's way: LifeStory.year), person, over
		pack.gotAway.over(sim, life, stage, out, report)     a meeting's end, on the life side. stage "c": out = { won, late,
		                                 how }; "b": out = { fin }. Returns what was said
]]
local Tales = require(script.Parent:WaitForChild("GotAwayTales")) :: any
local Who = require(script.Parent:WaitForChild("GotAwayWho")) :: any
local K = require(script.Parent:WaitForChild("LifeStoryKit")) :: any

local Cards: any = { cards = {}, gates = {}, TALES = Tales }
-- where each of them lives, and the picture on its cards
Cards.PLACE = {
	latchkey = { theme = "manor", art = "night", door = "empty_lot" }, threecount = { theme = "colosseum", art = "home", door = "gate_street" },
	thankyou = { theme = "market", art = "home", door = "street" }, shears = { theme = "hive", art = "underpass", door = "underpass" },
	sayagain = { theme = "roost", art = "night", door = "rooftop" }, doorstep = { theme = "giant", art = "street", door = "park" },
	sevenlights = { theme = "snowfield", art = "night", door = "street" }, raincoat = { theme = "drowned", art = "home", door = "gate_street" },
	nobody = { theme = "citadel", art = "home", door = "street" }, tumbledown = { theme = "toybox", art = "street", door = "theater" },
	nib = { theme = "fort", art = "street", door = "market" }, sunday = { theme = "burrows", art = "home", door = "park" },
}
local FOE = { [3] = { "orc_warlord", "elf_huntmaster" }, [4] = { "wraith_lord", "forge_lord" } }
Cards.WAYS = { "run", "team", "trade" }

local function mine(text: string): string
	return (string.gsub(string.gsub(text, "{who}", "{gaWho}"), "{thing}", "{gaThing}"))
end
local function gate(id: string, stage: string, way: string?, title: string, halls: { any }): any
	local rooms = {}
	for _, h in halls do
		table.insert(rooms, { name = h[1], count = h[2] })
	end
	return {
		theme = Cards.PLACE[id].theme, title = title, bossName = Who.byId[id].name, bossTitle = Who.byId[id].title, bossKind = Who.byId[id].kind, bossScale = Who.byId[id].size[if stage == "c" then 3 else 4],
		away = { stage = stage, how = way, id = id }, rooms = rooms, beats = {}, safe = true, -- (whoever falls is pulled out alive: what is lost here is somebody else)
	}
end

for _, w in Who.LIST do
	local t, place = Tales[w.id], Cards.PLACE[w.id]
	local function go(label: string, hint: string, story: string, rank: number, monster: any): (any, any)
		return { label, false, hint }, {
			go = true, say = true, halls = if rank == 3 then { "halls_c", "halls_c" } else { "halls_b" }, battle = FOE[rank], stageName = "What lives round here", clash = monster(rank), story = story,
			win = { log = "You got to the end of it.", setFlags = { "ga_" .. (if rank == 3 then "c" else "b") .. "_won" } },
			lose = { log = if rank == 3 then w.name .. " was too much for you today." else w.name .. " let you go. It wants you to come back.", setFlags = { "ga_" .. (if rank == 3 then "c" else "b") .. "_lost" } },
			fled = { log = "You turned round and ran, and nothing ran after you.", setFlags = { "ga_" .. (if rank == 3 then "c" else "b") .. "_lost" } },
		}
	end
	Cards["make_" .. w.id] = function(C: any): { any }
		local function monster(rank: number): any
			return C.monster(rank, 0.85)
		end
		local rows, extra = {}, {}
		rows[1], extra[1] = go("Go after it now, alone", "You have more time. Too late, or beaten, and {gaWho} is lost.", "ga_run_" .. w.id, 3, monster)
		rows[2], extra[2] = go("Get help first", "Two come with you, and you have less time. If you fall, they bring {gaWho} home.", "ga_team_" .. w.id, 3, monster)
		rows[3], extra[3] = go(t.give[1], mine(t.give[2]), "ga_trade_" .. w.id, 3, monster)
		local a = K.card("ga_c_" .. w.id, place.art, mine(t.title), mine(t.text), rows, { choice = extra })
		a.special, a.once = "turn", false
		local den, fight = go("Go in", "Its den, B-rank. Everything it ever took is in there.", "ga_den_" .. w.id, 4, monster)
		local b = K.card("ga_den_" .. w.id, place.door, mine(t.den[1]), mine(t.den[2]), {
			den, { "Not today", { log = "You let it wait. It's good at that." }, "It will still be there next year." },
		}, { choice = { [1] = fight, [2] = { say = true } } })
		b.special, b.once = "story", false
		return { a, b }
	end
	Cards.gates["ga_run_" .. w.id] = gate(w.id, "c", "run", "After " .. w.name, { { "The First Hall", 5 }, { "The Second Hall", 5 }, { "The Last Door" } })
	Cards.gates["ga_team_" .. w.id] = gate(w.id, "c", "team", "After " .. w.name, { { "The First Hall", 5 }, { "The Second Hall", 5 }, { "The Last Door" } })
	Cards.gates["ga_trade_" .. w.id] = gate(w.id, "c", "trade", "After " .. w.name, { { "The First Hall", 5 }, { "The Second Hall", 5 }, { "The Last Door" } })
	Cards.gates["ga_den_" .. w.id] = gate(w.id, "b", nil, t.den[3], { { "The Way In", 7 }, { t.den[3] } })
end
-- (the cards, for Events/GotAway_Cards: the chapters' kit is an event file's own, so it is handed over)
function Cards.build(C: any): { any }
	local out = {}
	for _, w in Who.LIST do
		for _, card in Cards["make_" .. w.id](C) do
			table.insert(out, card)
		end
	end
	return out
end

-- ── the life side ──
local KIN = { friend = 5, best_friend = 6, partner = 5, spouse = 5, sibling = 4, mentor = 4, rival = 3, parent = 2, grandparent = 1, coworker = 1, classmate = 2, acquaintance = 1 }
function Cards.install(pack: any, GA: any)
	local Property = require(script.Parent:WaitForChild("Property")) :: any
	pack.gotAway = GA
	GA.Tales, GA.Cards = Tales, Cards
	function GA.tale(life: any): any
		return Tales[GA.of(life).id]
	end
	function GA.cardId(life: any, stage: string): string
		return (if stage == "c" then "ga_c_" else "ga_den_") .. GA.of(life).id
	end
	local function relOf(life: any): any
		local want = life.ga and life.ga.rel
		for _, rel in want and life.relations or {} do
			if rel.id == want then
				return rel
			end
		end
		return nil
	end
	GA.relOf = relOf
	-- HOW DANGEROUS IT IS, on the button: what tools/got_away_table measured for a typical Hunter of that rank on Medium
	-- (after it alone about a Health bar, with help a third less, its den one and a half), one step up or down for the
	-- difficulty, for each rank you are over or under it, and for a weapon two grades under it
	function GA.threat(sim: any, life: any, story: string): number?
		local def = Cards.gates[story]
		local away = def and def.away
		if not away then
			return nil
		end
		local gate = if away.stage == "c" then 3 else 4
		local form = pack.forms and pack.forms[life.form or ""]
		local rank = (form and form.hunterRank) or 0
		local gear = life.gear and pack.gear and pack.gear[life.gear.weapon]
		local grade = gear and gear.weapon and gear.weapon.grade or 1
		local level = if away.how == "team" then 2 else 3
		level += ({ easy = -1, extreme = 1 })[life.difficulty or ""] or 0
		level += math.clamp(gate - rank, -2, 2) + (if grade <= gate - 2 then 1 else 0)
		return math.clamp(level, 1, 5)
	end
	-- who it goes for: whoever is closest of those who can look after themselves (nobody small, no real player, nobody
	-- another story still needs)
	function GA.person(sim: any, life: any): any
		local now = relOf(life)
		if now and now.alive then
			return now
		end
		local best, score = nil, 0
		for _, rel in life.relations do
			local k = KIN[rel.kind]
			if rel.alive and k and rel.userId == nil and (rel.age or 0) >= 10 and not rel.hold and not (type(rel.spared) == "number" and life.age < rel.spared) and rel.jail == nil then
				local s = k * 20 + (tonumber(rel.bond) or 40)
				if s > score then
					best, score = rel, s
				end
			end
		end
		if not best then
			best = sim:addRelation(life, { kind = "friend", bond = 55 })
			best.metAt = life.age
		end
		GA.state(life).rel = best.id
		return best
	end
	local function page(sim: any, life: any, text: string)
		local story = pack.lifeStory
		if story and story.page then
			story.page(sim, life, text)
		end
	end

	-- is one of its cards due? "c", "b" or nil
	function GA.card(sim: any, life: any): string?
		local ga = life.ga
		if type(ga) ~= "table" or ga.fin or not life.alive or (life.age or 0) < 14 or not life.flags.licensed or life.flags.world_rewritten then
			return nil
		end
		local form = pack.forms[life.form or ""]
		local rank = form and tonumber(form.hunterRank) or 0
		local met = tonumber(ga.met) or 0
		local gates = if pack.opening and pack.opening.gatesCleared then pack.opening.gatesCleared(life) else 0
		if gates < (tonumber(ga.next) or 0) then
			return nil
		elseif met >= 3 and rank >= 4 then
			return "b"
		elseif met >= 1 and met < 3 and rank >= 3 then
			return "c"
		end
		return nil
	end
	-- once a year: what a Gate fought in turns came to, and the next card
	function GA.year(sim: any, life: any, report: any)
		local ga = life.ga
		if type(ga) ~= "table" or not life.alive then
			return
		end
		local f = life.flags
		if (f.ga_c_won or f.ga_c_lost) and (ga.met or 0) < 3 then
			GA.over(sim, life, "c", { won = f.ga_c_won == true, how = ga.c or "team" }, report)
		elseif f.ga_b_won and not ga.fin then
			GA.over(sim, life, "b", { fin = "ended" }, report)
		end
		f.ga_c_won, f.ga_c_lost, f.ga_b_won, f.ga_b_lost = nil, nil, nil, nil
		local due = GA.card(sim, life)
		if not due then
			return
		end
		GA.person(sim, life)
		local id = GA.cardId(life, due)
		if life.pending == id or table.find(life.queue, id) then
			return
		end
		for _, s in life.scheduled do
			if s.event == id then
				return
			end
		end
		table.insert(life.scheduled, { event = id, age = life.age })
	end

	-- a meeting on the life side is over
	function GA.over(sim: any, life: any, stage: string, out: any, report: any): { any }
		local ga, row, t = GA.state(life), GA.of(life), GA.tale(life)
		local said = {}
		local function fill(s: string): string
			local rel = relOf(life)
			return GA.fill(s, ga, { who = rel and rel.first or "your friend", you = tostring(life.first or "you") })
		end
		if stage == "c" then
			local rel = GA.person(sim, life)
			ga.met, ga.c, ga.sign = 3, out.how or "run", nil
			ga.felled = not out.won or nil
			local lost = ga.c == "run" and (out.late or not out.won) or (ga.c == "team" and out.late == true)
			if lost then
				ga.lost = rel.first
				local extra = {}
				sim:relationDied(life, rel, extra, fill(t.lost))
				for _, e in extra do
					if report then
						sim:push(life, report, e)
					end
					table.insert(said, e.text)
				end
				page(sim, life, fill(t.lost))
				sim:highlight(life, string.format("%s took %s, and you were too late", row.name, rel.first))
			else
				ga.saved = rel.first
				rel.bond = math.clamp((tonumber(rel.bond) or 50) + 18, 0, 100)
				local line = if ga.c == "trade" then string.format("You gave %s what it wanted, and %s came home.", row.name, rel.first) else string.format("%s took %s. You went in after them, and brought them home.", row.name, rel.first)
				page(sim, life, line)
				sim:highlight(life, line)
				table.insert(said, line)
			end
			GA.rest(ga, if pack.opening then pack.opening.gatesCleared(life) else 0)
		elseif stage == "b" and out.fin then
			ga.met, ga.fin, ga.felled = 4, out.fin, nil
			ga.back = true
			local words = if out.fin == "ended" then t.ended elseif out.fin == "freed" then t.freed else row.third.done
			page(sim, life, fill(words))
			sim:highlight(life, if out.fin == "ended" then "You ended it with " .. row.name elseif out.fin == "freed" then "You let " .. row.name .. " go" else row.third.text .. ": how it ended with " .. row.name)
			table.insert(said, fill(words))
			life.flags["title_ga_" .. out.fin] = true
			pcall(Property.trophy, life, row.kind)
			local extra = {}
			if sim.pack.gear then
				local id = GA.weaponId(t.weapon.id)
				if id and not table.find(life.stash or {}, id) and not (life.gear and life.gear.weapon == id) then
					local ok = sim:giveGear(life, id, extra)
					if ok == false then
						-- (no room in the bag: it waits, with the year)
						ga.owed = id
					end
				end
				-- (no hand for it? Somebody else's lies in the same heap: an ordinary one of your class and this rank)
				local Weapons = require(script.Parent.Parent.Parent:WaitForChild("Hunter"):WaitForChild("Weapons")) :: any
				local class = (require(script.Parent:WaitForChild("Crafting")) :: any).classOf(life)
				if class and Weapons.byId[t.weapon.id].class ~= class then
					local base = Weapons.roll(4, function(n: number): number
						return math.random(1, n)
					end, math.random, { class = class, exact = true })
					if base then
						sim:giveGear(life, Weapons.gearId(base, 1, false), extra)
					end
				end
			end
			for _, e in extra do
				table.insert(said, e.text)
			end
			if life.gw then
				local HW = require(script.Parent.Parent.Parent:WaitForChild("Engine"):WaitForChild("HunterWorld")) :: any
				pcall(HW.addNews, life, "local", string.format("%s hasn't been seen since %s went into its den.", row.name, tostring(life.first)), "good")
			end
		elseif stage == "b" then
			ga.tries = (tonumber(ga.tries) or 0) + 1
			ga.felled = true
			ga.next = 0
		end
		return said
	end
	-- the weapon it leaves is a fine one, always (two stars, never shiny): what it is worth is its name
	function GA.weaponId(base: string): string?
		local Weapons = require(script.Parent.Parent.Parent:WaitForChild("Hunter"):WaitForChild("Weapons")) :: any
		return if Weapons.byId[base] then Weapons.gearId(base, 2, false) else nil
	end

	-- the words on its cards
	local variety = pack.variety
	if variety then
		local merged = table.clone(variety.TOKENS or {})
		merged.gaWho, merged.gaThing = 1, 1
		variety.TOKENS = merged
		local tokens = variety.tokens
		variety.tokens = function(sim: any, life: any, ctx: any, text: string?)
			tokens(sim, life, ctx, text)
			if text == nil or string.find(text, "{ga", 1, true) then
				local rel = relOf(life)
				ctx.gaWho = rel and rel.first or "your friend"
				ctx.gaThing = GA.thing(life.ga or {})
			end
		end
	end
	local story = pack.lifeStory
	if story then
		local year = story.year
		story.year = function(sim: any, life: any, report: any, ...)
			local ok, err = pcall(GA.year, sim, life, report)
			if not ok then
				warn("[GotAway] the year: " .. tostring(err))
			end
			return year(sim, life, report, ...)
		end
	end
end

return Cards
