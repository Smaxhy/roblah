--[[
	UI ART: picture pieces (ForgeGUI's, or any PNG) placed on the drawn screens, by name.

		Art.dress(frameOrButton, "panel_prompt", opts?)   -> the ImageLabel, or nil (drawn look kept)
		Art.image("icon_rank", props?, opts?)              -> an ImageLabel keeping its aspect, or nil
		Art.has("panel_prompt")                            -> would dress() place it?

	The pieces are Hunter/UiArt (written by tools/ui/art/uiart.py from tools/ui/art/manifest.json).
	Nothing at all happens unless Config.uiArt is true, and a piece whose id is 0 (not published
	yet) falls back: to its `fallback` piece if that one is published, else dress() and image()
	return nil and the screen keeps the style Kit drew. With no art, or the flag off, every screen
	is exactly what it was.

	dress(), with the flag on and the piece published:
	  - a Frame: the piece goes behind everything the frame holds, over the frame's real edges (a
	    UIPadding doesn't move it), as a nine-slice when it has a slice centre (panels, buttons:
	    the corners keep their size, the middle stretches) or fitted with its aspect ratio (icons).
	    The frame's drawn background, outline, gradient and Kit's decorations (sheen, inner edge,
	    brackets, edge bar) step aside; opts.keep = true keeps them (art over the drawn look).
	  - a TextButton or TextLabel: the same, and its words are drawn by a real TextLabel above the
	    art that follows the button's text, color, size and transparency (Kit's disabled and
	    loading states). The button keeps its Text (MaxVisibleGraphemes = 0 only stops it drawing
	    the words itself), so code and tests that read it still do. A button's art dims when Kit
	    dims the button, and its outline shows only while it's lit (hover, a pad's focus).
	  - an ImageLabel or ImageButton: it shows the piece itself.
	The art is tinted by Theme (the piece's tint, a Theme color name or { r, g, b }, or opts.tint)
	and never carries words: labels stay TextLabels, so translation, the phone layouts and the
	text lint keep working.

	opts: tint (Color3 or a Theme color name), sliceScale, fit (true: keep the aspect even if the
	piece has a slice), keep, transparency, zIndex.

	For tests and offline tools only: Art.force (true/false whatever Config.uiArt says) and
	Art.preview (pieces with a PNG but no id yet draw as "uiart://<name>", which only the offline
	renderer, tools/gui_render, can show). The game never sets either.
]]

local Theme = require(script.Parent.Theme)

local Art = {}

Art.force = nil :: boolean?
Art.preview = false
Art.list = nil :: any -- Hunter/UiArt, read on first use
Art.config = nil :: any -- Config, read on first use

local MAX_HOPS = 8
-- Kit's drawn decorations (Folders it adds to a panel): hidden under art
local DRAWN = { SheenLayer = true, InnerLayer = true, BracketsLayer = true, EdgeLayer = true }
-- what the words' TextLabel copies from a button
local TEXT = {
	"Text", "RichText", "FontFace", "TextSize", "TextColor3", "TextTransparency", "TextScaled", "TextWrapped",
	"TextXAlignment", "TextYAlignment", "TextTruncate", "LineHeight", "TextStrokeColor3", "TextStrokeTransparency",
}

-- ── the list and the flag ───────────────────────────────────────────────────
local function load()
	if Art.config ~= nil and Art.list ~= nil then
		return
	end
	local ok, ls = pcall(function()
		return game:GetService("ReplicatedStorage"):FindFirstChild("LifeSim")
	end)
	if not ok or not ls then
		return -- not there yet: off for now, asked again next time
	end
	if Art.config == nil then
		local okC, c = pcall(function()
			return require(ls:FindFirstChild("Config"))
		end)
		Art.config = if okC and type(c) == "table" then c else {}
	end
	if Art.list == nil then
		local okL, l = pcall(function()
			return require(ls:FindFirstChild("Hunter"):FindFirstChild("UiArt"))
		end)
		Art.list = if okL and type(l) == "table" then l else { pieces = {} }
	end
end

function Art.enabled(): boolean
	if Art.force ~= nil then
		return Art.force == true
	end
	load()
	return type(Art.config) == "table" and Art.config.uiArt == true
end

-- forget what was read (tests)
function Art.reset()
	Art.force = nil
	Art.preview = false
	Art.list = nil
	Art.config = nil
end

