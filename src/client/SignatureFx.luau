--[[
	EACH WEAPON'S OWN ATTACK, DRAWN (BitLeveling, client): what a family's heavy attack looks like
	beyond its swing. The poses are client/WeaponMoves.SIGNATURES, the times Hunter/WeaponFeel's, the
	shapes and numbers the Raid Kit's table (sizes in studs, times in seconds):

	  crossSlash    both arcs crossing, seven flecks where they meet, the X left hanging
	  needleThrust  one line, 0.06 wide, from the gem out through the point, gone in 0.12
	  bloomRings    three rings 0.06 apart, 0.6 to 2.6 across in 0.32, eight petals
	  pageSweep     a gold halo rising 0.8 over the pages, twelve motes
	  starBolt      a four-point star loosed from the ring, a tail 0.14 long in time, six sparks
	  orbThrow      the held orb gone, its copy out with two hoops turning round it, and back
	  floorSlam     the furnace flaring, sixteen sparks off the floor, a ring four across
	  risingCut     a tall crescent and its red echo
	  shieldBash    ripples off the shield's face, 1 to 4 across in 0.22
	  groundStrike  eighteen gold sparks, two ground rings 0.08 apart, all gone by 0.45
	  jabPair       a hex plate at the knuckle, 0.4 to 1.6 in 0.14
	  redlineShot   the string's line, then the shaft's, rings where it breaks the air
	  (and driveThrust, reapSweep, lashCrack, fanThrow, gustFan for the families the kit leaves out)

	It starts from the models' own marks when they have them (attachments EdgeBase, EdgeTip, Tip,
	Gem, Star, Core, StrikeFace, ShieldFace, HammerCore, KnuckleL, KnuckleR, RingPivot) and from the
	weapon's end when they don't.

		SignatureFx.strike(model, s, info, force) -> Vector3 | true     (client/WeaponFx: true draws
		                                 the weapon's own arc as well; a direction: the hit's line)
		SignatureFx.contact(model, info)              the frame it lands (client/HitFeel)
		SignatureFx.shot(model, from, to, d) -> boolean      what flies (fx "rangedShot"); true: drawn
]]
local SignatureFx = {}

local mods: { [string]: any } = {}
local function mod(name: string): any
	if mods[name] == nil then
		local ok, m = pcall(function()
			return require((script.Parent :: any):FindFirstChild(name) :: any)
		end)
		mods[name] = if ok and m then m else false
	end
	return mods[name] or nil
end
local V = Vector3.new
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local rgb = Color3.fromRGB
-- the kit's own colours, for a weapon with no element
local OWN = {
	crossSlash = rgb(64, 235, 255), needleThrust = rgb(176, 96, 255), bloomRings = rgb(118, 255, 178), pageSweep = rgb(255, 214, 110), starBolt = rgb(186, 120, 255),
	orbThrow = rgb(160, 84, 255), floorSlam = rgb(255, 150, 40), risingCut = rgb(255, 58, 74), shieldBash = rgb(86, 164, 255), groundStrike = rgb(255, 206, 96),
	jabPair = rgb(84, 170, 255), redlineShot = rgb(255, 66, 60), driveThrust = rgb(170, 220, 255), reapSweep = rgb(200, 226, 255), lashCrack = rgb(255, 170, 110), fanThrow = rgb(200, 230, 255), gustFan = rgb(150, 255, 214),
}
SignatureFx.OWN = OWN

-- the weapon's marks, by name (the left hand's under "L" .. name)
local function marks(model: any): { [string]: Vector3 }
	local out = {}
	pcall(function()
		for _, d in model:GetDescendants() do
			if d:IsA("Attachment") then
				local p = d.Parent
				if p and p:IsA("BasePart") then
					local at = (p.CFrame * d.CFrame).Position
					if out[d.Name] == nil then
						out[d.Name] = at
					else
						out["L" .. d.Name] = at
					end
				end
			end
		end
	end)
	return out
end
SignatureFx.marks = marks
local function first(m: any, names: { string }): Vector3?
	for _, n in names do
		if m[n] then
			return m[n]
		end
	end
	return nil
