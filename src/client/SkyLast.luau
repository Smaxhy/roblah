--[[
	THE LAST FIGHT ON THE LOADCOURT, AS YOU SEE IT (BitLeveling, client; HunterLive/SkyLast keeps what is true): two holes in
	the floor with their pins over them, four air pads far out with a ring that closes while you stand on one and white air
	that goes up from it when it blows, and a ring of light on the Loadbearer's chest while it can be struck there.

		Last.guard(d)        the fight's word (SkyDeeds.guard hands it on): d.last, d.gone, d.come
		Last.step(now, dt)   every frame
		Last.state()         what is there now (tests)
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Hunter = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
local Last: any = {}
local V, A = Vector3.new, CFrame.Angles
local sin, pi = math.sin, math.pi
local rgb = Color3.fromRGB
local BLUE, WARM, AIR = rgb(96, 176, 255), rgb(255, 214, 110), rgb(240, 250, 255) -- art: where to go, strike here, white air
local GONE = CFrame.new(0, -900, 0)
local BREATHS = 7

local st: any = nil
local function shared(name: string): any
	return require(Hunter:WaitForChild(name)) :: any
end
local function client(name: string): any
	local ok, m = pcall(function()
		return require(script.Parent:WaitForChild(name)) :: any
	end)
	return if ok then m else nil
end
local function v3(t: any): Vector3?
	return if type(t) == "table" and tonumber(t[1]) and tonumber(t[2]) and tonumber(t[3]) then V(t[1], t[2], t[3]) else nil
end
local function sound(name: string, at: any, o: any)
	pcall(function()
		client("WorldSfx").play(name, at, o)
	end)
end
local function ring(at: Vector3, c: Color3, r: number)
	pcall(function()
		client("CombatFx").shockRing(at + V(0, 0.8, 0), c, r)
	end)
end
local function make(mine: any, shape: any, lit: boolean?): any
	local World = client("SkyWorld")
	local p = World and (if lit then World.sign(shape) else World.solid(shape))
	if not p then
		return nil
	end
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = "SkyDeed", true, false, false, false, false
	p.CFrame = GONE
	p.Parent = Workspace
	table.insert(mine.all, p)
	return p
end
local function set(p: any, cf: CFrame, s: number?)
	if p then
		local k = s or 1
		p.Size = (p:GetAttribute("Full") or p.Size) * k
		p.CFrame = cf * CFrame.new((p:GetAttribute("Mid") or Vector3.zero) * k)
	end
end
local function clear()
	for _, p in st and st.all or {} do
		p:Destroy()
	end
	st = nil
end

local function build(mine: any)
	task.spawn(function()
		local Look = shared("SkyLook")
		mine.pin = { make(mine, Look.drypin()), make(mine, Look.windpin()) }
		mine.pinRing, mine.pinBeam = {}, {}
		for i = 1, 2 do
			mine.pinRing[i], mine.pinBeam[i] = make(mine, Look.ring(BLUE, 5), true), make(mine, Look.beam(BLUE, 0.9, 46), true)
		end
		mine.chest = make(mine, Look.ring(WARM, 7), true)
		mine.chest2 = make(mine, Look.ring(WARM, 4.4), true)
		mine.foot, mine.padRing, mine.padBeam, mine.air = {}, {}, {}, {}
		for i = 1, 4 do
			if st ~= mine then
				break
			end
			mine.foot[i], mine.padRing[i], mine.padBeam[i] = make(mine, Look.padFoot()), make(mine, Look.ring(BLUE, 8), true), make(mine, Look.beam(BLUE, 2.2, 90), true)
			mine.air[i] = {}
			for k = 1, BREATHS do
				mine.air[i][k] = make(mine, Look.gust(AIR), true)
			end
		end
		if st ~= mine then
			for _, p in mine.all do
				p:Destroy()
			end
			return
		end
		mine.ready = true
	end)
end

function Last.guard(d: any)
	if d.gone or d.come then
		clear()
		return
	end
	local q = d.last
	if type(q) ~= "table" then
		return
	end
	if not st then
		st = { all = {}, pins = {}, pads = {}, t = 0, press = {}, blew = {} }
		build(st)
	end
	local at = v3(q.at)
	st.part = tonumber(q.part) or 1
	for i, x in q.pins or {} do
		st.pins[i] = { at = v3(x.at), on = x.on == true }
	end
	for i, x in q.pads or {} do
		st.pads[i] = { at = v3(x.at), on = x.on == true }
	end
	if q.pin and at then
		sound("metal.clang", at, { volume = 1.3, pitch = 0.7 })
		sound("bell.ring", at, { volume = 1.1, pitch = 0.7 })
		ring(at, BLUE, 30)
	elseif q.blown and at then
		st.press[q.blown], st.blew[q.blown] = nil, st.t
		sound("wind.burst", at, { volume = 1.6, pitch = 0.7 })
		sound("wind.big", at, { volume = 1.2, pitch = 1.1 })
		ring(at, AIR, 40)
		pcall(function()
			client("CombatFx").shakeAt(at, 0.6, 120)
		end)
	elseif q.press then
		st.press[q.press] = { t0 = st.t, need = tonumber(q.need) or 2 }
		sound("earth.scrape", st.pads[q.press] and st.pads[q.press].at, { volume = 0.9, pitch = 1.1 })
	elseif q.let then
		st.press[q.let] = nil
	elseif q.open then
		st.open = st.t + (tonumber(q.open) or 5)
		st.opened = st.t
		sound("holy.rise", nil, { volume = 0.8, pitch = 0.8 })
	elseif q.shut or q.turn or q.rest then
		st.open = nil
	end
	if q.rest and at then
		sound("aquatic.whale", at, { volume = 1, pitch = 0.6 })
	end
end

local function core(): any
	local G = client("CombatFx")
	local m = nil
	pcall(function()
		m = G.findModel("Boss")
	end)
	if not m or not st then
		return nil
	end
	if st.body ~= m then
		st.body, st.core = m, m:FindFirstChild("Core", true)
	end
	return st.core
end
function Last.step(now: number, dt: number)
	if not st then
		return
	end
	st.t += dt
	if not st.ready then
		return
	end
	for i = 1, 2 do
		local q = st.pins[i]
		local free = q and q.at and st.part == 1 and not q.on
		if q and q.at and q.on then
			-- (it stands in its hole, and shines)
			set(st.pin[i], CFrame.new(q.at + V(0, 2.6, 0)) * A(0, i * 1.2, -pi / 2), 2.3)
		elseif free then
			set(st.pin[i], CFrame.new(q.at + V(0, 7.4 + 0.5 * sin(now * 2.2 + i), 0)) * A(0, now * 1.1, -pi / 2), 2.3)
		else
			set(st.pin[i], GONE)
		end
		set(st.pinRing[i], if free then CFrame.new(q.at + V(0, 0.6, 0)) * A(0, now * 0.8, 0) else GONE, 1 + 0.08 * sin(now * 4))
		set(st.pinBeam[i], if free then CFrame.new(q.at) else GONE)
	end
	local far = st.part >= 2
	for i = 1, 4 do
		local q = st.pads[i]
		if q and q.at and far then
			local press = st.press[i]
			local k = if press then math.clamp((st.t - press.t0) / press.need, 0, 1) else 0
			local low = if q.on then 0.7 else 0.5 * k
			set(st.foot[i], CFrame.new(q.at + V(0, 0.05 - low, 0)))
			set(st.padRing[i], if q.on then GONE else CFrame.new(q.at + V(0, 1.4, 0)) * A(0, now * (0.7 + 3 * k), 0), 1.35 - 1.1 * k)
			set(st.padBeam[i], if q.on then GONE else CFrame.new(q.at))
			local since = if st.blew[i] then st.t - st.blew[i] else 9
			for n, p in st.air[i] do
				if q.on then
					-- (white air, up and round)
					local u = (now * (0.34 + 0.05 * (n % 3)) + n / BREATHS) % 1
					local a = n * 2.4 + u * 3
					local r = 3 + 5 * u
					p.Transparency = 0.3 + 0.6 * u
					p.Size = V(1.6 + 1.6 * u, 0.4, 16 + 12 * math.max(0, 1 - since))
					p.CFrame = CFrame.new(q.at + V(math.cos(a) * r, 4 + 58 * u, math.sin(a) * r)) * A(0, -a, 0) * A(pi / 2 - 0.2, 0, 0)
				else
					p.CFrame = GONE
				end
			end
		else
			set(st.foot[i], GONE)
			set(st.padRing[i], GONE)
			set(st.padBeam[i], GONE)
			for _, p in st.air[i] do
				p.CFrame = GONE
			end
		end
	end
	local c = if st.open and st.t < st.open then core() else nil
	if c then
		local cam = Workspace.CurrentCamera
		local eye = if cam then cam.CFrame.Position else c.Position + V(0, 0, 60)
		local to = eye - c.Position
		local at = c.Position + (if to.Magnitude > 1 then to.Unit else V(0, 0, 1)) * 7
		local left = (st.open - st.t) / math.max(0.1, st.open - st.opened)
		local face = CFrame.lookAt(at, eye) * A(pi / 2, 0, 0)
		set(st.chest, face * A(0, now * 1.4, 0), 0.7 + 0.9 * left)
		set(st.chest2, face * A(0, -now * 2, 0), 1 + 0.1 * sin(now * 9))
	else
		set(st.chest, GONE)
		set(st.chest2, GONE)
	end
end
function Last.stop()
	clear()
end
function Last.state(): any
	return st
end

return Last
