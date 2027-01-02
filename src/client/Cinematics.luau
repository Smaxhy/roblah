--[[
	CUTSCENES IN THE LIVE CITY AND ITS DUNGEONS (BitLeveling): the shot system they're filmed
	with, and every cutscene the game plays there. (client/PlayerCamera is the camera the
	player drives the rest of the time.)

	THE CONTRACT. The server sends { fx = "cine", kind, at?, look?, title?, sub?, rank?, red?,
	hold?, ... } on the HunterLive remote and client/HunterLive hands it to Cinematics.play:
	  gateEnter    you are already at the way in: the screen is black, a slit of light stands in
	               it with the Gate's name and rank, and the dark parts on the entrance like a door.
	               Words only: the camera and the controls are never taken. 2.3 s the first time
	               you go in, 1.5 after.
	  bossIntro    three shots: how big it is, its roar with its name, then over your own shoulder,
	               which is where your camera already is when it is yours again. 3 s at most. A boss
	               you have met before this session, one that isn't on this client yet, or one far
	               off: its name alone, and the camera never leaves you.
	  midBoss      the same, shorter (2.2 s).
	  doorCloses   (a Double Dungeon: the party is in the Hollow) the way back, a slab of black stone
	               coming down over it, then round to the room and its rules. 3 s.
	  gateCleared  a beat of slow motion, the camera a third of the way round you: "GATE CLEARED". 2.4 s
	               the first time, the words alone after.
	  gateFailed   the colour drains, a slow draw back, black. 2.6 s.
	  gateOpen     (the city) the first Gate you see open in the street: the rift, people running. After
	               that a line on the news page.
	  worldBoss    up through the street (client/BossStagingsOwn S.street, by Entrances.rise): the road
	               heaves, its head and shoulders burst through, it climbs out over your own shoulder,
	               its face and its name. 6.5 s, on the server's clock. One that walked in (the Big
	               Hunt's, the siege's): three looks at it, 3.2 s. From streets away its name alone.
	  crownRise    a colossus rises in the city: 3.2 s, once.
	  eventStart   never the camera, and no words of its own: client/LiveEvents says it.
	  crowning     your class goes up a step at the class trials ({ tier = 1..3, title, sub?, class?,
	               subclass?, element?, color?, face?, seconds? }): in a place of its own
	               (client/RiseScene): your weapon forty studs tall behind you. 3, 4 or 5 s by the
	               step. Scenes off: its title card alone.
	  (anything else) a generic shot: fly to `at`, a title card from title and sub.
	And three this client plays on its own:
	  rankUp       the life's Hunter rank went up: light rises round you where you stand. Never for the
	               first rank: Rank Day's orb (UI/RankDay) has shown that one. Cinematics.seeRank hears
	               every rank the client learns (client/App's life, the character's Rank); it
	               plays the next time your character stands in the city, away from any fight.
	  classUp      your class went up a step (client/Movement, the server's "classUp"): the crowning's
	               place, short, in the class's element, and its new name. 2.6 s.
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
	    from someone fighting or inside a Gate: they get the words alone, or nothing. Your own
	    (a rank, a class) wait for the fight to be over, or are words too.
	  - A scene is for the first time: the same one again this session is shorter, or its words
	    alone (Cinematics.metBefore).
	  - Nothing holds the camera while you are being hurt: the first hit ends the scene.
	  - Any key, a click, a tap, or a controller's B or Start skips (not in its first moment, so
	    a held attack doesn't), and the key that skipped does nothing else. A boss's turn and its
	    last blow come in the middle of your blows: those only by Enter, B, Start or SKIP.
	  - The HUD, the controls and the camera come back as they were: the camera eases back to
	    your character from where the shot ended, facing what it was about. An error anywhere
	    puts everything back at once.
	  - "Cutscenes" (Settings): Full, Short (name cards only for a Gate and a boss, the rest
	    faster, the city's as words), Off. Nothing here is sent to the server: a boss stays
	    inert for its own hold, not ours.
	  - THE WATCHDOG (Cinematics.watchdog, on its own heartbeat): a cutscene that broke, ran past
	    its end, lost its character (a respawn, a fall) or outlived its Gate is stopped and the
	    camera is Roblox's own again (Custom, on your Humanoid), with the controls. While you
	    walk the camera is never left Scriptable.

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
	bossPhase = { prio = 8, fight = true, urgent = true },
	lastBlow = { prio = 10, fight = true, urgent = true },
	gateEnter = { prio = 7, fight = true },
	doorCloses = { prio = 7, fight = true },
	beneathGate = { prio = 8, fight = true }, -- (the gate behind the wall: client/Beneath/GateScene)
	gateFailed = { prio = 6, fight = true },
	gateCleared = { prio = 6, fight = true },
	duel = { prio = 6, fight = true },
	worldBoss = { prio = 5, city = true },
    crownRise = { prio = 5, city = true },
	gateOpen = { prio = 3, city = true },
	eventStart = { prio = 3, city = true },
	islandFilm = { prio = 7 }, -- (an act of an island's story: client/SaltwindFilm)
	monarchDuel = { prio = 11, fight = true, urgent = true }, -- (the Monarch Invasion's scene, everybody at once: client/Invasion/Duel)
	crowning = { prio = 6 },
	rankUp = { prio = 2, own = true },
	classUp = { prio = 2, own = true },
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
-- (one of the game's own shared tables, Games/BitLeveling)
local function shared_(name: string): any
	local ok, m = pcall(function()
		local life = game:GetService("ReplicatedStorage"):FindFirstChild("LifeSim") :: any
		return require(life.Games.BitLeveling:FindFirstChild(name))
	end)
	return if ok then m else nil
end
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
	if ok and path == "CombatFx" then
		local Snd = mod("SceneSfx") -- (what is drawn is heard)
		if Snd then
			pcall(Snd.fx, fn, ...)
		end
	end
	if not ok then
		-- (a scene goes on without it, but says what it went without: the mod menu's Checks)
		local w = mod("FxWatch")
		if w and w.fail then
			w.fail("a scene's " .. path .. "." .. fn, res)
		end
	end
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
-- "full" | "short" | "off" (Settings > Cutscenes). An older save's "fights" reads as "short".
--   full   a Gate's way in is a fade and its title card; a boss gets a short look from the camera
--   short  title cards only: the camera is never taken for a Gate or a boss
--   off    nothing plays
function Cinematics.mode(): string
	local m = Cinematics.settings().cutscenes
	if m == "fights" then
		return "short"
	end
	return if m == "off" or m == "short" then m else "full"
end
-- the longest any of them may hold the screen (seconds): a Gate's way in, a boss, the rest
Cinematics.MAX = { gateEnter = 2.4, bossIntro = 7, midBoss = 4.2, bossPhase = 3, lastBlow = 3.8, doorCloses = 3, gateCleared = 3, gateFailed = 3, crownRise = 4.7, worldBoss = 3.6, islandFilm = 8, monarchDuel = 10.4, other = 5 }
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
	if Cinematics.settings().cutscenes=="full" then return false end
	if Cinematics.mode() == "short" then
		return true
	end
	local Kit = mod("UI/Kit")
	return (Kit and Kit.cineLength == "short") or Cinematics.settings().cineLength == "short"
end

-- ── what you have already seen (this session): a scene is for the first time ───────────
-- the same boss again, the second Gate you walk into, the tenth one you clear: shorter, or its
-- words alone. (The kinds that are never the same twice, a rank or a class, are always whole.)
local ONE_OF_A_KIND = { bossIntro = true, midBoss = true, worldBoss = true, crownRise = true }
local ALWAYS_WHOLE = { beneathGate = true, bossPhase = true, lastBlow = true, rankUp = true, classUp = true, crowning = true, duel = true, monarchDuel = true }
local met: { [string]: boolean } = {}
local function metKey(d: any): string
	local kind = tostring(d.kind)
	return if ONE_OF_A_KIND[kind] then kind .. "|" .. tostring(d.monster or d.title) else kind
end
function Cinematics.metBefore(d: any): boolean
	return not ALWAYS_WHOLE[tostring(d.kind)] and met[metKey(d)] == true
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
			-- (MKShown: out of sight while it gets its own shape, Hunter/MonsterKit: it is there all the same,
			-- or a boss met this moment had no size, and its scene was words alone)
			if d:IsA("BasePart") and math.min(d.Transparency, tonumber(d:GetAttribute("MKShown")) or 1) < 0.98 then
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
		if r and (not attr or m:GetAttribute(attr)) and not m:GetAttribute("RisenBy") then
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
-- words on the screen only, for `len` seconds: the camera and the controls are never taken
function Plan:screen(len: number)
	self.screenOnly = true
	self.length = len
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
	self.scaled = (self.scaled or 1) * s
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
		local Theme = mod("UI/Theme")
		local F = (Theme and Theme.fonts) or {}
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
			Name = "Skip", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -6), Size = UDim2.fromOffset(130, 44),
			BackgroundTransparency = 1, Text = "SKIP  >", TextColor3 = WHITE, TextTransparency = 1,
			FontFace = F.displayMed or Font.fromEnum(Enum.Font.GothamBold), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 8, AutoButtonColor = false,
		}, gui)
		skip:SetAttribute("UiSound", "close")
		local hint = new("TextLabel", {
			Name = "Hint", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -92, 1, -17), Size = UDim2.fromOffset(220, 22),
			BackgroundTransparency = 1, Text = "", TextColor3 = (Theme and Theme.colors.sub) or GREY, TextTransparency = 1,
			FontFace = F.uiMedium or Font.fromEnum(Enum.Font.Gotham), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 8,
		}, gui)
		pcall(function()
			skip.Activated:Connect(function()
				if Cinematics.skipFilm() then
					return
				end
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
local filming = false -- (one of client/Films: Cinematics.film)
local filmSkip: (() -> ())? = nil -- (SKIP pressed while one of them plays)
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
-- (`under`: beneath the title card, so the words read on it)
local function flash(color: Color3, alpha: number, d: number, hold: number?, under: boolean?)
	if not ensureUi() then
		return
	end
	local f = ui.flash
	f.ZIndex = if under then 3 else 9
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
	f.ZIndex = 9
	f.BackgroundColor3 = color
	local from = 1 - f.BackgroundTransparency
	ui.flashState = { color = color, alpha = from }
	anim(d, function(k)
		local a = lerp(from, 1, ease("smooth", k))
		f.BackgroundTransparency = 1 - a
		ui.flashState.alpha = a
	end)
end

-- THE DARK PARTS (a Gate's way in): black, a slit of light standing in it (the one in the game's
-- name), and after `hold` the two halves slide off to the sides with the light on their edges
local function doors(color: Color3, hold: number, open: number)
	if not ensureUi() then
		return
	end
	local old = ui.gui:FindFirstChild("Doors")
	if old then
		old:Destroy()
	end
	local root = new("Frame", { Name = "Doors", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3 }, ui.gui)
	local halves = {}
	for i = 1, 2 do
		local left = i == 1
		local half = new("Frame", { Name = if left then "Left" else "Right", AnchorPoint = Vector2.new(if left then 1 else 0, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0.5, 2, 1, 0), BackgroundColor3 = BLACK, BorderSizePixel = 0, ZIndex = 3 }, root)
		local edge = new("Frame", { Name = "Edge", AnchorPoint = Vector2.new(if left then 1 else 0, 0.5), Position = UDim2.fromScale(if left then 1 else 0, 0.36), Size = UDim2.new(0, 2, 0, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 4 }, half)
		local glow = new("Frame", { Name = "Glow", AnchorPoint = Vector2.new(if left then 1 else 0, 0.5), Position = UDim2.fromScale(if left then 1 else 0, 0.36), Size = UDim2.new(0.055, 0, 0, 0), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 3 }, half)
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, if left then 1 else 0.35), NumberSequenceKeypoint.new(0.5, 0.82), NumberSequenceKeypoint.new(1, if left then 0.35 else 1) }) }, glow)
		halves[i] = { half, edge, glow }
	end
	ui.flashState = { color = BLACK, alpha = 1 }
	local total = hold + open
	anim(total, function(k)
		local t = k * total
		local tall = 0.34 * ease("outExpo", math.clamp(t / 0.55, 0, 1))
		local gap = 0
		if t > hold then
			local e = math.clamp((t - hold) / open, 0, 1)
			tall = lerp(tall, 1, ease("out", math.min(1, e * 2.2)))
			gap = 0.62 * ease("inOut", e)
			ui.flashState.alpha = 1 - e
		end
		for i, h in halves do
			h[1].Position = UDim2.fromScale(0.5 + (if i == 1 then -gap else gap), 0)
			local y = lerp(0.36, 0.5, math.clamp((tall - 0.34) / 0.66, 0, 1))
			for j = 2, 3 do
				h[j].Position = UDim2.fromScale(if i == 1 then 1 else 0, y)
				h[j].Size = UDim2.new(h[j].Size.X.Scale, h[j].Size.X.Offset, tall, 0)
			end
		end
	end, function()
		root:Destroy()
		maybeHide()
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
-- Where a card stands while the keys are on the screen (its lower edge, of the height): GATE CLEARED lay across
-- the move bar, on a phone across the thumb's buttons
Cinematics.OVER = { wide = 0.72, narrow = 0.47 }
local function card(spec: any)
	if not ensureUi() then
		return
	end
	clearCard()
	call("SceneSfx", "named", spec)
	local Theme = mod("UI/Theme")
	local HunterUi = mod("UI/HunterUi")
	local F = (Theme and Theme.fonts) or {}
	local display = F.display or Font.fromEnum(Enum.Font.GothamBlack)
	local displayMed = F.displayMed or Font.fromEnum(Enum.Font.GothamBold)
	local uiMed = F.uiMedium or Font.fromEnum(Enum.Font.GothamMedium)
	local TC = (Theme and Theme.colors) or {}
	local PLATE, WORDS, SUB = TC.panel or BLACK, TC.text or WHITE, TC.sub or GREY
	local style = spec.style or "slam"
	local rank = rankOf(spec.rank)
	local color = spec.color or rankColor(rank, spec.red)
	local hold = spec.hold or 2.2
	local vp = viewport()
	-- (an upright phone: 820 wide hung over both edges, its badge outside the picture and its small line ten high)
	local narrow = vp.X < 700
	local s = if narrow then math.clamp(vp.X / 480, 0.7, 0.9) else math.clamp(vp.X / 1150, 0.62, 1.05)
	local span = math.min(820, math.floor((vp.X - 24) / s))
	local bars = math.max(ui.bars, 0.06)
	local fades = {}
	local root = new("Frame", { Name = "Card", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, ui.gui)
	ui.card, ui.cardLift = root, nil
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
		body.AnchorPoint = Vector2.new(0.5, if spec.top then 0 elseif spec.center then 0.5 else 1)
		body.Position = if spec.top then UDim2.new(0.5, 0, 0.1, 0) elseif spec.center then UDim2.fromScale(0.5, 0.5) elseif (spec.over or not owned) then UDim2.fromScale(0.5, Cinematics.OVER[if narrow then "narrow" else "wide"]) else UDim2.new(0.5, 0, 1 - bars - (if narrow then 0.085 else 0.035), 0) -- (a phone: over its own stick and JUMP)
		body.Size = UDim2.fromOffset(span, if narrow then 148 else 128)
		if not (spec.top or spec.center or spec.over) then
			ui.cardLift = function()
				local from, to = body.Position.Y.Scale, Cinematics.OVER[if narrow then "narrow" else "wide"]
				anim(0.25, function(k)
					body.Position = UDim2.fromScale(0.5, lerp(from, to, ease("out", k)))
				end)
			end
		end
		-- (a soft dark behind the words: ice, daylight and a hall full of fire are all behind a card)
		local veil = new("Frame", { Name = "Veil", Position = UDim2.fromOffset(-60, -26), Size = UDim2.new(1, 60, 1, 52), BackgroundColor3 = TC.shade or BLACK, BorderSizePixel = 0, ZIndex = 4 }, body)
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0.15), NumberSequenceKeypoint.new(0.45, 0.35), NumberSequenceKeypoint.new(1, 1) }) }, veil)
		table.insert(fades, { veil, "BackgroundTransparency", 0.3 })
		local b = if spec.plain then nil else badge(92)
		if b then
			(b :: any).AnchorPoint = Vector2.new(0, 0.5);
			(b :: any).Position = UDim2.new(0, 0, 0.5, 0)
			b.Parent = body
		end
		local x = if b then 110 else 0
		label({ Name = "Kicker", Position = UDim2.fromOffset(x, 2), Size = UDim2.new(1, -x, 0, 24), Text = string.upper(spec.kicker or ""), TextColor3 = color:Lerp(WHITE, 0.25), FontFace = displayMed, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6 }, body, fades)
		local title = label({ Name = "Title", Position = UDim2.fromOffset(x, 26), Size = UDim2.new(1, -x, 0, 58), Text = string.upper(spec.title or ""), TextColor3 = WORDS, FontFace = display, TextSize = 48, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7 }, body, fades)
		new("UITextSizeConstraint", { MaxTextSize = 48, MinTextSize = 17 }, title)
		local stroke = new("UIStroke", { Color = color:Lerp(BLACK, 0.55), Thickness = 2, Transparency = 0.2 }, title)
		table.insert(fades, { stroke, "Transparency", 0.2 })
		local rule = new("Frame", { Name = "Rule", Position = UDim2.fromOffset(x, 88), Size = UDim2.fromOffset(0, 3), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 6 }, body)
		table.insert(fades, { rule, "BackgroundTransparency", 0 })
		label({ Name = "Sub", Position = UDim2.fromOffset(x, 96), Size = UDim2.new(1, -x, 0, if narrow then 44 else 24), Text = spec.sub or "", TextColor3 = SUB, FontFace = uiMed, TextSize = 17, TextWrapped = narrow, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = if narrow then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6 }, body, fades)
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
	elseif style == "door" then
		-- the words of a Gate you are stepping into: under the slit of light, in the middle
		body.AnchorPoint = Vector2.new(0.5, 0)
		body.Position = UDim2.fromScale(0.5, 0.58)
		body.Size = UDim2.fromOffset(span, 124)
		label({ Name = "Kicker", Size = UDim2.new(1, 0, 0, 24), Text = string.upper(spec.kicker or ""), TextColor3 = color:Lerp(WHITE, 0.25), FontFace = displayMed, TextSize = 22, ZIndex = 6 }, body, fades)
		local title = label({ Name = "Title", Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 60), Text = string.upper(spec.title or ""), TextColor3 = WORDS, FontFace = display, TextSize = 48, TextScaled = true, ZIndex = 7 }, body, fades)
		new("UITextSizeConstraint", { MaxTextSize = 48, MinTextSize = 17 }, title)
		table.insert(fades, { new("UIStroke", { Color = BLACK, Thickness = 2, Transparency = 0.4 }, title), "Transparency", 0.4 })
		label({ Name = "Sub", Position = UDim2.fromOffset(0, 94), Size = UDim2.new(1, 0, 0, 24), Text = spec.sub or "", TextColor3 = SUB, FontFace = uiMed, TextSize = 17, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6 }, body, fades)
		inK = 0.3
		fader(fades, 0)
		anim(inK, function(k)
			state.alpha = ease("smooth", k)
			fader(fades, state.alpha)
		end)
	elseif style == "banner" then
		-- a band across the screen, slid in from the left, hazard-striped for danger
		body.AnchorPoint = Vector2.new(0.5, 0.5)
		local bandY = 0.7 - bars * 0.5
		body.Position = UDim2.fromScale(-0.6, bandY)
		body.Size = UDim2.new(1, 0, 0, 128)
		scale.Scale = 1
		local band = new("Frame", { Name = "Band", Size = UDim2.fromScale(1, 1), BackgroundColor3 = PLATE, BackgroundTransparency = 0.18, BorderSizePixel = 0, ZIndex = 5 }, body)
		table.insert(fades, { band, "BackgroundTransparency", 0.18 })
		for _, y in { 0, 1 } do
			local edge = new("Frame", { AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 6 }, body)
			table.insert(fades, { edge, "BackgroundTransparency", 0 })
		end
		if spec.danger and HunterUi then
			pcall(HunterUi.hazard, band, color, 8)
		end
		label({ Name = "Kicker", Position = UDim2.new(0, 0, 0, 12), Size = UDim2.new(1, 0, 0, 22), Text = string.upper(spec.kicker or ""), TextColor3 = color:Lerp(WHITE, 0.2), FontFace = displayMed, TextSize = 22 * s, ZIndex = 7 }, body, fades)
		local title = label({ Name = "Title", Position = UDim2.new(0.1, 0, 0, 34), Size = UDim2.new(0.8, 0, 0, 56), Text = string.upper(spec.title or ""), TextColor3 = WORDS, FontFace = display, TextSize = 48 * s, TextScaled = true, ZIndex = 7 }, body, fades)
		new("UITextSizeConstraint", { MaxTextSize = math.floor(54 * s), MinTextSize = 17 }, title)
		label({ Name = "Sub", Position = UDim2.new(0.1, 0, 0, 94), Size = UDim2.new(0.8, 0, 0, 22), Text = spec.sub or "", TextColor3 = SUB, FontFace = uiMed, TextSize = 17 * s, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 7 }, body, fades)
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
		local title = label({ Name = "Title", Position = UDim2.new(0, 0, 0, 244), Size = UDim2.new(1, 0, 0, 50), Text = string.upper(spec.title or ""), TextColor3 = WORDS, FontFace = display, TextSize = 48, ZIndex = 7 }, body, fades)
		new("UIStroke", { Color = color:Lerp(BLACK, 0.5), Thickness = 2 }, title)
		label({ Name = "Sub", Position = UDim2.new(0, 0, 0, 294), Size = UDim2.new(1, 0, 0, 22), Text = spec.sub or "", TextColor3 = SUB, FontFace = uiMed, TextSize = 17, ZIndex = 7 }, body, fades)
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
		scale.Scale = 1 -- (the whole screen: only the plates themselves are smaller on a small one)
		local function plate(side: string, who: any, y: number, delay: number)
			if type(who) ~= "table" then
				return
			end
			local r = rankOf(who.rank)
			local c = rankColor(r)
			local left = side == "left"
			local p = new("Frame", { Name = if left then "You" else "Them", AnchorPoint = Vector2.new(if left then 0 else 1, 0.5), Position = UDim2.fromScale(if left then -0.5 else 1.5, y), Size = UDim2.fromOffset(440, 84), BackgroundColor3 = PLATE, BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 5 }, body)
			new("UIScale", { Scale = math.min(s, vp.X * 0.9 / 440) }, p)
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
			label({ Position = UDim2.fromOffset(if left then 88 else 16, 8), Size = UDim2.new(1, -104, 0, 44), Text = string.upper(tostring(who.name or "")), TextColor3 = WORDS, FontFace = display, TextSize = 34, TextScaled = true, TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right, ZIndex = 7 }, p, fades)
			label({ Position = UDim2.fromOffset(if left then 88 else 16, 52), Size = UDim2.new(1, -104, 0, 22), Text = LETTERS[r] .. "-RANK HUNTER", TextColor3 = c:Lerp(WHITE, 0.25), FontFace = displayMed, TextSize = 17, TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right, ZIndex = 7 }, p, fades)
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
		local vs = label({ Name = "VS", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.fromOffset(160, 70), Text = "VS", TextColor3 = WORDS, FontFace = display, TextSize = 72, TextTransparency = 1, ZIndex = 8 }, body, {})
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
-- (the keys you walk with say nothing about the film: they end none)
local WALK = { W = true, A = true, S = true, D = true, Up = true, Down = true, Left = true, Right = true, Space = true, LeftShift = true, RightShift = true, LeftControl = true }
local function isSkip(input: any, gp: boolean): boolean
	local t = input.UserInputType
	local kc = input.KeyCode
	if typeof(kc) == "EnumItem" and WALK[kc.Name] then
		return false
	end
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
-- A FILM THAT COMES WHILE YOU ARE WALKING OR FIGHTING (an island's act, the Monarch's duel, the great films) isn't
-- ended by the next step or blow, which is what happened to all of them: only by Enter, a pad's B or Start, or SKIP
local function meant(input: any): boolean
	local kc = input.KeyCode
	return kc == Enum.KeyCode.Return or kc == Enum.KeyCode.KeypadEnter or kc == Enum.KeyCode.ButtonB or kc == Enum.KeyCode.ButtonStart
