--[[
	WHAT THE FOUR MONARCHS LEFT IN THEIR WEAPONS (Hunter/Invasion/Regalia GIFT; server/HunterLive/Invasion/Gifts):
	  1. the lists: four of them, each in all six of its Monarch's weapons, each class its own way and its own words
	  2. each of the twenty-four does what its card says, on the live server, no sooner than it says
	  3. THE LID: ten seconds of ordinary fighting, for every one of them: what the gift adds of itself stays
	     under a fifth of what the Hunter does anyway, at each of its three ranks; and however fast somebody
	     hits, one foe never takes more from it than Regalia.LID says
		lune run tests/regal_gifts_check
	Exit code 1 on any failure. (How it looks: tests/regal_gifts_fx_check, tools/vfx/gift_sheet.)
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new({ players = 2 })
local env = rig.env
local check, L, shared, S = env.check, env.Loader, env.shared, env.S
local Weapons, Traits = rig.Weapons, L.require(shared.Hunter.WeaponTraits)
local Regalia = L.require(shared.Hunter.Invasion.Regalia)
local PW = S.HunterLive.power
local X, H = PW.traits, PW.playHelpers
local player = rig.player
local V3, CF = env.roblox.Vector3, env.roblox.CFrame

print("1. the lists")
do
	local bad, words, names, n = {}, {}, {}, 0
	for _, f in Regalia.FROM do
		names[Regalia.GIFT[f.id].name] = true
		for _, class in Regalia.CLASSES do
			local id = Regalia.ARM[f.id][class]
			local t = Traits.of(id)
			n += 1
			if not t or t.regal ~= f.id or t.class ~= class or t.name ~= Regalia.GIFT[f.id].name then
				table.insert(bad, id .. " has another")
				continue
			end
			for k = 1, 3 do
				local w = Traits.words(t, k)
				if words[w] or #w > 190 or string.find(w, "%s", 1, true) then
					table.insert(bad, id .. ": " .. w)
				end
				words[w] = id
			end
			if not (t.v[1] < t.v[2] and t.v[2] < t.v[3]) then
				table.insert(bad, id .. ": its ranks")
			end
		end
	end
	local m = 0
	for _ in names do
		m += 1
	end
	check(#bad == 0 and n == 24 and m == 4, "four gifts, six weapons each, twenty-four ways with words of their own", table.concat(bad, "; "))
end

-- ── the fight ──
local function clock(n: number)
	for _ = 1, math.floor(n / 0.05 + 0.5) do
		env.tick(0.05)
	end
end
local function foe(d: number?, more: boolean?, x: number?): any
	local m = if more then rig.Npcs.spawnMonster(rig.o.rank, V3.new(3000 + (x or 5), 1, 3000 - (d or 6)), 1, "orc", true) else rig.dummy(rig.o.rank, d or 6)
	m.rank = rig.o.rank
	m.hum.MaxHealth, m.hum.Health = 1e9, 1e9
	m.def = table.clone(m.def)
	m.def.dmg = 0
	return m
end
-- (what the gift alone took from it: a class's own way may join in)
local took: any = setmetatable({}, { __mode = "k" })
do
	local hurt = H.hurt
	H.hurt = function(m: any, amount: number, ...: any): any
		if debug.info(2, "s"):find("Gifts", 1, true) then
			took[m] = (took[m] or 0) + amount
		end
		return hurt(m, amount, ...)
	end
end
local function lost(m: any): number
	return took[m] or 0
end
local function unit(): number
	return PW.unit(rig.life, "attack")
end
local function hum(): any
	return player.Character:FindFirstChildOfClass("Humanoid")
end
local function blow(m: any, o: any?)
	local q = { first = true, last = false, amount = 1000, light = true, fresh = 1, heavy = false }
	for k, v in o or {} do
		q[k] = v
	end
	X.landed(player, rig.life, m, q)
	clock(0.4)
end
local function move(m: any, o: any?)
	local q = { ab = { id = "test" .. math.random(1e6) }, pos = player.Character.HumanoidRootPart.Position, amount = 1000 }
	for k, v in o or {} do
		q[k] = v
	end
	X.moved(player, rig.life, m, q)
	clock(0.4)
end
local function heal(share: number?)
	local list = H.playersIn(player.Character.HumanoidRootPart.Position, 8)
	H.as(player, function()
		H.healPlayer(list[1], share or 0.01)
	end)
	clock(0.85)
end
local function near(a: number, b: number, by: number?): boolean
	return math.abs(a - b) <= (by or math.abs(b) * 0.05 + 1e-6)
end
local function saw(from: number, how: string): number
	local n = 0
	for i = from, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.fx == "gift" and e.how == how then
			n += 1
		end
	end
	return n
end
-- (stats: how much of their rank's stats they have. What wakes the next rank of a passive: Hunter/WeaponTraits)
local function dress(lord: string, class: string, stats: number?): (any, any, number)
	local id = Regalia.ARM[lord][class]
	local w = Weapons.byId[id]
	rig.dress({ class = class, rank = math.max(5, w.grade), kind = "typical", stats = stats or 0.75, weapon = Weapons.gearId(id, 2, false, nil) })
	-- (vitality isn't a number of its own in a fight: it is read from the life's Health, and from the points put
	-- into it. So a shield, whose first letter it is, gets there with points)
	rig.life.trained = rig.life.trained or {}
	rig.life.trained.vitality = if w.family == "shieldspear" then math.floor(560 * ((stats or 0.75) - 0.35)) else nil
	player.Character:PivotTo(CF.new(3000, 4, 3000))
	for _ = 1, 3 do
		env.tick(0.5)
	end
	X.clear(player)
	local t, v = X.of(player, rig.life)
	return w, t, v
end
local TRY: any = {}
local function try(lord: string, class: string, fn: (t: any, v: number, from: number) -> (any, string?))
	local w, t, v = dress(lord, class)
	if not t or t.regal ~= lord then
		check(false, w.id .. ": its gift is awake", t and t.id or "none")
		return
	end
	TRY[lord .. class] = true
	hum().Health = hum().MaxHealth * 0.5
	clock(0.3)
	local ok, good, what = pcall(fn, t, v, #env.serverLog.all + 1)
	check(ok and good, w.name .. ", " .. t.name .. ": " .. Traits.words(t, 1), if ok then what else good)
end

print("2. each of them")
local function fmt(...: number): string
	local out = {}
	for i, x in { ... } do
		out[i] = string.format("%.2f", x / unit())
	end
	return table.concat(out, ", ") .. " of a blow"
end
-- (Corrow) two of them swing it, the third rings it
for _, class in { "fighter", "mage", "assassin", "ranger" } do
	try("corrow", class, function(t, v, from)
		local m, b = foe(8), foe(9, true, 5)
		blow(m) -- (a plain blow of a string is not its end)
		blow(m, { last = true })
		move(m)
		local none = lost(m) + lost(b)
		blow(m, { last = true })
		local both = class ~= "assassin"
		return none == 0 and near(lost(m), unit() * v) and near(lost(b), if both then unit() * v else 0, 1) and saw(from, "toll") == 2 and saw(from, "ring") == 1, fmt(none, lost(m), lost(b), unit() * v)
	end)
end
try("corrow", "tanker", function(t, v, from)
	local m = foe(6)
	for _ = 1, 3 do
		blow(m, { last = true })
	end
	local b = player.Character:GetAttribute("Barrier") or 0
	return near(b, hum().MaxHealth * v, 2) and lost(m) == 0 and saw(from, "ring") == 1, string.format("%d of %d", b, hum().MaxHealth * v)
end)
try("corrow", "healer", function(t, v, from)
	local h = hum()
	heal()
	heal()
	local was = h.Health
	heal()
	return h.Health - was > h.MaxHealth * v * 0.9 and -- (the last of a heal is less while another is still at work)
			 saw(from, "toll") == 2 and saw(from, "ring") == 1, string.format("%.3f of %.3f", (h.Health - was) / h.MaxHealth, v)
end)
-- (Isaura) six of them, and it comes down
for _, class in { "fighter", "mage", "assassin", "ranger", "tanker", "healer" } do
	try("isaura", class, function(t, v, from)
		local far = class == "ranger"
		local m, b = foe(if far then 30 else 7), foe(if far then 31 else 8, true, 5)
		local h = hum()
		if class == "assassin" then
			X.dashed(player, rig.life)
		end
		local n = 0
		local was = h.Health
		repeat
			n += 1
			was = h.Health
			if class == "mage" then
				move(m)
			elseif class == "healer" and n % 2 == 0 then
				heal()
			elseif class == "tanker" and n % 2 == 0 then
				X.struck(player, rig.life, m, 10)
				clock(0.4)
			else
				blow(m)
			end
		until lost(m) > 0 or n >= 12
		local want = if class == "mage" or far then 3 elseif class == "assassin" then 3 else 6
		local share = if class == "healer" then t.hit else v
		local rest = if class == "mage" then lost(b) > 0 elseif class == "healer" then h.Health - was > h.MaxHealth * v * 0.8 else lost(b) == 0
		return n == want and near(lost(m), unit() * share) and rest and saw(from, "drop") == want - 1 and saw(from, "fall") == 1, string.format("after %d (%d): %s", n, want, fmt(lost(m), lost(b), unit() * share))
	end)
end
-- (Marrowen) sown, and a second later it is up; one at a time
for _, class in { "fighter", "mage", "assassin", "ranger", "tanker", "healer" } do
	try("marrowen", class, function(t, v, from)
		local m, b, far = foe(3), foe(4, true, 4), foe(3, true, -30)
		local h = hum()
		blow(m)
		local none = saw(from, "sow")
		local function sow()
			if class == "fighter" then
				blow(m, { last = true })
			elseif class == "mage" then
				move(m)
			elseif class == "assassin" then
				X.dashed(player, rig.life)
				clock(0.4)
			elseif class == "ranger" then
				blow(m, { crit = true })
			elseif class == "tanker" then
				X.struck(player, rig.life, m, 10)
				clock(0.4)
			else
				heal()
			end
		end
		sow()
		local early = lost(m)
		local was = h.Health
		sow() -- (too soon for another)
		clock(0.9)
		return none == 0 and early == 0 and near(lost(m), unit() * v) and near(lost(b), unit() * v) and lost(far) == 0 and saw(from, "sow") == 1 and (class ~= "healer" or h.Health > was), string.format("%d before, %s", none, fmt(early, lost(m), lost(b), unit() * v))
	end)
end
-- (Saverne) ten of them, and it is high tide for five seconds
for _, class in { "fighter", "mage", "assassin", "ranger", "tanker", "healer" } do
	try("saverne", class, function(t, v, from)
		local m, b = foe(6), foe(8, true, 6)
		local mana = H.mana(player)
		local h = hum()
		local function now(): any
			-- what the water is worth to them this moment
			if class == "fighter" then
				return X.moment(player, rig.life)
			elseif class == "assassin" then
				local s = X.swing(player, rig.life, { heavy = false, wind = 0.2 }) or {}
				return (s.edge or 0) + (if s.behind then 0 else -1)
			elseif class == "mage" then
				mana.cur = 0
				X.cast(player, rig.life, { id = "test", mana = 0, kind = "aoe" }, "Q", nil)
				local got = mana.cur / mana.max
				mana.cur = mana.max
				return got
			elseif class == "tanker" then
				local through = X.struck(player, rig.life, nil, 100)
				clock(0.2)
				return 1 - through / 100
			elseif class == "healer" then
				return (X.healMore(player, rig.life, { player = player, hum = h, root = player.Character.HumanoidRootPart })) - 1
			end
			local was, wasB = lost(m), lost(b)
			blow(m)
			return if near(lost(b) - wasB, lost(m) - was) then (lost(m) - was) / unit() else -9
		end
		for i = 1, if class == "tanker" or class == "ranger" then 8 else 9 do
			blow(m)
		end
		local before = now() -- (a Tanker's own hurt, and a Ranger's own blow, are the ninth)
		blow(m)
		local high = now()
		clock(3)
		local still = now()
		clock(2.5)
		local after = now()
		local plain = if class == "assassin" then before else 0
		return saw(from, "water") == 3 and saw(from, "tide") == 1 and near(before, plain, 0.005) and near(high - (if class == "assassin" then 0 else before), v, 0.012) and near(still, high, 0.012) and near(after, before, 0.005),
			string.format("before %.3f, high %.3f, still %.3f, after %.3f, wants %.3f (%d, %d)", before, high, still, after, v, saw(from, "water"), saw(from, "tide"))
	end)
end
do
	local left = {}
	for _, f in Regalia.FROM do
		for _, class in Regalia.CLASSES do
			if not TRY[f.id .. class] then
				table.insert(left, f.id .. " " .. class)
			end
		end
	end
	check(#left == 0, "that was all of them", table.concat(left, ", "))
end

print("3. how much it is")
do
	-- (ten seconds of a typical fight: five strings of four blows and four moves, about 26 blows' worth;
	-- a dash in between, every fifth a crit)
	local rows, over, dull, asleep = {}, {}, {}, {}
	for _, f in Regalia.FROM do
		for _, class in Regalia.CLASSES do
			for rank = 1, 3 do
				local t, v = nil, 0
				for _, stats in { 0.35, 0.5, 0.65, 0.8, 1 } do
					local _, t1, v1 = dress(f.id, class, stats)
					if t1 and v1 == t1.v[rank] then
						t, v = t1, v1
						break
					end
				end
				if not t then
					table.insert(asleep, string.format("%s %s %d", f.id, class, rank))
					continue
				end
				local d = if class == "ranger" then 26 elseif class == "mage" then 14 else 6
				local m = foe(d)
				local edge, secs = 0, 30
				for i = 1, secs * 2 do
					local s = X.swing(player, rig.life, { heavy = i % 4 == 0, wind = 0.2 }) or {}
					-- (from behind is worth three tenths more; an Assassin stands there half of the time anyway)
					edge += (X.moment(player, rig.life) + (s.edge or 0) + (if s.behind then 0.15 else 0)) * 1.05
					X.landed(player, rig.life, m, { first = true, last = i % 4 == 0, amount = 1000, light = true, fresh = 1, crit = i % 5 == 0 })
					if i % 5 == 0 then
						edge += X.moment(player, rig.life) * 1.25
						X.moved(player, rig.life, m, { ab = { id = "test" .. i }, pos = V3.new(3000, 4, 3000), amount = 1000 })
					end
					if i % 9 == 0 then
						X.dashed(player, rig.life)
					end
					if class == "tanker" and i % 3 == 0 then
						X.struck(player, rig.life, m, 10)
					end
					env.tick(0.5)
				end
				clock(1.2)
				local share = (lost(m) / unit() + edge) / (2.6 * secs)
				local name = f.id .. " " .. class
				rows[name] = rows[name] or {}
				table.insert(rows[name], string.format("%.0f%%", share * 100))
				if share > 0.2 then
					table.insert(over, string.format("%s %.0f%%", name, share * 100))
				end
				-- (those that strike at all are worth having)
				local strikes = class == "fighter" or class == "assassin" or class == "ranger" or (class == "mage" and f.id ~= "saverne")
				if strikes and share < 0.06 then
					table.insert(dull, string.format("%s %.0f%%", name, share * 100))
				end
			end
		end
	end
	for _, f in Regalia.FROM do
		local out = {}
		for _, class in Regalia.CLASSES do
			table.insert(out, class .. " " .. table.concat(rows[f.id .. " " .. class] or {}, " to "))
		end
		print("        " .. f.id .. ": " .. table.concat(out, ", "))
	end
	check(#asleep == 0, "each has its three ranks", table.concat(asleep, ", "))
	check(#over == 0, "none is worth more than a fifth of a Hunter's own blows, not even at its third rank", table.concat(over, ", "))
	check(#dull == 0, "and none that strikes is worth so little that nobody feels it", table.concat(dull, ", "))
	local _, t, _ = dress("corrow", "fighter", 1)
	local m = foe(6)
	for _ = 1, 200 do -- (as if somebody found a way to hit twenty times a second)
		X.landed(player, rig.life, m, { first = true, last = true, amount = 1000, light = true, fresh = 1 })
		clock(0.05)
	end
	local lid = Regalia.LID.most + Regalia.LID.second * 10.5
	check(t ~= nil and lost(m) / unit() <= lid + 0.05, string.format("the lid holds: %.1f blows in ten seconds, at most %.1f", lost(m) / unit(), lid))
end

print(if env.fails() == 0 then "\nregal_gifts_check: all passed" else "\nregal_gifts_check: " .. env.fails() .. " failed")
process.exit(if env.fails() == 0 then 0 else 1)
