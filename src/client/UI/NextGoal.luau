--[[
	NEXT GOAL: one clear thing to do now, and why, on the life screen (BitLeveling).
	The words come with the life (Engine/View: life.nextGoal, from Games/BitLeveling/Opening.luau,
	and the server's own look at the account's skill tree): { id, text, why, progress?, reward? }.
		NextGoal.build(hud, ctx, root) -> the strip (Hud:layout places it, under the file card)
		NextGoal.set(hud, goal)         new words; a new goal pulses once; nil hides it
	Tap it for the Goals sheet: today's goals, the mystery, what the last life handed down.
]]

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Emblem = require(script.Parent.Emblem)

local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local NextGoal = {}
NextGoal.HEIGHT = 50
-- on a narrow screen (a phone) the words get lines of their own, so nothing runs into the reward
-- or is cut off: NEXT GOAL and the reward, then the goal, then why (up to two lines)
NextGoal.NARROW_HEIGHT = 84
NextGoal.NARROW_BELOW = 460
local X = 52 -- (where the words start, past the sign)
function NextGoal.heightOf(hud: any): number
	local strip = hud.goalStrip
	return if strip then strip.Size.Y.Offset else NextGoal.HEIGHT
end

-- (docs/GUI.md) a plain graphite strip: the accent on its edge and its label

function NextGoal.build(hud: any, ctx: any, root: Instance): TextButton
	local strip = new("TextButton", {
		Name = "NextGoal",
		AutoButtonColor = false,
		BackgroundColor3 = C.panel,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, NextGoal.HEIGHT),
		Text = "",
		Visible = false,
		ClipsDescendants = true,
		Parent = root,
	}, { Kit.corner(8) })
	Kit.stroke(C.strokeHi, 1, Kit.KEYLINE).Parent = strip
	-- (the title's card: two cut corners, one line of your colour down its side, its light from the right)
	Kit.plate(strip, { color = C.panelHi, tint = C.accent, accent = C.accent, cut = 12 })
	local tile = new("Frame", { Name = "Sign", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 9), Size = UDim2.fromOffset(32, 32), Parent = strip })
	-- (the goal's own colour, the same as its tab's: Theme.part)
	local gold = Theme.part("goals") or C.accent
	local sign = Emblem.life("tab.goals", 24)
	sign.AnchorPoint, sign.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	sign.Parent = tile
	Kit.raise(sign, 3)
	new("TextLabel", {
		Name = "Kicker",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(X, 6),
		Size = UDim2.new(1, -106 - X, 0, 14),
		Text = "NEXT GOAL",
		FontFace = F.display,
		TextSize = 12,
		TextColor3 = gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = strip,
	})
	new("TextLabel", {
		Name = "Goal",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(X + 78, 4),
		Size = UDim2.new(1, -182 - X, 0, 18),
		Text = "",
		FontFace = F.uiBold or F.display,
		TextSize = 14,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = strip,
	})
	new("TextLabel", {
		Name = "Why",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(X, 23),
		Size = UDim2.new(1, -14 - X, 0, 18),
		Text = "",
		FontFace = F.ui,
		TextSize = 12,
		TextColor3 = C.sub,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = strip,
	})
	new("TextLabel", {
		Name = "Reward",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 5),
		Size = UDim2.new(0, 96, 0, 16),
		Text = "",
		FontFace = F.displayMed or F.display,
		TextSize = 12,
		TextColor3 = C.sub,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = strip,
	})
	local track = new("Frame", { Name = "Track", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 3), Visible = false, Parent = strip })
	new("Frame", { Name = "Fill", BackgroundColor3 = C.accent, BorderSizePixel = 0, Size = UDim2.new(0, 0, 1, 0), Parent = track })
	strip.Activated:Connect(function()
		-- (a goal that is one press does it: GET MY LICENCE)
		local act = hud.goalLast and hud.goalLast.action
		if act and ctx.actions and ctx.actions[act] then
			ctx.actions[act]()
		elseif ctx.actions and ctx.actions.openGoals then
			ctx.actions.openGoals()
		end
	end)
	hud.goalStrip = strip
	return strip
end

-- the strip's real width is known now (or changed): lay the words out again if it matters
function NextGoal.refit(hud: any)
	local strip = hud.goalStrip
	if strip and strip.Visible and hud.goalLast and strip.AbsoluteSize.X > 0 and math.abs(strip.AbsoluteSize.X - (hud.goalWidth or 0)) > 1 then
		NextGoal.set(hud, hud.goalLast)
	end
end