end
local function colorOf(model: any, id: string, pal: any?): Color3
	-- (the kit's own weapons keep their own colour; any other is its element's, a plain one steel)
	local PA = mod("PlayerAnim")
	local F = PA and PA.feel and PA.feel()
	if F and F.isKit and not F.isKit(model:GetAttribute("WeaponBase")) and pal and pal.color then
		local el = model:GetAttribute("WeaponElement")
		local H = (el == nil or el == "none" or el == "physical") and mod("HitFeel")
		return if H and H.breaks then (H.breaks(model)) else pal.color
	end
	return OWN[id] or WHITE
end
SignatureFx.colorOf = colorOf
-- the colour of one of the Raid Kit's own weapons (nil: any other weapon)
function SignatureFx.hue(model: any): Color3?
	local PA = mod("PlayerAnim")
	local F = PA and PA.feel and PA.feel()
	local id = model:GetAttribute("WeaponBase")
	return if F and F.isKit and F.isKit(id) then OWN[(F.signatureOf(model:GetAttribute("WeaponFamily"), id))] else nil
end
local function S(): any
	local F = mod("CombatFx")
	return F and F._sprites and F._sprites()
end

local STRIKE: { [string]: any } = {}
function STRIKE.crossSlash(c)
	-- (where the two arcs meet: the X hangs a moment, thinning)
	c.F.later(c.info.time * 0.8, function()
		local at = c.chest + c.dir * 3.1
		if c.S then
			for i, a in { -38, 38 } do
				local along = (CFrame.lookAt(V(0, 0, 0), c.dir) * CFrame.Angles(0, 0, math.rad(a))).RightVector
				c.S.emit("cut", { at = at, life = 0.3, delay = (i - 1) * 0.02, size = { { 0, 0.35 }, { 0.15, 1.05 }, { 0.5, 0.5 }, { 1, 0.05 } }, aspect = 7.5, alpha = { { 0, 1 }, { 0.5, 0.9 }, { 1, 0 } }, color = WHITE:Lerp(c.color, 0.35), color1 = c.color, bright = c.F.bright(2.8), rot = c.B.angle(along) })
			end
		end
		c.F.sparkSpray(at, c.color, 7, { dir = c.dir, spread = 0.7, speed = 9, len = 0.6, life = 0.6 })
	end)
	return true
end
function STRIKE.needleThrust(c)
	local gem = first(c.m, { "Gem", "EdgeBase", "TrailBottom" }) or c.chest + c.dir
	c.F.later(c.info.time * 0.55, function()
		local from = gem + c.dir * 0.4
		local to = c.chest + c.dir * (4.6 + c.len)
		c.F.streak(from, to, c.color, 0.16, 0.12)
		c.B.lance(from, to, { color = c.color, force = 1.1, width = 0.1, dur = 0.12 })
	end)
	return c.dir
end
function STRIKE.driveThrust(c)
	c.F.later(c.info.time * 0.5, function()
		local from = c.chest + c.dir * 1.6
		c.B.lance(from, from + c.dir * (3.6 + c.len), { color = c.color, force = math.max(1.7, c.force), width = 0.55, dur = 0.18 })
		c.F.dust(c.floor, 1.1, 5)
	end)
	return c.dir
end
function STRIKE.bloomRings(c)
	local P = c.S
	for i = 0, 2 do
		c.F.later(c.info.time + i * 0.06, function()
			local core = first(marks(c.model), { "Core", "Tip", "TrailTop" }) or c.chest + c.dir * 3
			local at = core + c.dir * (0.5 + i * 0.95)
			if P and P.can("ring", "plane") then
				P.plane("ring", { at = at, normal = c.dir, faceCamera = true, life = 0.32, size = { { 0, 0.6 }, { 0.5, 2.2 }, { 1, 2.6 + i * 0.5 } }, alpha = { { 0, 1 }, { 0.5, 0.85 }, { 1, 0 } }, color = WHITE:Lerp(c.color, 0.6), bright = c.F.bright(2.4), rot = i * 40 })
			else
				c.F.shockRing(at, c.color, 1.3 + i * 0.25, { dur = 0.32, width = 0.12, thick = 0.04, segs = 14, normal = c.dir })
			end
			if i == 0 then
				c.F.glowAt(core, c.color, 2.6, 0.3, { bright = 2.2 })
				if P then
					P.burst("leaf", at, 8, { dir = c.dir, spread = 0.75, speed = { 3, 7 }, drag = 2.2, accel = V(0, -2.5, 0), size = 0.55, sizeRange = { 0.7, 1.2 }, lifeRange = { 0.5, 0.9 }, rot = "random", spin = { -260, 260 }, alpha = { { 0, 1 }, { 0.7, 0.9 }, { 1, 0 } }, color = WHITE:Lerp(c.color, 0.3), color1 = c.color, bright = c.F.bright(1.4) })
				end
			end
		end)
	end
	return c.dir
