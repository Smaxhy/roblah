--[[
	THE PLAYER'S CAMERA IN THE CITY AND ITS DUNGEONS (BitLeveling), where players spend their
	time. Roblox's own third-person camera does the driving (the mouse, a right stick, a drag on
	a phone, the wheel and pinch to zoom) and its popper keeps it out of walls; this adds what a
	fight wants, after it, and never takes the camera from the player:

	  zoom by place    the city lets you pull out wide (PlayerCamera.CITY_MAX); a dungeon room is
	                   measured with rays a few times a second (the walls round you and the
	                   ceiling: rooms come in every size) and the zoom limit follows it, closer in a
	                   tight one; a lowered limit draws the camera in smoothly, never snaps. You
	                   can't zoom into your own head (MIN) while you walk.
	  over the shoulder  locked on, the camera slides a little to the right and up, so you and
	                   what you're fighting are both clear (less on a phone)
	  the lock's assist  locked on and not turning the camera yourself, it turns gently to keep
	                   the target in view; touch the camera and it lets go at once
	  a fight          with a foe of about your own size within reach the camera stands a little higher:
	                   whoever you hit was hidden behind your own back (PlayerCamera.FIGHT)
	  big bosses       a boss taller than you by far: the view tilts up and draws back a little
	                   while you're near it, so its head and its blows stay in frame
	                   (its head out of the picture: it goes back till it is in, PlayerCamera.BOSS)
	  out of walls     the shoulder and the draw back are checked with a ray from your head, and
	                   pulled in front of anything in the way (Roblox's popper only knows its own
	                   distance, and looks through what this device hides: a house's plain block under
	                   its shaped model. Zoomed in beside a house the camera stood inside its wall. Such a
	                   wall is found here: hiddenWall)
	  in a room        at home, in a guild house, in a shop: no wall, pane, floor or ceiling is looked through, and
	                   the camera stays in the room (client/RoomCamera)
	  kicks            the field of view widens on a dodge, a dash and a plunge, and punches in as
	                   the plunge lands (client/CombatFx.punch: it follows "Screen shake and flashes")
	  shift lock       the game's own (client/ShiftLock, on a key the player picks): the camera
	                   sits over the right shoulder, the same slide as the lock-on's
	  the feel of speed  PlayerCamera.fx, each one off in Settings > Controls:
	                   lag: the camera follows a moment behind a start, a stop and a jump (never
	                        more than LAG_MAX studs); fov: the view widens a little at a sprint;
	                        landShake: a small shake when you land, bigger from a long fall
	The shoulder, the tilt and the draw back are put on after Roblox's camera each frame and taken
	off again before its next update (as client/CombatFx's shake is), so the player's own heading
	and zoom are never changed by them; only the lock's assist turns the heading, and only while
	the player isn't. Render order round Roblox's camera (Enum.RenderPriority.Camera):
		-3 CombatFx's shake off   -2 Cinematics' ease off   -1 this off
		 0 Roblox's camera
		+1 this on                 +2 Cinematics (a cutscene, or its ease back)   +3 CombatFx's shake on

		PlayerCamera.start({ target, foe, boss, inDungeon, blocked, input, sync })
		PlayerCamera.setActive(on)      walking the city (or in a Gate): on; back to the life: off
		PlayerCamera.kick("dodge" | "dash" | "airdash" | "slide" | "roll" | "plunge" | "land")
		PlayerCamera.landed(power, hard)   your Hunter landed (client/MoveFx)
		PlayerCamera.fx = { fov, lag, landShake }
		PlayerCamera.pre() / PlayerCamera.post(dt)   the two render steps (tests drive them)
		PlayerCamera.st                 what it's doing (tests)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local PlayerCamera = {}

PlayerCamera.CITY_MAX = 42 -- the farthest the camera pulls out in the city
PlayerCamera.OVER = { from = 6.6, to = 3.6, up = 2.1 } -- (a wall at your back: how near the camera is, and how far it rises for it)
-- (near: studs to the foe; tall: one taller than this shows over you anyway; tip: degrees down for each stud up, so that
-- your Hunter doesn't sink into the keys; hold: seconds after the last one, so it never bobs between two foes)
-- (more: for a small one, all of it at `small` studs and none at `own`: a rat, a bat on the floor, a skeleton no taller
-- than you needs a camera that much higher. A young Hunter's first Gates are fought against those, and two thirds of
-- the time their own back hid them)
PlayerCamera.FIGHT = { up = 2.1, small = 4, own = 7.5, more = 2.4, near = 20, tall = 9, tip = 1.5, hold = 2.5, rate = 1.7, low = -45, from = -28 }
-- (a boss cut off at the neck was every fight with one: the camera goes back till its head is in the picture. most: studs;
-- edge: how much of the way up to the top of the picture its head may be; from, high: degrees down, seen from there all
-- of it is in anyway. The view itself is never turned)
-- (giant: as far for one as tall as a house, whose model says so with the attribute Giant: Old Bellows)
PlayerCamera.BOSS = { least = 8, most = 9, giant = 20, edge = 0.72, from = -32, high = -50 }
PlayerCamera.WALL = 5 -- a hidden block this wide and high is a house's or a wall's, not a lamp's
PlayerCamera.OUT = 45 -- (studs a second: how fast it comes away from a wall again)
PlayerCamera.CLEAR = 1.2 -- and this far off its face the camera stays, and off its pillars and ledges: they stand out from
PlayerCamera.TRIM = 0.025 -- the block by this share of how deep it is (never more than 2 studs)
PlayerCamera.MIN = 4.5 -- the nearest it comes while you walk (third person, always)
PlayerCamera.ROOM_MIN, PlayerCamera.ROOM_MAX = 12, 30 -- a dungeon room's limit, tight to open
PlayerCamera.SHOULDER = 1.7
PlayerCamera.SHOULDER_TOUCH = 1.0
PlayerCamera.LAG_RATE, PlayerCamera.LAG_MAX = 15, 1.1 -- how fast the camera catches up, and the most it trails (studs)
PlayerCamera.GLIDE = { from = 5, to = 60, rate = 8 } -- (studs in one frame: less is walking, more is another place)
PlayerCamera.SPRINT_FOV = 7 -- degrees wider at a full sprint
PlayerCamera.GALLOP_FOV = 8 -- and this much more at a beast's full gallop
-- the feel of speed (Settings > Controls turns each off)
PlayerCamera.fx = { fov = true, lag = true, landShake = true }

local UP = Vector3.new(0, 1, 0)
local opts: any = {}
local st: any = {
	active = false,
	saved = nil,
	shoulder = 0,
	lift = 0,
	tilt = 0,
	pull = 0,
	over = 0,
	fight = 0,
	lastInput = -10,
	base = nil,
	wrote = nil,
	maxZoom = nil,
	wantMax = nil,
	probeAt = -10,
	room = nil,
	bound = false,
	started = false,
	assisted = 0,
	lagAt = nil,
	fovAdd = 0,
	fovWrote = nil,
	fovDid = 0,
	shift = 0,
}
PlayerCamera.st = st

local function clock(): number
	return (opts.clock and opts.clock()) or os.clock()
end
local function flat(v: Vector3?): Vector3?
	if not v then
		return nil
	end
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else nil
end
-- (tests lay their own world here)
-- (some thirty a frame inside a home, all with the same list: what they pass is said once)
local lastList: any, lastN, lastParams: any = nil, 0, nil
function PlayerCamera.ray(from: Vector3, dir: Vector3, ignore: { Instance }): any?
	if ignore ~= lastList or #ignore ~= lastN then
		local p = RaycastParams.new()
		p.FilterType = Enum.RaycastFilterType.Exclude
		p.FilterDescendantsInstances = ignore
		pcall(function()
			p.RespectCanCollide = true
		end)
		lastList, lastN, lastParams = ignore, #ignore, p
	end
	return Workspace:Raycast(from, dir, lastParams)
end
-- WHAT STOPS THE CAMERA: walls. Never a body: a boss's own box is see-through and as wide as a room, and beside it the
-- camera jumped to the back of your head. Nor (seen) what is see-through itself, as with Roblox's own camera.
local function bodyOf(part: any): Instance?
	local m = part:FindFirstAncestorOfClass("Model")
	while m do
		if m:FindFirstChildOfClass("Humanoid") or m:FindFirstChildOfClass("AnimationController") then
			return m
		end
		m = m:FindFirstAncestorOfClass("Model")
	end
	return nil
end
-- (as Roblox's own camera counts it: what this device doesn't show, a server's block under a shaped skin, is no wall)
-- (but a house's block, hidden only because its shaped model stands there in its place, is one: not a lamp's or a bench's)
local function hidden(part: any): boolean
	if part.Transparency >= 0.25 or not part:GetAttribute("KitHidden") then
		return false
	end
	local s = part.Size
	return s.X + s.Y + s.Z - math.max(s.X, s.Y, s.Z) - math.min(s.X, s.Y, s.Z) >= PlayerCamera.WALL
end
local function through(part: any): boolean
	if hidden(part) then
		return false
	end
	local ok, own = pcall(function()
		return part.LocalTransparencyModifier
	end)
	return 1 - (1 - part.Transparency) * (1 - (if ok and type(own) == "number" then own else 0)) >= 0.25
end
local function cast(from: Vector3, dir: Vector3, ignore: { Instance }?, seen: boolean?): number?
	if opts.cast then
		local ok, d = pcall(opts.cast, from, dir)
		return if ok and type(d) == "number" then d else nil
	end
	local list = ignore or {}
	for _ = 1, 6 do
		local ok, hit = pcall(PlayerCamera.ray, from, dir, list)
		if not (ok and hit) then
			return nil
		end
		local okB, past = pcall(function()
			local part = hit.Instance
			return bodyOf(part) or (if seen and through(part) then part else nil)
		end)
		if not (okB and past) then
			return (hit.Position - from).Magnitude
		end
		table.insert(list, past)
	end
	return nil
end
PlayerCamera.cast = cast
-- how far from `from` the camera may stand before a wall that only Roblox's own camera doesn't see; nil: none in the way.
-- (CLEAR studs off its face, also when you look along it: nearer, the picture's edge cuts into the wall)
local function hiddenWall(from: Vector3, dir: Vector3, list: { Instance }): number?
	if opts.cast then
		return nil
	end
	for _ = 1, 6 do
		local ok, hit = pcall(PlayerCamera.ray, from, dir, list)
		if not (ok and hit) then
			return nil
		end
		local okH, wall = pcall(function()
			return hidden(hit.Instance) and bodyOf(hit.Instance) == nil
		end)
		if okH and wall then
			local far = (hit.Position - from).Magnitude
			local face = math.abs(hit.Normal:Dot(dir.Unit))
			local n, s = hit.Instance.CFrame:VectorToObjectSpace(hit.Normal), hit.Instance.Size
			local deep = math.abs(n.X) * s.X + math.abs(n.Y) * s.Y + math.abs(n.Z) * s.Z
			local clear = PlayerCamera.CLEAR + math.min(2, deep * PlayerCamera.TRIM)
			return math.max(far * 0.4, far - clear / math.max(face, 0.2))
		end
		table.insert(list, hit.Instance)
	end
	return nil
end
PlayerCamera.hiddenWall = hiddenWall
-- INSIDE a home, a guild house or a shop (client/RoomCamera): everything that stops a body is a wall there, a window's
-- pane with it; only bodies and what nobody sees are not
local RoomCamera: any = nil
local function indoors(ch: Instance): any
	if not ch:GetAttribute("AtHome") then
		return nil
	end
	if RoomCamera == nil then
		local ok, m = pcall(function()
			return require(script.Parent:FindFirstChild("RoomCamera") :: any)
		end)
		RoomCamera = if ok and m then m else false
	end
	return RoomCamera or nil
end
local function roomRay(list: { Instance }): (Vector3, Vector3) -> (number?, Vector3?, any?)
	return function(from: Vector3, dir: Vector3): (number?, Vector3?, any?)
		for _ = 1, 6 do
			local ok, hit = pcall(PlayerCamera.ray, from, dir, list)
			if not (ok and hit) then
				return nil
			end
			local part = hit.Instance
			if part.Transparency < 0.98 and bodyOf(part) == nil then
				return (hit.Position - from).Magnitude, hit.Normal, part
			end
			table.insert(list, part)
		end
		return nil
	end
end
local function ignoreList(): { Instance }
	local list = {}
	pcall(function()
		for _, p in Players:GetPlayers() do
			if p.Character then
				table.insert(list, p.Character)
			end
		end
	end)
	if opts.root then
		table.insert(list, opts.root)
	end
	return list
end
-- (what a ray had to pass is passed at once for the next 0.4 s: behind a hall's small things it was cast six times over,
-- in every frame and for each thing that asked)
local passed: { [string]: any } = {}
local function past(kind: string, fn: ({ Instance }) -> any): any
	local m = passed[kind]
	local now = clock()
	if not m or now - m.at > 0.4 or now < m.at or #m.list > 40 then
		m = { at = now, list = {} }
		passed[kind] = m
	end
	local list = ignoreList()
	for _, x in m.list do
		table.insert(list, x)
	end
	local n = #list
	local got = fn(list)
	for i = n + 1, #list do
		table.insert(m.list, list[i])
	end
	return got
end
-- a model's height and middle (cached a moment: a boss doesn't change size every frame)
local sizes = setmetatable({}, { __mode = "k" })
local function heightOf(model: Instance): (number, Vector3?)
	local c = sizes[model]
	if c and clock() - c.at < 2 then
		return c.h, c.mid
	end
	local lo, hi, sum, n = math.huge, -math.huge, Vector3.zero, 0
	pcall(function()
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.98 then
				n += 1
				if n > 300 then
					break
				end
				local p = d.CFrame.Position
				local half = d.Size.Magnitude * 0.35
				lo = math.min(lo, p.Y - half)
				hi = math.max(hi, p.Y + half)
				sum += p
			end
		end
	end)
	local h = if n > 0 then hi - lo else 0
	local mid = if n > 0 then Vector3.new(sum.X / n, (lo + hi) / 2, sum.Z / n) else nil
	sizes[model] = { at = clock(), h = h, mid = mid, top = hi }
	return h, mid
end

-- ── the zoom by place ──────────────────────────────────────────────────────────────────
local function measure(head: Vector3): (number, number)
	local ignore = ignoreList()
	local d = {}
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		d[i + 1] = cast(head, Vector3.new(math.cos(a), 0, math.sin(a)) * 120, ignore) or 120
	end
	table.sort(d)
	-- (the middle of them: a doorway or a pillar beside you doesn't decide it)
	local around = (d[3] + d[4] + d[5] + d[6]) / 4
	local up = cast(head, UP * 120, ignore) or 120
	return around, up
end
function PlayerCamera.zoomFor(inDungeon: boolean, around: number?, up: number?): number
	if not inDungeon then
		return PlayerCamera.CITY_MAX
	end
	local z = math.clamp((around or 60) * 0.6, PlayerCamera.ROOM_MIN, PlayerCamera.ROOM_MAX)
	if up and up < 22 then
		z = math.min(z, math.max(PlayerCamera.ROOM_MIN - 2, up * 1.6))
	end
	return z
end
local function stepZoom(dt: number, head: Vector3, actual: number)
	local p = Players.LocalPlayer
	if not p then
		return
	end
	local inside = opts.inDungeon and opts.inDungeon() or false
	if (st.room ~= nil) ~= inside or clock() - st.probeAt > 0.25 then
		st.probeAt = clock()
		if inside then
			-- (the hall is as big as it was for as long as you stand there: looked at again after a few steps, or a second)
			local was = st.room
			if not (was and was.from and (was.from - head).Magnitude < 3 and clock() - was.at < 1) then
				local around, up = measure(head)
				st.room = { around = around, up = up, from = head, at = clock() }
			end
		else
			st.room = nil
		end
		st.wantMax = PlayerCamera.zoomFor(inside, st.room and st.room.around, st.room and st.room.up)
	end
	local want = st.wantMax or PlayerCamera.CITY_MAX
	-- (a camera further out than the new limit is drawn in at a walking pace, never snapped;
	-- one already inside it isn't touched; a higher limit is let out at once)
	local curMax = math.min(st.maxZoom or p.CameraMaxZoomDistance, actual + 0.5)
	local nextMax = if want < curMax then math.max(want, curMax - 28 * dt) else math.min(want,(st.maxZoom or want)+36*dt)
	if math.abs(nextMax - (st.maxZoom or -1)) > 1e-3 then
		st.maxZoom = nextMax
		pcall(function()
			p.CameraMinZoomDistance = math.min(PlayerCamera.MIN, nextMax - 1)
			p.CameraMaxZoomDistance = nextMax
		end)
	end
end

-- ── the two steps round Roblox's camera ────────────────────────────────────────────────
function PlayerCamera.pre()
	local c = Workspace.CurrentCamera
	if c and st.wrote and st.base then
		local now = c.CFrame
		local w = st.wrote
		-- (a Gate is some 7,000 studs from the middle of the world, where a place is only true to about 0.001: looser than
		-- that, or in a shaking fight the lean stays on and adds up until the camera lies on the floor)
		if (now.Position - w.Position).Magnitude < 0.04 and now.LookVector:Dot(w.LookVector) > 0.9999 then
			c.CFrame = st.base
		end
	end
	st.wrote, st.base = nil, nil
	if c and st.fovWrote then
		if math.abs(c.FieldOfView - st.fovWrote) < 1e-3 then
			c.FieldOfView = st.fovWrote - st.fovDid
		end
		st.fovWrote = nil
	end
end
-- the game's own shift lock (client/ShiftLock), when this client has it
local ShiftLock: any = nil
local function shiftLock(): any
	if ShiftLock == nil then
		local ok, m = pcall(function()
			return require(script.Parent:FindFirstChild("ShiftLock") :: any)
		end)
		ShiftLock = if ok and m then m else false
	end
	return ShiftLock
end
local FightCam: any = nil
local function fightCam(): any
	if FightCam == nil then
		local ok, m = pcall(function()
			return require(script.Parent:FindFirstChild("FightCam") :: any)
		end)
		FightCam = if ok and m then m else false
	end
	return FightCam
end
local function approach(cur: number, want: number, rate: number, dt: number): number
	return cur + (want - cur) * math.min(1, dt * rate)
end
-- the way the player really looks: Roblox's own camera, without what is laid over it (a shot of client/FightCam turns
-- the picture by up to 40 degrees and gives it back)
function PlayerCamera.look(): CFrame?
	local c = Workspace.CurrentCamera
	if c and st.wrote and st.base then
		return st.base
	end
	return c and c.CFrame
end
function PlayerCamera.post(dt: number)
	dt = math.min(dt, 0.1)
	local c = Workspace.CurrentCamera
	if not c or not st.active then
		return
	end
	local blocked = (opts.blocked and opts.blocked()) or c.CameraType ~= Enum.CameraType.Custom
	local p = Players.LocalPlayer
	local ch = p and p.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if blocked or not root then
		st.shoulder, st.lift, st.tilt, st.pull, st.over, st.fight = 0, 0, 0, 0, 0, 0
		st.lagAt, st.fovAdd, st.keep = nil, 0, nil
		st.reach, st.shy, st.glide, st.headWas = nil, 1, nil, nil
		if fightCam() then
			FightCam.clear()
		end
		local SL = shiftLock()
		if SL then
			pcall(SL.step, dt, c, ch, true, false)
		end
		return
	end
	local head = root.CFrame.Position + UP * 1.5
	local okF, focus = pcall(function()
		return c.Focus.Position
	end)
	if not okF or typeof(focus) ~= "Vector3" or (focus - head).Magnitude > 12 then
		focus = head
	end
	stepZoom(dt, head, (c.CFrame.Position - focus).Magnitude)
	local touch = opts.input and opts.input() == "touch"
	local target = opts.target and opts.target()
	local troot = target and (target.PrimaryPart or target:FindFirstChild("HumanoidRootPart"))
	-- 0. the shift lock (the mouse, the Hunter's facing; the shoulder it wants), and the feel of
	-- speed: the view a little wider at a sprint
	local shiftShoulder = 0
	local SL = shiftLock()
	if SL then
		local okS, sh = pcall(SL.step, dt, c, ch, false, troot ~= nil)
		shiftShoulder = if okS and type(sh) == "number" then sh else 0
	end
	st.shift = shiftShoulder
	local speed = 0
	pcall(function()
		local v = root.AssemblyLinearVelocity
		speed = Vector3.new(v.X, 0, v.Z).Magnitude
	end)
	-- (and wider yet the faster a beast carries you: client/Saddle)
	local wantFov = if PlayerCamera.fx.fov then PlayerCamera.SPRINT_FOV * math.clamp((speed - 18) / 5, 0, 1) + PlayerCamera.GALLOP_FOV * math.clamp((speed - 56) / 34, 0, 1) else 0
	st.fovAdd = approach(st.fovAdd, wantFov, 4, dt)
	if st.fovAdd > 0.05 then
		local fov = math.clamp(c.FieldOfView + st.fovAdd, 20, 110)
		st.fovDid = fov - c.FieldOfView
		c.FieldOfView = fov
		st.fovWrote = fov
	end
	-- (an ultimate being shown: nothing else turns the picture then, and a move that takes you through the air or puts
	-- you down elsewhere carries the camera there instead of cutting to it. Down or dead: it is let go of)
	local shot = fightCam() and FightCam.shot and FightCam.shot() or false
	if shot then
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health <= 0 then
			FightCam.release()
		end
		local was = st.headWas
		local gone = was and (was - head).Magnitude or 0
		if was and gone > PlayerCamera.GLIDE.from and gone < PlayerCamera.GLIDE.to then
			st.glide = (st.glide or Vector3.zero) + was - head
		end
	end
	st.headWas = head
	if st.glide then
		st.glide *= math.exp(-dt * PlayerCamera.GLIDE.rate)
		if st.glide.Magnitude < 0.05 then
			st.glide = nil
		end
	end
	-- (the camera a moment behind the Hunter: it eases after a start, a stop, a jump)
	local lag = Vector3.zero
	if PlayerCamera.fx.lag then
		if st.lagAt and (st.lagAt - head).Magnitude < 10 then
			st.lagAt = st.lagAt:Lerp(head, 1 - math.exp(-dt * PlayerCamera.LAG_RATE))
			lag = st.lagAt - head
			if lag.Magnitude > PlayerCamera.LAG_MAX then
				lag = lag.Unit * PlayerCamera.LAG_MAX
				st.lagAt = head + lag
			end
		else
			st.lagAt = head
		end
	else
		st.lagAt = nil
	end
	-- (a house's wall behind you: in at once, out again at a walk, as with any other wall)
	local out = c.CFrame.Position - focus
	local far = out.Magnitude
	local free = if far > 0.6 then past("house", function(list)
		return hiddenWall(focus, out * ((far + PlayerCamera.CLEAR + 2) / far), list)
	end) else nil
	local keep = math.min(far, free or far)
	if st.keep and keep > st.keep then
		keep = math.min(keep, st.keep + 45 * dt)
	end
	st.keep = if keep < far then keep else nil
	-- 1. the lock's assist: turns the heading (the player's own, kept), only while they don't
	if troot and not shot and clock() - st.lastInput > 0.8 then
		local cf = c.CFrame
		local look = flat(cf.LookVector)
		-- (the way from you to it, so it is kept ahead of you; right on top of you that way means nothing,
		-- and it is the camera's own)
		local gap = troot.CFrame.Position - focus
		local to = flat(if Vector3.new(gap.X, 0, gap.Z).Magnitude > 4 then gap else troot.CFrame.Position - cf.Position)
		if look and to then
			local ang = math.atan2(look:Cross(to).Y, look:Dot(to))
			local dead = math.rad(14)
			if math.abs(ang) > dead then
				local excess = ang - dead * math.sign(ang)
				local turn = math.clamp(excess * math.min(1, dt * 5), -math.rad(150) * dt, math.rad(150) * dt)
				c.CFrame = CFrame.new(focus) * CFrame.Angles(0, turn, 0) * CFrame.new(-focus) * c.CFrame
				st.assisted += 1
			end
		end
	end
	-- 2. the framing, wanted: the shoulder when locked, a big boss's tilt and draw back
	local wantShoulder = math.max(shiftShoulder, if troot then (if touch then PlayerCamera.SHOULDER_TOUCH else PlayerCamera.SHOULDER) else 0)
	local wantTilt, wantPull = 0, 0
	local boss = opts.boss and opts.boss()
	if not boss and target and target:GetAttribute("Boss") then
		boss = target
	end
	if boss then
		local h, mid = heightOf(boss)
		local info = sizes[boss]
		if mid and h >= 10 then
			local d = (Vector3.new(mid.X, 0, mid.Z) - Vector3.new(root.CFrame.Position.X, 0, root.CFrame.Position.Z)).Magnitude
			local near = math.clamp(1 - (d - h * 1.5) / (h * 1.5 + 40), 0, 1)
			if near > 0 then
				local top = Vector3.new(mid.X, info.top, mid.Z)
				local rel = c.CFrame:PointToObjectSpace(top)
				if rel.Z < 0 then
					local angUp = math.atan2(rel.Y, -rel.Z)
					local half = math.rad(c.FieldOfView / 2)
					local over = angUp - half * 0.8
					if over > 0 then
						wantTilt = math.min(math.rad(12), over * 0.8) * near
					end
				end
				wantPull = math.clamp((h - 8) * 0.3, 0, 10) * near
			end
		end
	end
	-- (never past looking straight up)
	local pitch = math.asin(math.clamp(c.CFrame.LookVector.Y, -1, 1))
	wantTilt = math.min(wantTilt, math.max(0, math.rad(75) - pitch))
    if pitch<math.rad(-12) then wantTilt=0 wantPull=0 end
	if boss then
		local G = PlayerCamera.BOSS
		local h, mid = heightOf(boss)
		if mid and h >= G.least then
			local d = (Vector3.new(mid.X, 0, mid.Z) - Vector3.new(root.CFrame.Position.X, 0, root.CFrame.Position.Z)).Magnitude
			local rel = c.CFrame:PointToObjectSpace(Vector3.new(mid.X, sizes[boss].top, mid.Z))
			if d < h * 1.6 + 8 and rel.Z < 0 then
				local need = rel.Y / math.tan(math.rad(c.FieldOfView / 2) * G.edge) + rel.Z
				local steep = math.clamp((math.deg(pitch) - G.high) / (G.from - G.high), 0, 1)
				wantPull = math.max(wantPull, math.clamp(need, 0, if boss:GetAttribute("Giant") then G.giant else G.most) * steep)
			end
		end
	end
	st.shoulder = approach(st.shoulder, wantShoulder, 5, dt)
	st.lift = approach(st.lift, if troot or shiftShoulder > 0 then 0.35 else 0, 5, dt)
	st.tilt = approach(st.tilt, wantTilt, 2.5, dt)
	st.pull = approach(st.pull, wantPull, 2, dt)
	-- (a wall right behind you brings the camera to the back of your head, and your own back was the whole picture: the
	-- nearer it is, the higher it stands, and it looks over you at what you fight)
	local near = keep
	local B = PlayerCamera.FIGHT
	local foe = opts.foe and opts.foe()
	if foe and foe.Parent and foe.PrimaryPart and (foe.PrimaryPart.CFrame.Position - root.CFrame.Position).Magnitude < B.near and heightOf(foe) < B.tall then
		st.foeAt = clock()
		local up = B.up + B.more * math.clamp((B.own - heightOf(foe)) / (B.own - B.small), 0, 1)
		st.foeUp = approach(st.foeUp or up, up, 1.5, dt) -- (from a rat to an ogre, no jump)
	end
	-- (looked at from high above, it is seen anyway)
	local steep = math.clamp((math.deg(pitch) - B.low) / (B.from - B.low), 0, 1)
	st.fight = approach(st.fight, if clock() - (st.foeAt or -100) < B.hold then (st.foeUp or B.up) * steep else 0, B.rate, dt)
	st.over = approach(st.over, PlayerCamera.OVER.up * math.clamp((PlayerCamera.OVER.from - near) / (PlayerCamera.OVER.from - PlayerCamera.OVER.to), 0, 1), 7, dt)
	-- (a fight shot as in a film: client/FightCam)
	local show = if fightCam() then FightCam.step(dt) else nil
	local inRoom = indoors(ch :: Instance)
	if not show then
		st.shy = 1 -- (here, and not further down: one wall, once, and every ultimate after it was hardly turned at all)
	end
	if not show and not st.glide and not st.reach and st.shoulder < 0.01 and st.tilt < 1e-3 and st.pull < 0.01 and st.over < 0.01 and st.fight < 0.01 and lag.Magnitude < 0.01 and keep >= far and not inRoom then
		return
	end
	-- 3. put on (and taken off before Roblox's next update), out of walls
	local base = c.CFrame
	local at = if keep < far then base - base.LookVector * (keep - far) else base
	local want = at * CFrame.new(st.shoulder, st.lift, st.pull) * CFrame.Angles(st.tilt - math.rad(B.tip) * math.max(0, st.fight - st.over), 0, 0)
	want = want + lag + Vector3.yAxis * math.max(st.over, st.fight)
	local slide = st.glide or Vector3.zero
	local function wallAt(at_: CFrame): (number, number?)
		local d = at_.Position - focus
		return d.Magnitude, if d.Magnitude > 0.5 then past("wall", function(list)
			return cast(focus, d, list, true)
		end) else nil
	end
	local ahead: number? = nil
	if show then
		-- (never nearer than your own shoulders, whatever it asks for)
		local room = math.max(0, (want.Position - focus).Magnitude - 6.5)
		local plain = want
		local function shown(share: number): CFrame
			local about = CFrame.new(focus) * CFrame.Angles(0, show.yaw * share, 0) * CFrame.new(-focus)
			return about * plain * CFrame.new(0, 0, math.max(-room, show.pull)) * CFrame.Angles(0, 0, show.roll) + Vector3.new(0, -show.drop * math.clamp(room / 4, 0, 1), 0) + slide
		end
		want = shown(st.shy or 1)
		-- (a wall where it wants to stand: it turns back toward your own view instead of being thrown at your back and
		-- out again, and stays there for as long as this one lasts)
		local far_, hit = wallAt(want)
		if hit and hit < far_ * 0.8 and math.abs(show.yaw) > 0.05 then
			st.shy = math.max(0, (st.shy or 1) - dt * 4)
			want = shown(st.shy)
		end
		-- (and a little further round than it is: a wall it is about to meet draws it in before it gets there)
		if math.abs(show.yaw) > 0.05 then
			local _, h2 = wallAt(CFrame.new(focus) * CFrame.Angles(0, 0.16 * math.sign(show.yaw), 0) * CFrame.new(-focus) * want)
			ahead = h2
		end
	else
		want += slide
	end
	if inRoom then
		-- (at home: it stays inside the room, client/RoomCamera)
		st.reach = nil
		-- (you stand still and look the same way: the same place as a moment ago, and not thirty rays for it)
		local m = st.roomAt
		if not (m and clock() - m.t < 0.25 and clock() >= m.t and (m.focus - focus).Magnitude < 0.01 and (m.want.Position - want.Position).Magnitude < 0.02 and m.want.LookVector:Dot(want.LookVector) > 0.99999) then
			m = { t = clock(), focus = focus, want = want, at = inRoom.fit(focus, want.Position, roomRay(ignoreList()), want) }
			st.roomAt = m
		end
		want = want - want.Position + m.at
	else
		-- (in front of a wall at once, and away from it again at a walk: out as quickly as in, the camera jumped at every pillar)
		local all, hit = wallAt(want)
		local reach = if hit and hit < all then math.max(0.5, hit - 0.7) else all
		if ahead and ahead - 0.7 < reach then
			reach = math.min(reach, math.max(0.5, ahead - 0.7, (st.reach or all) - PlayerCamera.OUT * dt))
		end
		if st.reach and reach > st.reach then
			reach = math.min(reach, st.reach + PlayerCamera.OUT * dt)
		end
		st.reach = if reach < all - 1e-3 then reach else nil
		if st.reach then
			want = want - want.Position + focus + (want.Position - focus).Unit * reach
		end
	end
	c.CFrame = want
	st.base, st.wrote = base, want
end

-- ── the player's own hand on the camera (the assist lets go) ─────────────────────────────
local function watchInput()
	pcall(function()
		UserInputService.InputChanged:Connect(function(input, gp)
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseWheel then
				st.lastInput = clock()
			elseif t == Enum.UserInputType.MouseMovement then
				if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then
					st.lastInput = clock()
				end
			elseif t == Enum.UserInputType.Touch then
				if not gp then
					st.lastInput = clock()
				end
			elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
				if input.Position.Magnitude > 0.2 then
					st.lastInput = clock()
				end
			end
		end)
	end)
end
-- (tests: the player turned the camera)
function PlayerCamera.touched()
	st.lastInput = clock()
end

function PlayerCamera.start(o: any)
	for k, v in o or {} do
		opts[k] = v
	end
	if st.started then
		return
	end
	st.started = true
	watchInput()
end
local function bind()
	if st.bound then
		return
	end
	st.bound = true
	pcall(function()
		local base = Enum.RenderPriority.Camera.Value
		RunService:BindToRenderStep("PlayerCameraOff", base - 1, function()
			pcall(PlayerCamera.pre)
		end)
		RunService:BindToRenderStep("PlayerCameraOn", base + 1, function(dt)
			local ok, err = pcall(PlayerCamera.post, dt)
			if not ok then
				st.wrote, st.base = nil, nil
				warn("[PlayerCamera] " .. tostring(err))
			end
		end)
	end)
end
local function unbind()
	if not st.bound then
		return
	end
	st.bound = false
	pcall(function()
		RunService:UnbindFromRenderStep("PlayerCameraOff")
		RunService:UnbindFromRenderStep("PlayerCameraOn")
	end)
end
function PlayerCamera.setActive(on: boolean)
	if on == st.active then
		return
	end
	st.active = on
	local p = Players.LocalPlayer
	if on then
		if opts.sync then
			pcall(opts.sync)
		end
		pcall(function()
			st.saved = { min = p.CameraMinZoomDistance, max = p.CameraMaxZoomDistance }
		end)
		st.maxZoom, st.wantMax, st.probeAt = nil, nil, -10
		bind()
	else
		PlayerCamera.pre()
		unbind()
		if fightCam() then
			FightCam.clear()
		end
		st.shoulder, st.lift, st.tilt, st.pull, st.over, st.fight = 0, 0, 0, 0, 0, 0
		st.lagAt, st.fovAdd, st.keep = nil, 0, nil
		st.reach, st.shy, st.glide, st.headWas = nil, 1, nil, nil
		local SL = shiftLock()
		if SL then
			pcall(SL.release)
		end
		local s = st.saved
		st.saved = nil
		if s and p then
			pcall(function()
				p.CameraMaxZoomDistance = s.max
				p.CameraMinZoomDistance = s.min
			end)
		end
	end
end

function PlayerCamera.isOn(): boolean
	return st.active == true
end

-- the field of view answers your own moves (client/CombatFx.punch: negative widens)
local CombatFx: any = nil
function PlayerCamera.kick(kind: string)
	if CombatFx == nil then
		local ok, m = pcall(function()
			return require(script.Parent:FindFirstChild("CombatFx") :: any)
		end)
		CombatFx = if ok and m then m else false
	end
	if not CombatFx then
		return
	end
	local deg = ({ dodge = -3, roll = -2.5, dash = -4, airdash = -5, slide = -5, plunge = -8, land = 5 })[kind]
	if deg and (PlayerCamera.fx.fov or kind == "plunge" or kind == "land") then
		CombatFx.safe("punch", deg)
	end
end
-- your Hunter landed: a small shake, bigger from a long fall (off: PlayerCamera.fx.landShake)
function PlayerCamera.landed(power: number, hard: boolean?)
	if not PlayerCamera.fx.landShake or not st.active then
		return
	end
	local amount = if hard then 0.5 elseif power > 0.05 then 0.1 + 0.25 * math.clamp(power, 0, 1) else 0
	st.lastLand = amount
	if amount <= 0 then
		return
	end
	if CombatFx == nil then
		PlayerCamera.kick("")
	end
	if CombatFx then
		CombatFx.safe("shake", amount)
	end
end

return PlayerCamera
