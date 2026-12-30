--[[
	WHO REMEMBERS YOU, IN THE GATE (BitLeveling, ORIGINAL GAME CONTENT): pack.memoryGates. The words
	and the rules; server/HunterLive/MemoryGates stands the people up and makes the trades work.

		ALLY     somebody you got out, or who carried you out (life.mem: Memory.luau), is standing
		         inside the way in, and says why in one line. Ask, and they come along, or say what
		         they've seen, or find you a potion (api.atDoor). Never along unasked
		GRUDGE   the one whose brother didn't walk out is standing at the exit with two hired
		         Hunters: a price, a fight, or (if you told them the truth once) the same words again
		One Gate in six or so when there's such a person (api.draw), never both; and always when a
		Gate's card said they were at the tape (Memory.atGate).
		TRADES   what each job does that you can see, in a Gate or in the street
		BACK     what a Gate does to a life: cards of Returns' kind (Events/Gate_Cards, rt_g_...). The
		         one who got hurt for you, the one who won't go home, a letter from the cage, a
		         parent who rings at ten past six, what the school heard

	life.mg = { gap = Gates left, n = draws, last = "ally" | "grudge", told = { [trade] = times },
	hn = last Gate looked at, once = { [card] = age } }. Plain data. tests/memory_gates_check.luau.
]]

local Engine = script.Parent.Parent.Parent:WaitForChild("Engine")
local Rng = require(Engine:WaitForChild("Rng"))
local Memory = require(script.Parent:WaitForChild("Memory"))

