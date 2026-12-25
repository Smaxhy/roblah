--[[
	THE TITLE'S PICTURE (BitLeveling): what stands behind the title and main menu (UI/TitleMenu) from
	its very first frame: the dusk over the city, the river, one great Gate with light in it, and your
	own Hunter on a ledge before it. Drawn from frames, with nothing to download and nothing to wait
	for. The live place (client/TitleStage) comes up over it when it stands; if it never does, this is
	the picture, whole.

		local art = TitleArt.build(parent, { size = Vector2, tall?, color?, spot?, gate? })
		    size: the screen in this layout's pixels; color: the light on your Hunter (their rank's);
		    gate: a Monarch's own colour, for the Gate behind them;
		    spot: { x, middle y, how tall }, where they stand (else TitleArt.SPOT)
		art.setWho(appearance?)     your Hunter as they are ({ r6, rank, class, gear, age }); nil: a
		                            dark figure, the one you could be
		art.fade(seconds, after?)   the whole picture goes, a piece at a time together
		art.destroy()
		TitleArt.SPOT(tall)         where the Hunter stands: x, middle y, how tall (shares of the screen;
		                            client/TitleStage puts the live one in the same place)

	What moves: the Gate's rings turn, sparks go up, the haze drifts, your Hunter stands at ease
	(UI/FigurePose: breath, weight, weapon in hand). All of it is one step on RenderStepped, thirty
	times a second; none with Reduce motion on.
]]

local RunService = game:GetService("RunService")

local Theme = require(script.Parent:WaitForChild("Theme"))

local TitleArt = {}

-- (the picture's own light: a dusk, and the Gate's blue. Nothing else in the game reads these)
local rgb = Color3.fromRGB
local P = {
	top = rgb(12, 15, 36), high = rgb(30, 35, 78), low = rgb(78, 74, 128), glow = rgb(150, 116, 142), -- art: the sky at dusk
	far = rgb(58, 60, 112), mid = rgb(36, 40, 82), near = rgb(17, 20, 42), -- art: the city, far to near
	water = rgb(24, 28, 62), window = rgb(255, 214, 150), star = rgb(214, 224, 255), -- art: the river and its lights
	deep = rgb(16, 30, 82), arm = rgb(64, 124, 236), pale = rgb(196, 226, 255), rim = rgb(132, 190, 255), -- art: the Gate
	shape = rgb(9, 11, 24), -- art: the one you could be
	ledge = rgb(11, 13, 24), ledgeTop = rgb(24, 28, 48), -- art: what your Hunter stands on
}

-- where the Hunter stands: across, the middle of the body down, and how much of the height it takes
function TitleArt.SPOT(tall: boolean?): (number, number, number)
	if tall then
		return 0.5, 0.335, 0.32
	end
	return 0.69, 0.55, 0.6
end

local function make(cls: string, props: any, parent: Instance?): any
	local i = Instance.new(cls)
	for k, v in props do
		(i :: any)[k] = v
	end
	i.Parent = parent
	return i
end
local function box(name: string, color: Color3, size: UDim2, pos: UDim2, z: number, parent: Instance, alpha: number?): any
	return make("Frame", { Name = name, BackgroundColor3 = color, BackgroundTransparency = alpha or 0, BorderSizePixel = 0, Size = size, Position = pos, ZIndex = z }, parent)
end
local function round(p: Instance)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, p)
end
local function seq(...: any): NumberSequence
	local keys = {}
	for _, k in { ... } do
		table.insert(keys, NumberSequenceKeypoint.new(k[1], k[2]))
	end
	return NumberSequence.new(keys)
end

