--[[
	ITEM PREVIEW (BitLeveling): any item as a live 3D model in a ViewportFrame, framed by its
	rarity. The Auction House, the Forge, the sell forms and the item lists show what you'd get
	this way, not as a line of text.

		ItemPreview.item(parent, item, opts) -> handle
			item: a gear id ("w_<base>_<stars>[_s]+enchants": a weapon; "wr_..."/"jr_...": a
			      wearable), or a table
			      { kind = "weapon", id = gearId } | { kind = "crystal" | "core", grade = 1..6 }
			      | { kind = "accessory", id = wearableId }   (anything else: a plain gem)
			opts: size (UDim2), position, anchor, order, zIndex, name
			      spin = true      a slow turntable (off: a still three-quarter view)
			      drag = false     drag to turn it (the detail views)
			      frame = true     the rarity frame (its colour, a glow, the stars or SHINY tag)
			      tag = true       the corner tag (★, ★★, ★★★, SHINY, or the gem's grade)
			      corner = 8       the frame's corner radius
			      speed = 0.55     the turn, in radians a second
			      fit              how far back the camera sits (a weapon 0.74, a gem 1.1)
		ItemPreview.weapon(parent, gearId, opts)    ItemPreview.gem(parent, kind, grade, opts)
		ItemPreview.wearable(parent, wearableId, opts)
		ItemPreview.lazy(slot, item, opts)      the same, drawn when it is on the screen (for a grid)
		ItemPreview.rarity(stars, shiny) -> { color, glow, label, name }
		ItemPreview.rarityColor(rarity) -> Color3   (a wearable's: common .. legendary)
		ItemPreview.gradeColor(grade) -> Color3
	handle: { frame (the holder), viewport, setSpin(on), destroy() }

	WEAPONS are Hunter/WeaponModels' own models (the ones the city and the fights draw), on an
	invisible pair of arms, at their real stars, shine and enchants. The camera turns around the
	weapon's long axis, so a blade always shows its length. A ViewportFrame draws no particles
	and no lights, so the element and the rarity show as the viewport's light and the frame's
	glow instead. CRYSTALS are a faceted cluster and CORES a glowing orb in a ring, in their
	grade's colour (E grey .. S red). A WEARABLE is its accessory as the rig draws it (R6Rig.build
	puts it on a plain figure; the parts that figure has and a bare one doesn't are the piece),
	lifted off on its own and set on a little stand, in its rarity's frame; one the rig can't
	draw shows its slot's mark. Anything else is a jewel in its grade's colour.

	NEVER HALF A MODEL: a weapon or a piece of clothing is a few plain blocks (or unseen) until its
	own meshes are laid. Until then its kind's mark stands there in its rarity's colour, and the
	model takes its place whole, in one frame. A device that can't make meshes, or one that has no
	room for more after ItemPreview.PATIENCE: a weapon is built from its family's parts instead
	(Hunter/WeaponModels), a piece of clothing keeps its mark.

	Cheap: one model per card, built once; one Heartbeat loop turns every live preview's camera
	(no parts move), skips the ones not on screen, and forgets a preview when its frame goes.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local FigureReady = require(script.Parent.Parent:WaitForChild("FigureReady"))
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local ItemPreview = {}

-- ── the shared Hunter modules (found once) ──────────────────────────────────
local mods: any = nil
local function hunter(): any
	-- (looked for again until it's there: a first card drawn while the game still loads must not
	-- leave every later one without a model)
	if mods == nil then
		pcall(function()
			local shared = ReplicatedStorage:FindFirstChild("LifeSim")
			local h = shared and shared:FindFirstChild("Hunter")
			if h then
				mods = {
					Weapons = require(h:WaitForChild("Weapons") :: any),
					WeaponModels = require(h:WaitForChild("WeaponModels") :: any),
				}
			end
		end)
	end
	return mods
end
ItemPreview.hunter = hunter

-- ── rarity ─────────────────────────────────────────────────────────────────
local STAR_COLORS = {
	Color3.fromRGB(150, 178, 220), -- ★ steel blue
	Color3.fromRGB(178, 120, 255), -- ★★ violet
	Color3.fromRGB(255, 168, 64), -- ★★★ amber
	Color3.fromRGB(86,248,236),
	Color3.fromRGB(255,134,183),
}
local GOLD = Color3.fromRGB(255, 214, 110)
function ItemPreview.rarity(stars: number?, shiny: boolean?): any
	local n = math.clamp(math.floor(stars or 1), 1, 5)
	if shiny then
		return { color = GOLD, glow = GOLD, label = string.rep("★", n) .. " SHINY", name = "Shiny", stars = n, shiny = true }
	end
	return { color = STAR_COLORS[n], glow = STAR_COLORS[n], label = string.rep("★", n), name = ({ "One-star", "Two-star", "Three-star", "Four-star", "Five-star" })[n], stars = n }
end
function ItemPreview.gradeColor(grade: number?): Color3
	return Theme.rankColors[math.clamp(math.floor(grade or 1), 1, 6)]
end

-- ── a CFrame whose -Z looks along `look` with `up` as near its up as it can be ─────────────
local function frameOf(pos: Vector3, look: Vector3, up: Vector3): CFrame
	local back = -look.Unit
	local right = up:Cross(back)
	if right.Magnitude < 1e-4 then
		right = Vector3.new(1, 0, 0)
	end
	right = right.Unit
	local up2 = back:Cross(right)
	return CFrame.new(pos.X, pos.Y, pos.Z, right.X, up2.X, back.X, right.Y, up2.Y, back.Y, right.Z, up2.Z, back.Z)
end

-- the box around some parts: their centre, the longest way through them, and how far they reach
local function shapeOf(parts: { BasePart }): (Vector3, Vector3, number)
	local pts = {}
	for _, p in parts do
		local cf, s = p.CFrame, p.Size / 2
		for _, sx in { -1, 1 } do
			for _, sy in { -1, 1 } do
				for _, sz in { -1, 1 } do
					table.insert(pts, (cf * CFrame.new(s.X * sx, s.Y * sy, s.Z * sz)).Position)
				end
			end
		end
	end
	if #pts == 0 then
		return Vector3.new(), Vector3.new(0, 1, 0), 1
	end
	local sum = Vector3.new()
	for _, v in pts do
		sum += v
	end
	local c = sum / #pts
	-- the long axis: the way the points spread most (a few rounds of the power method)
	local xx, xy, xz, yy, yz, zz = 0, 0, 0, 0, 0, 0
	for _, v in pts do
		local d = v - c
		xx += d.X * d.X
		xy += d.X * d.Y
		xz += d.X * d.Z
		yy += d.Y * d.Y
		yz += d.Y * d.Z
		zz += d.Z * d.Z
	end
	local a = Vector3.new(0.3, 1, 0.2).Unit
	for _ = 1, 24 do
		local nx = xx * a.X + xy * a.Y + xz * a.Z
		local ny = xy * a.X + yy * a.Y + yz * a.Z
		local nz = xz * a.X + yz * a.Y + zz * a.Z
		local v = Vector3.new(nx, ny, nz)
		if v.Magnitude < 1e-6 then
			break
		end
		a = v.Unit
	end
	-- (the point of a blade up: the axis points to the side with more of the item's far end)
	if a.Y < 0 then
		a = -a
	end
	local r = 0.5
	for _, v in pts do
		r = math.max(r, (v - c).Magnitude)
	end
	return c, a, r
end

-- ── the live previews and the one loop that turns them ─────────────────────────────────────
local live: { any } = {}
local loop: RBXScriptConnection? = nil
local clock = 0

local function place(h: any)
	local dir = h.perp * math.cos(h.angle) + h.side * math.sin(h.angle)
	local cf = frameOf(h.center + dir * h.dist, -dir, h.axis)
	h.camera.CFrame = cf * CFrame.Angles(0, 0, h.roll)
end

local function step(dt: number)
	clock += dt
	local keep = {}
	for _, h in live do
		if h.dead or h.frame.Parent == nil then
			h.dead = true
			continue
		end
		table.insert(keep, h)
		if h.spin and not h.dragging and clock >= (h.holdUntil or 0) then
			local shown = h.frame.Visible and h.frame.AbsoluteSize.X > 2
			if shown then
				h.angle += dt * h.speed
				place(h)
			end
		end
	end
	live = keep
	if #live == 0 and loop then
		loop:Disconnect()
		loop = nil
	end
end

local function register(h: any)
	table.insert(live, h)
	if not loop then
		local ok, conn = pcall(function()
			return RunService.Heartbeat:Connect(step)
		end)
		if ok then
			loop = conn
		end
	end
end

-- ── the gem shapes ─────────────────────────────────────────────────────────────────────────
local function part(model: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: string?): BasePart
	local p: BasePart
	if shape == "wedge" then
		p = Instance.new("WedgePart")
	else
		p = Instance.new("Part")
		if shape == "ball" then
			(p :: Part).Shape = Enum.PartType.Ball
		elseif shape == "cyl" then
			(p :: Part).Shape = Enum.PartType.Cylinder
		end
	end
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

-- a crystal: the same stone that lies on the ground where a monster of that rank fell (Hunter/ChestLooks); its
-- meshes take a moment to be made, so the plain shapes stand in and are changed for them where they are
local gems: { any } = {}
local gemLooks: any = nil
local function looks(): any
	if gemLooks == nil then
		gemLooks = require((game:GetService("ReplicatedStorage") :: any):WaitForChild("LifeSim").Hunter.ChestLooks) :: any
		gemLooks.onReady(function(id: string)
			for i = #gems, 1, -1 do
				local w = gems[i]
				if w.h.dead or w.vp.Parent == nil then
					table.remove(gems, i)
				elseif w.id == id then
					table.remove(gems, i)
					w.swap()
				end
			end
		end)
	end
	return gemLooks
end
local function crystal(model: Model, color: Color3, grade: number): string?
	local L = looks()
	local id = L.crystal(grade)
	local o = { gem = color }
	local made = L.pieces(id)
	for _, e in made or L.solids(id, o) do
		local p = if made then e.part:Clone() else e.part
		if made then
			p.Color = L.slotColor(e, o) or p.Color
		end
		p.CFrame = e.cf
		p.Parent = model
	end
	if made then
		return nil
	end
	L.arm(id)
	return id -- (its meshes are still to come)
end

-- a core: a glowing orb in a cage of rings
local function core(model: Model, color: Color3, grade: number)
	local light = color:Lerp(Color3.new(1, 1, 1), 0.35)
	part(model, "CoreOrb", Vector3.new(1.3, 1.3, 1.3), CFrame.new(), light, Enum.Material.Neon, "ball")
	part(model, "CoreShell", Vector3.new(1.7, 1.7, 1.7), CFrame.new(), color, Enum.Material.Glass, "ball").Transparency = 0.55
	local rings = math.clamp(1 + math.floor(grade / 2), 1, 3)
	for r = 1, rings do
		local tilt = CFrame.Angles(math.rad(r * 55), math.rad(r * 30), 0)
		for k = 0, 11 do
			local a = math.rad(k * 30)
			part(model, "Ring", Vector3.new(0.5, 0.09, 0.12), tilt * CFrame.new(math.cos(a) * 1.25, 0, math.sin(a) * 1.25) * CFrame.Angles(0, -a + math.pi / 2, 0), color:Lerp(Color3.fromRGB(255, 230, 170), 0.35), Enum.Material.Metal)
		end
	end
end

-- a jewel: a cut stone in a band (an accessory, until the rig draws it)
local function jewel(model: Model, color: Color3)
	for k = 0, 15 do
		local a = math.rad(k * 22.5)
		part(model, "Band", Vector3.new(0.42, 0.22, 0.16), CFrame.new(math.cos(a) * 0.95, math.sin(a) * 0.95, 0) * CFrame.Angles(0, 0, a + math.pi / 2), Color3.fromRGB(226, 190, 110), Enum.Material.Metal)
	end
	part(model, "Stone", Vector3.new(0.8, 0.8, 0.8), CFrame.new(0, 1.15, 0) * CFrame.Angles(0, math.rad(45), math.rad(45)), color, Enum.Material.Glass)
	part(model, "StoneCore", Vector3.new(0.42, 0.42, 0.42), CFrame.new(0, 1.15, 0), color:Lerp(Color3.new(1, 1, 1), 0.4), Enum.Material.Neon, "ball")
end

-- a weapon on an invisible pair of arms; its parts
-- the weapon an id names ("w_iron_mace_3+keen5", "w_iron_mace", "iron_mace"), or nil when it names none
function ItemPreview.weaponId(id: any): string?
	local H = hunter()
	if not H or type(id) ~= "string" then
		return nil
	end
	local plain = string.match(id, "^[^+]*") :: string
	for _, s in { plain, (string.gsub(plain, "^w_", "")) } do
		for _, tail in { "", "_%d_s$", "_%d$", "_s$" } do
			local base = if tail == "" then s else (string.gsub(s, tail, ""))
			if H.Weapons.byId[base] then
				return base
			end
		end
	end
	return nil
end
local function weaponModel(model: Model, gearId: string, plain: boolean?): ({ BasePart }, any)
	local H = hunter()
	if not H then
		return {}, nil
	end
	if plain or FigureReady.refused("arms") then
		model:SetAttribute("PlainWeapon", true) -- (its family's parts, not the blocks under a mesh)
	end
	local base, stars, shiny, enchants = H.Weapons.parse(gearId)
	if not base then
		-- (a plain base id works too, and one whose stars or enchants don't read: it's still that weapon)
		base, stars, shiny, enchants = ItemPreview.weaponId(gearId), 1, false, {}
		if not base then
			return {}, nil
		end
		stars = math.clamp(tonumber(string.match(gearId, "_(%d)")) or 1, 1, 5)
	end
	local torso = part(model, "Torso", Vector3.new(2, 2, 1), CFrame.new(), Color3.new(), nil)
	local right = part(model, "Right Arm", Vector3.new(1, 2, 1), CFrame.new(1.5, 0, 0), Color3.new(), nil)
	local left = part(model, "Left Arm", Vector3.new(1, 2, 1), CFrame.new(-1.5, 0, 0), Color3.new(), nil)
	for _, p in { torso, right, left } do
		p.Transparency = 1
	end
	local made = {}
	pcall(function()
		made = H.WeaponModels.attach(model, base, stars, shiny)
		if enchants and #enchants > 0 then
			H.WeaponModels.enchant(model, enchants)
		end
	end)
	local parts = {}
	local sockets = {} -- (unseen: where the weapon's own meshes are laid, client/KitDresser)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d ~= torso and d ~= right and d ~= left then
			d.Anchored = true
			-- (a mesh socket is drawn by its cover parts: it's invisible in the game, and here)
			local fb = d:FindFirstChild("FallbackShape")
			if fb and fb:IsA("SpecialMesh") and fb.Scale.X < 0.01 then
				d.Transparency = 1
				table.insert(sockets, d)
			else
				table.insert(parts, d)
			end
		elseif d:IsA("WeldConstraint") then
			d.Enabled = false
		end
	end
	local _ = made
	-- a pair (twin blades, a sword and shield): the off hand's piece is brought in beside the
	-- main one, crossed a little, so the two read as one item and not two far corners
	local off, main = 0, 0
	for _, d in parts do
		if d.CFrame.Position.X < -0.6 then
			off += 1
		else
			main += 1
		end
	end
	if off > 0 and main > 0 then
		local move = CFrame.new(0.95, 0.2, 0.7) * CFrame.Angles(0, 0, math.rad(-28)) * left.CFrame:Inverse()
		for _, list in { parts, sockets } do
			for _, d in list do
				if d.CFrame.Position.X < -0.6 then
					d.CFrame = move * d.CFrame
				end
			end
		end
	end
	local el = H.Weapons.ELEMENTS[H.Weapons.elementFor(base, enchants)] or H.Weapons.ELEMENTS.none
	return parts, { base = base, stars = stars, shiny = shiny, enchants = enchants, element = el }
end

-- (client/UI/ForgeStage builds the same weapon on its anvil) a weapon's visible parts into a model,
-- and the box round some parts: centre, long axis, reach
ItemPreview.build = weaponModel
ItemPreview.shapeOf = shapeOf

-- ── the holder: a framed viewport ──────────────────────────────────────────────────────────
local function holder(parent: Instance?, opts: any, accent: Color3, tagText: string?): (Frame, ViewportFrame)
	local corner = opts.corner or 8
	local f = new("Frame", {
		Name = opts.name or "ItemPreview",
		-- (white under the gradient: a gradient multiplies, and over a dark colour it was black)
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = if opts.frame == false then 1 else 0,
		BorderSizePixel = 0,
		Size = opts.size or UDim2.fromOffset(120, 120),
		Position = opts.position or UDim2.new(),
		AnchorPoint = opts.anchor or Vector2.new(),
		LayoutOrder = opts.order or 0,
		ZIndex = opts.zIndex or 1,
		ClipsDescendants = true,
	}, {
		Kit.corner(corner),
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.panelLo, C.panelLo:Lerp(accent, 0.36)) }),
	})
	local z = (opts.zIndex or 1)
	if opts.frame ~= false then
		Kit.stroke(accent, 1.5, 0.15).Parent = f
		-- a soft glow rising from the floor of the frame
		new("Frame", {
			Name = "Glow",
			BackgroundColor3 = accent,
			BackgroundTransparency = 0.55,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.fromScale(1, 0.55),
			ZIndex = z,
			Parent = f,
		}, {
			new("UIGradient", { Rotation = 270, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }) }),
		})
	end
	local vp = new("ViewportFrame", {
		Name = "View",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Ambient = Color3.fromRGB(150, 156, 176),
		LightColor = Color3.fromRGB(255, 250, 240),
		LightDirection = Vector3.new(-0.5, -1, -0.6),
		ZIndex = z + 1,
		Parent = f,
	})
	if opts.tag ~= false and tagText and tagText ~= "" then
		new("TextLabel", {
			Name = "Tag",
			BackgroundColor3 = C.shade,
			BackgroundTransparency = 0.25,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -4, 0, 4),
			Size = UDim2.fromOffset(0, 16),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = tagText,
			FontFace = F.display,
			TextSize = 12,
			TextColor3 = accent,
			ZIndex = z + 2,
			Parent = f,
		}, { Kit.corner(5), Kit.padding(0, 5, 0, 5) })
	end
	if parent then
		f.Parent = parent
	end
	return f, vp
end

-- where the camera stands for what's in the picture
local function aim(h: any, parts: { BasePart }, fit: number)
	local c, a, r = shapeOf(parts)
	-- the view across the long axis
	local ref = if math.abs(a.Z) < 0.9 then Vector3.new(0, 0, 1) else Vector3.new(1, 0, 0)
	local perp = (ref - a * ref:Dot(a)).Unit
	h.center, h.axis, h.perp, h.side = c, a, perp, a:Cross(perp).Unit
	-- (fit: how far back, against the bounding sphere; a blade across the view can come in close)
	h.dist = r / math.sin(math.rad(h.camera.FieldOfView / 2)) * fit
end

-- a low, long thing (a belt, a strap) in a frame wider than it is high: the camera comes closer, since
-- there is room to the sides. Only for what turns round the world's up; never farther than it stood
local function comeClose(h: any, parts: { BasePart })
	local size = Kit.measure(h.viewport, "AbsoluteSize", Vector2.new(60, 60))
	if size.Y < 2 or size.X / size.Y < 1.25 then
		return
	end
	local wide, high = 0.01, 0.01
	for _, p in parts do
		local cf, s = p.CFrame, p.Size / 2
		for _, x in { -s.X, s.X } do
			for _, y in { -s.Y, s.Y } do
				for _, z in { -s.Z, s.Z } do
					local d = (cf * CFrame.new(x, y, z)).Position - h.center
					wide = math.max(wide, math.sqrt(d.X * d.X + d.Z * d.Z))
					high = math.max(high, math.abs(d.Y))
				end
			end
		end
	end
	local tan = math.tan(math.rad(h.camera.FieldOfView / 2))
	h.dist = math.min(h.dist, math.max(high / (tan * 0.84) + wide * 0.6, wide / (tan * size.X / size.Y * 0.88), wide * 1.8))
end

-- point the camera at what's in the viewport, and start it turning
local function frameUp(f: Frame, vp: ViewportFrame, model: Model, parts: { BasePart }, opts: any, roll: number, fit: number): any
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = vp
	vp.CurrentCamera = cam
	model.Parent = vp
	local h: any = {
		frame = f,
		viewport = vp,
		camera = cam,
		angle = math.rad(-35),
		roll = roll,
		speed = opts.speed or 0.55,
		spin = opts.spin ~= false,
	}
	aim(h, parts, opts.fit or fit)
	place(h)
	function h.setSpin(on: boolean)
		h.spin = on
	end
	function h.destroy()
		h.dead = true
		f:Destroy()
	end
	-- drag to turn it
	if opts.drag then
		vp.Active = true
		local last: Vector3? = nil
		vp.InputBegan:Connect(function(input: InputObject)
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
				h.dragging = true
				last = input.Position
			end
		end)
		vp.InputChanged:Connect(function(input: InputObject)
			if not h.dragging or not last then
				return
			end
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch then
				local dx = input.Position.X - last.X
				last = input.Position
				h.angle -= dx * 0.012
				place(h)
			end
		end)
		vp.InputEnded:Connect(function(input: InputObject)
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
				h.dragging = false
				last = nil
				h.holdUntil = clock + 2.5
			end
		end)
	end
	if h.spin or opts.drag then
		register(h)
	end
	return h
end

-- where there is nothing to turn: the thing's kind as one large mark, in its colour
local function slotMark(f: Instance, icon: string, color: Color3, opts: any)
	pcall(function()
		local Emblem = require(script.Parent:WaitForChild("Emblem") :: any)
		local mark = Emblem.make(icon, 40, color, color:Lerp(Color3.new(1, 1, 1), 0.35))
		mark.Name = "SlotMark"
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
		mark.Position = UDim2.fromScale(0.5, 0.48)
		mark.Size = UDim2.fromScale(0.42, 0.42)
		new("UIAspectRatioConstraint", { AspectRatio = 1, Parent = mark })
		Kit.raise(mark, (opts.zIndex or 1) + 2)
		mark.Parent = f
	end)
end

-- ── the wait for its meshes ─────────────────────────────────────────────────
-- the model stays unseen under its kind's mark until it's whole; `otherwise` is asked once when it
-- won't be (the device can't, or it has waited long enough) and gives the model to show instead
ItemPreview.PATIENCE = 5
local settling: { any } = {}
local settlingRuns = false
local function settled(w: any): boolean
	if w.h.dead or w.vp.Parent == nil or w.f.Parent == nil then
		return true
	end
	if FigureReady.whole(w.model) then
		w.vp.ImageTransparency = 0
		if w.mark then
			w.mark:Destroy()
		end
		return true
	end
	if w.otherwise and (FigureReady.refused("arms") or os.clock() - w.born > ItemPreview.PATIENCE) then
		local other = w.otherwise
		w.otherwise = nil
		local ok, model = pcall(other)
		if ok and model then
			w.model = model
			return settled(w)
		end
	end
	return false
end
-- (one look over those that wait -> how many still do)
function ItemPreview.look(): number
	for i = #settling, 1, -1 do
		local ok, done = pcall(settled, settling[i])
		if not ok or done then
			table.remove(settling, i)
		end
	end
	return #settling
end
local function settle(h: any, f: Frame, vp: ViewportFrame, model: Model, icon: string, color: Color3, opts: any, otherwise: (() -> Model?)?)
	if FigureReady.whole(model) then
		return
	end
	vp.ImageTransparency = 1
	slotMark(f, icon, color, opts)
	table.insert(settling, { h = h, f = f, vp = vp, model = model, born = os.clock(), otherwise = otherwise, mark = f:FindFirstChild("SlotMark") })
	if settlingRuns then
		return
	end
	settlingRuns = true
	task.spawn(function()
		repeat
			task.wait(0.1)
		until ItemPreview.look() == 0
		settlingRuns = false
	end)
end

-- ── the public calls ───────────────────────────────────────────────────────────────────────
function ItemPreview.mark(f: any, vp: any, icon: string, color: Color3, opts: any): any
	vp.Visible = false
	slotMark(f, icon, color, opts)
	local h = { frame = f, viewport = vp, fallback = true }
	function h.setSpin(_on: boolean) end
	function h.destroy()
		f:Destroy()
	end
	return h
end

function ItemPreview.weapon(parent: Instance?, gearId: string, opts: any?): any
	opts = opts or {}
	local model = Instance.new("Model")
	model.Name = "Item"
	local parts, info = weaponModel(model, gearId)
	-- (a list's small picture: the lighter meshes, client/KitDresser)
	local size = opts.size
	if opts.light or (size and size.X.Scale == 0 and size.X.Offset <= 130) then
		model:SetAttribute("SmallPicture", true)
	end
	local rar = ItemPreview.rarity(info and info.stars or 1, info and info.shiny)
	local f, vp = holder(parent, opts, rar.color, rar.label)
	if info then
		-- the element's light, and its colour in the glow
		local el = info.element.color
		local elc = Color3.fromRGB(el[1], el[2], el[3])
		vp.LightColor = Color3.fromRGB(255, 250, 240):Lerp(elc, 0.25)
		vp.Ambient = Color3.fromRGB(140, 146, 168):Lerp(elc, 0.18)
		local glow = f:FindFirstChild("Glow") :: Frame?
		if glow then
			glow.BackgroundColor3 = rar.color:Lerp(elc, if info.shiny then 0.2 else 0.45)
		end
	end
	if #parts == 0 then
		-- (no model: the weapon mark. Never a gem: a blade must not look like a ring)
		warn("[BitLeveling] no model for the weapon " .. tostring(gearId))
		return ItemPreview.mark(f, vp, "slot.weapon", rar.color, opts)
	end
	local h = frameUp(f, vp, model, parts, opts, math.rad(-38), 0.74)
	settle(h, f, vp, model, "slot.weapon", rar.color, opts, function()
		local m = Instance.new("Model")
		m.Name = "Item"
		local ps = weaponModel(m, gearId, true)
		if #ps == 0 then
			return nil
		end
		model:Destroy()
		m.Parent = vp
		aim(h, ps, opts.fit or 0.74)
		place(h)
		return m
	end)
	return h
end

function ItemPreview.gem(parent: Instance?, kind: string, grade: number?, opts: any?): any
	opts = opts or {}
	local g = math.clamp(math.floor(grade or 1), 1, 6)
	local color = opts.tint or ItemPreview.gradeColor(g) -- (a kind of crystal has its own colour)
	local f, vp = holder(parent, opts, color, Theme.rankLetters[g] .. (if kind == "core" then " CORE" elseif kind == "crystal" then " CRYSTAL" else ""))
	vp.LightColor = Color3.fromRGB(255, 250, 240):Lerp(color, 0.2)
	vp.Ambient = Color3.fromRGB(130, 136, 160):Lerp(color, 0.3)
	local model = Instance.new("Model")
	model.Name = "Item"
	local later: string? = nil
	if kind == "core" then
		core(model, color, g)
	elseif kind == "crystal" then
		later = crystal(model, color, g)
	else
		jewel(model, color)
	end
	local function partsIn(m: Model): { BasePart }
		local parts = {}
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(parts, d)
			end
		end
		return parts
	end
	local parts = partsIn(model)
	local h = frameUp(f, vp, model, parts, opts, 0, 1.1)
	-- (a gem stands upright: turn it around the world's up, not its own long way)
	h.axis = Vector3.new(0, 1, 0)
	h.perp = Vector3.new(0, 0.28, 1).Unit
	h.perp = (h.perp - h.axis * h.perp:Dot(h.axis)).Unit
	h.side = h.axis:Cross(h.perp).Unit
	place(h)
	if later then
		table.insert(gems, { h = h, vp = vp, id = later, swap = function()
			local m = Instance.new("Model")
			m.Name = "Item"
			crystal(m, color, g)
			model:Destroy()
			m.Parent = vp
		end })
	end
	return h
end

-- ── wearables (Hunter/Wearables): the piece itself, as the rig draws it ─────────────────────
-- A wearable shows as its accessory (Wearables.visualOf), and the accessory is drawn by the
-- rig's own code: R6Rig.build puts it on a plain figure (Hunter/Accessories' spot, its kit mesh
-- where the place has the kit), and the parts that figure has and a bare one doesn't are the
-- piece. They're lifted off on their own (the figure is changing, and a ring reads better
-- without a hand in it) and set on a little stand. Built once per accessory, then cloned.
local wearMods: any = nil
local function wearHunter(): any
	if wearMods == nil then
		pcall(function()
			local shared = ReplicatedStorage:FindFirstChild("LifeSim")
			local h = shared and shared:FindFirstChild("Hunter")
			if h then
				wearMods = {
					Wearables = require(h:WaitForChild("Wearables") :: any),
					R6Rig = require(h:WaitForChild("R6Rig") :: any),
					GarbSets = require(h:WaitForChild("GarbSets") :: any),
					Accessories = require(h:WaitForChild("Accessories") :: any),
				}
			end
		end)
	end
	return wearMods
end
ItemPreview.wearHunter = wearHunter

ItemPreview.RARITY_COLORS = Theme.rarity
function ItemPreview.rarityColor(rarity: string?): Color3
	return ItemPreview.RARITY_COLORS[rarity or "common"] or ItemPreview.RARITY_COLORS.common
end

-- (not civilian: a civilian hides a combat piece, wings or a war cape; no weapon, no rank, no aura)
local STAND_OPTS = { name = "Stand", npc = true, civilian = false, weapon = false, smooth = false }
local bareNames: { [string]: number }? = nil
local pieceCache: { [string]: any } = {}
local function partsOf(model: Instance): { BasePart }
	local out = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(out, d)
		end
	end
	return out
end
-- boots have no accessory: they show as the pair they put on your feet (Hunter/GarbSets.WORN_BOOTS)
local function shoeOf(w: any): string?
	local M = wearHunter()
	if not w or w.slot ~= "feet" or not (M and M.GarbSets) then
		return nil
	end
	if w.look then
		return nil -- (it has a model of its own)
	end
	return M.GarbSets.WORN_BOOTS[w.id] or "boots"
end
-- the accessory's own parts (a template Model, or nil when the rig can't draw it); "shoes:<id>" is
-- a pair of shoes, "armor:<gear id>" the armour of the Gear page (GarbSets.WORN_ARMOR) as it hangs on nobody
local function pieceOf(accId: string): Model?
	local hit = pieceCache[accId]
	if hit ~= nil then
		return hit or nil
	end
	local M = wearHunter()
	if not M then
		return nil
	end
	pieceCache[accId] = false
	pcall(function()
		if not bareNames then
			local bare = M.R6Rig.build({}, STAND_OPTS)
			local names = {}
			for _, p in partsOf(bare) do
				names[p.Name] = (names[p.Name] or 0) + 1
			end
			bare:Destroy()
			bareNames = names
		end
		local opts = table.clone(STAND_OPTS)
		local shoe = string.match(accId, "^shoes:(.+)$")
		local suit = string.match(accId, "^armor:(.+)$")
		local mesh: { [string]: boolean } = {}
		if suit then
			for _, r in M.GarbSets.WORN_ARMOR[suit].pieces do
				mesh[r[1]] = true
			end
			opts.armorGear = suit
		elseif shoe then
			for _, r in M.GarbSets.shoes(shoe) do
				mesh[r[1]] = true
			end
		else
			opts.accessories = { accId }
		end
		local worn = M.R6Rig.build(if shoe then { shoes = shoe } else {}, opts)
		local seen: { [string]: number } = {}
		local fresh: { BasePart } = {}
		for _, p in partsOf(worn) do
			seen[p.Name] = (seen[p.Name] or 0) + 1
			if shoe or suit then
				if mesh[string.match(tostring(p:GetAttribute("GarbMesh") or ""), "^([%w_]+)%.") or ""] then
					table.insert(fresh, p)
				end
			elseif seen[p.Name] > ((bareNames :: any)[p.Name] or 0) then
				table.insert(fresh, p)
			end
		end
		local piece = Instance.new("Model")
		piece.Name = "Piece"
		local visible = 0
		for _, p in fresh do
			local c = p:Clone()
			for _, d in c:GetDescendants() do
				local cn = d.ClassName
				if d:IsA("BasePart") or cn == "WeldConstraint" or cn == "Weld" or cn == "Motor6D" or cn == "Attachment" then
					d:Destroy()
				end
			end
			c.Anchored = true
			c.CanCollide = false
			c.Parent = piece
			-- (a modelled piece is an unseen part until its mesh is laid on it, which happens once it is
			-- in a picture on the screen: Hunter/Garb. A copy starts undressed.)
			c:SetAttribute("GarbDressed", nil)
			if c.Transparency < 0.99 or c:GetAttribute("GarbMesh") ~= nil then
				visible += 1
			end
		end
		worn:Destroy()
		if visible > 0 then
			pieceCache[accId] = piece
		else
			piece:Destroy()
		end
	end)
	return pieceCache[accId] or nil
