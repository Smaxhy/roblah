--[[
	THE WAYS ON (BitLeveling, ORIGINAL, pure). A cleared Gate shows two ways into the next one beside its EXIT, each
	with a sign that says what is in there and what it pays before anybody goes in. What is picked is a real Gate of
	about the Hunter's own rank with that really in it (server/HunterLive/DungeonWays), and the pay that was on the
	sign stands in a chest of its own beside the boss's.

		WaysOn.DEFS[id]    one kind: name, line (what is in there), color, pays (what sort of thing it brings), ranks,
		                   more (how much more or less danger than the Gate alone), needs (who has to be in the life),
		                   and what the server builds it from: goal, layout, event, turn, few, mood
		WaysOn.order       every id, in order
		WaysOn.fits(id, info) -> boolean     info = { rank, rival = bool, known = bool }
		WaysOn.weight(id, info) -> number    what fits the Hunter now comes more often: info.need = { weapon, rank,
		                                     crystals, parts, people, rest }, info.seen = { [id] = times }
		WaysOn.pair(info, rng) -> { a, b }   two of them: never the last two again (info.last), never the one just
		                                     walked (info.was), and never two that bring the same sort of thing. After
		                                     ALONE Gates with nobody in them (info.alone) one of the two has somebody in it.
		                                     While there is a kind they have never seen, one of the two is one
		WaysOn.pay(id, rank, class) -> pay   { crystals, money, weapon = class, xp, parts = { [id] = n }, core, wear,
		                                     scroll, bond }: the sign's words and the chest are read off this one table
		WaysOn.part(pay, share) -> pay       what is left of it when the race was lost or the clock ran out
		WaysOn.payWords(pay, cash, names) -> string
		WaysOn.words(id, who) -> name, line  with whoever it is about in it
		WaysOn.danger(risk, id) -> number    1 (Low) .. 5 (Extreme)
]]
local WaysOn = {}

