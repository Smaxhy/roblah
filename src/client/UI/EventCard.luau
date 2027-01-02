--[[
	Event card, styled as an incident report: a tone band across the top,
	the event on paper, and choices. Clash choices open an approach picker
	(Steady / Reckless / Careful) with the odds for each.
	EventCard.show(ctx, layer, pending, onChoose(index, approachId?)) -> close()
]]

local Theme = require(script.Parent.Theme)
local Layers = require(script.Parent:WaitForChild("Layers")) :: any -- (one window at a time)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Format = require(script.Parent.Format)
local AvatarView = require(script.Parent.AvatarView)
local Emblem = require(script.Parent.Emblem)
local Tip = require(script.Parent.Tip)
local Keys = require(script.Parent.Keys)
local Feed = require(script.Parent.Feed)
local HunterUi = require(script.Parent.HunterUi)
local LifePage = require(script.Parent.LifePage)
local SpecialCard = require(script.Parent.SpecialCard)
local PlayedCard = require(script.Parent.PlayedCard)

-- the scene illustration module (client/SceneArt); optional, loaded once
local sceneArt = nil
local function getSceneArt()
	if sceneArt == nil then
		sceneArt = false
		local mod = script.Parent.Parent:FindFirstChild("SceneArt")
		if mod then
			local ok, m = pcall(require, mod)
			if ok and type(m) == "table" and m.draw then
				sceneArt = m
			end
		end
	end
	return sceneArt or nil
end

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local EventCard = {}

local function oddsWord(p: number): string
	if p >= 0.8 then
		return "Strong odds"
	elseif p >= 0.55 then
		return "Good odds"
	elseif p >= 0.35 then
		return "Even odds"
	elseif p >= 0.15 then
		return "Poor odds"
	end
	return "Long odds"
end
EventCard.oddsWord = oddsWord

-- The short line under a risky choice: what it tests and the odds.
function EventCard.oddsLine(clash): string
	if not clash then
		return ""
	end
	local statName: string = tostring(clash.statName or "")
	local what: string = if clash.fight then "Fight (" .. statName .. ")" else statName .. " check"
	return string.format("%s  ·  %s  ·  %d%%", what, oddsWord(clash.odds), math.floor(clash.odds * 100 + 0.5))
end

-- hint: the choice's own hint text, if any. When it already says what kind of
-- clash this is, the odds line doesn't repeat it.
function EventCard.clashLine(clash, hint: string?): string
	if not clash then
		return ""
	end
	local p, f = clash.player, clash.foe
	local named = hint ~= nil and string.find(string.lower(hint), "clash", 1, true) ~= nil
	return string.format(
		"%s%s (~%d%%)\nYou: %d coin%s, %d +%d per heads  ·  %s: %d coin%s, %d +%d",
		if named then "" else clash.statName .. " clash  ·  ",
		oddsWord(clash.odds),
		math.floor(clash.odds * 100 + 0.5),
		p.coins,
		if p.coins == 1 then "" else "s",
		p.base,
		p.coinPower,
		Format.escape(f.name),
		f.coins,
		if f.coins == 1 then "" else "s",
		f.base,
		f.coinPower
	)
end

-- The opening of a long text: whole sentences up to about `limit` characters.
-- "+2 STR +40 Ahn" in green / "-8 HP -4 SAN" in red; things that aren't numbers (a trait, a
-- job, someone's standing with you) come as plain words. `lead` is the word in front:
-- "WIN", "LOSE", "GIVES"; nil leaves it off.
local GOOD, STRANGE = Theme.tint.green, Theme.dim.violet
-- a chip's tone, as a color that reads on paper (on a dark card, Theme.flags.darkCards, the
-- palette's own bright tones)
local PAPER_TONE = { good = GOOD, money = GOOD, bad = C.crimson, mixed = Theme.tint.gold, strange = STRANGE, plain = C.inkSub }
local function paperTone(tone: string?): Color3
	if Theme.flags.darkCards then
		local dark = { good = C.good, money = C.money, bad = C.bad, mixed = C.money:Lerp(C.bad, 0.35), strange = C.strange, plain = C.inkSub }
		return dark[tone or "plain"] or C.inkSub
	end
	return PAPER_TONE[tone or "plain"] or C.inkSub
end
EventCard.paperTone = paperTone
-- what reads on a card's band and on its dark dialogue box (light on dark in every style)
local function onBand(): Color3
	return if Theme.flags.darkCards then C.text else C.paperHi
end
function EventCard.stakesText(ctx, list, lead: string?): string
	local parts = {}
	for _, s in list or {} do
		local text, tone = Format.stakeChip(ctx.info, s)
		table.insert(parts, Format.color(Format.escape(text), paperTone(tone)))
	end
	if #parts == 0 then
		return ""
	end
	return (if lead then Format.color(lead .. " ", C.inkSub) else "") .. table.concat(parts, " ")
end
function EventCard.stakesLine(ctx, list, good: boolean): string
	return EventCard.stakesText(ctx, list, if good then "WIN" else "LOSE")
end

-- who moves first in a fight, in a sentence (clash.first, from Speed)
function EventCard.firstLine(clash): string?
	if not (clash and clash.fight and clash.player and clash.foe and clash.player.speed and clash.foe.speed) then
		return nil
	end
	local mine, theirs = clash.player.speed, clash.foe.speed
	if clash.first == "player" then
		return string.format("You're faster (Speed %d to %d): you strike first, before the clashing starts.", mine, theirs)
	elseif clash.first == "foe" then
		return string.format("They're faster (Speed %d to your %d): they strike first, and you have to clash for everything.", theirs, mine)
	end
	return string.format("Evenly quick (Speed %d to %d): nobody gets a free strike.", mine, theirs)
end

-- (the Hunter style) the opening of a scene for a young player: whole sentences up to about
-- `limit` characters; a first sentence longer than that alone (up to half as long again), or cut
-- at a word with an ellipsis. A text not much longer than the limit is shown whole.
function EventCard.opening(text: string, limit: number): string
	if #text <= limit + 20 then
		return text
	end
	local cut, first, i = 0, nil, 1
	while true do
		local s, e = string.find(text, "[.!?][\"']?%s", i)
		if not s then
			break
		end
		first = first or e
		if e > limit then
			break
		end
		cut, i = e, e + 1
	end
	if cut >= 20 then
		return (string.gsub(string.sub(text, 1, cut), "%s+$", ""))
	end
	if first and first <= limit * 1.5 then
		return (string.gsub(string.sub(text, 1, first), "%s+$", ""))
	end
	-- (one long sentence: cut at a word, the dots say there's more)
	local stop = limit
	while stop > limit * 0.6 and string.sub(text, stop, stop) ~= " " do
		stop -= 1
	end
	return (string.gsub(string.sub(text, 1, stop), "[%s,;:%-]+$", "")) .. "…"
end

function EventCard.shorten(text: string, limit: number): string
	if #text <= limit + 30 then
		return text
	end
	local cut = 0
	local i = 1
	while true do
		local s, e = string.find(text, "[.!?][\"']?%s", i)
		if not s or e > limit then
			break
		end
		cut = e
		i = e + 1
	end
	if cut < 60 then
		return text
	end
	return (string.gsub(string.sub(text, 1, cut), "%s+$", "")) .. " …"
end

-- (read when a card is shown: the palette is the game's by then)
local function tones()
	local dark = Theme.flags.darkCards
	return {
		danger = { band = if dark then C.crimsonLo else C.crimson, label = "Incident report", stamp = "Danger" },
		strange = { band = Theme.dim.teal, label = "Unexplained" },
		linked = { band = Theme.dim.teal, label = "Linked life" },
		default = { band = if dark then C.panelHi else C.ink, label = "Report" },
	}
end

-- Row of three approach buttons for a clash choice.
-- odds as a color that reads on paper
local function oddsColor(p: number): Color3
	if Theme.flags.darkCards then
		return if p >= 0.6 then C.good elseif p >= 0.35 then C.money else C.bad
	end
	return if p >= 0.6 then GOOD elseif p >= 0.35 then Theme.tint.gold else C.crimson
end

-- a small tag on paper: "+2 STR", "DEATH", "Night Terrors"
local function paperChip(text: string, color: Color3, order: number): TextLabel
	local dark = Theme.flags.darkCards
	return new("TextLabel", {
		Name = "Chip",
		BackgroundColor3 = color,
		BackgroundTransparency = if dark then 0.82 else 0.86,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 0, 0, 17),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = text,
		FontFace = F.displayMed,
		TextSize = if dark then 12 else 12,
		TextColor3 = if dark then color:Lerp(Color3.new(1, 1, 1), 0.2) else color:Lerp(Color3.new(0, 0, 0), 0.25),
		LayoutOrder = order,
		ZIndex = 3,
	}, { Kit.corner(if dark then 4 else 3), Kit.padding(0, 5, 0, 5) })
end

-- what a result gives or takes, as a row of chips with a word in front ("WIN", "LOSE", "GIVES")
local function stakeRow(ctx, parent: Instance, list, lead: string, order: number)
	if not list or #list == 0 then
		return nil
	end
	local row = new("Frame", {
		Name = "Stakes",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		ZIndex = 3,
		Parent = parent,
	}, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), Wraps = true, SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }) })
	new("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 0, 0, 17),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = lead,
		FontFace = F.display,
		TextSize = 12,
		TextColor3 = C.inkSub,
		LayoutOrder = 0,
		ZIndex = 3,
		Parent = row,
	})
	for i, s in list do
		local text, tone = Format.stakeChip(ctx.info, s)
		paperChip(text, paperTone(tone), i).Parent = row
	end
	return row
end

