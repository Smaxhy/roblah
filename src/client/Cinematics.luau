--[[
	CUTSCENES IN THE LIVE CITY AND ITS DUNGEONS (BitLeveling): the shot system they're filmed
	with, and every cutscene the game plays there. (client/PlayerCamera is the camera the
	player drives the rest of the time.)

	THE CONTRACT. The server sends { fx = "cine", kind, at?, look?, title?, sub?, rank?, red?,
	hold?, ... } on the HunterLive remote and client/HunterLive hands it to Cinematics.play:
	  gateEnter    you step through the portal: a white-out, the Gate's swirl wrapping round the
	               camera, a sweeping reveal of the first room, "C-RANK GATE · <title>". A Red
	               Gate: the portal behind you turns red and seals. A High-Danger life's
	               (`danger`): "C-RANK GATE · HIGH-DANGER".
	  bossIntro    low and close on its feet, a crane up to its face as it roars, a fast pull back
	               to frame it against the room, the name slams in, then back to you facing it.
	               Big ones (a tall model, or `scale`) get a wider shot. It lasts the boss's own
	               `hold` (the server keeps it inert that long), cut to fit if it had to wait.
	  midBoss      the same, punchier: a whip pan to it, a push in as it roars, out over your
	               shoulder.
	  doorCloses   (a Double Dungeon: the party is in the Hollow) a whip round to the way back, a
	               slab of black stone grinding down over it, the dark, then slowly back round to
	               the room and its rules: "DOUBLE DUNGEON · THE DOOR CLOSES".
	  gateCleared  a beat of slow motion (hit-stop, the view narrowing), then the camera orbits
	               you: "GATE CLEARED".
	  gateFailed   the colour drains, a slow push out and up, a fade to black.
	  gateOpen     (the city) a whip pan to the rift tearing open in the street, people running
	               from it; two or three seconds, then back.
	  worldBoss    the street cracks and the camera shakes hard as the colossus rises: a low wide
	               shot and the banner.
	  eventStart   a flyover of `at` with the event's banner (no `at`: the banner alone).
	  (anything else) a generic shot: fly to `at`, a title card from title and sub.
	And two this client plays on its own:
	  rankUp       the life's Hunter rank went up (or it awakened, or re-awakened): light rises
	               round your character and the new rank's badge forms. Cinematics.seeRank hears
	               every rank the client learns (client/App's life, the character's Rank); it
	               plays the next time your character stands in the city.
	  duel         the arena's count-in: the camera between the two Hunters, on them, a whip to
	               you, out to both. client/HunterLive starts it on the first "duelCount" and the
	               "duelGo" cuts it.

	A CUTSCENE IS A PLAN: shots on a timeline (each a camera move eased over its length), cues
	(effects, sounds, the title card) at set times, and which way it hands the camera back.
	  moves     dolly, orbit, crane, push (in or out), whip pan, hold   (Cinematics.MOVES)
	  easing    smooth, inOut, out, in, outExpo, inExpo, inOutExpo, back  (Cinematics.EASE)
	  screen    letterbox bars; the title card in the Hunter look (the rank's badge and colour,
	            the title slamming in, a rule drawn under it); a banner; a badge forming; two
	            name plates and VS; a white or black flash; a vignette; the skip hint
	  lens      DepthOfField focus on the subject, the field of view (narrowed for slow motion,
	            kicked on a whip), ColorCorrection grading, a blur on a whip pan; client/CombatFx's
	            shake still lands on top (and follows "Screen shake and flashes")
	The camera is checked against walls on every shot (rooms come in every size: the reveal
	and the pull back measure the room with rays rather than assume it).

	THE RULES.
	  - One at a time. Another arriving waits its turn, the fight's own beats first; a boss's
	    intro that had to wait is cut to what's left of its hold; a city one gone stale is
	    dropped; the same one twice is played once. A boss's intro cuts in on anything lesser.
	  - The city's spectacles (a Gate opening, a world boss, an event) don't take the camera
	    from someone fighting or inside a Gate: they get the banner alone, or nothing.
	  - Any key, a click, a tap, or a controller's B or Start skips (not in its first moment, so
	    a held attack doesn't), and the key that skipped does nothing else.
	  - The HUD, the controls and the camera come back as they were: the camera eases back to
	    your character from where the shot ended, facing what it was about. An error anywhere
	    puts everything back at once.
	  - "Cutscenes" (Settings): All, Fights only (the Gates' and the duel's beats), Off. "Cutscene
	    length": Short plays each one faster. Nothing here is sent to the server: a boss stays
	    inert for its own hold, not ours.

		Cinematics.configure({ root, hud, walking, where, busy, models, gateNear, settings, cast })
		Cinematics.play(data) -> (started: boolean, why: string)
		Cinematics.skip() / Cinematics.cut(kind?) / Cinematics.abort()
		Cinematics.active() / Cinematics.blocking() / Cinematics.current() / Cinematics.ui()
		Cinematics.seeRank(rank, opts?) / Cinematics.lifeChanged(old, new) / Cinematics.tryPending()
		Cinematics.duelCount(d) / Cinematics.duelInfo(arena)
		Cinematics.plan(data) -> the plan, unplayed (tests, the contact sheet)
		Cinematics.step(dt) / Cinematics.undo()   -- the two render steps (tests drive them)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local Cinematics = {}

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local UP = Vector3.new(0, 1, 0)
local GOLD = Color3.fromRGB(255, 206, 110)
local RED = Color3.fromRGB(255, 64, 70)
local GREY = Color3.fromRGB(150, 156, 170)
local LETTERS = { "E", "D", "C", "B", "A", "S" }
local GRACE = 0.35 -- (seconds before input can skip)

-- the kinds: how much each matters (a higher one goes first; a boss's cuts in), whether it's
-- one of a fight's own beats ("Fights only"), whether it's the city's (never inside a Gate)
local KINDS = {
	bossIntro = { prio = 9, fight = true, urgent = true },
	midBoss = { prio = 8, fight = true, urgent = true },
	gateEnter = { prio = 7, fight = true },
	doorCloses = { prio = 7, fight = true },
	gateFailed = { prio = 6, fight = true },
	gateCleared = { prio = 6, fight = true },
	duel = { prio = 6, fight = true },
	worldBoss = { prio = 5, city = true },
	gateOpen = { prio = 3, city = true },
	eventStart = { prio = 3, city = true },
	rankUp = { prio = 2 },
	generic = { prio = 1 },
}
Cinematics.KINDS = KINDS

-- ── what's around it (lazily: a missing piece never stops a cutscene) ─────────────────
local cfg: any = {}
function Cinematics.configure(o: any)
	for k, v in o or {} do
		cfg[k] = v
	end
end
local mods: { [string]: any } = {}
local function mod(path: string): any
	local m = mods[path]
	if m == nil then
		local ok, got = pcall(function()
			local inst: any = script.Parent
			for name in string.gmatch(path, "[^/]+") do
				inst = inst and inst:FindFirstChild(name)
			end
			return if inst then require(inst) else nil
		end)
		m = if ok and got then got else false
		mods[path] = m
	end
	return m or nil
end
local function call(path: string, fn: string, ...): any
	local m = mod(path)
	local f = m and m[fn]
	if type(f) ~= "function" then
		return nil
	end
	local ok, res = pcall(f, ...)
	return if ok then res else nil
end
-- (Studio's health block: each kind of cutscene that plays says so once, OK or FAILED and why)
local HealthMod: any = nil
local function report(kind: string?, ok: boolean, note: string?)
	if HealthMod == nil then
		local found = pcall(function()
			local ls = game:GetService("ReplicatedStorage"):FindFirstChild("LifeSim")
			local h = ls and ls:FindFirstChild("Hunter")
			local m = h and h:FindFirstChild("Health")
			HealthMod = if m then require(m :: any) else false
		end)
		if not found then
			HealthMod = false
		end
	end
	if not HealthMod then
		return
	end
	local name = "cutscene " .. tostring(kind or "?")
	pcall(function()
		if ok then
			HealthMod.seen(name, note)
		else
			HealthMod.fail(name, note)
		end
	end)
end
Cinematics._report = report

local function new(className: string, props: any, parent: Instance?): any
	local inst = Instance.new(className)
	for k, v in props do
		(inst :: any)[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end
local function clock(): number
	return (cfg.clock and cfg.clock()) or os.clock()
end

-- ── the player's own settings (client/App's, or what a test says) ─────────────────────
function Cinematics.settings(): any
	if cfg.settings then
		local ok, s = pcall(cfg.settings)
		return if ok and type(s) == "table" then s else {}
	end
	local ok, s = pcall(function()
		local App = mod("App")
		local ctx = App and App.ctx
		return ctx and ctx.state and ctx.state.meta and ctx.state.meta.settings
	end)
	return if ok and type(s) == "table" then s else {}
end
-- "full" | "fights" | "off" (and "short", if the server ever keeps it there)
function Cinematics.mode(): string
	local m = Cinematics.settings().cutscenes
	return if m == "off" or m == "fights" or m == "short" then m else "full"
end
-- the "Cutscene length" and "Camera shake" choices (client/UI/Settings) live on Kit for the
-- session; a saved one (if the server keeps them) fills them in the first time
function Cinematics.syncPrefs()
	local Kit = mod("UI/Kit")
	if not Kit then
		return
	end
	local s = Cinematics.settings()
	if Kit.cineLength == nil and (s.cineLength == "short" or s.cineLength == "full") then
		Kit.cineLength = s.cineLength
	end
	if Kit.shakeScale == nil and type(s.camShake) == "string" then
		Kit.cameraShake = s.camShake
		Kit.shakeScale = ({ full = 1, gentle = 0.45, off = 0 })[s.camShake]
	end
end
local function isShort(): boolean
	if Cinematics.mode() == "short" then
		return true
	end
	local Kit = mod("UI/Kit")
	return (Kit and Kit.cineLength == "short") or Cinematics.settings().cineLength == "short"
end

-- ── easing ─────────────────────────────────────────────────────────────────────────────
local EASE: { [string]: (number) -> number } = {}
EASE.linear = function(k)
	return k
end
EASE.smooth = function(k)
	return k * k * (3 - 2 * k)
end
EASE.inOut = function(k)
	return if k < 0.5 then 4 * k * k * k else 1 - (-2 * k + 2) ^ 3 / 2
end
EASE.out = function(k)
	return 1 - (1 - k) ^ 3
end
EASE["in"] = function(k)
	return k * k * k
end
EASE.outExpo = function(k)
	return if k >= 1 then 1 else 1 - 2 ^ (-10 * k)
end
EASE.inExpo = function(k)
	return if k <= 0 then 0 else 2 ^ (10 * k - 10)
end
EASE.inOutExpo = function(k)
	if k <= 0 or k >= 1 then
		return k
	end
	return if k < 0.5 then 2 ^ (20 * k - 10) / 2 else (2 - 2 ^ (-20 * k + 10)) / 2
end
EASE.back = function(k)
	local s = 1.70158
	local u = k - 1
	return 1 + (s + 1) * u * u * u + s * u * u
end
Cinematics.EASE = EASE
local function ease(name: string?, k: number): number
	k = math.clamp(k, 0, 1)
	local f = EASE[name or "smooth"] or EASE.smooth
	return f(k)
end
local function lerp(a: number, b: number, k: number): number
	return a + (b - a) * k
end

-- ── geometry ───────────────────────────────────────────────────────────────────────────
local function v3(t: any): Vector3?
	if typeof(t) == "Vector3" then
		return t
	end
	if type(t) == "table" then
		local x, y, z = t[1] or t.x or t.X, t[2] or t.y or t.Y, t[3] or t.z or t.Z
		if type(x) == "number" and type(y) == "number" and type(z) == "number" then
			return Vector3.new(x, y, z)
		end
	end
	return nil
end
local function flat(v: Vector3?): Vector3?
	if not v then
		return nil
	end
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else nil
end
-- a camera at `eye` looking at `at` (built from its axes: right everywhere, rolled if asked)
local function aim(eye: Vector3, at: Vector3, roll: number?): CFrame
	local d = at - eye
	if d.Magnitude < 1e-3 then
		return CFrame.new(eye)
	end
	local look = d.Unit
	local right = look:Cross(UP)
	right = if right.Magnitude < 1e-3 then Vector3.new(1, 0, 0) else right.Unit
	local up = right:Cross(look)
	local cf = CFrame.fromMatrix(eye, right, up, -look)
	if roll and roll ~= 0 then
		cf = cf * CFrame.Angles(0, 0, roll)
	end
	return cf
end
Cinematics.aim = aim
local function rankOf(r: any): number
	local n = tonumber(r)
	if n then
		return math.clamp(math.floor(n), 1, 6)
	end
	local Theme = mod("UI/Theme")
	return (Theme and Theme.rankIndex and Theme.rankIndex(r)) or 3
end
local function rankColor(rank: number, red: boolean?): Color3
	if red then
		return RED
	end
	local Theme = mod("UI/Theme")
	return (Theme and Theme.rankColors and Theme.rankColors[rank]) or Color3.fromRGB(92, 164, 255)
end

-- the world, asked with rays: a test (or a place with no physics) can answer with cfg.cast
local function ignoreList(extra: { any }?): { Instance }
	local list = {}
	pcall(function()
		for _, p in Players:GetPlayers() do
			if p.Character then
				table.insert(list, p.Character)
			end
		end
	end)
	if cfg.root then
		table.insert(list, cfg.root)
	end
	for _, x in extra or {} do
		if x then
			table.insert(list, x)
		end
	end
	return list
end
local function cast(from: Vector3, dir: Vector3, ignore: { Instance }?): number?
	if cfg.cast then
		local ok, d = pcall(cfg.cast, from, dir)
		return if ok and type(d) == "number" then d else nil
	end
	local ok, hit = pcall(function()
		local p = RaycastParams.new()
		p.FilterType = Enum.RaycastFilterType.Exclude
		p.FilterDescendantsInstances = ignore or {}
		pcall(function()
			p.RespectCanCollide = true
		end)
		return Workspace:Raycast(from, dir, p)
	end)
	if ok and hit then
		return (hit.Position - from).Magnitude
	end
	return nil
end
local function probe(from: Vector3, dir: Vector3, max: number, ignore: { Instance }?): number
	local d = cast(from, dir.Unit * max, ignore)
	return if d then d else max
end
local function groundY(p: Vector3, ignore: { Instance }?): number
	local d = cast(p + UP * 4, UP * -60, ignore)
	return if d then p.Y + 4 - d else p.Y - 3
end
-- (the camera never ends up in a wall: pulled in front of whatever is between it and its subject)
local function clearEye(focus: Vector3, eye: Vector3, ignore: { Instance }?): Vector3
	local d = eye - focus
	local len = d.Magnitude
	if len < 0.6 then
		return eye
	end
	local hit = cast(focus, d, ignore)
	if hit and hit < len then
		return focus + d.Unit * math.max(0.6, hit - 1)
	end
	return eye
end
Cinematics.clearEye = clearEye
-- a model's box: { center, size, bottom, top } (its parts' own boxes, turned as they are)
local function bounds(model: Instance?): any
	if not model then
		return nil
	end
	local lo, hi = nil :: Vector3?, nil :: Vector3?
	local n = 0
	pcall(function()
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.98 then
				n += 1
				if n > 400 then
					break
				end
				local cf = d.CFrame
				local h = d.Size * 0.5
				local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
				local e = Vector3.new(
					math.abs(r.X) * h.X + math.abs(u.X) * h.Y + math.abs(l.X) * h.Z,
					math.abs(r.Y) * h.X + math.abs(u.Y) * h.Y + math.abs(l.Y) * h.Z,
					math.abs(r.Z) * h.X + math.abs(u.Z) * h.Y + math.abs(l.Z) * h.Z
				)
				local p = cf.Position
				lo = if lo then lo:Min(p - e) else p - e
				hi = if hi then hi:Max(p + e) else p + e
			end
		end
	end)
	if not lo or not hi then
		return nil
	end
	local lo3, hi3 = lo :: Vector3, hi :: Vector3
	return { center = (lo3 + hi3) / 2, size = hi3 - lo3, bottom = lo3.Y, top = hi3.Y }
end
Cinematics.bounds = bounds
local function rootOf(m: any): BasePart?
	if not m then
		return nil
	end
	local ok, r = pcall(function()
		return m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")
	end)
	return if ok then r else nil
end
-- the monster at a spot: the live city's NPCs, and every model HunterLive knows of
local function modelNear(at: Vector3, attr: string?, reach: number): Instance?
	local best, bd = nil, reach
	local function consider(m: any)
		local r = rootOf(m)
		if r and (not attr or m:GetAttribute(attr)) then
			local d = (r.CFrame.Position - at).Magnitude
			if d < bd then
				best, bd = m, d
			end
		end
	end
	pcall(function()
		local world = Workspace:FindFirstChild("BitLevelingLive")
		local folder = world and world:FindFirstChild("LiveNPCs")
		for _, m in (if folder then folder:GetChildren() else {}) do
			consider(m)
		end
	end)
	if cfg.models then
		pcall(function()
			for m, v in cfg.models() or {} do
				consider(if typeof(m) == "Instance" then m else v)
			end
		end)
	end
	return best
end
local function me(): (Model?, BasePart?, Humanoid?)
	local p = Players.LocalPlayer
	local ch = p and p.Character
	if not ch then
		return nil, nil, nil
	end
	local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = ch:FindFirstChildOfClass("Humanoid")
	return ch, root, hum
end

-- ── camera moves: each a function of eased progress k -> (eye, target) ──────────────────
local MOVES = {}
-- the camera slides from one place to another, its eye on a target that may move too
function MOVES.dolly(eye0: Vector3, eye1: Vector3, at0: Vector3, at1: Vector3?)
	local a1 = at1 or at0
	return function(k: number)
		return eye0:Lerp(eye1, k), at0:Lerp(a1, k)
	end
end
-- round a centre (angles in radians, from +X toward +Z), radius and height easing as it goes
function MOVES.orbit(center: Vector3, a0: number, a1: number, r0: number, r1: number, h0: number, h1: number, at0: Vector3?, at1: Vector3?)
	local t0 = at0 or center
	local t1 = at1 or t0
	return function(k: number)
		local a = lerp(a0, a1, k)
		local r = lerp(r0, r1, k)
		return center + Vector3.new(math.cos(a) * r, lerp(h0, h1, k), math.sin(a) * r), t0:Lerp(t1, k)
	end
end
-- a crane: the camera rises (or sinks) on its arm while it tilts to follow
function MOVES.crane(base: Vector3, y0: number, y1: number, at0: Vector3, at1: Vector3?)
	local a1 = at1 or at0
	return function(k: number)
		return base + UP * lerp(y0, y1, k), at0:Lerp(a1, k)
	end
end
-- along the line to the target, from one distance to another (a push in, or a pull out)
function MOVES.push(at: Vector3, dir: Vector3, d0: number, d1: number, lift0: number?, lift1: number?)
	local u = if dir.Magnitude > 1e-3 then dir.Unit else Vector3.new(0, 0, 1)
	local l0 = lift0 or 0
	local l1 = lift1 or l0
	return function(k: number)
		return at + u * lerp(d0, d1, k) + UP * lerp(l0, l1, k), at
	end
end
-- a whip pan: the camera swings from one target to the other, fast (round, not through the
-- eye: a target behind it swings round); it may drift from one spot to another as it does
function MOVES.whip(eye0: Vector3, at0: Vector3, at1: Vector3, eye1: Vector3?)
	local e1 = eye1 or eye0
	local d0, d1 = at0 - eye0, at1 - e1
	local r0, r1 = math.max(1, d0.Magnitude), math.max(1, d1.Magnitude)
	local y0, y1 = math.atan2(d0.X, d0.Z), math.atan2(d1.X, d1.Z)
	local dy = (y1 - y0 + math.pi) % (math.pi * 2) - math.pi
	local p0 = math.asin(math.clamp(d0.Y / r0, -1, 1))
	local p1 = math.asin(math.clamp(d1.Y / r1, -1, 1))
	return function(k: number)
		local yaw = y0 + dy * k
		local pitch = lerp(p0, p1, k)
		local dir = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch))
		local eye = eye0:Lerp(e1, k)
		return eye, eye + dir * lerp(r0, r1, k)
	end
end
function MOVES.hold(eye: Vector3, at: Vector3, drift: Vector3?)
	local dv = drift or Vector3.zero
	return function(k: number)
		return eye + dv * k, at
	end
end
Cinematics.MOVES = MOVES

-- ── a plan: shots on a timeline, cues, how it hands back ─────────────────────────────────
local Plan = {}
Plan.__index = Plan
local function newPlan(kind: string): any
	return setmetatable({ kind = kind, shots = {}, cues = {}, length = 0, bars = 0.11, takeover = true, handBack = { keep = true }, followsMe = true, extra = {} }, Plan)
end
-- o: { ease, fov = { a, b }, roll = { a, b } (degrees), dof = { at?, radius, far, near }, blur, collide, focus }
function Plan:shot(dur: number, move: any, o: any?)
	local opt = o or {}
	table.insert(self.shots, { t0 = self.length, dur = dur, move = move, ease = opt.ease, fov = opt.fov, roll = opt.roll, dof = opt.dof, blur = opt.blur, collide = opt.collide ~= false, focus = opt.focus })
	self.length += dur
	return self
end
function Plan:at(t: number, f: () -> ())
	table.insert(self.cues, { t = t, f = f })
	return self
end
-- the whole plan sped up to fit `budget` seconds
function Plan:fit(budget: number)
	if budget <= 0 or self.length <= budget then
		return
	end
	local s = budget / self.length
	for _, sh in self.shots do
		sh.t0 *= s
		sh.dur *= s
	end
	for _, c in self.cues do
		c.t *= s
	end
	self.length = budget
	self.scaled = s
end
local function sample(plan: any, t: number): (any, number, Vector3, Vector3, number, number)
	local sh = plan.shots[#plan.shots]
	for _, s in plan.shots do
		if t < s.t0 + s.dur then
			sh = s
			break
		end
	end
	local k = math.clamp((t - sh.t0) / math.max(1e-3, sh.dur), 0, 1)
	local e = ease(sh.ease, k)
	local eye, at = sh.move(e)
	local fov = if sh.fov then lerp(sh.fov[1], sh.fov[2] or sh.fov[1], e) else 60
	local roll = if sh.roll then math.rad(lerp(sh.roll[1], sh.roll[2] or sh.roll[1], e)) else 0
	return sh, k, eye, at, fov, roll
end

-- ── the screen: bars, flashes, the title card, the skip hint ───────────────────────────
local ui: any = nil
local anims: { any } = {} -- the screen's and the world's own animations, on the cutscene's clock
local function anim(d: number, f: (number) -> (), done: (() -> ())?)
	table.insert(anims, { t = 0, d = math.max(1e-3, d), f = f, done = done })
end
local function stepAnims(dt: number)
	for i = #anims, 1, -1 do
		local a = anims[i]
		a.t += dt
		local k = math.clamp(a.t / a.d, 0, 1)
		local ok = pcall(a.f, k)
		if k >= 1 or not ok then
			table.remove(anims, i)
			if a.done then
				pcall(a.done)
			end
		end
	end
end
local function finishAnims()
	for _ = 1, 4 do
		local list = anims
		anims = {}
		for _, a in list do
			pcall(a.f, 1)
			if a.done then
				pcall(a.done)
			end
		end
		if #anims == 0 then
			break
		end
	end
end
local function viewport(): Vector2
	local ok, v = pcall(function()
		return Workspace.CurrentCamera.ViewportSize
	end)
	return if ok and typeof(v) == "Vector2" and v.X > 50 then v else Vector2.new(1280, 720)
end
local function inputKind(): string
	local CI = mod("CombatInput")
	local ok, k = pcall(function()
		return CI and CI.kind()
	end)
	return if ok and type(k) == "string" then k else "keys"
end

local function ensureUi(): any
	if ui and ui.gui.Parent then
		return ui
	end
	local ok, err = pcall(function()
		local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui") or Players.LocalPlayer:WaitForChild("PlayerGui", 5)
		local gui = new("ScreenGui", { Name = "HunterCinematics", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 60, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false }, pg)
		local top = new("Frame", { Name = "Top", BackgroundColor3 = BLACK, BorderSizePixel = 0, Size = UDim2.fromScale(1, 0), ZIndex = 4 }, gui)
		local bottom = new("Frame", { Name = "Bottom", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = BLACK, BorderSizePixel = 0, Size = UDim2.fromScale(1, 0), ZIndex = 4 }, gui)
		-- the vignette: four soft edges
		local vig = {}
		for _, side in { { 0, 0, 1, 0.3, 90 }, { 0, 0.7, 1, 0.3, -90 }, { 0, 0, 0.22, 1, 0 }, { 0.78, 0, 0.22, 1, 180 } } do
			local f = new("Frame", { BorderSizePixel = 0, BackgroundColor3 = BLACK, BackgroundTransparency = 1, Position = UDim2.fromScale(side[1], side[2]), Size = UDim2.fromScale(side[3], side[4]), ZIndex = 1 }, gui)
			new("UIGradient", { Rotation = side[5], Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }) }, f)
			table.insert(vig, f)
		end
		local flash = new("Frame", { Name = "Flash", BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 9 }, gui)
		local skip = new("TextButton", {
			Name = "Skip", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -10), Size = UDim2.fromOffset(150, 26),
			BackgroundTransparency = 1, Text = "SKIP  >", TextColor3 = Color3.fromRGB(220, 226, 240), TextTransparency = 1,
			FontFace = Font.fromEnum(Enum.Font.GothamBold), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 8, AutoButtonColor = false,
		}, gui)
		skip:SetAttribute("UiSound", "close")
		local hint = new("TextLabel", {
			Name = "Hint", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -110, 1, -12), Size = UDim2.fromOffset(220, 20),
			BackgroundTransparency = 1, Text = "", TextColor3 = Color3.fromRGB(150, 158, 178), TextTransparency = 1,
			FontFace = Font.fromEnum(Enum.Font.Gotham), TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 8,
		}, gui)
		pcall(function()
			skip.Activated:Connect(function()
				Cinematics.skip(true)
			end)
		end)
		ui = { gui = gui, top = top, bottom = bottom, vig = vig, flash = flash, skip = skip, hint = hint, bars = 0, vigK = 0, card = nil, cardState = nil }
	end)
	if not ok then
		warn("[Cinematics] screen: " .. tostring(err))
		return nil
	end
	return ui