-- (a sign is read in passing: a name of three or four words, and a line of about eight)
WaysOn.DEFS = {
	vein = {
		name = "A rich vein", line = "Crystals grow out of the floor in every hall. Run into them.",
		color = { 96, 214, 255 }, pays = "crystals", ranks = { 1, 6 }, more = 0, chest = "The heart of the vein",
		start = { "", "You can hear it from the door. The whole Gate is humming." },
		last = "The heart of the vein lies open. It's yours.",
	},
	arms = {
		name = "An armed band", line = "Elites with good weapons. The best one is for your class.",
		color = { 255, 122, 92 }, pays = "weapon", ranks = { 1, 6 }, more = 1, chest = "The band's best weapon", goal = "clear",
		start = { "", "Somebody has sharpened a lot of blades in here. Not long ago, either." },
		last = "They won't need it now. It fits your hand.",
	},
	known = {
		name = "{who} is in there", line = "{who} is trapped inside. Get {who} out.",
		color = { 255, 190, 104 }, pays = "bond", ranks = { 1, 6 }, more = 0, needs = "known", chest = "{who}'s thank-you", goal = "clear", event = "rescue",
		start = { "{who}", "Hello? Is somebody there? It's me! I'm further in!" },
		last = "{who} left this for you at the door, and wouldn't take it back.",
	},
	rival = {
		name = "Race {who}", line = "{who} went in two minutes ago. Get to the boss first.",
		color = { 196, 132, 255 }, pays = "race", ranks = { 1, 6 }, more = 0, needs = "rival", chest = "The winner's share", goal = "clear",
		start = { "{who}", "Oh, it's you. Try to keep up. I'll save you a chair at the end." },
		last = "First to the boss. The winner's share is yours.", late = "Second place. {who} has left you the small ones.",
	},
	unmapped = {
		name = "A hall on no map", line = "One hall isn't on the map. It's full, and it's guarded.",
		color = { 240, 214, 138 }, pays = "scroll", ranks = { 1, 6 }, more = 1, chest = "What the map left out", event = "vault",
		start = { "The map", "The map stops after the first door. Somebody has written: 'and then?'" },
		last = "You fill in the empty part of the map. This was under it.",
	},
	breaking = {
		name = "About to break", line = "The city needs it shut fast. Beat the clock.",
		color = { 255, 92, 78 }, pays = "money", ranks = { 1, 6 }, more = 1, chest = "The city's reward", goal = "clear",
		start = { "Radio", "It can break any minute. Be quick in there, and we pay well." },
		last = "In time! The street outside is still a street.", late = "The wardens held it at the door. The city pays you what is left.",
	},
	quiet = {
		name = "A quiet one", line = "Few monsters, one big sleeper. Good for the Forge.",
		color = { 150, 206, 172 }, pays = "parts", ranks = { 1, 6 }, more = -1, chest = "A miner's old box", goal = "clear", few = 0.55, mood = "asleep",
		start = { "", "Shhh. Something very big is snoring at the far end." },
		last = "Nobody has opened this box in years. It's all good stuff.",
	},
	hunt = {
		name = "One strong thing", line = "One named beast. It runs when it's hurt: follow it.",
		color = { 226, 84, 104 }, pays = "core", ranks = { 2, 6 }, more = 1, chest = "The beast's heart", goal = "hunt", layout = "linear",
		start = { "", "Claw marks, higher than your head. It knows you're here." },
		last = "It gave you a good run. Its core is still warm.",
	},
	captives = {
		name = "People inside", line = "They sit in cages in there, and there is not much time.",
		color = { 255, 214, 120 }, pays = "money", ranks = { 1, 6 }, more = 0, chest = "The families' thanks", goal = "captives",
		start = { "Radio", "We can hear them in there. Bring out as many as you can." },
		last = "There is a queue of people outside who want to shake your hand.",
	},
	hoard = {
		name = "Take what you dare", line = "Piles of treasure. Each one you take wakes more.",
		color = { 255, 200, 66 }, pays = "money", ranks = { 1, 6 }, more = 1, chest = "The last pile", goal = "hoard", layout = "linear",
		start = { "", "Gold, all over the floor. And a sign: 'Please don't.'" },
		last = "This pile didn't wake anybody. Lucky.",
	},
	pup = {
		name = "A lost pup", line = "It has the scent of something buried. Follow it.",
		color = { 214, 164, 112 }, pays = "wear", ranks = { 1, 2 }, more = -1, chest = "What the pup dug up", goal = "pup",
		start = { "", "A small wet nose finds your hand. Then it runs ahead and looks back." },
		last = "The pup sits down on it and won't move until you look.",
	},
	owed = {
		name = "Somebody owes you", line = "{who} is waiting inside, and fights beside you.",
		color = { 122, 226, 160 }, pays = "help", ranks = { 1, 6 }, more = -1, needs = "owed", chest = "Half of everything", goal = "clear",
		start = { "{who}", "There you are. I said I'd pay you back. Where do you want me?" },
		last = "Half each. {who} counted it twice, and gave you the bigger half.",
	},
	champion = {
		name = "Their champion", line = "It steps out alone and calls you. Beat it well.",
		color = { 255, 156, 74 }, pays = "xp", ranks = { 1, 6 }, more = 1, chest = "The champion's helmet", goal = "clear", turn = "duel",
		start = { "", "A drum, slow and loud. They have been told you were coming." },
		last = "You learned more in there than in a month of practice.",
	},
	stones = {
		name = "The singing stones", line = "Step on the stones in the order they light up.",
		color = { 128, 160, 255 }, pays = "scroll", ranks = { 1, 6 }, more = -1, chest = "The song, written down", goal = "stones",
		start = { "", "Three notes, over and over. You'll be humming it all week." },
		last = "The stones go quiet. Somebody wrote the song down, and it still works.",
	},
	feud = {
		name = "Two packs at war", line = "They hate each other more than you. Pick a side, or wait.",
		color = { 236, 128, 196 }, pays = "crystals", ranks = { 3, 6 }, more = 0, chest = "Both packs' crystals", goal = "feud", layout = "linear",
		start = { "", "Two kinds of footprints. Neither of them is running from you." },
		last = "They fought over this for years. Nobody is left to complain.",
	},
}
WaysOn.order = { "vein", "arms", "known", "rival", "unmapped", "breaking", "quiet", "hunt", "captives", "hoard", "pup", "owed", "champion", "stones", "feud" }
WaysOn.DANGER = { "Low", "Moderate", "High", "Severe", "Extreme" }

