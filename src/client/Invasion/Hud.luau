--[[
	THE INVASION ON YOUR SCREEN, IN WORDS AND BARS (the Monarch Invasion, client). One band across the whole
	top of the screen, always the same one, never anything on top of anything else:

		warning     who is coming, and the minute running out
		waves       which wave, and how many are left of it
		the fight   the Monarch's Health, edge to edge, with the mark at half where it changes

	Under it, in the middle: what it is doing now and what you do about it (THREE TOLLS: Step into each ring
	after it has burst), with a line that runs out as the blow comes; or that it is out of breath and this is
	your turn. Low in the picture, under what there is to see, and only for something new: the first sign of it, the
	name of whoever has landed and what it says. And for whoever is far away: GO THERE.
	The plate at the end is client/Invasion/Plate.

		it:title(kicker, words, line, seconds, color?)     the low plate (Duel uses it too); words "": only the line
		Hud.plate(W, H) -> { x, y, w, h }                  where that plate stands on a screen of this size
		it:veil(on)                                        everything of it away (a scene plays)
]]
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local U, O = UDim2.new, UDim2.fromOffset

local Hud = {}

local function clock(s: number): string
	local t = math.max(0, math.ceil(s))
	return string.format("%d:%02d", math.floor(t / 60), t % 60)
end

