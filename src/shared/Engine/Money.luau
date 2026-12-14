--!strict
--[[
	MONEY IN WORDS: the one way every screen and every message says an amount of money, on the
	client and the server. A pack's money is counted in its own unit (pack.meta.currency:
	BitLeveling's "million won"), and an amount past a thousand of millions is said in billions,
	past a thousand billions in trillions:
		Money.say(12)          "12 million won"
		Money.say(1250)        "1.25 billion won"
		Money.say(48000)       "48 billion won"
		Money.say(2400000)     "2.4 trillion won"
		Money.say(-1500)       "-1.5 billion won"
		Money.say(40, "crowns")   "40 crowns"   (a unit that isn't "million ...": as it is)
		Money.short(1250)      "1.25B"   (a tight label: M, B, T)
		Money.num(1250)        "1.25 billion"   (the amount without the unit's last word)
	Whole millions below a thousand are said exactly as before ("12 million won").
]]

local Money = {}

-- the unit everything is counted in when nobody says otherwise (Spec.luau meta.currency)
Money.unit = "million won"

-- 1.25, 12.5, 125: two figures after the point under ten, one under a hundred, none above
local function trim(x: number): string
	local a = math.abs(x)
	local s
	if a < 10 then
		s = string.format("%.2f", x)
	elseif a < 100 then
		s = string.format("%.1f", x)
	else
		s = string.format("%d", math.floor(x + (if x < 0 then -0.5 else 0.5)))
	end
	if string.find(s, ".", 1, true) then
		s = string.gsub(s, "0+$", "")
		s = string.gsub(s, "%.$", "")
	end
	return s
end

-- 12,345
local function commas(n: number): string
	local s = tostring(math.floor(math.abs(n) + 0.5))
	local out = string.reverse((string.gsub(string.reverse(s), "(%d%d%d)", "%1,")))
	if string.sub(out, 1, 1) == "," then
		out = string.sub(out, 2)
	end
	return (if n < 0 then "-" else "") .. out
end
Money.commas = commas

-- "1.25 billion" (the amount, in millions, said as millions, billions or trillions)
function Money.num(n: number): string
	n = tonumber(n) or 0
	local a = math.abs(n)
	if a >= 1e6 then
		return trim(n / 1e6) .. " trillion"
	elseif a >= 1e3 then
		return trim(n / 1e3) .. " billion"
	end
	return (if n == math.floor(n) then tostring(math.floor(n)) else trim(n)) .. " million"
end

function Money.say(n: number, currency: string?): string
	n = tonumber(n) or 0
	local unit = currency or Money.unit
	local rest = string.match(unit, "^million%s+(.+)$")
	if not rest then
		-- (a money that isn't counted in millions: the amount and its unit, as they are)
		return (if math.abs(n) >= 10000 then commas(n) else tostring(math.floor(n + 0.5))) .. " " .. unit
	end
	return Money.num(n) .. " " .. rest
end

-- a tight label: "12M", "1.25B", "2.4T"
function Money.short(n: number): string
	n = tonumber(n) or 0
	local a = math.abs(n)
	if a >= 1e6 then
		return trim(n / 1e6) .. "T"
	elseif a >= 1e3 then
		return trim(n / 1e3) .. "B"
	end
	return tostring(math.floor(n + (if n < 0 then -0.5 else 0.5))) .. "M"
end

return Money