end
-- (the screen goes once nothing's on it: the bars are in, the card is gone)
local owned: any = nil -- what was taken while cutscenes play (put back after the last)
local cur: any = nil -- the cutscene playing
local function maybeHide()
	if ui and not owned and not cur and not ui.card and ui.bars <= 0.002 then
		ui.gui.Enabled = false
	end
end
local function setBars(h: number)
	if not ui then
		return
	end
	ui.bars = h
	ui.top.Size = UDim2.fromScale(1, h)
	ui.bottom.Size = UDim2.fromScale(1, h)
end
local function barsTo(h: number, d: number)
	if not ui then
		return
	end
	local from = ui.bars
	anim(d, function(k)
		setBars(lerp(from, h, ease("out", k)))
	end, if h <= 0 then maybeHide else nil)
end
local function setVignette(k: number)
	if not ui then
		return
	end
	ui.vigK = k
	for _, f in ui.vig do
		f.BackgroundTransparency = 1 - math.clamp(k, 0, 1)
	end
end
-- the screen goes a colour and comes back: from `alpha` (1 = all of it) over `d` seconds
local function flash(color: Color3, alpha: number, d: number, hold: number?)
	if not ensureUi() then
		return
	end
	local f = ui.flash
	f.BackgroundColor3 = color
	f.BackgroundTransparency = 1 - alpha
	ui.flashState = { color = color, alpha = alpha }
	local wait = hold or 0
	anim(d + wait, function(k)
		local t = k * (d + wait)
		local a = if t < wait then alpha else alpha * (1 - ease("out", (t - wait) / d))
		f.BackgroundTransparency = 1 - a
		ui.flashState.alpha = a
	end)
end
-- the screen fades to a colour (and stays)
local function fadeTo(color: Color3, d: number)
	if not ensureUi() then
		return
	end
	local f = ui.flash
	f.BackgroundColor3 = color
	local from = 1 - f.BackgroundTransparency
	ui.flashState = { color = color, alpha = from }
	anim(d, function(k)
		local a = lerp(from, 1, ease("smooth", k))
		f.BackgroundTransparency = 1 - a
		ui.flashState.alpha = a
	end)
end

-- the text pieces of a card fade together: { inst, prop, base }
local function fader(list: { any }, alpha: number)
	for _, e in list do
		pcall(function()
			e[1][e[2]] = 1 - (1 - e[3]) * alpha
		end)
	end
end
local function clearCard()
	if ui and ui.card then
		pcall(function()
			ui.card:Destroy()
		end)
		ui.card = nil
	end
	if ui then
		ui.cardState = nil
	end
end
local function label(props: any, parent: Instance, fades: { any }): TextLabel
	props.BackgroundTransparency = 1
	props.TextTransparency = props.TextTransparency or 0
	local l = new("TextLabel", props, parent)
	table.insert(fades, { l, "TextTransparency", props.TextTransparency })
	return l
end
-- THE TITLE CARD, in the Hunter look. spec: { style = "slam" | "soft" | "banner" | "badge" |
-- "versus", kicker, title, sub, rank, red, color, hold, gate (a Gate's badge, not the rank's),
-- left / right (versus: { name, rank }) }
local function card(spec: any)
	if not ensureUi() then
		return
	end
	clearCard()
	local Theme = mod("UI/Theme")
	local HunterUi = mod("UI/HunterUi")
	local F = (Theme and Theme.fonts) or {}
	local display = F.display or Font.fromEnum(Enum.Font.GothamBlack)
	local displayMed = F.displayMed or Font.fromEnum(Enum.Font.GothamBold)
	local uiMed = F.uiMedium or Font.fromEnum(Enum.Font.GothamMedium)
	local style = spec.style or "slam"
	local rank = rankOf(spec.rank)
	local color = spec.color or rankColor(rank, spec.red)
	local hold = spec.hold or 2.2
	local vp = viewport()
	local s = math.clamp(vp.X / 1150, 0.62, 1.05)
	local bars = math.max(ui.bars, 0.06)
	local fades = {}
	local root = new("Frame", { Name = "Card", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, ui.gui)
	ui.card = root
	ui.cardState = { style = style, kicker = spec.kicker, title = spec.title, sub = spec.sub, color = color, rank = rank, red = spec.red == true, alpha = 0, scale = 1, top = spec.top == true, danger = spec.danger == true, aside = spec.right == true }
	local state = ui.cardState
	local body = new("Frame", { Name = "Body", BackgroundTransparency = 1, ZIndex = 5 }, root)
	local scale = new("UIScale", { Scale = s }, body)
	local function badge(size: number): Instance?
		if not HunterUi then
			return nil
		end
		local ok, b = pcall(function()
			if spec.gate then
				return HunterUi.gateBadge(rank, if spec.red then "red" else nil, size)
			end
			return HunterUi.rankBadge(rank, size)
		end)
		return if ok then b else nil
	end
	local inK, outK = 0.18, 0.35
	if style == "slam" or style == "soft" then
		-- a badge, the kicker in the rank's colour, the title, a rule drawn under it, the sub
		body.AnchorPoint = Vector2.new(0.5, if spec.top then 0 else 1)
		body.Position = if spec.top then UDim2.new(0.5, 0, 0.1, 0) else UDim2.new(0.5, 0, 1 - bars - 0.035, 0)
		body.Size = UDim2.fromOffset(820, 128)
		local b = badge(92)
		if b then
			(b :: any).AnchorPoint = Vector2.new(0, 0.5);
			(b :: any).Position = UDim2.new(0, 0, 0.5, 0)
			b.Parent = body
		end
		local x = if b then 110 else 0
		label({ Name = "Kicker", Position = UDim2.fromOffset(x, 2), Size = UDim2.new(1, -x, 0, 24), Text = string.upper(spec.kicker or ""), TextColor3 = color:Lerp(WHITE, 0.25), FontFace = displayMed, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6 }, body, fades)
		local title = label({ Name = "Title", Position = UDim2.fromOffset(x, 26), Size = UDim2.new(1, -x, 0, 58), Text = string.upper(spec.title or ""), TextColor3 = WHITE, FontFace = display, TextSize = 54, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7 }, body, fades)
		new("UITextSizeConstraint", { MaxTextSize = 56, MinTextSize = 18 }, title)
		local stroke = new("UIStroke", { Color = color:Lerp(BLACK, 0.55), Thickness = 2, Transparency = 0.2 }, title)
		table.insert(fades, { stroke, "Transparency", 0.2 })
		local rule = new("Frame", { Name = "Rule", Position = UDim2.fromOffset(x, 88), Size = UDim2.fromOffset(0, 3), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 6 }, body)
		table.insert(fades, { rule, "BackgroundTransparency", 0 })
		label({ Name = "Sub", Position = UDim2.fromOffset(x, 96), Size = UDim2.new(1, -x, 0, 24), Text = spec.sub or "", TextColor3 = Color3.fromRGB(196, 202, 218), FontFace = uiMed, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6 }, body, fades)
		fader(fades, 0)
		if style == "slam" then
			-- the slam: in from big, a white hit behind the title, the screen jolts
			scale.Scale = s * 1.9
			local hit = new("Frame", { Name = "Hit", Position = UDim2.fromOffset(x - 8, 22), Size = UDim2.new(1, 16 - x, 0, 66), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 5 }, body)
			anim(inK, function(k)
				local e = ease("outExpo", k)
				scale.Scale = s * lerp(1.9, 1, e)
				state.scale = lerp(1.9, 1, e)
				state.alpha = math.min(1, k * 1.6)
				fader(fades, state.alpha)
			end, function()
				hit.BackgroundTransparency = 0.15
				call("CombatFx", "shake", 0.35)
				call("UiSounds", "play", "slam")
				anim(0.3, function(k)
					hit.BackgroundTransparency = 0.15 + 0.85 * ease("out", k)
				end)
			end)
		else
			inK = 0.7
			anim(inK, function(k)
				state.alpha = ease("smooth", k)
				fader(fades, state.alpha)
			end)
		end
		anim(0.55, function(k)
			local e = ease("out", k)
			rule.Size = UDim2.new(e, -x * e, 0, 3)
		end)
	elseif style == "banner" then
		-- a band across the screen, slid in from the left, hazard-striped for danger
		body.AnchorPoint = Vector2.new(0.5, 0.5)
		local bandY = 0.7 - bars * 0.5
		body.Position = UDim2.fromScale(-0.6, bandY)
		body.Size = UDim2.new(1, 0, 0, 128)
		scale.Scale = 1
		local band = new("Frame", { Name = "Band", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 12, 22), BackgroundTransparency = 0.18, BorderSizePixel = 0, ZIndex = 5 }, body)
		table.insert(fades, { band, "BackgroundTransparency", 0.18 })
		for _, y in { 0, 1 } do
			local edge = new("Frame", { AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 6 }, body)
			table.insert(fades, { edge, "BackgroundTransparency", 0 })
		end
		if spec.danger and HunterUi then
			pcall(HunterUi.hazard, band, color, 8)
		end
		label({ Name = "Kicker", Position = UDim2.new(0, 0, 0, 12), Size = UDim2.new(1, 0, 0, 22), Text = string.upper(spec.kicker or ""), TextColor3 = color:Lerp(WHITE, 0.2), FontFace = displayMed, TextSize = 20 * s, ZIndex = 7 }, body, fades)
		local title = label({ Name = "Title", Position = UDim2.new(0.1, 0, 0, 34), Size = UDim2.new(0.8, 0, 0, 56), Text = string.upper(spec.title or ""), TextColor3 = WHITE, FontFace = display, TextSize = 52 * s, TextScaled = true, ZIndex = 7 }, body, fades)
		new("UITextSizeConstraint", { MaxTextSize = math.floor(54 * s), MinTextSize = 16 }, title)
		label({ Name = "Sub", Position = UDim2.new(0.1, 0, 0, 94), Size = UDim2.new(0.8, 0, 0, 22), Text = spec.sub or "", TextColor3 = Color3.fromRGB(196, 202, 218), FontFace = uiMed, TextSize = 17 * s, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 7 }, body, fades)
		inK = 0.4
		fader(fades, 0)
		anim(inK, function(k)
			body.Position = UDim2.fromScale(lerp(-0.6, 0.5, ease("outExpo", k)), bandY)
			state.alpha = math.min(1, k * 2)
			fader(fades, state.alpha)
		end)
		call("UiSounds", "play", "whoosh")
	elseif style == "badge" then
		-- the new rank's badge forms: it scales in out of a flash, rings run off it
		body.AnchorPoint = Vector2.new(0.5, 0.5)
		body.Position = if spec.right then UDim2.fromScale(0.68, 0.42) else UDim2.fromScale(0.5, 0.4)
		body.Size = UDim2.fromOffset(520, 300)
		local holder = new("Frame", { Name = "BadgeAt", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(160, 160), BackgroundTransparency = 1, ZIndex = 6 }, body)
		local bs = new("UIScale", { Scale = 3 }, holder)
		local b = badge(160)
		if b then
			b.Parent = holder
		end
		local rings = {}
		for i = 1, 2 do
			local r = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(150, 150), BackgroundTransparency = 1, ZIndex = 5 }, body)
			new("UICorner", { CornerRadius = UDim.new(1, 0) }, r)
			local st = new("UIStroke", { Color = color, Thickness = 4, Transparency = 1 }, r)
			rings[i] = { r, st }
		end
		label({ Name = "Kicker", Position = UDim2.new(0, 0, 0, 220), Size = UDim2.new(1, 0, 0, 24), Text = string.upper(spec.kicker or ""), TextColor3 = color:Lerp(WHITE, 0.3), FontFace = displayMed, TextSize = 22, ZIndex = 7 }, body, fades)
		local title = label({ Name = "Title", Position = UDim2.new(0, 0, 0, 244), Size = UDim2.new(1, 0, 0, 50), Text = string.upper(spec.title or ""), TextColor3 = WHITE, FontFace = display, TextSize = 46, ZIndex = 7 }, body, fades)
		new("UIStroke", { Color = color:Lerp(BLACK, 0.5), Thickness = 2 }, title)
		label({ Name = "Sub", Position = UDim2.new(0, 0, 0, 294), Size = UDim2.new(1, 0, 0, 22), Text = spec.sub or "", TextColor3 = Color3.fromRGB(200, 206, 222), FontFace = uiMed, TextSize = 17, ZIndex = 7 }, body, fades)
		inK = 0.45
		fader(fades, 0)
		anim(inK, function(k)
			local e = ease("back", k)
			bs.Scale = lerp(3, 1, ease("outExpo", k)) * (0.9 + 0.1 * e)
			state.scale = bs.Scale
			state.alpha = ease("smooth", k)
			fader(fades, state.alpha)
		end, function()
			call("UiSounds", "play", "rankUp")
			for i, rg in rings do
				anim(0.8 + i * 0.25, function(k)
					rg[1].Size = UDim2.fromOffset(150 + 260 * ease("out", k), 150 + 260 * ease("out", k))
					rg[2].Transparency = 0.1 + 0.9 * k
				end)
			end
		end)
	elseif style == "versus" then
		-- two name plates: theirs from the right, yours from the left, then VS
		body.Size = UDim2.fromScale(1, 1)
		local function plate(side: string, who: any, y: number, delay: number)
			if type(who) ~= "table" then
				return
			end
			local r = rankOf(who.rank)
			local c = rankColor(r)
			local left = side == "left"
			local p = new("Frame", { Name = if left then "You" else "Them", AnchorPoint = Vector2.new(if left then 0 else 1, 0.5), Position = UDim2.fromScale(if left then -0.5 else 1.5, y), Size = UDim2.fromOffset(440, 84), BackgroundColor3 = Color3.fromRGB(8, 12, 22), BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 5 }, body)
			table.insert(fades, { p, "BackgroundTransparency", 0.2 })
			new("Frame", { AnchorPoint = Vector2.new(if left then 0 else 1, 0), Position = UDim2.fromScale(if left then 0 else 1, 0), Size = UDim2.new(0, 5, 1, 0), BackgroundColor3 = c, BorderSizePixel = 0, ZIndex = 6 }, p)
			local okB, bdg = pcall(function()
				return HunterUi and HunterUi.rankBadge(r, 60)
			end)
			if okB and bdg then
				bdg.AnchorPoint = Vector2.new(if left then 0 else 1, 0.5)
				bdg.Position = UDim2.new(if left then 0 else 1, if left then 16 else -16, 0.5, 0)
				bdg.Parent = p
			end
			label({ Position = UDim2.fromOffset(if left then 88 else 16, 8), Size = UDim2.new(1, -104, 0, 44), Text = string.upper(tostring(who.name or "")), TextColor3 = WHITE, FontFace = display, TextSize = 40, TextScaled = true, TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right, ZIndex = 7 }, p, fades)
			label({ Position = UDim2.fromOffset(if left then 88 else 16, 52), Size = UDim2.new(1, -104, 0, 22), Text = LETTERS[r] .. "-RANK HUNTER", TextColor3 = c:Lerp(WHITE, 0.25), FontFace = displayMed, TextSize = 18, TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right, ZIndex = 7 }, p, fades)
			local t = 0
			anim(delay + 0.35, function(k)
				t = k * (delay + 0.35)
				local e = ease("outExpo", math.clamp((t - delay) / 0.35, 0, 1))
				p.Position = UDim2.fromScale(if left then lerp(-0.5, 0.05, e) else lerp(1.5, 0.95, e), y)
				if state[side] then
					state[side].k = e
				end
			end, function()
				call("UiSounds", "play", "card")
			end)
			state[side] = { name = who.name, rank = r, y = y, k = 0 }
		end
		plate("right", spec.right, 0.26, spec.rightAt or 0)
		plate("left", spec.left, 0.72, spec.leftAt or 1.1)
		local vs = label({ Name = "VS", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.fromOffset(160, 70), Text = "VS", TextColor3 = WHITE, FontFace = display, TextSize = 64, TextTransparency = 1, ZIndex = 8 }, body, {})
		table.insert(fades, { vs, "TextTransparency", 0 })
		new("UIStroke", { Color = RED, Thickness = 3 }, vs)
		local vsAt = spec.vsAt or 1.8
		anim(vsAt + 0.2, function(k)
			local t = k * (vsAt + 0.2)
			local e = math.clamp((t - vsAt) / 0.2, 0, 1)
			vs.TextTransparency = 1 - e
			vs.Rotation = lerp(-25, -6, ease("outExpo", e))
			state.vs = e
		end, function()
			call("CombatFx", "shake", 0.3)
		end)
		state.alpha = 1
	end
	-- out: it fades as it slides down a little
	anim(inK + hold + outK, function(k)
		local t = k * (inK + hold + outK)
		if t > inK + hold then
			local o = (t - inK - hold) / outK
			state.alpha = 1 - ease("smooth", o)
			fader(fades, state.alpha)
		end
	end, function()
		if ui and ui.card == root then
			clearCard()
			maybeHide()
		end
	end)