-- (the Hunter style) a choice's result: the first thing it gives as one chip; a fight's win and
-- loss each behind an icon (a tick, a cross), each kept whole (a narrow card puts the loss under
-- the win, never a tick or a cross apart from its chips)
local function hunterStakes(ctx, parent: Instance, choice, order: number)
	local clash = choice.clash
	local row = new("Frame", {
		Name = "Stakes",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		ZIndex = 3,
	}, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), Wraps = true, SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }) })
	local n = 0
	local into: Instance = row
	local function lead(id: string, color: Color3)
		-- (a group of its own: the icon and the chips after it stay on one line)
		n += 1
		-- (as wide as the column, its chips wrapping inside it: a long chip never runs out past the
		-- column into the threat meter beside it, and the loss sits on its own line under the win)
		into = new("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 20),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = n,
			ZIndex = 3,
			Parent = row,
		}, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), Wraps = true, SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }) })
		local mark = Emblem.make(id, 16, color)
		mark.LayoutOrder = 0
		mark.ZIndex = 3
		mark.Parent = into
		Kit.raise(mark, 3)
	end
	local function chips(list, max: number)
		for i, s in list or {} do
			if i > max then
				break
			end
			local text, tone = Format.stakeChip(ctx.info, s)
			n += 1
			local chip = paperChip(text, paperTone(tone), n)
			chip.Size = UDim2.new(0, 0, 0, 20)
			chip.TextSize = 12
			if s.key == "loop" and (s.arrow or 0) ~= 0 then
				-- (which way it moves your life: UI/LifePage)
				local a = LifePage.arrow(chip, s.arrow, s.tone ~= "bad", 5)
				a.AnchorPoint, a.Position = Vector2.new(1, 0.5), UDim2.new(0, -1, 0.5, 0)
				local pad = chip:FindFirstChildOfClass("UIPadding")
				if pad then
					pad.PaddingLeft = UDim.new(0, 18)
				end
			end
			chip.Parent = into
		end
	end
	if clash and clash.fight and choice.stakes then
		if choice.stakes.win and #choice.stakes.win > 0 then
			lead("misc.check", C.good)
			chips(choice.stakes.win, 2)
		end
		if choice.stakes.lose and #choice.stakes.lose > 0 then
			lead("misc.cross", C.bad)
			chips(choice.stakes.lose, 2)
		end
	elseif clash and choice.stakes then
		chips(choice.stakes.win, 1)
	else
		-- (a choice about the life itself trades one side for another: both sides are said)
		local both = false
		for _, s in choice.gains or {} do
			both = both or s.key == "loop"
		end
		chips(choice.gains, if both then 3 else 1)
	end
	if n == 0 then
		row:Destroy()
		return
	end
	row.Parent = parent
end

