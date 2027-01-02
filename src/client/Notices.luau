--[[
	NOTICES: the one place that decides what the game puts on the screen by itself (the owner:
	"the notifications and in-game events spam way too much"). Everything that wants to tell the
	player something sends it here; nothing draws its own banner. docs/GUI.md, Notices.

		Notices.send({
			text = "Boats leave the harbour in 5 minutes.",
			title = "SALTWIND ISLE",      optional heading
			level = "important",          who hears it, and when (below)
			tone = "info" | "good" | "warning" | "danger",     its colour, icon and sound
			key = "arc:saltwind",         the same key is one line with a count, never two
			icon, color, gearId, hold, ends (server time), group, actions = { { text, onClick, style } }, onTap,
			asks = true                   a person waits for your answer (below)
		})
		Notices.finish(key)               it's over: off the screen and out of the queue

	THE LEVELS
		reply       the answer to your own press ("Not enough MP"). At once, short, always seen. In a
		            fight it is a line in the fight HUD; with a menu over the fight, a card over the menu.
		fight       about the fight you're in (Notices.fight draws it as the fight's one line)
		important   you'd be sorry to miss it. A small card at the top, one at a time; in a fight it waits.
		say         something plain the game says to you: shown if the screen is free, else let go
		how         what to do about what is in front of you ("The window turns your blow. Get behind it."). In a
		            fight it is the fight's one line (as a "say" it was let go there, and mostly said only once);
		            out of one it is a "say", or an "important" if it's urgent (tone warning or danger)
		place       a district's name, the first time you walk in
		small       a gain. Never a card of its own: gathered into ONE summary (after the fight, or
		            every GATHER seconds in the street). Notices.gain{} is the same with numbers.
		news        the city's life. Never on the screen: the news page, and a quiet dot.

	THE SETTING (settings.notices): "all" shows news too, "important" is the default, "quiet" shows
	only danger and the answers to your own presses. Everything missed is on the news page.

	A PERSON WAITS FOR YOUR ANSWER (asks = true: "KAI IS AT A GATE", JOIN): it goes before everything that
	only tells you something, and the card that is up steps aside for it once it has been there a second
	(and comes back after). Two people are two cards, one after the other, never one card with one answer.

	THE CARD THAT WAITS FOR AN ANSWER (Notices.hold): what a Gate gave you, once you're outside. It has
	no clock and no fight sends it away: it's there until you press OK. One at a time; it waits for a
	scene, a window or a Gate to be over, comes back if its screen goes, and while it's up the cards wait.

	THE MIDDLE of the screen belongs to five things: death, a rank-up, a class upgrade, a Gate cleared,
	and what you put away years ago and waited for (Games/BitLeveling/Birthday: nine times in a life) (Notices.MIDDLE; UI/Moments asks).

	No Roblox instance is touched here: Notices.draw(notice, done) -> { set(notice), close() }
	(UI/Alerts), Notices.line(m) (the fight's line), Notices.note(text, tone) (the fight's small
	line) and Notices.sink(gains) (the results plate) do the drawing, so tests can play ten
	minutes in no time.
]]

local Notices = {}

Notices.MODES = { "all", "important", "quiet" }
Notices.mode = "important"
Notices.MIDDLE = { death = true, rank = true, class = true, subclass = true, gate = true, gift = true }
Notices.GAP = 1.2 -- seconds of nothing between two cards
Notices.SOON = 0.3 -- (and before a card a person waits behind)
Notices.ASIDE = 1 -- how long a card has been up before it steps aside for one of those
Notices.QUEUE = 4 -- how many may wait; the rest go to the news page
Notices.STALE = { important = 45, say = 6, place = 4, news = 10 } -- how long one may wait for its turn
Notices.AGAIN = 25 -- the same key inside this many seconds isn't shown again
Notices.TOLD = 6 -- (and what to do in a fight: it may be said again when it happens again)
Notices.GATHER = { all = 2.5, important = 20, quiet = 1e9 } -- seconds between two summaries in the street
Notices.HOLD = { reply = 2.6, important = 5, say = 3.2, place = 2.6, news = 3.2 }
Notices.LOG = 60

local clock: () -> number = os.clock
local serverNow: () -> number = os.time :: any
local rank = { danger = 1, warning = 2, good = 3, info = 3 }
local LEVELS = { reply = true, fight = true, important = true, say = true, how = true, place = true, small = true, news = true }

