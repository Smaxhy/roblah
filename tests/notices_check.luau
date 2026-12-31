--!nocheck
--[[
	THE NOTICES (client/Notices): one queue for everything the game puts on the screen by itself.
	  1. its rules, one by one, on a clock the test moves
	  2. TEN BUSY MINUTES of a Hunter's evening, played twice: through the old rules (every toast,
	     banner, moment and loot plate as they were) and through the queue, in each setting; what
	     came up on the screen is counted
	  3. nothing in the client goes round it: no file but these draws a banner of its own
	  4. every "no" to your own press is seen, on the real HUD: in a street fight, in a Gate, with a
	     menu open, with one that opens or closes as you press, lying down, and in the life
		lune run tests/notices_check
]]
local process = require("@lune/process")
local Harness = require("./harness")
local Harness = require("./harness")
local fs = require("@lune/fs")
local luau = require("@lune/luau")

local fails = 0
local function check(ok, msg, detail)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end

local now = 0
local N = luau.load(fs.readFile("src/client/Notices.luau"), { debugName = "Notices" })()
N.manual = true
N.setClock(function()
	return now
end)
local fighting, plate = false, false
local card, lines, notes, most = nil, {}, {}, 0
local open = 0
N.fightWhen("test", function()
	return fighting
end)
N.draw = function(n)
	open += 1
	most = math.max(most, open)
	card = n
	local gone = false
	return { set = function(m)
		card = m
	end, close = function()
		if not gone then
			gone = true
			open -= 1
			card = nil
		end
	end }
end
N.line = function(m)
	table.insert(lines, m)
end
N.note = function(text)
	table.insert(notes, text)
end
local took = {}
N.sink = function(bag)
	if plate then
		table.insert(took, bag)
	end
	return plate
end
local function run(seconds)
	for _ = 1, math.ceil(seconds / 0.15) do
		now += 0.15
		N.step()
	end
end
local function fresh(mode)
	N.reset()
	N.setMode(mode or "important")
	fighting, plate, card, open, most = false, false, nil, 0, 0
	table.clear(lines)
	table.clear(notes)
	table.clear(took)
	now += 1000
end

