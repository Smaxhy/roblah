--[[
	YOUR STRING (BitLeveling, client). The fight HUD draws the tiles you have pressed and the name of
	what they made (client/UI/CombatHud: setString); this gives it them, and adds:

	  under it   what each button would do next, only while it can (a mouse, "launch"), and five thin bars:
	             FLOW, one for each ending that isn't the same one again
	  the lesson left, left, right: three buttons low in the middle while a foe is near, each lit as you
	             press it and the next one bright the moment its press counts. Twice, and it never comes back
	  a line     under it, only when something needs saying (clicking too fast, a counter open)
	  the list   every string of the weapon in hand (the fight menu)

	A button is always its sign (client/UI/PressSign), never a letter: "L L R" was read as three keys.

		StringsHud.start({ gui, hud = () -> CombatHud?, input = function() -> "keys" | "pad" | "touch", key = function() -> string })
		StringsHud.blow(node, family, options, left)     your blow began (options: ComboStrings.options;
		                                           left: seconds the string stays open)
		StringsHud.word(d)                         the server's word of it (launched, again, miss)
		StringsHud.cast(path, slot, name, link)    a move came out of the string (ComboStrings.cast)
		StringsHud.flow(n)                         0 to 5
		StringsHud.mash()                          clicking too fast to be a string
		StringsHud.counter()                       a perfect dodge or a parry opened the counter string
		StringsHud.toggle(family)                  the list
		StringsHud.step(near)                      a few times a second; near: a foe is close enough to hit
		                                           opts.known() -> has the lesson been learned (the account
		                                           remembers), opts.learn(): it has now
]]
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local PressSign = require(script.Parent.PressSign)
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local StringsHud = {}

local GOLD = Theme.tint.gold
local RED = Theme.tint.red
local HEAD = { ["^"] = "AIR", D = "DASH", C = "COUNTER" }

local st: any = nil
local Strings: any = nil
local function rules(): any
	if not Strings then
		pcall(function()
			Strings = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):FindFirstChild("ComboStrings") :: any)
		end)
	end
	return Strings
end
function StringsHud.use(mod: any)
	Strings = mod
end

local function label(props: any, inside: { Instance }?): TextLabel
	local d: any = { BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = F.display, TextColor3 = C.text, TextSize = 13, Text = "", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20) }
	for k, v in props do
		d[k] = v
	end
	return new("TextLabel", d, inside)
end
local function row(props: any, gap: number): Frame
	local d: any = { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22) }
	for k, v in props do
		d[k] = v
	end
	local f = new("Frame", d)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder, Parent = f })
	return f
end
local function kindNow(): string
	local kind = "keys"
	pcall(function()
		kind = st.opts.input()
	end)
	return kind
end
-- one button's sign
local function cap(parent: Instance, input: string, order: number, z: number?): Frame
	return PressSign.make(input, kindNow(), { parent = parent, order = order, height = 20, z = z })
end
-- a path into its head word ("AIR") and its buttons
local function parts(path: string): (string?, { string })
	local head = HEAD[string.sub(path, 1, 1)]
	local out = {}
	for ch in string.gmatch(if head then string.sub(path, 2) else path, "[LH]") do
		table.insert(out, ch)
	end
	if head and string.sub(path, 1, 1) ~= "^" then
		table.insert(out, 1, "L")
	end
	return head, out
end
StringsHud.parts = parts

local function clear(f: Instance)
	for _, c in f:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