-- a piece the game can draw: a size, and a slice centre (if any) inside it
function Art.valid(p: any): boolean
	if type(p) ~= "table" or type(p.id) ~= "number" or type(p.size) ~= "table" then
		return false
	end
	local w, h = p.size[1], p.size[2]
	if type(w) ~= "number" or type(h) ~= "number" or w <= 0 or h <= 0 then
		return false
	end
	local s = p.slice
	if s ~= nil then
		if type(s) ~= "table" or #s ~= 4 then
			return false
		end
		for i = 1, 4 do
			if type(s[i]) ~= "number" then
				return false
			end
		end
		if not (0 <= s[1] and s[1] < s[3] and s[3] <= w and 0 <= s[2] and s[2] < s[4] and s[4] <= h) then
			return false
		end
	end
	return true
end

-- the piece to draw for `name` (following fallbacks), its name and its Image; nil: draw the old way
function Art.piece(name: string): (any, string?, string?)
	if type(name) ~= "string" or not Art.enabled() then
		return nil
	end
	local pieces = type(Art.list) == "table" and type(Art.list.pieces) == "table" and Art.list.pieces or {}
	local at: any, hops = name, 0
	while type(at) == "string" and hops < MAX_HOPS do
		local p = pieces[at]
		if type(p) ~= "table" then
			return nil
		end
		if Art.valid(p) then
			if p.id > 0 then
				return p, at, string.format("rbxassetid://%d", p.id)
			elseif Art.preview and type(p.file) == "string" then
				return p, at, "uiart://" .. at
			end
		end
		at = p.fallback
		hops += 1
	end
	return nil
end

function Art.has(name: string): boolean
	return (Art.piece(name)) ~= nil
end

-- ── drawing ─────────────────────────────────────────────────────────────────
local function tintOf(t: any): Color3?
	if typeof(t) == "Color3" then
		return t
	elseif type(t) == "string" then
		local c = Theme.colors[t]
		return if typeof(c) == "Color3" then c else nil
	elseif type(t) == "table" and type(t[1]) == "number" and type(t[2]) == "number" and type(t[3]) == "number" then
		return Color3.fromRGB(t[1], t[2], t[3])
	end
	return nil
end
Art.tintOf = tintOf

local function show(img: any, p: any, image: string, opts: any)
	img.Image = image
	img.ImageColor3 = tintOf(opts.tint) or tintOf(p.tint) or Color3.new(1, 1, 1)
	img.ImageTransparency = opts.transparency or 0
	if p.slice and opts.fit ~= true then
		img.ScaleType = Enum.ScaleType.Slice
		img.SliceCenter = Rect.new(p.slice[1], p.slice[2], p.slice[3], p.slice[4])
		img.SliceScale = opts.sliceScale or p.sliceScale or 1
	else
		img.ScaleType = Enum.ScaleType.Fit
	end
end

-- a property listener that's harmless where there are no signals (Lune's own instances)
local function onChange(inst: Instance, prop: string, fn: () -> ())
	pcall(function()
		inst:GetPropertyChangedSignal(prop):Connect(fn)
	end)
end

-- keep `holder` over the host's real edges, padding or not (a UIPadding moves what's in a Folder)
local function cover(host: GuiObject, holder: GuiObject)
	local function place()
		local pad = host:FindFirstChildOfClass("UIPadding")
		local l = if pad then pad.PaddingLeft.Offset else 0
		local r = if pad then pad.PaddingRight.Offset else 0
		local t = if pad then pad.PaddingTop.Offset else 0
		local b = if pad then pad.PaddingBottom.Offset else 0
		holder.Position = UDim2.fromOffset(-l, -t)
		holder.Size = UDim2.new(1, l + r, 1, t + b)
	end
	place()
	pcall(function()
		host.ChildAdded:Connect(function(child)
			if child:IsA("UIPadding") then
				place()
			end
		end)
		host.ChildRemoved:Connect(function(child)
			if child:IsA("UIPadding") then
				task.defer(function()
					pcall(place)
				end)
			end
		end)
	end)
	-- (a padding is often added on the line after the frame is made)
	task.defer(function()
		pcall(place)
	end)
end

-- the lowest ZIndex among what the host draws over itself (its children, and theirs in Folders)
local function lowestZ(host: Instance): number?
	local low = nil
	local function look(list: { Instance })
		for _, c in list do
			if c:IsA("GuiObject") then
				low = if low then math.min(low, c.ZIndex) else c.ZIndex
			elseif c:IsA("Folder") then
				look(c:GetChildren())
			end
		end
	end
	look(host:GetChildren())
	return low
