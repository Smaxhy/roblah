--[[
	THE HUNTER ASSOCIATION (BitLeveling, ORIGINAL GAME CONTENT): the centre of a Hunter's life.
	Pure data and pure functions (no Instances). Every name here is this game's own: the
	Association's chair, its branch heads and its rules are original (canon's Association and its
	people are only ever on the news).

	STANDING is your reputation from the missions board (HunterWork: life.work.rep) plus MERIT
	(life.assoc.merit: crystal quests, emergencies answered, bounty slips, medals) . Six tiers.
	A tier decides real things:
		tax      the Association's levy on what your Gates earned this year
		over     how many ranks over your own a Gate permit can be
		slots    Gate permits (assigned Gates) a year
		pension  paid every year from age 60
		cover    how much of a fine the Association's lawyers pay for you
		call     how much more an emergency call pays you (you are called first)
	RULES: raid over your permit, leave fines unpaid, or let your licence lapse and you get
	STRIKES. Three strikes suspend your licence for a year: no missions, no exams, no permits.

	BRANCHES: every country's branch has its own head and its own rule (A.BRANCHES).

	State on the life (saved with it): life.assoc = { merit, strikes, owed, suspendedTo,
	renewedAge, lapsed, earned, kills = {6}, permit = { rank, age }, permits = { age, n },
	quests = { age, done = {} }, medals = {}, calls }.

		A.standing(life) -> score, tierN, tier        A.branchOf(sim, life)
		A.blocked(life) -> why?                       A.fine(life, id, rank, branch) -> amount, suspended
		A.earn(life, amount)                          A.year(sim, life, report, fx)
		A.quests(sim, life) / A.handIn                A.slips / A.appraise / A.permit / A.renew / A.payFine
		A.view(sim, life, fx)
]]

local hunter = script.Parent.Parent.Parent:WaitForChild("Hunter")
local Forge = require(hunter:WaitForChild("Forge"))
local Crafting = require(script.Parent:WaitForChild("Crafting"))
local Work = require(script.Parent:WaitForChild("HunterWork"))

local A = {}
local cash = Forge.cash
local LETTERS = { "E", "D", "C", "B", "A", "S" }

A.TIERS = {
	{ at = 0, name = "Registered", tax = 0.20, over = 0, slots = 1, pension = 0, cover = 0, call = 1 },
	{ at = 40, name = "Member", tax = 0.18, over = 0, slots = 2, pension = 0, cover = 0, call = 1.1 },
	{ at = 120, name = "Trusted Member", tax = 0.15, over = 1, slots = 3, pension = 1, cover = 0.25, call = 1.2 },
	{ at = 300, name = "Senior Member", tax = 0.12, over = 1, slots = 4, pension = 2, cover = 0.5, call = 1.35 },
	{ at = 700, name = "Honoured Member", tax = 0.10, over = 2, slots = 5, pension = 4, cover = 0.75, call = 1.5 },
	{ at = 1500, name = "Pillar of the Association", tax = 0.07, over = 2, slots = 6, pension = 8, cover = 1, call = 1.75 },
}

-- the people who run it (original)
A.PEOPLE = {
	chair = { name = "Chairwoman Seol Ha-won", line = "She ran a collection team before she ran the Association, and still reads every casualty report herself." },
	inspector = { name = "Inspector Bae Do-gyun", line = "He checks permits at Gates. He has never once been in a hurry." },
	registrar = { name = "Registrar Noh Mi-rae", line = "She signs every licence. She remembers every name." },
}
-- a branch for every country a life can be in: its head and its own rule
local function B(country: string, name: string, head: string, rule: string, mods: any): any
	local b = { country = country, name = name, head = head, rule = rule, tax = 0, fines = 1, permit = 1, renew = 1, exchange = 0, pension = 1, cover = 0, call = 1 }
	for k, v in mods do
		b[k] = v
	end
	return b
