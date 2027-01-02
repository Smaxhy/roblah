--[[
	DO: what you can do with this year, as tiles instead of a list of paragraphs.

	  THIS YEAR     how many things you can still do
	  WORK          your rank, exactly what the next one is waiting on, and this year's jobs
	  then every kind of activity: an icon, a name, what it gives as chips, the odds if it's a
	  check. What it is in words is a hover (or a long press) away.

	Used by the hub's DO tab on a wide screen and by the Activities sheet on a phone
	(Sheets.activitiesContent calls DoTab.fill).

	The Hunter style (BitLeveling, 50 to 90 things a year): a section per heading that has
	something in it (info.categories, in its order), each a big row with the heading's icon, its
	name and a count of what you can still do. Tap it to open or close it; one is open at first.
	Inside, what's suggested or new first, then what you can do, then the rest; a phone shows the
	first few and SHOW ALL for the others. A tile wears the activity's own icon when there's a
	drawing for it (act.icon), else its heading's (act.emblem).
]]

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Format = require(script.Parent.Format)
local Emblem = require(script.Parent.Emblem)
local Tip = require(script.Parent.Tip)
local Feed = require(script.Parent.Feed)
local Motion = require(script.Parent.Motion)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local DoTab = {}

local TILE_H = 74

local function oddsColor(p: number): Color3
	return if p >= 0.6 then C.good elseif p >= 0.35 then C.accentHi else C.bad
end

local function heading(parent: Instance, text: string, order: number, color: Color3?, right: string?)
	local row = new("Frame", { Name = "Heading", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = order, ZIndex = 2, Parent = parent })
	new("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(0.7, 0, 1, 0),
		Text = string.upper(text),
		FontFace = F.display,
		TextSize = 14,
		TextColor3 = color or C.accentHi,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 2,
		Parent = row,
	})
	if right then
		new("TextLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.new(0.3, 0, 1, 0),
			Text = string.upper(right),
			FontFace = F.displayMed,
			TextSize = 12,
			TextColor3 = C.faint,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 2,
			Parent = row,
		})
	end
	return row
end