-- where each piece stands on this screen. A gui made a moment ago has no size yet, and a phone turns: asked
-- again whenever the size changes (a phone had the computer's places: the lesson lay over LOCK)
local function arrange()
	local size = st.opts.size or Vector2.new(1280, 720)
	pcall(function()
		if st.opts.gui.AbsoluteSize.X > 50 then
			size = st.opts.gui.AbsoluteSize
		end
	end)
	st.tall = size.X < 700 -- (a phone held upright: the lower half is the thumb's)
	st.small = size.Y < 480 -- (a phone on its side: the thumb's buttons are there)
	-- (the last row of the count's edge, in the fight HUD's own scale: CombatHud.buildCombo)
	-- (that HUD begins under the game's top bar, this gui at the screen's edge: by its own height, or this row
	-- lay on "Q landed. Next move: bonus")
	local fight = st.opts.hud and st.opts.hud()
	local high = if fight and typeof(fight.screen) == "Vector2" and fight.screen.Y > 50 and fight.screen.Y <= size.Y then fight.screen.Y else size.Y
	local scale = if size.X >= 700 then math.clamp(high / 810, 0.84, 1.2) else math.clamp(size.X / 390, 0.78, 1.08)
	st.side.Position = if st.small then UDim2.new(0.64, 0, 0.33, 66) else UDim2.new(1, -16, 0, math.ceil(size.Y - high + high * (if size.X >= 700 then 0.42 else 0.36) + 112 * scale))
	st.tip.Position = UDim2.fromScale(0.5, if st.tall then 0.54 else 0.7)
	if st.lesson then
		-- (beside your Hunter, never over their legs; on a phone at the left edge, clear of the thumb's buttons)
		st.lesson.Position = if st.tall then UDim2.new(0, 14, 0.54, -8) else UDim2.new(0.5, 96, 0.7, -8)
	end
end
function StringsHud.start(opts: any)
	if st then
		pcall(function()
			st.root:Destroy()
		end)
	end
	st = { opts = opts, shownUntil = 0, flow = 0, step = 1, listFor = nil }
	local root = new("Frame", { Name = "Strings", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = opts.gui })
	st.root = root
	-- (under the fight HUD's own count and notes: right edge, 0.42 or 0.36 down, see arrange)
	local side = new("Frame", { Name = "Side", Visible = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(220, 28), Parent = root })
	st.side = side
	st.next = row({ Name = "Next", Size = UDim2.new(1, 0, 0, 18), Parent = side }, 6)
	st.next:FindFirstChildOfClass("UIListLayout").HorizontalAlignment = Enum.HorizontalAlignment.Right
	local bars = row({ Name = "Flow", Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 3), Parent = side }, 3)
	bars:FindFirstChildOfClass("UIListLayout").HorizontalAlignment = Enum.HorizontalAlignment.Right
	st.bars = {}
	for i = 1, 5 do
		st.bars[i] = new("Frame", { Name = "Bar" .. i, BackgroundColor3 = C.accentHi, BackgroundTransparency = 0.8, BorderSizePixel = 0, Size = UDim2.fromOffset(16, 3), LayoutOrder = i, Parent = bars })
	end
	st.tip = label({ Name = "Tip", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.7), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24), BackgroundColor3 = C.shade, BackgroundTransparency = 0.35, TextSize = 14, FontFace = F.uiBold, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.text, TextStrokeTransparency = 0.5, Visible = false, Parent = root }, { Kit.corner(5), Kit.padding(0, 10) })
	arrange() -- (its gui may be a moment old: again as soon as its size is known)
	local mine = st
	pcall(function()
		root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			if st == mine then
				arrange()
			end
		end)
	end)
end

local watch: () -> ()
local function say(text: string, color: Color3?, seconds: number)
	st.tip.Text = (string.gsub(string.gsub(text, "%%L", PressSign.word("L", kindNow())), "%%H", PressSign.word("H", kindNow())))
	st.tip.TextColor3 = color or C.text
	st.tip.Visible = true
	watch()
	st.tipUntil = os.clock() + seconds
end

-- why it went wrong: on the fight's own quiet line at the edge (red letters over your Hunter's back, on the red of
-- the fight, could not be read), or here when that has no room
local function quiet(text: string, seconds: number)
	local hud = st.opts.hud and st.opts.hud()
	local ok, told = pcall(function()
		return hud ~= nil and hud:tell(text, "warning")
	end)
	if not (ok and told) then
		say(text, RED, seconds)
	end
end

-- ── THE LESSON: left, left, right ─────────────────────────────────────────────────────────
-- Nothing to read: the buttons themselves, large. `n` of them are done; the next is bright once its
-- press counts and dim before that, so waiting for it is the timing.
local LESSON = { "L", "L", "H" }
StringsHud.LESSONS = 2 -- (times done, then gone for good)
StringsHud.LESSON_FOR = 14 -- (seconds on the screen in all: whoever hasn't done it by then doesn't want it)
-- Everything here is put away by step(), which the fight calls. When the fight stops calling it (out of
-- the Gate, a scene, back to your life) this does it instead: nothing is ever left on the screen.
local function putAway()
	st.side.Visible, st.tip.Visible = false, false
	if st.lesson then
		st.lesson.Visible = false
	end
