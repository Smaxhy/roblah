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
		every weapon: Tip (its far end), EdgeBase and EdgeTip (the striking part), Grip (the hand)
		what shoots: Muzzle (the arrow's point with the bow drawn); what casts: Focus (its light)
		some: Gem, Star, Core, StrikeFace, ShieldFace, HammerCore, KnuckleL, KnuckleR, RingPivot,
		Spine, Halo, Furnace, OffGrip
	A mark's LookVector is the way its effect goes (out past the tip, ahead of a fist, out of a
	shield, along the arrow). The left hand's weapon has the same names again, on its own pieces.
	WHAT FLOATS (and the arrow, which has a Rest turn and lies along its bow): each pivot is an unseen part "WeaponPivot<Name>" on a Motor6D ("<Name>Float") whose
	attributes say how it idles: Spin and Sway (degrees a second; degrees), Bob (studs), Period.
	client/WeaponIdle moves them; anything else may turn the joint's C1 (Transform is left alone).

		WeaponKit.of(weapon)              the design a weapon (Weapons.byId[...]) is drawn with, or nil
		WeaponKit.build(ctx, weapon, d)   build it (ctx: WeaponModels.attach's)
		WeaponKit.frame(d)                the design's CFrame in the arm's space
		WeaponKit.point(model, name)      the Attachment, or nil
]]

local WeaponKit = {}

