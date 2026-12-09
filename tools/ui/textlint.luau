--[[
	THE TEXT LINT: odd text spacing on every screen, found automatically.

	Drives the game to every state tools/ui/states.luau knows (tools/ui/screens.luau, PC and
	phone), draws each with tools/gui_render (the real layout rules and fonts) and, after layout,
	checks every text that can be seen (GuiRender.textlint in tools/gui_render/render.js):

	  overflow   wider than its box (one line) or taller than it (wrapped), letters past the top
	             or bottom of its box, a word too long for its line, cut off by a parent that
	             clips (not by scrolling), or off the screen's edge (2 px of slack: the renderer's
	             Montserrat is a little wider than Roblox's Gotham)
	  truncated  TextTruncate cut it to "..."
	  overlap    two texts' letters on top of each other (not a shadow copy of the same words)
	  crowding   two texts' letters under 2 px apart, side by side or one over the other
	  lines      a wrapped text's own lines crossing by more than 1 px (LineHeight under 1, a big
	             rich-text run); LineHeight 1 leaves about 0.06 em between lines and isn't one
	  tiny       drawn under 11 px on a phone, 10 px on a PC (TextScaled's size, UIScale in)
	  letters    a word built a letter at a time (single-letter labels in a row) with uneven
	             room between the letters, letters on top of each other, or mixed sizes
	  hygiene    the words: a double space, a space at the start or end of a line that shows
	             (not one the alignment pushes out of sight, not the gap to the next label in a
	             row), a space before , . ! ? : ;, uneven room round a " · " (the house style is
	             the same each side, "  ·  " or " · ") or both widths in one text, a doubled
	             separator, one dangling at a wrapped line's end, markup shown as raw tags

		lune run tools/ui/textlint                          every state, PC and phone
		lune run tools/ui/textlint -- --states menu,hud     only these (prefixes work)
		lune run tools/ui/textlint -- --device phone        one device (pc | phone | wide | tablet)
		lune run tools/ui/textlint -- --reuse               lint the dumps already in --out
		lune run tools/ui/textlint -- --png                 keep a picture of every state too
		lune run tools/ui/textlint -- --out some/dir        where (default tools/ui/shots/textlint)
		lune run tools/ui/textlint -- --allow file.json     the allowlist (default
		                                                    tools/ui/textlint_allow.json)
		node tools/gui_render/textlint_selftest.js          the lint's own check (a made-up
		                                                    screen with one of each problem)

	Writes <out>/report.json (every issue, per state and device, allowed or not, with a guess at
	the source file) and <out>/report.md (counts per state and kind, the most visible findings,
	then every finding by source file). Prints the counts. Exits 1 while any issue is left that
	the allowlist doesn't excuse.

	The allowlist (tools/ui/textlint_allow.json) is for false positives only, each with its
	reason: { kind, sub?, path?, text?, other?, states?, device?, reason } where path, text and
	other are plain substrings of the issue's path, words and other text's path, and states are
	state-name prefixes.

	Needs node and Playwright's Chromium (see tools/gui_render/README.md). Fonts: offline, point
	fontconfig at local copies with UI_FONTCONFIG=/path/fonts.conf (as tools/ui/screens does).
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

-- ── command line ────────────────────────────────────────────────────────────
local args = {}
do
	local i = 1
	local list = process.args
	while i <= #list do
		local a = list[i]
		if string.sub(a, 1, 2) == "--" then
			local key = string.sub(a, 3)
			local value = list[i + 1]
			if value == nil or string.sub(value, 1, 2) == "--" then
				args[key] = true
			else
				args[key] = value
				i += 1
			end
		end
		i += 1
	end
end
local OUT = if type(args.out) == "string" then args.out else "tools/ui/shots/textlint"
local ALLOW = if type(args.allow) == "string" then args.allow else "tools/ui/textlint_allow.json"
local DEVICES = {}
for d in string.gmatch(if type(args.device) == "string" then args.device else "pc,phone", "[^,%s]+") do
	table.insert(DEVICES, d)
end
local STATES = if type(args.states) == "string" then args.states else nil
local KINDS = { "overflow", "truncated", "overlap", "crowding", "lines", "tiny", "letters", "hygiene" }

local function run(cmd: string, argv: { string }, env: any?): boolean
	local r = process.exec(cmd, argv, { stdio = "inherit", env = env })
	return r.ok
end

-- ── 1. the dumps (the real game driven to each state) ───────────────────────
local function dumpDir(device: string): string
	return OUT .. "/" .. device
end
if not args.reuse then
	for _, d in DEVICES do
		-- (a state left from an earlier run mustn't be linted as if it were this one's)
		if fs.isDir(dumpDir(d)) then
			for _, f in fs.readDir(dumpDir(d)) do
				if string.match(f, "%.json$") or string.match(f, "%.png$") then
					fs.removeFile(dumpDir(d) .. "/" .. f)
				end
			end
		end
		local argv = { "run", "tools/ui/screens", "--", "--device", d, "--out", OUT }
		if STATES then
			table.insert(argv, "--states")
			table.insert(argv, STATES)
		end
		print("$ lune " .. table.concat(argv, " "))
		run("lune", argv)
	end
end

-- ── 2. draw and lint them ───────────────────────────────────────────────────
local env = nil
if process.env.UI_FONTCONFIG then
	env = table.clone(process.env)
	env.FONTCONFIG_FILE = process.env.UI_FONTCONFIG
end
for _, d in DEVICES do
	if not fs.isDir(dumpDir(d)) then
		print("no dumps for " .. d .. " in " .. dumpDir(d))
		continue
	end
	local argv = { "tools/gui_render/shoot.js", "--dump", dumpDir(d), "--textlint", dumpDir(d) .. "/textlint.json", "--bg", "dark", "--scale", "1" }
	if not args.png then
		table.insert(argv, "--no-png")
	end
	if STATES then
		table.insert(argv, "--states")
		table.insert(argv, STATES)
	end
	print("$ node " .. table.concat(argv, " "))
	if not run("node", argv, env) then
		print("drawing the " .. d .. " dumps failed")
		process.exit(2)
	end
end

-- ── 3. the allowlist ────────────────────────────────────────────────────────
local allow = {}
if fs.isFile(ALLOW) then
	local doc = serde.decode("json", fs.readFile(ALLOW))
	for i, a in doc.allow or {} do
		assert(type(a.reason) == "string" and #a.reason > 0, string.format("%s: entry %d has no reason", ALLOW, i))
		assert(type(a.kind) == "string", string.format("%s: entry %d has no kind", ALLOW, i))
		a.used = 0
		table.insert(allow, a)
	end
end
local function has(hay: string?, needle: string?): boolean
	return needle == nil or (hay ~= nil and string.find(hay, needle, 1, true) ~= nil)
end
local function allowedBy(issue: any, device: string, state: string): any
	for _, a in allow do
		if a.kind ~= "*" and a.kind ~= issue.kind then
			continue
		end
		if not (has(issue.sub, a.sub) and has(issue.path, a.path) and has(issue.text, a.text)) then
			continue
		end
		if a.other and not (issue.other and has(issue.other.path, a.other)) then
			continue
		end
		if a.device and a.device ~= device then
			continue
		end
		if a.states then
			local ok = false
			for _, s in a.states do
				if string.sub(state, 1, #s) == s then
					ok = true
				end
			end
			if not ok then
				continue
			end
		end
		return a
	end
	return nil
end

-- ── 4. where each one probably comes from ───────────────────────────────────
-- every Luau file under src/, read once; a finding's words (the longest fixed run of them) or,
-- failing that, the most specific instance name on its path, is looked up in them
local sources: { { path: string, text: string } } = {}
local function walk(dir: string)
	for _, name in fs.readDir(dir) do
		local p = dir .. "/" .. name
		if fs.isDir(p) then
			walk(p)
		elseif string.match(name, "%.luau$") then
			table.insert(sources, { path = p, text = fs.readFile(p) })
		end
	end
end
walk("src")
local GENERIC = {
	PlayerGui = true, TextLabel = true, TextButton = true, TextBox = true, Frame = true, ScrollingFrame = true,
	ImageLabel = true, ImageButton = true, ViewportFrame = true, CanvasGroup = true, Body = true, Words = true,
	Column = true, Head = true, Title = true, Name = true, Desc = true, Row = true, Label = true, Text = true,
	Value = true, Sub = true, Line = true, Icon = true, Glyph = true, Main = true, Inner = true, Card = true,
	Holder = true, List = true, Content = true, Panel = true, Box = true, Top = true, Left = true, Right = true,
	UiShotOverlay = true, Count = true, Note = true, Tabs = true, Options = true, Grid = true,
}
local guessCache = {}
local function filesWith(needle: string, under: string?): { string }
	local out = {}
	for _, s in sources do
		if (under == nil or string.sub(s.path, 1, #under) == under) and string.find(s.text, needle, 1, true) then
			table.insert(out, s.path)
		end
	end
	return out
end
-- the words: the code that wrote them, by their longest fixed run (no digits, markup or tokens)
local function byWords(issue: any): string?
	local words = if issue.kind == "letters" then "" else (issue.detail and (issue.detail.full or issue.detail.words)) or issue.text
	local best = ""
	for chunk in string.gmatch(words, "[^%d\n<>{}%%]+") do
		chunk = string.gsub(string.gsub(chunk, "^[%s%p]+", ""), "[%s]+$", "")
		if #chunk > #best then
			best = chunk
		end
	end
	if #best >= 6 then
		local hits = filesWith(best)
		if #hits >= 1 and #hits <= 2 then
			return hits[1]
		end
	end
	return nil
end
-- the UI code that built it, by the most specific instance name on its path the client names
local function byName(issue: any): (string?, string?)
	local parts = string.split(issue.path, ".")
	for i = #parts, 2, -1 do
		local seg = string.gsub(parts[i], "#%d+$", "")
		if GENERIC[seg] then
			continue
		end
		local probes = { '"' .. seg .. '"' }
		local prefix = string.match(seg, "^(%a+_)")
		if prefix then
			table.insert(probes, '"' .. prefix .. '"')
		end
		for _, probe in probes do
			local hits = filesWith(probe, "src/client")
			if #hits >= 1 and #hits <= 3 then
				return hits[1], seg
			end
		end
	end
	return nil, nil
end
-- a spacing problem in the words themselves is the words' (often content); anything about the
-- layout is the screen's
local function guessSource(issue: any): (string, string)
	local key = issue.kind .. "|" .. issue.path .. "|" .. issue.text
	if guessCache[key] then
		return guessCache[key][1], guessCache[key][2]
	end
	local file, why = nil, ""
	if issue.kind == "hygiene" then
		file = byWords(issue)
		why = "its words"
	end
	if not file then
		local seg
		file, seg = byName(issue)
		why = if seg then "the name " .. seg else ""
	end
	if not file then
		file = byWords(issue)
		why = "its words"
	end
	guessCache[key] = { file or "", if file then why else "" }
	return guessCache[key][1], guessCache[key][2]
end
-- the same element on another screen, in another row or for another item is the same finding:
-- indexes (#3) and per-item names (Act_bl_gym, Stat_luck) fold away
local function shape(path: string): string
	local out = {}
	for _, seg in string.split(path, ".") do
		seg = string.gsub(seg, "#%d+$", "#")
		seg = string.gsub(seg, "^(%a+)_.+$", "%1_*")
		table.insert(out, seg)
	end
	return table.concat(out, ".")
end

-- ── 5. gather ────────────────────────────────────────────────────────────────
local counts = {} -- [device][state][kind] = n (not allowed)
local stateOrder = {}
local seenState = {}
local all = {}
local unique = {} -- key -> { issue, states = {}, devices = {}, n }
local uniqueList = {}
local left, excused = 0, 0
for _, d in DEVICES do
	local file = dumpDir(d) .. "/textlint.json"
	if not fs.isFile(file) then
		continue
	end
	local doc = serde.decode("json", fs.readFile(file))
	counts[d] = {}
	for _, r in doc.results do
		if not seenState[r.state] then
			seenState[r.state] = true
			table.insert(stateOrder, r.state)
		end
		local c = {}
		counts[d][r.state] = c
		for _, issue in r.issues do
			local a = allowedBy(issue, d, r.state)
			issue.device = d
			issue.state = r.state
			issue.source, issue.sourceWhy = guessSource(issue)
			if a then
				a.used += 1
				issue.allowed = a.reason
				excused += 1
			else
				left += 1
				c[issue.kind] = (c[issue.kind] or 0) + 1
				-- one finding, however many states and devices show it
				local sub = if issue.kind == "tiny" or issue.kind == "overlap" or issue.kind == "lines" or issue.kind == "crowding" then string.gsub(issue.sub, "[%d%.]+", "") else issue.sub
				local key = table.concat({ issue.kind, sub, shape(issue.path), if issue.other then shape(issue.other.path) else "" }, "|")
				local u = unique[key]
				if not u then
					u = { issue = issue, states = {}, devices = {}, n = 0, paths = {}, texts = {} }
					unique[key] = u
					table.insert(uniqueList, u)
				end
				u.n += 1
				local words = (issue.detail and issue.detail.full) or issue.text
				if #u.texts < 4 and not table.find(u.texts, words) then
					table.insert(u.texts, words)
				end
				if not table.find(u.states, r.state) then
					table.insert(u.states, r.state)
				end
				if not table.find(u.devices, d) then
					table.insert(u.devices, d)
				end
				u.paths[issue.path] = true
			end
			table.insert(all, issue)
		end
	end
end

-- how visible a finding is: what it does to the words, how big they are, how many screens show it
local WEIGHT = { overlap = 10, letters = 9, overflow = 7, crowding = 6, truncated = 5, lines = 3, tiny = 4, hygiene = 2 }
local function score(u): number
	local i = u.issue
	local w = WEIGHT[i.kind] or 1
	if i.kind == "overflow" and i.detail.where == "spilling" then
		w = 5 -- (past its box, but nothing cuts it)
	end
	if i.kind == "hygiene" and (string.find(i.sub, "raw", 1, true) or string.find(i.sub, "punctuation", 1, true)) then
		w = 4
	end
	local size = math.clamp((i.size or 12) / 13, 0.7, 2.5)
	local spread = 1 + math.log(#u.states, 2) * 0.6 + (#u.devices - 1) * 0.5
	return w * size * spread
end
table.sort(uniqueList, function(a, b)
	local sa, sb = score(a), score(b)
	if sa ~= sb then
		return sa > sb
	end
	return a.issue.path < b.issue.path
end)

-- ── 6. say it ───────────────────────────────────────────────────────────────
local function short(path: string): string
	local s = string.gsub(path, "^PlayerGui%.", "")
	return s
end
local function oneLine(s: string, n: number): string
	s = string.gsub(s, "\n", " / ")
	if #s > n then
		s = string.sub(s, 1, n - 3) .. "..."
	end
	return s
end
local function describe(i: any): string
	local d = i.detail or {}
	local bits = {}
	if i.kind == "overflow" then
		if d.over then
			table.insert(bits, string.format("%s px over", tostring(d.over)))
		end
		if d.lostX and d.lostX > 0 then
			table.insert(bits, string.format("%s px cut across", tostring(d.lostX)))
		end
		if d.lostY and d.lostY > 0 then
			table.insert(bits, string.format("%s px cut down", tostring(d.lostY)))
		end
		if d.above and d.above > 0 then
			table.insert(bits, string.format("%s px above", tostring(d.above)))
		end
		if d.below and d.below > 0 then
			table.insert(bits, string.format("%s px below", tostring(d.below)))
		end
		if d.where then
			table.insert(bits, d.where)
		end
		if d.by and d.by ~= "" then
			table.insert(bits, "by " .. short(d.by))
		end
	elseif i.kind == "truncated" then
		table.insert(bits, string.format('shows "%s" of "%s"', oneLine(d.shown or "", 60), oneLine(d.full or "", 90)))
	elseif i.kind == "crowding" or i.kind == "lines" then
		table.insert(bits, string.format("gap %s px", tostring(d.gap)))
		if d.lineHeight then
			table.insert(bits, "LineHeight " .. tostring(d.lineHeight))
		end
	elseif i.kind == "letters" then
		if d.gaps then
			local g = {}
			for _, v in d.gaps do
				table.insert(g, tostring(v))
			end
			table.insert(bits, "gaps " .. table.concat(g, " "))
		end
		if d.sizes then
			local g = {}
			for _, v in d.sizes do
				table.insert(g, tostring(v))
			end
			table.insert(bits, "sizes " .. table.concat(g, " "))
		end
	elseif i.kind == "hygiene" then
		table.insert(bits, string.format("%q", oneLine(d.words or i.text, 90)))
	end
	if i.other then
		table.insert(bits, string.format('with "%s" (%s)', oneLine(i.other.text, 40), short(i.other.path)))
	end
	return table.concat(bits, "; ")
end

local function placesOf(u): string
	local n = 0
	for _ in u.paths do
		n += 1
	end
	if n <= 1 then
		return ""
	end
	local ex = {}
	for i = 2, #u.texts do
		table.insert(ex, '"' .. oneLine(u.texts[i], 40) .. '"')
	end
	return string.format(" In %d places%s.", n, if #ex > 0 then " (also " .. table.concat(ex, ", ") .. ")" else "")
end

-- the counts, printed
local function cell(n: number?): string
	return if n and n > 0 then tostring(n) else "."
end
print("")
print(string.format("TEXT LINT: %d issue%s left, %d allowed (%s)", left, if left == 1 then "" else "s", excused, ALLOW))
local header = string.format("  %-28s", "state")
for _, k in KINDS do
	header ..= string.format(" %10s", k)
end
print(header .. "   (" .. table.concat(DEVICES, "/") .. ")")
local totals = {}
for _, st in stateOrder do
	local row = string.format("  %-28s", string.sub(st, 1, 28))
	local any = false
	for _, k in KINDS do
		local parts = {}
		for _, d in DEVICES do
			local n = counts[d] and counts[d][st] and counts[d][st][k] or 0
			totals[d .. k] = (totals[d .. k] or 0) + n
			if n > 0 then
				any = true
			end
			table.insert(parts, cell(n))
		end
		row ..= string.format(" %10s", table.concat(parts, "/"))
	end
	if any then
		print(row)
	end
end
local trow = string.format("  %-28s", "TOTAL")
for _, k in KINDS do
	local parts = {}
	for _, d in DEVICES do
		table.insert(parts, tostring(totals[d .. k] or 0))
	end
	trow ..= string.format(" %10s", table.concat(parts, "/"))
end
print(trow)
print(string.format("  %d distinct findings (the same one on many screens counts once)", #uniqueList))
for _, a in allow do
	if a.used == 0 then
		print(string.format("  (allowlist entry for %s %s matched nothing: %s)", a.kind, a.path or a.text or "", a.reason))
	end
end

-- report.json
fs.writeDir(OUT)
local unique2 = {}
for _, u in uniqueList do
	local places = 0
	for _ in u.paths do
		places += 1
	end
	table.insert(unique2, { kind = u.issue.kind, sub = u.issue.sub, path = u.issue.path, text = u.issue.text, other = u.issue.other, size = u.issue.size, detail = u.issue.detail, source = u.issue.source, sourceWhy = u.issue.sourceWhy, states = u.states, devices = u.devices, count = u.n, places = places, examples = u.texts, score = math.floor(score(u) * 10 + 0.5) / 10 })
end
local countsOut = {}
for _, d in DEVICES do
	countsOut[d] = counts[d] or {}
end
fs.writeFile(OUT .. "/report.json", serde.encode("json", { format = "textlint-report/1", devices = DEVICES, kinds = KINDS, left = left, allowed = excused, counts = countsOut, findings = unique2, issues = all }, true))

-- report.md
local md = {}
local function add(s: string)
	table.insert(md, s)
end
local function esc(s: string): string
	s = string.gsub(s, "|", "\\|")
	return s
end
add("# Text lint")
add("")
add(string.format("%d issues left on %d states (%s), %d allowed by `%s`; %d distinct findings. Made by `lune run tools/ui/textlint`.", left, #stateOrder, table.concat(DEVICES, " and "), excused, ALLOW, #uniqueList))
add("")
add("Kinds: overflow (text past or cut by its box), truncated (\"...\"), overlap (two texts' letters cross), crowding (two texts' letters under 2 px apart), lines (a wrapped text's own lines touch), tiny (under 11 px on a phone, 10 px on a PC), letters (a letter-at-a-time word with uneven room or mixed sizes), hygiene (double spaces, edge spaces, a space before punctuation, stray separators, raw markup).")
add("")
add("## Counts per state (" .. table.concat(DEVICES, " / ") .. ")")
add("")
local h1, h2 = "| state |", "| --- |"
for _, k in KINDS do
	h1 ..= " " .. k .. " |"
	h2 ..= " --- |"
end
add(h1)
add(h2)
for _, st in stateOrder do
	local row = "| " .. st .. " |"
	local any = false
	for _, k in KINDS do
		local parts = {}
		for _, d in DEVICES do
			local n = counts[d] and counts[d][st] and counts[d][st][k] or 0
			if n > 0 then
				any = true
			end
			table.insert(parts, cell(n))
		end
		row ..= " " .. table.concat(parts, " / ") .. " |"
	end
	if any then
		add(row)
	end
end
local tr = "| **total** |"
for _, k in KINDS do
	local parts = {}
	for _, d in DEVICES do
		table.insert(parts, tostring(totals[d .. k] or 0))
	end
	tr ..= " " .. table.concat(parts, " / ") .. " |"
end
add(tr)
add("")
add("## The most visible findings")
add("")
add("Ranked by what the issue does to the words (overlap and letter-by-letter words first, then text cut off, crowding, \"...\", spacing in the words), how big the text is, and how many screens show it.")
add("")
for i = 1, math.min(25, #uniqueList) do
	local u = uniqueList[i]
	local x = u.issue
	add(string.format("%d. **%s%s** `%s` \"%s\" (%s px). %s.%s On %s: %s%s. Likely `%s`%s.", i, x.kind, if x.sub ~= "" then " (" .. x.sub .. ")" else "", esc(short(x.path)), esc(oneLine(x.text, 70)), tostring(x.size), esc(describe(x)), esc(placesOf(u)), table.concat(u.devices, "+"), table.concat(u.states, ", ", 1, math.min(#u.states, 6)), if #u.states > 6 then string.format(" and %d more", #u.states - 6) else "", if x.source ~= "" then x.source else "?", if x.sourceWhy ~= "" then " (by " .. x.sourceWhy .. ")" else ""))
end
add("")
add("## Every finding, by likely source file")
add("")
local byFile, fileOrder = {}, {}
for _, u in uniqueList do
	local f = if u.issue.source ~= "" then u.issue.source else "(unknown)"
	if not byFile[f] then
		byFile[f] = {}
		table.insert(fileOrder, f)
	end
	table.insert(byFile[f], u)
end
table.sort(fileOrder, function(a, b)
	if #byFile[a] ~= #byFile[b] then
		return #byFile[a] > #byFile[b]
	end
	return a < b
end)
for _, f in fileOrder do
	add(string.format("### %s (%d)", f, #byFile[f]))
	add("")
	add("| kind | text | path | what | where |")
	add("| --- | --- | --- | --- | --- |")
	for _, u in byFile[f] do
		local x = u.issue
		add(string.format("| %s%s | %s | `%s` | %s%s | %s: %s%s |", x.kind, if x.sub ~= "" then " (" .. esc(x.sub) .. ")" else "", esc(oneLine(x.text, 60)), esc(short(x.path)), esc(describe(x)), esc(placesOf(u)), table.concat(u.devices, "+"), table.concat(u.states, ", ", 1, math.min(#u.states, 4)), if #u.states > 4 then string.format(" +%d", #u.states - 4) else ""))
	end
	add("")
end
if excused > 0 then
	add("## Allowed")
	add("")
	for _, a in allow do
		add(string.format("- %s `%s` %s: %d matched. %s", a.kind, a.path or "", a.text or "", a.used, a.reason))
	end
	add("")
end
fs.writeFile(OUT .. "/report.md", table.concat(md, "\n"))
print(string.format("  -> %s/report.md, %s/report.json", OUT, OUT))
process.exit(if left > 0 then 1 else 0)