end
-- a fresh copy of the piece (a cached template something destroyed is built again)
local function clonePiece(accId: string): Model?
	for _ = 1, 2 do
		local template = pieceOf(accId)
		if not template then
			return nil
		end
		local ok, copy = pcall(function()
			return template:Clone()
		end)
		if ok and copy then
			return copy
		end
		pieceCache[accId] = nil
	end
	return nil
end

-- what you wear, by itself: a fresh Model, or nil where the rig can't draw it (client/ChestShow holds the
-- same one up over the chest it came out of)
function ItemPreview.worn(id: string): Model?
	local M = wearHunter()
	local w = M and M.Wearables.find(id)
	local acc = if M and not w then M.Accessories.find(M.Accessories.GEAR_LOOK[id] or id) else nil
	local suit = if M and not w and not acc then M.GarbSets.WORN_ARMOR[id] else nil
	local accId = nil
	pcall(function()
		local shoe = shoeOf(w)
		accId = if shoe then "shoes:" .. shoe elseif acc then acc.id elseif suit then "armor:" .. id else w and M.Wearables.visualOf(w)
	end)
	local model = accId and clonePiece(accId)
	if model and w and w.slot == "feet" and type(w.color) == "table" then
		for _, p in partsOf(model) do
			if string.match(p.Name, "_trim$") then
				p.Color = Color3.fromRGB(w.color[1], w.color[2], w.color[3])
			end
		end
	end
	return model or nil
