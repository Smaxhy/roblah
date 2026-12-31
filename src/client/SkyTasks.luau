--[[
	THE UPPER ROAD'S WORK, AS YOU SEE IT (BitLeveling, client; beside SkyDeeds, which draws the rest). The server keeps what
	is true (HunterLive/SkyTasks, SkyGuard):

		gust    the wind over Split Needle: long white breaths over the ground, a soft blue tongue behind every fir where it
		        is still, a ring in the next mark
		pick    the dock stamp and three boxes of slips, each with its marks over it
		posts   the firs round Snowquill that still hold: a blue ring each

		Tasks.install(tools)     tools: SkyDeeds' own hands (make, set, ring, sound, ...)
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Hunter = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
local Tasks: any = { TELL = {} }
local V, A = Vector3.new, CFrame.Angles
local sin, cos, pi, min, max = math.sin, math.cos, math.pi, math.min, math.max
local rgb = Color3.fromRGB
local STILL, SNOW, BLUE, WARM = rgb(116, 196, 255), rgb(240, 250, 255), rgb(96, 176, 255), rgb(255, 214, 110) -- art: still air, snow, a ring, what is right

local T: any = nil
local function shared(name: string): any
	return require(Hunter:WaitForChild(name)) :: any
end
local function gone(p: any)
	if p then
		p.CFrame = T.GONE
	end
end

function Tasks.install(tools: any)
	T = tools
	local SHOW, STEP = T.SHOW, T.STEP

	-- ── the wind ──
	function SHOW.gust(d: any)
		local st = T.start("gust")
		st.marks = {}
		for i, m in d.marks or {} do
			st.marks[i] = T.v3(m)
		end
		st.k, st.phase, st.left, st.since = tonumber(d.k) or 1, d.phase, tonumber(d.left) or 1, st.t
		local w = d.wind or { 1, 0 }
		st.wind = V(tonumber(w[1]) or 1, 0, tonumber(w[2]) or 0).Unit
		local I = shared("SkyLand").BY[d.isle]
		if not I then
			return
		end
		st.mid, st.r = shared("SkyLand").world(I.x, I.y, I.z), I.r
		if d.phase == "tell" then
			T.sound("wind.suck", st.mid, { volume = 1.2, pitch = 0.8 })
		elseif d.phase == "blow" then
			T.sound("wind.big", st.mid, { volume = 1.5, pitch = 1 })
			T.sound("wind.burst", st.mid, { volume = 1, pitch = 0.8 })
			pcall(function()
				T.client("CombatFx").shake(0.18)
			end)
		end
		if st.ready then
			return
		end
		st.ready = true
		task.spawn(function()
			local Look, Land = shared("SkyLook"), shared("SkyLand")
			st.lees, st.breath = {}, {}
			st.ring = T.make(st, Look.ring(BLUE, 8), true)
			st.beam = T.make(st, Look.beam(BLUE, 1.6, 44), true)
			if st.beam then
				st.beam.Transparency = 0.6
			end
			for _, t in Land.things(d.isle) do
				local wide, long = if t.k == "rimepine" then 9.2 elseif t.k == "icewall" then 34 else 0, if t.k == "icewall" then 30 else 25
				if wide > 0 then
					local p = T.make(st, Look.lee(STILL), true)
					if T.now() ~= st then
						return
					end
					if p then
						-- (from the foot of the fir, the way the wind goes)
						local at = Land.world(I.x + t.x, I.y + 0.35, I.z + t.z)
						local back = -st.wind
						local full = p:GetAttribute("Full")
						p.Size = V(full.X * (wide * t.s), 0.05, full.Z * long * t.s)
						p.CFrame = CFrame.fromMatrix(at + st.wind * (long * t.s / 2), V(0, 1, 0):Cross(back), V(0, 1, 0), back)
						table.insert(st.lees, p)
					end
				end
			end
			for i = 1, 26 do
				local p = T.make(st, Look.gust(SNOW), true)
				if T.now() ~= st then
					return
				end
				if p then
					st.breath[i] = p
				end
			end
		end)
	end
	function STEP.gust(st: any, now: number, _dt: number)
		if not st.breath then
			return
		end
		local t = st.t - st.since
		-- (how hard it blows, 0 to 1: a little always, then it draws in, then all of it)
		local want = if st.phase == "blow" then 1 elseif st.phase == "tell" then 0.35 else 0.12
		st.force = (st.force or 0) + (want - (st.force or 0)) * 0.12
		local f = st.force
		local side = V(-st.wind.Z, 0, st.wind.X)
		local span = st.r * 2.3
		st.run = (st.run or 0) + _dt * (22 + 190 * f)
		for i, p in st.breath do
			local a, b = (i * 0.618) % 1, (i * 0.377) % 1
			local along = (st.run * (0.8 + 0.4 * b) + a * span) % span - span / 2
			local off = (((i * 0.791) % 1) - 0.5) * st.r * 1.9
			local at = st.mid + st.wind * along + side * (off + 4 * sin(now * 1.3 + i)) + V(0, 1.6 + 13 * b + 1.4 * sin(now * 2 + i * 2), 0)
			local full = p:GetAttribute("Full")
			p.Size = V(full.X * (0.9 + 1.6 * f), full.Y, full.Z * (7 + 34 * f))
			p.CFrame = CFrame.fromMatrix(at, V(0, 1, 0):Cross(-st.wind), V(0, 1, 0), -st.wind)
			p.Transparency = 0.82 - 0.5 * f + (if i % 2 == 0 and f < 0.2 then 0.2 else 0)
		end
		local bright = if st.phase == "calm" then 0.78 else 0.42 + 0.1 * sin(now * 9)
		for _, p in st.lees do
			p.Transparency = bright
		end
		local m = st.marks[st.k]
		if m then
			T.set(st.ring, CFrame.new(m + V(0, 0.55, 0)) * A(0, now * 0.8, 0), 1 + 0.05 * sin(now * 5))
			T.set(st.beam, CFrame.new(m))
		else
			gone(st.ring)
			gone(st.beam)
		end
		return t
	end
	function Tasks.TELL.took(d: any, at: Vector3?)
		local to = T.v3(d.to)
		if at then
			T.sound("wind.burst", at, { volume = 1.3, pitch = 1.1 })
			T.ring(at, SNOW, 14)
		end
		if to then
			T.ring(to, STILL, 16)
		end
	end
	function Tasks.TELL.read(d: any, at: Vector3?)
		if at then
			T.sound("holy.ding", at, { volume = 0.9, pitch = 0.9 + 0.1 * (tonumber(d.n) or 1) })
			T.ring(at, STILL, 18)
		end
	end

	-- ── the slips ──
	function SHOW.pick(d: any)
		local st = T.start("pick")
		local function read(q: any): any
			return { at = T.v3(q.at), marks = q.marks or {} }
		end
		st.stamp, st.slips, st.seen = read(d.stamp or {}), {}, d.seen == true
		for i, q in d.slips or {} do
			st.slips[i] = read(q)
		end
		if d.wrong then
			local q = st.slips[tonumber(d.wrong) or 0]
			st.shake, st.shakeAt = tonumber(d.wrong), st.t
			if q and q.at then
				T.sound("metal.clang", q.at, { volume = 0.8, pitch = 0.6 })
			end
		elseif d.open then
			local q = st.slips[tonumber(d.open) or 0]
			st.open, st.openAt = tonumber(d.open), st.t
			if q and q.at then
				T.sound("holy.ding", q.at, { volume = 1.2 })
				T.ring(q.at, WARM, 20)
			end
		end
		st.dealt = st.t
		if st.ready then
			return
		end
		st.ready = true
		task.spawn(function()
			local Look = shared("SkyLook")
			st.post = T.make(st, Look.stamp())
			st.box, st.mark = {}, {}
			for i = 1, 3 do
				st.box[i] = T.make(st, Look.slipbox())
			end
			-- (each of the four places has two marks: all four kinds wait there, and two of them show)
			for i = 1, 4 do
				st.mark[i] = {}
				for k = 1, Look.MARKS do
					local p = T.make(st, Look.mark(k), true)
					if T.now() ~= st then
						return
					end
					gone(p)
					st.mark[i][k] = p
				end
			end
			st.all = true
		end)
	end
	local function face(at: Vector3, high: number): CFrame
		local cam = Workspace.CurrentCamera
		local eye = if cam then cam.CFrame.Position else at + V(0, 0, 10)
		return CFrame.new(at + V(0, high, 0)) * A(0, T.yawTo(at, eye), 0)
	end
	function STEP.pick(st: any, now: number, _dt: number)
		local mid = st.slips[2] and st.slips[2].at
		if not st.all or not mid or not st.stamp.at then
			return
		end
		local back = CFrame.new(st.stamp.at) * A(0, T.yawTo(st.stamp.at, V(0, 0, 0) + mid), 0)
		T.set(st.post, back)
		local function marks(i: number, q: any, cf: CFrame, s: number, apart: number)
			for k, p in st.mark[i] do
				local n = table.find(q.marks, k)
				if n and p then
					T.set(p, cf * CFrame.new((if n == 1 then -apart else apart), 0, 0), s)
				else
					gone(p)
				end
			end
		end
		marks(4, st.stamp, back * CFrame.new(0, 5.8, -0.6), 0.92, 1.5)
		for i, q in st.slips do
			local shake = if st.shake == i and st.t - st.shakeAt < 0.6 then 0.4 * sin(st.t * 60) * (1 - (st.t - st.shakeAt) / 0.6) else 0
			local up = if st.open == i then min(1, (st.t - st.openAt) / 0.5) else 0
			T.set(st.box[i], CFrame.new(q.at) * A(0, T.yawTo(q.at, st.stamp.at) + shake * 0.4, 0))
			local pop = min(1, (st.t - st.dealt) / 0.35)
			marks(i, q, face(q.at, 5.8 + 0.25 * sin(now * 2 + i) + 1.6 * up), (0.8 + 0.35 * up) * pop, 1.45)
		end
	end
end

-- ── the firs round Snowquill ──
local posts: any = nil
local function dropPosts()
	for _, q in posts or {} do
		if q.p then
			q.p:Destroy()
		end
	end
	posts = nil
end
function Tasks.guard(d: any)
	if type(d.posts) == "table" then
		if not posts then
			posts = {}
			task.spawn(function()
				local mine = posts
				local World, Look = T.client("SkyWorld"), shared("SkyLook")
				for i, q in d.posts do
					local p = World and World.sign(Look.ring(STILL, 9))
					if posts ~= mine then
						if p then
							p:Destroy()
						end
						return
					end
					if p then
						p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = "SkyDeed", true, false, false, false
						p.Parent = Workspace
					end
					mine[i] = { p = p, at = T.v3(q.at), used = q.used == true }
				end
			end)
			return
		end
		for i, q in d.posts do
			local m = posts[i]
			if m and q.used and not m.used and m.at then
				-- (all its snow comes down)
				pcall(function()
					T.client("CombatFx").puff("mist", m.at + V(0, 14, 0), 8, SNOW, 5)
				end)
				T.sound("frost.shatter", m.at, { volume = 1.2, pitch = 0.8 })
				T.ring(m.at, SNOW, 26)
			end
			if m then
				m.used = q.used == true
			end
		end
	elseif d.gone or d.come then
		dropPosts()
	end
end
function Tasks.step(now: number, _dt: number)
	for i, q in posts or {} do
		if q.p and q.at then
			q.p.Transparency = if q.used then 1 else 0.25
			local s = 1 + 0.06 * sin(now * 3 + i)
			q.p.Size = (q.p:GetAttribute("Full") or q.p.Size) * s
			q.p.CFrame = CFrame.new(q.at + V(0, 0.5, 0)) * A(0, now * 0.6, 0) * CFrame.new((q.p:GetAttribute("Mid") or Vector3.zero) * s)
		end
	end
end
-- (for tests)
function Tasks.posts(): any
	return posts
end
local _ = { cos, pi, max }

return Tasks