-- the designs, each a line of text until its weapon is first built (Hunter/WeaponPack/Designs)
local lines: { [string]: string } = {}
pcall(function()
	lines = require((script.Parent :: any):WaitForChild("WeaponPack"):WaitForChild("Designs"))
end)
-- (and those of the second pack, tools/blender/weapons_kit.py pack more, and the carnival's, carnival_items.py)
for _, name in { "MoreDesigns", "CarnivalDesigns", "GotAwayDesigns", "SkyDesigns" } do
	pcall(function()
		local more = (script.Parent :: any):WaitForChild("WeaponPack"):FindFirstChild(name)
		if more then
			lines = table.clone(lines)
			for id, line in (require :: any)(more) do
				lines[id] = line
			end
		end
	end)
end
local MATERIALS = { "SmoothPlastic", "Neon", "Metal", "Fabric" }
local function n3(x: string): number
	return (tonumber(x) or 0) / 1000
end
local function triple(x: string): { number }?
	if x == "-" then
		return nil
	end
	local a = string.split(x, ",")
	return { tonumber(a[1]) or 0, tonumber(a[2]) or 0, tonumber(a[3]) or 0 }
end
local function colourText(x: string): any
	if string.match(x, "^%x%x%x%x%x%x$") then
		return { tonumber(string.sub(x, 1, 2), 16), tonumber(string.sub(x, 3, 4), 16), tonumber(string.sub(x, 5, 6), 16) }
	end
	return x
end
local function read(text: string): any
	local part = string.split(text, "|")
	local d: any = { meshes = {}, boxes = {}, points = {}, pivots = {} }
	for _, kv in string.split(part[1], " ") do
		local k, v = string.match(kv, "^(%w+)=(.*)$")
		if k then
			d[k] = if k == "tip" or k == "tail" then n3(v) elseif v == "1" then true else (tonumber(v) or v)
		end
	end
	local function rows(s: string?): { { string } }
		local out = {}
		for row in string.gmatch(s or "", "[^;]+") do
			table.insert(out, string.split(row, " "))
		end
		return out
	end
	for _, r in rows(part[2]) do
		table.insert(d.meshes, {
			mesh = r[1], arm = r[2], at = { n3(r[3]), n3(r[4]), n3(r[5]) }, size = Vector3.new(n3(r[6]), n3(r[7]), n3(r[8])),
			colour = colourText(r[9]), material = MATERIALS[(tonumber(r[10]) or 0) + 1], reflect = (tonumber(r[11]) or 0) / 100,
			pivot = if r[12] ~= "-" then r[12] else nil, piece = r[13], fine = r[14] == "1", lite = r[15],
		})
	end
	for _, r in rows(part[3]) do
		table.insert(d.boxes, {
			arm = r[1], at = { n3(r[2]), n3(r[3]), n3(r[4]) }, size = Vector3.new(n3(r[5]), n3(r[6]), n3(r[7])),
			colour = colourText(r[8]), material = MATERIALS[(tonumber(r[9]) or 0) + 1], pivot = if r[10] ~= "-" then r[10] else nil,
		})
	end
	for _, r in rows(part[4]) do
		d.points[r[1]] = { arm = r[2], at = { n3(r[3]), n3(r[4]), n3(r[5]) } }
	end
	for _, r in rows(part[5]) do
		d.pivots[r[1]] = {
			arm = r[2], at = { n3(r[3]), n3(r[4]), n3(r[5]) }, spin = triple(r[6]), sway = triple(r[7]), rest = triple(r[8]), level = triple(r[9]),
			bob = tonumber(r[10]) or 0, period = tonumber(r[11]) or 4,
		}
	end
	return d
end
local parsed: { [string]: any } = {}
local BUTT = 0.42 -- (this much of it is in the fist and behind)
function WeaponKit.design(id: string?): any?
	if id == nil or lines[id] == nil then
		return nil
	end
	local d = parsed[id]
	if not d then
		d = read(lines[id])
		d.id = id
		-- (what shoots a bolt is held by its butt: held by its middle, the butt was inside the forearm)
		if d.hold == "blade" and d.flat == "z" and d.hand == nil and (d.tail or 0) > BUTT then
			d.hand = BUTT - d.tail
		end
		parsed[id] = d
	end
	return d
end
WeaponKit.lines = lines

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
	-- something small floating just over the palm; and a book, a disc, a mirror, its face ahead
	palm = { at = CFrame.new(0, -0.88, -1.12) * CFrame.Angles(rad(-24), 0, 0), carry = "beltR" },
	palmpair = { at = CFrame.new(0, -0.88, -0.98) * CFrame.Angles(rad(-20), 0, 0), carry = "beltR" },
	book = { at = CFrame.new(0, -0.7, -1.3) * CFrame.Angles(rad(-24), 0, 0) * CFrame.Angles(0, rad(90), 0), carry = "backFlat" },
	-- hangs straight down from the fist (+Y down)
	hang = { at = CFrame.new(0, -0.94, 0) * CFrame.Angles(rad(180), 0, 0) },
	-- a wand, pointed a little up; a lance, level under the arm; discs held by their rim
	wand = { at = CFrame.new(0, -0.88, 0) * CFrame.Angles(rad(14), 0, 0) * LEVEL },
	lance = { at = CFrame.new(0, -0.88, 0) * CFrame.Angles(rad(-3), 0, 0) * LEVEL },
	disc = { at = CFrame.new(0, -0.88, -0.1) * CFrame.Angles(rad(-28), 0, 0) * LEVEL },
	-- tonfas: the bar down the outside of the forearm, the handle across into the fist
	tonfa = { at = CFrame.new(0.62, -0.72, 0) * CFrame.Angles(rad(180), 0, 0) },
	tonfaL = { at = CFrame.new(-0.62, -0.72, 0) * CFrame.Angles(rad(180), 0, 0) },
	-- a chain's weight, hanging from the left fist
	chain = { at = CFrame.new(0, -0.88, 0) * CFrame.Angles(rad(-20), 0, 0) * LEVEL },
	chainL = { at = CFrame.new(0, -0.95, 0) },
	-- worn over the arm's end
	worn = { at = CFrame.new(0, -1, 0) },
	-- a bow in front of the left arm's end; it shoots out to the left here, and ahead once the
	-- archer's stance (side on, the arm up) has turned it. Slanted, so a long one clears the floor
	-- (turned 26 more about its own length: the stance holds the arm across, so the arrow flew out to the left)
	bow = { at = CFrame.new(-0.34, -1.0, -0.56) * CFrame.Angles(rad(-44), 0, 0) * CFrame.Angles(0, rad(64), 0) },
	-- strapped on the outside of the left forearm, its face out
	shield = { at = CFrame.new(-0.82, -0.45, -0.05) * CFrame.Angles(0, rad(180), 0) },
}
WeaponKit.HOLDS.shieldhammer = WeaponKit.HOLDS.rod
WeaponKit.HOLDS.shieldblade = WeaponKit.HOLDS.blade
WeaponKit.HOLDS.shieldpole = WeaponKit.HOLDS.pole
WeaponKit.HOLDS.shieldfist = WeaponKit.HOLDS.worn
-- where a design is carried when that isn't its family's way (WeaponGrips.CARRY)
function WeaponKit.carry(d: any): string?
	local h = WeaponKit.HOLDS[d.hold]
	return d.carry or (h and h.carry)
