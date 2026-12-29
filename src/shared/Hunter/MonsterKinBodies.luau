--[[
	THE NEWER FAMILIES' BODIES (Hunter/MonsterKin): seventeen plans, built from Parts on
	Motor6D joints with Hunter/Monsters' own helpers (handed in as H), so they stand, animate,
	take a boss's look and wear the mesh kit like every other kind.

		require(MonsterKinBodies)(PLANS, H)   adds PLANS.stag, .cinder, .hermit, .prism, .roller,
		                                      .puppet, .angler, .ray, .mask, .moth, .orrery,
		                                      .gourd, .jelly, .totem, .shaggy, .origami, .snail

	A plan reads ctx.b.kin (the kind's own knobs: MonsterKin.ROWS). The joints are the names
	client/MonsterAnim animates: Body, Torso, Head, Jaw, Neck, ArmR/ArmL, LegR/LegL, LegR1..,
	WingR/WingL, Tail.., Seg.., Tent.., Orb.., AntR/AntL, Abdomen; and the newer ones: Whirl1..,
	Tumble1.., Sway1.., Pulse1.., Lure, Curl. A part's NAME says which kit mesh it may wear
	(Hunter/MeshLibrary: Hoof, Fist, Horn, Fang, Crystal, Snout...); a name it doesn't know gets
	a soft mesh by its shape, and a ball stays a ball.
]]

return function(PLANS: any, H: any)
	local makeRoot, joint, deco, eyes = H.makeRoot, H.joint, H.deco, H.eyes
	local insectLeg, tailChain, tentacles, segmentChain = H.insectLeg, H.tailChain, H.tentacles, H.segmentChain
	local A, shade, mix, roleFor = H.A, H.shade, H.mix, H.roleFor
	local M = H.M
	local SMOOTH, FABRIC, METAL, WOOD, SLATE, NEON, ICE, GLASS = M.SMOOTH, M.FABRIC, M.METAL, M.WOOD, M.SLATE, M.NEON, M.ICE, M.GLASS
	local ROCK, LEAF, GRASS, CRACKED, BASALT = M.ROCK, M.LEAF, M.GRASS, M.CRACKED, M.BASALT
	local BONE, GOLD, DARK, IRON = H.BONE, H.GOLD, H.DARK, H.IRON
	local V = Vector3.new
	local function rgb(r: number, g: number, b: number): Color3
		return Color3.fromRGB(r, g, b)
	end
	local WHITE = rgb(244, 244, 240)

	local function kinOf(ctx: any): any
		return ctx.b.kin or {}
	end
	-- an unseen part on a joint: what goes round (or hangs) is welded to it
	local function hub(ctx: any, parent: BasePart, at: Vector3, jn: string, rot: CFrame?): BasePart
		local p = joint(ctx, parent, "Hub", V(0.2, 0.2, 0.2), at, V(0, 0, 0), ctx.d.c, nil, nil, rot, nil, jn)
		p.Transparency = 1
		return p
	end
	-- `n` pieces round a part's Y axis (radius r, height y): each one's X points out, its Z along the ring
	local function ring(ctx: any, parent: BasePart, n: number, r: number, y: number, size: Vector3, color: Color3, mat: Enum.Material?, name: string, shape: string?, tilt: number?, phase: number?)
		for i = 1, n do
			local a = (i - 1) / n * math.pi * 2 + (phase or 0)
			deco(ctx, parent, name, size, V(math.cos(a) * r, y, math.sin(a) * r), color, mat, shape, A(0, -math.deg(a), tilt or 0))
		end
	end
	-- the top end of a part, in another part's own space (over the kind's size)
	local function tipIn(ctx: any, space: BasePart, part: BasePart, down: boolean?): Vector3
		local w = (part.CFrame * CFrame.new(0, (if down then -1 else 1) * part.Size.Y / 2, 0)).Position
		return space.CFrame:PointToObjectSpace(w) / ctx.s
	end
	-- a lantern on a cord that swings (joint Sway<i>), hanging from `parent` at `at`
	local function lantern(ctx: any, parent: BasePart, at: Vector3, i: number, len: number, r: number, color: Color3)
		local cord = joint(ctx, parent, "Cord", V(0.05, len, 0.05), at, V(0, -len / 2, 0), DARK, nil, nil, nil, nil, "Sway" .. i)
		deco(ctx, cord, "LanternCap", V(r * 0.8, r * 0.25, r * 0.8), V(0, -len / 2, 0), shade(GOLD, 0.7), METAL)
		deco(ctx, cord, "Lantern", V(r, r, r), V(0, -len / 2 - r * 0.55, 0), color, NEON, "ball")
	end
	-- four legs under a body (LegR1/LegL1 in front, LegR2/LegL2 behind); returns the body and legs
	local function legs4(ctx: any, q: any, foot: string, footC: Color3): (BasePart, { BasePart })
		local d = ctx.d
		makeRoot(ctx, V(q.bw, q.bh, q.bl), q.leg + q.bh / 2)
		local root = ctx.root
		local body = joint(ctx, root, "Body", V(q.bw, q.bh, q.bl), V(0, 0, 0), V(0, 0, 0), d.c, q.mat, nil, nil, nil, "Body")
		local legs = {}
		for k = 1, 2 do
			local z = if k == 1 then -q.bl / 2 + q.inset else q.bl / 2 - q.inset
			for _, sd in { 1, -1 } do
				local nm = (if sd > 0 then "LegR" else "LegL") .. k
				local L = q.leg + 0.25
				local leg = joint(ctx, root, nm, V(q.legW, L, q.legW * 1.1), V(sd * q.bw * q.legX, -q.bh / 2 + 0.15, z), V(0, -L / 2, 0), q.legC or d.c, q.mat, nil, nil, nil, nm)
				deco(ctx, leg, foot, V(q.legW * 1.25, 0.28, q.legW * 1.4), V(0, -L / 2 + 0.12, -0.05), footC)
				table.insert(legs, leg)
			end
		end
		return body, legs
	end

	-- ── gloomhorns: dusk stags, lanterns in their antlers ─────────────────────────
	PLANS.stag = function(ctx)
		local d, k = ctx.d, kinOf(ctx)
		local bulk = k.bulk or 1
		local q = { bw = 1.15 * bulk, bh = 1.2 * bulk, bl = 3.0 * bulk, leg = 2.4, legW = 0.28 * bulk, legX = 0.34, inset = 0.45, legC = shade(d.c, 0.8) }
		local body, legs = legs4(ctx, q, "Hoof", DARK)
		deco(ctx, body, "Chest", V(q.bw * 1.05, q.bh * 1.05, q.bl * 0.4), V(0, 0.05, -q.bl * 0.28), shade(d.c, 1.1))
		deco(ctx, body, "Belly", V(q.bw * 0.8, 0.18, q.bl * 0.7), V(0, -q.bh / 2 + 0.04, 0), mix(d.c, d.a, 0.35))
		deco(ctx, body, "Rump", V(q.bw * 0.9, q.bh * 0.6, 0.2), V(0, 0.12, q.bl / 2 - 0.05), mix(d.c, WHITE, 0.55))
		local neck = joint(ctx, body, "Neck", V(0.5 * bulk, 1.7, 0.6 * bulk), V(0, q.bh * 0.25, -q.bl / 2 + 0.35), V(0, 0.8, 0), d.c, nil, nil, A(-28, 0, 0), roleFor("neck"), "Neck")
		local head = joint(ctx, neck, "Head", V(0.62, 0.62, 1.0), V(0, 0.8, 0), V(0, 0.12, -0.38), d.c, nil, nil, A(36, 0, 0), nil, "Head")
		deco(ctx, head, "Snout", V(0.42, 0.38, 0.55), V(0, -0.12, -0.62), shade(d.c, 1.05))
		deco(ctx, head, "Nose", V(0.26, 0.16, 0.1), V(0, -0.02, -0.9), DARK)
		joint(ctx, head, "Jaw", V(0.34, 0.12, 0.6), V(0, -0.3, -0.3), V(0, -0.04, -0.28), shade(d.c, 0.85), nil, nil, nil, nil, "Jaw")
		local earL = if k.bigEars then 0.72 else 0.48
		for _, sd in { 1, -1 } do
			deco(ctx, head, "Ear", V(0.16, earL, 0.1), V(sd * 0.36, 0.26, 0.25), d.c, nil, nil, A(0, 0, -sd * 62))
		end
		eyes(ctx, head, V(0.26, 0.12, -0.3), 0.13)
		-- antlers: a beam each side, tines up its front
		local tines, tinesList = k.tines or 0, {}
		if tines > 0 then
			local a = 0.75 + tines * 0.12
			for _, sd in { 1, -1 } do
				local beam = deco(ctx, head, "Antler", V(0.13, 1.3 * a, 0.13), V(sd * 0.22, 0.3 + 0.6 * a, 0.2), d.a, nil, nil, A(18, 0, -sd * 28))
				for i = 1, tines do
					local y = -0.45 * a + i * (1.1 * a / tines)
					local t = deco(ctx, beam, "Tine", V(0.09, 0.55 * a, 0.09), V(sd * 0.12, y, -0.1), d.a, nil, nil, A(-30, 0, -sd * (22 + i * 7)))
					table.insert(tinesList, t)
				end
			end
		end
		-- lanterns hanging from the tines (they swing)
		for i = 1, math.min(k.lanterns or 0, #tinesList, 8) do
			-- (the top tines first, one side then the other: tinesList holds the right beam's, then the left's)
			local up = (i - 1) // 2
			local t = if i % 2 == 1 then tinesList[tines - up] else tinesList[2 * tines - up]
			if t then
				lantern(ctx, head, tipIn(ctx, head, t), i, 0.5, 0.3, d.eye)
			end
		end
		local tail = joint(ctx, body, "Tail", V(0.26, 0.42, 0.3), V(0, q.bh * 0.32, q.bl / 2), V(0, 0, 0.12), mix(d.c, WHITE, 0.7), nil, nil, A(-30, 0, 0), nil, "Tail")
		local _ = tail
		if k.spots then
			for i = 1, 3 do
				for _, sd in { 1, -1 } do
					deco(ctx, body, "Spot", V(0.18, 0.18, 0.18), V(sd * q.bw * 0.48, 0.15 + (i % 2) * 0.2, -0.8 + i * 0.5), mix(d.c, WHITE, 0.7), nil, "ball")
				end
			end
		end
		if k.collar then
			for i = 1, 7 do
				local a = (i - 1) / 7 * math.pi * 2
				deco(ctx, neck, "Bead", V(0.16, 0.16, 0.16), V(math.cos(a) * 0.32, -0.45, math.sin(a) * 0.36), d.eye, NEON, "ball")
			end
		end
		if k.mane then
			deco(ctx, neck, "Ruff", V(0.95 * bulk, 1.1, 0.95 * bulk), V(0, -0.2, 0.05), shade(d.c, 0.75), FABRIC)
		end
		if k.thorns then
			for i = 1, 6 do
				deco(ctx, body, "Thorn", V(0.14, 0.7, 0.14), V(((i % 2) - 0.5) * 0.3, q.bh / 2 + 0.25, -q.bl * 0.4 + (i - 1) * q.bl * 0.16), shade(d.a, 0.7), WOOD, nil, A(-25, 0, ((i % 2) - 0.5) * 30))
			end
		end
		if k.bark then
			for _, leg in legs do
				deco(ctx, leg, "Bark", V(q.legW * 1.3, 0.9, q.legW * 1.35), V(0, 0.4, 0), shade(d.a, 0.6), WOOD)
			end
			deco(ctx, body, "Bark", V(q.bw * 1.08, 0.35, q.bl * 0.7), V(0, q.bh * 0.4, 0.1), shade(d.a, 0.55), WOOD)
		end
		if k.runes then
			for _, sd in { 1, -1 } do
				deco(ctx, body, "Rune", V(0.05, 0.12, q.bl * 0.55), V(sd * (q.bw / 2 + 0.02), 0.1, 0), d.eye, NEON)
				deco(ctx, body, "Rune", V(0.05, 0.5, 0.1), V(sd * (q.bw / 2 + 0.02), 0.1, -0.4), d.eye, NEON)
			end
		end
		if k.crown then
			-- (a ring of light over the antlers, turning)
			local halo = hub(ctx, head, V(0, 1.75, 0.25), "Whirl1")
			ring(ctx, halo, 8, 0.85, 0, V(0.1, 0.1, 0.45), d.eye, NEON, "Halo")
			ring(ctx, halo, 4, 0.85, 0.2, V(0.08, 0.5, 0.08), d.eye, NEON, "Spire", nil, nil, math.pi / 4)
		end
		if k.mist then
			-- (see-through, and a mist that trails off its legs)
			for _, p in ctx.model:GetDescendants() do
				if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 0.95 and p.Material ~= NEON then
					p.Transparency = 0.4
					p.Material = GLASS
				end
			end
			for _, leg in legs do
				deco(ctx, leg, "Mist", V(0.7, 0.35, 0.7), V(0, -1.1, 0.25), mix(d.c, WHITE, 0.5), GLASS, "ball").Transparency = 0.6
			end
		end
		ctx.hover = 0
	end

	-- ── cinderfolk: walking coal, fire for hair ───────────────────────────────────
	PLANS.cinder = function(ctx)
		local d, k = ctx.d, kinOf(ctx)
		local bulk = k.bulk or 1
		local legL = 1.5
		makeRoot(ctx, V(1.8 * bulk, 2, 1.2 * bulk), legL + 1)
		local root = ctx.root
		local coal = if k.slag then BASALT else SLATE
		local glow = d.a
		for _, sd in { 1, -1 } do
			local nm = if sd > 0 then "LegR" else "LegL"
			local leg = joint(ctx, root, "CoalLeg", V(0.7 * bulk, legL + 0.2, 0.75 * bulk), V(sd * 0.52 * bulk, -0.85, 0), V(0, -(legL + 0.2) / 2, 0), d.c, coal, nil, nil, nil, nm)
			deco(ctx, leg, "Foot", V(0.85 * bulk, 0.3, 1.0 * bulk), V(0, -(legL + 0.2) / 2 + 0.15, -0.12), shade(d.c, 0.8), coal)
			deco(ctx, leg, "Seam", V(0.72 * bulk, 0.08, 0.77 * bulk), V(0, 0.1, 0), glow, NEON)
		end
		local torso = joint(ctx, root, "CoalTorso", V(1.8 * bulk, 1.8, 1.2 * bulk), V(0, -0.3, 0), V(0, 0.95, 0), d.c, coal, nil, nil, nil, "Torso")
		for i = -1, 1 do
			deco(ctx, torso, "Crack", V(0.1, 1.1, 0.06), V(i * 0.45 * bulk, 0.15, -0.61 * bulk), glow, NEON, nil, A(0, 0, i * 25 + 8))
		end
		deco(ctx, torso, "Shoulder", V(2.1 * bulk, 0.5, 1.3 * bulk), V(0, 0.75, 0), shade(d.c, 1.15), coal)
		local head = joint(ctx, torso, "CoalHead", V(0.95, 0.85, 0.9), V(0, 0.95, -0.05), V(0, 0.45, 0), d.c, coal, nil, nil, nil, "Head")
		eyes(ctx, head, V(0.22, 0.05, -0.46), 0.16)
		deco(ctx, head, "Mouth", V(0.45, 0.08, 0.05), V(0, -0.22, -0.46), glow, NEON)
		if k.wick then
			deco(ctx, head, "Wick", V(0.1, 0.35, 0.1), V(0, 0.6, 0), DARK)
			deco(ctx, head, "WickFlame", V(0.3, 0.3, 0.3), V(0, 0.9, 0), rgb(255, 230, 140), NEON, "ball")
		else
			local fl = k.flame or 1
			for _, x in { -0.25, 0, 0.25 } do
				local h = (if x == 0 then 1.1 else 0.75) * fl
				local f = deco(ctx, head, "Flame", V(0.32, h, 0.32), V(x, 0.42 + h / 2, 0.05), if x == 0 then rgb(255, 220, 120) else glow, NEON, nil, A(0, 45, -x * 40))
				f.Transparency = 0.15
			end
		end
		for _, sd in { 1, -1 } do
			local nm = if sd > 0 then "ArmR" else "ArmL"
			local arm = joint(ctx, torso, "CoalArm", V(0.55 * bulk, 1.6, 0.55 * bulk), V(sd * (0.9 * bulk + 0.3), 0.6, 0), V(0, -0.8, 0), d.c, coal, nil, A(0, 0, sd * 8), nil, nm)
			if k.fists then
				deco(ctx, arm, "Slag", V(1.05 * bulk, 1.05 * bulk, 1.05 * bulk), V(0, -1.0, 0), shade(d.c, 1.2), coal, "ball")
				deco(ctx, arm, "SlagGlow", V(0.5, 0.08, 0.5), V(0, -0.55, -0.3), glow, NEON)
			else
				deco(ctx, arm, "Fist", V(0.6 * bulk, 0.55, 0.6 * bulk), V(0, -0.95, 0), shade(d.c, 1.1), coal)
			end
			if sd > 0 and k.poker then
				local rod = deco(ctx, arm, "Poker", V(0.12, 2.6, 0.12), V(0, -1.0, -0.5), IRON, METAL, nil, A(-75, 0, 0))
				deco(ctx, rod, "PokerTip", V(0.18, 0.5, 0.18), V(0, 1.3, 0), rgb(255, 200, 90), NEON)
			end
			if sd > 0 and k.sack then
				deco(ctx, arm, "Lump", V(0.45, 0.45, 0.45), V(0, -1.25, -0.1), glow, CRACKED, "ball")
			end
		end
		if k.sack then
			deco(ctx, torso, "CoalSack", V(1.2, 1.3, 0.7), V(0, 0.1, 0.85), rgb(96, 80, 60), FABRIC)
			deco(ctx, torso, "SackStrap", V(0.18, 2.0, 1.3), V(0.3, 0.2, 0.05), rgb(70, 56, 44), FABRIC, nil, A(0, 0, 30))
		end
		if k.brazier then
			local bowl = deco(ctx, torso, "Brazier", V(0.6, 1.3, 1.3), V(0, 1.1, 0.75), IRON, METAL, "cyl", A(0, 0, 90))
			deco(ctx, bowl, "Blaze", V(0.9, 0.9, 0.9), V(0.55, 0, 0), rgb(255, 170, 60), NEON, "ball").Transparency = 0.2
		end
		if k.hood then
			deco(ctx, head, "AshHood", V(1.25, 1.1, 1.15), V(0, 0.1, 0.1), rgb(70, 64, 62), FABRIC)
			deco(ctx, torso, "AshRobe", V(2.0 * bulk, 1.2, 1.35 * bulk), V(0, -1.2, 0), rgb(64, 58, 56), FABRIC)
		end
		if k.furnace then
			local door = deco(ctx, torso, "FurnaceDoor", V(1.2, 1.0, 0.12), V(0, -0.05, -0.64 * bulk), IRON, METAL)
			for i = -1, 1 do
				deco(ctx, door, "Grate", V(0.12, 0.8, 0.06), V(i * 0.32, 0, -0.08), rgb(255, 150, 50), NEON)
			end
			for _, sd in { 1, -1 } do
				local ch = deco(ctx, torso, "Chimney", V(1.3, 0.45, 0.45), V(sd * 0.7 * bulk, 1.4, 0.3), IRON, METAL, "cyl", A(0, 0, 90))
				deco(ctx, ch, "Smoke", V(0.6, 0.6, 0.6), V(0.95, 0, 0), rgb(80, 76, 74), SMOOTH, "ball").Transparency = 0.45
			end
		end
		if (k.embers or 0) > 0 then
			local h = hub(ctx, torso, V(0, 0.4, 0), "Whirl1")
			ring(ctx, h, k.embers, 1.5 * bulk, 0, V(0.3, 0.3, 0.3), glow, NEON, "Ember", "ball")
		end
		if k.crown then
			ring(ctx, head, 6, 0.45, 0.95, V(0.14, 0.75, 0.14), rgb(255, 210, 90), NEON, "FlameCrown", nil, 12)
			deco(ctx, torso, "AshCape", V(2.0 * bulk, 2.9, 0.14), V(0, -0.35, 0.68 * bulk), rgb(56, 50, 50), FABRIC)
		end
		ctx.hover = 0
	end

	-- ── shell hermits: crabs in borrowed houses ─────────────────────────────────
	PLANS.hermit = function(ctx)
		local d, k = ctx.d, kinOf(ctx)
		makeRoot(ctx, V(1.5, 0.7, 1.5), 0.85)
		local root = ctx.root
		local body = joint(ctx, root, "Body", V(1.5, 0.65, 1.2), V(0, 0, 0), V(0, 0, 0), d.c, nil, nil, nil, nil, "Body")
		deco(ctx, body, "Brow", V(1.2, 0.2, 0.3), V(0, 0.25, -0.5), shade(d.c, 1.1))
		for i = 1, 3 do
			for _, sd in { 1, -1 } do
				insectLeg(ctx, body, (if sd > 0 then "LegR" else "LegL") .. i, V(sd * 0.65, -0.1, -0.35 + (i - 1) * 0.38), sd, -20 + (i - 1) * 25, 35, 0.75, 0.16, shade(d.c, 0.9), 0, 0.5)
			end
		end
		for _, sd in { 1, -1 } do
			local big = if sd > 0 then (k.bigClaw or 1.3) else 0.8
			local nm = if sd > 0 then "ArmR" else "ArmL"
			local arm = joint(ctx, body, "ClawArm", V(0.25 * big, 0.25 * big, 0.8 * big), V(sd * 0.55, 0.05, -0.55), V(0, 0, -0.4 * big), shade(d.c, 1.05), nil, nil, A(10, sd * -25, 0), nil, nm)
			local claw = deco(ctx, arm, "Pincer", V(0.42 * big, 0.36 * big, 0.6 * big), V(0, 0, -0.65 * big), d.c, nil, nil, nil, roleFor("pincer"))
			deco(ctx, claw, "PincerJaw", V(0.16 * big, 0.12 * big, 0.45 * big), V(0, -0.2 * big, -0.15 * big), shade(d.c, 0.8))
			local stalk = joint(ctx, body, "Stalk", V(0.08, 0.55, 0.08), V(sd * 0.22, 0.3, -0.5), V(0, 0.27, 0), shade(d.c, 0.9), nil, nil, A(-10, 0, -sd * 10), nil, if sd > 0 then "AntR" else "AntL")
			deco(ctx, stalk, "Eye", V(0.18, 0.18, 0.18), V(0, 0.3, 0), d.eye, NEON, "ball")
		end
		-- the house on its back (it sways a little: Abdomen)
		local house = hub(ctx, body, V(0, 0.3, 0.35), "Abdomen")
		local kind, hs = k.house or "shell", k.houseSize or 1
		local sc = d.a
		if kind == "shell" or kind == "pebble" or kind == "bubble" then
			for i = 1, 4 do
				local f = (1 - (i - 1) * 0.2) * hs
				deco(ctx, house, "Whorl", V(1.4 * f, 1.4 * f, 1.4 * f), V(0, 0.45 * hs + (i - 1) * 0.42 * hs, 0.25 * hs + (i - 1) * 0.22 * hs), if i % 2 == 0 then sc else shade(sc, 0.86), nil, "ball")
			end
			deco(ctx, house, "ShellLip", V(1.3 * hs, 0.8 * hs, 0.2), V(0, 0.4 * hs, -0.45 * hs), shade(sc, 1.08))
			if kind == "pebble" then
				for i = 1, 5 do
					local a = i * 1.3
					deco(ctx, house, "Pebble", V(0.28, 0.2, 0.28), V(math.cos(a) * 0.55 * hs, 0.6 * hs + (i % 3) * 0.3, 0.3 + math.sin(a) * 0.5 * hs), rgb(140, 136, 128), ROCK)
				end
			elseif kind == "bubble" then
				for i = 1, 4 do
					deco(ctx, house, "Bubble", V(0.35, 0.35, 0.35), V((i - 2.5) * 0.3, 1.5 + i * 0.25, 0.6), rgb(200, 240, 255), GLASS, "ball").Transparency = 0.45
				end
			end
		elseif kind == "urn" then
			local urn = deco(ctx, house, "Urn", V(1.3, 1.3, 1.3), V(0, 0.6, 0.2), sc, SLATE, "ball")
			deco(ctx, urn, "UrnNeck", V(0.55, 0.6, 0.6), V(0, 0.15, 0.75), shade(sc, 0.9), SLATE, "cyl", A(90, 90, 0))
			deco(ctx, urn, "UrnBand", V(0.12, 1.32, 1.32), V(0, 0, 0), rgb(60, 40, 30), nil, "cyl", A(0, 90, 0))
		elseif kind == "helm" then
			local helm = deco(ctx, house, "HelmShell", V(1.5, 1.4, 1.6), V(0, 0.65, 0.2), sc, METAL)
			deco(ctx, helm, "Visor", V(1.1, 0.12, 0.08), V(0, 0.1, -0.81), DARK)
			deco(ctx, helm, "Plume", V(0.2, 0.8, 1.2), V(0, 0.95, 0.1), rgb(170, 40, 40), FABRIC)
			deco(ctx, helm, "Rivet", V(0.12, 0.12, 0.12), V(0.6, -0.4, -0.75), DARK, METAL, "ball")
		elseif kind == "bell" then
			local bell = deco(ctx, house, "BellHouse", V(1.5, 1.4, 1.4), V(0, 0.7, 0.2), sc, METAL, "cyl", A(0, 0, 90))
			deco(ctx, bell, "BellLip", V(0.2, 1.65, 1.65), V(-0.7, 0, 0), shade(sc, 0.85), METAL, "cyl")
			deco(ctx, bell, "BellTop", V(0.3, 0.4, 0.4), V(0.85, 0, 0), shade(sc, 0.8), METAL)
			local cl = joint(ctx, house, "Clapper", V(0.1, 0.6, 0.1), V(0, 0.4, 0.2), V(0, -0.3, 0), DARK, METAL, nil, nil, nil, "Sway1")
			deco(ctx, cl, "ClapperBall", V(0.25, 0.25, 0.25), V(0, -0.35, 0), shade(sc, 0.7), METAL, "ball")
		elseif kind == "coral" then
			deco(ctx, house, "Reef", V(1.4, 1.0, 1.4), V(0, 0.45, 0.2), sc, ROCK, "ball")
			for i = 1, 6 do
				local a = i / 6 * math.pi * 2
				local br = deco(ctx, house, "Coral", V(0.18, 0.9, 0.18), V(math.cos(a) * 0.45, 1.05, 0.2 + math.sin(a) * 0.45), shade(sc, 1.05), nil, nil, A(math.sin(a) * 25, 0, -math.cos(a) * 25))
				deco(ctx, br, "CoralTip", V(0.22, 0.22, 0.22), V(0, 0.5, 0), d.eye, NEON, "ball")
			end
		elseif kind == "anchor" then
			deco(ctx, house, "Barnacle", V(1.8, 1.8, 1.8), V(0, 0.75, 0.25), shade(sc, 1.1), SLATE, "ball")
			for i = 1, 5 do
				local a = i * 1.25
				deco(ctx, house, "BarnacleCup", V(0.35, 0.32, 0.32), V(math.cos(a) * 0.75, 1.1 + (i % 2) * 0.3, 0.25 + math.sin(a) * 0.7), rgb(210, 205, 190), nil, "cyl", A(0, 0, 90))
			end
			local arm: BasePart? = nil
			for _, m in ctx.model:GetDescendants() do
				if m:IsA("Motor6D") and m.Name == "ArmRJoint" then
					arm = m.Part1 :: BasePart
				end
			end
			if arm then
				local fl = deco(ctx, arm, "AnchorFluke", V(1.4, 0.25, 0.25), V(0, 0, -1.6), IRON, METAL)
				for _, sd in { 1, -1 } do
					deco(ctx, fl, "AnchorHook", V(0.22, 0.55, 0.22), V(sd * 0.65, 0.2, 0), IRON, METAL, nil, A(0, 0, -sd * 30))
				end
			end
		elseif kind == "palace" then
			local base = deco(ctx, house, "PalaceBase", V(1.9 * hs, 0.9 * hs, 1.9 * hs), V(0, 0.45 * hs, 0.2), sc, SLATE)
			deco(ctx, base, "Tower", V(0.8 * hs, 2.0 * hs, 0.8 * hs), V(0, 1.4 * hs, 0), shade(sc, 1.05), SLATE)
			deco(ctx, base, "Roof", V(1.0 * hs, 0.8 * hs, 1.0 * hs), V(0, 2.7 * hs, 0), rgb(60, 110, 150), SLATE, nil, A(0, 45, 0))
			for _, sd in { 1, -1 } do
				deco(ctx, base, "Turret", V(0.5 * hs, 1.2 * hs, 0.5 * hs), V(sd * 0.75 * hs, 0.95 * hs, 0.6 * hs), shade(sc, 0.95), SLATE)
				deco(ctx, base, "Window", V(0.2, 0.35, 0.06), V(sd * 0.25 * hs, 1.6 * hs, -0.42 * hs), d.eye, NEON)
			end
			deco(ctx, base, "Flag", V(0.05, 0.4, 0.6), V(0, 3.35 * hs, 0.3), rgb(190, 40, 40), FABRIC)
			deco(ctx, base, "Door", V(0.5, 0.6, 0.06), V(0, 0.1, -0.96 * hs), DARK)
		end
		ctx.hover = 0
	end

	-- ── glassborn: a crystal with shards going round it ─────────────────────────
	PLANS.prism = function(ctx)
		local d, k = ctx.d, kinOf(ctx)
		makeRoot(ctx, V(1.6, 2, 1.6), 1.5)
		local root = ctx.root
		local core = joint(ctx, root, "Prism", V(1.25, 1.25, 1.25), V(0, 0, 0), V(0, 0, 0), d.c, GLASS, nil, A(45, 0, 35), nil, "Torso")
		core.Transparency = 0.2
		deco(ctx, core, "Heart", V(0.6, 0.6, 0.6), V(0, 0, 0), d.eye, NEON, "ball")
		-- the long points above and below (a diamond)
		deco(ctx, root, "Point", V(0.6, 1.2, 0.6), V(0, 1.25, 0), d.a, GLASS, nil, A(0, 45, 0)).Transparency = 0.15
		deco(ctx, root, "Point", V(0.5, 1.0, 0.5), V(0, -1.2, 0), d.a, GLASS, nil, A(0, 45, 0)).Transparency = 0.15
		local n = k.orbs or 3
		for i = 1, math.min(n, 8) do
			local o = joint(ctx, root, "Orbit", V(0.1, 0.1, 0.1), V(0, 0, 0), V(0, 0, 0), d.c, nil, nil, A(0, i / n * 360, (i % 2) * 18 - 9), nil, "Orb" .. i)
			o.Transparency = 1
			local nm = if k.panes then "Pane" else "Crystal"
			local sz = if k.panes then V(0.08, 0.9, 0.7) else V(0.3, 0.75, 0.3)
			deco(ctx, o, nm, sz, V(1.7 + (i % 2) * 0.25, 0.1 * (i % 3), 0), if k.panes then mix(d.c, WHITE, 0.5) else d.a, GLASS, nil, A(0, 0, if k.panes then 0 else 15)).Transparency = 0.1
		end
		if k.glint then
			deco(ctx, root, "Glint", V(0.15, 0.15, 0.9), V(0, 0.2, -0.7), WHITE, NEON)
		end
		if k.quills then
			for i = 1, 6 do
				local a = i / 6 * math.pi * 2
				deco(ctx, core, "Quill", V(0.14, 0.14, 0.9), V(math.cos(a) * 0.55, math.sin(a) * 0.55, -0.4), d.a, GLASS, nil, A(math.sin(a) * 30, -math.cos(a) * 30, 0))
			end
		end
		if k.blades or k.halberd then
			for _, sd in { 1, -1 } do
				local nm = if sd > 0 then "ArmR" else "ArmL"
				local arm = joint(ctx, root, "ShardArm", V(0.3, 1.2, 0.3), V(sd * 1.0, 0.4, 0), V(0, -0.6, 0), d.c, GLASS, nil, A(0, 0, sd * 15), nil, nm)
				if k.halberd and sd > 0 then
					local pole = deco(ctx, arm, "GlassPole", V(0.14, 3.6, 0.14), V(0, -0.6, -0.3), d.a, GLASS)
					deco(ctx, pole, "HalberdBlade", V(0.1, 0.9, 0.8), V(0, 1.6, -0.35), WHITE, GLASS)
				elseif k.halberd then
					deco(ctx, arm, "Bulwark", V(0.15, 1.5, 1.2), V(-0.2, -0.7, -0.1), mix(d.c, WHITE, 0.4), GLASS)
				else
					deco(ctx, arm, "GlassBlade", V(0.1, 1.8, 0.4), V(0, -1.4, -0.1), d.a, GLASS).Transparency = 0.1
				end
			end
		end
		if k.iris then
			deco(ctx, root, "Iris", V(0.9, 0.9, 0.9), V(0, 0, -0.55), d.eye, NEON, "ball")
			deco(ctx, root, "Pupil", V(0.35, 0.35, 0.2), V(0, 0, -1.02), DARK)
			local lid = hub(ctx, root, V(0, 0, 0), "Tumble1")
			ring(ctx, lid, 10, 1.25, 0, V(0.12, 0.12, 0.5), d.a, GLASS, "Facet")
		end
		if (k.rings or 0) > 0 then
			for r = 1, k.rings do
				local h = hub(ctx, root, V(0, -0.4 - r * 0.5, 0), "Whirl" .. r)
				ring(ctx, h, 10, 1.1 + r * 0.45, 0, V(0.12, 0.12, 0.6), GOLD, METAL, "ChandelierRing")
				for i = 1, 5 do
					local a = i / 5 * math.pi * 2 + r
					local drop = deco(ctx, h, "DropCord", V(0.04, 0.5, 0.04), V(math.cos(a) * (1.1 + r * 0.45), -0.25, math.sin(a) * (1.1 + r * 0.45)), GOLD, METAL)
					deco(ctx, drop, "Drop", V(0.22, 0.45, 0.22), V(0, -0.45, 0), d.a, GLASS)
				end
			end
		end
		if k.crown then
			ring(ctx, root, 7, 0.6, 2.05, V(0.18, 0.9, 0.18), d.a, GLASS, "ShardCrown", nil, -10)
			deco(ctx, root, "Mantle", V(0.4, 2.4, 2.4), V(0, 0.75, 0), mix(d.c, WHITE, 0.3), GLASS, "cyl", A(0, 0, 90)).Transparency = 0.35
		end
		ctx.hover = 2.2
	end

	-- ── rollbacks: banded rollers ─────────────────────────────────────────────
	PLANS.roller = function(ctx)
		local d, k = ctx.d, kinOf(ctx)
		local q = { bw = 1.6, bh = 1.25, bl = 2.4, leg = 0.75, legW = 0.38, legX = 0.33, inset = 0.4, legC = shade(d.c, 0.85) }
		local body = legs4(ctx, q, "Paw", shade(d.c, 0.6))
		deco(ctx, body, "Belly", V(q.bw * 0.85, 0.2, q.bl * 0.8), V(0, -q.bh / 2 + 0.05, 0), mix(d.c, WHITE, 0.4))
		-- the banded shell: it rolls when it charges (Curl)
		local shell = hub(ctx, body, V(0, 0.15, 0), "Curl")
		local nb = k.bands or 4
		local bandC = if k.stone then rgb(120, 116, 110) else d.a
		local mat = if k.stone then ROCK else SLATE
		for i = 1, nb do
			local z = -q.bl * 0.45 + (i - 0.5) * (q.bl * 0.9 / nb)
			local c = if i % 2 == 0 then bandC else shade(bandC, 0.88)
			local top = deco(ctx, shell, "Band", V(q.bw * 0.75, 0.3, q.bl * 0.9 / nb + 0.04), V(0, q.bh * 0.62, z), c, mat)
			for _, sd in { 1, -1 } do
				deco(ctx, shell, "BandSide", V(0.3, q.bh * 0.7, q.bl * 0.9 / nb + 0.04), V(sd * q.bw * 0.5, q.bh * 0.2, z), c, mat, nil, A(0, 0, -sd * 22))
				deco(ctx, shell, "BandEdge", V(0.32, 0.32, q.bl * 0.9 / nb + 0.04), V(sd * q.bw * 0.43, q.bh * 0.57, z), c, mat, nil, A(0, 0, -sd * 55))
			end
			if k.spikes then
				deco(ctx, top, "Spike", V(0.16, 0.6, 0.16), V(0, 0.4, 0), BONE, nil, nil, A(-10, 0, 0))
			end
			if k.gems and i % 2 == 1 then
				deco(ctx, top, "Gem", V(0.28, 0.28, 0.28), V(0, 0.18, 0), d.eye, NEON, "ball")
			end
		end
		-- head: a long nose and tall ears
		local head = joint(ctx, body, "Head", V(0.75, 0.7, 0.8), V(0, 0.05, -q.bl / 2), V(0, 0, -0.35), d.c, nil, nil, A(-8, 0, 0), nil, "Head")
		deco(ctx, head, "Snout", V(0.34, 0.3, 0.8), V(0, -0.12, -0.7), shade(d.c, 1.05))
		deco(ctx, head, "Nose", V(0.22, 0.18, 0.1), V(0, -0.08, -1.12), DARK)
		joint(ctx, head, "Jaw", V(0.28, 0.1, 0.7), V(0, -0.3, -0.3), V(0, -0.04, -0.32), shade(d.c, 0.85), nil, nil, nil, nil, "Jaw")
		local ear = if k.bigEars then 0.75 else 0.5
		for _, sd in { 1, -1 } do
			deco(ctx, head, "Ear", V(0.22, ear, 0.12), V(sd * 0.25, 0.35 + ear * 0.35, 0.2), shade(d.c, 1.1), nil, nil, A(-10, 0, -sd * 18))
		end
		eyes(ctx, head, V(0.25, 0.08, -0.38), 0.11)
		deco(ctx, head, "HeadPlate", V(0.6, 0.15, 0.6), V(0, 0.38, -0.05), bandC, mat)
		tailChain(ctx, body, V(0, 0.1, q.bl / 2), 2, 0.3, 0.8, bandC, -25, 0.3)
		if k.diggers then
			for _, m in ctx.model:GetDescendants() do
				if m:IsA("Motor6D") and (m.Name == "LegR1Joint" or m.Name == "LegL1Joint") then
					deco(ctx, m.Part1 :: BasePart, "Digger", V(0.6, 0.2, 0.7), V(0, -0.45, -0.35), BONE, nil, nil, A(-30, 0, 0))
				end
			end
		end
		if k.cheeks then
			for _, sd in { 1, -1 } do
				deco(ctx, head, "Cheek", V(0.45, 0.45, 0.45), V(sd * 0.38, -0.15, -0.1), mix(d.c, WHITE, 0.25), nil, "ball")
			end
			deco(ctx, head, "Funnel", V(0.4, 0.3, 0.3), V(0, -0.1, -1.15), shade(d.c, 0.7), nil, "cyl", A(0, 90, 0))
		end
		if k.stone then
			for i = 1, 3 do
				deco(ctx, shell, "Boulder", V(0.55, 0.55, 0.55), V((i - 2) * 0.45, q.bh * 0.82, (i - 2) * 0.5), rgb(110, 106, 100), ROCK, "ball")
			end
		end
		if k.harness then
			deco(ctx, body, "Harness", V(q.bw * 1.1, 0.2, 0.3), V(0, q.bh * 0.45, -q.bl * 0.38), rgb(90, 60, 40), FABRIC)
			deco(ctx, body, "HarnessBell", V(0.3, 0.3, 0.3), V(0, -0.2, -q.bl * 0.52), GOLD, METAL, "ball")
		end
		if k.peak then
			local p = deco(ctx, shell, "Peak", V(1.3, 1.9, 1.3), V(0, q.bh * 1.35, 0.1), rgb(110, 104, 98), ROCK, nil, A(0, 45, 0))
			deco(ctx, p, "Snowcap", V(0.8, 0.5, 0.8), V(0, 0.85, 0), WHITE, SMOOTH)
			for _, sd in { 1, -1 } do
				local pine = deco(ctx, shell, "Pine", V(0.16, 0.5, 0.16), V(sd * 0.55, q.bh * 0.9, -0.45 * sd), rgb(90, 60, 40), WOOD)
				deco(ctx, pine, "PineTop", V(0.45, 0.7, 0.45), V(0, 0.5, 0), rgb(50, 100, 60), LEAF)
			end
		end
		ctx.hover = 0
	end

	-- ── marionettes: wooden dolls on glowing strings ───────────────────────────
	PLANS.puppet = function(ctx)
		local d, k = ctx.d, kinOf(ctx)
		makeRoot(ctx, V(1.3, 2, 0.9), 2.2)
		local root = ctx.root
		local wood, paint, glow = d.c, d.a, d.eye
		local torso = joint(ctx, root, "WoodTorso", V(1.1, 1.4, 0.7), V(0, 0.2, 0), V(0, 0, 0), paint, WOOD, nil, nil, nil, "Torso")
		deco(ctx, torso, "Pelvis", V(0.9, 0.45, 0.6), V(0, -0.95, 0), shade(paint, 0.8), WOOD)
		deco(ctx, torso, "Button", V(0.14, 0.14, 0.14), V(0, 0.3, -0.36), GOLD, METAL, "ball")
		deco(ctx, torso, "Button", V(0.14, 0.14, 0.14), V(0, -0.1, -0.36), GOLD, METAL, "ball")
		local head = joint(ctx, torso, "WoodHead", V(0.9, 0.9, 0.9), V(0, 0.75, 0), V(0, 0.5, 0), wood, WOOD, "ball", nil, nil, "Head")
		eyes(ctx, head, V(0.18, 0.08, -0.42), 0.14)
		for _, sd in { 1, -1 } do
			deco(ctx, head, "Cheek", V(0.16, 0.16, 0.08), V(sd * 0.26, -0.12, -0.4), rgb(230, 110, 110), nil, "ball")
		end
		deco(ctx, head, "Smile", V(0.3, 0.05, 0.05), V(0, -0.24, -0.42), DARK)
		local hands = {}
		for _, sd in { 1, -1 } do
			local nm = if sd > 0 then "ArmR" else "ArmL"
			local arm = joint(ctx, torso, "WoodArm", V(0.26, 1.3, 0.26), V(sd * 0.72, 0.55, 0), V(0, -0.65, 0), wood, WOOD, nil, A(0, 0, sd * 10), nil, nm)
			deco(ctx, arm, "Knob", V(0.32, 0.32, 0.32), V(0, 0.65, 0), shade(wood, 0.85), WOOD, "ball")
			deco(ctx, arm, "Hand", V(0.34, 0.34, 0.34), V(0, -0.72, 0), wood, WOOD, "ball")
			table.insert(hands, arm)
			-- the legs hang loose and swing
			local leg = joint(ctx, torso, "WoodLeg", V(0.3, 1.5, 0.3), V(sd * 0.28, -1.15, 0), V(0, -0.75, 0), shade(paint, 0.7), WOOD, nil, nil, nil, "Sway" .. (if sd > 0 then 1 else 2))
			deco(ctx, leg, "Knee", V(0.34, 0.34, 0.34), V(0, -0.1, 0), wood, WOOD, "ball")
			deco(ctx, leg, "Shoe", V(0.36, 0.24, 0.55), V(0, -0.8, -0.1), DARK)
		end
		-- the strings: from head and hands up into the dark, and the bar they hang from
		local strC = if k.threads then rgb(220, 120, 255) else glow
		if not k.controls then
			deco(ctx, root, "Crossbar", V(2.2, 0.16, 0.16), V(0, 4.3, 0), shade(wood, 0.6), WOOD)
			deco(ctx, root, "Crossbar", V(0.16, 0.16, 1.4), V(0, 4.3, 0), shade(wood, 0.6), WOOD)
			deco(ctx, head, "String", V(0.04, 2.9, 0.04), V(0, 1.45, 0), strC, NEON)
			-- (the hands' strings hang from the bar, straight down to where the hands rest: a
			-- string on the hand itself would swing with the arm)
			for _, a in hands do
				local at = root.CFrame:PointToObjectSpace((a.CFrame * CFrame.new(0, -0.72 * ctx.s, 0)).Position) / ctx.s
				local len = 4.3 - at.Y
				deco(ctx, root, "String", V(0.04, len, 0.04), V(at.X, at.Y + len / 2, at.Z), strC, NEON)
			end
		else
			-- (the puppeteer holds the bars itself, strings dropping from them)
			for i, a in hands do
				local bar = deco(ctx, a, "Control", V(1.3, 0.14, 0.14), V(0, -0.85, -0.2), shade(wood, 0.6), WOOD)
				for x = -1, 1, 2 do
					deco(ctx, bar, "String", V(0.04, 1.8, 0.04), V(x * 0.55, -0.9, 0), strC, NEON)
				end
				local _ = i
			end
			deco(ctx, torso, "Cloak", V(1.4, 2.4, 0.14), V(0, -0.3, 0.45), paint, FABRIC)
		end
		local hat = k.hat or "none"
		if hat == "jester" then
			for _, sd in { 1, -1 } do
				local p = deco(ctx, head, "JesterPoint", V(0.25, 0.8, 0.25), V(sd * 0.3, 0.6, 0), paint, FABRIC, nil, A(0, 0, -sd * 40))
				deco(ctx, p, "Bell", V(0.2, 0.2, 0.2), V(0, 0.45, 0), GOLD, METAL, "ball")
			end
		elseif hat == "shako" then
			deco(ctx, head, "Shako", V(0.75, 0.6, 0.6), V(0, 0.65, 0), paint, FABRIC, "cyl", A(0, 0, 90))
			deco(ctx, head, "Pompom", V(0.2, 0.2, 0.2), V(0, 1.1, -0.1), WHITE, FABRIC, "ball")
		elseif hat == "bun" then
			deco(ctx, head, "HairBun", V(0.45, 0.45, 0.45), V(0, 0.5, 0.2), rgb(60, 40, 30), FABRIC, "ball")
		elseif hat == "cap" then
			deco(ctx, head, "Cap", V(0.85, 0.3, 0.85), V(0, 0.38, 0), paint, FABRIC)
			deco(ctx, head, "Feather", V(0.1, 0.7, 0.2), V(0.3, 0.6, 0.2), rgb(230, 200, 80), nil, nil, A(-20, 0, -20))
		elseif hat == "witch" then
			deco(ctx, head, "Brim", V(0.08, 1.4, 1.4), V(0, 0.32, 0), paint, FABRIC, "cyl", A(0, 0, 90))
			deco(ctx, head, "HatCone", V(0.6, 1.0, 0.6), V(0, 0.82, 0.1), paint, FABRIC, nil, A(-15, 45, 0))
		elseif hat == "top" then
			deco(ctx, head, "Brim", V(0.08, 1.1, 1.1), V(0, 0.36, 0), DARK, FABRIC, "cyl", A(0, 0, 90))
			deco(ctx, head, "TopHat", V(0.75, 0.75, 0.75), V(0, 0.75, 0), DARK, FABRIC, "cyl", A(0, 0, 90))
		elseif hat == "crown" then
			ring(ctx, head, 5, 0.32, 0.55, V(0.12, 0.4, 0.12), GOLD, METAL, "CrownPoint")
			deco(ctx, head, "CrownBand", V(0.2, 0.75, 0.75), V(0, 0.42, 0), GOLD, METAL, "cyl", A(0, 0, 90))
		end
		if k.sword then
			deco(ctx, hands[1], "WoodSword", V(0.12, 1.5, 0.3), V(0, -1.3, -0.2), rgb(200, 200, 210), WOOD)
		end
		if k.tutu then
			ring(ctx, torso, 10, 0.55, -0.75, V(0.45, 0.12, 0.4), mix(paint, WHITE, 0.4), FABRIC, "Tutu", nil, -12)
		end
		if k.bow then
			deco(ctx, hands[2], "WoodBow", V(0.12, 2.0, 0.12), V(0, -0.8, -0.3), shade(wood, 0.7), WOOD, nil, A(0, 0, 10))
			deco(ctx, torso, "Quiver", V(0.35, 1.1, 0.35), V(0.3, 0.2, 0.45), rgb(110, 80, 50), FABRIC, nil, A(0, 0, -20))
		end
		if k.threads then
			for i = 1, 4 do
				deco(ctx, torso, "Thread", V(0.03, 2.0, 0.03), V((i - 2.5) * 0.3, -0.4, -0.4), strC, NEON, nil, A(20, 0, (i - 2.5) * 15))
			end
		end
		if k.nails then
			for i = 1, 4 do
				deco(ctx, torso, "Nail", V(0.12, 0.12, 0.5), V((i - 2.5) * 0.25, 0.4 - (i % 2) * 0.5, -0.45), IRON, METAL)
			end
			deco(ctx, torso, "Crack", V(0.06, 1.0, 0.05), V(-0.2, 0, -0.36), glow, NEON, nil, A(0, 0, 20))
		end
		if k.curtain then
			deco(ctx, torso, "Curtain", V(2.4, 2.8, 0.14), V(0, -0.4, 0.5), paint, FABRIC)
			deco(ctx, torso, "CurtainTie", V(2.5, 0.2, 0.2), V(0, 0.95, 0.5), GOLD, FABRIC)
		end
		ctx.hover = 2.4
	end

	-- ── lantern anglers: lure fish ───────────────────────────────────────────
	PLANS.angler = function(ctx)
		local d, k = ctx.d, kinOf(ctx)
		local flat = if k.flat then 0.7 else 1
		local jw = k.jaw or 1
		makeRoot(ctx, V(1.6, 1.6 * flat, 2), 1.4)
		local root = ctx.root
		local body = joint(ctx, root, "FishBody", V(1.9, 1.7 * flat, 2.0), V(0, 0, 0.1), V(0, 0, 0), d.c, nil, nil, nil, nil, "Torso")
		deco(ctx, body, "Belly", V(1.5, 0.5 * flat, 1.6), V(0, -0.65 * flat, 0), d.a)
		local head = joint(ctx, body, "FishHead", V(1.8, 1.1 * flat, 1.0), V(0, 0.2 * flat, -1.0), V(0, 0, -0.45), shade(d.c, 1.05), nil, nil, nil, nil, "Head")
		eyes(ctx, head, V(0.55, 0.35 * flat, -0.2), 0.17)
		local teethC = if k.glowTeeth then d.eye else BONE
		local teethM = if k.glowTeeth then NEON else nil
		for i = 1, 5 do
			deco(ctx, head, "Fang", V(0.1, 0.4, 0.1), V(-0.6 + (i - 1) * 0.3, -0.55 * flat, -0.42), teethC, teethM, nil, A(180, 0, 0))
		end
		local jaw = joint(ctx, head, "FishJaw", V(1.8 * jw, 0.5, 1.2 * jw), V(0, -0.55 * flat, 0.2), V(0, -0.15, -0.55 * jw), shade(d.c, 0.85), nil, nil, nil, nil, "Jaw")
		for i = 1, 5 do
			deco(ctx, jaw, "Fang", V(0.1, 0.45, 0.1), V(-0.6 + (i - 1) * 0.3, 0.35, -0.5 * jw), teethC, teethM)
		end
		if k.glowTeeth then
			-- (glowing gums, top and bottom, and a glow in the throat)
			deco(ctx, head, "GlowGum", V(1.7, 0.1, 0.12), V(0, -0.5 * flat, -0.42), d.eye, NEON)
			deco(ctx, jaw, "GlowGum", V(1.7 * jw, 0.1, 0.12), V(0, 0.28, -0.5 * jw), d.eye, NEON)
			deco(ctx, jaw, "Throat", V(1.0, 0.3, 0.6), V(0, 0.2, 0.1), d.eye, NEON, "ball").Transparency = 0.35
		end
		-- the lure: a stalk off the brow, bobbing (Lure)
		local stalk = joint(ctx, head, "LureStalk", V(0.08, 1.6, 0.08), V(0, 0.5 * flat, 0.1), V(0, 0.75, 0), shade(d.c, 0.8), nil, nil, A(-35, 0, 0), nil, "Lure")
		local lures = k.lures or 1
		for i = 1, lures do
			local x = if lures == 1 then 0 else (i - (lures + 1) / 2) * 0.45
			local tip = if lures == 1 then stalk else deco(ctx, stalk, "LureBranch", V(0.06, 0.6, 0.06), V(x * 0.5, 0.95, 0), shade(d.c, 0.8), nil, nil, A(0, 0, -x * 70))
			deco(ctx, tip, "LureBulb", V(0.42, 0.42, 0.42), V(0, if lures == 1 then 0.9 else 0.4, 0), d.eye, NEON, "ball")
		end
		for _, sd in { 1, -1 } do
			joint(ctx, body, "Fin", V(0.12, 0.8, 1.0), V(sd * 0.95, -0.2, 0.1), V(sd * 0.1, -0.2, 0.3), d.a, nil, nil, A(0, 0, sd * 40), roleFor("fin"), if sd > 0 then "ArmR" else "ArmL")
		end
		-- the tail, in two swimming segments
		local seg1 = joint(ctx, body, "TailRoot", V(1.0, 1.0 * flat, 0.9), V(0, 0, 1.0), V(0, 0, 0.4), shade(d.c, 0.92), nil, nil, nil, nil, "Seg1")
		local seg2 = joint(ctx, seg1, "TailStem", V(0.6, 0.6 * flat, 0.7), V(0, 0, 0.45), V(0, 0, 0.3), shade(d.c, 0.85), nil, nil, nil, nil, "Seg2")
		deco(ctx, seg2, "TailFin", V(0.1, 1.3, 0.9), V(0, 0, 0.6), d.a, nil, nil, nil, roleFor("fin"))
		deco(ctx, body, "DorsalFin", V(0.1, 0.8, 1.2), V(0, 0.95 * flat, 0.3), d.a, nil, nil, nil, roleFor("fin"))
		if k.barbels then
			for _, sd in { 1, -1 } do
				deco(ctx, jaw, "Barbel", V(0.06, 0.06, 1.0), V(sd * 0.7, -0.1, -0.6), shade(d.c, 0.7), nil, nil, A(20, sd * 30, 0))
			end
			deco(ctx, body, "MudCrust", V(1.7, 0.2, 1.6), V(0, 0.85 * flat, 0.1), rgb(90, 80, 60), M.MUD or SLATE)
		end
		if k.inkSac then
			deco(ctx, jaw, "InkSac", V(0.9, 0.9, 0.9), V(0, -0.35, 0.2), rgb(30, 26, 50), GLASS, "ball").Transparency = 0.25
			deco(ctx, head, "Spout", V(0.4, 0.25, 0.25), V(0.7, -0.1, -0.3), shade(d.c, 0.7), nil, "cyl", A(0, 90, 0))
		end
		if k.pouch then
			deco(ctx, jaw, "Pouch", V(1.6, 1.0, 1.4), V(0, -0.5, -0.3), mix(d.c, rgb(200, 100, 120), 0.4), nil, "ball")
			for _, sd in { 1, -1 } do
				deco(ctx, body, "Gill", V(0.06, 0.8, 0.12), V(sd * 0.96, 0, -0.6), rgb(170, 60, 70))
			end
		end
		if k.spines then
			for i = 1, 5 do
				deco(ctx, body, "Spine", V(0.12, 0.8, 0.12), V(0, 0.95 * flat + 0.2, -0.6 + i * 0.3), BONE, nil, nil, A(25, 0, 0))
			end
		end
		ctx.hover = 1.6
	end

	-- ── skyrays: manta rays of the sky ────────────────────────────────────────
	PLANS.ray = function(ctx)
		local d, k = ctx.d, kinOf(ctx)
		makeRoot(ctx, V(2, 0.6, 2.4), 0.3)
		local root = ctx.root
		local body = joint(ctx, root, "RayBody", V(2.2, 0.5, 2.6), V(0, 0, 0), V(0, 0, 0), d.c, nil, nil, nil, nil, "Body")
		deco(ctx, body, "Belly", V(1.9, 0.12, 2.3), V(0, -0.27, 0), d.a)
		deco(ctx, body, "Hump", V(1.2, 0.35, 1.6), V(0, 0.28, 0.1), shade(d.c, 1.08))
		for _, sd in { 1, -1 } do
			local nm = if sd > 0 then "WingR" else "WingL"
			local wing = joint(ctx, body, "RayWing", V(3.0, 0.22, 2.2), V(sd * 1.0, 0, 0.1), V(sd * 1.5, 0, 0.1), d.c, nil, nil, nil, nil, nm)
			deco(ctx, wing, "WingTip", V(1.0, 0.18, 1.0), V(sd * 1.6, 0, 0.6), shade(d.c, 0.9), nil, nil, A(0, sd * 40, 0))
			deco(ctx, wing, "WingBelly", V(2.6, 0.06, 1.9), V(0, -0.13, 0), d.a)
			deco(ctx, body, "HornFin", V(0.22, 0.3, 0.9), V(sd * 0.75, 0, -1.55), shade(d.c, 0.85), nil, nil, A(0, sd * 15, 0))
			deco(ctx, body, "Gill", V(0.05, 0.05, 0.5), V(sd * 0.5, -0.33, -0.6), shade(d.a, 0.75))
		end
		eyes(ctx, body, V(0.85, 0.12, -1.15), 0.15)
		local tip = tailChain(ctx, body, V(0, 0, 1.3), 3, 0.18, 1.3, shade(d.c, 0.9), 0, 0.2)
		if k.barb then
			deco(ctx, tip, "Barb", V(0.1, 0.1, 0.7), V(0, 0.1, 0.7), BONE, nil, nil, A(20, 0, 0))
		end
		if k.streamers then
			for _, sd in { 1, -1 } do
				deco(ctx, tip, "Streamer", V(0.05, 0.4, 1.2), V(sd * 0.12, 0, 0.8), d.eye, FABRIC, nil, A(0, sd * 15, 0))
			end
		end
		if k.spots then
			for i = 1, 4 do
				deco(ctx, body, "Spot", V(0.05, 0.25, 0.25), V((i % 2 - 0.5) * 1.1, 0.27, -0.6 + i * 0.3), WHITE, nil, "cyl", A(0, 0, 90))
			end
		end
		if k.sparks then
			for _, sd in { 1, -1 } do
				local w = nil
				for _, m in ctx.model:GetDescendants() do
					if m:IsA("Motor6D") and m.Name == (if sd > 0 then "WingRJoint" else "WingLJoint") then
						w = m.Part1
					end
				end
				if w then
					deco(ctx, w, "Spark", V(2.6, 0.08, 0.12), V(0, 0.12, -0.9), d.a, NEON)
				end
			end
		end
		if k.spines then
			for i = 1, 4 do
				deco(ctx, body, "Spine", V(0.1, 0.5, 0.1), V(0, 0.45, 0.2 + i * 0.3), BONE, nil, nil, A(30, 0, 0))
			end
		end
		if k.clouds then
			for _, sd in { 1, -1 } do
				for i = 1, 2 do
					deco(ctx, body, "Cloud", V(0.9, 0.9, 0.9), V(sd * (1.2 + i * 0.7), -0.55, 0.3 * i), WHITE, SMOOTH, "ball").Transparency = 0.3
				end
			end
		end
		if k.bolts then
			for i = 1, 3 do
				deco(ctx, body, "Bolt", V(0.12, 0.08, 0.7), V((i % 2 - 0.5) * 0.4, 0.3, -0.8 + i * 0.5), d.a, NEON, nil, A(0, (i % 2 - 0.5) * 80, 0))
			end
			deco(ctx, body, "StormCloud", V(1.4, 1.4, 1.4), V(0, -0.9, 0.9), rgb(60, 64, 80), SMOOTH, "ball").Transparency = 0.4
		end
		if k.isle then
			local isle = deco(ctx, body, "Isle", V(1.4, 0.6, 1.6), V(0, 0.55, 0.1), rgb(110, 100, 90), ROCK)
			deco(ctx, isle, "Turf", V(1.3, 0.15, 1.5), V(0, 0.35, 0), rgb(90, 140, 70), GRASS)
			local tr = deco(ctx, isle, "Trunk", V(0.15, 0.7, 0.15), V(0.3, 0.75, 0.2), rgb(90, 60, 40), WOOD)
			deco(ctx, tr, "Canopy", V(0.7, 0.7, 0.7), V(0, 0.5, 0), rgb(70, 130, 70), LEAF, "ball")
			deco(ctx, isle, "Shrine", V(0.35, 0.45, 0.35), V(-0.35, 0.6, -0.3), WHITE, SLATE)
		end
		ctx.hover = 3.2
	end

	-- ── masques: floating masks trailing ribbons ───────────────────────────────
	PLANS.mask = function(ctx)
		local d, k = ctx.d, kinOf(ctx)
		makeRoot(ctx, V(1.4, 2, 1), 1.0)
		local root = ctx.root
		local veil = joint(ctx, root, "Veil", V(1.5, 2.6, 0.7), V(0, -0.2, 0.2), V(0, 0, 0), shade(d.a, 0.7), FABRIC, nil, nil, nil, "Torso")
		veil.Transparency = 0.35
		deco(ctx, veil, "VeilHem", V(1.8, 0.5, 0.9), V(0, -1.4, 0), shade(d.a, 0.6), FABRIC).Transparency = 0.5
		local face = k.face or "grin"
		local mask = joint(ctx, veil, "Mask", V(1.3, 1.6, 0.3), V(0, 1.3, -0.45), V(0, 0.2, 0), d.c, nil, nil, nil, nil, "Head")
		deco(ctx, mask, "Brow", V(1.2, 0.18, 0.15), V(0, 0.35, -0.15), shade(d.c, 0.9))
		for _, sd in { 1, -1 } do
			deco(ctx, mask, "EyeSlit", V(0.32, 0.12, 0.06), V(sd * 0.3, 0.15, -0.16), d.eye, NEON, nil, A(0, 0, sd * (if face == "weep" then -12 else 12)))
			deco(ctx, mask, "Paint", V(0.08, 0.35, 0.04), V(sd * 0.42, -0.1, -0.16), d.a, nil, nil, A(0, 0, sd * 10))
		end
		-- the sleeves: two long ribbons (ArmR/ArmL); more trail behind (Sway)
		for _, sd in { 1, -1 } do
			local nm = if sd > 0 then "ArmR" else "ArmL"
			local rib = joint(ctx, veil, "Ribbon", V(0.4, 2.2, 0.08), V(sd * 0.85, 0.9, 0), V(0, -1.1, 0), d.a, FABRIC, nil, A(0, 0, sd * 20), nil, nm)
			deco(ctx, rib, "RibbonEnd", V(0.45, 0.3, 0.1), V(0, -1.2, 0), shade(d.a, 0.8), FABRIC)
		end
		for i = 1, 3 do
			local x = (i - 2) * 0.45
			joint(ctx, veil, "Streamer", V(0.25, 1.8, 0.06), V(x, 0.8, 0.4), V(0, -0.9, 0.1), shade(d.a, 0.9 + i * 0.05), FABRIC, nil, A(20, 0, x * 20), nil, "Sway" .. i)
		end
		if face == "grin" then
			for i = -2, 2 do
				deco(ctx, mask, "Grin", V(0.16, 0.1, 0.06), V(i * 0.16, -0.38 + math.abs(i) * 0.06, -0.16), DARK, nil, nil, A(0, 0, i * 12))
			end
		elseif face == "weep" then
			for _, sd in { 1, -1 } do
				deco(ctx, mask, "Tear", V(0.12, 0.25, 0.06), V(sd * 0.32, -0.15, -0.17), d.eye, NEON)
			end
			deco(ctx, mask, "Frown", V(0.4, 0.06, 0.06), V(0, -0.45, -0.16), DARK)
		elseif face == "fox" then
			for _, sd in { 1, -1 } do
				deco(ctx, mask, "FoxEar", V(0.3, 0.55, 0.1), V(sd * 0.45, 0.95, 0), d.c, nil, nil, A(0, 0, -sd * 15))
				deco(ctx, mask, "FoxEarInner", V(0.16, 0.35, 0.06), V(sd * 0.45, 0.92, -0.06), d.a, nil, nil, A(0, 0, -sd * 15))
			end
			deco(ctx, mask, "Snout", V(0.4, 0.35, 0.5), V(0, -0.3, -0.35), d.c)
		elseif face == "horned" then
			for _, sd in { 1, -1 } do
				deco(ctx, mask, "Horn", V(0.22, 0.8, 0.22), V(sd * 0.42, 0.95, 0), GOLD, nil, nil, A(0, 0, -sd * 20))
				deco(ctx, mask, "Fang", V(0.1, 0.3, 0.08), V(sd * 0.25, -0.55, -0.16), WHITE)
			end
			deco(ctx, mask, "Scowl", V(0.6, 0.12, 0.06), V(0, -0.38, -0.16), DARK)
		elseif face == "sun" then
			local rays = hub(ctx, mask, V(0, 0.2, 0.1), "Whirl1", A(90, 0, 0))
			ring(ctx, rays, 10, 1.15, 0, V(0.6, 0.12, 0.2), d.a, NEON, "SunRay")
			deco(ctx, mask, "Smile", V(0.5, 0.08, 0.06), V(0, -0.38, -0.16), d.a)
		elseif face == "twin" then
			local back = deco(ctx, mask, "BackFace", V(1.3, 1.6, 0.25), V(0, 0, 0.3), d.a)
			for _, sd in { 1, -1 } do
				deco(ctx, back, "BackEye", V(0.3, 0.12, 0.06), V(sd * 0.3, 0.15, 0.14), d.eye, NEON)
			end
			deco(ctx, mask, "Split", V(0.05, 1.6, 0.06), V(0, 0, -0.16), DARK)
		elseif face == "court" then
			ring(ctx, mask, 5, 0.4, 1.05, V(0.14, 0.5, 0.14), GOLD, METAL, "CrownPoint")
			deco(ctx, mask, "CrownBand", V(0.95, 0.2, 0.3), V(0, 0.85, 0), GOLD, METAL)
			for i = 1, math.min(k.court or 3, 4) do
				local h = hub(ctx, veil, V(0, 0.4, 0), "Whirl" .. i, A(0, i * 90, 0))
				local mm = deco(ctx, h, "Minimask", V(0.55, 0.7, 0.14), V(2.0, (i % 2) * 0.4, 0), d.c, nil, nil, A(0, -90, 0))
				deco(ctx, mm, "MiniEye", V(0.3, 0.08, 0.04), V(0, 0.1, -0.09), d.eye, NEON)
			end
		end
		if k.blades or k.rapier or k.club then
			local armR, armL
			for _, m in ctx.model:GetDescendants() do
				if m:IsA("Motor6D") and m.Name == "ArmRJoint" then
					armR = m.Part1
				elseif m:IsA("Motor6D") and m.Name == "ArmLJoint" then
					armL = m.Part1
				end
			end
			if k.blades then
				for _, a in { armR, armL } do
					deco(ctx, a, "Tanto", V(0.08, 1.0, 0.18), V(0, -1.5, -0.1), rgb(220, 220, 230), METAL)
				end
			elseif k.rapier and armR then
				deco(ctx, armR, "Rapier", V(0.06, 2.6, 0.06), V(0, -2.3, -0.1), rgb(220, 220, 230), METAL)
				deco(ctx, armR, "RapierGuard", V(0.4, 0.1, 0.4), V(0, -1.0, -0.1), GOLD, METAL)
			elseif k.club and armR then
				local c = deco(ctx, armR, "Kanabo", V(0.4, 2.2, 0.4), V(0, -1.8, -0.1), rgb(50, 40, 40), WOOD)
				for i = 1, 3 do
					deco(ctx, c, "Stud", V(0.14, 0.14, 0.14), V(0.2, 0.2 + i * 0.25, 0), IRON, METAL, "ball")
				end
			end
		end
		ctx.hover = 2.0
	end

	-- ── rimemoths: frost moths ───────────────────────────────────────────────
	PLANS.moth = function(ctx)
		local d, k = ctx.d, kinOf(ctx)
		makeRoot(ctx, V(1.2, 1, 1.6), 0.5)
		local root = ctx.root
		local fuzz = mix(d.c, WHITE, 0.3)
		local thorax = joint(ctx, root, "Thorax", V(1.1, 1.1, 1.1), V(0, 0, -0.2), V(0, 0, 0), fuzz, FABRIC, "ball", nil, nil, "Body")
		deco(ctx, thorax, "Collar", V(1.2, 0.5, 0.5), V(0, 0.1, -0.4), WHITE, FABRIC)
		local head = joint(ctx, thorax, "MothHead", V(0.7, 0.7, 0.7), V(0, 0.1, -0.6), V(0, 0, -0.25), d.c, FABRIC, "ball", nil, nil, "Head")
		for _, sd in { 1, -1 } do
			deco(ctx, head, "Eye", V(0.32, 0.32, 0.32), V(sd * 0.28, 0.05, -0.15), d.eye, NEON, "ball")
			local ant = joint(ctx, head, "Plume", V(0.06, 1.2, 0.06), V(sd * 0.15, 0.25, -0.1), V(0, 0.6, 0), d.a, nil, nil, A(-35, 0, -sd * 25), roleFor("antenna"), if sd > 0 then "AntR" else "AntL")
			for i = 1, 4 do
				deco(ctx, ant, "Barbule", V(0.4 - i * 0.05, 0.04, 0.12), V(0, -0.35 + i * 0.22, 0), d.a, FABRIC)
			end
		end
		-- the abdomen: soft rings, swaying (Tail, Tail2)
		local ab = joint(ctx, thorax, "MothAbdomen", V(0.8, 0.8, 1.1), V(0, -0.05, 0.5), V(0, -0.1, 0.5), fuzz, FABRIC, nil, A(15, 0, 0), roleFor("abdomen"), "Tail")
		local ab2 = joint(ctx, ab, "MothTip", V(0.6, 0.6, 0.8), V(0, 0, 0.55), V(0, 0, 0.35), shade(fuzz, 0.95), FABRIC, nil, nil, nil, "Tail2")
		for i = 1, 2 do
			deco(ctx, ab, "Ring", V(0.85, 0.85, 0.1), V(0, 0, -0.3 + i * 0.3), shade(d.a, 0.9), FABRIC)
		end
		-- two pairs of wings: the fore pair beats (WingR/WingL), the hind pair rides on it
		for _, sd in { 1, -1 } do
			local nm = if sd > 0 then "WingR" else "WingL"
			local wing = joint(ctx, thorax, "Forewing", V(2.6, 0.08, 1.5), V(sd * 0.45, 0.25, -0.1), V(sd * 1.3, 0, -0.1), d.c, FABRIC, nil, A(0, sd * -10, sd * 8), nil, nm)
			deco(ctx, wing, "Hindwing", V(1.8, 0.07, 1.3), V(-sd * 0.3, -0.04, 1.1), shade(d.c, 0.95), FABRIC, nil, A(0, sd * 25, 0))
			deco(ctx, wing, "Eyespot", V(0.1, 0.5, 0.5), V(sd * 0.5, 0.03, 0), d.a, NEON, "cyl", A(0, 0, 90))
			deco(ctx, wing, "WingEdge", V(2.6, 0.1, 0.12), V(0, 0.01, -0.72), shade(d.a, 0.8), FABRIC)
			for i = 1, 3 do
				deco(ctx, thorax, "MothLeg", V(0.06, 0.06, 0.6), V(sd * 0.4, -0.5, -0.3 + i * 0.25), DARK, nil, nil, A(-40, sd * 60, 0))
			end
			if k.icicles then
				for i = 1, 3 do
					deco(ctx, wing, "Icicle", V(0.12, 0.5, 0.12), V(sd * (-0.6 + i * 0.5), -0.25, -0.7), rgb(200, 230, 255), ICE, nil, A(180, 0, 0))
				end
			end
			if k.streamers then
				deco(ctx, wing, "Streamer", V(0.25, 0.05, 1.8), V(-sd * 0.2, -0.04, 2.3), d.a, FABRIC)
			end
			if k.aurora then
				for i = 1, 3 do
					local c = ({ rgb(120, 255, 190), rgb(140, 190, 255), rgb(220, 150, 255) })[i]
					deco(ctx, wing, "Aurora", V(2.4, 0.1, 0.12), V(0, 0.03, -0.4 + i * 0.25), c, NEON)
				end
			end
		end
		if k.flakes then
			for i = 1, 3 do
				deco(ctx, root, "Flake", V(0.2, 0.2, 0.05), V((i - 2) * 0.6, -0.7, 0.4), WHITE, ICE, nil, A(0, 0, 45))
			end
		end
		if k.dust then
			for i = 1, 3 do
				deco(ctx, ab2, "Dust", V(0.45, 0.45, 0.45), V(0, -0.1 * i, 0.4 + i * 0.4), rgb(220, 236, 255), GLASS, "ball").Transparency = 0.5 + i * 0.1
			end
		end
		if k.lamp then
			deco(ctx, ab2, "Lamp", V(0.6, 0.6, 0.6), V(0, 0, 0.4), d.a, NEON, "ball")
		end
		if k.diadem then
			ring(ctx, head, 5, 0.25, 0.4, V(0.1, 0.35, 0.1), d.eye, NEON, "Diadem")
		end
		if k.train then
			joint(ctx, ab2, "Train", V(0.9, 0.06, 2.2), V(0, 0, 0.4), V(0, 0, 1.1), d.a, FABRIC, nil, nil, nil, "Tail3")
		end
		ctx.hover = 2.6
	end

	-- ── orreries: brass rings round a little sun ────────────────────────────────
	PLANS.orrery = function(ctx)
		local d, k = ctx.d, kinOf(ctx)
		makeRoot(ctx, V(1.6, 2, 1.6), 1.6)
		local root = ctx.root
		local brass, dark = d.c, d.a
		local core = joint(ctx, root, "SunCore", V(0.9, 0.9, 0.9), V(0, 0, 0), V(0, 0, 0), d.eye, NEON, "ball", nil, nil, "Torso")
		deco(ctx, core, "Housing", V(0.2, 1.3, 1.3), V(0, 0, 0), brass, METAL, "cyl")
		deco(ctx, root, "Axle", V(0.14, 3.0, 0.14), V(0, 0, 0), dark, METAL)
		deco(ctx, root, "Finial", V(0.35, 0.35, 0.35), V(0, 1.6, 0), brass, METAL, "ball")
		-- the gimbal rings (Tumble1..): each a hoop of brass pieces round the core
		for r = 1, math.min(k.rings or 1, 4) do
			local rad = 1.0 + r * 0.38
			local h = hub(ctx, root, V(0, 0, 0), "Tumble" .. r, A(r * 35, r * 50, 0))
			ring(ctx, h, 10, rad, 0, V(0.14, 0.14, rad * 0.66), if r % 2 == 0 then brass else shade(brass, 0.85), METAL, "GimbalRing")
		end
		-- planets on arms (Orb1..), turning round the core
		for i = 1, math.min(k.planets or 0, 6) do
			local o = joint(ctx, root, "Orbit", V(0.1, 0.1, 0.1), V(0, (i % 2) * 0.3 - 0.15, 0), V(0, 0, 0), brass, nil, nil, A(0, i / (k.planets or 1) * 360, 0), nil, "Orb" .. i)
			o.Transparency = 1
			local rad = 2.0 + (i % 3) * 0.45
			deco(ctx, o, "PlanetArm", V(rad, 0.08, 0.08), V(rad / 2, 0, 0), dark, METAL)
			deco(ctx, o, "Planet", V(0.45, 0.45, 0.45), V(rad, 0, 0), ({ rgb(120, 170, 230), rgb(200, 110, 80), rgb(220, 200, 140), rgb(120, 200, 140), rgb(190, 150, 220), rgb(240, 240, 240) })[i], SMOOTH, "ball")
		end
		local pend = joint(ctx, root, "Pendulum", V(0.08, 1.2, 0.08), V(0, -0.5, 0), V(0, -0.6, 0), dark, METAL, nil, nil, nil, "Sway1")
		deco(ctx, pend, "Bob", V(0.12, 0.4, 0.4), V(0, -0.65, 0), brass, METAL, "cyl", A(0, 90, 0))
		if k.cogs then
			for _, sd in { 1, -1 } do
				deco(ctx, root, "Cog", V(0.15, 0.6, 0.6), V(sd * 0.55, 0, 0), brass, METAL, "cyl")
			end
		end
		if k.lens then
			deco(ctx, core, "Lens", V(0.7, 0.7, 0.15), V(0, 0, -0.55), rgb(220, 240, 255), GLASS).Transparency = 0.3
			deco(ctx, core, "LensRim", V(0.85, 0.85, 0.1), V(0, 0, -0.5), brass, METAL)
		end
		if k.hammers then
			for _, sd in { 1, -1 } do
				local nm = if sd > 0 then "ArmR" else "ArmL"
				local arm = joint(ctx, root, "BrassArm", V(0.2, 1.4, 0.2), V(sd * 1.1, 0.3, 0), V(0, -0.7, 0), dark, METAL, nil, A(0, 0, sd * 25), nil, nm)
				deco(ctx, arm, "Hammer", V(0.6, 0.45, 0.45), V(0, -0.8, 0), brass, METAL)
			end
		end
		if k.dial then
			local dial = hub(ctx, root, V(0, 0, -0.6), "Whirl1", A(90, 0, 0))
			deco(ctx, dial, "Dial", V(0.08, 1.6, 1.6), V(0, 0, 0), dark, METAL, "cyl", A(0, 0, 90))
			deco(ctx, dial, "Pointer", V(1.2, 0.08, 0.12), V(0.5, 0.06, 0), d.eye, NEON)
		end
		if k.eclipse then
			deco(ctx, core, "Shadow", V(0.12, 1.1, 1.1), V(0, 0, -0.5), DARK, nil, "cyl", A(0, 90, 0))
			deco(ctx, core, "Corona", V(0.05, 1.5, 1.5), V(0, 0, -0.42), d.eye, NEON, "cyl", A(0, 90, 0)).Transparency = 0.4
		end
		if k.spire then
			deco(ctx, root, "Spire", V(0.3, 1.8, 0.3), V(0, 2.5, 0), brass, METAL)
			deco(ctx, root, "Star", V(0.5, 0.5, 0.5), V(0, 3.5, 0), d.eye, NEON, "ball")
		end
		ctx.hover = 2.0
	end

	-- ── gourdlings: scarecrows on a post ────────────────────────────────────────
	PLANS.gourd = function(ctx)
		local d, k = ctx.d, kinOf(ctx)
		makeRoot(ctx, V(1.2, 2, 1), 2.4)
		local root = ctx.root
		local post = joint(ctx, root, "Post", V(0.32, 4.6, 0.32), V(0, -0.1, 0), V(0, 0, 0), rgb(110, 80, 52), WOOD, nil, nil, nil, "Body")
		local straw = d.a
		local torso = joint(ctx, post, "Tunic", V(1.4, 1.5, 0.85), V(0, 0.75, 0), V(0, 0, 0), shade(straw, 0.85), FABRIC, nil, nil, nil, "Torso")
		deco(ctx, torso, "Patch", V(0.4, 0.4, 0.06), V(0.3, 0.1, -0.44), rgb(150, 70, 60), FABRIC)
		deco(ctx, torso, "Rope", V(1.45, 0.12, 0.9), V(0, -0.55, 0), rgb(160, 130, 80), FABRIC)
		for i = -1, 1 do
			deco(ctx, torso, "Straw", V(0.12, 0.5, 0.12), V(i * 0.35, -0.95, -0.2), rgb(220, 190, 100), GRASS, nil, A(0, 0, i * 20))
		end
		for _, sd in { 1, -1 } do
			local nm = if sd > 0 then "ArmR" else "ArmL"
			local arm = joint(ctx, torso, "Sleeve", V(0.38, 1.5, 0.38), V(sd * 0.75, 0.55, 0), V(0, -0.7, 0), shade(straw, 0.8), FABRIC, nil, A(0, 0, sd * 60), nil, nm)
			for i = -1, 1 do
				deco(ctx, arm, "Straw", V(0.1, 0.45, 0.1), V(i * 0.1, -0.9, 0), rgb(220, 190, 100), GRASS, nil, A(i * 15, 0, i * 15))
			end
		end
		local head = joint(ctx, torso, "Gourd", V(1.4, 1.4, 1.4), V(0, 0.75, 0), V(0, 0.65, 0), d.c, SMOOTH, "ball", nil, nil, "Head")
		for i = 1, 4 do
			deco(ctx, head, "Rib", V(0.08, 1.38, 0.5), V(0, 0, 0), shade(d.c, 0.85), nil, nil, A(0, i * 45, 0))
		end
		deco(ctx, head, "Stem", V(0.18, 0.45, 0.18), V(0.05, 0.78, 0), rgb(90, 110, 50), WOOD, nil, A(0, 0, 15))
		local glow = d.eye
		for _, sd in { 1, -1 } do
			deco(ctx, head, "Carve", V(0.3, 0.25, 0.08), V(sd * 0.3, 0.15, -0.66), glow, NEON, nil, A(0, 0, sd * 30))
		end
		local jaw = joint(ctx, head, "Grin", V(0.8, 0.18, 0.1), V(0, -0.25, -0.64), V(0, -0.05, 0), glow, NEON, nil, nil, nil, "Jaw")
		for i = -1, 1, 2 do
			deco(ctx, jaw, "GrinTooth", V(0.12, 0.12, 0.06), V(i * 0.18, 0.08, -0.04), d.c)
		end
		if k.leaves then
			for _, sd in { 1, -1 } do
				deco(ctx, head, "Leaf", V(0.5, 0.06, 0.35), V(sd * 0.3, 0.75, 0), rgb(90, 150, 60), LEAF, nil, A(0, 0, -sd * 25))
			end
		end
		if k.hat then
			deco(ctx, head, "Brim", V(0.08, 1.9, 1.9), V(0, 0.55, 0), rgb(90, 70, 50), FABRIC, "cyl", A(0, 0, 90))
			deco(ctx, head, "HatTop", V(0.9, 0.7, 0.9), V(0, 0.9, 0), rgb(90, 70, 50), FABRIC, nil, A(-8, 0, 6))
		end
		local armR
		for _, m in ctx.model:GetDescendants() do
			if m:IsA("Motor6D") and m.Name == "ArmRJoint" then
				armR = m.Part1
			end
		end
		if k.sickle and armR then
			local h = deco(ctx, armR, "SickleHandle", V(0.12, 0.6, 0.12), V(0, -0.95, -0.1), rgb(90, 60, 40), WOOD)
			deco(ctx, h, "SickleBlade", V(0.06, 0.15, 0.9), V(0, -0.35, -0.4), rgb(200, 200, 210), METAL, nil, A(30, 0, 0))
		end
		if k.vines then
			for i = 1, 3 do
				deco(ctx, torso, "Vine", V(1.5, 0.1, 0.95), V(0, -0.4 + i * 0.35, 0), rgb(80, 140, 60), LEAF, nil, A(0, i * 20, 15))
			end
			deco(ctx, head, "Bloom", V(0.35, 0.35, 0.35), V(-0.4, 0.55, -0.3), rgb(255, 150, 200), NEON, "ball")
		end
		if k.lantern then
			deco(ctx, head, "Candle", V(0.4, 0.4, 0.4), V(0, -0.05, -0.3), rgb(255, 240, 160), NEON, "ball")
			if armR then
				local c = deco(ctx, armR, "LanternHook", V(0.06, 0.5, 0.06), V(0, -1.1, 0), DARK, METAL)
				deco(ctx, c, "HandLantern", V(0.4, 0.5, 0.4), V(0, -0.45, 0), d.eye, NEON)
			end
		end
		if k.scythe and armR then
			local sn = deco(ctx, armR, "Snath", V(0.14, 3.2, 0.14), V(0, -0.9, -0.3), rgb(90, 60, 40), WOOD)
			deco(ctx, sn, "ScytheBlade", V(0.08, 0.25, 2.0), V(0, 1.5, -0.9), rgb(200, 200, 210), METAL)
		end
		if k.sack then
			deco(ctx, torso, "Sack", V(1.0, 1.1, 0.7), V(0, -0.1, 0.7), rgb(150, 120, 80), FABRIC)
		end
		if k.crown then
			ring(ctx, head, 6, 0.4, 0.8, V(0.12, 0.45, 0.12), rgb(90, 130, 50), WOOD, "StemCrown", nil, -15)
		end
		if k.cape then
			deco(ctx, torso, "Cape", V(1.8, 2.4, 0.12), V(0, -0.6, 0.5), d.a, FABRIC)
		end
		if k.gourds then
			for _, sd in { 1, -1 } do
				local g = deco(ctx, torso, "Pumpkin", V(0.8, 0.8, 0.8), V(sd * 0.95, 0.85, 0.1), shade(d.c, 0.9), SMOOTH, "ball")
				deco(ctx, g, "PumpkinFace", V(0.3, 0.12, 0.06), V(0, 0, -0.42), glow, NEON)
			end
		end
		if k.roots then
			for i = 1, 4 do
				local a = i / 4 * math.pi * 2 + 0.4
				deco(ctx, post, "Root", V(0.25, 1.4, 0.25), V(math.cos(a) * 0.5, -2.1, math.sin(a) * 0.5), rgb(90, 66, 44), WOOD, nil, A(math.sin(a) * 40, 0, -math.cos(a) * 40))
			end
		end
		ctx.hover = 0
	end

	-- ── driftjellies: floating bells and threads ────────────────────────────────
	PLANS.jelly = function(ctx)
		local d, k = ctx.d, kinOf(ctx)
		makeRoot(ctx, V(2, 1.6, 2), 3.4)
		local root = ctx.root
		local bell = joint(ctx, root, "Bell", V(2.6, 2.6, 2.6), V(0, 0.4, 0), V(0, 0, 0), d.c, GLASS, "ball", nil, nil, "Body")
		bell.Transparency = 0.35
		deco(ctx, bell, "Glow", V(1.2, 1.2, 1.2), V(0, 0.1, 0), d.eye, NEON, "ball")
		deco(ctx, bell, "Skirt", V(0.3, 2.7, 2.7), V(0, -0.9, 0), shade(d.c, 0.9), GLASS, "cyl", A(0, 0, 90)).Transparency = 0.3
		-- the rim's frills open and shut (Pulse1..6)
		for i = 1, 6 do
			local a = (i - 1) / 6 * 360
			local fr = joint(ctx, bell, "Frill", V(0.6, 0.5, 0.12), V(0, -0.95, 0), V(0, -0.25, 0), d.a, GLASS, nil, A(0, a, 0) * CFrame.new(0, 0, -1.25 * ctx.s), nil, "Pulse" .. i)
			fr.Transparency = 0.3
		end
		local n = k.tents or 6
		tentacles(ctx, bell, n, 0.75, -1.0, 1.6, 0.14, mix(d.c, d.a, 0.5), d.eye, 0)
		-- oral arms: two thick frilled ribbons in the middle
		for _, sd in { 1, -1 } do
			joint(ctx, bell, "OralArm", V(0.4, 2.2, 0.15), V(sd * 0.2, -1.0, 0), V(0, -1.1, 0), d.a, GLASS, nil, A(0, sd * 40, sd * 6), nil, if sd > 0 then "ArmR" else "ArmL").Transparency = 0.25
		end
		if k.dots then
			for i = 1, 5 do
				local a = i / 5 * math.pi * 2
				deco(ctx, bell, "Dot", V(0.28, 0.28, 0.28), V(math.cos(a) * 0.95, 0.5, math.sin(a) * 0.95), WHITE, NEON, "ball")
			end
		end
		if k.nettles then
			for _, m in ctx.model:GetDescendants() do
				if m:IsA("BasePart") and m.Name == "TentacleTip" then
					deco(ctx, m, "Nettle", V(0.3, 0.06, 0.06), V(0, -0.3, 0), d.eye, NEON, nil, A(0, 45, 0))
				end
			end
		end
		if k.halo then
			local h = hub(ctx, bell, V(0, 1.7, 0), "Whirl1")
			ring(ctx, h, 8, 1.0, 0, V(0.1, 0.1, 0.7), d.eye, NEON, "Halo")
		end
		if k.sparks then
			for i = 1, 4 do
				deco(ctx, bell, "Arc", V(0.06, 0.9, 0.06), V((i - 2.5) * 0.45, 0.2, -0.9), WHITE, NEON, nil, A(0, 0, (i % 2 - 0.5) * 70))
			end
		end
		if k.crest then
			for i = 1, 4 do
				deco(ctx, bell, "CrownRidge", V(0.2, 0.8, 2.4), V(0, 1.1, 0), shade(d.c, 1.15), GLASS, nil, A(0, i * 45, 0)).Transparency = 0.2
			end
		end
		if k.polyps then
			for i = 1, 4 do
				local a = i / 4 * math.pi * 2 + 0.4
				local c = deco(ctx, bell, "PolypCord", V(0.05, 0.8, 0.05), V(math.cos(a) * 1.15, -1.3, math.sin(a) * 1.15), d.a, GLASS)
				deco(ctx, c, "Polyp", V(0.45, 0.45, 0.45), V(0, -0.5, 0), d.c, GLASS, "ball").Transparency = 0.25
			end
		end
		if k.sail then
			deco(ctx, bell, "Sail", V(0.12, 1.5, 2.4), V(0, 1.6, 0), d.a, GLASS, nil, A(0, 20, 0)).Transparency = 0.2
			deco(ctx, bell, "Storm", V(0.8, 0.8, 0.8), V(0, 0.3, 0), WHITE, NEON, "ball")
		end
		ctx.hover = 0
	end

	-- ── totemkin: stacked carved heads ───────────────────────────────────────
	PLANS.totem = function(ctx)
		local d, k = ctx.d, kinOf(ctx)
		makeRoot(ctx, V(1.6, 2, 1.6), 1.0)
		local root = ctx.root
		local wood, paint = d.c, d.a
		local base = joint(ctx, root, "TotemBase", V(1.8, 0.6, 1.6), V(0, -0.65, 0), V(0, 0, 0), shade(wood, 0.8), WOOD, nil, nil, nil, "Body")
		for _, sd in { 1, -1 } do
			deco(ctx, base, "Foot", V(0.6, 0.4, 0.9), V(sd * 0.6, -0.25, -0.2), shade(wood, 0.7), WOOD)
		end
		local nh = math.clamp(k.heads or 3, 2, 6)
		local prev, top = base, base
		local faces = {}
		for i = 1, nh do
			-- (the middle heads look round on their own: Look1..)
			local jn = if i == nh then "Head" elseif i == 1 then "Torso" else "Look" .. (i - 1)
			local hgt = 1.15
			local h = joint(ctx, prev, "Carving", V(1.5, hgt, 1.4), V(0, if i == 1 then 0.3 else hgt / 2, 0), V(0, hgt / 2, 0), if i % 2 == 0 then wood else shade(wood, 1.1), WOOD, nil, nil, nil, jn)
			deco(ctx, h, "Brow", V(1.55, 0.2, 0.3), V(0, 0.3, -0.62), paint, WOOD)
			deco(ctx, h, "Nose", V(0.3, 0.4, 0.3), V(0, 0, -0.75), shade(wood, 0.85), WOOD)
			deco(ctx, h, "Mouth", V(0.8, 0.18, 0.1), V(0, -0.35, -0.7), DARK)
			for _, sd in { 1, -1 } do
				deco(ctx, h, "Eye", V(0.25, 0.18, 0.1), V(sd * 0.35, 0.12, -0.71), d.eye, NEON)
			end
			table.insert(faces, h)
			prev, top = h, h
		end
		-- paddle arms off the second head
		local armAt = faces[math.min(2, #faces)]
		for _, sd in { 1, -1 } do
			local nm = if sd > 0 then "ArmR" else "ArmL"
			local arm = joint(ctx, armAt, "Paddle", V(0.4, 1.3, 0.7), V(sd * 0.9, 0.2, 0), V(0, -0.5, 0), paint, WOOD, nil, A(0, 0, sd * 30), nil, nm)
			if k.fists then
				deco(ctx, arm, "Fist", V(1.0, 1.0, 1.0), V(0, -0.9, 0), shade(wood, 0.9), WOOD)
			end
			if k.shield and sd < 0 then
				deco(ctx, arm, "Shield", V(0.15, 1.4, 1.2), V(-0.2, -0.4, 0), paint, WOOD)
			end
		end
		if k.wings then
			-- carved wings that open and shut (Pulse1/2)
			for _, sd in { 1, -1 } do
				local w = joint(ctx, top, "Plume", V(1.8, 0.8, 0.15), V(sd * 0.75, 0.2, 0.3), V(sd * 0.9, 0.2, 0), paint, WOOD, nil, A(0, 0, sd * 15), nil, "Pulse" .. (if sd > 0 then 1 else 2))
				for i = 1, 3 do
					deco(ctx, w, "Feather", V(0.45, 0.1, 0.12), V(sd * (-0.5 + i * 0.45), -0.45, 0), shade(paint, 0.8), WOOD)
				end
			end
		end
		if k.drum then
			deco(ctx, faces[1], "Drum", V(0.7, 0.9, 0.9), V(0, -0.1, -0.95), rgb(180, 140, 100), WOOD, "cyl", A(0, 90, 0))
			deco(ctx, faces[1], "DrumSkin", V(0.06, 0.8, 0.8), V(0, -0.1, -1.32), rgb(230, 210, 170), FABRIC, "cyl", A(0, 90, 0))
		end
		if k.eye then
			deco(ctx, top, "Iris", V(0.8, 0.8, 0.8), V(0, 0.15, -0.6), d.eye, NEON, "ball")
			deco(ctx, top, "Pupil", V(0.3, 0.3, 0.1), V(0, 0.15, -1.0), DARK)
		end
		if k.bolt then
			for i = 1, 3 do
				deco(ctx, top, "Bolt", V(0.15, 0.6, 0.12), V(0.2 * (i % 2), 0.9 + i * 0.4, 0), rgb(170, 220, 255), NEON, nil, A(0, 0, (i % 2 - 0.5) * 60))
			end
		end
		if k.sun then
			local sun = hub(ctx, top, V(0, 1.4, 0), "Whirl5", A(90, 0, 0))
			ring(ctx, sun, 10, 1.0, 0, V(0.55, 0.14, 0.18), rgb(255, 200, 70), NEON, "Sunburst")
			deco(ctx, top, "SunDisc", V(0.15, 1.0, 1.0), V(0, 1.4, 0), rgb(255, 220, 110), NEON, "cyl", A(0, 90, 0))
		end
		ctx.hover = 0
	end

	-- ── woolhorns: shaggy rams and yaks ──────────────────────────────────────
	PLANS.shaggy = function(ctx)
		local d, k = ctx.d, kinOf(ctx)
		local q = { bw = 1.8, bh = 1.6, bl = 2.8, leg = 1.15, legW = 0.38, legX = 0.3, inset = 0.45, legC = shade(d.a, 1.1) }
		local body, legs = legs4(ctx, q, "Hoof", DARK)
		local wool = d.c
		local wm = FABRIC
		if k.glacier then
			wm = ICE
		end
		-- the fleece: big soft lumps over the body
		for i = 1, 3 do
			for _, sd in { 1, -1 } do
				deco(ctx, body, "Fleece", V(1.2, 1.2, 1.2), V(sd * 0.4, 0.4, -1.0 + (i - 1) * 0.95), if (i + (sd > 0 and 1 or 0)) % 2 == 0 then wool else shade(wool, 0.94), wm, "ball")
			end
		end
		deco(ctx, body, "Fringe", V(q.bw * 1.05, 0.6, q.bl * 0.95), V(0, -q.bh * 0.45, 0), shade(wool, 0.9), FABRIC)
		local head = joint(ctx, body, "Head", V(0.8, 0.8, 1.0), V(0, q.bh * 0.25, -q.bl / 2 - 0.1), V(0, -0.05, -0.4), shade(d.a, 1.2), nil, nil, A(15, 0, 0), nil, "Head")
		deco(ctx, head, "Snout", V(0.55, 0.45, 0.45), V(0, -0.22, -0.6), shade(d.a, 1.3))
		deco(ctx, head, "Topknot", V(0.75, 0.75, 0.75), V(0, 0.4, 0.05), wool, FABRIC, "ball")
		joint(ctx, head, "Jaw", V(0.45, 0.12, 0.5), V(0, -0.38, -0.3), V(0, -0.04, -0.22), shade(d.a, 1.1), nil, nil, nil, nil, "Jaw")
		for _, sd in { 1, -1 } do
			deco(ctx, head, "Ear", V(0.45, 0.14, 0.25), V(sd * 0.5, 0.05, 0.1), shade(d.a, 1.2), nil, nil, A(0, 0, sd * 25))
		end
		eyes(ctx, head, V(0.3, 0.12, -0.4), 0.12)
		-- horns
		local curl = k.curl or 0
		if curl > 0 then
			for _, sd in { 1, -1 } do
				-- (a spiral: back, down, forward, round the ear)
				local steps = { V(0.45, 0.35, 0.15), V(0.7, 0.3, 0.45), V(0.85, -0.05, 0.5), V(0.85, -0.35, 0.2), V(0.75, -0.4, -0.15) }
				for i, p in steps do
					local w = (0.34 - i * 0.04) * curl
					deco(ctx, head, "Horn", V(w, w, w * 1.6), V(sd * p.X * curl, p.Y * curl + 0.1, p.Z * curl), if k.sparks and i >= 4 then rgb(170, 220, 255) else d.a, if k.glacier then ICE elseif k.sparks and i >= 4 then NEON else nil, nil, A(-30 + i * 55, sd * 20, 0))
				end
			end
		end
		if k.nubs then
			for _, sd in { 1, -1 } do
				deco(ctx, head, "Nub", V(0.2, 0.25, 0.2), V(sd * 0.3, 0.55, 0.1), d.a, nil, "ball")
			end
		end
		if k.yak then
			for _, sd in { 1, -1 } do
				local h = deco(ctx, head, "YakHorn", V(0.2, 1.1, 0.2), V(sd * 0.55, 0.35, 0.1), d.a, nil, nil, A(0, 0, -sd * 65))
				deco(ctx, h, "YakHornTip", V(0.14, 0.5, 0.14), V(0, 0.6, 0), shade(d.a, 0.8), nil, nil, A(0, 0, sd * 50))
			end
			deco(ctx, body, "LongFringe", V(q.bw * 1.1, 1.1, q.bl * 0.9), V(0, -q.bh * 0.6, 0), shade(wool, 0.8), FABRIC)
		end
		if k.hump then
			deco(ctx, body, "Hump", V(1.3, 1.3, 1.3), V(0, q.bh * 0.75, -0.7), shade(wool, 1.05), FABRIC, "ball")
		end
		if k.bell then
			deco(ctx, head, "Collar", V(0.9, 0.18, 0.9), V(0, -0.45, 0.35), rgb(140, 50, 40), FABRIC)
			deco(ctx, head, "Bell", V(0.4, 0.4, 0.4), V(0, -0.75, 0.0), GOLD, METAL, "ball")
		end
		if k.sparks then
			for i = 1, 3 do
				deco(ctx, body, "Spark", V(0.08, 0.7, 0.08), V((i - 2) * 0.5, q.bh * 0.85, (i - 2) * 0.6), d.a, NEON, nil, A(0, 0, (i - 2) * 40))
			end
		end
		if k.ribbons then
			for i = 1, 3 do
				deco(ctx, body, "Ribbon", V(0.12, 0.8, 0.12), V(0.6 - (i - 1) * 0.6, q.bh * 0.5, -0.9 + i * 0.5), ({ rgb(200, 60, 60), rgb(60, 120, 200), rgb(230, 190, 60) })[i], FABRIC, nil, A(0, 0, 20))
			end
		end
		if k.glacier then
			for _, leg in legs do
				deco(ctx, leg, "Icicle", V(0.2, 0.6, 0.2), V(0, 0.2, -0.25), rgb(200, 230, 255), ICE, nil, A(180, 0, 0))
			end
			for i = 1, 4 do
				deco(ctx, body, "Glacier", V(0.5, 1.0, 0.5), V((i % 2 - 0.5) * 0.9, q.bh * 0.9, -1.0 + i * 0.45), rgb(190, 225, 250), ICE, nil, A(0, 0, (i % 2 - 0.5) * 30))
			end
		end
		joint(ctx, body, "Tail", V(0.4, 0.45, 0.35), V(0, q.bh * 0.25, q.bl / 2), V(0, 0, 0.15), wool, FABRIC, nil, nil, nil, "Tail")
		ctx.hover = 0
	end

	-- ── foldwings: folded paper birds ────────────────────────────────────────
	PLANS.origami = function(ctx)
		local d, k = ctx.d, kinOf(ctx)
		makeRoot(ctx, V(1.2, 0.8, 2), 0.4)
		local root = ctx.root
		local paper, edge = d.c, d.a
		-- a body of two wedges (a folded diamond)
		local body = joint(ctx, root, "Fold", V(1.0, 0.6, 2.2), V(0, 0.3, 0), V(0, 0, 0), paper, SMOOTH, "wedge", A(0, 180, 0), nil, "Body")
		deco(ctx, body, "FoldUnder", V(1.0, 0.6, 2.2), V(0, -0.6, 0), shade(paper, 0.92), SMOOTH, "wedge", A(180, 0, 0))
		deco(ctx, body, "Crease", V(0.05, 0.05, 2.2), V(0, 0.32, 0), shade(paper, 0.7))
		local neckLen = if k.crane or k.swan then 1.6 else 0.6
		local headAt = V(0, 0.2, 1.1) -- (the body's wedge is turned round: its +Z is the front)
		local head = joint(ctx, body, "PaperHead", V(0.35, 0.45, 0.8), headAt + V(0, neckLen * 0.4, 0), V(0, 0, 0.3), paper, SMOOTH, "wedge", A(-10, 0, 0), nil, "Head")
		deco(ctx, head, "Beak", V(0.12, 0.12, 0.7), V(0, -0.1, 0.65), edge)
		for _, sd in { 1, -1 } do
			deco(ctx, head, "Seal", V(0.14, 0.14, 0.14), V(sd * 0.18, 0.05, 0.15), d.eye, NEON, "ball")
		end
		if neckLen > 1 then
			deco(ctx, body, "PaperNeck", V(0.2, neckLen, 0.25), headAt + V(0, neckLen * 0.2, -0.1), paper, SMOOTH, nil, A(if k.swan then 25 else 15, 0, 0))
		end
		for _, sd in { 1, -1 } do
			local nm = if sd > 0 then "WingR" else "WingL"
			-- (the body is turned half round, so its right is the world's left)
			local wing = joint(ctx, body, "PaperWing", V(2.8, 0.08, 1.4), V(-sd * 0.4, 0.3, 0), V(-sd * 1.4, 0, 0), paper, SMOOTH, nil, nil, nil, nm)
			deco(ctx, wing, "WingFold", V(1.4, 0.06, 0.9), V(-sd * 1.2, 0.02, -0.35), shade(paper, 0.9), SMOOTH, "wedge", A(0, sd * 90, 0))
			deco(ctx, wing, "Crease", V(2.6, 0.1, 0.04), V(0, 0.02, 0.2), shade(paper, 0.7))
			deco(ctx, wing, "Edge", V(2.8, 0.1, 0.08), V(0, 0.02, 0.68), edge)
		end
		if k.dragon then
			-- (a paper dragon's long folded tail, off the root: the body is turned round)
			local tip = tailChain(ctx, root, V(0, 0.45, 1.0), 3, 0.35, 1.1, paper, 0, 0.2)
			deco(ctx, tip, "TailFan", V(0.8, 0.06, 0.6), V(0, 0, 0.6), edge, SMOOTH)
		else
			joint(ctx, body, "PaperTail", V(0.8, 0.08, 1.0), V(0, 0.25, -1.1), V(0, 0, -0.5), shade(paper, 0.95), SMOOTH, "wedge", A(-15, 0, 0), nil, "Tail")
		end
		if k.crane then
			for _, sd in { 1, -1 } do
				joint(ctx, body, "Stilt", V(0.06, 1.4, 0.06), V(sd * 0.15, -0.6, 0), V(0, -0.7, 0), edge, nil, nil, nil, nil, if sd > 0 then "LegR" else "LegL")
			end
		end
		if k.seal then
			deco(ctx, body, "WaxSeal", V(0.08, 0.5, 0.5), V(0, 0.35, 0.3), rgb(180, 30, 40), SMOOTH, "cyl", A(0, 0, 90))
			for i = 1, 3 do
				deco(ctx, body, "Script", V(0.05, 0.05, 0.9), V((i - 2) * 0.15, 0.31, -0.5), DARK)
			end
		end
		if k.ink then
			for i = 1, 3 do
				deco(ctx, body, "Ink", V(0.18, 0.4 + i * 0.1, 0.18), V((i - 2) * 0.3, -0.85, (i - 2) * 0.4), rgb(20, 20, 30), GLASS, "ball")
			end
		end
		if k.swan then
			ring(ctx, head, 3, 0.1, 0.35, V(0.06, 0.5, 0.06), edge, nil, "Plume", nil, -20)
		end
		if k.dragon then
			-- a paper dragon: horns and whiskers, a ridge of folds
			for _, sd in { 1, -1 } do
				deco(ctx, head, "Horn", V(0.08, 0.6, 0.08), V(sd * 0.12, 0.35, -0.1), edge, nil, nil, A(-40, 0, -sd * 15))
				deco(ctx, head, "Whisker", V(0.03, 0.03, 0.9), V(sd * 0.15, -0.15, 0.6), edge, nil, nil, A(10, -sd * 25, 0))
			end
			for i = 1, 4 do
				deco(ctx, body, "Spine", V(0.05, 0.35, 0.3), V(0, 0.45, -0.8 + i * 0.35), edge, nil, "wedge")
			end
		end
		if (k.flock or 0) > 0 then
			for i = 1, math.min(k.flock, 5) do
				local h = hub(ctx, root, V(0, 0.5, 0), "Whirl" .. i, A(0, i * 72, (i % 2) * 12))
				local c = deco(ctx, h, "Cranelet", V(0.25, 0.18, 0.5), V(2.6 + (i % 2) * 0.4, (i % 3) * 0.3, 0), paper, SMOOTH, "wedge", A(0, 90, 0))
				deco(ctx, c, "CraneletWing", V(0.8, 0.04, 0.25), V(0, 0.08, 0), paper)
			end
		end
		if k.flames then
			for _, m in ctx.model:GetDescendants() do
				if m:IsA("BasePart") and m.Name == "PaperWing" then
					local x = if m.CFrame.Position.X > 0 then 1 else -1
					local local_ = m.CFrame:VectorToObjectSpace(Vector3.new(x, 0, 0))
					deco(ctx, m, "WingFlame", V(0.6, 0.5, 0.6), V((if local_.X > 0 then 1 else -1) * 1.45, 0.1, 0), rgb(255, 150, 60), NEON, "ball").Transparency = 0.2
				end
			end
		end
		ctx.hover = 2.8
	end

	-- ── glimmersnails: snails with crystal shells ───────────────────────────────
	PLANS.snail = function(ctx)
		local d, k = ctx.d, kinOf(ctx)
		makeRoot(ctx, V(1.2, 0.8, 1.6), 0.4)
		local root = ctx.root
		local flesh, crystal = d.c, d.a
		local head = joint(ctx, root, "SnailHead", V(0.9, 0.8, 1.0), V(0, 0.2, -0.8), V(0, 0.2, -0.3), flesh, SMOOTH, nil, A(-15, 0, 0), nil, "Head")
		for _, sd in { 1, -1 } do
			local stalk = joint(ctx, head, "Stalk", V(0.1, 0.9, 0.1), V(sd * 0.22, 0.35, -0.1), V(0, 0.45, 0), flesh, nil, nil, A(-15, 0, -sd * 20), nil, if sd > 0 then "AntR" else "AntL")
			deco(ctx, stalk, "Eye", V(0.2, 0.2, 0.2), V(0, 0.5, 0), d.eye, NEON, "ball")
			deco(ctx, head, "Feeler", V(0.08, 0.08, 0.4), V(sd * 0.25, -0.25, -0.55), flesh, nil, nil, A(20, sd * 20, 0))
		end
		joint(ctx, head, "Mouth", V(0.4, 0.08, 0.2), V(0, -0.35, -0.45), V(0, 0, -0.05), shade(flesh, 0.6), nil, nil, nil, nil, "Jaw")
		-- the foot: soft segments trailing behind (Seg1..)
		local last = segmentChain(ctx, 4, 1.15, 0.55, 0.75, false, flesh, crystal, 0.45)
		local _ = last
		-- (and the soft middle under the shell, head to tail)
		deco(ctx, root, "SnailBody", V(1.2, 0.6, 1.9), V(0, -0.1, 0), flesh, SMOOTH)
		-- the shell (it sways with the body: Torso)
		local shell = hub(ctx, root, V(0, 0.55, 0.45), "Torso")
		for i = 1, 3 do
			local f = 1 - (i - 1) * 0.28
			local w = deco(ctx, shell, "Whorl", V(1.7 * f, 1.7 * f, 1.7 * f), V(0, 0.55 + (i - 1) * 0.5, 0.2 + (i - 1) * 0.25), if i % 2 == 0 then crystal else mix(crystal, WHITE, 0.2), GLASS, "ball")
			w.Transparency = 0.15
		end
		deco(ctx, shell, "ShellCore", V(0.8, 0.8, 0.8), V(0, 0.6, 0.2), d.eye, NEON, "ball")
		deco(ctx, shell, "Lip", V(1.5, 0.25, 0.6), V(0, -0.1, -0.2), shade(crystal, 0.8), GLASS)
		if k.trail then
			deco(ctx, root, "SlimeTrail", V(1.0, 0.05, 2.5), V(0, -0.4, 1.8), rgb(200, 255, 220), GLASS).Transparency = 0.5
			for i = 1, 3 do
				deco(ctx, shell, "Ridge", V(0.15, 0.3, 1.4), V((i - 2) * 0.4, 1.2, 0.3), shade(crystal, 0.85), GLASS)
			end
		end
		if k.siphon then
			deco(ctx, head, "Siphon", V(0.7, 0.2, 0.2), V(0.3, 0.1, -0.6), shade(flesh, 0.8), nil, "cyl", A(0, 90, 0))
			deco(ctx, head, "Drip", V(0.18, 0.18, 0.18), V(0.3, -0.05, -1.0), crystal, NEON, "ball")
		end
		if k.lamp then
			deco(ctx, shell, "Lamp", V(0.6, 0.9, 0.6), V(0, 1.85, 0.6), d.eye, NEON)
			deco(ctx, shell, "LampCap", V(0.75, 0.15, 0.75), V(0, 2.35, 0.6), shade(GOLD, 0.8), METAL)
		end
		if k.geode then
			deco(ctx, shell, "Geode", V(1.9, 1.9, 1.9), V(0, 0.7, 0.3), rgb(120, 112, 104), ROCK, "ball")
			for i = 1, 6 do
				local a = i / 6 * math.pi * 2
				deco(ctx, shell, "Crystal", V(0.3, 0.9, 0.3), V(math.cos(a) * 0.6, 1.5, 0.3 + math.sin(a) * 0.6), crystal, NEON, nil, A(math.sin(a) * 20, 0, -math.cos(a) * 20), roleFor("crystal_cluster"))
			end
		end
		if k.prism then
			for i = 1, 5 do
				local a = i / 5 * math.pi * 2
				deco(ctx, shell, "Prism", V(0.35, 1.1, 0.35), V(math.cos(a) * 0.7, 1.2, 0.3 + math.sin(a) * 0.7), ({ rgb(255, 120, 120), rgb(255, 220, 120), rgb(140, 255, 160), rgb(120, 190, 255), rgb(220, 140, 255) })[i], GLASS, nil, A(math.sin(a) * 30, 0, -math.cos(a) * 30))
			end
		end
		if k.spire then
			local tower = deco(ctx, shell, "Spire", V(0.7, 2.2, 0.7), V(0, 2.4, 0.5), rgb(220, 216, 206), SLATE)
			deco(ctx, tower, "SpireRoof", V(0.85, 1.0, 0.85), V(0, 1.55, 0), rgb(60, 90, 140), SLATE, nil, A(0, 45, 0))
			deco(ctx, tower, "Window", V(0.25, 0.5, 0.06), V(0, 0.3, -0.37), d.eye, NEON)
			local b = joint(ctx, tower, "SpireBell", V(0.08, 0.3, 0.08), V(0, 0.9, 0), V(0, -0.15, 0), DARK, METAL, nil, nil, nil, "Sway1")
			deco(ctx, b, "Bell", V(0.35, 0.35, 0.35), V(0, -0.25, 0), GOLD, METAL, "ball")
			for _, sd in { 1, -1 } do
				deco(ctx, shell, "Buttress", V(0.25, 1.4, 0.25), V(sd * 0.75, 1.6, 0.5), rgb(210, 206, 196), SLATE, nil, A(0, 0, sd * 25))
			end
		end
		ctx.hover = 0
	end
end
