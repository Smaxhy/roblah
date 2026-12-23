--[[
	YOUR STRING (BitLeveling, client). The fight HUD draws the tiles you have pressed and the name of
	what they made (client/UI/CombatHud: setString); this gives it them, and adds:

	  under it   what each button would do next, only while it can ("R launch"), and five thin bars:
	             FLOW, one for each ending that isn't the same one again
	  a line     low in the middle, that teaches the four things worth knowing, each until you have
	             done it once
	  the list   every string of the weapon in hand (the Strings key, or the fight menu)

	Left and right are the mouse's two buttons; on a controller RB and RT, on touch ATK and HVY.

		StringsHud.start({ gui, hud = () -> CombatHud?, input = function() -> "keys" | "pad" | "touch", key = function() -> string })
		StringsHud.blow(node, family, options, left)     your blow began (options: ComboStrings.options;
		                                           left: seconds the string stays open)
		StringsHud.word(d)                         the server's word of it (launched, again, miss)
		StringsHud.flow(n)                         0 to 5
		StringsHud.mash()                          clicking too fast to be a string
		StringsHud.counter()                       a perfect dodge or a parry opened the counter string
		StringsHud.toggle(family)                  the list
		StringsHud.step()                          a few times a second
]]
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local StringsHud = {}

local GOLD = Color3.fromRGB(255, 206, 110)
local RED = Color3.fromRGB(255, 104, 96)
local BUTTONS = { keys = { L = "L", H = "R" }, pad = { L = "RB", H = "RT" }, touch = { L = "ATK", H = "HVY" } }
local HEAD = { ["^"] = "AIR", D = "DASH", C = "COUNTER" }

local st: any = nil
local Strings: any = nil
local function rules(): any
	if not Strings then
		pcall(function()
			Strings = require((game:GetService("ReplicatedStorage") :: any).LifeSim.Hunter:FindFirstChild("ComboStrings") :: any)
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
local function names(): any
	local kind = "keys"
	pcall(function()
		kind = st.opts.input()
	end)
	return BUTTONS[kind] or BUTTONS.keys
end
-- one button's cap
local function cap(parent: Instance, input: string, order: number, lit: boolean?): Frame
	local heavy = input == "H"
	local tint = if heavy then GOLD else C.accentHi
	local f = new("Frame", { Name = "Cap", BackgroundColor3 = if lit then tint else tint:Lerp(Color3.new(0, 0, 0), 0.76), BorderSizePixel = 0, Size = UDim2.fromOffset(22, 20), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = order, Parent = parent }, {
		new("UICorner", { CornerRadius = UDim.new(0, 5) }),
		new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }),
	})
	new("UIStroke", { Color = tint, Thickness = 1, Transparency = 0.35, Parent = f })
	label({ Text = names()[input] or input, TextSize = 12, TextColor3 = if lit then Color3.fromRGB(14, 18, 28) else tint, Parent = f })
	return f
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
	st = { opts = opts, shownUntil = 0, flow = 0, step = 1, done = {}, listFor = nil }
	-- (beside the fight HUD's own string, one line under it: right edge, 0.42 or 0.36 down)
	local size = Vector2.new(1280, 720)
	pcall(function()
		if opts.gui.AbsoluteSize.X > 50 then
			size = opts.gui.AbsoluteSize
		end
	end)
	st.small = size.Y < 480 -- (a phone on its side: the thumb's buttons are there)
	local root = new("Frame", { Name = "Strings", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = opts.gui })
	st.root = root
	local side = new("Frame", { Name = "Side", Visible = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, if size.X >= 700 then 0.42 else 0.36, 80), Size = UDim2.fromOffset(220, 28), Parent = root })
	st.side = side
	st.next = row({ Name = "Next", Size = UDim2.new(1, 0, 0, 18), Parent = side }, 6)
	st.next:FindFirstChildOfClass("UIListLayout").HorizontalAlignment = Enum.HorizontalAlignment.Right
	local bars = row({ Name = "Flow", Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 3), Parent = side }, 3)
	bars:FindFirstChildOfClass("UIListLayout").HorizontalAlignment = Enum.HorizontalAlignment.Right
	st.bars = {}
	for i = 1, 5 do
		st.bars[i] = new("Frame", { Name = "Bar" .. i, BackgroundColor3 = C.accentHi, BackgroundTransparency = 0.8, BorderSizePixel = 0, Size = UDim2.fromOffset(16, 3), LayoutOrder = i, Parent = bars })
	end
	st.tip = label({ Name = "Tip", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.7), AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(1, -24, 0, 20), TextSize = 15, FontFace = F.uiMedium, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.text, TextStrokeTransparency = 0.5, Visible = false, Parent = root })
