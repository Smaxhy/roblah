--[[
	THE AUTHORITY'S PAGE in the Leveler's window (client/UI/LevelerPanel; docs/LEVELER.md part B; the rules are the
	server's: HunterLive/Authority view). Only who THE SYSTEM chose has it.

		AuthorityPage.paint(body, v, Panel, st)     v.heir = Authority.view(session)

	What is written first is THE SYSTEM's own hand (client/Beneath/Panel: its letters, two thin lines). Under it the next
	door, then the five abilities: what each does, its form, what the next form waits for, which one the key means.
	A later life that hasn't taken it up yet sees one button, and under it what it would get back.
]]
local Theme = require(script.Parent:WaitForChild("Theme")) :: any
local Kit = require(script.Parent:WaitForChild("Kit")) :: any
local Emblem = require(script.Parent:WaitForChild("Emblem")) :: any
local Hunter = (game:GetService("ReplicatedStorage") :: any):WaitForChild("LifeSim"):WaitForChild("Hunter")
local Data = require(Hunter:WaitForChild("Authority")) :: any
local Signs = require(script.Parent:WaitForChild("HeirSlot")) :: any

local C, F = Theme.colors, Theme.fonts
local new = Kit.new
local function rgb(t: any): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end
local TEXT, LINE = rgb(Data.HAND.text), rgb(Data.HAND.line) -- art: THE SYSTEM's hand, to an heir
local ROMAN = { "I", "II", "III" }
local HAND = Font.new("rbxasset://fonts/families/Jura.json", Enum.FontWeight.Bold)

local Page = {}

-- what stands at the top: THE SYSTEM's hand, between its two lines
local function written(body: Instance, title: string, say: string)
	local f = new("Frame", { Name = "Hand", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, ZIndex = (body :: any).ZIndex + 1, Parent = body }, {
		Kit.list(8, nil, Enum.HorizontalAlignment.Center), Kit.padding(10, 4, 10, 4),
	})
	local function rule(order: number)
		new("Frame", { Name = "Rule", BackgroundColor3 = LINE, BackgroundTransparency = 0.25, BorderSizePixel = 0, Size = UDim2.new(0.9, 0, 0, 1), LayoutOrder = order, ZIndex = f.ZIndex + 1, Parent = f })
	end
	rule(1)
	new("TextLabel", { Name = "Title", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = title, TextWrapped = true, TextSize = 22, FontFace = HAND, TextColor3 = TEXT, LayoutOrder = 2, ZIndex = f.ZIndex + 1, Parent = f })
	rule(3)
	new("TextLabel", { Name = "Say", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = say, TextWrapped = true, TextSize = 14, FontFace = F.uiMedium, TextColor3 = C.sub, LayoutOrder = 4, ZIndex = f.ZIndex + 1, Parent = f })
end

local function door(body: Instance, e: any, Panel: any)
	local t = e.trial
	if not t then
		Kit.section(body, "The doors", 10)
		Panel.text(Panel.card(body, "NoDoor", 11), "Say", "All five doors are behind you. What is left is how well you do it.", 14, C.text, 1)
		return
	end
	local open = e.level >= t.level or e.back >= Data.STEPS
	Kit.section(body, "The next door", 10, string.format("%d of %d opened", e.step, Data.STEPS))
	local inside = Panel.card(body, "Door", 11, nil, open)
	Panel.text(inside, "Name", t.name, 20, if open then TEXT else C.text, 1, F.title)
	Panel.text(inside, "Say", t.line, 14, C.sub, 2)
	local a = Data.ABILITIES[e.step + 1]
	Panel.text(inside, "Gives", string.format("You go in alone, with %s lent to you. Win, and it is yours.", a.name), 14, C.text, 3)
	if open then
		Kit.button({ text = "Go to the door", name = "Trial", style = "primary", order = 4, size = UDim2.new(1, 0, 0, 46), zIndex = inside.ZIndex + 1, onClick = function()
			Panel.ask(nil, "hwHeir", { op = "trial" }, function()
				Panel.close()
			end)
		end }).Parent = inside
	else
		Panel.count(inside, 4, "Hunter Level", e.level, t.level, LINE)
	end
end

local function ability(body: Instance, e: any, n: number, Panel: any, repaint: (any) -> ())
	local a, now = Data.ABILITIES[n], e.abilities[n]
	local form = now.form
	local gone = form > 0 and n > e.back -- (a later life: not back in its hands yet)
	local picked = e.awake and form > 0 and e.pick == n and not gone
	local inside = Panel.card(body, "Ability_" .. a.id, 20 + n, nil, picked)
	local top = new("Frame", { Name = "Top", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 1, ZIndex = inside.ZIndex, Parent = inside })
	local mark = Emblem.make(Signs.sign(n), 30, if form > 0 then LINE else C.sub, if form > 0 then TEXT else C.sub)
	mark.Position = UDim2.fromOffset(0, 2)
	mark.Parent = top
	Kit.raise(mark, inside.ZIndex + 1)
	new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -134, 1, 0), Text = a.name, TextSize = 17, FontFace = F.uiBold, TextColor3 = if form > 0 then C.text else C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = inside.ZIndex + 1, Parent = top })
	new("TextLabel", { Name = "Form", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 92, 1, 0), Text = if form > 0 then "Form " .. ROMAN[form] else "Not yours", TextSize = 14, FontFace = F.uiBold, TextColor3 = if form > 0 then TEXT else C.sub, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = inside.ZIndex + 1, Parent = top })
	Panel.text(inside, "Say", a.say, 14, if form > 0 then C.text else C.sub, 2)
	if form == 0 then
		local t = Data.TRIALS[n]
		Panel.text(inside, "Door", string.format("Behind the door \"%s\", Hunter Level %d.", t.name, t.level), 13, C.sub, 3)
		return
	end
	local o = Data.of(n, form)
	Panel.text(inside, "Now", string.format("%s Every %d seconds, %d%% of your MP.", a.grows[form], o.cool, math.floor(o.mp * 100 + 0.5)), 13, C.sub, 3)
	if form < Data.FORMS then
		local m = Data.missionOf(a.id, form + 1)
		Panel.text(inside, "Next", "FORM " .. ROMAN[form + 1] .. ": " .. m.name, 13, LINE, 4, F.uiBold)
		Panel.count(inside, 5, m.say, e.missions[m.id] or 0, m.need, LINE)
		Panel.count(inside, 6, "Use it on foes near your rank or above.", math.min(now.use, a.uses[form + 1]), a.uses[form + 1], LINE)
	else
		Panel.text(inside, "Next", "Its last form. There is no more to it than this.", 13, LINE, 4)
	end
	if gone then
		Panel.text(inside, "Back", string.format("It comes back to this life at Hunter Level %d.", Data.BACK[n]), 14, C.text, 7, F.uiBold)
	elseif not e.awake then
		Panel.text(inside, "Back", "It waits for this life.", 14, C.sub, 7)
	elseif picked then
		Panel.text(inside, "Key", string.format("This is the one on your key (%s).", Signs.key()), 13, TEXT, 7)
	else
		Kit.button({ text = "Put it on the key", name = "Pick", style = "secondary", order = 7, size = UDim2.new(1, 0, 0, 44), zIndex = inside.ZIndex + 1, onClick = function()
			Panel.ask(nil, "hwHeir", { op = "pick", n = n }, function(res)
				repaint(res.heir)
			end)
		end }).Parent = inside
	end