-- what the sign promises, E to S, on top of what every cleared Gate pays (docs/BALANCE.md, "The ways on": a third to
-- a half more of one thing, and nothing more of the rest)
local TABLE = {
	vein = { crystals = { 7, 11, 16, 22, 30, 40 } },
	feud = { crystals = { 7, 11, 16, 22, 30, 40 } },
	arms = {},
	known = { bond = 12, money = { 3, 5, 9, 18, 36, 90 } },
	rival = { money = { 4, 8, 14, 26, 52, 120 }, crystals = { 4, 6, 9, 13, 18, 24 } },
	unmapped = { money = { 2, 4, 8, 16, 32, 80 }, scroll = { "sc_edge", "sc_edge", "sc_keen", "sc_keen", "sc_hidden", "sc_hidden" } },
	breaking = { money = { 7, 13, 24, 46, 90, 220 } },
	captives = { money = { 5, 10, 18, 34, 68, 170 } },
	hoard = { money = { 4, 8, 15, 28, 56, 140 } },
	quiet = { parts = { { ingot = 1, thread = 1 }, { ingot = 2, thread = 1 }, { ingot = 2, thread = 2 }, { ingot = 3, thread = 2 }, { ingot = 3, thread = 3, focus = 1 }, { ingot = 4, thread = 4, focus = 1 } } },
	hunt = { core = 1, crystals = { 3, 5, 8, 11, 15, 20 } },
	pup = { wear = true },
	owed = { crystals = { 4, 6, 9, 13, 18, 24 }, potion = 1 },
	champion = { xp = { 45, 80, 170, 320, 480, 700 } },
	stones = { scroll = { "sc_mend", "sc_burst", "sc_burst", "sc_ward", "sc_ward", "sc_ward" } },
}
WaysOn.LATE = 1 / 3 -- (of the money and the crystals: second place, or the clock ran out)

local function rankOf(rank: any): number
	return math.clamp(math.floor(tonumber(rank) or 1), 1, 6)
end
function WaysOn.pay(id: string, rank: any, class: string?): any
	local r = rankOf(rank)
	local out: any = {}
	for what, v in TABLE[id] or {} do
		out[what] = if type(v) == "table" then (if type(v[r]) == "table" then table.clone(v[r]) else v[r]) else v
	end
	if id == "arms" then
		out.weapon = class or "fighter"
	end
	return out
end
function WaysOn.part(pay: any, share: number): any
	local out = table.clone(pay)
	for _, k in { "money", "crystals", "xp" } do
		out[k] = if pay[k] then math.max(1, math.floor(pay[k] * share + 0.5)) else nil
	end
	return out