local function grid(parent: Instance, order: number, columns: number)
	return new("Frame", {
		Name = "Tiles",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		ZIndex = 2,
		Parent = parent,
	}, {
		new("UIGridLayout", {
			CellSize = UDim2.new(1 / columns, -math.ceil(8 * (columns - 1) / columns), 0, TILE_H),
			CellPadding = UDim2.fromOffset(8, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
end

-- what a list of stakes ({ key, min, max } or { text, tone }) says, as up to `limit` chips
local TONE_COLOR = { good = C.good, bad = C.bad, mixed = C.accentHi, strange = C.strange, money = C.money, plain = C.sub }
local function stakeChips(ctx, list, limit: number)
	local out = {}
	for _, g in list or {} do
		if #out >= limit then
			break
		end
		local text, tone = Format.stakeChip(ctx.info, g)
		table.insert(out, { text = string.upper(text), color = TONE_COLOR[tone] or C.sub })
	end
	return out
end
DoTab.stakeChips = stakeChips

-- the same, as one line of coloured words ("+6~9 BOND  +2 SAN"); "" when there is nothing
function DoTab.stakeText(ctx, list, limit: number?): string
	local parts = {}
	for _, c in stakeChips(ctx, list, limit or 6) do
		table.insert(parts, Format.color(Format.escape(c.text), c.color))
	end
	return table.concat(parts, " ")
end

-- what winning and losing come to, by each way of going in (only the ways that change it)
function DoTab.stanceLines(ctx, clash, stakes): string
	if not (stakes and clash) then
		return ""
	end
	local lines = {}
	local win, lose = DoTab.stakeText(ctx, stakes.win), DoTab.stakeText(ctx, stakes.lose)
	if win ~= "" then
		table.insert(lines, Format.color("WIN ", C.sub) .. win)
	end
	if lose ~= "" then
		table.insert(lines, Format.color("LOSE ", C.sub) .. lose)
	end
	for _, a in clash.approaches or {} do
		local own = stakes.approaches and stakes.approaches[a.id]
		if own then
			local w, l = DoTab.stakeText(ctx, own.win), DoTab.stakeText(ctx, own.lose)
			local parts = {}
			if w ~= win and w ~= "" then
				table.insert(parts, Format.color("WIN ", C.sub) .. w)
			end
			if l ~= lose and l ~= "" then
				table.insert(parts, Format.color("LOSE ", C.sub) .. l)
			end
			if #parts > 0 then
				table.insert(lines, "<b>" .. string.upper(Format.escape(a.name)) .. "</b> " .. table.concat(parts, " · "))
			end
		end
	end
	return table.concat(lines, "\n")
end

-- One tile. opts = { id, name, icon, chips = { { text, color } }, odds, enabled, done, failed,
-- reason, tipBody, accent, onClick }
local function tile(parent: Instance, order: number, opts)
	local enabled = opts.enabled ~= false
	local dim = if enabled then 0 else 0.5
	local btn: any = new("TextButton", {
		Name = opts.id or "Tile",
		AutoButtonColor = false,
		BackgroundColor3 = C.panelHi,
		BackgroundTransparency = if enabled then 0 else 0.55,
		BorderSizePixel = 0,
		Text = "",
		LayoutOrder = order,
		ClipsDescendants = true,
		ZIndex = 2,
		Parent = parent,
	}, { Kit.corner(5) })
	local restColor = if opts.done then C.good elseif opts.failed then C.bad else (opts.accent or C.stroke)
	local restAlpha = if Theme.flags.graphite then (if opts.done or opts.failed then 0.6 else 1) elseif opts.done or opts.failed then 0.2 elseif opts.accent then 0.4 else 0.45
	local stroke = Kit.stroke(restColor, 1, restAlpha)
	stroke.Parent = btn
	-- the icon
	local badge = new("Frame", { BackgroundColor3 = C.panel, BackgroundTransparency = dim, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(30, 30), ZIndex = 2, Parent = btn }, { Kit.corner(5) })
	local icon = Emblem.make(opts.icon or "tab.do", 20, C.accentHi)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.ZIndex = 3
	icon.Parent = badge
	Kit.raise(icon, 3)
	-- the odds, top right (checks and fights)
	local oddsW = 0
	if opts.odds then
		oddsW = 44
		new("TextLabel", {
			Name = "Odds",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -8, 0, 8),
			Size = UDim2.fromOffset(oddsW, 18),
			Text = tostring(math.floor(opts.odds * 100 + 0.5)) .. "%",
			FontFace = F.mono,
			TextSize = 14,
			TextColor3 = oddsColor(opts.odds),
			TextTransparency = dim,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 3,
			Parent = btn,
		})
	end
	-- the name: two lines at most
	new("TextLabel", {
		Name = "Name",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(46, 6),
		Size = UDim2.new(1, -46 - oddsW - 10, 0, 34),
		Text = Format.escape(opts.name or ""),
		FontFace = F.displayMed,
		TextSize = 14,
		TextColor3 = C.text,
		TextTransparency = dim,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 3,
		Parent = btn,
	})
	-- what it gives, or why you can't
	local foot = new("Frame", {
		Name = "Foot",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 8, 1, -25),
		Size = UDim2.new(1, -16, 0, 18),
		ClipsDescendants = true,
		ZIndex = 3,
		Parent = btn,
	}, { Kit.list(4, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center) })
	if opts.done or opts.failed then
		local chip = Feed.chip(if opts.done then "DONE" else "FAILED", if opts.done then C.good else C.bad, 0)
		chip.ZIndex = 3
		chip.Parent = foot
	end
	if not enabled and opts.reason then
		new("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 1, 0),
			Text = Format.escape(opts.reason),
			FontFace = F.uiMedium,
			TextSize = 12,
			TextColor3 = C.faint,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			LayoutOrder = 1,
			ZIndex = 3,
			Parent = foot,
		})
	else
		for i, c in opts.chips or {} do
			local chip = Feed.chip(c.text, c.color, i)
			chip.TextTransparency = dim
			chip.ZIndex = 3
			chip.Parent = foot
		end
	end
	if opts.tipBody and opts.tipBody ~= "" then
		Tip.attach(btn, opts.name, opts.tipBody)
	end
	if enabled and opts.onClick then
		Motion.attach(btn, { press = 0.96 })
		local function over(on: boolean)
			Kit.tween(stroke, 0.1, if on then { Color = C.strokeHi, Transparency = 0.5 } else { Color = restColor, Transparency = restAlpha })
			if not on then
				Kit.tween(btn, 0.1, { BackgroundColor3 = C.panelHi })
			end
		end
		btn.MouseEnter:Connect(function()
			over(true)
		end)
		btn.MouseLeave:Connect(function()
			over(false)
		end)
		btn.SelectionGained:Connect(function()
			over(true)
		end)
		btn.SelectionLost:Connect(function()
			over(false)
		end)
		btn.MouseButton1Down:Connect(function()
			Kit.tween(btn, 0.06, { BackgroundColor3 = C.panelHi:Lerp(Color3.new(1, 1, 1), 0.08) })
		end)
		btn.Activated:Connect(opts.onClick)
	end
	return btn
end
DoTab.tile = tile

-- "How do you fight?": one button per way in, with its odds
function DoTab.pickStance(ctx, title: string, clash, go: (string?) -> (), stakes: any?)
	local list = clash and clash.approaches
	if not list or #list == 0 then
		go(nil)
		return
	end
	local buttons = {}
	for _, a in list do
		table.insert(buttons, {
			label = string.format("%s %d%%", a.name, math.floor(a.odds * 100 + 0.5)),
			style = if a.edge == "advantage" then "primary" elseif a.edge == "resisted" then "danger" else "secondary",
			onClick = function()
				go(a.id)
			end,
		})
	end
	local t = clash.temper
	local text = "How do you go in?"
	if t then
		text = Format.escape(t.name .. ". " .. (t.desc or "") .. (if t.weakName then " Weak to " .. t.weakName .. "." else ""))
	end
	-- what each side brings, and what is at stake
	local function abil(list)
		local parts = {}
		for _, a in list or {} do
			table.insert(parts, string.upper(Format.escape(a.name)) .. (if (a.potency or 1) > 1 then " " .. tostring(a.potency) else ""))
		end
		return table.concat(parts, ", ")
	end
	if clash.abilities then
		text ..= "\n" .. Format.color("You: " .. abil(clash.abilities), C.good)
	end
	if clash.foeAbilities then
		text ..= "\n" .. Format.color("They: " .. abil(clash.foeAbilities), C.bad)
	end
	local lines = DoTab.stanceLines(ctx, clash, stakes)
	if lines ~= "" then
		text ..= "\n\n" .. lines
	end
	ctx.prompt({ title = title, text = text, rich = true, buttons = buttons })
end

-- a requirement on the way to the next rank: green once it's met
local function need(parent: Instance, order: number, label: string, have: number, want: number)
	local met = have >= want
	local chip = Feed.chip(string.format("%s %d/%d", label, math.min(have, math.max(want, have)), want), if met then C.good else C.accentHi, order)
	chip.ZIndex = 3
	chip.Parent = parent
	return chip
end

-- WORK: your rank, what the next one waits on, and this year's jobs
local function drawWork(ctx, content: Instance, life, close: () -> ())
	local career = life.career
	if not career then
		return
	end
	local jobs = life.jobs
	heading(content, if Theme.isHunter() then "Your job" else "Work", 100, C.accentHi, if jobs then jobs.title else nil)
	local card = new("Frame", {
		Name = "Rank",
		BackgroundColor3 = C.panelHi,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 101,
		ZIndex = 2,
		Parent = content,
	}, { Kit.corner(5), Kit.padding(8, 10, 9, 10), Kit.list(5) })
	local top = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 1, ZIndex = 2, Parent = card })
	new("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(0.72, 0, 1, 0),
		Text = string.upper(Format.escape(career.rank or "")),
		FontFace = F.display,
		TextSize = 17,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 3,
		Parent = top,
	})
	new("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.new(0.28, 0, 1, 0),
		Text = Format.money(career.salary or 0, ctx.info),
		FontFace = F.mono,
		TextSize = 13,
		TextColor3 = C.money,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 3,
		Parent = top,
	})
	if career.nextRank then
		local row = new("Frame", {
			Name = "Next",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 2,
			ZIndex = 2,
			Parent = card,
		}, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), Wraps = true, SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }) })
		new("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(0, 0, 0, 18),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = "NEXT " .. string.upper(Format.escape(career.nextRank)),
			FontFace = F.displayMed,
			TextSize = 12,
			TextColor3 = C.sub,
			LayoutOrder = 0,
			ZIndex = 3,
			Parent = row,
		})
		local sdef = ctx.info.stats.defs[career.promoteStat or ""]
		if career.nextAt then
			need(row, 1, (sdef and sdef.short) or "STAT", career.statNow or 0, career.nextAt)
		end
		need(row, 2, "YEARS", career.rankYears or 0, career.yearsNeed or 2)
		if career.jobsNeed then
			need(row, 3, "JOBS", career.jobs or 0, career.jobsNeed)
		end
	else
		Kit.caps({ Text = "The top of the ladder.", TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = 3, Parent = card })
	end
	if not jobs or #jobs.list == 0 then
		return
	end
	local g = new("Frame", {
		Name = "Jobs",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 102,
		ZIndex = 2,
		Parent = content,
	}, { Kit.list(Theme.space.s) })
	for i, job in jobs.list do
		local clash = job.clash
		local chips = {}
		if job.pay and job.pay > 0 then
			table.insert(chips, { text = "+" .. Format.money(job.pay, ctx.info), color = C.money })
		end
		for _, c in stakeChips(ctx, job.stakes and job.stakes.win, 3) do
			if c.text ~= "PAY" and #chips < 3 then
				table.insert(chips, c)
			end
		end
		if job.tier and job.tier > 0 then
			table.insert(chips, { text = "HARD", color = C.bad })
		end
		-- (v0.13) a job's twist: the thing about this one that isn't like the last
		if job.twist and job.twist.name then
			table.insert(chips, 1, { text = string.upper(job.twist.name), color = if job.twist.tone == "bad" then C.bad elseif job.twist.tone == "good" then C.good else C.strange })
			if #chips > 4 then
				table.remove(chips)
			end
		end
		local canDo = not job.done and (life.actionsLeft or 0) > 0 and not life.pending
		local line, more = DoTab.firstLine(job.line)
		DoTab.card(g, i, {
			id = "Job_" .. tostring(job.index),
			name = job.name,
			line = if job.twist and job.twist.line then job.twist.line else line,
			icon = if clash.fight then "misc.fight" else "stat." .. tostring(clash.stat),
			chips = chips,
			odds = clash.bestOdds or clash.odds,
			enabled = canDo or job.done,
			done = job.done and job.won,
			failed = job.done and not job.won,
			reason = if not job.done and (life.actionsLeft or 0) <= 0 then "No actions left this year" else nil,
			tipBody = if job.twist and job.twist.line then job.line elseif more then job.line else nil,
			accent = if job.twist then C.strange else C.accentLo,
			onClick = if canDo
				then function()
					close()
					if clash.fight then
						DoTab.pickStance(ctx, job.name, clash, function(approach)
							ctx.actions.doJob(job.index, approach)
						end, job.stakes)
					else
						ctx.actions.doJob(job.index, nil)
					end
				end
				else nil,
		})
	end
