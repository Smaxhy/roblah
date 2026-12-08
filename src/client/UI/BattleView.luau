--[[
	BATTLE VIEW (v0.16): the full-screen turn-based fight against a big boss (Engine/Battle.luau).

		local bv = BattleView.open(ctx, layer, { onAct = fn(action, approach), onGo = fn(), onClose = fn() })
		bv:set(view)      -- the fight as the server sees it (Battle.view)
		bv:done(done)     -- the end: { outcome = "won" | "lost" | "fled", boss }
		bv:close()

	Shows the boss (figure, Health with phase marks, the move it's about to make and who it's
	aimed at), every fighter (Health, chosen, guarding, down), your moves for this turn (each
	way of fighting with its odds and damage, Guard, Patch up, Get out), and a log of the turns.
	With friends, it says who the turn is waiting on, and lets you go ahead after a while.
]]

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local AvatarView = require(script.Parent.AvatarView)
local Vfx = require(script.Parent.Vfx)
-- (v0.18) the fight on the real 3D stage, with real effects (the figure box stays as the fallback)
local Arena = require(script.Parent.Arena)
local Stage = require(script.Parent.Stage)
local HunterUi = require(script.Parent.HunterUi)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local CreatureView = nil
do
	local ok, mod = pcall(function()
		return require(script.Parent:FindFirstChild("CreatureView"))
	end)
	if ok then
		CreatureView = mod
	end
end

local BattleView = {}
BattleView.__index = BattleView

local TONE = {
	good = C.good,
	danger = C.crimsonHi,
	muted = C.faint,
	voice = C.accentHi,
}

local function pct(x: number?): string
	if not x then
		return ""
	end
	return tostring(math.floor(x * 100 + 0.5)) .. "%"
end

local function bar(parent: Instance, z: number, color: Color3, height: number)
	local back = new("Frame", { Name = "Bar", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, height), ZIndex = z, Parent = parent }, { Kit.corner(3), Kit.stroke(C.stroke, 1, 0.3) })
	local fill = new("Frame", { Name = "Fill", BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z + 1, Parent = back }, { Kit.corner(3) })
	local ghost = new("Frame", { Name = "Ghost", BackgroundColor3 = Color3.fromRGB(255, 240, 220), BackgroundTransparency = 0.4, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = back }, { Kit.corner(3) })
	if Theme.flags.glow then
		-- (Hunter style) the bar is lit: a bright top edge fading down, a soft outline in its color
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.35), color:Lerp(Color3.new(0, 0, 0), 0.25)), Parent = fill })
		local st = back:FindFirstChildOfClass("UIStroke")
		if st then
			st.Color = color
			st.Transparency = 0.55
		end
	end
	return back, fill, ghost
end

-- (Hunter style) a boss's Gate: its rank from its foe ("gate_c") or its title ("Boss of a C-rank
-- Gate"), and whether it's a Red Gate's
local function bossGate(boss: any): (number?, string?)
	local title = tostring(boss.title or "")
	local enemyId = type(boss.enemy) == "table" and (boss.enemy.id or boss.enemy.key) or nil
	local letter = string.match(title, "(%a)%-rank") or (type(enemyId) == "string" and string.match(enemyId, "^gate_(%a)$")) or nil
	local rank = letter and Theme.rankIndex(string.upper(letter)) or nil
	local kind = if string.find(string.lower(title), "red gate", 1, true) then "red" else nil
	return rank, kind
end

-- ── THE HUNTER LAYOUT (Theme.style "hunter") ────────────────────────────────
-- A boss frame across the top (its Gate, its name, a segmented Health bar with its phases), the
-- stage in the middle with the boss's next move and the log on the right, your party in a row of
-- cards (YOU, ALLY, friends), and the moves as lit cards in a panel along the bottom.
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)


