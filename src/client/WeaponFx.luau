--[[
	WEAPON EFFECTS, CLIENT SIDE (BitLeveling): what a weapon does when it swings, hits and comes
	out, drawn for its family and coloured by its element. The weapon itself (and its ambient
	particles, light and its swing Trail) is built by Hunter/WeaponModels on the rig, which also
	stamps the rig with attributes this module reads:
		WeaponBase, WeaponFamily, WeaponElement, WeaponStars, WeaponShiny, WeaponClass,
		WeaponGrade, WeaponStyle
	and, on an enchanted weapon (Hunter/WeaponModels.enchant): WeaponEnchant (the strongest
	enchant's key), WeaponEnchantColor, WeaponEnchantLevel (its levels together). An Infusion has
	already turned WeaponElement to its element, so the swing and the hits follow it; the swing
	also leaves a streak and motes in the enchant's colour, more the more levels it carries.

	API
		WeaponFx.swing(model: Model, opts: SwingOpts?)
			Turns the weapon's Trail(s) ("WeaponTrail") on for the swing, and draws the swing
			for the family's style (Weapons.FAMILIES[f].fx, stamped as WeaponStyle):
				slash   blades, axes, scythes, glaives: a crescent arc
				smash   hammers, maces, flails, greataxes: a shockwave ring, cracks, dust
				thrust  spears, tridents, lances, rapiers, sai: a straight streak and a ring
				shot    bows, longbows, crossbows, arbalests: a projectile streak (a bolt)
				throw   javelins, throwing knives, chakrams: thrown projectiles
				spell   staves, wands, foci, grimoires, tablets: a rune circle and a bolt
				gust    war fans: a fan of wind streaks
				heal    lanterns, thuribles, bells, rods, scepters, crescents: a halo and motes
				punch   gauntlets, claws, katars: a shock ring (claw marks for claws/katars)
				lash    whips, chain-blades, kusarigama: a lash snaking out
				bash    shields: a wall of light pushed forward
			opts (all optional):
				direction: Vector3   where the swing goes (default: the rig's facing)
				origin: Vector3      where it starts (default: the rig's root)
				target: Vector3      a point to aim at (shots, throws and spells fly to it)
				reach: number        how far it reaches (default: the style's own)
				power: number        the weapon's power (Weapons.power): bigger and brighter
				duration: number     how long the trail stays on (default: the style's own)
				parent: Instance     where the effect parts go (default: Workspace.WeaponFx)
		WeaponFx.hit(position: Vector3, element: string?, power: number?, opts: { parent: Instance? }?)
			An impact burst for the element: fire (a fireball and embers), frost (ice shards and
			mist), lightning (bolts from above), venom (a splash and bubbles), void (an implosion),
			holy (a pillar of light), wind (a swirl), earth (rocks and dust), none (sparks).
		WeaponFx.equip(model: Model, opts: { parent: Instance? }?)
			A short flash over the weapon when it appears, a ring at the hand, a burst.
		Sounds (client/WorldSfx, where it happens): swing plays the family's own swing (a blade's
		swish, a greataxe's heavy whoosh, a bow's draw and release, a whip's crack...), hit plays
		the element's impact (and the family's blow when opts.family is given), equip the draw.
		opts.sound = false keeps any of them quiet.
		WeaponFx.familyOf(model): string?      WeaponFx.elementOf(model): string ("none" if unset)
		WeaponFx.styleOf(model): string        WeaponFx.colorOf(element, shade?): Color3
		WeaponFx.trails(model): { Trail }      WeaponFx.STYLES: { string }
		WeaponFx.parent                        set to put every effect under one Instance
		opts.me, opts.heavy, opts.combo, opts.hit (swing; hit takes me, heavy, crit, dir): it's
		your own blow: the camera answers it (a shake and a punch by its weight) and a heavy
		blow, a chain's last or a crit that lands holds for a few frames (hit-stop)
	How it looks (client/CombatFx draws the layers, in Roblox's own textures until the generated
	ones are published): a slash is a crescent of light that draws itself across the swing with a
	white-hot edge; a smash a flat shockwave, dust thrown out and cracks; a thrust a streak and an
	air-ring; shots and throws fly with tapered trails and land as a blow; a spell opens a rune
	circle (the generated magic circle once published) and looses an orb; claws rake three lines.
	The weapon's own Trail is tuned for the swing (tapered, brighter, the generated trail texture
	once published). Every hit is layered: flare, core over a dark backing, hit-spark, streaks,
	falling sparks, a ring, smoke on a heavy one, the element's flourish, a light.
	Everything is client-only: anchored (or welded to the weapon), non-colliding, non-querying
	parts handed to Debris, or borrowed from CombatFx's pools and given back. A swing costs 0 to 20
	parts of its own.
]]

local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatFx = require(script.Parent:WaitForChild("CombatFx"))
local Shipped = require(script.Parent:WaitForChild("FxShipped"))

local WeaponFx = {}
local Watch = require(script.Parent:WaitForChild("FxWatch"))
WeaponFx.parent = nil :: Instance?
WeaponFx.STYLES = { "slash", "smash", "thrust", "shot", "throw", "spell", "gust", "heal", "punch", "lash", "bash" }

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE_TEX = "rbxasset://textures/particles/fire_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local GOLD = Color3.fromRGB(255, 214, 110)

-- the element palette comes from Hunter/Weapons (loaded on first use); this is its fallback
local FALLBACK = {
	none = { { 120, 175, 255 }, { 60, 110, 220 }, { 220, 236, 255 } },
	fire = { { 255, 120, 40 }, { 200, 40, 20 }, { 255, 220, 130 } },
	frost = { { 150, 220, 255 }, { 70, 140, 230 }, { 235, 250, 255 } },
	lightning = { { 255, 232, 90 }, { 120, 150, 255 }, { 255, 255, 230 } },
	venom = { { 120, 230, 80 }, { 40, 130, 50 }, { 210, 255, 170 } },
	void = { { 150, 80, 240 }, { 40, 10, 80 }, { 220, 190, 255 } },
	holy = { { 255, 236, 170 }, { 255, 190, 90 }, { 255, 252, 235 } },
	wind = { { 150, 255, 200 }, { 60, 190, 150 }, { 230, 255, 245 } },
	earth = { { 214, 160, 80 }, { 120, 80, 40 }, { 255, 220, 160 } },
}
local FALLBACK_STYLE = {
	sword = "slash", katana = "slash", odachi = "slash", twinswords = "slash", greatsword = "slash", cleaver = "slash", scythe = "slash",
	axe = "slash", axes = "slash", halberd = "slash", glaive = "slash", dagger = "slash", daggers = "slash",
	greataxe = "smash", warhammer = "smash", hammer = "smash", mace = "smash", flail = "smash",
	spear = "thrust", trident = "thrust", lance = "thrust", rapier = "thrust", sai = "thrust",
	bow = "shot", longbow = "shot", crossbow = "shot", arbalest = "shot",
	javelin = "throw", kunai = "throw", chakram = "throw",
	staff = "spell", wand = "spell", orb = "spell", crystal = "spell", tome = "spell", codex = "spell", tablet = "spell",
	warfan = "gust", censer = "heal", thurible = "heal", bell = "heal", rod = "heal", scepter = "heal", crescent = "heal",
	gauntlets = "punch", claws = "punch", katar = "punch", whip = "lash", chainblade = "lash", kusarigama = "lash",
	shield = "bash", buckler = "bash", towershield = "bash",
}

-- (sounds) client/WorldSfx, loaded on first use; quiet if it isn't there
local worldSfxModule: any = nil
local function sfx(fn: string, ...: any)
	if worldSfxModule == nil then
		worldSfxModule = false
		pcall(function()
			local m = (script :: any).Parent:FindFirstChild("WorldSfx")
			if m then
				worldSfxModule = require(m :: any)
			end
		end)
	end
	if worldSfxModule then
		pcall(worldSfxModule[fn], ...)
	end
end

local weaponsModule: any = nil
local function weapons(): any?
	if weaponsModule == nil then
		local ok, mod = pcall(function()
			local shared = ReplicatedStorage:WaitForChild("LifeSim", 5)
			local hunter = shared and shared:WaitForChild("Hunter", 5)
			local m = hunter and hunter:WaitForChild("Weapons", 5)
			return if m then require(m :: any) else nil
		end)
		weaponsModule = if ok and type(mod) == "table" then mod else false
	end
	return if weaponsModule then weaponsModule else nil
end

-- every part the weapon is drawn with (Hunter/WeaponModels.pieces)
local modelsModule: any = nil
local function weaponPieces(model: Model): { BasePart }
	if modelsModule == nil then
		local ok, mod = pcall(function()
			local shared = ReplicatedStorage:FindFirstChild("LifeSim")
			return require((shared :: any).Hunter.WeaponModels)
		end)
		modelsModule = if ok and type(mod) == "table" then mod else false
	end
	local out = {}
	if modelsModule then
		out = modelsModule.pieces(model)
	else
		for _, d in model:GetChildren() do
			if d:IsA("BasePart") and string.sub(d.Name, 1, 6) == "Weapon" then
				table.insert(out, d)
			end
		end
	end
	return out
end

local function rgb(t: { number }): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end

-- an element's colours: color (the glow), deep, light
local function palette(element: string?): { color: Color3, deep: Color3, light: Color3 }
	local key = element or "none"
	local W = weapons()
	local e = W and W.ELEMENTS and W.ELEMENTS[key]
	if e then
		return { color = rgb(e.color), deep = rgb(e.deep), light = rgb(e.light) }
	end
	local f = FALLBACK[key] or FALLBACK.none
	return { color = rgb(f[1]), deep = rgb(f[2]), light = rgb(f[3]) }
end

function WeaponFx.colorOf(element: string?, shade: string?): Color3
	local p: any = palette(element)
	return p[shade or "color"] or p.color
end

function WeaponFx.familyOf(model: Instance): string?
	local f = model:GetAttribute("WeaponFamily")
	return if type(f) == "string" then f else nil
end

function WeaponFx.elementOf(model: Instance): string
	local e = model:GetAttribute("WeaponElement")
	return if type(e) == "string" and FALLBACK[e] then e else "none"
end

function WeaponFx.styleOf(model: Instance): string
	local s = model:GetAttribute("WeaponStyle")
	if type(s) == "string" and table.find(WeaponFx.STYLES, s) then
		return s
	end
	local fam = WeaponFx.familyOf(model)
	local W = weapons()
	local def = fam and W and W.FAMILIES and W.FAMILIES[fam]
	if def and def.fx then
		return def.fx
	end
	return (fam and FALLBACK_STYLE[fam]) or "slash"
end

-- A weapon's trail comes from its whole blade (Hunter/WeaponModels: tip to root), and one with no picture
-- of its own is then a bare sheet as wide as the blade is long, behind every swing. Its edge is enough:
-- the last bit before the tip (the swing's shape is client/BlowFx's crescent)
local EDGE = 0.9
local function narrow(t: Trail)
	if t:GetAttribute("EdgeOnly") then
		return
	end
	t:SetAttribute("EdgeOnly", true)
	pcall(function()
		local a, b = t.Attachment0 :: Attachment, t.Attachment1 :: Attachment
		local wide = (b.Position - a.Position).Magnitude
		if a.Parent == b.Parent and wide > EDGE then
			local near = Instance.new("Attachment")
			near.Name = "TrailNear"
			near.CFrame = CFrame.new(a.Position:Lerp(b.Position, EDGE / wide))
			near.Parent = a.Parent
			t.Attachment1 = near
		end
	end)
end
function WeaponFx.trails(model: Instance): { Trail }
	local out = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Trail") and d.Name == "WeaponTrail" then
			narrow(d)
			table.insert(out, d)
		end
	end
	return out
end

-- ── helpers ────────────────────────────────────────────────────────────────
local function folder(opts: any?): Instance
	local p = (opts and opts.parent) or WeaponFx.parent
	if p then
		return p
	end
	local f = Workspace:FindFirstChild("WeaponFx")
	if not f then
		f = Instance.new("Folder")
		f.Name = "WeaponFx"
		f.Parent = Workspace
	end
	return f :: Instance
end

-- a CFrame at `from` whose -Z looks at `to`
local function aim(from: Vector3, to: Vector3): CFrame
	local d = to - from
	if d.Magnitude < 1e-4 then
		return CFrame.new(from)
	end
	local look = d.Unit
	local up = if math.abs(look.Y) > 0.99 then Vector3.new(1, 0, 0) else Vector3.new(0, 1, 0)
	local right = look:Cross(up).Unit
	local up2 = right:Cross(look)
	return CFrame.new(from.X, from.Y, from.Z, right.X, up2.X, -look.X, right.Y, up2.Y, -look.Y, right.Z, up2.Z, -look.Z)
end

local function part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, transparency: number?, shape: Enum.PartType?, material: Enum.Material?): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.Neon
	p.Transparency = transparency or 0
	p.Name = "Fx"
	p.Parent = parent
	Shipped.wear(p)
	return p
end

local function tween(inst: Instance, t: number, goals: any, delay: number?, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local tw = TweenService:Create(inst, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, 0, false, delay or 0), goals)
	tw:Play()
	return tw
end

-- fade a part out (growing or shrinking to `size`), then remove it
local function fade(p: BasePart, t: number, size: Vector3?, delay: number?, cf: CFrame?)
	local goals: any = { Transparency = 1 }
	if size then
		goals.Size = size
	end
	if cf then
		goals.CFrame = cf
	end
	tween(p, t, goals, delay)
	Debris:AddItem(p, t + (delay or 0) + 0.15)
end

local function scaleOf(power: number?): number
	return math.clamp(0.85 + (power or 3) / 20, 0.85, 2.6)
end
-- how heavy a blow of this power reads (CombatFx's weight: 0 light .. 3 a finisher)
local function weightOf(power: number?): number
	return math.clamp(0.6 + (power or 3) / 16, 0.4, 2.6)
end

-- an element of the weapons' list in CombatFx's words
local function fxElement(element: string?): string
	return if element == nil or element == "none" then "physical" else element
end

-- the element's particles at a point (CombatFx's pooled banks)
local function burst(_parent: Instance, at: Vector3, element: string?, n: number, scale: number, color: Color3?)
	local el = fxElement(element)
	local pal = palette(element)
	local c = color or pal.color
	local k = CombatFx.share(at)
	if el == "fire" then
		CombatFx.puff("embers", at, n, c, scale, k)
		CombatFx.puff("flame", at, math.ceil(n / 3), c, scale * 0.8, k)
	elseif el == "frost" then
		CombatFx.puff("flakes", at, n, pal.light, scale, k)
		CombatFx.puff("shards", at, math.ceil(n / 2), pal.light, scale * 0.8, k)
	elseif el == "venom" then
		CombatFx.puff("bubbles", at, n, c, scale, k)
	elseif el == "void" then
		CombatFx.puff("inward", CFrame.new(at), n, c, scale, k)
	elseif el == "holy" then
		CombatFx.puff("motes", at, n, pal.light, scale, k)
	elseif el == "earth" then
		CombatFx.puff("dust", at, math.ceil(n / 2), Color3.fromRGB(160, 140, 116), scale, k)
	elseif el == "wind" then
		CombatFx.puff("streaks", at, n, pal.light, scale * 0.6, k)
	elseif el == "lightning" then
		CombatFx.puff("streaks", at, n, pal.light, scale * 0.8, k)
	else
		CombatFx.puff("sparks", at, n, pal.light, scale * 0.8, k)
	end
end

-- a ring of short bars in `cf`'s X-Z plane (around its Y axis) growing from r0 to r1
local function hoop(parent: Instance, cf: CFrame, r0: number, r1: number, n: number, thick: number, color: Color3, t: number, transparency: number?)
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		local seg0, seg1 = 2 * math.pi * r0 / n * 1.1, 2 * math.pi * r1 / n * 1.1
		local p = part(parent, Vector3.new(seg0, thick, thick), cf * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -r0), color, transparency or 0.1)
		fade(p, t, Vector3.new(seg1, thick * 0.4, thick * 0.4), nil, cf * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -r1))
	end
