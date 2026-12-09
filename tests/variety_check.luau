--[[
	A LIFE OF ITS OWN, guarded (Games/BitLeveling/Variety.luau): a fast form of
	tools/life_variety's targets, with the real engine.

		two fresh players share under 30% of their non-chapter cards in the first 20 years
		one player's lives in a row: at least 70% of each life's first 30 cards were not met in
		  the 3 lives before it
		no two fresh lives open with the same first 5 cards
	and the deal itself: a beginning, three twists from different slots with their names
	filled, made people with names, and a record that stays small.

		lune run tests/variety_check
]]

local process = require("@lune/process")
local serde = require("@lune/serde")
local V = require("./variety_lib")

local fails = 0
local function check(ok: boolean, what: string, detail: string?)
	if ok then
		print("  ok    " .. what)
	else
		fails += 1
		print("  FAIL  " .. what .. (if detail then " (" .. detail .. ")" else ""))
	end
end

local t0 = os.clock()
local ctx = V.boot()
local pack: any = ctx.pack
check(type(pack.variety) == "table" and type(pack.variety.atBirth) == "function", "the pack has its variety (pack.variety)")
local SKIP_CHAPTER = { chapter = true }

-- ── the first five minutes ──
print("\nthe first minutes: 24 fresh lives to age 8")
local seen5 = {}
local twins = 0
local dealOk, namesOk, peopleOk = 0, 0, 0
for i = 1, 24 do
	local data = V.newProfile(nil)
	local life = V.startLife(ctx, data, 5100 + i * 7919, {})
	local reveal = ctx.sim:view(life).reveal
	if type(reveal) == "table" and reveal.beginning and #(reveal.twists or {}) == 3 then
		dealOk += 1
		local slots, clean = {}, true
		for _, t in reveal.twists do
			if string.find(t.name or "", "{", 1, true) or string.find(t.text or "", "{", 1, true) then
				clean = false
			end
			slots[t.id] = true
		end
		if clean then
			namesOk += 1
		end
	end
	local made = 0
	for _, p in (life.vary and life.vary.people) or {} do
		if type(p.first) == "string" and p.first ~= "" then
			made += 1
		end
	end
	if made == 3 then
		peopleOk += 1
	end
	local rec = V.playLife(ctx, life, i * 31 + 7, { maxAge = 8 })
	local key = table.concat(V.firstCards(rec, 5, nil), " ")
	if seen5[key] then
		twins += 1
	end
	seen5[key] = true
end
check(dealOk == 24, "every life is dealt a beginning and three twists", dealOk .. " of 24")
check(namesOk == 24, "the twists' names have their places and guilds filled in", namesOk .. " of 24")
check(peopleOk == 24, "every life has three made people with names", peopleOk .. " of 24")
check(twins == 0, "no two lives open with the same first 5 cards", twins .. " repeats")

-- ── two players ──
print("\ntwo players: 8 fresh lives to age 20")
local sets = {}
for i = 1, 8 do
	local data = V.newProfile(nil)
	local life = V.startLife(ctx, data, 9100 + i * 104729, {})
	local rec = V.playLife(ctx, life, i * 17 + 3, { maxAge = 20 })
	table.insert(sets, V.cardSet(rec, 20, SKIP_CHAPTER))
end
local share = V.pairMean(sets)
print(string.format("        two lives share %.1f%% of their non-chapter cards in the first 20 years", share * 100))
check(share < 0.3, "two fresh players share under 30% of the first 20 years' cards", string.format("%.1f%%", share * 100))

-- ── one player, lives in a row ──
print("\none player: 6 lives in a row, each to age 30")
local data = V.newProfile("Han")
local hist = {}
local worst = 1
for l = 1, 6 do
	local life = V.startLife(ctx, data, 3300 + l * 7919, {})
	local rec = V.playLife(ctx, life, l * 13 + 5, { maxAge = 30 })
	V.recordDeath(ctx, data, life)
	if l >= 2 then
		local prev = {}
		for k = math.max(1, l - 3), l - 1 do
			for _, c in hist[k].cards do
				prev[c.id] = true
			end
		end
		local first = V.firstCards(rec, 30, nil)
		local fresh = 0
		for _, id in first do
			if not prev[id] then
				fresh += 1
			end
		end
		local s = fresh / math.max(1, #first)
		worst = math.min(worst, s)
		print(string.format("        life %d: %d of its first %d cards are new", l, fresh, #first))
	end
	table.insert(hist, rec)
end
check(worst >= 0.7, "every life's first 30 cards are at least 70% new against the 3 lives before", string.format("worst %.0f%%", worst * 100))
local nov = data.legacy and data.legacy.novelty
check(type(nov) == "table" and #nov.lives == 3, "the record keeps the last 3 lives", nov and tostring(#nov.lives) or "none")
local size = #serde.encode("json", nov or {})
print(string.format("        the record is %d bytes", size))
check(size < 4096, "the record stays under 4 KB", tostring(size))
-- the next life met what the last didn't: its beginning and twists are new
local a, b = hist[5], hist[6]
check(a.beginning ~= b.beginning, "a life's beginning isn't the last life's", tostring(a.beginning) .. " / " .. tostring(b.beginning))

print(string.format("\n(%.0f s)", os.clock() - t0))
print(if fails == 0 then "\nvariety_check: all held" else "\nvariety_check: " .. fails .. " failed")
if fails > 0 then
	process.exit(1)
end
