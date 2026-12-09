--[[
	UI ART (client/UI/Art.luau, Hunter/UiArt, tools/ui/art): picture pieces on the drawn screens.
		lune run tests/ui_art_check
		lune run tests/ui_art_check -- --dump out.json   also writes a board (gui-snapshot/1): the
		    prompt drawn as it is today next to the same prompt wearing the sample sheet's pieces,
		    for tools/gui_render:  node tools/gui_render/shoot.js --dump out.json --png out.png --no-topbar
	  - the list: tools/ui/art/manifest.json and Hunter/UiArt.luau name the same pieces with the
	    same ids, files, sizes, nine-slice centres, uses, tints and fallbacks; every PNG is there
	    at its size; every nine-slice centre lies inside its picture; fallbacks end
	  - the sheet splitter (tools/ui/art/uiart.py) cuts tests/fixtures/ui_art/sample_sheet.png
	    (made by `uiart.py sample`) into its four pieces, drops the speck, trims them, finds the
	    panel's and the button's nine-slice centres and none for the icons, keeps a hand-set centre
	    and a published id when the sheet is cut again with the same pixels, drops the id when the
	    pixels change, refuses a centre outside the picture, takes ids back from UiArt.luau (sync),
	    and cuts the same sheet on an opaque background the same way
	  - publishing: the bridge's UI chunk compiles; the plugin's id writer fills UiArt.luau
	  - .mcp.json's forgegui server takes its key from FORGEGUI_API_KEY (no key in the repo)
	  - in the real client (tools/ui/rig): with Config.uiArt false (as shipped) a prompt, a tooltip,
	    a panel, a button and an image come out exactly as they do with no Art module at all, even
	    when every piece is published; with the flag on and ids at 0 nothing changes either; with
	    the flag on and pieces published the prompt's card and its main button and the tooltip
	    wear their pieces (nine-slice, tinted by Theme, over the frame's real edges, under what
	    the frame holds), the drawn background steps aside, the words stay real TextLabels that
	    follow the button's text and its disabled and loading states, the outline comes back only
	    while the button is lit, an icon keeps its aspect ratio, fallbacks are followed and loops
	    and bad slices end in the drawn look
]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Loader = require("./loader")
local Rig = require("../tools/ui/rig")

local ART = "tools/ui/art"
local LUAU = "src/shared/Hunter/UiArt.luau"
local TOOL = "tools/ui/art/uiart.py"
local SHEET = "tests/fixtures/ui_art/sample_sheet.png"
local SHEET_BG = "tests/fixtures/ui_art/sample_sheet_bg.png"
local USES = { panel = true, button = true, icon = true }
local NAMES = { "panel_prompt", "button_primary", "icon_rank", "gem" }

local DUMP = nil
for i, a in process.args do
	if a == "--dump" then
		DUMP = process.args[i + 1]
	end
end

local failures, passes = 0, 0
local function check(cond: any, label: string): boolean
	if cond then
		passes += 1
	else
		failures += 1
		print("  FAIL  " .. label)
	end
	return cond and true or false
end
local function section(name: string)
	print(name)
end
local function near(a: any, b: number, eps: number?): boolean
	return type(a) == "number" and math.abs(a - b) <= (eps or 0.001)
end
local function sameList(a: any, b: any): boolean
	if a == nil or b == nil then
		return a == b
	end
	if type(a) ~= "table" or type(b) ~= "table" or #a ~= #b then
		return false
	end
	for i = 1, #a do
		if a[i] ~= b[i] then
			return false
		end
	end
	return true
end
local function show(v: any): string
	if type(v) == "table" then
		local parts = {}
		for _, x in v do
			table.insert(parts, tostring(x))
		end
		return "{" .. table.concat(parts, ",") .. "}"
	end
	return tostring(v)
end

-- a PNG's width and height, from its header
local function pngSize(path: string): (number?, number?)
	if not fs.isFile(path) then
		return nil
	end
	local data = fs.readFile(path)
	if string.sub(data, 1, 8) ~= "\137PNG\r\n\26\n" or string.sub(data, 13, 16) ~= "IHDR" then
		return nil
	end
	local w, h = string.unpack(">I4I4", data, 17)
	return w, h
end

local function loadList(path: string): any
	local ok, out = pcall(function()
		return luau.load(fs.readFile(path), { debugName = path })()
	end)
	return if ok then out else nil
end

local function sliceOk(s: any, w: number, h: number): boolean
	if s == nil then
		return true
	end
	if type(s) ~= "table" or #s ~= 4 then
		return false
	end
	for i = 1, 4 do
		if type(s[i]) ~= "number" or s[i] % 1 ~= 0 then
			return false
		end
	end
	return 0 <= s[1] and s[1] < s[3] and s[3] <= w and 0 <= s[2] and s[2] < s[4] and s[4] <= h
end

-- the manifest (JSON) and the game's list (Luau) say the same thing, and both make sense
local function agree(label: string, man: any, list: any, root: string)
	if not check(type(man) == "table" and man.format == "bitleveling-ui-art/1", label .. ": the manifest's format") then
		return
	end
	if not check(type(list) == "table" and type(list.pieces) == "table", label .. ": UiArt.luau returns { pieces = ... }") then
		return
	end
	local mp, lp = man.pieces or {}, list.pieces
	for name, m in mp do
		local at = label .. ": " .. name
		check(string.match(name, "^[a-z][a-z0-9_]*$") ~= nil, at .. ": a plain lower-case name")
		local l = lp[name]
		if not check(type(l) == "table", at .. ": in the manifest but not in UiArt.luau") then
			continue
		end
		local id = m.id or 0
		check(type(id) == "number" and id >= 0 and id % 1 == 0, at .. ": its id is a whole number")
		check(l.id == id, string.format("%s: id %s in the manifest, %s in UiArt.luau", at, show(id), show(l.id)))
		check(l.file == m.file, string.format("%s: file %s / %s", at, show(m.file), show(l.file)))
		local size = m.size or { 0, 0 }
		check(sameList(l.size, size), string.format("%s: size %s / %s", at, show(size), show(l.size)))
		local w, h = size[1] or 0, size[2] or 0
		if w > 0 and h > 0 then
			check(near(l.aspect, w / h), at .. ": aspect is width / height")
		else
			check(l.aspect == 0, at .. ": no size, no aspect")
		end
		check(sameList(l.slice, m.slice), string.format("%s: slice %s / %s", at, show(m.slice), show(l.slice)))
		check(near(l.sliceScale, m.sliceScale or 1), at .. ": sliceScale agrees")
		check(type(l.sliceScale) == "number" and l.sliceScale > 0 and l.sliceScale <= 8, at .. ": sliceScale is in (0, 8]")
		check(l.use == m.use and USES[l.use] == true, at .. ": use is panel, button or icon, the same in both")
		if type(m.tint) == "table" then
			check(sameList(l.tint, m.tint) and #m.tint == 3, at .. ": tint { r, g, b } agrees")
			for _, c in m.tint do
				check(type(c) == "number" and c >= 0 and c <= 255, at .. ": tint channels are 0-255")
			end
		else
			check(l.tint == m.tint and (m.tint == nil or type(m.tint) == "string"), at .. ": tint agrees")
		end
		check(l.fallback == m.fallback, at .. ": fallback agrees")
		-- nine-slice: inside the picture, whole pixels, a real centre
		check(sliceOk(m.slice, w, h), string.format("%s: nine-slice centre %s fits its %dx%d picture", at, show(m.slice), w, h))
		check(m.sliceSet == nil or m.sliceSet == "auto" or m.sliceSet == "hand", at .. ": sliceSet is auto or hand")
		-- the picture
		if m.file ~= nil then
			check(not string.find(m.file, "..", 1, true) and string.sub(m.file, 1, 1) ~= "/", at .. ": its file stays in the art folder")
			local pw, ph = pngSize(root .. "/" .. m.file)
			if check(pw ~= nil, at .. ": " .. m.file .. " is a PNG that's there") then
				check(pw == w and ph == h, string.format("%s: the PNG is %sx%s, the list says %dx%d", at, show(pw), show(ph), w, h))
				check(pw <= 1024 and ph <= 1024, at .. ": at most 1024 px a side (Roblox's cap)")
			end
		end
		if id > 0 then
			check(w > 0 and h > 0, at .. ": published, so it needs its size")
		end
		-- fallbacks name pieces and end
		local seen, cur, hops = {}, name, 0
		while cur ~= nil and hops < 9 do
			if seen[cur] then
				break
			end
			seen[cur] = true
			local p = mp[cur]
			if not check(type(p) == "table", at .. ": its fallback " .. tostring(cur) .. " is a piece") then
				break
			end
			cur = p.fallback
			hops += 1
		end
		check(cur == nil, at .. ": its fallbacks end (no loop, at most 8)")
	end
	for name in lp do
		check(mp[name] ~= nil, label .. ": " .. name .. " is in UiArt.luau but not in the manifest")
	end
end

-- ── the list ────────────────────────────────────────────────────────────────
section("The list (tools/ui/art/manifest.json and Hunter/UiArt.luau)")
local manifest = serde.decode("json", fs.readFile(ART .. "/manifest.json"))
local UiArt = loadList(LUAU)
agree("the game's list", manifest, UiArt, ART)
local slots = { "panel_prompt", "button_primary", "panel_tip" }
for _, name in slots do
	check(UiArt and UiArt.pieces[name] ~= nil, "the screens' slot " .. name .. " is in the list")
end
check(UiArt and UiArt.pieces.panel_tip and UiArt.pieces.panel_tip.fallback == "panel_prompt", "a tooltip wears the prompt's frame until it has its own")
local configSource = fs.readFile("src/shared/Config.luau")
check(string.find(configSource, "\n\tuiArt = false,", 1, true) ~= nil, "Config.uiArt ships false")
local okPy = process.exec("python3", { "-c", "import sys" }).ok
if check(okPy, "python3 runs") then
	local r = process.exec("python3", { TOOL, "check" })
	check(r.ok, "uiart.py check passes on the repo's art: " .. (r.stderr or "") .. (r.stdout or ""))
end

-- ── the sheet splitter ──────────────────────────────────────────────────────
section("The sheet splitter (tools/ui/art/uiart.py)")
local ROOT = nil
local SAMPLE = nil
local hasNumpy = okPy and process.exec("python3", { "-c", "import numpy, PIL" }).ok
if not hasNumpy then
	print("  SKIP  the splitter needs numpy and Pillow (pip install numpy pillow)")
else
	ROOT = if DUMP
		then (string.match(DUMP, "^(.*)/[^/]*$") or ".") .. "/ui_art_sample"
		else (process.env.TMPDIR or "/tmp") .. string.format("/ui_art_check_%d_%d", os.time(), math.random(1, 1e6))
	if fs.isDir(ROOT) then
		fs.removeDir(ROOT)
	end
	fs.writeDir(ROOT)
	local LUAU_T = ROOT .. "/UiArt.luau"
	local function tool(args: { string }): (boolean, string)
		local all = { TOOL, "--root", ROOT, "--luau", LUAU_T }
		for _, a in args do
			table.insert(all, a)
		end
		local r = process.exec("python3", all)
		return r.ok, (r.stdout or "") .. (r.stderr or "")
	end
	local function split(sheet: string, into: string, names: { string }): any
		local ok, out = tool({ "split", sheet, "--into", into, "--names", table.concat(names, ","), "--json" })
		if not check(ok, "split " .. sheet .. " runs: " .. out) then
			return nil
		end
		local line = string.match(out, "JSON (%b{})")
		return if line then serde.decode("json", line) else nil
	end
	local function man(): any
		return serde.decode("json", fs.readFile(ROOT .. "/manifest.json"))
	end

	-- the sheet made by `uiart.py sample`: a panel, a button, an icon, a gem, and a 2x2 speck
	local res = split(SHEET, "sample", NAMES)
	if check(res and res.pieces, "the split reports its pieces") then
		check(res.mode == "alpha", "a transparent sheet is cut by its alpha")
		check(#res.pieces == 4, string.format("4 pieces (the speck dropped), got %d", #res.pieces))
		local want = {
			panel_prompt = { size = { 96, 64 }, box = { 8, 8, 104, 72 }, use = "panel", slice = { 17, 17, 79, 47 } },
			button_primary = { size = { 112, 36 }, box = { 120, 14, 232, 50 }, use = "button", slice = { 5, 5, 107, 18 } },
			icon_rank = { size = { 40, 40 }, box = { 20, 94, 60, 134 }, use = "icon" },
			gem = { size = { 24, 24 }, box = { 92, 102, 116, 126 }, use = "icon" },
		}
		for i, p in res.pieces do
			local w = want[p.name]
			if not check(w ~= nil and p.name == NAMES[i], "piece " .. i .. " is " .. tostring(NAMES[i]) .. " (reading order), got " .. tostring(p.name)) then
				continue
			end
			check(sameList(p.size, w.size), p.name .. ": trimmed to " .. show(w.size) .. ", got " .. show(p.size))
			check(sameList(p.box, w.box), p.name .. ": cut from " .. show(w.box) .. ", got " .. show(p.box))
			check(p.use == w.use, p.name .. ": guessed use " .. w.use .. ", got " .. tostring(p.use))
			check(sameList(p.slice, w.slice), p.name .. ": nine-slice " .. show(w.slice) .. ", got " .. show(p.slice))
			check(sliceOk(p.slice, p.size[1], p.size[2]), p.name .. ": its nine-slice centre fits")
			local pw, ph = pngSize(ROOT .. "/sample/" .. p.name .. ".png")
			check(pw == w.size[1] and ph == w.size[2], p.name .. ": its PNG is written at its size")
		end
		for _, p in res.pieces do
			if p.slice then
				-- corners at about 16 px on screen (12 for a button)
				local corner = math.min(p.slice[1], p.slice[2])
				check(p.sliceScale < 1 and p.sliceScale > 0, p.name .. ": sliceScale sizes its corners for the screen")
				check(corner * p.sliceScale >= 2, p.name .. ": corners don't vanish on screen")
			end
		end
	end
	local m1 = man()
	agree("the split's list", m1, loadList(LUAU_T), ROOT)
	local ok, out = tool({ "check" })
	check(ok, "uiart.py check passes after a split: " .. out)

	-- an id survives cutting the same pixels again; a hand-set centre survives any cut
	tool({ "set", "panel_prompt=4242" })
	check(man().pieces.panel_prompt.id == 4242, "set NAME=ID writes the id")
	check(string.find(fs.readFile(LUAU_T), "\n\t\tpanel_prompt = {\n\t\t\tid = 4242,", 1, true) ~= nil, "...and UiArt.luau has it")
	ok, out = tool({ "slice", "panel_prompt", "12,12,84,52" })
	check(ok, "slice NAME x0,y0,x1,y1 sets a centre by hand: " .. out)
	split(SHEET, "sample", NAMES)
	local m2 = man().pieces.panel_prompt
	check(m2.id == 4242, "the same pixels cut again keep their id")
	check(sameList(m2.slice, { 12, 12, 84, 52 }) and m2.sliceSet == "hand", "a hand-set centre is kept when the sheet is cut again")
	ok, out = tool({ "slice", "gem", "0,0,99,99" })
	check(not ok, "a centre outside the picture is refused")
	check(man().pieces.gem.slice == nil, "...and nothing changes")

	-- ids the Studio plugin wrote into UiArt.luau come back to the manifest
	local src = fs.readFile(LUAU_T)
	local edited, n = string.gsub(src, "(\n\t\tbutton_primary = {\n\t\t\tid = )%d+,", "%1777,")
	check(n == 1, "UiArt.luau has the shape the plugin's writer expects")
	fs.writeFile(LUAU_T, edited)
	ok, out = tool({ "sync" })
	check(ok and man().pieces.button_primary.id == 777, "sync takes an id from UiArt.luau into the manifest: " .. out)

	-- the same sheet on an opaque background: the same pieces; new pixels drop the ids
	local bg = split(SHEET_BG, "sample", NAMES)
	if check(bg and bg.pieces, "the opaque sheet splits") then
		check(bg.mode == "background", "an opaque sheet is cut by its background color")
		check(#bg.pieces == 4, "the opaque sheet gives the same 4 pieces")
		for i, p in bg.pieces do
			if res and res.pieces and res.pieces[i] then
				check(sameList(p.box, res.pieces[i].box), p.name .. ": cut from the same place on either sheet")
			end
		end
	end
	local m3 = man().pieces
	check(m3.panel_prompt.id == 0 and m3.button_primary.id == 0, "pieces cut again with new pixels go back to id 0")
	check(sameList(m3.panel_prompt.slice, { 12, 12, 84, 52 }), "...and keep a hand-set centre")
	ok, out = tool({ "slice", "panel_prompt", "auto" })
	check(ok and sameList(man().pieces.panel_prompt.slice, { 17, 17, 79, 47 }) and man().pieces.panel_prompt.sliceSet == "auto", "slice NAME auto goes back to the worked-out centre: " .. out)

	-- the board's pieces: the transparent sheet again
	split(SHEET, "sample", NAMES)
	local final = man()
	agree("the split's list, at the end", final, loadList(LUAU_T), ROOT)
	ok, out = tool({ "check" })
	check(ok, "uiart.py check passes at the end: " .. out)
	SAMPLE = loadList(LUAU_T)

	-- the plugin's writer (MeshImport.uiArtSource) on this list
	local MeshImport = Loader.require(Loader.preload(Loader.node("src/plugin/Lib/MeshImport.luau", "MeshImport", nil)))
	local written, wrote, missing = MeshImport.uiArtSource(fs.readFile(LUAU_T), { gem = 55, nope = 9, icon_rank = 0 })
	check(sameList(wrote, { "gem" }), "the plugin writes the ids it published: " .. show(wrote))
	check(sameList(missing, { "icon_rank", "nope" }), "...and says which it couldn't: " .. show(missing))
	local after = luau.load(written)()
	check(after.pieces.gem.id == 55 and after.pieces.icon_rank.id == 0, "...and the list it writes loads with the new id")
end

-- ── publishing ──────────────────────────────────────────────────────────────
section("Publishing (tools/studio_bridge/bridge.py)")
if okPy then
	for _, which in { "ui", "vfx" } do
		local r = process.exec("python3", { "tools/studio_bridge/bridge.py", "chunk", which })
		if check(r.ok, "bridge.py chunk " .. which .. " runs") then
			local okC, err = pcall(luau.compile, r.stdout)
			check(okC, "bridge.py chunk " .. which .. " compiles: " .. tostring(err))
			check(string.find(r.stdout, "publishImages", 1, true) ~= nil, "bridge.py chunk " .. which .. " publishes with MeshImport.publishImages")
		end
	end
end

-- ── the ForgeGUI MCP server for Claude Code sessions ────────────────────────
section("The ForgeGUI MCP entry (.mcp.json)")
local okM, mcp = pcall(serde.decode, "json", fs.readFile(".mcp.json"))
local servers = okM and type(mcp) == "table" and mcp.mcpServers or {}
local fg = servers.forgegui
if check(type(fg) == "table", ".mcp.json has a forgegui server") then
	check(fg.type == "http" and fg.url == "https://azyjlkhpdgafuobyxoax.supabase.co/functions/v1/forgegui-mcp", "...over HTTP at ForgeGUI's MCP address")
	local auth = fg.headers and fg.headers.Authorization
	check(type(auth) == "string" and string.match(auth, "^Bearer %${FORGEGUI_API_KEY:%-}$") ~= nil, "...its key read from FORGEGUI_API_KEY (empty when unset), never written in the repo")
	check(fg.command == nil and fg.env == nil, "...and nothing to run on your computer")
end
check(type(servers.blender) == "table", ".mcp.json keeps its blender server")

-- ── in the real client ──────────────────────────────────────────────────────
section("In the real client (tools/ui/rig)")
local h = Rig.boot("pc", { pack = "BitLeveling", liveCity = false })
local roblox = h.roblox
local Enum, UDim2, Color3 = roblox.Enum, roblox.UDim2, roblox.Color3
local real = h.realOf
local DRAWN = { SheenLayer = true, InnerLayer = true, BracketsLayer = true, EdgeLayer = true }

local PUBLISHED = { pieces = {
	panel_prompt = { id = 101, size = { 96, 64 }, aspect = 1.5, slice = { 17, 17, 79, 47 }, sliceScale = 0.941, use = "panel" },
	button_primary = { id = 102, size = { 112, 36 }, aspect = 3.111, slice = { 5, 5, 107, 18 }, sliceScale = 0.667, use = "button", tint = "accent" },
	panel_tip = { id = 0, size = { 0, 0 }, aspect = 0, sliceScale = 1, use = "panel", fallback = "panel_prompt" },
	icon_rank = { id = 103, size = { 40, 40 }, aspect = 1, sliceScale = 1, use = "icon", tint = { 255, 200, 120 } },
	unpublished = { id = 0, file = "sample/gem.png", size = { 24, 24 }, aspect = 1, sliceScale = 1, use = "icon" },
	loop_a = { id = 0, size = { 8, 8 }, aspect = 1, sliceScale = 1, use = "icon", fallback = "loop_b" },
	loop_b = { id = 0, size = { 8, 8 }, aspect = 1, sliceScale = 1, use = "icon", fallback = "loop_a" },
	bad_slice = { id = 104, size = { 10, 10 }, aspect = 1, slice = { 5, 5, 20, 20 }, sliceScale = 1, use = "panel" },
} }
local PROMPT = {
	title = "Leave the Gate?",
	text = "What you carry stays with you. The Gate closes behind you.",
	buttons = { { label = "Stay" }, { label = "Leave", style = "primary" } },
}

local function sameColor(a: any, b: any): boolean
	return typeof(a) == "Color3" and typeof(b) == "Color3" and math.abs(a.R - b.R) < 0.003 and math.abs(a.G - b.G) < 0.003 and math.abs(a.B - b.B) < 0.003
end

local function rigChecks()
	local UI = h.clientRoot.UI
	local Art = h.require(UI.Art)
	local Kit = h.require(UI.Kit)
	local Prompt = h.require(UI.Prompt)
	local Tip = h.require(UI.Tip)
	local Theme = h.require(UI.Theme)
	local new = Kit.new

	-- the flag, as shipped, read the way the game reads it
	Art.reset()
	check(h.Config.uiArt == false, "Config.uiArt is false")
	check(Art.enabled() == false, "Art.enabled() is false with the shipped Config")
	check(type(Art.list) == "table" and type(Art.list.pieces) == "table" and Art.list.pieces.panel_prompt ~= nil, "Art reads Hunter/UiArt from ReplicatedStorage.LifeSim")
	for name, p in UiArt and UiArt.pieces or {} do
		if type(p.tint) == "string" then
			check(typeof(Theme.colors[p.tint]) == "Color3", name .. ": its tint " .. p.tint .. " is a Theme color")
		end
	end

	local gui = new("ScreenGui", { Name = "UiArtCheck", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 40, Parent = h.gui })
	local function layer(): any
		return new("Frame", { Name = "Layer", BackgroundTransparency = 1, Size = UDim2.fromOffset(480, 360), Position = UDim2.fromOffset(40, 40), Parent = gui })
	end
	local function snap(root: any): string
		return serde.encode("json", (Rig.guis(h, real[root])), false)
	end
	local realDress, realImage = Art.dress, Art.image
	local function noArt(on: boolean)
		Art.dress = if on then function()
			return nil
		end else realDress
		Art.image = if on then function()
			return nil
		end else realImage
	end

	-- 1) nothing changes with the flag off (even with every piece published), or with ids at 0
	local function promptShot(setup: () -> ()): string
		local L = layer()
		setup()
		Prompt.show(L, PROMPT)
		h.wait(0.5)
		local s = snap(L)
		L:Destroy()
		return s
	end
	local tipGui = new("ScreenGui", { Name = "UiArtTips", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 41, Parent = h.gui })
	local target = new("Frame", { Name = "TipTarget", Size = UDim2.fromOffset(60, 30), Position = UDim2.fromOffset(300, 200), Parent = gui })
	Tip.setLayer(tipGui)
	local function tipShot(setup: () -> ()): string
		setup()
		Tip.show(target, "Rank", "How strong a hunter is.")
		h.wait(0.1)
		local s = snap(tipGui)
		Tip.hide()
		return s
	end
	local function bitsShot(setup: () -> ()): (string, { any })
		local L = layer()
		local panel = Kit.panel({ Name = "P", Size = UDim2.fromOffset(200, 80), AutomaticSize = Enum.AutomaticSize.None, Parent = L }, nil, Theme.colors.accent)
		Kit.padding(10).Parent = panel
		local btn = Kit.button({ name = "B", text = "Go", style = "primary", parent = L })
		local img = new("ImageLabel", { Name = "I", Size = UDim2.fromOffset(40, 40), Parent = L })
		local box = new("TextBox", { Name = "T", Size = UDim2.fromOffset(100, 30), Text = "typed", Parent = L })
		h.wait(0.1)
		setup()
		local got = {
			Art.dress(panel, "panel_prompt"),
			Art.dress(btn, "button_primary"),
			Art.dress(img, "icon_rank"),
			Art.dress(box, "panel_prompt"),
			Art.image("icon_rank", { Parent = L }),
		}
		h.wait(0.1)
		local s = snap(L)
		L:Destroy()
		return s, got
	end

	local basePrompt = promptShot(function()
		noArt(true)
	end)
	noArt(false)
	local baseTip = tipShot(function()
		noArt(true)
	end)
	noArt(false)
	local baseBits = bitsShot(function()
		noArt(true)
	end)
	noArt(false)
	check(string.find(basePrompt, "PromptButton2", 1, true) ~= nil and string.find(baseTip, "\"Tip\"", 1, true) ~= nil, "the drawn prompt and tooltip were captured")

	local offPrompt = promptShot(function()
		Art.reset()
		Art.list = PUBLISHED
	end)
	check(Art.enabled() == false and Art.config == h.Config, "flag off: Art reads the real Config")
	check(offPrompt == basePrompt, "flag off, every piece published: the prompt is exactly as it was")
	check(tipShot(function()
		Art.reset()
		Art.list = PUBLISHED
	end) == baseTip, "flag off, every piece published: the tooltip is exactly as it was")
	local offBits, offGot = bitsShot(function()
		Art.reset()
		Art.list = PUBLISHED
	end)
	check(offBits == baseBits, "flag off, every piece published: a panel, a button, an image and a text box are exactly as they were")
	check(next(offGot) == nil, "flag off: dress() and image() hand back nothing")

	local zeroPrompt = promptShot(function()
		Art.reset()
		Art.force = true
		Art.list = UiArt
	end)
	check(zeroPrompt == basePrompt, "flag on, ids 0 (the repo's list): the prompt is exactly as it was")
	check(tipShot(function()
		Art.reset()
		Art.force = true
		Art.list = UiArt
	end) == baseTip, "flag on, ids 0: the tooltip is exactly as it was")
	local zeroBits, zeroGot = bitsShot(function()
		Art.reset()
		Art.force = true
		Art.list = UiArt
	end)
	check(zeroBits == baseBits and next(zeroGot) == nil, "flag on, ids 0: dress() and image() fall back to the drawn look and change nothing")

	-- 2) choosing a piece
	Art.reset()
	Art.force = true
	Art.list = PUBLISHED
	local p, at, image = Art.piece("panel_tip")
	check(p ~= nil and at == "panel_prompt" and image == "rbxassetid://101", "a piece with id 0 wears its published fallback: " .. tostring(at) .. " " .. tostring(image))
	check(Art.piece("loop_a") == nil, "a loop of fallbacks ends in the drawn look")
	check(Art.piece("bad_slice") == nil, "a nine-slice centre outside the picture is never drawn")
	check(Art.piece("nope") == nil, "an unknown piece is the drawn look")
	check(Art.piece("unpublished") == nil, "a piece with a PNG but no id isn't drawn in the game")
	Art.preview = true
	local _, _, pv = Art.piece("unpublished")
	check(pv == "uiart://unpublished", "...only in the offline preview: " .. tostring(pv))
	Art.preview = false
	check(Art.valid(PUBLISHED.pieces.panel_prompt) and not Art.valid(PUBLISHED.pieces.bad_slice) and not Art.valid(PUBLISHED.pieces.panel_tip), "Art.valid checks the size and the nine-slice centre")

	-- 3) the flag on, pieces published: the prompt
	local L = layer()
	Prompt.show(L, PROMPT)
	h.wait(0.6)
	local rL = real[L]
	local card = nil
	for _, c in rL:GetChildren() do
		if c:FindFirstChild("ArtLayer") then
			card = c
		end
	end
	if check(card ~= nil, "the prompt's card wears its art") then
		local art = card.ArtLayer:FindFirstChild("Art")
		if check(art and art:IsA("ImageLabel"), "...as an ImageLabel in a Folder (the card's list layout leaves it be)") then
			check(art.Image == "rbxassetid://101", "...showing the published image: " .. art.Image)
			check(art.ScaleType == Enum.ScaleType.Slice, "...as a nine-slice")
			local sc = art.SliceCenter
			check(sc.Min.X == 17 and sc.Min.Y == 17 and sc.Max.X == 79 and sc.Max.Y == 47, "...with the piece's centre")
			check(near(art.SliceScale, 0.941), "...and its sliceScale")
			check(sameColor(art.ImageColor3, Color3.new(1, 1, 1)), "...untinted (the piece has no tint)")
			check(art.ImageTransparency == 0, "...solid")
			check(art.Position == UDim2.fromOffset(-18, -18) and art.Size == UDim2.new(1, 36, 1, 34), "...over the card's real edges, padding or not: " .. tostring(art.Position) .. " " .. tostring(art.Size))
			check(#art:GetChildren() == 0, "...with nothing in it")
			local under = true
			for _, c in card:GetChildren() do
				if c:IsA("GuiObject") and c.ZIndex <= art.ZIndex then
					under = false
				end
			end
			check(under, "...under everything the card holds")
		end
		check(card.BackgroundTransparency == 1, "the card's drawn background steps aside")
		local strokes, grads, decor = 0, 0, 0
		for _, c in card:GetChildren() do
			if c:IsA("UIStroke") and c.Enabled then
				strokes += 1
			elseif c:IsA("UIGradient") and c.Enabled then
				grads += 1
			elseif c:IsA("Folder") and DRAWN[c.Name] then
				for _, g in c:GetChildren() do
					if g:IsA("GuiObject") and g.Visible then
						decor += 1
					end
				end
			end
		end
		check(strokes == 0 and grads == 0 and decor == 0, string.format("...and its outline, gradient and Kit decorations too (%d, %d, %d left)", strokes, grads, decor))
		local words = 0
		for _, d in card:GetDescendants() do
			if d:IsA("TextLabel") and not d:IsDescendantOf(card.ArtLayer) and string.find(string.upper(d.Text), "GATE", 1, true) then
				words += 1
			end
		end
		check(words >= 2, "the title and text are still real TextLabels")

		local primary, secondary = nil, nil
		for _, d in card:GetDescendants() do
			if d:IsA("TextButton") then
				if d.Text == "LEAVE" then
					primary = d
				elseif d.Text == "STAY" then
					secondary = d
				end
			end
		end
		if check(primary and secondary, "the prompt has its two buttons, their Text as before") then
			local bArt = primary:FindFirstChild("ArtLayer") and primary.ArtLayer:FindFirstChild("Art")
			local bWords = primary:FindFirstChild("ArtLayer") and primary.ArtLayer:FindFirstChild("ArtText")
			check(secondary:FindFirstChild("ArtLayer") == nil and secondary.BackgroundTransparency == 0 and secondary.MaxVisibleGraphemes == -1, "a secondary button keeps its drawn look")
			if check(bArt and bWords, "the main button wears its art, with its words over it") then
				check(bArt.Image == "rbxassetid://102" and bArt.ScaleType == Enum.ScaleType.Slice, "...the button's nine-slice")
				check(sameColor(bArt.ImageColor3, Theme.colors.accent), "...tinted by Theme (the piece's tint, accent)")
				check(bWords:IsA("TextLabel") and bWords.Text == "LEAVE", "...the words are a real TextLabel with the button's text")
				check(primary.Text == "LEAVE", "...and the button keeps its Text (code and tests read it)")
				check(primary.MaxVisibleGraphemes == 0 and bWords.MaxVisibleGraphemes == -1, "...only drawn once (by the label over the art)")
				check(bWords.ZIndex > bArt.ZIndex, "...above the art")
				check(sameColor(bWords.TextColor3, primary.TextColor3) and bWords.FontFace == primary.FontFace and bWords.TextSize == primary.TextSize, "...in the button's color, font and size")
				check(primary.BackgroundTransparency == 1, "...and the drawn face steps aside")
				local pb = h.wrap(primary)
				pb.Text = "GO ON"
				check(bWords.Text == "GO ON", "the words follow the button's text")
				pb.Text = "LEAVE"
				local stroke = primary:FindFirstChildOfClass("UIStroke")
				check(stroke and not stroke.Enabled, "the button's outline is off at rest")
				h.fire(pb, "MouseEnter")
				h.wait(0.3)
				check(stroke and stroke.Enabled, "...on while it's lit (hover, a pad's focus)")
				h.fire(pb, "MouseLeave")
				h.wait(0.3)
				check(stroke and not stroke.Enabled, "...and off again after")
			end
		end
	end
	L:Destroy()

	-- 4) a Kit button's states move to the art and the words
	L = layer()
	local btn, setEnabled, setLoading = Kit.button({ text = "Buy", style = "primary", parent = L })
	local img = Art.dress(btn, "button_primary")
	local words = real[btn].ArtLayer.ArtText
	if check(img ~= nil, "Art.dress on a Kit button hands back its art") then
		setEnabled(false)
		check(near(img.ImageTransparency, 0.5) and btn.BackgroundTransparency == 1, "a disabled button's art dims (Kit's own dim moves to it)")
		check(near(words.TextTransparency, 0.5), "...and so do its words")
		setEnabled(true)
		check(img.ImageTransparency == 0 and near(words.TextTransparency, 0), "enabled again, both come back")
		setLoading(true)
		check(near(words.TextTransparency, 0.55), "a loading button's words fade the way Kit fades them")
		setLoading(false)
	end
	-- an image host shows the piece itself; a text box is never dressed; keep = art over the drawn look
	local host = new("ImageLabel", { Size = UDim2.fromOffset(40, 40), Parent = L })
	check(Art.dress(host, "icon_rank") == host and host.Image == "rbxassetid://103" and host.ScaleType == Enum.ScaleType.Fit, "an ImageLabel shows the piece itself, fitted")
	local box = new("TextBox", { Size = UDim2.fromOffset(100, 30), Text = "typed", Parent = L })
	check(Art.dress(box, "panel_prompt") == nil and #real[box]:GetChildren() == 0, "a TextBox is never dressed (typed text would end up under it)")
	local kept = Kit.panel({ Size = UDim2.fromOffset(120, 60), AutomaticSize = Enum.AutomaticSize.None, Parent = L })
	Art.dress(kept, "panel_prompt", { keep = true })
	check(kept.BackgroundTransparency == 0, "keep = true leaves the drawn look under the art")
	-- a standalone image keeps its aspect ratio
	local icon = Art.image("icon_rank", { Position = UDim2.fromOffset(10, 10), Parent = L })
	if check(icon ~= nil, "Art.image makes an icon") then
		local ratio = real[icon]:FindFirstChildOfClass("UIAspectRatioConstraint")
		check(icon.ScaleType == Enum.ScaleType.Fit and ratio and ratio.AspectRatio == 1, "...fitted, keeping its aspect ratio")
		check(icon.Size == UDim2.fromOffset(40, 40) and icon.Position == UDim2.fromOffset(10, 10), "...at its own pixels unless told otherwise")
		check(sameColor(icon.ImageColor3, Color3.fromRGB(255, 200, 120)), "...tinted { r, g, b }")
		check(icon.Parent == L, "...where it was asked to go")
	end
	check(Art.image("unpublished") == nil and Art.image("loop_b") == nil, "no image for a piece with no art")
	L:Destroy()

	-- 5) the tooltip wears the prompt's frame (its fallback)
	Tip.show(target, "Rank", "How strong a hunter is.")
	h.wait(0.1)
	local tip = real[tipGui]:FindFirstChild("Tip")
	local tArt = tip and tip:FindFirstChild("ArtLayer") and tip.ArtLayer:FindFirstChild("Art")
	if check(tArt ~= nil, "the tooltip wears its art") then
		check(tArt.Image == "rbxassetid://101", "...the prompt's piece, its fallback")
		check(tArt.ZIndex == 99, "...under its words (ZIndex 101) and over what's behind it: " .. tostring(tArt.ZIndex))
		check(tip.BackgroundTransparency == 1 and not tip:FindFirstChildOfClass("UIStroke").Enabled, "...and its drawn background and outline step aside")
	end
	Tip.hide()

	-- the board for tools/gui_render: drawn | art, side by side
	if DUMP then
		Art.reset()
		local C = Theme.colors
		local board = new("ScreenGui", { Name = "UiArtBoard", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 90, Parent = h.gui })
		new("Frame", { Name = "Backdrop", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = board })
		local function caption(text: string, x: number, y: number, w: number, color: any?, size: number?)
			Kit.caps({ Text = text, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 22), TextSize = size or 15, TextColor3 = color or C.text, ZIndex = 5, Parent = board })
		end
		caption("UI art: tests/ui_art_check -- --dump (the sample sheet's pieces, tests/fixtures/ui_art)", 60, 36, 1320, C.accentHi, 17)
		caption("Drawn (Config.uiArt false, or the piece's id is 0): what every screen shows today", 60, 84, 620, C.sub)
		caption("Art (Art.dress: the panel and button pieces, nine-sliced; words stay TextLabels)", 740, 84, 640, C.sub)
		local left = new("Frame", { Name = "Drawn", BackgroundTransparency = 1, Position = UDim2.fromOffset(60, 120), Size = UDim2.fromOffset(620, 330), Parent = board })
		local right = new("Frame", { Name = "Art", BackgroundTransparency = 1, Position = UDim2.fromOffset(740, 120), Size = UDim2.fromOffset(620, 330), Parent = board })
		Art.force = false
		Prompt.show(left, PROMPT)
		Art.force = true
		Art.preview = true
		Art.list = SAMPLE or PUBLISHED
		Prompt.show(right, PROMPT)
		-- the same panel and button pieces at other sizes, and the icons
		caption("A panel and a button at other sizes (the corners keep their size)", 60, 490, 620, C.sub)
		caption("The same, drawn by Kit", 740, 490, 620, C.sub)
		local function bits(x: number, dressed: boolean)
			local panel = Kit.panel({ Size = UDim2.fromOffset(280, 150), Position = UDim2.fromOffset(x, 526), AutomaticSize = Enum.AutomaticSize.None, ZIndex = 2, Parent = board }, nil, C.accent)
			Kit.padding(14).Parent = panel
			Kit.text({ Text = "Rank E", FontFace = Theme.fonts.display, TextSize = 20, ZIndex = 3, Parent = panel })
			local b = Kit.button({ text = "Accept", style = "primary", size = UDim2.fromOffset(240, 52), zIndex = 2 })
			b.Position = UDim2.fromOffset(x + 300, 526)
			b.Parent = board
			local wide = Kit.button({ text = "Wide", style = "primary", size = UDim2.fromOffset(150, 40), zIndex = 2 })
			wide.Position = UDim2.fromOffset(x + 300, 596)
			wide.Parent = board
			if dressed then
				Art.dress(panel, "panel_prompt")
				Art.dress(b, "button_primary")
				Art.dress(wide, "button_primary")
			end
		end
		bits(60, true)
		Art.force = false
		bits(740, false)
		Art.force = true
		caption("Icons (Art.image keeps their aspect ratio)", 60, 712, 620, C.sub)
		Art.image("icon_rank", { Position = UDim2.fromOffset(60, 748), Size = UDim2.fromOffset(80, 80), ZIndex = 2, Parent = board })
		Art.image("gem", { Position = UDim2.fromOffset(160, 748), Size = UDim2.fromOffset(120, 48), ZIndex = 2, Parent = board })
		Art.image("icon_rank", { Position = UDim2.fromOffset(300, 760), Size = UDim2.fromOffset(40, 40), ZIndex = 2, Parent = board })
		h.wait(1)
		local guis, defaults = Rig.guis(h)
		local mine = {}
		for _, g in guis do
			if g.name == "UiArtBoard" then
				table.insert(mine, g)
			end
		end
		local art = {}
		for name, piece in (SAMPLE and SAMPLE.pieces) or {} do
			if piece.file then
				art["uiart://" .. name] = "ui_art_sample/" .. piece.file
				if piece.id > 0 then
					art["rbxassetid://" .. piece.id] = "ui_art_sample/" .. piece.file
				end
			end
		end
		local doc = {
			format = "gui-snapshot/1",
			state = "ui_art_board",
			note = "client/UI/Art.luau: the prompt drawn by Kit (left) and wearing the sample sheet's pieces (right)",
			device = h.device.name,
			screen = { h.device.width, h.device.height },
			inset = h.device.inset,
			time = h.now(),
			defaults = defaults,
			guis = mine,
			art = art,
		}
		fs.writeFile(DUMP, serde.encode("json", doc, false))
		print("  wrote " .. DUMP .. " (node tools/gui_render/shoot.js --dump " .. DUMP .. " --png board.png --no-topbar)")
	end
	Art.reset()
end

Rig.run(h, function()
	local ok, err = xpcall(rigChecks, debug.traceback)
	check(ok, "the client checks ran: " .. tostring(err))
end)
for _, e in h.errors do
	local s = tostring(e)
	check(not (string.find(s, "Art.luau", 1, true) or string.find(s, "UiArt", 1, true)), "no error from the art code: " .. s)
end

if ROOT and not DUMP and fs.isDir(ROOT) then
	fs.removeDir(ROOT)
end

print(string.format("\n%d passed, %d failed", passes, failures))
if failures > 0 then
	process.exit(1)
end
