--[[
	THE COMBAT HUD (BitLeveling): what a Hunter sees while walking the city and inside a Gate.
	docs/GUI_RESEARCH.md is why it looks like this; the numbers in brackets are its decisions.

	It draws from plain data and knows nothing about remotes: client/HunterLive.luau hands it
	what the server says, client/CombatInput.luau the input in use, and the test rig a small fake
	of both (client/CombatDemo.luau). Every field is optional: a piece with nothing to show isn't
	there [7, 24].

		local hud = CombatHud.new(screenGui, {
			screen = Vector2,            the ScreenGui's size (its AbsoluteSize, when it has one)
			input = "keys" | "pad" | "touch",
			moveOf = function(id) -> { name, element, mana, cd, cast, tier }?   (Hunter/Abilities)
			elementColor = function(element) -> Color3,
			onAction = function(action, data),   "attack" "heavy" "dodge" "block" { on } "potion"
			                                     "lock" "skill" { slot } "leave" "respond" "help"
			                                     "loadout" "life" "continue" "gameTap"
		})
		hud:setVisible(on)
		hud:layout(screen, input)        the screen changed, or the player picked up a controller
		hud:setIdentity({ rank = 0..6, class = "fighter", name, weapon })
		hud:setVitals({ hp, maxHp, mana, manaMax, potions, dodges, dodgeMax, blocking, combo })
		hud:setBar({ slots = { Q = moveId, ... } })
		hud:setCooldown(slot, secondsLeft, length?)
		hud:setDungeon(d | false, silent?)   the server's dungeon message, as it comes (silent:
		                                 this change was already announced)
		hud:setParty({ { name, rank, class, hp, maxHp, down, carried } } | nil)   who is in there
		                                 with you (carried: going in together, under the Gate's rank)
		hud:setNearby({ text, danger, canRespond } | nil)      out of a dungeon: the nearest Gate
		hud:setTarget({ name, rank, hp, maxHp, locked } | nil)
		hud:hit(n?)                      a blow of yours landed (the running count)
		hud:hurt(share)                  a blow landed on you (0..1 of your Health)
		hud:moment({ title, sub, color, hold })                a line across the middle
		hud:setGame(view | nil)          a boss moment (server/HunterLive/BossGames.view): what
		                                 it is, what to do, how far along, the time left
		hud:found(bag, words)   what you found, on the results plate (client/Notices gathers it)
		                                 together (yours alone), a moment at the right
		hud:groupResults({ outcome, title, rank, results })   your own results when you pull out
		                                 of a Gate the others go on with (client/UI/GroupResults)
		hud:setUncounted({ share, ready, down } | nil)   the Measure's last stage (client/EndLook): no
		                                 numbers in this fight, and the shout in the place of the
		                                 boss's own bar (share 0..1; ready: full; down: you fell)
		hud:step(dt)                     every frame: sweeps, the pale part of a bar, fades

	THE PIECES (each a named child, so tests and the rig can find them):
		Vitals    rank, class, Health, MP, dodge charges, potions            top left      [1]
		Boss      a boss's (or a duel opponent's) name, Health, phases       top centre    [2]
		BossGame  a boss moment: WEAPONS LOCKED, WEAK POINTS, RUNE CIRCLE,   under the boss
		          POWER CRYSTALS (on touch, WEAPONS LOCKED's plate pushes too)
		Target    what you are locked on to                                  under it      [16]
		Tracker   the Gate, the room, monsters left, the objective, the way  top right     [3]
		          out; in the city: the nearest Gate and what you can do
		Party     who is in there with you                                   left edge     [4]
		SkillBar  SlotQ SlotE SlotR SlotT SlotG                               bottom centre [5]
		Actions   attack, heavy, dodge, block, potion, lock with their binds (a strip on a
		          keyboard or controller; the right thumb's buttons on touch) [18-22]
		Combo     the running count of hits                                  mid right     [12]
		Moment    entering, ROOM CLEARED, a boss's new phase                 middle        [17]
		Summary   GATE CLEARED / fallen / pulled out, with the numbers       middle        [17]
		          (walked together: each Hunter's own results, UI/GroupResults)
		Down      you're down: a teammate can help you up in time, or the life ends   middle, low
		Loot      what you found, yours alone (a Gate walked together)       right
		The Tracker also shows Carried (the share you keep) and Fork (a fork left open, the
		party split at one) while you're in a Gate walked together.

	Sizes are pixels under one UIScale, anchored to the screen's edges, inside the safe insets
	the ScreenGui gives it [25]. The touch buttons are not scaled: they are placed round Roblox's
	own jump button, which isn't either.
]]

local Theme = require(script.Parent.Theme)
local Layers = require(script.Parent:WaitForChild("Layers")) :: any -- (one window at a time)
local Kit = require(script.Parent.Kit)
local PressSign = require(script.Parent.PressSign)
local HunterUi = require(script.Parent.HunterUi)
local GroupResults = require(script.Parent.GroupResults)
local WayCards = require(script.Parent.WayCards) :: any
local HaulCard = require(script.Parent.HaulCard)
local GateCard = require(script.Parent:WaitForChild("GateCard")) :: any
local Pickups = require(script.Parent:WaitForChild("Pickups")) :: any
local Format = require(script.Parent.Format)
local MoveIcon = require(script.Parent.MoveIcon)
local Emblem = require(script.Parent.Emblem)
local HunterKit = game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter")
local Abilities = require(HunterKit:WaitForChild("Abilities")) :: any
local ClassWays = require(HunterKit:WaitForChild("ClassWays")) :: any

local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local CombatHud = {}
CombatHud.__index = CombatHud

-- what a move costs this Hunter now (Hollow Well, a great enchant, makes every one dearer: the
-- server keeps the share on the character as MoveCost)
local function mpOf(ab: any): number
	local lp = game.Players.LocalPlayer
	local ch = lp and lp.Character
	return Abilities.mpCost(ab, tonumber(ch and ch:GetAttribute("MoveCost")), tonumber(ch and ch:GetAttribute("ManaMax")))
end

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local RANKS = { "E", "D", "C", "B", "A", "S" }
local SLOTS = { "Q", "E", "R", "T", "G" }

-- one colour per meaning, on every screen [6]
CombatHud.COLORS = {
	hp = Theme.tint.blood,
	mp = Theme.tint.mana,
	heal = Theme.tint.green,
	warn = Theme.tint.orange, -- a blow you can block or dodge
	danger = Theme.tint.blood, -- one you can only get out of
	gold = Theme.tint.gold,
	guard = Theme.tint.violet,
}
local K = CombatHud.COLORS
local Gains = require((game:GetService("ReplicatedStorage") :: any):WaitForChild("LifeSim").Hunter.GateGains)

-- what each control is bound to, by the input in use (touch: the button is the bind) [18, 20]
CombatHud.BINDS = {
	keys = { attack = "LMB", heavy = "RMB", dodge = "SHIFT", block = "F", potion = "X", lock = "TAB", loadout = "K", bag = "B", help = "F1", mount = "H", Q = "Q", E = "E", R = "R", T = "T", G = "G" },
	pad = { attack = "RB", heavy = "RT", dodge = "B", block = "LB", potion = "D-UP", lock = "R3", loadout = "", help = "", Q = "LT+X", E = "LT+Y", R = "LT+B", T = "LT+RB", G = "LT+RT" },
	touch = {},
}

-- Roblox's own jump button (PlayerModule's TouchJump): 70 px on a phone, 120 on a tablet, in
-- the bottom right corner. Returns its size and its middle, measured from that corner. Ours
-- go round it, never under it [19, 21].
function CombatHud.jumpButton(screen: Vector2): (number, Vector2)
	local small = math.min(screen.X, screen.Y) <= 500
	local size = if small then 70 else 120
	local x = -(size * 1.5 - 10) + size / 2
	local y = if small then -size - 20 + size / 2 else -size * 1.75 + size / 2
	return size, Vector2.new(x, y)
end

-- where each touch button's middle is, from the jump button's middle, on a 70 px jump button
-- (a tablet's are scaled with its bigger one). `tall`: a phone held upright; `short`: on its
-- side, where the top of the screen belongs to the tracker.
CombatHud.TOUCH = {
	attack = { -88, -7, 84 },
	heavy = { -164, -12, 56 },
	dodge = { 2, -87, 62 },
	block = { -72, -103, 58 },
	G = { 10, -161, 60 },
	T = { -56, -173, 54 },
	R = { -124, -151, 54 },
	E = { -132, -78, 54 },
	Q = { -184, -64, 54 },
	potion = { tall = { 24, -233, 48 }, short = { -228, -14, 48 } },
	lock = { tall = { -40, -239, 48 }, short = { -242, -66, 48 } },
	raise = { -187, -126, 52 }, -- (a Gravecaller's, while something lies here to raise)
	host = { tall = { -104, -227, 48 }, short = { -300, -92, 46 } }, -- (a Gravecaller's: their lineup comes, or goes back)
	heir = { tall = { -182, -188, 52 }, short = { -246, -122, 50 } }, -- (whom THE SYSTEM chose: client/Heir makes it)
}

-- ── small builders ────────────────────────────────────────────────────────────
-- a press or a release on a button (a signal a test's stand-in button lacks is skipped)
local function on(obj: any, signal: string, fn: (...any) -> ())
	local ok, sig = pcall(function()
		return obj[signal]
	end)
	if ok and sig then
		sig:Connect(fn)
	end
end

local function label(props: any): TextLabel
	local d: any = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		FontFace = F.display,
		TextColor3 = C.text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
	}
	for k, v in props do
		d[k] = v
	end
	return new("TextLabel", d)
end

-- a plate (docs/GUI.md): graphite, one thin silver keyline; a colour on the edge only when the
-- plate is about a danger or a find
local function plate(props: any, edge: Color3?, alpha: number?): Frame
	local d: any = { BackgroundColor3 = C.panel, BackgroundTransparency = math.min(alpha or 0.12, 0.16), BorderSizePixel = 0 }
	for k, v in props do
		d[k] = v
	end
	local f = new("Frame", d)
	new("UICorner", { CornerRadius = Theme.round(10), Parent = f })
	new("UIStroke", { Color = edge or C.strokeHi, Transparency = if edge then 0.5 else 0.66, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = f })
	return f
end

-- (every bar in a fight: a crisp edge, lit from above)
local function bevel(f: Frame, r: number)
	new("UICorner", { CornerRadius = UDim.new(0, r), Parent = f })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.45, Color3.new(0.9, 0.9, 0.9)), ColorSequenceKeypoint.new(1, Color3.new(0.62, 0.62, 0.62)) }), Parent = f }) -- art: light and shade over any colour
end

