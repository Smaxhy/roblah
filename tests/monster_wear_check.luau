--!nocheck
--[[
	A MONSTER IS NEVER A PILE OF BLOCKS ON A PLAYER'S SCREEN (Hunter/MonsterKit's client half, client/KitDresser):
		lune run tests/monster_wear_check
	Twelve monsters and a boss come into view, a few at a time, on a client that is stepped a frame at a time,
	with its meshes allowed, refused, slow, or failing for one kind; on a computer and on a weak phone. In
	EVERY frame each of them is looked at, part by part:
	  1. none of the server's plain blocks is ever seen
	  2. it is somebody within a moment of coming into view (its shapes at once, meshes or not)
	  3. from then on it is never seen without a body, and never in two at once: the frame its meshes are there is
	     the frame its shapes go
	  4. where no mesh may be built it stays in its shapes, and nothing asks again and again
	  5. no frame lays more than its share, whoever comes
	  6. walked away from it wears few shapes, walked up to all of them again; where meshes may be built, its body
     on fewer joints and then its near one, and never its shapes in between
	  7. what a boss puts on or takes off in its second half goes on and off its shapes too
	  8. one that dies falls as it is; one given another body or other colours wears those
	  9. one that comes in pieces is whole once all of it is there
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local World = require("./fake_world")
local V3, CF = roblox.Vector3, roblox.CFrame
local TYPES = {
	Vector3 = V3, Vector2 = roblox.Vector2, CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum,
	UDim = roblox.UDim, UDim2 = roblox.UDim2, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
}
local fails = 0
local function check(ok: any, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then fails += 1 end
end

local KINDS = { "grey_wolf", "goblin", "skeleton", "slime", "giant_rat", "mud_golem", "goblin", "cave_bat", "kobold", "grey_wolf", "spiderling", "tin_soldier" }
-- (a client: its modules fresh, its world empty)
local function client(o: any): any
	local W = World.new()
	local live = W.workspace
	local camera = W.Instance.new("Camera")
	camera.CFrame = CF.new(0, 4, 0)
	camera.Parent = live
	live.CurrentCamera = camera
	local said = {}
	local services = {
		RunService = { IsClient = function() return true end, IsServer = function() return false end, Heartbeat = World.signal(), RenderStepped = World.signal() },
		Players = { LocalPlayer = { Character = nil }, GetPlayers = function() return {} end },
		Workspace = live,
	}
	local g = table.clone(TYPES)
	g.Instance, g.workspace, g.task, g.os = W.Instance, live, W.task, W.os
	g.warn = function(...) table.insert(said, table.concat({ ... }, " ")) end
	g.print = function() end
	g.game = { GetService = function(_, n) return services[n] or {} end }
	Loader.globals = g
	Loader.clear()
	local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
	local Kit = Loader.require(shared.Hunter.MonsterKit)
	local From = Loader.require(shared.Hunter.KitFromData)
	-- (how many shapes each frame makes)
	local Solids = Loader.require(shared.Hunter.MonsterSolids)
	local lay, laid = Solids.lay, 0
	Solids.lay = function(...)
		local parts = lay(...)
		laid += #parts
		return parts
	end
	local asked = {}
	From.extra = function(entries)
		local id = string.match(entries[1][1], "^[^/]+")
		asked[id] = (asked[id] or 0) + 1
		W.task.wait(o.takes or 0)
		if o.refused then
			From.notAllowed = true
			return nil, { why = "not allowed", refused = true }
		elseif o.fails == id then
			return nil, { why = "stopped: no memory for it" }
		end
		local m = W.Instance.new("Model")
		for _, e in entries do
			local p = W.Instance.new("MeshPart")
			p.Name = e[1]
			p.Parent = m
		end
		return m, {}
	end
	local clientRoot = Loader.preload(Loader.node("src/client", "Client", nil))
	local Dresser = Loader.require(clientRoot.KitDresser)
	local Meshes: any = { ready = function() return o.kit ~= false end, SKINNED = {} }
	function Meshes.dress(unit)
		return if Meshes.bodyLevel == "lite" then 0 else Kit.dress(unit) -- (as Hunter/MeshLibrary does for a monster of its own)
	end
	Dresser.use({
		MeshLibrary = Meshes,
		WorldKit = { ready = function() return false end },
		KitFromData = { source = function() return "data" end, arms = function() return true end, onChange = function() end, solid = true },
		Workspace = live,
	})
	Dresser.useMonsters(Kit)
	if o.weak then
		Dresser.LITE_FROM = 0
	end
	local C: any = { W = W, live = live, camera = camera, Kit = Kit, Dresser = Dresser, said = said, asked = asked, shared = shared, list = {} }
	-- (client/KitDresser.start's watch: every part that comes)
	local pending = {}
	local moved = {}
	live.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then
			table.insert(pending, d)
			Dresser.meet(d)
		end
	end)
	function C.build(id: string, at: Vector3, hold: { any }?): any
		local m = W.Instance.new("Model")
		m.Name = id
		-- (the server's half is the same code: Hunter/Monsters.build)
		local root, hip = Kit.body(m, id, 1, CF.new(at))
		local hum = W.Instance.new("Humanoid")
		hum.HipHeight = hip
		hum.Parent = m
		m:SetAttribute("Gait", "biped")
		if hold then
			-- (some of it comes later: a place that streams)
			for i, p in m:GetChildren() do
				if p:IsA("BasePart") and i > 6 then
					table.insert(hold, p)
					p.Parent = nil
				end
			end
		end
		return m
	end
	function C.add(m: any)
		table.insert(C.list, { m = m, since = nil, gap = 0, here = W.clock() })
		m.Parent = live
	end
	C.most, C.blocks, C.both, C.gone, C.slowest, C.laidMost = 0, {}, {}, {}, 0, 0
	function C.look(m: any): (number, number, number)
		local blocks, shapes, meshes = 0, 0, 0
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 0.99 and p.LocalTransparencyModifier < 0.99 then
				if p:IsA("MeshPart") then
					meshes += 1
				elseif p:GetAttribute("KitRole") == "monster" then
					shapes += 1
				elseif not p:GetAttribute("BossPiece") then
					blocks += 1
				end
			end
		end
		return blocks, shapes, meshes
	end
	local beat = 0
	function C.frame()
		W.frame()
		beat += 1
		local work = pending
		pending = {}
		for _, d in work do
			if d.Parent then Dresser.consider(d) end
		end
		Dresser.flush()
		if beat % 15 == 0 then Dresser.tick(W.clock()) end
		C.laidMost = math.max(C.laidMost, laid)
		laid = 0
		for _, x in C.list do
			if x.m.Parent ~= live then continue end
			local b, s, k = C.look(x.m)
			if b > 0 then C.blocks[x.m.Name] = (C.blocks[x.m.Name] or 0) + 1 end
			if s > 0 and k > 0 then C.both[x.m.Name] = (C.both[x.m.Name] or 0) + 1 end
			if s + k == 0 then
				if x.since then C.gone[x.m.Name] = (C.gone[x.m.Name] or 0) + 1 end
			elseif not x.since then
				x.since = W.clock() - x.here
				C.slowest = math.max(C.slowest, x.since)
			end
		end
	end
	function C.run(seconds: number)
		for _ = 1, math.floor(seconds * 60) do C.frame() end
	end
	return C
end
local function names(t: any): string
	local out = {}
	for k, v in t do table.insert(out, tostring(k) .. " " .. tostring(v)) end
	return table.concat(out, ", ")
end
local function crowd(C: any)
	for i, id in KINDS do
		C.add(C.build(id, V3.new((i % 4) * 9 - 14, 0, -12 - i * 8)))
		if i % 5 == 0 then C.run(0.1) end
	end
end

for _, o in {
	{ name = "meshes refused", refused = true },
	{ name = "meshes refused, before the kit is even there", refused = true, kit = false },
	{ name = "meshes refused, a weak phone", refused = true, weak = true },
	{ name = "meshes a second and a half late", takes = 1.5 },
	{ name = "meshes a second and a half late, a weak phone", takes = 1.5, weak = true },
	{ name = "one kind's meshes can't be made", takes = 0.1, fails = "goblin" },
} do
	local C = client(o)
	crowd(C)
	C.run(if o.takes == 1.5 then 40 else 6)
	print("== " .. o.name)
	check(next(C.blocks) == nil, "none of its plain blocks is ever seen" .. (if next(C.blocks) then ": " .. names(C.blocks) .. " frames" else ""))
	check(C.slowest > 0 and C.slowest < 0.4, string.format("each is somebody %.2f s after it came into view at the latest", C.slowest))
	check(next(C.gone) == nil, "and is never seen without a body again" .. (if next(C.gone) then ": " .. names(C.gone) else ""))
	check(next(C.both) == nil, "nor in two at once" .. (if next(C.both) then ": " .. names(C.both) else ""))
	local most = if o.weak then C.Kit.SHAPES // 2 else C.Kit.SHAPES
	check(C.laidMost <= most, string.format("no frame lays more than %d shapes (%d at most)", most, C.laidMost))
	local inShapes, inMesh, few, woven, pieces = 0, 0, 0, 0, 0
	for _, x in C.list do
		local _, s, k = C.look(x.m)
		inShapes += if s > 0 then 1 else 0
		-- (far off: the same body on fewer joints, Hunter/MonsterKit.weave)
		if k > 0 and x.m:FindFirstChild("FarMesh") then
			woven += 1
			pieces += k
		elseif k > 0 then
			inMesh += 1
		end
		few += if s > 0 and s < 12 then 1 else 0
	end
	if o.refused then
		check(inShapes == #KINDS and inMesh == 0 and few == 0, string.format("all %d stand there in their shapes (%d)", #KINDS, inShapes))
		local again = 0
		for _, n in C.asked do again = math.max(again, n) end
		check(again <= 1 and #C.said <= 1, string.format("a mesh is asked for once, and said once (%d, %d)", again, #C.said))
	elseif o.fails then
		local _, s1 = C.look(C.list[2].m)
		local _, _, k2 = C.look(C.list[1].m)
		check(s1 > 20 and k2 > 0, "that kind stays in its shapes, the others wear their meshes")
	elseif not o.weak then
		check(inMesh >= 9 and inShapes == 0 and inMesh + woven == #KINDS, string.format("the nearest wear their meshes (%d), the others the same on fewer joints (%d), none its shapes (%d)", inMesh, woven, inShapes))
	else
		check(inMesh >= 3 and inMesh <= 5 and woven == #KINDS - inMesh and pieces <= woven * 9, string.format("the nearest few wear their meshes (%d), the others the same on fewer joints (%d, of %d pieces in all)", inMesh, woven, pieces))
	end
	for _, e in C.W.errors do check(false, e) end
end

print("== walked away from, and up to again")
do
	local C = client({ refused = true })
	C.add(C.build("goblin", V3.new(0, 0, -20)))
	C.run(2)
	local m = C.list[1].m
	local _, near = C.look(m)
	C.camera.CFrame = CF.new(0, 4, 300)
	C.run(2)
	local _, far = C.look(m)
	C.camera.CFrame = CF.new(0, 4, 0)
	C.run(2)
	local _, back = C.look(m)
	check(near >= 40 and far >= 9 and far < near and back == near and next(C.blocks) == nil and next(C.gone) == nil, string.format("a goblin of %d shapes is %d from afar, %d again close by, and at no moment nothing or a block", near, far, back))
	-- it dies as its meshes would have come
	check(#C.W.errors == 0, "without an error " .. (C.W.errors[1] or ""))
end

do
	local C = client({ takes = 0.2 })
	C.add(C.build("goblin", V3.new(0, 0, -20)))
	local m = C.list[1].m
	local seen = {}
	local function worn(): string
		return if m:FindFirstChild("FarMesh") then "far" elseif m:FindFirstChild("Mesh") then "near" else "shapes"
	end
	local function go(z: number, seconds: number)
		C.camera.CFrame = CF.new(0, 4, z)
		for _ = 1, seconds * 60 do
			C.frame()
			local w = worn()
			if seen[#seen] ~= w then table.insert(seen, w) end
		end
	end
	go(0, 2)
	go(160, 2)
	go(0, 2)
	go(160, 2)
	check(table.concat(seen, " ") == "shapes near far near far" and next(C.blocks) == nil and next(C.gone) == nil and next(C.both) == nil, "with meshes: " .. table.concat(seen, ", then ") .. "; never nothing, a block, or two at once")
	m:SetAttribute("MonsterTint", "608246>a02020")
	C.run(2)
	check(worn() == "far" and next(C.gone) == nil and next(C.blocks) == nil and #C.W.errors == 0, "in other colors far off: its far meshes in those " .. (C.W.errors[1] or ""))
end

print("== a boss's second half")
do
	local C = client({ refused = true })
	-- (the first boss with something that comes on, and something that comes off)
	local id = nil
	local S = Loader.require(C.shared.Hunter.MonsterSolids)
	for _, one in C.Kit.ids() do
		local set = S.has(one) and S.of(one)
		local on, off_ = false, false
		for _, q in if set then set.list else {} do
			local g = set.groups[q.group + 1]
			on = on or g.phase == 2
			off_ = off_ or g.phase == 10
		end
		if on and off_ then
			id = one
			break
		end
	end
	if id then
		local m = C.build(id, V3.new(0, 0, -30))
		m:SetAttribute("Boss", true)
		C.add(m)
		C.run(1)
		local function show()
			local on, off_ = 0, 0
			for _, x in m:GetChildren() do
				if x:GetAttribute("KitRole") == "monster" and x.Transparency < 1 then on += 1 end
			end
			return on
		end
		local a = show()
		m:SetAttribute("Enraged", true)
		C.run(0.5)
		local b = show()
		m:SetAttribute("Enraged", false)
		C.run(0.5)
		check(a ~= b and show() == a and next(C.blocks) == nil, string.format("%s: %d shapes, %d once it is badly hurt, %d when it has healed; no block of either half", id, a, b, show()))
	else
		check(false, "no boss with a second half has shapes yet")
	end
end

print("== one that dies, changes, or comes in pieces")
do
	local C = client({ takes = 1 })
	C.add(C.build("goblin", V3.new(0, 0, -20)))
	C.run(0.5)
	local m = C.list[1].m
	m:FindFirstChildOfClass("Humanoid").Health = 0
	C.run(2)
	local _, s, k = C.look(m)
	check(s > 0 and k == 0, "it falls in what it wore, whatever comes")
	local C2 = client({ refused = true })
	C2.add(C2.build("goblin", V3.new(0, 0, -20)))
	C2.run(1)
	local g = C2.list[1].m
	local was = nil
	for _, p in g:GetChildren() do
		if p:GetAttribute("KitRole") == "monster" then was = was or p.Color end
	end
	local d = C2.Kit.design("goblin")
	local skin = nil
	for _, c in d.colours do
		if c[2] > c[1] and c[2] > c[3] and (not skin or c[2] > skin[2]) then skin = c end
	end
	g:SetAttribute("MonsterTint", string.format("%02x%02x%02x>a02020", skin[1], skin[2], skin[3]))
	C2.run(1)
	local red, shapes = 0, 0
	for _, p in g:GetChildren() do
		if p:GetAttribute("KitRole") == "monster" then
			shapes += 1
			red += if p.Color.R > p.Color.G * 1.6 then 1 else 0
		end
	end
	check(red > 8 and shapes >= 40 and next(C2.blocks) == nil and next(C2.gone) == nil and next(C2.both) == nil, string.format("one in a boss's colors wears its shapes in those (%d of %d red)", red, shapes))
	local C3 = client({ refused = true })
	local hold = {}
	local w = C3.build("grey_wolf", V3.new(0, 0, -20), hold)
	C3.add(w)
	C3.run(1.5)
	local _, some = C3.look(w)
	for _, p in hold do p.Parent = w end
	C3.run(1)
	local _, all = C3.look(w)
	check(some > 0 and all >= 40 and all > some and next(C3.blocks) == nil, string.format("one that comes in pieces: %d shapes on what is there, %d once all of it is", some, all))
	for _, X in { C, C2, C3 } do
		for _, e in X.W.errors do check(false, e) end
	end
end
if fails > 0 then
	print(fails .. " failed")
	process.exit(1)
end
print("all ok")
