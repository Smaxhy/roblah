--[[
	THE BUILD PAGE (BitLeveling): where a Hunter's stats, points and builds are read and spent. A tab
	of the skills screen (client/UI/ProgressionPanel, STATS). The server's view
	(server/HunterLive/Power.view) has every number and every sentence, this only lays them out,
	on UI/Kit's parts (docs/GUI.md).

		BuildPanel.page(parent, {
			call = function(action, payload) -> res,     hwBuild, hwBuildSpend, hwBuildReset
			toast = function(text, color)?, narrow = boolean?, z = number?,
			view = <the server's view>?,                 (else it asks)
		}) -> { refresh = function() }

	Top to bottom: what one blow, one move and the body come to; the points left and TAKE THEM
	BACK; each stat with its value, the weapon's letter for it, what one more point gives and its
	+ buttons; the weapon in hand and the armour, with what they ask and what is lost while it
	isn't met; the load; the three builds of the class, each condition ticked or not; the levels
	ahead.

		BuildPanel.one(text) -> text       "weapon blows +2.3%" (ten more) as one more: +0.23%
		BuildPanel.need(parent, n, order)  one thing a weapon asks: { name, need, have, ok }
]]
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Emblem = require(script.Parent:WaitForChild("Emblem"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local BuildPanel = {}

local function comma(n: any): string
	local s = tostring(math.floor((tonumber(n) or 0) + 0.5))
	local out = string.gsub(string.reverse(s), "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(out), "^,", ""))
end
BuildPanel.comma = comma

-- the weapon's letter for a stat, S (most) to E (least): a small square
local function letterMark(parent: Instance, letter: string, z: number): Frame
	local strong = letter == "S" or letter == "A"
	return new("Frame", { Name = "Letter", BackgroundColor3 = if strong then C.accent else C.panelLo, BorderSizePixel = 0, Size = UDim2.fromOffset(22, 22), ZIndex = z, Parent = parent }, {
		Kit.corner(5),
		new("TextLabel", { Name = "Text", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = letter, FontFace = F.title, TextSize = 14, TextColor3 = if strong then C.onAccent else C.text, ZIndex = z + 1 }),
	})
end

-- one condition, met or not: a mark, the words, and how far you are
local function condition(parent: Instance, order: number, name: string, text: string, ok: boolean, share: number?)
	local z = (parent :: any).ZIndex + 1
	local f = new("Frame", { Name = name, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if share then 26 else 20), LayoutOrder = order, ZIndex = z, Parent = parent })
	local mark = Emblem.make(if ok then "misc.check" else "misc.cross", 12, if ok then C.good else C.crimsonHi)
	mark.Position = UDim2.fromOffset(2, 4)
	mark.Parent = f
	Kit.raise(mark, z)
	new("TextLabel", { Name = "Text", BackgroundTransparency = 1, Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -24, 0, 20), Text = text, FontFace = F.uiMedium, TextSize = 13, TextColor3 = if ok then C.sub else C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z, Parent = f })
	if share then
		Kit.bar({ parent = f, position = UDim2.fromOffset(24, 21), size = UDim2.new(1, -24, 0, 3), height = 3, value = math.clamp(share, 0, 1), color = if ok then C.good else C.crimsonHi, zIndex = z })
	end
	return f
end
function BuildPanel.need(parent: Instance, n: any, order: number)
	return condition(parent, order, "Need_" .. tostring(n.stat or n.name), string.format("%s %d, you have %d", n.name, n.need, n.have), n.ok == true, (tonumber(n.have) or 0) / math.max(1, tonumber(n.need) or 1))
end

function BuildPanel.page(parent: Instance, o: any): any
	local call, toast = o.call, o.toast or function() end
	local narrow, Z = o.narrow == true, o.z or 47
	local view = o.view
	local self: any = {}
	local list = new("ScrollingFrame", { Name = "BuildList", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 3, ScrollBarImageColor3 = C.strokeHi, ZIndex = Z, Parent = parent }, {
		Kit.list(6),
		Kit.padding(2, 12, 16, 2),
	})
	Kit.foot(list)

	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end
	-- a plain panel for one thing: its rows are laid out down it
	local function card(name: string, on: boolean?): Frame
		return new("Frame", { Name = name, LayoutOrder = nextOrder(), BackgroundColor3 = C.panelHi, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), ZIndex = Z + 1, Parent = list }, {
			Kit.corner(8),
			if on then Kit.stroke(C.accent, 1.2, 0.25) else nil :: any,
			Kit.padding(10, 14, 12, 14),
			Kit.list(4),
		})
	end
	local function line(f: Instance, name: string, text: string, at: number, color: Color3?, size: number?): TextLabel
		return Kit.text({ Name = name, Text = text, FontFace = F.uiMedium, TextSize = size or 13, TextColor3 = color or C.text, LayoutOrder = at, ZIndex = Z + 2, Parent = f })
	end

	local draw: () -> ()
	local busy = false
	local wayOpen = false -- (your class's own way: all of its words)
	local did: string? = nil -- (what the last point did: one line over the stats)
	-- (soft shapes the first time, the last numbers at once after that: Kit.ask)
	local asking = Kit.ask({
		parent = list, order = 1, key = "build", shape = "rows", count = 6, go = false,
		ask = function()
			local res, why = Kit.good(call("hwBuild"))
			return res and res.build, why
		end,
		show = function(data)
			view = data
			draw()
		end,
	})
	-- one press at a time: what it did or why it didn't, and the new numbers
	local function ask(action: string, payload: any?)
		if busy then
			return
		end
		busy = true
		local ok, answer = pcall(call, action, payload)
		busy = false
		local res, why = Kit.good(if ok then answer else nil)
		did = if res and type(res.did) == "string" then res.did else nil
		if not res then
			toast(why or "That didn't work. Try again.", C.bad)
		elseif res.toast then
			toast(res.toast, C.good)
		end
		local fresh = type(answer) == "table" and answer.build
		if fresh and list.Parent then
			asking.set(fresh)
		end
	end
	self.refresh = function()
		asking.go()
	end

	draw = function()
		local at = list.CanvasPosition
		for _, c in list:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		order = 0
		local v = view
		if type(v) ~= "table" then
			Kit.empty(list, "Your fighting stats go here. They start when you awaken.", 1, nil, "build")
			return
		end
		-- what it all comes to
		local t = v.totals or {}
		local top = new("Frame", { Name = "Totals", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46), LayoutOrder = nextOrder(), ZIndex = Z + 1, Parent = list })
		for i, x in { { "One blow", t.blow }, { "One move", t.move }, { "Health", t.health } } do
			local col = new("Frame", { Name = "Sum" .. i, BackgroundTransparency = 1, Position = UDim2.fromScale((i - 1) / 3, 0), Size = UDim2.fromScale(1 / 3, 1), ZIndex = Z + 1, Parent = top })
			new("TextLabel", { Name = "Number", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28), Text = comma(x[2]), FontFace = F.title, TextSize = if narrow then 22 else 28, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = Z + 2, Parent = col })
			new("TextLabel", { Name = "Label", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 16), Text = x[1], FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = Z + 2, Parent = col })
		end
		if v.build then
			local f = card("BuildOn", true)
			line(f, "Name", v.build.name .. " is complete", 1, C.accentHi, 15)
			line(f, "Bonus", v.build.bonus .. ".", 2, C.sub)
		end
		if v.way then
			local f = card("ClassWay", false)
			line(f, "Name", v.way.name, 1, C.accentHi, 15)
			line(f, "Line", v.way.line, 2)
			-- (one line says what it is; the rest is a press away, or the stats start under a wall of words)
			Kit.button({ name = "WayMore", text = if wayOpen then "Less" else "How it works", plain = true, style = "secondary", size = UDim2.fromOffset(150, if narrow then 44 else 34), order = 20, textSize = 14, zIndex = Z + 3, parent = f, onClick = function()
				wayOpen = not wayOpen
				draw()
			end })
			if wayOpen then
				line(f, "Moves", v.moveLine or "", 3, C.sub)
				line(f, "Mp", v.way.mp, 4, C.sub)
			end
			for i, s in if wayOpen then v.way.steps or {} else {} do
				line(f, "Step" .. i, s.name .. ". " .. (if s.on then s.line else "Comes at " .. (string.sub("EDCBAS", s.rank, s.rank)) .. " rank. " .. s.line), 4 + i, if s.on then C.text else C.faint, 12)
			end
		end
		-- the points
		local p = v.points or {}
		local left = p.left or 0
		Kit.section(list, "Stats", nextOrder(), if left > 0 then string.format("%d points to spend", left) else nil)
		line(list, "Left", if left > 0 then string.format("Up to %d in one stat at your rank.", p.cap or 0) elseif p.next then string.format("All points spent. The next comes at Hunter Level %d.", p.next) else "All points spent.", nextOrder(), C.sub)
		if did then
			line(list, "Did", did, nextOrder(), C.good, 13)
		end
		-- the stats
		for _, s in v.stats or {} do
			local f = card("Stat_" .. s.id)
			local head = new("Frame", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if narrow then 44 else 36), LayoutOrder = 1, ZIndex = Z + 2, Parent = f })
			local x = 0
			if s.letter then
				local m = letterMark(head, s.letter, Z + 3)
				m.Position = UDim2.fromOffset(0, if narrow then 11 else 7)
				x = 32
			end
			local canAdd = left > 0 and (s.points or 0) < (p.cap or 0)
			new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, 0), Size = UDim2.new(1, -x - (if canAdd then 170 else 60), 1, 0), Text = s.name, FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = Z + 3, Parent = head })
			new("TextLabel", { Name = "Value", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, if canAdd then -118 else 0, 0, 0), Size = UDim2.new(0, 60, 1, 0), Text = tostring(s.value), FontFace = F.title, TextSize = 22, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = Z + 3, Parent = head })
			if canAdd then
				for i, n in { 1, 5 } do
					Kit.button({ name = (if n == 1 then "Add_" else "Add5_") .. s.id, text = "+" .. n, style = if n == 1 then "primary" else "secondary", size = UDim2.fromOffset(50, if narrow then 44 else 36), position = UDim2.new(1, if i == 1 then -56 else 0, 0, 0), anchor = Vector2.new(1, 0), textSize = 14, zIndex = Z + 3, parent = head, onClick = function()
						ask("hwBuildSpend", { stat = s.id, n = n })
					end })
				end
			end
			-- (what ten more would do in this player's own hands, before and after)
			local ten = tostring(s.ten or "")
			line(f, "One", if string.find(ten, "%d") then "Ten more: " .. ten .. "." else ten, 2, if string.find(ten, "%d") then C.good else C.faint)
			line(f, "Gate", s.gate .. (if narrow then "" else " In life: " .. s.life) .. (if (s.points or 0) > 0 then string.format(" %d of it from points.", s.points) else ""), 3, C.sub, 12)
			if s.usual then
				line(f, "Usual", string.format("Usual at your rank: %d.", s.usual) .. (if s.nextMark then " " .. s.nextMark else if s.mark then " " .. s.mark else ""), 4, C.sub, 12)
			end
		end
		if (p.spent or 0) > 0 then
			Kit.button({ name = "ResetPoints", text = string.format("Take all %d points back (%s)", p.spent, if (p.reset or 0) > 0 then comma(p.reset) .. " million won" else "free"), style = "secondary", size = UDim2.new(1, 0, 0, 40), order = nextOrder(), textSize = 14, zIndex = Z + 2, parent = list, onClick = function()
				ask("hwBuildReset")
			end })
		end
		-- the gear
		local w = v.weapon
		if w or v.armour or v.load then
			Kit.section(list, "What your gear asks", nextOrder())
		end
		if w then
			local f = card("Weapon", false)
			line(f, "Scales", if w.met then "Your weapon: " .. w.letters else "Your weapon is too much for you yet", 1, if w.met then C.text else C.crimsonHi, 14)
			line(f, "How", "S grows most with a stat, E the least.", 2, C.sub, 12)
			for i, n in w.needs or {} do
				BuildPanel.need(f, n, 2 + i)
			end
			line(f, "Hits", string.format("A blow %d · a move %d · weapon power %d", w.blow or 0, w.move or 0, w.rating or 0), 12, C.text, 13)
			if w.stepStat then
				line(f, "Step", if w.stepNext
					then string.format("%s %d. At %d the weapon itself counts %d%% more, at once.", w.stepStat, w.stepHave or 0, w.stepNext, w.stepGives or 20)
					else string.format("%s %d: every step reached. The weapon itself counts %d%% more.", w.stepStat, w.stepHave or 0, (w.steps or 0) * (w.stepGives or 20)), 13, C.sub, 12)
			end
			if w.passive then
				line(f, "Passive", string.format("%s%s: %s", w.passive.name, if (w.passive.rank or 0) > 0 then " " .. ({ "I", "II", "III" })[w.passive.rank] else " (asleep)", w.passive.text), 14, if (w.passive.rank or 0) > 0 then C.text else C.faint, 12)
			end
			if not w.met then
				line(f, "Lost", string.format("Until then it loses %d%% of its power and its effect and passive sleep.", w.lost or 0), 20, C.crimsonHi)
			end
		end
		local L = v.load
		if L then
			local f = card("Load")
			line(f, "Load", string.format("%s load: %d of %d", L.name, L.weight, L.carry), 1, C.text, 14)
			Kit.bar({ parent = f, order = 2, size = UDim2.new(1, 0, 0, 4), height = 4, value = math.clamp(L.weight / math.max(1, L.carry), 0, 1), color = if L.weight > L.carry then C.crimsonHi else C.strokeHi, zIndex = Z + 2 })
			line(f, "Line", L.line, 3, C.sub, 12)
			if v.armour and not v.armour.met then
				line(f, "Armor", string.format("Your armor: %s. Until then %d%% of it does nothing.", string.gsub(v.armour.why or "", "^Needs", "needs"), v.armour.lost or 0), 4, C.crimsonHi)
			end
		end
		-- the builds
		if #(v.builds or {}) > 0 then
			Kit.section(list, "Builds for your class", nextOrder())
		end
		for _, b in v.builds or {} do
			local f = card("Build_" .. b.id, b.on)
			line(f, "Name", b.name .. (if b.on then ": on" elseif b.done then ": ready" else ""), 1, if b.on then C.accentHi else C.text, 15)
			line(f, "How", b.how, 2, C.sub, 12)
			for i, r in b.rows or {} do
				condition(f, 2 + i, "Row" .. i, r.text, r.ok == true)
			end
			line(f, "Bonus", "Complete: " .. b.bonus .. ".", 20, C.text)
			if b.done and not b.on then
				Kit.button({ name = "Pick_" .. b.id, text = "Use this one", style = "primary", size = UDim2.fromOffset(150, if narrow then 44 else 38), order = 21, textSize = 14, zIndex = Z + 3, parent = f, onClick = function()
					ask("hwBuildPick", { id = b.id })
				end })
			end
		end
		-- what they keep in every Gate (Hunter/GatePowers)
		local K = v.keep
		if type(K) == "table" and (#(K.have or {}) > 0 or K.nextAt or (K.owed or 0) > 0) then
			Kit.section(list, "Yours in every Gate", nextOrder())
			for i, h in K.have or {} do
				local f = card("Keep" .. i, false)
				line(f, "Name", h.name, 1, C.accentHi, 15)
				line(f, "Words", h.words, 2, C.text)
			end
			local more = if (K.owed or 0) > 0 then (if K.owed == 1 then "One power to pick" else string.format("%d powers to pick", K.owed)) .. ". Walk the city: you're asked when nothing is going on."
				elseif K.nextAt then string.format("At level %d you pick %s to keep.", K.nextAt, if #(K.have or {}) == 0 then "a power" else "one more")
				else nil
			if more then
				line(list, "KeepNext", more, nextOrder(), if (K.owed or 0) > 0 then C.good else C.sub)
			end
		end
		-- the road ahead (Hunter/Milestones)
		if type(v.road) == "table" and #v.road > 0 then
			Kit.section(list, "Coming up", nextOrder())
			for i, x in v.road do
				line(list, "Road" .. i, string.format("Level %d: %s", x.level, x.text), nextOrder(), if i == 1 then C.text else C.sub)
			end
		end
		pcall(function()
			list.CanvasPosition = at
		end)
	end
	if view == nil then
		asking.go()
	else
		draw()
	end
	return self
end

return BuildPanel
