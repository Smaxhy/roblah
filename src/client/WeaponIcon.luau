--!strict
--[[
	A PICTURE OF EACH WEAPON'S OWN MODEL (BitLeveling), for the Gear page, the shop, the forge, the
	drops: one ImageLabel, nothing else. The picture is painted once on this client from the weapon's
	packed mesh (Hunter/WeaponPack: nothing is uploaded, no 3D parts are made), in its own colours,
	and kept: every later one of the same weapon is the same picture.

		WeaponIcon.new(parent, gearId, opts?) -> ImageLabel
			gearId: "w_<base>_<stars>[_s]+..." or a plain weapon id
			opts: size, position, anchor, order, zIndex, name (as a GuiObject's)
			The label is there at once (clear) and its picture comes a few frames later, the ones
			asked for last first (what's on screen now). It never errors: a weapon with no model, or
			a device that can't make pictures, leaves the label clear and sets Missing = true on it.
		WeaponIcon.set(label, gearId)      put another weapon's picture in it (a list's reused row)
		WeaponIcon.paint(gearId, px, rest?) -> buffer (px * px * 4, RGBA) or nil   (the painter alone)

	COST: about one weapon's mesh unpacked and painted (10-30 ms), at most BUDGET of a frame, then
	PX * PX * 4 bytes (37 KB) while it's kept; at most KEEP are, the longest unused let go first.
]]

local WeaponIcon = {}

WeaponIcon.PX = 96 -- a picture's side, in pixels
WeaponIcon.BUDGET = 0.004 -- seconds of painting a frame
WeaponIcon.KEEP = 120 -- pictures kept (4.4 MB)

local hunter: any = nil
local mods: any = nil
local function M(): any
	if mods == nil then
		mods = false
		local ok, err = pcall(function()
			local h = hunter or (game:GetService("ReplicatedStorage") :: any).LifeSim.Hunter
			mods = { Weapons = require(h.Weapons), WeaponKit = require(h.WeaponKit), KitCodec = require(h.KitCodec) }
		end)
		if not ok then
			warn("[BitLeveling] weapon pictures: " .. tostring(err))
		end
	end
	return mods or nil
end
-- (tests: where the Hunter modules are)
function WeaponIcon.use(h: any)
	hunter, mods = h, nil
end

local function weaponOf(gearId: string): (any, boolean, number)
	local m = M()
	if not m then
		return nil, false, 1
	end
	local base, stars, shiny = m.Weapons.parse(gearId)
	return m.Weapons.byId[base or gearId], shiny == true, stars or 1
end

-- ── the painter ─────────────────────────────────────────────────────────────
type V3 = { number }
-- how a design is laid on the picture: rows are picture right, picture up, toward the eye
local SLANT: { V3 } = { { 0, 0.8, -0.6 }, { 0, 0.6, 0.8 }, { 1, 0, 0 } } -- (corner to corner, its flat side to you)
local FACE: { V3 } = { { 0, 0, -1 }, { 0, 1, 0 }, { 1, 0, 0 } }
local FRONT: { V3 } = { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } }
local BOW: { V3 } = { { 0, 0.94, -0.34 }, { 0, 0.34, 0.94 }, { 1, 0, 0 } }
-- (what hangs has its far end down)
local HANG: { V3 } = { { 0, 0, 1 }, { 0, -1, 0 }, { 1, 0, 0 } }
local HANG_FRONT: { V3 } = { { -1, 0, 0 }, { 0, -1, 0 }, { 0, 0, 1 } }
local function mul(a: { V3 }, b: { V3 }): { V3 }
	local out = {}
	for i = 1, 3 do
		out[i] = { 0, 0, 0 }
		for j = 1, 3 do
			out[i][j] = a[i][1] * b[1][j] + a[i][2] * b[2][j] + a[i][3] * b[3][j]
		end
	end
	return out
end
local function turned(az: number, el: number): { V3 }
	local a, e = math.rad(az), math.rad(el)
	local ry = { { math.cos(a), 0, -math.sin(a) }, { 0, 1, 0 }, { math.sin(a), 0, math.cos(a) } }
	local rx = { { 1, 0, 0 }, { 0, math.cos(e), -math.sin(e) }, { 0, math.sin(e), math.cos(e) } }
	return mul(rx, ry)
