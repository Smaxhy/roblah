--[[
	Tiny UI toolkit: Instance builder + the "file" style components.
		Kit.new("Frame", { Size = ..., Parent = ... }, { children... })
	Function-valued props are connected as events: Activated = function() end
]]

local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local Layers = require(script.Parent:WaitForChild("Layers")) :: any -- (one window at a time)
local Motion = require(script.Parent.Motion)
local C = Theme.colors
local F = Theme.fonts

local Kit = {}

-- one property a real Roblox won't take (a name it doesn't have, a value of the wrong type) is
-- skipped and said once, not fatal: the rest of the screen still builds (and, in Studio, the
-- health block names it: Hunter/Health "ui")
local function setProp(inst: any, k: string, v: any)
	inst[k] = v
end
local function connectProp(inst: any, k: string, fn: any)
	inst[k]:Connect(fn)
end
local said: { [string]: boolean } = {}
local function badProp(className: string, k: any, err: any)
	local key = className .. "." .. tostring(k)
	if said[key] then
		return
	end
	said[key] = true
	warn("[BitLeveling] " .. key .. " can't be set: " .. tostring(err))
	pcall(function()
		local hunter = game:GetService("ReplicatedStorage"):FindFirstChild("LifeSim")
		local mod = hunter and hunter:FindFirstChild("Hunter") and hunter.Hunter:FindFirstChild("Health")
		if mod then
			require(mod :: any).fail("ui", key .. ": " .. tostring(err))
		end
	end)
end
Kit.badProps = said

function Kit.new(className: string, props, children)
	local inst = Instance.new(className)
	local parent = nil
	if props then
		for k, v in props do
			if k == "Parent" then
				parent = v
			elseif type(v) == "function" then
				local ok, err = pcall(connectProp, inst, k, v)
				if not ok then
					badProp(className, k, err)
				end
			else
				local ok, err = pcall(setProp, inst, k, v)
				if not ok then
					badProp(className, k, err)
				end
			end
		end
	end
	if children then
		for _, child in children do
			child.Parent = inst
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local new = Kit.new

-- THE ACCENT CHANGED (you got a class): everything on the screen drawn in the old accent takes
-- the new one. Once per class, so a plain walk over the player's screens is cheap enough.
local ACCENT_PROPS = {
	{ "GuiObject", { "BackgroundColor3" } },
	{ "TextLabel", { "TextColor3" } },
	{ "TextButton", { "TextColor3" } },
	{ "TextBox", { "TextColor3" } },
	{ "ImageLabel", { "ImageColor3" } },
	{ "ScrollingFrame", { "ScrollBarImageColor3" } },
	{ "UIStroke", { "Color" } },
}
function Kit.repaint(root: Instance, from: any, to: any): number
	local n = 0
	local function near(a: Color3, b: Color3): boolean
		return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.006
	end
	for _, d in root:GetDescendants() do
		for _, row in ACCENT_PROPS do
			if d:IsA(row[1]) then
				for _, prop in row[2] do
					for key, old in from do
						if to[key] and near((d :: any)[prop], old) then
							(d :: any)[prop] = to[key]
							n += 1
							break
						end
					end
				end
			end
		end
	end
	return n
end
Theme.onAccent(function(from, to)
	pcall(function()
		local lp = game:GetService("Players").LocalPlayer
		local gui = lp and lp:FindFirstChildOfClass("PlayerGui")
		if gui then
			Kit.repaint(gui, from, to)
		end
	end)
end)

function Kit.tween(inst: Instance, time: number, props, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	-- (UI/Motion) with reduced motion things that move get there at once; Lite moves them faster
	if Motion.level ~= "full" then
		return Motion.tween(inst, time, props, style, dir)
	end
	local t = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

function Kit.corner(radius: number?)
	local r = radius or Theme.sizes.corner
	-- (graphite) one family of corners: a tag 5, a row or a button 8, a window 12
	if Theme.flags.graphite then
		return new("UICorner", { CornerRadius = Theme.round(if r == 4 then 5 else r) })
	end
	-- (Theme.flags.glow) the rounded style: the kit's hard 2-4 px corners all come out soft
	if Theme.flags.glow and not Theme.flags.system and r < 6 then
		r = 6
	elseif Theme.flags.system then
		-- (the status-window look: crisp, nearly square corners, so the L-brackets sit on them)
		r = math.min(r, 4)
	end
	return new("UICorner", { CornerRadius = UDim.new(0, r) })
end

function Kit.round()
	return new("UICorner", { CornerRadius = UDim.new(1, 0) })
end

function Kit.stroke(color: Color3?, thickness: number?, transparency: number?)
	return new("UIStroke", {
		Color = color or C.stroke,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function Kit.padding(t: number, r: number?, b: number?, l: number?)
	return new("UIPadding", {
		PaddingTop = UDim.new(0, t),
		PaddingRight = UDim.new(0, r or t),
		PaddingBottom = UDim.new(0, b or t),
		PaddingLeft = UDim.new(0, l or r or t),
	})
end

function Kit.list(padding: number?, direction: Enum.FillDirection?, hAlign: Enum.HorizontalAlignment?, vAlign: Enum.VerticalAlignment?)
	return new("UIListLayout", {
		Padding = UDim.new(0, padding or 0),
		FillDirection = direction or Enum.FillDirection.Vertical,
		HorizontalAlignment = hAlign or Enum.HorizontalAlignment.Left,
		VerticalAlignment = vAlign or Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
end

function Kit.gradient(top: Color3, bottom: Color3, rotation: number?)
	return new("UIGradient", {
		Color = ColorSequence.new(top, bottom),
		Rotation = rotation or 90,
	})
end

-- Four L-shaped brackets in the corners of a frame (the file's signature).
-- A UIPadding on a frame also moves anything drawn inside it, even through a Folder. Decorations
-- (brackets, stripes) belong on the frame's real edges: this keeps `holder` stretched over
-- the whole frame, padding or not, now and when a padding is added later.
local function overPadding(frame: GuiObject, holder: GuiObject)
	local function place()
		local pad = frame:FindFirstChildOfClass("UIPadding")
		local l = if pad then pad.PaddingLeft.Offset else 0
		local r = if pad then pad.PaddingRight.Offset else 0
		local t = if pad then pad.PaddingTop.Offset else 0
		local b = if pad then pad.PaddingBottom.Offset else 0
		holder.Position = UDim2.fromOffset(-l, -t)
		holder.Size = UDim2.new(1, l + r, 1, t + b)
	end
	frame.ChildAdded:Connect(function(child)
		if child:IsA("UIPadding") then
			place()
		end
	end)
	-- (deferred calls can land after the frame is gone: a panel closed in the same frame)
	local function later()
		pcall(place)
	end
	frame.ChildRemoved:Connect(function(child)
		if child:IsA("UIPadding") then
			task.defer(later)
		end
	end)
	place()
	-- a padding is usually added on the line after the panel is made
	task.defer(later)
end

Kit.overPadding = overPadding

-- (Theme.flags.glow) a rounded panel's corners can't carry L-brackets: the frame's own outline
-- lights up in the bracket's color instead, with two bright ticks along the top-left and
-- bottom-right edges, clear of the rounding
local function glowTicks(frame: GuiObject, color: Color3, len: number)
	local layer = new("Folder", { Name = "BracketsLayer", Parent = frame })
	local holder = new("Frame", {
		Name = "Brackets",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = (frame.ZIndex or 1) + 1,
		Parent = layer,
	})
	local r = Theme.sizes.corner + 2
	local L = math.max(14, len * 2)
	local function tick(anchor: Vector2, pos: UDim2, size: UDim2)
		new("Frame", {
			Name = "Tick",
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			AnchorPoint = anchor,
			Position = pos,
			Size = size,
			ZIndex = holder.ZIndex,
			Parent = holder,
		}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	end
	tick(Vector2.new(0, 0.5), UDim2.fromOffset(r, 0), UDim2.fromOffset(L, 2))
	tick(Vector2.new(0.5, 0), UDim2.fromOffset(0, r), UDim2.fromOffset(2, math.floor(L * 0.6)))
	tick(Vector2.new(1, 0.5), UDim2.new(1, -r, 1, 0), UDim2.fromOffset(L, 2))
	tick(Vector2.new(0.5, 1), UDim2.new(1, 0, 1, -r), UDim2.fromOffset(2, math.floor(L * 0.6)))
	local stroke = frame:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = color
		stroke.Transparency = math.min(stroke.Transparency, 0.35)
		stroke.Thickness = math.max(stroke.Thickness, 1.5)
	else
		Kit.stroke(color, 1.5, 0.35).Parent = frame
	end
	overPadding(frame, holder)
	return holder
end

function Kit.brackets(frame: GuiObject, color: Color3?, len: number?, thick: number?, inset: number?)
	if Theme.flags.graphite then
		-- (no corner brackets: a panel that is marked out gets its keyline in that colour, thin)
		local line = frame:FindFirstChildOfClass("UIStroke")
		if color and color ~= C.accent and color ~= C.accentHi and color ~= C.stroke and color ~= C.strokeHi and color ~= C.ink then
			if line then
				line.Color = color
				line.Transparency = 0.45
			else
				Kit.stroke(color, 1, 0.45).Parent = frame
			end
		end
		local layer = new("Folder", { Name = "BracketsLayer", Parent = frame })
		return new("Frame", { Name = "Brackets", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = layer })
	end
	if Theme.flags.glow and not Theme.flags.system then
		return glowTicks(frame, color or C.accent, len or 10)
	end
	local l, t, i = len or 10, thick or 2, inset or -1
	-- The corners sit inside a Folder: they still draw over the frame, but a
	-- UIListLayout on the frame only arranges direct children, so they never get
	-- stacked into the list along with the frame's real content.
	local layer = new("Folder", { Name = "BracketsLayer", Parent = frame })
	local holder = new("Frame", {
		Name = "Brackets",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = (frame.ZIndex or 1) + 1,
		Parent = layer,
	})
	for _, corner in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
		local x, y = corner[1], corner[2]
		local px = if x == 0 then i else -i
		local py = if y == 0 then i else -i
		new("Frame", {
			BackgroundColor3 = color or C.accent,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(x, y),
			Position = UDim2.new(x, px, y, py),
			Size = UDim2.fromOffset(l, t),
			ZIndex = holder.ZIndex,
			Parent = holder,
		})
		new("Frame", {
			BackgroundColor3 = color or C.accent,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(x, y),
			Position = UDim2.new(x, px, y, py),
			Size = UDim2.fromOffset(t, l),
			ZIndex = holder.ZIndex,
			Parent = holder,
		})
	end
	overPadding(frame, holder)
	return holder
end

-- Diagonal warning stripes across a frame.
function Kit.stripes(frame: GuiObject, color: Color3, transparency: number?, count: number?)
	-- NumberSequence allows at most 20 keypoints: 3 per stripe, so 6 stripes max
	local n = math.clamp(count or 6, 1, 6)
	local alpha = transparency or 0.7
	local keys = {}
	for s = 0, n - 1 do
		local a = s / n
		local b = (s + 0.5) / n
		table.insert(keys, NumberSequenceKeypoint.new(a, alpha))
		table.insert(keys, NumberSequenceKeypoint.new(b - 0.001, alpha))
		table.insert(keys, NumberSequenceKeypoint.new(b, 1))
	end
	table.insert(keys, NumberSequenceKeypoint.new(1, 1))
	-- in a Folder for the same reason as the brackets: list layouts skip it
	local folder = new("Folder", { Name = "StripesLayer", Parent = frame })
	local layer = new("Frame", {
		Name = "Stripes",
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = frame.ZIndex,
		Parent = folder,
	}, {
		new("UIGradient", { Transparency = NumberSequence.new(keys), Rotation = 35 }),
	})
	overPadding(frame, layer)
	return layer
end

-- Uppercase condensed label.
function Kit.caps(props)
	local defaults = {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 16),
		TextXAlignment = Enum.TextXAlignment.Left,
		FontFace = F.displayMed,
		TextSize = 13,
		TextColor3 = C.sub,
		Text = "",
	}
	for k, v in props do
		defaults[k] = v
	end
	defaults.Text = string.upper(defaults.Text)
	return new("TextLabel", defaults)
end

-- Text label that wraps and grows vertically with its content.
function Kit.text(props)
	local defaults = {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		FontFace = F.serif,
		TextSize = 14,
		TextColor3 = C.text,
		Text = "",
	}
	for k, v in props do
		defaults[k] = v
	end
	return new("TextLabel", defaults)
end

-- DEPTH: a surface lit from above. The color it's given is its top; it shades down from there.
-- (A UIGradient multiplies, so it can only darken: surfaces that want depth start a little
-- lighter than the flat color they replace.)
local DEPTH_PANEL = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 152, 162)) -- art: shading, multiplied with the colour under it
local DEPTH_FLAT = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(196, 206, 226)) -- art: shading, multiplied with the colour under it
local DEPTH_SOFT = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(204, 204, 210)) -- art: shading, multiplied with the colour under it
local PANEL_TOP = Color3.fromRGB(21, 24, 30) -- art: shading, multiplied with the colour under it

function Kit.depth(frame: Instance, soft: boolean?)
	return new("UIGradient", { Name = "Depth", Rotation = 90, Color = if Theme.flags.graphite then DEPTH_FLAT elseif soft then DEPTH_SOFT else DEPTH_PANEL, Parent = frame })
end

-- a hairline of light along a frame's top edge (kept on the real edge, padding or not)
function Kit.sheen(frame: GuiObject, strength: number?)
	if Theme.flags.graphite then
		return nil -- (graphite is lit by its keyline alone)
	end
	local layer = new("Folder", { Name = "SheenLayer", Parent = frame })
	local holder = new("Frame", { Name = "Sheen", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = frame.ZIndex, Parent = layer })
	new("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1 - (strength or 0.07),
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(3, 1),
		Size = UDim2.new(1, -6, 0, 1),
		ZIndex = frame.ZIndex,
		Parent = holder,
	})
	overPadding(frame, holder)
	return holder
end

-- an inner edge: a hairline of light one pixel inside the outline, so a panel reads as a pane of
-- glass with depth rather than a flat box (kept on the real edge, padding or not)
function Kit.inner(frame: GuiObject, radius: number?, strength: number?)
	local layer = new("Folder", { Name = "InnerLayer", Parent = frame })
	local holder = new("Frame", { Name = "Inner", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = frame.ZIndex, Parent = layer })
	new("Frame", {
		Name = "Edge",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(2, 2),
		Size = UDim2.new(1, -4, 1, -4),
		ZIndex = frame.ZIndex,
		Parent = holder,
	}, {
		new("UICorner", { CornerRadius = UDim.new(0, math.max(0, (radius or Theme.sizes.corner) - 2)) }),
		new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1, Transparency = 1 - (strength or 0.1), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
	overPadding(frame, holder)
	return holder
end

-- a bar of color down a frame's left edge (on the real edge, padding or not)
function Kit.edge(frame: GuiObject, color: Color3, width: number?)
	local layer = new("Folder", { Name = "EdgeLayer", Parent = frame })
	local holder = new("Frame", { Name = "Edge", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = frame.ZIndex, Parent = layer })
	new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.new(0, width or 3, 1, 0), ZIndex = frame.ZIndex, Parent = holder })
	overPadding(frame, holder)
	return holder
end

-- (system) a line of blue light across a window's top edge, brightest in the middle
function Kit.headline(frame: GuiObject, color: Color3?)
	if Theme.flags.graphite then
		return nil
	end
	local layer = new("Folder", { Name = "HeadlineLayer", Parent = frame })
	local holder = new("Frame", { Name = "Headline", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = (frame.ZIndex or 1) + 1, Parent = layer })
	new("Frame", {
		BackgroundColor3 = color or C.accentHi,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, 2),
		ZIndex = holder.ZIndex,
		Parent = holder,
	}, {
		new("UIGradient", { Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.55), NumberSequenceKeypoint.new(0.5, 0.05),
			NumberSequenceKeypoint.new(0.8, 0.55), NumberSequenceKeypoint.new(1, 1),
		}) }),
	})
	-- (and a soft glow under it, fading down into the window)
	new("Frame", {
		BackgroundColor3 = color or C.accent,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 2),
		Size = UDim2.new(1, 0, 0, 18),
		ZIndex = holder.ZIndex,
		Parent = holder,
	}, {
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.86, 1) }),
	})
	overPadding(frame, holder)
	return holder
end

-- how faint a panel's silver keyline is (a selected row's is 0.35)
Kit.KEYLINE = 0.8

-- Panel: a dark box lit from above, with a hairline border (and optional brackets).
function Kit.panel(props, children, bracketColor: Color3?)
	-- (solid: a panel that lets even a little through shows ghosts of whatever is under it)
	local defaults = {
		BackgroundColor3 = C.panel,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	}
	for k, v in props do
		defaults[k] = v
	end
	local lit = defaults.BackgroundTransparency ~= 1
	local top = if Theme.flags.graphite then C.panel elseif Theme.style then C.panel:Lerp(C.panelHi, 0.55) else PANEL_TOP
	if lit and defaults.BackgroundColor3 == C.panel then
		defaults.BackgroundColor3 = top
	end
	local frame = new("Frame", defaults, children)
	if Theme.flags.graphite then
		-- one navy pane, a little lighter at its top, and one thin light-blue keyline
		Kit.corner(Theme.sizes.corner).Parent = frame
		if lit then
			Kit.stroke(C.strokeHi, 1, Kit.KEYLINE).Parent = frame
		end
	elseif Theme.flags.system then
		-- a status window: navy glass, a glowing blue edge, a light-line across its top and
		-- bright L-brackets in its corners
		Kit.corner(Theme.sizes.corner).Parent = frame
		Kit.stroke(C.accent, 1.2, 0.42).Parent = frame
		if lit then
			Kit.inner(frame, Theme.sizes.corner, 0.06)
			Kit.headline(frame)
			if not bracketColor then
				Kit.brackets(frame, C.accentHi, 9, 2, -1)
			end
		end
	elseif Theme.flags.glow then
		-- a soft mana outline, the way the title's panels are drawn, and a faint inner edge
		Kit.corner(Theme.sizes.corner).Parent = frame
		Kit.stroke(C.accent, 1.2, 0.72).Parent = frame
		if lit then
			Kit.inner(frame, Theme.sizes.corner)
		end
	else
		Kit.corner(3).Parent = frame
		Kit.stroke(C.stroke, 1, 0.1).Parent = frame
	end
	if lit then
		Kit.depth(frame, defaults.BackgroundColor3 ~= top)
		Kit.sheen(frame)
	end
	if bracketColor then
		Kit.brackets(frame, bracketColor, 10, 2, -1)
	end
	return frame
end