-- A METER (docs/GUI.md): a slim bar with nothing on it. What was just lost stays pale behind
-- it and drains after a moment [8]. Its tag and its number stand beside the bar, never on it, on
-- the line `o.words` px over (or under, when negative) it.
--	m.track   the whole thing (its place, its name)     m.line   the bar itself (ticks go on it)
local function meter(parent: Instance, o: any): any
	local color: Color3 = o.color
	local h: number = o.height
	local over = o.words or 0
	local holder = new("Frame", {
		Name = o.name,
		BackgroundTransparency = 1,
		Size = o.size or UDim2.new(1, 0, 0, h + math.abs(over)),
		Position = o.position,
		LayoutOrder = o.order or 0,
		Parent = parent,
	})
	local line = new("Frame", {
		Name = "Track",
		BackgroundColor3 = C.shade,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, if over > 0 then over else 0),
		Size = UDim2.new(1, 0, 0, h),
		Parent = holder,
	}, { Kit.corner(3), new("UIStroke", { Color = C.strokeHi, Thickness = 1, Transparency = 0.72, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
	local ghost = new("Frame", { Name = "Ghost", BackgroundColor3 = color:Lerp(WHITE, 0.6), BackgroundTransparency = 0.35, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = line }, { Kit.corner(3) })
	local fill = new("Frame", { Name = "Fill", BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = line })
	bevel(fill, 3)
	local m: any = { track = holder, line = line, fill = fill, ghost = ghost, color = color, value = 1, pale = 1, hold = 0, h = h }
	if o.tag then
		local y = if over > 0 then 0 else h + 2
		local lh = math.max(12, math.abs(over) - 2)
		m.tag = label({ Name = "Tag", Text = o.tag, Position = UDim2.fromOffset(0, y), Size = UDim2.new(0, 50, 0, lh), FontFace = F.displayMed, TextSize = o.small or 12, TextColor3 = C.sub, TextStrokeTransparency = 0.6, Visible = o.showTag ~= false, ZIndex = 3, Parent = holder })
		m.text = label({ Name = "Value", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, y), Size = UDim2.new(1, -30, 0, lh), FontFace = F.title, TextSize = o.text or 12, TextColor3 = o.ink or WHITE, TextStrokeTransparency = 0.55, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3, Parent = holder })
	end
	return m
end
-- (a sliver of a round bar is a dot, never narrower than it is tall)
local function barSize(m: any, share: number): UDim2
	return UDim2.new(share, if share > 0 and share < 0.05 then math.floor(math.min(m.h, 6) * (1 - share / 0.05)) else 0, 1, 0)
end
local function setMeter(m: any, value: number, max: number, text: string?)
	local share = if max > 0 then math.clamp(value / max, 0, 1) else 0
	if share < m.value - 0.004 then
		-- what was just lost stays pale for a moment, then drains (step)
		m.pale = math.max(m.pale, m.value)
		m.hold = 0.35
	elseif share > m.pale then
		m.pale = share
	end
	m.value = share
	m.fill.Size = barSize(m, share)
	m.ghost.Size = barSize(m, m.pale)
	if m.text then
		m.text.Text = text or string.format("%d / %d", math.floor(value + 0.5), math.floor(max + 0.5))
	end
end
local function stepMeter(m: any, dt: number)
	if m.pale > m.value then
		if m.hold > 0 then
			m.hold -= dt
		else
			m.pale = math.max(m.value, m.pale - dt * 0.9)
			m.ghost.Size = barSize(m, m.pale)
		end
	end
end

-- a diamond pip: lit or not (dodge charges, the chain's steps, a boss's phases, rooms)
local function pip(parent: Instance, size: number, order: number, color: Color3): Frame
	local holder = new("Frame", { Name = "Pip", BackgroundTransparency = 1, Size = UDim2.fromOffset(size + 2, size + 2), LayoutOrder = order, Parent = parent })
	local d = new("Frame", { Name = "Mark", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size * 0.72, size * 0.72), Rotation = 45, BackgroundColor3 = color, BorderSizePixel = 0, Parent = holder })
	new("UIStroke", { Color = color, Thickness = 1, Transparency = 0.45, Parent = d })
	return holder
end
local function lightPip(holder: Instance, on: boolean, color: Color3?)
	local d = holder:FindFirstChild("Mark") :: Frame?
	if d then
		if color then
			d.BackgroundColor3 = color
		end
		d.BackgroundTransparency = if on then 0 else 0.85
	end
end

-- a keycap: the bind a control answers to [20]
local function keycap(parent: Instance, text: string, order: number?): TextLabel
	return new("TextLabel", {
		Name = "Key",
		BackgroundColor3 = C.shade,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(0, 21),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = text,
		FontFace = F.title,
		TextSize = 14,
		TextColor3 = C.text,
		LayoutOrder = order or 0,
		Parent = parent,
	}, {
		Kit.corner(5),
		new("UIStroke", { Color = C.strokeHi, Thickness = 1, Transparency = 0.7, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		new("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) }),
	})
end

local function seconds(s: number): string
	local t = math.max(0, math.floor(s + 0.5))
	return string.format("%d:%02d", t // 60, t % 60)
end

-- ── the HUD ───────────────────────────────────────────────────────────────────
-- a place as white as paper (the end of THE SYSTEM's fight): what stands over it gets a darker ground
function CombatHud:setBright(on: boolean)
	if self.bright == on then
		return
	end
	self.bright = on
	local f = self.vitals
	local g = f and f:FindFirstChild("Shade") and f.Shade:FindFirstChild("Vitals")
	if g then
		local P = NumberSequenceKeypoint.new
		g.Transparency = NumberSequence.new(if on then { P(0, 0.08), P(0.62, 0.14), P(1, 1) } else { P(0, 0.42), P(0.55, 0.66), P(1, 1) })
	end
end
function CombatHud.new(gui: Instance, opts: any?): any
	local o = opts or {}
	local self = setmetatable({}, CombatHud)
	self.gui = gui
	self.moveOf = o.moveOf or function()
		return nil
	end
	self.awakenedColor = o.awakenedColor
	self.elementColor = o.elementColor or function()
		return C.accent
	end
	self.onAction = o.onAction or function() end
	self.onUnseen = o.onUnseen
	-- is a scene, or its words, over the screen? (client/Cinematics)
	self.scene = o.scene or function()
		return false
	end
	self.visible = false
	-- what it was last told, so a new layout can be painted at once
	self.s = { identity = { rank = 0 }, vitals = {}, slots = {}, ready = {}, dungeon = nil, nearby = nil, target = nil, hits = 0, hitAge = 99 }
	self.clock = 0
	self.wokeAt = 0
	self.quiet = false
	self.uses = {}
	self.did = {} -- (each control, how often it was used: client/UI/FirstTips)
	self:layout(o.screen, o.input)
	return self
end

function CombatHud:act(action: string, data: any?)
	if action ~= "respond" and action ~= "help" and action ~= "back" and action ~= "mount" and action ~= "sprint" and action ~= "dash" and action ~= "dodge" then
		self:wake()
	end
	local ok, err = pcall(self.onAction, action, data)
	if not ok then
		warn("[CombatHud] " .. action .. ": " .. tostring(err))
	end
end

-- (re)build everything for a screen and an input
function CombatHud:layout(screen: Vector2?, input: string?)
	local size = screen
	if not size or size.X < 50 then
		local ok, abs = pcall(function()
			return (self.gui :: any).AbsoluteSize
		end)
		size = if ok and typeof(abs) == "Vector2" and abs.X > 50 then abs else (self.screen or Vector2.new(1280, 720))
	end
	local kind = input or self.input or "keys"
	if self.root and self.screen == size and self.input == kind then
		return
	end
	self.screen = size
	self.input = kind
	self.touch = kind == "touch"
	self.trackKey, self.bossKey, self.partyKey, self.targetRank, self.targetLocked = nil, nil, nil, nil, nil
	self.shoutOn, self.shoutKey = nil, nil
	self.wide = size.X >= 700
	if self.root then
		self.root:Destroy()
		self.bar, self.strip = nil, nil -- (a touch screen has no strip: the old one isn't kept)
	end
	if self.touchLayer then
		self.touchLayer:Destroy()
		self.touchLayer = nil
	end
	-- one scale for everything but the thumb buttons: a phone's width, or a desktop's height
	local scale = if self.wide then math.clamp(size.Y / 810, 0.84, 1.2) else math.clamp(size.X / 390, 0.78, 1.08)
	self.scale = scale
	self.w, self.h = size.X / scale, size.Y / scale
	self.root = new("Frame", { Name = "CombatHud", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1 / scale, 1 / scale), Visible = self.visible, Parent = self.gui }, {
		new("UIScale", { Scale = scale }),
	})
	self.m = if self.wide then 16 else 10
	self:buildHurt()
	self:buildVitals()
	self:buildTracker()
	self:buildBoss()
	self:buildGame()
	self:buildTarget()
	self:buildParty()
	self:buildCombo()
	if self.touch then
		self:buildTouch()
		self:buildFocus()
	else
		self:buildBar()
		self:buildFocus()
		self:buildStrip()
	end
	self:buildMoments()
	self:buildDown()
	self:paintAll()
end

-- AWAKE OR QUIET. In a fight everything is here; a few seconds after one, in the street, the moves,
-- the hints and (on touch) all but ATTACK, DASH and RUN step off, and come back with the first
-- blow, move, target or hurt. Inside a Gate it is always awake.
CombatHud.QUIET_AFTER = 7
CombatHud.FIGHT_FOR = 7 -- (seconds after the last blow a fight's marks stay: Focus, the string of blows)
CombatHud.HINT_USES = 3 -- (a control's hint goes once it has been used this often; the help key brings them back)
function CombatHud:wake(still: boolean?)
	self.wokeAt = self.clock
	if not still then
		self.foughtAt = self.clock
	end
	if self.quiet then
		self:setQuiet(false)
	end
end
function CombatHud:setQuiet(on: boolean)
	self.quiet = on
	if on and self.strip then
		self.strip.Visible = false
	end
	if self.bar then
		self.bar.Visible = self.s.identity.class ~= nil and not on
	end
	if self.touchLayer then
		for _, name in { "Do_block", "Do_potion", "Do_lock" } do
			local b = self.touchLayer:FindFirstChild(name)
			if b then
				b:SetAttribute("Quiet", on)
			end
		end
	end
	self:paintActions()
end
-- IS A FIGHT ON: a blow, a move, a target or a hurt a moment ago; not lying down, and nothing open
-- over it. (Being inside a Gate is not enough: a quiet hall is no fight.)
function CombatHud:fighting(): boolean
	return self.foughtAt ~= nil and self.clock - self.foughtAt < CombatHud.FIGHT_FOR and not self.menuUp and not (self.downPlate ~= nil and self.downPlate.Visible)
end
-- THE FIGHT'S OVER (you fell, left a Gate, walked off, a new body): every mark it left goes at once,
-- the count, the string, a combo's name, Focus, a move's title, the target, the last blow.
function CombatHud:settle()
	local s = self.s
	s.hits, s.hitAge, s.focus, s.string, s.target, s.note = 0, 99, nil, nil, nil, nil
	self.comboAt, self.foughtAt, self.deltaS, self.attackHeld = nil, nil, nil, nil
	self.hurtAmount = 0
	if s.uncounted and s.uncounted.down ~= true then
		self:setUncounted({ share = s.uncounted.share, down = true })
	end
	self:dropMoment()
	if self.delta then
		self.delta.TextTransparency, self.delta.TextStrokeTransparency = 1, 1
	end
	self.combo.Visible, self.comboName.Visible = false, false
	self:paintFocus()
	self:paintString()
	self:paintNote()
	self:paintTarget()
	if s.dungeon == nil and s.game == nil and not self.quiet then
		self:setQuiet(true)
	end
end
-- (a menu or a panel opens over the fight: its passing marks step back until it closes)
-- `inHand`: the small fight menu. Under anything else the thumb buttons go: they showed through a
-- window's dim, round its lower corner
function CombatHud:setMenu(open: boolean, inHand: boolean?)
	local away = open and not inHand
	if self.handsAway ~= away then
		self.handsAway = away
		if away and self.touch and self.guardHeld then
			self:holdBlock(false) -- (a finger on BLOCK: its button is gone before it lets go)
		end
		self:paintTouch()
	end
	if self.menuUp == open then
		return
	end
	self.menuUp = open
	if open then
		-- (an answer to a press isn't a mark of the fight: it goes on over the menu)
		local said = self.s.note
		if said and said.plain and self.onUnseen then
			self.onUnseen(said.text, said.tone)
		end
		self.s.hits, self.s.hitAge, self.s.string, self.s.note, self.comboAt = 0, 99, nil, nil, nil
		self.combo.Visible, self.comboName.Visible = false, false
		self:dropMoment()
	end
	self:paintFocus()
	self:paintString()
	self:paintNote()
end
-- (the control hints over the moves: new keys, or someone new to this, get them again)
function CombatHud:teach()
	self.uses = {}
	self:paintActions()
end
-- a control was used: after three times its hint has done its work
function CombatHud:used(action: string)
	local id = if action == "dash" then "dodge" else action
	local n = (self.uses[id] or 0) + 1
	self.uses[id] = n
	if n == CombatHud.HINT_USES then
		self:paintActions()
	end
end

function CombatHud:setVisible(on: boolean)
	self.visible = on
	if self.root then
		self.root.Visible = on
	end
	self:paintTouch()
end
-- the thumb buttons: there while you walk and fight, gone under a window and a Gate's results
function CombatHud:paintTouch()
	if self.touchLayer then
		self.touchLayer.Visible = self.visible and self.s.summary == nil and not self.handsAway and not (self.downPlate and self.downPlate.Visible) -- (down: nothing of it does anything, and it lay over GIVE UP)
	end
end
function CombatHud:holdBlock(on: boolean)
	self.guardHeld = on
	self:act("block", { on = on })
end

-- ── vitals: rank, class, Health, MP, dodge charges, potions [1] ─────────────────
-- THE PLAYER'S PLATE: your class's mark with your rank on its corner; beside it your class, your
-- Health and MP, and under them dodges, potions and what is on you. Nothing behind it but a soft
-- shade, so it is read against any street and hides none of it.
function CombatHud:buildVitals()
	local wide = self.wide
	local w = if wide then 292 else 184
	local mark = if wide then 48 else 34
	local x = mark + 10
	local f = new("Frame", { Name = "Vitals", BackgroundTransparency = 1, Position = UDim2.fromOffset(self.m, self.m), Size = UDim2.fromOffset(w, if wide then 80 else 68), Parent = self.root })
	new("Frame", { Name = "Shade", BackgroundColor3 = C.shade, BorderSizePixel = 0, Position = UDim2.fromOffset(-self.m, -10), Size = UDim2.new(1, self.m + 60, 1, 18), ZIndex = 0, Parent = f }, {
		new("UIGradient", { Name = "Vitals", Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.42), NumberSequenceKeypoint.new(0.55, 0.66), NumberSequenceKeypoint.new(1, 1) }) }),
	})
	self.vitals = f
	local id = new("Frame", { Name = "Identity", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, mark), Parent = f })
	self.badgeAt = new("Frame", { Name = "Badge", BackgroundTransparency = 1, Size = UDim2.fromOffset(mark, mark), Parent = id })
	self.nameLabel = label({ Name = "Name", Position = UDim2.fromOffset(x, -1), Size = UDim2.new(1, -x - 86, 0, 17), FontFace = F.title, TextSize = if wide then 17 else 13, TextStrokeTransparency = 0.6, TextTruncate = Enum.TextTruncate.AtEnd, Parent = id })
	self.subLabel = label({ Name = "Sub", Position = UDim2.fromOffset(x, if wide then 62 else 54), Size = UDim2.new(1, -x, 0, 16), FontFace = F.displayMed, TextSize = if self.wide then 13 else 12, TextColor3 = C.sub, TextStrokeTransparency = 0.6, TextTruncate = Enum.TextTruncate.AtEnd, Visible = false, Parent = id })
	-- (thick enough to read in the corner of an eye, mid-fight)
	local hpH, mpH = if wide then 15 else 11, if wide then 7 else 5
	local top = if wide then 20 else 18
	self.hp = meter(f, { name = "Health", tag = "HP", showTag = false, color = K.hp, height = hpH, words = top, text = if wide then 16 else 13, position = UDim2.fromOffset(x, -1), size = UDim2.new(1, -x, 0, top + hpH) })
	self.mp = meter(f, { name = "Mana", tag = "MP", color = K.mp, height = mpH, words = -16, text = if wide then 13 else 12, ink = C.text, position = UDim2.fromOffset(x, top + hpH + 3), size = UDim2.new(1, -x, 0, mpH + 16) })
	self.mp.tag.Visible = false
	-- (a notch at each quarter: how much is left, without the number)
	for i = 1, 3 do
		new("Frame", { Name = "Notch", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(i / 4, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = C.shade, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 3, Parent = self.hp.line })
	end
	-- (what the last blow took, or a heal gave, beside your Health for a moment)
	-- (on a phone the Gate's plate stands right beside your bars: it comes under your class's mark)
	self.deltaAt = if wide then UDim2.new(1, 8, 0, 14) else UDim2.fromOffset(0, mark + 8)
	self.delta = label({ Name = "Delta", AnchorPoint = Vector2.new(0, 0), Position = self.deltaAt, Size = UDim2.fromOffset(70, 18), FontFace = F.title, TextSize = 14, TextStrokeTransparency = 0.5, TextTransparency = 1, Parent = f })
	-- (a Tanker) THE GUARD: how much of each blow it takes, draining as it runs out; full and lit
	-- while you hold a block
	self.guard = meter(f, { name = "GuardMeter", tag = "GUARD", color = K.guard, height = 6, words = -15, text = if wide then 13 else 12, small = if wide then 13 else 12, ink = C.text, position = UDim2.fromOffset(x, top + hpH + mpH + 22), size = UDim2.new(1, -x, 0, 21) })
	self.guard.track.Visible = false
	self.reserveY = top + hpH + mpH + 5
	local row = new("Frame", { Name = "Reserves", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, self.reserveY), Size = UDim2.new(1, -x, 0, 16), Parent = f }, { Kit.list(5, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center) })
	self.dodgeTag = label({ Name = "DodgeTag", Text = "DASH", Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, FontFace = F.displayMed, TextSize = if self.wide then 13 else 12, TextColor3 = C.sub, TextStrokeTransparency = 0.6, LayoutOrder = 1, Parent = row })
	self.dodgePips = new("Frame", { Name = "Dodges", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 14), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, Parent = row }, { Kit.list(1, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center) })
	-- (the dash's cooldown: fills as the next charge comes back; hidden when every charge is in hand. Under
	-- its word: in the row it pushed the potions into the MP number of anyone with a fourth charge)
	self.dashCd = new("Frame", { Name = "DashCooldown", BackgroundColor3 = C.shade, BackgroundTransparency = 0.35, BorderSizePixel = 0, Position = UDim2.fromOffset(x, self.reserveY + 15), Size = UDim2.fromOffset(if self.wide then 33 else 30, 3), Visible = false, Parent = f }, { Kit.round() })
	self.dashCdFill = new("Frame", { Name = "Fill", BackgroundColor3 = C.accent, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), Parent = self.dashCd }, { Kit.round() })
	self.potionLabel = label({ Name = "Potions", Text = "", Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, FontFace = F.displayMed, TextSize = if self.wide then 13 else 12, TextColor3 = K.heal, TextStrokeTransparency = 0.6, LayoutOrder = 4, Parent = row })
	-- what's on you: burning, poisoned, chilled... (the server's Status attribute), one word each
	-- (and beside it how far your class's own way has come (Hunter/ClassWays), or the MP a fight just earned
	-- and why. One line under your bars, two on a phone: to the right of them a boss's name or the Gate's
	-- plate stands)
	self.extras = new("Frame", { Name = "Extras", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, self.reserveY + 17), Size = if wide then UDim2.fromOffset(380, 16) else UDim2.new(1, -x, 0, 0), AutomaticSize = if wide then Enum.AutomaticSize.None else Enum.AutomaticSize.Y, Parent = f }, { Kit.list(if wide then 10 else 1, if wide then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical) })
	self.statusLabel = label({ Name = "Status", Text = "", Size = if wide then UDim2.fromOffset(0, 16) else UDim2.new(1, 0, 0, 0), AutomaticSize = if wide then Enum.AutomaticSize.X else Enum.AutomaticSize.Y, TextWrapped = not wide, FontFace = F.title, TextSize = if self.wide then 13 else 12, TextColor3 = K.danger, TextStrokeTransparency = 0.5, LayoutOrder = 1, Visible = false, Parent = self.extras })
	self.way = label({ Name = "Way", Text = "", Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, FontFace = F.displayMed, TextSize = if wide then 13 else 12, TextColor3 = C.sub, TextStrokeTransparency = 0.5, LayoutOrder = 2, Visible = false, Parent = self.extras })
	self.mpGain = label({ Name = "MpGain", Text = "", Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, FontFace = F.displayMed, TextSize = if wide then 13 else 12, TextColor3 = K.mp, TextStrokeTransparency = 0.5, TextTransparency = 1, LayoutOrder = 3, Visible = false, Parent = self.extras })
	self.vitals = f
end

function CombatHud:setIdentity(id: any)
	self.s.identity = id or { rank = 0 }
	self:paintIdentity()
end
function CombatHud:paintIdentity()
	local id = self.s.identity
	local rank = tonumber(id.rank) or 0
	for _, c in self.badgeAt:GetChildren() do
		c:Destroy()
	end
	-- YOUR CLASS, by the health bar: its mark, your rank on its corner, and its name in its colour
	-- ("No class yet" when there isn't one)
	local classId = id.class and string.lower(id.class) or nil
	local class = classId and Theme.classes[classId]
	local size = self.badgeAt.Size.X.Offset
	if class then
		local cb = HunterUi.classBadge(classId, size)
		cb.Name = "ClassMark"
		cb.Parent = self.badgeAt
		if rank >= 1 then
			local b = HunterUi.rankBadge(rank, 20)
			b.Position = UDim2.fromOffset(size - 14, size - 14)
			b.Parent = self.badgeAt
			Kit.raise(b, 5)
		end
	elseif rank >= 1 then
		HunterUi.rankBadge(rank, size).Parent = self.badgeAt
	end
	self.nameLabel.Text = if class then class.name elseif rank >= 1 then "No class yet" else "Civilian"
	self.nameLabel.TextColor3 = if class then class.color:Lerp(WHITE, 0.15) else C.text
	local rankWords = if rank >= 1 then string.format("%s-RANK", RANKS[rank] or "?") else nil
	self.subLabel.Text = if rankWords then rankWords .. " HUNTER" else "No license. Get clear, or help someone."
	self.subLabel.Visible = rank < 1
	self.hunter = rank >= 1
	self.mp.track.Visible = id.class ~= nil
	-- (on touch the DASH and POTION buttons carry their own counts; the MP number has the line)
	self.vitals.Reserves.Visible = not (self.touch and id.class ~= nil) and (rank >= 1 or id.class ~= nil)
	self:paintActions()
end

-- (a blow taken in red, a heal in green, with its sign: it adds up while they keep coming)
function CombatHud:showDelta(d: number)
	if self.s.uncounted then
		return
	end
	local s = self.deltaS
	if s and s.age < 0.6 and (s.sum < 0) == (d < 0) then
		s.sum += d
		s.age = 0
	else
		s = { sum = d, age = 0 }
	end
	self.deltaS = s
	self.delta.Text = string.format("%s%d", if s.sum > 0 then "+" else "-", math.floor(math.abs(s.sum) + 0.5))
	self.delta.TextColor3 = if s.sum > 0 then K.heal else K.danger
end
function CombatHud:setVitals(v: any)
	local s = self.s.vitals
	-- (a whole reading, Health and all: what isn't in it is over. A loop over it never meets what is nil, and
	-- one stun left STUNNED under your bars for the rest of the fight)
	if v.hp ~= nil then
		for k in s do
			if v[k] == nil then
				s[k] = nil
			end
		end
	end
	for k, val in v do
		s[k] = val
	end
	self:paintVitals()
end
function CombatHud:paintVitals()
	local v = self.s.vitals
	if v.maxHp then
		local now, was = tonumber(v.hp) or 0, self.lastHp
		if was and self.lastMax == v.maxHp and math.abs(now - was) >= math.max(2, v.maxHp * 0.015) then
			self:showDelta(now - was)
		end
		self.lastHp, self.lastMax = now, v.maxHp
		setMeter(self.hp, v.hp or 0, v.maxHp)
		if now < v.maxHp * 0.98 then
			self:wake()
		end
		self.lowHealth = (v.hp or 0) / math.max(1, v.maxHp) < 0.25 and (v.hp or 0) > 0
	end
	if v.manaMax and v.manaMax > 0 then
		setMeter(self.mp, v.mana or 0, v.manaMax)
	end
	if self.s.uncounted then
		-- (nobody can count you, you neither. How full they are stays to be seen: you need that)
		self.hp.text.Text, self.mp.text.Text = "?", "?"
	end
	-- (a Tanker's guard, up or not: an empty bar says it is down)
	local tank = string.lower(tostring(self.s.identity.class or "")) == "tanker"
	self.guard.track.Visible = tank
	self.extras.Position = UDim2.fromOffset(self.extras.Position.X.Offset, self.reserveY + (if tank then 39 else 17))
	if tank then
		local left, total = tonumber(v.guardLeft) or 0, math.max(0.1, tonumber(v.guardTime) or 1)
		if v.blocking == true then
			setMeter(self.guard, 1, 1, "BLOCKING")
		elseif left > 0.05 then
			setMeter(self.guard, left, total, string.format("%d%%  %ds", tonumber(v.guardCut) or 0, math.ceil(left)))
		else
			setMeter(self.guard, 0, 1, "DOWN")
		end
		self.guard.ghost.Visible = false
	end
	-- dodge charges as pips [11]
	local max = tonumber(v.dodgeMax) or 0
	self.dodgeTag.Visible = max > 0
	self.dodgePips.Visible = max > 0
	local pips = self.dodgePips:GetChildren()
	local have = 0
	for _, c in pips do
		if c.Name == "Pip" then
			have += 1
		end
	end
	if have ~= max then
		for _, c in pips do
			if c.Name == "Pip" then
				c:Destroy()
			end
		end
		for i = 1, max do
			pip(self.dodgePips, 11, i, C.accent)
		end
	end
	local i = 0
	for _, c in self.dodgePips:GetChildren() do
		if c.Name == "Pip" then
			i += 1
			lightPip(c, c.LayoutOrder <= (tonumber(v.dodges) or 0))
		end
	end
	local cd = math.clamp(tonumber(v.dashCd) or 0, 0, 1)
	self.dashCd.Visible = max > 0 and cd > 0.01 and self.vitals.Reserves.Visible
	self.dashCdFill.Size = UDim2.fromScale(1 - cd, 1)
	self.potionLabel.Text = if v.potions ~= nil then string.format("POTION %d", v.potions) else ""
	self.potionLabel.TextColor3 = if (tonumber(v.potions) or 0) > 0 then K.heal else C.faint
	local STATUS_WORD = { burn = "BURNING", poison = "POISONED", bleed = "BLEEDING", chill = "CHILLED", root = "WEBBED", blind = "BLINDED", stun = "STUNNED", weaken = "WEAKENED", hush = "HUSHED" }
	local words = {}
	for kind in string.gmatch(tostring(v.status or ""), "[^,]+") do
		table.insert(words, STATUS_WORD[kind] or string.upper(kind))
	end
	self.statusLabel.Text = table.concat(words, "  ·  ")
	self.statusLabel.Visible = #words > 0
	self:paintActions()
	self:paintCosts()
end

-- ── the tracker: the Gate you're in, or the city round you [3] ──────────────────
local KIND_WORD = { weekly = "WEEKLY GATE", tower = "TOWER", raid = "RAID", ["break"] = "DUNGEON BREAK", red = "RED GATE", double = "DOUBLE DUNGEON", duel = "DUEL" }
local ROOM_WORD = { halls = "HALLS", ["break"] = "BREAK", boss = "BOSS ROOM" }

function CombatHud:buildTracker()
	local wide = self.wide
	local w = if wide then 268 else 180
	local f = plate({ Name = "Tracker", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -self.m, 0, self.m), Size = UDim2.fromOffset(w, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = self.root })
	Kit.padding(8, 10, 9, 10).Parent = f
	Kit.list(4).Parent = f
	local headH = 24
	-- the Gate's badge, and beside it its name over its kind; a long name ("THE GURO STATION
	-- GATE" on a phone) takes a second line rather than an "..."
	local head = new("Frame", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, headH), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 0, Parent = f })
	self.gateAt = new("Frame", { Name = "Gate", BackgroundTransparency = 1, Size = UDim2.fromOffset(headH, headH), Parent = head })
	self.trackWords = new("Frame", { Name = "Words", BackgroundTransparency = 1, Position = UDim2.fromOffset(headH + 6, 0), Size = UDim2.new(1, -headH - 6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = head }, { Kit.list(3) })
	self.trackTitle = label({ Name = "Title", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.title, TextSize = if wide then 17 else 13, TextWrapped = true, LayoutOrder = 1, Parent = self.trackWords })
	self.trackKind = label({ Name = "Kind", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.title, TextSize = if self.wide then 13 else 12, TextColor3 = C.accentHi, TextWrapped = true, LayoutOrder = 2, Parent = self.trackWords })
	-- (on a phone the way out sits beside the room and what's left of it: the plate stays short
	-- and the Gate's name keeps the whole first row)
	local rows: Instance = f
	if not wide then
		local mid = new("Frame", { Name = "Mid", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 2, Parent = f })
		rows = new("Frame", { Name = "Rows", BackgroundTransparency = 1, Size = UDim2.new(1, -54, 1, 0), Parent = mid }, { Kit.list(4) })
		self.trackMid = mid
	else
		self.trackMid = nil
	end
	-- the room: a pip each, the one you're in lit [3]
	local room = new("Frame", { Name = "Room", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 2, Parent = rows }, { Kit.list(7, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center) })
	self.roomPips = new("Frame", { Name = "Pips", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 14), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 1, Parent = room }, { Kit.list(1, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center) })
	self.roomLabel = label({ Name = "RoomLabel", Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, FontFace = F.title, TextSize = if self.wide then 13 else 12, TextColor3 = C.text, LayoutOrder = 2, Parent = room })
	self.trackRoom = room
	-- monsters left: the number, and how much of the room is done
	-- (on a wide screen the bar runs under the whole line: what you've found has its right end)
	local left = new("Frame", { Name = "Left", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if wide then 21 else 16), LayoutOrder = 3, Parent = rows })
	self.leftLabel = label({ Name = "LeftLabel", Size = UDim2.new(0.56, 0, 0, 16), FontFace = F.title, TextSize = if self.wide then 13 else 12, TextColor3 = C.text, Parent = left })
	local leftBack = new("Frame", { Name = "Done", AnchorPoint = if wide then Vector2.new(0, 1) else Vector2.new(1, 0.5), Position = if wide then UDim2.fromScale(0, 1) else UDim2.new(1, 0, 0.5, 0), Size = UDim2.new(if wide then 1 else 0.42, 0, 0, 3), BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Parent = left }, { Kit.round() })
	self.leftFill = new("Frame", { Name = "Fill", BackgroundColor3 = C.accent, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), Parent = leftBack }, { Kit.round() })
	self.trackLeft, self.leftBack = left, leftBack
	-- what you have from it so far (money, crystals, things): at the end of this line on a wide
	-- screen, beside the room and what's left on a phone, so the plate grows no taller
	self.gotRow = Pickups.total(if wide then left else self.trackMid, wide)
	-- (going in together) carried: the tag, and the share you keep; a fork left open or split
	self.carryTag = label({ Name = "Carried", Size = UDim2.new(1, 0, 0, 15), FontFace = F.title, TextSize = if self.wide then 13 else 12, TextColor3 = K.gold, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 1, Visible = false, Parent = f })
	-- (a way on you picked: how its own thing stands, server/HunterLive/DungeonWays.view)
	self.wayRow = label({ Name = "Way", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.title, TextSize = if self.wide then 14 else 13, TextColor3 = C.accentHi, TextWrapped = true, LayoutOrder = 4, Visible = false, Parent = f })
	self.forkRow = label({ Name = "Fork", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.title, TextSize = if self.wide then 13 else 12, TextColor3 = C.accentHi, TextWrapped = true, LayoutOrder = 4, Visible = false, Parent = f })
	self.objective = label({ Name = "Objective", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.uiMedium, TextSize = if wide then 13 else 12, TextColor3 = C.sub, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 5, Parent = f })
	-- THE RED GATE'S TWO WAYS OUT (server/HunterLive/RedForest view: d.forest): the clock and the
	-- bosses, two big numbers side by side with one word under each, in place of the long line
	local two = new("Frame", { Name = "Forest", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if wide then 54 else 44), LayoutOrder = 5, Visible = false, Parent = f })
	local function way(name: string, at: number, word: string): (TextLabel, TextLabel)
		local box = new("Frame", { Name = name, BackgroundColor3 = C.panelHi, BackgroundTransparency = 0.15, BorderSizePixel = 0, Position = UDim2.new(at, if at > 0 then 13 else 0, 0, 4), Size = UDim2.new(0.5, -13, 1, -4), Parent = two }, { Kit.corner(8) })
		local n = label({ Name = "Number", Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, 0, 0, if wide then 28 else 22), FontFace = F.title, TextSize = if wide then 28 else 22, TextXAlignment = Enum.TextXAlignment.Center, Parent = box })
		local t = label({ Name = "Word", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -3), Size = UDim2.new(1, 0, 0, 14), Text = word, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Center, Parent = box })
		return n, t
	end
	self.forestClock, self.forestWord = way("Clock", 0, "stay alive")
	self.forestBosses = way("Bosses", 0.5, if wide then "bosses dead" else "bosses")
	label({ Name = "Or", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 2), Size = UDim2.fromOffset(24, 16), Text = "or", FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.faint, TextXAlignment = Enum.TextXAlignment.Center, Parent = two })
	self.forest = two
	-- what you can do from here: the way out of a Gate; in the city, answer the Gate near you,
	-- help someone, the loadout, back to your life
	local actions = new("Frame", { Name = "Do", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 6, Parent = f }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local function button(name: string, order: number, color: Color3, action: string, beside: boolean?): TextButton
		local b = new("TextButton", {
			Name = name,
			AutoButtonColor = true,
			BackgroundColor3 = if name == "Respond" then C.accent elseif name == "Leave" then C.crimsonLo else C.panelHi,
			BorderSizePixel = 0,
			Size = if wide then UDim2.fromOffset(0, if self.touch then 44 else 26) else UDim2.new(0.5, -3, 0, 44), -- (a thumb needs 44)
			AutomaticSize = if wide then Enum.AutomaticSize.X else Enum.AutomaticSize.None,
			Text = "",
			FontFace = F.title,
			TextSize = if self.wide then 13 else 12,
			TextColor3 = if name == "Respond" then C.onAccent elseif name == "Leave" then C.crimsonHi else C.text,
			LayoutOrder = order,
			Parent = if beside and self.trackMid then self.trackMid else actions,
		}, {
			Kit.corner(5),
			new("UIStroke", { Color = C.strokeHi, Thickness = 1, Transparency = if name == "Respond" or name == "Leave" then 1 else 0.86, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			new("UIPadding", { PaddingLeft = UDim.new(0, if wide then 9 else 4), PaddingRight = UDim.new(0, if wide then 9 else 4) }),
		})
		b.Activated:Connect(function()
			if action == "leave" then
				-- (a cleared Gate: one press and you're out)
				if self.gateCleared then
					self.leaveArmed = nil
					self:act("leave")
					return
				end
				-- pulling out takes two presses: the first says what it is [17]
				if self.leaveArmed and self.clock - self.leaveArmed < 3 then
					self.leaveArmed = nil
					self:act("leave")
				else
					self.leaveArmed = self.clock
				end
				self:paintTracker()
			else
				self:act(action)
			end
		end)
		return b
	end
	self.respondBtn = button("Respond", 1, C.crimson, "respond")
	self.helpBtn = button("Help", 2, K.heal, "help")
	-- (the Mount key: on or off your best ride, out in the city)
	self.mountBtn = button("Ride", 2, Theme.tint.gold, "mount")
	self.loadoutBtn = button("Loadout", 3, K.guard, "loadout")
	-- (your gear: the life's Gear page, in the city and inside a Gate)
	self.gearBtn = button("Gear", 3, Theme.tint.green, "bag")
	self.backBtn = button("Back", 4, C.strokeHi, "back")
	self.leaveBtn = button("Leave", 5, C.crimson, "leave", not wide)
	self.leaveColor = self.leaveBtn.BackgroundColor3
	if not wide then
		self.leaveBtn.AnchorPoint = Vector2.new(1, 0.5)
		self.leaveBtn.Position = UDim2.fromScale(1, 0.5)
		self.leaveBtn.Size = UDim2.fromOffset(52, 44)
	end
	self.tracker = f
end

-- what the Gate gave, as the server counts it (server/HunterLive/ClearHaul): with a grade, or without
local function haulOf(d: any): any
	return if type(d) ~= "table" then nil elseif type(d.clear) == "table" then d.clear.haul else d.got
end
-- THE END: the plate comes up once the scene is over ("GATE CLEARED" lies over the middle of the
-- screen, or has the camera and hides the HUD: the plate used to play all of it unseen)
function CombatHud:showEnd(d: any)
	local ok, err = pcall(self.summary, self, d)
	if not ok then
		warn("[CombatHud] the results: " .. tostring(err)) -- (the card outside says it: UI/GateCard)
		self:closeSummary()
	end
end
function CombatHud:stepEnding(dt: number)
	local e = self.ending
	if not e then
		return
	end
	e.t += dt
	if self.scene() and e.t < 8 then
		e.seen = true
		return
	end
	-- THE BOSS'S CHEST FIRST: the results lay over it the moment the boss fell, and the owner couldn't get at it. They
	-- come once it is open and what was in it has been read; or outside, on the card there
	if e.d.state == "won" and (tonumber(e.d.hoard) or 0) > 0 then
		if not e.waits then
			e.waits = true
			if not e.seen then
				self:moment({ title = "GATE CLEARED", sub = "Open the boss's chest.", color = K.heal, hold = 2.2 })
			end
		end
		e.after = 0
		return
	elseif e.waits then
		e.after += dt
		local reading = false
		pcall(function()
			reading = (require(script.Parent:WaitForChild("ChestPop")) :: any).up() == true
		end)
		if e.after < 1.4 or (reading and e.after < 20) then
			return
		end
	end
	self.ending = nil
	-- (you walked out of it: the card outside has all of it, client/UI/GateCard)
	if e.d.state ~= "fled" or not e.d.got then
		self:showEnd(e.d)
	end
end
-- what you picked up, as it comes: a small line at the side, and the sum in the corner
function CombatHud:got(d: any)
	self.s.got = d.total
	self.trackKey = nil
	self:paintTracker()
	if not self.summaryFrame and (not self.ending or self.ending.waits) then
		self.picks:add(d)
	end
end

-- what a friend beside you just found (one thing, the best of it): the same small line, with their name
function CombatHud:mateGot(d: any)
	if not self.summaryFrame and (not self.ending or self.ending.waits) then
		self.picks:mate(d)
	end
end

function CombatHud:setDungeon(d: any, silent: boolean?)
	local before = self.s.dungeon
	if type(d) ~= "table" then
		self.s.dungeon = nil
		self.s.got = nil
		self.saying = nil
		self.ending = nil
		self.picks:clear()
		self.leaveArmed = nil
		self:setUncounted(nil)
		-- (out of the Gate: a boss moment of it goes too; a world boss's is the city's own)
		if self.s.game and not self.s.game.world then
			self.s.game = nil
		end
		self:paintTracker()
		self:paintBoss()
		self:paintGame()
		self:paintParty()
		self:paintDown()
		if before and before.opens and self.slotUi and self.bar then
			self:paintBar()
		end
		return
	end
	self.s.dungeon = d
	if before and before.id ~= d.id then
		self.s.got = nil
	end
	if (before and before.opens) ~= d.opens and self.slotUi and self.bar then
		self:paintBar()
	end
	self:paintTracker()
	self:paintBoss()
	self:paintParty()
	self:paintDown()
	-- (a chest opened with the plate up, or before it: the plate counts it)
	if self.ending and self.ending.d.id == d.id then
		self.ending.d = d
	elseif self.s.summary and self.s.summary.id == d.id and before and before.state == d.state then
		local up = self.s.summary
		local was, now = haulOf(up), haulOf(d)
		if was and now and Gains.key(was) ~= Gains.key(now) then
			d.thanked = d.thanked or up.thanked
			self:showEnd(d)
		else
			-- (a friend opened their hoard, or said thanks: their row says it, and the page stays where it is)
			if type(d.results) == "table" and GroupResults.key(d.results) ~= GroupResults.key(up.results) then
				up.results = d.results
				pcall(self.paintRows, self)
			end
			if self.nextGate then
				-- (who is ready, who has gone on: the button says it)
				local n, old = self.nextGate, up.next
				up.next = d.next
				if d.next and old and ((d.next.me and not old.me) or d.next.gone ~= old.gone) then
					n.wait, n.why = nil, nil
				end
				self:paintNext()
			end
		end
	end
	if d.potions ~= nil then
		self:setVitals({ potions = d.potions })
	end
	-- the moments a dungeon has: going in, a room cleared, the boss, the end [17]
	local state = d.state
	local was = before and before.id == d.id and before.state or nil
	local rank = Theme.rankIndex(d.rank) or 0
	local rankWord = if rank >= 1 then RANKS[rank] .. "-RANK " else ""
	if silent and state ~= "won" and state ~= "lost" and state ~= "fled" then
		return
	end
	if state ~= was then
		if state == "enter" then
			self:moment({ title = d.title or (rankWord .. "GATE"), sub = rankWord .. (KIND_WORD[d.kind or "raid"] or "RAID") .. (if d.danger then "  ·  HIGH-DANGER" else "") .. (if d.objective then "  ·  " .. self:keyed(d.objective) else ""), color = if d.kind == "red" or d.danger then K.danger else C.accentHi, hold = 2.4 })
		elseif state == "cleared" and d.kind == "weekly" then
			self:moment({ title = "WEEKLY GATE CLEARED", sub = d.objective, color = K.heal, hold = 3 })
		elseif state == "cleared" and d.tower then
			self:moment({ title = "FLOOR " .. d.tower.floor .. " CLEARED", sub = "Stay to climb. Pull out to go home.", color = K.heal, hold = 2.4 })
		elseif state == "cleared" then
			local room = d.room
			self:moment({ title = "ROOM CLEARED", sub = if room and room.count and room.index and room.index < room.count then string.format("%d of %d. The way on is open.", room.index, room.count) else "The way on is open.", color = K.heal, hold = 1.8 })
		elseif state == "boss" and not d.boss then -- (its bar says who it is)
			local boss: any = {}
			self:moment({ title = string.upper(tostring(boss.name or "THE BOSS")), sub = boss.title or "The boss room", color = K.danger, hold = 2.6 })
		elseif state == "won" or state == "lost" or state == "fled" then
			self.ending = { d = d, t = 0 }
			self:stepEnding(0)
		end
	elseif before and before.boss and d.boss and (d.boss.phase or 1) > (before.boss.phase or 1) then
		self:moment({ title = string.format("PHASE %d", d.boss.phase), color = K.danger, hold = 1.1 })
	end
end

function CombatHud:setNearby(n: any)
	self.s.nearby = n
	if not self.s.dungeon then
		self:paintTracker()
	end
end

-- (the row under the kind of Gate: "Hana is in hall 2 of 4", or a clock that runs here between two words of the server's)
function CombatHud:paintWayOn(way: any)
	local row = self.wayRow
	self.wayEnds = if way and way.left then self.clock + way.left else nil
	self.wayNow = if way and way.now then tostring(way.now) else nil
	row.Visible = self.wayNow ~= nil
	if way and type(way.color) == "table" then
		self.wayColor = Color3.fromRGB(way.color[1], way.color[2], way.color[3]):Lerp(WHITE, 0.25)
	end
	row.TextColor3 = if way and way.late then K.warn else self.wayColor or C.accentHi
	self:stepWayOn()
end
function CombatHud:stepWayOn()
	if not self.wayNow then
		return
	end
	local s = self.wayEnds and math.max(0, math.ceil(self.wayEnds - self.clock))
	local words = if s then string.format("%s  %d:%02d", self.wayNow, s // 60, s % 60) else self.wayNow
	if self.wayRow.Text ~= words then
		self.wayRow.Text = words
		if s and s <= 30 then
			self.wayRow.TextColor3 = C.crimsonHi
		end
	end
end
function CombatHud:paintTracker()
	local d = self.s.dungeon
	-- (told again and again while nothing changes: only a change is drawn)
	local armedNow = self.leaveArmed ~= nil and self.clock - self.leaveArmed < 3
	local key
	if d then
		local room = d.room or {}
		local carried, fork = type(d.carried) == "table" and d.carried or {}, type(d.fork) == "table" and d.fork or {}
		key = table.concat({ "d", tostring(d.id), tostring(d.state), tostring(d.kind), tostring(d.rank), tostring(d.title), tostring(room.index), tostring(room.count), tostring(room.kind), tostring(room.left), tostring(room.total), tostring(d.objective), tostring(d.danger), tostring(d.twists), tostring(armedNow), tostring(d.boss ~= nil or d.opponent ~= nil), tostring(carried.share), tostring(fork.open), tostring(fork.left), tostring(fork.split), tostring(fork.mine), tostring(fork.otherLeft), type(d.picked) == "table" and tostring(d.picked.id) .. tostring(d.picked.now) .. tostring(d.picked.left) or "" }, "|")
	else
		local n = self.s.nearby
		key = table.concat({ "n", tostring(n and n.title), tostring(n and n.kind), tostring(n and n.rank), tostring(n and n.red), tostring(n and n.danger), tostring(n and n.canRespond), tostring(n and n.far), tostring(n and n.text), tostring(self.s.identity.class) }, "|")
	end
	if self.summaryFrame then
		key ..= if self.covered then "|covered" else "|results"
	end
	if key == self.trackKey then
		return
	end
	self.trackKey = key
	for _, c in self.gateAt:GetChildren() do
		c:Destroy()
	end
	for _, c in self.roomPips:GetChildren() do
		if c.Name == "Pip" then
			c:Destroy()
		end
	end
	local headH = self.gateAt.Size.X.Offset
	if d then
		local rank = Theme.rankIndex(d.rank) or 1
		local badge = HunterUi.gateBadge(rank, if d.kind == "red" then "red" elseif d.kind == "double" then "double" else nil, headH)
		badge.Parent = self.gateAt
		self.trackTitle.Text = HunterUi.gateName(d.title or (RANKS[rank] .. "-rank Gate"))
		local kindWord = KIND_WORD[d.kind or "raid"] or string.upper(tostring(d.kind))
		-- (a phone's plate is narrow: the short word)
		self.trackKind.Text = if self.wide then string.format("%s-RANK  ·  %s", RANKS[rank], kindWord) else string.format("%s-RANK · %s", RANKS[rank], if d.kind == "break" then "BREAK" else kindWord)
		-- (one of the two ways on: what they picked instead of the plain word)
		local way = type(d.picked) == "table" and d.picked or nil
		if way then
			self.trackKind.Text = string.format(if self.wide then "%s-RANK  ·  %s" else "%s-RANK · %s", RANKS[rank], string.upper(tostring(way.name)))
		end
		self:paintWayOn(way)
		-- (a High-Danger life's Gate: the tag, short on a phone)
		if d.danger then
			self.trackKind.Text = if self.wide then self.trackKind.Text .. "  ·  HIGH-DANGER" else string.format("%s-RANK · HIGH-DANGER", RANKS[rank])
		end
		self.trackKind.TextColor3 = if d.kind == "red" or d.kind == "break" or d.danger then C.crimsonHi else Theme.rankColors[rank]:Lerp(WHITE, 0.3)
		local room = d.room
		self.trackRoom.Visible = room ~= nil
		Pickups.paint(self.gotRow, if d.state ~= "won" or self.wide then self.s.got else nil)
		-- (a hall nobody has come out in yet has no count: "CLEAR" stood there while the foes were on their way)
		local counts = room ~= nil and room.total ~= nil and ((tonumber(room.total) or 0) > 0 or (tonumber(room.left) or 0) > 0)
		self.trackLeft.Visible = counts or room ~= nil and self.wide and self.gotRow.Visible
		self.leftBack.Visible = counts
		if not self.leftBack.Visible then
			self.leftLabel.Text = ""
		end
		if room then
			local count = math.clamp(tonumber(room.count) or 1, 1, 8)
			for i = 1, count do
				local p = pip(self.roomPips, if self.wide then 12 else 9, i, if i == room.index then C.accentHi elseif room.kind == "boss" and i == count then K.danger else C.accent)
				lightPip(p, i <= (tonumber(room.index) or 1))
			end
			-- (a phone has room for the count; the boss room's pip is the red one)
			self.roomLabel.Text = if self.wide then string.format("%s %d / %d", ROOM_WORD[room.kind or "halls"] or string.upper(tostring(room.name or "ROOM")), room.index or 1, room.count or 1) else string.format("%d / %d", room.index or 1, room.count or 1)
			if d.tower and room.wave then
				self.roomLabel.Text = string.format("WAVE %d / %d", room.wave, room.waves)
			end
			if counts then
				local left = math.max(0, tonumber(room.left) or 0)
				self.leftLabel.Text = if left == 0 then "CLEAR" else string.format("%d LEFT", left)
				self.leftLabel.TextColor3 = if left == 0 then K.heal else C.text
				self.leftFill.Size = UDim2.fromScale(math.clamp(1 - left / math.max(1, room.total), 0, 1), 1)
			end
		end
		-- (this run's twist, under the objective while the Gate is being walked)
		local twistLine = if type(d.twists) == "string" and d.twists ~= "" and d.state ~= "won" and d.state ~= "lost" then d.twists else nil
		-- ("Hoard", alone under what is to be done, was a word nobody could place)
		if twistLine and not string.find(twistLine, "^Your ") then
			twistLine = "This Gate: " .. twistLine
		end
		self.objective.Text = self:keyed(tostring(d.objective or "")) .. (if twistLine then "\n" .. twistLine else "")
		self.objective.Visible = (d.objective ~= nil and d.objective ~= "") or twistLine ~= nil
		local inside = d.state ~= "won" and d.state ~= "lost" and d.state ~= "fled"
		local wood = type(d.forest) == "table" and inside and d.forest or nil
		self.forest.Visible = wood ~= nil
		local woodTime, woodDead = "", 0
		if wood then
			local s = math.max(0, tonumber(wood.left) or 0)
			woodTime, woodDead = string.format("%d:%02d", s // 60, s % 60), (tonumber(wood.elf) or 0) + (tonumber(wood.bear) or 0)
			self.forestClock.Text = woodTime
			self.forestClock.TextColor3 = if wood.last or s <= 30 then C.crimsonHi else C.text
			self.forestWord.Text = if wood.last then "last stand" else "stay alive"
			self.forestBosses.Text = string.format("%d / 2", woodDead)
			self.forestBosses.TextColor3 = if woodDead > 0 then K.heal else C.text
			self.objective.Visible = false
		end
		-- (going in together) the carried tag; a fork left open, or the party split at one
		-- (a phone's plate has no line to spare: there it takes the place of the kind of Gate)
		local c = type(d.carried) == "table" and d.carried or nil
		self.carryTag.Visible = c ~= nil and self.wide
		self.carryTag.Text = if c then string.format("CARRIED  ·  YOU KEEP %d%%  ·  NO LEVEL UP", tonumber(c.share) or 0) else ""
		if c and not self.wide then
			self.trackKind.Text = string.format("CARRIED · %d%%", tonumber(c.share) or 0)
			self.trackKind.TextColor3 = K.gold
		end
		local fork = type(d.fork) == "table" and inside and d.fork or nil
		local forkText = nil
		if fork and fork.open then
			-- (going the other way splits the party: the moment it opened with says so)
			forkText = string.format(if self.wide then "THE WAY FORKS  ·  %ds TO SPLIT UP" else "FORK  ·  %ds TO SPLIT", tonumber(fork.left) or 0)
		elseif fork and fork.split then
			-- (how the other side is doing: what's left on it)
			local other = tonumber(fork.otherLeft) or 0
			forkText = if other > 0
				then string.format(if self.wide then "PARTY SPLIT  ·  THE OTHERS: %d LEFT" else "SPLIT  ·  OTHERS: %d LEFT", other)
				else (if self.wide then "PARTY SPLIT  ·  THEIR SIDE IS CLEAR" else "SPLIT  ·  THEIRS CLEAR")
		end
		self.forkRow.Visible = forkText ~= nil
		self.forkRow.Text = forkText or ""
		if forkText and not self.wide then
			-- (on a phone the fork's row is the objective while it's there)
			self.objective.Visible = false
		end
		self.respondBtn.Visible = false
		self.helpBtn.Visible = false
		self.mountBtn.Visible = false
		self.loadoutBtn.Visible = false
		-- (on a phone the plate stays short, clear of the boss's bar: the dock's BAG opens the
		-- same Gear page in a Gate)
		self.gearBtn.Visible = false
		self.backBtn.Visible = false
		-- (pulling out is in the fight menu, UI/CityMenu; the way home after a clear is here)
		self.leaveBtn.Visible = false
		if self.trackMid then
			self.trackMid.Visible = room ~= nil or self.leaveBtn.Visible
			self.trackMid.Size = UDim2.new(1, 0, 0, if d.state == "won" and d.kind ~= "duel" then 44 else 36) -- (EXIT is a thumb's button)
		end
		-- (a phone with a boss up: the boss's bar says what to do, so the Gate keeps one line)
		-- (nor does it lie half under the results)
		-- (a fallen boss has no bar any more: the plate says again what is left to do)
		local bossUp = d.boss ~= nil and (self.s.uncounted ~= nil or (tonumber(d.boss.hp) or 1) > 0)
		local thin = not self.wide and (self.summaryFrame ~= nil or (inside and (bossUp or d.opponent ~= nil)))
		self.trackTitle.Visible = not thin
		if thin then
			if self.trackMid then
				self.trackMid.Visible = false
			end
			self.objective.Visible = false
			self.forest.Visible = false
			if wood then
				self.trackKind.Text = string.format("%s  ·  BOSSES %d/2", woodTime, woodDead)
			end
			if room and not c and not forkText then
				self.trackKind.Text = if d.state == "won" then string.format("%s-RANK · CLEARED", RANKS[rank]) else string.format("%s-RANK · BOSS · %d/%d", RANKS[rank], room.index or 1, room.count or 1)
			end
		end
		if d.tower and thin then
			self.trackKind.Text = if d.tower.weekly then "WEEKLY · " .. d.tower.left .. "s" else string.format("FLOOR %d  ·  %ds", d.tower.floor, d.tower.left)
			self.objective.Text = d.tower.rule or ""
			self.objective.Visible = d.tower.rule ~= nil
		end
		local armed = self.leaveArmed and self.clock - self.leaveArmed < 3
		-- (cleared: the button is the way home, green, one press)
		self.gateCleared = d.state == "won"
		if self.gateCleared then
			self.leaveBtn.Visible = d.kind ~= "duel" and not d.exitLocked -- (won, and the way out is gone: Beneath/Way)
			self.leaveBtn.Text = if self.wide then "EXIT GATE" else "EXIT"
			self.leaveBtn.BackgroundColor3 = C.accent
			self.leaveBtn.TextColor3 = C.onAccent
		else
			self.leaveBtn.Text = if self.wide then (if armed then "AGAIN TO PULL OUT" else "PULL OUT") else (if armed then "SURE?" else "OUT")
			self.leaveBtn.BackgroundColor3 = self.leaveColor or self.leaveBtn.BackgroundColor3
			self.leaveBtn.TextColor3 = C.crimsonHi
		end
		self.tracker.Visible = true
	else
		local n = self.s.nearby
		self.trackTitle.Visible = true
		self.trackRoom.Visible = false
		self.trackLeft.Visible = false
		self.carryTag.Visible = false
		self.forkRow.Visible = false
		self:paintWayOn(nil)
		local rank = n and Theme.rankIndex(n.rank)
		if n and rank then
			local badge = HunterUi.gateBadge(rank, if n.red then "red" else nil, headH)
			badge.Parent = self.gateAt
		end
		self.trackWords.Position = UDim2.fromOffset(if n and rank then headH + 6 else 0, 0)
		self.trackWords.Size = UDim2.new(1, if n and rank then -headH - 6 else 0, 0, 0)
		-- (in the city: one quiet line for the nearest Gate; the words and RESPOND only by the Gate
		-- itself. Everything else is in the MENU: client/UI/CityMenu)
		local close = n ~= nil and n.far ~= true
		self.trackTitle.Text = if n then tostring(n.title or "A Gate near you") else ""
		self.trackKind.Text = if n then tostring(n.kind or "") else ""
		self.trackKind.TextColor3 = if n and n.danger then C.crimsonHi else C.sub
		self.forest.Visible = false
		self.objective.Text = if close then tostring(n.text or "") else ""
		self.objective.Visible = close and self.objective.Text ~= ""
		self.respondBtn.Visible = close and n.canRespond ~= false
		self.helpBtn.Visible = close and n.danger == true
		self.mountBtn.Visible = false
		self.loadoutBtn.Visible = false
		self.gearBtn.Visible = false
		self.backBtn.Visible = false
		self.leaveBtn.Visible = false
		if self.trackMid then
			self.trackMid.Visible = false
		end
		self.tracker.Visible = n ~= nil
	end
	if d then
		-- (one line alone stands level with its badge)
		self.trackWords.Position = UDim2.fromOffset(headH + 6, if self.trackTitle.Visible then 0 else 5)
		self.trackWords.Size = UDim2.new(1, -headH - 6, 0, 0)
	end
	local keys = CombatHud.BINDS[self.input] or {}
	local function bind(text: string, key: string?): string
		return if key and key ~= "" and not self.touch then string.format("%s [%s]", text, key) else text
	end
	if self.covered then
		self.tracker.Visible = false -- (a phone's results lie here)
	end
	self.respondBtn.Text = if self.s.nearby and self.s.nearby.danger then "RESPOND" else "ENTER GATE"
	self.helpBtn.Text = bind("HELP", keys.help)
	self.mountBtn.Text = bind("RIDE", keys.mount)
	self.loadoutBtn.Text = bind("SKILLS", keys.loadout)
	self.gearBtn.Text = bind("GEAR", keys.bag)
	self.backBtn.Text = if self.wide then "BACK TO LIFE" else "BACK"
end

-- ── the boss (or a duel's opponent): name, Health with its phase lines, phases [2] ──
function CombatHud:buildBoss()
	local wide = self.wide
	-- (no box: a name, a slim bar, and what to do about it, on a soft shade)
	local w = if wide then math.clamp(self.w * 0.36, 260, 520) else self.w - self.m * 2
	local y = if wide then self.m - 4 else self.m + 112
	local f = new("Frame", { Name = "Boss", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), Size = UDim2.fromOffset(w, 56), Visible = false, Parent = self.root })
	new("Frame", { Name = "Shade", BackgroundColor3 = C.shade, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -6), Size = UDim2.new(1.2, 0, 1, 12), ZIndex = 0, Parent = f }, {
		-- (as dark at the two ends of the bar as in its middle: what to do about it stands at the left end, and was gray on a lit floor)
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.08, 0.45), NumberSequenceKeypoint.new(0.92, 0.45), NumberSequenceKeypoint.new(1, 1) }) }),
	})
	self.bossName = label({ Name = "Name", Position = UDim2.fromOffset(0, 0), Size = UDim2.new(0.66, 0, 0, 19), FontFace = F.title, TextSize = if wide then 17 else 14, TextStrokeTransparency = 0.55, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
	self.bossHp = label({ Name = "Value", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 1), Size = UDim2.new(0.3, 0, 0, 18), FontFace = F.title, TextSize = 14, TextColor3 = C.text, TextStrokeTransparency = 0.55, TextXAlignment = Enum.TextXAlignment.Right, Parent = f })
	self.bossBar = meter(f, { name = "Health", color = K.danger, height = 13, position = UDim2.fromOffset(0, 21), size = UDim2.new(1, 0, 0, 13) })
	self.breakTrack = new("Frame", { Name = "Guard", BorderSizePixel = 0, BackgroundColor3 = C.shade, BackgroundTransparency = 0.35, Size = UDim2.new(1, 0, 0, 4), Position = UDim2.fromOffset(0, 35), Visible = false, Parent = f }, { Kit.round() })
	self.breakFill = new("Frame", { Name = "Progress", BorderSizePixel = 0, BackgroundColor3 = K.warn, Size = UDim2.fromScale(0, 1), Parent = self.breakTrack }, { Kit.round() })
	self.bossTicks = new("Frame", { Name = "Ticks", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = self.bossBar.line })
	self.bossTitle = label({ Name = "Title", Position = UDim2.fromOffset(0, 41), Size = UDim2.new(0.66, 0, 0, 16), FontFace = F.uiBold, TextSize = if self.wide then 14 else 13, TextColor3 = C.text, TextStrokeTransparency = 0.45, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
	local phases = new("Frame", { Name = "Phases", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 41), Size = UDim2.new(0.4, 0, 0, 16), BackgroundTransparency = 1, Parent = f }, { Kit.list(1, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center) })
	self.bossPhaseLabel = label({ Name = "PhaseLabel", Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, FontFace = F.displayMed, TextSize = if self.wide then 13 else 12, TextColor3 = C.text, TextStrokeTransparency = 0.45, LayoutOrder = 0, Parent = phases })
	self.bossPhases = phases
	-- THE SHOUT (the Measure's last stage): in the place of its bar, what ends it. Its own bar is a gray line then
	local shout = new("Frame", { Name = "Shout", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 29), Size = UDim2.new(1, 0, 0, 35), Visible = false, Parent = f })
	self.shoutBar = meter(shout, { name = "Shout", color = C.accent, height = 13, position = UDim2.fromOffset(0, 0), size = UDim2.new(1, 0, 0, 13) })
	self.shoutBar.ghost.Visible = false -- (it only fills)
	self.shoutName = label({ Name = "Name", Text = "THE SHOUT", Position = UDim2.fromOffset(0, 16), Size = UDim2.new(0.3, 0, 0, 18), FontFace = F.title, TextSize = if wide then 14 else 13, TextColor3 = C.accentHi, TextStrokeTransparency = 0.55, Parent = shout })
	self.shoutTip = label({ Name = "Tip", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 16), Size = UDim2.new(0.7, 0, 0, 18), FontFace = F.uiBold, TextSize = if wide then 14 else 13, TextColor3 = C.text, TextStrokeTransparency = 0.55, TextXAlignment = Enum.TextXAlignment.Right, Parent = shout })
	self.shout = shout
	self.boss = f
end
-- { share, ready, down } or nil. Told every frame: only what is new is drawn
function CombatHud:setUncounted(v: any)
	local was = self.s.uncounted
	if was == nil and type(v) ~= "table" then
		return
	end
	self.s.uncounted = if type(v) == "table" then v else nil
	if (was ~= nil) ~= (self.s.uncounted ~= nil) then
		self.bossKey, self.partyKey = nil, nil
		self.deltaS = nil
		self.comboNumber.Text = if v then "?" else tostring(self.s.hits)
		self:paintVitals()
		self:paintBoss()
		self:paintParty()
	end
	self:paintShout()
end
function CombatHud:paintShout()
	local v = self.s.uncounted
	local on = v ~= nil
	-- (its plate: name and "?", its gray line, and under it the shout, where its title and its phases stood)
	if self.shoutOn ~= on then
		self.shoutOn = on
		self.bossTitle.Visible, self.bossPhases.Visible = not on, not on
		self.bossTicks.Visible = not on
		self.bossBar.track.Size = UDim2.new(1, 0, 0, if on then 4 else 13)
		self.bossBar.line.Size = UDim2.new(1, 0, 0, if on then 4 else 13)
		self.boss.Size = UDim2.fromOffset(self.boss.Size.X.Offset, if on then 64 else 56)
		self:placeTarget()
	end
	if not on then
		self.shout.Visible = false
		return
	end
	self.shout.Visible = v.down ~= true
	setMeter(self.shoutBar, math.clamp(tonumber(v.share) or 0, 0, 1), 1)
	local attack = (CombatHud.BINDS[self.input] or {}).attack
	local key = tostring(v.ready == true) .. tostring(self.input) .. tostring(attack)
	if self.shoutKey ~= key then
		self.shoutKey = key
		self.shoutName.Text = if v.ready then "IT'S FULL!" else "THE SHOUT"
		self.shoutName.TextColor3 = if v.ready then K.gold else C.accentHi
		self.shoutTip.Text = if not v.ready then "Every blow makes it louder" elseif attack and not self.touch then string.format("One more blow ends it: [%s]", attack) else "One more blow ends it: ATTACK"
		self.shoutTip.TextColor3 = if v.ready then K.gold else C.text
		self.shoutBar.fill.BackgroundColor3 = if v.ready then K.gold else C.accent
	end
end
function CombatHud:paintBoss()
	local d = self.s.dungeon
	local b = d and (d.boss or d.opponent)
	-- (a fallen boss's bar stood on at 0%, telling you to break its guard)
	if type(b) ~= "table" or (d.kind ~= "duel" and (d.state == "won" or not self.s.uncounted and (tonumber(b.hp) or 1) <= 0)) then
		self.boss.Visible = false
		self.bossKey = nil
		self:placeTarget()
		return
	end
	local duel = d.kind == "duel"
	self.boss.Visible = true
	self.bossName.Text = string.upper(tostring(b.name or "?"))
	self.bossTitle.Text = if duel then "DUEL" .. (if b.title then "  ·  " .. tostring(b.title) else "") else tostring(b.title or "")
	self.breakTrack.Visible=b.pressure~=nil and not duel
    if self.breakTrack.Visible then
        local open=b.guardState=="open"
        self.breakFill.BackgroundColor3=if open then K.heal else K.warn
        self.breakFill.Size=UDim2.fromScale(math.clamp(b.pressure/100,0,1),1)
        self.bossTitle.Text=if open then "Attack now! +25% damage" elseif type(b.ask)=="string" then b.ask elseif b.tired and b.tired>0 and (b.guardState=="rest" or b.pressure<=0) then "It is tiring: you hit +"..b.tired.."%" elseif b.guardState=="rest" then "Guard recovering" elseif b.pressure>0 then "Break its guard: "..b.pressure.."%. Heavy hits" else "Heavy hits break guard"
    end
	self.bossBar.fill.BackgroundColor3 = if duel then K.guard else K.danger
	local maxHp = math.max(1, tonumber(b.maxHp) or 1)
	setMeter(self.bossBar, tonumber(b.hp) or 0, maxHp)
	self.bossHp.Text = string.format("%d%%", math.floor(math.clamp((tonumber(b.hp) or 0) / maxHp, 0, 1) * 100 + 0.5))
	if self.s.uncounted then
		self.bossBar.fill.BackgroundColor3 = C.faint
		setMeter(self.bossBar, 1, 1)
		self.bossHp.Text = "?"
		self.breakTrack.Visible = false
	end
	-- a line on the bar where each later phase begins, and a pip a phase
	local phases = math.clamp(tonumber(b.phases) or 1, 1, 6)
	local phase = math.clamp(tonumber(b.phase) or 1, 1, phases)
	local key = phases .. "|" .. phase
	if key == self.bossKey then
		self:placeTarget()
		return
	end
	self.bossKey = key
	for _, c in self.bossTicks:GetChildren() do
		c:Destroy()
	end
	for _, c in self.bossPhases:GetChildren() do
		if c.Name == "Pip" then
			c:Destroy()
		end
	end
	self.bossPhaseLabel.Text = if phases > 1 then string.format("PHASE %d / %d  ", phase, phases) else ""
	if phases > 1 then
		for i = 1, phases - 1 do
			new("Frame", { Name = "Tick", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(1 - i / phases, 0), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.25, BorderSizePixel = 0, Parent = self.bossTicks })
		end
		for i = 1, phases do
			lightPip(pip(self.bossPhases, 9, i, K.danger), i <= phase)
		end
	end
	self:placeTarget()
end

function CombatHud:guardBoss(secs: number)
	self.bossGuard = secs
end

-- ── a boss moment (server/HunterLive/BossGames): under the boss's bar [2, 17] ───────
-- What it is, what to do (and the bind that does it), how far along (a meter for WEAPONS
-- LOCKED, a pip a step for the rest) and how long is left. On a touch screen WEAPONS LOCKED's
-- whole plate is a PUSH button too (as is ATTACK). Nothing here is required: the moment ends on
-- its own when its time is up.
local GAME_COLOR = { struggle = K.danger, weakpoint = K.gold, runes = K.mp, crystals = Theme.tint.teal }
CombatHud.GAME_COLOR = GAME_COLOR
function CombatHud:buildGame()
	local wide = self.wide
	local w = if wide then math.clamp(self.w * 0.38, 340, 560) else self.w - self.m * 2
	local h = if wide then 112 else 108
	local f = plate({ Name = "BossGame", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, self.m + 64), Size = UDim2.fromOffset(w, h), Visible = false, Parent = self.root }, K.gold, 0.12)
	self.gamePlate = Kit.plate(f, { cut = 14, line = K.gold, lineAlpha = 0.35 })
	self.gameKicker = label({ Name = "Kicker", Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -96, 0, 16), FontFace = F.title, TextSize = if self.wide then 13 else 12, TextColor3 = C.sub, Parent = f })
	self.gameLeft = label({ Name = "Left", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 6), Size = UDim2.fromOffset(80, 16), FontFace = F.title, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Right, Parent = f })
	self.gameTitle = label({ Name = "Title", Position = UDim2.fromOffset(12, 23), Size = UDim2.new(1, -24, 0, 24), FontFace = F.title, TextSize = if wide then 22 else 17, Parent = f })
	self.gameTip = label({ Name = "Tip", Position = UDim2.fromOffset(12, 49), Size = UDim2.new(1, -24, 0, 32), FontFace = F.uiBold, TextSize = if wide then 17 else 14, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = f })
	self.gameMeter = meter(f, { name = "Progress", color = K.gold, height = 10, position = UDim2.new(0, 12, 1, -22), size = UDim2.new(1, -120, 0, 10) })
	self.gameMeter.ghost.Visible = false -- (it only fills: nothing pale left behind)
	self.gamePips = new("Frame", { Name = "Pips", BackgroundTransparency = 1, Position = UDim2.new(0, 10, 1, -26), Size = UDim2.new(1, -120, 0, 18), Parent = f }, { Kit.list(4, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center) })
	self.gameCount = label({ Name = "Count", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 1, -27), Size = UDim2.fromOffset(96, 18), FontFace = F.title, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Right, Parent = f })
	self.gameKeys = new("Frame", { Name = "Keys", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 1, -27), Size = UDim2.fromOffset(100, 18), Visible = false, Parent = f }, { Kit.list(4, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center) })
	local clock = new("Frame", { Name = "Clock", BackgroundTransparency = 1, Position = UDim2.new(0, 8, 1, -5), Size = UDim2.new(1, -16, 0, 3), Parent = f })
	self.gameClock = new("Frame", { Name = "Fill", BackgroundColor3 = K.gold, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = clock }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	-- (a touch screen: the plate itself is a PUSH button while blades are locked)
	local push = new("TextButton", { Name = "PushArea", BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 6, Visible = false, Parent = f })
	on(push, "MouseButton1Down", function()
		self:act("gameTap")
	end)
	self.gamePush = push
	self.game = f
	self.gameKind = nil
end
-- the server's view of it ({ kind, title, tip, left, time, progress, need, round, watching,
-- showLeft, wrong, hunters, world? }), or nil when it's over
function CombatHud:setGame(g: any)
	self.s.game = if type(g) == "table" then g else nil
	if self.s.game then
		self.s.gameAt = self.clock
	end
	self:paintGame()
end
function CombatHud:paintGame()
	if not self.game then
		return
	end
	local g = self.s.game
	if type(g) ~= "table" then
		if self.game.Visible then
			self.game.Visible = false
			self:placeTarget()
		end
		return
	end
	local kind = tostring(g.kind or "struggle")
	local color: Color3 = GAME_COLOR[kind] or K.gold
	local wasShown = self.game.Visible
	self.game.Visible = true
	if self.gameEdge ~= color then
		self.gameEdge = color
		for _, line in self.gamePlate:GetChildren() do
			if not line:GetAttribute("Face") then
				line.BackgroundColor3 = color
			end
		end
	end
	local hunters = tonumber(g.hunters) or 1
	self.gameKicker.Text = "BOSS MOMENT" .. (if hunters > 1 then string.format("  ·  ALL %d OF YOU", hunters) else "")
	self.gameTitle.Text = tostring(g.title or "")
	self.gameTitle.TextColor3 = color:Lerp(WHITE, 0.2)
	local tip = tostring(g.tip or "")
	if kind == "runes" and not g.watching then
		tip = if g.wrong then "Wrong rune! Start from the first." else "Now step on them in the same order!"
	elseif kind == "struggle" and self.touch then
		tip = "Tap fast to push it back!"
	end
	self.gameTip.Text = tip
	self.gameTip.TextColor3 = if g.wrong then K.danger else C.text
	self.gameClock.BackgroundColor3 = color
	-- how far along
	local need = math.max(1, tonumber(g.need) or 1)
	local have = math.clamp(tonumber(g.progress) or 0, 0, need)
	local struggle = kind == "struggle"
	self.gameMeter.track.Visible = struggle
	self.gamePips.Visible = not struggle
	if struggle then
		self.gameMeter.fill.BackgroundColor3 = color
		setMeter(self.gameMeter, have, need)
	else
		local key = kind .. "|" .. need
		if self.gameKind ~= key then
			self.gameKind = key
			for _, c in self.gamePips:GetChildren() do
				if c.Name == "Pip" then
					c:Destroy()
				end
			end
			for i = 1, math.min(need, 8) do
				pip(self.gamePips, 14, i, color)
			end
		end
		local i = 0
		for _, c in self.gamePips:GetChildren() do
			if c.Name == "Pip" then
				i = c.LayoutOrder
				lightPip(c, i <= have, color)
			end
		end
	end
	-- the count, or (WEAPONS LOCKED on a keyboard or a controller) the bind that pushes
	local binds = CombatHud.BINDS[self.input] or {}
	local showKeys = struggle and not self.touch and binds.attack ~= nil and binds.attack ~= ""
	self.gameCount.Text = if g.watching then "WATCH" elseif struggle then "" else string.format("%d / %d", have, need)
	self.gameKeys.Visible = showKeys
	if showKeys and not self.gameKeys:FindFirstChild("Key") then
		PressSign.make("L", self.input, { name = "Key", order = 1, height = 26, parent = self.gameKeys })
	end
	self.gamePush.Visible = self.touch and struggle
	self:paintGameClock()
	if not wasShown then
		self:placeTarget()
	end
end
-- the time left (counted down here between the server's words)
function CombatHud:paintGameClock()
	local g = self.s.game
	if type(g) ~= "table" or not self.game or not self.game.Visible then
		return
	end
	local total = math.max(0.1, tonumber(g.time) or 1)
	local left = math.max(0, (tonumber(g.left) or 0) - (self.clock - (self.s.gameAt or self.clock)))
	self.gameClock.Size = UDim2.fromScale(math.clamp(left / total, 0, 1), 1)
	self.gameLeft.Text = string.format("%ds", math.ceil(left))
	self.gameLeft.TextColor3 = if left <= 2 then K.danger else C.text
end

-- ── the target: what you're locked on to [16] ─────────────────────────────────
function CombatHud:buildTarget()
	local wide = self.wide
	local w = if wide then 280 else 184 -- (on a phone it stands under your own bars, as wide as they are: beside them is the Gate's plate, however tall)
	local f = new("Frame", { Name = "Target", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, self.m), Size = UDim2.fromOffset(w, 28), Visible = false, Parent = self.root })
	new("Frame", { Name = "Shade", BackgroundColor3 = C.shade, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -5), Size = UDim2.new(1.25, 0, 1, 10), ZIndex = 0, Parent = f }, {
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.22, 0.6), NumberSequenceKeypoint.new(0.78, 0.6), NumberSequenceKeypoint.new(1, 1) }) }),
	})
	local b = new("TextButton", { Name = "Tap", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), Text = "", ZIndex = 5, Parent = f })
	b.Activated:Connect(function()
		self:act("lock")
	end)
	self.targetBadge = new("Frame", { Name = "Badge", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 1), Size = UDim2.fromOffset(16, 16), Parent = f })
	self.targetName = label({ Name = "Name", Position = UDim2.fromOffset(22, 0), Size = UDim2.new(1, if wide then -88 else -22, 0, 18), FontFace = F.title, TextSize = if wide then 17 else 14, TextStrokeTransparency = 0.55, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
	self.targetState = label({ Name = "State", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(60, 18), FontFace = F.displayMed, TextSize = if self.wide then 13 else 12, TextColor3 = K.warn, TextStrokeTransparency = 0.6, TextXAlignment = Enum.TextXAlignment.Right, Visible = wide, Parent = f })
	self.targetBar = meter(f, { name = "Health", color = K.warn, height = 8, position = UDim2.fromOffset(0, 21), size = UDim2.new(1, 0, 0, 8) })
	self.target = f
end
-- where the boss bar, the target's plate and the party stand. On a wide screen the plate hangs
-- under the bar in the middle and the party keeps the left edge; on a phone the three are one
-- column under the vitals and the tracker, each under whichever of the others is showing.
function CombatHud:placeTarget()
	if not self.target then
		return
	end
	local y = self.boss.Position.Y.Offset
	if self.boss.Visible then
		y += self.boss.Size.Y.Offset + 6
	end
	-- (a boss moment hangs right under the boss's bar; the rest step down under it)
	if self.game then
		self.game.Position = UDim2.new(0.5, 0, 0, y)
		if self.game.Visible then
			y += self.game.Size.Y.Offset + 6
		end
	end
	self.target.Position = if self.wide then UDim2.new(0.5, 0, 0, y) else UDim2.fromOffset(self.m + math.floor(self.target.Size.X.Offset / 2), y)
	-- (a title takes the plate's place for as long as it's up: one of the two at a time)
	if self.moments then
		self.moments.Position = if self.wide then UDim2.new(0.5, 0, 0, y) else UDim2.fromOffset(self.m, y)
	end
	if self.party and not self.wide then
		if self.live then
			y += self.live.h + 6
		elseif self.target.Visible then
			y += self.target.Size.Y.Offset + 6
		end
		self.party.Position = UDim2.fromOffset(self.m, y)
	end
end
function CombatHud:setTarget(t: any)
	self.s.target = t
	self:paintTarget()
end
function CombatHud:paintTarget()
	local t = self.s.target
	if type(t) == "table" then
		self:wake()
	end
	-- (a boss's plate is the boss bar itself; the Monarch Invasion has a wide one of its own, and what it does stands
	-- where this plate would: client/Invasion/Hud)
	if type(t) ~= "table" or t.wideBar or (t.boss and self.boss.Visible) or self.live then
		if self.target.Visible then
			self.target.Visible = false
			self:placeTarget()
			self:paintActions()
		end
		return
	end
	local shown = self.target.Visible
	self.target.Visible = true
	-- (told ten times a second while you look at it: its badge is only made when its rank changes)
	local rank = Theme.rankIndex(t.rank)
	if self.targetRank ~= (rank or 0) or #self.targetBadge:GetChildren() == 0 then
		self.targetRank = rank or 0
		for _, c in self.targetBadge:GetChildren() do
			c:Destroy()
		end
		if rank then
			HunterUi.rankBadge(rank, 16).Parent = self.targetBadge
		end
	end
	self.targetName.Text = string.upper(tostring(t.name or "?"))
	-- ("LEADER: ORC BOAR RIDER" is longer than the plate: a size smaller, not cut off)
	local long = utf8.len(self.targetName.Text) or 0
	self.targetName.TextSize = if self.wide then (if long > 26 then 12 elseif long > 20 then 14 else 17) elseif long > 19 then 12 else 14
	self.targetState.Text = if t.locked then "LOCKED" else "TARGET"
	self.targetState.TextColor3 = if t.locked then K.warn else C.sub
	self.targetName.TextColor3 = if t.locked and not self.wide then K.warn else C.text -- (a phone has no room for the word: the name says it)
	self.targetBar.fill.BackgroundColor3 = if t.locked then K.warn else K.danger
	setMeter(self.targetBar, tonumber(t.hp) or 0, math.max(1, tonumber(t.maxHp) or 1))
	if not shown or self.targetLocked ~= (t.locked == true) then
		self.targetLocked = t.locked == true
		self:placeTarget()
		self:paintActions()
	end
end

-- ── the party: who is in there with you [4] ───────────────────────────────────
function CombatHud:buildParty()
	local w = if self.wide then 186 else 156
	local f = new("Frame", { Name = "Party", BackgroundTransparency = 1, Position = UDim2.fromOffset(self.m, self.m + (if self.wide then 104 else 104)), Size = UDim2.fromOffset(w, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false, Parent = self.root }, { Kit.list(3) })
	self.party = f
	self.picks = Pickups.new(self.root, { wide = self.wide, touch = self.touch, w = w + 14 })
end
-- who is in there with you: { { name, rank, class, hp, maxHp, down } } (nil: nobody)
function CombatHud:setParty(list: any)
	self.s.party = if type(list) == "table" and #list > 0 then list else nil
	self:paintParty()
end
function CombatHud:paintParty()
	local d = self.s.dungeon
	-- (the list client/HunterLive puts together has the raid's own party in it too)
	local list = self.s.party or (d and d.party)
	local parts = {}
	if type(list) == "table" then
		for i, m in list do
			if i > 5 then
				break
			end
			-- (Health to the nearest twentieth: a bar that moves a hair isn't redrawn)
			local share = math.clamp((tonumber(m.hp) or 0) / math.max(1, tonumber(m.maxHp) or 1), 0, 1)
			table.insert(parts, string.format("%s:%s:%s:%d:%s:%s:%s", tostring(m.name), tostring(m.rank), tostring(m.class), math.floor(share * 20 + 0.5), tostring(m.down == true), tostring(m.carried), tostring(m.left)))
		end
	end
	-- (a Healer) WHO TO HEAL: the ally still standing with the least Health, marked so you never
	-- hunt for them. Nobody is marked while everyone is well.
	local healAt = nil
	if string.lower(tostring(self.s.identity.class or "")) == "healer" and type(list) == "table" then
		local worst = 0.85
		for i, m in list do
			local share = math.clamp((tonumber(m.hp) or 0) / math.max(1, tonumber(m.maxHp) or 1), 0, 1)
			if i <= 5 and m.down ~= true and share > 0 and share < worst then
				worst, healAt = share, i
			end
		end
	end
	local gray = self.s.uncounted ~= nil
	local key = table.concat(parts, "|") .. "|" .. tostring(healAt) .. tostring(gray)
	if key == self.partyKey then
		return
	end
	self.partyKey = key
	for _, c in self.party:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	if type(list) ~= "table" or #list == 0 then
		self.party.Visible = false
		return
	end
	self.party.Visible = true
	self:placeTarget()
	-- (two thin rows, whoever needs you first, and how many more there are. A bar over half doesn't
	-- move anyone up, so the rows don't swap about while everyone is well)
	local rows = {}
	for i, m in list do
		if i <= 5 then
			table.insert(rows, { i = i, m = m })
		end
	end
	do
		local function want(e: any): number
			local share = math.clamp((tonumber(e.m.hp) or 0) / math.max(1, tonumber(e.m.maxHp) or 1), 0, 1)
			if e.i == healAt then
				return -1
			elseif e.m.down == true or share <= 0 then
				return 0
			end
			return if share < 0.5 then share else 1
		end
		table.sort(rows, function(a, b)
			local x, y = want(a), want(b)
			return if x ~= y then x < y else a.i < b.i
		end)
	end
	local most = 2
	for n, e in rows do
		if n > most then
			break
		end
		local i, m = e.i, e.m
		local down = m.down == true or (tonumber(m.hp) or 1) <= 0
		-- (going in together: a Hunter carried through a Gate over their rank says so; on a phone,
		-- where the name needs the room, by the gold alone)
		local carried = m.carried ~= nil and m.carried ~= false
		-- (a row grows to fit the name: a long one takes two lines, never an "...")
		local mark = healAt == i
		local row = plate({ Name = "Member", Size = UDim2.new(1, 0, 0, 26), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = n }, if mark then C.accent elseif down then C.crimson else nil, 0.16)
		row.BackgroundTransparency = if mark or down then 0.2 else 0.45
		row:SetAttribute("HealTarget", mark)
		local edge = row:FindFirstChildOfClass("UIStroke")
		if edge then
			edge.Thickness = if mark then 1.6 else 1
			edge.Transparency = if mark then 0 elseif down then 0.5 else 1
		end
		Kit.padding(1, 6, 3, 6).Parent = row
		row.Size = UDim2.new(1, 0, 0, 20)
		Kit.list(1).Parent = row
		row.Parent = self.party
		local top = new("Frame", { Name = "Top", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = row })
		local icon = HunterUi.classIcon(m.class, 14, if down then C.faint else nil)
		icon.Position = UDim2.fromOffset(0, 0)
		icon.Parent = top
		local rank = Theme.rankIndex(m.rank)
		local long = carried and not down and self.wide
		-- (down: how many seconds are left to help them up, in the colour of the ring over them)
		local left = down and tonumber(m.left) or nil
		local stateText = if left then string.format("DOWN %d", left) elseif down then "DOWN" elseif mark then "HEAL" elseif long then (if rank then RANKS[rank] .. " CARRIED" else "CARRIED") elseif rank then RANKS[rank] else ""
		local stateW = if left then 62 elseif down or mark then 44 elseif long then 80 else 14
		label({ Name = "Name", Position = UDim2.fromOffset(19, 0), Size = UDim2.new(1, -23 - stateW, 0, 16), AutomaticSize = Enum.AutomaticSize.Y, Text = tostring(m.name or "?"), FontFace = F.uiBold, TextSize = if self.wide then 13 else 12, TextColor3 = if down then C.faint else C.text, TextTruncate = Enum.TextTruncate.AtEnd, Parent = top })
		label({ Name = "State", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(stateW, 16), Text = stateText, FontFace = F.title, TextSize = if self.wide then 13 else 12, TextColor3 = if down then C.crimsonHi elseif mark then C.accent elseif carried then K.gold elseif rank then Theme.rankColors[rank] else C.sub, TextXAlignment = Enum.TextXAlignment.Right, Parent = top })
		-- (a hair of green said nothing from across the room: thick enough to read, gold under half, red under a quarter)
		local share = (tonumber(m.hp) or 0) / math.max(1, tonumber(m.maxHp) or 1)
		local bar = meter(row, { name = "Health", color = if down or gray then C.faint elseif share < 0.25 then K.danger elseif share < 0.5 then K.warn else K.heal, height = 5, order = 2 })
		setMeter(bar, if down then 0 else (tonumber(m.hp) or 0), math.max(1, tonumber(m.maxHp) or 1))
		bar.ghost.Visible = false
	end
	if #list > most then
		label({ Name = "More", Size = UDim2.new(1, -6, 0, 16), Text = string.format("+%d more", #list - most), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, LayoutOrder = 9, Parent = self.party })
	end
end

-- ── the running count of hits [12] ────────────────────────────────────────────
function CombatHud:buildCombo()
	-- (a phone on its side: the right edge is the thumb's, so the count stands left of the buttons)
	local short = self.wide and self.touch and self.screen.Y < 480
	local cx, cy = 1, if short then 0.33 elseif self.wide then 0.42 else 0.36
	local off = -self.m - 4
	if short then
		cx, off = 0.64, 0
	end
	local f = new("Frame", { Name = "Combo", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(cx, off, cy, 0), Size = UDim2.fromOffset(120, 60), Visible = false, Parent = self.root })
	self.comboNumber = label({ Name = "Count", Size = UDim2.new(1, 0, 0, 42), FontFace = F.title, TextSize = 34, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.35, Parent = f })
	self.comboWord = label({ Name = "Word", Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 0, 14), Text = "HITS", FontFace = F.title, TextSize = 12, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.4, Parent = f })
	self.comboScale = new("UIScale", { Scale = 1, Parent = f })
	self.combo = f
	-- (a combo of moves that paid off: its name, for a moment, by the count)
	self.comboName = label({ Name = "ComboName", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(cx, off, cy, 64), Size = UDim2.fromOffset(200, 22), Text = "", FontFace = F.title, TextSize = 17, TextColor3 = C.accentHi, TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.4, Visible = false, Parent = self.root })
	self.string = new("Frame", { Name = "String", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(cx, off, cy, 41), Size = UDim2.fromOffset(190, 18), Visible = false, Parent = self.root }, { Kit.list(4, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center) })
	-- (a bonus waiting to be used, and how long for: one quiet line under them)
	-- (the rows of this edge, from the count's middle: 32 the string, 53 a combo's name, 77 this, 112 what comes
	-- next, UI/StringsHud. A row each: they lay on each other)
	self.note = label({ Name = "ComboNote", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(cx, off, cy, 77), Size = UDim2.fromOffset(if self.wide then 300 else 210, 16), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, Text = "", FontFace = F.uiBold, TextSize = 13, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.5, Visible = false, Parent = self.root })
end
-- hud:setNote("Bonus ready: hit with another move", 4, color?)   hud:setNote(nil) drops it
function CombatHud:setNote(text: string?, seconds: number?, color: Color3?)
	if text and text ~= "" and not self.menuUp then
		self:wake()
		self.s.note = { text = text, color = color, untilAt = self.clock + (seconds or 2) }
	else
		self.s.note = nil
	end
	self:paintNote()
end
-- why a press did nothing, or something urgent (client/Notices, in a fight): the same quiet line
-- (-> false when it couldn't be seen here: a menu over the fight, the fallen plate, the HUD away.
-- Whoever asked shows it another way: client/Notices)
function CombatHud:tell(text: string, tone: string?): boolean
	if self.menuUp or not (self.root and self.root.Visible) or (self.downPlate ~= nil and self.downPlate.Visible) then
		return false
	end
	self:wake()
	local was = self.s.note
	-- (a bonus you are holding comes back after it)
	local held = if was and not was.plain then was elseif was then was.held else nil
	self.s.note = { held = held, text = text, plain = true, color = if tone == "danger" then K.danger elseif tone == "warning" then K.warn else nil, untilAt = self.clock + 2.6, tone = tone }
	self:paintNote()
	return true
end
function CombatHud:paintNote()
	local v = self.s.note
	self.note.Visible = v ~= nil
	if v then
		self.note.Text = if v.plain then v.text else v.text .. "   " .. math.max(1, math.ceil(v.untilAt - self.clock)) .. "s"
		self.note.TextColor3 = v.color or C.text
	end
end

-- FOCUS: what your build moves have gathered for a spend move. Small diamonds over the moves (on
-- touch under your bars), lit one by one, white when they are full; gone when there are none.
function CombatHud:buildFocus()
	local at = if self.touch then { parent = self.vitals, anchor = Vector2.zero, pos = UDim2.fromOffset(44, self.reserveY + 1), align = Enum.HorizontalAlignment.Left } else { parent = self.root, anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 1, -self.m - 76), align = Enum.HorizontalAlignment.Center }
	local f = new("Frame", { Name = "Focus", BackgroundTransparency = 1, AnchorPoint = at.anchor, Position = at.pos, Size = UDim2.fromOffset(160, 12), Visible = false, Parent = at.parent }, { Kit.list(2, Enum.FillDirection.Horizontal, at.align, Enum.VerticalAlignment.Center) })
	self.focus = f
	self.focusKey = nil
	self:paintFocus()
end
function CombatHud:gainMp(n: number, why: string?, low: boolean?)
	self.mpGain.Text = string.format("+%d MP%s%s", n, if low then " x2" else "", if why and why ~= "" then "  " .. why else "")
	self.mpGainS = os.clock() + 1.3
	self:paintWay()
end
-- (the MP you earned takes the way's line for a moment: one of the two at a time)
function CombatHud:paintWay()
	self.mpGain.Visible = self.mpGainS ~= nil
	self.way.Visible = self.mpGainS == nil and self.way.Text ~= ""
end
-- name: the class's way; have, most: how far; low: under a fifth of the bar
function CombatHud:setWay(name: string?, have: number, most: number, low: boolean?)
	self.way.Text = if low then "MP LOW: strings give double" elseif name then (if most == 100 then string.format("%s %d%%", name, have) elseif most > 1 then string.format("%s %d/%d", name, have, most) else name .. (if have > 0 then " ready" else "")) else ""
	self:paintWay()
end
function CombatHud:setFocus(n: number, most: number, combo: string?)
	local was = self.s.focus
	if n > (was and was.n or 0) then
		self:wake()
	end
	self.s.focus = if n > 0 then { n = n, most = most } else nil
	if combo and combo ~= "" and not self.menuUp then
		self:wake()
		self.comboName.Text = string.upper(combo)
		self.comboAt = self.clock
	end
	self:paintFocus()
end
function CombatHud:paintFocus()
	local v = self.s.focus
	local f = self.focus
	if not f then
		return
	end
	local n, most = v and v.n or 0, v and v.most or 0
	f.Visible = n > 0 and most > 0 and self:fighting()
	local key = n .. "/" .. most
	if key == self.focusKey then
		return
	end
	self.focusKey = key
	for _, c in f:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	for i = 1, math.min(most, 10) do
		lightPip(pip(f, 11, i, if n >= most then WHITE else C.accent), i <= n)
	end
end

-- THE STRING OF BLOWS you are in the middle of, a small tile for each: hud:setString({ steps =
-- { "<L>", "<L>", "<H>" }, at = 2, name = "Rising Cut", left = 1.2 }). `at` of them are done (all, when it
-- isn't said); <L> and <H> are the light and the heavy button, drawn as their signs (PressSign),
-- anything else a word or a skill's key. `name` is shown once the last is, and it goes by itself after `left` seconds.
-- hud:setString(nil) drops it.
function CombatHud:setString(d: any)
	if type(d) ~= "table" or type(d.steps) ~= "table" or #d.steps == 0 or self.menuUp then
		self.s.string = nil
	else
		self:wake()
		local at = tonumber(d.at) or #d.steps
		self.s.string = { steps = d.steps, at = at, untilAt = self.clock + (tonumber(d.left) or 1.4) }
		if at >= #d.steps and type(d.name) == "string" and d.name ~= "" then
			self.comboName.Text = string.upper(d.name)
			self.comboAt = self.clock
		end
	end
	self:paintString()
end
function CombatHud:paintString()
	local f = self.string
	if not f then
		return
	end
	local v = self.s.string
	f.Visible = v ~= nil and self:fighting()
	if not v then
		return
	end
	for _, c in f:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local full = v.at >= #v.steps
	for i, step in v.steps do
		if i > 8 then
			break
		end
		local done = i <= v.at
		local press = string.match(tostring(step), "^<([LH])>$")
		if press then
			PressSign.make(press, self.input, { name = "Step" .. i, order = i, height = 20, state = if done then "done" else "wait", parent = f })
			continue
		end
		label({ Name = "Step" .. i, LayoutOrder = i, Size = UDim2.fromOffset(if #tostring(step) > 2 then 32 else 20, 18), Text = tostring(step), FontFace = F.title, TextSize = 12, TextColor3 = if done then C.onAccent else C.sub, TextXAlignment = Enum.TextXAlignment.Center, BackgroundColor3 = if not done then BLACK elseif full then WHITE else C.accent, BackgroundTransparency = if done then 0.05 else 0.5, Parent = f }).AutomaticSize = Enum.AutomaticSize.None
		Kit.corner(5).Parent = f["Step" .. i]
	end
end
function CombatHud:hit(n: number?)
	self:wake()
	local s = self.s
	s.hits = (if s.hitAge > 2.2 then 0 else s.hits) + (n or 1)
	s.hitAge = 0
	self.comboNumber.Text = if s.uncounted then "?" else tostring(s.hits)
	self.combo.Visible = s.hits >= 2 and not self.menuUp
	self.comboScale.Scale = 1.28 -- it jumps with each hit, and settles (step)
end

-- ── a blow on you: the screen's edges go red for a moment ───────────────────────
function CombatHud:buildHurt()
	local f = new("Frame", { Name = "Hurt", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = self.root })
	self.hurtSides = new("Frame", { Name = "Sides", BackgroundColor3 = K.danger, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = f }, {
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.16, 1), NumberSequenceKeypoint.new(0.84, 1), NumberSequenceKeypoint.new(1, 0) }) }),
	})
	self.hurtAmount = 0
end
function CombatHud:hurt(share: number?)
	self:wake()
	self.hurtAmount = math.clamp(self.hurtAmount + 0.12 + (share or 0.1) * 0.6, 0, 0.26)
end

-- ── the moves: five slots, each with its cost, its sweep and its bind [5, 9, 10] ─────
local function slotParts(self: any, b: TextButton, slot: string, round: boolean, size: number)
	local ult = slot == "G"
	new("UICorner", { CornerRadius = if round then UDim.new(1, 0) else Theme.round(8), Parent = b })
	local stroke = new("UIStroke", { Color = C.stroke, Thickness = if ult then 2 else 1.4, Transparency = 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b })
	-- (the move's own light, up from its foot: what element it is, at a glance)
	local glow = new("Frame", { Name = "Glow", BackgroundColor3 = C.accent, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = b }, {
		new("UICorner", { CornerRadius = if round then UDim.new(1, 0) else Theme.round(8) }),
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.96), NumberSequenceKeypoint.new(0.4, 0.88), NumberSequenceKeypoint.new(1, 0.62) }) }),
	})
	local glyph = label({ Name = "Glyph", Size = UDim2.fromScale(1, if round then 0.78 else 1), FontFace = F.title, TextSize = math.floor(size * 0.36), TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2, Parent = b })
	-- THE COOLDOWN: a shade that empties like a clock from twelve, and the seconds. Two halves, each
	-- the slot's own shape cut by a turning gradient (a gradient turns about its middle).
	local sweep = new("Frame", { Name = "Sweep", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 3, Parent = b })
	local function half(right: boolean): UIGradient
		local clip = new("Frame", { Name = if right then "Right" else "Left", BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromScale(if right then 0.5 else 0, 0), Size = UDim2.fromScale(0.5, 1), ZIndex = 3, Parent = sweep })
		local face = new("Frame", { Name = "Face", BackgroundColor3 = C.shade, BackgroundTransparency = 0.22, BorderSizePixel = 0, Position = UDim2.fromScale(if right then -1 else 0, 0), Size = UDim2.fromScale(2, 1), ZIndex = 3, Parent = clip }, { new("UICorner", { CornerRadius = if round then UDim.new(1, 0) else Theme.round(8) }) })
		return new("UIGradient", { Name = "Cut", Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.499, 0), NumberSequenceKeypoint.new(0.501, 1), NumberSequenceKeypoint.new(1, 1) }), Parent = face })
	end
	local cut = { right = half(true), left = half(false) }
	local count = label({ Name = "Count", Size = UDim2.fromScale(1, 1), FontFace = F.title, TextSize = math.floor(size * 0.34), TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.3, ZIndex = 4, Parent = b })
	-- the move's tier: in a square slot's corner; on a round one a small disc on the rim, clear
	-- of the glyph (inside the circle it sat on the glyph's first letter)
	local tier = if round
		then label({ Name = "Tier", Position = UDim2.fromOffset(-3, -3), Size = UDim2.fromOffset(17, 17), BackgroundTransparency = 0.12, BackgroundColor3 = C.shade, FontFace = F.title, TextSize = if self.wide then 13 else 12, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 5, Parent = b })
		else label({ Name = "Tier", Position = UDim2.fromOffset(5, 3), Size = UDim2.fromOffset(14, 13), FontFace = F.title, TextSize = if self.wide then 13 else 12, TextColor3 = WHITE, ZIndex = 2, Parent = b })
	if round then
		new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = tier })
	end
	local cost = label({ Name = "Cost", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if round then -size * 0.1 else -3), Size = UDim2.new(1, -4, 0, 14), FontFace = F.title, TextSize = if self.wide then 13 else 12, TextColor3 = Theme.tint.mana, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2, Parent = b })
	-- (it goes as the finger comes down, so a held move can be held; let go is told too)
	local pressed = 0
	b.MouseButton1Down:Connect(function()
		pressed = os.clock()
		self:act("skill", { slot = slot })
	end)
	b.MouseButton1Up:Connect(function()
		self:act("skillUp", { slot = slot })
	end)
	b.MouseLeave:Connect(function()
		if self:againOn(slot, true) then
			self:act("skillUp", { slot = slot })
		end
	end)
	b.Activated:Connect(function()
		-- (a controller's or a key's press has no "down" of its own)
		if os.clock() - pressed > 1.5 and not self:againOn(slot, true) then
			self:act("skill", { slot = slot })
		end
	end)
	-- what pressing it again would do now ("SET OFF", "2 / 3", "HOLD"): over the slot while it waits
	local again = label({ Name = "Again", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -10), Size = UDim2.fromOffset(86, 17), FontFace = F.title, TextSize = 12, TextColor3 = C.onAccent, TextXAlignment = Enum.TextXAlignment.Center, BackgroundColor3 = K.gold, BackgroundTransparency = 0.05, Visible = false, ZIndex = 9, Parent = b })
	new("UICorner", { CornerRadius = Theme.round(5), Parent = again })
	if self.touch then
		-- (the thumb's buttons stand close: over one it was half under the next. On its own lower rim, where its
		-- cost is, which the second press doesn't have)
		again.AnchorPoint, again.Position, again.Size = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 1, -8), UDim2.fromOffset(math.max(size + 6, 58), 16)
	end
	return { button = b, stroke = stroke, glow = glow, glyph = glyph, size = size, round = round, sweep = sweep, cut = cut, count = count, tier = tier, cost = cost, again = again, lit = 0, shown = -1 }
