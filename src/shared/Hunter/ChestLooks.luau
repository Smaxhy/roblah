--!optimize 2
--[[
	CHESTS, WEAPON CASES AND CRYSTALS: HOW THEY LOOK (BitLeveling). Our own models, made in Blender
	(tools/blender/ck_chests.py and its neighbours, packed by ck_pack.py into Hunter/ChestPack), and the same
	models as Roblox's own shapes, for a place that builds no meshes. This is the one place that knows them:
	the dungeon, the drops, the pop-up, the shop and the bag all ask here, so a thing looks the same everywhere.

		Looks.kind(big, rare, rank) -> id       which chest it is: "room1".."room6" (E to S), "boss",
		                                        "enchanted", "hollow", "red"
		Looks.has(id)   Looks.design(id) -> d   its joints, moves, colours (read once)
		Looks.stand(id, at, o) -> model, body   (server) it stands at `at` (a CFrame on the floor, its front to
		                                        +Z): an unseen solid body and the plain shapes, each named after
		                                        the joint it hangs on. o: { name, trim, gem, parent }
		Looks.drop(id, at, o) -> root           (server) the same for what lies about to be picked up: one unseen part
		                                        with the plain shapes in it (o: name, gem, trim, parent)
		Looks.crystal(rank) -> id   Looks.case(rank) -> id      a mana crystal, a weapon box ("cry1".."cry6",
		                                        "case1".."case6"); "vein": what a miner works
		Looks.solids(id, o) -> { { part, joint, cf } }    the plain shapes by themselves (o.joint: only these)
		Looks.origin(model) -> CFrame           where the design's own middle on the floor is, in the world (it goes with
		                                        the Body: the server may lift a chest and let it down)
		Looks.home(id, n) -> CFrame             where a plain shape belongs in it (its attribute N)
		Looks.pose(d, k, spin?) -> { CFrame | false }     each joint at `k` of the way open; false: it's gone
		Looks.arm(id)   Looks.pieces(id)        (client) make its meshes; the made ones, or nil: not (yet)
		Looks.onReady(fn)                       fn(id) when a design's meshes are done

	NOTHING HERE DECIDES ANYTHING: what is in a chest, and who opened it, is the server's (HunterLive/Dungeon).
	client/ChestShow lays the meshes over the plain shapes and plays the opening.
]]
local RunService = game:GetService("RunService")

local Looks = {}
local V3 = Vector3.new
local rad = math.rad

Looks.ROOM = { "room1", "room2", "room3", "room4", "room5", "room6" }
Looks.RARE = { "enchanted", "hollow", "red" }
Looks.TAG = "Look" -- (the attribute a model carries: which design it is)
Looks.CRYSTAL = { "cry1", "cry2", "cry3", "cry4", "cry5", "cry6" }
Looks.CASE = { "case1", "case2", "case3", "case4", "case5", "case6" }
-- a rank's own colour, as its crystals and its light have it
Looks.RANK = {
	Color3.fromRGB(190, 208, 226), Color3.fromRGB(110, 220, 150), Color3.fromRGB(104, 176, 255),
	Color3.fromRGB(176, 124, 255), Color3.fromRGB(255, 176, 74), Color3.fromRGB(255, 92, 96),
}
function Looks.rankColor(rank: any): Color3
	return Looks.RANK[math.clamp(math.floor(tonumber(rank) or 1), 1, 6)]
end

function Looks.crystal(rank: any): string
	return Looks.CRYSTAL[math.clamp(math.floor(tonumber(rank) or 1), 1, 6)]
end
function Looks.case(rank: any): string
	return Looks.CASE[math.clamp(math.floor(tonumber(rank) or 1), 1, 6)]
end

local function sibling(name: string): any
	return require(script.Parent:WaitForChild(name)) :: any
end

-- ── the pack ─────────────────────────────────────────────────────────────────
local book: any = nil
local function pack(): any
	if not book then
		book = require(script.Parent:WaitForChild("ChestPack")) :: any
	end
	return book
end
function Looks.has(id: any): boolean
	return type(id) == "string" and pack().designs[id] ~= nil
end
function Looks.ids(): { string }
	local out = {}
	for id in pack().designs do
		table.insert(out, id)
	end
	table.sort(out)
	return out
end
function Looks.kind(big: any, rare: any, rank: any): string
	if rare then
		return if Looks.has(rare) then rare else "hollow"
	end
	return if big then "boss" else Looks.ROOM[math.clamp(math.floor(tonumber(rank) or 1), 1, 6)]
