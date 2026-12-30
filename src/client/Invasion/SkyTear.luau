--[[
	THE TORN SKY (the Monarch Invasion, client): the crack that opens over the place, its flicker, the great
	letters under it, the Gates that hang in the air, and what drops out of them.

	THE CRACK is a hole torn in the sky, 430 studs long: a dark nothing with ragged, burning edges, and thin
	cracks running out of it as in glass. It hangs behind the place as YOU see it when it opens, low enough to be
	on your screen without looking up far, and there it STAYS: nothing in the sky moves as you walk or turn (it used
	to swing round after you, and that looked like the whole sky sliding). Only while it is wholly behind your
	back does it take the side of the place you'd see it on. Now and then it glitches: a slice of it jumps aside,
	its colours come apart, and so do the letters; the crack as a whole never leaves its place.
	THE LETTERS stand in the sky as a sign half a screen wide: MONARCH INVASION and the time left; then
	the wave and how many are left; then nothing, while it fights; at the end how it went. They have a piece of
	sky of their own, under the lowest tooth of the crack, and nothing stands in front of them.
	THE GATES are the game's own (client/GateVfx) in the colours of whoever is coming.

		it:mouth() -> Vector3       where the crack is, for you (the Monarch falls out of it: Body)
		it:tearOpen(k)              how wide it stands (1: as in a wave)
	Your own pictures: Hunter/Invasion/Hooks.sky (crack, glitch, letters).
]]
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

local Sky = {}
Sky.BEYOND = 330 -- how far behind the place it hangs
Sky.UP = 284 -- how high, with letters under it or without
Sky.LONG, Sky.WIDE = 560, 34 -- (how far its edges stand from its middle, at the widest)
Sky.NEAR = 346 -- from how far the letters are measured: as near as anybody stands to them, so they always fit
Sky.WIDEST = 0.95 -- the widest it stands open over letters: they hang under that, and needn't move when it opens
Sky.GAP = 9 -- between the crack's lowest tooth and the letters
Sky.LOW = 26 -- no letter is lower than this over the street
Sky.PART = 0.56 -- how much of the screen's width the letters may have (upright phones: nearly all of it)

-- what the crack stands open at in each part
local OPEN = { warning = 0.5, waves = 0.8, hush = 0.55, arrival = 1.35, stage1 = 0.8, scene = 0.9, stage2 = 1.15, ending = 0.9 }
-- how often it glitches: seconds between two
local FLICKER = { warning = { 0.5, 1.7 }, waves = { 2.4, 6 }, hush = { 0.2, 0.5 }, arrival = { 0.12, 0.4 }, stage1 = { 3, 8 }, scene = { 2, 5 }, stage2 = { 0.8, 2.6 }, ending = { 0.4, 1.2 } }
local NOISE = { "/", "#", "X", "=", "<", ">", "|", "+", "%", "7", "V", "Z" }

-- the light over the city while it is here, one for each of the four and one for each second form
local MOODS = {
	corrow = { { hour = 17.9, air = { density = 0.3, haze = 1.8, color = Color3.fromRGB(222, 178, 112), glare = 0.2 }, grade = { tint = Color3.fromRGB(255, 244, 224), contrast = 0.08 } }, { hour = 0.4, exposure = 0.4, air = { density = 0.3, haze = 1.5, color = Color3.fromRGB(176, 132, 72) }, grade = { tint = Color3.fromRGB(255, 242, 222), contrast = 0.1 } } }, -- art: his gold
	isaura = { { hour = 16.9, air = { density = 0.36, haze = 1.9, color = Color3.fromRGB(150, 186, 224) }, grade = { tint = Color3.fromRGB(232, 244, 255), saturation = -0.04, contrast = 0.06 } }, { hour = 0.6, exposure = 0.42, air = { density = 0.34, haze = 1.6, color = Color3.fromRGB(96, 134, 190) }, grade = { tint = Color3.fromRGB(230, 242, 255), contrast = 0.1 } } }, -- art: her glass
	marrowen = { { hour = 18.3, air = { density = 0.3, haze = 1.9, color = Color3.fromRGB(214, 104, 92), glare = 0.24 }, grade = { tint = Color3.fromRGB(255, 232, 226), contrast = 0.09 } }, { hour = 0.4, exposure = 0.38, air = { density = 0.3, haze = 1.6, color = Color3.fromRGB(176, 62, 66) }, grade = { tint = Color3.fromRGB(255, 228, 222), contrast = 0.1 } } }, -- art: her red
	saverne = { { hour = 16.4, air = { density = 0.38, haze = 2.1, color = Color3.fromRGB(110, 172, 172) }, grade = { tint = Color3.fromRGB(228, 255, 250), contrast = 0.06 } }, { hour = 0.6, exposure = 0.42, air = { density = 0.36, haze = 1.8, color = Color3.fromRGB(54, 118, 128) }, grade = { tint = Color3.fromRGB(224, 252, 248), contrast = 0.1 } } }, -- art: his deep water
}

local function clock(s: number): string
	local t = math.max(0, math.ceil(s))
	return string.format("%d:%02d", math.floor(t / 60), t % 60)
end