end

function CombatHud:buildBar()
	local size, big = 66, 78
	local gap = 10
	local width = size * 4 + big + gap * 5 + 6
	local f = new("Frame", { Name = "SkillBar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -self.m), Size = UDim2.fromOffset(width, big + 6), Parent = self.root })
	self.slotUi = {}
	local x = 0
	for _, slot in SLOTS do
		local ult = slot == "G"
		local s = if ult then big else size
		if ult then
			x += 6 -- (the ultimate stands a little apart)
		end
		local b = new("TextButton", { Name = "Slot" .. slot, AutoButtonColor = false, BackgroundColor3 = C.panel, BackgroundTransparency = 0.08, BorderSizePixel = 0, Position = UDim2.fromOffset(x, big - s), Size = UDim2.fromOffset(s, s), Text = "", Parent = f })
		local u = slotParts(self, b, slot, ult, s)
		-- its bind, on the slot's corner; its name under it
		u.key = keycap(b, "", 0)
		u.key.AnchorPoint = Vector2.new(1, 0)
		u.key.Position = UDim2.new(1, 4, 0, -6)
		u.key.ZIndex = 6
		-- (two lines under the slot: "Ground Breaker" reads whole, never "Ground Br...")
		-- (its name: under the pointer, and while the hints are up)
		u.name = label({ Name = "MoveName", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -12), Size = UDim2.fromOffset(120, 16), FontFace = F.uiBold, TextSize = 12, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, TextStrokeTransparency = 0.45, Visible = false, ZIndex = 8, Parent = b })
		b.MouseEnter:Connect(function()
			u.name.Visible = true
		end)
		b.MouseLeave:Connect(function()
			u.name.Visible = false
		end)
		self.slotUi[slot] = u
		x += s + gap
	end
	self.bar = f
end

-- the strip over the moves: every other control, the key it's on, and how it stands
function CombatHud:buildStrip()
	local f = new("Frame", { Name = "Actions", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -self.m - 102), Size = UDim2.new(1, -2 * self.m, 0, 30), Parent = self.root }, {
		Kit.list(6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center),
	})
	self.chips = {}
	local compact = self.w < 1000
	local function chip(id: string, word: string, order: number, color: Color3, hold: boolean?)
		local b = new("TextButton", { Name = "Do_" .. id, AutoButtonColor = false, BackgroundColor3 = C.panel, BackgroundTransparency = 0.45, BorderSizePixel = 0, Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, Text = "", LayoutOrder = order, Parent = f }, {
			Kit.corner(8),
			new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 8) }),
			Kit.list(5, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center),
		})
		local stroke = new("UIStroke", { Color = C.strokeHi, Thickness = 1, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b })
		local key = keycap(b, "", 1)
		local text = label({ Name = "Word", Text = word, Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, FontFace = F.title, TextSize = if self.wide then 13 else 12, TextColor3 = C.text, LayoutOrder = 2, Visible = not compact or id == "potion", Parent = b })
		local extra = new("Frame", { Name = "State", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 3, Parent = b }, { Kit.list(1, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center) })
		if hold then
			on(b, "MouseButton1Down", function()
				self:act(id, { on = true })
			end)
			on(b, "MouseButton1Up", function()
				self:act(id, { on = false })
			end)
		else
			b.Activated:Connect(function()
				self:act(id)
			end)
		end
		self.chips[id] = { button = b, stroke = stroke, key = key, word = text, extra = extra, color = color }
	end
	chip("attack", "ATTACK", 1, C.accent)
	chip("heavy", "HEAVY", 2, K.warn)
	chip("dodge", "DASH", 3, C.accentHi)
	chip("block", "BLOCK", 4, K.guard, true)
	chip("potion", "POTION", 5, K.heal)
	chip("lock", "LOCK", 6, K.warn)
	for i = 1, 4 do
		pip(self.chips.attack.extra, 10, i, C.accent)
	end
	self.strip = f
