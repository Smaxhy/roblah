--[[
	MOVE FORMS (BitLeveling): the solid body of every move, built per SHAPE x ELEMENT.

	The play-test: "a lot of the moves don't have effects or models, like crystal stuff with
	magic, just sound". The old shapes leaned on particles and on the ForceField material, which
	draws next to nothing on a plain part, so a Crystal Prison had no crystal in it. This module
	gives every move a body made of real parts: a builder for its SHAPE (bolt, threads, beam,
	wave, fan, ring, field, rain, wall, dome, coat, cage, spikes, eruption, pillar, smite, meteor,
	summon, dash, leap, blink, strike, implode, chain, cataclysm) drawn in the STYLE of its
	element (crystal, storm, fire, frost, void, light, poison, earth, water, wind, steel, life,
	mana, sound): each style has its own piece (shard, arc, tongue, slab, ray, bubble, rock,
	drop, gust, blade, leaf, prism, ripple), material, colours, motion and way of ending
	(shatter, flick, lick up, sink, rise, pop, crumble, splash, blow away).

	Every form has a wind-up (pieces grow or gather), a release (they fly, stand or close) and a
	fade (they end in the style's own way). Bigger by tier (E to S), bigger again for an upgraded
	form, an Unbound one and an ultimate.

		MoveForms.play(d, I, opts)      -- d: the server's message, I: SkillFx's worked-out info
		                                   returns how many pieces it drew
		MoveForms.describe(ab, d?)      -- { builder, style, piece, material, color, scale, fin }
		MoveForms.QUALITY               -- 0 low, 1 medium, 2 high (SkillFx.QUALITY sets it)
		MoveForms.stats                 -- { moves, pieces, last }

	Parts are pooled (client/CombatFx.livePart), capped per move and by the pool's own budget, and
	always handed back. Neon is kept to thin and small pieces; big ones are Glass, Ice, Slate or
	plain. Nothing here collides, is queried or touched.
]]
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Abilities = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Abilities"))
local CombatFx = require(script.Parent:WaitForChild("CombatFx"))

-- (the drawn beats over the solid pieces: the flash, the body, the ring, the floor)
local MoveBeats = require(script.Parent:WaitForChild("MoveBeats"))

local MoveForms = {}
MoveForms.QUALITY = 2
MoveForms.CAP = { [0] = 16, [1] = 30, [2] = 48 } -- pieces a move may draw, by quality
-- pooled parts all the forms out at once may hold (their own budget, apart from the flash
-- layer's), by client/CombatFx's tier: a PC at a high graphics level, any other PC, a phone
MoveForms.RESERVE = { high = 150, base = 100, low = 48 }
MoveForms.stats = { moves = 0, pieces = 0, last = 0 }

local V = Vector3.new
local UP = Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)
local rad, sin, cos, pi, clamp, max, min = math.rad, math.sin, math.cos, math.pi, math.clamp, math.max, math.min
-- (its own scatter, so drawing a form never shifts the dice anything else rolls)
local seed = 12345
local function rnd(): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end
local M_ = Enum.Material
local BLOCK, BALL, CYL, WEDGE = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.PartType.Wedge
-- (a corner wedge: a block cut to a point off to one side; one part, and never a plain box)
local CORNER = Enum.PartType.CornerWedge

-- ── the styles: one per element (and "crystal", a school's own) ─────────────────────────
-- piece: what one piece is; mat: what big pieces are made of; tr: how see-through; glow: may its
-- small pieces be Neon; mix: how far the second and third colours sit from the first;
-- spin: degrees a second round its own axis; fin: how a standing piece ends; lean: how far
-- standing pieces lean (degrees); squat: height over width of a standing piece
local STYLE: { [string]: any } = {
	crystal = { piece = "shard", mat = M_.Glass, tr = 0.18, glow = false, spin = 0, fin = "shatter", lean = 16, squat = 3.4, refl = 0.25 },
	frost = { piece = "shard", mat = M_.Ice, tr = 0.08, glow = false, spin = 0, fin = "shatter", lean = 24, squat = 2.2, refl = 0.1 },
	storm = { piece = "arc", mat = M_.Neon, tr = 0.1, glow = true, spin = 0, fin = "flick", lean = 34, squat = 7 },
	fire = { piece = "tongue", mat = M_.Neon, tr = 0.3, glow = true, spin = 0, fin = "lick", lean = 12, squat = 2.6 },
	void = { piece = "slab", mat = M_.SmoothPlastic, tr = 0.05, glow = false, spin = 0, fin = "sink", lean = 6, squat = 4.2, dark = true },
	light = { piece = "ray", mat = M_.Neon, tr = 0.35, glow = true, spin = 0, fin = "rise", lean = 2, squat = 9 },
	poison = { piece = "bubble", mat = M_.Glass, tr = 0.32, glow = false, spin = 0, fin = "pop", lean = 0, squat = 1 },
	earth = { piece = "rock", mat = M_.Slate, tr = 0, glow = false, spin = 0, fin = "crumble", lean = 20, squat = 1.5, dark = true },
	water = { piece = "drop", mat = M_.Glass, tr = 0.42, glow = false, spin = 0, fin = "splash", lean = 0, squat = 1 },
	wind = { piece = "gust", mat = M_.SmoothPlastic, tr = 0.5, glow = false, spin = 420, fin = "blow", lean = 30, squat = 1.6 },
	steel = { piece = "blade", mat = M_.Metal, tr = 0, glow = false, spin = 0, fin = "fade", lean = 10, squat = 4.5, refl = 0.35 },
	life = { piece = "leaf", mat = M_.Grass, tr = 0, glow = false, spin = 200, fin = "rise", lean = 40, squat = 1.2 },
	mana = { piece = "prism", mat = M_.Glass, tr = 0.3, glow = false, spin = 60, fin = "fade", lean = 4, squat = 2.6, refl = 0.15 },
	sound = { piece = "ripple", mat = M_.Glass, tr = 0.6, glow = false, spin = 0, fin = "pop", lean = 0, squat = 0.2 },
}
MoveForms.STYLE = STYLE
-- WHAT A STYLE'S PIECES ARE where this device can build solid shapes (client/GemMesh): what stands, what
-- flies or breaks off, and what a big one is. Crystal is thick cut prisms with a pale edge; frost is thin
-- crooked needles; earth is broken stone; mana a small stone with a point at each end.
local GEM: { [string]: any } = {
	crystal = { stand = "spire", fly = "double", big = "cluster", tr = 0.12, refl = 0.16, w = 1.7, h = 1.3 },
	frost = { stand = "icicle", fly = "icicle", big = "icicle", tr = 0.06, refl = 0.04, w = 2.1, h = 1.5 },
	earth = { stand = "boulder", fly = "boulder", big = "boulder", tr = 0, refl = 0, w = 1.8, h = 1.35 },
	mana = { fly = "double", stand = "double", big = "double", tr = 0.2, refl = 0.1, w = 0.8, h = 1.2 },
}
local ELEMENT_STYLE = {
	physical = "steel", fire = "fire", frost = "frost", lightning = "storm", wind = "wind", earth = "earth", water = "water",
	holy = "light", void = "void", venom = "poison", life = "life", mana = "mana", sound = "sound",
}
-- a move's school or name can say what it's made of, whatever its element (Crystal Magic is mana)
local WORDS = {
	{ "crystal", "crystal" }, { "facet", "crystal" }, { "gem", "crystal" }, { "glass", "crystal" }, { "prism", "crystal" },
	{ "glaci", "frost" }, { "icicle", "frost" }, { "storm", "storm" }, { "thunder", "storm" }, { "static", "storm" },
}
function MoveForms.styleOf(ab: any?, element: string?): string
	local el = element or (ab and ab.element) or "mana"
	local base = ELEMENT_STYLE[el] or "mana"
	if ab then
		local text = string.lower(tostring(ab.group or "") .. " " .. tostring(ab.id or "") .. " " .. tostring(ab.name or ""))
		for _, w in WORDS do
			if string.find(text, w[1], 1, true) then
				-- (a word only moves a move to a style near its element: a fire move named Storm stays fire)
				if w[2] == "crystal" and (el == "mana" or el == "frost" or el == "earth" or el == "holy" or el == "physical") then
					return "crystal"
				elseif w[2] == "frost" and (el == "water" or el == "mana") then
					return "frost"
				elseif w[2] == "storm" and (el == "wind" or el == "water" or el == "mana") then
					return "storm"
				end
			end
		end
	end
	return base
end

-- ── the builders: which one draws each shape ─────────────────────────────────────────────
local BUILDER = {
	projectile = "bolt", needle = "needle", piercer = "beam", lance = "beam", volley = "volley", barrage = "threads",
	wave = "wave", cone = "fan", slash = "crescent", strike = "strike", nova = "ring", shockwave = "ripple", taunt = "ripple",
	cataclysm = "cataclysm", field = "field", storm = "rain", rain = "rain", wall = "wall", dome = "dome", ward = "coat",
	aura = "coat", haste = "streaks", renew = "spiral", cleanse = "spiral", motes = "coat", orbit = "coat", bind = "cage",
	curse = "seal", spikes = "spikes", eruption = "eruption", pillar = "pillar", smite = "smite", meteor = "meteor",
	construct = "summon", legion = "summon", dash = "dash", leap = "leap", blink = "blink", implode = "implode", chain = "chain",
}
MoveForms.BUILDER = BUILDER

-- how big a move is drawn: its tier, an upgraded form, an Unbound one, an awakened one, an ultimate
function MoveForms.scaleOf(ab: any?, d: any?): number
	local tier = clamp(tonumber((d and d.tier) or (ab and ab.tier)) or 1, 1, 6)
	local s = 0.78 + tier * 0.12
	if d then
		s += (tonumber(d.up) or 0) * 0.07
		if d.unbound then
			s += 0.3
		end
		if d.awakened then
			s += 0.12
		end
		if d.form then
			s += 0.1
		end
	end
	if ((d and d.slot) or (ab and ab.slot)) == "G" then
		s *= 1.25
	end
	return s
end

local function rgb(t: any): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end
local function paletteOf(el: string, awakened: boolean?): any
	local e = (awakened and Abilities.AWAKENED[el]) or Abilities.ELEMENTS[el] or Abilities.ELEMENTS.mana
	return { core = rgb(e.core), glow = rgb(e.glow), dark = rgb(e.dark) }
end
-- the three colours a style's pieces come in
local function coloursOf(styleName: string, pal: any): { Color3 }
	local S = STYLE[styleName]
	if styleName == "crystal" then
		-- (crystal is never one flat blue: a pale one, the element's, and a rose one)
		return { pal.core:Lerp(WHITE, 0.25), pal.glow, pal.core:Lerp(Color3.fromRGB(255, 150, 210), 0.45) }
	elseif S.dark then
		return { pal.dark:Lerp(pal.core, 0.25), pal.dark, pal.core }
	elseif S.glow then
		-- (restrained: the bright colour pulled a little toward the element's own, never pure white)
		return { pal.core, pal.glow:Lerp(pal.core, 0.35), pal.core:Lerp(pal.dark, 0.25) }
	end
	return { pal.core, pal.glow:Lerp(pal.core, 0.3), pal.core:Lerp(pal.dark, 0.35) }
end

-- what describes a move's body (tests compare these: two elements never share one, a tier up is bigger)
function MoveForms.describe(ab: any, d: any?): any
	local el = (d and d.element) or ab.element or "mana"
	local styleName = MoveForms.styleOf(ab, el)
	local S = STYLE[styleName]
	local pal = paletteOf(el, d and d.awakened == true)
	local c = coloursOf(styleName, pal)[1]
	return {
		builder = BUILDER[(d and d.shape) or ab.shape] or "ring",
		style = styleName, piece = S.piece, material = S.mat.Name, fin = S.fin,
		color = string.format("%d,%d,%d", c.R * 255, c.G * 255, c.B * 255),
		scale = MoveForms.scaleOf(ab, d),
	}
end

-- ── one move being drawn ──
local function countOf(M: any, n: number): number
	return max(1, math.floor(n * M.q + 0.5))
end
-- a pooled part doing f(part, u) for `life` seconds after `t0` (hidden before then)
local function raw(M: any, shape: Enum.PartType, props: any, t0: number, life: number, f: (BasePart, number) -> ()): boolean
	if M.n >= M.cap then
		return false
	end
	local total = t0 + life
	local k0 = t0 / total
	props.Transparency = 1
	props.Name = "FormPiece"
	local p = CombatFx.livePart(shape, props, total, function(part, k)
		if k < k0 then
			return
		end
		f(part, if k0 >= 1 then 1 else (k - k0) / (1 - k0))
	end, M.reserve)
	if not p then
		return false
	end
	M.n += 1
	return true
end
-- up fast with a little overshoot, held, then down: 0..1 over u, a = end of the rise, b = start of the end
local function swell(u: number, a: number, b: number): (number, number)
	if u < a then
		local x = u / a
		return 1 + 1.7 * (x - 1) ^ 3 + 0.7 * (x - 1) ^ 2, 0
	elseif u < b then
		return 1, 0
	end
	return 1, (u - b) / max(1e-3, 1 - b)
end
local function pick(M: any, i: number): Color3
	return M.colours[(i - 1) % 3 + 1]
end
-- the material a piece of this size wears: Neon only while it's small or thin
local function wear(M: any, sx: number, sy: number, sz: number): Enum.Material
	local S = M.S
	if S.mat ~= M_.Neon then
		return S.mat
	end
	local a = max(sx, sy, sz)
	local c = min(sx, sy, sz)
	local b = sx + sy + sz - a - c
	return if b <= 0.45 or a * b <= 5 then M_.Neon else M_.SmoothPlastic
end
-- one piece's shape and size from a width and a height, and the turn that stands it up
-- (and, where they're built, which faceted shape it is)
local function shapeOf(M: any, w: number, h: number, role: string?): (Enum.PartType, Vector3, CFrame, string?)
	local piece = M.S.piece
	local G = M.gem
	if G then
		local wide = w * G.w
		return CORNER, V(wide, h * G.h, wide), CFrame.new(), if role == "fly" then G.fly elseif w >= 1.25 then G.big else G.stand
	end
	if piece == "shard" then
		return CORNER, V(w * 1.15, h * 1.25, w * 1.15), CFrame.Angles(0, pi / 4, 0)
	elseif piece == "arc" then
		return BLOCK, V(0.16 + w * 0.08, h * 1.8, 0.16 + w * 0.08), CFrame.new()
	elseif piece == "tongue" then
		return WEDGE, V(w * 0.34, h * 1.15, w), CFrame.new()
	elseif piece == "slab" then
		return WEDGE, V(w * 0.34, h * 1.1, w), CFrame.new()
	elseif piece == "ray" then
		return BLOCK, V(w * 0.28, h * 2, w * 0.28), CFrame.new()
	elseif piece == "bubble" or piece == "drop" then
		local s = min((w + h) * 0.85, 4.4) -- (a tall one is a bigger bubble, never a dome over the fight)
		return BALL, V(s, s, s), CFrame.new()
	elseif piece == "rock" then
		return CORNER, V(w * 1.5, h * 1.2, w * 1.3), CFrame.Angles(0, 0.6, 0)
	elseif piece == "gust" then
		return BLOCK, V(w * 2.1, 0.12, w * 0.45), CFrame.new()
	elseif piece == "blade" then
		return WEDGE, V(w * 0.16, h * 1.15, w * 0.7), CFrame.new()
	elseif piece == "leaf" then
		return BLOCK, V(w * 0.9, 0.1, w * 0.5), CFrame.new()
	elseif piece == "prism" then
		return CORNER, V(w * 0.95, h * 1.2, w * 0.95), CFrame.Angles(0, pi / 4, 0)
	end
	-- ripple: a thin disc lying flat (a cylinder's axis is X)
	return CYL, V(0.14, w * 2, w * 2), CFrame.Angles(0, 0, pi / 2)
end
local function flatPiece(M: any): boolean
	local p = M.S.piece
	return p == "gust" or p == "leaf" or p == "ripple"
end
-- how a standing piece ends, in its style's own way: returns (scaleXZ, scaleY, lift, transparency add, slide)
local function ending(M: any, f: number): (number, number, number, number)
	local fin = M.S.fin
	if f <= 0 then
		return 1, 1, 0, 0
	elseif fin == "shatter" then
		-- (holds whole, then cracks apart at the very end: the burst of chips is drawn by `chips`)
		return 1 + f * 0.15, 1, 0, if f > 0.55 then (f - 0.55) / 0.45 else 0
	elseif fin == "flick" then
		return 1, 1, 0, if (f * 9) % 1 > 0.5 then 1 else f
	elseif fin == "lick" then
		return 1 - f * 0.6, 1 + f * 0.5, f * 1.5, f
	elseif fin == "sink" then
		return 1, 1 - f, 0, f * 0.3
	elseif fin == "rise" then
		return 1 - f * 0.5, 1, f * 4, f
	elseif fin == "pop" then
		return 1 + f * 0.7, 1 + f * 0.7, 0, f
	elseif fin == "crumble" then
		return 1, 1 - f * 0.9, 0, f * f
	elseif fin == "splash" then
		return 1 + f * 1.2, 1 - f * 0.85, 0, f
	elseif fin == "blow" then
		return 1 + f * 0.6, 1, f * 1.2, f
	end
	return 1, 1, 0, f
end

-- a piece standing on a base: it grows out of it, holds, ends in its style's way
-- o: { w, h, t0, hold, rise?, lean?, i?, yaw?, tilt? (a CFrame over the base), center? }
local function stand(M: any, base: Vector3, o: any): boolean
	local S = M.S
	local w, h = o.w, o.h
	local shape, size, turn, gem = shapeOf(M, w, h)
	local rise = o.rise or 0.22
	local hold = o.hold or 0.6
	local fade = o.fade or 0.35
	local life = rise + hold + fade
	local a, b = rise / life, (rise + hold) / life
	local lean = rad((o.lean or S.lean) * (rnd() * 2 - 1))
	local yaw = o.yaw or rnd() * pi * 2
	local spin = rad(S.spin)
	local tr = S.tr
	local frame = CFrame.new(base) * CFrame.Angles(0, yaw, 0) * (o.tilt or CFrame.Angles(lean, 0, lean * 0.6))
	local flat = flatPiece(M)
	local lift = if flat then (o.float or h * 0.5) else 0
	local i = o.i or 1
	return raw(M, shape, { Material = wear(M, size.X, size.Y, size.Z), Color = pick(M, i), Size = size, Gem = gem }, o.t0 or 0, life, function(p, u)
		local g, f = swell(u, a, b)
		local sxz, sy, up, fa = ending(M, f)
		local y = size.Y * (if flat then 1 else g * sy)
		local wob = if S.fin == "lick" then 1 + 0.12 * sin(u * 40 + i) else 1
		p.Size = V(max(0.05, size.X * (if flat then g else min(1, 0.45 + 0.55 * g)) * sxz), max(0.05, y * wob), max(0.05, size.Z * (if flat then g else min(1, 0.45 + 0.55 * g)) * sxz))
		p.CFrame = frame * CFrame.new(0, (if flat then lift * g else y * wob * 0.5) + up, 0) * turn * CFrame.Angles(0, spin * u * life, 0)
		p.Transparency = clamp(tr + (1 - tr) * fa, 0, 1)
		p.Reflectance = S.refl or 0
	end)
end
-- a thin bright core up the middle of a standing thing (the only Neon in a crystal or a wall)
local function core(M: any, base: Vector3, h: number, t0: number, life: number, width: number?)
	local wd = width or 0.14
	raw(M, BLOCK, { Material = M_.Neon, Color = M.pal.glow:Lerp(M.pal.core, 0.3), Size = V(wd, h, wd) }, t0, life, function(p, u)
		local g = min(1, u * 5)
		p.Size = V(wd, max(0.05, h * g), wd)
		p.CFrame = CFrame.new(base + V(0, h * g * 0.5, 0))
		p.Transparency = clamp(0.25 + 0.75 * max(0, (u - 0.7) / 0.3), 0, 1)
	end)
end
-- chips thrown out of a point: small pieces that fly, fall and shrink (a shatter, a landing)
local function chips(M: any, at: Vector3, n: number, power: number, t0: number, size: number?)
	local S = M.S
	for i = 1, countOf(M, n) do
		local a = rnd() * pi * 2
		local dir = V(cos(a), 0.5 + rnd() * 0.9, sin(a))
		local sp = power * (0.5 + rnd() * 0.7)
		local s = (size or 0.45) * (0.6 + rnd() * 0.8) * M.s
		local shape, sz, turn, gem = shapeOf(M, s, s * min(S.squat, 2.2), "fly")
		local rot = CFrame.Angles(rnd() * 6, rnd() * 6, rnd() * 6)
		local life = 0.45 + rnd() * 0.3
		local grav = if S.fin == "rise" or S.fin == "lick" then 6 else -26
		if not raw(M, shape, { Material = wear(M, sz.X, sz.Y, sz.Z), Color = pick(M, i), Size = sz, Gem = gem }, t0, life, function(p, u)
			local t = u * life
			p.CFrame = CFrame.new(at + dir * sp * t + V(0, 0.5 * grav * t * t, 0)) * rot * CFrame.Angles(u * 7, u * 5, 0) * turn
			p.Size = sz * max(0.1, 1 - u * 0.7)
			p.Transparency = clamp(S.tr + (1 - S.tr) * u * u, 0, 1)
		end) then
			break
		end
	end
end
-- a piece flying from a to b (o: { w, h, t0, dur, arc? (height), side? (sideways bow), i?, done? })
local function fly(M: any, a: Vector3, b: Vector3, o: any): boolean
	local S = M.S
	local shape, size, turn, gem = shapeOf(M, o.w, o.h, "fly")
	local along = b - a
	local dirn = if along.Magnitude > 1e-3 then along.Unit else V(0, 0, -1)
	local sideV = dirn:Cross(UP)
	sideV = if sideV.Magnitude > 1e-3 then sideV.Unit else V(1, 0, 0)
	local arc, side = o.arc or 0, o.side or 0
	local spin = rad(max(S.spin, 240))
	-- (a tall piece flies point first: its long axis laid along the path)
	local lay = if flatPiece(M) or shape == BALL then CFrame.new() else CFrame.Angles(-pi / 2, 0, 0)
	local landed = false
	return raw(M, shape, { Material = wear(M, size.X, size.Y, size.Z), Color = pick(M, o.i or 1), Size = size, Gem = gem }, o.t0 or 0, o.dur, function(p, u)
		local pos = a + along * u + UP * (arc * sin(u * pi)) + sideV * (side * sin(u * pi))
		local ahead = a + along * min(1, u + 0.03) + UP * (arc * sin(min(1, u + 0.03) * pi)) + sideV * (side * sin(min(1, u + 0.03) * pi))
		local look = if (ahead - pos).Magnitude > 1e-3 then CFrame.lookAt(pos, ahead) else CFrame.new(pos)
		p.CFrame = look * lay * turn * CFrame.Angles(0, spin * u * o.dur, 0)
		p.Size = size * min(1, 0.3 + u * 6)
		p.Transparency = clamp(S.tr + (if u > 0.92 then (u - 0.92) / 0.08 else 0), 0, 1)
		if u >= 0.98 and not landed then
			landed = true
			if o.done then
				o.done()
			end
		end
	end)
end
-- a straight length of light or matter between two points: snaps out, holds, thins away
-- o: { width, t0, snap, hold, fade, color?, material?, tr? }
local function span(M: any, a: Vector3, b: Vector3, o: any): boolean
	local len = (b - a).Magnitude
	if len < 0.05 then
		return false
	end
	local dirn = (b - a).Unit
	local wd = o.width
	local snap, hold, fade = o.snap or 0.08, o.hold or 0.25, o.fade or 0.2
	local life = snap + hold + fade
	local tr = o.tr or 0.15
	local mat = o.material or (if wd <= 0.4 then M_.Neon else (if M.S.mat == M_.Neon then M_.SmoothPlastic else M.S.mat))
	return raw(M, BLOCK, { Material = mat, Color = o.color or M.pal.glow:Lerp(M.pal.core, 0.3), Size = V(wd, wd, 0.1) }, o.t0 or 0, life, function(p, u)
		local t = u * life
		local reach = min(1, t / snap)
		local f = max(0, (t - snap - hold) / fade)
		local l = max(0.1, len * reach)
		p.Size = V(max(0.03, wd * (1 - f * 0.8)), max(0.03, wd * (1 - f * 0.8)), l)
		p.CFrame = CFrame.lookAt(a + dirn * l * 0.5, a + dirn * (l + 1))
		p.Transparency = clamp(tr + (1 - tr) * f, 0, 1)
	end)
end
-- pieces circling a point that may move (centerOf), for `seconds`
local function circle(M: any, centerOf: () -> Vector3, n: number, radius: number, height: number, seconds: number, o: any?)
	local S = M.S
	local speed = (o and o.speed) or 2.4
	local w, h = (o and o.w) or 0.5 * M.s, (o and o.h) or 0.5 * M.s * min(S.squat, 4)
	local climb = (o and o.climb) or 0
	n = countOf(M, n)
	for i = 1, n do
		local shape, size, turn, gem = shapeOf(M, w, h, "fly")
		local ph = (i - 1) / n * pi * 2
		if not raw(M, shape, { Material = wear(M, size.X, size.Y, size.Z), Color = pick(M, i), Size = size, Gem = gem }, (o and o.t0) or 0, seconds, function(p, u)
			local t = u * seconds
			local a = ph + t * speed
			local c = centerOf()
			local g = min(1, u * 8)
			local f = max(0, (u - 0.85) / 0.15)
			local r = radius * (0.4 + 0.6 * g)
			local y = height + sin(t * 3 + ph * 2) * 0.35 + climb * u
			local lean = if S.piece == "arc" then CFrame.Angles(sin(t * 23 + i) * 0.7, 0, cos(t * 19 + i * 2) * 0.7) else CFrame.Angles(rad(S.lean) * 0.5, 0, 0)
			p.CFrame = CFrame.new(c + V(cos(a) * r, y, sin(a) * r)) * CFrame.Angles(0, -a, 0) * lean * turn
			p.Size = size * max(0.1, g * (1 - f * 0.6))
			p.Transparency = clamp(S.tr + (1 - S.tr) * f + (if S.fin == "flick" and (t * 14 + i) % 1 > 0.8 then 0.6 else 0), 0, 1)
		end) then
			break
		end
	end
end
-- a flat disc on the ground that widens and fades (a zone's floor, a ring's wake)
local function floorDisc(M: any, at: Vector3, r0: number, r1: number, t0: number, life: number, tr: number?)
	local base = tr or 0.7
	-- (a picture of the style's own where this device has them; a plain disc where it doesn't)
	if MoveBeats.floor(M, at, r0, r1, t0, life, clamp((1 - base) * 2.1, 0.3, 0.7)) then
		return
	end
	raw(M, CYL, { Material = if M.S.dark then M_.SmoothPlastic else M_.Glass, Color = if M.S.dark then M.pal.dark else M.pal.core, Size = V(0.12, r0 * 2, r0 * 2) }, t0, life, function(p, u)
		local r = r0 + (r1 - r0) * (1 - (1 - u) ^ 3)
		p.Size = V(0.12, r * 2, r * 2)
		p.CFrame = CFrame.new(at + V(0, 0.08, 0)) * CFrame.Angles(0, 0, pi / 2)
		p.Transparency = clamp(base + (1 - base) * u * u, 0, 1)
	end)
end
local function glow(M: any, at: Vector3, brightness: number, range: number, life: number)
	if M.lights < 2 then
		M.lights += 1
		pcall(CombatFx.light, at, M.pal.core, brightness, range * 0.5, range, life)
	end
end
-- a few glints of light (a ParticleEmitter on a holder handed to Debris)
local function glints(M: any, at: Vector3, n: number, size: number)
	if M.q < 0.6 or not M.root then
		return
	end
	pcall(function()
		local holder = Instance.new("Part")
		holder.Name = "FormGlints"
		holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch = true, false, false, false
		holder.Transparency = 1
		holder.Size = V(1, 1, 1)
		holder.CFrame = CFrame.new(at)
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(M.pal.glow:Lerp(M.pal.core, 0.3))
		pe.LightEmission = 0.6
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		pe.Lifetime = NumberRange.new(0.4, 0.9)
		pe.Speed = NumberRange.new(2, 7)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Rate = 0
		pe.Parent = holder
		holder.Parent = M.root
		Debris:AddItem(holder, 1.6)
		pe:Emit(countOf(M, n))
	end)
end
local function ground(M: any, p: Vector3): Vector3
	return V(p.X, M.floor + 0.05, p.Z)
end
local function targetsOf(M: any, most: number): { Vector3 }
	local out = {}
	for i, t in M.I.targets do
		if i <= most then
			table.insert(out, t)
		end
	end
	if #out == 0 then
		table.insert(out, M.I.to)
	end
	return out
end

-- ── the builders ─────────────────────────────────────────────────────────────────────────
local B: { [string]: (any) -> () } = {}

-- the wind-up most thrown moves share: a few small pieces drawn in to the hands
local function gather(M: any, at: Vector3, n: number, t: number)
	if MoveBeats.gather(M, at, t + 0.04) then
		n = math.ceil(n * 0.6)
	end
	for i = 1, countOf(M, n) do
		local a = (i / n) * pi * 2
		fly(M, at + V(cos(a) * 2.2, 0.6 * sin(a * 2), sin(a) * 2.2) * M.s, at, { w = 0.3 * M.s, h = 0.5 * M.s, dur = t, i = i })
	end
end
local function land(M: any, at: Vector3, n: number, t0: number, o: any?)
	chips(M, at, n, 9 * M.s, t0)
	-- (its beats: client/MoveBeats)
	local oo = if o then table.clone(o) else {}
	oo.t0 = t0
	if oo.dir == nil then
		oo.dir = M.I.dir
	end
	M.landed = true
	if MoveBeats.hit(M, at, oo) then
		return
	end
	if t0 <= 0.02 then
		glints(M, at, 8, 0.5 * M.s)
		glow(M, at, 3, 12 * M.s, 0.4)
	else
		task.delay(t0, function()
			glints(M, at, 8, 0.5 * M.s)
			glow(M, at, 3, 12 * M.s, 0.4)
		end)
	end
end
local function travelTime(M: any, a: Vector3, b: Vector3): number
	return clamp((b - a).Magnitude / (M.def.speed or 130), 0.12, 0.6)
end

B.bolt = function(M)
	local a, b = M.hands, M.I.to + V(0, 1.2, 0)
	local T = travelTime(M, a, b)
	gather(M, a, 3, 0.14)
	local w = 0.55 * M.s
	fly(M, a, b, { w = w, h = w * min(M.S.squat, 3.2), t0 = 0.12, dur = T, i = 1 })
	-- (smaller ones trailing it, each a beat behind)
	for i = 1, countOf(M, 3) do
		fly(M, a, b, { w = w * (0.7 - i * 0.12), h = w * 1.4 * (0.8 - i * 0.12), t0 = 0.12 + i * 0.035, dur = T, side = (i % 2 * 2 - 1) * 0.5, i = i + 1 })
	end
	span(M, a, b, { width = 0.1 * M.s, t0 = 0.12, snap = T, hold = 0.02, fade = 0.25, tr = 0.45 })
	land(M, b, 7, 0.12 + T)
end
B.needle = function(M)
	local a, b = M.hands, M.I.to + V(0, 1.2, 0)
	span(M, a, b, { width = 0.16 * M.s, snap = 0.07, hold = 0.18, fade = 0.2 })
	span(M, a, b, { width = 0.5 * M.s, snap = 0.07, hold = 0.1, fade = 0.25, tr = 0.6, color = M.colours[1] })
	local w = 0.35 * M.s
	fly(M, a, b, { w = w, h = w * min(M.S.squat, 3), dur = 0.1, i = 2 })
	land(M, b, 4, 0.1)
end
B.beam = function(M)
	local a, b = M.hands, M.I.to + V(0, 1.4, 0)
	local wd = clamp((M.def.width or 3.5) * 0.3, 0.6, 2.4) * M.s
	local hold = 0.3 + M.tier * 0.04
	span(M, a, b, { width = wd * 0.22, snap = 0.09, hold = hold, fade = 0.3 })
	span(M, a, b, { width = wd, snap = 0.09, hold = hold, fade = 0.3, tr = 0.55, color = M.colours[1] })
	-- (pieces wound round it, running down its length)
	local n = countOf(M, 8 + M.tier)
	local along = b - a
	local dirn = along.Unit
	local right = dirn:Cross(UP)
	right = if right.Magnitude > 1e-3 then right.Unit else V(1, 0, 0)
	local up2 = right:Cross(dirn)
	for i = 1, n do
		local u = i / (n + 1)
		local ang = u * pi * 5
		local at = a + along * u + (right * cos(ang) + up2 * sin(ang)) * wd * 0.75
		stand(M, at, { w = 0.3 * M.s, h = 0.6 * M.s, t0 = 0.05 + u * 0.12, rise = 0.08, hold = hold, fade = 0.3, i = i, tilt = CFrame.Angles(ang, 0, 0), float = 0 })
	end
	glow(M, a, 3, 14 * M.s, 0.5)
	MoveBeats.shaft(M, a, b, wd, 0.02, hold)
	land(M, b, 6, 0.12)
end
B.volley = function(M)
	local a = M.hands
	local list = targetsOf(M, 6)
	for i, t in list do
		local b = t + V(0, 1.2, 0)
		local T = travelTime(M, a, b)
		local w = 0.4 * M.s
		fly(M, a, b, { w = w, h = w * min(M.S.squat, 3), t0 = 0.05 + (i - 1) * 0.045, dur = T, side = ((i % 2) * 2 - 1) * (1.5 + i * 0.4), arc = 0.6, i = i })
		fly(M, a, b, { w = w * 0.55, h = w * 1.1, t0 = 0.09 + (i - 1) * 0.045, dur = T, side = ((i % 2) * 2 - 1) * (1.5 + i * 0.4), arc = 0.6, i = i + 1 })
		if i <= 3 then
			land(M, b, 3, 0.05 + (i - 1) * 0.045 + T, { small = i > 1, dir = (b - a).Unit })
		end
	end
	glow(M, a, 2.5, 10 * M.s, 0.3)
end
B.threads = function(M)
	-- thin bright threads that snap from the hands to each target (Twin Thread: two, crossing)
	local a = M.hands
	local list = targetsOf(M, 8)
	local want = clamp(tonumber(M.def.count) or #list, 2, 8)
	for i = 1, want do
		local t = list[(i - 1) % #list + 1] + V(0, 1.2, 0)
		local sideways = M.I.right * ((i % 2) * 2 - 1) * (0.8 + i * 0.25) * M.s + UP * (0.5 + (i % 3) * 0.5)
		local from = a + sideways
		local t0 = (i - 1) * 0.05
		span(M, from, t, { width = 0.12 * M.s, t0 = t0, snap = 0.06, hold = 0.28, fade = 0.22 })
		span(M, from, t, { width = 0.34 * M.s, t0 = t0, snap = 0.06, hold = 0.12, fade = 0.2, tr = 0.65, color = M.colours[1] })
		-- (the knot each thread starts from)
		stand(M, from, { w = 0.35 * M.s, h = 0.35 * M.s * min(M.S.squat, 2), t0 = t0, rise = 0.06, hold = 0.3, fade = 0.2, i = i, float = 0 })
	end
	land(M, list[1] + V(0, 1.2, 0), 6, 0.1)
end
B.wave = function(M)
	local a, b = ground(M, M.I.at + M.I.dir * 2), ground(M, M.I.to)
	local w = (M.def.width or 4) * 0.9
	local T = clamp((b - a).Magnitude / 90, 0.2, 0.7)
	local n = countOf(M, 7)
	for i = 1, n do
		local u = if n == 1 then 0 else (i - 1) / (n - 1) * 2 - 1
		local off = M.I.right * u * w - M.I.dir * math.abs(u) * w * 0.45
		local pw = 0.7 * M.s
		local h = pw * min(M.S.squat, 3) * (1.2 - math.abs(u) * 0.5)
		local shape, size, turn, gem = shapeOf(M, pw, h)
		raw(M, shape, { Material = wear(M, size.X, size.Y, size.Z), Color = pick(M, i), Size = size, Gem = gem }, 0, T + 0.25, function(p, k)
			local t = min(1, k * (T + 0.25) / T)
			local g = min(1, k * 6)
			local f = max(0, (k * (T + 0.25) - T) / 0.25)
			local pos = a:Lerp(b, t) + off
			local y = size.Y * g * (1 - f)
			p.Size = V(size.X, max(0.05, y), size.Z)
			p.CFrame = CFrame.lookAt(pos + V(0, y * 0.5, 0), pos + V(0, y * 0.5, 0) + M.I.dir) * CFrame.Angles(rad(-18), 0, 0) * turn
			p.Transparency = clamp(M.S.tr + f, 0, 1)
		end)
	end
	-- (its crest, a cut of light laid along the ground it runs on, and where it breaks)
	for i = 0, 1 do
		local at = a:Lerp(b, 0.28 + i * 0.4) + UP * 0.9
		MoveBeats.arc(M, CFrame.fromMatrix(at - M.I.dir * w * 0.7, M.I.dir:Cross(UP), UP, -M.I.dir), w * 1.15, { t0 = T * (0.2 + i * 0.4), sweep = 0.1, mirror = i == 1 })
	end
	land(M, b + V(0, 1, 0), 5, T, { R = w * 0.8 })
end
B.fan = function(M)
	-- pieces sprouting through a sector in front, nearest first
	local c = ground(M, M.I.at)
	local reach = clamp(M.I.range, 6, 34)
	local half = math.acos(clamp(M.def.arc or 0.6, -0.2, 0.98))
	local rows = 3
	local n = countOf(M, 12 + M.tier)
	for i = 1, n do
		local row = (i - 1) % rows + 1
		local u = rnd() * 2 - 1
		local d0 = reach * (row / rows) * (0.7 + rnd() * 0.3)
		local dirn = CFrame.Angles(0, u * half, 0):VectorToWorldSpace(M.I.dir)
		local w = 0.55 * M.s * (0.7 + row * 0.2)
		stand(M, c + dirn * d0, { w = w, h = w * min(M.S.squat, 3.4), t0 = row * 0.07, hold = 0.35, i = i, yaw = math.atan2(-dirn.X, -dirn.Z) })
	end
	glow(M, c + M.I.dir * reach * 0.5 + UP * 2, 3, reach, 0.4)
	-- (three steps outward, each a bigger body than the last)
	for i = 1, 3 do
		MoveBeats.body(M, c + M.I.dir * reach * (0.18 + i * 0.22) + UP * (0.8 + i * 0.3), reach * (0.1 + i * 0.045), i * 0.06)
	end
	land(M, c + M.I.dir * reach * 0.62 + UP * 1.4, 5, 0.12, { R = reach * 0.16 })
end
B.crescent = function(M)
	-- a crescent of thin pieces swept across in front, one side to the other
	local c = M.I.at + V(0, 1.4, 0)
	local r = clamp(M.I.range * 0.6, 4, 16)
	local n = countOf(M, 9)
	for i = 1, n do
		local u = (i - 0.5) / n * 2 - 1
		local dirn = CFrame.Angles(0, u * 1.1, 0):VectorToWorldSpace(M.I.dir)
		local at = c + dirn * r + UP * u * 0.9
		local nxt = c + CFrame.Angles(0, (u + 0.2) * 1.1, 0):VectorToWorldSpace(M.I.dir) * r + UP * (u + 0.2) * 0.9
		span(M, at, nxt, { width = (0.5 - math.abs(u) * 0.3) * M.s, t0 = (i - 1) * 0.018, snap = 0.05, hold = 0.12, fade = 0.2, tr = M.S.tr, color = pick(M, i), material = wear(M, 0.3, 0.3, 2) })
	end
	-- (the cut itself: one great crescent; from a B-rank up a second crosses it)
	local tilt = CFrame.fromMatrix(c, M.I.dir:Cross(UP), UP, -M.I.dir)
	MoveBeats.arc(M, tilt * CFrame.Angles(0, 0, rad(40)), r * 1.05, { sweep = 0.1 })
	if M.tier >= 4 then
		MoveBeats.arc(M, tilt * CFrame.Angles(0, 0, rad(-46)), r * 1.12, { t0 = 0.09, sweep = 0.1, mirror = true })
	end
	land(M, c + M.I.dir * r, 5, 0.1)
end
B.strike = function(M)
	-- cuts crossing on the target, one for each blow
	local list = targetsOf(M, 2)
	local hits = clamp(tonumber(M.def.hits) or 2, 2, 6)
	for j, t in list do
		local c = t + V(0, 1.4, 0)
		for i = 1, hits do
			local a = (i / hits) * pi + j
			local off = (M.I.right * cos(a) + UP * sin(a)) * 2.6 * M.s
			span(M, c - off, c + off, { width = 0.2 * M.s, t0 = (i - 1) * 0.07, snap = 0.05, hold = 0.08, fade = 0.2, color = pick(M, i) })
		end
		land(M, c, 6, 0.05 + (hits - 1) * 0.07, { small = j > 1 })
		for i = 1, hits - 1 do
			MoveBeats.hit(M, c, { small = true, t0 = (i - 1) * 0.07, noFloor = true, dir = M.I.right * (if i % 2 == 0 then 1 else -1) })
		end
	end
	glow(M, list[1] + UP, 3, 10 * M.s, 0.3)
end
local function ringOf(M: any, c: Vector3, R: number, n: number, tall: number, t0: number, T: number)
	n = countOf(M, n)
	for i = 1, n do
		local a = (i / n) * pi * 2
		local dirn = V(cos(a), 0, sin(a))
		local w = 0.6 * M.s
		local h = w * min(M.S.squat, 3) * tall
		local shape, size, turn, gem = shapeOf(M, w, h)
		if not raw(M, shape, { Material = wear(M, size.X, size.Y, size.Z), Color = pick(M, i), Size = size, Gem = gem }, t0, T, function(p, u)
			local r = 1 + (R - 1) * (1 - (1 - u) ^ 2.2)
			local g = sin(min(1, u * 1.15) * pi) ^ 0.6
			local y = max(0.05, size.Y * g)
			local pos = c + dirn * r
			p.Size = V(size.X, if flatPiece(M) then size.Y else y, size.Z)
			p.CFrame = CFrame.lookAt(pos + V(0, if flatPiece(M) then 0.6 else y * 0.5, 0), pos + V(0, if flatPiece(M) then 0.6 else y * 0.5, 0) + dirn) * CFrame.Angles(rad(-M.S.lean), 0, 0) * turn
			p.Transparency = clamp(M.S.tr + (1 - M.S.tr) * max(0, (u - 0.7) / 0.3), 0, 1)
		end) then
			break
		end
	end
end
B.ring = function(M)
	local c = ground(M, if M.def.center == "aim" then M.I.to else M.I.at)
	local R = clamp(M.I.radius, 5, 30)
	ringOf(M, c, R, 14 + M.tier, 1, 0, 0.55 + R * 0.012)
	floorDisc(M, c, 1, R, 0, 0.6, 0.7)
	glow(M, c + UP * 2, 4, R, 0.5)
	land(M, c + UP * 1.6, 6, 0, { R = clamp(R * 0.3, 2, 6), dir = UP })
	-- (its body carried out with the ring)
	for i = 1, countOf(M, 5) do
		local a = i / 5 * pi * 2
		MoveBeats.body(M, c + V(cos(a), 0, sin(a)) * R * 0.62 + UP * 0.8, clamp(R * 0.12, 1, 2.6), 0.12)
	end
end
B.ripple = function(M)
	-- low and wide: a wave running out along the ground, a second one behind it
	local c = ground(M, M.I.at)
	local R = clamp(M.I.radius, 5, 30)
	ringOf(M, c, R, 12 + M.tier, 0.45, 0, 0.5 + R * 0.012)
	ringOf(M, c, R * 0.7, 8, 0.3, 0.12, 0.5)
	floorDisc(M, c, 1, R, 0, 0.55, 0.65)
	floorDisc(M, c, 1, R * 0.7, 0.12, 0.5, 0.75)
	land(M, c + UP * 0.9, 4, 0, { R = clamp(R * 0.22, 1.6, 4.5), dir = UP })
end
B.cataclysm = function(M)
	-- a district-size move: three rings one after another, pillars standing up across the area
	local c = ground(M, if M.def.center == "self" then M.I.at else M.I.to)
	local R = clamp(M.I.radius * 1.2, 18, 60)
	for k = 1, 3 do
		ringOf(M, c, R * (0.45 + k * 0.2), 9, 1.3 + k * 0.3, (k - 1) * 0.22, 0.8)
		floorDisc(M, c, 2, R * (0.45 + k * 0.2), (k - 1) * 0.22, 0.9, 0.72)
	end
	for i = 1, countOf(M, 10) do
		local a = rnd() * pi * 2
		local r = R * math.sqrt(rnd())
		local w = 1.5 * M.s
		stand(M, c + V(cos(a) * r, 0, sin(a) * r), { w = w, h = w * min(M.S.squat, 3.5) * 1.6, t0 = 0.25 + rnd() * 0.6, hold = 0.8, i = i })
	end
	core(M, c, 30 * M.s, 0.1, 1.2, 0.5)
	glow(M, c + UP * 6, 6, R, 1.2)
	land(M, c + UP * 2, 8, 0.05, { R = clamp(R * 0.22, 4, 9), dir = UP })
	for i = 1, countOf(M, 6) do
		local a = i / 6 * pi * 2
		MoveBeats.hit(M, c + V(cos(a), 0, sin(a)) * R * 0.6 + UP, { small = true, t0 = 0.2 + i * 0.07, noFloor = i > 2, dir = UP })
	end
end
B.field = function(M)
	-- a field: a rim of low pieces round the zone, and taller ones sprouting inside it in turns
	local c = ground(M, if M.def.center == "self" or M.def.center == nil then M.I.at else M.I.to)
	if M.def.center == "aim" or M.def.center == "front" or M.def.center == "target" then
		c = ground(M, M.I.to)
	end
	local R = clamp(M.I.radius, 5, 26)
	local secs = clamp(M.I.duration, 1.5, 5)
	local n = countOf(M, 12)
	for i = 1, n do
		local a = (i / n) * pi * 2
		local w = 0.5 * M.s
		stand(M, c + V(cos(a) * R, 0, sin(a) * R), { w = w, h = w * min(M.S.squat, 3) * 0.7, t0 = i * 0.025, hold = secs, fade = 0.5, i = i, yaw = -a })
	end
	for i = 1, countOf(M, 14 + M.tier) do
		local a = rnd() * pi * 2
		local r = R * math.sqrt(rnd()) * 0.9
		local w = 0.6 * M.s * (0.7 + rnd() * 0.6)
		stand(M, c + V(cos(a) * r, 0, sin(a) * r), { w = w, h = w * min(M.S.squat, 3.4), t0 = 0.15 + (i / 16) * secs * 0.7, hold = 0.9, i = i })
	end
	floorDisc(M, c, R * 0.3, R, 0, secs + 0.5, 0.82)
	glints(M, c + UP * 1.5, 10, 0.5 * M.s)
	glow(M, c + UP * 2, 2.5, R, secs)
end
B.rain = function(M)
	-- pieces falling out of the sky across the area, each cracking where it lands
	local c = ground(M, if M.def.center == "self" then M.I.at else M.I.to)
	local R = clamp(M.I.radius, 5, 26)
	local secs = clamp(M.I.duration, 1.2, 3.2)
	-- (what falls solid falls bigger and slower, stands where it struck, then breaks)
	local solid = M.gem ~= nil and M.style ~= "mana"
	local n = countOf(M, if solid then 9 + M.tier * 1.5 else 16 + M.tier * 2)
	for i = 1, n do
		local a = rnd() * pi * 2
		local r = R * math.sqrt(rnd())
		local at = c + V(cos(a) * r, 0, sin(a) * r)
		local t0 = (i / n) * secs
		local w = (if solid then 0.85 + (i % 3) * 0.25 else 0.45) * M.s
		local fall = if solid then 0.42 else 0.3
		fly(M, at + V(3, 26, -2), at, { w = w, h = w * min(M.S.squat, 3.5), t0 = t0, dur = fall, i = i })
		if solid then
			stand(M, at - UP * 0.4, { w = w * 1.05, h = w * min(M.S.squat, 3.2), t0 = t0 + fall - 0.02, rise = 0.05, hold = 0.45, fade = 0.3, i = i, lean = 14 })
			t0 += 0.12
		end
		if i % 3 == 0 then
			chips(M, at + UP * 0.4, 2, 6 * M.s, t0 + 0.3)
			MoveBeats.hit(M, at + UP * 0.8, { small = true, t0 = t0 + 0.3, noFloor = true, dir = UP })
		end
	end
	floorDisc(M, c, R * 0.5, R, 0, secs + 0.4, 0.84)
	glow(M, c + UP * 4, 2.5, R, secs)
end
B.wall = function(M)
	-- a row of tall pieces standing up across the way, the middle first, held, then down
	local c = ground(M, if M.I.def.center == "self" then M.I.at + M.I.dir * 6 else M.I.to)
	if (c - ground(M, M.I.at)).Magnitude < 3 then
		c = ground(M, M.I.at + M.I.dir * 6)
	end
	local half = clamp((M.def.width or 14) * 0.5, 5, 14)
	local secs = clamp(M.I.duration, 1.5, 6)
	local n = countOf(M, 11)
	local yaw = math.atan2(-M.I.dir.X, -M.I.dir.Z)
	for i = 1, n do
		local u = if n == 1 then 0 else (i - 1) / (n - 1) * 2 - 1
		local w = 1.5 * M.s
		local h = (5.5 - math.abs(u) * 1.6 + rnd() * 1.2) * M.s
		stand(M, c + M.I.right * u * half, { w = w, h = h, t0 = math.abs(u) * 0.22, rise = 0.25, hold = secs, fade = 0.5, i = i, yaw = yaw, lean = M.S.lean * 0.4 })
		if i % 3 == 2 then
			core(M, c + M.I.right * u * half, h * 0.8, math.abs(u) * 0.22 + 0.1, secs)
		end
	end
	chips(M, c + UP, 6, 8 * M.s, 0.1)
	for i = -1, 1 do
		MoveBeats.body(M, c + M.I.right * i * half * 0.6 + UP, 1.7 * M.s, 0.06 + math.abs(i) * 0.12)
	end
	chips(M, c + UP * 2, 6, 9 * M.s, 0.25 + secs + 0.3)
	glints(M, c + UP * 3, 8, 0.5 * M.s)
end
B.dome = function(M)
	-- ribs leaning in round a clear shell
	local c = ground(M, if M.def.center == "aim" then M.I.to else M.I.at)
	local R = clamp(M.I.radius, 5, 24)
	local secs = clamp(M.I.duration, 1.5, 5)
	local n = countOf(M, 12)
	for i = 1, n do
		local a = (i / n) * pi * 2
		local w = 0.55 * M.s
		stand(M, c + V(cos(a) * R, 0, sin(a) * R), { w = w, h = min(R * 0.7, w * min(M.S.squat, 4) * 1.6), t0 = i * 0.02, hold = secs, fade = 0.5, i = i, yaw = -a + pi / 2, tilt = CFrame.Angles(0, 0, rad(28)) })
	end
	-- (its shell only where there are no pictures: from inside, a ball of glass is fog)
	if MoveBeats.ready() then
		MoveBeats.shell(M, c, R, secs)
	else
	raw(M, BALL, { Material = M_.Glass, Color = M.colours[1], Size = V(1, 1, 1) }, 0, secs + 0.7, function(p, u)
		local g = min(1, u * 7)
		p.Size = V(1, 1, 1) * R * 2 * (0.3 + 0.7 * g)
		p.CFrame = CFrame.new(c)
		p.Transparency = clamp(0.86 + 0.14 * max(0, (u - 0.85) / 0.15), 0, 1)
	end)
	end
	floorDisc(M, c, R * 0.6, R, 0, secs + 0.5, 0.8)
	glow(M, c + UP * 3, 2, R, secs)
end
B.coat = function(M)
	-- pieces turning round the caster for as long as it lasts (Storm Coat: arcing bolts)
	local secs = clamp(M.I.duration, 1.5, 5)
	local r = clamp((M.def.shape == "orbit" and M.I.radius * 0.45) or 2.6, 2.2, 6) * (0.8 + M.s * 0.2)
	local me = M.I.caster
	circle(M, me, 6 + M.tier, r, 0.2, secs, { speed = 3, w = 0.45 * M.s, h = 0.45 * M.s * min(M.S.squat, 4) })
	circle(M, me, 4, r * 0.7, 1.8, secs, { speed = -2.2, w = 0.32 * M.s, h = 0.32 * M.s * min(M.S.squat, 3) })
	floorDisc(M, ground(M, M.I.at), 1, r * 1.3, 0, 0.6, 0.75)
	glow(M, M.I.at + UP, 2.5, 10, 0.6)
end
B.streaks = function(M)
	-- quickness: thin pieces streaming back from the heels and up the body
	local secs = clamp(M.I.duration, 1.2, 4)
	local me = M.I.caster
	circle(M, me, 5 + M.tier, 1.8, -2.2, secs, { speed = 7, w = 0.3 * M.s, h = 0.3 * M.s * min(M.S.squat, 3) })
	circle(M, me, 4, 1.4, -0.6, secs, { speed = -9, w = 0.22 * M.s, h = 0.5 * M.s })
	for i = 1, countOf(M, 5) do
		local back = ground(M, M.I.at) - M.I.dir * (1 + i * 1.1) + M.I.right * ((i % 2) * 2 - 1) * 0.8
		span(M, back + UP * (0.4 + i * 0.3), back + UP * (0.4 + i * 0.3) - M.I.dir * 3 * M.s, { width = 0.1 * M.s, t0 = i * 0.03, snap = 0.08, hold = 0.2, fade = 0.3 })
	end
end
B.spiral = function(M)
	-- mending and cleansing: pieces climbing in a spiral round everyone it reaches
	local secs = clamp(M.I.duration, 1.2, 3.5)
	local me = M.I.caster
	circle(M, function()
		return me() - V(0, 2.6, 0)
	end, 7 + M.tier, 2.2 * (0.8 + M.s * 0.2), 0, secs, { speed = 3.4, climb = 5.5, w = 0.4 * M.s, h = 0.4 * M.s * min(M.S.squat, 3) })
	floorDisc(M, ground(M, M.I.at), 0.6, clamp(M.I.radius, 3, 14), 0, 0.8, 0.72)
	core(M, ground(M, M.I.at), 5 * M.s, 0, 0.6, 0.12)
	glints(M, M.I.at + UP, 10, 0.45 * M.s)
end
B.cage = function(M)
	-- a prison: pieces grow up round each target and lean in to close over it, hold, then break
	local hold = clamp(tonumber(M.def.stun) or 1.4, 0.8, 3)
	for j, t in targetsOf(M, 3) do
		local c = ground(M, t)
		local r = 2.3 * M.s
		local n = countOf(M, 8)
		for i = 1, n do
			local a = (i / n) * pi * 2
			local w = 0.8 * M.s
			stand(M, c + V(cos(a) * r, 0, sin(a) * r), { w = w, h = (5 + rnd() * 1.5) * M.s, t0 = (j - 1) * 0.08 + i * 0.03, rise = 0.28, hold = hold, fade = 0.35, i = i, yaw = -a + pi / 2, tilt = CFrame.Angles(0, 0, rad(20)) })
		end
		-- (the cap that closes it, and the thin core inside)
		stand(M, c + V(0, 4.2 * M.s, 0), { w = 1.3 * M.s, h = 2.2 * M.s, t0 = (j - 1) * 0.08 + 0.3, rise = 0.15, hold = hold - 0.05, fade = 0.35, i = 2, lean = 4 })
		core(M, c, 5 * M.s, (j - 1) * 0.08 + 0.2, hold + 0.3)
		chips(M, c + UP * 2.5, 10, 11 * M.s, (j - 1) * 0.08 + 0.3 + hold + 0.25, 0.6)
		if j == 1 then
			land(M, c + UP * 2, 3, 0.26, { R = r * 1.1, dir = UP })
		end
		MoveBeats.body(M, c + UP * 2.4, r, (j - 1) * 0.08 + 0.3 + hold + 0.25)
		floorDisc(M, c, 0.5, r * 1.3, (j - 1) * 0.08, hold + 0.5, 0.75)
	end
	glints(M, M.I.to + UP * 2, 10, 0.5 * M.s)
	glow(M, M.I.to + UP * 2, 3, 12 * M.s, 0.6)
end
B.seal = function(M)
	-- a curse: thin pieces closing down over the target from above, a dark ring under it
	local secs = clamp(M.I.duration, 1.2, 4)
	for _, t in targetsOf(M, 3) do
		local c = ground(M, t)
		circle(M, function()
			return c
		end, 6, 2.4 * M.s, 5.5, min(secs, 2.5), { speed = -2.6, climb = -4.5, w = 0.3 * M.s, h = 0.3 * M.s * min(M.S.squat, 4) })
		floorDisc(M, c, 2.8 * M.s, 1.2 * M.s, 0, min(secs, 2.5), 0.6)
		core(M, c, 6 * M.s, 0, 0.5, 0.1)
	end
end
B.spikes = function(M)
	-- a line of pieces growing out of the ground from the caster to the end, each taller than the last
	local a = ground(M, M.I.at + M.I.dir * 3)
	local b = ground(M, M.I.to)
	if (b - a).Magnitude < 6 then
		b = a + M.I.dir * clamp(M.I.range, 10, 34)
	end
	local n = countOf(M, 12 + M.tier)
	for i = 1, n do
		local u = i / n
		local w = (0.6 + u * 0.7) * M.s
		local at = a:Lerp(b, u) + M.I.right * (rnd() * 2 - 1) * 1.3
		stand(M, at, { w = w, h = w * min(M.S.squat, 3.6) * (0.8 + u * 0.6), t0 = u * 0.4, rise = 0.14, hold = 0.7, i = i })
		if i % 4 == 0 then
			core(M, at, w * 2.6, u * 0.4 + 0.05, 0.8)
			chips(M, at + UP, 2, 7 * M.s, u * 0.4 + 0.14 + 0.7 + 0.2)
			MoveBeats.body(M, at + UP * 0.6, w * 1.5, u * 0.4)
		end
	end
	land(M, b + UP * 1.4, 4, 0.4, { dir = UP })
	glints(M, a:Lerp(b, 0.6) + UP * 2, 10, 0.5 * M.s)
	glow(M, a:Lerp(b, 0.5) + UP * 2, 3, 16, 0.7)
end
B.eruption = function(M)
	-- a cluster bursting up at once: one great piece, a crown of smaller ones, then it breaks
	local c = ground(M, M.I.to)
	local R = clamp(M.I.radius * 0.5, 3, 12)
	stand(M, c, { w = 2 * M.s, h = 8 * M.s, rise = 0.16, hold = 0.6, i = 1, lean = 5 })
	core(M, c, 8 * M.s, 0.05, 0.8, 0.2)
	local n = countOf(M, 9 + M.tier)
	for i = 1, n do
		local a = (i / n) * pi * 2
		local r = R * (0.4 + rnd() * 0.6)
		local w = (0.8 + rnd() * 0.6) * M.s
		stand(M, c + V(cos(a) * r, 0, sin(a) * r), { w = w, h = w * min(M.S.squat, 3.4) * 1.3, t0 = 0.04 + r / R * 0.14, rise = 0.14, hold = 0.55, i = i, yaw = -a + pi / 2, tilt = CFrame.Angles(0, 0, rad(-24)) })
	end
	chips(M, c + UP * 3, 12, 13 * M.s, 0.9, 0.7)
	land(M, c + UP * 1.8, 4, 0.02, { R = clamp(R * 0.6, 2.2, 6), dir = UP })
	floorDisc(M, c, 1, R * 1.6, 0, 0.7, 0.7)
	glow(M, c + UP * 3, 5, R * 3, 0.8)
end
local function column(M: any, c: Vector3, h: number, wd: number, t0: number, life: number, fromSky: boolean)
	raw(M, BLOCK, { Material = if M.S.mat == M_.Neon then M_.SmoothPlastic else M.S.mat, Color = M.colours[1], Size = V(wd, h, wd) }, t0, life, function(p, u)
		local g = min(1, u * 6)
		local f = max(0, (u - 0.6) / 0.4)
		local y = max(0.1, h * g)
		p.Size = V(wd * (1 - f * 0.7), y, wd * (1 - f * 0.7))
		p.CFrame = CFrame.new(c + V(0, if fromSky then h - y * 0.5 else y * 0.5, 0)) * CFrame.Angles(0, pi / 4 + u * 2, 0)
		p.Transparency = clamp(0.6 + 0.4 * f, 0, 1)
	end)
	raw(M, BLOCK, { Material = M_.Neon, Color = M.pal.glow:Lerp(M.pal.core, 0.3), Size = V(0.3, h, 0.3) }, t0, life, function(p, u)
		local g = min(1, u * 6)
		local f = max(0, (u - 0.6) / 0.4)
		local y = max(0.1, h * g)
		local t = clamp(wd * 0.16 * (1 - f), 0.06, 0.9)
		p.Size = V(t, y, t)
		p.CFrame = CFrame.new(c + V(0, if fromSky then h - y * 0.5 else y * 0.5, 0))
		p.Transparency = clamp(0.2 + 0.8 * f, 0, 1)
	end)
end
B.pillar = function(M)
	local c = ground(M, M.I.to)
	local R = clamp(M.I.radius * 0.35, 1.5, 6) * M.s
	column(M, c, 22 * M.s, R, 0.05, 1, false)
	ringOf(M, c, R * 2.2, 8, 1.2, 0.05, 0.6)
	for i = 1, countOf(M, 6) do
		local a = (i / 6) * pi * 2
		stand(M, c + V(cos(a) * R, 0, sin(a) * R), { w = 0.6 * M.s, h = 0.6 * M.s * min(M.S.squat, 3.4) * 1.5, t0 = 0.05 + i * 0.02, hold = 0.7, i = i })
	end
	floorDisc(M, c, 1, R * 2.4, 0, 0.9, 0.7)
	land(M, c + UP * 1.6, 4, 0.05, { R = R * 1.2, dir = UP })
	for i = 1, countOf(M, 3) do
		MoveBeats.body(M, c + UP * i * 4.5 * M.s, R * 0.75, 0.05 + i * 0.05)
	end
	glow(M, c + UP * 4, 5, 26, 0.9)
end
B.smite = function(M)
	-- down from the sky onto each target
	for j, t in targetsOf(M, 3) do
		local c = ground(M, t)
		local t0 = (j - 1) * 0.08
		column(M, c, 34 * M.s, 1.4 * M.s, t0, 0.6, true)
		ringOf(M, c, 5 * M.s, 7, 0.8, t0 + 0.1, 0.45)
		land(M, c + UP * 1.2, 5, t0 + 0.09, { small = j > 1, dir = V(0, -1, 0), R = 2.6 * M.s })
	end
	glow(M, M.I.to + UP * 3, 5, 24, 0.5)
end
B.meteor = function(M)
	-- a great piece falling in from far up and to one side, a tail behind it, a crown where it lands
	local c = ground(M, M.I.to)
	local T = clamp(tonumber(M.def.delay) or 0.7, 0.4, 1.4)
	local from = c + V(-18, 46, 12)
	local w = 2.4 * M.s
	fly(M, from, c, { w = w, h = w * min(max(M.S.squat, 1.2), 2.2), dur = T, i = 1 })
	for i = 1, countOf(M, 6) do
		fly(M, from + V(rnd() * 4 - 2, 2 + i, rnd() * 4 - 2), c, { w = w * (0.55 - i * 0.05), h = w * 0.8, t0 = i * 0.035, dur = T, side = (i % 2 * 2 - 1) * 1.2, i = i + 1 })
	end
	span(M, from, c, { width = 0.25 * M.s, snap = T, hold = 0.02, fade = 0.4, tr = 0.5 })
	local R = clamp(M.I.radius, 6, 26)
	ringOf(M, c, R, 12, 1.4, T, 0.7)
	for i = 1, countOf(M, 6) do
		local a = (i / 6) * pi * 2
		stand(M, c + V(cos(a) * R * 0.35, 0, sin(a) * R * 0.35), { w = 1.1 * M.s, h = 3.6 * M.s, t0 = T + 0.03, rise = 0.12, hold = 0.6, i = i, yaw = -a + pi / 2, tilt = CFrame.Angles(0, 0, rad(-30)) })
	end
	land(M, c + UP * 1.8, 12, T, { R = clamp(R * 0.42, 3, 8), dir = V(0.35, -0.9, -0.2) })
	for i = 1, countOf(M, 5) do
		local a = i / 5 * pi * 2 + 0.4
		MoveBeats.body(M, c + V(cos(a), 0, sin(a)) * R * 0.5 + UP, clamp(R * 0.17, 1.4, 3.4), T + 0.09)
	end
	floorDisc(M, c, 1, R, T, 0.9, 0.66)
	task.delay(T, function()
		glow(M, c + UP * 3, 6, R * 2, 0.8)
	end)
end
B.summon = function(M)
	-- a circle of pieces standing up where it's called, two lights rising from it
	local list = targetsOf(M, 3)
	for j, t in list do
		local c = ground(M, if j == 1 and #M.I.targets == 0 then M.I.at + M.I.dir * 6 else t)
		local n = countOf(M, 7)
		for i = 1, n do
			local a = (i / n) * pi * 2
			stand(M, c + V(cos(a) * 3 * M.s, 0, sin(a) * 3 * M.s), { w = 0.55 * M.s, h = 0.55 * M.s * min(M.S.squat, 3.2) * 1.2, t0 = i * 0.04, hold = 0.9, i = i, yaw = -a + pi / 2, tilt = CFrame.Angles(0, 0, rad(-12)) })
		end
		column(M, c, 12 * M.s, 1.6 * M.s, 0.1, 1.1, false)
		floorDisc(M, c, 0.5, 3.6 * M.s, 0, 1.2, 0.7)
		circle(M, function()
			return c
		end, 4, 2 * M.s, 0.5, 1.2, { speed = 5, climb = 5, w = 0.3 * M.s, h = 0.5 * M.s })
	end
	glints(M, M.I.at + M.I.dir * 6 + UP * 2, 10, 0.5 * M.s)
	glow(M, M.I.at + M.I.dir * 6 + UP * 2, 3, 16, 1)
end
B.dash = function(M)
	-- the line of the dash: thin pieces left standing along it, a cut across the end
	local a, b = M.I.at + V(0, -1, 0), M.I.to + V(0, -1, 0)
	if (b - a).Magnitude < 4 then
		b = a + M.I.dir * clamp(M.I.range, 8, 26)
	end
	local n = countOf(M, 9 + M.tier)
	for i = 1, n do
		local u = i / n
		local at = a:Lerp(b, u)
		local w = 0.45 * M.s
		stand(M, V(at.X, M.floor + 0.05, at.Z) + M.I.right * ((i % 2) * 2 - 1) * 0.9, { w = w, h = w * min(M.S.squat, 3.4) * (0.8 + u * 0.5), t0 = u * 0.14, rise = 0.06, hold = 0.18, fade = 0.3, i = i, yaw = math.atan2(-M.I.dir.X, -M.I.dir.Z), tilt = CFrame.Angles(rad(-35), 0, 0) })
	end
	span(M, a + UP * 1.6, b + UP * 1.6, { width = 0.14 * M.s, snap = 0.12, hold = 0.1, fade = 0.3 })
	span(M, a + UP * 1.6, b + UP * 1.6, { width = 0.7 * M.s, snap = 0.12, hold = 0.04, fade = 0.3, tr = 0.7, color = M.colours[1] })
	local e = b + UP * 1.6
	span(M, e - M.I.right * 3 * M.s + UP, e + M.I.right * 3 * M.s - UP, { width = 0.2 * M.s, t0 = 0.12, snap = 0.05, hold = 0.1, fade = 0.2 })
	-- (the cut across the end of it, and streaks of the ground it crossed)
	local cutAt = CFrame.fromMatrix(e - M.I.dir * 1.5, M.I.dir:Cross(UP), UP, -M.I.dir) * CFrame.Angles(0, 0, rad(24))
	MoveBeats.arc(M, cutAt, 4.2 * M.s, { t0 = 0.11, sweep = 0.07 })
	land(M, e, 6, 0.13)
end
B.leap = function(M)
	-- up and over: pieces along the arc, a crown where the Hunter comes down
	local a, b = M.I.at, M.I.to
	local dist = (b - a).Magnitude
	local n = countOf(M, 7)
	for i = 1, n do
		local u = i / (n + 1)
		local at = a:Lerp(b, u) + UP * (sin(u * pi) * max(5, dist * 0.35))
		stand(M, at, { w = 0.4 * M.s, h = 0.4 * M.s * min(M.S.squat, 3), t0 = u * 0.28, rise = 0.06, hold = 0.2, fade = 0.3, i = i, float = 0 })
	end
	local c = ground(M, b)
	local R = clamp(M.I.radius, 4, 14)
	ringOf(M, c, R, 10 + M.tier, 1, 0.3, 0.5)
	for i = 1, countOf(M, 5) do
		local ang = (i / 5) * pi * 2
		stand(M, c + V(cos(ang) * R * 0.4, 0, sin(ang) * R * 0.4), { w = 0.8 * M.s, h = 2.6 * M.s, t0 = 0.32, rise = 0.1, hold = 0.4, i = i, yaw = -ang + pi / 2, tilt = CFrame.Angles(0, 0, rad(-28)) })
	end
	floorDisc(M, c, 1, R, 0.3, 0.6, 0.7)
	land(M, c + UP * 1.2, 6, 0.31, { R = clamp(R * 0.4, 2, 5), dir = V(0, -1, 0) })
end
B.blink = function(M)
	-- gone here: pieces fold in and drop. There: they burst out and stand a moment
	local a, b = ground(M, M.I.at), ground(M, M.I.to)
	for i = 1, countOf(M, 6) do
		local ang = (i / 6) * pi * 2
		local off = V(cos(ang) * 1.6, 0, sin(ang) * 1.6)
		stand(M, a + off, { w = 0.45 * M.s, h = 4 * M.s, rise = 0.07, hold = 0.08, fade = 0.3, i = i, yaw = -ang + pi / 2, tilt = CFrame.Angles(0, 0, rad(14)) })
		stand(M, b + off * 1.2, { w = 0.5 * M.s, h = 4.4 * M.s, t0 = 0.12, rise = 0.08, hold = 0.25, fade = 0.3, i = i + 1, yaw = -ang + pi / 2, tilt = CFrame.Angles(0, 0, rad(-14)) })
	end
	span(M, a + UP * 2.5, b + UP * 2.5, { width = 0.1 * M.s, snap = 0.1, hold = 0.03, fade = 0.3, tr = 0.4 })
	floorDisc(M, a, 2, 0.4, 0, 0.35, 0.6)
	floorDisc(M, b, 0.4, clamp(M.I.radius, 3, 8), 0.12, 0.5, 0.68)
	MoveBeats.gather(M, a + UP * 2.4, 0.12)
	land(M, b + UP * 2, 6, 0.13)
	glow(M, b + UP * 2, 3, 12, 0.4)
end
B.implode = function(M)
	-- everything drawn in to one point, then it gives
	local c = M.I.to + V(0, 1.5, 0)
	local R = clamp(M.I.radius, 6, 24)
	local n = countOf(M, 14 + M.tier)
	for i = 1, n do
		local a = (i / n) * pi * 2
		local from = c + V(cos(a) * R, (i % 3) * 1.5, sin(a) * R)
		local w = 0.5 * M.s
		fly(M, from, c, { w = w, h = w * min(M.S.squat, 3), t0 = (i % 4) * 0.04, dur = 0.42, side = R * 0.35, i = i })
	end
	floorDisc(M, ground(M, c), R, 1, 0, 0.5, 0.7)
	raw(M, BALL, { Material = if M.S.dark then M_.SmoothPlastic else M_.Glass, Color = if M.S.dark then M.pal.dark else M.colours[1], Size = V(1, 1, 1) }, 0.1, 0.75, function(p, u)
		local s = if u < 0.6 then 1 + u * 4 * M.s else (1 + 2.4 * M.s) * max(0.05, 1 - (u - 0.6) / 0.4)
		p.Size = V(s, s, s)
		p.CFrame = CFrame.new(c)
		p.Transparency = if M.S.dark then 0.1 else 0.45
	end)
	MoveBeats.gather(M, c, 0.5)
	land(M, c, 10, 0.6, { R = clamp(R * 0.3, 2.4, 6) })
	task.delay(0.6, function()
		glow(M, c, 5, R * 1.5, 0.5)
	end)
end
B.chain = function(M)
	-- a thread from the hands to the first target, then on from each to the next
	local list = targetsOf(M, 6)
	local prev = M.hands
	for i, t in list do
		local c = t + V(0, 1.4, 0)
		local t0 = (i - 1) * 0.07
		span(M, prev, c, { width = 0.13 * M.s, t0 = t0, snap = 0.05, hold = 0.22, fade = 0.2 })
		span(M, prev, c, { width = 0.4 * M.s, t0 = t0, snap = 0.05, hold = 0.08, fade = 0.2, tr = 0.65, color = M.colours[1] })
		-- (a kink in it half way, so it never reads as a beam)
		local mid = prev:Lerp(c, 0.5) + V(rnd() - 0.5, rnd() * 1.2, rnd() - 0.5) * 2
		stand(M, mid, { w = 0.3 * M.s, h = 0.3 * M.s * min(M.S.squat, 3), t0 = t0, rise = 0.05, hold = 0.2, fade = 0.2, i = i, float = 0 })
		land(M, c, 3, t0 + 0.04, { small = i > 1, noFloor = i > 1, dir = (c - prev).Unit })
		prev = c
	end
	glow(M, list[1] + UP, 3, 12, 0.4)
end

-- ── drawing one ──
-- opts: { root, quality?, share? (0..1: a hand-made effect is already drawn, so less of this) }
function MoveForms.play(d: any, I: any, opts: any?): number
	local ab = I.def
	local shape = ab.shape or d.shape
	local name = BUILDER[shape] or "ring"
	local q = clamp(math.floor(tonumber((opts and opts.quality) or MoveForms.QUALITY) or 2), 0, 2)
	-- (never more than the device's own tier allows: a phone draws the low set whatever is asked)
	local okT, tierName = pcall(CombatFx.tier)
	tierName = if okT and MoveForms.RESERVE[tierName] then tierName else "base"
	q = min(q, if tierName == "low" then 0 elseif tierName == "base" then 1 else 2)
	local el = tostring(d.element or ab.element or "mana")
	local styleName = MoveForms.styleOf(if ab.id then ab else { id = d.ability, element = el }, el)
	local pal = I.pal or paletteOf(el, d.awakened == true)
	local share = clamp((opts and opts.share) or 1, 0.3, 1)
	local ult = (d.slot or ab.slot) == "G"
	local M = {
		I = I, def = ab, d = d, S = STYLE[styleName], style = styleName, pal = pal, colours = coloursOf(styleName, pal),
		s = MoveForms.scaleOf(ab, d), tier = I.tier or 1, floor = I.floor, root = opts and opts.root,
		q = ({ [0] = 0.4, [1] = 0.7, [2] = 1 })[q] * share,
		cap = math.floor(MoveForms.CAP[q] * (if ult then 1.5 else 1) * share),
		n = 0, lights = 0, reserve = MoveForms.RESERVE[tierName],
		hands = I.caster() + V(0, 1.2, 0) + I.dir * 1.2,
	}
	local Gems = GEM[styleName]
	if Gems and CombatFx.gems and CombatFx.gems() then
		M.gem = Gems
		M.S = table.clone(M.S)
		M.S.mat, M.S.tr, M.S.refl = if styleName == "earth" then M.S.mat else M_.SmoothPlastic, Gems.tr, Gems.refl
	end
	local ok, err = pcall(B[name], M)
	if not ok then
		warn("[MoveForms] " .. tostring(d.ability) .. " (" .. name .. "): " .. tostring(err))
	end
	MoveForms.stats.moves += 1
	MoveForms.stats.pieces += M.n
	MoveForms.stats.last = M.n
	return M.n
end

return MoveForms