end

-- a straight streak of light from a to b, as a part (thin lashes, claw marks)
local function streak(parent: Instance, a: Vector3, b: Vector3, width: number, color: Color3, t: number, transparency: number?, delay: number?): BasePart?
	local len = (b - a).Magnitude
	if len < 0.05 then
		return nil
	end
	local cf = aim((a + b) / 2, b)
	local p = part(parent, Vector3.new(width, width, len), cf, color, transparency or 0.1)
	fade(p, t, Vector3.new(width * 0.2, width * 0.2, len * 1.1), delay)
	return p
end

-- ── where the rig and its weapon are ───────────────────────────────────────
local function rootOf(model: Instance): CFrame
	local r = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso")
	if r and r:IsA("BasePart") then
		return r.CFrame
	end
	if model:IsA("Model") and model.PrimaryPart then
		return model.PrimaryPart.CFrame
	end
	return CFrame.new()
end
local function attachmentPos(a: Attachment): Vector3
	local p = a.Parent
	if p and p:IsA("BasePart") then
		return (p.CFrame * a.CFrame).Position
	end
	return Vector3.zero
end
-- the tip of the weapon (TrailTop), the base (TrailBottom), and where it glows (its aura)
local function weaponPoints(model: Instance): (Vector3?, Vector3?, Vector3?)
	local tip, base, focus, mark
	for _, d in model:GetDescendants() do
		if d:IsA("Attachment") then
			if (d.Name == "Muzzle" or d.Name == "Focus") and not mark then
				mark = attachmentPos(d) -- (Hunter/WeaponKit: the arrow's point, or the caster's light)
			elseif d.Name == "TrailTop" and not tip then
				tip = attachmentPos(d)
			elseif d.Name == "TrailBottom" and not base then
				base = attachmentPos(d)
			end
		elseif d:IsA("ParticleEmitter") and d.Name == "WeaponAura" and not focus then
			local p = d.Parent
			if p and p:IsA("BasePart") then
				focus = p.CFrame.Position
			end
		end
	end
	return tip, base, mark or focus or tip
end

-- where what it looses leaves it: a bow's arrow point, a caster's light, else the weapon's end
function WeaponFx.muzzleOf(model: Instance): Vector3?
	local own, tip = nil, nil
	for _, d in model:GetDescendants() do
		if d:IsA("Attachment") then
			if d.Name == "Muzzle" or (d.Name == "Focus" and not own) then
				own = attachmentPos(d)
				if d.Name == "Muzzle" then
					break
				end
			elseif d.Name == "TrailTop" and not tip then
				tip = attachmentPos(d)
			end
		end
	end
	return own or tip
end
-- where a shot is drawn from: the weapon's muzzle (or its head), when it is in the hand and near
-- where the server says the shooter stands; else nil (from the body, as told)
function WeaponFx.shotFrom(model: Instance, from: Vector3): Vector3?
	if model:GetAttribute("Sheathed") then
		return nil
	end
	local p = WeaponFx.muzzleOf(model)
	return if p and (p - from).Magnitude < 9 then p else nil
end

-- the weapon's own Trail, tuned for a swing once: a tapered, brighter ribbon (with the
-- generated trail texture once it's published), lasting long enough to read as an arc
local function tuneTrail(t: Trail)
	if t:GetAttribute("FxTuned") then
		return
	end
	t:SetAttribute("FxTuned", true)
	pcall(function()
		local alpha = math.clamp(t.Transparency.Keypoints[1].Value, 0, 0.7)
    t.Lifetime=.105
		t.LightEmission = 1
		t.Brightness = 2.2
		t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, alpha * 0.5), NumberSequenceKeypoint.new(0.2, alpha), NumberSequenceKeypoint.new(0.75, math.min(1, alpha + 0.45)), NumberSequenceKeypoint.new(1, 1) })
		t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 0.7), NumberSequenceKeypoint.new(1, 0.15) })
		local tex = CombatFx.tex("trail")
		if tex and CombatFx.has("trail") then
			t.Texture = tex
			t.TextureMode = Enum.TextureMode.Stretch
		end
	end)