end

-- ── the four things worth knowing, each until you have done it once ───────────────────────
local TEACH = {
	{ id = "time", text = "Press %L as each blow lands. Fast clicking breaks the string." },
	{ id = "launch", text = "%L %L then %H throws a foe into the air." },
	{ id = "air", text = "It's up there: %L to follow it, %H to slam it down." },
	{ id = "mix", text = "End your strings in different ways. The same ending again does less." },
}
local function say(text: string, color: Color3?, seconds: number)
	st.tip.Text = (string.gsub(string.gsub(text, "%%L", names().L), "%%H", names().H))
	st.tip.TextColor3 = color or C.text
	st.tip.Visible = true
	st.tipUntil = os.clock() + seconds
end
local function teach()
	for _, t in TEACH do
		if not st.done[t.id] then
			if t.id == "air" then
				return -- (said when there is something up there)
			end
			if st.saidFor ~= t.id or os.clock() > (st.tipUntil or 0) + 14 then
				st.saidFor = t.id
				say(t.text, nil, 6)
			end
			return
		end
	end
end
local function learned(id: string)
	if not st.done[id] then
		st.done[id] = true
		if st.saidFor == id then
			st.tipUntil = 0
		end
	end
end

function StringsHud.blow(node: string, family: string?, options: any?, left: number?)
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
			table.insert(steps, names()[input])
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
	if string.sub(node, 1, 2) == "LL" then
		learned("time")
	elseif node == "^LL" or node == "^H" then
		learned("air")
	end
	teach()
end
function StringsHud.word(d: any)
	if not st then
		return
	end
	if d.launched then
		learned("launch")
		if not st.done.air then
			st.saidFor = "air"
			say(TEACH[3].text, GOLD, 2.4)
		end
	elseif type(d.again) == "number" and d.again >= 3 then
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
	if n >= 3 then
		learned("mix")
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
		new("UICorner", { CornerRadius = UDim.new(0, 10) }),
		new("UISizeConstraint", { MaxSize = Vector2.new(520, 420) }),
		new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), PaddingTop = UDim.new(0, 12) }),
	})
	new("UIStroke", { Color = C.accent, Transparency = 0.45, Thickness = 1, Parent = f })
	st.list = f
	label({ Text = "WEAPON STRINGS", TextSize = 18, TextColor3 = C.accentHi, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(0, 24), ZIndex = 31, Parent = f })
	local x = new("TextButton", { Name = "Close", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 6, 0, -4), Size = UDim2.fromOffset(40, 32), BackgroundTransparency = 1, Text = "X", FontFace = F.display, TextSize = 16, TextColor3 = C.sub, ZIndex = 32, Parent = f })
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
			local c = cap(caps, input, k)
			c.ZIndex = 32
			for _, t in c:GetChildren() do
				if t:IsA("TextLabel") then
					t.ZIndex = 33
				end
			end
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

function StringsHud.step()
	if not st then
		return
	end
	local t = os.clock()
	if st.side.Visible and t > st.shownUntil then
		st.side.Visible = false
	end
	if st.tip.Visible and t > (st.tipUntil or 0) then
		st.tip.Visible = false
	end
end

return StringsHud
