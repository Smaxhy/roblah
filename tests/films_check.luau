--[[
	THE FILMS (client/Films), offline: each one's sums from the first to the last second, then the whole thing on
	the Roblox kit in a stand-in client.
		lune run tests/films_check [-- sixwings | volcano | system | systemend | inherit | bridge] [--sums | --stage]
	Sums: nothing breaks at any moment, on a strong and on a weak computer; no pool is asked for more than it
	holds; the last picture is the first; no piece of what comes later is there before its time or after it.
	Stage: with meshes, without them, and stopped half way: it always ends, and everything is given back (the
	workspace, the light, the camera, the ground, the screens, the meshes' memory).
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
require("./ear") -- (sounds play here)
local I, V, C3 = roblox.Instance, roblox.Vector3, roblox.Color3
local only, part = nil, nil
for _, a in process.args do
	if string.sub(a, 1, 2) == "--" and #a > 2 then
		part = string.sub(a, 3)
	elseif a ~= "--" then
		only = a
	end
end
local bad, good = 0, 0
local function check(ok: any, what: string, more: any?)
	if ok then
		good += 1
		print("  ok    " .. what)
	else
		bad += 1
		print("  FAIL  " .. what .. (if more ~= nil then "  (" .. tostring(more) .. ")" else ""))
	end
end
-- what must be empty when: { from, to } -> pools (by shape) that may show then
local RULES: any = {
	-- (watched: in these the camera looks away from the Hunter on purpose: a face, a gate, a guardian that rises)
	-- (beats: the owner's own times, docs/films/DUNGEON_BENEATH.txt, and what must begin there)
	system = { module = "System", length = 47, clear = {}, land = {}, deep = true, watched = { { 8.95, 11.72 }, { 42.3, 45.1 } },
		-- (from `charge` on later than in that text: he asked for a far better fight, and it is 17 seconds longer)
		beats = { unlock = 2.5, watch = 5, dark = 8, hand = 11, close = 13.5, land = 16, charge = 19.9, there = 35.2, arms = 42.2, stand = 45 } },
	systemend = { module = "SystemEnd", length = 13.6, clear = {}, land = {}, deep = true, watched = {}, beats = { strike = 0, fist = 0.5, start = 3.6, knee = 5.6, reach = 8.1, dissolve = 10.6 } },
	inherit = { module = "Inherit", length = 14, clear = {}, land = {}, deep = true, watched = {}, face = { 6.95, 8.1 },
		beats = { enters = 2.6, rings = 3.9, symbol = 6.3, eyes = 7.35, breaks = 8.5, anew = 9.3, found = 10.7, given = 11.4, answers = 12.1 } },
	-- (the opening, docs/films/OPENING_BRIDGE.txt; after the white there is nothing but the dark, under the game's own name)
	bridge = { module = "Bridge", length = 7, clear = {}, land = {}, watched = { { 6.2, 7 } },
		beats = { tear = 0.35, burst = 1, slam = 1.3, sweep = 2.3, launch = 2.55, jump = 3.4, hit = 3.9, land = 4.7, dive = 5.4, white = 6.2, title = 6.3 } },
	sixwings = { module = "SixWings", length = 18.5, clear = { { 0, 4.1 }, { 15.75, 18.5 } }, land = { dune = 1, spear = 1, rock1 = 1, rock2 = 1, trunk = 1, limb = 1, column = 1, cone = 1, coneLava = 1, tuft = 1, tongue = 1, far_sand = 1, far_water = 1, far_ice = 1, far_fire = 1, far_leaf = 1, far_stone = 1 } },
	volcano = { module = "Volcano", length = 15.5, clear = { { 0, 1.9 } }, dry = 1.2, land = { mountHi1 = 1, mountHi2 = 1, mountHi3 = 1, mountMid1 = 1, mountMid2 = 1, mountMid3 = 1, mountLo1 = 1, mountLo2 = 1, mountLo3 = 1, crag1 = 1, crag2 = 1, crag3 = 1, lavaLump = 1, coldLump = 1, crust = 1, jet1 = 1, jet2 = 1, strand = 1, bubble = 1, crack1 = 1, crack2 = 1, hoop = 1, flame = 1 } },
}

-- ═════ THE SUMS ═════
local function sums(name: string, rule: any)
	local Loader = require("./loader")
	local CF = require("./cframe")
	Loader.globals = {
		Vector3 = V, CFrame = CF, Color3 = C3, Vector2 = roblox.Vector2, Enum = roblox.Enum, math = math, warn = print, typeof = roblox.typeof or typeof,
		task = { wait = function() end, delay = function() end, spawn = function(f, ...) f(...) end }, debug = debug, os = os, Instance = roblox.Instance,
	}
	local films = Loader.preload(Loader.node("src/client/Films", "Films", nil))
	local Shapes = Loader.require(films.Shapes)
	local F = Loader.require(films.FilmMath)
	local PK = require("../tools/films/previewkit")
	if rule.deep then -- (the films with the great bodies: the game's own, and the poses of the fight)
		local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
		Loader.globals.game = { GetService = function(_, service)
			return { WaitForChild = function(_, what)
				return if service == "ReplicatedStorage" and what == "LifeSim" then shared else nil
			end, FindFirstChild = function()
				return nil
			end }
		end }
		local client = Loader.node("src/client", "Client", nil)
		films = Loader.preload(client:FindFirstChild("Films"))
		Shapes, F = Loader.require(films.Shapes), Loader.require(films.FilmMath)
		local hunter = Loader.node("src/shared/Hunter", "Hunter", nil)
		PK.Bodies = Loader.require(films.Bodies)
		PK.Bodies.MonsterKit = Loader.require(hunter:FindFirstChild("MonsterKit"))
		PK.Bodies.MonsterSolids = Loader.require(hunter:FindFirstChild("MonsterSolids"))
		Loader.require(films.Actor).Anim = Loader.require(client:FindFirstChild("Beneath"):FindFirstChild("Anim"))
	end
	PK.Ramp = function(list, k)
		return F.ramp(list, k)
	end
	for _, tier in { "high", "low" } do
		local kit = PK.new({ Shapes = Shapes, V = V.new, CF = CF, tier = tier, many = 0.2 })
		local film = Loader.require(films:FindFirstChild(rule.module)).new(kit)
		check(film.length == rule.length, name .. " " .. tier .. ": lasts " .. rule.length .. " s", film.length)
		if tier == "low" then
			-- (every shape it brings can be worked out: one that can't took the Arch Monarch's wings with it, January 2027)
			local broken = {}
			for _, id in Shapes.names do
				if not string.find(id, "^far_") then
					local fine, why = pcall(Shapes.get, id)
					if not fine then
						table.insert(broken, id .. ": " .. tostring(why))
					end
				end
			end
			check(#broken == 0, name .. ": every shape can be worked out, " .. #Shapes.names .. " of them", broken[1])
		end
		if film.trial and tier == "low" then
			film.trial() -- (it must leave no trace)
		end
		local first, wrong, early, most, slowest, when = nil, nil, nil, 0, 0, 0
		local huge: any = nil -- (Roblox draws no part longer than 2,048 studs)
		local function picture(): string
			local out = { tostring(kit.camera), string.format("%.2f", kit.fov) }
			for _, g in { "torso", "head", "left", "right", "leftLeg", "rightLeg" } do
				table.insert(out, tostring(kit.limbs[g]))
			end
			return table.concat(out, " ")
		end
		-- (a breath's width apart is the same picture)
		local function same(a: string, b: string): boolean
			local p, q = {}, {}
			for n in string.gmatch(a, "%-?%d+%.?%d*e?%-?%d*") do
				table.insert(p, tonumber(n) or 0)
			end
			for n in string.gmatch(b, "%-?%d+%.?%d*e?%-?%d*") do
				table.insert(q, tonumber(n) or 0)
			end
			for i, x in p do
				if math.abs(x - (q[i] or 1e9)) > 0.03 then
					return false
				end
			end
			return #p == #q
		end
		local step = 1 / (if tier == "high" then 20 else 12)
		local last = ""
		local tops: { [string]: number } = {}
		local eye: any, lens0, jumps, pace = nil, 0, {}, 0
		local out2, lowest = {}, 1e9 -- (moments at which the Hunter is not in the picture)
		for i = 0, math.floor(film.length / step) do
			local t = math.min(film.length - 0.001, i * step)
			local c0 = os.clock()
			local ok, err = pcall(film.at, t)
			kit:step(step)
			if os.clock() - c0 > slowest then
				slowest, when = os.clock() - c0, t
			end
			if not ok then
				wrong = string.format("%.2f s: %s", t, tostring(err))
				break
			end
			if film.cuts then -- (between its cuts the camera is carried: it never jumps)
				local cut = eye == nil
				for _, c in film.cuts do
					cut = cut or c > t - step - 1e-6 and c <= t + 1e-6
				end
				if cut then
					pace = 0
				else
					local far = (kit.camera.Position - eye.Position).Magnitude / step
					local turn = math.deg(math.acos(math.clamp(kit.camera.LookVector:Dot(eye.LookVector), -1, 1))) / step
					-- (falling or thrown it may be very fast, but it gets there: so much faster than a moment ago, no more)
					local quicker = math.abs(far - pace)
					pace = far
					if quicker > 130 or turn > 400 or math.abs(kit.fov - lens0) / step > 160 then
						table.insert(jumps, string.format("%.2f s (%.0f studs, %.0f degrees a second)", t, far, turn))
					end
				end
				eye, lens0 = kit.camera, kit.fov
			end
			local n = 0
			for _, p in kit.pools do
				local mine = 0
				for k = 1, p.top do
					if p.on[k] and p.t[k] < 0.99 then
						mine += 1
						local shape = p.def.mesh or p.def.shape
						local mine2 = p.s[k] * p.size
						if math.max(mine2.X, mine2.Y, mine2.Z) > 2048 then
							huge = huge or string.format("%s, %.0f studs at %.2f s", shape, math.max(mine2.X, mine2.Y, mine2.Z), t)
						end
						if rule.land[(string.gsub(shape, "^(far_%a+)%d$", "%1"))] and p.cf[k].Position.Y > -30 then
							for _, w in rule.clear do
								if t >= w[1] and t <= w[2] then
									early = early or string.format("%s at %.2f s", shape, t)
								end
							end
						end
						-- (nothing may ever be nowhere)
						local at = p.cf[k].Position
						if at.X ~= at.X or at.Y ~= at.Y or p.s[k].X ~= p.s[k].X then
							wrong = wrong or string.format("%.2f s: a %s is nowhere", t, tostring(shape))
						end
					end
				end
				n += mine
				tops[p.def.mesh or p.def.shape] = math.max(tops[p.def.mesh or p.def.shape] or 0, mine)
			end
			most = math.max(most, n)
			do -- the Hunter is in the picture, on a wide screen, from the head to the middle of the legs
				local lens = math.tan(math.rad(kit.fov) / 2)
				lowest = math.min(lowest, kit.camera.Position.Y)
				local close = rule.face ~= nil and t >= rule.face[1] and t <= rule.face[2] -- (his face fills the picture: that is all of him there has to be)
				for _, q in if close then { { "head", 0.6 }, { "head", -0.5 } } else { { "head", 0.6 }, { "torso", 0 }, { "torso", -1.8 } } do
					local p = kit.camera:PointToObjectSpace((kit.limbs[q[1]] * CF.new(0, q[2], 0)).Position)
					local x, y = p.X / (-p.Z * lens * 16 / 9), p.Y / (-p.Z * lens)
					if p.Z >= 0 or math.abs(x) > 0.95 or math.abs(y) > 0.98 then
						local away = false
						for _, w in rule.watched or {} do
							away = away or t >= w[1] and t <= w[2]
						end
						if away then
							break
						end
						if #out2 == 0 or t - out2[#out2][2] > step * 1.5 then
							table.insert(out2, { t, t, y, x })
						end
						out2[#out2][2] = t
						break
					end
				end
			end
			last = picture()
			first = first or last
		end
		check(wrong == nil, name .. " " .. tier .. ": every moment works out", wrong)
		check(early == nil, name .. " " .. tier .. ": nothing of what comes is seen before or after its time", early)
		if name == "sixwings" then
			check(same(first :: any, last), name .. " " .. tier .. ": the last picture is the first", last .. "\n        " .. tostring(first))
		end
		local lost = 0
		for _, q in film.X and film.X.piles or {} do
			lost += q.lost
			if q.lost > 0 then
				print("        " .. tostring(q.def.mesh or q.def.shape) .. " (" .. q.def.n .. "): " .. q.lost .. " more, " .. (q.worst or 0) .. " at once")
			end
		end
		check(lost == 0, name .. " " .. tier .. ": no pool was asked for more than it holds", lost)
		local gone = {}
		for _, w in out2 do
			table.insert(gone, string.format("%.2f to %.2f s (%.2f, %.2f)", w[1], w[2], w[4], w[3]))
		end
		if film.cuts then
			check(#jumps == 0, name .. " " .. tier .. ": the camera jumps only where it is cut", table.concat(jumps, ", "))
		end
		if rule.beats and tier == "high" then
			local off = {}
			for beat, at in rule.beats do
				local found = nil
				for _, b in film.beats do
					found = if b[2] == beat then b[1] else found
				end
				-- (begun in the owner's stretch, not before it, and no later than a third of a second into it)
				if not found or found < at - 0.1 or found > at + 0.4 then
					table.insert(off, string.format("%s at %s, not %.1f", beat, tostring(found), at))
				end
			end
			check(#off == 0, name .. ": its beats fall where the owner's text has them", table.concat(off, ", "))
		end
		check(#gone == 0, name .. " " .. tier .. ": the Hunter is in the picture all the time", table.concat(gone, ", "))
		if rule.dry then
			check(lowest > rule.dry, name .. " " .. tier .. ": the camera stays above the water", lowest)
		end
		check(huge == nil, name .. " " .. tier .. ": no piece is longer than 2,048 studs", huge)
		print(string.format("        most at once: %d pieces; the slowest step %.0f ms at %.2f s", most, slowest * 1000, when))
	end
end

-- ═════ THE STAGE ═════
local function stage(name: string, rule: any)
	local Stage = require("./stage_env")
	local function fresh(meshes: string): (any, any)
		local env = Stage.new({ device = "pc" })
		local heart = env.RunService.Heartbeat
		heart.Wait = function()
			env.task.wait(1 / 60)
		end
		env.RunService.RenderStepped.Wait = heart.Wait
		local alive = { now = 0, most = 0, parts = 0 }
		if meshes ~= "none" then
			local Mesh = {}
			Mesh.__index = Mesh
			function Mesh:AddVertex(_p)
				self.n += 1
				assert(self.n <= 60000, "too many corners")
				return self.n
			end
			function Mesh:AddColor()
				self.c += 1
				return self.c
			end
			function Mesh:AddTriangle(a, b, c)
				assert(a ~= b and b ~= c and a ~= c, "a face with two corners in one")
				self.f += 1
				assert(self.f <= 20000, "too many faces")
				return self.f
			end
			function Mesh:SetFaceColors(_f, ids)
				assert(#ids == 3)
			end
			function Mesh:SetPosition(i, p)
				assert(i <= self.n and p.X == p.X)
			end
			function Mesh:Destroy()
				if not self.gone then
					self.gone = true
					alive.now -= 1
				end
			end
			env.services.AssetService = {
				CreateEditableMesh = function()
					alive.now += 1
					alive.most = math.max(alive.most, alive.now)
					if alive.now > 8 then
						alive.now -= 1
						return nil
					end
					return setmetatable({ n = 0, c = 0, f = 0 }, Mesh)
				end,
				CreateDataModelContentAsync = function(_, c)
					env.task.wait(0.02)
					return { Name = "Success", object = c }
				end,
				CreateMeshPartAsync = function()
					env.task.wait(0.02)
					alive.parts += 1
					return I.new("MeshPart")
				end,
			}
		else
			env.services.AssetService = { CreateEditableMesh = function()
				error("EditableMesh isn't allowed here")
			end }
		end
		local laid, cleared = 0, 0
		pcall(function()
			roblox.implementMethod("Terrain", "WriteVoxels", function(_, _r, res, m, o)
				assert(res == 4 and #m == 16 and #m[1] == #o[1] and #m[1][1] == 16)
				laid += 1
			end)
			roblox.implementMethod("Terrain", "FillRegion", function()
				cleared += 1
			end)
		end)
		alive.ground = function()
			return laid, cleared
		end
		if not env.workspace:FindFirstChildOfClass("Terrain") then
			local t = I.new("Terrain")
			t.Parent = env.workspace
		end
		return env, alive
	end
	local PROPS = { "ClockTime", "GeographicLatitude", "Brightness", "Ambient", "OutdoorAmbient", "ExposureCompensation", "GlobalShadows", "FogEnd" }
	local function snapshot(env: any): string
		local out = {}
		for _, p in PROPS do
			table.insert(out, p .. "=" .. tostring(env.lighting[p]))
		end
		for _, host in { env.lighting, env.workspace, env.workspace:FindFirstChildOfClass("Terrain"), env.camera } do
			local names = {}
			for _, c in host:GetChildren() do
				if c.Name ~= "WorldSfx" then -- (where a sound of the game stands: kept and used again)
					table.insert(names, c.ClassName .. ":" .. c.Name)
				end
			end
			table.sort(names)
			table.insert(out, host.Name .. "[" .. table.concat(names, ",") .. "]")
		end
		table.insert(out, tostring(env.camera.CFrame) .. " " .. tostring(env.camera.FieldOfView) .. " " .. tostring(env.camera.CameraType))
		return table.concat(out, "\n")
	end
	for _, how in { "meshes", "none", "stopped" } do
		local env, alive = fresh(how)
		local air = I.new("Atmosphere")
		air.Parent = env.lighting
		local grade = I.new("ColorCorrectionEffect")
		grade.Parent = env.lighting
		local Loader = require("./loader")
		Loader.globals.Region3 = Loader.globals.Region3 or roblox.Region3
		Loader.globals.Content = { fromObject = function(o)
			return o
		end }
		local Films = env.load("Films")
		local before = snapshot(env)
		local beats, over, hidden, shown = 0, nil, 0, 0
		local last, muddled, mute = 0, nil :: any, nil :: any
		local Sound = env.load("Films", "Sound")
		local Scene, World = env.load("SceneSfx"), env.load("WorldSfx")
		local bare, most = nil :: any, 0
		env.task.spawn(function()
			over = Films.play(name, {
				tier = "low",
				onBeat = function(beat, at)
					beats += 1
					if at < last then
						muddled = beat .. " " .. at
					end
					last = at
					mute = mute or if Sound.OF[name][beat] then nil else beat
					Sound.beat(name, beat)
					local under = World.bedCount()
					most = math.max(most, under)
					bare = bare or if under > 0 and Scene.on() or Sound.HOLD[name] and Sound.HOLD[name][beat] then nil else beat
				end,
				onDone = function()
					Sound.close(name, how == "stopped")
				end,
				hud = function()
					hidden += 1
					Sound.open(name, 20)
					return function()
						shown += 1
					end
				end,
			})
		end)
		local during, frames = 0, 0
		for _ = 1, 4000 do
			env.step(1 / 15)
			frames += 1
			local f = env.workspace:FindFirstChild("Film")
			if f and env.binds.LifeSimFilm then
				during = math.max(during, #f:GetChildren())
				if how == "stopped" and beats > 3 then
					Films.stop()
				end
			end
			if over ~= nil then
				break
			end
		end
		local what = name .. ", " .. ({ meshes = "with meshes", none = "without any mesh", stopped = "stopped half way" })[how]
		check(over == true, what .. ": plays and ends", table.concat(env.errors, "; ") .. " " .. table.concat(env.warnings, "; "))
		check(#env.errors == 0, what .. ": no error", env.errors[1])
		check(during > 200, what .. ": the stage is there", during)
		check(hidden == 1 and shown == 1, what .. ": the screens go and come back", hidden .. "/" .. shown)
		local after = snapshot(env)
		check(after == before, what .. ": the place is exactly as it was", "\nBEFORE\n" .. before .. "\nAFTER\n" .. after)
		local laid, cleared = alive.ground()
		check(laid == cleared, what .. ": the ground is cleared", laid .. " laid, " .. cleared .. " cleared")
		if how ~= "none" then
			for _ = 1, 600 do -- (the great bodies' meshes are the game's own: Hunter/KitFromData lets go of its last ones a moment later)
				if alive.now == 0 then
					break
				end
				env.step(1 / 15)
			end
			check(alive.now == 0 and alive.most <= 8, what .. ": no editable mesh is kept, never more than eight at once", alive.now .. " left, " .. alive.most .. " at once")
		end
		if how ~= "stopped" then
			check(beats > 8, what .. ": the beats are called", beats)
			check(not muddled, what .. ": each at its own moment", muddled)
			check(not mute, what .. ": every beat has a sound", mute)
			check(not bare, what .. ": something lies under every beat of it", bare)
			check(most <= World.MAX_BEDS - 4, what .. ": and the place keeps its own four", most)
			for _, set in { "UNDER", "RISE" } do
				for beat in Sound[set][name] or {} do -- (a film may keep its rises in Score alone)
					local known = beat == "start"
					for _, b in (env.load("Films", rule.module) :: any).beats do
						known = known or b[2] == beat
					end
					check(known, what .. ": " .. set .. " names a beat it has", beat)
				end
			end
		end
		do
			for _ = 1, 20 do
				env.step(1 / 15)
			end
			check(World.bedCount() == 0 and not Scene.on(), what .. ": and its sound goes with it", World.bedCount())
		end
		local r = Films.last and Films.last.report
		print(string.format("        %d instances on the stage, %d frames%s", during, frames, if r then string.format("; %d pools with meshes, %d with stand-ins (%s)", r.meshes, r.standIns, tostring(r.why)) else ""))
	end
end

for name, rule in RULES do
	if only and only ~= name then
		continue
	end
	local has = pcall(function()
		assert(require("@lune/fs").isDir("src/client/Films/" .. rule.module))
	end)
	if not has then
		print(name .. ": not there yet")
		continue
	end
	print("== " .. name)
	if part ~= "stage" then
		sums(name, rule)
	end
	if part ~= "sums" then
		stage(name, rule)
	end
end
print(string.format("films_check: %d good, %d FAILED", good, bad))
if bad > 0 then
	process.exit(1)
end