end

-- ── touch: the right thumb's buttons, round Roblox's jump button [18, 21] ─────────
function CombatHud:buildTouch()
	local layer = new("Frame", { Name = "Touch", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = self.visible and self.s.summary == nil and not self.handsAway, Parent = self.gui })
	self.touchLayer = layer
	local jump, mid = CombatHud.jumpButton(self.screen)
    local k=math.min(jump/70,self.screen.Y/410,1.22)
	local short = self.screen.Y < 520
	local function at(spec: any): (UDim2, number)
		local p = if spec.tall then (if short then spec.short else spec.tall) else spec
		return UDim2.new(1, mid.X + p[1] * k, 1, mid.Y + p[2] * k), math.min(p[3] * k,if short then 76 else 115)
	end
	self.spot = at
	local ICONS = { Do_attack = "slot.weapon", Do_heavy = "temper.brute", Do_dodge = "act.run", Do_block = "act.shield", Do_potion = "act.heal", Do_lock = "tab.goals", Do_raise = "act.up", Do_host = "act.lantern", Do_run = "temper.quick" }
	local function round(name: string, spec: any, color: Color3, word: string, textSize: number?): TextButton
		local pos, size = at(spec)
		local b = new("TextButton", { Name = name, AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(size, size), BackgroundColor3 = C.panel, BackgroundTransparency = 0.18, BorderSizePixel = 0, Text = word, FontFace = F.title, TextSize = textSize or 12, TextColor3 = C.text, Parent = layer }, {
			new("UICorner", { CornerRadius = UDim.new(1, 0) }),
		})
		-- (its sign, and its word under it)
		b.TextYAlignment = Enum.TextYAlignment.Bottom
		new("UIPadding", { PaddingBottom = UDim.new(0, math.floor(size * (if name == "Do_attack" or name == "Do_dodge" then 0.24 else 0.17))), Parent = b })
		local mark = Emblem.make(ICONS[name], math.floor(size * (if name == "Do_attack" then 0.42 else 0.38)), if name == "Do_attack" then C.accentHi else C.text)
		mark.Name = "Mark"
		mark.AnchorPoint, mark.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, math.floor(size * 0.13))
		mark.Parent = b
		new("UIStroke", { Color = if name == "Do_attack" then C.accent else C.strokeHi, Thickness = if name == "Do_attack" then 2 else 1.4, Transparency = if name == "Do_attack" then 0.1 else 0.55, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b })
		return b
	end
	self.chips = {}
    local sprint=round("Do_run",{-209,-79,48},C.accentHi,"RUN",11)
    sprint.Position=UDim2.new(0,51,1,-152)
    sprint.Visible=self.s.dungeon~=nil or self.s.summary~=nil
    self.sprintButton=sprint
    sprint.Activated:Connect(function()
        local ch=game.Players.LocalPlayer.Character
        local on=not (ch and ch:GetAttribute("Sprinting"))
        self:act("sprint",{on=on})
        sprint.Text=if on then "WALK" else "RUN"
    end)
	-- attack: a press is a blow (the heavy one has its own button) [18]
	local attack = round("Do_attack", CombatHud.TOUCH.attack, C.accent, "ATTACK", 14)
	on(attack, "MouseButton1Down", function()
		self:act("attack")
	end)
	local chain = new("Frame", { Name = "State", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, math.floor(attack.Size.Y.Offset * 0.24) - 7 * k), Size = UDim2.fromOffset(0, 12), AutomaticSize = Enum.AutomaticSize.X, Parent = attack }, { Kit.list(1, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center) })
	for i = 1, 4 do
		pip(chain, 10, i, C.accent)
	end
	self.chips.attack = { button = attack, stroke = attack:FindFirstChildOfClass("UIStroke"), extra = chain, color = C.accent }
	-- (strings) the heavy one has its own button: a string is a run of the two
	local heavy = round("Do_heavy", CombatHud.TOUCH.heavy, K.warn, "HEAVY", 12)
	on(heavy, "MouseButton1Down", function()
		self:act("heavy")
	end)
	self.chips.heavy = { button = heavy, stroke = heavy:FindFirstChildOfClass("UIStroke"), color = K.warn }
	local dodge = round("Do_dodge", CombatHud.TOUCH.dodge, C.accentHi, "DASH")
	on(dodge, "MouseButton1Down", function()
		-- (a dash: a slide at a sprint, an air dash in the air from Hunter Level 10)
		self:act("dash")
	end)
	local charges = new("Frame", { Name = "State", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, math.floor(dodge.Size.Y.Offset * 0.24) - 4 * k), Size = UDim2.fromOffset(0, 12), AutomaticSize = Enum.AutomaticSize.X, Parent = dodge }, { Kit.list(1, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center) })
	self.chips.dodge = { button = dodge, stroke = dodge:FindFirstChildOfClass("UIStroke"), extra = charges, color = C.accentHi }
	local block = round("Do_block", CombatHud.TOUCH.block, K.guard, "BLOCK")
	on(block, "MouseButton1Down", function()
		self:holdBlock(true)
	end)
	on(block, "MouseButton1Up", function()
		self:holdBlock(false)
	end)
	self.chips.block = { button = block, stroke = block:FindFirstChildOfClass("UIStroke"), color = K.guard }
	local potion = round("Do_potion", CombatHud.TOUCH.potion, K.heal, "", 14)
	potion.Activated:Connect(function()
		self:act("potion")
	end)
	self.chips.potion = { button = potion, stroke = potion:FindFirstChildOfClass("UIStroke"), color = K.heal }
	local lock = round("Do_lock", CombatHud.TOUCH.lock, K.warn, "LOCK", 11)
	lock.Activated:Connect(function()
		self:act("lock")
	end)
	self.chips.lock = { button = lock, stroke = lock:FindFirstChildOfClass("UIStroke"), color = K.warn }
	local raise = round("Do_raise", CombatHud.TOUCH.raise, K.guard, "RAISE", 11)
	raise.Activated:Connect(function()
		self:act("raise")
	end)
	self.raiseButton = raise
	self:setRaise(self.raising or 0)
	local host = round("Do_host", CombatHud.TOUCH.host, K.guard, "CALL", 11)
	host.Activated:Connect(function()
		self:act("host")
	end)
	self.hostButton = host
	self:setHost(self.hosting)
	-- the moves, in an arc over them
	local bar = new("Frame", { Name = "SkillBar", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = layer })
	self.slotUi = {}
	for _, slot in SLOTS do
		local pos, size = at(CombatHud.TOUCH[slot])
		local b = new("TextButton", { Name = "Slot" .. slot, AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(size, size), BackgroundColor3 = C.panel, BackgroundTransparency = 0.12, BorderSizePixel = 0, Text = "", Parent = bar })
		self.slotUi[slot] = slotParts(self, b, slot, true, size)
	end
	self.bar = bar