local fights: { [string]: () -> boolean } = {}
local busy: { [string]: () -> boolean } = {}
local listeners: { () -> () } = {}

local cur: any = nil -- { n, card, untilT, count, at }
local queue: { any } = {}
local gone: { [string]: number } = {} -- key -> when it was last on the screen
local places: { [string]: boolean } = {}
local told: { [string]: number } = {} -- (a "how" said in this fight, and when)
local freeAt = 0
local bag: any = nil -- the gains gathered so far
local lastSum = -1000
local line: any = nil -- the fight's line: { m, rank, at, untilT }
local nextLine: any = nil
local running = false
local held: any = nil -- { n, card }: the card that waits for an answer
local after: { any } = {} -- (and those behind it: straight from one Gate into the next, twice)

Notices.log = {} :: { any } -- newest first: { title, text, tone, at, count, new }
Notices.unread = 0
-- (counts, for tests and the ten minute check)
Notices.stats = { cards = 0, replies = 0, lines = 0, sums = 0, merged = 0, logged = 0, dropped = 0 }

Notices.draw = nil :: any
Notices.pop = nil :: any -- (what a chest held: UI/ChestPop.show)
Notices.line = nil :: any
Notices.note = nil :: any
Notices.sink = nil :: any
Notices.money = nil :: any -- (how money is written: UI/Format.money)
Notices.manual = false -- (a test steps it by hand)
Notices.atTitle = nil :: (() -> boolean)? -- is the title screen up? (App)

-- ── what's going on ──
function Notices.fightWhen(name: string, fn: () -> boolean)
	fights[name] = fn
end
function Notices.busyWhen(name: string, fn: () -> boolean)
	busy[name] = fn
end
local function any(list: { [string]: () -> boolean }): boolean
	for _, fn in list do
		local ok, v = pcall(fn)
		if ok and v == true then
			return true
		end
	end
	return false
end
function Notices.fighting(): boolean
	return any(fights)
end
-- is this one of busyWhen's true now?
function Notices.occupied(name: string): boolean
	local ok, v = pcall(busy[name] or function(): boolean
		return false
	end)
	return ok and v == true
end
function Notices.setMode(m: any)
	if table.find(Notices.MODES, m) then
		Notices.mode = m
	end
end
function Notices.middle(kind: any): boolean
	return Notices.MIDDLE[tostring(kind)] == true
end
function Notices.setClock(now: () -> number, server: (() -> number)?)
	clock = now
	serverNow = server or now
end

-- ── the news page ──
function Notices.onChange(fn: () -> ()): () -> ()
	table.insert(listeners, fn)
	return function()
		local i = table.find(listeners, fn)
		if i then
			table.remove(listeners, i)
		end
	end
end
local function changed()
	for _, fn in table.clone(listeners) do
		pcall(fn)
	end