end
A.BRANCHES = {
	korea = B("korea", "Korea Branch (HQ)", "Director Yun Seo-rae", "The head office. The rules as written.", {}),
	japan = B("japan", "Japan Branch", "Director Hayami Rin", "Permits are cheap here. Fines are not.", { permit = 0.7, fines = 1.5 }),
	china = B("china", "China Branch", "Director Liang Qiuyue", "The crystal exchange pays 5% more. Fines are half again.", { exchange = 0.05, fines = 1.5 }),
	usa = B("usa", "United States Branch", "Director Marcus Hale", "A lower levy (3% less), but a licence costs double to renew.", { tax = -0.03, renew = 2 }),
	india = B("india", "India Branch", "Director Anika Rao", "Licences renew at half price. Emergency calls pay a fifth more.", { renew = 0.5, call = 1.2 }),
	uk = B("uk", "United Kingdom Branch", "Director Edith Marlowe", "The branch's lawyers cover a quarter more of any fine.", { cover = 0.25 }),
	france = B("france", "France Branch", "Director Lucien Morel", "Pensions are half again as big.", { pension = 1.5 }),
	germany = B("germany", "Germany Branch", "Director Greta Brandt", "Fines are a quarter lower. Permits cost a quarter more.", { fines = 0.75, permit = 1.25 }),
	russia = B("russia", "Russia Branch", "Director Vera Sokolova", "The levy is 2% higher. Emergency calls pay a quarter more.", { tax = 0.02, call = 1.25 }),
	canada = B("canada", "Canada Branch", "Director Owen Tremblay", "Pensions are a quarter bigger. The levy is 1% higher.", { pension = 1.25, tax = 0.01 }),
	brazil = B("brazil", "Brazil Branch", "Director Rafaela Couto", "The crystal exchange pays 10% more.", { exchange = 0.10 }),
}
A.BRANCH_ORDER = { "korea", "japan", "china", "usa", "india", "uk", "france", "germany", "russia", "canada", "brazil" }
function A.branchOf(sim: any?, life: any): any
	local country = "korea"
	if sim and sim.districtDef then
		local ok, d = pcall(function()
			return sim:districtDef(life)
		end)
		if ok and type(d) == "table" and type(d.country) == "string" then
			country = d.country
		end
	end
	return A.BRANCHES[country] or A.BRANCHES.korea
end

A.RULES = {
	strikes = 3, -- then the licence is suspended
	suspend = 1, -- years
	renewEvery = 10, -- years a licence lasts
	renewFee = { 1, 2, 5, 12, 30, 80 },
	permitFee = { 2, 4, 9, 20, 48, 120 },
	slip = 5, -- monsters put down for one bounty slip
	slipPay = { 1, 2, 5, 11, 25, 63 },
	corePay = 0.4, -- of what the Forge asks for a core
	fineInterest = 0.1,
	pensionAge = 60,
	questPay = 1.6, -- x the exchange's price
}
A.FINES = {
	unlicensed = { name = "Raiding over your permit", mult = 3 },
	wreck = { name = "A raid that went wrong", mult = 2 },
	unpaid = { name = "Fines left unpaid", mult = 0 },
	lapsed = { name = "Working on a lapsed licence", mult = 1 },
}
A.MEDALS = {
	{ id = "bronze", at = 60, name = "Bronze Shield", title = "Shield of the Association" },
	{ id = "silver", at = 250, name = "Silver Shield", title = "Silver Shield" },
	{ id = "gold", at = 700, name = "Gold Star of Service", title = "Gold Star" },
	{ id = "order", at = 1600, name = "Order of the Open Gate", title = "Keeper of the Open Gate" },
}

-- what the Association gives with a tier: equipment that is never sold (Hunter/WearablesMore,
-- from = "assoc"). Given once, in the yearly report of the year the tier is reached.
A.GIFTS = {
	[2] = "wr_inspector_whistle",
	[3] = "wr_field_officer_cape",
	[4] = "wr_broker_signet",
	[5] = "wr_gate_reader_gloves",
	[6] = "wr_honour_guard_cape",
}

function A.state(life: any): any
	local s = life.assoc
	if type(s) ~= "table" then
		s = {}
		life.assoc = s
	end
	s.merit = tonumber(s.merit) or 0
	s.strikes = tonumber(s.strikes) or 0
	s.owed = tonumber(s.owed) or 0
	s.earned = tonumber(s.earned) or 0
	s.calls = tonumber(s.calls) or 0
	if type(s.kills) ~= "table" then
		s.kills = { 0, 0, 0, 0, 0, 0 }
	end
	if type(s.medals) ~= "table" then
		s.medals = {}
	end
	if s.renewedAge == nil then
		s.renewedAge = life.age or 16
	end
	return s
end
local function prankOf(sim: any?, life: any): number
	local form = sim and sim.pack.forms and sim.pack.forms[life.form or ""]
	return math.clamp((form and form.hunterRank) or 1, 1, 6)
