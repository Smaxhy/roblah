--[[
	THE FORM'S OWN SLOT (BitLeveling, client; Hunter/Forms): one small round slot beside the ultimate,
	and nothing else on the screen. It fills from the bottom as you fight well; full, it lights up and
	beats, once with a sound; while the form is on it empties as its time runs out. Press it (Z) to take
	the form, and again to end it in one blow. On touch it is one round button of the thumb's.
	HELD instead of pressed, once a day, it calls one of the four Monarchs, for whoever let them go
	(client/KingHold; server/HunterLive/Measure/KingCall): the line beside it says so while a boss is up.

		local slot = FormSlot.new(parent, { touch, size, position, color, press })
		    o.under: its line stands under it, not to its left (a phone held upright)
		    o.hold(down, spent): a finger went down on it: down() while it is; spent() if that turned out to be no press
		slot:paint({ share 0..1, full?, on?, left? seconds, key?, line?, call?, quest? })     cheap: only what changed is written
		    quest = { count, line }: it still sleeps. It fills with the quest that wakes it, counts the step they
		    are at ("4/8"; the last one: "BOSS"), and the line beside it says what to do
		slot:held(share)      how much of the hold is done; 0: let go
		slot:lights(lit?)     the Arch Monarch's six elements on its rim ("101000": which are lit, in Hunter/ArchMonarch.KINDS'
		                      order); nil: none
]]
local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local FormSlot = {}
FormSlot.__index = FormSlot
FormSlot.SAID = 6 -- seconds its line stands there once the form is on

-- a level in a round glass: shown under it, hidden over it
local function level(share: number): NumberSequence
	local k = math.clamp(share, 0.002, 0.998)
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(math.max(0.001, k - 0.001), 0), NumberSequenceKeypoint.new(math.min(0.999, k + 0.001), 1), NumberSequenceKeypoint.new(1, 1) })
end

function FormSlot.new(parent: Instance, o: any): any
	local size = o.size or 46
	local b = new("TextButton", {
		Name = if o.touch then "FormButton" else "SlotZ", AutoButtonColor = false, Text = "", BackgroundColor3 = C.panel, BackgroundTransparency = 0.08, BorderSizePixel = 0,
		AnchorPoint = o.anchor or Vector2.zero, Position = o.position, Size = UDim2.fromOffset(size, size), ZIndex = 4, Parent = parent,
	}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local stroke = new("UIStroke", { Color = C.stroke, Thickness = 1.6, Transparency = 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b })
	local fill = new("Frame", { Name = "Fill", BackgroundColor3 = o.color, BackgroundTransparency = 0.25, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -4, 1, -4), ZIndex = 4, Parent = b }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	-- (-90: the gradient runs from the bottom up)
	local cut = new("UIGradient", { Rotation = -90, Transparency = level(0), Parent = fill })
	local word = new("TextLabel", { Name = "Word", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), FontFace = F.title, TextSize = if size >= 46 then 13 else 12, TextColor3 = C.text, TextStrokeTransparency = 0.45, Text = "FORM", ZIndex = 6, Parent = b })
	local key: any = nil
	if not o.touch then
		key = new("TextLabel", { Name = "Key", BackgroundColor3 = C.shade, BackgroundTransparency = 0.12, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 6, 0, -8), Size = UDim2.fromOffset(0, 21), AutomaticSize = Enum.AutomaticSize.X, FontFace = F.title, TextSize = 14, TextColor3 = C.text, Text = "Z", ZIndex = 7, Parent = b }, {
			new("UICorner", { CornerRadius = Theme.round(5) }), new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }),
		})
	end
	-- (the one line of the fight HUD about it: what your class does while it is on. Beside the slot, off it)
	local line = new("TextLabel", {
		Name = "Rule", BackgroundTransparency = 1, AnchorPoint = if o.touch then Vector2.new(1, 0.5) else Vector2.new(0, 0.5), Position = if o.touch then UDim2.new(0, -8, 0.5, 0) else UDim2.new(1, 12, 0.5, 4),
		Size = UDim2.fromOffset(if o.touch then 132 else 150, 34), FontFace = F.uiBold, TextSize = if o.touch then 12 else 13, TextWrapped = true, TextColor3 = C.text, TextStrokeTransparency = 0.4,
		TextXAlignment = if o.touch then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left, Text = "", Visible = false, ZIndex = 6, Parent = b,
	})
	-- (a phone held upright: the party stands to the left of the button, so its line goes under it, narrow, clear of
	-- the hits at the right edge)
	if o.touch and o.under then
		line.AnchorPoint, line.Position, line.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 1, 7), UDim2.fromOffset(104, 46)
		line.TextXAlignment, line.TextYAlignment = Enum.TextXAlignment.Center, Enum.TextYAlignment.Top
	end
	local down, spent = false, false
	if o.hold then
		b.MouseButton1Down:Connect(function()
			down, spent = true, false
			o.hold(function(): boolean
				return down
			end, function()
				spent = true
			end)
		end)
		for _, name in { "MouseButton1Up", "MouseLeave" } do
			(b :: any)[name]:Connect(function()
				down = false
			end)
		end
	end
	b.Activated:Connect(function()
		down = false
		if spent then
			spent = false -- (held to the end: that was the call, and no press)
			return
		end
		o.press()
	end)
	return setmetatable({ button = b, stroke = stroke, fill = fill, cut = cut, word = word, key = key, line = line, color = o.color, share = -1, state = "", text = "" }, FormSlot)
