--!nocheck
--[[
	NOBODY IS EVER MISSING A PIECE (Hunter/GarbClient, Hunter/WholeBody): lune run tests/whole_body_check
	people arrive while their meshes fail: all of them, at random, only the bodies', once the memory
	is used up, or taken away again after they were drawn. In every frame each of the six R6 parts, the hair
	and the face must show in some form (a mesh, a joined mesh or a stand-in); a gap may last 0.4 s for
	a limb, 1.2 s for the hair and the face. And with nothing failing, no stand-in ever shows.
	And nobody is ever a BOX: until a figure's meshes are made, and for good where none may be, its clothes
	stand there in Roblox's own parts (Hunter/GarbWedges), within their numbers; the frame the meshes are
	on is the frame those go, never both, never neither.
	With the clothes' data at the server (MODELS=asked, MODELS=lost: tests/loader): whoever is near
	enough for the clothes in full waits for them in the finer simple shape, not the street's. And in
	every mode: a server that has only just started, and what your own figure wears until it answers.
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local I = roblox.Instance
local V3, CF = roblox.Vector3, roblox.CFrame
local TYPES = {
	Vector3 = V3, Vector2 = roblox.Vector2, CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum,
	UDim = roblox.UDim, UDim2 = roblox.UDim2, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
}
local function globals(more: any)
	local g = table.clone(TYPES)
	for k, v in more do g[k] = v end
	Loader.globals = g
end
globals({ Instance = I, game = { GetService = function() return {} end } })
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Looks = Loader.require(shared.Hunter.Looks)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local fails = 0
local function check(ok: any, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then fails += 1 end
end
-- (six to dress: Hunters of three classes, a masked one, two townspeople)
local rigs = {}
for i, w in { { "fighter", 5 }, { "mage", 3 }, { "tanker", 6 }, { "assassin", 2 }, { nil, 0 }, { nil, 0 } } do
	local look = Looks.forPerson("whole" .. i, nil, { class = w[1], rank = w[2], civilian = w[1] == nil })
	rigs[i] = R6Rig.build(look, { class = w[1], rank = w[2], civilian = w[1] == nil, npc = true, weapon = false })
end
local clock = 0
local function signal()
	local fns = {}
	return {
		Connect = function(_, fn)
			fns[fn] = true
			return { Disconnect = function() fns[fn] = nil end }
		end,
		fire = function(...) for fn in table.clone(fns) do fn(...) end end,
	}
end
local tagged: { [any]: boolean } = {}
local onTag, offTag
local Fake = {}
local meta: any = {}
local BASE = { Part = true, WedgePart = true, MeshPart = true }
local methods: any = {}
function methods.IsA(self, c) local k = rawget(self, "_c") return c == k or c == "Instance" or (c == "BasePart" and BASE[k] == true) end
function methods.GetAttribute(self, k) return rawget(self, "_a")[k] end
function methods.SetAttribute(self, k, v) rawget(self, "_a")[k] = v end
function methods.GetChildren(self) return table.clone(rawget(self, "_k")) end
function methods.FindFirstChild(self, n) for _, c in rawget(self, "_k") do if c.Name == n then return c end end return nil end
function methods.FindFirstChildWhichIsA(self, n) for _, c in rawget(self, "_k") do if c:IsA(n) then return c end end return nil end
function methods.IsDescendantOf(self, o) local a = self.Parent while a do if a == o then return true end a = a.Parent end return false end
function methods.GetPropertyChangedSignal(self, p) local s = rawget(self, "_s") s[p] = s[p] or signal() return s[p] end
function methods.GetAttributeChangedSignal(self, k) return methods.GetPropertyChangedSignal(self, "@" .. k) end
function methods.Destroy(self)
	for _, c in table.clone(rawget(self, "_k")) do c:Destroy() end
	self.Parent = nil
end
function methods.Clone(self)
	local c = Fake.new(rawget(self, "_c"))
	for k, v in rawget(self, "_p") do if k ~= "Parent" then rawget(c, "_p")[k] = v end end
	for k, v in rawget(self, "_a") do rawget(c, "_a")[k] = v end
	return c
end
meta.__index = function(self, k)
	if methods[k] then return methods[k] end
	if k == "ChildAdded" then return methods.GetPropertyChangedSignal(self, "ChildAdded") end
	if k == "Position" then return rawget(self, "_p").CFrame.Position end
	return rawget(self, "_p")[k]
end
meta.__newindex = function(self, k, v)
	local p = rawget(self, "_p")
	if k == "Parent" then
		local old = p.Parent
		if old then table.remove(rawget(old, "_k"), table.find(rawget(old, "_k"), self)) end
		p.Parent = v
		if v then
			table.insert(rawget(v, "_k"), self)
			local s = rawget(v, "_s").ChildAdded
			if s then s.fire(self) end
		end
		return
	end
	if p[k] == v then return end
	p[k] = v
	local s = rawget(self, "_s")[k]
	if s then s.fire() end
end
function Fake.new(c: string): any
	local base = if BASE[c] then { Transparency = 0, LocalTransparencyModifier = 0, Size = V3.new(1, 1, 1), CFrame = CF.new() } else {}
	base.Name = c
	return setmetatable({ _c = c, _p = base, _a = {}, _k = {}, _s = {} }, meta)
end
-- a copy of a real rig, standing at a place
local function copy(rig: any, at: Vector3): any
	local map = {}
	local m = Fake.new("Model")
	for _, p in rig:GetChildren() do
		if not p:IsA("BasePart") then continue end
		local q = Fake.new(p.ClassName)
		map[p.Name] = map[p.Name] or q
		q.Name, q.Size, q.CFrame, q.Color, q.Material, q.Transparency, q.Reflectance = p.Name, p.Size, p.CFrame + at, p.Color, p.Material, p.Transparency, p.Reflectance
		if p:IsA("Part") then q.Shape = p.Shape end
		for k, v in p:GetAttributes() do q:SetAttribute(k, v) end
		if p:FindFirstChildWhichIsA("SpecialMesh") then Fake.new("SpecialMesh").Parent = q end
		q.Parent = m
	end
	for _, p in m:GetChildren() do
		local from = nil
		for _, o in rig:GetChildren() do
			if o.Name == p.Name then from = o break end
		end
		local w = from and from:FindFirstChildWhichIsA("WeldConstraint")
		if w and w.Part0 and map[w.Part0.Name] then
			local n = Fake.new("WeldConstraint")
			n.Part0, n.Part1, n.Parent = map[w.Part0.Name], p, p
		end
	end
	return m
end
local function show(m: any, parent: any)
	m.Parent = parent
	for _, p in m:GetChildren() do
		if p:GetAttribute("GarbMesh") then
			tagged[p] = true
			onTag.fire(p)
		end
	end
end


-- (what fn(n) says of the n-th mesh asked for: false = it can't be made)
local function run(name: string, may: (number, string) -> boolean, o: any?)
	o = o or {}
	table.clear(tagged)
	onTag, offTag = signal(), signal()
	clock = 0
	local waiting: { any } = {}
	local function wait1()
		table.insert(waiting, coroutine.running())
		coroutine.yield()
	end
	local live = Fake.new("Workspace")
	local camera = Fake.new("Camera")
	camera.CFrame, camera.FieldOfView = CF.new(), 70
	live.CurrentCamera = camera
	local me: any = { Character = nil }
	local asked = 0
	local asset: any = {}
	function asset:CreateEditableMesh()
		asked += 1
		if not may(asked, "mesh") then return nil end
		local em: any = { n = 0 }
		local function id() em.n += 1 return em.n end
		em.AddVertex, em.AddNormal, em.AddColor, em.AddTriangle, em.SetFaceNormals, em.SetFaceColors = id, id, id, id, id, id
		function em:Destroy() end
		return setmetatable(em, { __index = function(_, k) error(k .. " is not a member of EditableMesh") end })
	end
	function asset:CreateDataModelContentAsync(_) wait1() error("not here", 0) end -- (the EditableMesh itself, then)
	function asset:CreateMeshPartAsync(_)
		wait1()
		if not may(asked, "part") then error("no memory for it", 0) end
		return Fake.new("MeshPart")
	end
	local services = {
		CollectionService = { GetTagged = function() local l = {} for p in tagged do table.insert(l, p) end return l end, GetInstanceAddedSignal = function() return onTag end, GetInstanceRemovedSignal = function() return offTag end, AddTag = function() end },
		RunService = { IsClient = function() return true end, RenderStepped = signal(), Heartbeat = signal() },
		AssetService = asset, Players = { LocalPlayer = me },
	}
	globals({
		Instance = Fake, workspace = live, warn = function() end, game = { GetService = function(_, n) return services[n] end },
		Content = { fromObject = function(em) return { em = em } end },
		os = setmetatable({ clock = function() return clock end }, { __index = os }),
		task = setmetatable({ wait = wait1, defer = function(f, ...) f(...) end, spawn = function(f, ...)
			local t = if type(f) == "thread" then f else coroutine.create(f)
			local ok, e = coroutine.resume(t, ...)
			if not ok then error(e, 0) end
			return t
		end }, { __index = {} }),
	})
	Loader.clear()
	local shared2 = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
	if o.server then
		-- (o.server(second): does the server answer an ask made now? It may wait first)
		local Parts = Loader.require(shared2.Hunter.PackParts)
		local answer = Parts.invoke
		Parts.invoke = function(list)
			if not o.server(clock, wait1, function() return clock end) then error("no answer", 0) end
			return answer(list)
		end
	end
	local Garb = Loader.require(shared2.Hunter.Garb)
	local C = Loader.require(shared2.Hunter.GarbClient)
	Garb.startClient()
	local Whole = Garb.whole
	local people = {}
	for i, r in rigs do
		local m = copy(r, V3.new(i * 5, 0, 10 + i * 14))
		for k, v in r:GetAttributes() do m:SetAttribute(k, v) end
		m.Parent = live
		if i == 1 then me.Character = m end
		for _, p in m:GetChildren() do
			if p:GetAttribute("GarbMesh") then
				tagged[p] = true
				onTag.fire(p)
			end
		end
		people[i] = m
	end
	-- what can be seen of someone: read off the parts themselves
	local function seen(p: any): boolean
		return p.Parent ~= nil and p.Transparency < 1 and p.LocalTransparencyModifier < 1
	end
	local function on(p: any): string?
		for _, w in p:GetChildren() do
			if (w:IsA("Weld") or w:IsA("WeldConstraint")) and w.Part0 and w.Part0 ~= p then return w.Part0.Name end
		end
		return nil
	end
	-- (and in how many of its three shapes at once: its meshes, a joined one, Roblox's own parts)
	local function sight(m: any): ({ [string]: boolean }, number, boolean, number)
		local out: { [string]: boolean } = {}
		local headFar = false
		local ways: { [string]: boolean } = {}
		local block, parts = false, 0
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") then
				if seen(p) then
					if p.Name == "GarbFar" then ways.far = true end
					-- (a coat's or a haircut's own part shown as the block it is)
					if p:GetAttribute("GarbMesh") or string.sub(p.Name, 1, 4) == "Hair" then block = true end
					if p.Name == "GarbNear" then
						-- (woven: a limb's cloth with the body in it, the head's with its hair, the eyes by themselves)
						ways.full = true
						local l = on(p)
						if p:GetAttribute("FacePart") == "eyes" then out.face = true
						elseif p:GetAttribute("FacePart") == nil and l == "Head" then out.hair = true
						elseif l and p.Material ~= roblox.Enum.Material.Neon then out[l] = true end
					elseif p.Name == "GarbFar" or p.Name == "StandIn" then
						local l = on(p)
						if l then out[l] = true end
						if l == "Head" then headFar = true end
					elseif p.Name == "FaceBit" then
						out.face = true
					elseif string.sub(p.Name, 1, 4) == "Hair" and p.Name ~= "HairShell" then
						out.hair = true
					else
						out[p.Name] = true
					end
				end
				for _, k in p:GetChildren() do
					if k.Name == "GarbMesh" and seen(k) then
						ways.full = true
						if p:GetAttribute("GarbBody") then out[on(p) or "?"] = true end
						if p.Name == "HairShell" then out.hair = true end
						if p:GetAttribute("Face") and string.sub(p:GetAttribute("GarbMesh"), 1, 3) == "fe_" then out.face = true end
					end
				end
			elseif p.Name == "GarbWedges" then
				for _, k in p:GetChildren() do
					parts += 1
					if k:IsA("BasePart") and seen(k) then
						ways.box = true
						local l = on(k)
						if k.Name == "FaceBit" then out.face = true elseif l == "Head" then out.hair = true elseif l then out[l] = true end
					end
				end
			elseif p.Name == "StandIn" then
				for _, k in p:GetChildren() do
					if k:IsA("BasePart") and seen(k) then
						if k.Name == "FaceBit" then out.face = true elseif string.sub(k.Name, 1, 4) == "Hair" then out.hair = true end
					end
				end
			end
		end
		if headFar then out.hair, out.face = true, true end
		local n = 0
		for _ in ways do n += 1 end
		return out, n, block, parts
	end
	local WHAT = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "hair", "face" }
	local gap, worst, who, stood = {}, {}, {}, 0
	local double, blocks, mostParts, boxes = nil, 0, 0, 0
	local torn, tornMost, nearby = {}, 0, 0
	local wants = {}
	for i, m in people do
		wants[i] = { hair = m:FindFirstChild("HairShell") ~= nil, face = false }
		for _, p in m:GetChildren() do
			if p:GetAttribute("Face") and string.sub(p:GetAttribute("GarbMesh") or "", 1, 3) == "fe_" then wants[i].face = true end
		end
	end
	local errors = {}
	local half, halfMost, halfWho = {}, 0, 0
	for f = 1, o.frames or 900 do
		local go = waiting
		waiting = {}
		local t0 = clock
		C.step()
		for _, t in go do
			local ok, e = coroutine.resume(t)
			if not ok then table.insert(errors, tostring(e)) end
		end
		services.RunService.Heartbeat.fire(1 / 60)
		clock = t0 + 1 / 60
		if o.each then o.each(f, people, C) end
		stood = math.max(stood, Whole.standing)
		for i, m in people do
			local fig = C.figs[m]
			torn[i] = if fig and fig.want == 0 and fig.shown == 2 then (torn[i] or 0) + 1 / 60 else 0
			tornMost = math.max(tornMost, torn[i])
			nearby += if fig and fig.want == 0 then 1 else 0
			-- (somebody with only some of their clothes: neither the simple shape nor nearly all of the fine one)
			if fig and not fig.far and not fig.box then
				local laid, all = 0, 0
				for p in fig.parts do
					if p.Parent then
						all += 1
						local mesh = fig.laid[p]
						laid += if mesh and mesh.Parent and mesh.LocalTransparencyModifier < 1 then 1 else 0
					end
				end
				half[i] = if laid < all * 11 / 12 then (half[i] or 0) + 1 / 60 else 0
			else
				half[i] = 0
			end
			if half[i] > halfMost then halfMost, halfWho = half[i], i end
			local s, ways, block, parts = sight(m)
			if ways > 1 then double = double or string.format("person %d in two shapes at once at %.2f s", i, clock) end
			if block then blocks += 1 end
			if parts > 0 then boxes += 1 end
			mostParts = math.max(mostParts, parts)
			for _, w in WHAT do
				if (w == "hair" or w == "face") and not wants[i][w] then continue end
				local key = i .. w
				if s[w] then
					gap[key] = 0
				else
					gap[key] = (gap[key] or 0) + 1 / 60
					local kind = if w == "hair" or w == "face" then "head" else "limb"
					if gap[key] > (worst[kind] or 0) then worst[kind], who[kind] = gap[key], "person " .. i .. "'s " .. w end
				end
			end
		end
	end
	check((worst.limb or 0) <= 0.4 and (worst.head or 0) <= 1.2 and #errors == 0, string.format("%s: a limb was gone %.2f s at most, hair or face %.2f s (%d of %d meshes made, %d stand-ins at once)", name, worst.limb or 0, worst.head or 0, C.stats().built, asked, stood)
		.. (if (worst.limb or 0) > 0.4 then "; " .. who.limb else "") .. (if (worst.head or 0) > 1.2 then "; " .. who.head else "") .. (if #errors > 0 then "; " .. errors[1] else ""))
	if o.half ~= false then
		check(halfMost <= 0.5, string.format("%s: nobody stands there with only some of their clothes (%.2f s at most, person %d)", name, halfMost, halfWho))
	end
	check(not double, name .. ": nobody is ever in two shapes at once" .. (if double then ": " .. double else ""))
	if o.boxless ~= false then
		check(blocks == 0 and mostParts <= 450 and boxes > 0, string.format("%s: nobody is ever a box (%d looks at one); %d looks at somebody in Roblox's own parts, %d of them at most", name, blocks, boxes, mostParts))
	end
	return stood, Whole.standing, C, tornMost, nearby
end
local function dice(seed: number)
	local s = seed
	return function(): number
		s = (s * 16807) % 2147483647
		return s / 2147483647
	end
end

local stood, _, _, torn, nearby = run("every mesh comes", function() return true end)
if Loader.asked == "asked" or Loader.asked == "lost" then
	-- (with the data beside its index, as it was before, this is 1.58 s: they wait for their full
	-- clothes in it. Here it's about 0.8: they get the finer shape between)
	check(nearby > 0 and torn < 1, string.format("near you, nobody waits in the street's rough shape (%.2f s at most)", torn))
end
check(stood == 0, "and no stand-in is ever needed (" .. stood .. ")")
-- (a haircut's or a hood's stand-in was a box as big as the head: a black cube with the face inside it)
local hidden = {}
local function faces(f, people)
	if f % 60 ~= 0 then return end
	for i, m in people do
		local head = m:FindFirstChild("Head")
		for _, p in m:GetChildren() do
			if head and p:IsA("BasePart") and p:GetAttribute("GarbMesh") and p.Transparency < 1 and not p:GetAttribute("Face") then
				local at = p.CFrame:PointToObjectSpace(head.CFrame * V3.new(0, 0, -head.Size.Z / 2 - 0.02))
				if math.abs(at.X) < p.Size.X / 2 and math.abs(at.Y) < p.Size.Y / 2 and math.abs(at.Z) < p.Size.Z / 2 then
					hidden["person " .. i .. "'s " .. p.Name] = true
				end
			end
		end
	end
end
run("no mesh can be made at all", function() return false end, { each = faces })
run("the device refuses each one at the last step", function(_, step) return step ~= "part" end, { each = faces })
local names = {}
for n in hidden do table.insert(names, n) end
check(#names == 0, "and no stand-in box hides a face" .. (if #names > 0 then ": " .. table.concat(names, ", ") else ""))
for seed = 1, 6 do
	local d = dice(seed * 7919)
	local bad = {}
	run("one in " .. (if seed % 2 == 0 then "two" else "four") .. " fails, throw " .. seed, function(n)
		if bad[n] == nil then bad[n] = d() < (if seed % 2 == 0 then 0.5 else 0.25) end
		return not bad[n]
	end)
end
for _, n in { 3, 12, 40, 90 } do
	run("the memory is used up after " .. n .. " meshes", function(k) return k <= n end)
end
-- a server that has only just started: whoever joins asks for their clothes at once, and it is still busy.
-- Your own figure (person 1) is in the finer simple shape until it answers, and then in full
do
	local was = Loader.asked
	Loader.asked = "asked"
	local function late(name: string, server: any, from: number, by: number)
		local plain, rough, full, bare = 0, 0, nil, false
		run("a server that has only just started, " .. name, function() return true end, { frames = (by + 5) * 60, server = server, each = function(f, people, C)
			local fig = C.figs[people[1]]
			bare = bare or C.failed == true
			rough = if fig and fig.shown == 2 then rough + 1 / 60 else 0
			plain = math.max(plain, rough)
			if fig and fig.shown == 0 and not full then full = f / 60 end
		end })
		check(not bare and plain < 1 and full ~= nil and full >= from and full <= by, string.format("your own figure: %s (%d s at most), never plain, in the street's rough shape for %.2f s at most", if full then string.format("in full after %.1f s", full) else "never in full", by, plain))
	end
	late("8 s until its first answer", function(_, wait1, now)
		while now() < 8 do wait1() end
		return true
	end, 8, 12)
	late("nothing at all for 45 s", function(at, wait1, now)
		if at < 45 then
			while now() < at + 60 do wait1() end -- (an ask that is never answered)
			return false
		end
		return true
	end, 45, 75)
	Loader.asked = was
end
-- (drawn, then taken away: the engine lets content go when it's short)
do
	local d = dice(4242)
	local _, left = run("meshes taken away again after they were drawn", function() return true end, { frames = 1500, each = function(f, people)
		if f > 400 and f < 1000 and f % 20 == 0 then
			local m = people[1 + math.floor(d() * #people)]
			for _, p in m:GetChildren() do
				if (p.Name == "GarbFar" or p.Name == "GarbNear") and d() < 0.5 then
					p:Destroy()
				else
					for _, k in p:GetChildren() do
						if k.Name == "GarbMesh" and d() < 0.3 then k:Destroy() end
					end
				end
			end
		end
	end })
	print("        (" .. left .. " stand-ins still up at the end)")
end
print(if fails == 0 then "\nNobody is ever missing a piece." else string.format("\n%d check(s) failed.", fails))
process.exit(if fails == 0 then 0 else 1)
