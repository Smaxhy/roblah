--[[
	THE CAMERA IN A FIGHT, AS IN A FILM (BitLeveling, client). Small moves of the picture that answer what you do, on
	top of client/PlayerCamera's framing and never instead of it: the player's own heading and zoom are untouched,
	and it is all gone again within a second.

	  a blow           a degree or so over to the side it went, the other way for the next
	  the last of a string, a heavy blow, a counter     in close, over to one side, and back
	  a dodge          the picture leans into it and lets you slip away a little
	  a perfect dodge  in close and low, a slow turn round you, slim black bars top and bottom
	  the last of a pack falls     the same, longer
	  your ultimate    back, low and well over to one side, black bars, till it has landed (you see it whole, not your
	                   own back), to whichever side has room and nobody standing in the picture

	ONE MOVE AT A TIME, AND NEVER A JUMP. Whatever comes next starts from where the picture is standing now: a second
	ultimate goes on from the first one's side, a finisher after it lets go of it. While an ultimate is shown, nothing
	else moves the picture: client/CombatFx keeps its shakes small and its zooms out of it (FightCam.shot), and
	PlayerCamera leaves the heading alone. Down or dead, it lets go by itself (FightCam.release).

	PlayerCamera.post asks step(dt) each frame and puts it on before it looks for walls, so it never goes through one.
	Off with "Cinematic fights" (Settings > Controls), with Reduced motion and with effects off; the lean of a blow
	follows "Screen shake and flashes". The turn round you is small (YAW_MOST): the keys walk by the picture.

		FightCam.blow(dir, { ender, heavy, crit, kill, counter, force, step })    dir: the way it went, in the world
		FightCam.dodge(dir, kind)
		FightCam.beat(name)          "perfect" | "last" | "counter" | "ender"
		FightCam.ult(at, dir, kind, t)   your ultimate is called: where you stand, which way it goes, what it is
		                             (client/UltFx.reach: "lane" | "fan" | "disc") and how long till it goes off
		FightCam.struck()            it has gone off: the picture gives a little, once an ultimate
		FightCam.shot() -> boolean   an ultimate is being shown
		FightCam.release()           let go of it now, softly
		FightCam.step(dt) -> { roll, yaw (radians), pull, drop (studs) } | nil     nil: nothing to put on
		FightCam.on                  the switch
]]
local FightCam = {}

