--!optimize 2
--[[
	THE MONSTERS' OWN MODELS (BitLeveling). tools/blender/mk_*.py models every kind, boss and mount
	and packs them into Hunter/MonsterPack: what each is made of (Designs) and the meshes it needs.

	ON THE SERVER a monster is its joints (the Motor6Ds client/MonsterAnim turns) and about twenty plain
	blocks shaped like it: what a client shows far off, where a place may not build meshes, and until
	the meshes are there. Hunter/Monsters.build and Hunter/BossLooks.apply come here when the kind or the
	boss has a design:
		MonsterKit.has(id)                   -- is there a design of this name?
		MonsterKit.forBoss(bossId)           -- the design a boss wears (tb_colosseum_c: tb_colosseum's)
		MonsterKit.body(model, id, s, cf)    -- the root and the body, at size s, its ground's middle at cf
		MonsterKit.rebody(model, id, rank)   -- a boss's own body in place of its kind's

	ON A CLIENT nobody sees those blocks: from the moment it comes into view a monster is its meshes, or
	a few dozen of Roblox's own shapes fitted to them (Hunter/MonsterSolids), where a place may not build
	meshes, while they are being made, and far off. Hunter/MeshLibrary.dress (client/KitDresser, the
	menus' stages) comes here for a model with the attribute MonsterDesign:
		MonsterKit.meet(model, part, near)   -- it (or one more of its parts) has just come into view
		MonsterKit.dress(model)              -- its meshes; builds them the first time a kind is seen, a few
		                                        milliseconds a frame: until then, and without them, its shapes
		MonsterKit.far(model)                -- as it is from afar: the fewest of its shapes that still make it out
		MonsterKit.strip(model)              -- its blocks (before its body or colours are changed)
	Everything of one joint is one mesh, painted, however many pieces it was packed in; what glows is
	another. A boss's design may have pieces that come off or appear once it is badly hurt (the model's
	Enraged, or Phase 2 and up). A body of three looks (the model's SysForm: "calm", "combat", "broken") says by the
	same number which of them a piece belongs to (LOOKS).
]]

local MonsterKit = {}

MonsterKit.REACH = 125 -- studs: an ordinary monster wears its meshes within this, its far shapes beyond
MonsterKit.REACH_PHONE = 80
MonsterKit.REACH_MONARCH = 3000 -- the invasion's four, forty studs tall and one at a time: always in full
MonsterKit.SHAPES = 80 -- of Roblox's own shapes, laid a frame (on a weak device: half)
MonsterKit.weak = false -- (a weak device: client/KitDresser says so)
-- how many ordinary monsters wear their meshes at once, the nearest first, and within how many studs,
-- on a graphics level (client/KitDresser's LITE_FROM and FULL_UNITS); a boss always does
MonsterKit.LOW = { 5, 55 }
function MonsterKit.full(liteFrom: number, fullUnits: number): (number, number)
	if liteFrom <= 0 then
		return MonsterKit.LOW[1], MonsterKit.LOW[2]
	end
	return math.max(fullUnits * 2, 6), math.max(liteFrom, 90) -- (the others wear the same body on fewer joints: MonsterKit.weave)
end
MonsterKit.SLICE = 0.003 -- seconds of unpacking a frame
MonsterKit.NO_DATA = 61 -- seconds before a kind whose data didn't come is asked for again
MonsterKit.RETRY = 20 -- seconds before a kind whose meshes couldn't be made is tried again
MonsterKit.KEEP = 100 -- kinds whose finished meshes are kept for the next one (the oldest go first)

local V3 = Vector3.new
local readu8, readu16, readi16, readf32 = buffer.readu8, buffer.readu16, buffer.readi16, buffer.readf32

-- ── the pack ─────────────────────────────────────────────────────────────────
local function sibling(name: string): any
	local ok, m = pcall(function()
		local i = script.Parent:FindFirstChild(name)
		return i and require(i)
	end)
	return if ok then m else nil
end
local Purse: any = sibling("FramePurse") -- (what is built at once shares a frame)
-- the packs: the game's own monsters, and what came later in files of its own (tools/blender/mk_carnival.py)
MonsterKit.PACKS = { "MonsterPack", "CarnivalPack", "LavaPack" }
local function packFolder(name: string?): any
	local ok, f = pcall(function()
		return script.Parent:FindFirstChild(name or "MonsterPack")
	end)
	return if ok then f else nil
end

-- one of its modules (a client may be asked before all of the place has come down: it waits for it)
local function moduleOf(name: string, of: string?): any
	local f = packFolder(of)
	local m = f and f:FindFirstChild(name)
	if f and not m then
		pcall(function()
			m = f:WaitForChild(name, 30)
		end)
	end
	return m
end

local index: any = nil -- (false: not here; asked for again, twice a second)
local askAt, moreAt = 0, 0
local rows: { any } = {} -- every pack's meshes, one list: { module, packed bytes, unpacked, corners, faces, its pack, its number there }
local texts: any = nil
local opened: { [string]: any } = {}
local function words(s: string): { string }
	local out = {}
	for w in string.gmatch(s, "%S+") do
		table.insert(out, w)
	end
	return out
end
-- one pack's index and designs. nil: some of it is still on its way (or it isn't here at all)
local function open(name: string): any
	local f = packFolder(name)
	local ok, own = pcall(function()
		return f and require(f)
	end)
	if f and not ok then
		opened[name] = false -- (it is here and it is broken: no use asking again)
		return nil
	end
	if not (ok and type(own) == "table" and own.format == 2) then
		return nil
	end
	local books = {}
	for n = 1, own.designs or 1 do
		local book = f:FindFirstChild(if own.designs then string.format("Designs%02d", n) else "Designs")
		if not book then
			return nil
		end
		table.insert(books, book)
	end
	local ix = { slots = words(own.slots), joints = words(own.joints), points = words(own.points), modules = own.modules, base = #rows }
	local i, m = 0, 1
	for line in string.gmatch(own.meshes, "[^;]+") do
		i += 1
		while own.modules[m + 1] and own.modules[m + 1][2] <= i do
			m += 1
		end
		local a, b, c, d = string.match(line, "(%d+),(%d+),(%d+),(%d+)")
		rows[ix.base + i] = { own.modules[m][1], tonumber(a), tonumber(b), tonumber(c), tonumber(d), name, i }
	end
	texts = texts or {}
	for _, book in books do
		local okD, D = pcall(require, book)
		if okD and type(D) == "table" then
			for id, row in D do
				texts[id] = { row[1], row[2], row[3], ix }
			end
		end
	end
	opened[name] = ix
	return ix
end
local function pack(): any
	if index == nil or index == false and os.clock() >= askAt then
		index = false
		askAt = os.clock() + 0.5
		index = open(MonsterKit.PACKS[1]) or false
		if opened[MonsterKit.PACKS[1]] == false then
			askAt = math.huge
		end
	end
	-- (what came later is looked for until it is here: nothing waits for it)
	if index and moreAt < math.huge and os.clock() >= moreAt then
		moreAt = math.huge
		for k = 2, #MonsterKit.PACKS do
			local name = MonsterKit.PACKS[k]
			if opened[name] == nil and open(name) == nil and opened[name] == nil then
				moreAt = os.clock() + 0.5
			end
		end
	end
	return index or nil
end

function MonsterKit.has(id: string?): boolean
	return id ~= nil and pack() ~= nil and texts[string.match(id, "^[^#]+") or ""] ~= nil
end
function MonsterKit.ids(): { string }
	local out = {}
	if pack() then
		for id in texts do
			table.insert(out, id)
		end
		table.sort(out)
	end
	return out
end
-- a boss: its own, or the one it shares with itself at other Gate ranks
function MonsterKit.forBoss(bossId: string?): string?
	if not bossId then
		return nil
	end
	-- (a boss whose id is a kind's as well, "hollow_king": its own is "boss_hollow_king")
	if MonsterKit.has("boss_" .. bossId) then
		return "boss_" .. bossId
	end
	if MonsterKit.has(bossId) then
		return bossId
	end
	local one = string.match(bossId, "^(.+)_%l$")
	return if one and MonsterKit.has(one) then one else nil
end

-- ── A KIND IN A BOSS'S COLOURS ──
-- A boss with no model of its own (the keeper of a break, any kind) is its kind in other colours. Its
-- blocks are recoloured where they stand (Hunter/BossLooks); its meshes are painted, so they are made
-- once more: the design "goblin#608246>a02020,..." is the goblin's with every shade of the one colour
-- the same shade of the other. What is bone, steel, wood or shadow stays what it is.
local PLAIN = { bone = true, metal = true, metal2 = true, iron = true, dark = true, claw = true, wood = true, wood2 = true, leather = true, gum = true, edge = true, white = true, rope = true, moss = true, leaf = true }
local BODY = { "skin", "stone", "ice", "paper", "gel", "shell", "brass", "mask", "cloth" }
local function rgbOf(h: string): { number }
	local n = tonumber(h, 16) or 0
	return { n // 65536, n // 256 % 256, n % 256 }
end
-- ── ONE THAT GOT UP AGAIN ── (server/HunterLive/Risen: its MonsterTint is "risen")
-- Whatever it was, it is dark as wet slate now, with enough of its own color left to know it by: its belt, its rust and its
-- gold are still told apart. Its bones, horns and teeth stay pale; and what looked or shone has the light of a grave
-- lantern in it (Hunter/Graves.COLOR): its eyes and its cracks. Whatever shone over a big piece of it only smoulders
-- (EMBER, no light of its own): a head or two blades of pure light were a blob you couldn't make a body out of.
local LIT = { eye = true, eyes = true, glow = true, flame = true, flame2 = true, rune = true, shine = true, lamp = true, moon = true, sun = true, gem_ = true, ruby = true, bolt = true }
local PALE = { bone = true, claw = true, horn = true, horn2 = true, beak = true, hoof = true, mask = true, pearl = true, white = true }
MonsterKit.GRAVE = { 62, 222, 176 }
MonsterKit.EMBER = { 44, 132, 108 }
-- what of it shows more than this from its broad side (square studs; of a tall one, this share of its height squared) smoulders
MonsterKit.SPARK = { 0.12, 0.0016 }
function MonsterKit.smoulders(size: Vector3, tall: number?): boolean
	local a, b, c = size.X, size.Y, size.Z
	return math.max(a * b, b * c, a * c) > math.max(MonsterKit.SPARK[1], MonsterKit.SPARK[2] * (tall or 1) ^ 2)
end
-- what a big shining piece wears instead of light: a risen one's the ember; anybody's that is as good as white its own
-- colour a shade deeper (a pure white head with bloom on it was a hole in the picture). nil: let it shine
function MonsterKit.calm(c: Color3, size: Vector3, tall: number?, risen: boolean?): Color3?
	if not MonsterKit.smoulders(size, tall) then
		return nil
	elseif risen then
		local e = MonsterKit.EMBER
		return Color3.fromRGB(e[1], e[2], e[3])
	elseif math.min(c.R, c.G, c.B) > 0.6 then
		return Color3.new(c.R * 0.93, c.G * 0.95, c.B * 0.98)
	end
	return nil
end
function MonsterKit.risen(c: { number }, name: string?): { number }
	if name and LIT[name] then
		return MonsterKit.GRAVE -- (small ones shine; `calm` lets the big ones smoulder)
	end
	local l = math.clamp((c[1] * 0.3 + c[2] * 0.55 + c[3] * 0.15) / 255, 0, 1)
	local to = if name and PALE[name] then { 104 + 118 * l, 108 + 106 * l, 96 + 90 * l } else { 14 + 84 * l, 24 + 112 * l, 28 + 106 * l }
	local own = if name and PALE[name] then 0.2 else 0.32
	local out = {}
	for k = 1, 3 do
		out[k] = math.floor(to[k] * (1 - own) + c[k] * own + 0.5)
	end
	return out
end
local function tinted(d: any, id: string, tint: string, names: { string }): any
	if tint == "risen" then
		local up = table.clone(d)
		up.id, up.groups, up.colours, up.risen = id, nil, {}, MonsterKit.risen
		for s, c in d.colours do
			up.colours[s] = MonsterKit.risen(c, names[s + 1])
		end
		return up
	end
	local maps = {}
	for from, to in string.gmatch(tint, "(%x+)>(%x+)") do
		table.insert(maps, { rgbOf(from), rgbOf(to), 0 })
	end
	local out = table.clone(d)
	out.id, out.groups, out.colours = id, nil, table.clone(d.colours)
	local function put(s: number, m: any, f: number)
		local c = {}
		for k = 1, 3 do
			c[k] = math.clamp(math.floor(m[2][k] * f + 0.5), 0, 255)
		end
		out.colours[s] = c
		m[3] += 1
	end
	for s, c in d.colours do
		if PLAIN[names[s + 1]] then
			continue
		end
		local best, off, by = nil, 0.2, 1
		for _, m in maps do
			local a = m[1]
			local aa = math.max(1, a[1] * a[1] + a[2] * a[2] + a[3] * a[3])
			local f = (a[1] * c[1] + a[2] * c[2] + a[3] * c[3]) / aa
			local r, all = 0, 1
			for k = 1, 3 do
				r += (c[k] - a[k] * f) ^ 2
				all += c[k] * c[k]
			end
			r = math.sqrt(r / all)
			if r < off and f > 0.35 and f < 2 then
				best, off, by = m, r, f
			end
		end
		if best then
			put(s, best, by)
		end
	end
	-- (a body painted in none of its kind's colours still turns the boss's)
	if maps[1] and maps[1][3] == 0 then
		for _, n in BODY do
			local s = (table.find(names, n) or 0) - 1
			if out.colours[s] then
				put(s, maps[1], 1)
				break
			end
		end
	end
	return out
end
-- which design a model wears: its own, in the colours its look gave it
function MonsterKit.keyOf(model: Instance): string?
	local id = model:GetAttribute("MonsterDesign")
	local tint = model:GetAttribute("MonsterTint")
	return if type(id) == "string" and type(tint) == "string" and tint ~= "" then id .. "#" .. tint else id
end

local SHAPE = { "Block", "Ball", "Cylinder", "Wedge" }
local designs: { [string]: any } = {}
-- a design, read once (all in studs at the kind's size 1, the ground's middle the origin)
function MonsterKit.design(id: string): any
	local d = designs[id]
	if d then
		return d
	end
	local here = pack()
	local one, tint = string.match(id, "^([^#]+)#(.+)$")
	if one then
		d = here and MonsterKit.design(one)
		if d then
			d = tinted(d, id, tint :: string, d.names)
			designs[id] = d
		end
		return d
	end
	local row = here and texts[id]
	if not row then
		return nil
	end
	local ix = row[4]
	local Codec = sibling("KitCodec")
	local b = Codec.inflate(Codec.fromText(row[3]), row[1], row[2])
	local o = 0
	local function u8(): number
		o += 1
		return readu8(b, o - 1)
	end
	local function i16(): number
		o += 2
		return readi16(b, o - 2) / 1000
	end
	local function u16(): number
		o += 2
		return readu16(b, o - 2) / 1000
	end
	local function at3(): Vector3
		local x, y, z = i16(), i16(), i16()
		return V3(x, y, z)
	end
	local function size3(): Vector3
		local x, y, z = u16(), u16(), u16()
		return V3(x, y, z)
	end
	d = { id = id, names = ix.slots } -- (names: what each colour is called)
	d.rootY = i16()
	d.root = size3()
	d.hip = i16()
	d.rootZ = i16()
	d.was = u16() -- (its root's height before it was fitted to the body: client/ColossusAnim's stud)
	d.joints = {}
	for k = 1, u8() do
		local name, parent = u8(), u8()
		d.joints[k] = { name = ix.joints[name + 1], parent = parent, at = at3() }
	end
	d.colours = {}
	for _ = 1, u8() do
		local s = u8()
		local r, g, bl = u8(), u8(), u8()
		d.colours[s] = { r, g, bl }
	end
	d.meshes = {}
	for k = 1, u8() do
		local m = readu16(b, o)
		o += 2
		local j, w, s, rp = u8(), u8(), u8(), u8()
		d.meshes[k] = { mesh = ix.base + m // 2, mirror = m % 2 == 1, joint = j, what = w % 16, clear = (w // 16) / 15, slot = s, rank = rp // 16, phase = rp % 16, at = at3(), size = size3() }
	end
	d.blocks = {}
	for k = 1, u8() do
		local j, s, t, sh, rp = u8(), u8(), u8(), u8(), u8()
		local c, z = at3(), size3()
		local x, y, zz = readi16(b, o) / 10000, readi16(b, o + 2) / 10000, readi16(b, o + 4) / 10000
		o += 6
		d.blocks[k] = { joint = j, slot = s, tone = t / 126, shape = SHAPE[sh % 4 + 1], what = (sh // 4) % 4, own = sh // 16 == 1, rank = rp // 16, phase = rp % 16, size = z,
			cf = CFrame.new(c) * CFrame.fromEulerAnglesYXZ(x, y, zz) }
	end
	d.points = {}
	for _ = 1, u8() do
		local n, j = u8(), u8()
		d.points[ix.points[n + 1]] = { joint = j, at = at3() }
	end
	-- (where each joint's own part rests: what its meshes are held to)
	for _, x in d.blocks do
		if x.own then
			d.joints[x.joint].rest = x.cf
		end
	end
	designs[id] = d
	return d
end

-- the colour of a slot at a tone: darker toward a cool shade, lighter toward a warm white
local function shade(c: { number }, t: number): (number, number, number)
	local r, g, b = c[1] / 255, c[2] / 255, c[3] / 255
	if t <= 1 then
		local k = 1 - t
		r, g, b = r * (1 - 1.08 * k), g * (1 - 1.04 * k), b * (1 - 0.90 * k)
	else
		local k = math.min(1, (t - 1) * 1.15)
		r, g, b = r + (1 - r) * k, g + (0.98 - g) * k, b + (0.92 - b) * k
	end
	return math.clamp(r, 0, 1), math.clamp(g, 0, 1), math.clamp(b, 0, 1)
end
MonsterKit.shade = shade

-- ── the body, in blocks (the server's) ───────────────────────────────────────
-- (a boolean; or the name of its look, for one that has three. SysLook: what this machine shows meanwhile, the client's
-- word alone: client/Beneath/Anim, as one look turns into the next it may be two of them, "calm combat")
local function hurtNow(model: Instance): any
	local look = model:GetAttribute("SysLook") or model:GetAttribute("SysForm")
	if type(look) == "string" and look ~= "" then
		return look
	end
	local ph = model:GetAttribute("Phase")
	return model:GetAttribute("Enraged") == true or (type(ph) == "number" and ph >= 2)
end
local LOOKS = { [10] = { calm = true, combat = true }, [11] = { calm = true }, [4] = { combat = true }, [2] = { broken = true } } :: { [number]: any }
local FORMS = { "Enraged", "Phase", "SysForm", "SysLook" } -- (what changes it)
local function shows(phase: number, hurt: any): boolean
	if phase == 0 then
		return true
	elseif type(hurt) == "string" then
		for word in string.gmatch(hurt, "%a+") do
			if LOOKS[phase] and LOOKS[phase][word] then
				return true
			end
		end
		return false
	end
	return phase ~= 4 and (phase >= 8) ~= (hurt == true)
end
MonsterKit.hurtNow, MonsterKit.shows = hurtNow, shows

-- (what is on: once it is badly hurt, or healed, the blocks that go with that)
local function phaseBlocks(model: Model)
	local hurt = hurtNow(model)
	for _, p in model:GetChildren() do
		local ph = p:GetAttribute("MKPhase")
		if ph and p:IsA("BasePart") then
			p.Transparency = if shows(ph, hurt) then p:GetAttribute("MKClear") or 0 else 1
		end
	end
end

local function minds(model: Model)
	-- (pcall: the offline tests' models have no signals)
	pcall(function()
		for _, name in FORMS do
			model:GetAttributeChangedSignal(name):Connect(function()
				phaseBlocks(model)
			end)
		end
	end)
end
-- (whoever scales it, Model:ScaleTo, scales its root: it stands on its feet at that size too)
local function stands(model: Model, root: BasePart)
	pcall(function()
		root:GetPropertyChangedSignal("Size"):Connect(function()
			MonsterKit.stand(model)
		end)
	end)
end

local function lay(model: Model, d: any, s: number, base: CFrame, root: BasePart, rank: number, bare: boolean?)
	local parts: { [number]: BasePart } = {}
	local changes = false
	local hurt = hurtNow(model)
	for _, x in d.blocks do
		if x.rank <= rank and (x.own or not bare) then
			local p = Instance.new("Part")
			local j = d.joints[x.joint]
			p.Name = if x.own then j.name else "Piece"
			local size = x.size * s
			if x.shape ~= "Block" then
				p.Shape = (Enum.PartType :: any)[x.shape]
			end
			p.Size = V3(math.max(0.05, size.X), math.max(0.05, size.Y), math.max(0.05, size.Z))
			local at = x.cf
			p.CFrame = base * (CFrame.new(at.Position * s) * at.Rotation)
			local c = d.colours[x.slot]
			if c then
				p.Color = Color3.new(shade(c, x.tone))
			else
				p.Transparency = 1
			end
			p.Material = if x.what == 1 then Enum.Material.Neon else Enum.Material.SmoothPlastic
			if x.what == 2 then
				p.Transparency = 0.45
			end
			if bare then
				p.Transparency = 1
			end
			p.Anchored = false
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
			p.Massless = true
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			p.CastShadow = x.own and not bare and x.size.X * x.size.Y > 0.3
			if x.phase ~= 0 and not bare then
				p:SetAttribute("MKPhase", x.phase)
				p:SetAttribute("MKClear", p.Transparency)
				changes = true
				if not shows(x.phase, hurt) then
					p.Transparency = 1
				end
			end
			p.Parent = model
			if x.own then
				parts[x.joint] = p
			else
				-- (held to its joint's part: the packer lists those first)
				local host = parts[x.joint]
				local w = Instance.new("Weld")
				w.Part0, w.Part1 = host, p
				w.C0 = host.CFrame:ToObjectSpace(p.CFrame)
				w.Parent = p
			end
		end
	end
	for k, j in d.joints do
		local to = if j.parent == 0 then root else parts[j.parent]
		local part = parts[k]
		local at = base * CFrame.new(j.at * s)
		local m = Instance.new("Motor6D")
		m.Name = j.name .. "Joint"
		m.Part0, m.Part1 = to, part
		m.C0 = to.CFrame:ToObjectSpace(at)
		m.C1 = part.CFrame:ToObjectSpace(at)
		m.Parent = part
	end
	for name, pt in d.points do
		if string.sub(name, 1, 4) == "Sole" then
			continue -- (where its feet touch the floor: client/MonsterAnim reads them from the design)
		end
		local host = parts[pt.joint]
		if host then
			local a = Instance.new("Attachment")
			a.Name = name
			a.CFrame = host.CFrame:ToObjectSpace(base * CFrame.new(pt.at * s))
			a.Parent = host
		end
	end
	model:SetAttribute("MonsterDesign", d.id)
	model:SetAttribute("BossDetail", true) -- (the old kit's extra pieces don't come on top of it)
	if changes then
		minds(model)
	end
end

-- a copy of a body (Hunter/Monsters.copy): what its first one listens to, it listens to as well
function MonsterKit.awaken(model: Model)
	local root = model.PrimaryPart
	if not root or model:GetAttribute("MonsterDesign") == nil then
		return
	end
	for _, p in model:GetChildren() do
		if p:GetAttribute("MKPhase") then
			minds(model)
			break
		end
	end
	stands(model, root)
end

-- a kind's root and body into an empty model, standing on cf. Returns the root and its HipHeight.
-- bare: only its joints, nothing to see (client/CalledBodies lays shapes on them). rank: only what it has by then
function MonsterKit.body(model: Model, id: string, s: number, cf: CFrame?, bare: boolean?, rank: number?): (BasePart, number)
	local d = MonsterKit.design(id)
	local base = cf or CFrame.identity
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = d.root * s
	root.CFrame = base * CFrame.new(0, d.rootY * s, d.rootZ * s)
	root.Transparency = 1
	root.CanCollide = true
	root.CastShadow = false
	root.TopSurface, root.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	root.Parent = model
	model.PrimaryPart = root
	lay(model, d, s, base, root, rank or 9, bare)
	if rank then
		model:SetAttribute("MonsterRank", rank)
	end
	stands(model, root)
	return root, math.max(0.1, d.hip * s)
end

-- how high its Humanoid carries it at the size it is now (nil: no design of its own). A flier that
-- dives and climbs again climbs back to this.
function MonsterKit.hip(model: Model): number?
	local id = model:GetAttribute("MonsterDesign")
	local d = if type(id) == "string" then MonsterKit.design(id) else nil
	local root = model.PrimaryPart
	return if d and root then math.max(0.1, d.hip * root.Size.Y / d.root.Y) else nil
end

-- its feet on the floor at the size it is now
function MonsterKit.stand(model: Model)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local hip = if hum then MonsterKit.hip(model) else nil
	if hum and hip then
		hum.HipHeight = hip
	end
end

-- a boss's own body in place of the one its kind gave it, at the size that one has been given: its root
-- becomes the new body's (Hunter/FoeBody measures blows to it), its feet stay where they were
function MonsterKit.rebody(model: Model, id: string, rank: number?): boolean
	local d = MonsterKit.design(id)
	local root = model.PrimaryPart
	if not (d and root) then
		return false
	end
	local was = MonsterKit.design(model:GetAttribute("MonsterDesign") or "")
	MonsterKit.strip(model) -- (a scene's, dressed already in its kind's meshes)
	model:SetAttribute("MonsterTint", nil)
	for _, x in model:GetChildren() do
		if x:IsA("BasePart") and x ~= root or x:IsA("Model") or x:IsA("Folder") then
			x:Destroy()
		end
	end
	for _, x in root:GetChildren() do
		if x:IsA("Motor6D") or x:IsA("Weld") then
			x:Destroy()
		end
	end
	local old = was or d
	local s = root.Size.Y / old.root.Y
	local base = root.CFrame * CFrame.new(0, -old.rootY * s, -old.rootZ * s)
	root.Size = d.root * s
	root.CFrame = base * CFrame.new(0, d.rootY * s, d.rootZ * s)
	lay(model, d, s, base, root, rank or 9)
	MonsterKit.stand(model)
	model:SetAttribute("MonsterRank", rank)
	-- (it goes on the legs it has now: a spirit's kind stood up as a wolf walks as a wolf)
	local legs, four, six = false, false, false
	for _, j in d.joints do
		legs = legs or j.name == "LegR" or j.name == "LegR1"
		four = four or j.name == "LegR2"
		six = six or j.name == "LegR3"
	end
	local gait = model:GetAttribute("Gait")
	if legs and (gait == "orbit" or gait == "float" or gait == "blob" or gait == "swim" or gait == "tentacled") then
		model:SetAttribute("Gait", if six then "crawler" elseif four then "quad" else "biped")
	end
	return true
end

-- ── the meshes (a client's) ──────────────────────────────────────────────────
-- a packed mesh (version 3: tools/blender/mk_pack.py), whole: its corners as planes on a grid of
-- 4096, three corner numbers a triangle, (slot, tone) of each. Kept a while: a family shares them.
local shapes: { [number]: any } = {}
local shapeCount = 0
-- (in a running game the server keeps the packed text: Hunter/PackParts asks it)
local NO_DATA = "its data hasn't come"
local function away(name: string?): any
	local P = sibling("PackParts")
	return if P and P.away(packFolder(name)) then P else nil
end
local function shapeOf(n: number): any
	local got = shapes[n]
	if got then
		return got
	end
	local row = rows[n]
	local P = away(row[6])
	local key = "m" .. row[7]
	local text = if P then P.text(row[6], row[1], key, row[2]) else require(moduleOf(row[1], row[6]))[key]
	if type(text) ~= "string" then
		error(NO_DATA, 0)
	end
	local Codec = sibling("KitCodec")
	local buf = Codec.inflate(Codec.fromText(text), row[2], row[3])
	local pairs_, nv, nt = readu16(buf, 2), readu16(buf, 4), readu16(buf, 6)
	local size = V3(readf32(buf, 8), readf32(buf, 12), readf32(buf, 16))
	local plane = readu16(buf, 20)
	local off = 22
	local X, Y, Z = table.create(nv * 2), table.create(nv * 2), table.create(nv * 2)
	for k, a in { X, Y, Z } do
		local q = 0
		local lo, hi = off + (k - 1) * nv, off + (k + 2) * nv
		for i = 0, nv - 1 do
			q = (q + readu8(buf, lo + i) + readu8(buf, hi + i) * 256) % 4096
			a[i + 1] = q
		end
	end
	off += 6 * nv
	local total = nt + pairs_
	local tri = table.create(total * 3)
	local nextNew = 0
	for k = 1, nt * 3 do
		local code = readu8(buf, off)
		off += 1
		if code >= 128 then
			code = code - 128 + readu8(buf, off) * 128
			off += 1
		end
		if code == 0 then
			nextNew += 1
			tri[k] = nextNew
		else
			tri[k] = nextNew + 1 - code
		end
	end
	local n2 = readu8(buf, off)
	local pal = table.create(n2)
	for i = 0, n2 - 1 do
		pal[i + 1] = { readu8(buf, off + 1 + i * 2), readu8(buf, off + 2 + i * 2) }
	end
	off += 1 + n2 * 2
	local which = table.create(total)
	for k = 1, nt do
		which[k] = readu8(buf, off + k - 1) + 1
	end
	local count = nv
	local made: { [number]: number } = {}
	local function other(i: number): number
		local x = X[i]
		if math.abs(2 * x - plane) <= 1 then
			return i
		end
		local m = made[i]
		if not m then
			count += 1
			m = count
			made[i] = m
			X[m], Y[m], Z[m] = plane - x, Y[i], Z[i]
		end
		return m
	end
	for k = 1, pairs_ do
		local a = (nt + k - 1) * 3
		local f = (k - 1) * 3
		tri[a + 1], tri[a + 3], tri[a + 2] = other(tri[f + 1]), other(tri[f + 2]), other(tri[f + 3])
		which[nt + k] = which[k]
	end
	got = { X = X, Y = Y, Z = Z, nv = count, nt = total, tri = tri, which = which, pal = pal, size = size }
	shapes[n] = got
	shapeCount += 1
	if shapeCount > 160 then
		shapes, shapeCount = { [n] = got }, 1
	end
	return got
end
MonsterKit.shapeOf = shapeOf

-- the meshes a client makes of a design: a joint's painted pieces as one, each glow or glass its own
function MonsterKit.groups(id: string): { any }
	local d = MonsterKit.design(id)
	if d.groups then
		return d.groups
	end
	local by: { [string]: any } = {}
	local out = {}
	for _, m in d.meshes do
		local kind = if m.what == 1 or m.what == 2 then m.what else 0
		local key = table.concat({ m.joint, kind, if kind ~= 0 then m.slot else 0, m.rank, m.phase }, "_")
		local g = by[key]
		if not g then
			g = { name = id .. "/" .. key, joint = m.joint, what = kind, slot = m.slot, clear = m.clear, rank = m.rank, phase = m.phase, list = {}, nv = 0, nt = 0 }
			by[key] = g
			table.insert(out, g)
		end
		table.insert(g.list, m)
		g.nv += rows[m.mesh][4]
		g.nt += rows[m.mesh][5]
	end
	for _, g in out do
		local lo, hi = V3(1e9, 1e9, 1e9), V3(-1e9, -1e9, -1e9)
		for _, m in g.list do
			lo, hi = lo:Min(m.at - m.size / 2), hi:Max(m.at + m.size / 2)
		end
		g.at, g.size = (lo + hi) / 2, hi - lo
	end
	d.groups = out
	return out
end

-- ── woven: as few meshes as its movement allows ──────────────────────────────
-- What a player's screen draws of a monster (each mesh is one more thing to draw, in a fight of thirty of them):
--   "near"  a joint's painted pieces as one, and all that shines on it as one, each piece in its own colour. A big
--           light that only smoulders (MonsterKit.calm) is paint, so it is in the painted one
--   "far"   the same body, every corner of it, hung from fewer joints (MonsterKit.STAYS: what is so small or so
--           slight a movement that it can't be made out from there stays as it stands), its lights on two at most
-- The names of its joints, its phases and its ranks stay: what comes on in a second half does so here too
MonsterKit.STAYS = { "^Shin", "^Fore", "^Hand", "^Foot", "^Jaw", "^Ant[RL]", "^Mand", "^Ear", "^Neck", "^Cape", "^Canopy", "^Lid$", "^Look%d", "^Pulse%d", "^Abdomen", "^Tail%d", "^Tent%d+b", "^Seg[2468]$" }
MonsterKit.LIGHTS = 2 -- (so many of its joints keep what shines on them, far off; its eyes always do)
local function hostsFar(d: any): { number }
	local to = {}
	for k, j in d.joints do
		local at = k
		for _ = 1, #d.joints do
			local own, up = d.joints[at], d.joints[at].parent
			if not (up and up > 0) then
				break
			end
			local stays = false
			for _, pat in MonsterKit.STAYS do
				stays = stays or string.find(own.name, pat) ~= nil
			end
			if not stays then
				break
			end
			at = up
		end
		to[k] = at
	end
	return to
end
function MonsterKit.weave(id: string, way: string): { any }
	local d = MonsterKit.design(id)
	d.woven = d.woven or {}
	if d.woven[way] then
		return d.woven[way]
	end
	local far = way == "far"
	local to = if far then hostsFar(d) else nil
	local plain = MonsterKit.groups(id)
	local lit, dim = {}, {}
	local function shines(g: any): (boolean, { number })
		local c = d.colours[g.slot] or { 255, 255, 255 }
		local calm = MonsterKit.calm(Color3.fromRGB(c[1], c[2], c[3]), g.size / math.max(1, #g.list) ^ 0.5, d.root.Y * 2.6, d.risen)
		return calm == nil, if calm then { calm.R * 255, calm.G * 255, calm.B * 255 } else c
	end
	if to then
		local big = {}
		for _, g in plain do
			if g.what == 1 and shines(g) then
				local a, b, c = g.size.X, g.size.Y, g.size.Z
				local host = to[g.joint]
				lit[host] = (lit[host] or 0) + a * b + b * c + a * c + (if string.find(d.joints[g.joint].name, "^Head") then 1e6 else 0)
			end
		end
		for host, a in lit do
			table.insert(big, { host = host, a = a })
		end
		table.sort(big, function(x, y)
			return if x.a ~= y.a then x.a > y.a else x.host < y.host
		end)
		for i, x in big do
			dim[x.host] = i > MonsterKit.LIGHTS and x.a < 1e6
		end
	end
	local by: { [string]: any } = {}
	local out = {}
	for _, g in plain do
		local joint = if to then to[g.joint] else g.joint
		local what, ink = g.what, nil :: { number }?
		if what == 1 then
			local yes, c = shines(g)
			what, ink = if yes and not dim[joint] then 1 else 0, c
		elseif what == 2 then
			ink = d.colours[g.slot]
		end
		local key = table.concat({ way, joint, what, if what == 2 then g.clear else 0, g.rank, g.phase }, "_")
		local w = by[key]
		if not w then
			w = { name = id .. "/" .. key, woven = way, joint = joint, what = what, slot = g.slot, clear = g.clear, rank = g.rank, phase = g.phase, list = {}, inks = {}, nv = 0, nt = 0, lo = g.at - g.size / 2, hi = g.at + g.size / 2 }
			by[key] = w
			table.insert(out, w)
		end
		for _, m in g.list do
			table.insert(w.list, m)
			w.inks[#w.list] = ink
		end
		w.nv += g.nv
		w.nt += g.nt
		w.lo, w.hi = w.lo:Min(g.at - g.size / 2), w.hi:Max(g.at + g.size / 2)
	end
	for _, w in out do
		w.at, w.size = (w.lo + w.hi) / 2, w.hi - w.lo
	end
	d.woven[way] = out
	return out
end
-- a kind's meshes are kept under its key and the way they are made: "goblin" near, "goblin@far", "goblin@apart" (as
-- MonsterKit.groups says, each glow by itself: client/Films)
local function wayOf(key: string): (string, string)
	local id, way = string.match(key, "^(.-)@(%a+)$")
	return id or key, way or "near"
end

-- one of those, as Hunter/KitCodec's meshes are, ready for Hunter/KitFromData.fill
function MonsterKit.mesh(d: any, g: any): any
	local nv, nt = 0, 0
	local list = {}
	for i, m in g.list do
		local s = shapeOf(m.mesh)
		list[i] = s
		nv += s.nv
		nt += s.nt
	end
	local buf = buffer.create(nv * 6)
	local tri = buffer.create(nt * 12)
	local which = buffer.create(nt)
	local colours = {}
	local known: { [number]: number } = {}
	local v0, t0 = 0, 0
	local writeu16, writeu32, writeu8 = buffer.writeu16, buffer.writeu32, buffer.writeu8
	local lo, size = g.at - g.size / 2, g.size
	for i, m in g.list do
		local s = list[i]
		for k, a in { s.X, s.Y, s.Z } do
			local axis = if k == 1 then "X" elseif k == 2 then "Y" else "Z"
			local from = (((m.at :: any)[axis] - (m.size :: any)[axis] / 2) - (lo :: any)[axis]) / (size :: any)[axis] * 65535
			local by = (m.size :: any)[axis] / 4095 / (size :: any)[axis] * 65535
			local o = (k - 1) * 2 * nv + v0 * 2
			local flip = k == 1 and m.mirror
			for q = 1, s.nv do
				local x = a[q]
				if flip then
					x = 4095 - x
				end
				writeu16(buf, o, math.clamp(math.floor(from + x * by + 0.5), 0, 65535))
				o += 2
			end
		end
		local T = s.tri
		local o = t0 * 12
		for k = 1, s.nt * 3, 3 do
			writeu32(tri, o, T[k] - 1 + v0)
			if m.mirror then
				writeu32(tri, o + 4, T[k + 2] - 1 + v0)
				writeu32(tri, o + 8, T[k + 1] - 1 + v0)
			else
				writeu32(tri, o + 4, T[k + 1] - 1 + v0)
				writeu32(tri, o + 8, T[k + 2] - 1 + v0)
			end
			o += 12
		end
		-- its tones, of this kind's colours
		local map = {}
		local ink = g.inks and g.inks[i] -- (woven: what shone has its own colour in the paint)
		local of = if ink then (math.floor(ink[1]) * 65536 + math.floor(ink[2]) * 256 + math.floor(ink[3]) + 1) * 65536 else 0
		for k, p in s.pal do
			local key = of + p[1] * 256 + p[2]
			local at = known[key]
			if not at then
				local r, gr, b
				if p[1] == 255 then
					r = math.clamp(p[2] / 126, 0, 1)
					gr, b = r, r
				else
					r, gr, b = shade(d.colours[p[1]] or { 200, 200, 200 }, p[2] / 126)
				end
				if ink then
					r, gr, b = r * ink[1] / 255, gr * ink[2] / 255, b * ink[3] / 255
				end
				local c = { math.floor(r * 255 + 0.5), math.floor(gr * 255 + 0.5), math.floor(b * 255 + 0.5) }
				if #colours < 256 then
					table.insert(colours, c)
					at = #colours
				else
					-- (a whole body has more tones than a mesh has room for: the nearest it has)
					local off = math.huge
					for n, o in colours do
						local e = math.abs(o[1] - c[1]) + math.abs(o[2] - c[2]) + math.abs(o[3] - c[3])
						if e < off then
							at, off = n, e
						end
					end
				end
				known[key] = at
			end
			map[k] = at - 1
		end
		for k = 1, s.nt do
			writeu8(which, t0 + k - 1, math.min(255, map[s.which[k]]))
		end
		v0 += s.nv
		t0 += s.nt
	end
	return {
		buf = buf, nv = nv, nt = nt, flags = 8 + 16 + 32, scale = { size.X, size.Y, size.Z },
		offX = 0, offY = 2 * nv, offZ = 4 * nv, offI = 0, tri = tri, colours = colours, which = which,
	}
end

-- the finished MeshParts of a design, by group name; false while they are being made
local ready: { [string]: any } = {}
local order: { string } = {}
local asked: { [string]: boolean } = {}
local queue: { string } = {}
local waiting: { [string]: { [any]: boolean } } = {}
local tries: { [string]: number } = {}
local busy, off = false, false
MonsterKit.stats = { kinds = 0, meshes = 0, tris = 0, seconds = 0, worst = 0 }

MonsterKit.why = nil :: string? -- (why a kind's meshes couldn't be made, the last one: Hunter/ModelHealth)
function MonsterKit.off(): boolean
	return off
end

local function client(): boolean
	local ok, yes = pcall(function()
		return game:GetService("RunService"):IsClient()
	end)
	return ok and yes == true
end

-- what a kind's meshes keep of the small memory for editable ones (only where the engine can't let go of them: KitFromData)
local held: { [string]: any } = {}
local isWorn: (string) -> boolean
-- a finished kind let go: the one made longest ago that nobody here wears
local function letGo(): boolean
	for i, old in order do
		if not (held[old] and isWorn(old)) then
			table.remove(order, i)
			ready[old], asked[old] = nil, nil
			if held[old] then
				(sibling("KitFromData") :: any).letGo(held[old])
				held[old] = nil
			end
			return true
		end
	end
	return false
end
local function build(key: string)
	local id, way = wayOf(key)
	local d = MonsterKit.design(id)
	local first = d.meshes[1] and rows[d.meshes[1].mesh]
	local P = first and away(first[6])
	for _, m in if P then d.meshes else {} do
		local row = rows[m.mesh]
		if not shapes[m.mesh] and P.text(row[6], row[1], "m" .. row[7], row[2]) == nil then
			error(NO_DATA, 0)
		end
	end
	local From = sibling("KitFromData")
	local gs = if way == "apart" then MonsterKit.groups(id) else MonsterKit.weave(id, way)
	-- (unpacked a piece at a time, a little a frame: a weak phone never stops for it)
	local since = os.clock()
	local function breathe()
		local now = os.clock()
		MonsterKit.stats.worst = math.max(MonsterKit.stats.worst, now - since)
		if now - since > (if Purse then Purse.share("monster", MonsterKit.SLICE) else MonsterKit.SLICE) then
			MonsterKit.stats.seconds += now - since
			task.wait()
			since = os.clock()
		end
	end
	for _, m in d.meshes do
		shapeOf(m.mesh)
		breathe()
	end
	local entries = {}
	for _, g in gs do
		local m = MonsterKit.mesh(d, g)
		breathe()
		table.insert(entries, { g.name, "", 0, 0, g.nv, g.nt, 3, make = function()
			return m
		end })
	end
	MonsterKit.stats.seconds += os.clock() - since
	local model, rep = From.extra(entries)
	if model and rep and (rep.keptTris or 0) > 0 then
		held[key] = { tris = rep.keptTris, meshes = rep.meshes }
	end
	if not model then
		return nil, rep and rep.why, rep and (rep.refused or string.sub(tostring(rep.why), 1, 7) == "stopped")
	end
	local out = {}
	for _, g in gs do
		local p = model:FindFirstChild(g.name)
		if p then
			p.Name = if way == "far" then "FarMesh" else "Mesh"
			p.Size = g.size
			local slot = d.colours[g.slot]
			if g.what ~= 0 and slot and not g.woven then
				p.Color = Color3.fromRGB(slot[1], slot[2], slot[3])
			else
				p.Color = Color3.new(1, 1, 1)
			end
			p.Material = if g.what == 1 then Enum.Material.Neon else Enum.Material.SmoothPlastic
			local calm = if g.what == 1 and not g.woven then MonsterKit.calm(p.Color, g.size / math.max(1, #g.list) ^ 0.5, d.root.Y * 2.6, d.risen) else nil
			if calm then
				p.Color, p.Material = calm, Enum.Material.SmoothPlastic
			end
			p.Transparency = if g.what == 2 then g.clear else 0
			p.CastShadow = g.what == 0 and g.nt > 220 and way ~= "far"
			p.Anchored = false
			p.Massless = true
			p:SetAttribute("KitRole", "monster")
			p:SetAttribute("KitClient", true)
			p.Parent = nil
			table.insert(out, { part = p, g = g })
			MonsterKit.stats.meshes += 1
			MonsterKit.stats.tris += g.nt
		end
	end
	model:Destroy()
	MonsterKit.stats.kinds += 1
	-- (one missing piece is worse than plain blocks: then the kind stays blocks)
	return if #out == #gs then out else nil, "some of its meshes couldn't be made"
end

-- (a kind whose data didn't come: once more, while one of them is still there)
local function again(id: string)
	local there = false
	for model in waiting[id] or {} do
		there = there or model.Parent ~= nil
	end
	if there then
		MonsterKit.arm(id)
	else
		waiting[id] = nil
	end
end

-- build a kind's meshes now (a Gate's, before its monsters come out: nothing pops in)
function MonsterKit.arm(key: string?)
	local id = key and wayOf(key)
	if off or not key or not id or asked[key] or not MonsterKit.has(id) or not client() then
		return
	end
	asked[key] = true
	table.insert(queue, key)
	do
		local okD, d = pcall(MonsterKit.design, id)
		local first = okD and d and d.meshes[1] and rows[d.meshes[1].mesh]
		local P = first and away(first[6])
		if P then
			for _, m in d.meshes do
				local row = rows[m.mesh]
				if row and not shapes[m.mesh] then
					P.want(row[6], { { row[1], "m" .. row[7], row[2] } }, 2)
				end
			end
		end
	end
	if busy then
		return
	end
	busy = true
	task.spawn(function()
		task.wait()
		while #queue > 0 and not off do
			-- (the ones somebody is looking at first, and of those the ones close by)
			local at, best = 1, 0
			for i, q in queue do
				local n = if not waiting[q] then 0 elseif select(2, wayOf(q)) == "far" then 1 else 2
				if n > best then
					at, best = i, n
				end
			end
			local one = table.remove(queue, at) :: string
			local ok, made, why, final = pcall(build, one)
			if not (ok and made) then
				MonsterKit.why = tostring(if ok then why else made)
			end
			if ok and made then
				ready[one] = made
				table.insert(order, one)
				if #order > MonsterKit.KEEP then
					letGo()
				end
				local w = waiting[one]
				waiting[one] = nil
				local to = if select(2, wayOf(one)) == "far" then MonsterKit.far else MonsterKit.dress
				for model in w or {} do
					if model.Parent then
						pcall(to, model)
					end
				end
			elseif ok and final and next(held) and letGo() then
				table.insert(queue, 1, one) -- (there was no room: one nobody sees any more makes some)
			elseif ok and not final and (tries[one] or 0) < 3 then
				-- (a mesh the engine wouldn't make this time: again, after the others)
				tries[one] = (tries[one] or 0) + 1
				table.insert(queue, one)
				if #queue == 1 then
					task.wait(tries[one])
				end
			elseif not ok and made == NO_DATA then
				-- (it stays a shadow, and is asked for again in a while if one is there)
				asked[one] = nil
				if waiting[one] then
					task.delay(MonsterKit.NO_DATA, again, one)
				end
			else
				local From = sibling("KitFromData")
				local refused = From ~= nil and From.notAllowed == true
				if refused and MonsterKit.stats.meshes == 0 then
					off = true -- (this place builds none: Hunter/KitFromData has said so)
					waiting[one] = nil
				elseif (tries[one] or 0) < 6 then
					-- (no memory for it now, or its data came broken: once more in a while, if one is still there)
					tries[one] = (tries[one] or 0) + 1
					asked[one] = nil
					task.delay(MonsterKit.RETRY, again, one)
				else
					waiting[one] = nil
					warn("[BitLeveling] kit: " .. one .. " stays in plain shapes: " .. tostring(if ok then why else made))
				end
			end
			if not ready[one] and select(2, wayOf(one)) == "far" then
				for model in waiting[one] or {} do
					if model.Parent then
						pcall(MonsterKit.farShapes, model) -- (none for now: it wears its shapes)
					end
				end
			end
			task.wait()
		end
		busy = false
	end)
end

-- the kinds a player is about to meet, bosses too (a Gate's, while its loading screen shows)
function MonsterKit.expect(ids: { string })
	for _, id in ids do
		MonsterKit.arm(MonsterKit.forBoss(id))
	end
end
-- a kind's finished meshes, to copy (client/Films): { { part, g = its group } }, nil while there are none
-- (asked for here: they are not the ones a monster wears)
function MonsterKit.mould(id: string): { any }?
	MonsterKit.arm(id .. "@apart")
	return ready[id .. "@apart"]
end
-- how many of them would be seen whole now, of how many (all of them where no mesh can be made)
function MonsterKit.ready(ids: { string }): (number, number)
	local done, all = 0, 0
	for _, one in ids do
		local id = MonsterKit.forBoss(one)
		if id then
			all += 1
			if off or ready[id] then
				done += 1
			end
		end
	end
	return done, all
end

-- ── what a client shows of each ──────────────────────────────────────────────
-- worn[model] = { kind = "mesh" | "woven" (its far meshes) | "near" | "far" (shapes), parts = { { part, phase, clear } } }
local worn: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
function isWorn(key: string): boolean
	local id, way = wayOf(key)
	local kind = if way == "far" then "woven" else "mesh"
	for model, w in worn do
		if w.kind == kind and model.Parent and MonsterKit.keyOf(model) == id then
			return true
		end
	end
	return false
end
-- what can't be dressed yet (the pack, or some of its own parts, still coming down) is tried again,
-- twice a second, for as long as it is there and wanted
local late: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any
local function later(model: Model): number
	local n = (late[model] or 0) + 1
	late[model] = n
	if n <= 60 then
		task.delay(0.5, function()
			if late[model] == n and model.Parent then
				MonsterKit.dress(model)
			end
		end)
	end
	return 0
end

local function hide(p: BasePart, on: boolean)
	if on then
		if p:GetAttribute("MKShown") == nil or p.Transparency < 1 then
			p:SetAttribute("MKShown", p.Transparency)
		end
		p.Transparency = 1
	else
		local t = p:GetAttribute("MKShown")
		p:SetAttribute("MKShown", nil)
		if type(t) == "number" then
			p.Transparency = t
		end
	end
end
-- one of the server's blocks? (what a boss wears over its kind's body stays on: Hunter/BossLooks)
local function plain(p: Instance, root: Instance?): boolean
	return p:IsA("BasePart") and p ~= root and p.Name ~= "HumanoidRootPart" and p:GetAttribute("KitRole") == nil and not p:GetAttribute("BossPiece")
end

local under: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any -- its blocks are out of sight: { conns }
local function phased(model: Model)
	local hurt = hurtNow(model)
	local w = worn[model]
	for _, x in if w then w.parts else {} do
		if x.phase ~= 0 then
			x.part.Transparency = if shows(x.phase, hurt) then x.clear else 1
		end
	end
	-- (its blocks for it came or went on the server: they stay hidden)
	if under[model] then
		for _, p in model:GetChildren() do
			if plain(p) and (p :: BasePart).Transparency < 1 then
				hide(p :: BasePart, true)
			end
		end
	end
end
local reshape: (Model) -> () = nil :: any
local function cover(model: Model)
	for _, p in model:GetChildren() do
		if plain(p) then
			hide(p :: BasePart, true)
		end
	end
	if under[model] then
		return
	end
	local u = { conns = {}, key = MonsterKit.keyOf(model) }
	under[model] = u
	pcall(function() -- (the offline tests' models have no signals)
		for _, a in FORMS do
			table.insert(u.conns, model:GetAttributeChangedSignal(a):Connect(function()
				phased(model)
				task.delay(0.2, phased, model)
			end))
		end
		for _, a in { "MonsterDesign", "MonsterTint" } do
			table.insert(u.conns, model:GetAttributeChangedSignal(a):Connect(function()
				-- (another body, or other colours, given to one that stands here already)
				if under[model] == u and MonsterKit.keyOf(model) ~= u.key then
					u.key = MonsterKit.keyOf(model)
					reshape(model)
				end
			end))
		end
	end)
end
local function uncover(model: Model)
	local u = under[model]
	under[model] = nil
	for _, c in if u then u.conns else {} do
		c:Disconnect()
	end
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p:GetAttribute("MKShown") ~= nil then
			hide(p, false)
		end
	end
	phaseBlocks(model)
end

-- all of what it wore goes and all of the new is there, in the same frame: it is never seen without
local function put(model: Model, kind: string?, parts: { any })
	local w = worn[model]
	if w then
		for _, x in w.parts do
			pcall(x.part.Destroy, x.part)
		end
	else
		for _, p in model:GetChildren() do
			if p:GetAttribute("KitRole") == "monster" then
				p:Destroy() -- (a copy of one that wore them: they came with it)
			end
		end
	end
	for _, x in parts do
		x.part.Parent = model
	end
	worn[model] = if kind then { kind = kind, parts = parts } else nil
	local mesh = kind == "mesh" or kind == "woven"
	model:SetAttribute("MonsterDressed", if mesh then true else nil)
	model:SetAttribute("MonsterShapes", if mesh then nil else kind)
	if kind then
		cover(model)
	end
end

-- ── in Roblox's own shapes ───────────────────────────────────────────────────
local Shapes: any = nil
local function shapesOf(id: any): any
	if Shapes == nil then
		Shapes = sibling("MonsterSolids") or false
	end
	return if Shapes and Shapes.has(id) then Shapes else nil
end
-- is this design never seen as plain blocks?
function MonsterKit.fitted(id: string?): boolean
	return shapesOf(id and string.match(id, "^[^#]+")) ~= nil
end

local function dead(model: Model): boolean
	local hum = model:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health <= 0 and hum.MaxHealth > 0
end

-- who waits for shapes: { level = "near" | "far", from = when it was asked, n = how many of them are made,
-- parts = those held back until all are there (it shows something else so far) }
local line: { [any]: any } = {}
local function drop(model: Model)
	local e = line[model]
	line[model] = nil
	for _, x in if e and e.parts then e.parts else {} do
		pcall(x.part.Destroy, x.part)
	end
end

-- some more of one's shapes, `room` at most; -> how many. It leaves the line with the last of them
local function more(model: Model, e: any, room: number, now: number): number
	local id = model:GetAttribute("MonsterDesign")
	local d, base = MonsterKit.design(MonsterKit.keyOf(model) :: any), MonsterKit.design(id :: any)
	local way = if e.level == "near" and MonsterKit.weak then "weak" else e.level
	local list = d and Shapes.list(id, way)
	if not list then
		if now - e.from > 20 then
			line[model] = nil
			uncover(model) -- (its data never came: better its blocks than nothing)
		end
		return 0
	end
	if e.n == 0 then
		local short = model:FindFirstChild("HumanoidRootPart") == nil
		for _, j in d.joints do
			short = short or model:FindFirstChild(j.name) == nil
		end
		if short and now - e.from < 0.6 then
			return 0 -- (some of it is still on its way)
		end
		e.short = short
	end
	local shown = worn[model]
	local hold = shown ~= nil and not shown.going
	local to = math.min(#list, e.n + room)
	local parts = Shapes.lay(model, d, way, { base = base, calm = MonsterKit.calm, from = e.n + 1, to = to, hurt = hurtNow(model), shows = shows, stone = model:GetAttribute("Watcher") == true, parent = not hold })
	local did = to - e.n
	e.n = to
	if hold then
		e.parts = e.parts or {}
		table.move(parts, 1, #parts, #e.parts + 1, e.parts)
		if to >= #list then
			line[model] = nil
			put(model, e.level, e.parts)
		end
	else
		if not shown then
			shown = { kind = e.level, parts = {}, going = true }
			worn[model] = shown
			model:SetAttribute("MonsterShapes", e.level)
			cover(model)
		end
		table.move(parts, 1, #parts, #shown.parts + 1, shown.parts)
		if to >= #list then
			line[model] = nil
			shown.going = nil
		end
	end
	if to >= #list and worn[model] then
		worn[model].short = e.short
	end
	return did
end

-- one frame's worth of them: whoever shows nothing yet first, the nearest of those first
local function step(room: number): number
	local eye = nil
	pcall(function()
		eye = (workspace.CurrentCamera :: Camera).CFrame.Position
	end)
	local list = {}
	local now = os.clock()
	for model, e in line do
		if not model.Parent then
			drop(model)
			continue
		end
		local far = 0
		local root = model:FindFirstChild("HumanoidRootPart")
		if eye and root and model:IsDescendantOf(workspace) then
			far = ((root :: BasePart).CFrame.Position - eye).Magnitude
		end
		local shown = worn[model]
		table.insert(list, { model = model, e = e, far = far + (if not shown then 0 elseif shown.going then 1e5 else 2e5) })
	end
	table.sort(list, function(a, b)
		return a.far < b.far
	end)
	local laid = 0
	for _, x in list do
		if laid >= room then
			break
		end
		if line[x.model] ~= x.e then
			continue
		end
		if worn[x.model] and dead(x.model) then
			drop(x.model) -- (it falls as it is)
			continue
		end
		local ok, n = pcall(more, x.model, x.e, room - laid, now)
		if ok then
			laid += n
		else
			warn("[BitLeveling] kit: a monster stays plain blocks: " .. tostring(n))
			drop(x.model)
			MonsterKit.strip(x.model)
		end
	end
	return laid
end

local laying = false
local function lineUp(model: Model, level: string)
	local w = worn[model]
	if w and w.kind == level then
		if line[model] and not w.going then
			drop(model)
		end
		return
	end
	local e = line[model]
	if e and e.level == level then
		return
	end
	if w and w.going then
		-- (half of one level is there and the other one is wanted: the rest of it, then the other)
		w.going = nil
	end
	drop(model)
	line[model] = { level = level, from = os.clock(), n = 0 }
	cover(model)
	if laying then
		return
	end
	laying = true
	task.spawn(function()
		task.wait() -- (the rest of it comes with it)
		while next(line) do
			step(if MonsterKit.weak then MonsterKit.SHAPES // 2 else MonsterKit.SHAPES)
			task.wait()
		end
		laying = false
	end)
end

-- (tests, pictures) all of its shapes, now
function MonsterKit.shape(model: Model, level: string?): number
	if not shapesOf(model:GetAttribute("MonsterDesign")) then
		return 0
	end
	drop(model)
	local w = worn[model]
	if w and w.kind == (level or "near") and not w.going then
		return #w.parts
	end
	if w and w.going then
		w.going = nil
	end
	local e = { level = level or "near", from = -math.huge, n = 0 }
	line[model] = e
	cover(model)
	more(model, e, math.huge, 0)
	line[model] = nil
	return if worn[model] then #worn[model].parts else 0
end

local met: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
-- It has just come into view here, or one more of its parts has: its blocks are out of sight before the first
-- picture of it is drawn, and it stands in line for its shapes. near: close enough to want all of them
function MonsterKit.meet(model: Model, part: BasePart?, near: boolean?)
	if met[model] then
		if part and under[model] and plain(part) then
			hide(part, true)
			local w = worn[model]
			if w and w.short then
				reshape(model) -- (more of it has come: all of it once more, on every joint)
			end
		end
		return
	end
	if not client() or not shapesOf(model:GetAttribute("MonsterDesign")) then
		return
	end
	met[model] = true
	if worn[model] or model:GetAttribute("MonsterDressed") or model:GetAttribute("MonsterShapes") then
		return -- (dressed before it was put here)
	end
	lineUp(model, if near then "near" else "far")
end
-- was it near when it was met? (nil: it wasn't met)
function MonsterKit.metNear(model: Model): boolean?
	local w = worn[model] or line[model]
	local kind = w and (w.kind or w.level)
	return if w and met[model] then kind ~= "far" and kind ~= "woven" else nil
end

reshape = function(model: Model)
	local w, e = worn[model], line[model]
	local level = if e then e.level elseif w then w.kind else "near"
	drop(model)
	if level == "woven" then
		level = "far"
	end
	if level == "mesh" then
		put(model, nil, {})
		MonsterKit.dress(model)
	elseif shapesOf(model:GetAttribute("MonsterDesign")) then
		if w then
			w.kind = "old" -- (it keeps those until the new ones are made)
			w.going = nil
		end
		if level == "far" then
			MonsterKit.far(model)
		else
			lineUp(model, level)
		end
	else
		MonsterKit.strip(model)
	end
end

-- A kind met before its model is here, and without a list of shapes: a shadow in a dark mist, there to be
-- seen and hit (never its plain blocks), until the model is made. MonsterKit.SHADOWS: the engine draws only
-- so many of these at once, so in a bigger crowd the others' bodies are painted as dark instead.
MonsterKit.SHADOWS = 20
MonsterKit.SHADOW = Color3.fromRGB(20, 15, 32)
local veiled: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local shadows = 0
function MonsterKit.veil(model: Model)
	local root = model:FindFirstChild("HumanoidRootPart")
	if veiled[model] or not root or not model:IsDescendantOf(workspace) then
		return -- (a picture on a screen has no mist)
	end
	veiled[model] = true
	local dark: any = nil
	local painted: { [BasePart]: Color3 } = {}
	if shadows < MonsterKit.SHADOWS then
		shadows += 1
		dark = Instance.new("Highlight")
		dark.Name = "Shadow"
		dark.FillColor, dark.FillTransparency = MonsterKit.SHADOW, 0
		dark.OutlineColor, dark.OutlineTransparency = Color3.fromRGB(112, 84, 176), 0.3
		dark.DepthMode = Enum.HighlightDepthMode.Occluded
		dark.Adornee = model
		dark.Parent = model
	else
		for _, p in model:GetChildren() do
			if p:IsA("BasePart") and p ~= root then
				painted[p] = p.Color
				p.Color = MonsterKit.SHADOW
			end
		end
	end
	local mist = Instance.new("ParticleEmitter")
	mist.Name = "Veil"
	mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
	mist.Color = ColorSequence.new(Color3.fromRGB(34, 26, 52))
	mist.Size = NumberSequence.new(root.Size.Y * 0.9, root.Size.Y * 2)
	mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.45), NumberSequenceKeypoint.new(1, 1) })
	mist.Lifetime, mist.Rate, mist.Speed = NumberRange.new(0.6, 1), 14, NumberRange.new(1, 3)
	mist.SpreadAngle, mist.Rotation, mist.LightInfluence = Vector2.new(180, 180), NumberRange.new(0, 360), 1
	mist.Parent = root
	task.spawn(function()
		while model.Parent and not worn[model] and not off do
			task.wait(0.05)
		end
		if dark then
			shadows -= 1
			dark:Destroy()
		end
		for p, color in painted do
			p.Color = color
		end
		veiled[model] = nil -- (its model may be let go and asked for again: MonsterKit.KEEP)
		mist.Enabled = false
		task.wait(1)
		mist:Destroy()
	end)
end

local function forget(model: Model)
	local id = MonsterKit.keyOf(model)
	late[model] = nil
	for _, key in if id then { id, id .. "@far" } else {} do
		if waiting[key] then
			waiting[key][model] = nil -- (its meshes are on their way: it no longer asks for them)
		end
	end
end

-- copies of a kind's finished meshes, each tied to its joint (none is in the world yet); nil: some of it isn't here
local function fitOn(model: Model, d: any, set: { any }): { any }?
	local hosts = {}
	for _, x in d.joints do
		local p = model:FindFirstChild(x.name)
		if not p then
			return nil
		end
		table.insert(hosts, p)
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local s = if root then root.Size.Y / d.root.Y else 1
	local rank = model:GetAttribute("MonsterRank") or 9
	local hurt = hurtNow(model)
	local stone = model:GetAttribute("Watcher") == true
	local parts = {}
	for _, x in set do
		local g = x.g
		if g.rank <= rank then
			local host = hosts[g.joint] :: BasePart
			local p = x.part:Clone()
			p.Size = g.size * s
			local rest = d.joints[g.joint].rest
			local to = rest:ToObjectSpace(CFrame.new(g.at))
			to = CFrame.new(to.Position * s) * to.Rotation
			p.CFrame = host.CFrame * to
			if stone then
				p.Color, p.Material = Color3.fromRGB(120, 126, 144), Enum.Material.Slate
			end
			local weld = Instance.new("Weld")
			weld.Part0, weld.Part1, weld.C0 = host, p, to
			weld.Parent = p
			p.Anchored = host.Anchored
			local clear = p.Transparency
			if not shows(g.phase, hurt) then
				p.Transparency = 1
			end
			table.insert(parts, { part = p, phase = g.phase, clear = clear })
		end
	end
	return parts
end

-- close by: its meshes, or all of its shapes until they are made (and where none may be). -> meshes laid
function MonsterKit.dress(model: Model): number
	local id = MonsterKit.keyOf(model)
	local w = worn[model]
	if type(id) ~= "string" or w and w.kind == "mesh" or not w and model:GetAttribute("MonsterDressed") or not client() then
		return 0
	end
	local fitted = shapesOf(model:GetAttribute("MonsterDesign")) ~= nil
	if off then
		if fitted then
			lineUp(model, "near")
		end
		return 0
	end
	local d = MonsterKit.design(id)
	if not d then
		return if pack() then 0 else later(model)
	end
	local set = ready[id]
	if not set then
		waiting[id] = waiting[id] or setmetatable({}, { __mode = "k" }) :: any
		waiting[id][model] = true
		MonsterKit.arm(id)
		if not ready[id] then
			if w and w.kind == "woven" then
				-- (it keeps its far meshes until these are made)
			elseif fitted then
				lineUp(model, "near")
			elseif away() then
				MonsterKit.veil(model)
			end
		end
		return 0
	end
	if w and dead(model) then
		return 0 -- (it falls as it is)
	end
	local parts = fitOn(model, d, set)
	if not parts then
		return later(model) -- (still streaming in)
	end
	drop(model)
	forget(model)
	put(model, "mesh", parts)
	return #parts
end

-- far off: its body on fewer joints (MonsterKit.weave), and until that is made, or where none may be, the fewest of
-- its shapes that still make it out; its blocks only where it has neither
function MonsterKit.farShapes(model: Model)
	if client() and shapesOf(model:GetAttribute("MonsterDesign")) then
		lineUp(model, "far")
	else
		MonsterKit.strip(model)
	end
end
function MonsterKit.far(model: Model)
	local id = client() and shapesOf(model:GetAttribute("MonsterDesign")) and MonsterKit.keyOf(model)
	forget(model)
	local w = worn[model]
	if w and w.kind == "woven" then
		drop(model)
		return
	end
	local d = id and not off and MonsterKit.design(id)
	-- (where the engine can't let go of what it makes, one set of each kind is all there is room for)
	if not id or not d or next(held) then
		MonsterKit.farShapes(model)
		return
	end
	local key = id .. "@far"
	local set = ready[key]
	if not set then
		waiting[key] = waiting[key] or setmetatable({}, { __mode = "k" }) :: any
		waiting[key][model] = true
		MonsterKit.arm(key)
		if not (w and w.kind == "mesh" and asked[key]) then
			lineUp(model, "far") -- (one in its near meshes keeps those until these are made)
		end
		return
	end
	if w and dead(model) then
		return -- (it falls as it is)
	end
	local parts = fitOn(model, d, set)
	if parts then
		drop(model)
		put(model, "woven", parts)
	else
		lineUp(model, "far") -- (some of it is still on its way)
	end
end

function MonsterKit.strip(model: Model)
	forget(model)
	drop(model)
	met[model] = nil
	if not worn[model] and not under[model] and not model:GetAttribute("MonsterShapes") then
		return
	end
	-- (also one not in the world yet: a scene's boss, stood up from its kind, dresses once it's there)
	put(model, nil, {})
	uncover(model)
end

-- how near a unit wears its meshes (client/KitDresser)
function MonsterKit.reach(model: Instance, base: number, phone: boolean?): number
	local design = model:GetAttribute("MonsterDesign")
	if design == "the_system" or type(design) == "string" and string.sub(design, 1, 4) == "inv_" then -- (THE SYSTEM hangs far off, and is seen)
		return MonsterKit.REACH_MONARCH
	end
	if design == nil or model:GetAttribute("Boss") then
		return base
	end
	return math.min(base, if phone then MonsterKit.REACH_PHONE else MonsterKit.REACH)
end

table.insert(MonsterKit.PACKS, "SteppePack") -- (the Hollow Steppe's: tools/blender/mk_steppe.py)
table.insert(MonsterKit.PACKS, "GotAwayPack") -- (the ones that got away: tools/blender/mk_gotaway.py)
table.insert(MonsterKit.PACKS, "SkyPack") -- (the Shattered Sky's: tools/blender/mk_sky.py)
table.insert(MonsterKit.PACKS, "SystemPack") -- (what is beneath: tools/blender/mk_system.py)

return MonsterKit