end

-- how many of the fallen lie in reach (client/Raised): the thumb's button is there while any do
function CombatHud:setRaise(n: number)
	self.raising = n
	local b = self.raiseButton
	if b and b.Parent then
		b.Visible = n > 0
		b.Text = if n > 1 then "RAISE " .. n else "RAISE"
	end
end

-- their lineup: "call" it, or send it "back"; nil: nobody in it (client/UI/RaisedHud)
function CombatHud:setHost(what: string?)
	self.hosting = what
	local b = self.hostButton
	if b and b.Parent then
		b.Visible = what ~= nil
		b.Text = if what == "back" then "BACK" else "CALL"
	end
end

function CombatHud:setBar(bar: any)
	self.s.slots = (type(bar) == "table" and bar.slots) or {}
	self.s.opens = (type(bar) == "table" and bar.opens) or self.s.opens
	self:paintBar()
end
-- (what opens an empty slot. Inside the very Gate that opens it, "NEXT GATE" was wrong by a minute)
function CombatHud:opensAt(slot: string): string?
	local opens = self.s.opens and self.s.opens[slot]
	local d = self.s.dungeon
	return if opens == "NEXT GATE" and d and d.opens then "THIS GATE" else opens
end
function CombatHud:paintBar()
	local keys = CombatHud.BINDS[self.input] or {}
	for _, slot in SLOTS do
		local u = self.slotUi[slot]
		local id = self.s.slots[slot]
		local ab = id and self.moveOf(id)
        if self.touch then u.button.Visible=ab~=nil end
		if ab then
			-- (an awakened move, mastery V, wears its awakened colours on the bar)
			local plain = ab.element == nil or ab.element == "none" or ab.element == "physical"
			local col = if ab.evolved and self.awakenedColor then self.awakenedColor(ab.element) elseif plain then C.strokeHi else self.elementColor(ab.element)
			-- (the slot is navy; the move's element colours its mark and, thinly, its edge. A plain blow
			-- of steel has no element: it is lit in the game's own blue)
			local ink = col:Lerp(WHITE, 0.35)
			u.stroke.Color = if slot == "G" then C.accent else col:Lerp(C.strokeHi, 0.3)
			u.stroke.Transparency = 0.25
			u.button.BackgroundColor3 = C.panel:Lerp(col, 0.06)
			u.glow.BackgroundColor3 = col
			u.glow.BackgroundTransparency = 0
			local mark = tostring(ab.shape) .. "|" .. ink:ToHex()
			if u.mark ~= mark then
				u.mark = mark
				if u.icon then
					u.icon:Destroy()
				end
				local icon = MoveIcon.make(ab.shape, math.floor(u.size * (if u.round then 0.5 else 0.56)), ink, ab.kind)
				icon.AnchorPoint = Vector2.new(0.5, 0.5)
				icon.Position = UDim2.fromScale(0.5, if u.round then 0.42 else 0.4)
				icon.ZIndex = 2
				Kit.raise(icon, 2)
				icon.Parent = u.button
				u.icon = icon
			end
            local first,second=ab.name:match("^(%a)%S*%s+(%a)")
			-- (its letters stay on the button for whatever reads it; the mark is what is drawn)
			u.button:SetAttribute("Letters", if first and second then string.upper(first .. second) else string.upper(ab.name:sub(1, 2)))
			u.glyph.Text = ""
			u.tier.Text = RANKS[ab.tier] or ""
			u.tier.Visible = true
			u.tier.TextColor3 = Theme.rankColors[ab.tier] or WHITE
			u.cost.Text = string.format("%d MP", mpOf(ab))
			if u.name then
				u.name.Text = ab.name
			end
		else
			u.stroke.Color = C.stroke
			u.stroke.Transparency = 0.4
			u.button.BackgroundColor3 = C.panel
			u.glow.BackgroundTransparency = 1
			if u.icon then
				u.icon:Destroy()
				u.icon, u.mark = nil, nil
			end
			u.glyph.Text = ""
			u.tier.Text = ""
			u.tier.Visible = false -- (its disc too: an empty box has no rank)
			-- (an empty box says why: what opens it, or that it waits for a move)
			local opens = self:opensAt(slot)
			u.cost.Text = if opens then opens else "PICK"
			u.cost.TextColor3 = if opens then C.faint else C.sub
			if u.name then
				u.name.Visible = false
				u.name.Text = ""
				u.name.TextColor3 = C.faint
			end
		end
		if u.key then
			u.key.Text = keys[slot] or slot
		end
	end
	self.bar.Visible = self.s.identity.class ~= nil and not self.quiet
	self:paintCosts()
end
-- a move you can't afford says so before you press it [6, 9]
function CombatHud:paintCosts()
	if not self.slotUi then
		return
	end
	local mana, most = tonumber(self.s.vitals.mana), tonumber(self.s.vitals.manaMax)
	for _, slot in SLOTS do
		local u = self.slotUi[slot]
		local id = self.s.slots[slot]
		local ab = id and self.moveOf(id)
		if ab then
			local cost = mpOf(ab)
			-- (a Q with the bar low goes off at half strength and costs nothing: it is never "not enough")
			local half = slot == "Q" and mana ~= nil and most ~= nil and ClassWays.hollow(mana, most, cost)
			local short = mana ~= nil and mana < cost and slot ~= "Q"
			local words = if half then "HALF" else string.format("%d MP", cost)
			if u.cost.Text ~= words then
				u.cost.Text = words
			end
			u.cost.TextColor3 = if short then C.crimsonHi elseif half then C.sub else Theme.tint.mana:Lerp(C.text, 0.4)
			MoveIcon.tint(u.icon, nil, if u.waiting then 0.75 elseif short then 0.6 else 0)
			u.glyph.TextTransparency = if u.waiting then 0.75 elseif short then 0.55 else 0
			if u.name then
				u.name.TextColor3 = if short then C.faint else C.text
			end
		end
	end
end
function CombatHud:setCooldown(slot: string, left: number, length: number?)
	self.s.ready[slot] = { at = self.clock + math.max(0, left), length = math.max(0.1, length or left) }
end
-- a move waits for its key again (or, `hold`, to be let go) for `left` seconds; 0: no more
function CombatHud:setAgain(slot: string, left: number, word: string?, hold: boolean?)
	self.again = self.again or {}
	self.again[slot] = if left > 0 then { untilT = os.clock() + left, hold = hold == true } else nil
	local u = self.slotUi and self.slotUi[slot]
	if u and u.again then
		u.again.Text = word or "AGAIN"
		u.again.Visible = left > 0
		u.cost.Visible = not (self.touch and left > 0)
		local under = u.again:FindFirstChild("Under")
		if under then
			under:Destroy()
		end
		if left > 0 then
			local mine = self.again[slot]
			task.delay(left, function()
				if self.again[slot] == mine then
					self.again[slot] = nil
					if u.again.Parent then
						u.again.Visible, u.cost.Visible = false, true
					end
				end
			end)
		end
	end
end
-- what has gathered in a move that waits: d.fill (0 to 1) a gauge under its word, d.pips of d.of dots,
-- d.word another word (server/HunterLive/Plays, c.show)
function CombatHud:showAgain(slot: string, d: any)
	local u = self.slotUi and self.slotUi[slot]
	local a = u and u.again
	if not a or not a.Visible then
		return
	end
	if type(d.word) == "string" then
		a.Text = d.word
	end
	local under = a:FindFirstChild("Under")
	if not under then
		under = new("Frame", { Name = "Under", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 3), Size = UDim2.new(1, -4, 0, 5), BackgroundColor3 = C.shade, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 9, Parent = a })
		new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = under })
	end
	local of = math.clamp(math.floor(tonumber(d.of) or 1), 1, 8)
	if #under:GetChildren() - 1 ~= of then
		for _, c in under:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		for i = 1, of do
			local p = new("Frame", { Name = "P" .. i, Position = UDim2.new((i - 1) / of, if of > 1 then 1 else 0, 0, 0), Size = UDim2.new(1 / of, if of > 1 then -2 else 0, 1, 0), BackgroundColor3 = K.gold, BorderSizePixel = 0, ZIndex = 10, Parent = under })
			new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = p })
		end
	end
	if of > 1 then
		for i = 1, of do
			local p = under:FindFirstChild("P" .. i)
			if p then
				p.BackgroundTransparency = if i <= (tonumber(d.pips) or 0) then 0 else 0.8
			end
		end
	else
		local p = under:FindFirstChild("P1")
		if p then
			p.Size = UDim2.new(math.clamp(tonumber(d.fill) or 0, 0, 1), 0, 1, 0)
		end
	end