FightCam.on = true
FightCam.YAW_MOST = 12
FightCam.ROUND = { most = 70, speed = 150 } -- (an ultimate's turn: degrees from where it stands, degrees a second)
-- pull: studs nearer; drop: lower; roll, yaw: degrees (each to a side of its own); rise, hold, fall: seconds
FightCam.BEATS = {
	ender = { rank = 1, pull = 2.4, drop = 0.3, roll = 3, yaw = 0, rise = 0.05, hold = 0.1, fall = 0.34, bars = 0 },
	counter = { rank = 2, pull = 3.2, drop = 0.6, roll = 4.5, yaw = 5, rise = 0.05, hold = 0.18, fall = 0.42, bars = 0 },
	perfect = { rank = 3, pull = 4.2, drop = 1.1, roll = 5.5, yaw = 11, rise = 0.1, hold = 0.38, fall = 0.45, bars = 1 },
	last = { rank = 4, pull = 4.6, drop = 1.0, roll = 4, yaw = 12, rise = 0.12, hold = 0.55, fall = 0.6, bars = 1 },
	-- (most: how far it may turn. Further than the others: for this second the keys matter less than what you let loose)
	ult = { rank = 5, pull = -7, drop = 1.2, roll = 3, yaw = 42, most = 72, rise = 0.42, hold = 0.6, fall = 0.75, bars = 1 },
}
-- (one that goes off all round you, or far away: less to the side, more from further back)
FightCam.ULT = { play = { yaw = 0, pull = -8, drop = 1 }, lane = { yaw = 42, pull = -7, drop = 1.2 }, fan = { yaw = 34, pull = -7, drop = 1 }, disc = { yaw = 20, pull = -10, drop = 0 } }

local mods: { [string]: any } = {}
local function mod(name: string): any
	if mods[name] == nil then
		mods[name] = false
		pcall(function()
			mods[name] = require((script.Parent :: any):FindFirstChild(name) :: any)
		end)
	end
	return mods[name] or nil
end
-- (tests hand them over)
function FightCam.use(t: any)
	for k, v in t do
		mods[k] = v
	end
end

local st: any = { roll = 0, rollV = 0, pull = 0, pullV = 0, beat = nil, t = 0, side = 1, bars = 0, last = nil }
FightCam.st = st
local out = { roll = 0, yaw = 0, pull = 0, drop = 0 }
-- (the part of it that is a shot, as it stands now: degrees and studs. The next one goes on from here)
local AXES = { "roll", "yaw", "pull", "drop", "bars" }
local shown = { roll = 0, yaw = 0, pull = 0, drop = 0, bars = 0 }

-- how much of it there may be: 0 none
local function share(): number
	if not FightCam.on then
		return 0
	end
	local F = mod("CombatFx")
	local q = F and F.quality and F.quality()
	if q and (not q.effects or q.reduced) then
		return 0
	end
	return 1
end
local function shaking(): number
	local F = mod("CombatFx")
	return if F and F.shakeScale then math.clamp(F.shakeScale(), 0, 1) else 1
end
-- which side of the picture a way in the world goes to (-1 left .. 1 right)
local function across(dir: Vector3?): number
	local c = workspace.CurrentCamera
	if not dir or not c or dir.Magnitude < 1e-3 then
		return 0
	end
	return math.clamp(dir.Unit:Dot(c.CFrame.RightVector), -1, 1)
end

function FightCam.beat(name: string, dir: Vector3?): boolean
	local b = FightCam.BEATS[name]
	if not b or share() <= 0 then
		return false
	end
	local now = st.beat
	if now and now.def.rank > b.rank and st.t < now.def.rise + now.def.hold + (if now.def.most then now.def.fall * 0.6 else 0) then
		return false -- (a greater one is still being shown, or on its way out)
	end
	local side = across(dir)
	st.side = if math.abs(side) > 0.25 then math.sign(side) else -st.side
	st.beat = { def = b, side = st.side, from = table.clone(shown) }
	st.t = 0
	st.last = name
	return true
end

-- how far a camera standing at `yaw` (radians) round `at` could go back before something is in its way
local function free(at: Vector3, yaw: number, far: number): number
	local c = workspace.CurrentCamera
	if not c then
		return 0
	end
	-- (from where the player's own camera stands, not from a shot that is still on)
	local P = mod("PlayerCamera")
	local eye = (P and P.look and P.look()) or c.CFrame
	local o = eye.Position - at
	local to = CFrame.Angles(0, yaw, 0) * Vector3.new(o.X, math.max(o.Y, 2), o.Z)
	if to.Magnitude < 0.5 then
		return 0
	end
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	local me = (game:GetService("Players").LocalPlayer :: any).Character
	p.FilterDescendantsInstances = { c, me }
	local all = to.Magnitude + far
	local least = all
	local side = Vector3.new(-to.Z, 0, to.X)
	side = if side.Magnitude > 0.1 then side.Unit * 3 else Vector3.zero
	-- (three abreast: a foe beside the middle one fills the picture as well as one in it)
	for i = -1, 1 do
		local hit = workspace:Raycast(at + side * i, to.Unit * all, p)
		if hit then
			least = math.min(least, (hit.Position - at).Magnitude)
		end
	end
	return least
end
function FightCam.ult(at: Vector3, dir: Vector3?, kind: string?, t: number?)
	if share() <= 0 then
		return false
	end
	local b = FightCam.BEATS.ult
	local way = FightCam.ULT[kind or "disc"] or FightCam.ULT.disc
	local def = table.clone(b)
	for k, v in way do
		def[k] = v
	end
	def.hold = math.clamp((t or 0.3) + 0.35, 0.5, 1.3)
	local now = st.beat
	-- (counted from the way it goes, not from where you looked: turned a fixed step off your own view it could end up
	-- straight behind a beam, which is a dot from there. And to the side with room: a wall or a foe fills the picture)
	local off = 0
	local P = mod("PlayerCamera")
	local own = (P and P.look and P.look()) or (workspace.CurrentCamera and workspace.CurrentCamera.CFrame)
	if (kind == "lane" or kind == "fan") and dir and own and Vector3.new(dir.X, 0, dir.Z).Magnitude > 0.1 then
		local l = own.LookVector
		off = (math.atan2(-dir.X, -dir.Z) - math.atan2(-l.X, -l.Z) + math.pi) % (2 * math.pi) - math.pi
	end
	local most = math.rad(def.most)
	local yaw = math.rad(def.yaw)
	local a, b2 = math.clamp(off + yaw, -most, most), math.clamp(off - yaw, -most, most)
	local left, right = 0, 0
	pcall(function()
		-- (the way there counts as well: a pillar halfway round would throw the camera at your back and out again)
		local from = at + Vector3.yAxis
		left = math.min(free(from, a, -def.pull), free(from, a * 0.5, -def.pull * 0.5) + 4)
		right = math.min(free(from, b2, -def.pull), free(from, b2 * 0.5, -def.pull * 0.5) + 4)
	end)
	-- (one on top of another: it stays on the side it is on)
	local on = FightCam.shot() and math.abs(shown.yaw) > 4
	local go = if on and math.abs(math.abs(a - b2)) > 0.1 then (if math.abs(a - math.rad(shown.yaw)) < math.abs(b2 - math.rad(shown.yaw)) then a else b2) elseif math.abs(left - right) > 4 then (if left > right then a else b2) elseif math.abs(math.abs(a) - math.abs(b2)) > 0.1 then (if math.abs(a) < math.abs(b2) then a else b2) elseif st.side > 0 then a else b2
	local room = math.max(left, right)
	-- (no room on either side: it stays more behind you)
	if room > 0 then
		go *= math.clamp((room - 5) / 9, 0.25, 1)
	end
	-- (on top of another one: never further round than this from where it stands, and the further the longer it takes)
	local was = math.rad(shown.yaw)
	go = math.clamp(go, was - math.rad(FightCam.ROUND.most), was + math.rad(FightCam.ROUND.most))
	def.rise = math.max(def.rise, math.deg(math.abs(go - was)) * 1.5 / FightCam.ROUND.speed)
	st.side = if go >= 0 then 1 else -1
	def.yaw = math.deg(math.abs(go))
	st.beat = { def = def, side = st.side, from = table.clone(shown) }
	st.t = 0
	st.last = "ult"
	return true
end
-- (it may strike ten times: the picture gives once)
function FightCam.struck()
	local b = st.beat
	if share() > 0 and not (b and b.struck) then
		if b then
			b.struck = true
		end
		st.pullV = math.clamp(st.pullV + (if FightCam.shot() then 7 else 11) * shaking(), -20, 20)
	end
end
-- an ultimate is being shown (till it is nearly back)
function FightCam.shot(): boolean
	local b = st.beat
	return b ~= nil and b.def.most ~= nil and st.t < b.def.rise + b.def.hold + b.def.fall * 0.7
end
-- let go of whatever is shown, from where it stands: you were knocked down, or you are dead
function FightCam.release()
	local b = st.beat
	if b and st.t < b.def.rise + b.def.hold then
		b.over = { from = table.clone(shown), at = st.t }
		st.t = b.def.rise + b.def.hold
	end
end

function FightCam.blow(dir: Vector3?, o: any)
	if share() <= 0 or FightCam.shot() then
		return -- (an ultimate is being shown: its own blows don't rock the picture)
	end
	local heavy = o.ender or o.heavy
	if o.counter then
		FightCam.beat("counter", dir)
	elseif heavy and (o.force or 1) >= 1 then
		FightCam.beat("ender", dir)
	end
	-- (from one side to the other down the string)
	local side = across(dir)
	side = if math.abs(side) > 0.3 then math.sign(side) elseif (o.step or 1) % 2 == 0 then -1 else 1
	local deg = (if heavy then 1.6 else 0.75) * (if o.crit then 1.35 else 1) * shaking()
	st.rollV = math.clamp(st.rollV - side * deg * 24, -90, 90)
end

function FightCam.dodge(dir: Vector3?, kind: string?)
	if share() <= 0 then
		return
	end
	local k = shaking()
	local side = across(dir)
	st.rollV = math.clamp(st.rollV - side * 62 * k, -90, 90)
	st.pullV = math.clamp(st.pullV + (if kind == "roll" then 9 else 12) * k, -20, 20)
end

-- how much of the beat there is now (0 to 1)
function FightCam._k(): number
	local b = st.beat
	if not b then
		return 0
	end
	local d, t = b.def, st.t
	local function soft(x: number): number
		x = math.clamp(x, 0, 1)
		return x * x * (3 - 2 * x)
	end
	if t < d.rise then
		return soft(t / d.rise)
	elseif t < d.rise + d.hold then
		return 1
	end
	return 1 - soft((t - d.rise - d.hold) / d.fall)
end

-- ── the slim black bars (behind the buttons, never over them) ──
local gui: any = nil
FightCam.BAR = 0.075 -- (of the screen's height, each)
local function bars(k: number)
	if k <= 0.001 then
		if gui then
			gui.Enabled = false
		end
		return
	end
	pcall(function()
		if not gui or not gui.Parent then
			local pg = (game:GetService("Players").LocalPlayer :: any):FindFirstChildOfClass("PlayerGui")
			if not pg then
				return
			end
			gui = Instance.new("ScreenGui")
			gui.Name = "FightBars"
			gui.IgnoreGuiInset = true
			gui.ResetOnSpawn = false
			gui.DisplayOrder = -40
			for _, name in { "Top", "Bottom" } do
				local f = Instance.new("Frame")
				f.Name = name
				f.BackgroundColor3 = Color3.new(0, 0, 0)
				f.BorderSizePixel = 0
				f.Active = false
				f.AnchorPoint = Vector2.new(0, if name == "Top" then 0 else 1)
				f.Position = UDim2.fromScale(0, if name == "Top" then 0 else 1)
				f.Parent = gui
			end
			gui.Parent = pg
		end
		gui.Enabled = true
		for _, f in gui:GetChildren() do
			f.Size = UDim2.fromScale(1, FightCam.BAR * k)
		end
	end)
end

function FightCam.clear()
	st.roll, st.rollV, st.pull, st.pullV, st.beat, st.t, st.bars = 0, 0, 0, 0, nil, 0, 0
	for _, a in AXES do
		shown[a] = 0
	end
	bars(0)
end

-- (while you walk the keys go by the picture: it turns less then, or W would take you off at an angle)
local function walking(): boolean
	local ok, yes = pcall(function()
		local ch = (game:GetService("Players").LocalPlayer :: any).Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		return hum ~= nil and hum.MoveDirection.Magnitude > 0.1
	end)
	return ok and yes == true
end
function FightCam.step(dt: number): any
	if st.beat == nil and st.bars == 0 and math.abs(st.roll) + math.abs(st.pull) < 1e-3 and math.abs(st.rollV) + math.abs(st.pullV) < 1e-2 then
		return nil
	end
	if share() <= 0 then
		FightCam.clear()
		return nil
	end
	-- (two springs, stepped finely so a slow frame never throws them)
	local left = math.min(dt, 0.1)
	while left > 1e-5 do
		local h = math.min(left, 1 / 120)
		left -= h
		st.rollV += (-st.roll * 190 - st.rollV * 19) * h
		st.roll += st.rollV * h
		st.pullV += (-st.pull * 110 - st.pullV * 17) * h
		st.pull += st.pullV * h
	end
	local want = { roll = 0, yaw = 0, pull = 0, drop = 0, bars = 0 }
	local k, from = 0, nil
	local b = st.beat
	if b then
		st.t += dt
		local d, side = b.def, b.side
		local whole = d.rise + d.hold + d.fall
		-- (it goes on turning, slowly, for as long as it lasts)
		st.turn = math.clamp((st.turn or 1) + (if walking() then -1.2 else 0.8) * dt, 0.3, 1)
		want.roll, want.pull, want.drop, want.bars = d.roll * side, d.pull, d.drop, d.bars
		want.yaw = math.min(d.most or FightCam.YAW_MOST, d.yaw) * side * math.clamp((if d.most then 0.8 else 0.45) + st.t / whole, 0, 1) * (if d.most then st.turn else 1)
		k = FightCam._k()
		if st.t >= whole then
			st.beat, k = nil, 0
		elseif st.t < d.rise then
			from = b.from -- (on from wherever the last one had got to)
		elseif b.over then
			want = b.over.from
		end
	end
	for _, a in AXES do
		local f = if from then (from :: any)[a] * (1 - k) else 0
		shown[a] = f + want[a] * k
	end
	out.roll = math.rad(st.roll + shown.roll)
	out.yaw = math.rad(shown.yaw)
	out.pull = st.pull - shown.pull
	out.drop = shown.drop
	st.bars = if shown.bars > st.bars then math.min(shown.bars, st.bars + dt * 9) else math.max(shown.bars, st.bars - dt * 5)
	bars(st.bars)
	return out
end

return FightCam
