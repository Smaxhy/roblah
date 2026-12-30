--[[
	FIGHT VIEW (BitLeveling): a boss fight or a duel that isn't walked, fought a turn at a time,
	by hand (Engine/Battle's turns mode, Engine/Pvp's duels in turns; the rules are
	Engine/FightTurns'). The same screen for both:

	  the foe       across the top: its Gate badge, name, Health (a boss's phases marked on it)
	  the stage     the foe and your side on the 3D stage (UI/Arena; a figure on Lite)
	  INCOMING      what the boss does next and what to do about it (a duel: what you can see of
	                your opponent: their MP, their potions, whether they're guarding)
	  the log       the last few things that happened, and one line under the stage for this turn
	  your party    you (Health, MP) and the allies who came in with you
	  your moves    ATTACK, SKILL (your class skills, each with its MP cost and a short line),
	                GUARD, POTION, ORDERS (with a party), PULL OUT (GIVE UP in a duel). Keys 1-9
	                on a keyboard; a pad moves between them; every one a big tap target.

	THE QUICK MOMENTS (never a lock: with nothing pressed, the normal result plays):
	  timing bar    an attack or a skill: tap while the marker is in the bright zone for a stronger
	                hit, dead centre for a critical (Space, a click, a tap, a pad's A)
	  brace ring    a heavy blow aimed at you: tap as the ring closes to cut what it does
	  boss moments  an end boss's phase change: WEAK POINT (tap the glowing spot), WEAPONS LOCKED
	                (tap fast or hold), RUNE SEAL (repeat the order), POWER CRYSTALS (break them)
	  finishing     a boss brought down: three quick rings, then the finishing blow (the stage's
	                camera pushes in, a flash; gentler with Reduced motion). It's for show: the
	                fight is already won.
	The screen only measures the taps and sends what it measured (a number from 0 to 1, or a
	game's hits, taps, order or crystals); the server clamps them and rolls everything.

		local fv = FightView.open(ctx, layer, handlers, "battle" | "duel")
		  handlers = { onTurn = fn(choice), onGame = fn(result), onGo = fn(), onClose = fn() }
		  choice = { action, skill?, order?, timing = { hit, guard } }
		fv:set(view)     -- Battle.view or Pvp.view, as the server sends it
		fv:unlock()      -- the server said no (its toast says why): choose again
		fv:done(done)    -- the end: a battle's battleDone, a duel's final view
		fv:close()
	The moments on their own (tools/ui/states uses them for its pictures):
		fv:timing(bar, title, fn(t))  fv:brace(title, fn(t))  fv:playGame(spec, fn(result))
		fv:finisher(fn(grade))
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local HunterUi = require(script.Parent.HunterUi)
local Vfx = require(script.Parent.Vfx)
local Motion = require(script.Parent.Motion)
local Keys = require(script.Parent.Keys)
local Emblem = require(script.Parent.Emblem)
local Arena = require(script.Parent.Arena)
local Stage = require(script.Parent.Stage)
local AvatarView = require(script.Parent.AvatarView)
local FightTurns = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Engine"):WaitForChild("FightTurns"))

local CreatureView = nil
do
	local ok, mod = pcall(function()
		return require(script.Parent:FindFirstChild("CreatureView"))
	end)
	if ok then
		CreatureView = mod
	end
end
local GuiService = nil
pcall(function()
	GuiService = game:GetService("GuiService")
end)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local MANA = Theme.tint.mana
local Z = 80
local SEP = "  ·  "
local TONE = { good = C.good, danger = C.crimsonHi, muted = C.faint, voice = C.accentHi }
-- (the moves are plain graphite, as in the walked fight's menu; only the way out is red)
local ACTION_COLOR = { flee = C.crimsonHi, yield = C.crimsonHi }
local ACTION_ICON = { attack = "misc.fight", skill = "misc.star", guard = "act.shield", potion = "act.heal", order = "tab.crew", flee = "misc.cross", yield = "misc.cross" }
local GAME_COLOR = { weakpoint = C.money, struggle = C.crimsonHi, runes = MANA, crystals = C.strange }
local RUNE_COLORS = { Theme.tint.red, Theme.tint.gold, Theme.tint.green, Theme.tint.blue, Theme.tint.violet }
local HOLD_RATE = 4.4 -- (WEAPONS LOCKED: holding pushes this many times a second, for hands that can't tap fast)

local FightView = {}
FightView.__index = FightView

-- one frame's step on whatever clock the game runs on (a virtual one in tests). Every frame the
-- screen draws (RenderStepped), so a marker or a ring moves smoothly and a tap is judged where
-- it's shown (it was every other frame at best, task.wait(1/30): the timing bar jumped)
local RunService: any = nil
pcall(function()
	RunService = game:GetService("RunService")
end)
local function step(): number
	local dt = nil
	if RunService then
		local ok, d = pcall(function()
			return RunService.RenderStepped:Wait()
		end)
		dt = if ok then d else nil
	end
	if type(dt) ~= "number" or dt <= 0 then
		dt = task.wait()
	end
	if type(dt) ~= "number" or dt <= 0 then
		return 1 / 60
	end
	return math.min(dt, 0.1)
end

local function share(hp: any, max: any): number
	local h, m = tonumber(hp) or 0, tonumber(max) or 0
	if m <= 0 then
		return 0
	end
	return math.clamp(h / m, 0, 1)
end

local function hpColor(s: number): Color3
	if s > 0.5 then
		return C.good
	elseif s > 0.25 then
		return C.money
	end
	return C.crimsonHi
end

local function clear(frame: Instance?)
	if not frame then
		return
	end
	for _, c in frame:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

local function reduced(): boolean
	local ok, yes = pcall(Motion.reduced)
	return ok and yes == true
end

-- still on the screen (a moment's frame goes when the screen does: its loop stops)
local function alive(inst: Instance?): boolean
	if not inst then
		return false
	end
	local ok, parent = pcall(function()
		return inst.Parent
	end)
	return ok and parent ~= nil
end

-- a word or two in small capitals: "YOU", "24 POWER"; a filled one ("AT YOU") has a quiet ground
local function pill(parent: Instance, text: string, color: Color3, order: number, z: number, filled: boolean?): TextLabel
	return new("TextLabel", {
		Name = "Pill",
		BackgroundColor3 = color:Lerp(C.panel, 0.8),
		BackgroundTransparency = if filled then 0 else 1,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(0, 18),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = string.upper(text),
		FontFace = F.displayMed,
		TextSize = 12,
		TextColor3 = color:Lerp(WHITE, 0.15),
		LayoutOrder = order,
		ZIndex = z,
		Parent = parent,
	}, {
		Kit.corner(5),
		new("UIPadding", { PaddingLeft = UDim.new(0, if filled then 6 else 0), PaddingRight = UDim.new(0, if filled then 6 else 4) }),
	})
end

local function row(parent: Instance, name: string, z: number, props: any): Frame
	local f = new("Frame", { Name = name, BackgroundTransparency = 1, ZIndex = z, Parent = parent })
	for k, v in props do
		(f :: any)[k] = v
	end
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = f })
	return f
end

-- a single line that shrinks to fit rather than run over (never under 11)
local function fitLine(props: any, max: number): TextLabel
	local t = new("TextLabel", { BackgroundTransparency = 1, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left })
	for k, v in props do
		(t :: any)[k] = v
	end
	new("UITextSizeConstraint", { MaxTextSize = max, MinTextSize = 12, Parent = t })
	return t
end

-- a boss's Gate: its rank from its foe ("gate_c") or its title ("Boss of a C-rank Gate")
local function bossGate(boss: any): (number?, string?)
	local title = tostring(boss.title or "")
	local enemyId = type(boss.enemy) == "table" and (boss.enemy.id or boss.enemy.key) or nil
	local letter = string.match(title, "(%a)%-rank") or (type(enemyId) == "string" and string.match(enemyId, "^gate_(%a)$")) or nil
	local rank = letter and Theme.rankIndex(string.upper(letter)) or nil
	local kind = if string.find(string.lower(title), "red gate", 1, true) then "red" else nil
	return rank, kind
end

-- ── BUILDING IT ─────────────────────────────────────────────────────────────
local function build(self, root: Frame)
	local wide = self.wide
	local pad = if wide then 24 else 12
	local topInset = 46
	local headerH = if wide then 78 else 74
	local actionsH = if wide then 72 else 140
	local partyH = if wide then 54 else 50
	local resultH = 24
	local midTop = topInset + 6 + headerH + (if wide then 16 else 10)
	local partyBottom = pad + actionsH + 8
	local resultBottom = partyBottom + partyH + 6
	local midBottom = resultBottom + resultH + 8
	self.L = { pad = pad, topInset = topInset, headerH = headerH, actionsH = actionsH, partyH = partyH, resultH = resultH, midTop = midTop, midBottom = midBottom, partyBottom = partyBottom, resultBottom = resultBottom }

	-- ── the foe, across the top ──
	local header = new("Frame", {
		Name = "Top",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, topInset + 6),
		Size = if wide then UDim2.new(0.5, 0, 0, headerH) else UDim2.new(1, -pad * 2, 0, headerH),
		ZIndex = Z + 1,
		Parent = root,
	}, { new("UISizeConstraint", { MaxSize = Vector2.new(720, headerH) }) })
	self.header = header
	local badge = if wide then 44 else 40
	local nameX = badge + 12
	local rightW = if wide then 170 else 0
	self.gateSlot = new("Frame", { Name = "GateSlot", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 2), Size = UDim2.fromOffset(badge, badge), ZIndex = Z + 2, Parent = header })
	self.kicker = Kit.caps({ Name = "Kicker", Text = "", FontFace = F.display, TextSize = 12, TextColor3 = C.sub, Position = UDim2.fromOffset(nameX, 0), Size = UDim2.new(1, -nameX - rightW, 0, 14), ZIndex = Z + 2, Parent = header })
	self.foeName = fitLine({ Name = "FoeName", Text = "", FontFace = F.title, TextColor3 = C.text, Position = UDim2.fromOffset(nameX, 13), Size = UDim2.new(1, -nameX - (if wide then rightW else 112), 0, 24), ZIndex = Z + 2, Parent = header }, if wide then 22 else 20)
	self.foeTitle = Kit.caps({ Name = "FoeTitle", Text = "", FontFace = F.display, TextSize = 12, TextColor3 = C.sub, Position = UDim2.fromOffset(nameX, 36), Size = UDim2.new(1, -nameX - (if wide then rightW else 0), 0, 14), ZIndex = Z + 2, Parent = header })
	self.hpText = new("TextLabel", { Name = "HpText", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 15), Size = UDim2.fromOffset(if wide then 160 else 108, 20), FontFace = F.title, TextSize = if wide then 17 else 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Right, Text = "", ZIndex = Z + 3, Parent = header })
	-- (the same slim bar as the walked fight's: what was just lost stays pale behind it, then drains)
	local barY, barH = 55, 9
	local hpHolder = new("Frame", { Name = "Hp", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, barY), Size = UDim2.new(1, 0, 0, barH), ZIndex = Z + 2, Parent = header })
	local hpBack = new("Frame", { Name = "Track", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = Z + 2, Parent = hpHolder }, { Kit.round() })
	local hpGhost = new("Frame", { Name = "Ghost", BackgroundColor3 = Theme.tint.text, BackgroundTransparency = 0.3, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = Z + 3, Parent = hpBack }, { Kit.round() })
	local hpFill = new("Frame", { Name = "Fill", BackgroundColor3 = C.crimson, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = Z + 4, Parent = hpBack }, { Kit.round() })
	self.hpFill, self.hpGhost, self.hpHolder, self.barH = hpFill, hpGhost, hpHolder, barH
	-- (a duel: their MP, a thin line under their Health)
	self.foeMp = HunterUi.bar(header, { name = "FoeMp", color = MANA, value = 1, height = 4, position = UDim2.fromOffset(0, barY + barH + 4), size = UDim2.new(1, 0, 0, 4), zIndex = Z + 2 })
	self.foeMp.frame.Visible = false
	self.marks = {}

	-- ── the middle: the stage, what's coming, the log ──
	local mid = new("Frame", { Name = "Middle", BackgroundTransparency = 1, Position = UDim2.fromOffset(pad, midTop), Size = UDim2.new(1, -pad * 2, 1, -midTop - midBottom), ZIndex = Z + 1, Parent = root })
	self.mid = mid
	local figureBox = new("Frame", { Name = "Figure", BackgroundTransparency = 1, ZIndex = Z + 1, Parent = mid })
	local incoming = new("Frame", { Name = "Incoming", BackgroundColor3 = C.panel, BackgroundTransparency = 0.06, BorderSizePixel = 0, ZIndex = Z + 2, Parent = mid }, {
		Kit.corner(10),
	})
	self.inEdge = Kit.stroke(C.crimsonHi, 1, 0.6)
	self.inEdge.Parent = incoming
	-- (words are read on a ground of their own: over the stage's lights they swam)
	local logBox = new("Frame", { Name = "Log", BackgroundColor3 = C.panel, BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = Z + 2, Parent = mid }, { Kit.corner(10) })
	local teleH = if wide then 148 else 108
	if wide then
		figureBox.Size = UDim2.new(0.66, 0, 1, 0)
		incoming.Position = UDim2.new(0.68, 0, 0, 0)
		incoming.Size = UDim2.new(0.32, 0, 0, teleH)
		logBox.Position = UDim2.new(0.68, 0, 0, teleH + 10)
		logBox.Size = UDim2.new(0.32, 0, 1, -teleH - 10)
	else
		-- (a phone: the stage takes the whole width, and the last few words stand at its foot. It was
		-- half a stage beside a column of small print)
		local room = Kit.sizeOf(root).Y - midTop - midBottom - teleH - 8
		self.logRows = if room < 230 then 1 else 3
		local logH = if self.logRows == 1 then 40 else 78
		incoming.Size = UDim2.new(1, 0, 0, teleH)
		figureBox.Position = UDim2.fromOffset(0, teleH + 8)
		figureBox.Size = UDim2.new(1, 0, 1, -teleH - 8 - logH - 4)
		logBox.AnchorPoint = Vector2.new(0, 1)
		logBox.Position = UDim2.fromScale(0, 1)
		logBox.Size = UDim2.new(1, 0, 0, logH)
	end
	self.figureBox, self.incoming, self.logBox = figureBox, incoming, logBox

	-- INCOMING: the kicker and its word, the move, what it is, what to do, at whom
	self.inKicker = row(incoming, "IncomingHead", Z + 3, { Position = UDim2.fromOffset(14, if wide then 12 else 9), Size = UDim2.new(1, -28, 0, 18) })
	self.inName = fitLine({ Name = "IncomingName", Text = "", FontFace = F.title, TextColor3 = C.text, Position = UDim2.fromOffset(14, if wide then 36 else 31), Size = UDim2.new(1, -28, 0, if wide then 26 else 20), ZIndex = Z + 3, Parent = incoming }, if wide then 22 else 18)
	self.inText = new("TextLabel", { Name = "IncomingText", BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 62), Size = UDim2.new(1, -28, 0, 18), FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Text = "", Visible = wide, ZIndex = Z + 3, Parent = incoming })
	self.inTip = new("TextLabel", { Name = "IncomingTip", BackgroundTransparency = 1, Position = UDim2.fromOffset(14, if wide then 82 else 53), Size = UDim2.new(1, -28, 0, if wide then 34 else 30), FontFace = F.uiMedium, TextSize = if wide then 13 else 12, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Text = "", ZIndex = Z + 3, Parent = incoming })
	self.inTags = row(incoming, "IncomingTags", Z + 3, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, if wide then -12 else -8), Size = UDim2.new(1, -28, 0, 18) })

	-- the log: what happened, newest at the bottom
	local logTitle = Kit.caps({ Name = "LogTitle", Text = "What happened", FontFace = F.display, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 14), TextSize = 12, TextColor3 = C.sub, ZIndex = Z + 3, Parent = logBox })
	logTitle.Visible = wide
	self.logLines = new("ScrollingFrame", {
		Name = "Lines",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = if wide then UDim2.fromOffset(12, 26) else UDim2.fromOffset(10, 5),
		Size = if wide then UDim2.new(1, -24, 1, -30) else UDim2.new(1, -20, 1, -10),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 2,
		ZIndex = Z + 3,
		Parent = logBox,
	}, { new("UIListLayout", { Padding = UDim.new(0, if wide then 5 else 2), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = if wide then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Bottom }) })

	-- this turn, in one line
	self.result = fitLine({ Name = "ResultLine", Text = "", FontFace = F.uiBold, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -resultBottom), Size = UDim2.new(1, -pad * 2, 0, resultH), ZIndex = Z + 3, Parent = root }, if wide then 16 else 14)

	-- ── your party ──
	local party = new("ScrollingFrame", {
		Name = "Party",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, pad, 1, -partyBottom),
		Size = UDim2.new(1, -pad * 2, 0, partyH),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 0,
		ZIndex = Z + 1,
		Parent = root,
	}, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, if wide then 10 else 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }) })
	self.party = party

	-- ── your moves ──
	local actions = new("Frame", {
		Name = "Actions",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, pad, 1, -pad),
		Size = UDim2.new(1, -pad * 2, 0, actionsH),
		ZIndex = Z + 1,
		Parent = root,
	})
	self.actions = actions
	-- (the buttons sit in an inner frame with no padding, so the grid's cells add up to its width
	-- however a padding would be counted)
	local moves = new("Frame", { Name = "Moves", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 1, Parent = actions })
	self.moves = moves
	self.gridLayout = new("UIGridLayout", { CellSize = UDim2.new(1 / 6, -6, 1, 0), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = moves })
	self.waiting = new("TextLabel", { Name = "Waiting", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -(pad + actionsH / 2)), Size = UDim2.new(1, -pad * 4, 0, 22), FontFace = F.uiMedium, TextSize = 14, TextColor3 = C.sub, Text = "", Visible = false, ZIndex = Z + 4, Parent = root })

	-- it comes in: the top drops, the bottom rises
	if not reduced() then
		header.Position = UDim2.new(0.5, 0, 0, topInset - 24)
		Kit.tween(header, 0.35, { Position = UDim2.new(0.5, 0, 0, topInset + 6) }, Enum.EasingStyle.Quint)
		actions.Position = UDim2.new(0, pad, 1, -pad + 40)
		Kit.tween(actions, 0.4, { Position = UDim2.new(0, pad, 1, -pad) }, Enum.EasingStyle.Quint)
	end
