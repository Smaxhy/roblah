--[[
	AN OLD SAVE AT THE NEW FORGE: what was forged, enchanted or half gathered before the Forge was remade
	comes through unchanged, or better, never worse.
		lune run tests/old_forge_save_check              against tests/fixtures/old_forge_save.json
		lune run tests/old_forge_save_check -- write F   writes that file (it was made by the version
		                                                 before the remake, commit f9618f3)
	  1. every weapon id an old save can hold is still a weapon, with its stars, shine and slots, and is
	     no weaker, slower or worth less
	  2. every old enchant at every level reads the same and is no weaker, alone and five together
	  3. half-finished crafts: a bag that could pay for a recipe still pays for it, and no recipe
	     takes more of anything than it did
	  4. a whole old life, saved and loaded: the same weapons, levels, materials, year's crafts
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local serde = require("@lune/serde")
local fs = require("@lune/fs")
local Loader = require("./loader")
process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Engine = Loader.require(root.Engine)
local pack = Loader.pack(root)
local sim = Engine.new(pack)
local C = pack.crafting or Loader.require(root.Games.BitLeveling.Crafting)
local Forge = Loader.require(root.Hunter.Forge)
local Weapons = Loader.require(root.Hunter.Weapons)
local Enchants = Loader.require(root.Hunter.Enchants)
local WL = Loader.require(root.Hunter.WeaponLevels)
local FILE = "tests/fixtures/old_forge_save.json"
local MORE = { "power", "damage", "attack", "hit", "tough", "speed", "slots", "worth" }
local OLD = { "keen", "swift", "momentum", "precision", "ruin", "executioner", "gatebreaker", "bane", "fortune", "vigor", "bulwark", "leech", "thorns", "manaflow", "reprise", "undertow", "infuse" }
-- (what a live number is better when it's lower)
local LOWER = { haste = true, cooldown = true, cd = true, taken = true, manaCost = true }

local function read(id: string): any
	local base, stars, shiny, list = Weapons.parse(id)
	local s = base and Forge.stats(id)
	if not s then
		return nil
	end
	local out: any = { stars = stars, shiny = shiny, n = #(list or {}), live = {} }
	for _, k in MORE do
		out[k] = s[k]
	end
	for k, v in Enchants.live(list) do
		if type(v) == "number" then
			out.live[k] = v
		end
	end
	return out
end
local function deep(t: any): any
	return serde.decode("json", serde.encode("json", t))
end

-- a life whose bag holds exactly what a recipe asks
local fx = { lab = 2 }
local ctx = { at = { forge = true, assoc = true }, fx = fx }
local function lifeWith(needs: any, class: string?): any
	local l: any = { id = "old", alive = true, age = 30, year = 30, money = needs.money or 0, form = "hunter_s", flags = { licensed = true, awakened = true }, stats = {}, gear = {}, stash = {}, wardrobe = {}, mats = { crystals = needs.shards or 0, cores = { 0, 0, 0, 0, 0, 0 }, parts = {} } }
	l.flags["class_" .. (class or "fighter")] = true
	C.bag(l)
	local anyLeft = 0
	for _, c in needs.crystals or {} do
		if c[1] == "any" then
			l.mats.graded[C.KINDS[1 + anyLeft % #C.KINDS]][c[2]] += c[3]
			anyLeft += 1
		else
			l.mats.graded[c[1]][c[2]] += c[3]
		end
	end
	for p, k in needs.parts or {} do
		l.mats.parts[p] = k
	end
	if needs.cores then
		l.mats.cores[needs.cores[1]] = needs.cores[2]
	end
	return l
end

local wrote = table.find(process.args, "write")
if wrote then
	local d: any = { weapons = {}, enchanted = {}, recipes = {} }
	local hosts = {}
	local ids = {}
	for id in Weapons.byId do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ids do
		for stars = 1, #Weapons.STARS do
			local g = Weapons.gearId(id, stars, stars % 2 == 0)
			d.weapons[g] = read(g)
		end
		hosts[Weapons.byId[id].grade] = hosts[Weapons.byId[id].grade] or id
	end
	for _, e in OLD do
		for lv = 1, Enchants.MAX_LEVEL do
			local x = { id = e, lv = lv, param = if e == "bane" then "dragons" elseif e == "infuse" then "fire" else nil }
			assert(Enchants.valid(x), e)
			local g = Weapons.gearId(hosts[1 + (lv % 6)], 5, false, { x })
			d.enchanted[g] = read(g)
		end
	end
	for _, five in { { "keen", "swift", "precision", "vigor", "leech" }, { "ruin", "infuse", "momentum", "undertow", "bulwark" }, { "executioner", "leech", "keen", "gatebreaker", "thorns" } } do
		local list = {}
		for i, e in five do
			table.insert(list, { id = e, lv = i, param = if e == "infuse" then "frost" else nil })
		end
		local g = Weapons.gearId(hosts[6], 5, true, list)
		d.enchanted[g] = read(g)
	end
	for _, r in C.RECIPES do
		d.recipes[r.id] = { needs = r.needs, gives = r.gives, class = r.class, ok = #C.missing(sim, lifeWith(r.needs, r.class), r, ctx) == 0 }
	end
	d.life = {
		gear = { weapon = Weapons.gearId(hosts[4], 4, false, { { id = "keen", lv = 3 }, { id = "leech", lv = 2 } }) },
		stash = { Weapons.gearId(hosts[6], 5, true), Weapons.gearId(hosts[2], 3, false, { { id = "infuse", lv = 1, param = "fire" } }) },
		mats = { crystals = 431, cores = { 3, 2, 1, 4, 0, 2 }, graded = {}, parts = { ingot = 5, thread = 3, ink = 2, paper = 1, focus = 2 }, kindStep = 3 },
		craftBook = { age = 30, n = 4 }, weaponXp = {},
	}
	for i, k in C.KINDS do
		d.life.mats.graded[k] = { i, i + 1, i, 2, 1, 1 }
	end
	d.life.weaponXp[d.life.gear.weapon] = 640
	fs.writeFile(process.args[wrote + 1], serde.encode("json", d))
	print("written: " .. process.args[wrote + 1])
	process.exit(0)
end

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then "  (" .. tostring(detail) .. ")" else ""))
	if not ok then
		failures += 1
	end
end
local d = serde.decode("json", fs.readFile(FILE))

local function compare(rows: any): (number, { string })
	local n, bad = 0, {}
	for id, was in rows do
		n += 1
		local now = read(id)
		if not now then
			table.insert(bad, id .. " is no weapon any more")
			continue
		end
		if now.stars ~= was.stars or now.shiny ~= was.shiny or now.n ~= was.n then
			table.insert(bad, id .. ": its stars, shine or enchants changed")
		end
		for _, k in MORE do
			if (now[k] or 0) < (was[k] or 0) - 1e-6 then
				table.insert(bad, string.format("%s: %s %s, was %s", id, k, tostring(now[k]), tostring(was[k])))
			end
		end
		for k, v in was.live do
			local x = now.live[k] or 0
			if (LOWER[k] and x > v + 1e-6) or (not LOWER[k] and x < v - 1e-6) then
				table.insert(bad, string.format("%s: %s %s, was %s", id, k, tostring(x), tostring(v)))
			end
		end
	end
	return n, bad
end
local function say(bad: { string }): string
	return #bad .. " worse: " .. table.concat(bad, "; ", 1, math.min(6, #bad))
end

print("1. stars")
local n, bad = compare(d.weapons)
check(#bad == 0 and n > 100, n .. " weapons with one to five stars are what they were, or better", say(bad))
print("2. enchants")
n, bad = compare(d.enchanted)
check(#bad == 0 and n >= 80, n .. " enchanted weapons are what they were, or better", say(bad))

print("3. half-finished crafts")
local count, lost = 0, {}
local byId = {}
for _, r in C.RECIPES do
	byId[r.id] = r
end
do
	for id, was in d.recipes do
		count += if was.ok then 1 else 0
		local r = byId[id]
		if not r then
			table.insert(lost, id .. " is gone")
			continue
		end
		if serde.encode("json", r.gives) ~= serde.encode("json", was.gives) and not (r.gives.part and was.gives.part and r.gives.part[2] >= was.gives.part[2]) then
			table.insert(lost, id .. " gives something else")
		end
		local l = lifeWith(was.needs, was.class)
		local why = C.missing(sim, l, r, ctx)
		if was.ok and #why > 0 and not C.plan(sim, l, r, ctx) then
			table.insert(lost, id .. ": " .. why[1])
		end
	end
end
check(count > 15 and #lost == 0, count .. " recipes: a bag that paid for one before still does", table.concat(lost, "; "))

print("4. a whole old life")
do
	local l = deep(d.life)
	l.flags, l.stats, l.alive, l.age, l.money = { licensed = true }, {}, true, 30, 100
	local want = deep(d.life)
	Forge.mats(l)
	C.bag(l)
	C.view(sim, l, ctx)
	check(l.gear.weapon == want.gear.weapon and l.stash[1] == want.stash[1] and l.stash[2] == want.stash[2], "the same weapons, letter for letter")
	check(WL.xp(l, l.gear.weapon) == 640, "with their levels", WL.xp(l, l.gear.weapon))
	local same = l.mats.crystals == want.mats.crystals
	for i = 1, 6 do
		same = same and l.mats.cores[i] == want.mats.cores[i]
	end
	for k, row in want.mats.graded do
		for i = 1, 6 do
			same = same and l.mats.graded[k][i] == row[i]
		end
	end
	for p, k in want.mats.parts do
		same = same and C.part(l, p) == k
	end
	check(same, "every shard, crystal, core and part is still in the bag")
	local full = Forge.weaponView(l, l.gear.weapon, true)
	check(full and #full.enchants == 2 and full.stars == 4, "and the Forge shows its stars and both enchants")
end

if failures > 0 then
	print(string.format("\nold_forge_save_check: %d FAILED", failures))
	process.exit(1)
end
print("\nold_forge_save_check: all held")
