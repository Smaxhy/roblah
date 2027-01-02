--[[
	THE LIVE CITY'S MONSTERS, ANIMATED ON THE CLIENT (BitLeveling).

	The server builds each monster (Hunter/Monsters) with a tree of Motor6D joints and tags the
	model with its Gait, Family, Behaviour, Attack style and Size. Here, every frame, each monster
	near the camera gets its joints' Transform set from how fast it moves, its gait, and what
	the server says it is doing (attributes on the model):

	  gaits      biped / stomp / golem   legs and arms swing; a stomp is slow and heavy, rolls the
	                                     shoulders and bobs the body; tails and folded wings sway
	             quad / centaur          a trot in diagonal pairs; the head bobs, the jaw pants,
	                                     the tail wags (a centaur's rider-half swings its arms)
	             crawler / hexapod /     legs lift and sweep in alternating tripods (or fours),
	             spider                  feelers twitch, mandibles work
	             slither / serpent       a wave runs down the segments; a serpent's neck sways
	             swim                    the tail kicks like a dolphin's under a bobbing body
	             flyer                   wings beat (an insect's buzz), the body bobs, legs dangle
	             float                   a slow bob, the robe sways, the arms drift
	             blob                    the jelly wobbles and the nucleus turns inside it
	             orbit                   shards circle the core, the fists hover
	             hop                     the body hops along when it moves; a mimic's lid snaps
	             tentacled               every arm curls in its own wave
	  states     Attacking (a counter)   a blow in the kind's style: swing, slam, claw, bite,
	                                     lunge, shoot, cast, sting, whip, peck, horn
	             Casting = "<special>"   the wind-up of a spell or a breath: arms up, head back,
	                                     the glow brightens
	             Charging = "<special>"  the wind-up of a charge or a slam: a lean, braced legs
	             Burrowed                sunk into the ground
	             Airborne                mid-leap or mid-dive: legs tucked, wings swept
	             Disguised               a mimic, still as a chest
	             Enraged / Empowered     the glow goes hot
	             (health dropping)       a flinch; (health at 0) it falls and fades
	It also draws the monsters' special attacks the server announces (Remotes.HunterLive, fx
	"monster"): telegraph rings and cones on the ground, arrows and spit and boulders in flight,
	breath, lightning, meteors, heals, war cries, summoning circles, dust.

	Nothing here touches the server: Transform is local, so it costs no network. Monsters further
	than ~260 studs from the camera are left still, and past ~110 they update every other frame.

	(v-fx) A monster struck flashes white for a moment; one you hit hard holds its pose for a few
	frames (MonsterAnim.hold, client/CombatFx's hit-stop); one that falls comes apart in its own
	glow's colour, flecks rising, as it sinks and fades (CombatFx.dissolve: light and ash, no
	gore). The specials are drawn in layers (client/CombatFx): breath is a stream of flame or
	frost mist or poison, bolts are jagged beams, meteors trail fire, bursts land as blows in
	their element, dust and clouds are real smoke, summonings open rune circles.
]]

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MonsterAnim = {}

-- the monsters' voices (client/WorldSfx: by family, from the model's Kind); quiet if it's missing
local WorldSfx: any = nil
local function voice(model: Instance, event: string, opts: any?)
	if model:GetAttribute("Quiet") then
		return -- (what a Hunter calls up: the move has its own sound. client/CalledBodies)
	end
	if WorldSfx == nil then
		local ok, mod = pcall(function()
			return require(script.Parent:FindFirstChild("WorldSfx") :: any)
		end)
		WorldSfx = if ok and mod then mod else false
	end
	if WorldSfx then
		pcall(WorldSfx.monsterOf, model, event, opts)
	end
end
MonsterAnim.voice = voice
-- (a filmed scene holds the camera: client/Cinematics)
local function filmed(): boolean
	local cam = Workspace.CurrentCamera
	return cam ~= nil and cam.CameraType == Enum.CameraType.Scriptable
end

-- (v-fx) the layers the specials, deaths and hits are drawn with: client/CombatFx
local CFx: any = nil
local function cfx(): any
	if CFx == nil then
		local ok, mod = pcall(function()
			return require(script.Parent:FindFirstChild("CombatFx") :: any)
		end)
		CFx = if ok and mod then mod else false
	end
	return CFx or nil
end
-- (tests: as if client/CombatFx were missing, so the soft stand-ins are drawn)
function MonsterAnim.noFx(on: boolean)
	CFx = if on then false else nil
end

-- (a world boss in its own body, Hunter/Colossi, is moved by client/ColossusAnim)
local CAnim: any = nil
local function colossusAnim(): any
	if CAnim == nil then
		local ok, mod = pcall(function()
			return require(script.Parent:FindFirstChild("ColossusAnim") :: any)
		end)
		CAnim = if ok and mod then mod else false
	end
	return CAnim or nil
end

-- (how each family strikes and is hurt, and the joints the remade models have: client/MonsterMoves)
local Moves: any = nil
-- the Night Carnival's fifteen move by a file of their own (client/CarnivalAnim)
local Carnival: any = nil
local function carnival(): any
	if Carnival == nil then
		local ok, mod = pcall(function()
			return require(script.Parent:WaitForChild("CarnivalAnim"))
		end)
		Carnival = if ok then mod else false
		if not ok then
			warn("[MonsterAnim] no carnival: " .. tostring(mod))
		end
	end
	return Carnival
end
-- (THE SYSTEM, its guardians and the two small ones, the same way: client/Beneath/Anim)
local Beneath: any = nil
local function beneath(kind: any): any?
	if kind ~= "the_system" and (type(kind) ~= "string" or string.sub(kind, 1, 4) ~= "sys_") then
		return nil
	end
	if Beneath == nil then
		local ok, mod = pcall(function()
			return require(script.Parent:WaitForChild("Beneath"):WaitForChild("Anim"))
		end)
		Beneath = if ok then mod else false
		if not ok then
			warn("[MonsterAnim] beneath: " .. tostring(mod))
		end
	end
	return if Beneath and Beneath.of(kind) then Beneath else nil
end
-- (what a kettlekin does that no gait does: client/LavaAnim, over whatever its gait makes)
local Kettle: any = nil
-- (and the beasts of the Shattered Sky, client/SkyAnim: by name)
local SKY = { burrowbud = true, millseed = true, kilnclaw = true, coalskip = true, prismray = true, coilfin = true, nightpome = true, sicklestem = true, breakwater = true, sleetback = true, chimeveil = true, snowquill = true, oathcoil = true, sunvice = true, loadbearer = true }
local function kettle(kind: any): any?
	if type(kind) ~= "string" or string.sub(kind, 1, 3) ~= "kk_" and not SKY[kind] then
		return nil
	end
	if Kettle == nil then
		local ok, mod = pcall(function()
			return require(script.Parent:WaitForChild("LavaAnim"))
		end)
		Kettle = if ok then mod else false
		if not ok then
			warn("[MonsterAnim] no kettlekin: " .. tostring(mod))
		end
	end
	return Kettle and Kettle.of(kind)
end
-- (how hard a blow shakes it just now: 0..1 and a little more, the heavier it was)
local function flinch(r: any, t: number): number
	local hurt = t - r.hurtT
	local hw = if r.struckT and t - r.struckT < 0.45 then 1 + (r.struckW or 1) * (r.struckK or 1) * 0.4 else 1
	local e = hurt / (0.26 + 0.06 * hw)
	if e < 0 or e >= 1 then
		return 0
	end
	return math.min(1.6, (if e < 0.2 then e / 0.2 else 1 - (e - 0.2) / 0.8) * hw)
end
local function moves(): any
	if Moves == nil then
		local ok, mod = pcall(function()
			return require(script.Parent:FindFirstChild("MonsterMoves") :: any)
		end)
		Moves = if ok and mod then mod else false
	end
	return Moves or nil
end

local FAR, NEAR = 260, 110
local flashing = 0 -- (hit flashes showing now)
local tracked: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any
local IDENT = CFrame.identity

local function rx(a: number): CFrame
	return CFrame.Angles(a, 0, 0)
end
local function ry(a: number): CFrame
	return CFrame.Angles(0, a, 0)
end
local function rz(a: number): CFrame
	return CFrame.Angles(0, 0, a)