end

function FightView.open(ctx, layer: Instance, handlers: any, kind: string?)
	local self = setmetatable({}, FightView)
	self.ctx = ctx
	self.handlers = handlers or {}
	self.kind = if kind == "duel" then "duel" else "battle"
	self.order = "free"
	self.panel = "actions"
	self.played = {}
	self.keyFns = {}
	local root = new("Frame", {
		Name = "FightView",
		BackgroundColor3 = Color3.new(1, 1, 1), -- (a gradient multiplies: navy on navy was plain black)
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = Z,
		Active = true,
		Parent = layer,
	})
	root:SetAttribute("Kind", self.kind)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, C.panel),
		ColorSequenceKeypoint.new(0.45, C.panelLo),
		ColorSequenceKeypoint.new(1, C.shade),
	}), Parent = root })
	self.root = root
	self.wide = layer:IsA("GuiBase2d") and (layer :: any).AbsoluteSize.X >= 700 or false
	self.keys = Keys.shown()
	build(self, root)
	-- keys: 1-9 take the buttons that are up; Space (a pad's A or R2) is the tap in a moment
	local function isTap(input): boolean
		local k = input.KeyCode
		return k == Enum.KeyCode.Space or k == Enum.KeyCode.ButtonA or k == Enum.KeyCode.ButtonR2 or k == Enum.KeyCode.ButtonR1
	end
	local okB = pcall(function()
		self.keyConn = UserInputService.InputBegan:Connect(function(input, processed)
			if not self.root then
				return
			end
			if self.tapFn and isTap(input) and not processed then
				self.tapFn()
				return
			end
			if not Keys.free(processed) then
				return
			end
			local n = Keys.digit(input)
			if n and self.keyFns[n] then
				self.keyFns[n]()
			end
		end)
		self.keyEnd = UserInputService.InputEnded:Connect(function(input)
			if self.releaseFn and isTap(input) then
				self.releaseFn()
			end
		end)
	end)
	local _ = okB
	return self
end

-- ── THE FOE AND THE STAGE ───────────────────────────────────────────────────
function FightView:arenaRect()
	local fb = self.figureBox
	local size = self.root.AbsoluteSize
	if size.X > 0 and size.Y > 0 and fb.AbsoluteSize.X > 0 then
		local p = fb.AbsolutePosition - self.root.AbsolutePosition
		return { p.X / size.X, p.Y / size.Y, (p.X + fb.AbsoluteSize.X) / size.X, (p.Y + fb.AbsoluteSize.Y) / size.Y }
	end
	return if self.wide then { 0.02, 0.2, 0.66, 0.7 } else { 0, 0.3, 1, 0.62 }
end

-- the stage: your side on the left, the foe on the right (nil on Lite: the figure box stays)
function FightView:ensureArena(left, right, set: string, seed: any)
	if self.arena then
		self.arena:sync(left, {})
		return
	end
	if self.arenaTried or not self.root then
		return
	end
	self.arenaTried = true
	local ok, arena = pcall(Arena.open, self.ctx, self.root, { set = set, time = "night", mood = "boss", seed = seed, left = left, right = right, rect = self:arenaRect() })
	if not ok or not arena then
		return
	end
	self.arena = arena
	self.root.BackgroundTransparency = 1
	self.figureBox.Visible = false
	new("Frame", { Name = "ScrimTop", BackgroundColor3 = C.shade, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, self.L.midTop + 40), ZIndex = Z, Parent = self.root }, {
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.7, 0.45), NumberSequenceKeypoint.new(1, 1) }) }),
	})
	new("Frame", { Name = "ScrimBottom", BackgroundColor3 = C.shade, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, self.L.midBottom + 50), ZIndex = Z, Parent = self.root }, {
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.3), NumberSequenceKeypoint.new(1, 0.04) }) }),
	})
end

-- the figure box (no 3D stage): the Gate behind it, not a black screen
function FightView:setPlace(scene: string, seed: any)
	if self.arena or self.placeOf == scene or not self.root then
		return
	end
	self.placeOf = scene
	task.spawn(function()
		pcall(function()
			local client = script.Parent.Parent
			local Graphics = require(client:WaitForChild("Graphics") :: any)
			if not Graphics.pictures() then
				return
			end
			local place = new("Frame", { Name = "Place", BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.fromScale(1, 1), ZIndex = Z, Parent = self.root })
			require(client:WaitForChild("SceneArt") :: any).draw(place, scene, #tostring(seed), { empty = true, still = true })
			new("Frame", { Name = "Dark", BackgroundColor3 = C.shade, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = Z, Parent = place }, {
				new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.3, 0.42), NumberSequenceKeypoint.new(0.6, 0.42), NumberSequenceKeypoint.new(1, 0.1) }) }),
			})
		end)
	end)
end

-- the figure in it: a creature, or a person
function FightView:setFigure(key: string, enemy: any, appearance: any)
	if self.figureKey == key then
		return
	end
	self.figureKey = key
	clear(self.figureBox)
	if enemy and enemy.kind == "creature" and CreatureView then
		pcall(function()
			local v = CreatureView.new(self.ctx, { size = UDim2.fromScale(1, 1), framing = "full", zIndex = Z + 2, background = false })
			v.frame.Parent = self.figureBox
			v:set(enemy)
		end)
	elseif appearance or (enemy and enemy.look) then
		pcall(function()
			local v = AvatarView.new(self.ctx, { size = UDim2.fromScale(1, 1), framing = "full", zIndex = Z + 2, background = C.panel })
			v.frame.BackgroundTransparency = 1
			v.frame.Parent = self.figureBox
			v:set(appearance or { look = enemy.look, age = 30, form = "human" })
		end)
	end
end

function FightView:at(key: string?, fallback: Vector2): Vector2
	local p = self.arena and key and self.arena:screenPos(key, 0.85)
	if p then
		return p
	end
	local fb, root = self.figureBox, self.root
	if root and fb.AbsoluteSize.X > 0 and root.AbsoluteSize.X > 0 then
		local c = fb.AbsolutePosition + fb.AbsoluteSize / 2 - root.AbsolutePosition
		return Vector2.new(c.X / root.AbsoluteSize.X, c.Y / root.AbsoluteSize.Y)
	end
	return fallback
end

