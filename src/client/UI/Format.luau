--[[
	Text helpers: number formatting, RichText escaping and stat-change chips.
]]

local Theme = require(script.Parent.Theme)
local C = Theme.colors

local Format = {}

-- A LIFE'S WORDS, as a player reads them: the mark "(non-canon)" stays in the texts (and in the tests), and is not
-- drawn on a card, a result, the log or a page. Where somebody looks a thing up on purpose it stays: the Archive
-- (Format.exact), a Monarch's class pages, the stamp of an ending
function Format.story(s: string?): string
	if s == nil then
		return ""
	end
	if not string.find(s, "(non-canon)", 1, true) then
		return s
	end
	s = string.gsub(s, "^%s*%(non%-canon%) *", "")
	s = string.gsub(s, "\n%(non%-canon%) *", "\n")
	s = string.gsub(s, " *%(non%-canon%)", "")
	return s
end

-- RichText's own signs, and nothing else touched
function Format.exact(s: string?): string
	if s == nil then
		return ""
	end
	s = string.gsub(s, "&", "&amp;")
	s = string.gsub(s, "<", "&lt;")
	s = string.gsub(s, ">", "&gt;")
	return s
end

function Format.escape(s: string?): string
	return Format.exact(Format.story(s))
end

function Format.number(n: number): string
	local negative = n < 0
	local s = tostring(math.floor(math.abs(n)))
	local out = string.reverse((string.gsub(string.reverse(s), "(%d%d%d)", "%1,")))
	if string.sub(out, 1, 1) == "," then
		out = string.sub(out, 2)
	end
	return (if negative then "-" else "") .. out
end

-- money in words, the same as the server says it (Engine/Money): "12 million won", and past a
-- thousand million, "1.25 billion won". money(n, info) takes the pack's own unit; moneyShort
-- is a tight tag for a button ("12M", "1.25B").
local okMoney, Money = pcall(function()
	return require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Engine"):WaitForChild("Money")) :: any
end)
function Format.money(n: number?, info: any?): string
	local unit = (info and info.meta and info.meta.currency) or "million won"
	local v = tonumber(n) or 0
	if okMoney and Money and string.match(unit, "^million%s") then
		return Money.say(v, unit)
	end
	-- (another game's money, not counted in millions: the number with its commas)
	return Format.number(v) .. " " .. unit
end
-- the amount and its unit apart, for a big number over a small caption: (1250) -> "1.25",
-- "billion won"; (12) -> "12", "million won"; another game's unit: "1,200", "crowns"
function Format.moneyParts(n: number?, info: any?): (string, string)
	local unit = (info and info.meta and info.meta.currency) or "million won"
	n = tonumber(n) or 0
	if okMoney and Money and string.match(unit, "^million%s") and math.abs(n :: number) >= 1000 then
		local said = Money.say(n, unit)
		local amount, rest = string.match(said, "^(%S+)%s+(.+)$")
		if amount and rest then
			return amount, rest
		end
	end
	return Format.number(n :: number), unit
end
function Format.moneyShort(n: number?): string
	if okMoney and Money then
		return Money.short(tonumber(n) or 0)
	end
	return Format.number(tonumber(n) or 0)
end

function Format.signed(n: number): string
	return (if n > 0 then "+" else "") .. Format.number(n)
end

function Format.hex(c: Color3): string
	return "#" .. c:ToHex()
end

function Format.color(text: string, c: Color3): string
	return '<font color="' .. Format.hex(c) .. '">' .. text .. "</font>"
end

-- ── chips: what a choice, a tile or a row says it gives ─────────────────────
-- The server sends each as { key, min, max } with the numbers THIS life would really be
-- given (or { text, tone } for things that aren't numbers), and these say it the same way
-- everywhere.

-- how much: "+2", "-4", "+2~4", "-1~3", "+0~1" (it may give nothing), "-2~+3" (either way)
-- (whole numbers: a perk's tenth on top made "+1.100000000000014" of it)
local function whole(n: number): number
	return if n > 0 and n < 0.5 then 1 elseif n < 0 and n > -0.5 then -1 else math.round(n)
end
function Format.stake(min: number, max: number): string
	min, max = whole(min), whole(max)
	if min == max then
		return if min > 0 then "+" .. min elseif min < 0 then "-" .. -min else ""
	elseif min >= 0 then
		return "+" .. min .. "~" .. max
	elseif max <= 0 then
		-- (math.abs: minus nothing is "-0", and "-0~151" was written "--0~151")
		return "-" .. math.abs(max) .. "~" .. math.abs(min)
	end
	return "-" .. -min .. "~+" .. max
end

local STAKE_NAMES = { sanity = "SAN", bond = "BOND", die = "DEATH", injury = "INJURY", gear = "+ITEM", loseGear = "-ITEM" }
function Format.stakeName(info, key: string): string
	if key == "money" then
		return (info and info.meta and info.meta.currency) or "Ahn"
	end
	local def = info and info.stats and info.stats.defs and info.stats.defs[key]
	return (def and def.short) or STAKE_NAMES[key] or string.upper(string.sub(key, 1, 4))
end

-- one chip: its words and its tone ("good", "bad", "mixed", "strange", "money", "plain")
function Format.stakeChip(info, s): (string, string)
	if s.text then
		return s.text, if s.tone == "good" or s.tone == "bad" or s.tone == "strange" then s.tone else "plain"
	end
	local name = Format.stakeName(info, s.key)
	local lo, hi = s.min or 0, s.max or 0
	if s.capped then
		-- it would rise, and it is already at the top
		return name .. " MAX", "plain"
	elseif s.key == "die" or s.key == "injury" or s.key == "loseGear" then
		return name, "bad"
	elseif s.key == "gear" then
		return name, "good"
	elseif lo == 0 and hi == 0 then
		return name, "plain"
	end
	local tone = if lo >= 0 then (if s.key == "money" then "money" else "good") elseif hi <= 0 then "bad" else "mixed"
	-- (one sure amount of money: said in words, billions past a thousand million)
	if s.key == "money" and lo == hi then
		return (if lo > 0 then "+" else "") .. Format.money(lo, info), tone
	end
	return Format.stake(lo, hi) .. " " .. name, tone
end

-- the pack's stats first (info.stats.order), then Sanity, bonds and money
local TAIL = { "sanity", "bond", "money" }
local function orderFor(info): { string }
	local out = {}
	for _, key in (info and info.stats and info.stats.order) or { "fortitude", "prudence", "temperance", "justice" } do
		table.insert(out, key)
	end
	for _, key in TAIL do
		if not (key == "sanity" and info and info.noSanity) then -- (no Sanity meter: never a Sanity chip)
			table.insert(out, key)
		end
	end
	return out
end

-- deltas: { fortitude = 3, money = -20, ... } -> RichText chips
function Format.deltas(deltas, info): string
	if not deltas then
		return ""
	end
	local parts = {}
	for _, key in orderFor(info) do
		local d = deltas[key]
		if d and d ~= 0 then
			local label
			if key == "money" then
				label = info.meta.currency
			elseif key == "sanity" then
				label = "Sanity"
			elseif key == "bond" then
				label = "Bond"
			else
				local def = info.stats.defs[key]
				label = if def then def.short else key
			end
			local color
			if key == "money" then
				color = if d > 0 then C.money else C.bad
			else
				color = if d > 0 then C.good else C.bad
			end
			local words = if key == "money" then (if d > 0 then "+" else "") .. Format.money(d, info) else Format.signed(d) .. " " .. label
			table.insert(parts, Format.color(words, color))
		end
	end
	return table.concat(parts, "   ")
end

return Format
