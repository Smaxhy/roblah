--[[
	TEXTURED SPRITES AND PLANES (BitLeveling): the effect textures built on this client
	(client/FxTextures: sparks, glows, smoke, slashes, rings, runes, scorch, cracks...) drawn
	where Roblox takes an EditableImage, as a light particle system of our own:

	  SPRITES   a BillboardGui with an ImageLabel, facing the camera: a position that moves
	            (velocity, gravity, drag), size, colour and opacity over its life, a turn (or
	            lined up with its motion on screen, like a spark), a flipbook frame. Brightness
	            over 1 with no light influence reads as light, and the PC tier's bloom
	            (client/PostFx) makes it glow: the additive look, without additive blending.
	  PLANES    a flat part carrying a SurfaceGui with an ImageLabel: a ring or a glyph lying on
	            the ground or standing across a blow, a scorch mark, cracks, a slash's crescent.
	            Faces the side its normal points to (the camera's side, for one standing up).

		FxSprites.emit(tex, o) -> boolean       one sprite (false: no texture, no room, too far)
		FxSprites.burst(tex, at, n, o) -> number   n sprites thrown out of a point
		FxSprites.plane(tex, o) -> boolean      one plane
		FxSprites.trail(posOf, o)               sprites dropped along a moving point
		FxSprites.step(dt)                      client/CombatFx's clock drives it (slow-mo too)
		FxSprites.tune(tier)                    "high" / "base" / "low" (client/CombatFx.quality)
		FxSprites.cleanup() / counts() / live()

	o (sprites): at, vel, accel, drag, life, delay, size (studs, or { { t, s }... }), aspect (w/h),
	  color, color1 (fades to), alpha (opacity, or a curve), rot, spin (deg a second),
	  align = true (turned along its motion on screen), bright, frames = true (play a flipbook
	  across its life) or a frame number
	o (planes): at, normal (it faces this way), up (its top, in the plane), size, aspect, life,
	  delay, color, color1, alpha, rot, spin, bright, dark = true (lit by the world, like a
	  scorch mark), grow (the size curve), frames, offset (studs along `up`: a crescent's centre),
	  wipe = seconds (drawn on from its left side to its right in that time, then gone the same way
	  over the rest of its life: a crescent that follows the blade); wipeBack = true: from the right;
	  headAt = function(age) -> 0..1: how much of it is drawn, when it isn't even in time

	THE BUDGET: at most CAPS[tier].sprites sprites and .planes planes at once (a PC at a high
	graphics level 260 / 36, any other PC 90 / 12, a phone or a low level 36 / 5); past it, a new
	one isn't drawn. Everything is pooled (the instances are made once and reused) and put back
	by cleanup(). A texture that isn't built (EditableImage not allowed, no room on the device, not yet)
	is drawn by client/FxShipped instead, with the pictures every Roblox client carries: whoever
	asks doesn't have to know, and nothing falls back to plain parts.
]]

local Workspace = game:GetService("Workspace")

local Made = require(script.Parent:WaitForChild("FxTextures"))
local Shipped = require(script.Parent:WaitForChild("FxShipped"))

local FxSprites = {}
-- Off, every effect is client/FxShipped's: Roblox's own particles and beams, which show on every device.
-- (A picture made on the device can be there, with no error at all, and draw nothing: the owner saw it.)
-- A tester turns ours on in the mod menu to compare them: CombatFx.pictures(true)
FxSprites.ours = false
local function mine(tex: string): boolean
	return FxSprites.ours and Made.has(tex)
end
local function pictureOf(tex: string): any
	return if FxSprites.ours then Made.info(tex) else nil
end
FxSprites.ourPicture = pictureOf

FxSprites.CAPS = {
	high = { sprites = 260, planes = 36 },
	base = { sprites = 90, planes = 12 },
	low = { sprites = 36, planes = 5 },
}
local tier = "high"
local caps = FxSprites.CAPS.high
function FxSprites.tune(t: string?)
	tier = if t and FxSprites.CAPS[t] then t else "base"
	caps = FxSprites.CAPS[tier]
	Shipped.tune(tier)
end
function FxSprites.tier(): string
	return tier
end
function FxSprites.caps(): any
	return caps
end

local ctx: any = { root = nil }
function FxSprites.init(opts: any?)
	for k, v in opts or {} do
		ctx[k] = v
	end
end

local WHITE = Color3.new(1, 1, 1)

-- ── curves ─────────────────────────────────────────────────────────────────────
local function curve(v: any, default: number): { number }
	-- a number, or { { t, v }... }: kept flat as { t1, v1, t2, v2... }
	if type(v) == "number" then
		return { 0, v, 1, v }
	end
	if type(v) ~= "table" or #v == 0 then
		return { 0, default, 1, default }
	end
	local out = {}
	for _, p in v do
		table.insert(out, p[1])
		table.insert(out, p[2])
	end
	return out
end
local function at(c: { number }, k: number): number
	local n = #c
	if k <= c[1] then
		return c[2]
	end
	for i = 3, n, 2 do
		if k <= c[i] then
			local t0, v0, t1, v1 = c[i - 2], c[i - 1], c[i], c[i + 1]
			local f = if t1 > t0 then (k - t0) / (t1 - t0) else 1
			return v0 + (v1 - v0) * f
		end
	end
	return c[n]
end
FxSprites._curve, FxSprites._at = curve, at

-- ── where they live ──────────────────────────────────────────────────────────────
local folder: Instance? = nil
local host: BasePart? = nil
local function home(): (Instance?, BasePart?)
	if folder and host then
		local okA, yes = pcall(function()
			return (folder :: Instance).Parent ~= nil and (host :: BasePart).Parent ~= nil
		end)
		if okA and yes then
			return folder, host
		end
	end
	local ok = pcall(function()
		local parent = ctx.root
		if not parent or not parent.Parent then
			parent = Workspace:FindFirstChild("CombatFx")
			if not parent then
				parent = Instance.new("Folder")
				parent.Name = "CombatFx"
				parent.Parent = Workspace
			end
		end
		local f = Instance.new("Folder")
		f.Name = "FxSprites"
		f.Parent = parent
		local h = Instance.new("Part")
		h.Name = "SpriteHost"
		h.Anchored = true
		h.CanCollide = false
		h.CanQuery = false
		h.CanTouch = false
		h.CastShadow = false
		h.Transparency = 1
		h.Size = Vector3.new(0.2, 0.2, 0.2)
		h.CFrame = CFrame.new()
		h.Parent = f
		folder, host = f, h
	end)
	if not ok then
		folder, host = nil, nil
	end
	return folder, host
end
Shipped.home = function()
	return (home())
end

-- ── the pools ─────────────────────────────────────────────────────────────────────
-- a picture drawn on from its left side to its right (`head`), its left end gone up to `tail`
-- (0 to 1 across it, each side soft)
local function wipeSeq(head: number, tail: number): NumberSequence
	local K = NumberSequenceKeypoint.new
	local h = math.clamp(head, 0.02, 1.3)
	local list = { { tail - 0.02, 1 }, { tail + 0.34, 0 }, { h - 0.05, 0 }, { h, 1 } }
	if h >= 1.05 then
		list = { { tail - 0.02, 1 }, { tail + 0.34, 0 } }
	end
	-- (the curve cut to 0..1, its times rising)
	local function val(x: number): number
		if x <= list[1][1] then
			return if tail <= 0 then 0 else list[1][2]
		end
		for i = 2, #list do
			if x <= list[i][1] then
				local a, b = list[i - 1], list[i]
				local w = b[1] - a[1]
				return if w <= 1e-4 then b[2] else a[2] + (b[2] - a[2]) * (x - a[1]) / w
			end
		end
		return list[#list][2]
	end
	local out = { K(0, math.clamp(val(0), 0, 1)) }
	local last = 0
	for _, q in list do
		local t = q[1]
		if t > last + 0.004 and t < 0.996 then
			table.insert(out, K(t, math.clamp(val(t), 0, 1)))
			last = t
		end
	end
	table.insert(out, K(1, math.clamp(val(1), 0, 1)))
	return NumberSequence.new(out)
end
FxSprites.wipeSeq = wipeSeq

local freeSprites: { any } = {}
local freePlanes: { any } = {}
local active: { any } = {} -- sprites and planes on screen now
local nSprites, nPlanes = 0, 0
local trails: { any } = {}
local JUMP = 12 -- studs in one frame that no weapon or shot covers
FxSprites.made = { sprites = 0, planes = 0 } -- (instances ever made: the pool's size)

local function setImage(img: ImageLabel, content: any)
	pcall(function()
		(img :: any).ImageContent = content
	end)
end

local function newSprite(): any?
	local _, h = home()
	if not h then
		return nil
	end
	local ok, r = pcall(function()
		local att = Instance.new("Attachment")
		att.Name = "Sprite"
		att.Parent = h
		local gui = Instance.new("BillboardGui")
		gui.Name = "FxSprite"
		gui.Adornee = att
		gui.LightInfluence = 0
		gui.Brightness = 1
		gui.AlwaysOnTop = false
		gui.ClipsDescendants = false
		gui.MaxDistance = 400
		gui.Size = UDim2.fromScale(1, 1)
		gui.Enabled = false
		local img = Instance.new("ImageLabel")
		img.Name = "Image"
		img.BackgroundTransparency = 1
		img.BorderSizePixel = 0
		img.Size = UDim2.fromScale(1, 1)
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.fromScale(0.5, 0.5)
		img.ImageTransparency = 1
		img.Parent = gui
		gui.Parent = att
		return { kind = "sprite", att = att, gui = gui, img = img, tex = nil :: string? }
	end)
	if not ok then
		return nil
	end
	FxSprites.made.sprites += 1
	return r
end

local function newPlane(): any?
	local f = home()
	if not f then
		return nil
	end
	local ok, r = pcall(function()
		local p = Instance.new("Part")
		p.Name = "FxPlane"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Transparency = 1
		p.Size = Vector3.new(1, 1, 0.05)
		local gui = Instance.new("SurfaceGui")
		gui.Name = "FxPlaneGui"
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(256, 256)
		gui.LightInfluence = 0
		gui.Brightness = 1
		gui.AlwaysOnTop = false
		gui.ClipsDescendants = true
		gui.Enabled = false
		local img = Instance.new("ImageLabel")
		img.Name = "Image"
		img.BackgroundTransparency = 1
		img.BorderSizePixel = 0
		img.Size = UDim2.fromScale(1, 1)
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.fromScale(0.5, 0.5)
		img.ImageTransparency = 1
		img.Parent = gui
		gui.Parent = p
		p.Parent = f
		return { kind = "plane", part = p, gui = gui, img = img, tex = nil :: string? }
	end)
	if not ok then
		return nil
	end
	FxSprites.made.planes += 1
	return r
end

local function release(r: any)
	r.busy = false
	r.gen = (r.gen or 0) + 1
	pcall(function()
		r.gui.Enabled = false
		r.img.ImageTransparency = 1
	end)
	if r.kind == "sprite" then
		nSprites -= 1
		if #freeSprites < caps.sprites + 40 then
			table.insert(freeSprites, r)
		else
			pcall(r.att.Destroy, r.att)
		end
	else
		nPlanes -= 1
		if #freePlanes < caps.planes + 8 then
			table.insert(freePlanes, r)
		else
			pcall(r.part.Destroy, r.part)
		end
	end
end

-- (a record still alive: its instances weren't destroyed under it)
local function alive(r: any): boolean
	local ok, yes = pcall(function()
		return if r.kind == "sprite" then r.att.Parent ~= nil else r.part.Parent ~= nil
	end)
	return ok and yes == true
end

local function take(kind: string): any?
	local list = if kind == "sprite" then freeSprites else freePlanes
	while #list > 0 do
		local r = table.remove(list)
		if alive(r) then
			return r
		end
	end
	return if kind == "sprite" then newSprite() else newPlane()
end

-- ── what a texture's flipbook frame is ─────────────────────────────────────────────
local function frameRect(info: any, frame: number): (Vector2, Vector2)
	local g = info.grid or 1
	local fw, fh = info.w // g, info.h // g
	local f = math.clamp(math.floor(frame), 0, g * g - 1)
	return Vector2.new((f % g) * fw, (f // g) * fh), Vector2.new(fw, fh)
end

local function camFrame(): CFrame?
	local ok, cf = pcall(function()
		return Workspace.CurrentCamera.CFrame
	end)
	return if ok then cf else nil
end

-- the common part of a sprite and a plane
local function fill(r: any, tex: string, info: any, o: any)
	r.busy, r.own = true, o.own == true
	r.tex = tex
	r.info = info
	r.t = 0
	r.delay = math.max(0, o.delay or 0)
	r.life = math.max(0.03, o.life or 0.4)
	r.size = curve(o.size, 1)
	r.aspect = o.aspect or 1
	r.alpha = curve(o.alpha, 1)
	r.c0 = o.color or WHITE
	r.c1 = o.color1
	r.rot = o.rot or 0
	r.spin = o.spin or 0
	-- (a pale colour is near white already: its glow over 1 is eased, so pale pieces stacked on
	-- one spot don't wash the picture out on a big screen)
	local pale = 1 - 0.45 * math.clamp(math.min(r.c0.R, r.c0.G, r.c0.B), 0, 1)
	local function ease(b: number?): number?
		return if b and b > 1 then 1 + (b - 1) * pale else b
	end
	r.bright = ease(o.bright) or 1
	r.brightEnd = ease(o.brightEnd)
	r.frames = o.frames
	r.shown = false
	r.sNow, r.aNow, r.cNow, r.rotNow = nil, nil, nil, nil
	r.gen = (r.gen or 0) + 1
	setImage(r.img, info.content)
	pcall(function()
		r.img.ImageColor3 = r.c0
		r.img.ImageTransparency = 1
		local g = info.grid or 1
		if g > 1 then
			local off, sz = frameRect(info, if type(o.frames) == "number" then o.frames else 0)
			r.img.ImageRectOffset = off
			r.img.ImageRectSize = sz
		else
			r.img.ImageRectOffset = Vector2.zero
			r.img.ImageRectSize = Vector2.zero
		end
		r.gui.Brightness = r.bright
		r.gui.LightInfluence = if o.dark then 1 else 0
	end)
end

-- can a texture be drawn now (built, and room for one more of that kind)?
function FxSprites.can(tex: string, kind: string?): boolean
	if not mine(tex) then
		return Shipped.can(tex)
	end
	if kind == "plane" then
		return nPlanes < caps.planes
	end
	return nSprites < caps.sprites
end

function FxSprites.has(tex: string): boolean
	return mine(tex) or Shipped.can(tex)
end
-- (our own picture, not a stand-in)
function FxSprites.built(tex: string): boolean
	return mine(tex)
end

-- WHO GOES FIRST WHEN IT IS FULL: other people's pieces (o.own == false) have SHARE of the room and no
-- more; your own (o.own == true) always find some: the oldest that isn't yours goes back for it
FxSprites.SHARE = 0.65
local function room(kind: string, own: boolean?): boolean
	local n, most = nSprites, caps.sprites
	if kind == "plane" then
		n, most = nPlanes, caps.planes
	end
	if own == false then
		return n < most * FxSprites.SHARE
	elseif n < most then
		return true
	elseif own ~= true then
		return false
	end
	for i, r in active do
		if r.busy and r.kind == kind and not r.own then
			release(r)
			table.remove(active, i)
			return true
		end
	end
	return false
end
function FxSprites.emit(tex: string, o: any): boolean
	local info = pictureOf(tex)
	if not info and Shipped.can(tex) then
		return Shipped.emit(tex, o)
	end
	if not info or not room("sprite", o.own) or typeof(o.at) ~= "Vector3" then
		return false
	end
	local r = take("sprite")
	if not r then
		return false
	end
	nSprites += 1
	fill(r, tex, info, o)
	r.p = o.at
	r.follow = o.follow -- (how far whoever carries it has gone since: () -> Vector3)
	r.v = if typeof(o.vel) == "Vector3" then o.vel else nil
	r.a = if typeof(o.accel) == "Vector3" then o.accel else nil
	r.drag = o.drag or 0
	r.align = o.align == true
	r.floor = o.floor
	pcall(function()
		r.att.Position = o.at
		r.gui.Size = UDim2.fromScale(0.01, 0.01)
	end)
	table.insert(active, r)
	return true
end

-- n sprites thrown out of `at`: o.speed = { min, max }, o.dir (a cone round it, o.spread 0..1),
-- o.sizeRange = { min, max } (a scale on o.size), o.lifeRange = { min, max }
function FxSprites.burst(tex: string, pos: Vector3, count: number, o: any): number
	if not mine(tex) then
		return Shipped.burst(tex, pos, count, o)
	end
	local made = 0
	local sp = o.speed or { 0, 0 }
	local dir = o.dir
	local spread = o.spread or 1
	local sr = o.sizeRange or { 1, 1 }
	local lr = o.lifeRange or { o.life or 0.4, o.life or 0.4 }
	for _ = 1, count do
		local v = Vector3.new(math.random() - 0.5, math.random() - (o.down or 0.35), math.random() - 0.5)
		v = if v.Magnitude > 1e-3 then v.Unit else Vector3.yAxis
		if typeof(dir) == "Vector3" and dir.Magnitude > 1e-3 then
			v = dir.Unit * (1 - spread) * 1.6 + v * spread
			v = if v.Magnitude > 1e-3 then v.Unit else dir.Unit
		end
		local s = sr[1] + (sr[2] - sr[1]) * math.random()
		local size = o.size
		if type(size) == "number" then
			size *= s
		elseif type(size) == "table" then
			local scaled = {}
			for _, p in size do
				table.insert(scaled, { p[1], p[2] * s })
			end
			size = scaled
		end
		local oo = table.clone(o)
		oo.at = pos + v * (o.offset or 0)
		oo.vel = v * (sp[1] + (sp[2] - sp[1]) * math.random())
		oo.size = size
		oo.life = lr[1] + (lr[2] - lr[1]) * math.random()
		oo.rot = if o.rot == "random" then math.random() * 360 else o.rot
		oo.spin = if type(o.spin) == "table" then o.spin[1] + (o.spin[2] - o.spin[1]) * math.random() else o.spin
		if not FxSprites.emit(tex, oo) then
			break
		end
		made += 1
	end
	return made
end

-- a plane's frame: its front (the SurfaceGui's face, -Z) along `normal`, its top along `up`
local function planeCF(pos: Vector3, normal: Vector3, up: Vector3?): CFrame
	local n = if normal.Magnitude > 1e-3 then normal.Unit else Vector3.yAxis
	local u = up
	if not u or u.Magnitude < 1e-3 or math.abs(u.Unit:Dot(n)) > 0.98 then
		u = if math.abs(n.Y) > 0.9 then Vector3.zAxis else Vector3.yAxis
	end
	u = (u - n * u:Dot(n)).Unit
	local z = -n
	local x = u:Cross(z)
	return CFrame.fromMatrix(pos, x, u, z)
end
FxSprites.planeCF = planeCF

function FxSprites.plane(tex: string, o: any): boolean
	local info = pictureOf(tex)
	if not info and Shipped.can(tex) then
		return Shipped.plane(tex, o)
	end
	if not info or not room("plane", o.own) or typeof(o.at) ~= "Vector3" then
		return false
	end
	local normal = if typeof(o.normal) == "Vector3" then o.normal else Vector3.yAxis
	if o.faceCamera then
		-- (standing up: shown from the camera's side)
		local cam = camFrame()
		if cam and (cam.Position - o.at):Dot(normal) < 0 then
			normal = -normal
		end
	end
	local r = take("plane")
	if not r then
		return false
	end
	nPlanes += 1
	fill(r, tex, info, o)
	r.cf = planeCF(o.at, normal, o.up)
	r.cf0, r.follow = r.cf, o.follow
	r.offset = o.offset or 0
	r.lift = o.lift or 0
	r.wipeBack = o.wipeBack == true
	r.headAt = o.headAt
	r.wipe = if type(o.wipe) == "number" and o.wipe > 0 then o.wipe else nil
	pcall(function()
		if r.wipe and not r.grad then
			r.grad = Instance.new("UIGradient")
			r.grad.Parent = r.img
		end
		if r.grad then
			r.grad.Enabled = r.wipe ~= nil
			r.grad.Rotation = if o.wipeBack then 180 else 0
			r.grad.Transparency = if r.wipe then wipeSeq(0, 0) else NumberSequence.new(0)
		end
	end)
	pcall(function()
		r.part.Size = Vector3.new(0.05, 0.05, 0.05)
		r.part.CFrame = r.cf
	end)
	table.insert(active, r)
	return true
end

-- sprites dropped along a moving point for o.dur seconds (posOf() -> Vector3?, nil ends it):
-- o.every (seconds between drops), o.sprite (the emit options, at filled in), o.tex
function FxSprites.trail(posOf: () -> Vector3?, o: any): boolean
	if not mine(o.tex or "glow") then
		return Shipped.trail(posOf, o)
	end
	table.insert(trails, { posOf = posOf, o = o, t = 0, next = 0, last = nil })
	if #trails > 24 then
		table.remove(trails, 1)
	end
	return true
end

-- ── one clock (client/CombatFx steps it with its own, slow-mo and all) ────────────────────
function FxSprites.step(dt: number)
	if Shipped.busy() then
		Shipped.step(dt)
	end
	if #active == 0 and #trails == 0 then
		return
	end
	local cam = camFrame()
	-- the trails drop their sprites first
	for i = #trails, 1, -1 do
		local tr = trails[i]
		tr.t += dt
		local okP, p = pcall(tr.posOf)
		if not okP or typeof(p) ~= "Vector3" or tr.t > (tr.o.dur or 0.3) then
			table.remove(trails, i)
		else
			-- (as many as the time asks for, and enough that a fast tip leaves a line and not a row of
			-- dots; laid along the way it came, never in one heap)
			local due = 0
			while tr.t >= tr.next do
				tr.next += tr.o.every or 0.03
				due += 1
			end
			local way = if tr.last then (p - tr.last).Magnitude else 0
			if way > JUMP then
				-- (moved there, not swung there: a Gate, a respawn. Nothing is drawn across it)
				tr.last, way = nil, 0
			end
			local size = tr.o.sprite and tr.o.sprite.size
			local wide = if type(size) == "table" then size[1][2] else tonumber(size) or 1
			if tr.o.line and way > 0.05 then
				due = math.clamp(math.ceil(way / math.max(0.12, wide * 0.42)), due, tr.o.line)
			elseif way < 0.05 then
				due = math.min(due, 1) -- (standing still: no heap of them)
			end
			for k = 1, due do
				local so = table.clone(tr.o.sprite or {})
				so.at = if tr.last then tr.last:Lerp(p, k / due) else p
				if so.align and way / due > wide * 0.6 and type(so.size) == "table" then
					-- (each as long as the way between two of them: one ribbon, never a row of beads)
					local f = way / due * 1.7 / wide
					if f > 1 then
						local grown = {}
						for j, key in so.size do
							grown[j] = { key[1], key[2] * f }
						end
						so.size, so.aspect = grown, (so.aspect or 1) / f
					end
				end
				if tr.last and so.align then
					so.vel = (p - tr.last) / math.max(dt, 1 / 240) * (so.velScale or 0.05)
				end
				FxSprites.emit(tr.o.tex or "glow", so)
			end
			tr.last = p
		end
	end
	for i = #active, 1, -1 do
		local r = active[i]
		r.t += dt
		local age = r.t - r.delay
		if age < 0 then
			continue
		end
		local k = age / r.life
		if k >= 1 or not alive(r) then
			active[i] = active[#active]
			table.remove(active)
			if r.busy then
				release(r)
			end
			continue
		end
		local s = at(r.size, k)
		local a = at(r.alpha, k)
		local c = if r.c1 then r.c0:Lerp(r.c1, k) else r.c0
		pcall(function()
			if not r.shown then
				r.shown = true
				r.gui.Enabled = true
			end
			-- (only what has changed enough to see is written: most of these stand still)
			if not r.aNow or math.abs(a - r.aNow) > 0.008 or k > 0.95 then
				r.img.ImageTransparency = 1 - math.clamp(a, 0, 1)
			else
				a = r.aNow
			end
			if r.c1 and (not r.cNow or math.abs(c.R - r.cNow.R) + math.abs(c.G - r.cNow.G) + math.abs(c.B - r.cNow.B) > 0.02) then
				r.img.ImageColor3 = c
			end
			if r.brightEnd then
				r.gui.Brightness = r.bright + (r.brightEnd - r.bright) * k
			end
			if r.frames == true and (r.info.grid or 1) > 1 then
				local g = r.info.grid
				local off, sz = frameRect(r.info, k * g * g)
				r.img.ImageRectOffset = off
				r.img.ImageRectSize = sz
			end
			if r.kind == "sprite" then
				if r.v then
					if r.drag > 0 then
						r.v *= math.exp(-r.drag * dt)
					end
					if r.a then
						r.v += r.a * dt
					end
					r.p += r.v * dt
					if r.floor and r.p.Y < r.floor then
						-- (a spark that reaches the ground skids and stops falling)
						r.p = Vector3.new(r.p.X, r.floor, r.p.Z)
						r.v = Vector3.new(r.v.X * 0.5, math.abs(r.v.Y) * 0.25, r.v.Z * 0.5)
					end
					r.att.Position = r.p
				end
				if r.follow then
					r.att.Position = r.p + r.follow()
				end
				local rot = r.rot + r.spin * age
				if r.align and r.v and cam then
					local dx, dy = r.v:Dot(cam.RightVector), r.v:Dot(cam.UpVector)
					if dx * dx + dy * dy > 1e-4 then
						rot = math.deg(math.atan2(dx, dy))
					end
				end
				if rot ~= r.rotNow then
					r.img.Rotation = rot
				end
				if cam and s > 3 then
					s = math.min(s, math.max(3, Shipped.lens(r.att.Position))) -- (never half the screen right before the lens)
				end
				if not r.sNow or math.abs(s - r.sNow) > 0.004 * r.sNow then
					r.gui.Size = UDim2.fromScale(s * r.aspect, s)
				else
					s = r.sNow
				end
				r.rotNow = rot
			else
				if r.follow then
					r.cf = r.cf0 + r.follow()
				end
				r.img.Rotation = r.rot + r.spin * age
				r.rotNow = r.img.Rotation
				if r.wipe then
					local h = if r.headAt then r.headAt(age) else age / r.wipe
					local tail = math.clamp((age - r.wipe * 0.7) / math.max(0.02, r.life - r.wipe * 0.7), 0, 1)
					r.head, r.tail = h * 1.06, tail * tail
					r.grad.Transparency = wipeSeq(r.head, r.tail)
				end
				local cf = r.cf
				if r.offset ~= 0 then
					cf = cf + cf.UpVector * r.offset * s
				end
				if r.lift ~= 0 then
					cf = cf + cf.LookVector * r.lift
				end
				r.part.CFrame = cf
				r.part.Size = Vector3.new(math.max(0.05, s * r.aspect), math.max(0.05, s), 0.05)
			end
		end)
		r.sNow, r.aNow = s, a
		if not r.cNow or math.abs(c.R - r.cNow.R) + math.abs(c.G - r.cNow.G) + math.abs(c.B - r.cNow.B) > 0.02 then
			r.cNow = c
		end
	end
end

-- ── after a fight: everything back in the pool ─────────────────────────────────────
function FxSprites.cleanup()
	Shipped.cleanup()
	table.clear(trails)
	local list = active
	active = {}
	for _, r in list do
		if r.busy then
			release(r)
		end
	end
	nSprites, nPlanes = 0, 0
end

function FxSprites.counts(): any
	local c = Shipped.counts()
	return { shippedEmitters = c.emitters, shippedBeams = c.beams, sprites = nSprites, planes = nPlanes, trails = #trails, pooledSprites = #freeSprites, pooledPlanes = #freePlanes, made = FxSprites.made.sprites + FxSprites.made.planes }
end

-- what's on screen now (the contact sheets draw it; tests read it)
function FxSprites.live(): { any }
	local out = {}
	for _, r in active do
		if r.busy and r.t >= r.delay and r.sNow then
			local e: any = {
				kind = r.kind, tex = r.tex, grid = r.info.grid or 1, size = r.sNow, aspect = r.aspect,
				alpha = math.clamp(r.aNow, 0, 1), color = { r.cNow.R, r.cNow.G, r.cNow.B }, rot = r.rotNow or 0,
				bright = if r.brightEnd then r.bright + (r.brightEnd - r.bright) * math.clamp((r.t - r.delay) / r.life, 0, 1) else r.bright,
				frame = if r.frames == true then math.floor(math.clamp((r.t - r.delay) / r.life, 0, 0.999) * (r.info.grid or 1) ^ 2) elseif type(r.frames) == "number" then r.frames else 0,
				dark = r.gui and (function()
					local ok, v = pcall(function()
						return r.gui.LightInfluence > 0.5
					end)
					return ok and v
				end)() or false,
			}
			if r.wipe and r.head then
				e.wipe = { r.head, r.tail, if r.wipeBack then 1 else 0 }
			end
			if r.kind == "sprite" then
				e.pos = { r.p.X, r.p.Y, r.p.Z }
			else
				local cf = r.cf
				if r.offset ~= 0 then
					cf = cf + cf.UpVector * r.offset * r.sNow
				end
				if r.lift ~= 0 then
					cf = cf + cf.LookVector * r.lift
				end
				e.cf = { cf:GetComponents() }
			end
			table.insert(out, e)
		end
	end
	return out
end

return FxSprites
