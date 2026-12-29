--[[
	THE FEED: the middle of the life screen. What happened, as cards instead of a wall of text.

	One card per thing that happened (a scene and what you chose, something you did, a year
	turning). Everything that followed from it (what it gave, what it cost, a fight won or lost,
	something learned) lands on the same card as chips and short notes. The words of the outcome
	show as one line; tap the card to read all of it. (The Hunter style shows a card as its title
	and its chips, one line each: what you picked, the words and the news wait for a tap.)

	Every card carries the color and the mark of its THREAD: the part of your life it belongs
	to (your story, your work, your people, your District, the age, a grudge...). Following one
	color down the feed is following one story.

		local card = Feed.card(info, { title, thread, choice })
		local card = Feed.year(info, entry, light)     -- light: the colour of its line (Theme.lifeLight)
		card:add(entry)      -- log, clash, system, rep, learned, school, dialogue, summary, world, friend
		card.frame           -- parent it into the log
]]

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Format = require(script.Parent.Format)
local Emblem = require(script.Parent.Emblem)
local Tip = require(script.Parent.Tip)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local Feed = {}

-- the threads of a life
Feed.THREADS = {
	story = { label = "Your story", color = Theme.tint.red, emblem = "thread.story" },
	work = { label = "Work", color = Theme.tint.gold, emblem = "thread.work" },
	people = { label = "People", color = Theme.tint.teal, emblem = "thread.people" },
	district = { label = "Your District", color = Theme.tint.blue, emblem = "thread.district" },
	age = { label = "The age", color = Theme.tint.gold, emblem = "thread.age" },
	brink = { label = "The brink", color = Theme.tint.violet, emblem = "thread.brink" },
	grudge = { label = "A grudge", color = Theme.tint.red, emblem = "thread.grudge" },
	danger = { label = "The streets", color = Theme.tint.orange, emblem = "thread.danger" },
	past = { label = "From before", color = Theme.tint.sub, emblem = "thread.past" },
	self = { label = "What you are", color = Theme.tint.red, emblem = "thread.self" },
	city = { label = "Today in the City", color = Theme.tint.blue, emblem = "thread.city" },
	life = { label = "The City", color = Theme.tint.sub, emblem = "thread.life" },
	you = { label = "You chose", color = Theme.tint.gold, emblem = "tab.do" },
	-- (v0.18) what the life is about right now: the follow-ups of something that happened
	focus = { label = "Following on", color = Theme.tint.gold, emblem = "thread.past" },
}

-- (the Hunter style's names for the threads that name the City pack's City)
local HUNTER_THREADS = { district = "Where you live", city = "Today", life = "The world" }

-- a thread as sent by the server ({ kind, label } or just the kind) -> how it looks
function Feed.thread(thread: any)
	local kind = if type(thread) == "table" then thread.kind else thread
	local def = Feed.THREADS[kind or "life"] or Feed.THREADS.life
	local label = (if Theme.isHunter() then HUNTER_THREADS[kind or "life"] else nil) or def.label
	if type(thread) == "table" and thread.label and thread.label ~= "" then
		label = label .. " · " .. thread.label
	end
	return { kind = kind or "life", label = label, color = def.color, emblem = def.emblem }
end

-- a small colored tag: "+2 STR", "WON", "-10 Ahn"
function Feed.chip(text: string, color: Color3, order: number?): TextLabel
	if Theme.flags.graphite then
		-- (what changed reads as words in their colour, not as a row of little boxes)
		return new("TextLabel", {
			Name = "Chip",
			BackgroundTransparency = 1,
			Size = UDim2.new(0, 0, 0, 18),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = text,
			FontFace = F.displayMed,
			TextSize = 13,
			TextColor3 = color,
			LayoutOrder = order or 0,
		}, { Kit.padding(0, 4, 0, 0) })
	end
	return new("TextLabel", {
		Name = "Chip",
		BackgroundColor3 = color,
		BackgroundTransparency = 0.84,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 0, 0, 18),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = text,
		FontFace = F.displayMed,
		TextSize = 12,
		TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.3),
		LayoutOrder = order or 0,
	}, { Kit.corner(3), Kit.padding(0, 6, 0, 6) })
end