end

-- (the Hunter style) each group's icon, when its activities don't say (act.emblem)
local HEAD_EMBLEM = {
	grow = "stat.strength", life = "tab.people",
	school = "stat.intelligence", training = "stat.strength", hunter = "misc.fight", guild = "tab.crew", work = "tab.work",
	social = "tab.friends", family = "tab.people", hobby = "misc.star", city = "tab.city", health = "stat.health",
}
-- (kept for callers that still set it; every group is open now)
DoTab.open = {}
-- what this life has already been shown, and at which age each entry first showed up: what came
-- in this year reads NEW and goes first (a life's first look marks nothing)
DoTab.seen = { life = nil :: any, at = {} :: { [string]: number } }

local function markNew(life)
	local seen = DoTab.seen
	local first = seen.life ~= life.id
	if first then
		seen.life = life.id
		seen.at = {}
	end
	local fresh = {}
	for _, act in life.activities or {} do
		local at = seen.at[act.id]
		if at == nil then
			at = if first then -1 else (life.age or 0)
			seen.at[act.id] = at
		end
		if at == life.age then
			fresh[act.id] = true
		end
	end
	return fresh
end

local function actIcon(act): string
	if Emblem.has(act.icon) then
		return act.icon
	end
	if act.clash then
		local id = if act.clash.fight then "misc.fight" else "stat." .. tostring(act.clash.stat)
		if Emblem.has(id) then
			return id
		end
	end
	-- the stat it raises most, so a list of cards isn't one icon over and over
	local best, bestKey = 0, nil
	for _, g in act.gains or {} do
		if g.key and (g.max or 0) > best and Emblem.has("stat." .. g.key) then
			best, bestKey = g.max, g.key
		end
	end
	if bestKey then
		return "stat." .. bestKey
	end
	if Emblem.has(act.emblem) then
		return act.emblem
	end
	return "tab.do"
end

-- its colour: the stat it raises most (the same as that stat's bar on the left), or its sign's own, or
-- its group's
local function actTint(act): Color3?
	local best, key = 0, nil
	for _, g in act.gains or {} do
		if g.key and (g.max or 0) > best and Theme.part(g.key) then
			best, key = g.max, g.key
		end
	end
	return Theme.part(key) or Theme.part(act.icon) or Theme.part(act.category)
end

-- the first sentence of a description: the card's one line (the rest is a hover away)
local function firstLine(desc: string?): (string, boolean)
	local s = desc or ""
	local stop = string.find(s, "[%.!?] ")
	if stop and stop < #s then
		return string.sub(s, 1, stop), true
	end
	return s, false
end
DoTab.firstLine = firstLine

-- the group heading: its icon, its name, and how many you can still do
local function groupHead(parent: Instance, order: number, icon: string, name: string, can: number, total: number, tint: Color3?)
	local row = new("Frame", {
		Name = "Group",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 28),
		LayoutOrder = order,
		ZIndex = 2,
		Parent = parent,
	})
	local em = Emblem.make(if Emblem.has(icon) then icon else "tab.do", 20, C.accentHi)
	em.AnchorPoint = Vector2.new(0, 0.5)
	em.Position = UDim2.new(0, 2, 0.5, 0)
	em.ZIndex = 3
	em.Parent = row
	em.Visible = not Theme.flags.graphite
	Kit.raise(em, 3)
	new("TextLabel", {
		Name = "Word",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(if Theme.flags.graphite then 2 else 30, 0),
		Size = UDim2.new(1, -30 - 90, 1, 0),
		Text = string.upper(name),
		FontFace = F.display,
		TextSize = if Theme.flags.graphite then 12 else 14,
		TextColor3 = if Theme.flags.graphite then C.sub:Lerp(tint or C.sub, 0.6) else C.accentHi,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 3,
		Parent = row,
	})
	new("TextLabel", {
		Name = "Count",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.new(0, 90, 1, 0),
		Text = if can > 0 then (tostring(can) .. " TO DO") elseif total > 0 then "ALL DONE" else "",
		FontFace = F.displayMed,
		TextSize = 12,
		TextColor3 = if can > 0 then C.sub else C.faint,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 3,
		Parent = row,
	})
	-- a hairline under the heading
	new("Frame", {
		BackgroundColor3 = C.stroke,
		BackgroundTransparency = if Theme.flags.graphite then 1 else 0.5,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 1),
		ZIndex = 2,
		Parent = row,
	})
	return row
