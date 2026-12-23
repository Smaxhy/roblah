--[[
	THE WEAPON KIT (BitLeveling): builds a weapon from its Blender design (Hunter/WeaponPack, made
	by tools/blender/weapons_kit.py). Hunter/WeaponModels calls it for every weapon that has a
	design; one without falls back to that family's part builder.

	A design is a few whole pieces, one for each colour (steel, worn edges, trim, grip, glow), so a
	blade never turns neon as a whole. In the model each is an unseen SOCKET part ("Weapon<Piece>",
	MeshRole = its mesh, MeshId, KitWeapon = true) that MeshLibrary.dress draws, and a few plain
	BLOCKS (MeshCover = the first socket's MeshId) that show until then, or for good without the
	kit. The blocks are also what a holster rests on the body.

	DESIGN SPACE: the grip's middle is 0, +Y the tip, X the thin way, -Z the edge. HOLDS turns that
	into the arm's space. R6 has no hand: the grip runs through the last quarter stud of the arm, so
	the arm's end is the fist, the guard sits just in front of it and the pommel just behind.

	WHAT THE EFFECTS CAN USE: Attachments on the pieces, by name (WeaponKit.point finds one):
		EdgeBase, EdgeTip, Tip, Gem, Star, Core, StrikeFace, ShieldFace, HammerCore, KnuckleL,
		KnuckleR, RingPivot, Spine, Halo, Furnace, OffGrip
	WHAT FLOATS (and the arrow, which has a Rest turn and lies along its bow): each pivot is an unseen part "WeaponPivot<Name>" on a Motor6D ("<Name>Float") whose
	attributes say how it idles: Spin and Sway (degrees a second; degrees), Bob (studs), Period.
	client/WeaponIdle moves them; anything else may turn the joint's C1 (Transform is left alone).

		WeaponKit.of(weapon, stars?)      the design a weapon (Weapons.byId[...]) is drawn with, or nil
		WeaponKit.build(ctx, weapon, d)   build it (ctx: WeaponModels.attach's)
		WeaponKit.frame(d)                the design's CFrame in the arm's space
		WeaponKit.point(model, name)      the Attachment, or nil
]]

local WeaponKit = {}

local designs: { [string]: any } = {}
pcall(function()
	designs = require((script.Parent :: any):WaitForChild("WeaponPack"):WaitForChild("Designs"))
end)
WeaponKit.designs = designs

local rad = math.rad
local LEVEL = CFrame.Angles(rad(-90), 0, 0) -- (the tip ahead, the edge down)
-- `hand`: how far along the design (studs toward the tip) the right hand is
WeaponKit.HOLDS = {
	-- one hand, the blade ahead and a little down
	blade = { at = CFrame.new(0, -0.88, 0) * CFrame.Angles(rad(-20), 0, 0) * LEVEL },
	-- two hands on a long grip: the right one up by the guard
	great = { at = CFrame.new(0, -0.88, 0) * CFrame.Angles(rad(-9), 0, 0) * LEVEL, hand = 0.26 },
	-- a pole: the shaft let into the front of the arm's end, its head up and a little ahead
	pole = { at = CFrame.new(0, -0.9, -0.5) * CFrame.Angles(rad(-20), 0, 0) },
	-- a rod, a mace, a hammer: the head up and ahead
	rod = { at = CFrame.new(0, -0.88, 0) * CFrame.Angles(rad(42), 0, 0) * LEVEL },
	maul = { at = CFrame.new(0, -0.88, 0) * CFrame.Angles(rad(38), 0, 0) * LEVEL },
	-- floats over the palm (in front of the arm's end while the arm hangs)
	hover = { at = CFrame.new(0, -0.8, -1.55) * CFrame.Angles(rad(-28), 0, 0) },
	-- worn over the arm's end
	worn = { at = CFrame.new(0, -1, 0) },
	-- a bow in front of the left arm's end; it shoots out to the left here, and ahead once the
	-- archer's stance (side on, the arm up) has turned it
	bow = { at = CFrame.new(0, -1.0, -0.56) * CFrame.Angles(0, rad(90), 0) },
	-- strapped on the outside of the left forearm, its face out
	shield = { at = CFrame.new(-0.82, -0.45, -0.05) * CFrame.Angles(0, rad(180), 0) },
}
WeaponKit.HOLDS.shieldhammer = WeaponKit.HOLDS.rod
WeaponKit.HOLDS.shieldblade = WeaponKit.HOLDS.blade

function WeaponKit.frame(d: any, limb: string?): CFrame
	local hold = d.hold
	if limb == "L" and string.sub(hold, 1, 6) == "shield" then
		hold = "shield"
	end
	local h = WeaponKit.HOLDS[hold] or WeaponKit.HOLDS.blade
	local at = h.at
	if d.tilt and limb ~= "L" then
		at = at * CFrame.Angles(rad(d.tilt), 0, 0)
	end
	local hand = d.hand or h.hand
	if hand and hold ~= "shield" then
		at = at * CFrame.new(0, -hand, 0)
	end
	return at
end

-- the design a weapon wears: its own (w.kit, a named weapon's), or its family's at its tier
WeaponKit.TIERS = { 1, 2, 3, 4, 4, 5 } -- (grade E..S: plain, worn, crafted, ornate, ornate, awakened)
function WeaponKit.of(w: any): any?
	if type(w) ~= "table" then
		return nil
	end
	local own = w.kit and designs[w.kit]
	if own then
		return own
	end
	return designs[w.family .. "_" .. (WeaponKit.TIERS[w.grade or 1] or 1)]
end

local MATS: { [string]: Enum.Material } = {}
local function matOf(name: string): Enum.Material
	local m = MATS[name]
	if not m then
		m = (Enum.Material :: any)[name]
		MATS[name] = m
	end
	return m
end
local function colourOf(ctx: any, c: any): Color3
	if type(c) == "string" then
		-- (a slot of the weapon's own colours; "blade-" darker, "blade+" lighter)
		local last = string.sub(c, -1)
		if last == "-" or last == "+" then
			local base = ctx.colors[string.sub(c, 1, -2)] or ctx.colors.blade
			return if last == "-" then base:Lerp(Color3.new(0, 0, 0), 0.5) else base:Lerp(Color3.new(1, 1, 1), 0.45)
		end
		return ctx.colors[c] or ctx.colors.blade
	end
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function pieceName(g: string): string
	return string.upper(string.sub(g, 1, 1)) .. string.sub(g, 2)
end

local function unseen(p: BasePart)
	p.Transparency = 1
	p.CastShadow = false
end

function WeaponKit.build(ctx: any, w: any, d: any)
	local sides = if d.both then { { "R", ctx.right }, { "R", ctx.left } } else { { "R", ctx.right }, { "L", ctx.left } }
	local gold = ctx.colors.trim
	for i, side in sides do
		local tag, limb = side[1], side[2]
		if d.hold == "bow" then
			limb = ctx.left
		end
		local at = WeaponKit.frame(d, tag)
		-- the pivots on this arm
		local pivots: { [string]: BasePart } = {}
		for name, pv in d.pivots do
			if (pv.limb or "R") == tag then
				local p = ctx.piece(limb, "Pivot" .. name, Vector3.new(0.1, 0.1, 0.1), at * CFrame.new(pv.at[1], pv.at[2], pv.at[3]), Color3.new(1, 1, 1), nil)
				unseen(p)
				p:FindFirstChildOfClass("WeldConstraint"):Destroy()
				local j = Instance.new("Motor6D")
				j.Name = name .. "Float"
				j.Part0 = limb
				j.Part1 = p
				j.C0 = at * CFrame.new(pv.at[1], pv.at[2], pv.at[3])
				if pv.rest then
					-- (an arrow lies along its bow until something turns the joint straight: C1 = identity)
					local rest = Vector3.new(pv.rest[1], pv.rest[2], pv.rest[3])
					j.C1 = CFrame.Angles(rad(rest.X), rad(rest.Y), rad(rest.Z)):Inverse()
					j:SetAttribute("Rest", rest)
					p.CFrame = p.CFrame * j.C1:Inverse()
				end
				if pv.spin then
					j:SetAttribute("Spin", Vector3.new(pv.spin[1], pv.spin[2], pv.spin[3]))
				end
				if pv.sway then
					j:SetAttribute("Sway", Vector3.new(pv.sway[1], pv.sway[2], pv.sway[3]))
				end
				if pv.bob then
					j:SetAttribute("Bob", pv.bob)
				end
				j:SetAttribute("Period", pv.period or 4)
				j.Parent = p
				p:SetAttribute("WeaponPivot", name)
				pivots[name] = p
			end
		end
		-- the pieces the kit draws
		local first: BasePart? = nil
		local main: BasePart? = nil
		local glow: BasePart? = nil
		local whole: BasePart? = nil
		local lead: string? = nil
		for _, m in d.meshes do
			if m[2] ~= tag then
				continue
			end
			local pivot = if m[12] and m[12] ~= "" then pivots[m[12]] else nil
			local host = pivot or limb
			local offset = CFrame.new(m[3], m[4], m[5])
			if pivot then
				local pa = d.pivots[m[12]].at
				offset = CFrame.new(m[3] - pa[1], m[4] - pa[2], m[5] - pa[3])
			else
				offset = at * offset
			end
			local name = pieceName(m[13])
			local mat = matOf(m[10])
			local col = colourOf(ctx, m[9])
			if ctx.shiny and name == "Trim" then
				col = gold
			end
			local p = ctx.piece(host, "Kit" .. name .. (if mat == Enum.Material.Neon then "Core" else ""), Vector3.new(m[6], m[7], m[8]), offset, col, mat)
			unseen(p)
			p.CastShadow = m[14] == 0 and mat ~= Enum.Material.Neon
			p.Reflectance = m[11] or 0
			p:SetAttribute("MeshRole", m[1])
			local id = "Kit" .. i .. "_" .. m[1]
			p:SetAttribute("MeshId", id)
			p:SetAttribute("KitWeapon", true)
			if not pivot and m[14] == 0 then
				if first == nil then
					first, lead = p, id
				end
				if name == "Steel" or (main == nil and name ~= "Grip") then
					main = p
				end
			end
			if mat == Enum.Material.Neon and glow == nil then
				glow = p
			end
			if whole == nil or p.Size.Magnitude > whole.Size.Magnitude then
				whole = p
			end
		end
		main = main or first or whole -- (one that floats whole has nothing on the arm itself)
		-- (what hides the blocks: the biggest piece's mesh)
		if main then
			lead = main:GetAttribute("MeshId") :: any
		end
		-- the plain blocks under them
		local rune: BasePart? = nil
		for _, b in d.boxes do
			if b[1] ~= tag then
				continue
			end
			local pivot = if b[10] ~= "" then pivots[b[10]] else nil
			local offset = CFrame.new(b[2], b[3], b[4])
			if pivot then
				local pa = d.pivots[b[10]].at
				offset = CFrame.new(b[2] - pa[1], b[3] - pa[2], b[4] - pa[3])
			else
				offset = at * offset
			end
			local mat = matOf(b[9])
			local p = ctx.piece(pivot or limb, if mat == Enum.Material.Neon then "BlockCore" else "Block", Vector3.new(b[5], b[6], b[7]), offset, colourOf(ctx, b[8]), mat)
			p:SetAttribute("MeshCover", lead)
			if not pivot and mat ~= Enum.Material.Neon and b[3] > 0.6 and (rune == nil or p.Size.Y > rune.Size.Y) then
				rune = p
			end
		end
		if rune then
			rune:SetAttribute("RuneHost", true) -- (an enchant's runes sit on this one: the blade)
		end
		-- where the effects start
		local host = main or first
		if host then
			local base, tip
			for name, pt in d.points do
				if pt[1] == tag then
					local cf = at * CFrame.new(pt[2], pt[3], pt[4])
					if name == "EdgeBase" then
						base = cf
					elseif name == "EdgeTip" then
						tip = cf
					end
					local on = pivots[name] or (name == "Star" and pivots.Star) or host
					local a = Instance.new("Attachment")
					a.Name = name
					a.CFrame = on.CFrame:ToObjectSpace(limb.CFrame * cf)
					a.Parent = on
				end
			end
			local top = tip or (d.points.Tip and d.points.Tip[1] == tag and at * CFrame.new(d.points.Tip[2], d.points.Tip[3], d.points.Tip[4])) or at * CFrame.new(0, d.tip, 0)
			ctx.trail(limb, host, top, base or at * CFrame.new(0, math.min(0.6, d.tip * 0.3), 0))
			ctx.focus(glow or host)
		end
	end
	-- (a bow's arrows on the back)
	if d.hold == "bow" and ctx.quiver then
		ctx.quiver(w)
	end
end

function WeaponKit.point(model: Instance, name: string): Attachment?
	local a = model:FindFirstChild(name, true)
	return if a and a:IsA("Attachment") then a else nil
end

return WeaponKit