end
-- is this model's weapon still out and its Hunter still standing (a trail ends with either)
local function stillOut(model: Instance): boolean
	if model.Parent == nil or model:GetAttribute("Sheathed") or model:GetAttribute("WeaponFamily") == nil then
		return false
	end
	local h = model:FindFirstChildOfClass("Humanoid")
	return not (h and h.MaxHealth > 0 and h.Health <= 0)
end
WeaponFx.stillOut = stillOut
local function trailsOn(model: Instance, duration: number, color: ColorSequence?)
	local list = WeaponFx.trails(model)
	if #list == 0 then
		return
	end
	local n = ((model:GetAttribute("WeaponFxSwing") or 0) :: number) + 1
	model:SetAttribute("WeaponFxSwing", n)
	for _, t in list do
		tuneTrail(t)
		if color then
			-- (v-flash) an enchant runs its colour down the trail
			pcall(function()
				t.Color = color
			end)
		end
		-- (nothing left between where the last swing ended and where this one starts)
		pcall(function()
			t:Clear()
		end)
		t.Enabled = true
	end
	local function off(clear: boolean)
		-- (the weapon may be gone by now)
		pcall(function()
			if model:GetAttribute("WeaponFxSwing") == n then
				for _, t in list do
					t.Enabled = false
					if clear then
						t:Clear()
					end
				end
			end
		end)
	end
	-- (off when the swing is done; at once, and wiped, when the weapon is put away, its Hunter falls,
	-- or the body is moved somewhere else: a Gate, a respawn. A trail would be drawn all the way there)
	local at, cut = rootOf(model).Position, false
	CombatFx.animate(duration, function()
		if cut then
			return
		end
		local now = rootOf(model).Position
		if not stillOut(model) or (now - at).Magnitude > 12 then
			cut = true
			off(true)
		end
		at = now
	end, function()
		if not cut then
			off(false)
		end
	end)
	-- (and whatever becomes of that clock, never longer than this)
	Watch.after(duration + 0.35, function()
		off(false)
	end)
end

-- (v-boost) a textured trail along the weapon's tip (TrailTop) over its own Trail, when the
-- effect textures were built on this client (client/FxTextures): each style's own (a blade a
-- run of streaks lined up with the cut, a heavy weapon embers that fall, a spell glows, a fist
-- sparks), in the enchant's colour (or the shine's gold, or the element's), hotter with the
-- stars; a Shiny drops gold star glints along it too
local SPRITE_TRAIL = {
	slash = { tex = "streak", size = 1.1, aspect = 0.32, align = true, velScale = 0.02, life = 0.16, every = 0.014 },
	smash = { tex = "ember", size = 0.55, shrink = 0.4, life = 0.4, every = 0.022, fall = true },
	thrust = { tex = "streak", size = 1.4, aspect = 0.2, align = true, velScale = 0.02, life = 0.13, every = 0.012 },
	shot = { tex = "streak", size = 0.8, aspect = 0.2, shrink = 0.6, align = true, velScale = 0.02, life = 0.12, every = 0.014, alpha = 0.6 },
	throw = { tex = "dot", size = 0.45, life = 0.2, every = 0.03 },
	spell = { tex = "streak", size = 1.5, aspect = 0.36, shrink = 0.7, align = true, velScale = 0.02, life = 0.2, every = 0.014 },
	gust = { tex = "streak", size = 1.7, aspect = 0.42, shrink = 0.7, align = true, velScale = 0.02, life = 0.24, every = 0.014, alpha = 0.55 },
	heal = { tex = "streak", size = 1.3, aspect = 0.32, shrink = 0.7, align = true, velScale = 0.02, life = 0.26, every = 0.014, alpha = 0.8 },
	punch = { tex = "spark", size = 0.8, life = 0.12, every = 0.02, spin = 300 },
	lash = { tex = "streak", size = 0.9, aspect = 0.3, align = true, velScale = 0.02, life = 0.2, every = 0.012 },
	bash = { tex = "glow", size = 1.2, life = 0.2, every = 0.025 },
}
WeaponFx.SPRITE_TRAIL = SPRITE_TRAIL
-- the weapon draws its light for a moment though it strikes nothing (a dodge: client/FightShow)
function WeaponFx.glint(model: Instance, seconds: number)
	trailsOn(model, math.clamp(seconds, 0.05, 0.6), nil)
end
local function tipsOf(model: Instance): { Attachment }
	local out = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Attachment") and d.Name == "TrailTop" then
			table.insert(out, d)
		end
	end
	return out