end
Cinematics._card = card

-- ── the lens: depth of field, a blur, the grade ────────────────────────────────────────
local lens: any = nil
local function ensureLens(): any
	if lens and lens.grade.Parent then
		return lens
	end
	local ok = pcall(function()
		lens = {
			dof = new("DepthOfFieldEffect", { Name = "CinematicsFocus", Enabled = false, FarIntensity = 0, NearIntensity = 0, FocusDistance = 30, InFocusRadius = 12 }, Lighting),
			blur = new("BlurEffect", { Name = "CinematicsBlur", Enabled = false, Size = 0 }, Lighting),
			grade = new("ColorCorrectionEffect", { Name = "CinematicsGrade", Enabled = false, Saturation = 0, Contrast = 0, Brightness = 0, TintColor = WHITE }, Lighting),
		}
	end)
	return if ok then lens else nil
end
local function lensOff()
	if not lens then
		return
	end
	pcall(function()
		lens.dof.Enabled = false
		lens.blur.Enabled = false
		lens.blur.Size = 0
		lens.grade.Enabled = false
		lens.grade.Saturation, lens.grade.Contrast, lens.grade.Brightness = 0, 0, 0
		lens.grade.TintColor = WHITE
	end)
end

-- ── the controls and the input that skips ─────────────────────────────────────────────
local frozen = false
local controls: any = nil
local function freeze()
	if frozen then
		return
	end
	frozen = true
	pcall(function()
		local p = Players.LocalPlayer
		local ps = p:FindFirstChild("PlayerScripts")
		local pm = ps and ps:FindFirstChild("PlayerModule")
		if pm then
			controls = require(pm):GetControls()
			controls:Disable()
		end
	end)
	if cfg.controls then
		pcall(cfg.controls, false)
	end
end
local function unfreeze()
	if not frozen then
		return
	end
	frozen = false
	if controls then
		pcall(function()
			controls:Enable()
		end)
	end
	controls = nil
	if cfg.controls then
		pcall(cfg.controls, true)
	end
end
local skipConn: any = nil
local function isSkip(input: any, gp: boolean): boolean
	local t = input.UserInputType
	if t == Enum.UserInputType.Keyboard or t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.MouseButton2 or t == Enum.UserInputType.Touch then
		return not gp
	end
	local name = if typeof(t) == "EnumItem" then t.Name else tostring(t)
	if string.sub(name, 1, 7) == "Gamepad" then
		return input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.ButtonStart
	end
	return false
end
Cinematics.isSkip = isSkip

-- ── the player ─────────────────────────────────────────────────────────────────────────
local back: any = nil -- the camera easing back to the player
local queue: { any } = {}
local blockUntil = 0
local bound = false
local DIRECT: { [string]: (any, any, any) -> () } = {}
Cinematics.DIRECT = DIRECT

local function bind()
	if bound then
		return
	end
	bound = true
	pcall(function()
		local base = Enum.RenderPriority.Camera.Value
		RunService:BindToRenderStep("CinematicsUndo", base - 2, function()
			pcall(Cinematics.undo)
		end)
		RunService:BindToRenderStep("CinematicsCamera", base + 2, function(dt)
			local kindNow = cur and cur.kind
			local ok, err = pcall(Cinematics.step, dt)
			if not ok then
				warn("[Cinematics] " .. tostring(err))
				report(kindNow, false, "a frame failed, so it was stopped and the camera given back: " .. tostring(err))
				Cinematics.abort()
			end
		end)
	end)
end
local function unbind()
	if not bound then
		return
	end
	bound = false
	pcall(function()
		RunService:UnbindFromRenderStep("CinematicsUndo")
		RunService:UnbindFromRenderStep("CinematicsCamera")
	end)
end
local function listen()
	if skipConn then
		return
	end
	pcall(function()
		skipConn = UserInputService.InputBegan:Connect(function(input, gp)
			if cur and cur.t >= GRACE and isSkip(input, gp == true) then
				Cinematics.skip(true)
			end
		end)
	end)
end
local function unlisten()
	if skipConn then
		pcall(function()
			skipConn:Disconnect()
		end)
		skipConn = nil
	end
end

-- take the camera, the HUD and the controls (once for a run of cutscenes)
local function own()
	if owned then
		return
	end
	local c = Workspace.CurrentCamera
	owned = { cameraType = c and c.CameraType, subject = c and c.CameraSubject, fov = (c and c.FieldOfView) or 70, cframe = c and c.CFrame }
	if cfg.hud then
		local ok, restore = pcall(cfg.hud)
		owned.hud = if ok and type(restore) == "function" then restore else nil
	end
	freeze()
	listen()
	bind()
	if ensureUi() then
		ui.gui.Enabled = true
		local vp = viewport()
		local h = if vp.Y > vp.X * 0.9 then 0.06 elseif vp.X < 760 then 0.08 else 0.11
		barsTo(h, 0.35)
		ui.hint.Text = ({ keys = "any key", pad = "B or Start", touch = "tap" })[inputKind()] or "any key"
		anim(0.6, function(k)
			local a = if k < 0.5 then 1 else 1 - (k - 0.5) * 2 * 0.65
			ui.skip.TextTransparency = a
			ui.hint.TextTransparency = math.max(a, 0.2)
		end)
	end
	if ensureLens() then
		lens.grade.Enabled = true
	end
	pcall(function() require(script.Parent:FindFirstChild("PostFx") :: any).cutscene(true) end) -- (v-boost) the PC tier's picture
