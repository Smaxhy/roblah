--[[
	THE FIRST TIME YOU DO SOMETHING (docs/GUI.md): one short line says what to do next and points at
	it. One at a time, never in the way of a press, seen once per account, off in Settings > Tips.

		FirstTips.start({
			facts = () -> { life?, city, gate, near, level, points, window?, busy }   now, a few times a second
			find = (name) -> GuiObject?       the thing on the screen with that name
			seenAt = (GuiObject) -> boolean   it is still on the screen
			key = (action) -> string?         the player's own key for it (nil: a touch screen)
			seen = { [key] = true }           the account's flags
			save = (key) -> ()                a line was seen
			on = () -> boolean                Settings
		})
		FirstTips.step()                      (its own loop calls it; tests call it by hand)

	A line goes when what it asks for is done, by its X, or after a while. The skill tree's own hint
	(ProgressionPanel) is the one for a first point inside the tree.
]]
local Players = game:GetService("Players")

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Motion = require(script.Parent:WaitForChild("Motion"))

local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local FirstTips = {}
FirstTips.HOLD = 22 -- seconds on the screen at most
FirstTips.LEAST = 3 -- shown this long, it counts as seen
FirstTips.GAP = 6 -- between two of them

-- when: now's facts say it is the moment. done: what it asked for has happened.
FirstTips.LIST = {
	{ id = "tipYear", at = { "AgeUp" }, when = function(f)
		return f.life and not f.city and f.life.age < 11
	end, done = function(f, was)
		return f.life and f.life.age > was.life.age
	end, text = function()
		return "Press +1 YEAR to live a year. Then choose what you do."
	end },
	{ id = "tipLicence", at = { "WalkCity" }, when = function(f)
		return f.life and not f.city and f.life.licensed
	end, done = function(f)
		return f.city
	end, text = function()
		return "You're a Hunter now. ENTER CITY to walk the streets and find Gates."
	end },
	{ id = "tipCity", at = { "Corner_life", "Corner_map" }, when = function(f)
		return f.city and not f.gate
	end, done = function(f)
		return f.window == "CityMap"
	end, text = function(key)
		return string.format("MAP%s shows where to go. MY LIFE%s takes you home.", key("map"), key("life"))
	end },
	{ id = "tipGate", at = { "Respond", "Tracker" }, when = function(f)
		return f.city and not f.gate and f.near
	end, done = function(f)
		return f.gate
	end, text = function()
		return "A Gate is close. Walk up to its light and go in. Check its rank first."
	end },
	{ id = "tipFight", at = { "SkillBar", "Attack" }, when = function(f)
		return f.gate and f.fight
	end, text = function(key, touch)
		return if touch then "ATTACK to hit, HEAVY to finish a string. DODGE out of the red marks." else string.format("Left click hits, right click hits hard. Mix them. Dodge%s out of red marks.", key("dodge"))
	end },
	{ id = "tipLevel", at = { "Corner_menu" }, when = function(f)
		return f.city and not f.gate and (f.points or 0) > 0
	end, done = function(f)
		return f.window == "ProgressionPanel" or f.window == "LadderPanel"
	end, text = function(key)
		return string.format("You have a skill point. MENU, then Class and skills%s, to spend it.", key("progress"))
	end },
	-- (Hunter/Crowns: the choice of a class's three ways, and the class trial that opens after it)
	{ id = "tipCrown", at = { "Corner_menu" }, when = function(f)
		return f.city and not f.gate and f.choose
	end, done = function(f)
		return f.window == "ProgressionPanel" or f.window == "LadderPanel"
	end, text = function(key)
		return string.format("Choose your subclass and its Monarch: MENU, then Class and skills%s.", key("progress"))
	end },
	{ id = "tipTrial", at = { "UpgradePrompt" }, when = function(f)
		return f.city and not f.gate and f.trial
	end, done = function(f)
		return f.window == "LadderPanel" or f.gate
	end, text = function()
		return "Your class trial is open. Press here to see it and your class's Monarchs."
	end },
	{ id = "tipForge", at = { "Do" }, inWindow = "Forge", when = function(f)
		return f.window == "Forge"
	end, done = function(f)
		return f.window ~= "Forge"
	end, text = function()
		return "Choose a weapon. The numbers show what it gains. Then press here."
	end },
}

local env: any = nil
local gui: any = nil
local shown: any = nil
local freeAt = 0
FirstTips.current = nil :: string?

local function layer(): any
	if gui and gui.Parent then
		return gui
	end
	gui = new("ScreenGui", { Name = "FirstTips", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 47, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
	return gui
end
local function away(save: boolean?)
	local s = shown
	shown = nil
	FirstTips.current = nil
	if not s then
		return
	end
	freeAt = os.clock() + FirstTips.GAP
	if save then
		env.seen[s.tip.id] = true
		task.spawn(pcall, env.save, s.tip.id)
	end
	pcall(function()
		s.ring:Destroy()
		s.arrow:Destroy()
		Motion.exit(s.plate, 0.96)
	end)
	task.delay(0.15, function()
		pcall(function()
			s.plate:Destroy()
		end)
	end)
end
FirstTips.away = away

local function put(tip: any, target: any, facts: any)
	local g = layer()
	local function key(action: string): string
		local k = env.key and env.key(action)
		return if k and k ~= "" then " [" .. k .. "]" else ""
	end
	local touch = env.key == nil or env.key("life") == nil
	local ring = new("Frame", { Name = "Ring", BackgroundTransparency = 1, ZIndex = 2, Parent = g }, { Kit.corner(10), Kit.stroke(C.accentHi, 2, 0) })
	-- (as tall as its words: one line where the screen is wide, two on a phone)
	local plate = new("Frame", { Name = "Tip", BackgroundColor3 = C.text, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 4, Parent = g }, { Kit.corner(8), Kit.padding(9, 40, 9, 14) })
	new("TextLabel", { Name = "Line", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = tip.text(key, touch), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.displayMed, TextSize = 14, TextColor3 = C.panelLo, ZIndex = 5, Parent = plate })
	local x = new("TextButton", { Name = "TipClose", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 40, 0.5, 0), Size = UDim2.fromOffset(40, 40), Text = "X", FontFace = F.display, TextSize = 14, TextColor3 = C.panelLo, ZIndex = 6, Parent = plate })
	x.Activated:Connect(function()
		away(true)
	end)
	local arrow = new("Frame", { Name = "Arrow", BackgroundColor3 = C.text, BorderSizePixel = 0, Rotation = 45, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12, 12), ZIndex = 3, Parent = g })
	shown = { tip = tip, target = target, plate = plate, ring = ring, arrow = arrow, at = os.clock(), was = facts }
	FirstTips.current = tip.id
	Motion.enter(plate, 0.94)
	Motion.sound("alertInfo")
end

-- beside its target: under it, or over it when there's no room
local function sit()
	local s = shown
	local g = layer()
	local screen, base = g.AbsoluteSize, g.AbsolutePosition
	if screen.X < 120 or screen.Y < 120 then
		return -- (the layer has no size yet, in its first frame)
	end
	local p, z = s.target.AbsolutePosition - base, s.target.AbsoluteSize
	local w = math.min(420, screen.X - 24)
	local h = if w < 400 then 54 else 38
	local under = p.Y + z.Y + 14 + h < screen.Y - 8 and p.Y < screen.Y * 0.5
	local x = math.clamp(p.X + z.X / 2 - w / 2, 12, math.max(12, screen.X - w - 12))
	local y = if under then p.Y + z.Y + 14 else p.Y - 14
	-- (on a phone your own health stands right under the buttons at the top: the line goes below it, not over it)
	local you = if under then env.find("Vitals") else nil
	if you then
		local v, vz = you.AbsolutePosition - base, you.AbsoluteSize
		if x < v.X + vz.X and v.X < x + w and y < v.Y + vz.Y and v.Y < y + h then
			y = v.Y + vz.Y + 12
		end
	end
	s.plate.AnchorPoint = Vector2.new(0, if under then 0 else 1)
	s.plate.Position = UDim2.fromOffset(x, y)
	s.plate.Size = UDim2.fromOffset(w, 0)
	s.arrow.Position = UDim2.fromOffset(math.clamp(p.X + z.X / 2, x + 16, x + w - 16), y)
	s.ring.Position = UDim2.fromOffset(p.X - 4, p.Y - 4)
	s.ring.Size = UDim2.fromOffset(z.X + 8, z.Y + 8)
end

function FirstTips.step()
	if not env then
		return
	end
	if not env.on() then
		away()
		return
	end
	local f = env.facts()
	local s = shown
	if s then
		local up = os.clock() - s.at
		local fits = not f.busy and (f.window == nil or f.window == s.tip.inWindow)
		if s.tip.done and s.tip.done(f, s.was) then
			away(true)
		elseif not fits or not s.tip.when(f) or not s.target.Parent or not env.seenAt(s.target) then
			away(up >= FirstTips.LEAST) -- (something else has the screen: seen, or later again)
		elseif up > FirstTips.HOLD then
			away(true)
		else
			sit()
		end
		return
	end
	if f.busy or os.clock() < freeAt then
		return
	end
	for _, tip in FirstTips.LIST do
		if not env.seen[tip.id] and (f.window == nil or f.window == tip.inWindow) and tip.when(f) then
			for _, name in tip.at do
				local t = env.find(name)
				if t then
					put(tip, t, f)
					sit()
					return
				end
			end
		end
	end
end

function FirstTips.start(e: any)
	env = e
	task.spawn(function()
		while env == e do
			local ok, err = pcall(FirstTips.step)
			if not ok then
				warn("[FirstTips] " .. tostring(err))
				task.wait(5)
			end
			task.wait(0.25)
		end
	end)
end
-- (a line may come up again, as if it was never read)
function FirstTips.forget(id: string)
	if env then
		env.seen[id] = nil
	end
end
function FirstTips.stop()
	away()
	env = nil
end

return FirstTips