end
local function spriteTrailOn(model: Instance, style: string, duration: number, color: Color3, stars: number, shiny: boolean): boolean
	if not CombatFx.spriteTrail then
		return false
	end
	-- (a pair trails from both; the next blow of a flurry ends the last one's)
	local ok = false
	local mine = model:GetAttribute("WeaponFxSwing")
	for i, att in tipsOf(model) do
		if i > 2 then
			break
		end
		local function posOf(): Vector3?
			return if att.Parent and att.Parent:IsA("BasePart") and stillOut(model) and model:GetAttribute("WeaponFxSwing") == mine then attachmentPos(att) else nil
		end
		local o = table.clone(SPRITE_TRAIL[style] or SPRITE_TRAIL.slash)
		o.bright = 2 + 0.45 * stars
		ok = CombatFx.spriteTrail(posOf, color, duration, o) or ok
		if ok and shiny and i == 1 then
			CombatFx.spriteTrail(posOf, GOLD, duration, { tex = "star", size = 0.7, shrink = 0.1, life = 0.35, every = 0.05, spin = 260, bright = 3 })
		end
	end
	return ok
end
WeaponFx.spriteTrailOn = spriteTrailOn

-- ── the styles ─────────────────────────────────────────────────────────────
-- s: { parent, root (CFrame), origin, dir, right, up, target, reach, scale, element, pal,
--      stars, shiny, family, tip, base, focus, heavy, combo }
local STYLE = {}

-- a crescent of light across the front, tilted (each blow of a chain the other way), drawing
-- itself across with a white-hot edge; a heavy one adds a second, wider arc behind it
STYLE.slash = function(s)
	local center = s.origin + s.up * 0.6
	-- (v-flash) 1 a diagonal, 2 the backhand, 3 rising near upright, 4 the finisher flat across
	local step = s.step
	local tiltDeg = if step == 1 then 30 elseif step == 2 then -30 elseif step == 3 then 72 elseif step == 4 then 89 else (if math.random() < 0.5 then -28 else 28)
	if s.family=="katana" then tiltDeg=if (step or 1)%2==1 then 12 else -18
    elseif s.family=="odachi" or s.family=="greatsword" then tiltDeg=if s.heavy then 86 else 51
    elseif s.family=="scythe" then tiltDeg=-9 end
    local basis = aim(center, center + s.dir) * CFrame.Angles(0, 0, math.rad(tiltDeg))
	local r = s.reach
	local width = (0.7 + 0.25 * s.stars) * s.scale * (if s.heavy then 1.4 else 1)
	local color = if s.shiny then GOLD:Lerp(s.pal.color, 0.35) else s.pal.color
	if s.family=="twinswords" then
        CombatFx.slashArc(aim(center,center+s.dir)*CFrame.Angles(0,0,math.rad(-tiltDeg+8)),{radius=r*.94,span=130,width=width*.57,color=s.pal.light,core=color,dur=.23,sweep=.12,plane=false,follow=s.follow})
    elseif s.family=="katana" or s.family=="odachi" then
        local contact=center+s.dir*r*.72
        CombatFx.streak(contact-basis.RightVector*r*.62,contact+basis.RightVector*r*.62,s.pal.light,.095,.18)
    end
	s.basis, s.span, s.width = basis, if s.fin then 135 elseif s.heavy then 200 else 160, width
	CombatFx.slashArc(basis * CFrame.new(0, 0, 0.6), { radius = r, span = if s.fin then 135 elseif s.heavy then 200 else 160, width = width * (if s.fin then 1.3 else 1), color = color, core = s.pal.light:Lerp(Color3.new(1, 1, 1), 0.6), follow=s.follow, plane=false, dur=if s.fin then .21 else .15, sweep = if s.fin then 0.1 else 0.06 })
	if s.fin then
        local contact=s.origin+s.dir*math.min(4,r)-s.up*2.75
        CombatFx.shockRing(contact,color,r*.88,{r0=.45,dur=.21,width=.21,thick=.05})
	end
	if s.heavy then
		CombatFx.slashArc(basis * CFrame.Angles(0, 0, math.rad(if tiltDeg > 0 then -14 else 14)) * CFrame.new(0, -0.3, 0.9), { radius = r * 0.82, span = 140, width = width * 0.55, color = s.pal.deep:Lerp(color, 0.5), core = color, dur = 0.26, sweep = 0.08 })
	end
	local tipAt = (basis * CFrame.Angles(0, -math.rad(80), 0) * CFrame.new(0, 0, -r)).Position
	CombatFx.puff("jet", CFrame.lookAt(tipAt, tipAt + s.right), 4 + s.stars * 2, color, 0.6 * s.scale)
	burst(s.parent, tipAt, s.element, 4 + s.stars * 2, s.scale * 0.8)
end

-- a shockwave on the ground in front: a flash, a ring and its dust running out, cracks
STYLE.smash = function(s)
	local ground = s.root.Position.Y - 2.9
	local at = s.origin + s.dir * s.reach * 0.75
	local spot = Vector3.new(at.X, ground + 0.1, at.Z)
	local R = (2.8 + s.stars * 0.8) * s.scale * (if s.heavy then 1.35 else 1)
	CombatFx.groundRing(spot, s.pal.color, R, { dust = true })
	CombatFx.impact(spot + Vector3.new(0, 0.8, 0), { color = s.pal.color, element = fxElement(s.element), weight = if s.heavy then 2 else 1, noFlourish = true })
	CombatFx.dust(spot, 1.2 * s.scale, 8)
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2 + math.random() * 0.6
		local len = (1.6 + math.random() * 1.6) * s.scale
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		-- (a crack: a splinter lying on its side, so it runs out to a point)
		local c = part(s.parent, Vector3.new(0.05, 0.2, len), aim(spot + dir * len / 2, spot + dir * len) * CFrame.Angles(0, 0, math.pi / 2), s.pal.deep:Lerp(Color3.new(0, 0, 0), 0.55), 0, Enum.PartType.Wedge, Enum.Material.Slate)
		local glow = part(s.parent, Vector3.new(0.07, 0.06, len * 0.9), aim(spot + dir * len / 2 + Vector3.new(0, 0.01, 0), spot + dir * len), s.pal.color, 0.1)
		fade(c, 1.1, nil, 0.5)
		fade(glow, 0.6, nil, 0.05)
	end
	if s.element == "earth" or s.heavy then
		CombatFx.debris(spot, if s.heavy then 6 else 4, Color3.fromRGB(110, 96, 80), 3 * s.scale, 0.55 * s.scale)
	end
	burst(s.parent, spot + Vector3.new(0, 0.5, 0), s.element, 6 + s.stars * 3, s.scale)
end

-- a streak of light out of the point and an air-ring where it ends
STYLE.thrust = function(s)
	local from = s.origin + s.up * 0.4 + s.dir * 1.6
	local to = from + s.dir * s.reach
	local color = if s.shiny then GOLD else s.pal.color
	CombatFx.streak(from, to, color, (0.45 + 0.1 * s.stars) * s.scale, 0.24)
	for _, off in { s.right * 0.5 + s.up * 0.3, -s.right * 0.45 - s.up * 0.25 } do
		CombatFx.streak(from + off * s.scale, to + off * s.scale - s.dir * 1.5, s.pal.light, 0.14 * s.scale, 0.18)
	end
	CombatFx.emitAt("ring", CFrame.new(to), 1, color, 0.8 * s.scale)
	CombatFx.puff("jet", CFrame.lookAt(to, to + s.dir), 6 + s.stars * 2, color, 0.7 * s.scale)
	burst(s.parent, to, s.element, 4 + s.stars * 2, s.scale)
end

-- a projectile from the weapon to the target: a glowing bolt with a tapered trail, a burst
-- where it lands
local function projectile(s, from: Vector3, to: Vector3, size: Vector3, speed: number, spin: boolean?, shape: Enum.PartType?)
	local cf = aim(from, to)
	local bolt = part(s.parent, size, cf, s.pal.light, 0, shape)
	local L = math.max(size.X, size.Y, size.Z)
	local a0 = Instance.new("Attachment")
	a0.CFrame = CFrame.new(0, L * 0.22, size.Z * 0.5)
	a0.Parent = bolt
	local a1 = Instance.new("Attachment")
	a1.CFrame = CFrame.new(0, -L * 0.22, size.Z * 0.5)
	a1.Parent = bolt
	local tr = Instance.new("Trail")
	tr.Attachment0 = a0
	tr.Attachment1 = a1
	tr.Lifetime = 0.16 + s.stars * 0.05
	tr.LightEmission = 1
	tr.LightInfluence = 0
	tr.Brightness = 2.5
	tr.FaceCamera = true
	tr.MinLength = 0.05
	tr.Color = ColorSequence.new(if s.shiny then GOLD else Color3.new(1, 1, 1):Lerp(s.pal.light, 0.5), s.pal.color)
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
	local trailTex = CombatFx.tex("trail")
	if trailTex and CombatFx.has("trail") then
		tr.Texture = trailTex
	else
		CombatFx.softTrail(tr)
	end
	tr.Parent = bolt
	-- a glow carried round its head
	local head = Instance.new("ParticleEmitter")
	head.Texture = CombatFx.tex("glow") or SPARKLE
	head.Color = ColorSequence.new(s.pal.color)
	head.LightEmission = 1
	head.Brightness = 3
	head.LockedToPart = true
	head.Rate = 30
	head.Lifetime = NumberRange.new(0.08, 0.12)
	head.Speed = NumberRange.new(0)
	head.Size = NumberSequence.new(L * 1.3, L * 1.6)
	head.Transparency = NumberSequence.new(0.35, 1)
	head.Parent = bolt
	if s.element ~= "none" then
		local pe = Instance.new("ParticleEmitter")
		local tex = if s.element == "fire" then FIRE_TEX elseif s.element == "earth" then SMOKE else SPARKLE
		pe.Texture = tex
		pe.Color = ColorSequence.new(s.pal.light, s.pal.color)
		pe.LightEmission = if s.element == "earth" then 0 else 1
		pe.Rate = 30 + s.stars * 15
		pe.Lifetime = NumberRange.new(0.15, 0.3)
		pe.Speed = NumberRange.new(0, 0.5)
		pe.Size = NumberSequence.new(0.3 * s.scale, 0)
		pe.Parent = bolt
	end
	local dist = (to - from).Magnitude
	local t = math.clamp(dist / speed, 0.08, 0.6)
	local endCf = aim(to - (to - from).Unit * 0.01, to)
	if spin then
		endCf = endCf * CFrame.Angles(0, 0, math.pi * 0.95)
	end
	tween(bolt, t, { CFrame = CFrame.new(to) * (endCf - endCf.Position) }, nil, Enum.EasingStyle.Linear)
	Debris:AddItem(bolt, t + 0.4)
	-- (v-boost) a textured trail behind it (glows, and streaks lined up with its flight)
	if CombatFx.spriteTrail then
		local function posOf(): Vector3?
			return if bolt.Parent and bolt.Transparency < 1 then bolt.Position else nil
		end
		Watch.try("WeaponFx: spriteTrail", CombatFx.spriteTrail, posOf, if s.shiny then GOLD else s.pal.color, t, { tex = "glow", size = L * 1.4, life = 0.18, every = 0.016, bright = 2.2 + s.stars * 0.3 })
		Watch.try("WeaponFx: spriteTrail", CombatFx.spriteTrail, posOf, s.pal.light, t, { tex = "streak", size = L * 2, aspect = 0.25, align = true, velScale = 0.03, life = 0.12, every = 0.02, bright = 2.8 })
	end
	Watch.after(t, function()
		bolt.Transparency = 1
		for _, c in bolt:GetChildren() do
			if c:IsA("ParticleEmitter") then
				c.Enabled = false
			end
		end
		if s.hit ~= false then
			CombatFx.impact(to, { color = s.pal.color, element = fxElement(s.element), weight = 0.6 + s.stars * 0.2, dir = (to - from).Unit })
		end
	end)
end

STYLE.shot = function(s)
	local from = s.focus or s.tip or (s.origin + s.dir * 1.5 + s.up * 0.5)
	local to = s.target or (from + s.dir * s.reach)
	local big = s.family == "arbalest" or s.family == "longbow"
	projectile(s, from, to, Vector3.new(0.14, 0.14, if big then 2.2 else 1.5) * s.scale, if big then 220 else 170)
	-- the string's snap: a ring and a flare at the bow
	CombatFx.emitAt("ring", CFrame.new(from), 1, s.pal.color, 0.55 * s.scale)
	CombatFx.emitAt("flare", CFrame.new(from), 1, s.pal.light, 0.5 * s.scale)
end

STYLE.throw = function(s)
	local from = (s.tip or s.origin) + s.up * 0.4
	local to = s.target or (s.origin + s.dir * s.reach)
	if s.family == "javelin" then
		from = s.origin + s.up * 1.6 + s.right * 0.8
	end
	if s.family == "kunai" then
		for k = -1, 1 do
			local side = s.right * k * 1.2
			projectile(s, from, to + side, Vector3.new(0.1, 0.25, 0.7) * s.scale, 150, true)
		end
	elseif s.family == "chakram" then
		projectile(s, from, to, Vector3.new(1.1, 0.1, 1.1) * s.scale, 120, true)
	else
		projectile(s, from, to, Vector3.new(0.14, 0.14, 3) * s.scale, 140)
	end
	CombatFx.puff("streaks", from, 4, s.pal.light, 0.5)
end

-- a rune circle at the focus and an orb loosed out of it
STYLE.spell = function(s)
	local at = s.focus or (s.origin + s.dir * 1.5 + s.up * 0.5)
	local face = aim(at, at + s.dir)
	local R = 1.6 * s.scale
	if CombatFx.has("magic_circle") then
		-- the generated circle, on a pane facing where it goes, turning as it fades
		local pane = part(s.parent, Vector3.new(R * 2, R * 2, 0.05), face, s.pal.color, 1)
		local decal = Instance.new("Decal")
		decal.Texture = CombatFx.tex("magic_circle") :: string
		decal.Color3 = s.pal.light
		decal.Face = Enum.NormalId.Front
		decal.Transparency = 0
		decal.Parent = pane
		local back = decal:Clone()
		back.Face = Enum.NormalId.Back
		back.Parent = pane
		tween(pane, 0.5, { CFrame = face * CFrame.Angles(0, 0, math.rad(90)), Size = Vector3.new(R * 2.6, R * 2.6, 0.05) })
		tween(decal, 0.5, { Transparency = 1 }, 0.1)
		tween(back, 0.5, { Transparency = 1 }, 0.1)
		Debris:AddItem(pane, 0.7)
	else
		local circle = part(s.parent, Vector3.new(0.06, 1.2, 1.2), face * CFrame.Angles(0, math.rad(90), 0), s.pal.color, 0.55, Enum.PartType.Cylinder)
		fade(circle, 0.45, Vector3.new(0.02, 3.2 * s.scale, 3.2 * s.scale))
		for k = 0, 5 do
			local a = k / 6 * math.pi * 2
			local rune = part(s.parent, Vector3.new(0.22, 0.22, 0.05), face * CFrame.Angles(0, 0, a) * CFrame.new(0, 0.9 * s.scale, 0) * CFrame.Angles(0, 0, math.rad(45)), s.pal.light, 0)
			fade(rune, 0.45, nil, 0.05, face * CFrame.Angles(0, 0, a + 0.8) * CFrame.new(0, 1.4 * s.scale, 0) * CFrame.Angles(0, 0, math.rad(45)))
		end
		CombatFx.emitAt("ring", CFrame.new(at), 1, s.pal.color, 0.9 * s.scale)
	end
	CombatFx.flash(at, s.pal.light, 1.1 * s.scale)
	CombatFx.puff("inward", CFrame.new(at), 8, s.pal.color, 0.5 * s.scale)
	local to = s.target or (at + s.dir * s.reach)
	if s.family=="staff" or s.family=="crystal" or s.family=="codex" then
        CombatFx.streak(at,to,s.pal.color,.52*s.scale,.17)
        CombatFx.streak(at,to,s.pal.light,.16*s.scale,.23)
        for i=1,2 do
            CombatFx.shockRing(at:Lerp(to,i*.35),s.pal.light,R*(1-i*.18),{normal=s.dir,dur=.16+i*.045,width=.11,thick=.04})
        end
    else
        projectile(s, at + s.dir * 0.6, to, Vector3.one * (0.4 + 0.07 * s.stars) * s.scale, 110, false, Enum.PartType.Ball)
    end
end

-- a fan of wind streaks spreading forward, a swirl
STYLE.gust = function(s)
	local from = s.origin + s.dir * 1.2 + s.up * 0.4
	-- (three thin lines of air, not a fan of light bars: the swirl is the body of it)
	for k = -1, 1 do
		local d = (aim(Vector3.zero, s.dir) * CFrame.Angles(0, math.rad(k * 17), 0)).LookVector
		local to = from + d * s.reach * (0.8 + (k % 2) * 0.12)
		CombatFx.streak(from + d * (1.4 + (k % 2)), to, s.pal.color, 0.13 * s.scale, 0.26)
	end
	CombatFx.emitAt("swirl", CFrame.new(from + s.dir * 2), 1, s.pal.color, 0.9 * s.scale)
	CombatFx.dust(Vector3.new(from.X, s.root.Position.Y - 2.9, from.Z) + s.dir * 3, 1, 5, Color3.fromRGB(200, 210, 206))
	burst(s.parent, from + s.dir * s.reach * 0.6, s.element, 8, s.scale)
end

-- a halo at the feet, a soft column of light, motes rising
STYLE.heal = function(s)
	local feet = s.root.Position - Vector3.new(0, 2.8, 0)
	-- (a small ring at the feet and what rises off it. It stood you in a grey tube of light on every blow)
	CombatFx.groundRing(feet, s.pal.color, (1.5 + s.stars * 0.3) * s.scale)
	CombatFx.puff("motes", feet + Vector3.new(0, 0.4, 0), 8 + s.stars * 4, s.pal.light, 1.1)
	CombatFx.puff("plus", feet + Vector3.new(0, 2, 0), 3 + s.stars, s.pal.color, 0.9)
	if s.focus then
		CombatFx.flash(s.focus, s.pal.light, 1.2 * s.scale)
	end
end

-- an air-ring in front of the fist; claws and katars rake three lines
STYLE.punch = function(s)
	local at = (s.tip or (s.origin + s.dir * 2)) + s.dir * 0.6
	CombatFx.emitAt("ring", CFrame.new(at), 1, s.pal.color, 0.8 * s.scale)
	CombatFx.emitAt("flare", CFrame.new(at), 1, s.pal.light, 0.7 * s.scale)
	CombatFx.puff("jet", CFrame.lookAt(at, at + s.dir), 6 + s.stars * 2, s.pal.color, 0.6 * s.scale)
	if s.family == "claws" or s.family == "katar" then
		local face = aim(at, at + s.dir)
		for k = -1, 1 do
			local off = face * CFrame.new(k * 0.45 * s.scale, 0, 0)
			local a = (off * CFrame.new(-0.6, 1.1, 0)).Position
			local b = (off * CFrame.new(0.6, -1.1, 0)).Position
			CombatFx.streak(a + s.dir * 0.2, b + s.dir * 0.2, s.pal.light, 0.22 * s.scale, 0.28)
		end
	end
	burst(s.parent, at, s.element, 4 + s.stars * 2, s.scale * 0.8)
end

-- a lash snaking out to the reach and cracking at its end
STYLE.lash = function(s)
	local from = s.tip or (s.origin + s.dir * 1.5)
	local n = 10
	local prev = from
	local amp = 0.9 * s.scale
	for k = 1, n do
		local t = k / n
		local pt = from + s.dir * s.reach * t + s.right * math.sin(t * math.pi * 2) * amp * (1 - t * 0.5) + s.up * math.sin(t * math.pi) * 0.5
		streak(s.parent, prev, pt, (0.2 - t * 0.12) * s.scale, if k % 3 == 0 then s.pal.light else s.pal.color, 0.3, 0.05, t * 0.08)
		prev = pt
	end
	local tipAt = prev
	Watch.after(0.08, function()
		CombatFx.emitAt("flare", CFrame.new(tipAt), 1, s.pal.light, 0.8 * s.scale)
		CombatFx.emitAt("ring", CFrame.new(tipAt), 1, s.pal.color, 0.6 * s.scale)
		CombatFx.puff("sparks", tipAt, 6, s.pal.light, 0.8)
	end)
	burst(s.parent, prev, s.element, 4 + s.stars * 2, s.scale * 0.8)
end

-- a wall of force pushed forward from the shield, a hex flash
STYLE.bash = function(s)
	local at = s.origin + s.dir * 2 + s.up * 0.2
	local face = aim(at, at + s.dir)
	-- (round, as a shield is: its rim a line of light, its middle a faint pane)
	local turn = CFrame.Angles(0, math.pi / 2, 0)
	local wall = part(s.parent, Vector3.new(0.2, 3, 3) * s.scale, face * turn, s.pal.color, 0.2, Enum.PartType.Cylinder)
	fade(wall, 0.35, Vector3.new(0.1, 3.7, 3.7) * s.scale, nil, face * CFrame.new(0, 0, -2) * turn)
	CombatFx.emitAt("hex", CFrame.new(at), 1, s.pal.color, 0.9 * s.scale)
	CombatFx.emitAt("ring", CFrame.new(at + s.dir), 1, s.pal.light, 1 * s.scale)
	CombatFx.puff("jet", CFrame.lookAt(at, at + s.dir), 8, s.pal.light, 0.6 * s.scale)
	burst(s.parent, at + s.dir, s.element, 4 + s.stars * 2, s.scale)
end

-- (v-flash) over every swing, whatever its style: a glint on the edge as it strikes, the stars'
-- and the shine's own light, each family's flavour, and a chain's finisher or a heavy blow
-- landing big (a ring across the ground, the element's mark, the element's own shapes)
local FLICKER = { dagger = true, daggers = true, kunai = true, sai = true, katar = true, claws = true, rapier = true }
local GROUND = { axe = true, axes = true, greataxe = true, warhammer = true, hammer = true, mace = true, flail = true, greatsword = true, odachi = true, halberd = true }
local function flair(s)
	local front = s.origin + s.dir * math.min(s.reach, 6) * 0.7 + s.up * 0.5
	local edge = s.tip or front
	local color = if s.shiny then GOLD:Lerp(s.pal.color, 0.3) else s.pal.color
	local floorY = s.root.Position.Y - 2.9
	-- the glint: a white-hot spark on the edge, a blink of the colour
	CombatFx.coreFlash(edge, color, (0.35 + 0.12 * s.stars) * s.scale, 0.1)
	-- (v-boost) and as textured sprites: a star of light on the edge (bigger with the stars),
	-- gold stars turning off a Shiny
	local S = CombatFx._sprites and CombatFx._sprites()
	if S then
		local hot = if CombatFx.high() then 3 else 1.6
		S.emit("spark", { at = edge, life = 0.2, size = { { 0, (0.9 + 0.4 * s.stars) * s.scale }, { 1, 0.2 } }, alpha = { { 0, 1 }, { 1, 0 } }, color = Color3.new(1, 1, 1):Lerp(color, 0.3), bright = hot, rot = math.random() * 90, spin = 240 })
		if s.shiny then
			S.burst("star", edge, if CombatFx.high() then 4 else 2, { speed = { 1, 3 }, drag = 1.5, size = { { 0, 0.8 }, { 1, 0.15 } }, lifeRange = { 0.35, 0.6 }, rot = "random", spin = { 150, 320 }, alpha = { { 0, 1 }, { 1, 0 } }, color = GOLD, bright = hot })
		end
	end
	-- ★★ and ★★★: needles of light thrown off the swing; shine: gold motes and a gold spark
	if s.stars >= 2 then
		CombatFx.needles(front, color, 2 + s.stars * 2, { dir = s.dir, spread = 0.7, len = 0.9 * s.scale, speed = 3 * s.scale, width = 0.07, dur = 0.18 })
	end
	if s.stars >= 3 then
		CombatFx.motes(front, s.pal.light, 3, 0.8)
	end
	if s.shiny then
		CombatFx.needles(edge, GOLD, 5, { len = 0.8, speed = 2.5, width = 0.08, dur = 0.22 })
		CombatFx.motes(edge, GOLD, 3, 0.7)
	end
	-- the family's flavour: daggers flicker twice more, the heavy ones shake the ground
	if s.family and FLICKER[s.family] and s.style ~= "throw" then
		for i = 1, 2 do
			Watch.after(i * 0.05, function()
				local tilt = CFrame.Angles(0, 0, math.rad(if i == 1 then -55 else 55))
				CombatFx.slashArc(aim(front, front + s.dir) * tilt, { radius = 1.6 * s.scale, span = 120, width = 0.35 * s.scale, color = s.pal.light, core = Color3.new(1, 1, 1), dur = 0.16, sweep = 0.04 })
			end)
		end
	end
	if s.family and GROUND[s.family] and s.style ~= "smash" then
		local spot = Vector3.new(front.X, floorY + 0.12, front.Z)
		CombatFx.shockRing(spot, s.pal.color, 2.4 * s.scale, { dur = 0.3, width = 0.22, thick = 0.05 })
		CombatFx.dust(spot, 0.9 * s.scale, 4)
	end
	-- the chain's fourth blow or a heavy one lands big
	if s.fin or s.heavy then
		local spot = Vector3.new(front.X, floorY + 0.12, front.Z)
		local R = (4.5 + s.stars * 0.9) * s.scale * (if s.heavy then 1.35 else 1)
		CombatFx.shockRing(spot, color, R, { dur = 0.42, width = 0.45 * s.scale, thick = 0.08 })
		CombatFx.shockRing(spot, Color3.new(1, 1, 1):Lerp(color, 0.4), R * 0.6, { dur = 0.3, width = 0.25 * s.scale, thick = 0.06, delay = 0.05 })
		CombatFx.coreFlash(front, color, (0.9 + 0.2 * s.stars) * s.scale, 0.18)
		CombatFx.needles(front, color, 8, { dir = s.dir, spread = 0.6, len = 1.6 * s.scale, speed = 5 * s.scale, width = 0.1, dur = 0.24 })
		CombatFx.decal(spot, if s.element == "none" then "physical" else s.element, R * 0.45, if s.heavy then 1.8 else 1.2)
		if s.element ~= "none" then
			CombatFx.elementBurst(front, s.element, 0.7 * s.scale, { dir = s.dir, floor = floorY })
		end
		CombatFx.light(front, color, 6, 6, 16 * s.scale, 0.35)
	end
end

-- ── A BLOW DRAWN ALONG THE WAY THE WEAPON REALLY GOES ─────────────────────────────────────
-- (client/PlayerAnim's "strike", through client/HitFeel: opts.info.arc is the arc the weapon turns
-- through in the body's own space). A weapon that turns leaves a crescent in the plane it turned
-- in, as long as the weapon is; one that goes straight leaves a line; a fist the air it pushed. The
-- effects of a family's heavy attack are client/SignatureFx's. Returns the way the cut runs as it
-- lands (the hit's line lies along it).
local BlowFx: any = nil
local SignatureFx: any = nil
local function blowFx(): any
	if BlowFx == nil then
		local ok, m = pcall(function()
			return require(script.Parent:FindFirstChild("BlowFx") :: any)
		end)
		BlowFx = if ok and m then m else false
	end
	return BlowFx or nil
end
local function signatureFx(): any
	if SignatureFx == nil then
		local ok, m = pcall(function()
			return require(script.Parent:FindFirstChild("SignatureFx") :: any)
		end)
		SignatureFx = if ok and m then m else false
	end
	return SignatureFx or nil
end
local FIST = { punch = true, hook = true, uppercut = true }
local function lengthOf(model: Instance, side: string): number
	local w = model:FindFirstChild("WeaponWrist" .. side)
	local tip = w and w:GetAttribute("GripTip")
	return if type(tip) == "number" then math.clamp(tip, 0.4, 6.5) else 1.6
end
WeaponFx.lengthOf = lengthOf
-- the way the weapon in that hand points, now (nil once it is put away)
local function bladeOf(model: Instance, side: string): (() -> Vector3?)?
	local w = model:FindFirstChild("WeaponWrist" .. side)
	local axis = w and w:GetAttribute("GripAxis")
	if not w or not w:IsA("BasePart") or typeof(axis) ~= "Vector3" or axis.Magnitude < 0.1 then
		return nil
	end
	return function(): Vector3?
		if not w.Parent or not stillOut(model) then
			return nil
		end
		return w.CFrame:VectorToWorldSpace(axis)
	end
end
-- the last blow of a string, or a heavy one, is the biggest of it whatever is in the hand
local function isLast(info: any): boolean
	return (info.fin == true or info.heavy == true) and info.last ~= false
end
-- ...what a weapon with no edge lets go of then (a staff, a bell, a bow): light at its tip, a ring
-- driven out ahead of it, and for a healer's a ring round their feet
local function letGo(s: any, force: number)
	local at = s.tip or (s.origin + s.dir * 2 + s.up * 0.5)
	CombatFx.coreFlash(at, s.pal.color, 0.7 + force * 0.25, 0.2)
	CombatFx.shockRing(at + s.dir * 0.8, s.pal.color, 2.6 + force * 0.8, { dur = 0.32, width = 0.32, normal = s.dir })
	CombatFx.needles(at, s.pal.light, 6, { dir = s.dir, spread = 0.45, len = 1.2 + force * 0.3, speed = 4 })
	if s.style == "heal" then
		CombatFx.shockRing(s.root.Position - Vector3.new(0, 2.8, 0), s.pal.color, 4 + force * 0.8, { dur = 0.45, width = 0.4 })
	end
end
local showMod: any = nil
local function hotness(): number
	if showMod == nil then
		local ok, m = pcall(function()
			return require((script.Parent :: any):FindFirstChild("FightShow"))
		end)
		showMod = if ok and m then m else false
	end
	return if showMod then showMod.heat() else 0
end
local function drawBlow(model: Model, s: any, info: any, force: number): Vector3?
	local B = blowFx()
	if not B then
		return nil
	end
	local color = if s.shiny then GOLD:Lerp(s.pal.color, 0.35) else s.pal.color
	local light = s.pal.light:Lerp(s.pal.color, 0.35) -- (never plain white: a wide arc of it hides the fight and the element)
	local look = s.root.Rotation
	local chest = s.root.Position + Vector3.new(0, 0.7, 0)
	local line: Vector3? = nil
	local last = isLast(info)
	-- (your own grow as the fight goes well: client/FightShow.heat)
	local heat = if s.mine then hotness() else 0
	local grow = 1 + (if s.mine then 0.14 else 0) + 0.2 * heat
	local echo = if s.mine then 0.35 + 0.65 * heat else nil
	for _, side in { "right", "left" } do
		local arc = info.arc and info.arc[side]
		if not arc then
			continue
		end
		-- (the body's own space: x to its right, -z ahead)
		local a, b, c, m = look * arc[1], look * arc[2], look * arc[3], look * arc[4]
		local len = lengthOf(model, if side == "right" then "Right" else "Left")
		local turned = math.deg(math.acos(math.clamp(a:Dot(m), -1, 1)) + math.acos(math.clamp(m:Dot(b), -1, 1)))
		local shoulder = chest + s.root.RightVector * (if side == "right" then 0.7 else -0.7)
		if FIST[info.style] or s.style == "punch" then
			-- (a fist: the air it drives ahead of it, no blade's line)
			local at = shoulder + s.dir * 2.1
			B.lance(at, at + s.dir * (1.5 + force * 0.4 + (if last then 1.2 else 0)), { color = color, force = force * (if last then 1 else 0.75), width = if last then 0.62 else 0.42 })
			line = line or s.dir
		elseif turned > 42 then
			local axis = a:Cross(m) + m:Cross(b) + b:Cross(c) * 0.5
			axis = if axis.Magnitude > 1e-2 then axis.Unit else s.up
			-- (it looks where the weapon is as it lands, kept in the plane it turns in)
			local ahead = b - axis * b:Dot(axis)
			ahead = if ahead.Magnitude > 0.1 then ahead.Unit else s.dir
			local cf = CFrame.fromMatrix(shoulder + s.dir * 1.1, ahead:Cross(axis), axis, -ahead)
			local span = math.clamp(turned * 1.15, 110, 200)
			local blow = { echo = echo, radius = (if last then math.max(4.3, (1.55 + len) * 1.25) else 1.55 + len) * grow, span = span, path = turned / span, blade = bladeOf(model, if side == "right" then "Right" else "Left"), width = (0.34 + 0.07 * s.stars) * (if last then 1.4 else 1), color = color, light = light, force = force, sweep = info.time, follow = s.follow }
			B.crescent(cf, blow)
			if last and info.weight == "light" then
				-- (a small blade ends on a second cut across the first)
				local over = table.clone(blow)
				over.blade, over.path, over.force = nil, nil, force * 0.8
				Watch.after(0.045, function()
					B.crescent(cf * CFrame.Angles(0, 0, math.rad(68)), over)
				end)
			end
			line = line or axis:Cross(ahead)
		else
			-- (straight at it)
			local from = shoulder + b * 1.2
			B.lance(from, from + b * (1 + len + (if s.style == "thrust" then 1.6 else 0.6) + (if last then 1.6 else 0)), { color = color, force = force, width = (0.2 + force * 0.1) * (if last then 1.5 else 1) })
			line = line or b
		end
	end
	if last and not info.move then
		-- (the last of a plain string: one broad cut across the front, wide enough to be seen past your own
		-- back, whatever way the weapon itself went)
		local tilt = if info.mirror then -14 else 14
		B.crescent(CFrame.lookAt(chest - Vector3.new(0, 0.5, 0) + s.dir * 1.4, chest - Vector3.new(0, 0.5, 0) + s.dir * 9) * CFrame.Angles(0, 0, math.rad(tilt)), {
			echo = echo, radius = (5 + force * 0.7) * grow, span = 172, width = 0.46 + force * 0.1, color = color, light = light, force = force, sweep = info.time, follow = s.follow, mirror = info.mirror == true,
		})
	end
	return line
end

local REACH = { slash = 3.4, smash = 3, thrust = 7, shot = 60, throw = 45, spell = 45, gust = 12, heal = 0, punch = 2.5, lash = 9, bash = 2.5 }
local DURATION = { slash = 0.3, smash = 0.35, thrust = 0.25, shot = 0.2, throw = 0.25, spell = 0.3, gust = 0.35, heal = 0.4, punch = 0.2, lash = 0.4, bash = 0.25 }

function WeaponFx.swing(model: Model, opts: any?): Vector3?
	opts = opts or {}
	local style = WeaponFx.styleOf(model)
	local element = WeaponFx.elementOf(model)
	local root = rootOf(model)
	local origin = opts.origin or root.Position
	local dir = opts.direction
	if not dir and opts.target then
		dir = opts.target - origin
	end
	if not dir or dir.Magnitude < 1e-3 then
		dir = root.LookVector
	end
	dir = dir.Unit
	local right = dir:Cross(Vector3.yAxis)
	right = if right.Magnitude > 1e-3 then right.Unit else Vector3.xAxis
	local up = right:Cross(dir).Unit
	local stars = (model:GetAttribute("WeaponStars") or 1) :: number
	local shiny = model:GetAttribute("WeaponShiny") == true
	local tip, base, focus = weaponPoints(model)
	local pal = palette(element)
	-- (the Raid Kit's own weapons cut in their own colour, whatever their element: Sunder is crimson)
	local Own = signatureFx()
	local okO, own = pcall(function()
		return Own and Own.hue(model)
	end)
	if okO and own then
		pal = table.clone(pal)
		pal.color, pal.light, pal.deep = own, Color3.new(1, 1, 1):Lerp(own, 0.4), own:Lerp(Color3.new(0, 0, 0), 0.5)
	end
	local reach = opts.reach or REACH[style] or 4
	if not opts.reach and style == "slash" and tip then
		-- a slash reaches as far as the blade does
		reach = math.clamp((tip - root.Position).Magnitude, 2.4, 5.5)
	end
	local ench = model:GetAttribute("WeaponEnchantColor")
	local trailColor = if typeof(ench) == "Color3" then ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1):Lerp(pal.light, 0.5)), ColorSequenceKeypoint.new(0.45, pal.color), ColorSequenceKeypoint.new(1, ench) }) else nil
	local onFor = if opts.info then math.clamp((opts.sweep or 0.06) + 0.07, 0.09, 0.2) else nil
	trailsOn(model, onFor or if opts.combo then .115 else opts.duration or DURATION[style] or .22, trailColor)
	-- (one line a blow is enough: an ordinary swing has its arc and the weapon's own trail; only a big
	-- one, and one whose weapon has no trail, runs a second light along the tip)
	local big = opts.heavy == true or (tonumber(opts.combo) or 1) >= 4 or opts.info == nil or (opts.info.move ~= nil and opts.info.last ~= false)
	local pics = CombatFx._sprites and CombatFx._sprites()
	local real = pics ~= nil and pics.built ~= nil and pics.built("streak")
	if (big and real) or #WeaponFx.trails(model) == 0 or typeof(ench) == "Color3" then
	pcall(spriteTrailOn, model, style, onFor or if opts.combo then .115 else opts.duration or DURATION[style] or .22, if typeof(ench) == "Color3" then ench elseif shiny then GOLD else pal.color, math.clamp(stars, 1, 3), shiny)
	end
	local combo = tonumber(opts.combo)
	local step = if combo then ((math.max(1, math.floor(combo)) - 1) % 4) + 1 else nil
	local s = {
        follow=model:FindFirstChild("HumanoidRootPart"),
		parent = folder(opts),
		root = root,
		origin = origin,
		dir = dir,
		right = right,
		up = up,
		target = opts.target,
		reach = reach,
		scale = scaleOf(opts.power),
		element = element,
		pal = pal,
		stars = math.clamp(stars, 1, 3),
		shiny = shiny,
		family = WeaponFx.familyOf(model),
		tip = tip,
		base = base,
		focus = focus,
		heavy = opts.heavy == true,
		combo = combo,
		step = step,
		fin = step == 4 or (combo ~= nil and combo >= 4),
		style = style,
		hit = opts.hit,
	}
	s.model = model
	s.mine = opts.me == true
	-- (feel) drawn along the weapon's own way, and a heavy attack in its own shape
	local info = opts.info
	if info then
		local force = tonumber(opts.force) or 1
		local line = nil
		local Sig = if info.id then signatureFx() else nil
		if Sig then
			local okS, got = pcall(Sig.strike, model, s, info, force)
			if not okS then
				Watch.fail("the weapon " .. tostring(info.id), got)
			else
				line = got
			end
		end
		if style == "spell" or style == "heal" or style == "shot" or style == "throw" or style == "gust" then
			-- (what leaves the weapon is its own thing: fx "rangedShot"; here only its tip lights)
			if isLast(info) and info.second ~= true then
				letGo(s, force)
			end
			if not info.id and s.tip then
				CombatFx.glowAt(s.tip, pal.color, 1.4 + force * 0.5, 0.18, { bright = 2.2 })
				if style == "gust" or style == "heal" then
					STYLE[style](s)
				end
			end
		elseif not info.id or line == true then
			line = drawBlow(model, s, info, force)
		end
		if typeof(ench) == "Color3" then
			burst(s.parent, origin + dir * reach, element, 3, s.scale * 0.6, ench)
		end
		return if typeof(line) == "Vector3" then line else dir
	end
	local draw = STYLE[style] or STYLE.slash
	draw(s)
	flair(s)
	-- (v0.20) an enchanted weapon's swing carries its enchant's colour
	if typeof(ench) == "Color3" then
		local lv = tonumber(model:GetAttribute("WeaponEnchantLevel")) or 1
		local a = origin + up * 1.2 + right * (reach * 0.4)
		local b = origin + dir * reach + up * 0.6 - right * (reach * 0.3)
		streak(s.parent, a, b, 0.1 + 0.01 * lv, ench, 0.22, 0.25)
		burst(s.parent, origin + dir * reach, element, math.clamp(2 + math.floor(lv / 2), 2, 8), s.scale * 0.6, ench)
	end
	if opts.me then
		-- your own blow: the camera answers by its weight; every blow that lands holds a moment,
		-- the heavier the longer (a light jab a frame or two, a finisher or a heavy blow longer)
		local w = (if s.heavy then 2 else 0.6) + (if s.fin then 0.8 else 0) + (if step then (step - 1) * 0.12 else 0)
		CombatFx.shake(0.06 + w * 0.12)
		CombatFx.punch(0.8 + w * 1.2)
		if opts.hit then
			CombatFx.hitstop(CombatFx.hitstopFor(if s.heavy then 2.6 elseif s.fin then 2 else w * 0.8))
		end
	end
	if opts.sound ~= false then
		sfx("weapon", s.family, "swing", origin, { power = opts.power, stars = s.stars, style = style })
	end
	return nil
end

-- ── impacts ────────────────────────────────────────────────────────────────
-- every element's hit is CombatFx's layered blow in that element (the flare, the core over its
-- backing, the hit-spark, streaks, sparks, the ring, the element's flourish, a light), and a
-- little more of its own here
local HIT = {}
HIT.fire = function(parent, at, pal, k)
	local _ = parent
	CombatFx.puff("fireball", at, 2, pal.color, k * 0.8)
	CombatFx.puff("smoke", at + Vector3.new(0, 1, 0), 2, Color3.fromRGB(70, 56, 50), k)
end
HIT.frost = function(parent, at, pal, k)
	-- a crust of ice where it struck
	local crust = part(parent, Vector3.new(0.4, 1.4 * k, 1.4 * k), CFrame.new(at - Vector3.new(0, 1.4, 0)) * CFrame.Angles(0, 0, math.rad(90)), pal.light, 0.3, Enum.PartType.Cylinder, Enum.Material.Ice)
	Shipped.cut(crust) -- (strokes of frost, not a round of glass)
	tween(crust, 0.15, { Size = Vector3.new(0.3, 4.2 * k, 4.2 * k) })
	fade(crust, 0.6, nil, 0.45)
end
HIT.lightning = function(_parent, at, pal, k)
	for b = 0, 1 do
		local from = at + Vector3.new(math.random() * 4 - 2, 10 + math.random() * 3, math.random() * 4 - 2)
		Watch.after(b * 0.05, function()
			CombatFx.bolt(from, at, { color = if b == 0 then pal.color else pal.light, width = 0.22 * k, life = 0.24 })
		end)
	end
end
HIT.venom = function(_parent, at, pal, k)
	CombatFx.groundRing(at - Vector3.new(0, 1.6, 0), pal.deep, 2 * k, { glow = false })
	CombatFx.puff("drips", at, 6, pal.color, k)
end
HIT.void = function(_parent, at, pal, k)
	CombatFx.sphere(at, pal.deep, 2.2 * k, 0.2, 0.32, Enum.Material.Neon, 0.35)
	CombatFx.emitAt("vortex", CFrame.new(at), 1, pal.color, k)
end
HIT.holy = function(parent, at, pal, k)
	local pillar = part(parent, Vector3.new(10, 1.1 * k, 1.1 * k), CFrame.new(at + Vector3.new(0, 3.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), pal.light, 0.35, Enum.PartType.Cylinder)
	fade(pillar, 0.55, Vector3.new(12, 0.1, 0.1))
end
HIT.wind = function(_parent, at, pal, k)
	CombatFx.emitAt("swirl", CFrame.new(at), 1, pal.color, k)
end
HIT.earth = function(_parent, at, pal, k)
	CombatFx.debris(at, 4, Color3.fromRGB(120, 100, 80), 2.4 * k, 0.5 * k)
	CombatFx.groundRing(at - Vector3.new(0, 1.4, 0), pal.deep, 2.4 * k, { dust = true, glow = false })
end
HIT.none = function() end

-- (more layers on every hit) a spray of hot sparks thrown off the blow that fall and die, a puff
-- of dust, and on a heavy blow or a crit a ring of force racing out and embers that hang in the
-- air. Real particles (Roblox's own textures), small and short: they add grit, not glare.
local Debris = game:GetService("Debris")
local FLAIR_MAX, flairLive = 14, 0
local function flair(position: Vector3, pal: any, k: number, heavy: boolean, crit: boolean, dir: Vector3?)
	if flairLive >= FLAIR_MAX then
		return
	end
	flairLive += 1
	Watch.after(1.6, function()
		flairLive -= 1
	end)
	local host = Instance.new("Part")
	host.Name = "HitFlair"
	host.Anchored, host.CanCollide, host.CanQuery, host.CanTouch = true, false, false, false
	host.Transparency = 1
	host.Size = Vector3.new(0.4, 0.4, 0.4)
	local away = if dir and dir.Magnitude > 1e-3 then dir.Unit else Vector3.yAxis
	host.CFrame = CFrame.lookAt(position, position + away)
	host.Parent = workspace.CurrentCamera or workspace
	Debris:AddItem(host, 2.2)
	local big = (if heavy then 1.5 else 1) * (if crit then 1.4 else 1) * math.clamp(k, 0.8, 1.8)
	local hot = Color3.new(1, 1, 1):Lerp(pal.light or pal.color, 0.45)
	-- sparks: fast, thin, thrown the way the blow went, pulled down by gravity
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Rate = 0
	sparks.Lifetime = NumberRange.new(0.25, 0.6)
	sparks.Speed = NumberRange.new(16 * big, 38 * big)
	sparks.SpreadAngle = Vector2.new(55, 55)
	sparks.EmissionDirection = Enum.NormalId.Front
	sparks.Acceleration = Vector3.new(0, -70, 0)
	sparks.Drag = 3
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.32 * big), NumberSequenceKeypoint.new(1, 0.04) })
	sparks.Squash = NumberSequence.new(2.2)
	sparks.Orientation = Enum.ParticleOrientation.VelocityParallel
	sparks.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) })
	sparks.Color = ColorSequence.new(hot, pal.color)
	sparks.LightEmission = 0.9
	sparks.LightInfluence = 0
	sparks.Parent = host
	Watch.emit(sparks, math.floor(9 * big + 4))
	-- dust: a soft puff that swells and thins
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Rate = 0
	dust.Lifetime = NumberRange.new(0.5, 0.9)
	dust.Speed = NumberRange.new(2, 7)
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.Drag = 4
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8 * big), NumberSequenceKeypoint.new(1, 2.6 * big) })
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1) })
	dust.Color = ColorSequence.new(pal.color:Lerp(Color3.fromRGB(150, 150, 160), 0.6))
	dust.LightEmission = 0.1
	dust.Rotation = NumberRange.new(0, 360)
	dust.RotSpeed = NumberRange.new(-40, 40)
	dust.Parent = host
	Watch.emit(dust, if heavy or crit then 6 else 3)
	if heavy or crit then
		-- embers: slow, drifting up, the last thing to fade
		local embers = Instance.new("ParticleEmitter")
		embers.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		embers.Rate = 0
		embers.Lifetime = NumberRange.new(0.9, 1.6)
		embers.Speed = NumberRange.new(1, 5)
		embers.SpreadAngle = Vector2.new(180, 180)
		embers.Acceleration = Vector3.new(0, 4, 0)
		embers.Drag = 1.5
		embers.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.03) })
		embers.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
		embers.Color = ColorSequence.new(pal.color)
		embers.LightEmission = 1
		embers.LightInfluence = 0
		embers.Parent = host
		Watch.emit(embers, math.floor(8 * big))
		-- a shell of force snapping out from the blow
		local shell = Instance.new("Part")
		shell.Name = "HitShell"
		shell.Shape = Enum.PartType.Ball
		shell.Anchored, shell.CanCollide, shell.CanQuery, shell.CanTouch = true, false, false, false
		shell.CastShadow = false
		shell.Material = Enum.Material.ForceField
		shell.Color = hot
		shell.Size = Vector3.new(1, 1, 1)
		shell.CFrame = CFrame.new(position)
		shell.Parent = host
		local goal = (if crit then 9 else 6.5) * big
		game:GetService("TweenService"):Create(shell, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = Vector3.new(goal, goal, goal), Transparency = 1 }):Play()
	end
