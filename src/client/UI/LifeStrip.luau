--[[
	YOUR LIFE AT A GLANCE (BitLeveling): four facts that are always on the life screen.
		JOB     school, a job and its rank, or none       -> the Job page
		HOME    who you live with, or the home you own     -> what you own
		FAMILY  your people, in a few words                -> People
		MOOD    how you are: ill, a hard year, a good one  -> all of it, in a tip

		LifeStrip.read(life) -> { job, home, family, mood }   each { value, color?, tip? }
		LifeStrip.build(ctx, parent) -> strip
			strip.frame, strip:set(life), strip:shape(wide)   a row of four, or two by two

	Everything here is read from the life the server sent; it decides nothing.
]]
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Format = require(script.Parent:WaitForChild("Format"))
local Emblem = require(script.Parent:WaitForChild("Emblem"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Tip = require(script.Parent:WaitForChild("Tip")) :: any
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local LifeStrip = {}
LifeStrip.ROW_H = 38 -- a phone's row of four
LifeStrip.GRID_H = 104 -- two by two, in the left panel

local PARENTS = { mother = "Mum", father = "Dad", parent = "Parent" }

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
			partner = partner or "In love"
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

local CELLS = {
	{ id = "job", word = "Job", icon = "tab.work" },
	{ id = "home", word = "Home", icon = "act.house" },
	{ id = "family", word = "Family", icon = "tab.people" },
	{ id = "mood", word = "Mood", icon = "stat.vitality" },
}

function LifeStrip.build(ctx: any, parent: Instance): any
	local self: any = { cells = {}, facts = {} }
	local frame = new("Frame", { Name = "LifeStrip", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, LifeStrip.ROW_H), Parent = parent })
	self.frame = frame
	local function go(id: string)
		local a = ctx.actions
		if id == "job" and a.openLife then
			a.openLife("Career")
		elseif id == "home" and a.openPlaces then
			a.openPlaces()
		elseif id == "family" and a.openFamily then
			a.openFamily()
		end
	end
	for i, d in CELLS do
		local b = new("TextButton", { Name = "Life_" .. d.id, AutoButtonColor = false, Text = "", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, LayoutOrder = i, ZIndex = 3, Parent = frame }, { new("UICorner", { CornerRadius = UDim.new(0, 8) }) })
		local icon = Emblem.make(d.icon, 18)
		icon.Name = "Icon"
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(0, 9, 0.5, 0)
		icon.Parent = b
		Kit.raise(icon, 4)
		local word = new("TextLabel", { Name = "Word", BackgroundTransparency = 1, Text = d.word, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4, Parent = b })
		local value = new("TextLabel", { Name = "Value", BackgroundTransparency = 1, Text = "", FontFace = F.uiBold, TextSize = 13, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = b })
		Motion.attach(b)
		if d.id == "mood" then
			-- (nothing to open: a tap reads all of it)
			Tip.attach(b, "How you are", function()
				return self.facts.mood and self.facts.mood.tip or ""
			end)
		else
			b.Activated:Connect(function()
				go(d.id)
			end)
		end
		if d.id == "home" then
			self.dot = new("Frame", { Name = "Dot", BackgroundColor3 = C.accent, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(8, 8), Visible = false, ZIndex = 5, Parent = b }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		end
		self.cells[d.id] = { button = b, icon = icon, word = word, value = value }
	end
	-- a row of four under the name (a phone), or two by two (the left panel)
	function self:shape(wide: boolean)
		for i, d in CELLS do
			local c = self.cells[d.id]
			c.icon.Visible = wide
			local x = if wide then 36 else 0
			c.button.BackgroundTransparency = if wide then 0 else 1
			if wide then
				c.button.Size = UDim2.new(0.5, -4, 0, 48)
				c.button.Position = UDim2.new(if i % 2 == 1 then 0 else 0.5, if i % 2 == 1 then 0 else 4, 0, if i > 2 then 56 else 0)
			else
				c.button.Size = UDim2.new(0.25, -4, 1, 0)
				c.button.Position = UDim2.fromScale((i - 1) / 4, 0)
			end
			c.word.Position = UDim2.fromOffset(x, if wide then 7 else 2)
			c.word.Size = UDim2.new(1, -x - 4, 0, 15)
			c.value.Position = UDim2.fromOffset(x, if wide then 23 else 18)
			c.value.Size = UDim2.new(1, -x - 4, 0, 17)
			c.value.TextSize = 13
		end
		frame.Size = UDim2.new(1, 0, 0, if wide then LifeStrip.GRID_H else LifeStrip.ROW_H)
	end
	function self:set(life: any)
		local ok, facts = pcall(LifeStrip.read, life)
		if not ok then
			return
		end
		self.facts = facts
		for id, c in self.cells do
			local f = facts[id]
			c.value.Text = Format.escape(f.value)
			c.value.TextColor3 = f.color or (if f.quiet then C.sub else C.text)
		end
		-- (somebody waits at one of your places: a dot, never a pop-up)
		local e = life and life.estate
		self.dot.Visible = type(e) == "table" and (tonumber(e.waiting) or 0) > 0
	end
	self:shape(false)
	return self
end

return LifeStrip