end
function STRIKE.pageSweep(c)
	local gold = OWN.pageSweep
	c.F.later(c.info.time * 0.5, function()
		local spine = first(marks(c.model), { "Halo", "Core", "Spine", "TrailTop" }) or c.chest + c.dir * 1.7
		for i = 0, 3 do
			c.F.later(i * 0.05, function()
				if c.S and c.S.can("ring", "plane") then
					c.S.plane("ring", { at = spine + V(0, 0.35 + i * 0.2, 0), normal = V(0, 1, 0), faceCamera = true, life = 0.34, size = { { 0, 0.7 }, { 1, 2.1 + i * 0.25 } }, alpha = { { 0, 0.9 }, { 1, 0 } }, color = gold, bright = c.F.bright(2) })
				end
			end)
		end
		if c.S then
			-- (leaves of light off the pages, along the sweep)
			c.S.burst("dot", spine, 12, { dir = -c.right + V(0, 0.7, 0), spread = 0.5, speed = { 5, 10 }, drag = 2, accel = V(0, 3, 0), size = { { 0, 0.42 }, { 1, 0.08 } }, lifeRange = { 0.5, 1 }, alpha = { { 0, 1 }, { 1, 0 } }, color = WHITE:Lerp(c.color, 0.35), color1 = c.color, bright = c.F.bright(2.4) })
			c.S.emit("smear", { at = spine + V(0, 0.4, 0), life = 0.16, size = { { 0, 1.1 }, { 1, 0.4 } }, aspect = 4, alpha = { { 0, 0.9 }, { 1, 0 } }, color = WHITE:Lerp(gold, 0.5), bright = c.F.bright(2), rot = c.B.angle(-c.right) })
		end
	end)
	return c.dir
end
function STRIKE.starBolt(c)
	-- (gathered in the ring, then loosed: SignatureFx.shot flies it)
	c.F.later(c.info.time * 0.97, function()
		local star = first(marks(c.model), { "Star", "Core", "Tip", "TrailTop" }) or c.chest + c.dir * 3
		if c.S then
			c.S.emit("star4", { at = star, life = 0.16, size = { { 0, 0.6 }, { 0.4, 3.4 }, { 1, 0.3 } }, aspect = 0.75, alpha = { { 0, 1 }, { 1, 0 } }, color = WHITE:Lerp(c.color, 0.3), bright = c.F.bright(3.2), spin = 120 })
			c.S.plane("shockring", { at = star, normal = c.dir, faceCamera = true, delay = 0.03, life = 0.26, size = { { 0, 1 }, { 0.4, 3.6 }, { 1, 4.6 } }, alpha = { { 0, 1 }, { 1, 0 } }, color = c.color, bright = c.F.bright(1.8), rot = math.random() * 360 })
		end
		c.F.sparkSpray(star, c.color, 6, { dir = c.dir, spread = 0.6, speed = 14, len = 0.8 })
	end)
	return c.dir
end
function STRIKE.orbThrow(c)
	c.F.later(c.info.time * 0.7, function()
		local at = first(marks(c.model), { "Core", "RingPivot", "TrailTop" }) or c.chest + c.dir * 2.4
		if c.S then
			c.S.plane("shockring", { at = at + c.dir * 0.6, normal = c.dir, faceCamera = true, life = 0.24, size = { { 0, 0.8 }, { 0.4, 3.2 }, { 1, 4 } }, alpha = { { 0, 0.95 }, { 1, 0 } }, color = c.color, bright = c.F.bright(1.8), rot = math.random() * 360 })
			c.S.emit("smear", { at = at + c.dir * 1.6, life = 0.12, size = { { 0, 1.5 }, { 1, 0.6 } }, aspect = 3.4, alpha = { { 0, 1 }, { 1, 0 } }, color = WHITE:Lerp(c.color, 0.4), bright = c.F.bright(2.4), rot = c.B.angle(c.dir) })
		end
	end)
	return c.dir