-- (read when a button is made: a game's colors arrive with hello, after this module loads. A
-- game without a style keeps the colors as they were when the kit loaded, as it always has.)
local KIT_STYLES = {
	primary = { bg = C.accent, text = C.ink, stroke = C.accentHi },
	secondary = { bg = C.panelHi, text = C.text, stroke = C.stroke },
	ghost = { bg = C.panelLo, text = C.sub, stroke = C.stroke },
	paper = { bg = C.paperHi, text = C.ink, stroke = C.paperEdge },
	danger = { bg = C.crimsonLo, text = Color3.fromRGB(255, 214, 208), stroke = C.crimson }, -- art: the look of a game with no style
}
local function styleOf(name: string?)
	if not Theme.style then
		return KIT_STYLES[name or "secondary"] or KIT_STYLES.secondary
	end
	if Theme.flags.graphite then
		if name == "primary" then
			return { bg = C.accent, text = C.onAccent, stroke = C.accentHi, rest = 1 }
		elseif name == "ghost" then
			return { bg = C.panel, text = C.sub, stroke = C.strokeHi, rest = 0.8 }
		elseif name == "danger" then
			return { bg = C.crimsonLo, text = C.crimsonHi, stroke = C.crimson, rest = 0.6 }
		end
		return { bg = C.panelHi, text = C.text, stroke = C.strokeHi, rest = 0.86 }
	end
	if name == "primary" and Theme.flags.system then
		-- (a status window's button: deep blue, a bright glowing edge, white capitals)
		return { bg = C.accentLo, text = C.text, stroke = C.accentHi }
	elseif name == "primary" then
		return { bg = C.accent, text = C.onAccent or C.ink, stroke = C.accentHi }
	elseif name == "ghost" then
		return { bg = C.panelLo, text = C.sub, stroke = C.stroke }
	elseif name == "paper" then
		return { bg = C.paperHi, text = C.ink, stroke = C.paperEdge }
	elseif name == "danger" then
		return { bg = C.crimsonLo, text = if Theme.style then C.text else Color3.fromRGB(255, 214, 208), stroke = C.crimson } -- art: shading, or the look of a game with no style
	end
	return { bg = C.panelHi, text = C.text, stroke = C.stroke }
end
Kit.styleOf = styleOf

-- the click a button makes by what it does (client/UiSounds plays it unless the app's own sound
-- for that press leads): a primary button confirms, a danger one warns, a way out goes back
local BACK_WORDS = { X = true, BACK = true, CLOSE = true, CANCEL = true, ["NOT NOW"] = true, DONE = true }
local function kindOf(opts): string?
	if opts.sound ~= nil then
		return if opts.sound == false then nil else opts.sound
	end
	local style = opts.style or "secondary"
	if style == "primary" then
		return "confirm"
	elseif style == "danger" then
		return "danger"
	end
	local word = string.upper(tostring(opts.text or ""))
	if BACK_WORDS[word] or string.sub(word, 1, 4) == "BACK" or string.sub(word, 1, 3) == "‹" then
		return "back"
	end
	return nil
end
Kit.soundKind = kindOf

-- A SMALL ACTION IN A ROW (BUY, SELL 1, CLAIM...): what it is filled with and its words' colour,
-- from the colour its screen used to paint it. Gold, orange and green said "this is the thing to
-- press": the accent. Red is a danger. The rest are a lighter graphite.
function Kit.face(color: Color3?, enabled: boolean?): (Color3, Color3)
	if enabled == false then
		return C.panel, C.faint
	end
	local c = color or C.panelHi
	local warm = c.R > 0.75 and c.G > 0.5 and c.B < 0.62
	local green = c.G > 0.72 and c.R < 0.7 and c.B < 0.75
	if c == C.accent or warm or green then
		return C.accent, C.onAccent
	elseif c.R > 0.7 and c.G < 0.5 then
		return C.crimsonLo, C.crimsonHi
	end
	return C.panelHi:Lerp(Color3.new(1, 1, 1), 0.1), C.text
end
-- a chip that can be picked: on, it wears the accent's tint; off, plain graphite
function Kit.pickFace(on: boolean?): (Color3, Color3)
	if on then
		return C.panelHi:Lerp(C.accent, 0.28), C.text
	end
	return C.panelHi, C.sub
end

-- every button filled with the accent follows it when it changes (you got a class)
local primaries: { [Instance]: () -> () } = setmetatable({}, { __mode = "k" }) :: any
Theme.onAccent(function()
	for b, fn in primaries do
		if Kit.alive(b) then
			pcall(fn)
		end
	end
end)

-- Button with press feedback. Returns the button, a setEnabled(bool) function and a
-- setLoading(bool) function. Labels are set in condensed caps unless opts.plain is true.
-- (UI/Motion) every one lifts and lights on hover, squashes on a press with a ripple from the
-- press point, shows a focus ring when a pad or the keyboard selects it, clicks by its kind
-- (opts.sound: "confirm" | "back" | "danger" | false), and runs its onClick once at a time: a
-- second press while it runs is dropped, and one that takes a while shows a spinner.
-- opts.pressScale changes how far a press moves it; opts.cooldown (seconds) keeps a
-- submit from being pressed again straight after.
-- opts.locked = "Level 20": it can't be used yet. It keeps its place, dark, with a small lock and
-- what it needs under its words; a press answers "no" and shakes it, and nothing runs.
function Kit.button(opts)
	if type(opts.locked) == "string" then
		local o = table.clone(opts)
		o.locked, o.onClick, o.style = nil, nil, "ghost"
		o.sound = "deny"
		o.text = ""
		o.ripple = false
		local b, setEnabled, setLoading = Kit.button(o)
		b:SetAttribute("Locked", opts.locked)
		local z = (opts.zIndex or 1) + 1
		local lines = new("Frame", { Name = "Lock", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = b }, { Kit.list(0, nil, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center) })
		new("TextLabel", { Name = "What", BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, 18), Text = if opts.plain then opts.text or "" else string.upper(opts.text or ""), FontFace = F.display, TextSize = 14, TextColor3 = C.faint, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 1, ZIndex = z, Parent = lines })
		local need = new("Frame", { Name = "Need", BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, 15), LayoutOrder = 2, ZIndex = z, Parent = lines }, { Kit.list(5, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center) })
		-- (the lock, drawn: a body and its bow)
		local mark = new("Frame", { Name = "Mark", BackgroundTransparency = 1, Size = UDim2.fromOffset(9, 12), LayoutOrder = 1, ZIndex = z, Parent = need })
		new("Frame", { BackgroundColor3 = C.sub, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 5), Size = UDim2.fromOffset(9, 7), ZIndex = z, Parent = mark }, { Kit.corner(3) })
		new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 1), Size = UDim2.fromOffset(5, 6), ZIndex = z, Parent = mark }, { Kit.round(), Kit.stroke(C.sub, 1.4) })
		new("TextLabel", { Name = "Words", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 15), AutomaticSize = Enum.AutomaticSize.X, Text = opts.locked, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = z, Parent = need })
		b.Activated:Connect(function()
			Kit.shake(lines, 3, 0.16)
		end)
		return b, setEnabled, setLoading
	end
	local style = styleOf(opts.style or "secondary")
	local custom = opts.bg or opts.strokeColor or opts.textColor
	-- (opts.bg / opts.strokeColor / opts.textColor: a button in a color of its own, a move card
	-- tinted by what it does, still lit on hover and sunk on a press)
	if opts.bg or opts.strokeColor or opts.textColor then
		style = { bg = opts.bg or style.bg, text = opts.textColor or style.text, stroke = opts.strokeColor or style.stroke }
	end
	local enabled = opts.enabled ~= false
	local glow = Theme.flags.glow
	-- (a face with two cut corners, the menu's: a plate that follows the button's colour. The one main
	-- button of a screen always has it; opts.cut gives it to another, opts.cut = false to none)
	local cut = Theme.flags.graphite and (opts.cut or (opts.cut == nil and (opts.style or "secondary") == "primary" and not opts.corner and (if opts.size and opts.size.Y.Scale == 0 and opts.size.Y.Offset < 36 then 7 else 10)))
	-- (a button as wide as its page is never lower than a thumb needs)
	local size = opts.size or UDim2.new(1, 0, 0, 44)
	if size.X.Scale == 1 and size.Y.Scale == 0 and size.Y.Offset >= 32 and size.Y.Offset < 44 and not opts.position and not opts.anchor and Kit.thumb() == 44 then
		size = UDim2.new(size.X.Scale, size.X.Offset, 0, 44)
	end
	local btn = new("TextButton", {
		Name = opts.name or "Button",
		AutoButtonColor = false,
		BackgroundColor3 = style.bg,
		BorderSizePixel = 0,
		Size = size,
		Position = opts.position,
		AnchorPoint = opts.anchor,
		Text = if opts.plain then (opts.text or "") else string.upper(opts.text or ""),
		RichText = true,
		TextWrapped = true,
		FontFace = opts.font or (if opts.plain then F.uiBold else F.display),
		TextSize = opts.textSize or 16,
		TextColor3 = style.text,
		LayoutOrder = opts.order or 0,
		AutomaticSize = opts.autoSize,
		ZIndex = opts.zIndex or 1,
	})
	Kit.corner(opts.corner or Theme.sizes.corner).Parent = btn
	-- (glow) the outline is the style's own color, brighter on hover; a primary button is lit
	-- top to bottom like the title's PLAY
	local restStroke = if Theme.flags.graphite then (if opts.strokeColor then 0.55 else style.rest or 0.86) elseif Theme.flags.system then 0.2 elseif glow then 0.45 else 0.2
	local stroke = Kit.stroke(style.stroke, if glow then 1.4 else 1, restStroke)
	stroke.Parent = btn
	local face = nil
	local made = false
	if cut then
		stroke.Enabled = false
		face = Kit.cut(btn, { color = style.bg, cut = cut, line = style.stroke, lineAlpha = 0.6, zIndex = 0 })
		-- (the plate reaches past whatever padding the button has, its own or one a page gives it later: a
		-- BID button's plate was as wide as its words and no wider)
		btn.ChildAdded:Connect(function(pad)
			if pad:IsA("UIPadding") then
				local l, r, t, b = pad.PaddingLeft.Offset, pad.PaddingRight.Offset, pad.PaddingTop.Offset, pad.PaddingBottom.Offset
				face.Position, face.Size = UDim2.fromOffset(-l, -t), UDim2.new(1, l + r, 1, t + b)
			end
		end)
		-- (the plate lies over the button's own words, so they stand on it once more)
		local word = new("TextLabel", { Name = "Say", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), RichText = true, TextWrapped = true, FontFace = btn.FontFace, ZIndex = 1, Parent = btn })
		for _, prop in { "Text", "TextSize", "TextColor3", "TextTransparency", "TextXAlignment", "TextTruncate", "FontFace" } do
			local function same()
				(word :: any)[prop] = (btn :: any)[prop]
			end
			same()
			btn:GetPropertyChangedSignal(prop):Connect(same)
		end
		local function paint()
			if made and not btn.Parent then
				return -- (its page went with the press, its last colour is still on the way)
			end
			-- (dimmed: sunk toward the graphite, not see-through)
			local c = if btn:GetAttribute("Off") then btn.BackgroundColor3:Lerp(C.panel, 0.62) else btn.BackgroundColor3
			for _, f in face:GetChildren() do
				if f:GetAttribute("Face") then
					(f :: any).BackgroundColor3 = c
				end
			end
		end
		btn:GetPropertyChangedSignal("BackgroundColor3"):Connect(paint)
		btn:GetAttributeChangedSignal("Off"):Connect(paint)
	end
	if cut then
		-- (the plate is the whole of it)
	elseif Theme.flags.system and (opts.style or "secondary") == "primary" then
		-- (lit from inside: brighter blue at the top, deep at the bottom; a glow line on top)
		new("UIGradient", { Name = "Depth", Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 170, 210)), Parent = btn }) -- art: shading, or the look of a game with no style
		Kit.headline(btn)
	elseif glow and (opts.style or "secondary") == "primary" then
		new("UIGradient", { Name = "Depth", Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(196, 214, 240)), Parent = btn }) -- art: shading, or the look of a game with no style
	else
		Kit.depth(btn, true)
	end
	if opts.padding then
		Kit.padding(opts.padding).Parent = btn
	end
	-- the scale it lifts and sinks by (UI/Motion moves it)
	local scale = new("UIScale", { Name = "Press", Parent = btn })
	Motion.attach(btn, {
		scale = scale,
		sound = kindOf(opts),
		press = opts.pressScale or 0.95,
		ripple = opts.ripple,
	})
	local loading = false
	local function apply()
		btn.BackgroundTransparency = if cut then 1 elseif enabled then 0 else 0.5
		if cut then
			btn:SetAttribute("Off", not enabled or nil)
		end
		btn.TextTransparency = if enabled and not loading then 0 elseif loading then 0.55 else 0.5
		stroke.Transparency = if enabled then restStroke else 0.7
	end
	apply()

	if not custom and Theme.flags.graphite then
		-- (the accent can change under it: the face's colour is read when it's needed)
		style = setmetatable({}, {
			__index = function(_, k)
				return styleOf(opts.style or "secondary")[k]
			end,
		}) :: any
	end
	local over = false
	-- the face lightens and the edge brightens with the lift (hover, or a pad's or a key's focus)
	local function lit(on: boolean)
		if on and enabled then
			Kit.tween(btn, 0.1, { BackgroundColor3 = style.bg:Lerp(Color3.new(1, 1, 1), if Theme.flags.graphite and (opts.style == "primary") then 0.22 else 0.07) })
			stroke.Transparency = if Theme.flags.graphite then 0.35 else 0
		else
			Kit.tween(btn, 0.14, { BackgroundColor3 = style.bg })
			stroke.Transparency = if enabled then restStroke else 0.7
		end
	end
	btn.MouseEnter:Connect(function()
		over = true
		lit(true)
	end)
	btn.MouseLeave:Connect(function()
		over = false
		lit(false)
	end)
	btn.SelectionGained:Connect(function()
		lit(true)
	end)
	btn.SelectionLost:Connect(function()
		if not over then
			lit(false)
		end
	end)
	btn.MouseButton1Down:Connect(function()
		if enabled and not loading then
			Kit.tween(btn, 0.06, { BackgroundColor3 = style.bg:Lerp(Color3.new(1, 1, 1), 0.16) })
		end
	end)
	btn.MouseButton1Up:Connect(function()
		Kit.tween(btn, 0.14, { BackgroundColor3 = if over and enabled then style.bg:Lerp(Color3.new(1, 1, 1), 0.07) else style.bg })
	end)
	local function pressed()
		if enabled and not loading and opts.onClick then
			Motion.run(btn, opts.onClick, { cooldown = opts.cooldown })
		end
	end
	btn.Activated:Connect(pressed)
	local size = btn.Size
	if opts.onClick and size.Y.Scale == 0 and opts.autoSize ~= Enum.AutomaticSize.Y and opts.autoSize ~= Enum.AutomaticSize.XY then
		Kit.reach(btn, size.Y.Offset, pressed)
	end

	local function setEnabled(v: boolean)
		enabled = v
		apply()
		Motion.setEnabled(btn, v)
		if not v then
			lit(false)
		end
	end
	local function setLoading(v: boolean)
		loading = v
		Motion.setLoading(btn, v)
		apply()
	end
	if not enabled then
		Motion.setEnabled(btn, false)
	end
	if not custom and opts.style == "primary" and Theme.flags.graphite then
		primaries[btn] = function()
			-- (its hover and its press go back to the new colour too, and a tween on its way to the
			-- old one is overtaken)
			for k, v in styleOf("primary") do
				style[k] = v
			end
			btn.TextColor3 = style.text
			btn.BackgroundColor3 = style.bg
			Kit.tween(btn, 0.05, { BackgroundColor3 = style.bg })
		end
	end
	if opts.parent then
		btn.Parent = opts.parent
	end
	-- (until here it has no parent yet: one that can't be pressed was born as bright as one that can)
	made = true
	return btn, setEnabled, setLoading
end

-- Small hard-edged tag.
function Kit.chip(text: string, color: Color3?, order: number?)
	if Theme.flags.graphite then
		-- (a word in its colour on a tint of it: no edge)
		local tone = color or C.sub
		local tag = new("TextLabel", {
			BackgroundColor3 = C.panelHi:Lerp(tone, 0.14),
			BorderSizePixel = 0,
			Size = UDim2.new(0, 0, 0, 22),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = string.upper(text),
			FontFace = F.displayMed,
			TextSize = 12,
			TextColor3 = tone:Lerp(Color3.new(1, 1, 1), 0.18),
			LayoutOrder = order or 0,
		})
		Kit.corner(5).Parent = tag
		Kit.padding(0, 8, 0, 8).Parent = tag
		return tag
	end
	local chip = new("TextLabel", {
		BackgroundColor3 = C.panelLo,
		BackgroundTransparency = 0.05,
		Size = UDim2.new(0, 0, 0, 22),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = string.upper(text),
		FontFace = F.displayMed,
		TextSize = 12,
		TextColor3 = color or C.sub,
		LayoutOrder = order or 0,
	})
	Kit.corner(Theme.sizes.cornerSmall).Parent = chip
	Kit.padding(0, 9, 0, 9).Parent = chip
	Kit.stroke(color or C.stroke, 1, 0.5).Parent = chip
	return chip
end

-- A rubber stamp: bordered typewriter text, tilted, that thumps into place.
function Kit.stamp(parent: Instance, text: string, color: Color3, props)
	-- floats over the card; the Folder keeps any list layout from stacking it
	local layer = new("Folder", { Name = "StampLayer", Parent = parent })
	local stamp = new("TextLabel", {
		Name = "Stamp",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.new(0, 0, 0, 34),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = string.upper(text),
		FontFace = F.type,
		TextSize = 22,
		TextColor3 = color,
		Rotation = -8,
		ZIndex = 6,
		Parent = layer,
	}, {
		Kit.padding(0, 12, 0, 12),
		Kit.stroke(color, 3, 0),
		Kit.corner(3),
	})
	for k, v in props or {} do
		(stamp :: any)[k] = v
	end
	local scale = new("UIScale", { Scale = 1.9, Parent = stamp })
	stamp.TextTransparency = 1
	Kit.tween(scale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	Kit.tween(stamp, 0.16, { TextTransparency = 0 })
	return stamp
end

-- Dim full-screen layer used behind modals. If given a layer column, the scrim
-- goes on the column's ScreenGui (behind the column) so it covers the whole screen.
function Kit.scrim(parent: Instance, zIndex: number)
	local target = parent
	local z = zIndex
	if parent:GetAttribute("Column") and parent.Parent then
		target = parent.Parent
		z = 1
	end
	-- (a button, not a frame: whatever Roblox makes of an Active frame, nothing under it can be pressed)
	return new("TextButton", {
		Name = "Scrim",
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
		BackgroundColor3 = C.shade,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = z,
		Active = true,
		Parent = target,
	})
end

-- Sets ZIndex on an instance and all its GuiObject descendants (relative offset).
function Kit.raise(root: Instance, z: number)
	if root:IsA("GuiObject") then
		root.ZIndex = z
	end
	for _, d in root:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = z
		end
	end
end

-- HOW BIG A THING IS, ALSO BEFORE IT IS LAID OUT. Roblox measures a new frame a moment after it is
-- made: until then its AbsoluteSize is 0, and a page drawn at once took itself for a phone's (the
-- bag on a laptop opened with a phone's rows). This works it out from the nearest thing that has
-- been measured: that size, the frames' own sizes, their padding and their limits.
function Kit.sizeOf(inst: Instance?): Vector2
	local ok, size = pcall(function()
		return (inst :: any).AbsoluteSize
	end)
	if ok and typeof(size) == "Vector2" and size.X > 0.5 then
		return size
	end
	local parent = inst and inst.Parent
	if not inst or not parent or inst:IsA("LayerCollector") then
		local cam = (game:GetService("Workspace") :: any).CurrentCamera
		local v = cam and cam.ViewportSize
		return if typeof(v) == "Vector2" and v.X > 1 then v else Vector2.new(1280, 720)
	end
	local from = Kit.sizeOf(parent)
	if not inst:IsA("GuiObject") then
		return from
	end
	local pad = parent:FindFirstChildOfClass("UIPadding")
	if pad then
		from -= Vector2.new(pad.PaddingLeft.Scale * from.X + pad.PaddingLeft.Offset + pad.PaddingRight.Scale * from.X + pad.PaddingRight.Offset, pad.PaddingTop.Offset + pad.PaddingBottom.Offset)
	end
	local s = (inst :: any).Size
	local out = Vector2.new(from.X * s.X.Scale + s.X.Offset, from.Y * s.Y.Scale + s.Y.Offset)
	local limit = inst:FindFirstChildOfClass("UISizeConstraint")
	if limit then
		out = Vector2.new(math.clamp(out.X, limit.MinSize.X, math.max(limit.MinSize.X, limit.MaxSize.X)), math.clamp(out.Y, limit.MinSize.Y, math.max(limit.MinSize.Y, limit.MaxSize.Y)))
	end
	return Vector2.new(math.max(0, out.X), math.max(0, out.Y))
end

-- A measured property (AbsoluteSize, TextBounds...): `none` where there's no measure to read,
-- as on the plain GUIs the offline checks build, which have no screen to measure against.
function Kit.measure(inst: Instance, prop: string, none: Vector2?): Vector2
	local ok, v = pcall(function()
		return (inst :: any)[prop]
	end)
	return if ok and typeof(v) == "Vector2" then v else none or Vector2.new(0, 0)
end
local measure = Kit.measure

-- HOW MANY REAL PIXELS ONE OF ITS OWN IS: every UIScale from `inst` up, multiplied. What Roblox measures
-- (AbsoluteSize, AbsoluteContentSize, TextBounds) is in real pixels; what a page is laid out with is
-- in its own. Only the nearest scale was taken out once, and on a phone, whose whole canvas is scaled
-- too, the title's pages came out a third too short. The offline rig has no such measures: only a
-- live game showed it.
function Kit.zoomOf(inst: Instance?): number
	local k = 1
	local p: any = inst
	while p and (p:IsA("GuiObject") or p:IsA("LayerCollector")) do
		local s = p:FindFirstChildOfClass("UIScale")
		if s and s.Scale > 0.05 then
			k *= s.Scale
		end
		p = p.Parent
	end
	return k
end

-- A CHEVRON drawn with two bars (no font glyph: Gotham can't draw arrows, they come out as
-- boxes). dir: "right" | "left" | "down" | "up". Centred in `parent` unless placed after.
function Kit.chevron(parent: Instance?, size: number, color: Color3, dir: string?, z: number?): Frame
	local holder = Kit.new("Frame", {
		Name = "Chevron",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		ZIndex = z or 3,
		Parent = parent,
	})
	local rot = ({ right = 0, down = 90, left = 180, up = 270 })[dir or "right"] or 0
	local inner = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Rotation = rot, ZIndex = z or 3, Parent = holder })
	local len = math.floor(size * 0.5)
	local thick = math.max(2, math.floor(size / 7))
	for _, sign in { -1, 1 } do
		Kit.new("Frame", {
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, sign * math.floor(len * 0.36)),
			Size = UDim2.fromOffset(len, thick),
			-- (Rotation turns clockwise: the upper bar leans down to the right, the lower bar up,
			-- so the two meet at the right, ">" for "right")
			Rotation = -sign * 45,
			ZIndex = z or 3,
			Parent = inner,
		}, { Kit.new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	end
	return holder
end

-- How wide an item of a row is: its measure once laid out, else a self-sizing pill's text and
-- padding, so a row can be worked out the moment it's built.
local function rowWidthOf(item: GuiObject): number
	local w = measure(item, "AbsoluteSize").X
	if w > 1 then
		return w
	end
	local size = item.Size.X.Offset
	local pad = item:FindFirstChildOfClass("UIPadding")
	local extra = if pad then pad.PaddingLeft.Offset + pad.PaddingRight.Offset else 0
	local t = item :: any
	if (item:IsA("TextButton") or item:IsA("TextLabel")) and t.Text ~= "" then
		-- (before its text is laid out a pill can read narrow: a guess from its letters, the
		-- display face's capitals about three quarters of the text size each, small letters half)
		local em = 0
		for c in string.gmatch(t.Text, utf8.charpattern) do
			em += if string.match(c, "[%u%d]") then 0.74 elseif c == " " then 0.3 else 0.52
		end
		size = math.max(size, math.max(measure(t, "TextBounds").X, em * t.TextSize) + extra)
	else
		-- (a pill built of parts, an icon and a word side by side: the parts added up)
		local layout = item:FindFirstChildOfClass("UIListLayout")
		if layout and layout.FillDirection == Enum.FillDirection.Horizontal then
			local sum, n = 0, 0
			for _, c in item:GetChildren() do
				if c:IsA("GuiObject") and c.Visible then
					sum += rowWidthOf(c)
					n += 1
				end
			end
			size = math.max(size, sum + layout.Padding.Offset * math.max(n - 1, 0) + extra)
		end
	end
	return size
end
Kit.widthOf = rowWidthOf

-- True while `inst` is still in a tree: false once it's gone, which a deferred callback asks
-- before it touches what it was made for (a destroyed instance reads as Parent nil in game, and
-- errors on any read in the offline harness).
function Kit.alive(inst: Instance?): boolean
	if not inst then
		return false
	end
	local ok, parent = pcall(function()
		return (inst :: any).Parent
	end)
	return ok and parent ~= nil
end

-- the row's items in order, and how wide all of them are: the layout's own measure once it has
-- run, else the items' widths added up
local function rowItems(row: ScrollingFrame): ({ GuiObject }, number, number)
	local layout = row:FindFirstChildOfClass("UIListLayout")
	local gap = if layout then layout.Padding.Offset else 0
	local items = {}
	for _, c in row:GetChildren() do
		if c:IsA("GuiObject") and c.Visible then
			table.insert(items, c)
		end
	end
	table.sort(items, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	local total = 0
	for _, c in items do
		total += rowWidthOf(c)
	end
	total += gap * math.max(#items - 1, 0)
	local measured = if layout then measure(layout, "AbsoluteContentSize").X else 0
	return items, if measured > 1 then measured else total, gap
end

-- fn whenever `prop` of `inst` changes, where the instance can say so (the plain GUIs the
-- offline checks build carry Roblox's properties but no change signals: there, nothing)
function Kit.onChange(inst: Instance, prop: string, fn: () -> ()): RBXScriptConnection?
	local ok, conn = pcall(function()
		return inst:GetPropertyChangedSignal(prop):Connect(fn)
	end)
	return if ok then conn else nil
end

-- THE SCREEN HAS ANOTHER SIZE (a phone is turned, a laptop's window is dragged): fn, once it holds
-- still. For whoever worked a size out for the screen as it was: `gui` is its ScreenGui
function Kit.resized(gui: Instance, fn: () -> ()): RBXScriptConnection?
	local at, turn = measure(gui, "AbsoluteSize"), 0
	return Kit.onChange(gui, "AbsoluteSize", function()
		turn += 1
		local mine = turn
		task.delay(0.12, function()
			if mine ~= turn or not Kit.alive(gui) then
				return
			end
			local now, was = measure(gui, "AbsoluteSize"), at
			if math.abs(now.X - was.X) > 4 or math.abs(now.Y - was.Y) > 4 then
				at = now
				if was.X > 1 then -- (its first size isn't another one)
					fn()
				end
			end
		end)
	end)
end

-- (and again whenever the layout measures itself: in a live game the self-sizing pills have
-- their real widths a frame after they're made)
local function onLayout(row: ScrollingFrame, fn: () -> ())
	local layout = row:FindFirstChildOfClass("UIListLayout")
	if layout then
		return Kit.onChange(layout, "AbsoluteContentSize", fn)
	end
	return nil
end

-- A row that scrolls sideways (a strip of tabs or chips) brought round so `target` is in view,
-- near the middle: on a phone the tab you're on isn't left cut off at the edge. Worked out the
-- moment the row is built, a frame later, and once more when its layout has measured it.
function Kit.showInRow(row: ScrollingFrame, target: GuiObject)
	local function place()
		if not (Kit.alive(row) and Kit.alive(target) and target.Parent == row) then
			return
		end
		local items, total, gap = rowItems(row)
		local view = measure(row, "AbsoluteSize").X
		if view <= 1 or #items == 0 then
			return
		end
		-- (the first tab or the last: the row goes all the way to that end, by the canvas's own
		-- measure where it's bigger than the items added up)
		if target == items[1] then
			row.CanvasPosition = Vector2.new(0, row.CanvasPosition.Y)
			return
		elseif target == items[#items] then
			local most = if total > view then math.max(measure(row, "AbsoluteCanvasSize").X - measure(row, "AbsoluteWindowSize").X, total - view) else 0
			row.CanvasPosition = Vector2.new(most, row.CanvasPosition.Y)
			return
		end
		local x, left, width = 0, nil, 0
		for _, c in items do
			local w = rowWidthOf(c)
			if c == target then
				left, width = x, w
				break
			end
			x += w + gap
		end
		if not left then
			return
		end
		-- (only when it isn't already in view: a tab tapped on screen stays where it is; an end
		-- with more past it is under rowHint's fade, so that end's last 40 px doesn't count)
		local now = row.CanvasPosition.X
		local lm = if now > 2 then 40 else 0
		local rm = if now + view < total - 2 then 40 else 0
		if left >= now + lm and left + width <= now + view - rm then
			return
		end
		row.CanvasPosition = Vector2.new(math.clamp(left + width / 2 - view / 2, 0, math.max(0, total - view)), row.CanvasPosition.Y)
	end
	place()
	task.defer(place)
	local conn: RBXScriptConnection?
	conn = onLayout(row, function()
		place()
		if conn then
			conn:Disconnect()
			conn = nil
		end
	end)
	-- (one measure is all it waits for)
	task.delay(1, function()
		if conn then
			conn:Disconnect()
			conn = nil
		end
	end)
end

-- The ends of a row that scrolls sideways: while more of it is out of sight on a side, that end
-- fades into the panel behind (`bg`) with an arrow, so the cut-off tab reads as "there's more",
-- and the arrow pages the row along. Sits over the row's ends, built from the row's own
-- Position and Size (a row anchored at its top left, as the tab strips are).
function Kit.rowHint(row: ScrollingFrame, bg: Color3)
	local host = row.Parent
	if not host then
		return nil
	end
	-- (over the row's items: built before them, they sit a level above the row as a rule)
	local z = row.ZIndex + 1
	for _, c in row:GetChildren() do
		if c:IsA("GuiObject") then
			z = math.max(z, c.ZIndex)
		end
	end
	local function content(): number
		return select(2, rowItems(row))
	end
	local p, s = row.Position, row.Size
	local ends = {}
	for _, right in { false, true } do
		local b = Kit.new("TextButton", {
			Name = if right then "MoreRight" else "MoreLeft",
			AnchorPoint = Vector2.new(if right then 1 else 0, 0),
			Position = if right then UDim2.new(p.X.Scale + s.X.Scale, p.X.Offset + s.X.Offset, p.Y.Scale, p.Y.Offset) else p,
			Size = UDim2.new(0, 44, s.Y.Scale, s.Y.Offset),
			BackgroundColor3 = bg,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
			TextXAlignment = if right then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left,
			TextColor3 = C.text,
			FontFace = F.title,
			TextSize = 22,
			Visible = false,
			ZIndex = z + 1,
			Parent = host,
		}, {
			Kit.new("UIGradient", {
				Transparency = if right
					then NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.55, 0.1), NumberSequenceKeypoint.new(1, 0) })
					else NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0.1), NumberSequenceKeypoint.new(1, 1) }),
			}),
			Kit.new("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }),
		})
		local mark = Kit.chevron(b, 18, C.text, if right then "right" else "left", z + 2)
		mark.AnchorPoint = Vector2.new(if right then 1 else 0, 0.5)
		mark.Position = UDim2.new(if right then 1 else 0, 0, 0.5, 0)
		b.Activated:Connect(function()
			if not Kit.alive(row) then
				return
			end
			local view = measure(row, "AbsoluteSize").X
			local most = math.max(0, content() - view)
			local step = math.max(view * 0.7, 60) * (if right then 1 else -1)
			row.CanvasPosition = Vector2.new(math.clamp(row.CanvasPosition.X + step, 0, most), row.CanvasPosition.Y)
		end)
		ends[right] = b
	end
	local function update()
		if not (Kit.alive(row) and Kit.alive(ends[true])) then
			return
		end
		-- (where the row is scrolled to, as far as its content goes)
		local view, full = measure(row, "AbsoluteSize").X, content()
		local at = math.min(row.CanvasPosition.X, math.max(0, full - view))
		ends[false].Visible = view > 1 and at > 2
		ends[true].Visible = view > 1 and at + view < full - 2
	end
	Kit.onChange(row, "CanvasPosition", update)
	Kit.onChange(row, "AbsoluteSize", update)
	pcall(function()
		row.ChildAdded:Connect(function()
			task.defer(update)
		end)
	end)
	onLayout(row, update)
	update()
	task.defer(update)
	return ends
end

-- ── THE PARTS EVERY SCREEN IS MADE OF (docs/GUI.md) ─────────────────────────
-- A new screen or a new row uses these and gets the look for nothing:
--
--   local w = Kit.window({ parent = gui, name = "WarDesk", title = "Guild war", sub = "...",
--                          onClose = fn, size = Vector2.new(520, 620), zIndex = 40 })
--       w.frame, w.title, w.sub, w.body (a list that scrolls), w.foot(height) (a bar for buttons
--       under the list), w.tabs({ { id, text } }, onPick) -> setTab(id), w.clear(), w.close()
--   Kit.section(w.body, "MEMBERS", order, "3 of 4")       a label, with an optional note
--   Kit.row({ parent, order, title, sub, value, icon, color, onClick, open, selected, enabled })
--   Kit.note(w.body, "One plain sentence.", order)         a sentence
--   Kit.bar({ parent, order, value = 0.4, color, height }) a bar: { frame, fill, set(v, animate) }
--   Kit.meter({ parent, order, label, value, max, color }) a label, a number and a bar
--   Kit.empty(w.body, "No one here yet.", order, "invite") what a list says with nothing in it, and
--                                                          a button that gets the first one: a way
--                                                          (UI/Ways), { "Words", fn }, or
--                                                          { see = "Name" }, a button already there
--   Kit.status(row, "Ready", "good")                       a word at a row's right end

local PARTS_Z = 40

function Kit.section(parent: Instance?, text: string, order: number?, note: string?, part: string?): Frame
	local z = if parent and parent:IsA("GuiObject") then parent.ZIndex + 1 else 1
	-- (a heading and a note that don't fit on one line, on a phone: the note goes under it. 7.6 and 6.4 are
	-- what a letter of each takes at size 12)
	local two = note ~= nil and #text * 7.6 + #note * 6.4 + 12 > Kit.sizeOf(parent).X
	local holder = new("Frame", { Name = "Section", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if two then 42 else 26), LayoutOrder = order or 0, ZIndex = z, Parent = parent })
	Kit.caps({ Name = "Label", Text = text, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, if two then -18 else -2), Size = UDim2.new(0.7, 0, 0, 16), TextSize = 12, FontFace = F.display, TextColor3 = C.sub:Lerp(Theme.part(part) or C.sub, 0.6), ZIndex = z, Parent = holder })
	if note then
		new("TextLabel", { Name = "Note", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -2, 1, -2), Size = UDim2.new(0.5, 0, 0, 16), Text = note, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.faint, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = z, Parent = holder })
		if two then
			local n = holder:FindFirstChild("Note") :: TextLabel
			n.AnchorPoint, n.Position, n.Size, n.TextXAlignment = Vector2.new(0, 1), UDim2.new(0, 2, 1, -2), UDim2.new(1, -4, 0, 16), Enum.TextXAlignment.Left
		end
	end
	return holder
end

function Kit.note(parent: Instance?, text: string, order: number?, color: Color3?): TextLabel
	local z = if parent and parent:IsA("GuiObject") then parent.ZIndex + 1 else 1
	return Kit.text({ Name = "Note", Text = text, FontFace = F.ui, TextSize = 14, TextColor3 = color or C.sub, LayoutOrder = order or 0, ZIndex = z, Parent = parent })
end

--   (the last one: the cards of UI/Soon by name, or a list of its own. A list with cards says its line
--   on the left over them; its button is under them, and may be left out)
function Kit.empty(parent: Instance?, text: string, order: number?, act: any?, soon: any?): TextLabel
	local z = if parent and parent:IsA("GuiObject") then parent.ZIndex + 1 else 1
	local cards = nil
	if soon and Theme.isHunter() then
		cards = if type(soon) == "table" then soon else (require(script.Parent:WaitForChild("Soon") :: any) :: any)[soon]
	end
	local f = new("Frame", { Name = "Empty", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order or 0, ZIndex = z, Parent = parent }, {
		Kit.list(if cards then 10 else 12, nil, Enum.HorizontalAlignment.Center),
		if cards then Kit.padding(6, 0, 6, 0) else Kit.padding(20, 16, 20, 16),
	})
	local t = Kit.note(f, text, 1, C.sub)
	t.Name = "Words"
	if not cards then
		t.TextXAlignment = Enum.TextXAlignment.Center
	elseif #cards > 0 then
		local drawn = if cards[1].scene then Kit.pictureCards(f, 2, cards, if #cards == 1 then false else nil) else Kit.later(f, 2, cards)
		drawn.Name = "Later"
	end
	local words, go = nil, nil
	if type(act) == "string" then
		local way = (require(script.Parent:WaitForChild("Ways") :: any) :: any).of(act)
		if way then
			words, go = way.text, way.go
		end
		f:SetAttribute("Way", act)
	elseif type(act) == "table" then
		words, go = act[1], act[2]
		f:SetAttribute("Way", act.see)
	end
	if words and go then
		local b = Kit.button({ name = "EmptyGo", text = words, plain = true, style = "primary", textSize = 14, size = UDim2.fromOffset(230, 44), order = 3, zIndex = z + 1, parent = f, onClick = go })
		b:SetAttribute("Empty", true)
	end
	return t
end

-- A PLAYER'S FACE: Roblox's own picture of them in a round frame, the first letter of their name
-- under it (it is what shows until the picture is there). o: { id, name, size, ring, dim }
function Kit.who(o: any): Frame
	local px = o.size or 40
	local z = o.zIndex or 3
	local name = if o.name and o.name ~= "" then tostring(o.name) else "?"
	local f = new("Frame", { Name = o.key or "Face", BackgroundColor3 = C.panelLo:Lerp(C.strokeHi, 0.12), BorderSizePixel = 0, Size = UDim2.fromOffset(px, px), LayoutOrder = o.order or 0, ZIndex = z, Parent = o.parent }, {
		Kit.round(),
		Kit.stroke(o.ring or C.strokeHi, if o.ring then 2 else 1, if o.ring then 0.1 else 0.8),
	})
	new("TextLabel", { Name = "Letter", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = string.upper(utf8.char(utf8.codepoint(name, 1))), FontFace = F.title, TextSize = if px >= 56 then 22 else 17, TextColor3 = C.sub, ZIndex = z, Parent = f })
	local id = tonumber(o.id)
	if id and id > 0 then
		new("ImageLabel", { Name = "Picture", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=%d&h=%d", id, if px > 60 then 150 else 100, if px > 60 then 150 else 100), ImageTransparency = if o.dim then 0.5 else 0, ZIndex = z + 1, Parent = f }, { Kit.round() })
	end
	return f
end

-- SOMEBODY ASKS YOU SOMETHING: their face, what they want, yes and no side by side.
-- o: { parent, order, name, who = { id, name }, title, sub, yes = { "Join", fn, name? }, no = { "Not now", fn, name? } }
function Kit.question(o: any): Frame
	local z = o.zIndex or (if o.parent and o.parent:IsA("GuiObject") then o.parent.ZIndex + 1 else 2)
	local card = new("Frame", { Name = o.name or "Question", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o.order or 0, ZIndex = z, Parent = o.parent }, { Kit.corner(10), Kit.stroke(C.accent, 1.2, 0.35), Kit.list(0) })
	Kit.row({ parent = card, name = "Who", order = 1, plain = true, height = 64, icon = Kit.who({ name = o.who.name, id = o.who.id, size = 40 }), title = o.title, sub = o.sub })
	local two = new("Frame", { Name = "Answer", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 56), LayoutOrder = 2, ZIndex = z, Parent = card }, { Kit.padding(0, 12, 12, 12) })
	for i, b in { o.yes, o.no } do
		Kit.button({ name = b[3] or (if i == 1 then "Yes" else "No"), text = b[1], plain = true, textSize = 14, style = if i == 1 then "primary" else "ghost", size = UDim2.new(0.5, -4, 1, 0), position = UDim2.new((i - 1) * 0.5, (i - 1) * 4, 0, 0), zIndex = z + 1, parent = two, onClick = b[2] })
	end
	return card
end

-- nothing came back: what went wrong and a button that asks once more (never an empty window)
function Kit.again(parent: Instance?, text: string?, order: number?, onClick: () -> ()): TextButton
	local t = Kit.empty(parent, text or "No answer from the server.", order)
	local f: any = t.Parent
	f.Name = "NoAnswer"
	return (Kit.button({ name = "TryAgain", text = "Try again", style = "primary", size = UDim2.new(1, 0, 0, 44), order = (order or 0) + 1, zIndex = t.ZIndex, parent = parent, onClick = onClick }))
end

-- AN ITEM'S TILE: a square with the item's picture on its rarity's colour. The caller draws the
-- picture into .picture (ItemPreview.lazy) or gives `icon`, an Emblem's id. An empty one is only
-- its slot's mark. o: { parent, name, size, position, anchor, order, zIndex, color, icon, letter
-- (its grade), note (a short word, "Lv 12"), warn (a red mark), selected, empty, onClick }
function Kit.itemTile(o: any): (TextButton, Frame)
	local z = o.zIndex or 3
	local px = o.size or 64
	local color = o.color or C.sub
	local t = new("TextButton", {
		Name = o.name or "Item",
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = if o.empty then C.panelLo else Color3.new(1, 1, 1),
		BackgroundTransparency = if o.empty then 0.35 else 0,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(px, px),
		Position = o.position,
		AnchorPoint = o.anchor,
		LayoutOrder = o.order or 0,
		ZIndex = z,
		Parent = o.parent,
	}, {
		new("UICorner", { CornerRadius = Theme.round(8) }),
		Kit.stroke(if o.selected then C.accent else color, if o.selected then 2 else 1, if o.selected then 0 elseif o.empty then 0.85 else 0.55),
	})
	if not o.empty then
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.panelHi, C.panelHi:Lerp(color, 0.42)), Parent = t })
	end
	local picture = new("Frame", { Name = "Picture", BackgroundTransparency = 1, Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), ZIndex = z + 1, Parent = t })
	if o.icon then
		-- (asked for here: Emblem is built on this kit)
		local mark = (require(script.Parent:WaitForChild("Emblem") :: any) :: any).make(o.icon, math.floor(px * (if o.empty then 0.36 else 0.5)), if o.empty then C.faint else color:Lerp(Color3.new(1, 1, 1), 0.25))
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
		mark.Position = UDim2.fromScale(0.5, if o.empty and o.note then 0.4 else 0.5)
		mark.Parent = picture
		Kit.raise(mark, z + 1)
	end
	if o.letter then
		new("TextLabel", { Name = "Grade", BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.15, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -3, 0, 3), Size = UDim2.fromOffset(if #o.letter > 2 then 31 elseif #o.letter > 1 then 24 else 17, 17), Text = string.sub(o.letter, 1, 3), FontFace = F.title, TextSize = 13, TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.35), ZIndex = z + 3, Parent = t }, { new("UICorner", { CornerRadius = Theme.round(5) }) })
	end
	if o.note and px >= 48 then
		new("TextLabel", { Name = "Note", BackgroundColor3 = C.panelLo, BackgroundTransparency = if o.empty then 1 else 0.15, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.new(1, if o.empty or px < 56 then 0 else -6, 0, 16), Text = o.note, FontFace = F.uiMedium, TextSize = 12, TextColor3 = if o.empty then C.faint else C.text, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 3, Parent = t })
	end
	if o.warn then
		new("TextLabel", { Name = "Warn", BackgroundColor3 = C.crimsonHi, Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(16, 16), Text = "!", FontFace = F.title, TextSize = 13, TextColor3 = Color3.new(1, 1, 1), ZIndex = z + 3, Parent = t }, { Kit.round() })
	end
	if o.onClick then
		Motion.attach(t)
		t.Activated:Connect(o.onClick)
	end
	return t, picture
end
-- (the one you picked, without drawing its picture again)
function Kit.pickTile(t: Instance, on: boolean, color: Color3?)
	local line = t:FindFirstChildOfClass("UIStroke")
	if line then
		line.Color = if on then C.accent else color or C.sub
		line.Thickness = if on then 2 else 1
		line.Transparency = if on then 0 else 0.55
	end
end

-- PARTS OF ONE PAGE: a few words on one dark strip, the one you're on raised. Under a window's own
-- tabs, never a second row of them. o: { parent, name, order, zIndex, items = { { id, text } },
-- at, size, onPick }
function Kit.segments(o: any): Frame
	local z = o.zIndex or 3
	local strip = new("Frame", { Name = o.name or "Parts", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = o.size or UDim2.new(1, 0, 0, if Kit.thumb() >= 44 then 50 else 40), LayoutOrder = o.order or 0, ZIndex = z, Parent = o.parent }, {
		new("UICorner", { CornerRadius = Theme.round(8) }),
		Kit.padding(3, 3, 3, 3),
	})
	for i, it in o.items do
		local on = it[1] == o.at
		local b = new("TextButton", { Name = "Part_" .. it[1], AutoButtonColor = false, BackgroundColor3 = C.panelHi:Lerp(C.strokeHi, 0.14), BackgroundTransparency = if on then 0 else 1, BorderSizePixel = 0, Position = UDim2.fromScale((i - 1) / #o.items, 0), Size = UDim2.fromScale(1 / #o.items, 1), Text = it[2], FontFace = F.uiBold, TextSize = 13, TextColor3 = if on then C.text else C.sub, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = strip }, { new("UICorner", { CornerRadius = Theme.round(5) }) })
		if on then
			new("Frame", { Name = "Mark", BackgroundColor3 = C.accent, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.fromOffset(18, 2), ZIndex = z + 2, Parent = b })
		end
		Motion.attach(b)
		b.Activated:Connect(function()
			o.onPick(it[1])
		end)
	end
	return strip
end

-- THE CITY'S ONE LINE: what is going on out here (a job, a guild war, an event), at the top right
-- under the Gate's card, one at a time (client/HudSlots says which and where). A mark in its colour,
-- its name, and what counts at the end. { parent, name, zIndex, onClick } -> line
--   line.frame, line.set(title, value, color?)
Kit.LINE_H = 36
function Kit.cityLine(o: any): any
	local z = o.zIndex or 6
	local f = new(if o.onClick then "TextButton" else "Frame", { Name = o.name, BackgroundColor3 = C.panel, BackgroundTransparency = 0.14, BorderSizePixel = 0, Size = UDim2.fromOffset(268, Kit.LINE_H), LayoutOrder = o.order or 0, ZIndex = z, Parent = o.parent }, { Kit.corner(8), Kit.stroke(C.strokeHi, 1, Kit.KEYLINE) })
	local mark = new("Frame", { Name = "Mark", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = C.accent, BorderSizePixel = 0, ZIndex = z + 1, Parent = f }, { Kit.round() })
	local title = new("TextLabel", { Name = "Title", BackgroundTransparency = 1, Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -34, 1, 0), Text = "", RichText = true, FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = f })
	local value = new("TextLabel", { Name = "Value", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = "", RichText = true, FontFace = F.displayMed, TextSize = 13, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = z + 1, Parent = f })
	if o.onClick then
		f.Text, f.AutoButtonColor = "", false
		Motion.attach(f)
		f.Activated:Connect(o.onClick)
		Kit.reach(f, Kit.LINE_H, o.onClick)
	end
	local line: any = { frame = f, title = title, value = value }
	function line.set(text: string, right: string?, color: Color3?)
		title.Text = text
		value.Text = right or ""
		mark.BackgroundColor3 = color or C.accent
		-- (the name gives way to what counts)
		local w = 0
		pcall(function()
			w = value.TextBounds.X
		end)
		title.Size = UDim2.new(1, -34 - (if right and right ~= "" then math.max(w, #string.gsub(right, "<[^>]+>", "") * 7) + 8 else 0), 1, 0)
	end
	return line
end

-- WHAT A ROW WITHOUT A BOX SAYS BACK: under the mouse or a pad's focus its ground comes up and its
-- chevron is bright; held down, both at once and brighter. Light only: it keeps its size and place.
function Kit.lit(b: any, o: any?)
	local opts = o or {}
	local rest, clear = opts.rest or C.panelHi, opts.clear or 1
	local white = Color3.new(1, 1, 1)
	local over, down = false, false
	local function show(t: number)
		Kit.tween(b, t, {
			BackgroundColor3 = if down then rest:Lerp(white, 0.16) elseif over and clear < 1 then rest:Lerp(white, 0.06) else rest,
			BackgroundTransparency = if down or over then 0 else clear,
		})
		local ch = b:FindFirstChild("Chevron")
		if ch then
			for _, bar in ch:GetDescendants() do
				if bar:IsA("Frame") then
					bar.BackgroundColor3 = if down or over then C.text else C.faint
				end
			end
		end
	end
	local function set(o2: boolean?, d: boolean?, t: number)
		return function()
			if o2 ~= nil then
				over = o2
			end
			down = d == true
			show(t)
		end
	end
	b.MouseEnter:Connect(function()
		-- (a phone's tap sends it too: no light that stays behind)
		if not Motion.touchOnly() then
			set(true, false, 0.08)()
		end
	end)
	b.MouseLeave:Connect(set(false, false, 0.14))
	b.SelectionGained:Connect(set(true, false, 0.08))
	b.SelectionLost:Connect(set(false, false, 0.14))
	b.MouseButton1Down:Connect(set(nil, true, 0.04))
	b.MouseButton1Up:Connect(set(nil, false, 0.14))
	-- (a finger that slides away to scroll lets go too)
	b.InputEnded:Connect(function(input: any)
		if down and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
			set(nil, false, 0.14)()
		end
	end)
end

-- A SIGN ON ITS PLATE: a small square in the sign's own colour with the sign in its middle (rows, the
-- DO cards). `tint` nil: the game's blue
Kit.PLATE = 34
function Kit.signPlate(icon: any, tint: Color3?, z: number): Frame
	local plate = new("Frame", { Name = "Plate", BackgroundColor3 = C.panelLo:Lerp(tint or C.accentHi, 0.2), BorderSizePixel = 0, Size = UDim2.fromOffset(Kit.PLATE, Kit.PLATE), ZIndex = z }, { new("UICorner", { CornerRadius = Theme.round(8) }) })
	icon.AnchorPoint, icon.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	icon.Parent = plate
	Kit.raise(icon, z + 1)
	return plate
end

-- A ROW: an icon (any GuiObject, or a sign's name for UI/Emblem), a title, a line under it, a value at the right end. With
-- onClick it is a button (hover, press, a chevron when `open` says it leads somewhere).
function Kit.row(o: any): GuiObject
	local z = o.zIndex or (if o.parent and o.parent:IsA("GuiObject") then o.parent.ZIndex + 1 else 2)
	local click = o.onClick ~= nil
	local enabled = o.enabled ~= false
	local tall = o.height or (if o.sub and o.sub ~= "" then 58 else 48)
	local flat = Theme.flags.graphite == true and not o.boxed
	local row = new(if click then "TextButton" else "Frame", {
		Name = o.name or "Row",
		BackgroundColor3 = if o.selected then C.panelHi:Lerp(C.accent, 0.12) else C.panelHi,
		-- (graphite: a row lies on its panel, with one line under it: no box in a box. The one you are
		-- on, or the one you picked, is lit)
		BackgroundTransparency = if o.plain or (flat and not o.selected) then 1 else 0,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, tall),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = o.order or 0,
		ZIndex = z,
		Parent = o.parent,
	}, {
		new("UICorner", { CornerRadius = Theme.round(8) }),
	})
	if o.selected and flat then
		new("Frame", { Name = "Here", BackgroundColor3 = C.accent, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 8), Size = UDim2.new(0, 3, 1, -16), ZIndex = z + 1, Parent = row }, { Kit.round() })
	elseif o.selected then
		Kit.stroke(C.accent, 1.2, 0.25).Parent = row
	elseif flat and not o.plain then
		new("Frame", { Name = "Rule", BackgroundColor3 = C.strokeHi, BackgroundTransparency = 0.88, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, 3), Size = UDim2.new(1, -24, 0, 1), ZIndex = z, Parent = row })
	end
	local left = 14
	if o.icon then
		-- (a sign by its name, or anything drawn already)
		local icon = o.icon
		if type(icon) == "string" then
			icon = (require(script.Parent:WaitForChild("Emblem") :: any) :: any).make(icon, 22, o.color or Theme.part(icon) or C.accentHi)
		end
		local sign = icon:GetAttribute("EmblemId")
		if flat and not o.plain and sign and icon.Size.X.Offset <= 26 then
			-- (a sign stands on a small plate in its own colour: bare, a page of rows was gray lines of words)
			local plate = Kit.signPlate(icon, o.tint or o.color or icon:GetAttribute("EmblemTint") or Theme.part(sign), z + 1)
			plate.AnchorPoint, plate.Position = Vector2.new(0, 0.5), UDim2.new(0, 12, 0.5, 0)
			plate.Parent = row
			left = 12 + Kit.PLATE + 12
		else
			icon.AnchorPoint = Vector2.new(0, 0.5)
			icon.Position = UDim2.new(0, 14, 0.5, 0)
			icon.Parent = row
			Kit.raise(icon, z + 1)
			left = 14 + math.max(20, icon.Size.X.Offset) + 12
		end
	end
	local right = 14
	if o.open and click then
		local ch = Kit.chevron(row, 14, C.faint, "right", z + 1)
		ch.AnchorPoint = Vector2.new(1, 0.5)
		ch.Position = UDim2.new(1, -12, 0.5, 0)
		right = 34
	end
	local valueW = 0
	if o.value ~= nil and o.value ~= "" then
		local text = tostring(o.value)
		valueW = math.clamp(o.valueWidth or (#text * 8 + 10), 44, 170)
		new("TextLabel", {
			Name = "Value",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -right, 0.5, 0),
			Size = UDim2.new(0, valueW, 0, 32),
			Text = text,
			TextWrapped = true,
			FontFace = F.display,
			TextSize = 14,
			TextColor3 = o.valueColor or C.text,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = z + 1,
			Parent = row,
		})
	end
	local words = new("Frame", {
		Name = "Words",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(left, 0),
		Size = UDim2.new(1, -left - right - (if valueW > 0 then valueW + 8 else 0), 0, tall),
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = z,
		Parent = row,
	}, {
		Kit.list(2, nil, nil, Enum.VerticalAlignment.Center),
		Kit.padding(9, 0, 9, 0),
	})
	Kit.text({ Name = "Title", Text = o.title or "", FontFace = F.uiBold, TextSize = 14, TextColor3 = if o.danger then C.crimsonHi elseif not enabled then C.faint else o.color or C.text, LayoutOrder = 1, ZIndex = z + 1, Parent = words })
	if o.sub and o.sub ~= "" then
		Kit.text({ Name = "Sub", Text = o.sub, FontFace = F.ui, TextSize = 12, TextColor3 = if enabled then C.sub else C.faint, LayoutOrder = 2, ZIndex = z + 1, Parent = words })
	end
	if click then
		local b = row :: any
		b.Text = ""
		b.AutoButtonColor = false
		Motion.attach(b, { scale = new("UIScale", { Name = "Press", Parent = b }), press = 0.98, sound = o.sound })
		if enabled then
			Kit.lit(b, { rest = if o.selected then C.panelHi:Lerp(C.accent, 0.12) else C.panelHi, clear = if flat and not o.selected then 1 else 0 })
			b.Activated:Connect(function()
				Motion.run(b, o.onClick, { cooldown = o.cooldown })
			end)
		else
			Motion.setEnabled(b, false)
		end
	end
	return row
end

-- a word at a row's right end, in what it means
function Kit.status(row: GuiObject, text: string, tone: string?): TextLabel
	local color = (C :: any)[tone or "sub"] or C.sub
	local tag = Kit.chip(text, color)
	tag.AnchorPoint = Vector2.new(1, 0.5)
	tag.Position = UDim2.new(1, -14, 0.5, 0)
	tag.ZIndex = row.ZIndex + 2
	tag.Parent = row
	return tag
end

function Kit.bar(o: any): any
	local h = o.height or 6
	local z = o.zIndex or (if o.parent and o.parent:IsA("GuiObject") then o.parent.ZIndex + 1 else 2)
	local track = new("Frame", {
		Name = o.name or "Bar",
		BackgroundColor3 = o.track or C.panelLo,
		BorderSizePixel = 0,
		Size = o.size or UDim2.new(1, 0, 0, h),
		Position = o.position,
		AnchorPoint = o.anchor,
		LayoutOrder = o.order or 0,
		ZIndex = z,
		Parent = o.parent,
	}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local fill = new("Frame", {
		Name = "Fill",
		BackgroundColor3 = o.color or C.accent,
		BorderSizePixel = 0,
		ZIndex = z + 1,
		Parent = track,
	}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local function goal(v: number): UDim2
		local x = math.clamp(v, 0, 1)
		-- (never narrower than it is tall: a sliver of a round bar is a dot)
		return UDim2.new(x, if x > 0 and x < 0.06 then math.floor(h * (1 - x / 0.06)) else 0, 1, 0)
	end
	fill.Size = goal(o.value or 0)
	return {
		frame = track,
		fill = fill,
		set = function(v: number, animate: boolean?)
			if animate then
				Kit.tween(fill, 0.35, { Size = goal(v) }, Enum.EasingStyle.Quart)
			else
				fill.Size = goal(v)
			end
		end,
	}
end

function Kit.meter(o: any): any
	local z = if o.parent and o.parent:IsA("GuiObject") then o.parent.ZIndex + 1 else 2
	local top = o.max or 100
	local holder = new("Frame", { Name = o.name or "Meter", BackgroundTransparency = 1, Size = o.size or UDim2.new(1, 0, 0, 28), LayoutOrder = o.order or 0, ZIndex = z, Parent = o.parent })
	Kit.caps({ Name = "Label", Text = o.label or "", Size = UDim2.new(0.6, 0, 0, 16), TextSize = 12, ZIndex = z, Parent = holder })
	local number = new("TextLabel", { Name = "Number", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.4, 0, 0, 16), FontFace = F.display, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = z, Parent = holder })
	local bar = Kit.bar({ parent = holder, position = UDim2.fromOffset(0, 20), color = o.color, height = 5, zIndex = z })
	local function set(v: number, animate: boolean?)
		number.Text = if o.text then o.text(v) elseif o.max and o.max ~= 100 then string.format("%d/%d", v, o.max) else tostring(math.floor(v + 0.5))
		bar.set(v / math.max(1, top), animate)
	end
	set(o.value or 0)
	return { frame = holder, bar = bar, set = set }
end

-- WHAT A THING DOES, a line each: "+10% hit chance; +37 Attack. Needs Strength 250." is three things,
-- and ran on as one block of ten lines
function Kit.lines(text: string?): string
	local s = string.gsub(string.gsub(string.gsub(text or "", "; ", "\n"), "%. (%u)", "\n%1"), "%.%s*$", "")
	return s
end

-- A STRIP OF TABS: words on a line, the one you are on bright with the accent under it. On a
-- phone it scrolls, and says so at its end. Returns { frame, set(id) }.
function Kit.tabs(o: any): any
	local z = o.zIndex or (if o.parent and o.parent:IsA("GuiObject") then o.parent.ZIndex + 1 else 2)
	-- (in a frame of its own: the arrows that say "there is more" sit over the ends of the strip,
	-- and would take a row each in a parent that lists its children)
	local host = new("Frame", { Name = (o.name or "Tabs") .. "Row", BackgroundTransparency = 1, Position = o.position, Size = o.size or UDim2.new(1, 0, 0, 44), LayoutOrder = o.order or 0, ZIndex = z, Parent = o.parent })
	local strip = new("ScrollingFrame", {
		Name = o.name or "Tabs",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 0,
		ZIndex = z,
		Parent = host,
	}, { Kit.list(4, Enum.FillDirection.Horizontal) })
	Kit.rowHint(strip, o.bg or C.panel)
	local made: { [string]: TextButton } = {}
	local count = 0
	local api = { frame = host, buttons = made }
	function api.set(id: string)
		for tid, b in made do
			local on = tid == id
			b.TextColor3 = if on then C.text else C.sub
			local line = b:FindFirstChild("Line")
			if line and line:IsA("Frame") then
				line.BackgroundColor3 = C.accent
				line.Visible = on
			end
		end
		if made[id] then
			Kit.showInRow(strip, made[id])
		end
	end
	function api.add(id: string, text: string, onPick: (string) -> ()): TextButton
		count += 1
		local b = new("TextButton", {
			Name = "Tab_" .. id,
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(0, 0, 0, 44),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = text,
			FontFace = F.display,
			TextSize = 14,
			TextColor3 = C.sub,
			LayoutOrder = count,
			ZIndex = z + 1,
			Parent = strip,
		}, { Kit.padding(0, 12, 0, 12) })
		-- (over the padding, so the line runs under the word and its margins)
		new("Frame", { Name = "Line", BackgroundColor3 = C.accent, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 2), Visible = false, ZIndex = z + 2, Parent = b }, { Kit.round() })
		b.MouseEnter:Connect(function()
			if b.TextColor3 == C.sub then
				b.TextColor3 = C.accentHi
			end
		end)
		b.MouseLeave:Connect(function()
			local line = b:FindFirstChild("Line") :: any
			b.TextColor3 = if line and line.Visible then C.text else C.sub
		end)
		b.Activated:Connect(function()
			api.set(id)
			onPick(id)
		end)
		made[id] = b
		return b
	end
	for _, t in o.items or {} do
		api.add(t.id or t[1], t.text or t[2], o.onPick)
	end
	if o.at then
		api.set(o.at)
	end
	return api
end

-- A LITTLE OF YOUR CLASS'S COLOUR at the head of a window or a sheet, gone before the first row: the
-- one soft light in the graphite (never on a parent that lists its children)
function Kit.wash(parent: Instance, o: any?): Frame
	local p = o or {}
	return new("Frame", { Name = "Wash", BackgroundColor3 = p.color or C.accent, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, p.height or 96), ZIndex = p.zIndex or 1, Parent = parent }, {
		new("UICorner", { CornerRadius = Theme.round(p.radius or 12) }),
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.87), NumberSequenceKeypoint.new(0.5, 0.96), NumberSequenceKeypoint.new(1, 1) }) }),
	})
end

-- A PLATE WITH TWO CUT CORNERS, top left and bottom right (the title's cards and pages): whole, keylined,
-- and filling whatever it is put in. o: { color, tint? (a light from the right), cut? (pixels), line?,
-- lineAlpha?, accent? (a line down its left edge), zIndex, tl?, br? = false (that corner stays square) }
function Kit.cut(parent: Instance, o: any): Frame
	local c = o.cut or 12
	local a, b = if o.tl == false then 0 else c, if o.br == false then 0 else c
	local color, z = o.color or C.panel, o.zIndex or 1
	local holder = new("Frame", { Name = "Plate", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = parent })
	local function fill(pos: UDim2, size: UDim2, col: Color3, props: any?): Frame
		local f = new("Frame", { Name = "Fill", BackgroundColor3 = col, BorderSizePixel = 0, Position = pos, Size = size, ZIndex = z, Parent = holder })
		for k, v in props or {} do
			(f :: any)[k] = v
		end
		return f
	end
	local side = c * math.sqrt(2)
	local middle = { AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 45 }
	-- (the corner pieces first: the two plates lie over all of them but the corner itself)
	local faces = {}
	if a > 0 then
		table.insert(faces, fill(UDim2.fromOffset(a, a), UDim2.fromOffset(side, side), color, middle))
	end
	if b > 0 then
		table.insert(faces, fill(UDim2.new(1, -b, 1, -b), UDim2.fromOffset(side, side), if o.tint then color:Lerp(o.tint, 0.3) else color, middle))
	end
	table.insert(faces, fill(UDim2.fromOffset(a, 0), UDim2.new(1, -a, 1, -b), color))
	table.insert(faces, fill(UDim2.fromOffset(0, a), UDim2.new(1, -b, 1, -a), color))
	for _, f in faces do
		f:SetAttribute("Face", true)
	end
	if o.tint then
		-- (the light is in the plates themselves: a piece laid over them would show its own edge)
		for i = #faces - 1, #faces do
			local f = faces[i]
			f.BackgroundColor3 = Color3.new(1, 1, 1)
			new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, color), ColorSequenceKeypoint.new(0.2, color), ColorSequenceKeypoint.new(1, color:Lerp(o.tint, 0.3)) }), Parent = f })
		end
	end
	local line = { BackgroundTransparency = o.lineAlpha or 0.78 }
	local lc = o.line or C.strokeHi
	fill(UDim2.fromOffset(a, 0), UDim2.new(1, -a, 0, 1), lc, line)
	fill(UDim2.fromOffset(0, a), UDim2.new(0, 1, 1, -a), lc, line)
	fill(UDim2.new(0, 0, 1, -1), UDim2.new(1, -b, 0, 1), lc, line)
	fill(UDim2.new(1, -1, 0, 0), UDim2.new(0, 1, 1, -b), lc, line)
	local slant = { AnchorPoint = Vector2.new(0.5, 0.5), Rotation = -45, BackgroundTransparency = line.BackgroundTransparency }
	if a > 0 then
		fill(UDim2.fromOffset(a / 2, a / 2), UDim2.fromOffset(side, 1), lc, slant)
	end
	if b > 0 then
		fill(UDim2.new(1, -b / 2, 1, -b / 2), UDim2.fromOffset(side, 1), lc, slant)
	end
	if o.accent then
		fill(UDim2.fromOffset(0, a), UDim2.new(0, 3, 1, -a), o.accent).Name = "Accent"
	end
	return holder