end

--[[
	One DO card, full width, as tall as its words need (nothing is cut off):

	  [icon]  Name of the thing (wraps)                         62%
	          What it is, in one line (wraps)
	          [3 MILLION WON] [+3 STR] [NEW]     <- chips wrap onto a second row if they must

	opts = { id, name, line, tipBody, icon, chips = { { text, color } }, odds, enabled, done,
	failed, reason, accent, tint, onClick }   (tint: its icon's colour; without one, Theme.part's)
]]
local function card(parent: Instance, order: number, opts)
	local SP = Theme.space
	local enabled = opts.enabled ~= false
	local dim = if enabled then 0 else 0.45
	-- (graphite: rows on the panel, no box in a box; the one under your mouse is lit)
	local flat = Theme.flags.graphite == true
	local btn: any = new("TextButton", {
		Name = opts.id or "Card",
		AutoButtonColor = false,
		BackgroundColor3 = C.panelHi,
		BackgroundTransparency = if flat then 1 elseif enabled then 0 else 0.55,
		BorderSizePixel = 0,
		Text = "",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		ZIndex = 2,
		Parent = parent,
	}, { Kit.corner(5), Kit.padding(SP.m, SP.m, SP.m, if flat then SP.xs else SP.m) })
	if flat then
		-- (one line between a thing and the next)
		new("Frame", { Name = "Rule", BackgroundColor3 = C.strokeHi, BackgroundTransparency = 0.88, BorderSizePixel = 0, Position = UDim2.new(0, Kit.PLATE + SP.m, 1, SP.m), Size = UDim2.new(1, -Kit.PLATE, 0, 1), ZIndex = 2, Parent = btn })
	end
	local restColor = if opts.done then C.good elseif opts.failed then C.bad else (opts.accent or C.stroke)
	local restAlpha = if Theme.flags.graphite then 1 elseif opts.done or opts.failed then 0.25 elseif opts.accent then 0.4 else 0.5
	local stroke = Kit.stroke(restColor, 1, restAlpha)
	stroke.Parent = btn
	-- the icon
	-- (flat: on a small plate in its own colour, as in every row: Kit.signPlate)
	local side = if flat then Kit.PLATE else 28
	local badge = new("Frame", {
		Name = "Badge",
		BackgroundColor3 = if flat then C.panelLo:Lerp(opts.tint or Theme.part(opts.icon) or C.accentHi, 0.2) else C.panel,
		BackgroundTransparency = dim,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(side, side),
		ZIndex = 2,
		Parent = btn,
	}, { Kit.corner(if flat then 8 else 5) })
	local icon = Emblem.life(opts.icon or "tab.do", 22, opts.tint)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.ZIndex = 3
	icon.Parent = badge
	Kit.raise(icon, 3)
	-- the odds, top right (checks and fights)
	local rightW = 0
	if opts.odds then
		rightW = 52
		new("TextLabel", {
			Name = "Odds",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.fromOffset(48, 20),
			Text = tostring(math.floor(opts.odds * 100 + 0.5)) .. "%",
			FontFace = F.mono,
			TextSize = 17,
			TextColor3 = oddsColor(opts.odds),
			TextTransparency = dim,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 3,
			Parent = btn,
		})
	end
	if flat and enabled and opts.onClick then
		-- (it is a button: the same chevron every row that leads somewhere has)
		local ch = Kit.chevron(btn, 12, C.faint, "right", 3)
		ch.AnchorPoint, ch.Position = Vector2.new(1, 0.5), UDim2.new(1, 2, 0.5, if opts.odds then 8 else 0)
		rightW = math.max(rightW, 22)
	end
	-- the words: name, one line, chips
	local col = new("Frame", {
		Name = "Words",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(side + SP.m, 0),
		Size = UDim2.new(1, -(side + SP.m) - rightW, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = 2,
		Parent = btn,
	}, { Kit.list(SP.xs) })
	new("TextLabel", {
		Name = "Name",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = Format.escape(opts.name or ""),
		FontFace = F.uiBold,
		TextSize = 14,
		TextColor3 = C.text,
		TextTransparency = dim,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 1,
		ZIndex = 3,
		Parent = col,
	})
	local line = if not enabled and opts.reason then opts.reason else opts.line
	if line and line ~= "" then
		new("TextLabel", {
			Name = "Line",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = Format.escape(line),
			FontFace = F.ui,
			TextSize = 12,
			TextColor3 = if not enabled and opts.reason then C.faint else C.sub,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = 2,
			ZIndex = 3,
			Parent = col,
		})
	end
	local chips = {}
	if opts.done or opts.failed then
		table.insert(chips, { text = if opts.done then "DONE" else "FAILED", color = if opts.done then C.good else C.bad })
	end
	for _, c in opts.chips or {} do
		table.insert(chips, c)
	end
	if #chips > 0 then
		local row = new("Frame", {
			Name = "Chips",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 3,
			ZIndex = 2,
			Parent = col,
		}, {
			new("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, SP.xs),
				Wraps = true,
				SortOrder = Enum.SortOrder.LayoutOrder,
				VerticalAlignment = Enum.VerticalAlignment.Center,
			}),
		})
		for i, c in chips do
			local chip = Feed.chip(c.text, c.color, i)
			chip.Size = UDim2.new(0, 0, 0, 20)
			chip.TextTransparency = dim
			chip.ZIndex = 3
			chip.Parent = row
		end
	end
	if opts.tipBody and opts.tipBody ~= "" then
		Tip.attach(btn, opts.name, opts.tipBody)
	end
	if flat and enabled and opts.onClick then
		Motion.attach(btn, { press = 0.98 })
		Kit.lit(btn)
		btn.Activated:Connect(opts.onClick)
	elseif enabled and opts.onClick then
		Motion.attach(btn, { press = 0.97 })
		btn.MouseEnter:Connect(function()
			Kit.tween(stroke, 0.1, { Color = C.strokeHi, Transparency = 0.5 })
		end)
		btn.MouseLeave:Connect(function()
			Kit.tween(stroke, 0.1, { Color = restColor, Transparency = restAlpha })
			Kit.tween(btn, 0.1, { BackgroundColor3 = C.panelHi })
		end)
		btn.MouseButton1Down:Connect(function()
			Kit.tween(btn, 0.06, { BackgroundColor3 = C.panelHi:Lerp(Color3.new(1, 1, 1), 0.08) })
		end)
		btn.Activated:Connect(opts.onClick)
	end
	return btn