end

-- (and a boss's turn or its last blow comes while you strike: the blow you were just dealing ends neither)
local function firm(plan: any): boolean
	return plan.screenOnly or plan.calm or plan.kind == "bossPhase" or plan.kind == "lastBlow"
end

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
			if cur and cur.t >= (cur.plan.grace or GRACE) and isSkip(input, gp == true) then
				-- (a card-only one leaves you playing: only Enter, or a pad's B or Start, puts it away)
				if firm(cur.plan) and not meant(input) then
					return
				end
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
		Cinematics.sayHow(ui)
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
-- the skip hint, and where: on a phone up in the top bar, for the bottom corner is Roblox's own JUMP button
function Cinematics.sayHow(u: any, kind: string?, calm: boolean?)
	kind = kind or inputKind()
	local up = kind == "touch"
	u.hint.Text = ({ keys = if calm then "Enter" else "any key", pad = "B or Start", touch = if calm then "" else "tap" })[kind] or "Enter"
	u.skip.AnchorPoint, u.hint.AnchorPoint = Vector2.new(1, if up then 0 else 1), Vector2.new(1, if up then 0 else 1)
	u.skip.Position = if up then UDim2.new(1, -18, 0, 3) else UDim2.new(1, -18, 1, -6)
	u.hint.Position = if up then UDim2.new(1, -92, 0, 14) else UDim2.new(1, -92, 1, -17)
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
	if ui and ui.card and ui.cardLift then
		ui.cardLift() -- (the keys are back: a card still up goes over them)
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
	local S: any = { short = isShort(), again = Cinematics.metBefore(d) }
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
	local Snd = mod("SceneSfx")
	if Snd then
		pcall(Snd.close, c.t < c.plan.length - 0.05)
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
local handBackNow: () -> () = function() end
local watch: () -> () = function() end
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
	if not ok or (#plan.shots == 0 and not plan.screenOnly) then
		if not ok then
			warn("[Cinematics] " .. tostring(kind) .. ": " .. tostring(err))
			report(kind, false, "it didn't start: " .. tostring(err))
		end
		if folder then
			folder:Destroy()
		end
		-- (nothing to film: the card alone, if it has one)
		if plan.bannerOnly or plan.cardSpec then
			pcall(card, plan.bannerOnly or plan.cardSpec)
		end
		return false
	end
	if (S.short or S.again) and not plan.screenOnly and not plan.staging then
		plan:fit(math.max(2, plan.length * 0.62))
	end
	if item.budget then
		plan:fit(item.budget)
	end
	-- (never longer than its kind may be)
	plan:fit(if plan.staging and kind == "worldBoss" then 7.2 else plan.most or Cinematics.MAX[kind] or Cinematics.MAX.other)
	table.sort(plan.cues, function(a, b)
		return a.t < b.t
	end)
	if plan.screenOnly then
		-- (words on the screen only: the camera, the controls and the HUD stay the player's)
		if owned then
			handBackNow()
		end
		if ensureUi() then
			ui.gui.Enabled = true
		end
		listen()
		bind()
	else
		own()
		if back then
			back = nil
		end
	end
	if firm(plan) and ui then
		Cinematics.sayHow(ui, nil, true)
	end
	met[metKey(d)] = true
	cur = { plan = plan, data = d, kind = kind, hp = if S.hum then S.hum.Health else nil, t = 0, nextCue = 1, folder = folder, char = S.char, camStart = S.cam, started = clock() }
	if not plan.screenOnly then
		local Snd = mod("SceneSfx")
		if Snd then
			pcall(Snd.open, plan, d)
		end
	end
	watch()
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
		if left < 1 then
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
	-- (while you walk the camera is never left scripted, alive or down)
	if ct == Enum.CameraType.Scriptable and (cfg.walking == nil or cfg.walking()) then
		ct = Enum.CameraType.Custom
	end
	pcall(function()
		c.CameraType = ct
		if hum then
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
		-- (never set down inside the hill behind you)
		c.CFrame = aim(clearEye(focus, focus - dir * dist + UP * dist * 0.32, ignoreList()), focus)
	elseif o and o.cframe then
		c.CFrame = o.cframe
	end
	local fov = (o and o.fov) or 70
	c.FieldOfView = fov
	-- (a film that ended far off, or behind a hill: the way home led straight through the mountain. Then it is a cut)
	local way = c.CFrame.Position - fromCF.Position
	local through = way.Magnitude > 160 or way.Magnitude > 2 and (cast(fromCF.Position, way, ignoreList()) or cast(c.CFrame.Position, -way, ignoreList())) ~= nil
	if ct == Enum.CameraType.Custom and not (was and was.plan.noBlend) and not through then
		back = { from = fromCF, fromFov = fromFov, fov = fov, t = 0, d = if fast then 0.32 else 0.7 }
	else
		back = nil
	end
end

handBackNow = function()
	handBack(nil, true)
	back = nil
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
	local left = ui and ui.flashState
	while item do
		if start(item) then
			-- (the last one faded to black and nothing took it away: the whole of the next one played behind it)
			if left and left.alpha > 0.01 and ui.flashState == left then
				local from = left.alpha
				anim(0.3, function(k)
					if ui.flashState == left then
						left.alpha = from * (1 - k)
						ui.flash.BackgroundTransparency = 1 - left.alpha
					end
				end)
			end
			return
		end
		item = takeNext()
	end
	if owned then
		handBack(was, skipped)
	else
		unlisten()
		if ui then
			-- (a card-only one that faded the screen fades it back in; skipped, at once)
			local f = ui.flash
			local from = 1 - f.BackgroundTransparency
			if from > 0.01 then
				anim(if skipped then 0.2 else 0.45, function(k)
					f.BackgroundTransparency = 1 - from * (1 - k)
					if ui.flashState then
						ui.flashState.alpha = from * (1 - k)
					end
				end, maybeHide)
			end
			maybeHide()
		end
	end
	if not back and #anims == 0 then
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
		if (plan.followsMe or cur.kind=="bossIntro" or cur.kind=="midBoss" or cur.kind=="worldBoss" or cur.kind=="bossPhase" or cur.kind=="lastBlow") and cur.char then
			local ch, _, hum = me()
			if ch ~= cur.char or (hum and hum.Health <= 0) then
				finish(true)
				return
			end
		end
		-- (being hurt ends it: the camera is never held while something can reach you)
		if not plan.screenOnly and cur.hp and cur.kind ~= "gateFailed" then
			local _, _, hum = me()
			local hp = if hum then hum.Health else cur.hp
			if hp < cur.hp - (if plan.calm and hum then hum.MaxHealth * 0.25 else 0.5) then
				finish(true)
				return
			end
			cur.hp = hp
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
		if plan.screenOnly then
			if cur.t >= plan.length then
				finish(false)
			end
			return
		end
		local sh, k, eye, at, fov, roll = sample(plan, cur.t)
		if eye ~= eye or at ~= at or fov ~= fov then
			-- (a lens that is nowhere shows nothing: the frame fails, and the camera is given back)
			error("the shot has no place")
		end
        if plan.stage then plan.stage(table.find(plan.shots,sh),k) end
		-- (a boss's own scene: its body, its set, in the scene's own seconds)
		if plan.tick and plan.tick(cur.t / (plan.scaled or 1), dt) == false then
			finish(true)
			return
		end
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
			local Snd = mod("SceneSfx")
			if Snd then
				pcall(Snd.step, cur.t, dt, c.CFrame, sh)
			end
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
	elseif #anims == 0 and not Cinematics.waiting then
		unbind() -- (a film that waits for its place goes on with these frames)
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
		if (now.Position - w.Position).Magnitude < 0.04 and now.LookVector:Dot(w.LookVector) > 0.9999 then -- (PlayerCamera.pre says why not finer)
			c.CFrame = back.base
		end
		if back.wroteFov and math.abs(c.FieldOfView - back.wroteFov) < 1e-3 then
			c.FieldOfView = back.baseFov
		end
	end
	back.wrote = nil
end

local played: { [string]: number } = {}
local sceneGeneration=0
local function retryBoss(d,seconds)
    local generation=sceneGeneration
    local char=me()
    local where=cfg.where and cfg.where()
    task.delay(seconds,function()
        if generation~=sceneGeneration or char~=me() then return end
        if where=="dungeon" and cfg.where and cfg.where()~="dungeon" then return end
        if cfg.walking and not cfg.walking() then return end
        local pos=v3(d.at)
        if pos then d.body=modelNear(pos,"Boss",45) end
        local ok,why=pcall(Cinematics.play,d)
        if not ok then warn("[Cinematics] delayed boss",why) Cinematics.abort() end
    end)
end
-- (tests: every boss is new again)
function Cinematics.forget()
	table.clear(played)
	table.clear(met)
end
local function same(a: any, b: any): boolean
	if a.encounter and b.encounter then return a.encounter==b.encounter end
    if a.kind ~= b.kind or a.title ~= b.title then
		return false
	end
	local pa, pb = v3(a.at), v3(b.at)
	if pa and pb then
		return (pa - pb).Magnitude < 6
	end
	return pa == nil and pb == nil
end

-- a scene's words alone: a small card in its turn, no jolt, no bars, nothing taken
local function quietly(d: any)
	local plan = newPlan(d.kind)
	local S = sceneFor(d)
	local ok = pcall(DIRECT[d.kind] or DIRECT.generic, d, S, plan)
	local spec = ok and (plan.bannerOnly or plan.cardSpec)
	if not spec or not ensureUi() then
		return
	end
	-- (the one queue decides when it's seen, client/Notices. The city's own are already announced there
	-- by client/LiveEvents: these are for the news page, never a second card)
	local Notices = mod("Notices")
	if Notices and Notices.draw then
		if d.kind ~= "eventStart" then
			local own = not (KINDS[d.kind] or KINDS.generic).city
			pcall(Notices.send, { level = if own then "important" else "news", tone = if own then "good" else "info", key = "cine|" .. metKey(d), title = spec.title, text = spec.sub or spec.kicker or "", color = spec.color })
		end
		return
	end
	local quiet = table.clone(spec)
	if quiet.style ~= "versus" then
		quiet.style, quiet.top, quiet.right, quiet.center = "soft", true, nil, nil
	end
	quiet.hold = 2
	ui.gui.Enabled = true
	bind()
	pcall(card, quiet)
end

-- black, with the name of the act on it, till the place of a film is here (client/FilmPlace). Then the film; and
-- where it never comes, what comes without one: its name
function Cinematics.waitFor(d: any, Place: any)
	local t0 = clock()
	Cinematics.waiting = true
	own()
	fadeTo(BLACK, 0.3)
	local word: any = nil
	if ui then
		word = Instance.new("TextLabel")
		word.Name = "FilmWait"
		word.AnchorPoint, word.Position, word.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(1, -40, 0, 40)
		word.BackgroundTransparency, word.TextTransparency = 1, 1
		word.FontFace, word.TextSize, word.TextColor3 = ui.skip.FontFace, 22, GREY
		word.Text = tostring(d.kicker or d.title or "")
		word.ZIndex = 12
		word.Parent = ui.gui
		anim(0.6, function(k)
			word.TextTransparency = 1 - k
		end)
	end
	task.spawn(function()
		local ok, what = false, nil
		repeat
			task.wait(0.2)
			ok, what = Place.ready(d, clock())
		until ok or clock() - t0 > Place.WAIT or not owned
		if not ok then
			warn(string.format("[Cinematics] %s, %s: %s isn't here after %.0f s", tostring(d.story), tostring(d.film), tostring(what), clock() - t0))
		end
		if word then
			word:Destroy()
		end
		local veil = ui and ui.flashState
		Cinematics.waiting = false
		Cinematics.play(d)
		-- (a film that opens with a fade of its own takes the black over; else it lifts here)
		if veil and ui.flashState == veil and veil.alpha > 0.01 then
			local from = veil.alpha
			anim(0.35, function(k)
				if ui.flashState == veil then
					veil.alpha = from * (1 - k)
					ui.flash.BackgroundTransparency = 1 - veil.alpha
				end
			end)
		end
		if owned and not cur then
			handBackNow()
		end
	end)
end

local Voted: (any) -> (boolean, string)
-- THE ENTRY: a cutscene the server (or this client) calls for
local ISLE_FILMS: { [string]: string } = { jeju = "JejuFilm", kettlehorn = "KettlehornFilm", sky = "SkyFilm" } -- (the first island's: SaltwindFilm)
function Cinematics.play(data: any): (boolean, string)
	if type(data) ~= "table" then
		return false, "bad"
	end
	local d = table.clone(data)
	d.kind = if type(d.kind) == "string" then d.kind else "generic"
	if d.kind == "cineEnd" or d.kind == "cineVote" then
		return Voted(d)
	end
	local K = KINDS[d.kind] or KINDS.generic
	Cinematics.syncPrefs()
	local mode = if filming then "off" else Cinematics.mode() -- (a film has the screen)
	if mode == "off" then
		-- (nobody waits for a scene they have turned off)
		if d.kind == "islandFilm" and d.long and cfg.seen then
			pcall(cfg.seen, d.film)
		end
		if d.encounter and cfg.vote then
			task.delay(1.2, function()
				pcall(cfg.vote, d.encounter)
			end)
		end
		if d.kind == "crowning" and (cfg.walking == nil or cfg.walking()) then
			quietly(d)
		end
		return false, "off"
	end
	if (d.kind=="bossIntro" or d.kind=="midBoss" or d.kind=="worldBoss") and not d._again and not d._waited then sceneGeneration+=1 end
    if d.kind=="worldBoss" and mode=="full" and not d.body and not d._waited and d.at and not (cfg.busy and cfg.busy(d)) then
        d._waited=true
        retryBoss(d,.24)
        return true,"waiting"
    end
    -- (a boss is introduced once: the same one again within the minute is not played again)
	if d.kind == "bossIntro" or d.kind == "midBoss" then
		local key = d.encounter or (d.kind .. "|" .. tostring(d.title) .. "|" .. tostring(d.monster))
        for id,t in played do if clock()-t>60 then played[id]=nil end end
		local now = clock()
		if not d._again then
			if played[key] and now - played[key] < 60 then
				return false, "duplicate"
			end
			played[key] = now
			d._first = now
		end
		-- (its body may still be streaming in: a few short looks for it before the card alone)
		local at = v3(d.at)
		if mode == "full" and at and not d.body and not modelNear(at, "Boss", 45) and (d._tries or 0) < (if d.center then 2 else 5) then
			d._tries = (d._tries or 0) + 1
			d._again = true
			retryBoss(d,.15)
			return true, "waiting"
		end
		if d._first and d.hold then
			d.hold = math.max(0, (tonumber(d.hold) or 3) - (now - d._first))
            if d.hold<1.2 then return false,"expired" end
		end
	end
	-- (living the life, not walking: the camera is the app's backdrop, not ours to take)
	if cfg.walking and not cfg.walking() then
		return false, "not walking"
	end
	-- (an island's film: its place may still be on its way to this device. Behind black, till it is here)
	if d.kind == "islandFilm" and mode == "full" and not d._card and not d._here and not (d.long and d.great and not d._own) then
		local Place = mod("FilmPlace")
		if Place and not Place.ready(d, clock()) then
			d._here = true
			Cinematics.waitFor(d, Place)
			return true, "waiting for its place"
		end
	end
	-- (d.long: the server waits until everybody has seen theirs. d.great: who has never seen how this island came to be
	-- sees the great film of it, client/Films, before its words; where that can't be played it is the short one)
	if d.kind == "islandFilm" and d.long and not d._own then
		d._own = true
		local function seen(after: number)
			task.delay(after, function()
				if cfg.seen then
					pcall(cfg.seen, d.film)
				end
			end)
		end
		local Own = d.great and mode == "full" and not cur and mod(ISLE_FILMS[d.story] or "SaltwindFilm")
		local great = Own and Own.GREAT and Own.GREAT[d.film]
		if great then
			task.spawn(function()
				d._card = Cinematics.film(great)
				if not d._card and d.alone then
					seen(0) -- (nothing else goes with it)
					return
				end
				Cinematics.play(d)
				seen(if d._card then 0.2 else 8.4)
			end)
			return true, "a film of its own"
		end
		seen(if mode == "full" then 8.4 else 2)
	end
	-- the city's spectacles: nothing inside a Gate; in a fight, on Short, or once you have seen one,
	-- its words alone. Your own rank or class in a fight: words too.
	if K.city or K.own then
		local where = if cfg.where then cfg.where() else "city"
		if K.city and where == "dungeon" then
			return false, "elsewhere"
		end
		local busy = cfg.busy and cfg.busy(d)
		if busy or (K.city and (mode == "short" or d.kind == "eventStart" or Cinematics.metBefore(d))) then
			quietly(d)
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

-- (SKIP on a phone, where there is no Enter: one of client/Films ends by it too)
function Cinematics.skipFilm(): boolean
	if filming and filmSkip then
		filmSkip()
	end
	return filming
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
		if not cur.plan.screenOnly then
			blockUntil = clock() + 0.3
		end
		-- (in a party a boss's entrance is everyone's: yours is a vote, and the server ends it for all
		-- of you when most have asked. It ends by itself in a few seconds either way)
		local enc = cur.data.encounter
		if enc and cfg.vote and (cur.kind == "bossIntro" or cur.kind == "midBoss" or cur.kind == "bossPhase" or cur.kind == "lastBlow") then
			if not cur.voted then
				cur.voted = true
				pcall(cfg.vote, enc)
				if ui and not cur.plan.screenOnly then
					ui.hint.Text = "asked"
				end
			end
			if (tonumber(cur.data.party) or 1) > 1 and not cur.plan.screenOnly then
				return false
			end
		end
	end
	finish(true)
	return true
end
-- (the server on a party's vote: how many have asked, or that it's over)
Voted = function(d: any)
	if not cur or not d.encounter or cur.data.encounter ~= d.encounter then
		return false, "elsewhere"
	end
	if cur.plan.screenOnly then
		return true, "words"
	end
	if d.kind == "cineEnd" then
		blockUntil = clock() + 0.3
		finish(true)
		return true, "over"
	end
	if ui then
		ui.hint.Text = string.format("%d of %d", tonumber(d.votes) or 1, tonumber(d.of) or 2)
	end
	return true, "vote"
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
    sceneGeneration+=1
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
-- one that has the camera is playing (a card-only one leaves the camera and the controls alone)
-- THE WATCHDOG. It runs on its own heartbeat, apart from the frames a cutscene is drawn on, so
-- a cutscene that broke, ran long, lost its character or outlived its Gate can never keep the
-- camera: everything is put back, the camera is Roblox's own (Custom, on your Humanoid) and the
-- controls work. Cinematics.watchdog(dt) is one look (tests call it); Cinematics.guard() says
-- what it has had to put right.
local guard: any = { conn = nil :: any, stuck = 0, still = 0, at = 0, cur = nil :: any, saves = 0, last = nil :: string?, backAge = 0 }
local GATE_BEATS = { gateEnter = true, bossIntro = true, midBoss = true, bossPhase = true, lastBlow = true, doorCloses = true }
local function saved(why: string)
	guard.saves += 1
	guard.last = why
	report(cur and cur.kind or "camera", false, "the watchdog gave the camera back: " .. why)
end
function Cinematics.watchdog(dt: number)
	local now = clock()
	local c = Workspace.CurrentCamera
	local ch, _, hum = me()
	local walking = cfg.walking == nil or cfg.walking() == true
	if cur then
		local plan = cur.plan
		local why: string? = nil
		-- (its frames stopped: nothing on the screen moves, so it is not waited out)
		if guard.cur ~= cur or guard.at ~= cur.t then
			guard.cur, guard.at, guard.still = cur, cur.t, 0
		else
			guard.still += dt
		end
		if now - cur.started > plan.length + 0.9 then
			why = "it ran past its end"
		elseif not plan.screenOnly and guard.still > 0.8 then
			why = "its frames stopped"
		elseif not walking then
			why = "walking ended"
		elseif not plan.screenOnly and cur.char and ch ~= cur.char then
			why = "your character changed"
		elseif not plan.screenOnly and hum and hum.Health <= 0 and cur.kind ~= "gateFailed" and cur.kind ~= "gateCleared" then
			why = "you fell"
		elseif GATE_BEATS[cur.kind] and cur.where == "dungeon" and cfg.where and cfg.where() ~= "dungeon" then
			why = "the Gate ended"
		end
		if why then
			saved(why)
			Cinematics.abort()
		end
		return
	end
	if back then
		-- (the ease back to you is a moment long, never more)
		guard.backAge += dt
		if guard.backAge > 2 then
			back = nil
			guard.backAge = 0
		end
		return
	end
	guard.backAge = 0
	if filming or Cinematics.waiting then
		return -- (client/Films has the camera, or a film waits for its place: they give everything back themselves)
	end
	if owned then
		saved("nothing was playing but the camera was still taken")
		Cinematics.abort()
	end
	if frozen then
		unfreeze()
	end
	local busy = false
	if cfg.cameraBusy then
		local ok, b = pcall(cfg.cameraBusy)
		busy = ok and b == true
	end
	if c and walking and not busy and hum and c.CameraType == Enum.CameraType.Scriptable then
		guard.stuck += dt
		if guard.stuck >= 0.4 then
			guard.stuck = 0
			saved("the camera was left scripted")
			pcall(function()
				c.CameraType = Enum.CameraType.Custom
				c.CameraSubject = hum
			end)
		end
	else
		guard.stuck = 0
	end
end
function Cinematics.guard(): any
	return { saves = guard.saves, last = guard.last, running = guard.conn ~= nil }
end
watch = function()
	if cur and cfg.where then
		local ok, w = pcall(cfg.where)
		cur.where = if ok then w else nil
	end
	if guard.conn then
		return
	end
	pcall(function()
		guard.conn = RunService.Heartbeat:Connect(function(dt)
			local ok, err = pcall(Cinematics.watchdog, dt)
			if not ok then
				warn("[Cinematics] watchdog: " .. tostring(err))
				pcall(Cinematics.abort)
			end
		end)
	end)
end
Cinematics.watch = function()
	watch()
end

-- ── the films (client/Films): a quarter of a minute or two round your own body, with the game's sounds ──
-- EVERYTHING ELSE ON THE SCREEN STEPS ASIDE FOR IT, what comes up meanwhile too: cfg.hud only knows the fight's own two.
-- The mod button, the notices, a friend's name, the chat lay over the films. -> puts it all back
local OWN = { HunterCinematics = true, BeneathCurtain = true, FilmWords = true, ActorsWings = true }
local CORE = { "Chat", "PlayerList" }
local function clearScreen(): () -> ()
	local home = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local off: { [any]: boolean } = {}
	local function look()
		for _, x in if home then home:GetChildren() else {} do
			if x:IsA("LayerCollector") and not OWN[x.Name] and (x :: any).Enabled then
				off[x] = true
				;(x :: any).Enabled = false
			end
		end
	end
	look()
	local conn = RunService.Heartbeat:Connect(look)
	local StarterGui, core = game:GetService("StarterGui"), {}
	for _, name in CORE do
		pcall(function()
			local which = (Enum.CoreGuiType :: any)[name]
			if StarterGui:GetCoreGuiEnabled(which) then
				StarterGui:SetCoreGuiEnabled(which, false)
				core[which] = true
			end
		end)
	end
	local prompts = pcall(function()
		local P = game:GetService("ProximityPromptService")
		assert(P.Enabled)
		P.Enabled = false
	end)
	return function()
		conn:Disconnect()
		for x in off do
			if x.Parent then
				x.Enabled = true
			end
		end
		for which in core do
			pcall(StarterGui.SetCoreGuiEnabled, StarterGui, which, true)
		end
		if prompts then
			pcall(function()
				game:GetService("ProximityPromptService").Enabled = true
			end)
		end
	end
end
-- ONE OF THEM. Yields till it is over; Enter, a pad's B or Start, or SKIP ends it after a moment.
-- o: from and long (seconds), began (its first picture is there), over (fn(skipped), just before the game is seen again),
-- first (whatever else is on is ended for it), stand (a CFrame: where the Hunter is afterwards).
-- -> did it play (also if it was skipped)?, and why not, or that it was skipped
function Cinematics.film(name: string, o: any?): (boolean, string?)
	if filming then
		return false, "another film is on"
	elseif Cinematics.mode() == "off" then
		return false, "off"
	elseif cfg.walking and not cfg.walking() then
		return false, "not walking"
	end
	if cur or owned then
		if not (o and o.first) then
			return false, "a cutscene is on"
		end
		Cinematics.abort()
	end
	filming = true
	local good, skipped = false, false
	local conn: any = nil
	local last: any = nil
	local fine, why = pcall(function()
		local folder = script.Parent:WaitForChild("Films")
		local Films, Sound = require(folder) :: any, require(folder:WaitForChild("Sound")) :: any
		freeze()
		local t0: number? = nil
		local function skip()
			if t0 and clock() - t0 > 2 and not skipped then
				blockUntil = clock() + 0.3
				skipped = true
				Films.stop()
			end
		end
		filmSkip = skip
		conn = UserInputService.InputBegan:Connect(function(input, gp)
			if isSkip(input, gp == true) and meant(input) then
				skip()
			end
		end)
		good = Films.play(name, {
			from = o and o.from,
			onDone = function()
				Sound.close(name, skipped)
			end,
			hud = function()
				local back = if cfg.hud then cfg.hud() else nil
				local screens = clearScreen()
				t0 = clock()
				Sound.open(name, if o and o.long then o.long else 20)
				if o and o.began then
					pcall(o.began)
				end
				if ensureUi() then
					ui.gui.Enabled = true
					Cinematics.sayHow(ui, nil, true)
					ui.skip.TextTransparency, ui.hint.TextTransparency = 0.35, 0.35
					task.delay(5, function()
						if filming then
							ui.skip.TextTransparency, ui.hint.TextTransparency = 1, 1
						end
					end)
				end
				return function()
					-- (before anything of the game is seen again)
					if o and o.over then
						pcall(o.over, skipped)
					end
					screens()
					if back then
						back()
					end
				end
			end,
			onBeat = function(beat)
				Sound.beat(name, beat)
			end,
			onTime = function(t)
				Sound.time(name, t)
			end,
			onEnd = function(ending)
				last = ending
			end,
		})
	end)
	filmSkip = nil
	if conn then
		conn:Disconnect()
	end
	-- THE GAME GOES ON WHERE THE FILM ENDS: the Hunter stands where it left them, and the camera eases from its last look to
	-- the player's own. (A film without such an end: the curtain is down, client/Beneath)
	local handed, no = pcall(function()
		local c = Workspace.CurrentCamera
		local ch, root, hum = me()
		if not (c and ch and root and hum) or hum.Health <= 0 then
			return
		end
		local stand = o and o.stand
		local dist = math.clamp((c.CFrame.Position - root.CFrame.Position).Magnitude, 6, 40)
		if stand and (root.CFrame.Position - stand.Position).Magnitude > 2 and (root.CFrame.Position - stand.Position).Magnitude < 400 then
			ch:PivotTo(stand)
			root.AssemblyLinearVelocity = Vector3.zero
		end
		if last and last.cam then
			local from = root.CFrame * last.cam
			local focus = root.CFrame.Position + UP * 1.5
			c.CameraType, c.CameraSubject = Enum.CameraType.Custom, hum
			c.CFrame = aim(focus - from.LookVector * dist, focus)
			back = { from = from, fromFov = last.fov or c.FieldOfView, fov = c.FieldOfView, t = 0, d = 0.9 }
			bind()
		end
	end)
	if not handed then
		warn("[Cinematics] after the film " .. name .. ": " .. tostring(no))
	end
	filming = false
	unfreeze()
	if ui and not owned then
		ui.skip.TextTransparency, ui.hint.TextTransparency = 1, 1
		maybeHide()
	end
	if not fine then
		warn("[Cinematics] the film " .. name .. ": " .. tostring(why))
	end
	return good, if skipped then "skipped" elseif not good then tostring(why or "it couldn't be played") else nil
end
-- one that has the camera is playing (a card-only one leaves the camera and the controls alone)
function Cinematics.active(): boolean
	return filming or Cinematics.waiting == true or (cur ~= nil and not cur.plan.screenOnly)
end
-- anything at all is on (a card-only one too)
function Cinematics.showing(): boolean
	return filming or Cinematics.waiting == true or cur ~= nil
end
-- the fight's controls are held while one plays (and for a moment after a key skipped it)
function Cinematics.blocking(): boolean
	return filming or Cinematics.waiting == true or (cur ~= nil and not cur.plan.screenOnly) or clock() < blockUntil
end
function Cinematics.current(): any
	return cur and { kind = cur.kind, t = cur.t, length = cur.plan.length, eye = cur.eye, at = cur.at, fov = cur.fov, data = cur.data, screenOnly = cur.plan.screenOnly == true }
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
		-- (the first rank of a life: the orb has just shown it. Nothing plays again in the city)
		pendingRank = if (rankSeen :: number) > 0 then { rank = r, from = rankSeen } else nil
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
	if Cinematics.below then
		pendingRank = nil
	end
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
	if cfg.busy and cfg.busy({ kind = "rankUp" }) then
		return false
	end
	local p = pendingRank
	pendingRank = nil
	local ok = Cinematics.play({ kind = "rankUp", rank = p.rank, from = p.from })
	return ok
end
-- a rank that went up is not shown down there: something far bigger is going on (Beneath)
function Cinematics.setBelow(on: boolean)
	Cinematics.below = on
	pendingRank = if on then nil else pendingRank
	if on and cur and cur.kind == "rankUp" then
		Cinematics.abort()
	end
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
		-- (a glow is light, a solid is a chip or a splinter, but for a thing built as it is)
		local as, whole = props.As, props.Whole
		props.As, props.Whole = nil, nil
		local made = new("Part", props, parent)
		if not whole then
			(require(script.Parent:WaitForChild("FxShipped")) :: any).dress(made, as)
		end
		return made
	end)
	return if ok then p else nil
end
local function sound(name: string, at: any, opts: any?)
	local W, Snd = mod("WorldSfx"), mod("SceneSfx")
	if Snd then
		pcall(Snd.heard, name, at, opts and opts.volume)
	end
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
		call("SceneSfx", "heard")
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
	-- (the floor's own stone broken up, light in the seams, and thin cracks running on from it)
	if mod("MoveBeats") and (mod("MoveBeats") :: any).ready() then
		call("BlowFx", "ground", at, { radius = math.min(reach * 0.45, 26), color = color, life = 3.2, rocks = math.min(n, 14) })
		n = math.ceil(n * 0.5)
	end
	local rng = Random.new(math.floor(at.X * 7 + at.Z * 13) % 100000)
	for i = 1, n do
		local a = rng:NextNumber() * math.pi * 2
		local len = rng:NextNumber(reach * 0.4, reach)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local mid = at + dir * len / 2 + UP * 0.08
		local p = part({ As = "Z", Name = "Crack", Size = Vector3.new(rng:NextNumber(0.15, 0.55), 0.08, 0.1), CFrame = aim(mid, mid + dir), Color = color, Material = Enum.Material.Neon, Transparency = 0.1 }, folder)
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
	local col = part({ As = "rod", Name = "Pillar", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 6, 6), CFrame = CFrame.new(feet + UP * 0.1) * CFrame.Angles(0, 0, math.pi / 2), Color = color, Material = Enum.Material.Neon, Transparency = 0.74 }, folder)
	local core = part({ As = "rod", Name = "PillarCore", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 1.2, 1.2), CFrame = CFrame.new(feet + UP * 0.1) * CFrame.Angles(0, 0, math.pi / 2), Color = color:Lerp(WHITE, 0.6), Material = Enum.Material.Neon, Transparency = 0.5 }, folder)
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

-- (the board writes "Association Raid: E-rank Gate at the 2nd Ave and 4th St crossing": two lines of forms, with the
-- rank once more. Said on a card: where it is)
local function whereOf(title: any): string?
	local at = string.match(tostring(title or ""), "^%a+ Raid: %a+%-rank Gate at (.+)$")
	return at and string.upper(string.sub(at, 1, 1)) .. string.sub(at, 2)
end
Cinematics.whereOf = whereOf

-- YOU ARE IN THE GATE. The server has already put you at the way in. Words on the screen only:
--   full   the screen is black as you arrive, a slit of light with the Gate's name under it, and the
--          dark parts on the entrance (2.3 s; 1.5 once you have been through one)
--   short  the name card alone, over the room (1.6 s)
-- The camera and the controls are never taken, so nothing here can leave them stuck.
DIRECT.gateEnter = function(d, S, P)
	local rank = rankOf(d.rank)
	local red = d.red == true
	local quick = Cinematics.mode() ~= "full" or S.short
	local shut = if S.again then 0.65 else 1.35
	-- (the place's own name is what a player remembers: it stands large, the street under it)
	local named = if d.sub and d.sub ~= "" then whereOf(d.title) else nil
	local spec = { style = if quick then "soft" else "door", gate = true, rank = rank, red = red, kicker = gateLabel(d, rank), title = if named then d.sub else d.title or "Gate", sub = d.line or named or d.sub, hold = if quick then 1 else shut - 0.1 }
	P.cardSpec = spec
	P.followsMe = false
	P:screen(if quick then 1.6 elseif S.again then 1.5 else 2.3)
	P:at(0, function()
		if not quick then
			doors(rankColor(rank, red), shut, 0.6)
		end
		card(table.clone(spec))
	end)
	-- (the sound is the Gate letting you through: on the parting, not on the black. Before it the doors
	-- take hold: stone, low, and what is behind them breathing)
	if not quick then
		P:at(0.1, function()
			sound("earth.scrape", nil, { volume = 0.5, pitch = 0.6 + rank * 0.02 })
			sound(if red then "void.whisper" else "wind.suck", nil, { volume = 0.45, pitch = 0.6 })
		end)
	end
	P:at(if quick then 0 else math.max(0, shut - 0.1), function()
		sound("gate.enter", nil, { rank = rank, cast = true })
	end)
end

-- THE FOLDED EXAM CENTRE, the first time (client/MeasureScenes): twelve seconds. Without a body of yours to
-- copy, or on Short, it is a Gate like any other
Cinematics.MAX.measureCentre = 12.2
DIRECT.measureCentre = function(d, S, P)
	local rank = rankOf(d.rank)
	local spec = { style = "soft", gate = true, rank = rank, kicker = gateLabel(d, rank), title = d.title or "Gate", sub = d.sub, hold = 2.2 }
	if Cinematics.mode() ~= "full" or not Cinematics.acted("centre", d, S, P, spec, "MeasureScenes") then
		DIRECT.gateEnter(d, S, P)
	end
end

-- THE CLERK between the shelves, the first time into the Ledger Halls (client/DebtScenes): ten seconds
Cinematics.MAX.measureClerk = 10.2
DIRECT.measureClerk = function(d, S, P)
	local rank = rankOf(d.rank)
	local spec = { style = "soft", gate = true, rank = rank, kicker = gateLabel(d, rank), title = d.title or "Gate", sub = d.sub, hold = 2.2 }
	if Cinematics.mode() ~= "full" or not Cinematics.acted("clerk", d, S, P, spec, "DebtScenes") then
		DIRECT.gateEnter(d, S, P)
	end
end

-- THE ROOF, and the world of whoever stands on it (client/KingScenes): thirteen seconds, once
Cinematics.MAX.measureRoof = 13.6
DIRECT.measureRoof = function(d, S, P)
	local rank = rankOf(d.rank)
	local spec = { style = "soft", gate = true, rank = rank, kicker = gateLabel(d, rank), title = d.title or "Gate", sub = d.sub, hold = 2.2 }
	if Cinematics.mode() ~= "full" or not Cinematics.acted("roof", d, S, P, spec, "KingScenes") then
		DIRECT.gateEnter(d, S, P)
	end
end

-- THE LAST STEP of the stair, and the door that's open by a finger (client/LastStep): nine and a half seconds, once
Cinematics.MAX.measureStep = 9.8
DIRECT.measureStep = function(d, S, P)
	local rank = rankOf(d.rank)
	local spec = { style = "soft", gate = true, rank = rank, kicker = gateLabel(d, rank), title = d.title or "Gate", sub = d.sub, hold = 2.2 }
	if Cinematics.mode() ~= "full" or not Cinematics.acted("step", d, S, P, spec, "LastStep") then
		DIRECT.gateEnter(d, S, P)
	end
end

-- its end, good or bad, and the door that shuts behind you: you act in them (client/GateScenes, a double
-- of you). False with no body of yours to copy, or on Short: then as written below, from where you stand
local function acted(name: string, d: any, S: any, P: any, spec: any, from: string?): boolean
	local Scenes = mod(from or "GateScenes")
	if not Scenes or S.short or not S.char or not S.root then
		return false
	end
	local api = { MOVES = MOVES, flash = flash, fadeTo = fadeTo, call = call, sound = sound, groundY = groundY, probe = probe, gateNear = cfg.gateNear, card = function(c)
		card(if type(c) == "function" then c() else table.clone(c))
	end }
	local t = table.clone(d)
	t.rank, t.kicker = spec.rank, spec.kicker
	P.words = d.words or spec
	local ok, done = pcall(Scenes[name], P, S, t, api)
	if ok and done and #P.shots > 0 then
		P.cardSpec = spec
		return true
	end
	if not ok then
		warn("[Cinematics] " .. name .. ": " .. tostring(done))
	end
	-- (nothing half made stays)
	for _, f in P.cleanup or {} do
		pcall(f)
	end
	if S.folder then
		S.folder:ClearAllChildren()
	end
	P.shots, P.cues, P.length, P.tick, P.cleanup, P.grade, P.vignette, P.scaled, P.followsMe = {}, {}, 0, nil, nil, nil, nil, nil, true
	P.handBack, P.ignore = nil, nil
	return false
end

Cinematics.acted = acted

-- WHAT COMES OUT OF THE WALL when a Gate has no way out any more (client/Beneath/GateScene moves it: here it is only looked at)
Cinematics.MAX.beneathGate = 7.4
DIRECT.beneathGate = function(d, S, P)
	if Cinematics.mode() ~= "full" then
		return
	end
	P.followsMe, P.ignore = false, S.ignore
	require(script.Parent:WaitForChild("Beneath"):WaitForChild("GateScene")).film(P, MOVES, {
		at = d.at, high = d.high, me = S.me, clearEye = clearEye, ignore = S.ignore,
	})
	-- (it comes while the last blows are still being struck: no blow ends it. And no camera flying home through your head)
	P.calm, P.noBlend = true, true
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
	local spec = { style = "slam", rank = rank, color = COLD, kicker = "DOUBLE DUNGEON", title = d.title or "THE DOOR CLOSES", sub = "There is no way back. Follow the rules.", hold = 1.4 }
	P.cardSpec = spec
	if acted("closes", d, S, P, spec) then
		return
	end
	P.ignore, P.followsMe = S.ignore, false
	-- 1. a whip round to the way back
	P:shot(0.25, MOVES.whip(S.cam.Position, S.camAhead, doorMid, eyeNear), { ease = "inOutExpo", blur = 16, fov = { S.camFov, 58 }, collide = false })
	-- 2. a push in as the stone comes down
	P:shot(1.15, MOVES.dolly(eyeNear, eyeClose, doorMid + UP * 1, doorMid), { ease = "out", fov = { 58, 50 }, roll = { 0, 2 } })
	-- 3. it's shut: a held beat on it
	P:shot(0.5, MOVES.hold(eyeClose, doorMid, UP * 0.2), { ease = "smooth", fov = { 50, 48 }, roll = { 2, 1 } })
	-- 4. slowly round to the room
	P:shot(1.1, MOVES.dolly(eyeClose, eyeClose + inward * 6 + UP * 3, doorMid, roomMid), { ease = "inOut", fov = { 48, 62 }, roll = { 1, 0 } })
	local slab: BasePart? = nil
	P:at(0.1, function()
		slab = part({ Whole = true, Name = "DoorClosesSlab", Size = Vector3.new(22, 17, 2.4), CFrame = CFrame.new(base + UP * (8.5 + 17) + inward * 1.6), Color = Color3.fromRGB(18, 18, 24), Material = Enum.Material.Basalt }, S.folder or cfg.root)
		sound("gate.red", doorMid, { rank = rank })
		call("CombatFx", "shake", 0.3)
		anim(1.15, function(k)
			if slab then
				slab.CFrame = CFrame.new(base + UP * (8.5 + 17 * (1 - ease("in", k))) + inward * 1.6)
			end
		end)
	end)
	P.hit, P.rise = 1.25, { sound = "earth.scrape", volume = 0.9, pitch = 0.7 }
	P:at(1.25, function()
		call("CombatFx", "impactFrame", "black")
		call("CombatFx", "shake", 1)
		call("CombatFx", "sealed", doorMid, true)
		sound("boss.crash", doorMid, { volume = 0.9, pitch = 0.75 })
		flash(BLACK, 0.55, 0.35)
		card(spec)
	end)
	P.grade = function(t: number)
		local k = math.clamp((t - 1.2) / 0.4, 0, 1)
		return { sat = -0.1 - 0.2 * k, con = 0.08 + 0.1 * k, tint = WHITE:Lerp(Color3.fromRGB(200, 215, 255), k) }
	end
	P.vignette = function(t: number)
		return 0.25 + 0.2 * math.clamp((t - 1.2) / 0.5, 0, 1)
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

-- A BOSS (or a mid-boss) WAKES. Three shots, a cut between each, and only ever of a boss that is
-- really there:
--   1  how big it is: from behind its shoulder with you small in front of it, or up it from the
--      floor, or its face alone (by its size and its own score, so two bosses don't start alike)
--   2  it roars and its name lands
--   3  over your own shoulder, drawing back to where your camera will be: when it is yours again
--      nothing jumps, and you are facing it
-- Three seconds, a mid-boss 2.2. The camera never leaves you, and its name comes alone, if you
-- have met it this session, on Short, if it isn't on this client yet, is too far to see, or you
-- are down. The fight's HUD is back the moment it ends.
-- a boss's own scene, built on client/BossSet: film(C) writes it. False if it couldn't be.
local function filmed(d: any, S: any, P: any, model: Model, info: any, max: number, name: string, film: (any) -> any): boolean
	local Set = mod("BossSet")
	if not Set then
		return false
	end
	local api = {
		MOVES = MOVES, ease = ease, probe = probe, clearEye = clearEye, groundY = groundY, bounds = bounds, card = function(c)
			card(table.clone(c))
		end, sound = sound, call = call, flash = flash, anim = anim, cracks = cracks,
	}
	local ok, C = pcall(Set.new, d, S, P, api, model, info)
	if not (ok and C) then
		warn("[Cinematics] " .. name .. ": no set for it: " .. tostring(C))
		return false
	end
	local done, why = pcall(film, C)
	if done and #P.shots > 0 then
		P.staging = name
		P:fit(max)
		return true
	end
	warn("[Cinematics] " .. name .. ": " .. tostring(why))
	C:over()
	P.shots, P.cues, P.length, P.tick, P.grade, P.vignette, P.handBack = {}, {}, 0, nil, nil, nil, nil
	return false
end
local function bossInfo(d: any, rank: number, tint: Color3, card_: any, live: boolean?): any
	local Scenes = shared_("BossScenes")
	local def = Scenes and d.boss and Scenes.bosses and Scenes.bosses[d.boss] or nil
	local size = v3(d.extent)
	return {
		id = d.boss, tall = (def and def.tall) or (tonumber(d.scale) and size and size.Y) or nil, hover = def and def.hover, theme = d.theme or (def and def.theme), rank = rank,
		kind = d.monster, minion = def and def.minion, hue = tint, hand = if d.score then d.score.sign else 1, card = card_, trial = d.trial, class = d.class, live = live,
	}
end
-- (a menu is open: what happens says itself, and the menu stays yours)
local function menuOpen(): boolean
	if cfg.menu then
		local ok, open = pcall(cfg.menu)
		return ok and open == true
	end
	return false
end
-- IT CHANGES (client/BossPhases), 2.6 seconds; and THE LAST BLOW (client/LastBlow), 3.1: whose it was,
-- and how it went. Words alone with a menu open, on Short, when it is far, or when you've seen it.
local function bossBeat(d: any, S: any, P: any, spec: any, film: (any) -> any)
	local rank = rankOf(d.rank)
	local tint = if d.score then Color3.fromHSV(d.score.hue, 0.66, 1) else rankColor(rank, d.red)
	spec.rank = rank
	P.cardSpec = spec
	P.followsMe = false
	local at = v3(d.at)
	local model = if d.body and d.body.Parent then d.body elseif at then modelNear(at, "Boss", 60) else nil
	local B = bounds(model)
	-- (THE SYSTEM's is longer, and comes in the middle of your blows: no blow ends it)
	local own = if d.kind == "bossPhase" then (shared_("BossEntrances") or { phaseSecs = {} }).phaseSecs[d.boss or ""] else nil
	P.calm, P.most = own ~= nil, own
	if own then
		-- (and its words are in its own pale hand: no badge of a Gate, nothing red)
		spec.style, spec.plain, spec.red, spec.color, spec.hold = "soft", true, false, Color3.fromRGB(206, 214, 255), 1.4
	end
	local max = math.min(own or Cinematics.MAX[d.kind], tonumber(d.hold) or 9)
	if model and B and max >= 1.8 and not menuOpen() and Cinematics.mode() == "full" and not S.short and d.seen ~= true and S.root and S.alive and (B.center - S.me).Magnitude < 400 then
		P.ignore = ignoreList({ S.folder, model })
		P.subject = model
		if filmed(d, S, P, model, bossInfo(d, rank, tint, spec, true), max, d.kind, film) then
			return
		end
	end
	P:screen(1.5)
	P:at(0, function()
		if d.kind == "bossPhase" and B then
			roar(model, Vector3.new(B.center.X, B.bottom + 0.3, B.center.Z), tint, math.max(1.5, B.size.X * 0.5))
		end
		-- (the fight goes on, with your keys down there: a new phase is said by the line under the boss's bar
		-- (client/HunterLive bossPhase), and any other card stands above them)
		if d.kind ~= "bossPhase" then
			local c = table.clone(spec)
			c.over = true
			card(c)
		end
	end)
	if d.encounter and cfg.vote and (tonumber(d.hold) or 0) > 2 and not menuOpen() then
		P:at(0.8, function()
			pcall(cfg.vote, d.encounter)
		end)
	end
end
DIRECT.bossPhase = function(d, S, P)
	local line = if type(d.line) == "string" and d.line ~= "" then d.line else nil
	local spec = { style = "slam", red = true, kicker = string.format("PHASE %d%s", tonumber(d.phase) or 2, if tonumber(d.of) then " OF " .. tostring(d.of) else ""), title = d.title or "Boss", sub = line, hold = 1.1 }
	bossBeat(d, S, P, spec, function(C)
		local Ent = shared_("BossEntrances")
		local way = d.way or (Ent and Ent.phaseWay(d.monster, tonumber(d.phase) or 2, tonumber(d.of) or 2)) or "blaze"
		P.way = (mod("BossPhases") :: any).film(C, way)
	end)
end
DIRECT.lastBlow = function(d, S, P)
	local spec = { style = "slam", kicker = "THE LAST BLOW", title = d.who or "Hunter", sub = if d.title then "brought down " .. tostring(d.title) else nil, color = GOLD, hold = 1.1 }
	bossBeat(d, S, P, spec, function(C)
		local K = (mod("LastBlow") :: any).film(C, d)
		P.way = K.fall
	end)
end
local function bossLook(d: any, S: any, P: any, mid: boolean)
	local rank = rankOf(d.rank)
	local score = d.score
	local tint = if score then Color3.fromHSV(score.hue, 0.66, 1) else rankColor(rank, d.red)
	local spec = { style = "slam", rank = rank, red = d.red, kicker = d.kicker or string.format("%s-RANK %s", LETTERS[rank], if mid then "GUARDIAN" else "BOSS"), title = d.title or "Boss", sub = d.sub, hold = if mid then 1 else 1.35 }
	P.cardSpec = spec
	P.followsMe = false
	local max = if mid then Cinematics.MAX.midBoss else Cinematics.MAX.bossIntro
	local len = math.clamp((tonumber(d.hold) or max) - 0.25, 1.5, max)
	local at = v3(d.at)
	local model = if d.body and d.body.Parent then d.body elseif at then modelNear(at, "Boss", 45) else nil
	local B = bounds(model)
	local center, size = v3(d.center), v3(d.extent)
	if not B and center and size then
		B = { center = center, size = size, bottom = center.Y - size.Y * 0.5, top = center.Y + size.Y * 0.5 }
	end
	-- (a menu is open: its name says it, and the menu stays yours)
	local reading = menuOpen()
	local function nameAlone()
		P:screen(math.min(len, spec.hold + 0.55))
		P:at(0, function()
			if B and not d.asleep then
				roar(model, Vector3.new(B.center.X, B.bottom + 0.3, B.center.Z), tint, math.max(1.5, B.size.X * 0.5, B.size.Z * 0.5))
			end
			local c = table.clone(spec)
			c.over = true -- (above the keys: the fight is on already)
			card(c)
			call("UiSounds", "play", "bossStart")
		end)
		-- (only its name is up: no reason to stand and wait for it)
		if d.encounter and cfg.vote and (tonumber(d.hold) or 0) > 2 and not reading then
			P:at(1.2, function()
				pcall(cfg.vote, d.encounter)
			end)
		end
	end
	-- (met before: the server knows it for this life, and then the fight waits a second and a half)
	if reading or Cinematics.mode() ~= "full" or S.short or d.seen == true or (S.again and d.seen == nil) or not S.root or not S.alive or not at or not B or (B.center - S.me).Magnitude > 650 then
		nameAlone()
		return
	end
	local ignore = ignoreList({ S.folder, model })
	P.ignore = ignore
	P.subject = model
	-- its own way in (client/BossStagings), chosen by the server with the time it holds the fight
	if model and model.Parent and tonumber(d.hold or max) >= 3 then
		local Ways, Ent = mod("BossStagings"), shared_("BossEntrances")
		local way = d.staging or (Ent and d.trial and Ent.trials[tonumber(d.trial) or 1]) or (Ent and Ent.pick(d.boss, d.monster, d.theme, nil, mid))
		local film = Ways and way and Ways[way]
		if film then
			local info = bossInfo(d, rank, tint, spec)
			info.mid = mid
			if filmed(d, S, P, model, info, math.min(max, (tonumber(d.hold) or max) - 0.2), way, film) then
				return
			end
		end
	end
	len = math.min(len, if mid then 2.2 else 3)
	local H = math.max(3, B.top - B.bottom)
	local R = math.max(1.5, math.max(B.size.X, B.size.Z) * 0.5)
	local c = B.center
	local foot = Vector3.new(c.X, B.bottom, c.Z)
	local front = flat(S.me - foot) or flat((v3(d.look) or S.me) - foot) or Vector3.new(0, 0, 1)
	local hand = if score then score.sign elseif #tostring(spec.title) % 2 == 0 then 1 else -1
	local side = front:Cross(UP).Unit * hand
	local face = foot + UP * (H * 0.84)
	local chest = foot + UP * (H * 0.6)
	-- (an eye that a wall pushed into the boss is no use: that shot is another one)
	local function clear(focus: Vector3, want: Vector3): Vector3?
		local eye = clearEye(focus, want, ignore)
		local out = Vector3.new(eye.X - foot.X, 0, eye.Z - foot.Z).Magnitude
		return if out >= R * 0.7 + 1 then eye else nil
	end

	-- 2's place first: with nowhere to stand in front of it, there's no scene
	local roarEye = clear(chest, foot + front * (R + H * 0.95 + 3) - side * (H * 0.36) + UP * math.max(1.6, H * 0.24))
	if not roarEye then
		nameAlone()
		return
	end
	-- 1. how big it is
	local form = if score then score.form else #tostring(spec.title)
	local mine = S.me + UP * 1.2
	local behind = if (B.center - S.me).Magnitude > R + 9 and (H >= 14 or form % 3 == 1) then clear(face, foot - front * (R * 0.75 + H * 0.3 + 2) + side * (R * 0.8 + H * 0.12) + UP * (H * 1.02)) else nil
	local up = clear(foot + UP * (H * 0.3), foot + front * (R + H * 0.5 + 2) + side * (R * 0.6) + UP * 0.9)
	local near = clear(face, face + front * (R + H * 0.62 + 2) + side * (H * 0.34) - UP * (H * 0.06))
	local first = len * 0.34
	if behind and not mid then
		P:shot(first, MOVES.dolly(behind, behind + front * (H * 0.09), mine, mine), { ease = "out", fov = { 50, 46 }, focus = face })
	elseif up and (mid or form % 3 == 2) then
		P:shot(first, MOVES.dolly(up, up + UP * (H * 0.05), foot + UP * (H * 0.12), foot + UP * (H * 0.86)), { ease = "smooth", fov = { 64, 58 }, focus = chest })
	elseif near then
		P:shot(first, MOVES.dolly(near, near:Lerp(face, 0.12), face, face), { ease = "out", fov = { 38, 34 }, focus = face })
	else
		first = 0
	end
	-- 2. the roar and its name
	local second = len * (if first > 0 then 0.36 else 0.62)
	P:shot(second, MOVES.dolly(roarEye, roarEye:Lerp(chest, 0.1), chest, foot + UP * (H * 0.66)), { ease = "out", fov = { 60, 55 }, focus = chest })
	-- 3. over your shoulder, back to where your own camera stands (client/Cinematics handBack)
	local focus = S.me + UP * 1.5
	local ahead = -front
	local dist = math.clamp((S.cam.Position - focus).Magnitude, 6, 40)
	local yours = focus - ahead * dist + UP * (dist * 0.32)
	local shoulder = focus - ahead * math.min(5, dist * 0.6) + side * 1.4 + UP * 1.3
	P:shot(len - first - second, MOVES.dolly(shoulder, yours, chest, focus), { ease = "inOut", fov = { 58, S.camFov }, focus = focus })
	P.handBack = { face = c }

	if score and score.script then
		pcall(function()
			require(script.Parent.BossDance).act(P, score.script)
		end)
	end
	P:at(0, function()
		sound("gate.surge", c, { rank = rank })
		-- (you turn to it: the last shot is over your shoulder)
		pcall(function()
			S.root.CFrame = aim(S.root.CFrame.Position, S.root.CFrame.Position + ahead)
		end)
	end)
	P.hit = first + 0.06
	P:at(first + 0.06, function()
		cracks(S.folder, foot, tint, math.max(R * 1.6, 6), if score then score.rays else 9)
		roar(model, foot + UP * 0.3, tint, math.max(R, H * 0.3))
		card(table.clone(spec))
		call("UiSounds", "play", "bossStart")
		call("CombatFx", "shake", 0.5)
	end)
end
DIRECT.bossIntro = function(d, S, P)
	bossLook(d, S, P, false)
end
DIRECT.midBoss = function(d, S, P)
	bossLook(d, S, P, true)
end

-- THE GATE IS CLEARED: a beat of slow motion, then round you
DIRECT.gateCleared = function(d, S, P)
	if (S.again and not S.short) or d.quiet == true then
		-- (the tenth Gate, or one whose last blow you have only just watched: its words, and you are already walking to the spoils)
		local r = rankOf(d.rank)
		local spec = { style = "slam", gate = true, rank = r, color = GOLD, kicker = gateLabel(d, r), title = "GATE CLEARED", sub = whereOf(d.title) or d.title, over = true, hold = 1.3 }
		P.cardSpec = spec
		P:screen(1.9)
		P:at(0, function()
			sound("gate.close", nil, { rank = r })
			call("CombatFx", "roomClear", S.me)
			call("UiSounds", "play", "unlock")
			card(table.clone(spec))
		end)
		return
	end
	local feet = Vector3.new(S.me.X, groundY(S.me, S.ignore), S.me.Z)
	local head = feet + UP * 4.4
	local chest = feet + UP * 3
	local from = flat(S.cam.Position - S.me) or -S.facing
	local a0 = math.atan2(from.Z, from.X)
	local rank = rankOf(d.rank)
	if acted("cleared", d, S, P, { style = "slam", gate = true, rank = rank, color = GOLD, kicker = gateLabel(d, rank), title = "GATE CLEARED", sub = whereOf(d.title) or d.title }) then
		return
	end
	P.ignore = S.ignore
	P:shot(0.6, MOVES.orbit(feet, a0, a0 + 0.2, 10, 8.5, 3.8, 3.4, chest + UP * 0.6, chest + UP * 0.6), { ease = "out", fov = { S.camFov, 48 }, focus = chest, dof = { at = chest, radius = 3, far = 0.5 } })
	P:shot(1.8, MOVES.orbit(feet, a0 + 0.2, a0 + 1.5, 8.5, 11, 3.4, 5, chest + UP * 0.6, chest + UP * 0.4), { ease = "inOut", fov = { 48, 60 }, focus = chest })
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
	P:at(0.6, function()
		slow(false)
		call("CombatFx", "roomClear", feet + UP * 3)
		call("CombatFx", "emitAt", "motes", CFrame.new(feet + UP * 0.5), 28, GOLD, 1.5)
		call("UiSounds", "play", "unlock")
	end)
	P:at(0.7, function()
		card({ style = "slam", gate = true, rank = rank, color = GOLD, kicker = gateLabel(d, rank), title = "GATE CLEARED", sub = whereOf(d.title) or d.title, over = true, hold = 1.4 })
	end)
	P.grade = function(t: number)
		local k = 1 - math.clamp((t - 0.6) / 0.6, 0, 1)
		return { sat = 0.05 + 0.15 * (1 - k), con = 0.1 + 0.15 * k, bri = 0.04 * k, tint = WHITE:Lerp(Color3.fromRGB(255, 246, 225), 0.5) }
	end
	P.cleanup = { function()
		slow(false)
	end }
	P.handBack = { keep = true }
	P.cardSpec = { style = "slam", gate = true, rank = rank, color = GOLD, kicker = gateLabel(d, rank), title = "GATE CLEARED", sub = whereOf(d.title) or d.title }
end

-- THE RAID FELL: the colour drains, the camera draws away, black
DIRECT.gateFailed = function(d, S, P)
	local focus = if S.alive then S.me else (v3(d.at) or S.me)
	local dir = flat(S.cam.Position - focus) or -S.facing
	local side = dir:Cross(UP).Unit
	local rank = rankOf(d.rank)
	if acted("failed", d, S, P, { style = "soft", gate = true, rank = rank, color = GREY, kicker = gateLabel(d, rank), title = "RAID FAILED", sub = whereOf(d.title) or d.title }) then
		return
	end
	P.ignore = S.ignore
	P.followsMe = false
	local e0 = focus + dir * 7 + side * 1.5 + UP * 2.5
	local e1 = clearEye(focus + UP * 1.5, focus + dir * 20 + side * 4 + UP * 12, S.ignore)
	P:shot(2.6, MOVES.dolly(e0, e1, focus + UP * 1.5, focus + UP * 0.5), { ease = "smooth", fov = { 55, 64 }, roll = { 0, 3 } })
	P:at(0, function()
		call("UiSounds", "play", "defeat")
		call("CombatFx", "shake", 0.25)
		sound("gate.down", nil, { volume = 1, pitch = 0.7 })
	end)
	for i = 0, 2 do -- (a heart, slower each time)
		P:at(0.55 + i * 0.62 + i * i * 0.06, function()
			sound("heart", nil, { volume = 0.7 - i * 0.18, pitch = 0.92 - i * 0.06 })
		end)
	end
	P:at(0.4, function()
		card({ style = "soft", gate = true, rank = rank, color = GREY, kicker = gateLabel(d, rank), title = "RAID FAILED", sub = whereOf(d.title) or d.title, hold = 1.4 })
	end)
	P:at(2, function()
		fadeTo(BLACK, 0.55)
	end)
	P.grade = function(t: number)
		local k = ease("smooth", t / 0.9)
		return { sat = -0.9 * k, con = 0.05 + 0.15 * k, bri = -0.03 * k, tint = WHITE:Lerp(Color3.fromRGB(205, 215, 235), k) }
	end
	P.vignette = function(t: number)
		return 0.45 * ease("smooth", t / 1)
	end
	P.handBack = { keep = true }
	P.cardSpec = { style = "soft", gate = true, rank = rank, color = GREY, kicker = gateLabel(d, rank), title = "RAID FAILED", sub = whereOf(d.title) or d.title }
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
	-- (people in the road, and it tears open over them: client/CityScenes)
	local spec = { style = "slam", gate = true, rank = rank, red = red, kicker = if red then "RED GATE" else "GATE DETECTED", title = d.title or "A Gate has opened", sub = string.format("%s-rank reading", LETTERS[rank]), hold = 1.4 }
	P.cardSpec = spec
	if acted("opens", d, S, P, spec, "CityScenes") then
		return
	end
	P.ignore = ignore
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
DIRECT.crownRise=function(d,S,P)
    local base=v3(d.at) or S.me
    local focus=base+UP*55
    local eye=clearEye(focus,focus+Vector3.new(56,48,-48),S.ignore)
    local over=clearEye(focus,focus+Vector3.new(-24,17,-68),S.ignore)
    local low=clearEye(base+UP*12,base+Vector3.new(-10,6,-38),S.ignore)
    local tint=Color3.fromRGB(255,182,92)
    local spec={style="banner",danger=true,rank=rankOf(d.rank),color=tint,kicker="CHANNEL 30  /  EMERGENCY",title=d.title,sub=d.sub,hold=2.1}
    P.cardSpec=spec
    if acted("crown",d,S,P,spec,"CityScenes") then return end
    P:shot(.52,MOVES.whip(S.cam.Position,S.camAhead,focus,eye),{ease="inOutExpo",blur=11,fov={S.camFov,78},collide=false})
    P:shot(1.65,MOVES.dolly(eye,over,focus,focus+UP*4),{ease="smooth",fov={78,49},roll={-6,0}})
    P:shot(1.05,MOVES.dolly(low,low+UP*8,focus,base+UP*5),{ease="inOut",fov={65,77}})
    P:at(.55,function()
        card(spec)
        sound("bell.ring",focus,{rank=4})
        call("CombatFx","groundRing",focus,tint,68,{dust=false})
    end)
    P:at(2.25,function()
        cracks(S.folder,base,tint,39,13)
        call("CombatFx","shake",1.1)
        call("CombatFx","debris",base,12,tint,20,1)
        sound("gate.break",base,{rank=5})
    end)
end
DIRECT.worldBoss = function(d, S, P)
	local at = v3(d.at) or (S.me + S.facing * 80)
	local rank = rankOf(d.rank or 6)
	local color = if d.score then Color3.fromHSV(d.score.hue, 0.7, 1) else RED
	-- (its own light: frost isn't lit red)
	local TONE = { chill = Color3.fromRGB(120, 190, 255), burn = Color3.fromRGB(255, 116, 48), poison = Color3.fromRGB(116, 226, 120), stun = Color3.fromRGB(255, 212, 104), weaken = Color3.fromRGB(176, 160, 255) }
	color = TONE[d.tone or ""] or color
	local kicker = if d.war then "ROGUE HUNTER" elseif d.siegeBoss then "THE OLD CROWNS" elseif d.island then "ISLAND BOSS" elseif d.kind2 == "bigHunt" then "THE BIG HUNT" else "WORLD BOSS"
	local words = { style = "slam", rank = rank, color = color, kicker = kicker, title = d.title, sub = d.sub, hold = 1.4 }
	local Ent, Ways = shared_("BossEntrances"), mod("BossStagings")
	-- (streets away there is nothing to film: its name, and the news page)
	if Ent and not d.island and (flat(at - S.me) and ((at - S.me) * Vector3.new(1, 0, 1)).Magnitude or 0) > Ent.FAR then
		P.bannerOnly = { style = "soft", top = true, danger = true, rank = rank, color = color, kicker = kicker, title = d.title, sub = d.sub }
		P.cardSpec = P.bannerOnly
		return
	end
	-- (the two island bosses come in their own way: client/BossStagingsOwn; the server holds them for it)
	local way = d.island and Ent and Ent.islands and Ent.islands[d.island]
	if Ent and Ways and d.body and d.body.Parent and S.root and S.alive and not S.short then
		P.cardSpec, P.subject, P.ignore = words, d.body, ignoreList({ S.folder, d.body })
		local info = bossInfo(d, rank, color, words)
		if d.island then
			if way and Ways[way] and (tonumber(d.hold) or 0) >= 5 and filmed(d, S, P, d.body, info, Ent.ISLAND - 0.2, way, Ways[way]) then
				return
			end
		elseif type(d.rise) == "table" and Ways.street then
			-- up through the street, by the server's own clock
			local hold = math.clamp(tonumber(d.hold) or 4.6, 3, 6)
			local _, now = pcall(function()
				return Workspace:GetServerTimeNow()
			end)
			local late = math.clamp((tonumber(now) or 0) - (tonumber(d.rise.t0) or 0), 0, 1.2)
			local tall = math.max(4, tonumber(d.rise.tall) or 30)
			info.id, info.floor, info.tall = d.id, at.Y, tall
			info.rise = { hold = hold, late = late, tall = tall, root = tonumber(d.rise.up) or tall * 0.5, share = Ent.rise, marks = Ent.STREET }
			if filmed(d, S, P, d.body, info, hold + 2.3, "street", Ways.street) then
				return
			end
		elseif Ways.guardian and filmed(d, S, P, d.body, info, Ent.MID + 0.05, "guardian", Ways.guardian) then
			-- (one that walked in: three looks at it and its name)
			return
		end
	end
	local hold = math.clamp(tonumber(d.hold) or 3.6, 3, 3.6)
	local model = if d.body and d.body.Parent then d.body else modelNear(at, "Boss", 80)
	local B = bounds(model)
    if not B and d.center and d.extent then
        local center,size=v3(d.center),v3(d.extent)
        if center and size then B={center=center,size=size,bottom=center.Y-size.Y*.5,top=center.Y+size.Y*.5} end
    end
    P.subject=model
	local H = if B and (B.top - B.bottom) > 3 then B.top - B.bottom else 32 * math.max(0.5, tonumber(d.scale) or 1)
	local floor = if B then B.bottom else groundY(at, S.ignore)
	local base = Vector3.new(at.X, floor, at.Z)
	local toMe = flat(S.me - at) or -S.facing
	local profile=d.score
    local tint=if profile then Color3.fromHSV(profile.hue,.7,1) else RED
    local side = toMe:Cross(UP).Unit*(if profile then profile.sign else 1)
	local ignore = ignoreList({ S.folder, model })
	P.ignore = ignore
	local D = math.clamp(H * 1.45, 32, 150)
	local e0 = clearEye(base + UP * (H * 0.4), base + toMe * D + side * (D * (if profile then profile.arc else .25)) + UP * 2, ignore)
	local e1 = clearEye(base+UP*H*.5,e0+UP*H*(if profile then .12+profile.variant*.46 else .2)-side*D*.26,ignore)
	local e2 = clearEye(base + UP * (H * 0.6), e1 - toMe * (D * 0.1) + UP * 3 - side*D*.24, ignore)
	local spec = { style = "banner", danger = true, rank = rank, color = tint, kicker = if d.war then "ROGUE HUNTER" elseif d.siegeBoss then "THE OLD CROWNS" elseif d.island then "ISLAND GUARDIAN" else "WORLD BOSS", title = d.title or "Something huge", sub = d.sub, hold = math.max(1.4, hold * 0.4) }
	P.cardSpec = spec
	if profile and profile.script then
		pcall(function()
			require(script.Parent.BossDance).act(P, profile.script)
		end)
	end
	-- the street at its feet as it cracks; then all of it, from low down; its name lands on the second
	P:shot(0.35, MOVES.whip(S.cam.Position, S.camAhead, base + UP * (H * 0.3), e0), { ease = "inOutExpo", blur = 18, fov = { S.camFov, 72 }, collide = false })
	P:shot(hold * 0.55, MOVES.dolly(e0, e1, base + UP * (H * 0.25), base + UP * (H * 0.6)), { ease = "inOut", fov = { 72, 66 }, roll = { 3, 0 } })
	P:shot(hold * 0.45 - 0.35, MOVES.dolly(e1, e2, base + UP * (H * 0.6), base + UP * (H * 0.66)), { ease = "smooth", fov = { 66, 62 } })
    P:at(0.35, function()
		cracks(S.folder, base, tint, math.clamp(H * 1.4, 24, 120), 18)
		call("CombatFx", "groundRing", base + UP * 0.2, tint, math.clamp(H * 1.6, 20, 140), { dust = true })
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

-- A CITY EVENT: its words, at the top (Cinematics.play never lets it take the camera)
DIRECT.eventStart = function(d, S, P)
	P.bannerOnly = { style = "soft", top = true, rank = rankOf(d.rank or 3), color = Color3.fromRGB(120, 200, 255), kicker = "CITY EVENT", title = d.title or "Something's happening", sub = d.sub, hold = 2 }
	P.cardSpec = P.bannerOnly
end

-- YOUR RANK ROSE: up the stair of ranks to your own stone (client/RiseScene); with no body of yours to
-- copy, light round you where you stand, and the badge forms
local function risen(name: string, d: any, S: any, P: any): boolean
	local Rise = mod("RiseScene")
	if not Rise or not S.char then
		return false
	end
	P.ignore = S.ignore
	local api = { MOVES = MOVES, flash = flash, fadeTo = fadeTo, call = call, sound = sound, rankColor = rankColor, card = function(c)
		card(table.clone(c))
	end }
	local ok, done = pcall(Rise[name], P, S, d, api)
	if ok and done and #P.shots > 0 then
		return true
	end
	if not ok then
		warn("[Cinematics] " .. name .. ": " .. tostring(done))
	end
	-- (nothing half made stays)
	for _, f in P.cleanup or {} do
		pcall(f)
	end
	if S.folder then
		S.folder:ClearAllChildren()
	end
	P.shots, P.cues, P.length, P.tick, P.cleanup, P.noBlend, P.scaled = {}, {}, 0, nil, nil, nil, nil
	return false
end
DIRECT.rankUp = function(d, S, P)
	local rank = rankOf(d.rank)
	local color = rankColor(rank)
	local feet = Vector3.new(S.me.X, groundY(S.me, S.ignore), S.me.Z)
	local from = flat(S.cam.Position - S.me) or -S.facing
	local a0 = math.atan2(from.Z, from.X)
	local was = tonumber(d.from) or 0
	local twice = was >= 1 and rank - was >= 2 -- (two ranks at once: Engine/HunterWorld.leapNeed)
	local kicker = if was <= 0 then "AWAKENED" elseif twice then "DOUBLE RANK-UP" elseif d.reawaken or was >= 1 then "RE-AWAKENING" else "RANK UP"
	P.ignore = S.ignore
	P:shot(1.3, MOVES.orbit(feet, a0, a0 + 1.1, 11, 10, 0.9, 1.9, feet + UP * 2, feet + UP * 3), { ease = "inOut", fov = { 62, 56 }, dof = { radius = 3, far = 0.45 } })
	-- (up to your face, and you drift to the left third: the badge forms on the right)
	local rise = MOVES.orbit(feet, a0 + 1.1, a0 + 1.6, 10, 10.5, 1.9, 3.6, feet + UP * 3, feet + UP * 3.2)
	P:shot(2.1, function(k: number)
		local eye, at = rise(k)
		local fwd = flat(at - eye) or Vector3.new(0, 0, -1)
		return eye, at + fwd:Cross(UP) * (3 * k)
	end, { ease = "out", fov = { 54, 50 }, dof = { radius = 3, far = 0.45 } })
	P.hit = 1.2
	P:at(0, function()
		-- (drawn in round your feet, your body sunk and shut: client/MoveBeats.rise, PlayerAnim's gather)
		if call("MoveBeats", "rise", feet, { color = color, tier = rank, wait = 1.2 }) ~= true then
			pillar(S.folder, feet, color, 46, 3.8)
			call("CombatFx", "groundRing", feet + UP * 0.15, color, 7, { dust = true })
		end
		call("CombatFx", "emitAt", "motes", CFrame.new(feet + UP * 0.5), 24, color, 1.4)
		call("CombatFx", "light", feet + UP * 3, color, 5, 8, 20, 3.5)
		call("UiSounds", "play", "shimmer")
		local body = me()
		call("PlayerAnim", "cast", body, "G", 1.2)
		P.body = body
	end)
	P:at(1.2, function()
		call("PlayerAnim", "cast", P.body, "G")
	end)
	P:at(1.2, function()
		flash(WHITE, 0.34, 0.3)
		call("CombatFx", "impactFrame", "black")
		call("CombatFx", "shake", 0.55)
		card({ style = "badge", right = true, rank = rank, color = color, kicker = kicker, title = LETTERS[rank] .. "-RANK HUNTER", sub = if was <= 0 then "The world just got bigger." elseif twice then "From " .. LETTERS[was] .. ", over " .. LETTERS[was + 1] .. ". They had to check twice." elseif d.reawaken or was >= 1 then "A second awakening. Almost unheard of." else "Stronger than you were.", hold = 1.7 })
	end)
	if twice then
		-- (the rank it went past goes by first, and the second one lands on top of it)
		P:at(0.55, function()
			flash(rankColor(was + 1), 0.22, 0.25)
			call("CombatFx", "groundRing", feet + UP * 0.15, rankColor(was + 1), 5, { dust = true })
			call("CombatFx", "shake", 0.3)
			call("UiSounds", "play", "level")
		end)
		P:at(1.32, function()
			call("CombatFx", "groundRing", feet + UP * 0.15, color, 13, { dust = true })
			call("CombatFx", "emitAt", "motes", CFrame.new(feet + UP * 0.5), 30, color, 1.8)
		end)
	end
	P.grade = function(t: number)
		local k = math.clamp(t / 0.6, 0, 1)
		return { sat = 0.08 * k, con = 0.12, bri = 0.03 * k, tint = WHITE:Lerp(color:Lerp(WHITE, 0.75), k) }
	end
	P.handBack = { keep = true }
end

-- YOUR CLASS ROSE: the same breath in and out in the class's own element, from low in front of you,
-- and its new name. Two and a half seconds; a skip or a fight ends it, like every other
DIRECT.classUp = function(d, S, P)
	local tier = math.clamp(tonumber(d.tier) or 1, 1, 3)
	local color = if typeof(d.color) == "Color3" then d.color else rankColor(3 + tier)
	local spec = { style = "slam", rank = 3 + tier, color = color, kicker = "CLASS UPGRADE " .. ("I"):rep(tier), title = d.title or "A NEW FORM", sub = d.sub, hold = 1.3 }
	P.cardSpec = spec
	if risen("class", { tier = tier, hue = color, element = d.element, card = spec, quick = true }, S, P) then
		return
	end
	local feet = Vector3.new(S.me.X, groundY(S.me, S.ignore), S.me.Z)
	local from = flat(S.cam.Position - S.me) or -S.facing
	local a0 = math.atan2(from.Z, from.X)
	local ahead = math.atan2(S.facing.Z, S.facing.X)
	-- (the short way round to in front of you)
	local turn = (ahead - a0 + math.pi) % (2 * math.pi) - math.pi
	P.ignore = S.ignore
	P:shot(1, MOVES.orbit(feet, a0, a0 + turn * 0.75, 10, 8.4, 2.6, 0.9, feet + UP * 2.6, feet + UP * 3), { ease = "inOut", fov = { S.camFov, 58 } })
	P:shot(1.6, MOVES.orbit(feet, a0 + turn * 0.75, a0 + turn * 0.95, 8.4, 11, 0.9, 2.2, feet + UP * 3, feet + UP * 3.4), { ease = "out", fov = { 58, 64 }, roll = { 2, 0 } })
	P.hit = 0.95
	P:at(0, function()
		call("MoveBeats", "rise", feet, { color = color, element = d.element, tier = 3 + tier, wait = 0.95 })
		call("UiSounds", "play", "shimmer")
		P.body = me()
		call("PlayerAnim", "cast", P.body, "G", 0.95)
	end)
	P:at(0.95, function()
		call("PlayerAnim", "cast", P.body, "G")
		call("CombatFx", "impactFrame", "black")
		call("CombatFx", "shake", 0.6)
		card(spec)
	end)
	P.grade = function(t: number)
		local k = math.clamp(t / 0.6, 0, 1)
		return { sat = 0.1 * k, con = 0.14, tint = WHITE:Lerp(color:Lerp(WHITE, 0.75), k) }
	end
	P.handBack = { keep = true }
end

-- YOUR CLASS IS CROWNED (the class trials): filmed where you stand, you are never moved. Each step
-- up is a bigger scene: 1 the gather and the burst; 2 opens behind you, the light already rising;
-- 3 opens on your boots and climbs, then your back, then your face, and holds on you at the end.
local STEPS = { "A NEW FORM", "A HIGHER FORM", "THE HIGHEST FORM" }
DIRECT.crowning = function(d, S, P)
	local tier = math.clamp(math.floor(tonumber(d.tier) or 1), 1, 3)
	local color = rankColor(3 + tier)
	if typeof(d.color) == "Color3" then
		color = d.color
	elseif type(d.color) == "table" then
		local r, g, b = tonumber(d.color.r or d.color[1]), tonumber(d.color.g or d.color[2]), tonumber(d.color.b or d.color[3])
		if r and g and b then
			color = if math.max(r, g, b) > 1 then Color3.fromRGB(r, g, b) else Color3.new(r, g, b)
		end
	end
	local rank = 3 + tier
	local kicker = if type(d.subclass) == "string" and d.subclass ~= "" and d.subclass ~= d.title then STEPS[tier] .. "  ·  " .. d.subclass else STEPS[tier]
	local spec = { style = "slam", rank = rank, color = color, kicker = kicker, title = d.title or STEPS[tier], sub = d.sub, hold = if S.short then 0.9 else 1.1 + tier * 0.2 }
	P.cardSpec = spec
	if risen("class", { tier = tier, hue = color, element = d.element, card = spec }, S, P) then
		local seconds = tonumber(d.seconds)
		if seconds and seconds >= 1.5 then
			P:fit(seconds)
		end
		return
	end
	P.ignore = S.ignore
	local feet = Vector3.new(S.me.X, groundY(S.me, S.ignore), S.me.Z)
	local toward = v3(d.face)
	local ahead = (toward and flat(if toward.Magnitude < 1.5 then toward else toward - S.me)) or S.facing
	local side = ahead:Cross(UP).Unit
	local chest, head = feet + UP * 3, feet + UP * 4.5
	local function eye(f: number, r: number, h: number): Vector3
		return clearEye(chest, feet + ahead * f + side * r + UP * h, S.ignore)
	end
	local burst: number
	if S.short then
		burst = 0.35
		P:shot(1.6, MOVES.dolly(eye(9, 2, 1.4), eye(10, 1.4, 1.8), chest, chest + UP * 0.6), { ease = "out", fov = { 56, 60 } })
	else
		-- (the light coming up is what every step shares; what comes before it is the step's own)
		if tier == 3 then
			-- from your boots up to your face, close
			P:shot(0.8, MOVES.dolly(eye(6.4, 1.9, 0.7), eye(5.2, 1.3, 1.7), feet + UP * 1.2, head - UP * 0.4), { ease = "smooth", fov = { 46, 42 } })
		end
		if tier >= 2 then
			-- your back, the light in front of you
			P:shot(1, MOVES.dolly(eye(-9, -2.2, 1.2), eye(-7.6, -1.2, 1.5), chest + UP * 0.4, head), { ease = "smooth", fov = { 52, 48 } })
		end
		if tier == 3 then
			P:shot(0.8, MOVES.dolly(eye(5.2, -0.9, 4.2), eye(4.4, -0.5, 4.4), head, head), { ease = "out", fov = { 34, 31 } })
		else
			P:shot(1.1, MOVES.dolly(eye(8.4, 2.4, 0.9), eye(7, 1.6, 1.4), chest, chest + UP * 0.5), { ease = "in", fov = { 52, 48 } })
		end
		burst = P.length
		local far = if tier == 3 then 15 else 12
		P:shot(1.9 + (if tier == 3 then 0.5 else 0), MOVES.dolly(eye(far * 0.7, -1.2, 0.9), eye(far, -2.4, 1.6), chest + UP * 0.6, chest + UP * (0.8 + tier * 0.3)), { ease = "outExpo", fov = { 60, 66 }, roll = { 2, 0 } })
	end
	P.hit = burst
	P:at(0, function()
		call("MoveBeats", "rise", feet, { color = color, element = d.element, tier = rank, wait = burst })
		call("UiSounds", "play", "shimmer")
		P.body = me()
		call("PlayerAnim", "cast", P.body, "G", burst)
	end)
	P:at(burst, function()
		call("PlayerAnim", "cast", P.body, "G")
		flash(WHITE, 0.18 + tier * 0.05, 0.3)
		call("CombatFx", "impactFrame", "black")
		call("CombatFx", "shake", 0.4 + tier * 0.15)
		if tier >= 2 then
			cracks(S.folder, feet, color, 6 + tier * 4, 8 + tier * 2)
		end
		if tier == 3 then
			pillar(S.folder, feet - ahead * 3.4, color, 60, 2.2) -- (behind you: you stand out against it)
		end
		card(table.clone(spec))
	end)
	if tier == 3 and not S.short then
		P:at(burst + 0.45, function()
			call("CombatFx", "groundRing", feet + UP * 0.15, color, 26, { dust = true })
			call("CombatFx", "emitAt", "motes", CFrame.new(feet + UP * 0.5), 26, color, 1.4)
		end)
	end
	local seconds = tonumber(d.seconds)
	if seconds and seconds >= 1.5 then
		P:fit(seconds)
	end
	P.grade = function(t: number)
		local k = math.clamp(t / 0.5, 0, 1)
		return { sat = 0.08 * k, con = 0.14, tint = WHITE:Lerp(color:Lerp(WHITE, 0.8), k) }
	end
	P.handBack = { keep = true }
end

-- THE DUEL: the camera between the two Hunters
DIRECT.duel = function(d, S, P)
	local mine = S.me
	local them: Vector3? = nil
	local theirs: Model? = nil
	local best = 160
	pcall(function()
		for _, p in Players:GetPlayers() do
			if p ~= Players.LocalPlayer and p.Character then
				local r = p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if r and (r.CFrame.Position - mine).Magnitude < best then
					best = (r.CFrame.Position - mine).Magnitude
					them, theirs = r.CFrame.Position, p.Character
				end
			end
		end
	end)
	local foe = them or (mine + S.facing * 40)
	local info = duel.info
	local foeInfo = info and info.them
	local _, root = me()
	local myRank = 0
	pcall(function()
		myRank = (root and root.Parent and root.Parent:GetAttribute("Rank")) or 0
	end)
	-- (the names as they are when it goes up: the arena may still be telling us)
	local function names(): any
		local live = duel.info and duel.info.them or foeInfo
		return { style = "versus", hold = 2.2, right = { name = (live and live.name) or "Rival", rank = (live and live.rank) or 3 }, rightAt = 0.1, left = { name = Players.LocalPlayer.DisplayName, rank = if myRank > 0 then myRank else 3 }, leftAt = 1.2, vsAt = 1.85 }
	end
	if theirs and acted("duel", { char = theirs, words = names }, S, P, { style = "versus" }, "CityScenes") then
		return
	end
	P.ignore = S.ignore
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
	P:at(0.05, function()
		card(names())
	end)
	P.handBack = { face = foe }
	P.cardSpec = { style = "versus" }
end

-- AN ACT OF AN ISLAND'S STORY BEGINS (server/HunterLive/IslandActs): client/SaltwindFilm, JejuFilm or KettlehornFilm
-- films it. (d._card: its great film has just been seen, client/Films. Then only the name is left to say)
-- Where it can't be staged (no body yet, Short, nothing loaded): its name on the screen, nobody waits
DIRECT.islandFilm = function(d, S, P)
	local spec = { style = "banner", rank = rankOf(d.rank or 6), color = rankColor(rankOf(d.rank or 6), false), kicker = d.kicker, title = d.title, sub = d.sub, hold = 1.7 }
	P.cardSpec = spec
	P.calm = true
	if not d._card and acted(d.film, d, S, P, spec, ISLE_FILMS[d.story] or "SaltwindFilm") then
		P.staging = d.film
		return
	end
	P:screen(2)
	P:at(0, function()
		card(table.clone(spec))
	end)
end

-- THE MONARCH INVASION, at half its Health (client/Invasion/Duel plays it at the same moment for everybody)
DIRECT.monarchDuel = function(d, S, P)
	local spec = { style = "slam", rank = rankOf(d.rank or 5), color = rankColor(rankOf(d.rank or 5), false), kicker = d.kicker, title = d.title, sub = d.sub, hold = 2 }
	P.cardSpec = spec
	P.calm = true
	if not acted("film", d, S, P, spec, "Invasion/Duel") then
		P:screen(2)
		P:at(0, function()
			card(table.clone(spec))
		end)
	end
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