-- HOW DO YOU FIGHT? One button per way in: the stat it uses, your number, the odds, and how it
-- meets this foe's temper.
local function approachRow(ctx, parent, clash, stakes, order: number, onPick)
	local holder = new("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		Visible = false,
		ZIndex = 2,
		Parent = parent,
	}, { Kit.list(6) })
	-- who you're up against, and what they're weak to
	local temper = clash.temper
	local headText = "HOW DO YOU FIGHT?"
	if temper then
		local tcolor = if temper.color then Theme.rgb(temper.color):Lerp(Color3.new(0, 0, 0), 0.3) else C.inkSub
		headText = string.format(
			'%s <font color="%s">%s</font> %s%s',
			headText,
			Format.hex(tcolor),
			string.upper(Format.escape(temper.name)),
			Format.escape(temper.desc or ""),
			if temper.weakName then " Weak to <b>" .. string.upper(Format.escape(temper.weakName)) .. "</b>." else ""
		)
	end
	Kit.text({ Name = "Temper", Text = headText, FontFace = F.displayMed, TextSize = 12, TextColor3 = C.inkSub, LayoutOrder = 0, ZIndex = 2, Parent = holder })
	local notes = {}
	if clash.first == "player" then
		table.insert(notes, Format.color("You strike first.", GOOD))
	elseif clash.first == "foe" then
		table.insert(notes, Format.color("They strike first.", C.crimson))
	end
	if clash.backer then
		table.insert(notes, Format.color(Format.escape(clash.backer) .. " stands with you: +1 coin.", GOOD))
	end
	local function abil(list)
		local parts = {}
		for _, a in list or {} do
			table.insert(parts, "<b>" .. string.upper(Format.escape(a.name)) .. (if (a.potency or 1) > 1 then " " .. tostring(a.potency) else "") .. "</b>")
		end
		return table.concat(parts, ", ")
	end
	if clash.abilities then
		table.insert(notes, Format.color("You: " .. abil(clash.abilities), GOOD))
	end
	if clash.foeAbilities then
		table.insert(notes, Format.color("They: " .. abil(clash.foeAbilities), C.crimson))
	end
	if #notes > 0 then
		Kit.text({ Name = "First", Text = table.concat(notes, " · "), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.inkSub, LayoutOrder = 0, ZIndex = 2, Parent = holder })
	end
	local list = clash.approaches or {}
	-- on a narrow card (a phone) two to a row, so each has room for its name and its number
	local narrow = Kit.sizeOf(parent).X < 470
	local perRow = if narrow then 2 elseif #list > 4 then math.ceil(#list / 2) else math.max(1, #list)
	local rows = math.ceil(#list / perRow)
	local row = new("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, rows * 74 + (rows - 1) * 6),
		LayoutOrder = 1,
		ZIndex = 2,
		Parent = holder,
	}, {
		new("UIGridLayout", {
			CellSize = UDim2.new(1 / perRow, -6, 0, 74),
			CellPadding = UDim2.fromOffset(6, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for i, a in list do
		local sdef = a.stat and ctx.info.stats.defs[a.stat]
		local base = if a.color then Theme.rgb(a.color) elseif sdef and sdef.color then Theme.rgb(sdef.color) else C.accent
		local btn = new("TextButton", {
			Name = "Approach",
			AutoButtonColor = false,
			BackgroundColor3 = base:Lerp(Color3.new(0, 0, 0), 0.62),
			BorderSizePixel = 0,
			Text = "",
			LayoutOrder = i,
			ZIndex = 2,
			Parent = row,
		}, { Kit.corner(if Theme.flags.glow then 6 else 4), Kit.stroke(base, if a.edge == "advantage" then 2 else 1, if a.edge == "advantage" then 0 else 0.5) })
		btn:SetAttribute("Approach", a.id)
		local restColor = btn.BackgroundColor3
		btn.MouseEnter:Connect(function()
			btn.BackgroundColor3 = base:Lerp(Color3.new(0, 0, 0), 0.45)
		end)
		btn.MouseLeave:Connect(function()
			btn.BackgroundColor3 = restColor
		end)
		-- (UI/Motion) it lifts, squashes and ripples like every button
		Motion.attach(btn, { press = 0.94, ripple = true, sound = if a.edge == "advantage" then "confirm" else nil })
		-- the stat's mark and the way's name
		if a.stat then
			local icon = Emblem.make("stat." .. a.stat, 16)
			icon.Position = UDim2.fromOffset(7, 6)
			icon.ZIndex = 3
			icon.Parent = btn
			Kit.raise(icon, 3)
		end
		new("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(if a.stat then 27 else 8, 5),
			Size = UDim2.new(1, if a.stat then -31 else -12, 0, 18),
			Text = string.upper(a.name),
			FontFace = F.display,
			TextSize = if Theme.flags.darkCards then 12 else 13,
			TextColor3 = onBand(),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 3,
			Parent = btn,
		})
		-- the odds, big
		new("TextLabel", {
			Name = "Odds",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(8, 24),
			Size = UDim2.new(0.5, 0, 0, 24),
			Text = tostring(math.floor(a.odds * 100 + 0.5)) .. "%",
			FontFace = F.mono,
			TextSize = 22,
			TextColor3 = base:Lerp(Color3.new(1, 1, 1), 0.45),
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 3,
			Parent = btn,
		})
		-- your number in that stat
		if a.stat and a.value then
			new("TextLabel", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -8, 0, 28),
				Size = UDim2.new(0.5, -8, 0, 16),
				Text = string.format("%s %d", a.statShort or "", a.value),
				FontFace = F.mono,
				TextSize = 12,
				TextColor3 = onBand(),
				TextTransparency = 0.25,
				TextXAlignment = Enum.TextXAlignment.Right,
				ZIndex = 3,
				Parent = btn,
			})
		end
		-- how it meets this foe, or what it costs
		local tag, tagColor = nil, onBand()
		if a.edge == "advantage" then
			tag, tagColor = "ADVANTAGE", Theme.tint.green
		elseif a.edge == "resisted" then
			tag, tagColor = "RESISTED", Theme.tint.red
		elseif a.sanityCost then
			tag, tagColor = string.format("-%d SANITY", a.sanityCost), Theme.tint.violet
		elseif a.healthCost then
			tag, tagColor = string.format("-%d HEALTH", a.healthCost), Theme.tint.red
		elseif a.natural then
			tag, tagColor = "YOUR NATURE", C.accentHi
		elseif a.short then
			tag = string.upper(a.short)
		end
		if tag then
			new("TextLabel", {
				Name = "Tag",
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 8, 1, -20),
				Size = UDim2.new(1, -16, 0, 14),
				Text = tag,
				FontFace = F.displayMed,
				TextSize = 12,
				TextColor3 = tagColor,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				ZIndex = 3,
				Parent = btn,
			})
		end
		Tip.attach(btn, a.name, a.desc)
		btn.Activated:Connect(function()
			onPick(a.id, btn)
		end)
	end
	-- a way in can pay more or cost less: say what each one changes, in numbers
	if stakes and stakes.approaches then
		local baseWin, baseLose = EventCard.stakesText(ctx, stakes.win), EventCard.stakesText(ctx, stakes.lose)
		local n = 0
		for _, a in list do
			local own = stakes.approaches[a.id]
			if own then
				local w, l = EventCard.stakesText(ctx, own.win), EventCard.stakesText(ctx, own.lose)
				local parts = {}
				if w ~= baseWin and w ~= "" then
					table.insert(parts, Format.color("WIN ", C.inkSub) .. w)
				end
				if l ~= baseLose and l ~= "" then
					table.insert(parts, Format.color("LOSE ", C.inkSub) .. l)
				end
				if #parts > 0 then
					n += 1
					Kit.text({
						Name = "StanceStakes",
						Text = "<b>" .. string.upper(Format.escape(a.name)) .. "</b> " .. table.concat(parts, " · "),
						FontFace = F.uiMedium,
						TextSize = 12,
						TextColor3 = C.inkSub,
						LayoutOrder = 2 + n,
						ZIndex = 2,
						Parent = holder,
					})
				end
			end
		end
	end
	return holder
end

-- One choice on a card: a badge for what it tests, the words, what it gives or risks as
-- chips, and the odds as a number and a meter.
local function choiceButton(ctx, parent: Instance, choice, order: number)
	local clash = choice.clash
	local dark = Theme.flags.darkCards
	local hunter = Theme.isHunter()
	local btn: any = new("TextButton", {
		Name = "Choice",
		AutoButtonColor = false,
		BackgroundColor3 = if dark then (if clash and not Theme.flags.graphite then C.panelHi:Lerp(C.accentLo, 0.25) else C.paperHi) elseif clash then Theme.tint.silver else C.paperHi,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = "",
		-- (tests read a choice's state from this, as they did when the button was its own text)
		TextTransparency = if choice.enabled then 0 else 0.55,
		LayoutOrder = order,
		ZIndex = 2,
		Parent = parent,
	}, {
		Kit.corner(if dark then 8 else 4),
		Kit.stroke(if Theme.flags.graphite then C.strokeHi elseif dark then (if clash then C.accent else C.paperEdge) else (if clash then C.accentLo else C.paperEdge), 1, if Theme.flags.graphite then 0.86 elseif dark then (if clash then 0.55 else 0.35) else 0),
		Kit.padding(if Theme.flags.graphite then 11 else 9, 12, if Theme.flags.graphite then 11 else 9, 12),
	})
	btn:SetAttribute("Label", choice.label)
	btn:SetAttribute("Clash", clash ~= nil)
	local fade = if choice.enabled then 0 else 0.5
	-- a way into a Gate: its edge glows in the colour of how dangerous it is (and breathes)
	local goIn = choice.go == true and clash ~= nil and clash.threat ~= nil
	local threatLevel = if goIn then math.clamp(tonumber(clash.threat.level) or 3, 1, 5) else 0
	local THREAT_COLOR = { C.good or Theme.tint.green, Theme.tint.blue, Theme.tint.gold, Theme.tint.red, Theme.tint.red }
	local threatColor = if goIn then THREAT_COLOR[threatLevel] else nil
	if goIn and choice.enabled then
		local edge0: any = btn:FindFirstChildOfClass("UIStroke")
		if edge0 then
			edge0.Color = threatColor
			edge0.Thickness = 1.6
			edge0.Transparency = 0.1
		end
	end
	-- (UI/Motion) it lifts a little on hover, gives under a press with a ripple, and holds a focus
	-- ring for a pad; one you can't take says "no" when pressed
	if choice.enabled then
		Motion.attach(btn, { press = 0.985, ripple = true })
	else
		btn:SetAttribute("Disabled", true)
	end
	if choice.enabled then
		-- it answers the pointer: lighter paper, a darker edge
		local rest = btn.BackgroundColor3
		local edge: any = btn:FindFirstChildOfClass("UIStroke")
		local restEdge = if edge then edge.Color else C.paperEdge
		local restAlpha = if edge then edge.Transparency else 0
		btn.MouseEnter:Connect(function()
			if dark then
				-- a dark card lights up: a brighter row, the outline in full mana
				Kit.tween(btn, 0.1, { BackgroundColor3 = rest:Lerp(C.accent, 0.12) })
				if edge then
					edge.Color = if goIn then (threatColor :: Color3):Lerp(Color3.new(1, 1, 1), 0.3) else C.accent
					edge.Transparency = if Theme.flags.graphite then 0.2 else 0
				end
				return
			end
			btn.BackgroundColor3 = rest:Lerp(Color3.new(1, 1, 1), 0.35)
			if edge then
				edge.Color = C.ink
			end
		end)
		btn.MouseLeave:Connect(function()
			if dark then
				Kit.tween(btn, 0.12, { BackgroundColor3 = rest })
			else
				btn.BackgroundColor3 = rest
			end
			if edge then
				edge.Color = restEdge
				edge.Transparency = restAlpha
			end
		end)
	end

	-- the badge: the stat this tests, crossed blades for a fight, a plain mark otherwise
	local statKey = if clash and not clash.fight then clash.stat else nil
	-- (the Hunter style: a choice that isn't a check wears the mark of the stat it gives first)
	local gainKey = nil
	if hunter and not clash and choice.gains and choice.gains[1] and ctx.info.stats.defs[choice.gains[1].key or ""] then
		gainKey = choice.gains[1].key
	end
	local sdef = (statKey and ctx.info.stats.defs[statKey]) or (gainKey and ctx.info.stats.defs[gainKey])
	local badgeColor = if clash and clash.fight then C.crimson elseif sdef and sdef.color then Theme.rgb(sdef.color):Lerp(Color3.new(0, 0, 0), 0.25) else C.paperEdge
	if Theme.flags.graphite then
		badgeColor = if clash and clash.fight then C.crimsonLo else C.panelLo
	end
	local badgeSize = if hunter then 36 else 34
	local badge = new("Frame", {
		Name = "Badge",
		BackgroundColor3 = badgeColor,
		BackgroundTransparency = fade,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(badgeSize, badgeSize),
		ZIndex = 3,
		Parent = btn,
	}, { Kit.corner(if Theme.flags.graphite then 8 elseif dark then badgeSize // 2 else 4) })
	if dark and not Theme.flags.graphite then
		Kit.stroke(badgeColor:Lerp(Color3.new(1, 1, 1), 0.3), 1.2, 0.3).Parent = badge
		Kit.gradient(Color3.new(1, 1, 1), Theme.tint.sub, 90).Parent = badge
	end
	if clash or gainKey then
		local id = if clash then (if clash.fight then "misc.fight" else "stat." .. tostring(clash.stat)) else "stat." .. tostring(gainKey)
		-- (graphite: red for a fight; else its stat's own quiet colour, the same as that stat's bar)
		local size = if hunter then 22 else 20
		local icon = if not Theme.flags.graphite
			then Emblem.make(id, size, Color3.new(1, 1, 1), Color3.new(1, 1, 1))
			elseif clash and clash.fight then Emblem.make(id, size, C.crimsonHi, C.crimsonHi)
			else Emblem.life(id, size)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.ZIndex = 4
		icon.Parent = badge
		Kit.raise(icon, 4)
	else
		local chev = Kit.chevron(badge, 18, if dark then C.text else C.ink, "right", 4)
		if fade and fade > 0 then
			for _, d in chev:GetDescendants() do
				if d:IsA("Frame") and d.BackgroundTransparency < 1 then
					d.BackgroundTransparency = fade
				end
			end
		end
	end
	-- (a computer: the number key that takes it, on the badge's corner; EventCard.show numbers them)
	if choice.enabled and hunter and Keys.shown() then
		Keys.cap("", { Name = "KeyCap", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 5, 1, 5), Visible = false, ZIndex = 6, Parent = badge })
	end

	local oddsW = if clash then (if hunter then 64 else 70) else 0
	local midX = badgeSize + 10
	local mid = new("Frame", {
		Name = "Mid",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(midX, 0),
		Size = UDim2.new(1, -midX - oddsW - (if clash then 8 else 0), 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = 3,
		Parent = btn,
	}, { Kit.list(if hunter then 5 else 3) })
	Kit.text({ Name = "Label", Text = Format.escape(choice.label), FontFace = F.uiBold, TextSize = 14, LineHeight = 1.15, TextColor3 = C.ink, TextTransparency = fade, LayoutOrder = 1, ZIndex = 3, Parent = mid })
	if choice.say then
		Kit.text({ Name = "Say", Text = Format.escape(choice.say), FontFace = F.uiMedium, TextSize = 13, LineHeight = 1.1, TextColor3 = C.inkSub, TextTransparency = fade, LayoutOrder = 2, ZIndex = 3, Parent = mid })
	end
	-- what kind of thing this is, in three words (a way into a Gate: GO IN, what's in there, how
	-- many rooms; it's walked into and fought for real)
	if clash then
		local rooms = if type(choice.stages) == "table" then #choice.stages else 0
		-- (a Gate walked in person: its halls by rank, one more in a Red Gate or a Double
		-- Dungeon, then the boss's room; a break is its street, a story Gate its own rooms)
		local gate = ctx.cardGate
		local halls = ctx.info and ctx.info.walkedHalls
		if goIn and gate and type(halls) == "table" and gate.situation ~= "break" and halls[gate.rank] then
			rooms = halls[if gate.kind=="double" then 6 else gate.rank] + 1 + (if gate.situation == "red" or gate.situation == "double" then 1 else 0)
		end
		local kindText = if goIn
			then "GO IN" .. (if clash.foe and clash.foe.name then " · " .. string.upper(clash.foe.name) else "") .. (if rooms > 1 then string.format(" · %d ROOMS", rooms) elseif rooms == 1 then " · ONE ROOM" else "")
			elseif clash.fight
			then "FIGHT" .. (if clash.foe and clash.foe.name then " · " .. string.upper(clash.foe.name) else "")
			else string.upper((sdef and sdef.name) or tostring(clash.stat)) .. " CHECK"
		if sdef and ctx.state and ctx.state.life and ctx.state.life.stats and statKey then
			kindText ..= " · YOU " .. tostring(ctx.state.life.stats[statKey] or 0)
		end
		-- (wraps in its column: a long foe's name never runs under the threat meter beside it)
		-- (the Hunter style leaves it to the icon and the meter: it's on the tip instead)
		if not hunter then
			Kit.caps({ Name = "Kind", Text = kindText, FontFace = F.displayMed, TextSize = 12, TextColor3 = C.inkSub, TextTransparency = fade, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, LayoutOrder = 2, ZIndex = 3, Parent = mid })
		elseif Format.story(choice.hint) == "" then
			Tip.attach(btn, choice.label, string.upper(string.sub(kindText, 1, 1)) .. string.lower(string.sub(kindText, 2)))
		end
	end
	if hunter then
		hunterStakes(ctx, mid, choice, 4)
	elseif choice.stakes and clash then
		stakeRow(ctx, mid, choice.stakes.win, "WIN", 4)
		stakeRow(ctx, mid, choice.stakes.lose, "LOSE", 5)
	elseif choice.gains and #choice.gains > 0 then
		stakeRow(ctx, mid, choice.gains, "GIVES", 4)
	end
	if not choice.enabled and choice.reason then
		Kit.text({ Name = "Reason", Text = Format.escape(choice.reason), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.crimson, LayoutOrder = 6, ZIndex = 3, Parent = mid })
	end
	-- the badge and the label sit level when there's nothing under the label
	local under = 0
	for _, d in mid:GetChildren() do
		if d:IsA("GuiObject") then
			under += 1
		end
	end
	if under == 1 and hunter then
		local label: any = mid:FindFirstChild("Label")
		label.TextYAlignment = Enum.TextYAlignment.Center
		new("UISizeConstraint", { MinSize = Vector2.new(0, badgeSize), Parent = label })
	end
	-- the hint is one hover (or long press) away, not on the card
	if Format.story(choice.hint) ~= "" then
		Tip.attach(btn, choice.label, choice.hint)
	end

	-- a way into a Gate shows how dangerous it is for you (and your party), in a word and five
	-- steps, never a percentage
	-- (the meters fill in as the card opens, each choice a beat after the one above it)
	local fillDelay = 0.22 + order * 0.035
	if goIn then
		local t = clash.threat
		local level = threatLevel
		local color = threatColor :: Color3
		local box = new("Frame", { Name = "Threat", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(oddsW, 48), ZIndex = 3, Parent = btn })
		local threatWord = Kit.caps({ Name = "ThreatWord", Text = string.upper(tostring(t.word or "?")), FontFace = F.display, TextSize = if level == 5 then 14 else 17, TextColor3 = color, TextTransparency = fade, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(1, 0, 0, 22), ZIndex = 3, Parent = box })
		-- (a long word, HOPELESS, comes down a size or two to stay in its box)
		threatWord.TextScaled = true
		new("UITextSizeConstraint", { MaxTextSize = if level == 5 then 14 else 17, MinTextSize = 12, Parent = threatWord })
		local steps = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 6), ZIndex = 3, Parent = box }, { Kit.list(3, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right) })
		for i = 1, 5 do
			local step = new("Frame", { Name = "Step", BackgroundColor3 = if i <= level then color else (if dark then C.panelLo else C.paperEdge), BackgroundTransparency = fade, BorderSizePixel = 0, Size = UDim2.new(0.2, -3, 1, 0), LayoutOrder = i, ZIndex = 4, Parent = steps }, { Kit.corner(3) })
			if i <= level and Motion.level ~= "reduced" then
				-- the lit steps light up one after another
				step.BackgroundTransparency = 1
				Motion.tween(step, 0.18, { BackgroundTransparency = fade }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, fillDelay + i * 0.07)
			end
		end
		-- and the edge breathes in the threat's colour while you decide
		local edge: any = btn:FindFirstChildOfClass("UIStroke")
		if edge and choice.enabled then
			Motion.own(btn, Motion.loop(edge, if level >= 4 then 0.7 else 1.1, { Transparency = 0.65 }, Enum.EasingStyle.Sine))
		end
		Kit.caps({ Name = "ThreatTag", Text = "THREAT", Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 14), TextSize = 12, TextColor3 = C.inkSub, TextTransparency = fade, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3, Parent = box })
		if t.line then
			Tip.attach(box, string.upper(tostring(t.word)), tostring(t.line))
		end
	-- the odds: a number and a meter. A fight shows your best way in.
	elseif clash then
		local p = clash.bestOdds or clash.odds or 0
		local color = oddsColor(p)
		local box = new("Frame", {
			Name = "OddsBox",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.fromOffset(oddsW, 34),
			ZIndex = 3,
			Parent = btn,
		})
		new("TextLabel", {
			Name = "Odds",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 22),
			Text = tostring(math.floor(p * 100 + 0.5)) .. "%",
			FontFace = F.mono,
			TextSize = 22,
			TextColor3 = color,
			TextTransparency = fade,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 3,
			Parent = box,
		})
		local track = new("Frame", { BackgroundColor3 = if dark then C.panelLo else C.paperEdge, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 5), ZIndex = 3, Parent = box }, { Kit.corner(3) })
		local fill = new("Frame", { Name = "Fill", BackgroundColor3 = color, BackgroundTransparency = fade, BorderSizePixel = 0, Size = UDim2.new(0, 0, 1, 0), ZIndex = 4, Parent = track }, { Kit.corner(3) })
		-- (the meter runs up to the odds as the card opens)
		Motion.tween(fill, 0.5, { Size = UDim2.new(math.clamp(p, 0.02, 1), 0, 1, 0) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, fillDelay)
		if hunter then
			-- (the Hunter style: the number and its meter, a little bigger; no words)
			track.Size = UDim2.new(1, 0, 0, 7)
		elseif dark then
			-- the odds in words too: "LONG ODDS" reads faster than 6%
			box.Size = UDim2.fromOffset(oddsW, 48)
			Kit.caps({ Name = "OddsWord", Text = oddsWord(p), Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 14), TextSize = 12, TextColor3 = color, TextTransparency = fade, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3, Parent = box })
		end
	end
	return btn
end

-- pending can also be an expedition stage: pending.band = { label, color } replaces the
-- tone band, pending.step labels the right side, pending.note adds a line under the
-- text, and pending.readOnly (a crewmate, not the captain) turns taps into onSuggest(index).
-- Finale artwork is drawn locally, including on devices without scene assets.
local function lastCall(parent,id)
    local rgb=Color3.fromRGB
    local sea=id:find("ws_isle_")==1
    local gold=rgb(255,204,116)
    local ink=rgb(14,20,40)
    local glow=if sea then rgb(106,246,227) else rgb(241,149,246)
    new("UIGradient",{Rotation=90,Color=ColorSequence.new(ink:Lerp(glow,.08),glow),Parent=parent})
    parent.BackgroundColor3=Color3.new(1,1,1)
    local function bar(x,y,w,h,col,z,angle)
        return new("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(w,h),
            BackgroundColor3=col,Rotation=angle or 0,BorderSizePixel=0,ZIndex=z,Parent=parent})
    end
    local function blink(p)
        if not Kit.effects then return end
        game:GetService("TweenService"):Create(p,TweenInfo.new(.85,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{BackgroundTransparency=.85}):Play()
    end
    if sea then
        local moon=bar(.5,.44,.15,.43,gold,3)
        new("UICorner",{CornerRadius=UDim.new(1,0),Parent=moon})
        bar(.5,.79,1,.48,rgb(18,52,73),4)
        for i=1,16 do
            bar((i*.37)%1,.59+i%6*.062,.03+i%3*.025,.009,glow,5).BackgroundTransparency=.48
        end
        for _,x in {.24,.76} do
            bar(x,.57,.29,.12,ink,6)
            bar(x,.45,.21,.13,ink,6)
            bar(x,.34,.075,.12,ink,6)
            for j=-2,2 do bar(x+j*.037,.45,.019,.04,gold,7) end
            blink(bar(x,.265,.015,.04,glow,7))
            for i=1,4 do
                bar(x,.62+i*.045,.14-i*.02,.012,gold,6).BackgroundTransparency=.12*i
            end
        end
    else
        for i=0,23 do
            local h=.16+(i*17%11)*.033
            bar(i/23,1-h*.5,.046,h,ink,4)
            bar(i/23,1-h+.06,.022,.016,gold,5)
        end
        for i=0,44 do
            local h=.025+.23*math.abs(math.sin(i*.55)*math.cos(i*.23))
            bar(.06+i*.02,.36,.01,h,glow,6)
        end
        for _,x in {.24,.5,.76} do
            local top=bar(x,.36,.085,.095,gold,7)
            blink(top)
            for i=-1,1 do bar(x+i*.034,.29,.017,.145,gold,7,16*i) end
        end
    end
    new("TextLabel",{Text=if sea then "SALTWIND   /   CHANNEL 30" else "OLD CROWNS   /   INCOMING CALL",Font=Enum.Font.GothamBold,
        TextSize=13,TextColor3=glow,BackgroundColor3=ink,BackgroundTransparency=.13,BorderSizePixel=0,
        Position=UDim2.fromScale(0,.79),Size=UDim2.fromScale(1,.21),ZIndex=8,Parent=parent})
end

local function bellReef(banner,id)
	local rgb=Color3.fromRGB
	local dawn=id=="tide_home"
	local glow=if dawn then rgb(255,220,155) else rgb(127,242,224)
	local night=rgb(17,35,59)
	local foam=rgb(220,244,232)
	local function shape(x,y,w,h,col,z,angle,round)
		local f=new("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(w,h),Rotation=angle or 0,BorderSizePixel=0,BackgroundColor3=col,ZIndex=z,Parent=banner})
		if round then new("UICorner",{CornerRadius=UDim.new(1,0),Parent=f}) end
		return f
	end
	local sky=shape(.5,.5,1,1,night,2)
	new("UIGradient",{Color=ColorSequence.new(if dawn then rgb(244,128,100) else rgb(23,38,86),if dawn then rgb(255,225,155) else rgb(57,163,174)),Rotation=90,Parent=sky})
	local moon=shape(.24,.36,.15,.42,glow,3,0,true)
	new("UIAspectRatioConstraint",{AspectRatio=1,Parent=moon})
	for j=1,16 do shape((.13*j)%1,.08+.032*(j*7%13),.005,.014,foam,3) end
	shape(.5,.86,1,.37,rgb(17,73,100),4)
	shape(.81,.69,.37,.19,night,5,-5,true)
	shape(.78,.43,.061,.45,foam,5)
	shape(.78,.44,.062,.12,rgb(194,62,52),6)
	shape(.78,.2,.097,.04,night,6)
	shape(.78,.13,.059,.105,glow,6)
	shape(.78,.072,.088,.035,night,6)
	shape(.6,.16,.31,.059,glow,5,-3).BackgroundTransparency=.52
	for j=1,13 do shape((.19*j)%1,.72+.02*(j*5%13),.035+j%3*.022,.012,if j%3==1 then glow else rgb(56,144,168),6) end
	local x=if id=="tide_tin" then .21 elseif dawn then .65 else .43
	shape(x,.73,.135,.054,foam,7)
	shape(x,.57,.006,.29,night,7)
	for j=1,7 do
		shape(x+.005*j,.41+j*.037,.01*j,.04,glow,7)
		shape(x-.004*j,.49+j*.029,.008*j,.03,foam,7)
	end
end

function EventCard.show(ctx, layer: Instance, pending, onChoose, onSuggest)
	-- A CARD THAT MATTERS (UI/SpecialCard): its own frame, its own light, its own way in
	local special = if pending.band then nil else SpecialCard.of(pending)
	local scrim = Kit.scrim(layer, 1)
	Kit.tween(scrim, 0.25, { BackgroundTransparency = if special then 0.18 else 0.3 })

	local TONES = tones()
	local dark = Theme.flags.darkCards
	local tone = pending.band or TONES[if pending.linked then "linked" else (pending.tone or "default")] or TONES.default
	-- (BitLeveling) a Gate incident: its situation and the reading's rank, from the card's id
	local gate = if Theme.isHunter() then HunterUi.gateInfo(pending.id) else nil
	ctx.cardGate = gate -- (the choices' buttons count a walked Gate's rooms by it)
	local awakenRank = if Theme.isHunter() then HunterUi.awakeningRank(pending.id) else nil
	-- THE THREAD: which part of your life this card belongs to. Its color and its mark are the
	-- band; following one color down the feed is following one story.
	local thread = nil
	if not pending.band and pending.thread then
		-- (Rank Day is written down years before: it isn't something "from before", it is you)
		thread = Feed.thread(if pending.special == "rank" then "self" else pending.thread)
		tone = { band = thread.color:Lerp(Color3.new(0, 0, 0), 0.5), label = thread.label, stamp = tone.stamp }
	end
	if pending.story then
		-- a beat of this life's own story: the band carries its name and its color
		tone = { band = Theme.tone(pending.story.tone):Lerp(Color3.new(0, 0, 0), 0.35), label = "Your story · " .. (pending.story.name or "") }
	end
	-- (v0.13) a card dressed for what it is: an episode, a descent, a facility record...
	local skin = pending.theme and Theme.cardThemes and Theme.cardThemes[pending.theme] or nil
	local episode = pending.episode
	if skin and not pending.story then
		-- (a card that brings its own band, an expedition's stage, keeps its name on it)
		tone = { band = if pending.band and pending.tone == "danger" then tone.band else skin.band, label = if pending.band then tone.label else skin.word, stamp = tone.stamp }
	end
	if episode then
		local ec = if type(episode.color) == "table" then Color3.fromRGB(episode.color[1], episode.color[2], episode.color[3]) else (skin and skin.accent or C.accent)
		tone = { band = (skin and skin.band) or ec:Lerp(Color3.new(0, 0, 0), 0.6), label = (if Theme.isHunter() then "Story · " else "Episode · ") .. (episode.name or ""), stamp = tone.stamp, pips = { step = episode.step or 1, of = episode.of or 1, color = ec } }
	end
	if Theme.flags.graphite then
		-- (docs/GUI.md) one band for every card: graphite, with what it is in words and an icon. Only
		-- danger tints it.
		tone.band = if pending.tone == "danger" then Theme.tint.panelHi else C.panelHi
	end
	if special then
		tone.band = Theme.dim[special.tint] or tone.band
	end
	local card = new("Frame", {
		Name = "EventCard",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.55, 0),
		Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = if skin then skin.paper else C.paper,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = layer,
	}, {
		Kit.corner(if dark then 12 else 2),
		Kit.stroke(if Theme.flags.graphite then C.strokeHi elseif skin then skin.edge else C.paperEdge, if Theme.flags.graphite then 1 elseif dark then 1.5 else 2, if Theme.flags.graphite then 0.72 elseif dark then 0.2 else 0),
		Kit.list(0),
	})
	if dark then
		-- a system window: lit from the top, its edge the color of what it's about
		if not Theme.flags.graphite then
			Kit.gradient(Color3.new(1, 1, 1), Theme.tint.sub, 90).Parent = card
		end
		local edgeColor = if gate then (if gate.kind == "red" then C.crimson elseif gate.kind == "double" then C.strange else Theme.rankColor(gate.rank)) elseif awakenRank then Theme.rankColor(awakenRank) elseif pending.tone == "danger" then C.crimson else nil
		if edgeColor then
			local st = card:FindFirstChildOfClass("UIStroke")
			if st then
				st.Color = edgeColor
				st.Transparency = if Theme.flags.graphite then 0.45 else 0.1
			end
		end
	end
	-- the motif, over the whole card (in Folders, so the card's list layout leaves it alone)
	if skin and not Theme.flags.graphite then
		local motif = skin.motif
		if motif == "gild" then
			Kit.brackets(card, skin.accent, 18, 3, 4)
		elseif motif == "scan" then
			local folder = new("Folder", { Name = "ScanLayer", Parent = card })
			local keys = {}
			for i = 0, 9 do
				table.insert(keys, NumberSequenceKeypoint.new(i / 10, 0.93))
				table.insert(keys, NumberSequenceKeypoint.new(i / 10 + 0.02, 1))
			end
			table.insert(keys, NumberSequenceKeypoint.new(1, 1))
			new("Frame", { Name = "Scan", BackgroundColor3 = skin.edge, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = folder }, {
				new("UIGradient", { Transparency = NumberSequence.new(keys), Rotation = 90 }),
			})
			Kit.brackets(card, skin.accent, 12, 2, 3)
		elseif motif == "depth" then
			local folder = new("Folder", { Name = "DepthLayer", Parent = card })
			local gauge = new("Frame", { Name = "Depth", BackgroundColor3 = skin.band, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -3, 0, 34), Size = UDim2.new(0, 4, 1, -40), ZIndex = 3, Parent = folder }, { Kit.corner(3) })
			new("Frame", { BackgroundColor3 = skin.accent, BorderSizePixel = 0, Size = UDim2.fromScale(1, 0.4), ZIndex = 4, Parent = gauge }, { Kit.corner(3), Kit.gradient(skin.accent, skin.band, 90) })
		elseif motif == "drip" then
			local folder = new("Folder", { Name = "DripLayer", Parent = card })
			new("Frame", { Name = "Drip", BackgroundColor3 = skin.accent, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 3), ZIndex = 3, Parent = folder })
		elseif motif == "haze" then
			local folder = new("Folder", { Name = "HazeLayer", Parent = card })
			new("Frame", { Name = "Haze", BackgroundColor3 = skin.edge, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = folder }, {
				new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.55, 1), NumberSequenceKeypoint.new(1, 0.86) }), Rotation = 90 }),
			})
		end
	end
	-- a rare card: a gold ribbon across its corner (one that matters says it on its roof)
	if pending.rare and not special then
		local folder = new("Folder", { Name = "RareLayer", Parent = card })
		local ribbon = new("Frame", { Name = "Rare", BackgroundColor3 = Theme.tint.gold, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -26, 0, 52), Size = UDim2.fromOffset(110, 20), Rotation = 35, ZIndex = 6, Parent = folder }, {
			Kit.gradient(Theme.tint.gold, Theme.tint.gold, 0),
		})
		Kit.caps({ Text = "RARE", Size = UDim2.fromScale(1, 1), TextSize = 12, FontFace = F.display, TextColor3 = Theme.dim.gold, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 7, Parent = ribbon })
	end
	local scale = new("UIScale", { Parent = card })
	scale.Scale = 0.94

	-- tone band
	if gate then
		tone = {
			band = if gate.kind == "red" then Theme.dim.red elseif gate.kind == "double" then C.panel elseif gate.danger then Theme.tint.panel elseif Theme.flags.graphite then C.panelHi else C.panelHi:Lerp(C.accentLo, 0.35),
			label = gate.word,
			stamp = tone.stamp,
		}
	end
	local band = new("Frame", {
		Name = if dark then "Band" else nil,
		BackgroundColor3 = tone.band,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, if gate then 58 else 30),
		LayoutOrder = 0,
		ZIndex = 2,
		Parent = card,
	}, { Kit.padding(0, 16, 0, 16) })
	if pending.tone == "danger" and not gate and not Theme.flags.graphite then
		Kit.stripes(band, Color3.fromRGB(0, 0, 0), 0.75, 10)
	end
	if dark then
		if not Theme.flags.graphite then
			Kit.gradient(Color3.new(1, 1, 1), Theme.tint.faint, 0).Parent = band
		end
	end
	local labelX = 0
	if gate then
		-- THE GATE: its badge (the reading's rank), what's happening, and the reading in words
		local badge = HunterUi.gateBadge(gate.rank, gate.kind, 42)
		badge.AnchorPoint = Vector2.new(0, 0.5)
		badge.Position = UDim2.new(0, 0, 0.5, 0)
		badge.Parent = band
		Kit.raise(badge, 3)
		local rc = Theme.rankColor(gate.rank)
		local layerW = (layer :: any).AbsoluteSize.X
		local narrowBand = layerW > 0 and layerW < 470
		local word = Kit.caps({ Name = "GateWord", Text = gate.word, Position = UDim2.fromOffset(52, 9), Size = if narrowBand then UDim2.new(1, -52 - 84, 0, 20) else UDim2.new(0.62, -52, 0, 20), FontFace = F.title, TextSize = 17, TextColor3 = C.text, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3, Parent = band })
		word.TextScaled = true
		new("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 12, Parent = word })
		Kit.caps({
			Name = "Reading",
			Text = if gate.kind == "double" then "S-rank enemies • No exit until clear"
				elseif gate.kind == "red" then (if Theme.isHunter() then "No way out until it ends" else "Read as " .. Theme.rankLetters[math.max(1, gate.rank - 1)] .. "-rank · sealed until it ends")
				else gate.letter .. "-rank Gate",
			Position = UDim2.fromOffset(52, 30),
			Size = if narrowBand then UDim2.new(1, -52 - 84, 0, 16) else UDim2.new(0.62, -52, 0, 16),
			FontFace = F.displayMed,
			TextSize = 12,
			TextColor3 = if gate.kind == "red" then C.crimsonHi elseif gate.kind == "double" then C.strange else rc,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 3,
			Parent = band,
		})
		if gate.danger then
			-- a break, a Red Gate, a Double Dungeon: warning stripes along the band's foot
			local layer2 = new("Folder", { Name = "HazardLayer", Parent = card })
			local strip = HunterUi.hazard(layer2, if gate.kind == "double" then C.strange else C.crimson, 7)
			strip.Position = UDim2.fromOffset(0, 51)
			Kit.raise(strip, 4)
		end
		labelX = -1
	end
	if special then
		-- (a rank: its badge is the crest)
		SpecialCard.dress(card, special, {
			badge = if awakenRank then HunterUi.rankBadge(awakenRank, 34) else nil,
			narrow = (layer :: any).AbsoluteSize.X > 0 and (layer :: any).AbsoluteSize.X < 470,
		})
	end
	if awakenRank and not gate and not special then
		local badge = HunterUi.rankBadge(awakenRank, 26)
		badge.AnchorPoint = Vector2.new(0, 0.5)
		badge.Position = UDim2.new(0, -4, 0.5, 0)
		badge.Parent = band
		Kit.raise(badge, 3)
		labelX = 26
	end
	if (thread or pending.story) and not gate then
		local mark = Emblem.make(if pending.story then "thread.story" else (thread :: any).emblem, 16, Color3.new(1, 1, 1), Color3.new(1, 1, 1))
		mark.AnchorPoint = Vector2.new(0, 0.5)
		mark.Position = UDim2.new(0, 0, 0.5, 0)
		mark.ZIndex = 3
		mark.Parent = band
		Kit.raise(mark, 3)
		labelX = 22
	end
	if labelX >= 0 then
		Kit.caps({ Text = tone.label, Position = UDim2.fromOffset(labelX, 0), Size = UDim2.new(0.62, -labelX, 1, 0), FontFace = F.display, TextSize = if dark then 12 else 13, TextColor3 = onBand(), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3, Parent = band })
	end
	-- why this is happening to you is a hover away
	if pending.why then
		Tip.attach(band, tone.label, pending.why)
	end
	local life = ctx.state and ctx.state.life
	if tone.pips then
		-- an episode: how far into it this card is, one pip a card
		local row = new("Frame", { Name = "Pips", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(160, 14), ZIndex = 3, Parent = band }, {
			Kit.list(5, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center),
		})
		local of = math.clamp(tone.pips.of, 1, 8)
		for i = 1, of do
			local on = i <= tone.pips.step
			new("Frame", {
				BackgroundColor3 = if on then tone.pips.color else Color3.new(1, 1, 1),
				BackgroundTransparency = if on then 0 else 0.75,
				BorderSizePixel = 0,
				Size = UDim2.fromOffset(if i == tone.pips.step then 18 else 9, 9),
				LayoutOrder = i,
				ZIndex = 3,
				Parent = row,
			}, { Kit.corner(5) })
		end
		Kit.caps({ Text = string.format("%d / %d", tone.pips.step, tone.pips.of), Size = UDim2.fromOffset(38, 14), TextSize = 12, TextColor3 = onBand(), TextXAlignment = Enum.TextXAlignment.Right, LayoutOrder = 0, ZIndex = 3, Parent = row })
	elseif pending.step then
		Kit.caps({
			Text = pending.step,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.fromScale(0.5, 1),
			TextSize = 12,
			TextColor3 = onBand(),
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 3,
			Parent = band,
		})
	elseif PlayedCard.of(pending) and not gate then
		-- (a card you play says so: TALK, QUICK, LOOK AROUND...)
		Kit.caps({ Name = "PlayWord", Text = PlayedCard.WORDS[pending.play.kind], AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromScale(0.38, 1), FontFace = F.display, TextSize = 12, TextColor3 = if special then SpecialCard.color(special) else C.accentHi, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3, Parent = band })
	elseif life and life.district and not Theme.isHunter() and not (gate and (layer :: any).AbsoluteSize.X > 0 and (layer :: any).AbsoluteSize.X < 470) then
		Kit.caps({
			-- (the Hunter style names the city, not a ward number and a side of a wall)
			Text = if Theme.isHunter() and life.district.name then life.district.name else string.format("%s %d · %s", (ctx.info.city and ctx.info.city.word) or "Ward", life.district.number, life.side.short),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, if gate then 6 else 0),
			Size = UDim2.new(0.38, 0, 0, if gate then 20 else 30),
			TextSize = if dark then 12 else 12,
			TextColor3 = if dark then C.sub else C.paperHi,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 3,
			Parent = band,
		})
	end

	-- the scene, drawn (client/SceneArt), when the event has one
	local art = getSceneArt()
	local sceneBanner: any = nil
	local layerWide = (layer :: any).AbsoluteSize.X
	local narrowCard = layerWide > 0 and layerWide < 470
	local tide=string.sub(pending.id or "",1,5)=="tide_"
	local emergency=string.match(pending.id or "","^ws_isle_") or string.match(pending.id or "","^ws_crown_")
    local finale=emergency and (pending.id:find("_signal") or pending.id:find("_hunt_") or pending.id:find("_risk_") or pending.id:find("_reward") or pending.id:find("_aftermath"))
    if tide or finale or (art and pending.art) then
		local banner = new("Frame", {
			Name = "Scene",
			BackgroundColor3 = if dark then C.shade else C.ink,
			BorderSizePixel = 0,
			-- (the picture gets more of a screen that has the height for it)
			Size = UDim2.new(1, 0, 0, if (layer :: any).AbsoluteSize.Y >= 740 then 164 else 128),
			ClipsDescendants = true,
			LayoutOrder = 0,
			ZIndex = 2,
			Parent = card,
		})
		local seed = 0
		for i = 1, #(pending.id or "") do
			seed = (seed * 31 + string.byte(pending.id, i)) % 100000
		end
		local ok = pcall(function()
			-- (the card itself goes along: a scene kit reads its hour and season from its words)
			if finale then lastCall(banner,pending.id) return end
            if tide then bellReef(banner,pending.id) return end
			-- (a picture you look round in holds still: UI/PlayedLook)
			local still = pending.play ~= nil and pending.play.kind == "look"
			local drawn = art.draw(banner, pending.art, seed, { fade = C.paper, card = { title = pending.title, text = pending.text }, still = still, empty = still, with = pending.with })
			-- a little life in it (a flickering sign, rain, a passing train), unless effects are off
			if drawn and Kit.effects and art.animate then
				art.animate(drawn)
			end
		end)
		if not ok then
			banner:Destroy()
		else
			sceneBanner = banner
			-- (what you'd hear in that place, turned low, for as long as the card is up)
			pcall(function()
				local ambient = script.Parent.Parent:FindFirstChild("AmbientSfx")
				if ambient and pending.art then
					banner.Destroying:Once((require(ambient) :: any).card(pending.art, (pending.title or "") .. " " .. (pending.text or "")))
				end
			end)
		end
	end

	local body = new("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 1,
		ZIndex = 2,
		Parent = card,
	}, { Kit.padding(16, 18, 18, 18), Kit.list(10) })
	if special then
		SpecialCard.wash(body, special)
	end

	if pending.friend then
		-- the linked friend this event is about
		local who = new("Frame", {
			Name = "Friend",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 52),
			LayoutOrder = 0,
			ZIndex = 2,
			Parent = body,
		}, { Kit.list(10, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center) })
		local view = AvatarView.new(ctx, { size = UDim2.fromOffset(48, 52), framing = "portrait", zIndex = 2, order = 1, background = if dark then C.panelLo else C.ink })
		view.frame.Parent = who
		view:set(pending.friend.appearance)
		Kit.text({
			Text = "WITH " .. string.upper(Format.escape(pending.friend.name)),
			FontFace = F.display,
			TextSize = 14,
			TextColor3 = if dark then C.strange else Theme.dim.teal,
			AutomaticSize = Enum.AutomaticSize.XY,
			Size = UDim2.new(0, 0, 0, 0),
			LayoutOrder = 2,
			ZIndex = 2,
			Parent = who,
		})
	end
	-- (a title written mid-sentence, "a B-rank Gate in Seoul", starts with a capital on a card)
	local titleText = tostring(pending.title or "")
	if Theme.isHunter() then
		titleText = string.upper(string.sub(titleText, 1, 1)) .. string.sub(titleText, 2)
	end
	Kit.text({ Name = if dark then "Title" else nil, Text = Format.escape(titleText), FontFace = F.title, TextSize = if dark then 22 else 22, LineHeight = 1.1, TextColor3 = C.ink, LayoutOrder = 1, ZIndex = 2, Parent = body })
	local rule = if special then SpecialCard.color(special) elseif gate then (if gate.kind == "red" then C.crimson elseif gate.kind == "double" then C.strange else Theme.rankColor(gate.rank)) elseif awakenRank then Theme.rankColor(awakenRank) elseif dark and pending.tone ~= "danger" then C.accent else C.crimson
	new("Frame", { Name = if dark then "Rule" else nil, BackgroundColor3 = rule, BorderSizePixel = 0, Size = UDim2.new(0, 40, 0, 3), LayoutOrder = 2, ZIndex = 2, Parent = body }, if dark then { Kit.round() } else nil)
	-- long scenes show their opening; "More" reads the rest
	local full = pending.text or ""
	local short = EventCard.shorten(full, 150)
	if Theme.isHunter() then
		-- (the Hunter style, for young players: about one sentence, MORE for the rest)
		-- (a card that matters is read whole)
		short = if emergency then full else EventCard.opening(full, if special or pending.play then 300 else 120)
	end
	local textLabel = Kit.text({ Name = "EventText", Text = Format.escape(short), FontFace = F.serif, TextSize = if dark then 14 else 17, TextColor3 = if dark then C.text:Lerp(C.sub, 0.25) else C.ink, LineHeight = if dark then 1.25 else 1.2, LayoutOrder = 3, ZIndex = 2, Parent = body })
	if short ~= full then
		-- (a clear pill to tap: MORE opens the rest, LESS puts it away again)
		local more = new("TextButton", {
			Name = "More",
			AutoButtonColor = false,
			BackgroundColor3 = if dark then C.panelHi else C.paperHi,
			BackgroundTransparency = if dark then 0.2 else 0,
			BorderSizePixel = 0,
			Size = UDim2.new(0, 0, 0, 26),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = "MORE",
			FontFace = F.display,
			TextSize = 13,
			TextColor3 = if dark then C.accentHi else C.crimson,
			LayoutOrder = 3,
			ZIndex = 2,
			Parent = body,
		}, { Kit.round(), Kit.padding(0, 12, 0, 12), Kit.stroke(if dark then C.accent else C.paperEdge, 1, 0.4) })
		local opened = false
		local function turn()
			opened = not opened
			textLabel.Text = Format.escape(if opened then full else short)
			more.Text = if opened then "LESS" else "MORE"
		end
		more.Activated:Connect(turn)
		if Kit.thumb() >= 44 then
			-- (a phone: the pill is a little taller, and a thumb's height round it takes the press)
			more.Size = UDim2.new(0, 0, 0, 32)
			local area = new("TextButton", { Name = "MoreArea", Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 40, 0, 44), ZIndex = 3, Parent = more })
			area.Activated:Connect(turn)
		end
	end
	if pending.crew and #pending.crew > 0 then
		-- who's on this run
		local roster = new("Frame", {
			Name = "Crew",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 40),
			LayoutOrder = 3,
			ZIndex = 2,
			Parent = body,
		}, { Kit.list(6, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center) })
		for i, m in pending.crew do
			local view = AvatarView.new(ctx, { size = UDim2.fromOffset(34, 36), framing = "portrait", zIndex = 2, order = i, background = if dark then C.panelLo else C.ink })
			view.frame.Parent = roster
			view:set(m.appearance)
		end
	end
	if pending.note then
		Kit.text({ Text = Format.escape(pending.note), FontFace = F.displayMed, TextSize = 13, TextColor3 = C.crimson, LayoutOrder = 3, ZIndex = 2, Parent = body })
	end

	-- City words in this scene that a new life wouldn't know yet: tap (or hover) to read what they are
	if pending.terms and #pending.terms > 0 then
		local row = new("Frame", {
			Name = "Terms",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 4,
			ZIndex = 2,
			Parent = body,
		}, { Kit.list(6, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center), })
		local wrapList = row:FindFirstChildOfClass("UIListLayout")
		if wrapList then
			wrapList.Wraps = true
		end
		Kit.text({ Text = "WHAT'S THAT?", FontFace = F.display, TextSize = 12, TextColor3 = C.inkSub, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.new(0, 0, 0, 0), LayoutOrder = 0, ZIndex = 2, Parent = row })
		local explain = Kit.text({ Name = "TermText", Text = "", FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.inkSub, Visible = false, LayoutOrder = 4, ZIndex = 2, Parent = body })
		local open = nil
		for i, t in pending.terms do
			local chip = new("TextButton", {
				Name = "Term",
				AutoButtonColor = false,
				BackgroundColor3 = C.paperHi,
				BorderSizePixel = 0,
				Size = UDim2.new(0, 0, 0, if Kit.thumb() >= 44 then 28 else 22),
				AutomaticSize = Enum.AutomaticSize.X,
				Text = string.upper(Format.escape(t.term)),
				FontFace = F.displayMed,
				TextSize = 12,
				TextColor3 = C.ink,
				LayoutOrder = i,
				ZIndex = 2,
				Parent = row,
			}, { Kit.corner(3), Kit.padding(0, 8, 0, 8), Kit.stroke(C.paperEdge, 1, 0) })
			Tip.attach(chip, t.term, t.text)
			local function pressed()
				if open == i then
					open = nil
					explain.Visible = false
				else
					open = i
					explain.Text = "<b>" .. Format.escape(t.term) .. ".</b> " .. Format.escape(t.text or "")
					explain.Visible = true
				end
			end
			chip.Activated:Connect(pressed)
			Kit.reach(chip, 28, pressed)
		end
	end

	local choices = new("Frame", {
		Name = "Choices",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 5,
		ZIndex = 2,
		Parent = body,
	}, { Kit.list(8) })

	-- a talking scene: one line at a time with the speaker's face; the choices come after
	if pending.dialogue and #pending.dialogue > 0 then
		choices.Visible = false
		local box: any = new("TextButton", {
			Name = "Dialogue",
			AutoButtonColor = false,
			BackgroundColor3 = if dark then C.panelLo else C.ink,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 92),
			Text = "",
			LayoutOrder = 4,
			ZIndex = 2,
			Parent = body,
		}, { Kit.corner(if dark then 8 else 2) })
		if dark then
			Kit.stroke(C.accent, 1, 0.6).Parent = box
		end
		local faceHolder = new("Frame", { BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(68, 76), ClipsDescendants = true, ZIndex = 2, Parent = box }, { Kit.corner(3) })
		local nameLabel = new("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(86, 8),
			Size = UDim2.new(1, -96, 0, 18),
			Text = "",
			FontFace = F.display,
			TextSize = 14,
			TextColor3 = C.accentHi,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 3,
			Parent = box,
		})
		local lineLabel = new("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(86, 28),
			Size = UDim2.new(1, -96, 1, -36),
			Text = "",
			TextWrapped = true,
			FontFace = F.serif,
			TextSize = 14,
			TextColor3 = onBand(),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 3,
			Parent = box,
		})
		local hint = new("TextLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -8, 1, -4),
			Size = UDim2.fromOffset(60, 14),
			Text = "TAP",
			FontFace = F.displayMed,
			TextSize = 12,
			TextColor3 = C.faint,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 3,
			Parent = box,
		})
		local face = nil
		local index = 0
		local typing = false
		local fullLine = ""
		local function showLine(i: number)
			local d = pending.dialogue[i]
			index = i
			for _, child in faceHolder:GetChildren() do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
			face = nil
			if d.look then
				face = AvatarView.new(ctx, { size = UDim2.fromScale(1, 1), framing = "portrait", zIndex = 3, background = C.panelLo })
				face.frame.Parent = faceHolder
				face:set({ look = d.look, age = 30, form = "human", sanity = 0 })
			else
				-- no face to draw: a shadow with eyes, or a silhouette
				local eye = if d.creature and d.creature.eye then Theme.rgb(d.creature.eye) else nil
				new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(0.7, 0.5), BackgroundColor3 = C.stroke, BorderSizePixel = 0, ZIndex = 3, Parent = faceHolder }, { Kit.corner(8) })
				new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromScale(0.42, 0.38), BackgroundColor3 = C.stroke, BorderSizePixel = 0, ZIndex = 3, Parent = faceHolder }, { Kit.round() })
				if eye then
					for _, x in { 0.42, 0.58 } do
						new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.36), Size = UDim2.fromOffset(5, 5), BackgroundColor3 = eye, BorderSizePixel = 0, ZIndex = 4, Parent = faceHolder }, { Kit.round() })
					end
				end
			end
			local who = string.upper(d.name or "")
			if d.title and d.title ~= "" then
				who ..= " " .. Format.color(string.upper(d.title), C.faint)
			end
			nameLabel.RichText = true
			nameLabel.Text = who
			nameLabel.TextColor3 = if d.kind == "you" then C.good elseif d.kind == "foe" then C.crimsonHi else C.accentHi
			fullLine = d.line or ""
			-- type it out
			typing = true
			lineLabel.Text = ""
			hint.Text = if i < #pending.dialogue then "TAP" else "TAP: DONE"
			task.spawn(function()
				local n = #fullLine
				local step = math.max(1, math.floor(n / 40))
				for c = 1, n, step do
					if not typing or index ~= i or not lineLabel.Parent then
						return
					end
					lineLabel.Text = string.sub(fullLine, 1, c)
					task.wait(0.02)
				end
				if index == i then
					lineLabel.Text = fullLine
					typing = false
				end
			end)
			if ctx.sfx then
				ctx.sfx("click", { volume = 0.5, pitch = 1.2 })
			end
		end
		local function finish()
			box.Visible = false
			choices.Visible = true
			-- (the choices come up one after another, on the scale each already moves by)
			local n = 0
			for _, child in choices:GetChildren() do
				if child:IsA("GuiObject") and child.Name == "Choice" then
					n += 1
					Motion.enter(child, 0.94)
					Motion.slideIn(child, n * 0.05, 0)
				end
			end
		end
		box.Activated:Connect(function()
			if typing then
				typing = false
				lineLabel.Text = fullLine
				return
			end
			if index < #pending.dialogue then
				showLine(index + 1)
			else
				finish()
			end
		end)
		local skipButton = new("TextButton", {
			Name = "SkipDialogue",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Size = UDim2.new(0, 120, 0, if Kit.thumb() >= 44 then 28 else 18),
			Text = "SKIP TO CHOICES",
			FontFace = F.display,
			TextSize = 12,
			TextColor3 = if dark then C.accentHi else C.crimson,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = 4,
			ZIndex = 2,
			Parent = body,
		})
		local function skipAll()
			typing = false
			skipButton:Destroy()
			finish()
		end
		skipButton.Activated:Connect(skipAll)
		Kit.reach(skipButton, 28, skipAll)
		box:GetPropertyChangedSignal("Visible"):Connect(function()
			if not box.Visible and skipButton.Parent then
				skipButton:Destroy()
			end
		end)
		showLine(1)
	end

	if tone.stamp then
		if gate then
			-- (a Gate's header already says what it is: the danger is a pill under the city's name)
			local pill = new("TextLabel", {
				Name = "Danger",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, 0, 0, 29),
				Size = UDim2.fromOffset(0, 20),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundColor3 = C.crimson,
				BackgroundTransparency = 0.75,
				Text = string.upper(tone.stamp),
				FontFace = F.display,
				TextSize = 12,
				TextColor3 = C.crimsonHi,
				ZIndex = 4,
				Parent = band,
			}, { Kit.round(), Kit.padding(0, 9, 0, 9), Kit.stroke(C.crimsonHi, 1, 0.3) })
			pill:SetAttribute("Stamp", tone.stamp)
		else
			Kit.stamp(card, tone.stamp, C.crimson, { Position = UDim2.new(1, -84, 0, 58), Rotation = 9, TextSize = 17 })
		end
	end

	local closed = false
	local below: any = nil -- (MORE BELOW, and the page it goes down: a card taller than the screen)
	local held = Layers.open(card, { kind = "card", scrim = scrim })
	local function close()
		if closed then
			return
		end
		closed = true
		held.drop()
		if below then
			below:Destroy()
		end
		-- (no longer the card on screen: a new one can be looked for while this one goes)
		card.Name = "EventCardClosing"
		Kit.tween(scrim, 0.2, { BackgroundTransparency = 1 })
		Kit.tween(scale, 0.2, { Scale = 0.96 })
		task.delay(0.2, function()
			pcall(function()
				scrim:Destroy()
				card:Destroy()
			end)
		end)
	end

	-- PRESSING ONE: the others step back into the shade, the one you took holds (lit, a spinner
	-- if the answer is slow) while the answer comes, then the card goes. One press only: a
	-- second, or a press on another choice, does nothing.
	local committed = false
	local allButtons = {}
	local played: any = nil -- (a card you play: UI/PlayedCard)
	local function commit(chosen: GuiObject, index: number, approachId: string?, hands: any?)
		if committed or closed then
			return
		end
		committed = true
		if played then
			pcall(played.stop)
		end
		-- (only looks: nothing in here may keep the answer from going out)
		pcall(function()
		for _, b in allButtons do
			-- (they're not choices any more: nothing should press them again)
			if b.Name == "Choice" then
				b.Name = "ChoiceTaken"
			elseif b.Name == "Approach" then
				b.Name = "ApproachTaken"
			end
			if b ~= chosen then
				Motion.dim(b, true)
			end
		end
		local edge: any = chosen:FindFirstChildOfClass("UIStroke")
		if edge then
			edge.Color = C.accentHi
			edge.Transparency = 0
			edge.Thickness = 2
		end
		Motion.pop(chosen, 1.03)
		end)
		onChoose(index, approachId, hands)
		task.spawn(function()
			local t0 = os.clock()
			task.wait(Motion.time(0.14, true))
			local st = ctx.state
			while st and st.busy and os.clock() - t0 < 2.5 do
				if os.clock() - t0 > 0.3 then
					Motion.setLoading(chosen, true)
				end
				task.wait(0.05)
			end
			close()
		end)
	end

	-- (one that matters waits off the side of the screen while its light comes: nothing on it can be
	-- pressed before it is read, and it is laid out by the time it is shown)
	local waiting = special ~= nil
	local openPicker = nil
	local pressers = {}
	local step: (GuiObject, any) -> ()
	if PlayedCard.of(pending) and not pending.readOnly then
		played = PlayedCard.mount(ctx, {
			body = body, choices = choices, card = card, banner = sceneBanner, narrow = narrowCard, order = 4,
			color = if special then SpecialCard.color(special) else C.accent,
			late = function(from: GuiObject, index: number)
				commit(from, index, nil)
			end,
			hands = function(from: GuiObject, presses: any)
				commit(from, 99, nil, presses)
			end,
			press = function(from: GuiObject, choice: any)
				step(from, choice)
			end,
		}, pending)
		card:SetAttribute("Play", pending.play.kind)
	end
	local function addChoice(i: number, choice: any)
		if played and played.skips(choice) then
			return
		end
		local btn = (played and played.button(choices, choice, i * 2)) or choiceButton(ctx, choices, choice, i * 2)
		table.insert(allButtons, btn)
		if choice.found then
			-- (something you found opened this one)
			local tag = new("TextLabel", { Name = "FoundTag", BackgroundColor3 = Theme.dim.blue, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, Text = "FOUND", FontFace = F.uiBold, TextSize = 12, TextColor3 = C.accentHi, ZIndex = 4, Parent = btn }, { Kit.corner(5), Kit.padding(0, 7, 0, 7) })
			if choice.fresh then
				Motion.pop(tag, 1.2)
			end
		end
		local picker = nil
		if choice.clash and choice.enabled and not choice.battle and choice.clash.approaches and #choice.clash.approaches > 0 then
			picker = approachRow(ctx, choices, choice.clash, choice.stakes, i * 2 + 1, function(approachId, approachButton)
				if not closed then
					commit(approachButton or btn, choice.index, approachId)
				end
			end)
			for _, d in picker:GetDescendants() do
				if d:IsA("GuiButton") and d.Name == "Approach" then
					table.insert(allButtons, d)
				end
			end
		end
		local function press()
			if not choice.enabled or closed or committed then
				return
			end
			if pending.readOnly then
				if onSuggest then
					onSuggest(choice.index)
				end
				return
			end
			if picker then
				if openPicker and openPicker ~= picker then
					openPicker.Visible = false
				end
				picker.Visible = not picker.Visible
				openPicker = if picker.Visible then picker else nil
				-- a phone has no room for the picture and the ways to fight at once
				if narrowCard and sceneBanner and sceneBanner.Parent then
					sceneBanner.Visible = openPicker == nil
				end
			elseif choice.step and ctx.actions and ctx.actions.cardStep then
				step(btn, choice)
			else
				if played then
					played.said(choice)
				end
				commit(btn, choice.index, nil)
			end
		end
		btn.Activated:Connect(press)
		if choice.enabled then
			table.insert(pressers, { btn = btn, press = press })
		end
	end
	-- (a computer) 1, 2, 3...: the choices you can take, top to bottom, as the caps say
	local function numberThem()
		-- (what can be pressed in the picture comes after the choices: UI/PlayedLook)
		for _, it in if played and played.keys then played.keys() else {} do
			table.insert(pressers, it)
		end
		for n, it in pressers do
			local badge = it.btn:FindFirstChild("Badge") or it.btn:FindFirstChild("Face")
			local cap: any = badge and badge:FindFirstChild("KeyCap")
			if cap and n <= 9 then
				cap.Text = tostring(n)
				cap.Visible = true
			end
		end
	end
	local function addAll(list: { any })
		for i, choice in list do
			addChoice(i, choice)
		end
		if played and played.places then
			played.places(choices, 0)
		end
		numberThem()
	end
	addAll(pending.choices)
	-- A STEP of a card that's played: it stays up. What was pressed goes to the server, and what
	-- comes back is what it says and what can be pressed next.
	function step(chosen: GuiObject, choice: any)
		if committed or closed or waiting then
			return
		end
		committed = true
		for _, b in allButtons do
			if b ~= chosen then
				Motion.dim(b, true)
			end
		end
		Motion.pop(chosen, 1.03)
		played.said(choice)
		task.spawn(function()
			local again, over = ctx.actions.cardStep(choice.index)
			if closed or not card.Parent then
				return
			end
			if over then
				-- (it was the last one after all: the next thing is on its way)
				played.stop()
				close()
				return
			end
			-- (no answer: the same things can be pressed again)
			if again then
				pending = again
			end
			-- (if what comes next can't be drawn, the card goes and is asked for again: it stayed, dead)
			local drawn, err = pcall(function()
			for _, b in allButtons do
				b:Destroy()
			end
			for _, b in choices:GetChildren() do
				if b.Name == "Been" then
					b:Destroy()
				end
			end
			table.clear(allButtons)
			table.clear(pressers)
			committed = false
			if not again and played.again then
				played.again()
			end
			if again then
				-- (the scene is set: what's said now is what counts)
				if pending.play.kind == "talk" then
					textLabel.Visible = false
					if narrowCard and sceneBanner and sceneBanner.Parent then
						sceneBanner.Visible = false
					end
				elseif pending.play.kind == "look" and narrowCard then
					textLabel.Visible = false
				end
				played.update(again)
			end
			addAll(pending.choices)
			local n = 0
			for _, b in allButtons do
				if b.Name == "Choice" then
					n += 1
					Motion.slideIn(b, 0.12 + n * 0.05, 10)
				end
			end
			end)
			if not drawn then
				warn("[EventCard] the next step: " .. tostring(err))
				pcall(played.stop)
				close()
				if ctx.actions.showDecision then
					task.defer(ctx.actions.showDecision, true)
				end
			end
		end)
	end
	local keyConn: RBXScriptConnection? = nil
	if #pressers > 0 or played then
		keyConn = game:GetService("UserInputService").InputBegan:Connect(function(input, processed)
			local n = Keys.digit(input)
			if not n or not Keys.free(processed) or closed or committed or waiting or not choices.Visible then
				return
			end
			if not card.Parent then
				if keyConn then
					keyConn:Disconnect()
				end
				return
			end
			local it = pressers[n]
			if it and it.btn.Parent and it.btn.Visible then
				Motion.setPressed(it.btn, true)
				task.delay(0.08, function()
					Motion.setPressed(it.btn, false)
				end)
				it.press()
			end
		end)
		card.Destroying:Connect(function()
			if keyConn then
				keyConn:Disconnect()
			end
			if played then
				played.stop()
			end
		end)
	end
	-- (before 12: whoever doesn't want the childhood goes straight to Rank Day from any of its cards)
	if Theme.isHunter() and not pending.band and life and life.alive ~= false and (life.age or 12) < 12 and ctx.actions and ctx.actions.skipToTwelve then
		local skip = Kit.button({
			name = "SkipTo12",
			text = "SKIP TO 12",
			style = "ghost",
			size = UDim2.new(1, 0, 0, 44),
			textSize = 14,
			zIndex = 3,
			onClick = function()
				if not closed and not committed then
					ctx.actions.skipToTwelve()
				end
			end,
		})
		skip.LayoutOrder = 9
		skip.Parent = body
	end
	-- (the choices come in one after another as the card opens; a talking scene shows them later)
	if choices.Visible and Motion.level ~= "reduced" then
		local n = 0
		for _, b in allButtons do
			if b.Name == "Choice" then
				n += 1
				Motion.slideIn(b, 0.1 + n * 0.06, 14)
			end
		end
	end

	-- (a card taller than the screen even at 85%, a Gate incident on a phone with four ways in,
	-- scrolls instead: it moves into a scrolling frame of its own, top clear of the Roblox bar,
	-- at full size, and the frame goes when the card does)
	local scrollBox: ScrollingFrame? = nil
	local measureBox: (() -> ())? = nil
	local over = if special then SpecialCard.ROOF else 0 -- (what stands on the card's top edge)
	local AWAY = -6000
	local function toScroll(host: GuiObject)
		local inset = (if host.AbsoluteSize.X < 470 then 62 else 16) + over
		local box = new("ScrollingFrame", {
			Name = "CardScroll",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			CanvasSize = UDim2.new(0, 0, 0, 0),
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ScrollBarThickness = 5,
			ScrollBarImageColor3 = C.accentHi,
			ZIndex = card.ZIndex,
			Parent = host,
		}, {
			new("UIPadding", { PaddingTop = UDim.new(0, inset) }),
		})
		scrollBox = box
		-- (how far it goes is measured off the card itself. Roblox's own AutomaticCanvasSize loses count
		-- of a card that is being scaled as it opens: the page ended above the last buttons, and nobody
		-- could go on)
		local ends = 0 -- (where the page ends, in the screen's own pixels)
		local more = Kit.button({
			name = "MoreBelow", text = "MORE BELOW", style = "primary", size = UDim2.fromOffset(168, 44), position = UDim2.new(0.5, 0, 1, -10),
			anchor = Vector2.new(0.5, 1), textSize = 14, zIndex = card.ZIndex + 20,
			onClick = function()
				Kit.tween(box, 0.25, { CanvasPosition = Vector2.new(0, math.max(0, ends - box.AbsoluteSize.Y)) })
			end,
		})
		more.Visible = false
		more.Parent = host
		below = more
		local function measure()
			if closed or not box.Parent then
				return
			end
			-- (a small screen draws everything smaller: k is how much. What is measured is in the screen's own
			-- pixels, what is set is in the page's)
			local k = math.max(0.01, Kit.zoomOf(host))
			local tall = (card :: any).AbsoluteSize.Y / math.clamp(scale.Scale, 0.01, 1)
			local page = inset + tall / k + 72 -- (the last button stands clear of the edge)
			box.CanvasSize = UDim2.fromOffset(0, math.ceil(page))
			ends = page * k
			-- (the choices are under the edge: a button says so, and goes there)
			local left = inset * k + tall - box.AbsoluteSize.Y - box.CanvasPosition.Y
			more.Visible = not waiting and left > 24
		end
		for _, it in { { card, "AbsoluteSize" }, { box, "AbsoluteSize" }, { box, "CanvasPosition" }, { scale, "Scale" } } do
			Kit.onChange(it[1], it[2], measure)
		end
		measureBox = measure
		box.Destroying:Connect(function()
			more:Destroy()
		end)
		card.AnchorPoint = Vector2.new(0.5, 0)
		card.Position = UDim2.new(0.5, if waiting then AWAY else 0, 0, 0)
		card.Parent = box
		card.AncestryChanged:Connect(function()
			if card.Parent ~= box and box.Parent then
				box:Destroy()
			end
		end)
	end
	local function fit(): number
		if scrollBox then
			return 1
		end
		local host: any = card.Parent
		local room = if host and host:IsA("GuiObject") then host.AbsoluteSize.Y - over else 0
		local tall = (card :: any).AbsoluteSize.Y / math.max(scale.Scale, 0.01)
		-- before the card's own height is laid out, a phone card with four ways in or more is
		-- known to be too tall (a Gate incident): it starts in its scrolling frame
		if tall <= 0 and room > 0 and Theme.isHunter() and host.AbsoluteSize.X < 470 then
			local ways = 0
			for _, b in allButtons do
				if b.Name == "Choice" then
					ways += 1
				end
			end
			if ways >= 4 then
				toScroll(host)
				return 1
			end
		end
		if room > 0 and tall * 0.85 > room - 24 and Theme.isHunter() then
			toScroll(host)
			return 1
		end
		if room > 0 and tall > room - 24 then
			return math.clamp((room - 24) / tall, 0.7, 1)
		end
		return 1
	end
	-- where it stands: a little under the middle, but its foot (and its roof) always on the screen
	local function place()
		local host: any = card.Parent
		if scrollBox or not host or not host:IsA("GuiObject") then
			return
		end
		local room, tall, shift = host.AbsoluteSize.Y, (card :: any).AbsoluteSize.Y, 0
		if room > 0 and tall > 0 then
			local top = room * 0.55 - tall / 2
			shift = math.min(0, room - 10 - (top + tall))
			shift = math.max(shift, over + 4 - top)
			shift = if math.abs(shift) < 1 then 0 else math.floor(shift)
		end
		card.Position = UDim2.new(0.5, if waiting then AWAY else 0, 0.55, shift)
	end
	local settled = false
	local function show()
		if not card.Parent then
			return
		end
		waiting = false
		Kit.tween(scale, 0.26, { Scale = fit() }, Enum.EasingStyle.Back)
		if scrollBox then
			card.Position = UDim2.new(0.5, 0, 0, 0)
			if measureBox then
				measureBox()
			end
		else
			place()
		end
		task.delay(0.3, function()
			settled = true
			if card.Parent then
				scale.Scale = fit()
				place()
			end
		end)
	end
	if special then
		place()
		local size = Kit.sizeOf(card)
		local host = Kit.sizeOf(layer)
		-- (whatever happens to its light, the card comes up: it waited off the screen for good when the
		-- light broke, and nothing could be pressed)
		task.delay(2, function()
			if waiting and card.Parent then
				show()
			end
		end)
		local lit, why = pcall(SpecialCard.enter, layer, card, special, {
			key = tostring(pending.id) .. "|" .. tostring(life and life.age),
			width = if size.X > 0 then size.X else host.X - 8,
			height = if size.Y > 60 then math.min(size.Y, host.Y - 24) else host.Y * 0.6,
			position = UDim2.new(0.5, 0, 0.55, 0),
		}, show)
		if not lit then
			warn("[LifeSim] a card's light: " .. tostring(why))
			if waiting then
				show()
			end
		end
	else
		show()
	end
	local cardObject: any = card
	-- (the window got smaller, or a phone was turned: the card fits again)
	local stage: any = card.Parent
	local turned = if scrollBox == nil and stage and stage:IsA("GuiObject") then stage:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if settled and card.Parent and not scrollBox then
			scale.Scale = fit()
			place()
		end
	end) else nil
	card.Destroying:Connect(function()
		if turned then
			turned:Disconnect()
		end
	end)
	cardObject:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if settled and card.Parent then
			local want = fit()
			if math.abs(want - scale.Scale) > 0.02 then
				scale.Scale = want
			end
			place()
		end
	end)
	return close
end

return EventCard