end

-- a little round stand under what's on it, its rim in the rarity's colour
local function stand(model: Model, parts: { BasePart }, color: Color3): { BasePart }
	local lo = Vector3.new(math.huge, math.huge, math.huge)
	local hi = Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, p in parts do
		local cf, s = p.CFrame, p.Size / 2
		for _, sx in { -1, 1 } do
			for _, sy in { -1, 1 } do
				for _, sz in { -1, 1 } do
					local v = (cf * CFrame.new(s.X * sx, s.Y * sy, s.Z * sz)).Position
					lo = Vector3.new(math.min(lo.X, v.X), math.min(lo.Y, v.Y), math.min(lo.Z, v.Z))
					hi = Vector3.new(math.max(hi.X, v.X), math.max(hi.Y, v.Y), math.max(hi.Z, v.Z))
				end
			end
		end
	end
	if lo.X == math.huge then
		return {}
	end
	local size = hi - lo
	local d = math.max(size.X, size.Z, size.Y * 0.5) * 1.15 + 0.1
	local th = math.max(0.06, d * 0.09)
	local gap = math.max(0.04, size.Y * 0.08)
	local cx, cz = (lo.X + hi.X) / 2, (lo.Z + hi.Z) / 2
	local y = lo.Y - gap - th / 2
	local turn = CFrame.Angles(0, 0, math.rad(90))
	local out = {
		part(model, "StandTop", Vector3.new(th, d, d), CFrame.new(cx, y, cz) * turn, Color3.fromRGB(46, 50, 64), Enum.Material.SmoothPlastic, "cyl"),
		part(model, "StandRim", Vector3.new(th * 0.4, d * 1.04, d * 1.04), CFrame.new(cx, y + th * 0.32, cz) * turn, color, Enum.Material.Neon, "cyl"),
		part(model, "StandFoot", Vector3.new(th * 1.4, d * 0.7, d * 0.7), CFrame.new(cx, y - th * 1.1, cz) * turn, Color3.fromRGB(30, 33, 44), Enum.Material.SmoothPlastic, "cyl"),
	}
	return out