-- a small rounded tag: "YOU", "ALLY", "14 POWER"
local function pill(parent: Instance, text: string, color: Color3, order: number, z: number, filled: boolean?): TextLabel
	return new("TextLabel", {
		Name = "Pill",
		BackgroundColor3 = if filled then color else color:Lerp(BLACK, 0.72),
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(0, 18),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = string.upper(text),
		FontFace = F.display,
		TextSize = 10,
		TextColor3 = if filled then C.onAccent or BLACK else color:Lerp(WHITE, 0.25),
		LayoutOrder = order,
		ZIndex = z,
		Parent = parent,
	}, {
		new("UICorner", { CornerRadius = UDim.new(1, 0) }),
		new("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }),
		new("UIStroke", { Color = color, Thickness = 1, Transparency = if filled then 1 else 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
end

local function hunterBar(parent: Instance, z: number, color: Color3, height: number, ticks: boolean?)
	return HunterUi.healthBar(parent, z, color, height, ticks)
end

local function hunterHpColor(share: number): Color3
	if share > 0.5 then
		return C.good
	elseif share > 0.25 then
		return C.money
	end
	return C.crimsonHi
end


local function buildHunter(self, root: Frame, wide: boolean)
	local Z = self.Z
	local pad = if wide then 24 else 12
	local topInset = 46
	self.pad, self.topInset = pad, topInset
	root.BackgroundColor3 = Color3.fromRGB(6, 7, 14)
	local grad = root:FindFirstChildOfClass("UIGradient")
	if grad then
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(40, 12, 30)),
			ColorSequenceKeypoint.new(0.45, Color3.fromRGB(12, 12, 28)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(4, 6, 14)),
		})
	end

	-- ── the boss frame ──
	local headerH = if wide then 108 else 100
	local header = new("Frame", {
		Name = "Top",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, topInset + 6),
		Size = if wide then UDim2.new(0.66, 0, 0, headerH) else UDim2.new(1, -pad * 2, 0, headerH),
		ZIndex = Z + 1,
		Parent = root,
	}, { new("UISizeConstraint", { MaxSize = Vector2.new(1040, headerH) }) })
	self.header = header
	local badge = if wide then 58 else 46
	local nameX = badge + 12
	self.gateSlot = new("Frame", { Name = "GateSlot", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 2), Size = UDim2.fromOffset(badge, badge), ZIndex = Z + 2, Parent = header })
	self.kicker = Kit.caps({ Name = "Kicker", Text = "Boss battle", TextColor3 = C.crimsonHi, FontFace = F.display, Position = UDim2.fromOffset(nameX, 2), Size = UDim2.new(1, -nameX - (if wide then 150 else 0), 0, 14), TextSize = if wide then 11 else 10, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = Z + 2, Parent = header })
	self.bossName = new("TextLabel", {
		Name = "BossName",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(nameX, 15),
		Size = UDim2.new(1, -nameX - (if wide then 150 else 0), 0, if wide then 36 else 28),
		FontFace = F.title,
		TextSize = if wide then 34 else 25,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "",
		ZIndex = Z + 2,
		Parent = header,
	})
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(196, 206, 232)), Parent = self.bossName })
	self.bossTitle = Kit.caps({ Name = "BossTitle", Text = "", Position = UDim2.fromOffset(nameX, if wide then 52 else 44), Size = UDim2.new(1, -nameX - 120, 0, 14), TextSize = if wide then 11 else 10, FontFace = F.display, TextColor3 = C.sub, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = Z + 2, Parent = header })
	local barY = if wide then 72 else 64
	local barH = if wide then 18 else 14
	-- the numbers: right of the name (on a phone, the phase goes under the bar)
	self.phaseText = Kit.caps({ Name = "PhaseText", Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, if wide then 24 else barY + barH + 4), Size = UDim2.fromOffset(150, 14), TextSize = if wide then 11 else 10, FontFace = F.display, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = Z + 2, Parent = header })
	self.hpText = new("TextLabel", { Name = "HpText", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, if wide then 40 else 41), Size = UDim2.fromOffset(if wide then 160 else 116, 20), FontFace = F.mono, TextSize = if wide then 17 else 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Right, Text = "", ZIndex = Z + 3, Parent = header })
	local hpHolder = new("Frame", { Name = "Hp", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, barY), Size = UDim2.new(1, 0, 0, barH), ZIndex = Z + 2, Parent = header })
	local hpBack, hpFill, hpGhost = hunterBar(hpHolder, Z + 2, C.crimson, barH, true)
	HunterUi.glow(hpBack, C.crimson, 0.1)
	self.hpFill, self.hpGhost, self.hpHolder = hpFill, hpGhost, hpHolder
	self.marks = {}

	-- ── the bottom: your party, then your moves ──
	local cols = if wide then 4 else 2
	local rows = if wide then 2 else 4
	local cellH = if wide then 66 else 54
	local gap = if wide then 8 else 6
	local movesH = rows * cellH + (rows - 1) * gap + 20
	local partyH = if wide then 72 else 62
	self.cols = cols
	local moves = new("Frame", {
		Name = "Moves",
		BackgroundColor3 = C.panel,
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, pad, 1, -pad),
		Size = UDim2.new(1, -pad * 2, 0, movesH),
		ZIndex = Z + 1,
		Parent = root,
	}, {
		Kit.corner(12),
		Kit.stroke(C.accent, 1.2, 0.6),
		Kit.gradient(WHITE, Color3.fromRGB(170, 178, 204), 90),
		Kit.padding(10),
	})
	self.grid = new("UIGridLayout", { CellSize = UDim2.new(1 / cols, -math.ceil(gap * (cols - 1) / cols), 0, cellH), CellPadding = UDim2.fromOffset(gap, gap), SortOrder = Enum.SortOrder.LayoutOrder, Parent = moves })
	self.moves = moves
	self.movesH = movesH
	self.lay = { cellH = cellH, gap = gap, partyH = partyH, headerH = headerH, rows = rows }
	local partyY = movesH + pad + 10 + partyH
	local fightersRow = new("ScrollingFrame", {
		Name = "Fighters",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, pad, 1, -(movesH + pad + 10)),
		Size = UDim2.new(1, -pad * 2, 0, partyH),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 0,
		ZIndex = Z + 1,
		Parent = root,
	})
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, if wide then 10 else 8), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = fightersRow })
	self.fightersRow = fightersRow
	self.waiting = new("TextLabel", { Name = "Waiting", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -(pad + movesH / 2)), Size = UDim2.new(1, -pad * 4, 0, 24), FontFace = F.uiMedium, TextSize = 15, TextColor3 = C.sub, Text = "", Visible = false, ZIndex = Z + 3, Parent = root })

	-- ── the middle: the stage on the left, the next move and the log on the right ──
	local midTop = topInset + 6 + headerH + 8
	local midBottom = partyY + 10
	self.midTop, self.midBottom = midTop, midBottom
	self.teleH = if wide then 156 else 118
	local tele = new("Frame", {
		Name = "Telegraph",
		BackgroundColor3 = Color3.fromRGB(30, 12, 24),
		BorderSizePixel = 0,
		ZIndex = Z + 1,
		Parent = root,
	}, {
		Kit.corner(12),
		new("UIStroke", { Color = C.crimson, Thickness = 1.5, Transparency = 0.15 }),
		Kit.gradient(WHITE, Color3.fromRGB(150, 140, 168), 90),
	})
	local logBox = new("Frame", { Name = "Log", BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.12, BorderSizePixel = 0, ZIndex = Z + 1, Parent = root }, {
		Kit.corner(12),
		Kit.stroke(C.accent, 1, 0.7),
	})
	local figureBox = new("Frame", { Name = "Figure", BackgroundTransparency = 1, ZIndex = Z + 1, Parent = root })
	local teleH = if wide then 156 else 118
	if wide then
		tele.Position = UDim2.new(0.68, 0, 0, midTop)
		tele.Size = UDim2.new(0.32, -pad, 0, teleH)
		logBox.Position = UDim2.new(0.68, 0, 0, midTop + teleH + 10)
		logBox.Size = UDim2.new(0.32, -pad, 1, -(midTop + teleH + 10) - midBottom)
		figureBox.Position = UDim2.new(0, pad, 0, midTop)
		figureBox.Size = UDim2.new(0.68, -pad * 2, 1, -midTop - midBottom)
	else
		tele.Position = UDim2.new(0, pad, 0, midTop)
		tele.Size = UDim2.new(1, -pad * 2, 0, teleH)
		local y = midTop + teleH + 8
		figureBox.Position = UDim2.new(0, pad, 0, y)
		figureBox.Size = UDim2.new(0.44, -pad, 1, -y - midBottom)
		logBox.Position = UDim2.new(0.44, 4, 0, y)
		logBox.Size = UDim2.new(0.56, -pad - 4, 1, -y - midBottom)
	end
	self.figureBox = figureBox

	-- the telegraph: a warning stripe, what's coming, and at whom
	-- a line of red light along its top edge, brighter for a heavy blow
	local stripe = new("Frame", { Name = "Edge", BackgroundColor3 = C.crimsonHi, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(1, -24, 0, 2), ZIndex = Z + 3, Parent = tele }, {
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }),
	})
	self.teleStripe = stripe
	local warn = new("Frame", { Name = "Warn", BackgroundColor3 = C.crimson, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(22, 25), Size = UDim2.fromOffset(15, 15), Rotation = 45, ZIndex = Z + 3, Parent = tele }, {
		new("UICorner", { CornerRadius = UDim.new(0, 3) }),
		new("UIStroke", { Color = C.crimsonHi, Thickness = 1, Transparency = 0.2 }),
	})
	local _ = warn
	new("TextLabel", { Name = "WarnMark", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(22, 25), Size = UDim2.fromOffset(16, 16), Text = "!", FontFace = F.title, TextSize = 12, TextColor3 = WHITE, ZIndex = Z + 4, Parent = tele })
	self.teleKicker = Kit.caps({ Name = "TeleKicker", Text = "Incoming", FontFace = F.display, Position = UDim2.fromOffset(38, 18), Size = UDim2.new(1, -50, 0, 14), TextColor3 = C.crimsonHi, TextSize = 11, ZIndex = Z + 2, Parent = tele })
	self.teleName = new("TextLabel", { Name = "TeleName", BackgroundTransparency = 1, Position = UDim2.fromOffset(14, if wide then 38 else 34), Size = UDim2.new(1, -28, 0, if wide then 28 else 24), FontFace = F.title, TextSize = if wide then 24 else 20, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = "", ZIndex = Z + 2, Parent = tele })
	self.teleText = new("TextLabel", { Name = "TeleText", BackgroundTransparency = 1, Position = UDim2.fromOffset(14, if wide then 68 else 58), Size = UDim2.new(1, -28, 0, if wide then 40 else 30), FontFace = F.serifItalic, TextSize = if wide then 13 else 12, TextWrapped = true, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "", ZIndex = Z + 2, Parent = tele })
	self.teleTarget = new("Frame", { Name = "TeleTarget", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -12), Size = UDim2.new(1, -28, 0, 18), ZIndex = Z + 2, Parent = tele }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }),
	})
	self.teleGlow = HunterUi.glow(tele, C.crimson, 0.12)
	self.tele = tele

	-- the log: what happened, newest at the bottom
	Kit.caps({ Name = "LogTitle", Text = "Battle log", FontFace = F.display, Position = UDim2.fromOffset(12, 9), Size = UDim2.new(1, -24, 0, 14), TextSize = 11, TextColor3 = C.accentHi, ZIndex = Z + 2, Parent = logBox })
	new("Frame", { Name = "Rule", BackgroundColor3 = C.accent, BackgroundTransparency = 0.75, BorderSizePixel = 0, Position = UDim2.fromOffset(12, 28), Size = UDim2.new(1, -24, 0, 1), ZIndex = Z + 2, Parent = logBox })
	local lines = new("Frame", { Name = "Lines", BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(12, 34), Size = UDim2.new(1, -24, 1, -42), ZIndex = Z + 2, Parent = logBox }, {
		new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Bottom }),
	})
	-- what scrolls off the top fades out under a veil the log's own color
	new("Frame", { Name = "Fade", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 0, 22), ZIndex = Z + 5, Parent = logBox }, {
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }) }),
	})
	self.logBox = logBox
	self.logLines = lines

	-- it comes in: the boss frame drops, the bottom rises
	header.Position = UDim2.new(0.5, 0, 0, topInset - 24)
	Kit.tween(header, 0.35, { Position = UDim2.new(0.5, 0, 0, topInset + 6) }, Enum.EasingStyle.Quint)
	moves.Position = UDim2.new(0, pad, 1, -pad + 40)
	Kit.tween(moves, 0.4, { Position = UDim2.new(0, pad, 1, -pad) }, Enum.EasingStyle.Quint)

	-- keys 1-9 take the moves on a keyboard
	local okU, UIS = pcall(function()
		return game:GetService("UserInputService")
	end)
	if okU and UIS and UIS.KeyboardEnabled then
		self.keys = true
		self.keyConn = UIS.InputBegan:Connect(function(input, processed)
			if processed or not self.root then
				return
			end
			local n = input.KeyCode.Value - Enum.KeyCode.One.Value + 1
			if n >= 1 and n <= 9 and self.moveFns and self.moveFns[n] then
				self.moveFns[n]()
			end
		end)
	end