end
function CombatHud:againOn(slot: string, hold: boolean?): boolean
	local a = self.again and self.again[slot]
	return a ~= nil and os.clock() < a.untilT and (not hold or a.hold)
end
-- a press it can't answer yet: the button shakes its head once (client/HunterLive)
function CombatHud:refuse(id: string)
	local u = (self.slotUi and self.slotUi[id]) or (self.chips and self.chips[id])
	local b = u and u.button
	if not b or not b.Parent or (self.shaking and self.shaking[id]) then
		return
	end
	self.shaking = self.shaking or {}
	self.shaking[id] = true
	task.spawn(function()
		-- (turned, not moved: whatever lays it out never minds)
		for _, a in { 5, -5, 3, -2, 0 } do
			if not b.Parent then
				break
			end
			b.Rotation = a
			task.wait(0.035)
		end
		self.shaking[id] = nil
	end)
end
function CombatHud:onCooldown(slot: string): boolean
	local r = self.s.ready[slot]
	return r ~= nil and r.at > self.clock
end

-- how the other controls stand: binds, charges, the chain's step, what's lit [11-13, 20]
function CombatHud:paintActions()
	if not self.chips then
		return
	end
	local keys = CombatHud.BINDS[self.input] or {}
	local v = self.s.vitals
    if self.sprintButton and self.sprintButton.Parent then
        local ch=game.Players.LocalPlayer.Character
        self.sprintButton.Visible=ch~=nil and (ch:GetAttribute("Dungeon")~=nil or ch:GetAttribute("HunterLive")==true)
        self.sprintButton.Text=if ch and ch:GetAttribute("Sprinting") then "WALK" else "RUN"
    end
	local hunter = self.hunter == true
	local hints = 0
	for id, chip in self.chips do
		if chip.key then
			chip.key.Text = keys[id] or ""
			-- (a mouse button is drawn, as it is everywhere: UI/PressSign)
			local press = if self.input == "keys" then (if id == "attack" then "L" elseif id == "heavy" then "H" else nil) else nil
			chip.key.Visible = chip.key.Text ~= "" and press == nil
			if press and not chip.sign then
				chip.sign = PressSign.make(press, "keys", { height = 18, order = 1, z = 3, parent = chip.button })
			end
			if chip.sign then
				chip.sign.Visible = press ~= nil
			end
		end
		-- (only a Hunter fights; anyone on the street can throw themselves out of the way)
		chip.button.Visible = not (self.quiet and self.touch and (id == "block" or id == "potion" or id == "lock")) and (hunter or id == "dodge") and (id ~= "potion" or v.potions ~= nil) and (id ~= "dodge" or v.dodgeMax ~= nil or (self.touch and hunter)) and (id ~= "block" or v.blocking ~= nil or self.touch)
		if self.strip and (self.uses[id] or 0) >= CombatHud.HINT_USES then
			chip.button.Visible = false
		elseif chip.button.Visible then
			hints += 1
		end
	end
	self.hints = hints
	local attack = self.chips.attack
	if attack and attack.extra then
		local step = tonumber(v.combo) or 0
		for _, c in attack.extra:GetChildren() do
			if c.Name == "Pip" then
				lightPip(c, c.LayoutOrder <= step, if c.LayoutOrder == 4 then K.gold else C.accent)
			end
		end
	end
	local dodge = self.chips.dodge
	if dodge and dodge.extra then
		local max = tonumber(v.dodgeMax) or 0
		local have = 0
		for _, c in dodge.extra:GetChildren() do
			if c.Name == "Pip" then
				have += 1
			end
		end
		if have ~= max then
			for _, c in dodge.extra:GetChildren() do
				if c.Name == "Pip" then
					c:Destroy()
				end
			end
			for i = 1, max do
				pip(dodge.extra, 10, i, C.accent)
			end
		end
		for _, c in dodge.extra:GetChildren() do
			if c.Name == "Pip" then
				lightPip(c, c.LayoutOrder <= (tonumber(v.dodges) or 0))
			end
		end
		local empty = max > 0 and (tonumber(v.dodges) or 0) <= 0
		dodge.button.BackgroundTransparency = if empty then 0.6 else (if self.touch then 0.18 else 0.45)
	end
	local block = self.chips.block
	if block then
		local on = v.blocking == true
		block.stroke.Color = if on then K.guard else C.strokeHi
		block.stroke.Transparency = if on then 0 else (if self.touch then 0.55 else 1)
		block.stroke.Thickness = if on then 3 else (if self.touch then 1.4 else 1)
		block.button.BackgroundColor3 = if on then K.guard:Lerp(BLACK, 0.45) else C.panel
	end
	local potion = self.chips.potion
	if potion then
		local n = tonumber(v.potions) or 0
		if self.touch then
			potion.button.Text = string.format("+%d", n)
		elseif potion.word then
			potion.word.Text = string.format("POTION %d", n)
		end
		potion.button.BackgroundTransparency = if n <= 0 then 0.6 else (if self.touch then 0.18 else 0.45)
	end
	local lock = self.chips.lock
	if lock then
		local t = self.s.target
		local on = type(t) == "table" and t.locked == true
		lock.stroke.Color = if on then K.warn else C.strokeHi
		lock.stroke.Transparency = if on then 0 else (if self.touch then 0.55 else 1)
		lock.stroke.Thickness = if on then 3 else (if self.touch then 1.4 else 1)
	end
end

