--[[
	WHAT A GATE GAVE, in words (BitLeveling, pure). The numbers are the server's own count
	(server/HunterLive/ClearHaul): haul = { money, crystals, xpFrom, xpTo, items = { gearId },
	list = { { id?, kind, name, rank?, n } } }. Everything that shows them reads them from here, so
	the plain card (when a picture can't be drawn) says the same as the drawn one.

		Gains.total(haul) -> { money, crystals, items }
		Gains.key(haul) -> string          the same key: nothing came in between
		Gains.empty(haul) -> boolean       nothing to carry out (going in is worth a few XP all the same)
		Gains.nothing(haul) -> string      and that, in one line
		Gains.lines(haul, money, levelOf?) -> { string }    one fact a line
]]
local Gains = {}

function Gains.total(haul: any): any
	local h = haul or {}
	return { money = tonumber(h.money) or 0, crystals = tonumber(h.crystals) or 0, items = #(h.items or {}) }
end
function Gains.xp(haul: any): number
	local h = haul or {}
	return math.max(0, (tonumber(h.xpTo) or 0) - (tonumber(h.xpFrom) or 0))
end
function Gains.key(haul: any): string
	local t, things = Gains.total(haul), 0
	for _, x in (haul and haul.list) or {} do
		things += tonumber(x.n) or 1
	end
	return string.format("%d|%d|%d|%d|%d", t.money, t.crystals, t.items, things, Gains.xp(haul))
end
function Gains.empty(haul: any): boolean
	local t = Gains.total(haul)
	return t.money == 0 and t.crystals <= 0 and t.items == 0 and #((haul and haul.list) or {}) == 0
end
function Gains.nothing(haul: any): string
	local xp = Gains.xp(haul)
	return if xp > 0 then string.format("Nothing to carry out of this one. +%d XP.", xp) else "Nothing from this one."
end
function Gains.lines(haul: any, money: (number) -> string, levelOf: ((number) -> number)?): { string }
	local out: { string } = {}
	local t = Gains.total(haul)
	if t.money ~= 0 then
		table.insert(out, "Money: " .. (if t.money > 0 then "+" else "") .. money(t.money))
	end
	if t.crystals > 0 then
		table.insert(out, string.format("Crystals: +%d", t.crystals))
	end
	local listed = haul and haul.list or {}
	for _, x in listed do
		table.insert(out, tostring(x.name) .. (if (tonumber(x.n) or 1) > 1 then " x" .. x.n else ""))
	end
	if #listed == 0 and t.items > 0 then
		table.insert(out, string.format("%d item%s", t.items, if t.items == 1 then "" else "s"))
	end
	local xp = Gains.xp(haul)
	if xp > 0 then
		local line = string.format("XP: +%d", xp)
		if levelOf then
			local ok, a, b = pcall(function()
				return levelOf(haul.xpFrom or 0), levelOf(haul.xpTo or 0)
			end)
			if ok and a and b then
				line ..= if b > a then string.format(" (Hunter Level %d to %d)", a, b) else string.format(" (Hunter Level %d)", b)
			end
		end
		table.insert(out, line)
	end
	return out
end

return Gains
