--[[
	KESSA'S ROUND, AS YOU SEE IT (BitLeveling, client; beside SkyDeeds and SkyTasks). The server keeps what is true
	(HunterLive/SkyEarly):

		gather   nine loose flags in the air, each with a ring of light round it
		race     the rings: the next one is gold and stands still for you, the ones after it are thin and blue
		wakes    the big old one gets up: moss flies, the ground shakes
		stair    a film: from the first post a line of light runs up, region after region, to where somebody works

		Early.install(tools, Tasks)       tools: SkyDeeds' own hands; Tasks.TELL is the list of what is heard
		Early.film(Film, tool)            SkyFilm's
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Hunter = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
local Early: any = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi
local UP = V(0, 1, 0)
local rgb = Color3.fromRGB
local BLUE, GOLD, WHITE = rgb(96, 178, 255), rgb(255, 206, 104), rgb(236, 246, 255) -- art: a ring, the next one, light
local CLOTH = { rgb(236, 92, 88), rgb(255, 186, 84), rgb(96, 178, 255), rgb(246, 246, 240), rgb(112, 204, 150) } -- art: five kinds of flag
local function shared(name: string): any
	return require(Hunter:WaitForChild(name)) :: any
end

function Early.install(T: any, Tasks: any)
	local SHOW, STEP, TELL = T.SHOW, T.STEP, Tasks.TELL
	local function list(d: any): { Vector3 }
		local out = {}
		for i, q in d.spots or {} do
			out[i] = T.v3(q)
		end
		return out
	end
	local function gone(p: any)
		if p then
			p.CFrame = T.GONE
		end
	end
	local function burst(at: Vector3, c: Color3, r: number)
		T.ring(at, c, r)
		pcall(function()
			T.client("CombatFx").flash(at, c, 5)
		end)
	end

	-- ── flags ──
	function SHOW.gather(d: any)
		local st = T.start("gather")
		st.spots, st.left = list(d), d.left or {}
		if st.ready then
			return
		end
		st.ready = true
		st.flags, st.rings = {}, {}
		task.spawn(function()
			local Look = shared("SkyLook")
			for i in st.spots do
				local p = T.make(st, Look.flag(CLOTH[(i - 1) % #CLOTH + 1]))
				local r = T.make(st, Look.ring(CLOTH[(i - 1) % #CLOTH + 1], 7), true)
				if T.now() ~= st then
					return
				end
				st.flags[i], st.rings[i] = p, r
			end
		end)
	end
	function STEP.gather(st: any, now: number)
		for i, at in st.spots do
			local p, r = st.flags[i], st.rings[i]
			if not st.left[i] then
				gone(p)
				gone(r)
				continue
			end
			local a = now * 0.7 + i
			T.set(p, F(at + V(cos(a) * 1.6, sin(now * 1.9 + i) * 0.9, sin(a) * 1.6)) * A(0.12 * sin(now * 2.6 + i), -a, 0.2 * sin(now * 3.3 + i * 2)), 1.25)
			if r then
				T.set(r, F(at) * A(pi / 2, 0, now * 0.8 + i), 1 + 0.04 * sin(now * 4 + i))
				r.Transparency = 0.35
			end
		end
	end
	TELL.flag = function(d: any, at: Vector3?)
		local st = T.now()
		if st and st.kind == "gather" and st.left then
			st.left[tonumber(d.i) or 0] = false
		end
		if at then
			T.sound("wind.burst", at, { volume = 0.8, pitch = 1.6 })
			T.sound("holy.ding", nil, { volume = 0.8, pitch = 0.8 + 0.08 * (tonumber(d.n) or 1) })
			burst(at, CLOTH[((tonumber(d.i) or 1) - 1) % #CLOTH + 1], 12)
		end
	end

	-- ── rings ──
	function SHOW.race(d: any)
		local st = T.start("race")
		st.spots, st.k = list(d), tonumber(d.k) or 1
		st.t0 = if tonumber(d.took) then os.clock() - d.took else nil
		if st.ready then
			return
		end
		st.ready = true
		st.rings = {}
		task.spawn(function()
			local Look = shared("SkyLook")
			-- (never more than four of them in the picture: they are handed on)
			for i = 1, 4 do
				local p = T.make(st, Look.ring(if i == 1 then GOLD else BLUE, 11), true)
				if T.now() ~= st then
					return
				end
				st.rings[i] = p
			end
			st.beam = T.make(st, Look.beam(GOLD, 1.4, 60), true)
			if st.beam then
				st.beam.Transparency = 0.6
			end
		end)
	end
	function STEP.race(st: any, now: number)
		for i, p in st.rings do
			local n = st.k + i - 1
			local at, before = st.spots[n], st.spots[n - 1]
			if p and at then
				local to = st.spots[n + 1] or at + (if before then at - before else V(1, 0, 0))
				local way = V(to.X, 0, to.Z) - V((before or at).X, 0, (before or at).Z)
				way = if way.Magnitude > 0.1 then way.Unit else V(1, 0, 0)
				-- (it stands upright and faces the way through; the last one is the biggest)
				local cf = CFrame.fromMatrix(at, way:Cross(UP).Unit, way, UP) * A(0, now * (if i == 1 then 1.4 else 0.5), 0)
				T.set(p, cf, (if n == #st.spots then 1.3 else 1) * (1 + (if i == 1 then 0.05 * sin(now * 6) else 0)))
				p.Transparency = if i == 1 then 0 else 0.3 + 0.18 * i
			else
				gone(p)
			end
		end
		local at = st.spots[st.k]
		if at then
			T.set(st.beam, F(at - UP * 12))
		else
			gone(st.beam)
		end
	end
	TELL.ring1 = function(d: any, at: Vector3?)
		if at then
			local last = d.n == d.need
			T.sound(if last then "bell.ring" else "holy.ding", if last then at else nil, { volume = if last then 1.5 else 0.9, pitch = if last then 0.8 else 0.75 + 0.06 * (tonumber(d.n) or 1) })
			burst(at, if last then GOLD else BLUE, if last then 34 else 14)
		end
	end

	-- ── the big old one ──
	TELL.wakes = function(_: any, at: Vector3?)
		if at then
			T.sound("earth.rumble", at, { volume = 1.5, pitch = 0.8 })
			T.sound("beast.growl", at, { volume = 1.3, pitch = 0.75 })
			T.ring(at, rgb(132, 196, 110), 30) -- art: moss
			pcall(function()
				local Fx = T.client("CombatFx")
				Fx.shake(0.5)
				Fx.dust(at, 7, 26)
			end)
		end
	end
end

-- ── the look up from the first post ───────────────────────────────────────────
function Early.film(Film: any, tool: any)
	local client, clamp01, smooth = tool.client, tool.clamp01, tool.smooth
	Film.STAIR = 10
	function Film.stair(P: any, S: any, _d: any, api: any): boolean
		local X = client("SaltwindFilm")
		local K = X and X.tools.stage(P, S, api, BLUE)
		if not (K and S.char and S.root) then
			return false
		end
		local Land = shared("SkyLand")
		local post = Land.BY.I09
		local from = Land.world(post.x, post.y + 5, post.z)
		-- (the hubs, one over the other: that is the way the light goes)
		local way = { from }
		for _, id in Land.ORDER do
			local I = Land.BY[Land.REGIONS[id].hub]
			table.insert(way, Land.world(I.x, I.y + 16, I.z))
		end
		local top = way[#way]
		K.look(top, from.Y)
		local C1, C2 = 2.4, 8

		-- the light: a knot of it that runs, and what it leaves behind it
		local World, Look = client("SkyWorld"), shared("SkyLook")
		local lines, knots = {}, {}
		for i = 1, #way - 1 do
			pcall(function()
				local p = World.sign(Look.ray(WHITE))
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
				p.CFrame = F(0, -900, 0)
				p.Parent = S.folder
				lines[i] = p
			end)
			knots[i] = K.egg(V(14, 14, 14), F(0, -900, 0), GOLD, Enum.Material.Neon)
		end
		local LEG = (C2 - 1.2) / (#way - 1)
		K.every(function(t: number)
			for i, p in lines do
				local k = clamp01((t - 0.9 - (i - 1) * LEG) / LEG)
				if k > 0 then
					local a, b = way[i], way[i]:Lerp(way[i + 1], smooth(k))
					local long = math.max(1, (b - a).Magnitude)
					local full = p:GetAttribute("Full")
					local wide = 5 + 1.6 * i
					p.Size = V(full.X * wide, full.Y * wide, long)
					p.CFrame = CFrame.lookAt(a, b) * F(0, 0, -long / 2)
					p.Transparency = 0.25
				else
					p.CFrame = F(0, -900, 0)
				end
				-- (each region answers when the light is there)
				local on = clamp01((t - 0.9 - i * LEG) / 0.4)
				if on > 0 and i < #way then
					local s = 14 + 12 * on + 3 * sin(t * 5 + i)
					knots[i].Size = V(s, s, s)
					knots[i].CFrame = F(way[i + 1])
					knots[i].Transparency = 0.15
				end
			end
		end)
		for i = 1, #way - 1 do
			P:at(0.9 + i * LEG, function()
				api.sound("bell.chime", nil, { volume = 0.9, pitch = 0.6 + 0.1 * i })
			end)
		end

		-- 1. low by the post, with your own back in it
		local here = S.me
		local ahead = ((top - here) * V(1, 0, 1)).Unit
		local right = ahead:Cross(UP).Unit
		P:shot(C1, function(k: number)
			local u = smooth(k)
			return here - ahead * (9 + 2 * u) + right * (4 - 1.5 * u) + UP * (1.6 + 1.2 * u), here + ahead * 60 + UP * (10 + 26 * u)
		end, { ease = "linear", fov = { 58, 64 }, collide = false })
		-- 2. up with it: over the clouds, from stair to stair, till the top one is in the middle
		P:shot(C2 - C1, function(k: number)
			local u = smooth(k)
			local at = way[1]:Lerp(top, u * 0.36) - ahead * (60 + 240 * u) + right * (40 + 160 * u) + UP * (30 + 330 * u)
			return at, way[2]:Lerp(top, clamp01(0.18 + u * 0.82))
		end, { ease = "linear", fov = { 60, 52 }, collide = false })
		-- 3. and back behind you
		P:shot(Film.STAIR - C2, function(k: number)
			local u = smooth(k)
			return here - ahead * (15 - u) + right * 3 + UP * (6.5 - 0.5 * u), here + ahead * 80 + UP * (30 - 12 * u)
		end, { ease = "linear", fov = { 60, 64 }, collide = false })
		P:at(C2 - 1.4, function()
			api.card(P.words)
		end)
		P.handBack = { face = here + ahead * 100 }
		return true
	end
end

return Early
