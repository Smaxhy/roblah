--[[
	CHESTS: HOW THEY LOOK AND HOW THEY OPEN (Hunter/ChestLooks, Hunter/ChestPack, client/ChestShow,
	server/HunterLive/ChestStand):
		lune run tests/chest_look_check
	  1. every kind and rank has a model of its own AND the same one in plain shapes, both light enough for a phone
	  2. told apart by outline, not by colour: no two alike, from the front, the side and where a Hunter stands
	  3. the lid turns on its hinge and goes through nothing
	  4. the real server stands them up: the right one, its front to the way in, a light only on the boss's and the
	     rare ones; the prompt, its reach and the mark "Chest" as they always were
	  5. what you see: its meshes laid over it; it opens for you and stays shut for the others; the pop-up waits for
	     it; a second press gives nothing; it stands open and empty after; too far off it's said at once
	  6. gone with the Gate: nothing left behind, not a coin
	  7. weapon boxes and crystals: a model and plain shapes for every rank, no two boxes alike in outline, their
	     lid on its hinge; the server drops them as ever (name, rank, prompt); they land and stand up; the box
	     opens for you where it stood and is gone after; a crystal breaks into splinters that go away
]]
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local roblox = require("@lune/roblox")
local Harness = require("./harness")
local h = Harness.boot({ name = "pc", width = 1280, height = 720, inset = 36, touch = false, keyboard = true, mouse = true, gamepad = false }, { seed = 23, live = true })
local V, CF = roblox.Vector3, roblox.CFrame
local fails = 0
local function check(ok: any, what: string, detail: any?)
	if not ok then
		fails += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end
local wait = Harness.task.wait
local hl = h.Config.hunterLive
hl.civilians, hl.traffic, hl.cityLife, hl.opening, hl.firstDelay, hl.events = 0, false, false, false, 1e9, { enabled = false }
local S: any = nil
local HL = h.require(h.serverRoot.HunterLive)
local install = HL.install
HL.install = function(s: any)
	S = s
	return install(s)
end
do
	local Dungeon = h.require(h.serverRoot.HunterLive.Dungeon)
	Dungeon.TUNING.ENTRY_WAIT, Dungeon.TUNING.APPROACH_WAIT = 0, 0
end

local Looks = h.require(h.sharedRoot.Hunter.ChestLooks)
local Codec = h.require(h.sharedRoot.Hunter.KitCodec)
local Stand = h.require(h.serverRoot.HunterLive.ChestStand)
local CASES, CRYSTALS = Looks.CASE, Looks.CRYSTAL
local CHESTS = { "room1", "room2", "room3", "room4", "room5", "room6", "boss", "enchanted", "hollow", "red" }

-- a design's meshes: { joint, points, tris }, in the design's space
local function shape(id: string): { any }
	local out = {}
	for _, m in Looks.design(id).meshes do
		local mesh = Looks.mesh(m.mesh)
		local pts = {}
		for i = 0, mesh.nv - 1 do
			local x, y, z = Codec.position(mesh, i)
			pts[i] = V.new(x * m.size.X + m.at.X, y * m.size.Y + m.at.Y, z * m.size.Z + m.at.Z)
		end
		table.insert(out, { joint = m.joint, pts = pts, nv = mesh.nv, nt = mesh.nt, tri = Codec.triangles(mesh) })
	end
	return out
end
local shapes: { [string]: any } = {}

-- (offline a part that was never hidden has no such number yet)
local function hide(p: any): number
	local ok, v = pcall(function()
		return p.LocalTransparencyModifier
	end)
	return if ok and v then v else 0
end

