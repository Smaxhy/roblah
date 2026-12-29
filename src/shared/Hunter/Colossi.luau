--[[
	THE COLOSSI (BitLeveling): the world bosses' own bodies. server/HunterLive/WorldBoss raises
	one of them at a city landmark; each used to be a bestiary kind scaled up. Now each has a
	body made for it, ORIGINAL like the bosses themselves, on a rig client/ColossusAnim moves:

		rimeheart    giant    a frost giant: an ice crown, a frozen heart, an ice club
		winterjarl   giant    the giant king: horned helm and crown, fur mantle, a great axe
		oldcairn     giant    a hunched mountain: boulders, moss and pines on its back
		bastion      golem    a rock colossus: glowing runes, a tower head, stones circling it
		cinderjaw    golem    a cinder colossus: a furnace maw in its chest, a volcano head
		ashmaw       drake    an ember wyrm on four legs: wings, horns, a burning belly
		stormcrown   wyvern   a thunder wyvern: a crown of horns, lightning in its wings
		oldmarrow    wyvern   a bone drake: ribs round a grey fire, torn wings
		hollowcoil   wyrm     a sand wyrm rearing out of the broken road, a four-petal maw
		deepcoil     serpent  a river serpent coiled on the street, its neck raised high

	The rig by form (the joints ColossusAnim turns; Colossi.FORMS lists them for the tests):
		giant, golem   Hips, Torso, Head, Jaw, ArmR/L, ForeR/L, LegR/L, ShinR/L
		drake          Body, Neck1, Neck2, Head, Jaw, LegR1/L1 (front), LegR2/L2, WingR/L, WingR2/L2, Tail1..5
		wyvern         Body, Neck1..3, Head, Jaw, LegR/L, ShinR/L, WingR/L, WingR2/L2, Tail1..5
		wyrm           Seg1..7, Head (the maw), Petal1..4
		serpent        Coil, Seg1..6, Head, Jaw, Pulse1..2
	and some own pieces: Sway1 (a mantle), Whirl1 (stones going round).

	Hunter/Monsters builds one with Monsters.build(kind, id): the kind gives the numbers, the
	id the body (Monsters hands its PLANS and helpers to Colossi.plans).
]]

local Colossi = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local V = Vector3.new

-- each colossus: its form, how tall it stands (h, in the kind's units: the server scales it up
-- after; base is how tall its body is drawn, so it is built h tall), its colours (body, accent,
-- glow) and the dust round it
Colossi.BODY = {
	rimeheart = { form = "giant", h = 7.3, base = 9.63, c = rgb(170, 200, 230), a = rgb(120, 200, 255), e = rgb(200, 245, 255), aura = "frost" },
	winterjarl = { form = "giant", h = 7.6, base = 9.20, c = rgb(146, 176, 210), a = rgb(200, 230, 255), e = rgb(150, 230, 255), aura = "frost" },
	oldcairn = { form = "giant", h = 7.0, base = 9.21, c = rgb(126, 122, 114), a = rgb(110, 150, 80), e = rgb(255, 200, 100), aura = "dust", hunch = true },
	bastion = { form = "golem", h = 6.2, base = 8.40, c = rgb(150, 140, 122), a = rgb(120, 200, 255), e = rgb(160, 230, 255), aura = "motes" },
	cinderjaw = { form = "golem", h = 6.4, base = 8.75, c = rgb(44, 38, 38), a = rgb(255, 120, 30), e = rgb(255, 230, 120), aura = "embers", chestJaw = true },
	ashmaw = { form = "drake", h = 6.0, base = 7.98, c = rgb(64, 42, 40), a = rgb(255, 120, 40), e = rgb(255, 200, 80), aura = "embers" },
	stormcrown = { form = "wyvern", h = 5.6, base = 11.17, c = rgb(52, 62, 96), a = rgb(150, 200, 255), e = rgb(230, 240, 255), aura = "sparks" },
	oldmarrow = { form = "wyvern", h = 5.2, base = 9.96, c = rgb(222, 214, 198), a = rgb(110, 110, 122), e = rgb(200, 255, 220), aura = "ash", bone = true },
	hollowcoil = { form = "wyrm", h = 5.4, base = 13.25, c = rgb(176, 146, 104), a = rgb(232, 212, 172), e = rgb(255, 150, 60), aura = "sand" },
	deepcoil = { form = "serpent", h = 5.2, base = 11.37, c = rgb(22, 62, 84), a = rgb(60, 200, 190), e = rgb(160, 255, 230), aura = "bubbles" },
}
-- the joints each form's animation set needs (client/ColossusAnim, tests/colossi_check)
Colossi.FORMS = {
	giant = { "Hips", "Torso", "Head", "Jaw", "ArmR", "ArmL", "ForeR", "ForeL", "LegR", "LegL", "ShinR", "ShinL" },
	golem = { "Hips", "Torso", "Head", "Jaw", "ArmR", "ArmL", "ForeR", "ForeL", "LegR", "LegL", "ShinR", "ShinL" },
	drake = { "Body", "Neck1", "Neck2", "Head", "Jaw", "LegR1", "LegL1", "LegR2", "LegL2", "WingR", "WingL", "WingR2", "WingL2", "Tail1", "Tail5" },
	wyvern = { "Body", "Neck1", "Neck3", "Head", "Jaw", "LegR", "LegL", "ShinR", "ShinL", "WingR", "WingL", "WingR2", "WingL2", "Tail1", "Tail5" },
	wyrm = { "Seg1", "Seg7", "Head", "Petal1", "Petal2", "Petal3", "Petal4" },
	serpent = { "Coil", "Seg1", "Seg6", "Head", "Jaw", "Pulse1", "Pulse2" },
}
-- the gait each form walks with (the model's Gait: the kit's meshes go by it)
Colossi.GAIT = { giant = "stomp", golem = "golem", drake = "quad", wyvern = "stomp", wyrm = "serpent", serpent = "serpent" }
-- how tall each form stands as drawn (k = 1), when a body doesn't say (its `base`)
local BASE_H = { giant = 8.6, golem = 7.6, drake = 6.2, wyvern = 6.4, wyrm = 9.6, serpent = 8.2 }
Colossi.BASE_H = BASE_H
-- the dust round it (rate, lifetime, size)
local AURA = {
	frost = { 10, 2.4, 0.5 }, dust = { 6, 3, 0.9 }, motes = { 6, 2.2, 0.45 }, embers = { 16, 1.8, 0.35 },
	sparks = { 18, 0.9, 0.3 }, ash = { 12, 2.6, 0.5 }, sand = { 12, 2.2, 0.45 }, bubbles = { 8, 2.6, 0.45 },
}

