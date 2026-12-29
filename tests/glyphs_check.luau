--[[
	GLYPHS A ROBLOX FONT MAY NOT DRAW. Roblox's UI fonts (Gotham, Oswald, Merriweather) fall back
	to its Noto set for what they lack; a symbol none of them has draws as a box. Icons are drawn
	from frames (UI/Emblem), and text keeps to letters, Latin-1, common punctuation, arrows, the
	shapes every East Asian font carries (● ○ ◆ ◇ ■ □ ▲ ▼ ▶ ◀ ★ ♥), Latin with marks and Hangul. This scans the
	client's and the server's code (not comments) for anything else: emoji, private-use glyphs,
	dingbats (✓ ✦ ✔ ✗ ❤...), and other symbols no fallback may cover (♛ ☰ ▦ ▴ ▾ ⚔).
		lune run tests/glyphs_check
]]

local fs = require("@lune/fs")
local process = require("@lune/process")

local ALLOWED = {} -- single code points that are fine above U+00FF
for _, c in { 0x2013, 0x2014, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2026, 0x2039, 0x203A, 0x2190, 0x2191, 0x2192, 0x2193, 0x2248, 0x2500, 0x25A0, 0x25A1, 0x25B2, 0x25B6, 0x25BC, 0x25C0, 0x25C6, 0x25C7, 0x25CB, 0x25CF, 0x2605, 0x2665 } do
	ALLOWED[c] = true
end
local function bad(c: number): boolean
	if c <= 0xFF then
		return false
	end
	if ALLOWED[c] then
		return false
	end
	if (c >= 0x0100 and c <= 0x02FF) or (c >= 0x1E00 and c <= 0x1EFF) then
		return false -- Latin with marks (family names from abroad: Noto Sans has them all)
	end
	if c >= 0xAC00 and c <= 0xD7A3 then
		return false -- Hangul syllables (Seoul's signs)
	end
	if c >= 0x3130 and c <= 0x318F then
		return false -- Hangul jamo
	end
	return true
end

local fails = 0
local seen = 0
local function scan(dir: string)
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then
			scan(path)
		elseif string.sub(name, -5) == ".luau" then
			seen += 1
			local n = 0
			for line in string.gmatch(fs.readFile(path) .. "\n", "([^\n]*)\n") do
				n += 1
				local code = line
				local cut = string.find(code, "--", 1, true)
				if cut then
					code = string.sub(code, 1, cut - 1)
				end
				local ok, err = pcall(function()
					for _, c in utf8.codes(code) do
						if bad(c) then
							fails += 1
							print(string.format("  FAIL  %s:%d has U+%04X (%s), which a Roblox font may draw as a box", path, n, c, utf8.char(c)))
						end
					end
				end)
				if not ok then
					fails += 1
					print(string.format("  FAIL  %s:%d isn't valid UTF-8 (%s)", path, n, tostring(err)))
				end
			end
		end
	end
end
-- (the shared game text is checked too: cards, toasts and the news are drawn by the same fonts;
-- the old City pack's folders are not BitLeveling's)
scan("src/client")
scan("src/server")
scan("src/shared/Hunter")
scan("src/shared/Engine")
scan("src/shared/Games/BitLeveling")
print(string.format("glyphs_check: %d files, %d failed", seen, fails))
if fails > 0 then
	process.exit(1)
end
