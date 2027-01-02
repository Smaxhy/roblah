--[[
	THE FIRST TIME YOU DO SOMETHING (docs/GUI.md): one short line says what to do next and points at
	it. One at a time, never in the way of a press, seen once per account, off in Settings > Tips.

		FirstTips.start({
			facts = () -> { life?, city, gate, near, level, points, window?, busy, said, taken }   now, a few times a second
			                                  said: a line is being spoken, taken: another lesson has the hall
			find = (name) -> GuiObject?       the thing on the screen with that name
			seenAt = (GuiObject) -> boolean   it is still on the screen
			key = (action) -> string?         the player's own key, or the controller's button (nil: a touch screen)
			kind = () -> "keys"|"pad"|"touch" what is in their hands (none: keys, or touch when `key` knows none)
			seen = { [key] = true }           the account's flags
			save = (key) -> ()                a line was seen
			on = () -> boolean                Settings
		})
		FirstTips.step()                      (its own loop calls it; tests call it by hand)

	ONE VOICE AT A TIME: a tip waits while a line is spoken, and steps aside while one is (its time stands still).

	EACH KEY AT THE MOMENT IT IS FIRST USEFUL: B when a weapon came into the bag, J with a point to spend, K once you have
	moves to pick from, Q when a skill stands ready, C and F when something is about to hit you, X when you are hurt, TAB
	for a boss, F1 for all of them. `known`: your hands know it already, so it is never said. The fight's lines stand
	FirstTips.CALM apart: one thing, then room to try it.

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
FirstTips.CALM = 20 -- between two lines of a fight (`fight = true`)
FirstTips.AFTER = 5 -- a step that waits for its moment (red on the floor) is up this long after it, to be read

-- when: now's facts say it is the moment. done: what it asked for has happened.
FirstTips.LIST = {
	{ id = "tipYear", at = { "AgeUp" }, when = function(f)
		return f.life and not f.city and f.life.age < 11
	end, done = function(f, was)
		return f.life and f.life.age > was.life.age
	end, text = function()
		return "Press +1 YEAR to live a year. Then choose what you do."
	end },
	{ id = "tipLicence", at = { "NextGoal", "WalkCity" }, when = function(f)
		return f.life and not f.city and f.life.licensed
	end, done = function(f)
		return f.city
	end, text = function(_, _, _, target)
		return if target == "NextGoal" then "Tap NEXT GOAL to go straight to a Gate." else "Tap here to enter the city."
	end },
	{ id = "tipCity", at = { "Corner_life", "Corner_map" }, when = function(f)
		return f.city and not f.gate and not f.near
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
		return "Check the rank. Walk up to the light and hold 'Enter the Gate'."
	end },
	-- (the first fight: three things to do with your hands, one at a time, each ticked off by doing it. One line that said
	-- all three lay over the very keys it spoke of, and nobody read it with a monster coming)
	{ id = "tipFight", at = { "Do_attack", "Do_heavy", "Do_dodge", "SkillBar" }, when = function(f)
		return f.gate and f.fight
	end, steps = {
		{ at = "Do_attack", done = function(f)
			return (f.uses.attack or 0) >= 2
		end, text = function(_, touch, pad)
			return if touch then "Press ATTACK to hit it." elseif pad then "Press [RB] to hit it." else "Left click to hit it."
		end },
		{ at = "Do_heavy", done = function(f)
			return (f.uses.heavy or 0) >= 1
		end, text = function(_, touch, pad)
			return if touch then "Now HEAVY: slower, and it hits much harder." elseif pad then "Now [RT]: slower, and it hits much harder." else "Now right click: slower, and it hits much harder."
		end },
		-- (said when there is one to see: it stood there over a floor with nothing red on it)
		{ at = "Do_dodge", when = function(f)
			return f.red == true
		end, done = function(f)
			return (f.uses.dodge or 0) >= 1
		end, text = function(key, touch)
			return if touch then "Red mark on the floor? DASH out of it." else string.format("Red mark on the floor? Dash out of it%s.", key("dash"))
		end },
	}, text = function()
		return "That's it. Now mix them!"
	end },
	-- (the rest of a fight's keys, each when it would have helped: never two in one breath)
	{ id = "tipSkill", fight = true, at = { "SlotQ", "SkillBar" }, known = function(f)
		return (f.did.skill or 0) >= 1
	end, when = function(f)
		return f.gate and f.fight and f.skill
	end, text = function(key, touch)
		return if touch then "A skill is ready. Press the round button to use it. It costs MP." else string.format("A skill is ready. Press%s. It costs MP, and comes back.", key("skillQ"))
	end },
	{ id = "tipRoll", fight = true, keysOnly = true, at = { "Do_dodge", "SkillBar" }, known = function(f)
		return (f.did.dodge or 0) >= 1
	end, when = function(f)
		return f.gate and f.fight and f.red
	end, stays = function(f)
		return f.gate and f.fight
	end, text = function(key)
		return string.format("Press%s to roll. Nothing can hit you while you roll.", key("dodge"))
	end },
	{ id = "tipBlock", fight = true, at = { "Do_block", "SkillBar" }, known = function(f)
		return (f.did.block or 0) >= 1
	end, when = function(f)
		return f.gate and f.fight and (f.hp or 1) < 0.85
	end, text = function(key, touch)
		return if touch then "Hold BLOCK when it swings. You take far less." else string.format("Hold%s when it swings. You take far less.", key("block"))
	end },
	{ id = "tipPotion", fight = true, at = { "Do_potion", "SkillBar" }, known = function(f)
		return (f.did.potion or 0) >= 1
	end, when = function(f)
		return f.gate and f.fight and (f.hp or 1) < 0.5 and (f.potions or 0) > 0
	end, text = function(key, touch)
		return if touch then "You're hurt. Press POTION to get Health back." else string.format("You're hurt. Press%s to drink a potion.", key("potion"))
	end },
	{ id = "tipLock", fight = true, at = { "Do_lock", "SkillBar" }, known = function(f)
		return (f.did.lock or 0) >= 1
	end, when = function(f)
		return f.gate and f.fight and f.boss
	end, text = function(key, touch)
		return if touch then "A boss. LOCK keeps the camera on it." else string.format("A boss. Press%s to keep the camera on it.", key("lock"))
	end },
	{ id = "tipGear", at = { "Corner_bag" }, known = function(f)
		return f.window == "Gear" or (f.did.bag or 0) >= 1
	end, when = function(f)
		return f.city and not f.gate and f.newGear
	end, text = function(key, touch)
		local k = key("bag")
		return if touch then "You found gear. Open your BAG and put it on." elseif k ~= "" then string.format("You found gear. Press%s and put it on.", k) else string.format("You found gear. Press%s, then Bag and gear, and put it on.", key("menu"))
	end },
	{ id = "tipLevel", at = { "Corner_menu" }, when = function(f)
		return f.city and not f.gate and (f.points or 0) > 0
	end, done = function(f)
		return f.window == "ProgressionPanel" or f.window == "LadderPanel"
	end, text = function(key)
		local k = key("progress")
		return if k ~= "" then string.format("You have a skill point. Press%s to spend it.", k) else "You have a skill point. MENU, then Class and skills, to spend it."
	end },
	{ id = "tipMoves", at = { "Corner_menu" }, known = function(f)
		return f.window == "Loadout" or (f.did.loadout or 0) >= 1
	end, when = function(f)
		return f.city and not f.gate and (f.moves or 0) >= 3 and (f.points or 0) == 0
	end, text = function(key)
		local k = key("loadout")
		return if k ~= "" then string.format("You know more than one move. Press%s to pick which you use.", k) else string.format("You know more than one move. MENU%s, Class and skills, Moves: pick.", key("menu"))
	end },
	-- (Hunter/Crowns: the choice of a class's three ways, and the class trial that opens after it)
	{ id = "tipCrown", at = { "Corner_menu" }, when = function(f)
		return f.city and not f.gate and f.choose
	end, done = function(f)
		return f.window == "ProgressionPanel" or f.window == "LadderPanel"
	end, text = function(key)
		local k = key("progress")
		return if k ~= "" then string.format("You can choose your subclass and its Monarch now. Press%s.", k) else "Choose your subclass and its Monarch: MENU, then Class and skills."
	end },
	{ id = "tipTrial", at = { "UpgradePrompt" }, when = function(f)
		return f.city and not f.gate and f.trial
	end, done = function(f)
		return f.window == "LadderPanel" or f.gate
	end, text = function(key)
		return string.format("Your class trial is open. Press here%s to see it and its Monarchs.", if key("upgrade") ~= "" then ", or" .. key("upgrade") .. "," else "")
	end },
	-- (last of all, when nothing else needs saying: where every key is)
	{ id = "tipKeys", keysOnly = true, at = { "Corner_menu" }, known = function(f)
		return f.window == "AllKeys"
	end, when = function(f)
		return f.city and not f.gate and f.been
	end, text = function(key)
		local k = key("help")
		return if k ~= "" then string.format("Forgot a key? Press%s to see them all.", k) else string.format("Forgot a button? MENU%s, then All keys.", key("menu"))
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
local freeAt, calmAt = 0, 0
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
	calmAt = os.clock() + FirstTips.CALM
	if save then
		env.seen[s.tip.id] = true
		task.spawn(pcall, env.save, s.tip.id)
	end
	pcall(function()
		s.ring:Destroy()
		if s.arrow then
			s.arrow:Destroy()
		end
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
	local pad = env.kind ~= nil and env.kind() == "pad"
	local touch = not pad and (env.key == nil or env.key("life") == nil)
	-- (steps: what is already done is not asked)
	local n = tip.steps and 1 or nil
	while n and n < #tip.steps and tip.steps[n].done(facts) do
		n += 1
	end
	local function words(i: number?): string
		if i and tip.steps[i] then
			return string.format("%d/%d  %s", i, #tip.steps, tip.steps[i].text(key, touch, pad))
		end
		return tip.text(key, touch, pad, target.Name)
	end
	local ring = new("Frame", { Name = "Ring", BackgroundTransparency = 1, ZIndex = 2, Parent = g }, { Kit.corner(10), Kit.stroke(C.accentHi, 2, 0) })
	-- (as tall as its words: one line where the screen is wide, two on a phone)
	local plate = new("Frame", { Name = "Tip", BackgroundColor3 = C.text, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 4, Parent = g }, { Kit.corner(8), Kit.padding(9, 40, 9, 14) })
	new("TextLabel", { Name = "Line", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = words(n), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, FontFace = F.displayMed, TextSize = 14, TextColor3 = C.panelLo, ZIndex = 5, Parent = plate })
	local x = new("TextButton", { Name = "TipClose", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 40, 0.5, 0), Size = UDim2.fromOffset(40, 40), Text = "X", FontFace = F.display, TextSize = 14, TextColor3 = C.panelLo, ZIndex = 6, Parent = plate })
	local function close()
		away(true)
	end
	x.Activated:Connect(close)
	Kit.reach(x, 40, close)
	local arrow = new("Frame", { Name = "Arrow", BackgroundColor3 = C.text, BorderSizePixel = 0, Rotation = 45, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12, 12), ZIndex = 3, Parent = g })
	shown = { tip = tip, target = target, plate = plate, ring = ring, arrow = arrow, at = os.clock(), was = facts, n = n, words = words, waits = false }
	FirstTips.current = tip.id
	Motion.enter(plate, 0.94)
	Motion.sound("alertInfo")
end

-- (where the first fight's lesson starts, in pixels from the top, and whether it is up right now: what is spoken
-- stands over it, UI/CombatHud, and in its place while it has stepped aside)
function FirstTips.lessonTop(): (number?, boolean?)
	local s = shown
	if s and s.n and s.plate.Parent and not s.waits then
		return s.plate.AbsolutePosition.Y, s.aside == nil
	end
	return nil, nil
end

local function show(s: any)
	local on = not s.aside and not s.waits
	s.plate.Visible, s.ring.Visible, s.arrow.Visible = on, on and (s.n == nil or s.tip.steps[s.n] ~= nil), on
end

-- beside its target: under it, or over it when there's no room
local function sit()
	local s = shown
	local g = layer()
	local screen, base = g.AbsoluteSize, g.AbsolutePosition
	local p, z = s.target.AbsolutePosition - base, s.target.AbsoluteSize
	if screen.X < 120 or screen.Y < 120 or z.X < 4 then
		-- (the layer has no size yet, in its first frame, or its button hasn't: nothing shows in the corner till then)
		s.unset = true
		s.plate.Visible, s.ring.Visible, s.arrow.Visible = false, false, false
		return
	elseif s.unset then
		s.unset = nil
		show(s)
	end
	local w = math.min(if s.n then 400 else 420, screen.X - 24)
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
	-- (a phone's buttons lie round the thumb: over the whole heap of them, never across it)
	local near = true
	if s.n and screen.X < screen.Y then
		local top = env.find("Do_lock") or env.find("SlotT") or env.find("SlotE")
		if top then
			y = math.min(y, top.AbsolutePosition.Y - base.Y - 10)
			near = p.Y - y < 24
		end
	end
	s.arrow.Visible = near and not s.waits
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
	f.uses = f.uses or {}
	f.did = f.did or {}
	local s = shown
	if s then
		-- (somebody speaks: it is out of the way until they are done)
		if (f.said == true) ~= (s.aside ~= nil) then
			if f.said then
				s.aside = os.clock()
			else
				s.at += os.clock() - s.aside
				s.aside = nil
			end
			show(s)
		end
		if s.aside then
			if f.taken or f.busy or (s.n and not f.gate) then
				away(false)
			end
			return
		end
		local up = os.clock() - s.at
		local fits = not f.busy and (f.window == nil or f.window == s.tip.inWindow)
		if s.n then
			-- (a step done: the next one, at its own button; all of them: a word of praise, and it goes)
			local step = s.tip.steps[s.n]
			local ran = false
			while step and step.done(f) do
				s.n += 1
				step, ran = s.tip.steps[s.n], true
			end
			if ran then
				s.at = os.clock()
				s.plate.Line.Text = s.words(s.n)
				Motion.sound(if step then "tick" else "alertGood")
				Motion.enter(s.plate, 0.94)
				s.ring.Visible = step ~= nil
			end
			-- (one that waits for its moment: hidden until it comes, and a few seconds more, to be read)
			if step and step.when and step.when(f) then
				s.whenAt = os.clock()
			end
			local waits = step ~= nil and step.when ~= nil and os.clock() - (s.whenAt or -100) > FirstTips.AFTER
			if waits ~= s.waits then
				s.waits = waits
				show(s)
				if not waits then
					Motion.enter(s.plate, 0.94)
				end
			end
			if waits then
				s.at = os.clock()
			end
			if not step then
				-- (the last blow's film doesn't wait for a word of praise)
				if f.busy or f.taken or (up > 1.8 and not ran) then
					away(true)
				end
				return
			end
			local t = env.find(step.at)
			s.target = t or s.target
			if not f.gate or f.busy or f.taken or f.window ~= nil or not s.target.Parent then
				away(false) -- (not learned yet: it goes on in the next fight)
			elseif up > FirstTips.HOLD then
				away(true)
			else
				sit()
			end
			return
		end
		if (s.tip.done and s.tip.done(f, s.was)) or (s.tip.known and s.tip.known(f)) then
			away(true)
		elseif not fits or not (s.tip.stays or s.tip.when)(f) or not s.target.Parent or not env.seenAt(s.target) then
			away(up >= FirstTips.LEAST) -- (something else has the screen: seen, or later again)
		elseif up > FirstTips.HOLD then
			away(true)
		else
			sit()
		end
		return
	end
	-- (done by hand before anybody said it: it is never said)
	for _, tip in FirstTips.LIST do
		if tip.known and not env.seen[tip.id] and tip.known(f) then
			env.seen[tip.id] = true
			task.spawn(pcall, env.save, tip.id)
		end
	end
	if f.busy or f.said or f.taken or os.clock() < freeAt then
		return
	end
	local touch = env.key == nil or env.key("life") == nil
	for _, tip in FirstTips.LIST do
		if (tip.keysOnly and touch) or (tip.fight and (os.clock() < calmAt or not env.seen.tipFight)) then
			continue
		end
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
