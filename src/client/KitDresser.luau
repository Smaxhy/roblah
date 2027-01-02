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

	LIMITS (the play-test: "walk the city fully crashes out the game"). The live city is about
	27,000 parts, 15,600 of them with a WorldRole: dressed whole it was 38,000 MeshParts on one
	client, laid a whole folder at a time (up to 590 in one frame), on top of the server's own
	copy in Studio's Play Solo. Now, in the live world:
	  - the city is dressed a part at a time, nearest the camera first, only within RADIUS studs;
	    a part further than RADIUS x FAR is undressed (its meshes go, the part shows again)
	  - at most CAP world meshes are laid at once; at the cap the furthest go first
	  - Hunters, NPCs and monsters are dressed within UNIT_RADIUS (a boss within BOSS_RADIUS), at
	    most UNITS at once, and undressed again past UNIT_RADIUS x FAR
	  - someone else's weapon wears its meshes within ARM_RADIUS (the finest pieces a lighter
	    mesh), and its plain blocks past that; your own and the menus' always the whole model
	  - MEMORY: past MEM_GROWTH MB more than at the start (or over MEM_HARD MB) the city wears fewer
	    meshes (THRIFT). Past SAFE_AT times that, or after too many dressing errors, SAFE MODE: the
	    city's meshes come off and the kits' build halts (KitFromData.halt). The plain parts stay and the
	    city is always walkable. Whoever lives keeps their model in both: people, monsters, bosses and
	    what a summoner raised are a few hundred meshes, the city is thousands. (Until January 2027 safe
	    mode was for everybody but yourself and for good: an hour into a visit every monster in every
	    Gate was its plain shapes.) Once there is room again, both end by themselves
	Scenes the client builds itself (the menu's city, the opening, cutscenes, viewports) are
	dressed whole, as before. Each stage logs one "[BitLeveling] dresser:" line.
		KitDresser.tick()              -- the near/far pass (start runs it four times a second)
		KitDresser.stats()             -- { worldMeshes, worldParts, worldDressed, units, safe, why }
		KitDresser.safe(reason)        -- safe mode now
		KitDresser.limits = false      -- (tests) the old way: dress everything, no radius, no cap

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

KitDresser.BUDGET = 0.0016 -- seconds of dressing a frame
KitDresser.limits = true -- radius, cap and undressing in the live world (tests may turn it off)
KitDresser.RADIUS = 260 -- the live city is dressed within this many studs of the camera
KitDresser.UNIT_RADIUS = 220 -- Hunters, NPCs and monsters
KitDresser.BOSS_RADIUS = 420 -- a boss (it's big, and it's the point)
KitDresser.ARM_RADIUS = 95 -- someone else's weapon wears its meshes this near; past it, its plain blocks
KitDresser.MONSTER_ARMS_LOW = 30 -- (on Low, a monster's: armRadius)
KitDresser.FAR = 1.35 -- undressed past RADIUS x FAR (a margin, so walking back and forth doesn't churn)
-- a monster wears its far version past this (it gets its full one back a tenth nearer, so nothing flips
-- to and fro); 0: always the far one (client/Graphics: Low). A boss goes by the level alone, and never
-- changes in the middle of a move. FULL_UNITS: how many monsters at once wear the full one, nearest first
KitDresser.LITE_FROM = 120
KitDresser.FULL_UNITS = 14
KitDresser.LITE_BOSS = false
KitDresser.CAP = 2600 -- world meshes laid at once
KitDresser.SOLIDS = 1.4 -- (so many times that, where they are plain shapes: a block costs less than a mesh)
KitDresser.UNITS = 70 -- units (not bosses) dressed at once
KitDresser.MEM_GROWTH = 2600 -- MB the client may grow by before the city wears fewer meshes
KitDresser.MEM_HARD = 8000 -- MB over which it does whatever the growth (Studio's own memory counts in it)
KitDresser.SAFE_AT = 1.6 -- times those: safe mode
KitDresser.THRIFT = 0.4 -- of CAP, while memory is short
KitDresser.ERRORS = 8 -- dressing errors before safe mode
KitDresser.CELL = 64 -- the grid the live city's parts are filed in
-- (a phone: a smaller radius and cap; start sets these)
KitDresser.PHONE = { RADIUS = 170, UNIT_RADIUS = 150, ARM_RADIUS = 60, BOSS_RADIUS = 300, CAP = 1000, UNITS = 30, MEM_GROWTH = 600, MEM_HARD = 2000 }

local MeshLibrary: any, WorldKit: any, Monsters: any, KitFromData: any = nil, nil, nil, nil
local Workspace: any = nil
-- where the camera is (nil: unknown, so nothing is held back by distance)
local focusAt: () -> Vector3? = function(): Vector3?
	local ok, at = pcall(function()
		local cam = Workspace and Workspace.CurrentCamera
		return cam and cam.CFrame.Position or nil
	end)
	return if ok then at else nil
end
local function log(line: string)
	print("[BitLeveling] dresser: " .. line)
end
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
-- (live units dressed here, with the records of their parts, so they can be undressed again;
-- and the units waiting to come near)
local units: { [any]: any } = {} -- unit key -> { unit, recs = { rec... }, boss }
local unitCount = 0
local waiting: { [any]: any } = {} -- unit key -> { unit, kind }
local dressingUnit: any = nil -- (the unit being dressed: track files its records under it)
local safeMode = false
local thrift = false -- (memory is short: the city wears THRIFT of its meshes)
local safeWhy: string? = nil
local errors = 0

local function meshAlpha(rec: any, t: number): number
	-- (a part only its mesh draws, KitOnly or a socket, is 1 as a part: its mesh shows unless the
	-- part is made to show at all)
	if rec.base >= 0.95 and (rec.part:GetAttribute("KitOnly") or rec.part:GetAttribute("MeshId")) then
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

-- (a piece drawn with Roblox's own shapes, Hunter/SolidKit: what changes on it changes on all of them)
local function put(m: any, prop: string, v: any)
	if m:GetAttribute("Solids") and MeshLibrary.solids then
		MeshLibrary.solids.put(m, prop, v)
	else
		m[prop] = v
	end
end
local comeApart: (BasePart) -> () = nil :: any -- (below)
local function sync(rec: any, prop: string)
	local p, m = rec.part, rec.mesh
	if (prop == "Color" or prop == "Material" or prop == "Reflectance") and p:GetAttribute("ArmJoined") then
		comeApart(p)
		return
	end
	if prop == "LocalTransparencyModifier" then
		if p.LocalTransparencyModifier ~= 1 then
			-- (the camera fading the character: the mesh fades, the part stays unseen)
			if m and m.Parent then
				put(m, "LocalTransparencyModifier", p.LocalTransparencyModifier)
			end
			p.LocalTransparencyModifier = 1
		end
		return
	end
	if not m or not m.Parent then
		return
	end
	if prop == "Transparency" then
		put(m, prop, meshAlpha(rec, p.Transparency))
	elseif prop == "Color" or prop == "Material" or prop == "Reflectance" then
		put(m, prop, p[prop])
	elseif prop == "Size" and p:GetAttribute("ArmJoined") then
		if rec.was then
			m.Size = m.Size * (p.Size.Magnitude / math.max(rec.was.Magnitude, 1e-4)) -- (the whole of it grows)
		end
		rec.was = p.Size
	elseif prop == "Size" then
		if m:GetAttribute("Solids") then
			return -- (each solid has its own)
		end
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
	local rec = { part = p, mesh = m, base = p.Transparency, conns = {}, was = p.Size }
	records[keyOf(p)] = rec
	if dressingUnit then
		table.insert(dressingUnit.recs, rec)
	end
	if m then
		m:SetAttribute("KitClient", true)
		put(m, "Transparency", meshAlpha(rec, p.Transparency))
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

local function worldShow(p: BasePart)
	p.LocalTransparencyModifier = 0
	p:SetAttribute("KitHidden", nil)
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

local MonsterKit: any = nil -- (Hunter/MonsterKit: monsters with a design of their own)
local function fromData(): boolean
	return KitFromData ~= nil and (KitFromData.source() == "data" or KitFromData.solid == true and KitFromData.source() == nil)
end

-- (a weapon's own meshes are always this client's, with a published kit too: Hunter/KitFromData.arm;
-- what the server dressed is marked Dressed, and is left as it is)
local function armed(unit: Instance): boolean
	return (unit:GetAttribute("WeaponBase") ~= nil or unit:GetAttribute("MonsterDesign") ~= nil) and KitFromData ~= nil and KitFromData.arms ~= nil and KitFromData.arms()
end

local function posOf(i: Instance): Vector3?
	local ok, at = pcall(function()
		if i:IsA("BasePart") then
			return (i :: BasePart).CFrame.Position
		end
		local m = i :: any
		if m.PrimaryPart then
			return m.PrimaryPart.CFrame.Position
		end
		return m:GetPivot().Position
	end)
	return if ok then at else nil
end

local function limited(): boolean
	return KitDresser.limits == true
end

-- ── the live city, a part at a time ─────────────────────────────────────────
-- every live part with a WorldRole is filed in a grid by where it stands; what's within RADIUS
-- of the camera is dressed, nearest first, and undressed again when it's far
local wrecs: { [any]: any } = {} -- part key -> { part, key, at, cell, laid, hid, v, dressed }
local wlist: { any } = {} -- (the same records, for the round-robin check that they still exist)
local grid: { [string]: { [any]: any } } = {}
local dressedW: { [any]: any } = {} -- part key -> record (dressed now)
local worldLaid = 0 -- world meshes laid in the live city now
local kitVersion = 1 -- a kit tier arriving: dressed parts are topped up with the new meshes
local candidates: { any } = {} -- nearest first, to dress
local candAt = 1 -- (from 0 the first frame looked for a place before the first, and broke: one of the eight errors that turn the models off)
local lastFocus: Vector3? = nil
local lastGather = -math.huge
local gridDirty = true
local sweepAt = 1
local movers: { [any]: any } = {}

local function cellOf(at: Vector3): (number, number)
	return math.floor(at.X / KitDresser.CELL), math.floor(at.Z / KitDresser.CELL)
end

local function fileWorld(p: BasePart)
	local key = keyOf(p)
	if wrecs[key] then
		return
	end
	local at = posOf(p)
	if not at then
		return
	end
	local cx, cz = cellOf(at)
	local cell = cx .. ":" .. cz
	local rec = { part = p, key = key, at = at, cell = cell, laid = 0, hid = {}, v = 0, dressed = false }
	wrecs[key] = rec
	table.insert(wlist, rec)
	if not p.Anchored then
		-- (a traffic car's parts, welded to a root that moves: refiled as it goes)
		rec.mover = true
		movers[key] = rec
	end
	local g = grid[cell]
	if not g then
		g = {}
		grid[cell] = g
	end
	g[key] = rec
	gridDirty = true
end

local function forgetWorld(rec: any)
	wrecs[rec.key] = nil
	local g = grid[rec.cell]
	if g then
		g[rec.key] = nil
		if next(g) == nil then
			grid[rec.cell] = nil
		end
	end
	if dressedW[rec.key] then
		dressedW[rec.key] = nil
		worldLaid -= rec.laid
	end
	movers[rec.key] = nil
	rec.gone = true
end

-- (a part that moves: its place and its cell brought up to date)
local function refile(rec: any)
	local at = posOf(rec.part)
	if not at then
		return
	end
	rec.at = at
	local cx, cz = cellOf(at)
	local cell = cx .. ":" .. cz
	if cell ~= rec.cell then
		local g = grid[rec.cell]
		if g then
			g[rec.key] = nil
			if next(g) == nil then
				grid[rec.cell] = nil
			end
		end
		rec.cell = cell
		local ng = grid[cell]
		if not ng then
			ng = {}
			grid[cell] = ng
		end
		ng[rec.key] = rec
		gridDirty = true
	end
end

local function undressWorld(rec: any)
	if not rec.dressed then
		return
	end
	local p = rec.part
	if p.Parent then
		pcall(WorldKit.undressOne, p, worldShow)
	end
	for _, c in rec.hid do
		if c.Parent then
			worldShow(c)
			c:SetAttribute("WorldDressed", nil)
		end
	end
	rec.hid = {}
	rec.dressed = false
	rec.v = 0
	dressedW[rec.key] = nil
	worldLaid -= rec.laid
	rec.laid = 0
end

local function cap(): number
	return KitDresser.CAP * (if thrift then KitDresser.THRIFT else 1) * (if WorldKit.solids and WorldKit.solids() then KitDresser.SOLIDS else 1)
end
local function dressWorld(rec: any): number
	local p = rec.part
	if not p.Parent then
		forgetWorld(rec)
		return 0
	end
	-- (plain shapes, Hunter/SolidKit: more of them the nearer it is)
	local solids = WorldKit.solids and WorldKit.solids()
	local focus = solids and limited() and focusAt()
	if focus then
		rec.fine = solids.detail((rec.at - focus).Magnitude, rec.part.Size)
		solids.most = rec.fine
	end
	local ok, n, hid = pcall(WorldKit.dressOne, p, worldHide)
	if solids then
		solids.most = solids.PROP
	end
	if not ok then
		errors += 1
		return 0
	end
	rec.v = kitVersion
	if n > 0 or p:GetAttribute("WorldDressed") then
		if not rec.dressed then
			rec.dressed = true
			dressedW[rec.key] = rec
		end
		rec.laid += n
		worldLaid += n
		for _, c in hid or {} do
			table.insert(rec.hid, c)
		end
	end
	return n
end

-- ── units (Hunters, NPCs, monsters, bosses) dressed live, and undressed when they're far ──────
local function undressUnit(u: any)
	for _, rec in u.recs do
		-- (one at a time, each guarded: a unit that was destroyed mid-way still lets go of the rest)
		if rec.mesh then
			pcall(function()
				rec.mesh:Destroy()
			end)
		end
		pcall(function()
			local p = rec.part
			local was = current(rec)
			if was then
				drop(rec)
			end
			if was and p.Parent then
				p.LocalTransparencyModifier = 0
				p:SetAttribute("KitHidden", nil)
				p:SetAttribute("Dressed", nil)
			end
		end)
	end
	u.recs = {}
	if MonsterKit and u.unit.Parent then
		pcall(MonsterKit.far or MonsterKit.strip, u.unit) -- (a monster's own model: Hunter/MonsterKit)
	end
	if units[u.key] then
		units[u.key] = nil
		unitCount -= 1
	end
end

local function unitRadius(unit: Instance): number
	local far = if unit:GetAttribute("Boss") then KitDresser.BOSS_RADIUS else KitDresser.UNIT_RADIUS
	return if MonsterKit then MonsterKit.reach(unit, far, KitDresser.UNIT_RADIUS < 200) else far
end

local function isMonster(unit: Instance): boolean
	return unit:GetAttribute("Gait") ~= nil and unit:GetAttribute("R6Look") == nil
end
-- how near a unit's weapon wears its meshes: on Low a monster's only close to (its plain blocks,
-- the same length and swing, read well enough past that; a boss's is what you watch)
function KitDresser.armRadius(unit: Instance): number
	if KitDresser.LITE_FROM <= 0 and isMonster(unit) and not unit:GetAttribute("Boss") then
		return math.min(KitDresser.ARM_RADIUS, KitDresser.MONSTER_ARMS_LOW)
	end
	return KitDresser.ARM_RADIUS
end
-- how much of its weapon a unit shows: yours and a menu's all of it; someone else's a lighter one
-- near, and its plain blocks far off (Hunter/MeshLibrary.armLevel)
local function armLevel(unit: Instance, mode: string, u: any): string
	if unit:GetAttribute("SmallPicture") then
		return "lite" -- (a list's small picture, UI/ItemPreview: a page of forty in full is more than is kept)
	end
	if mode ~= "live" or not limited() then
		return "full"
	end
	local ok, me = pcall(function()
		return game:GetService("Players").LocalPlayer
	end)
	if ok and me and me.Character == unit then
		return "full"
	end
	local focus = focusAt()
	local at = focus and posOf(unit)
	if focus and at then
		local d = (at - focus).Magnitude
		local r = KitDresser.armRadius(unit)
		if d > r * 1.3 or (d > r and (not u or u.arms ~= "lite")) then
			return "none"
		end
	end
	return "lite"
end
-- (gone far: its weapon back to plain blocks, the rest of it as it is)
local function undressArms(u: any)
	local keep = {}
	for _, rec in u.recs do
		local p = rec.part
		if p:GetAttribute("KitWeapon") or p:GetAttribute("KitBlock") then
			pcall(function()
				local was = current(rec)
				if was then
					drop(rec)
				end
				if rec.mesh then
					rec.mesh:Destroy()
				end
				if was and p.Parent then
					p.LocalTransparencyModifier = 0
					p:SetAttribute("KitHidden", nil)
					p:SetAttribute("Dressed", nil)
				end
			end)
		else
			table.insert(keep, rec)
		end
	end
	u.recs = keep
	u.arms = "none"
end
-- one piece of a weapon that was put together (Hunter/ArmJoin) is given another color: it is drawn in its pieces from
-- here on, each in its own
comeApart = function(p: BasePart)
	local unit = KitDresser.unitOf(p)
	local u = unit and units[keyOf(unit)]
	if not (unit and u) or unit:GetAttribute("ArmsApart") then
		return
	end
	unit:SetAttribute("ArmsApart", true)
	undressArms(u)
	KitDresser.want(unit, "model")
end
-- ── a monster's level: its full meshes, or its far version ──
local function bodyLevel(unit: Instance, mode: string): string
	if mode ~= "live" or not limited() or not isMonster(unit) then
		return "full"
	end
	local design = MonsterKit and unit:GetAttribute("MonsterDesign") ~= nil
	if unit:GetAttribute("Boss") then
		return if KitDresser.LITE_BOSS and not design then "lite" else "full"
	end
	if design then
		-- (as it was met; relevelAll gives the nearest ones their meshes)
		return if MonsterKit.metNear and MonsterKit.metNear(unit) then "full" else "lite"
	end
	local focus = focusAt()
	local at = focus and posOf(unit)
	return if focus and at and (at - focus).Magnitude > KitDresser.LITE_FROM then "lite" else "full"
end
-- every mesh it wears changed for the other level's, all in the same frame: it is never seen without.
-- (what has no far version keeps the one it has)
local function relevel(u: any, level: string)
	if u.body == level then
		return
	end
	u.body = level
	if MonsterKit and u.unit:GetAttribute("MonsterDesign") ~= nil then
		-- (its own model: its meshes, or what makes it out from afar)
		pcall(if level == "full" then MonsterKit.dress else MonsterKit.far or MonsterKit.strip, u.unit)
		return
	end
	local recs = u.recs
	u.recs = {}
	dressingUnit = u
	pcall(function()
		for _, rec in recs do
			local p, m = rec.part, rec.mesh
			local role = m and m.Parent and m:GetAttribute("KitRole")
			local t = nil
			if current(rec) and type(role) == "string" and not p:GetAttribute("KitWeapon") and not MeshLibrary.SKINNED[role] and MeshLibrary.liteOf(role) then
				t = MeshLibrary.meshFor(role, level)
			end
			if not t then
				table.insert(u.recs, rec)
				continue
			end
			local new = t:Clone()
			new.Name = m.Name
			new:SetAttribute("KitRole", role)
			new.Anchored, new.CanCollide, new.CanTouch, new.CanQuery, new.Massless = false, false, false, false, true
			new.Size, new.CFrame, new.Color, new.Material = m.Size, m.CFrame, m.Color, m.Material
			new.Reflectance, new.CastShadow = m.Reflectance, m.CastShadow
			new.LocalTransparencyModifier = m.LocalTransparencyModifier
			for _, c in m:GetChildren() do
				if c:IsA("WeldConstraint") and c.Part1 == m then
					local w = Instance.new("WeldConstraint")
					w.Part0, w.Part1 = c.Part0, new
					w.Parent = new
				elseif not c:IsA("WeldConstraint") then
					c.Parent = new -- (a light or a spark it carries)
				end
			end
			drop(rec)
			new.Parent = m.Parent
			m:Destroy()
			track(p, new)
		end
	end)
	dressingUnit = nil
end
KitDresser.relevel = relevel
-- A monster comes into view here: its plain blocks are never seen (Hunter/MonsterKit.meet). near: it is one
-- of those that are shown in full, as far as one can tell before all of them are here
local metNear = 0 -- (so many since the last pass)
local function meet(p: BasePart)
	local unit = p.Parent
	if not (MonsterKit and MonsterKit.meet and unit and unit:GetAttribute("MonsterDesign") ~= nil) then
		return
	end
	local near = false
	if MonsterKit.metNear(unit) == nil then
		MonsterKit.weak = KitDresser.LITE_FROM <= 0
		local focus = focusAt()
		if not focus or unit:GetAttribute("Boss") or MonsterKit.reach(unit, 0) > 1000 or not limited() or KitDresser.modeOf(unit) ~= "live" then
			near = true
		else
			local most, reach = MonsterKit.full(KitDresser.LITE_FROM, KitDresser.FULL_UNITS)
			if (p.CFrame.Position - focus).Magnitude < reach * 0.9 then
				local n = metNear
				for _, u in units do
					n += if u.body == "full" and u.unit.Parent and u.unit:GetAttribute("MonsterDesign") ~= nil and not u.unit:GetAttribute("Boss") then 1 else 0
				end
				near = n < most
			end
			if near then
				metNear += 1
			end
		end
	end
	MonsterKit.meet(unit, p, near)
end
KitDresser.meet = meet
-- (four times a second) who wears which: the nearest in full, up to FULL_UNITS and LITE_FROM
local function relevelAll(focus: Vector3)
	metNear = 0
	if MonsterKit then
		MonsterKit.weak = KitDresser.LITE_FROM <= 0
	end
	local list = {}
	local own = {} -- (those with a model of their own: Hunter/MonsterKit says how many)
	for _, u in units do
		local unit = u.unit
		if unit.Parent and isMonster(unit) then
			local design = MonsterKit and unit:GetAttribute("MonsterDesign") ~= nil
			if unit:GetAttribute("Boss") then
				local want = if KitDresser.LITE_BOSS and not design then "lite" else "full"
				-- (never in the middle of a move)
				if u.body ~= want and unit:GetAttribute("Casting") == nil and unit:GetAttribute("Charging") == nil and os.clock() - (u.blowAt or -10) > 1.5 then
					relevel(u, want)
				end
			else
				local at = posOf(unit)
				if at then
					table.insert(if design then own else list, { u = u, d = (at - focus).Magnitude * (if u.body == "full" then 0.9 else 1) })
				end
			end
		end
	end
	table.sort(list, function(a, b)
		return a.d < b.d
	end)
	if own[1] then
		table.sort(own, function(a, b)
			return a.d < b.d
		end)
		local most, reach = MonsterKit.full(KitDresser.LITE_FROM, KitDresser.FULL_UNITS)
		for i, e in own do
			local want = if i <= most and e.d < reach then "full" else "lite"
			if e.u.body ~= want then
				relevel(e.u, want)
			end
		end
	end
	local changes = 0
	for i, e in list do
		local want = if i <= KitDresser.FULL_UNITS and e.d < KitDresser.LITE_FROM * 0.9 then "full" else "lite"
		if e.u.body ~= want then
			relevel(e.u, want)
			changes += 1
			if changes >= 4 then
				break
			end
		end
	end
end
KitDresser.relevelAll = relevelAll
local lacking: { [any]: any } = {} -- units whose weapon's meshes are still being built

-- may this live unit be dressed now? (near enough, and room for it)
local function unitNear(unit: Instance): boolean
	if not limited() then
		return true
	end
	local focus = focusAt()
	local at = focus and posOf(unit)
	if not (focus and at) then
		return true
	end
	if (at - focus).Magnitude > unitRadius(unit) then
		return false
	end
	if not unit:GetAttribute("Boss") and unitCount >= KitDresser.UNITS and not units[keyOf(unit)] then
		return false
	end
	return true
end

-- ── safe mode ───────────────────────────────────────────────────────────────
function KitDresser.safe(reason: string)
	if safeMode then
		return
	end
	safeMode = true
	safeWhy = reason
	warn("[BitLeveling] dresser: SAFE MODE (" .. reason .. "): no more Blender meshes are laid; the city goes back to plain parts and stays walkable")
	local list = {}
	for _, rec in dressedW do
		table.insert(list, rec)
	end
	for _, rec in list do
		pcall(undressWorld, rec)
	end
	table.clear(candidates)
	table.clear(queued)
	table.clear(waiting)
	pcall(function()
		if KitFromData and KitFromData.halt then
			KitFromData.halt(reason)
		end
	end)
end

-- memory is short, or there is room again
function KitDresser.spare(on: boolean, why: string?)
	if thrift ~= on then
		thrift = on
		gridDirty = true
		log(if on then "memory is short (" .. tostring(why) .. "): the city wears fewer meshes; people and monsters keep theirs" else "there is memory again: the city wears all of its meshes")
	end
end
-- (safe mode for want of memory, and there is room again)
function KitDresser.unsafe()
	if safeMode and errors < KitDresser.ERRORS then
		safeMode, safeWhy = false, nil
		kitVersion += 1
		gridDirty = true
		pcall(function()
			KitFromData.halt(nil)
		end)
		KitDresser.again()
	end
end
-- (every two seconds) what the client's memory means for the city
function KitDresser.memory(now: number, base: number)
	local part = math.max((now - base) / KitDresser.MEM_GROWTH, now / KitDresser.MEM_HARD)
	if part > KitDresser.SAFE_AT then
		KitDresser.safe(string.format("the client's memory grew %d MB since the start, to %d MB", now - base, now))
	elseif part > 1 then
		KitDresser.spare(true, string.format("%d MB", now))
	elseif part < 0.85 then
		KitDresser.unsafe()
		KitDresser.spare(false)
	end
end

function KitDresser.isSafe(): (boolean, string?)
	return safeMode, safeWhy
end

-- ── dressing a unit ─────────────────────────────────────────────────────────
-- what safe mode still dresses: everybody who lives, whoever it is (the city's thousands are what it is for)
local function stillDressed(_unit: Instance, kind: string, _mode: string): boolean
	return kind == "model"
end
KitDresser.stillDressed = stillDressed

function KitDresser.dress(unit: Instance, kind: string?, mode: string?): number
	if not unit or not unit.Parent then
		return 0
	end
	kind = kind or (if isUnitModel(unit) then "model" else "world")
	mode = mode or KitDresser.modeOf(unit)
	if mode == nil then
		return 0
	end
	if safeMode and not stillDressed(unit, kind :: string, mode :: string) then
		return 0
	end
	if mode == "live" and not fromData() and not (kind == "model" and armed(unit)) then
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
		if mode == "live" and limited() then
			-- (the live city goes a part at a time, by distance: filed, and dressed by tick)
			if unit:IsA("BasePart") and unit:GetAttribute("WorldRole") ~= nil then
				fileWorld(unit :: BasePart)
			else
				for _, d in unit:GetChildren() do
					if d:IsA("BasePart") and d:GetAttribute("WorldRole") ~= nil then
						fileWorld(d)
					end
				end
			end
			return 0
		end
		local ok, n = pcall(WorldKit.dress, unit, if mode == "live" then worldHide else nil)
		if not ok then
			errors += 1
		end
		return if ok then n else 0
	end
	if not MeshLibrary.ready() and not MeshLibrary.solids then
		return 0
	end
	if mode == "live" and serverDressed(unit) and not armed(unit) then
		return 0
	end
	if mode == "live" and not unitNear(unit) then
		-- (far off, or no room: it waits until it comes near)
		if MonsterKit and unit:GetAttribute("MonsterDesign") ~= nil then
			MonsterKit.arm(MonsterKit.keyOf(unit)) -- (its meshes are ready before it is)
			if MonsterKit.far then
				MonsterKit.far(unit)
			end
		end
		waiting[keyOf(unit)] = { unit = unit, kind = kind }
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
	local u = nil
	if mode == "live" then
		local key = keyOf(unit)
		u = units[key]
		if not u then
			u = { unit = unit, key = key, recs = {} }
			units[key] = u
			unitCount += 1
		end
		dressingUnit = u
	end
	MeshLibrary.armLevel = armLevel(unit, mode :: string, u)
	MeshLibrary.joinArms = mode == "live" and not unit:GetAttribute("SmallPicture")
	MeshLibrary.missed = false
	MeshLibrary.armFirst = mode == "scene"
	-- (one that wears some of its meshes already keeps to that level)
	MeshLibrary.bodyLevel = if u and u.body then u.body else bodyLevel(unit, mode :: string)
	if u then
		if not u.body then
			u.body = MeshLibrary.bodyLevel
			connect(function()
				return unit:GetAttributeChangedSignal("Attacking")
			end, function()
				u.blowAt = os.clock()
			end)
		end
		u.arms = MeshLibrary.armLevel
	end
	local ok, err = pcall(function()
		-- a boss the server marked (its detail needs the kit, which the server hasn't)
		if Monsters and unit:GetAttribute("Gait") and unit:GetAttribute("Boss") and not unit:GetAttribute("BossDetail") then
			Monsters.bossDetail(unit)
		end
		done = MeshLibrary.dress(unit)
		if u and u.body == "lite" and MonsterKit and MonsterKit.far and unit:GetAttribute("MonsterDesign") ~= nil then
			MonsterKit.far(unit) -- (met as one far off: its far meshes, as soon as they are made)
		end
	end)
	dressingUnit = nil
	MeshLibrary.conceal = before
	MeshLibrary.armLevel = "full"
	MeshLibrary.joinArms = false
	MeshLibrary.armFirst = false
	MeshLibrary.bodyLevel = "full"
	lacking[keyOf(unit)] = if MeshLibrary.missed then { unit = unit, kind = kind } else nil
	if not ok then
		errors += 1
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
			if kind == "world" and limited() and d:GetAttribute("WorldRole") ~= nil and KitDresser.modeOf(unit) == "live" then
				-- (the live city: this one part is filed, not its whole folder)
				if not safeMode then
					fileWorld(d :: BasePart)
				end
				return
			end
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
	if only == nil or only == "world" then
		-- (the live city: what's dressed near the camera gets the new meshes too)
		kitVersion += 1
		gridDirty = true
	end
	if only == nil or only == "model" then
		for key, w in waiting do
			queued[key] = w
		end
		table.clear(waiting)
	end
end

local tickWorld: (Vector3, number) -> ()
local tickUnits: (Vector3) -> ()
-- ── near and far (four times a second) ──────────────────────────────────────
-- what's dressed and far goes; what's near and not dressed yet is lined up, nearest first; the
-- units that waited and have come near are queued; and those far away are undressed
function KitDresser.tick(now: number?)
	if not limited() then
		return
	end
	now = now or os.clock()
	if errors >= KitDresser.ERRORS and not safeMode then
		KitDresser.safe(errors .. " dressing errors")
		return
	end
	local focus = focusAt()
	if not focus then
		return
	end
	if not safeMode then
		tickWorld(focus, now)
	end
	tickUnits(focus)
end
-- the live city
function tickWorld(focus: Vector3, now: number)
	local R = KitDresser.RADIUS
	local far = R * KitDresser.FAR
	-- (what moves, refiled)
	for _, rec in movers do
		if rec.part.Parent then
			refile(rec)
		end
	end
	-- the world: far ones off, the gone forgotten
	local off = {}
	for _, rec in dressedW do
		if not rec.part.Parent then
			table.insert(off, rec)
		elseif (rec.at - focus).Magnitude > far then
			table.insert(off, rec)
		end
	end
	for _, rec in off do
		if rec.part.Parent then
			undressWorld(rec)
		else
			forgetWorld(rec)
		end
	end
	-- (a few of the filed records checked each pass: those whose part is gone are let go)
	local n = #wlist
	local checks = math.min(n, 400)
	for _ = 1, checks do
		if sweepAt > #wlist then
			sweepAt = 1
		end
		local rec = wlist[sweepAt]
		if rec == nil then
			break
		end
		if rec.gone or not rec.part.Parent then
			if not rec.gone then
				forgetWorld(rec)
			end
			wlist[sweepAt] = wlist[#wlist]
			wlist[#wlist] = nil
		else
			sweepAt += 1
		end
	end
	-- what's near, nearest first (again when the camera has moved, the grid changed or a tier came)
	local moved = lastFocus == nil or (focus - (lastFocus :: Vector3)).Magnitude > 16
	if moved or gridDirty or now - lastGather > 2 then
		lastFocus = focus
		lastGather = now
		gridDirty = false
		local list = {}
		local cx, cz = cellOf(focus)
		local span = math.ceil(R / KitDresser.CELL)
		for i = cx - span, cx + span do
			for j = cz - span, cz + span do
				local g = grid[i .. ":" .. j]
				if g then
					for _, rec in g do
						if rec.v ~= kitVersion then
							local d = (rec.at - focus).Magnitude
							if d <= R then
								rec.d = d
								table.insert(list, rec)
							end
						end
					end
				end
			end
		end
		table.sort(list, function(a, b)
			return a.d < b.d
		end)
		candidates = list
		candAt = 1
		-- (the meshes the nearest need and the kit hasn't built yet: asked for first)
		if KitFromData and KitFromData.ask and KitFromData.state and KitFromData.state("world") == "building" then
			local asked = 0
			for k = 1, math.min(#list, 60) do
				for _, piece in WorldKit.pieces(list[k].part) or {} do
					if not WorldKit.has(piece.mesh) then
						KitFromData.ask("world", piece.mesh)
						asked += 1
					end
				end
				if asked > 24 then
					break
				end
			end
		end
	end
	-- (plain shapes: what you walked up to gets more of them, what you left behind fewer, a few at a time)
	local solids = WorldKit and WorldKit.solids and WorldKit.solids()
	if solids then
		local list = {}
		for _, rec in dressedW do
			local d = (rec.at - focus).Magnitude
			if rec.fine and (solids.detail(d * 1.15, rec.part.Size) > rec.fine or solids.detail(d * 0.8, rec.part.Size) < rec.fine) then
				rec.d = d
				table.insert(list, rec)
			end
		end
		table.sort(list, function(a, b)
			return a.d < b.d
		end)
		for i = 1, math.min(#list, 10) do
			undressWorld(list[i])
			dressWorld(list[i])
		end
	end
	-- at the cap: the dressed ones outside the radius go first, furthest first, for nearer ones
	-- (and well over it, the level has just gone down: client/Graphics. The furthest go, near or not)
	local most = cap()
	local over = worldLaid > most * 1.02
	if over or (worldLaid >= most and candAt <= #candidates) then
		local out = {}
		for _, rec in dressedW do
			local d = (rec.at - focus).Magnitude
			if d > R or over then
				rec.d = d
				table.insert(out, rec)
			end
		end
		table.sort(out, function(a, b)
			return a.d > b.d
		end)
		for _, rec in out do
			if worldLaid < most * (if over then 1 else 0.9) then
				break
			end
			undressWorld(rec)
		end
	end
end
-- units: far ones off; those that waited and are near now, queued
function tickUnits(focus: Vector3)
	local offU = {}
	for _, u in units do
		local unit = u.unit
		if not unit.Parent then
			table.insert(offU, u)
		else
			local at = posOf(unit)
			if at and (at - focus).Magnitude > unitRadius(unit) * KitDresser.FAR then
				table.insert(offU, u)
			end
		end
	end
	for _, u in units do
		if (u.arms == "lite" or u.arms == "none") and u.unit.Parent then
			local level = armLevel(u.unit, "live", u)
			if level ~= u.arms then
				if level == "none" then
					undressArms(u)
					queued[u.key] = { unit = u.unit, kind = "model" } -- (its blocks, as one: Hunter/ArmJoin)
				else
					u.arms = level
					queued[u.key] = { unit = u.unit, kind = "model" }
				end
			end
		end
	end
	relevelAll(focus)
	for _, u in offU do
		undressUnit(u)
		if u.unit.Parent then
			waiting[u.key] = { unit = u.unit, kind = "model" }
		end
	end
	local back = {}
	for key, w in waiting do
		if not w.unit.Parent then
			table.insert(back, key)
		elseif unitNear(w.unit) then
			queued[key] = w
			table.insert(back, key)
		end
	end
	for _, key in back do
		waiting[key] = nil
	end
end

-- dress the next near parts of the live city, for up to `budget` seconds (nil: every candidate);
-- -> meshes laid
function KitDresser.stepWorld(budget: number?): number
	if safeMode or not WorldKit or not WorldKit.ready() or not fromData() then
		return 0
	end
	local t0 = os.clock()
	local laid = 0
	while candAt <= #candidates do
		if worldLaid >= cap() then
			break
		end
		local rec = candidates[candAt]
		candAt += 1
		if not rec.gone and rec.v ~= kitVersion then
			laid += dressWorld(rec)
		end
		if budget and os.clock() - t0 > budget then
			break
		end
	end
	return laid
end

function KitDresser.stats(): any
	local filed = 0
	for _ in wrecs do
		filed += 1
	end
	local dressed = 0
	for _ in dressedW do
		dressed += 1
	end
	local waitingN = 0
	for _ in waiting do
		waitingN += 1
	end
	return { worldMeshes = worldLaid, worldParts = filed, worldDressed = dressed, units = unitCount, waiting = waitingN, safe = safeMode, why = safeWhy, errors = errors }
end

-- (tests) forget everything filed (a fresh client)
function KitDresser.reset()
	table.clear(wrecs)
	table.clear(wlist)
	table.clear(grid)
	table.clear(movers)
	table.clear(dressedW)
	table.clear(candidates)
	table.clear(units)
	table.clear(waiting)
	table.clear(lacking)
	table.clear(queued)
	worldLaid, unitCount, candAt, errors = 0, 0, 1, 0
	lastFocus, lastGather, gridDirty = nil, -math.huge, true
	safeMode, safeWhy, thrift = false, nil, false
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

-- (a Gate's fight waits for the models of who is in it, a few seconds at most: server/HunterLive/GateReady)
-- which of them are here, said again each time another one is
KitDresser.TELL_FOR = 90 -- seconds
function KitDresser.useMonsters(kit: any) -- (the tests)
	MonsterKit = kit
end
function KitDresser.tellReady(player: any, list: string, event: any?)
	event = event or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Remotes"):WaitForChild("HunterLive", 30)
	if not event then
		return
	end
	local ids = string.split(list, ",")
	local said, from = -1, os.clock()
	pcall(function()
		-- (behind the loading screen: they are made as fast as they can be)
		(require(game:GetService("ReplicatedStorage").LifeSim.Hunter.FramePurse) :: any).hurry(8)
	end)
	while player:GetAttribute("GateKinds") == list and os.clock() - from < KitDresser.TELL_FOR do
		local have = {}
		for _, id in ids do
			local done, all = MonsterKit.ready({ id })
			if done >= all then
				table.insert(have, id)
			end
		end
		if #have > said then
			said = #have
			event:FireServer("modelsReady", have)
		end
		if said >= #ids then
			break
		end
		task.wait(0.2)
	end
end

-- ── start ───────────────────────────────────────────────────────────────────
function KitDresser.use(mods: any)
	MeshLibrary = mods.MeshLibrary or MeshLibrary
	WorldKit = mods.WorldKit or WorldKit
	Monsters = mods.Monsters or Monsters
	KitFromData = mods.KitFromData or KitFromData
	Workspace = mods.Workspace or Workspace
	keyOf = mods.keyOf or keyOf
	focusAt = mods.focus or focusAt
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
	local okK, MK = pcall(function()
		return require(hunter:WaitForChild("MonsterKit"))
	end)
	MonsterKit = if okK then MK else nil
	-- a phone: a smaller radius and cap
	pcall(function()
		local UIS = game:GetService("UserInputService")
		if UIS.TouchEnabled and not UIS.KeyboardEnabled then
			for k, v in KitDresser.PHONE do
				(KitDresser :: any)[k] = v
			end
		end
	end)
	log(string.format("on: the city's Blender meshes within %d studs of the camera (at most %d at once), people and monsters within %d (at most %d), safe mode past +%d MB", KitDresser.RADIUS, KitDresser.CAP, KitDresser.UNIT_RADIUS, KitDresser.UNITS, KitDresser.MEM_GROWTH))
	-- every tier of a kit, and a published kit arriving: dress everything again
	KitFromData.onChange(function(kitName: string, what: string?)
		if what == "arms" then
			-- (some weapons' meshes are built: only those who carry them are dressed again)
			for key, w in lacking do
				if w.unit.Parent then
					queued[key] = w
				else
					lacking[key] = nil
				end
			end
			return
		end
		if what == "progress" then
			-- (more meshes built mid-tier: the live city near the camera tops up, units again)
			if kitName == "world" then
				kitVersion += 1
				gridDirty = true
			else
				KitDresser.again("model")
			end
			return
		end
		KitDresser.again(if kitName == "world" then "world" else "model")
		if what == "failed" then
			log("the " .. kitName .. " kit failed to build; those stay plain parts (" .. tostring(KitFromData.why(kitName)) .. ")")
		end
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
			meet(d)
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
	-- (who waits in the Gate you're going into: their models are asked for behind the loading screen)
	pcall(function()
		local player = game:GetService("Players").LocalPlayer
		local function expect()
			local list = player:GetAttribute("GateKinds")
			if type(list) == "string" and MonsterKit and MonsterKit.expect then
				MonsterKit.expect(string.split(list, ","))
				task.spawn(KitDresser.tellReady, player, list)
			end
		end
		player:GetAttributeChangedSignal("GateKinds"):Connect(expect)
		expect()
	end)
	local Purse: any = nil -- (what is built at once shares a frame: Hunter/FramePurse)
	pcall(function()
		Purse = require(hunter:FindFirstChild("FramePurse"))
	end)
	local hb
    local average=.0167
    hb = game:GetService("RunService").Heartbeat:Connect(function(dt)
        average+=.06*(math.min(dt,.1)-average)
        local budget=KitDresser.BUDGET*math.clamp(.023/average,.48,1)
        if Purse and (#pending>0 or next(queued)~=nil) then budget=Purse.share("dresser",budget) end
		if safeMode then
			-- (nothing more is laid on the city; whoever lives still gets their model)
			pcall(function()
				local n = 0
				while #pending > 0 and n < 64 do
					local d = table.remove(pending)
					n += 1
					if d.Parent and d:IsA("BasePart") and d:GetAttribute("KitRole") == nil then
						local unit, kind = KitDresser.unitOf(d)
						if unit and kind == "model" then
							local mode = KitDresser.modeOf(unit)
							if mode and stillDressed(unit, kind, mode) then
								KitDresser.want(unit, kind)
							end
						end
					end
				end
				if #pending > 512 then
					table.clear(pending)
				end
				if next(queued) ~= nil and (MeshLibrary.ready() or MeshLibrary.solids) then
					KitDresser.flush(KitDresser.BUDGET / 2)
				end
			end)
			return
		end
		local t0 = os.clock()
		local ok, err = pcall(function()
			-- the parts that came: their units queued (looked at in what time there is)
			local n = 0
			while #pending > 0 and (n < 8 or os.clock() - t0 < budget / 2) do
				local d = table.remove(pending)
				n += 1
				if d.Parent then
					KitDresser.consider(d)
				end
			end
			if next(queued) ~= nil and (MeshLibrary.ready() or WorldKit.ready() or MeshLibrary.solids) then
				local remaining=budget-(os.clock()-t0)
                -- (at least one figure a frame: on a slow computer the parts that came ate all of the time,
                -- and nobody was dressed for as long as a set or the city was still coming in)
                KitDresser.flush(math.clamp(remaining,0,budget*.62))
			end
			local left = budget - (os.clock() - t0)
			if left > 0 then
				KitDresser.stepWorld(left)
			end
		end)
		if not ok then
			errors += 1
			warn("[BitLeveling] dresser: a frame's dressing failed: " .. tostring(err))
		end
	end)
	local _ = hb
	-- near and far, four times a second; the sweep once a second; the memory every two
	task.spawn(function()
		local Stats = nil
		pcall(function()
			Stats = game:GetService("Stats")
		end)
		local function mem(): number?
			local ok, mb = pcall(function()
				return (Stats :: any):GetTotalMemoryUsageMb()
			end)
			return if ok and type(mb) == "number" then mb else nil
		end
		local base = mem()
		local beat = 0
		local reported = 0
		while true do
			task.wait(0.25)
			beat += 1
			local ok, err = pcall(KitDresser.tick)
			if not ok then
				errors += 1
				warn("[BitLeveling] dresser: the near/far pass failed: " .. tostring(err))
			end
			if beat % 4 == 0 then
				pcall(KitDresser.sweep)
			end
			if beat % 8 == 0 then
				local now = mem()
				if now and base then
					KitDresser.memory(now, base)
				end
			end
			-- (a line now and then while the city is being dressed: what it holds)
			if beat % 40 == 0 and not safeMode and worldLaid ~= reported then
				reported = worldLaid
				local s = KitDresser.stats()
				local now = mem()
				log(string.format("%d world meshes on %d parts near you (%d filed), %d people and monsters dressed%s", s.worldMeshes, s.worldDressed, s.worldParts, s.units, if now then string.format("; memory %d MB", now) else ""))
			end
		end
	end)
end

return KitDresser
