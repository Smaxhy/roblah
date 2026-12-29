--[[
	NOBODY SITS INSIDE THEIR MOUNT (the owner: "Mounts are inside the body, proportions are wrong and mounts
	feel too small"). Every beast with a real R6 rider on it, in the game's own code (client/RideModels, client/
	BeastGait, client/PlayerAnim), its real meshes measured against the rider's body:
		lune run tests/ride_seat_check [beast,beast,...]
	  1. standing, walking, trotting, at a gallop, in a leap, in a bend: no part of the beast is in the rider's
	     torso or legs deeper than DEEP, and the saddle is right under the rider, not a gap
	  2. it is a mount and not a pony: its back at least as high as a rider's waist, longer than the rider is
	     tall, its trunk no thinner than half a rider
	  3. its feet are on the ground, not in it and not over it, and a foot that stands doesn't slide
	  4. at a run it moves: legs, back, neck and tail each swing, and the rider goes with it
	Exit code 1 on any failure.
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local Stage = require("./stage_env")
local Loader = require("./loader")
local V, CF = roblox.Vector3.new, roblox.CFrame
local DEEP = 0.17 -- studs (an R6 leg is 1 wide)
local env = Stage.new({ device = "laptop", loud = true })
Loader.globals.RaycastParams = Loader.globals.RaycastParams or { new = function()
	return { AddToFilter = function() end }
end }
pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function()
	return env.now
end)
local Looks, R6Rig = env.hunter("Looks"), env.hunter("R6Rig")
local Rides, Kit = env.hunter("Rides"), env.hunter("MonsterKit")
local RideModels, Anim = env.load("RideModels"), env.load("PlayerAnim")
RideModels.use(Rides, Kit)
Anim.saddleOf = RideModels.saddleOf
Anim.useRides(Rides)
local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end

-- where every part of a jointed model is, from its joints (by name: an Instance is no key here)
local function settle(root: any, at: any): { [string]: any }
	local where = { [root.Name] = at }
	local kids = {}
	for _, d in (root.Parent :: any):GetDescendants() do
		if d:IsA("Motor6D") and d.Part0 and d.Part1 then
			local k = d.Part0.Name
			kids[k] = kids[k] or {}
			table.insert(kids[k], d)
		end
	end
	local line = { root.Name }
	while #line > 0 do
		local p = table.remove(line) :: string
		for _, m in kids[p] or {} do
			local n = m.Part1.Name
			if not where[n] then
				local T = CF.new()
				pcall(function()
					T = m.Transform
				end)
				where[n] = where[p] * m.C0 * T * m.C1:Inverse()
				table.insert(line, n)
			end
		end
	end
	return where
end

-- a beast's meshes as points, by joint, about the joint's own part: every corner and every face's middle
local function pointsOf(id: string): { any }
	local d = Kit.design(id)
	local out = {}
	for _, g in Kit.groups(id) do
		local m = Kit.mesh(d, g)
		local name = d.joints[g.joint].name
		local rest = d.joints[g.joint].rest
		local to = rest:ToObjectSpace(CF.new(g.at))
		local list = {}
		local v = table.create(m.nv)
		for k = 0, m.nv - 1 do
			local p = to * V((buffer.readu16(m.buf, m.offX + k * 2) / 65535 - 0.5) * g.size.X, (buffer.readu16(m.buf, m.offY + k * 2) / 65535 - 0.5) * g.size.Y, (buffer.readu16(m.buf, m.offZ + k * 2) / 65535 - 0.5) * g.size.Z)
			v[k + 1] = p
			table.insert(list, p)
		end
		for k = 0, m.nt - 1 do
			local a, b, c = v[buffer.readu32(m.tri, k * 12) + 1], v[buffer.readu32(m.tri, k * 12 + 4) + 1], v[buffer.readu32(m.tri, k * 12 + 8) + 1]
			table.insert(list, (a + b + c) / 3)
			for _, q in { (a + b) / 2, (b + c) / 2, (c + a) / 2 } do
				table.insert(list, q)
			end
		end
		table.insert(out, { joint = name, list = list })
	end
	return out
end

-- how deep the deepest of these points is in a box
local function depth(cf: any, size: any, at: any, list: { any }): number
	local to = cf:Inverse() * at
	local hx, hy, hz = size.X / 2, size.Y / 2, size.Z / 2
	local deep = 0
	-- (its middle first: most of a beast is nowhere near)
	for _, p in list do
		local q = to * p
		local a = hx - math.abs(q.X)
		if a > deep then
			local b = hy - math.abs(q.Y)
			if b > deep then
				local c = hz - math.abs(q.Z)
				if c > deep then
					deep = math.min(a, b, c)
				end
			end
		end
	end
	return deep
end

local want = process.args[1]
if want == "--" then
	want = process.args[2]
end
local ids = {}
for from, id in Rides.BEASTS do
	if not want or string.find("," .. want .. ",", "," .. from .. ",", 1, true) then
		table.insert(ids, { from = from, id = id })
	end
end
table.sort(ids, function(a, b)
	return a.id < b.id
end)
local DT = 1 / 60
for n, x in ids do
	local look = Looks.forPerson("seat:" .. n, nil, { class = "fighter", civilian = false })
	local model = R6Rig.build(look, { name = "Rider", npc = true, class = "fighter", rank = 3 })
	model.Parent = env.workspace
	local root = model:FindFirstChild("HumanoidRootPart")
	R6Rig.pose(model, CF.new(0, 3, 0))
	local seat = Rides.SEAT[x.id]
	local r = RideModels.on(model, x.id, true)
	if not r then
		check(false, x.id .. " builds")
		continue
	end
	root.CFrame = CF.new(0, 3 + seat.lift, 0) -- (its Humanoid stands that much higher)
	local own = r.model.PrimaryPart
	local rel = own:FindFirstChild("RideWeld").C0
	local t = Anim.attach(model)
	t.sim = { fwd = 0, side = 0, vy = 0, yaw = 0, grounded = true }
	local pts = pointsOf(x.id)
	local body = {}
	for _, name in { "Torso", "Right Leg", "Left Leg" } do
		table.insert(body, { name = name, part = model:FindFirstChild(name) })
	end
	local worst, where, gap = 0, "", 0
	local d = Kit.design(x.id)
	local feet = {}
	for _, g in pts do
		if string.sub(g.joint, 1, 3) == "Paw" then
			feet[g.joint] = feet[g.joint] or { list = {}, slip = 0, n = 0, low = 9, high = -9 }
			table.move(g.list, 1, #g.list, #feet[g.joint].list + 1, feet[g.joint].list)
		end
	end
	local swing: { [string]: { number } } = {}
	local rise = { 9, -9 }
	local function run(name: string, speed: number, seconds: number, vy: number?, turn: number?, measure: boolean?)
		local frames = math.floor(seconds / DT)
		local was = {}
		for f = 1, frames do
			env.step(DT)
			t.sim.fwd = speed
			if turn then
				root.CFrame *= CF.Angles(0, turn * DT, 0)
			end
			root.AssemblyLinearVelocity = root.CFrame.LookVector * speed + V(0, vy or 0, 0)
			RideModels.step(r, DT)
			Anim.step(DT)
			if f < frames * 0.45 or not measure then
				continue
			end
			local man = settle(root, root.CFrame)
			local beast = settle(own, root.CFrame * rel)
			local torso = man.Torso
			rise[1], rise[2] = math.min(rise[1], torso.Position.Y - root.CFrame.Position.Y), math.max(rise[2], torso.Position.Y - root.CFrame.Position.Y)
			for _, j in { "LegR1", "LegL2", "Rear", "Neck", "Tail" } do
				local m = r.joints[j]
				if m and speed > 30 and not vy then
					local a = m.Transform.LookVector.Y
					swing[j] = swing[j] or { a, a }
					swing[j][1], swing[j][2] = math.min(swing[j][1], a), math.max(swing[j][2], a)
				end
			end
			if f % 5 == 0 then
				for _, g in pts do
					local at = beast[g.joint]
					for _, b in body do
						local deep = depth(man[b.name], b.part.Size, at, g.list)
						if deep > worst then
							if process.env.TELL then
								local to = man[b.name]:Inverse() * at
								local top
								for _, q in g.list do
									local w = to * q
									local h = math.min(b.part.Size.X / 2 - math.abs(w.X), b.part.Size.Y / 2 - math.abs(w.Y), b.part.Size.Z / 2 - math.abs(w.Z))
									if math.abs(h - deep) < 1e-4 then
										top = w
									end
								end
								print("   ", name, b.name, g.joint, string.format("%.2f", deep), top)
							end
							worst, where = deep, string.format("%s in the %s, %s", g.joint, b.name, name)
						end
					end
				end
				-- right under the torso there is a saddle
				local best = 9
				local under = torso * V(0, -1, 0)
				for _, g in pts do
					if g.joint == "Body" then
						local at = beast.Body
						for _, p in g.list do
							local q = at * p
							if math.abs(q.X - under.X) < 0.45 and math.abs(q.Z - under.Z) < 0.5 then
								best = math.min(best, math.abs(under.Y - q.Y))
							end
						end
					end
				end
				gap = math.max(gap, best)
			end
			-- the feet: how low, and while one stands, whether it goes back as fast as the ground does
			if not vy and not turn then
				for j, one in feet do
					local at = beast[j]
					local low = 9
					for k = 1, #one.list, 3 do
						low = math.min(low, (at * one.list[k]).Y)
					end
					one.low = math.min(one.low, low)
					local z = root.CFrame:PointToObjectSpace(at.Position).Z
					local up = at.UpVector.Y
					if was[j] and low < 0.12 and was[j].low < 0.12 and up > 0.97 and speed > 5 then
						one.slip += math.abs((z - was[j].z) / DT - speed) / speed
						one.n += 1
					end
					was[j] = { z = z, low = low }
				end
			end
		end
	end
	run("standing", 0, 1.5, nil, nil, true)
	run("walking", 8, 1.6, nil, nil, true)
	run("trotting", 15, 1.6, nil, nil, true)
	run("at a gallop", 40, 1.6, nil, nil, true)
	run("in a bend", 34, 1.4, nil, 1.8, true)
	run("rising", 34, 0.5, 40, nil, true)
	run("falling", 34, 0.5, -40, nil, true)
	run("landing", 0, 0.4, nil, nil, true)
	check(worst <= DEEP, string.format("%s: nothing of it in its rider (%.2f studs at most%s)", x.id, worst, if where ~= "" then ": " .. where else ""), "over " .. DEEP)
	check(gap < 0.35, string.format("%s: the rider sits in the saddle (%.2f over it at most)", x.id, gap))
	local lo, hi = V(9, 9, 9), V(-9, -9, -9)
	local wide = 0
	for _, g in pts do
		local j = d.joints
		for _, q in j do
			if q.name == g.joint then
				for _, p in g.list do
					local w = q.rest * p
					lo, hi = lo:Min(w), hi:Max(w)
					if g.joint == "Body" and math.abs(w.Z - seat.z) < 1.5 and w.Y < seat.lift then
						wide = math.max(wide, math.abs(w.X) * 2)
					end
				end
			end
		end
	end
	local back = seat.lift + 2
	check(back >= 3 and hi.Z - lo.Z >= 7 and wide >= 1.6, string.format("%s: a mount to look up at (seat %.1f high, %.1f long, %.1f wide)", x.id, back, hi.Z - lo.Z, wide))
	local bad = {}
	local slip, m = 0, 0
	for j, one in feet do
		if one.low < -0.25 or one.low > 0.12 then
			table.insert(bad, string.format("%s %.2f", j, one.low))
		end
		slip += one.slip
		m += one.n
	end
	check(#bad == 0 and next(feet) ~= nil, x.id .. ": its feet are on the ground", table.concat(bad, ", "))
	check(m > 20 and slip / m < 0.3, string.format("%s: a foot that stands stays where it is (%.0f%% off, %d looks)", x.id, slip / math.max(1, m) * 100, m))
	local least = { LegR1 = 0.8, LegL2 = 0.8, Rear = 0.25, Neck = 0.12, Tail = 0.12 }
	local dull = {}
	for j, by in least do
		if r.joints[j] and (not swing[j] or swing[j][2] - swing[j][1] < by) then
			table.insert(dull, string.format("%s %.2f", j, if swing[j] then swing[j][2] - swing[j][1] else 0))
		end
	end
	check(#dull == 0, x.id .. ": at a gallop its legs, back, neck and tail all swing", table.concat(dull, ", "))
	check(rise[2] - rise[1] > 0.2, string.format("%s: its rider goes up and down with it (%.2f studs)", x.id, rise[2] - rise[1]))
	pcall(Anim.release, model)
	RideModels.off(r)
	model:Destroy()
end
print(if fails == 0 then "every rider sits on their beast" else fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