end
function STRIKE.floorSlam(c)
	-- (the furnace breathes as the blade comes over: read each time, so it stays in the blade)
	for i = 0, 3 do
		c.F.later(c.info.time * i / 4, function()
			local at = first(marks(c.model), { "Furnace", "EdgeBase" }) or c.chest
			c.F.glowAt(at, c.color, 1.6 + i * 0.5, 0.09, { bright = 2.2 })
		end)
	end
	return true
end
function STRIKE.groundStrike(c)
	return true
end
function STRIKE.risingCut(c)
	-- (its echo, a step behind and wider: never before the blade)
	c.F.later(c.info.time + 0.03, function()
		local up = V(0, 1, 0)
		local axis = c.right
		local ahead = (c.dir * 0.8 + up * 0.5).Unit
		local cf = CFrame.fromMatrix(c.chest + c.dir * 1.4, ahead:Cross(axis), axis, -ahead)
		c.B.crescent(cf, { radius = 1.7 + c.len, span = 150, width = 0.22, color = c.color:Lerp(BLACK, 0.18), light = c.color, force = 0.8, sweep = 0.09, dur = 0.24, follow = c.follow })
	end)
	return true
end
function STRIKE.reapSweep(c)
	c.F.later(c.info.time * 0.7, function()
		c.F.dustKick(c.floor + c.dir * 3, 6, 1.6)
	end)
	return true
end
function STRIKE.shieldBash(c)
	for i = 0, 2 do
		c.F.later(c.info.time * 0.85 + i * 0.045, function()
			local face = first(marks(c.model), { "ShieldFace" }) or c.chest + c.dir * 2.4
			local at = face + c.dir * (0.35 + i * 0.75)
			if c.S and c.S.can("shockring", "plane") then
				c.S.plane("shockring", { at = at, normal = c.dir, faceCamera = true, life = 0.22, size = { { 0, 1.4 }, { 0.5, 4 }, { 1, 5 + i } }, alpha = { { 0, 1 - i * 0.18 }, { 0.5, 0.7 }, { 1, 0 } }, color = WHITE:Lerp(c.color, 0.45 + i * 0.2), bright = c.F.bright(2), rot = i * 120 + math.random() * 60 })
				if i == 0 then
					c.S.plane("hexplate", { at = at, normal = c.dir, faceCamera = true, life = 0.2, size = { { 0, 2.2 }, { 0.3, 3.4 }, { 1, 3.7 } }, alpha = { { 0, 1 }, { 1, 0 } }, color = WHITE:Lerp(c.color, 0.5), bright = c.F.bright(2.4) })
				end
			else
				c.F.shockRing(at, c.color, 2 + i * 0.5, { dur = 0.22, width = 0.2, thick = 0.05, normal = c.dir })
			end
			if i == 0 then
				c.F.dustKick(c.floor, 5, 1.3)
			end
		end)
	end
	return c.dir
end
function STRIKE.jabPair(c)
	local right = c.info.second == true
	c.F.later(c.info.time * 0.7, function()
		local m = marks(c.model)
		local arm = c.model:FindFirstChild(if right then "Right Arm" else "Left Arm")
		local at = m[if right then "KnuckleR" else "KnuckleL"] or (if arm then (arm.CFrame * CFrame.new(0, -1.3, 0)).Position else c.chest + c.dir * 2.4)
		at += c.dir * 0.5
		if c.S and c.S.can("hexplate", "plane") then
			c.S.plane("hexplate", { at = at, normal = c.dir, faceCamera = true, life = 0.14, size = { { 0, 0.8 }, { 1, if right then 4 else 3.2 } }, alpha = { { 0, 1 }, { 0.6, 0.8 }, { 1, 0 } }, color = WHITE:Lerp(c.color, 0.45), bright = c.F.bright(2.6), rot = if right then 30 else 0 })
		else
			c.F.shockRing(at, c.color, 1.4, { dur = 0.14, width = 0.16, thick = 0.05, segs = 6, normal = c.dir })
		end
		c.B.lance(at, at + c.dir * 2.2, { color = c.color, force = if right then 1.5 else 0.8, width = 0.4, dur = 0.12 })
	end)
	return c.dir
