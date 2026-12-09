--[[
	THE BLENDER KITS ON WHAT THIS CLIENT SEES (BitLeveling). When the kits are built on the client
	(Hunter/KitFromData: no upload), they're the client's alone: a mesh made from an EditableMesh
	doesn't replicate (Roblox's docs: an Object in a Content property replicates as a checkerboard
	placeholder). So the server builds everything from parts, as ever, and this dresses it here:
	every Hunter, NPC, monster, boss and weapon in the world, the city and the dungeons, and what the
	client builds itself (the opening, the title's party and podium, the cutscenes' extras, the
	viewports of the menus), when it appears, and all of it again as each tier of the kit arrives
	(whatever was built before the kit was ready).

	WHAT IT DRESSES. A "unit": the outermost Model with R6Look (an R6Rig Hunter), Gait (a monster:
	a boss the server marked gets its extra detail here, Monsters.bossDetail), or WeaponBase (a
	weapon on its own); and for the world, the parent of each part with a WorldRole (its siblings
	with it: a building's pieces, what a part's mesh covers). MeshLibrary.dress and WorldKit.dress
	do the work; this decides where and how.

	TWO WAYS TO HIDE A DRESSED PART.
	  scene  (in a ViewportFrame, or under an instance with ClientScene = true: the client built it)
	         the part goes Transparency 1, as the server does with a published kit.
	  live   (anything else in Workspace: the server's) the part keeps its Transparency, which the
	         server owns, and goes unseen here with LocalTransparencyModifier = 1 (client-only,
	         never replicated; shown as 1 - (1 - T) x (1 - LTM): fully transparent). Its mesh
	         follows it: the part's Transparency (a hit flash, a fade, a reveal), colour, material,
	         reflectance and size (a re-dye, an enchant's glow, a weapon swapped back to the bare
	         hand), its LocalTransparencyModifier (the camera fading your own character up close),
	         and when the part is gone (a rig rebuilt, gear changed, a weapon put away) its mesh goes
	         with it. New parts the server adds to a unit (new gear, a weapon drawn) are dressed as
	         they come.
	  A part hidden here carries KitHidden = true, so a copy of it (a viewport's clone of your
	  character) is hidden there too.
	With a published kit (in ReplicatedStorage) the server dresses its own models: live units are
	left to it, and only the client's own scenes are dressed here (when the kit is late).

		KitDresser.start(opts?)        -- client: watch Workspace and PlayerGui, and the kits arriving
		KitDresser.unitOf(part)        -- the unit a part belongs to, and its kind ("model", "world")
		KitDresser.modeOf(unit)        -- "scene", "live", or nil (not shown: leave it)
		KitDresser.dress(unit, kind?, mode?) -> meshes laid
		KitDresser.want(unit, kind?) / KitDresser.flush(budget?) / KitDresser.scan(root)
		KitDresser.again(kind?)        -- every unit seen, dressed again (a kit's tier arrived)
		KitDresser.changed(part, prop) / KitDresser.sweep()   -- a live part's sync (events call them)
		KitDresser.use(mods)           -- the modules it works with (start does this; tests hand
		                                  stand-ins, and keyOf: how an instance keys a table)
]]

local KitDresser = {}

KitDresser.BUDGET = 0.003 -- seconds of dressing a frame

local MeshLibrary: any, WorldKit: any, Monsters: any, KitFromData: any = nil, nil, nil, nil
local Workspace: any = nil
-- (an instance is its own key in Roblox; the tests' stand-in instances need a tag)
local keyOf: (Instance) -> any = function(i: Instance): any
	return i
end

-- ── units ───────────────────────────────────────────────────────────────────
local function isUnitModel(m: Instance): boolean
	return m:IsA("Model") and (m:GetAttribute("R6Look") ~= nil or m:GetAttribute("Gait") ~= nil or m:GetAttribute("WeaponBase") ~= nil)
end

function KitDresser.unitOf(p: Instance): (Instance?, string?)
	if not p:IsA("BasePart") then
		return nil, nil
	end
	if p:GetAttribute("WorldRole") ~= nil then
		local parent = p.Parent
		if parent == nil or parent == Workspace or parent:IsA("ViewportFrame") or parent:IsA("WorldModel") then
			return p, "world"
		end
		return parent, "world"
	end
	local unit = nil
	local a = p.Parent
	while a and a ~= Workspace and a ~= game do
		if a:IsA("ViewportFrame") then
			break
		end
		if isUnitModel(a) then
			unit = a
		end
		a = a.Parent
	end
	return unit, if unit then "model" else nil
end

function KitDresser.modeOf(unit: Instance): string?
	local a: Instance? = unit
	local inWorld = false
	while a do
		if a:IsA("ViewportFrame") then
			return "scene"
		end
		if a:GetAttribute("ClientScene") then
			return "scene"
		end
		if a == Workspace then
			inWorld = true
		end
		a = a.Parent
	end
	return if inWorld then "live" else nil
end

-- ── live: hidden on this client only, its mesh kept in step ──────────────────
local records: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any -- part -> { part, mesh, base, conns }
local queued: { [any]: any } = {} -- unit -> { unit, kind }
local seen: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
local bossWatched: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function meshAlpha(rec: any, t: number): number
	-- (a part only its mesh draws, KitOnly or a socket, is 1 as a part: its mesh shows unless the
	-- part is made to show at all)
	if rec.base >= 0.95 then
		return if t >= 0.95 then 0 else t
	end
	return t
end

local function drop(rec: any)
	local k = keyOf(rec.part)
	if records[k] ~= rec then
		return
	end
	records[k] = nil
	for _, c in rec.conns do
		pcall(function()
			c:Disconnect()
		end)
	end
end

local function connect(signalOf: () -> any, fn: (...any) -> ()): any
	local ok, c = pcall(function()
		return signalOf():Connect(fn)
	end)
	return if ok then c else nil
end

local function sync(rec: any, prop: string)
	local p, m = rec.part, rec.mesh
	if prop == "LocalTransparencyModifier" then
		if p.LocalTransparencyModifier ~= 1 then
			-- (the camera fading the character: the mesh fades, the part stays unseen)
			if m and m.Parent then
				m.LocalTransparencyModifier = p.LocalTransparencyModifier
			end
			p.LocalTransparencyModifier = 1
		end
		return
	end
	if not m or not m.Parent then
		return
	end
	if prop == "Transparency" then
		m.Transparency = meshAlpha(rec, p.Transparency)
	elseif prop == "Color" then
		m.Color = p.Color
	elseif prop == "Material" then
		m.Material = p.Material
	elseif prop == "Reflectance" then
		m.Reflectance = p.Reflectance
	elseif prop == "Size" then
		local from = m.Size
		m.Size = p.Size
		local role = m:GetAttribute("KitRole")
		if role and MeshLibrary.SKINNED[role] then
			MeshLibrary.fitBones(m, from, p.Size)
		end
	elseif prop == "CastShadow" then
		m.CastShadow = p.CastShadow
	end
end

local function current(rec: any): boolean
	return records[keyOf(rec.part)] == rec
end

local function track(p: BasePart, m: BasePart?)
	local old = records[keyOf(p)]
	if old then
		drop(old)
	end
	local rec = { part = p, mesh = m, base = p.Transparency, conns = {} }
	records[keyOf(p)] = rec
	if m then
		m:SetAttribute("KitClient", true)
		m.Transparency = meshAlpha(rec, p.Transparency)
	end
	table.insert(rec.conns, connect(function()
		return p.Changed
	end, function(prop: string)
		if current(rec) then
			sync(rec, prop)
		end
	end))
	table.insert(rec.conns, connect(function()
		return p.AncestryChanged
	end, function()
		if not current(rec) then
			return
		end
		if p.Parent == nil then
			-- (gone: a rebuilt rig, gear taken off; a moment's grace for a part moved through nil)
			task.defer(function()
				if p.Parent == nil and current(rec) then
					drop(rec)
					if m then
						m:Destroy()
					end
				end
			end)
		elseif m and m.Parent and m.Parent ~= p.Parent then
			m.Parent = p.Parent
		end
	end))
	if m then
		table.insert(rec.conns, connect(function()
			return m.AncestryChanged
		end, function()
			if m.Parent == nil and current(rec) and p.Parent ~= nil then
				-- (its mesh taken away by someone else, a boss's detail giving it a richer one:
				-- the part shows again until it's dressed again)
				drop(rec)
				p.LocalTransparencyModifier = 0
				p:SetAttribute("KitHidden", nil)
				p:SetAttribute("Dressed", nil)
				local unit, kind = KitDresser.unitOf(p)
				if unit then
					KitDresser.want(unit, kind)
				end
			end
		end))
	end
end

local function liveHide(p: BasePart, m: BasePart?)
	p.LocalTransparencyModifier = 1
	p:SetAttribute("KitHidden", true)
	track(p, m)
end

local function worldHide(p: BasePart)
	p.LocalTransparencyModifier = 1
	p:SetAttribute("KitHidden", true)
end

-- (a copy of a live-dressed part in a scene: hidden the plain way)
local function hideCopies(unit: Instance)
	for _, d in unit:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("KitHidden") and d.Transparency < 1 then
			d.Transparency = 1
		end
	end
end

-- did the server dress it (a published kit)? its meshes are the server's, not this client's
local function serverDressed(unit: Instance): boolean
	for _, d in unit:GetChildren() do
		if d:IsA("MeshPart") and d:GetAttribute("KitRole") ~= nil and not d:GetAttribute("KitClient") then
			return true
		end
	end
	return false
end

local function fromData(): boolean
	return KitFromData ~= nil and KitFromData.source() == "data"
end

function KitDresser.dress(unit: Instance, kind: string?, mode: string?): number
	if not unit or not unit.Parent then
		return 0
	end
	kind = kind or (if isUnitModel(unit) then "model" else "world")
	mode = mode or KitDresser.modeOf(unit)
	if mode == nil then
		return 0
	end
	if mode == "live" and not fromData() then
		-- (a published kit: the server dresses what it builds)
		return 0
	end
	if mode == "scene" then
		hideCopies(unit)
	end
	if kind == "world" then
		if not WorldKit.ready() then
			return 0
		end
		local ok, n = pcall(WorldKit.dress, unit, if mode == "live" then worldHide else nil)
		return if ok then n else 0
	end
	if not MeshLibrary.ready() then
		return 0
	end
	if mode == "live" and serverDressed(unit) then
		return 0
	end
	if unit:GetAttribute("Gait") and not bossWatched[keyOf(unit)] then
		-- (the server marks a boss after it's built: dressed again then, with its detail)
		bossWatched[keyOf(unit)] = true
		connect(function()
			return unit:GetAttributeChangedSignal("Boss")
		end, function()
			KitDresser.want(unit, "model")
		end)
	end
	local done = 0
	local before = MeshLibrary.conceal
	MeshLibrary.conceal = if mode == "live" then liveHide else nil
	local ok, err = pcall(function()
		-- a boss the server marked (its detail needs the kit, which the server hasn't)
		if Monsters and unit:GetAttribute("Gait") and unit:GetAttribute("Boss") and not unit:GetAttribute("BossDetail") then
			Monsters.bossDetail(unit)
		end
		done = MeshLibrary.dress(unit)
	end)
	MeshLibrary.conceal = before
	if not ok then
		warn("[BitLeveling] dressing " .. unit:GetFullName() .. " failed: " .. tostring(err))
	end
	return done
end

-- ── the queue ───────────────────────────────────────────────────────────────
function KitDresser.want(unit: Instance, kind: string?)
	if unit then
		local k = kind or (if isUnitModel(unit) then "model" else "world")
		local key = keyOf(unit)
		queued[key] = { unit = unit, kind = k }
		seen[key] = { unit = unit, kind = k }
	end
end

-- dress what's queued, for up to `budget` seconds (nil: all of it)
function KitDresser.flush(budget: number?): number
	local t0 = os.clock()
	local done = 0
	local keys = {}
	for key in queued do
		table.insert(keys, key)
	end
	for _, key in keys do
		local q = queued[key]
		queued[key] = nil
		if q and q.unit.Parent then
			done += KitDresser.dress(q.unit, q.kind)
		end
		if budget and os.clock() - t0 > budget then
			break
		end
	end
	return done
end

function KitDresser.pending(): number
	local n = 0
	for _ in queued do
		n += 1
	end
	return n
end

function KitDresser.consider(d: Instance)
	-- (a part, not a mesh laid over one)
	if d:IsA("BasePart") and d:GetAttribute("KitRole") == nil and d:GetAttribute("WorldPiece") == nil then
		local unit, kind = KitDresser.unitOf(d)
		if unit then
			KitDresser.want(unit, kind)
		end
	end
end

function KitDresser.scan(root: Instance)
	for _, d in root:GetDescendants() do
		KitDresser.consider(d)
	end
end

-- every unit seen (of a kind: "model" or "world"; nil: all), dressed again
function KitDresser.again(only: string?)
	local gone = {}
	for key, s in seen do
		if not s.unit.Parent then
			table.insert(gone, key)
		elseif only == nil or s.kind == only then
			queued[key] = { unit = s.unit, kind = s.kind }
		end
	end
	for _, key in gone do
		seen[key] = nil
	end
end

-- a live part's property changed (its own Changed event calls this; the tests call it by hand)
function KitDresser.changed(p: BasePart, prop: string)
	local rec = records[keyOf(p)]
	if rec then
		sync(rec, prop)
	end
end

-- parts the camera or anything else made show again are hidden again, and the records of parts
-- gone with their whole model (unseen by their own events) are let go, their meshes with them
function KitDresser.sweep()
	local gone = {}
	for _, rec in records do
		if rec.part.Parent == nil then
			table.insert(gone, rec)
		elseif rec.part.LocalTransparencyModifier ~= 1 then
			sync(rec, "LocalTransparencyModifier")
		end
	end
	for _, rec in gone do
		drop(rec)
		if rec.mesh then
			rec.mesh:Destroy()
		end
	end
end

-- (tests) the record of a live part: { part, mesh, base }
function KitDresser.record(p: BasePart): any
	return records[keyOf(p)]
end

-- ── start ───────────────────────────────────────────────────────────────────
function KitDresser.use(mods: any)
	MeshLibrary = mods.MeshLibrary or MeshLibrary
	WorldKit = mods.WorldKit or WorldKit
	Monsters = mods.Monsters or Monsters
	KitFromData = mods.KitFromData or KitFromData
	Workspace = mods.Workspace or Workspace
	keyOf = mods.keyOf or keyOf
end

local started = false
function KitDresser.start(opts: any?)
	if started then
		return
	end
	started = true
	opts = opts or {}
	local hunter = opts.hunter or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter")
	KitDresser.use({
		MeshLibrary = require(hunter:WaitForChild("MeshLibrary")),
		WorldKit = require(hunter:WaitForChild("WorldKit")),
		KitFromData = require(hunter:WaitForChild("KitFromData")),
		Workspace = opts.workspace or game:GetService("Workspace"),
	})
	local okM, M = pcall(function()
		return require(hunter:WaitForChild("Monsters"))
	end)
	Monsters = if okM then M else nil
	-- every tier of a kit, and a published kit arriving: dress everything again
	KitFromData.onChange(function(kitName: string)
		KitDresser.again(if kitName == "world" then "world" else "model")
	end)
	pcall(function()
		game:GetService("ReplicatedStorage").ChildAdded:Connect(function(c)
			if c.Name == MeshLibrary.KIT_NAME or c.Name == WorldKit.KIT_NAME then
				task.delay(1, KitDresser.again)
			end
		end)
	end)
	-- what's there, and what comes (both looked at a little a frame)
	local pending: { Instance } = {}
	local function add(d: Instance)
		if d:IsA("BasePart") then
			table.insert(pending, d)
		end
	end
	local function watch(root: Instance)
		for _, d in root:GetDescendants() do
			add(d)
		end
		root.DescendantAdded:Connect(add)
	end
	task.spawn(function()
		watch(Workspace)
		local player = game:GetService("Players").LocalPlayer
		local gui = player and player:WaitForChild("PlayerGui", 30)
		if gui then
			watch(gui)
		end
	end)
	game:GetService("RunService").Heartbeat:Connect(function()
		local t0 = os.clock()
		-- the parts that came: their units queued (looked at in what time there is)
		local n = 0
		while #pending > 0 and (n < 64 or os.clock() - t0 < KitDresser.BUDGET / 2) do
			local d = table.remove(pending)
			n += 1
			if d.Parent then
				KitDresser.consider(d)
			end
		end
		if next(queued) ~= nil and (MeshLibrary.ready() or WorldKit.ready()) then
			KitDresser.flush(KitDresser.BUDGET)
		end
	end)
	-- (a safety net, once a second)
	task.spawn(function()
		while true do
			task.wait(1)
			KitDresser.sweep()
		end
	end)
end

return KitDresser
