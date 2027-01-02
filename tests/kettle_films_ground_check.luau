--[[
	KETTLEHORN'S FILMS AGAINST ITS GROUND (client/KettlehornFilm, client/Cinematics, on the whole island as the server
	builds it, in the state it is in when each film plays). Every twentieth of a second of each:
	  1. the lens is never inside rock, never under the ground that is drawn (Hunter/LandSkin), never under the sea
	  2. everybody in the picture stands: no sole in the air, none in the ground, no body through a wall or a stone
	  3. whoever walks steps: the foot that is down stays where it is, and nobody glides in a standing pose
	  4. when it is over, or skipped, the camera's way back to you doesn't lead through the mountain
	  5. the real you was never moved (the great film's own stage stands 3,000 studs over all of it: client/Films/Kit)
	  6. where the server sets people down: open air over dry ground, for every one of sixteen
		lune run tests/kettle_films_ground_check [film] [--list]      --list: everything found, not just the worst
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Stage = require("./stage_env")
local Loader = require("./loader")
local V, CF, Enum = roblox.Vector3.new, roblox.CFrame, roblox.Enum
local only, list = nil, false
for _, a in process.args do
	if a == "--list" then
		list = true
	elseif a ~= "--" then
		only = a
	end
end
local fails = 0
local function check(ok: any, what: string, got: any?)
	print(string.format("  %s %s%s", if ok then "ok   " else "FAIL ", what, if got ~= nil then "  [" .. tostring(got) .. "]" else ""))
	if not ok then
		fails += 1
	end
end
local env = Stage.new({ device = "laptop", loud = false })
pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function()
	return env.now
end)
env.load("UI", "Theme").apply({ style = "hunter" })
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Land = Loader.require(server.HunterLive.IslandLand)
local Boat = Loader.require(env.shared.Hunter.IslandBoat)
local Island = Loader.require(server.HunterLive.Kettlehorn)
local LandSkin = Loader.require(env.shared.Hunter.LandSkin)
local Rules = Loader.require(env.shared.Games.BitLeveling.LavaRules)
local Boilover = Loader.require(env.shared.Hunter.Boilover)
local Arc = Loader.require(env.shared.Games.BitLeveling.KettlehornArc)
local T = Loader.require(env.shared.Games.BitLeveling.IslandStory).ARC.kettlehorn
local Actors, Cine = env.load("Actors"), env.load("Cinematics")
local cam, player = env.camera, env.services.Players.LocalPlayer

-- ═════ THE ISLAND ═════
local world = roblox.Instance.new("Folder")
world.Name, world.Parent = "World", env.workspace
local root = roblox.Instance.new("Model")
root.Name, root.Parent = "Island_kettlehorn", world
local B = Land.builder(root, V(0, 0, 0))
Island.build(B, function() end)
root:SetAttribute("Origin", V(0, 0, 0))
local ride = T.ride
local keel = CF.new(ride.at[1], ride.at[2], ride.at[3])
B.group("RideBoat")
Boat.build(B, keel, { hull = roblox.Color3.fromRGB(178, 58, 52), trim = roblox.Color3.fromRGB(240, 238, 230), name = ride.boat, deck = ride.deck })
local boat = root:FindFirstChild("RideBoat")

local land: any = nil
do
	local parts = {}
	for _, p in root:GetDescendants() do
		if LandSkin.GROUND[p.Name] and p:IsA("BasePart") then
			table.insert(parts, p)
		end
	end
	local L = Island.land()
	land = LandSkin.read(parts, V(0, 0, 0), L.cell, L.shore, L.step)
end
local function drawn(x: number, z: number): number
	return LandSkin.over(land, x, z)
end

-- everything solid of it, by squares of 32 studs
local SQ = 32
local grid: { [number]: { any } } = {}
local function cellKey(i: number, j: number): number
	return (i + 500) * 1000 + j + 500
end
local SOFT = { DeepWater = true, Sea = true, Lava = true }
local function gather()
	table.clear(grid)
	local n = 0
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") and not SOFT[p.Name] and (p.CanCollide or p.Transparency < 0.5) and not (boat and p:IsDescendantOf(boat)) then
			local s, cf = p.Size, p.CFrame
			if s.X * s.Y * s.Z > 0.5 and (p.CanCollide or math.min(s.X, s.Y, s.Z) > 0.5) then
				local x = CF.new(0, 0, 0)
				local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
				local ex = (math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z) / 2
				local ez = (math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z) / 2
				local q = { p = p, name = p.Name, at = cf.Position, r = r, u = u, l = l, hx = s.X / 2, hy = s.Y / 2, hz = s.Z / 2, wedge = p.ClassName == "WedgePart", round = p.ClassName == "Part" and p.Shape.Name or "Block", solid = p.CanCollide, x = x }
				n += 1
				for i = math.floor((q.at.X - ex) / SQ), math.floor((q.at.X + ex) / SQ) do
					for j = math.floor((q.at.Z - ez) / SQ), math.floor((q.at.Z + ez) / SQ) do
						local k = cellKey(i, j)
						grid[k] = grid[k] or {}
						table.insert(grid[k], q)
					end
				end
			end
		end
	end
	return n
end
local function inside(q: any, p: any, more: number): boolean
	local d = p - q.at
	local x, y, z = d:Dot(q.r), d:Dot(q.u), -d:Dot(q.l)
	if math.abs(x) > q.hx + more or math.abs(y) > q.hy + more or math.abs(z) > q.hz + more then
		return false
	end
	if q.wedge then -- (full at +Z's foot, nothing over the slope that falls to -Z)
		return y / q.hy < z / q.hz + more
	elseif q.round == "Ball" then
		return d.Magnitude < q.hx + more
	elseif q.round == "Cylinder" then
		return math.sqrt(y * y + z * z) < q.hy + more
	end
	return true
end
local function hit(p: any, more: number, solid: boolean?): any
	for _, q in grid[cellKey(math.floor(p.X / SQ), math.floor(p.Z / SQ))] or {} do
		if (not solid or q.solid) and inside(q, p, more) then
			return q
		end
	end
	return nil
end
-- the highest solid top under a place, from `from` down
local function floorAt(x: number, from: number, z: number): (number?, any)
	local best, what = nil, nil
	for _, q in grid[cellKey(math.floor(x / SQ), math.floor(z / SQ))] or {} do
		if q.solid then
			-- (down its own frame: where the vertical line enters it)
			local lo, hi = -1e9, 1e9
			local d = V(x, 0, z) - q.at
			local ok = true
			for _, a in { { q.r, q.hx }, { q.u, q.hy }, { q.l, q.hz } } do
				local o, v = d:Dot(a[1]), a[1].Y
				if math.abs(v) < 1e-6 then
					if math.abs(o) > a[2] then
						ok = false
						break
					end
				else
					local t0, t1 = (-a[2] - o) / v, (a[2] - o) / v
					lo, hi = math.max(lo, math.min(t0, t1)), math.min(hi, math.max(t0, t1))
				end
			end
			if ok and lo < hi then
				local top = hi
				if q.wedge or q.round ~= "Block" then
					while top > lo and not inside(q, V(x, top, z), 0) do
						top -= 0.1
					end
				end
				if top <= from and top > lo and (best == nil or top > best) then
					best, what = top, q
				end
			end
		end
	end
	return best, what
end

-- ═════ WHO IS THERE ═════
local function person(name: string, at: any): any
	local a = Actors.person(world, { name = name, preset = "commander", weapon = { base = "moonlit_katana" }, rank = 6, class = "assassin" })
	a:place(at)
	local h = a.model:FindFirstChildOfClass("Humanoid") or roblox.Instance.new("Humanoid")
	h.Parent = a.model
	h.MaxHealth, h.Health = 100, 100
	return a
end
local where: { [string]: any } = { crossing = keel * CF.new(0, ride.deck, -4), drum = CF.new(0, 4, -700), eruption = CF.new(0, 12, 590), home = CF.new(0, 8, 730), away = CF.new(0, 8, 730) }
for _, id in { "wakes", "rises", "climbs", "sleeps" } do
	where[id] = CF.new(-15, 250, -140) -- (on the floor of pillars, where he is fought)
end
local mates = { person("Mate", CF.new(6, 400, 0)), person("Mira", CF.new(10, 400, 0)) }
env.services.Players.GetPlayers = function()
	return { player, { Character = mates[1].model, UserId = 7, DisplayName = "Mate", Name = "Mate" }, { Character = mates[2].model, UserId = 8, DisplayName = "Mira", Name = "Mira" } }
end
local me: any = nil
local function stand(at: any)
	if me then
		me.model:Destroy()
	end
	me = person("Tester", at)
	mates[1]:place(at * CF.new(4, 0, 3))
	mates[2]:place(at * CF.new(-4, 0, 3))
	player.Character = me.model
	env.settle({ me, mates[1], mates[2] })
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, 70
	local p = me.root.CFrame.Position
	cam.CFrame = Stage.CF.lookAt(p + V(0, 4, 12), p)
end
-- (what Roblox's rays would hit)
local function ray(from: any, dir: any): number?
	local long = dir.Magnitude
	if math.abs(dir.Y) > 0.99 * long and dir.Y < 0 then
		local y = floorAt(from.X, from.Y, from.Z)
		return if y and from.Y - y <= long then from.Y - y else nil
	end
	for s = 0, long, 0.5 do
		if hit(from + dir * (s / long), 0, true) then
			return s
		end
	end
	return nil
end
Cine.configure({
	root = env.workspace, cast = function(from, dir)
		return ray(from, dir)
	end, clock = function()
		return env.now
	end, walking = function()
		return true
	end, where = function()
		return "city"
	end, settings = function()
		return { cutscenes = "full" }
	end, hud = function()
		return function() end
	end, controls = function() end,
})
local made: { any } = {}
for _, make in { "double", "person" } do
	local f = Actors[make]
	Actors[make] = function(...)
		local a = f(...)
		if a then
			table.insert(made, a)
		end
		return a
	end
end
local LEGS = { "Left Leg", "Right Leg" }
local function sole(a: any, leg: any): any
	return (leg.CFrame * CF.new(0, -leg.Size.Y / 2, 0)).Position
end

local function film(name: string): any
	local F = T.films[name]
	local d: any = { kind = "islandFilm", film = name, story = "kettlehorn", title = F.title, sub = F.sub, kicker = F.kicker, rank = 6, hold = F.seconds, origin = { 0, 0, 0 }, boat = { keel.X, keel.Y, keel.Z } }
	if name == "home" or name == "away" then
		d.who, d.more, d.light, d.n = { "marn", "hank", "sabine", "juno", "pell", "crewe" }, 5, true, 18
		d.sub = string.format(F.sub, 18)
	end
	return d
end
-- the island as it is when a film plays: the order of the story
local ORDER = { "crossing", "drum", "eruption", "wakes", "rises", "climbs", "sleeps", "home", "away" }
local NEXT: { [string]: () -> () } = {
	drum = function()
		for _, m in { "HarborSeal" } do
			local g = root:FindFirstChild(m, true)
			if g then
				g:Destroy()
			end
		end
		Island.drain(root, 1)
	end,
	eruption = function()
		Island.change(root, B)
	end,
}
-- the floor of the crater is pillars: how high each stands (the server's own blocks, still at rest here)
print("the island: " .. gather() .. " solid pieces")
local STEP = 1 / 20
if process.env.MAP then -- (MAP=x0,x1,z0,z1,step,from: how high you would stand, to plan a shot by)
	local m = string.split(process.env.MAP, ",")
	local x0, x1, z0, z1, by, from = tonumber(m[1]), tonumber(m[2]), tonumber(m[3]), tonumber(m[4]), tonumber(m[5]), tonumber(m[6])
	local state = process.env.STATE
	if state then
		NEXT.drum()
		if state ~= "drum" then
			NEXT.eruption()
		end
		gather()
	end
	local top = { "        " }
	for x = x0, x1, by do
		table.insert(top, string.format("%5d", x))
	end
	print(table.concat(top))
	for z = z0, z1, by do
		local row = { string.format("%7d ", z) }
		for x = x0, x1, by do
			local y = floorAt(x, from, z)
			table.insert(row, if y then string.format("%5.0f", y) else "    .")
		end
		print(table.concat(row))
	end
	process.exit(0)
end
local function deep(p: any): number -- how far under the drawn ground
	return drawn(p.X, p.Z) - p.Y
end
local function say(found: { string })
	if list then
		for _, s in found do
			print("          " .. s)
		end
	end
end
for _, name in ORDER do
	if NEXT[name] then
		NEXT[name]()
		gather()
	end
	if only and only ~= name then
		continue
	end
	print(name)
	Cine.forget()
	stand(where[name])
	local body = me.root.CFrame
	table.clear(made)
	local ok, why = Cine.play(film(name))
	check(ok, "it plays", if ok then nil else why)
	local t = 0
	local lens, air, sunk, slide, glide = {}, {}, {}, {}, {}
	local was: { [any]: any } = {}
	local aboard = name == "crossing" or name == "away" -- (on a boat of the film's own: measured against her deck there)
	while Cine.showing() and t < 12 do
		env.step(STEP)
		Cine.watchdog(STEP)
		t += STEP
		if not Cine.showing() then
			break
		end
		-- (offline no solver moves the limbs after their joints: asked for)
		env.settle(made)
		local eye = cam.CFrame.Position
		local q = hit(eye, 0.6)
		local under = deep(eye)
		if q or under > 0 or eye.Y < 0.4 and name ~= "drum" then -- (there the sea is gone)
			table.insert(lens, string.format("%.2f s: the lens at %.0f %.0f %.0f %s", t, eye.X, eye.Y, eye.Z, if q then "in " .. q.name elseif under > 0 then string.format("%.1f under the ground", under) else "in the sea"))
		end
		for i, a in made do
			if a.dead or not a.model.Parent or not a.person or a.ground.Position.Y < -100 then
				continue
			end
			local s = a.scale or 1
			local who = a.model.Name .. i
			local low, feet = 1e9, {}
			for k, n in LEGS do
				local leg = a.model:FindFirstChild(n)
				if leg then
					feet[k] = sole(a, leg)
					low = math.min(low, feet[k].Y)
				end
			end
			local p = a.ground.Position
			if not aboard then
				local f = floorAt(p.X, p.Y + 2.5, p.Z)
				if name == "climbs" then -- (the film brings the stone that goes up under you)
					for _, q in a.model.Parent:GetChildren() do
						if q:IsA("BasePart") and q.Size.Y > 40 and V(q.CFrame.Position.X - p.X, 0, q.CFrame.Position.Z - p.Z).Magnitude < 4 then
							f = math.max(f or -1e9, q.CFrame.Position.Y + q.Size.Y / 2)
						end
					end
				end
				local gap = if f then low - f else 99
				local sits = a.now and a.now.root and (a.now.root[4] or 0) > 0.6
				if gap > 0.45 then
					table.insert(air, string.format("%.2f s: %s %.1f over the ground at %.0f %.0f %.0f", t, who, gap, p.X, p.Y, p.Z))
				elseif gap < -0.45 and not sits then
					table.insert(sunk, string.format("%.2f s: %s %.1f in the ground at %.0f %.0f %.0f", t, who, -gap, p.X, p.Y, p.Z))
				end
				-- (at the knee, the chest and the head: in nothing)
				for _, h in { 1.8, 3.2, 4.6 } do
					local w = hit(p + V(0, h * s, 0), 0, true)
					if w then
						table.insert(sunk, string.format("%.2f s: %s in %s at %.0f %.0f %.0f", t, who, w.name .. string.format(" (%.1f %.1f %.1f, %.1f wide)", w.at.X, w.at.Y, w.at.Z, w.hx * 2), p.X, p.Y, p.Z))
						break
					end
				end
			end
			local b = was[a]
			if b and not aboard and #feet == 2 then
				local d = V(p.X - b.p.X, 0, p.Z - b.p.Z)
				local went = d.Magnitude
				if went > 0.02 and went < 4 then
					-- (the foot that stays behind is the one that stands: how far does it slip over the ground)
					local slip = 1e9
					for k = 1, 2 do
						slip = math.min(slip, V(feet[k].X - b.feet[k].X, 0, feet[k].Z - b.feet[k].Z).Magnitude)
					end
					local sum = was[who] or { went = 0, slip = 0 }
					sum.went += went
					sum.slip += slip
					was[who] = sum
				end
			end
			was[a] = { p = p, feet = feet }
		end
	end
	for who, sum in was do
		if type(who) == "string" and sum.went > 1 then
			local part = sum.slip / sum.went
			if part > 0.45 then
				table.insert(slide, string.format("%s: %.1f studs walked, its standing foot slipped %.0f%% of them", who, sum.went, part * 100))
			end
		end
	end
	check(#lens == 0, "the lens is in open air all the time", lens[1] and (#lens .. " times, " .. lens[1]))
	say(lens)
	check(#air == 0, "nobody stands in the air", air[1] and (#air .. " times, " .. air[1]))
	say(air)
	check(#sunk == 0, "and nobody in the ground or in a stone", sunk[1] and (#sunk .. " times, " .. sunk[1]))
	say(sunk)
	check(#slide == 0, "whoever walks, steps", slide[1])
	say(slide)
	check((me.root.CFrame.Position - body.Position).Magnitude < 0.01, "you were never moved")
	-- the way back to you
	local function home(): { string }
		local bad = {}
		for _ = 1, 40 do
			env.step(1 / 30)
			local eye = cam.CFrame.Position
			local q = hit(eye, 0.3)
			if q or deep(eye) > 0.3 then
				table.insert(bad, string.format("at %.0f %.0f %.0f %s", eye.X, eye.Y, eye.Z, if q then "in " .. q.name else "under the ground"))
			end
			if not Cine.returning() then
				break
			end
		end
		return bad
	end
	local bad = home()
	check(#bad == 0, "the camera's way back is clear", bad[1] and (#bad .. " frames, " .. bad[1]))
	say(bad)
	local worst = {}
	for _, at in { 1.2, 2.4, 3.6, 5 } do
		if at > T.films[name].seconds - 0.5 then
			continue
		end
		Cine.forget()
		stand(where[name])
		Cine.play(film(name))
		env.run(at)
		Cine.skip()
		for _, s in home() do
			table.insert(worst, at .. " s: " .. s)
		end
		env.run(1)
	end
	check(#worst == 0, "and when it is skipped", worst[1] and (#worst .. " frames, " .. worst[1]))
	say(worst)
end
-- where the server sets people down (IslandArcs: place; it looks for the ground there itself, these are the places it starts from)
do
	local bad = {}
	local function spot(what: string, p: any)
		local y = floorAt(p.X, p.Y + 2.5, p.Z)
		local feet = if y then y else -1e9
		if p.Y - feet > 9 or feet < 0.05 then -- (the film rock lies low: 0.2)
			table.insert(bad, string.format("%s: no dry ground at %.0f %.0f", what, p.X, p.Z))
		end
		for _, h in { 1, 2.5, 4.5 } do
			local q = hit(V(p.X, feet + h, p.Z), 0.3, true)
			if q and h > 1 then
				table.insert(bad, string.format("%s: in %s at %.0f %.0f", what, q.name, p.X, p.Z))
			end
		end
	end
	local L = Island.land()
	for id = 1, 16 do
		spot("the pier, number " .. id, V(Island.spots.land[1] + (id % 5 - 2) * 3, 8.4, Island.spots.land[2] + (id % 3) * 3))
	end
	local c = Island.spots.camp
	spot("the camp", V(c[1], L.floor(c[1], c[2]) + 4, c[2]))
	spot("the rock of the great film", Boilover.rock.Position)
	check(#bad == 0, "whoever the server sets down stands on open, dry ground", bad[1])
end
print(if fails == 0 then "kettle_films_ground_check: all ok" else "kettle_films_ground_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