end
function STRIKE.redlineShot(c)
	local m = c.m
	-- (a bow's EdgeTip and EdgeBase are the ends of its limbs: the string runs between them)
	local top, low = m.EdgeTip, m.EdgeBase
	local grip = if top and low then (top + low) / 2 else first(m, { "Grip", "Gem" }) or c.chest + c.dir * 1.4
	c.F.later(c.info.time * 0.5, function()
		if top and low then
			c.F.streak(top, low, c.color, 0.09, 0.14)
		else
			c.F.streak(grip + V(0, 1.7, 0), grip - V(0, 1.7, 0), c.color, 0.09, 0.14)
		end
		if c.S then
			c.S.plane("shockring", { at = grip + c.dir * 1.4, normal = c.dir, faceCamera = true, life = 0.24, size = { { 0, 0.6 }, { 0.4, 2.8 }, { 1, 3.5 } }, alpha = { { 0, 1 }, { 1, 0 } }, color = c.color, bright = c.F.bright(2), rot = math.random() * 360 })
		end
	end)
	return c.dir
end
function STRIKE.lashCrack(c)
	c.F.later(c.info.time * 0.7, function()
		local from, to = c.chest + c.dir * 1.2 + c.right * 0.6, c.chest + c.dir * 9
		c.F.slashArc(CFrame.fromMatrix(from:Lerp(to, 0.02) + c.dir * 3.5, c.dir:Cross(c.right), c.right, -c.dir), { radius = 4.2, span = 120, width = 0.34, color = c.color, core = WHITE, dur = 0.2, sweep = 0.06, plane = false })
		c.B.lance(from, to, { color = c.color, force = 1.2, width = 0.2, dur = 0.16 })
		c.F.later(0.05, function()
			c.B.struck(to, { force = 0.9, kind = "pierce", shape = if c.info and c.info.id == "starBolt" then "star" else nil, dir = c.dir, color = c.color, mine = c.me })
		end)
	end)
	return c.dir
end
function STRIKE.fanThrow(c)
	for i = -1, 1 do
		c.F.later(c.info.time * 0.6 + (i + 1) * 0.018, function()
			local way = (c.dir + c.right * i * 0.2).Unit
			c.B.lance(c.chest + way * 1.4, c.chest + way * 7.5, { color = c.color, force = 0.7, width = 0.16, dur = 0.14 })
		end)
	end
	return c.right
end
function STRIKE.gustFan(c)
	for i = 0, 1 do
		c.F.later(i * 0.05, function()
			local cf = CFrame.fromMatrix(c.chest + c.dir * (0.6 + i * 1.6) - V(0, 0.3 * i, 0), c.dir:Cross(V(0, 1, 0)), V(0, 1, 0), -c.dir) * CFrame.Angles(0, 0, math.rad(if i == 0 then 16 else -12))
			c.B.crescent(cf, { radius = 5 + i * 3, span = 150, width = 0.4, color = c.color, light = WHITE:Lerp(c.color, 0.5), force = 1.2, sweep = 0.1, dur = 0.32, follow = c.follow })
		end)
	end
	c.F.dustKick(c.floor + c.dir * 4, 7, 1.8)
	return c.right
end
SignatureFx.STRIKE = STRIKE

function SignatureFx.strike(model: any, s: any, info: any, force: number): any
	local fn = STRIKE[info.id]
	local F, B = mod("CombatFx"), mod("BlowFx")
	if not fn or not F or not B then
		return true
	end
	local W = mod("WeaponFx")
	return fn({
		model = model, info = info, force = force, F = F, B = B, S = S(), m = marks(model), color = colorOf(model, info.id, s.pal), dir = s.dir, right = s.right, me = s.me,
		chest = s.root.Position + V(0, 0.6, 0), floor = s.root.Position - V(0, 2.9, 0), len = if W then W.lengthOf(model, "Right") else 2, follow = s.follow,
	})
end

-- the frame it lands: what a move into the floor throws up (the cracks: client/HitFeel)
function SignatureFx.contact(model: any, info: any)
	local F = mod("CombatFx")
	if not F or (info.id ~= "floorSlam" and info.id ~= "groundStrike") then
		return
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local HF = mod("HitFeel")
	local at = (HF and HF.tipOf(model)) or root.Position + root.CFrame.LookVector * 5
	local spot = V(at.X, root.Position.Y - 2.9, at.Z)
	local color = colorOf(model, info.id, { color = F.palette(model:GetAttribute("WeaponElement")).core })
	local sp = S()
	local slam = info.id == "floorSlam"
	F.sparkSpray(spot + V(0, 0.3, 0), color, if slam then 16 else 18, { dir = V(0, 1, 0), spread = 0.75, speed = if slam then 24 else 19, len = 1.1, floor = spot.Y + 0.1, life = 1.1 })
	local rings = if slam then { { 0, 4 } } else { { 0, 5.4 }, { 0.08, 7.6 } }
	for _, r in rings do
		if sp and sp.can("shockring", "plane") then
			sp.plane("shockring", { at = spot + V(0, 0.12, 0), normal = V(0, 1, 0), delay = r[1], life = 0.36, size = { { 0, 1.2 }, { 0.4, r[2] * 1.8 }, { 1, r[2] * 2.2 } }, alpha = { { 0, 1 }, { 0.4, 0.8 }, { 1, 0 } }, color = WHITE:Lerp(color, 0.6), bright = F.bright(2), rot = math.random() * 360 })
		else
			F.shockRing(spot, color, r[2], { dur = 0.36, width = 0.3, thick = 0.06, delay = r[1] })
		end
	end
	F.light(spot + V(0, 1, 0), color, 8, 5, 18, 0.4)
end

-- ── what flies ────────────────────────────────────────────────────────────────────────
local hidden: { [any]: any } = {}
local function showOrb(model: any, on: boolean)
	local list = hidden[model]
	if on then
		if list then
			for _, e in list do
				pcall(function()
					e[1].LocalTransparencyModifier = e[2]
				end)
			end
			hidden[model] = nil
		end
		return
	end
	if list then
		return
	end
	list = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and string.sub(d.Name, 1, 6) == "Weapon" and string.sub(d.Name, 1, 11) ~= "WeaponWrist" and d.LocalTransparencyModifier < 1 then
			-- (what a mesh stands in for is unseen already, and stays so: client/KitDresser)
			table.insert(list, { d, d.LocalTransparencyModifier })
			d.LocalTransparencyModifier = 1
		end
	end
	hidden[model] = list
end
SignatureFx.showOrb = showOrb

function SignatureFx.shot(model: any, from: Vector3, to: Vector3, d: any): boolean
	local F, B = mod("CombatFx"), mod("BlowFx")
	local WF = mod("PlayerAnim")
	if not F or not B or not model or not d.heavy then
		return false
	end
	local feel = WF and WF.feel and WF.feel()
	local id = feel and feel.signatureOf and (feel.signatureOf(model:GetAttribute("WeaponFamily"), model:GetAttribute("WeaponBase")))
	local sp = S()
	local L = (to - from).Magnitude
	if L < 1 then
		return false
	end
	local dir = (to - from).Unit
	local color = colorOf(model, id or "", { color = F.palette(d.element).core })
	if id == "starBolt" then
		local T = feel.flight(id, false, L)
		if sp and sp.can("star4") then
			sp.emit("star4", { at = from, vel = dir * (L / T), life = T, size = { { 0, 1.6 }, { 0.2, 2.6 }, { 1, 2.8 } }, aspect = 0.8, alpha = { { 0, 1 }, { 0.98, 1 }, { 1, 0 } }, color = WHITE:Lerp(color, 0.25), bright = F.bright(3.2), spin = 500 })
		else
			F.livePart(Enum.PartType.Ball, { Size = V(0.8, 0.8, 0.8), Color = WHITE:Lerp(color, 0.4), CFrame = CFrame.new(from) }, T, function(p: BasePart, k: number)
				p.CFrame = CFrame.new(from:Lerp(to, k))
			end)
		end
		local t0 = 0
		F.animate(T, function(k: number)
			-- (its tail, thinning)
			if k - t0 > 0.03 / T * 0.6 then
				F.streak(from:Lerp(to, math.max(0, k - 0.14 / T * 0.8)), from:Lerp(to, k), color, 0.5, 0.14)
				t0 = k
			end
		end)
		F.later(T, function()
			F.glowAt(to, color, 3, 0.2, { bright = 2 })
			F.light(to, color, 8, 6, 18, 0.35)
		end)
		return true
	elseif id == "orbThrow" then
		local out = feel.flight(id, false, L)
		local back = math.clamp(L / 100, 0.18, 0.42)
		pcall(showOrb, model, false)
		local function fly(a: Vector3, b: () -> Vector3, T: number, done: () -> ())
			local side = dir:Cross(V(0, 1, 0)) * math.min(3, L * 0.08)
			local at = a
			local parts = {}
			local q = F.quality()
			local n = if q.low then 0 else 9
			local ball = F.livePart(Enum.PartType.Ball, { Size = V(1.5, 1.5, 1.5), Color = color:Lerp(BLACK, 0.7), Material = Enum.Material.Glass, CFrame = CFrame.new(a) }, T, function(p: BasePart, k: number)
				at = a:Lerp(b(), k) + side * math.sin(k * math.pi)
				p.CFrame = CFrame.new(at) * CFrame.Angles(k * 9, k * 7, 0)
			end)
			for h = 1, 2 do
				for i = 1, n do
					local ang = i / n * 6.283
					parts[#parts + 1] = F.livePart(nil, { Size = V(0.1, 0.1, 0.72), Color = rgb(214, 210, 226):Lerp(color, 0.25), Material = Enum.Material.Metal, CFrame = CFrame.new(a) }, T, function(p: BasePart, k: number)
						local turn = CFrame.Angles(math.rad(h * 70), k * T * 9 * (if h == 1 then 1 else -1), math.rad(40 * h))
						p.CFrame = CFrame.new(at) * turn * CFrame.Angles(0, ang, 0) * CFrame.new(1.02, 0, 0)
					end)
				end
			end
			F.spriteTrail(function()
				return at
			end, color, T, { tex = "glow", size = 1.7, shrink = 0.2, life = 0.2, every = 0.02, bright = 2 })
			F.later(T, done)
			local _ = ball
		end
		fly(from, function()
			return to
		end, out, function()
			if sp then
				sp.emit("vortex", { at = to, life = 0.3, size = { { 0, 5 }, { 1, 1 } }, alpha = { { 0, 0.9 }, { 1, 0.4 } }, color = color, spin = 600, bright = F.bright(1.7) })
			end
			F.light(to, color, 8, 6, 20, 0.4)
			fly(to, function()
				local r = model:FindFirstChild("Right Arm")
				return if r then (r.CFrame * CFrame.new(0, -1.6, 0)).Position else from
			end, back, function()
				pcall(showOrb, model, true)
				local r = model:FindFirstChild("Right Arm")
				if r then
					F.glowAt((r.CFrame * CFrame.new(0, -1.6, 0)).Position, color, 2.6, 0.25, { bright = 2 })
				end
			end)
		end)
		-- (whatever happens to it, the held one comes back)
		task.delay(out + back + 0.4, function()
			pcall(showOrb, model, true)
		end)
		return true
	elseif id == "redlineShot" then
		local T = feel.flight(id, true, L)
		F.animate(T, function(k: number)
			F.streak(from:Lerp(to, math.max(0, k - 0.35)), from:Lerp(to, k), color, 0.34, 0.16)
		end)
		F.livePart(nil, { Size = V(0.12, 0.12, 3), Color = WHITE:Lerp(color, 0.35), CFrame = CFrame.lookAt(from, to) }, T, function(p: BasePart, k: number)
			p.CFrame = CFrame.lookAt(from:Lerp(to, k), to + dir)
		end)
		if sp then
			for i = 1, 2 do
				local at = from:Lerp(to, i / 3.4)
				sp.plane("shockring", { at = at, normal = dir, faceCamera = true, delay = T * i / 3.4, life = 0.26, size = { { 0, 0.5 }, { 0.4, 2.8 - i * 0.4 }, { 1, 3.4 - i * 0.4 } }, alpha = { { 0, 0.9 }, { 1, 0 } }, color = color, bright = F.bright(1.6), rot = math.random() * 360 })
			end
		end
		return true
	end
	return false
end

return SignatureFx
