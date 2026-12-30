--[[
	OLD BONES, AS SHAPES (BitLeveling, ORIGINAL): what a Gravecaller pulls out of the ground
	(client/PlayFxGrave, client/ReignLooks/Grave, client/Raised). Round lengths of bone that taper to a point:
	no block, no glow but a lantern's.

		local B = BoneKit.new(part, low)         part(props, life) -> BasePart (client/SkillFx's K.part)
		B.rib(life, high, side?) -> { parts, set(foot: CFrame, k) }     bends over to its -Z; k: 0 under the
		                                                               ground, 1 all the way out
		B.hand(life, high) -> { parts, set(wrist: CFrame, curl, spread?) }   a hand and its forearm: palm to -Z;
		                                                               curl 0 open, 1 a fist
		B.lantern(life, size) -> { parts, set(cf, lit) }
		B.lay(p, a, b, w)                        one length of it from a to b
		BoneKit.BONE, BoneKit.OLD, BoneKit.JADE
]]
local BoneKit = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos, max, clamp = math.pi, math.sin, math.cos, math.max, math.clamp
local UP = V(0, 1, 0)
BoneKit.BONE = Color3.fromRGB(230, 218, 188) -- art: bone that has lain in the earth
BoneKit.OLD = Color3.fromRGB(158, 144, 114) -- art: and its shaded side
BoneKit.IRON = Color3.fromRGB(48, 58, 58) -- art: a grave lantern's cage
BoneKit.JADE = Color3.fromRGB(62, 222, 176) -- art: its light (Hunter/Graves.COLOR)

function BoneKit.new(part: (any, number) -> BasePart, low: boolean?): any
	local B: any = {}
	local FAR = F(0, -400, 0)
	function B.piece(life: number, color: Color3?, mat: any?, ball: boolean?): BasePart
		return part({
			Name = "Bone", Shape = if ball then Enum.PartType.Ball else Enum.PartType.Cylinder, Size = V(0.2, 0.2, 0.2), CFrame = FAR,
			Color = color or BoneKit.BONE, Material = mat or Enum.Material.Limestone, CastShadow = false,
		}, life)
	end
	function B.lay(p: BasePart, a: Vector3, b: Vector3, w: number)
		local d = b - a
		local l = d.Magnitude
		p.Size = V(max(0.05, l), max(0.05, w), max(0.05, w))
		if l > 1e-3 then
			p.CFrame = CFrame.lookAt((a + b) / 2, b, if math.abs(d.Y) > l * 0.98 then V(1, 0, 0) else UP) * A(0, pi / 2, 0)
		end
	end
	-- the line of a rib: { how high, how far over }, from its foot to its point, one high
	local LINE = if low then { { 0, 0 }, { 0.48, -0.09 }, { 0.86, 0.12 }, { 1, 0.5 } } else { { 0, 0 }, { 0.36, -0.08 }, { 0.68, -0.05 }, { 0.9, 0.17 }, { 1, 0.5 } }
	local WIDE = if low then { 0.155, 0.12, 0.06 } else { 0.16, 0.135, 0.1, 0.055 }
	-- (one as tall as a house is made of more lengths, or it shows how it is put together)
	local TALL, THIN = {}, {}
	for i = 0, 9 do
		local u = i / 9
		-- (up, leaning out a little, then over: a curve through the same places as LINE)
		TALL[i + 1] = { sin(u * pi * 0.5) * 0.96 + 0.04 * u, -0.34 * u * (1 - u) + 0.5 * u ^ 3 }
		THIN[i + 1] = 0.15 * (1 - u ^ 1.7) + 0.022
	end
	function B.rib(life: number, high: number, wide: number?): any
		local s: any = { parts = {} }
		local tall = high > 16 and not low
		local LINE, WIDE = if tall then TALL else LINE, if tall then THIN else WIDE
		for i = 1, #LINE - 1 do
			table.insert(s.parts, B.piece(life, if tall then BoneKit.OLD:Lerp(BoneKit.BONE, clamp(0.35 + i * 0.14, 0, 1)) elseif i == 1 then BoneKit.OLD:Lerp(BoneKit.BONE, 0.45) else BoneKit.BONE))
		end
		local w = high * (wide or 1)
		function s.set(foot: CFrame, k: number)
			local down = (1 - k) * high * 1.05
			local was = nil
			for i, x in LINE do
				local at = foot * V(0, x[1] * high - down, -x[2] * high)
				if was then
					-- (each a little into the next, so no gap shows where it bends)
					B.lay(s.parts[i - 1], was, at + (at - was).Unit * w * 0.03, w * WIDE[i - 1])
				end
				was = at
			end
		end
		s.tip = function(foot: CFrame, k: number): Vector3
			return foot * V(0, high * (1 - (1 - k) * 1.05), -0.5 * high)
		end
		return s
	end

	-- a hand of bone: { across, how long }, the thumb by itself
	local FINGER = { { -0.27, 0.36 }, { -0.09, 0.42 }, { 0.09, 0.4 }, { 0.27, 0.32 } }
	function B.hand(life: number, high: number): any
		local s: any = { parts = {} }
		local n = if low then 2 else 3 -- (lengths of one finger)
		local function add(color: Color3?): BasePart
			local p = B.piece(life, color)
			table.insert(s.parts, p)
			return p
		end
		local arm = { add(BoneKit.OLD), add(BoneKit.OLD:Lerp(BoneKit.BONE, 0.3)) }
		local palm, finger, knuckle = {}, {}, {}
		for i = 1, 4 do
			palm[i] = add()
			finger[i] = {}
			for j = 1, n do
				finger[i][j] = add()
			end
			if not low then
				knuckle[i] = B.piece(life, BoneKit.OLD:Lerp(BoneKit.BONE, 0.6), nil, true)
				knuckle[i].Size = V(1, 1, 1) * high * 0.085
				table.insert(s.parts, knuckle[i])
			end
		end
		local thumb = { add(), add() }
		function s.set(wrist: CFrame, curl: number, spread: number?)
			local h = high
			local sp = spread or 1
			for i, x in { -0.075, 0.075 } do
				B.lay(arm[i], wrist * V(x * h * 1.2, -h * 0.75, 0), wrist * V(x * h, h * 0.04, 0), h * 0.1)
			end
			for i, f in FINGER do
				local base = wrist * F(f[1] * 0.42 * h, h * 0.02, 0)
				local top = V(f[1] * (0.8 + 0.25 * sp) * h, h * 0.4, -h * 0.02)
				local at = wrist * top
				B.lay(palm[i], base.Position, at, h * 0.082)
				if knuckle[i] then
					knuckle[i].CFrame = F(at)
				end
				-- (each length turns further in than the one before it)
				local lean = 0.1 + curl * 1.15
				local dir = 0.12
				for j = 1, n do
					dir += if j == 1 then lean * 0.75 else lean
					local len = f[2] * h * (if n == 2 then 0.55 else ({ 0.46, 0.34, 0.24 })[j])
					local way = wrist:VectorToWorldSpace(V(sin(f[1] * 0.9 * sp * (1 - curl)) * cos(dir), cos(dir), -sin(dir)))
					local to = at + way.Unit * len
					B.lay(finger[i][j], at, to + way.Unit * h * 0.01, h * (0.072 - 0.014 * j))
					at = to
				end
			end
			local at = wrist * V(-0.16 * h, h * 0.1, -0.03 * h)
			local out = wrist:VectorToWorldSpace(V(-0.85 + 0.75 * curl, 0.62 - 0.2 * curl, -0.25 - 0.5 * curl)).Unit
			B.lay(thumb[1], at, at + out * h * 0.24, h * 0.08)
			local out2 = wrist:VectorToWorldSpace(V(-0.5 + 1.2 * curl, 0.8 - 0.5 * curl, -0.3 - 0.5 * curl)).Unit
			B.lay(thumb[2], at + out * h * 0.235, at + out * h * 0.235 + out2 * h * 0.19, h * 0.06)
		end
		return s
	end

	-- a small lantern on a hook: a round light in a cage of three thin bars
	function B.lantern(life: number, size: number): any
		local s: any = { parts = {} }
		local light = B.piece(life, BoneKit.JADE, Enum.Material.Neon, true)
		local cap = B.piece(life, BoneKit.IRON, Enum.Material.Metal)
		local foot = B.piece(life, BoneKit.IRON, Enum.Material.Metal)
		s.parts = { light, cap, foot }
		local bars = {}
		for i = 1, if low then 0 else 3 do
			bars[i] = B.piece(life, BoneKit.IRON, Enum.Material.Metal)
			table.insert(s.parts, bars[i])
		end
		s.light = light
		function s.set(cf: CFrame, lit: number?)
			local z = size
			light.Size = V(1, 1, 1) * z * 0.5 * clamp(lit or 1, 0.1, 1.2)
			light.CFrame = cf
			B.lay(cap, cf * V(0, z * 0.42, 0), cf * V(0, z * 0.6, 0), z * 0.62)
			B.lay(foot, cf * V(0, -z * 0.52, 0), cf * V(0, -z * 0.4, 0), z * 0.62)
			for i, p in bars do
				local a = i / 3 * 2 * pi
				B.lay(p, cf * V(cos(a) * z * 0.29, -z * 0.42, sin(a) * z * 0.29), cf * V(cos(a) * z * 0.29, z * 0.44, sin(a) * z * 0.29), z * 0.07)
			end
		end
		return s
	end
	return B
end
return BoneKit