end
local CLASS = { fighter = "Fighter", mage = "Mage", assassin = "Assassin", tanker = "Tanker", ranger = "Ranger", healer = "Healer" }
local PARTS = { ingot = { "ingot", "ingots" }, thread = { "thread", "threads" }, focus = { "crystal focus", "crystal focuses" } }
-- cash: how this game says money; scrolls: { [id] = name }
function WaysOn.payWords(pay: any, cash: (number) -> string, scrolls: { [string]: string }?): string
	local out: { string } = {}
	if pay.weapon then
		local name = CLASS[pay.weapon] or "Hunter"
		table.insert(out, name .. "'s weapon, 2+ stars") -- (short: it has one line on a phone's card)
	end
	if pay.wear then
		table.insert(out, "something good to wear")
	end
	if pay.core then
		table.insert(out, "a monster core")
	end
	if pay.scroll then
		local name = scrolls and scrolls[pay.scroll]
		table.insert(out, if name then "a " .. name else "a scroll")
	end
	for _, id in { "ingot", "thread", "focus" } do
		local n = pay.parts and pay.parts[id] or 0
		if n > 0 then
			table.insert(out, string.format("%d %s", n, PARTS[id][if n == 1 then 1 else 2]))
		end
	end
	if pay.xp then
		table.insert(out, string.format("%d Hunter XP", pay.xp))
	end
	if pay.crystals then
		table.insert(out, string.format("%d crystals", pay.crystals))
	end
	if pay.money then
		table.insert(out, cash(pay.money))
	end
	if pay.potion then
		table.insert(out, "a friend beside you")
	end
	if pay.bond then
		table.insert(out, "a friend for life")
	end
	local n = #out
	local s = if n <= 1 then out[1] or "" else table.concat(out, ", ", 1, n - 1) .. " and " .. out[n]
	return string.upper(string.sub(s, 1, 1)) .. string.sub(s, 2)
end
local function say(s: string, who: string?): string
	return (string.gsub(s, "{who}", (string.gsub(who or "Somebody", "%%", "%%%%"))))
end
WaysOn.say = say
function WaysOn.words(id: string, who: string?): (string, string)
	local d = WaysOn.DEFS[id]
	return say(d.name, who), say(d.line, who)
end
function WaysOn.danger(risk: any, id: string): number
	return math.clamp(math.floor(tonumber(risk) or 1) + (WaysOn.DEFS[id] and WaysOn.DEFS[id].more or 0), 1, #WaysOn.DANGER)
end

-- ── which two ───────────────────────────────────────────────────────────────
function WaysOn.fits(id: string, info: any): boolean
	local d = WaysOn.DEFS[id]
	local r = rankOf(info.rank)
	return d ~= nil and r >= d.ranks[1] and r <= d.ranks[2] and (d.needs == nil or info[d.needs] ~= nil and info[d.needs] ~= false)
end
WaysOn.NEW = 2.2 -- (one they have never seen)
-- (what a Hunter could do with now, and which ways bring it)
WaysOn.NEED = {
	weapon = { arms = 3.5, hunt = 1.5, quiet = 1.5 },
	rank = { champion = 3, breaking = 1.6, rival = 1.6 },
	crystals = { vein = 2.5, feud = 2.5 },
	parts = { quiet = 2, hunt = 1.6 },
	people = { captives = 2.5, known = 2, owed = 2, rival = 1.6 }, -- (two Gates with nobody in them)
	rest = { owed = 2.5, quiet = 1.8, pup = 1.6, stones = 1.4 }, -- (they fell in the last one)
}
function WaysOn.weight(id: string, info: any): number
	local w = 1
	for what, list in WaysOn.NEED do
		if info.need and info.need[what] then
			w *= list[id] or 1
		end
	end
	local seen = tonumber(info.seen and info.seen[id]) or 0
	return w * (if seen == 0 then WaysOn.NEW elseif seen >= 4 then 0.8 else 1)
end
-- (the ways with somebody in them. After ALONE Gates without one, one of the two always has: a long run of Gates with
-- nothing but monsters is what an hour of them used to feel like)
WaysOn.PEOPLE = { captives = true, known = true, owed = true, rival = true }
WaysOn.ALONE = 3
local function key(a: string, b: string): string
	return if a < b then a .. "+" .. b else b .. "+" .. a
end
WaysOn.key = key
function WaysOn.pair(info: any, rng: any): { string }
	local last = info.last and #info.last == 2 and key(info.last[1], info.last[2]) or nil
	local function draw(but: { [string]: boolean }, not_: string?, some: { [string]: boolean }?): string?
		local list, total = {}, 0
		for _, id in WaysOn.order do
			if WaysOn.fits(id, info) and not but[id] and (some == nil or some[id]) then
				local other = not_ and WaysOn.DEFS[not_]
				if not other or (WaysOn.DEFS[id].pays ~= other.pays and key(id, not_ :: string) ~= last) then
					local w = WaysOn.weight(id, info)
					table.insert(list, { id = id, w = w })
					total += w
				end
			end
		end
		local x = rng:NextNumber() * total
		for _, e in list do
			x -= e.w
			if x <= 0 then
				return e.id
			end
		end
		return if #list > 0 then list[#list].id else nil
	end
	local was: { [string]: boolean } = {}
	if info.was then
		was[info.was] = true
	end
	-- (as long as there is a kind they have never seen, one of the two is one: played from D-rank to B-rank, there were
	-- ten minutes with two old ones at every door)
	local fresh: { [string]: boolean } = {}
	for _, id in WaysOn.order do
		fresh[id] = if (tonumber(info.seen and info.seen[id]) or 0) == 0 then true else nil
	end
	local a = if (tonumber(info.alone) or 0) >= WaysOn.ALONE then draw(was, nil, WaysOn.PEOPLE) else nil
	a = a or draw(was, nil, fresh) or draw(was, nil)
	local b = a and (if fresh[a :: string] then nil else draw(was, a, fresh)) or draw(was, a)
	-- (the new one isn't always on the same side)
	if rng:NextNumber() < 0.5 then
		a, b = b, a
	end
	return { a :: string, b :: string }
end

return WaysOn