end

-- the Hunter layout fits the moves panel to the moves there are (rows of them), and the rest
-- of the screen to that
function BattleView:hunterRows(n: number)
	local lay = self.lay
	local rows = math.clamp(math.ceil(math.max(1, n) / self.cols), 1, 4)
	if rows == lay.rows and self.laidOut then
		return
	end
	self.laidOut = true
	lay.rows = rows
	local pad, wide = self.pad, self.wide
	local movesH = rows * lay.cellH + (rows - 1) * lay.gap + 20
	self.movesH = movesH
	self.moves.Size = UDim2.new(1, -pad * 2, 0, movesH)
	self.fightersRow.Position = UDim2.new(0, pad, 1, -(movesH + pad + 10))
	self.waiting.Position = UDim2.new(0.5, 0, 1, -(pad + movesH / 2))
	local midTop = self.midTop
	local midBottom = movesH + pad + 10 + lay.partyH + 10
	self.midBottom = midBottom
	local teleH = self.teleH
	if wide then
		self.logBox.Size = UDim2.new(0.32, -pad, 1, -(midTop + teleH + 10) - midBottom)
		self.figureBox.Size = UDim2.new(0.68, -pad * 2, 1, -midTop - midBottom)
	else
		local y = midTop + teleH + 8
		self.figureBox.Size = UDim2.new(0.44, -pad, 1, -y - midBottom)
		self.logBox.Size = UDim2.new(0.56, -pad - 4, 1, -y - midBottom)
	end
end

-- one of your party on the Hunter layout: their mark, name, tag, what they're doing, Health
function BattleView:hunterFighter(f, order: number)
	local Z = self.Z + 2
	local wide = self.wide
	local w, h = if wide then 228 else 178, if wide then 68 else 58
	local tone = if f.down or f.fled then C.faint elseif f.targeted then C.crimsonHi elseif f.me then C.accent elseif f.ally then C.good else C.strokeHi
	local card = new("Frame", {
		Name = "Fighter_" .. tostring(f.key),
		BackgroundColor3 = if f.targeted and not f.down then Color3.fromRGB(40, 16, 30) else C.panelHi,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(w, h),
		LayoutOrder = order,
		ZIndex = Z,
		Parent = self.fightersRow,
	}, {
		Kit.corner(10),
		new("UIStroke", { Color = tone, Thickness = if f.targeted and not f.down then 2 else 1.2, Transparency = if f.targeted or f.me then 0.05 else 0.45 }),
		Kit.gradient(WHITE, Color3.fromRGB(160, 166, 192), 90),
	})
	if f.ally then
		card:SetAttribute("Ally", true)
	end
	local fade = if f.down or f.fled then 0.45 else 0
	-- the mark: an ally's class; yours, your class and rank
	local life = self.ctx and self.ctx.state and self.ctx.state.life
	local classId = if f.ally then f.class elseif f.me then HunterUi.lifeClass(life) else nil
	local rank = if f.ally then f.rank elseif f.me then HunterUi.lifeRank(life) else nil
	local bs = if wide then 42 else 36
	local markX = if wide then 10 else 8
	local mark: GuiObject
	if classId then
		mark = HunterUi.classBadge(classId, bs)
	elseif rank then
		mark = HunterUi.rankBadge(rank, bs)
	else
		mark = new("TextLabel", { BackgroundColor3 = C.panelLo, Size = UDim2.fromOffset(bs, bs), Text = string.upper(string.sub(tostring(f.name or "?"), 1, 1)), FontFace = F.title, TextSize = math.floor(bs * 0.45), TextColor3 = C.text }, { Kit.round(), Kit.stroke(tone, 1.2, 0.3) })
	end
	mark.AnchorPoint = Vector2.new(0, 0.5)
	mark.Position = UDim2.new(0, markX, 0.5, 0)
	mark.Parent = card
	Kit.raise(mark, Z + 1)
	if classId and rank then
		local rb = HunterUi.rankBadge(rank, if wide then 20 else 18)
		rb.AnchorPoint = Vector2.new(1, 1)
		rb.Position = UDim2.new(0, markX + bs + 4, 0.5, bs / 2 + 4)
		rb.Parent = card
		Kit.raise(rb, Z + 3)
	end
	local x = markX + bs + 10
	local name = if f.ally then (f.first or f.name) else f.name
	new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, if wide then 8 else 6), Size = UDim2.new(1, -x - (if wide then 52 else 44), 0, 18), FontFace = F.uiBold, TextSize = if wide then 14 else 13, TextColor3 = if f.me then C.accentHi else C.text, TextTransparency = fade, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = tostring(name or "?"), ZIndex = Z + 1, Parent = card })
	local tagBox = new("Frame", { Name = "Tag", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, if wide then 8 else 6), Size = UDim2.fromOffset(60, 18), ZIndex = Z + 1, Parent = card }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right }),
	})
	if f.me then
		pill(tagBox, "You", C.accent, 1, Z + 2, true)
	elseif f.ally then
		pill(tagBox, "Ally", C.good, 1, Z + 2)
	else
		pill(tagBox, "Party", C.strokeHi, 1, Z + 2)
	end
	local status = if f.down then "Down" elseif f.fled then "Out" elseif f.targeted then "Targeted" elseif f.steady then "Guarding" elseif f.ally then (if f.healed and f.healed > 0 then "Mending" else "Fighting") elseif f.acted then "Chosen" else "Choosing"
	Kit.caps({ Name = "Status", Text = status, FontFace = F.display, Position = UDim2.fromOffset(x, if wide then 27 else 24), Size = UDim2.new(1, -x - 8, 0, 12), TextSize = 10, TextColor3 = if f.targeted and not f.down then C.crimsonHi elseif f.down then C.faint else C.sub, ZIndex = Z + 1, Parent = card })
	local share = math.clamp((f.hp or 0) / math.max(1, f.maxHp or 100), 0, 1)
	local meter = HunterUi.bar(card, { name = "HpBar", color = if f.down then C.faint else hunterHpColor(share), value = share, height = 7, position = UDim2.fromOffset(x, h - (if wide then 17 else 15)), size = UDim2.new(1, -x - 48, 0, 7), zIndex = Z + 1 })
	local _ = meter
	new("TextLabel", { Name = "Hp", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, h - (if wide then 22 else 20)), Size = UDim2.fromOffset(40, 16), FontFace = F.mono, TextSize = 12, TextColor3 = C.text, TextTransparency = fade, TextXAlignment = Enum.TextXAlignment.Right, Text = tostring(math.floor(f.hp or 0)), ZIndex = Z + 1, Parent = card })
	if f.targeted and not f.down then
		HunterUi.glow(card, C.crimson, 0.16)
	elseif f.me then
		HunterUi.glow(card, C.accent, 0.08)
	end
	return card
end

-- one move on the Hunter layout (HunterUi.moveCard: a lit card with its mark, its name, what it
-- does, and its odds)
function BattleView:hunterMove(o, order: number, enabled: boolean, onClick)
	return HunterUi.moveCard(self.moves, o, order, { wide = self.wide, keys = self.keys, enabled = enabled, onClick = onClick, zIndex = self.Z + 2 })
