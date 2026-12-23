--[[
	THE BUILD PAGE (BitLeveling): where a Hunter's stats, points and builds are read and spent. A tab
	of the skills screen (client/UI/ProgressionPanel, STATS). Plain rows: the server's view
	(server/HunterLive/Power.view) has every number and every sentence, this only lays them out.

		BuildPanel.page(parent, {
			call = function(action, payload) -> res,     hwBuild, hwBuildSpend, hwBuildReset
			toast = function(text, color)?, narrow = boolean?, z = number?,
			view = <the server's view>?,                 (else it asks)
		}) -> { refresh = function() }

	Rows, top to bottom: what one blow, one move and the body come to; the points left and TAKE
	THEM BACK; each stat with its value, the weapon's letter for it, what ten more would give,
	and + buttons; the weapon in hand and the armour, with what they ask and what is lost while
	it isn't met; the load; the three builds of the class, each condition ticked or not.
]]
local Theme = require(script.Parent:WaitForChild("Theme"))
local NpcProfile = require(script.Parent:WaitForChild("NpcProfile"))
local F = Theme.fonts
local Kit = NpcProfile.kit
local C = Kit.C
local make = Kit.make
local GOLD = Color3.fromRGB(255, 206, 110)

local BuildPanel = {}

local function comma(n: any): string
	local s = tostring(math.floor((tonumber(n) or 0) + 0.5))
	local out = string.gsub(string.reverse(s), "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(out), "^,", ""))
end
BuildPanel.comma = comma

function BuildPanel.page(parent: Instance, o: any): any
	local call, toast = o.call, o.toast or function() end
	local narrow, Z = o.narrow == true, o.z or 47
	local view = o.view
	local self: any = {}
	local list = make("ScrollingFrame", { Name = "BuildList", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = C.mana, ZIndex = Z }, parent)
	Kit.padding(list, 2, 10, 8, 2)
	Kit.list(list, 8)

	local order = 0
	local function card(name: string, color: Color3?): Frame
		order += 1
		local f = make("Frame", { Name = name, LayoutOrder = order, BackgroundColor3 = C.panelLo, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), ZIndex = Z + 1 }, list)
		Kit.corner(f, 7)
		Kit.stroke(f, color or C.stroke, 1, 0.45)
		Kit.padding(f, 9, 12, 10, 12)
		Kit.list(f, 4)
		return f
	end
	local function line(f: Instance, name: string, text: string, props: any?): TextLabel
		local p: any = { Name = name, Text = text, FontFace = F.uiMedium, TextSize = 14, TextColor3 = C.text, TextWrapped = true, RichText = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = #f:GetChildren(), ZIndex = Z + 2 }
		for k, v in props or {} do
			p[k] = v
		end
		return Kit.label(f, p)
	end
	local function button(f: Instance, name: string, text: string, w: number, color: Color3, fn: () -> ()): TextButton
		local b = make("TextButton", { Name = name, Size = UDim2.fromOffset(w, 36), BackgroundColor3 = C.panelHi, AutoButtonColor = true, Text = text, TextColor3 = color, FontFace = F.display, TextSize = 15, LayoutOrder = 50, ZIndex = Z + 3 }, f)
		Kit.corner(b, 6)
		Kit.stroke(b, color, 1, 0.4)
		b.Activated:Connect(fn)
		return b
	end

	local draw: () -> ()
	local busy = false
	local function ask(action: string, payload: any?)
		if busy then
			return
		end
		busy = true
		local ok, res = pcall(call, action, payload)
		busy = false
		if not ok or type(res) ~= "table" then
			return
		end
		if res.build then
			view = res.build
		end
		if res.toast then
			toast(res.toast, C.good)
		elseif res.error then
			toast(res.error, C.bad)
		end
		if list.Parent then
			draw()
		end
	end
	self.refresh = function()
		ask("hwBuild")
	end

	draw = function()
		for _, c in list:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		order = 0
		local v = view
		if type(v) ~= "table" then
			line(card("Empty"), "Text", "Your stats show here once you have awakened.")
			return
		end
		-- what it all comes to
		local top = card("Totals", GOLD)
		local t = v.totals or {}
		line(top, "Sum", string.format("One blow <b>%s</b>   ·   One move <b>%s</b>   ·   Health <b>%s</b>", comma(t.blow), comma(t.move), comma(t.health)), { FontFace = F.uiBold, TextSize = 16 })
		if v.build then
			line(top, "BuildOn", string.format("BUILD COMPLETE: <b>%s</b>. %s.", v.build.name, v.build.bonus), { TextColor3 = C.good })
		end
		-- the road ahead (Hunter/Milestones)
		if type(v.road) == "table" and #v.road > 0 then
			local r = card("Road")
			for i, x in v.road do
				line(r, "Road" .. i, string.format("Level %d: %s", x.level, x.text), { TextColor3 = if i == 1 then GOLD else C.sub, TextSize = 13 })
			end
		end
		-- the points
		local p = v.points or {}
		local pts = card("Points", if (p.left or 0) > 0 then GOLD else nil)
		line(pts, "Left", if (p.left or 0) > 0 then string.format("<b>%d</b> points to spend. At most %d in one stat at your rank.", p.left, p.cap or 0) else (if p.next then string.format("All points spent. The next comes at Hunter Level %d.", p.next) else "All points spent."), { TextColor3 = if (p.left or 0) > 0 then GOLD else C.sub })
		if (p.spent or 0) > 0 then
			button(pts, "ResetPoints", string.format("TAKE ALL %d BACK (%s)", p.spent, if (p.reset or 0) > 0 then comma(p.reset) .. "M won" else "free"), if narrow then 250 else 290, C.mana, function()
				ask("hwBuildReset")
			end)
		end
		-- the stats
		for _, s in v.stats or {} do
			local f = card("Stat_" .. s.id)
			local head = make("Frame", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 1, ZIndex = Z + 2 }, f)
			Kit.label(head, { Name = "Name", RichText = true, Text = string.format("%s <b>%d</b>%s%s", string.upper(s.name), s.value, if (s.points or 0) > 0 then string.format("  (%d from points)", s.points) else "", if s.letter then string.format((if v.weapon then "   ·   your weapon: <b>%s</b>" else "   ·   your fists: <b>%s</b>"), s.letter) else ""), FontFace = F.uiBold, TextSize = if narrow then 13 else 15, TextColor3 = if s.letter then GOLD else C.text, TextWrapped = true, Size = UDim2.new(1, -126, 1, 0), ZIndex = Z + 3 })
			if (p.left or 0) > 0 and (s.points or 0) < (p.cap or 0) then
				local one = button(head, "Add_" .. s.id, "+1", 54, GOLD, function()
					ask("hwBuildSpend", { stat = s.id, n = 1 })
				end)
				one.AnchorPoint, one.Position = Vector2.new(1, 0), UDim2.new(1, -60, 0, 0)
				local five = button(head, "Add5_" .. s.id, "+5", 54, GOLD, function()
					ask("hwBuildSpend", { stat = s.id, n = 5 })
				end)
				five.AnchorPoint, five.Position = Vector2.new(1, 0), UDim2.new(1, 0, 0, 0)
			end
			line(f, "Gate", s.gate .. " In life: " .. s.life, { TextColor3 = C.sub, TextSize = 13 })
			line(f, "Ten", "10 more: " .. s.ten, { TextSize = 13, TextColor3 = C.good })
		end
		-- the gear
		local w = v.weapon
		if w then
			local f = card("Weapon", if w.met then nil else C.bad)
			line(f, "Scales", "Your weapon scales on <b>" .. w.letters .. "</b>. S is the most, E the least.")
			for _, n in w.needs or {} do
				line(f, "Need_" .. n.stat, string.format("%s %s %d (you have %d)", if n.ok then "✓" else "✗", n.name, n.need, n.have), { TextColor3 = if n.ok then C.good else C.bad, TextSize = 13 })
			end
			if not w.met then
				line(f, "Lost", string.format("%s. Until then it loses %d%% of its power, and its special effect sleeps.", w.why or "", w.lost or 0), { TextColor3 = C.bad, TextSize = 13 })
			end
		end
		local L = v.load
		if L then
			local f = card("Load")
			line(f, "Load", string.format("%s: weight %d, you carry %d with ease. %s", L.name, L.weight, L.carry, L.line))
			if v.armour and not v.armour.met then
				line(f, "Armour", string.format("Armour: %s. Until then %d%% of it does nothing.", v.armour.why or "", v.armour.lost or 0), { TextColor3 = C.bad, TextSize = 13 })
			end
		end
		-- the builds
		for _, b in v.builds or {} do
			local f = card("Build_" .. b.id, if b.done then C.good else nil)
			line(f, "Name", string.format("%s%s", string.upper(b.name), if b.on then "   ·   ON" elseif b.done then "   ·   ready" else ""), { FontFace = F.display, TextSize = 16, TextColor3 = if b.on then C.good else GOLD })
			line(f, "How", b.how, { TextColor3 = C.sub, TextSize = 13 })
			for i, r in b.rows or {} do
				line(f, "Row" .. i, (if r.ok then "✓ " else "✗ ") .. r.text, { TextColor3 = if r.ok then C.good else C.faint, TextSize = 13 })
			end
			line(f, "Bonus", "Complete: " .. b.bonus .. ".", { TextSize = 13 })
			if b.done and not b.on then
				button(f, "Pick_" .. b.id, "USE THIS ONE", 170, C.good, function()
					ask("hwBuildPick", { id = b.id })
				end)
			end
		end
	end
	draw()
	if view == nil then
		self.refresh()
	end
	return self
end

return BuildPanel