end
local function note(n: any, seen: boolean?)
	local top: any = nil
	for i = 1, math.min(8, #Notices.log) do
		if Notices.log[i].key == n.key then
			top = table.remove(Notices.log, i)
			break
		end
	end
	if top then
		if not n.logged then
			top.count += 1
		end
		top.text, top.at = n.text, clock()
	else
		top = { key = n.key, title = n.title, text = n.text, tone = n.tone, level = n.level, at = clock(), count = 1, new = false }
	end
	n.logged = true
	table.insert(Notices.log, 1, top)
	while #Notices.log > Notices.LOG do
		table.remove(Notices.log)
	end
	Notices.stats.logged += 1
	if not seen and not top.new then
		top.new = true
		Notices.unread += 1
	end
	changed()
end
function Notices.read()
	for _, e in Notices.log do
		e.new = false
	end
	Notices.unread = 0
	changed()
end

-- ── the card ──
local function shut(c: any)
	if cur == c then
		cur = nil
		freeAt = clock() + Notices.GAP
	end
	gone[c.n.key] = clock()
	if c.card and c.card.close then
		pcall(c.card.close)
	end
end
local function put(n: any, count: number?)
	if cur then
		shut(cur)
	end
	local c: any = { n = n, count = count or 1, at = clock(), untilT = clock() + (n.hold or Notices.HOLD[n.level] or 4) }
	n.count = c.count
	cur = c
	Notices.stats[if n.level == "reply" then "replies" else "cards"] += 1
	if Notices.draw then
		local ok, card = pcall(Notices.draw, n, function()
			if cur == c then
				shut(c)
			end
		end)
		if ok then
			c.card = card
		else
			warn("[Notices] " .. tostring(card))
		end
	end
end
local function wait(n: any, count: number?, front: boolean?)
	local at = #queue + 1
	if front then
		at = 1
		while queue[at] and queue[at].n.asks and not n.asks do
			at += 1
		end
	else
		for i, w in queue do
			if n.asks and w.n.asks then
				continue
			elseif n.asks or (not w.n.asks and (rank[n.tone] or 3) < (rank[w.n.tone] or 3)) then
				at = i
				break
			end
		end
	end
	table.insert(queue, at, { n = n, count = count or 1, at = clock() })
	while #queue > Notices.QUEUE do
		local w = table.remove(queue) :: any
		Notices.stats.dropped += 1
		if w.n.level ~= "place" then
			note(w.n)
		end
	end
end

local ensure: () -> ()
local behind: { any } = {} -- what was opened or won while a film ran (Notices.opened)

local function same(n: any): boolean
	if cur and cur.n.key == n.key then
		cur.count += 1
		n.count = cur.count
		cur.n = n
		cur.untilT = clock() + (n.hold or Notices.HOLD[n.level] or 4)
		Notices.stats.merged += 1
		if cur.card and cur.card.set then
			pcall(cur.card.set, n)
		end
		return true
	end
	for _, w in queue do
		if w.n.key == n.key then
			w.count += 1
			w.n = n
			Notices.stats.merged += 1
			return true
		end
	end
	return false
end

-- one thing the game wants to say -> what became of it
-- a line of the game's own as the fight says it: a few big words, and the rest small under them. "The window turns your
-- blow. Get behind it." -> "The window turns your blow", "Get behind it."
function Notices.split(text: string): (string, string?)
	for _, stop in { "[.!?] ", ": " } do
		local a, b = string.find(text, stop)
		if a and b and a > 3 and a <= 42 and b < #text then
			local mark = string.sub(text, a, a)
			local rest = string.sub(text, b + 1)
			return string.sub(text, 1, if mark == "." or mark == ":" then a - 1 else a), string.upper(string.sub(rest, 1, 1)) .. string.sub(rest, 2)
		end
	end
	return (string.gsub(text, "%.$", "")), nil
end
function Notices.send(n: any): string
	if type(n) ~= "table" then
		return "drop"
	end
	n.text = tostring(n.text or "")
	if n.text == "" and not n.title then
		return "drop"
	end
	n.level = if LEVELS[n.level] then n.level else "say"
	n.tone = if rank[n.tone] then n.tone else "info"
	n.key = tostring(n.key or (n.tone .. "|" .. tostring(n.title or "") .. "|" .. n.text))
	if n.level == "how" then
		if Notices.fighting() then
			local t = clock()
			if told[n.key] and t - told[n.key] < Notices.TOLD then
				Notices.stats.merged += 1
				return "merged"
			end
			told[n.key] = t
			local head, rest = Notices.split(n.text)
			if n.title then
				head, rest = n.title, n.text
			end
			local hot = rank[n.tone] <= 2
			Notices.fight({ title = head, sub = rest, color = n.color, hold = n.hold or math.clamp(#n.text * 0.055, 2, 3.6), rank = if hot then 2 else 1 })
			return "fight"
		end
		n.level = if rank[n.tone] <= 2 then "important" else "say"
	end
	local mode, level = Notices.mode, n.level
	if level == "news" then
		note(n)
		if mode ~= "all" then
			return "news"
		end
	elseif level == "small" then
		Notices.gain({ text = if n.title then tostring(n.title) .. ": " .. n.text else n.text })
		return "sum"
	elseif level == "fight" then
		if not Notices.fighting() then
			return "drop"
		end
		Notices.fight({ title = n.title or n.text, sub = if n.title then n.text else nil, color = n.color, hold = n.hold, rank = if rank[n.tone] == 1 then 3 else 2 })
		return "fight"
	elseif level == "reply" then
		if Notices.fighting() and Notices.note then
			-- (the HUD says when nobody could see it there: then it is a card, over the menu)
			local ok, seen = pcall(Notices.note, n.text, n.tone)
			if ok and seen ~= false then
				Notices.stats.replies += 1
				return "note"
			end
		end
		if same(n) then
			return "merged"
		end
		-- (a card you hadn't had time to read comes back after the answer)
		local was = cur
		if was and was.n.level ~= "reply" and was.n.level ~= "place" and was.n.level ~= "sum" then
			local left = was.untilT - clock()
			shut(was)
			if left > 1.5 then
				gone[was.n.key] = nil
				wait(was.n, was.count, true)
			end
		end
		put(n)
		ensure()
		return "show"
	elseif level == "place" then
		if mode == "quiet" or (mode ~= "all" and places[n.key]) then
			return "drop"
		end
		places[n.key] = true
	end
	if mode == "quiet" and not (level == "important" and n.tone == "danger") then
		if level ~= "place" then
			note(n)
		end
		return "news"
	end
	if same(n) then
		return "merged"
	end
	if gone[n.key] and clock() - gone[n.key] < Notices.AGAIN and not n.actions then
		Notices.stats.merged += 1
		return "merged"
	end
	-- several of one kind waiting are one card ("This year": three things)
	if n.group and not n.asks then
		for _, w in queue do
			if w.n.group == n.group and not w.n.asks then
				-- (line: what stands for it there, when its title says only what sort of thing it is)
				w.n.lines = w.n.lines or { w.n.line or w.n.title or w.n.text }
				table.insert(w.n.lines, n.line or n.title or n.text)
				local most = math.min(if string.len(w.n.lines[1]) + string.len(w.n.lines[2]) > 60 then 2 else 3, #w.n.lines)
				w.n.title = n.group
				w.n.text = table.concat(w.n.lines, "  ·  ", 1, most) .. (if #w.n.lines > most then string.format("  ·  %d more", #w.n.lines - most) else "")
				Notices.stats.merged += 1
				return "merged"
			end
		end
	end
	if level == "important" then
		note(n, true)
	end
	local fighting = Notices.fighting()
	if level == "say" and fighting then
		-- (in a fight only what's urgent is worth a glance, and only as the HUD's small line)
		if n.tone ~= "info" and n.tone ~= "good" and Notices.note then
			local ok, seen = pcall(Notices.note, n.text, n.tone)
			if ok and seen ~= false then
				return "note"
			end
		end
		Notices.stats.dropped += 1
		return "drop"
	end
	if not cur and #queue == 0 and clock() >= freeAt and not fighting and not any(busy) then
		put(n)
		ensure()
		return "show"
	end
	wait(n)
	-- (somebody waits: what only tells you something makes room, and comes back after)
	if n.asks and cur and not cur.n.asks and not cur.full and cur.n.level ~= "reply" and cur.n.level ~= "loot" then
		cur.full = cur.untilT
		cur.untilT = math.min(cur.untilT, math.max(clock(), cur.at + Notices.ASIDE))
	end
	ensure()
	return "wait"
end

-- the answer to a press as a card, wherever you are (a menu opened over the fight's line)
function Notices.answer(text: string, tone: string?)
	local n: any = { text = tostring(text), level = "reply", tone = if rank[tone or ""] then tone else "warning" }
	n.key = n.tone .. "||" .. n.text
	if not same(n) then
		put(n)
	end
	ensure()
end

-- a window came or went: the card on the screen is drawn again where it now belongs (UI/Alerts)
function Notices.redraw()
	local c = cur
	if not c or not c.card or not Notices.draw then
		return
	end
	if c.card.close then
		pcall(c.card.close)
	end
	c.n.again = true
	local ok, card = pcall(Notices.draw, c.n, function()
		if cur == c then
			shut(c)
		end
	end)
	c.n.again = nil
	c.card = if ok then card else nil
end

-- something that needs the whole screen starts now (the tour): the card that is up goes back in line
function Notices.aside()
	local c = cur
	if c then
		shut(c)
		if c.n.level ~= "reply" and c.n.level ~= "place" then -- (an answer is said once, right after its press)
			wait(c.n, c.count, true)
			ensure()
		end
	end
end

-- the server's word that something is over
function Notices.finish(key: any)
	key = tostring(key)
	for i = #queue, 1, -1 do
		if queue[i].n.key == key then
			table.remove(queue, i)
		end
	end
	if cur and cur.n.key == key then
		shut(cur)
	end
end
function Notices.clear()
	table.clear(queue)
	bag = nil
	line, nextLine = nil, nil
	if cur then
		shut(cur)
	end
	table.clear(gone)
	table.clear(told)
	freeAt = 0
	lastSum = -1000
end
function Notices.reset()
	Notices.clear()
	held = nil
	table.clear(behind)
	table.clear(after)
	table.clear(places)
	table.clear(Notices.log)
	Notices.unread = 0
	for k in Notices.stats do
		Notices.stats[k] = 0
	end
end
function Notices.current(): any
	return cur and cur.n
end
function Notices.waiting(): number
	return #queue
end

-- ── gains: gathered, said once ──
-- { money? (won), xp?, shards?, crystals?, potion?, item? = { name, gearId, sold }, level?, points?, outfits?, pieces?, text? }
local NUMBERS = { "money", "xp", "shards", "crystals", "potion" }
function Notices.gain(g: any)
	local b: any = bag or { first = clock(), items = {}, texts = {}, fought = false }
	bag = b
	b.last = clock()
	b.fought = b.fought or Notices.fighting()
	for _, k in NUMBERS do
		local v = tonumber(g[k])
		if v and v ~= 0 then
			b[k] = (b[k] or 0) + v
		end
	end
	if g.level then
		b.level = math.max(b.level or 0, g.level)
		b.points = g.points or b.points
		b.picture = g.picture or b.picture
	end
	if type(g.item) == "table" then
		table.insert(b.items, g.item)
	end
	-- (new outfits, and single pieces for one: counted together, one short line however many times it is said)
	b.outfits, b.pieces = (b.outfits or 0) + (g.outfits or 0), (b.pieces or 0) + (g.pieces or 0)
	if g.text and g.text ~= "" then
		local found = nil
		for _, t in b.texts do
			if t.text == g.text then
				found = t
			end
		end
		if found then
			found.count += 1
		else
			table.insert(b.texts, { text = tostring(g.text), count = 1 })
		end
	end
	ensure()
end
-- (what each one is and gives is read there: it named them all, three dense lines over a first Gate's results)
function Notices.wardrobe(b: any): string?
	local n, p = b.outfits or 0, b.pieces or 0
	return if n > 1 then string.format("%d new outfits in your Wardrobe", n) elseif n == 1 then "A new outfit in your Wardrobe"
		elseif p > 1 then string.format("%d new things to wear in your Wardrobe", p) elseif p == 1 then "Something new to wear in your Wardrobe" else nil
end
function Notices.words(b: any): { string }
	local out: { string } = {}
	if b.points and b.points > 0 then
		table.insert(out, string.format("%d skill point%s to spend", b.points, if b.points == 1 then "" else "s"))
	end
	if b.money then
		table.insert(out, (if b.money >= 0 then "+" else "") .. (if Notices.money then Notices.money(b.money) else tostring(b.money) .. " won"))
	end
	for _, k in { { "xp", "XP" }, { "shards", "mana shards" }, { "crystals", "crystals" } } do
		if b[k[1]] then
			table.insert(out, string.format("+%d %s", b[k[1]], k[2]))
		end
	end
	if b.potion then
		table.insert(out, if b.potion == 1 then "a potion" else string.format("%d potions", b.potion))
	end
	for i, it in b.items do
		if i > 2 then
			table.insert(out, string.format("%d more items", #b.items - 2))
			break
		end
		table.insert(out, tostring(it.name) .. (if it.sold then " (sold)" else ""))
	end
	table.insert(out, Notices.wardrobe(b))
	for _, t in b.texts do
		table.insert(out, t.text .. (if t.count > 1 then " x" .. t.count else ""))
	end
	return out
end
-- WHAT A CHEST HELD, the moment it's opened, in a fight too (the owner: "pop ups again of what you get
-- after opening chests"): card = shared/Hunter/Opened.card's. Everything you open comes here; it's on the
-- news page as well. Notices.pop draws it (UI/ChestPop), and joins one that's still up; the other cards
-- wait for it. If it can't be drawn, a plain card says the same.
-- A chest that stands there opens first, on your screen, and then it's said (Notices.show: client/ChestShow).
-- While a film runs, or a big name lies across the picture, it waits (Notices.scene: client/Cinematics.showing). What Old
-- Bellows left came up under "THE LAST BREATH", one over the other.
Notices.SCENE_MOST = 16
local function inScene(): boolean
	local fine, on = pcall(Notices.scene or function(): boolean
		return false
	end)
	return fine and on == true
end
function Notices.opened(card: any)
	if not card.waited and (#behind > 0 or inScene()) then
		card.waited = true
		table.insert(behind, { card = card, at = clock() })
		ensure()
		return
	end
	if (card.chest or card.case) and not card.seen and Notices.show then
		card.seen = true
		local fine, took = pcall(Notices.show, card, function()
			Notices.opened(card)
		end)
		if fine and took then
			return
		end
	end
	local words = {}
	for _, it in card.list or {} do
		table.insert(words, tostring(it.name) .. (if (it.n or 1) > 1 then " x" .. it.n else "") .. (if it.sold then " (sold)" else ""))
	end
	local function some(n: any): number?
		return if (tonumber(n) or 0) > 0 then tonumber(n) else nil
	end
	for _, w in Notices.words({ items = {}, texts = {}, money = some(card.money), crystals = some(card.crystals), shards = some(card.shards), potion = some(card.potions) }) do
		table.insert(words, w)
	end
	if #words == 0 then
		words[1] = "It's in your bag."
	end
	local n = {
		key = "loot|" .. tostring(clock()), level = "loot", tone = "good", title = card.title or "CHEST OPENED",
		text = table.concat(words, "  ·  "), gearId = card.list and card.list[1] and card.list[1].id, hold = 4.5,
	}
	note(n, true)
	Notices.stats.opened = (Notices.stats.opened or 0) + 1
	-- (a card you hadn't had time to read comes back after it)
	local was = cur
	if was and was.n.level ~= "reply" then
		local left = was.untilT - clock()
		shut(was)
		if left > 1.5 and was.n.level == "important" then
			gone[was.n.key] = nil
			wait(was.n, was.count, true)
		end
	end
	local drawn = false
	if Notices.pop then
		local fine, err = pcall(Notices.pop, card)
		drawn = fine
		if not fine then
			warn("[Notices] what a chest held couldn't be drawn: " .. tostring(err))
		end
	end
	if drawn then
		freeAt = math.max(freeAt, clock() + 2.5)
	else
		put(n)
	end
	ensure()
end
local function sum()
	local b = bag
	-- (the results plate is up: they belong on it)
	b.wear = Notices.wardrobe(b)
	if Notices.sink then
		local ok, took = pcall(Notices.sink, b)
		if ok and took then
			bag = nil
			Notices.stats.sums += 1
			return
		end
	end
	local t = clock()
	if Notices.fighting() or any(busy) or cur or t < freeAt then
		return
	end
	-- (the title is up: what a life brought waits for the life. It lay over the game's name there)
	if Notices.atTitle and Notices.atTitle() then
		return
	end
	if t - b.last < 1.5 and t - b.first < 6 then
		return -- (more is still coming in)
	end
	if not b.fought and not b.level and t - lastSum < (Notices.GATHER[Notices.mode] or 20) then
		return
	end
	bag = nil
	lastSum = t
	local words = Notices.words(b)
	local most = math.min(4, #words)
	local text = table.concat(words, "  ·  ", 1, most) .. (if #words > most then string.format("  ·  %d more", #words - most) else "")
	local first = b.items[1]
	local n = {
		key = "gains|" .. tostring(t), level = "sum", tone = "good", icon = if b.level then "misc.star" else nil,
		title = if b.level then string.format("HUNTER LEVEL %d", b.level) elseif b.fought then "FROM THE FIGHT" else nil,
		text = text, gearId = (first and first.gearId) or b.picture, hold = if b.picture then 6.5 elseif b.level then 5 else 4,
	}
	note(n, true)
	Notices.stats.sums += 1
	if Notices.mode ~= "quiet" then
		put(n)
	end
end

-- ── the card that waits for an answer ──
-- { key, draw(done, texts) -> { close, alive }, plain(done, texts) -> the same, simpler, title, text,
--   window? = () -> boolean: is a window in its way }
function Notices.hold(n: any)
	-- (what the fight brought and nothing has shown yet: its words go on the card, the rest is on it)
	local texts = {}
	for _, t in (bag and bag.texts) or {} do
		table.insert(texts, t.text)
	end
	bag = nil
	if held then
		table.insert(after, { n = n, texts = texts })
		if #after > 3 then
			table.remove(after, 1)
		end
	else
		held = { n = n, texts = texts }
	end
	ensure()
end
function Notices.holding(): any
	return held and held.n
end
local function holdStep()
	local h = held
	if h.card then
		local ok, up = pcall(h.card.alive)
		if ok and up then
			return
		end
		h.card = nil -- (its screen went without an answer: it comes back)
	end
	for name, fn in busy do
		-- (what counts as a window in its way is the card's own word: n.window)
		local ok, v = pcall(if name == "window" and h.n.window then h.n.window else fn)
		if ok and v == true then
			return
		end
	end
	if Notices.fighting() then
		return
	end
	local function done()
		if held == h then
			held = table.remove(after, 1)
			freeAt = clock() + Notices.GAP
		end
		if h.card then
			pcall(h.card.close)
		end
	end
	Notices.stats.cards += 1
	for _, draw in { h.n.draw or false, h.n.plain or false } do
		if draw then
			local ok, card = pcall(draw, done, h.texts)
			if ok and card then
				h.card = card
				return
			end
			warn("[Notices] a card that couldn't be drawn: " .. tostring(card))
		end
	end
	-- (neither: the same facts as an ordinary card)
	held = table.remove(after, 1)
	Notices.send({ level = "important", tone = "good", key = h.n.key, title = h.n.title, text = h.n.text, hold = 20 })
end

-- ── the fight's one line ──
-- { title, sub?, color?, hold?, rank = 1 (nice to know) | 2 | 3 (act now) }
function Notices.fight(m: any)
	local t = clock()
	local r = m.rank or 2
	if line and t < line.untilT and (r < line.rank or (r == line.rank and t < line.at + 0.8)) then
		if not nextLine or r >= nextLine.rank then
			nextLine = { m = m, rank = r, at = t }
			ensure()
		end
		return
	end
	line = { m = m, rank = r, at = t, untilT = t + (m.hold or 1.6) + 0.3 }
	Notices.stats.lines += 1
	if Notices.line then
		pcall(Notices.line, m)
	end
end

-- ── time ──
function Notices.step()
	local t = clock()
	local fighting = Notices.fighting()
	if cur and (t >= cur.untilT or (fighting and cur.n.level ~= "reply" and cur.n.level ~= "loot")) then
		local c = cur
		local early = (c.full or c.untilT) - t
		shut(c)
		if early > 1.5 and c.n.level == "important" then
			gone[c.n.key] = nil
			wait(c.n, c.count, true) -- (a fight began over it: it comes back after)
		end
	end
	if nextLine and (not line or t >= line.untilT) then
		local x = nextLine
		nextLine = nil
		if t - x.at < 2.5 then
			Notices.fight(x.m)
		end
	end
	if held then
		holdStep()
	end
	if behind[1] and (t - behind[1].at > Notices.SCENE_MOST or not inScene()) then
		Notices.opened(table.remove(behind, 1).card)
	end
	if bag then
		sum()
	end
	-- (what waited too long, or is over, is on the news page: it's never shown late)
	for i = #queue, 1, -1 do
		local w = queue[i]
		local over = w.n.ends and serverNow() > w.n.ends
		if over or (not fighting and t - w.at > (Notices.STALE[w.n.level] or 45)) then
			table.remove(queue, i)
			Notices.stats.dropped += 1
			if w.n.level == "important" and not over then
				note(w.n)
			end
		elseif fighting then
			w.at = t -- (the wait starts when the fight ends)
		end
	end
	local gap = if queue[1] and queue[1].n.asks then Notices.GAP - Notices.SOON else 0
	if not cur and #queue > 0 and t >= freeAt - gap and not fighting and not any(busy) then
		local w = table.remove(queue, 1) :: any
		put(w.n, w.count)
	end
end

ensure = function()
	if running or Notices.manual then
		return
	end
	running = true
	task.spawn(function()
		while cur or #queue > 0 or bag or nextLine or held or #behind > 0 do
			task.wait(0.15)
			local ok, err = pcall(Notices.step)
			if not ok then
				warn("[Notices] " .. tostring(err))
			end
		end
		running = false
	end)
end

return Notices
