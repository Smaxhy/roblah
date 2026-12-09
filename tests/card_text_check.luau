--[[
	HOW MUCH A CARD SAYS (BitLeveling: every event card in the pack, Events/*.luau, the houses,
	the chapters, the sagas, the incidents). The screens are for a young audience: a card's first
	sentence says what is happening (the card's "more" opens the rest), and the whole card stays
	short.
		lune run tests/card_text_check [--list]
	  1. card text: fails over 360 characters, warns over 300
	  2. choice labels: fail over 48 characters, warn over 40; a card's choices read differently
	  3. the allowlist: a card that has to be longer is named here with its reason, and every
	     name on it is a card that exists and is still long
	Prints the median and the counts, so a change that makes cards longer shows up. --list
	prints every card over 300.
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local Loader = require("./loader")

process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local pack = Loader.pack(root)

local TEXT_FAIL, TEXT_WARN = 360, 300
local LABEL_FAIL, LABEL_WARN = 48, 40
local LIST = table.find(process.args, "--list") ~= nil

-- cards allowed past TEXT_FAIL (or a label past LABEL_FAIL): id = "why it can't be shorter"
local ALLOW: { [string]: string } = {}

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
local function warn(msg: string)
	print("  warn  " .. msg)
end
local function len(s: string): number
	return utf8.len(s) or #s
end
local function some(list: { string }, n: number?): string
	local out = {}
	for i = 1, math.min(#list, n or 8) do
		table.insert(out, list[i])
	end
	return table.concat(out, "; ") .. (if #list > (n or 8) then string.format(" (+%d more)", #list - (n or 8)) else "")
end

local lens, long, warned, labelLong, labelWarned, sameLabels, used = {}, {}, {}, {}, {}, {}, {}
local cards, labels = 0, 0
for _, ev in pack.events do
	if type(ev.text) == "string" then
		cards += 1
		local n = len(ev.text)
		table.insert(lens, n)
		if n > TEXT_FAIL then
			if ALLOW[ev.id] then
				used[ev.id] = true
			else
				table.insert(long, string.format("%s (%d)", ev.id, n))
			end
		elseif n > TEXT_WARN then
			table.insert(warned, { id = ev.id, n = n })
		end
	end
	local seen = {}
	for _, c in ev.choices or {} do
		if type(c.label) == "string" then
			labels += 1
			local n = len(c.label)
			if n > LABEL_FAIL then
				if ALLOW[ev.id] then
					used[ev.id] = true
				else
					table.insert(labelLong, string.format("%s: %s (%d)", ev.id, c.label, n))
				end
			elseif n > LABEL_WARN then
				table.insert(labelWarned, string.format("%s: %s (%d)", ev.id, c.label, n))
			end
			-- two choices can share words only when one of them has its own condition (the
			-- same choice, shown one way or the other)
			local plain = c.requires == nil and c.when == nil
			if plain and seen[c.label] then
				table.insert(sameLabels, ev.id .. ": " .. c.label)
			end
			if plain then
				seen[c.label] = true
			end
		end
	end
end
table.sort(lens)
local median = if #lens % 2 == 1 then lens[(#lens + 1) // 2] else (lens[#lens // 2] + lens[#lens // 2 + 1]) / 2
local over300 = 0
for _, n in lens do
	if n > TEXT_WARN then
		over300 += 1
	end
end

print("1. card text")
print(string.format("        %d cards: median %s characters, longest %d, %d over %d", cards, tostring(median), lens[#lens] or 0, over300, TEXT_WARN))
check(#long == 0, string.format("no card over %d characters (or allowlisted with a reason)", TEXT_FAIL), some(long))
if #warned > 0 then
	table.sort(warned, function(a, b)
		return a.n > b.n
	end)
	warn(string.format("%d cards over %d characters (the longest: %s)", #warned, TEXT_WARN, (function()
		local t = {}
		for i = 1, math.min(5, #warned) do
			table.insert(t, warned[i].id .. " " .. warned[i].n)
		end
		return table.concat(t, ", ")
	end)()))
	if LIST then
		for _, w in warned do
			print(string.format("        %4d  %s", w.n, w.id))
		end
	end
end

print("2. choice labels")
check(#labelLong == 0, string.format("%d labels, none over %d characters", labels, LABEL_FAIL), some(labelLong))
if #labelWarned > 0 then
	warn(string.format("%d labels over %d characters: %s", #labelWarned, LABEL_WARN, some(labelWarned, 5)))
end
check(#sameLabels == 0, "a card's choices read differently", some(sameLabels))

print("3. the allowlist")
local badAllow = {}
for id, why in ALLOW do
	if type(why) ~= "string" or #why < 12 then
		table.insert(badAllow, id .. ": no reason given")
	elseif not used[id] then
		table.insert(badAllow, id .. ": not long any more (take it off)")
	end
end
check(#badAllow == 0, "every allowlisted card has a reason and still needs it", some(badAllow))

if failures > 0 then
	print(string.format("\n%d check(s) failed.", failures))
	process.exit(1)
end
print("\nall card text checks passed")