function NextGoal.set(hud: any, goal: any)
	local strip = hud.goalStrip
	if not strip then
		return
	end
	local show = type(goal) == "table" and type(goal.text) == "string" and goal.text ~= ""
	if strip.Visible ~= show then
		strip.Visible = show
		if hud.layout then
			hud:layout()
		end
	end
	if not show then
		return
	end
	local label = strip:FindFirstChild("Goal") :: TextLabel
	local why = strip:FindFirstChild("Why") :: TextLabel
	local reward = strip:FindFirstChild("Reward") :: TextLabel
	local track = strip:FindFirstChild("Track") :: Frame
	label.Text = goal.text
	why.Text = goal.why or ""
	reward.Text = if type(goal.reward) == "string" then "REWARD " .. goal.reward else ""
	local kicker = strip:FindFirstChild("Kicker") :: TextLabel
	local width = strip.AbsoluteSize.X
	if width <= 0 and strip.Parent and strip.Parent:IsA("GuiBase2d") then
		width = (strip.Parent :: any).AbsoluteSize.X
	end
	-- (also when the words wouldn't fit one line each: a long reason, a long goal beside its reward)
	local whyWide = #why.Text * 12 * 0.6
	local headWide = X + 78 + #label.Text * 14 * 0.6 + #reward.Text * 7 + 24
	local narrow = width > 0 and (width < NextGoal.NARROW_BELOW or whyWide > width - 14 - X or headWide > width)
	hud.goalLast = goal
	if not hud.goalWatch then
		-- (the strip's width settles after the first layout, and changes with the window)
		hud.goalWatch = strip:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			local w2 = strip.AbsoluteSize.X
			if hud.goalLast and math.abs(w2 - (hud.goalWidth or 0)) > 1 then
				hud.goalWidth = w2
				NextGoal.set(hud, hud.goalLast)
			end
		end)
	end
	hud.goalWidth = strip.AbsoluteSize.X
	if not hud.goalRefit then
		hud.goalRefit = true
		task.delay(0.1, function()
			hud.goalRefit = false
			NextGoal.refit(hud)
		end)
	end
	-- (one line of why takes one line's height; in the middle of the strip, not up against its top)
	local two = narrow and (width <= 0 or whyWide > width - 10 - X)
	kicker.Position, reward.Position = UDim2.fromOffset(X, if narrow then 6 else 9), UDim2.new(1, -10, 0, if narrow then 5 else 8)
	if narrow then
		kicker.Size = UDim2.new(0, 80, 0, 14)
		reward.Size = UDim2.new(1, -110, 0, 16)
		label.Position = UDim2.fromOffset(X, 23)
		label.Size = UDim2.new(1, -10 - X, 0, 18)
		why.Position = UDim2.fromOffset(X, 43)
		why.Size = UDim2.new(1, -10 - X, 0, 32)
		why.TextWrapped = true
		why.TextYAlignment = Enum.TextYAlignment.Top
	else
		kicker.Size = UDim2.fromOffset(80, 14)
		-- (the reward takes the room its words need, and the goal gives way to it)
		local need = math.clamp(#reward.Text * 7 + 8, 96, 240)
		reward.Size = UDim2.new(0, need, 0, 16)
		label.Position = UDim2.fromOffset(X + 78, 7)
		label.Size = UDim2.new(1, if reward.Text ~= "" then -(X + 86 + need) else -(X + 86), 0, 18)
		why.Position = UDim2.fromOffset(X, 26)
		why.Size = UDim2.new(1, -14 - X, 0, 18)
		why.TextWrapped = false
		why.TextYAlignment = Enum.TextYAlignment.Center
	end
	local height = if two then NextGoal.NARROW_HEIGHT elseif narrow then NextGoal.NARROW_HEIGHT - 14 else NextGoal.HEIGHT
	if strip.Size.Y.Offset ~= height then
		strip.Size = UDim2.new(1, 0, 0, height)
		if hud.layout then
			hud:layout()
		end
	end
	-- (something counted, "2 of 3 Gates won": a mark for each, the ones you have lit)
	for _, c in track:GetChildren() do
		if c.Name == "Mark" then
			c:Destroy()
		end
	end
	local have, all = string.match(goal.why or "", "^(%d+) of (%d+) ")
	local fill = track:FindFirstChild("Fill") :: Frame
	local n = tonumber(all) or 0
	fill.Visible = not (n >= 2 and n <= 24)
	local counted = not fill.Visible
	if counted then
		track.Visible = true
		track.Size, track.BackgroundTransparency = UDim2.new(1, 0, 0, 5), 1
		for i = 1, n do
			new("Frame", { Name = "Mark", BackgroundColor3 = if i <= (tonumber(have) or 0) then C.accent else C.panelLo:Lerp(C.strokeHi, 0.2), BorderSizePixel = 0, Position = UDim2.new((i - 1) / n, if i == 1 then 0 else 2, 0, 0), Size = UDim2.new(1 / n, if i == 1 then 0 else -2, 1, 0), Parent = track })
		end
	else
		track.Size, track.BackgroundTransparency = UDim2.new(1, 0, 0, 3), 0
	end
	if counted then
		-- (its marks say it)
	elseif type(goal.progress) == "number" then
		track.Visible = true
		Kit.tween(track:FindFirstChild("Fill") :: Frame, 0.3, { Size = UDim2.new(math.clamp(goal.progress, 0, 1), 0, 1, 0) })
	else
		track.Visible = false
	end
	-- a new goal: one pulse, so the eye finds it
	local key = tostring(goal.id) .. "|" .. goal.text
	if hud.goalKey ~= nil and hud.goalKey ~= key then
		strip.BackgroundColor3 = C.accent
		Kit.tween(strip, 0.8, { BackgroundColor3 = Color3.new(1, 1, 1) })
	end
	hud.goalKey = key
end

return NextGoal
