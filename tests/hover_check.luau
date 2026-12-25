--[[
	NOTHING MOVES UNDER THE MOUSE (the owner, twice: "menu breaks and shifts when you hover over").

		lune run tests/hover_check                         the menus on a PC
		lune run tests/hover_check -- --states forge,build only these (a name's beginning is enough)
		lune run tests/hover_check -- --device tablet      another screen

	The real client on the UI rig: the title and its pages, the creator, the city menu, the bag, the
	skills, the forge, the shop, the guild, the Association, the settings. On each the mouse goes onto
	every button (and a pad's focus after it). FAILS when anything on the screen, the button itself
	included, has another Size, Position, AnchorPoint, Rotation, LayoutOrder, UIScale, padding, stroke
	thickness, text size, or a word that changes the width of a box that fits its words; when a row in
	a list comes or goes; or when any of it is not back once the mouse has left. Light and colour may
	change. Two things travel on purpose: the title's own bar of light (LightBar), and the skill tree's
	sky, a map that comes along as a pad walks from star to star.
	(A UIScale on a button inside a UIListLayout pushes its neighbours in Roblox: that was the bug.)
]]
local process = require("@lune/process")
local args = {}
for i, a in process.args do
	if string.sub(a, 1, 2) == "--" then
		args[string.sub(a, 3)] = process.args[i + 1]
	end
end
local WANTED = { "title", "menu", "creator", "city-menu", "class-page", "progress-sky", "build-gear", "build-bag", "build-shops", "store", "forge", "association", "guild-sheet", "guild-maker", "settings", "controls" }
if type(args.states) == "string" then
	WANTED = {}
	for w in string.gmatch(args.states, "[^,%s]+") do
		table.insert(WANTED, w)
	end
end
local function wanted(name: string): boolean
	for _, w in WANTED do
		if name == w or string.sub(name, 1, #w + 1) == w .. "-" then
			return true
		end
	end
	return false
end

local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"
local DEVICE = args.device or "pc"
local h = Rig.boot(DEVICE, { pack = "BitLeveling" })
local failures, looked, pressed = 0, 0, 0
local function fail(text: string)
	failures += 1
	print("  FAIL  " .. text)
end

-- what a thing's place and size hang on
local LAYOUTS = { UIListLayout = true, UIGridLayout = true, UITableLayout = true, UIPageLayout = true }
local function v(x: any): string
	return tostring(x)
end
local function measure(d: any, inList: boolean): string?
	local c = d.ClassName
	if d:IsA("GuiObject") then
		local s = v(d.Size) .. "|" .. v(d.Position) .. "|" .. v(d.AnchorPoint) .. "|" .. d.Rotation .. "|" .. d.LayoutOrder
		if inList then
			s ..= "|" .. v(d.Visible)
		end
		if c == "TextLabel" or c == "TextButton" or c == "TextBox" then
			s ..= "|" .. d.TextSize
			if d.AutomaticSize.Name ~= "None" then
				s ..= "|" .. d.Text
			end
		end
		return s
	elseif c == "UIScale" then
		return v(d.Scale)
	elseif c == "UIStroke" then
		return v(d.Thickness)
	elseif c == "UIPadding" then
		return v(d.PaddingLeft) .. v(d.PaddingRight) .. v(d.PaddingTop) .. v(d.PaddingBottom)
	elseif c == "UIListLayout" then
		return v(d.Padding)
	elseif c == "UIGridLayout" then
		return v(d.CellSize) .. v(d.CellPadding)
	elseif c == "UICorner" then
		return v(d.CornerRadius)
	elseif c == "UISizeConstraint" then
		return v(d.MinSize) .. v(d.MaxSize)
	end
	return nil
end
local function path(d: any): string
	local ok, text = pcall(function()
		local out, p, n = d.Name .. " (" .. d.ClassName .. ")", d.Parent, 0
		while p and n < 4 do
			out = p.Name .. "." .. out
			p = p.Parent
			n += 1
		end
		return out
	end)
	return if ok then text else "(gone)"
end

-- everything on the screen now that has a place: { inst, inList, free (the mouse), free (a pad) }
-- the buttons; and those that are stars on the map
local function gather(): ({ any }, { any }, { any })
	local list, buttons, stars = {}, {}, {}
	local function walk(parent: any, free: boolean, map: boolean)
		local rows = false
		for _, c in parent:GetChildren() do
			rows = rows or LAYOUTS[c.ClassName] == true
		end
		for _, c in parent:GetChildren() do
			local gui = c:IsA("GuiObject")
			if gui and not c.Visible then
				if rows then
					table.insert(list, { c, true, free, map })
				end
				continue
			end
			if c:IsA("ScreenGui") and not c.Enabled then
				continue
			end
			-- (the skill tree's map, and the card beside it that says which star the pad is on)
			local light, sky = free or c.Name == "LightBar", map or c.Name == "Sky" or (c.Name == "Card" and parent.Name == "Page_sky")
			if gui or c:IsA("UIComponent") or c:IsA("UILayout") or c.ClassName == "UIScale" then
				table.insert(list, { c, rows and gui, light, light or sky })
			end
			if gui and c:IsA("GuiButton") then
				table.insert(if map then stars else buttons, c)
			end
			if c.ClassName ~= "ViewportFrame" then
				walk(c, light, sky)
			end
		end
	end
	walk(h.realPlayerGui, false, false)
	return list, buttons, stars
end
local function snap(list: { any }): { any }
	local out = {}
	for i, x in list do
		local ok, s = pcall(function()
			return if x[1].Parent == nil then "gone" else measure(x[1], x[2]) or false
		end)
		out[i] = if ok then s else "gone"
	end
	return out
end
-- the rows of each list, counted: one that comes or goes moves the rest
local function rowsOf(list: { any }): { [number]: number }
	local out = {}
	for i, x in list do
		pcall(function()
			if LAYOUTS[x[1].ClassName] and x[1].Parent then
				local n = 0
				for _, c in x[1].Parent:GetChildren() do
					if c:IsA("GuiObject") and c.Visible then
						n += 1
					end
				end
				out[i] = n
			end
		end)
	end
	return out
end

local function hover(buttons: { any }, on: boolean)
	for _, b in buttons do
		pcall(function()
			h.fire(h.wrap(b), if on then "MouseEnter" else "MouseLeave", 0, 0)
		end)
	end
end
local function focus(buttons: { any }, on: boolean)
	for _, b in buttons do
		pcall(function()
			h.fire(h.wrap(b), if on then "SelectionGained" else "SelectionLost")
		end)
	end
end

local function examine(state: string)
	h.wait(1.6)
	local list, buttons, stars = gather()
	if #buttons + #stars == 0 then
		fail(state .. ": no button on it")
		return
	end
	-- (what moves by itself, with no mouse anywhere: a bar that fills, a ring that turns)
	local moving: { [number]: boolean } = {}
	local a = snap(list)
	for _ = 1, 3 do
		h.wait(0.45)
		local b = snap(list)
		for i, s in b do
			if s ~= a[i] then
				moving[i] = true
			end
		end
	end
	local rows = rowsOf(list)
	local onMap = false
	local function changed(): { string }
		local now, count = snap(list), rowsOf(list)
		local out = {}
		for i, s in now do
			-- (gone: drawn again by itself, a clock's or a game's; the lists' rows are counted below)
			if s ~= a[i] and s ~= "gone" and not moving[i] and not list[i][if onMap then 4 else 3] then
				table.insert(out, path(list[i][1]) .. ": " .. tostring(a[i]) .. " -> " .. tostring(s))
			end
		end
		for i, n in count do
			if n ~= rows[i] and not moving[i] then
				table.insert(out, path(list[i][1].Parent) .. ": " .. rows[i] .. " rows -> " .. n)
			end
		end
		return out
	end
	local bad = {}
	local function try(set: { any }, does: any): { string }
		a, rows = snap(list), rowsOf(list)
		does(set, true)
		h.wait(0.12)
		local mid = changed()
		h.wait(0.3)
		local late = changed()
		does(set, false)
		h.wait(0.42)
		local after = changed()
		for _, x in late do
			if not table.find(mid, x) then
				table.insert(mid, x)
			end
		end
		for _, x in after do
			table.insert(mid, "(not back) " .. x)
		end
		return mid
	end
	-- (a star the pad stands on may bring the map along; the mouse may not, nor a button beside it)
	local every = table.clone(buttons)
	for _, b in stars do
		table.insert(every, b)
	end
	for _, way in { { hover, "the mouse on", every }, { focus, "a pad's focus on", buttons }, { focus, "a pad's focus on the star", stars } } do
		local set = way[3]
		if #set == 0 then
			continue
		end
		onMap = set == stars
		local found = try(set, way[1])
		if #found > 0 then
			-- (which one: each by itself)
			local named = 0
			for _, b in set do
				if named < 6 and path(b) ~= "(gone)" then
					-- (twice: a notice that went by in that half second isn't this button's doing)
					local own = try({ b }, way[1])
					if #own > 0 then
						own = try({ b }, way[1])
					end
					if #own > 0 then
						named += 1
						table.insert(bad, way[2] .. " " .. path(b) .. " changes " .. own[1] .. (if #own > 1 then " and " .. (#own - 1) .. " more" else ""))
					end
				end
			end
			if named == 0 then
				-- (none of them by itself: it changed on its own meanwhile, or two of them together)
				local again = try(set, way[1])
				if #again > 0 then
					table.insert(bad, way[2] .. " all of them changes " .. again[1])
				end
			end
		end
	end
	looked += 1
	pressed += #every
	if #bad == 0 then
		print(string.format("  ok    %-24s %3d buttons: nothing changes its size or place", state, #every))
	else
		for _, b in bad do
			fail(state .. ": " .. b)
		end
	end
end

local last = 0
for i, s in States.list do
	if States.forPack(s, "BitLeveling") and wanted(s.name) then
		last = i
	end
end
print("Nothing moves under the mouse, on " .. DEVICE)
Rig.run(h, function()
	for i = 1, last do
		local s = States.list[i]
		if not States.forPack(s, "BitLeveling") then
			continue
		end
		if i > 1 then
			pcall(h.dismissDaily)
		end
		local ok, err = pcall(s.run, h)
		pcall(h.dismissDaily)
		h.wait(s.settle or 0.4)
		if wanted(s.name) then
			if ok then
				local fine, why = pcall(examine, s.name)
				if not fine then
					fail(s.name .. ": " .. tostring(why))
				end
			else
				fail("state " .. s.name .. ": " .. tostring(err))
			end
		end
		if s.after then
			pcall(s.after, h)
		end
	end
end, nil, 7200)
print(string.format("%d screens, %d buttons", looked, pressed))
if failures > 0 then
	print("hover_check FAILED: " .. failures)
	process.exit(1)
end
if looked < 1 then
	print("hover_check FAILED: no screen was looked at")
	process.exit(1)
end
print("hover_check: the mouse lights things and moves nothing.")
