--!native
--!optimize 2
--[[
	GARB: the modelled body, clothes and gear of the R6 characters (made by tools/blender/garb, carried
	in Hunter/GarbPack).

	A piece rides one limb (a jacket on the torso, a boot on a leg) and is one mesh for each colour
	slot: "main", "trim", "metal", "glow"... so the game gives each its colour and material and every
	garment can be dyed. The paint (lighter edges, darker creases) is in the mesh, as a colour for
	each vertex that multiplies the part's own.

	The rig makes one plain unseen Part for each slot's mesh, sized and placed for the build and the
	figure, welded to the limb and tagged GarbPiece. That runs anywhere (the server too). Each client
	builds the meshes it meets (EditableMesh, only the ones it needs, a few milliseconds a frame) and
	lays them over the tagged parts. A client that can't build meshes shows the pieces that are
	near enough boxes as their plain parts, over limbs in the clothes' colours.

	BUILD AND FIGURE. The rig's six parts and its joints never change (an R6 rig animates and collides
	as it always did); what is drawn on them does. A slim build has a narrower chest and thinner arms
	and legs, a heavy one is wide and deep; the limbs are moved so they still meet the torso. The
	feminine figure narrows the waist and brings the shoulders in a little, and the torso's clothes
	bend with it (the same bend the pack was measured with: FIGURE is garb/make.py's FEM).

		Garb.put(ctx, limb, piece, paints, o)  -- from R6Rig/Outfit: a piece on a limb -> its parts
		    -- paints: { slot = Color3 | { color, material?, reflect?, glow? } }
		Garb.wear(ctx, recipe)                 -- a recipe's pieces (Hunter/GarbSets), both sides
		Garb.body(build, figure)               -- the scales of a build
		Garb.startClient()                     -- on each client, once
		Garb.info(piece)                       -- its index entry
]]

local KitCodec = require(script.Parent:WaitForChild("KitCodec"))
local GarbSets = require(script.Parent:WaitForChild("GarbSets"))
local GarbFit = require(script.Parent:WaitForChild("GarbFit"))

local function service(name: string): any
	local ok, s = pcall(function() return game:GetService(name) end)
	return if ok then s else nil
end
local CollectionService = service("CollectionService")
local RunService = service("RunService")
local function onClient(): boolean
	local ok, v = pcall(function() return RunService:IsClient() end)
	return ok and v == true
end

local Garb = {}
Garb.TAG = "GarbPiece"

local V = Vector3.new

-- ── the pack ──────────────────────────────────────────────────────────────────
local pack: any = nil
local function folder(): any
	local ok, f = pcall(function() return script.Parent:FindFirstChild("GarbPack") end)
	return if ok then f else nil
end
local function index(): { [string]: any }
	if pack == nil then
		local f = folder()
		local ok, idx = pcall(function() return (require :: any)(f) end)
		pack = if f and ok and type(idx) == "table" then idx.pieces else {}
		-- (and the second pack's, tools/blender/garb/make.py --more, and the carnival's, carnival_items.py)
		for _, beside in { "More", "Late", "Carnival", "Sky" } do
			local ok2, more = pcall(function() return (require :: any)(f:FindFirstChild(beside)) end)
			if ok2 and type(more) == "table" then
				pack = table.clone(pack)
				for name, d in more.pieces do pack[name] = d end
			end
		end
	end
	return pack
end
function Garb.info(name: string): any
	return index()[name]
end
function Garb.names(): { string }
	local out = {}
	for k in index() do table.insert(out, k) end
	table.sort(out)
	return out
end

