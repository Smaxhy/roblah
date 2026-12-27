--[[
	THE FAMILY: what you can do with one of them, any year (BitLeveling, ORIGINAL GAME CONTENT).
	Family.install puts these with the other things to do with people (pack.interactions), and the
	FAMILY page offers the one or two that fit how things are. Engine/Sim asks can() if it's open,
	what it costs, and did() for what it does to the two of you (rel.fy, life.fam).

		{ id, name, short, desc, kinds, sort, cooldown, result = { ... , fam = { ... } }, logs,
		  can = function(life, r, api) -> open, why?     (nil: it isn't there at all)
		  cost = function(life, r, api) -> money
		  did = function(sim, life, r, api, report) }     after its result
	fam = { ... } in a result is FamilyKit's own effects, on this person.
]]
local OLD = { "mother", "father", "parent", "guardian", "grandparent" }
local KIN = { "mother", "father", "parent", "guardian", "grandparent", "sibling", "partner", "child" }
local GROWN = { "mother", "father", "parent", "guardian", "grandparent", "sibling", "partner" }

local A = {}
A.ORDER = { "fy_doctor", "fy_sunday", "fy_tell", "fy_eat", "fy_send", "fy_promise", "fy_live", "fy_borrow", "fy_shop_help", "fy_walk_out" }

-- (a sign that nobody has seen to yet, or one that time still helps)
local function ill(r: any): any?
	local s = type(r.fy) == "table" and r.fy.s
	return if s and not s.good then s else nil
end

A.LIST = {
	fy_doctor = {
		name = "Find {fy} a good doctor", short = "A doctor", desc = "{fySee}. A good doctor costs a lot, and usually buys years.", kinds = GROWN, sort = 0.1, minAge = 16,
		result = { fam = { sign = "doctor", bond = 4, mem = "You found them a good doctor." }, log = "The doctor was very thorough. {fy} told everybody in the waiting room your rank, your height, and what you were like as a baby." },
		can = function(life, r)
			local s = ill(r)
			return if s and s.did ~= "doctor" then true else nil
		end,
		cost = function(life, _, api)
			return api.sum_(life, 2)
		end,
	},
	fy_sunday = {
		name = "Go round every Sunday", short = "Sundays", desc = "{fySee}. Time with you does more than you'd think. It takes some of your year.", kinds = GROWN, sort = 0.2, minAge = 14, cooldown = 1,
		result = { fam = { bond = 8, mem = "You came every Sunday." }, sanity = 2, log = "Fifty-one Sundays. You missed one, and {fy} hasn't mentioned it, several times." },
		can = function(life, r)
			return if ill(r) then (life.actionsLeft or 0) > 0 or false else nil, "No time left this year"
		end,
		did = function(_, life, r)
			local s = ill(r)
			life.actionsLeft = math.max(0, (life.actionsLeft or 0) - 1)
			if s then
				if s.did == nil then
					s.did, s.due = "time", life.age + 3
				elseif (s.more or 0) < 4 then
					s.more = (s.more or 0) + 1
					s.due = (s.due or life.age + 1) + 1
				end
			end
		end,
	},
	fy_tell = {
		name = "Tell {fy} how it really goes", short = "Tell", desc = "What it's like in there. The dark part too. It's what they lie awake about anyway.", kinds = KIN, sort = 1.4, minAge = 12, relMinAge = 12, cooldown = 4,
		result = { fam = { bond = 7, mem = "You told them how it really goes in there." }, sanity = 4, log = "You told {fy} all of it. In the middle {fy} got up, and checked that the front door was locked, and came back. 'Go on,' said {fy}." },
		can = function(life, r)
			return if (life.gw and life.gw.counts and (life.gw.counts.raids or 0) > 0) then true else nil
		end,
		did = function(sim, life, r, api, report)
			if r.fy and r.fy.w == "told" then
				api.apply(sim, life, nil, { wish = true }, report, r)
			end
		end,
	},
	fy_eat = {
		name = "Eat with {fy} before a Gate", short = "Eat", desc = "Your next Gate: blows hurt you 4% less, and healing does 5% more. Second helpings aren't optional.", kinds = KIN, sort = 1.5, minAge = 12, relMinAge = 10, cooldown = 1, minBond = 40,
		result = { fam = { bond = 3, meal = true }, log = "{fy} put more on your plate each time you looked away. You can still feel it, in a good way." },
		can = function(life, _, api)
			if not life.flags.licensed then
				return nil
			end
			return not api.state(life).fed, "You've eaten. You're very full"
		end,
	},
	fy_send = {
		name = "Send {fy} some money", short = "Send money", desc = "No note, or a short one. If work's gone badly for them, it goes a long way.", kinds = { "mother", "father", "parent", "guardian", "grandparent", "sibling" }, sort = 1.6, minAge = 16, relMinAge = 16, cooldown = 1,
		result = { fam = { bond = 4, sent = 1, mem = "You send money. They tell the postman." }, log = "You sent it with no note. A week later there was a parcel: socks, and a jar, and half of it back." },
		logs = {
			sibling = "You sent it. {fy} sent back a photograph of what it went on. It's a very good photograph. It's a very odd lamp.",
			grandparent = "You sent it. {fy} rang to say that it was too much, and what the weather's doing where you are.",
			father = "You sent it. {fy} says that he bought a tap. There's also a new hat, in the hall, that nobody has explained.",
		},
		can = function(_, r)
			return if r.fy and r.fy.live then nil else true
		end,
		cost = function(life, _, api)
			return api.sum_(life, 1)
		end,
		did = function(_, life, r)
			if r.fy and r.fy.job == "lost" then
				r.bond = math.min(100, (r.bond or 0) + 5)
				r.fy.jobAt = (r.fy.jobAt or life.age) - 1
			end
		end,
	},
	fy_promise = {
		name = "Promise {fy} you'll come home", short = "Promise", desc = "Only the Gates you can win. In those, blows hurt you less. In a Gate above your rank, the promise weighs on you.", kinds = KIN, sort = 1.7, minAge = 14, relMinAge = 5, cooldown = 6, minBond = 55,
		result = { fam = { bond = 5, vow = true, mem = "You promised to come home, every time." }, log = "'Say it again,' said {fy}. You said it again. {fy} nodded, as if that was that, and wrote it on the calendar, on every day." },
		can = function(life)
			return if life.flags.licensed and not (type(life.carry) == "table" and life.carry.vow == "promise") then true else nil
		end,
	},
	fy_live = {
		name = "Ask {fy} to live with you", short = "Live with me", desc = "There's room. {fy} will be there when you come in, whatever time it is.", kinds = OLD, sort = 1.8, minAge = 22, relMinAge = 55, minBond = 60, cooldown = 4,
		result = { fam = { bond = 6, live = true, mem = "You carried their armchair up yourself." }, loop = { home = 8 }, log = "{fy} said no, and then no, and then what about the armchair. You carried the armchair. It was four floors. It turns out to be a very good armchair." },
		can = function(life, r)
			if (life.home == nil and (life.flags.homeTier or 0) < 1) or (r.fy and r.fy.live) then
				return nil
			end
			return true
		end,
	},
	fy_borrow = {
		name = "Ask {fy} for money", short = "Ask for help", desc = "You're short, and they'd never say no. That's why it's hard to ask.", kinds = { "mother", "father", "parent", "guardian", "grandparent" }, sort = 2.6, minAge = 16, cooldown = 6, minBond = 45,
		result = { fam = { bond = -6, mem = "You asked for money. They'd already got it out." }, log = "{fy} had the envelope ready before you'd finished the sentence. It was a long sentence. Neither of you looked at the envelope." },
		can = function(life, r, api)
			if (life.money or 0) >= api.sum_(life, 1) then
				return nil
			end
			return not (r.fy and r.fy.job == "lost"), "They haven't got it either, this year"
		end,
		did = function(sim, life, r, api, report)
			local n = math.max(2, api.sum_(life, 1))
			life.money = (life.money or 0) + n
			api.push(sim, life, report, string.format("%s gave you %s.", api.call(life, r), api.cash(n)), "good", { money = n })
		end,
	},
	fy_shop_help = {
		name = "Mind {fy}'s shop for a week", short = "Mind the shop", desc = "Somebody has to. You keep what's in the till on Friday.", kinds = { "mother", "father", "parent", "sibling" }, sort = 1.9, minAge = 14, cooldown = 1,
		result = { fam = { bond = 6, mem = "You minded the shop, and the shop survived." }, charisma = 1, money = { 2, 5 }, log = "You sold a left boot, four lamps, and something nobody could name. {fy} was very pleased about the something." },
		can = function(_, r)
			return if r.fy and r.fy.job == "shop" then true else nil
		end,
	},
	-- the other road, on purpose
	fy_walk_out = {
		name = "Walk out, and don't ring", short = "Walk out", desc = "You're done. No help from home after this: more time, a harder arm, and a very quiet phone.", kinds = { "mother", "father", "parent", "guardian", "grandparent", "sibling" }, sort = 9.4, minAge = 16, relMinAge = 14, cooldown = 5, maxBond = 74,
		result = { fam = { mem = "You walked out. They stood at the window." }, loop = { home = -12 }, willpower = 3, sanity = -4, log = "You said all of it, and then a bit more. You shut the door quietly, which was worse. Nobody came down after you. The light in the window stayed on." },
		can = function(_, r)
			return if (r.bond or 0) > 20 then true else nil
		end,
		did = function(_, life, r)
			r.bond = math.min(r.bond or 0, 15)
			r.fy.at = life.age
			r.fy.left = life.age
		end,
	},
}

return A
