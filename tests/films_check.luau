--[[
	THE FILMS (client/Films), offline: each one's sums from the first to the last second, then the whole thing on
	the Roblox kit in a stand-in client.
		lune run tests/films_check [-- sixwings | volcano] [--sums | --stage]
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
local RULES = {
	sixwings = { module = "SixWings", length = 18.5, clear = { { 0, 4.1 }, { 15.75, 18.5 } }, land = { dune = 1, spear = 1, rock1 = 1, rock2 = 1, trunk = 1, limb = 1, column = 1, cone = 1, coneLava = 1, tuft = 1, tongue = 1, far_sand = 1, far_water = 1, far_ice = 1, far_fire = 1, far_leaf = 1, far_stone = 1 } },
	volcano = { module = "Volcano", length = 15.5, clear = { { 0, 1.9 } }, dry = 1.2, land = { mountHi1 = 1, mountHi2 = 1, mountHi3 = 1, mountMid1 = 1, mountMid2 = 1, mountMid3 = 1, mountLo1 = 1, mountLo2 = 1, mountLo3 = 1, crag1 = 1, crag2 = 1, crag3 = 1, lavaLump = 1, coldLump = 1, crust = 1, jet1 = 1, jet2 = 1, strand = 1, bubble = 1, crack1 = 1, crack2 = 1, hoop = 1, flame = 1 } },
}

-- ═════ THE SUMS ═════
local function sums(name: string, rule: any)
	local Loader = require("./loader")
	local CF = require("./cframe")
	Loader.globals = {
		Vector3 = V, CFrame = CF, Color3 = C3, Vector2 = roblox.Vector2, Enum = roblox.Enum, math = math, warn = print, typeof = roblox.typeof or typeof,
		task = { wait = function() end, spawn = function(f, ...) f(...) end }, debug = debug, os = os,
	}
	local films = Loader.preload(Loader.node("src/client/Films", "Films", nil))
	local Shapes = Loader.require(films.Shapes)
	local F = Loader.require(films.FilmMath)
	local PK = require("../tools/films/previewkit")
	PK.Ramp = function(list, k)
		return F.ramp(list, k)
	end
	for _, tier in { "high", "low" } do
		local kit = PK.new({ Shapes = Shapes, V = V.new, CF = CF, tier = tier, many = 0.2 })
		local film = Loader.require(films:FindFirstChild(rule.module)).new(kit)
		check(film.length == rule.length, name .. " " .. tier .. ": lasts " .. rule.length .. " s", film.length)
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
				for _, q in { { "head", 0.6 }, { "torso", 0 }, { "torso", -1.8 } } do
					local p = kit.camera:PointToObjectSpace((kit.limbs[q[1]] * CF.new(0, q[2], 0)).Position)
					local x, y = p.X / (-p.Z * lens * 16 / 9), p.Y / (-p.Z * lens)
					if p.Z >= 0 or math.abs(x) > 0.95 or math.abs(y) > 0.98 then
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
				print("        " .. tostring(q.def.mesh or q.def.shape) .. " (" .. q.def.n .. "): " .. q.lost .. " more")
			end
		end
		check(lost == 0, name .. " " .. tier .. ": no pool was asked for more than it holds", lost)
		local gone = {}
		for _, w in out2 do
			table.insert(gone, string.format("%.2f to %.2f s (%.2f, %.2f)", w[1], w[2], w[4], w[3]))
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
					bare = bare or if under > 0 and Scene.on() then nil else beat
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
			check(alive.now == 0 and alive.most <= 8, what .. ": no editable mesh is kept, never more than eight at once", alive.now .. " left, " .. alive.most .. " at once")
		end
		if how ~= "stopped" then
			check(beats > 8, what .. ": the beats are called", beats)
			check(not muddled, what .. ": each at its own moment", muddled)
			check(not mute, what .. ": every beat has a sound", mute)
			check(not bare, what .. ": something lies under every beat of it", bare)
			check(most <= World.MAX_BEDS - 4, what .. ": and the place keeps its own four", most)
			for _, set in { "UNDER", "RISE" } do
				for beat in Sound[set][name] do
					local known = beat == "start"
					for _, b in (env.load("Films", ({ sixwings = "SixWings", volcano = "Volcano" })[name]) :: any).beats do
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
		print(string.format("        %d instances on the stage, %d frames", during, frames))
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