end
function watch()
	local mine = st
	if not mine or mine.watching then
		return
	end
	mine.watching = true
	task.delay(1, function()
		mine.watching = false
		if st ~= mine then
			return
		end
		if os.clock() - (mine.stepAt or 0) > 0.8 then
			putAway()
		elseif mine.side.Visible or mine.tip.Visible or (mine.lesson and mine.lesson.Visible) then
			watch()
		end
	end)
end
local function known(): boolean
	if st.learned then
		return true
	end
	local ok, k = pcall(function()
		return st.opts.known ~= nil and st.opts.known()
	end)
	return ok and k == true
end
local function paintLesson()
	local f = st.lesson
	if not f then
		return
	end
	local n = st.lessonAt or 0
	local open = os.clock() >= (st.lessonOpen or 0)
	local key = string.format("%d %s %s", n, tostring(open), kindNow())
	if st.lessonKey == key then
		return
	end
	st.lessonKey = key
	for i, input in LESSON do
		local c = f:FindFirstChild("Step" .. i)
		local done, now = i <= n, i == n + 1 and open
		-- (the player took up a controller half way: the signs change with it)
		if c:GetAttribute("Kind") ~= kindNow() then
			clear(c)
			c:SetAttribute("Kind", kindNow())
			PressSign.make(input, kindNow(), { parent = c, height = 34 }).Position = UDim2.fromOffset(0, 0)
		end
		PressSign.paint(c.Sign, if done then "done" elseif now then "next" else "wait")
		c.Size = UDim2.fromOffset(c.Sign.Size.X.Offset, 38)
		c.Sign.Position = UDim2.fromOffset(0, if now then 0 else 4) -- (the one to press now stands a little up)
	end
end
local function lesson(on: boolean)
	if st.next then
		st.next.Visible = not on -- (the lesson says the same, larger: never both)
	end
	if not on then
		if st.lesson then
			st.lesson.Visible = false
		end
		return
	end
	if not st.lesson then
		local f = row({ Name = "Lesson", AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromOffset(200, 44), Parent = st.root }, 14)
		f:FindFirstChildOfClass("UIListLayout").HorizontalAlignment = Enum.HorizontalAlignment.Left
		for i in LESSON do
			new("Frame", { Name = "Step" .. i, BackgroundTransparency = 1, Size = UDim2.fromOffset(28, 38), LayoutOrder = i, Parent = f })
		end
		st.lesson = f
		arrange()
	end
	st.lesson.Visible = true
	watch()
	paintLesson()
end
-- a blow of yours, as the lesson sees it. `opens`: seconds until the next press counts
local function lessonBlow(node: string, opens: number)
	if known() then
		return
	end
	local n = if node == "L" or node == "D" then 1 elseif node == "LL" then 2 elseif node == "LLH" then 3 else 0
	st.lessonAt, st.lessonOpen = n, os.clock() + (if n > 0 and n < 3 then opens else 0)
	st.lessonEnd = os.clock() + (if n == 3 then 0.9 else math.max(1.2, opens + 0.7))
	if n == 3 and st.near then
		st.lessonDone = (st.lessonDone or 0) + 1
		if st.lessonDone >= StringsHud.LESSONS then
			st.learned = true
			st.lessonGone = os.clock() + 0.9 -- (all three lit for a moment, then it is gone)
			if st.opts.learn then
				pcall(st.opts.learn)
			end
		end
	end
	paintLesson()
	if st.lesson and st.lessonOpen > os.clock() then
		local at = st.lessonOpen
		task.delay(opens + 0.01, function()
			if st and st.lessonOpen == at then
				paintLesson()
			end
		end)
	end
end

-- (a life's first Gate: hit, step off the red, one new move. What a string is called and which blow comes next is new
-- in the second: DungeonFirst.FROM)
local function off(): boolean
	return st ~= nil and st.opts.off ~= nil and st.opts.off() == true