end

-- the log on the Hunter layout: a dot in the line's tone, the words
function BattleView:hunterLog(log)
	local lines = self.logLines
	for _, c in lines:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local from = math.max(1, #log - (if self.wide then 9 else 7))
	for i = from, #log do
		local e = log[i]
		local color = TONE[e.tone or ""] or C.text
		local row = new("Frame", { Name = "Line", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = i, ZIndex = self.Z + 2, Parent = lines })
		new("Frame", { Name = "Dot", BackgroundColor3 = color, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 6), Size = UDim2.fromOffset(5, 5), ZIndex = self.Z + 3, Parent = row }, { Kit.round() })
		new("TextLabel", {
			Name = "Text",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(12, 0),
			Size = UDim2.new(1, -12, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			FontFace = if e.tone == "voice" then F.serifItalic else F.ui,
			TextSize = if self.wide then 13 else 12,
			TextWrapped = true,
			TextColor3 = if i == #log then color else color:Lerp(C.sub, 0.35),
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = e.text or "",
			ZIndex = self.Z + 3,
			Parent = row,
		})
	end
end

function BattleView.open(ctx, layer: Instance, handlers)
	local self = setmetatable({}, BattleView)
	self.ctx = ctx
	self.handlers = handlers or {}
	self.lastTurn = nil
	self.lastHp = nil
	local Z = 80

	self.hunter = Theme.isHunter()
	local root = new("Frame", {
		Name = "BattleView",
		BackgroundColor3 = Color3.fromRGB(8, 7, 10),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = Z,
		Active = true,
		Parent = layer,
	})
	new("UIGradient", { Rotation = 90, Color = if self.hunter then ColorSequence.new(Color3.fromRGB(36, 12, 26), Color3.fromRGB(4, 6, 14)) else ColorSequence.new(Color3.fromRGB(40, 14, 16), Color3.fromRGB(6, 6, 9)), Parent = root })
	self.root = root

	local wide = layer:IsA("GuiBase2d") and (layer :: any).AbsoluteSize.X >= 700 or false
	self.wide = wide
	self.Z = Z
	if self.hunter then
		buildHunter(self, root, wide)
		return self
	end
	local pad = if wide then 28 else 12

	-- ── top: the boss's name, Health and phase ──
	-- (clear of the Roblox buttons in the top corner)
	local topInset = 46
	local top = new("Frame", { Name = "Top", BackgroundTransparency = 1, Position = UDim2.fromOffset(pad, pad + topInset), Size = UDim2.new(1, -pad * 2, 0, 92), ZIndex = Z + 1, Parent = root })
	local hunter = Theme.isHunter()
	-- (Hunter style) the boss's Gate badge sits in front of its name
	local nameX = if hunter then (if wide then 62 else 50) else 0
	if hunter then
		self.gateSlot = new("Frame", { Name = "GateSlot", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 14), Size = UDim2.fromOffset(nameX - 8, nameX - 8), ZIndex = Z + 2, Parent = top })
	end
	self.kicker = Kit.caps({ Name = "Kicker", Text = "Boss battle", TextColor3 = C.crimsonHi, Position = UDim2.fromOffset(nameX, 0), Size = UDim2.new(1, -nameX, 0, 16), TextSize = if hunter then 11 else 13, ZIndex = Z + 2, Parent = top })
	self.bossName = new("TextLabel", { Name = "BossName", BackgroundTransparency = 1, Position = UDim2.fromOffset(nameX, 18), Size = UDim2.new(1, -nameX, 0, 34), FontFace = if hunter then F.title else F.display, TextSize = if wide then 32 else 24, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, Text = "", ZIndex = Z + 2, Parent = top })
	self.bossTitle = Kit.caps({ Name = "BossTitle", Text = "", Position = UDim2.fromOffset(nameX, 50), Size = UDim2.new(1, -nameX - 200, 0, 16), TextSize = if hunter then 11 else 13, TextColor3 = C.sub, ZIndex = Z + 2, Parent = top })
	local hpHolder = new("Frame", { Name = "Hp", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 70), Size = UDim2.new(1, 0, 0, 18), ZIndex = Z + 2, Parent = top })
	local _hpBack, hpFill, hpGhost = bar(hpHolder, Z + 2, C.crimson, if hunter then 16 else 14)
	self.hpFill, self.hpGhost, self.hpHolder = hpFill, hpGhost, hpHolder
	self.hpText = new("TextLabel", { Name = "HpText", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 52), Size = UDim2.fromOffset(200, 16), FontFace = F.mono, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Right, Text = "", ZIndex = Z + 3, Parent = top })
	self.marks = {}

	-- ── the boss's figure ──
	local stageH = if wide then 0.42 else 0.3
	local figureBox = new("Frame", { Name = "Figure", BackgroundTransparency = 1, Position = UDim2.new(0, pad, 0, pad + topInset + 100), Size = UDim2.new(if wide then 0.34 else 0.45, 0, stageH, 0), ZIndex = Z + 1, Parent = root })
	self.figureBox = figureBox

	-- ── the move it's about to make ──
	local tele = new("Frame", { Name = "Telegraph", BackgroundColor3 = C.panel, BackgroundTransparency = 0.1, BorderSizePixel = 0, Position = UDim2.new(if wide then 0.36 else 0.47, pad, 0, pad + topInset + 104), Size = UDim2.new(if wide then 0.3 else 0.53, -pad * 2, 0, if wide then 128 else 116), ZIndex = Z + 1, Parent = root }, { Kit.corner(4), Kit.stroke(C.crimson, 1, 0.3), Kit.padding(10, 10, 10, if hunter then 16 else 10) })
	if hunter then
		-- a telegraph reads as a warning: a red edge down its side, a glow behind it
		tele.BackgroundColor3 = Color3.fromRGB(26, 12, 22)
		Kit.edge(tele, C.crimson, 4)
		Kit.gradient(Color3.new(1, 1, 1), Color3.fromRGB(150, 140, 160), 90).Parent = tele
		self.teleGlow = HunterUi.glow(tele, C.crimson, 0.12)
	end
	self.teleKicker = Kit.caps({ Name = "TeleKicker", Text = "Next", TextColor3 = C.crimsonHi, TextSize = if hunter then 11 else 13, ZIndex = Z + 2, Parent = tele })
	self.teleName = new("TextLabel", { Name = "TeleName", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 24), FontFace = F.display, TextSize = 20, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, Text = "", ZIndex = Z + 2, Parent = tele })
	self.teleText = new("TextLabel", { Name = "TeleText", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 0, 34), FontFace = F.serifItalic, TextSize = 13, TextWrapped = true, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "", ZIndex = Z + 2, Parent = tele })
	self.teleTarget = new("TextLabel", { Name = "TeleTarget", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 20), FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, RichText = true, Text = "", ZIndex = Z + 2, Parent = tele })
	if hunter then
		-- (a narrow telegraph shrinks its last line rather than cutting it)
		self.teleTarget.TextScaled = true
		new("UITextSizeConstraint", { MaxTextSize = 14, MinTextSize = 9, Parent = self.teleTarget })
		self.teleText.TextSize = if wide then 13 else 12
	end
	self.tele = tele

	-- ── the log ──
	local logBox = new("Frame", { Name = "Log", BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = Z + 1, Parent = root }, { Kit.corner(4), Kit.stroke(C.stroke, 1, 0.5), Kit.padding(8) })
	if wide then
		logBox.Position = UDim2.new(0.68, 0, 0, pad + topInset + 104)
		logBox.Size = UDim2.new(0.32, -pad, stageH, -4)
	else
		logBox.Position = UDim2.new(0.47, pad, 0, pad + topInset + 104 + 124)
		logBox.Size = UDim2.new(0.53, -pad * 2, stageH, -128)
	end
	new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Bottom, Parent = logBox })
	self.logBox = logBox

	-- ── the fighters ──
	local fightersY = pad + topInset + 104 + (if wide then 0 else 0)
	local fightersRow = new("Frame", { Name = "Fighters", BackgroundTransparency = 1, Position = UDim2.new(0, pad, stageH, fightersY + 6), Size = UDim2.new(1, -pad * 2, 0, 64), ZIndex = Z + 1, Parent = root })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = fightersRow })
	self.fightersRow = fightersRow

	-- ── your moves ──
	local moves = new("Frame", { Name = "Moves", BackgroundTransparency = 1, Position = UDim2.new(0, pad, stageH, fightersY + 78), Size = UDim2.new(1, -pad * 2, 1 - stageH, -(fightersY + 78) - pad), ZIndex = Z + 1, Parent = root })
	local grid = new("UIGridLayout", { CellSize = UDim2.new(if wide then 0.24 else 0.48, 0, 0, if wide then 64 else 58), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = moves })
	self.grid = grid
	self.moves = moves
	self.waiting = new("TextLabel", { Name = "Waiting", BackgroundTransparency = 1, Position = UDim2.new(0, pad, 1, -pad - 30), Size = UDim2.new(1, -pad * 2, 0, 24), FontFace = F.serifItalic, TextSize = 15, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Visible = false, ZIndex = Z + 2, Parent = root })
	self.Z = Z
	self.pad, self.topInset, self.stageH = pad, topInset, stageH
	return self
