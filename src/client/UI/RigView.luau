--[[
	RIG VIEW (BitLeveling): the R6 rig the live city walks (Hunter/R6Rig), for the figures on the
	life-sim screens: the HUD, the NEW LIFE creator, the event card, the side panel's people, the
	death scene and the cutscenes' stage. One character everywhere.
	  - you: the look you made (life.r6: the NEW LIFE creator's picks, or the CHARACTER creator's),
	    at your rank and class, with your weapon and charm on the whole figure
	  - the people in your life: who they are (Engine/Party.lookOf, sent as appearance.person: the
	    same look the party screen and their profile show), built by Hunter/Looks.forPerson,
	    which dresses them from Hunter/Wardrobe as the city's NPCs are dressed
	  - anyone else with only an old-style look: a look dealt from it (Hunter/Looks.forPerson,
	    everyday clothes, mixed), the same one every time
	Children are drawn smaller, with a bigger head for their size (the rig has no age of its own;
	the copy is scaled here, as the old figure was).

	A rig is about 78 parts and takes ~15 ms to build; a copy of a built one takes well under a
	millisecond. So each look is built once (a template; the last MAX_TEMPLATES are kept) and
	every view gets a copy. The Blender kit dresses the copies where they're shown
	(client/KitDresser: anything with R6Look in a ViewportFrame).

		RigView.on() -> boolean                 this game draws R6 rigs (the Hunter style)
		RigView.lookOf(appearance) -> look?     the R6 look an appearance has
		RigView.key(appearance, portrait) -> string   what makes two figures the same
		RigView.model(appearance, opts?) -> (Model?, info?)   a copy, anchored, feet at y 0, facing -Z
		    opts.portrait  head and shoulders: no weapon
		    info = { height, top, headY, headSize, scale }
		RigView.stats() -> { builds, copies, templates, live }
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(script.Parent.Theme)

local RigView = {}

RigView.MAX_TEMPLATES = 48

-- ── the modules (found once, only in a game that has them) ────────────────
-- (not found yet is not "never": the Hunter folder can replicate a moment after this client's
-- scripts start. A miss used to be kept for good, and every figure fell back to the old block
-- look for the whole session: the creator's figure, the life screens, and the look sent at BE
-- BORN. It's looked for again every few seconds, and the first miss is logged)
local mods: any = nil
local nextTry = 0
local warned = false
local function load(): any
	if mods then
		return mods
	end
	if os.clock() < nextTry then
		return nil
	end
	local found: any = nil
	local _, err = pcall(function()
		local Shared = ReplicatedStorage:FindFirstChild("LifeSim") or ReplicatedStorage:WaitForChild("LifeSim", 5)
		local H = Shared and (Shared:FindFirstChild("Hunter") or Shared:WaitForChild("Hunter", 5))
		if not H then
			error("no LifeSim.Hunter folder yet")
		end
		local m: any = { R6Rig = require(H:WaitForChild("R6Rig") :: any), Looks = require(H:WaitForChild("Looks") :: any) }
		pcall(function()
			m.Accessories = require(H:WaitForChild("Accessories") :: any)
		end)
		pcall(function()
			m.Weapons = require(H:WaitForChild("Weapons") :: any)
		end)
		pcall(function()
			m.Wardrobe = require(H:WaitForChild("Wardrobe") :: any)
		end)
		pcall(function()
			m.OneLook = require(H:WaitForChild("OneLook", 2) :: any)
		end)
		pcall(function()
			m.WeaponModels = require(H:WaitForChild("WeaponModels", 2) :: any)
		end)
		pcall(function()
			m.Unlocks = require(H:WaitForChild("Unlocks", 2) :: any)
		end)
		m.folder = H
		found = m
	end)
	if not found then
		nextTry = os.clock() + 3
		if not warned then
			warned = true
			warn("[BitLeveling] rigview: the R6 rig didn't load (" .. tostring(err) .. "); trying again")
		end
		return nil
	end
	mods = found
	print("[BitLeveling] rigview: the R6 rig is in: every figure is your R6 character")
	-- (a figure built before the kit came is built for parts: R6Rig fits the head and smooths
	-- the pieces for the kit only when it's there. When the body's kit comes, or a published
	-- one, the templates are built again, and the figures on show are rebuilt (RigView.onChange))
	pcall(function()
		local KitFromData = require(found.folder:WaitForChild("KitFromData") :: any)
		-- (only then: every batch of weapon meshes says "arms", every few clothes "progress", and
		-- each used to rebuild every figure on the screen, which so was never seen finished. Those
		-- are laid over the figures that stand there: client/KitDresser)
		KitFromData.onChange(function(kitName: string, what: string?)
			if kitName ~= "world" and (what == "tier1" or what == "published") then
				RigView.forget()
			end
		end)
	end)
	return mods
end
RigView.modules = load

function RigView.on(): boolean
	return Theme.isHunter() and load() ~= nil
end

-- ── which look ─────────────────────────────────────────────────────────────
local function hash(text: string): number
	local h = 5381
	for i = 1, #text do
		h = (h * 33 + string.byte(text, i)) % 2147483647
	end
	return h
end

-- an old-style look (Engine/Avatar) as a seed: the same stranger looks the same every time
local function oldSeed(look: any): string
	if type(look) ~= "table" then
		return "someone"
	end
	local keys = {}
	for k, v in look do
		if type(v) ~= "table" then
			table.insert(keys, tostring(k) .. "=" .. tostring(v))
		end
	end
	table.sort(keys)
	return table.concat(keys, ";")
end

local FIELD_ORDER: { string }? = nil
local function lookKey(look: any): string
	local m = load()
	if not FIELD_ORDER then
		local list = {}
		for f in m.Looks.FIELDS do
			table.insert(list, f)
		end
		table.sort(list)
		FIELD_ORDER = list
	end
	local parts = {}
	for _, f in FIELD_ORDER :: { string } do
		table.insert(parts, tostring(look[f]))
	end
	table.insert(parts, table.concat(look.accessories or {}, ","))
	return table.concat(parts, "|")
end

-- the looks dealt from a person or an old look, kept (they cost a little to work out)
local dealt: { [string]: any } = {}
local dealtCount = 0
local function remember(key: string, look: any): any
	if dealtCount > 400 then
		table.clear(dealt)
		dealtCount = 0
	end
	dealt[key] = look
	dealtCount += 1
	return look
end

function RigView.lookOf(ap: any): any
	local m = load()
	if not m or type(ap) ~= "table" then
		return nil
	end
	local Looks = m.Looks
	if type(ap.r6) == "table" then
		return Looks.clean(ap.r6)
	end
	local desc = ap.person
	if type(desc) == "table" then
		local id = tostring(desc.person or ("seed:" .. tostring(desc.seed or 1)))
		local key = "p:" .. id .. "|" .. tostring(desc.preset) .. "|" .. tostring(desc.civilian) .. "|" .. tostring(desc.class) .. "|" .. tostring(desc.rank)
		local have = dealt[key]
		if have then
			return have
		end
		local ok, look = pcall(Looks.forPerson, id, desc.preset, desc)
		if ok and type(look) == "table" then
			return remember(key, Looks.clean(look))
		end
	end
	local seed = "look:" .. oldSeed(ap.look)
	local have = dealt[seed]
	if have then
		return have
	end
	local ok, look = pcall(Looks.forPerson, seed, nil, { civilian = true, mixed = true })
	return remember(seed, Looks.clean(if ok then look else nil))
end

-- ── how old they look ──────────────────────────────────────────────────────
-- (the body's scale and the head's, as Engine/Avatar drew a child)
local function ageScale(age: number?): (number, number)
	local a = tonumber(age) or 30
	if a < 4 then
		return 0.5, 0.74
	elseif a < 9 then
		return 0.62, 0.8
	elseif a < 13 then
		return 0.75, 0.87
	elseif a < 17 then
		return 0.88, 0.94
	end
	return 1, 1
end

-- the extras the figure wears that aren't in the look: your rank, class, weapon and charm
local function extrasOf(ap: any, portrait: boolean): any
	local m = load()
	local out: any = { rank = 0 }
	local desc = type(ap.person) == "table" and ap.person or nil
	if type(ap.r6) == "table" and m.OneLook then
		-- your character: built as the city builds it (Hunter/OneLook), its weapon, charm and
		-- wearables on top of the look
		local o = m.OneLook.opts(ap, { portrait = portrait })
		o.npc = true
		return o
	elseif type(ap.r6) == "table" then
		out.rank = tonumber(ap.rank) or 0
		out.class = if type(ap.class) == "string" then ap.class else nil
		out.civilian = out.rank <= 0
	elseif desc then
		out.rank = tonumber(desc.rank) or 0
		out.class = if type(desc.class) == "string" then desc.class else nil
		out.civilian = desc.civilian == true or out.rank <= 0
	else
		out.civilian = true
	end
	local gear = type(ap.gear) == "table" and ap.gear or nil
	out.weapon = false
	if not portrait and gear and m.Weapons and type(ap.r6) == "table" then
		local ok, base, stars, shiny = pcall(m.Weapons.parse, gear.weapon)
		if ok and base then
			out.weapon = { base = base, stars = stars, shiny = shiny }
			out.weaponKey = tostring(gear.weapon)
		end
	end
	local charm = gear and gear.charm
	if type(charm) == "string" and m.Accessories and m.Accessories.find(charm) then
		out.accessories = { charm }
	end
	return out
end

-- the haircut, if this place has it fetched (else the rig's block hair stands in)
local function hairFor(id: any): Instance?
	if type(id) ~= "number" or id == 0 then
		return nil
	end
	local cache = ReplicatedStorage:FindFirstChild("HunterHairCache")
	local a = cache and cache:FindFirstChild(tostring(id))
    return if a and a:FindFirstChild("Handle") then a else nil
end

function RigView.key(ap: any, portrait: boolean?): string
	if type(ap) ~= "table" or not load() then
		return ""
	end
	local look = RigView.lookOf(ap)
	if not look then
		return ""
	end
	local x = extrasOf(ap, portrait == true)
	local body, head = ageScale(ap.age)
	return table.concat({
		lookKey(look),
		tostring(x.rank),
		tostring(x.class),
		tostring(x.civilian),
		tostring(x.weaponKey),
		tostring(x.element),
		table.concat(x.accessories or {}, ","),
		if hairFor(look.hair) then "h" else "b",
		tostring(body) .. "/" .. tostring(head),
		if portrait then "p" else "f",
	}, "#")
end

-- ── the templates ──────────────────────────────────────────────────────────
local templates: { [string]: any } = {}
local order: { string } = {}
local counts = { builds = 0, copies = 0, live = 0 }

local function keep(key: string, model: Model)
	templates[key] = model
	table.insert(order, key)
	while #order > RigView.MAX_TEMPLATES do
		local old = table.remove(order, 1)
		local t = old and templates[old]
		templates[old :: string] = nil
		if t then
			t:Destroy()
		end
	end
end

local function touch(key: string)
	local i = table.find(order, key)
	if i and i < #order then
		table.remove(order, i)
		table.insert(order, key)
	end
end

local function build(look: any, x: any): Model?
	local m = load()
	local hair = hairFor(look.hair)
	local ok, model = pcall(m.R6Rig.build, look, {
		name = "Figure",
		npc = true,
		civilian = x.civilian,
		rank = if x.rank > 0 then x.rank else nil,
		class = x.class,
		weapon = x.weapon,
		accessories = x.accessories,
		element = x.element,
		hair = if hair then hair:Clone() else nil,
	})
	if not ok or not model then
		return nil
	end
	-- (the weapon's enchants glow on it, as in the city: server/HunterLive spawnCharacter)
	if type(x.weapon) == "table" and type(x.weapon.enchants) == "table" and #x.weapon.enchants > 0 and m.WeaponModels then
		pcall(m.WeaponModels.enchant, model, x.weapon.enchants)
	end
	counts.builds += 1
	-- (the figure stands still: no joints, every part anchored where it was built)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.CastShadow = false
		end
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		pcall(function()
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end)
	end
	return model
end

-- a child: the whole figure scaled down about its feet, the head (and what's on it) a little less
local function scaleFor(model: Model, body: number, headK: number)
	if body == 1 and headK == 1 then
		return
	end
	local head = model:FindFirstChild("Head")
	-- what rides the head: everything welded to it (the face, the hair, a hat), not the neck's joint
	local links: { [any]: { any } } = {}
	local function link(a: any, b: any)
		if a and b then
			links[a] = links[a] or {}
			links[b] = links[b] or {}
			table.insert(links[a], b)
			table.insert(links[b], a)
		end
	end
	for _, j in model:GetDescendants() do
		if j:IsA("WeldConstraint") then
			link(j.Part0, j.Part1)
		elseif j:IsA("JointInstance") and not j:IsA("Motor6D") then
			link((j :: any).Part0, (j :: any).Part1)
		end
	end
	local onHead: { [any]: boolean } = {}
	if head then
		local queue = { head }
		onHead[head] = true
		while #queue > 0 do
			local p = table.remove(queue)
			for _, q in links[p] or {} do
				if not onHead[q] and q:IsA("BasePart") then
					onHead[q] = true
					table.insert(queue, q)
				end
			end
		end
		-- (an accessory's handle is the head's too)
		for _, acc in model:GetChildren() do
			if acc:IsA("Accessory") then
				local h = acc:FindFirstChild("Handle")
				if h then
					onHead[h] = true
				end
			end
		end
	end
	local neck = if head then (head :: BasePart).Position - Vector3.new(0, (head :: BasePart).Size.Y / 2, 0) else Vector3.new(0, 4, 0)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			local k = if onHead[p] then headK else body
			local pos = p.Position
			local to = if onHead[p] then neck * body + (pos - neck) * headK else pos * body
			local turn = p.CFrame - pos
			p.Size = p.Size * k
			p.CFrame = CFrame.new(to) * turn
			for _, c in p:GetChildren() do
				if c:IsA("SpecialMesh") then
					if c.MeshType == Enum.MeshType.FileMesh then
						c.Scale = c.Scale * k
					end
					c.Offset = c.Offset * k
				end
			end
		end
	end
end

-- the figure's measures, for the camera (in the copy's own space: feet at y 0)
local function measure(model: Model, scale: number): any
	local head = model:FindFirstChild("Head") :: BasePart?
	if head then
		local headY = head.Position.Y
		local headSize = head.Size.Y
		local height = headY + headSize / 2
		return { height = height, top = height + 0.25 * scale, headY = headY, headSize = headSize, scale = scale }
	end
	return { height = 5 * scale, top = 5.3 * scale, headY = 4.6 * scale, headSize = 1.25 * scale, scale = scale }
end

function RigView.model(ap: any, opts: any?): (Model?, any)
	local m = load()
	if not m or type(ap) ~= "table" then
		return nil, nil
	end
	local portrait = opts ~= nil and opts.portrait == true
	local look = RigView.lookOf(ap)
	if not look then
		return nil, nil
	end
	local x = extrasOf(ap, portrait)
	local body, headK = ageScale(ap.age)
	local base = table.concat({ lookKey(look), tostring(x.rank), tostring(x.class), tostring(x.civilian), tostring(x.weaponKey), tostring(x.element), table.concat(x.accessories or {}, ","), if hairFor(look.hair) then "h" else "b" }, "#")
	local t = templates[base]
	if t then
		touch(base)
	else
		t = build(look, x)
		if not t then
			return nil, nil
		end
		keep(base, t :: Model)
	end
	-- (a copy the kit hasn't dressed yet is dressed where it's shown: client/KitDresser)
	local copy = t:Clone()
	counts.copies += 1
	scaleFor(copy, body, headK)
	return copy, measure(copy, body)
end

-- a view tells this when it shows a figure, and when it lets one go (for the counts)
function RigView.shown(delta: number)
	counts.live = math.max(0, counts.live + delta)
end

function RigView.stats(): any
	return { builds = counts.builds, copies = counts.copies, templates = #order, live = counts.live }
end

-- forget the templates (the kit's tier changing what a build looks like): the next of each look is
-- built again, with the kit
local forgetters: { () -> () } = {}
function RigView.forget()
	for _, t in templates do
		t:Destroy()
	end
	table.clear(templates)
	table.clear(order)
	-- (the figures on show are built again too: client/UI/AvatarView listens)
	for _, fn in forgetters do
		task.spawn(fn)
	end
end
-- fn() each time the templates are dropped (a kit tier came)
function RigView.onForget(fn: () -> ())
	table.insert(forgetters, fn)
end

-- forget every template and the counts (a test)
function RigView.reset()
	for _, t in templates do
		t:Destroy()
	end
	table.clear(templates)
	table.clear(order)
	counts.builds, counts.copies, counts.live = 0, 0, 0
end

return RigView
