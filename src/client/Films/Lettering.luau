--!native
--!optimize 2
--[[
	WHAT IS WRITTEN IN A FILM (client/Films): THE SYSTEM's own interface. No window, no box: capitals that come one by one,
	a thin line over and one under them, a dark breath behind. The fight writes in the same hand (client/Beneath/Panel).
	Only sums here: Kit:panel puts it on the screen, tools/films/previewkit into the offline pictures.

		Lettering.at(block, w, h) -> { texts = { { text, x, y, size, color, edge } }, rules = { { x, y, w, h, color, clear } },
		                               strip = { x, y, w, h, color, clear }? }         places are middles, in pixels
	A block: { lines = { { text, from, kind = "head"|"line"|"stat", rot?, value? } }, t, leaves?, x?, y?, look?, rot?, plain? }
		t, from, leaves   seconds: now, when that line begins, when all of it goes
		x, y              the middle of it, as a share of the screen (0.5, 0.24)        rot   0..1 letters that are wrong
		look = "heir"     how it is written once it answers to somebody ("old": the game's own pages)                  plain  no lines, no strip (a list of numbers)
		whole = true      it is all there at once, no letter after another
		side = "left"     its lines begin at x instead of standing round it
]]
local L: any = {}
local max, min, clamp, floor, sin = math.max, math.min, math.clamp, math.floor, math.sin
local rgb = Color3.fromRGB
L.LETTER, L.WRONG, L.GOES, L.OPENS = 0.028, 0.05, 0.25, 0.18
L.LOOK = {
	own = { ink = rgb(232, 238, 255), wrong = "a884ff", rule = rgb(206, 220, 250), edge = rgb(8, 8, 16) },
	-- (how the game itself writes: what a Hunter has known all along, before it goes)
	old = { ink = rgb(222, 228, 240), wrong = "8ea6dc", rule = rgb(150, 166, 200), edge = rgb(10, 12, 20), font = "plain" },
	heir = { ink = rgb(240, 232, 255), wrong = "d6deff", rule = rgb(150, 118, 255), edge = rgb(12, 6, 22) },
}
local SIZE = { head = { 0.075, 22, 54 }, line = { 0.042, 15, 30 }, stat = { 0.034, 13, 22 } }
local ODD = { "X", "7", "/", "\\", "|", "-", "+", "&lt;", "&gt;", "#" }
local SAFE = { ["<"] = "&lt;", [">"] = "&gt;", ["&"] = "&amp;" }
L.WIDE = 0.64 -- (how wide a letter is, in its own height: an estimate, a little too much)

local function some(i: number, j: number): number
	local s = sin(i * 12.9898 + j * 78.233) * 43758.5453
	return s - floor(s)
end
-- the letters at second t of a line; gone: 0..1 how far it has vanished (from both ends to the middle)
function L.spell(text: string, t: number, gone: number, rot: number, wrong: string, seed: number): string
	local out, n, tick = {}, #text, floor(t * 20) + seed
	local hide = gone * n / 2
	local state: string? = nil
	local function to(s: string?)
		if s ~= state then
			if state then
				table.insert(out, "</font>")
			end
			if s then
				table.insert(out, if s == "gone" then '<font transparency="1">' else '<font color="#' .. wrong .. '">')
			end
			state = s
		end
	end
	for i = 1, n do
		local c = string.sub(text, i, i)
		local age = t - (i - 1) * L.LETTER
		local s: string? = nil
		if age < 0 or (gone > 0 and (i <= hide or i > n - hide)) then
			s = "gone"
		elseif c ~= " " and (gone > 0 or age < L.WRONG or some(i, tick + 0.37) < rot) then
			s = "odd"
		end
		to(if c == " " and s == nil then state else s)
		table.insert(out, if s == "odd" then ODD[floor(some(i, tick) * #ODD) + 1] else SAFE[c] or c)
	end
	to(nil)
	return table.concat(out)
end

function L.at(b: any, w: number, h: number): any
	local look = L.LOOK[b.look or "own"]
	local u = min(h, w * 0.5625)
	local out: any = { texts = {}, rules = {} }
	local gone = if b.leaves then clamp((b.t - b.leaves) / L.GOES, 0, 1) else 0
	if gone >= 1 then
		return out
	end
	-- how large, and how tall all of it is
	local wide, tall, rows = 0, 0, {}
	for i, q in b.lines do
		local z = SIZE[q.kind or "line"]
		local size = clamp(u * z[1], z[2], z[3])
		size = floor(min(size, w * 0.86 / max(1, #q.text * L.WIDE)))
		if i > 1 then
			tall += size * 0.5
		end
		rows[i] = { size = size, y = tall + size / 2 }
		tall += size
		wide = max(wide, #q.text * L.WIDE * size)
	end
	local cx, cy = (b.x or 0.5) * w, (b.y or 0.24) * h
	local began = 1e9
	for i, q in b.lines do
		began = min(began, q.from or 0)
		local age = b.t - (q.from or 0)
		if age > 0 then
			table.insert(out.texts, {
				text = L.spell(q.text, if b.whole then 99 + b.t else age, gone, max(b.rot or 0, q.rot or 0), look.wrong, i * 7), x = floor(cx), y = floor(cy - tall / 2 + rows[i].y), size = rows[i].size,
				color = look.ink, edge = look.edge, side = b.side, font = look.font,
			})
		end
	end
	if not b.plain and b.t > began then
		local open = 1 - (1 - clamp((b.t - began) / L.OPENS, 0, 1)) ^ 2
		local thick = if h >= 900 then 2 else 1
		local long = floor((wide + 0.06 * u) * open * (1 - gone))
		local gap = floor(tall / 2 + 0.028 * u + 4)
		for _, s in { -1, 1 } do
			table.insert(out.rules, { x = floor(cx), y = floor(cy + s * gap), w = long, h = thick, color = look.rule, clear = 0.35 })
			for _, e in { -1, 1 } do
				table.insert(out.rules, { x = floor(cx + e * long / 2), y = floor(cy + s * (gap - 3)), w = thick, h = 7, color = look.rule, clear = 0.35 })
			end
		end
		out.strip = { x = floor(cx), y = floor(cy), w = floor(wide * 1.5 + 40), h = gap * 2 + 14, color = look.edge, clear = 0.45 + 0.55 * max(gone, 1 - open) }
	end
	return out
end
return L