-- what changed, as chips, in the order the stats are shown
function Feed.deltaChips(parent: Instance, deltas, info, startOrder: number, made: { any }?): number
	local order = startOrder
	local keys = table.clone(info.stats.order)
	if not info.noSanity then
		table.insert(keys, "sanity")
	end
	table.insert(keys, "money")
	table.insert(keys, "bond")
	for _, key in keys do
		local d = deltas[key]
		if d and d ~= 0 then
			local label
			if key == "money" then
				label = info.meta.currency
			elseif key == "sanity" then
				label = "SAN"
			elseif key == "bond" then
				label = "BOND"
			else
				local def = info.stats.defs[key]
				label = if def then def.short else string.upper(key)
			end
			local color = if key == "money" and d > 0 then C.money elseif d > 0 then C.good else C.bad
			order += 1
			-- (money in words: billions past a thousand million, Engine/Money)
			local words = if key == "money" then (if d > 0 then "+" else "") .. Format.money(d, info) else Format.signed(d) .. " " .. label
			local chip = Feed.chip(words, color, order)
			chip.Parent = parent
			if made then
				table.insert(made, chip)
			end
		end
	end
	return order
end

local Card = {}
Card.__index = Card

-- A YEAR: no box. The age in gold on a rule across the feed, the year at its far end. What the
-- year paid and cost hangs under it.
local function buildYear(info, head)
	local outer: any = new("TextButton", {
		Name = "FeedYear",
		AutoButtonColor = false,
		Text = "",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	})
	outer:SetAttribute("Thread", "life")
	local body = new("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = outer,
	}, { Kit.padding(if Theme.flags.graphite then 18 else 10, 2, 4, 2), Kit.list(4) })
	local headRow = new("Frame", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 1, Parent = body })
	local age = new("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = string.upper(Format.escape(head.title or "")),
		FontFace = F.display,
		TextSize = 22,
		TextColor3 = if Theme.flags.graphite then C.text else C.accentHi,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = headRow,
	})
	-- (each year in the light of its age, its place and its season: Theme.lifeLight. A childhood, a career
	-- and an old age look different as you scroll)
	if head.light and Theme.flags.graphite then
		age.TextColor3 = C.text:Lerp(head.light, 0.45)
	end
	-- the rule runs from the age to the year
	new("Frame", {
		Name = "Rule",
		BackgroundColor3 = if Theme.flags.graphite then (head.light or C.strokeHi) else C.accent,
		BackgroundTransparency = if Theme.flags.graphite then 0.45 else 0,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 84, 0.5, 1),
		Size = UDim2.new(1, -84 - (if head.right then 84 else 0), 0, 1),
		Parent = headRow,
	}, { new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.85) }) }) })
	-- (v0.12) a year with a mood wears it: its colour on the age and the rule, its name beneath
	if head.mood then
		local mc = if head.mood.color then Theme.rgb(head.mood.color) else C.accentHi
		if not Theme.flags.graphite then
			age.TextColor3 = mc:Lerp(Color3.new(1, 1, 1), 0.15)
		end
		local rule = headRow:FindFirstChild("Rule")
		if rule and rule:IsA("Frame") and not Theme.flags.graphite then
			rule.BackgroundColor3 = mc
		end
		Kit.text({
			Name = "Mood",
			Text = Format.color(string.upper(Format.escape(head.mood.name or "")), if Theme.flags.graphite then C.sub else mc) .. (if head.mood.text and head.mood.text ~= "" and not Theme.isHunter() then " " .. Format.color(Format.escape(head.mood.text), C.sub) else ""),
			FontFace = F.displayMed,
			TextSize = 12,
			LayoutOrder = 2,
			Parent = body,
		})
	end
	if head.right then
		new("TextLabel", {
			Name = "Picked",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.new(0, 80, 1, 0),
			Text = string.upper(Format.escape(head.right)),
			FontFace = F.displayMed,
			TextSize = 12,
			TextColor3 = C.faint,
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = headRow,
		})
	end
	return outer, body, age
end