end

-- (v0.18) THE 3D STAGE: once the boss and the crew are known, the fight moves onto the real 3D
-- stage (UI/Arena.luau): your crew on the left, the boss on the right, framed into the part of
-- the screen the panels leave free. Without it (the Lite setting) the figure box stays.
function BattleView:arenaRect()
	local size = self.root.AbsoluteSize
	if self.hunter then
		-- (the Hunter layout leaves the stage its own box, left of the next move and the log)
		local fb = self.figureBox
		if size.X > 0 and size.Y > 0 and fb.AbsoluteSize.X > 0 then
			local p = fb.AbsolutePosition - self.root.AbsolutePosition
			return { p.X / size.X, p.Y / size.Y, (p.X + fb.AbsoluteSize.X) / size.X, (p.Y + fb.AbsoluteSize.Y) / size.Y }
		end
		return if self.wide then { 0.02, 0.2, 0.66, 0.68 } else { 0, 0.34, 0.44, 0.6 }
	end
	local H = math.max(1, size.Y)
	local top = (self.pad + self.topInset + 96) / H
	local bottom = math.min(0.95, self.stageH + (self.pad + self.topInset + 100) / H)
	if self.wide then
		return { 0.01, top, 0.66, bottom }
	end
	return { 0.0, top, 0.47, bottom }
end

function BattleView:ensureArena(view)
	local boss = view.boss or {}
	local left = {}
	for _, f in view.fighters or {} do
		if f.appearance then
			table.insert(left, { key = f.key, name = f.name, appearance = f.appearance, me = f.me })
		end
	end
	table.sort(left, function(a, b)
		return (if a.me then 1 else 0) > (if b.me then 1 else 0)
	end)
	if self.arena then
		self.arena:sync(left, {})
		return
	end
	if self.arenaTried or not self.root then
		return
	end
	self.arenaTried = true
	local bossWho = Stage.foeWho(boss.enemy, boss.name)
	if bossWho then
		bossWho.key = "boss"
	end
	local ok, arena = pcall(Arena.open, self.ctx, self.root, {
		set = Arena.setFor(boss.id, boss.enemy),
		time = "night",
		mood = "boss",
		seed = boss.id,
		left = left,
		right = { bossWho },
		rect = self:arenaRect(),
	})
	if not ok or not arena then
		if not ok then
			warn("[BattleView] " .. tostring(arena))
		end
		return
	end
	self.arena = arena
	-- the panels float over the stage now: no backdrop, a dark fade at the top and the bottom
	local Z = self.Z
	self.root.BackgroundTransparency = 1
	self.figureBox.Visible = false
	if self.hunter then
		new("Frame", { Name = "ScrimTop", BackgroundColor3 = Color3.fromRGB(4, 4, 12), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, self.midTop + 40), ZIndex = Z, Parent = self.root }, {
			new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.7, 0.45), NumberSequenceKeypoint.new(1, 1) }) }),
		})
		new("Frame", { Name = "ScrimBottom", BackgroundColor3 = Color3.fromRGB(4, 5, 12), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, self.midBottom + 50), ZIndex = Z, Parent = self.root }, {
			new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.3), NumberSequenceKeypoint.new(1, 0.04) }) }),
		})
		return
	end
	local topH = self.pad + self.topInset + 100
	new("Frame", { Name = "ScrimTop", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, topH + 40), ZIndex = Z, Parent = self.root }, {
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.7, 0.55), NumberSequenceKeypoint.new(1, 1) }) }),
	})
	new("Frame", { Name = "ScrimBottom", BackgroundColor3 = Color3.fromRGB(6, 6, 9), BorderSizePixel = 0, Position = UDim2.new(0, 0, self.stageH, topH - 40), Size = UDim2.new(1, 0, 1 - self.stageH, -(topH - 40)), ZIndex = Z, Parent = self.root }, {
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.22, 0.25), NumberSequenceKeypoint.new(1, 0.06) }) }),
	})
	if self.wide then
		-- the "next move" panel joins the log on the right, so the middle is the stage's
		local y = self.pad + self.topInset + 104
		self.tele.Position = UDim2.new(0.68, 0, 0, y)
		self.tele.Size = UDim2.new(0.32, -self.pad, 0, 128)
		self.logBox.Position = UDim2.new(0.68, 0, 0, y + 136)
		self.logBox.Size = UDim2.new(0.32, -self.pad, self.stageH, -140)
	end
end

-- a fraction-of-the-screen point over someone on the stage (nil when there's no stage)
function BattleView:arenaAt(key, height: number?): Vector2?
	return self.arena and self.arena:screenPos(key, height)
end

function BattleView:setFigure(enemy)
	if self.figureKey == (enemy and (enemy.id or enemy.name)) then
		return
	end
	self.figureKey = enemy and (enemy.id or enemy.name)
	for _, c in self.figureBox:GetChildren() do
		c:Destroy()
	end
	local Z = self.Z + 2
	if enemy and enemy.kind == "creature" and CreatureView then
		pcall(function()
			local view = CreatureView.new(self.ctx, { size = UDim2.fromScale(1, 1), framing = "full", zIndex = Z, background = false })
			view.frame.Parent = self.figureBox
			view:set(enemy)
		end)
	elseif enemy and enemy.look then
		pcall(function()
			local view = AvatarView.new(self.ctx, { size = UDim2.fromScale(1, 1), framing = "full", zIndex = Z, background = C.panel })
			view.frame.BackgroundTransparency = 1
			view.frame.Parent = self.figureBox
			view:set({ look = enemy.look, age = 30, form = "human" })
		end)
	end
end

function BattleView:fighterCard(f, order: number)
	local Z = self.Z + 2
	local color = if f.down then C.faint elseif f.targeted then C.crimsonHi else C.stroke
	local card = new("Frame", { Name = "Fighter_" .. tostring(f.key), BackgroundColor3 = C.panel, BorderSizePixel = 0, Size = UDim2.fromOffset(if self.wide then 210 else 160, 60), LayoutOrder = order, ZIndex = Z, Parent = self.fightersRow }, { Kit.corner(4), Kit.stroke(color, if f.targeted then 2 else 1, 0.1), Kit.padding(7) })
	new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), FontFace = F.uiBold, TextSize = 14, TextColor3 = if f.me then C.accentHi else C.text, TextXAlignment = Enum.TextXAlignment.Left, Text = (f.name or "?") .. (if f.me then "  (you)" else ""), ZIndex = Z + 1, Parent = card })
	if self.hunter then
		-- a lit card: the one being aimed at glows red
		Kit.gradient(Color3.new(1, 1, 1), Color3.fromRGB(160, 166, 190), 90).Parent = card
		if f.targeted and not f.down then
			HunterUi.glow(card, C.crimson, 0.16)
		end
	end
	local status = if f.down then "DOWN" elseif f.fled then "OUT" elseif f.acted then "CHOSEN" else "CHOOSING"
	if f.steady and not f.down and not f.fled then
		status ..= " · STEADY"
	end
	if f.targeted and not f.down and not f.fled then
		status ..= " · TARGETED"
	end
	Kit.caps({ Name = "Status", Text = status, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 14), TextSize = 11, TextColor3 = if f.targeted then C.crimsonHi else C.sub, ZIndex = Z + 1, Parent = card })
	local holder = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, -46, 0, 10), ZIndex = Z + 1, Parent = card })
	local _b, fill = bar(holder, Z + 1, if f.down then C.faint else C.good, 8)
	fill.Size = UDim2.fromScale(math.clamp((f.hp or 0) / math.max(1, f.maxHp or 100), 0, 1), 1)
	new("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 32), Size = UDim2.fromOffset(44, 16), FontFace = F.mono, TextSize = 12, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Right, Text = tostring(math.floor(f.hp or 0)), ZIndex = Z + 1, Parent = card })
	return card
end

function BattleView:moveButton(text: string, sub: string, style: string, order: number, enabled: boolean, onClick)
	local btn = Kit.button({ name = "Move_" .. tostring(order), text = "", style = style, size = UDim2.fromScale(1, 1), order = order, enabled = enabled, zIndex = self.Z + 2, onClick = onClick, parent = self.moves })
	btn.Text = ""
	-- (text on a primary move is the palette's own ink for an accent: dark on the kit's gold, dark
	-- on the Hunter style's mana blue)
	local onPrimary = C.onAccent or C.ink
	new("TextLabel", { Name = "Label", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 22), FontFace = F.display, TextSize = if self.hunter then 15 else 17, TextColor3 = if style == "primary" then onPrimary else C.text, TextXAlignment = Enum.TextXAlignment.Left, Text = string.upper(text), ZIndex = self.Z + 3, Parent = btn })
	new("TextLabel", { Name = "Sub", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 30), Size = UDim2.new(1, -20, 0, 24), FontFace = if self.hunter then F.uiMedium else F.ui, TextSize = 12, TextWrapped = true, TextColor3 = if style == "primary" then (if self.hunter then onPrimary:Lerp(C.accentLo, 0.3) else C.ink) else C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = sub, ZIndex = self.Z + 3, Parent = btn })
	return btn
