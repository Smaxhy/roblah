--[[
	THE NEWS'S WORDS FOR A GATE (BitLeveling: Games/BitLeveling/NewsLines.luau, read by
	Engine/HunterWorld's HW.headline).
		lune run tests/news_check [lives, default 16]
	  1. the lines: every way a Gate can end has a pool of headlines (at least 5), every line
	     uses only words the news can fill and keys it knows, a line that counts the lost is
	     never for a Gate that lost nobody, and the words stay Roblox-safe (no "dead", no gore)
	  2. one Gate of each kind reads right: a line fits it (a Gate that hurt nobody never says
	     anyone was lost; a High-Danger line only in a High-Danger world), the tone matches the
	     outcome, and the dungeon's name still follows ("Inside: ...")
	  3. lives: headless lives read news that varies (many lines, from every pool), never the
	     same line twice in a row, and the same seed reads the same news (the picks come from the
	     life's own news stream, never its dice); the live server's call (no life) is the same
	     for the same Gate
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local Loader = require("./loader")

process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Engine = Loader.require(root.Engine)
local pack = Loader.pack(root)
local HW = Loader.require(root.Engine.HunterWorld)
local sim = Engine.new(pack)
local LIVES = tonumber(process.args[1]) or 16

local failures = 0
local function check(ok: any, msg: string, detail: string?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
		if detail and detail ~= "" then
			print("        " .. detail)
		end
	end
end

local cfg = HW.config(pack)
local news = cfg.news

-- 1. the lines
print("1. the lines")
local OUTCOMES = { "cleared", "s_cleared", "break_contained", "break_unseen", "break_spread", "zone_lost", "red_lost", "red_survivors", "double_lost", "double_survivors" }
local TOKENS = { rank = 1, aRank = 1, ARank = 1, where = 1, place = 1, city = 1, country = 1, assoc = 1, Assoc = 1, guild = 1, Guild = 1, monster = 1, Monster = 1, env = 1, people = 1, hunters = 1, lost = 1 }
local KEYS = {
	c = { none = 1, some = 1 }, hl = { none = 1, some = 1 }, r = { low = 1, mid = 1, high = 1 }, u = { [true] = 1, [false] = 1 },
	m = { crisis = 1, normal = 1 }, e = { first = 1, settled = 1, story = 1, after = 1 },
	k = { korea = 1, japan = 1, usa = 1, china = 1, india = 1, uk = 1, france = 1, germany = 1, russia = 1, brazil = 1, canada = 1, home = 1 }, g = { [true] = 1 },
	t = { calm = 1, loud = 1, official = 1, proud = 1, worried = 1 },
}
local UNSAFE = { "dead", "death", "died", "kill", "blood", "corpse", "massacre", "gore", "slaughter" }
check(type(news) == "table" and type(news.headlines) == "table", "the pack has the news's lines (Spec.hunterWorld.news)")
local short, badLines, counts = {}, {}, {}
local function audit(where: string, line: any)
	local text = line[1]
	if type(text) ~= "string" or text == "" then
		table.insert(badLines, where .. ": no text")
		return
	end
	for tok in string.gmatch(text, "{(%w+)}") do
		if not TOKENS[tok] then
			table.insert(badLines, where .. ": unknown word {" .. tok .. "}")
		end
	end
	for k, v in line do
		if type(k) == "string" and not (KEYS[k] and KEYS[k][v]) then
			table.insert(badLines, where .. ": key " .. k .. " = " .. tostring(v))
		end
	end
	if string.find(text, "{people}", 1, true) and line.c == "none" then
		table.insert(badLines, where .. ": counts the lost on a Gate that lost nobody")
	end
	local low = string.lower(text)
	for _, w in UNSAFE do
		if string.find(low, "%f[%a]" .. w) then
			table.insert(badLines, where .. ": '" .. w .. "'")
		end
	end
end
for _, o in OUTCOMES do
	local pool = news.headlines[o] or {}
	counts[o] = #pool
	if #pool < 5 then
		table.insert(short, o .. " " .. #pool)
	end
	for i, line in pool do
		audit(o .. "[" .. i .. "]", line)
	end
	if not (news.groups and news.blurbs[news.groups[o] or ""]) then
		table.insert(badLines, o .. ": no blurbs for its group")
	end
end
local blurbN = 0
for g, pool in news.blurbs do
	for i, line in pool do
		blurbN += 1
		audit("blurb " .. g .. "[" .. i .. "]", line)
	end
end
local parts = {}
for _, o in OUTCOMES do
	table.insert(parts, o .. " " .. counts[o])
end
check(#short == 0, "every way a Gate ends has a pool of headlines: " .. table.concat(parts, ", ") .. string.format("; %d blurbs", blurbN), table.concat(short, ", "))
check(#badLines == 0, "every line fills from the Gate, uses keys the news knows, and stays Roblox-safe", table.concat(badLines, "; "))

-- 2. one Gate of each kind
print("2. one Gate of each kind")
local CORE = { "strength", "agility", "intelligence", "willpower", "charisma" }
local function hunter(seed: number, mode: string, district: string?): any
	local life = sim:newLife({ seed = seed, difficulty = "normal" })
	life.age = 26
	life.year = 3
	if district then
		life.district = district
	end
	life.form = "hunter_c"
	life.flags.awakened = true
	life.flags.licensed = true
	life.pending = nil
	life.queue = {}
	life.scheduled = {}
	for _, key in CORE do
		life.stats[key] = math.floor(sim:statCap(life, key) * 0.6)
	end
	life.money = 5000
	local gw = HW.state(life)
	gw.mode = mode
	gw.class = "fighter"
	return life
end
local TONE = { cleared = "plain", break_contained = "danger", break_spread = "danger", zone_lost = "danger", red_lost = "strange", red_survivors = "strange", double_lost = "strange", double_survivors = "strange" }
local wrong = {}
local life = hunter(41000, "normal")
local _, mode = HW.modeOf(sim, life)
for i = 1, 60 do
	local inc = HW.spawn(life, { cfg = cfg, mode = mode, year = 3 + (i % 12), district = sim:districtDef(life), districtId = life.district, rank = 1 + (i % 5) })
	inc.outcome = ({ "cleared", "break_contained", "break_spread", "red_lost", "red_survivors", "double_lost", "double_survivors", "cleared" })[(i % 8) + 1]
	inc.casualties = if i % 2 == 0 then 0 else 7
	inc.hunterLosses = if string.find(inc.outcome, "red_") or string.find(inc.outcome, "double_") then 4 else 0
	inc.guild = "the Test Guild"
	local text, tone = HW.headline(inc, cfg, nil, life)
	if tone ~= TONE[inc.outcome] then
		table.insert(wrong, inc.outcome .. " tone " .. tostring(tone))
	end
	if string.find(text, "{", 1, true) then
		table.insert(wrong, "unfilled: " .. text)
	end
	if inc.casualties == 0 and string.find(text, "%d+ people lost") then
		table.insert(wrong, "lost nobody, but: " .. text)
	end
	if string.find(text, "High%-Danger") then
		table.insert(wrong, "a High-Danger line in a Normal world: " .. text)
	end
	if inc.dungeon and inc.outcome ~= "break_contained" and inc.outcome ~= "break_spread" then
		local name = cfg.dungeons.title(inc.dungeon)
		if name and not string.find(text, "Inside: " .. name, 1, true) then
			table.insert(wrong, "no dungeon name: " .. text)
		end
	end
end
check(#wrong == 0, "60 Gates of every outcome: each headline fits its Gate, its tone, and names what was inside", table.concat(wrong, "; "))

-- 3. lives
print("3. lives")
local districts = { "seoul_mapo", "busan", nil }
local function run(seed: number, m: string, district: string?): { string }
	local l = hunter(seed, m, district)
	l.year = 2
	for _ = 1, 12 do
		l.pending = nil
		l.queue = {}
		HW.year(sim, l, sim.newReport())
		l.year += 1
	end
	local out = {}
	for _, nw in l.gw.news do
		if nw.tag ~= "canon" and nw.tag ~= nil then
			table.insert(out, nw.text)
		end
	end
	return out
end
-- the lives read a copy of the lines marked with where each came from ([pool:n], <group:n>),
-- so a headline is matched to its line exactly
local marked = { headlines = {}, groups = news.groups, blurbs = {}, blurbChance = news.blurbChance }
for o, pool in news.headlines do
	marked.headlines[o] = {}
	for n, line in pool do
		local copy = table.clone(line)
		copy[1] = "[" .. o .. ":" .. n .. "]" .. line[1]
		table.insert(marked.headlines[o], copy)
	end
end
for g, pool in news.blurbs do
	marked.blurbs[g] = {}
	for n, line in pool do
		local copy = table.clone(line)
		copy[1] = "<" .. g .. ":" .. n .. ">" .. line[1]
		table.insert(marked.blurbs[g], copy)
	end
end
cfg.news = marked
local items, templates, tmplCount, blurbsSeen, nondet, twice, twiceBlurb = 0, {}, 0, {}, {}, {}, {}
local outcomesSeen = {}
for i = 1, LIVES do
	local m = if i % 3 == 0 then "crisis" else "normal"
	local d = districts[(i % 3) + 1]
	local a = run(7000 + i, m, d)
	local b = run(7000 + i, m, d)
	local same = #a == #b
	for j = 1, #a do
		same = same and a[j] == b[j]
	end
	if not same then
		table.insert(nondet, tostring(7000 + i))
	end
	local prev, prevBlurb = nil, nil
	for _, text in a do
		local id = string.match(text, "^%[([%w_]+:%d+)%]")
		if id then
			items += 1
			if not templates[id] then
				templates[id] = true
				tmplCount += 1
			end
			outcomesSeen[string.match(id, "^([%w_]+):")] = true
			if prev == id then
				table.insert(twice, text)
			end
			prev = id
			local b = string.match(text, "<([%w_]+:%d+)>")
			if b then
				blurbsSeen[b] = true
				if prevBlurb == b then
					table.insert(twiceBlurb, text)
				end
				prevBlurb = b
			end
		end
	end
end
cfg.news = news
local blurbKinds = 0
for _ in blurbsSeen do
	blurbKinds += 1
end
local seen = {}
for _, o in { "cleared", "break_contained", "break_spread" } do
	if not outcomesSeen[o] then
		table.insert(seen, o)
	end
end
check(items > 50 and tmplCount >= 30, string.format("%d lives read %d headlines written from %d different lines", LIVES, items, tmplCount))
check(#seen == 0, "the lives read clears and breaks", table.concat(seen, ", "))
check(blurbKinds >= 12, string.format("and %d different blurbs after them", blurbKinds))
check(#twice == 0 and #twiceBlurb == 0, "never the same headline or blurb twice in a row", table.concat(twice, " | ") .. table.concat(twiceBlurb, " | "))
check(#nondet == 0, "the same seed reads the same news", table.concat(nondet, ", "))
-- the live server's call: no life, the Gate seeds it
local inc = HW.spawn(life, { cfg = cfg, mode = mode, year = 6, district = sim:districtDef(life), districtId = life.district, rank = 3 })
inc.outcome = "break_contained"
inc.casualties = 3
local t1 = HW.headline(inc, cfg)
local t2 = HW.headline(inc, cfg)
check(t1 == t2 and not string.find(t1, "{", 1, true), "the live server's headline is the same for the same Gate: " .. t1)

if failures > 0 then
	print(string.format("\n%d check(s) failed.", failures))
	process.exit(1)
end
print("\nall news checks passed")