end
DoTab.card = card

local function actCard(ctx, parent: Instance, order: number, act, run: (any) -> (), fresh: boolean?)
	-- the price first, then what it gives, then NEW
	local chips = {}
	if act.cost and act.cost > 0 then
		table.insert(chips, { text = string.upper(Format.money(act.cost, ctx.info)), color = C.money })
	elseif act.paid then
		table.insert(chips, { text = string.upper(act.paid), color = C.good })
	end
	for _, c in stakeChips(ctx, act.gains, 3) do
		table.insert(chips, c)
	end
	if fresh and act.enabled ~= false and not act.done then
		table.insert(chips, { text = "NEW", color = C.good })
	end
	local line, more = firstLine(act.desc)
	return card(parent, order, {
		id = "Act_" .. act.id,
		name = act.name,
		line = line,
		tipBody = if more then act.desc else nil,
		icon = actIcon(act),
		tint = actTint(act),
		chips = chips,
		odds = if act.clash then (act.clash.bestOdds or act.clash.odds) else nil,
		enabled = act.enabled,
		done = act.done,
		reason = act.reason,
		onClick = function()
			run(act)
		end,
	})
end

-- (the Hunter style) a few groups, always open, a card per thing; a group of one joins the
-- next one (no lone headings), and a short list has no headings at all
local function drawSections(ctx, content: Instance, life, run: (any) -> ())
	local cats = ctx.info.categories or { order = {} }
	local byCat = {}
	local total = 0
	for i, act in life.activities or {} do
		local cat = act.category or "other"
		byCat[cat] = byCat[cat] or {}
		table.insert(byCat[cat], { act = act, i = i })
		total += 1
	end
	local list, seen = {}, {}
	for _, c in cats.doOrder or cats.order or {} do
		if byCat[c] and not seen[c] then
			seen[c] = true
			table.insert(list, c)
		end
	end
	local rest = {}
	for c in byCat do
		if not seen[c] then
			table.insert(rest, c)
		end
	end
	table.sort(rest)
	for _, c in rest do
		table.insert(list, c)
	end
	-- a lone one joins the group after it (the last one, the group before it)
	if #list > 1 then
		local i = 1
		while i <= #list and #list > 1 do
			local c = list[i]
			if #byCat[c] == 1 then
				local into = list[i + 1] or list[i - 1]
				for _, e in byCat[c] do
					e.i += 10000
					table.insert(byCat[into], e)
				end
				byCat[c] = nil
				table.remove(list, i)
			else
				i += 1
			end
		end
	end
	-- what's new this year first, then what you can do, then the rest
	local fresh = markNew(life)
	local function rank(a): number
		local can = a.enabled ~= false and not a.done
		if can and (fresh[a.id] or a.suggested) then
			return 0
		end
		return if can then 1 else 2
	end
	local headings = total > 4 and #list > 1
	for idx, cat in list do
		local entries = byCat[cat]
		table.sort(entries, function(x, y)
			local rx, ry = rank(x.act), rank(y.act)
			if rx ~= ry then
				return rx < ry
			end
			return x.i < y.i
		end)
		local can = 0
		local icon = HEAD_EMBLEM[cat]
		for _, e in entries do
			if e.act.enabled ~= false and not e.act.done then
				can += 1
			end
			icon = icon or e.act.emblem
		end
		local base = 200 + idx * 10
		local name = (type(cats[cat]) == "string" and cats[cat]) or (type(cats[cat]) == "table" and cats[cat].name) or (string.upper(string.sub(cat, 1, 1)) .. string.sub(cat, 2))
		if headings then
			groupHead(content, base, icon or "tab.do", name, can, #entries, Theme.part(cat))
		end
		local body = new("Frame", {
			Name = "Group_" .. cat,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = base + 1,
			ZIndex = 2,
			Parent = content,
		}, { Kit.list(Theme.space.s) })
		for n, e in entries do
			actCard(ctx, body, n, e.act, run, fresh[e.act.id])
		end
	end
end

-- everything under the counters. `run(act)` does an activity (the caller knows how);
-- `close()` shuts the sheet this is drawn in, if it is one.
function DoTab.fill(ctx, content: Instance, life, run: (any) -> (), close: () -> (), columns: number?)
	local cols = columns or 2
	drawWork(ctx, content, life, close)

	if Theme.isHunter() then
		drawSections(ctx, content, life, run)
		-- (a small child has two things to do: what the next years bring is under them)
		if life.soon and #life.soon > 0 then
			Kit.section(content, "As you grow", 1800)
			for i, s in life.soon do
				Kit.row({ parent = content, name = "Soon_" .. s.id, order = 1800 + i, title = s.name, icon = Emblem.make(s.emblem or "tab.do", 20, C.faint), value = "Age " .. s.at, valueColor = C.sub, enabled = false, height = 46 })
			end
		end
	end
	local cats = ctx.info.categories or { order = {} }
	local orderOf = {}
	for i, c in cats.order do
		orderOf[c] = i
	end
	local grids = {}
	for i, act in (if Theme.isHunter() then {} else life.activities) do
		local cat = act.category or "other"
		local base = 200 + (orderOf[cat] or 9) * 100
		if not grids[cat] then
			heading(content, cats[cat] or "Other", base, if cat == "district" then C.crimsonHi else C.accentHi)
			grids[cat] = grid(content, base + 1, cols)
		end
		local chips = stakeChips(ctx, act.gains, 3)
		if act.cost and act.cost > 0 then
			table.insert(chips, 1, { text = Format.money(act.cost, ctx.info), color = C.accent })
		end
		tile(grids[cat], i, {
			id = "Act_" .. act.id,
			name = act.name,
			icon = act.icon or (if act.clash then (if act.clash.fight then "misc.fight" else "stat." .. tostring(act.clash.stat)) else "tab.do"),
			chips = chips,
			odds = if act.clash then (act.clash.bestOdds or act.clash.odds) else nil,
			enabled = act.enabled,
			done = act.done,
			reason = act.reason,
			tipBody = act.desc,
			onClick = function()
				run(act)
			end,
		})
	end
	-- (v0.13) PLACES YOU KNOW: ways in you've found out in the City (a hatch, a lift, a
	-- letter). Nothing is listed until it's found; a found place can be gone back to.
	-- (a Hunter's Gates are out in the city and on the map: no list of them here)
	if Theme.isHunter() then
		return
	end
	local exps = {}
	for _, ex in life.expeditions or {} do
		if ex.found ~= false then
			table.insert(exps, ex)
		end
	end
	if #(life.expeditions or {}) > 0 then
		heading(content, "Places you know", 1900, C.strange)
	end
	if #exps == 0 and #(life.expeditions or {}) > 0 then
		Kit.text({ Text = "Nowhere yet. Ways in turn up out in the City: a hatch behind a boiler, a lift with one button too many, a letter with an address. When you find one, it's listed here.", FontFace = F.serifItalic, TextSize = 13, TextColor3 = C.faint, LayoutOrder = 1901, ZIndex = 2, Parent = content })
	end
	if #exps > 0 then
		local g = grid(content, 1902, cols)
		for i, ex in exps do
			local chips = { { text = string.upper(ex.purpose or ex.kind or "TRIP"), color = C.strange } }
			if ex.cost and ex.cost > 0 then
				table.insert(chips, { text = Format.money(ex.cost, ctx.info), color = C.accent })
			end
			if (ex.crewMax or 1) > 1 then
				local crewW = string.upper(Theme.word("Crew", "Crew"))
				table.insert(chips, { text = if (ex.crewMin or 1) > 1 then crewW .. " " .. ex.crewMin .. "+" else "SOLO OR " .. crewW, color = C.sub })
			end
			tile(g, i, {
				id = "Exp_" .. tostring(ex.id),
				name = ex.name,
				icon = "tab.crew",
				chips = chips,
				enabled = ex.enabled,
				reason = ex.reason,
				tipBody = ex.desc,
				accent = C.strange,
				onClick = function()
					close()
					ctx.actions.expeditionStart(ex.id)
				end,
			})
		end
	end
end

return DoTab