end

function BattleView:set(view)
	if not view or not view.boss then
		return
	end
	self.view = view
	local boss = view.boss
	self.kicker.Text = string.upper((if view.withFriends then "Boss battle · with your " .. Theme.word("crew", "crew") else "Boss battle") .. "  ·  Turn " .. tostring(view.turn or 1) .. (if (boss.phases or 1) > 1 then "  ·  Phase " .. tostring(boss.phase or 1) .. " of " .. tostring(boss.phases) else ""))
	if self.hunter then
		local allies = 0
		for _, f in view.fighters or {} do
			if f.ally then
				allies += 1
			end
		end
		self.kicker.Text = string.upper("Boss battle  ·  Turn " .. tostring(view.turn or 1) .. (if view.withFriends then "  ·  With your " .. Theme.word("crew", "crew") elseif allies > 0 then "  ·  With your party" else ""))
		self.phaseText.Text = if (boss.phases or 1) > 1 then string.upper("Phase " .. tostring(boss.phase or 1) .. " of " .. tostring(boss.phases)) else ""
	end
	self.bossName.Text = boss.name or ""
	self.bossTitle.Text = string.upper(boss.title or "")
	local share = math.clamp((boss.hp or 0) / math.max(1, boss.maxHp or 1), 0, 1)
	local turnChanged = self.lastTurn ~= nil and view.turn ~= self.lastTurn
	if self.lastHp and boss.hp < self.lastHp then
		-- a hit lands: the bar drops, its ghost follows, the screen jolts
		self.hpFill.Size = UDim2.fromScale(share, 1)
		Kit.tween(self.hpGhost, 0.6, { Size = UDim2.fromScale(share, 1) })
		if not self.arena then
			Kit.shake(self.root, 6, 0.25) -- (on the 3D stage, the camera shakes instead)
		end
	else
		self.hpFill.Size = UDim2.fromScale(share, 1)
		self.hpGhost.Size = UDim2.fromScale(share, 1)
	end
	self.lastHp = boss.hp
	self.lastTurn = view.turn
	self.hpText.Text = tostring(math.floor(boss.hp or 0)) .. " / " .. tostring(math.floor(boss.maxHp or 0))
	for _, m in self.marks do
		m:Destroy()
	end
	self.marks = {}
	for i, at in boss.phaseMarks or {} do
		if self.hunter then
			-- a phase mark is a notch through the bar, a diamond on it, and the phase it starts
			local reached = share <= at
			local color = if reached then C.crimsonHi else Theme.rankTrim
			local barH = self.hpHolder.Size.Y.Offset
			table.insert(self.marks, new("Frame", { Name = "PhaseMark", BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(at, 0, 0, -3), Size = UDim2.fromOffset(2, barH + 6), ZIndex = self.Z + 5, Parent = self.hpHolder }))
			table.insert(self.marks, new("Frame", { Name = "PhaseDiamond", BackgroundColor3 = Color3.fromRGB(20, 10, 18), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(at, 0, 0, -4), Size = UDim2.fromOffset(9, 9), Rotation = 45, ZIndex = self.Z + 6, Parent = self.hpHolder }, { new("UIStroke", { Color = color, Thickness = 1.5 }) }))
			table.insert(self.marks, new("TextLabel", { Name = "PhasePip", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(at, 0, 1, 3), Size = UDim2.fromOffset(70, 12), Text = "PHASE " .. tostring(i + 1), FontFace = F.display, TextSize = 9, TextColor3 = color, ZIndex = self.Z + 5, Parent = self.hpHolder }))
		else
			table.insert(self.marks, new("Frame", { Name = "PhaseMark", BackgroundColor3 = C.paperHi, BorderSizePixel = 0, Position = UDim2.new(at, -1, 0, -3), Size = UDim2.fromOffset(2, 20), ZIndex = self.Z + 5, Parent = self.hpHolder }))
		end
	end
	if self.gateSlot and self.gateBoss ~= boss.id then
		-- (the screen can stay open into another boss's fight: the badge is this boss's)
		self.gateBoss = boss.id
		self.gateSlot:ClearAllChildren()
		self.bossTitle.TextColor3 = C.sub
		local rank, kind = bossGate(boss)
		if rank then
			local badge = HunterUi.gateBadge(rank, kind, self.gateSlot.Size.X.Offset)
			badge.Parent = self.gateSlot
			Kit.raise(badge, self.Z + 3)
			self.bossTitle.TextColor3 = if kind == "red" then C.crimsonHi else Theme.rankColor(rank)
		end
	end
	self:setFigure(boss.enemy)
	local okArena, errArena = pcall(self.ensureArena, self, view)
	if not okArena then
		warn("[BattleView] " .. tostring(errArena))
	end

	-- the move it's about to make
	local nx = view.next or {}
	self.teleKicker.Text = string.upper(if nx.heavy then "Next · heavy" else "Next")
	if self.hunter then
		self.teleKicker.Text = if nx.heavy then "INCOMING  ·  HEAVY BLOW" else "INCOMING  ·  NEXT TURN"
		if self.teleGlow then
			HunterUi.setGlow(self.teleGlow, if nx.heavy then 0.28 else 0.12)
		end
	end
	self.teleName.Text = nx.name or ""
	self.teleText.Text = (boss.name or "It") .. " " .. (nx.text or "") .. "."
	local mine = false
	for _, f in view.fighters or {} do
		if f.me and f.targeted then
			mine = true
		end
	end
	if self.hunter then
		local box = self.teleTarget
		for _, c in box:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local Zt = self.Z + 3
		if nx.target == "all" then
			pill(box, "Target  ·  Everyone", C.crimsonHi, 1, Zt, true)
		elseif mine then
			pill(box, "Target  ·  You", C.crimsonHi, 1, Zt, true)
		else
			local who = nx.targetName or "someone"
			for _, f in view.fighters or {} do
				if f.key == nx.target and f.ally and f.first then
					who = f.first
				end
			end
			pill(box, "Target  ·  " .. who, C.crimsonHi, 1, Zt)
		end
		pill(box, tostring(nx.power or 0) .. " power", C.money, 2, Zt)
		if nx.heavy then
			pill(box, "Heavy", C.crimson, 3, Zt)
		end
		self.teleStripe.BackgroundTransparency = if nx.heavy then 0 else 0.4
	elseif nx.target == "all" then
		self.teleTarget.Text = "Aimed at <b>everyone</b>  ·  " .. tostring(nx.power or 0) .. " power"
	elseif mine then
		self.teleTarget.Text = "Aimed at <b><font color=\"#e2564c\">you</font></b>  ·  " .. tostring(nx.power or 0) .. " power"
	else
		self.teleTarget.Text = "Aimed at <b>" .. tostring(nx.targetName or "someone") .. "</b>  ·  " .. tostring(nx.power or 0) .. " power"
	end

	-- the fighters
	for _, c in self.fightersRow:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	for i, f in view.fighters or {} do
		if self.hunter then
			self:hunterFighter(f, i)
		else
			self:fighterCard(f, i)
		end
	end

	-- the log
	if self.hunter then
		self:hunterLog(view.log or {})
	end
	for _, c in (if self.hunter then {} else self.logBox:GetChildren()) do
		if c:IsA("TextLabel") then
			c:Destroy()
		end
	end
	local log = view.log or {}
	local from = math.max(1, #log - 8)
	for i = from, (if self.hunter then 0 else #log) do
		local e = log[i]
		new("TextLabel", { Name = "Line", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, FontFace = if e.tone == "voice" then F.serifItalic else F.ui, TextSize = 13, TextWrapped = true, TextColor3 = TONE[e.tone or ""] or C.text, TextXAlignment = Enum.TextXAlignment.Left, Text = e.text or "", LayoutOrder = i, ZIndex = self.Z + 2, Parent = self.logBox })
	end

	-- your moves
	for _, c in self.moves:GetChildren() do
		if c:IsA("GuiButton") then
			c:Destroy()
		end
	end
	local options = view.options
	self.moveFns = {}
	if self.hunter then
		self:hunterRows(if options then #options else 1)
	end
	if options then
		self.waiting.Visible = false
		for i, o in options do
			local enabled = o.enabled ~= false
			local style, sub = "secondary", o.desc or ""
			if o.action == "strike" then
				style = "primary"
				if o.free then
					sub = "Lands unopposed · ~" .. tostring(o.hit or 0) .. " damage"
				else
					sub = "Clash · " .. pct(o.odds) .. " to win · ~" .. tostring(o.hit or 0) .. " damage"
				end
			elseif o.action == "recover" then
				sub = (o.desc or "Heal") .. " · " .. tostring(o.left or 0) .. " left"
			elseif o.action == "flee" then
				style = "danger"
			end
			local function act()
				if self.busy or not enabled then
					return
				end
				self.busy = true
				if self.handlers.onAct then
					self.handlers.onAct(o.action, o.approach)
				end
				self.busy = false
			end
			self.moveFns[i] = act
			if self.hunter then
				self:hunterMove(o, i, enabled, act)
			else
				self:moveButton(o.name or o.action, sub, style, i, enabled, act)
			end
		end
	else
		local waitingOn = view.waitingOn or {}
		self.waiting.Visible = true
		if #waitingOn > 0 then
			self.waiting.Text = "Waiting for " .. table.concat(waitingOn, ", ") .. (if view.canGo then "." else " (" .. tostring(view.goIn or 0) .. "s)")
			if view.canGo then
				local function go()
					if self.handlers.onGo then
						self.handlers.onGo()
					end
				end
				if self.hunter then
					self:hunterMove({ action = "go", name = "Go now", desc = "Whoever hasn't chosen guards this turn." }, 1, true, go)
				else
					self:moveButton("Go now", "Whoever hasn't chosen guards this turn.", "secondary", 1, true, go)
				end
			end
		else
			self.waiting.Text = "..."
		end
	end
	if turnChanged and view.last then
		self:flashTurn(view.last)
		self:turnFx(view.last, view)
	end
	if not self.opened then
		self.opened = true
		Vfx.banner(self.root, boss.name or "Boss battle", boss.title, C.crimsonHi)
	end
end

-- (v0.17) where a GUI object sits on the battle screen, as a share of it (for effects)
function BattleView:centerOf(gui: GuiObject?, fallback: Vector2): Vector2
	local root = self.root
	if not gui or not root or root.AbsoluteSize.X <= 0 or gui.AbsoluteSize.X <= 0 then
		return fallback
	end
	local c = gui.AbsolutePosition + gui.AbsoluteSize / 2 - root.AbsolutePosition
	return Vector2.new(c.X / root.AbsoluteSize.X, c.Y / root.AbsoluteSize.Y)
end

-- (v0.17) the turn that just happened, as effects: every blow on the boss, the boss's move on
-- whoever it hit, a heal, a guard, a new phase
function BattleView:turnFx(last, view)
	local root = self.root
	if not root then
		return
	end
	local bossAt = self:centerOf(self.figureBox, Vector2.new(0.2, 0.4))
	local myKey = nil
	for _, f in view.fighters or {} do
		if f.me then
			myKey = f.key
		end
	end
	local myCard = myKey and self.fightersRow:FindFirstChild("Fighter_" .. tostring(myKey))
	local meAt = self:centerOf(myCard :: any, Vector2.new(0.15, 0.62))
	if self.arena then
		self:arenaTurn(last, view, myKey)
		return
	end
	local delay = 0
	for _, e in last.entries or {} do
		task.delay(delay, function()
			if not self.root then
				return
			end
			if e.dealt and e.dealt > 0 then
				local heavy = e.dealt >= 60
				Vfx.impact(root, bossAt, { status = e.status, heavy = heavy, shake = true, angle = math.random(-60, 20) })
				Vfx.number(root, bossAt + Vector2.new(0.03, -0.06), tostring(e.dealt), if e.won then C.accentHi else C.paperHi, heavy)
			elseif e.action == "strike" and e.won == false then
				Vfx.ring(root, bossAt, C.crimsonHi, 140)
			end
			if e.healed and e.key == myKey then
				Vfx.heal(root, meAt)
			end
			if e.action == "guard" and e.key == myKey then
				Vfx.guard(root, meAt)
			end
			if e.taken and e.taken > 0 and e.key == myKey then
				Vfx.impact(root, meAt, { color = C.crimsonHi, heavy = last.heavy or e.taken >= 60 })
				Vfx.flash(root, C.crimson, if last.heavy then 0.45 else 0.25)
				Kit.shake(root, if last.heavy then 14 else 8, 0.3)
				Vfx.number(root, meAt + Vector2.new(0, -0.08), "-" .. tostring(e.taken), C.crimsonHi, last.heavy)
			end
		end)
		delay += 0.25
	end
	if last.phase then
		task.delay(delay + 0.2, function()
			if self.root then
				Vfx.banner(self.root, "Phase " .. tostring(last.phase), (view.log and view.log[#view.log] and view.log[#view.log].text) or nil, C.crimsonHi)
				Vfx.speedLines(self.root, C.crimsonHi)
			end
		end)
	end
end

-- (v0.18) the turn on the 3D stage: every fighter's blow on the boss (a lunge, a slash, the
-- hit, its status), the boss's move on whoever it hit, guards, patch-ups, a new phase
function BattleView:arenaTurn(last, view, myKey)
	local arena = self.arena
	local root = self.root
	local delay = 0
	for _, e in last.entries or {} do
		task.delay(delay, function()
			if not self.root or arena.closed then
				return
			end
			if e.dealt and e.dealt > 0 then
				local heavy = e.dealt >= 60
				arena:strike(e.key, "boss", { heavy = heavy, crit = e.dealt >= 120, status = e.status, color = if e.status then nil else Color3.fromRGB(255, 226, 170) })
				task.delay(0.2, function()
					local at = self:arenaAt("boss", 0.9)
					if at and self.root then
						Vfx.number(root, at, tostring(e.dealt), if e.won then C.accentHi else C.paperHi, heavy)
					end
				end)
			elseif e.action == "strike" and e.won == false then
				arena:clash(e.key, "boss")
			end
			if e.healed then
				arena:heal(e.key)
			end
			if e.action == "guard" then
				arena:guard(e.key)
			end
			if e.taken and e.taken > 0 then
				local heavy = last.heavy or e.taken >= 60
				arena:strike("boss", e.key, { heavy = heavy, color = C.crimsonHi })
				task.delay(0.2, function()
					local at = self:arenaAt(e.key, 0.9)
					if at and self.root then
						Vfx.number(root, at, "-" .. tostring(e.taken), C.crimsonHi, heavy)
					end
					if e.key == myKey and self.root then
						Vfx.flash(root, C.crimson, if heavy then 0.3 else 0.15)
					end
				end)
			end
		end)
		delay += 0.55
	end
	if last.phase then
		task.delay(delay + 0.2, function()
			if self.root and not arena.closed then
				arena:phase("boss", C.crimsonHi)
				Vfx.banner(self.root, "Phase " .. tostring(last.phase), (view.log and view.log[#view.log] and view.log[#view.log].text) or nil, C.crimsonHi)
			end
		end)
	end
end

-- a moment on the turn that just happened
function BattleView:flashTurn(last)
	local Z = self.Z + 8
	local parts = {}
	for _, e in last.entries or {} do
		if e.dealt and e.dealt > 0 then
			table.insert(parts, e.name .. " " .. tostring(e.dealt))
		end
	end
	local text = if #parts > 0 then "HIT  ·  " .. table.concat(parts, "  ·  ") else (last.move or "")
	local flash = new("TextLabel", { Name = "TurnFlash", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.new(0.8, 0, 0, 40), FontFace = F.display, TextSize = 30, TextColor3 = if #parts > 0 then C.accentHi else C.crimsonHi, TextStrokeTransparency = 0.4, Text = string.upper(text), ZIndex = Z, Parent = self.root })
	task.delay(0.9, function()
		Kit.tween(flash, 0.4, { TextTransparency = 1, TextStrokeTransparency = 1 })
		task.delay(0.45, function()
			flash:Destroy()
		end)
	end)
end

function BattleView:done(done)
	local Z = self.Z + 10
	local outcome = done and done.outcome or "lost"
	local word = if outcome == "won" then "VICTORY" elseif outcome == "fled" then "ESCAPED" else "DEFEAT"
	local color = if outcome == "won" then C.accentHi elseif outcome == "fled" then C.sub else C.crimsonHi
	-- (v0.17) the end, felt (v0.18: on the stage, the boss falls, or you do)
	local myKey = nil
	for _, f in (self.view and self.view.fighters) or {} do
		if f.me then
			myKey = f.key
		end
	end
	if self.arena then
		if outcome == "won" then
			self.arena:down("boss")
			task.delay(0.7, function()
				if self.arena and myKey then
					self.arena:victory(myKey, C.accentHi)
				end
			end)
			Vfx.confetti(self.root, C.accentHi)
		elseif outcome ~= "fled" and myKey then
			self.arena:down(myKey)
			Vfx.flash(self.root, C.crimson, 0.4)
		end
	elseif outcome == "won" then
		Vfx.confetti(self.root, C.accentHi)
		Vfx.impact(self.root, self:centerOf(self.figureBox, Vector2.new(0.2, 0.4)), { heavy = true, color = C.accentHi })
	elseif outcome ~= "fled" then
		Vfx.flash(self.root, C.crimson, 0.6)
	end
	if self.arena and outcome ~= "fled" then
		task.wait(1.4) -- (let the last blow land on the stage before the word comes up)
		if not self.root then
			return
		end
	end
	for _, c in self.moves:GetChildren() do
		if c:IsA("GuiButton") then
			c:Destroy()
		end
	end
	self.waiting.Visible = false
	local scrim = new("Frame", { Name = "End", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = Z, Parent = self.root })
	local closed = false
	if self.hunter then
		-- (Hunter style) a system window: the word, the boss, the turns it took, Continue
		if outcome == "won" then
			word, color = "BOSS DEFEATED", Theme.rankTrim
		elseif outcome == "fled" then
			word, color = "ESCAPED", C.accentHi
		else
			word, color = "DEFEATED", C.crimsonHi
		end
		local card = new("Frame", { Name = "EndCard", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.new(0.9, 0, 0, 236), BackgroundColor3 = C.panel, BorderSizePixel = 0, ZIndex = Z + 1, Parent = scrim }, {
			new("UISizeConstraint", { MaxSize = Vector2.new(520, 236) }),
			Kit.corner(14),
			new("UIStroke", { Color = color, Thickness = 2, Transparency = 0.1 }),
			Kit.gradient(Color3.new(1, 1, 1), Color3.fromRGB(150, 158, 188), 90),
		})
		HunterUi.glow(card, color, 0.14)
		if outcome ~= "won" then
			local strip = HunterUi.hazard(card, color, 5)
			strip.Position = UDim2.fromOffset(18, 0)
			strip.Size = UDim2.new(1, -36, 0, 5)
		end
		Kit.caps({ Name = "Kicker", Text = if outcome == "won" then "The Gate's boss falls" elseif outcome == "fled" then "You got out alive" else "The boss stands", FontFace = F.display, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 14), ZIndex = Z + 2, Parent = card })
		local wordLabel = new("TextLabel", { Name = "Word", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 0, 56), FontFace = F.title, TextScaled = true, TextColor3 = color, Text = word, ZIndex = Z + 2, Parent = card }, {
			new("UITextSizeConstraint", { MaxTextSize = 48, MinTextSize = 20 }),
			new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }),
		})
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 210)), Parent = wordLabel })
		new("TextLabel", { Name = "Who", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 104), Size = UDim2.new(1, 0, 0, 22), FontFace = F.uiBold, TextSize = 17, TextColor3 = C.text, Text = done and done.boss or "", ZIndex = Z + 2, Parent = card })
		local turns = self.view and self.view.turn
		Kit.caps({ Name = "Turns", Text = if turns then "In " .. tostring(turns) .. (if turns == 1 then " turn" else " turns") else "", FontFace = F.display, TextSize = 11, TextColor3 = C.faint, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 128), Size = UDim2.new(1, 0, 0, 14), ZIndex = Z + 2, Parent = card })
		Kit.button({ name = "Continue", text = "Continue", style = "primary", size = UDim2.fromOffset(220, 46), position = UDim2.new(0.5, 0, 1, -24), anchor = Vector2.new(0.5, 1), zIndex = Z + 3, parent = card, onClick = function()
			closed = true
		end })
		local s = new("UIScale", { Scale = 0.85, Parent = card })
		Kit.tween(s, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	else
		new("TextLabel", { Name = "Word", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.new(1, 0, 0, 80), FontFace = F.display, TextSize = 72, TextColor3 = color, Text = word, ZIndex = Z + 1, Parent = scrim })
		new("TextLabel", { Name = "Who", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.new(1, 0, 0, 24), FontFace = F.serifItalic, TextSize = 18, TextColor3 = C.text, Text = done and done.boss or "", ZIndex = Z + 1, Parent = scrim })
		Kit.button({ name = "Continue", text = "Continue", style = "primary", size = UDim2.fromOffset(220, 46), position = UDim2.fromScale(0.5, 0.64), anchor = Vector2.new(0.5, 0.5), zIndex = Z + 2, parent = scrim, onClick = function()
			closed = true
		end })
	end
	local t = 0
	while not closed and t < 8 do
		local dt = task.wait(0.1)
		t += math.max(if type(dt) == "number" then dt else 0, 0.1)
	end
	self:close()
end

function BattleView:close()
	if self.keyConn then
		self.keyConn:Disconnect()
		self.keyConn = nil
	end
	if self.arena then
		local arena = self.arena
		self.arena = nil
		pcall(arena.close, arena)
	end
	if self.root then
		self.root:Destroy()
		self.root = nil
	end
	if self.handlers.onClose then
		self.handlers.onClose()
	end
end

return BattleView