end

-- A WINDOW'S GROUND (every page and card of the game): one plate, its lower right corner cut as on the
-- menu; the upper left stays square, a page's picture is in it
function Kit.pane(frame: any)
	if frame.AutomaticSize ~= Enum.AutomaticSize.None then
		-- (a card that grows with its words keeps its own face: a plate as big as the card would hold
		-- on to the size it has to follow)
		Kit.stroke(C.strokeHi, 1, 0.6).Parent = frame
		return
	end
	Kit.plate(frame, { cut = 18, tl = false, lineAlpha = 0.6 })
end

-- PUT A PANEL ON SUCH A PLATE: its own face and keyline go, the plate takes the whole of it (past its
-- padding) and lies under everything in it. Not for a panel that lists its children itself.
function Kit.plate(panel: any, o: any?): Frame
	local opts = table.clone(o or {})
	opts.zIndex = opts.zIndex or 0
	panel.BackgroundTransparency = 1
	for _, c in panel:GetChildren() do
		if c:IsA("UIStroke") then
			c.Enabled = false
		end
	end
	local plate = Kit.cut(panel, opts)
	local pad = panel:FindFirstChildOfClass("UIPadding")
	if pad then
		local l, t = pad.PaddingLeft.Offset, pad.PaddingTop.Offset
		plate.Position = UDim2.fromOffset(-l, -t)
		plate.Size = UDim2.new(1, l + pad.PaddingRight.Offset, 1, t + pad.PaddingBottom.Offset)
	end
	return plate
