--[[
	WHAT THE DO TAB SHOWS, BY AGE. Plays a few BitLeveling lives with the real engine (a plain
	life, a licensed Hunter, a Hunter in a guild) and, at chosen ages, counts what the DO tab
	lists (Engine/View: every activity the life can see that isn't `unlisted`) and what it could
	list if nothing were held back.

		lune run tools/do_counts                 the counts
		lune run tools/do_counts -- --names      and the names, by heading
]]

local process = require("@lune/process")
local Loader = require("../tests/loader")

process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Engine = Loader.require(root.Engine)
local pack = Loader.pack(root)
local sim = Engine.new(pack)
local showNames = table.find(process.args, "--names") ~= nil

local AGES = { 6, 10, 13, 16, 19, 25, 35, 50, 70 }
local KINDS = {
	{ id = "plain", label = "a life that never awakens" },
	{ id = "hunter", label = "a licensed C-rank Hunter (from 18)" },
	{ id = "guild", label = "a Hunter in a guild (from 22)" },
}

local function shown(life)
	local all, listed, byCat = 0, 0, {}
	-- (a capped set, the class skills, lists at most its cap, the ones open now first: Engine/View)
	local caps = pack.activityCategories.doCaps or {}
	local capN = {}
	for _, act in pack.activities do
		local visible = sim:activityState(life, act)
		if visible and not act.shop and not act.market then
			all += 1
			local isListed = not act.unlisted and not (act.listFrom and life.age < act.listFrom) and not (act.listTo and life.age > act.listTo)
			if isListed and act.listCap and caps[act.listCap] then
				capN[act.listCap] = (capN[act.listCap] or 0) + 1
				isListed = capN[act.listCap] <= caps[act.listCap]
			end
			if isListed then
				listed += 1
				local c = act.doGroup or act.category or "other"
				byCat[c] = byCat[c] or {}
				table.insert(byCat[c], act.name)
			end
		end
	end
	return all, listed, byCat
end

local totals = {}
for k, kind in KINDS do
	print(string.format("== %s", kind.label))
	local life = sim:newLife({ seed = 5150 + k * 31, birthEra = "under", difficulty = "normal" })
	local guard = 0
	for _, age in AGES do
		while life.alive and life.age < age and guard < 200 do
			guard += 1
			-- (cards are answered with their first open choice; nothing else is done)
			local g2 = 0
			while life.pending and g2 < 20 do
				g2 += 1
				local ev = sim.eventsById[life.pending]
				local chosen = false
				if ev and ev.choices then
					for i = 1, #ev.choices do
						local ok = pcall(function()
							sim:choose(life, i)
						end)
						if ok and life.pending ~= ev.id then
							chosen = true
							break
						end
					end
				end
				if not chosen then
					life.pending = nil
				end
			end
			if kind.id ~= "plain" and life.age >= 18 and not life.flags.licensed then
				life.form = "hunter_c"
				life.flags.aw_done, life.flags.licensed, life.flags.class_fighter = true, true, true
			end
			if kind.id == "guild" and life.age >= 22 and not life.flags.gd_member then
				-- (a real guild of the life's own city: the job list can't sign a guild career)
				pcall(function()
					local G = pack.hunterWorld and pack.hunterWorld.guilds
					local d = pack.districts and pack.districts[life.district]
					local here = G and G.guildsIn(life.district, d and d.country) or {}
					if here[1] then
						G.join(sim, life, here[1].id, {})
					end
				end)
			end
			local vit = pack.stats.vital or "vitality"
			life.stats[vit] = math.max(life.stats[vit] or 0, 60)
			life.money = math.max(life.money or 0, 40)
			Loader.ageUp(sim, life)
		end
		if not life.alive then
			life.alive = true
		end
		life.pending = nil
		local all, listed, byCat = shown(life)
		totals[age] = totals[age] or { all = 0, listed = 0, n = 0 }
		totals[age].all += all
		totals[age].listed += listed
		totals[age].n += 1
		local heads = {}
		for c, list in byCat do
			table.insert(heads, string.format("%s %d", c, #list))
		end
		table.sort(heads)
		print(string.format("  age %2d: %3d could show, %3d listed  (%s)", age, all, listed, table.concat(heads, ", ")))
		if showNames then
			for c, list in byCat do
				print(string.format("      %-9s %s", c, table.concat(list, " | ")))
			end
		end
	end
end
print("== average over the three lives")
for _, age in AGES do
	local t = totals[age]
	if t then
		print(string.format("  age %2d: %3.0f could show, %3.0f listed", age, t.all / t.n, t.listed / t.n))
	end
end
