--[[
	THE ESTATE (BitLeveling): where the Association, crafting and assets meet the life sim.
	Estate.install(pack) sets pack.estate, which the engine calls at a few small hooks:

		pack.estate.year(sim, life, report)     once a year (Sim:ageUp): assets first (upkeep,
		                                        income, crystals), then scroll buffs count down,
		                                        then the Association's yearly report (levy,
		                                        pension, licence, fines, medals)
		pack.estate.view(sim, life)             on the life's view (Engine/View): v.estate, a
		                                        short card for the profile
		pack.estate.inherit(sim, parent, heir)  the next life (Sim:newLifeFromHeir)
		pack.estate.revive(sim, life, report)   a wound that would kill (Engine/Effects):
		                                        true when insurance, a ward or a scroll saved it
		pack.estate.spoils(sim, life, rank, extra, boss)   a Gate's spoils on a card
		                                        (HunterWorld.loot): graded crystals, the levy's
		                                        count, a hidden room, the buffs' countdown
		pack.estate.safety(life)                fewer bad years (Sim's hazard roll)

	Lives that own nothing and hold no licence are never touched: no rolls are spent here (every
	"roll" is a count or a hash), so a life's own dice fall exactly as before.
]]

local Crafting = require(script.Parent:WaitForChild("Crafting"))
local Assets = require(script.Parent:WaitForChild("Assets"))
local Association = require(script.Parent:WaitForChild("Association"))
local hunter = script.Parent.Parent.Parent:WaitForChild("Hunter")
local Forge = require(hunter:WaitForChild("Forge"))
local Drops = require(hunter:WaitForChild("Drops"))

local Property = require(script.Parent:WaitForChild("Property"))

local Estate = { Crafting = Crafting, Assets = Assets, Association = Association, Property = Property }
Estate.hire, Estate.plan = Property.hire, Property.plan

-- graded crystals a Gate's spoils carry on a card (by its rank), beside the Forge's shards
Estate.SPOILS = { 2, 2, 3, 3, 4, 5 }

function Estate.year(sim: any, life: any, report: any)
	if not life.alive then
		return
	end
	local told = Property.migrate(life)
	if told then
		sim:push(life, report, { kind = "system", tone = "good", text = told })
	end
	Assets.year(sim, life, report)
	if type(life.scrollBuffs) == "table" and #life.scrollBuffs > 0 then
		Crafting.tickBuffs(life, true)
	end
	Association.year(sim, life, report, Assets.fx(life))
end

function Estate.view(sim: any, life: any): any?
	Assets.adopt(life)
	local licensed = life.flags and life.flags.licensed
	local owns = type(life.estate) == "table" and (next(life.estate.owned or {}) ~= nil or next(life.estate.relics or {}) ~= nil)
	if not licensed and not owns then
		return nil
	end
	local v: any = {}
	if licensed then
		local score, tierN, tier = Association.standing(life)
		local branch = Association.branchOf(sim, life)
		local s = Association.state(life)
		v.assoc = {
			tier = tier.name, tierN = tierN, score = score, branch = branch.name,
			tax = math.floor(Association.taxRate(life, branch, Assets.fx(life)) * 100 + 0.5),
			strikes = s.strikes, owed = s.owed, blocked = Association.blocked(life),
			next = Association.TIERS[tierN + 1] and Association.TIERS[tierN + 1].at or nil,
		}
	end
	if owns then
		local n = 0
		for _ in life.estate.owned or {} do
			n += 1
		end
		for _ in life.estate.relics or {} do
			n += 1
		end
		v.assets = { n = n, last = life.estate.lastYear }
	end
	v.crystals = Crafting.total(life)
	v.waiting = Property.waiting(life) -- (the dot on HOME: callers and trouble at your places)
	return v
end

function Estate.inherit(sim: any, parent: any, heir: any)
	local got = Assets.inherit(parent, heir)
	if #got > 0 then
		heir.estateFrom = { from = (parent.first or "") .. " " .. (parent.last or ""), list = got }
	end
end

function Estate.revive(sim: any, life: any, report: any): boolean
	local said = Assets.revive(life)
	if not said then
		return false
	end
	life.stats[sim.vital] = math.max(1, math.floor(sim:maxHealthOf(life) * 0.3))
	life.flags.estate_revived = true
	sim:push(life, report, { kind = "system", tone = "good", text = said })
	return true
end

function Estate.spoils(sim: any, life: any, rank: number, extra: { any }, boss: boolean?)
	-- (each is graded on its own: the Gate's own rank is the rare one, Hunter/Drops. A count, never dice)
	local function graded(from: string?): number
		local m = Forge.mats(life)
		m.gradeStep = ((tonumber(m.gradeStep) or 0) + 1) % 100000
		return Drops.grade(rank, (m.gradeStep * 0.6180339887) % 1, from)
	end
	local n = Estate.SPOILS[rank] or 2
	local by: { [number]: number } = {}
	for _ = 1, n do
		local g = graded()
		by[g] = (by[g] or 0) + 1
	end
	local kind: string? = nil
	local parts = {}
	for g = 6, 1, -1 do
		if by[g] then
			kind = Crafting.gain(life, kind, g, by[g])
			table.insert(parts, string.format("%d %s-grade", by[g], Crafting.LETTERS[g]))
		end
	end
	local line = string.format("%s %s crystal%s to keep", table.concat(parts, ", "), Crafting.KIND[kind :: string].name, if n == 1 then "" else "s")
	if boss then
		local g = graded("boss")
		Crafting.gain(life, "radiant", g, 1)
		line ..= string.format(", and a %s-grade Radiant one from the boss room", Crafting.LETTERS[g])
	end
	local est = life.estate
	if type(est) == "table" and (tonumber(est.hidden) or 0) > 0 then
		est.hidden -= 1
		Forge.gain(life, Forge.GAIN.clear[rank], rank, 1)
		Crafting.gain(life, nil, rank, 4)
		line ..= ". Your scroll opened a hidden room: more crystals and a core"
	end
	table.insert(extra, { kind = "system", text = "Crafting: " .. line .. "." })
	-- (the Association's levy is taken on what Gates earn: Forge.INCOME's raid pay by rank)
	Association.earn(life, Forge.INCOME.raid[rank] or 0)
	if type(life.scrollBuffs) == "table" and #life.scrollBuffs > 0 then
		Crafting.tickBuffs(life, false)
	end
end

function Estate.safety(life: any): number
	if type(life.estate) ~= "table" then
		return 0
	end
	return Assets.fx(life).safety
end

function Estate.install(pack: any)
	pack.estate = Estate
	-- (a workshop of your own, a gear shop: a share off what the Forge's steps cost)
	Forge.discountOf = function(life: any): number
		return if type(life) == "table" and type(life.estate) == "table" then Assets.fx(life).forge else 0
	end
	pack.traits = pack.traits or {}
	for id, def in Crafting.BUFF_TRAITS do
		if not pack.traits[id] then
			local t = table.clone(def)
			t.category = "buff"
			t.hidden = true
			pack.traits[id] = t
		end
	end
end

return Estate