function Sky.new(env: any): any
	local kit, TEX = env.kit, env.kit.TEX
	local it: any = {}
	local S: any = nil
	local gates: { any } = {}
	pcall(function()
		local Moods = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("WorldMoods") :: any) :: any
		for id, two in MOODS do
			Moods.stage("city", "monarch_" .. id, two[1])
			Moods.stage("city", "monarch2_" .. id, two[2])
		end
	end)

	-- ════════════════════════════ THE CRACK ════════════════════════════
	-- which way it hangs: behind the place, from where you stand
	local function away(): Vector3
		local root = kit.me()
		local from = if root then root.CFrame.Position else kit.eye()
		local d = V(S.at.X - from.X, 0, S.at.Z - from.Z)
		return if d.Magnitude > 24 then d.Unit else S.dir or V(0, 0, -1)
	end
	local function place()
		-- (its own right is along it; it looks back at you)
		local at = S.at + S.dir * Sky.BEYOND
		S.mouth = V(at.X, S.floor + Sky.UP, at.Z)
		local yaw = math.atan2(S.dir.X, S.dir.Z)
		S.hold.CFrame = F(S.mouth) * A(0, yaw, 0)
		S.box.CFrame = S.hold.CFrame
		local sign = S.at + S.dir * (Sky.BEYOND - 30)
		S.sign.CFrame = F(sign.X, S.floor + S.signUp, sign.Z) * A(0, yaw, 0) * A(math.rad(-9), 0, 0)
	end
	-- is that way out of your picture, and well out of it (it is a third of the sky wide)
	local function behindYou(dir: Vector3): boolean
		local cam = workspace.CurrentCamera
		if not cam then
			return false
		end
		local eye, look = cam.CFrame.Position, cam.CFrame.LookVector
		local to = S.at + dir * Sky.BEYOND - eye
		local a, b = V(look.X, 0, look.Z), V(to.X, 0, to.Z)
		return a.Magnitude > 0.05 and b.Magnitude > 1 and a.Unit:Dot(b.Unit) < -0.3
	end
	-- a triangle, out of two wedges: three points in, two sizes and places out
	local function tri(a: Vector3, b: Vector3, c: Vector3): (Vector3, CFrame, Vector3, CFrame)
		local ab, ac, bc = b - a, c - a, c - b
		local d1, d2, d3 = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
		if d1 > d2 and d1 > d3 then
			c, a = a, c
		elseif d2 > d3 and d2 > d1 then
			a, b = b, a
		end
		ab, ac, bc = b - a, c - a, c - b
		local cross = ac:Cross(ab)
		if cross.Magnitude < 1e-3 or bc.Magnitude < 1e-3 then
			return V(0.05, 0.05, 0.05), F(a), V(0.05, 0.05, 0.05), F(a)
		end
		local right = cross.Unit
		local up, back = bc:Cross(right).Unit, bc.Unit
		local high = math.max(0.05, math.abs(ab:Dot(up)))
		return V(0.2, high, math.max(0.05, math.abs(ab:Dot(back)))), CFrame.fromMatrix((a + b) / 2, right, up, back), V(0.2, high, math.max(0.05, math.abs(ac:Dot(back)))), CFrame.fromMatrix((a + c) / 2, -right, up, -back)
	end
	-- the whole of it, for how wide it stands now: its two edges, the nothing between them, the thin cracks
	local function shape()
		local k = S.open
		local reach = 0.2 + 0.8 * math.min(1, k)
		local top, low = S.top, S.low
		for i, q in S.nodes do
			local o = if S.cut and math.abs(i - S.cut) <= 1 then S.cutBy else Vector3.zero
			local y = q.c * (0.45 + 0.55 * math.min(1.2, k))
			top[i], low[i] = V(q.x * reach, y + q.u * k, q.z) + o, V(q.x * reach, y - q.v * k, q.z) + o
		end
		for i = 1, #S.nodes - 1 do
			for j, t in { { top[i], top[i + 1], low[i] }, { top[i + 1], low[i + 1], low[i] } } do
				local n = (i - 1) * 4 + (j - 1) * 2
				local s0, c0, s1, c1 = tri(t[1], t[2], t[3])
				S.hole[n + 1].Size, S.hole[n + 2].Size = s0, s1
				S.holeAt[n + 1], S.holeAt[n + 2] = c0, c1
			end
		end
		for _, l in S.lines do
			local e = if l.up then top else low
			-- (in front of the dark, and the glow behind it)
			local z = V(0, 0, l.z) + (l.shift or Vector3.zero)
			l.a.Position, l.b.Position = e[l.i] + z, e[l.i + 1] + z
			local w = l.w * math.min(1.25, 0.25 + k)
			-- (thin where it ends)
			l.beam.Width0 = if l.i == 1 then w * 0.15 else w
			l.beam.Width1 = if l.i == #S.nodes - 1 then w * 0.15 else w
		end
		for _, c in S.cracks do
			local e = (if c.up then top else low)[c.i]
			local at_ = e
			for j, l in c.lines do
				local to = e + c.pts[j] * math.min(1.2, k) * (if S.words and not c.up then 0.4 else 1)
				l.Attachment0.Position, l.Attachment1.Position = at_ + V(0, 0, 2), to + V(0, 0, 2)
				l.Width0, l.Width1 = c.w * (1 - (j - 1) / #c.lines) * math.min(1, k * 1.4), c.w * (1 - j / #c.lines) * math.min(1, k * 1.4)
				at_ = to
			end
		end
		S.moved = true
	end
	-- how far under its middle its lowest point is when it stands k open (the letters start under that)
	local function deep(k: number): number
		local least = 0
		local low = {}
		for i, q in S.nodes do
			low[i] = q.c * (0.45 + 0.55 * math.min(1.2, k)) - q.v * k
			least = math.min(least, low[i])
		end
		for _, c in S.cracks do
			if not c.up then
				for _, p in c.pts do
					least = math.min(least, low[c.i] + p.Y * math.min(1.2, k) * 0.4)
				end
			end
		end
		return -least
	end
	-- the dark goes where the rest of it goes (many pieces, moved at once)
	local function carry()
		local at_ = S.hold.CFrame
		if not S.moved and S.wasAt and (S.wasAt.Position - at_.Position).Magnitude < 0.05 then
			return
		end
		S.moved, S.wasAt = false, at_
		local cfs = S.holeCf
		for i, c in S.holeAt do
			cfs[i] = at_ * c
		end
		if not pcall(workspace.BulkMoveTo, workspace, S.hole, cfs, Enum.BulkMoveMode.FireCFrameChanged) then
			for i, p in S.hole do
				p.CFrame = cfs[i]
			end
		end
	end
	local function build(d: any)
		local lord = d.lordRow
		local low = kit.low()
		S = { id = d.id, lord = lord, at = env.v3(d.at), floor = d.floor or d.at[2], lines = {}, shards = {}, open = 0, want = 0, glitchAt = 0, dir = nil, born = env.now() }
		S.dir = away()
		S.signUp = 110
		S.hold, S.box, S.sign = kit.hold(S.at, "Crack"), kit.hold(S.at, "Fall"), kit.hold(S.at, "Letters")
		S.box.Size = V(Sky.LONG * 0.7, 8, 26)
		local n = if low then 7 else 13
		S.nodes, S.top, S.low, S.hole, S.holeAt, S.holeCf, S.cracks = {}, {}, {}, {}, {}, {}, {}
		for i = 1, n + 1 do
			local f = (i - 1) / n
			-- (widest a little off its middle, where the Monarch will come out)
			local wide = Sky.WIDE * math.sin(math.pi * math.clamp(f, 0, 1) ^ 0.9) ^ 0.8 * (1 + 0.5 * math.exp(-((f - 0.46) / 0.13) ^ 2))
			-- its two edges are torn differently, and never evenly: long teeth, short ones
			local r = kit.noise(i, d.id)
			S.nodes[i] = {
				x = (f - 0.5) * Sky.LONG + (if i > 1 and i <= n then (kit.noise(i, 2) - 0.5) * 26 else 0),
				c = 15 * math.sin(f * 7.4 + 1) + (if i % 2 == 0 then 1 else -1) * 9 * r, z = 0,
				u = wide * (0.28 + 1.05 * kit.noise(i, 9) ^ 1.6), v = wide * (0.28 + 1.05 * kit.noise(i, 12) ^ 1.6),
			}
		end
		local void = Color3.fromRGB(7, 5, 13):Lerp(lord.deep, 0.16) -- art: the nothing behind the sky
		for i = 1, n * 4 do
			S.hole[i] = kit.piece({ name = "Hole", size = V(0.2, 0.2, 0.2), cf = S.hold.CFrame, color = void, material = Enum.Material.Neon })
			S.holeAt[i] = CFrame.identity
		end
		local function edges(name: string, w: number, z: number, o: any)
			for i = 1, n do
				for _, up in { true, false } do
					local beam = kit.beam(S.hold, Vector3.zero, Vector3.zero, { name = name, color = o.color, alpha = o.alpha, tex = o.tex, bright = o.bright, w = 0 })
					table.insert(S.lines, { beam = beam, a = beam.Attachment0, b = beam.Attachment1, i = i, up = up, w = w, z = z, name = name })
				end
			end
		end
		-- (its own Z looks away from you: what is behind the dark has more of it)
		edges("Glow", 44, 7, { color = lord.color, alpha = 0.5, tex = TEX.glow, bright = 1.6 })
		edges("Edge", 6.5, 2, { color = lord.color, alpha = 0.1, bright = 2.2 })
		edges("Rim", 2.6, -2, { color = lord.glow, alpha = 0, bright = 3.4 })
		-- thin cracks run out of it, as in glass
		for i = 1, if low then 4 else 9 do
			local node = 2 + (i * 5) % (n - 1)
			local up = i % 2 == 0
			local pts, at_ = {}, Vector3.zero
			local lean = (kit.noise(i, 31) - 0.5) * 2.2
			for j = 1, 4 do
				at_ += V(lean * 9 + (kit.noise(i, 32 + j) - 0.5) * 26, (if up then 1 else -1) * (9 + 13 * kit.noise(i, 40 + j)), 0)
				pts[j] = at_
			end
			local lines = {}
			for j = 1, 4 do
				lines[j] = kit.beam(S.hold, Vector3.zero, Vector3.zero, { name = "Crack", color = if j < 3 then lord.glow else lord.color, alpha = 0.05 + 0.1 * j, bright = 3, w = 0 })
			end
			table.insert(S.cracks, { i = node, up = up, pts = pts, lines = lines, w = 2.4 + 1.6 * kit.noise(i, 50) })
		end
		local mineS = S
		local own = kit.id("sky", "crack", function()
			-- (it doesn't come: the game's own dark is there again)
			if S == mineS and mineS.own then
				mineS.own:Destroy()
				mineS.own = nil
				for _, p in mineS.hole do
					p.Transparency = 0
				end
			end
		end)
		if own then
			-- (your own picture of it, across the whole gash)
			S.own = kit.beam(S.hold, V(-Sky.LONG / 2, 0, 0), V(Sky.LONG / 2, 0, 0), { name = "Own", color = WHITE, tex = own, w = 170, z = 8, glow = 0.6 })
			for _, p in S.hole do
				p.Transparency = 1
			end
		end
		-- slices of the sky that show for an instant
		S.slices = {}
		local flicker = kit.id("sky", "glitch", function()
			for _, b in mineS.slices do
				b.Texture = ""
			end
		end)
		for i = 1, if low then 3 else 7 do
			S.slices[i] = kit.beam(S.hold, Vector3.zero, Vector3.zero, { name = "Slice", color = if i % 2 == 0 then lord.color else WHITE, alpha = 0.25, w = 2, tex = flicker })
			S.slices[i].Enabled = false
		end
		-- pieces of it that hang in the air round it
		for i = 1, if low then 3 else 11 do
			local at = V(S.nodes[(i * 5) % n + 1].x + (kit.noise(i, 21) - 0.5) * 60, (if i % 2 == 0 then 1 else -1) * (40 + 34 * kit.noise(i, 22)), -14 - 20 * kit.noise(i, 23))
			local size = V(2 + 5 * kit.noise(i, 24), 9 + 17 * kit.noise(i, 25), 1.2)
			local p = kit.piece({ name = "SkyShard", size = size, cf = S.hold.CFrame, color = lord.deep:Lerp(lord.color, 0.25 + 0.4 * kit.noise(i, 26)), material = Enum.Material.Glass, alpha = 0.12, corner = i % 3 == 0 })
			table.insert(S.shards, { part = p, at = at, turn = 6 * kit.noise(i, 27), speed = 0.1 + 0.3 * kit.noise(i, 28) })
		end
		-- light and dark drifting out of it
		S.motes = kit.emit(S.box, { name = "Motes", tex = TEX.star, color = lord.glow, color1 = lord.color, size = { { 0, 0 }, { 0.2, 3.4 }, { 1, 0 } }, alpha = { { 0, 0.1 }, { 1, 0.5 } }, life = { 5, 9 }, speed = { 4, 14 }, dir = Enum.NormalId.Bottom, spread = 24, rate = 14, accel = V(0, -2.5, 0), bright = 2 })
		if not low then
			S.cloud = kit.emit(S.box, { name = "Cloud", tex = TEX.smoke, color = lord.deep:Lerp(lord.color, 0.35), color1 = lord.deep, size = { { 0, 34 }, { 1, 84 } }, alpha = { { 0, 1 }, { 0.25, 0.72 }, { 1, 1 } }, life = { 7, 11 }, speed = { 2, 7 }, spread = 180, rate = 3.2, glow = 0.35, spin = 12, z = -20 })
		end
		-- the shaft of light from it to the place: so anybody anywhere sees where to go
		S.shaft = kit.beam(S.hold, Vector3.zero, Vector3.zero, { name = "Shaft", color = lord.color, alpha = { { 0, 0.55 }, { 0.7, 0.8 }, { 1, 1 } }, tex = TEX.glow, w0 = 46, w1 = 84, bright = 1.5 })
		S.line = kit.beam(S.hold, Vector3.zero, Vector3.zero, { name = "Line", color = lord.glow, alpha = { { 0, 0.2 }, { 1, 0.75 } }, w0 = 2.4, w1 = 5, bright = 2.4 })
		it.letters()
		place()
		shape()
		carry()
	end

	-- ════════════════════════════ THE LETTERS ════════════════════════════
	-- a sign of 1200 by 330 on a pane that isn't there. Each line is drawn as slices one over the other, so
	-- a glitch can push them apart; under them its colour, twice, a little off
	local CW, CH = 1200, 330
	local function text(parent: any, props: any): any
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.BorderSizePixel = 0
		l.TextXAlignment, l.TextYAlignment = Enum.TextXAlignment.Center, Enum.TextYAlignment.Center
		for k, v in props do
			(l :: any)[k] = v
		end
		l.Parent = parent
		return l
	end
	function it.letters()
		local theme = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Theme")) :: any
		local g = Instance.new("SurfaceGui")
		g.Name = "MonarchLetters"
		g.Face = Enum.NormalId.Front
		g.LightInfluence = 0
		-- (no roof, no beam and no smoke stands in front of them: words that are cut in half say nothing)
		g.AlwaysOnTop = true
		g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		g.CanvasSize = Vector2.new(CW, CH)
		g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		pcall(function()
			g.Brightness = 2.4
			g.MaxDistance = 6000
		end)
		g.Parent = S.sign
		local lord = S.lord
		S.gui, S.rows = g, {}
		local mineS = S
		local own = kit.id("sky", "letters", function()
			if S == mineS and mineS.pic then
				mineS.pic:Destroy()
				mineS.pic = nil
				mineS.rows.Main.box.Visible, mineS.rows.Who.box.Visible = true, true
			end
		end)
		if own then
			local pic = Instance.new("ImageLabel")
			pic.Image, pic.BackgroundTransparency = own, 1
			pic.Size = UDim2.fromScale(1, 0.72)
			pic.ScaleType = Enum.ScaleType.Fit
			pic.Parent = g
			S.pic = pic
		end
		local function row(name: string, y: number, h: number, face: any, size: number, color: Color3)
			local box = Instance.new("Frame")
			box.Name, box.BackgroundTransparency = name, 1
			box.Position, box.Size = UDim2.fromOffset(0, y), UDim2.fromOffset(CW, h)
			box.Parent = g
			local r: any = { box = box, slices = {}, ghosts = {}, text = "", shown = "", h = h, wipe = nil }
			for i, c in { lord.color, lord.deep:Lerp(BLACK, 0.3) } do
				r.ghosts[i] = text(box, { Name = "Ghost" .. i, Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(if i == 1 then 5 else -3, if i == 1 then 4 else 8), FontFace = face, TextSize = size, TextColor3 = c, TextTransparency = if i == 1 then 0.25 else 0.1, ZIndex = 3 - i, Text = "" })
			end
			local n = if kit.low() then 1 else 4
			for i = 1, n do
				local clip = Instance.new("Frame")
				clip.Name, clip.BackgroundTransparency, clip.ClipsDescendants = "Slice" .. i, 1, true
				clip.Position, clip.Size = UDim2.new(0, 0, (i - 1) / n, 0), UDim2.new(1, 0, 1 / n, 1)
				clip.ZIndex = 4
				clip.Parent = box
				local l = text(clip, { Name = "Text", Size = UDim2.new(1, 0, n, 0), Position = UDim2.fromScale(0, -(i - 1)), FontFace = face, TextSize = size, TextColor3 = color, ZIndex = 4, Text = "" })
				r.slices[i] = { clip = clip, label = l }
			end
			S.rows[name] = r
			return r
		end
		row("Who", 0, 56, theme.fonts.displayMed, 48, lord.glow)
		row("Main", 50, 150, theme.fonts.display, 120, WHITE)
		row("Time", 196, 130, theme.fonts.display, 120, lord.glow)
		if own then
			S.rows.Main.box.Visible, S.rows.Who.box.Visible = false, false
		end
	end
	local function paint(r: any)
		for _, s in r.slices do
			s.label.Text = r.shown
		end
		for _, g in r.ghosts do
			g.Text = r.shown
		end
	end
	-- new words come in as noise and settle, letter by letter
	local function say(name: string, words: string, at_once: boolean?)
		local r = S and S.rows and S.rows[name]
		if not r or r.text == words then
			return
		end
		r.text = words
		if at_once or words == "" then
			r.wipe, r.shown = nil, words
			paint(r)
		else
			r.wipe = 0
		end
	end
	local function settle(dt: number)
		for i, r in S.rows do
			if r.wipe then
				r.wipe += dt * 26
				local n = #r.text
				local done = math.floor(r.wipe)
				if done >= n + 5 then
					r.wipe, r.shown = nil, r.text
				else
					local out = {}
					for k = 1, n do
						local c = string.sub(r.text, k, k)
						if k <= done - 4 or c == " " then
							out[k] = c
						elseif k <= done then
							out[k] = NOISE[math.random(1, #NOISE)]
						else
							out[k] = ""
						end
					end
					r.shown = table.concat(out)
				end
				paint(r)
			end
		end
	end
	-- under the crack, half a screen wide on a computer, nearly all of it on a phone held upright, and never
	-- so large that they come down to the street. Measured once, and again only for a screen that was turned: they
	-- neither grow nor slide as you walk, as a blow widens the view, or as the crack opens
	local function fit()
		local cam = workspace.CurrentCamera
		local ratio = 16 / 9
		if cam then
			local v = cam.ViewportSize
			ratio = v.X / math.max(1, v.Y)
		end
		if S.ratio and math.abs(S.ratio - ratio) < 0.05 then
			return
		end
		S.ratio = ratio
		local half = math.tan(math.rad(70) / 2) * math.max(0.3, ratio)
		local far = Sky.NEAR
		-- (it stands 30 nearer than the crack: from your eye that is a little lower)
		local eye = 9
		local top = Sky.UP - deep(Sky.WIDEST * 1.05) - Sky.GAP
		top = eye + (top - eye) * far / (far + 30)
		local wide = far * half * 2 * (if ratio < 1 then 0.92 else Sky.PART)
		wide = math.clamp(math.min(wide, (top - Sky.LOW) * CW / CH), 100, 700)
		S.signUp = top - wide * CH / CW / 2
		S.sign.Size = V(wide, wide * CH / CW, 0.2)
	end
	-- where it all is, for the test that lays them over each other (tests/invasion_screen_check)
	function it.measure(_self: any): any
		if not S then
			return nil
		end
		local teeth = {}
		for _, edge in { S.top, S.low } do
			for _, p in edge do
				table.insert(teeth, S.hold.CFrame * p)
			end
		end
		for _, c in S.cracks do
			for _, l in c.lines do
				table.insert(teeth, S.hold.CFrame * l.Attachment1.Position)
			end
		end
		local words = {}
		for name, r in S.rows do
			if r.text ~= "" then
				words[name] = { r.box.Position.Y.Offset / CH, (r.box.Position.Y.Offset + r.h) / CH }
			end
		end
		return { sign = S.sign.CFrame, size = S.sign.Size, teeth = teeth, words = words, glitching = S.glitching == true }
	end

	-- ════════════════════════════ THE GATES ════════════════════════════
	-- a crooked line of light between two places, for an instant
	local function zap(a: Vector3, b: Vector3, color: Color3, wide: number, life: number)
		local hold = kit.hold(a, "Zap")
		local n, d = 5, b - a
		local last = Vector3.zero
		local side = d:Cross(V(0.3, 1, 0.2))
		side = if side.Magnitude > 1e-3 then side.Unit else V(1, 0, 0)
		local beams = {}
		for i = 1, n do
			local to = d * (i / n) + (if i < n then side * (math.random() - 0.5) * d.Magnitude * 0.16 + V(0, (math.random() - 0.5) * d.Magnitude * 0.09, 0) else Vector3.zero)
			beams[i] = kit.beam(hold, last, to, { name = "Zap", color = color, w0 = wide, w1 = wide * 0.7, bright = 4 })
			last = to
		end
		kit.run(function(age)
			for _, b2 in beams do
				b2.Transparency = NumberSequence.new(math.clamp(age / life, 0, 1))
			end
			if age >= life then
				hold:Destroy()
				return true
			end
			return nil
		end, "zap")
	end
	it.zap = zap
	local function look(lord: any): any
		return { rim = lord.glow, swirl = lord.color, inner = lord.glow, glow = lord.color }
	end
	local function openGates(d: any, slow: boolean)
		if #gates > 0 or not d.gates then
			return
		end
		local GateVfx = kit.mod("GateVfx")
		if not GateVfx then
			return
		end
		for i, t in d.gates do
			local at = env.v3(t)
			local down = V(S.at.X, S.floor + 10, S.at.Z)
			local g: any = { at = at, i = i }
			gates[i] = g
			kit.later(if slow then (i - 1) * 0.28 else 0, function()
				local gate = GateVfx.new(kit.root(), CFrame.lookAt(at, down), 17, { look = look(S.lord), rank = d.rank, thick = 1.7, quality = if #d.gates > 4 then "lite" else nil }) -- (a sky full of them: each a little plainer)
				g.gate = gate
				gate:open(if slow then 1.1 else 0.4)
				if slow then
					zap(S.mouth, at, S.lord.glow, 3.4, 0.4)
					kit.fx("flash", at, S.lord.glow, 6)
					kit.sound("gate", "gate.open", at, 1, 0.8 + 0.08 * i)
				end
			end)
		end
	end
	local function shutGates()
		for _, g in gates do
			if g.gate then
				pcall(g.gate.close, g.gate, 1.1)
			end
		end
		table.clear(gates)
	end

	-- ONE OF THEM COMES DOWN: its Gate flares, a streak with it, its shadow and a ring closing under it, dust
	function it.on_drop(_self: any, d: any)
		if not S then
			return
		end
		local from, to = env.v3(d.from), env.v3(d.at)
		local long = math.clamp(d.lands - env.now(), 0.1, 3)
		local lord, big = S.lord, d.big == true
		for _, g in gates do
			if g.gate and (g.at - from).Magnitude < 4 then
				pcall(g.gate.surge, g.gate, if big then 1.4 else 0.7)
			end
		end
		local hold = kit.hold(from, "Drop")
		local wide = if big then 7 else 2.6
		kit.beam(hold, Vector3.zero, V(0, 34, 0), { name = "Tail", color = lord.glow, color1 = lord.color, tex = TEX.glow, alpha = { { 0, 0.05 }, { 1, 1 } }, w0 = wide, w1 = wide * 0.4, bright = 2.4 })
		kit.beam(hold, Vector3.zero, V(0, 20, 0), { name = "Core", color = WHITE, alpha = { { 0, 0.2 }, { 1, 1 } }, w0 = wide * 0.24, w1 = 0, bright = 4 })
		if not kit.low() then
			kit.emit(hold, { tex = TEX.fire, color = lord.glow, color1 = lord.color, size = { { 0, wide * 0.7 }, { 1, 0 } }, alpha = { { 0, 0.2 }, { 1, 1 } }, life = { 0.3, 0.6 }, speed = { 0, 3 }, spread = 180, rate = if big then 60 else 26 })
		end
		-- where it will land
		local mark = kit.hold(to + V(0, 0.25, 0), "Mark")
		local r = if big then 13 else 5
		local ring = kit.ring(mark, { color = lord.color, w = if big then 1.1 else 0.5, bright = 2.6, n = 8 })
		kit.beam(mark, V(-r, 0, 0), V(r, 0, 0), { name = "Shade", color = BLACK, glow = 0, face = false, tex = TEX.glow, w = r * 2, alpha = 0.55 })
		kit.run(function(age)
			local k = math.clamp(age / long, 0, 1)
			hold.CFrame = F(from:Lerp(to, k * k))
			local rr = r * (2.1 - 1.1 * k)
			ring.set(rr, 0.35 * (1 - k))
			if k >= 1 then
				hold:Destroy()
				mark:Destroy()
				it.landing(to, big)
				return true
			end
			return nil
		end, "drop")
	end
	function it.landing(at: Vector3, big: boolean)
		local lord = S and S.lord
		if not lord then
			return
		end
		kit.fx("shockRing", at + V(0, 0.4, 0), lord.color, if big then 26 else 10, { dur = 0.45, width = if big then 1.6 else 0.7 })
		kit.fx("dust", at, if big then 3.4 else 1.5, if big then 12 else 5)
		if big then
			kit.fx("debris", at + V(0, 1, 0), 9, Color3.fromRGB(96, 98, 104), 15, 1.6) -- art: broken street
			kit.fx("shakeAt", at, 0.5, 170)
			kit.fx("decal", at + V(0, 0.1, 0), "earth", 9, 9)
			kit.fx("light", at + V(0, 4, 0), lord.color, 6, 14, 34, 0.4)
			kit.sound("drop", "boss.crash", at, 0.9, 1)
		else
			kit.fx("shakeAt", at, 0.14, 60)
			kit.sound(nil, "air.pound", at, 0.5, 1.1)
		end
	end

	-- ════════════════════════════ WHAT IS ON ════════════════════════════
	function it.state(_self: any, d: any, was: any, late: any)
		if not S or S.id ~= d.id then
			it:clear()
			build(d)
			if not late then
				kit.sound("warning", "thunder", nil, 0.9, 0.75)
				kit.sound(nil, "glassbreak.wav", nil, 0.5, 0.5)
				kit.fx("shake", 0.45)
			end
			S.hum = kit.hum("tear", "gate.redDrone", nil, 0.28, 0.6)
			S.open = if late then OPEN[d.name] or 0.8 else 0
		end
		S.name, S.ends = d.name, d.ends
		S.want = OPEN[d.name] or 0.8
		S.words = d.name == "warning" or d.name == "waves" or d.name == "hush" or d.name == "ending"
		S.redraw = true
		local L = string.upper(S.lord.name .. ", " .. S.lord.title)
		if d.name == "warning" then
			say("Who", L)
			say("Main", "MONARCH INVASION")
			S.count = true
		elseif d.name == "waves" then
			S.count = false
			openGates(d, not late)
			say("Who", L)
			say("Main", string.format("WAVE %d", d.wave or 1))
			say("Time", string.format("%d LEFT", d.left or 0))
		else
			S.count = false
			shutGates()
			say("Who", "")
			say("Time", "")
			if d.name == "hush" then
				say("Main", "LOOK UP")
			elseif d.name == "ending" then
				-- (not over its fall: when its light has gone up, and the sky is empty)
				local s = S
				say("Main", "")
				kit.later(if late then 0 elseif d.outcome == "won" then 4.2 else 1.5, function()
					if S == s then
						say("Main", if d.outcome == "won" then "MONARCH DEFEATED" else "IT WILL BE BACK")
					end
				end)
				S.want = 0
				S.shutting = true
			else
				say("Main", "")
			end
		end
		_ = was
	end
	function it.on_left(_self: any, left: number, d: any)
		if S and S.name == "waves" then
			say("Main", string.format("WAVE %d", d.wave or 1))
			say("Time", string.format("%d LEFT", left), true)
			S.kick = 1
		end
	end

	function it.mouth(_self: any): Vector3
		return if S and S.mouth then S.mouth else V(0, Sky.UP, 0)
	end
	function it.tearOpen(_self: any, k: number)
		if S then
			S.want = k
		end
	end

	-- a glitch: a few frames in which nothing of it is where it was
	local function glitch(on: boolean)
		S.glitching = on
		if on then
			S.cut = math.random(2, #S.nodes - 1)
			S.cutBy = V((math.random() - 0.5) * 24, (math.random() - 0.5) * 20, 0)
			for _, l in S.lines do
				l.shift = if l.name == "Edge" then V((math.random() - 0.5) * 9, (math.random() - 0.5) * 7, 0) else nil
				if l.name == "Rim" then
					l.beam.Color = ColorSequence.new(if math.random() < 0.4 then S.lord.color else WHITE)
				end
			end
			for _, s in S.slices do
				local x, y, long = (math.random() - 0.5) * Sky.LONG * 0.9, (math.random() - 0.5) * 120, 24 + math.random() * 120
				s.Attachment0.Position, s.Attachment1.Position = V(x - long / 2, y, -5), V(x + long / 2, y, -5)
				local w = 0.8 + math.random() * 6
				s.Width0, s.Width1 = w, w
				s.Enabled = math.random() < 0.7
			end
			for _, r in S.rows do
				for _, s in r.slices do
					s.label.Position = UDim2.new(0, math.random(-20, 20), s.label.Position.Y.Scale, 0)
				end
				for i, g in r.ghosts do
					g.Position = UDim2.fromOffset(math.random(-14, 14), if i == 1 then math.random(-8, 8) else 8)
				end
			end
		else
			S.cut = nil
			for _, l in S.lines do
				l.shift = nil
				if l.name == "Rim" then
					l.beam.Color = ColorSequence.new(S.lord.glow)
				end
			end
			for _, s in S.slices do
				s.Enabled = false
			end
			for _, r in S.rows do
				for _, s in r.slices do
					s.label.Position = UDim2.new(0, 0, s.label.Position.Y.Scale, 0)
				end
				r.ghosts[1].Position, r.ghosts[2].Position = UDim2.fromOffset(5, 4), UDim2.fromOffset(-3, 8)
			end
		end
		S.redraw = true
	end
	it.glitch = function(_self: any, seconds: number)
		if S then
			glitch(true)
			S.glitchEnds = os.clock() + seconds
		end
	end

	function it.step(_self: any, dt: number)
		if not S then
			return
		end
		local now = os.clock()
		-- it stays where it opened. Behind your back, and only there, it goes over to the side you'd see it on
		-- (never while its Monarch is about to fall out of it)
		if S.name ~= "hush" and S.name ~= "arrival" and S.name ~= "scene" and now >= (S.lookAt or 0) then
			S.lookAt = now + 0.4
			local want = away()
			local over = want:Dot(S.dir) < 0.5 and behindYou(S.dir) and behindYou(want)
			S.unseen = if over then (S.unseen or 0) + 1 else 0
			if S.unseen >= 3 then
				S.dir, S.unseen, S.moved = want, 0, true
			end
		end
		if now >= (S.fitAt or 0) then
			fit()
			S.fitAt = now + 0.5
		end
		-- glitches (before it is drawn: when one ends, the crack and the letters are back in the same frame)
		if S.glitching and now >= (S.glitchEnds or 0) then
			glitch(false)
			local f = FLICKER[S.name] or FLICKER.waves
			S.glitchAt = now + f[1] + math.random() * (f[2] - f[1])
		elseif not S.glitching and now >= S.glitchAt then
			glitch(true)
			S.glitchEnds = now + 0.06 + math.random() * 0.12
			if S.name == "warning" and math.random() < 0.35 then
				local a = S.at + V((math.random() - 0.5) * 150, S.floor - S.at.Y + env.cfg.gateHeight, (math.random() - 0.5) * 150)
				zap(S.mouth, a, S.lord.glow, 2.6, 0.3)
				kit.sound(nil, "volt.crack", nil, 0.28, 0.7)
			end
		end
		-- how wide it stands: it breathes, and never moves evenly
		local before = S.open
		S.open += (S.want - S.open) * math.min(1, dt * (if S.shutting then 1.1 elseif S.want > S.open then 1.6 else 0.9))
		local breathe = S.open * (1 + math.sin(now * 1.7) * 0.03)
		if S.redraw or math.abs(S.open - before) > 1e-4 or now >= (S.shapeAt or 0) then
			S.shapeAt = now + (if kit.low() then 0.12 else 0.05)
			S.redraw = false
			local keep = S.open
			S.open = breathe
			shape()
			S.open = keep
		end
		place()
		carry()
		for _, s in S.shards do
			s.part.CFrame = S.hold.CFrame * F(s.at + V(0, math.sin(now * s.speed * 3 + s.turn) * 4, 0)) * A(now * s.speed, s.turn + now * s.speed * 0.6, s.turn)
			s.part.Transparency = 1 - math.min(0.88, S.open * 1.6)
		end
		-- the shaft: from the crack to the street
		local on = S.name == "warning" or S.name == "hush"
		S.shaftK = (S.shaftK or 0) + ((if on then 1 else 0) - (S.shaftK or 0)) * math.min(1, dt * 2)
		local k = S.shaftK * (0.85 + 0.15 * math.sin(now * 5))
		S.shaft.Enabled, S.line.Enabled = k > 0.02, k > 0.02
		if k > 0.02 then
			local foot = S.hold.CFrame:PointToObjectSpace(V(S.at.X, S.floor, S.at.Z))
			for _, b in { S.shaft, S.line } do
				b.Attachment1.Position = foot
			end
			S.shaft.Width0, S.shaft.Width1 = 46 * k, 84 * k
			S.line.Width0, S.line.Width1 = 2.4 * k, 5 * k
			-- (the bright line comes out from under the letters: it never cuts through them)
			local top, sign = S.hold.CFrame.Position.Y, S.sign
			local under = math.clamp((top - (sign.CFrame.Position.Y - sign.Size.Y / 2)) / math.max(1, top - S.floor), 0.02, 0.8)
			if math.abs(under - (S.under or -1)) > 0.02 then
				S.under = under
				S.line.Transparency = kit.fade({ { 0, 1 }, { under, 1 }, { under + 0.12, 0.25 }, { 1, 0.7 } })
			end
		end
		if S.motes then
			S.motes.Enabled = S.open > 0.2
			if S.cloud then
				S.cloud.Enabled = S.open > 0.2
			end
		end
		-- the letters
		settle(dt)
		if S.count then
			say("Time", clock(S.ends - env.now()), true)
		end
		if S.kick then
			S.kick = math.max(0, S.kick - dt * 3)
			local r = S.rows.Time
			r.box.Position = UDim2.fromOffset(0, 196 - 14 * S.kick)
			if S.kick <= 0 then
				S.kick = nil
			end
		end
	end

	function it.clear(_self: any)
		for _, g in gates do
			if g.gate then
				pcall(function()
					g.gate:destroy()
				end)
			end
		end
		table.clear(gates)
		if S then
			if S.hum then
				S.hum(0.6)
			end
			for _, h in { S.hold, S.box, S.sign } do
				h:Destroy()
			end
			for _, s in S.shards do
				s.part:Destroy()
			end
			for _, p in S.hole do
				p:Destroy()
			end
		end
		S = nil
	end
	return it
end

return Sky