end
function StringsHud.blow(node: string, family: string?, options: any?, left: number?, opens: number?)
	if not st or off() then
		return
	end
	local SM = rules()
	st.family = family
	st.shownUntil = os.clock() + (left or 1.4)
	clear(st.next)
	arrange()
	local hud = st.opts.hud and st.opts.hud()
	local move = SM and SM.of(family)[node]
	if hud and st.lesson and st.lesson.Visible then
		-- (the lesson beside you shows the same three buttons, larger: only what they made is named)
		pcall(hud.setString, hud, nil)
		if move and move.name and move.fin then
			pcall(function()
				hud.comboName.Text, hud.comboAt = string.upper(move.name), hud.clock
			end)
		end
	elseif hud then
		local head, list = parts(node)
		local steps = {}
		for _, input in list do
			table.insert(steps, "<" .. input .. ">") -- (drawn as its sign: CombatHud.paintString)
		end
		if head and string.sub(node, 1, 1) == "^" then
			table.insert(steps, 1, "UP")
		end
		-- (the name of what it made, on its last blow; the weapon's own heavy has none)
		local name = if move and move.name and move.fin then move.name elseif node == "D" or node == "C" then move and move.name else nil
		pcall(hud.setString, hud, if node == "F" then nil else { steps = steps, at = #steps, name = name, left = left or 1.4 })
	end
	local any = false
	for i, input in { "L", "H" } do
		local to = options and options[input]
		local d = to and SM and SM.DOES[to.does]
		if to and (input == "H" or to.does ~= "light") then
			any = true
			cap(st.next, input, i * 2 - 1)
			label({ Text = if to.does == "chain" then "finish" elseif d then string.lower(d.word) else "", TextColor3 = if input == "H" then GOLD else C.text, TextSize = 12, FontFace = F.uiMedium, TextStrokeTransparency = 0.5, LayoutOrder = i * 2, Parent = st.next })
		end
	end
	st.side.Visible = not st.small and node ~= "F" and (any or st.flow > 0)
	watch()
	lessonBlow(node, opens or 0.25)
end
-- a move out of the string: its button is the last tile
function StringsHud.cast(path: string, slot: string, name: string?, link: any)
	local hud = st and st.opts.hud and st.opts.hud()
	if not hud or off() or type(link) ~= "table" or not link.how then
		return
	end
	local head, list = parts(path)
	local steps = {}
	if head and string.sub(path, 1, 1) == "^" then
		table.insert(steps, "UP")
	end
	for _, input in list do
		table.insert(steps, "<" .. input .. ">") -- (drawn as its sign: CombatHud.paintString)
	end
	table.insert(steps, slot)
	pcall(hud.setString, hud, { steps = steps, at = #steps, name = if link.how == "end" then name else nil, left = 1.4 })
	st.side.Visible = false
end
function StringsHud.word(d: any)
	if not st or off() then
		return
	end
	if type(d.again) == "number" and d.again >= 3 then
		-- (a blow in five says so in a long fight: told once in a while is enough)
		if os.clock() - (st.againAt or -20) > 9 then
			st.againAt = os.clock()
			quiet("It has seen that one. Try another ending.", 1.8)
		end
	end
end
function StringsHud.flow(n: number)
	if not st then
		return
	end
	n = math.clamp(math.floor(tonumber(n) or 0), 0, 5)
	st.flow = n
	for i, b in st.bars do
		b.BackgroundTransparency = if i <= n then 0 else 0.8
		b.BackgroundColor3 = if n >= 5 then GOLD else C.accentHi
	end
end
function StringsHud.mash()
	if st and os.clock() - (st.mashAt or -10) > 5 then
		st.mashAt = os.clock()
		quiet("Too fast: press as the blow lands.", 1.6)
	end
end
function StringsHud.counter()
	if st then
		say("%L now: COUNTER", GOLD, 1.4)
	end
end

-- ── the list ────────────────────────────────────────────────────────────────────────────
function StringsHud.toggle(family: string?)
	if not st then
		return
	end
	if st.list then
		StringsHud.close()
		return
	end
	local SM = rules()
	if not SM then
		return
	end
	-- (a window like the others: the place's head, the X, a page as tall as its rows. On a wide screen it
	-- stands at the right and takes nothing but its own ground, so you can try them while you read)
	-- (how wide it is, is asked now: at the start of the game a phone may not have been measured yet)
	local me = st
	local size = Vector2.new(1280, 720)
	pcall(function()
		size = workspace.CurrentCamera.ViewportSize
	end)
	local side = size.X >= 900 and size.Y >= 480
	local w = Kit.window({
		name = "WeaponStrings",
		title = "Weapon strings",
		sub = "Press them in this order.",
		parent = st.opts.gui,
		zIndex = 30,
		scrim = not side,
		onClose = function()
			me.list = nil
		end,
	})
	st.list = w
	if side then
		w.frame.Position = UDim2.new(1, -12 - Kit.FRAME.card.X / 2, 0.5, 6)
	end
	w.body.UIListLayout.Padding = UDim.new(0, 2)
	for i, r in SM.list(family) do
		local line = new("Frame", { Name = "Row" .. i, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = i, ZIndex = 31, Parent = w.body }, { Kit.list(1), Kit.padding(5, 0, 0, 0) })
		local top = new("Frame", { Name = "Top", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 1, ZIndex = 31, Parent = line })
		-- (the name keeps clear of the buttons: five of them are the most a string has)
		label({ Name = "Name", Text = r.name, FontFace = F.uiBold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0.5, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.None, ZIndex = 32, Parent = top })
		local caps = row({ Name = "Caps", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.7, 0, 1, 0), ZIndex = 31, Parent = top }, 4)
		caps.UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
		local head, list = parts(r.path)
		if head then
			label({ Text = head, TextColor3 = C.sub, TextSize = 12, LayoutOrder = 0, ZIndex = 32, Parent = caps })
		end
		for k, input in list do
			cap(caps, input, k, 32)
		end
		Kit.text({ Name = "Does", Text = r.line, FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = 32, Parent = line })
		local gap = new("Frame", { Name = "Gap", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 8), LayoutOrder = 3, ZIndex = 31, Parent = line })
		new("Frame", { Name = "Rule", BackgroundColor3 = C.strokeHi, BackgroundTransparency = 0.9, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), ZIndex = 31, Parent = gap })
	end
end
function StringsHud.close()
	local w = st and st.list
	if w then
		st.list = nil
		w.close()
	end
end

function StringsHud.step(near: boolean?)
	if not st then
		return
	end
	if off() then
		near = false
	end
	local t = os.clock()
	local since = math.min(0.5, t - (st.stepAt or t))
	st.stepAt = t
	st.near = near == true
	if known() then
		if st.lesson and t > (st.lessonGone or 0) then
			st.lesson:Destroy()
			st.lesson = nil
		end
	else
		if (st.lessonAt or 0) > 0 and t > (st.lessonEnd or 0) then
			st.lessonAt, st.lessonOpen = 0, 0 -- (the string ran out: from the start again)
		end
		-- (it stays a breath after the foe steps out of reach, so it never blinks)
		if st.near then
			st.nearAt = t
		end
		-- (the first fight's own lesson comes first, UI/FirstTips: click, right click, dash. One thing at a time)
		local fight = st.opts.hud and st.opts.hud()
		local first = false
		pcall(function()
			first = fight ~= nil and fight.lessonTop ~= nil and fight.lessonTop() ~= nil
		end)
		local on = not st.list and not first and t - (st.nearAt or -10) < 2.5
		lesson(on)
		if on then
			st.lessonFor = (st.lessonFor or 0) + since
			if st.lessonFor > StringsHud.LESSON_FOR and (st.lessonAt or 0) == 0 then
				st.learned, st.lessonGone = true, t
				if st.opts.learn then
					pcall(st.opts.learn)
				end
			end
		end
	end
	-- (you lie there and wait for a hand: no blow comes next)
	local fight = st.opts.hud and st.opts.hud()
	local down = fight ~= nil and fight.downPlate ~= nil and fight.downPlate.Visible == true
	if st.side.Visible and (down or t > st.shownUntil) then
		st.side.Visible = false
	end
	if st.tip.Visible and (down or t > (st.tipUntil or 0)) then
		st.tip.Visible = false
	end
end

return StringsHud
