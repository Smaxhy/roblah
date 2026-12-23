--[[
	YOUR STRING, UNDER THE FIGHT (BitLeveling, client): a small strip that says what you have pressed,
	what each button would do next, and how your fight is flowing; a line that teaches the four things
	worth knowing the first time you do them; and the list of what your weapon can do.

	  strip   [L][L][R]  RISING MOON  LAUNCH          the blow just made
	          L go on    R LAUNCH                     what comes next (only while it can)
	          five bars                               FLOW: endings that aren't the same one again
	  list    every string of the weapon in hand (the Strings key, or a tap on the strip)

	Left and right are the mouse's two buttons; on a controller RB and RT, on touch ATK and HVY.

		StringsHud.start({ gui, input = function() -> "keys" | "pad" | "touch", key = function() -> string })
		StringsHud.blow(node, family, options)     your blow began (options: ComboStrings.options)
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
	local root = new("Frame", { Name = "Strings", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.655), Size = UDim2.fromOffset(340, 82), Parent = opts.gui })
	st.root = root
	local strip = new("TextButton", { Name = "Strip", Visible = false, Text = "", AutoButtonColor = false, BackgroundColor3 = C.panel, BackgroundTransparency = 0.24, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 20), Size = UDim2.fromOffset(0, 54), AutomaticSize = Enum.AutomaticSize.X, Parent = root }, {
		new("UICorner", { CornerRadius = UDim.new(0, 8) }),
		new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
		new("UISizeConstraint", { MinSize = Vector2.new(150, 0) }),
	})
	st.strip = strip
	strip.Activated:Connect(function()
		StringsHud.toggle(st.family)
	end)
	st.made = row({ Name = "Made", Position = UDim2.fromOffset(0, 4), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(1, 0, 0, 22), Parent = strip }, 5)
	st.next = row({ Name = "Next", Position = UDim2.fromOffset(0, 27), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(1, 0, 0, 20), Parent = strip }, 6)
	local bars = row({ Name = "Flow", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 7), Size = UDim2.new(1, 0, 0, 4), Parent = strip }, 3)
	st.bars = {}
	for i = 1, 5 do
		st.bars[i] = new("Frame", { Name = "Bar" .. i, BackgroundColor3 = C.accentHi, BackgroundTransparency = 0.8, BorderSizePixel = 0, Size = UDim2.fromOffset(24, 3), LayoutOrder = i, Parent = bars })
	end
	st.tip = label({ Name = "Tip", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -4), AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(1, 120, 0, 20), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.text, TextStrokeTransparency = 0.5, Visible = false, Parent = root })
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

function StringsHud.blow(node: string, family: string?, options: any?)
	if not st then
		return
	end
	local SM = rules()
	st.family = family
	st.shownUntil = os.clock() + 1.7
	st.strip.Visible = true
	clear(st.made)
	clear(st.next)
	local move = SM and (if node == "H" then { does = "heavy" } else SM.of(family)[node])
	if node == "F" then
		label({ Text = "TOO FAST", TextColor3 = RED, TextSize = 14, LayoutOrder = 1, Parent = st.made })
	else
		local head, list = parts(node)
		if head then
			label({ Text = head, TextColor3 = C.sub, TextSize = 12, LayoutOrder = 0, Parent = st.made })
		end
		for i, input in list do
			cap(st.made, input, i, i == #list)
		end
		local d = move and SM.DOES[move.does]
		if move and move.fin ~= false and d and (move.name or node == "H") then
			if move.name then
				label({ Text = string.upper(move.name), TextColor3 = C.text, TextSize = 14, LayoutOrder = 20, Parent = st.made })
			end
			label({ Text = d.word, TextColor3 = GOLD, TextSize = 12, LayoutOrder = 21, Parent = st.made })
		end
	end
	local any = false
	for i, input in { "L", "H" } do
		local to = options and options[input]
		if to then
			any = true
			cap(st.next, input, i * 2 - 1)
			local d = SM and SM.DOES[to.does]
			label({ Text = if d and to.does ~= "chain" then d.word elseif to.does == "chain" then "FINISH" else "go on", TextColor3 = if input == "H" then GOLD else C.sub, TextSize = 12, LayoutOrder = i * 2, Parent = st.next })
		end
	end
	if not any and node ~= "F" then
		label({ Text = "new string", TextColor3 = C.faint, TextSize = 12, Parent = st.next })
	end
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
	if st.strip.Visible and t > st.shownUntil then
		st.strip.Visible = false
	end
	if st.tip.Visible and t > (st.tipUntil or 0) then
		st.tip.Visible = false
	end
end

return StringsHud
