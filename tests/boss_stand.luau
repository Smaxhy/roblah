--[[
	A BOSS AS IT STANDS IN A FIGHT, MEASURED. Not the bare model: the kind's body, grown as
	server/HunterLive/Dungeon grows it (Model:ScaleTo), in its own look (Hunter/BossLooks), in its
	first or second half, in a pose of client/MonsterAnim's; its real meshes and its plain blocks.
		local Stand = require("./boss_stand").new(env)    -- env: Loader, shared, MonsterAnim, roblox
		Stand.list()                 -- { { id, kind, scale, rank, group } }: every boss of the game
		Stand.up(row)                -- the model, standing on y = 0
		Stand.look(model, hurt)      -- what is seen of it: { joint = { points } } as meshes and as blocks
	(tests/monster_models_check, and the numbers of $S/mk9/fit.)
]]
local M = {}

function M.new(env: any)
	local Loader, shared, roblox = env.Loader, env.shared, env.roblox
	local CF, V3 = roblox.CFrame, roblox.Vector3
	local Monsters = Loader.require(shared.Hunter.Monsters)
	local BossLooks = Loader.require(shared.Hunter.BossLooks)
	local MonsterKit = Loader.require(shared.Hunter.MonsterKit)
	local Bosses = Loader.require(shared.Games.BitLeveling.Bosses)
	local BossScenes = Loader.require(shared.Games.BitLeveling.BossScenes)
	local fs = require("@lune/fs")
	local S: any = {}

	-- (Dungeon.luau's and WorldBoss.luau's own numbers, read from them)
	local dungeon = fs.readFile("src/server/HunterLive/Dungeon.luau")
	S.MID = tonumber(string.match(dungeon, "local MID_SCALE = ([%d%.]+)")) :: number
	S.BOSS = tonumber(string.match(dungeon, "local BOSS_SCALE = ([%d%.]+)")) :: number
	S.MONARCH = 2.4 -- (the invasion's four: HunterLive/Invasion/Lords' COMMON.scale)
	local world: { [string]: number } = {}
	for id, k in string.gmatch(fs.readFile("src/server/HunterLive/WorldBoss.luau"), '{%s*id%s*=%s*"(%w+)",%s*kind%s*=%s*"[%w_]+",%s*scale%s*=%s*([%d%.]+)') do
		world[id] = tonumber(k) :: number
	end

	function S.list(): { any }
		local out = {}
		for _, id in BossLooks.ids() do
			local i = BossLooks.info(id)
			local scene = BossScenes.bosses[id]
			local k = if i.group == "mid" then tonumber(Bosses[id].scale) or S.MID
				elseif string.sub(id, 1, 4) == "inv_" then S.MONARCH
				elseif i.group == "world" then world[string.sub(id, 4)] or 1
				else scene and tonumber(scene.scale) or S.BOSS
			table.insert(out, { id = id, kind = i.kind, scale = k, rank = i.rank, group = i.group, own = MonsterKit.forBoss(id) })
		end
		return out
	end

	-- Roblox's Model:ScaleTo, about the root's middle. (A Humanoid's HipHeight is left as it was: what
	-- stands a scaled monster on its feet has to be the game's own code.)
	function S.scale(model: any, k: number)
		local pivot = model.PrimaryPart.CFrame.Position
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				local at = d.CFrame
				d.Size = d.Size * k
				d.CFrame = CF.new(pivot + (at.Position - pivot) * k) * at.Rotation
			elseif d:IsA("JointInstance") then
				d.C0 = CF.new(d.C0.Position * k) * d.C0.Rotation
				d.C1 = CF.new(d.C1.Position * k) * d.C1.Rotation
			elseif d:IsA("Attachment") then
				d.CFrame = CF.new(d.CFrame.Position * k) * d.CFrame.Rotation
			end
		end
	end

	function S.up(row: any): any
		local colossus = row.group == "world" and Monsters.COLOSSI and Monsters.COLOSSI.BODY[string.sub(row.id, 4)] ~= nil
		local model, hum = Monsters.build(row.kind, if colossus then string.sub(row.id, 4) else nil)
		local hip = hum.HipHeight
		S.scale(model, row.scale)
		if row.group == "world" then
			hum.HipHeight = hip * row.scale -- (WorldBoss.luau does)
		end
		if not colossus then
			BossLooks.apply(model, row.id, { rank = row.rank, mid = row.group == "mid" })
		end
		model:SetAttribute("Boss", true)
		return model
	end

	-- where its feet should be: the floor its Humanoid holds it over
	function S.floor(model: any): number
		local root = model.PrimaryPart
		return root.CFrame.Position.Y - root.Size.Y / 2 - model:FindFirstChildOfClass("Humanoid").HipHeight
	end

	-- every part where its joints put it (the animator writes Transform; the engine does this)
	function S.settle(model: any, posed: boolean)
		local d = MonsterKit.design(model:GetAttribute("MonsterDesign"))
		local root = model.PrimaryPart
		local moved = {}
		for _, j in d.joints do
			local p = model:FindFirstChild(j.name)
			local m = p and p:FindFirstChild(j.name .. "Joint")
			if m then
				local was = p.CFrame
				p.CFrame = m.Part0.CFrame * m.C0 * (if posed then m.Transform else CF.identity) * m.C1:Inverse()
				moved[j.name] = { was, p.CFrame }
			end
		end
		for _, p in model:GetChildren() do
			local w = p:IsA("BasePart") and p ~= root and p:FindFirstChildOfClass("Weld")
			if w and w.Part0 then
				p.CFrame = w.Part0.CFrame * w.C0
			end
		end
	end

	-- the corners of a design's meshes, by joint, from where that joint's own part rests (kept)
	local corners: { [string]: any } = {}
	S.MOST = 90 -- (of each mesh)
	function S.corners(id: string): any
		if corners[id] then
			return corners[id]
		end
		local d = MonsterKit.design(id)
		local out = {}
		for _, m in d.meshes do
			local s = MonsterKit.shapeOf(m.mesh)
			local lo, by = m.at - m.size / 2, m.size / 4095
			local rest = d.joints[m.joint].rest:Inverse()
			local P = {}
			local step = math.max(1, s.nv // S.MOST)
			-- (the outermost corners always)
			local want = {}
			for i = 1, s.nv, step do
				want[i] = true
			end
			for _, a in { s.X, s.Y, s.Z } do
				local l, h = 1, 1
				for i = 2, s.nv do
					if a[i] < a[l] then
						l = i
					elseif a[i] > a[h] then
						h = i
					end
				end
				want[l], want[h] = true, true
			end
			for i in want do
				local x = if m.mirror then 4095 - s.X[i] else s.X[i]
				table.insert(P, rest * (lo + V3.new(x * by.X, s.Y[i] * by.Y, s.Z[i] * by.Z)))
			end
			table.insert(out, { joint = d.joints[m.joint].name, k = m.joint, P = P, rank = m.rank, phase = m.phase, clear = m.what == 2, size = m.size })
		end
		corners[id] = out
		return out
	end

	-- how big it stands: studs of the game a stud of its design
	function S.size(model: any): number
		return model.PrimaryPart.Size.Y / MonsterKit.design(model:GetAttribute("MonsterDesign")).root.Y
	end

	-- what is seen: as meshes { joint, points }, as blocks { joint, part }
	function S.look(model: any, hurt: boolean?): (any, any)
		local id = model:GetAttribute("MonsterDesign")
		local rank = model:GetAttribute("MonsterRank") or 9
		local k = S.size(model)
		local meshes, blocks = {}, {}
		for _, m in S.corners(id) do
			if m.rank <= rank and MonsterKit.shows(m.phase, hurt == true) then
				local cf = model:FindFirstChild(m.joint).CFrame
				local P = table.create(#m.P)
				for i, p in m.P do
					P[i] = cf * (p * k)
				end
				table.insert(meshes, { joint = m.joint, P = P })
			end
		end
		for _, p in model:GetChildren() do
			if p:IsA("BasePart") and p ~= model.PrimaryPart and p.Transparency < 0.95 and not p:GetAttribute("BossPiece") then
				local w = p:FindFirstChildOfClass("Weld")
				table.insert(blocks, { joint = if w and w.Part0 then w.Part0.Name else p.Name, part = p })
			end
		end
		return meshes, blocks
	end
	-- how far a point is outside a part (0: in it)
	local function outside(cf: any, size: any, p: any): number
		local l = cf:PointToObjectSpace(p)
		return V3.new(math.max(0, math.abs(l.X) - size.X / 2), math.max(0, math.abs(l.Y) - size.Y / 2), math.max(0, math.abs(l.Z) - size.Z / 2)).Magnitude
	end
	S.outside = outside
	-- (what goes round a body turns about the middle it circles; the root is never seen)
	function S.circles(name: string): boolean
		return string.match(name, "^Orb%d") ~= nil or string.match(name, "^Whirl") ~= nil or string.match(name, "^Tumble") ~= nil
	end
	-- the joint whose two sides are furthest from it, in its plain blocks and its pose of now: studs of the design
	function S.gaps(model: any): (number, string)
		local d = MonsterKit.design(model:GetAttribute("MonsterDesign"))
		local k = S.size(model)
		local _, blocks = S.look(model, false)
		local by: { [string]: any } = {}
		for _, b in blocks do
			by[b.joint] = by[b.joint] or {}
			table.insert(by[b.joint], b.part)
		end
		local worst, name = 0, ""
		for _, j in d.joints do
			local m = model:FindFirstChild(j.name):FindFirstChild(j.name .. "Joint")
			if j.parent ~= 0 and not S.circles(j.name) then
				local a, b = m.Part0.CFrame * m.C0, m.Part1.CFrame * m.C1
				for _, side in { { d.joints[j.parent].name, a.Position }, { j.name, b.Position } } do
					local best = math.huge
					for _, q in by[side[1]] or {} do
						best = math.min(best, outside(q.CFrame, q.Size, side[2]))
					end
					if best < math.huge and best / k > worst then
						worst, name = best / k, j.name .. " on " .. side[1]
					end
				end
				if (a.Position - b.Position).Magnitude / k > worst then
					worst, name = (a.Position - b.Position).Magnitude / k, j.name .. " slides"
				end
			end
		end
		return worst, name
	end
	-- its feet: the lowest corner of its legs (of all of it, if it has none), over the floor, in studs
	function S.feet(model: any, hurt: boolean?): number
		local meshes = S.look(model, hurt)
		local floor = S.floor(model)
		local legs, all = math.huge, math.huge
		for _, m in meshes do
			for _, p in m.P do
				all = math.min(all, p.Y)
				if (string.find(m.joint, "^Leg") or string.find(m.joint, "^Shin") or string.find(m.joint, "^Foot")) then
					legs = math.min(legs, p.Y)
				end
			end
		end
		return (if legs < math.huge then legs else all) - floor
	end
	-- what a boss without a model of its own wears over its kind's (Hunter/BossLooks): what floats clear
	-- of it, and what is all inside it. (What turns on a Spin joint, and a halo, float by design.)
	function S.worn(model: any): any
		local root = model.PrimaryPart
		local meshes, blocks = S.look(model, false)
		local k = S.size(model)
		local lo, hi = V3.new(1e9, 1e9, 1e9), V3.new(-1e9, -1e9, -1e9)
		local P = {}
		for _, m in meshes do
			for _, p in m.P do
				table.insert(P, p)
				lo, hi = lo:Min(p), hi:Max(p)
			end
		end
		local tall = hi.Y - lo.Y
		local ids, up, list = 0, {}, {}
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and p:GetAttribute("BossPiece") then
				ids += 1
				p:SetAttribute("CheckId", ids)
			end
		end
		for _, w in model:GetDescendants() do
			if (w:IsA("WeldConstraint") or w:IsA("Motor6D")) and w.Part0 and w.Part1 and w.Part1:GetAttribute("CheckId") then
				up[w.Part1:GetAttribute("CheckId")] = w.Part0
			end
		end
		for _, p in model:GetDescendants() do
			if not (p:IsA("BasePart") and p:GetAttribute("BossPiece")) or p.Transparency >= 0.95 then
				continue
			end
			local free, at = string.find(p.Name, "Halo") ~= nil or string.find(p.Name, "Flare") ~= nil or string.find(p.Name, "Ray") ~= nil, p
			while at and at:GetAttribute("CheckId") do
				free = free or at.Name == "LookHub"
				at = up[at:GetAttribute("CheckId")]
			end
			if at == root or (at and at.Name == "HumanoidRootPart") then
				free = true
			end
			if not free then
				table.insert(list, { p = p, name = p.Name, cf = p.CFrame, size = p.Size })
			end
		end
		-- (near enough to the body, or to a piece that is)
		local near = 0.02 * tall + 0.1
		local open = {}
		for i, x in list do
			x.gap = math.huge
			for _, b in blocks do
				local c = b.part.CFrame:PointToObjectSpace(x.cf.Position)
				if c.Magnitude < (b.part.Size.Magnitude + x.size.Magnitude) / 2 + near then
					-- (closest of its corners and middle to the block, and of the block's to it)
					for _, q in { V3.zero, V3.new(1, 1, 1), V3.new(-1, 1, 1), V3.new(1, -1, 1), V3.new(1, 1, -1), V3.new(-1, -1, 1), V3.new(1, -1, -1), V3.new(-1, 1, -1), V3.new(-1, -1, -1) } do
						x.gap = math.min(x.gap, outside(b.part.CFrame, b.part.Size, x.cf * (q * x.size / 2)))
						x.gap = math.min(x.gap, outside(x.cf, x.size, b.part.CFrame * (q * b.part.Size / 2)))
					end
				end
			end
			if x.gap > near then
				for _, p in P do
					x.gap = math.min(x.gap, outside(x.cf, x.size, p))
				end
			end
			if x.gap <= near then
				x.on = true
				table.insert(open, x)
			end
			-- (all inside: every corner of it in some block of the body)
			local inside = 0
			for _, q in { V3.zero, V3.new(1, 1, 1), V3.new(-1, 1, 1), V3.new(1, -1, 1), V3.new(1, 1, -1), V3.new(-1, -1, 1), V3.new(1, -1, -1), V3.new(-1, 1, -1), V3.new(-1, -1, -1) } do
				local w = x.cf * (q * x.size * 0.48)
				for _, b in blocks do
					if outside(b.part.CFrame, b.part.Size, w) == 0 then
						inside += 1
						break
					end
				end
			end
			x.sunk = inside >= 9
		end
		while #open > 0 do
			local a = table.remove(open)
			for _, x in list do
				if not x.on and (x.cf.Position - a.cf.Position).Magnitude < (x.size.Magnitude + a.size.Magnitude) / 2 + near then
					x.on = true
					table.insert(open, x)
				end
			end
		end
		local float, sunk = {}, 0
		for _, x in list do
			if not x.on then
				table.insert(float, string.format("%s %.1f", x.name, x.gap))
			end
			sunk += if x.sunk then 1 else 0
		end
		return { n = #list, float = float, sunk = sunk, tall = tall, k = k }
	end
	-- the box it is hit in (its root's: Hunter/FoeBody) against the body drawn. `out`: each side that is
	-- off by more than a quarter of the body, + the body stands out of the box, - the box past all of it.
	-- `holds`: the share of its trunk and head that is in the box.
	local THIN = { "Wing", "Tail", "Tent", "Ant", "Sway", "Lure", "Look", "Pulse" }
	local ROUND = { "Orb", "Whirl", "Tumble", "Halo", "Ring", "Loose", "Drape", "PlBack", "PlSh", "PlFo", "PlTh", "PlSn" } -- (what goes round a body is not the body)
	local LIMB = { "Arm", "Fore", "Hand", "Leg", "Shin", "Foot", "Mand", "Jaw" }
	local function one(list: any, n: string): boolean
		for _, w in list do
			if string.sub(n, 1, #w) == w then
				return true
			end
		end
		return false
	end
	local function box(P: any, trim: number): any
		local out = {}
		for _, a in { "X", "Y", "Z" } do
			local t = table.create(#P)
			for i, p in P do
				t[i] = p[a]
			end
			table.sort(t)
			local n = #t
			out[a] = { t[math.max(1, math.floor(n * trim) + 1)], t[math.min(n, math.ceil(n * (1 - trim)))] }
		end
		return out
	end
	-- (the surface of a design in points of the same area each, by joint, in the design's own space)
	local faces: { [string]: any } = {}
	local function surface(id: string): any
		if faces[id] then
			return faces[id]
		end
		local d = MonsterKit.design(id)
		local all, area = {}, 0
		for _, m in d.meshes do
			if m.phase == 2 or m.rank > 3 then
				continue
			end
			local s = MonsterKit.shapeOf(m.mesh)
			local lo, by = m.at - m.size / 2, m.size / 4095
			local function at(i: number): any
				local x = if m.mirror then 4095 - s.X[i] else s.X[i]
				return lo + V3.new(x * by.X, s.Y[i] * by.Y, s.Z[i] * by.Z)
			end
			for k = 1, s.nt * 3, 3 do
				local a, b, c = at(s.tri[k]), at(s.tri[k + 1]), at(s.tri[k + 2])
				local w = (b - a):Cross(c - a).Magnitude / 2
				area += w
				table.insert(all, { a, b, c, w, d.joints[m.joint].name })
			end
		end
		local each = area / 1400
		local out: any = {}
		local left = 0
		for _, t in all do
			left += t[4]
			local n = math.floor(left / each)
			left -= n * each
			for i = 1, n do
				-- (spread over it: its middle, then toward its corners)
				local q = (t[1] + t[2] + t[3]) / 3
				local c = t[i % 3 + 1]
				local j = t[5]
				out[j] = out[j] or {}
				table.insert(out[j], if i == 1 then q else q:Lerp(c, 0.25 + 0.5 * ((i * 0.618) % 1)))
			end
		end
		faces[id] = out
		return out
	end
	function S.hit(model: any): any
		local root = model.PrimaryPart
		local id = model:GetAttribute("MonsterDesign")
		local d = MonsterKit.design(id)
		local k = S.size(model)
		local core, solid = {}, {}
		for joint, P in surface(id) do
			if not one(THIN, joint) then
				local trunk = not one(LIMB, joint) and not one(ROUND, joint)
				for _, p in P do
					local q = (p - V3.new(0, d.rootY, d.rootZ)) * k
					table.insert(solid, q)
					if trunk then
						table.insert(core, q)
					end
				end
			end
		end
		if #core < 0.12 * #solid then
			core = solid
		end
		local C, B = box(core, 0.06), box(solid, 0.03)
		local h = root.Size / 2
		local out = {}
		for a, names in { X = { "left", "right" }, Y = { "bottom", "top" }, Z = { "front", "back" } } do
			local ex, es = math.max(0.01, C[a][2] - C[a][1]), math.max(0.01, B[a][2] - B[a][1])
			local lo, hi = -h[a], h[a]
			for i, v in { { (lo - C[a][1]) / ex, (B[a][1] - lo) / es }, { (C[a][2] - hi) / ex, (hi - B[a][2]) / es } } do
				if v[1] > 0.25 then
					out[names[i]] = v[1]
				elseif v[2] > 0.25 and names[i] ~= "bottom" then -- (down to the floor under it is fair)
					out[names[i]] = -v[2]
				end
			end
		end
		local inside = 0
		for _, p in core do
			if math.abs(p.X) <= h.X * 1.12 and p.Y <= h.Y * 1.1 and math.abs(p.Z) <= h.Z * 1.12 then
				inside += 1
			end
		end
		return { out = out, holds = inside / math.max(1, #core) }
	end
	S.MonsterKit, S.BossLooks, S.Monsters = MonsterKit, BossLooks, Monsters
	return S
end

return M