local function part1()
	print("1. a model of its own, and the same in plain shapes")
	for _, id in CHESTS do
		if not Looks.has(id) then
			check(false, id .. " has a model")
			continue
		end
		local d = Looks.design(id)
		local list = shape(id)
		shapes[id] = list
		local tris, lo, hi = 0, V.new(1e9, 1e9, 1e9), V.new(-1e9, -1e9, -1e9)
		for _, m in list do
			tris += m.nt
			for i = 0, m.nv - 1 do
				lo, hi = lo:Min(m.pts[i]), hi:Max(m.pts[i])
			end
		end
		local solids = Looks.solids(id, {})
		local slo, shi, block = V.new(1e9, 1e9, 1e9), V.new(-1e9, -1e9, -1e9), 0
		for _, e in solids do
			local half = e.part.Size / 2
			for k = 0, 7 do
				local p = e.cf * V.new(if k % 2 == 0 then half.X else -half.X, if k % 4 < 2 then half.Y else -half.Y, if k < 4 then half.Z else -half.Z)
				slo, shi = slo:Min(p), shi:Max(p)
			end
			block = math.max(block, half.X * half.Y * half.Z * 8)
		end
		local a, b = hi - lo, shi - slo
		local near = (a - b).Magnitude < 1.1 and math.abs(lo.Y) < 0.2 and math.abs(slo.Y) < 0.25
		check(tris >= 400 and tris <= 10000 and #d.meshes <= 26, string.format("%-10s %5d triangles in %2d meshes, on the floor", id, tris, #d.meshes), tris)
		check(#solids >= 20 and #solids <= 105 and near, string.format("%-10s %3d plain shapes, as big as the model", id, #solids), string.format("%s against %s, floor %.2f %.2f", tostring(b), tostring(a), lo.Y, slo.Y))
		check(d.of.lid ~= nil and d.of.base ~= nil and d.of.loot ~= nil and d.marks.mouth ~= nil and d.marks.glint ~= nil, id .. " has a lid, something to see inside, and a mouth the light comes out of")
	end
	for rank = 1, 6 do
		if Looks.kind(false, nil, rank) ~= "room" .. rank then
			check(false, "rank " .. rank .. " has its own chest", Looks.kind(false, nil, rank))
		end
	end
	check(Looks.kind(true, nil, 3) == "boss" and Looks.kind(false, "red", 3) == "red" and Looks.kind(false, "enchanted", 1) == "enchanted" and Looks.kind(true, "hollow", 5) == "hollow" and Looks.kind(false, "what is this", 1) == "hollow", "the server's word for a chest finds its model")
end

-- what stands against the light: a grid of 6 pixels a stud
local PX, W, H = 6, 84, 60
local function outline(list: any, right: any, up: any): { [number]: boolean }
	local g = {}
	for _, m in list do
		if m.joint == -1 then
			continue
		end
		for t = 0, m.nt - 1 do
			local x, y = {}, {}
			for k = 0, 2 do
				local p = m.pts[buffer.readu32(m.tri, t * 12 + k * 4)]
				x[k + 1], y[k + 1] = p:Dot(right) * PX + W / 2, p:Dot(up) * PX + 6
			end
			local x0, x1 = math.max(0, math.floor(math.min(x[1], x[2], x[3]))), math.min(W - 1, math.ceil(math.max(x[1], x[2], x[3])))
			local y0, y1 = math.max(0, math.floor(math.min(y[1], y[2], y[3]))), math.min(H - 1, math.ceil(math.max(y[1], y[2], y[3])))
			local area = (x[2] - x[1]) * (y[3] - y[1]) - (x[3] - x[1]) * (y[2] - y[1])
			if math.abs(area) < 1e-4 then
				continue
			end
			for py = y0, y1 do
				for px = x0, x1 do
					local cx, cy = px + 0.5, py + 0.5
					local a = ((x[2] - x[1]) * (cy - y[1]) - (cx - x[1]) * (y[2] - y[1])) / area
					local b = ((cx - x[1]) * (y[3] - y[1]) - (x[3] - x[1]) * (cy - y[1])) / area
					if a >= -0.02 and b >= -0.02 and a + b <= 1.02 then
						g[py * W + px] = true
					end
				end
			end
		end
	end
	return g
end
local function same(a: any, b: any): number
	local both, any_ = 0, 0
	for k in a do
		any_ += 1
		if b[k] then
			both += 1
		end
	end
	for k in b do
		if not a[k] then
			any_ += 1
		end
	end
	return both / math.max(1, any_)
end
local function part2(CHESTS: { string }, most: number)
	print("told apart by outline")
	local q = math.rad(35)
	local views = {
		{ "front", V.new(1, 0, 0), V.new(0, 1, 0) }, { "side", V.new(0, 0, 1), V.new(0, 1, 0) },
		{ "where you stand", V.new(math.cos(q), 0, -math.sin(q)), V.new(-math.sin(q) * 0.3, 0.95, -math.cos(q) * 0.3).Unit },
	}
	local seen: { [string]: any } = {}
	for _, id in CHESTS do
		local loot = Looks.design(id).of.loot
		for _, m in shapes[id] do
			if m.joint == loot then
				m.joint = -1 -- (nobody sees the gold through the lid)
			end
		end
		seen[id] = {}
		for i, v in views do
			seen[id][i] = outline(shapes[id], v[2], v[3])
		end
	end
	local worst, who = 0, ""
	for i, a in CHESTS do
		for j = i + 1, #CHESTS do
			local b = CHESTS[j]
			local least = 1
			for k in views do
				least = math.min(least, same(seen[a][k], seen[b][k]))
			end
			if least > worst then
				worst, who = least, a .. " and " .. b
			end
			if least > most then
				check(false, a .. " and " .. b .. " have different outlines", string.format("%.0f%% the same", least * 100))
			end
		end
	end
	check(worst <= most, string.format("no two alike: the closest are %s, %.0f%% the same", who, worst * 100))
end

local function part3(CHESTS: { string })
	print("the lid turns on its hinge")
	for _, id in CHESTS do
		local d = Looks.design(id)
		local lid = d.of.lid
		local hinge = d.joints[lid].at
		-- the walls it must not go through
		local walls = {}
		for _, e in Looks.solids(id, {}) do
			if d.joints[e.joint].name == "base" then
				table.insert(walls, { cf = e.cf, half = e.part.Size / 2 })
			end
		end
		local function deep(p: any): number
			local worst = 0
			for _, w in walls do
				local q = w.cf:PointToObjectSpace(p)
				local in_ = math.min(w.half.X - math.abs(q.X), w.half.Y - math.abs(q.Y), w.half.Z - math.abs(q.Z))
				worst = math.max(worst, in_)
			end
			return worst
		end
		local pts = {}
		for _, m in shapes[id] do
			if m.joint == lid then
				for i = 0, m.nv - 1, math.max(1, m.nv // 160) do
					table.insert(pts, { p = m.pts[i], was = deep(m.pts[i]) })
				end
			end
		end
		local through, turned, moved = 0, false, 0
		local most = 0
		for step = 1, 20 do
			local cf = Looks.pose(d, step / 20)[lid]
			moved = math.max(moved, (cf * hinge - hinge).Magnitude)
			local _, angle = cf:ToAxisAngle()
			angle = math.deg(math.abs(angle))
			most = math.max(most, math.min(angle, 360 - angle))
			for _, q in pts do
				through = math.max(through, deep(cf * q.p) - math.max(q.was, 0.12))
			end
		end
		turned = most > 45
		-- (the Hollow Cache's slab has no hinge: it floats up and off)
		local floats = id == "hollow"
		check(floats or turned and moved < 0.35, string.format("%-10s its lid turns %d degrees about its hinge", id, most), string.format("turned %.0f, its hinge moved %.2f", most, moved))
		check(through < 0.12, string.format("%-10s and goes through nothing", id), string.format("%.2f studs into the chest", through))
		local open = Looks.pose(d, 1)
		local locks = 0
		for i, j in d.joints do
			if i ~= lid and j.name ~= "base" and j.name ~= "loot" and open[i] ~= Looks.pose(d, 0)[i] then
				locks += 1
			end
		end
		check(locks > 0, string.format("%-10s something gives before it opens (its lock)", id))
	end
end

local fault: string? = "it never ended"
local function driver()
	part1()
	print("2.")
	part2(CHESTS, 0.82)
	print("3.")
	part3(CHESTS)
	print("7a. weapon boxes and crystals: every rank its own")
	for _, id in { CASES, CRYSTALS, { "vein", "shard1" } } do
		for _, one in id do
			local d = Looks.has(one) and Looks.design(one)
			if not d then
				check(false, one .. " has a model")
				continue
			end
			shapes[one] = shape(one)
			local tris = 0
			for _, m in shapes[one] do
				tris += m.nt
			end
			local plain, lo, hi = Looks.solids(one, {}), V.new(1e9, 1e9, 1e9), V.new(-1e9, -1e9, -1e9)
			for _, e in plain do
				local half = e.part.Size / 2
				for k = 0, 7 do
					local p = e.cf * V.new(if k % 2 == 0 then half.X else -half.X, if k % 4 < 2 then half.Y else -half.Y, if k < 4 then half.Z else -half.Z)
					lo, hi = lo:Min(p), hi:Max(p)
				end
			end
			local near = ((hi - lo) - (d.hi - d.lo)).Magnitude < 1.2
			local case = d.raw.case ~= nil
			check(tris > 30 and tris < (if case then 3000 else 700) and #d.meshes <= 12 and #plain >= 4 and #plain <= (if case then 56 else 32) and near, string.format("%-6s %4d triangles in %2d meshes, %2d plain shapes as big as it", one, tris, #d.meshes, #plain), tostring(hi - lo) .. " against " .. tostring(d.hi - d.lo))
		end
	end
	part2(CASES, 0.88)
	part2(CRYSTALS, 0.8)
	part3(CASES)
	print("4. the server stands them up")
	h.require(h.serverRoot).start()
	local D = S and S.HunterLive and S.HunterLive.dungeons
	check(D ~= nil, "the live city stands up, with its Gates")
	if not D then
		return
	end
	D.forceGoal = "clear"
	local sim, HW = S.sim, S.Engine.HunterWorld
	local who = {}
	for i, spec in { { "Hana", 501 }, { "Jun", 502 } } do
		local call, p = h.addPlayer(spec[1], spec[2])
		wait(0.2)
		call("hello", { openingFinished = true })
		local session = S.sessions[p]
		local life = sim:newLife({ seed = 70 + i, difficulty = "normal" })
		life.first, life.age, life.year, life.form = spec[1], 26, 8, "hunter_b"
		life.flags.awakened, life.flags.licensed, life.flags.class_fighter = true, true, true
		life.pending, life.queue, life.scheduled = nil, {}, {}
		life.stats.vitality = sim:maxHealthOf(life)
		HW.state(life).mode = "normal"
		session.profile.Data.life = life
		who[i] = { call = call, p = p, life = life }
	end
	local hana, jun = who[1], who[2]
	hana.call("crewInvite", { userId = jun.p.UserId })
	jun.call("crewRespond", { userId = hana.p.UserId, accept = true })
	local cfg, life = HW.config(S.Content), hana.life
	local _, mode = HW.modeOf(sim, life)
	local inc = HW.spawn(life, { cfg = cfg, mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = 4 })
	inc.n = (HW.state(life).serial or 0) + 1
	inc.rank, inc.readRank = 4, 4
	HW.queueCard(sim, life, "hw_raid_B", inc, "raider")
	sim:advance(life, sim.newReport())
	for i, c in sim.eventsById.hw_raid_B.choices do
		if c.go then
			hana.call("choose", { index = i })
			break
		end
	end
	wait(0.5)
	local inst = D.of(hana.p)
	check(inst ~= nil, "Hana walks into a B-rank Gate")
	if not inst then
		return
	end
	local rj = jun.call("battleJoin", { host = hana.p.UserId })
	check(rj and rj.ok, "Jun may go in after her", rj and rj.error)
	wait(0.3)
	check(D.of(jun.p) == inst, "and Jun with her", D.of(jun.p))

	local W = h.service("Workspace")
	local folder = W:FindFirstChild("Dungeons")
	local room = inst.rooms[1]
	local l = room.layout
	local cx = l.center
	local made = {}
	for i, q in { { "room4", false, nil }, { "boss", true, nil }, { "enchanted", false, "enchanted" }, { "hollow", false, "hollow" }, { "red", false, "red" } } do
		local at = cx + V.new((i - 3) * 7, 0, -4)
		local c = D.spawnChest(inst, at, l.floorY, q[2], q[3])
		made[i] = c
		local m, body = c.model, c.body
		local prompt = body:FindFirstChildWhichIsA("ProximityPrompt")
		local parts, lights, seen, solid = 0, 0, 0, 0
		for _, x in m:GetDescendants() do
			if x:IsA("BasePart") then
				parts += 1
				seen += if x.Transparency < 0.95 then 1 else 0
				solid += if x.CanCollide then 1 else 0
			elseif x:IsA("Light") then
				lights += 1
			end
		end
		check(m:GetAttribute("Look") == q[1] and m:GetAttribute("Chest") == (q[3] or (if q[2] then "boss" else "room")) and m.Parent == folder, q[1] .. " stands in the Gate under its old mark", tostring(m:GetAttribute("Look")))
		check(prompt and prompt.ActionText == "Open" and prompt.MaxActivationDistance == 10 and math.abs(prompt.HoldDuration - 0.6) < 0.01, q[1] .. " asks to be opened, from as near as ever")
		check(seen > 15 and parts < 110 and solid <= 2 and body.Transparency == 1, q[1] .. string.format(": %d parts, only its unseen body is in the way", parts), solid)
		check(lights == (if q[1] == "room4" then 0 else 1), q[1] .. (if q[1] == "room4" then " has no light" else " has one light"), lights)
		local origin = Looks.origin(m)
		local near = l.near or (l.center + V.new(0, 0, l.size.Y / 2))
		local way = V.new(near.X - at.X, 0, near.Z - at.Z)
		local front = origin:VectorToWorldSpace(V.new(0, 0, 1))
		check(math.abs(origin.Position.Y - l.floorY) < 0.01 and way.Magnitude < 2 or front:Dot(way.Unit) > 0.98, q[1] .. " stands on the floor and looks to the way in", front:Dot(way.Unit))
		if q[1] == "boss" then
			check(m.Name == "BossChest" and m:FindFirstChild("Steps") ~= nil, "the boss's is on its steps")
		end
	end

	print("5. what each of you sees")
	local Show = h.require(h.clientRoot.ChestShow)
	local Notices = h.require(h.clientRoot.Notices)
	local me = hana.p
	Show.me = function()
		return me
	end
	-- (stand-ins for the meshes: offline there is no EditableMesh)
	for _, id in { "boss", "room4", "shard1" } do
		local list = {}
		for _, m in Looks.design(id).meshes do
			local p = roblox.Instance.new("Part")
			p.Name = "Mesh"
			p.Size, p.Color, p.Anchored = m.size, m.colour, true
			table.insert(list, { part = h.wrap(p), joint = m.joint, cf = CF.new(m.at), slot = m.slot, colour = m.colour })
		end
		Looks.give(id, list)
	end
	W.CurrentCamera.CFrame = CF.new(cx + V.new(0, 8, 20))
	Show.look()
	local list = Show.all()
	local room4, boss, hollow = list[made[1].model], list[made[2].model], list[made[4].model]
	check(room4 and boss and hollow, "this client has found them all")
	if not (room4 and boss and hollow) then
		return
	end
	local function hidden(c: any): number
		local n = 0
		for _, e in c.plain do
			n += if hide(e.part) == 1 then 1 else 0
		end
		return n
	end
	check(boss.laid ~= nil and #boss.laid == #boss.d.meshes and hidden(boss) == #boss.plain, "near you it wears its meshes, the plain shapes unseen")
	check(hollow.laid == nil and hidden(hollow) == 0, "where there are no meshes the plain shapes are there to see")
	local gold = 0
	for _, e in boss.laid do
		if e.joint == boss.d.of.loot and hide(e.part) < 1 then
			gold += 1
		end
	end
	check(gold == 0, "nothing inside shows while it is shut", gold)

	-- THE SERVER LIFTS ONE UNDER THE ROOF AND LETS IT DOWN (HunterLive/DungeonLast): what is seen goes with it
	for _, q in { { room4, made[1].model, "its meshes" }, { list[made[3].model], made[3].model, "the plain one" } } do
		local c, m, what = q[1], q[2], q[3]
		local set = {}
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p.Name ~= "Mesh" then
				table.insert(set, { p = p, home = p.CFrame })
			end
		end
		-- (how far any of it is from where the unseen body says it belongs)
		local function off(): number
			local at = m.PrimaryPart.CFrame * CF.new(0, -c.d.body.Y / 2 - c.d.lift, 0)
			local P = Looks.pose(c.d, 0, if next(c.d.spins) then 0 else nil)
			local far = 0
			for _, e in c.laid or c.plain do
				if not c.d.spins[e.joint] and e.joint ~= c.loot then
					far = math.max(far, ((at * P[e.joint] * e.cf).Position - e.part.CFrame.Position).Magnitude)
				end
			end
			return far
		end
		local function lift(y: number)
			for _, x in set do
				-- (as they arrive: the body, and what this client moves itself)
				if x.p == m.PrimaryPart or not c.laid then
					x.p.CFrame = x.home + V.new(0, y, 0)
				end
			end
		end
		lift(24)
		local halo = h.wrap(roblox.Instance.new("Part"))
		halo.Name, halo.Parent = "PrizeHalo", m
		Show.step(1 / 60)
		local worst, box = off(), c.box
		local high = c.at.Position.Y
		for k = 1, 30 do
			lift(24 * (1 - (k / 30) ^ 2))
			Show.step(1 / 60)
			worst = math.max(worst, off())
			if k == 10 then
				halo:Destroy()
			end
		end
		lift(0)
		Show.step(1 / 60)
		for _ = 1, 30 do
			Show.step(1 / 60)
		end
		check(worst < 0.01 and math.abs(high - l.floorY - 24) < 0.01, "hung under the roof and let down, " .. what .. " go with the body every step", string.format("%.3f off, seen %.1f up", worst, high - l.floorY))
		check(off() < 0.001 and math.abs(c.at.Position.Y - l.floorY) < 0.001, "and stand on the floor at the end: " .. what, off())
		check(c.box == box and not c.dirty, "somebody else's halo on it is left alone, and nothing is laid anew: " .. what)
	end

	-- Hana opens the boss's chest
	local function root(p: any): any
		return p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	end
	for _, w in who do
		local r = root(w.p)
		if r then
			r.CFrame = CF.new(made[2].body.Position + V.new(0, 1, 6))
		end
	end
	wait(0.1)
	local before = #h.pushes
	check(D.openChest(made[2], hana.p) == true, "Hana opens it")
	check(D.openChest(made[2], hana.p) == false, "a second press gives nothing")
	local card = nil
	for i = before + 1, #h.pushes do
		local d = h.pushes[i].payload
		local got = type(d) == "table" and d.opened
		if got then
			card = got
		end
	end
	check(card ~= nil and card.chest == made[2].model:GetAttribute("ChestId"), "what was in it says which chest it was", card and card.chest)
	if not card then
		return
	end
	local said, first = 0, 0
	Notices.show = Show.take
	local pop = Notices.pop
	Notices.pop = function(c: any)
		said += 1
		if said == 1 then
			first = boss.k
		end
		return true
	end
	card.list = { { kind = "item", id = "w_iron_mace_3", name = "Iron Mace", rank = 5 } }
	card.seen = nil
	Notices.opened(card)
	check(said == 0 and boss.show ~= nil, "the pop-up waits for the chest")
	check(Show.take(card, function() end) == false, "and it isn't opened twice")
	local lidAt, lightFirst, bits, prize, closest = nil, nil, 0, false, 99
	local lid = boss.d.of.lid
	local held = 0
	local away = W:FindFirstChild("ChestShow")
	for f = 1, 240 do
		Show.step(1 / 60)
		wait(1 / 60)
		local s = boss.show
		if not s then
			held = f / 60
			break
		end
		if s.shone and s.shone > 0.02 and not lightFirst then
			lightFirst = f
		end
		if boss.k > 0 and boss.last[lid] and not lidAt then
			local _, a = boss.last[lid]:ToAxisAngle()
			a = math.abs(a)
			if math.min(a, math.pi * 2 - a) > math.rad(4) then
				lidAt = f
			end
		end
		bits = math.max(bits, #(s.bits or {}))
		if s.prize and s.prize.Parent then
			local at = s.prize:GetPivot().Position
			local r = root(me)
			if s.t > s.breath + Show.RISE then
				prize = true
			end
			if r then
				closest = math.min(closest, (at - r.Position).Magnitude)
			end
		end
	end
	check(lightFirst and lidAt and lightFirst < lidAt, "light comes out of the gap before the lid is up", tostring(lightFirst) .. " " .. tostring(lidAt))
	check(bits >= 6, "coins and stones leap out", bits)
	check(prize and closest < 1.5, "the weapon itself rises and flies to you", closest)
	check(held > 1.2 and held < 2.7, string.format("it took %.1f seconds, and nobody was held for them", held), held)
	wait(0.2)
	check(said == 1 and first >= 1, "then the pop-up says it, once", said)
	check(boss.open and boss.k == 1, "it stands open")
	local shows = 0
	for _, e in boss.laid do
		shows += if e.joint == boss.d.of.loot and hide(e.part) < 1 then 1 else 0
	end
	check(shows == 0, "and empty", shows)
	check(#(W:FindFirstChild("ChestShow") or made[2].model):GetChildren() == 0 or away == nil, "no coin, no light and no weapon is left lying about", away and #away:GetChildren())

	-- Jun's screen: the same chest, shut
	check(string.find(made[2].model:GetAttribute("OpenedBy"), ",501,", 1, true) ~= nil and string.find(made[2].model:GetAttribute("OpenedBy"), ",502,", 1, true) == nil, "the server remembers who has had theirs")
	for m, c in list do
		Show.forget(m)
	end
	me = jun.p
	Show.look()
	for _ = 1, 130 do
		Show.step(1 / 60)
	end
	local his = Show.all()[made[2].model]
	check(his and not his.open and his.k == 0, "on Jun's screen it is still shut")
	-- Hana comes back to it later (streamed out and in again): open
	for m in Show.all() do
		Show.forget(m)
	end
	me = hana.p
	for _ = 1, 130 do
		Show.step(1 / 60)
	end
	local hers = Show.all()[made[2].model]
	check(hers and hers.open and hers.k == 1, "on Hana's it stands open still")
	-- a room chest of plain shapes
	local c4 = Show.all()[made[4].model]
	local done4 = 0
	local r = root(me)
	r.CFrame = CF.new(made[4].body.Position + V.new(0, 1, 5))
	check(Show.take({ chest = made[4].model:GetAttribute("ChestId"), list = {}, money = 900, crystals = 2, rank = 2 }, function()
		done4 += 1
	end), "the plain version opens the same way")
	local loot4 = c4.extra and #c4.extra or 0
	for _ = 1, 200 do
		Show.step(1 / 60)
		wait(1 / 60)
	end
	check(done4 == 1 and c4.open and loot4 > 0 and c4.extra == nil, "gold in it while it opens, none after", loot4)
	-- far away: said at once
	r.CFrame = CF.new(cx + V.new(0, 3, 300))
	check(Show.take({ chest = made[5].model:GetAttribute("ChestId"), list = {}, money = 5, rank = 1 }, function() end) == false and Show.all()[made[5].model].open, "too far off to see: said at once, and it stands open")
	r.CFrame = CF.new(made[1].body.Position + V.new(0, 1, 5))
	-- you walk off in the middle of it
	local done1 = 0
	Show.take({ chest = made[1].model:GetAttribute("ChestId"), list = {}, money = 5, rank = 1 }, function()
		done1 += 1
	end)
	Show.step(1 / 60)
	r.CFrame = CF.new(cx + V.new(0, 3, 300))
	Show.step(1 / 60)
	wait(0.1)
	check(done1 == 1, "walk off in the middle of it and it is said at once", done1)

	do
	print("7b. the server lets them fall, and what you see of it")
	local C = S.HunterLive.crystals
	for _, x in C.folder:GetChildren() do
		x:Destroy()
	end
	local Shards = h.require(h.clientRoot.Shards)
	local at = V.new(0, 0, 0)
	local ch = me.Character
	check(ch ~= nil and root(me) ~= nil, "somebody is there to pick them up")
	if not root(me) then
		return
	end
	at = root(me).CFrame.Position + V.new(0, -3, -12) -- (a crystal is picked up by walking within 7 studs of it)
	W.CurrentCamera.CFrame = CF.new(at + V.new(0, 8, 14))
	local function fallen(name: string): any
		for _, x in C.folder:GetChildren() do
			if x.Name == name then
				return x
			end
		end
		return nil
	end
	for _, id in { "case5", "cry6" } do
		local list = {}
		for _, m in Looks.design(id).meshes do
			local p = roblox.Instance.new("Part")
			p.Name = "Mesh"
			p.Size, p.Color, p.Anchored = m.size, m.colour, true
			table.insert(list, { part = h.wrap(p), joint = m.joint, cf = CF.new(m.at), slot = m.slot, colour = m.colour })
		end
		Looks.give(id, list)
	end
	for rank = 1, 6 do
		C.drop(at, rank, at.Y, nil, nil, true)
		local stone, case = fallen("ManaCrystal"), fallen("WeaponCache")
		local p1, p2 = stone and stone:FindFirstChildOfClass("ProximityPrompt"), case and case:FindFirstChildOfClass("ProximityPrompt")
		local cr = stone and stone:GetAttribute("Rank")
		check(stone and p1 and p1.ActionText == "Collect" and stone:GetAttribute("Look") == "cry" .. cr and stone.Transparency == 1 and #stone:GetChildren() > 7, "rank " .. rank .. ": a crystal of its own rank's shape", stone and stone:GetAttribute("Look"))
		check(case and p2 and p2.ActionText == "Open" and p2.MaxActivationDistance == 8 and case:GetAttribute("Look") == "case" .. rank and case:GetAttribute("Weapon") == true and not case.CanCollide, "and a weapon box of its rank's", case and case:GetAttribute("Look"))
		local lights = 0
		for _, x in case and case:GetDescendants() or {} do
			lights += if x:IsA("Light") then 1 else 0
		end
		check(lights == (if rank >= 5 then 1 else 0), "a light only on the best", lights)
		for _, x in C.folder:GetChildren() do
			x:Destroy()
		end
	end
	Show.look()
	C.drop(at, 5, at.Y, nil, nil, true)
	local case, stone = fallen("WeaponCache"), fallen("ManaCrystal")
	Show.look()
	local c, s = Show.all()[case], Show.all()[stone]
	check(c and s and c.laid ~= nil, "this client has them both")
	if not (c and s) then
		return
	end
	local floor = Looks.origin(case)
	Show.step(1 / 60)
	local high, flat = c.at.Position.Y - floor.Position.Y, c.at:VectorToWorldSpace(V.new(0, 1, 0)).Y
	check(high > 2 and flat < 0.2, "the box comes down flat on its back", string.format("%.1f up, %.2f", high, flat))
	for _ = 1, 90 do
		Show.step(1 / 60)
		wait(1 / 60)
	end
	check((c.at.Position - floor.Position).Magnitude < 0.01 and c.at:VectorToWorldSpace(V.new(0, 1, 0)).Y > 0.999, "and stands up on its end where it lies", tostring(c.at))
	local before = s.at
	Show.step(0.2)
	check(s.at ~= before and math.abs(s.at.Position.Y - floor.Position.Y - 0.32) < 0.2, "the crystal hangs over the floor and turns")
	-- you open it
	Notices.pop = function() end
	local life7 = S.sessions[me].profile.Data.life
	local bag = #(life7.stash or {})
	local cards = {}
	local tell = S.pushTo
	S.pushTo = function(p: any, r: any)
		if r and r.opened then
			table.insert(cards, r.opened)
		end
		return tell(p, r)
	end
	root(me).CFrame = CF.new(at + V.new(5.6, 3, 6))
	C.pickUp(me, case)
	C.pickUp(me, case)
	S.pushTo = tell
	check(#cards == 1 and #(life7.stash or {}) == bag + 1 and cards[1].case ~= nil and cards[1].case.id == "case5", "one weapon in the bag, and a second press gives nothing", #cards)
	local said = 0
	cards[1].seen = nil
	Show.look()
	local took = Show.take(cards[1], function()
		said += 1
	end)
	check(took == true, "the box opens where it stood")
	local mine7 = nil
	for m, x in Show.all() do
		if x.own then
			mine7 = x
		end
	end
	check(mine7 ~= nil and (mine7.at.Position - floor.Position).Magnitude < 0.05, "it is your own now, on your screen only")
	local toward, open7 = 0, 0
	for i = 1, 240 do
		Show.step(1 / 60)
		wait(1 / 60)
		if mine7 and i == 60 then
			local to = root(me).CFrame.Position - mine7.at.Position
			toward = mine7.at:VectorToWorldSpace(V.new(0, 0, 1)):Dot(V.new(to.X, 0, to.Z).Unit)
		end
		open7 = math.max(open7, mine7 and mine7.k or 0)
	end
	check(toward > 0.99, "its front turned to you", toward)
	check(open7 == 1 and said == 1, "it opens to the end, and then it is said", said)
	for _ = 1, 330 do
		Show.step(1 / 60)
		wait(1 / 60)
	end
	local rest = 0
	for _, x in Show.all() do
		rest += if x.own then 1 else 0
	end
	check(rest == 0 and #W:FindFirstChild("ChestShow"):GetChildren() == 0, "the empty box sinks away, and nothing of it is left", rest)
	-- you take the crystal: it breaks
	root(me).CFrame = CF.new(at + V.new(0, 3, 3))
	C.pickUp(me, stone)
	Show.look()
	check(Show.all()[stone] == nil and Shards.count() >= 5, "a crystal that is taken breaks into splinters", Shards.count())
	local most7 = Shards.count()
	for _ = 1, 100 do
		Shards.step(1 / 60)
	end
	check(Shards.count() == 0 and most7 <= Shards.MAX, "and the splinters go", Shards.count())
	-- a Gate's drop you had, that waits for the others
	C.drop(at, 2, at.Y)
	local kept = fallen("ManaCrystal")
	Show.look()
	kept:SetAttribute("TakenBy", "," .. me.UserId .. ",")
	Show.look()
	local seen7 = 0
	for _, x in kept:GetDescendants() do
		if x:IsA("BasePart") and hide(x) < 1 then
			seen7 += 1
		end
	end
	check(seen7 == 0, "one you have had is off your screen while it waits for the others", seen7)
	kept:Destroy()
	Show.look()
	end

	print("6. gone with the Gate")
	Notices.pop = pop
	D.leave(hana.p)
	D.leave(jun.p)
	wait(12)
	local left = 0
	for _, m in folder and folder:GetChildren() or {} do
		if m:GetAttribute("Look") ~= nil then
			left += 1
		end
	end
	check(left == 0, "no chest is left standing", left)
	Show.look()
	local mine = 0
	for _ in Show.all() do
		mine += 1
	end
	check(mine == 0, "and this client keeps nothing of them", mine)
	local box = W:FindFirstChild("ChestShow")
	check(box == nil or #box:GetChildren() == 0, "nor a coin", box and #box:GetChildren())

end

Harness.run(function()
	local ok, err = pcall(driver)
	fault = if ok then nil else tostring(err)
end, h, nil, 3000)
check(fault == nil, "it ran to its end", fault)
print(if fails == 0 then "chest_look_check: all good" else "chest_look_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
