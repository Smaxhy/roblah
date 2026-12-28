--[[
	THE STORE. BitLeveling is a non-commercial fan game (spec fanWork = true), so the Robux
	store is OFF unless Config.store.sellInFanPacks is switched on, which is the owner's call
	and not recommended for someone else's IP. What's here is paid with Crystals, which come from
	playing (a day's gift, a life that ends, a goal), and nothing in it is left to chance.
	Honest by design: no timers, no fake scarcity, odds before anything random.

	An item's grant "gift:<id>" is one of GIFTS: `give(sim, life, report)` hands it to the life that is
	going (server/Store.luau keeps it for the next one if none is). `fits(sim, life)` says why this life
	can't use it yet, in one line; the button is closed then, with that line under it.
]]
local Journey = require(script.Parent:WaitForChild("Journey")) :: any
local Effects = require(script.Parent.Parent.Parent:WaitForChild("Engine"):WaitForChild("Effects")) :: any

local LETTERS = { "E", "D", "C", "B", "A", "S" }
local KIN = { mother = true, father = true, parent = true, guardian = true, grandparent = true, sibling = true, partner = true, child = true }

local function rankOf(sim: any, life: any): number
	local form = sim.pack.forms and sim.pack.forms[life.form]
	return math.clamp(tonumber(form and form.hunterRank) or 0, 0, 6)
end
-- the stat this life is best at, out of the ones a Hunter is measured by
local function best(sim: any, life: any): (string, string)
	local at, most = "strength", -1
	for _, key in { "strength", "agility", "intelligence" } do
		local n = life.stats and tonumber(life.stats[key]) or 0
		if n > most then
			at, most = key, n
		end
	end
	local def = sim.pack.statDefs and sim.pack.statDefs[at]
	return at, (def and def.name) or (string.upper(string.sub(at, 1, 1)) .. string.sub(at, 2))
end
local function home(life: any): { any }
	local out = {}
	for _, rel in life.relations or {} do
		if rel.alive and KIN[rel.kind] and not rel.userId then
			table.insert(out, rel)
		end
	end
	return out
end
local function team(life: any): number
	local p = life.party
	local n = 0
	for _, m in type(p) == "table" and p.members or {} do
		if m.alive ~= false then
			n += 1
		end
	end
	return n
end
local function noHunter(sim: any, life: any): string?
	return if rankOf(sim, life) < 1 then "For when you're a Hunter." else nil
end

local GIFTS: { [string]: any } = {
	lesson = {
		give = function(sim: any, life: any, report: any)
			local key, name = best(sim, life)
			-- (straight on the stat: a Crystal bought exactly 3, whatever training is worth to this life)
			life.stats[key] = math.min(sim:statCap(life, key), (tonumber(life.stats[key]) or 0) + 3)
			Effects.apply(sim, life, { log = "A Master's Lesson: one afternoon with somebody who has done this for forty years. Your " .. name .. " is what they worked on." }, report)
		end,
	},
	camp = {
		give = function(sim: any, life: any, report: any)
			Effects.apply(sim, life, { maxHealth = 12, log = "Mountain Camp: ten days of stairs, cold water and rice. You come home harder to knock over." }, report)
		end,
	},
	crate = {
		fits = noHunter,
		give = function(sim: any, life: any, report: any)
			Journey.give(sim, life, { mats = { crystals = 40 } }, report)
			Effects.apply(sim, life, { log = "A Smith's Crate is carried in: 40 crystals for the Forge." }, report)
		end,
	},
	core = {
		fits = noHunter,
		give = function(sim: any, life: any, report: any)
			local r = math.max(1, rankOf(sim, life))
			Journey.give(sim, life, { mats = { core = r, cores = 1 } }, report)
			Effects.apply(sim, life, { log = string.format("A Gate Core, packed in straw: rank %s, for the Forge.", LETTERS[r]) }, report)
		end,
	},
	table_home = {
		fits = function(_: any, life: any): string?
			return if #home(life) == 0 then "There's nobody at home to sit down with." else nil
		end,
		give = function(sim: any, life: any, report: any)
			local n = 0
			for _, rel in home(life) do
				rel.bond = math.clamp((tonumber(rel.bond) or 50) + 8, 0, 100)
				n += 1
			end
			Effects.apply(sim, life, { log = if n == 1 then "A long evening at one table, just the two of you. +8 bond." else string.format("A long evening at one table, with all %d of them. +8 bond with everybody at home.", n) }, report)
		end,
	},
	table_team = {
		fits = function(_: any, life: any): string?
			return if team(life) == 0 then "For when you have a team." else nil
		end,
		give = function(sim: any, life: any, report: any)
			Effects.apply(sim, life, { partyLoyalty = 8, log = "You take the team out, and nobody talks about Gates. +8 loyalty from each of them." }, report)
		end,
	},
}

return {
	note = "Everything here is paid with Crystals you earn by playing: 10 a day, and more for every life and record. Your Hunter rank is never for sale.",
	items = {
		{ key = "boost_heal", lunacy = 50, tier = "Health", consumable = true, name = "Healer's Visit", desc = "+40 Vitality, and every treatable injury gone.", grants = { "boost:heal" } },
		{ key = "gift_camp", lunacy = 45, tier = "Health", consumable = true, name = "Mountain Camp", desc = "At least +12 to your full Health, for this whole life.", grants = { "gift:camp" } },
		{ key = "gift_lesson", lunacy = 40, tier = "Training", consumable = true, name = "A Master's Lesson", desc = "+3 to the stat you're best at.", grants = { "gift:lesson" } },
		{ key = "gift_crate", lunacy = 30, tier = "Forge", consumable = true, name = "Smith's Crate", desc = "40 crystals for the Forge.", grants = { "gift:crate" } },
		{ key = "gift_core", lunacy = 60, tier = "Forge", consumable = true, name = "Gate Core", desc = "One core of your own rank, for the Forge.", grants = { "gift:core" } },
		{ key = "gift_home", lunacy = 25, tier = "People", consumable = true, name = "Dinner at Home", desc = "+8 bond with everybody in your family.", grants = { "gift:table_home" } },
		{ key = "gift_team", lunacy = 25, tier = "People", consumable = true, name = "Dinner for the Team", desc = "+8 loyalty from everybody in your team.", grants = { "gift:table_team" } },
	},
	GIFTS = GIFTS,
}
