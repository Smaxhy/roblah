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

local function label(props: any): TextLabel
	local d: any = { BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = F.display, TextColor3 = C.text, TextSize = 13, Text = "", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20) }
	for k, v in props do
		d[k] = v
	end
	return new("TextLabel", d)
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

function StringsHud.start(opts: any)
	if st then
		pcall(function()
			st.root:Destroy()
		end)
	end
	st = { opts = opts, shownUntil = 0, flow = 0, step = 1, listFor = nil }
	-- (beside the fight HUD's own string, one line under it: right edge, 0.42 or 0.36 down)
	local size = opts.size or Vector2.new(1280, 720)
	pcall(function()
		if opts.gui.AbsoluteSize.X > 50 then
			size = opts.gui.AbsoluteSize
		end
	end)
	st.tall = size.X < 700 -- (a phone held upright: the lower half is the thumb's)
	st.small = size.Y < 480 -- (a phone on its side: the thumb's buttons are there)
	local root = new("Frame", { Name = "Strings", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = opts.gui })
	st.root = root
	local side = new("Frame", { Name = "Side", Visible = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = if st.small then UDim2.new(0.64, 0, 0.33, 66) else UDim2.new(1, -16, if size.X >= 700 then 0.42 else 0.36, 80), Size = UDim2.fromOffset(220, 28), Parent = root })
	st.side = side
	st.next = row({ Name = "Next", Size = UDim2.new(1, 0, 0, 18), Parent = side }, 6)
	st.next:FindFirstChildOfClass("UIListLayout").HorizontalAlignment = Enum.HorizontalAlignment.Right
	local bars = row({ Name = "Flow", Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 3), Parent = side }, 3)
	bars:FindFirstChildOfClass("UIListLayout").HorizontalAlignment = Enum.HorizontalAlignment.Right
	st.bars = {}
	for i = 1, 5 do
		st.bars[i] = new("Frame", { Name = "Bar" .. i, BackgroundColor3 = C.accentHi, BackgroundTransparency = 0.8, BorderSizePixel = 0, Size = UDim2.fromOffset(16, 3), LayoutOrder = i, Parent = bars })
	end
	st.tip = label({ Name = "Tip", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.7), AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(1, -24, 0, 20), TextSize = 14, FontFace = F.uiMedium, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.text, TextStrokeTransparency = 0.5, Visible = false, Parent = root })
end

local watch: () -> ()
local function say(text: string, color: Color3?, seconds: number)
	st.tip.Text = (string.gsub(string.gsub(text, "%%L", PressSign.word("L", kindNow())), "%%H", PressSign.word("H", kindNow())))
	st.tip.TextColor3 = color or C.text
	st.tip.Visible = true
	watch()
	st.tipUntil = os.clock() + seconds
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
		local f = row({ Name = "Lesson", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(if st.tall then 0.4 else 0.5, 0, if st.tall then 0.54 else 0.7, -8), Size = UDim2.fromOffset(240, 44), Parent = st.root }, 14)
		for i in LESSON do
			new("Frame", { Name = "Step" .. i, BackgroundTransparency = 1, Size = UDim2.fromOffset(28, 38), LayoutOrder = i, Parent = f })
		end
		st.lesson = f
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

function StringsHud.blow(node: string, family: string?, options: any?, left: number?, opens: number?)
	if not st then
		return
	end
	local SM = rules()
	st.family = family
	st.shownUntil = os.clock() + (left or 1.4)
	clear(st.next)
	local hud = st.opts.hud and st.opts.hud()
	local move = SM and SM.of(family)[node]
	if hud then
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
	if not hud or type(link) ~= "table" or not link.how then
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
	if not st then
		return
	end
	if type(d.again) == "number" and d.again >= 3 then
		say("It has seen that one. Try another ending.", RED, 1.8)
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
		say("Too fast: press as the blow lands.", RED, 1.6)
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
		st.list:Destroy()
		st.list = nil
		return
	end
	local SM = rules()
	if not SM then
		return
	end
	local rows = SM.list(family)
	local f = new("Frame", { Name = "StringList", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.new(1, -24, 0, 62 + #rows * 40), BackgroundColor3 = C.panel, BackgroundTransparency = 0.06, BorderSizePixel = 0, ZIndex = 30, Parent = st.opts.gui }, {
		Kit.corner(10),
		new("UISizeConstraint", { MaxSize = Vector2.new(520, 420) }),
		new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), PaddingTop = UDim.new(0, 12) }),
	})
	new("UIStroke", { Color = C.accent, Transparency = 0.45, Thickness = 1, Parent = f })
	st.list = f
	;(require(script.Parent:WaitForChild("Layers")) :: any).open(f, { close = StringsHud.close })
	label({ Text = "WEAPON STRINGS", TextSize = 17, TextColor3 = C.accentHi, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(0, 24), ZIndex = 31, Parent = f })
	local x = new("TextButton", { Name = "Close", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 6, 0, -4), Size = UDim2.fromOffset(40, 32), BackgroundTransparency = 1, Text = "X", FontFace = F.display, TextSize = 17, TextColor3 = C.sub, ZIndex = 32, Parent = f })
	x.Activated:Connect(function()
		StringsHud.toggle(family)
	end)
	for i, r in rows do
		local line = new("Frame", { Name = "Row" .. i, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 32 + (i - 1) * 40), Size = UDim2.new(1, 0, 0, 36), ZIndex = 31, Parent = f })
		local caps = new("Frame", { Name = "Caps", BackgroundTransparency = 1, Size = UDim2.new(0, 132, 1, 0), ZIndex = 31, Parent = line })
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = caps })
		local head, list = parts(r.path)
		if head then
			label({ Text = head, TextColor3 = C.sub, TextSize = 12, LayoutOrder = 0, ZIndex = 32, Parent = caps })
		end
		for k, input in list do
			cap(caps, input, k, 32)
		end
		label({ Text = string.upper(r.name), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(138, 0), Size = UDim2.new(1, -138, 0, 18), AutomaticSize = Enum.AutomaticSize.None, ZIndex = 32, Parent = line })
		label({ Text = r.line, TextSize = 12, FontFace = F.uiMedium, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(138, 17), Size = UDim2.new(1, -138, 0, 16), AutomaticSize = Enum.AutomaticSize.None, ZIndex = 32, Parent = line })
	end
end
function StringsHud.close()
	if st and st.list then
		st.list:Destroy()
		st.list = nil
	end
end

function StringsHud.step(near: boolean?)
	if not st then
		return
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
		local on = not st.list and t - (st.nearAt or -10) < 2.5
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
	if st.side.Visible and t > st.shownUntil then
		st.side.Visible = false
	end
	if st.tip.Visible and t > (st.tipUntil or 0) then
		st.tip.Visible = false
	end
end

return StringsHud