end

function WeaponFx.hit(position: Vector3, element: string?, power: number?, opts: any?)
	local key = if element and HIT[element] then element else "none"
	local parent = folder(opts)
	local k = scaleOf(power)
	local pal = palette(key)
	local heavy = opts and opts.heavy == true
	CombatFx.impact(position, {
		color = pal.color,
		element = fxElement(key),
		weight = weightOf(power) + (if heavy then 0.6 else 0),
		crit = opts and opts.crit == true,
		dir = opts and opts.dir,
		me = opts and opts.me == true,
		scale = math.clamp(k * 0.8, 0.8, 1.6),
	})
	HIT[key](parent, position, pal, k)
	pcall(flair, position, pal, k, heavy, opts ~= nil and opts.crit == true, opts and opts.dir)
	if not (opts and opts.sound == false) then
		-- (v-flash) layered: the weapon's own hit, the element in it, a thump under a heavy one
		-- and the ground under a finisher, a bright crack on a crit (CombatFx.hitSound)
		local made = CombatFx.hitSound(position, { element = key, weight = weightOf(power) + (if heavy then 0.8 else 0), crit = opts and opts.crit == true, family = opts and opts.family })
		if made == 0 then
			if key ~= "none" then
				sfx("magic", key, "impact", position, { power = power, volume = 0.6 })
			end
			if opts and opts.family then
				sfx("weapon", opts.family, "hit", position, { power = power })
			end
		end
	end