end
local function pos(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end
local function ease(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- an attack's shape over its length: wind up (0 to 0.42), strike (to 0.6), recover (to 1).
-- returns how wound-up it is (0..1) and how far through the strike (0..1)
local function blow(a: number): (number, number)
	if a < 0.42 then
		return ease(a / 0.42), 0
	elseif a < 0.6 then
		local k = (a - 0.42) / 0.18
		return 1 - ease(k), ease(k)
	end
	return 0, 1 - ease((a - 0.6) / 0.4)
end

local Kit: any = nil
local function designOf(model: Model): any?
	local id = model:GetAttribute("MonsterDesign")
	if type(id) ~= "string" then
		return nil
	end
	if Kit == nil then
		local ok, mod = pcall(function()
			return require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("MonsterKit")) :: any
		end)
		Kit = if ok and mod then mod else false
	end
	if not Kit then
		return nil
	end
	-- (one that won't unpack is a monster that moves the plain way, not an error every frame)
	local ok, d = pcall(Kit.design, id)
	return if ok then d else nil
end
-- (what it does when it isn't striking: asleep, eating, on guard, round you, out of heart. client/PackMoves.
-- One whose body it can't move goes on as it always did)
local Packs: any = nil
local function packs(): any
	if Packs == nil then
		local ok, mod = pcall(function()
			return require(script.Parent:FindFirstChild("PackMoves") :: any)
		end)
		Packs = if ok and mod then mod else false
		if Packs then
			Packs.anim = MonsterAnim
		end
	end
	return Packs
end
-- ── ITS FEET STAY ON THE FLOOR. A stride that straightens a bent knee, or a crouch of the body its legs
-- hang from, puts a foot through the ground: a stud or three on a boss. Each leg is followed down to
-- where it touches the floor (the design's Sole points), and the body is carried up by as much as the
-- lowest of them has sunk.
local function soles(model: Model, root: BasePart, joints: { [string]: Motor6D }): { any }
	local out = {}
	local d = designOf(model)
	if not d then
		return out
	end
	local k = root.Size.Y / d.root.Y
	local by: { [number]: any } = {}
	local floor = math.huge
	for name, pt in d.points do
		if string.sub(name, 1, 4) ~= "Sole" then
			continue
		end
		local leg = by[pt.joint]
		if not leg then
			local line, steps, at = {}, {}, pt.joint
			while at > 0 and #line < 8 do
				local jt = joints[d.joints[at].name]
				if not jt then
					break
				end
				table.insert(line, 1, jt)
				at = d.joints[at].parent
			end
			if at ~= 0 or #line == 0 then
				continue
			end
			-- (each joint from the one before it, so a frame costs two steps a joint)
			for i, jt in line do
				steps[i] = if i == 1 then jt.C0 else line[i - 1].C1:Inverse() * jt.C0
			end
			leg = { line = line, steps = steps, pts = {} }
			by[pt.joint] = leg
			table.insert(out, leg)
		end
		local p = (pt.at - d.joints[pt.joint].at) * k
		table.insert(leg.pts, p)
		floor = math.min(floor, (pt.at.Y - d.rootY) * k)
	end
	for _, leg in out do
		leg.floor = floor
	end
	return out
end
-- (how far the lowest of them is through it)
local function through(r: any): number
	local up = 0
	for _, leg in r.soles do
		local cf = CFrame.identity
		for i, jt in leg.line do
			cf = cf * leg.steps[i] * jt.Transform
		end
		for _, p in leg.pts do
			up = math.max(up, leg.floor - (cf * p).Y)
		end
	end
	return up
end
MonsterAnim.through = through
local function plant(r: any)
	local up = through(r)
	if up > 0.01 then
		up = math.min(up, r.root.Size.Y)
		for _, jt in r.top do
			jt.Transform = jt.C0:Inverse() * CFrame.new(0, up, 0) * jt.C0 * jt.Transform
		end
	end
end
-- how far a leg stands out to the side of its own hip (0 hangs straight down, 1 straight out): one that
-- stands out is swung round, like an oar, not dipped into the ground
local function splay(model: Model, name: string): number
	local d = designOf(model)
	if d then
		for i, jo in d.joints do
			if jo.name == name then
				for n, pt in d.points do
					local at = pt.joint
					while string.sub(n, 1, 4) == "Sole" and at > 0 do
						if at == i then
							local v = pt.at - jo.at
							local out = math.sqrt(v.X * v.X + v.Z * v.Z)
							return out / math.max(0.01, out + math.abs(v.Y))
						end
						at = d.joints[at].parent
					end
				end
			end
		end
	end
	return 0
end

function MonsterAnim.rig(model: Model): any?
	local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local joints = {}
	local top = {} -- the joints that hang straight off the root (what a fall or a burrow moves)
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			local name = (string.gsub(d.Name, "Joint$", ""))
			joints[name] = d
			if d.Part0 == root then
				table.insert(top, d)
			end
		end
	end
	if not next(joints) then return nil end
	-- (some of its joints are still on their way to this player: looked at again in half a second)
	local short = false
	if model:GetAttribute("MonsterDesign") then
		local d = designOf(model)
		if d then
			for _, j in d.joints do
				if not joints[j.name] then
					short = true
					break
				end
			end
		else
			short = true
		end
	end
    local legsR, legsL = {}, {}
	local out: { [number]: number } = {}
	for k = 1, 8 do
		if joints["LegR" .. k] then
			legsR[k] = joints["LegR" .. k]
			out[k] = splay(model, "LegR" .. k)
		end
		if joints["LegL" .. k] then
			legsL[k] = joints["LegL" .. k]
		end
	end
	local size = model:GetAttribute("Size")
	local hum = model:FindFirstChildOfClass("Humanoid")
	local scale = 1
	pcall(function()
		scale = model:GetScale()
	end)
	-- (the newer families' moving pieces, Hunter/MonsterKinBodies: turned by name below)
	local extra = false
	for name in joints do
		if string.match(name, "^Whirl%d") or string.match(name, "^Tumble%d") or string.match(name, "^Sway%d")
			or string.match(name, "^Pulse%d") or string.match(name, "^Look%d") or name == "Lure" or name == "Curl" then
			extra = true
			break
		end
	end
	local kind = model:GetAttribute("Kind")
	local own = beneath(kind) or carnival()
	local show = own and (joints.Torso or joints.LidU) and own.of(kind) or nil
	local real = if type(size) == "number" then size * scale else math.max(0.6, root.Size.Y / 2)
	return {
		show = show,
		showOf = kind,
		showBy = own, -- (whose: client/CarnivalAnim or client/Beneath/Anim)
		showK = if show then real / show.s else nil,
		lava = kettle(kind),
		lavaK = if kettle(kind) then real / kettle(kind).s else nil,
		extra = extra,
		model = model,
		root = root,
		hum = hum,
		joints = joints,
		top = top,
		legsR = legsR,
		legsL = legsL,
		splay = out,
		soles = soles(model, root, joints),
		gait = model:GetAttribute("Gait") or "biped",
		family = model:GetAttribute("Family") or "",
		beh = model:GetAttribute("Behaviour") or "melee",
		atk = model:GetAttribute("Attack") or "swing",
		size = if type(size) == "number" then size * scale else math.max(0.6, root.Size.Y / 2),
		hip = if hum then hum.HipHeight else root.Size.Y,
		phase = math.random() * 10,
		seed = math.random() * 100,
		attackT = -99,
		hurtT = -99,
		castT = -99,
		chargeT = -99,
		specialT = -99,
		light = root:FindFirstChildOfClass("PointLight"),
		look = model:GetAttribute("BossLook"),
		tall = root.Size.Y,
		short = if short then os.clock() + 0.5 else nil,
		rigT = os.clock(),
	}
end
-- set up anew (its look came, it was made bigger, its last joints came): what it was doing goes on
local KEEP = { "phase", "seed", "atkVal", "outVal", "hp", "seen", "veiled", "veilTill", "veilParts", "veilOld", "veilOf" }
local function anew(r: any): any
	local ok, again = pcall(MonsterAnim.rig, r.model)
	if not ok or not again then
		return false
	end
	for _, k in KEEP do
		again[k] = r[k]
	end
	again.tries = (r.tries or 0) + 1
	if again.tries >= 5 then
		again.short = nil
	end
	return again
end

-- what the server says the monster is doing, read each frame (no connections to leak)
-- THROWN (server/HunterLive/Thrown says so in the "Flung" attribute; the blow that did it says how:
-- opts.how of struck, from client/HitFeel). It goes off its feet, lands, lies there, gets up:
--   back   off its feet and onto its back        spin   the same, turned right round in the air
--   flat   straight into the floor, and a bounce fold   doubled over the blow, down on its knees
--   drive  pushed back on its heels, then a knee wall   against a wall, and down it
-- At most FLUNG of them are drawn so at once (fewer on Low); the others lean, as for a heavy blow
local FLUNG = { low = 3, all = 7 }
local FLY, RISE = 0.3, 0.24
local HOVERS = { flyer = true, float = true, orbit = true, swim = true }
local function flingOf(r: any, t: number): (any, number)
	local f = r.fling
	if not f then
		return nil, 0
	end
	local u = t - f.at
	if u > FLY and not f.down then
		f.down = true -- (it comes down: dust, and the sound of it)
		local F = cfx()
		if F and f.how ~= "wall" and f.how ~= "stumble" then
			local at = r.root.CFrame.Position - Vector3.new(0, r.hip + r.root.Size.Y / 2 - 0.2, 0)
			pcall(F.dust, at, math.clamp(r.size, 0.7, 2), 5)
			pcall(F.hitSound, at, { element = "physical", weight = 1, family = "gauntlets", quiet = true })
		end
	end
	if u > f.secs or r.deathT then
		r.fling = nil
		return nil, 0
	end
	return f, u
end
local function fling(r: any, said: string, t: number)
	local _, dx, dz, secs, how = string.match(said, "^(%d+)|(%-?[%d%.]+)|(%-?[%d%.]+)|([%d%.]+)|(%a+)$")
	if not how then
		return
	end
	local n = 0
	for _, o in tracked do
		if o ~= r and o.fling then
			n += 1
		end
	end
	local F = cfx()
	local most = if F and F.tier and F.tier() == "low" then FLUNG.low else FLUNG.all
	if n >= most and not r.fling then
		r.struckT, r.struckW = t, 3
		return
	end
	r.fling = { at = t, secs = tonumber(secs) or 1, how = how, dir = Vector3.new(tonumber(dx) or 0, 0, tonumber(dz) or 1), way = if r.seed % 2 > 1 then 1 else -1 }
	voice(r.model, "hurt")
end
-- the whole body, in its root's space
local function flungPose(r: any, f: any, u: number, dt: number): CFrame
	local s = math.min(2.5, r.size)
	local h = r.hip + r.root.Size.Y / 2
	local how = f.how
	if how == "fly" or how == "over" then
		how = if r.goes and math.abs((r.goesAt or -9) - f.at) < 0.6 then r.goes else "back"
	end
	local l = r.root.CFrame:VectorToObjectSpace(f.dir)
	l = Vector3.new(l.X, 0, l.Z)
	l = if l.Magnitude > 1e-3 then l.Unit else Vector3.new(0, 0, 1)
	local axis = Vector3.new(l.Z, 0, -l.X)
	local up = 1 - ease(math.clamp((u - (f.secs - RISE)) / RISE, 0, 1)) -- (getting up again)
	local fly = math.clamp(u / FLY, 0, 1)
	local down = math.clamp((u - FLY) / 0.18, 0, 1)
	local X: CFrame
	if HOVERS[r.gait] then
		local e = ease(math.clamp(u / 0.16, 0, 1)) * up
		X = pos(0, math.sin(fly * math.pi) * 0.6 * s - 0.5 * h * e * fly, 0) * CFrame.fromAxisAngle(axis, 0.95 * e) * ry(f.way * 2.4 * (1 - fly) * up)
	elseif how == "wall" then
		local e = ease(math.clamp((u - 0.08) / 0.3, 0, 1)) * up
		X = pos(l.X * 0.3 * s, -h * 0.5 * e, l.Z * 0.3 * s) * CFrame.fromAxisAngle(axis, (if u < 0.08 then 0.3 else 0.16) * up)
	elseif how == "stumble" then
		-- (after its own blow: pitched forward over its feet, two short steps, a hand to the floor)
		local e = ease(math.clamp(u / 0.14, 0, 1)) * up
		X = pos(l.X * 0.7 * e * s, -h * 0.16 * e + math.abs(math.sin(u * 13)) * 0.12 * s * e, l.Z * 0.7 * e * s) * pos(0, -h * 0.6, 0) * CFrame.fromAxisAngle(axis, 0.62 * e) * rz(f.way * 0.14 * math.sin(u * 13) * e) * pos(0, h * 0.6, 0)
	elseif how == "fold" then
		local e = ease(math.clamp(u / 0.12, 0, 1)) * up
		-- (doubled over the blow in the air, then down on its face)
		X = pos(0, math.sin(fly * math.pi) * 0.45 * s - h * (0.3 * fly + 0.44 * down) * e, 0) * CFrame.fromAxisAngle(axis, -(0.85 + 0.6 * down) * e)
	elseif how == "drive" then
		local e = ease(math.clamp(u / 0.08, 0, 1)) * up
		local knee = ease(down)
		X = pos(0, -h * 0.4 * knee * up, 0) * pos(0, -h, 0) * CFrame.fromAxisAngle(axis, (0.62 - 0.95 * knee) * e) * pos(0, h, 0)
	else
		local quick = if how == "flat" then 0.09 else 0.22
		local e = ease(math.clamp(u / quick, 0, 1)) * up
		local high = if how == "flat" then 0.12 else 1.5
		local hop = math.sin(down * math.pi) * (if how == "flat" then 0.5 else 0.28)
		local spun = if how == "spin" then f.way * math.pi * 2 * (1 - (1 - fly) ^ 2) else 0
		X = pos(0, (math.sin(fly * math.pi) * high + hop) * s + 0.42 * s * e, 0) * pos(0, -h, 0) * CFrame.fromAxisAngle(axis, 1.46 * e) * ry(spun) * pos(0, h, 0)
	end
	-- (from however it was: never a jump from one frame to the next)
	r.flungX = (r.flungX or CFrame.identity):Lerp(X, 1 - math.exp(-dt * 42))
	return r.flungX
end

-- THE KILLING BLOW: a hard one (the last of a string, a heavy one, a big move) sends the body the way it
-- was struck, off a wall if there is one, or down the hole if there isn't a floor; a light one drops it
-- where it stood (client/MonsterMoves' own falls). Only the picture: the foe is dead already
local OUT, HARD = 0.36, 1.5 -- seconds in the air; the least that throws it
local outs: { any } = {}
local function sendOff(r: any, t: number)
	if r.sentAt or t - r.deathT > 0.14 or not r.struckAt or t - r.struckAt > 0.4 or not r.struckDir then
		return
	end
	local ender = r.goes ~= nil and t - (r.goesAt or -9) < 0.4
	if not ender and (r.struckF or 0) < HARD or r.model:GetAttribute("Boss") or r.size > 2.4 then
		return
	end
	for i = #outs, 1, -1 do
		if t - outs[i] > 0.5 or t < outs[i] then
			table.remove(outs, i)
		end
	end
	local F = cfx()
	if #outs >= (if F and F.tier and F.tier() == "low" then FLUNG.low else FLUNG.all) then
		return
	end
	table.insert(outs, t)
	local how = if ender then r.goes else "back"
	local far = if how == "flat" then 3 elseif how == "drive" then 11 else 8.5
	local way = r.root.CFrame:VectorToWorldSpace(r.struckDir)
	r.sentAt, r.sentHow, r.sentFar, r.sentWall, r.sentPit = t, how, far, false, false
	pcall(function()
		local p = RaycastParams.new()
		p.FilterType = Enum.RaycastFilterType.Exclude
		local skip: { Instance } = { r.model.Parent }
		for _, pl in Players:GetPlayers() do
			if pl.Character then
				table.insert(skip, pl.Character)
			end
		end
		p.FilterDescendantsInstances = skip
		p.RespectCanCollide = true
		local from = r.root.CFrame.Position
		local hit = workspace:Raycast(from, way * (far + 1.5), p)
		if hit then
			r.sentWall = true
			r.sentFar = math.max(0.3, (hit.Position - from).Magnitude - 1.2)
		else
			r.sentPit = workspace:Raycast(from + way * far, Vector3.new(0, -12, 0), p) == nil and workspace:Raycast(from, Vector3.new(0, -12, 0), p) ~= nil
		end
	end)
end
local function sentPose(r: any, u: number): CFrame
	local s = math.min(2.4, r.size)
	local h = r.hip + r.root.Size.Y / 2
	local l = r.struckDir
	local axis = Vector3.new(l.Z, 0, -l.X)
	local k = math.clamp(u / OUT, 0, 1)
	local short = math.clamp(r.sentFar / 8.5, 0.35, 1)
	local go = r.sentFar * (1 - (1 - math.min(1, k / short)) ^ 1.6)
	local after = math.max(0, u - OUT * short)
	local how = r.sentHow
	if r.sentWall and after > 0 then
		go -= math.min(1.2, after * 5) -- (off it, and down)
	elseif not r.sentPit then
		go += math.min(1.4, after * 4) -- (it slides a little)
	end
	local high = (if how == "flat" then 0.3 elseif how == "drive" then 0.9 else 2) * s * math.sin(math.min(1, k / short) * math.pi)
	local low = if r.sentPit and k >= 1 then -after * after * 60 else 0
	local tip = if how == "flat" then -1.5 else 1.5
	local spun = if how == "spin" then (if r.seed % 2 > 1 then 1 else -1) * 7 * k else 0
	return pos(l.X * go, high + low, l.Z * go) * pos(0, -h + 0.4 * s * k, 0) * CFrame.fromAxisAngle(axis, tip * ease(math.min(1, u / 0.16))) * ry(spun) * pos(0, h, 0)
end

-- IT FELL ON CAMERA, and is gone for good. Its set gives back what it had hidden or lit a moment after that, and with
-- it the whole boss stood there again under GATE CLEARED: so it is looked at until the server takes the body away
function MonsterAnim.fallen(m: any, r: any, t: number)
	if t < (r.goneAt or 0) then
		return
	end
	local first = not r.gone
	r.gone, r.goneAt = true, t + 0.05
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			if (d :: any).LocalTransparencyModifier < 1 then
				(d :: any).LocalTransparencyModifier = 1
			end
		elseif first and (d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Light") or d:IsA("Fire") or d:IsA("Smoke")) then
			pcall(function()
				(d :: any).Enabled = false
			end)
		end
	end
end
local function readState(r: any, t: number)
	local m = r.model
	-- A BLOW, ONE MOTION. The server draws it back (Charging = "blow", for BlowTime seconds) and looses
	-- it (BlowOut) as the damage falls, hit or miss: wound up over just that long here, then struck.
	-- It used to wind up a second time after it had already hurt you, and a blow that missed never came.
	local out = m:GetAttribute("BlowOut")
	if out ~= r.outVal then
		if r.outVal ~= nil or r.seen then
			r.looseT = t
			r.attackT = -99
			voice(m, "attack")
		end
		r.outVal = out
	end
	local atk = m:GetAttribute("Attacking")
	if atk ~= r.atkVal then
		if r.atkVal ~= nil or r.seen then
			-- (a special attack that just landed already played its own move)
			if t - r.specialT > 0.9 and t - (r.looseT or -99) > 0.4 then
				if r.outVal ~= nil then
					-- (it has landed already: struck at once, from the end of the wind-up)
					r.looseT = t
				else
					-- (one that is only shown, in a scene: the whole of it, drawn back and struck)
					r.attackT = t
				end
				voice(m, "attack")
			end
		end
		r.atkVal = atk
	end
	r.seen = true
	local sp = m:GetAttribute("Special")
	if sp ~= r.spVal then
		if r.spVal ~= nil and sp ~= nil then
			voice(m, "roar", { volume = 1.2 })
		end
		r.spVal = sp
		r.specialT = t
		-- (what it wound up with its arms up, Casting or Charging, goes off now)
		if sp ~= nil then
			r.looseT = t
		end
	end
	local cast = m:GetAttribute("Casting")
	if cast ~= r.cast then
		r.cast = cast
		if cast and cast ~= "" then
			r.castT = t
		end
	end
	local charge = m:GetAttribute("Charging")
	if charge ~= r.charge then
		r.charge = charge
		if charge and charge ~= "" then
			r.chargeT = t
		end
	end
	r.burrowed = m:GetAttribute("Burrowed") == true
	-- (one a Gravecaller raised: it comes up out of the ground where it is set, server/HunterLive/Risen)
	local risenAt = m:GetAttribute("RisenAt")
	if risenAt ~= r.risenAt then
		r.risenAt = risenAt
		if risenAt then
			local ok, Raised = pcall(function()
				return require((script.Parent :: any).Raised) :: any
			end)
			if ok and Raised.mark then
				pcall(Raised.mark, m)
			end
		end
		if risenAt and workspace:GetServerTimeNow() - risenAt < 1.5 then
			r.burrowK = 1
		end
	end
	r.airborne = m:GetAttribute("Airborne") == true
	-- (so many studs deep in the floor: a pit, a weight on it, on its knees. Not r.sunk: that is the carnival's word
	-- for one that hides, yes or no, and a 0 there kept every other monster's feet from being set on the floor)
	r.deep = tonumber(m:GetAttribute("Sunk")) or 0
	r.disguised = m:GetAttribute("Disguised") == true
	r.aloft = m:GetAttribute("Aloft") == true -- (a launcher threw it up: Hunter/ComboStrings)
	r.shielding = m:GetAttribute("Guarding") == true or m:GetAttribute("Hardened") == true
	r.hot = m:GetAttribute("Enraged") == true or m:GetAttribute("Empowered") == true
	local hum = r.hum
	if hum then
		local hp = hum.Health
		if r.hp and hp < r.hp - 0.01 and hp > 0 then
			r.hurtT = t
			-- (feel) struck by a move, or by a blow: client/HitFeel says how its body answers
			if MonsterAnim.onHurt then
				pcall(MonsterAnim.onHurt, m, r, (r.hp - hp) / math.max(1, hum.MaxHealth))
			end
			-- (v-fx) struck: a white flash over it (a few at once: Roblox draws only so many Highlights)
			if (not r.flash or not r.flash.Parent) and flashing < 8 and not m:FindFirstChild("FxHitFlash") then
				flashing += 1
				task.delay(0.17, function()
					flashing -= 1
				end)
				pcall(function()
					local h = Instance.new("Highlight")
					h.Name = "HitFlash"
					h.FillColor = Color3.new(1, 1, 1)
					h.OutlineColor = Color3.new(1, 1, 1)
					h.FillTransparency = 0.7
					h.OutlineTransparency = 0.4
					h.DepthMode = Enum.HighlightDepthMode.Occluded
					h.Parent = m
					r.flash = h
					task.delay(0.09, function()
						pcall(function()
							h.FillTransparency, h.OutlineTransparency = 0.86, 0.7
						end)
					end)
					task.delay(0.16, function()
						pcall(h.Destroy, h)
					end)
				end)
			end
		end
		-- (a Gate's boss falls on camera: client/LastBlow has it, or it falls by itself in a moment)
		local waits = false
		if hp <= 0 and not r.deathT and m:GetAttribute("FilmedEnd") then
			local D = require(script.Parent.BossDance)
			r.endAt = r.endAt or t + 0.7
			waits = D.staged(m) ~= nil or m:GetAttribute("Fallen") == true or t < r.endAt
			-- (not a moment later than its set lets go: for a quarter of a second the whole boss stood there again)
			if m:GetAttribute("Fallen") == true and D.leaving(m) then
				MonsterAnim.fallen(m, r, t)
			end
		end
		if hp <= 0 and not r.deathT and not waits then
			r.deathT = t
			-- (v-fx) it comes apart in its own glow's colour
			local F = cfx()
			if F then
				local c = if r.light then r.light.Color else nil
				pcall(F.dissolve, m, c)
				if m:GetAttribute("Boss") and F.bossFall then
					local at = r.root.CFrame.Position
					pcall(F.bossFall, at, c, at.Y - r.root.Size.Y / 2 - r.hip, r.size * 1.6)
				end
			end
		end
		r.hp = hp
	end
	local said = m:GetAttribute("Flung")
	if said ~= r.flungSaid then
		r.flungSaid = said
		if type(said) == "string" and r.flungRead and (r.hp or 0) > 0 and not m:GetAttribute("Boss") then
			fling(r, said, t)
		end
	end
	r.flungRead = true -- (what was said before you saw it is over)
end

-- the pose this frame, layered: pose[name] = CFrame (multiplied as layers add to it)
local function layer(pose: { [string]: CFrame }, name: string, cf: CFrame)
	pose[name] = (pose[name] or IDENT) * cf
end

-- TAILS (client/TailMotion): each a chain of small springs that follows what the body does
local TAIL_KIND = {
	great_cats = "cat", wolves = "wolf", hounds = "wolf", lycans = "wolf", bears = "stub", boars = "stub", woolhorns = "stub",
	gloomhorns = "deer", centaurs = "wolf", goblins = "wolf", orcs = "wolf", demons = "fiend", vermin = "fiend", scorpions = "sting", shellbacks = "lizard",
}
local GAIT_TAIL = { flyer = "fly", spider = "sting", crawler = "sting", hexapod = "sting", hop = "fiend", centaur = "wolf" }
local Tails: any = nil
local function tails(r: any, pose: any, dt: number, moving: number, stride: number)
	if Tails == nil then
		local ok, m = pcall(function()
			return require(script.Parent:FindFirstChild("TailMotion") :: any)
		end)
		Tails = if ok then m else false
	end
	if not Tails then
		return
	end
	local T = r.tail
	if not T then
		local names = Tails.pieces(function(n: string): any
			return r.joints[n]
		end)
		T = Tails.new(#names, r.seed % 11, TAIL_KIND[r.family] or GAIT_TAIL[r.gait] or "lizard")
		T.names, T.s = names, { speed = 0, turn = 0, vy = 0, pitch = 0, stride = 0 }
		r.tail = T
	end
	local cf = r.root.CFrame
	local look, y = cf.LookVector, cf.Y
	local yaw = math.atan2(-look.X, -look.Z)
	local s = T.s
	if T.yaw and dt > 0 then
		local d = (yaw - T.yaw + math.pi) % (math.pi * 2) - math.pi
		local up = y - T.rootY
		-- (put somewhere else at once: that is no turn and no fall)
		s.turn = if math.abs(d) < 1.2 then d / dt else 0
		s.vy = if math.abs(up) < 6 then up / dt else 0
	end
	T.yaw, T.rootY = yaw, y
	s.speed, s.stride = moving, stride
	Tails.step(T, dt, s)
	for i, n in T.names do
		layer(pose, n, Tails.at(T, i))
	end
end

-- Fit the silhouette to the animated part. These decorations stay local and stream
-- out with their wearer. No hitboxes, extra animation tracks or per-frame CFrames.
local function crestFor(r,style)
    local joint=r.joints.Head or r.joints.Torso or r.joints.Body
    local host=joint and joint.Part1
    if not host or host:FindFirstChild("RaidCrest") then return end
    local size=host.Size
    local unit=math.clamp(math.min(size.X,size.Y*1.5),.55,6)
    local dark=Color3.fromRGB(39,32,52)
    local light=if style=="thorn" then Color3.fromRGB(168,235,150) elseif style=="cinder" then Color3.fromRGB(255,126,74) else Color3.fromRGB(162,173,255)
    local function plate(cf,scale,color,glow)
        local p=Instance.new(if glow then "Part" else "WedgePart")
        p.Name="RaidCrest"
        p.Massless=true
        p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=false,false,false,false
        p.Material=if glow then Enum.Material.Neon elseif style=="thorn" then Enum.Material.Wood else Enum.Material.Metal
        p.Color=color
        p.Size=scale*unit
        p.CFrame=host.CFrame*cf
        local weld=Instance.new("WeldConstraint")
        weld.Part0,weld.Part1=host,p
        weld.Parent=p
        p.Parent=host
    end
    for _,side in {-1,1} do
        local base=CFrame.new(side*size.X*.33,size.Y*.39,0)
        if style=="thorn" then
            local tine=base*rz(-side*.47)
            plate(tine*CFrame.new(0,unit*.3,0),Vector3.new(.15,.94,.26),Color3.fromRGB(98,77,55),false)
            plate(tine*CFrame.new(-side*unit*.09,unit*.4,0)*rz(side*.9),Vector3.new(.11,.5,.15),dark,false)
            plate(tine*CFrame.new(0,unit*.66,unit*.07),Vector3.new(.09,.17,.1),light,true)
        else
            local blade=base*rz(-side*(if style=="cinder" then .82 else .24))*rx(.24)
            plate(blade*CFrame.new(0,unit*.18,0),Vector3.new(.26,.78,.56),dark,false)
            plate(blade*CFrame.new(0,unit*.19,.282*unit),Vector3.new(.12,.58,.04),light,true)
        end
    end
end
local function animate(r: any, dt: number, t: number)
    if not r.crest and t>=(r.checkCrest or 0) then
        r.checkCrest=t+1
        local style=r.model:GetAttribute("RaidCrest")
        if style then r.crest=true crestFor(r,style) end
    end
	readState(r, t)
	-- (a hit-stop: it holds its pose for a few frames)
	if r.holdUntil and os.clock() < r.holdUntil then
        r.lastPos=r.root.CFrame.Position
		-- (feel) held on the blow: jolted the way it was struck at once, trembling there, and every
		-- move of its own waits for it
		if not r.heldTop then
			r.heldTop = {}
			for i, jt in r.top do
				r.heldTop[i] = jt.Transform
			end
		end
		if r.struckT and not r.deathT then
			local w = (r.struckW or 1) * (r.struckK or 1)
			local l = r.struckDir or Vector3.new(0, 0, 1)
			local big = math.min(2.5, r.size)
			local out = (0.12 + w * 0.13) * big
			local shiver = math.sin(t * 118) * (0.015 + w * 0.022) * big
			local tip = CFrame.fromAxisAngle(Vector3.new(l.Z, 0, -l.X), 0.05 + w * 0.05)
			for i, jt in r.top do
				jt.Transform = pos(l.X * out - l.Z * shiver, 0, l.Z * out + l.X * shiver) * tip * r.heldTop[i]
			end
			r.struckT = t - 0.15 * (0.3 + 0.05 * w)
		end
		if r.fling then
			r.fling.at += dt
		end
		for _, f in { "hurtT", "struckAt", "attackT", "castT", "chargeT", "specialT", "looseT" } do
			if type(r[f]) == "number" then
				r[f] += dt
			end
		end
		return
	end
	r.heldTop = nil
	local j = r.joints
	local s = r.size
	local gait = r.gait
	-- speed from how far the root moved since last frame (works however the server moves it)
	local p0 = r.root.CFrame.Position
	local last = r.lastPos or p0
	r.lastPos = p0
	local delta=Vector3.new(p0.X-last.X,0,p0.Z-last.Z)
    local step=delta.Magnitude
    -- Resolve lateral motion in the rig's own frame so a flank reads as a side step.
    local lateral,forward=0,1
    if step>.005 and step<math.max(6,dt*80) then
        local relative=r.root.CFrame:VectorToObjectSpace(delta.Unit)
        lateral,forward=relative.X,-relative.Z
    elseif step<=.005 then
        lateral,forward=r.lateral or 0,r.forward or 1
    end
    local blend=1-math.exp(-dt*14)
    r.lateral=(r.lateral or 0)+(lateral-(r.lateral or 0))*blend
    r.forward=(r.forward or 1)+(forward-(r.forward or 1))*blend
	local inst = if dt > 0 and step<math.max(6,dt*80) then step / dt else 0
	r.speed = (r.speed or 0) + (math.min(inst, 60) - (r.speed or 0)) * (1-math.exp(-dt*9))
	local speed = r.speed
	local moving = math.clamp(speed / (5 + math.sqrt(s)*1.65), 0, 1)
	-- A FILMED SCENE HAS IT (client/BossSet): whatever it was in the middle of (a step, a blow drawn back, a cast, a
	-- marked blow on its way) comes to rest as the scene takes its joints, and may go on once it lets go. It went on
	-- underneath: its arms were the scene's and the blow's at once, and its legs walked on the spot
	local filming = false
	if r.model:GetAttribute("Boss") or r.model:GetAttribute("Staged") then
		filming = not require(script.Parent.BossDance).leaving(r.model)
	end
	r.calm = math.clamp((r.calm or 0) + (if filming then dt / 0.16 else -dt / 0.3), 0, 1)
	local free = 1 - r.calm
	moving *= free
	local heavy = gait == "stomp" or gait == "golem"
	local cadence = math.clamp(speed*math.pi/((if heavy then 4.3 else 3.35)*math.sqrt(math.max(.5,s))),0,14)
	if r.charge and r.charge ~= "" and r.charge ~= "blow" then
		cadence *= 1.5
	end
	r.phase += math.min(dt,.08)*cadence
	local p = r.phase
	local pose: { [string]: CFrame } = {}
	local breathe = math.sin(t * 1.7 + r.seed) * 0.035

	-- the attack, if one is playing
	local atkStyle = r.atk
	local aDur = if heavy then 0.75 else 0.55
	local a = (t - r.attackT) / aDur
	local wind, strike = 0, 0
	local drawing = r.charge == "blow"
	if drawing then
		-- (drawn back over its own time, further and trembling as it is about to come)
		local k = math.clamp((t - r.chargeT) / math.max(0.15, (r.model:GetAttribute("BlowTime") or 0.45) * 0.82), 0, 1)
		a = 0.42 * k
		wind = ease(k) * (1 + 0.03 * k * k) + (if k >= 1 then math.sin(t * 46) * 0.025 else 0)
	elseif t - (r.looseT or -99) < aDur * 0.56 then
		a = 0.45 + (t - r.looseT) / aDur
		wind, strike = blow(math.min(a, 0.999))
		-- (the blow lands harder than it is drawn, and settles)
		strike *= 1 + 0.25 * math.sin(math.clamp((a - 0.5) / 0.3, 0, 1) * math.pi)
	elseif a >= 0 and a < 1 then
		wind, strike = blow(a)
	end
	wind *= free
	strike *= free
	local casting = r.cast ~= nil and r.cast ~= ""
	local charging = r.charge ~= nil and r.charge ~= "" and not drawing
	local castK = if casting then ease((t - r.castT) / 0.35) * (if r.cast == "roar" then 1 else free) else 0
	-- (what ends without a blow to let it go comes down, it isn't dropped: a roar's arms were up in one frame and at
	-- its sides in the next, in the middle of its own change of phase)
	if not casting and castK < (r.castWas or 0) and t - (r.looseT or -99) > 0.1 and strike <= 0 then
		castK = math.max(castK, r.castWas - dt / 0.3)
	end
	r.castWas = castK
	local chargeK = if charging then ease((t - r.chargeT) / 0.3) * free else 0
	if r.lava and Kettle.acts(r) then
		castK, chargeK = 0, 0
	end

	-- ── locomotion ──
	if gait == "biped" or gait == "stomp" or gait == "golem" or gait == "centaur" then
		local amp = (if gait == "golem" then 0.38 elseif gait == "stomp" then 0.5 else 0.72) * moving
		local legs = math.sin(p) * amp
		if gait == "centaur" then
			-- (four legs in a trot, and the rider-half above)
			for k, jt in r.legsR do
				local diag = if k % 2 == 0 then 0 else math.pi
				pose["LegR" .. k] = rx(math.sin(p + diag) * 0.7 * moving + 0.02)
				local l = r.legsL[k]
				if l then
					pose["LegL" .. k] = rx(math.sin(p + diag + math.pi) * 0.7 * moving + 0.02)
				end
			end
			layer(pose, "Body", pos(0, math.abs(math.sin(p)) * 0.12 * s * moving, 0) * rx(breathe * 0.5))
			-- (a rider's mount: its own head and jaw)
			layer(pose, "HeadM", rx(math.sin(p * 2) * 0.06 * moving) * ry((1 - moving) * math.sin(t * 0.5 + r.seed) * 0.3))
			layer(pose, "JawM", rx((math.sin(t * 9) * 0.5 + 0.5) * 0.18 * moving))
		else
			local lift=.21*math.min(s,3)*moving
            local strafe=legs*r.lateral*.74
            local reach=legs*r.forward
            layer(pose,"LegR",pos(0,math.max(0,math.cos(p))*lift,0)*rx(reach)*rz(strafe))
            layer(pose,"LegL",pos(0,math.max(0,-math.cos(p))*lift,0)*rx(-reach)*rz(-strafe))
            legs=reach
		end
		local bob = math.abs(math.cos(p)) * (if gait == "stomp" then 0.16 else 0.08) * s * moving
		local sway = math.sin(p) * (if gait == "stomp" then 0.07 else 0.04) * moving
		layer(pose, "Torso", pos(0, bob, 0) * ry(-sway * 1.5) * rz(sway-r.lateral*moving*.105) * rx(breathe))
		layer(pose, "Head", ry(sway * 1.2 + (1 - moving) * math.sin(t * 0.4 + r.seed) * 0.22) * rx(-breathe * 0.6))
		-- arms swing against the legs (an archer keeps the bow up, a caster the staff ready)
		local armAmp = if gait == "golem" then 0.55 elseif gait == "stomp" then 0.75 else 0.8
		local idleArm = math.sin(t * 1.6 + r.seed) * 0.05
		if atkStyle == "shoot" then
			layer(pose, "ArmL", rx(1.35 + idleArm * 0.5) * rz(0.15))
			layer(pose, "ArmR", rx(0.9 - legs * 0.2))
		else
			layer(pose, "ArmR", rx(-legs * armAmp + idleArm + (if atkStyle == "cast" then 0.25 else 0)) * rz(if gait == "stomp" then 0.06 else 0))
			layer(pose, "ArmL", rx(legs * armAmp + idleArm) * rz(if gait == "stomp" then -0.06 else 0))
		end
		layer(pose, "ArmR2", rx(-legs * 0.5 + 0.4))
		layer(pose, "ArmL2", rx(legs * 0.5 + 0.4))
		local flap = math.sin(t * 1.4 + r.seed) * 0.08
		layer(pose, "WingR", rz(0.25 + flap) * ry(0.2))
		layer(pose, "WingL", rz(-0.25 - flap) * ry(-0.2))
	elseif gait == "quad" then
		local amp = 0.75 * moving + 0.02
		for k, jt in r.legsR do
			local diag = if k % 2 == 0 then 0 else math.pi
			pose["LegR" .. k] = rx(math.sin(p + diag) * amp)
			local l = r.legsL[k]
			if l then
				pose["LegL" .. k] = rx(math.sin(p + diag + math.pi) * amp)
			end
		end
		layer(pose, "Body", pos(0, math.abs(math.sin(p)) * 0.1 * s * moving, 0) * rx(math.sin(p * 2) * 0.03 * moving + breathe * 0.5))
		local look = (1 - moving) * math.sin(t * 0.5 + r.seed) * 0.3
		layer(pose, "Head", rx(math.sin(p * 2) * 0.06 * moving) * ry(look))
		layer(pose, "Head2", ry(look * 0.7 + 0.1 * math.sin(t * 0.8)))
		layer(pose, "Head3", ry(-look * 0.7 - 0.1 * math.sin(t * 0.7)))
		local pant = (math.sin(t * 9) * 0.5 + 0.5) * 0.18 * moving
		layer(pose, "Jaw", rx(pant))
		layer(pose, "Jaw2", rx(pant))
		layer(pose, "Jaw3", rx(pant))
		local flap = math.sin(t * 1.3 + r.seed) * 0.1
		layer(pose, "WingR", rz(0.35 + flap))
		layer(pose, "WingL", rz(-0.35 - flap))
	elseif gait == "crawler" or gait == "hexapod" or gait == "spider" then
		local amp = (if gait == "spider" then 0.42 else 0.36) * moving + 0.02
		local w = p * (if gait == "spider" then 1.3 else 1.5)
		for k, jt in r.legsR do
			-- (tripods: right 1 and 3 with left 2; spiders in alternating fours)
			local off = if (k % 2 == 1) then 0 else math.pi
			local ph = w + off
			local o = r.splay[k] or 0
			pose["LegR" .. k] = ry(math.cos(ph) * amp * o) * rz(math.max(0, math.sin(ph)) * amp * 0.9) * rx(math.cos(ph) * amp * (1 - o))
			local l = r.legsL[k]
			if l then
				local phl = w + off + math.pi
				pose["LegL" .. k] = ry(-math.cos(phl) * amp * o) * rz(-math.max(0, math.sin(phl)) * amp * 0.9) * rx(math.cos(phl) * amp * (1 - o))
			end
		end
		layer(pose, "Body", pos(0, math.abs(math.sin(w)) * 0.05 * s * moving, 0) * rx(breathe * 0.4))
		layer(pose, "Abdomen", rx(math.sin(t * 1.5 + r.seed) * 0.05) * ry(math.sin(w) * 0.05 * moving))
		local work = math.sin(t * 6 + r.seed) * 0.12
		layer(pose, "MandR", ry(-work))
		layer(pose, "MandL", ry(work))
		layer(pose, "AntR", rx(math.sin(t * 3.1 + r.seed) * 0.2) * rz(math.sin(t * 2.3) * 0.15))
		layer(pose, "AntL", rx(math.sin(t * 2.7 + r.seed + 1) * 0.2) * rz(-math.sin(t * 2.1) * 0.15))
		layer(pose, "Head", ry(math.sin(t * 0.9 + r.seed) * 0.15 * (1 - moving)))
		layer(pose, "ArmR", rx(math.sin(t * 1.3 + r.seed) * 0.08))
		layer(pose, "ArmL", rx(math.sin(t * 1.3 + r.seed + 0.5) * 0.08))
	elseif gait == "slither" or gait == "serpent" then
		local speedW = 2.2 + moving * 2.8
		for k = 1, 12 do
			local key = "Seg" .. k
			if not j[key] then
				break
			end
			layer(pose, key, ry(math.sin(t * speedW - k * 0.75 + r.seed) * (0.14 + moving * 0.12)) * rx(math.sin(t * 1.1 - k * 0.5) * 0.03))
		end
		layer(pose, "Neck", ry(math.sin(t * 1.2 + r.seed) * 0.12) * rx(math.sin(t * 0.9) * 0.06 + breathe))
		layer(pose, "Head", ry(-math.sin(t * 1.2 + r.seed) * 0.1) * rx(math.sin(t * 1.6) * 0.05))
		layer(pose, "Jaw", rx(math.max(0, math.sin(t * 0.7 + r.seed)) * 0.15))
		layer(pose, "Torso", rz(math.sin(t * 1.4 + r.seed) * 0.05) * rx(breathe))
		layer(pose, "ArmR", rx(math.sin(p) * 0.35 * moving + 0.1))
		layer(pose, "ArmL", rx(-math.sin(p) * 0.35 * moving + 0.1))
		layer(pose, "ArmR2", rx(-math.sin(p) * 0.3 * moving + 0.4))
		layer(pose, "ArmL2", rx(math.sin(p) * 0.3 * moving + 0.4))
		layer(pose, "MandR", ry(-math.sin(t * 6) * 0.15))
		layer(pose, "MandL", ry(math.sin(t * 6) * 0.15))
		layer(pose, "AntR", rx(math.sin(t * 3) * 0.2))
		layer(pose, "AntL", rx(math.sin(t * 2.6 + 1) * 0.2))
	elseif gait == "swim" then
		for k = 1, 6 do
			local key = "Seg" .. k
			if not j[key] then
				break
			end
			layer(pose, key, rx(math.sin(t * (2.4 + moving * 2) - k * 0.8 + r.seed) * 0.2))
		end
		layer(pose, "Torso", pos(0, math.sin(t * 1.6 + r.seed) * 0.12 * s, 0) * rx(-0.1 * moving + breathe))
		layer(pose, "ArmR", rx(math.sin(t * 1.8) * 0.2 + 0.15))
		layer(pose, "ArmL", rx(-math.sin(t * 1.8) * 0.2 + 0.15))
		layer(pose, "Head", ry(math.sin(t * 0.6 + r.seed) * 0.25))
	elseif gait == "flyer" then
		local insect = r.family == "ants"
		local freq = if insect then 28 else 5 + moving * 4
		local beat = math.sin(t * freq + r.phase * 0.1)
		local amp = if insect then 0.35 else 0.72
		if r.airborne then
			beat, amp = 0.6, 0.9 -- (swept back in a dive)
		end
		layer(pose, "WingR", rz(beat * amp) * ry(if r.airborne then 0.6 else 0))
		layer(pose, "WingL", rz(-beat * amp) * ry(if r.airborne then -0.6 else 0))
		local bob = -beat * 0.12 * s * (if insect then 0.2 else 1)
		layer(pose, "Body", pos(0, bob, 0) * rx(0.15 * moving))
		layer(pose, "Torso", pos(0, bob, 0) * rx(-0.25 * moving))
		layer(pose, "Head", rx(-0.1 * moving) * ry(math.sin(t * 0.9 + r.seed) * 0.2))
		layer(pose, "LegR", rx(0.5 + (if r.airborne then -0.6 else 0)))
		layer(pose, "LegL", rx(0.5 + (if r.airborne then -0.6 else 0)))
		for k, jt in r.legsR do
			pose["LegR" .. k] = rz(0.3) * rx(math.sin(t * 2 + k) * 0.1)
			local l = r.legsL[k]
			if l then
				pose["LegL" .. k] = rz(-0.3) * rx(math.sin(t * 2 + k + 1) * 0.1)
			end
		end
		layer(pose, "AntR", rx(math.sin(t * 3) * 0.15))
		layer(pose, "AntL", rx(math.sin(t * 3.2) * 0.15))
		layer(pose, "Jaw", rx(math.max(0, math.sin(t * 0.8)) * 0.15))
	elseif gait == "float" then
		local drift = math.sin(t * 1.3 + r.phase * 0.1)
		layer(pose, "Torso", pos(0, math.sin(t * 1.1 + r.seed) * 0.15 * s, 0) * rz(math.sin(t * 0.8) * 0.03) * rx(-0.12 * moving))
		layer(pose, "ArmR", rx(-0.35 + drift * 0.18) * rz(0.12))
		layer(pose, "ArmL", rx(-0.35 - drift * 0.18) * rz(-0.12))
		layer(pose, "Head", ry(math.sin(t * 0.5 + r.seed) * 0.2) * rx(-breathe))
	elseif gait == "blob" then
		local wob = math.sin(t * (3 + moving * 5) + r.seed)
		layer(pose, "Body", pos(0, wob * 0.12 * s, 0) * rz(wob * 0.06) * rx(math.cos(t * 2.3) * 0.05))
		layer(pose, "Nucleus", pos(math.sin(t * 1.7) * 0.25, math.sin(t * (3 + moving * 4) + r.phase) * 0.3, math.cos(t * 1.3) * 0.25) * ry(t * 1.5))
	elseif gait == "orbit" then
		local spin = t * (1.4 + (if casting then 3 else 0)) + r.seed
		for k = 1, 8 do
			local key = "Orb" .. k
			if not j[key] then
				break
			end
			layer(pose, key, ry(spin) * pos(0, math.sin(t * 2 + k) * 0.2 * s, 0))
		end
		layer(pose, "Torso", pos(0, math.sin(t * 1.5 + r.seed) * 0.12 * s, 0) * ry(math.sin(t * 0.7) * 0.15))
		layer(pose, "ArmR", pos(0, math.sin(t * 1.9 + 1) * 0.15 * s, 0))
		layer(pose, "ArmL", pos(0, math.sin(t * 1.9) * 0.15 * s, 0))
	elseif gait == "hop" then
		-- a hop every stride while it moves; still otherwise
		local hop = math.max(0, math.sin(p * 0.75)) * moving
		layer(pose, "Body", pos(0, hop * 0.9 * s, 0) * rx(-hop * 0.25 + breathe))
		layer(pose, "Torso", pos(0, hop * 0.6 * s, 0) * rx(breathe))
		layer(pose, "LegR", rx(hop * 0.9 - 0.1 * moving))
		layer(pose, "LegL", rx(hop * 0.9 - 0.1 * moving))
		layer(pose, "LegR1", rz(hop * 0.4))
		layer(pose, "LegL1", rz(-hop * 0.4))
		layer(pose, "ArmR", rx(-hop * 0.6))
		layer(pose, "ArmL", rx(-hop * 0.6))
		layer(pose, "Head", ry(math.sin(t * 0.8 + r.seed) * 0.2 * (1 - moving)))
		layer(pose, "Jaw", rx(math.max(0, math.sin(t * 1.3 + r.seed)) * 0.08))
		layer(pose, "AntR", rx(math.sin(t * 3) * 0.2))
		layer(pose, "AntL", rx(math.sin(t * 3.3) * 0.2))
		layer(pose, "WingR", rz(math.sin(t * 14) * 0.4))
		layer(pose, "WingL", rz(-math.sin(t * 14) * 0.4))
		-- a mimic's lid: shut while it waits, chattering as it comes
		if r.disguised then
			layer(pose, "Lid", IDENT)
		else
			layer(pose, "Lid", rx(0.45 + math.max(0, math.sin(t * 7)) * 0.35 * (0.4 + moving)))
		end
		for k = 1, 2 do
			layer(pose, "LegR" .. k, rx(math.sin(p * 2 + k) * 0.4 * moving))
			layer(pose, "LegL" .. k, rx(-math.sin(p * 2 + k) * 0.4 * moving))
		end
	elseif gait == "tentacled" then
		for k = 1, 10 do
			local key = "Tent" .. k
			if not j[key] then
				break
			end
			local w = math.sin(t * (1.6 + moving * 2) + k * 1.3 + r.seed)
			layer(pose, key, rx(w * 0.25) * rz(math.cos(t * 1.2 + k) * 0.12))
			layer(pose, key .. "b", rx(w * 0.4))
		end
		layer(pose, "Body", pos(0, math.sin(t * 1.4 + r.seed) * 0.1 * s, 0) * rz(math.sin(t * 0.9) * 0.04))
		layer(pose, "Head", ry(math.sin(t * 0.7 + r.seed) * 0.3) * rx(math.sin(t * 1.1) * 0.08))
	end

	if j.Tail and gait ~= "swim" then
		tails(r, pose, dt, moving, p)
	end

	-- ── an attack (its own move by style) ──
	local Mv = if r.model:GetAttribute("MonsterDesign") ~= nil then moves() else nil
	local ownBlow = Mv ~= nil and (wind > 0 or strike > 0) and Mv.attack(r, pose, layer, atkStyle, wind, strike)
	if (wind > 0 or strike > 0) and not ownBlow then
		local st = atkStyle
        if r.look or heavy then
            local turn=if st=="slam" then 0 else .19*wind-.26*strike
            local load=math.clamp(wind,0,1)
            layer(pose,"Body",pos(0,(-.14*load+.06*strike)*s,-.11*strike*s)*ry(turn))
            layer(pose,"Head",ry(-turn*.76)*rx(.12*load-.09*strike))
            layer(pose,"LegL",rx(-.13*load+.16*strike))
            layer(pose,"LegR",rx(.17*load-.12*strike))
        end
		if st == "swing" then
			local arm = rx(wind * 2.5 - strike * 0.6 + strike * 0.2)
			layer(pose, "ArmR", arm)
			layer(pose, "ArmR2", arm)
			layer(pose, "Torso", ry(wind * 0.25 - strike * 0.35) * rx(-strike * 0.15))
			if j.ArmL and not j.ArmL2 then
				layer(pose, "ArmL", rx(wind * 0.6))
			end
		elseif st == "slam" then
			layer(pose, "ArmR", rx(wind * 2.5 - strike * 0.4))
			layer(pose, "ArmL", rx(wind * 2.5 - strike * 0.4))
			layer(pose, "Torso", rx(wind * 0.15 - strike * 0.35))
			layer(pose, "Body", pos(0, (wind * 0.3 - strike * 0.25) * s, 0))
		elseif st == "claw" then
			local first = a < 0.5
			layer(pose, "ArmR", rx(wind * 2.0 + (if first then -strike * 0.5 else 0)) * rz(wind * 0.4))
			layer(pose, "ArmL", rx((if first then 0 else strike * 1.6) + wind * 0.6) * rz(-strike * 0.4))
			layer(pose, "Torso", ry(-strike * 0.25) * rx(-strike * 0.2))
			layer(pose, "Body", rx(-strike * 0.12))
			layer(pose, "Head", rx(wind * 0.2))
		elseif st == "bite" or st == "peck" or st == "horn" then
			local lunge = strike * 0.55 * s
			local down = if st == "horn" then strike * 0.35 + wind * 0.3 else strike * 0.15
			layer(pose, "Head", pos(0, 0, -lunge) * rx(-down + wind * 0.25))
			layer(pose, "Head2", pos(0, 0, -lunge) * rx(-down))
			layer(pose, "Head3", pos(0, 0, -lunge) * rx(-down))
			layer(pose, "Neck", rx(-strike * 0.25 + wind * 0.2))
			local open = if st == "bite" then wind * 0.7 + strike * 0.1 else 0
			layer(pose, "Jaw", rx(open))
			layer(pose, "Jaw2", rx(open))
			layer(pose, "Jaw3", rx(open))
			layer(pose, "Lid", rx(open * 1.2))
			layer(pose, "Body", pos(0, 0, -strike * 0.3 * s) * rx(-strike * 0.08))
			layer(pose, "Torso", rx(-strike * 0.3 + wind * 0.1))
			layer(pose, "MandR", ry(wind * 0.6 - strike * 0.3))
			layer(pose, "MandL", ry(-wind * 0.6 + strike * 0.3))
		elseif st == "lunge" then
			layer(pose, "ArmR", rx(wind * 1.6 - strike * 0.4))
			layer(pose, "ArmL", rx(wind * 1.6 - strike * 0.4))
			for k = 1, 1 do
				local lr, ll = r.legsR[k], r.legsL[k]
				if lr and ll then
					layer(pose, "LegR1", rz(wind * 0.9 - strike * 0.3))
					layer(pose, "LegL1", rz(-wind * 0.9 + strike * 0.3))
				end
			end
			layer(pose, "Body", pos(0, wind * 0.15 * s, -strike * 0.4 * s) * rx(wind * 0.2 - strike * 0.2))
			layer(pose, "Torso", rx(wind * 0.2 - strike * 0.4))
			layer(pose, "MandR", ry(wind * 0.5))
			layer(pose, "MandL", ry(-wind * 0.5))
		elseif st == "shoot" then
			layer(pose, "ArmL", rx(0.25))
			layer(pose, "ArmR", rx(0.45 * wind) * pos(0, 0, wind * 0.35 * s))
			layer(pose, "Torso", ry(wind * 0.25))
			layer(pose, "Head", rx(-strike * 0.15))
			if not j.ArmR then
				-- (it spits: the whole body rears back and throws itself forward behind it)
				layer(pose, "Body", pos(0, (wind * 0.12 - strike * 0.06) * s, (wind * 0.22 - strike * 0.36) * s) * rx(wind * 0.26 - strike * 0.3))
				layer(pose, "Head", rx(wind * 0.35 - strike * 0.4))
			end
		elseif st == "cast" then
			layer(pose, "ArmR", rx(wind * 1.4 + strike * 1.6))
			layer(pose, "ArmL", rx(wind * 1.4 + strike * 1.6))
			layer(pose, "Torso", rx(wind * 0.12 - strike * 0.2))
			layer(pose, "Head", rx(wind * 0.2))
			layer(pose, "Body", pos(0, wind * 0.3 * s, 0))
		elseif st == "sting" then
			for k = 1, 6 do
				layer(pose, if k == 1 then "Tail" else "Tail" .. k, rx(-wind * 0.18 + strike * 0.32))
			end
			layer(pose, "ArmR", rx(wind * 0.4))
			layer(pose, "ArmL", rx(wind * 0.4))
			layer(pose, "Body", pos(0, 0, (wind * 0.18 - strike * 0.42) * s) * rx(wind * 0.14 - strike * 0.24))
		elseif st == "whip" then
			for k = 1, 10 do
				layer(pose, "Tent" .. k, rx(wind * 0.7 - strike * 1.1))
				layer(pose, "Tent" .. k .. "b", rx(-strike * 0.8))
			end
			layer(pose, "ArmR", rx(wind * 2.2 - strike * 0.8))
			layer(pose, "ArmL", rx(wind * 1.0 + strike * 1.4))
			layer(pose, "Torso", rx(-strike * 0.2))
		end
	end

	-- ── a wind-up (Casting / Charging) ──
	if castK > 0 then
		local tremble = math.sin(t * 31) * 0.04
		if gait == "quad" or gait == "serpent" or gait == "slither" or gait == "flyer" then
			-- (a breath, a spit, a gaze: the head comes up, the jaw opens)
			layer(pose, "Head", rx(0.35 * castK + tremble))
			layer(pose, "Neck", rx(0.2 * castK))
			layer(pose, "Jaw", rx(0.8 * castK))
			layer(pose, "Jaw2", rx(0.8 * castK))
			layer(pose, "Jaw3", rx(0.8 * castK))
		end
		if atkStyle == "shoot" then
			layer(pose, "ArmR", pos(0, 0, 0.35 * s * castK) * rx(0.5 * castK))
			layer(pose, "ArmL", rx(0.25 * castK))
		else
			layer(pose, "ArmR", rx(2.0 * castK + tremble) * rz(-0.25 * castK))
			layer(pose, "ArmL", rx(2.0 * castK - tremble) * rz(0.25 * castK))
		end
		layer(pose, "Torso", rx(0.08 * castK))
		layer(pose, "Head", rx(0.15 * castK))
		for k = 1, 10 do
			layer(pose, "Tent" .. k, rx(-0.4 * castK))
		end
	end
	if chargeK > 0 then
		local lean = 0.32 * chargeK
		layer(pose, "Torso", rx(-lean))
		layer(pose, "Body", rx(-lean * 0.4) * pos(0, -0.12 * s * chargeK, 0))
		layer(pose, "Head", rx(-lean * 0.6))
		layer(pose, "ArmR", rx(-0.6 * chargeK))
		layer(pose, "ArmL", rx(-0.6 * chargeK))
		layer(pose, "Neck", rx(-lean * 0.5))
		for k = 1, 6 do
			layer(pose, if k == 1 then "Tail" else "Tail" .. k, rx(-0.25 * chargeK))
		end
	end
	-- ── a flinch when it's hurt ──
	local hurt = t - r.hurtT
	-- (v-flash) a blow you land snaps it back harder the heavier it was, and longer
	local hw = if r.struckT and t - r.struckT < 0.45 then 1 + (r.struckW or 1) * (r.struckK or 1) * 0.55 + (r.struckBend or 0) * 0.7 else 1
	local hurtDur = 0.24 + 0.06 * hw
	if hurt >= 0 and hurt < hurtDur then
		local e = hurt / hurtDur
		-- (snapped back at once, eased home)
		local k = (if e < 0.18 then e / 0.18 else 1 - ease((e - 0.18) / 0.82)) * hw
		-- (feel) the way the blow went, in its own frame: bent back from the front, folded forward from
		-- behind, over to the side from a flank
		local fz, fx = 1, -0.3
		local l = r.struckDir
		if l and r.struckAt and math.abs(r.struckAt - r.hurtT) < 0.3 then
			fz, fx = l.Z, -l.X
			if math.abs(fz) > 0.8 then
				fx -= 0.3
			end
		end
		if Mv and Mv.hurt(r, pose, layer, k) then
			-- (its family's own way to be hurt, with a little of the way the blow went)
			layer(pose, "Body", rx(0.08 * k * fz) * rz(0.12 * k * fx))
			layer(pose, "Torso", rx(0.08 * k * fz) * rz(0.12 * k * fx))
		else
		layer(pose, "Torso", rx(0.26 * k * fz) * rz(0.26 * k * fx))
		layer(pose, "Body", rx(0.14 * k * fz) * rz(0.1 * k * fx) * pos(-0.18 * s * k * fx, 0, 0.18 * s * k * fz))
		layer(pose, "Head", rx(0.34 * k * fz) * rz(0.34 * k * fx))
		layer(pose, "Neck", rx(0.14 * k * fz) * rz(0.12 * k * fx))
		layer(pose, "ArmR", rz(0.36 * k) * rx(-0.2 * k))
		layer(pose, "ArmL", rz(-0.36 * k) * rx(-0.2 * k))
		end
	end
	-- (strings) hung in the air: back arched, head and limbs thrown loose. And braced behind a guard:
	-- arms crossed high, head down. Both ease in and out, never snapping
	local rate = 1 - math.exp(-dt * 16)
	r.aloftK = (r.aloftK or 0) + ((if r.aloft then 1 else 0) - (r.aloftK or 0)) * rate
	r.braceK = (r.braceK or 0) + ((if r.shielding and not r.aloft then 1 else 0) - (r.braceK or 0)) * rate
	if r.aloftK > 0.02 then
		local k, wob = r.aloftK, math.sin(t * 9) * 0.12 * r.aloftK
		layer(pose, "Body", rx(0.42 * k) * rz(wob))
		layer(pose, "Torso", rx(0.3 * k) * ry(wob))
		layer(pose, "Head", rx(0.5 * k))
		layer(pose, "ArmR", rz(0.9 * k + wob) * rx(-0.5 * k))
		layer(pose, "ArmL", rz(-0.9 * k + wob) * rx(-0.5 * k))
		layer(pose, "LegR", rx(0.6 * k + wob))
		layer(pose, "LegL", rx(0.3 * k - wob))
		layer(pose, "Tail", rx(-0.5 * k))
	end
	if r.braceK > 0.02 then
		local k = r.braceK
		layer(pose, "Body", rx(-0.12 * k) * pos(0, -0.12 * s * k, 0))
		layer(pose, "Torso", rx(-0.16 * k))
		layer(pose, "Head", rx(-0.24 * k))
		layer(pose, "ArmR", rx(-1.25 * k) * rz(-0.5 * k))
		layer(pose, "ArmL", rx(-1.25 * k) * rz(0.5 * k))
	end
	if r.disguised then
		pose = { Lid = IDENT }
	end

    if r.model:GetAttribute("Boss") then
        require(script.Parent.BossDance).motion(r.model,pose,layer,Workspace:GetServerTimeNow())
        local impact=r.model:GetAttribute("BossImpact")
        if impact and free>.01 and r.model:GetAttribute("BossMotion")~="overture" then
            local age=Workspace:GetServerTimeNow()-impact
            local duration=math.max(.1,r.model:GetAttribute("BossWind") or 1)
            if age>=-duration and age<.68 then
                local move=r.model:GetAttribute("BossMotion")
                local load=math.sin(math.clamp((age+duration)/(duration*.84),0,1)*math.pi*.5)*(1-math.clamp((age+.16)/.19,0,1))*free
                local hit=math.sin(math.clamp((age+.16)/.84,0,1)^.48*math.pi)*free
                local twist=move=="talons" or move=="sweep" or move=="spin"
                local cast=move=="prism" or move=="light" or move=="eclipse" or move=="summon"
                local torque=if twist then -.78*load+1.04*hit else .13*load-.19*hit
                local dip=if cast then .13*load-.05*hit else -.23*load+.1*hit
                layer(pose,"Body",pos(0,dip*s,-hit*.23*s)*ry(torque*.55)*rx(.13*load-.22*hit))
                layer(pose,"Torso",ry(torque*.6)*rx(.18*load-.32*hit))
                layer(pose,"Head",ry(-torque*.72)*rx(.28*load-.24*hit))
                layer(pose,"Jaw",rx(.68*hit))
                layer(pose,"Neck",rx(.19*load-.26*hit))
                for _,side in {-1,1} do
                    local k=if side==1 then "R" else "L"
                    local lift=if twist then (if side==1 then 1.6*load else .94*hit) elseif cast then 1.3*load+hit else 2.15*load-.52*hit
                    layer(pose,"Arm"..k,rx(lift)*rz(side*(if cast then 1.02*load-.23*hit else .31*load)))
                    layer(pose,"Leg"..k,rx(side*(.29*load-.24*hit)))
                    layer(pose,"Wing"..k,rz(side*(.52*load-.36*hit)))
                end
            end
        end
    end
    -- ── a boss's own look (Hunter/BossLooks): what goes round it turns, its own wings beat ──
	if r.look then
		for k = 1, 8 do
			if j["Spin" .. k] then
				pose["Spin" .. k] = ry(t * (0.9 + k * 0.17) * (if k % 2 == 0 then -1 else 1) + r.seed)
			end
		end
		if j.LookWingR or j.LookWingL then
			local flap = math.sin(t * 2.2 + r.seed) * 0.25
			pose.LookWingR = rz(flap)
			pose.LookWingL = rz(-flap)
		end
	end

	-- ── the newer families' moving pieces (Hunter/MonsterKinBodies) ──
	if r.extra and not r.disguised then
		local busy = if casting or charging then 1 else 0
		for k = 1, 6 do
			-- (shards, rings, ribbons going round: faster when it casts or charges)
			if j["Whirl" .. k] then
				local dir = if k % 2 == 0 then -1 else 1
				r["whirl" .. k] = (r["whirl" .. k] or r.seed * k) + dt * dir * (1.1 + k * 0.25 + busy * 2.2 + strike * 3)
				pose["Whirl" .. k] = ry(r["whirl" .. k]) * rz(math.sin(t * 0.8 + k) * 0.06)
			end
		end
		for k = 1, 4 do
			-- (a gimbal ring: rolling over and over, wobbling)
			if j["Tumble" .. k] then
				r["tumble" .. k] = (r["tumble" .. k] or r.seed) + dt * (0.6 + k * 0.3 + busy * 1.5) * (if k % 2 == 0 then -1 else 1)
				pose["Tumble" .. k] = rx(r["tumble" .. k]) * rz(math.sin(t * 0.7 + k) * 0.25)
			end
		end
		for k = 1, 8 do
			-- (a lantern, a loose leg, a ribbon: swinging, and flicked by a blow)
			if j["Sway" .. k] then
				local sw = math.sin(t * (1.6 + k * 0.13) + r.seed + k * 1.3) * (0.18 + moving * 0.22)
				pose["Sway" .. k] = rx(sw + moving * 0.25 + strike * 0.5 - wind * 0.3) * rz(math.cos(t * 1.3 + k) * 0.12)
			end
			-- (a fin, a frill, a carved wing: opening and shutting, wide when it casts or winds up)
			if j["Pulse" .. k] then
				local open = (math.sin(t * 2.4 + r.seed + k * 0.6) * 0.5 + 0.5) * (0.3 + castK * 0.4 + wind * 0.4)
				pose["Pulse" .. k] = rx(-open) * rz((if k % 2 == 0 then -1 else 1) * strike * 0.3)
			end
		end
		for k = 1, 4 do
			-- (a stacked head turning to watch you, each its own way)
			if j["Look" .. k] then
				pose["Look" .. k] = ry(math.sin(t * 0.6 + k * 1.7 + r.seed) * 0.9 + strike * (if k % 2 == 0 then -0.8 else 0.8))
			end
		end
		if j.Lure then
			-- (the lure bobs on its stalk and swings out when it bites)
			layer(pose, "Lure", pos(0, math.sin(t * 2.1 + r.seed) * 0.08 * s, 0) * rx(math.sin(t * 1.4 + r.seed) * 0.25 - strike * 0.6 + wind * 0.3) * rz(math.cos(t * 1.1) * 0.15))
		end
		if j.Curl then
			-- (a shell that rolls over when it charges, and breathes when it doesn't)
			if charging then
				layer(pose, "Curl", rx(-(t - r.chargeT) * 9))
			else
				layer(pose, "Curl", rx(breathe * 2) * rz(math.sin(t * 0.9 + r.seed) * 0.04))
			end
		end
	end

	if Mv then
		Mv.finish(r, pose, layer, { t = t, dt = dt, p = p, moving = moving, wind = wind, strike = strike, cast = castK, charge = chargeK, breathe = breathe, own = ownBlow })
	end
	if r.lava then
		local ok, err = pcall(Kettle.over, r, pose, { t = t, dt = dt, moving = moving, speed = speed })
		if not ok then
			r.lava = nil
			warn("[MonsterAnim] kettlekin: " .. tostring(err))
		end
	end
	if r.show then
		-- (client/CarnivalAnim has every joint of it: how it stands, walks, winds up, strikes, is hurt and falls)
		local ok, own = pcall(r.showBy.pose, r, r.show, { t = t, dt = dt, moving = moving, speed = speed, wind = wind, strike = strike, cast = castK, charge = chargeK, hurt = flinch(r, t) })
		if ok then
			pose = own
		else
			r.show = nil
			warn("[MonsterAnim] " .. tostring(own))
		end
	end
	-- (thrown: arms and legs go where they like)
	local flung, flungU = flingOf(r, t)
	if flung then
		local k = math.clamp(flungU / 0.1, 0, 1) * math.clamp((flung.secs - flungU) / RISE, 0, 1) * (if flungU < FLY then 1 else 0.45)
		layer(pose, "ArmR", rx(-1.5 * k) * rz(0.7 * k))
		layer(pose, "ArmL", rx(-1.2 * k) * rz(-0.8 * k))
		layer(pose, "LegR", rx(0.5 * k))
		layer(pose, "LegL", rx(-0.35 * k))
		layer(pose, "Head", rx(0.45 * k) * rz(0.2 * k * flung.way))
	end
	-- (a filmed scene has it, client/BossSet: its joints over these, or these not at all)
	local stJoints, stBody, stStill = nil, nil, 0
	if r.model:GetAttribute("Boss") or r.model:GetAttribute("Staged") then
		local ok, a, b, c = pcall(require(script.Parent.BossDance).staged, r.model)
		if ok and a then
			stJoints, stBody, stStill = a, b, c or 0
		end
	end
	-- (and how a pack behaves: never over a scene, a throw, or a chest that lies in wait)
	if not (stJoints or stBody or flung or r.disguised or r.packOff) and r.aloftK < 0.02 and packs() then
		local ok, err = pcall(Packs.pose, r, t, pose, if r.show then r.showBy.layer else layer)
		if not ok then
			r.packOff = true
			warn("[MonsterAnim] no pack moves on " .. tostring(r.model:GetAttribute("Kind")) .. ": " .. tostring(err))
		end
	end

	-- ── set the joints ──
	for name, jt in j do
		local own = pose[name] or IDENT
		if stJoints then
			if stStill > 0 then
				own = own:Lerp(IDENT, stStill)
			end
			local st = stJoints[name] or IDENT
			own = own * (if name == "Jaw" and r.show and not r.show.own then st:Inverse() else st) -- (the carnival's jaws open the other way)
		end
		jt.Transform = own
	end
	-- (one a scene has tipped over isn't standing on its feet)
	if r.soles[1] and not r.sunk and not r.free and (r.deep or 0) == 0 and not r.high and not r.deathT and not flung and gait ~= "flyer" and not (stBody and stBody.YVector.Y < 0.5) and (r.aloftK or 0) < 0.02 then
		plant(r)
	end
	if stBody then
		for _, jt in r.top do
			jt.Transform = jt.C0:Inverse() * stBody * jt.C0 * jt.Transform
		end
	end

	-- ── underground, falling, glowing ──
	local sink = 0
	if r.burrowed then
		r.burrowK = math.min(1, (r.burrowK or 0) + dt * (if r.risenAt then 2.2 else 3))
	else
		r.burrowK = math.max(0, (r.burrowK or 0) - dt * (if r.risenAt then 1.5 else 3))
	end
	sink = r.burrowK * (r.hip + r.root.Size.Y + 0.6 * s) -- (over its head)
	if (r.deep or 0) ~= 0 or r.deepNow then
		-- (down fast, up again a little slower; never deeper than its neck)
		local want = math.min(r.deep or 0, r.hip + r.root.Size.Y * 0.8)
		local now = r.deepNow or 0
		now += math.clamp(want - now, -7 * dt, 12 * dt)
		r.deepNow = if want <= 0 and now <= 0.01 then nil else now
		sink += now
	end
	if r.deathT then
		sendOff(r, t)
		local sent = r.sentAt and t - r.sentAt
		local mine = r.show and r.show.own -- (client/Beneath/Anim: it kneels first, and comes apart; then it fades)
		local e = ease((t - r.deathT) / (if mine then 3 else 0.7))
		if sent then
			e = ease(math.clamp((sent - OUT) / 0.36, 0, 1)) -- (it is seen all the way, then goes)
			if sent > OUT * 0.95 and not r.sentDown and not r.sentPit then
				r.sentDown = true
				local F = cfx()
				if F then
					local at = r.root.CFrame.Position + r.root.CFrame:VectorToWorldSpace(r.struckDir) * r.sentFar
					pcall(F.dust, at - Vector3.new(0, r.hip + r.root.Size.Y / 2 - 0.2, 0), math.clamp(r.size, 0.8, 2), 7)
					pcall(F.hitSound, at, { element = "physical", weight = if r.sentWall then 2.4 else 1.6, family = "gauntlets" })
				end
			end
		end
		local side = if r.seed % 2 > 1 then 1 else -1
		-- (its own way to go down: client/MonsterMoves; the whole of it turned as one)
		local down = if sent then sentPose(r, sent) elseif r.show then r.showBy.fall(r, r.showOf, e, r.hip + r.root.Size.Y / 2) elseif r.lava and r.lava.stands then IDENT elseif Mv then Mv.fall(r, e, r.hip + r.root.Size.Y / 2) else nil
		if down then
			for _, jt in r.top do
				jt.Transform = jt.C0:Inverse() * CFrame.new(0, -sink, 0) * down * jt.C0 * jt.Transform
			end
		end
		for _, jt in if down then {} else r.top do
			jt.Transform = pos(0, -(r.hip * 0.8 + s * 0.4) * e - sink, 0) * rz(side * 1.25 * e) * rx(-0.3 * e) * jt.Transform
		end
		if not r.faded or r.faded < e then
			r.faded = e
			-- (its parts are listed once, not on every frame of the fade)
			if not r.fadeParts then
				r.fadeParts = {}
				for _, d in r.model:GetDescendants() do
					if d:IsA("BasePart") then
						table.insert(r.fadeParts, d)
					end
				end
			end
			for _, d in r.fadeParts do
				do
					d.LocalTransparencyModifier = (if mine then math.max(0, e * 3 - 2) else e) * 0.85
				end
			end
		end
	elseif sink > 0 then
		for _, jt in r.top do
			jt.Transform = pos(0, -sink, 0) * jt.Transform
		end
	end
	-- (v-flash) knocked back along the blow: the body thrown a little the way it was struck and
	-- tipped away from it, then settling (the root stays where the server has it)
	if flung then
		local X = flungPose(r, flung, flungU, dt)
		for _, jt in r.top do
			jt.Transform = jt.C0:Inverse() * X * jt.C0 * jt.Transform
		end
		r.struckT = nil
	elseif r.flungX then
		r.flungX = nil
	end
	if r.struckT and not r.deathT then
		local e = (t - r.struckT) / (0.3 + 0.05 * (r.struckW or 1) * (r.struckK or 1))
		if e < 1 then
			local w = (r.struckW or 1) * (r.struckK or 1)
			local k = if e < 0.15 then ease(e / 0.15) else 1 - ease((e - 0.15) / 0.85)
			local l = r.struckDir or Vector3.new(0, 0, 1)
			local push = (0.18 + w * 0.2) * math.min(2.5, s) * k
			local tip = CFrame.fromAxisAngle(Vector3.new(l.Z, 0, -l.X), (0.08 + w * 0.06) * k)
			if (r.struckBend or 0) > 0 then
				-- (a blow of a string bends it from the hips, two to three times as far: 14 to 20 degrees)
				local hips = (r.hip + r.root.Size.Y / 2) * 0.55
				tip = pos(0, -hips, 0) * CFrame.fromAxisAngle(Vector3.new(l.Z, 0, -l.X), (0.2 + w * 0.055) * k * r.struckBend) * pos(0, hips, 0)
				local X = pos(l.X * push, 0, l.Z * push) * tip
				for _, jt in r.top do
					jt.Transform = jt.C0:Inverse() * X * jt.C0 * jt.Transform
				end
			else
				for _, jt in r.top do
					jt.Transform = pos(l.X * push, 0, l.Z * push) * tip * jt.Transform
				end
			end
		else
			r.struckT = nil
		end
	end
	local light = r.light
	if light then
		local want = if r.deathT then 0 elseif casting or charging then 2 elseif r.hot then 1.5 else 0.9
		-- (counted by itself: client/BodyLight may hold what is shown of it lower, where many stand together)
		local was = r.lit or light.Brightness
		r.lit = was + (want - was) * math.min(1, dt * 6)
		if r.litSet == nil or math.abs(r.lit - r.litSet) > 0.01 then
			r.litSet = r.lit
			light.Brightness = r.lit
		end
		if r.hot and not r.hotColor then
			r.baseColor = light.Color
			light.Color = Color3.fromRGB(255, 90, 50)
			r.hotColor = true
		elseif not r.hot and r.hotColor then
			light.Color = r.baseColor or light.Color
			r.hotColor = false
		end
	end
end
MonsterAnim.animate = animate

-- (v-fx) hold a monster's pose for a moment (client/CombatFx's hit-stop on a blow that lands hard)
function MonsterAnim.hold(model: Instance, seconds: number)
	local r = tracked[model :: any]
	if r then
		r.holdUntil = os.clock() + math.clamp(seconds, 0, 0.25)
	end
end

-- (v-flash) a blow lands on it: a white flash, a flinch as heavy as the blow and a knockback
-- along it (dir: the way the blow went, in the world; weight 0 light .. 3 a finisher)
-- opts.quiet: the sparks and the dust of it are drawn already (client/HitFeel)
-- opts.bend: a clean blow, not the fifth of the same button: it bends the body over (a boss less)
-- opts.how: how it goes if this blow throws it (back | spin | flat | fold | drive); opts.last: the last
-- of a string: a boss, which is never moved, leans back from it all the same
function MonsterAnim.struck(model: Instance, dir: Vector3?, weight: number?, color: Color3?, opts: any?): boolean
	local r = tracked[model :: any]
	if not r then
		return false
	end
	local t = os.clock()
	r.hurtT = t
	r.struckT, r.struckW = t, math.clamp(weight or 1, 0, 3)
	r.struckAt, r.struckF = t, weight or 1
	r.struckBend = if opts and opts.bend then (if r.model:GetAttribute("Boss") then 0.45 else 1) else 0
	-- (v-boost) a PC at the high tier: the flinch and the knockback a third heavier
	local F0 = cfx()
	r.struckK = if F0 and F0.high and F0.high() then 1.35 else 1
	if opts and opts.how then
		r.goes, r.goesAt = opts.how, t
	end
	if opts and opts.last and r.model:GetAttribute("Boss") then
		r.struckW, r.struckK = 3, 1.9
	end
	local l = Vector3.new(0, 0, 1)
	if dir and dir.Magnitude > 1e-3 then
		local flatDir = Vector3.new(dir.X, 0, dir.Z)
		if flatDir.Magnitude > 1e-3 then
			local ok, v = pcall(function()
				return r.root.CFrame:VectorToObjectSpace(flatDir.Unit)
			end)
			if ok and v then
				l = Vector3.new(v.X, 0, v.Z)
				l = if l.Magnitude > 1e-3 then l.Unit else Vector3.new(0, 0, 1)
			end
		end
	end
	r.struckDir = l
	local F = cfx()
	if F and F.flashModel then
		pcall(F.flashModel, model, color, 0.08 + 0.025 * r.struckW)
	end
	-- (v-boost) sparks off it along the blow, a glow, dust at its feet (CombatFx's tiers decide)
	if F and F.monsterHit and not (opts and opts.quiet) then
		pcall(F.monsterHit, model, dir, weight, color)
	end
	return true
end
MonsterAnim.tracked = tracked

-- a boss's special is grander: a second ring wider, a pillar of its colour, the floor shaken
local function grand(d: any, at: Vector3, c: Color3)
	local F = cfx()
	if not F or not F.nearestModel or not F.shockRing then
		return false
	end
	local boss = F.nearestModel(at, "Boss")
	if not boss then
		return false
	end
	local g = Vector3.new(at.X, if F.floorAt then F.floorAt(at) else at.Y - 2.6, at.Z)
	local r = (tonumber(d.r) or 8) * 1.35
	pcall(F.shockRing, g + Vector3.new(0, 0.12, 0), c, r, { dur = 0.5, width = 0.7, thick = 0.08 })
	pcall(F.shockRing, g + Vector3.new(0, 0.14, 0), Color3.new(1, 1, 1):Lerp(c, 0.4), r * 0.55, { dur = 0.35, width = 0.4, thick = 0.06, delay = 0.06 })
	pcall(F.coreFlash, at, c, 2.2, 0.26)
	pcall(F.needles, at, c, 10, { len = 2.4, speed = 9, width = 0.16, dur = 0.3 })
	pcall(F.decal, g, F.elementOfColor(c), r * 0.35, 2)
	pcall(F.shakeAt, at, 0.6, 90)
	return true
end
MonsterAnim.grand = grand

-- ══ the monsters' special attacks, drawn from what the server announces ══════════════
-- d = { fx = "monster", what, at, to?, dir?, r?, len?, angle?, t?, c?, rank?, points? }
local effects: { any } = {}
MonsterAnim.effects = effects
MonsterAnim.layered = 0 -- (specials drawn wholly by client/CombatFx; tests read it)
MonsterAnim.fxParent = nil :: Instance?
local MAX_FX_PARTS = 120
local fxParts = 0

local function v3(t: any): Vector3
	if typeof(t) == "Vector3" then
		return t
	end
	if type(t) == "table" then
		return Vector3.new(t[1] or 0, t[2] or 0, t[3] or 0)
	end
	return Vector3.zero
end
local function col(c: any, default: Color3): Color3
	if typeof(c) == "Color3" then
		return c
	end
	if type(c) == "table" then
		return Color3.fromRGB(c[1] or 255, c[2] or 255, c[3] or 255)
	end
	return default
end

local Watch = require(script.Parent:WaitForChild("FxWatch")) :: any
local Shipped = require(script.Parent:WaitForChild("FxShipped")) :: any
local FloorMarks = require(script.Parent:WaitForChild("FloorMarks")) :: any
local function fxHome(): Instance?
	local parent = MonsterAnim.fxParent
	if not parent then
		local ok, cam = pcall(function()
			return Workspace.CurrentCamera
		end)
		parent = if ok and typeof(cam) == "Instance" then cam else nil
	end
	return parent
end
local function fxPart(size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, shape: Enum.PartType?, transparency: number?): BasePart?
	if fxParts >= MAX_FX_PARTS then
		(require(script.Parent:WaitForChild("FxWatch")) :: any).lost("a monster's shape")
		return nil
	end
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.Neon
	if shape then
		p.Shape = shape
	end
	p.Transparency = transparency or 0
	-- (what is lit is drawn as light, what is solid as a chip or a splinter: never a block)
	Shipped.dress(p)
	local parent = fxHome()
	if parent then
		p.Parent = parent
	end
	fxParts += 1
	return p
end

-- an effect: parts, a life, and how each looks at alpha (0..1)
-- (over: what is left to do when it is done)
local function effect(life: number, parts: { BasePart? }, update: (number, { BasePart }) -> (), over: (() -> ())?)
	local list = {}
	for _, p in parts do
		if p then
			table.insert(list, p)
		end
	end
	table.insert(effects, { t = 0, life = math.max(0.05, life), parts = list, update = update, over = over })
end

-- (the floor itself, whoever it is told from: a big boss's middle is 11 studs up. client/CombatFx floorAt)
local function ground(v: Vector3): Vector3
	local F = cfx()
	return Vector3.new(v.X, if F and F.floorAt then F.floorAt(v) else v.Y - 2.6, v.Z)
end
MonsterAnim.ground = ground

local DRAW = {}
-- where a blow will land (client/FloorMarks): it fills over the wind-up, beats faster as the blow comes
-- and flashes as it lands. A warning is never left out, however much is being drawn
local function warned(kind: string, spec: any, color: Color3, life: number)
	local mark = FloorMarks.new(kind, spec, fxHome(), { color = color, name = "MonsterMark" })
	local landed_ = false
	effect(life, {}, function(a)
		mark.grow(math.max(0.03, ease(a)))
		local beat = 0.5 + 0.5 * math.sin(a * a * 60)
		mark.beat(1 - beat * 0.3 * (1 - a * 0.6), 0.2 + 0.5 * a * beat)
		if a > 0.92 and not landed_ then
			landed_ = true
			mark.land(true)
		end
	end, mark.destroy)
end
local function flatWay(d: Vector3): Vector3
	local f = Vector3.new(d.X, 0, d.Z)
	return if f.Magnitude < 0.01 then Vector3.new(0, 0, -1) else f.Unit
end
DRAW.tele_ring = function(d)
	warned("circle", { at = ground(v3(d.at)), radius = d.r or 8 }, col(d.c, Color3.fromRGB(255, 70, 50)), d.t or 1)
end
-- a slice of the ground in front of it: a breath, a gaze, a sweep (d.angle: each way from the middle)
DRAW.tele_cone = function(d)
	warned("cone", { at = ground(v3(d.at)), dir = flatWay(v3(d.dir)), length = d.len or 16, angle = (d.angle or 30) * 2 }, col(d.c, Color3.fromRGB(255, 120, 50)), d.t or 1)
end
-- a line on the ground: a charge's path, a quake's (d.r: how far to each side of it the blow reaches, as
-- server/HunterLive/MonsterAI measures it)
DRAW.tele_line = function(d)
	local a0, b0 = ground(v3(d.at)), ground(v3(d.to))
	local way = Vector3.new(b0.X - a0.X, 0, b0.Z - a0.Z)
	warned("lane", { at = a0, dir = flatWay(way), length = math.max(1, way.Magnitude), width = (d.r or 4) * 2 }, col(d.c, Color3.fromRGB(255, 90, 60)), d.t or 0.8)
end
-- something thrown or spat or shot: flies from `at` to `to` in `t` (lobbed if d.lob)
DRAW.shot = function(d)
	local a0, b0, life = v3(d.at), v3(d.to), d.t or 0.4
	local c = col(d.c, Color3.fromRGB(230, 230, 220))
	local kind = d.kind or "ball"
	local size = d.size or (if kind == "boulder" then 2.2 elseif kind == "arrow" then 0.25 else 1)
	local shape = if kind == "arrow" then nil else Enum.PartType.Ball
	local mat = if kind == "boulder" then Enum.Material.Slate elseif kind == "arrow" then Enum.Material.SmoothPlastic else Enum.Material.Neon
	local p = fxPart(if kind == "arrow" then Vector3.new(0.18, 0.18, 2.6) else Vector3.one * size, CFrame.new(a0), c, mat, shape)
	-- (v-fx) a tapered trail behind it, a glow round a spell, its element's particles shed
	if p then
		pcall(function()
			local w = if kind == "arrow" then 0.12 else size * 0.45
			local t0 = Instance.new("Attachment")
			t0.Position = Vector3.new(0, w, 0)
			t0.Parent = p
			local t1 = Instance.new("Attachment")
			t1.Position = Vector3.new(0, -w, 0)
			t1.Parent = p
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = t0, t1
			tr.Lifetime = if kind == "arrow" then 0.12 else 0.25
			tr.FaceCamera = true
			tr.LightEmission = if kind == "boulder" then 0 else 1
			tr.Color = ColorSequence.new(c:Lerp(Color3.new(1, 1, 1), 0.4), c)
			tr.Transparency = NumberSequence.new(if kind == "boulder" then 0.6 else 0.2, 1)
			tr.WidthScale = NumberSequence.new(1, 0)
			local Soft = cfx()
			if Soft and Soft.softTrail then
				Soft.softTrail(tr)
			elseif w > 0.47 then
				tr.Texture, tr.TextureMode = "rbxasset://textures/particles/explosion01_implosion_main.dds", Enum.TextureMode.Stretch
			end
			tr.Parent = p
			if kind == "ball" then
				local F = cfx()
				local el = if F then F.elementOfColor(c) else "physical"
				local pe = Instance.new("ParticleEmitter")
				pe.Texture = if el == "fire" then "rbxasset://textures/particles/fire_main.dds" elseif el == "venom" then "rbxasset://textures/particles/smoke_main.dds" else "rbxasset://textures/particles/sparkles_main.dds"
				pe.Color = ColorSequence.new(c:Lerp(Color3.new(1, 1, 1), 0.3), c)
				pe.LightEmission = 1
				pe.Rate = 40
				pe.Lifetime = NumberRange.new(0.2, 0.4)
				pe.Speed = NumberRange.new(0, 1)
				pe.Size = NumberSequence.new(size * 0.9, 0)
				pe.Parent = p
				local glow = Instance.new("ParticleEmitter")
				glow.Texture = "rbxasset://textures/particles/explosion01_implosion_main.dds"
				glow.Color = ColorSequence.new(c)
				glow.LightEmission = 1
				glow.LockedToPart = true
				glow.Rate = 20
				glow.Lifetime = NumberRange.new(0.1, 0.15)
				glow.Speed = NumberRange.new(0)
				glow.Size = NumberSequence.new(size * 2.6, size * 3)
				glow.Transparency = NumberSequence.new(0.4, 1)
				glow.Parent = p
			end
		end)
	end
	effect(life, { p }, function(a, ps)
		local h = if d.lob then math.sin(a * math.pi) * math.max(6, (b0 - a0).Magnitude * 0.35) else 0
		local here = a0:Lerp(b0, a) + Vector3.new(0, h, 0)
		if kind == "arrow" then
			local nxt = a0:Lerp(b0, math.min(1, a + 0.05)) + Vector3.new(0, if d.lob then math.sin(math.min(1, a + 0.05) * math.pi) * math.max(6, (b0 - a0).Magnitude * 0.35) else 0, 0)
			ps[1].CFrame = CFrame.lookAt(here, if (nxt - here).Magnitude > 0.01 then nxt else here + (b0 - a0).Unit)
		else
			ps[1].CFrame = CFrame.new(here) * CFrame.Angles(a * 6, a * 4, 0)
		end
	end)
	Watch.after(life, function()
		local F = cfx()
		if F then
			pcall(F.sparks, b0, c, if kind == "arrow" then 6 else 10)
		end
	end)
end
-- (the landing's body and the broken floor: client/MoveBeats, when the place may draw pictures)
local function landed(at: Vector3, c: Color3, r: number, breakFloor: boolean?): boolean
	local F = cfx()
	if not F then
		return false
	end
	local ok, drew = pcall(function()
		return (require(script.Parent.MoveBeats) :: any).monster(at, ground(at).Y - 0.12, c, F.elementOfColor(c), r, breakFloor)
	end)
	return ok and drew == true
end
-- a burst where something landed
DRAW.burst = function(d)
	local at, r = v3(d.at), d.r or 5
	local c = col(d.c, Color3.fromRGB(255, 160, 80))
	local F = cfx()
	if F then
		-- (v-fx) a blow in its element, a ring across the floor as wide as it reached
		local el = F.elementOfColor(c)
		pcall(F.impact, at, { color = c, element = el, weight = math.clamp(r / 5, 0.6, 2.6), scale = math.clamp(r / 6, 0.7, 2) })
		pcall(F.groundRing, ground(at) + Vector3.new(0, 0.1, 0), c, r, { dust = r >= 6 })
		if r >= 4 then
			landed(at, c, r)
		end
		return
	end
	local ball = fxPart(Vector3.one, CFrame.new(at), c, Enum.Material.Neon, Enum.PartType.Ball, 0.2)
	effect(0.45, { ball }, function(a, ps)
		ps[1].Size = Vector3.one * (0.5 + a * r * 1.2)
		ps[1].Transparency = 0.2 + a * 0.8
	end)
end
-- a stream from the mouth: fire, frost, a gaze
DRAW.cone = function(d)
	local at, dir = v3(d.at), v3(d.dir)
	if dir.Magnitude < 0.01 then
		dir = Vector3.new(0, 0, -1)
	end
	dir = dir.Unit
	local len, ang, life = d.len or 16, math.rad(d.angle or 30), d.t or 0.7
	local c = col(d.c, Color3.fromRGB(255, 130, 40))
	local F = cfx()
	if F then
		-- (v-fx) a stream from the mouth: flame, frost mist or a gaze's glare, thrown out in
		-- pulses that widen as they go
		local el = F.elementOfColor(c)
		local preset = if el == "fire" then "flame" elseif el == "frost" then "mist" elseif el == "venom" then "mist" else "core"
		local ticks = math.max(3, math.floor(life / 0.06))
		for i = 0, ticks - 1 do
			Watch.after(i * life / ticks, function()
				for _, u in { 0.2, 0.45, 0.7, 0.95 } do
					local yaw = (math.random() * 2 - 1) * ang * 0.6
					local dd = CFrame.fromAxisAngle(Vector3.yAxis, yaw):VectorToWorldSpace(dir)
					local p = at + dd * len * u
					pcall(F.puff, preset, CFrame.new(p), 2, c, 0.5 + u * len * 0.12)
				end
				if i % 3 == 0 then
					pcall(F.puff, "jet", CFrame.lookAt(at, at + dir), 4, c:Lerp(Color3.new(1, 1, 1), 0.3), 1.2)
				end
			end)
		end
		pcall(F.light, at + dir * len * 0.4, c, 4, len * 0.5, len * 0.9, life)
		-- (three bodies of it marching out from the mouth, each wider than the last)
		for i = 1, 3 do
			Watch.after((i - 1) * 0.09, landed, at + dir * len * (0.08 + i * 0.27), c, 2.5 + i * len * 0.09, false)
		end
		return
	end
	local parts, dirs = {}, {}
	for k = 1, 9 do
		local yaw = (math.random() * 2 - 1) * ang
		local dd = CFrame.fromAxisAngle(Vector3.yAxis, yaw):VectorToWorldSpace(dir)
		table.insert(dirs, { dd = dd, delay = (k - 1) / 9 * 0.45 })
		table.insert(parts, fxPart(Vector3.one, CFrame.new(at), if k % 3 == 0 then Color3.new(1, 1, 0.85) else c, Enum.Material.Neon, Enum.PartType.Ball, 0.2))
	end
	effect(life, parts, function(a, ps)
		for i, p in ps do
			local q = dirs[i]
			local k = math.clamp((a - q.delay) / 0.55, 0, 1)
			p.CFrame = CFrame.new(at + q.dd * len * k)
			p.Size = Vector3.one * (0.6 + k * len * 0.22)
			p.Transparency = if k <= 0 then 1 else 0.15 + k * 0.85
		end
	end)
end
-- a beam between two points (a drain, a gaze held)
DRAW.beam = function(d)
	local a0, b0, life = v3(d.at), v3(d.to), d.t or 0.8
	local c = col(d.c, Color3.fromRGB(170, 120, 255))
	local F = cfx()
	if F then
		-- (v-fx) a beam of light with a white-hot core, sparks where it touches
		pcall(F.streak, a0, b0, c, 0.9, life)
		pcall(F.sparks, b0, c, 8)
		pcall(F.emitAt, "flare", CFrame.new(a0), 1, c, 0.9)
		return
	end
	local len = math.max(0.5, (b0 - a0).Magnitude)
	local p = fxPart(Vector3.new(0.5, 0.5, len), CFrame.lookAt((a0 + b0) / 2, b0), c, Enum.Material.Neon, nil, 0.2)
	effect(life, { p }, function(a, ps)
		local w = 0.35 + math.sin(a * 40) * 0.15
		ps[1].Size = Vector3.new(w, w, len)
		ps[1].Transparency = 0.2 + a * 0.7
	end)
end
-- arrows raining into a circle
DRAW.rain = function(d)
	local c0, r, life = ground(v3(d.at)), d.r or 8, d.t or 0.7
	local c = col(d.c, Color3.fromRGB(220, 220, 200))
	local parts, spots = {}, {}
	for k = 1, 10 do
		local o = Vector3.new((math.random() - 0.5) * 2 * r, 0, (math.random() - 0.5) * 2 * r)
		table.insert(spots, { o = o, delay = math.random() * 0.4 })
		table.insert(parts, fxPart(Vector3.new(0.15, 0.15, 2.4), CFrame.new(c0 + o + Vector3.new(0, 40, 0)), c, Enum.Material.SmoothPlastic))
	end
	effect(life, parts, function(a, ps)
		for i, p in ps do
			local q = spots[i]
			local k = math.clamp((a - q.delay) / 0.45, 0, 1)
			local top = c0 + q.o + Vector3.new(4, 30, 0)
			local here = top:Lerp(c0 + q.o, k)
			if k >= 1 and not q.down then
				q.down = true
				local F = cfx()
				if F then
					F.emitAt("sparks", CFrame.new(c0 + q.o + Vector3.new(0, 0.3, 0)), 4, c, 0.7)
				end
			end
			p.CFrame = CFrame.lookAt(here, here + (c0 + q.o - top).Unit)
		end
	end)
end
-- lightning out of the sky
DRAW.bolt = function(d)
	local at = v3(d.at)
	local c = col(d.c, Color3.fromRGB(190, 230, 255))
	local F = cfx()
	if F then
		-- (v-fx) a jagged bolt out of the sky, struck twice, and the blow where it lands
		pcall(F.bolt, at + Vector3.new((math.random() - 0.5) * 8, 55, (math.random() - 0.5) * 8), at, { color = c, width = 0.6, life = 0.35, jitter = 0.08 })
		Watch.after(0.06, function()
			pcall(F.bolt, at + Vector3.new((math.random() - 0.5) * 8, 55, (math.random() - 0.5) * 8), at, { color = Color3.new(1, 1, 1):Lerp(c, 0.4), width = 0.3, life = 0.25, jitter = 0.1 })
		end)
	else
		local parts = {}
		local prev = at + Vector3.new(0, 60, 0)
		for k = 1, 6 do
			local nxt = at + Vector3.new((math.random() - 0.5) * 6, 60 - k * 10, (math.random() - 0.5) * 6)
			if k == 6 then
				nxt = at
			end
			table.insert(parts, fxPart(Vector3.new(0.6, 0.6, (nxt - prev).Magnitude), CFrame.lookAt((prev + nxt) / 2, nxt), c, Enum.Material.Neon))
			prev = nxt
		end
		effect(0.35, parts, function(a, ps)
			for _, p in ps do
				p.Transparency = if a < 0.5 then (math.sin(a * 60) > 0 and 0 or 0.5) else a
			end
		end)
	end
	DRAW.burst({ at = at, r = d.r or 5, c = d.c })
end
-- a meteor falling onto the spot
DRAW.meteor = function(d)
	local at, life = v3(d.at), d.t or 0.6
	local c = col(d.c, Color3.fromRGB(255, 120, 40))
	local from = at + Vector3.new(18, 70, 10)
	local rock = fxPart(Vector3.one * 3.5, CFrame.new(from), Color3.fromRGB(60, 40, 30), Enum.Material.CrackedLava, Enum.PartType.Ball)
	local glow = fxPart(Vector3.one * 5, CFrame.new(from), c, Enum.Material.Neon, Enum.PartType.Ball, 0.5)
	-- (v-fx) a tail of fire and smoke behind it
	if glow then
		pcall(function()
			for _, spec in { { "rbxasset://textures/particles/fire_main.dds", 60, 1, 4 }, { "rbxasset://textures/particles/smoke_main.dds", 25, 0, 6 } } do
				local pe = Instance.new("ParticleEmitter")
				pe.Texture = spec[1]
				pe.Color = if spec[3] == 1 then ColorSequence.new(Color3.fromRGB(255, 230, 160), c) else ColorSequence.new(Color3.fromRGB(70, 56, 50))
				pe.LightEmission = spec[3]
				pe.Rate = spec[2]
				pe.Lifetime = NumberRange.new(0.4, 0.8)
				pe.Speed = NumberRange.new(1, 3)
				pe.Size = NumberSequence.new(spec[4], spec[4] * 1.6)
				pe.Transparency = NumberSequence.new(0.2, 1)
				pe.Parent = glow
			end
		end)
	end
	effect(life, { rock, glow }, function(a, ps)
		local here = from:Lerp(at, a * a)
		for _, p in ps do
			p.CFrame = CFrame.new(here)
		end
	end)
end
-- rocks bursting up along a line
DRAW.quake = function(d)
	local a0, b0 = ground(v3(d.at)), ground(v3(d.to))
	local c = col(d.c, Color3.fromRGB(120, 100, 80))
	local parts = {}
	for k = 1, 7 do
		local here = a0:Lerp(b0, k / 7)
		table.insert(parts, fxPart(Vector3.new(1.6, 2.6, 1.6), CFrame.new(here - Vector3.new(0, 2, 0)) * CFrame.Angles(math.random() - 0.5, math.random() * 3, math.random() - 0.5), c, Enum.Material.Slate))
	end
	effect(0.9, parts, function(a, ps)
		for i, p in ps do
			local k = math.clamp(a * 2 - i * 0.1, 0, 1)
			local here = a0:Lerp(b0, i / 7)
			p.CFrame = CFrame.new(here + Vector3.new(0, -2 + math.sin(k * math.pi) * 2.6, 0)) * CFrame.Angles(0.3, i, 0.2)
			p.Transparency = if a > 0.8 then (a - 0.8) * 5 else 0
		end
	end)
	-- (v-fx) dust thrown up along it as the rocks break through, a glowing crack down its length
	local F = cfx()
	if F then
		for k = 1, 7 do
			Watch.after(k * 0.05, function()
				pcall(F.dust, a0:Lerp(b0, k / 7), 1.6, 4)
				if k % 2 == 1 then
					landed(a0:Lerp(b0, k / 7), c, 3.4)
				end
			end)
		end
		pcall(F.streak, a0 + Vector3.new(0, 0.15, 0), b0 + Vector3.new(0, 0.15, 0), Color3.fromRGB(255, 150, 80), 0.5, 0.9)
	end
end
-- green motes rising where an ally was mended, and a thread back to the healer
DRAW.heal = function(d)
	local c = col(d.c, Color3.fromRGB(120, 255, 170))
	local F = cfx()
	for _, pt in d.points or { d.to or d.at } do
		local at = v3(pt)
		if F then
			-- (v-fx) motes and pluses rising, a ring at its feet
			pcall(F.puff, "motes", CFrame.new(at - Vector3.new(0, 1, 0)), 12, c, 1)
			pcall(F.puff, "plus", CFrame.new(at), 4, c, 0.8)
			pcall(F.groundRing, ground(at), c, 3)
		else
			local parts = {}
			for k = 1, 5 do
				table.insert(parts, fxPart(Vector3.one * 0.5, CFrame.new(at + Vector3.new(math.cos(k * 1.3) * 1.5, -1, math.sin(k * 1.3) * 1.5)), c, Enum.Material.Neon, Enum.PartType.Ball, 0.1))
			end
			effect(0.9, parts, function(a, ps)
				for i, p in ps do
					p.CFrame = CFrame.new(at + Vector3.new(math.cos(i * 1.3 + a * 3) * 1.5, -1 + a * 5, math.sin(i * 1.3 + a * 3) * 1.5))
					p.Transparency = a
				end
			end)
		end
	end
	if d.to and d.at then
		DRAW.beam({ at = d.at, to = d.to, c = d.c or { 120, 255, 170 }, t = 0.5 })
	end
end
-- a healer at its spell (the green line and its green light are the server's, so they end with it),
-- and the spell broken: the light flies apart
DRAW.mending = function(d)
	local F = cfx()
	if F then
		pcall(F.puff, "plus", CFrame.new(v3(d.at)), 6, col(d.c, Color3.fromRGB(120, 255, 170)), 1.1)
	end
end
DRAW.mendBroken = function(d)
	local at, F = v3(d.at), cfx()
	if F then
		pcall(F.puff, "shards", CFrame.new(at), 14, col(d.c, Color3.fromRGB(120, 255, 170)), 1.1)
		pcall(F.puff, "motes", CFrame.new(at), 10, Color3.fromRGB(230, 255, 238), 1)
	end
	pcall(function()
		(require(script.Parent:FindFirstChild("WorldSfx") :: any) :: any).play("frost.shatter", at, { volume = 0.8, pitch = 1.3 })
	end)
end
-- the one with the crown is down (server/HunterLive/PackMind): the world holds its breath, a ring goes out
-- from where it fell, and those round it shrink
DRAW.packfell = function(d)
	local at, F = v3(d.at), cfx()
	local c = Color3.fromRGB(255, 200, 92) -- art: the crown's gold
	if F then
		pcall(F.groundRing, ground(at) + Vector3.new(0, 0.1, 0), c, 13, { dust = true })
		pcall(F.puff, "shards", CFrame.new(at + Vector3.new(0, 1.5, 0)), 10, c, 1)
		pcall(F.emitAt, "ring", CFrame.new(at), 1, c, 1.7)
	end
	pcall(function()
		(require(script.Parent:FindFirstChild("CombatWorld") :: any) :: any).word(at + Vector3.new(0, 3.5, 0), "LEADER DOWN", c)
	end)
	pcall(function()
		local W = require(script.Parent:FindFirstChild("WorldSfx") :: any) :: any
		W.breath(0.4)
		W.play("cine.impact", at, { volume = 0.55, pitch = 0.8 })
		W.play("bell.ring", at, { volume = 0.4, pitch = 0.72, delay = 0.38 })
	end)
end
-- THE WAYS THEY FIGHT (server/HunterLive/PackWays). One that missed: stars go round over its head for as long as
-- it is open; one that ran into the wall; the horn, and the horn stopped; a swarm that hums
local function packSound(id: string, at: Vector3, o: any)
	pcall(function()
		(require(script.Parent:FindFirstChild("WorldSfx") :: any) :: any).play(id, at, o)
	end)
end
DRAW.packweak = function(d)
	local at, s = v3(d.at), math.clamp(d.size or 1, 0.6, 2.4)
	local gold = Color3.fromRGB(255, 220, 110) -- art: stars about a dizzy head
	local n, r = 4, 0.9 + s * 0.55
	local list = {}
	for k = 1, n do
		list[k] = fxPart(Vector3.one * (0.2 + s * 0.1), CFrame.new(at), gold, Enum.Material.Neon, Enum.PartType.Ball, 0.1)
	end
	local life = d.t or 1.2
	effect(life, list, function(a, ps)
		local t = a * life
		for k, p in ps do
			local w = t * 6.5 + k / n * math.pi * 2
			p.CFrame = CFrame.new(at + Vector3.new(math.cos(w) * r, 0.18 * math.sin(w * 2 + k), math.sin(w) * r))
			p.Transparency = 0.1 + 0.9 * math.max(0, (a - 0.8) / 0.2)
		end
	end)
end
DRAW.packstuck = function(d)
	local at, F = v3(d.at), cfx()
	if F then
		pcall(F.puff, "shards", CFrame.new(at), 9, Color3.fromRGB(170, 160, 146), 1) -- art: chips of the wall
		pcall(F.groundRing, ground(at) + Vector3.new(0, 0.1, 0), Color3.fromRGB(190, 180, 160), 6, { dust = true }) -- art: dust
	end
	packSound("earth.crack", at, { volume = 0.7, pitch = 1.1 })
	packSound("blunt.hit", at, { volume = 0.8, pitch = 0.7 })
end
DRAW.packhum = function(d)
	local at = v3(d.at)
	packSound("insect.buzz", at, { volume = 0.8, pitch = 1.15 })
	packSound("wind.suck", at, { volume = 0.35, pitch = 1.3, delay = 0.3 })
end
DRAW.packhorn = function(d)
	local at, F = v3(d.at), cfx()
	local c = Color3.fromRGB(255, 180, 90) -- art: the call of a war horn
	packSound("aquatic.whale", at, { volume = 1, pitch = 1.35 })
	local done_ = 0
	effect(d.t or 1.9, {}, function(a)
		local k = math.floor(a * 4)
		if k >= done_ and F then
			done_ = k + 1
			pcall(F.groundRing, ground(at) + Vector3.new(0, 0.1, 0), c, 16, {})
			pcall(F.emitAt, "ring", CFrame.new(at + Vector3.new(0, 1.6, 0)), 1, c, 1.2)
		end
	end)
end
DRAW.packhornbroke = function(d)
	local at, F = v3(d.at), cfx()
	local c = Color3.fromRGB(255, 200, 120) -- art: the horn's brass
	if F then
		pcall(F.puff, "shards", CFrame.new(at + Vector3.new(0, 1.6, 0)), 9, c, 1)
	end
	pcall(function()
		(require(script.Parent:FindFirstChild("CombatWorld") :: any) :: any).word(at + Vector3.new(0, 3.5, 0), "HORN STOPPED", c)
	end)
	packSound("metal.clang", at, { volume = 0.6, pitch = 1.2 })
end
-- WHAT SEVERAL OF THEM DO TOGETHER (server/HunterLive/PackWays2). All who shoot draw at once; a line shoulder to
-- shoulder beats its weapons; and two carry a line between them at your ankles
local function packWord(at: Vector3, word: string, c: Color3)
	pcall(function()
		(require(script.Parent:FindFirstChild("CombatWorld") :: any) :: any).word(at, word, c)
	end)
end
DRAW.packdraw = function(d)
	local at = v3(d.at)
	packSound("bow.draw", at, { volume = 0.9, pitch = 0.9 })
	packSound("bow.release", at, { volume = 0.8, pitch = 0.9, delay = d.t or 1 })
end
DRAW.packrank = function(d)
	local at, life = v3(d.at), d.t or 0.95
	for k = 0, 2 do
		packSound("blunt.hit", at, { volume = 0.55 + k * 0.12, pitch = 0.62, delay = k * life / 3.2 })
	end
	local F = cfx()
	if F then
		pcall(F.groundRing, ground(at) + Vector3.new(0, 0.1, 0), Color3.fromRGB(190, 175, 150), 11, { dust = true }) -- art: dust
	end
end
local lines: { [string]: any } = {}
DRAW.packline = function(d)
	local a, b, way = v3(d.from), v3(d.to), flatWay(v3(d.way))
	local c = col(d.c, Color3.fromRGB(150, 215, 255))
	local set, wait_, run, speed = d.set or 1.15, d.wait or 0.35, d.run or 2, d.speed or 14
	local life = set + wait_ + run
	local across = b - a
	local long = math.max(4, across.Magnitude)
	local q = { off = false }
	lines[tostring(d.id)] = q
	local web = d.kind == "web"
	local rod = fxPart(Vector3.new(long, if web then 0.16 else 0.24, if web then 0.16 else 0.24), CFrame.new(ground((a + b) / 2)), c, Enum.Material.Neon, Enum.PartType.Cylinder, 1)
	local said, flash = false, 0
	local mid0 = (a + b) / 2
	effect(life + 0.05, { rod }, function(u, ps)
		local t = u * (life + 0.05)
		local p = ps[1]
		if q.off then
			if p then
				p.Transparency = 1
			end
			return
		end
		local gone = math.clamp(t - set - wait_, 0, run) * speed
		-- (where the two of them really are, along their way)
		pcall(function()
			local ra, rb = d.a and d.a.PrimaryPart, d.b and d.b.PrimaryPart
			if ra and rb and ra.Parent and rb.Parent then
				local here = (ra.CFrame.Position + rb.CFrame.Position) / 2 - mid0
				gone = gone * 0.35 + math.clamp(here:Dot(way), -3, run * speed + 3) * 0.65
			end
		end)
		local at = ground(mid0) + way * gone + Vector3.new(0, 1.05 + (if web then 0 else 0.1 * math.sin(t * 40)), 0)
		if p then
			p.CFrame = CFrame.lookAt(at, at + way) -- (a cylinder lies along its X)
			p.Transparency = if t < set * 0.8 then 1 else 0.05
		end
		if t >= set * 0.8 and not said then
			said = true
			packWord(at + Vector3.new(0, 3.2, 0), "JUMP!", c)
			packSound(if web then "bow.draw" else "chain.rattle", at, { volume = 0.7, pitch = 1.2 })
		end
		if said and t > flash then
			flash = t + 0.22
			local F = cfx()
			if F and not web then
				pcall(F.bolt, at - across.Unit * long / 2, at + across.Unit * long / 2, { color = c, width = 0.2, life = 0.2, jitter = 0.02, glow = false })
			end
			if F then
				local s = (math.random() - 0.5) * long
				pcall(F.puff, if web then "dust" else "sparks", CFrame.new(at + across.Unit * s - Vector3.new(0, 0.8, 0)), 3, c, 0.5)
			end
		end
	end, function()
		if lines[tostring(d.id)] == q then
			lines[tostring(d.id)] = nil
		end
	end)
end
DRAW.packlineoff = function(d)
	local q = lines[tostring(d.id)]
	if q then
		q.off = true
	end
	if d.why == "cut" then
		local at, F = v3(d.at), cfx()
		local c = col(d.c, Color3.fromRGB(150, 215, 255))
		if F then
			pcall(F.puff, "shards", CFrame.new(at), 10, c, 1)
		end
		packWord(at + Vector3.new(0, 3.5, 0), "SNAP!", c)
		packSound("frost.crackle", at, { volume = 0.7, pitch = 1.3 })
	end
end
DRAW.packjumped = function(d)
	local at, F = v3(d.at), cfx()
	if F then
		pcall(F.groundRing, ground(at) + Vector3.new(0, 0.1, 0), Color3.fromRGB(200, 230, 255), 5, { dust = true }) -- art: air under your feet
	end
	packSound("air.flick", at, { volume = 0.7, pitch = 1.1 })
end
-- a war cry or a howl: a ring off the caster, and a glow on everyone it reaches
DRAW.buff = function(d)
	local at, r = v3(d.at), d.r or 30
	local c = col(d.c, Color3.fromRGB(255, 110, 60))
	local F = cfx()
	if F then
		-- (v-fx) a roar's ring across the floor, a flare, an air-ring off it
		pcall(F.groundRing, ground(at) + Vector3.new(0, 0.1, 0), c, r * 0.6, { dust = true })
		pcall(F.emitAt, "flare", CFrame.new(at), 1, c, 1.6)
		pcall(F.emitAt, "ring", CFrame.new(at), 1, c, 2)
	else
		local ring = fxPart(Vector3.new(0.4, 2, 2), CFrame.new(ground(at) + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), c, Enum.Material.Neon, Enum.PartType.Cylinder, 0.2)
		effect(0.8, { ring }, function(a, ps)
			ps[1].Size = Vector3.new(0.4, 2 + a * r * 2, 2 + a * r * 2)
			ps[1].Transparency = 0.2 + a * 0.8
		end)
	end
	for _, pt in d.points or {} do
		local p = v3(pt)
		local pillar = fxPart(Vector3.new(3, 6, 3), CFrame.new(p + Vector3.new(0, 1, 0)), c, Enum.Material.ForceField, Enum.PartType.Ball, 0.3)
		effect(0.7, { pillar }, function(a, ps)
			ps[1].Transparency = 0.3 + a * 0.7
		end)
		if F then
			pcall(F.puff, "embers", CFrame.new(p), 6, c, 1)
		end
	end
end
-- a summoning circle where something is called up
DRAW.summon = function(d)
	local at = ground(v3(d.at))
	local c = col(d.c, Color3.fromRGB(170, 90, 255))
	local disc = fxPart(Vector3.new(0.15, 1, 1), CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), c, Enum.Material.Neon, Enum.PartType.Cylinder, if cfx() then 0.88 else 0.55)
	local col_ = if cfx() then nil else fxPart(Vector3.new(2, 1, 2), CFrame.new(at), c, Enum.Material.ForceField, Enum.PartType.Cylinder, 0.4)
	effect(d.t or 1.2, { disc, col_ }, function(a, ps)
		local r = (d.r or 6) * math.min(1, a * 3)
		ps[1].Size = Vector3.new(0.15, r * 2, r * 2)
		ps[1].CFrame = CFrame.new(at) * CFrame.Angles(0, a * 4, math.rad(90))
		if ps[2] then
			ps[2].Size = Vector3.new(a * 10, r * 1.2, r * 1.2)
			ps[2].CFrame = CFrame.new(at + Vector3.new(0, a * 5, 0)) * CFrame.Angles(0, 0, math.rad(90))
			ps[2].Transparency = 0.4 + a * 0.6
		end
	end)
	-- (v-fx) turning rings of runes over it, motes drawn up into the circle
	local F = cfx()
	if F then
		pcall(F.glyph, at + Vector3.new(0, 0.05, 0), c, d.r or 6, (d.t or 1.2) + 0.3)
		pcall(F.puff, "inward", CFrame.new(at + Vector3.new(0, 2, 0)), 14, c, 1.2)
	end
end
-- dust where something charged, burrowed, landed
DRAW.dust = function(d)
	local pts = d.points or { d.at }
	local c = col(d.c, Color3.fromRGB(170, 150, 120))
	local F = cfx()
	for _, pt in pts do
		local at = ground(v3(pt)) + Vector3.new(0, 0.6, 0)
		if F then
			-- (v-fx) real dust: a puff that rolls out, a dusty ring along the floor
			pcall(F.dust, at - Vector3.new(0, 0.5, 0), math.max(1, (d.r or 4) * 0.35), 8, c)
			pcall(F.groundRing, at - Vector3.new(0, 0.5, 0), c, d.r or 4, { dust = true, glow = false })
		else
			-- (still smoke: a ball that swells is a ball)
			local puff = fxPart(Vector3.one, CFrame.new(at), c, Enum.Material.SmoothPlastic, nil, 1)
			pcall(function()
				local pe = Instance.new("ParticleEmitter")
				pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
				pe.Color, pe.Rate, pe.LightInfluence, pe.Drag = ColorSequence.new(c), 0, 1, 2
				pe.Lifetime, pe.Speed, pe.SpreadAngle = NumberRange.new(0.6, 1), NumberRange.new(4, 10), Vector2.new(80, 80)
				pe.Size, pe.Transparency = NumberSequence.new(1.5, math.min(9, (d.r or 4) * 1.4)), NumberSequence.new(0.45, 1)
				pe.Parent = puff
				require(script.Parent:WaitForChild("FxWatch")).emit(pe, 8)
			end)
			effect(1.1, { puff }, function() end)
		end
	end
end
-- a lingering cloud: spores, ink
DRAW.cloud = function(d)
	local at, r, life = ground(v3(d.at)) + Vector3.new(0, 2, 0), d.r or 7, d.t or 2
	local c = col(d.c, Color3.fromRGB(150, 200, 90))
	-- (v-fx) a cloud of real smoke that hangs over the spot and thins away
	local holder = fxPart(Vector3.new(r * 1.6, 2.5, r * 1.6), CFrame.new(at), c, Enum.Material.SmoothPlastic, nil, 1)
	local pe = nil
	if holder then
		pcall(function()
			pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
			pe.Color = ColorSequence.new(c)
			pe.LightEmission = if c.R + c.G + c.B < 0.6 then 0 else 0.25
			pe.LightInfluence = 0.5
			pe.Rate = math.clamp(r * 2.2, 8, 30)
			pe.Lifetime = NumberRange.new(1.2, 1.8)
			pe.Speed = NumberRange.new(0.3, 1.2)
			pe.SpreadAngle = Vector2.new(180, 180)
			pe.RotSpeed = NumberRange.new(-25, 25)
			pe.Rotation = NumberRange.new(0, 360)
			pe.Size = NumberSequence.new(r * 0.5, r * 0.85)
			pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.35), NumberSequenceKeypoint.new(1, 1) })
			pe.Parent = holder
			require(script.Parent:WaitForChild("FxWatch")).emit(pe, math.clamp(math.floor(r), 4, 12))
		end)
	end
	effect(life + 1.6, { holder }, function(a, _ps)
		if pe and a * (life + 1.6) > life then
			pe.Enabled = false
		end
	end)
end
-- a vanishing and an arrival
DRAW.blink = function(d)
	local F = cfx()
	for _, pt in { d.at, d.to } do
		if pt then
			if F then
				local c = col(d.c, Color3.fromRGB(170, 120, 255))
				pcall(F.emitAt, "vortex", CFrame.new(v3(pt)), 1, c, 1.2)
				pcall(F.emitAt, "flare", CFrame.new(v3(pt)), 1, c, 1.2)
				pcall(F.puff, "inward", CFrame.new(v3(pt)), 10, c, 0.8)
			else
				DRAW.burst({ at = pt, r = 3, c = d.c or { 170, 120, 255 } })
			end
		end
	end
end
-- a shimmering bubble on something that's warded (the server's ForceField does the rest)
DRAW.shield = function(d)
	local at, r = v3(d.at), d.r or 5
	local c = col(d.c, Color3.fromRGB(150, 210, 255))
	-- (it goes with the one it is on, as near its body as it fits, and you see through it: it stood where it
	-- was raised, a white ball over a quarter of the screen)
	local on, near = nil, 6
	for model, rec in tracked do
		local root = rec and model.Parent and model.PrimaryPart
		local away = if root then (root.Position - at).Magnitude else near
		if away < near then
			on, near = model, away
		end
	end
	local life = d.t or 1
	local bubble = fxPart(Vector3.one * r * 1.6, CFrame.new(at), c, Enum.Material.ForceField, Enum.PartType.Ball, 0.35)
	effect(life, { bubble }, function(a, ps)
		local root = on and on.Parent and on.PrimaryPart
		if root then
			ps[1].CFrame = CFrame.new(root.Position)
		end
		local came = math.clamp(a * life / 0.25, 0, 1)
		ps[1].Size = Vector3.one * r * 1.6 * (0.7 + 0.3 * came)
		ps[1].Transparency = if a > 0.8 then 0.74 + (a - 0.8) * 1.3 else 0.35 + 0.39 * came
	end)
	local F = cfx()
	if F then
		pcall(F.emitAt, "hex", CFrame.new(at), 1, c, r * 0.45)
	end
end
-- (the Night Carnival's own: client/CarnivalFx)
local CarnivalFx: any = nil
local function carnivalFx(): any
	if CarnivalFx == nil then
		local ok, mod = pcall(function()
			return require(script.Parent:WaitForChild("CarnivalFx"))
		end)
		CarnivalFx = if ok then mod else false
		if not ok then
			warn("[MonsterAnim] no carnival fx: " .. tostring(mod))
		end
	end
	return CarnivalFx
end
local SHOW_WITH = { home = fxHome, effect = effect, shot = DRAW.shot, cfx = cfx }
local function show(d: any)
	local own = carnivalFx()
	if own then
		own.fx(d, SHOW_WITH)
	end
end
function MonsterAnim.fx(d: any)
	if type(d) ~= "table" or type(d.what) ~= "string" then
		return
	end
	local draw = if string.sub(d.what, 1, 3) == "cv_" then show else DRAW[d.what]
	if not draw then
		return
	end
	-- (far from this camera: not worth drawing)
	local ok, cam = pcall(function()
		return Workspace.CurrentCamera
	end)
	if ok and typeof(cam) == "Instance" and d.at then
		if ((cam :: Camera).CFrame.Position - v3(d.at)).Magnitude > FAR + 60 then
			return
		end
	end
	local before = #effects
	-- (a monster's: it leaves your own move its room. client/CombatFx.asTheirs)
	local was = Watch.theirs
	Watch.theirs = true
	local ok = Watch.try("a monster's " .. d.what, draw, d)
	if ok and d.at and (d.what == "burst" or d.what == "quake" or d.what == "meteor" or d.what == "cone" or d.what == "bolt") then
		-- (v-flash) a boss's blows land grander
		Watch.try("a monster's " .. d.what .. ", its weight", grand, d, v3(d.at), col(d.c, Color3.fromRGB(255, 120, 70)))
	end
	Watch.theirs = was
	if ok and #effects == before then
		-- (drawn wholly in client/CombatFx's pooled layers: nothing of its own to step)
		MonsterAnim.layered += 1
	end
end

function MonsterAnim.stepFx(dt: number)
	for i = #effects, 1, -1 do
		local e = effects[i]
		e.t += dt
		local a = math.clamp(e.t / e.life, 0, 1)
		local ok = Watch.as(true, e.update, a, e.parts)
		if a >= 1 or not ok then
			for _, p in e.parts do
				p:Destroy()
				fxParts -= 1
			end
			if e.over then
				Watch.as(true, e.over)
			end
			table.remove(effects, i)
		end
	end
end

-- offline (tests, contact sheets): carry each joint's Transform to its parts, parents first
-- (pass the rig that posed it: offline, a joint's Transform is only kept on the reference that set it)
function MonsterAnim.applyOffline(model: Model, rig: any?)
	local root = model.PrimaryPart
	if not root then
		return
	end
	-- (parts are keyed by a number written on them: offline, one instance can come back as
	-- different values, so it can't key a table itself)
	local parts: { BasePart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
			d:SetAttribute("AnimKey", #parts)
		end
	end
	local function key(p: Instance?): number?
		local k = p and p:GetAttribute("AnimKey")
		return if type(k) == "number" then k else nil
	end
	local orig: { [number]: CFrame } = {}
	local motorOf: { [number]: Motor6D } = {}
	local weldOf: { [number]: number } = {}
	for i, p in parts do
		orig[i] = p.CFrame
	end
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") and key(d.Part1) then
			motorOf[key(d.Part1) :: number] = d
		elseif d:IsA("WeldConstraint") and key(d.Part0) and key(d.Part1) then
			weldOf[key(d.Part1) :: number] = key(d.Part0) :: number
		end
	end
	local rootKey = key(root)
	local done: { [number]: CFrame } = {}
	if rootKey then
		done[rootKey] = root.CFrame
	end
	local function resolve(i: number): CFrame
		if done[i] then
			return done[i]
		end
		local cf = orig[i]
		local m = motorOf[i]
		local p0 = m and key(m.Part0)
		if m and p0 then
			local jn = (string.gsub(m.Name, "Joint$", ""))
			local from = if rig and rig.joints[jn] then rig.joints[jn] else m
			local ok, tf = pcall(function()
				return from.Transform
			end)
			cf = resolve(p0) * m.C0 * (if ok then tf else IDENT) * m.C1:Inverse()
		elseif weldOf[i] then
			local base = weldOf[i]
			cf = resolve(base) * orig[base]:ToObjectSpace(orig[i])
		end
		done[i] = cf
		return cf
	end
	for i in parts do
		resolve(i)
	end
	for i, p in parts do
		p.CFrame = done[i]
		p:SetAttribute("AnimKey", nil)
	end
end

-- BETWEEN YOU AND YOUR HUNTER. A pack is all round you, and one at your back filled the picture, or the camera
-- stood inside it. Whatever stands between the camera and your Hunter is seen through until it doesn't: the
-- whole body, never half of it. (head: your Hunter's; nil while a scene has the camera)
local VEIL, NEAR_LENS = 0.84, 1.1
local function between(p: BasePart, eye: Vector3, head: Vector3, to: number, nearBy: number?, wide: number?, thin: boolean?): boolean
	local half = p.Size / 2
	if thin then -- (a board or a banner counts as well: client/ClearView)
	elseif math.min(half.X, half.Y, half.Z) < 0.2 or math.max(half.X, half.Y, half.Z) < 0.6 then
		return false -- (a blade, a tusk, a strap)
	end
	local cf = p.CFrame
	local a, b = cf:PointToObjectSpace(eye), cf:PointToObjectSpace(head)
	local out = Vector3.new(math.max(0, math.abs(a.X) - half.X), math.max(0, math.abs(a.Y) - half.Y), math.max(0, math.abs(a.Z) - half.Z))
	if out.Magnitude < (nearBy or NEAR_LENS) then
		return true
	end
	-- (does the line from the lens to the head go through it; wide: so far beside it counts too)
	half += Vector3.new(1, 1, 1) * (wide or 0)
	local d, t0, t1 = b - a, 0, to
	for _, k in { "X", "Y", "Z" } do
		local from, by, h = (a :: any)[k], (d :: any)[k], (half :: any)[k]
		if math.abs(by) < 1e-4 then
			if math.abs(from) > h then
				return false
			end
		else
			local x, y = (-h - from) / by, (h - from) / by
			t0, t1 = math.max(t0, math.min(x, y)), math.min(t1, math.max(x, y))
			if t0 > t1 then
				return false
			end
		end
	end
	return true
end
-- (one as tall as a tower fills the picture wherever you stand: seen through as a whole he was a ghost for as long as you
-- hit him. Of him only the piece goes that is before you: an arm, a fist)
MonsterAnim.TOWER = 6
local function veilTower(r: any, eye: Vector3, head: Vector3?, dt: number, t: number)
	if head and (not r.veilParts or t > r.veilOld) then
		r.veilParts, r.veilOld = {}, t + 3
		for _, d in r.model:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(r.veilParts, d)
			end
		end
	end
	local look = t >= (r.veilAt or 0)
	if look then
		r.veilAt = t + 0.1
	end
	local of = r.veilOf or {}
	r.veilOf = of
	local any = 0
	for _, d in r.veilParts or {} do
		local q = of[d]
		if look and head and d.Transparency < 0.9 and between(d, eye, head, 0.8) then
			q = q or { k = 0, till = 0 }
			of[d] = q
			q.till = t + 0.3
		end
		-- (a film that keeps him out of sight gives each piece back as it was, half seen through too: only then does it go on,
		-- or he would stand there as a ghost for the rest of the fight)
		if q and (d :: any).LocalTransparencyModifier >= 0.99 then
			any = math.max(any, q.k)
		elseif q then
			local want = if head and t < q.till then VEIL else 0
			local now = if want > q.k then math.min(want, q.k + dt * 5) else math.max(want, q.k - dt * 3)
			if now ~= q.k then
				(d :: any).LocalTransparencyModifier = now
			end
			q.k = now
			any = math.max(any, now)
			if now <= 0 and want <= 0 then
				of[d] = nil
			end
		end
	end
	r.veiled = any
end
MonsterAnim.between = between -- (what a move lets stand asks it too: client/PlayFx)
function MonsterAnim.veil(r: any, eye: Vector3, head: Vector3?, dt: number, t: number)
	if r.deathT or r.gone then
		-- (it falls as a whole body: what fades it from here on is its end)
		if r.deathT and (r.veiled or 0) > 0 then
			r.veiled = 0
			for _, d in r.veilParts do
				if (d :: any).LocalTransparencyModifier < 0.99 then
					(d :: any).LocalTransparencyModifier = r.faded and r.faded * 0.85 or 0
				end
			end
		end
		return
	end
	if (r.size or 1) >= MonsterAnim.TOWER then
		veilTower(r, eye, head, dt, t)
		return
	end
	if t >= (r.veilAt or 0) then
		r.veilAt = t + 0.1
		local hit = false
		if head then
			-- (only one that is near the line at all is looked at piece by piece)
			local at, way = r.root.CFrame.Position, head - eye
			local u = math.clamp((at - eye):Dot(way) / math.max(0.01, way:Dot(way)), 0, 1)
			if (at - eye - way * u).Magnitude < 5 + r.size * 5 then
				if not r.veilParts or t > r.veilOld then
					r.veilParts, r.veilOld = {}, t + 3
					for _, d in r.model:GetDescendants() do
						if d:IsA("BasePart") or d:IsA("Decal") then
							table.insert(r.veilParts, d)
						end
					end
				end
				-- (a big one before your Hunter leans over them: only what is well on the lens's side counts)
				local to = if r.size > 1.8 then 0.8 else 0.9
				for _, d in r.veilParts do
					-- (your chest counts as much as your head: one shoulder high hid all of you but the hair)
					if d:IsA("BasePart") and d.Transparency < 0.9 and (between(d, eye, head, to) or between(d, eye, head - Vector3.new(0, 2.2, 0), to)) then
						hit = true
						break
					end
				end
			end
		end
		if hit then
			r.veilTill = t + 0.3
		end
	end
	local want = if head and t < (r.veilTill or 0) then VEIL else 0
	local was = r.veiled or 0
	if was == want then
		return
	elseif was > 0 and r.veilOne and r.veilOne.LocalTransparencyModifier >= 0.99 then
		return -- (a film keeps it out of sight, and gives it back as it was: it goes on then)
	end
	local now = if want > was then math.min(want, was + dt * 5) else math.max(want, was - dt * 3)
	r.veiled = now
	for _, d in r.veilParts do
		-- (what something else keeps out of sight stays so)
		if (d :: any).LocalTransparencyModifier < 0.99 then
			(d :: any).LocalTransparencyModifier = now
			r.veilOne = d
		end
	end
end
-- (and your party, other Hunters, whoever walks the street: only right before the lens, where a back or a head
-- took a quarter of the picture. Further off they are who you fight beside, and stay whole)
local people: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any
local LENS = 9
function MonsterAnim.veilPerson(model: any, eye: Vector3, head: Vector3?, dt: number, t: number)
	local r = people[model]
	local root = if r and r.root.Parent then r.root else model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local near = (root.CFrame.Position - eye).Magnitude < LENS
	if not near and not (r and (r.veiled or 0) > 0) then
		return
	end
	if not r or r.root ~= root then
		r = { model = model, root = root, size = 1 }
		people[model] = r
	end
	MonsterAnim.veil(r, eye, if near then head else nil, dt, t)
end
-- WHAT LIES RIGHT BEFORE YOUR EYES: a stone out of the roof comes down where you stand, as tall as you, and nothing of
-- Roblox's own keeps the camera out of what you can walk through. (tagged "SeeThrough" where it is made)
MonsterAnim.stoneBy = setmetatable({}, { __mode = "k" }) :: any
function MonsterAnim.stones(list: { any }, eye: Vector3, head: Vector3?, dt: number)
	for _, stone in list do
		local was = MonsterAnim.stoneBy[stone] or 0
		local set = { stone }
		for _, c in stone:GetChildren() do
			if c:IsA("BasePart") then
				table.insert(set, c)
			end
		end
		local want = 0
		for _, p in set do
			if head and stone.Transparency < 0.9 and between(p, eye, head, 1) then
				want = VEIL
				break
			end
		end
		local now = if want > was then math.min(want, was + dt * 6) else math.max(want, was - dt * 3)
		if now ~= was then
			MonsterAnim.stoneBy[stone] = now
			for _, p in set do
				p.LocalTransparencyModifier = now
			end
		end
	end
end
-- YOUR OWN BODY IS WHOLE OR NOT THERE, never half seen. What is seen through a little is drawn by how far its middle is,
-- so skin came out over the coat, the hair and the weapon before it: zoomed in, your clothes were gone. With a wall behind
-- you the camera looks over your head instead (PlayerCamera.OVER). Under two studs Roblox's own camera lets you go.
-- Here: what a scene put back half seen is made whole.
local own: any = {}
function MonsterAnim.own(model: any, eye: Vector3, head: Vector3?)
	if own.model ~= model then
		own = { model = model }
	end
	local swept = head ~= nil and own.away == true
	if head == nil then
		own.away = true
	end
	if not swept or (head :: Vector3 - eye).Magnitude < 2 then
		return
	end
	own.away = false
	for _, d in model:GetDescendants() do
		if (d:IsA("BasePart") or d:IsA("Decal")) and (d :: any).LocalTransparencyModifier > 0 and (d :: any).LocalTransparencyModifier < 0.99 then
			(d :: any).LocalTransparencyModifier = 0
		end
	end
end
function MonsterAnim.start(folderName: string?)
    if MonsterAnim.running then return end
    MonsterAnim.running=true
    local retry=setmetatable({},{__mode="k"})
	local HUSH = { sleep = true, heap = true, sit = true, eat = true, scrap = true, guard = true, still = true, walk = true, shout = true, start = true }
	local folder: Instance? = nil
	local function find()
		local world = Workspace:FindFirstChild(folderName or "BitLevelingLive")
		folder = world and world:FindFirstChild("LiveNPCs")
	end
	-- the server's announcements of special attacks (Remotes.HunterLive, fx = "monster")
	task.spawn(function()
		local shared = ReplicatedStorage:WaitForChild("LifeSim", 30)
		local remotes = shared and shared:WaitForChild("Remotes", 30)
		local ev = remotes and remotes:WaitForChild("HunterLive", 60)
		if ev then
			pcall(function()
				ev.OnClientEvent:Connect(function(d)
					if type(d) == "table" and d.fx == "monster" then
						MonsterAnim.fx(d)
					end
				end)
			end)
		end
	end)
	-- (one that goes wrong is left alone for half a second and set up anew: it never stops the others)
	local said: { [string]: boolean } = {}
	local function failed(model: Model, why: any)
		local text = tostring(why)
		if not said[text] then
			said[text] = true
			warn(string.format("[MonsterAnim] %s: %s", model.Name, text))
		end
		-- (never left half seen)
		local r = tracked[model]
		for _, d in r and (r.veiled or 0) > 0 and r.veilParts or {} do
			if d.LocalTransparencyModifier < 0.99 then
				d.LocalTransparencyModifier = 0
			end
		end
		tracked[model] = false
		retry[model] = os.clock() + 0.5
	end
	local function move(model: Model, r: any, dt: number, t: number)
		local ok, why = pcall(animate, r, dt, t)
		if not ok then
			failed(model, why)
		end
	end
	local human=require(script.Parent.StreetMotion)
    RunService.RenderStepped:Connect(MonsterAnim.stepFx)
    RunService.PreSimulation:Connect(function(dt)
		if not folder or not folder.Parent then
			find()
			if not folder then
				return
			end
		end
		local cam = Workspace.CurrentCamera
		local eye = cam and cam.CFrame.Position or Vector3.zero
		local ahead = cam and cam.CFrame.LookVector or Vector3.zero
		local t = os.clock()
		local mine: any = Players.LocalPlayer
		mine = mine and mine.Character and mine.Character:FindFirstChild("HumanoidRootPart")
		local head = if mine and cam and cam.CameraType ~= Enum.CameraType.Scriptable then mine.CFrame.Position + Vector3.new(0, 1.2, 0) else nil
		local me = Players.LocalPlayer
		if me and me.Character then
			pcall(MonsterAnim.own, me.Character, eye, head)
		end
		pcall(function()
			MonsterAnim.stones(game:GetService("CollectionService"):GetTagged("SeeThrough"), eye, head, dt)
		end)
		for _, p in Players:GetPlayers() do
			if p ~= Players.LocalPlayer and p.Character then
				pcall(MonsterAnim.veilPerson, p.Character, eye, head, dt, t)
			end
		end
		for _, model in (folder :: Instance):GetChildren() do
			if model:IsA("Model") and not model:GetAttribute("Gait") then
				pcall(MonsterAnim.veilPerson, model, eye, head, dt, t)
			end
			if model:IsA("Model") and model:GetAttribute("Colossus") then
				local CA = colossusAnim()
				if CA then
					pcall(CA.drive, model, dt, t, eye)
				end
			elseif model:IsA("Model") and model:GetAttribute("StreetRig") then
				local ok, why = pcall(human, model, eye, dt, t)
				if not ok and not said[tostring(why)] then
					said[tostring(why)] = true
					warn(string.format("[MonsterAnim] %s: %s", model.Name, tostring(why)))
				end
            elseif model:IsA("Model") and model:GetAttribute("Gait") then
				local r = tracked[model]
                if r==false and t>=(retry[model] or 0) then r=nil end
                if r and (not r.root.Parent or model.PrimaryPart and model.PrimaryPart~=r.root or r.top[1] and not r.top[1].Parent) then r=nil end -- (or its body was changed under it)
				-- (a boss that put its look on after it was first seen: rigged again, with its look's joints; and
				-- one that was made bigger since, or whose last joints have come)
				if r and (r.look ~= model:GetAttribute("BossLook") or (r.short and t >= r.short) or (t - r.rigT > 0.25 and math.abs(r.root.Size.Y - r.tall) > 0.01)) then
					r = anew(r)
					tracked[model] = r
					if not r then
						retry[model] = t + 0.5
					end
				end
				if r == nil then
					retry[model] = t + 0.5
					local ok, first = pcall(MonsterAnim.rig, model)
					if not ok then
						failed(model, first)
					end
					r = ok and first or false
					tracked[model] = r
					-- a monster that comes into view: most of them let you know (in a moment: what it is up to is known by then)
					if r and math.random() < 0.6 then
						r.greets = t + 0.5
					end
				end
				if r and r.greets and t >= r.greets and filmed() then
					r.greets = t + 0.4 + math.random() * 1.6 -- (a scene has the camera: its silence is its own. After it, not all at once)
				elseif r and r.greets and t >= r.greets then
					r.greets = nil
					-- (one that sleeps, eats or keeps watch hasn't seen you, and has nothing to say)
					if not HUSH[model:GetAttribute("PackAct") or ""] and not model:GetAttribute("Asleep") and not model:GetAttribute("Disguised") then
						voice(model, "aggro")
					end
				end
				if r then
					local dist = (r.root.CFrame.Position - eye).Magnitude
					local far = if r.showOf == "the_system" then 800 else FAR -- (it hangs 290 studs off, and watches)
					if dist < 60 or r.veiled ~= nil and r.veiled > 0 then
						local ok, why = pcall(MonsterAnim.veil, r, eye, head, dt, t)
						if not ok then
							failed(model, why)
						end
					end
					-- (behind the camera: fifteen times a second is enough, its steps and its voice go on)
					local unseen = dist > 16 + r.size * 8 and (r.root.CFrame.Position - eye):Dot(ahead) < -dist * 0.15
					if not unseen and (dist < NEAR or (dist<far and model:GetAttribute("Boss"))) then
						move(model, r, dt + (r.skipped or 0), t)
						r.skipped = 0
					elseif dist < far then
						-- (further off: every other frame, with the time that passed)
						r.skipped = (r.skipped or 0) + dt
						if r.skipped>=(if unseen then 1/15 else 1/30)-.0001 then
							move(model, r, math.min(0.14, r.skipped), t)
							r.skipped = 0
						end
					end
				end
			end
		end
	end)
end

return MonsterAnim