-- the top: the foe's name and Health; a boss's phases marked on its bar
function FightView:setTop(name: string, title: string, hp: number, maxHp: number, marks: { number }?)
	self.foeName.Text = name
	self.foeTitle.Text = string.upper(title)
	local s = share(hp, maxHp)
	if self.lastFoeHp and hp < self.lastFoeHp then
		self.hpFill.Size = UDim2.fromScale(s, 1)
		Kit.tween(self.hpGhost, 0.6, { Size = UDim2.fromScale(s, 1) })
	else
		self.hpFill.Size = UDim2.fromScale(s, 1)
		self.hpGhost.Size = UDim2.fromScale(s, 1)
	end
	self.lastFoeHp = hp
	self.hpText.Text = tostring(math.floor(hp)) .. " / " .. tostring(math.floor(maxHp))
	for _, m in self.marks do
		m:Destroy()
	end
	self.marks = {}
	for _, at in marks or {} do
		local color = if s <= at then C.crimsonHi else WHITE
		table.insert(self.marks, new("Frame", { Name = "PhaseMark", BackgroundColor3 = color, BackgroundTransparency = 0.2, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(at, 0, 0, -2), Size = UDim2.fromOffset(2, self.barH + 4), ZIndex = Z + 5, Parent = self.hpHolder }))
	end
end

-- ── THE MIDDLE ──────────────────────────────────────────────────────────────
function FightView:setIncoming(word: string, name: string, text: string?, tip: string, tags: { any }, heavy: boolean?)
	clear(self.inKicker)
	pill(self.inKicker, if self.kind == "duel" then "Their move" else "Incoming", C.sub, 1, Z + 4)
	if word ~= "" then
		pill(self.inKicker, word, if heavy then C.crimsonHi else C.money, 2, Z + 4)
	end
	self.inName.Text = name
	self.inText.Text = text or ""
	self.inText.Visible = self.wide and (text or "") ~= ""
	self.inTip.Text = tip
	clear(self.inTags)
	for i, t in tags do
		pill(self.inTags, t[1], t[2], i, Z + 4, t[3])
	end
	self.inEdge.Transparency = if heavy then 0.1 else 0.65
	self.inEdge.Thickness = if heavy then 1.6 else 1
end

function FightView:setLog(log: any)
	clear(self.logLines)
	log = log or {}
	local from = math.max(1, #log - (if self.wide then 7 else (self.logRows or 3) - 1))
	for i = from, #log do
		local e = log[i]
		local text = if type(e) == "table" then e.text else e
		if type(text) == "string" and text ~= "" then
			local color = TONE[(type(e) == "table" and e.tone) or ""] or C.text
			local line = new("Frame", { Name = "Line", BackgroundTransparency = 1, Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = i, ZIndex = Z + 3, Parent = self.logLines })
			new("Frame", { Name = "Dot", BackgroundColor3 = color, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 6), Size = UDim2.fromOffset(5, 5), ZIndex = Z + 4, Parent = line }, { Kit.round() })
			new("TextLabel", {
				Name = "Text",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(12, 0),
				Size = UDim2.new(1, -12, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				FontFace = if type(e) == "table" and e.tone == "voice" then F.serifItalic else F.ui,
				TextSize = if self.wide then 13 else 12,
				TextWrapped = true,
				TextColor3 = if i == #log then color:Lerp(C.text, 0.3) else C.sub,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = text,
				ZIndex = Z + 4,
				Parent = line,
			})
		end
	end
	pcall(function()
		self.logLines.CanvasPosition = Vector2.new(0, 100000)
	end)
end

function FightView:say(text: string, color: Color3?)
	self.result.Text = text
	self.result.TextColor3 = color or C.text
	self.result.Visible = text ~= ""
	if text ~= "" and not reduced() then
		local sc = self.result:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = self.result })
		sc.Scale = 1.12
		Kit.tween(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end

-- ── YOUR PARTY ──────────────────────────────────────────────────────────────
function FightView:card(f: any, order: number, count: number)
	local wide = self.wide
	local h = self.L.partyH - 4
	local w = if wide then 212 else math.floor((Kit.sizeOf(self.party).X - 6 * (math.min(count, 4) - 1)) / math.clamp(count, 2, 4))
	local tone = if f.down or f.fled then C.faint elseif f.targeted then C.crimsonHi elseif f.me then C.accent else C.strokeHi
	local card = new("Frame", {
		Name = "Fighter_" .. tostring(f.key),
		BackgroundColor3 = C.panel,
		BackgroundTransparency = if f.me then 0 else 0.25,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(w, h),
		LayoutOrder = order,
		ZIndex = Z + 2,
		Parent = self.party,
	}, {
		Kit.corner(8),
		Kit.stroke(tone, if f.targeted and not f.down then 1.4 else 1, if f.targeted and not f.down then 0.25 elseif f.me then 0.55 else 1),
	})
	if f.ally then
		card:SetAttribute("Ally", true)
	end
	local fade = if f.down or f.fled then 0.45 else 0
	local life = self.ctx and self.ctx.state and self.ctx.state.life
	local classId = if f.ally then f.class elseif f.me then (f.class or HunterUi.lifeClass(life)) else f.class
	if not wide then
		-- (a phone: the whole party in one row. A name, its Health, the number, and whose it is: YOU,
		-- ALLY; the outline says who the blow is for)
		local hurt = f.targeted and not f.down
		local s = share(f.hp, f.maxHp)
		fitLine({ Name = "Name", Text = tostring((if f.ally then (f.first or f.name) else f.name) or "?"), FontFace = F.uiBold, TextColor3 = if hurt then C.crimsonHi elseif f.me then C.accentHi else C.text, TextTransparency = fade, Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -16, 0, 16), ZIndex = Z + 3, Parent = card }, 13)
		HunterUi.bar(card, { name = "HpBar", color = if f.down then C.faint else hpColor(s), value = s, height = 5, position = UDim2.fromOffset(8, 23), size = UDim2.new(1, -16, 0, 5), zIndex = Z + 3 })
		new("TextLabel", { Name = "Hp", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 30), Size = UDim2.new(0.6, -8, 0, 14), FontFace = F.title, TextSize = 12, TextColor3 = if f.down or f.fled then C.sub else C.text, TextXAlignment = Enum.TextXAlignment.Left, Text = if f.down then "Down" elseif f.fled then "Out" else tostring(math.max(0, math.floor((f.hp or 0) + 0.5))), ZIndex = Z + 3, Parent = card })
		new("TextLabel", { Name = "Whose", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 30), Size = UDim2.fromOffset(40, 14), FontFace = F.displayMed, TextSize = 12, TextColor3 = if f.me then C.accentHi else C.sub, TextTransparency = fade, Text = if f.me then "YOU" elseif f.ally then "ALLY" else "PARTY", ZIndex = Z + 3, Parent = card })
		if f.me and f.mpMax then
			new("TextLabel", { Name = "Mp", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 30), Size = UDim2.new(0.4, 0, 0, 14), FontFace = F.title, TextSize = 12, TextColor3 = MANA, TextXAlignment = Enum.TextXAlignment.Right, Text = tostring(math.floor(f.mp or 0)), ZIndex = Z + 3, Parent = card })
		elseif classId then
			local badge = HunterUi.classBadge(classId, 14)
			badge.AnchorPoint, badge.Position = Vector2.new(1, 0), UDim2.new(1, -8, 0, 30)
			badge.Parent = card
			Kit.raise(badge, Z + 3)
		end
		return card
	end
	local bs = 34
	local mark: GuiObject
	if classId then
		mark = HunterUi.classBadge(classId, bs)
	else
		mark = new("TextLabel", { BackgroundColor3 = C.panelLo, Size = UDim2.fromOffset(bs, bs), Text = string.upper(string.sub(tostring(f.name or "?"), 1, 1)), FontFace = F.title, TextSize = math.floor(bs * 0.45), TextColor3 = C.text }, { Kit.round(), Kit.stroke(tone, 1.2, 0.3) })
	end
	mark.AnchorPoint = Vector2.new(0, 0.5)
	mark.Position = UDim2.new(0, 8, 0.5, 0)
	mark.Parent = card
	Kit.raise(mark, Z + 3)
	local x = 8 + bs + 8
	local name = if f.ally then (f.first or f.name) else f.name
	fitLine({ Name = "Name", Text = tostring(name or "?"), FontFace = F.uiBold, TextColor3 = C.text, TextTransparency = fade, Position = UDim2.fromOffset(x, 5), Size = UDim2.new(1, -x - 54, 0, 17), ZIndex = Z + 3, Parent = card }, if wide then 14 else 13)
	local tag = new("Frame", { Name = "Tag", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 5), Size = UDim2.fromOffset(46, 18), ZIndex = Z + 3, Parent = card }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right }),
	})
	pill(tag, if f.me then "You" elseif f.ally then "Ally" else "Party", if f.me then C.accent else C.faint, 1, Z + 4)
	local hpShare = share(f.hp, f.maxHp)
	if f.me and f.mpMax then
		HunterUi.bar(card, { name = "HpBar", color = if f.down then C.faint else hpColor(hpShare), value = hpShare, height = 5, position = UDim2.fromOffset(x, 27), size = UDim2.new(1, -x - 48, 0, 5), zIndex = Z + 3 })
		new("TextLabel", { Name = "Hp", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 21), Size = UDim2.fromOffset(38, 16), FontFace = F.title, TextSize = 12, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Right, Text = tostring(math.floor(f.hp or 0)), ZIndex = Z + 3, Parent = card })
		HunterUi.bar(card, { name = "MpBar", color = MANA, value = share(f.mp, f.mpMax), height = 3, position = UDim2.fromOffset(x, 40), size = UDim2.new(1, -x - 48, 0, 3), zIndex = Z + 3 })
		new("TextLabel", { Name = "Mp", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 35), Size = UDim2.fromOffset(38, 13), FontFace = F.displayMed, TextSize = 12, TextColor3 = MANA, TextXAlignment = Enum.TextXAlignment.Right, Text = tostring(math.floor(f.mp or 0)), ZIndex = Z + 3, Parent = card })
	else
		local status = if f.down then "Down" elseif f.fled then "Out" elseif f.targeted then "Targeted" elseif f.guarding or f.steady then "Guarding" elseif f.ally then "Fighting" elseif f.acted then "Ready" else "Choosing"
		Kit.caps({ Name = "Status", Text = status, FontFace = F.display, Position = UDim2.fromOffset(x, 21), Size = UDim2.new(1, -x - 48, 0, 13), TextSize = 12, TextColor3 = if f.targeted and not f.down then C.crimsonHi else C.sub, ZIndex = Z + 3, Parent = card })
		HunterUi.bar(card, { name = "HpBar", color = if f.down then C.faint else hpColor(hpShare), value = hpShare, height = 5, position = UDim2.fromOffset(x, h - 13), size = UDim2.new(1, -x - 48, 0, 5), zIndex = Z + 3 })
		new("TextLabel", { Name = "Hp", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, h - 19), Size = UDim2.fromOffset(38, 16), FontFace = F.title, TextSize = 12, TextColor3 = C.text, TextTransparency = fade, TextXAlignment = Enum.TextXAlignment.Right, Text = tostring(math.floor(f.hp or 0)), ZIndex = Z + 3, Parent = card })
	end
	return card
end

