--[[
	ONE PERSON (BitLeveling, v0.19): everything you know about someone in your life, and what
	you can do with them. Opened from the PARTY screen (UI/PartySheet) or a person in PEOPLE.

		NpcProfile.open(gui, call, {
			relId = 12,                    who
			profile = <partyProfile view>, (optional: what the server already sent)
			onResponse = function(res),    the app applies a life response (log, life, a fight)
			onChanged = function(res),     the party screen refreshes
			toast = function(text, color),
		})
		NpcProfile.close()

	Left: them, as an R6 Hunter (Hunter/R6Rig, dressed by Hunter/Looks in their class's outfit
	for their rank, or what their work says), their rank badge in its colour, class, how much
	they've trained, what they do. Right: what they said last, their personality, your bond (and
	loyalty, in your party), their story as far as they've told it (the next line needs a closer
	bond), what they like and can't stand (as far as you've learned), your history together, and
	everything you can do with them, with the odds.

	NpcProfile.kit is the look both party screens share: the navy panels, the mana glow, the rank
	colours (E grey, D green, C blue, B violet, A orange, S red and gold), badges, bars,
	buttons and the portraits.
]]

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(script.Parent:WaitForChild("Theme"))
local Layers = require(script.Parent:WaitForChild("Layers")) :: any -- (one window at a time)
local Format = require(script.Parent:WaitForChild("Format"))
local FigureReady = require(script.Parent.Parent:WaitForChild("FigureReady"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local F = Theme.fonts
local Shared = require(script.Parent:WaitForChild("Kit")) -- (the game's one kit: frames, shades)

local NpcProfile = {}

-- ── the kit ──────────────────────────────────────────────────────────────────
local Kit: any = {}
NpcProfile.kit = Kit

-- (docs/GUI.md) this kit's names for the game's own colours: read from the theme when they are
-- used, so a class's accent reaches the party, the profile and the skill tree too
local NAMES = { scrim = "shade", bg = "panelLo", mana = "accent", manaHi = "accentHi", manaLo = "accentLo", warn = "money", gold = "money", ink = "onAccent" }
local C: any = setmetatable({}, {
	__index = function(_, k)
		return (Theme.colors :: any)[NAMES[k] or k] or Theme.colors.ink
	end,
})
Kit.C = C

-- rank colours: 0 is nobody with a rank
local RANK_COLOR = { [0] = Theme.tint.faint, table.unpack(Theme.rankColors) }
local LETTERS = { "E", "D", "C", "B", "A", "S" }
Kit.LETTERS = LETTERS
function Kit.rankColor(rank: number?): Color3
	return RANK_COLOR[math.clamp(math.floor(rank or 0), 0, 6)]
end
local CONDITION = {
	fine = { text = "FINE", color = Theme.tint.green },
	hurt = { text = "HURT", color = Theme.tint.gold },
	down = { text = "DOWN", color = Theme.tint.red },
}
Kit.CONDITION = CONDITION

function Kit.make(className: string, props: any, parent: Instance?): any
	local inst = Instance.new(className)
	for k, v in props do
		(inst :: any)[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end
local make = Kit.make

function Kit.corner(parent: Instance, r: number?): any
	return make("UICorner", { CornerRadius = Theme.round(r or 5) }, parent)
end
function Kit.stroke(parent: Instance, color: Color3, thickness: number?, transparency: number?): any
	-- (a keyline: thin, and quiet unless a screen turns it up for what is picked)
	return make("UIStroke", { Color = color, Thickness = math.min(thickness or 1, 1.4), Transparency = math.max(transparency or 0, 0.55), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
end
-- (a UIGradient multiplies the background colour, so the background goes white and the
-- gradient carries the colours; keypoints, not ColorSequence.new(a, b), so every runtime agrees)
function Kit.gradient(parent: Instance, top: Color3, bottom: Color3, rotation: number?): any
	if parent:IsA("GuiObject") then
		(parent :: any).BackgroundColor3 = Color3.new(1, 1, 1)
	end
	return make("UIGradient", {
		Rotation = rotation or 90,
		Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, top), ColorSequenceKeypoint.new(1, bottom) }),
	}, parent)
end
function Kit.padding(parent: Instance, t: number, r: number?, b: number?, l: number?): any
	return make("UIPadding", { PaddingTop = UDim.new(0, t), PaddingRight = UDim.new(0, r or t), PaddingBottom = UDim.new(0, b or t), PaddingLeft = UDim.new(0, l or r or t) }, parent)
end
function Kit.list(parent: Instance, gap: number, horizontal: boolean?, align: any?): any
	return make("UIListLayout", {
		Padding = UDim.new(0, gap),
		FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = align or Enum.HorizontalAlignment.Left,
		VerticalAlignment = if horizontal then Enum.VerticalAlignment.Center else Enum.VerticalAlignment.Top,
	}, parent)
end
function Kit.label(parent: Instance, props: any): any
	local p = {
		BackgroundTransparency = 1,
		TextColor3 = C.text,
		FontFace = F.uiMedium,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Size = UDim2.new(1, 0, 0, 18),
	}
	for k, v in props do
		p[k] = v
	end
	return make("TextLabel", p, parent)
end
-- a section heading: small caps in mana blue, with a thin glow line
function Kit.heading(parent: Instance, text: string, order: number, right: string?): any
	local h = make("Frame", { Name = "Heading", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = order }, parent)
	Kit.label(h, { Text = string.upper(text), FontFace = F.display, TextSize = 12, TextColor3 = C.sub, Size = UDim2.new(1, 0, 0, 18) })
	if right then
		Kit.label(h, { Text = right, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(1, 0, 0, 18) })
	end
	return h
end
-- the rank badge: the letter in its colour (S in red with a gold rim); not shown without a rank: the words
-- beside it say "no rank"
function Kit.rankBadge(parent: Instance, rank: number?, size: number, props: any?): any
	local r = math.clamp(math.floor(rank or 0), 0, 6)
	local col = Kit.rankColor(r)
	local b = make("Frame", { Name = "RankBadge", Size = UDim2.fromOffset(size, size), BackgroundColor3 = col:Lerp(C.shade, 0.62), ZIndex = 4 }, parent)
	b.Visible = r > 0
	for k, v in props or {} do
		(b :: any)[k] = v
	end
	Kit.corner(b, math.floor(size * 0.24))
	Kit.stroke(b, if r == 6 then C.gold else col, if r >= 5 then 2 else 1.5, 0)
	Kit.gradient(b, col:Lerp(C.shade, 0.45), col:Lerp(C.shade, 0.8))
	Kit.label(b, {
		Name = "Letter",
		Text = if r > 0 then LETTERS[r] else "-",
		FontFace = F.display,
		TextSize = math.floor(size * 0.62),
		TextColor3 = if r == 6 then C.gold else col:Lerp(Color3.new(1, 1, 1), 0.25),
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 5,
	})
	return b
end
-- a labelled bar (LOYALTY 62 ▮▮▮▮▯), 0..max
function Kit.bar(parent: Instance, label: string, value: number, max: number, color: Color3, order: number?): any
	local row = make("Frame", { Name = "Bar_" .. label, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = order or 0 }, parent)
	Kit.label(row, { Text = string.upper(label), FontFace = F.display, TextSize = 12, TextColor3 = C.sub, Size = UDim2.new(0, 62, 1, 0) })
	local track = make("Frame", { Name = "Track", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 64, 0.5, 0), Size = UDim2.new(1, -96, 0, 6) }, row)
	Kit.corner(track, 3)
	local share = math.clamp((value or 0) / math.max(1, max), 0, 1)
	local fill = make("Frame", { Name = "Fill", BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.new(share, 0, 1, 0) }, track)
	Kit.corner(fill, 3)
	Kit.label(row, { Text = tostring(math.floor((value or 0) + 0.5)), FontFace = F.mono, TextSize = 12, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 30, 1, 0) })
	return row
end
-- a button: navy with a coloured rim; the main one of a window (primary) is the game's own blue one
-- (UI/Kit): filled with a class's gold or green its white words couldn't be read
function Kit.button(parent: Instance, text: string, color: Color3, onClick: () -> (), opts: any?): any
	opts = opts or {}
	local enabled = opts.enabled ~= false
	if opts.primary == true and enabled then
		local main = Shared.button({ name = opts.name or ("Button_" .. string.gsub(text, "%W", "")), text = text, plain = true, style = "primary", size = opts.size or UDim2.fromOffset(96, 30), position = opts.position, anchor = opts.anchor, order = opts.order or 0, textSize = opts.textSize or 13, zIndex = opts.zIndex or opts.z or 3, onClick = onClick, parent = parent })
		main:SetAttribute("Enabled", true)
		return main
	end
	local b = make("TextButton", {
		Name = opts.name or ("Button_" .. string.gsub(text, "%W", "")),
		Size = opts.size or UDim2.fromOffset(96, 30),
		Position = opts.position or UDim2.new(),
		AnchorPoint = opts.anchor or Vector2.new(),
		LayoutOrder = opts.order or 0,
		BackgroundColor3 = if enabled then C.panelHi:Lerp(C.strokeHi, 0.2) else C.panelLo,
		AutoButtonColor = false,
		Text = text,
		TextColor3 = if enabled then (if color == C.bad then color else C.text) else C.faint,
		FontFace = F.display,
		TextSize = opts.textSize or 13,
		ZIndex = opts.zIndex or 3,
	}, parent)
	Kit.corner(b, 8)
	-- (a face and a keyline of its own: on a row's plate the words stood alone, and nothing said "press")
	local rest = b.BackgroundColor3
	Kit.stroke(b, C.strokeHi, 1, 0.72)
	if enabled then
		Motion.attach(b, { press = 0.95 })
		Shared.lit(b, { rest = rest, clear = 0 })
	end
	b:SetAttribute("Enabled", enabled)
	b.Activated:Connect(function()
		if enabled then
			onClick()
		end
	end)
	return b
end
-- the window's way out: the same plain cross every window has (UI/Kit), in its top corner
function Kit.close(header: Instance, onClick: () -> (), z: number): any
	local System = require(script.Parent:WaitForChild("Kit")) :: any
	local b = System.closeButton(header, onClick, z)
	b.Position = UDim2.new(1, 6, 0, -4)
	return b
end
function Kit.chip(parent: Instance, text: string, color: Color3, order: number?): any
	local c = make("TextLabel", {
		Name = "Chip",
		BackgroundColor3 = C.panelHi:Lerp(color, 0.14),
		Size = UDim2.new(0, 0, 0, 22),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = text,
		TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.3),
		FontFace = F.displayMed,
		TextSize = 12,
		LayoutOrder = order or 0,
	}, parent)
	Kit.corner(c, 5)
	Kit.padding(c, 0, 10, 0, 10)
	return c
end

-- the Hunter modules (Hunter/R6Rig, Hunter/Looks), found once
local hunterMods: any = nil
function Kit.hunter(): (any, any)
	if hunterMods == nil then
		hunterMods = false
		pcall(function()
			local Shared = ReplicatedStorage:WaitForChild("LifeSim")
			local H = Shared:WaitForChild("Hunter")
			hunterMods = { R6Rig = require(H:WaitForChild("R6Rig")), Looks = require(H:WaitForChild("Looks")) }
		end)
	end
	if not hunterMods then
		return nil, nil
	end
	return hunterMods.R6Rig, hunterMods.Looks
end

-- how someone looks (Engine/Party.lookOf: { preset, overrides, seed, rank, class, civilian,
-- person, home, traits }): Hunter/Looks.forPerson, from who they are (the same person on the
-- profile, the party sheet and an invitation's answer, in every life); their clothes from their
-- preset (a Hunter with none wears their class's outfit for their rank)
function Kit.lookFor(desc: any): any
	local _R6Rig, Looks = Kit.hunter()
	if not Looks or type(desc) ~= "table" then
		return nil
	end
	if Looks.forPerson then
		local look = Looks.forPerson(desc.person or ("seed:" .. tostring(desc.seed or 1)), desc.preset, desc)
		return look
	end
	local s = math.max(1, math.floor(tonumber(desc.seed) or 1)) % 2147483647
	local function rand(a: number, b: number): number
		s = (s * 48271) % 2147483647
		return a + (s % math.max(1, b - a + 1))
	end
	local base = Looks.random(rand, if desc.civilian then { civilian = true } else { class = desc.class or "fighter" })
	local preset = desc.preset
	if preset == nil and not desc.civilian then
		preset = Looks.classPreset(desc.class or "fighter", desc.rank or 1)
	end
	local look = if preset then Looks.applyPreset(base, preset) else base
	for k, v in desc.overrides or {} do
		look[k] = v
	end
	return Looks.clean(look)
end

-- a portrait: their R6 rig in a ViewportFrame, lit, on a panel tinted by their rank. opts:
-- size, position, order, full (the whole body; else head and shoulders), zIndex
function Kit.portrait(parent: Instance, desc: any, opts: any?): any
	opts = opts or {}
	local rank = (desc and desc.rank) or 0
	local tint = Kit.rankColor(rank)
	local vp = make("ViewportFrame", {
		Name = "Portrait",
		Size = opts.size or UDim2.fromOffset(120, 120),
		Position = opts.position or UDim2.new(),
		AnchorPoint = opts.anchor or Vector2.new(),
		LayoutOrder = opts.order or 0,
		BackgroundColor3 = Color3.new(1, 1, 1),
		Ambient = Theme.tint.blue,
		LightColor = Theme.tint.text,
		LightDirection = Vector3.new(-0.4, -0.6, 1),
		ZIndex = opts.zIndex or 2,
	}, parent)
	Kit.gradient(vp, tint:Lerp(C.panel, 0.55), C.panelLo)
	if opts.corner ~= false then
		Kit.corner(vp, opts.cornerRadius or 6)
	end
	-- (looking straight down the axis at a rig that faces the camera)
	local cam = make("Camera", {
		FieldOfView = if opts.full then 30 else 32,
		CFrame = if opts.full then CFrame.new(0, 2.85, -13.5) * CFrame.Angles(0, math.pi, 0) else CFrame.new(0, 4.3, -7.4) * CFrame.Angles(0, math.pi, 0),
	}, vp)
	vp.CurrentCamera = cam
	local R6Rig = Kit.hunter()
	local look = Kit.lookFor(desc)
	if R6Rig and look then
		local ok, m = pcall(R6Rig.build, look, {
			name = "NPC",
			npc = true,
			civilian = desc.civilian == true,
			rank = if rank > 0 then rank else nil,
			weapon = if opts.full then nil else false,
		})
		if ok and m then
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
				end
			end
			FigureReady.present(vp, m) -- (never half dressed: a plain body stands there until it's whole)
		end
	end
	return vp
end

-- a little entrance: grows from a little smaller, the way a card lands
function Kit.pop(frame: GuiObject, from: number?)
	local scale = frame:FindFirstChildOfClass("UIScale") or make("UIScale", { Scale = from or 0.8 }, frame)
	scale.Scale = from or 0.8
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end
-- a glow that flares and fades (a stroke)
function Kit.flare(stroke: UIStroke, color: Color3)
	stroke.Color = color
	stroke.Thickness = 6
	stroke.Transparency = 0
	TweenService:Create(stroke, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Thickness = 2, Transparency = 0.25 }):Play()
end

-- the odds as a colour: good odds green, a coin flip gold, long odds red
function Kit.oddsColor(p: number): Color3
	if p >= 0.6 then
		return C.good
	elseif p >= 0.35 then
		return C.gold
	end
	return C.bad
end
-- a colour as RichText hex (RRGGBB)
function Kit.hex(c: Color3): string
	return string.format("%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
function Kit.pct(p: number?): string
	return tostring(math.floor((p or 0) * 100 + 0.5)) .. "%"
end
-- a factor of the odds as words: "+12%  Your bond: 62"
function Kit.factorText(f: any): string
	local d = math.floor((f.delta or 0) * 100 + (if (f.delta or 0) >= 0 then 0.5 else -0.5))
	-- ("Your bond: 84 (+27%)": the reason first, then what it does to the odds)
	return string.format("%s (%s%d%%)", f.text or "", if d >= 0 then "+" else "", d)
end

-- a narrow screen (a phone held upright): these screens stack what they'd otherwise put side by side
function Kit.narrow(gui: Instance): boolean
	local w = 1280
	pcall(function()
		local cam = workspace.CurrentCamera
		if cam and cam.ViewportSize.X > 1 then
			w = cam.ViewportSize.X
		end
	end)
	pcall(function()
		if gui:IsA("GuiBase2d") and (gui :: any).AbsoluteSize.X > 1 then
			w = (gui :: any).AbsoluteSize.X
		end
	end)
	return w < 700
end

-- a modal frame over a scrim, centred, navy with a mana rim. Returns the frame and the scrim.
function Kit.modal(gui: Instance, name: string, maxW: number, maxH: number, z: number, onClose: (() -> ())?): (any, any)
	local scrim = make("Frame", { Name = name, BackgroundColor3 = C.scrim, BackgroundTransparency = Shared.back(), Size = UDim2.fromScale(1, 1), ZIndex = z, Active = true }, gui)
	-- (a button takes every press beside the window: the thumb buttons and the street are under it)
	make("TextButton", { Name = "Scrim", Text = "", AutoButtonColor = false, Selectable = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z }, scrim)
	-- (it starts under Roblox's own buttons and the corner's, at every size: a centred one ran
	-- under them; on a phone it sits on the bottom edge)
	local narrow = Kit.narrow(gui)
	local frame = make("Frame", {
		Name = "Window",
		AnchorPoint = if narrow then Vector2.new(0.5, 1) else Vector2.new(0.5, 0.5),
		Position = if narrow then UDim2.new(0.5, 0, 1, -44) else Shared.MIDDLE,
		Size = if narrow then UDim2.new(1, -12, 1, -102) else UDim2.fromScale(0.94, 0.88),
		BackgroundColor3 = C.panel,
		ZIndex = z + 1,
	}, scrim)
	make("UISizeConstraint", { MaxSize = Vector2.new(maxW, maxH) }, frame)
	Kit.corner(frame, 12)
	Shared.pane(frame)
	Layers.open(scrim, { close = onClose })
	return frame, scrim
end

-- ── the profile ─────────────────────────────────────────────────────────────
local current: any = nil

function NpcProfile.close()
	if current then
		current:Destroy()
		current = nil
	end
end

function NpcProfile.isOpen(): boolean
	return current ~= nil
end

local function interactionMeta(it: any, currency: string): (string, Color3)
	local bits = {}
	local color = C.mana
	if it.party and it.party.odds and it.id == "bl_ask" then
		table.insert(bits, Kit.pct(it.party.odds) .. " they say yes")
		color = Kit.oddsColor(it.party.odds)
	elseif it.clash then
		local p = it.clash.bestOdds or it.clash.odds or 0
		table.insert(bits, Kit.pct(p) .. " odds")
		color = Kit.oddsColor(p)
	end
	if it.cost and it.cost > 0 then
		table.insert(bits, Format.money(it.cost, { meta = { currency = currency } }))
	end
	if not it.enabled and it.reason then
		table.insert(bits, it.reason)
		color = C.faint
	end
	return table.concat(bits, "  ·  "), color
end

function NpcProfile.open(gui: Instance, call: (string, any?) -> any, opts: any)
	NpcProfile.close()
	opts = opts or {}
	local currency = opts.currency or "million won"
	local frame, scrim = Kit.modal(gui, "NpcProfile", Shared.FRAME.page.X, Shared.FRAME.page.Y, 40, NpcProfile.close)
	current = scrim
	local root = scrim
	local Z = 42

	local profile: any = opts.profile
	local render: () -> ()
	local function apply(res: any)
		if not res then
			return
		end
		if opts.onResponse then
			opts.onResponse(res)
		end
		if res.profile then
			profile = res.profile
			if opts.relId then
				Shared.keep("person/" .. tostring(opts.relId), profile)
			end
		end
		if opts.onChanged then
			opts.onChanged(res)
		end
		if res.result and opts.onResult then
			opts.onResult(res.result)
		end
		if current == root and profile then
			render()
		end
	end
	local function act(it: any)
		local payload = { relId = profile.relId, id = it.id, profile = true }
		if it.clash and it.clash.best then
			-- a fight: the best way you have of fighting them (the odds shown are that way's)
			payload.approach = it.clash.best
		end
		if it.id == "bl_gift" and opts.pickGift then
			opts.pickGift(profile, function(giftId: string?)
				if giftId then
					payload.gift = giftId
					apply(call("partyDo", payload))
				end
			end)
			return
		end
		apply(call("partyDo", payload))
	end

	-- header
	-- (a narrow screen: their picture and class in a strip across the top, what you know under it)
	local narrow = Kit.narrow(gui)
	local M = if narrow then 12 else 20
	Shared.headScene(frame, "NpcProfile", 72, Z - 1)
	local header = make("Frame", { Name = "Header", BackgroundTransparency = 1, Position = UDim2.fromOffset(M, if narrow then 10 else 14), Size = UDim2.new(1, -M * 2, 0, 52), ZIndex = Z }, frame)
	local nameLabel = Kit.label(header, { Name = "Name", FontFace = F.title, TextSize = 22, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, if narrow then -94 else -110, 0, 32), ZIndex = Z })
	local kindLabel = Kit.label(header, { Name = "Kind", FontFace = F.uiMedium, TextSize = if narrow then 12 else 13, TextColor3 = C.sub, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, if narrow then 0 else -110, 0, 18), ZIndex = Z })
	Kit.close(header, NpcProfile.close, Z)

	-- left: them
	local left = make("Frame", { Name = "Left", BackgroundTransparency = 1, Position = UDim2.fromOffset(M, if narrow then 82 else 86), Size = if narrow then UDim2.new(1, -M * 2, 0, 128) else UDim2.new(0, 270, 1, -106), ZIndex = Z }, frame)
	-- right: what you know
	local body = make("ScrollingFrame", {
		Name = "Body",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = if narrow then UDim2.fromOffset(M, 220) else UDim2.fromOffset(310, 86),
		Size = if narrow then UDim2.new(1, -M * 2, 1, -230) else UDim2.new(1, -330, 1, -106),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = C.strokeHi,
		ZIndex = Z,
	}, frame)
	Kit.list(body, 10)
	Kit.padding(body, 0, 10, 12, 0)
	Shared.foot(body)

	local function clear(f: Instance)
		for _, c in f:GetChildren() do
			if not (c:IsA("UIListLayout") or c:IsA("UIPadding")) then
				c:Destroy()
			end
		end
	end

	render = function()
		clear(left)
		clear(body)
		local p = profile
		local rank = p.rank or 0
		local rcol = Kit.rankColor(rank)
		nameLabel.Text = p.name or "?"
		kindLabel.Text = string.format("%s  ·  age %s%s", p.kindName or "", tostring(p.age or "?"), if p.metAt then "  ·  you met at " .. tostring(p.metAt) else "")

		-- ── left ──
		local card = make("Frame", { Name = "Figure", BackgroundColor3 = C.panelLo, Size = if narrow then UDim2.new(0, 104, 1, 0) else UDim2.new(1, 0, 0, 330), ZIndex = Z }, left)
		Kit.corner(card, 8)
		local cardRim = Kit.stroke(card, rcol, if rank >= 5 then 2 else 1.5, 0.15)
		Kit.portrait(card, p.look, { full = not narrow, size = UDim2.fromScale(1, 1), zIndex = Z + 1, cornerRadius = 8 })
		Kit.rankBadge(card, rank, if narrow then 30 else 46, { Position = if narrow then UDim2.fromOffset(6, 6) else UDim2.fromOffset(10, 10), ZIndex = Z + 3 })
		local info = make("Frame", { Name = "Info", BackgroundTransparency = 1, Position = if narrow then UDim2.fromOffset(116, 2) else UDim2.fromOffset(0, 340), Size = if narrow then UDim2.new(1, -116, 1, -2) else UDim2.new(1, 0, 1, -340), ZIndex = Z }, left)
		Kit.list(info, 4)
		if p.inParty then
			local cond = CONDITION[p.condition or "fine"] or CONDITION.fine
			if narrow then
				-- (no room on the little picture: said beside it)
				Kit.label(info, { Name = "InParty", RichText = true, Text = string.format("IN YOUR PARTY · <font color=\"#%s\">%s</font>", Kit.hex(cond.color), cond.text), FontFace = F.display, TextSize = 12, TextColor3 = C.mana, LayoutOrder = 0, ZIndex = Z })
			else
				local chip = Kit.chip(card, cond.text, cond.color)
				chip.AnchorPoint = Vector2.new(1, 0)
				chip.Position = UDim2.new(1, -10, 0, 12)
				chip.ZIndex = Z + 3
				local banner = Kit.label(card, { Name = "InParty", Text = "IN YOUR PARTY", FontFace = F.display, TextSize = 14, TextColor3 = C.ink, TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 0, BackgroundColor3 = C.mana, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(140, 24), ZIndex = Z + 3 })
				Kit.corner(banner, 12)
			end
		end
		if p.canon then
			Kit.flare(cardRim, C.gold)
		end
		Kit.label(info, { Name = "Class", Text = if rank > 0 then string.format("%s-rank %s", LETTERS[rank], p.className or "Hunter") else "No rank: never awakened", FontFace = F.display, TextSize = if narrow then 17 else 17, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = if rank == 6 then C.gold else rcol:Lerp(Color3.new(1, 1, 1), 0.2), LayoutOrder = 1, ZIndex = Z })
		-- (builds) their archetype and build (Hunter/Builds)
		if rank > 0 and type(p.archetype) == "table" then
			local a = p.archetype
			Kit.label(info, { Name = "Archetype", Text = string.upper(a.name or "") .. (if a.perk then "  ·  " .. a.perk else ""), FontFace = F.display, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = C.manaHi, LayoutOrder = 1, ZIndex = Z })
			if not narrow and a.build and a.build ~= "" then
				Kit.label(info, { Name = "Build", Text = a.build .. (if a.party then ". Beside you: " .. a.party .. "." else ""), TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 1, ZIndex = Z })
			end
		end
		if rank > 0 then
			Kit.label(info, { Name = "Power", Text = string.format("Trained up %d of 5", p.power or 0), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = Z })
		end
		local what = p.work or p.role or (p.bonds and p.bonds.does)
		if what then
			Kit.label(info, { Name = "Work", Text = Format.story(what), TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 3, ZIndex = Z })
		end
		if p.guild then
			Kit.label(info, { Name = "Guild", Text = p.guild, FontFace = F.uiBold, TextSize = 13, TextColor3 = C.manaHi, LayoutOrder = 4, ZIndex = Z })
		end

		-- ── right ──
		local order = 0
		local function nextOrder(): number
			order += 1
			return order
		end
		if p.quote then
			Kit.label(body, { Name = "Quote", Text = "\u{201C}" .. p.quote .. "\u{201D}", TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.serifItalic, TextSize = 17, TextColor3 = C.text, LayoutOrder = nextOrder(), ZIndex = Z })
		end
		-- THE BOND, in five steps: what each gives, before you have it (Games/BitLeveling/Bonds)
		if p.bonds then
			local bn = p.bonds
			Kit.heading(body, "What this bond gives you", nextOrder(), if bn.need then string.format("%d more to %s", bn.need, bn.rows[bn.step + 1].word) else "All of it")
			local ladder = make("Frame", { Name = "Bonds", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = Z }, body)
			Kit.list(ladder, 4)
			for i, r in bn.rows do
				local lit = r.on or r.had
				local row = make("Frame", { Name = "Step_" .. r.word, BackgroundColor3 = if r.on then C.panelHi else C.panelLo, BackgroundTransparency = if r.on then 0 else 0.35, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = i, ZIndex = Z }, ladder)
				Kit.corner(row, 6)
				if r.on then
					Kit.stroke(row, C.mana, 1.5, 0.1)
				end
				local dot = make("Frame", { Name = "Dot", BackgroundColor3 = if lit then C.good else C.panel, AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(10, 12), Size = UDim2.fromOffset(10, 10), ZIndex = Z + 1 }, row)
				Kit.corner(dot, 5)
				Kit.stroke(dot, if lit then C.good else C.stroke, 1, 0.1)
				Kit.label(row, { Name = "Word", Text = r.word, FontFace = F.uiBold, TextSize = 13, TextColor3 = if r.on then C.manaHi elseif lit then C.text else C.sub, Position = UDim2.fromOffset(28, 8), Size = UDim2.fromOffset(72, 18), ZIndex = Z + 1 })
				local words = make("Frame", { Name = "Gives", BackgroundTransparency = 1, Position = UDim2.fromOffset(102, 0), Size = UDim2.new(1, -112, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = Z + 1 }, row)
				Kit.padding(words, 8, 0, 8, 0)
				Kit.list(words, 2)
				for n, t in r.gives do
					Kit.label(words, { Text = t, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, FontFace = if r.on then F.uiMedium else F.ui, TextSize = 13, TextColor3 = if lit then C.text else C.sub, LayoutOrder = n, ZIndex = Z + 1 })
				end
			end
		end
		-- personality
		local traits = make("Frame", { Name = "Traits", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = nextOrder(), ZIndex = Z }, body)
		Kit.list(traits, 6, true)
		for i, t in p.traits or {} do
			Kit.chip(traits, t.name, C.mana, i).ZIndex = Z
		end
		for _, t in p.traits or {} do
			Kit.label(body, { Name = "TraitDesc", Text = t.name .. ": " .. (t.desc or ""), TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = nextOrder(), ZIndex = Z })
		end
		-- the bond (and loyalty), or the odds they'd join
		local bars = make("Frame", { Name = "Bars", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = Z }, body)
		Kit.list(bars, 6)
		if not p.bonds then
			Kit.bar(bars, "Bond", p.bond or 0, 100, C.good, 1)
		end
		if p.inParty and p.loyalty then
			Kit.bar(bars, "Loyalty", p.loyalty, 100, C.mana, 2)
		elseif p.odds then
			local odds = make("Frame", { Name = "Odds", BackgroundColor3 = C.panelHi, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3 }, bars)
			Kit.corner(odds, 6)
			Kit.stroke(odds, C.stroke, 1, 0.2)
			Kit.padding(odds, 8, 10)
			Kit.list(odds, 2)
			Kit.label(odds, { Name = "Chance", RichText = true, Text = string.format("%s: <font color=\"#%s\"><b>%s</b></font>", if narrow then "CHANCE THEY'D JOIN" else "CHANCE THEY'D JOIN YOUR PARTY", Kit.hex(Kit.oddsColor(p.odds)), Kit.pct(p.odds)), FontFace = F.display, TextSize = 14, LayoutOrder = 0 })
			for i, f in p.factors or {} do
				if i <= 6 then
					Kit.label(odds, { Text = Kit.factorText(f), TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.ui, TextSize = 12, TextColor3 = if (f.delta or 0) >= 0 then C.good else C.bad, LayoutOrder = i })
				end
			end
			if p.why then
				Kit.label(odds, { Text = p.why, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.uiBold, TextSize = 12, TextColor3 = C.warn, LayoutOrder = 20 })
			end
		end
		-- their story, as far as they've told it
		local told = #(p.backstory or {})
		-- (nothing to tell, now or later: no empty heading)
		if told + (p.backstoryHidden or 0) > 0 then
			Kit.heading(body, "Their story", nextOrder(), string.format("%d of %d told", told, told + (p.backstoryHidden or 0)))
		end
		for i, line in p.backstory or {} do
			local row = make("Frame", { Name = "Story", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = Z }, body)
			Kit.label(row, { Text = tostring(i), FontFace = F.display, TextSize = 17, TextColor3 = C.mana, Size = UDim2.fromOffset(22, 20) })
			Kit.label(row, { Text = line, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.serif, TextSize = 14, Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -24, 0, 18) })
		end
		local hidden = p.backstoryHidden or 0
		if hidden > 0 then
			-- what's still untold: the next thing needs a bond (or just asking, if you're close enough)
			local ready = p.nextNeed ~= nil and (p.bond or 0) >= p.nextNeed
			local text = if ready
				then string.format("They're ready to tell you more. Ask about their past. (%d more untold)", hidden)
				elseif p.nextNeed then string.format("Locked: they'll tell you more at a bond of %d. (%d more untold)", p.nextNeed, hidden)
				else string.format("%d more untold", hidden)
			local locked = Kit.label(body, {
				Name = "Locked",
				Text = text,
				FontFace = F.uiMedium,
				TextSize = 12,
				TextColor3 = if ready then C.manaHi else C.faint,
				BackgroundTransparency = 0.1,
				BackgroundColor3 = if ready then C.manaLo else C.panelLo,
				Size = UDim2.new(1, 0, 0, if narrow then 44 else 28),
				TextWrapped = narrow,
				LayoutOrder = nextOrder(),
				ZIndex = Z,
			})
			Kit.corner(locked, 4)
			Kit.padding(locked, 0, 10, 0, 10)
			if ready then
				Kit.stroke(locked, C.mana, 1, 0.4)
			end
		end
		-- likes and dislikes
		Kit.heading(body, "What you've learned about them", nextOrder())
		local function listLine(title: string, list: { string }?, hidden: number?, color: Color3)
			local known = if list and #list > 0 then table.concat(list, ", ") else "nothing yet"
			local more = if (hidden or 0) > 0 then string.format(" (%d more to learn)", hidden or 0) else ""
			Kit.label(body, { RichText = true, Text = string.format("<font color=\"#%s\"><b>%s</b></font>: %s%s", Kit.hex(color), title, known, more), TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.ui, TextSize = 13, LayoutOrder = nextOrder(), ZIndex = Z })
		end
		listLine("LOVES", p.likes, p.likesHidden, C.good)
		listLine("CAN'T STAND", p.dislikes, p.dislikesHidden, C.bad)
		-- your history together
		local hist = p.history or {}
		if #hist > 0 then
			Kit.heading(body, "Your history together", nextOrder())
		end
		for i = #hist, math.max(1, #hist - 9), -1 do
			local h = hist[i]
			Kit.label(body, { RichText = true, Text = string.format("<font color=\"#%s\">AGE %s</font>  ·  %s", Kit.hex(C.mana), tostring(h.age), h.text or ""), TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.ui, TextSize = 13, TextColor3 = C.text, LayoutOrder = nextOrder(), ZIndex = Z })
		end
		-- things to do
		Kit.heading(body, "Do something together", nextOrder())
		for _, it in p.interactions or {} do
			local row = make("Frame", { Name = "Do_" .. it.id, BackgroundColor3 = C.panelHi, BackgroundTransparency = if it.enabled then 0 else 0.4, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = Z }, body)
			Kit.corner(row, 6)
			Kit.stroke(row, if it.enabled then C.stroke else C.panelLo, 1, 0.1)
			-- the words (listed), and the button beside them (placed, not listed)
			local words = make("Frame", { Name = "Words", BackgroundTransparency = 1, Size = UDim2.new(1, -124, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = Z }, row)
			Kit.padding(words, 8, 0, 8, 10)
			Kit.list(words, 2)
			Kit.label(words, { Text = it.name, FontFace = F.uiBold, TextSize = 14, TextColor3 = if it.enabled then C.text else C.faint, LayoutOrder = 1 })
			local meta, mcol = interactionMeta(it, currency)
			if meta ~= "" then
				Kit.label(words, { Text = meta, FontFace = F.uiBold, TextSize = 12, TextColor3 = mcol, LayoutOrder = 2 })
			end
			Kit.label(words, { Text = it.desc or "", TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 3 })
			local holder = make("Frame", { Name = "Button", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(100, 32), ZIndex = Z + 1 }, row)
			Kit.button(holder, if it.id == "bl_ask" then "ASK" elseif it.id == "bl_dismiss" then "PART WAYS" else "GO", if it.id == "bl_dismiss" then C.bad else C.mana, function()
				act(it)
			end, { name = "Go_" .. it.id, size = UDim2.fromScale(1, 1), enabled = it.enabled, primary = it.id == "bl_ask", zIndex = Z + 1 })
		end
	end

	-- (what you knew of them last time is there at once, the newest takes its place: UI/Kit.ask)
	local key = "person/" .. tostring(opts.relId)
	local asking = Shared.ask({
		parent = body, order = 1, key = if opts.relId then key else nil, shape = "page", go = false,
		ask = function()
			local res, why = Shared.good(call("partyProfile", { relId = opts.relId }))
			return res and res.profile, why
		end,
		show = function(data)
			profile = data
			render()
		end,
		closed = function()
			return current ~= root
		end,
	})
	if profile then
		render()
	else
		-- (where they stand: one soft block, the size of their picture)
		Shared.new("Frame", { Name = "Coming", BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.45, BorderSizePixel = 0, Size = if narrow then UDim2.new(0, 104, 1, 0) else UDim2.new(1, 0, 0, 330), ZIndex = Z, Parent = left }, { Shared.corner(8) })
		asking.go()
	end
	Kit.pop(frame, 0.92)
	return {
		frame = frame,
		root = root,
		set = function(p: any)
			profile = p
			render()
		end,
		close = NpcProfile.close,
	}
end

return NpcProfile
