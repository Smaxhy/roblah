--[[
	WHO COMES TO HELP IN THE DRAKE'S FIGHT, AS YOU SEE IT (BitLeveling, client; the server decides what it does and
	when: server/HunterLive/IslandLast. client/JejuWorld passes it on and steps this).

		Helps.show(g, d)     d.id = "steam" { hands = { points }, at = { points }, fly }   buckets of the sea on his guard: steam
		                     "rim"   {}                    the people from the ash, with their lamps along the edge
		                     "light" { model, seconds }    the cape light, over the edge, into his eyes
		                     "heal"  { who = { ids } }     the nurse's medicine: something warm goes up round each of you
		                     "bell"  { who = { models } }  Cloud's bell: some of them trot after it, down the stair
		                     "hold"  { model, seconds }    the sixth grandfather has him (he himself: JejuWorld, "Sixth")
		Helps.step(g)        every frame, while something of it still runs
		Helps.clear(g)
	g is JejuWorld's: { root, folder, origin, kit }. Smoke, water and light are soft pictures (JejuFilm.puff, .band):
	nothing of it is a solid thing, and nothing can be touched.
]]
local Players = game:GetService("Players")

local Helps = {}
local V, F = Vector3.new, CFrame.new
local rgb = Color3.fromRGB
local UP = V(0, 1, 0)
local HALL = V(0, 234, -150) -- (the crater's floor, from the island's middle: server/HunterLive/Jeju)
local STAIR = V(0, 234, -58)
local WARM = rgb(255, 224, 160) -- art: the lamp in the lighthouse
local SEA, STEAM = rgb(150, 214, 224), rgb(226, 232, 234) -- art: seawater in the air, and what becomes of it
local MEDICINE = rgb(150, 236, 176) -- art: something warm and green
local EMBER = rgb(255, 176, 84) -- art: fire

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function sound(name: string, at: any, o: any?)
	local S = client("WorldSfx")
	pcall(function()
		S.play(name, at, o or {})
	end)
end
local function shake(k: number)
	pcall(function()
		client("CombatFx").shake(k)
	end)
end
local function point(q: any): Vector3?
	return if type(q) == "table" and tonumber(q[1]) and tonumber(q[2]) and tonumber(q[3]) then V(q[1], q[2], q[3]) else nil
end
local function middle(m: any): Vector3?
	local root = typeof(m) == "Instance" and m.Parent and m.PrimaryPart
	return root and root.CFrame.Position or nil
end
local function hash(i: number, k: number): number
	local x = math.sin(i * 127.1 + k * 311.7) * 43758.5453
	return x - math.floor(x)
end
local function pieces(o: any, f: (any, any) -> ())
	pcall(function()
		local P = client("FxPieces")
		f(P, P.look(o))
	end)
end
-- what runs for a while, and the pieces that are its own (they go when it does)
local function run(g: any, seconds: number, make: (any, any) -> (number) -> ())
	local Film = client("JejuFilm")
	if not Film then
		return
	end
	local before = #g.folder:GetChildren()
	local f = make(g.kit(), Film)
	local own, all = {}, g.folder:GetChildren()
	for i = before + 1, #all do
		table.insert(own, all[i])
	end
	g.helps = g.helps or {}
	table.insert(g.helps, { t0 = os.clock(), long = seconds, f = f, own = own })
end

local SHOW: { [string]: (any, any) -> () } = {}