function FightView:setParty(list: { any })
	clear(self.party)
	for i, f in list do
		self:card(f, i, #list)
	end
end

-- ── YOUR MOVES ──────────────────────────────────────────────────────────────
-- a big button: its mark, its name, one short line, its key
function FightView:bigButton(parent: Instance, id: string, name: string, sub: string, color: Color3, order: number, enabled: boolean, keyN: number?, onClick: () -> ())
	local wide = self.wide
	local main = order == 1
	local btn = Kit.button({
		name = id,
		text = "",
		style = if main then "primary" else "secondary",
		size = UDim2.fromScale(1, 1),
		order = order,
		enabled = enabled,
		corner = 10,
		zIndex = Z + 3,
		onClick = onClick,
		parent = parent,
	})
	local short = (string.gsub(id, "^Act_", ""))
	local danger = short == "flee" or short == "yield"
	local ink = if main then C.onAccent elseif danger then color else C.text
	local is = if wide then 24 else 20
	local icon = Emblem.make(ACTION_ICON[short] or "misc.star", is, if main or danger then ink else nil)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.new(0, if wide then 26 else 18, 0.5, 0)
	icon.Parent = btn
	Kit.raise(icon, Z + 5)
	local x = if wide then 48 else 34
	local fade = if enabled then 0 else 0.5
	local capW = if self.keys and keyN then 24 else 0
	fitLine({ Name = "Label", Text = string.upper(name), FontFace = F.display, TextColor3 = ink, TextTransparency = fade, Position = UDim2.new(0, x, 0.5, -19), Size = UDim2.new(1, -x - 6 - capW, 0, 18), ZIndex = Z + 4, Parent = btn }, if wide then 16 else 14)
	new("TextLabel", { Name = "Sub", BackgroundTransparency = 1, Position = UDim2.new(0, x, 0.5, 1), Size = UDim2.new(1, -x - 6, 0, 16), FontFace = F.uiMedium, TextSize = if wide then 12 else 12, TextColor3 = if main then C.onAccent else C.sub, TextTransparency = math.max(fade, if main then 0.15 else 0), TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, Text = sub, ZIndex = Z + 4, Parent = btn })
	if self.keys and keyN then
		local cap = Keys.cap(tostring(keyN))
		cap.AnchorPoint = Vector2.new(1, 0)
		cap.Position = UDim2.new(1, -6, 0, 6)
		cap.Parent = btn
		Kit.raise(cap, Z + 5)
	end
	btn:SetAttribute("Action", (string.gsub(id, "^%a+_", "")))
	return btn
end

function FightView:layoutGrid(cols: number, rows: number)
	local gap = 8
	-- (a pixel spare each way: cells that add up to exactly the width can wrap on rounding)
	self.gridLayout.CellSize = UDim2.new(1 / cols, -math.ceil(gap * (cols - 1) / cols) - 1, 1 / rows, -math.ceil(gap * (rows - 1) / rows) - 1)
end

-- the moves this turn, as the server lists them (a duel's options; a boss fight's turns.actions)
function FightView:actionList(): { any }
	local v = self.view or {}
	local list = {}
	if self.kind == "duel" then
		for _, o in v.options or {} do
			table.insert(list, { id = o.id or o.action, name = o.name, hit = o.hit, left = o.left, enabled = o.enabled ~= false })
		end
	else
		for _, a in (v.turns and v.turns.actions) or {} do
			table.insert(list, { id = a.id, name = a.name, hit = a.hit, left = a.left, enabled = a.enabled ~= false })
		end
	end
	return list
end

local ORDER_NAME = {}
for _, o in FightTurns.ORDERS do
	ORDER_NAME[o.id] = o.name
end

function FightView:subFor(a: any): string
	local wide = self.wide
	local t = self.view and self.view.turns or {}
	if a.id == "attack" then
		return if wide then string.format("About %d damage", a.hit or 0) else string.format("~%d dmg", a.hit or 0)
	elseif a.id == "skill" then
		return if wide then string.format("MP %d / %d", t.mp or 0, t.mpMax or 0) else string.format("MP %d", t.mp or 0)
	elseif a.id == "guard" then
		return if wide then "Take less" else "Take less"
	elseif a.id == "potion" then
		return if wide then string.format("Heal. %d left", a.left or 0) else string.format("%d left", a.left or 0)
	elseif a.id == "order" then
		return (if wide then "Party: " else "") .. (ORDER_NAME[self.order] or "Your call")
	elseif a.id == "flee" or a.id == "yield" then
		if self.confirming then
			return "Tap again to leave"
		end
		return if a.id == "yield" then (if wide then "They win" else "End it") else "Leave"
	end
	return ""
end

function FightView:showActions()
	self.panel = "actions"
	self:closePanel()
	clear(self.moves)
	self.keyFns = {}
	self.waiting.Visible = false
	local list = self:actionList()
	local cols = if self.wide then math.max(5, #list) else 3
	self:layoutGrid(cols, if self.wide then 1 else math.ceil(#list / 3))
	for i, a in list do
		local color = ACTION_COLOR[a.id] or C.strokeHi
		local enabled = a.enabled and not self.busy
		local function go()
			if self.busy or self.ended or self.moment then
				return
			end
			self:pick(a)
		end
		local btn = self:bigButton(self.moves, "Act_" .. a.id, a.name or a.id, self:subFor(a), color, i, enabled, i, go)
		if enabled then
			self.keyFns[i] = go
		end
		if i == 1 then
			self.firstButton = btn
		end
	end
	if GuiService and UserInputService.GamepadEnabled and self.firstButton then
		pcall(function()
			GuiService.SelectedObject = self.firstButton
		end)
	end
end

-- waiting on the server, or on the others
function FightView:showWaiting(text: string, canGo: boolean?)
	if not self.root then
		return -- (the fight has closed while a blow was still on its way)
	end
	clear(self.moves)
	self.keyFns = {}
	self.waiting.Text = text
	self.waiting.Visible = true
	if canGo then
		self.waiting.Visible = false
		self:layoutGrid(1, 1)
		self:bigButton(self.moves, "GoNow", "Go now", text, C.accent, 1, true, 1, function()
			if self.handlers.onGo then
				self.handlers.onGo()
			end
		end)
		self.keyFns[1] = function()
			if self.handlers.onGo then
				self.handlers.onGo()
			end
		end
	end
end

-- a move picked
function FightView:pick(a: any)
	local id = a.id
	if id ~= "flee" and id ~= "yield" then
		self.confirming = false
	end
	if id == "attack" then
		self:strike(nil)
	elseif id == "skill" then
		self:showSkills()
	elseif id == "order" then
		self:showOrders()
	elseif id == "guard" then
		if self.kind == "duel" then
			self:brace("Brace!", function(g)
				self:send({ action = "guard", timing = { guard = g } })
			end)
		else
			self:braceIf(function(g)
				self:send({ action = "guard", timing = { guard = g } })
			end)
		end
	elseif id == "potion" then
		self:braceIf(function(g)
			self:send({ action = "potion", timing = { guard = g } })
		end)
	elseif id == "flee" or id == "yield" then
		-- (a second tap to be sure: a fight isn't left by a slip of the thumb)
		if not self.confirming then
			self.confirming = true
			self:showActions()
			task.delay(3, function()
				if self.confirming and self.root and not self.busy and not self.moment and self.panel == "actions" then
					self.confirming = false
					self:showActions()
				end
			end)
			return
		end
		self.confirming = false
		self:send({ action = id })
	end
end

-- an attack or a skill that hits: the timing bar, then (a heavy blow aimed at you) the brace
function FightView:strike(skill: any?)
	local t = self.view and self.view.turns or {}
	local bar = t.bar or FightTurns.bar(1)
	self:timing(bar, if skill then skill.name else "Attack", function(hit)
		self:braceIf(function(g)
			self:send({ action = if skill then "skill" else "attack", skill = skill and skill.id, timing = { hit = hit, guard = g } })
		end)
	end)
end

function FightView:braceIf(fn: (number) -> ())
	local t = self.view and self.view.turns or {}
	if self.kind == "battle" and t.brace then
		local word = t.incoming and t.incoming.word or "Heavy blow"
		self:brace(word, fn)
	else
		fn(0)
	end
end

function FightView:send(choice: any)
	if self.busy or self.ended then
		return
	end
	self.busy = true
	if self.kind == "battle" and self.view and self.view.turns and self.view.turns.orders then
		choice.order = self.order
	end
	self:showWaiting("...")
	if self.handlers.onTurn then
		self.handlers.onTurn(choice)
	end
end

function FightView:unlock()
	self.busy = false
	if self.root and not self.ended and not self.moment then
		self:refresh()
	end
end

-- a panel over your party and your moves: the skills, or the orders
function FightView:openPanel(name: string, title: string, items: { any }, onPick: (any) -> ())
	self:closePanel()
	self.panel = name
	local L = self.L
	local wide = self.wide
	-- (as tall as what it lists, up to the room there is)
	local rows = math.ceil(#items / (if wide then 2 else 1))
	local h = math.max(math.min(L.resultBottom + L.resultH - L.pad + (if wide then 40 else 60), 60 + rows * 58), L.actionsH)
	local panel = new("Frame", {
		Name = name,
		BackgroundColor3 = C.panel,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -L.pad),
		Size = UDim2.new(1, -L.pad * 2, 0, h),
		ZIndex = Z + 6,
		Parent = self.root,
	}, {
		Kit.corner(12),
		Kit.stroke(C.strokeHi, 1, 0.72),
		new("UISizeConstraint", { MaxSize = Vector2.new(860, 400) }),
	})
	self.panelFrame = panel
	self.actions.Visible = false
	self.party.Visible = false
	self.result.Visible = false
	self.keyFns = {}
	Kit.caps({ Name = "PanelTitle", Text = title, FontFace = F.display, TextSize = 13, TextColor3 = C.sub, Position = UDim2.fromOffset(14, 14), Size = UDim2.new(1, -130, 0, 16), ZIndex = Z + 7, Parent = panel })
	Kit.button({ name = "Back", text = "Back", style = "secondary", size = UDim2.fromOffset(96, 34), position = UDim2.new(1, -10, 0, 8), anchor = Vector2.new(1, 0), textSize = 14, zIndex = Z + 8, parent = panel, onClick = function()
		self:showActions()
	end })
	-- (rows of one height; more than fit scroll)
	local list = new("ScrollingFrame", {
		Name = "List",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(10, 50),
		Size = UDim2.new(1, -20, 1, -58),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3,
		ZIndex = Z + 7,
		Parent = panel,
	})
	local cols = if wide then 2 else 1
	local cellH = 50
	new("UIGridLayout", { CellSize = UDim2.new(1 / cols, if cols > 1 then -4 else -1, 0, cellH), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	for i, it in items do
		local enabled = it.enabled ~= false
		local color = it.color or MANA
		local function go()
			if enabled and not self.busy then
				onPick(it)
			end
		end
		local btn = Kit.button({ name = it.name, text = "", style = "secondary", bg = if it.current then C.panelHi:Lerp(WHITE, 0.1) else nil, size = UDim2.fromScale(1, 1), order = i, enabled = enabled, corner = 10, zIndex = Z + 8, parent = list, onClick = go })
		local capW = if self.keys then 26 else 0
		local rightW = if it.right then 64 else 0
		local fade = if enabled then 0 else 0.5
		if self.keys then
			local cap = Keys.cap(tostring(i))
			cap.AnchorPoint = Vector2.new(0, 0.5)
			cap.Position = UDim2.new(0, 10, 0.5, 0)
			cap.Parent = btn
			Kit.raise(cap, Z + 9)
		end
		local top = math.floor(cellH / 2) - 19
		fitLine({ Name = "Label", Text = string.upper(it.label), FontFace = F.display, TextColor3 = C.text, TextTransparency = fade, Position = UDim2.fromOffset(12 + capW, top), Size = UDim2.new(1, -24 - capW - rightW, 0, 18), ZIndex = Z + 9, Parent = btn }, 15)
		new("TextLabel", { Name = "Desc", BackgroundTransparency = 1, Position = UDim2.fromOffset(12 + capW, top + 21), Size = UDim2.new(1, -24 - capW, 0, 15), FontFace = F.uiMedium, TextSize = if wide then 12 else 12, TextColor3 = C.sub, TextTransparency = fade, TextXAlignment = Enum.TextXAlignment.Left, Text = it.desc or "", ZIndex = Z + 9, Parent = btn })
		if it.right then
			local tag = new("Frame", { Name = "Right", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 5), Size = UDim2.fromOffset(rightW, 18), ZIndex = Z + 9, Parent = btn }, {
				new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right }),
			})
			pill(tag, it.right, it.rightColor or color, 1, Z + 10, it.current == true)
		end
		if enabled then
			self.keyFns[i] = go
		end
	end
	self.keyFns[#items + 1] = function()
		self:showActions()
	end
end

function FightView:closePanel()
	if self.panelFrame then
		self.panelFrame:Destroy()
		self.panelFrame = nil
	end
	if self.actions then
		self.actions.Visible = self.moment == nil or self.moment == "brace"
		self.party.Visible = self.moment == nil or self.moment == "timing" or self.moment == "brace"
		self.result.Visible = self.result.Text ~= "" and (self.moment == nil or self.moment == "timing" or self.moment == "brace")
	end
end

function FightView:showSkills()
	local t = self.view and self.view.turns or {}
	local items = {}
	for _, s in t.skills or {} do
		table.insert(items, { name = "Skill_" .. tostring(s.id), label = s.name, desc = s.desc, right = tostring(s.cost) .. " MP", rightColor = MANA, enabled = s.enabled ~= false, color = MANA, skill = s })
	end
	self:openPanel("Skills", string.format("Skills  ·  MP %d / %d", t.mp or 0, t.mpMax or 0), items, function(it)
		local s = it.skill
		self:closePanel()
		self:showActions()
		if s.role == "heal" or s.role == "shield" then
			self:braceIf(function(g)
				self:send({ action = "skill", skill = s.id, timing = { guard = g } })
			end)
		else
			self:strike(s)
		end
	end)
end

function FightView:showOrders()
	local t = self.view and self.view.turns or {}
	local items = {}
	for _, o in t.orders or FightTurns.ORDERS do
		local current = o.id == self.order
		table.insert(items, { name = "Order_" .. o.id, label = o.name, desc = o.desc, right = if current then "Now" else nil, rightColor = C.money, current = current, color = C.money, order = o })
	end
	self:openPanel("Orders", "Orders for your party", items, function(it)
		self.order = it.order.id
		self:say("Your party: " .. it.order.name .. ".", C.money)
		self:showActions()
	end)
end

-- ── SETTING THE SCREEN FROM THE SERVER'S VIEW ───────────────────────────────
function FightView:set(view)
	if not view or not self.root or self.ended then
		return
	end
	local prev = self.view
	self.view = view
	self.busy = false
	if self.kind == "duel" then
		self:setDuel(view)
	else
		self:setBattle(view)
	end
	if prev and view.last and view.turn ~= prev.turn then
		self:turnFx(view.last, view)
	end
	if not self.moment then
		self:refresh()
	end
end

-- the moves, the waiting, or a boss moment
function FightView:refresh()
	local v = self.view
	if not v or self.ended or not self.root then
		return
	end
	local t = v.turns
	local g = t and t.game
	if self.kind == "battle" and g then
		local key = tostring(g.kind) .. ":" .. tostring(g.phase) .. ":" .. tostring(v.turn)
		if not self.played[key] then
			self.played[key] = true
			self:playGame(g, function(result)
				if self.handlers.onGame then
					self.handlers.onGame(result)
				end
			end)
			return
		end
		self:showWaiting("Waiting for the others to finish...")
		return
	end
	if self.panel ~= "actions" then
		-- (a panel open across an update stays open, refreshed)
		if self.panel == "Skills" then
			self:showSkills()
		elseif self.panel == "Orders" then
			self:showOrders()
		end
		return
	end
	local list = self:actionList()
	local chosen = if self.kind == "duel" then v.options == nil else (t == nil or t.chosen == true or #list == 0)
	if self.busy then
		self:showWaiting("...")
	elseif chosen then
		local waitingOn = v.waitingOn or {}
		local them = v.them and v.them.name
		local text = if #waitingOn > 0 then "Waiting for " .. table.concat(waitingOn, ", ") .. "." elseif them then "Waiting for " .. tostring(them) .. "." else "..."
		self:showWaiting(text, v.canGo)
	else
		self:showActions()
	end
end

function FightView:setBattle(view)
	local boss = view.boss or {}
	local t = view.turns or {}
	local phases = boss.phases or 1
	local stage = view.stage
	local kick = "Boss fight" .. SEP .. "Turn " .. tostring(view.turn or 1)
	if phases > 1 then
		kick ..= SEP .. "Phase " .. tostring(boss.phase or 1) .. " of " .. tostring(phases)
	elseif stage and (stage.count or 1) > 1 then
		kick ..= SEP .. "Part " .. tostring(stage.index or 1) .. " of " .. tostring(stage.count)
	end
	self.kicker.Text = string.upper(kick)
	self:setTop(tostring(boss.name or "The boss"), tostring(boss.title or ""), tonumber(boss.hp) or 0, tonumber(boss.maxHp) or 1, boss.phaseMarks)
	if self.gateSlot and self.gateBoss ~= boss.id then
		self.gateBoss = boss.id
		clear(self.gateSlot)
		local rank, kind = bossGate(boss)
		if rank then
			local b = HunterUi.gateBadge(rank, kind, self.gateSlot.Size.X.Offset)
			b.Parent = self.gateSlot
			Kit.raise(b, Z + 3)
			self.foeTitle.TextColor3 = if kind == "red" then C.crimsonHi else Theme.rankColor(rank)
		end
	end
	-- the stage
	local left, fighters = {}, {}
	local myKey = nil
	for _, f in view.fighters or {} do
		if f.me then
			myKey = f.key
		end
		if f.appearance then
			table.insert(left, { key = f.key, name = f.name, appearance = f.appearance, me = f.me })
		end
		table.insert(fighters, f)
	end
	self.myKey = myKey
	table.sort(left, function(a, b)
		return (if a.me then 1 else 0) > (if b.me then 1 else 0)
	end)
	local bossWho = Stage.foeWho(boss.enemy, boss.name)
	if bossWho then
		bossWho.key = "boss"
	end
	self:setFigure("boss:" .. tostring(boss.id), boss.enemy, nil)
	pcall(self.ensureArena, self, left, { bossWho }, Arena.setFor(boss.id, boss.enemy), boss.id)
	self:setPlace(if select(2, bossGate(boss)) == "red" then "red_gate" else "gate_cave", boss.id)
	-- INCOMING
	local inc = t.incoming or {}
	local tags = {}
	if inc.kind ~= "stunned" then
		if inc.all then
			table.insert(tags, { "At everyone", C.crimsonHi, true })
		elseif inc.mine then
			table.insert(tags, { "At you", C.crimsonHi, true })
		else
			local who = nil
			for _, f in view.fighters or {} do
				if f.targeted then
					who = f.first or f.name
				end
			end
			table.insert(tags, { "At " .. tostring(who or "your party"), C.crimsonHi })
		end
		table.insert(tags, { tostring(inc.power or 0) .. " power", C.money })
	end
	if inc.fury then
		table.insert(tags, { "Angry", C.crimson })
	end
	if inc.weak then
		table.insert(tags, { "Weakened", C.good })
	end
	if inc.ward then
		table.insert(tags, { "Sealed", MANA })
	end
	local heavy = inc.kind == "heavy" or inc.kind == "charged" or inc.kind == "charge"
	local text = if inc.text and inc.kind ~= "stunned" then "Next: " .. tostring(boss.name or "it") .. " " .. tostring(inc.text) .. "." else nil
	self:setIncoming(tostring(inc.word or ""), tostring(inc.name or ""), text, tostring(inc.tip or ""), tags, heavy)
	self:setLog(view.log)
	-- your party (allies are in the fighters list, after the Hunters)
	for _, f in fighters do
		if f.me then
			f.mp, f.mpMax = t.mp or f.mp, t.mpMax or f.mpMax
		end
	end
	self:setParty(fighters)
	-- this turn, in a line (the start: how dangerous it looks)
	if not view.last and view.threat and view.threat.line and self.result.Text == "" then
		self:say(tostring(view.threat.line), C.sub)
	end
	-- a boss moment just settled
	local lg = t.lastGame
	if lg and lg.turn ~= self.lastGameTurn then
		self.lastGameTurn = lg.turn
		self:say(tostring(lg.line or ""), if lg.won then C.good else C.crimsonHi)
		if lg.won then
			Vfx.impact(self.root, self:at("boss", Vector2.new(0.3, 0.4)), { heavy = true, color = C.accentHi })
		elseif not reduced() then
			Vfx.flash(self.root, C.crimson, 0.25)
		end
	end
end

function FightView:setDuel(view)
	local me, them = view.me or {}, view.them or {}
	local t = view.turns or {}
	self.kicker.Text = string.upper((if view.npc then "Sparring round" else "Duel") .. SEP .. "Turn " .. tostring(view.turn or 1))
	self:setTop(tostring(them.full or them.name or "Them"), if view.blood then "To the first real hit" elseif view.npc then "A practice round" else "A friendly duel", tonumber(them.hp) or 0, tonumber(them.start) or 1, nil)
	if them.mpMax then
		self.foeMp.frame.Visible = true
		self.foeMp.set(share(them.mp, them.mpMax), true)
	end
	if self.gateBoss ~= them.key and them.class then
		self.gateBoss = them.key
		clear(self.gateSlot)
		local b = HunterUi.classBadge(them.class, self.gateSlot.Size.X.Offset)
		b.Parent = self.gateSlot
		Kit.raise(b, Z + 3)
	end
	self.myKey = me.key
	self:setFigure("duel:" .. tostring(them.key), nil, them.appearance)
	local left = if me.appearance then { { key = me.key, name = me.name, appearance = me.appearance, me = true } } else {}
	local right = if them.appearance then { { key = them.key, name = them.name, appearance = them.appearance } } else {}
	pcall(self.ensureArena, self, left, right, "gym", tostring(me.key) .. ":" .. tostring(them.key))
	self:setPlace("hunter_training", them.key)
	-- what you can see of them
	local tags = {}
	if them.mpMax then
		table.insert(tags, { "MP " .. tostring(math.floor(them.mp or 0)), MANA })
	end
	table.insert(tags, { tostring(them.recovers or 0) .. (if (them.recovers or 0) == 1 then " potion" else " potions"), C.good })
	if them.steady then
		table.insert(tags, { "Ready to hit hard", C.crimsonHi })
	end
	local tip = if them.steady then "They guarded last turn: their next hit is stronger. Guard it!" elseif share(them.hp, them.start) < 0.35 then "They're hurt. They may drink a potion. Hit them now!" else "You both choose at the same time. Attack, or guard a big hit."
	self:setIncoming(if them.chosen then "Chosen" else "Thinking", tostring(them.name or "Them"), nil, tip, tags, them.steady == true)
	self:setLog(view.log)
	self:setParty({ { key = me.key, name = me.name, me = true, hp = me.hp, maxHp = me.start, mp = t.mp or me.mp, mpMax = t.mpMax or me.mpMax, class = me.class } })
end

-- ── THE TURN THAT JUST HAPPENED ─────────────────────────────────────────────
local function gradeWord(e: any): string
	if e.crit then
		return "Critical!"
	end
	if e.grade == "perfect" then
		return "Perfect!"
	elseif e.grade == "good" then
		return "Good hit!"
	end
	return ""
end

function FightView:turnFx(last: any, view: any)
	local root = self.root
	if not root then
		return
	end
	local myKey = self.myKey
	local foeKey = if self.kind == "duel" then (view.them and view.them.key) else "boss"
	local mine = nil
	for _, e in last.entries or {} do
		if e.key == myKey then
			mine = e
		end
	end
	-- the line: what you did, what it did to you
	local parts = {}
	if mine then
		local g = gradeWord(mine)
		if (mine.dealt or 0) > 0 then
			table.insert(parts, (if g ~= "" then g .. " " else "") .. string.format("You dealt %d", mine.dealt))
		elseif mine.action == "attack" or mine.action == "skill" then
			table.insert(parts, if mine.skill then mine.skill .. "!" else "Pushed back")
		elseif mine.guard or mine.action == "guard" then
			table.insert(parts, "You guarded")
		end
		if (mine.healed or 0) > 0 then
			table.insert(parts, string.format("+%d Health", mine.healed))
		end
		if (mine.taken or 0) > 0 then
			table.insert(parts, string.format("You took %d", mine.taken))
		elseif last.mode ~= "stunned" and self.kind == "battle" and (last.target == myKey or last.target == "all") and (last.power or 0) > 0 then
			table.insert(parts, "Blocked!")
		end
	end
	if last.broke then
		table.insert(parts, "Charge broken!")
	end
	if last.phase then
		table.insert(parts, "Phase " .. tostring(last.phase) .. "!")
	end
	if #parts > 0 then
		self:say(table.concat(parts, SEP), if mine and (mine.taken or 0) > (mine.dealt or 0) then C.crimsonHi else C.accentHi)
	end
	-- the effects: your blows on the foe, its blow on whoever it hit
	local delay = 0
	for _, e in last.entries or {} do
		task.delay(delay, function()
			if not self.root then
				return
			end
			if (e.dealt or 0) > 0 then
				local at = self:at(foeKey, Vector2.new(0.3, 0.4))
				if self.arena then
					pcall(self.arena.strike, self.arena, e.key, foeKey, { heavy = e.crit or (e.dealt or 0) >= 60, crit = e.crit })
				else
					Vfx.impact(root, at, { heavy = e.crit, shake = not reduced(), color = if e.crit then C.accentHi else nil })
				end
				Vfx.number(root, at + Vector2.new(0.02, -0.06), tostring(e.dealt), if e.crit then C.accentHi else C.light, e.crit)
			end
			if (e.healed or 0) > 0 and self.arena then
				pcall(self.arena.heal, self.arena, e.key)
			end
			if (e.guard or e.action == "guard") and self.arena then
				pcall(self.arena.guard, self.arena, e.key)
			end
			if (e.taken or 0) > 0 then
				if self.arena then
					pcall(self.arena.strike, self.arena, foeKey, e.key, { heavy = last.heavy, color = C.crimsonHi })
				end
				if e.key == myKey then
					Vfx.flash(root, C.crimson, if reduced() then 0.12 else (if last.heavy then 0.35 else 0.2))
					if not reduced() and not self.arena then
						Kit.shake(root, if last.heavy then 12 else 6, 0.25)
					end
				end
			end
		end)
		delay += 0.35
	end
	if last.phase and self.arena and not reduced() then
		task.delay(delay, function()
			if self.arena and not self.arena.closed then
				pcall(self.arena.phase, self.arena, foeKey, C.crimsonHi)
			end
		end)
	end
end

-- ── THE QUICK MOMENTS ───────────────────────────────────────────────────────
function FightView:endMoment()
	if not self.root then
		return -- (closed in the half second a moment's word stands)
	end
	self.tapFn = nil
	self.releaseFn = nil
	if self.momentFrame then
		self.momentFrame:Destroy()
		self.momentFrame = nil
	end
	self.moment = nil
	self.incoming.Visible = true
	self.logBox.Visible = true
	self.actions.Visible = true
	self.party.Visible = true
	self.result.Visible = self.result.Text ~= ""
	self.keyFns = {}
end

-- the frame a moment lives in: the actions' place (the timing bar), the middle (the brace), or
-- everything under the foe's Health (a boss moment, the finishing move)
function FightView:openMoment(kind: string, where: string): Frame
	self:closePanel()
	self:endMoment()
	self.moment = kind
	local L = self.L
	local f
	if where == "actions" then
		f = new("Frame", { Name = kind, BackgroundColor3 = C.panel, BackgroundTransparency = 0.04, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, L.pad, 1, -L.pad), Size = UDim2.new(1, -L.pad * 2, 0, L.actionsH), ZIndex = Z + 6, Parent = self.root }, {
			Kit.corner(12),
			Kit.stroke(C.strokeHi, 1, 0.6),
		})
		self.actions.Visible = false
	elseif where == "middle" then
		f = new("Frame", { Name = kind, BackgroundTransparency = 1, Position = UDim2.fromOffset(L.pad, L.midTop), Size = UDim2.new(1, -L.pad * 2, 1, -L.midTop - L.midBottom), ZIndex = Z + 6, Parent = self.root })
		self.incoming.Visible = false
		self.logBox.Visible = false
	else
		f = new("Frame", { Name = kind, BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.38, BorderSizePixel = 0, Position = UDim2.fromOffset(L.pad, L.midTop), Size = UDim2.new(1, -L.pad * 2, 1, -L.midTop - L.pad), ZIndex = Z + 6, Parent = self.root }, {
			Kit.corner(12),
			Kit.stroke(C.strokeHi, 1, 0.6),
		})
		self.incoming.Visible = false
		self.logBox.Visible = false
		self.actions.Visible = false
		self.party.Visible = false
		self.result.Visible = false
		self.waiting.Visible = false
	end
	self.momentFrame = f
	return f
end

-- a full-size invisible button: a click or a tap anywhere on the moment is the tap
local function tapArea(parent: Instance, z: number, fn: () -> (), down: (() -> ())?, up: (() -> ())?): TextButton
	local b = new("TextButton", { Name = "TapArea", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = parent })
	b.Activated:Connect(fn)
	if down then
		b.MouseButton1Down:Connect(down)
	end
	if up then
		b.MouseButton1Up:Connect(up)
		b.MouseLeave:Connect(up)
	end
	return b
end

local function gradeOf(t: number): (string, Color3)
	local g = FightTurns.grade(t)
	if g == "perfect" then
		return "PERFECT!", C.accentHi
	elseif g == "good" then
		return "GOOD!", C.good
	elseif g == "ok" then
		return "OK", C.text
	end
	return "MISSED", C.sub
end

-- THE TIMING BAR: the marker sweeps; tap in the bright zone (Space, a click, a tap)
function FightView:timing(bar: any, title: string, fn: (number) -> ())
	local wide = self.wide
	local f = self:openMoment("Timing", "actions")
	local Zt = Z + 7
	Kit.caps({ Name = "TimingTitle", Text = title, FontFace = F.display, TextSize = 17, TextColor3 = C.accentHi, Position = UDim2.fromOffset(14, 8), Size = UDim2.new(0.4, -14, 0, 20), ZIndex = Zt, Parent = f })
	local status = new("TextLabel", { Name = "Grade", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 8), Size = UDim2.new(0.6, -14, 0, 20), FontFace = F.display, TextSize = 17, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Right, Text = if wide then string.upper(if self.keys then "Press Space in the bright zone" else "Tap in the bright zone") else "", ZIndex = Zt, Parent = f })
	if not wide then
		new("TextLabel", { Name = "TimingTip", BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 29), Size = UDim2.new(1, -28, 0, 16), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, Text = "Tap when the marker is in the bright zone!", ZIndex = Zt, Parent = f })
	end
	local trackY = if wide then 32 else 50
	local track = new("Frame", { Name = "TimingBar", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Position = UDim2.fromOffset(14, trackY), Size = UDim2.new(1, -28, 0, 28), ZIndex = Zt, Parent = f }, {
		Kit.corner(8),
		new("UIStroke", { Color = C.strokeHi, Thickness = 1.2, Transparency = 0.3 }),
	})
	local z1, z2 = bar.zone[1], bar.zone[2]
	new("Frame", { Name = "Zone", BackgroundColor3 = C.accent, BackgroundTransparency = 0.35, BorderSizePixel = 0, Position = UDim2.new(z1, 0, 0, 3), Size = UDim2.new(z2 - z1, 0, 1, -6), ZIndex = Zt + 1, Parent = track }, { Kit.corner(5) })
	new("Frame", { Name = "Sweet", BackgroundColor3 = C.accentHi, BorderSizePixel = 0, Position = UDim2.new(bar.sweet[1], 0, 0, 2), Size = UDim2.new(bar.sweet[2] - bar.sweet[1], 0, 1, -4), ZIndex = Zt + 2, Parent = track }, { Kit.corner(5) })
	local marker = new("Frame", { Name = "Marker", BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(0, 5, 1, 14), ZIndex = Zt + 3, Parent = track }, { Kit.corner(3) })
	local timerBack = new("Frame", { Name = "Timer", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Position = UDim2.fromOffset(14, trackY + 33), Size = UDim2.new(1, -28, 0, 4), ZIndex = Zt, Parent = f }, { Kit.round() })
	local timer = new("Frame", { Name = "Left", BackgroundColor3 = C.accent, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = Zt + 1, Parent = timerBack }, { Kit.round() })
	local pos, done = 0, false
	local function finish(v: number, word: string?, color: Color3?)
		if done then
			return
		end
		done = true
		self.tapFn = nil
		local w, c = gradeOf(v)
		status.Text = word or w
		status.TextColor3 = color or c
		if v >= FightTurns.PERFECT and not reduced() then
			Vfx.flash(self.root, C.accentHi, 0.12)
		end
		if self.ctx and self.ctx.sound then
			pcall(self.ctx.sound, if v >= FightTurns.GOOD then "confirm" else "hit")
		end
		task.delay(0.45, function()
			if self.momentFrame == f then
				self:endMoment()
			end
			fn(v)
		end)
	end
	self.tapFn = function()
		finish(FightTurns.timingAt(bar, pos))
	end
	tapArea(f, Zt + 5, function()
		if self.tapFn then
			self.tapFn()
		end
	end)
	if not wide then
		Kit.button({ name = "Tap", text = "Tap!", style = "primary", size = UDim2.new(1, -28, 0, 42), position = UDim2.new(0, 14, 1, -6), anchor = Vector2.new(0, 1), textSize = 17, zIndex = Zt + 6, parent = f, onClick = function()
			if self.tapFn then
				self.tapFn()
			end
		end })
	end
	task.spawn(function()
		local elapsed = 0
		while not done and self.root and alive(f) do
			elapsed += step()
			if done or not self.root or not alive(f) then
				break -- (the moment went away while it waited)
			end
			local cycle = (elapsed / bar.speed) % 2
			pos = if cycle <= 1 then cycle else 2 - cycle
			marker.Position = UDim2.fromScale(pos, 0.5)
			timer.Size = UDim2.fromScale(math.max(0, 1 - elapsed / bar.time), 1)
			if elapsed >= bar.time then
				finish(0, "TOO LATE", C.sub)
			end
		end
	end)
end

-- THE BRACE RING: a heavy blow is coming; tap as the ring closes on the circle
function FightView:brace(title: string, fn: (number) -> ())
	local B = FightTurns.BRACE
	local f = self:openMoment("Brace", "middle")
	local Zt = Z + 7
	local size = if self.wide then 130 else 104
	local word = new("TextLabel", { Name = "BraceTitle", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.new(1, 0, 0, 34), FontFace = F.display, TextSize = if self.wide then 28 else 28, TextColor3 = C.crimsonHi, Text = string.upper(title), ZIndex = Zt, Parent = f })
	new("TextLabel", { Name = "BraceTip", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 42), Size = UDim2.new(1, 0, 0, 20), FontFace = F.uiBold, TextSize = if self.wide then 14 else 13, TextColor3 = C.text, Text = if self.keys then "Press Space when the ring hits the circle!" else "Tap when the ring hits the circle!", ZIndex = Zt, Parent = f })
	local center = new("Frame", { Name = "Target", BackgroundColor3 = C.crimson, BackgroundTransparency = 0.7, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(size, size), ZIndex = Zt, Parent = f }, {
		Kit.round(),
		new("UIStroke", { Color = C.crimsonHi, Thickness = 3, Transparency = 0 }),
	})
	local ring = new("Frame", { Name = "Ring", BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(size * 3, size * 3), ZIndex = Zt + 1, Parent = f }, {
		Kit.round(),
		new("UIStroke", { Color = WHITE, Thickness = 4, Transparency = 0.1 }),
	})
	local result = new("TextLabel", { Name = "Grade", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(size, 30), FontFace = F.display, TextSize = 22, TextColor3 = C.text, Text = "", ZIndex = Zt + 2, Parent = f })
	local elapsed, done = 0, false
	local function finish(v: number)
		if done then
			return
		end
		done = true
		self.tapFn = nil
		result.Text = if v >= 1 then "PERFECT!" elseif v > 0.5 then "BLOCKED!" elseif v > 0 then "OK" else "TOO LATE"
		result.TextColor3 = if v >= 0.5 then C.good else C.sub
		ring.Visible = false
		if self.ctx and self.ctx.sound then
			pcall(self.ctx.sound, if v > 0.5 then "parry" else "hit")
		end
		if v > 0.5 and self.myKey and self.arena then
			pcall(self.arena.guard, self.arena, self.myKey)
		end
		task.delay(0.45, function()
			if self.momentFrame == f then
				self:endMoment()
			end
			fn(v)
		end)
	end
	self.tapFn = function()
		finish(FightTurns.braceAt(elapsed - B.close))
	end
	tapArea(f, Zt + 5, function()
		if self.tapFn then
			self.tapFn()
		end
	end)
	local _ = word
	task.spawn(function()
		while not done and self.root and alive(f) do
			elapsed += step()
			if done or not self.root or not alive(f) then
				break -- (the moment went away while it waited)
			end
			local k = math.max(0.4, 3 - 2 * (elapsed / B.close))
			ring.Size = UDim2.fromOffset(size * k, size * k)
			if elapsed >= B.time then
				finish(0)
			end
		end
	end)
end

-- ── BOSS MOMENTS ────────────────────────────────────────────────────────────
-- spots around the middle of the moment's area, for n things (points, runes, crystals)
local function ringSpots(n: number): { Vector2 }
	local out = {}
	for i = 1, n do
		local a = math.rad(-90 + (i - 1) * 360 / n)
		table.insert(out, Vector2.new(0.5 + math.cos(a) * 0.34, 0.5 + math.sin(a) * 0.33))
	end
	return out
end

function FightView:playGame(spec: any, fn: (any) -> ())
	local wide = self.wide
	local f = self:openMoment("BossGame", "all")
	f:SetAttribute("Game", spec.kind)
	local color = GAME_COLOR[spec.kind] or C.crimsonHi
	local Zt = Z + 7
	local stroke = f:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = color
		stroke.Transparency = 0.5
	end
	Kit.caps({ Name = "GameKicker", Text = "Boss moment" .. SEP .. "Phase " .. tostring(spec.phase or 2), FontFace = F.display, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 14), ZIndex = Zt, Parent = f })
	new("TextLabel", { Name = "GameTitle", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 36), FontFace = F.title, TextSize = if wide then 28 else 22, TextColor3 = C.text, Text = tostring(spec.title or "Boss moment"), ZIndex = Zt, Parent = f })
	local tip = new("TextLabel", { Name = "GameTip", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 68), Size = UDim2.new(1, -32, 0, 36), FontFace = F.uiBold, TextSize = if wide then 17 else 14, TextColor3 = C.text, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Text = tostring(spec.tip or ""), ZIndex = Zt, Parent = f })
	local timerBack = new("Frame", { Name = "GameTimer", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Position = UDim2.new(0, 24, 0, 110), Size = UDim2.new(1, -48, 0, 4), ZIndex = Zt, Parent = f }, { Kit.round() })
	local timer = new("Frame", { Name = "Left", BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = Zt + 1, Parent = timerBack }, { Kit.round() })
	local area = new("Frame", { Name = "Play", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 128), Size = UDim2.new(1, -32, 1, -172), ZIndex = Zt, Parent = f })
	local status = new("TextLabel", { Name = "GameStatus", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -32, 0, 24), FontFace = F.display, TextSize = 17, TextColor3 = C.sub, Text = "", ZIndex = Zt + 3, Parent = f })
	self.keyFns = {}
	local done = false
	local elapsed = 0
	local result: any = {}
	local function finish(timedOut: boolean)
		if done then
			return
		end
		done = true
		self.tapFn, self.releaseFn = nil, nil
		self.keyFns = {}
		result.timedOut = timedOut or nil
		result.left = math.max(0, math.floor((spec.time or 6) - elapsed))
		local s = FightTurns.scoreGame(spec, result)
		status.Text = if s.won then (if s.perfect then "PERFECT!" else "DONE!") elseif timedOut then "TIME'S UP" else "MISSED"
		status.TextColor3 = if s.won then C.good else C.crimsonHi
		if self.ctx and self.ctx.sound then
			pcall(self.ctx.sound, if s.won then "win" else "lose")
		end
		if s.won and not reduced() then
			Vfx.flash(self.root, color, 0.18)
		end
		task.delay(0.9, function()
			if self.momentFrame == f then
				self:endMoment()
				if not self.ended then
					self.busy = true
					self:showWaiting("...")
				end
			end
			fn(result)
		end)
	end

	if spec.kind == "struggle" then
		-- a meter you push with taps (or by holding)
		local need = math.max(1, spec.need or 18)
		result.taps = 0
		-- (in the middle of the play area, not stuck to its top)
		area = new("Frame", { Name = "Struggle", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.new(1, 0, 0, if wide then 180 else 188), ZIndex = Zt, Parent = area })
		local meterBack = new("Frame", { Name = "Meter", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.new(1, -20, 0, 30), ZIndex = Zt, Parent = area }, {
			Kit.corner(10),
			new("UIStroke", { Color = color, Thickness = 1.5, Transparency = 0.2 }),
		})
		local fill = new("Frame", { Name = "Push", BackgroundColor3 = C.accentHi, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ZIndex = Zt + 1, Parent = meterBack }, { Kit.corner(10) })
		Kit.caps({ Name = "You", Text = "You", FontFace = F.display, TextSize = 13, TextColor3 = C.accentHi, Position = UDim2.new(0, 10, 0, 46), Size = UDim2.new(0.5, -10, 0, 16), ZIndex = Zt, Parent = area })
		Kit.caps({ Name = "It", Text = "It", FontFace = F.display, TextSize = 13, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 46), Size = UDim2.new(0.5, -10, 0, 16), ZIndex = Zt, Parent = area })
		local holding, held = false, 0
		local function push()
			if done then
				return
			end
			result.taps = math.min((result.taps or 0) + 1, spec.maxTaps or 60)
			fill.Size = UDim2.fromScale(math.min(1, result.taps / need), 1)
			if result.taps >= need then
				finish(false)
			end
		end
		self.tapFn = function()
			holding = true
			push()
		end
		self.releaseFn = function()
			holding = false
		end
		local btn = Kit.button({ name = "PushButton", text = if self.keys then "Tap Space fast!" else "Tap fast!", style = "primary", size = UDim2.new(1, -20, 0, if wide then 64 else 72), position = UDim2.new(0.5, 0, 0, 78), anchor = Vector2.new(0.5, 0), textSize = 22, zIndex = Zt + 2, parent = area, onClick = function() end })
		btn.MouseButton1Down:Connect(function()
			holding = true
			push()
		end)
		btn.MouseButton1Up:Connect(function()
			holding = false
		end)
		btn.MouseLeave:Connect(function()
			holding = false
		end)
		new("TextLabel", { Name = "HoldTip", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if wide then 150 else 158), Size = UDim2.new(1, -20, 0, 18), FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, Text = "Or hold it down to push steadily.", ZIndex = Zt, Parent = area })
		task.spawn(function()
			while not done and self.root and alive(f) do
				local dt = step()
				if done or not self.root or not alive(f) then
					break -- (the moment went away while it waited)
				end
				elapsed += dt
				if holding then
					held += dt * HOLD_RATE
					while held >= 1 and not done do
						held -= 1
						push()
					end
				end
				timer.Size = UDim2.fromScale(math.max(0, 1 - elapsed / (spec.time or 4.5)), 1)
				if elapsed >= (spec.time or 4.5) then
					finish(true)
				end
			end
		end)
		return
	end

	-- the targets: points on the boss, runes in a circle, crystals around it
	local n = if spec.kind == "weakpoint" then (spec.points or 4) elseif spec.kind == "runes" then (spec.runes or 4) else (spec.count or 3)
	local spots = ringSpots(n)
	local bs = if wide then 76 else 62
	local targets = {}
	local onTarget: (number) -> () = function(_i) end
	for i = 1, n do
		local name = if spec.kind == "weakpoint" then "Point_" .. i elseif spec.kind == "runes" then "Rune_" .. i else "Crystal_" .. i
		local tColor = if spec.kind == "runes" then RUNE_COLORS[((i - 1) % #RUNE_COLORS) + 1] elseif spec.kind == "crystals" then C.strange else C.strokeHi
		local b = new("TextButton", {
			Name = name,
			AutoButtonColor = false,
			BackgroundColor3 = tColor:Lerp(BLACK, 0.55),
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(spots[i].X, spots[i].Y),
			Size = UDim2.fromOffset(bs, bs),
			Rotation = if spec.kind == "weakpoint" then 0 else 45,
			Text = "",
			ZIndex = Zt + 2,
			Parent = area,
		}, {
			if spec.kind == "weakpoint" then Kit.round() else Kit.corner(10),
			new("UIStroke", { Color = tColor, Thickness = 2.5, Transparency = 0.15 }),
		})
		local inner = new("Frame", { Name = "Core", BackgroundColor3 = tColor, BackgroundTransparency = 0.25, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.42, 0.42), ZIndex = Zt + 3, Parent = b }, {
			if spec.kind == "weakpoint" then Kit.round() else Kit.corner(5),
		})
		if self.keys then
			local cap = Keys.cap(tostring(i))
			cap.AnchorPoint = Vector2.new(0.5, 0.5)
			cap.Position = UDim2.new(0.5, 0, 0.5, 0)
			cap.Rotation = -b.Rotation
			cap.Parent = b
			Kit.raise(cap, Zt + 4)
		end
		local idx = i
		b.Activated:Connect(function()
			onTarget(idx)
		end)
		self.keyFns[i] = function()
			onTarget(idx)
		end
		targets[i] = { button = b, core = inner, color = tColor, stroke = b:FindFirstChildOfClass("UIStroke") }
	end
	if GuiService and UserInputService.GamepadEnabled and targets[1] then
		pcall(function()
			GuiService.SelectedObject = targets[1].button
		end)
	end
	local function lightUp(i: number, on: boolean, c: Color3?)
		local t = targets[i]
		if not t then
			return
		end
		-- (one obvious target: the lit one is bright and white-edged, the rest stay faint)
		local faint = spec.kind ~= "crystals"
		t.button.BackgroundColor3 = if on then (c or t.color) else t.color:Lerp(BLACK, if faint then 0.72 else 0.55)
		t.button.BackgroundTransparency = if on or not faint then 0 else 0.35
		t.core.BackgroundTransparency = if on then 0 elseif faint then 0.6 else 0.25
		if t.stroke then
			t.stroke.Color = if on then WHITE else t.color
			t.stroke.Thickness = if on then 4 else 2
			t.stroke.Transparency = if on then 0 elseif faint then 0.55 else 0.15
		end
		if on and not reduced() then
			local sc = t.button:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = t.button })
			sc.Scale = 1.18
			Kit.tween(sc, 0.2, { Scale = 1 })
		end
	end
	for i = 1, n do
		lightUp(i, false)
	end
	local total = spec.time or 8

	if spec.kind == "weakpoint" then
		-- one spot glows a round at a time: tap it before it moves
		result.hits, result.mistakes = 0, 0
		local round, roundAt, lit = 1, 0, nil
		local window = spec.window or 2.2
		local glows = spec.glows or { 1, 2, 3 }
		local function nextRound()
			if lit then
				lightUp(lit, false)
			end
			if round > (spec.rounds or #glows) then
				finish(false)
				return
			end
			lit = glows[round]
			roundAt = elapsed
			lightUp(lit, true, C.money)
			status.Text = string.format("%d / %d", round, spec.rounds or #glows)
			status.TextColor3 = C.sub
		end
		onTarget = function(i)
			if done or not lit then
				return
			end
			if i == lit then
				result.hits += 1
				if self.ctx and self.ctx.sound then
					pcall(self.ctx.sound, "hit")
				end
				round += 1
				nextRound()
			else
				result.mistakes += 1
				if not reduced() then
					Kit.shake(targets[i].button, 4, 0.15)
				end
			end
		end
		nextRound()
		task.spawn(function()
			while not done and self.root and alive(f) do
				elapsed += step()
				if done or not self.root or not alive(f) then
					break -- (the moment went away while it waited)
				end
				timer.Size = UDim2.fromScale(math.max(0, 1 - elapsed / total), 1)
				if elapsed - roundAt >= window and not done then
					round += 1
					nextRound()
				end
				if elapsed >= total then
					finish(true)
				end
			end
		end)
	elseif spec.kind == "runes" then
		-- watch the order, then tap it back
		result.order, result.mistakes = {}, 0
		local order = spec.order or { 1, 2, 3, 4 }
		local watching = true
		status.Text = "WATCH..."
		onTarget = function(i)
			if done or watching then
				return
			end
			local want = order[#result.order + 1]
			if i == want then
				table.insert(result.order, i)
				lightUp(i, true)
				task.delay(0.25, function()
					lightUp(i, false)
				end)
				status.Text = string.format("%d / %d", #result.order, #order)
				if #result.order >= #order then
					finish(false)
				end
			else
				-- a wrong rune: start the order again
				result.mistakes += 1
				result.order = {}
				status.Text = "WRONG ONE! FROM THE START"
				status.TextColor3 = C.crimsonHi
				if not reduced() then
					Kit.shake(targets[i].button, 4, 0.15)
				end
			end
		end
		task.spawn(function()
			local each = math.max(0.3, ((spec.show or 3) - 0.6) / math.max(1, #order))
			for _, i in order do
				if done or not self.root then
					return
				end
				lightUp(i, true)
				local t0 = 0
				while t0 < each * 0.75 and not done do
					local dt = step()
					t0 += dt
					elapsed += dt
				end
				if done or not self.root or not alive(f) then
					return -- (the moment went away while it showed the order)
				end
				lightUp(i, false)
				while t0 < each and not done do
					local dt = step()
					t0 += dt
					elapsed += dt
				end
			end
			if done or not self.root or not alive(f) then
				return
			end
			watching = false
			status.Text = "YOUR TURN!"
			status.TextColor3 = C.accentHi
			while not done and self.root and alive(f) do
				elapsed += step()
				if done or not self.root or not alive(f) then
					break -- (the moment went away while it waited)
				end
				timer.Size = UDim2.fromScale(math.max(0, 1 - elapsed / total), 1)
				if elapsed >= total then
					finish(true)
				end
			end
		end)
	else
		-- crystals: a few taps each breaks them
		result.broken = 0
		local hp = {}
		for i = 1, n do
			hp[i] = spec.hits or 3
		end
		status.Text = string.format("0 / %d", n)
		onTarget = function(i)
			if done or hp[i] <= 0 then
				return
			end
			hp[i] -= 1
			local t = targets[i]
			t.core.Size = UDim2.fromScale(0.42 * hp[i] / (spec.hits or 3) + 0.08, 0.42 * hp[i] / (spec.hits or 3) + 0.08)
			if self.ctx and self.ctx.sound then
				pcall(self.ctx.sound, "hit")
			end
			if hp[i] <= 0 then
				result.broken += 1
				t.button.BackgroundTransparency = 0.8
				if t.stroke then
					t.stroke.Transparency = 0.8
				end
				t.core.Visible = false
				status.Text = string.format("%d / %d", result.broken, n)
				if result.broken >= n then
					finish(false)
				end
			end
		end
		task.spawn(function()
			while not done and self.root and alive(f) do
				elapsed += step()
				if done or not self.root or not alive(f) then
					break -- (the moment went away while it waited)
				end
				timer.Size = UDim2.fromScale(math.max(0, 1 - elapsed / total), 1)
				if elapsed >= total then
					finish(true)
				end
			end
		end)
	end
	local _ = tip
end

-- THE FINISHING MOVE: three quick rings, then the blow (for show: the fight is already won)
function FightView:finisher(fn: ((string) -> ())?)
	local f = self:openMoment("Finisher", "all")
	f.BackgroundTransparency = 0.55
	local Zt = Z + 7
	local wide = self.wide
	Kit.caps({ Name = "FinishKicker", Text = "It's staggering", FontFace = F.display, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 14), ZIndex = Zt, Parent = f })
	local title = new("TextLabel", { Name = "FinishTitle", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 40), FontFace = F.title, TextSize = if wide then 34 else 28, TextColor3 = C.accentHi, Text = "FINISH IT!", ZIndex = Zt, Parent = f })
	new("TextLabel", { Name = "FinishTip", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 74), Size = UDim2.new(1, -32, 0, 20), FontFace = F.uiBold, TextSize = if wide then 14 else 13, TextColor3 = C.text, Text = if self.keys then "Press Space as each ring closes!" else "Tap as each ring closes!", ZIndex = Zt, Parent = f })
	local status = new("TextLabel", { Name = "FinishGrade", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(1, -32, 0, 28), FontFace = F.display, TextSize = 22, TextColor3 = C.text, Text = "", ZIndex = Zt, Parent = f })
	local size = if wide then 110 else 90
	local spots = { Vector2.new(0.3, 0.45), Vector2.new(0.7, 0.55), Vector2.new(0.5, 0.7) }
	local score, done = 0, false
	local current = nil
	tapArea(f, Zt + 5, function()
		if self.tapFn then
			self.tapFn()
		end
	end)
	local function blow(total: number)
		done = true
		self.tapFn = nil
		local word = if total >= 2.6 then "PERFECT FINISH!" elseif total >= 1.5 then "GREAT FINISH!" else "FINISHED!"
		title.Text = "FINISHING BLOW"
		status.Text = word
		status.TextColor3 = C.accentHi
		-- the camera pushes in on the foe, the screen goes white, the stage shakes
		local arena = self.arena
		if arena and not reduced() then
			pcall(arena.push, arena, "boss", 0.35, 0.5)
		end
		if arena and self.myKey then
			pcall(arena.strike, arena, self.myKey, "boss", { heavy = true, crit = true })
		end
		Vfx.flash(self.root, WHITE, if reduced() then 0.2 else 0.6)
		if not reduced() then
			Vfx.speedLines(self.root, C.accentHi)
			if not arena then
				Kit.shake(self.root, 14, 0.35)
			end
		end
		Vfx.impact(self.root, self:at("boss", Vector2.new(0.5, 0.45)), { heavy = true, color = C.accentHi })
		if self.ctx and self.ctx.sound then
			pcall(self.ctx.sound, "win")
		end
		task.wait(1.1)
		if fn then
			fn(word)
		end
	end
	for i = 1, 3 do
		if not self.root then
			return
		end
		local ring = new("Frame", { Name = "FinishRing", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(spots[i].X, spots[i].Y), Size = UDim2.fromOffset(size * 2.6, size * 2.6), ZIndex = Zt + 1, Parent = f }, {
			Kit.round(),
			new("UIStroke", { Color = WHITE, Thickness = 4, Transparency = 0.1 }),
		})
		local target = new("Frame", { Name = "FinishTarget", BackgroundColor3 = C.accent, BackgroundTransparency = 0.6, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(spots[i].X, spots[i].Y), Size = UDim2.fromOffset(size, size), ZIndex = Zt, Parent = f }, {
			Kit.round(),
			new("UIStroke", { Color = C.accentHi, Thickness = 3 }),
		})
		local t, got = 0, nil
		local close = 0.75
		current = function()
			if got == nil then
				got = FightTurns.braceAt((t - close) * 1.4)
			end
		end
		self.tapFn = current
		while got == nil and t < close + 0.5 and self.root and alive(ring) do
			t += step()
			if not alive(ring) then
				break -- (the screen closed while it waited)
			end
			local k = math.max(0.4, 2.6 - 1.6 * (t / close))
			ring.Size = UDim2.fromOffset(size * k, size * k)
		end
		if not self.root or not alive(f) then
			return
		end
		got = got or 0
		score += got
		ring:Destroy()
		target.BackgroundTransparency = if got > 0.5 then 0.1 else 0.75
		status.Text = if got >= 1 then "PERFECT!" elseif got > 0.5 then "GOOD!" elseif got > 0 then "OK" else "MISSED"
		status.TextColor3 = if got > 0.5 then C.good else C.sub
		if got > 0.5 then
			Vfx.burst(self.root, Vector2.new(0.5, 0.5), C.accentHi, 8, 60)
		end
		task.wait(0.15)
	end
	local _ = done
	blow(score)
end

-- (BitLeveling) the boss brought down, filmed in its Gate (UI/FightCine): the party's blows, your
-- finishing strike, GATE CLEARED (quick, with no finishing move: its fall and the clear). The
-- fight screen steps aside while it plays.
local cineMod: any = nil
function FightView:filmClear(word: string?)
	if cineMod == nil then
		local ok, m = pcall(function()
			return require(script.Parent:FindFirstChild("FightCine") :: any)
		end)
		cineMod = if ok and m then m else false
	end
	local root = self.root
	local view = self.view
	if not cineMod or not root or type(view) ~= "table" or type(view.boss) ~= "table" then
		return
	end
	local ok, on = pcall(cineMod.enabled, self.ctx)
	if not ok or not on then
		return
	end
	root.Visible = false
	pcall(cineMod.finisher, self.ctx, root.Parent, { boss = view.boss, fighters = view.fighters, grade = word, quick = word == nil })
	if self.root == root then
		root.Visible = true
	end
end

-- ── THE END ─────────────────────────────────────────────────────────────────
function FightView:done(done)
	if not self.root then
		return
	end
	local battle = self.kind == "battle"
	-- the last turn, on the screen first
	if battle then
		local last = done and done.last
		if last and self.view and last.turn ~= (self.view.last and self.view.last.turn) then
			if last.bossHp and last.bossMaxHp then
				self:setTop(self.foeName.Text, self.foeTitle.Text, last.bossHp, last.bossMaxHp, nil)
			end
			self:turnFx(last, self.view)
		end
		if done and done.log then
			self:setLog(done.log)
		end
	elseif done and done.me then
		local prev = self.view
		self.view = done
		self:setDuel(done)
		if prev and done.last and done.turn ~= prev.turn then
			self:turnFx(done.last, done)
		end
	end
	self.ended = true
	self:closePanel()
	if self.momentFrame then
		self:endMoment()
	end
	clear(self.moves)
	self.waiting.Visible = false
	self.keyFns = {}
	local outcome = if battle then (done and done.outcome or "lost") else (if done and done.won then "won" elseif done and done.abandoned then "fled" else "lost")
	if battle and outcome == "won" and done and done.finisher then
		task.wait(0.8)
		if not self.root then
			return
		end
		local word = nil
		self:finisher(function(w)
			word = w
		end)
		if self.momentFrame then
			self:endMoment()
		end
		self:filmClear(word or "FINISHED!")
	elseif battle and outcome == "won" then
		task.wait(0.8)
		self:filmClear(nil)
	end
	if not self.root then
		return
	end
	if self.arena then
		local foe = if battle then "boss" else (self.view and self.view.them and self.view.them.key)
		if outcome == "won" and foe then
			pcall(self.arena.down, self.arena, foe)
			if self.myKey then
				task.delay(0.6, function()
					if self.arena and self.myKey then
						pcall(self.arena.victory, self.arena, self.myKey, C.accentHi)
					end
				end)
			end
		elseif outcome == "lost" and self.myKey then
			pcall(self.arena.down, self.arena, self.myKey)
		end
	end
	if outcome == "won" then
		Vfx.confetti(self.root, C.accentHi)
	end
	-- the end card, where the moves were: the word, who, how long, CONTINUE
	local f = self:openMoment("End", "all")
	f.BackgroundTransparency = 0.45
	local word, color, kick
	if battle then
		word = if outcome == "won" then "BOSS DEFEATED" elseif outcome == "fled" then "YOU GOT OUT" else "DEFEATED"
		kick = if outcome == "won" then "The Gate's boss falls" elseif outcome == "fled" then "You left the fight alive" else "The boss stands"
	else
		word = if outcome == "won" then "YOU WON" elseif outcome == "fled" then "DUEL OVER" else "YOU LOST"
		kick = if done and done.outcome == "yield" then (if outcome == "won" then "They gave up" else "You gave up") else "Good fight"
	end
	color = if outcome == "won" then C.accent elseif outcome == "fled" then C.accentHi else C.crimsonHi
	local card = new("Frame", { Name = "EndCard", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.new(1, -24, 0, 220), BackgroundColor3 = C.panel, BorderSizePixel = 0, ZIndex = Z + 8, Parent = f }, {
		new("UISizeConstraint", { MaxSize = Vector2.new(520, 220) }),
		Kit.corner(12),
		Kit.stroke(color, 1, 0.5),
	})
	Kit.caps({ Name = "Kicker", Text = kick, FontFace = F.display, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 14), ZIndex = Z + 9, Parent = card })
	local wl = fitLine({ Name = "Word", Text = word, FontFace = F.title, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(16, 42), Size = UDim2.new(1, -32, 0, 50), ZIndex = Z + 9, Parent = card }, 44)
	local _ = wl
	local who = if battle then tostring(done and done.boss or self.foeName.Text) else tostring(self.foeName.Text)
	new("TextLabel", { Name = "Who", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 96), Size = UDim2.new(1, 0, 0, 22), FontFace = F.uiBold, TextSize = 17, TextColor3 = C.text, Text = who, ZIndex = Z + 9, Parent = card })
	local turns = self.view and self.view.turn
	Kit.caps({ Name = "Turns", Text = if turns then "In " .. tostring(turns) .. (if turns == 1 then " turn" else " turns") else "", FontFace = F.display, TextSize = 12, TextColor3 = C.faint, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 122), Size = UDim2.new(1, 0, 0, 14), ZIndex = Z + 9, Parent = card })
	local closed = false
	local btn = Kit.button({ name = "Continue", text = "Continue", style = "primary", size = UDim2.fromOffset(220, 48), position = UDim2.new(0.5, 0, 1, -20), anchor = Vector2.new(0.5, 1), zIndex = Z + 10, parent = card, onClick = function()
		closed = true
	end })
	self.keyFns = { function()
		closed = true
	end }
	self.tapFn = function()
		closed = true
	end
	if GuiService and UserInputService.GamepadEnabled then
		pcall(function()
			GuiService.SelectedObject = btn
		end)
	end
	if not reduced() then
		local s = new("UIScale", { Scale = 0.85, Parent = card })
		Kit.tween(s, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	local t = 0
	while not closed and t < 8 do
		t += step()
	end
	self:close()
end

function FightView:close()
	if self.keyConn then
		self.keyConn:Disconnect()
		self.keyConn = nil
	end
	if self.keyEnd then
		self.keyEnd:Disconnect()
		self.keyEnd = nil
	end
	self.tapFn, self.releaseFn = nil, nil
	if self.arena then
		local arena = self.arena
		self.arena = nil
		pcall(arena.close, arena)
	end
	if self.root then
		self.root:Destroy()
		self.root = nil
		if self.handlers.onClose then
			self.handlers.onClose()
		end
	end
end

return FightView