local function build(info, head)
	local t = Feed.thread(head.thread)
	local hunter = Theme.isHunter()
	local hidden = {}
	local outer: any, body: any
	if head.year then
		outer, body = buildYear(info, head)
	else
		outer = new("TextButton", {
			Name = "FeedCard",
			AutoButtonColor = false,
			Text = "",
			BackgroundColor3 = if Theme.flags.graphite then C.panelHi else C.panelHi,
			-- (graphite: a line of your life, not a box; it lights when the pointer is on it)
			BackgroundTransparency = if Theme.flags.graphite then 1 else 0,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			ClipsDescendants = true,
		}, { Kit.corner(if Theme.flags.graphite then 8 else 5), Kit.depth(nil :: any, true) })
		outer:SetAttribute("Thread", t.kind)
		-- the thread's color down the left edge
		new("Frame", { Name = "Edge", Visible = not Theme.flags.graphite, BackgroundColor3 = t.color, BorderSizePixel = 0, Size = UDim2.new(0, 3, 1, 0), Parent = outer })
		body = new("Frame", {
			Name = "Body",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(3, 0),
			Size = UDim2.new(1, -3, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Parent = outer,
		}, { Kit.padding(8, 10, 9, 9), Kit.list(5) })

		if Theme.flags.graphite then
			-- (one left edge for the words: the icon hangs outside it)
			local pad = body:FindFirstChildOfClass("UIPadding")
			if pad then
				pad.PaddingLeft = UDim.new(0, 24)
				pad.PaddingTop = UDim.new(0, 6)
				pad.PaddingBottom = UDim.new(0, 6)
			end
			local gap = body:FindFirstChildOfClass("UIListLayout")
			if gap then
				gap.Padding = UDim.new(0, 2)
			end
		end
		local headRow = new("Frame", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24), AutomaticSize = if hunter then Enum.AutomaticSize.Y else nil, LayoutOrder = 1, Parent = body })
		local hasChoice = head.choice ~= nil and head.choice ~= ""
		-- the thread's mark on a tile of its color
		local tile = new("Frame", {
			Name = "Mark",
			BackgroundColor3 = t.color,
			BackgroundTransparency = if Theme.flags.graphite then 1 else 0.82,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(24, 24),
			Parent = headRow,
		}, if Theme.flags.graphite then nil else { Kit.corner(5), Kit.stroke(t.color, 1, 0.55) })
		local icon = Emblem.make(t.emblem, if Theme.flags.graphite then 18 else 15)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Parent = tile
		if Theme.flags.graphite then
			-- (a dot on the year's line in the colour of the part of your life it belongs to: Theme.part.
			-- Red for a danger, the accent for your own story, grey for the world's)
			icon.Visible = false
			new("Frame", { Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 20, 0.5, 0), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = if head.hazard or t.kind == "danger" then C.crimson elseif t.kind == "story" then C.accent else (Theme.part(t.kind) or C.faint:Lerp(C.stroke, 0.5)), BorderSizePixel = 0, Parent = tile }, { Kit.round() })
		end
		Tip.attach(tile, t.label, nil)
		local title = new("TextLabel", {
			Name = "Title",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(32, 0),
			Size = if hasChoice then UDim2.new(0.56, -32, 1, 0) else UDim2.new(1, -32, 1, 0),
			Text = Format.escape(head.title or ""),
			FontFace = F.title,
			TextSize = 14,
			TextColor3 = if head.hazard then C.crimsonHi else C.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = headRow,
		})
		if hunter then
			-- (the whole title, on as many lines as it takes; what you picked is under it, on a tap)
			local hang = Theme.flags.graphite
			tile.Position = UDim2.fromOffset(if hang then -32 else 0, 0)
			title.Position = UDim2.fromOffset(if hang then 0 else 32, 3)
			title.Size = UDim2.new(1, if hang then 0 else -32, 0, 0)
			title.AutomaticSize = Enum.AutomaticSize.Y
			title.TextWrapped = true
			title.TextTruncate = Enum.TextTruncate.None
			title.TextSize = 14
			title.LineHeight = 1.2
			if hasChoice then
				-- (a short line you can read as the years scroll by: what you did, in plain
				-- words, one line; the rest still waits for a tap)
				local picked = new("TextLabel", {
					Name = "Picked",
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, 18),
					Text = "You chose: " .. Format.escape(head.choice),
					FontFace = F.ui,
					TextSize = if Theme.flags.graphite then 13 else 12,
					TextColor3 = C.sub,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					LayoutOrder = 2,
					Parent = body,
				})
				local _ = picked
			end
		elseif hasChoice or head.right then
			new("TextLabel", {
				Name = "Picked",
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, 0, 0, 0),
				Size = UDim2.new(0.44, 0, 1, 0),
				Text = string.upper(Format.escape(head.choice or head.right or "")),
				FontFace = F.displayMed,
				TextSize = 12,
				TextColor3 = t.color,
				TextXAlignment = Enum.TextXAlignment.Right,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Parent = headRow,
			})
		end
	end

	-- the words: one line until the card is tapped (and none at all once its year is behind you)
	local text: any = Kit.text({
		Name = "Words",
		Text = "",
		FontFace = F.serif,
		TextSize = 13,
		TextColor3 = C.sub,
		Size = UDim2.new(1, 0, 0, 17),
		AutomaticSize = Enum.AutomaticSize.None,
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Visible = false,
		LayoutOrder = if hunter then 3 else 2,
		Parent = body,
	})
	if hunter then
		-- (read only when the card is open: all of it, wrapped)
		text.TextWrapped = true
		text.TextTruncate = Enum.TextTruncate.None
		text.AutomaticSize = Enum.AutomaticSize.Y
		text.Size = UDim2.new(1, 0, 0, 0)
		text.TextColor3 = C.text:Lerp(C.sub, 0.18)
		text.TextSize = 14
		text.LineHeight = 1.25
	end
	local chips = new("Frame", {
		Name = "Chips",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = false,
		LayoutOrder = if hunter then 4 else 3,
		Parent = body,
	}, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, if Theme.flags.graphite then 6 else 4), Wraps = true, SortOrder = Enum.SortOrder.LayoutOrder }) })

	local self = setmetatable({
		frame = outer,
		body = body,
		text = text,
		chips = chips,
		info = info,
		words = {},
		order = 0,
		noteOrder = 10,
		open = false,
		folded = false,
		year = head.year == true,
		hunter = hunter,
		hidden = hidden,
		news = 0,
	}, Card)
	outer.Activated:Connect(function()
		self:toggle()
	end)
	if not head.year then
		-- it answers the pointer: there is more to read inside
		local base = outer.BackgroundColor3
		Motion.attach(outer, { press = 0.985 })
		outer.MouseEnter:Connect(function()
			outer.BackgroundColor3 = if Theme.flags.graphite then base else base:Lerp(Color3.new(1, 1, 1), 0.05)
			if Theme.flags.graphite then
				outer.BackgroundTransparency = 0.4
			end
		end)
		outer.MouseLeave:Connect(function()
			outer.BackgroundColor3 = base
			if Theme.flags.graphite then
				outer.BackgroundTransparency = 1
			end
		end)
	end
	return self
