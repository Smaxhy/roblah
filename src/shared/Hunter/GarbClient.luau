--[[
	GARB, ON THE CLIENT: builds the modelled clothes over the parts the server tagged (Hunter/Garb),
	and draws each figure with no more than it needs.

	THREE STEPS. Near: woven by limb from every piece's own mesh (GarbFar.near: about 20 meshes and 11,000
	triangles; it was a hundred and 22,000), only what swings or is seen through by itself. In a menu's picture,
	and where weaving fails, every piece is its own mesh, each with its material. Mid range and far: one mesh
	a limb, joined from simpler shapes in the figure's own colours (Hunter/GarbFar). Which step a
	figure gets is by its distance (Garb.near, set by client/Graphics) and by how many are nearer:
	a crowd of forty has the closest few in full and the rest simple, so a full street costs about
	what a small party used to.
		step     within               at most (besides your own figure)
		full     Garb.near            Garb.most[1]       (High 9, Medium 5, Low 0, besides yours)
		mid      Garb.near x 2.4      Garb.most[2]       (High 15, Medium 10, Low 4)
		far      anything further     Garb.most[3]       (Low 6, else no end)
		plain    the rest of a crowd: a block a limb, the hair, the outline's big shapes
	Anyone shown in a menu's picture is always full; so is your own figure, but where nobody is drawn
	in full (Garb.most[1] is 0: Low) it's at mid range too.

	NEVER A STUTTER. Everything here (reading a packed mesh, filling it, laying a hundred pieces on
	someone who just joined) is done in slices: BUDGET seconds a frame, then it waits for the next
	one. Who's nearest goes first, and a newcomer shows in the far shape within a few frames while
	the full one is made. Two people dressed alike share their meshes.

	ONE THAT FAILS ISN'T GONE. A mesh that couldn't be made (no room for it at that moment) is
	tried again, a few seconds later each time (AGAIN), and the figure is finished then. A limb is
	hidden only while its own mesh, or its far shape, is really there: never an empty arm.

	If this client can't make meshes at all (EditableMesh not allowed), and in the moments before a
	figure's are made, the same clothes stand there in Roblox's own Blocks and Wedges (Hunter/GarbWedges:
	fig.box). A figure is swapped whole: the frame its meshes are all on is the frame those go. With no
	room left for some of them (fig.spent) those stay: all of it or none of it, never a body with the
	few pieces that could be made and nothing where the rest belongs.
]]
local Garb: any = require(script.Parent:WaitForChild("Garb"))
local MeshTry: any = require(script.Parent:WaitForChild("MeshTry"))
local GarbFar: any = require(script.Parent:WaitForChild("GarbFar"))
local GarbWedges: any = require(script.Parent:WaitForChild("GarbWedges"))

local function service(name: string): any
	local ok, s = pcall(function() return game:GetService(name) end)
	return if ok then s else nil
end
local CollectionService = service("CollectionService")
local RunService = service("RunService")
local AssetService = service("AssetService")
local Players = service("Players")

