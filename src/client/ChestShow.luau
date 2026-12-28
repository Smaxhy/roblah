--!optimize 2
--[[
	CHESTS, WEAPON BOXES AND CRYSTALS AS EACH PLAYER SEES THEM, AND THE MOMENT ONE OPENS (BitLeveling, client). The server stands a chest
	up in plain shapes (Hunter/ChestLooks.stand) and decides who opened it and what was in it
	(HunterLive/Dungeon.openChest). Everything you SEE of it is here, on your own screen only: with four of you
	in a Gate the chest is shut for the others until they open it themselves.

		Show.start(ctx)          ctx: { sound = fn(id, at, volume, pitch) }   finds the chests and keeps them
		Show.take(card, done)    what a chest held (server/Opened's card, card.chest = the chest's ChestId): it
		                         opens, and done() is called when you have seen what came out. false: no such
		                         chest here, say it at once
		Show.at(pos)             the chest at that spot, or nil        Show.wait(pos)   seconds until it bursts
		Show.step(dt)            a frame (start calls it)              Show.all()       (tests)

	THE OPENING, about a second and a quarter: the lock gives; the lid swings on its hinge, and before anything
	else light comes out of the gap, in the colour of the best thing inside; coins and stones leap out and come
	to you; the thing itself rises, turns once, and flies to you. The better it is, the longer the chest holds
	its breath first. You can walk and fight on the whole time: nothing is taken from your hands. It stays open
	and empty after.

	WHAT FALLS (Hunter/ChestLooks.drop: one unseen part with the plain shapes in it). A mana crystal leaps out of
	what fell, comes down and turns slowly over the floor; it breaks into splinters when it is taken. A weapon
	box comes down flat on its back, stands up on end, and opens like the case it is: the server has taken the
	box away by then, so the one you see open is your own (card.case: HunterLive/ChestStand.card). A vein breaks
	when it is mined.

	WHERE IT IS goes with its unseen Body: the server may lift a chest and let it down again.
	WHAT A CHEST IS MADE OF HERE. Near you its Blender meshes are laid over the plain shapes (which are only
	unseen, never moved away for good); where a place builds no meshes the plain shapes open the same way, on
	the same hinge. A closed one catches the light now and then. A chest that BREATHES is not a chest.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = (ReplicatedStorage :: any):WaitForChild("LifeSim")
local Looks = require(Shared.Hunter.ChestLooks) :: any
local Opened = require(Shared.Hunter.Opened) :: any

local Show = {}
Show.NEAR = 170 -- studs: closer than this it wears its meshes
Show.MOVE = 85 -- and what turns by itself turns
Show.OPEN = 45 -- you stand no farther than this when it opens (else what was in it is just said)
Show.TIME = 1.15 -- seconds from the lock to the lid lying back
Show.BREATH = { 0, 0, 0.12, 0.3, 0.55, 0.85 } -- before that: longer for the better
Show.RISE, Show.TURN, Show.FLY = 0.5, 0.85, 1.42 -- when the thing comes up, stands turning, and leaves
Show.HOME = 0.26 -- seconds it flies
Show.FALL, Show.LIE, Show.UP = 0.42, 0.2, 0.36 -- a weapon box: comes down, lies there, stands up
Show.LEAP = 0.62 -- a crystal: out of what fell and down
Show.EMPTY = 4 -- seconds an empty weapon box stands there
Show.TURN_NEAR = 60 -- studs: closer than this a crystal turns

local V3 = Vector3.new
local IDENT = CFrame.identity
local GOLD = Color3.fromRGB(255, 206, 96) -- art: what coins are made of, wherever they come out
local WHITE = Color3.new(1, 1, 1)

local ctx: any = {}
local all: { [Instance]: any } = {}
local clock = 0

local mods: { [string]: any } = {}
local function sibling(name: string, from: Instance?): any
	local m = mods[name]
	if m == nil then
		local ok, got = pcall(function()
			return require((from or script.Parent):WaitForChild(name, 5) :: any)
		end)
		m = if ok and got then got else false
		mods[name] = m
	end
	return m or nil
end
local function fx(): any
	return sibling("CombatFx")
end
local function sound(id: string, at: Vector3, volume: number, pitch: number?)
	if ctx.sound then
		pcall(ctx.sound, id, at, volume, pitch or 1)
	end
end
local function reduced(): boolean
	local Motion = sibling("Motion", script.Parent:FindFirstChild("UI"))
	return Motion ~= nil and Motion.reduced ~= nil and Motion.reduced() == true
end
local function eye(): Vector3?
	local cam = Workspace.CurrentCamera
	return cam and cam.CFrame.Position
end
local function body(): BasePart?
	local me = Show.me()
	local ch = me and me.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- where what is only an effect lives (this client's own)
local folder: Instance? = nil
local function holder(): Instance
	if not folder or folder.Parent == nil then
		local f = Instance.new("Folder")
		f.Name = "ChestShow"
		f:SetAttribute("ClientScene", true) -- (client/KitDresser dresses a weapon in here as this client's own)
		f.Parent = Workspace
		folder = f
	end
	return folder :: Instance
end

-- ── one chest ────────────────────────────────────────────────────────────────
local function put(list: { any }, joint: number, cf: any, at: CFrame)
	for _, e in list do
		if e.joint == joint then
			if cf then
				e.part.CFrame = at * cf * e.cf
			end
			local hide = if cf then 0 else 1
			if e.gone ~= hide then
				e.gone = hide
				e.part.LocalTransparencyModifier = hide
			end
		end
	end
end
local function unlay(c: any)
	if c.laid then
		for _, e in c.laid do
			e.part:Destroy()
		end
		c.laid = nil
	end
	if c.box then
		c.box:Destroy()
		c.box = nil
	end
	c.last = {}
	for _, e in c.plain do
		e.gone = nil
	end
end
-- everything where it belongs at `k` of the way open
local function pose(c: any, k: number, tilt: number?)
	local P = Looks.pose(c.d, k, if c.near and next(c.d.spins) then clock else nil)
	if tilt and c.lid and P[c.lid] then
		local at = c.d.joints[c.lid].at
		P[c.lid] = P[c.lid] * CFrame.new(at) * (if c.case then CFrame.Angles(0, -tilt, 0) else CFrame.Angles(-tilt, 0, 0)) * CFrame.new(-at)
	end
	c.k = k
	for i in c.d.joints do
		local cf: any = P[i]
		if i == c.loot then
			cf = if c.full then cf else false
		end
		if cf ~= c.last[i] then
			c.last[i] = cf
			put(c.laid or c.plain, i, cf, c.at)
			if c.extra then
				put(c.extra, i, cf, c.at)
			end
		end
	end
end
Show.pose = pose

local function lay(c: any)
	local pieces = Looks.pieces(c.id)
	if not pieces then
		Looks.arm(c.id)
		return
	end
	local box = Instance.new("Folder")
	box.Name = "Meshes"
	local o = { trim = c.model:GetAttribute("LookTrim"), gem = c.model:GetAttribute("LookGem") }
	local laid = {}
	for i, piece in pieces do
		local p = piece.part:Clone()
		local colour = Looks.slotColor(piece, o)
		if colour then
			p.Color = colour
		end
		p.CFrame = c.at * piece.cf
		p.Parent = box
		laid[i] = { part = p, joint = piece.joint, cf = piece.cf }
	end
	for _, e in c.plain do
		e.part.LocalTransparencyModifier = 1
	end
	c.box, c.laid, c.last = box, laid, {}
	if c.extra then
		for _, e in c.extra do
			e.part:Destroy()
		end
		c.extra = nil
	end
	box.Parent = c.model
	pose(c, c.k)
end

local function idOf(uid: number): string
	return "," .. tostring(uid) .. ","
end
-- (whose screen this is; tests look over somebody else's shoulder)
function Show.me(): any
	return Players.LocalPlayer
end
local function mine(c: any): boolean
	local by = c.model:GetAttribute("OpenedBy")
	local me = Show.me()
	return me ~= nil and type(by) == "string" and string.find(by, idOf(me.UserId), 1, true) ~= nil
end

local function adopt(model: Instance)
	local id = model:GetAttribute(Looks.TAG)
	local d = type(id) == "string" and Looks.design(id)
	local at = d and Looks.origin(model)
	if not at then
		return
	end
	local c: any = all[model]
	if c then
		-- (more of it came down, or it was put down again)
		unlay(c)
	else
		c = { model = model, id = id, d = d, k = 0, open = false, next = clock + 1 + math.random() * 3 }
		all[model] = c
	end
	c.at, c.base = at, at
	c.lid, c.loot = d.of.lid, d.of.loot
	c.last, c.plain = {}, {}
	c.dirty = false
	c.drop = model:IsA("BasePart")
	c.gem = model:GetAttribute("LookGem")
	c.case = d.raw.case ~= nil
	c.stone = c.drop and d.of.stone ~= nil and not d.raw.case and id ~= "vein"
	if c.drop and not c.born then
		-- (how long ago it fell: only a new one is seen to land)
		local b = tonumber(model:GetAttribute("Born"))
		c.born = clock - (if b then math.clamp(Workspace:GetServerTimeNow() - b, 0, 1e4) else 1e4)
		c.phase = math.random() * 6
	end
	c.body = if c.drop then model else model:FindFirstChild("Body")
	c.stood = c.body.CFrame
	for _, p in model:GetChildren() do
		local j = p:IsA("BasePart") and d.of[p.Name]
		-- (where it belongs is the design's to say, never where it was found: a chest may be on its way down from
		-- the roof when you first see it)
		local home = j and Looks.home(id, p:GetAttribute("N"))
		if home then
			table.insert(c.plain, { part = p, joint = j, cf = home })
		end
	end
	if not c.watch then
		c.watch = { model.ChildAdded:Connect(function(x: Instance)
			-- (its own parts only: what else hangs on it, a halo or a chain, is somebody else's)
			if x:IsA("BasePart") and (d.of[x.Name] or x.Name == "Body") then
				c.dirty = true
			end
		end) }
	end
	pose(c, if c.open then 1 else c.k)
end
local function forget(model: Instance)
	local c = all[model]
	if not c then
		return
	end
	all[model] = nil
	for _, w in c.watch or {} do
		w:Disconnect()
	end
	if c.drop and not c.taken and not c.case then
		Show.broke(c)
	end
	unlay(c)
	if c.show then
		Show.finish(c)
	end
end
Show.forget = forget
-- THE SERVER MAY MOVE A CHEST (one that hangs under a roof and is let down: HunterLive/DungeonLast): its unseen
-- Body says where it is, which nobody here ever moves. What is seen of it goes along, every step of the way
local function follow(c: any)
	local b = c.body
	local now = b and b.CFrame
	if not now or now == c.stood then
		return
	end
	c.stood = now
	local at = Looks.origin(c.model)
	if at then
		c.at, c.base = at, at
		c.last = {}
		pose(c, c.k)
	end
end

-- ── what fell ────────────────────────────────────────────────────────────────
-- where it is seen now, next to where it lies
local function smooth(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function drift(c: any): CFrame?
	local age = clock - c.born
	if c.stone then
		local far = c.far or 0
		if far > Show.TURN_NEAR and age > Show.LEAP then
			return nil
		end
		local u = math.clamp(age / Show.LEAP, 0, 1)
		local high = if u < 0.7 then 2.7 * math.sin(u / 0.7 * math.pi) else 0.5 * math.sin((u - 0.7) / 0.3 * math.pi)
		return CFrame.new(0, 0.32 + high + 0.1 * math.sin(clock * 1.7 + c.phase) * u, 0) * CFrame.Angles(0, clock * 0.8 + c.phase - (1 - u) * (1 - u) * 9, 0)
	elseif c.case then
		local lie = Show.FALL + Show.LIE
		if age > lie + Show.UP + 0.2 then
			return if c.up then nil else IDENT
		end
		local back = c.d.body.Z / 2
		local up = smooth((age - lie) / Show.UP)
		-- (it comes up past the upright a little, and settles)
		local lean = (1 - up) * math.pi / 2 - math.sin(math.clamp((age - lie - Show.UP * 0.7) / 0.35, 0, 1) * math.pi) * 0.05
		local high = 4.4 * math.max(0, 1 - (age / Show.FALL) ^ 2)
		return CFrame.new(0, high, 0) * CFrame.new(0, 0, -back) * CFrame.Angles(-lean, 0, 0) * CFrame.new(0, 0, back)
	end
	return nil
end
local function float(c: any)
	local off = drift(c)
	if not off then
		return
	end
	local age = clock - c.born
	c.at = c.base * off
	c.last = {}
	pose(c, c.k)
	if c.case then
		local foot = c.base.Position
		if age >= Show.FALL and not c.hit then
			c.hit = true
			if age < Show.FALL + 0.3 then
				sound("metal.clang", foot, 0.4, 0.8)
				local F = fx()
				if F then
					F.puff("dust", foot + V3(0, 0.3, 0), 7, WHITE, 1)
				end
			end
		end
		if age > Show.FALL + Show.LIE + Show.UP + 0.2 then
			c.up = true
		end
	end
end
-- a crystal or a vein is gone: somebody stood there and took it, so it breaks (left lying too long, or cleared
-- away with the place, it is only gone)
function Show.broke(c: any)
	local at = c.at.Position
	local near = false
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and (root.CFrame.Position - at).Magnitude < 16 then
			near = true
		end
	end
	local e = eye()
	if not near or not e or (e - at).Magnitude > 90 then
		return
	end
	local color = c.gem or WHITE
	local S = sibling("Shards")
	if S then
		S.burst(at + V3(0, c.d.body.Y * 0.45, 0), color, if c.stone then 5 + 2 * (tonumber(string.sub(c.id, 4)) or 1) else 16, if c.stone then 0.8 + c.d.body.Y * 0.12 else 1.5, c.base.Position.Y)
	end
	if not c.stone then
		sound("frost.shatter", at, 0.5, 0.9)
	end
end
-- in a group a drop stays for the others when you have had yours: not on your screen
local function had(c: any): boolean
	local by = c.model:GetAttribute("TakenBy")
	local me = Show.me()
	return me ~= nil and type(by) == "string" and string.find(by, idOf(me.UserId), 1, true) ~= nil
end
local function takeAway(c: any)
	if not c.case then
		Show.broke(c)
	end
	c.taken = true
	unlay(c)
	for _, e in c.plain do
		e.part.LocalTransparencyModifier = 1
	end
	for _, x in c.model:GetChildren() do
		if x:IsA("Light") or x:IsA("Sparkles") then
			x.Enabled = false
		end
	end
end

-- ── the show ─────────────────────────────────────────────────────────────────
-- how good what is in it is, 1 to 6
local function gradeOf(first: any, card: any): number
	local r = math.clamp(math.floor(tonumber(first.rank) or tonumber(card.rank) or 1), 1, 6)
	if first.kind ~= "item" and first.kind ~= "core" then
		r = math.min(r, 2)
	end
	if first.shiny or (tonumber(first.stars) or 0) >= 4 then
		r = math.max(r + 1, 5)
	end
	return math.clamp(r, 1, 6)
end

-- the thing itself, to be held up: a Model, or nil (money and crystals are only what leaps out)
local function thing(first: any): (Model?, number)
	if first.kind ~= "item" or type(first.id) ~= "string" then
		return nil, 1
	end
	local Items = sibling("ItemPreview", script.Parent:FindFirstChild("UI"))
	if not Items then
		return nil, 1
	end
	local m: Model? = nil
	local ok, why = pcall(function()
		if Items.weaponId(first.id) then
			local Racks = sibling("WeaponRacks")
			local W = Racks and Racks.stand()
			local Ready = sibling("FigureReady")
			m = W and W.put(holder(), first.id, IDENT, { fine = true, plain = Ready ~= nil and Ready.refused("arms") or nil, name = "Prize" })
		elseif Items.worn then
			m = Items.worn(first.id)
			if m then
				m.Name = "Prize"
				m.Parent = holder()
			end
		end
	end)
	if not ok then
		warn("[ChestShow] what was in it: " .. tostring(why))
	end
	if not ok or not m then
		return nil, 1
	end
	-- (its middle and its length by what is seen of it)
	local lo, hi = V3(1e9, 1e9, 1e9), V3(-1e9, -1e9, -1e9)
	for _, p in (m :: Model):GetDescendants() do
		if p:IsA("BasePart") and (p.Transparency < 0.98 or p:GetAttribute("WeaponPiece") ~= nil or p:GetAttribute("GarbMesh") ~= nil) then
			local cf, half = p.CFrame, p.Size / 2
			local x, y, z = cf.RightVector * half.X, cf.UpVector * half.Y, cf.LookVector * half.Z
			local reach = V3(math.abs(x.X) + math.abs(y.X) + math.abs(z.X), math.abs(x.Y) + math.abs(y.Y) + math.abs(z.Y), math.abs(x.Z) + math.abs(y.Z) + math.abs(z.Z))
			lo, hi = lo:Min(cf.Position - reach), hi:Max(cf.Position + reach)
		end
	end
	if lo.X > hi.X then
		(m :: Model):Destroy()
		return nil, 1
	end
	-- (held by its middle)
	local middle = Instance.new("Part")
	middle.Name = "Middle"
	middle.Size = V3(0.1, 0.1, 0.1)
	middle.Transparency = 1
	middle.Anchored, middle.CanCollide, middle.CanTouch, middle.CanQuery, middle.CastShadow = true, false, false, false, false
	middle.CFrame = CFrame.new((lo + hi) / 2)
	middle.Parent = m;
	(m :: Model).PrimaryPart = middle
	local size = hi - lo
	return m, math.min(3.6 / math.max(size.X, size.Y, size.Z, 0.1), 1.6)
end

local function light(c: any, s: any)
	-- light out of the gap: three soft sheets that fan up as the lid goes, brightest first
	local mouth = c.d.marks.mouth or V3(0, 1.6, 0)
	local w = if c.case then c.d.body.Y * 0.62 else c.d.body.X
	local p = Instance.new("Part")
	p.Name = "ChestLight"
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = V3(0.2, 0.2, 0.2)
	-- (a case opens to its front, and its light falls out along the whole of it)
	s.face = if c.case then CFrame.fromMatrix(mouth, V3(0, 1, 0), V3(0, 0, 1), V3(1, 0, 0)) else CFrame.new(mouth)
	p.CFrame = c.at * s.face
	s.sheets = {}
	for i, lean in { -0.42, 0, 0.42 } do
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.CFrame = CFrame.new(lean * w * 0.5, -0.15, 0.1)
		b.CFrame = CFrame.new(lean * w * 1.15, 2.7 + (if i == 2 then 0.9 else 0), 0.7)
		a.Parent, b.Parent = p, p
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a, b
		beam.Color = ColorSequence.new(WHITE:Lerp(s.color, 0.55), s.color)
		beam.Width0, beam.Width1 = w * 0.3, w * 0.62
		beam.FaceCamera = true
		beam.LightEmission, beam.LightInfluence = 1, 0
		beam.Segments = 1
		beam.Transparency = NumberSequence.new(1)
		beam.Parent = p
		table.insert(s.sheets, beam)
	end
	p.Parent = holder()
	s.lamp = p
end
local function shine(s: any, a: number)
	local v = math.floor(math.clamp(a, 0, 1) * 20) / 20
	if s.shone == v then
		return
	end
	s.shone = v
	local q = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 - 0.85 * v), NumberSequenceKeypoint.new(0.4, 1 - 0.5 * v), NumberSequenceKeypoint.new(1, 1) })
	for _, b in s.sheets or {} do
		b.Transparency = q
	end
end

-- a coin, or a splinter of the rank's own crystal
local function bit(s: any, stone: boolean): { any }
	if stone then
		local pieces = Looks.pieces("shard1")
		local list = {}
		if pieces then
			for _, piece in pieces do
				table.insert(list, { part = piece.part:Clone(), cf = piece.cf })
			end
		else
			list = Looks.solids("shard1", {})
		end
		for _, e in list do
			e.part.Color = e.part.Color:Lerp(s.stone, 0.8)
			e.part.Parent = holder()
		end
		return list
	end
	local p = Instance.new("Part")
	p.Name = "Coin"
	p.Shape = Enum.PartType.Cylinder
	p.Size = V3(0.09, 0.44, 0.44)
	p.Color = GOLD
	p.Material = Enum.Material.Metal
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Parent = holder()
	return { { part = p, cf = IDENT } }
end
local function leap(c: any, s: any)
	local n = if s.low then 5 else 8
	n += (if s.grade >= 4 then 4 else 0) + (if c.d.body.X > 5.5 then 5 else 0)
	s.bits = {}
	local r = Random.new()
	for i = 1, n do
		local side = V3(r:NextNumber(-1, 1) * c.d.body.X * 0.62, 0, if c.case then r:NextNumber(0.5, 1) * 3 else r:NextNumber(-0.25, 1) * 2.6)
		table.insert(s.bits, {
			list = bit(s, i % 3 == 0 and (s.card.crystals or 0) + (s.card.shards or 0) > 0 or i % 5 == 0),
			at = s.mouth + c.at:VectorToWorldSpace(V3(side.X * 0.3, 0.1, 0)), by = c.at:VectorToWorldSpace(side), up = r:NextNumber(2.2, 4.2),
			from = s.t + (i - 1) * 0.022, air = r:NextNumber(0.42, 0.6), spin = V3(r:NextNumber(-9, 9), r:NextNumber(-9, 9), r:NextNumber(-9, 9)),
		})
	end
end

function Show.finish(c: any)
	local s = c.show
	if not s then
		return
	end
	c.show = nil
	for _, b in s.bits or {} do
		for _, e in b.list do
			e.part:Destroy()
		end
	end
	if s.lamp then
		s.lamp:Destroy()
	end
	if s.prize then
		s.prize:Destroy()
	end
	c.full = false
	c.open = true
	if all[c.model] == c then
		if c.extra then
			for _, e in c.extra do
				e.part:Destroy()
			end
			c.extra = nil
		end
		pose(c, 1)
	end
	if s.done then
		local done = s.done
		s.done = nil
		task.spawn(done)
	end
end

local function settle(s: any, c: any)
	s.mouth = (c.at * CFrame.new(c.d.marks.mouth or V3(0, 1.6, 0))).Position
	if s.lamp then
		s.lamp.CFrame = c.at * s.face
	end
end
local function begin(c: any, card: any, done: any)
	local first = Opened.first(card) or {}
	local grade = gradeOf(first, card)
	local s: any = { t = 0, card = card, done = done, grade = grade, breath = Show.BREATH[grade], beats = {} }
	s.color = if first.kind == "item" or first.kind == "core" then Looks.rankColor(first.rank or card.rank) else GOLD
	s.stone = Looks.rankColor(card.rank)
	s.mouth = (c.at * CFrame.new(c.d.marks.mouth or V3(0, 1.6, 0))).Position
	local F = fx()
	s.low = F ~= nil and F.quality ~= nil and F.quality().low == true
	s.prize, s.scale = thing(first)
	if s.prize then
		-- (it is made now, so its meshes are on it when it comes up; until then it lies deep under the floor)
		s.prize:PivotTo(CFrame.new(s.mouth - V3(0, 60, 0)))
	end
	c.show = s
	c.full = true
	if not c.laid and c.loot then
		-- (the plain version's gold is only made when somebody looks in)
		c.extra = Looks.solids(c.id, { joint = "loot", gem = s.stone })
		for _, e in c.extra do
			e.part.CFrame = c.at * e.cf
			e.part.Parent = holder()
		end
	end
	light(c, s)
	if s.breath > 0 then
		sound("arcane.shimmer", s.mouth, 0.35 + 0.06 * grade, 0.8)
	end
	if card.what == "hoard" or grade >= 5 then
		sound("chain.clink", s.mouth, 0.5, 0.9)
	end
	return s
end

-- A WEAPON BOX is gone from the world the moment you open it (it was yours, or yours too): the one that opens
-- is made here, where it stood, and turns its front to you while its latches spring
local function box(card: any, done: () -> ()): boolean
	local case = card.case
	if type(case) ~= "table" or not Looks.has(case.id) or typeof(case.at) ~= "CFrame" then
		return false
	end
	local me = body()
	if reduced() or not me or (me.CFrame.Position - case.at.Position).Magnitude > Show.OPEN then
		return false
	end
	local model, solid = Looks.stand(case.id, case.at, { name = "OpenCase", gem = case.gem, parent = holder() })
	solid.CanCollide, solid.CanQuery, solid.CanTouch = false, false, false
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		end
	end
	adopt(model)
	local c = all[model]
	if not c then
		model:Destroy()
		return false
	end
	c.own, c.near, c.up = true, true, true
	lay(c)
	local s = begin(c, card, done)
	local to = me.CFrame.Position - case.at.Position
	local now = case.at.LookVector * -1 -- (its front)
	local turn = math.atan2(to.X, to.Z) - math.atan2(now.X, now.Z)
	s.turn = (turn + math.pi) % (2 * math.pi) - math.pi
	return true
end

function Show.take(card: any, done: () -> ()): boolean
	if card and card.case then
		return box(card, done)
	end
	local want = card and card.chest
	if want == nil then
		return false
	end
	for model, c in all do
		if model:GetAttribute("ChestId") == want and not c.show and not c.open then
			local me = body()
			if reduced() or not me or (me.CFrame.Position - c.at.Position).Magnitude > Show.OPEN then
				-- (too far off to see, or you asked for no such things: it stands open at once)
				c.open = true
				pose(c, 1)
				return false
			end
			begin(c, card, done)
			return true
		end
	end
	return false
end
function Show.at(pos: Vector3): any
	for _, c in all do
		local d = c.at.Position - pos
		if math.abs(d.X) + math.abs(d.Z) < 3 and math.abs(d.Y) < 8 then
			return c
		end
	end
	return nil
end
function Show.wait(pos: Vector3): number
	local c = Show.at(pos)
	local s = c and c.show
	return if s then math.max(0, s.breath + Show.TIME * 0.5 - s.t) else 0
end
function Show.all(): any
	return all
end

-- once each, as its moment passes
local function beat(s: any, name: string, at: number, now: number): boolean
	if now >= at and not s.beats[name] then
		s.beats[name] = true
		return true
	end
	return false
end
local function home(s: any): Vector3
	local me = body()
	return if me then me.CFrame.Position + V3(0, 0.4, 0) else s.mouth
end

local function play(c: any, dt: number)
	local s = c.show
	s.t += dt
	local F = fx()
	local me = body()
	-- (you left, or the Gate closed: it is said at once)
	if c.model.Parent == nil or not me or (me.CFrame.Position - c.at.Position).Magnitude > Show.OPEN * 1.6 then
		Show.finish(c)
		return
	end
	if s.turn and not s.turned then
		local u = math.clamp(s.t / 0.3, 0, 1)
		c.at = c.base * CFrame.Angles(0, s.turn * smooth(u), 0)
		c.last = {}
		settle(s, c)
		s.turned = u >= 1
	end
	local t = s.t - s.breath
	local k = math.clamp(t / Show.TIME, 0, 1)
	if t < 0 then
		-- it holds its breath: the lid stirs, and light finds the gap
		local a = s.t / s.breath
		local shiver = (math.noise(s.t * 17, 0.5) * 0.5 + 0.5) * a * math.rad(if c.d.body.X > 5.5 then 1.6 else 2.4)
		pose(c, 0, shiver)
		shine(s, a * 0.35)
		return
	end
	if beat(s, "lock", 0, t) then
		sound("metal.clang", s.mouth, 0.42, 1.25)
		sound("chain.clink", s.mouth, 0.4, 1.1)
		if F then
			F.puff("metal", s.mouth + V3(0, -0.3, 0), 5, GOLD, 0.6)
		end
	end
	if beat(s, "lid", Show.TIME * 0.24, t) then
		sound(if string.sub(c.id, 1, 4) == "room" or c.id == "case1" or c.id == "case2" then "plant.creak" else "earth.scrape", s.mouth, 0.4, if c.case then 1.25 else 0.95)
		sound(if s.grade >= 5 then "holy.rise" elseif s.grade >= 3 then "arcane.rise" else "heal.sparkle", s.mouth, 0.3 + 0.06 * s.grade, 1)
	end
	if beat(s, "burst", Show.TIME * 0.5, t) then
		leap(c, s)
		sound("armor.rattle", s.mouth, 0.45, 1.35)
		if F then
			F.puff("motes", s.mouth, 8 + 3 * s.grade, s.color, 0.9)
			if s.grade >= 4 then
				F.puff("star", s.mouth + V3(0, 0.6, 0), 1, s.color, 0.8)
			end
			if s.grade >= 4 or c.d.body.X > 5.5 then
				F.light(s.mouth + V3(0, 1, 0), s.color, 3, 5, 16, 0.9)
			end
		end
	end
	pose(c, k)
	-- the light leads: it is there before the lid is up, and goes when the thing has left
	local open = math.clamp((t / Show.TIME - 0.2) / 0.25, 0, 1)
	local last = if s.prize then Show.FLY else Show.TIME
	shine(s, open * (1 - math.clamp((t - last * 0.72) / (last * 0.3), 0, 1)))
	-- coins and stones: up, over, and to you
	local to = home(s)
	for i = #(s.bits or {}), 1, -1 do
		local b = s.bits[i]
		local u = (s.t - b.from) / b.air
		local here: Vector3
		if u < 1 then
			u = math.max(0, u)
			here = b.at + b.by * u + V3(0, b.up * math.sin(math.min(1, u) * math.pi * 0.62), 0)
			b.top = here
		else
			local v = math.min(1, (u - 1) * b.air / 0.24)
			here = (b.top or b.at):Lerp(to, v * v)
			if v >= 1 then
				for _, e in b.list do
					e.part:Destroy()
				end
				table.remove(s.bits, i)
				continue
			end
		end
		local cf = CFrame.new(here) * CFrame.Angles(b.spin.X * s.t, b.spin.Y * s.t, b.spin.Z * s.t)
		for _, e in b.list do
			e.part.CFrame = cf * e.cf
		end
	end
	-- the thing itself
	local over = Show.TIME + 0.05
	if s.prize then
		over = Show.FLY + Show.HOME
		if s.prize.Parent == nil then
			s.prize = nil
		elseif t >= Show.RISE then
			local up = math.clamp((t - Show.RISE) / 0.42, 0, 1)
			up = 1 - (1 - up) ^ 3
			local high = 1.9 + s.scale * 0.6
			-- (out of a chest it comes up; out of a case it comes forward, off its velvet)
			local at = if c.case then s.mouth + V3(0, 0.5 * up, 0) + c.at:VectorToWorldSpace(V3(0, 0, 2.1 * up)) else s.mouth + V3(0, -0.5 + (high + 0.5) * up, 0) + c.at:VectorToWorldSpace(V3(0, 0, 0.7 * up))
			local turn = math.clamp((t - Show.RISE) / (Show.FLY - Show.RISE), 0, 1)
			turn = (turn - math.sin(turn * math.pi * 2) / (math.pi * 2) * 0.6) * math.pi * 2
			local size = s.scale * (0.35 + 0.65 * up)
			if t >= Show.FLY then
				local v = math.clamp((t - Show.FLY) / Show.HOME, 0, 1)
				at = at:Lerp(to, v * v)
				size *= 1 - 0.75 * v * v
				if beat(s, "home", 0, 0) then
					sound("equip.gear", to, 0.6, 1)
				end
			end
			if beat(s, "prize", 0, 0) then
				sound("ab.flourish.blade", s.mouth, 0.4, 1.05)
			end
			if math.abs((s.sized or 0) - size) > 0.02 then
				s.sized = size
				pcall(function()
					s.prize:ScaleTo(math.max(0.05, size))
				end)
			end
			-- (a little leaned, its broad side going round once: long things stand up out of the chest)
			s.prize:PivotTo(CFrame.new(at) * c.at.Rotation * CFrame.Angles(0, turn, 0) * CFrame.Angles(0, 0, math.rad(-18)))
		end
	end
	if t >= over then
		if F then
			F.puff("motes", to, 6, s.color, 0.6)
		end
		Show.finish(c)
	end
end

-- ── keeping them ─────────────────────────────────────────────────────────────
local function roots(): { Instance }
	local out = {}
	for _, name in { "Dungeons", "BitLevelingLive" } do
		local r = Workspace:FindFirstChild(name)
		if r then
			table.insert(out, r)
			local fell = r:FindFirstChild("Crystals")
			if fell then
				table.insert(out, fell)
			end
		end
	end
	return out
end
local lookAt = 0
function Show.look()
	local e = eye()
	for _, r in roots() do
		for _, m in r:GetChildren() do
			if not all[m] and m:GetAttribute(Looks.TAG) ~= nil then
				adopt(m)
			end
		end
	end
	for model, c in all do
		if model.Parent == nil or not model:IsDescendantOf(Workspace) then
			forget(model)
			continue
		end
		if c.dirty and not c.show then
			adopt(model)
		end
		follow(c)
		if c.drop and not c.taken and had(c) then
			takeAway(c)
		end
		if c.taken then
			continue
		end
		local far = if e then (e - c.at.Position).Magnitude else 0
		c.far = far
		c.near = far < Show.MOVE
		if far < Show.NEAR then
			if not c.laid and not c.show then
				lay(c)
			end
		elseif c.laid and far > Show.NEAR * 1.3 and not c.show then
			unlay(c)
			for _, x in c.plain do
				x.part.LocalTransparencyModifier = 0
			end
			pose(c, c.k)
		end
		-- (opened by you, and nothing came to be shown of it: it stands open)
		if not c.drop and not c.open and not c.show and mine(c) then
			c.mineAt = c.mineAt or clock
			if clock - c.mineAt > 1.5 then
				c.open = true
				pose(c, 1)
			end
		end
	end
	if next(all) and not Looks.pieces("shard1") then
		Looks.arm("shard1")
	end
end
function Show.step(dt: number)
	clock += dt
	if clock >= lookAt then
		lookAt = clock + 0.3
		Show.look()
	end
	for model, c in all do
		if model.Parent == nil then
			forget(model) -- (taken this very moment: a crystal breaks now, not at the next look)
			continue
		elseif c.taken then
			continue
		end
		if c.laid or c.near or c.show then
			follow(c)
		end
		if c.own and c.open and not c.show then
			-- (an empty box stands a while, and sinks away)
			c.gone = (c.gone or 0) + dt
			local u = (c.gone - Show.EMPTY) / 0.7
			if u >= 1 then
				forget(model)
				model:Destroy()
				continue
			elseif u > 0 then
				c.at = c.at * CFrame.new(0, -c.d.hi.Y * 1.1 * dt / 0.7, 0)
				c.last = {}
				pose(c, 1)
			end
			continue
		end
		if c.drop and c.near and not c.show then
			float(c)
		end
		if c.show then
			local ok, err = pcall(play, c, dt)
			if not ok then
				warn("[ChestShow] " .. tostring(err))
				Show.finish(c)
			end
		elseif c.near then
			if c.model:GetAttribute("Breathes") then
				pose(c, 0, math.max(0, math.sin(clock * 1.9)) * math.rad(5))
			elseif next(c.d.spins) and not c.open then
				pose(c, c.k)
			end
			if not c.open and clock >= c.next then
				-- it catches the light
				c.next = clock + 2.6 + math.random() * 2.4
				local F = fx()
				local g = c.d.marks.glint
				if F and g then
					F.puff("star", (c.at * CFrame.new(g)).Position, 1, WHITE, 0.24)
				end
			end
		end
	end
end

local started = false
function Show.start(o: any?)
	ctx = o or ctx
	if started then
		return
	end
	started = true
	Looks.onReady(function()
		lookAt = 0
	end)
	RunService.Heartbeat:Connect(Show.step)
end

return Show