end

-- ── equip ──────────────────────────────────────────────────────────────────
-- a glow over the weapon's pieces (welded to them, so it follows the hand), a ring and a burst
function WeaponFx.equip(model: Model, opts: any?)
	local parent = folder(opts)
	WeaponFx.trails(model) -- (its edge, before anything lights it: client/FormFx does all the while)
	local element = WeaponFx.elementOf(model)
	local pal = palette(element)
	local shiny = model:GetAttribute("WeaponShiny") == true
	local color = if shiny then GOLD else pal.color
	local pieces = {}
	for _, d in weaponPieces(model) do
		if d.Transparency < 0.9 and not d:GetAttribute("KitHidden") then
			-- (a block its mesh stands in for is not flashed: client/KitDresser)
			local mesh = d:FindFirstChildOfClass("SpecialMesh")
			if not (mesh and mesh.Scale.X < 0.01) then
				table.insert(pieces, d)
			end
		end
	end
	table.sort(pieces, function(a, b)
		return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z
	end)
	local glows = 0
	for i = 1, math.min(#pieces, 14) do
		local src = pieces[i]
		local g: BasePart
		local shaped = src:IsA("MeshPart") or src:GetAttribute("WorldPiece") == "solid"
		if shaped then
			g = src:Clone()
			for _, ch in g:GetChildren() do
				if not ch:IsA("SpecialMesh") then
					ch:Destroy()
				end
			end
		else
			-- (a plain piece of a weapon: a glowing copy of it would be a block, so it is a soft light
			-- along the biggest of them)
			glows += 1
			if glows > 5 or math.max(src.Size.X, src.Size.Y, src.Size.Z) < 0.5 then
				continue
			end
			g = Instance.new("Part")
			if src:IsA("Part") then
				(g :: Part).Shape = src.Shape
			end
		end
		g.Name = "FxGhost"
		g.Anchored = false
		g.CanCollide = false
		g.CanQuery = false
		g.CanTouch = false
		g.CastShadow = false
		g.Massless = true
		g.Material = Enum.Material.Neon
		g.Color = color
		g.Transparency = 0.25
		g.Size = src.Size * 1.08 + Vector3.new(0.04, 0.04, 0.04)
		g.CFrame = src.CFrame
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = src
		weld.Part1 = g
		weld.Parent = g
		if not shaped then
			Shipped.wear(g)
		end
		g.Parent = parent
		tween(g, 0.45, { Transparency = 1 }, (i - 1) * 0.01)
		Debris:AddItem(g, 0.7)
	end
	local tip, _, focus = weaponPoints(model)
	local at = focus or tip or rootOf(model).Position
	local root = rootOf(model)
	CombatFx.groundRing(root.Position - Vector3.new(0, 2.85, 0), color, 3)
	CombatFx.flash(at, pal.light, 1.3)
	CombatFx.emitAt("star", CFrame.new(at), 1, color, 0.6)
	burst(parent, at, element, 10, 0.9, if shiny then GOLD else nil)
	-- (v-boost) star glints running along the weapon as it comes to hand (textured sprites)
	local S = CombatFx._sprites and CombatFx._sprites()
	if S then
		local hot = if CombatFx.high() then 3 else 1.6
		local stars = math.clamp(tonumber(model:GetAttribute("WeaponStars")) or 1, 1, 3)
		for i = 1, math.min(#pieces, 2 + stars + (if shiny then 2 else 0)) do
			local pp = pieces[i].CFrame.Position + Vector3.new((math.random() - 0.5) * 0.4, (math.random() - 0.5) * 0.4, (math.random() - 0.5) * 0.4)
			S.emit("star", { at = pp, delay = (i - 1) * 0.06, life = 0.4, size = { { 0, 0.1 }, { 0.3, 0.9 + 0.2 * stars }, { 1, 0.1 } }, alpha = { { 0, 1 }, { 1, 0.2 } }, color = if shiny then GOLD else Color3.new(1, 1, 1):Lerp(color, 0.35), bright = hot, rot = math.random() * 90, spin = 200 })
		end
		if CombatFx.glowAt then
			CombatFx.glowAt(at, color, 3, 0.4)
		end
	end
	if not (opts and opts.sound == false) then
		sfx("weapon", WeaponFx.familyOf(model), "equip", at)
		if shiny then
			sfx("play", "holy.ding", at, { volume = 0.5, pitch = 1.2 })
		end
	end
end

local _ = hoop
return WeaponFx
