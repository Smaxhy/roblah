--[[
	HOW THIS LIFE IS (BitLeveling): two facts under the name on the life screen.
		MOOD          how you are: ill, a hard year, a good one   -> all of it, in a tip
		COMES FIRST   what this life puts first, or the one bar that is slipping (life.loops)
		              -> the page "Your life" (UI/LifePage)
	Job, home and family have pages of their own (Work, Your life, People): they are not said twice.

		LifeStrip.read(life) -> { job, home, family, mood }   each { value, color?, tip? }
		LifeStrip.build(ctx, parent) -> strip
			strip.frame, strip:set(life), strip:shape(wide)   the left panel's, or a phone's row

	Everything here is read from the life the server sent; it decides nothing.
]]
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Format = require(script.Parent:WaitForChild("Format"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Tip = require(script.Parent:WaitForChild("Tip")) :: any
local LifePage = require(script.Parent:WaitForChild("LifePage"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local LifeStrip = {}
LifeStrip.ROW_H = 44 -- a phone's (a thumb high)
LifeStrip.WIDE_H = 48 -- the left panel's

local PARENTS = { mother = "Mom", father = "Dad", parent = "Parent" }

local function count(n: number, one: string, many: string): string
	return if n == 1 then "1 " .. one else string.format("%d %s", n, many)
end

function LifeStrip.read(life: any): any
	local age = life.age or 0
	local out: any = {}
	-- JOB
	local job = life.career
	if job then
		out.job = { value = tostring(job.rank or job.name), tip = string.format("%s, %s. %s", tostring(job.rank), tostring(job.name), if job.salary then "Pays " .. Format.moneyShort(job.salary) .. " a year." else "") }
	elseif age < 6 then
		out.job = { value = "Little one", tip = "School starts at 6." }
	elseif age < 18 then
		out.job = { value = "School", tip = "Train and learn while you can. Jobs open as you grow." }
	else
		out.job = { value = "No job", quiet = true, tip = "Find work on the Job page." }
	end
	-- FAMILY
	local parents, partner, children, others = {}, nil, 0, 0
	for _, r in life.relations or {} do
		if r.alive == false then
			continue
		end
		if PARENTS[r.kind] then
			table.insert(parents, PARENTS[r.kind])
		elseif r.married or r.kind == "spouse" then
			partner = "Married"
		elseif r.kind == "partner" then
			partner = partner or "Partner"
		elseif r.kind == "child" then
			children += 1
		elseif r.kind == "sibling" then
			others += 1
		end
	end
	local value
	if partner or children > 0 then
		value = if partner and children > 0 then string.format("%s, %d kid%s", partner, children, if children == 1 then "" else "s") elseif partner then partner else count(children, "child", "children")
	elseif #parents >= 2 then
		table.sort(parents, function(a, b)
			return a > b
		end)
		value = table.concat(parents, " and ")
	elseif #parents == 1 then
		value = parents[1] .. (if others > 0 then string.format(" and %d", others) else "")
	elseif others > 0 then
		value = count(others, "sibling", "siblings")
	else
		value = "Just you"
	end
	out.family = { value = value, quiet = value == "Just you" }
	-- HOME
	local home = life.home
	if home then
		out.home = { value = tostring(home.name), tip = tostring(home.desc or "") }
	elseif age < 18 then
		out.home = { value = if #parents > 0 then "At home" else "In care", tip = "Your own home comes later: buy one in a shop." }
	else
		out.home = { value = "None yet", quiet = true, tip = "Buy a home of your own in a shop. It makes your bag bigger." }
	end
	-- MOOD: what is wrong comes first, then what kind of year it is
	local lines, bad, good = {}, nil, nil
	for _, c in life.conditions or {} do
		local left = if (c.years or 0) > 0 then string.format(" %d more year%s.", c.years, if c.years == 1 then "" else "s") else ""
		table.insert(lines, string.format("%s: %s%s", tostring(c.name), tostring(c.desc or ""), left))
		if c.good then
			good = good or c.name
		else
			bad = bad or c.name
		end
	end
	local y = life.crisis or life.mood
	if y then
		table.insert(lines, string.format("%s: %s", tostring(y.name), tostring(y.text or "")))
	end
	for _, w in life.world or {} do
		table.insert(lines, tostring(w.name or "The world") .. ": " .. tostring(w.label))
	end
	local more = #(life.conditions or {})
	if bad then
		out.mood = { value = bad .. (if more > 1 then string.format(" +%d", more - 1) else ""), color = C.crimsonHi }
	elseif life.crisis then
		out.mood = { value = tostring(life.crisis.name), color = C.crimsonHi }
	elseif good then
		out.mood = { value = good, color = C.good }
	elseif life.mood then
		out.mood = { value = tostring(life.mood.name), color = if life.mood.color then Theme.rgb(life.mood.color):Lerp(C.text, 0.35) else nil }
	else
		out.mood = { value = "Steady" }
	end
	out.mood.tip = if #lines > 0 then table.concat(lines, "\n") else "Nothing wrong, nothing special. A good year to train."
	return out
end

function LifeStrip.build(ctx: any, parent: Instance): any
	local self: any = { facts = {} }
	local frame = new("Frame", { Name = "LifeStrip", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, LifeStrip.ROW_H), Parent = parent })
	self.frame = frame
	local function cell(name: string, word: string): any
		local b = new("TextButton", { Name = name, AutoButtonColor = false, Text = "", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, ZIndex = 3, Parent = frame }, { Kit.corner(8) })
		local w = new("TextLabel", { Name = "Word", BackgroundTransparency = 1, Text = word, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4, Parent = b })
		local v = new("TextLabel", { Name = "Value", BackgroundTransparency = 1, Text = "", FontFace = F.uiBold, TextSize = 13, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = b })
		Motion.attach(b)
		return { button = b, word = w, value = v }
	end
	local mood, first = cell("Life_mood", "Mood"), cell("Life_first", "Comes first")
	self.mood, self.first = mood, first
	-- (nothing to open: a tap reads all of it)
	Tip.attach(mood.button, "How you are", function()
		return self.facts.mood and self.facts.mood.tip or ""
	end)
	first.bar = Kit.bar({ parent = first.button, value = 0, color = C.accent, height = 3, position = UDim2.new(0, 10, 1, -6), size = UDim2.new(1, -20, 0, 3), zIndex = 4 })
	first.button.Activated:Connect(function()
		if ctx.actions.openLifePage then
			ctx.actions.openLifePage()
		end
	end)
	function self:height(): number
		return if self.wide then LifeStrip.WIDE_H else LifeStrip.ROW_H
	end
	-- what comes first; or, when something else is slipping, that: it is the one to look at
	local function paint()
		local L = self.life and self.life.loops
		local on = type(L) == "table" and #(L.options or {}) > 0
		local low, top = nil, nil
		for _, b in (on and L.show) or {} do
			if L.first and b.key == L.first.key then
				top = b
			elseif b.low and not low then
				low = b
			end
		end
		first.button.Visible = on
		local wide, x = self.wide, if self.wide then 10 else 0
		for i, c in { mood, first } do
			c.button.BackgroundTransparency = if wide then 0 else 1
			c.button.Size = UDim2.new(if on then 0.5 else 1, if on then -4 else 0, 1, 0)
			c.button.Position = UDim2.new(if i == 1 then 0 else 0.5, if i == 1 then 0 else 4, 0, 0)
			c.word.Position = UDim2.fromOffset(x, if wide then 5 else 1)
			c.word.Size = UDim2.new(1, -x - 4, 0, 15)
			c.value.Position = UDim2.fromOffset(x, if wide then 20 else 16)
			c.value.Size = UDim2.new(1, -x - (if i == 2 then 22 else 4), 0, 17)
		end
		first.bar.frame.Position = UDim2.new(0, x, 1, if wide then -6 else -4)
		first.bar.frame.Size = UDim2.new(1, -x * 2, 0, 3)
		for _, d in first.button:GetChildren() do
			if d.Name == "Arrow" then
				d:Destroy()
			end
		end
		local b = low or top
		first.bar.frame.Visible = b ~= nil
		if b then
			first.bar.set(b.value / 100, true)
			first.bar.fill.BackgroundColor3 = LifePage.barColor(b)
			if (b.arrow or 0) ~= 0 then
				local a = LifePage.arrow(first.button, b.arrow, (b.arrow > 0) == (b.key ~= "trouble"), 4)
				a.AnchorPoint, a.Position = Vector2.new(1, 0), UDim2.new(1, -x, 0, if wide then 21 else 17)
			end
		end
		first.word.Text = if low then low.name else "Comes first"
		first.value.Text = if low then low.word elseif on and L.first then L.first.name else "Choose"
		first.value.TextColor3 = if low then C.crimsonHi elseif on and L.first then C.text:Lerp(Theme.part(L.first.key) or C.text, 0.6) else C.accentHi
		frame.Size = UDim2.new(1, 0, 0, self:height())
	end
	-- the left panel's two tiles, or a phone's row under the name
	function self:shape(wide: boolean)
		self.wide = wide
		paint()
	end
	function self:set(life: any)
		local ok, facts = pcall(LifeStrip.read, life)
		if not ok then
			return
		end
		self.facts = facts
		self.life = life
		pcall(paint)
		local f = facts.mood
		mood.value.Text = Format.escape(f.value)
		mood.value.TextColor3 = f.color or (if f.quiet then C.sub else C.text)
	end
	self:shape(false)
	return self
end

return LifeStrip
