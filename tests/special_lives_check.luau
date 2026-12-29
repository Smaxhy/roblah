--[[
	HOW OFTEN A CARD IS ANOTHER KIND OF CARD (Games/BitLeveling/Matters.luau; `special` on an event).
		lune run tests/special_lives_check [lives] [seed]
	  1. every card named in Matters is a card of the game, and only one kind; every pattern finds some;
	  2. the ones that must be special are: the orb, waking up, a rank going up, the first Gate, the
	     promise and the long night, somebody close gone, how a main story ends, every rare card;
	  3. lived headless (tests/variety_lib, as a player would): about one card in twelve (never more
	     than one in eight, never fewer than one in eighteen), every life meets a few, most lives meet
	     one before they are fifteen, and no kind is most of them.
	(two seconds or so a life: sixteen by default, ask for a few hundred to be surer)
]]
local process = require("@lune/process")
local V = require("./variety_lib")
local N = tonumber(process.args[1]) or 16
local SEED = tonumber(process.args[2]) or 5
local ctx = V.boot()
local fails = 0
local function check(ok: any, what: string)
	if not ok then
		fails += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what)
end

-- ── 1. the list and the cards ──
local Matters = require("./loader").require(ctx.root.Games.BitLeveling.Matters)
local lost, twice = {}, {}
for kind, list in Matters.list do
	for _, want in list do
		local n = 0
		for _, e in ctx.pack.events do
			if e.id == want or (string.sub(want, 1, 1) == "^" and string.find(e.id, want)) then
				n += 1
			end
		end
		if n == 0 then
			table.insert(lost, kind .. " " .. want)
		end
	end
end
for _, e in ctx.pack.events do
	local kinds = 0
	for _, list in Matters.list do
		for _, want in list do
			if e.id == want or (string.sub(want, 1, 1) == "^" and string.find(e.id, want)) then
				kinds += 1
				break
			end
		end
	end
	if kinds > 1 then
		table.insert(twice, e.id)
	end
end
check(#lost == 0, "every card in Matters is in the game" .. (if #lost > 0 then ": not " .. table.concat(lost, ", ") else ""))
check(#twice == 0, "no card is two kinds" .. (if #twice > 0 then ": " .. table.concat(twice, ", ") else ""))

-- ── 2. the ones that must be ──
local MUST = {
	rank = { "aw_rankday_E", "aw_rankday_S", "aw_wake_C", "aw_reawaken_A", "aw_reassess_B", "bl_trial_1" },
	crown = { "bl_crown_gate", "sg_mon_rakan_04" },
	turn = { "hc_01_raid", "llt_50_hunt", "ls_cost_two" },
	story = { "ls_promise_1", "ls_night_c_photo", "ls_last", "ms_bus_7" },
	loss = { "ws_fam_mourn", "ws_fam_mourn_3", "ls_cost_mentor", "lsk_gone" },
	family = { "fam_new_sibling", "ws_fam_trapped" },
	wonder = { "aw_leveler" },
}
local wrong = {}
for kind, ids in MUST do
	for _, id in ids do
		local e = ctx.sim.eventsById[id]
		if not e or e.special ~= kind then
			table.insert(wrong, id .. " is " .. tostring(e and e.special) .. ", not " .. kind)
		end
	end
end
for _, e in ctx.pack.events do
	if e.rare and e.special == nil then
		table.insert(wrong, e.id .. " is rare and not special")
	end
end
check(#wrong == 0, "the great moments are special" .. (if #wrong > 0 then ": " .. table.concat(wrong, "; ") else ""))

-- ── 3. lived ──
local total, special, by, few, early, most = 0, 0, {}, 0, 0, 0
for i = 1, N do
	local life = V.startLife(ctx, V.newProfile("Yoon"), SEED * 1000 + i * 37, {})
	local rec = V.playLife(ctx, life, SEED * 70 + i, { maxAge = 90, people = true })
	local n, young = 0, false
	for _, c in rec.cards do
		local e = ctx.sim.eventsById[c.id]
		total += 1
		if e and e.special then
			n += 1
			special += 1
			by[e.special] = (by[e.special] or 0) + 1
			young = young or c.age < 15
		end
	end
	most = math.max(most, n)
	few += if n < 3 and life.age > 40 then 1 else 0
	early += if young then 1 else 0
end
local words = {}
for _, kind in { "story", "turn", "family", "loss", "wonder", "rank", "crown" } do
	table.insert(words, string.format("%s %.1f", kind, (by[kind] or 0) / N))
end
local one = total / math.max(1, special)
print(string.format("        %d lives, %.0f cards a life, %.1f special (one in %.1f), most in one life %d; a life: %s", N, total / N, special / N, one, most, table.concat(words, ", ")))
check(one >= 8 and one <= 18, string.format("about one card in twelve is special (one in %.1f)", one))
check(few == 0, "every long life meets at least three (" .. few .. " didn't)")
check(early >= N * 0.8, string.format("most lives meet one before fifteen (%d of %d)", early, N))
for kind, n in by do
	check(n <= special * 0.6, string.format("%s isn't most of them (%d of %d)", kind, n, special))
end
print(if fails == 0 then "special_lives_check: what matters looks like it, and not too often" else "special_lives_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