end

local function hex(n: number): Color3
	return Color3.fromRGB(bit32.extract(n, 16, 8), bit32.extract(n, 8, 8), bit32.extract(n, 0, 8))
end
local function vec(t: { number }): Vector3
	return V3(t[1], t[2], t[3])
end

local designs: { [string]: any } = {}
function Looks.design(id: string): any
	local d = designs[id]
	if d then
		return d
	end
	local r = pack().designs[id]
	if not r then
		return nil
	end
	d = {
		id = id, raw = r, lo = vec(r.lo), hi = vec(r.hi), open = r.open, joints = {}, of = {}, inks = {}, moves = {}, meshes = {}, marks = {}, spins = {},
		body = if r.bw then V3(r.bw, r.bh, r.bd) else vec(r.hi) - vec(r.lo), lift = r.by or 0,
	}
	for i, j in r.joints do
		d.joints[i] = { name = j[1], at = V3(j[2], j[3], j[4]) }
		d.of[j[1]] = i
	end
	for k, at in r.marks do
		d.marks[k] = vec(at)
	end
	for i, q in r.inks do
		d.inks[i] = { name = q[1], colour = hex(q[2]), kind = q[3], slot = q[4], clear = q[5] }
	end
	for i, m in r.moves do
		local a = V3(m[4][1], m[4][2], m[4][3])
		d.moves[i] = { joint = m[1], from = m[2], to = m[3], axis = if a.Magnitude > 0 then a.Unit else V3(0, 1, 0), turn = rad(m[4][4]), shift = vec(m[5]), gone = m[6] }
	end
	for i, m in r.meshes do
		d.meshes[i] = { mesh = m[1], joint = m[2], kind = m[3], slot = m[4], at = vec(m[5]), size = vec(m[6]), colour = hex(m[7]), clear = m[8] }
	end
	-- (what turns by itself: "joint:degrees a second:its axis leans so far from X toward Y")
	for name, speed, lean in string.gmatch(r.spin or "", "(%w+):(-?[%d%.]+):(-?[%d%.]+)") do
		local a = rad(tonumber(lean) :: number)
		d.spins[d.of[name]] = { speed = rad(tonumber(speed) :: number), axis = V3(math.cos(a), math.sin(a), 0) }
	end
	designs[id] = d
	return d
end

-- ── opening ──────────────────────────────────────────────────────────────────
-- each joint's own turn and shift, in the design's space
function Looks.pose(d: any, k: number, spin: number?): { any }
	local out: { any } = {}
	for i, j in d.joints do
		local cf: any = CFrame.identity
		local s = spin and d.spins[i]
		if s then
			cf = CFrame.new(j.at) * CFrame.fromAxisAngle(s.axis, s.speed * (spin :: number)) * CFrame.new(-j.at)
		end
		out[i] = cf
	end
	for _, m in d.moves do
		local u = math.clamp((k - m.from) / math.max(1e-6, m.to - m.from), 0, 1)
		if u > 0 and out[m.joint] then
			if u >= 1 and m.gone then
				out[m.joint] = false
			else
				u = u * u * (3 - 2 * u)
				local p = d.joints[m.joint].at
				out[m.joint] = CFrame.new(p + m.shift * u) * CFrame.fromAxisAngle(m.axis, m.turn * u) * CFrame.new(-p) * out[m.joint]
			end
		end
	end
	return out
end