end

function Page.paint(body: any, v: any, Panel: any, st: any)
	local e = v.heir
	if not e then
		return
	end
	local function repaint(heir: any)
		st.view.heir = heir
		local ok, H = pcall(function()
			return require(script.Parent.Parent:FindFirstChild("Heir") :: any) :: any
		end)
		if ok and H and H.set then
			H.set(heir)
		end
		Panel.paint()
	end
	local whole = e.step >= Data.STEPS -- (every door, and every last form)
	for _, a in e.abilities do
		whole = whole and a.form >= Data.FORMS
	end
	if not e.awake then
		written(body, "SUCCESSOR FOUND.", "THE SYSTEM chose you in an earlier life, and it still means you. This life hasn't taken it up yet.")
		local inside = Panel.card(body, "Wake", 5, nil, true)
		Panel.text(inside, "Say", "You keep every step you opened. Each ability is back in your hands at its own Hunter Level. This life plays by the Leveler's rules from then on.", 14, C.text, 1)
		Kit.button({ text = "Take it up", name = "Take", style = "primary", order = 2, size = UDim2.new(1, 0, 0, 46), zIndex = inside.ZIndex + 1, onClick = function()
			Panel.ask(nil, "hwHeir", { op = "wake" }, function(res)
				repaint(res.heir)
				Panel.again("authority")
			end)
		end }).Parent = inside
	elseif e.step == 0 then
		written(body, "THE SYSTEM NOW ANSWERS TO YOU.", "Not much, yet. There are five doors. Each one teaches you one thing it could do.")
	else
		written(body, if whole then "AUTHORITY: COMPLETE." else string.format("AUTHORITY: %d OF %d.", e.step, Data.STEPS), string.format("The path itself: +%.0f%% to every blow, +%.0f%% Health. Nothing in it costs points. It grows when you use it.", e.own * 100, e.health * 100))
	end
	if e.awake then
		door(body, e, Panel)
	end
	Kit.section(body, "What you can do", 20, if e.awake and e.step > 1 then string.format("tap %s to use, hold to change", Signs.key()) else nil)
	for n = 1, Data.STEPS do
		ability(body, e, n, Panel, repaint)
	end
end

return Page