end

-- THE HEAD OF A MAIN WINDOW: its own place, built from parts (client/SceneArt: the street at night
-- for the city, the training hall for your skills), sinking into the panel under the words. The
-- picture comes in a moment after the window, so opening is never slower for it, and on the lowest
-- graphics it stays a wash of colour. o: { parent, scene, seed, color, height | size, position,
-- zIndex, radius, clear = how much of the place shows on its bright side (0 to 1), even = the same
-- all over (a figure stands in the middle of it) }
function Kit.hero(o: any): Frame
	local z, r = o.zIndex or 2, o.radius or 12
	local tint = o.color or C.accent
	local hero = new("Frame", {
		Name = "Hero",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Position = o.position or UDim2.new(),
		Size = o.size or UDim2.new(1, 0, 0, o.height or 120),
		ZIndex = z,
		Parent = o.parent,
	}, {
		new("UICorner", { CornerRadius = Theme.round(r) }),
		new("UIGradient", { Rotation = 0, Color = ColorSequence.new(C.panelHi, C.panelHi:Lerp(tint, 0.3)) }),
	})
	local art = new("Frame", { Name = "Art", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = hero })
	-- (dark on the side the words are on, then down into the panel)
	new("Frame", { Name = "Shade", BackgroundColor3 = C.panel, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z + 1, Parent = hero }, {
		new("UICorner", { CornerRadius = Theme.round(r) }),
		new("UIGradient", { Transparency = if o.even then NumberSequence.new(o.even) else NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.06), NumberSequenceKeypoint.new(0.62, 0.2), NumberSequenceKeypoint.new(1, o.clear or 0.72) }) }),
	})
	new("Frame", { Name = "Sink", BackgroundColor3 = C.panel, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0.4, 0), Size = UDim2.new(1, 0, 0.6, 1), ZIndex = z + 1, Parent = hero }, {
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 0.5), NumberSequenceKeypoint.new(1, 0) }) }),
	})
	-- (the fine edge under it, in the window's own colour)
	new("Frame", { Name = "Edge", BackgroundColor3 = tint, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1), ZIndex = z + 2, Parent = hero }, {
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.35, 0.6), NumberSequenceKeypoint.new(1, 0.9) }) }),
	})
	if o.scene then
		task.defer(function()
			pcall(function()
				local client = script.Parent.Parent
				if hero.Parent == nil then
					return
				end
				local Graphics = require(client:WaitForChild("Graphics") :: any)
				if not Graphics.pictures() then
					-- (a device that can't keep up: the place's sign and its colour)
					local tint2, sign = Kit.placeLook(o.scene)
					local mark = (require(script.Parent:WaitForChild("Emblem") :: any) :: any).make(sign, 64, tint2:Lerp(C.panel, 0.45))
					mark.AnchorPoint, mark.Position = Vector2.new(1, 0.5), UDim2.new(1, -64, 0.5, 0)
					mark.Parent = art
					Kit.raise(mark, z)
					return
				end
				-- (a phone's stands still)
				require(client:WaitForChild("SceneArt") :: any).draw(art, o.scene, o.seed or 7, { empty = true, env = o.env, still = Graphics.applied == "low" })
				for _, c in art:GetChildren() do
					new("UICorner", { CornerRadius = Theme.round(r), Parent = c })
				end
			end)
		end)
	end
	return hero
end

-- WHERE YOU ARE, AT A GLANCE: every window has the picture of its own place in its head, and that
-- place's quiet colour (the same dark card everywhere else). One with no place keeps the plain light.
Kit.PLACE = {
	CityMap = "street", CityStories = "cafe", CityBattles = "hunter_plaza", CityLine = "train", FirstSteps = "hunter_riverside",
	Residences = "home", Places = "home", Together = "park", TravelDesk = "market", StreetWar = "alley", GuildWar = "hunter_site",
	WorkBoards = "hunter_site", FriendsPlay = "cafe", Taxi = "train", GuildMaker = "hall", LadderPanel = "hunter_training", ProgressionPanel = "rooftop",
	Journal = "library", LegacyBook = "library", HunterBoard = "studio", AuctionBoard = "hall", Market = "market",
	PartySheet = "hunter_plaza", NpcProfile = "cafe", Association = "hall", GuildSheet = "hunter_training", HunterApp = "office",
	RaidOptions = "hunter_site", Wardrobe = "hunter_training", Stable = "hunter_riverside", OldCrowns = "hunter_plaza", WarDesk = "hunter_site",
	-- (the life's own pages, by the word over them: UI/Sheets)
	Job = "office", Gear = "hunter_training", Quests = "hunter_plaza", Friends = "cafe", Records = "library", Team = "hunter_site",
	["Do this year"] = "street", Goals = "rooftop", Rankings = "studio", Store = "market", Shop = "market", Jeweller = "market", Duels = "hunter_training",
	Ambitions = "rooftop", ["Your life"] = "home", ["Your Office"] = "office", ["How to play"] = "hunter_training", Guide = "hunter_training", Guidebook = "hunter_training", ["Family name"] = "home",
	Jeweler = "market", ["Your family"] = "home", ["What your choices did"] = "street",
	Settings = "office", Controls = "office", WeaponStrings = "hunter_training",
}
local SIGN: { [string]: any } = {
	street = { 132, 150, 176, "tab.city" }, cafe = { 204, 156, 110, "act.coffee" }, hunter_plaza = { 118, 150, 202, "tab.crew" },
	train = { 126, 160, 172, "act.map" }, hunter_riverside = { 104, 168, 168, "act.run" }, home = { 206, 164, 118, "act.house" },
	park = { 122, 176, 132, "act.leaf" }, market = { 214, 172, 96, "act.shop" }, alley = { 178, 98, 98, "misc.fight" },
	hunter_site = { 192, 142, 100, "act.flag" }, hall = { 206, 180, 116, "act.medal" }, hunter_training = { 180, 112, 106, "act.dumbbell" },
	rooftop = { 136, 126, 194, "act.star" }, library = { 178, 142, 106, "act.book" }, studio = { 112, 148, 200, "act.tv" },
	office = { 128, 150, 180, "tab.work" }, night = { 120, 128, 184, "act.star" },
}
-- a place's colour and sign (a scene's own name, or a window's)
function Kit.placeLook(name: string?): (Color3, string)
	local s = SIGN[name or ""] or SIGN[Kit.PLACE[name or ""] or ""]
	if not s then
		return C.accent, "tab.city"
	end
	return Color3.fromRGB(s[1], s[2], s[3]), s[4] -- art: a place's own light
end
function Kit.headScene(frame: Instance, name: string?, height: number, z: number, _color: Color3?): Frame?
	local scene = Theme.isHunter() and Kit.PLACE[name or ""]
	if not scene then
		return nil
	end
	local tint = Kit.placeLook(scene)
	return Kit.hero({ parent = frame, scene = scene, seed = 7, color = tint, height = height, zIndex = z, clear = 0.55 })
end

-- CARDS THAT SAY ONE THING EACH (the Association's crystals, jobs and permits; what an empty list
-- will hold). A picture on the left, a title of a few words, one short line, what it pays as chips,
-- and its buttons. As many side by side as fit, a row as tall as its tallest card. Words never end
-- in "...": a long line takes a second row, and what doesn't fit beside goes under.
--   items = { { id, title, line?, value? (right of the title), tag? = { "E-rank", color },
--     gear? | thing? | icon? | mark?(slot, z)   the picture; `tint` its light
--     facts? = { { "3 million won", color? }, ... }   bar? = { value 0..1, "2 of 5", color? }
--     buttons? = { { "Take", fn, style?, ok?, name? }, ... }   state? = "At 30 reputation" (no button)
--     dim? , ring? (Color3: the one that is yours) }, ... }
--   o = { name?, prefix?, cols? (else as many as fit), least? (a card's least width), pic?, even? (the
--     buttons share the card's width), quiet?, low? (a value stands at the line's end) }
-- -> grid, { [id or n] = { frame, title, line, value, bar, enable = { [button name] = fn(on) } } }
local function innerWidth(parent: Instance): number
	local w = Kit.sizeOf(parent).X
	local pad = parent:FindFirstChildOfClass("UIPadding")
	if pad then
		w -= pad.PaddingLeft.Offset + pad.PaddingRight.Offset
	end
	local at: any = parent
	while at and (at:IsA("GuiObject") or at:IsA("LayerCollector")) do
		local sc = at:FindFirstChildOfClass("UIScale")
		if sc and sc.Scale > 0.05 and sc.Name ~= "Motion" then
			w /= sc.Scale
		end
		at = at.Parent
	end
	return math.max(120, w)
end
-- (how many rows a line of `size` takes in `w`, told before it is laid out; a word is never cut)
local function rowsOf(text: string, size: number, w: number): number
	local per = math.max(6, w / (size * 0.52))
	local rows, at = 1, 0
	for word in string.gmatch(text, "%S+") do
		local n = #word
		if at > 0 and at + 1 + n > per then
			rows += 1
			at = n
		else
			at += (if at > 0 then 1 else 0) + n
		end
	end
	return rows
end
function Kit.deals(parent: Instance, order: number, items: { any }, o: any?): (Frame, any)
	o = o or {}
	local z = if parent:IsA("GuiObject") then parent.ZIndex + 1 else 2
	local width, gap, pic = innerWidth(parent), 8, o.pic or 48
	local cols = math.max(1, o.cols or math.floor((width + gap) / ((o.least or 316) + gap)))
	if not o.cols then
		cols = math.min(cols, math.max(1, #items))
	end
	-- (never one alone beside a hole in the last row: one more across where they fit, or one fewer)
	if cols > 1 and #items > cols and #items % cols == 1 then
		for _, n in { cols + 1, cols - 1 } do
			if n > 1 and #items % n ~= 1 and (width - gap * (n - 1)) / n >= 290 then
				cols = n
				break
			end
		end
	end
	local cw = (width - gap * (cols - 1)) / cols
	local tx = pic + 20
	local grid = new("Frame", { Name = o.name or "Deals", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = order, ZIndex = z, Parent = parent })
	-- how tall each one is, then each row
	local plan, rowH = {}, {}
	local tall = if Kit.thumb() >= 44 then 44 else 38 -- (a button, for a thumb or for a mouse)
	for i, it in items do
		local p: any = { lines = 0, foot = 0 }
		local side = 0
		if it.value and it.value ~= "" then
			side = #tostring(it.value) * 7.4 + 14
		end
		local room = cw - tx - 12
		-- (a tag that would squeeze the name to three lines stands with the facts instead)
		p.facts = it.facts or {}
		p.tag = it.tag
		if it.tag and rowsOf(tostring(it.title), 15.4, room - side - #tostring(it.tag[1]) * 7.4 - 22) > 2 then
			p.facts = { it.tag, table.unpack(p.facts) }
			p.tag = nil
		end
		local tagW = if p.tag then #tostring(p.tag[1]) * 7.4 + 22 else 0
		-- (one button and nothing else to say: it stands beside the words, in the middle)
		p.beside = 0
		if it.buttons and #it.buttons == 1 and not (#p.facts > 0 or it.facts or it.state or it.bar or o.even) then
			local bw = math.max(84, #it.buttons[1][1] * 9 + 30) + 10
			if room - bw >= math.max(110, #tostring(it.title) * 7.9 + side + tagW) then
				p.beside = bw
				room -= bw
			end
		end
		-- (the value beside the title where both fit, else under the line; o.low: at the line's own end)
		p.low = side > 0 and o.low == true and (it.line or "") ~= ""
		p.under = side > 0 and not p.low and #tostring(it.title) * 7.9 + side + tagW > room
		p.right = (if p.under or p.low then 0 else side) + tagW
		p.titleRows = math.min(3, rowsOf(tostring(it.title), 15.4, room - p.right)) -- (bold is a tenth wider)
		if it.line and it.line ~= "" then
			-- (as many as it needs: past four they ran on over the card's foot)
			p.lines = math.min(9, rowsOf(it.line, 13, room - (if p.low then side else 0)))
		end
		p.words = 18 * p.titleRows + 2 + p.lines * 16 + (if p.under then 19 else 0) + (if it.bar then 18 else 0)
		-- the foot: what it pays on the left, its buttons on the right, on one row or two
		local facts, btns = 0, 0
		for _, f in p.facts do
			facts += #f[1] * 7.4 + 22
		end
		for _, b in if p.beside > 0 then {} else it.buttons or {} do
			btns += math.max(84, #b[1] * 9 + 30) + 6
		end
		if it.state then
			btns += #it.state * 6.8 + 10
		end
		p.factsW, p.btnsW = facts, btns
		p.split = facts > 0 and btns > 0 and (o.even == true or facts + btns > cw - 24)
		p.row = if #(it.buttons or {}) > 0 then tall else 24
		-- (why not yet, longer than its card: it takes two lines, it doesn't run into the next card)
		p.wrapState = it.state ~= nil and #it.state * 6.8 + 8 > cw - 20
		if p.wrapState then
			btns = math.max(btns, cw)
			p.btnsW, p.split = btns, facts > 0
			p.row = math.max(p.row, 34)
		end
		p.trim = 12 + p.beside
		p.side = side
		p.foot = if facts == 0 and btns == 0 then 0 else (if p.split then 24 + 8 else 0) + p.row + 9
		p.h = 9 + math.max(pic, p.words) + 9 + p.foot
		plan[i] = p
		local r = (i - 1) // cols + 1
		rowH[r] = math.max(rowH[r] or 0, p.h)
	end
	local out, y, lastRow = {}, 0, 1
	for i, it in items do
		local p = plan[i]
		local c, r = (i - 1) % cols, (i - 1) // cols + 1
		if r ~= lastRow then
			y += rowH[lastRow] + gap
			lastRow = r
		end
		local h = rowH[r]
		local quiet = o.quiet or it.dim
		local card = new("Frame", {
			Name = (o.prefix or "Deal_") .. tostring(it.id or i), BackgroundColor3 = C.panelHi, BackgroundTransparency = if it.dim then 0.45 elseif quiet then 0.2 else 0, BorderSizePixel = 0,
			Position = UDim2.new(c / cols, math.floor(c * gap / cols + 0.5), 0, y), Size = UDim2.new(1 / cols, -math.ceil(gap * (cols - 1) / cols), 0, h), ZIndex = z, Parent = grid,
		}, { Kit.corner(8) })
		if it.ring then
			Kit.stroke(it.ring, 1.4, 0.2).Parent = card
		end
		-- its picture
		local tint = it.tint
		local slot = new("Frame", { Name = "Slot", BackgroundColor3 = if tint then C.panelLo:Lerp(tint, if it.dim then 0.08 else 0.18) else C.panelLo, BorderSizePixel = 0, ClipsDescendants = true, Position = UDim2.fromOffset(9, 9), Size = UDim2.fromOffset(pic, pic), ZIndex = z, Parent = card }, { Kit.corner(8) })
		local drawn = false
		if it.mark then
			drawn = pcall(it.mark, slot, z + 1)
		elseif it.gear or it.thing then
			drawn = pcall(function()
				local ItemPreview = require(script.Parent:WaitForChild("ItemPreview") :: any) :: any
				assert(it.thing or ItemPreview.has(it.gear), "no picture")
				ItemPreview.lazy(slot, it.thing or it.gear, { size = UDim2.fromScale(1, 1), frame = false, tag = false, zIndex = z + 1, tint = tint })
			end)
		end
		if not drawn then
			local mark = (require(script.Parent:WaitForChild("Emblem") :: any) :: any).make(it.icon or "misc.lock", math.floor(pic * 0.52), if tint and not it.dim then tint:Lerp(C.text, 0.25) else C.sub)
			mark.AnchorPoint, mark.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
			mark.Parent = slot
			Kit.raise(mark, z + 1)
		end
		-- its words, in the middle of the picture's height while they are shorter
		local ty = 9 + math.max(0, math.floor((pic - p.words) / 2))
		local hand: any = { frame = card, slot = slot, enable = {} }
		local function label(name: string, text: string, at: UDim2, size: UDim2, face: any, px: number, color: Color3, more: any?): TextLabel
			local t = new("TextLabel", { Name = name, BackgroundTransparency = 1, Position = at, Size = size, Text = text, FontFace = face, TextSize = px, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, ZIndex = z + 1, Parent = card })
			for k, v in more or {} do
				(t :: any)[k] = v
			end
			return t
		end
		hand.title = label("Title", tostring(it.title), UDim2.fromOffset(tx, ty), UDim2.new(1, -tx - p.trim - p.right, 0, 18 * p.titleRows), F.uiBold, 14, if it.dim then C.sub else C.text)
		local yy = ty + 18 * p.titleRows + 2
		if p.lines > 0 then
			hand.line = label("Line", tostring(it.line), UDim2.fromOffset(tx, yy), UDim2.new(1, -tx - p.trim - (if p.low then p.side else 0), 0, 16 * p.lines), F.uiMedium, 13, it.lineColor or if it.dim then C.faint else C.sub)
			yy += 16 * p.lines
		end
		local tagX = p.trim
		if it.value and it.value ~= "" then
			hand.value = if p.under then label("Value", tostring(it.value), UDim2.fromOffset(tx, yy + 2), UDim2.new(1, -tx - 12, 0, 17), F.uiBold, 13, it.valueColor or C.money)
				else label("Value", tostring(it.value), UDim2.new(1, -p.trim, 0, if p.low then ty + 18 * p.titleRows + 2 else ty), UDim2.fromOffset(p.side, 18), F.uiBold, 13, it.valueColor or C.money, { AnchorPoint = Vector2.new(1, 0), TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false })
			yy += if p.under then 19 else 0
			tagX += if p.under or p.low then 0 else #tostring(it.value) * 7.4 + 8
		end
		if p.tag then
			local tag = Kit.chip(p.tag[1], p.tag[2])
			tag.Name = "Tag"
			tag.AnchorPoint, tag.Position, tag.ZIndex = Vector2.new(1, 0), UDim2.new(1, -tagX, 0, ty - 4), z + 1
			tag.Parent = card
		end
		if it.bar then
			hand.bar = Kit.bar({ parent = card, name = "Bar", position = UDim2.fromOffset(tx, yy + 9), size = UDim2.new(1, -tx - 12 - (if it.bar[2] then #it.bar[2] * 7 + 10 else 0), 0, 6), value = it.bar[1], color = it.bar[3], zIndex = z + 1 })
			if it.bar[2] then
				hand.count = label("Count", it.bar[2], UDim2.new(1, -12, 0, yy + 3), UDim2.fromOffset(#it.bar[2] * 7 + 6, 18), F.uiBold, 12, C.sub, { AnchorPoint = Vector2.new(1, 0), TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false })
			end
		end
		local function button(b: any, n: number, into: Instance, size: UDim2): TextButton
			-- (its name and whether it can be pressed: by key, or fourth and fifth in the list)
			local called = b.name or b[5] or "Act"
			local can = b.ok ~= false and b[4] ~= false
			local btn, enable = Kit.button({ name = called, text = b[1], plain = true, textSize = 13, style = b[3] or "secondary", enabled = can, onClick = b[2], order = n, zIndex = z + 2, parent = into, size = size })
			hand.enable[called] = enable
			hand[called] = btn
			return btn
		end
		if p.beside > 0 then
			local btn = button(it.buttons[1], 1, card, UDim2.fromOffset(p.beside - 10, tall))
			btn.AnchorPoint, btn.Position = Vector2.new(1, 0.5), UDim2.new(1, -9, 0.5, 0)
		end
		-- its foot, on the card's floor
		if p.foot > 0 then
			local many = #(it.buttons or {})
			local rowPx = p.row
			if #p.facts > 0 then
				local up = if p.split then rowPx + 8 + 9 else 9 + math.floor((rowPx - 24) / 2)
				local strip = new("Frame", { Name = "Facts", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 9, 1, -up), Size = UDim2.new(1, -18, 0, 24), ZIndex = z + 1, Parent = card }, { Kit.list(6, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center) })
				for n, f in p.facts do
					local chip = Kit.chip(f[1], if it.dim then C.faint else f[2], n)
					chip.Name = "Fact" .. n
					chip.ZIndex = z + 1
					chip.Parent = strip
				end
			end
			if many > 0 or it.state then
				local strip = new("Frame", { Name = "Actions", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -9, 1, -9), Size = UDim2.new(if o.even or p.split or p.wrapState then 1 else 0, if o.even or p.split or p.wrapState then -18 else p.btnsW, 0, rowPx), ZIndex = z + 1, Parent = card }, { Kit.list(6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center) })
				if it.state then
					new("TextLabel", { Name = "State", BackgroundTransparency = 1, Size = if p.wrapState then UDim2.fromScale(1, 1) else UDim2.new(0, #it.state * 6.8 + 8, 1, 0), TextWrapped = p.wrapState, Text = it.state, FontFace = F.uiMedium, TextSize = 12, TextColor3 = it.stateColor or C.faint, TextXAlignment = Enum.TextXAlignment.Right, LayoutOrder = 0, ZIndex = z + 2, Parent = strip })
				end
				for n, b in it.buttons or {} do
					button(b, n, strip, if o.even or p.split then UDim2.new(1 / many, -6 * (many - 1) / many, 1, 0) else UDim2.new(0, math.max(84, #b[1] * 9 + 30), 1, 0))
				end
			end
		end
		out[it.id or i] = hand
	end
	grid.Size = UDim2.new(1, 0, 0, if #items > 0 then y + rowH[lastRow] else 0)
	return grid, out
end

-- WHAT A LIST WILL HOLD (the owner: "dont have empty uis"): where there is nothing yet, the things
-- that go there as real cards, quiet, each with its picture and how you get it (UI/Soon has them by
-- name). items = { { title, line, value?, gear? | thing? (a thing's own picture), icon? (a sign), id? }, ... }
function Kit.later(parent: Instance, order: number, items: { any }, wide: boolean?): Frame
	local two = #items > 1 and (if wide ~= nil then wide else innerWidth(parent) >= 620)
	return (Kit.deals(parent, order, items, { name = "Later", prefix = "Later_", cols = if two then 2 else 1, quiet = true, low = true }))
end

-- NUMBERS AS TILES: what you have or get, each a sign, a big word and what it means under it.
-- items = { { icon, value, label, color? }, ... }
function Kit.tiles(parent: Instance, order: number, items: { any }, cols: number?): Frame
	local z = if parent:IsA("GuiObject") then parent.ZIndex + 1 else 2
	local width, gap, h = innerWidth(parent), 8, 0
	local n = cols or math.max(2, math.min(#items, math.floor((width + gap) / 216)))
	local cw = (width - gap * (n - 1)) / n
	for _, it in items do
		h = math.max(h, 12 + 22 + 4 + 16 * math.min(3, rowsOf(it[3], 13, cw - 24)) + 12)
	end
	local rows = math.ceil(#items / n)
	local grid = new("Frame", { Name = "Tiles", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, rows * (h + gap) - gap), LayoutOrder = order, ZIndex = z, Parent = parent })
	for i, it in items do
		local c, r = (i - 1) % n, (i - 1) // n
		-- (one alone in the last row takes all of it: there was a hole beside it)
		local alone = i == #items and c == 0 and n > 1
		local card = new("Frame", { Name = "Tile_" .. i, BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Position = UDim2.new(c / n, math.floor(c * gap / n + 0.5), 0, r * (h + gap)), Size = if alone then UDim2.new(1, 0, 0, h) else UDim2.new(1 / n, -math.ceil(gap * (n - 1) / n), 0, h), ZIndex = z, Parent = grid }, { Kit.corner(8) })
		local mark = (require(script.Parent:WaitForChild("Emblem") :: any) :: any).make(it[1], 20, it[4] or C.sub)
		mark.Position = UDim2.fromOffset(12, 13)
		mark.Parent = card
		Kit.raise(mark, z + 1)
		new("TextLabel", { Name = "Value", BackgroundTransparency = 1, Position = UDim2.fromOffset(40, 12), Size = UDim2.new(1, -52, 0, 22), Text = it[2], FontFace = F.title, TextSize = 17, TextColor3 = it[4] or C.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 1, Parent = card })
		new("TextLabel", { Name = "Label", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 38), Size = UDim2.new(1, -24, 1, -46), Text = it[3], FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = z + 1, Parent = card })
	end
	return grid
end

-- WHAT A THING GIVES YOU, AS PICTURES: two or three cards, a place, a title and one line each. In a
-- row where there is room, else under each other. items = { { title, line, scene, go?, name? }, ... }
-- (`go`: the card is a button and leads there; it lights up, it doesn't move)
function Kit.pictureCards(parent: Instance, order: number, items: { any }, wide: boolean?): Frame
	local z = if parent:IsA("GuiObject") then parent.ZIndex + 1 else 2
	local across = if wide ~= nil then wide else Kit.sizeOf(parent).X >= 620
	local n = #items
	local h = if across then 138 else 84
	local f = new("Frame", { Name = "Pictures", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if across then h else n * h + (n - 1) * 8), LayoutOrder = order, ZIndex = z, Parent = parent })
	for i, it in items do
		local tint = Kit.placeLook(it.scene)
		local card = Kit.hero({
			parent = f, scene = it.scene, seed = 3 + i, color = tint, radius = 8, zIndex = z,
			position = if across then UDim2.new((i - 1) / n, if i > 1 then 4 else 0, 0, 0) else UDim2.fromOffset(0, (i - 1) * (h + 8)),
			size = if across then UDim2.new(1 / n, if i == 1 or i == n then -4 else -8, 0, h) else UDim2.new(1, 0, 0, h),
		})
		card.Name = "Picture_" .. i
		local into: Instance, right = card, 28
		if it.go then
			local b = new("TextButton", { Name = it.name or "Go_" .. i, AutoButtonColor = false, Text = "", BackgroundColor3 = C.text, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z + 2, Parent = card }, { Kit.corner(8) })
			local edge = Kit.stroke(tint, 1, 0.6)
			edge.Parent = b
			local function light(clear: number, line: number)
				return function()
					Kit.tween(b, 0.12, { BackgroundTransparency = clear })
					Kit.tween(edge, 0.12, { Transparency = line })
				end
			end
			b.MouseEnter:Connect(function()
				if not Motion.touchOnly() then
					light(0.92, 0.1)()
				end
			end)
			b.MouseLeave:Connect(light(1, 0.6))
			b.SelectionGained:Connect(light(0.92, 0.1))
			b.SelectionLost:Connect(light(1, 0.6))
			b.MouseButton1Down:Connect(light(0.84, 0))
			b.MouseButton1Up:Connect(light(1, 0.6))
			Motion.attach(b, { scale = new("UIScale", { Name = "Press", Parent = b }), press = 0.98 })
			b.Activated:Connect(function()
				Motion.run(b, it.go)
			end)
			local ch = Kit.chevron(b, 14, C.text, "right", z + 3)
			ch.AnchorPoint, ch.Position = Vector2.new(1, 0.5), UDim2.new(1, -14, 0.5, 0)
			into, right = b, 50
		end
		new("TextLabel", { Name = "Title", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -46), Size = UDim2.new(1, -right, 0, 20), Text = it.title, FontFace = F.title, TextSize = 17, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 2, Parent = into })
		new("TextLabel", { Name = "Line", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -10), Size = UDim2.new(1, -right, 0, 34), Text = it.line, FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, ZIndex = z + 2, Parent = into })
	end
	return f
end

-- TWO FRAMES, and every page is one of them, in the middle of the screen:
--   page   a part of the game (gear, news, journal, the auction, the legacy book)
--   card   a short list or a question
-- (a board, the skill tree and the team, takes the room there is.) What is behind steps back: out
-- of a life it is nearly gone, so nothing of it is left round a page; in the city you still see the
-- street (Kit.inCity, client/HunterLive sets it).
Kit.FRAME = { page = Vector2.new(980, 720), card = Vector2.new(480, 620), board = Vector2.new(1320, 860) }
Kit.inCity = false
Kit.still = false -- (a window being made takes another's place: no second entrance)
Kit.tapOut = Layers.tapOut
-- (six pixels under the middle: MY LIFE stays free over it, an answer's line under it)
Kit.MIDDLE = UDim2.new(0.5, 0, 0.5, 6)
-- how big a page is in there. (A small phone's page starts under the top row's buttons, not behind them)
function Kit.pageSize(parent: Instance): UDim2
	local s = Kit.sizeOf(parent)
	return UDim2.new(0.94, 0, 0.88, if s.X < 700 and s.Y < 760 then -16 else 0)
end
function Kit.back(card: boolean?): number
	return if card then 0.4 elseif Kit.inCity then 0.34 else 0.06
end

-- THE WINDOW: the one frame with a title. It dims what is behind it, opens fast and closes
-- faster. The X is top right, always.
--	max    a size of its own, where the page that comes after it has one (Kit.fetch)
--	sheet  a phone held upright: it stands on the bottom edge, as UI/NpcProfile's pages do
function Kit.window(o: any): any
	local z = o.zIndex or PARTS_Z
	local max = o.max or if o.page then Kit.FRAME.page else Vector2.new(Kit.FRAME.card.X, if o.size then o.size.Y else Kit.FRAME.card.Y)
	-- (one that takes another's place, Kit.fetch: the dark behind it is there already, and it doesn't come in twice)
	local still = Kit.still == true
	local low = o.sheet == true and Kit.sizeOf(o.parent).X < 700
	local w: any = {}
	if o.scrim ~= false then
		w.scrim = new("TextButton", {
			Name = (o.name or "Window") .. "Scrim",
			Text = "",
			AutoButtonColor = false,
			Active = true,
			BackgroundColor3 = C.shade,
			BackgroundTransparency = if still then Kit.back(not o.page) else 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 1, 160),
			Position = UDim2.fromOffset(0, -80),
			ZIndex = z - 1,
			Parent = o.parent,
		})
		if not still then
			Kit.tween(w.scrim, Theme.motion.panel, { BackgroundTransparency = Kit.back(not o.page) })
		end
	end
	local frame = new("Frame", {
		Name = o.name or "Window",
		AnchorPoint = if low then Vector2.new(0.5, 1) else Vector2.new(0.5, 0.5),
		Position = if low then UDim2.new(0.5, 0, 1, -44) else Kit.MIDDLE,
		Size = if low then UDim2.new(1, -12, 1, -102) elseif o.fit then UDim2.new(0.94, 0, 0, 0) else Kit.pageSize(o.parent),
		AutomaticSize = if o.fit then Enum.AutomaticSize.Y else Enum.AutomaticSize.None,
		BackgroundColor3 = C.panel,
		BorderSizePixel = 0,
		Active = true,
		ZIndex = z,
		Parent = o.parent,
	}, {
		new("UISizeConstraint", { MaxSize = max }),
		Kit.corner(12),
	})
	Kit.pane(frame)
	if not o.fit and not Kit.headScene(frame, o.name, if o.sub and o.sub ~= "" then 69 else 53, z) then
		Kit.wash(frame, { zIndex = z })
	end
	w.frame = frame
	w.title = new("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(18, 12),
		Size = UDim2.new(1, -78, 0, 30),
		Text = o.title or "",
		FontFace = F.title,
		TextSize = 22,
		TextScaled = true,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = z + 1,
		Parent = frame,
	}, { new("UITextSizeConstraint", { MaxTextSize = 22, MinTextSize = 14 }) })
	w.sub = new("TextLabel", {
		Name = "Sub",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(18, 42),
		Size = UDim2.new(1, -78, 0, 18),
		Text = o.sub or "",
		RichText = true,
		FontFace = F.ui,
		TextSize = 13,
		TextColor3 = C.sub,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		Visible = o.sub ~= nil and o.sub ~= "",
		ZIndex = z + 1,
		Parent = frame,
	})
	-- (a screen that is cleared away whole, by a walk into a Gate, takes its shade with it)
	pcall(function()
		frame.Destroying:Connect(function()
			if w.scrim and not w.leaving then
				w.scrim:Destroy()
			end
		end)
	end)
	local gone = false
	function w.close(quiet: boolean?)
		if gone then
			return
		end
		gone = true
		w.leaving = true
		local s = w.scrim
		-- (a shade that went with its whole screen has nothing left to fade)
		if s and s.Parent then
			s.Active = false
			Kit.tween(s, 0.12, { BackgroundTransparency = 1 })
			task.delay(0.14, function()
				s:Destroy()
			end)
		end
		frame:Destroy()
		if o.onClose and not quiet then
			o.onClose()
		end
	end
	-- (gone in this very frame, and nobody is told: the page it waited for takes its place)
	function w.swap()
		if gone then
			return
		end
		gone = true
		w.leaving = true
		if w.scrim then
			w.scrim:Destroy()
		end
		frame:Destroy()
	end
	local x = Kit.closeButton(frame, function()
		w.close()
	end, z + 2)
	x.Name = "Close"
	w.x = x
	-- (the scrim closes it: the way out a phone's thumb looks for)
	if w.scrim and o.tapOut ~= false then
		Layers.tapOut(w.scrim, function()
			w.close()
		end)
	end
	-- (UI/Layers: one window at a time; a window inside another's own layer is that one's part)
	if o.layer ~= false then
		Layers.open(frame, { kind = o.kind, scrim = w.scrim, close = w.close })
	end
	local top = if o.sub and o.sub ~= "" then 68 else 52
	local rule = new("Frame", { Name = "Rule", BackgroundColor3 = C.strokeHi, BackgroundTransparency = 0.86, BorderSizePixel = 0, Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 0, 1), ZIndex = z + 1, Parent = frame })
	local body = new(if o.fit then "Frame" else "ScrollingFrame", {
		Name = "Body",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, top + 1),
		Size = if o.fit then UDim2.new(1, 0, 0, 0) else UDim2.new(1, 0, 1, -top - 2),
		AutomaticSize = if o.fit then Enum.AutomaticSize.Y else Enum.AutomaticSize.None,
		ZIndex = z + 1,
		Parent = frame,
	}, { Kit.list(8), Kit.padding(12, 18, 18, 18) })
	if not o.fit then
		body.CanvasSize = UDim2.new()
		body.AutomaticCanvasSize = Enum.AutomaticSize.Y
		body.ScrollBarThickness = 3
		body.ScrollBarImageColor3 = C.strokeHi
		body.ScrollingDirection = Enum.ScrollingDirection.Y
		Kit.foot(body)
	end
	w.body = body
	local footH = 0
	local function place()
		rule.Position = UDim2.fromOffset(0, top)
		body.Position = UDim2.fromOffset(0, top + 1)
		if not o.fit then
			body.Size = UDim2.new(1, 0, 1, -top - 2 - footH)
		end
	end
	function w.tabs(items: any, onPick: (string) -> (), at: string?)
		local strip = Kit.tabs({ parent = frame, position = UDim2.fromOffset(8, top - 2), size = UDim2.new(1, -16, 0, 44), items = items, onPick = onPick, at = at, zIndex = z + 2 })
		top += 42
		place()
		return strip.set
	end
	function w.foot(height: number?)
		footH = height or 68
		place()
		local f = new("Frame", { Name = "Foot", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, footH), ZIndex = z + 1, Parent = frame }, { Kit.list(8, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center), Kit.padding(12, 18, 12, 18) })
		return f
	end
	function w.clear()
		for _, c in body:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		if body:IsA("ScrollingFrame") then
			body.CanvasPosition = Vector2.new(0, 0)
		end
	end
	if not still then
		Motion.enter(frame, 0.98)
	end
	w.guard = Kit.guard(body, { frame = frame, close = w.close })
	if not o.fit and o.hug ~= false and o.kind ~= "mod" then
		Kit.hug(frame, body)
	end
	return w
end

-- SO MANY IN A ROW, at most `most`: as full a last row as can be, and never one alone beside a hole
function Kit.inRow(n: number, most: number): number
	if n <= most then
		return math.max(1, n)
	end
	local best, least = most, math.huge
	for p = most, 2, -1 do
		local holes = math.ceil(n / p) * p - n
		local cost = holes / p + (most - p) * 0.35 + (if holes == p - 1 then 1 else 0)
		if cost < least then
			best, least = p, cost
		end
	end
	return best
end

-- NOTHING IS CUT THROUGH THE MIDDLE at the foot of a page that goes on below: its last lines sink
-- into the window's ground, till you're at its end. `page` is a ScrollingFrame that its parent
-- doesn't list (no UIListLayout beside it); the fade keeps to wherever the page is put.
function Kit.foot(page: any, color: Color3?, tall: number?): Frame?
	local holder = page.Parent
	if not holder or holder:FindFirstChildOfClass("UIListLayout") then
		return nil
	end
	local h = tall or 34
	local fade = new("Frame", { Name = "PageFoot", BackgroundColor3 = color or C.panel, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Active = false, Visible = false, ZIndex = page.ZIndex + 20, Parent = holder }, {
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.75, 0.15), NumberSequenceKeypoint.new(1, 0.02) }) }),
	})
	local function put()
		local p, z, a = page.Position, page.Size, page.AnchorPoint
		fade.Position = UDim2.new(p.X.Scale - z.X.Scale * a.X, p.X.Offset - z.X.Offset * a.X, p.Y.Scale + z.Y.Scale * (1 - a.Y), p.Y.Offset + z.Y.Offset * (1 - a.Y))
		fade.Size = UDim2.new(z.X.Scale, z.X.Offset - 7, 0, h) -- (beside the bar)
	end
	local function more()
		local left = Kit.measure(page, "AbsoluteCanvasSize").Y - Kit.measure(page, "AbsoluteWindowSize").Y - page.CanvasPosition.Y
		fade.Visible = page.Visible and left > 12
	end
	put()
	for _, prop in { "Position", "Size", "AnchorPoint" } do
		Kit.onChange(page, prop, put)
	end
	for _, prop in { "AbsoluteCanvasSize", "AbsoluteWindowSize", "CanvasPosition", "Visible" } do
		Kit.onChange(page, prop, more)
	end
	pcall(function()
		page.Destroying:Connect(function()
			fade:Destroy()
		end)
	end)
	task.defer(function()
		pcall(more) -- (a page drawn again in the same frame is gone by now)
	end)
	return fade
end

-- NO WINDOW IS EVER BLANK. (The owner: "alot of guis are empty".) A window that has nothing in it
-- yet says "Loading..."; one whose answer never came, or whose page broke on the way, says so with
-- a TRY AGAIN (it opens again what opened it: Kit.opener) or, if nothing can be asked again, CLOSE.
-- The moment there is something to look at, the words step aside.
Kit.opened = nil :: any -- { again, at }: what opened the window being made (client/App, UI/CityMenu)
function Kit.opener(again: () -> ())
	Kit.opened = { again = again, at = os.clock() }
end
local function something(root: Instance, sure: boolean, depth: number): boolean
	for _, c in root:GetChildren() do
		if c:IsA("GuiObject") then
			local o = c :: any
			if o.Visible and o.Name ~= "Guard" then
				if o.Name == "Coming" then
					return true -- (its page has asked, and says so itself: Kit.ask)
				elseif c:IsA("ViewportFrame") or ((c:IsA("ImageLabel") or c:IsA("ImageButton")) and o.Image ~= "" and o.ImageTransparency < 0.95) then
					return true
				elseif (c:IsA("TextLabel") or c:IsA("TextButton")) and o.Text ~= "" and (not sure or o.TextTransparency < 0.95) then
					return true
				elseif c:IsA("TextBox") then
					return true
				elseif depth < 14 and something(c, sure, depth + 1) then
					return true
				end
			end
		elseif c:IsA("Folder") and depth < 14 and something(c, sure, depth + 1) then
			return true
		end
	end
	return false
end
-- (a page's own "one moment" words: when nothing comes, they turn into "it didn't load")
-- ("Opening the guide...", "Asking the Association...")
local WAITING = { "^Loading", "^%u%a+ing [%a%s']+%.%.%.$", "^The fire is coming up", "^One moment", "^Checking the radio" }
local function waitingWords(root: Instance, depth: number): any
	for _, c in root:GetChildren() do
		if c:IsA("TextLabel") then
			if c.Visible and c.Name ~= "Sub" then
				for _, w in WAITING do
					if string.find(c.Text, w) then
						return c
					end
				end
			end
		elseif (c:IsA("GuiObject") and (c :: any).Visible) or c:IsA("Folder") then
			local got = if depth < 5 then waitingWords(c, depth + 1) else nil
			if got then
				return got
			end
		end
	end
	return nil
end
-- (what isn't the page itself)
local FURNITURE = { Title = true, Sub = true, Close = true, Rule = true, Hero = true, Guard = true, Tabs = true, Header = true, Wash = true, Key = true, Plate = true }
-- A WINDOW IS AS TALL AS WHAT IT HOLDS (the owner: "dont have empty uis"): up to its frame's most,
-- never under `least` (four tenths of the screen). It keeps its top edge while you go through its pages, and its whole height
-- while nothing has come yet. A window with a second part of its own (a picture beside the list, a
-- page drawn over it) keeps the height it asked for.
-- (what was measured is only known in a live game; tools/gui_render does the same sum for a picture)
function Kit.hug(frame: any, body: any, least: number?): any
	local low = least or 0.4 -- (a share of the screen's height; over 1: pixels)
	local cap = frame:FindFirstChildOfClass("UISizeConstraint") :: any
	local list = body:FindFirstChildOfClass("UIListLayout")
	if not cap or not list then
		return nil
	end
	local most, at, born = cap.MaxSize, cap.MaxSize.Y, os.clock()
	local home = frame.Position
	frame:SetAttribute("Hug", low)
	frame:SetAttribute("HugMost", most.Y) -- (UI/PageTabs: how tall it may still grow)
	body:SetAttribute("HugBody", true)
	local function floor(k: number): number
		local screen = frame:FindFirstAncestorWhichIsA("LayerCollector")
		return if low > 1 then low else math.min(most.Y, Kit.measure(screen, "AbsoluteSize").Y / k * low)
	end
	local function alone(): boolean
		if not body.Visible then
			return false
		end
		for _, c in frame:GetChildren() do
			if c ~= body and c:IsA("GuiObject") and c.Visible and not FURNITURE[c.Name] and c.Name ~= "Foot" and (c :: any).Size.Y.Scale > 0 then
				return false
			end
		end
		for _, c in body:GetChildren() do
			if c:IsA("GuiObject") and c.Visible and (c :: any).Size.Y.Scale > 0 then
				return false
			end
		end
		return true
	end
	local function fit()
		if not Kit.alive(frame) then
			return
		end
		local k = Kit.zoomOf(frame)
		local h = Kit.measure(list, "AbsoluteContentSize").Y / k
		if h <= 4 then
			return
		end
		local want = most.Y
		if alone() then
			local pad = body:FindFirstChildOfClass("UIPadding")
			want = math.clamp(math.ceil(h + (if pad then pad.PaddingTop.Offset + pad.PaddingBottom.Offset else 0) - body.Size.Y.Offset + 2), floor(k), most.Y)
		end
		-- (while it comes in, a hair smaller than it is, its measure is a hair off as well)
		local own = frame:FindFirstChildOfClass("UIScale")
		if math.abs(want - at) < (if own and math.abs(own.Scale - 1) > 0.002 then 10 else 2) then
			return
		end
		at = want
		local size = Vector2.new(most.X, want)
		local pos = frame.Position
		if os.clock() - born < 0.6 and pos.Y.Scale > 0 then
			cap.MaxSize = size
			return
		end
		-- (its top edge stays, unless the foot would leave the screen)
		local parent = frame.Parent
		local ks = k / math.max(0.05, (frame:FindFirstChildOfClass("UIScale") or { Scale = 1 }).Scale)
		local room = Kit.measure(parent, "AbsoluteSize").Y / ks
		local was = Kit.measure(frame, "AbsoluteSize").Y / k
		if room > 50 and was > 50 and frame.AnchorPoint.Y == 0.5 then
			local tall = math.min(want, frame.Size.Y.Scale * room + frame.Size.Y.Offset)
			local mid = pos.Y.Scale * room + pos.Y.Offset - was / 2 + tall / 2
			mid = math.max(math.min(mid, room - 8 - tall / 2), 8 + tall / 2)
			Kit.tween(frame, 0.16, { Position = UDim2.new(pos.X.Scale, pos.X.Offset, 0.5, mid - room / 2) })
		end
		Kit.tween(cap, 0.16, { MaxSize = size })
	end
	Kit.onChange(list, "AbsoluteContentSize", fit)
	Kit.onChange(body, "Size", fit)
	-- (a phone is turned: back to the middle, and as tall as this screen lets it be. It kept its old
	-- top edge, and half of it hung over the screen's)
	local screen = frame:FindFirstAncestorWhichIsA("LayerCollector")
	local turned = if screen then Kit.resized(screen, function()
		if Kit.alive(frame) then
			frame.Position, cap.MaxSize = home, most
			at, born = most.Y, os.clock()
			task.defer(fit)
		end
	end) else nil
	pcall(function()
		frame.Destroying:Connect(function()
			if turned then
				turned:Disconnect()
			end
		end)
	end)
	-- (something laid over the page, a gift to pick: it needs the whole window while it is there)
	pcall(function()
		frame.ChildAdded:Connect(function()
			task.defer(fit)
		end)
		frame.ChildRemoved:Connect(function()
			task.defer(fit)
		end)
	end)
	Kit.onChange(body, "Visible", fit)
	return { fit = fit }
end
-- WHAT IS COMING, IN ITS OWN SHAPE: quiet blocks that breathe while the server is asked (rows of a
-- list, cards with a picture, tiles, a page with a figure beside its lines). Nothing to read, nothing to
-- press; the real thing takes its place. Still where motion is off
Kit.SHAPES = { rows = { 1, 56 }, cards = { 3, 168 }, tiles = { 5, 104 }, page = { 1, 56 } }
function Kit.coming(parent: Instance, o: any?): Frame
	local opts = o or {}
	local z = opts.zIndex or 2
	local shape = Kit.SHAPES[opts.shape or "rows"] or Kit.SHAPES.rows
	local wide = if opts.width and opts.width > 0 then opts.width else 460
	local across = math.max(1, math.min(shape[1], math.floor(wide / (if opts.shape == "tiles" then 104 else 150))))
	local tall, gap = shape[2], 8
	local f = new("Frame", { Name = "Coming", BackgroundTransparency = 1, ClipsDescendants = true, Size = opts.size or UDim2.fromScale(1, 1), Position = opts.position or UDim2.new(), LayoutOrder = opts.order or 0, ZIndex = z, Parent = parent })
	local function block(host: Instance, pos: UDim2, size: UDim2, r: number, t: number): Frame
		return new("Frame", { Name = "Block", BackgroundColor3 = C.strokeHi, BackgroundTransparency = t, BorderSizePixel = 0, Position = pos, Size = size, ZIndex = z + 1, Parent = host }, { Kit.corner(r) })
	end
	local n = opts.count or (across * math.max(2, math.ceil(420 / (tall + gap))))
	for i = 0, n - 1 do
		local col, row = i % across, i // across
		local card = new("Frame", {
			Name = "Soft",
			BackgroundColor3 = C.panelHi,
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
			Position = UDim2.new(col / across, if col == 0 then 0 else gap / 2, 0, row * (tall + gap)),
			Size = UDim2.new(1 / across, if across == 1 then 0 elseif col == 0 or col == across - 1 then -gap / 2 else -gap, 0, tall),
			ZIndex = z,
			Parent = f,
		}, { Kit.corner(8) })
		-- (lines of different lengths, so it reads as a list and not as a wall)
		local long = 0.34 + 0.17 * ((i * 7) % 5) / 5
		if across == 1 then
			block(card, UDim2.fromOffset(12, tall / 2 - 17), UDim2.fromOffset(34, 34), 8, 0.88)
			block(card, UDim2.fromOffset(58, tall / 2 - 13), UDim2.new(long, 0, 0, 10), 5, 0.86)
			block(card, UDim2.fromOffset(58, tall / 2 + 6), UDim2.new(long + 0.18, 0, 0, 8), 4, 0.92)
		else
			block(card, UDim2.fromOffset(8, 8), UDim2.new(1, -16, 1, -48), 6, 0.93)
			block(card, UDim2.new(0, 10, 1, -30), UDim2.new(long + 0.1, 0, 0, 9), 5, 0.86)
			block(card, UDim2.new(0, 10, 1, -15), UDim2.new(long + 0.3, 0, 0, 7), 4, 0.92)
		end
		if Motion.level == "full" then
			local ok, t = pcall(function()
				return TweenService:Create(card, TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, 0.09 * (row + col)), { BackgroundTransparency = 0.74 })
			end)
			if ok and t then
				t:Play()
			end
		end
	end
	return f
end

-- how long a question may take before the screen says so (seconds), and before it is given up on
Kit.SLOW_AFTER, Kit.LOST_AFTER = 6, 17
-- "it takes long", with the way to ask again; the shapes stay under it
function Kit.slow(parent: Instance, order: number, z: number, again: () -> (), label: string?): Frame
	local f = new("Frame", { Name = "Slow", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = z, Parent = parent }, { Kit.list(8, nil, Enum.HorizontalAlignment.Center), Kit.padding(6, 0, 6, 0) })
	Kit.text({ Name = "Words", Text = "The server is taking its time.", FontFace = F.uiMedium, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 1, ZIndex = z, Parent = f })
	Kit.button({ name = "TryAgain", text = label or "Try again", plain = true, style = "primary", size = UDim2.fromOffset(150, 44), textSize = 14, order = 2, zIndex = z + 1, parent = f, onClick = again })
	return f
end
function Kit.guard(holder: any, opts: any?): any
	local o = opts or {}
	local g: any = { shape = o.shape }
	local at = os.clock()
	local opened = Kit.opened
	Kit.opened = nil -- (it is this window's)
	local again = o.again or (if opened and at - opened.at < 20 then opened.again else nil)
	local card: any, state = nil, nil
	local forced: any = nil
	local slowed: any = nil -- (the line under a page's own waiting words)
	local Net: any = nil
	pcall(function()
		Net = require(script.Parent.Parent:WaitForChild("Net") :: any)
	end)
	local function blank(sure: boolean): boolean
		if something(holder, sure, 0) then
			return false
		end
		-- (a window that draws beside its body has something too)
		if o.frame then
			for _, c in (o.frame :: Instance):GetChildren() do
				if c ~= holder and c:IsA("GuiObject") and (c :: any).Visible and not FURNITURE[c.Name] and something(c, sure, 0) then
					return false
				end
			end
		end
		return true
	end
	local handled: any = nil
	local function press()
		if g.retry then
			at, handled = os.clock(), Net and Net.trouble
			g.retry()
		elseif again then
			if o.close then
				o.close(true)
			end
			task.spawn(function()
				Layers.press(again)
			end)
		elseif o.close then
			o.close()
		end
	end
	local function sayAgain(): string?
		return if g.retry or again then nil else "Close"
	end
	local function slowLine(parent: Instance, order: number, z: number): Frame
		return Kit.slow(parent, order, z, press, sayAgain())
	end
	-- (the page's own place: as big as it is, or as a card that grows with what it holds starts out)
	local function room(): UDim2
		local h = holder.Size.Y
		return if h.Scale == 0 and h.Offset < 160 then UDim2.new(holder.Size.X.Scale, holder.Size.X.Offset, 0, 196) else holder.Size
	end
	local function show(want: string?, words: string?)
		if want == state then
			if card and card.Parent and want ~= "failed" then
				card.Position, card.Size = holder.Position, room() -- (tabs came, a foot: the page moved)
			end
			return
		end
		local was = state
		state = want
		-- (slow: the same shapes, with a line over them)
		if want == "slow" and was == "loading" and card and card.Parent then
			local l = card:FindFirstChild("Loading")
			if l then
				l:Destroy()
			end
			slowLine(card, 1, holder.ZIndex + 4)
			return
		end
		if card then
			pcall(card.Destroy, card) -- (it may have gone with its window)
			card = nil
		end
		if not want or not holder.Parent then
			return
		end
		local waits = want ~= "failed"
		card = new("Frame", {
			Name = "Guard",
			BackgroundTransparency = 1,
			ClipsDescendants = waits,
			Position = holder.Position,
			AnchorPoint = holder.AnchorPoint,
			Size = if waits then room() else UDim2.new(holder.Size.X.Scale, holder.Size.X.Offset, 0, 150),
			ZIndex = holder.ZIndex + 1,
			Parent = holder.Parent,
		}, { Kit.list(10, nil, Enum.HorizontalAlignment.Center, if waits then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Center), Kit.padding(if waits then 12 else 16, 18, 8, 18) })
		if waits then
			local l = Kit.text({ Name = "Loading", Text = "Loading...", FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 1, ZIndex = holder.ZIndex + 4, Parent = card })
			l.TextTransparency = 0
			local own = holder:FindFirstChildOfClass("UIGridLayout")
			Kit.coming(card, { shape = g.shape or (if own then "cards" else "rows"), width = Kit.measure(holder, "AbsoluteSize").X, size = UDim2.new(1, 0, 0, 900), order = 2, zIndex = holder.ZIndex + 1 })
			if want == "slow" then
				l:Destroy()
				slowLine(card, 1, holder.ZIndex + 4)
			end
		else
			Kit.failed(card, 1, words, press, sayAgain())
		end
	end
	-- (told by the window itself: it asked, and nothing came. g.retry asks again in the same window)
	function g.fail(words: string?)
		forced = { words = words }
		state = nil
		show("failed", words)
	end
	function g.loading()
		forced = nil
		at = os.clock()
		show("loading")
	end
	g.blank = blank
	task.spawn(function()
		task.wait(0.12)
		while holder.Parent do
			local age = os.clock() - at
			if not blank(age > 2.5) then
				local t = Net and Net.trouble
				local bad = (t ~= nil and t.at >= at and t ~= handled) or forced ~= nil or (age > Kit.LOST_AFTER and age < Kit.LOST_AFTER + 2)
				local l = if bad or age > Kit.SLOW_AFTER then waitingWords(holder, 0) else nil
				if slowed and (bad or not l) then
					pcall(slowed.Destroy, slowed)
					slowed = nil
				end
				if l and bad then
					Kit.failed(l.Parent, l.LayoutOrder, (forced and forced.words) or (t and t.words), press, sayAgain())
					l:Destroy()
				elseif l and not slowed and l.Parent and l.Parent:FindFirstChildWhichIsA("UILayout") then
					slowed = slowLine(l.Parent, l.LayoutOrder, l.ZIndex + 1)
				end
				handled = t
				forced = nil
				show(nil)
				task.wait(if age < 4 then 0.25 elseif age < Kit.LOST_AFTER + 2 and (l or slowed) then 0.3 else 1)
			else
				local t = Net and Net.trouble
				if forced then
					show("failed", forced.words)
				elseif t and t.at >= at and t ~= handled then
					show("failed", t.words)
				elseif age > Kit.LOST_AFTER then
					show("failed")
				elseif age > Kit.SLOW_AFTER then
					show("slow")
				else
					show("loading")
				end
				task.wait(0.15)
			end
		end
		show(nil)
	end)
	return g
end

-- "it didn't load", in a list: the words and the way to ask again
function Kit.failed(parent: Instance, order: number, words: string?, again: (() -> ())?, label: string?): any
	local z = if parent:IsA("GuiObject") then (parent :: any).ZIndex + 1 else 1
	local f = new("Frame", { Name = "Failed", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = z, Parent = parent }, { Kit.list(8, nil, Enum.HorizontalAlignment.Center), Kit.padding(6, 0, 6, 0) })
	Kit.text({ Name = "Words", Text = "This didn't load.", FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 1, ZIndex = z, Parent = f })
	Kit.text({ Name = "Why", Text = words or "The server was busy.", FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 2, ZIndex = z, Parent = f })
	if again then
		Kit.button({ name = "TryAgain", text = label or "Try again", plain = true, style = "primary", size = UDim2.fromOffset(150, 44), textSize = 14, order = 3, zIndex = z + 1, parent = f, onClick = again })
	end
	return f
end

-- A loader that calls back, as an answer to wait for: Kit.answer(function(done) load(id, done) end)
-- (half a minute at most: then it is no answer)
function Kit.answer(start: ((...any) -> ()) -> ()): ...any
	local got: any = nil
	start(function(...)
		got = got or table.pack(...)
	end)
	local by = os.clock() + 30
	while not got and os.clock() < by do
		task.wait()
	end
	if not got then
		return nil
	end
	return table.unpack(got, 1, got.n)
end

-- ASKING FOR WHAT A PAGE SHOWS: the one way for all of them (docs/GUI.md, "Asking").
--		local a = Kit.ask({
--			parent = body, order = 1,          -- where it goes: shapes, a slow line, "it didn't load"
--			shape = "rows",                    -- what is coming looks like: rows, cards, tiles (Kit.SHAPES)
--			key = "rankings/best",             -- (left out: nothing is kept) the last good answer is shown
--			                                   -- at once the next time, and the new one takes its place
--			clear = function() end,            -- (or none) takes away what the page shows now
--			ask = function() return data, why end,   -- may take its time; nil: it didn't come
--			show = function(data, old) end,    -- draws it. old: it is the last one, the new one is on its way
--			closed = function() return false end,    -- (or none) the window has gone: nobody is told anything
--		})
--		a.go()                                 -- ask again (a tab picked again, something changed)
-- At once the shapes of what is coming; six seconds later a line with TRY AGAIN over them; no answer or
-- a "no": what the server said, with TRY AGAIN. An answer that comes after that is still shown.
Kit.kept = {} :: { [string]: any } -- the last good answer of each page
Kit.whose = nil :: any -- () -> string: whose life they are about (client/App). Another life starts with none
local function keptAs(key: string): string
	return (if Kit.whose then tostring(Kit.whose()) else "") .. "/" .. key
end
-- (an answer that came by itself, from the server or with something you did: kept for its page)
function Kit.keep(key: string, data: any)
	Kit.kept[keptAs(key)] = data
end
function Kit.recall(key: string): any
	return Kit.kept[keptAs(key)]
end
-- (an answer of the server: itself when it's a yes; nil and what it said when it isn't)
function Kit.good(res: any): (any, string?)
	if type(res) ~= "table" then
		return nil, nil
	elseif res.ok == false then
		return nil, if type(res.error) == "string" then res.error else nil
	end
	return res, nil
end
function Kit.ask(o: any): any
	local a: any = { shown = false, turn = 0 }
	local key: string? = if o.key then keptAs(o.key) else nil
	local Net: any = nil
	pcall(function()
		Net = require(script.Parent.Parent:WaitForChild("Net") :: any)
	end)
	local parent: any = o.parent
	local z = if parent:IsA("GuiObject") then parent.ZIndex + 1 else 1
	local box: any = nil
	local function drop()
		if box then
			pcall(box.Destroy, box)
			box = nil
		end
	end
	local function over(): boolean
		return parent.Parent == nil or (o.closed ~= nil and o.closed() == true)
	end
	local function show(data: any, old: boolean?)
		drop()
		a.shown = true
		a.data = data
		o.show(data, old == true)
	end
	local function lost(why: string?)
		drop()
		if a.shown then
			-- (what was there stays, with a line over it that says how old it is)
			box = new("Frame", { Name = "Old", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = (o.order or 1) - 1, ZIndex = z, Parent = parent })
			new("TextLabel", { Name = "Words", BackgroundTransparency = 1, Size = UDim2.new(1, -124, 1, 0), Text = "The newest didn't load. This is from before.", FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z, Parent = box })
			Kit.button({ name = "TryAgain", text = "Try again", plain = true, style = "secondary", size = UDim2.fromOffset(116, if Kit.thumb() == 44 then 44 else 36), anchor = Vector2.new(1, 0.5), position = UDim2.new(1, 0, 0.5, 0), textSize = 13, zIndex = z + 1, parent = box, onClick = function()
				a.go()
			end })
			return
		end
		box = Kit.failed(parent, o.order or 1, why, function()
			a.go()
		end)
	end
	function a.go()
		a.turn += 1
		local mine, answered = a.turn, false
		if over() then
			return
		end
		local at = os.clock()
		local kept = if key and not a.shown then Kit.kept[key] else nil
		if kept ~= nil then
			show(kept, true)
		elseif not a.shown then
			if o.clear then
				o.clear()
			end
			drop()
			box = new("Frame", { Name = "Asking", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o.order or 1, ZIndex = z, Parent = parent }, { Kit.list(10) })
			Kit.coming(box, { shape = o.shape, count = o.count, width = Kit.measure(parent, "AbsoluteSize").X, size = UDim2.new(1, 0, 0, o.tall or 420), order = 2, zIndex = z })
		else
			drop()
		end
		task.delay(Kit.SLOW_AFTER, function()
			if not answered and mine == a.turn and not over() and box and box.Name == "Asking" and box.Parent then
				Kit.slow(box, 1, z, function()
					a.go()
				end)
			end
		end)
		task.delay(o.limit or Kit.LOST_AFTER + 3, function()
			if not answered and mine == a.turn and not over() then
				lost(nil)
			end
		end)
		task.spawn(function()
			local ok, data, why = pcall(o.ask)
			answered = true
			if mine ~= a.turn or over() then
				return
			end
			if ok and data ~= nil then
				if key then
					Kit.kept[key] = data
				end
				show(data)
			else
				if not ok then
					warn("[LifeSim] a page's question broke: " .. tostring(data))
				end
				-- (what the server said, or that it said nothing: client/Net keeps the last of it)
				local t = Net and Net.trouble
				lost(if ok and type(why) == "string" then why elseif t and t.at >= at then t.words else nil)
			end
		end)
	end
	-- (the page itself has the newest: an answer that came with something you did)
	function a.set(data: any)
		a.turn += 1
		if key then
			Kit.kept[key] = data
		end
		if not over() then
			show(data)
		end
	end
	if o.go ~= false then
		a.go()
	end
	return a
end

-- a window whose whole page comes from the server: up at once, "Loading...", then show(data) in its
-- place, in the same frame and without a second entrance; nothing came: said (what `ask` gave as its
-- second word), with TRY AGAIN. -> h { frame, window, close, closed: it is over, one way or the other }
function Kit.fetch(o: any, ask: (any) -> any, show: (any) -> ()): any
	local w: any
	local h: any = {}
	local function go()
		w.guard.loading()
		h.words = nil
		h.turn = (h.turn or 0) + 1
		local mine = h.turn
		local ok, data, why = pcall(ask, h)
		if h.closed or mine ~= h.turn or not w.frame.Parent then
			return
		end
		if ok and data ~= nil then
			h.closed = true
			w.swap()
			Kit.still = true
			task.spawn(show, data)
			Kit.still = false
		else
			if not ok then
				warn("[LifeSim] " .. tostring(o.name) .. ": its question broke: " .. tostring(data))
			end
			w.guard.fail(h.words or if ok and type(why) == "string" then why else nil)
		end
	end
	w = Kit.window({ parent = o.parent, name = o.name, title = o.title, page = o.page, size = o.size, max = o.max, sheet = o.sheet, zIndex = o.zIndex, onClose = function()
		h.closed = true
		if o.onClose then
			o.onClose()
		end
	end })
	h.frame = w.frame
	h.window = w
	function h.close()
		h.closed = true
		w.close(true)
	end
	w.guard.retry = function()
		task.spawn(go)
	end
	task.spawn(go)
	return h
end

-- A PILL OF THE TOP BAR (JOURNAL, ALERTS, STORE): a quiet graphite tag; a count in it is bright
function Kit.topPill(o: any): TextButton
	return new("TextButton", {
		Name = o.name,
		AutoButtonColor = true,
		BackgroundColor3 = C.panel,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = o.text or "",
		RichText = true,
		FontFace = F.display,
		TextSize = 13,
		TextColor3 = C.sub,
		LayoutOrder = o.order or 0,
		Visible = o.visible ~= false,
		Parent = o.parent,
	}, { new("UICorner", { CornerRadius = Theme.round(8) }), Kit.stroke(C.strokeHi, 1, Kit.KEYLINE), Kit.padding(0, 12, 0, 12) })
end
function Kit.count(n: number): string
	return string.format('<font color="#%s">%d</font>', C.text:ToHex(), n)
end

-- (a thumb needs 44 px; a mouse does with 40)
function Kit.thumb(): number
	local ok, touch = pcall(function()
		local input = game:GetService("UserInputService")
		return input.TouchEnabled and not input.KeyboardEnabled
	end)
	return if ok and touch then 44 else 40
end
-- a color of UI/Theme for words inside a text: '<font color="' .. Kit.tone.money .. '">'
Kit.tone = setmetatable({}, {
	__index = function(_, name: string)
		return "#" .. ((C :: any)[name] or C.text):ToHex()
	end,
}) :: any
-- a phone: a low button (`height` 20 to 43) takes a press a little above and below itself too, a thumb is
-- wider than it looks. Kit.button does this by itself; a button made by hand asks for it here.
function Kit.reach(btn: any, height: number, pressed: () -> ())
	if height < 20 or height >= 44 or Kit.thumb() < 44 then
		return
	end
	local more = math.min(8, math.ceil((44 - height) / 2))
	-- (two strips, above and below: over the button itself they would take the press from its own light. In
	-- a folder, so a list inside the button doesn't count them as its rows)
	local thumb = Kit.new("Folder", { Name = "Thumb", Parent = btn })
	for _, up in { true, false } do
		local strip = Kit.new("TextButton", { Name = "Reach", Text = "", BackgroundTransparency = 1, AutoButtonColor = false, Selectable = false, AnchorPoint = Vector2.new(0, if up then 1 else 0), Position = UDim2.fromScale(0, if up then 0 else 1), Size = UDim2.new(1, 0, 0, more), ZIndex = 0, Parent = thumb })
		strip.Activated:Connect(pressed)
	end
end
-- the X of every window and sheet: drawn with two bars on a small dark plate (over a window's
-- picture the bare lines were lost among its shelves and lamps), 40 px to press, 44 for a thumb
function Kit.closeButton(parent: Instance, onClick: () -> (), z: number?): TextButton
	-- (THE X ALWAYS CLOSES: one that breaks takes its window down all the same; so does a second press, when
	-- the first one left everything as it was)
	local b: any = nil
	local before = 0
	local function pressed()
		local ok, err = pcall(onClick)
		if not ok then
			warn("[Kit] an X: " .. tostring(err))
			Layers.force(b)
			return
		end
		task.delay(0.5, function()
			if not b.Parent or not b.Parent.Parent then
				return
			end
			if before > 0 and os.clock() - before < 6 then
				before = 0
				Layers.force(b)
			else
				before = os.clock()
			end
		end)
	end
	local side = Kit.thumb()
	local more = (side - 40) / 2
	b = Kit.button({ name = "Close", text = "", style = "ghost", size = UDim2.fromOffset(side, side), position = UDim2.new(1, more - 10, 0, 10 - more), anchor = Vector2.new(1, 0), zIndex = z or 3, sound = "back", onClick = pressed, parent = parent })
	b.BackgroundTransparency = 1
	local st = b:FindFirstChildOfClass("UIStroke")
	if st then
		st.Transparency = 1
	end
	local ground = new("Frame", { Name = "Ground", BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.3, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(32, 32), ZIndex = z or 3, Parent = b }, { Kit.corner(8), Kit.stroke(C.strokeHi, 1, 0.78) })
	local function lit(on: boolean)
		return function()
			Kit.tween(ground, 0.12, { BackgroundColor3 = if on then C.panelHi else C.panelLo, BackgroundTransparency = if on then 0 else 0.3 })
		end
	end
	b.MouseEnter:Connect(lit(true))
	b.MouseLeave:Connect(lit(false))
	b.SelectionGained:Connect(lit(true))
	b.SelectionLost:Connect(lit(false))
	for _, r in { 45, -45 } do
		new("Frame", { Name = "Bar", BackgroundColor3 = C.text, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(16, 2), Rotation = r, ZIndex = (z or 3) + 1, Parent = b }, { Kit.round() })
	end
	return b
end

-- Shakes a GuiObject around its current position.
Kit.effects = true -- the player can turn screen shake off in the menu

function Kit.shake(obj: GuiObject, magnitude: number?, duration: number?)
	-- (UI/Motion) reduced motion and Lite effects don't shake the screen at all
	if not Kit.effects or Motion.level ~= "full" then
		return
	end
	local origin = obj.Position
	local m = magnitude or 6
	local steps = math.max(2, math.floor((duration or 0.24) / 0.03))
	task.spawn(function()
		for s = 1, steps do
			if not obj.Parent then
				return
			end
			local falloff = 1 - (s - 1) / steps
			obj.Position = origin + UDim2.fromOffset(math.random(-m, m) * falloff, math.random(-m, m) * falloff)
			task.wait(0.03)
		end
		if obj.Parent then
			obj.Position = origin
		end
	end)
end

return Kit