end

function WeaponKit.frame(d: any, limb: string?): CFrame
	local hold = d.hold
	if limb == "L" and string.sub(hold, 1, 6) == "shield" then
		hold = "shield"
	elseif limb == "L" and WeaponKit.HOLDS[hold .. "L"] then
		hold ..= "L"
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
	return WeaponKit.design(w.kit) or WeaponKit.design(w.id) or WeaponKit.design(w.family .. "_" .. (WeaponKit.TIERS[w.grade or 1] or 1))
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

WeaponKit.colourOf = colourOf -- ({ colors = { blade, grip, trim, glow } }, a design's colour) -> Color3
WeaponKit.LIT = {} :: { [string]: boolean } -- (the holds whose light always shows)

local function pieceName(g: string): string
	return string.upper(string.sub(g, 1, 1)) .. string.sub(g, 2)
end

-- (a mark's LookVector is the way its effect goes: turned from the design's own space)
local UP, DOWN = CFrame.Angles(rad(90), 0, 0), CFrame.Angles(rad(-90), 0, 0)
local LOOKS: { [string]: CFrame } = { StrikeFace = CFrame.identity, ShieldFace = CFrame.Angles(0, rad(-90), 0) }
local LIT = { palm = true, palmpair = true, book = true, hang = true, pole = true, wand = true, hover = true }
for k in LIT do
	WeaponKit.LIT[k] = true
end
local function unseen(p: BasePart)
	p.Transparency = 1
	p.CastShadow = false
end

function WeaponKit.build(ctx: any, w: any, d: any)
	local sides = if d.both then { { "R", ctx.right }, { "R", ctx.left } } else { { "R", ctx.right }, { "L", ctx.left } }
	local gold = ctx.colors.trim
	-- (a plain ★ blade under A rank: its stones and lines are coloured, not lit; more stars light them.
	-- What is made of light, an orb, a lantern, a staff's stone, always glows)
	local quiet = not ctx.edge and not ctx.shiny and not w.kit and (w.grade or 1) < 5 and not LIT[d.hold]
	for i, side in sides do
		local tag, limb = side[1], side[2]
		if d.hold == "bow" then
			limb = ctx.left
		end
		local at = WeaponKit.frame(d, tag)
		-- the pivots on this arm
		local pivots: { [string]: BasePart } = {}
		for name, pv in d.pivots do
			if pv.arm == tag then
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
				if pv.bob ~= 0 then
					j:SetAttribute("Bob", pv.bob)
				end
				if pv.level then
					-- (what hangs: this way of it stays down however the arm is held)
					j:SetAttribute("Level", Vector3.new(pv.level[1], pv.level[2], pv.level[3]))
				end
				j:SetAttribute("Period", pv.period)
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
		for n, m in d.meshes do
			if m.arm ~= tag then
				continue
			end
			local pivot = m.pivot and pivots[m.pivot]
			local host = pivot or limb
			local offset = CFrame.new(m.at[1], m.at[2], m.at[3])
			if pivot then
				local pa = d.pivots[m.pivot].at
				offset = CFrame.new(m.at[1] - pa[1], m.at[2] - pa[2], m.at[3] - pa[3])
			else
				offset = at * offset
			end
			local name = pieceName(m.piece)
			local mat = matOf(m.material)
			if quiet and mat == Enum.Material.Neon then
				mat = Enum.Material.SmoothPlastic
			end
			local col = colourOf(ctx, m.colour)
			if ctx.shiny and (name == "Trim" or name == "Cap") then
				col = gold
			end
			local p = ctx.piece(host, "Kit" .. name .. (if mat == Enum.Material.Neon then "Core" else ""), m.size, offset, col, mat)
			unseen(p)
			p.CastShadow = not m.fine and mat ~= Enum.Material.Neon
			p.Reflectance = m.reflect
			p:SetAttribute("MeshRole", m.mesh)
			if m.lite then
				p:SetAttribute("MeshLite", m.lite) -- (a lighter one, for other people's: client/KitDresser)
			end
			local id = "Kit" .. i .. "_" .. m.mesh
			p:SetAttribute("MeshId", id)
			p:SetAttribute("KitWeapon", true)
			p:SetAttribute("KitPiece", d.id .. ":" .. tag .. ":" .. n) -- (Hunter/SolidKit: where no mesh may be built)
			if m.fine then
				p:SetAttribute("MeshFine", true) -- (a rivet, a wrap: the weapon is whole without it)
			end
			if not pivot and not m.fine then
				if first == nil then
					first, lead = p, id
				end
				if name == "Steel" or name == "Blade" or (main == nil and name ~= "Grip") then
					main = p
				end
			end
			if (mat == Enum.Material.Neon or m.material == "Neon") and glow == nil then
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
		for n, b in d.boxes do
			if b.arm ~= tag then
				continue
			end
			local pivot = b.pivot and pivots[b.pivot]
			local offset = CFrame.new(b.at[1], b.at[2], b.at[3])
			if pivot then
				local pa = d.pivots[b.pivot].at
				offset = CFrame.new(b.at[1] - pa[1], b.at[2] - pa[2], b.at[3] - pa[3])
			else
				offset = at * offset
			end
			local mat = matOf(b.material)
			if quiet and mat == Enum.Material.Neon then
				mat = Enum.Material.SmoothPlastic
			end
			local p = ctx.piece(pivot or limb, if mat == Enum.Material.Neon then "BlockCore" else "Block", b.size, offset, colourOf(ctx, b.colour), mat)
			p:SetAttribute("MeshCover", lead)
			p:SetAttribute("KitBlock", true)
			p:SetAttribute("KitBox", d.id .. ":" .. tag .. ":" .. n) -- (Hunter/ArmJoin: far off they are one)
			if not pivot and mat ~= Enum.Material.Neon and b.at[2] > 0.6 and (rune == nil or p.Size.Y > rune.Size.Y) then
				rune = p
			end
		end
		if rune then
			rune:SetAttribute("RuneHost", true) -- (an enchant's runes sit on this one: the blade)
		end
		-- where the effects start
		local host = main or first
		if host then
			local base, tip, muzzle
			local function mark(name: string, cf: CFrame, on: BasePart)
				local a = Instance.new("Attachment")
				a.Name = name
				a.CFrame = on.CFrame:ToObjectSpace(limb.CFrame * cf)
				a.Parent = on
			end
			-- (which way a mark looks: out past the tip; ahead of a fist; along a bow's arrow)
			local shield = tag == "L" and string.sub(d.hold, 1, 6) == "shield"
			local ahead = if d.hold == "bow" then CFrame.identity elseif shield then LOOKS.ShieldFace elseif d.hold == "worn" or d.hold == "shieldfist" or (d.hold == "chain" and tag == "L") then DOWN else UP
			for name, pt in d.points do
				if pt.arm == tag then
					local plain = string.gsub(name, "@L$", "")
					local cf = at * CFrame.new(pt.at[1], pt.at[2], pt.at[3]) * (LOOKS[plain] or ahead)
					if plain == "EdgeBase" then
						base = cf
					elseif plain == "EdgeTip" then
						tip = cf
					elseif plain == "Muzzle" then
						muzzle = cf
					end
					mark(plain, cf, pivots[plain] or (plain == "Focus" and (pivots.Star or pivots.Core)) or host)
				end
			end
			local h = WeaponKit.HOLDS[d.hold]
			local hand = at * CFrame.new(0, d.hand or (h and h.hand) or 0, 0) * ahead
			if not shield then
				mark("Grip", hand, host)
			end
			-- (the ribbon a swing leaves; what shoots draws it along the shot, not across its limbs)
			ctx.trail(limb, host, muzzle or tip or at * CFrame.new(0, d.tip, 0), if muzzle then hand else base or hand)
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