end
-- give them back
local function release()
	if not owned then
		return
	end
	local o = owned
	owned = nil
	if o.hud then
		pcall(o.hud)
	end
	unfreeze()
	unlisten()
	if ui then
		barsTo(0, 0.4)
		setVignette(0)
		ui.skip.TextTransparency = 1
		ui.hint.TextTransparency = 1
		local f = ui.flash
		local from = 1 - f.BackgroundTransparency
		if from > 0.01 then
			-- (a cutscene that faded out fades back in)
			anim(0.6, function(k)
				f.BackgroundTransparency = 1 - from * (1 - k)
				if ui.flashState then
					ui.flashState.alpha = from * (1 - k)
				end
			end)
		end
		maybeHide()
	end
	lensOff()
	pcall(function() require(script.Parent:FindFirstChild("PostFx") :: any).cutscene(false) end) -- (v-boost)
	return o
end

local function sceneFor(d: any): any
	local c = Workspace.CurrentCamera
	local ch, root, hum = me()
	local S: any = { short = isShort() }
	S.cam = if c then c.CFrame else CFrame.new()
	S.camFov = (c and c.FieldOfView) or 70
	S.char, S.root, S.hum = ch, root, hum
	S.me = if root then root.CFrame.Position else (v3(d.at) or S.cam.Position)
	S.alive = hum ~= nil and hum.Health > 0
	S.facing = flat(if root then root.CFrame.LookVector else nil) or flat(S.cam.LookVector) or Vector3.new(0, 0, -1)
	S.camAhead = S.cam.Position + S.cam.LookVector * 30
	return S
end

-- the world effects a cutscene leaves go in its own folder (gone a little after it ends)
local function folderFor(kind: string): Folder?
	local ok, f = pcall(function()
		local folder = new("Folder", { Name = "Cinematic_" .. kind })
		-- (built on this client: client/KitDresser dresses its extras the plain way)
		folder:SetAttribute("ClientScene", true)
		folder.Parent = cfg.root or Workspace
		return folder
	end)
	return if ok then f else nil
end
local function cleanup(c: any)
	if not c then
		return
	end
	for _, f in c.plan.cleanup or {} do
		pcall(f)
	end
	local folder = c.folder
	if folder then
		task.delay(c.plan.linger or 1.5, function()
			pcall(function()
				folder:Destroy()
			end)
		end)
	end
end

