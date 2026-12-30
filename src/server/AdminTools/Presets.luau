--[[
	TEST PRESETS (the mod menu, server): a whole Hunter in one press. Rank, class, stats, skills,
	weapon, clothes, level, constellation, mastery and class upgrade.

	The numbers are the ones docs/BALANCE.md is measured with (tests/scaling_rig.dress; the check
	tests/mod_tools_check puts both side by side):
		typical   the main stat at half the rank's cap, a plain weapon of the rank, the first skills
		perfect   every stat at the cap, a Shiny five-star S weapon with six enchants at V, mastery X
		start     somebody who just woke up as an E-rank
	A preset is worn until the tester leaves the server (AdminTools.left puts their life back) or
	presses "Put my life back".

		P = Presets.new(env)       env = { sim, Content, mod = hunterMod(name) }
			P.list() -> { { id, name, sub } }
			P.build(id, class?) -> { life = fn(life), prog, name } | nil, why
			P.wear(id, life, data, class?) -> error?, words
			P.save(name, life, data) -> error?, words       (data.modTools, the admin's own save)
			P.mine(data) -> { { id, name, sub } }           P.drop(id, data)
]]

local Presets = {}

local LETTER = { "E", "D", "C", "B", "A", "S" }
local MAIN = { fighter = "strength", mage = "intelligence", assassin = "agility", tanker = "vitality", ranger = "agility", healer = "willpower" }
local SECOND = { fighter = "vitality", mage = "willpower", assassin = "strength", tanker = "strength", ranger = "intelligence", healer = "intelligence" }
local FAMILY = { fighter = "sword", mage = "staff", assassin = "daggers", tanker = "hammer", ranger = "bow", healer = "rod" }
local LEVEL = { typical = { 6, 15, 35, 130, 230, 380 }, best = { 150, 250, 400, 550, 750, 1000 } }
local MASTERY = { 20, 60, 140, 200, 300, 300 }
local STATS = { "strength", "agility", "intelligence", "vitality", "willpower", "charisma", "luck" }
local Climb = require(script.Parent:WaitForChild("Climb")) :: any

local MARK = { "S+", "SS+", "SSS+" }
-- (the rank a class upgrade opens at: Hunter/Ladder.allowed)
local UP_RANK = { 4, 5, 6 }

Presets.MOST = 6 -- (saved ones an admin can keep)
-- what a saved preset keeps of a life
Presets.PART = { "stats", "capBonus", "form", "traits", "talent", "gear", "weaponXp", "build", "money", "age" }
Presets.PROG = { "hlProg", "hlBar" }

local function deep(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = deep(x)
	end
	return out
end

local function capOf(rank: number): number
	return if rank >= 6 then 500 else 100 + ({ 25, 55, 95, 150, 230 })[rank]
end

function Presets.new(env: any): any
	local sim, Content, mod = env.sim, env.Content, env.mod
	local P: any = {}

	local function weaponOf(class: string, grade: number): string?
		local Weapons = mod("Weapons")
		local best, gap = nil, 99
		for _, w in Weapons.list do
			if w.family == FAMILY[class] and not w.unique then
				local d = math.abs(w.grade - grade)
				if d < gap then
					best, gap = w.id, d
				end
			end
		end
		if best and Weapons.byId[best].grade == grade then
			return best
		end
		for _, w in Weapons.list do
			if w.class == class and w.grade == grade and not w.unique then
				return w.id
			end
		end
		return best
	end

	-- the record: level, titles, the constellation (the class first, damage first), the upgrade
	local function chart(level: number, key: string, up: number, best: boolean, sub: any?): any
		local G = mod("Progression")
		local st = G.newState()
		st.xp = G.totalFor(level)
		if best then
			local top, score = nil, -1
			for id, t in G.titleById do
				st.titles[id] = 1
				local s = t.bonus and t.bonus.dmg or 0
				if s > score then
					top, score = id, s
				end
			end
			st.title = top
		end
		st.up = { [key] = up }
		if sub then
			Climb.sky(st, key, sub, G)
		end
		local function worth(id: string): number
			local n, w = G.nodes[id], 0
			for k, v in n.effect or {} do
				if string.sub(k, 1, 3) == "dmg" or k == "attack" or k == "crit" then
					if type(v) == "table" then
						for _, x in v do
							w += x
						end
					else
						w += v
					end
				end
			end
			return w / (n.cost or 1)
		end
		for _, tree in { key, "general" } do
			local list = table.clone(G.trees[tree].nodes)
			table.sort(list, function(a, b)
				local wa, wb = worth(a), worth(b)
				return if wa ~= wb then wa > wb else a < b
			end)
			local again = true
			while again do
				again = false
				for _, id in list do
					if G.canAllocate(st, key, id) and G.allocate(st, key, id) then
						again = true
						break
					end
				end
			end
		end
		if best then
			for _ = 1, 400 do
				local took = false
				for id in G.ascendant do
					if G.canAscend(st, key, id) and G.ascend(st, key, id) then
						took = true
					end
				end
				if not took then
					break
				end
			end
		end
		return st
	end

	-- a Hunter put together: { class, rank, kind = "start" | "typical" | "best", up }
	local function dress(life: any, data: any, o: any)
		local Weapons, Wear, Builds, Attributes, WL = mod("Weapons"), mod("Wearables"), mod("Builds"), mod("Attributes"), mod("WeaponLevels")
		local class, rank, best, green = o.class, o.rank, o.kind == "best", o.kind == "start"
		for _, c in mod("Abilities").CLASSES do
			life.flags["class_" .. c] = nil
		end
		life.flags["class_" .. class] = true
		if type(life.gw) == "table" then
			life.gw.class = class
		end
		for _, k in { "licensed", "classKitIssued", "awakened", "aw_done", "rank_day" } do
			life.flags[k] = true
		end
		life.flags.unregistered = nil
		sim:setForm(life, "hunter_" .. string.lower(LETTER[rank]), {})
		life.age = math.max(tonumber(life.age) or 0, 20)
		local main, second = MAIN[class], SECOND[class]
		local cap = capOf(rank)
		for _, k in STATS do
			life.stats[k] = math.floor(cap * (if best then 1 elseif green then 0.26 elseif k == main then 0.5 elseif k == second then 0.35 else 0.22))
		end
		life.stats.vitality = math.max(life.stats.vitality, 100)
		-- skills: everything the rank allows (perfect), or the class's first path
		life.traits, life.talent = {}, nil
		for _, id in Content.traits.order do
			local d = Content.traits[id]
			if d and d.category == "skill" and (d.rank or 1) <= rank then
				local mine = d.class == class or (best and (d.craft or (type(d.classes) == "table" and table.find(d.classes, class) ~= nil)))
				if mine and (best or (d.step or 1) <= (if green then 1 else 6)) then
					table.insert(life.traits, id)
				end
			end
		end
		life.build = { v = 1, p = main, w = "charisma" }
		local arch = Builds.archetypeFor(class, life.build)
		if arch then
			life.build.arch = arch.id
			table.insert(life.traits, Builds.traitId(arch.id))
		end
		local base = weaponOf(class, if best then 6 else rank)
		local weapon = base and (if best
			then Weapons.gearId(base, 5, true, { { id = "keen", lv = 5 }, { id = "infuse", param = "fire", lv = 5 }, { id = "ruin", lv = 5 }, { id = "precision", lv = 5 }, { id = "gatebreaker", lv = 5 }, { id = "momentum", lv = 5 } })
			else Weapons.gearId(base, if rank >= 4 then 2 else 1, false, if rank >= 3 then { { id = "keen", lv = 1 } } else nil))
		life.gear = { weapon = weapon }
		life.weaponXp = {}
		if weapon then
			local xp = 0
			for lv = 1, (if best then WL.MAX else 2 + rank) - 1 do
				xp += WL.need(lv)
			end
			life.weaponXp[weapon] = xp
		end
		life.gear.armor = if green then nil elseif best then "vault_mantle" .. rank else "vault_shell" .. math.max(1, rank - 1)
		for _, slot in Wear.SLOTS do
			local top, score = nil, -1
			for _, w in Wear.list do
				local g = if best then math.min(6, rank + 1) else math.max(1, rank - 1)
				if w.slot == slot.kind and w.grade <= g and (w.class == class or w.class == "any") and life.gear["ear"] ~= w.id and life.gear["ring"] ~= w.id then
					local def = Content.gear[w.id]
					local s
					if best then
						local lv = def.live or {}
						s = (lv.dmg or 0) * 6 + (lv.crit or 0) * 4 + (lv.critMult or 0) * 2 + (lv.skill or 0) * 5 + ((def.wear and def.wear[main]) or 0) * 0.02 + (if w.synergy and life.build.arch == w.synergy then 1 else 0)
					else
						s = if w.grade == g and w.rarity == "common" then 1 else 0
					end
					if s > score then
						top, score = w.id, s
					end
				end
			end
			if top and not green and (best or slot.id == "head" or slot.id == "neck" or slot.id == "hands" or slot.id == "ring") then
				life.gear[slot.id] = top
			end
		end
		local key = mod("Progression").classKey(class)
		local level = if green then 2 elseif best then LEVEL.best[rank] else LEVEL.typical[rank]
		local st = chart(level, key, o.up or 0, best, o.sub)
		for _, ab in mod("Abilities").list do
			st.mastery[ab.id] = if best then 7500 else MASTERY[rank]
		end
		if not green then
			local n, most = Attributes.points(level), Attributes.CAP[rank]
			local a = math.min(most, math.floor(n * 0.67 + 0.5))
			st.pts = { [key] = { [main] = a, [second] = math.min(most, n - a) } }
		end
		-- (their first six Gates are behind them: every move slot is open. A beginner's open one a Gate)
		st.open = if green then {} else { E = true, R = true, T = true, G = true }
		data.hlProg = st
		data.hlBar = nil
		life.stats[sim.vital] = sim:maxHealthOf(life)
	end

	P.build = dress

	local SHELF: any = {
		{ id = "start", name = "E-rank beginner", sub = "Just woke up. Level 2, a plain weapon.", o = { rank = 1, kind = "start" } },
	}
	for _, r in { 3, 4, 5, 6 } do
		table.insert(SHELF, { id = "typical" .. LETTER[r], name = "Typical " .. LETTER[r] .. "-rank", sub = "Level " .. LEVEL.typical[r] .. ", an ordinary weapon and clothes.", o = { rank = r, kind = "typical" } })
	end
	for _, r in { 5, 6 } do
		table.insert(SHELF, { id = "perfect" .. LETTER[r], name = "Perfect " .. LETTER[r] .. "-rank", sub = "Everything at its best. Level " .. LEVEL.best[r] .. ".", o = { rank = r, kind = "best" } })
	end
	table.insert(SHELF, { id = "rich", name = "Rich", sub = "A trillion won. Nothing else changes.", money = 1000000 })
	table.insert(SHELF, { id = "end", name = "End game", sub = "A Monarch with everything, and a trillion won.", o = { rank = 6, kind = "best", up = 3 }, money = 1000000 })
	-- (every class at every upgrade: the plain rank-S one, then S+, SS+ and the Monarch)
	local Sub = mod("Subclasses")
	for _, class in (mod("Abilities") or { CLASSES = {} }).CLASSES do
		local a = Content.affinities and Content.affinities[class]
		local name = (a and a.name) or class
		for up = 0, 3 do
			local r = if up == 0 then 6 else UP_RANK[up]
			table.insert(SHELF, {
				id = "up" .. class .. up, up = up, class = class,
				name = if up == 0 then "Perfect " .. name elseif up == 3 then name .. " Monarch (SSS+)" else name .. " " .. MARK[up],
				sub = LETTER[r] .. "-rank, level " .. LEVEL.best[r] .. ", best of everything.",
				o = { rank = r, kind = "best", up = up, class = class },
			})
		end
	end
	local byId = {}
	for _, s in SHELF do
		byId[s.id] = s
	end

	function P.list(which: string?): { any }
		local out = {}
		for _, s in SHELF do
			if (which == "class") == (s.class ~= nil) then
				table.insert(out, { id = s.id, name = s.name, sub = s.sub })
			end
		end
		return out
	end

	function P.wear(id: string, life: any, data: any, class: string?): (string?, string?)
		local s = byId[id]
		if not s then
			return "No Hunter saved like that.", nil
		end
		if s.o then
			local o = table.clone(s.o)
			o.class = o.class or class
			if not MAIN[o.class or ""] then
				o.class = "fighter"
			end
			dress(life, data, o)
			class = o.class
		end
		if s.money then
			life.money = math.max(tonumber(life.money) or 0, s.money)
		end
		local title = ""
		if s.o and (s.o.up or 0) > 0 and Sub then
			local L = mod("Ladder")
			local ok, words = pcall(function()
				local key = mod("Progression").classKey(class)
				return L.classTitle(Sub, class, L.subclassOf(data.hlProg, key, mod("Progression"), Sub), s.o.up)
			end)
			title = if ok and type(words) == "string" and words ~= "" then " (" .. words .. ")" else ""
		end
		return nil, s.name .. title .. ". It ends when you leave."
	end

	-- ── their own ──
	-- (a record holds a number for every move, star and title there is, mostly the same one: kept
	-- as that number and what differs, or six saved Hunters would be a third of a megabyte)
	local function idsOf(field: string): { string }
		local out = {}
		if field == "mastery" then
			for _, ab in mod("Abilities").list do
				table.insert(out, ab.id)
			end
		else
			local G = mod("Progression")
			for id in (if field == "asc" then G.ascendant else G.titleById) do
				table.insert(out, id)
			end
		end
		return out
	end
	local PACKED = { "mastery", "asc", "titles" }
	local function squeeze(prog: any): any
		if type(prog) ~= "table" then
			return nil
		end
		local out = deep(prog)
		for _, field in PACKED do
			local t = prog[field]
			if type(t) == "table" then
				local n: { [any]: number }, common, most = {}, 0, 0
				for _, id in idsOf(field) do
					local v = t[id] or 0
					n[v] = (n[v] or 0) + 1
					if n[v] > most then
						common, most = v, n[v]
					end
				end
				local but = {}
				for _, id in idsOf(field) do
					local v = t[id] or 0
					if v ~= common then
						but[id] = v
					end
				end
				out[field] = { all = common, but = but }
			end
		end
		return out
	end
	local function unfold(kept: any): any
		local out = deep(kept)
		for _, field in PACKED do
			local t = type(out) == "table" and out[field]
			if type(t) == "table" and t.but then
				local whole = {}
				for _, id in idsOf(field) do
					local v = if t.but[id] ~= nil then t.but[id] else t.all
					whole[id] = if v ~= 0 then v else nil
				end
				out[field] = whole
			end
		end
		return out
	end
	local function shelfOf(data: any): any
		local t = if type(data.modTools) == "table" then data.modTools else {}
		data.modTools = t
		t.presets = if type(t.presets) == "table" then t.presets else {}
		return t.presets
	end
	function P.mine(data: any): { any }
		local out = {}
		for i, s in shelfOf(data) do
			table.insert(out, { id = tostring(i), name = tostring(s.name), sub = tostring(s.sub or "") })
		end
		return out
	end
	function P.save(name: any, life: any, data: any, into: any, sub: string): (string?, string?)
		local words = string.match(string.gsub(tostring(name or ""), "[%c<>]", ""), "^%s*(.-)%s*$") or ""
		words = string.sub(words, 1, 24)
		if #words < 1 or not utf8.len(words) then
			return "Give it a name first.", nil
		end
		local shelf = shelfOf(into)
		local at = nil
		for i, s in shelf do
			if s.name == words then
				at = i
			end
		end
		if not at and #shelf >= Presets.MOST then
			return "Six are saved already. Delete one first.", nil
		end
		local keep: any = { name = words, sub = sub, life = {}, flags = {}, data = {} }
		for _, k in Presets.PART do
			keep.life[k] = deep(life[k])
		end
		for k, v in life.flags do
			if v == true and (string.sub(k, 1, 6) == "class_" or table.find({ "licensed", "classKitIssued", "awakened", "aw_done", "rank_day", "leveler", "reawakened", "limit_broken" }, k)) then
				keep.flags[k] = true
			end
		end
		for _, k in Presets.PROG do
			keep.data[k] = if k == "hlProg" then squeeze(data[k]) else deep(data[k])
		end
		shelf[at or #shelf + 1] = keep
		return nil, "Saved: " .. words .. "."
	end
	function P.load(id: any, from: any, life: any, data: any): (string?, string?)
		local s = shelfOf(from)[tonumber(id) or 0]
		if type(s) ~= "table" then
			return "No Hunter saved like that.", nil
		end
		for _, c in mod("Abilities").CLASSES do
			life.flags["class_" .. c] = nil
		end
		life.flags.leveler = nil
		for k, v in s.flags do
			life.flags[k] = v
			if v and string.sub(k, 1, 6) == "class_" and type(life.gw) == "table" then
				life.gw.class = string.sub(k, 7)
			end
		end
		if type(s.life.form) == "string" and s.life.form ~= life.form then
			sim:setForm(life, s.life.form, {})
		end
		for _, k in Presets.PART do
			life[k] = deep(s.life[k])
		end
		for _, k in Presets.PROG do
			data[k] = if k == "hlProg" then unfold(s.data[k]) else deep(s.data[k])
		end
		return nil, s.name .. ". It ends when you leave."
	end
	function P.drop(id: any, from: any): (string?, string?)
		local shelf = shelfOf(from)
		local s = shelf[tonumber(id) or 0]
		if not s then
			return "No Hunter saved like that.", nil
		end
		table.remove(shelf, tonumber(id) :: number)
		return nil, "Deleted " .. tostring(s.name) .. "."
	end
	return P
end

return Presets