end
local LOOK = turned(-22, 10)
local KEY = { -0.424, 0.626, 0.666 }

local function viewOf(d: any, tag: string): { V3 }
	local fists = d.hold == "worn" or d.hold == "shieldfist"
	local base = SLANT
	if tag == "L" and string.sub(d.hold, 1, 6) == "shield" then
		base = FACE
	elseif d.hold == "hang" then
		base = if d.view == "front" then HANG_FRONT else HANG
	elseif d.view == "front" or fists then
		base = FRONT
	elseif d.view == "face" or d.view == "faceup" then
		base = FACE
	elseif d.hold == "bow" then
		base = BOW
	end
	return mul(LOOK, base)
end

-- (rest: called between pieces and every few hundred triangles)
function WeaponIcon.paint(gearId: string, px: number, rest: (() -> ())?): buffer?
	local m = M()
	local w, shiny, stars = weaponOf(gearId)
	local d = m and w and m.WeaponKit.of(w)
	if not d then
		return nil
	end
	local breathe = rest or function() end
	local function rgb(c: any): Color3
		return Color3.fromRGB(c[1], c[2], c[3])
	end
	local ctx = { colors = { blade = rgb(w.c[1]), grip = rgb(w.c[2]), trim = if shiny then Color3.fromRGB(255, 214, 110) else rgb(w.c[3]), glow = rgb(w.c[4]) } }
	local lit = shiny or stars >= 2 or w.kit or (w.grade or 1) >= 5 or m.WeaponKit.LIT[d.hold]

	-- the pieces, turned to the picture: each arm's apart (a shield, a second fist)
	local groups: { any } = {}
	local byArm: { [string]: any } = {}
	local rows = m.KitCodec.arms()
	local need = {}
	for _, piece in d.meshes do
		table.insert(need, rows[piece.lite or piece.mesh])
	end
	m.KitCodec.wantArms(need, "YOU")
	for _, piece in d.meshes do
		local row = rows[piece.lite or piece.mesh]
		if not row then
			continue
		end
		local g = byArm[piece.arm]
		if not g then
			g = { arm = piece.arm, view = viewOf(d, piece.arm), pieces = {}, lo = { math.huge, math.huge }, hi = { -math.huge, -math.huge } }
			byArm[piece.arm] = g
			table.insert(groups, g)
		end
		local mesh = m.KitCodec.load(row, rest)
		breathe()
		local V = g.view
		local s, at = piece.size, piece.at
		local xs, ys, zs = table.create(mesh.nv), table.create(mesh.nv), table.create(mesh.nv)
		-- (a pole is mostly shaft: its picture is its head's)
		local floor = -math.huge
		if (d.hold == "pole" or d.hold == "maul" or d.hold == "shieldpole") and piece.arm == "R" and d.tip + d.tail > 3.6 then
			floor = d.tip - 2.5
		end
		for i = 0, mesh.nv - 1 do
			local x, y, z = m.KitCodec.position(mesh, i)
			x, y, z = x * s.X + at[1], y * s.Y + at[2], z * s.Z + at[3]
			local X, Y, Z = V[1][1] * x + V[1][2] * y + V[1][3] * z, V[2][1] * x + V[2][2] * y + V[2][3] * z, V[3][1] * x + V[3][2] * y + V[3][3] * z
			xs[i + 1], ys[i + 1], zs[i + 1] = X, Y, Z
			if y >= floor then
				g.lo[1], g.lo[2] = math.min(g.lo[1], X), math.min(g.lo[2], Y)
				g.hi[1], g.hi[2] = math.max(g.hi[1], X), math.max(g.hi[2], Y)
			end
		end
		local neon = piece.material == "Neon" and lit
		table.insert(g.pieces, { mesh = mesh, x = xs, y = ys, z = zs, colour = m.WeaponKit.colourOf(ctx, piece.colour), neon = neon })
		breathe()
	end
	if #groups == 0 then
		return nil
	end

	-- where each goes: one fills the picture; two share it, the left arm's up and behind
	local SS = 2
	local W = px * SS
	local depth = buffer.create(W * W * 4)
	local colour = buffer.create(W * W * 4) -- (r, g, b, 255 where there's something)
	buffer.fill(depth, 0, 0)
	for _, g in groups do
		local box = { 0.04, 0.04, 0.92 } -- (left, bottom, side: shares of the picture)
		if #groups > 1 then
			box = if g.arm == "L" then { 0.03, 0.36, 0.6 } else { 0.35, 0.03, 0.62 }
			if string.sub(d.hold, 1, 6) == "shield" and d.hold ~= "shieldfist" then
				box = if g.arm == "L" then { 0.03, 0.24, 0.72 } else { 0.36, 0.03, 0.62 }
			end
		end
		local span = math.max(g.hi[1] - g.lo[1], g.hi[2] - g.lo[2], 0.05)
		local k = box[3] * W / span
		local ox = (box[1] + box[3] / 2) * W - (g.lo[1] + g.hi[1]) / 2 * k
		local oy = W - (box[2] + box[3] / 2) * W + (g.lo[2] + g.hi[2]) / 2 * k
		local near = if g.arm == "L" then 1 else 40 -- (the right arm's in front)
		for _, p in g.pieces do
			local mesh = p.mesh
			local tb = m.KitCodec.triangles(mesh)
			local tones, which = m.KitCodec.paint(mesh)
			local cr, cg, cb = p.colour.R, p.colour.G, p.colour.B
			local xs, ys, zs = p.x, p.y, p.z
			for t = 0, mesh.nt - 1 do
				if t % 200 == 199 then
					breathe()
				end
				local a, b, c = buffer.readu32(tb, t * 12) + 1, buffer.readu32(tb, t * 12 + 4) + 1, buffer.readu32(tb, t * 12 + 8) + 1
				local ax, ay, az = xs[a], ys[a], zs[a]
				local ux, uy, uz = xs[b] - ax, ys[b] - ay, zs[b] - az
				local vx, vy, vz = xs[c] - ax, ys[c] - ay, zs[c] - az
				local nz = ux * vy - uy * vx
				if nz <= 1e-9 then
					continue
				end
				local nx, ny = uy * vz - uz * vy, uz * vx - ux * vz
				local l = math.sqrt(nx * nx + ny * ny + nz * nz)
				-- its colour: the paint, the light on it
				local tone = tones and which and tones[buffer.readu8(which, t) + 1]
				local tr, tg, tbl = 1, 1, 1
				if tone then
					tr, tg, tbl = tone[1] / 255, tone[2] / 255, tone[3] / 255
				end
				local shade, add
				if p.neon then
					shade, add = 1.12, 0.06
				else
					local lamp = math.max(0, (nx * KEY[1] + ny * KEY[2] + nz * KEY[3]) / l)
					shade = 0.66 + 0.1 * ny / l + 0.5 * lamp
					add = 0.16 * lamp ^ 12
				end
				local r = math.clamp((cr * tr * shade + add) * 255, 0, 255) // 1
				local gg = math.clamp((cg * tg * shade + add) * 255, 0, 255) // 1
				local bb = math.clamp((cb * tbl * shade + add) * 255, 0, 255) // 1
				local pack = r + gg * 256 + bb * 65536 + 4278190080
				-- its pixels
				local X1, Y1 = ox + ax * k, oy - ay * k
				local X2, Y2 = ox + xs[b] * k, oy - ys[b] * k
				local X3, Y3 = ox + xs[c] * k, oy - ys[c] * k
				local D = (X2 - X1) * (Y3 - Y1) - (X3 - X1) * (Y2 - Y1)
				if math.abs(D) < 1e-6 then
					continue
				end
				local y0, y1 = math.max(0, math.floor(math.min(Y1, Y2, Y3))), math.min(W - 1, math.ceil(math.max(Y1, Y2, Y3)))
				local x0, x1 = math.max(0, math.floor(math.min(X1, X2, X3))), math.min(W - 1, math.ceil(math.max(X1, X2, X3)))
				local du, dv = (Y3 - Y1) / D, -(Y2 - Y1) / D
				for y = y0, y1 do
					local py = y + 0.5 - Y1
					local px0 = x0 + 0.5 - X1
					local u = (px0 * (Y3 - Y1) - (X3 - X1) * py) / D
					local v = ((X2 - X1) * py - px0 * (Y2 - Y1)) / D
					local row = y * W
					for x = x0, x1 do
						if u >= -1e-4 and v >= -1e-4 and u + v <= 1.0001 then
							local z = az + u * uz + v * vz + near
							local o = (row + x) * 4
							if z > buffer.readf32(depth, o) then
								buffer.writef32(depth, o, z)
								buffer.writeu32(colour, o, pack)
							end
						end
						u += du
						v += dv
					end
				end
			end
			breathe()
		end
	end

	-- down to size: each pixel the mean of four, then a dark line round the whole
	local out = buffer.create(px * px * 4)
	local cover = buffer.create((px + 2) * (px + 2)) -- (how many of its four are drawn, a clear border round)
	local U8 = buffer.readu8
	for y = 0, px - 1 do
		local at = y * px * 4
		local o = y * 2 * W * 4
		local c = (y + 1) * (px + 2) + 1
		for _ = 1, px do
			-- (the four, two at a time; a clear one is 0 all through)
			local o2 = o + W * 4
			if buffer.readu32(colour, o) + buffer.readu32(colour, o + 4) + buffer.readu32(colour, o2) + buffer.readu32(colour, o2 + 4) > 0 then
				local n = (U8(colour, o + 3) + U8(colour, o + 7) + U8(colour, o2 + 3) + U8(colour, o2 + 7)) // 255
				local r = U8(colour, o) + U8(colour, o + 4) + U8(colour, o2) + U8(colour, o2 + 4)
				local g = U8(colour, o + 1) + U8(colour, o + 5) + U8(colour, o2 + 1) + U8(colour, o2 + 5)
				local b = U8(colour, o + 2) + U8(colour, o + 6) + U8(colour, o2 + 2) + U8(colour, o2 + 6)
				-- (its share of the dark line, where the four aren't all drawn)
				local s = 4 - n
				buffer.writeu32(out, at, (r + 14 * s) // 4 + (g + 15 * s) // 4 * 256 + (b + 24 * s) // 4 * 65536 + (n * 255 + s * 215) // 4 * 16777216)
				buffer.writeu8(cover, c, 1)
			end
			at += 4
			o += 8
			c += 1
		end
		if y % 24 == 23 then
			breathe()
		end
	end
	local line = 14 + 15 * 256 + 24 * 65536 + 205 * 16777216
	local soft = 14 + 15 * 256 + 24 * 65536 + 120 * 16777216
	for y = 0, px - 1 do
		local c = (y + 1) * (px + 2) + 1
		for x = 0, px - 1 do
			if U8(cover, c) == 0 then
				if U8(cover, c - 1) + U8(cover, c + 1) + U8(cover, c - px - 2) + U8(cover, c + px + 2) > 0 then
					buffer.writeu32(out, (y * px + x) * 4, line)
				elseif U8(cover, c - px - 3) + U8(cover, c - px - 1) + U8(cover, c + px + 1) + U8(cover, c + px + 3) > 0 then
					buffer.writeu32(out, (y * px + x) * 4, soft)
				end
			end
			c += 1
		end
		if y % 24 == 23 then
			breathe()
		end
	end
	return out
end

-- ── the pictures kept, and the labels that show them ────────────────────────
local kept: { [string]: any } = {} -- key -> { content, image, used, failed }
local labels: { [any]: string } = {} -- label -> the key it wants (until the label is destroyed)
local waiting: { any } = {} -- { key, id }: the last is painted first
local asked: { [string]: boolean } = {}
local busy, off = false, false

local function keyOf(gearId: string): string?
	local w, shiny, stars = weaponOf(gearId)
	return if w then w.id .. (if shiny then "_s" elseif stars >= 2 then "_lit" else "") else nil
end
local function put(label: any, k: any)
	if k.failed then
		label:SetAttribute("Missing", true)
		return
	end
	k.used = os.clock()
	label.ImageContent = k.content
	label.ImageTransparency = 0
end
local function trim()
	local n = 0
	for _, k in kept do
		if k.image then
			n += 1
		end
	end
	if n <= WeaponIcon.KEEP then
		return
	end
	local shown = {}
	for label, key in labels do
		if (label :: any):IsDescendantOf(game) then
			shown[key] = true
		end
	end
	local idle = {}
	for key, k in kept do
		if k.image and not shown[key] then
			table.insert(idle, key)
		end
	end
	table.sort(idle, function(a, b)
		return kept[a].used < kept[b].used
	end)
	for i = 1, math.min(#idle, n - WeaponIcon.KEEP) do
		local k = kept[idle[i]]
		kept[idle[i]] = nil
		pcall(function()
			k.image:Destroy()
		end)
	end
end
-- (lost: its data didn't come, so it's asked for again when somebody shows it 15 s on)
local function fail(key: string, lost: boolean?)
	kept[key] = { failed = true, used = os.clock(), lost = lost }
	for label, want in labels do
		if want == key then
			put(label, kept[key])
		end
	end
end
local function run()
	if busy then
		return
	end
	busy = true
	task.spawn(function()
		task.wait()
		local start = os.clock()
		local function rest()
			if os.clock() - start > WeaponIcon.BUDGET then
				task.wait()
				start = os.clock()
			end
		end
		while #waiting > 0 do
			local job = table.remove(waiting) :: any
			asked[job.key] = nil
			-- (nobody's waiting for it any more: a page turned past)
			local wanted = false
			for _, want in labels do
				wanted = wanted or want == job.key
			end
			if not wanted or kept[job.key] then
				continue
			end
			if off then
				fail(job.key)
				continue
			end
			local px = WeaponIcon.PX
			local ok, pixels = pcall(WeaponIcon.paint, job.id, px, rest)
			if not ok then
				warn("[BitLeveling] a weapon's picture (" .. job.key .. "): " .. tostring(pixels))
			end
			if not ok or not pixels then
				fail(job.key, not ok and string.find(tostring(pixels), "no packed data", 1, true) ~= nil)
				continue
			end
			local made, image = pcall(function()
				local img = (game:GetService("AssetService") :: any):CreateEditableImage({ Size = Vector2.new(px, px) })
				img:WritePixelsBuffer(Vector2.zero, Vector2.new(px, px), pixels)
				return img
			end)
			if not made or image == nil then
				-- (not allowed here, or no memory left for them: the callers show what they did before)
				off = true
				warn("[BitLeveling] weapon pictures are off here: " .. tostring(image))
				fail(job.key)
				continue
			end
			local k = { image = image, content = (Content :: any).fromObject(image), used = os.clock() }
			kept[job.key] = k
			for label, want in labels do
				if want == job.key then
					put(label, k)
				end
			end
			trim()
			rest()
		end
		busy = false
	end)
end

function WeaponIcon.set(label: ImageLabel, gearId: string)
	local key = keyOf(gearId)
	label:SetAttribute("Missing", if key then nil else true)
	if not key then
		label.ImageTransparency = 1
		return
	end
	if labels[label] == nil then
		label.Destroying:Once(function()
			labels[label] = nil
		end)
	end
	labels[label] = key
	local k = kept[key]
	if k and k.lost and os.clock() - k.used > 15 then
		kept[key], k = nil, nil
	end
	if k then
		put(label, k)
		return
	end
	label.ImageTransparency = 1
	if not asked[key] then
		asked[key] = true
		table.insert(waiting, { key = key, id = gearId })
	end
	run()
end

function WeaponIcon.new(parent: Instance?, gearId: string, opts: any?): ImageLabel
	opts = opts or {}
	local label = Instance.new("ImageLabel")
	label.Name = opts.name or "WeaponIcon"
	label.BackgroundTransparency = 1
	label.ImageTransparency = 1
	label.ScaleType = Enum.ScaleType.Fit
	label.Size = opts.size or UDim2.fromOffset(64, 64)
	label.Position = opts.position or UDim2.new()
	label.AnchorPoint = opts.anchor or Vector2.zero
	label.LayoutOrder = opts.order or 0
	label.ZIndex = opts.zIndex or 1
	label.Parent = parent
	WeaponIcon.set(label, gearId)
	return label
end

-- (tests) how many are kept, waiting
function WeaponIcon.stats(): any
	local n = 0
	for _, k in kept do
		n += if k.image then 1 else 0
	end
	return { kept = n, waiting = #waiting, off = off }
end

return WeaponIcon