end

-- a scene, a choice, something you did
function Feed.card(info, head)
	return build(info, head)
end

-- a year turning: its age on the left, its year on the right
function Feed.year(info, entry, light: Color3?)
	return build(info, { title = entry.text or "", right = if entry.year then "Year " .. entry.year else nil, thread = "life", year = true, mood = entry.mood, light = light })
end

-- FOLDED: once its year is behind you, a card is its title and what it gave. Its words come
-- back when it's tapped.
-- (the Hunter style: this year's cards tell what happened, in a sentence or two; the years behind
-- you are their titles, quieter, so the year you are living is the page's story)
local function brief(words: { string }): (string, boolean)
	local all = table.concat(words, " ")
	if #all <= 190 then
		return table.concat(words, "\n"), false
	end
	local cut = nil
	for at in string.gmatch(all, "()[%.%!%?][\"']? ") do
		if at > 60 and at <= 190 then
			cut = at
		end
	end
	if not cut or select(2, string.gsub(string.sub(all, 1, cut), "<", "")) % 2 ~= 0 then
		return table.concat(words, "\n"), false
	end
	return string.sub(all, 1, cut), true
end
function Card:tell()
	self.text.Text = if self.open then table.concat(self.words, "\n") else (brief(self.words))
	self.text.Visible = #self.words > 0 and (self.open or not self.folded)
end
function Card:fold(folded: boolean)
	self.folded = folded
	if self.hunter then
		self:tell()
		local head = self.body:FindFirstChild("Head")
		local title, picked = head and head:FindFirstChild("Title"), self.body:FindFirstChild("Picked")
		if title and folded then
			title.TextColor3 = title.TextColor3:Lerp(C.sub, 0.6)
			title.TextSize = 14
		end
		if picked then
			picked.Visible = not folded
		end
		return
	end
	self.text.Visible = #self.words > 0 and (self.open or (not folded and not self.hunter))
end

function Card:toggle()
	if self.hunter then
		if #self.words == 0 and #self.hidden == 0 then
			return
		end
		self.open = not self.open
		self:tell()
		local picked = self.body:FindFirstChild("Picked")
		if picked then
			picked.Visible = self.open or not self.folded
		end
		for _, g in self.hidden do
			g.Visible = self.open
		end
		return
	end
	if #self.words == 0 then
		return
	end
	self.open = not self.open
	local t = self.text
	t.Visible = self.open or not self.folded
	t.Text = if self.open then table.concat(self.words, "\n") else self.words[1]
	if self.open then
		t.TextWrapped = true
		t.TextTruncate = Enum.TextTruncate.None
		t.AutomaticSize = Enum.AutomaticSize.Y
		t.Size = UDim2.new(1, 0, 0, 0)
		t.TextColor3 = C.text
	else
		t.TextWrapped = false
		t.TextTruncate = Enum.TextTruncate.AtEnd
		t.AutomaticSize = Enum.AutomaticSize.None
		t.Size = UDim2.new(1, 0, 0, 17)
		t.TextColor3 = C.sub
	end
end

function Card:say(words: string)
	if words == "" then
		return
	end
	table.insert(self.words, words)
	if self.hunter then
		self:tell()
		return
	end
	self.text.Text = if self.open then table.concat(self.words, "\n") else self.words[1]
	self.text.Visible = self.open or not self.folded
end

function Card:chip(text: string, color: Color3, tipTitle: string?, tipBody: string?)
	self.order += 1
	local chip = Feed.chip(text, color, self.order)
	chip.Parent = self.chips
	self.chips.Visible = true
	if tipTitle then
		Tip.attach(chip, tipTitle, tipBody)
	end
	return chip
end

-- a short line under the chips: a promotion, something the City did, news of a friend
-- (plain: said in plain case, the Hunter style's way: wide caps shout)
function Card:note(text: string, color: Color3, plain: boolean?)
	self.noteOrder += 1
	return Kit.text({ Name = "Note", Text = text, FontFace = if plain then F.uiMedium else F.displayMed, TextSize = if plain then 12.5 else 12, LineHeight = 1.15, TextColor3 = color, LayoutOrder = self.noteOrder, Parent = self.body })
end

-- a line said loud in the kit's style, plainly in the Hunter style
local function loud(text: string): string
	return if Theme.isHunter() then text else string.upper(text)
end

-- everything that followed from this card's moment
function Card:add(entry)
	local kind = entry.kind
	if kind == "clash" then
		self:chip(if entry.won then "WON" else "LOST", if entry.won then C.good else C.bad, entry.text, nil)
	elseif kind == "learned" then
		self:chip("+ " .. string.upper(entry.title or "ARCHIVE"), C.accentHi, entry.title, entry.text)
	elseif kind == "school" then
		local color = if entry.color then Theme.rgb(entry.color) else C.accentHi
		self:chip("TAUGHT " .. string.upper(entry.style or entry.title or ""), color, entry.title, entry.text)
	elseif kind == "rep" then
		self:note(loud(Format.escape(entry.text or "")), if (entry.delta or 0) >= 0 then C.good else C.crimsonHi, Theme.isHunter())
	elseif kind == "system" then
		local color = if entry.tone == "good" then C.good elseif entry.tone == "bad" then C.crimsonHi elseif entry.tone == "strange" then C.strange else C.accentHi
		local note = self:note(loud(Format.escape(entry.text or "")), color, Theme.isHunter())
		if self.hunter then
			-- (the lines that come every year are a chip each, read in full on a tap: the
			-- Hunter app's alerts, someone new you met, a Journal goal done or ready, new gear)
			local text = entry.text or ""
			local alerts = string.match(text, "^HUNTER APP: (%d+) new Gate alert")
			local met = string.match(text, "^You met ([^,]+),")
			local goal = string.match(text, "^Journal: ") ~= nil
			local ready = goal and string.find(text, "complete. Claim", 1, true) ~= nil
			local gear = string.match(text, "^You now carry ") ~= nil
			if alerts or met or goal or gear then
				note.Visible = self.open
				table.insert(self.hidden, note)
				if alerts then
					self:chip(alerts .. (if alerts == "1" then " ALERT" else " ALERTS"), C.accentHi).LayoutOrder = 998
				elseif met then
					self:chip("MET " .. string.upper(met :: string), Theme.part("people") or C.strange).LayoutOrder = 997
				elseif gear then
					if not self.gearChip then
						self.gearChip = self:chip("NEW GEAR", C.money)
						self.gearChip.LayoutOrder = 995
					end
				else
					-- (one chip for all of them, with how many: "3 GOALS READY")
					local key = if ready then "ready" else "done"
					self.goals = self.goals or {}
					local g = self.goals[key]
					if not g then
						g = { n = 0, chip = self:chip("", if ready then C.money else C.good) }
						g.chip.LayoutOrder = if ready then 996 else 994
						self.goals[key] = g
					end
					g.n += 1
					local word = if ready then "READY" else "DONE"
					g.chip.Text = if g.n > 1 then string.format("%d GOALS %s", g.n, word) else "GOAL " .. word
				end
			end
		end
	elseif kind == "world" then
		if Theme.isHunter() then
			-- the news reads like the news: a tag, then the headline in plain case
			local text = Format.escape(entry.text or "")
			local headline = string.gsub(text, "^NEWS:%s*", "")
			if headline ~= text then
				text = Format.color("<b>NEWS</b>", C.strange) .. " " .. headline
			end
			local note = self:note(text, C.strange:Lerp(C.text, 0.5), true)
			note.TextSize = 13
			note.Visible = self.open
			table.insert(self.hidden, note)
			self.news += 1
			if not self.newsChip then
				self.newsChip = self:chip("NEWS", C.strange)
				self.newsChip.LayoutOrder = 999
			end
			self.newsChip.Text = if self.news > 1 then "NEWS " .. self.news else "NEWS"
		else
			self:note(string.upper(Format.escape(entry.text or "")), C.strange)
		end
	elseif kind == "gift" then
		local color = if entry.color then Theme.rgb(entry.color) else C.strange
		self:chip("GIFT " .. string.upper(entry.title or ""), color, entry.title, entry.text)
		self:note(Format.escape(entry.text or ""), color)
	elseif kind == "renown" then
		local color = if entry.color then Theme.rgb(entry.color) else C.accentHi
		self:chip("RENOWN " .. string.upper(entry.title or ""), color, entry.title, entry.text)
		self:note(Format.escape(entry.text or ""), color)
	elseif kind == "feat" then
		-- (v0.13) a feat earned, in its tier's color
		local color = if entry.color then Theme.rgb(entry.color) else C.accentHi
		self:chip("FEAT " .. string.upper(entry.title or ""), color, entry.title, entry.text)
	elseif kind == "episodeEnd" then
		local color = if entry.color then Theme.rgb(entry.color) else C.strange
		self:chip((if Theme.isHunter() then "STORY " else "EPISODE ") .. string.upper(entry.title or ""), color, entry.title, entry.text)
		self:note(Format.escape(entry.text or ""), color)
	elseif kind == "phase" then
		local color = if entry.color then Theme.rgb(entry.color) else C.strange
		self:note("A NEW PART OF LIFE: " .. string.upper(Format.escape(entry.title or "")), color)
		if entry.text and entry.text ~= "" then
			self:say(Format.escape(entry.text))
		end
	elseif kind == "crisis" then
		self:note("A HARD YEAR: " .. string.upper(Format.escape(entry.title or "")), C.crimsonHi)
	elseif kind == "friend" then
		self:note(Format.color(string.upper(Format.escape(entry.name or "A friend")), C.strange) .. " " .. Format.escape(entry.text or ""), C.sub)
	elseif kind == "dialogue" then
		self:say("<b>" .. string.upper(Format.escape(entry.who or "")) .. "</b> <i>" .. Format.escape(entry.text or "") .. "</i>")
	else
		-- log, summary: the words, and what changed
		if entry.text and entry.text ~= "" then
			self:say(Format.escape(entry.text))
		end
		if entry.deltas then
			-- (a card and what came with it: one number for each stat, "+4 LCK", never "+2 LCK +2 LCK")
			self.sum = self.sum or {}
			for key, d in entry.deltas do
				self.sum[key] = if type(d) == "number" and type(self.sum[key]) == "number" then self.sum[key] + d else d
			end
			for _, c in self.changes or {} do
				c:Destroy()
			end
			self.changes = {}
			self.order = Feed.deltaChips(self.chips, self.sum, self.info, self.order, self.changes)
			self.chips.Visible = true
		end
	end
end

-- which entries land on the card before them
Feed.ATTACH = { log = true, clash = true, learned = true, renown = true, gift = true, school = true, rep = true, system = true, world = true, friend = true, dialogue = true, summary = true, feat = true, episodeEnd = true, phase = true }

return Feed
