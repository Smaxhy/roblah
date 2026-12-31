--[[
	THE FAMILY (BitLeveling, ORIGINAL GAME CONTENT): pack.family. Everybody at home is somebody, and
	how things are with them changes how you play. The words are FamilyData.luau, the cards
	Events/Family_*.luau (written with FamilyKit.luau), the page client/UI/FamilyPage.luau.

	WHO THEY ARE   rel.fy: a habit, a wish for you, one thing you did that they remember; their job
	               is Bonds' own (what it gives you), and their worry is read off how things are.
	MOOD           api.mood(life): "close", "fine", "cold" or "alone". Everything below follows it.
	WHAT IT DOES   api.helps / api.misses say every one of these in a line, on the page and on cards
	  close home   school and training are paid till 18; your first gear; Health and Mana come back half
	               again as fast in the city; a meal before a Gate; once a Gate the voice of somebody
	               Bound to you gets you up (Carry.turn); a brother or sister who awakens can join you
	  cold, alone  none of that. One more thing to do a year, and you hit harder: nobody's waiting
	  the old      grandparents teach you one move with a broom, that turns out to be real (Bonds.moves)
	WHAT YOU DO    money sent, visits, promises, the Gates you leave open near them (api.there: who of
	               the family is there). Each card is about one of them, and they remember it (mem).
	GROWING OLD    nobody in a family dies on a dice roll any more: Sim.passive asks api.fades. First a
	               sign, on a card with something to do about it (time, a doctor, or believing them);
	               years later the last card; then what they left is yours (life.fam.keep, FamilyData KEEPS)
	BIG DAYS       licence, first Gate, a better letter, a crown, a first home, a bad loss: who came
	THE NEXT LIFE  keepsakes and one story go to the heir (api.inherit); a new life of the same name
	               finds one of them in the attic (data.famLeft)

	life.fam = { cards = { [card id] = rel.id }, keep = { { k, who, at } }, seen = {}, last = age,
	raids = n (last year's), lost = n, sent = n, alone = years, fed = true?, taught = { who, at }? }
	rel.fy = { h, w, wAt, wN?, m, mAt, job?, away?, s = { k, at, due?, did? }?, kept? }
	Plain data. tests/family_check.luau.
]]
local Engine = script.Parent.Parent.Parent:WaitForChild("Engine")
local Money = require(Engine:WaitForChild("Money"))
local Rng = require(Engine:WaitForChild("Rng"))
local K = require(script.Parent:WaitForChild("FamilyKit"))
local D = require(script.Parent:WaitForChild("FamilyData"))
local Acts = require(script.Parent:WaitForChild("FamilyActs"))
local Talk = require(script.Parent:WaitForChild("FamilyTalk"))

local F = {}
local CLASS = { fighter = "Fighter", tanker = "Tanker", mage = "Mage", healer = "Healer", assassin = "Assassin", ranger = "Ranger" }
F.KIN = { mother = 1, father = 1, parent = 1, guardian = 1, grandparent = 1, sibling = 1, partner = 1, child = 1 }
F.PARENT = { mother = 1, father = 1, parent = 1, guardian = 1 }
F.OLD = { mother = 1, father = 1, parent = 1, guardian = 1, grandparent = 1 }
F.ADULT = 16
-- how much each thing is worth, in one place
F.PAYS = 55 -- (a parent this close pays for lessons, and buys the first gear)
F.TEACHES = 65 -- (a grandparent this close teaches you the broom)
F.VOICE = { bond = 90, home = 60, heal = 0.45, mana = 0.25 }
F.REST = 0.5 -- (a good home: Health and Mana come back this much faster between Gates)
F.MEAL = { guardPts = 0.04, heal = 0.05 }
F.ALONE = { after = 2, dmg = 0.06, time = 1 } -- (years of it before it counts)
F.GEAR = "gw_raid_vest"
F.GAP = { child = 3, teen = 3, grown = 5 } -- (years between two ordinary cards)
F.DAYS = { "licence", "gate", "rank", "crown", "home", "loss" }

local function hash(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 2147483647
	end
	return h
end
local function dice(life: any, salt: string): any
	return { rng = Rng.seed(hash(tostring(life.id) .. ":" .. tostring(life.age) .. ":fam:" .. salt)) }
end
local function has(list: any, x: any): boolean
	return type(list) == "table" and table.find(list, x) ~= nil
end
local function starts(s: any, p: string): boolean
	return type(s) == "string" and string.sub(s, 1, #p) == p
end

function F.install(pack: any): any
	local api: any = { KIN = F.KIN, DATA = D, META = K.META, HERE = K.HERE, VOICE = F.VOICE, REST = F.REST }
	pack.family = api
	pack.relationKinds.guardian = pack.relationKinds.guardian or { name = "As good as family", family = true }

	local function state(life: any): any
		local f = life.fam
		if type(f) ~= "table" then
			f = { last = -9, raids = 0, lost = 0, sent = 0, alone = 0 }
			life.fam = f
		end
		for _, k in { "cards", "keep", "seen" } do
			f[k] = if type(f[k]) == "table" then f[k] else {}
		end
		return f
	end
	api.state = state

	-- ── who is family ──
	local function isKin(r: any): boolean
		return F.KIN[r.kind] ~= nil and r.userId == nil
	end
	api.isKin = isKin
	function api.all(life: any): { any }
		local out = {}
		for _, r in life.relations or {} do
			if isKin(r) and r.alive then
				table.insert(out, r)
			end
		end
		return out
	end
	-- the closest of these kinds (want: a test of its own)
	local function near(life: any, kinds: any?, want: ((any) -> boolean)?): any?
		local best = nil
		for _, r in api.all(life) do
			if (kinds == nil or kinds[r.kind]) and (want == nil or want(r)) and (best == nil or (r.bond or 0) > (best.bond or 0)) then
				best = r
			end
		end
		return best
	end
	api.near = near
	local function byId(life: any, id: any): any?
		for _, r in life.relations or {} do
			if id ~= nil and r.id == id then
				return r
			end
		end
		return nil
	end
	-- Gran or Grandpa: what the name says; else how they look; else it's dealt (and they look like it)
	local function gran(life: any, r: any): string
		local fy = type(r.fy) == "table" and r.fy or nil
		if fy and fy.g then
			return if fy.g == "f" then "Gran" else "Grandpa"
		end
		local all = pack.names or {}
		local here = type(all.byCountry) == "table" and life.bornCountry and all.byCountry[life.bornCountry] or all
		local f = type(here.f) == "table" and table.find(here.f, r.first) ~= nil
		local m = type(here.m) == "table" and table.find(here.m, r.first) ~= nil
		local body = type(r.look) == "table" and r.look.body
		local she = if f ~= m then f elseif body == "feminine" then true elseif body == "masculine" then false else hash(tostring(r.first)) % 2 == 0
		if fy then
			fy.g = if she then "f" else "m"
			if type(r.look) == "table" then
				r.look.body = if she then "feminine" else "masculine"
			end
		end
		return if she then "Gran" else "Grandpa"
	end
	-- what you call them
	function api.call(life: any, r: any): string
		if r.kind == "mother" then
			return "Mom"
		elseif r.kind == "father" then
			return "Dad"
		elseif r.kind == "grandparent" then
			local word = gran(life, r)
			for _, o in life.relations or {} do
				if o ~= r and o.kind == "grandparent" then
					return word .. " " .. r.first
				end
			end
			return word
		end
		return tostring(r.first)
	end
	local call = api.call
	-- who that is, for somebody who last heard of them ten years ago: "your mum Chaewon", "your sister Yejun"
	function api.whose(life: any, r: any): string
		local said = call(life, r)
		if said ~= r.first then
			return "your " .. string.lower(string.match(said, "^%S+") or said) .. " " .. tostring(r.first)
		end
		return if pack.fallout then pack.fallout.called(life, r) else said
	end
	-- an habit, a wish, a memory: dealt once, the same for the same life
	local function fill(life: any, r: any)
		local fy = r.fy
		if type(fy) ~= "table" then
			fy = {}
			r.fy = fy
		end
		local old = F.OLD[r.kind] ~= nil
		if fy.h == nil then
			local taken, list = {}, {}
			for _, o in life.relations do
				if type(o.fy) == "table" and o.fy.h then
					taken[o.fy.h] = true
				end
			end
			for _, h in D.HABITS do
				if not taken[h.k] and (h.who == nil or (h.who == "old") == old) then
					table.insert(list, h.k)
				end
			end
			fy.h = if #list > 0 then list[hash(tostring(life.id) .. ":habit:" .. tostring(r.id) .. tostring(r.first)) % #list + 1] else "stairs"
		end
		if fy.m == nil then
			local list = D.MEMORY[r.kind] or D.MEMORY.guardian
			fy.m = list[hash(tostring(life.id) .. ":mem:" .. tostring(r.id)) % #list + 1]
		end
	end
	local HABIT = {}
	for _, h in D.HABITS do
		HABIT[h.k] = h
	end
	api.HABIT = HABIT
	local function wish(life: any, r: any)
		local fy = r.fy
		local list = {}
		for _, w in D.WISHES do
			if not (fy.had and fy.had[w.k]) and w.ok(life, r) then
				table.insert(list, w)
			end
		end
		local w = if #list > 0 then list[hash(tostring(life.id) .. ":wish:" .. tostring(r.id) .. ":" .. tostring(life.age)) % #list + 1] else nil
		fy.w, fy.wAt = w and w.k, life.age
		fy.wN = if w and w.mark then w.mark(life) else nil
	end
	-- everybody is somebody: called by the year, and by whoever looks at them
	function api.join(life: any): any
		local f = state(life)
		for _, r in life.relations or {} do
			if isKin(r) and r.alive and (type(r.fy) ~= "table" or r.fy.h == nil or r.fy.m == nil) then
				fill(life, r)
				wish(life, r)
			end
		end
		return f
	end

	-- ── how things are at home ──
	function api.mood(life: any): string
		local n, sum, best = 0, 0, 0
		for _, r in api.all(life) do
			if (r.age or 0) >= 3 then
				n += 1
				sum += r.bond or 0
				best = math.max(best, r.bond or 0)
			end
		end
		if n == 0 then
			return "alone"
		elseif best < 45 or sum / n < 35 then
			return "cold"
		elseif best >= 75 and sum / n >= 55 then
			return "close"
		end
		return "fine"
	end
	local function home(life: any): number
		return if type(life.loops) == "table" and type(life.loops.bar) == "table" then life.loops.bar.home or 50 else 50
	end
	-- on your own for long enough that it has become who you are
	function api.alone(life: any): boolean
		return (life.age or 0) >= F.ADULT and type(life.fam) == "table" and (life.fam.alone or 0) >= F.ALONE.after
	end
	-- do they live under your roof?
	local function under(life: any, r: any): boolean
		return r.kind == "partner" or (r.kind == "child" and (r.age or 0) < 18) or (type(r.fy) == "table" and r.fy.live == true) or (life.age or 0) < 18
	end
	api.under = under
	-- somebody grown who lives with you, in a place of your own (the closest of them)
	function api.housemate(life: any): any?
		return if (life.age or 0) < 18 then nil else near(life, nil, function(r)
			return r.kind ~= "child" and under(life, r)
		end)
	end
	-- who of the family is there: in this district (nil: at home). For anything that breaks near them
	function api.there(life: any, district: string?): { any }
		local out = {}
		if type(life) ~= "table" then
			return out
		end
		local f = state(life)
		for _, r in api.all(life) do
			local where = if under(life, r) then life.district elseif type(r.fy) == "table" and r.fy.away then nil else (f.home or life.district)
			if where ~= nil and where == (district or life.district) then
				table.insert(out, r)
			end
		end
		table.sort(out, function(a, b)
			return if (a.bond or 0) ~= (b.bond or 0) then (a.bond or 0) > (b.bond or 0) else tostring(a.id) < tostring(b.id)
		end)
		return out
	end

	-- ── what a good home gives ── (each is said in one line by api.helps)
	-- who pays for your lessons, till you're 18
	function api.payer(life: any): any?
		if (life.age or 0) >= 18 or (life.age or 0) < 5 then
			return nil
		end
		return near(life, F.OLD, function(r)
			return (r.bond or 0) >= F.PAYS and not (type(r.fy) == "table" and r.fy.job == "lost")
		end)
	end
	local PAID = { school = true, training = true }
	function api.cost(life: any, act: any, base: number): number
		return if base > 0 and PAID[act.category or ""] and api.payer(life) then 0 else base
	end
	-- said where the price would stand (UI/DoTab): "Mum pays"
	function api.paid(life: any, act: any): string?
		local r = if (act.cost or 0) > 0 and PAID[act.category or ""] then api.payer(life) else nil
		return if r then call(life, r) .. " pays" else nil
	end
	-- Health and Mana between Gates (server/HunterLive: out of a fight, in the city)
	function api.rest(life: any): number
		if type(life) ~= "table" or type(life.fam) ~= "table" or home(life) < F.VOICE.home then
			return 0
		end
		local m = api.mood(life)
		return if m == "close" then F.REST elseif m == "fine" then F.REST / 2 else 0
	end
	-- the one you hear when you're nearly done
	function api.voice(life: any): any?
		if type(life) ~= "table" or home(life) < F.VOICE.home then
			return nil
		end
		return near(life, nil, function(r)
			return (r.bond or 0) >= F.VOICE.bond and (r.age or 0) >= 4
		end)
	end
	function api.voiceLine(life: any, r: any): string
		local list = D.VOICE[r.kind] or D.VOICE.guardian
		local n = type(life.carry) == "table" and life.carry.n or 0
		return call(life, r) .. ": " .. list[(hash(tostring(r.id)) + n) % #list + 1]
	end
	-- what they left you: the newest few count
	function api.kept(life: any): { any }
		local out = {}
		local list = type(life.fam) == "table" and life.fam.keep or {}
		for i = #list, math.max(1, #list - D.KEEP_MOST + 1), -1 do
			local d = D.KEEPS[list[i].k]
			if d then
				table.insert(out, { k = list[i].k, who = list[i].who, at = list[i].at, name = d.name, does = d.does, story = d.story, def = d })
			end
		end
		return out
	end
	-- in a Gate, all of it together: { [live key] = share } (server/HunterLive/Power caps it)
	function api.gate(life: any): { [string]: number }
		local out: { [string]: number } = {}
		local function add(k: string, n: number)
			out[k] = (out[k] or 0) + n
		end
		if type(life) ~= "table" or type(life.fam) ~= "table" then
			return out
		end
		for _, x in api.kept(life) do
			if x.def.gate then
				add(x.def.gate, x.def.n)
			end
		end
		if life.fam.fed then
			for k, n in F.MEAL do
				add(k, n)
			end
		end
		if api.alone(life) then
			add("dmg", F.ALONE.dmg)
		end
		return out
	end
	function api.sum(life: any, key: string): number
		local n = 0
		for _, x in api.kept(life) do
			if x.def.life == key then
				n += x.def.n
			end
		end
		return n
	end
	-- one more thing to do a year: nobody's Sunday to keep
	function api.extraTime(life: any): number
		return if api.alone(life) then F.ALONE.time else 0
	end

	-- every one of them in a line: what they do for you now
	function api.helps(life: any): { any }
		local out = {}
		local function add(k: string, who: any?, text: string)
			table.insert(out, { k = k, who = who and who.id or nil, text = text })
		end
		local f = state(life)
		local payer = api.payer(life)
		if payer and life.age >= 6 then
			add("lessons", payer, call(life, payer) .. " pays: school and training cost you nothing till you're 18.")
		end
		if payer and not f.seen.gear and life.age < 14 and F.PARENT[payer.kind] then
			add("gear", payer, "Your first gear is under " .. call(life, payer) .. "'s bed, for the day you get your license.")
		end
		local rest = api.rest(life)
		if rest > 0 and life.age >= 12 then
			add("rest", nil, string.format("A home to come back to: Health and Mana come back %d%% faster in the city.", math.floor(rest * 100 + 0.5)))
		end
		local voice = api.voice(life)
		if voice and life.age >= 12 then
			add("voice", voice, string.format("Once a Gate, %s's voice gets you up: %d%% Health.", call(life, voice), math.floor(F.VOICE.heal * 100 + 0.5)))
		end
		if f.fed then
			add("fed", nil, "You've eaten at home. In the next Gate, blows hurt you 4% less and healing does 5% more.")
		end
		for _, r in api.all(life) do
			if type(r.fy) == "table" and r.fy.job == "shop" and (r.bond or 0) >= 30 then
				add("shop", r, call(life, r) .. "'s shop: everything costs you less.")
			end
		end
		if api.alone(life) then
			add("free", nil, "Nobody's Sunday to keep: one more thing to do each year.")
			add("hard", nil, string.format("Nobody waiting up: you hit %d%% harder in Gates.", math.floor(F.ALONE.dmg * 100 + 0.5)))
		end
		return out
	end
	-- what goes into the next Gate with you, for the Gate's own card (UI/EnterGate) and Your life
	function api.lends(life: any): { string }
		local out = {}
		if type(life.fam) ~= "table" then
			return out
		end
		if life.fam.fed then
			table.insert(out, "You've eaten at home: blows hurt you 4% less, healing does 5% more.")
		end
		local voice = api.voice(life)
		if voice then
			table.insert(out, string.format("Once, %s's voice gets you up again.", call(life, voice)))
		end
		if api.alone(life) then
			table.insert(out, string.format("Nobody waiting up: you hit %d%% harder.", math.floor(F.ALONE.dmg * 100 + 0.5)))
		end
		local kept = api.kept(life)[1]
		if kept then
			table.insert(out, kept.name .. ": " .. string.lower(string.sub(kept.def.does, 1, 1)) .. string.sub(kept.def.does, 2) .. ".")
		end
		return out
	end
	-- and what you go without
	function api.misses(life: any): { string }
		local out = {}
		local m = api.mood(life)
		if m == "close" then
			return out
		end
		if life.age >= 6 and life.age < 18 and not api.payer(life) then
			table.insert(out, "Nobody pays for your lessons. School and training cost what they cost.")
		end
		if life.age >= 12 and api.rest(life) == 0 then
			table.insert(out, "No light on in the hall. Health and Mana come back at their own speed.")
		end
		if life.age >= 12 and not api.voice(life) and (m == "cold" or m == "alone") then
			table.insert(out, "No voice in your head in the Gate. Down is down.")
		end
		return out
	end

	-- and what comes next, when they're closer: one line each, with the number in it
	function api.nexts(life: any): { string }
		local out = {}
		if life.age < 12 or api.mood(life) == "alone" then
			return out
		end
		local rest = api.rest(life)
		if rest == 0 then
			table.insert(out, "Home at 60: Health and Mana come back faster in the city.")
		elseif rest < F.REST then
			table.insert(out, string.format("When you're close: Health and Mana come back %d%% faster.", math.floor(F.REST * 100 + 0.5)))
		end
		if not api.voice(life) then
			local r = near(life)
			if r and (r.bond or 0) >= 40 then
				table.insert(out, string.format("Bound to %s, with home at %d: once a Gate, their voice gets you up again.", call(life, r), F.VOICE.home))
			end
		end
		return out
	end

	-- a year under one roof with one of them, in a line (Engine/Market.householdYear)
	function api.yearWith(life: any, r: any, cold: boolean?): string
		local list = if cold then D.UNDER_COLD else D.UNDER
		return (string.gsub(list[(hash(tostring(life.id) .. tostring(r.id)) + (life.age or 0)) % #list + 1], "{n}", tostring(r.first)))
	end

	-- ── what's wrong ── the first thing that is, in words, and what would help
	local VISIT = {
		mother = "The last time you came round, you were %d.", father = "Keeps your chair free. Since you were %d.", grandparent = "Still sets your place on Sundays. Since you were %d.",
		sibling = "Says you owe one visit. Since you were %d.", child = "Asks when you're coming. Since you were %d.", guardian = "Your cup is still on the hook. Since you were %d.",
	}
	function api.worry(life: any, r: any): (string?, string?, string?)
		local fy = r.fy or {}
		local c = call(life, r)
		local grown = (r.age or 0) >= F.ADULT
		if fy.s and not fy.s.good then
			local s = D.SIGNS[fy.s.k]
			return s.see .. ".", "Time with you, while there is some.", "sign"
		elseif fy.job == "lost" then
			return "Out of work. Leaves at eight anyway.", "To be asked. Or a little money, with no note.", "job"
		elseif (r.bond or 0) < 35 then
			return "You two don't really talk.", "A first word. Any word.", "cold"
		elseif (life.age or 0) >= 20 and grown and not (fy.live or r.kind == "partner") and life.age - (fy.at or life.age) >= 3 then
			return string.format(VISIT[r.kind] or "Hasn't had a visit since you were %d.", fy.at), "You, on the doorstep. It cools a bit every year.", "visit"
		elseif home(life) < 30 then
			return "There's a row in the air. Doors are being shut quietly.", "Somebody to say sorry first.", "row"
		elseif (life.fam and life.fam.lost or 0) > 0 and life.fam.how == "let" then
			return "Heard about the Gate you didn't go to. Hasn't said anything.", "To hear it from you.", "loss"
		elseif (life.fam and life.fam.lost or 0) > 0 then
			return "Heard about the Gate you lost. Reads the list every morning.", "To see both your hands.", "loss"
		elseif (life.fam and life.fam.raids or 0) >= 5 then
			return string.format("Counted your Gates last year: %d.", life.fam.raids), "One evening with no siren in it.", "raids"
		elseif (r.rank or 0) > 0 and grown and r.kind ~= "partner" then
			return "Goes into Gates with people you've never met.", "You at the tape, once.", "hunter"
		end
		return nil, nil, nil
	end

	-- ── cards ──
	local ORDER: { string }? = nil
	local function order(): { string }
		if not ORDER then
			local list = {}
			for id in K.META do
				table.insert(list, id)
			end
			table.sort(list)
			ORDER = list
		end
		return ORDER :: any
	end
	local function within(n: number, range: any?): boolean
		return range == nil or (n >= range[1] and n <= range[2])
	end
	local function other(life: any, r: any?): any?
		return near(life, nil, function(o)
			return o ~= r and (o.age or 0) >= 8
		end)
	end
	-- may this card be about this person now?
	function api.fits(life: any, meta: any, r: any?): boolean
		if life.history and life.history[meta.id] then
			return false
		end
		if not within(life.age, meta.age) or (meta.mood and not has(meta.mood, api.mood(life))) then
			return false
		end
		local flags = life.flags
		for _, k in meta.flags or {} do
			if not flags[k] then
				return false
			end
		end
		for _, k in meta.notFlags or {} do
			if flags[k] then
				return false
			end
		end
		if meta.sent and (state(life).sent or 0) < meta.sent then
			return false
		end
		if meta.kinds then
			if not r or not r.alive or not has(meta.kinds, r.kind) or not within(r.age or 0, meta.their) or not within(r.bond or 0, meta.bond) then
				return false
			end
			local fy = r.fy or {}
			if (meta.hunts ~= nil and meta.hunts ~= ((r.rank or 0) > 0)) or (meta.near ~= nil and meta.near ~= not fy.away) then
				return false
			end
			if (meta.job ~= nil and meta.job ~= (fy.job or "fine")) or (fy.s and not meta.act and not meta.ill) then
				return false
			end
			if (meta.sign and meta.sign ~= (fy.s and fy.s.k)) or (meta.apart ~= nil and meta.apart == under(life, r)) then
				return false
			end
			if meta.two and not other(life, r) then
				return false
			end
		end
		return meta.want == nil or meta.want(life, r, api) == true
	end
	-- the world has Gates in it by now
	function api.gates(life: any): boolean
		return pack.hunterWorld ~= nil and (life.year or 0) >= (pack.hunterWorld.firstYear or 0)
	end
	-- (one of these at a time: an ordinary card that is still waiting gives way to a day that matters,
	-- and can come another year)
	local function deal(life: any, id: string, r: any?)
		local f = state(life)
		for _, list in { life.scheduled, life.queue } do
			for i = #list, 1, -1 do
				if K.META[if type(list[i]) == "table" then list[i].event else list[i]] then
					table.remove(list, i)
				end
			end
		end
		f.cards[id] = if r then r.id else 0
		f.now = id -- (whose words the card and its answers are: fillTokens)
		f.last = life.age
		table.insert(life.scheduled, { event = id, age = life.age })
	end
	api.deal = deal
	-- one of these is still to come: "must" (a big day, a sign, a farewell), or "any"
	local function waiting(life: any): string?
		local out: string? = nil
		local function look(id: any)
			local meta = type(id) == "string" and K.META[id]
			if meta then
				out = if meta.act or meta.day then "must" else out or "any"
			end
		end
		look(life.pending)
		for _, id in life.queue or {} do
			look(id)
		end
		for _, x in life.scheduled or {} do
			look(x.event)
		end
		return out
	end
	-- (a card whose person is gone, or isn't this any more, never comes)
	local function sweep(life: any)
		local f = state(life)
		for i = #life.scheduled, 1, -1 do
			local meta = K.META[life.scheduled[i].event]
			if meta then
				local r = byId(life, f.cards[meta.id])
				if meta.kinds and (not r or not (r.alive or meta.act == "things")) then
					table.remove(life.scheduled, i)
				end
			end
		end
		for i = #life.queue, 1, -1 do
			local meta = K.META[life.queue[i]]
			if meta and meta.kinds then
				local r = byId(life, f.cards[meta.id])
				if not r or not (r.alive or meta.act == "things") then
					table.remove(life.queue, i)
				end
			end
		end
	end
	-- the best of these for somebody of the family: nil when nothing fits
	local function choose(life: any, salt: string, want: (any) -> boolean, who: any?): (string?, any?)
		local ids, rels, weights = {}, {}, {}
		for _, id in order() do
			local meta = K.META[id]
			-- (one the last lives had doesn't come in this one: a quiet year, or a day without a card, is
			-- better than the same words again. Only a sign and a farewell may, when there's no other)
			local old = life.stale ~= nil and life.stale[id] == true
			if want(meta) and not (old and meta.act == nil) then
				local w = (meta.w or 3) * (if old then 0.1 else 1)
				-- (one that's played isn't chosen the year after another one, if anything else will do: Tales)
				w *= if meta.play and pack.tales and pack.tales.soon(life) then 0.001 else 1
				if meta.kinds then
					for _, r in if who then { who } else api.all(life) do
						if api.fits(life, meta, r) then
							table.insert(ids, id)
							table.insert(rels, r)
							table.insert(weights, w * (0.6 + (r.bond or 0) / 125))
						end
					end
				elseif api.fits(life, meta, nil) then
					table.insert(ids, id)
					table.insert(rels, false)
					table.insert(weights, w)
				end
			end
		end
		if #ids == 0 then
			return nil, nil
		end
		local i = Rng.weighted(dice(life, salt), weights) or 1
		return ids[i], rels[i] or nil
	end
	api.choose = choose

	-- ── growing old ── (Sim.passive: the year's roll said somebody goes. Not in a family: a sign first)
	function api.fades(_sim: any, life: any, r: any): boolean
		if not isKin(r) then
			return false
		end
		api.join(life)
		if life.age >= 13 and not r.fy.s then
			local taken = {}
			for _, o in life.relations do
				if type(o.fy) == "table" and o.fy.s then
					taken[o.fy.s.k] = true
				end
			end
			local at = hash(tostring(life.id) .. ":sign:" .. tostring(r.id))
			for i = 0, #D.SIGN_ORDER - 1 do
				local k = D.SIGN_ORDER[(at + i) % #D.SIGN_ORDER + 1]
				if not taken[k] or i == #D.SIGN_ORDER - 1 then
					r.fy.s = { k = k, at = life.age }
					break
				end
			end
		end
		return true
	end
	local function push(sim: any, life: any, report: any, text: string, tone: string?, deltas: any?)
		if type(report) == "table" and type(report.entries) == "table" then
			sim:push(life, report, { kind = if tone then "system" else "log", tone = tone, thread = "people", text = text, deltas = deltas })
		end
	end
	local function words(life: any, r: any, text: string): string
		return (string.gsub(string.gsub(text, "{fy}", call(life, r)), "{fyName}", tostring(r.first)))
	end
	-- the years a sign gives: what you did about it decides
	local YEARS = { doctor = { 5, 9 }, time = { 3, 5 }, believe = { 1, 2 } }
	local function age(sim: any, life: any, report: any): boolean
		-- (one card about it a year; the one who has waited longest first)
		local last, new = nil, nil
		for _, r in api.all(life) do
			local s = r.fy and r.fy.s
			if s and not s.good then
				if s.due and life.age >= s.due then
					if last == nil or s.due < last.fy.s.due then
						last = r
					end
				elseif not s.did and (new == nil or s.at < new.fy.s.at) then
					new = r
				end
			end
		end
		if last then
			local id = choose(life, "last", function(m)
				return m.act == "last"
			end, last)
			if id then
				deal(life, id, last)
				return true
			end
			-- (every farewell has been told once in this life: a line, and what they left)
			local extra = {}
			sim:relationDied(life, last, extra)
			for _, e in extra do
				sim:push(life, report, e)
			end
			return false
		end
		if new then
			local id = choose(life, "sign", function(m)
				return m.act == "sign"
			end, new)
			if id then
				deal(life, id, new)
				return true
			end
			local s = new.fy.s
			s.did, s.due = "time", life.age + 3
			push(sim, life, report, words(life, new, "{fy}: " .. string.lower(string.sub(D.SIGNS[s.k].see, 1, 1)) .. string.sub(D.SIGNS[s.k].see, 2) .. ". '" .. D.SIGNS[s.k].says .. "'"), "bad")
		end
		return false
	end
	-- what they leave: something nobody has left you yet, by who they were
	local function leave(life: any, r: any): string
		local f = state(life)
		local had = {}
		for _, x in f.keep do
			had[x.k] = true
		end
		local at = hash(tostring(life.id) .. ":keep:" .. tostring(r.id))
		for i = 0, #D.KEEP_ORDER - 1 do
			local k = D.KEEP_ORDER[(at + i) % #D.KEEP_ORDER + 1]
			if not had[k] then
				return k
			end
		end
		return D.KEEP_ORDER[at % #D.KEEP_ORDER + 1]
	end
	api.leaves = leave
	local function keep(sim: any, life: any, report: any, r: any, k: string)
		local f = state(life)
		local d = D.KEEPS[k]
		if not d then
			return
		end
		table.insert(f.keep, { k = k, who = call(life, r), first = r.first, at = life.age })
		while #f.keep > 8 do
			table.remove(f.keep, 1)
		end
		push(sim, life, report, string.format("%s is yours now. %s, for good.", d.name, d.does), "good")
	end
	-- a thing of the life before comes to you (the cards about its box: Events/Family_Next)
	local function handed(sim: any, life: any, report: any, f: any)
		local l = f.left
		local d = type(l) == "table" and D.KEEPS[l.k]
		if d then
			table.insert(f.keep, { k = l.k, who = l.first .. (if l.last ~= life.last then " " .. tostring(l.last) else ""), first = l.first, at = life.age })
			push(sim, life, report, string.format("%s is yours now. %s, for good.", d.name, d.does), "good")
		end
	end
	-- (the last lives had that card: the box turns up all the same, in a line)
	local function box(sim: any, life: any, report: any, f: any)
		local l = f.left
		if type(l) ~= "table" or f.box or not life.stale or life.age ~= (if l.last == life.last then 9 else 19) then
			return
		end
		f.box = true
		if l.last == life.last and life.stale.fy_attic then
			push(sim, life, report, string.format("There's a box behind the good suitcase again, with %s's name on it. You opened it on your own this time.", l.first))
			handed(sim, life, report, f)
		elseif l.last ~= life.last and life.stale.fy_market_box then
			push(sim, life, report, string.format("You bought a box on the market because of the name on it: %s %s. You don't know any %s.", l.first, tostring(l.last), l.first))
			handed(sim, life, report, f)
		end
	end
	-- somebody of the family died, in any way (Bonds.died): hear it once
	function api.died(sim: any, life: any, r: any)
		if not isKin(r) then
			return
		end
		api.join(life)
		r.fy = if type(r.fy) == "table" then r.fy else {}
		r.fy.gone = life.age
		local f = state(life)
		-- a year on there's one card about it, not two. A Hunter: the box from the Association, and the
		-- first one very close who had a last card: both are WorldStory's (ws_fam_mourn). Anybody who
		-- went without one: what was in their pockets (Events/Family_Last)
		local theirs = if f.said_ then (r.bond or 0) >= 75 and not f.mourned else (r.rank or 0) > 0
		f.mourned = f.mourned or (f.said_ and theirs) or nil
		if not theirs then
			local ws = life.ws
			if type(ws) == "table" and type(ws.mourned) == "table" then
				ws.mourned[tostring(r.id)] = true
			end
			if not f.said_ then
				f.things = { id = r.id, at = life.age }
			end
		end
		sweep(life)
		-- (whatever they gave you, half of it stays: Bonds)
		if pack.bonds and (r.bond or 0) >= 90 and (r.age or 0) >= F.ADULT and life.age >= 13 then
			r.bnKept = r.bnKept or pack.bonds.giftOf(life, r)
			r.bnKeep = true
		end
	end

	-- ── the year ──
	-- (were you at that Gate, and were you in it? Whoever kept the street moving was only at it)
	local function wentTo(h: any): boolean
		return h.role == "raided" or h.role == "fought" or h.role == "held" or h.role == "entered" or h.role == "helped"
	end
	local function gatesOf(life: any, f: any): boolean
		local raids, lost, near_, how = 0, 0, false, nil :: string?
		local inside = false
		for _, h in (life.gw and life.gw.history) or {} do
			if (h.hn or 0) > (f.hn or 0) then
				f.hn = h.hn
				if wentTo(h) then
					raids += 1
					inside = inside or h.role ~= "helped" or h.kind == "raid"
					if h.won == false then
						lost += 1
						how = "in"
					end
				elseif (h.role and h.kind == "break") or (type(h.outcome) == "string" and starts(h.outcome, "break")) then
					near_ = true
				end
			end
		end
		-- (people died at a Gate that you ran from, or that you were asked to and let be: Fallout)
		local fo = life.fo
		for _, th in (type(fo) == "table" and type(fo.list) == "table" and fo.list) or {} do
			if type(th.n) == "number" and th.n > (f.foN or 0) then
				f.foN = th.n
				if (th.k == "ran" or th.k == "let") and (th.dead or 0) > 0 then
					lost += 1
					how = if th.k == "ran" then "in" else how or "let"
				end
			end
		end
		f.raids, f.lost, f.broke, f.how = raids, lost, near_, how
		return inside
	end
	local function bigDay(sim: any, life: any, f: any, inside: boolean): string?
		local s = f.seen
		local rank = pack.hunterWorld and D.rankOf(life) or 0
		local now: string? = nil
		-- (the biggest of a year's days is the one that gets a card)
		if life.age == 11 and not s.eve and api.gates(life) then
			s.eve = life.age
			now = "eve"
		end
		if life.flags.licensed and not s.licence then
			s.licence = life.age
			now = "licence"
		end
		if inside and not s.gate and life.flags.licensed then
			s.gate = life.age
			now = "gate"
		end
		if (life.home ~= nil or (life.flags.homeTier or 0) >= 1) and not s.home then
			s.home = life.age
			if life.age >= 18 then
				now = "home"
			end
		end
		if rank > (s.rankN or rank) and (s.rankN or 0) >= 1 and life.flags.licensed then
			now = "rank"
			s.rankAt = life.age
		end
		s.rankN = math.max(rank, s.rankN or 0)
		local loss = if f.how == "let" then "let" else "loss"
		if f.lost > 0 and life.age >= 16 and not s[loss] then
			s[loss] = life.age
			now = "loss"
		end
		if (life.flags.up_monarch or life.flags.sgm_crowned) and not s.crown then
			s.crown = life.age
			now = "crown"
		end
		return now
	end
	local function gear(sim: any, life: any, report: any, f: any)
		if f.seen.gear or not life.flags.licensed then
			return
		end
		f.seen.gear = life.age
		local r = near(life, F.PARENT, function(x)
			return (x.bond or 0) >= F.PAYS
		end)
		local def = pack.gear and pack.gear[F.GEAR]
		if not r or not def or life.age > 24 or (life.gear and life.gear[def.slot]) then
			return
		end
		local extra = {}
		if sim:giveGear(life, F.GEAR, extra) then
			r.fy.gave = life.age
			push(sim, life, report, string.format("%s had it under the bed since March: %s, one size too big. 'You'll grow.' 15%% less damage.", call(life, r), "a " .. def.name), "good")
		end
	end
	function api.year(sim: any, life: any, report: any)
		api.sim = sim
		if not life.alive then
			return
		end
		local f = api.join(life)
		f.home = f.home or life.district
		sweep(life)
		local inside = gatesOf(life, f)
		local mood = api.mood(life)
		-- (years on your own: it takes two before it's a way to live, and one good one ends it)
		f.alone = if life.age >= F.ADULT - 2 and (mood == "alone" or mood == "cold") then math.min(9, (f.alone or 0) + 1) else 0
		if f.alone == F.ALONE.after and life.age >= F.ADULT then
			push(sim, life, report, string.format(if api.housemate(life) then "At home you live round each other now, and nobody helps. One more thing to do each year, and you hit %d%% harder."
				else "You're on your own now, with no help from home. One more thing to do each year, and you hit %d%% harder. Nobody's waiting up.", math.floor(F.ALONE.dmg * 100 + 0.5)))
		end
		if life.age == 12 and api.payer(life) and not f.seen.pays then
			f.seen.pays = true
			local r = api.payer(life) :: any
			push(sim, life, report, call(life, r) .. " pays for lessons. School and training cost you nothing till you're 18.", "good")
		end
		-- the broom: it was a real move all along
		if f.taught and not f.taught.id and pack.bonds then
			local id, name = api.broomMove(life)
			if id then
				f.taught.id = id
				pack.bonds.state(life).moves[id] = f.taught.who
				push(sim, life, report, string.format("What %s taught you with a broom has a name: %s. You can put it on your bar.", f.taught.who, name), "good")
			end
		end
		gear(sim, life, report, f)
		box(sim, life, report, f)
		-- (their help comes and goes with how things are at home: said when it turns, and never on top of a loss.
		-- What years without a visit do to a bond is Bonds.wear)
		local loss = false
		for _, r in life.relations or {} do
			loss = loss or (not r.alive and type(r.fy) == "table" and (r.fy.gone or -9) >= life.age - 1)
		end
		if f.was and life.age >= 14 and loss and mood == "cold" and f.was ~= "cold" then
			f.seen.hush = true -- (said when the year after is over, if it's still so)
		elseif f.was and life.age >= 14 and not loss and (f.was ~= mood or f.seen.hush) then
			-- (somebody in the next room doesn't ring on Sundays)
			local mate = if life.age < 18 then near(life) else api.housemate(life)
			if mood == "cold" then
				f.seen.cold = true
				if f.alone ~= F.ALONE.after or life.age < F.ADULT then -- (else that you're on your own is said already)
					push(sim, life, report, if mate then string.format("You and %s say about nine words a day. Things are cold at home, and their help stops.", call(life, mate))
						else "Nobody from home rings on Sundays any more. Things are cold there, and their help stops.", "bad")
				end
			elseif f.seen.cold and mood ~= "alone" then
				f.seen.cold = nil
				push(sim, life, report, if mate then string.format("%s has put the kettle on for two again. It's not cold at home any more.", call(life, mate))
					else "Somebody from home rang on Sunday. It was about nothing at all. It's not cold there any more.", "good")
			elseif mood == "close" and life.age >= 18 and not f.seen.close then
				f.seen.close = true
				push(sim, life, report, "There's a place laid for you at home, whatever day it is. You're close, and they'll help.", "good")
			end
			f.seen.hush = nil
		end
		f.was = mood
		for _, r in api.all(life) do
			local fy = r.fy
			if D.seenLately(life, r) or under(life, r) or fy.at == nil then
				fy.at = life.age
			end
			-- a wish: it came true, or it doesn't fit any more
			local w = D.WISH[fy.w or ""]
			if w and w.met and life.age > (fy.wAt or 0) and w.met(life, r, f) then
				fy.had = if type(fy.had) == "table" then fy.had else {}
				fy.had[w.k] = life.age
				fy.w, fy.wAt = nil, life.age
				r.bond = math.min(100, (r.bond or 0) + 8)
				if not f.said or f.said ~= life.age then
					f.said = life.age
					local said: any = if type(w.say) == "table" then w.say[life.age % #w.say + 1] else w.say
					push(sim, life, report, words(life, r, said) .. " (Closer)", "good")
				end
			elseif w and not w.ok(life, r) and life.age - (fy.wAt or 0) >= 1 then
				fy.w = nil
			elseif w and life.age - (fy.wAt or 0) >= 9 then
				fy.had = if type(fy.had) == "table" then fy.had else {}
				fy.had[w.k] = life.age
				fy.w = nil
			end
			if fy.w == nil and life.age - (fy.wAt or 0) >= 2 then
				wish(life, r)
			end
			-- out of work, not for ever
			if fy.job == "lost" and life.age - (fy.jobAt or life.age) >= 3 then
				fy.job = nil
				push(sim, life, report, call(life, r) .. " has work again. " .. call(life, r) .. " bought everybody a fish.", "good")
			end
		end
		local wait = waiting(life)
		if wait == "must" then
			return
		end
		local day = bigDay(sim, life, f, inside)
		-- (somebody went without a last card: what was theirs comes to you, a year on)
		local t = f.things
		if type(t) == "table" and life.age > t.at then
			f.things = nil
			local r = byId(life, t.id)
			local gate = type(life.fo) == "table" and life.fo.close == t.at
			local id = if gate then "fyl_bag" else "fyl_drawer"
			id = if life.history and life.history[id] then (if gate then "fyl_drawer" else "fyl_bag") else id
			if r and not r.alive and life.age >= 8 and not (life.history and life.history[id]) then
				deal(life, id, r)
				return
			end
		end
		if age(sim, life, report) then
			return
		end
		if day then
			local id, r = choose(life, "day" .. day, function(m)
				return m.day == day
			end)
			if id then
				deal(life, id, r)
				return
			end
		end
		-- an ordinary year: not every one is about the family
		if wait then
			return
		end
		local gap = if life.age < 12 then F.GAP.child elseif life.age < 18 then F.GAP.teen else F.GAP.grown
		-- (the last one stood in line and never had its turn, LifeStory.LET_GO: the next comes sooner)
		if f.now and not (life.history and life.history[f.now]) then
			gap -= 2
		end
		if life.age < 4 or life.age - f.last < gap or not Rng.chance(dice(life, "year"), 0.9) then
			return
		end
		local id, r = choose(life, "act", function(m)
			return m.act == nil and m.day == nil
		end)
		if id then
			deal(life, id, r)
		end
	end
	-- a plain move of another class, the weakest there is
	local Abilities: any = nil
	do
		local folder = script.Parent.Parent.Parent:FindFirstChild("Hunter")
		local mod = folder and folder:FindFirstChild("Abilities")
		if mod then
			Abilities = require(mod) :: any
		end
	end
	function api.broomMove(life: any): (string?, string?)
		local class = nil
		for _, id in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
			if life.flags["class_" .. id] then
				class = id
			end
		end
		if not class or not Abilities or D.rankOf(life) < 1 then
			return nil, nil
		end
		local list = {}
		for _, ab in Abilities.list do
			if (ab.class == "fighter" or ab.class == "tanker" or ab.class == "assassin") and ab.class ~= class and (ab.slot == "E" or ab.slot == "R") and (ab.tier or 1) <= 1 and not (ab.family or ab.subclass or ab.upTier or ab.monarch or ab.technique or ab.school or ab.unlock or ab.wlevel or ab.art or ab.ascendant) then
				table.insert(list, ab)
			end
		end
		if #list == 0 then
			return nil, nil
		end
		local ab = list[hash(tostring(life.id) .. ":broom") % #list + 1]
		return ab.id, ab.name
	end

	-- ── what an answer does to them ──
	function api.chips(life: any, fx: any, about: any?): { any }
		local out = {}
		local f = type(life) == "table" and life.fam
		local meta = f and life.pending and K.META[life.pending]
		local r = if about and isKin(about) then about else meta and byId(life, f.cards[meta.id])
		local who = if r then call(life, r) else "them"
		local function add(text: string, tone: string?, arrow: number?)
			table.insert(out, { key = "loop", bar = "home", min = 0, max = 0, text = text, arrow = arrow or 0, tone = tone })
		end
		if type(fx.bond) == "number" and fx.bond ~= 0 then
			add((if fx.bond > 0 then "Closer to " else "Further from ") .. who, if fx.bond > 0 then "good" else "bad", (if fx.bond > 0 then 1 else -1) * (if math.abs(fx.bond) >= 8 then 2 else 1))
		end
		if type(fx.all) == "number" and fx.all ~= 0 then
			add(if fx.all > 0 then "Closer, all of you" else "Further apart, all of you", if fx.all > 0 then "good" else "bad", if fx.all > 0 then 1 else -1)
		end
		if type(fx.other) == "number" and fx.other ~= 0 and r then
			local o = other(life, r)
			if o then
				add((if fx.other > 0 then "Closer to " else "Further from ") .. call(life, o), if fx.other > 0 then "good" else "bad", if fx.other > 0 then 1 else -1)
			end
		end
		if fx.wish then
			add("What " .. who .. " wished for", "good", 1)
		end
		if fx.sign == "doctor" then
			add("More years, very likely", "good", 1)
		elseif fx.sign == "time" then
			add("A few good years", "good", 1)
		elseif fx.sign == "believe" then
			add("You let it be", nil)
		end
		if fx.taught then
			add("A move, for when you're a Hunter", "good", 1)
		end
		if fx.meal then
			add("Fed: the next Gate hurts less", "good", 1)
		end
		if fx.wakes then
			add(who .. " is a Hunter now", nil)
		end
		if fx.join then
			add(who .. " joins your party", "good", 1)
		end
		if fx.up then
			add("One letter better for " .. who, "good", 1)
		end
		if fx.away then
			add(who .. " lives far away now", nil)
		end
		if fx.job == "shop" then
			add("Everything costs you less there", "good", 1)
		end
		if fx.live then
			add(who .. " lives with you", "good", 1)
		end
		if fx.keep and (r or fx.keep == "left") then
			local d = D.KEEPS[if fx.keep == true then leave(life, r) elseif fx.keep == "left" then (f and f.left and f.left.k or "") else fx.keep]
			if d then
				add(d.does .. ", for good", "good", 1)
			end
		elseif fx.pass and r then
			local o = other(life, r)
			add("It goes to " .. (if o then call(life, o) else "somebody else"), nil)
		end
		if fx.vow then
			add("A promise. It counts in Gates", nil)
		end
		return out
	end
	-- whoever the card you have in front of you is about (Engine/Scenes: a talk with them)
	function api.about(life: any): any?
		local meta = K.META[life.pending or ""]
		return meta and byId(life, state(life).cards[meta.id]) or nil
	end
	-- their hair, as the years go by: grey from somewhere in their fifties, then silver, then white. The
	-- same on every screen (Engine/Party.lookOf). Hunters and shopkeepers alike, but only your own
	function api.grey(r: any): any?
		if not isKin(r) then
			return nil
		end
		local years = (r.age or 0) - (50 + hash(tostring(r.first) .. ":grey:" .. tostring(r.id)) % 9)
		local dye = if years < 0 then nil elseif years < 8 then "smoke" elseif years < 15 then "silver" else "white"
		return if dye then { hairDye = dye, hairTint = "none" } else nil
	end
	-- who the card is about, by what you call them: its band says so (Engine/Sim.threadOf)
	function api.named(life: any, id: string): string?
		local r = K.META[id] and byId(life, state(life).cards[id])
		return if r then call(life, r) else nil
	end
	-- whoever stands next to you in its picture (FamilyKit.HERE; client/UI/Stage)
	function api.beside(sim: any, life: any, id: string): any?
		local here = K.HERE[id]
		local r = here and byId(life, state(life).cards[id])
		if r and here == 2 then
			r = other(life, r)
		end
		if not r or not r.alive then
			return nil
		end
		local seen = sim:sceneView(life, { id = "beside", title = "", scene = { other = { relId = r.id } } })
		local who = seen and seen.other
		return if who and who.appearance then { name = call(life, r), appearance = who.appearance } else nil
	end
	local function cardOf(life: any, event: any): any?
		local meta = event and K.META[event.id]
		return meta and byId(life, state(life).cards[event.id]) or nil
	end
	function api.apply(sim: any, life: any, event: any, fx: any, report: any, about: any?)
		local f = state(life)
		local r = about or cardOf(life, event)
		local o = other(life, r)
		local function closer(p: any?, n: number)
			if p and p.alive then
				p.bond = math.clamp((p.bond or 50) + n, 0, 100)
			end
		end
		if type(fx.all) == "number" then
			for _, p in api.all(life) do
				closer(p, fx.all)
			end
		end
		if type(fx.other) == "number" then
			closer(o, fx.other)
		end
		if type(fx.sent) == "number" then
			f.sent = (f.sent or 0) + fx.sent
			if r and type(r.fy) == "table" then
				r.fy.sentAt = life.age
			end
		end
		if fx.meal then
			f.fed = true
		end
		if fx.taught and r then
			f.taught = { who = call(life, r), at = life.age }
		end
		-- (a thing from the life before: Events/Family_Next)
		if fx.keep == "left" then
			handed(sim, life, report, f)
			fx = table.clone(fx)
			fx.keep = nil
		end
		if type(fx.take) == "string" and #api.all(life) < 12 then
			-- (somebody who took you in: older than you while you're young, and never too old for a night shift)
			local n = sim:addRelation(life, { kind = "guardian", bond = 60, age = { math.clamp(life.age + 14, 34, 46), math.clamp(life.age + 30, 48, 62) } })
			if n then
				n.role = fx.take
				fill(life, n)
				wish(life, n)
				n.fy.stand = fx.take
				n.fy.m = "You said yes to a chair at their table."
				push(sim, life, report, string.format("%s, %s. As good as family now.", n.first, fx.take), "good")
			end
		end
		if not r then
			return
		end
		local fy = r.fy or {}
		r.fy = fy
		if type(fx.bond) == "number" then
			closer(r, fx.bond)
			if fx.bond > 0 then
				fy.at = life.age
			end
		end
		if type(fx.mem) == "string" then
			fy.m, fy.mAt = sim:render(life, fx.mem), life.age
		end
		if fx.wish then
			fy.had = if type(fy.had) == "table" then fy.had else {}
			if fy.w then
				fy.had[fy.w] = life.age
			end
			fy.w, fy.wAt = nil, life.age
			closer(r, 4)
		end
		if fx.job == "found" or fx.job == "rest" then
			fy.job = nil
		elseif type(fx.job) == "string" then
			fy.job, fy.jobAt = fx.job, life.age
			if fx.job == "shop" then
				r.bnG, r.bnDoor = "shop", nil
			end
		end
		if fx.away ~= nil then
			fy.away = if fx.away then true else nil
			fy.live = if fx.away then nil else fy.live
		end
		if fx.live then
			fy.live, fy.away = true, nil
			if F.OLD[r.kind] then
				life.flags.llh_kin_in = true
			end
		end
		if fx.vow and pack.carry then
			local st = pack.carry.state(life)
			st.vow, st.who = "promise", call(life, r)
		end
		if fx.wakes then
			local Party = require(Engine:WaitForChild("Party")) :: any
			Party.ensure(sim, life, r)
			local roll = dice(life, "wakes" .. tostring(r.id))
			r.rank = math.max(r.rank or 0, if type(fx.wakes) == "number" then fx.wakes elseif Rng.chance(roll, 0.12) then 3 elseif Rng.chance(roll, 0.35) then 2 else 1)
			r.class = r.class or ({ "fighter", "mage", "assassin", "tanker", "ranger", "healer" })[Rng.int(roll, 1, 6)]
			Party.note(life, r, "Awakened.")
		end
		if fx.up and (r.rank or 0) > 0 then
			r.rank = math.min(5, r.rank + 1)
		end
		if fx.join then
			local Party = require(Engine:WaitForChild("Party")) :: any
			local extra = {}
			local m = Party.addMember(sim, life, r, extra, "Asked, with a packed bag, and you said yes.")
			for _, e in extra do
				sim:push(life, report, e)
			end
			if not m then
				push(sim, life, report, "Your party is full just now. " .. call(life, r) .. " is first on the list.")
			end
		end
		if type(fx.sign) == "string" and fy.s then
			local s = fy.s
			local range = YEARS[fx.sign] or YEARS.time
			s.did = fx.sign
			s.due = life.age + Rng.int(dice(life, "due" .. tostring(r.id)), range[1], range[2])
			if fx.sign == "doctor" and (r.age or 0) < 72 and Rng.chance(dice(life, "good" .. tostring(r.id)), 0.3) then
				-- (it was nothing: it can start again, years from now)
				fy.s = nil
				push(sim, life, report, words(life, r, "It was nothing. They said so on paper. {fy} had it framed."), "good")
			end
		end
		local gift = leave(life, r)
		if fx.dies and r.alive then
			fy.s = nil
			local extra = {}
			f.said_ = true -- (this one had a last card: api.died)
			sim:relationDied(life, r, extra)
			f.said_ = nil
			for _, e in extra do
				sim:push(life, report, e)
			end
			local h = HABIT[fy.h or ""]
			if h then
				push(sim, life, report, h.after)
			end
		end
		if fx.keep then
			keep(sim, life, report, r, if fx.keep == true then gift else fx.keep)
		elseif fx.pass and o then
			closer(o, 12)
			push(sim, life, report, string.format("%s has it now: %s.", call(life, o), (string.gsub(D.KEEPS[gift].name, "^The", "the"))))
		end
	end
	function api.afterChoice(sim: any, life: any, event: any, choice: any, report: any)
		api.sim = sim
		if not event then
			return
		end
		if K.META[event.id] and choice then
			local result = choice.result
			if choice.win or choice.lose then
				local won = report and report.clash and report.clash.won
				result = if won == true then choice.win elseif won == false then choice.lose else nil
			end
			local fx = type(result) == "table" and result.fam
			if type(fx) == "table" then
				api.apply(sim, life, event, fx, if report and report.entries then report else report and report.report)
			end
		end
		if life.alive and life.flags.licensed and not state(life).seen.gear then
			api.join(life)
			gear(sim, life, if report and report.entries then report else report and report.report, state(life))
		end
	end

	-- ── things to do with one of them, any year ── (FamilyActs; Engine/Sim interactionState, interact)
	api.push = push
	api.cash = Money.say
	function api.sum_(life: any, n: number): number
		return math.max(1, if pack.lifeLoops then pack.lifeLoops.sum(life, n) else 3 * n)
	end
	-- is it there (nil: not at all), and open, and why not
	function api.can(life: any, r: any, id: string): (boolean?, boolean, string?)
		local def = Acts.LIST[id]
		if not def or not isKin(r) then
			return nil, false, nil
		end
		api.join(life)
		local open, why = true, nil
		if def.can then
			open, why = def.can(life, r, api)
			if open == nil then
				return nil, false, nil
			end
		end
		local cost = api.costOf(life, r, id)
		if open and cost > 0 and (life.money or 0) < cost then
			open, why = false, "Needs " .. Money.say(cost)
		end
		return true, open == true, if open then nil else why
	end
	function api.costOf(life: any, r: any, id: string): number
		local def = Acts.LIST[id]
		return if def and def.cost then def.cost(life, r, api) else 0
	end
	-- done: what it costs, and what it does to the two of you
	function api.did(sim: any, life: any, r: any, id: string, report: any)
		api.sim = sim
		local def = Acts.LIST[id]
		if not def then
			return
		end
		local cost = api.costOf(life, r, id)
		if cost > 0 then
			life.money = math.max(0, (life.money or 0) - cost)
			push(sim, life, report, "That was " .. Money.say(cost) .. ".", nil, { money = -cost })
		end
		if type(def.result.fam) == "table" then
			api.apply(sim, life, nil, def.result.fam, report, r)
		end
		if def.did then
			def.did(sim, life, r, api, report)
		end
	end
	function api.see(r: any): string
		local s = type(r.fy) == "table" and r.fy.s
		return if s then D.SIGNS[s.k].see else "They look tired"
	end
	if pack.interactions then
		for _, id in Acts.ORDER do
			local def = Acts.LIST[id]
			pack.interactions[id] = {
				name = def.name, short = def.short, desc = def.desc, kinds = def.kinds, sort = def.sort, minAge = def.minAge, relMinAge = def.relMinAge, cooldown = def.cooldown,
				minBond = def.minBond, maxBond = def.maxBond, result = def.result, logs = def.logs, linked = false, fam = true,
			}
			table.insert(pack.interactions.order, id)
		end
	end

	-- ── words on a card ──
	F.TOKENS = { fyLost = 1, famKept = 1, famFrom = 1, famWas = 1, famLast = 1, famDid = 1, famThing = 1, fySee = 1, fy = 1, fyName = 1, fyHe = 1, fyHim = 1, fyHis = 1, fyHabit = 1, fyJob = 1, fy2 = 1, fyKind = 1, fyThing = 1, fyDoes = 1, fyTheir = 1, fyYears = 1, fySign = 1, fySays = 1, fyGave = 1 }
	function api.fillTokens(_sim: any, life: any, ctx: any)
		local f = state(life)
		local meta = K.META[life.pending or ""] or (f.now and K.META[f.now])
		local r = meta and byId(life, f.cards[meta.id])
		local o = other(life, r)
		ctx.fy = if r then call(life, r) else "Somebody"
		ctx.fyName = if r then r.first else "Somebody"
		local she = r and (r.kind == "mother")
		ctx.fyHe, ctx.fyHim, ctx.fyHis = if she then "she" else "he", if she then "her" else "him", if she then "her" else "his"
		local h = r and r.fy and HABIT[r.fy.h or ""]
		ctx.fyHabit = if h then h.does else "counts the stairs out loud"
		local trade = r and pack.bonds and (r.age or 0) >= F.ADULT and (r.rank or 0) == 0 and pack.bonds.tradeOf(life, r)
		ctx.fyJob = if trade and trade.does then string.lower(string.sub(trade.does, 1, 1)) .. string.sub(trade.does, 2) else "works"
		ctx.fy2 = if o then call(life, o) else "somebody next door"
		local kd = r and pack.relationKinds[r.kind]
		ctx.fyKind = string.lower(kd and kd.name or "family")
		ctx.fyTheir = tostring(r and r.age or 60)
		ctx.fyYears = tostring(life.age)
		local k = r and D.KEEPS[leave(life, r)]
		ctx.fyThing = if k then (string.gsub(k.name, "^The ", "the ")) else "a flask"
		ctx.fyDoes = if k then k.does else ""
		local s = r and r.fy and r.fy.s and D.SIGNS[r.fy.s.k]
		ctx.fySign = if s then string.lower(string.sub(s.see, 1, 1)) .. string.sub(s.see, 2) else "is tired"
		ctx.fySays = if s then (string.gsub(s.says, "%.$", "")) else "I'm fine"
		local lost = nil
		for _, x in life.relations or {} do
			if not x.alive and type(x.fy) == "table" and x.fy.gone and (lost == nil or x.fy.gone > lost.fy.gone) then
				lost = x
			end
		end
		ctx.fyLost = if lost then call(life, lost) else "them"
		local newest = f.keep[#f.keep]
		local kept = newest and D.KEEPS[newest.k]
		ctx.famKept = if kept then (string.gsub(kept.name, "^The ", "the ")) else "a dented flask"
		ctx.famFrom = if newest then (string.match(tostring(newest.who), "^[^,]+") or "somebody") else "somebody"
		-- (whoever you were before: api.told)
		local b = f.before or f.left
		local old = b and D.KEEPS[b.k or ""]
		ctx.famWas, ctx.famLast = b and b.first or "somebody", b and b.last or ""
		ctx.famDid = b and b.did or "never let anybody leave without eating"
		ctx.famThing = if old then (string.gsub(old.name, "^The ", "the ")) else "a dented flask"
	end

	-- ── the next life ──
	-- what's told about a life once it's over (plain: it goes to the heir, or into the profile)
	local LETTER = { "an E", "a D", "a C", "a B", "an A", "an S" }
	function api.told(life: any): any
		local f = api.join(life)
		local rank = D.rankOf(life)
		local n = (life.gw and life.gw.counts and life.gw.counts.raids) or 0
		local did
		if life.flags.up_monarch or life.flags.sgm_crowned then
			did = "wore a crown, and took it off to do the dishes"
		elseif rank >= 5 then
			did = string.format("had %s on the license, and used it as a bookmark", LETTER[rank])
		elseif n >= 30 then
			did = string.format("went into %d Gates, and complained about the stairs in every one", n)
		elseif life.flags.licensed and n > 0 then
			did = "went into Gates with a packed lunch, and shared it"
		elseif api.mood(life) == "close" then
			did = "never let anybody leave without eating"
		elseif (life.age or 0) < 25 then
			did = "had a plan for everything, and always the wrong shoes"
		else
			did = "could mend anything, if you gave it till spring"
		end
		-- (the newest of what they were left goes on; a Hunter with nothing leaves the licence)
		local last = f.keep[#f.keep]
		return {
			first = life.first, last = life.last, rank = rank, n = n, did = did, call = if type(life.look) == "table" and life.look.body == "feminine" then "Mom" else "Dad",
			k = if last then last.k elseif rank >= 1 then "licence" else D.KEEP_ORDER[hash(tostring(life.id) .. ":left") % #D.KEEP_ORDER + 1],
		}
	end
	-- an heir: who is still there, what's on the shelf, what the name is worth (LifeHome.inherit calls it)
	function api.inherit(sim: any, parent: any, heir: any, from: any, report: any?)
		local pf = api.join(parent)
		local b = api.told(parent)
		b.raised = (from and from.bond or 50) >= 55
		local function say(text: string, tone: string?)
			if report then
				push(sim, heir, report, text, tone)
			end
		end
		-- (your brothers and sisters are who they were)
		local minder = nil
		for _, r in heir.relations do
			if r.kind == "sibling" and type(r.fy) ~= "table" then
				for _, o in parent.relations do
					if o.kind == "child" and o.first == r.first and o.age == r.age and type(o.fy) == "table" then
						r.fy = { h = o.fy.h, live = o.fy.live, job = o.fy.job, jobAt = o.fy.jobAt }
						r.rank, r.class = o.rank, o.class
					end
				end
			elseif F.PARENT[r.kind] and r.alive then
				minder = r
			end
		end
		local function add(kind: string, o: any, bond: number): any
			local r = { id = heir.nextRelId, kind = kind, first = o.first, last = o.last, age = o.age, bond = math.clamp(math.floor(bond), 0, 100), alive = true, look = o.look, rank = o.rank, class = o.class, prof = o.prof }
			heir.nextRelId += 1
			r.fy = { h = o.fy and o.fy.h, job = o.fy and o.fy.job, live = o.fy and o.fy.live }
			table.insert(heir.relations, r)
			return r
		end
		-- (your parent's parents are your grandparents)
		for _, o in api.all(parent) do
			if o.kind == "mother" or o.kind == "father" then
				local g = add("grandparent", o, 38 + (o.bond or 50) * 0.35)
				minder = minder or g
			end
		end
		-- (too young to be on your own: whoever was closest to them comes, with one suitcase)
		if heir.age < 18 then
			local aunt = near(parent, { sibling = 1 }, function(o)
				return (o.age or 0) >= 20
			end)
			if aunt and (minder == nil or minder.kind == "grandparent") then
				minder = add("guardian", aunt, 45 + (aunt.bond or 50) * 0.3)
				minder.fy.stand = "who came with one suitcase, and stayed"
				minder.fy.m = "You showed them which stair creaks."
				say(string.format("%s came with one suitcase and a cat, and stayed. As good as family now.", aunt.first), "good")
			elseif minder and minder.kind == "grandparent" then
				say(call(heir, minder) .. " has moved the armchair into your front room, and isn't discussing it.", "good")
			end
			if minder then
				minder.fy.live = true
			end
		end
		local f = state(heir)
		f.before = b
		f.last = heir.age - 4 -- (a story about them comes soon)
		-- (what they were left, and their own licence)
		local names = {}
		for i = math.max(1, #pf.keep - 4), #pf.keep do
			local x = pf.keep[i]
			local d = x and D.KEEPS[x.k]
			if d then
				table.insert(f.keep, { k = x.k, who = string.match(tostring(x.who), "^[^,]+") .. ", by way of " .. b.call, first = x.first })
				table.insert(names, d.name)
			end
		end
		if b.rank >= 1 then
			local had = false
			for _, x in f.keep do
				had = had or x.k == "licence"
			end
			if not had then
				table.insert(f.keep, { k = "licence", who = b.call, first = b.first })
				table.insert(names, D.KEEPS.licence.name)
			end
		end
		if #names > 0 then
			say("On the shelf, from before you: " .. table.concat(names, ", ") .. ". (Your FAMILY page says what each one does.)", "good")
		end
		-- (the name goes in front of you)
		if pack.lifeLoops then
			pack.lifeLoops.join(sim, heir)
			local was = type(parent.loops) == "table" and parent.loops.bar and parent.loops.bar.name or 0
			local up = math.floor(was * 0.35) + (if parent.flags.up_monarch or parent.flags.sgm_crowned then 12 else 0)
			if up >= 6 then
				pack.lifeLoops.move(heir, "name", up)
				say("People know the name. One or two stand up when they read it.", "good")
			end
			if not b.raised then
				pack.lifeLoops.move(heir, "home", -8)
			end
		end
		api.join(heir)
	end

	-- ── sitting down at home ── (FamilyTalk; server/HunterLive/HomeTable opens it as a panel)
	-- the last thing you did, as somebody at home would bring it up
	local function lately(life: any, r: any): string -- (a key of FamilyTalk.SAY)
		local f, fy = state(life), r.fy or {}
		if fy.s and not fy.s.good and fy.s.did == nil then
			return "ill"
		elseif (r.bond or 0) < 35 then
			return "cold"
		end
		local told = fy.satHn or 0
		local list = (life.gw and life.gw.history) or {}
		for i = #list, math.max(1, #list - 5), -1 do
			local h = list[i]
			if (h.hn or 0) <= told then
				break
			end
			if wentTo(h) then
				return if h.won == false then "lost" else "won"
			elseif type(h.outcome) == "string" and starts(h.outcome, "break") then
				return "left"
			end
		end
		if f.seen.rankAt and life.age - f.seen.rankAt <= 1 and fy.satRank ~= f.seen.rankAt then
			return "rank"
		elseif fy.sentAt and life.age - fy.sentAt <= 1 and fy.satSent ~= fy.sentAt then
			return "sent"
		elseif home(life) < 30 then
			return "row"
		elseif (life.age or 0) >= 20 and not fy.live and r.kind ~= "partner" and life.age - (fy.at or life.age) >= 3 then
			return "visit"
		elseif fy.mAt and life.age - fy.mAt <= 1 and fy.satMem ~= fy.mAt then
			return "mem"
		end
		return if fy.w and (life.age + (fy.sat or 0)) % 2 == 0 then "wish" else "habit"
	end
	local function said(life: any, r: any, text: string): string
		local h, w, s = HABIT[r.fy.h or ""], D.WISH[r.fy.w or ""], r.fy.s and D.SIGNS[r.fy.s.k]
		text = string.gsub(text, "{fyHabit}", if h then h.does else "counts the stairs out loud")
		text = string.gsub(text, "{fyWish}", if w then w.text else "You, here, now and then")
		text = string.gsub(text, "{fyMem}", r.fy.m or "You came home.")
		text = string.gsub(text, "{fySign}", if s then string.lower(string.sub(s.see, 1, 1)) .. string.sub(s.see, 2) else "is tired")
		text = string.gsub(text, "{fySays}", if s then (string.gsub(s.says, "%.$", "")) else "I'm fine")
		return words(life, r, text)
	end
	-- you sit down with them -> { who, why, text, choices = { { id, label, hint } } }?
	function api.sit(sim: any, life: any, r: any): any
		if not isKin(r) or not r.alive then
			return nil
		end
		api.join(life)
		local fy = r.fy
		local why = lately(life, r)
		fy.sat = (fy.sat or 0) + 1
		local set = Talk.SAY[why]
		local list = set[r.kind] or set.any
		local text = said(life, r, list[1 + hash(tostring(life.id) .. tostring(r.id) .. why .. ":" .. tostring(fy.sat)) % #list])
		-- (what they've brought up once, they don't bring up again)
		local hist = (life.gw and life.gw.history) or {}
		if why == "lost" or why == "won" or why == "left" then
			fy.satHn = hist[#hist].hn
		elseif why == "rank" then
			fy.satRank = state(life).seen.rankAt
		elseif why == "sent" then
			fy.satSent = fy.sentAt
		elseif why == "mem" then
			fy.satMem = fy.mAt
		end
		-- (the first time in a year brings you closer, whatever is said: LifeHome.homeTalk)
		local L = pack.lifeLoops
		if L and L.homeTalk then
			local b = r.bond or 0
			L.homeTalk(sim, life, r.id)
			if (r.bond or 0) > b then
				text ..= " You're closer."
			end
		end
		fy.at = life.age
		local out = {}
		local function add(id: string)
			local b = Talk.BACK[id]
			table.insert(out, { id = id, label = words(life, r, b.label), hint = b.hint })
		end
		if life.flags.licensed and not state(life).fed then
			add("eat")
		end
		if Talk.FOR[why] then
			add(Talk.FOR[why])
		end
		add("sit")
		return { who = if call(life, r) == r.first then r.first else call(life, r) .. ", " .. r.first, why = why, text = text, choices = out }
	end
	-- and what you say back -> what comes of it. Each moves something once a year with each of them
	function api.sat(sim: any, life: any, r: any, id: string, report: any?): string?
		local b = Talk.BACK[id]
		if not b or not isKin(r) or not r.alive then
			return nil
		end
		api.join(life)
		local f, fy = state(life), r.fy
		local list = (r.kind == "child" and b.child) or b.text
		local text = said(life, r, list[1 + hash(tostring(life.id) .. tostring(r.id) .. id .. tostring(fy.sat or 0)) % #list])
		if b.fx.fed then
			f.fed = true
		end
		fy.did = if type(fy.did) == "table" then fy.did else {}
		if fy.did[id] ~= life.age then
			fy.did[id] = life.age
			r.bond = math.clamp((r.bond or 0) + (b.fx.bond or 0), 0, 100)
			if b.fx.home and pack.lifeLoops then
				pack.lifeLoops.move(life, "home", b.fx.home)
			end
			if b.fx.sanity and type(life.sanity) == "number" then
				local lim = pack.stats.sanity
				life.sanity = math.clamp(life.sanity + b.fx.sanity, lim.min, lim.max)
			end
			if b.fx.mem then
				fy.m, fy.mAt, fy.satMem = b.fx.mem, life.age, life.age
			end
		end
		return text
	end

	-- ── the FAMILY page (client/UI/FamilyPage; Engine/View) ──
	local MOOD = {
		close = { "Close", "A light on in the hall, whatever time you come in." },
		fine = { "Getting along", "They're there. You could be there more." },
		cold = { "Cold", "You know their birthdays. You don't ring." },
		alone = { "On your own", "Nobody here yet. That can change, at any age." },
	}
	-- the one or two things to do with somebody now, by how things are between you. list: what's open
	-- with them at all (Engine/Sim interactionsFor)
	local FOR = {
		sign = { "fy_doctor", "fy_sunday" }, job = { "fy_send", "spend_time" }, cold = { "bl_apologise", "bl_call", "bl_kind_word", "spend_time" }, visit = { "spend_time", "bl_meal" },
		row = { "bl_apologise", "spend_time" }, loss = { "fy_tell", "fy_eat" }, raids = { "fy_tell", "fy_promise", "fy_eat" }, hunter = { "bl_ask", "bl_train" },
	}
	local REST = { "fy_live", "fy_shop_help", "fy_eat", "fy_tell", "spend_time", "bl_meal" }
	function api.todo(life: any, r: any, list: { any }?, why: string?): { any }
		local at = {}
		for _, it in list or {} do
			at[it.id] = it
		end
		local out, had = {}, {}
		local function add(id: string?, always: boolean?)
			local it = id and at[id]
			if it and not had[id] and #out < 2 and (it.enabled or always) then
				had[id] = true
				table.insert(out, { id = it.id, name = it.short or it.name, cost = if (it.cost or 0) > 0 then it.cost else nil, enabled = it.enabled, why = it.reason, desc = it.desc })
			end
		end
		for _, id in (why and FOR[why]) or {} do
			add(id)
		end
		local best = pack.bonds and pack.bonds.best(r, list)
		if best and not (type(best.name) == "string" and #best.name > 18) then
			add(best.id)
		end
		for _, id in REST do
			add(id)
		end
		-- (nothing's open just now: the first of them, and why not)
		if #out == 0 then
			for _, id in (why and FOR[why]) or REST do
				add(id, true)
				if #out > 0 then
					break
				end
			end
			if #out == 0 then
				add("spend_time", true)
			end
		end
		return out
	end
	function api.view(sim: any, life: any, rows: { any }?): any
		local f = api.join(life)
		local open = {}
		for _, row in rows or {} do
			open[row.id] = row.interactions
		end
		local mood = api.mood(life)
		local people = {}
		local helps = api.helps(life)
		for _, r in life.relations or {} do
			if isKin(r) and (r.alive or type(r.fy) == "table" and r.fy.gone) then
				local fy = r.fy or {}
				local kd = pack.relationKinds[r.kind] or {}
				local grown = (r.age or 0) >= F.ADULT
				local job
				if (r.rank or 0) > 0 and grown then
					job = string.format("%s-rank %s", ({ "E", "D", "C", "B", "A", "S" })[r.rank] or "E", CLASS[r.class or "fighter"] or "Hunter")
				elseif fy.job == "lost" then
					job = "Between jobs"
				elseif fy.stand and not grown then
					job = nil
				elseif not grown then
					job = if (r.age or 0) < 6 then "Too small for a job" else "At school"
				elseif (r.age or 0) >= 66 and fy.job ~= "shop" then
					-- (what they did still helps you, so it's said first)
					local t = pack.bonds and pack.bonds.tradeOf(life, r)
					job = if t and t.does then t.does .. ". Retired, officially" else "Retired, officially"
				else
					local t = pack.bonds and pack.bonds.tradeOf(life, r)
					job = if fy.job == "shop" then "Has a shop, all their own" else t and t.does
				end
				local worry, need, why = nil, nil, nil
				if r.alive then
					worry, need, why = api.worry(life, r)
				end
				local does = {}
				for _, h in helps do
					if h.who == r.id then
						table.insert(does, h.text)
					end
				end
				if r.alive and pack.bonds and life.age >= F.ADULT then
					local row = pack.bonds.row(sim, life, r)
					if row and row.now then
						table.insert(does, row.now .. ".")
					end
				end
				local h = HABIT[fy.h or ""]
				local w = D.WISH[fy.w or ""]
				table.insert(people, {
					id = r.id, call = call(life, r), name = r.first, kind = kd.name or r.kind, age = r.age, bond = r.bond, alive = r.alive, job = job,
					step = pack.bonds and pack.bonds.STEPS[pack.bonds.stepOf(r.bond)].word or nil,
					habit = h and (string.upper(string.sub(h.does, 1, 1)) .. string.sub(h.does, 2)) or nil,
					wish = if r.alive then (if r.kind == "partner" and r.wantWords then r.wantWords else w and w.text) else nil,
					after = if r.alive then nil else h and h.after,
					mem = fy.m, memAt = fy.mAt, worry = worry, need = need, why = why, does = does,
					away = fy.away, live = fy.live, stand = fy.stand, gone = fy.gone,
					todo = if r.alive then api.todo(life, r, open[r.id] or (if rows then nil else sim:interactionsFor(life, r)), why) else {},
				})
			end
		end
		table.sort(people, function(a, b)
			if a.alive ~= b.alive then
				return a.alive
			end
			return if (a.bond or 0) ~= (b.bond or 0) then (a.bond or 0) > (b.bond or 0) else a.id < b.id
		end)
		local all = {}
		for _, h in helps do
			table.insert(all, { k = h.k, text = h.text, who = h.who })
		end
		local keepers = {}
		for i = #f.keep, 1, -1 do
			local x = f.keep[i]
			local d = D.KEEPS[x.k]
			if d then
				table.insert(keepers, { name = d.name, who = x.who, at = x.at, does = d.does, story = d.story, on = #f.keep - i < D.KEEP_MOST })
			end
		end
		return {
			name = life.last, mood = mood, word = MOOD[mood][1], line = MOOD[mood][2], home = home(life),
			people = people, helps = all, misses = api.misses(life), nexts = api.nexts(life), keep = keepers,
			standIn = if mood == "alone" then api.standIn(life) else nil,
			before = if f.before then { name = f.before.first .. " " .. tostring(f.before.last), call = f.before.call, text = f.before.first .. " " .. f.before.did .. "." } else nil,
		}
	end
	-- (nobody at home: who stands in, and what can grow there)
	function api.standIn(life: any): any
		local age_ = life.age or 0
		if age_ < 16 then
			return { who = "The people at the home", text = "Eleven children, two cooks and a caretaker with a very big key ring. It's loud. There's always somebody up.", grow = "Friends made young can grow into family. So can a mentor who stays." }
		end
		return { who = "The caretaker, and the night shift", text = "The caretaker has your spare key. The night shift at the depot keep a chair, and never ask.", grow = "Say yes when somebody offers you a chair. A home shared, a child, a friend who is Bound to you: that's a family too." }
	end

	-- ── into the rest of the game ──
	-- (the Guide's first page: server/Guide)
	local pages = type(pack.guide) == "table" and pack.guide.basics
	if type(pages) == "table" then
		table.insert(pages, math.max(1, #pages), {
			title = "Your family",
			text = "Close, they pay for school, buy your first gear, feed you before a Gate, and get you up again once inside. Cold, they don't. Then you have more time, and hit harder. PEOPLE, then MY FAMILY, says what each of them does for you, and needs.",
		})
	end
	local story = pack.lifeStory
	if story then
		local year, after = story.year, story.afterChoice
		story.year = function(sim: any, life: any, report: any, ...)
			year(sim, life, report, ...)
			api.year(sim, life, report)
		end
		story.afterChoice = function(sim: any, life: any, event: any, choice: any, report: any, ...)
			after(sim, life, event, choice, report, ...)
			api.afterChoice(sim, life, event, choice, report)
		end
	end
	if pack.variety then
		local merged = table.clone(pack.variety.TOKENS or {})
		for k, v in F.TOKENS do
			merged[k] = v
		end
		pack.variety.TOKENS = merged
		local tokens = pack.variety.tokens
		pack.variety.tokens = function(sim: any, life: any, ctx: any, text: string?)
			tokens(sim, life, ctx, text)
			if text == nil or string.find(text, "{f[ya]", 1) then
				api.fillTokens(sim, life, ctx)
			end
			-- (nobody calls their mother Dana: {mother}, {father} and {grandparent} are what you call them)
			for _, kind in { "mother", "father", "grandparent" } do
				if text ~= nil and string.find(text, "{" .. kind .. "}", 1, true) then
					local r = sim:firstRelation(life, kind)
					ctx[kind] = if r then call(life, r) else ctx[kind]
				end
			end
		end
	end
	-- (what your life lends you, said on the Gate's own card: the family's part of it too)
	if pack.lifeLoops and pack.lifeLoops.edgeOf then
		local edgeOf = pack.lifeLoops.edgeOf
		pack.lifeLoops.edgeOf = function(life: any): (any?, string?)
			local edge, words_ = edgeOf(life)
			local more = api.lends(life)
			if #more > 0 then
				-- (each on a line of its own)
				words_ = (if words_ then words_ .. "\n" else "") .. table.concat(more, "\n")
			end
			return edge, words_
		end
	end
	-- (a life that isn't an heir's finds one thing of the last one: Events/Family_Next)
	local legacy = pack.legacy
	if legacy then
		local onStart, onEnd = legacy.onLifeStart, legacy.onLifeEnd
		local wrapped = setmetatable({}, { __index = legacy })
		function wrapped.onLifeStart(sim: any, life: any, data: any, report: any): { string }
			local lines = onStart(sim, life, data, report)
			local l = type(data) == "table" and data.famLeft
			if type(l) == "table" and type(l.first) == "string" and D.KEEPS[l.k] and not life.flags.heir then
				state(life).left = l
			end
			return lines
		end
		function wrapped.onLifeEnd(sim: any, life: any, data: any): { string }
			local lines = onEnd(sim, life, data)
			if type(data) == "table" and type(life.relations) == "table" and type(life.flags) == "table" then
				local ok, l = pcall(api.told, life)
				data.famLeft = if ok then l else nil
			end
			return lines
		end
		pack.legacy = wrapped
	end
	if pack.bonds then
		local gate, sum, died = pack.bonds.gate, pack.bonds.sum, pack.bonds.died
		pack.bonds.gate = function(life: any): { [string]: number }
			local out = gate(life)
			for k, n in api.gate(life) do
				out[k] = (out[k] or 0) + n
			end
			return out
		end
		pack.bonds.sum = function(life: any, key: string): number
			return sum(life, key) + api.sum(life, key)
		end
		pack.bonds.died = function(sim: any, life: any, r: any)
			-- (family: the last card and what they left are ours; everybody else's are Bonds')
			if isKin(r) then
				pack.bonds.unsay(life, r)
				api.died(sim, life, r)
			else
				died(sim, life, r)
			end
		end
	end
	if pack.carry then
		local turn, leaves = pack.carry.turn, pack.carry.leave
		-- once a Gate: the voice of somebody Bound to you is stronger than anything you carry
		pack.carry.turn = function(life: any): any?
			local used = type(life) == "table" and type(life.carry) == "table" and life.carry.used
			local t = turn(life)
			local r = not used and type(life) == "table" and type(life.carry) == "table" and api.voice(life)
			if not r then
				return t
			end
			return { who = "Home", line = api.voiceLine(life, r) .. " Up.", heal = math.max(F.VOICE.heal, t and t.heal or 0), mana = math.max(F.VOICE.mana, t and t.mana or 0), tone = "good" }
		end
		pack.carry.leave = function(life: any)
			leaves(life)
			if type(life) == "table" and type(life.fam) == "table" then
				life.fam.fed = nil
			end
		end
	end
	return api
end

return F
