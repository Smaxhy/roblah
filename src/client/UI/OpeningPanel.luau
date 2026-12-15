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

local GOLD = Color3.fromRGB(255, 206, 110)
local MYSTERY = Color3.fromRGB(150, 170, 255)

local function card(parent: Instance, order: number, color: Color3, name: string): Frame
	return new("Frame", {
		Name = name,
		BackgroundColor3 = C.panelLo,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		ZIndex = 2,
		Parent = parent,
	}, {
		Kit.corner(6),
		Kit.stroke(color, 1, 0.35),
		Kit.padding(10, 14, 10, 14),
		Kit.list(4),
	})
end
local function kicker(parent: Instance, text: string, color: Color3, o: number)
	Kit.caps({ Text = text, Size = UDim2.new(1, 0, 0, 14), TextSize = 11, FontFace = F.display, TextColor3 = color, LayoutOrder = o, ZIndex = 3, Parent = parent })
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
	-- NEXT GOAL
	local goal = life.nextGoal
	if type(goal) == "table" and goal.text then
		local c = card(content, nextOrder(), GOLD, "NextGoalCard")
		kicker(c, "Next goal", GOLD, 1)
		line(c, goal.text, 2, 17, C.text, F.uiBold)
		if goal.why then
			line(c, goal.why, 3, 13, C.sub)
		end
		if type(goal.progress) == "number" then
			bar(c, goal.progress, GOLD, 4)
		end
		if goal.reward then
			line(c, "Reward: " .. goal.reward, 5, 12, C.good)
		end
	end
	-- TODAY'S GOALS (reset every day)
	local daily = ctx.state.dailyGoals
	if type(daily) == "table" and type(daily.goals) == "table" and #daily.goals > 0 then
		local c = card(content, nextOrder(), C.accentHi, "DailyGoals")
		kicker(c, "Today's goals", C.accentHi, 1)
		for i, g in daily.goals do
			local mark = if g.done then "[done]  " else string.format("%d/%d  ", math.min(g.have or 0, g.need or 1), g.need or 1)
			line(c, mark .. tostring(g.text) .. "   " .. tostring(g.rewardWord or ""), 1 + i, 13, if g.done then C.good else C.text)
		end
		line(c, daily.bonusWord or "Finish all three for a bonus.", 10, 12, C.sub)
		if daily.resetIn then
			line(c, "New goals in " .. tostring(daily.resetIn) .. ".", 11, 11, C.faint)
		end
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