-- an arc of water from each bucket, and where it comes down on something hot: a white cloud, and a hiss
function SHOW.steam(g: any, d: any)
	local fly = math.clamp(tonumber(d.fly) or 0.9, 0.4, 2)
	local hands, ats = {}, {}
	for _, q in type(d.hands) == "table" and d.hands or {} do
		table.insert(hands, point(q))
	end
	for _, q in type(d.at) == "table" and d.at or {} do
		local at = point(q)
		if at and #ats < 8 then
			table.insert(ats, at)
		end
	end
	if #hands == 0 then
		hands[1] = point(d.from) or (g.origin + STAIR + UP * 5)
	end
	sound("water.splash", hands[1], { volume = 0.9, pitch = 0.8, range = 300 })
	run(g, fly + 3.4, function(K, Film)
		local list = {}
		for i, at in ats do
			local q = { at = at, from = hands[(i - 1) % #hands + 1], late = 0.06 * i, water = {}, cloud = {} }
			for k = 1, if K.low then 2 else 4 do
				q.water[k] = Film.band(K, SEA)
			end
			for k = 1, if K.low then 3 else 7 do
				q.cloud[k] = Film.puff(K, STEAM:Lerp(rgb(186, 190, 196), hash(k, i)), 1) -- art: steam, and its shade
			end
			list[i] = q
		end
		return function(t: number)
			for i, q in list do
				local function arc(u: number): Vector3
					return q.from:Lerp(q.at, u) + UP * 17 * math.sin(u * math.pi)
				end
				local k = (t - q.late) / fly
				for j, set in q.water do
					local u = k - (j - 1) * 0.09
					if u > 0.02 and u < 1 then
						set(arc(u), arc(math.max(0, u - 0.14)), 2.6 - 0.3 * j, 0.85)
					else
						set()
					end
				end
				if k >= 1 and not q.down then
					q.down = true
					sound("fire.sizzle", q.at, { volume = 1, pitch = 0.8 + 0.07 * i, range = 300 })
					pieces({ at = q.at, dir = UP, hue = SEA, tier = 3, floor = q.at.Y - 3 }, function(P, look)
						P.ring(look, q.at - UP * 2.4, 9)
						P.sparks(look, q.at, 6, { n = if look.low then 6 else 16, spread = 90 })
					end)
				end
				local s = t - q.late - fly
				for j, set in q.cloud do
					local u = (s - 0.07 * j) / (2 + hash(j, 3))
					if u > 0 and u < 1 then
						local a = j * 2.4 + i
						set(q.at + V(math.cos(a) * 5 * u, 1 + (9 + 5 * hash(j, 5)) * u, math.sin(a) * 5 * u), 7 + 13 * u, 0.85 * (1 - u) ^ 0.8 * math.min(1, u * 9), a + t * 0.5)
					else
						set(q.at, 1, 0, 0)
					end
				end
			end
		end
	end)
end

-- voices, a chime; the lamps themselves are in their hands (JejuWorld, "Lost")
function SHOW.rim(g: any, _d: any)
	local top = g.origin + HALL + V(0, 62, -110)
	for k = 0, 2 do
		task.delay(k * 0.35, function()
			sound("bell.chime", top, { volume = 0.7, pitch = 1.2 + 0.16 * k, range = 500 })
		end)
	end
	-- (their light, for a moment, on the wall below them)
	run(g, 5, function(K, Film)
		local set = {}
		for i = 1, if K.low then 4 else 9 do
			set[i] = Film.puff(K, rgb(255, 196, 112), 12, "glow") -- art: lamplight on black stone
		end
		return function(t: number)
			for i, put in set do
				local a = -math.pi / 2 + (i / #set - 0.5) * 2.6
				local k = math.sin(math.clamp((t - i * 0.12) / 4, 0, 1) * math.pi)
				put(g.origin + HALL + V(math.cos(a) * 118, 34 + 6 * math.sin(i * 2), math.sin(a) * 118), 46, 0.4 * k, 0)
			end
		end
	end)
end

-- the great light of the cape comes over the edge, low, and finds his face
function SHOW.light(g: any, d: any)
	local seconds = math.clamp(tonumber(d.seconds) or 3, 0.5, 8)
	local from = g.origin + HALL + V(210, 96, 70)
	sound("cine.shimmer", g.origin + HALL + UP * 30, { volume = 1, pitch = 0.8, range = 500 })
	sound("cine.gong", g.origin + HALL + UP * 30, { volume = 0.6, pitch = 1.3, range = 500 })
	local glow: any = nil
	local last = -1
	run(g, seconds + 0.6, function(K, Film)
		local shafts, dust = {}, {}
		for i = 1, if K.low then 2 else 3 do
			shafts[i] = Film.band(K, WARM:Lerp(rgb(255, 255, 255), 0.2 * i)) -- art: the light itself
		end
		for i = 1, if K.low then 2 else 6 do
			dust[i] = Film.puff(K, WARM, 1, "glow")
		end
		local lamp = K.part(V(0.2, 0.2, 0.2), F(from), WARM, Enum.Material.SmoothPlastic, 1)
		glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness, glow.Shadows = WARM, 58, 0, false
		glow.Parent = lamp
		return function(t: number)
			local at = (middle(d.model) or (g.origin + HALL + UP * 12)) + UP * 4
			local k = math.clamp(t / 0.18, 0, 1) * math.clamp((seconds + 0.6 - t) / 0.6, 0, 1) * (0.94 + 0.06 * math.sin(t * 31))
			local way = (at - from).Unit
			for i, set in shafts do
				set(from, at + way * (70 - 14 * i), 58 - 14 * i, (0.16 + 0.12 * i) * k)
			end
			for i, set in dust do
				local u = (t * 0.35 + hash(i, 7)) % 1
				set(at + V((hash(i, 8) - 0.5) * 26, 10 * u - 4, (hash(i, 9) - 0.5) * 26), 9 + 8 * u, 0.5 * k * math.sin(u * math.pi), i)
			end
			glow.Brightness = 5 * k
			lamp.CFrame = F(at - way * 8 + UP * 4)
			if t - last > 0.6 and t < seconds then
				last = t
				pieces({ at = at, dir = UP, hue = WARM, tier = 4, floor = g.origin.Y + HALL.Y }, function(P, look)
					P.ring(look, V(at.X, g.origin.Y + HALL.Y, at.Z), 13)
				end)
			end
		end
	end)
end

-- something warm goes up round everybody who stands there
function SHOW.heal(g: any, d: any)
	local roots = {}
	for _, id in type(d.who) == "table" and d.who or {} do
		for _, p in Players:GetPlayers() do
			local r = p.UserId == id and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if r and #roots < 16 then
				table.insert(roots, r)
			end
		end
	end
	local mine = Players.LocalPlayer and Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	sound("cine.shimmer", if mine then mine.CFrame.Position else g.origin + HALL, { volume = 0.8, pitch = 1.1 })
	sound("bell.chime", if mine then mine.CFrame.Position else g.origin + HALL, { volume = 0.5, pitch = 1.5 })
	run(g, 2.2, function(K, Film)
		local list = {}
		for i, r in roots do
			-- (your own is whole; on a weak device the others get only its glow)
			local n = if r == mine then (if K.low then 4 else 9) elseif K.low then 1 else 4
			local q = { r = r, i = i, set = {} }
			for k = 1, n do
				q.set[k] = Film.puff(K, if k % 3 == 0 then WARM else MEDICINE, 1, if k == 1 then "glow" else "star")
			end
			list[i] = q
		end
		return function(t: number)
			for _, q in list do
				if q.r.Parent then
					local p = q.r.CFrame.Position
					for k, set in q.set do
						if k == 1 then
							set(p, 11 + 3 * t, 0.55 * math.sin(math.clamp(t / 2, 0, 1) * math.pi), 0)
						else
							local u = math.clamp((t - 0.12 * k) / 1.3, 0, 1)
							local a = k * 2.4 + t * 2.6
							set(p + V(math.cos(a) * 2.4, -2.6 + 7 * u, math.sin(a) * 2.4), 1.5, math.sin(u * math.pi), t * 3 + k)
						end
					end
				end
			end
		end
	end)
end

-- a small bell on a rope. They lift their heads, and trot after it, in a row, down the stair
function SHOW.bell(g: any, d: any)
	local pony = g.ponyAt and g.ponyAt.Position or (g.origin + STAIR)
	for k = 0, 5 do
		task.delay(k * 0.42, function()
			if g.folder.Parent then
				sound("bell.chime", pony + UP * 5, { volume = 0.9, pitch = 1.7 + 0.12 * (k % 2), range = 400 })
			end
		end)
	end
	g.ponyShake = os.clock() + 2.6
	local flock = {}
	for i, m in type(d.who) == "table" and d.who or {} do
		if typeof(m) == "Instance" and i <= 10 then
			local ok, from = pcall(function()
				return m:GetPivot()
			end)
			if ok then
				table.insert(flock, { m = m, from = from, late = 0.25 + i * 0.16, i = i })
			end
		end
	end
	run(g, 2.75, function()
		return function(t: number)
			for _, q in flock do
				local k = math.clamp((t - q.late) / 2, 0, 1)
				if q.m.Parent and k > 0 then
					local p0 = q.from.Position
					local gate = g.origin + V(STAIR.X + (q.i % 3 - 1) * 4, 0, STAIR.Z)
					gate = V(gate.X, p0.Y, gate.Z)
					local below = gate + V(0, -26, 60)
					local e = k * k * (3 - 2 * k)
					local p = if e < 0.7 then p0:Lerp(gate, e / 0.7) else gate:Lerp(below, (e - 0.7) / 0.3)
					local way = if e < 0.7 then gate - p0 else below - gate
					local flat = V(way.X, 0, way.Z)
					pcall(function()
						q.m:PivotTo(CFrame.lookAt(p, p + (if flat.Magnitude > 0.5 then flat else V(0, 0, 1))) * F(0, 1.1 * math.abs(math.sin(t * 9 + q.i)), 0))
					end)
				end
			end
		end
	end)
end

-- two hands of stone shut on him. He burns, and it makes no difference
function SHOW.hold(g: any, d: any)
	local seconds = math.clamp(tonumber(d.seconds) or 6, 1, 12)
	local at0 = middle(d.model) or (g.origin + HALL)
	sound("earth.quake", at0, { volume = 1, range = 500, pitch = 0.9 })
	sound("giant.fist", at0, { volume = 1, range = 500, pitch = 0.7 })
	sound("dragon.wail", at0, { volume = 0.9, range = 500, pitch = 1 })
	shake(0.6)
	pieces({ at = at0, dir = UP, hue = EMBER, tier = 5, floor = g.origin.Y + HALL.Y }, function(P, look)
		P.ring(look, V(at0.X, g.origin.Y + HALL.Y, at0.Z), 26)
		P.dust(look, V(at0.X, g.origin.Y + HALL.Y, at0.Z), 18, { n = if look.low then 6 else 16 })
	end)
	local next_ = 0.5
	run(g, seconds, function(K, Film)
		local fire = {}
		for i = 1, if K.low then 4 else 11 do
			fire[i] = Film.band(K, if i % 3 == 0 then rgb(255, 126, 44) else EMBER, 0.12) -- art: tongues of fire
		end
		return function(t: number)
			local at = middle(d.model) or at0
			for i, set in fire do
				local u = (t * 1.3 + hash(i, 21)) % 1
				local a = i * 2.4
				local foot = at + V(math.cos(a) * 7, -7 + 9 * u, math.sin(a) * 7)
				set(foot, foot + V(math.cos(a + 0.5) * 3, 6 + 5 * u, math.sin(a + 0.5) * 3), 3.4, 0.85 * math.sin(u * math.pi) * math.clamp((seconds - t) / 0.6, 0, 1))
			end
			if t > next_ then
				next_ = t + 1.15
				sound("earth.scrape", at, { volume = 0.7, range = 300, pitch = 0.7 + 0.1 * (next_ % 1) })
				shake(0.18)
				pieces({ at = at, dir = UP, hue = EMBER, tier = 4, floor = g.origin.Y + HALL.Y }, function(P, look)
					P.sparks(look, at + UP * 6, 10, { n = if look.low then 6 else 18, spread = 90 })
				end)
			end
		end
	end)
end

function Helps.show(g: any, d: any)
	local f = type(d) == "table" and SHOW[d.id]
	if f then
		local ok, why = pcall(f, g, d)
		if not ok then
			warn("[JejuHelps] " .. tostring(d.id) .. ": " .. tostring(why))
		end
	end
end

function Helps.step(g: any)
	for i = #(g.helps or {}), 1, -1 do
		local h = g.helps[i]
		local t = os.clock() - h.t0
		local ok = pcall(h.f, math.min(t, h.long))
		if t >= h.long or not ok then
			table.remove(g.helps, i)
			for _, p in h.own do
				p:Destroy()
			end
		end
	end
end

function Helps.clear(g: any)
	for _, h in g.helps or {} do
		for _, p in h.own do
			pcall(p.Destroy, p)
		end
	end
	g.helps = nil
end

return Helps