local C = {}
C.ready = false -- (it has built at least one mesh)
C.failed = false -- (this client can't: the plain parts show)
C.why = nil :: string?
C.BUDGET = 0.0025 -- seconds of work a frame
C.HURRY = 0.005 -- the same while you, or someone in a picture on the screen, aren't fully dressed
C.RUSH = 0.009 -- and for a moment after you changed something on the figure on a menu's stage (C.rush)
C.AT_ONCE = 3 -- figures being worked on at once
C.FIRST = 2 -- and, before anybody's finer ones, how many get their first simple clothes at once
C.STILL = 0.05 -- (seconds without a new piece: somebody who just joined arrives piece by piece)
C.MESHES = 6 -- meshes being made at once (most of it is waiting for the engine)
C.GIVE_UP = 4 -- (this many failures before the first success: this client can't)
C.AGAIN = { 2, 4, 8, 15, 30, 60 } -- (seconds before a mesh that failed is tried again)
C.NO_DATA = 30 -- (seconds before a mesh whose data didn't come is asked for again)
C.NO_DATA_YOU = 5 -- (your own figure's, and whoever is in a picture on the screen)
C.CASUAL = 160 -- meshes kept made that only small pictures have shown (UI/LookPics: a list of haircuts)
C.KEEP = 48 -- far figures kept made after nobody wears them
C.FULL_SHARE, C.MID_SHARE, C.MID = 1 / 7, 1 / 4, 2.4
C.SLACK = 1.12 -- (a step out is taken this much later than a step in, so nobody flickers between two)

local GLOW = Enum.Material.Neon

-- ── work in slices ────────────────────────────────────────────────────────────
local frameEnd = math.huge -- (this frame's work is over at this time)
local parked: { thread } = {}
local function breathe()
	while os.clock() > frameEnd do
		table.insert(parked, coroutine.running())
		coroutine.yield()
	end
end
C.breathe = breathe
local function resume()
	local list = parked
	parked = {}
	for _, t in list do
		task.spawn(t)
	end
end

-- ── a mesh ────────────────────────────────────────────────────────────────────
-- a list of positions (Vector3), a normal and a colour id for each corner of each triangle
local function batch(em: any): any
	local ok, E = pcall(function()
		return if em.BatchAdd ~= nil and em.BatchSetFaceAttributes ~= nil and Enum.MeshAttribute.Face ~= nil then Enum.MeshAttribute else nil
	end)
	return if ok then E else nil
end
local STEP = 64 -- (calls between two looks at the clock)

-- s: { nv, nt, pos(i), nrm(i) or nil (then each face has its own), col(i) -> key, Color3; corner(k) -> 1-based vertex }
local function fill(em: any, nv: number, nt: number, pos: { Vector3 }, nrm: { Vector3 }?, colorOf: (number) -> (any, Color3), corner: (number) -> (number, number, number)): number
	local E = batch(em)
	local vids: { number }
	if E then
		vids = em:BatchAdd(E.Vertex, pos)
	else
		vids = table.create(nv)
		for i = 1, nv do
			vids[i] = em:AddVertex(pos[i])
			if i % STEP == 0 then breathe() end
		end
	end
	breathe()
	local nids: { number } = table.create(nv)
	if nrm then
		pcall(function()
			if E then
				nids = em:BatchAdd(E.Normal, nrm)
			else
				for i = 1, nv do
					nids[i] = em:AddNormal(nrm[i])
					if i % STEP == 0 then breathe() end
				end
			end
		end)
		breathe()
	end
	local cids: { number } = table.create(nv)
	pcall(function()
		local seen: { [any]: number } = {}
		for i = 1, nv do
			local key, c = colorOf(i)
			local id = seen[key]
			if not id then
				id = em:AddColor(c, 1)
				seen[key] = id
			end
			cids[i] = id
			if i % STEP == 0 then breathe() end
		end
	end)
	breathe()
	local made = 0
	for t = 1, nt do
		local a, b, c = corner(t)
		if a ~= b and b ~= c and a ~= c then
			local f = em:AddTriangle(vids[a], vids[b], vids[c])
			made += 1
			if nrm then
				if nids[a] and nids[b] and nids[c] then em:SetFaceNormals(f, { nids[a], nids[b], nids[c] }) end
			else
				local n = (pos[b] - pos[a]):Cross(pos[c] - pos[a])
				if n.Magnitude > 1e-9 then
					local id = em:AddNormal(n.Unit)
					em:SetFaceNormals(f, { id, id, id })
				end
			end
			if cids[a] and cids[b] and cids[c] then em:SetFaceColors(f, { cids[a], cids[b], cids[c] }) end
		end
		if t % STEP == 0 then breathe() end
	end
	return made
end
C.fill = fill

local making = 0
local function toPart(em: any): any
	local content = Content.fromObject(em)
	-- (baked into opaque content, so the EditableMesh can be let go: they share a small budget)
	local okO, result, opaque = pcall(function() return AssetService:CreateDataModelContentAsync(content) end)
	local baked = okO and opaque ~= nil and result == Enum.CreateContentResult.Success
	local ok, part = pcall(function()
		return AssetService:CreateMeshPartAsync(if baked then opaque else content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Automatic })
	end)
	if baked or not ok or not part then
		em:Destroy()
	end
	if not ok or not part then
		C.why = tostring(part)
		return nil
	end
	return MeshTry.both(part)
end
local built, lost = 0, 0
local fullAt = -math.huge -- (when there was last no room for one more, after every try)
C.FULL = 4 -- (seconds after that a mesh is asked for once, not five times: sixty pieces took half a minute to say no)
local plainAll: () -> ()
-- (every mesh goes through here: counts what works, and gives up when nothing does)
local function make(fn: (any) -> (), front: boolean?): any
	while making >= C.MESHES do
		task.wait()
	end
	if C.failed then
		return nil
	end
	making += 1
	local short = false
	local ok, part = pcall(function()
		local em, no, msg = MeshTry.make(function()
			return AssetService:CreateEditableMesh()
		end, { worked = built > 0, tries = if os.clock() - fullAt < C.FULL then 1 else 5, front = front == true })
		if not em then
			short = no == "short"
			C.why = if short then "no room for editable meshes just now" else msg
			if short then fullAt = os.clock() end
			return nil
		end
		fullAt = -math.huge
		fn(em)
		return toPart(em)
	end)
	making -= 1
	if ok and part then
		built += 1
		C.ready = true
		return part
	end
	-- (no room at this moment isn't "can't be made here": it doesn't count towards giving up)
	if short then
		return nil
	end
	lost += 1
	if not ok then C.why = tostring(part) end
	if built == 0 and lost >= C.GIVE_UP and not C.failed then
		C.failed = true
		warn("[BitLeveling] garb: meshes can't be made here, plain parts show: " .. tostring(C.why))
		plainAll()
	end
	return nil
end

-- ── full: a mesh for each slot of each piece ──────────────────────────────────
local templates: { [string]: any } = {} -- (a MeshPart; false: it failed; "wait": being made)
local missed: { [string]: any } = {} -- (what failed: how often, and when it's tried again)
local function due(key: string): boolean
	local m = missed[key]
	return m ~= nil and not C.failed and os.clock() >= m.at
end
-- (tint, base: a haircut's second colour and its own: those are in the mesh, one for each pair)
local tinted: { string } = {}
local function keyFor(mesh: string, tint: string?, base: Color3?): string
	return if tint then mesh .. "|" .. tint .. "|" .. (base :: Color3):ToHex() else mesh
end
local function template(mesh: string, tint: string?, base: Color3?, level: number?): any
	local key = keyFor(mesh, tint, base)
	while templates[key] == "wait" do
		task.wait()
	end
	local t = templates[key]
	if t or (t == false and not due(key)) then
		return t or nil
	end
	templates[key] = "wait"
	-- (its data first. One that doesn't come isn't a mesh that can't be made: its plain part shows,
	-- and it's tried again in a while)
	local okData, here = pcall(Garb.fetch, mesh, level)
	if not okData or not here then
		templates[key] = false
		missed[key] = { n = 0, at = os.clock() + (if level == 1 then C.NO_DATA_YOU else C.NO_DATA), data = true }
		return nil
	end
	local ok, part = pcall(make, function(em)
		local s = Garb.shape(mesh, breathe, tint, base)
		breathe()
		local readu32 = buffer.readu32
		fill(em, s.nv, s.nt, s.pos, s.nrm, function(i)
			local c = s.col[i]
			return math.floor(c.R * 255) * 65536 + math.floor(c.G * 255) * 256 + math.floor(c.B * 255), c
		end, function(t)
			local at = (t - 1) * 12
			local a, b, c = readu32(s.tri, at) + 1, readu32(s.tri, at + 4) + 1, readu32(s.tri, at + 8) + 1
			if s.mirror then return a, c, b end
			return a, b, c
		end)
	end, level == 1)
	part = if ok then part else nil
	if part then
		part.Name = "GarbMesh"
		C.dressUp(part)
	end
	templates[key] = part or false
	if tint and part then
		-- (the twenty latest: people with dyed tips come and go)
		table.insert(tinted, key)
		if #tinted > 20 then
			local old = table.remove(tinted, 1) :: string
			if templates[old] and templates[old] ~= "wait" then templates[old]:Destroy() end
			templates[old] = nil
		end
	end
	if part then
		missed[key] = nil
	else
		local m = missed[key] or { n = 0, at = 0 }
		m.n += 1
		m.at = os.clock() + (C.AGAIN[m.n] or C.AGAIN[#C.AGAIN]) -- (never given up on: a sleeve stayed away for good)
		missed[key] = m
	end
	return part
end
local function keyOf(p: Instance): string
	return keyFor(p:GetAttribute("GarbMesh") or "", p:GetAttribute("GarbTint"), (p :: any).Color)
end
-- (what only a list's small pictures have shown is let go, the longest unseen first: someone who
-- looks through every haircut isn't left with all of them in memory. Copies in use stay as they are)
local casual: { [string]: number } = {}
local worn: { [string]: boolean } = {}
local casualN = 0
local function templateFor(p: Instance, small: boolean?, level: number?): any
	local key = keyOf(p)
	if not small then
		worn[key] = true
		if casual[key] then
			casual[key] = nil
			casualN -= 1
		end
	elseif not worn[key] and not p:GetAttribute("GarbTint") then
		if not casual[key] then
			casualN += 1
			if casualN > C.CASUAL then
				local old, at = nil, math.huge
				for k, t in casual do
					if t < at and templates[k] ~= "wait" then old, at = k, t end
				end
				if old then
					if templates[old] then templates[old]:Destroy() end
					templates[old], casual[old] = nil, nil
					casualN -= 1
				end
			end
		end
		casual[key] = os.clock()
	end
	return template(p:GetAttribute("GarbMesh"), p:GetAttribute("GarbTint"), (p :: any).Color, level)
end
C.template = template
--[[ what this figure wears is made before anybody sees it (the creator's first figure, while you are still at
	the title): in the same slices, after everybody who stands there. `model` is used up ]]
function C.warm(model: Instance)
	if C.failed then
		model:Destroy()
		return
	end
	local parts, keys = {}, {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p:GetAttribute("GarbMesh") then
			table.insert(parts, p)
			table.insert(keys, p:GetAttribute("GarbMesh"))
		end
	end
	pcall(Garb.want, keys, 3)
	task.spawn(function()
		for _, p in parts do
			breathe()
			if C.failed then break end
			pcall(templateFor, p, false, 3)
			task.wait()
		end
		model:Destroy()
	end)
end

C.swaying = {}
local function dressUp(m: BasePart)
	m.Anchored = false
	m.CanCollide = false
	m.CanTouch = false
	m.CanQuery = false
	m.Massless = true
	m:SetAttribute("GarbLaid", true)
	m:SetAttribute("Dressed", true)
	m:SetAttribute("KitOnly", true)
	m:SetAttribute("WorldPiece", "garb") -- (client/KitDresser: a mesh laid here, nothing to dress)
end
C.dressUp = dressUp
local function pin(p: BasePart, m: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = p
	w.Part1 = m
	w.Parent = m
end

local function lay(fig: any, p: BasePart, t: any, hidden: boolean): any
	local m = t:Clone()
	local s = p.Size
	-- (a buckle, a gem, a thin trim: no shadow)
	local area = s.X * s.Y * s.Z / math.max(1e-6, math.min(s.X, s.Y, s.Z))
	m.CastShadow = p.Material ~= GLOW and area >= 1.6
	m.Size = s
	m.CFrame = p.CFrame
	m.Color = if p:GetAttribute("GarbTint") then Color3.new(1, 1, 1) else p.Color
	m.Material = p.Material
	m.Reflectance = p.Reflectance
	m.Transparency = math.max(p:GetAttribute("GarbClear") or 0, fig.fade)
	if hidden then m.LocalTransparencyModifier = 1 end
	local sway = p:GetAttribute("GarbSway")
	if sway then
		-- (hung from its top edge on a weld the sway loop turns)
		local w = Instance.new("Weld")
		w.Part0 = p
		w.Part1 = m
		w.Parent = m
		table.insert(C.swaying, { part = p, weld = w, top = s.Y / 2, front = p.Name:find("front", 1, true) ~= nil, k = if sway == "cape" then 1 else 0.45, pitch = 0, vel = 0, seed = math.random() * 6 })
	else
		pin(p, m)
	end
	m.Parent = p
	p:SetAttribute("GarbDressed", true)
	p.Transparency = 1
	return m
end

-- (a filmed scene moves its people by CFrame, so nothing here has a velocity of its own: it says what
-- their clothes feel, going and wind together. { v = Vector3, lift = how far they may rise, 1 as ever })
C.felt = setmetatable({}, { __mode = "k" }) :: { [any]: any }

-- capes and coat tails swing: back as you run, up as you fall, a slow breath of wind standing still
function C.swayStep(dt: number)
	local now = os.clock()
	local list = C.swaying
	for i = #list, 1, -1 do
		local e = list[i]
		local part: BasePart = e.part
		if not part.Parent or not e.weld.Parent then
			table.remove(list, i)
			continue
		end
		local felt = C.felt[part.Parent]
		local v = if felt then felt.v else part.AssemblyLinearVelocity
		local loc = part.CFrame:VectorToObjectSpace(v)
		-- (forward is -Z: running forward lifts the back of a cape; a front panel is pressed to the legs)
		local target = math.clamp(-loc.Z * 0.045 + math.max(0, -v.Y) * 0.02, if e.front then -0.05 else -0.08, if e.front then 0.06 else 1.1) * e.k * (if felt then felt.lift else 1)
		target += (math.sin(now * 1.7 + e.seed) * 0.035 + math.sin(now * 3.1 + e.seed * 2) * 0.012 * (1 + math.abs(loc.Z) * 0.1)) * e.k
		e.vel += ((target - e.pitch) * 60 - e.vel * 9) * dt
		e.pitch += e.vel * dt
		local roll = math.clamp(loc.X * 0.02, -0.25, 0.25) * e.k
		e.weld.C0 = CFrame.new(0, e.top, 0) * CFrame.Angles(-e.pitch, 0, roll) * CFrame.new(0, -e.top, 0)
	end
end

-- ── far: a mesh a limb, shared by people dressed alike ────────────────────────
local joined: { [string]: any } = {} -- (key -> { parts = { { limb, part, mid, glow } }, users, at })
local function joinedFor(look: any, level: number): any
	local key = GarbFar.key(look, level)
	local j = joined[key]
	if not j then
		j = { users = 0, at = os.clock(), parts = nil }
		joined[key] = j
		local parts = {}
		for limb, g in GarbFar.join(look, level, breathe) do
			for lane = 1, 2 do
				local m = g[lane]
				if m and m.nt > 0 then
					local mid = m.mid
					local pos = table.create(#m.pos)
					for i, v in m.pos do pos[i] = v - mid end
					breathe()
					local part = make(function(em)
						fill(em, #pos, m.nt, pos, nil, function(i)
							local c = m.col[i]
							return c, Color3.fromRGB(c // 65536, c // 256 % 256, c % 256)
						end, function(t)
							return m.tri[t * 3 - 2], m.tri[t * 3 - 1], m.tri[t * 3]
						end)
					end)
					if not part then
						j.parts = false
						return nil
					end
					part.Size = m.size
					part.Color = Color3.new(1, 1, 1)
					part.Material = if lane == 2 then GLOW else Enum.Material.SmoothPlastic
					part.CastShadow = lane == 1 and (level == 1 or limb == "Torso" or limb:sub(-3) == "Leg")
					part.Name = "GarbFar"
					dressUp(part)
					table.insert(parts, { limb = limb, part = part, mid = mid })
				end
			end
		end
		j.parts = parts
		-- (the ones nobody wears any more go, oldest first, past KEEP)
		local idle = {}
		for k, x in joined do
			if x.users <= 0 and x ~= j and x.parts ~= nil then table.insert(idle, { k, x.at }) end
		end
		if #idle > C.KEEP then
			table.sort(idle, function(a, b) return a[2] < b[2] end)
			for i = 1, #idle - C.KEEP do
				for _, x in joined[idle[i][1]].parts or {} do x.part:Destroy() end
				joined[idle[i][1]] = nil
			end
		end
	end
	while j.parts == nil do
		task.wait() -- (someone dressed alike is having it made)
	end
	return if j.parts then j else nil
end

-- ── near: woven, a mesh for each limb and way of shining (GarbFar.near) ───────
local woven: { [string]: any } = {} -- (a lane's key -> { part (nil: being made, false: it failed), users, at })
local KIND = { cloth = { Enum.Material.SmoothPlastic, 0 }, metal = { Enum.Material.SmoothPlastic, 0.08 }, glow = { GLOW, 0 } } :: { [string]: any }
C.KEEP_WOVEN = 160 -- (meshes kept that nobody wears just now: an armor taken off and put on again)
local function unweave(near: any)
	for _, j in near.lanes do
		j.users -= 1
		j.at = os.clock()
	end
end
local function laneFor(lane: any, level: number): any
	local j = woven[lane.key]
	if not j then
		j = { users = 0, at = os.clock(), part = nil }
		woven[lane.key] = j
		local ok, part = pcall(make, function(em)
			local m = GarbFar.weave(lane, breathe)
			local mid = m.mid
			for i, v in m.pos do
				m.pos[i] = v - mid
				if i % 256 == 0 then breathe() end
			end
			j.mid, j.size = mid, m.size
			fill(em, #m.pos, m.nt, m.pos, m.nrm, function(i)
				local c = m.col[i]
				return c, Color3.fromRGB(c // 65536, c // 256 % 256, c % 256)
			end, function(t)
				return m.tri[t * 3 - 2], m.tri[t * 3 - 1], m.tri[t * 3]
			end)
		end, level == 1)
		if not ok or not part then
			woven[lane.key] = nil
			j.part = false
			return nil
		end
		local look = KIND[lane.kind]
		part.Size, part.Color = j.size, Color3.new(1, 1, 1)
		part.Material, part.Reflectance = look[1], look[2]
		-- (one shadow a limb: the metal and the glow lie on the cloth)
		part.CastShadow = lane.kind == "cloth" and lane.face == nil
		part.Name = "GarbNear"
		part:SetAttribute("FacePart", lane.face)
		dressUp(part)
		j.part = part
		local idle = {}
		for k, x in woven do
			if x.users <= 0 and x ~= j and x.part then table.insert(idle, { k, x.at }) end
		end
		if #idle > C.KEEP_WOVEN then
			table.sort(idle, function(a, b) return a[2] < b[2] end)
			for i = 1, #idle - C.KEEP_WOVEN do
				woven[idle[i][1]].part:Destroy()
				woven[idle[i][1]] = nil
			end
		end
	end
	while j.part == nil do
		task.wait() -- (someone dressed alike is having it made)
	end
	return j.part and j or nil
end
-- -> what's ready to be put on, or nil and whether it's only late (its data is on the way)
local function weave(fig: any, level: number): (any, boolean?)
	local look = GarbFar.read(fig.model)
	local lanes, inside, body = GarbFar.near(look, if fig.model:GetAttribute("Townsfolk") then GarbFar.NEAR.town else GarbFar.NEAR.hunter)
	if #lanes == 0 then
		return nil
	end
	breathe()
	local keys = {}
	for _, lane in lanes do
		if woven[lane.key] then continue end
		for i, b in lane.bits do
			if lane.fine[i] then table.insert(keys, b.part:GetAttribute("GarbMesh")) end
		end
	end
	pcall(Garb.want, keys, level)
	for _, key in keys do
		local ok, here = pcall(Garb.fetch, key, level)
		if not ok or not here then
			return nil, true
		end
	end
	local near = { lanes = {}, inside = inside, body = body, limbs = {}, faces = {} }
	for _, lane in lanes do
		local j = laneFor(lane, level)
		if not j then
			unweave(near)
			return nil
		end
		j.users += 1
		table.insert(near.lanes, j)
		table.insert(near.limbs, lane.limb)
	end
	return near
end
-- is this one woven near, or in its pieces (a picture in a menu; where a woven mesh couldn't be made)?
local function weaves(fig: any): boolean
	return fig.live == true and not (fig.pieces and os.clock() < fig.pieces)
end

-- ── figures ───────────────────────────────────────────────────────────────────
local figs: { [Instance]: any } = {}
C.figs = figs

local function conn(fig: any, signal: any, fn: (...any) -> ())
	table.insert(fig.conns, signal:Connect(fn))
end
-- everything of the figure that shows, at once
local function eachMesh(fig: any, fn: (BasePart, BasePart?) -> ())
	for p, m in fig.laid do fn(m, p) end
	for _, m in if fig.box then fig.box:GetChildren() else fig.far or {} do fn(m, nil) end
end
local function setFade(fig: any, t: number)
	if fig.fade == t then
		return
	end
	fig.fade = t
	eachMesh(fig, function(m, p)
		m.Transparency = math.max(if p then p:GetAttribute("GarbClear") or 0 else m:GetAttribute("BaseT") or 0, t)
	end)
end
-- the square limbs go unseen under what's drawn on them; a fade put on them later (knocked down, a
-- vanish) is shown by the whole figure instead
-- (each limb by itself: only once its OWN mesh is there, and seen again if that goes)
local function hideLimbs(fig: any)
	local on: { [string]: boolean } = {}
	for _, m in fig.far or {} do
		local w = m.Parent and m.Material ~= GLOW and m:FindFirstChildWhichIsA("Weld")
		-- (woven: only a limb whose own body is in it)
		if w and w.Part0 and (not fig.near or fig.near.body[w.Part0.Name]) then on[w.Part0.Name] = true end
	end
	for p, m in fig.laid do
		if m.Parent and p:GetAttribute("GarbBody") then
			local limb = GarbFar.limbOf(p)
			if limb then on[limb.Name] = true end
		end
	end
	for _, name in GarbFar.LIMBS do
		local limb = if name ~= "Head" then fig.model:FindFirstChild(name) else nil
		if not limb or not limb:IsA("BasePart") then
			continue
		end
		if not on[name] then
			if fig.limbs[limb] then
				fig.limbs[limb] = false
				limb.Transparency = fig.fade
			end
			continue
		end
		local function hide()
			local t = limb.Transparency
			if t < 1 and fig.limbs[limb] then
				setFade(fig, t)
				limb.Transparency = 1
			end
		end
		if fig.limbs[limb] == nil then
			conn(fig, limb:GetPropertyChangedSignal("Transparency"), hide)
		end
		if not fig.limbs[limb] then
			-- (it may have shown through a fade: that fade is the figure's)
			fig.limbs[limb] = true
			hide()
		end
	end
end
C.settle = hideLimbs
-- the plain face and hair: seen near, in the joined mesh further off
local function hideSmall(fig: any, off: boolean)
	if off == (fig.small == true) and not off then
		return
	end
	fig.small = off
	for _, p in fig.model:GetChildren() do
		if p:IsA("BasePart") and GarbFar.small(p) and (off or not p:GetAttribute("KitHidden")) then
			p.LocalTransparencyModifier = if off then 1 else 0
		end
	end
	if off and not fig.watch then
		-- (the haircut's mesh comes from client/KitDresser, maybe later)
		fig.watch = true
		conn(fig, fig.model.ChildAdded, function(p)
			if fig.small and p:IsA("BasePart") and GarbFar.small(p) then
				p.LocalTransparencyModifier = 1
			end
		end)
	end
end

-- (a box stands in for cloth that lies on its limb the way a box does. Not over the head: a haircut's or
-- a hood's box hid the whole face; and not a skirt or a coat's tails: theirs hid both legs)
local function plain(p: BasePart)
	local e = Garb.row(p:GetAttribute("GarbMesh") or "")
	if not e or not Garb.boxy(e) or p:GetAttribute("GarbBody") then
		return
	end
	local limb = GarbFar.limbOf(p)
	if limb then
		local s, l = p.Size, limb.Size
		if (limb.Name == "Head" and s.Y > 0.3) or s.X > l.X * 1.35 or s.Y > l.Y * 1.3 or s.Z > l.Z * 1.5 then
			return
		end
	end
	p.Transparency = 0
end
C.plain = plain
-- (the face has shapes no block stands in for: drawn in thin parts instead)
local function plainFace(model: Instance)
	pcall(function()
		local rig = (require :: any)(script.Parent:WaitForChild("R6Rig"))
		rig.plainFace(model)
		rig.plainHair(model)
	end)
end
-- (everybody's again: what they wear in Roblox's own parts)
plainAll = function()
	for _, fig in figs do
		fig.dirty = true
		fig.tries = 0
	end
end

local function dropFar(fig: any)
	for _, m in fig.far or {} do m:Destroy() end
	if fig.box then fig.box:Destroy() end
	fig.far, fig.box, fig.boxed = nil, nil, nil
	if fig.near then
		for p in fig.near.inside do
			if p.Parent and not fig.laid[p] then p:SetAttribute("GarbDressed", nil) end
		end
		unweave(fig.near)
		fig.near = nil
	end
	if fig.worn then
		fig.worn.users -= 1
		fig.worn.at = os.clock()
		fig.worn = nil
	end
end
local function dropFull(fig: any)
	local n = 0
	for p, m in fig.laid do
		fig.laid[p] = nil
		m:Destroy()
		if p.Parent then p:SetAttribute("GarbDressed", nil) end
		n += 1
		if n % 12 == 0 then breathe() end
	end
end

local function alive(fig: any): boolean
	return figs[fig.model] == fig and fig.model.Parent ~= nil
end

local function showFar(fig: any, level: number): boolean
	local look = GarbFar.read(fig.model)
	breathe()
	local j = joinedFor(look, level)
	if not j or not alive(fig) then
		return false
	end
	j.users += 1
	local new = {}
	for _, x in j.parts do
		local limb = fig.model:FindFirstChild(x.limb)
		if limb then
			local m = x.part:Clone()
			m.CFrame = limb.CFrame * CFrame.new(x.mid)
			m.Transparency = fig.fade
			local w = Instance.new("Weld")
			w.Part0, w.Part1, w.C0 = limb, m, CFrame.new(x.mid)
			w.Parent = m
			table.insert(new, m)
		end
	end
	-- (all in one go: the old shape off, the new one on)
	dropFar(fig)
	for _, m in new do m.Parent = fig.model end
	fig.far, fig.worn, fig.shown = new, j, level
	hideLimbs(fig)
	hideSmall(fig, true)
	for _, m in fig.laid do m.LocalTransparencyModifier = 1 end
	dropFull(fig)
	hideLimbs(fig)
	return true
end

-- dressed without one mesh, in `most` parts (Hunter/GarbWedges); fig.far is one part of each limb then
local function showBox(fig: any, most: number, changed: boolean?): boolean
	if fig.box and fig.boxed == most and not changed and not fig.stale and fig.box.Parent == fig.model then
		return true
	end
	fig.stale = nil
	local ok, box, one = pcall(GarbWedges.build, fig.model, most, breathe)
	if not ok or not box then
		if not ok then C.why = tostring(box) end
		return false
	end
	if not alive(fig) then
		box:Destroy()
		return false
	end
	local fade = fig.fade
	for _, m in if fade > 0 then box:GetChildren() else {} do
		if m:IsA("BasePart") then m.Transparency = math.max(m:GetAttribute("BaseT") or 0, fade) end
	end
	-- (all in one go, as a joined shape)
	dropFar(fig)
	box.Parent = fig.model
	fig.box, fig.boxed, fig.far = box, most, one
	hideLimbs(fig)
	hideSmall(fig, true)
	for _, m in fig.laid do m.LocalTransparencyModifier = 1 end
	dropFull(fig)
	return true
end

--[[ what somebody still lacks once every piece was tried:
	late     data that's on its way: they wait for all of it
	spent    no room for more meshes just now, and it would show (a limb, the hair, the face, a sleeve
	         or a plate, or more than one piece in twelve. A buckle alone keeps nobody in the simple shape)
	again    when the first of it is tried once more ]]
local function skips(p: BasePart, near: any): boolean
	return near ~= nil and (near.inside[p] or p:GetAttribute("GarbLeaving") == true or (p:GetAttribute("GarbClear") or 0) >= 0.99)
end
local function lacks(fig: any, near: any): (boolean, boolean, number?)
	local all, gone, shows, late, again = 0, 0, false, false, nil :: number?
	for p in fig.parts do
		if not p.Parent or skips(p, near) then continue end
		all += 1
		local key = keyOf(p)
		local t = templates[key]
		if not fig.laid[p] and (not t or t == "wait") then
			gone += 1
			local m = missed[key]
			if m and m.data then
				late = true
			elseif p:GetAttribute("GarbBody") or p:GetAttribute("Face") or p.Name == "HairShell" then
				shows = true
			else
				-- (nor a sleeve or a plate: anything as big as a hand's breadth of a limb leaves a hole you see)
				local s = p.Size
				if s.X * s.Y * s.Z / math.max(1e-6, math.min(s.X, s.Y, s.Z)) >= 1 then shows = true end
			end
			if m and m.at < math.huge then
				again = math.min(again or math.huge, m.at)
			end
		end
	end
	return late, shows or gone > all / 12, again
end

local function showFull(fig: any): boolean
	local near: any = nil
	if weaves(fig) then
		local late
		near, late = weave(fig, if fig.always then 1 else 3)
		if not alive(fig) or fig.want ~= 0 then
			if near then unweave(near) end
			return false
		end
		if not near then
			if late and fig.far then
				fig.hold = os.clock() + (if fig.always then C.NO_DATA_YOU else C.NO_DATA)
				return false
			end
			fig.pieces = os.clock() + 60 -- (its pieces one by one; woven again when it's next looked at after that)
		end
	end
	local ok, done = pcall(C.putOn, fig, near)
	if near and fig.near ~= near then unweave(near) end
	if not ok then error(done, 0) end
	return done
end
function C.putOn(fig: any, near: any): boolean
	local covered = fig.far ~= nil
	local list = {}
	for p in fig.parts do
		if p.Parent == nil then
			fig.parts[p] = nil
		elseif not skips(p, near) and (not fig.laid[p] or fig.laid[p].Parent ~= p) then
			table.insert(list, p)
		end
	end
	-- (the body and the big pieces first)
	table.sort(list, function(a, b)
		local ba, bb = a:GetAttribute("GarbBody") == true, b:GetAttribute("GarbBody") == true
		if ba ~= bb then return ba end
		return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z
	end)
	-- (what's missing is asked for in one go: yours, and whoever is in a picture, before the street's)
	local level = if fig.always then 1 else 3
	do
		local keys = {}
		for _, p in list do
			if not templates[keyOf(p)] then table.insert(keys, p:GetAttribute("GarbMesh")) end
		end
		pcall(Garb.want, keys, level)
	end
	-- (two more hands making the meshes that are missing, in the same slices)
	local at = 0
	for _ = 1, 2 do
		task.spawn(function()
			while at < #list and alive(fig) and fig.want == 0 and not C.failed do
				at += 1
				local key = keyOf(list[at])
				if templates[key] == nil then pcall(templateFor, list[at], fig.casual, level) end
				breathe()
			end
		end)
	end
	-- (somebody who stands there whole in their simpler shape keeps it until all that shows of the finer
	-- one is made. What couldn't be is tried again)
	fig.again = nil
	if covered then
		for _, p in list do
			breathe()
			if not alive(fig) or fig.want ~= 0 then
				return false
			end
			templateFor(p, fig.casual, level)
			if C.failed then
				return false
			end
		end
		local late, spent, again = lacks(fig, near)
		if (late or spent) and fig.far then
			-- (what was laid under it goes, so Hunter/WholeBody doesn't take an unseen piece for one that's there)
			if not fig.near then dropFull(fig) end
			fig.spent = not late
			for _, m in fig.far do
				if m.Parent == nil then
					-- (a piece of that shape was taken away: made again)
					if fig.box then fig.boxed = nil else showFar(fig, 1) end
					break
				end
			end
			if fig.box then
				-- (it may stand there for good: as fine as it is where no mesh can be made)
				local kind = if fig.casual then "small" elseif fig.always then (if fig.spent then "you" else "near") elseif (fig.dist or 0) < Garb.near then "near" else "crowd"
				showBox(fig, GarbWedges.most(kind))
			end
			local now = os.clock()
			fig.hold = if late then now + (if fig.always then C.NO_DATA_YOU else C.NO_DATA) else math.clamp(again or math.huge, now + 2, now + 60)
			return false
		end
	end
	fig.spent = nil
	for _, p in list do
		breathe()
		if not alive(fig) or fig.want ~= 0 then
			return false
		end
		local t = templateFor(p, fig.casual, level)
		if t and p.Parent and not fig.laid[p] then
			fig.laid[p] = lay(fig, p, t, covered)
			if p:GetAttribute("GarbBody") and not covered then hideLimbs(fig) end
		elseif C.failed then
			return false -- (never a block of it: its clothes stand there in Roblox's own parts, work() sees to it)
		end
	end
	if not alive(fig) then
		return false
	end
	-- (what couldn't be made is tried again: the figure is looked at once more then. While a body
	-- mesh is missing, its limb is seen)
	fig.again = select(3, lacks(fig, near))
	local new = {}
	for i, j in if near then near.lanes else {} do
		local limb = fig.model:FindFirstChild(near.limbs[i])
		if limb then
			local m = j.part:Clone()
			m.CFrame = limb.CFrame * CFrame.new(j.mid)
			m.Transparency = fig.fade
			local w = Instance.new("Weld")
			w.Part0, w.Part1, w.C0 = limb, m, CFrame.new(j.mid)
			w.Parent = m
			table.insert(new, m)
		end
	end
	-- (all in one go: the old shape off, the new one on)
	dropFar(fig)
	if near then
		for _, m in new do m.Parent = fig.model end
		fig.far, fig.near = new, near
		for p in near.inside do
			local m = fig.laid[p]
			if m then
				fig.laid[p] = nil
				m:Destroy()
			end
			p:SetAttribute("GarbDressed", true)
			p.Transparency = 1
		end
	end
	hideLimbs(fig)
	for _, m in fig.laid do
		if m.LocalTransparencyModifier == 1 then m.LocalTransparencyModifier = 0 end
	end
	hideSmall(fig, false)
	fig.shown = 0
	return true
end

-- a newcomer whose clothes aren't made yet: the far shape first, it takes a moment
local function fresh(fig: any, most: number?): boolean
	local missing = 0
	if weaves(fig) then
		return fig.near == nil
	end
	for p in fig.parts do
		if not templates[keyOf(p)] then missing += (if p.Name == "HairShell" then 8 else 1) end
	end
	return missing > (most or 12)
end

-- somebody with nothing on yet: the simple clothes, at once and for everybody, before anyone's finer ones. (Three
-- at a time were dressed start to end; while those waited for their meshes the fourth stood there in
-- nothing but square limbs, for seconds)
local function first(fig: any)
	fig.busy, fig.firsts = true, true
	pcall(function()
		if not C.failed and fresh(fig, 0) then
			showBox(fig, GarbWedges.most(if fig.casual then "small" elseif fig.always then "near" else "crowd"))
		end
	end)
	fig.busy, fig.firsts, fig.begun = false, nil, true
end

-- one figure's work, start to end (its own thread); again if it changed meanwhile
local function work(fig: any)
	fig.busy = true
	local ok, err = pcall(function()
		repeat
			local changed = fig.dirty
			fig.dirty = false
			local want = fig.want
			if C.failed then
				local kind = if fig.casual then "small" elseif fig.always then "you" elseif want <= 1 then "near" else "crowd"
				if not showBox(fig, GarbWedges.most(kind), changed) and alive(fig) then
					for p in fig.parts do pcall(plain, p) end
					plainFace(fig.model)
					hideLimbs(fig)
				end
				fig.shown = want
				return
			end
			if fig.shown == nil and (if fig.box then fig.stale else not fig.far) and fresh(fig, 0) then
				-- (nothing of it is made yet: what it wears stands there in the meantime, a few parts)
				if fig.always then
					local keys = {}
					for p in fig.parts do
						if not templates[keyOf(p)] then table.insert(keys, p:GetAttribute("GarbMesh")) end
					end
					pcall(Garb.want, keys, 1)
				end
				showBox(fig, GarbWedges.most(if fig.casual then "small" elseif fig.always then "near" else "crowd"))
				if C.failed then
					fig.dirty = true
					continue
				end
			end
			if fig.shown == nil and fig.live and want < 2 and fresh(fig) and showFar(fig, 2) then
				return -- (it's dressed; the rest after everyone else is too)
			end
			if fig.shown == nil and not fig.live and want == 0 and Garb.asks() and fresh(fig) then
				showFar(fig, 1) -- (a picture's, while its pieces are on their way from the server)
			elseif fig.live and want == 0 and fig.far and fig.shown == 2 and Garb.asks() and fresh(fig, 0) then
				showFar(fig, 1) -- (near you: the shape for across the street is torn from here)
			end
			if want == 0 then
				fig.hold = nil
				showFull(fig)
				if fig.hold then
					return
				end
			elseif not showFar(fig, want) and not C.failed then
				fig.want = 0 -- (its far shape can't be made: the pieces)
				fig.stuck = true
				fig.hold = nil
				showFull(fig)
				if fig.hold then
					return
				end
			end
		until not alive(fig) or (not fig.dirty and fig.want == fig.shown) or C.failed
	end)
	fig.busy = false
	if not ok then
		fig.tries = (fig.tries or 0) + 1
		C.why = tostring(err)
	end
end
C.work = work

-- SOMEBODY WAITS FOR THIS ONE: the figure on a menu's stage (client/FigureReady), just put up or changed.
-- Its pieces get most of the frame for a moment, and a list's small pictures stand back until it's done
local rushed: Instance? = nil
local rushBy = 0
function C.rush(model: Instance)
	rushed, rushBy = model, os.clock() + 1.5
end
function C.rushing(): boolean
	if not rushed then
		return false
	end
	local fig = figs[rushed]
	if os.clock() > rushBy or C.failed or fig and not fig.busy and not fig.dirty and fig.shown == fig.want then
		rushed = nil
		return false
	end
	return true
end

local owner: { [Instance]: any } = {}
function C.adopt(p: Instance)
	if not p:IsA("BasePart") or not p.Parent then
		return
	end
	local model = p.Parent :: Instance
	local fig = figs[model]
	if not fig then
		fig = { model = model, parts = {}, laid = {}, limbs = {}, conns = {}, fade = 0, want = 0, shown = nil, dirty = true, born = os.clock(), casual = model:GetAttribute("SmallPicture") ~= nil }
		figs[model] = fig
	end
	if fig.parts[p] then
		return
	end
	fig.parts[p] = true
	owner[p] = fig
	fig.dirty, fig.stale, fig.grew = true, true, os.clock()
	conn(fig, p:GetPropertyChangedSignal("Color"), function()
		local m = fig.laid[p]
		if m and not p:GetAttribute("GarbTint") then m.Color = p.Color end
		if fig.far and not m then fig.dirty = true end
	end)
	-- (a form's suit puts some of it out of sight, client/FormSuit: woven again without it)
	conn(fig, p:GetAttributeChangedSignal("GarbClear"), function()
		if fig.far then fig.dirty = true end
	end)
end
local function forget(p: Instance)
	local fig = owner[p]
	owner[p] = nil
	if fig then
		fig.parts[p] = nil
		fig.laid[p] = nil
		fig.dirty, fig.stale = true, true
	end
end
local function lose(fig: any)
	for _, c in fig.conns do c:Disconnect() end
	for p in fig.parts do owner[p] = nil end
	dropFar(fig)
	figs[fig.model] = nil
end

-- your own figure (and whoever is in a picture on the screen) is always full
local function isMine(model: Instance): boolean
	local me = Players and Players.LocalPlayer
	local ch = me and me.Character
	return ch ~= nil and (model == ch or model:IsDescendantOf(ch))
end

--[[ who is drawn how: the figures nearest `eye` (zoom: how much closer the lens brings them) in
	full while there's room, then mid range, then far. Pure but for reading places: also the tests'. ]]
function C.sort(list: { any }, near: number): ()
	-- (who's in full counts as a little nearer: two people side by side don't trade places)
	table.sort(list, function(a, b)
		return a.dist * (1 - 0.03 * (3 - (a.shown or 3))) < b.dist * (1 - 0.03 * (3 - (b.shown or 3)))
	end)
	local most = Garb.most
	local full = if most then most[1] else math.floor(near * C.FULL_SHARE + 0.5)
	local mid = if most then most[2] else math.floor(near * C.MID_SHARE + 0.5)
	local far = if most and most[3] then most[3] else math.huge
	local mine = if most and most[1] <= 0 then 1 else 0
	for _, f in list do
		if f.always then
			-- (a whole outfit the size of a stamp: UI/LookPics asks for the mid shape, a tenth of the full one)
			f.want = if f.stuck then 0 elseif f.lite then 1 elseif f.mine then mine else 0
			continue
		end
		local now = f.shown or 2
		local k = if now == 0 then C.SLACK else 1
		local k2 = if now <= 1 then C.SLACK else 1
		if f.stuck or (full > 0 and f.dist < near * k) then
			f.want = 0
			full -= 1
		elseif mid > 0 and f.dist < near * C.MID * k2 then
			f.want = 1
			mid -= 1
		elseif far > 0 then
			f.want = 2
			far -= 1
		else
			f.want = 3
		end
	end
end

local list: { any } = {}
function C.look(eye: Vector3?, zoom: number?)
	table.clear(list)
	for model, fig in figs do
		if model.Parent == nil then
			if not fig.busy then
				-- (a moment's grace: a rig is moved through nil as it's set up)
				fig.goneAt = fig.goneAt or os.clock()
				if os.clock() - fig.goneAt > 2 then lose(fig) end
			end
			continue
		end
		fig.goneAt, fig.seen = nil, true
		if fig.again and os.clock() >= fig.again and not fig.busy then
			fig.again = nil
			if fig.shown == 0 then fig.dirty = true end
		end
		-- (a list's small picture: marked after it's built)
		local small = model:GetAttribute("SmallPicture")
		fig.casual, fig.lite = small ~= nil, small == "lite"
		fig.live = model:IsDescendantOf(workspace)
		fig.mine = isMine(model)
		fig.always = not fig.live or fig.mine
		fig.dist = 0
		if eye and not fig.always then
			local at = (model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso")) :: BasePart?
			fig.dist = if at then (at.Position - eye).Magnitude / (zoom or 1) else math.huge
		end
		table.insert(list, fig)
	end
	C.sort(list, Garb.near)
end

-- start the work there's room for, the nearest first (your own before all)
function C.assign()
	local busy, small, firsts = 0, 0, 0
	C.hurry = false
	for _, fig in list do
		if fig.firsts then
			firsts += 1
		elseif fig.busy then
			busy += 1
			if fig.casual then small += 1 end
		end
		if fig.always and fig.shown ~= fig.want and (fig.tries or 0) < 3 and not (fig.hold and not fig.dirty and os.clock() < fig.hold) then C.hurry = true end
	end
	-- (the nearest first; yours is nearest)
	local now = os.clock()
	local bare = firsts > 0
	for _, fig in if C.failed then {} else list do
		if firsts >= C.FIRST then break end
		if not fig.busy and not fig.begun and fig.shown == nil and not fig.far and next(fig.parts) then
			bare = true
			if now - (fig.grew or 0) >= C.STILL then
				firsts += 1
				task.spawn(first, fig)
			end
		end
	end
	C.hurry = C.hurry or bare
	-- (small pictures: two at most at a time, so whoever is on the stage always has a hand free)
	-- (yours, then whoever isn't dressed at all, then the rest)
	-- (nobody else's finer clothes are begun while somebody stands there in none at all)
	for pass = 1, if bare then 1 else 3 do
		for _, fig in list do
			if busy >= C.AT_ONCE then
				return
			end
			if fig.casual and (small >= 2 or rushed) then continue end
			if pass == (if fig.casual then 3 elseif fig.always then 1 elseif fig.shown == nil then 2 else 3) and not fig.busy and (fig.tries or 0) < 3 and (fig.dirty or fig.want ~= fig.shown) and next(fig.parts) and not (fig.hold and not fig.dirty and os.clock() < fig.hold) then
				busy += 1
				if fig.casual then small += 1 end
				task.spawn(work, fig)
			end
		end
	end
end

-- one frame (also called by the tests)
local lookAt = 0
function C.step(now: number?)
	local t = now or os.clock()
	local rush = C.rushing()
	frameEnd = os.clock() + (if rush then C.RUSH elseif C.hurry then C.HURRY else C.BUDGET)
	resume()
	local stage = if rush then figs[rushed :: Instance] else nil
	if t >= lookAt or stage and not stage.seen then
		lookAt = t + 0.2
		local camera = workspace.CurrentCamera
		-- (a long lens brings far people close: 70 degrees is the game's own)
		C.look(camera and camera.CFrame.Position, camera and math.tan(math.rad(35)) / math.tan(math.rad(camera.FieldOfView) / 2))
	end
	C.assign()
end

function C.start()
	GarbFar.use(Garb.row, Garb.bend)
	for _, p in CollectionService:GetTagged(Garb.TAG) do
		C.adopt(p)
	end
	CollectionService:GetInstanceAddedSignal(Garb.TAG):Connect(function(p)
		C.adopt(p)
	end)
	CollectionService:GetInstanceRemovedSignal(Garb.TAG):Connect(function(p)
		task.defer(function()
			if p.Parent == nil then forget(p) end
		end)
	end)
	RunService.RenderStepped:Connect(function(dt)
		C.step()
		C.swayStep(math.min(dt, 1 / 20))
	end)
end

function C.stats(): any
	local n = { full = 0, mid = 0, far = 0, plain = 0, undressed = 0 }
	for _, f in figs do
		local k = if f.shown == 0 then "full" elseif f.shown == 1 then "mid" elseif f.shown == 2 then "far" elseif f.shown == 3 then "plain" else "undressed"
		n[k] += 1
	end
	local boxes = 0
	for _, f in figs do
		if f.box then boxes += 1 end
	end
	return { built = built, failed = lost, why = C.why, figures = n, boxes = boxes }
end

return C
