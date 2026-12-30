--[[
	THE OPENING'S PANELS (BitLeveling): small cards in the screens that already exist.
		OpeningPanel.goals(ctx, content, nextOrder)   the top of the Goals sheet: NEXT GOAL,
		                                              TODAY'S GOALS (3 a day), YOUR MYSTERY and
		                                              FROM YOUR LAST LIFE
		OpeningPanel.death(ctx, scroll, life, order)  the end of a life: STILL OPEN (the story it
		                                              left) and YOUR NEXT LIFE GETS (the keepsake,
		                                              or the mystery handed on)
	The words come from the life (life.nextGoal, life.opening: Games/BitLeveling/Opening.luau) and
	from the profile (ctx.state.dailyGoals: server/Opening.luau). Each part shows only when it
	has something to say.
]]

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Format = require(script.Parent.Format)

local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local OpeningPanel = {}

local GOLD = C.sub -- (a heading is grey: docs/GUI.md)
local MYSTERY = C.sub

local function card(parent: Instance, order: number, _color: Color3, name: string): Frame
	return new("Frame", {
		Name = name,
		BackgroundColor3 = C.panelHi,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		ZIndex = 2,
		Parent = parent,
	}, {
		Kit.corner(8),
		Kit.padding(10, 14, 10, 14),
		Kit.list(4),
	})
end
local function kicker(parent: Instance, text: string, color: Color3, o: number)
	Kit.caps({ Text = text, Size = UDim2.new(1, 0, 0, 14), TextSize = 12, FontFace = F.display, TextColor3 = color, LayoutOrder = o, ZIndex = 3, Parent = parent })
end
local function line(parent: Instance, text: string, o: number, size: number?, color: Color3?, font: any?)
	Kit.text({ Text = Format.escape(text), FontFace = font or F.ui, TextSize = size or 13, TextColor3 = color or C.text, LayoutOrder = o, ZIndex = 3, Parent = parent })
end
local function bar(parent: Instance, p: number, color: Color3, o: number)
	local track = new("Frame", { BackgroundColor3 = C.panel, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 5), LayoutOrder = o, ZIndex = 3, Parent = parent }, { Kit.corner(3) })
	new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.new(math.clamp(p, 0.02, 1), 0, 1, 0), ZIndex = 4, Parent = track }, { Kit.corner(3) })
end

function OpeningPanel.goals(ctx: any, content: Instance, nextOrder: () -> number)
	local life = ctx.state and ctx.state.life
	if not life then
		return
	end
	-- NEXT GOAL: the one card with a line round it
	local goal = life.nextGoal
	if type(goal) == "table" and goal.text then
		Kit.section(content, "Next goal", nextOrder())
		Kit.deals(content, nextOrder(), { {
			id = "next", title = goal.text, line = goal.why, icon = "act.flag", tint = C.accent, ring = C.accent,
			bar = if type(goal.progress) == "number" then { goal.progress, nil, C.accent } else nil,
			facts = if goal.reward then { { goal.reward, C.good } } else nil,
		} }, { name = "NextGoalCard", cols = 1 })
	end
	-- TODAY'S GOALS (reset every day): each with how far it is, a done one with its mark
	local daily = ctx.state.dailyGoals
	if type(daily) == "table" and type(daily.goals) == "table" and #daily.goals > 0 then
		Kit.section(content, "Today's goals", nextOrder(), if daily.resetIn then "New ones in " .. tostring(daily.resetIn) else nil)
		local cards = {}
		for i, g in daily.goals do
			local need = math.max(1, g.need or 1)
			local have = if g.done then need else math.min(g.have or 0, need)
			table.insert(cards, {
				id = "Daily_" .. i, title = tostring(g.text), icon = if g.done then "misc.check" else "act.star", tint = if g.done then C.good else C.accent,
				bar = { have / need, string.format("%d of %d", have, need), if g.done then C.good else C.accent },
				tag = if g.rewardWord then { tostring(g.rewardWord), C.good } else nil,
			})
		end
		Kit.deals(content, nextOrder(), cards, { name = "DailyGoals", cols = 1, pic = 40 })
		Kit.note(content, daily.bonusWord or "Finish all three for a bonus.", nextOrder())
	end
	-- YOUR MYSTERY
	local op = life.opening
	if type(op) == "table" and op.name then
		local c = card(content, nextOrder(), MYSTERY, "Mystery")
		kicker(c, "Your mystery", MYSTERY, 1)
		line(c, op.name, 2, 17, C.text, F.uiBold)
		if op.tie then
			line(c, op.tie, 3, 12, C.sub, F.serifItalic)
		end
		local step = math.clamp(tonumber(op.step) or 0, 0, 5)
		bar(c, step / 5, MYSTERY, 4)
		if op.done then
			line(c, "Solved." .. (if op.keep then " Your next life gets " .. op.keep.name .. " (" .. op.keep.desc .. ")." else ""), 5, 13, C.good)
		elseif op.nextAge and op.nextAge > (life.age or 0) then
			line(c, string.format("Part %d of 5. The next part comes around age %d.", step + 1, op.nextAge), 5, 13, C.text)
		else
			line(c, string.format("Part %d of 5. The next part is close.", step + 1), 5, 13, C.text)
		end
	end
	-- FROM YOUR LAST LIFE
	local from = type(op) == "table" and op.from or nil
	if type(from) == "table" and from.name then
		local c = card(content, nextOrder(), C.good, "FromLastLife")
		kicker(c, "From your last life", C.good, 1)
		line(c, tostring(from.name) .. (if from.desc then " (" .. from.desc .. ")" else ""), 2, 14, C.text, F.uiBold)
		if from.who then
			line(c, "Handed down from " .. tostring(from.who) .. ".", 3, 12, C.sub)
		end
	end
end

function OpeningPanel.death(_ctx: any, scroll: Instance, life: any, order: number)
	local op = life and life.opening
	local ending = type(op) == "table" and op.ending or nil
	if type(ending) ~= "table" then
		return
	end
	local open, nxt = ending.open or {}, ending.next or {}
	if #open == 0 and #nxt == 0 then
		return
	end
	local c = card(scroll, order, GOLD, "StoryHooks")
	if #open > 0 then
		kicker(c, "Still open", MYSTERY, 1)
		for i, l in open do
			line(c, l, 1 + i, 14, C.text)
		end
	end
	if #nxt > 0 then
		kicker(c, "Your next life gets", GOLD, 20)
		for i, l in nxt do
			line(c, l, 20 + i, 14, C.text, F.uiBold)
		end
	end
end

return OpeningPanel