end

function Art.dress(host: GuiObject?, name: string, opts: any?): ImageLabel?
	local p, _, image = Art.piece(name)
	if not p or typeof(host) ~= "Instance" then
		return nil
	end
	local o = opts or {}
	local h = host :: any
	if h:IsA("ImageLabel") or h:IsA("ImageButton") then
		show(h, p, image :: string, o)
		return h
	end
	if h:IsA("TextBox") or not h:IsA("GuiObject") then
		return nil -- (typed text would end up under the art)
	end
	local isButton = h:IsA("GuiButton")
	local hasText = h:IsA("TextButton") or h:IsA("TextLabel")
	local low = lowestZ(h)
	local z = o.zIndex or math.max(0, math.min(h.ZIndex, low or h.ZIndex) - 1)

	-- the art, in a Folder (a list layout on the host leaves it be), under what the host holds
	local layer = Instance.new("Folder")
	layer.Name = "ArtLayer"
	local img = Instance.new("ImageLabel")
	img.Name = "Art"
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.ZIndex = z
	show(img, p, image :: string, o)
	img.Parent = layer

	-- the words: a real TextLabel over the art, following the host's text
	if hasText then
		local words = Instance.new("TextLabel")
		words.Name = "ArtText"
		words.BackgroundTransparency = 1
		words.BorderSizePixel = 0
		words.Size = UDim2.fromScale(1, 1)
		words.ZIndex = math.max(z + 1, h.ZIndex)
		for _, k in TEXT do
			pcall(function()
				(words :: any)[k] = h[k]
			end)
			onChange(h, k, function()
				pcall(function()
					(words :: any)[k] = h[k]
				end)
			end)
		end
		words.MaxVisibleGraphemes = h.MaxVisibleGraphemes
		words.Parent = layer
		h.MaxVisibleGraphemes = 0
	end
	layer.Parent = h
	cover(h, img)

	if not o.keep then
		-- the drawn background goes; its transparency (Kit's disabled dim, a fade) moves to the art
		local base = o.transparency or 0
		local function background()
			local t = h.BackgroundTransparency
			if t < 0.999 then
				img.ImageTransparency = math.clamp(math.max(base, t), 0, 1)
				h.BackgroundTransparency = 1
			end
		end
		background()
		onChange(h, "BackgroundTransparency", background)
		-- (a button with a cut plate says it's off by its attribute, not by going see-through)
		h:GetAttributeChangedSignal("Off"):Connect(function()
			img.ImageTransparency = if h:GetAttribute("Off") then math.max(base, 0.5) else base
		end)
		for _, c in h:GetChildren() do
			if c:IsA("UIStroke") and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then
				if isButton then
					-- the outline only while Kit lights it (hover, focus): the focus ring
					local stroke = c
					local rest = stroke.Transparency
					local function ring()
						stroke.Enabled = stroke.Transparency < math.max(0.1, rest - 0.02)
					end
					ring()
					onChange(stroke, "Transparency", ring)
				else
					c.Enabled = false
				end
			elseif c:IsA("UIGradient") then
				c.Enabled = false
			elseif c:IsA("Folder") and DRAWN[c.Name] then
				for _, g in c:GetChildren() do
					if g:IsA("GuiObject") then
						g.Visible = false
					end
				end
			end
		end
	end
	return img
end

-- a standalone picture (an icon, a badge): sized by props.Size (default its own pixels), kept at
-- its aspect ratio, or nil when there's no art (the caller draws its usual thing)
function Art.image(name: string, props: any?, opts: any?): ImageLabel?
	local p, at, image = Art.piece(name)
	if not p then
		return nil
	end
	local o = opts or {}
	local img = Instance.new("ImageLabel")
	img.Name = "Art_" .. (at :: string)
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.Size = UDim2.fromOffset(p.size[1], p.size[2])
	show(img, p, image :: string, o)
	if not p.slice or o.fit == true then
		local ratio = Instance.new("UIAspectRatioConstraint")
		ratio.AspectRatio = if type(p.aspect) == "number" and p.aspect > 0 then p.aspect else p.size[1] / p.size[2]
		ratio.Parent = img
	end
	local parent = nil
	for k, v in props or {} do
		if k == "Parent" then
			parent = v
		else
			(img :: any)[k] = v
		end
	end
	if parent then
		img.Parent = parent
	end
	return img
end

return Art