end
function FormSlot:tint(color: Color3)
	if color ~= self.color then
		self.color, self.state = color, ""
		self.fill.BackgroundColor3 = color
	end
end
-- it beats while it is full: the rim, never the size (nothing beside it moves)
function FormSlot:beat(on: boolean)
	if self.tween then
		self.tween:Cancel()
		self.tween = nil
	end
	if on then
		self.stroke.Transparency = 0
		self.tween = TweenService:Create(self.stroke, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Thickness = 4.5, Transparency = 0.25 })
		self.tween:Play()
	end
end
-- being held: the rim closes in on it (nothing moves, nothing is added)
function FormSlot:held(share: number)
	local on = share > 0
	if on ~= (self.holding == true) then
		self.holding = on
		self:beat(false)
		self.state = ""
	end
	if on then
		self.stroke.Color, self.stroke.Transparency = Theme.tint.gold, 0
		self.stroke.Thickness = 2 + 5 * math.clamp(share, 0, 1)
	end
end
-- (six small lights round the rim, clear of the key's corner)
function FormSlot:lights(lit: string?)
	if lit == self.lit then
		return
	end
	self.lit = lit
	if not lit then
		for _, d in self.dots or {} do
			d.frame.Visible = false
		end
		return
	end
	local Arch = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("ArchMonarch")) :: any
	if not self.dots then
		self.dots = {}
		for i = 1, 6 do
			local a = math.rad(20 + (i - 1) * 52)
			local edge = new("UIStroke", { Color = C.shade, Thickness = 1.5 })
			self.dots[i] = {
				edge = edge,
				frame = new("Frame", {
					Name = "Light" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + 0.5 * math.cos(a), 0.5 + 0.5 * math.sin(a)), Size = UDim2.fromOffset(9, 9),
					BorderSizePixel = 0, ZIndex = 5, Parent = self.button,
				}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), edge }),
			}
		end
	end
	for i, d in self.dots do
		local on = string.sub(lit, i, i) == "1"
		d.frame.Visible = true
		d.frame.BackgroundColor3 = if on then Arch.glow(Arch.KINDS[i]) else C.panel
		d.edge.Color = if on then C.shade else C.stroke
	end
end
function FormSlot:paint(v: any)
	if self.holding then
		return
	end
	local share = math.floor(math.clamp(v.share, 0, 1) * 50 + 0.5) / 50
	if share ~= self.share then
		self.share = share
		self.cut.Transparency = level(share)
	end
	local quest = v.quest
	local state = if v.on then "on" elseif quest then "asleep" elseif v.full then "full" else "filling"
	if state ~= self.state then
		self.state = state
		self:beat(state == "full")
		if state ~= "full" then
			self.stroke.Thickness, self.stroke.Transparency = if state == "on" then 3 else 1.6, if state == "on" then 0 else 0.4
		end
		self.stroke.Color = if state == "filling" or state == "asleep" then C.stroke else self.color
		self.fill.BackgroundTransparency = if state == "filling" or state == "asleep" then 0.45 else 0.12
		self.word.TextColor3 = if state == "filling" then C.sub else C.text
	end
	-- (what the form does is said as it comes; after that it stood there over the fight for a whole minute)
	self.onAt = if v.on then self.onAt or os.clock() else nil
	local line = if v.on and v.line then (if os.clock() - self.onAt < FormSlot.SAID then v.line else "") elseif quest and not v.call then quest.line else v.call or ""
	if self.line.Text ~= line then
		self.line.Text = line
		self.line.Visible = line ~= ""
	end
	local text = if v.on then tostring(math.max(0, math.ceil(v.left or 0))) elseif quest then quest.count elseif v.full then "READY" else "FORM"
	if text ~= self.text then
		self.text = text
		self.word.Text = text
		self.word.TextSize = if v.on or (quest and #text <= 3) then 17 elseif quest and #text > 4 then 13 elseif #text > 4 then 12 else 13
	end
	if self.key and v.key and self.key.Text ~= v.key then
		self.key.Text = v.key
	end
end
return FormSlot