function TitleArt.build(parent: Instance, o: any): any
	local E: Vector2 = o.size
	local tall = o.tall == true
	local W, H = E.X, E.Y
	local art: any = {}
	local P = P
	if o.gate then
		-- (a Monarch stands before a Gate of their own)
		local g: Color3 = o.gate
		local white = Color3.new(1, 1, 1)
		P = setmetatable({ deep = g:Lerp(P.near, 0.74), arm = g, pale = g:Lerp(white, 0.72), rim = g:Lerp(white, 0.3) }, { __index = P }) :: any
	end
	local frame = make("Frame", { Name = "Art", BackgroundColor3 = P.high, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 1 }, parent)
	frame:SetAttribute("Drawn", true) -- (a picture made of plain shapes: tests count its pieces, not its words)
	art.frame = frame
	local calm = false
	pcall(function()
		calm = (require(script.Parent:FindFirstChild("Motion")) :: any).reduced() == true
	end)
	local px = math.floor
	local sx, sy, fill = TitleArt.SPOT(tall)
	if o.spot then
		sx, sy, fill = o.spot[1], o.spot[2], o.spot[3]
	end
	local ground = px(H * (sy + fill / 2)) -- (the ledge your Hunter stands on)
	local horizon = px(H * (if tall then 0.42 else 0.64))
	local gx, gy = px(W * sx), px(H * (if tall then sy + 0.005 else 0.45))
	-- (the Gate's radius; on a phone it ends under the name)
	local gr = px(if tall then math.min(W * 0.44, H * (fill / 2 + 0.03)) else H * 0.36)

	-- ── the sky ──
	local sky = box("Sky", Color3.new(1, 1, 1), UDim2.new(1, 0, 0, horizon), UDim2.new(), 1, frame)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, P.top), ColorSequenceKeypoint.new(0.5, P.high), ColorSequenceKeypoint.new(0.84, P.low), ColorSequenceKeypoint.new(1, P.glow) }) }, sky)
	local rng = Random.new(29)
	for _ = 1, 26 do
		local s = rng:NextInteger(1, 2)
		box("Star", P.star, UDim2.fromOffset(s, s), UDim2.fromOffset(rng:NextInteger(0, px(W)), rng:NextInteger(0, px(horizon * 0.62))), 1, frame, rng:NextNumber(0.35, 0.8))
	end

	-- ── the Gate's light on the air, behind the city (soft: many thin rings of it) ──
	for i = 7, 1, -1 do
		local r = px(gr * (1.04 + i * 0.13))
		round(box("Air", P.arm, UDim2.fromOffset(r * 2, r * 2), UDim2.fromOffset(gx - r, gy - r), 2, frame, 0.945))
	end

	-- ── the city, three rows of it, far to near ──
	local lit = 0
	local function row(color: Color3, lo: number, hi: number, wLo: number, wHi: number, z: number, windows: number)
		local x = -px(W * 0.01)
		while x < W do
			local w = rng:NextInteger(px(H * wLo), px(H * wHi))
			local h = px(H * rng:NextNumber(lo, hi))
			-- (a clear view of the Gate: the blocks before it are low)
			if math.abs(x + w / 2 - gx) < gr * 0.95 then
				h = px(h * 0.52)
			end
			local b = box("Block", color, UDim2.fromOffset(w, h + 2), UDim2.fromOffset(x, horizon - h), z, frame)
			-- (a smaller box on the roof, a mast on the tall ones: not one row of teeth)
			if rng:NextNumber() < 0.55 and h > H * lo * 0.7 then
				local cw, ch = px(w * rng:NextNumber(0.3, 0.6)), px(H * rng:NextNumber(0.012, 0.035))
				local cx = px((w - cw) * rng:NextNumber())
				box("Crown", color, UDim2.fromOffset(cw, ch), UDim2.fromOffset(cx, -ch), z, b)
				if h > H * (lo + hi) / 2 and rng:NextNumber() < 0.6 then
					box("Mast", color, UDim2.fromOffset(2, ch * 2), UDim2.fromOffset(cx + px(cw / 2), -ch * 3), z, b)
				end
			end
			if windows > 0 and w > 16 and h > 24 then
				local cols, rows = math.max(1, px(w / 13)), math.max(1, px(h / 15))
				for _ = 1, windows do
					if lit < 78 then
						lit += 1
						box("Window", P.window, UDim2.fromOffset(4, 5), UDim2.fromOffset(5 + 13 * rng:NextInteger(0, cols - 1), 7 + 15 * rng:NextInteger(0, rows - 1)), z, b, rng:NextNumber(0.2, 0.6))
					end
				end
			end
			x += w + rng:NextInteger(0, px(H * 0.008))
		end
	end
	row(P.far, 0.1, 0.3, 0.05, 0.09, 3, 0)
	row(P.mid, 0.07, 0.2, 0.05, 0.1, 4, 2)
	-- (haze lying between the rows, and on the water)
	local function band(y: number, h: number, color: Color3, z: number, most: number)
		local b = box("Haze", color, UDim2.new(1, 0, 0, px(h)), UDim2.fromOffset(0, px(y)), z, frame)
		make("UIGradient", { Rotation = 90, Transparency = seq({ 0, 1 }, { 0.6, most }, { 1, 1 }) }, b)
	end
	band(horizon - H * 0.17, H * 0.22, P.glow, 4, 0.62)

	-- ── the river: the Gate's light and the city's, broken on it ──
	local river = box("River", Color3.new(1, 1, 1), UDim2.new(1, 0, 1, -horizon), UDim2.fromOffset(0, horizon), 5, frame)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(P.low:Lerp(P.water, 0.55), P.top) }, river)
	for i = 1, 16 do
		local w = px(gr * (1.5 - i * 0.055) * rng:NextNumber(0.5, 1))
		local b = box("Glint", if i % 4 == 0 then P.window else P.rim, UDim2.fromOffset(w, 2), UDim2.fromOffset(gx - px(w / 2) + rng:NextInteger(-px(gr * 0.3), px(gr * 0.3)), horizon + 5 + px(i * (H - horizon) * 0.034)), 5, frame, 0.55 + i * 0.022)
		make("UIGradient", { Transparency = seq({ 0, 1 }, { 0.5, 0 }, { 1, 1 }) }, b)
	end
	row(P.near, 0.025, 0.085, 0.06, 0.13, 6, 1)

	-- ── the Gate ──
	local gate = make("Frame", { Name = "Gate", BackgroundTransparency = 1, Size = UDim2.fromOffset(gr * 2, gr * 2), Position = UDim2.fromOffset(gx - gr, gy - gr), ZIndex = 7 }, frame)
	local function disc(share: number, color: Color3, alpha: number, z: number): any
		local d = make("Frame", { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(share, share), BackgroundColor3 = color, BackgroundTransparency = alpha, BorderSizePixel = 0, ZIndex = z }, gate)
		round(d)
		return d
	end
	disc(1, P.deep, 0.08, 1)
	-- (brighter and brighter to the middle: the light is behind it)
	local STEPS = 16
	for i = 1, STEPS do
		local k = i / STEPS
		disc(0.99 - k * 0.86, P.arm:Lerp(P.pale, k * k), 0.9 - 0.04 * k, 1)
	end
	local heart = disc(0.12, Color3.new(1, 1, 1), 0.25, 3)
	-- (rings of light, each lit on one side and turning: the pull to the middle)
	local rings = {}
	local RINGS = 9
	for i = 1, RINGS do
		local u = (i - 1) / (RINGS - 1)
		local s = 0.97 - u * 0.76
		local ring = make("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(s, s), BackgroundTransparency = 1, ZIndex = 2 }, gate)
		round(ring)
		local line = make("UIStroke", { Color = P.arm:Lerp(P.pale, 0.25 + u * 0.75), Thickness = math.max(1.5, gr * (0.03 - u * 0.018)), Transparency = 0.08 }, ring)
		local turn = make("UIGradient", { Rotation = 40 + i * 47, Transparency = seq({ 0, 0 }, { 0.34, 0.42 }, { 0.62, 1 }, { 1, 1 }) }, line)
		table.insert(rings, { g = turn, at = 40 + i * 47, speed = 16 + u * 46 })
	end
	local edge = disc(1, P.deep, 1, 3)
	make("UIStroke", { Color = P.rim, Thickness = math.max(2, gr * 0.014), Transparency = 0.12 }, edge)
	local halo = disc(1.045, P.deep, 1, 3)
	make("UIStroke", { Color = P.rim, Thickness = 1, Transparency = 0.6 }, halo)

	-- (the air is thick at its foot)
	band(horizon - H * 0.02, H * 0.16, P.low, 8, 0.6)

	-- ── the ledge: a roof's edge over the river, lit from behind ──
	local tint = o.color or P.rim
	local ledge = make("Frame", { Name = "Ledge", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 9 }, frame)
	local edges = {}
	local function block(x0: number, x1: number, y: number, z: number, bright: number)
		local b = box("Stone", Color3.new(1, 1, 1), UDim2.fromOffset(px(x1 - x0), px(H - y) + 2), UDim2.fromOffset(px(x0), px(y)), z, ledge)
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, P.ledgeTop), ColorSequenceKeypoint.new(0.16, P.ledge), ColorSequenceKeypoint.new(1, P.ledge) }) }, b)
		local top = box("Lit", P.rim:Lerp(tint, 0.5), UDim2.new(1, 0, 0, 2), UDim2.new(), z + 1, b, bright)
		local mid = math.clamp((gx - x0) / math.max(1, x1 - x0), 0.02, 0.98)
		make("UIGradient", { Transparency = seq({ 0, 0.85 }, { mid, 0 }, { 1, 0.8 }) }, top)
		table.insert(edges, top)
	end
	if tall then
		block(-2, W + 2, ground, 1, 0.15)
		block(-2, W * 0.16, ground - H * 0.018, 1, 0.5)
		block(W * 0.86, W + 2, ground - H * 0.026, 1, 0.5)
	else
		block(W * 0.42, W + 2, ground + H * 0.05, 1, 0.55)
		block(W * 0.5, W + 2, ground, 2, 0.12)
		block(W * 0.93, W + 2, ground - H * 0.035, 2, 0.45)
	end
	-- (the light your Hunter stands in, and their shadow before it)
	local poolW = px(H * fill * 0.72)
	local pool = box("Pool", tint, UDim2.fromOffset(poolW, math.max(5, px(H * 0.013))), UDim2.fromOffset(gx - px(poolW / 2), ground + 2), 10, frame, 0.45)
	make("UIGradient", { Transparency = seq({ 0, 1 }, { 0.5, 0 }, { 1, 1 }) }, pool)

	-- ── your Hunter ──
	local figH = H * fill
	local view = make("ViewportFrame", { Name = "Hunter", AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, Size = UDim2.fromOffset(px(figH * 1.5), px(figH * 1.34)), Position = UDim2.fromOffset(gx, px(ground - figH * 1.17)), ZIndex = 11, ImageTransparency = 1 }, frame)
	local cam = make("Camera", { FieldOfView = 24 }, view)
	view.CurrentCamera = cam
	local room = make("WorldModel", { Name = "Room" }, view)
	local posers: { any } = {} -- (UI/FigurePose: them, and for nobody the light round them)
	local shown = 1
	local asked = 0
	local function client(name: string): any
		local at = script.Parent:FindFirstChild(name) or (script.Parent :: any).Parent:FindFirstChild(name)
		return require(at :: any) :: any
	end

	-- NOBODY YET: one even dark shape, no face, and the Gate's light down its two edges. The shape is
	-- its pieces in one colour; behind it stand two pale copies of it, a hair to either side
	local function shape(model: any, color: Color3)
		-- (no kit laid over it, client/KitDresser; its clothes take the colour of their piece)
		model:SetAttribute("R6Look", nil)
		model:SetAttribute("WeaponBase", nil)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Color, d.Material = color, Enum.Material.SmoothPlastic
				if d:GetAttribute("GarbTint") then
					d:SetAttribute("GarbTint", nil)
				end
			elseif d:IsA("Decal") or d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Beam") or d:IsA("Trail") then
				d:Destroy()
			elseif d:IsA("SpecialMesh") then
				d.TextureId = ""
				d.VertexColor = Vector3.new(1, 1, 1)
			end
		end
	end
	local WIND = 34 -- (out of the Gate, across them: the scarf streams to one side)
	local function rimsOf(model: any, info: any, pose: any)
		local eye = cam.CFrame.Position
		local pixel = 2 * math.tan(math.rad(cam.FieldOfView / 2)) * art.far / math.max(1, view.Size.Y.Offset) -- (at the figure)
		local f = (art.far + 2.6) / art.far
		for _, side in { -1, 1 } do
			local c = model:Clone()
			shape(c, P.pale)
			-- (the same figure in the same place on the screen, a step further off)
			local by = eye * (1 - f) + (cam.CFrame.RightVector * side + cam.CFrame.UpVector * 0.4) * pixel * f * (if tall then 1.5 else 2)
			for _, p in c:GetDescendants() do
				if p:IsA("BasePart") then
					local cf = p.CFrame
					p.Size *= f
					p.CFrame = CFrame.new(cf.Position * f + by) * cf.Rotation
				elseif p:IsA("SpecialMesh") then
					p.Offset *= f
					if p.MeshType == Enum.MeshType.FileMesh then
						p.Scale *= f
					end
				end
			end
			table.insert(posers, client("FigurePose").new(c, { scale = info.scale * f, pose = pose, wind = WIND }))
			c.Parent = room
		end
	end
	local function stand(t: number)
		for _, p in posers do
			p.step(t)
		end
	end
	local function rest()
		for _, p in posers do
			p.stop()
		end
		posers = {}
	end

	function art.setWho(ap: any?)
		asked += 1
		local mine = asked
		task.spawn(function()
			local ok, why = pcall(function()
				local RigView = client("RigView")
				local dark = ap == nil
				if dark then
					-- (nobody yet: the shape of somebody who has come far)
					ap = { rank = 4, class = "fighter", gear = { weapon = "w_assoc_longsword_3" }, r6 = { hair = "k_messy", back = "long_scarf" } }
					pcall(function()
						local Looks = require((game:GetService("ReplicatedStorage") :: any).LifeSim.Hunter.Looks) :: any
						local base = Looks.applyPreset(Looks.DEFAULT, "fighter_c")
						base.hair, base.back = "k_messy", "long_scarf"
						ap.r6 = base
					end)
				end
				local model, info = RigView.model(ap, nil)
				if not model or mine ~= asked or not frame.Parent then
					return
				end
				rest()
				room:ClearAllChildren()
				art.info = info
				local tone = o.color or P.rim
				if dark then
					view.Ambient, view.LightColor = rgb(255, 255, 255), rgb(0, 0, 0) -- art: a flat shape, no light on it
				else
					view.Ambient = rgb(126, 130, 156):Lerp(tone, 0.1) -- art: the dusk on them
					view.LightColor = rgb(236, 226, 218):Lerp(tone, 0.16) -- art: the dusk on them
				end
				view.LightDirection = Vector3.new(-0.55, -0.6, 0.62)
				-- (the whole body, a little from below: they are somebody. The one who isn't yet looks
				-- into the Gate, away from you)
				local h = math.max(info.height, 4)
				local half = math.tan(math.rad(cam.FieldOfView / 2))
				local dist = h * 1.34 / (2 * half)
				art.far = dist
				local mid = Vector3.new(0, h * (1.17 - 0.67), 0)
				local a = math.rad(if dark then 136 elseif tall then -14 else 16)
				cam.CFrame = CFrame.lookAt(mid + Vector3.new(-math.sin(a) * dist, -h * 0.03, -math.cos(a) * dist), mid)
				local Pose = client("FigurePose")
				-- (the shape holds its blade out to the side, where it can be seen)
				local pose = Pose.calm(model:GetAttribute("WeaponFamily"), if dark then { ra = { 2, 24, 0 }, aim = { -48, 1, 78 } } else nil)
				if dark then
					rimsOf(model, info, pose)
					shape(model, P.shape)
				end
				table.insert(posers, Pose.new(model, { scale = info.scale, pose = pose, wind = if dark then WIND else 4 }))
				stand(0)
				model.Parent = room
				if not dark then
					-- (whole before it shows: never half dressed)
					pcall(function()
						client("FigureReady").wait(model, 5)
					end)
				end
				if mine ~= asked or not frame.Parent then
					return
				end
				art.dark = dark
				shown = 0
				if calm then
					view.ImageTransparency = 0
				end
			end)
			if not ok then
				art.broke = why -- (the picture stands without them)
			end
		end)
	end

	-- ── what moves ──
	local motes = {}
	for i = 1, 12 do
		local s = rng:NextInteger(2, 4)
		local m = box("Spark", P.pale, UDim2.fromOffset(s, s), UDim2.fromOffset(gx, gy), 8, frame, 1)
		table.insert(motes, { f = m, x = rng:NextNumber(-1, 1), at = rng:NextNumber(), speed = rng:NextNumber(0.03, 0.07), phase = i * 1.7 })
	end
	local puffs = {}
	for i = 1, 5 do
		local w, h = px(W * rng:NextNumber(0.3, 0.5)), px(H * rng:NextNumber(0.05, 0.09))
		local p = box("Puff", if i % 2 == 0 then P.low else P.glow, UDim2.fromOffset(w, h), UDim2.new(), 8, frame, 0.965)
		round(p)
		table.insert(puffs, { f = p, w = w, y = horizon - H * rng:NextNumber(-0.05, 0.12), at = rng:NextNumber(), speed = rng:NextNumber(0.004, 0.009) })
	end
	local function step(t: number)
		for _, r in rings do
			r.g.Rotation = (r.at + t * r.speed) % 360
		end
		local beat = math.sin(t * 1.1) * 0.5 + 0.5
		heart.Size = UDim2.fromScale(0.12 + beat * 0.018, 0.12 + beat * 0.018)
		for _, m in motes do
			local k = (m.at + t * m.speed) % 1
			m.f.Position = UDim2.fromOffset(px(gx + m.x * gr * (1 - k * 0.35) + math.sin(t * 0.7 + m.phase) * 7), px(ground - k * H * (if tall then 0.34 else 0.62)))
			m.f.BackgroundTransparency = 1 - 0.7 * math.sin(k * math.pi)
		end
		for _, p in puffs do
			p.f.Position = UDim2.fromOffset(px((p.at + t * p.speed) % 1 * (W + p.w) - p.w), px(p.y))
		end
		stand(t)
	end
	pcall(step, 0)
	local conn: RBXScriptConnection? = nil
	local gone, t, wait = false, 0, 0
	local fade: any = nil
	conn = RunService.RenderStepped:Connect(function(dt: number)
		if gone then
			return
		end
		t += dt
		wait += dt
		if fade then
			fade.k = math.min(1, fade.k + dt / fade.d)
			for _, x in fade.list do
				(x.o :: any)[x.p] = x.v + (1 - x.v) * fade.k
			end
			if fade.k >= 1 then
				local after = fade.after
				art.destroy()
				if after then
					after()
				end
				return
			end
		elseif shown < 1 then
			shown = math.min(1, shown + dt / 0.45)
			view.ImageTransparency = 1 - shown
		end
		if wait < 1 / 30 then
			return
		end
		wait = 0
		if not calm then
			pcall(step, t)
		end
	end)

	-- the picture goes, all of it together (its place has come up behind it)
	function art.fade(seconds: number, after: (() -> ())?)
		if gone or fade then
			return
		end
		local list = {}
		local function add(i: any, p: string)
			if i[p] < 1 then
				table.insert(list, { o = i, p = p, v = i[p] })
			end
		end
		add(frame, "BackgroundTransparency")
		for _, d in frame:GetDescendants() do
			if d:IsA("ViewportFrame") then
				add(d, "ImageTransparency")
			elseif d:IsA("GuiObject") then
				add(d, "BackgroundTransparency")
			elseif d:IsA("UIStroke") then
				add(d, "Transparency")
			end
		end
		asked += 1
		motes, puffs = {}, {}
		fade = { k = 0, d = math.max(0.05, seconds), list = list, after = after }
	end
	function art.destroy()
		if gone then
			return
		end
		gone = true
		asked += 1
		if conn then
			conn:Disconnect()
		end
		rest()
		frame:Destroy()
	end
	return art
end

return TitleArt