local G = {}
G.GAP = { 4, 8 } -- (Gates between two of them)
G.FIRST = { 1, 3 }
G.AGAIN = 6 -- (years before the same person comes again)
G.PRICE = { 1, 3, 8, 30, 140, 1500 } -- (million won, by the Gate's rank: under half of what one pays)

-- what each of them says: by what they were when you met them (Memory's SAVED). { line, class }
G.SAYS = {
	["a kid with one shoe"] = { "I only had one shoe on, that day. Look. Two.", "assassin" },
	["a kid holding a goldfish in a bag"] = { "The goldfish lived nine years. I said I'd tell you.", "mage" },
	["a schoolkid in the wrong uniform"] = { "I was the kid in the wrong uniform. This one fits.", "fighter" },
	["a bus driver who wouldn't leave the bus"] = { "I wouldn't leave my bus. I won't leave you either.", "tanker" },
	["a nurse on her day off"] = { "It was my day off when you came for me. It's my day off now.", "healer" },
	["a man carrying his neighbor's cat"] = { "The cat's fine. She's fourteen. Where do you want me?", "ranger" },
	["a baker with flour on both hands"] = { "I was the baker. I brought rolls. And this hammer.", "tanker" },
	["a delivery rider who had stopped to help"] = { "I deliver things. Today it's me.", "assassin" },
	["a woman in a wedding coat, late for her sister"] = { "My sister named her girl after you. So here I am.", "ranger" },
	["an old man who went back for his radio"] = { "He's my granddad. He still talks about you. And the radio.", "fighter" },
	["the old man with the cat"] = { "He's my granddad. The cat's mine now. It hates me.", "ranger" },
	["a student with all of her books"] = { "You carried my books out. I've read them all since.", "mage" },
	["a busker who saved the guitar first"] = { "I had the guitar, and you had me. I still owe you a song.", "healer" },
	["a Hunter with frost in their eyebrows"] = { "I can still feel that cold. You go left, I'll go right.", "fighter" },
	["Bo from the noodle shop"] = { "You were this high, and you carried me. Climb on. I'm joking. Mostly.", "tanker" },
	["the boy at the bus stop"] = { "I was Pip. I'm still Pip. You said it was the 12. It wasn't the 12.", "ranger" },
	["a Hunter in a cage"] = { "You opened the cage. I said I'd owe you one.", nil },
}
G.DEBT = { "I carried you out once. Let's both walk, today.", "You're heavier than you look. Stay on your feet this time.", "Somebody should keep an eye on you. I've had practice." }
G.KNOWN = { "You turned up when it counted. So here I am.", "Don't look so surprised. You'd have come for me." }
G.PLAIN = { "You came for me once. It's my turn.", "I got a license because of you. Don't tell my mother that." }
G.AGAINS = { "Me again. Same deal.", "I was in the area. I wasn't. I'm here for you." }
local CLASSES = { "fighter", "tanker", "healer", "mage", "assassin", "ranger" }

-- what a job does that you can see (Careers.luau's ids). say: the line when it happens
G.TRADES = {
	paramedic = { does = "In a Gate, the first of you to go down gets straight back up.", say = "You've done this in the back of a van, in the dark. Up." },
	police = { does = "When a Gate breaks in the street, people listen to you and get clear.", say = "'Police! This way, and keep moving!' They listen. Nobody stops to film it." },
	construction = { does = "In a Gate, you can hear which floor is hollow.", say = "That floor's hollow. You'd know the sound anywhere. Stand on it." },
	office = { does = "After a Gate, you read the contract, and it pays a bit more.", say = "Page nine says overtime. Nobody reads page nine. You do: {n} more." },
	assoc_staff = { does = "In a Gate, you carry one more potion.", say = "The desk slipped one more potion in your bag. 'I never saw you,' said the desk." },
	reporter = { does = "After a Gate, you sell your own picture of it, and people learn your name.", say = "You take the picture yourself. Front page. {n}, and they spelled your name right." },
	researcher = { does = "In a Gate, the boss shows its weak point much sooner.", say = "You've read about this one. Chapter four. Watch for the weak point." },
	shop = { does = "In a Gate, there's a hot lunch for everybody, once.", say = "You open the box from the shop. It's still hot. Everybody stops, and eats." },
	collection_crew = { does = "After a Gate, you bring out two crystals more.", say = "You know where to cut. Two more, clean as glass." },
}
G.TELL = 3 -- (times a trade explains itself; after that you only see it)

function G.install(pack: any): any
	local api: any = { TRADES = G.TRADES, PRICE = G.PRICE, SAYS = G.SAYS, TELL = G.TELL }
	pack.memoryGates = api
	local returns, loops = pack.returns, pack.lifeLoops

	local function state(life: any): any
		if type(life.mg) ~= "table" then
			life.mg = { n = 0, told = {}, once = {} }
		end
		return life.mg
	end
	api.state = state
	local function dice(life: any, salt: number): any
		return { rng = Rng.seed((#tostring(life.id) * 31 + (tonumber(string.match(tostring(life.id), "%d+")) or 0) % 100003) * 17 + salt * 7919) }
	end
	local function relOf(life: any, id: any): any
		for _, r in life.relations or {} do
			if id ~= nil and r.id == id then
				return r
			end
		end
		return nil
	end
	local function cap(s: string): string
		return (string.gsub(s, "^['\"]?%l", string.upper))
	end

	-- ── who would be standing inside, and who would wait at the exit ──
	local function comes(life: any, x: any): boolean
		if x.k ~= "saved" and x.k ~= "debt" and not (x.why and x.k ~= "grudge") then
			return false
		end
		local ago = life.age - x.age
		if x.came and life.age - x.came < G.AGAIN then
			return false
		end
		if x.rel ~= nil then
			local r = relOf(life, x.rel)
			return r ~= nil and r.alive and r.userId == nil and (r.rank or 0) > 0 and (r.age or 0) >= 18 and not r.hurt
		end
		-- (a child you got out is grown before they come; anybody else has had time to learn)
		return ago >= (if x.kid then 9 elseif x.k == "debt" or x.cls then 1 else 2)
	end
	local function waits(life: any, x: any): boolean
		if (x.k ~= "grudge" and x.k ~= "left") or x.settled or x.kid or x.who == nil or life.age - x.age < 1 then
			return false
		end
		if x.rel ~= nil then
			local r = relOf(life, x.rel)
			return r ~= nil and r.alive and r.userId == nil and (r.age or 0) >= 18
		end
		return true
	end
	local function first(life: any, fits: any): any
		local list = (life.mem and life.mem.list) or {}
		local best = nil
		for i = #list, 1, -1 do
			local x = list[i]
			if x.who and fits(life, x) and (best == nil or (best.came and not x.came)) then
				best = x
			end
		end
		return best
	end
	-- a Gate: who of them it is, if anybody. seats: 0, and only a grudge will do; mine: your rank.
	-- -> { kind, n, who, line, because, ally? } | nil
	function api.draw(life: any, seats: number, mine: number): any?
		local m = type(life) == "table" and life.mem
		if not m or (life.age or 0) < 14 then
			return nil
		end
		local st = state(life)
		local ally = if seats > 0 then first(life, comes) else nil
		local foe = first(life, waits)
		-- (the Gate's own card said so: then they're there)
		local tape, sure = m.tape, false
		m.tape = nil
		if type(tape) == "table" and tape.age == life.age then
			local x = Memory.byN(life, tape.n)
			if x and x.who and seats > 0 and comes(life, x) then
				ally, foe, sure = x, nil, true
			elseif x and waits(life, x) then
				ally, foe, sure = nil, x, true
			end
		end
		if not ally and not foe then
			return nil
		end
		st.n += 1
		local d = dice(life, st.n)
		if not sure then
			st.gap = (st.gap or Rng.int(d, G.FIRST[1], G.FIRST[2])) - 1
			if st.gap > 0 then
				return nil
			end
		end
		st.gap = Rng.int(d, G.GAP[1], G.GAP[2])
		local kind = if ally and foe then (if st.last == "ally" then "grudge" else "ally") elseif ally then "ally" else "grudge"
		st.last = kind
		local x = if kind == "ally" then ally else foe
		local ago = Memory.ago(life.age - x.age)
		local out: any = { kind = kind, n = x.n, who = x.who, where = x.where }
		if kind == "ally" then
			local rel = relOf(life, x.rel)
			local known = x.what and G.SAYS[x.what]
			local rows = if x.came then G.AGAINS elseif x.k == "debt" then G.DEBT elseif rel or x.why then G.KNOWN else G.PLAIN
			out.line = if x.says and not x.came then x.says elseif known and x.k == "saved" and not x.came then known[1] else rows[x.n % #rows + 1]
			out.because = if x.why then cap(x.why) .. "."
				elseif x.k == "debt" then string.format("They carried you out of %s, %s.", x.where or "a Gate", ago)
				else string.format("You got %s out of %s, %s.", if known and string.find(known[1], "granddad", 1, true) then "their granddad" else "them", x.where or "a Gate", ago)
			local class = (rel and rel.class) or x.cls or (known and known[2]) or CLASSES[x.n % #CLASSES + 1]
			local rank = if rel then math.min(rel.rank, mine + 1) else mine - x.n % 2
			out.ally = {
				key = "ally:mem" .. x.n, name = x.who, class = class, rank = math.clamp(rank, 1, 6), power = 0,
				hp = 100, maxHp = 100, down = false, dealt = 0, healed = 0, blocked = 0, recruit = true, mem = x.n, rel_ = rel and rel.id or nil,
			}
			x.came = life.age
			x.times = (x.times or 0) + 1
		end
		return out
	end

	-- ── inside the way in ──
	-- one thing of three, whichever you ask for: { text, choices = { { i, id, label, hint, says } } }.
	-- seats: the room left in the party (none: they can't come along)
	function api.atDoor(life: any, n: number, seats: number): any?
		local x = Memory.byN(life, n)
		if not x or not x.who then
			return nil
		end
		local out: any = { text = string.format("'So,' says %s. 'I'm here. What do you need?'", x.who), choices = {} }
		local function add(id: string, label: string, hint: string, says: string)
			table.insert(out.choices, { i = #out.choices + 1, id = id, label = label, hint = hint, says = (string.gsub(says, "{who}", x.who)) })
		end
		if seats > 0 then
			add("come", "'Come with me.'", "they fight beside you in here", "{who} does up a strap. 'I thought you'd never ask.'")
		end
		add("look", "'What have you seen?'", "the boss's weak point shows much sooner", "'It's big, and it's proud,' says {who}. 'It leaves itself open when it shows off. I drew you a picture.' It's a good picture.")
		add("bag", "'Anything in the bag?'", "one more potion", "{who} had it ready in one hand. 'Drink it, this time,' says {who}. 'Don't save it for best.'")
		return out
	end

	-- ── after the Gate ──
	local function thread(life: any, k: string, who: string, where: string?, x: any?, wait: number, keep: number)
		returns.add(life, { t = "gate", k = k, who = who, where = where or "a Gate", age = life.age, said = life.age, due = life.age + wait, till = life.age + wait + keep, n = x and x.n })
	end
	-- they came along, and it's won. down: they went down in there
	function api.came(life: any, n: number, where: string?, down: boolean)
		local x = Memory.byN(life, n)
		if not x or not life.alive then
			return
		end
		if down then
			thread(life, "hurt", x.who, where, x, 0, 3)
		elseif x.times == 1 and x.rel == nil then
			thread(life, "tea", x.who, where, x, 0, 4)
		end
	end
	-- somebody you let out of a cage in there: remembered, and they write (once in four years)
	function api.freed(sim: any, life: any, name: string, class: string?, where: string?)
		local st = state(life)
		if not life.alive or (life.age or 0) < 14 or (st.freed and life.age - st.freed < 4) then
			return
		end
		st.freed = life.age
		local x = pack.memory.add(sim, life, { k = "saved", who = name, what = "a Hunter in a cage", where = where })
		x.cls = class
		thread(life, "letter", name, where, x, 1, 5)
	end

	-- ── at the exit ──
	local function speech(what: string): string
		return (string.gsub(what, "^an? ", "my "))
	end
	-- what they say, and what you can answer: { text, price, choices = { { i, id, label, hint } } }
	function api.atExit(life: any, n: number, rank: number): any?
		local x = Memory.byN(life, n)
		if not x or x.settled then
			return nil
		end
		local r = math.clamp(math.floor(rank), 1, 6)
		local price = math.min(G.PRICE[r], math.max(0, math.floor(life.money or 0)))
		local ago = Memory.ago(life.age - x.age)
		local said = if x.k == "left"
			then string.format("'%s, %s. You walked away,' says %s. '%s didn't.'", cap(x.where or "that street"), ago, x.who, cap(speech(x.what or "a friend")))
			else string.format("'%s. %s,' says %s. 'That was %s. You'll have forgotten.'", cap(x.what or "a promise"), cap(x.where or "that street"), x.who, ago)
		local again = if x.ducked then " 'Last time you walked right past me.'" else ""
		local out: any = { price = price, who = x.who, text = said .. again .. " There are two hired Hunters by the light, looking at their boots. 'You did well in there. Some of it's owed.'", choices = {} }
		local function add(id: string, label: string, hint: string?)
			table.insert(out.choices, { i = #out.choices + 1, id = id, label = label, hint = hint })
		end
		if price > 0 then
			add("paid", "Pay " .. loops.say(price), "it's settled, and they let you by")
		else
			add("broke", "Turn your pockets out", "you have nothing to give them")
		end
		add("fight", "'No. Get it over with.'", "a fight with two Hunters. Nobody dies of it")
		if x.told then
			add("words", "Say what you did. All of it.", "you told them the truth once before")
		end
		return out
	end
	local ENDS = {
		paid = "{who} counts it. Twice. 'It doesn't fix it,' says {who}. 'No,' you say. They hold the light open for you.",
		broke = "A bus ticket, a button and half a biscuit. {who} looks at them for a long time. 'Keep the biscuit,' says {who}, and lets you by.",
		words = "You say all of it. {who} knew most of it. 'Nobody's ever said it to me twice,' says {who}. They send the two Hunters home, and pay their bus fare.",
		won = "'That didn't help,' says {who}. They pick up one of the helmets, and go.",
		lost = "{who} takes {n} out of your bag, and does the zip up again. 'I thought I'd feel better,' says {who}.",
		walked = "'I'll be here next time,' says {who}.",
	}
	-- how it ended -> what's said. report: the life's page
	function api.settle(sim: any, life: any, n: number, how: string, price: number, report: any): string?
		local x = Memory.byN(life, n)
		if not x or x.settled or not ENDS[how] then
			return nil
		end
		local cost = 0
		if how == "walked" then
			x.ducked = (x.ducked or 0) + 1
			state(life).gap = math.min(state(life).gap or 2, 2)
		else
			x.settled = life.age
			if how == "paid" or how == "lost" then
				cost = math.min(price, math.max(0, math.floor(life.money or 0)))
				life.money -= cost
			end
			if how == "words" then
				x.k, x.what = "kind", "who once waited for you at an exit"
			elseif how == "paid" and x.k == "left" then
				thread(life, "bench", x.who, x.where, x, 1, 5)
			elseif how == "won" then
				loops.move(life, "name", 3)
				thread(life, "film", x.who, x.where, x, 0, 3)
			end
		end
		local text = string.gsub(string.gsub(ENDS[how], "{who}", x.who), "{n}", if cost > 0 then loops.say(cost) else "nothing")
		if report and how ~= "walked" then
			sim:push(life, report, { kind = "log", text = text, deltas = if cost > 0 then { money = -cost } else nil, thread = "people" })
		end
		return text
	end

	-- ── a trade ──
	function api.trade(life: any): (string?, any?)
		local id = type(life) == "table" and type(life.career) == "table" and life.career.id or nil
		return if G.TRADES[id] then id else nil, G.TRADES[id]
	end
	-- its line, while it's still news: nil after TELL times
	function api.says(life: any, id: string, n: number?): string?
		local st = state(life)
		st.told[id] = (st.told[id] or 0) + 1
		if st.told[id] > G.TELL then
			return nil
		end
		return (string.gsub(G.TRADES[id].say, "{n}", if n then loops.say(n) else ""))
	end
	-- (what the contract, or the picture, is worth after a Gate of that rank)
	function api.extra(id: string, rank: number): number
		return math.max(1, math.floor(G.PRICE[math.clamp(math.floor(rank), 1, 6)] * (if id == "reporter" then 0.25 else 0.35)))
	end
	for id, t in G.TRADES do
		local def = pack.careers and pack.careers[id]
		if def and def.desc then
			def.desc ..= " " .. t.does
		end
	end

	-- ── and into the life ──
	local KIN = { mother = 1, father = 1, parent = 1, grandparent = 1, guardian = 1 }
	local function near(life: any, fits: any): any
		local best = nil
		for _, r in life.relations or {} do
			if r.alive and r.userId == nil and fits(r) and (best == nil or (r.bond or 0) > (best.bond or 0)) then
				best = r
			end
		end
		return best
	end
	function api.year(_sim: any, life: any)
		local gw = life.gw
		if not life.alive or life.age < 13 or type(gw) ~= "table" or type(gw.history) ~= "table" then
			return
		end
		local st = state(life)
		local was, hard, done = st.hn or gw.hn or 0, false, nil
		st.hn = gw.hn or 0
		for _, h in gw.history do
			if (h.hn or 0) > was and h.won ~= nil and h.role ~= "declined" then
				hard = hard or h.won == false
				done = if h.won then h else done
			end
		end
		hard = hard or (type(life.carry) == "table" and life.carry.closeAt == life.age)
		local function once(k: string, who: string, where: string?)
			if not st.once[k] then
				st.once[k] = life.age
				thread(life, k, who, where, nil, 0, 3)
			end
		end
		if done and life.age <= 17 and life.flags.licensed then
			once("school", "the head", done.place)
		end
		local kid = (done or hard) and life.age >= 24 and near(life, function(r)
			return r.kind == "child" and (r.age or 0) >= 6 and (r.age or 0) <= 12
		end)
		if kid then
			once("class", kid.first)
		end
		local kin = hard and life.age >= 16 and near(life, function(r)
			return KIN[r.kind] ~= nil and (r.bond or 0) >= 35
		end)
		if kin then
			once("worry", kin.first)
		end
	end
	-- what an answer does to who it's about, past the card's own result
	local AFTER = {
		rt_g_hurt = { "friend", nil, "grapes" },
		rt_g_tea = { "friend", "team", nil },
		rt_g_letter = { nil, "letter", nil },
		rt_g_film = { nil, nil, "kind" },
	}
	local function engine(name: string): any
		local ok, m = pcall(function()
			return require(Engine:WaitForChild(name)) :: any
		end)
		return if ok then m else nil
	end
	local function befriend(sim: any, life: any, x: any): any
		local rel = relOf(life, x.rel)
		if not rel then
			local HW = engine("HunterWorld")
			local okR, mine = pcall(function()
				return HW.playerRank(sim, life)
			end)
			rel = sim:addRelation(life, { kind = "friend", name = x.who, bond = 62, age = math.clamp(life.age + x.n % 9 - 4, 19, 70), rank = math.clamp(if okR then mine or 1 else 1, 1, 6), hunter = true })
			if rel then
				x.rel = rel.id
				rel.memory = x.n
				rel.class = x.cls or rel.class
			end
		end
		return rel
	end
	local after = returns.afterChoice
	returns.afterChoice = function(sim: any, life: any, event: any, choice: any)
		local what = event and AFTER[event.id]
		local th = what and life.back and life.back.now and life.back.list[life.back.now]
		local x = th and th.n and Memory.byN(life, th.n)
		local act = what and what[table.find(event.choices, choice) or 0]
		after(sim, life, event, choice)
		if not act or not th then
			return
		end
		if act == "letter" then
			if pack.carry then
				pack.carry.state(life).letter = th.who
			end
		elseif x and act == "friend" then
			befriend(sim, life, x)
		elseif x and act == "team" then
			local rel = befriend(sim, life, x)
			local Party = engine("Party")
			if rel and Party then
				pcall(Party.addMember, sim, life, rel, nil, "memory")
			end
		elseif x and act == "grapes" then
			x.k, x.what, x.where, x.age, x.settled = "grudge", "a bag of grapes", "the ward", life.age, nil
		elseif x and act == "kind" then
			x.k, x.what = "kind", "who got a pot of soup from you"
		end
	end
	local story = pack.lifeStory
	if story then
		local year = story.year
		story.year = function(sim: any, life: any, report: any, ...)
			api.year(sim, life) -- (before Returns looks at what's due)
			year(sim, life, report, ...)
		end
		-- (told the truth once: it's remembered at the exit)
		local told = story.afterChoice
		story.afterChoice = function(sim: any, life: any, event: any, choice: any, report: any, ...)
			local truth = event and ({ mem_left_1 = { true, true, false }, mem_left_2 = { true, false, false } })[event.id]
			if truth and life.mem then
				local x = Memory.byN(life, life.mem.now)
				local i = table.find(event.choices, choice)
				if x and i and truth[i] then
					x.told = true
				end
			end
			return told(sim, life, event, choice, report, ...)
		end
	end
	return api
end

return G
