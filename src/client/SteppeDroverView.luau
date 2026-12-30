--[[
	THE EDGE, SEEN (BitLeveling, client): what the Last Drover's moves look like, and what his rock does.
	server/HunterLive/SteppeDrover says what comes; Hunter/SteppeRules.DROVER has the numbers, Hunter/SteppeEdge the shapes.

	The herd that is long gone is made of light: it comes up over the rim, runs across and leaps off on the other side.
	A slab that will fall glows and shakes, goes down, and comes up again when it is over.

		View.step(now, dt, eye)     each picture, while you are on the steppe
		View.fx(d)                  the server's word (client/SteppeWorld.fx: { fx = "steppe", drover = d })
		View.herd(o)                some of them run (also for client/SteppeEdgeScenes): { mid, dir, lanes = { { off, width } }, length, after, run, rows?, up? }
		View.away()                 all of it gone
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
local Land = require(Shared:WaitForChild("SteppeLand")) :: any
local R = (require(Shared:WaitForChild("SteppeRules")) :: any).DROVER

local View: any = { state = {} }
View.FAR = 900 -- studs from the eye: further off nothing of it is drawn
View.MOST = 30 -- horses at once (half of it on a weak device)
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local GHOST, AMBER, DUST, WHITE = rgb(130, 192, 255), rgb(255, 190, 100), rgb(196, 170, 140), Color3.new(1, 1, 1) -- art: the lost herd's light, the bell's, dust at dusk
local N = Land.EDGE
local mid = Land.ORIGIN + V(N.x, N.y, N.z)
View.mid = mid

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function sound(name: string, at: any, o: any?)
	pcall(function()
		client("WorldSfx").play(name, at, o or {})
	end)
end
local function fx(name: string, ...: any)
	local args = { ... }
	pcall(function()
		client("CombatFx")[name](table.unpack(args))
	end)
end
local function v3(t: any): Vector3?
	return if type(t) == "table" and tonumber(t[1]) and tonumber(t[2]) and tonumber(t[3]) then V(t[1], t[2], t[3]) else nil
end
local function weak(): boolean
	local W = client("SteppeWorld")
	return W ~= nil and W.low ~= nil and W.low()
end
local function later(t: number, f: () -> ())
	task.delay(math.max(0, t), function()
		if View.state.on then
			pcall(f)
		end
	end)
end
local function folder(): any
	local f = View.state.folder
	if not f or not f.Parent then
		f = Instance.new("Folder")
		f.Name = "SteppeEdge"
		f.Parent = Workspace
		View.state.folder = f
	end
	return f
end
local function shape(kind: string, s: number?): (any, Vector3)
	local W = client("SteppeWorld")
	local from = W and W.ready and W.ready(kind)
	if not from then
		return nil, Vector3.zero
	end
	local p = from:Clone()
	local k = s or 1
	p.Size = from.Size * k
	p.CastShadow = false
	p.Parent = folder()
	return p, (from:GetAttribute("Mid") or Vector3.zero) * k
end

-- ── the herd ──────────────────────────────────────────────────────────────────
local herds: { any } = {}
function View.herd(o: any): any
	local dir, side = o.dir, V(-o.dir.Z, 0, o.dir.X)
	local h: any = { t0 = os.clock(), o = o, list = {}, parts = {} }
	local spots = {}
	local rows = o.rows or 3
	for _, l in o.lanes do
		local n = math.max(1, math.floor(l[2] / 13.5 + 0.35))
		for c = 1, n do
			for r = 0, rows - 1 do
				table.insert(spots, { off = l[1] + (c - (n + 1) / 2) * (l[2] / n), back = r * 17 + math.random() * 6, r = r })
			end
		end
	end
	-- (the first row is always whole; the others get fewer when there are too many)
	table.sort(spots, function(a, b)
		return a.r < b.r
	end)
	local most = if weak() then View.MOST / 2 else View.MOST
	for i, q in spots do
		if i > most then
			break
		end
		local s = 0.62 + math.random() * 0.16
		local p, m = shape("ghost" .. (if i % 5 == 0 then 1 elseif i % 2 == 0 then 2 else 4), s)
		if p then
			p.Transparency = 1
			table.insert(h.list, { p = p, mid = m, off = q.off, back = q.back, at = math.random() * 6.28, up = 1 + math.random() * 0.5 })
			table.insert(h.parts, p)
		end
	end
	for _, g in o.gaps or {} do
		for k = -1, 1, 2 do
			local p, m = shape("lightgap")
			if p then
				p.CFrame = CFrame.lookAt(o.mid + side * g + dir * (k * 50) + V(0, 0.35, 0), o.mid + side * g + dir * (k * 50 + 10) + V(0, 0.35, 0)) * F(m)
				h.glow = h.glow or {}
				table.insert(h.glow, p)
				table.insert(h.parts, p)
			end
		end
	end
	table.insert(herds, h)
	return h
end
local function stepHerds(now: number, eye: Vector3)
	for i = #herds, 1, -1 do
		local h = herds[i]
		local o = h.o
		local t = now - h.t0
		local side = V(-o.dir.Z, 0, o.dir.X)
		local gone = (t - o.after) * o.run
		local done = gone > o.length + 110
		if done or t > 20 then
			for _, p in h.parts do
				p:Destroy()
			end
			table.remove(herds, i)
			continue
		end
		-- (before they run they stand up out of the air at the rim and paw)
		local born = math.clamp((t - o.after * 0.35) / (o.after * 0.5), 0, 1)
		for _, q in h.list do
			local far = math.max(-q.back, gone - q.back)
			local at = o.mid + side * q.off + o.dir * (far - o.length / 2)
			local phase = t * 9 * q.up + q.at
			local run = if gone > 0 then 1 else 0
			local y = math.abs(math.sin(phase)) * (0.5 + 1.6 * run)
			-- (over the far rim they leap, and are gone below)
			local past = math.max(0, far - o.length + 14)
			y += past * 0.35 - past * past * 0.011
			local pitch = math.sin(phase * 2) * 0.1 * (0.4 + run) - math.clamp(past * 0.012, 0, 0.7)
			q.p.CFrame = CFrame.lookAt(at + V(0, y + (o.up or 0), 0), at + V(0, y + (o.up or 0), 0) + o.dir) * A(pitch, 0, math.sin(phase) * 0.05) * F(q.mid)
			-- (one that comes right past your eyes is seen through)
			local near = math.clamp(((eye - at).Magnitude - 9) / 26, 0.22, 1)
			q.p.Transparency = 1 - (0.78 * born * near * (1 - math.clamp(past / 60, 0, 1)))
			if run == 1 and past == 0 and now > (q.puff or 0) then
				q.puff = now + 0.24 + math.random() * 0.1
				if q.back < 10 then
					fx("dust", at + V(0, 0.6, 0), 3.2, 3, DUST)
				end
			end
		end
		for _, p in h.glow or {} do
			p.Transparency = math.clamp(0.12 + 0.3 * math.sin(t * 7) ^ 2 + (if gone > o.length * 0.8 then (gone - o.length * 0.8) / 40 else 0), 0, 1)
		end
	end
end

-- ── ropes, that fall round you ────────────────────────────────────────────────
local ropes: { any } = {}
local function rope(at: Vector3, after: number)
	local p, m = shape("noose")
	if p then
		p.CFrame = F(at + V(0, 70, 0))
		table.insert(ropes, { p = p, at = at, mid = m, size = p.Size, t0 = os.clock(), after = after })
	end
	later(after, function()
		sound("move.whoosh", at, { volume = 0.9, pitch = 1.3 })
		sound("wood.smack", at, { volume = 0.8 })
		fx("dust", at, 3, 8, DUST)
	end)
end
local function stepRopes(now: number)
	for i = #ropes, 1, -1 do
		local q = ropes[i]
		local t = now - q.t0
		if t > q.after + 0.45 then
			q.p:Destroy()
			table.remove(ropes, i)
			continue
		end
		-- (it turns over you, comes down, and pulls shut)
		local k = math.clamp(t / q.after, 0, 1)
		local s = if t < q.after then 0.75 + 0.25 * k else math.max(0.08, 1 - (t - q.after) / 0.3)
		q.p.Size = V(q.size.X * s, q.size.Y, q.size.Z * s)
		q.p.CFrame = F(q.at + V(0, 34 * (1 - k * k) + 0.2, 0)) * A(math.sin(t * 5) * 0.25 * (1 - k), t * 6, math.cos(t * 5) * 0.25 * (1 - k)) * F(q.mid * V(s, 1, s))
	end
end

-- ── the slabs: by their models' own word, so whoever comes late sees it too ──
local slabs: { any } = {}
local function findSlabs()
	local W = client("SteppeWorld")
	local G = W and W.parts and W.parts()
	if not G or not G.fits then
		slabs = {}
		return
	end
	for host, p in G.fits do
		if host:GetAttribute("SteppeShape") == "plateslab" and host.Parent then
			local k = host.Parent:GetAttribute("SlabOf")
			if k and (not slabs[k] or slabs[k].part ~= p) then
				local a = (k - 1) * math.pi * 2 / N.n
				slabs[k] = { part = p, model = host.Parent, cf = p.CFrame, pivot = F(mid + V(math.sin(a), 0, -math.cos(a)) * 92), a = a, y = 0, state = nil, t0 = os.clock() }
			end
		end
	end
end
local function stepSlabs(now: number)
	if now > (View.state.look or 0) then
		View.state.look = now + 1
		pcall(findSlabs)
	end
	for k, q in slabs do
		if not q.part.Parent or not q.model.Parent then
			slabs[k] = nil
			continue
		end
		local state = q.model:GetAttribute("Slab")
		if state ~= q.state then
			q.was, q.state, q.t0 = q.state, state, now
			local at = q.pivot.Position
			if state == "crack" then
				sound("earth.crack", at, { volume = 1.6 })
				sound("earth.rumble", at, { volume = 1 })
			elseif state == "down" then
				sound("boss.crash", at, { volume = 1.5 })
				sound("earth.burst", at, { volume = 1.2 })
				for i = 0, 5 do
					local a = q.a + (i / 5 - 0.5) * 0.7
					fx("dust", mid + V(math.sin(a), 0, -math.cos(a)) * (N.inner + 2), 5, 7, DUST)
				end
			elseif q.was == "down" then
				sound("earth.scrape", at, { volume = 1.2 })
			end
		end
		local t = now - q.t0
		if state == "crack" then
			local s = 0.18 + 0.2 * math.min(1, t / R.fall.after)
			q.part.Color = WHITE:Lerp(rgb(255, 150, 60), 0.45 + 0.4 * math.sin(t * 9) ^ 2) -- art: a slab that will fall
			q.part.CFrame = F((math.noise(now * 9, k) * s), -0.2 + math.noise(now * 11, k + 9) * s, math.noise(now * 8, k + 5) * s) * q.cf
			if now > (q.puff or 0) then
				q.puff = now + 0.2
				local r = N.inner + math.random() * 50
				local a = q.a + (math.random() - 0.5) * 0.7
				fx("sparks", mid + V(math.sin(a) * r, 0.5, -math.cos(a) * r), AMBER, 3, V(0, 1, 0))
			end
		elseif state == "down" then
			if not q.away then
				local y = -46 * t * t
				local over = A(0, -q.a, 0) * A(-math.min(1.1, t * t * 0.55), 0, 0) * A(0, q.a, 0)
				q.part.CFrame = q.pivot * F(0, y, 0) * over * q.pivot:Inverse() * q.cf
				if y < -500 then
					q.away = true
					q.part.Transparency = 1
				end
			end
		elseif q.was == "down" or q.away then
			-- (it comes up again, slower)
			q.away = nil
			q.part.Transparency = 0
			local u = math.clamp(t / 1.6, 0, 1)
			q.part.CFrame = F(0, -120 * (1 - u) ^ 3, 0) * q.cf
			q.part.Color = WHITE
			if u >= 1 then
				q.was = nil
				q.part.CFrame = q.cf
			end
		elseif q.was == "crack" then
			q.was = nil
			q.part.Color = WHITE
			q.part.CFrame = q.cf
		end
	end
end

-- ── he himself: dust under three horses while he runs ─────────────────────────
local boss: any = nil
local act: any = nil
local function findBoss(): any
	if boss and boss.Parent and boss.PrimaryPart then
		return boss
	end
	boss = nil
	pcall(function()
		local live = Workspace:FindFirstChild("BitLevelingLive")
		local npcs = live and live:FindFirstChild("LiveNPCs")
		for _, m in if npcs then npcs:GetChildren() else {} do
			if m:GetAttribute("Boss") and m:GetAttribute("BossName") == R.name and m.PrimaryPart then
				boss = m
				break
			end
		end
	end)
	return boss
end
local function stepRun(now: number)
	if not act then
		return
	end
	if now > act.till then
		act = nil
		return
	end
	if now < act.from or now < (act.next or 0) then
		return
	end
	act.next = now + 0.07
	local b = findBoss()
	if b then
		local at = b.PrimaryPart.Position
		local back = b.PrimaryPart.CFrame.LookVector * -6
		local side = b.PrimaryPart.CFrame.RightVector * ((math.random() - 0.5) * 14)
		fx("dust", V(at.X, mid.Y + 0.6, at.Z) + V(back.X, 0, back.Z) + V(side.X, 0, side.Z), 4.6, 4, DUST)
		if now > (act.step or 0) then
			act.step = now + 0.26
			sound("step.giant", at, { volume = 1.1, pitch = 1.35 })
		end
	end
end

function View.fx(d: any)
	if type(d) ~= "table" then
		return
	end
	View.state.on = true
	local now = os.clock()
	local at = v3(d.at) or v3(d.from)
	local after = tonumber(d.after) or 1.5
	if d.come then
		sound("bell.ring", mid + V(0, 22, 0), { volume = 1.8, pitch = 0.62 })
	elseif d.gone then
		act, boss = nil, nil
		for _, h in herds do
			h.o.length = math.min(h.o.length, 40)
		end
		if d.won then
			-- (they run free: over the rock, over the rim and up)
			later((tonumber(d.after) or 4) - 0.2, function()
				sound("steps.march", mid, { volume = 1.2, pitch = 1.4 })
				View.herd({ mid = mid, dir = V(1, 0, 0), lanes = { { 0, 90 } }, length = N.outer * 2, after = 0.6, run = 90, rows = 3 })
			end)
		elseif at then
			sound("wind.big", at, { volume = 1.1 })
			fx("dust", at, 6, 14, DUST)
		end
	elseif d.shut and at then
		-- (that hurt him: he throws the cloak round himself and comes on)
		sound("shield.bang", at, { volume = 1.2, pitch = 0.7 })
		fx("sparks", at + V(0, 6, 0), GHOST, 10, V(0, 1, 0))
		fx("dust", V(at.X, mid.Y, at.Z), 9, 8, DUST)
	elseif d.open and at then
		act = nil
		sound("shield.bang", at, { volume = 1.5 })
		sound("bell.hit", at, { volume = 1.4, pitch = 0.7 })
		fx("flash", at + V(0, 8, 0), AMBER, 16)
		fx("shards", at + V(0, 6, 0), 16, GHOST, 28)
	elseif d.move == "sweep" and at then
		sound("heavy.whoosh", at, { volume = 1, pitch = 0.7 })
		later(after - 0.12, function()
			local dir = v3(d.dir) or V(0, 0, -1)
			sound("heavy.whoosh", at, { volume = 1.6, pitch = 0.75 })
			sound("wind.burst", at, { volume = 1 })
			local a0 = math.atan2(dir.X, dir.Z)
			local half = math.rad((tonumber(d.angle) or 170) / 2)
			local r = tonumber(d.radius) or 60
			for i = 0, 8 do
				later(i * 0.022, function()
					local a = a0 - half + half * 2 * i / 8
					for _, k in { 0.45, 0.75, 0.97 } do
						fx("dust", at + V(math.sin(a) * r * k, 0.7, math.cos(a) * r * k), 3 + k * 2, 3, DUST)
					end
				end)
			end
		end)
	elseif d.move == "bell" and at then
		sound("bell.hit", at, { volume = 1.1, pitch = 0.8 })
		later(after - 0.05, function()
			sound("bell.ring", at, { volume = 2, pitch = 0.5 })
			sound("boss.boom", at, { volume = 1.2 })
			fx("groundRing", V(at.X, mid.Y + 0.3, at.Z), AMBER, tonumber(d.inner) or 38)
			fx("dust", at, 7, 16, DUST)
		end)
		later(after + (tonumber(d.next) or 1.1) - 0.05, function()
			sound("bell.ring", at, { volume = 2, pitch = 0.62 })
			sound("ab.boom", at, { volume = 1.2 })
			fx("groundRing", V(at.X, mid.Y + 0.3, at.Z), GHOST, tonumber(d.radius) or 96)
			for i = 0, 15 do
				local a = i / 16 * math.pi * 2
				fx("dust", V(at.X + math.cos(a) * 66, mid.Y + 0.6, at.Z + math.sin(a) * 66), 4.5, 4, DUST)
			end
		end)
	elseif (d.move == "herd" or d.move == "over") and type(d.lanes) == "table" then
		local dir = v3(d.dir)
		if not dir then
			return
		end
		local all = d.move == "over"
		View.herd({ mid = mid, dir = dir.Unit, lanes = d.lanes, gaps = d.gaps, length = tonumber(d.length) or 260, after = after, run = tonumber(d.run) or 110, rows = if all then 2 else 4 })
		sound("steps.march", mid - dir * 120, { volume = 1.1, pitch = 1.2 })
		if all then
			sound("bell.ring", mid, { volume = 1.8, pitch = 0.45 })
		end
		later(after - 0.1, function()
			sound("earth.quake", mid - dir * 60, { volume = if all then 1.6 else 1 })
			sound("steps.march", mid, { volume = 1.8, pitch = 1.55 })
		end)
	elseif d.move == "ropes" and at then
		rope(at, after)
	elseif d.move == "drive" or d.move == "round" then
		local run = tonumber(d.run) or 130
		local length = tonumber(d.length) or math.abs((tonumber(d.turn) or 6) * (tonumber(d.radius) or 90))
		act = { from = now + after, till = now + after + length / run }
		sound("beast.growl", at or mid, { volume = 1.4, pitch = 0.8 })
		sound("steps.march", at or mid, { volume = 1, pitch = 1.4 })
		later(after, function()
			sound("move.whoosh", at or mid, { volume = 1.6, pitch = 0.65 })
			sound("beast.attack", at or mid, { volume = 1.5, pitch = 0.75 })
		end)
	end
end

function View.step(now: number, _dt: number, eye: Vector3)
	if (eye - mid).Magnitude > View.FAR then
		if View.state.on and #herds + #ropes > 0 then
			View.away()
		end
		return
	end
	View.state.on = true
	if not View.state.wanted then
		-- (everything that will come out here is made while you ride up to it)
		local W = client("SteppeWorld")
		if W and W.want then
			View.state.wanted = true
			W.want({ "ghost1", "ghost2", "ghost4", "noose", "lightgap" })
		end
	end
	stepHerds(now, eye)
	stepRopes(now)
	stepSlabs(now)
	stepRun(now)
	-- (the wind moves the bell now and then: you hear it before you see it)
	if now > (View.state.toll or 0) then
		View.state.toll = now + 9 + math.random() * 6
		if not findBoss() then
			local far = (eye - mid).Magnitude
			sound("bell.ring", mid + V(0, 22, 0), { volume = math.clamp(1.1 - far / 700, 0.15, 0.9), pitch = 0.7 })
		end
	end
end
function View.away()
	View.state.on, View.state.wanted = false, nil
	for _, h in herds do
		for _, p in h.parts do
			p:Destroy()
		end
	end
	for _, q in ropes do
		q.p:Destroy()
	end
	herds, ropes, slabs = {}, {}, {}
	if View.state.folder then
		View.state.folder:Destroy()
		View.state.folder = nil
	end
	act, boss = nil, nil
end
return View