end
A.prankOf = prankOf

function A.standing(life: any): (number, number, any)
	local s = A.state(life)
	local rep = type(life.work) == "table" and tonumber(life.work.rep) or 0
	local score = math.max(0, math.floor(rep + s.merit))
	local tier = 1
	for i, t in A.TIERS do
		if score >= t.at then
			tier = i
		end
	end
	return score, tier, A.TIERS[tier]
end
-- the levy rate on Gate income: the tier's, the branch's rule, and what you own (Assets fx.tax)
function A.taxRate(life: any, branch: any?, fx: any?): number
	local _, _, tier = A.standing(life)
	return math.clamp(tier.tax + ((branch and branch.tax) or 0) - ((fx and fx.tax) or 0), 0.02, 0.3)
end
function A.merit(life: any, n: number)
	local s = A.state(life)
	s.merit = math.max(0, s.merit + n)
end
-- money a Gate earned this year (the levy is taken on it at the year's end)
function A.earn(life: any, amount: number)
	if life.flags and life.flags.licensed then
		local s = A.state(life)
		s.earned += math.max(0, amount or 0)
	end
end

-- why the Association won't deal with this Hunter right now (nil: all is well)
function A.blocked(life: any): string?
	local s = A.state(life)
	if s.suspendedTo and (life.age or 0) < s.suspendedTo then
		return string.format("Your licence is suspended until you are %d. Pay your fines and keep to the rules.", s.suspendedTo)
	end
	if s.lapsed then
		return "Your licence has lapsed. Renew it at the Association's desk first."
	end
	return nil
end

-- a fine: the Association's lawyers pay their share first; a strike; three and you're suspended
function A.fine(life: any, id: string, rank: number?, branch: any?): (number, boolean)
	local s = A.state(life)
	local def = A.FINES[id] or A.FINES.wreck
	local _, _, tier = A.standing(life)
	local base = Work.MISSION_PAY[math.clamp(math.floor(rank or 1), 1, 6)] * def.mult * ((branch and branch.fines) or 1)
	local cover = math.clamp(tier.cover + ((branch and branch.cover) or 0), 0, 1)
	local amount = math.floor(base * (1 - cover) + 0.5)
	s.owed += amount
	s.strikes += 1
	s.lastFine = { id = id, name = def.name, amount = amount, covered = math.floor(base - amount + 0.5), age = life.age }
	life.flags.assoc_fined = true
	local suspended = false
	if s.strikes >= A.RULES.strikes then
		s.strikes = 0
		s.suspendedTo = (life.age or 0) + A.RULES.suspend
		life.flags.assoc_suspended = true
		suspended = true
	end
	return amount, suspended
end
function A.payFine(life: any): (string?, string?)
	local s = A.state(life)
	if s.owed <= 0 then
		return nil, "You owe nothing."
	end
	if (life.money or 0) < s.owed then
		return nil, string.format("You owe %s (you have %s).", cash(s.owed), cash(math.floor(life.money or 0)))
	end
	local paid = s.owed
	life.money -= paid
	s.owed = 0
	return "You paid your fines: " .. cash(paid) .. ". The file is closed.", nil
end
function A.renewFee(sim: any?, life: any, branch: any?): number
	return math.max(1, math.floor(A.RULES.renewFee[prankOf(sim, life)] * ((branch and branch.renew) or 1) + 0.5))
end
function A.renewDue(life: any): number
	return (A.state(life).renewedAge or 16) + A.RULES.renewEvery
end
function A.renew(sim: any?, life: any, branch: any?): (string?, string?)
	local s = A.state(life)
	if not s.lapsed and (life.age or 0) < A.renewDue(life) - 1 then
		return nil, string.format("Your licence is good until you are %d.", A.renewDue(life))
	end
	local fee = A.renewFee(sim, life, branch)
	if (life.money or 0) < fee then
		return nil, "Renewing costs " .. cash(fee) .. "."
	end
	life.money -= fee
	s.renewedAge = life.age
	s.lapsed = nil
	return string.format("Licence renewed for %s. It is good for %d years.", cash(fee), A.RULES.renewEvery), nil
end

-- ── Gate permits: the Association assigns you a Gate ────────────────────────
local function permitBook(life: any): any
	local s = A.state(life)
	if type(s.permits) ~= "table" or s.permits.age ~= (life.age or 0) then
		s.permits = { age = life.age or 0, n = 0 }
	end
	return s.permits
end
function A.permitsLeft(life: any): number
	local _, _, tier = A.standing(life)
	return math.max(0, tier.slots - permitBook(life).n)
end
function A.permitFee(rank: number, branch: any?): number
	return math.max(1, math.floor(A.RULES.permitFee[math.clamp(rank, 1, 6)] * ((branch and branch.permit) or 1) + 0.5))
end
-- the highest Gate a permit can be for
function A.permitMax(sim: any?, life: any): number
	local _, _, tier = A.standing(life)
	return math.clamp(prankOf(sim, life) + tier.over, 1, 6)
end
-- the Gate rank this Hunter may walk into alone without a fine (their own, or their permit's)
function A.allowedRank(sim: any?, life: any): number
	local s = A.state(life)
	local own = prankOf(sim, life)
	if type(s.permit) == "table" and s.permit.age == (life.age or 0) then
		return math.max(own, tonumber(s.permit.rank) or own)
	end
	return own
end
function A.permit(sim: any?, life: any, rank: any, branch: any?): (string?, string?)
	if not (life.flags and life.flags.licensed) then
		return nil, "Permits are for licensed Hunters."
	end
	local why = A.blocked(life)
	if why then
		return nil, why
	end
	rank = math.clamp(math.floor(tonumber(rank) or prankOf(sim, life)), 1, 6)
	if rank > A.permitMax(sim, life) then
		local _, tierN = A.standing(life)
		local nextOver = nil
		for i = tierN + 1, #A.TIERS do
			if A.TIERS[i].over > A.TIERS[tierN].over then
				nextOver = A.TIERS[i]
				break
			end
		end
		return nil, string.format("Your standing allows permits up to %s-rank.%s", LETTERS[A.permitMax(sim, life)], if nextOver then " Reach " .. nextOver.name .. " for a rank higher." else "")
	end
	if A.permitsLeft(life) <= 0 then
		return nil, "You've used every permit your standing gives you this year. AGE UP for more, or raise your standing."
	end
	local fee = A.permitFee(rank, branch)
	if (life.money or 0) < fee then
		return nil, "The permit costs " .. cash(fee) .. "."
	end
	life.money -= fee
	permitBook(life).n += 1
	local s = A.state(life)
	local held = if type(s.permit) == "table" and s.permit.age == (life.age or 0) then tonumber(s.permit.rank) or 0 else 0
	s.permit = { rank = math.max(rank, held), age = life.age or 0 }
	return string.format("PERMIT SIGNED: %s %s-rank Gate is assigned to you this year (%s).", if rank == 1 or rank >= 5 then "an" else "a", LETTERS[rank], cash(fee)), nil
end

-- ── bounty slips: monsters put down, handed in at the desk ──────────────────
function A.kill(life: any, rank: number)
	local s = A.state(life)
	local r = math.clamp(math.floor(rank or 1), 1, 6)
	s.kills[r] = (tonumber(s.kills[r]) or 0) + 1
end
function A.slipsReady(life: any): (number, number)
	local s = A.state(life)
	local slips, pay = 0, 0
	for r = 1, 6 do
		local n = math.floor((tonumber(s.kills[r]) or 0) / A.RULES.slip)
		slips += n
		pay += n * A.RULES.slipPay[r]
	end
	return slips, pay
end
function A.slips(life: any): (string?, string?)
	local s = A.state(life)
	local slips, pay = A.slipsReady(life)
	if slips <= 0 then
		return nil, string.format("No bounty slips yet. Every %d monsters you put down is one slip.", A.RULES.slip)
	end
	for r = 1, 6 do
		s.kills[r] = (tonumber(s.kills[r]) or 0) % A.RULES.slip
	end
	life.money = (life.money or 0) + pay
	A.merit(life, slips)
	return string.format("You handed in %d bounty slip%s: %s, and +%d merit.", slips, if slips == 1 then "" else "s", cash(pay), slips), nil
end

-- ── appraisal: the Association buys monster cores at its appraised price ─────
function A.corePrice(g: number): number
	return math.max(1, math.floor(Forge.corePrice(g) * A.RULES.corePay + 0.5))
end
function A.appraise(life: any, g: any, n: any): (string?, string?)
	g = math.clamp(math.floor(tonumber(g) or 1), 1, 6)
	n = math.max(1, math.floor(tonumber(n) or 1))
	local m = Forge.mats(life)
	if m.cores[g] < n then
		return nil, string.format("You have %d %s-rank cores.", m.cores[g], LETTERS[g])
	end
	local pay = A.corePrice(g) * n
	m.cores[g] -= n
	life.money = (life.money or 0) + pay
	return string.format("Appraised and sold: %d %s-rank monster core%s for %s.", n, LETTERS[g], if n == 1 then "" else "s", cash(pay)), nil
end

-- ── crystal quests: the Association (and your guild) ask for crystals ───────
-- three a year (four in a guild), the same for everyone in that branch that year
function A.quests(sim: any?, life: any): { any }
	local s = A.state(life)
	if type(s.quests) ~= "table" or s.quests.age ~= (life.age or 0) then
		s.quests = { age = life.age or 0, done = {} }
	end
	local branch = A.branchOf(sim, life)
	local prank = prankOf(sim, life)
	local year = life.year or 0
	local out = {}
	local n = if life.gd and life.gd.guild then 4 else 3
	for i = 1, n do
		local h = Crafting.hash(branch.country .. ":" .. tostring(year) .. ":" .. tostring(i))
		local kind = Crafting.KINDS[h % #Crafting.KINDS + 1]
		local g = math.clamp(prank - (if i == 1 then 1 else 0) - (h % 2), 1, 6)
		local count = 3 + (math.floor(h / 7) % 5)
		local guild = i == 4
		local pay = math.max(1, math.floor(Crafting.price(kind, g, year) * count * A.RULES.questPay * (if guild then 1.3 else 1) + 0.5))
		local id = string.format("q%d_%d", year, i)
		table.insert(out, {
			id = id, who = if guild then "Your guild" else "The Association", guild = guild or nil,
			kind = kind, kindName = Crafting.KIND[kind].name, color = Crafting.KIND[kind].color, from = Crafting.KIND[kind].from, grade = g, n = count, pay = pay, merit = 4 + g * 2,
			have = Crafting.have(life, kind, g), done = s.quests.done[id] == true or nil,
			line = string.format("%s needs %d %s crystals, grade %s or better.", if guild then "Your guild's smiths" else ({ "The research wing", "The barrier team", "The relief stores" })[i] or "The Association", count, Crafting.KIND[kind].name, LETTERS[g]),
		})
	end
	return out
end
function A.handIn(sim: any?, life: any, id: any): (string?, string?)
	for _, q in A.quests(sim, life) do
		if q.id == id then
			if q.done then
				return nil, "You already handed that one in."
			end
			if not Crafting.take(life, q.kind, q.grade, q.n) then
				return nil, string.format("You have %d of the %d %s crystals (grade %s or better). They drop in %s.", q.have, q.n, q.kindName, LETTERS[q.grade], Crafting.KIND[q.kind].from)
			end
			A.state(life).quests.done[q.id] = true
			life.money = (life.money or 0) + q.pay
			A.merit(life, q.merit)
			life.flags.assoc_quest = true
			if q.guild then
				life.flags.guild_supplied = true
			end
			return string.format("QUEST DONE: %d %s crystals handed in. %s paid %s, and +%d merit.", q.n, q.kindName, q.who, cash(q.pay), q.merit), nil
		end
	end
	return nil, "That quest is gone. New ones are posted every year."
end

-- ── a year passes: the Association's yearly report ──────────────────────────
function A.year(sim: any, life: any, report: any, fx: any?): any?
	if not (life.flags and life.flags.licensed) then
		return nil
	end
	local s = A.state(life)
	local branch = A.branchOf(sim, life)
	local prank = prankOf(sim, life)
	local _, tierBefore = A.standing(life)
	local bits = {}
	local net = 0
	-- what the life's cards did (they can only set flags)
	if life.flags.assoc_answered then
		life.flags.assoc_answered = nil
		s.calls += 1
		A.merit(life, 20)
	end
	if life.flags.assoc_refused then
		life.flags.assoc_refused = nil
		A.merit(life, -8)
	end
	if life.flags.assoc_helped then
		life.flags.assoc_helped = nil
		A.merit(life, 10)
	end
	if life.flags.assoc_claim then
		life.flags.assoc_claim = nil
		local amount, suspended = A.fine(life, "wreck", prank, branch)
		table.insert(bits, string.format("a %s fine for the raid that went wrong%s", cash(amount), if s.lastFine and s.lastFine.covered > 0 then " (the Association's lawyers paid " .. cash(s.lastFine.covered) .. " of it)" else ""))
		if suspended then
			table.insert(bits, "your licence is SUSPENDED for a year")
		end
	end
	-- the levy on what the Gates earned
	local rate = A.taxRate(life, branch, fx)
	local levy = math.floor(s.earned * rate + 0.5)
	if levy > 0 then
		local pay = math.min(levy, math.max(0, math.floor(life.money or 0)))
		life.money -= pay
		net -= pay
		if pay < levy then
			s.owed += levy - pay
		end
		table.insert(bits, string.format("levy %s (%d%% of %s)", cash(levy), math.floor(rate * 100 + 0.5), cash(math.floor(s.earned))))
	end
	s.lastLevy = { age = life.age, earned = math.floor(s.earned), levy = levy, rate = rate }
	s.earned = 0
	-- the pension
	local _, _, tier = A.standing(life)
	if (life.age or 0) >= A.RULES.pensionAge and tier.pension > 0 then
		local p = math.floor(Work.MISSION_PAY[prank] * tier.pension * branch.pension + 0.5)
		life.money += p
		net += p
		table.insert(bits, "pension " .. cash(p))
	end
	-- the licence
	if (life.age or 0) >= A.renewDue(life) and not s.lapsed then
		local fee = A.renewFee(sim, life, branch)
		if (life.money or 0) >= fee then
			life.money -= fee
			net -= fee
			s.renewedAge = life.age
			table.insert(bits, "licence renewed (" .. cash(fee) .. ")")
		else
			s.lapsed = true
			life.flags.assoc_lapsed = true
			table.insert(bits, "your licence LAPSED (renew it at the desk)")
		end
	end
	-- fines left unpaid grow, and count against you
	if s.owed > 0 then
		if (life.money or 0) >= s.owed then
			life.money -= s.owed
			net -= s.owed
			table.insert(bits, "fines paid (" .. cash(s.owed) .. ")")
			s.owed = 0
		else
			s.owed = math.floor(s.owed * (1 + A.RULES.fineInterest) + 0.5)
			s.strikes += 1
			if s.strikes >= A.RULES.strikes then
				s.strikes = 0
				s.suspendedTo = (life.age or 0) + A.RULES.suspend
				life.flags.assoc_suspended = true
				table.insert(bits, "your licence is SUSPENDED for a year (fines unpaid)")
			else
				table.insert(bits, "fines still owed: " .. cash(s.owed))
			end
		end
	elseif s.strikes > 0 and not (s.lastFine and s.lastFine.age == life.age) then
		s.strikes -= 1
	end
	-- medals and titles
	local score, tierN = A.standing(life)
	for _, m in A.MEDALS do
		if score >= m.at and not table.find(s.medals, m.id) then
			table.insert(s.medals, m.id)
			life.flags["title_" .. string.lower((string.gsub(m.title, "[^%a]", "_")))] = true
			life.flags["assoc_medal_" .. m.id] = true
			table.insert(bits, "you were given the " .. m.name)
		end
	end
	if tierN > tierBefore then
		table.insert(bits, "you are now a " .. A.TIERS[tierN].name)
	end
	for i = 2, tierN do
		life.flags["assoc_tier_" .. i] = true
		local gift = A.GIFTS[i]
		s.gifts = if type(s.gifts) == "table" then s.gifts else {}
		if gift and not s.gifts[gift] and sim.pack.gear and sim.pack.gear[gift] then
			local extra = {}
			if sim:giveGear(life, gift, extra) then
				s.gifts[gift] = true
				table.insert(bits, "the Association gave you the " .. sim.pack.gear[gift].name)
			end
		end
	end
	-- a national emergency is posted now and then (the cards ask you to answer)
	if tierN >= 2 and not A.blocked(life) then
		local h = Crafting.hash("call:" .. tostring(life.bornYear or 0) .. ":" .. tostring(life.age or 0))
		if h % 6 == 0 then
			local n = (s.posted or 0) % 3 + 1
			s.posted = (s.posted or 0) + 1
			life.flags["assoc_call_" .. n] = true
		end
	end
	if #bits > 0 then
		sim:push(life, report, { kind = "log", text = "The Association's yearly report (" .. branch.name .. "): " .. table.concat(bits, "; ") .. ".", deltas = if net ~= 0 then { money = net } else nil })
	end
	return s.lastLevy
end

-- ── what the Association screen shows ───────────────────────────────────────
function A.view(sim: any?, life: any, fx: any?): any
	local s = A.state(life)
	local score, tierN, tier = A.standing(life)
	local branch = A.branchOf(sim, life)
	local prank = prankOf(sim, life)
	local nextTier = A.TIERS[tierN + 1]
	local year = life.year or 0
	local slips, slipPay = A.slipsReady(life)
	local v: any = {
		licensed = (life.flags and life.flags.licensed) == true,
		-- (GET MY LICENCE, one press: a rank, 12 or older, and no licence yet: HunterWorld.getLicence)
		canLicence = (sim ~= nil and life.alive == true and not life.flags.licensed and not life.flags.world_rewritten and (life.age or 0) >= 12
			and ((sim.pack.forms[life.form or ""] or {}).hunterRank or 0) >= 1) or nil,
		score = score, tier = tier.name, tierN = tierN, nextAt = nextTier and nextTier.at or nil, nextName = nextTier and nextTier.name or nil,
		merit = s.merit, rep = score - s.merit,
		tax = math.floor(A.taxRate(life, branch, fx) * 100 + 0.5), over = tier.over, slots = tier.slots, slotsLeft = A.permitsLeft(life),
		cover = math.floor(math.clamp(tier.cover + branch.cover, 0, 1) * 100 + 0.5), call = tier.call * branch.call,
		pension = if tier.pension > 0 then math.floor(Work.MISSION_PAY[prank] * tier.pension * branch.pension + 0.5) else 0, pensionAge = A.RULES.pensionAge,
		branch = { name = branch.name, head = branch.head, rule = branch.rule }, chair = A.PEOPLE.chair,
		strikes = s.strikes, strikesMax = A.RULES.strikes, owed = s.owed, blocked = A.blocked(life), lapsed = s.lapsed or nil,
		suspendedTo = if s.suspendedTo and (life.age or 0) < s.suspendedTo then s.suspendedTo else nil,
		renewDue = A.renewDue(life), renewFee = A.renewFee(sim, life, branch), lastFine = s.lastFine, lastLevy = s.lastLevy, earned = math.floor(s.earned),
		permit = if type(s.permit) == "table" and s.permit.age == (life.age or 0) then s.permit.rank else nil,
		permitMax = A.permitMax(sim, life), permits = {}, slips = slips, slipPay = slipPay, slipEvery = A.RULES.slip,
		quests = A.quests(sim, life), cores = {}, exchange = {}, medals = {}, tiers = {}, money = math.floor(life.money or 0),
		buyLeft = Crafting.buyLeft(life), rank = prank, age = life.age,
		canRenew = (s.lapsed == true or (life.age or 0) >= A.renewDue(life) - 1) or nil,
	}
	for r = 1, A.permitMax(sim, life) do
		table.insert(v.permits, { rank = r, letter = LETTERS[r], fee = A.permitFee(r, branch) })
	end
	local m = Forge.mats(life)
	for g = 1, 6 do
		table.insert(v.cores, { grade = g, letter = LETTERS[g], n = m.cores[g], pay = A.corePrice(g) })
	end
	local bonus = branch.exchange + ((fx and fx.exchange) or 0)
	v.exchangeBonus = math.floor(bonus * 100 + 0.5)
	local bag = Crafting.bag(life)
	for _, k in Crafting.KINDS do
		for g = 1, 6 do
			if bag[k][g] > 0 or g <= prank then
				table.insert(v.exchange, {
					kind = k, name = Crafting.KIND[k].name, color = Crafting.KIND[k].color, grade = g, letter = LETTERS[g], n = bag[k][g],
					price = math.max(1, math.floor(Crafting.price(k, g, year) * (1 + bonus) + 0.5)), trend = Crafting.trend(k, g, year),
					buy = math.max(1, math.floor(Crafting.price(k, g, year) * Crafting.EXCHANGE.buyMarkup + 0.5)),
				})
			end
		end
	end
	for _, md in A.MEDALS do
		table.insert(v.medals, { id = md.id, name = md.name, at = md.at, have = table.find(s.medals, md.id) ~= nil or nil })
	end
	for i, t in A.TIERS do
		table.insert(v.tiers, { name = t.name, at = t.at, tax = math.floor(t.tax * 100 + 0.5), over = t.over, slots = t.slots, cover = math.floor(t.cover * 100 + 0.5), pension = t.pension, here = i == tierN or nil })
	end
	return v
end

return A