-- ── builds and figures ────────────────────────────────────────────────────────
-- chest: the torso's width and depth; arm: an arm's width; leg: a leg's depth (its width follows the hips)
Garb.BUILDS = {
	slim = { w = 0.87, d = 0.86, arm = 0.68, leg = 0.86 },
	regular = { w = 1, d = 1, arm = 0.78, leg = 0.96 },
	athletic = { w = 1.07, d = 1.08, arm = 0.87, leg = 1 },
	broad = { w = 1.14, d = 1.16, arm = 0.95, leg = 1.08 },
	heavy = { w = 1.2, d = 1.38, arm = 1.02, leg = 1.2 },
}
-- the feminine figure: { y, width, depth } on the torso (make.py's FEM)
Garb.FIGURE = { { -1.0, 0.98, 1.0 }, { -0.72, 0.86, 0.94 }, { -0.30, 0.68, 0.84 }, { 0.1, 0.76, 0.88 }, { 0.5, 0.89, 0.95 }, { 1.0, 0.91, 0.97 } }
local FEM_SHOULDER, FEM_HIP, FEM_ARM = 0.91, 0.98, 0.92
local LEG = 0.9 -- (each leg fills this much of its half of the hips: daylight between them)
local ARM_TILT = math.rad(2.5) -- (the arms hang a touch away from the body; the joints don't move)
local function bend(y: number): (number, number)
	local F = Garb.FIGURE
	if y <= F[1][1] then return F[1][2], F[1][3] end
	for i = 2, #F do
		if y <= F[i][1] then
			local a, b = F[i - 1], F[i]
			local t = (y - a[1]) / (b[1] - a[1])
			return a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t
		end
	end
	return F[#F][2], F[#F][3]
end
Garb.bend = bend

export type Body = { torso: Vector3, arm: Vector3, armOut: number, leg: Vector3, legOut: number, skirt: Vector3, skirtOut: number, fem: boolean, neck: Vector3 }
function Garb.body(build: string?, figure: string?): Body
	local b = Garb.BUILDS[build or "regular"] or Garb.BUILDS.regular
	local fem = figure == "feminine"
	local shoulder = b.w * (if fem then FEM_SHOULDER else 1)
	local hip = b.w * (if fem then FEM_HIP else 1)
	local arm = b.arm * (if fem then FEM_ARM else 1)
	return {
		torso = V(b.w, 1, b.d),
		-- (what sits round the neck keeps nearly its own width: the head doesn't change)
		neck = V(1 + (b.w - 1) * 0.35, 1, 1 + (b.d - 1) * 0.5),
		arm = V(arm, 1, arm + (b.d - arm) * 0.4),
		-- (each limb moved so its inner side still meets the torso, and the legs share the hips' width)
		armOut = shoulder + 0.5 * arm - 1.5,
		leg = V(hip * LEG, 1, b.leg * (if fem then 0.96 else 1)),
		legOut = hip * (1 - LEG / 2) - 0.5,
		-- (a skirt's half goes with the hips: the two still meet in the middle)
		skirt = V(hip, 1, math.max(b.leg, b.d) * (if fem then 0.98 else 1)),
		skirtOut = hip / 2 - 0.5,
		fem = fem,
	}
end

-- ── a piece on a limb ─────────────────────────────────────────────────────────
local GLOW = Enum.Material.Neon
local CLOTH = Enum.Material.SmoothPlastic

local function weld(limb: BasePart, p: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Name = "Fit"
	w.Part0 = limb
	w.Part1 = p
	w.Parent = p
end

-- (what goes round the hair closes in on a shaved head)
local SNUG: { [string]: number } = { h_circlet = 0.825, h_ornate = 0.83, h_leaves = 0.805, h_tiara = 0.795, h_foxmask = 0.805, h_headband = 0.92 } -- (how wide each is inside)
--[[ o: shift (Vector3, in the limb's space), scale (number or Vector3), body (its mesh takes the
	square limb's place), flip (a torso or head piece mirrored), name, skip = { slot = true } ]]
-- an outfit's own pauldrons: off, when shoulder pads are worn over it (Hunter/BodyGear)
local function SHOULDERS(name: string): boolean
	return string.sub(name, 1, 5) == "a_sh_" or string.find(name, "_pauldron", 1, true) ~= nil or string.find(name, "_spaulder", 1, true) ~= nil
		or string.find(name, "_shoulder", 1, true) ~= nil or name == "j_bastion"
end
-- WHAT LIES UNDER ANOTHER PIECE ENDS A LITTLE LOWER. These were modelled to the very height of what goes over
-- them (the skin and a shirt's shoulders, a bell sleeve and the sleeve in it): two faces at one height flicker
-- in each other, as dark triangles on top of the sleeves and skin on the shoulders. In studs, off the top;
-- tools/avatar/body_fit.py skins finds them, tests/worn_on_body_check keeps them out.
Garb.LOWER = { body_torso = 0.03, w_sleeve_under = 0.05, ["w_jeogori.second"] = 0.02 } :: { [string]: number }
-- and what goes over another piece stands a little further out, all round: a piece, or one slot of it
Garb.OVER = {
	w_mail = 0.012, w_mantle = 0.03, w_mantle_arm = 0.02, w_belt = 0.02, w_robe_long = 0.01, w_tails_knee = 0.01, w_tails_ankle = 0.01,
	w_tabi = 0.008, low_boot = 0.01, w_hightop = 0.006, w_boot = 0.006, sable_boot = 0.006, vesper_flap = 0.02, sable_side = 0.02,
	a_shadow = 0.008, a_carrier = 0.008, ["w_collar_sailor.trim"] = 0.006, ["w_stole.trim"] = 0.008,
	["w_shirt.trim"] = 0.006, ["w_turnup.trim"] = 0.006, ["a_tasset_plate.trim"] = 0.006, ["tor_tasset.gold"] = 0.006,
	g_bear_sleeve = 0.01, a_bracer_rune = 0.008, a_claws = 0.006, a_gauntlet = 0.006, w_sash = 0.008, b_pack = 0.01, a_belt_ornate = 0.01, g_golem_leg = 0.01,
	j_belt = 0.01, j_pouch = 0.014, j_knives = 0.01, j_ring = 0.008, a_tasset_lamellar = 0.006, w_cape_rune = 0.01, ["w_cuff.trim"] = 0.004,
	["s_mon_choir.metal"] = 0.006, ["s_mon_choir.trim"] = 0.018, ["s_mon_bastion.trim"] = 0.006, ["h_headphones.dark"] = 0.006, ["a_greave_plate.second"] = 0.006,
	["tor_cuirass.gold"] = 0.005, ["s_wall_back.armor"] = 0.012, ["s_dawn_back.glow"] = 0.006, ["a_sh_layered.trim"] = 0.005,
} :: { [string]: number }
function Garb.put(ctx: any, limb: BasePart, name: string, paints: any, o: any?): { BasePart }
	local d = index()[name]
	local out: { BasePart } = {}
	if not d or ctx.padded and SHOULDERS(name) then
		return out
	end
	o = o or {}
	local body: Body = ctx.body or Garb.body(ctx.build, ctx.figure)
	local mirror = if d.limb == "torso" or d.limb == "head" then o.flip == true else limb.Name:sub(1, 4) == "Left"
	local side = if mirror then -1 else 1
	local scale, move, fem = Vector3.one, Vector3.zero, false
	if d.limb == "torso" then
		scale = if d.fit == "neck" then body.neck elseif d.fit == "stiff" then Vector3.one else body.torso
		fem = body.fem and d.fit ~= "stiff"
	elseif d.limb == "arm" then
		scale, move = body.arm, V(body.armOut, 0, 0)
	elseif d.limb == "leg" and d.fit == "skirt" then
		scale, move = body.skirt, V(body.skirtOut, 0, 0)
	elseif d.limb == "leg" then
		scale, move = body.leg, V(body.legOut, 0, 0)
	end
	if d.limb == "arm" and not o.body and not string.match(name, "^[wxb]_") and not string.find(name, "sleeve", 1, true) then
		-- (how low a suit's plates come down this arm: Garb.under)
		local top, low, far = -9, 9, 0
		for _, e in d do
			if type(e) == "table" then
				top, low, far = math.max(top, e[8] + e[11] / 2), math.min(low, e[8] - e[11] / 2), math.max(far, math.abs(e[7]) + e[10] / 2)
			end
		end
		if top > 0.8 and far > 0.68 and low > -0.3 then
			ctx.plates = ctx.plates or {}
			ctx.plates[limb.Name] = math.min(ctx.plates[limb.Name] or 9, low)
		end
	end
	local extra: Vector3 = if typeof(o.scale) == "number" then Vector3.one * o.scale else (o.scale or Vector3.one)
	if ctx.earOut and (string.sub(name, 1, 6) == "h_ear_" or name == "h_comm" or name == "w_earpiece" or name == "h_hairpin") then
		-- (a pair, one each side: out to where the hair over the ears ends)
		local outer = 0
		for _, e in d do
			if type(e) == "table" then outer = math.max(outer, math.abs(e[7]) + e[10] / 2) end
		end
		-- (an earring hangs beside the face, a little further out where long locks fall there; a radio
		-- over the ear, or, where long hair or a tail hides the ear, on the hair in front of it, where
		-- it's seen)
		local fore = (name == "h_comm" or name == "w_earpiece") and ctx.earOut > 0.95
		local out = if name == "h_ear_feather" or fore then ctx.sideOut or ctx.earOut
			elseif string.sub(name, 1, 6) == "h_ear_" then ctx.jawOut or ctx.earOut
			else ctx.earOut
		extra = V(extra.X * (out + (if name == "h_comm" or name == "w_earpiece" then 0.09 elseif name == "h_ear_feather" then 0.14 elseif (ctx.jawOut or 0) > ctx.earOut + 0.05 then 0.12 else 0.07)) / outer, extra.Y, extra.Z)
		if not fore and (ctx.jawOut or 0) < 0.66 and (ctx.shaved or string.sub(name, 1, 6) == "h_ear_") then
			-- (no lock falls there: on the head itself, which is round, back where an ear would be)
			local pin = name == "h_hairpin"
			extra = V(extra.X * (if pin then 0.86 else (math.max(0.62, ctx.earOut) + 0.075) / outer), extra.Y, extra.Z)
			o = table.clone(o)
			o.shift = (o.shift or Vector3.zero) + V(0, 0, if pin then 0.12 else 0.3)
		end
		if fore then o = table.clone(o); o.shift = (o.shift or Vector3.zero) + V(0, 0, -0.42) end
	end
	if name == "h_ribbon" and ctx.earOut and ctx.earOut < 0.75 then
		extra *= 0.84 -- (in onto a short cut)
	elseif ctx.shaved and SNUG[name] then
		-- (drawn in to the cropped sides and the brow: made for a full head of hair, it stood a tenth off them)
		local inner = SNUG[name]
		extra = V(math.clamp((ctx.earOut + (if ctx.brow then 0.03 else -0.01)) / inner, 0.7, 1), extra.Y, math.clamp((math.max(ctx.brow or 0.58, ctx.hairBack or 0.58) + 0.03) / inner, 0.7, 1.1))
	elseif name == "h_headband" and ctx.brow and ctx.brow < 0.72 and ctx.earOut < 0.72 then
		extra = V(extra.X * 0.94, extra.Y, extra.Z * 0.94) -- (tied close over rows and other flat cuts)
	end
	if name == "h_headphones" and ctx.earOut and ctx.earOut > 0.92 then
		extra = V(extra.X * math.min(1.3, ctx.earOut / 0.92), extra.Y, extra.Z) -- (over big hair)
	end
	local shift: Vector3 = o.shift or Vector3.zero
	if name == "h_ribbon" and ctx.hairBack then
		-- (its knot on the hair at the back, however far out that is)
		shift += V(0, 0, math.clamp(ctx.hairBack - 0.02 - 0.8 * extra.Z, -0.3, 0.4))
	end
	if d.limb ~= "head" then
		GarbFit.note(ctx, limb.Name, name, fem, extra, shift) -- (what's worn over it later sits on it)
	end
	for _, e in d do
		if type(e) ~= "table" then
			continue
		end
		local slot = e[1]
		local paint = paints[slot]
		if paint == nil or (o.skip and o.skip[slot]) then
			if paint == nil then paint = paints.main or Color3.new(1, 1, 1) else continue end
		end
		local color, material, reflect, clear = paint, nil, 0, nil
		if type(paint) == "table" then
			color, material, reflect = paint.color, paint.material, paint.reflect or 0
			clear = paint.clear
			if paint.glow then material = GLOW end
		elseif slot == "glow" then
			material = GLOW
		end
		local at = if fem and e[13] then 12 else 6
		local mid = V(e[at + 1], e[at + 2], e[at + 3])
		local size = V(e[at + 4], e[at + 5], e[at + 6])
		local low = Garb.LOWER[name] or Garb.LOWER[name .. "." .. slot]
		if low and mid.Y + size.Y / 2 > 0.9 then
			mid, size = V(mid.X, mid.Y - low / 2, mid.Z), V(size.X, size.Y - low, size.Z)
		end
		local over = (Garb.OVER[name] or 0) + (Garb.OVER[name .. "." .. slot] or 0)
		if over > 0 then
			size += V(over, over, over) * 2
		end
		local c = (mid * extra + shift) * scale + move
		local p = Instance.new("Part")
		p.Name = "Garb_" .. name .. "_" .. slot
		p.Size = (size * extra * scale):Max(V(0.01, 0.01, 0.01))
		if d.limb == "arm" then
			-- (hung a few degrees out, about the shoulder)
			p.CFrame = limb.CFrame * CFrame.new(move.X * side, 0.9, 0) * CFrame.Angles(0, 0, ARM_TILT * side) * CFrame.new((c.X - move.X) * side, c.Y - 0.9, c.Z)
		else
			p.CFrame = limb.CFrame * CFrame.new(c.X * side, c.Y, c.Z)
		end
		if o.turn then
			p.CFrame *= CFrame.Angles(0, 0, math.rad(o.turn) * side) -- (a brow, by the mood)
		end
		p.Color = color
		p.Material = material or CLOTH
		p.Reflectance = reflect
		p.Transparency = 1
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p:SetAttribute("GarbMesh", name .. "." .. slot .. (if mirror then "~m" else "") .. (if fem then "~f" else ""))
		p:SetAttribute("Dressed", true) -- (Hunter/MeshLibrary leaves it alone)
		p:SetAttribute("KitOnly", true)
		if o.body then
			p:SetAttribute("GarbBody", true) -- (its mesh takes the place of the square limb)
		end
		if clear then
			p:SetAttribute("GarbClear", clear)
		end
		if d.sway then
			p:SetAttribute("GarbSway", d.sway)
		end
		weld(limb, p)
		p.Parent = ctx.model
		if CollectionService then pcall(function() CollectionService:AddTag(p, Garb.TAG) end) end
		if Garb.client then
			Garb.client.adopt(p) -- (built on this client: no need to wait for the tag's signal)
		end
		table.insert(out, p)
	end
	-- (a mantle worn over a coat that has the same one: two at one place flicker in each other. The last
	-- put on is the one that's seen)
	if (not o.shift or o.shift.Magnitude < 0.002) and not o.scale and not o.turn then
		ctx.placed = ctx.placed or {}
		local k = limb.Name .. name .. (if o.flip then "~" else "")
		for _, p in ctx.placed[k] or {} do
			p:Destroy()
		end
		ctx.placed[k] = out
	end
	return out
end

-- An armband sits just under the plate that hangs over that arm (and a hair wider, over a gauntlet's edge), or
-- where it always sits when there is none -> the shift and the scale for Garb.put, or nil
function Garb.under(ctx: any, limb: BasePart, name: string): (Vector3?, Vector3?)
	local low = ctx.plates and ctx.plates[limb.Name]
	local d = index()[name]
	if not low or not d or d.limb ~= "arm" then
		return nil, nil
	end
	-- (by what goes round the arm: a little wing on it stands out beside the plate)
	local top, any = -9, -9
	for _, e in d do
		if type(e) == "table" then
			any = math.max(any, e[8] + e[11] / 2)
			if e[10] > 1 and e[12] > 1 then top = math.max(top, e[8] + e[11] / 2) end
		end
	end
	if top == -9 then top = any end
	local down = math.max(low + 0.05 - top, -0.66)
	if down >= 0 then
		return nil, nil
	end
	return V(0, down, 0), V(1.08, 1, 1.08)
end

-- ── a recipe on a rig (Hunter/GarbSets) ───────────────────────────────────────
local function hex(t: string): Color3
	return Color3.fromRGB(tonumber(t:sub(2, 3), 16) or 0, tonumber(t:sub(4, 5), 16) or 0, tonumber(t:sub(6, 7), 16) or 0)
end
local METAL = Enum.Material.SmoothPlastic
local FUR = hex("#b59e7e")
-- "top*0.8~m" -> { color, material, reflect } (see GarbSets)
function Garb.paint(ctx: any, text: any): any
	if type(text) ~= "string" then
		return text
	end
	local base, rest = string.match(text, "^([#%w_]+)(.*)$")
	local own = { top = ctx.col, trim = ctx.trim, bottom = ctx.bottomCol, armor = ctx.armorCol, back = ctx.backCol, skin = ctx.skin, hair = ctx.hairCol, fur = ctx.fur or FUR }
	local c: Color3 = own[base :: string]
	if not c then
		local fixed = GarbSets.COLORS[base]
		c = if fixed then Color3.fromRGB(fixed[1], fixed[2], fixed[3]) elseif base and base:sub(1, 1) == "#" then hex(base) else Color3.new(1, 1, 1)
	end
	if own[base :: string] and base ~= "skin" and base ~= "hair" and base ~= "fur" then
		-- (dark cloth is painted properly dark: the lighter edges keep its shape readable)
		local l = c.R * 0.3 + c.G * 0.59 + c.B * 0.11
		if l < 0.32 then
			local d = 0.6 + 0.4 * l / 0.32
			c = Color3.new(c.R * d, c.G * d, c.B * d)
		end
	end
	local k = tonumber(string.match(rest or "", "%*([%d%.]+)")) or 1
	if k ~= 1 then
		c = Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
	end
	local fx = string.match(rest or "", "~(%a)")
	if fx == "g" then
		return { color = c, glow = true }
	elseif fx == "m" then
		return { color = c, material = METAL, reflect = 0.08 }
	elseif fx == "c" then
		return { color = c, clear = 0.68, reflect = 0.15 } -- (a lens: what's behind it shows)
	end
	return { color = c }
end

local LIMBS = { torso = { "Torso" }, head = { "Head" }, arm = { "Right Arm", "Left Arm" }, leg = { "Right Leg", "Left Leg" } }
function Garb.wear(ctx: any, recipe: { any }?): { BasePart }
	local out = {}
	for _, r in recipe or {} do
		local name, paints, side = r[1], r[2] or {}, r.side
		local d = index()[name]
		if d then
			local resolved = {}
			for slot, t in paints do resolved[slot] = Garb.paint(ctx, t) end
			for _, limbName in LIMBS[d.limb] do
				local letter = limbName:sub(1, 1)
				if side == nil or #LIMBS[d.limb] == 1 or side == letter then
					-- (the trousers' own greaves and the boots': one of them, or the two would flicker in each other)
					local plain = not r.shift and not r.scale and not r.flip
					ctx.onLimb = ctx.onLimb or {}
					if plain and ctx.onLimb[limbName .. name] then continue end
					if plain then ctx.onLimb[limbName .. name] = true end
					local shift = r.shift and V(r.shift[1], r.shift[2], r.shift[3])
					for _, p in Garb.put(ctx, ctx.parts[limbName], name, resolved, { skip = r.skip, shift = shift, scale = r.scale, flip = r.flip, body = r.body }) do
						table.insert(out, p)
					end
				end
			end
		end
	end
	return out
end

-- ── one mesh's shape (the pack's data, mirrored or bent as asked) ─────────────
export type Shape = { nv: number, nt: number, pos: { Vector3 }, nrm: { Vector3 }, col: { Color3 }, tri: buffer, mirror: boolean }
local modules: { [string]: any } = {}
-- in a running game the server keeps the packed text (Hunter/PackParts asks it): "whole" is the
-- mesh's own name, without what mirrors or bends it
local PackParts = (require :: any)(script.Parent:WaitForChild("PackParts"))
local gone: boolean? = nil
local function away(): boolean
	if gone == nil then
		gone = PackParts.away(folder())
	end
	return gone == true
end
function Garb.asks(): boolean
	return away()
end
-- ask ahead for these meshes; and wait for one -> is it here?
function Garb.want(keys: { string }, level: number?)
	if not away() then
		return
	end
	for _, key in keys do
		local e = Garb.row(key)
		if e then
			PackParts.want("GarbPack", { { e[2], string.match(key, "^([^~]+)"), e[3] } }, level)
		end
	end
end
function Garb.fetch(key: string, level: number?): boolean
	if not away() then
		return true
	end
	local e = Garb.row(key)
	return e ~= nil and PackParts.text("GarbPack", e[2], string.match(key, "^([^~]+)"), e[3], level) ~= nil
end
local function textOf(key: string, modName: string): string?
	if away() then
		return PackParts.text("GarbPack", modName, key)
	end
	local data = modules[modName]
	if data == nil then
		local f = folder()
		local mod = f and f:FindFirstChild(modName)
		local ok, d = pcall(function() return (require :: any)(mod) end)
		data = if mod and ok and type(d) == "table" then d else false
		modules[modName] = data
	end
	return data and data[key] or nil
end

-- ── the hair's second colour (Looks.HAIR_TINTS) ───────────────────────────────
-- A haircut's part may carry GarbTint, "mode;RRGGBB": dyed tips, streaks and so on. Every place of a
-- haircut knows how much of a tip it is and whether its lock is one of the streaks; the rest goes by
-- where on the head it is. Its colours are then in the mesh, and the part's own colour is white.
function Garb.tintOf(text: any): (string?, Color3?)
	if type(text) ~= "string" then
		return nil, nil
	end
	local mode, c = string.match(text, "^(%a+);(%x+)$")
	return mode, if c then hex("#" .. c) else nil
end
-- 0 (its own colour) .. 1 (the second): x, y, z in the head's space, y0 and y1 the cut's ends
function Garb.tintAt(mode: string, x: number, y: number, z: number, y0: number, y1: number, tip: number, streak: number): number
	if mode == "tips" then
		return tip
	elseif mode == "streaks" then
		return streak
	elseif mode == "fade" then
		return math.clamp((y0 + (y1 - y0) * 0.62 - y) / math.max(0.1, (y1 - y0) * 0.42), 0, 1)
	elseif mode == "front" then
		return if z < -0.30 and math.abs(x) > 0.24 and y < 0.5 then 1 else 0
	elseif mode == "half" then
		return if x > 0 then 1 else 0
	elseif mode == "crown" then
		return math.clamp((y - 0.42) / 0.16, 0, 1)
	end
	return 0
end

-- a haircut: a grid of 4096 and no normals. A corner's normal is the mean of the faces round its place
-- that lean its way (by their area), so locks are round along and their ridges stay sharp.
local CREASE = 0.62
local function hairShape(e: any, text: string, mirror: boolean, tint: string?, base: Color3?, breathe: (() -> ())?): Shape
	local b = KitCodec.inflate(KitCodec.fromText(text, breathe), e[3], e[4], breathe)
	local u8 = buffer.readu8
	local nv, nt = buffer.readu32(b, 4), buffer.readu32(b, 8)
	local at = 12
	local s = if mirror then -1 else 1
	local place: { Vector3 }, paint: { Color3 } = table.create(nv), table.create(nv)
	local mode, second = Garb.tintOf(tint)
	local y0, y1 = e[8] - e[11] / 2, e[8] + e[11] / 2
	local own = base or Color3.new(1, 1, 1)
	for i = 0, nv - 1 do
		local low = u8(b, at + nv * 3 + i)
		local x = (u8(b, at + i) * 16 + low % 16) / 4095 - 0.5
		local y = (u8(b, at + nv + i) * 16 + low // 16) / 4095 - 0.5
		local z = (u8(b, at + nv * 2 + i) * 16 + u8(b, at + nv * 4 + i) % 16) / 4095 - 0.5
		place[i + 1] = V(x * s, y, z)
		local k, w = u8(b, at + nv * 5 + i) / 255, u8(b, at + nv * 6 + i)
		if mode and second then
			local c = own:Lerp(second, Garb.tintAt(mode, (e[7] + x * e[10]) * s, e[8] + y * e[11], e[9] + z * e[12], y0, y1, (w // 16) / 15, w % 2))
			paint[i + 1] = Color3.new(c.R * k, c.G * k, c.B * k)
		else
			paint[i + 1] = Color3.new(k, k, k)
		end
		if breathe and i % 256 == 0 then breathe() end
	end
	-- the triangles, their normals (as long as their area) in the cut's own size, and who's round each place
	local size = V(e[10], e[11], e[12])
	local tri = table.create(nt * 3)
	local face, way = table.create(nt), table.create(nt)
	local round: { { number } } = table.create(nv)
	local o, new = at + nv * 7, 0
	for t = 1, nt do
		for k = 1, 3 do
			local code, shift = 0, 0
			while true do
				local x = u8(b, o)
				o += 1
				code += (x % 128) * 2 ^ shift
				if x < 128 then break end
				shift += 7
			end
			local id
			if code == 0 then
				id = new
				new += 1
			else
				id = new - code
			end
			tri[#tri + 1] = id + 1
			local r = round[id + 1]
			if r then r[#r + 1] = t else round[id + 1] = { t } end
		end
		local n3 = t * 3
		local p, q, r = place[tri[n3 - 2]] * size, place[tri[n3 - 1]] * size, place[tri[n3]] * size
		local n = (q - p):Cross(r - p)
		face[t] = n
		way[t] = if n.Magnitude > 1e-12 then n.Unit else V(0, 1, 0)
		if breathe and t % 64 == 0 then breathe() end
	end
	local pos, nrm, col = table.create(nv * 2), table.create(nv * 2), table.create(nv * 2)
	local out = buffer.create(nt * 12)
	local seen: { { any } } = table.create(nv) -- (a place's normals so far, and the corner each is)
	for t = 1, nt do
		local mine = way[t]
		for k = 0, 2 do
			local id = tri[t * 3 - 2 + k]
			local sum = Vector3.zero
			for _, f in round[id] do
				if way[f]:Dot(mine) > CREASE then sum += face[f] end
			end
			local n = if sum.Magnitude > 1e-12 then sum.Unit else mine
			local list = seen[id]
			if not list then
				list = {}
				seen[id] = list
			end
			local corner = nil
			for i = 1, #list, 2 do
				if list[i]:Dot(n) > 0.9995 then
					corner = list[i + 1]
					break
				end
			end
			if not corner then
				corner = #pos + 1
				pos[corner], nrm[corner], col[corner] = place[id], n, paint[id]
				table.insert(list, n)
				table.insert(list, corner)
			end
			buffer.writeu32(out, (t - 1) * 12 + k * 4, corner - 1)
		end
		if breathe and t % 32 == 0 then breathe() end
	end
	return { nv = #pos, nt = nt, pos = pos, nrm = nrm, col = col, tri = out, mirror = mirror }
end

-- positions are in the mesh's unit box (as Hunter/KitFromData's), so a MeshPart's Size is its size
-- (tint, base: a haircut's second colour, and the colour under it)
-- (breathe: called now and then as it's read, so a client can stop for the frame)
function Garb.shape(meshKey: string, breathe: (() -> ())?, tint: string?, base: Color3?): Shape?
	local whole = string.match(meshKey, "^([^~]+)") :: string
	local name, slot = string.match(whole, "^(.-)%.(.+)$")
	local d = name and index()[name :: string]
	if not d then
		return nil
	end
	local e = nil
	for _, row in d do
		if type(row) == "table" and row[1] == slot then e = row end
	end
	local text = e and textOf(whole, e[2])
	if not e or not text then
		return nil
	end
	local mirror = string.find(meshKey, "~m", 1, true) ~= nil
	if string.sub(whole, 1, 5) == "hair_" then
		return hairShape(e, text, mirror, tint, base, breathe)
	end
	local fem = string.find(meshKey, "~f", 1, true) ~= nil and e[13] ~= nil
	local m = KitCodec.unpack(text, e[3], e[4], breathe)
	local s = if mirror then -1 else 1
	local pos, nrm, col = table.create(m.nv), table.create(m.nv), table.create(m.nv)
	for i = 0, m.nv - 1 do
		local x, y, z = KitCodec.position(m, i)
		local nx, ny, nz = KitCodec.normal(m, i)
		if fem then
			local px, py, pz = e[7] + x * e[10], e[8] + y * e[11], e[9] + z * e[12]
			local kx, kz = bend(py)
			local kx2, kz2 = bend(py + 0.02)
			-- (the normal of what's bent: the inverse of the stretch, and the lean the taper gives)
			nx, nz = nx / kx, nz / kz
			ny -= nx * px * (kx2 - kx) / 0.02 + nz * pz * (kz2 - kz) / 0.02
			local l = math.sqrt(nx * nx + ny * ny + nz * nz)
			nx, ny, nz = nx / l, ny / l, nz / l
			x, y, z = (px * kx - e[13]) / e[16], (py - e[14]) / e[17], (pz * kz - e[15]) / e[18]
		end
		pos[i + 1] = V(x * s, y, z)
		nrm[i + 1] = V(nx * s, ny, nz)
		local r, g, b = KitCodec.color(m, i)
		col[i + 1] = Color3.new(r, g, b)
		if breathe and i % 128 == 0 then breathe() end
	end
	return { nv = m.nv, nt = m.nt, pos = pos, nrm = nrm, col = col, tri = KitCodec.triangles(m), mirror = mirror }
end

-- a slot's row in the index ("a_plate.main")
function Garb.row(key: string): any
	local name, slot = string.match(key, "^(.-)%.([^~]+)")
	for _, e in (name and index()[name :: string]) or {} do
		if type(e) == "table" and e[1] == slot then
			return e
		end
	end
	return nil
end
-- a slot's mesh that a plain block can stand in for: the main cloth of a limb, or a low band
function Garb.boxy(e: any): boolean
	local sx, sy, sz = e[10], e[11], e[12]
	return (e[1] == "main" and sx > 0.85 and sz > 0.85 and sy > 0.3) or (sx > 0.9 and sz > 0.9 and sy < 0.3)
end

-- ── the client (Hunter/GarbClient): builds the meshes, near and far ───────────
Garb.most = nil :: { number }? -- (client/Graphics: how many besides you are drawn in full, and how many at mid range)
Garb.near = 60 -- (client/Graphics: how far off, in studs, a figure still wears every piece)
function Garb.startClient()
	if Garb.started or not onClient() then
		return
	end
	Garb.started = true
	local Client = (require :: any)(script.Parent:WaitForChild("GarbClient"))
	Garb.client = Client
	Client.start()
	-- (nobody is ever missing a limb, their hair or their face: a stand-in where no mesh came)
	Garb.whole = (require :: any)(script.Parent:WaitForChild("WholeBody"))
	Garb.whole.start(Client)
end

return Garb