-- ── moments: a line across the middle that gets out of the way [17] ────────────
function CombatHud:buildMoments()
	-- (right under the boss's bar, where your target's plate stands: placeTarget. It lay across the boss's chest)
	self.moments = new("Frame", { Name = "Moment", BackgroundTransparency = 1, AnchorPoint = Vector2.new(if self.wide then 0.5 else 0, 0), Position = UDim2.fromOffset(self.m, self.m), Size = UDim2.fromOffset(self.w - 2 * self.m, 42), Parent = self.root })
	self.live = nil
	self:placeTarget()
	if self.s.summary then
		self:summary(self.s.summary)
	end
end
-- where words stand in the middle of the screen, for who writes in the world (client/CombatWorld): that line, and
-- the boss's bar. { x, y, w, h } in the screen's own pixels from the middle of the picture, y up
function CombatHud:titles(): { any }
	if not self.root.Visible then
		return {}
	end
	local seen, out = self.gui.AbsoluteSize, {}
	local bar = 0 -- (Roblox's own bar over us: the picture begins above it)
	pcall(function()
		bar = math.max(0, workspace.CurrentCamera.ViewportSize.Y - seen.Y)
	end)
	local function add(mid: number, top: number, w: number, h: number)
		table.insert(out, { x = (mid - self.w / 2) * self.scale, y = (seen.Y + bar) / 2 - bar - (top + h / 2) * self.scale, w = w * self.scale, h = h * self.scale })
	end
	if self.boss.Visible then
		add(self.w / 2, self.boss.Position.Y.Offset, self.boss.Size.X.Offset, self.boss.Size.Y.Offset)
	end
	local l = self.live
	if l and self.moments.Visible then
		add(if self.wide then self.w / 2 else self.m + l.w / 2, self.moments.Position.Y.Offset, l.w, l.h)
	end
	if self.target and self.target.Visible then
		local p, s = self.target.Position, self.target.Size
		add(p.X.Scale * self.w + p.X.Offset, p.Y.Offset, s.X.Offset, s.Y.Offset)
	end
	local function plateAt(f: any)
		if f and f.Visible then
			local w, h = f.AbsoluteSize.X / self.scale, f.AbsoluteSize.Y / self.scale
			if w > 1 and h > 1 then
				add(f.Position.X.Scale * self.w + f.Position.X.Offset + (0.5 - f.AnchorPoint.X) * w, f.Position.Y.Scale * self.h + f.Position.Y.Offset - f.AnchorPoint.Y * h, w, h)
			end
		end
	end
	plateAt(self.spoken and self.spoken.frame)
	-- (your own plate, and the count of hits: "82" was a blow's 821 behind a 2)
	if self.vitals.Visible then
		add(self.vitals.Position.X.Offset + self.vitals.Size.X.Offset / 2, self.vitals.Position.Y.Offset, self.vitals.Size.X.Offset, self.vitals.Size.Y.Offset)
	end
	if self.combo.Visible then
		local p = self.combo.Position
		add(p.X.Scale * self.w + p.X.Offset - 32, p.Y.Scale * self.h + p.Y.Offset - 30, 64, 60)
	end
	-- (the Gate's plate, your party and what you just picked up: on a phone they are the upper third of the picture)
	if self.note and self.note.Visible and self.note.Text ~= "" then
		-- (its words end at the right edge; the box they are in is wider than they are)
		local p, w = self.note.Position, math.min(self.note.Size.X.Offset, (utf8.len(self.note.Text) or 0) * 7.4)
		add(p.X.Scale * self.w + p.X.Offset - w / 2, p.Y.Scale * self.h + p.Y.Offset, w, math.max(16, self.note.AbsoluteSize.Y / self.scale))
	end
	plateAt(self.tracker)
	plateAt(self.party)
	plateAt(self.picks and self.picks.root)
	return out
end
function CombatHud:dropMoment()
	if self.live then
		self.live.frame:Destroy()
		self.live = nil
		self:placeTarget()
		self:paintTarget()
	end
end
function CombatHud:moment(m: any)
	if self.live then
		self.live.frame:Destroy()
		self.live = nil
	end
	local wide, boss = self.wide, self.boss.Visible
	local color: Color3 = m.color or C.accentHi
	local words, more = string.upper(tostring(m.title or "")), tostring(m.sub or "")
	-- (a phone: under a boss's bar clear of SHIFT LOCK; with none, beside the Gate's own plate, and where that isn't up as
	-- wide as under a boss)
	local room = if wide then self.w * 0.44 elseif boss or not self.tracker.Visible then self.w - 2 * self.m - 80 else self.target.Size.X.Offset
	local size = math.floor(math.clamp(room / math.max(1, #words) / 0.66, 12, if not wide then 15 elseif boss then 18 else 22))
	-- (a whole sentence on a phone: two lines that can be read, not one in the smallest letters)
	if not wide and #words > 28 then
		size = math.floor(math.clamp(room * 1.8 / #words / 0.62, 12, 15))
	end
	local small = if wide then 14 else 12
	local rows = if more == "" and not m.sequence then 0 elseif wide then 1 else math.clamp(math.ceil(#more * small * 0.56 / room), if m.sequence then 2 else 1, 3)
	local h = size + 5 + rows * (small + 3)
	local w = math.min(room, math.max(#words * size * 0.66, #more * small * 0.56))
	local side = if wide then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	local f = new("Frame", { Name = "Line", BackgroundTransparency = 1, Size = UDim2.new(0, if wide then self.w - 2 * self.m else room, 0, h), Parent = self.moments })
	local shade = new("Frame", { Name = "Shade", AnchorPoint = Vector2.new(if wide then 0.5 else 0, 0), Position = UDim2.new(if wide then 0.5 else 0, if wide then 0 else -self.m, 0, -2), Size = UDim2.fromOffset(if wide then w * 1.5 else w + 60, h + 4), BackgroundColor3 = BLACK, BackgroundTransparency = 0.5, BorderSizePixel = 0, Parent = f }, {
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, if wide then 1 else 0), NumberSequenceKeypoint.new(0.25, 0), NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 1) }) }),
	})
	local title = label({ Name = "Title", Text = words, Size = UDim2.new(1, 0, 0, size + 3), FontFace = F.title, TextSize = size, TextColor3 = color:Lerp(WHITE, 0.3), TextXAlignment = side, TextStrokeTransparency = 0.4, Parent = f })
	-- (a sentence too long for a phone's line goes on under itself: an island's hint ran out over its shade and the fight)
	local down = size + 3
	if not wide then
		local long = math.max(title.TextBounds.X, #words * size * 0.54)
		local lines = math.clamp(math.ceil(long / (room * 0.96)), 1, 3)
		if lines > 1 then
			local extra = (lines - 1) * (size + 2)
			down += extra
			h += extra
			w = room
			title.TextWrapped, title.TextYAlignment, title.Size = true, Enum.TextYAlignment.Top, UDim2.new(1, 0, 0, down)
			f.Size = UDim2.new(0, room, 0, h)
			shade.Size = UDim2.fromOffset(w + 60, h + 4)
		end
	end
	local sub = label({ Name = "Sub", Text = more, Position = UDim2.fromOffset(0, down), Size = UDim2.new(1, 0, 0, rows * (small + 3)), FontFace = F.uiBold, TextSize = small, TextColor3 = C.text, TextXAlignment = side, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, TextStrokeTransparency = 0.5, Visible = rows > 0, Parent = f })
	self.live = { frame = f, shade = shade, title = title, sub = sub, age = 0, hold = m.hold or 1.8, h = h, w = w }
	self:paintTarget()
	self:placeTarget()
    if m.sequence then
        local dance=require(script.Parent.Parent.BossDance)
        local function show(i)
            if not self.live or self.live.frame~=f or not f.Parent then return end
            local action=dance.poses[m.sequence:sub(i,i)]
            sub.Text=string.format("%d / 3    %s",i,(m.hints and m.hints[i]) or action[11])
        end
        show(1)
        task.delay(m.hold-1.68,show,2)
        task.delay(m.hold-.88,show,3)
    end
end

-- A LINE SPOKEN (a story Gate's beats: your party, the boss): a subtitle low in the middle,
-- the speaker's name over it, one at a time; a new line replaces the one showing
-- One at a time, and each as long as it takes to read: a hall cleared fast said four things in two seconds, and nobody
-- read one. What comes meanwhile waits: what somebody says keeps its order, of the rest the newest is next and what
-- is over by then is never said. (d.minor: only when nothing else is being said, and anything takes its place)
CombatHud.STALE = { line = 3.5, voice = 12, most = 4 }
local function voice(d: any): boolean
	local who = tostring(d.who or "")
	return d.keep == true or (who ~= "" and d.tone ~= "info" and string.sub(who, 1, 5) ~= "Wave ")
end
-- (while the first fight's lesson is up, UI/FirstTips, a tip of the Gate's own waits: one thing to learn at a time)
local function lessonWaits(self: any, d: any): boolean
	return self.lessonTop ~= nil and self.lessonTop() ~= nil and not voice(d) and d.tone ~= "danger" and d.tone ~= "boss"
end
-- ({E} in a line: the player's own key for that slot; on a phone, where no button has a letter, the button's name)
CombatHud.SLOT_NAME = { E = "MOVE", R = "POWER", T = "GUARD", G = "ULTIMATE" }
function CombatHud:keyed(text: string): string
	return (string.gsub(text, "{([ERTG])}", function(slot: string): string
		local key = (CombatHud.BINDS[self.input] or {})[slot]
		return if self.touch or type(key) ~= "string" or key == "" then CombatHud.SLOT_NAME[slot] else key
	end))
end
function CombatHud:say(d: any)
	local sp, text = self.spoken, tostring(d.line or "")
	self.saying = self.saying or {}
	-- (the results are up: a line stood behind their plate with only its two ends to see. What the Gate itself has to say
	-- is on the plate; somebody's own words wait until it is closed)
	local results = self.s.summary ~= nil
	-- (you lie there: a tip about the fight is no use to you now, only who speaks to you)
	if self.downPlate and self.downPlate.Visible and not voice(d) then
		return
	end
	if results or (not sp and lessonWaits(self, d)) then
		if not d.minor and (not results or voice(d)) then
			table.insert(self.saying, { d = d, at = self.clock })
			if #self.saying > CombatHud.STALE.most then
				table.remove(self.saying, 1)
			end
		end
		return
	end
	if sp then
		if d.minor or sp.text == text then
			return
		end
		for _, q in self.saying do
			if tostring(q.d.line or "") == text then
				return
			end
		end
		if sp.age < sp.read then
			table.insert(self.saying, { d = d, at = self.clock })
			if #self.saying > CombatHud.STALE.most then
				local out = 1
				for i, q in self.saying do
					if not voice(q.d) then
						out = i
						break
					end
				end
				table.remove(self.saying, out)
			end
			return
		end
	end
	self:speak(d)
end
-- (nothing more is said: you left, or it is over. fight: only what was said about the fight goes, "It is stuck. Hit it
-- now!" stood there over an empty hall; somebody's own words are said to the end)
function CombatHud:hush(fight: boolean?)
	if fight then
		for i = #(self.saying or {}), 1, -1 do
			if not voice(self.saying[i].d) then
				table.remove(self.saying, i)
			end
		end
		if self.spoken and (self.spoken.voice or self.spoken.age < 1.2) then
			return
		end
	else
		self.saying = nil
	end
	if self.spoken then
		self.spoken.frame:Destroy()
		self.spoken = nil
	end
end
-- (the next of what waits, when the one showing has been read)
function CombatHud:sayNext()
	local list, sp = self.saying, self.spoken
	if not list or #list == 0 or self.s.summary ~= nil or (sp and (sp.age < sp.read or not sp.frame.Visible)) then
		return
	end
	local best = nil
	for i = #list, 1, -1 do
		local q = list[i]
		if lessonWaits(self, q.d) then
			q.at = self.clock
			continue
		end
		local old = self.clock - q.at
		if old > (if voice(q.d) then CombatHud.STALE.voice else CombatHud.STALE.line) then
			table.remove(list, i)
			best = if best then best - 1 else nil
		elseif not best or (voice(q.d) and voice(list[best].d)) then
			best = i -- (from the newest back: the first is next, unless both are somebody's words)
		end
	end
	if best then
		self:speak(table.remove(list, best).d)
	end
end
function CombatHud:speak(d: any)
	if self.spoken then
		self.spoken.frame:Destroy()
		self.spoken = nil
	end
	local tone = d.tone
	local color: Color3 = if tone == "boss" or tone == "danger" then K.danger elseif tone == "party" then K.heal else C.accentHi
	local w = math.min(if self.touch and self.wide then self.w * .31 elseif self.wide then 620 else self.w - self.m - 72, self.w - 2 * self.m)
	-- (an upright phone: over your Hunter's head, never across it, and left of the count of hits)
	-- (a computer: over the keys and over what a Monarch gathers, UI/ReignHud, which ends 172 up)
	local at, hang = UDim2.new(0.5, 0, 1, -180), Vector2.new(0.5, 1)
	if self.touch and self.wide then
		at = UDim2.fromScale(0.43, 0.46)
	elseif self.touch or not self.wide then
		at, hang = UDim2.new(0, self.m, 0.4, 0), Vector2.new(0, 1)
	end
	local f = new("Frame", { Name = "Spoken", AnchorPoint = hang, Position = at, Size = UDim2.fromOffset(w, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = BLACK, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 15, Parent = self.root }, {
		Kit.corner(5),
		Kit.padding(8, 12, 9, 12),
		Kit.list(2),
	})
	local who = label({ Name = "Who", Text = string.upper(tostring(d.who or "")), Size = UDim2.new(1, 0, 0, 14), FontFace = F.title, TextSize = 12, TextColor3 = color:Lerp(WHITE, 0.2), TextStrokeTransparency = 0.6, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 1, ZIndex = 16, Parent = f })
	who.Visible = (d.who or "") ~= ""
	local line = label({ Name = "Line", Text = self:keyed(tostring(d.line or "")), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, FontFace = F.uiMedium, TextSize = if self.wide then 17 else 14, TextColor3 = WHITE, TextStrokeTransparency = 0.6, LayoutOrder = 2, ZIndex = 16, Parent = f })
	local hold = math.clamp(#tostring(d.line or "") / 18, 2.2, 6)
	self.spoken = { frame = f, who = who, line = line, age = 0, hold = hold, at = f.Position, anchor = f.AnchorPoint, over = hang.X == 0, info = tone == "info" and (d.who or "") ~= "", text = tostring(d.line or ""),
		-- (nobody's words in a quiet tone are a lesson, said once in a life and in the middle of a fight: they were gone
		-- with the next blow)
		voice = voice(d),
		read = if d.minor then 0 elseif tone ~= "info" then math.clamp(0.5 + #tostring(d.line or "") / 32, 1.2, 2.6) elseif (d.who or "") ~= "" then 1.2 else math.clamp(0.6 + #tostring(d.line or "") / 26, 1.8, 3.8) }
	self:placeSaid()
	if self.onSay then
		self.onSay() -- (a tip beside it steps aside at once: UI/FirstTips)
	end
end
function CombatHud:cardsUp(): boolean
	if self.wide or not self.sayAt then
		return false
	end
	local ok, at = pcall(self.sayAt)
	return ok and at ~= nil
end
CombatHud.EDGE = 146 -- (an upright phone: what the string of blows and the bonus's line take of the right edge)
-- (never under a Gate's three power cards: they say where there is room, UI/PowerPick clear; and on an
-- upright phone under the plate of somebody who is down, not across it)
function CombatHud:placeSaid()
	local sp = self.spoken
	if not sp then
		return
	end
	local ok, at, anchor = pcall(self.sayAt or function() end)
	if self.downPlate and self.downPlate.Visible and not self.wide then
		-- (under the plate, which is taller with GIVE UP on it: the line lay across that button)
		ok, at, anchor = true, UDim2.new(0.5, 0, 0.34, if self.downGive.Visible then 164 else 116), Vector2.new(0.5, 0)
	end
	at, anchor = if ok and at then at else sp.at, if ok and at then anchor else sp.anchor
	-- (an upright phone's corner is full: a long line under a boss, a target and a party starts below them)
	if at == sp.at and sp.over then
		local top = 0
		for _, f in { self.target, self.party } do
			if f and f.Visible then
				top = math.max(top, f.Position.Y.Offset + math.max(f.Size.Y.Offset, f.AbsoluteSize.Y) + 6)
			end
		end
		local foot = math.max(top + math.max(40, sp.frame.AbsoluteSize.Y), math.floor(self.h * at.Y.Scale))
		at = UDim2.new(at.X.Scale, at.X.Offset, 0, foot)
		-- (that low, the right edge is the string's and the bonus's, buildCombo: it is narrower, not across them)
		local w = math.min(self.w - self.m - 72, self.w - 2 * self.m)
		if foot > self.h * 0.36 + 30 and foot > self.h * 0.4 + 1 and ((self.string and self.string.Visible) or (self.note and self.note.Visible)) then
			sp.slim = true -- (and stays so while it is read)
		end
		if sp.slim then
			w = self.w - 2 * self.m - CombatHud.EDGE
		end
		if sp.frame.Size.X.Offset ~= w then
			sp.frame.Size = UDim2.fromOffset(w, 0)
		end
	end
	-- (over the first fight's lesson, which stands over the keys)
	-- (it steps aside while somebody speaks: over the place it had left, the line lay across the fight)
	local lesson, up = nil, nil
	if self.wide and self.lessonTop then
		lesson, up = self.lessonTop()
	end
	if lesson and up ~= false then
		local y = lesson - self.root.AbsolutePosition.Y - 8
		if y < self.root.AbsoluteSize.Y - 180 then
			at, anchor = UDim2.new(0.5, 0, 0, y), Vector2.new(0.5, 1)
		end
	end
	if sp.frame.Position ~= at then
		sp.frame.Position, sp.frame.AnchorPoint = at, anchor
	end
end

-- the end of a dungeon: what it was, how it went, the numbers; it stays until answered
local END = {
	won = { "GATE CLEARED", "The boss is dead. The Gate will close within the hour.", "heal" },
	lost = { "YOU FELL", "They carried you out.", "danger" },
	fled = { "PULLED OUT", "You walked out of it alive. That counts.", "warn" },
}
-- (time to read a Gate's results, or NEXT GATE pressed on them: walked on sooner, the card outside says them again)
CombatHud.READ = 4
function CombatHud:hadTime(id: any): boolean
	local seen = self.seen
	return seen ~= nil and id ~= nil and seen.id == id and (seen.pressed == true or os.clock() - seen.at >= CombatHud.READ)
end
-- (what a Gate gave. One that breaks while it is drawn used to stay up half made, with buttons that did
-- nothing: now it goes, and the same in plain words comes, with a button that always works)
function CombatHud:summary(d: any)
	local ok, err = pcall(self.drawSummary, self, d)
	if ok then
		return
	end
	warn("[CombatHud] the results: " .. tostring(err))
	if self.summaryFrame then
		pcall(self.summaryFrame.Destroy, self.summaryFrame)
		self.summaryFrame = nil
	end
	local e = END[d.state] or END.won
	local box = Instance.new("TextButton")
	box.Name = "Summary"
	box.AutoButtonColor = false
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.45)
	box.Size = UDim2.fromOffset(300, 130)
	box.BackgroundColor3 = C.panel
	box.BorderSizePixel = 0
	box.TextColor3 = C.text
	box.TextSize = Theme.type.head
	box.TextWrapped = true
	box.ZIndex = 20
	box.Text = tostring(e[1]) .. "\n\nWhat you found is in your bag.\n\nCONTINUE"
	box.Parent = self.root
	self.summaryFrame, self.summaryPage = box, nil
	local function done()
		local inside = d.kind ~= "duel" and d.state == "won" and self.s.dungeon ~= nil and self.s.dungeon.id == d.id
		self:closeSummary()
		self:act(if inside then "leave" else "continue")
	end
	box.Activated:Connect(done)
	pcall(Layers.open, box, { kind = "results", close = done })
end
function CombatHud:drawSummary(d: any)
	self.s.summary = d
	self:hush()
	if not self.seen or self.seen.id ~= d.id then
		self.seen = { id = d.id, at = os.clock() }
	end
	if self.summaryFrame then
		self.summaryFrame:Destroy()
	end
	-- (the fight is over: the thumb buttons step aside until CONTINUE, so a phone's six-Hunter
	-- results aren't under them)
	self:paintTouch()
	local e = END[d.state] or END.won
	local color = K[e[3]]
	-- (going in together: each Hunter's own results, client/UI/GroupResults)
	local group = type(d.results) == "table" and #d.results >= 2
	local low = self.h < 520 -- (a phone on its side)
	-- (NEXT GATE: straight on, with whoever comes along. server/HunterLive/NextGate view)
	local nx = d.kind ~= "duel" and not d.early and type(d.next) == "table"
	-- (two ways on, and yours to pick: two cards over the other two buttons. client/UI/WayCards)
	local cards = nx and WayCards.shows(d.next)
	-- (on a computer never over your Health in the corner)
	local w = math.min(if cards then (if low then 800 else math.clamp(self.w - 2 * 324, 640, 760)) elseif (group and self.wide) or (nx and low) then 640 else 420, self.w - 2 * self.m)
	local shape = if cards then WayCards.shape(self.wide, w, self.h) else nil
	-- (a phone's group results are tall: from the top, and the health bar and the Gate's corner step aside for
	-- them: nothing there is worth reading any more)
	local top = group and not self.wide and not low
	self.covered = top
	self.vitals.Visible = not top
	local rows = nx and w < 560 -- (narrow: it has a row of its own over the other two)
	-- (never past the edge of the screen: six Hunters and what you found are taller than a phone. What
	-- doesn't fit is scrolled, and the two ways on stay in sight under it)
	local HEAD, FOOT = if low then 66 else 84, if shape then shape.foot + 24 elseif rows then 126 elseif nx then 74 else 68
	local most = math.floor(if top then self.h - 8 - 16 elseif low then self.h - 16 else self.h * 0.84 - 16)
	local whole = plate({
		Name = "Summary",
		AnchorPoint = Vector2.new(0.5, if top then 0 else 0.5),
		Position = if top then UDim2.new(0.5, 0, 0, 8) else UDim2.fromScale(0.5, if low then 0.5 else 0.42),
		Size = UDim2.fromOffset(w, most),
		ZIndex = 20,
		Parent = self.root,
	}, color, 0.06)
	self.summaryFrame = whole -- (from its first moment: whatever goes wrong after this, it can be taken down)
	new("UISizeConstraint", { MaxSize = Vector2.new(w, most), Parent = whole })
	-- (the head every window has: the place's own picture, the word over it. The fight is over, so it may
	-- cost a little; what follows is listed on a page of its own under it)
	whole.ClipsDescendants = true
	Kit.hero({ parent = whole, scene = if d.kind == "duel" then "hunter_training" else "gate_street", seed = 7, color = color, height = HEAD, zIndex = 20, radius = 10 })
	local f = new("ScrollingFrame", {
		Name = "Page",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, HEAD),
		Size = UDim2.new(1, 0, 1, -HEAD - FOOT),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = C.strokeHi,
		ZIndex = 20,
		Parent = whole,
	}, {
		Kit.padding(12, 18, 6, 18),
		Kit.list(8),
	})
	Kit.foot(f, C.panel, 22)
	Kit.hug(whole, f, 200)
	local foot = new("Frame", { Name = "Foot", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -14), Size = UDim2.new(1, -36, 0, FOOT - 24), ZIndex = 21, Parent = whole })
	local rank = Theme.rankIndex(d.rank)
	label({ Name = "Title", Text = if d.kind == "duel" then (if d.state == "won" then "DUEL WON" elseif d.state == "lost" then "DUEL LOST" else "DUEL ENDED") else e[1], Position = UDim2.fromOffset(18, HEAD - 64), Size = UDim2.new(1, -36, 0, 32), FontFace = F.title, TextSize = if self.wide then 28 else 28, TextColor3 = if d.state == "won" then C.text else color:Lerp(WHITE, 0.2), LayoutOrder = 1, ZIndex = 23, Parent = whole })
	label({ Name = "Where", Text = string.format("%s%s", if rank then RANKS[rank] .. "-RANK  ·  " else "", string.upper(HunterUi.gateName(d.title or (KIND_WORD[d.kind or "raid"] or "GATE")))), Position = UDim2.fromOffset(18, HEAD - 30), Size = UDim2.new(1, -36, 0, 16), FontFace = F.title, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = if rank then Theme.rankColors[rank]:Lerp(WHITE, 0.3) else C.sub, LayoutOrder = 2, ZIndex = 23, Parent = whole })
	local line = if d.kind == "duel" then "" else e[2]
	local sum = d.summary
	if group and d.early then
		line = "You walked out of it alive, with what you found. The others fight on."
	elseif group and type(sum) == "table" then
		local kills = 0
		for _, r in d.results do
			kills += tonumber(r.kills) or 0
		end
		line = string.format("Together: %d monster%s in %s.", kills, if kills == 1 then "" else "s", seconds(tonumber(sum.seconds) or 0)) .. (if d.state == "won" then "" else " " .. line)
	end
	local said = f
	if group then
		said = self:partyLine(f, d)
	end
	label({ Name = "Line", Text = line, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, TextWrapped = true, LayoutOrder = if group then 1 else 3, ZIndex = 21, Parent = said })
	if group then
		-- (what YOU earned comes first, with what it opened for you: paintFound. The others under it)
		self:paintRows(f)
	elseif type(sum) == "table" and not d.clear then
		local grid = new("Frame", { Name = "Numbers", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52), LayoutOrder = 4, ZIndex = 21, Parent = f }, {
			new("UIGridLayout", { CellSize = UDim2.new(0.25, -6, 1, 0), CellPadding = UDim2.fromOffset(8, 0), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local function cell(order: number, word: string, value: string, col: Color3)
			local c = new("Frame", { Name = word, BackgroundColor3 = C.panelHi, BackgroundTransparency = 0.2, BorderSizePixel = 0, LayoutOrder = order, ZIndex = 21, Parent = grid }, { Kit.corner(5) })
			label({ Text = value, Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 24), FontFace = F.title, TextSize = 22, TextColor3 = col, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 22, Parent = c })
			label({ Text = word, Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 16), FontFace = F.title, TextSize = if self.wide then 13 else 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 22, Parent = c })
		end
		cell(1, "KILLS", tostring(sum.kills or 0), C.text)
		cell(2, "TIME", seconds(tonumber(sum.seconds) or 0), C.text)
		cell(3, "DEALT", Format.number(math.floor(tonumber(sum.dealt) or 0)), K.gold)
		cell(4, "TAKEN", Format.number(math.floor(tonumber(sum.taken) or 0)), K.hp)
	end
	-- (cleared: the grade, the pay counting up, what you found, your level: client/UI/HaulCard)
	self.haul = nil
	if type(haulOf(d)) == "table" then
		if not group and d.clear then
			f.Line.Visible = false -- (GATE CLEARED says it)
		end
		self.haul = HaulCard.make(f, d.clear or { haul = d.got }, { wide = self.wide, z = 21, order = 4, most = if self.h < 520 or (type(d.clear) == "table" and d.clear.few) then 4 else 6, roomy = self.h >= 600 })
		if self.s.haulShown == d.id then
			self.haul:finish() -- (drawn again for a new window size: not played twice)
		end
		self.s.haulShown = d.id
	end
	-- (a loan: what the bank took of this raid's pay, and what is left of it)
	if type(d.loan) == "table" and (tonumber(d.loan.n) or 0) > 0 then
		local left = tonumber(d.loan.left) or 0
		label({ Name = "Loan", Text = string.format("Your loan: the bank took a tenth of the pay, %s. %s", Format.money(d.loan.n), if left > 0 then string.format("%s left to pay.", Format.money(left)) else "It's paid off."), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.uiBold, TextSize = 13, TextColor3 = K.gold, TextWrapped = true, LayoutOrder = 7, ZIndex = 21, Parent = f })
	end
	-- (the powers this Gate gave you, each its mark and its name)
	-- (not on a new Hunter's first two plates: the grade, what they got and the two ways on are enough to read)
	if d.kind ~= "duel" and self.gatePowers and not (type(d.clear) == "table" and d.clear.few) then
		self:powersLine(f, self.gatePowers, 8)
	end
	local two = d.kind ~= "duel" and not d.early
	-- (still in there: the button takes you out, and the X only closes this. It said "Stay in the city" inside a Gate)
	local inside = two and d.state == "won" and self.s.dungeon ~= nil and self.s.dungeon.id == d.id
	local go = Kit.button({ name = "Continue", style = if nx then "secondary" else "primary", cut = 10, text = if inside then "Leave the Gate" elseif two then "Stay in the city" else "Continue", textSize = if two then 14 else 17, size = UDim2.fromScale(1, 1), zIndex = 21, parent = foot })
	-- (read, and closed by hand: with nothing more since, the card outside has nothing to add)
	local function read()
		pcall(function()
			local now = self.s.dungeon
			GateCard.read(d.id, haulOf(self.s.summary or d) or (now and now.id == d.id and haulOf(now)))
		end)
		self:closeSummary()
	end
	-- (STAY after a yes to the next one: they aren't taken along)
	local function stay()
		local now = self.s.summary
		if now and now.next and now.next.me then
			self:act("next", { stay = true })
		end
		read()
		self:act(if inside then "leave" else "continue")
	end
	go.Activated:Connect(stay)
	-- (closed, and nothing else: whoever said yes to the next Gate still goes along. Escape and B do the same)
	Kit.closeButton(whole, read, 24)
	-- (and the same way home as the corner's MY LIFE)
	if two then
		local life = Kit.button({ name = "MyLife", text = "Back to my life", textSize = 14, cut = 10, size = UDim2.new(0.5, -4, 1, 0), position = UDim2.fromScale(1, 0), anchor = Vector2.new(1, 0), zIndex = 21, parent = foot, onClick = function()
			read()
			self:act("life")
		end })
		go.Size = UDim2.new(0.5, -4, 1, 0)
		if shape and shape.row then
			go.AnchorPoint, go.Position, go.Size = Vector2.new(1, 1), UDim2.new(1, -106, 1, 0), UDim2.fromOffset(98, shape.high)
			life.AnchorPoint, life.Position, life.Size = Vector2.new(1, 1), UDim2.fromScale(1, 1), UDim2.fromOffset(98, shape.high)
		elseif rows or shape then
			go.AnchorPoint, go.Position, go.Size = Vector2.new(0, 1), UDim2.fromScale(0, 1), UDim2.new(0.5, -4, 0, 44)
			life.AnchorPoint, life.Position, life.Size = Vector2.new(1, 1), UDim2.fromScale(1, 1), UDim2.new(0.5, -4, 0, 44)
		elseif nx then
			go.AnchorPoint, go.Position, go.Size = Vector2.new(1, 0), UDim2.new(0.73, -4, 0, 0), UDim2.new(0.27, -6, 1, 0)
			life.Size = UDim2.new(0.27, -4, 1, 0)
		end
	end
	local pressed = self.nextGate and self.nextGate.wait -- (drawn again while the press is on its way)
	self.nextGate = nil
	if shape then
		self:nextCards(foot, d.next.ways, shape)
		self.nextGate.wait = pressed
	elseif nx then
		self:nextButton(foot, if rows then UDim2.new(1, 0, 0, 50) else UDim2.new(0.46, -4, 1, 0))
		self.nextGate.wait = pressed
	end
	self.summaryFrame, self.summaryPage = whole, f
	self:paintNext()
	pcall(self.paintTracker, self)
	Layers.open(whole, { kind = "results", close = read })
	self:paintFound()
end
-- every Hunter's row on the results, as they stand now
function CombatHud:paintRows(page: any?)
	local f, d = page or self.summaryPage, self.s.summary
	if not f or not d then
		return
	end
	local old = f:FindFirstChild("GroupResults")
	if old then
		old:Destroy()
	end
	GroupResults.new(f, d.results, { wide = self.wide, z = 21, order = 6 })
end
-- WHAT THE PARTY DID, over the Hunters: the words on the left (yours to fill), the evening's three Gates under them
-- (server/HunterLive/WithFriends evening), and SAY THANKS on the right: one press, once, to all of them
function CombatHud:partyLine(f: any, d: any): any
	local ask = false
	for _, r in d.results do
		ask = ask or (not r.me and (r.state == "in" or r.state == "down"))
	end
	ask = ask and d.state == "won" and not d.early
	local tall = if self.touch then 44 else 32
	local box = new("Frame", { Name = "Party", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if ask then tall else 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3, ZIndex = 21, Parent = f })
	local left = new("Frame", { Name = "Said", BackgroundTransparency = 1, Size = UDim2.new(1, if ask then -120 else 0, 0, if ask then tall else 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 21, Parent = box }, { Kit.list(2, nil, nil, Enum.VerticalAlignment.Center) })
	local e = type(d.clear) == "table" and d.clear.evening
	if type(e) == "table" then
		local more = type(d.clear.bonus) == "table" and tonumber(d.clear.bonus.together) or 0
		label({
			Name = "Evening",
			Text = if e.pay then string.format("%d Gates together tonight: +%d crystals on top.", e.n, more)
				elseif e.n == e.of - 1 then string.format("%d of %d Gates together tonight. One more pays extra crystals.", e.n, e.of)
				else string.format("%d of %d Gates together tonight. The %s pays extra crystals.", e.n, e.of, if e.of == 3 then "third" else "last"),
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.uiMedium, TextSize = 13, TextColor3 = K.gold, TextWrapped = true, LayoutOrder = 2, ZIndex = 21, Parent = left,
		})
	end
	if ask then
		local b, enable = nil :: any, nil :: any
		b, enable = Kit.button({ name = "Thanks", text = if d.thanked then "Thanked" else "Say thanks", textSize = 12, size = UDim2.fromOffset(108, tall), position = UDim2.fromScale(1, 0), anchor = Vector2.new(1, 0), zIndex = 21, parent = box, onClick = function()
			if not self.s.summary or self.s.summary.thanked then
				return
			end
			self.s.summary.thanked = true
			b.Text = "THANKED"
			enable(false)
			self:act("thank")
		end })
		enable(not d.thanked)
	end
	return left
end
-- NEXT GATE, the plate's first button: one press and you're in it, beside whoever said yes. Two lines: what a
-- press does, and who comes along. It says GOING IN until the Gate opens (or why not).
function CombatHud:nextButton(foot: any, size: UDim2)
	local b, setEnabled = Kit.button({ name = "NextGate", style = "primary", text = "", size = size, zIndex = 21, parent = foot, onClick = function()
		local n = self.nextGate
		local d = self.s.summary
		if not n or not d or not d.next or n.wait or (d.next.me and not d.next.gone) then
			return
		end
		n.why = nil
		n.wait = self.clock
		if self.seen then
			self.seen.pressed = true
		end
		self:paintNext()
		self:act("next", { join = d.next.gone ~= nil })
	end })
	local lines = new("Frame", { Name = "Lines", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 22, Parent = b }, { Kit.list(0, nil, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center) })
	local what = label({ Name = "What", Size = UDim2.new(1, -16, 0, 21), FontFace = F.display, TextSize = 17, TextColor3 = C.onAccent, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 1, ZIndex = 22, Parent = lines })
	local who = label({ Name = "Who", Size = UDim2.new(1, -16, 0, 16), FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.onAccent, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 2, ZIndex = 22, Parent = lines })
	self.nextGate = { button = b, what = what, who = who, enable = setEnabled }
end
-- the two ways on: a press on a card is a press on its door
function CombatHud:nextCards(foot: any, ways: any, shape: any)
	local cards = WayCards.new(foot, ways, { shape = shape, z = 21, pick = function(k: number)
		local n, d = self.nextGate, self.s.summary
		if not n or not d or not d.next or n.wait then
			return
		end
		n.why, n.wait, n.way = nil, self.clock, k
		if self.seen then
			self.seen.pressed = true
		end
		self:paintNext()
		self:act("next", { way = k })
	end })
	self.nextGate = { button = cards.frame, cards = cards }
end
local function names(list: { any }): string
	local n = #list
	return if n == 0 then "" elseif n == 1 then tostring(list[1]) elseif n == 2 then list[1] .. " and " .. list[2] else string.format("%s and %d more", tostring(list[1]), n - 1)
end
function CombatHud:paintNext()
	local n = self.nextGate
	local d = self.s.summary
	local x = d and d.next
	if not n or not n.button.Parent or type(x) ~= "table" then
		return
	end
	-- (their leader stepped up, or somebody has gone on ahead: one button instead of the two cards, or the other way round)
	if (n.cards ~= nil) ~= WayCards.shows(x) then
		self:summary(d)
		return
	end
	local rank = tostring(x.rank or "E") .. "-rank"
	local yes, others = x.yes or {}, x.others or {}
	if n.cards then
		n.cards:going(if n.wait then n.way or 1 else nil)
		if n.why then
			n.cards:say(n.why, K.warn)
		elseif #yes > 0 then
			n.cards:say(string.format("Two ways on. %s come%s with you.", names(yes), if #yes == 1 then "s" else ""), K.heal)
		elseif #others > 0 then
			n.cards:say(string.format("Two ways on. %s can follow you.", names(others)))
		elseif x.guideStep then
			n.cards:say(string.format("Gate %d of 5. Pick a door to go in.", x.guideStep))
		else
			n.cards:say("Two ways on. Pick one, and you go straight in.")
		end
		return
	end
	local what, who
	if x.gone then
		what, who = "JOIN " .. x.gone, x.gone .. " is in the next Gate"
	elseif x.me then
		what, who = "READY", string.format("You go in when %s does", tostring(x.lead or "the leader"))
	elseif x.lead then
		what, who = "NEXT GATE WITH " .. x.lead, rank .. "  ·  you go in together"
	elseif #yes > 0 then
		what, who = "NEXT GATE", string.format("%s  ·  %s come%s with you", rank, names(yes), if #yes == 1 then "s" else "")
	elseif #others > 0 then
		what, who = "NEXT GATE", string.format("%s  ·  %s can follow you", rank, names(others))
	else
		what, who = "NEXT GATE", string.format("%s  ·  %s", rank, if type(x.pull) == "string" then x.pull else tostring(x.word or "Low") .. " danger")
	end
	if n.wait then
		what, who = "GOING IN", rank
	end
	n.what.Text = string.upper(what)
	n.who.Text = n.why or who
	n.enable(not (x.me and not x.gone))
end
-- (it didn't take them: why, on the button itself)
function CombatHud:nextNo(why: any)
	local n = self.nextGate
	if n then
		n.wait, n.why, n.whyAt = nil, tostring(why or "Try again."), self.clock
		self:paintNext()
	end
end
-- THE POWERS OF THIS GATE (Hunter/GatePowers, UI/PowerPick): the last ones you had are kept for the
-- results plate, because the server takes them back as the Gate ends. A new Gate asks first, with
-- nothing had yet: that is when the old ones go.
function CombatHud:powers(view: any)
	if type(view) ~= "table" then
		return
	end
	if type(view.have) == "table" and #view.have > 0 then
		self.gatePowers = view.have
	elseif view.open then
		self.gatePowers = nil
	end
end
function CombatHud:powersLine(plate_: Instance, have: { any }, order: number)
	local P = require((game:GetService("ReplicatedStorage") :: any):WaitForChild("LifeSim").Hunter.GatePowers) :: any
	local Pick = require(script.Parent.PowerPick) :: any
	local box = new("Frame", { Name = "Powers", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = 21, Parent = plate_ }, { Kit.list(5) })
	label({ Name = "Head", Text = "Your powers in this Gate", Size = UDim2.new(1, 0, 0, 16), FontFace = F.uiBold, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 1, ZIndex = 21, Parent = box })
	local row = new("Frame", { Name = "Row", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, ZIndex = 21, Parent = box }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), Wraps = true, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	for i, h in have do
		local p = P.byId[h.id]
		if p then
			local color = Pick.colorOf(p)
			local tag = new("Frame", { Name = "Power_" .. h.id, BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = i, ZIndex = 21, Parent = row }, { Kit.corner(5) })
			local icon = MoveIcon.make(p.mark, 16, color:Lerp(WHITE, 0.4))
			icon.Position = UDim2.fromOffset(7, 5)
			icon.Parent = tag
			Kit.raise(icon, 22)
			Kit.padding(0, 9, 0, 0).Parent = label({ Name = "Word", Text = p.name, Position = UDim2.fromOffset(28, 0), Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.text, ZIndex = 22, Parent = tag })
		end
	end
end
function CombatHud:closeSummary()
	self.s.summary = nil
	self.s.found = nil
	self.haul = nil
	self.nextGate = nil
	if self.summaryFrame then
		self.summaryFrame:Destroy()
		self.summaryFrame = nil
	end
	self.covered = false
	self.vitals.Visible = true
	pcall(self.paintTracker, self)
	self:paintTouch()
end

-- ── GOING IN TOGETHER ─────────────────────────────────────────────────────────
-- your own results, when you pull out of a Gate the others go on with (fx "groupResults")
function CombatHud:groupResults(d: any)
	if type(d) ~= "table" or type(d.results) ~= "table" then
		return
	end
	self:summary({ state = d.outcome or "fled", title = d.title, rank = d.rank, results = d.results, early = d.outcome == "fled" or d.outcome == nil })
end

-- DOWN: a teammate can help you up, in time, or the life ends (server/HunterLive/Dungeon: BLEED_OUT)
function CombatHud:buildDown()
	local w = math.min(if self.wide then 420 else 330, self.w - 2 * self.m)
	local f = plate({ Name = "Down", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, if self.wide then 0.56 else 0.34, 0), Size = UDim2.fromOffset(w, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false, ZIndex = 12, Parent = self.root }, C.crimson, 0.15)
	Kit.padding(10, 14, 10, 14).Parent = f
	Kit.list(4, nil, Enum.HorizontalAlignment.Center).Parent = f
	label({ Name = "Title", Text = "You're down", Size = UDim2.new(1, 0, 0, 24), FontFace = F.title, TextSize = 22, TextColor3 = C.crimsonHi, TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 1, ZIndex = 13, Parent = f })
	-- (who is on their way to you: "Kai is 12 m away.")
	self.downWho = label({ Name = "Who", Size = UDim2.new(1, 0, 0, 20), FontFace = F.uiBold, TextSize = 17, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, Visible = false, LayoutOrder = 2, ZIndex = 13, Parent = f })
	-- (how long is left to help you up, when the Gate says)
	local track = new("Frame", { Name = "Bleed", BackgroundColor3 = C.shade, BackgroundTransparency = 0.3, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 6), LayoutOrder = 3, ZIndex = 13, Parent = f }, { Kit.round() })
	self.downLine = label({ Name = "Line", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 4, ZIndex = 13, Parent = f })
	self.downFill = new("Frame", { Name = "Fill", BackgroundColor3 = K.danger, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 14, Parent = track }, { Kit.round() })
	self.downTrack = track
	-- (nobody has to lie there and wait. It costs a life: so it takes two presses)
	local b
	b = Kit.button({ name = "GiveUp", text = "Give up", textSize = 12, size = UDim2.fromOffset(if self.wide then 220 else 200, if self.touch then 44 else 28), zIndex = 14, parent = f, onClick = function()
		if not self.downSure then
			self.downSure = self.clock
			b.Text = string.upper("Sure? " .. (self.downShort or "This life ends"))
			return
		end
		if self.clock - self.downSure < 0.35 then
			return -- (one press that bounced)
		end
		self:act("giveUp")
	end })
	b.LayoutOrder = 5
	self.downGive = b
	self.downPlate = f
end
-- down out in the city: { left, total, hope, cost } from the server (HunterLive/Downed outside); nil: not any more
function CombatHud:setLying(d: any)
	self.s.lying = d
	self:paintDown()
end
-- foes still standing in the hall you're in (a view of the server's: server/HunterLive/Dungeon viewOf)
function CombatHud.foesLeft(d: any): boolean
	local room = type(d) == "table" and (d.state == "fight" or d.state == "boss") and d.room
	return type(room) == "table" and (tonumber(room.left) or 0) > 0
end
function CombatHud:paintDown()
	if not self.downPlate then
		return
	end
	local d = self.s.dungeon
	local lying = self.s.lying
	local on = lying ~= nil or (d ~= nil and d.down == true and d.state ~= "won" and d.state ~= "lost" and d.state ~= "fled")
	-- (the plate lies over the fight's small line: an answer to a press goes on as a card)
	local said = self.s.note
	if on and not self.downPlate.Visible and said and said.plain and self.onUnseen then
		self.s.note = nil
		self:paintNote()
		self.onUnseen(said.text, said.tone)
	end
	if on and not self.downPlate.Visible then
		self:hush(true)
		if self.spoken and not self.spoken.voice then
			self.spoken.frame:Destroy()
			self.spoken = nil
		end
	end
	if on and not self.downPlate.Visible and self.picks then
		self.picks:clear() -- (what you picked up stuck out from under the plate on a phone)
	end
	if on then
		self.s.hits, self.s.hitAge = 0, 99 -- (and so did your count of hits)
		self.combo.Visible, self.comboName.Visible = false, false
	end
	self.downPlate.Visible = on
	self:paintTouch()
	if not on then
		self.downAt, self.downSure = nil, nil
	end
	if on and not self.downSure then
		self.downGive.Text = "GIVE UP"
	end
	if lying then
		self.downTrack.Visible = true
		self.downAt = { clock = self.clock, left = tonumber(lying.left) or 0, total = math.max(1, tonumber(lying.total) or 1) }
		self.downHope, self.downCost = lying.hope == true, tostring(lying.cost or "this life ends")
		self.downGive.Visible = lying.hope == true and lying.noGive ~= true
		self.downShort = if string.find(self.downCost, "medics", 1, true) then "Call the medics" elseif string.find(self.downCost, "clinic", 1, true) then "To the clinic" elseif string.find(self.downCost, "one of", 1, true) then "It costs a life" else "This life ends"
		self:sayHelp()
	elseif on then
		local left = tonumber(d.downLeft)
		self.downTrack.Visible = left ~= nil
		if left then
			self.downAt = { clock = self.clock, left = left, total = math.max(left, (self.downAt and self.downAt.total) or left, 1) }
		end
		local standing = 0
		for _, t in (type(d.team) == "table" and d.team) or {} do
			if not t.me and t.state == "in" then
				standing += 1
			end
		end
		self.downHope = standing > 0 or d.npcHelp == true
		self.downGive.Visible = self.downHope and left ~= nil
		self.downShort = if d.safe then "You are pulled out" elseif (tonumber(game.Players.LocalPlayer:GetAttribute("LivesLeft")) or 1) > 1 then "It costs a life" else "This life ends"
		self.downCost = if d.safe then "you are pulled out, alive" elseif (tonumber(game.Players.LocalPlayer:GetAttribute("LivesLeft")) or 1) > 1 then "you lose one of your lives" else "this life ends"
		self:sayHelp()
	end
end
-- WHO IS COMING: { name, far? (studs), hold? (0 to 1: they are helping you up now) }, a few times a second
-- from client/HunterLive; nil: nobody it knows of
function CombatHud:setHelp(h: any)
	self.help = h
	if self.downPlate and self.downPlate.Visible then
		self:sayHelp()
	end
end
function CombatHud:sayHelp()
	local h = self.help
	local who = if not h then nil
		elseif h.hold then h.name .. " is helping you up"
		elseif h.far and h.far <= 14 then h.name .. " is right by you"
		elseif h.far then string.format("%s is %d m away", h.name, math.floor(h.far + 0.5))
		else h.name .. " can still help you up"
	self.downWho.Visible = who ~= nil
	self.downWho.Text = who or ""
	self.downWho.TextColor3 = if h and h.hold then K.heal else C.text
	self.downFill.BackgroundColor3 = if h and h.hold then K.heal else K.danger
	local left = if self.downAt then math.max(0, math.ceil(self.downAt.left - (self.clock - self.downAt.clock))) else nil
	self.downLine.Text = if not self.downHope and self.s.lying then string.format("Nobody is near enough to help you: %s.", self.downCost)
		elseif not self.downHope then "Nobody is left standing to help you up."
		elseif left then string.format("Up again within %d seconds, or %s.", left, self.downCost or "this life ends")
		else string.format("A teammate can help you up. If nobody does in time, %s.", self.downCost or "this life ends")
end

-- WHAT YOU FOUND, yours alone. Nothing pops up while you fight: client/Notices gathers it and
-- hands it to the results plate (or says it in one card, when there is no plate).
-- bag = { money?, xp?, shards?, crystals?, potion?, level?, points?, items = { { name, gearId, sold } }, texts }
-- -> true when the plate is up and took it
function CombatHud:found(bag: any, words: { string }): boolean
	local f = self.summaryFrame
	if not f or not f.Parent or not self.s.summary then
		return false
	end
	local s = self.s.found or { items = {}, words = {} }
	self.s.found = s
	-- (what the level itself put on you: its own picture, Hunter/Milestones GEAR)
	if bag.picture then
		table.insert(s.items, { gearId = bag.picture })
	end
	-- (the haul has the pay, the items and the level already: only what it doesn't say)
	if self.haul then
		for _, t in bag.texts or {} do
			table.insert(s.words, t.text)
		end
		-- (what they put on you comes first; that there is more to try on, last)
		table.insert(s.words, bag.wear)
		if #s.words == 0 then
			return true
		end
		self:paintFound()
		return true
	end
	for _, it in bag.items or {} do
		table.insert(s.items, it)
	end
	if bag.level then
		table.insert(s.words, 1, string.format("Hunter Level %d", bag.level))
	end
	for _, w in words do
		table.insert(s.words, w)
	end
	self:paintFound()
	return true
end
function CombatHud:paintFound()
	local f, s = self.summaryFrame and self.summaryPage, self.s.found
	if not f or not s then
		return
	end
	local old = f:FindFirstChild("Found")
	if old then
		old:Destroy()
	end
	local box = new("Frame", { Name = "Found", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 5, ZIndex = 21, Parent = f }, { Kit.list(6) })
	label({ Name = "Head", Visible = self.haul == nil, Text = "You found", Size = UDim2.new(1, 0, 0, 16), FontFace = F.uiBold, TextSize = 13, TextColor3 = C.sub, LayoutOrder = 1, ZIndex = 21, Parent = box })
	-- (the haul lists the rest over it: what a level put on you is one low row, its picture and its words beside it. As a
	-- big tile it was cut in two by the two ways on)
	if self.haul then
		local row = new("Frame", { Name = "Gift", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 2, ZIndex = 21, Parent = box })
		local x = 0
		for i = 1, math.min(#s.items, 2) do
			local it = s.items[i]
			local slot = new("Frame", { Name = "Item", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(44, 44), ZIndex = 21, Parent = row }, { Kit.corner(8) })
			local drawn = it.gearId and pcall(function()
				require(script.Parent.ItemPreview).item(slot, it.gearId, { size = UDim2.fromScale(1, 1), zIndex = 22, frame = false, tag = false })
			end)
			slot.Visible = drawn == true
			x += if drawn then 52 else 0
		end
		label({ Name = "Words", Text = table.concat(s.words, "  ·  "), Position = UDim2.fromOffset(x, 0), Size = UDim2.new(1, -x, 1, 0), TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, TextYAlignment = Enum.TextYAlignment.Center, FontFace = F.uiBold, TextSize = 14, TextColor3 = C.money, ZIndex = 21, Parent = row })
		return
	end
	-- (the best of it as pictures, four at most)
	if #s.items > 0 then
		local row = new("Frame", { Name = "Items", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 72), LayoutOrder = 2, ZIndex = 21, Parent = box }, { Kit.list(8, Enum.FillDirection.Horizontal) })
		for i, it in s.items do
			if i > 4 then
				break
			end
			local slot = new("Frame", { Name = "Item", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.fromOffset(72, 72), LayoutOrder = i, ZIndex = 21, Parent = row }, { Kit.corner(8) })
			local drawn = it.gearId and pcall(function()
				require(script.Parent.ItemPreview).item(slot, it.gearId, { size = UDim2.fromScale(1, 1), zIndex = 22 })
			end)
			if not drawn then
				local e = require(script.Parent.Emblem).make("act.shield", 32, C.money)
				e.AnchorPoint = Vector2.new(0.5, 0.5)
				e.Position = UDim2.fromScale(0.5, 0.5)
				e.ZIndex = 22
				e.Parent = slot
			end
		end
	end
	label({ Name = "Words", Text = table.concat(s.words, "  ·  "), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, FontFace = F.uiBold, TextSize = 14, TextColor3 = C.money, LayoutOrder = 3, ZIndex = 21, Parent = box })
end

-- everything, from what it was last told (a new layout)
function CombatHud:paintAll()
	self:paintIdentity()
	self:paintVitals()
	self:paintTracker()
	self:paintBoss()
	self:paintShout()
	self:paintGame()
	self:paintTarget()
	self:paintParty()
	self:paintBar()
	self:paintActions()
	self:paintDown()
	self:paintString()
	self:paintNote()
	local s = self.s
	self.comboNumber.Text = if s.uncounted then "?" else tostring(s.hits)
	self.combo.Visible = s.hits >= 2 and s.hitAge < 2.2 and not self.downPlate.Visible
end

-- ── every frame ───────────────────────────────────────────────────────────────
function CombatHud:step(dt: number)
	self:stepEnding(dt)
	-- (an upright phone in a boss's fight: a title or a spoken line has that corner, what you picked up waits for it)
	self.picks:step(dt, self.party, not self.wide and self.boss.Visible and (self.live ~= nil or (self.spoken ~= nil and self.spoken.frame.Visible)))
	if self.haul then
		self.haul:step(dt)
	end
	self.clock += dt
	local n = self.nextGate
	if n and ((n.wait and self.clock - n.wait > 8) or (n.why and self.clock - n.whyAt > 6)) then
		n.wait, n.why = nil, nil -- (an answer that got lost, or one that has been read)
		self:paintNext()
	end
	self:stepWayOn()
	stepMeter(self.hp, dt)
	stepMeter(self.mp, dt)
	stepMeter(self.bossBar, dt)
	if self.bossGuard then -- (out of reach: its bar is dimmed for exactly as long)
		self.bossGuard -= dt
		self.bossBar.fill.BackgroundTransparency = if self.bossGuard > 0 then 0.65 else 0
		if self.bossGuard <= 0 then
			self.bossGuard = nil
		end
	end
	stepMeter(self.targetBar, dt)
	if self.gameMeter then
		stepMeter(self.gameMeter, dt)
		self:paintGameClock()
	end
	-- quiet again a while after the last blow; never in a Gate, or with a move coming back
	if self.s.dungeon ~= nil or self.s.game ~= nil then
		self:wake(true)
	elseif not self.quiet and self.clock - self.wokeAt > CombatHud.QUIET_AFTER then
		local cooling = false
		for _, slot in SLOTS do
			cooling = cooling or self:onCooldown(slot)
		end
		if not cooling then
			self:setQuiet(true)
		end
	end
	-- the control hints: each until you have used it, then gone
	if self.strip then
		local show = not self.quiet and not self.menuUp and (self.hints or 0) > 0
		if self.strip.Visible ~= show then
			self.strip.Visible = show
		end
	end
	-- what the last blow took, rising a little as it goes
	local mg = self.mpGainS
	if mg then
		local left = mg - os.clock()
		local a = if left > 0.4 then 0 else 1 - math.max(0, left / 0.4)
		self.mpGain.TextTransparency, self.mpGain.TextStrokeTransparency = a, 0.5 + 0.5 * a
		if left <= 0 then
			self.mpGainS = nil
			self:paintWay()
		end
	end
	local dl = self.deltaS
	if dl then
		dl.age += dt
		local a = math.clamp((dl.age - 0.7) / 0.5, 0, 1)
		self.delta.TextTransparency = a
		self.delta.TextStrokeTransparency = 0.5 + 0.5 * a
		self.delta.Position = self.deltaAt - UDim2.fromOffset(0, (if self.wide then 8 else 3) * math.min(1, dl.age))
		if dl.age > 1.2 then
			self.deltaS = nil
		end
	end
	local since = self.comboAt and self.clock - self.comboAt
	self.comboName.Visible = since ~= nil and since < 1.2
	if since then
		self.comboName.TextTransparency = math.clamp((since - 0.8) / 0.4, 0, 1)
		if since >= 1.2 then
			self.comboAt = nil
		end
	end
	-- Focus and the string of blows live only in a fight
	local on = self:fighting()
	if self.s.string and (not on or self.clock > self.s.string.untilAt) then
		self.s.string = nil
		self:paintString()
	end
	local note = self.s.note
	if note then
		-- (an answer to your own press stays its time, whatever the fight does)
		if (not on and not note.plain) or self.clock >= note.untilAt then
			self.s.note = if on and note.held and self.clock < note.held.untilAt then note.held else nil
			self:paintNote()
		elseif math.ceil(note.untilAt - self.clock) ~= note.shown then
			note.shown = math.ceil(note.untilAt - self.clock)
			self:paintNote()
		end
	end
	if self.focus and self.focus.Visible ~= (on and self.s.focus ~= nil) then
		self:paintFocus()
	end
	-- low on Health: the bar beats, and its number goes red
	if self.lowHealth then
		local beat = 0.5 + 0.5 * math.sin(self.clock * 7)
		self.hp.fill.BackgroundColor3 = K.hp:Lerp(WHITE, 0.45 * beat)
		self.hp.text.TextColor3 = K.danger:Lerp(WHITE, 0.25)
		self.wasLow = true
	elseif self.wasLow then
		self.wasLow = false
		self.hp.fill.BackgroundColor3 = K.hp
		self.hp.text.TextColor3 = WHITE
	end
	-- cooldown sweeps: the shade turns away, the seconds count, the slot flashes when it's back [10]
	for _, slot in SLOTS do
		local u = self.slotUi[slot]
		local r = self.s.ready[slot]
		local left = if r then r.at - self.clock else 0
		if left > 0 then
			-- (the shaded share, from the bottom up; redrawn when it has moved a hundredth)
			local share = math.floor(math.clamp(left / r.length, 0, 1) * 100 + 0.5) / 100
			if share ~= u.shown then
				u.shown = share
				-- (the shaded part is the last `share` of the turn: the right half empties first)
				local gone = (1 - share) * 360
				u.cut.right.Rotation = 180 + math.min(gone, 180)
				u.cut.left.Rotation = math.max(gone - 180, 0)
			end
			u.sweep.Visible = true
			u.button:SetAttribute("Cooldown", left)
			u.count.Text = if left >= 10 then string.format("%d", math.ceil(left)) else string.format("%.1f", left)
			if not u.waiting then
				MoveIcon.tint(u.icon, nil, 0.75)
			end
			u.glyph.TextTransparency = 0.75
			u.cost.TextTransparency = 1
			u.waiting = true
		elseif u.waiting or u.sweep.Visible then
			u.waiting = false
			u.shown = -1
			u.lit = 0.45
			u.sweep.Visible = false
			u.button:SetAttribute("Cooldown", nil)
			u.count.Text = ""
			u.cost.TextTransparency = 0
			self:paintCosts()
		end
		if u.lit > 0 then
			u.lit = math.max(0, u.lit - dt)
			u.stroke.Thickness = (if slot == "G" then 2 else 1.4) + u.lit * 6
			u.stroke.Transparency = math.clamp(0.4 - u.lit, 0, 0.4)
		end
	end
	if self.downAt and self.help and self.help.hold then
		self.downFill.Size = UDim2.fromScale(self.help.hold, 1)
	elseif self.downAt then
		self.downFill.Size = UDim2.fromScale(math.clamp((self.downAt.left - (self.clock - self.downAt.clock)) / self.downAt.total, 0, 1), 1)
	end
	-- the count of hits settles after each one and fades when the hitting stops [12]
	local s = self.s
	s.hitAge += dt
	if self.combo.Visible then
		self.comboScale.Scale = 1 + (self.comboScale.Scale - 1) * math.exp(-dt * 12)
		local fade = math.clamp((s.hitAge - 1.6) / 0.6, 0, 1)
		self.comboNumber.TextTransparency = fade
		self.comboWord.TextTransparency = fade
		if s.hitAge > 2.2 then
			self.combo.Visible = false
			s.hits = 0
		end
	end
	-- the red at the edges: a blow fades fast; low Health keeps a slow pulse
	self.hurtAmount = math.max(0, self.hurtAmount - dt * 1.6)
	local low = if self.lowHealth then 0.07 + 0.035 * math.sin(self.clock * 4) else 0
	self.hurtSides.BackgroundTransparency = 1 - math.max(self.hurtAmount, low)
	-- the armed way out lapses
	if self.leaveArmed and self.clock - self.leaveArmed >= 3 then
		self.leaveArmed = nil
		self:paintTracker()
	end
	-- a spoken line fades in, holds as long as it takes to read, fades
	local sp = self.spoken
	if sp and ((self.scene() and (sp.held or 0) < 6) or (self:cardsUp() and (sp.held or 0) < 15)) then
		-- (a scene or its card is up, GATE CLEARED: the line waits for it, one of the two at a time. An upright
		-- phone's three power cards leave no room but on the thumb's buttons: it waits for them too)
		sp.held = (sp.held or 0) + dt
		sp.frame.Visible = false
		if sp.age >= sp.read then
			-- (it was read before the scene: "It's bleeding already" came back once the boss was dead)
			sp.frame:Destroy()
			self.spoken = nil
		end
	elseif sp then
		sp.frame.Visible = true
		self:placeSaid()
		sp.age += dt
		-- (what a Gate says of itself is for the walk in: once blows land it's in the way)
		if sp.info and self.s.hits > 0 and self.s.hitAge < 1 then
			sp.hold = math.min(sp.hold, math.max(sp.age, 1.2))
		end
		local a = if sp.age < 0.15 then 1 - sp.age / 0.15 elseif sp.age > sp.hold then (sp.age - sp.hold) / 0.35 else 0
		a = math.clamp(a, 0, 1)
		sp.frame.BackgroundTransparency = 0.35 + 0.65 * a
		sp.who.TextTransparency = a
		sp.line.TextTransparency = a
		if sp.age > sp.hold + 0.35 then
			sp.frame:Destroy()
			self.spoken = nil
		end
	end
	self:sayNext()
	-- what you found shows a moment, then fades
	-- the line across the middle comes in, holds, goes
	local m = self.live
	if m then
		m.age += dt
		local a = if m.age < 0.2 then 1 - m.age / 0.2 elseif m.age > m.hold then (m.age - m.hold) / 0.4 else 0
		a = math.clamp(a, 0, 1)
		m.title.TextTransparency = a
		m.title.TextStrokeTransparency = 0.4 + 0.6 * a
		m.sub.TextTransparency = a
		m.sub.TextStrokeTransparency = 0.5 + 0.5 * a
		m.shade.BackgroundTransparency = 0.5 + 0.5 * a
		if m.age > m.hold + 0.4 then
			self:dropMoment()
		end
	end
end

return CombatHud