-- which one a model is, for client/ColossusAnim, and its colours and gait into its definition. (Its
-- body is a model of its own, tools/blender/mk_fam_boss6.py; Colossi.plans draws the plain one.)
function Colossi.mark(model: Model, d: any, id: string)
	local B = Colossi.BODY[id]
	d.c, d.a, d.eye = B.c, B.a, B.e
	d.gait = Colossi.GAIT[B.form]
	model:SetAttribute("Colossus", id)
	model:SetAttribute("ColossusForm", B.form)
	-- (it is its own look: Monsters.bossDetail's kit pieces don't go on top)
	model:SetAttribute("BossDetail", true)
end

function Colossi.plans(PLANS: any, H: any)
	local makeRoot, joint, deco, eyes = H.makeRoot, H.joint, H.deco, H.eyes
	local A, shade, mix, roleFor = H.A, H.shade, H.mix, H.roleFor
	local M = H.M
	local SMOOTH, FABRIC, METAL, WOOD, SLATE, NEON, ICE, GLASS = M.SMOOTH, M.FABRIC, M.METAL, M.WOOD, M.SLATE, M.NEON, M.ICE, M.GLASS
	local ROCK, GRASS, SAND, BASALT = M.ROCK, M.GRASS, M.SAND, M.BASALT
	local BONE, GOLD, DARK = H.BONE, H.GOLD, H.DARK
	local WHITE = rgb(240, 242, 246)
	local STEEL = rgb(112, 120, 134)

	-- the dust round it, on its main part
	local function aura(ctx: any, part: BasePart, style: string, k: number)
		local st = AURA[style] or AURA.motes
		pcall(function()
			local d = ctx.d
			local em = Instance.new("ParticleEmitter")
			em.Name = "ColossusAura"
			em.Color = ColorSequence.new(d.eye, d.a)
			em.LightEmission = 0.5
			local u = ctx.s * k
			em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, st[3] * u), NumberSequenceKeypoint.new(1, 0) })
			em.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
			em.Rate = st[1]
			em.Lifetime = NumberRange.new(st[2] * 0.7, st[2])
			em.Speed = NumberRange.new(u * 0.3, u * 0.9)
			em.SpreadAngle = Vector2.new(180, 180)
			em.Acceleration = Vector3.new(0, u * 0.4, 0)
			em.Parent = part
		end)
	end

	-- ── giants and golems: one rig, built tall or broad ─────────────────────────
	local function giant(ctx: any, B: any, id: string)
		local d = ctx.d
		local golem = B.form == "golem"
		local k = B.h / (B.base or BASE_H[B.form])
		local function J(parent: BasePart, name: string, size: Vector3, at: Vector3, hang: Vector3, color: Color3, mat: Enum.Material?, shape: string?, rot: CFrame?, role: string?, jn: string): BasePart
			return joint(ctx, parent, name, size * k, at * k, hang * k, color, mat, shape, rot, role, jn)
		end
		local function D(parent: BasePart, name: string, size: Vector3, pos: Vector3, color: Color3, mat: Enum.Material?, shape: string?, rot: CFrame?, role: string?): BasePart
			return deco(ctx, parent, name, size * k, pos * k, color, mat, shape, rot, role)
		end
		local c, a, e = d.c, d.a, d.eye
		local skin = if id == "oldcairn" then ROCK elseif id == "bastion" then SLATE elseif id == "cinderjaw" then BASALT else SMOOTH
		local tw = if golem then 3.7 else 3.0
		local armLen = if B.hunch then 2.6 elseif golem then 1.8 else 2.0
		local armW = if golem then 1.25 else 0.95
		local legLen = if golem then 1.45 else 1.8
		local legW = if golem then 1.3 else 1.05
		makeRoot(ctx, V(2, 2, 1.4) * k, (if golem then 3.0 else 3.4) * k)
		local root = ctx.root
		local hips = J(root, "Pelvis", V(tw * 0.75, 1.0, 1.45), V(0, 0, 0), V(0, 0, 0), shade(c, 0.9), skin, nil, nil, nil, "Hips")
		local lean = if B.hunch then A(-24, 0, 0) else CFrame.identity
		local th = if golem then 2.7 else 2.4
		local torso = J(hips, "Torso", V(tw, th, if golem then 2.1 else 1.8), V(0, 0.45, 0), V(0, th / 2, 0), c, skin, nil, lean, nil, "Torso")
		-- the head (a golem's sits low between its shoulders)
		local hs = if golem then V(1.15, 1.0, 1.15) else V(1.3, 1.4, 1.3)
		-- (a hunched one holds its head up, to look ahead)
		local head = J(torso, "Head", hs, V(0, th / 2, if golem then -0.25 elseif B.hunch then -0.35 else -0.1), V(0, hs.Y / 2 - (if golem then 0.15 else 0), -0.05), shade(c, 1.04), skin, nil, if B.hunch then A(26, 0, 0) else nil, nil, "Head")
		local jaw: BasePart
		if B.chestJaw then
			-- (Cinderjaw's jaw is the furnace in its chest)
			jaw = J(torso, "ChestJaw", V(tw * 0.62, 0.55, 0.55), V(0, -0.35, -1.0), V(0, -0.2, -0.05), shade(c, 0.8), skin, nil, nil, nil, "Jaw")
		else
			jaw = J(head, "Jaw", V(hs.X * 0.85, 0.35, hs.Z * 0.75), V(0, -hs.Y / 2, -0.1), V(0, -0.12, -0.12), shade(c, 0.86), skin, nil, nil, nil, "Jaw")
		end
		eyes(ctx, head, V(0.3 * k, 0.12 * k, -hs.Z / 2 * k), (if golem then 0.2 else 0.25) * k)
		local arms, fores, fists, thighs, shins = {}, {}, {}, {}, {}
		for _, sd in { 1, -1 } do
			local nm = if sd > 0 then "R" else "L"
			local arm = J(torso, "UpperArm", V(armW, armLen, armW), V(sd * (tw / 2 + armW * 0.48), th / 2 - 0.45, 0), V(0, -armLen / 2, 0), c, skin, nil, A(0, 0, sd * 6), nil, "Arm" .. nm)
			D(arm, "Shoulder", V(armW * 1.4, armW * 1.05, armW * 1.4), V(0, armLen / 2 - 0.1, 0), shade(c, 0.96), skin, "ball")
			local fore = J(arm, "Forearm", V(armW * 0.95, armLen * 0.95, armW * 0.95), V(0, -armLen / 2, 0), V(0, -armLen * 0.475, 0), shade(c, 0.95), skin, nil, A(8, 0, 0), nil, "Fore" .. nm)
			local fist = D(fore, "Fist", V(armW * 1.25, armW * 1.15, armW * 1.25), V(0, -armLen * 0.475 - armW * 0.45, 0), shade(c, 0.9), skin)
			arms[sd], fores[sd], fists[sd] = arm, fore, fist
			local thigh = J(hips, "Thigh", V(legW, legLen, legW), V(sd * tw * 0.22, -0.35, 0), V(0, -legLen / 2, 0), shade(c, 0.92), skin, nil, nil, nil, "Leg" .. nm)
			local shin = J(thigh, "Shin", V(legW * 0.9, legLen * 0.95, legW * 0.9), V(0, -legLen / 2, 0), V(0, -legLen * 0.475, 0), shade(c, 0.88), skin, nil, nil, nil, "Shin" .. nm)
			D(shin, "Foot", V(legW * 1.1, 0.5, legW * 1.6), V(0, -legLen * 0.475 - 0.2, -0.3), shade(c, 0.8), skin)
			thighs[sd], shins[sd] = thigh, shin
		end
		local P = { root = root, hips = hips, torso = torso, head = head, jaw = jaw, arms = arms, fores = fores, fists = fists, thighs = thighs, shins = shins, tw = tw, th = th, hs = hs, armLen = armLen, armW = armW, legLen = legLen, legW = legW }

		if id == "rimeheart" then
			-- an ice crown, frost on its shoulders, a frozen heart, an icicle beard, an ice club
			for i = 1, 5 do
				local off = i - 3
				D(head, "Crystal", V(0.22, 0.55 + (2 - math.abs(off)) * 0.3, 0.22), V(off * 0.26, hs.Y / 2 + 0.25 + (2 - math.abs(off)) * 0.12, -0.15 + math.abs(off) * 0.12), e, ICE, nil, A(0, 0, -off * 14))
			end
			for _, sd in { 1, -1 } do
				for j = 1, 3 do
					D(arms[sd], "Frost", V(0.32, 0.8 + j * 0.2, 0.32), V(sd * (0.05 + j * 0.18), armLen / 2 + 0.45, -0.3 + j * 0.22), a, ICE, nil, A((j - 2) * 12, 0, -sd * (10 + j * 12)))
				end
				D(shins[sd], "Frost", V(legW * 0.8, legLen * 0.5, 0.25), V(0, 0.1, -legW * 0.45), mix(a, WHITE, 0.3), ICE)
			end
			D(torso, "Core", V(0.9, 0.9, 0.9), V(0, 0.2, -0.82), e, NEON, "ball")
			for i = 1, 4 do
				D(torso, "Vein", V(0.08, 0.9, 0.08), V(0, 0.2, -0.9), e, NEON, nil, A(0, 0, i * 45) * CFrame.new(0, 0.7 * ctx.s * k, 0))
			end
			for i = 1, 5 do
				D(jaw, "Icicle", V(0.16, 0.55 + (i % 2) * 0.3, 0.16), V((i - 3) * 0.2, -0.45, -0.3), mix(a, WHITE, 0.5), ICE)
			end
			D(head, "Mane", V(hs.X * 1.05, hs.Y * 1.1, 0.5), V(0, -0.1, hs.Z / 2 + 0.2), WHITE, FABRIC)
			D(head, "Brow", V(hs.X * 1.05, 0.25, 0.35), V(0, 0.3, -hs.Z / 2), WHITE, FABRIC)
			D(hips, "Belt", V(tw * 0.8, 0.3, 1.55), V(0, 0.35, 0), rgb(96, 84, 70), FABRIC)
			D(hips, "Pelt", V(tw * 0.8, 1.3, 0.2), V(0, -0.8, -0.78), rgb(228, 234, 240), FABRIC)
			D(hips, "Pelt", V(tw * 0.8, 1.3, 0.2), V(0, -0.8, 0.78), rgb(214, 222, 230), FABRIC)
			local haft = D(fists[1], "Haft", V(0.36, 0.36, 3.0), V(0, -0.15, -1.5), rgb(110, 90, 70), WOOD)
			D(haft, "Crystal", V(1.3, 1.3, 1.7), V(0, 0, -1.9), mix(a, WHITE, 0.2), ICE, nil, A(0, 0, 45))
			D(haft, "Crystal", V(0.5, 1.4, 0.5), V(0, 0.6, -1.9), e, ICE, nil, A(0, 0, 20))
		elseif id == "winterjarl" then
			-- the giant king: armour, a horned helm under a crown, a fur mantle, a braided beard, a great axe
			D(torso, "ChestPlate", V(tw + 0.15, th * 0.62, 1.95), V(0, 0.3, 0), STEEL, METAL)
			D(torso, "Rivet", V(0.25, 0.25, 0.25), V(0, 0.5, -1.0), GOLD, METAL, "ball")
			for _, sd in { 1, -1 } do
				local pd = D(arms[sd], "Pauldron", V(armW * 1.75, 0.7, armW * 1.75), V(sd * 0.1, armLen / 2 + 0.15, 0), STEEL, METAL)
				D(pd, "Spike", V(0.2, 0.7, 0.2), V(sd * 0.3, 0.6, 0), shade(STEEL, 1.2), METAL)
				D(fores[sd], "Bracer", V(armW * 1.08, armLen * 0.5, armW * 1.08), V(0, -0.2, 0), STEEL, METAL)
				D(shins[sd], "Greave", V(legW * 1.0, legLen * 0.6, legW * 1.0), V(0, 0.1, -0.05), STEEL, METAL)
				-- the horns off the helm
				local horn = D(head, "Horn", V(0.32, 1.0, 0.32), V(sd * 0.85, 0.7, 0), BONE, nil, nil, A(0, 0, -sd * 60))
				D(horn, "Horn", V(0.24, 0.8, 0.24), V(sd * 0.15, 0.7, 0), shade(BONE, 0.9), nil, nil, A(0, 0, sd * 40))
				D(jaw, "Braid", V(0.2, 1.0, 0.2), V(sd * 0.3, -1.25, -0.42), mix(e, WHITE, 0.6), FABRIC)
				D(jaw, "Bead", V(0.28, 0.28, 0.28), V(sd * 0.3, -1.8, -0.42), GOLD, METAL, "ball")
			end
			D(head, "Helm", V(hs.X * 1.1, hs.Y * 0.6, hs.Z * 1.1), V(0, hs.Y * 0.3, 0), STEEL, METAL)
			D(head, "NoseGuard", V(0.18, 0.6, 0.15), V(0, 0.05, -hs.Z / 2 - 0.05), STEEL, METAL)
			for i = 1, 6 do
				local ang = (i - 1) / 6 * math.pi * 2
				D(head, "CrownPoint", V(0.16, 0.45, 0.16), V(math.cos(ang) * 0.52, hs.Y * 0.7, math.sin(ang) * 0.52), GOLD, METAL)
			end
			D(jaw, "Beard", V(hs.X * 0.95, 1.2, 0.45), V(0, -0.6, -0.35), mix(e, WHITE, 0.6), FABRIC)
			D(torso, "Fur", V(tw + 0.6, 0.65, 2.3), V(0, th / 2 - 0.05, 0.1), rgb(222, 218, 206), FABRIC)
			J(torso, "Cape", V(tw + 0.3, 2.8, 0.22), V(0, th / 2 - 0.2, 1.0), V(0, -1.4, 0.05), rgb(70, 60, 90), FABRIC, nil, nil, nil, "Sway1")
			D(hips, "Belt", V(tw * 0.8, 0.35, 1.6), V(0, 0.35, 0), rgb(70, 52, 40), FABRIC)
			D(hips, "Buckle", V(0.55, 0.45, 0.12), V(0, 0.35, -0.82), GOLD, METAL)
			D(hips, "Kilt", V(tw * 0.85, 1.1, 1.6), V(0, -0.55, 0), rgb(60, 70, 96), FABRIC)
			-- the axe: a long haft out of its right fist, two blades at its end
			local haft = D(fists[1], "AxeHaft", V(0.32, 0.32, 5.0), V(0, -0.1, -2.2), rgb(90, 66, 46), WOOD)
			for _, up in { 1, -1 } do
				D(haft, "AxeBlade", V(0.2, 1.7, 1.5), V(0, up * 0.95, -2.0), shade(STEEL, 1.15), METAL)
				D(haft, "AxeEdge", V(0.12, 0.35, 1.6), V(0, up * 1.85, -2.0), e, NEON)
			end
		elseif id == "oldcairn" then
			-- a hunched mountain: boulders and moss and pines on its back, a cairn for a crown
			for _, sd in { 1, -1 } do
				D(arms[sd], "Boulder", V(1.4, 1.3, 1.4), V(sd * 0.25, armLen / 2 + 0.35, 0.1), shade(c, 0.9), ROCK, "ball")
				D(arms[sd], "Moss", V(1.2, 0.2, 1.2), V(0, armLen / 2 + 0.05, 0), a, GRASS)
				D(fists[sd], "Knuckle", V(armW * 1.3, 0.4, 0.5), V(0, -0.2, -armW * 0.6), shade(c, 0.75), ROCK)
			end
			D(torso, "Moss", V(tw * 0.9, 0.3, 1.6), V(0, th / 2 + 0.05, 0.1), a, GRASS)
			D(torso, "BackRock", V(tw * 0.8, th * 0.7, 0.6), V(0, 0.1, 1.0), shade(c, 0.85), ROCK)
			for i = 1, 3 do
				local x = (i - 2) * 0.9
				local pine = D(torso, "Pine", V(0.25, 0.9, 0.25), V(x, th / 2 + 0.5, 0.6 - math.abs(x) * 0.2), rgb(90, 66, 46), WOOD)
				D(pine, "PineTop", V(0.8, 0.8, 0.8), V(0, 0.7, 0), rgb(46, 92, 60), GRASS, nil, A(0, 45, 0))
				D(pine, "PineTop", V(0.5, 0.6, 0.5), V(0, 1.25, 0), rgb(56, 104, 66), GRASS, nil, A(0, 20, 0))
			end
			for i = 1, 3 do
				D(head, "Cairn", V(1.0 - i * 0.2, 0.3, 0.9 - i * 0.18), V(0, hs.Y / 2 + i * 0.28, 0.1), shade(c, 1 + i * 0.05), ROCK, nil, A(0, i * 25, 0))
			end
			D(head, "Brow", V(hs.X * 1.1, 0.35, 0.5), V(0, 0.3, -hs.Z / 2), shade(c, 0.85), ROCK)
			D(jaw, "Beard", V(hs.X * 0.9, 0.9, 0.35), V(0, -0.45, -0.35), a, GRASS)
			for i = 1, 3 do
				D(torso, "Vein", V(0.1, th * 0.5, 0.06), V((i - 2) * 0.7, 0, -0.92), e, NEON, nil, A(0, 0, (i - 2) * 25))
			end
			for i = 1, 4 do
				D(torso, "Bloom", V(0.25, 0.25, 0.25), V((i - 2.5) * 0.6, th / 2 + 0.25, 0.4), if i % 2 == 0 then rgb(255, 170, 200) else rgb(255, 230, 120), nil, "ball")
			end
		elseif id == "bastion" then
			-- the rock colossus: runes that glow, a tower for a head, slabs on its arms, stones going round it
			D(torso, "Rune", V(0.14, th * 0.6, 0.06), V(0, 0.1, -1.08), e, NEON)
			D(torso, "Rune", V(tw * 0.5, 0.14, 0.06), V(0, 0.45, -1.08), e, NEON)
			D(torso, "Rune", V(tw * 0.32, 0.14, 0.06), V(0, -0.35, -1.08), e, NEON)
			for _, sd in { 1, -1 } do
				D(torso, "Rune", V(0.14, 0.7, 0.06), V(sd * 0.55, -0.05, -1.08), e, NEON, nil, A(0, 0, sd * 30))
				D(arms[sd], "Pillar", V(0.7, 1.9, 0.7), V(sd * 0.1, armLen / 2 + 0.9, 0), shade(c, 1.08), SLATE)
				D(fores[sd], "Bulwark", V(0.45, armLen * 1.1, armW * 1.6), V(sd * (armW * 0.6 + 0.2), 0, 0), shade(c, 0.85), SLATE)
				D(fores[sd], "Rune", V(0.06, armLen * 0.7, 0.14), V(sd * (armW * 0.6 + 0.45), 0, 0), e, NEON)
				D(thighs[sd], "Rune", V(legW * 1.02, 0.14, legW * 1.02), V(0, 0, 0), e, NEON)
			end
			D(head, "Tower", V(hs.X * 1.05, 0.5, hs.Z * 1.05), V(0, hs.Y / 2 + 0.2, 0), shade(c, 1.05), SLATE)
			for i = 1, 4 do
				local ang = (i - 0.5) / 4 * math.pi * 2
				D(head, "Merlon", V(0.3, 0.35, 0.3), V(math.cos(ang) * 0.42, hs.Y / 2 + 0.6, math.sin(ang) * 0.42), shade(c, 1.1), SLATE)
			end
			D(head, "Slit", V(hs.X * 0.75, 0.16, 0.06), V(0, 0.08, -hs.Z / 2 - 0.02), e, NEON)
			-- (the stones going round its middle: client/ColossusAnim turns Whirl1)
			local hubPart = J(torso, "Hub", V(0.3, 0.3, 0.3), V(0, -0.2, 0), V(0, 0, 0), c, nil, nil, nil, nil, "Whirl1")
			hubPart.Transparency = 1
			for i = 1, 6 do
				local ang = i / 6 * math.pi * 2
				D(hubPart, "Stone", V(0.8, 0.7, 0.8), V(math.cos(ang) * (tw * 0.95), math.sin(i * 1.7) * 0.4, math.sin(ang) * (tw * 0.95)), shade(c, 0.9 + (i % 3) * 0.08), ROCK, nil, A(i * 20, i * 30, 0))
			end
		elseif id == "cinderjaw" then
			-- the cinder colossus: a furnace maw in its chest, a volcano for a head, lava in its cracks
			D(torso, "Furnace", V(tw * 0.6, 1.0, 0.2), V(0, -0.15, -1.0), a, NEON)
			for i = 1, 5 do
				D(torso, "Fang", V(0.2, 0.42, 0.2), V((i - 3) * 0.42, 0.42, -1.1), rgb(60, 56, 52), BASALT, nil, A(180, 0, 0))
				D(jaw, "Fang", V(0.2, 0.42, 0.2), V((i - 3) * 0.42, 0.3, -0.25), rgb(60, 56, 52), BASALT)
			end
			for i = 1, 3 do
				D(head, "Crater", V(hs.X * (1 - i * 0.2), 0.35, hs.Z * (1 - i * 0.2)), V(0, hs.Y / 2 + i * 0.3 - 0.1, 0), shade(c, 1 + i * 0.1), BASALT)
			end
			D(head, "Magma", V(0.45, 0.25, 0.45), V(0, hs.Y / 2 + 1.0, 0), a, NEON)
			for _, sd in { 1, -1 } do
				D(torso, "Vent", V(1.1, 0.5, 0.5), V(sd * 0.85, th / 2 + 0.4, 0.65), shade(c, 1.2), BASALT, "cyl", A(0, 0, 90))
				D(torso, "Vein", V(0.1, th * 0.7, 0.06), V(sd * 1.25, 0, -1.08), a, NEON, nil, A(0, 0, sd * 15))
				D(arms[sd], "Plate", V(armW * 1.15, armLen * 0.55, armW * 1.15), V(0, 0.2, 0), shade(c, 1.15), BASALT)
				D(arms[sd], "Vein", V(armW * 1.17, 0.1, armW * 1.17), V(0, -0.2, 0), a, NEON)
				D(fists[sd], "Knuckle", V(armW * 1.3, 0.3, 0.3), V(0, -0.1, -armW * 0.62), a, NEON)
				D(thighs[sd], "Vein", V(legW * 1.02, 0.1, legW * 1.02), V(0, 0.2, 0), a, NEON)
				D(shins[sd], "Plate", V(legW * 1.0, legLen * 0.5, legW * 1.0), V(0, 0.1, 0), shade(c, 1.15), BASALT)
			end
			D(torso, "Plate", V(tw * 1.02, 0.6, 2.15), V(0, th / 2 - 0.3, 0), shade(c, 1.15), BASALT)
		end
		aura(ctx, torso, B.aura, k)
		return P
	end

	-- ── winged ones: an ember wyrm on four legs, a wyvern on two ────────────────
	local function winged(ctx: any, B: any, id: string)
		local d = ctx.d
		local quad = B.form == "drake"
		local bone = B.bone == true
		local k = B.h / (B.base or BASE_H[B.form])
		local function J(parent: BasePart, name: string, size: Vector3, at: Vector3, hang: Vector3, color: Color3, mat: Enum.Material?, shape: string?, rot: CFrame?, role: string?, jn: string): BasePart
			return joint(ctx, parent, name, size * k, at * k, hang * k, color, mat, shape, rot, role, jn)
		end
		local function D(parent: BasePart, name: string, size: Vector3, pos: Vector3, color: Color3, mat: Enum.Material?, shape: string?, rot: CFrame?, role: string?): BasePart
			return deco(ctx, parent, name, size * k, pos * k, color, mat, shape, rot, role)
		end
		local c, a, e = d.c, d.a, d.eye
		local bl = if quad then 5.4 else 4.6 -- body length
		makeRoot(ctx, V(2.6, 2.2, bl * 0.8) * k, (if quad then 3.0 else 3.8) * k)
		local root = ctx.root
		local body: BasePart
		if bone then
			-- (a spine, with ribs round a grey fire)
			body = J(root, "Spine", V(0.8, 0.8, bl), V(0, 0.6, 0), V(0, 0, 0), c, nil, nil, A(12, 0, 0), roleFor("spine_z"), "Body")
			for i = 1, 5 do
				local z = -bl * 0.32 + (i - 1) * bl * 0.15
				for _, sd in { 1, -1 } do
					local rib = D(body, "Rib", V(0.24, 1.5, 0.24), V(sd * 0.7, -0.55, z), c, nil, nil, A(0, 0, -sd * 28))
					D(rib, "Rib", V(0.22, 1.2, 0.22), V(sd * -0.25, -1.1, 0), shade(c, 0.95), nil, nil, A(0, 0, sd * 50))
				end
				D(body, "Vertebra", V(0.35, 0.5, 0.35), V(0, 0.55, z), shade(c, 1.05))
			end
			D(body, "Sternum", V(0.4, 0.3, bl * 0.65), V(0, -2.1, -0.2), shade(c, 0.95))
			D(body, "Core", V(1.5, 1.5, 1.5), V(0, -1.0, -0.3), e, NEON, "ball").Transparency = 0.3
			D(body, "Core", V(0.8, 1.2, 0.8), V(0, -0.6, 0.6), mix(e, a, 0.4), NEON, "ball").Transparency = 0.4
		else
			body = J(root, "Body", V(2.8, 2.4, bl), V(0, 0, 0), V(0, 0, 0), c, nil, nil, if quad then nil else A(14, 0, 0), nil, "Body")
			D(body, "Belly", V(2.3, 0.4, bl * 0.85), V(0, -1.15, -0.1), if quad then shade(a, 0.75) else mix(c, a, 0.35), if quad then NEON else nil)
			for i = 1, (if quad then 8 else 6) do
				local z = -bl * 0.42 + (i - 1) * bl * 0.12
				local sp = D(body, "Spine", V(0.25, 0.8 - math.abs(i - 4) * 0.06, 0.5), V(0, 1.4, z), shade(c, 0.8), nil, nil, A(-20, 0, 0))
				if quad then
					D(sp, "Ember", V(0.18, 0.2, 0.18), V(0, 0.45, -0.05), a, NEON)
				end
			end
		end
		-- the neck and head
		local nn = if quad then 2 else 3
		local prev = body
		local at = if bone then V(0, 0.1, -bl / 2) else V(0, 0.6, -bl / 2 + 0.2)
		local nw = if bone then 0.6 elseif quad then 1.75 else 1.45
		for i = 1, nn do
			local len = if quad then 2.0 else 1.6
			-- (an S: up from the shoulders, then levelling to the head)
			local up = if quad then (if i == 1 then 34 else 8) else (if i == 1 then 26 elseif i == 2 then 6 else -18)
			local seg = J(prev, if bone then "Vertebra" else "Neck", V(nw, nw, len), at, V(0, 0, -len / 2), if i % 2 == 0 then shade(c, 0.95) else c, nil, nil, A(up, 0, 0), roleFor("neck"), "Neck" .. i)
			if bone then
				D(seg, "Vertebra", V(0.9, 0.9, 0.35), V(0, 0, 0), shade(c, 1.05))
			end
			prev = seg
			at = V(0, 0, -len / 2)
		end
		local hl = if quad then 2.8 else 2.2
		local head = J(prev, if bone then "Skull" else "DragonHead", V(if quad then 2.0 else 1.6, if quad then 1.5 else 1.3, hl), at, V(0, 0.1, -hl / 2), shade(c, 1.05), nil, nil, A(if quad then -40 else -16, 0, 0), if bone then roleFor("skull") else roleFor("head_beast"), "Head")
		local jaw = J(head, "Jaw", V(1.3, 0.4, hl * 0.85), V(0, -0.6, hl * 0.3), V(0, -0.12, -hl * 0.42), shade(c, 0.85), nil, nil, nil, roleFor("jaw_beast"), "Jaw")
		eyes(ctx, head, V(0.52 * k, 0.28 * k, -0.2 * k), 0.24 * k)
		for i = 1, 4 do
			D(jaw, "Fang", V(0.14, 0.35, 0.14), V((i - 2.5) * 0.3, 0.3, -hl * 0.75), BONE)
		end
		if bone then
			for _, sd in { 1, -1 } do
				D(head, "Socket", V(0.45, 0.45, 0.2), V(sd * 0.5, 0.25, -0.35), DARK)
			end
			D(jaw, "Ember", V(0.3, 0.6, 0.3), V(0, -0.45, -hl * 0.6), e, NEON).Transparency = 0.25
		end
		-- the legs
		local legs = {}
		if quad then
			for _, row in { { 1, -bl * 0.32, 1.0 }, { 2, bl * 0.32, 1.15 } } do
				for _, sd in { 1, -1 } do
					local nm = (if sd > 0 then "LegR" else "LegL") .. row[1]
					local leg = J(body, "Leg", V(0.95 * row[3], 2.6, 1.05 * row[3]), V(sd * 1.3, -0.7, row[2]), V(0, -1.3, 0), shade(c, 0.92), nil, nil, nil, roleFor("leg_quad"), nm)
					local paw = D(leg, "Paw", V(1.2 * row[3], 0.5, 1.5 * row[3]), V(0, -1.4, -0.25), shade(c, 0.8))
					for i = 1, 3 do
						D(paw, "Claw", V(0.16, 0.16, 0.5), V((i - 2) * 0.35, -0.1, -0.85), BONE, nil, nil, A(-20, 0, 0))
					end
					legs[nm] = leg
				end
			end
		else
			for _, sd in { 1, -1 } do
				local nm = if sd > 0 then "R" else "L"
				local thigh = J(body, if bone then "BoneThigh" else "Thigh", V(if bone then 0.5 else 1.15, 2.1, if bone then 0.5 else 1.35), V(sd * 1.05, -0.9, bl * 0.18), V(0, -1.05, 0), shade(c, 0.92), nil, nil, A(-14, 0, 0), nil, "Leg" .. nm)
				local shin = J(thigh, if bone then "BoneShin" else "Shin", V(if bone then 0.4 else 0.75, 2.2, if bone then 0.4 else 0.8), V(0, -1.05, 0), V(0, -1.1, 0), shade(c, 0.88), nil, nil, A(26, 0, 0), nil, "Shin" .. nm)
				local foot = D(shin, "Talon", V(1.0, 0.35, 1.3), V(0, -1.2, -0.35), shade(c, 0.8), nil, nil, A(-12, 0, 0))
				for i = 1, 3 do
					D(foot, "Claw", V(0.15, 0.15, 0.55), V((i - 2) * 0.32, -0.05, -0.8), BONE, nil, nil, A(-25, 0, 0))
				end
				legs["Leg" .. nm] = thigh
			end
		end
		-- the wings: an arm and a hand, with skin between
		local span = if quad then 4.2 else 4.8
		local skinC = if bone then rgb(70, 70, 80) elseif id == "stormcrown" then shade(c, 0.8) else shade(c, 0.75)
		for _, sd in { 1, -1 } do
			local nm = if sd > 0 then "R" else "L"
			local wa = J(body, if bone then "WingBone" else "WingArm", V(span, 0.4, 0.5), V(sd * 1.2, 1.0, -bl * 0.18), V(sd * span / 2, 0, 0), c, nil, nil, A(0, -sd * 10, sd * 24), nil, "Wing" .. nm)
			local wh = J(wa, if bone then "WingBone" else "WingHand", V(span, 0.3, 0.4), V(sd * span / 2, 0, 0), V(sd * span / 2, 0, 0), shade(c, 0.95), nil, nil, A(0, -sd * 22, -sd * 12), nil, "Wing" .. nm .. "2")
			D(wh, "Claw", V(0.25, 0.25, 0.7), V(sd * span / 2, 0, -0.3), BONE, nil, nil, A(-20, 0, 0))
			if bone then
				-- (torn: three panels with gaps, see-through)
				for i = 1, 3 do
					local panel = D(wa, "Tatter", V(span * 0.3, 0.08, 2.6 - i * 0.4), V(sd * (-span / 2 + span * (i - 0.5) / 3), 0, 1.3 - i * 0.2), skinC, FABRIC)
					panel.Transparency = 0.35
					local p2 = D(wh, "Tatter", V(span * 0.28, 0.08, 2.2 - i * 0.5), V(sd * (-span / 2 + span * (i - 0.5) / 3), 0, 1.1 - i * 0.25), skinC, FABRIC)
					p2.Transparency = 0.4
					D(wh, "Finger", V(0.14, 0.14, 2.4), V(sd * (-span / 2 + span * i / 3), 0, 1.1), c, nil, nil, A(0, sd * 12, 0))
				end
			else
				D(wa, "Membrane", V(span, 0.1, 2.6), V(0, -0.05, 1.35), skinC, FABRIC)
				D(wh, "Membrane", V(span, 0.1, 2.2), V(0, -0.05, 1.15), skinC, FABRIC)
				D(wh, "WingEdge", V(span, 0.12, 0.14), V(0, -0.05, 2.25), a, NEON)
				for i = 1, 2 do
					D(wh, "Finger", V(0.16, 0.16, 2.2), V(sd * (-span / 2 + span * i / 3), 0, 1.1), shade(c, 1.1), nil, nil, A(0, sd * 10, 0))
				end
				if id == "stormcrown" then
					-- (lightning across its wings)
					for i = 1, 3 do
						D(wa, "Bolt", V(span * 0.3, 0.14, 0.14), V(sd * (-span / 2 + span * (i - 0.5) / 3), 0.02, 0.8 + (i % 2) * 0.6), e, NEON, nil, A(0, (if i % 2 == 0 then 35 else -35), 0))
					end
				end
			end
		end
		-- the tail
		local tprev = body
		local tat = if bone then V(0, 0, bl / 2) else V(0, 0.1, bl / 2 - 0.2)
		local tw = if bone then 0.5 else 1.3
		local tip = body
		for i = 1, 5 do
			local f = 1 - (i - 1) * 0.16
			local len = if quad then 1.3 else 1.5
			local seg = J(tprev, if bone then "Vertebra" else "Tail", V(tw * f, tw * f * 0.9, len), tat, V(0, 0, len / 2), if i % 2 == 0 then shade(c, 0.94) else c, nil, nil, A(if i == 1 then (if quad then 8 else -6) else 6, 0, 0), roleFor("tail"), "Tail" .. i)
			if bone then
				D(seg, "Vertebra", V(0.8 * f, 0.25, 0.3), V(0, 0, 0), shade(c, 1.05))
			elseif i < 5 then
				D(seg, "Spine", V(0.2, 0.55 * f, 0.4), V(0, tw * f * 0.55, 0), shade(c, 0.8), nil, nil, A(-20, 0, 0))
			end
			tprev = seg
			tat = V(0, 0, len / 2)
			tip = seg
		end
		local P = { root = root, body = body, head = head, jaw = jaw, legs = legs, tip = tip }

		if id == "ashmaw" then
			-- horns swept back, embers at its nose, a spiked tail
			for _, sd in { 1, -1 } do
				local horn = D(head, "Horn", V(0.32, 0.32, 1.5), V(sd * 0.5, 0.6, 0.6), shade(BONE, 0.55), nil, nil, A(30, sd * 20, 0))
				D(horn, "Horn", V(0.22, 0.22, 1.0), V(0, 0.15, 0.95), shade(BONE, 0.45), nil, nil, A(-15, 0, 0))
				D(head, "Horn", V(0.2, 0.2, 0.8), V(sd * 0.75, 0.1, 0.5), shade(BONE, 0.5), nil, nil, A(10, sd * 45, 0))
				D(head, "Nostril", V(0.2, 0.15, 0.1), V(sd * 0.3, 0.2, -hl / 2 - 0.02), a, NEON)
			end
			for i = 1, 3 do
				D(tip, "Spike", V(0.2, 0.7, 0.2), V(0, 0.4, -0.4 + i * 0.4), shade(BONE, 0.6), nil, nil, A(-25, 0, 0))
			end
		elseif id == "stormcrown" then
			-- a crown of horns with sparks at their tips, a storm vane on its tail, clouds on its back
			for i = 1, 6 do
				local ang = (i - 0.5) / 6 * math.pi * 2
				local horn = D(head, "Horn", V(0.2, 0.9, 0.2), V(math.cos(ang) * 0.55, 0.75, 0.3 + math.sin(ang) * 0.55), shade(c, 1.4), nil, nil, A(math.sin(ang) * 25, 0, -math.cos(ang) * 25))
				D(horn, "Spark", V(0.22, 0.22, 0.22), V(0, 0.5, 0), e, NEON, "ball")
			end
			D(tip, "Vane", V(0.12, 1.6, 1.3), V(0, 0, 0.6), shade(c, 1.2))
			D(tip, "Vane", V(1.6, 0.12, 1.3), V(0, 0, 0.6), shade(c, 1.2))
			D(tip, "Bolt", V(0.16, 1.7, 0.16), V(0, 0, 1.25), e, NEON)
			D(body, "Core", V(0.9, 0.9, 0.9), V(0, -0.4, -bl / 2 + 0.1), e, NEON, "ball")
			for i = 1, 3 do
				local cl = D(body, "Cloud", V(1.4, 0.9, 1.4), V((i - 2) * 0.8, 1.5, -0.6 + i * 0.6), WHITE, nil, "ball")
				cl.Transparency = 0.35
			end
		elseif id == "oldmarrow" then
			-- bone spikes down its tail, grey fire in its eyes
			for _, sd in { 1, -1 } do
				D(head, "Horn", V(0.25, 0.25, 1.2), V(sd * 0.55, 0.5, 0.7), shade(c, 0.9), nil, nil, A(35, sd * 25, 0))
			end
			for i = 1, 3 do
				D(tip, "Spike", V(0.15, 0.6, 0.15), V(0, 0.3, -0.4 + i * 0.4), c, nil, nil, A(-30, 0, 0))
			end
		end
		aura(ctx, body, B.aura, k)
		return P
	end

	-- ── a sand wyrm, rearing out of the road ────────────────────────────────────
	local function wyrm(ctx: any, B: any, _id: string)
		local d = ctx.d
		local k = B.h / (B.base or BASE_H.wyrm)
		local function J(parent: BasePart, name: string, size: Vector3, at: Vector3, hang: Vector3, color: Color3, mat: Enum.Material?, shape: string?, rot: CFrame?, role: string?, jn: string): BasePart
			return joint(ctx, parent, name, size * k, at * k, hang * k, color, mat, shape, rot, role, jn)
		end
		local function D(parent: BasePart, name: string, size: Vector3, pos: Vector3, color: Color3, mat: Enum.Material?, shape: string?, rot: CFrame?, role: string?): BasePart
			return deco(ctx, parent, name, size * k, pos * k, color, mat, shape, rot, role)
		end
		local c, a, e = d.c, d.a, d.eye
		makeRoot(ctx, V(5, 1.6, 5) * k, 0.8 * k)
		local root = ctx.root
		-- the broken road round where it comes up
		for i = 1, 10 do
			local ang = i / 10 * math.pi * 2
			D(root, "Rubble", V(1.6, 0.4, 1.1), V(math.cos(ang) * 4.0, -0.55 + (i % 2) * 0.15, math.sin(ang) * 4.0), rgb(62, 62, 66), SLATE, nil, A(math.sin(i * 1.3) * 25, -math.deg(ang), (if i % 2 == 0 then 18 else -14)))
		end
		D(root, "Mound", V(0.5, 6.6, 6.6), V(0, -0.6, 0), shade(c, 0.85), SAND, "cyl", A(0, 0, 90))
		local prev = root
		local at = V(0, -0.2, 0)
		for i = 1, 7 do
			local f = 1 - (i - 1) * 0.04
			local len = 1.35
			local seg = J(prev, "Ring", V(4.0 * f, len, 4.0 * f), at, V(0, len / 2, 0), if i % 2 == 0 then shade(c, 0.94) else c, SAND, nil, A(if i == 1 then 0 else -6.5, 0, 0), roleFor("segment"), "Seg" .. i)
			D(seg, "Band", V(4.1 * f, 0.22, 4.1 * f), V(0, -len / 2 + 0.1, 0), shade(c, 0.75), SAND)
			D(seg, "Plate", V(2.9 * f, len * 0.85, 0.5), V(0, 0, 1.95 * f), a, SLATE)
			D(seg, "Spine", V(0.3, 0.9, 0.3), V(0, 0.1, 2.25 * f), BONE, nil, nil, A(-55, 0, 0))
			prev = seg
			at = V(0, len / 2, 0)
		end
		-- the maw: its mouth is its top, four petals round it open to bite
		local head = J(prev, "Maw", V(4.4, 1.9, 4.4), at, V(0, 0.95, 0), shade(c, 1.05), SAND, nil, A(-18, 0, 0), roleFor("maw", "head_serpent"), "Head")
		D(head, "Throat", V(0.12, 3.0, 3.0), V(0, 0.92, 0), rgb(60, 20, 20), nil, "cyl", A(0, 0, 90))
		for i = 1, 10 do
			local ang = i / 10 * math.pi * 2
			D(head, "Tooth", V(0.22, 0.6, 0.22), V(math.cos(ang) * 1.5, 1.1, math.sin(ang) * 1.5), BONE, nil, nil, A(0, -math.deg(ang), 25))
		end
		for i = 1, 4 do
			local ang = (i - 0.5) / 4 * math.pi * 2
			local petal = J(head, "MawPetal", V(2.3, 1.9, 0.4), V(math.cos(ang) * 1.9, 0.95, math.sin(ang) * 1.9), V(0, 0.95, 0), shade(c, 0.95), SAND, nil, A(0, -math.deg(ang) + 90, 0) * A(-25, 0, 0), nil, "Petal" .. i)
			D(petal, "PetalTooth", V(1.8, 0.3, 0.2), V(0, 0.9, 0.22), BONE)
			D(petal, "PetalPlate", V(2.0, 1.5, 0.15), V(0, 0, -0.25), a, SLATE)
		end
		for i = 1, 4 do
			local ang = (i - 0.5) / 4 * math.pi * 2 + math.pi / 4
			D(head, "Eye", V(0.3, 0.3, 0.3), V(math.cos(ang) * 2.22, 0.1, math.sin(ang) * 2.22), e, NEON, "ball")
		end
		aura(ctx, root, B.aura, k)
		return { root = root, head = head }
	end

	-- ── a river serpent, coiled on the street with its neck raised ─────────────
	local function serpent(ctx: any, B: any, _id: string)
		local d = ctx.d
		local k = B.h / (B.base or BASE_H.serpent)
		local function J(parent: BasePart, name: string, size: Vector3, at: Vector3, hang: Vector3, color: Color3, mat: Enum.Material?, shape: string?, rot: CFrame?, role: string?, jn: string): BasePart
			return joint(ctx, parent, name, size * k, at * k, hang * k, color, mat, shape, rot, role, jn)
		end
		local function D(parent: BasePart, name: string, size: Vector3, pos: Vector3, color: Color3, mat: Enum.Material?, shape: string?, rot: CFrame?, role: string?): BasePart
			return deco(ctx, parent, name, size * k, pos * k, color, mat, shape, rot, role)
		end
		local c, a, e = d.c, d.a, d.eye
		makeRoot(ctx, V(4, 2, 4) * k, 1.0 * k)
		local root = ctx.root
		-- the coils: two loops on the ground, turning slowly (Coil)
		local coil = J(root, "CoilHub", V(0.3, 0.3, 0.3), V(0, -0.1, 0.8), V(0, 0, 0), c, nil, nil, nil, nil, "Coil")
		coil.Transparency = 1
		for loop = 1, 2 do
			local rad = if loop == 1 then 3.6 else 2.4
			local y = if loop == 1 then -0.1 else 1.3
			local n = if loop == 1 then 12 else 9
			local w = if loop == 1 then 1.8 else 1.6
			for i = 1, n do
				local ang = i / n * math.pi * 2
				local seg = D(coil, "Coil", V(w, w * 0.9, rad * 2 * math.pi / n + 0.35), V(math.cos(ang) * rad, y, math.sin(ang) * rad), if i % 2 == 0 then c else shade(c, 0.9), nil, nil, A(0, -math.deg(ang), 0))
				if i % 2 == 0 then
					D(seg, "Fin", V(0.12, w * 0.6, w * 0.9), V(0, w * 0.65, 0), a, GLASS).Transparency = 0.2
				end
				D(seg, "Belly", V(w * 0.3, w * 0.7, rad * 2 * math.pi / n + 0.3), V(-w * 0.45, -0.05, 0), mix(c, a, 0.45))
			end
		end
		-- the neck, rising from the front of the coils
		local prev = root
		local at = V(0, 1.2, -1.6)
		for i = 1, 6 do
			local f = 1 - (i - 1) * 0.06
			local len = 1.4
			local seg = J(prev, "Neck", V(1.7 * f, len, 1.6 * f), at, V(0, len / 2, 0), if i % 2 == 0 then shade(c, 0.94) else c, nil, nil, A(if i == 1 then 6 else -10, 0, 0), roleFor("segment"), "Seg" .. i)
			D(seg, "Fin", V(0.12, len * 0.8, 0.9 * f), V(0, 0, 1.0 * f), a, GLASS).Transparency = 0.2
			for _, sd in { 1, -1 } do
				D(seg, "Spot", V(0.06, 0.3, 0.3), V(sd * 0.86 * f, 0, -0.1), e, NEON)
			end
			D(seg, "Throat", V(1.2 * f, len * 0.95, 0.2), V(0, 0, -0.8 * f), mix(c, a, 0.45))
			prev = seg
			at = V(0, len / 2, 0)
		end
		local hl = 2.6
		local head = J(prev, "SerpentHead", V(1.9, 1.2, hl), at, V(0, 0.2, -hl / 2 + 0.3), shade(c, 1.05), nil, nil, A(58, 0, 0), roleFor("head_serpent"), "Head")
		local jaw = J(head, "Jaw", V(1.6, 0.4, hl * 0.85), V(0, -0.55, hl * 0.25), V(0, -0.12, -hl * 0.42), mix(c, a, 0.3), nil, nil, nil, roleFor("jaw_beast"), "Jaw")
		eyes(ctx, head, V(0.62 * k, 0.25 * k, -0.35 * k), 0.26 * k)
		for i = 1, 4 do
			D(jaw, "Fang", V(0.15, 0.4, 0.15), V((i - 2.5) * 0.35, 0.3, -hl * 0.72), BONE)
		end
		for _, sd in { 1, -1 } do
			local nm = if sd > 0 then 1 else 2
			local fin = J(head, "EarFin", V(0.12, 1.4, 1.5), V(sd * 0.95, 0.25, 0.4), V(0, 0.3, 0.55), a, GLASS, nil, A(-20, 0, -sd * 35), nil, "Pulse" .. nm)
			fin.Transparency = 0.15
			D(head, "Barbel", V(0.1, 0.1, 2.4), V(sd * 0.7, -0.3, -hl / 2 + 0.2), a, nil, nil, A(25, sd * 25, 0))
			D(head, "Horn", V(0.2, 0.2, 0.9), V(sd * 0.45, 0.6, 0.6), shade(BONE, 0.8), nil, nil, A(35, sd * 15, 0))
		end
		aura(ctx, head, B.aura, k)
		return { root = root, head = head, jaw = jaw }
	end

	local FORM = { giant = giant, golem = giant, drake = winged, wyvern = winged, wyrm = wyrm, serpent = serpent }
	PLANS.colossus = function(ctx: any)
		local id = ctx.b.colossus
		local B = Colossi.BODY[id or ""]
		if not B then
			PLANS.humanoid(ctx)
			return
		end
		local d = ctx.d
		Colossi.mark(ctx.model, d, id)
		FORM[B.form](ctx, B, id)
		ctx.hover = 0
	end
end

return Colossi