print("1. the rules")
do
	fresh()
	for i = 1, 3 do
		N.send({ level = "important", text = "Thing " .. i })
	end
	check(open == 1 and N.waiting() == 2, "three at once: one shows, two wait")
	run(7)
	check(card and card.text == "Thing 2", "the next one comes when the first has gone", card and card.text)
	N.send({ level = "important", text = "Thing 2" })
	check(N.current().count == 2 and open == 1, "the same thing again is the same card with a count")
	run(20)
	N.send({ level = "important", text = "Thing 3" })
	check(open == 0, "and isn't shown again soon after it went")

	fresh()
	fighting = true
	N.send({ level = "important", key = "a", text = "Boats leave soon." })
	N.send({ level = "say", text = "It rains." })
	N.gain({ money = 3 })
	N.gain({ money = 4, xp = 60 })
	N.gain({ text = "Fireball: mastery II" })
	N.send({ level = "reply", text = "Not enough MP." })
	run(30)
	check(open == 0 and N.stats.cards == 0, "nothing comes up in a fight")
	check(#notes == 1 and notes[1] == "Not enough MP.", "why a press did nothing is a line in the fight HUD")
	fighting = false
	run(2)
	check(card ~= nil and card.level == "sum" and string.find(card.text, "+7", 1, true) and string.find(card.text, "+60 XP", 1, true) and string.find(card.text, "mastery II", 1, true), "after it: one summary, the money and the XP added up", card and card.text)
	run(6)
	check(card ~= nil and card.key == "a", "then what waited")

	-- what to do about what's in front of you (level "how"): the fight's own line while you fight, else a plain word
	fresh()
	table.clear(lines)
	fighting = true
	check(N.send({ level = "how", text = "The window turns your blow. Get behind it." }) == "fight" and lines[1] and lines[1].title == "The window turns your blow" and lines[1].sub == "Get behind it.",
		"what to do in a fight is the fight's line, the short of it big", lines[1] and lines[1].title)
	check(N.send({ level = "how", text = "The window turns your blow. Get behind it." }) == "merged" and #lines == 1, "not twice in a breath")
	run(7)
	N.send({ level = "how", text = "The window turns your blow. Get behind it." })
	check(#lines == 2, "but again when it happens again")
	run(7)
	N.send({ level = "how", tone = "danger", text = "A CALLER is in this pack. Leave it standing and more will come." })
	check(lines[3] and lines[3].rank == 2 and lines[3].sub == "Leave it standing and more will come." and N.waiting() == 0, "a danger too, at once, and never after the fight", lines[3] and lines[3].sub)
	run(7)
	N.send({ level = "how", text = "Four long beats at your feet: strike every time you see one of the rings close on you" })
	check(lines[4] and lines[4].title ~= "" and string.len(lines[4].title) <= 42, "a long line is cut where it can be", lines[4] and lines[4].title)
	check(open == 0, "and none of it was a card")
	fighting = false
	run(2)
	N.send({ level = "how", text = "Fit the pins." })
	check(card and card.text == "Fit the pins.", "out of a fight it is an ordinary word", card and card.text)

	-- a chest opened inside a Gate (all of it counts as a fight): said at once, and it stays to be read
	fresh()
	fighting = true
	N.opened({ title = "CHEST OPENED", money = 3, crystals = 2, list = { { kind = "item", name = "Frostwall Pavise", id = "x" } } })
	run(1)
	check(card ~= nil and card.title == "CHEST OPENED" and string.find(card.text, "+3", 1, true) and string.find(card.text, "+2 crystals", 1, true) and string.find(card.text, "Frostwall Pavise", 1, true) and card.gearId == "x", "a chest says what it held at once, in a fight too", card and card.text)
	run(2.5)
	check(card ~= nil, "and stays up long enough to read")
	run(3)
	check(card == nil and open == 0, "then goes")
	N.opened({})
	check(card ~= nil and card.text ~= "", "one whose list never came still says something")
	fresh()
	local film = true
	N.scene = function()
		return film
	end
	N.opened({ title = "OLD BELLOWS SLEEPS", money = 3, list = {} })
	N.opened({ title = "CHEST OPENED", crystals = 2, list = {} })
	run(4)
	check(card == nil and open == 0, "what you won waits while a film runs, or its name lies across the picture")
	film = false
	run(0.15)
	check(card ~= nil and card.title == "OLD BELLOWS SLEEPS", "and comes once it is gone", card and card.title)
	run(1)
	check(card ~= nil and card.title == "CHEST OPENED", "then the next", card and card.title)
	fresh()
	film = true
	N.opened({ title = "CHEST OPENED", money = 3, list = {} })
	run(N.SCENE_MOST + 1)
	check(card ~= nil, "a film that never ends doesn't keep it")
	N.scene = nil

	-- (the title screen is up: what a life brought waits for the life)
	fresh()
	local up = true
	N.atTitle = function()
		return up
	end
	N.gain({ outfits = 3 })
	N.gain({ outfits = 2, pieces = 1 })
	run(30)
	local before = card
	up = false
	run(2)
	check(before == nil and card ~= nil and card.text == "5 new outfits in your Wardrobe", "what a life brought isn't laid over the title; it comes with the life, one short line", card and card.text)
	N.atTitle = nil

	fresh()
	fighting, plate = true, true
	N.gain({ item = { name = "Frostwall Pavise", gearId = "x" }, money = 5 })
	run(1)
	check(#took == 1 and #took[1].items == 1 and N.stats.cards == 0, "with the results plate up, what you found is on it")

	fresh()
	N.send({ level = "news", text = "A Gate storm over the harbor." })
	run(5)
	check(N.stats.cards == 0 and N.unread == 1 and N.log[1].text == "A Gate storm over the harbor.", "news is never on the screen: the page and a dot")
	N.read()
	check(N.unread == 0, "reading the page clears the dot")
	N.send({ level = "place", key = "p", text = "Downtown" })
	check(card ~= nil, "a district's name shows the first time")
	run(40)
	N.send({ level = "place", key = "p", text = "Downtown" })
	check(card == nil, "and not the second")

	fresh()
	N.send({ level = "important", text = "First", group = "This year" })
	N.send({ level = "important", title = "Promoted", text = "Shift lead", group = "This year" })
	N.send({ level = "important", title = "Gold feat", text = "...", group = "This year" })
	N.send({ level = "important", title = "Renown", text = "...", group = "This year" })
	run(7)
	check(card and card.title == "This year" and string.find(card.text, "Promoted", 1, true) and string.find(card.text, "Renown", 1, true), "what a year brought is one card", card and card.text)

	-- a person waits for your answer ("Kai is at a Gate", JOIN): not behind what only tells you something
	fresh()
	N.send({ level = "important", text = "A Gate near you" })
	run(0.3)
	N.send({ level = "important", tone = "danger", text = "A storm is coming." })
	N.send({ level = "important", key = "kai", text = "Kai is at a Gate", hold = 20, asks = true, actions = { { text = "JOIN" } } })
	run(0.3)
	check(card and card.text == "A Gate near you", "a card that has only just come can still be read")
	run(1.4)
	check(card and card.key == "kai", "a friend who waits for you is on the screen within two seconds", card and card.text)
	N.send({ level = "important", key = "jun", text = "Jun calls you", hold = 20, asks = true, actions = { { text = "GO" } } })
	run(3)
	check(card and card.key == "kai" and card.text == "Kai is at a Gate" and open == 1, "a second one waits for its turn: one card, one answer", card and card.text)
	N.finish("kai")
	run(0.8)
	check(card and card.key == "jun", "and comes as soon as you have answered", card and card.text)
	N.finish("jun")
	run(1.5)
	check(card and card.text == "A Gate near you", "then the card that stepped aside is back", card and card.text)
	run(7)
	check(card and card.text == "A storm is coming.", "and what waited behind it", card and card.text)

	fresh()
	N.send({ level = "important", key = "arc", text = "The island arc has begun." })
	N.finish("arc")
	check(card == nil, "a thing that's over leaves the screen")
	N.send({ level = "important", text = "Hello, this is a long one." })
	run(1.5)
	N.send({ level = "reply", text = "Bought." })
	check(card and card.text == "Bought.", "the answer to your press comes first")
	run(5)
	check(card and card.text == "Hello, this is a long one.", "and the card it covered comes back")

	-- the tour (UI/Tutorial) needs the screen: a card on it covered its words and its NEXT
	fresh()
	local tour = false
	N.busyWhen("tour", function()
		return tour
	end)
	N.send({ level = "important", text = "Goal done." })
	tour = true
	N.aside()
	check(card == nil and N.waiting() == 1, "the tour starts: the card that was up goes back in line")
	N.send({ level = "important", text = "A letter came." })
	run(30)
	check(card == nil, "nothing comes up over the tour")
	tour = false
	run(2)
	check(card and card.text == "Goal done.", "after it that card is back", card and card.text)
	fresh()
	N.send({ level = "reply", text = "Not enough MP" })
	N.aside()
	check(card == nil and N.waiting() == 0, "an answer that has to make room doesn't come back later")

	fresh()
	fighting = true
	N.fight({ title = "Phase 2", rank = 3, hold = 2 })
	N.fight({ title = "Room cleared", rank = 1 })
	N.fight({ title = "Guard broken", rank = 2 })
	check(#lines == 1, "the fight has one line, and what matters most keeps it")
	run(2.4)
	check(#lines == 2 and lines[2].title == "Guard broken", "the next best comes after", lines[2] and lines[2].title)

	fresh("quiet")
	N.send({ level = "important", text = "A letter came." })
	N.send({ level = "important", tone = "danger", text = "A red Gate opened next to you." })
	run(0.5)
	check(N.stats.cards == 1 and card.tone == "danger" and N.unread == 1, "Quiet: only danger; the rest is on the page")
	check(N.middle("rank") and N.middle("death") and N.middle("class") and N.middle("gate") and not N.middle("loot") and not N.middle("title"), "four things may take the middle of the screen")
	for i = 1, 30 do
		N.send({ level = "important", text = "Burst " .. i })
	end
	fresh("important")
	for i = 1, 30 do
		N.send({ level = "important", text = "Burst " .. i })
	end
	check(N.waiting() <= N.QUEUE and most == 1, "a burst of thirty: one shows, a few wait, the rest are on the page", N.waiting())
end

-- ── 2. ten busy minutes ──
-- each: { time, what the old client did with it, the words, what the client sends now }
-- old: toast (a card, two at a time), banner (a celebration over the top), moment (a line across
-- the middle), loot (a plate on the right), spoils (a window), name (a district in big letters),
-- result (an event's plate), alert (a toast and a second banner), stage (the big stage), prompt
local plan = {}
local function at(t, old, text, new)
	table.insert(plan, { t = t, old = old, text = text, new = new })
end
local GAIN = function(g)
	return function()
		N.gain(g)
	end
end
local SEND = function(n)
	return function()
		N.send(table.clone(n))
	end
end
local FIGHT = function(m)
	return function()
		N.fight(m)
	end
end
local fights = { { 95, 235 }, { 300, 318 }, { 380, 560 } } -- a Gate, a scrap in the street, a second Gate
do
	-- a life's year on the way in: five things at once
	for _, w in { "Promoted: Shift Lead", "Your gift wakes", "Gold feat: Ten Gates", "A new part of life", "Renown: known in Mapo" } do
		at(4, "banner", w, SEND({ level = "important", tone = "good", title = w, text = "", group = "This year" }))
	end
	at(4, "banner", "Daily goal done", GAIN({ text = "Daily goal: age up" }))
	at(5, "toast", "C-rank set unlocked", GAIN({ text = "C-rank set (Wardrobe)" }))
	-- walking the city
	at(12, "toast", "You're in the city", SEND({ level = "place", key = "city", text = "Gates can open anywhere." }))
	for i, d in { "Guild Row", "Downtown", "Market", "Downtown", "Riverside", "Downtown", "Park", "Market", "Downtown" } do
		at(14 + i * 9 + (if i > 6 then 480 else 0), "name", d, SEND({ level = "place", key = "place|" .. d, text = d }))
	end
	-- what goes on around you
	for i, e in {
		{ 20, "MANA SURGE", "news" }, { 48, "GATE STORM", "news" }, { 82, "HUNTER'S PATROL", "news" }, { 130, "DUNGEON BREAK", "important" }, { 190, "BIG HUNT", "news" },
		{ 262, "WORLD BOSS", "important" }, { 330, "MANA SURGE", "news" }, { 402, "RED GATE ALARM", "important" }, { 470, "GATE STORM", "news" }, { 575, "INVASION", "news" },
	} do
		at(e[1], "toast", e[2] .. i, SEND({ level = e[3], tone = "danger", key = "live:" .. i, title = e[2], text = "At the harbor." }))
		at(e[1] + 1, "toast", e[2] .. " announced" .. i, function() end) -- (the same thing, announced a second time by the server)
		at(e[1] + 100, "result", e[2] .. " over" .. i, SEND({ level = "news", key = "over:" .. i, text = e[2] .. " is over." }))
	end
	for i = 0, 13 do
		at(30 + i * 40, "alert", "GATE ALERT " .. i, SEND({ level = "news", key = "gate|" .. i, title = "GATE ALERT", text = "A Gate opened in your district." }))
	end
	at(60, "toast", "The country's news", SEND({ level = "news", text = "The country's news" }))
	at(240, "banner", "A year of storms", SEND({ level = "news", title = "A year of storms", text = "" }))
	at(70, "prompt", "Duel?", SEND({ level = "important", key = "duel", text = "Mina challenges you.", actions = { {}, {} } }))
	at(420, "prompt", "Join their lobby?", SEND({ level = "important", key = "crew", text = "Joon wants you in their lobby.", actions = { {}, {} } }))
	-- the two Gates
	for _, f in { fights[1], fights[3] } do
		local a, b = f[1], f[2]
		at(a + 1, "moment", "In the Gate", FIGHT({ title = "In the Gate", rank = 2 }))
		local rooms = 4
		for r = 1, rooms do
			local t = a + 2 + (r - 1) * (b - a - 40) / rooms
			for k = 1, 5 do
				at(t + k * 4, "toast", "+45 XP: a monster down", GAIN({ xp = 45 }))
			end
			at(t + 6, "toast", "Not enough MP", SEND({ level = "reply", tone = "warning", text = "Not enough MP for Fireball." }))
			at(t + 11, "toast", "Not enough MP", SEND({ level = "reply", tone = "warning", text = "Not enough MP for Fireball." }))
			at(t + 14, "loot", "A mana crystal", GAIN({ money = 1 }))
			at(t + 18, "loot", "A mana crystal", GAIN({ money = 1 }))
			at(t + 21, "moment", "ROOM CLEARED", FIGHT({ title = "Room cleared", rank = 1 }))
			at(t + 22, "toast", "Fireball: mastery " .. r .. a, GAIN({ text = "Fireball: mastery " .. r }))
		end
		at(a + 60, "moment", "HUNTER LEVEL", GAIN({ level = 20 + math.floor(a / 100), points = 1 }))
		at(a + 74, "moment", "BOUNTY", GAIN({ money = 6, text = "Bounty: Ten stalkers" }))
		-- the boss
		local t = b - 34
		for k, m in { "STRIKE NOW", "GUARD BROKEN", "PHASE 2", "STRIKE NOW", "A POTION SAVED YOU", "GUARD BROKEN", "PHASE 3", "YOU DID IT!" } do
			at(t + k * 3.4, "moment", m .. k, FIGHT({ title = m, rank = if string.find(m, "PHASE") then 3 else 2, hold = 1.5 }))
		end
		at(b - 4, "plate", "GATE CLEARED", function()
			plate = true
		end)
		at(b - 3, "stage", "The boss's hoard", GAIN({ money = 120, item = { name = "Frostwall Pavise", gearId = "x" } }))
		at(b - 3, "loot", "THE BOSS'S HOARD", function() end)
		at(b - 3, "toast", "+900 XP: a Gate cleared", GAIN({ xp = 900 }))
		at(b - 2, "moment", "HUNTER LEVEL", GAIN({ level = 21 + math.floor(a / 100), points = 2 }))
		at(b - 2, "stage", "Title earned", SEND({ level = "important", tone = "good", key = "title" .. a, title = "TITLE", text = "Wolfsbane" }))
		at(b, "toast", "The Gate will close", SEND({ level = "say", text = "The Gate will close within the hour." }))
	end
	-- the scrap in the street, someone helped, a crystal, a shop
	at(304, "toast", "+45 XP: a monster down", GAIN({ xp = 45 }))
	at(309, "toast", "+45 XP: a monster down", GAIN({ xp = 45 }))
	at(312, "toast", "LOW HEALTH", FIGHT({ title = "LOW HEALTH", rank = 3 }))
	at(325, "toast", "+40 XP: someone got moving", GAIN({ xp = 40 }))
	at(333, "spoils", "Weapon case", GAIN({ item = { name = "Iron Pike" } }))
	at(345, "toast", "Bought a potion.", SEND({ level = "reply", tone = "good", text = "Bought a potion." }))
	at(350, "toast", "Sold.", SEND({ level = "reply", tone = "good", text = "Sold." }))
end
table.sort(plan, function(a, b)
	return a.t < b.t
end)
local function inFight(t)
	for _, f in fights do
		if t >= f[1] and t < f[2] then
			return true
		end
	end
	return false
end

-- THE OLD RULES: a toast merges into the same one on screen or waiting (two at a time, 3 to 5 s
-- each, plain ones let go after 14 s); a banner, a moment, a name each show one after another
local before, beforeFight, middle = 0, 0, 0
do
	local showing, waiting = {}, {}
	local function drain(t)
		for i = #showing, 1, -1 do
			if showing[i].till <= t then
				local ended = table.remove(showing, i).till
				if #waiting > 0 then
					local w = table.remove(waiting, 1)
					if ended - w.t <= 14 then
						before += 1
						beforeFight += if inFight(ended) then 1 else 0
						table.insert(showing, { text = w.text, till = ended + 3.5 })
					end
				end
			end
		end
	end
	for _, p in plan do
		drain(p.t)
		if p.old == "toast" or p.old == "alert" then
			local same = false
			for _, s in showing do
				if s.text == p.text then
					s.till, same = p.t + 3.5, true
				end
			end
			for _, w in waiting do
				same = same or w.text == p.text
			end
			if not same then
				if #showing < 2 and #waiting == 0 then
					before += 1
					beforeFight += if inFight(p.t) then 1 else 0
					table.insert(showing, { text = p.text, till = p.t + 3.5 })
				elseif #waiting < 10 then
					table.insert(waiting, { text = p.text, t = p.t })
				end
			end
		end
		if p.old ~= "toast" and p.old ~= "plate" then
			before += 1
			beforeFight += if inFight(p.t) then 1 else 0
			middle += if p.old == "moment" or p.old == "stage" or p.old == "spoils" or p.old == "prompt" then 1 else 0
		end
	end
	drain(1e9)
end
local function play(mode)
	fresh(mode)
	local start = now
	local i = 1
	local inFightCards, last = 0, nil
	while now - start < 620 do
		local t = now - start
		fighting = inFight(t)
		if plate and not fighting then
			plate = false
		end
		while plan[i] and plan[i].t <= t do
			local was = N.stats.cards
			plan[i].new()
			if fighting and N.stats.cards > was then
				inFightCards += 1
			end
			i += 1
		end
		local was = N.stats.cards
		now += 0.15
		N.step()
		if fighting and N.stats.cards > was then
			inFightCards += 1
		end
	end
	return N.stats.cards + N.stats.replies - #notes, #lines, inFightCards, most, #notes, N.unread
end
print("2. ten busy minutes: a year, a walk, two Gates, ten city events")
print(string.format("        before             %3d things on the screen (%d in the fights, %d over the middle)", before, beforeFight, middle))
local shown: { [string]: number } = {}
for _, mode in { "all", "important", "quiet" } do
	local n, l, f, m, r, unread = play(mode)
	shown[mode] = n
	print(string.format("        now, %-12s  %3d small cards, one at a time; %d fight lines, %d small lines in the fight HUD; %d waiting on the News page", mode, n, l, r, unread))
	check(f == 0, mode .. ": not one card in a fight", f)
	check(m <= 1, mode .. ": never two at a time", m)
end
check(shown.important <= before * 0.2, "Important shows less than a fifth of what came up before", shown.important .. " of " .. before)
check(shown.important <= 26, "and no more than about two and a half a minute", shown.important)
check(shown.quiet < shown.important and shown.important < shown.all, "Quiet is less, All is more")

print("3. nothing goes round it")
do
	local bad = {}
	local ALLOWED = { ["src/client/Notices.luau"] = true, ["src/client/UI/Alerts.luau"] = true }
	local function walk(dir)
		for _, name in fs.readDir(dir) do
			local path = dir .. "/" .. name
			if fs.isDir(path) then
				walk(path)
			elseif string.sub(name, -5) == ".luau" and not ALLOWED[path] then
				local src = fs.readFile(path)
				for _, w in { "Name = \"Toasts\"", "Name = \"Celebration\"", "GateAlertBanner", "\"CityBanner\"", "\"Spoils\"" } do
					if string.find(src, w, 1, true) then
						table.insert(bad, path .. ": " .. w)
					end
				end
				-- (the fight's line is drawn from one place)
				if path ~= "src/client/UI/CombatHud.luau" and path ~= "src/client/CombatDemo.luau" then
					local _, n = string.gsub(src, "hud:moment%(", "")
					if n > (if path == "src/client/HunterLive.luau" then 1 else 0) then
						table.insert(bad, path .. ": hud:moment")
					end
				end
			end
		end
	end
	walk("src/client")
	check(#bad == 0, "every banner, toast and moment goes through client/Notices", table.concat(bad, "; "))
	local s = fs.readFile("src/client/UI/Settings.luau")
	check(string.find(s, '"Notices", { { id = "all"', 1, true) ~= nil and string.find(fs.readFile("src/server/init.luau"), 'payload.key == "notices"', 1, true) ~= nil, "the setting is there (All, Important, Quiet), and the server keeps it")
end

print("4. every no to a press is seen")
local app = fs.readFile("src/client/App.luau")
local h = Harness.boot({ name = "pc1366", width = 1366, height = 768, inset = 58, touch = false, keyboard = true, mouse = true, gamepad = false }, { seed = 5 })
Harness.run(function()
	local client = h.clientRoot
	local Real = h.require(client.Notices)
	local CombatHud = h.require(client.UI.CombatHud)
	local NO = "In combat, 8s remaining"
	Real.manual = true
	Real.setClock(function()
		return now
	end)
	h.require(client.UI.Alerts).mount(h.gui)
	local on = false
	Real.fightWhen("test", function()
		return on
	end)
	for _, kind in { "keys", "touch" } do
		local sg = h.wrap(h.roblox.Instance.new("ScreenGui"))
		sg.Name = "NoTest"
		sg.Parent = h.gui
		local hud = CombatHud.new(sg, { screen = h.roblox.Vector2.new(if kind == "keys" then 1366 else 390, if kind == "keys" then 710 else 786), input = kind })
		hud:setVisible(true)
		hud:setIdentity({ rank = 3, class = "mage", name = "Tester" })
		Real.note = function(text, tone)
			return hud:tell(text, tone)
		end
		hud.onUnseen = Real.answer
		-- where the words are, after `after` seconds of play: "line", "card" or "nowhere"
		local function where(after)
			for _ = 1, math.max(1, math.ceil(after / 0.1)) do
				now += 0.1
				hud:step(0.1)
				Real.step()
			end
			if hud.note.Visible and hud.root.Visible and hud.note.Text == NO then
				return "line"
			end
			local n = Real.current()
			return if n and n.level == "reply" and n.text == NO then "card" else "nowhere"
		end
		local function say(name, want, before, after)
			Real.clear()
			hud:setMenu(false)
			hud:settle()
			hud:setDungeon(false, true)
			on = true
			if before then
				before()
			end
			Real.send({ level = "reply", text = NO, tone = "warning" })
			if after then
				after()
			end
			local soon, later = where(0.1), where(1.4)
			check(soon ~= "nowhere" and later ~= "nowhere" and (want == nil or later == want), kind .. ": " .. name, soon .. ", then " .. later)
			where(4)
			check(not hud.note.Visible and Real.current() == nil, kind .. ": and it goes by itself")
		end
		say("in a street fight, a line in the HUD", "line")
		say("in a Gate", "line", function()
			hud:setDungeon({ kind = "hall", n = 1, of = 3 })
		end)
		say("with a menu open over the fight, a card", "card", function()
			hud:setMenu(true)
		end)
		say("pressed in a menu that closes with the press", nil, function()
			hud:setMenu(true)
		end, function()
			hud:setMenu(false)
		end)
		say("a menu opens over the line: it goes on as a card", "card", nil, function()
			hud:setMenu(true)
		end)
		say("the fight ends as it is said", nil, nil, function()
			on = false
		end)
		say("lying down in a Gate, a card", "card", function()
			hud:setDungeon({ kind = "hall", n = 1, of = 3, down = true, downLeft = 20 })
		end)
		say("the blow that puts you down comes right after", nil, nil, function()
			hud:setDungeon({ kind = "hall", n = 1, of = 3, down = true, downLeft = 20 })
		end)
		say("with the HUD away", "card", function()
			hud:setVisible(false)
		end)
		hud:setVisible(true)
		say("out of any fight", "card", function()
			on = false
		end)
		sg:Destroy()
	end
	-- (and the card is over everything you can press)
	local function order(name)
		return tonumber(string.match(app, 'layerGui%(playerGui, ?"' .. name .. '", ?(%d+)')) or 0
	end
	check(order("LifeSimToast") > order("LifeSimSheets") and order("LifeSimToast") > order("LifeSimModal"), "in the life the card lies over the sheets", order("LifeSimToast"))
end, h, nil, 400)
for _, e in h.errors do
	print("  (harness) " .. tostring(e))
	fails += 1
end

if fails > 0 then
	print(fails .. " FAILED")
	process.exit(1)
end
print("notices: all good")