-- start a plan playing (taking the camera if it isn't taken)
local function start(item: any): boolean
	local d = item.data
	local kind = d.kind
	local S = sceneFor(d)
	local plan = newPlan(kind)
	plan.data = d
	local folder = folderFor(kind)
	plan.folder = folder
	S.folder = folder
	S.ignore = ignoreList({ folder })
	local direct = DIRECT[kind] or DIRECT.generic
	local ok, err = pcall(direct, d, S, plan)
	if not ok or #plan.shots == 0 then
		if not ok then
			warn("[Cinematics] " .. tostring(kind) .. ": " .. tostring(err))
			report(kind, false, "it didn't start: " .. tostring(err))
		end
		if folder then
			folder:Destroy()
		end
		-- (nothing to film: the card alone, if it has one)
		if plan.bannerOnly then
			pcall(card, plan.bannerOnly)
		end
		return false
	end
	if S.short then
		plan:fit(math.max(2, plan.length * 0.62))
	end
	if item.budget then
		plan:fit(item.budget)
	end
	table.sort(plan.cues, function(a, b)
		return a.t < b.t
	end)
	own()
	if back then
		back = nil
	end
	cur = { plan = plan, data = d, kind = kind, t = 0, nextCue = 1, folder = folder, char = S.char, camStart = S.cam, started = clock() }
	return true
end

local function stale(item: any): (boolean, number?)
	local d = item.data
	local age = clock() - item.at
	local kind = d.kind
	local K = KINDS[kind] or KINDS.generic
	if kind == "bossIntro" or kind == "midBoss" then
		local hold = tonumber(d.hold) or (if kind == "bossIntro" then 3.5 else 2.5)
		local left = hold - age - 0.25
		if left < 1.2 then
			return true, nil
		end
		return false, left
	end
	if kind == "duel" then
		return age > 1.2, nil
	end
	if kind == "rankUp" then
		return false, nil
	end
	if K.city then
		return age > 8, nil
	end
	return age > 10, nil
end
local function takeNext(): any
	while #queue > 0 do
		local item = table.remove(queue, 1)
		local old, budget = stale(item)
		if not old then
			if budget then
				item.budget = budget
			end
			return item
		end
	end
	return nil
end

-- where the camera should face as it goes back to the player
local function handBack(was: any, fast: boolean)
	local o = release()
	local c = Workspace.CurrentCamera
	if not c then
		return
	end
	local fromCF, fromFov = c.CFrame, c.FieldOfView
	local _, root, hum = me()
	local ct = (o and o.cameraType) or Enum.CameraType.Custom
	-- (a cutscene that took the camera while it was still the menus' (Scriptable: a Gate
	-- entered as the walk began) gives the walking player Roblox's own camera, never a stuck one)
	if ct == Enum.CameraType.Scriptable and hum and hum.Health > 0 and (cfg.walking == nil or cfg.walking()) then
		ct = Enum.CameraType.Custom
	end
	pcall(function()
		c.CameraType = ct
		if hum and hum.Health > 0 then
			c.CameraSubject = hum
		elseif o and o.subject then
			c.CameraSubject = o.subject
		end
	end)
	local hb = was and was.plan.handBack or {}
	if root and ct == Enum.CameraType.Custom then
		local focus = root.CFrame.Position + UP * 1.5
		local dir = if hb.face then flat(hb.face - root.CFrame.Position) else nil
		if not dir and was and was.camStart then
			dir = flat(was.camStart.LookVector)
		end
		dir = dir or flat(fromCF.LookVector) or Vector3.new(0, 0, -1)
		-- (Roblox's camera takes its heading from where it is: put it behind you, facing that way)
		local dist = 12
		if was and was.camStart then
			dist = math.clamp((was.camStart.Position - focus).Magnitude, 6, 40)
		end
		c.CFrame = aim(focus - dir * dist + UP * dist * 0.32, focus)
	elseif o and o.cframe then
		c.CFrame = o.cframe
	end
	local fov = (o and o.fov) or 70
	c.FieldOfView = fov
	if ct == Enum.CameraType.Custom and not (was and was.plan.noBlend) then
		back = { from = fromCF, fromFov = fromFov, fov = fov, t = 0, d = if fast then 0.32 else 0.7 }
	else
		back = nil
	end
end

local function finish(skipped: boolean)
	local was = cur
	cur = nil
	cleanup(was)
	if skipped then
		finishAnims()
		clearCard()
	end
	-- the next one waiting goes straight on (the camera stays taken)
	local item = takeNext()
	while item do
		if start(item) then
			return
		end
		item = takeNext()
	end
	handBack(was, skipped)
	if not back then
		unbind()
	end
	if was then
		local c = Workspace.CurrentCamera
		local ct = c and c.CameraType
		report(was.kind, true, string.format("played%s; the camera is %s again", if skipped then " (skipped)" else "", if ct then ct.Name else "?"))
	end
end

-- every frame, after Roblox's camera: the shot (or the ease back to the player)
function Cinematics.step(dt: number)
	dt = math.min(dt, 0.1)
	stepAnims(dt)
	local c = Workspace.CurrentCamera
	if cur then
		local plan = cur.plan
		cur.t += dt
		-- the player's character went (a respawn): a cutscene about them ends
		if plan.followsMe and cur.char then
			local ch, _, hum = me()
			if ch ~= cur.char or (hum and hum.Health <= 0) then
				finish(true)
				return
			end
		end
		while cur and cur.nextCue <= #plan.cues and cur.t >= plan.cues[cur.nextCue].t do
			local cue = plan.cues[cur.nextCue]
			cur.nextCue += 1
			local ok, err = pcall(cue.f)
			if not ok then
				warn("[Cinematics] cue: " .. tostring(err))
				report(cur and cur.kind, false, "a cue failed (it played on): " .. tostring(err))
			end
		end
		if not cur or cur.plan ~= plan then
			return
		end
		local sh, k, eye, at, fov, roll = sample(plan, cur.t)
		if sh.collide then
			eye = clearEye(sh.focus or at, eye, plan.ignore)
		end
		-- (a hand-held drift, a breath)
		local tt = cur.t
		local sway = CFrame.Angles(math.noise(tt * 0.6, 3.1) * 0.006, math.noise(tt * 0.5, 7.7) * 0.008, 0)
		if c then
			if c.CameraType ~= Enum.CameraType.Scriptable then
				c.CameraType = Enum.CameraType.Scriptable
			end
			c.CFrame = aim(eye, at, roll) * sway
			c.FieldOfView = math.clamp(fov, 20, 110)
		end
		cur.eye, cur.at, cur.fov = eye, at, fov
		local L = lens
		if L then
			if sh.dof then
				local focus = sh.dof.at or at
				L.dof.Enabled = true
				L.dof.FocusDistance = math.clamp((focus - eye).Magnitude, 1, 200)
				L.dof.InFocusRadius = sh.dof.radius or 8
				L.dof.FarIntensity = sh.dof.far or 0.35
				L.dof.NearIntensity = sh.dof.near or 0.15
			else
				L.dof.Enabled = false
			end
			local b = (sh.blur or 0) * math.sin(math.pi * k)
			L.blur.Enabled = b > 0.5
			L.blur.Size = b
			-- the grade: the plan's own, else a light cinematic one, in and out
			local g = if plan.grade then plan.grade(cur.t) else nil
			local inK = math.clamp(cur.t / 0.3, 0, 1)
			local sat = if g and g.sat then g.sat else -0.08 * inK
			L.grade.Saturation = sat
			L.grade.Contrast = if g and g.con then g.con else 0.1 * inK
			L.grade.Brightness = if g and g.bri then g.bri else 0
			L.grade.TintColor = if g and g.tint then g.tint else WHITE
		end
		if plan.vignette then
			setVignette(plan.vignette(cur.t))
		end
		if cur.t >= plan.length then
			finish(false)
		end
	elseif back then
		if not c then
			back = nil
			return
		end
		back.t += dt
		local k = ease("inOut", back.t / back.d)
		local base = c.CFrame
		back.base, back.baseFov = base, c.FieldOfView
		local cf = back.from:Lerp(base, k)
		c.CFrame = cf
		c.FieldOfView = lerp(back.fromFov, back.baseFov, k)
		back.wrote, back.wroteFov = cf, c.FieldOfView
		if back.t >= back.d then
			back = nil
		end
	elseif #anims == 0 then
		unbind()
	end
end
-- every frame, before Roblox's camera: the ease back is taken off, so Roblox's camera carries on
-- from its own place (the player's turning and zoom are theirs throughout)
function Cinematics.undo()
	if not back or not back.wrote then
		return
	end
	local c = Workspace.CurrentCamera
	if c then
		local now = c.CFrame
		local w = back.wrote
		if (now.Position - w.Position).Magnitude < 1e-3 and now.LookVector:Dot(w.LookVector) > 0.99999 then
			c.CFrame = back.base
		end
		if back.wroteFov and math.abs(c.FieldOfView - back.wroteFov) < 1e-3 then
			c.FieldOfView = back.baseFov
		end
	end
	back.wrote = nil
end

local function same(a: any, b: any): boolean
	if a.kind ~= b.kind or a.title ~= b.title then
		return false
	end
	local pa, pb = v3(a.at), v3(b.at)
	if pa and pb then
		return (pa - pb).Magnitude < 6
	end
	return pa == nil and pb == nil
end

-- THE ENTRY: a cutscene the server (or this client) calls for
function Cinematics.play(data: any): (boolean, string)
	if type(data) ~= "table" then
		return false, "bad"
	end
	local d = table.clone(data)
	d.kind = if type(d.kind) == "string" then d.kind else "generic"
	local K = KINDS[d.kind] or KINDS.generic
	Cinematics.syncPrefs()
	local mode = Cinematics.mode()
	if mode == "off" then
		return false, "off"
	end
	if mode == "fights" and not K.fight then
		return false, "off"
	end
	-- (living the life, not walking: the camera is the app's backdrop, not ours to take)
	if cfg.walking and not cfg.walking() then
		return false, "not walking"
	end
	-- the city's spectacles: nothing inside a Gate, the banner alone in a fight
	if K.city then
		local where = if cfg.where then cfg.where() else "city"
		if where == "dungeon" then
			return false, "elsewhere"
		end
		local busy = cfg.busy and cfg.busy()
		if busy then
			local plan = newPlan(d.kind)
			local okB = pcall(DIRECT[d.kind] or DIRECT.generic, d, sceneFor(d), plan)
			local spec = okB and (plan.bannerOnly or plan.cardSpec)
			if spec then
				-- (out of the way of the fight: up top, no jolt)
				local quiet = table.clone(spec)
				if quiet.style == "slam" or quiet.style == "banner" then
					quiet.style, quiet.top = "soft", true
				end
				quiet.hold = 2
				pcall(card, quiet)
			end
			return false, "banner"
		end
	end
	if cur and same(cur.data, d) then
		return false, "duplicate"
	end
	for _, q in queue do
		if same(q.data, d) then
			return false, "duplicate"
		end
	end
	local item = { data = d, at = clock() }
	if cur then
		local CK = KINDS[cur.kind] or KINDS.generic
		if K.urgent and K.prio > CK.prio then
			-- (a boss waking cuts in on anything lesser: the camera goes straight to it)
			local was = cur
			cur = nil
			cleanup(was)
			if start(item) then
				return true, "playing"
			end
			handBack(was, true)
			return false, "failed"
		end
		table.insert(queue, item)
		table.sort(queue, function(a, b)
			local pa = (KINDS[a.data.kind] or KINDS.generic).prio
			local pb = (KINDS[b.data.kind] or KINDS.generic).prio
			if pa ~= pb then
				return pa > pb
			end
			return a.at < b.at
		end)
		while #queue > 4 do
			table.remove(queue)
		end
		return true, "queued"
	end
	if start(item) then
		return true, "playing"
	end
	return false, "nothing"
end

-- skip the one playing (the next waiting, if any, goes on)
function Cinematics.skip(byInput: boolean?): boolean
	if not cur then
		return false
	end
	if byInput then
		if cur.t < GRACE then
			return false
		end
		-- (the key that skipped does nothing else)
		blockUntil = clock() + 0.3
	end
	finish(true)
	return true
end
-- end it now if it's this kind (the duel's count is over)
function Cinematics.cut(kind: string?): boolean
	if cur and (kind == nil or cur.kind == kind) then
		finish(true)
		return true
	end
	for i = #queue, 1, -1 do
		if kind == nil or queue[i].data.kind == kind then
			table.remove(queue, i)
		end
	end
	return false
end
-- everything back at once (walking ended, or something broke)
function Cinematics.abort()
	local was = cur
	cur = nil
	table.clear(queue)
	cleanup(was)
	finishAnims()
	clearCard()
	if owned then
		handBack(was, true)
	end
	back = nil
	unbind()
	table.clear(anims)
	if ui then
		setBars(0)
		ui.flash.BackgroundTransparency = 1
		ui.flashState = nil
		ui.gui.Enabled = false
	end
end
function Cinematics.active(): boolean
	return cur ~= nil
end
-- the fight's controls are held while one plays (and for a moment after a key skipped it)
function Cinematics.blocking(): boolean
	return cur ~= nil or clock() < blockUntil
end
function Cinematics.current(): any
	return cur and { kind = cur.kind, t = cur.t, length = cur.plan.length, eye = cur.eye, at = cur.at, fov = cur.fov, data = cur.data }
end
function Cinematics.queued(): { string }
	local out = {}
	for _, q in queue do
		table.insert(out, q.data.kind)
	end
	return out
end
function Cinematics.returning(): boolean
	return back ~= nil
end
-- (tests and the contact sheet: what's on the screen)
function Cinematics.ui(): any
	if not ui then
		return { bars = 0, enabled = false }
	end
	return {
		enabled = ui.gui.Enabled, bars = ui.bars, vignette = ui.vigK, card = ui.cardState,
		flash = ui.flashState and { color = ui.flashState.color, alpha = ui.flashState.alpha } or nil,
		skip = 1 - ui.skip.TextTransparency, gui = ui.gui,
		grade = lens and { sat = lens.grade.Saturation, con = lens.grade.Contrast, bri = lens.grade.Brightness, tint = lens.grade.TintColor, on = lens.grade.Enabled } or nil,
		dof = lens and { on = lens.dof.Enabled, focus = lens.dof.FocusDistance, far = lens.dof.FarIntensity } or nil,
		blur = lens and lens.blur.Size or 0,
		frozen = frozen, owned = owned ~= nil,
	}
end
-- a plan, unplayed (tests and the contact sheet)
function Cinematics.plan(data: any): any
	local d = table.clone(data)
	d.kind = d.kind or "generic"
	local plan = newPlan(d.kind)
	plan.data = d
	local S = sceneFor(d)
	S.ignore = ignoreList()
	local ok, err = pcall(DIRECT[d.kind] or DIRECT.generic, d, S, plan)
	if not ok then
		error(err, 0)
	end
	if S.short then
		plan:fit(math.max(2, plan.length * 0.62))
	end
	return plan
end

-- ── the rank: every rank the client learns; a rise is a moment ─────────────────────────
local rankSeen: number? = nil
local pendingRank: any = nil
function Cinematics.seeRank(rank: any, opts: any?)
	local r = tonumber(rank)
	if not r or r < 0 then
		return
	end
	if opts and opts.reset then
		rankSeen, pendingRank = r, nil
		return
	end
	if rankSeen == nil then
		rankSeen = r
		return
	end
	if r > (rankSeen :: number) then
		pendingRank = { rank = r, from = rankSeen }
		rankSeen = r
		Cinematics.tryPending()
	elseif r < (rankSeen :: number) then
		rankSeen = r
	end
end
-- (client/App: the life it shows changed; a new life starts the count again)
function Cinematics.lifeChanged(old: any, new: any)
	if type(new) ~= "table" then
		return
	end
	local HunterUi = mod("UI/HunterUi")
	local function r(l: any): number
		local ok, v = pcall(function()
			return HunterUi and HunterUi.lifeRank(l)
		end)
		return if ok and type(v) == "number" then v else 0
	end
	if type(old) ~= "table" or old.id ~= new.id then
		Cinematics.seeRank(r(new), { reset = true })
		return
	end
	Cinematics.seeRank(r(old))
	Cinematics.seeRank(r(new))
end
function Cinematics.tryPending(): boolean
	if not pendingRank then
		return false
	end
	if cfg.walking and not cfg.walking() then
		return false
	end
	local _, root, hum = me()
	if not root or not hum or hum.Health <= 0 then
		return false
	end
	local p = pendingRank
	pendingRank = nil
	local ok = Cinematics.play({ kind = "rankUp", rank = p.rank, from = p.from })
	return ok
end
function Cinematics.pendingRank(): any
	return pendingRank
end

-- ── the duel's count-in ────────────────────────────────────────────────────────────────
local duel = { info = nil :: any, at = -100 }
function Cinematics.duelInfo(a: any)
	if type(a) == "table" then
		duel.info = a
	end
end
function Cinematics.duelCount(d: any)
	local n = tonumber(d and d.n) or 3
	if n < 2 or clock() - duel.at < 8 then
		return
	end
	duel.at = clock()
	Cinematics.play({ kind = "duel", n = n })
end

-- ── the world pieces cutscenes use ──────────────────────────────────────────────────────
local function part(props: any, parent: Instance?): BasePart?
	local ok, p = pcall(function()
		props.Anchored = true
		props.CanCollide = false
		props.CanQuery = false
		props.CanTouch = false
		props.CastShadow = false
		props.TopSurface = Enum.SurfaceType.Smooth
		props.BottomSurface = Enum.SurfaceType.Smooth
		return new("Part", props, parent)
	end)
	return if ok then p else nil
end
local function sound(name: string, at: any, opts: any?)
	local W = mod("WorldSfx")
	if W then
		pcall(W.play, name, at, opts)
	end
end
-- a monster roars: its pose (client/MonsterAnim reads Casting), its voice, a ring off it
local function roar(model: Instance?, at: Vector3, color: Color3, size: number)
	if model then
		local was = model:GetAttribute("Casting")
		pcall(function()
			model:SetAttribute("Casting", "roar")
		end)
		call("MonsterAnim", "voice", model, "roar", { volume = 1.4 })
		task.delay(1.1, function()
			pcall(function()
				if model:GetAttribute("Casting") == "roar" then
					model:SetAttribute("Casting", was)
				end
			end)
		end)
	end
	call("MonsterAnim", "fx", { what = "buff", at = { at.X, at.Y, at.Z }, r = math.max(14, size * 2.4), c = { math.floor(color.R * 255), math.floor(color.G * 255), math.floor(color.B * 255) } })
	call("CombatFx", "shake", 0.9)
	call("CombatFx", "punch", 5)
end
-- the street splits from a point: glowing cracks running out (they linger, then fade)
local function cracks(folder: Instance?, at: Vector3, color: Color3, reach: number, n: number)
	local rng = Random.new(math.floor(at.X * 7 + at.Z * 13) % 100000)
	for i = 1, n do
		local a = rng:NextNumber() * math.pi * 2
		local len = rng:NextNumber(reach * 0.4, reach)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local mid = at + dir * len / 2 + UP * 0.08
		local p = part({ Name = "Crack", Size = Vector3.new(rng:NextNumber(0.4, 1.4), 0.08, 0.1), CFrame = aim(mid, mid + dir), Color = color, Material = Enum.Material.Neon, Transparency = 0.1 }, folder)
		if p then
			local delay = i * 0.02
			anim(0.35 + delay, function(k)
				local e = ease("outExpo", math.clamp((k * (0.35 + delay) - delay) / 0.35, 0, 1))
				p.Size = Vector3.new(p.Size.X, 0.08, math.max(0.1, len * e))
			end)
		end
	end
end
-- a pillar of light rising round a spot (a rank up)
local function pillar(folder: Instance?, feet: Vector3, color: Color3, height: number, life: number)
	-- (a thin veil round you and a bright core through you: you stay in sight inside it)
	local col = part({ Name = "Pillar", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 6, 6), CFrame = CFrame.new(feet + UP * 0.1) * CFrame.Angles(0, 0, math.pi / 2), Color = color, Material = Enum.Material.Neon, Transparency = 0.74 }, folder)
	local core = part({ Name = "PillarCore", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 1.2, 1.2), CFrame = CFrame.new(feet + UP * 0.1) * CFrame.Angles(0, 0, math.pi / 2), Color = color:Lerp(WHITE, 0.6), Material = Enum.Material.Neon, Transparency = 0.5 }, folder)
	local light = nil
	pcall(function()
		if col then
			light = new("PointLight", { Color = color, Range = 22, Brightness = 0 }, col)
		end
	end)
	anim(life, function(k)
		local rise = ease("outExpo", math.min(1, k * 2.2))
		local fade = if k > 0.7 then (k - 0.7) / 0.3 else 0
		local h = math.max(0.2, height * rise)
		local w = 6 * (1 - 0.35 * k)
		for _, pp in { col, core } do
			if pp then
				local thick = if pp == core then w * 0.2 else w
				pp.Size = Vector3.new(h, thick, thick)
				pp.CFrame = CFrame.new(feet + UP * (h / 2)) * CFrame.Angles(0, 0, math.pi / 2)
			end
		end
		if col then
			col.Transparency = 0.74 + 0.26 * fade
		end
		if core then
			core.Transparency = 0.5 + 0.5 * fade
		end
		if light then
			light.Brightness = 5 * rise * (1 - fade)
		end
	end)
end
-- the live city's cars (server/HunterLive/CityLife's Traffic folder), for the people in a shot
-- to keep clear of: { [Model] = true } read where they are each frame
local function trafficCars(): { BasePart }
	local out = {}
	pcall(function()
		local live = Workspace:FindFirstChild("BitLevelingLive")
		local traffic = live and live:FindFirstChild("Traffic")
		for _, car in (traffic and traffic:GetChildren()) or {} do
			local root = if car:IsA("Model") then (car.PrimaryPart or car:FindFirstChildWhichIsA("BasePart")) else nil
			if root then
				table.insert(out, root)
			end
		end
	end)
	return out
end
-- is a spot clear of every car (a car's footprint and a step more)?
local function clearOfCars(cars: { BasePart }, p: Vector3): boolean
	for _, root in cars do
		local ok, l = pcall(function()
			return root.CFrame:PointToObjectSpace(p)
		end)
		if ok and math.abs(l.X) < 5.5 and math.abs(l.Z) < 9 and math.abs(l.Y) < 8 then
			return false
		end
	end
	return true
end

-- people running from a spot (client-only: a moment of the city's panic in the shot). A runner
-- stops short of a car (the live city's traffic drives through the shot) and goes on when it's by
local function runners(folder: Instance?, from: Vector3, away: Vector3, side: Vector3, n: number, life: number)
	local cars = trafficCars()
	local okR = pcall(function()
		local shared = game:GetService("ReplicatedStorage"):FindFirstChild("LifeSim")
		local hunter = shared and shared:FindFirstChild("Hunter")
		local R6Rig = hunter and require(hunter:FindFirstChild("R6Rig") :: any)
		local Looks = hunter and require(hunter:FindFirstChild("Looks") :: any)
		if not R6Rig or not Looks then
			return
		end
		local rng = Random.new(math.floor(from.X + from.Z) % 1000 + 7)
		for i = 1, n do
			-- (a side character: their own face, the named people's clothes, mixed: Hunter/Wardrobe)
			local look = if Looks.forPerson
				then (Looks.forPerson(string.format("runner:%d:%d", rng:NextInteger(1, 999999), i), nil, { civilian = true, crowd = true, mixed = true }))
				else Looks.random(function(a, b)
					return rng:NextInteger(a, b)
				end, { civilian = true })
			local m = R6Rig.build(look, { name = "Civilian", npc = true, civilian = true })
			for _, x in m:GetDescendants() do
				if x:IsA("BasePart") then
					x.Anchored = x.Name == "HumanoidRootPart"
					x.CanCollide = false
					x.CanQuery = false
				end
			end
			local lane = side * rng:NextNumber(-7, 7)
			local p0 = from + away * rng:NextNumber(4, 9) + lane + UP * 3
			local speed = rng:NextNumber(16, 22)
			local dir = (away + side * rng:NextNumber(-0.25, 0.25)).Unit
			m:PivotTo(aim(p0, p0 + dir))
			m.Parent = folder
			pcall(function()
				local hum = m:FindFirstChildOfClass("Humanoid")
				local animator = hum and (hum:FindFirstChildOfClass("Animator") or new("Animator", {}, hum))
				local track = animator and animator:LoadAnimation(new("Animation", { AnimationId = R6Rig.ANIMS.run }))
				if track then
					track.Looped = true
					track:Play(0.1)
					track:AdjustSpeed(1.5)
				end
			end)
			local delay = (i - 1) * 0.12
			local went, lastT = 0, 0
			anim(life, function(k)
				local t = math.max(0, k * life - delay)
				local step = speed * math.max(0, t - lastT)
				lastT = t
				local p = p0 + dir * went
				-- (a car ahead: wait for it, don't run through it)
				if clearOfCars(cars, p + dir * (step + 2)) then
					went += step
					p = p0 + dir * went
				end
				m:PivotTo(aim(p, p + dir))
			end)
		end
	end)
	return okR
end

-- ── THE DIRECTION, kind by kind ──────────────────────────────────────────────────────────
local function gateLabel(d: any, rank: number): string
	-- (a High-Danger life's Gate says so: `danger`)
	local tag = if d.danger then "  ·  HIGH-DANGER" else ""
	if d.red then
		return "RED GATE  ·  " .. LETTERS[rank] .. "-RANK" .. tag
	end
	return LETTERS[rank] .. "-RANK GATE" .. tag
end

-- YOU STEP THROUGH THE PORTAL
DIRECT.gateEnter = function(d, S, P)
	local at = v3(d.at) or S.me
	local look = flat((v3(d.look) or (at + S.facing)) - at) or S.facing
	local side = look:Cross(UP).Unit
	local floor = groundY(at, S.ignore)
	local base = Vector3.new(at.X, floor, at.Z)
	local head = base + UP * 4.6
	local rank = rankOf(d.rank)
	local red = d.red == true
	-- the room, measured (rooms come in every size)
	local reach = probe(head, look, 400, S.ignore)
	local ceil = probe(head, UP, 200, S.ignore) + 4.6
	local wide = math.min(probe(head, side, 200, S.ignore), probe(head, -side, 200, S.ignore))
	local mid = base + look * math.clamp(reach * 0.45, 18, 140) + UP * 3
	local hi = math.clamp(ceil * 0.62, 7, 40)
	local backD = math.clamp(reach * 0.1, 6, 22)
	local portalR = 6.5
	local portalC = base + UP * (portalR + 0.5) - look * 8.5
	P.ignore = S.ignore
	-- 1. the tunnel: inside the swirl, out through it
	P:shot(0.9, MOVES.dolly(portalC - look * 2.6, portalC + look * 4, portalC + look * 40, mid), { ease = "in", fov = { 108, 76 }, roll = { 40, 0 }, collide = false })
	-- 2. the reveal: from over your shoulder, up and across into a high three-quarter view
	local over0 = head - look * 4.5 + side * 2.3 + UP * 0.5
	local over1 = base - look * backD + side * math.min(wide * 0.55, 16) + UP * hi
	P:shot(1.75, MOVES.dolly(over0, over1, head + look * 8, mid), { ease = "inOut", fov = { 72, 62 }, roll = { 0, -4 }, dof = { radius = 30, far = 0.22 } })
	-- 3. it hangs over the room a moment
	P:shot(1.3, MOVES.dolly(over1, over1 + look * 5 + UP * 1, mid, mid + look * 6), { ease = "smooth", fov = { 62, 59 }, roll = { -4, -2 } })
	local portal: any = nil
	P:at(0, function()
		flash(WHITE, 1, 0.3, 0.04)
		sound("gate.enter", nil, { rank = rank })
		local G = mod("GateVfx")
		if G then
			local ok, g = pcall(G.new, S.folder or cfg.root, aim(portalC, portalC + look), portalR, { red = false, rank = rank })
			if ok and g then
				portal = g
				pcall(g.open, g, 0.08)
				pcall(g.surge, g, 1.5)
			end
		end
	end)
	P:at(1.35, function()
		card({ style = "slam", gate = true, rank = rank, red = red, kicker = gateLabel(d, rank), title = d.title or "Gate", sub = d.sub, hold = if red then 1.6 else 2.1 })
	end)
	if red then
		-- the way back turns red and seals: a whip round to it, it bleeds red, it shuts
		local high = over1 + look * 5 + UP * 1
		local behind = head - look * 1 + side * 3.5 + UP * 1.5
		P:shot(0.32, MOVES.whip(high, mid + look * 6, portalC, behind), { ease = "inOutExpo", blur = 16, fov = { 59, 56 } })
		P:shot(1.15, MOVES.push(portalC, (behind - portalC), (behind - portalC).Magnitude, (behind - portalC).Magnitude * 0.8, 0, -0.3), { ease = "out", fov = { 56, 50 }, roll = { 0, 3 } })
		P:shot(0.4, MOVES.whip(behind, portalC, mid, head - look * 6 + UP * 2.5), { ease = "inOutExpo", blur = 14, fov = { 50, 66 } })
		local t0 = 3.95 + 0.2
		P:at(t0, function()
			if portal then
				pcall(portal.setRed, portal, true)
			end
			flash(RED, 0.45, 0.4)
			sound("gate.red", portalC, { rank = rank })
			call("CombatFx", "shake", 0.7)
			call("CombatFx", "tint", Color3.fromRGB(255, 150, 150), 0.8)
		end)
		P:at(t0 + 0.4, function()
			if portal then
				pcall(portal.close, portal, 0.7)
				portal = nil
			end
			call("CombatFx", "sealed", portalC, true)
			call("CombatFx", "impactFrame", "black")
			call("CombatFx", "shake", 0.9)
			card({ style = "slam", rank = rank, red = true, color = RED, kicker = "THE WAY BACK IS SHUT", title = "SEALED IN", sub = "No one leaves until the boss falls.", hold = 0.8 })
		end)
		P.grade = function(t: number)
			local k = math.clamp((t - t0) / 0.3, 0, 1)
			return { sat = -0.08 - 0.12 * k, con = 0.1 + 0.08 * k, tint = WHITE:Lerp(Color3.fromRGB(255, 205, 205), k) }
		end
	end
	P.cleanup = {
		function()
			-- (the swirl behind you collapses as the camera comes back: the dungeon's own way out is
			-- the dungeon's; a sealed one is already gone)
			local g = portal
			portal = nil
			if g then
				pcall(g.close, g, 1.2)
			end
		end,
	}
	P.linger = 2
	P.handBack = { face = mid }
	-- (about the room, not you: the server may put a fresh character at the entry as it plays)
	P.followsMe = false
	P.cardSpec = { style = "slam", gate = true, rank = rank, red = red, kicker = gateLabel(d, rank), title = d.title or "Gate", sub = d.sub }
end

-- THE DOOR CLOSES BEHIND YOU (a Double Dungeon: the party is down in the Hollow). `at` is the
-- middle of the way back (the server's seal is already there), `look` the room's middle. A whip
-- round to it, a slab of black stone grinding down over it (the client's own, gone after), the
-- thud and the dark, then slowly round to the room and its rules.
local COLD = Color3.fromRGB(150, 200, 255)
DIRECT.doorCloses = function(d, S, P)
	local at = v3(d.at) or (S.me - S.facing * 10)
	local look = v3(d.look) or (S.me + S.facing * 30)
	local rank = rankOf(d.rank)
	local inward = flat(look - at) or S.facing
	local side = inward:Cross(UP).Unit
	local floorY = groundY(at + inward * 5 + UP * 2, S.ignore)
	local base = Vector3.new(at.X, floorY, at.Z)
	local doorMid = base + UP * 8.5
	local eyeNear = clearEye(doorMid, base + inward * 18 + side * 5 + UP * 5, S.ignore)
	local eyeClose = clearEye(doorMid, base + inward * 9 + side * 2 + UP * 6, S.ignore)
	local roomMid = look
	P.ignore = S.ignore
	P.followsMe = false
	local spec = { style = "slam", rank = rank, color = COLD, kicker = "DOUBLE DUNGEON", title = d.title or "THE DOOR CLOSES", sub = "There is no way back. Follow the rules.", hold = 1.6 }
	P.cardSpec = spec
	-- 1. a whip round to the way back
	P:shot(0.35, MOVES.whip(S.cam.Position, S.camAhead, doorMid, eyeNear), { ease = "inOutExpo", blur = 16, fov = { S.camFov, 58 }, collide = false })
	-- 2. a push in as the stone comes down
	P:shot(1.45, MOVES.dolly(eyeNear, eyeClose, doorMid + UP * 1, doorMid), { ease = "out", fov = { 58, 50 }, roll = { 0, 2 } })
	-- 3. it's shut: a held beat on it
	P:shot(0.9, MOVES.hold(eyeClose, doorMid, UP * 0.2), { ease = "smooth", fov = { 50, 48 }, roll = { 2, 1 } })
	-- 4. slowly round to the room
	P:shot(1.6, MOVES.dolly(eyeClose, eyeClose + inward * 6 + UP * 3, doorMid, roomMid), { ease = "inOut", fov = { 48, 62 }, roll = { 1, 0 } })
	local slab: BasePart? = nil
	P:at(0.3, function()
		slab = part({ Name = "DoorClosesSlab", Size = Vector3.new(22, 17, 2.4), CFrame = CFrame.new(base + UP * (8.5 + 17) + inward * 1.6), Color = Color3.fromRGB(18, 18, 24), Material = Enum.Material.Basalt }, S.folder or cfg.root)
		sound("gate.red", doorMid, { rank = rank })
		call("CombatFx", "shake", 0.3)
		anim(1.2, function(k)
			if slab then
				slab.CFrame = CFrame.new(base + UP * (8.5 + 17 * (1 - ease("in", k))) + inward * 1.6)
			end
		end)
	end)
	P:at(1.55, function()
		call("CombatFx", "impactFrame", "black")
		call("CombatFx", "shake", 1)
		call("CombatFx", "sealed", doorMid, true)
		flash(BLACK, 0.55, 0.35)
		card(spec)
	end)
	P.grade = function(t: number)
		local k = math.clamp((t - 1.5) / 0.4, 0, 1)
		return { sat = -0.1 - 0.2 * k, con = 0.08 + 0.1 * k, tint = WHITE:Lerp(Color3.fromRGB(200, 215, 255), k) }
	end
	P.vignette = function(t: number)
		return 0.25 + 0.2 * math.clamp((t - 1.5) / 0.5, 0, 1)
	end
	P.cleanup = {
		function()
			local s0 = slab
			slab = nil
			if s0 then
				pcall(function()
					s0:Destroy()
				end)
			end
		end,
	}
	P.handBack = { face = roomMid }
end

-- A BOSS WAKES (and a lesser one: `mid`)
local function bossShots(d: any, S: any, P: any, mid: boolean)
	local at = v3(d.at) or (S.me + S.facing * 20)
	local model = modelNear(at, "Boss", 45) or modelNear(at, nil, 25)
	local B = bounds(model)
	local scale = math.max(0.5, tonumber(d.scale) or 1)
	local ignore = ignoreList({ S.folder, model })
	P.ignore = ignore
	local feetY = if B then B.bottom else groundY(at, ignore)
	local H = if B then math.max(3, B.top - B.bottom) else 7 * scale
	local R = if B then math.max(1.5, math.max(B.size.X, B.size.Z) * 0.5) else H * 0.35
	local c = if B then B.center else Vector3.new(at.X, feetY + H * 0.5, at.Z)
	local foot = Vector3.new(c.X, feetY, c.Z)
	local front = flat((v3(d.look) or S.me) - foot) or flat(S.me - foot) or Vector3.new(0, 0, 1)
	local side = front:Cross(UP).Unit
	local big = H >= 18 or scale >= 2
	local wideK = if big then 1.35 else 1
	local face = foot + UP * (H * 0.86) + front * (R * 0.35)
	local rank = rankOf(d.rank)
	local color = rankColor(rank, d.red)
	local hold = math.clamp((tonumber(d.hold) or (if mid then 2.5 else 3.5)) - 0.25, if mid then 2.1 else 2.8, 6)
	local spec = { style = "slam", rank = rank, red = d.red, kicker = string.format("%s-RANK %s", LETTERS[rank], if mid then "GUARDIAN" else "BOSS"), title = d.title or "Boss", sub = d.sub, hold = if mid then 1.3 else 1.6 }
	P.cardSpec = spec
	P.handBack = { face = c }
	P.followsMe = false
	P.subject = model
	local back = (R + H * 1.25 + 9) * wideK
	local e3 = clearEye(foot + UP * (H * 0.6), foot + front * back + side * (back * 0.26) + UP * (H * 0.22 + 2), ignore)
	local at3 = foot + UP * (H * 0.6)
	if not mid then
		-- 1. low and close on its feet (its claws), creeping in
		local dist1 = R + math.max(3.5, H * 0.32)
		local e1 = foot + front * dist1 + side * (H * 0.14) + UP * 0.9
		local at1 = foot + UP * (H * 0.1)
		local e1b = e1 - front * (dist1 * 0.12)
		P:shot(hold * 0.3, MOVES.dolly(e1, e1b, at1, at1 + UP * 0.3), { ease = "smooth", fov = { 56, 52 }, roll = { 7, 4 }, dof = { radius = math.max(3, H * 0.15), far = 0.55, near = 0.3 } })
		-- 2. the crane: up its body to its face as it roars
		local e2 = foot + front * (dist1 * 1.05) + side * (H * 0.1) + UP * (H * 0.55)
		P:shot(hold * 0.26, MOVES.dolly(e1b, e2, at1 + UP * 0.3, face), { ease = "inOut", fov = { 52, 46 }, roll = { 4, -2 }, dof = { at = face, radius = math.max(4, H * 0.4), far = 0.4 } })
		-- 3. the pull back: fast, out to frame it against its room
		P:shot(hold * 0.16, MOVES.dolly(e2, e3, face, at3), { ease = "outExpo", fov = { 46, if big then 70 else 62 } })
		-- 4. held wide, drifting round it, while the name sinks in
		P:shot(hold * 0.28, MOVES.dolly(e3, clearEye(at3, e3 + side * (back * 0.1) - front * (back * 0.05), ignore), at3, at3 + UP * 0.5), { ease = "smooth", fov = { if big then 70 else 62, if big then 68 else 60 } })
		P:at(0, function()
			sound("gate.surge", c, { rank = rank })
			call("CombatFx", "shake", 0.2)
		end)
		P:at(hold * 0.42, function()
			roar(model, foot + UP * 0.3, color, math.max(R, H * 0.3))
			call("CombatFx", "impactFrame", "black")
		end)
		P:at(hold * 0.58, function()
			card(spec)
			call("CombatFx", "shake", 0.8)
			call("UiSounds", "play", "bossStart")
		end)
		P.grade = function(t: number)
			local k = math.clamp((t - hold * 0.42) / 0.25, 0, 1) * (1 - math.clamp((t - hold * 0.72) / 0.4, 0, 1))
			return { sat = -0.1 - 0.15 * k, con = 0.12 + 0.2 * k, bri = -0.02 * k }
		end
	else
		-- 1. a whip pan to it from wherever you were looking
		local e0 = S.cam.Position
		local eFace = clearEye(face, face + front * (R + H * 0.9 + 6) + side * (H * 0.3) + UP * (H * 0.05), ignore)
		P:shot(0.3, MOVES.whip(e0, S.camAhead, face, eFace), { ease = "inOutExpo", blur = 16, fov = { S.camFov, 52 }, collide = false })
		-- 2. a push in on its face as it roars
		local eIn = face + (eFace - face) * 0.72
		P:shot(hold * 0.5, MOVES.dolly(eFace, eIn, face, face + UP * 0.2), { ease = "out", fov = { 52, 44 }, roll = { -5, 2 }, dof = { at = face, radius = math.max(3, H * 0.3), far = 0.45 } })
		-- 3. out over your shoulder, it in front of you
		local myHead = S.me + UP * 1.6
		local toIt = flat(c - S.me) or S.facing
		local eOver = clearEye(myHead, myHead - toIt * 7 + toIt:Cross(UP).Unit * 2.4 + UP * 1.6, ignore)
		P:shot(hold - 0.3 - hold * 0.5, MOVES.dolly(eIn, eOver, face, c), { ease = "inOut", fov = { 44, 64 } })
		P:at(0.32, function()
			roar(model, foot + UP * 0.3, color, math.max(R, H * 0.3))
		end)
		P:at(0.36, function()
			card(spec)
		end)
	end
end
-- ── THE BOSS'S ENTRANCE: layered effects round it, in one of four styles by which boss it is ──
-- (every piece is this client's own, in the cutscene's folder: gone a little after it ends)
local function fxBurst(folder: Instance?, at: Vector3, color: Color3, n: number, o: any?)
	local opt = o or {}
	local p = part({ Name = "FxSpot", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(at), Transparency = 1 }, folder)
	if not p then
		return
	end
	pcall(function()
		local size = opt.size or 0.9
		local alpha = opt.alpha or 0
		local e = new("ParticleEmitter", {
			Texture = opt.texture or "rbxasset://textures/particles/sparkles_main.dds",
			Rate = 0, Lifetime = NumberRange.new(opt.life0 or 0.6, opt.life1 or 1.5), Speed = NumberRange.new(opt.speed0 or 12, opt.speed1 or 34),
			SpreadAngle = Vector2.new(opt.spread or 180, opt.spread or 180), Drag = opt.drag or 2.5, Acceleration = Vector3.new(0, opt.gravity or -18, 0),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, size * (opt.grow or 0.1)) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, alpha), NumberSequenceKeypoint.new(0.7, alpha * 0.5 + 0.35), NumberSequenceKeypoint.new(1, 1) }),
			Color = ColorSequence.new(color:Lerp(WHITE, 0.5), color), LightEmission = opt.emission or 1, LightInfluence = 0,
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-160, 160), EmissionDirection = Enum.NormalId.Top,
		}, p)
		e:Emit(n)
	end)
end
-- a shockwave: a flat ring of light racing out over the floor, and a shell of force over it
local function fxWave(folder: Instance?, at: Vector3, color: Color3, r0: number, r1: number, life: number, dome: boolean?)
	local disc = part({ Name = "Wave", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, r0 * 2, r0 * 2), CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2), Color = color, Material = Enum.Material.Neon, Transparency = 0.4 }, folder)
	local shell = if dome then part({ Name = "WaveShell", Shape = Enum.PartType.Ball, Size = Vector3.new(r0, r0, r0) * 2, CFrame = CFrame.new(at), Color = color:Lerp(WHITE, 0.3), Material = Enum.Material.ForceField, Transparency = 0.1 }, folder) else nil
	if disc then
		disc:SetAttribute("NeonOK", true)
	end
	anim(life, function(k)
		local r = lerp(r0, r1, ease("outExpo", k))
		if disc then
			disc.Size = Vector3.new(0.2, r * 2, r * 2)
			disc.Transparency = 0.4 + 0.6 * k
		end
		if shell then
			shell.Size = Vector3.new(r, r, r) * 2
			shell.Transparency = 0.1 + 0.9 * k * k
		end
	end)
end
-- a rune circle on the floor: two rings of light turning against each other, marks between them
local function fxCircle(folder: Instance?, at: Vector3, color: Color3, radius: number, life: number)
	local bits = {}
	local function ringOf(r: number, n: number, spin: number, w: number)
		local seg = 2 * math.pi * r / n * 0.72
		for i = 1, n do
			local p = part({ Name = "Rune", Size = Vector3.new(seg, 0.08, w), CFrame = CFrame.new(at), Color = color, Material = Enum.Material.Neon, Transparency = 1 }, folder)
			if p then
				p:SetAttribute("NeonOK", true)
				table.insert(bits, { p = p, a = i / n * math.pi * 2, r = r, spin = spin, order = i / n })
			end
		end
	end
	ringOf(radius, 28, 0.9, 0.4)
	ringOf(radius * 0.72, 18, -1.4, 0.3)
	for i = 1, 6 do
		local p = part({ Name = "RuneMark", Size = Vector3.new(radius * 0.16, 0.08, radius * 0.16), CFrame = CFrame.new(at), Color = color:Lerp(WHITE, 0.4), Material = Enum.Material.Neon, Transparency = 1 }, folder)
		if p then
			p:SetAttribute("NeonOK", true)
			table.insert(bits, { p = p, a = i / 6 * math.pi * 2, r = radius * 0.86, spin = 0.9, order = i / 6, mark = true })
		end
	end
	local glow = nil
	pcall(function()
		local host = part({ Name = "RuneGlow", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(at + UP * 2), Transparency = 1 }, folder)
		glow = host and new("PointLight", { Color = color, Range = radius * 2.2, Brightness = 0 }, host)
	end)
	anim(life, function(k)
		local fadeOut = if k > 0.8 then (k - 0.8) / 0.2 else 0
		for _, b in bits do
			local shown = math.clamp((k * 5 - b.order) * 3, 0, 1) -- (drawn round, piece by piece)
			local a = b.a + k * life * b.spin * 0.5
			local pos = at + Vector3.new(math.cos(a) * b.r, 0.06, math.sin(a) * b.r)
			b.p.CFrame = CFrame.new(pos) * CFrame.Angles(0, -a + (if b.mark then math.pi / 4 else math.pi / 2), 0)
			b.p.Transparency = 1 - shown * (1 - fadeOut) * 0.85
		end
		if glow then
			glow.Brightness = 3 * math.min(1, k * 4) * (1 - fadeOut)
		end
	end)
end
-- a bolt of lightning from above to a spot: a jagged line that flashes and thins away
local function fxBolt(folder: Instance?, to: Vector3, color: Color3, height: number, thick: number?)
	local rng = Random.new()
	local from = to + UP * height + Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * height * 0.18
	local pts = { from }
	local n = 7
	for i = 1, n - 1 do
		table.insert(pts, from:Lerp(to, i / n) + Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * height * 0.07)
	end
	table.insert(pts, to)
	local w0 = thick or 0.6
	local made = {}
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local p = part({ Name = "Bolt", Size = Vector3.new(w0, w0, (b - a).Magnitude + 0.3), CFrame = CFrame.lookAt((a + b) / 2, b), Color = color:Lerp(WHITE, 0.65), Material = Enum.Material.Neon }, folder)
		if p then
			p:SetAttribute("NeonOK", true)
			table.insert(made, p)
		end
	end
	local light = nil
	pcall(function()
		local host = part({ Name = "BoltGlow", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(to + UP * 3), Transparency = 1 }, folder)
		light = host and new("PointLight", { Color = color:Lerp(WHITE, 0.4), Range = 46, Brightness = 9 }, host)
	end)
	anim(0.45, function(k)
		local w = w0 * (1 - k) + 0.05
		for _, p in made do
			p.Transparency = k * k
			p.Size = Vector3.new(w, w, p.Size.Z)
		end
		if light then
			light.Brightness = 9 * (1 - k)
		end
	end)
	fxWave(folder, to + UP * 0.1, color, 1, 10, 0.5)
	fxBurst(folder, to + UP * 0.5, color, 16, { speed0 = 8, speed1 = 24, size = 0.5 })
	sound("gate.surge", to, { rank = 3 })
end

local function bossEntrance(d: any, S: any, P: any)
	local at = v3(d.at) or (S.me + S.facing * 20)
	local model = modelNear(at, "Boss", 45) or modelNear(at, nil, 25)
	local B = bounds(model)
	local scale = math.max(0.5, tonumber(d.scale) or 1)
	local ignore = ignoreList({ S.folder, model })
	P.ignore = ignore
	local feetY = if B then B.bottom else groundY(at, ignore)
	local H = if B then math.max(3, B.top - B.bottom) else 7 * scale
	local R = if B then math.max(1.5, math.max(B.size.X, B.size.Z) * 0.5) else H * 0.35
	local c = if B then B.center else Vector3.new(at.X, feetY + H * 0.5, at.Z)
	local foot = Vector3.new(c.X, feetY, c.Z)
	local front = flat((v3(d.look) or S.me) - foot) or flat(S.me - foot) or Vector3.new(0, 0, 1)
	local side = front:Cross(UP).Unit
	local big = H >= 18 or scale >= 2
	local wideK = if big then 1.35 else 1
	local face = foot + UP * (H * 0.86) + front * (R * 0.35)
	local rank = rankOf(d.rank)
	local color = rankColor(rank, d.red)
	local hold = math.clamp((tonumber(d.hold) or 5.2) - 0.25, 3.6, 7)
	local folder = S.folder
	-- which entrance: the same boss always arrives the same way
	local key = tostring(d.monster or d.title or "boss")
	local sum = 0
	for i = 1, #key do
		sum += string.byte(key, i) * i
	end
	local style = ({ "erupt", "storm", "ritual", "void" })[sum % 4 + 1]
	local spec = { style = "slam", rank = rank, red = d.red, kicker = string.format("%s-RANK BOSS", LETTERS[rank]), title = d.title or "Boss", sub = d.sub, hold = math.max(1.6, hold * 0.4) }
	P.cardSpec = spec
	P.handBack = { face = c }
	P.followsMe = false
	P.subject = model
	P.linger = 2.5
	local back = (R + H * 1.25 + 9) * wideK
	local at3 = foot + UP * (H * 0.6)
	local e3 = clearEye(at3, foot + front * back + side * (back * 0.26) + UP * (H * 0.22 + 2), ignore)
	local dist1 = R + math.max(3.5, H * 0.32)
	local at1 = foot + UP * (H * 0.5) -- (its chest, not its feet)
	local e2 = foot + front * (dist1 * 1.05) + side * (H * 0.1) + UP * (H * 0.55)
	local tRoar = hold * 0.46
	-- THE SHOTS
	if style == "ritual" or style == "void" then
		-- 1. from high, circling down round it while the circle draws itself
		local a0 = math.atan2(front.Z, front.X) - 0.55
		local a1 = a0 + 0.95
		local r0, r1 = back * 0.8, dist1 * 1.25
		local h0, h1 = H * 1.25 + 5, H * 0.5
		P:shot(hold * 0.4, MOVES.orbit(foot, a0, a1, r0, r1, h0, h1, at1 + UP * (H * 0.2), face), { ease = "inOut", fov = { 62, 48 }, roll = { -6, 3 } })
		local eEnd = foot + Vector3.new(math.cos(a1) * r1, h1, math.sin(a1) * r1)
		-- 2. a hard push in on its face as it roars
		P:shot(hold * 0.14, MOVES.dolly(eEnd, eEnd:Lerp(face, 0.35), face, face), { ease = "outExpo", fov = { 48, 40 }, dof = { at = face, radius = math.max(4, H * 0.4), far = 0.4 } })
		P:shot(hold * 0.16, MOVES.dolly(eEnd:Lerp(face, 0.35), e3, face, at3), { ease = "outExpo", fov = { 40, if big then 72 else 64 } })
	else
		-- 1. close on its body at chest height, creeping in, the floor coming alight
		local e1 = foot + front * (dist1 * 1.5) + side * (H * 0.14) + UP * (H * 0.42)
		local e1b = e1 - front * (dist1 * 0.12)
		P:shot(hold * 0.28, MOVES.dolly(e1, e1b, at1, at1 + UP * 0.3), { ease = "smooth", fov = { 56, 52 }, roll = { 7, 4 }, dof = { radius = math.max(3, H * 0.15), far = 0.55, near = 0.3 } })
		-- 2. the crane: up its body to its face as it roars
		P:shot(hold * 0.24, MOVES.dolly(e1b, e2, at1 + UP * 0.3, face), { ease = "inOut", fov = { 52, 44 }, roll = { 4, -2 }, dof = { at = face, radius = math.max(4, H * 0.4), far = 0.4 } })
		-- 3. the pull back: fast, out to frame it against its room
		P:shot(hold * 0.16, MOVES.dolly(e2, e3, face, at3), { ease = "outExpo", fov = { 44, if big then 72 else 64 } })
	end
	-- held wide, drifting round it, while the name sinks in
	P:shot(math.max(0.6, hold - P.length), MOVES.dolly(e3, clearEye(at3, e3 + side * (back * 0.12) - front * (back * 0.05), ignore), at3, at3 + UP * 0.5), { ease = "smooth", fov = { if big then 72 else 64, if big then 66 else 58 } })
	-- THE EFFECTS, in layers
	local ringR = R * 1.9 + 6
	P:at(0, function()
		sound("gate.surge", c, { rank = rank })
		call("CombatFx", "shake", 0.25)
		fxCircle(folder, foot, color, ringR, hold + 1.5)
		-- (mist rolling out over the floor)
		fxBurst(folder, foot + UP * 0.6, color:Lerp(Color3.new(0, 0, 0), 0.5), 26, { texture = "rbxasset://textures/particles/smoke_main.dds", size = 7, grow = 2.2, alpha = 0.72, speed0 = 4, speed1 = 12, spread = 85, gravity = 0, drag = 1.2, life0 = 2.5, life1 = 4.5, emission = 0.2 })
	end)
	if style == "erupt" then
		P:at(hold * 0.1, function()
			cracks(folder, foot, color, R * 3 + 12, 16)
			call("CombatFx", "shake", 0.5)
		end)
		P:at(hold * 0.26, function()
			for i = 1, 5 do
				local a = i / 5 * math.pi * 2
				local spot = foot + Vector3.new(math.cos(a), 0, math.sin(a)) * (ringR * 0.8)
				task.delay(i * 0.07, function()
					fxBurst(folder, spot, color, 22, { speed0 = 18, speed1 = 44, spread = 18, gravity = -30, size = 1.1 })
					fxWave(folder, spot + UP * 0.1, color, 0.5, 6, 0.5)
				end)
			end
		end)
	elseif style == "storm" then
		for i = 1, 6 do
			P:at(hold * (0.06 + i * 0.055), function()
				local a = i * 2.4
				fxBolt(folder, foot + Vector3.new(math.cos(a), 0, math.sin(a)) * (ringR * (0.6 + (i % 3) * 0.25)), color, H * 2 + 24)
				call("CombatFx", "shake", 0.3)
			end)
		end
	elseif style == "ritual" then
		for i = 1, 6 do
			P:at(hold * (0.05 + i * 0.05), function()
				local a = i / 6 * math.pi * 2
				pillar(folder, foot + Vector3.new(math.cos(a), 0, math.sin(a)) * ringR, color, H * 1.6 + 10, hold * 0.6)
			end)
		end
	else -- void: a ball of dark swallows it, then tears open
		P:at(hold * 0.06, function()
			local dark = part({ Name = "Void", Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(c), Color = Color3.new(0, 0, 0), Material = Enum.Material.Neon, Transparency = 0.05 }, folder)
			local rim = part({ Name = "VoidRim", Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(c), Color = color, Material = Enum.Material.ForceField, Transparency = 0.2 }, folder)
			local full = math.max(H, R * 2) * 1.5
			local grow = tRoar - hold * 0.06
			anim(grow + 0.25, function(k)
				local t = k * (grow + 0.25)
				local s = if t < grow then full * ease("out", t / grow) else full * (1 - ease("inExpo", (t - grow) / 0.25))
				s = math.max(0.1, s)
				if dark then
					dark.Size = Vector3.new(s, s, s)
				end
				if rim then
					rim.Size = Vector3.new(s, s, s) * 1.08
				end
			end, function()
				for _, p in { dark, rim } do
					if p then
						p.Transparency = 1
					end
				end
			end)
		end)
	end
	-- THE ROAR: everything goes off at once
	P:at(tRoar, function()
		roar(model, foot + UP * 0.3, color, math.max(R, H * 0.3))
		call("CombatFx", "impactFrame", "black")
		flash(color:Lerp(WHITE, 0.5), 0.55, 0.35)
		pillar(folder, foot, color, H * 3 + 20, hold * 0.5)
		fxWave(folder, foot + UP * 0.15, color, R, ringR * 2.4, 0.9, true)
		task.delay(0.14, function()
			fxWave(folder, foot + UP * 0.15, color:Lerp(WHITE, 0.4), R, ringR * 1.8, 0.8)
		end)
		task.delay(0.3, function()
			fxWave(folder, foot + UP * 0.15, color, R, ringR * 3, 1.1)
		end)
		fxBurst(folder, c, color, 70, { speed0 = 20, speed1 = 60, size = 1.2, life0 = 0.8, life1 = 1.8 })
		fxBurst(folder, foot + UP * 1, color:Lerp(Color3.new(0, 0, 0), 0.4), 24, { texture = "rbxasset://textures/particles/smoke_main.dds", size = 6, grow = 2.6, alpha = 0.6, speed0 = 14, speed1 = 30, spread = 80, gravity = 2, drag = 2, life0 = 1.5, life1 = 3, emission = 0.3 })
		if style == "storm" then
			fxBolt(folder, foot, color, H * 2 + 30, 1.4)
		end
	end)
	P:at(tRoar + hold * 0.14, function()
		card(spec)
		call("CombatFx", "shake", 0.8)
		call("UiSounds", "play", "bossStart")
		-- (embers left hanging in the air, rising slowly)
		fxBurst(folder, foot + UP * (H * 0.4), color, 40, { speed0 = 2, speed1 = 9, size = 0.45, gravity = 3, drag = 1, life0 = 2, life1 = 3.5 })
	end)
	P.grade = function(t: number)
		local build = math.clamp(t / tRoar, 0, 1)
		local k = math.clamp((t - tRoar) / 0.25, 0, 1) * (1 - math.clamp((t - tRoar - 0.9) / 0.5, 0, 1))
		return { sat = -0.1 - 0.2 * build + 0.25 * k, con = 0.12 + 0.1 * build + 0.2 * k, bri = -0.06 * build + 0.05 * k, tint = WHITE:Lerp(color, 0.12 * build) }
	end
end

DIRECT.bossIntro = function(d, S, P)
	local ok, err = pcall(bossEntrance, d, S, P)
	if not ok or #P.shots == 0 then
		if not ok then
			warn("[Cinematics] boss entrance: " .. tostring(err))
		end
		table.clear(P.shots)
		table.clear(P.cues)
		P.length = 0
		bossShots(d, S, P, false)
	end
end
DIRECT.midBoss = function(d, S, P)
	bossShots(d, S, P, true)
end

-- THE GATE IS CLEARED: a beat of slow motion, then round you
DIRECT.gateCleared = function(d, S, P)
	local feet = Vector3.new(S.me.X, groundY(S.me, S.ignore), S.me.Z)
	local head = feet + UP * 4.4
	local chest = feet + UP * 3
	local from = flat(S.cam.Position - S.me) or -S.facing
	local a0 = math.atan2(from.Z, from.X)
	local rank = rankOf(d.rank)
	P.ignore = S.ignore
	P:shot(0.8, MOVES.orbit(feet, a0, a0 + 0.25, 10, 8.5, 3.8, 3.4, chest + UP * 0.6, chest + UP * 0.6), { ease = "out", fov = { S.camFov, 48 }, focus = chest, dof = { at = chest, radius = 3, far = 0.5 } })
	P:shot(2.8, MOVES.orbit(feet, a0 + 0.25, a0 + 2.5, 8.5, 12, 3.4, 5.8, chest + UP * 0.6, chest + UP * 0.4), { ease = "inOut", fov = { 48, 60 }, focus = chest })
	local slowed: { [any]: number } = {}
	local function slow(on: boolean)
		pcall(function()
			local _, _, hum = me()
			local animator = hum and hum:FindFirstChildOfClass("Animator")
			if not animator then
				return
			end
			if on then
				for _, tr in animator:GetPlayingAnimationTracks() do
					slowed[tr] = tr.Speed
					tr:AdjustSpeed(tr.Speed * 0.22)
				end
			else
				for tr, sp in slowed do
					pcall(function()
						tr:AdjustSpeed(if sp > 0 then sp else 1)
					end)
				end
				table.clear(slowed)
			end
		end)
	end
	P:at(0, function()
		slow(true)
		call("CombatFx", "hitstop", 0.2)
		call("CombatFx", "impactFrame", "white")
		call("CombatFx", "punch", 6)
		sound("gate.close", nil, { rank = rank })
	end)
	P:at(0.8, function()
		slow(false)
		call("CombatFx", "roomClear", feet + UP * 3)
		call("CombatFx", "emitAt", "motes", CFrame.new(feet + UP * 0.5), 28, GOLD, 1.5)
		call("UiSounds", "play", "unlock")
	end)
	P:at(0.95, function()
		card({ style = "slam", gate = true, rank = rank, color = GOLD, kicker = gateLabel(d, rank), title = "GATE CLEARED", sub = d.title, hold = 2.1 })
	end)
	P.grade = function(t: number)
		local k = 1 - math.clamp((t - 0.6) / 0.6, 0, 1)
		return { sat = 0.05 + 0.15 * (1 - k), con = 0.1 + 0.15 * k, bri = 0.04 * k, tint = WHITE:Lerp(Color3.fromRGB(255, 246, 225), 0.5) }
	end
	P.cleanup = { function()
		slow(false)
	end }
	P.handBack = { keep = true }
	P.cardSpec = { style = "slam", gate = true, rank = rank, color = GOLD, kicker = gateLabel(d, rank), title = "GATE CLEARED", sub = d.title }
end

-- THE RAID FELL: the colour drains, the camera draws away, black
DIRECT.gateFailed = function(d, S, P)
	local focus = if S.alive then S.me else (v3(d.at) or S.me)
	local dir = flat(S.cam.Position - focus) or -S.facing
	local side = dir:Cross(UP).Unit
	local rank = rankOf(d.rank)
	P.ignore = S.ignore
	P.followsMe = false
	local e0 = focus + dir * 7 + side * 1.5 + UP * 2.5
	local e1 = clearEye(focus + UP * 1.5, focus + dir * 20 + side * 4 + UP * 12, S.ignore)
	P:shot(4, MOVES.dolly(e0, e1, focus + UP * 1.5, focus + UP * 0.5), { ease = "smooth", fov = { 55, 64 }, roll = { 0, 3 } })
	P:at(0, function()
		call("UiSounds", "play", "defeat")
		call("CombatFx", "shake", 0.25)
	end)
	P:at(0.8, function()
		card({ style = "soft", gate = true, rank = rank, color = GREY, kicker = gateLabel(d, rank), title = "RAID FAILED", sub = d.title, hold = 2.2 })
	end)
	P:at(3.2, function()
		fadeTo(BLACK, 0.8)
	end)
	P.grade = function(t: number)
		local k = ease("smooth", t / 1.4)
		return { sat = -0.9 * k, con = 0.05 + 0.15 * k, bri = -0.03 * k, tint = WHITE:Lerp(Color3.fromRGB(205, 215, 235), k) }
	end
	P.vignette = function(t: number)
		return 0.45 * ease("smooth", t / 1.5)
	end
	P.handBack = { keep = true }
	P.cardSpec = { style = "soft", gate = true, rank = rank, color = GREY, kicker = gateLabel(d, rank), title = "RAID FAILED", sub = d.title }
end

-- A GATE TEARS OPEN IN THE STREET
DIRECT.gateOpen = function(d, S, P)
	local at = v3(d.at) or (S.me + S.facing * 40)
	local rank = rankOf(d.rank)
	local red = d.red == true
	local g = cfg.gateNear and cfg.gateNear(at) or nil
	local size = (g and g.size) or (8 + rank * 3)
	local core = if g and g.core then g.core.CFrame.Position else at + UP * (size / 2 + 1.5)
	local toMe = flat(S.me - at) or -S.facing
	local side = toMe:Cross(UP).Unit
	local ignore = S.ignore
	P.ignore = ignore
	local eye = clearEye(core, at + toMe * (size * 1.5 + 12) + side * (size * 0.5) + UP * 2.5, ignore)
	local eye2 = eye + (core - eye).Unit * (size * 0.35)
	local spec = { style = "slam", gate = true, rank = rank, red = red, kicker = if red then "RED GATE" else "GATE DETECTED", title = d.title or "A Gate has opened", sub = string.format("%s-rank reading", LETTERS[rank]), hold = 1.4 }
	P.cardSpec = spec
	P:shot(0.3, MOVES.whip(S.cam.Position, S.camAhead, core, eye), { ease = "inOutExpo", blur = 18, fov = { S.camFov, 60 }, collide = false })
	P:shot(2.0, MOVES.dolly(eye, eye2, core, core + UP * 0.5), { ease = "out", fov = { 60, 54 }, roll = { -3, 0 } })
	P:shot(0.45, MOVES.dolly(eye2, eye2 - (core - eye).Unit * 3 + UP * 1.5, core + UP * 0.5, core), { ease = "smooth", fov = { 54, 58 } })
	P:at(0.3, function()
		if g and g.vfx then
			pcall(g.vfx.surge, g.vfx, 1.6)
		end
		call("CombatFx", "flash", core, if red then RED else Color3.fromRGB(150, 200, 255), size * 1.4)
		call("CombatFx", "shake", 0.55)
		call("CombatFx", "groundRing", at + UP * 0.2, if red then RED else Color3.fromRGB(120, 180, 255), size * 1.8, { dust = true })
		sound("gate.open", core, { rank = rank })
		sound("city.panic", at + toMe * 10 + UP * 3, { duration = 4 })
		runners(S.folder, at, toMe, side, 4, 2.6)
	end)
	P:at(0.55, function()
		card(spec)
	end)
	P.handBack = { keep = true }
end

-- A COLOSSUS RISES IN THE CITY
DIRECT.worldBoss = function(d, S, P)
	local at = v3(d.at) or (S.me + S.facing * 80)
	local rank = rankOf(d.rank or 6)
	local hold = math.clamp(tonumber(d.hold) or 4.5, 3.4, 6)
	local model = modelNear(at, nil, 80)
	local B = bounds(model)
	local H = if B and (B.top - B.bottom) > 12 then B.top - B.bottom else 32 * math.max(0.5, tonumber(d.scale) or 1)
	local floor = if B then B.bottom else groundY(at, S.ignore)
	local base = Vector3.new(at.X, floor, at.Z)
	local toMe = flat(S.me - at) or -S.facing
	local side = toMe:Cross(UP).Unit
	local ignore = ignoreList({ S.folder, model })
	P.ignore = ignore
	local D = math.clamp(H * 1.45, 32, 150)
	local e0 = clearEye(base + UP * (H * 0.4), base + toMe * D + side * (D * 0.25) + UP * 2, ignore)
	local e1 = e0 + UP * 4 - toMe * (D * 0.05)
	local e2 = clearEye(base + UP * (H * 0.6), e1 - toMe * (D * 0.1) + UP * 3, ignore)
	local spec = { style = "banner", danger = true, rank = rank, color = RED, kicker = "WORLD BOSS", title = d.title or "Something huge", sub = d.sub, hold = math.max(1.4, hold * 0.4) }
	P.cardSpec = spec
	P:shot(0.35, MOVES.whip(S.cam.Position, S.camAhead, base + UP * (H * 0.3), e0), { ease = "inOutExpo", blur = 18, fov = { S.camFov, 72 }, collide = false })
	P:shot(hold * 0.55, MOVES.dolly(e0, e1, base + UP * (H * 0.25), base + UP * (H * 0.6)), { ease = "inOut", fov = { 72, 66 }, roll = { 4, 1 } })
	P:shot(hold * 0.45 - 0.35, MOVES.dolly(e1, e2, base + UP * (H * 0.6), base + UP * (H * 0.66)), { ease = "smooth", fov = { 66, 62 } })
	P:at(0.35, function()
		cracks(S.folder, base, Color3.fromRGB(255, 110, 60), math.clamp(H * 1.4, 24, 120), 18)
		call("CombatFx", "groundRing", base + UP * 0.2, Color3.fromRGB(255, 110, 60), math.clamp(H * 1.6, 20, 140), { dust = true })
		call("CombatFx", "debris", base, 14, Color3.fromRGB(90, 84, 80), H * 0.6, 1.4)
		call("CombatFx", "impactFrame", "black")
		call("CombatFx", "shake", 1.3)
		sound("gate.break", base, { rank = rank })
	end)
	for i, t in { 0.9, 1.6, 2.3 } do
		P:at(t, function()
			call("CombatFx", "shake", 1.1 - i * 0.2)
			call("CombatFx", "dust", base + side * (i * 6 - 12), H * 0.4, 10)
		end)
	end
	P:at(hold * 0.42, function()
		card(spec)
		call("UiSounds", "play", "bossStart")
	end)
	P.grade = function(t: number)
		local k = math.clamp((t - 0.35) / 0.3, 0, 1)
		return { sat = -0.15 * k, con = 0.1 + 0.15 * k, tint = WHITE:Lerp(Color3.fromRGB(255, 225, 210), k) }
	end
	P.linger = 14
	P.handBack = { face = base + UP * (H * 0.5) }
end

-- A CITY EVENT: a flyover and its banner
DIRECT.eventStart = function(d, S, P)
	local spec = { style = "banner", rank = rankOf(d.rank or 3), color = Color3.fromRGB(120, 200, 255), kicker = "CITY EVENT", title = d.title or "Something's happening", sub = d.sub, hold = 2.4 }
	P.cardSpec = spec
	local at = v3(d.at)
	if not at then
		P.bannerOnly = spec
		return
	end
	local dir = flat(at - S.me) or S.facing
	local side = dir:Cross(UP).Unit
	local h = math.clamp(probe(at + UP * 2, UP, 300, S.ignore) * 0.6, 24, 40)
	P.ignore = S.ignore
	local e0 = at - dir * 70 + side * 22 + UP * h
	local e1 = at + dir * 24 + side * 14 + UP * (h * 0.75)
	P:shot(3.4, MOVES.dolly(e0, e1, at, at + UP * 2), { ease = "inOut", fov = { 60, 64 }, roll = { -3, 2 }, collide = false })
	P:at(0.35, function()
		card(spec)
	end)
	P.handBack = { keep = true }
end

-- YOUR RANK ROSE: light round you, the badge forms
DIRECT.rankUp = function(d, S, P)
	local rank = rankOf(d.rank)
	local color = rankColor(rank)
	local feet = Vector3.new(S.me.X, groundY(S.me, S.ignore), S.me.Z)
	local from = flat(S.cam.Position - S.me) or -S.facing
	local a0 = math.atan2(from.Z, from.X)
	local was = tonumber(d.from) or 0
	local kicker = if was <= 0 then "AWAKENED" elseif d.reawaken or was >= 1 then "RE-AWAKENING" else "RANK UP"
	P.ignore = S.ignore
	P:shot(1.6, MOVES.orbit(feet, a0, a0 + 1.1, 11, 10, 0.9, 1.9, feet + UP * 2, feet + UP * 3), { ease = "inOut", fov = { 62, 56 }, dof = { radius = 3, far = 0.45 } })
	-- (up to your face, and you drift to the left third: the badge forms on the right)
	local rise = MOVES.orbit(feet, a0 + 1.1, a0 + 1.6, 10, 10.5, 1.9, 3.6, feet + UP * 3, feet + UP * 3.2)
	P:shot(2.4, function(k: number)
		local eye, at = rise(k)
		local fwd = flat(at - eye) or Vector3.new(0, 0, -1)
		return eye, at + fwd:Cross(UP) * (3 * k)
	end, { ease = "out", fov = { 54, 50 }, dof = { radius = 3, far = 0.45 } })
	P:at(0, function()
		pillar(S.folder, feet, color, 46, 3.8)
		call("CombatFx", "groundRing", feet + UP * 0.15, color, 7, { dust = true })
		call("CombatFx", "emitAt", "motes", CFrame.new(feet + UP * 0.5), 34, color, 1.6)
		call("CombatFx", "light", feet + UP * 3, color, 5, 8, 20, 3.5)
		call("UiSounds", "play", "shimmer")
	end)
	P:at(1.5, function()
		flash(WHITE, 0.6, 0.45)
		call("CombatFx", "emitAt", "rays", CFrame.new(feet + UP * 3), 1, color, 2.4)
		call("CombatFx", "shake", 0.45)
		card({ style = "badge", right = true, rank = rank, color = color, kicker = kicker, title = LETTERS[rank] .. "-RANK HUNTER", sub = if was <= 0 then "The world just got bigger." elseif d.reawaken or was >= 1 then "A second awakening. Almost unheard of." else "Stronger than you were.", hold = 1.7 })
	end)
	P.grade = function(t: number)
		local k = math.clamp(t / 0.6, 0, 1)
		return { sat = 0.08 * k, con = 0.12, bri = 0.03 * k, tint = WHITE:Lerp(color:Lerp(WHITE, 0.75), k) }
	end
	P.handBack = { keep = true }
end

-- THE DUEL: the camera between the two Hunters
DIRECT.duel = function(d, S, P)
	local mine = S.me
	local them: Vector3? = nil
	local best = 160
	pcall(function()
		for _, p in Players:GetPlayers() do
			if p ~= Players.LocalPlayer and p.Character then
				local r = p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if r and (r.CFrame.Position - mine).Magnitude < best then
					best = (r.CFrame.Position - mine).Magnitude
					them = r.CFrame.Position
				end
			end
		end
	end)
	local foe = them or (mine + S.facing * 40)
	local axis = flat(foe - mine) or S.facing
	local side = axis:Cross(UP).Unit
	local dist = (foe - mine).Magnitude
	local mid = (mine + foe) / 2
	local themHead, meHead = foe + UP * 1.6, mine + UP * 1.6
	P.ignore = S.ignore
	local e1 = mid + side * 2.4 - axis * (dist * 0.08) + UP * 0.1
	local e1b = e1 + axis * 1.6
	P:shot(0.9, MOVES.dolly(e1, e1b, themHead, themHead + UP * 0.1), { ease = "smooth", fov = { 46, 42 }, dof = { at = themHead, radius = 3, far = 0.55 } })
	P:shot(0.28, MOVES.whip(e1b, themHead, meHead), { ease = "inOutExpo", blur = 16, fov = { 42, 44 } })
	P:shot(0.7, MOVES.dolly(e1b, e1b - axis * 1.2, meHead, meHead), { ease = "smooth", fov = { 44, 40 }, dof = { at = meHead, radius = 3, far = 0.55 } })
	local wide = mid + side * (dist * 0.8 + 8) + UP * 4
	P:shot(0.72, MOVES.dolly(e1b - axis * 1.2, wide, meHead, mid + UP * 2), { ease = "outExpo", fov = { 40, 58 } })
	local info = duel.info
	local foeInfo = info and info.them
	local _, root = me()
	local myRank = 0
	pcall(function()
		myRank = (root and root.Parent and root.Parent:GetAttribute("Rank")) or 0
	end)
	P:at(0.05, function()
		local live = duel.info and duel.info.them or foeInfo
		card({ style = "versus", hold = 2.2, right = { name = (live and live.name) or "Rival", rank = (live and live.rank) or 3 }, rightAt = 0.1, left = { name = Players.LocalPlayer.DisplayName, rank = if myRank > 0 then myRank else 3 }, leftAt = 1.2, vsAt = 1.85 })
	end)
	P.handBack = { face = foe }
	P.cardSpec = { style = "versus" }
end

-- ANYTHING ELSE: fly to it, a title card
DIRECT.generic = function(d, S, P)
	local spec = { style = "slam", rank = rankOf(d.rank or 3), red = d.red, kicker = d.kicker or (if d.rank then LETTERS[rankOf(d.rank)] .. "-RANK" else "ALERT"), title = d.title or "", sub = d.sub, hold = 1.8 }
	P.cardSpec = spec
	local at = v3(d.at)
	if not at then
		if (d.title or "") ~= "" then
			P.bannerOnly = { style = "banner", rank = spec.rank, color = rankColor(spec.rank, d.red), kicker = spec.kicker, title = d.title, sub = d.sub, hold = 2.2 }
		end
		return
	end
	local dir = flat(at - S.me) or S.facing
	local side = dir:Cross(UP).Unit
	P.ignore = S.ignore
	local eA = clearEye(at + UP * 3, at - dir * 26 + side * 6 + UP * 11, S.ignore)
	P:shot(1.2, MOVES.dolly(S.cam.Position, eA, S.camAhead, at + UP * 3), { ease = "inOut", fov = { S.camFov, 58 }, collide = false })
	P:shot(1.6, MOVES.orbit(at, math.atan2((eA - at).Z, (eA - at).X), math.atan2((eA - at).Z, (eA - at).X) + 0.35, (Vector3.new(eA.X, 0, eA.Z) - Vector3.new(at.X, 0, at.Z)).Magnitude, 22, eA.Y - at.Y, eA.Y - at.Y - 1, at + UP * 3, at + UP * 3), { ease = "smooth", fov = { 58, 56 } })
	P:at(0.8, function()
		if (d.title or "") ~= "" then
			card(spec)
		end
	end)
	P.handBack = { keep = true }
end

return Cinematics