end

-- a wearable: its piece on a stand in a frame of its rarity's colour; a piece the rig can't draw
-- shows its slot's mark instead (Hunter/Wearables.SLOTS' icon)
local function wornIcon(M: any, w: any, suit: boolean): string
	for _, s in (M and M.Wearables.SLOTS) or {} do
		if w and s.kind == w.slot then
			return if Theme.isHunter() then "slot." .. w.slot else s.icon
		end
	end
	return if not Theme.isHunter() then "misc.star" elseif suit then "slot.armor" else "slot.charm"
end
function ItemPreview.wearable(parent: Instance?, id: string, opts: any?): any
	opts = opts or {}
	local M = wearHunter()
	local w = M and M.Wearables.find(id)
	-- (a charm or a cosmetic accessory, and the Gear page's armour, are drawn the same way)
	local acc = if M and not w then M.Accessories.find(M.Accessories.GEAR_LOOK[id] or id) else nil
	local suit = if M and not w and not acc then M.GarbSets.WORN_ARMOR[id] else nil
	local rarity = w and w.rarity or "common"
	local color = if acc then ItemPreview.gradeColor(string.find("EDCBAS", acc.grade, 1, true)) else ItemPreview.rarityColor(rarity)
	local tagText = if w then (w.gradeLetter or "?") .. " · " .. string.upper(M.Wearables.RARITY_NAMES[rarity] or rarity) else nil
	local f, vp = holder(parent, opts, color, tagText)
	vp.LightColor = Color3.fromRGB(255, 250, 240):Lerp(color, 0.15)
	vp.Ambient = Color3.fromRGB(140, 146, 168):Lerp(color, 0.2)
	local model = ItemPreview.worn(id)
	if not model then
		-- (no piece to show: the slot's mark, large, in the rarity's colour; the empty view hidden)
		vp.Visible = false
		return ItemPreview.mark(f, vp, wornIcon(M, w, suit ~= nil), color, opts)
	end
	model.Name = "Item"
	local parts = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and (d.Transparency < 0.99 or d:GetAttribute("GarbMesh") ~= nil) then
			table.insert(parts, d)
		end
	end
	-- (on a tile of its own the piece fills the picture: no stand under it)
	for _, p in if opts.frame == false then {} else stand(model, parts, color) do
		table.insert(parts, p)
	end
	local h = frameUp(f, vp, model, parts, opts, 0, 0.8)
	-- (it stands on its stand: turn it around the world's up, its front to the camera first)
	h.axis = Vector3.new(0, 1, 0)
	h.perp = Vector3.new(0, 0.3, -1).Unit
	h.perp = (h.perp - h.axis * h.perp:Dot(h.axis)).Unit
	h.side = h.axis:Cross(h.perp).Unit
	comeClose(h, parts)
	place(h)
	settle(h, f, vp, model, wornIcon(M, w, suit ~= nil), color, opts)
	return h
end

-- PICTURES FOR A GRID: ItemPreview.lazy(slot, item, opts) draws the item into `slot` when it is on
-- the screen, one a frame, so a bag of eighty things opens at once and a phone never stalls.
-- One that has gone well off the screen is let go, and drawn again when it's back: only what can be
-- seen costs anything.
local waiting: { any } = {}
local drawnNow: { any } = {}
local filling = false
local function onScreen(f: GuiObject, margin: number?): boolean
	local far = margin or 60
	-- (a size that can't be read is drawn: only one that was read and is nothing waits)
	local a, s = Kit.measure(f, "AbsolutePosition"), Kit.measure(f, "AbsoluteSize", Vector2.new(60, 60))
	if s.X <= 2 then
		return false
	end
	local at = f:FindFirstAncestorWhichIsA("ScrollingFrame")
	while at do
		local p, z = Kit.measure(at, "AbsolutePosition"), Kit.measure(at, "AbsoluteSize", Vector2.new(60, 600))
		if a.Y > p.Y + z.Y + far or a.Y + s.Y < p.Y - far then
			return false
		end
		at = at:FindFirstAncestorWhichIsA("ScrollingFrame")
	end
	return true
end
function ItemPreview.lazy(slot: GuiObject, item: any, opts: any?)
	opts = table.clone(opts or {})
	if opts.light == nil then
		opts.light = opts.spin ~= true -- (a turning one is the big picture of a page)
	end
	table.insert(waiting, { slot = slot, item = item, opts = opts })
	if filling then
		return
	end
	filling = true
	task.spawn(function()
		task.wait()
		local looked = 0
		while #waiting > 0 or #drawnNow > 0 do
			local drew = false
			for i = #waiting, 1, -1 do
				if waiting[i].slot.Parent == nil then
					table.remove(waiting, i)
				end
			end
			for i, w in waiting do
				if onScreen(w.slot) then
					table.remove(waiting, i)
					local ok, h = pcall(ItemPreview.item, w.slot, w.item, w.opts)
					w.handle = if ok and type(h) == "table" then h else nil
					if w.handle then
						table.insert(drawnNow, w)
					end
					drew = true
					break
				end
			end
			if not drew and os.clock() - looked > 0.4 then
				looked = os.clock()
				for i = #drawnNow, 1, -1 do
					local w = drawnNow[i]
					if w.slot.Parent == nil then
						table.remove(drawnNow, i)
					elseif not onScreen(w.slot, 500) then
						table.remove(drawnNow, i)
						pcall(w.handle.destroy)
						w.handle = nil
						table.insert(waiting, w)
					end
				end
			end
			task.wait(if drew then nil else 0.2)
		end
		filling = false
	end)
end

-- what an id is: "weapon", "wearable", or the slot of any other gear ("armor", "charm", "ride")
local function kindOf(id: any): string?
	if type(id) ~= "string" or id == "" then
		return nil
	elseif ItemPreview.weaponId(id) or string.sub(id, 1, 2) == "w_" then
		return "weapon"
	elseif string.sub(id, 1, 3) == "wr_" or string.sub(id, 1, 3) == "jr_" then
		return "wearable"
	end
	local M = wearHunter()
	if M and (M.GarbSets.WORN_ARMOR[id] or M.Accessories.GEAR_LOOK[id] or M.Accessories.find(id)) then
		return "wearable"
	elseif string.sub(id, 1, 7) == "gw_ride" then
		return "ride"
	elseif string.sub(id, 1, 6) == "vault_" or (string.sub(id, 1, 3) == "gw_" and not string.find(id, "pendant") and not string.find(id, "charm")) then
		return "armor"
	end
	return nil
end

-- has it a picture of its own? (a list asks before it makes room for one)
function ItemPreview.has(id: any): boolean
	local is = kindOf(id)
	return is == "weapon" or is == "wearable"
end

-- (what an id says it is comes before the word beside it: a weapon handed in as "gear", or as an
-- item's name in a list, is still a weapon)
function ItemPreview.item(parent: Instance?, item: any, opts: any?): any
	local it = if type(item) == "table" then item else { id = item }
	local kind = it.kind or it.k
	local grade = it.grade or it.g
	if kind == "crystal" or kind == "c" or kind == "core" or kind == "k" then
		return ItemPreview.gem(parent, if kind == "core" or kind == "k" then "core" else "crystal", grade, opts)
	end
	for _, id in { it.gearId or false, it.gear or false, it.id or false, it.item or false, it.base or false, it.g or false } do
		local is = kindOf(id)
		if is == "weapon" then
			return ItemPreview.weapon(parent, id, opts)
		elseif is == "wearable" then
			return ItemPreview.wearable(parent, id, opts)
		elseif is and Theme.isHunter() then
			local o = opts or {}
			local color = ItemPreview.gradeColor(tonumber(grade))
			local f, vp = holder(parent, o, color, nil)
			return ItemPreview.mark(f, vp, if is == "ride" then "act.bike" else "slot." .. is, color, o)
		end
	end
	if kind == "weapon" or kind == "w" then
		return ItemPreview.weapon(parent, tostring(it.id or it.item or ""), opts)
	elseif (kind == "accessory" or kind == "a" or kind == "wearable") and type(it.id or it.g) == "string" then
		return ItemPreview.wearable(parent, it.id or it.g, opts)
	end
	return ItemPreview.gem(parent, "accessory", tonumber(grade) or 1, opts)
end

-- (for tests and the screen rig: how many previews are turning)
function ItemPreview.liveCount(): number
	local n = 0
	for _, h in live do
		if not h.dead and h.frame.Parent ~= nil then
			n += 1
		end
	end
	return n
end

return ItemPreview