-- ── the plain shapes ─────────────────────────────────────────────────────────
-- what a slot is painted with: the theme's trim, the rank's stone, the dark in its middle and the light in it
-- (a stone's meshes are painted light and dark round its colour: a little lighter to begin with)
local DEEP = Color3.fromRGB(8, 10, 34) -- art: what a crystal's heart goes dark toward
local function slotOf(slot: string, o: any): Color3?
	if slot == "trim" then
		return o.trim
	elseif slot == "gem" then
		return o.gem
	elseif slot == "heart" then
		return o.gem and o.gem:Lerp(DEEP, 0.56)
	elseif slot == "spark" then
		return o.gem and o.gem:Lerp(Color3.new(1, 1, 1), 0.62)
	end
	return nil
end
local function inkOf(ink: any, o: any): Color3
	return slotOf(ink.slot, o) or ink.colour
end
local lists: { [string]: any } = {}
local function listOf(id: string): { any }
	local l = lists[id]
	if not l then
		l = sibling("Solids").of(Looks.rows(), id)
		lists[id] = l
	end
	return l
end
local rows: any = nil
function Looks.rows(): any
	if not rows then
		rows = {}
		for id, d in pack().designs do
			rows[id] = d.solids
		end
	end
	return rows
end
local MATERIAL: { [string]: Enum.Material } = { metal = Enum.Material.Metal, glow = Enum.Material.Neon, glass = Enum.Material.Glass, [""] = Enum.Material.SmoothPlastic }
Looks.MATERIAL = MATERIAL
Looks.SHADOW = 1.1 -- studs: a plain shape at least this long and wide casts one

function Looks.solids(id: string, o: any?): { any }
	local opts = o or {}
	local d = Looks.design(id)
	local Solids = sibling("Solids")
	local out = {}
	for n, s in listOf(id) do
		local joint = d.joints[s.group + 1]
		if (opts.joint and joint.name ~= opts.joint) or (not opts.joint and joint.name == "loot") then
			continue
		end
		local ink = d.inks[s.paint + 1]
		local p = Solids.part(s, s.size)
		local c = inkOf(ink, opts)
		p.Name = joint.name
		p.Color = Solids.shade(c.R, c.G, c.B, s.tone)
		p.Material = MATERIAL[ink.kind]
		if ink.clear > 0 then
			p.Transparency = ink.clear
		end
		local a, b, e = s.size.X, s.size.Y, s.size.Z
		p.CastShadow = ink.kind ~= "glow" and a + b + e - math.min(a, b, e) >= 2 * Looks.SHADOW
		p.Anchored = true
		p.CFrame = s.cframe
		table.insert(out, { part = p, joint = s.group + 1, cf = s.cframe, n = n })
	end
	return out
end

-- where the n-th plain shape of a design belongs, shut (in the design's own space)
function Looks.home(id: string, n: any): CFrame?
	local s = listOf(id)[n]
	return s and s.cframe
end

-- ── standing in the world (the server) ───────────────────────────────────────
function Looks.origin(model: Instance): CFrame?
	local body = if model:IsA("BasePart") then model else model:FindFirstChild("Body")
	local d = Looks.design(model:GetAttribute(Looks.TAG) :: any)
	if not (body and body:IsA("BasePart") and d) then
		return nil
	end
	return body.CFrame * CFrame.new(0, -d.body.Y / 2 - d.lift, 0)
end
local function unseen(name: string, size: Vector3, cf: CFrame, parent: Instance): BasePart
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Transparency = 1
	p.CastShadow = false
	p.Parent = parent
	return p
end
function Looks.stand(id: string, at: CFrame, o: any?): (Model, BasePart)
	local opts = o or {}
	local d = Looks.design(id)
	local model = Instance.new("Model")
	model.Name = opts.name or "Chest"
	pcall(function()
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- (it is here whole, or not at all)
	end)
	model:SetAttribute(Looks.TAG, id)
	if opts.trim then
		model:SetAttribute("LookTrim", opts.trim)
	end
	if opts.gem then
		model:SetAttribute("LookGem", opts.gem)
	end
	local body = unseen("Body", d.body, at * CFrame.new(0, d.lift + d.body.Y / 2, 0), model)
	model.PrimaryPart = body
	if d.lift > 0 then
		-- (the steps it stands on)
		unseen("Steps", V3(d.hi.X - d.lo.X, d.lift, d.hi.Z - d.lo.Z), at * CFrame.new(0, d.lift / 2, (d.hi.Z + d.lo.Z) / 2), model)
	end
	for _, s in Looks.solids(id, opts) do
		s.part.CFrame = at * s.cf
		s.part:SetAttribute("N", s.n) -- (which of the design's it is: Looks.home)
		s.part.Parent = model
	end
	model.Parent = opts.parent
	return model, body
end

function Looks.drop(id: string, at: CFrame, o: any?): BasePart
	local opts = o or {}
	local d = Looks.design(id)
	local root = Instance.new("Part")
	root.Name = opts.name or "Drop"
	root.Anchored, root.CanCollide, root.CanTouch, root.CastShadow = true, false, false, false
	root.Transparency = 1
	root.Size = d.body
	root.CFrame = at * CFrame.new(0, d.lift + d.body.Y / 2, 0)
	root:SetAttribute(Looks.TAG, id)
	root:SetAttribute("LookGem", opts.gem)
	root:SetAttribute("LookTrim", opts.trim)
	for _, s in Looks.solids(id, opts) do
		local p = s.part
		p.CFrame = at * s.cf
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		p:SetAttribute("N", s.n)
		p.Parent = root
	end
	root.Parent = opts.parent
	return root
end

-- ── the meshes (each client makes its own) ───────────────────────────────────
Looks.SLICE = 0.003 -- seconds of unpacking a frame
Looks.TRIES = 4
Looks.why = nil :: string?
Looks.stats = { meshes = 0, tris = 0 }
local ready: { [string]: any } = {}
local asked: { [string]: boolean } = {}
local tries: { [string]: number } = {}
local queue: { string } = {}
local heard: { (string) -> () } = {}
local busy = false
function Looks.onReady(fn: (string) -> ())
	table.insert(heard, fn)
end
local function pageOf(mesh: string): any
	local n = tonumber(string.sub(mesh, 2)) :: number
	local at = 1
	for i, first in pack().starts do
		if n >= first then
			at = i
		end
	end
	return require(script.Parent.ChestPack:WaitForChild("Meshes" .. at)) :: any
end
function Looks.mesh(name: string, rest: (() -> ())?): any
	local r = pageOf(name)[name]
	return sibling("KitCodec").unpack(r[5], r[1], r[2], rest)
end
local function build(id: string): (boolean, string?, boolean?)
	local d = Looks.design(id)
	local From = sibling("KitFromData")
	local since = os.clock()
	local function breathe()
		if os.clock() - since > Looks.SLICE then
			task.wait()
			since = os.clock()
		end
	end
	local entries = {}
	for i, m in d.meshes do
		local r = pageOf(m.mesh)[m.mesh]
		local mesh = Looks.mesh(m.mesh, breathe)
		breathe()
		table.insert(entries, { id .. "." .. i, "", 0, 0, r[3], r[4], 3, make = function()
			return mesh
		end })
	end
	local kit, rep = From.extra(entries)
	if not kit then
		return false, rep and rep.why, rep and rep.refused
	end
	local out = {}
	for i, m in d.meshes do
		local p = kit:FindFirstChild(id .. "." .. i)
		if p then
			p.Name = d.joints[m.joint].name
			p.Size = m.size
			p.Color = m.colour
			p.Material = MATERIAL[m.kind]
			p.Transparency = m.clear
			p.CastShadow = m.kind == "" or m.kind == "metal" and math.max(m.size.X, m.size.Y, m.size.Z) > 1.6
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = true, false, false, false, true
			p:SetAttribute("KitRole", "chest")
			p:SetAttribute("KitClient", true)
			p.Parent = nil
			out[i] = { part = p, joint = m.joint, cf = CFrame.new(m.at), slot = m.slot, colour = m.colour }
			Looks.stats.meshes += 1
			Looks.stats.tris += pageOf(m.mesh)[m.mesh][4]
		end
	end
	kit:Destroy()
	-- (one missing piece is worse than plain shapes)
	if #out ~= #d.meshes then
		return false, "some of its meshes couldn't be made"
	end
	ready[id] = out
	return true
end
local function refused(): boolean
	local From = sibling("KitFromData")
	return From.notAllowed == true
end
function Looks.arm(id: any)
	if asked[id] or not Looks.has(id) or refused() then
		return
	end
	asked[id] = true
	table.insert(queue, id)
	if busy then
		return
	end
	busy = true
	task.spawn(function()
		while #queue > 0 do
			local one = table.remove(queue, 1) :: string
			local ok, made, why, no = pcall(build, one)
			if ok and made then
				for _, fn in heard do
					task.spawn(fn, one)
				end
			else
				Looks.why = tostring(if ok then why else made)
				tries[one] = (tries[one] or 0) + 1
				if not no and not refused() and tries[one] < Looks.TRIES then
					asked[one] = nil -- (no room for it now: asked for again by whoever still wants it)
				end
			end
			task.wait()
		end
		busy = false
	end)
end
-- the made ones, as templates to copy: { { part, joint, cf, slot, colour } }
function Looks.pieces(id: string): any
	return ready[id]
end
-- (tests put stand-ins here)
function Looks.give(id: string, pieces: any)
	ready[id] = pieces
end
function Looks.slotColor(piece: any, o: any): Color3?
	-- (a slot's mesh is painted light and dark only: its colour is the part's own)
	return slotOf(piece.slot, o)
end
Looks.isClient = (function(): boolean
	local ok, v = pcall(function()
		return RunService:IsClient()
	end)
	return ok and v == true
end)()

return Looks
