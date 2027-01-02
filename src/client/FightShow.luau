--[[
	WHAT MAKES A FIGHT LOOK LIKE ONE WORTH WATCHING (BitLeveling, client): what is laid over the blows and the dodges
	that are already there. It decides nothing and knows nothing the screen doesn't.

	  heat         how well it is going, 0 to 1: up with every blow that lands, a finisher, a kill, a perfect dodge;
	               down when you are struck and a while after the last blow. The blows' light, the ghosts behind a dodge
	               and the sparks off the weapon grow with it
	  a dodge      a row of ghosts in the pose the body was in, in the weapon's own colour; its weapon drawing light;
	               the wind at the take-off, dust where it lands, two scratches of it where it skids
	  a perfect dodge   the body hangs in the air, the foes with it, the world goes dark and blue behind the two of you
	  the last of a string   one long cut of light through what was struck, the world dark for a blink, the wind over the floor
	  the last of a pack     the moment held, the camera round you (client/FightCam)

		FightShow.dodge(model, dir, kind, from, mine)     (client/MoveFx's hook dashAfterimage)
		FightShow.perfect(at)                             yours (fx "dodged" with counter)
		FightShow.landed({ at, line, dir, color, force, ender, heavy, crit, kill, counter, step })     yours
		FightShow.counter(at)                             yours (fx "dodged" with riposte)
		FightShow.last(at)                                yours (client/HitFeel.lastOne)
		FightShow.hurt()                                  you were struck
		FightShow.heat() -> number
]]
local FightShow = {}

local Theme = require(script.Parent:WaitForChild("UI"):WaitForChild("Theme"))
local BLUE = Theme.tint.blue
local WHITE = Color3.new(1, 1, 1)
FightShow.GHOSTS = { high = 5, mid = 4, low = 2 }
FightShow.GHOST_GAP = 0.055
-- (THE FLASH IN A DODGE, the owner: "C to dodge also has some weird flash to it". Each ghost was drawn bright, a little
-- bigger than the body, in the very place the body still stood: for a moment the Hunter was a glowing box, five times
-- over. Now a ghost is only shown once the body is this far from where it was taken, and it is a dim one)
FightShow.GHOST_CLEAR = 2.6
FightShow.COOL_AFTER, FightShow.COOLS = 2.6, 0.3 -- (seconds of quiet, and how much of it goes each second then)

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
function FightShow.use(t: any)
	for k, v in t do
		mods[k] = v
	end
end
local function try(what: string, f: any, ...: any)
	local ok, err = pcall(f, ...)
	if not ok then
		warn("[FightShow] " .. what .. ": " .. tostring(err))
	end
end

-- ── heat ──
local hot, hotAt = 0, -100
function FightShow.heat(): number
	return math.clamp(hot - math.max(0, os.clock() - hotAt - FightShow.COOL_AFTER) * FightShow.COOLS, 0, 1)
end
local function warm(by: number)
	hot = math.clamp(FightShow.heat() + by, 0, 1)
	if by > 0 then
		hotAt = os.clock()
	end
end
function FightShow.hurt()
	local h = FightShow.heat()
	hot, hotAt = math.max(0, h - 0.22), os.clock()
end
function FightShow._cool() -- (tests)
	hot, hotAt = 0, -100
end

local function colorOf(model: any): Color3
	local F = mod("CombatFx")
	local el = model:GetAttribute("WeaponElement")
	if F and type(el) == "string" and el ~= "none" and el ~= "physical" then
		local okP, pal = pcall(F.palette, el)
		if okP and pal and typeof(pal.core) == "Color3" then
			return pal.core
		end
	end
	return BLUE
end
FightShow.colorOf = colorOf

-- ── a dodge ──
-- the shape of the body as it stands now, shown where it stood as soon as it is out of it
local BLACK = Color3.new(0, 0, 0)
local function behind(F: any, model: any, root: any, color: Color3, life: number)
	if not root.Parent then
		return
	end
	local at = root.Position
	local pose = if F.poseOf then F.poseOf(model) else nil
	local tries = 0
	local function show()
		tries += 1
		if not root.Parent then
			return
		elseif (root.Position - at).Magnitude >= FightShow.GHOST_CLEAR then
			F.afterimage(model, color, life, at, pose)
		elseif tries < 8 then
			F.later(0.03, show)
		end
	end
	F.later(0.03, show)
end
function FightShow.dodge(model: any, dir: Vector3?, kind: string, from: Vector3?, mine: boolean?)
	local F = mod("CombatFx")
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if not F or not root then
		return
	end
	local q = F.quality()
	if not q.effects then
		return
	end
	local start = from or root.Position
	local color = colorOf(model)
	local tier = if F.tier then F.tier() else "mid"
	local n = if q.low or tier == "low" then FightShow.GHOSTS.low elseif tier == "high" then FightShow.GHOSTS.high else FightShow.GHOSTS.mid
	n = if mine then n + (if FightShow.heat() > 0.6 and not q.low then 1 else 0) else math.min(2, n)
	-- (each where the body was, as it was; the first the darkest, and they go out one after another)
	for i = 0, n - 1 do
		local function ghost()
			behind(F, model, root, color:Lerp(BLACK, 0.45 - 0.2 * i / n), 0.2 + 0.03 * i)
		end
		if i == 0 then
			try("ghost", ghost)
		else
			F.later(i * FightShow.GHOST_GAP, ghost)
		end
	end
	local P = mod("PlayerAnim")
	local clip = P and P.dodgeClip and P.dodgeClip(model)
	local long = if clip then clip.time else 0.34
	local function feet(): Vector3
		local p = root.Position
		return Vector3.new(p.X, p.Y - 2.8, p.Z)
	end
	local flat = if dir and Vector3.new(dir.X, 0, dir.Z).Magnitude > 0.05 then Vector3.new(dir.X, 0, dir.Z).Unit else root.CFrame.LookVector
	local aside = Vector3.new(-flat.Z, 0, flat.X)
	if kind ~= "airdash" then
		F.safe("dust", start - Vector3.new(0, 2.8, 0), 1.1, if mine then 7 else 4)
	end
	-- the line of it, once it has gone most of its way
	F.later(0.13, function()
		if root.Parent then
			local to = root.Position
			if (to - start).Magnitude > 3 then
				F.safe("streak", start + Vector3.new(0, 0.9, 0) + aside * 0.5, to + Vector3.new(0, 0.5, 0) + aside * 0.5, color:Lerp(BLACK, 0.3), 0.2, 0.2)
				F.safe("streak", start - Vector3.new(0, 1.1, 0) - aside * 0.6, to - Vector3.new(0, 1.3, 0) - aside * 0.6, color:Lerp(BLACK, 0.15), 0.12, 0.18)
			end
		end
	end)
	if clip and kind ~= "airdash" then
		if clip.skid then
			for i = 0, 3 do
				F.later((clip.skid + 0.1 * i) * long, function()
					if root.Parent then
						F.safe("dust", feet() - flat * 0.6 + aside * (if i % 2 == 0 then 0.9 else -0.9), 0.9, 3)
					end
				end)
			end
		end
		if clip.lands then
			F.later(clip.lands * long, function()
				if root.Parent then
					F.safe("dust", feet(), 1.1, if mine then 6 else 3)
				end
			end)
		end
	end
	if mine then
		local Cam = mod("FightCam")
		if Cam then
			try("camera", Cam.dodge, flat, kind)
		end
	end
end

-- ── a perfect dodge ──
FightShow.HANG, FightShow.HANG_AT = 0.5, 0.28 -- (seconds, and how fast the body goes on meanwhile)
function FightShow.perfect(at: Vector3)
	local F, P = mod("CombatFx"), mod("PlayerAnim")
	local player = game:GetService("Players").LocalPlayer
	local ch = player and player.Character
	if not F then
		return
	end
	warm(0.3)
	local q = F.quality()
	if not q.effects then
		return
	end
	local color = if ch then colorOf(ch) else BLUE
	F.slowmo(FightShow.HANG, 0.3)
	local Post = mod("PostFx")
	if Post then
		try("dim", Post.dim, 0.5, FightShow.HANG * 0.9, BLUE)
	end
	if q.reduced then
		return
	end
	if P and ch then
		if P.slow then
			try("slow", P.slow, ch, FightShow.HANG, FightShow.HANG_AT)
		end
		for i = 0, (if q.low then 1 else 3) do
			F.later(0.02 + i * 0.11, function()
				local root = ch:FindFirstChild("HumanoidRootPart")
				if ch.Parent and root then
					behind(F, ch, root, color:Lerp(BLACK, 0.25), 0.4)
				end
			end)
		end
	end
	-- (the foes hang with you)
	local MA = mod("MonsterAnim")
	if MA and MA.tracked and MA.hold then
		for i = 0, 1 do
			F.later(i * 0.24, function()
				for model, r in MA.tracked do
					if r.root and r.root.Parent and (r.root.Position - at).Magnitude < 32 then
						MA.hold(model, 0.25)
					end
				end
			end)
		end
	end
	-- (and you stand out of the dark)
	F.safe("light", at + Vector3.new(0, 2, 0), BLUE, 1.3, 5, 13, FightShow.HANG + 0.25)
	F.safe("groundRing", at - Vector3.new(0, 2.8, 0), BLUE, 8, { glow = false, dust = true })
	local Cam = mod("FightCam")
	if Cam then
		try("camera", Cam.beat, "perfect")
	end
end

-- ── a blow of yours that struck ──
function FightShow.landed(o: any)
	local F = mod("CombatFx")
	if not F then
		return
	end
	warm(0.06 + (if o.ender then 0.1 else 0) + (if o.kill then 0.1 else 0) + (if o.counter then 0.15 else 0) + (if o.crit then 0.05 else 0))
	local q = F.quality()
	if not q.effects then
		return
	end
	local Cam = mod("FightCam")
	if Cam then
		try("camera", Cam.blow, o.dir, o)
	end
	local heat = FightShow.heat()
	local force = o.force or 1
	local line = o.line
	if (o.ender or o.counter) and typeof(line) == "Vector3" and line.Magnitude > 0.1 then
		-- one long cut through it, in the way the weapon went (never straight at the eye: that is a dot)
		line = line.Unit
		local cam = workspace.CurrentCamera
		if cam then
			local look = cam.CFrame.LookVector
			line -= look * line:Dot(look) * 0.8
			line = if line.Magnitude > 0.2 then line.Unit else cam.CFrame.RightVector
		end
		local half = 6.5 + force * 1.6 + heat * 2.5
		F.safe("streak", o.at - line * half, o.at + line * half, o.color, 0.85, 0.3)
		if not q.low then
			F.later(0.03, function()
				F.safe("streak", o.at + line * half * 0.75, o.at - line * half * 0.75, WHITE:Lerp(o.color, 0.25), 0.4, 0.22)
			end)
			F.safe("groundRing", Vector3.new(o.at.X, o.floor or o.at.Y - 2.8, o.at.Z), o.color, 7 + force * 1.5, { glow = false, dust = true })
		end
		local Post = mod("PostFx")
		if Post and not q.reduced then
			try("dim", Post.dim, if o.counter then 0.62 else 0.42 + heat * 0.14, if o.counter then 0.2 else 0.11, o.color)
		end
	end
	if heat > 0.45 and not q.low then
		-- (it throws more and more off it)
		F.safe("sparkSpray", o.at, o.color, math.floor(2 + heat * 6), { dir = (o.dir or Vector3.zero) + Vector3.new(0, 0.5, 0), spread = 0.8, speed = 20 + heat * 14, len = 0.8 + heat * 0.5 })
	end
end

-- the blow you answer a perfect dodge with (fx "dodged" with riposte): gold, and the greatest of them
function FightShow.counter(at: Vector3)
	local cam = workspace.CurrentCamera
	local line = if cam then cam.CFrame.RightVector + cam.CFrame.UpVector * 0.55 else Vector3.xAxis
	FightShow.landed({ at = at, line = line, dir = if cam then cam.CFrame.LookVector else nil, color = Theme.tint.gold, force = 2.2, counter = true, heavy = true })
end

-- ── the last of a pack ──
function FightShow.last(at: Vector3)
	local F = mod("CombatFx")
	if not F then
		return
	end
	F.slowmo(0.55, 0.25)
	local q = F.quality()
	if not q.effects or q.reduced then
		return
	end
	local P = mod("PlayerAnim")
	local ch = game:GetService("Players").LocalPlayer.Character
	if P and P.slow and ch then
		try("slow", P.slow, ch, 0.5, 0.3)
	end
	local Post = mod("PostFx")
	if Post then
		try("dim", Post.dim, 0.5, 0.4, BLUE)
	end
	local Cam = mod("FightCam")
	if Cam then
		try("camera", Cam.beat, "last")
	end
end

return FightShow
