--[[
	WHAT A CROWD COSTS TO DRAW (Hunter/GarbFar, Hunter/GarbClient):
		lune run tests/far_figures_check
	  1. every haircut and every piece's shape has its far shapes, facing out, the size of the full one
	  2. a street of 16 players and 30 townspeople: the triangles and the draws, before and after, on
	     High, Medium and Low; mid range is a third of full or less, far a tenth or less
	  3. who's drawn how: your own figure always full, the nearest few full, no more than there's room
	     for, and nobody flickers between two steps
	  4. the client's work comes in slices: no frame is given more than its budget (and a little), a
	     newcomer shows within a few frames, and a figure's steps swap whole (never bare, never both)
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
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
local Garb = Loader.require(shared.Hunter.Garb)
local GarbFar = Loader.require(shared.Hunter.GarbFar)
local KitCodec = Loader.require(shared.Hunter.KitCodec)
GarbFar.use(Garb.row, Garb.bend)

local fails = 0
local function check(ok: any, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then fails += 1 end
end

-- ── 1. the far shapes ─────────────────────────────────────────────────────────
do
	local n, none, inside, off = 0, {}, {}, {}
	local function volume(s: any): number
		local v = 0
		for t = 1, s.nt * 3, 3 do
			local a, b, c = s.tri[t], s.tri[t + 1], s.tri[t + 2]
			v += V3.new(s.x[a], s.y[a], s.z[a]):Dot(V3.new(s.x[b], s.y[b], s.z[b]):Cross(V3.new(s.x[c], s.y[c], s.z[c])))
		end
		return v
	end
	for _, k in { "box", "wedge", "ball" } do
		if volume(GarbFar.shape(k, 1)) <= 0 then table.insert(inside, k) end
	end
	local names = {}
	for _, h in Looks.HAIR do
		if h.kit then names[h.kit .. ".main"] = true end
	end
	names["hair_hat.main"], names["hair_hat_long.main"] = true, true
	for k in names do
		n += 1
		for level = 1, 3 do
			local s = GarbFar.shape(k, level)
			if not s then
				table.insert(none, k .. "@" .. level)
				continue
			end
			local lo, hi = V3.new(9, 9, 9), V3.new(-9, -9, -9)
			for i = 1, s.nv do
				local p = V3.new(s.x[i], s.y[i], s.z[i])
				lo, hi = lo:Min(p), hi:Max(p)
			end
			local d = hi - lo
			if math.min(d.X, d.Y, d.Z) < (if level == 3 then 0.65 else 0.75) or math.max(d.X, d.Y, d.Z) > 1.13 then table.insert(off, string.format("%s@%d %.2f %.2f %.2f", k, level, d.X, d.Y, d.Z)) end
		end
	end
	local pieces, big = 0, {}
	for _, name in Garb.names() do
		local d = Garb.info(name)
		for _, e in d do
			if type(e) ~= "table" then continue end
			pieces += 1
			local s = V3.new(e[10], e[11], e[12])
			local area = s.X * s.Y * s.Z / math.min(s.X, s.Y, s.Z)
			if e[1] == "main" and area > 1.2 and not string.find(name, "beads") and not string.find(name, "chain") and not string.find(name, "bell_anklets") and not (GarbFar.shape(name .. "." .. e[1], 1) and GarbFar.shape(name .. "." .. e[1], 2)) then
				table.insert(big, name .. "." .. e[1])
			end
		end
	end
	check(#none == 0 and #inside == 0 and #off == 0, n .. " haircuts have their far shapes, as big as the cut" .. (if #none + #inside + #off > 0 then ": " .. table.concat(none, " ") .. " " .. table.concat(inside, " ") .. " " .. table.concat(off, "; ") else ""))
	check(#big == 0, pieces .. " meshes of clothes: none of the big ones is lost far off" .. (if #big > 0 then ": " .. table.concat(big, " ") else ""))
end

-- ── 2. the street ─────────────────────────────────────────────────────────────
local seed = 11
local function rand(a: number, b: number): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return a + seed % (b - a + 1)
end
-- what one figure costs at each step: { tris = { [0] full, mid, far }, meshes = the same }, no weapon
local function cost(rig: any): any
	local full, draws, clear = 0, 0, 0
	local near, nears = 0, 0 -- (as it's drawn near you: woven, Hunter/GarbFar.near)
	for _, p in rig:GetDescendants() do
		if not p:IsA("BasePart") then continue end
		local g = p:GetAttribute("GarbMesh")
		if g then
			full += Garb.row(string.match(g, "^([^~]+)"))[6]
			draws += 1
			if p:GetAttribute("GarbClear") then clear += 1 end
			if GarbFar.apart(p) then
				near += Garb.row(string.match(g, "^([^~]+)"))[6]
				nears += 1
			end
		elseif p.Name == "FaceBit" or p.Name == "Head" then
			full += 200 -- (about what the engine draws a ball with)
			draws += 1
			near += 200
			nears += 1
		end
	end
	local look = GarbFar.read(rig)
	for _, lane in GarbFar.near(look, if rig:GetAttribute("Townsfolk") then GarbFar.NEAR.town else GarbFar.NEAR.hunter) do
		near += GarbFar.weave(lane).nt
		nears += 1
	end
	local r = { rig = rig, full = full, draws = draws, clear = clear, tris = { [0] = near }, meshes = { [0] = nears } }
	for level = 1, 3 do
		local n, m = 200, 1
		for _, g in GarbFar.join(look, level) do
			for lane = 1, 2 do
				if g[lane] then
					n += g[lane].nt
					m += 1
				end
			end
		end
		r.tris[level], r.meshes[level] = n, m
	end
	return r
end
local rigs: { any } = {}
local classes = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
for i = 1, 46 do
	local rig
	if i <= 16 then
		-- (a full server: every class, from new Hunters to S rank, more of them high)
		local c, tier = classes[(i - 1) % 6 + 1], math.min(6, 2 + (i - 1) % 5 + (if i > 10 then 1 else 0))
		local l = Looks.wearSet(Looks.random(rand, { class = c }), Looks.gearSet(c, tier, 1 + i % 3))
		rig = R6Rig.build(l, { class = c, rank = tier, npc = true, weapon = false })
	else
		rig = R6Rig.build(Looks.random(rand, { civilian = true }), { npc = true, weapon = false, civilian = true })
	end
	local r = cost(rig)
	r.player = i <= 16
	rigs[i] = r
end
-- (each alone: tests and docs that want one person's price read these lines)
do
	local function say(name: string, r: any)
		print(string.format("        %-34s (its pieces %d in %d) near %6d triangles %3d meshes | mid %5d / %2d | far %5d / %2d | plain %4d / %d | see-through %d", name, r.full, r.draws, r.tris[0], r.meshes[0], r.tris[1], r.meshes[1], r.tris[2], r.meshes[2], r.tris[3], r.meshes[3], r.clear))
	end
	local function middle(from: number, to: number): any
		local list = {}
		for i = from, to do table.insert(list, rigs[i]) end
		table.sort(list, function(a, b) return a.full < b.full end)
		return list[math.ceil(#list / 2)], list[#list]
	end
	local mid, _ = middle(1, 16)
	say("a Hunter, typical", mid)
	local top, name = nil, ""
	for _, c in classes do
		for tier = 1, 6 do
			for style = 1, 3 do
				local g = Looks.gearSet(c, tier, style)
				local l = Looks.wearSet(Looks.DEFAULT, g)
				l.hair = "k_ponytail_high"
				local rig = R6Rig.build(l, { class = c, rank = tier, npc = true, weapon = false })
				local n = 0
				for _, p in rig:GetDescendants() do
					local m = p:IsA("BasePart") and p:GetAttribute("GarbMesh")
					if m then n += Garb.row(string.match(m, "^([^~]+)"))[6] end
				end
				if not top or n > top.n then
					top, name = { rig = rig, n = n }, g.name
				else
					rig:Destroy()
				end
			end
		end
	end
	say("the heaviest set, " .. name, cost(top.rig))
	local town, most = middle(17, 46)
	say("a townsperson, typical", town)
	say("a townsperson, the heaviest here", most)
end
local GarbClientSort: any
do
	local worst1, worst2, sum = 0, 0, { [0] = 0, 0, 0, 0 }
	-- what one person costs at most, near you (docs/DEVICES.md)
	local most = { hunter = { 0, 0 }, town = { 0, 0 } }
	for _, r in rigs do
		local m = if r.player then most.hunter else most.town
		m[1], m[2] = math.max(m[1], r.tris[0]), math.max(m[2], r.meshes[0])
	end
	check(most.hunter[1] <= 12000 and most.hunter[2] <= 45, string.format("a Hunter near you: %d triangles in %d meshes at most", most.hunter[1], most.hunter[2]))
	check(most.town[1] <= 4700 and most.town[2] <= 20, string.format("a townsperson near you: %d triangles in %d meshes at most", most.town[1], most.town[2]))
	for _, r in rigs do
		worst1 = math.max(worst1, r.tris[1] / r.full)
		worst2 = math.max(worst2, r.tris[2] / r.full)
		sum[0] += r.full
		for l = 1, 3 do sum[l] += r.tris[l] end
	end
	check(sum[1] / sum[0] < 0.30 and worst1 < 0.40, string.format("mid range is %.0f%% of full (the worst figure %.0f%%): %d triangles a figure, not %d", sum[1] / sum[0] * 100, worst1 * 100, sum[1] / #rigs, sum[0] / #rigs))
	check(sum[2] / sum[0] < 0.11 and worst2 < 0.16, string.format("far is %.0f%% (the worst %.0f%%): %d triangles a figure", sum[2] / sum[0] * 100, worst2 * 100, sum[2] / #rigs))
end

-- ── the client, on stand-in instances with real signals ───────────────────────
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
local live: any
local tagged: { [any]: boolean } = {}
local onTag, offTag = signal(), signal()
local Fake = {}
local meta: any = {}
local BASE = { Part = true, WedgePart = true, MeshPart = true }
local methods: any = {}
function methods.IsA(self, c) local k = rawget(self, "_c") return c == k or c == "Instance" or (c == "BasePart" and BASE[k] == true) end
function methods.GetAttribute(self, k) return rawget(self, "_a")[k] end
function methods.SetAttribute(self, k, v)
	local a = rawget(self, "_a")
	if a[k] == v then return end
	a[k] = v
	local s = rawget(self, "_s")["@" .. k]
	if s then s.fire() end
end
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

live = Fake.new("Workspace")
local camera = Fake.new("Camera")
camera.CFrame, camera.FieldOfView = CF.new(), 70
live.CurrentCamera = camera
local me: any = { Character = nil }
-- (the engine's calls cost about what they do on a slow laptop, on the test's own clock)
local calls, allowed = 0, true
local function cost(us: number) clock += us / 1e6 calls += 1 end
local waiting: { any } = {}
local function wait1()
	table.insert(waiting, coroutine.running())
	coroutine.yield()
end
local asset: any = {}
function asset:CreateEditableMesh()
	if not allowed then error("not allowed", 0) end
	local em: any = { n = 0, tris = 0 }
	local function id() cost(1.2) em.n += 1 return em.n end
	em.AddVertex, em.AddNormal, em.AddColor, em.AddTriangle, em.SetFaceNormals, em.SetFaceColors = id, id, id, function() em.tris += 1 return id() end, id, id
	function em:Destroy() end
	setmetatable(em, { __index = function(_, k) error(k .. " is not a member of EditableMesh") end })
	return em
end
function asset:CreateDataModelContentAsync(c) wait1() return roblox.Enum.CreateContentResult and roblox.Enum.CreateContentResult.Success or "ok", c end
function asset:CreateMeshPartAsync(c)
	wait1()
	local p = Fake.new("MeshPart")
	p.tris = c.em.tris
	return p
end
local services = {
	CollectionService = { GetTagged = function() local o = {} for p in tagged do table.insert(o, p) end return o end, GetInstanceAddedSignal = function() return onTag end, GetInstanceRemovedSignal = function() return offTag end, AddTag = function() end },
	RunService = { IsClient = function() return true end, RenderStepped = signal(), Heartbeat = signal() },
	AssetService = asset, Players = { LocalPlayer = me },
}
globals({
	Instance = Fake, workspace = live, game = { GetService = function(_, n) return services[n] end },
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
local G2 = Loader.require(shared2.Hunter.Garb)
local C = Loader.require(shared2.Hunter.GarbClient)
Loader.require(shared2.Hunter.GarbFar).use(G2.row, G2.bend)
G2.startClient()

-- the street on each level: everyone within 150 studs of the camera
do
	print("  a street of 16 players and 30 townspeople, 8 to 150 studs from the camera (triangles, draws):")
	local before, beforeN = 0, 0
	for i, r in rigs do
		before += r.full
		beforeN += r.draws
	end
	print(string.format("        before        %9d  %5d", before, beforeN))
	local got = {}
	-- (each level's own numbers, out of client/Graphics: what players get is what's counted)
	local profile = require("@lune/fs").readFile("src/client/Graphics.luau")
	local levels = {}
	for _, name in { "High", "Medium", "Low" } do
		local row = string.match(profile, "\n\t" .. string.lower(name) .. " = (%b{})")
		local most, near = {}, tonumber(string.match(row or "", "figures = (%d+)"))
		for n in string.gmatch(string.match(row or "", "people = (%b{})") or "", "%d+") do
			table.insert(most, tonumber(n))
		end
		assert(near and #most >= 2, "no people or figures for " .. name .. " in client/Graphics")
		table.insert(levels, { name, near, most })
	end
	for _, lv in levels do
		local list = {}
		for i, r in rigs do
			list[i] = { r = r, dist = if i == 1 then 12 else 8 + (i * 61 % 46) / 45 * 142, always = i == 1, mine = i == 1 }
		end
		G2.most = lv[3] -- (as client/Graphics sets them)
		C.sort(list, lv[2])
		local t, d, n = 0, 0, { [0] = 0, 0, 0, 0 }
		for _, f in list do
			t += f.r.tris[f.want]
			d += f.r.meshes[f.want]
			n[f.want] += 1
		end
		got[lv[1]] = { t, d, n }
		print(string.format("        %-12s  %9d  %5d   (%d full, %d mid range, %d far, %d plain)", lv[1], t, d, n[0], n[1], n[2], n[3]))
	end
	-- (the 200 each is a weapon's far shape: that has a budget of its own)
	check(got.Low[1] - #rigs * 200 < 35000, string.format("the people of the whole street are %d triangles on Low (35,000 at most)", got.Low[1] - #rigs * 200))
	check(got.High[1] < before * 0.45 and got.High[2] < beforeN * 0.4, string.format("High: %.0f%% of the triangles, %.0f%% of the draws", got.High[1] / before * 100, got.High[2] / beforeN * 100))
	check(got.Medium[1] < got.High[1] * 0.85 and got.Low[1] < got.Medium[1] * 0.85, string.format("fewer on Medium (%.0f%%) and fewer again on Low (%.0f%%)", got.Medium[1] / before * 100, got.Low[1] / before * 100))
	G2.most = nil
	-- everyone at once in front of you (a boss fight): still no more than there's room for
	local list = {}
	for i, r in rigs do list[i] = { r = r, dist = 10 + i, always = i == 1 } end
	C.sort(list, 60)
	local n = { [0] = 0, 0, 0, 0 }
	for _, f in list do n[f.want] += 1 end
	check(n[0] == 10 and n[1] == 15 and list[1].want == 0, string.format("forty-six people in one spot: %d in full with yours, %d mid range, %d far", n[0], n[1], n[2]))
	-- on the line between two steps
	local f: any = { dist = 61, shown = 0 }
	C.sort({ f }, 60)
	local stay = f.want
	f.dist, f.shown = 61, 1
	C.sort({ f }, 60)
	check(stay == 0 and f.want == 1, "on the line between two steps a figure stays as it is")
end

-- what reading the meshes costs (this machine's clock: a slow laptop takes two or three times it)
do
	-- (the pack's modules once first: Roblox has them compiled already)
	for _, p in rigs[16].rig:GetDescendants() do
		local g = p:IsA("BasePart") and p:GetAttribute("GarbMesh")
		if g then Garb.shape(g) end
	end
	local t0, most, slow = os.clock(), 0, ""
	local n = 0
	for _, p in rigs[16].rig:GetDescendants() do
		local g = p:IsA("BasePart") and p:GetAttribute("GarbMesh")
		if g then
			local gap = math.huge
			for try = 1, 20 do -- (the best of three, or more: the machine is busy with other things too)
				if try > 3 and gap < 0.006 then break end
				local last, most1 = os.clock(), 0
				Garb.shape(g, function()
					most1 = math.max(most1, os.clock() - last)
					last = os.clock()
				end)
				gap = math.min(gap, math.max(most1, os.clock() - last))
			end
			if gap > most then most, slow = gap, g end
			n += 1
		end
	end
	local far0 = os.clock()
	GarbFar.join(GarbFar.read(rigs[15].rig), 2)
	local far1 = os.clock()
	check(most < 0.006, string.format("a full figure's %d meshes are read in %.0f ms, at most %.1f ms without a stop (%s); a far one in %.1f ms", n, (far0 - t0) / 3 * 1000, most * 1000, slow, (far1 - far0) * 1000))
end

-- a server's worth of people arriving while you stand there
local frames, worst, said = 0, 0, 0
local function shown(m: any): (number, number)
	-- (what's drawn of it: pieces, joined meshes)
	local a, b = 0, 0
	for _, p in m:GetChildren() do
		if p.Name == "GarbFar" and p.LocalTransparencyModifier < 1 then b += 1 end
		if p.Name == "GarbNear" and p.LocalTransparencyModifier < 1 then a += 1 end
		for _, k in rawget(p, "_k") do
			if k.Name == "GarbMesh" and k.LocalTransparencyModifier < 1 then a += 1 end
		end
	end
	return a, b
end
local people: { any } = {}
local function frame()
	frames += 1
	local go = waiting
	waiting = {}
	local t0 = clock
	C.step()
	for _, t in go do
		local ok, e = coroutine.resume(t)
		if not ok then said += 1 if said < 4 then print("    " .. tostring(e)) end end
	end
	worst = math.max(worst, clock - t0)
	clock = math.max(clock, t0 + 1 / 60)
end
do
	local mine = copy(rigs[1].rig, V3.new(0, 0, 10))
	me.Character = mine
	show(mine, live)
	table.insert(people, mine)
	for i = 2, 24 do
		local m = copy(rigs[i].rig, V3.new((i * 37 % 40) - 20, 0, 12 + i * 8))
		show(m, live)
		table.insert(people, m)
	end
	local first, firstMine = nil, nil
	for _ = 1, 4000 do
		frame()
		local dressed = true
		for i, m in people do
			local a, b = shown(m)
			if a + b == 0 then dressed = false elseif i == 1 then firstMine = firstMine or frames end
		end
		if dressed and not first then first = frames end
		local s = C.stats().figures
		local idle = #waiting == 0
		for _, f in C.figs do idle = idle and not f.busy and f.want == f.shown end
		if first and idle then break end
	end
	local s = C.stats()
	check(worst < C.HURRY + 0.0015, string.format("twenty-four people arrive at once: the most one frame gave them was %.1f ms (%d frames, %.1f s until all is made)", worst * 1000, frames, frames / 60))
	check(firstMine and firstMine < 60 and first and first < 240, string.format("your own figure shows after %.2f s, everyone after %.1f s", (firstMine or 0) / 60, (first or 0) / 60))
	check(s.figures.full >= 5 and s.figures.mid >= 5 and s.figures.far >= 1 and s.figures.undressed == 0, string.format("%d in full, %d mid range, %d far", s.figures.full, s.figures.mid, s.figures.far) .. (if s.why then " (" .. s.why .. ")" else ""))
	local bad = {}
	for i, m in people do
		local a, b = shown(m)
		if (a > 0) == (b > 0) then table.insert(bad, i .. ": " .. a .. " pieces and " .. b .. " joined") end
	end
	check(#bad == 0, "each is drawn one way: its pieces or its joined meshes, never both, never bare" .. (if #bad > 0 then ": " .. table.concat(bad, "; ") else ""))
	-- (what the client adds is as light and as hollow as what the server hung there: tests/r6_contract)
	local heavy, made = {}, 0
	local function weigh(p: any)
		made += 1
		if p.CanCollide ~= false or p.CanQuery ~= false or p.CanTouch ~= false or p.Massless ~= true or p.Anchored == true then heavy[p.Name] = true end
	end
	for _, m in people do
		for _, p in m:GetChildren() do
			if p.Name == "GarbFar" or p.Name == "GarbNear" then weigh(p) end
			for _, k in rawget(p, "_k") do
				if k.Name == "GarbMesh" then weigh(k) end
			end
		end
	end
	check(made > 100 and next(heavy) == nil, string.format("none of the %d meshes the client made weighs, blocks or answers a ray", made) .. (if next(heavy) then ": " .. tostring(next(heavy)) else ""))

	-- walking up to someone and away again
	local far = people[24]
	local fig = C.figs[far]
	local bare, both = 0, 0
	local function walk(z: number)
		camera.CFrame = CF.new(0, 0, z)
		for _ = 1, 500 do
			frame()
			local a, b = shown(far)
			if a + b == 0 then bare += 1 end
			if a > 0 and b > 0 then both += 1 end
			if fig.shown == fig.want and not fig.busy and _ > 30 then break end
		end
		return fig.shown
	end
	local z = far:FindFirstChild("Torso").Position.Z
	local before = fig.shown
	local close, away = walk(z - 8), walk(z + 1500)
	check(before > 0 and close == 0 and away == 2 and bare == 0 and both == 0, string.format("walking up to someone and off again: %s, %s, %s; bare for %d frames, drawn twice for %d", tostring(before), tostring(close), tostring(away), bare, both))
	local own = C.figs[people[1]]
	check(own.shown == 0, "from any distance your own figure is in full")
	-- a knock-down's fade, put on the square limbs by the server, shows on all of it
	far:FindFirstChild("Torso").Transparency = 0.5
	local faded, n = true, 0
	for _, p in far:GetChildren() do
		if p.Name == "GarbFar" then
			n += 1
			faded = faded and p.Transparency == 0.5
		end
	end
	check(faded and n >= 6 and far:FindFirstChild("Torso").Transparency == 1, "someone knocked down fades whole, and the square body under the clothes stays unseen")
	far:FindFirstChild("Torso").Transparency = 0
	-- new gear on someone far off: the joined mesh is made again
	local old = fig.worn
	for _, p in far:GetChildren() do
		if p:GetAttribute("GarbMesh") and p.Name:find("main") then p.Color = roblox.Color3.new(1, 0, 0) break end
	end
	for _ = 1, 200 do frame() end
	check(fig.worn ~= old and fig.shown == 2, "dyed or dressed anew, someone far off is drawn anew")
	-- leaving
	for i = 2, 24 do
		for _, p in people[i]:GetChildren() do
			if tagged[p] then tagged[p] = nil end
		end
		people[i]:Destroy()
	end
	for _ = 1, 200 do frame() end
	local left = 0
	for _ in C.figs do left += 1 end
	check(left == 1 and said == 0, "people who left are let go (" .. left .. " figure kept)")
end

if fails > 0 then
	print(fails .. " failed")
	process.exit(1)
end
print("A crowd costs what a small party did, and never a stutter.")