-- THE LOW PLATE: in the lower fifth, over your moves on a computer, over the thumb's buttons on a phone held
-- upright, left of them on one lying down. Never in the middle: there the city falls
function Hud.plate(W: number, H: number): any
	if W < 700 then
		return { x = 0, y = H - 335 - 76, w = W, h = 76, kind = "tall" }
	elseif H < 480 then
		-- (the thumb's buttons reach 365 in from the right: client/UI/CombatHud.TOUCH)
		local w = math.min(420, W - 370 - 60)
		return { x = 60 + (W - 370 - 60 - w) / 2, y = H - 14 - 72, w = w, h = 72, kind = "low" }
	end
	local w = math.min(W, 1100)
	return { x = (W - w) / 2, y = H - 150 - 92, w = w, h = 92, kind = "wide" }
end

function Hud.new(env: any): any
	local kit = env.kit
	local ui = script.Parent.Parent:WaitForChild("UI")
	local Theme = require(ui:WaitForChild("Theme")) :: any
	local UiKit = require(ui:WaitForChild("Kit")) :: any
	local C, FN, T, TY = Theme.colors, Theme.fonts, Theme.tint, Theme.type
	local new = UiKit.new
	local it: any = {}
	local G: any = nil -- the pieces
	local now: any = nil
	local hp: any = nil -- { have, max, shown, ghost, ghostAt }
	local cue: any = nil -- what it is doing: { t0, strike, ends, great }
	local big: any = nil
	local shelters: any = nil

	local function word(props: any): any
		local d: any = { BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = FN.display, TextColor3 = C.text, TextSize = TY.body, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, Text = "" }
		for k, v in props do
			d[k] = v
		end
		return new("TextLabel", d)
	end
	local function shadow(l: any)
		l.TextStrokeColor3 = BLACK
		l.TextStrokeTransparency = 0.45
		return l
	end

	-- ════════════════════════════ THE PIECES ════════════════════════════
	local function size(): (number, number)
		local cam = workspace.CurrentCamera
		local v = cam and cam.ViewportSize
		return if v then v.X else 1280, if v then v.Y else 720
	end
	local function build()
		if G and G.gui.Parent then
			return
		end
		local W, H = size()
		local wide = W >= 700
		-- (a phone lying on its side: wide but low, the thumbs' buttons fill its lower right)
		local low = wide and H < 480
		G = { W = W, H = H, wide = wide }
		G.gui = new("ScreenGui", { Name = "MonarchHud", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 6, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = if env.gui then env.gui.Parent else nil })
		local lord = now and now.lordRow or env.lords.LIST[1]
		-- THE BAND
		local band = new("Frame", { Name = "Band", BackgroundColor3 = BLACK, BackgroundTransparency = 0.15, BorderSizePixel = 0, Size = U(1, 0, 0, 86), Position = O(0, -90), Parent = G.gui }, {
			new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.6, 0.5), NumberSequenceKeypoint.new(1, 1) }) }),
		})
		G.band = band
		-- (Roblox's own buttons stand left of it: how far they reach, Roblox says; never less than they do today)
		local left = if wide then 128 else 116
		pcall(function()
			left = math.max(left, math.min(W * 0.45, game:GetService("GuiService").TopbarInset.Min.X + 12))
		end)
		G.left, G.inset = left, if wide then 0 else 14
		G.name = shadow(word({ Name = "Name", Position = O(left, 6), Size = U(1, -left - 120, 0, 34), TextSize = if wide then TY.big else TY.title, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3, Parent = band }))
		G.who = shadow(word({ Name = "Title", Position = O(left, 12), Size = U(0.4, 0, 0, 24), FontFace = FN.displayMed, TextSize = TY.head, TextColor3 = lord.color, TextTruncate = Enum.TextTruncate.AtEnd, Visible = wide, ZIndex = 3, Parent = band }))
		G.value = shadow(word({ Name = "Value", AnchorPoint = Vector2.new(1, 0), Position = U(1, -14, 0, 6), Size = O(200, 34), TextSize = if wide then TY.big else TY.title, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3, Parent = band }))
		-- the bar: from where Roblox's own buttons end to the other edge (it ran on underneath them)
		local tall = if wide then 15 else 11
		local bar = new("Frame", { Name = "Bar", BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.12, BorderSizePixel = 0, Position = O(left, 43), Size = U(1, -left - 10, 0, tall), ZIndex = 2, Parent = band }, {
			new("UIStroke", { Color = lord.deep:Lerp(lord.color, 0.45), Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			UiKit.corner(3),
		})
		G.bar = bar
		local inside = new("Frame", { Name = "Inside", BackgroundTransparency = 1, ClipsDescendants = true, Position = O(2, 2), Size = U(1, -4, 1, -4), ZIndex = 2, Parent = bar })
		G.ghost = new("Frame", { Name = "Ghost", BackgroundColor3 = C.light, BackgroundTransparency = 0.25, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ZIndex = 2, Parent = inside })
		G.fill = new("Frame", { Name = "Fill", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ZIndex = 3, Parent = inside }, {
			new("UIGradient", { Name = "Paint", Rotation = 0, Color = ColorSequence.new(lord.color:Lerp(BLACK, 0.18), lord.color) }),
		})
		G.shine = new("Frame", { Name = "Shine", BackgroundColor3 = WHITE, BackgroundTransparency = 0.72, BorderSizePixel = 0, Size = U(1, 0, 0.36, 0), ZIndex = 4, Parent = G.fill })
		G.tip = new("Frame", { Name = "Edge", AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, Position = UDim2.fromScale(1, 0), Size = U(0, 3, 1, 0), ZIndex = 5, Parent = G.fill })
		-- a line at every tenth, and the mark at half: there it changes
		G.ticks = new("Frame", { Name = "Ticks", BackgroundTransparency = 1, Position = O(2, 2), Size = U(1, -4, 1, -4), ZIndex = 5, Parent = bar })
		for i = 1, 9 do
			new("Frame", { Name = "Tick", BackgroundColor3 = BLACK, BackgroundTransparency = if i == 5 then 0 else 0.55, BorderSizePixel = 0, Position = UDim2.fromScale(i / 10, 0), Size = U(0, if i == 5 then 3 else 1, 1, 0), ZIndex = 5, Parent = G.ticks })
		end
		G.half = new("Frame", { Name = "Half", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Position = UDim2.fromScale(0.5, 0.5), Rotation = 45, Size = O(tall + 3, tall + 3), ZIndex = 6, Parent = bar }, {
			new("UIStroke", { Color = lord.glow, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			new("Frame", { Name = "Heart", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = lord.glow, BorderSizePixel = 0, Position = UDim2.fromScale(0.5, 0.5), Size = U(1, -8, 1, -8), ZIndex = 7 }),
		})

		-- WHAT IT IS DOING
		local cw = if wide then 460 else W - 24
		G.cue = new("Frame", { Name = "Cue", AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = BLACK, BackgroundTransparency = 0.3, BorderSizePixel = 0, Position = U(0.5, 0, 0, if wide then 74 else 286), Size = O(cw, 58), Visible = false, Parent = G.gui }, {
			new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.18, 0.1), NumberSequenceKeypoint.new(0.82, 0.1), NumberSequenceKeypoint.new(1, 1) }) }),
		})
		G.cueName = shadow(word({ Name = "Move", Position = O(0, 4), Size = U(1, 0, 0, 26), TextSize = TY.title, TextColor3 = lord.glow, TextXAlignment = Enum.TextXAlignment.Center, Parent = G.cue }))
		G.cueTip = shadow(word({ Name = "Tip", Position = O(0, 29), Size = U(1, 0, 0, 20), FontFace = FN.uiBold, TextSize = TY.body, TextXAlignment = Enum.TextXAlignment.Center, Parent = G.cue }))
		G.cueLine = new("Frame", { Name = "Left", AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = lord.color, BorderSizePixel = 0, Position = U(0.5, 0, 1, 0), Size = U(0.6, 0, 0, 3), Parent = G.cue })

		-- THE LOW PLATE
		local at = Hud.plate(W, H)
		local size1 = if at.kind == "wide" then TY.stage else TY.hero
		G.plate = at
		G.big = new("Frame", { Name = "Words", BackgroundColor3 = BLACK, BackgroundTransparency = 0.45, BorderSizePixel = 0, Position = O(at.x, at.y), Size = O(at.w, at.h), Visible = false, Parent = G.gui }, {
			new("UIGradient", { Name = "Fade", Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.15), NumberSequenceKeypoint.new(0.7, 0.15), NumberSequenceKeypoint.new(1, 1) }) }),
		})
		-- (kicker, name, line: one under the other. The name is as large as fits: an upright phone is narrow)
		G.rise = 17
		local tall1 = if at.kind == "wide" then 46 elseif at.kind == "low" then 32 else 28
		G.kicker = shadow(word({ Name = "Kicker", Position = O(0, 1), Size = U(1, 0, 0, 18), FontFace = FN.displayMed, TextSize = TY.body, TextColor3 = lord.color, TextXAlignment = Enum.TextXAlignment.Center, Parent = G.big }))
		G.ghosts = {}
		for i = 1, 2 do
			G.ghosts[i] = word({ Name = "Ghost" .. i, Position = O(G.inset, G.rise), Size = U(1, -2 * G.inset, 0, tall1), TextSize = size1, TextColor3 = if i == 1 then lord.color else T.blood, TextTransparency = 0.45, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, Parent = G.big })
		end
		G.title = shadow(word({ Name = "Title", Position = O(G.inset, G.rise), Size = U(1, -2 * G.inset, 0, tall1), TextSize = size1, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3, Parent = G.big }))
		for _, l in { G.title, G.ghosts[1], G.ghosts[2] } do
			new("UITextSizeConstraint", { MaxTextSize = l.TextSize, MinTextSize = 18, Parent = l })
			l.TextScaled = true
		end
		G.line = shadow(word({ Name = "Line", FontFace = FN.uiMedium, TextSize = if at.kind == "wide" then TY.head else TY.body, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, Parent = G.big }))
		-- (under the name; alone, in the middle of a lower plate)
		G.fit = function(alone: boolean)
			local h = if alone then 44 else at.h
			G.big.Position, G.big.Size = O(at.x, at.y + at.h - h), O(at.w, h)
			local top = if alone then 2 else G.rise + tall1
			G.line.Position, G.line.Size = U(0.04, 0, 0, top), U(0.92, 0, 0, h - top - 2)
		end
		G.fit(false)

		-- GO THERE, for whoever is far away
		G.join = UiKit.button({ text = "GO THERE", size = O(178, 42), style = "primary", onClick = function()
			if G.asking then
				return
			end
			G.asking = true
			task.spawn(function()
				local ok, r = pcall(env.call, "hwInvasion", { mode = "join" })
				G.asking = false
				if ok and type(r) == "table" and r.ok == false and r.error then
					env.toast(tostring(r.error), C.crimsonHi)
				end
			end)
		end })
		G.join.Name = "GoThere"
		G.join.Parent = G.gui
		G.join.AnchorPoint = Vector2.new(0.5, 0)
		G.join.Position = U(0.5, 0, 0, if wide then 76 else 288)
		G.join.Visible = false

		-- WHERE THE NEAREST BLUE CIRCLE IS
		G.safe = new("Frame", { Name = "Safe", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.2, BorderSizePixel = 0, Size = O(92, 34), Visible = false, Parent = G.gui }, {
			UiKit.corner(5),
			new("UIStroke", { Color = T.blue, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		})
		G.safeText = word({ Name = "Far", Size = UDim2.fromScale(1, 1), TextSize = TY.head, TextColor3 = T.blue, TextXAlignment = Enum.TextXAlignment.Center, Parent = G.safe })
		it:lord(lord)
	end

	function it.lord(_self: any, lord: any)
		G.lord = lord
		G.half.UIStroke.Color, G.half.Heart.BackgroundColor3 = lord.glow, lord.glow
		G.cueName.TextColor3, G.cueLine.BackgroundColor3, G.kicker.TextColor3, G.who.TextColor3 = lord.glow, lord.color, lord.color, lord.color
	end
	-- the bar's color: the Monarch's own; the second form burns
	local function paint(a: Color3, b: Color3)
		G.fill.Paint.Color = ColorSequence.new(a, b)
	end

	-- the name, and its title right beside it when there is room
	-- (short: what an upright phone says instead)
	local function name(words: string, title: string?, short: string?)
		G.name.Text = if short and not G.wide then short else words
		if G.wide and title and title ~= "" then
			G.who.Text = title
			G.who.Visible = true
			G.beside = nil
			it:beside()
		else
			G.who.Visible = false
		end
	end

	-- (right of the name, as wide as that is drawn; before it has been, about that)
	function it.beside(_self: any)
		local w = 0
		pcall(function()
			w = G.name.TextBounds.X
		end)
		-- (before the letters are there it is guessed; never less than the letters can be)
		w = math.max(w, #G.name.Text * G.name.TextSize * 0.68)
		if G.beside ~= w then
			G.beside = w
			G.who.Position = O(G.left + w + 20, 12)
			G.who.Size = U(1, -(G.left + w + 20 + (if G.W < 1000 then 92 else 150)), 0, 24)
		end
	end

	-- ════════════════════════════ LARGE WORDS ════════════════════════════
	-- once, low in the picture (over it hangs the sky, and whoever fell out of it, and what falls because of
	-- it): they come in out of joint, settle, and go
	function it.title(_self: any, kicker: string?, words: string, line: string?, seconds: number, color: Color3?)
		build()
		G.kicker.Text, G.title.Text, G.line.Text = kicker or "", words, line or ""
		G.title.TextColor3 = color or C.light
		for _, g in G.ghosts do
			g.Text = words
		end
		G.fit(words == "")
		big = { t = 0, long = seconds, alone = words == "" }
		G.big.Visible = true
	end
	local function words(dt: number)
		if not big then
			return
		end
		big.t += dt
		local t, long = big.t, big.long
		local k = math.clamp(t / 0.25, 0, 1) * math.clamp((long - t) / 0.4, 0, 1)
		G.big.BackgroundTransparency = 1 - 0.55 * k
		local out = t < 0.34 or (t > long - 0.3) or (t % 1.9 < 0.07)
		for i, g in G.ghosts do
			g.Visible = out and k > 0 and not big.alone
			g.Position = O(G.inset + (if i == 1 then 1 else -1) * math.random(5, 16), G.rise + math.random(-4, 4))
		end
		G.title.Position = O(G.inset + (if out then math.random(-5, 5) else 0), G.rise + math.floor((1 - math.clamp(t / 0.16, 0, 1)) * -26))
		for _, l in { G.title, G.kicker, G.line } do
			l.TextTransparency = 1 - k
			l.TextStrokeTransparency = 1 - 0.55 * k
		end
		if t >= long then
			big = nil
			G.big.Visible = false
		end
	end

	-- ════════════════════════════ WHAT IS ON ════════════════════════════
	function it.state(_self: any, d: any, was: any, late: any)
		now = d
		build()
		local lord = d.lordRow
		it:lord(lord)
		local L = string.upper(lord.name)
		local T2 = string.upper(lord.title)
		G.up = true
		G.half.Visible, G.ticks.Visible = false, false
		G.value.TextColor3 = C.light
		local fresh = not late
		if d.name == "warning" then
			-- (who, where and how long: up here all the time. Its title stands in the sky)
			name(L .. " IS COMING", if d.label then "OVER " .. string.upper(d.label) else T2, L)
			paint(lord.color:Lerp(BLACK, 0.25), lord.color)
			if fresh then
				-- (who, where and when are up here, what it is called stands in the sky: the plate has only what
				-- neither of them says, the first sign of it)
				it:title(nil, "", lord.says.warning, 4.5)
			end
		elseif d.name == "waves" then
			G.wave = nil
			it:on_left(d.left or 0, d)
			if d.mixed and fresh then
				-- (a street of mixed ranks, said once: somebody on their first day is needed too)
				local t = env.now()
				cue = { t0 = t, strike = t + 6, born = os.clock(), good = true }
				G.cueName.Text, G.cueTip.Text = "EVERY BLOW COUNTS", "Here even a new Hunter hits hard. Everybody in!"
				G.cueName.TextColor3, G.cueLine.BackgroundColor3 = T.blue, T.blue
			end
		elseif d.name == "hush" then
			name("LOOK UP", nil)
			G.value.Text = ""
			paint(lord.glow, lord.color)
			hp = nil
			G.target = 0
		elseif d.name == "arrival" then
			name(L, T2)
			G.value.Text = ""
			G.target = 0
		elseif d.name == "stage1" or d.name == "stage2" then
			local second = d.name == "stage2"
			name(if second then lord.second.name else L, if second then nil else T2)
			paint(if second then T.blood else lord.color:Lerp(BLACK, 0.15), if second then lord.glow else lord.color)
			G.half.Visible, G.ticks.Visible = not second, true
			it:on_hp(d.hp or 1, d)
			if hp and fresh then
				-- (it fills up before your eyes)
				hp.shown = if second then hp.have / hp.max else 0
				hp.ghost = hp.shown
			end
		elseif d.name == "ending" then
			cue = nil
			name(if d.outcome == "won" then L .. " HAS FALLEN" else L .. " LEAVES", nil, if d.outcome == "won" then L .. " FELL" else nil)
			G.value.Text = ""
			G.target = 0
			hp = nil
		else
			G.up = d.name ~= "scene"
			cue = nil
		end
		_ = was
	end
	-- the results plate opens: it says who fell, so the band goes (on a lying phone it would look out behind it)
	function it.away()
		if G then
			G.up = false
		end
	end
	function it.on_left(_self: any, left: number, d: any)
		if not G or not now or now.name ~= "waves" then
			return
		end
		local lord = now.lordRow
		local wave = d.wave or now.wave or 1
		now.left, now.of, now.wave = left, d.of or now.of or 1, wave
		if G.wave ~= wave then
			G.wave = wave
			name(string.format("WAVE %d OF %d", wave, #env.cfg.waves), "THEY FALL OUT OF THE SKY")
			paint(lord.color:Lerp(BLACK, 0.2), lord.glow)
			G.fillNow = 1
		elseif left == 0 then
			name(string.format("WAVE %d IS OVER", wave), if wave < #env.cfg.waves then "GET READY" else nil)
			kit.sound(nil, "ab.ui.ready.chime", nil, 0.6, 0.9)
		end
		G.value.Text = if left == 0 then "0 LEFT" else string.format("%d LEFT", left)
		G.valueKick = 1
		G.target = left / math.max(1, now.of)
	end
	function it.on_hp(_self: any, v: number, d: any)
		if not G or (now and now.name == "ending") then
			return
		end
		local max = math.max(1, d.max or (hp and hp.max) or 1)
		if not hp then
			hp = { have = v, max = max, shown = v / max, ghost = v / max, wait = 0 }
		end
		if v < hp.have then
			local took = (hp.have - v) / max
			hp.wait = 0.45
			hp.flash = math.min(1, (hp.flash or 0) + 0.25 + took * 30)
			if took >= env.cfg.feel.big then
				hp.jolt = math.min(1, 0.35 + took * 14)
			end
		end
		hp.have, hp.max = v, max
	end

	-- ── what it is doing now ──
	function it.on_attack(_self: any, a: any)
		if not G or not a.name then
			return
		end
		local lord = G.lord
		local great = a.great == true
		cue = { t0 = a.t0, strike = a.t0 + (a.strikes[#a.strikes] or a.long), born = os.clock() }
		G.cueName.Text, G.cueTip.Text = a.name, a.tip or ""
		G.cueName.TextColor3 = if great then T.blood:Lerp(WHITE, 0.2) else lord.glow
		G.cueLine.BackgroundColor3 = if great then T.blood else lord.color
		if great then
			kit.sound(nil, "ab.charge.big", nil, 0.9, 0.8)
		end
	end
	function it.on_strike(_self: any, when: number)
		if cue and not cue.good then
			cue.strike = math.max(cue.strike, cue.t0 + when)
		end
	end
	function it.on_tired(_self: any, seconds: number)
		if not G then
			return
		end
		local t = env.now()
		cue = { t0 = t, strike = t + seconds, born = os.clock(), good = true }
		G.cueName.Text, G.cueTip.Text = "OUT OF BREATH", "Your turn: give it all you have. Now every blow counts in full."
		G.cueName.TextColor3, G.cueLine.BackgroundColor3 = T.blue, T.blue
		kit.sound(nil, "ab.ui.ready", nil, 0.7, 1)
	end
	-- you went down: who has you, and for how long
	function it.on_down(_self: any, d: any)
		it:title(nil, "YOU WENT DOWN", string.format("The medics have you. Back in the fight in %d seconds.", math.ceil(d.seconds or 4)), d.seconds or 4, T.blood:Lerp(WHITE, 0.3))
	end
	function it.on_safe(_self: any, s: any)
		shelters = { at = s.at, untilT = env.now() + s.seconds, r = s.radius }
	end

	local function show(k: number)
		-- (it slides down from the top)
		G.band.Position = O(0, math.floor(-92 * (1 - k)))
	end
	function it.veil(_self: any, on: boolean)
		it.hidden = on
	end

	function it.step(_self: any, dt: number)
		if not G or not now then
			return
		end
		local W, H = size()
		if math.abs(W - G.W) > 2 or math.abs(H - G.H) > 2 then
			-- (the window changed: made again for the new size)
			G.gui:Destroy()
			G = nil
			big = nil
			it:state(now, now, true)
			return
		end
		local t = env.now()
		G.gui.Enabled = not it.hidden
		G.k = (G.k or 0) + ((if G.up then 1 else 0) - (G.k or 0)) * math.min(1, dt * 7)
		show(G.k)
		words(dt)
		if G.who.Visible then
			it:beside()
		end
		-- the bar
		if now.name == "warning" then
			local left = math.max(0, now.ends - t)
			G.value.Text = clock(left)
			G.fill.Size = UDim2.fromScale(math.clamp(left / math.max(1, now.ends - now.began), 0, 1), 1)
			G.ghost.Size = UDim2.fromScale(0, 1)
			local last = left <= 10 and left > 0
			G.value.TextColor3 = if last and t % 1 < 0.5 then T.blood:Lerp(WHITE, 0.25) else C.light
			local s = math.ceil(left)
			if last and G.tick ~= s then
				G.tick = s
				kit.sound(nil, "city.beep", nil, 0.35, if s <= 3 then 1.3 else 1)
			end
		elseif hp then
			local have = hp.have / hp.max
			hp.shown += (have - hp.shown) * math.min(1, dt * (if hp.shown < have then 2.4 else 16))
			hp.wait -= dt
			if hp.wait <= 0 then
				hp.ghost += (hp.shown - hp.ghost) * math.min(1, dt * 5)
			end
			hp.ghost = math.max(hp.ghost, hp.shown)
			G.fill.Size, G.ghost.Size = UDim2.fromScale(hp.shown, 1), UDim2.fromScale(hp.ghost, 1)
			G.value.Text = if have <= 0 then "0%" elseif have < 0.01 then "1%" else string.format("%d%%", math.floor(have * 100 + 0.5))
			hp.flash = math.max(0, (hp.flash or 0) - dt * 5)
			G.shine.BackgroundTransparency = 0.72 - 0.6 * hp.flash
			hp.jolt = math.max(0, (hp.jolt or 0) - dt * 4)
			G.bar.Position = O(G.left + (if hp.jolt > 0 then math.random(-6, 6) * hp.jolt else 0), 43 + (if hp.jolt > 0 then math.random(-3, 3) * hp.jolt else 0))
		else
			G.fillNow = (G.fillNow or 0) + ((G.target or 0) - (G.fillNow or 0)) * math.min(1, dt * 8)
			G.fill.Size = UDim2.fromScale(G.fillNow, 1)
			G.ghost.Size = UDim2.fromScale(0, 1)
		end
		G.tip.Visible = G.fill.Size.X.Scale > 0.002
		if G.valueKick and G.valueKick > 0 then
			G.valueKick = math.max(0, G.valueKick - dt * 5)
			G.value.Position = U(1, -14, 0, 6 - math.floor(6 * G.valueKick))
		end
		-- the attack's line
		if cue then
			local left = cue.strike - t
			local k = math.clamp((os.clock() - cue.born) / 0.12, 0, 1)
			if left <= -0.25 then
				cue = nil
			else
				G.cue.Size = O((if G.wide then 460 else W - 24) * (0.86 + 0.14 * k), 58)
				G.cueLine.Size = U(0.72 * math.clamp(left / math.max(0.1, cue.strike - cue.t0), 0, 1), 0, 0, 3)
			end
		end
		G.cue.Visible = cue ~= nil
		-- far away? come along
		local root = kit.me()
		local far = 0
		if root and now.at then
			local at = env.v3(now.at)
			far = Vector3.new(root.CFrame.Position.X - at.X, 0, root.CFrame.Position.Z - at.Z).Magnitude
		end
		local ask = far > env.cfg.radius + 40 and now.name ~= "ending" and now.name ~= "scene" and now.name ~= "arrival" and big == nil and cue == nil
		if G.join.Visible ~= ask then
			G.join.Visible = ask
		end
		-- the nearest blue circle
		local on = false
		if shelters and t < shelters.untilT and root then
			local best, bd = nil, math.huge
			for _, p in shelters.at do
				local at = env.v3(p)
				local d = Vector3.new(at.X - root.CFrame.Position.X, 0, at.Z - root.CFrame.Position.Z).Magnitude
				if d < bd then
					best, bd = at, d
				end
			end
			local cam = workspace.CurrentCamera
			if best and cam then
				local inside = bd <= shelters.r
				local q, front = nil, false
				pcall(function()
					q, front = cam:WorldToViewportPoint(best + Vector3.new(0, 9, 0))
				end)
				local x, y = W / 2, H * 0.62
				if q and front and q.Z > 0 then
					x, y = math.clamp(q.X, 60, W - 60), math.clamp(q.Y, 130, H - 190)
				elseif q then
					x, y = if q.X > W / 2 then 60 else W - 60, H * 0.55
				end
				G.safe.Position = O(x, y)
				G.safeText.Text = if inside then "STAY" else string.format("%d m", math.max(1, math.floor((bd - shelters.r) / 3.2 + 0.5)))
				G.safeText.TextColor3 = if inside then T.green else T.blue
				on = true
			end
		end
		G.safe.Visible = on
	end

	function it.clear(_self: any)
		if G then
			G.gui:Destroy()
		end
		G, now, hp, cue, big, shelters = nil, nil, nil, nil, nil, nil
	end
	return it
end

return Hud
