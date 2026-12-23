--[[
	THE LAYERED EFFECT COMPOSER (BitLeveling): draws a move's recipe (client/FxRecipes) layer by
	layer and phase by phase, so a move reads as many stacked pieces (a charge pulling in, its
	shape with a glow shell, a muzzle flash, a trail, a hit flash, the element's own impact,
	shockwave rings, debris and dust, what lingers) instead of one shape and a flash.

		FxLayers.init({ root, me, shake = fn(at, amount, radius), characterOf = fn(userId) })
		local M = FxLayers.begin(I, d)     a move starting (I: client/SkillFx's worked-out message)
		FxLayers.windup(M, seconds)        its wind-up over a cast (0: the snap of a move with none)
		FxLayers.release(M)                as it's loosed (the move's own shape is SkillFx's)
		FxLayers.travel(M, from, to, dur)  on its way to where it lands
		FxLayers.impact(M, at, strength)   where it lands (the first landing in full, later ones
		                                   lighter); schedules what lingers after the first
		FxLayers.swing(s)                  a weapon's blow (client/WeaponFx): layered slashes
		FxLayers.cleanup()                 everything pending dropped, every glow taken back
		FxLayers.stats()                   what it drew, dropped and spent (tests, the audit)
		FxLayers.KIND[kind]                the layers themselves, (M, L, at, k) -> ()
		FxLayers.current                   the layer being drawn now (the audit reads it)

	Every layer is drawn through client/CombatFx's pooled pieces (parts, beam rigs, lights,
	emitter banks) and client/FxSprites' textured sprites and planes, so the pools' own caps
	always hold; with no texture built (the place's Mesh / Image APIs setting off) the Neon parts
	and Roblox's own particles carry every layer on their own. The only instances of its own are
	a few pooled Highlights (a caster's body glow on a PC).

	THE BUDGET, by quality (CombatFx.tier()): a layer below its recipe's minimum quality isn't
	drawn (a phone keeps the priority-1 layers and the cheap ones), and a move stops drawing its
	priority 2 and 3 layers once it has spent its share of pieces (CAPS[q].move), the whole
	screen has spent its share this second (CAPS[q].second; priority 3 goes first) or the pools
	are nearly full (PRESSURE: priority 3 from 75%, priority 2 from 92%, whatever filled them, a
	monster's blow as much as a move). Priority-1 layers are cheap and always drawn, so even a
	crowded phone still reads each move in layers.
	Light and shapes only: sparks, dust, energy, never gore.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local CombatFx = require(script.Parent:WaitForChild("CombatFx"))
local FxRecipes = require(script.Parent:WaitForChild("FxRecipes"))

local FxLayers = {}
FxLayers.ROLE = FxRecipes.ROLE
-- pieces (pooled parts, sprites, planes, beam rigs) a move may spend, and the screen a second;
-- Highlights for the casters' body glow. (A move alone spends, on the high tier, 130 an E-rank
-- to 370 an S-rank, 550 at most; any other PC 110 to 270, 450 at most; a phone 60 to 115, 185
-- at most: tools/vfx/layer_audit.luau --nocap. So a move's own cap only stops a runaway, and the
-- screen's a second is what thins a crowded fight.)
FxLayers.CAPS = {
	low = { move = 220, second = 420, highlights = 0 },
	base = { move = 500, second = 950, highlights = 2 },
	high = { move = 640, second = 1500, highlights = 4 },
}
FxLayers.LINGER_AFTER = 0.22 -- (what lingers starts this long after the first landing)
FxLayers.current = nil :: any
FxLayers.gen = 0
FxLayers.MONARCH = {} :: { [string]: Color3 } -- (each Monarch's own colour: client/SkillFx fills it)

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local UP = Vector3.yAxis

local ctx: any = {
	root = nil,
	me = nil,
	shake = nil,
	characterOf = function(_userId: number): Model?
		return nil
	end,
}
function FxLayers.init(opts: any?)
	for k, v in opts or {} do
		ctx[k] = v
	end
end

-- ── what it's spent ──
local stats = { drawn = 0, skipped = 0, byReason = {}, byKind = {}, moves = 0, active = 0, maxMove = 0, peakSecond = 0, highlights = 0 }
local recent: { any } = {} -- { t, n } over the last second
local function clock(): number
	return os.clock()
end
local function perSecond(): number
	local now = clock()
	local sum, keep = 0, {}
	for _, r in recent do
		if now - r.t <= 1 then
			sum += r.n
			table.insert(keep, r)
		end
	end
	recent = keep
	return sum
end
local function spend(n: number)
	if n > 0 then
		table.insert(recent, { t = clock(), n = n })
		stats.peakSecond = math.max(stats.peakSecond, perSecond())
	end
end
local function pieces(): number
	local ok, n = pcall(CombatFx.piecesOut)
	return if ok and type(n) == "number" then n else 0
end
-- client/FxSprites when its textures are built (nil: the Neon parts carry every layer alone)
local function SP(): any
	local ok, S = pcall(CombatFx._sprites)
	return if ok then S else nil
end
function FxLayers.quality(): string
	local ok, t = pcall(CombatFx.tier)
	return if ok and type(t) == "string" and FxLayers.CAPS[t] then t else "base"
end

-- ── timing ──
-- after `t` seconds, unless everything was cleaned up since (or the move was let go)
-- (what it draws then is still the layer's that asked, and charged to the move)
local function after(M: any, t: number, f: () -> ())
	if t <= 0 then
		pcall(f)
		return
	end
	local gen = FxLayers.gen
	local L = FxLayers.current
	task.delay(t, function()
		if FxLayers.gen == gen and not M.dropped then
			local before = pieces()
			local prev = FxLayers.current
			FxLayers.current = L
			pcall(f)
			FxLayers.current = prev
			local got = math.max(0, pieces() - before)
			M.spent += got
			spend(got)
		end
	end)
end
FxLayers.after = after
-- (the same for a whole layer or phase drawn later: draw() charges what that spends itself)
local function defer(M: any, t: number, f: () -> ())
	local gen = FxLayers.gen
	task.delay(t, function()
		if FxLayers.gen == gen and not M.dropped then
			pcall(f)
		end
	end)
end
local EASE = {
	out = { Enum.EasingStyle.Quart, Enum.EasingDirection.Out },
	["in"] = { Enum.EasingStyle.Quad, Enum.EasingDirection.In },
	inOut = { Enum.EasingStyle.Sine, Enum.EasingDirection.InOut },
	back = { Enum.EasingStyle.Back, Enum.EasingDirection.Out },
	linear = { Enum.EasingStyle.Linear, Enum.EasingDirection.Out },
}
local function ease(L: any): (Enum.EasingStyle, Enum.EasingDirection)
	local e = EASE[L.ease or "out"] or EASE.out
	return e[1], e[2]
end

-- ── colours ──
local function col(M: any, which: string?): Color3
	local p = M.pal
	local c
	if which == "glow" then
		c = p.glow
	elseif which == "dark" then
		c = p.dark
	elseif which == "white" then
		c = WHITE:Lerp(p.glow, 0.15)
	elseif which == "hot" then
		c = WHITE:Lerp(p.core, 0.35)
	else
		c = p.core
	end
	if M.tint then
		c = c:Lerp(M.tint, if which == "white" then 0.2 else 0.55)
	end
	return c
end

-- ── a move ──
-- where things are, from SkillFx's worked-out message I (or what a weapon's blow knows)
function FxLayers.begin(I: any, d: any?): any
	local def = I.def or {}
	local recipe = I.recipe or FxRecipes.resolve(def)
	local q = FxLayers.quality()
	local model = nil
	if d and d.player then
		local ok, m = pcall(ctx.characterOf, d.player)
		model = if ok then m else nil
	end
	local M: any = {
		I = I, recipe = recipe, q = q, budget = FxLayers.CAPS[q].move, spent = 0, drawn = 0, skipped = 0,
		el = recipe.element, fxEl = I.el or recipe.element, pal = I.pal, tier = I.tier or recipe.tier,
		dir = I.dir or Vector3.new(0, 0, -1), right = I.right or Vector3.xAxis, floor = I.floor or 0,
		me = I.me == true, model = model, landed = 0, lingered = false, cine = false, dropped = false,
		ground = I.ground, caster = I.caster, at = I.at, to = I.to, monarchColor = def.monarch and FxLayers.MONARCH[def.monarch],
		started = clock(), ends = clock() + 1,
	}
	M.target = (I.targets and I.targets[1]) or (if recipe.self then I.at else I.to)
	stats.moves += 1
	stats.active += 1
	M.live = true
	return M
end
-- the release's message knows more than the cast's did (where it's aimed, what it hits)
function FxLayers.retarget(M: any, I: any)
	if not M then
		return
	end
	M.I = I
	M.dir, M.right, M.floor = I.dir or M.dir, I.right or M.right, I.floor or M.floor
	M.ground, M.caster, M.at, M.to = I.ground or M.ground, I.caster or M.caster, I.at or M.at, I.to or M.to
	M.target = (I.targets and I.targets[1]) or (if M.recipe.self then M.at else M.to)
end
local function hands(M: any): Vector3
	return M.caster() + Vector3.new(0, 1.2, 0) + M.dir * 1.2
end
local function feet(M: any): Vector3
	return M.ground(M.caster())
end
local function weaponTip(M: any): Vector3
	local tip = hands(M) + M.dir * 0.8 + Vector3.new(0, 0.4, 0)
	local m = M.model
	if m then
		pcall(function()
			for _, a in m:GetDescendants() do
				if a:IsA("Attachment") and a.Name == "TrailTop" and a.Parent and a.Parent:IsA("BasePart") then
					tip = (a.Parent.CFrame * a.CFrame).Position
					break
				end
			end
		end)
	end
	return tip
end
FxLayers.hands, FxLayers.feet, FxLayers.weaponTip = hands, feet, weaponTip
local function anchor(M: any, L: any, at: Vector3?): Vector3
	local a = L.at
	if a == "target" then
		return at or M.target
	elseif a == "ground" then
		return M.ground(at or M.target)
	elseif a == "feet" then
		return feet(M)
	elseif a == "caster" then
		return M.caster()
	elseif a == "weapon" then
		return weaponTip(M)
	end
	return at or hands(M)
end

-- a move is let go once what lingers has ended
local function finishAt(M: any, t: number)
	M.ends = math.max(M.ends, clock() + t)
	local gen = FxLayers.gen
	task.delay(t + 0.05, function()
		if FxLayers.gen == gen and M.live and clock() >= M.ends - 1e-3 then
			M.live = false
			stats.active = math.max(0, stats.active - 1)
			stats.maxMove = math.max(stats.maxMove, M.spent)
		end
	end)
end

-- ── drawing one layer ──
local KIND: { [string]: (any, any, Vector3, number) -> () } = {}
FxLayers.KIND = KIND
local function skip(M: any, L: any, why: string)
	M.skipped += 1
	stats.skipped += 1
	stats.byReason[why] = (stats.byReason[why] or 0) + 1
	local _ = L
end
-- how full the pools are now, 0 .. 1 (client/CombatFx's parts, client/FxSprites' sprites):
-- everything on screen counts, a monster's blow as much as a move
local function pressure(): number
	local okR, r = pcall(CombatFx.room)
	local p = if okR and type(r) == "number" then 1 - r else 0
	local S = SP()
	if S and S.counts and S.caps then
		pcall(function()
			local c, cap = S.counts(), S.caps()
			if (cap.sprites or 0) > 0 then
				p = math.max(p, c.sprites / cap.sprites)
			end
		end)
	end
	return p
end
FxLayers.pressure = pressure
-- (the pools this full and the composer drops its priority-3 layers, then its priority-2 ones)
FxLayers.PRESSURE = { [3] = 0.75, [2] = 0.92 }
local function allowed(M: any, L: any): (boolean, string?)
	if (FxRecipes.QUALITY[L.min] or 1) > (FxRecipes.QUALITY[M.q] or 2) then
		return false, "quality"
	end
	if L.pri <= 1 then
		return true
	end
	if M.spent >= M.budget then
		return false, "move"
	end
	local cap = FxLayers.CAPS[M.q].second
	local rate = perSecond()
	if rate >= cap or (L.pri >= 3 and rate >= cap * 0.7) then
		return false, "second"
	end
	if pressure() >= (FxLayers.PRESSURE[math.min(L.pri, 3)] or 1) then
		return false, "pool"
	end
	return true
end
local MoveBeats: any = nil
local function beatsReady(): boolean
	if MoveBeats == nil then
		local ok, m = pcall(function()
			return require(script.Parent:FindFirstChild("MoveBeats") :: any)
		end)
		MoveBeats = if ok and m then m else false
	end
	if not MoveBeats then
		return false
	end
	local ok, yes = pcall(MoveBeats.ready)
	return ok and yes == true
end
local QUIET: { [string]: any } = {}
FxLayers.QUIET = QUIET
local function draw(M: any, L: any, at: Vector3?, strength: number?)
	if L.kind == "core" then
		return -- (the move's own shape: SkillFx draws it)
	end
	local fn = KIND[L.kind]
	if not fn then
		return skip(M, L, "unknown")
	end
	local ok, why = allowed(M, L)
	if not ok then
		return skip(M, L, why or "?")
	end
	local where = anchor(M, L, at)
	local k = (L.scale or 1) * math.clamp(strength or 1, 0.4, 1.8)
	local before = pieces()
	local prev = FxLayers.current
	FxLayers.current = L
	-- (where the move's own beats are drawn as pictures, client/MoveBeats, the layer that said the
	-- same with shells, columns and rings of light gives way to a lighter one, or to nothing)
	local light = if beatsReady() then QUIET[L.kind] else nil
	local okD, err
	if light == true then
		okD = true
	else
		okD, err = pcall(if light then light :: any else fn, M, L, where, k)
	end
	FxLayers.current = prev
	local got = math.max(0, pieces() - before)
	M.spent += got
	spend(got)
	M.drawn += 1
	stats.drawn += 1
	stats.byKind[L.kind] = (stats.byKind[L.kind] or 0) + 1
	if not okD then
		stats.byReason.error = (stats.byReason.error or 0) + 1
		stats.lastError = tostring(err)
	end
end
FxLayers.draw = draw
-- the layers of a phase, each after its own delay (a function that draws one, delayed or not)
local function phase(M: any, name: string, at: Vector3?, strength: number?, filter: ((any) -> boolean)?)
	for _, L in M.recipe.layers do
		if L.phase == name and (not filter or filter(L)) then
			if (L.delay or 0) > 0 then
				defer(M, L.delay, function()
					draw(M, L, at, strength)
				end)
			else
				draw(M, L, at, strength)
			end
		end
	end
end

-- ── the phases ──
function FxLayers.windup(M: any, seconds: number?)
	if not M then
		return
	end
	local t = seconds or 0
	M.windupT = if t > 0 then t else nil
	phase(M, "windup")
	finishAt(M, math.max(t, 0.2) + 1)
end
function FxLayers.release(M: any)
	if not M then
		return
	end
	M.released = clock()
	phase(M, "release")
	finishAt(M, 1.2)
end
function FxLayers.travel(M: any, from: Vector3, to: Vector3, dur: number)
	if not M then
		return
	end
	M.path = { from = from, to = to, dur = math.max(0.12, dur), t0 = clock() }
	phase(M, "travel")
	finishAt(M, M.path.dur + 1)
end
-- where it lands: the first landing draws every impact layer and starts what lingers; a later
-- one (another target, the next bolt) only the hit flash and the element's own impact, lighter
function FxLayers.impact(M: any, at: Vector3, strength: number?)
	if not M then
		return
	end
	M.landed += 1
	local first = M.landed == 1
	if first then
		phase(M, "impact", at, strength)
		M.lingered = true
		local lingerT = 0
		for _, L in M.recipe.layers do
			if L.phase == "linger" then
				lingerT = math.max(lingerT, (L.delay or 0) + (L.dur or 1))
			end
		end
		defer(M, FxLayers.LINGER_AFTER, function()
			phase(M, "linger", at, strength)
		end)
		finishAt(M, FxLayers.LINGER_AFTER + lingerT + 0.4)
	else
		phase(M, "impact", at, (strength or 1) * 0.75, function(L)
			return L.pri <= 1 and L.kind ~= "shockwave"
		end)
		finishAt(M, 0.6)
	end
end
-- a move that's gone (a new one replaced its construct): nothing more of it draws
function FxLayers.drop(M: any)
	if M then
		M.dropped = true
	end
end

-- ══ THE LAYERS ══════════════════════════════════════════════════════════════════════
-- (each draws through CombatFx's pools)
local function puffAt(name: string, at: Vector3, n: number, color: Color3, s: number)
	CombatFx.puff(name, CFrame.new(at), n, color, s)
end
local function tierN(M: any, base: number, per: number): number
	return math.max(1, math.floor(base + M.tier * per + 0.5))
end
-- the point along the move's way at u (0 its hands .. 1 where it lands)
local function along(M: any, u: number): Vector3
	local p = M.path
	if not p then
		return hands(M):Lerp(M.target, u)
	end
	return p.from:Lerp(p.to, u)
end
local function pathDur(M: any, L: any): number
	return if M.path then M.path.dur else (L.dur or 0.25)
end
-- a thin bar of light from a to b (a tendril's segment, a spiral's streak)
local function bar(a: Vector3, b: Vector3, color: Color3, width: number, life: number, material: Enum.Material?, fadeTo: number?)
	local len = (b - a).Magnitude
	if len < 0.05 then
		return
	end
	CombatFx.tweenPart(nil, { Size = Vector3.new(width, width, len), CFrame = CFrame.lookAt((a + b) / 2, b), Color = color, Material = material or Enum.Material.Neon, Transparency = 0.05 }, life,
		{ Size = Vector3.new(width * 0.3, width * 0.3, len * (fadeTo or 0.6)), Transparency = 1 }, { style = Enum.EasingStyle.Quad, dir = Enum.EasingDirection.In })
end
-- a column of light standing at `base`, `h` tall, swelling then thinning away
local function column(base: Vector3, h: number, width: number, color: Color3, life: number, o: any?)
	local mid = base + Vector3.new(0, h / 2, 0)
	CombatFx.tweenPart(Enum.PartType.Cylinder, { Size = Vector3.new(h * 0.3, width * 0.3, width * 0.3), CFrame = CFrame.new(base + Vector3.new(0, h * 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = (o and o.material) or Enum.Material.Neon, Transparency = (o and o.t0) or 0.15 }, life * 0.3,
		{ Size = Vector3.new(h, width, width), CFrame = CFrame.new(mid) * CFrame.Angles(0, 0, math.rad(90)) }, { style = Enum.EasingStyle.Quart, after = { life * 0.7, { Size = Vector3.new(h * 1.1, width * 0.08, width * 0.08), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In } })
end

-- ── the lighter ones (client/MoveBeats carries the flash, the body, the ring and the floor) ──
for _, name in { "glowShell", "pulseShell", "beacon", "shockwave", "debris", "flameBurst", "iceShards", "forkStrike", "spiral", "rockChunks", "splash", "lightRays", "tendrils", "bubbleCloud", "runeBurst", "bloom", "pulseRings", "crossCut", "groundCrack", "surge", "halo", "zoneMark" } do
	QUIET[name] = true
end
-- a circle of signs is a caster's: under a mage or a healer, or a move of mana, light or void. Any
-- other Hunter braces: the dust drawn in round their feet
local SIGNS = { mana = true, holy = true, void = true, life = true }
local function signs(M: any): boolean
	local class = M.I and ((M.I.d and M.I.d.casterClass) or (M.I.def and M.I.def.class))
	return class == "mage" or class == "healer" or SIGNS[M.el] == true
end
QUIET.glyph = function(M, L, at, k)
	local S = SP()
	if not S then
		return
	end
	local t = if M.windupT and L.phase == "windup" then M.windupT + 0.2 else (L.dur or 0.45)
	local core, glow = col(M, "core"), col(M, "glow")
	local R = (1.7 + M.tier * 0.3) * math.clamp(k, 0.8, 1.2)
	if signs(M) then
		S.plane(if M.tier >= 4 then "magic_circle" else "glyph_ring", { at = at + Vector3.new(0, 0.04, 0), normal = UP, life = t, size = { { 0, R * 1.1 }, { 0.25, R * 2 }, { 1, R * 2.1 } }, alpha = { { 0, 0 }, { 0.2, 0.7 }, { 0.8, 0.6 }, { 1, 0 } }, color = core, bright = 1.3, rot = math.random() * 360, spin = 40 })
	else
		S.plane("shockring", { at = at + Vector3.new(0, 0.05, 0), normal = UP, life = t, size = { { 0, R * 3.4 }, { 1, R * 1.1 } }, alpha = { { 0, 0 }, { 0.3, 0.55 }, { 1, 0.8 } }, color = glow, bright = 1.3, rot = math.random() * 360, spin = -120 })
		CombatFx.dustKick(at, math.floor(2 + M.tier * 0.7), 1.1)
	end
	if L.closing then
		S.plane("ring", { at = at + Vector3.new(0, 0.06, 0), normal = UP, life = t, size = { { 0, 18 + M.tier * 2 }, { 1, 4 } }, alpha = { { 0, 0 }, { 0.4, 0.6 }, { 1, 0.9 } }, color = glow, bright = 1.5 })
	end
	CombatFx.light(at + Vector3.new(0, 1, 0), glow, 1.6, 6 + M.tier, 9 + M.tier * 1.5, t)
end
-- loosed: a hard little star at the hands, and the air opening the way it goes
QUIET.muzzle = function(M, L, at, k)
	local S = SP()
	local core, glow = col(M, "core"), col(M, "glow")
	if S then
		local R = (0.9 + M.tier * 0.2) * k
		S.emit("hitstar", { at = at, life = 0.09, size = { { 0, R * 1.3 }, { 1, R * 2.3 } }, alpha = { { 0, 1 }, { 1, 0.2 } }, color = WHITE:Lerp(core, 0.3), bright = 2, rot = math.random() * 360 })
		if M.recipe.travels then
			S.plane("shockring", { at = at + M.dir * 0.8, normal = M.dir, faceCamera = true, delay = 0.02, life = 0.22, size = { { 0, R * 0.8 }, { 0.4, R * 2.8 }, { 1, R * 3.4 } }, alpha = { { 0, 0.9 }, { 1, 0 } }, color = glow, bright = 1.6, rot = math.random() * 360 })
		end
	end
	CombatFx.sparkSpray(at, core, 2 + math.floor(M.tier / 2), { dir = M.dir, spread = 0.35, speed = 14, len = 0.7 })
	CombatFx.light(at, core, 3 + M.tier * 0.8, 5, 9 + M.tier * 1.5, 0.22)
end
-- where it lands: only what the body and the camera do about it (the picture of it is the move's)
QUIET.hitFlash = function(M, L, at, k)
	local cue = L.cue or {}
	if M.landed > 1 then
		return
	end
	if cue.quake and ctx.shake then
		pcall(ctx.shake, at, 1.6 + M.tier * 0.35, 90 + M.tier * 12)
	elseif cue.shake and ctx.shake then
		pcall(ctx.shake, at, 0.4 + M.tier * 0.24 + (if cue.awakened then 0.4 else 0), 40 + M.tier * 10)
	end
	if cue.hitstop and M.me then
		pcall(CombatFx.hitstop, CombatFx.hitstopFor(0.8 + M.tier * 0.3))
	end
	if cue.cinematic and not M.cine and not (M.I and M.I.cine) then
		M.cine = true
		if M.I then
			M.I.cine = true
		end
		pcall(CombatFx.cinematic, at, col(M, "core"), { mine = M.me, ult = M.recipe.ult, floor = M.floor, tier = M.tier })
	end
end
-- a guard: plates of it round the body, not a ball
QUIET.shell = function(M, L, at, k)
	pcall(MoveBeats.shell, { pal = { core = col(M, "core"), glow = col(M, "glow"), dark = col(M, "dark") } }, at - Vector3.new(0, 2.6, 0), 2.5 * k, L.dur or 0.8)
end
QUIET.gather = function(M, L, at, k)
	local t = if M.windupT then M.windupT else (L.dur or 0.12)
	local glow, core = col(M, "glow"), col(M, "core")
	CombatFx.gather(at + Vector3.new(0, 0.3, 0), glow, tierN(M, 4, 1), (2.6 + M.tier * 0.35) * math.clamp(k, 0.8, 1.4), t)
	CombatFx.charge(weaponTip(M), core, math.max(0.1, t), (0.5 + M.tier * 0.1) * math.clamp(k, 0.8, 1.3))
end
-- light going up off the feet: a few thin lines of it, each its own height
QUIET.risingLight = function(M, L, at, k)
	local glow = col(M, "glow")
	for i = 1, 2 + math.floor(M.tier / 2) do
		local a = i * 2.4
		local p = at + Vector3.new(math.cos(a), 0, math.sin(a)) * (0.9 + (i % 3) * 0.5)
		after(M, i * 0.035, function()
			CombatFx.streak(p, p + Vector3.new(0, (3 + (i % 3) * 1.6 + M.tier * 0.5) * k, 0), glow, 0.18, 0.4)
		end)
	end
	CombatFx.motes(at + Vector3.new(0, 0.5, 0), glow, 4 + M.tier, k)
end

-- ── the wind-up ──
-- the element drawn in to the hands, the weapon's charge swelling, motes pulled inward
KIND.gather = function(M, L, at, k)
	local t = if M.windupT then M.windupT else (L.dur or 0.12)
	local glow, core = col(M, "glow"), col(M, "core")
	CombatFx.gather(at + Vector3.new(0, 0.3, 0), glow, tierN(M, 6, 2), (3 + M.tier * 0.45) * math.clamp(k, 0.8, 1.4), t)
	CombatFx.charge(weaponTip(M), core, math.max(0.1, t), (0.6 + M.tier * 0.12) * math.clamp(k, 0.8, 1.3))
	local steps = math.max(1, math.floor(t / 0.15))
	for i = 0, steps - 1 do
		after(M, i * 0.15, function()
			puffAt("inward", at, 4 + M.tier, glow, 0.6 + M.tier * 0.08)
		end)
	end
end
-- the magic circle: turning at the feet over the cast (or opening with the release), a second
-- one standing in front of a big move, a ring closing in on an ultimate; motes rising off it
KIND.glyph = function(M, L, at, k)
	local t = if M.windupT and L.phase == "windup" then M.windupT + 0.2 else (L.dur or 0.45)
	local core, glow = col(M, "core"), col(M, "glow")
	CombatFx.glyph(at, core, (2.2 + M.tier * 0.55) * math.clamp(k, 0.8, 1.3), t, { spin = 0.22 + M.tier * 0.05 })
	if L.front then
		CombatFx.glyph(hands(M) + M.dir * 2.3 + Vector3.new(0, 0.4, 0), glow, 1 + M.tier * 0.2, math.max(0.2, t - 0.05), { normal = M.dir, spin = -0.7 })
	end
	if L.closing then
		CombatFx.shockRing(at, glow, 6 + M.tier, { r0 = 9 + M.tier, dur = t, width = 0.3, thick = 0.05, transparency = 0.3 })
	end
	for i = 0, math.max(1, math.floor(t / 0.2)) - 1 do
		after(M, i * 0.2, function()
			puffAt("motes", at + Vector3.new(0, 0.3, 0), 3 + M.tier, glow, 0.8)
		end)
	end
	CombatFx.light(at + Vector3.new(0, 1, 0), glow, 2, 8 + M.tier * 2, 12 + M.tier * 2, t)
end
-- the caster's body glows (a pooled Highlight on its character; a shell of light without one)
local hlPool: { any } = {}
local function newHighlight(): Highlight?
	local ok, hl = pcall(function()
		local x = Instance.new("Highlight")
		x.Name = "FxBodyGlow"
		x.DepthMode = Enum.HighlightDepthMode.Occluded
		x.Enabled = false
		return x
	end)
	return if ok then hl else nil
end
local function takeHighlight(model: Instance): any?
	local cap = FxLayers.CAPS[FxLayers.quality()].highlights
	if cap <= 0 then
		return nil
	end
	local pick, busy = nil, 0
	for _, h in hlPool do
		if h.busy then
			busy += 1
		elseif not pick then
			pick = h
		end
	end
	if busy >= cap then
		return nil
	end
	if not pick then
		local hl = newHighlight()
		if not hl then
			return nil
		end
		pick = { hl = hl, busy = false, gen = 0 }
		table.insert(hlPool, pick)
	end
	-- (a Highlight given back to a character that has since gone went with it: a new one)
	local ok = pcall(function()
		pick.hl.Adornee = model
		pick.hl.Parent = model
		pick.hl.Enabled = true
	end)
	if not ok then
		pcall(function()
			pick.hl:Destroy()
		end)
		local hl = newHighlight()
		if not hl or not pcall(function()
			hl.Adornee = model
			hl.Parent = model
			hl.Enabled = true
		end) then
			return nil
		end
		pick.hl = hl
	end
	pick.busy = true
	pick.gen += 1
	stats.highlights += 1
	return pick
end
-- (each step on its own: a character gone, or an Adornee that can't be cleared, still lets the
-- glow be taken off and put back)
local function stowHighlight(hl: any)
	pcall(function()
		hl.Enabled = false
	end)
	pcall(function()
		hl.Parent = nil
	end)
	pcall(function()
		hl.Adornee = nil
	end)
end
local function giveHighlight(h: any, gen: number)
	if h.gen ~= gen then
		return
	end
	h.busy = false
	stowHighlight(h.hl)
end
KIND.bodyGlow = function(M, L, at, k)
	local glow, core = col(M, "glow"), col(M, "core")
	local t = (if M.windupT then M.windupT else 0) + (L.dur or 0.6)
	local h = M.model and takeHighlight(M.model)
	if h then
		local gen = h.gen
		h.hl.FillColor = core
		h.hl.OutlineColor = glow
		h.hl.FillTransparency = 1
		h.hl.OutlineTransparency = 1
		pcall(function()
			TweenService:Create(h.hl, TweenInfo.new(math.min(0.25, t * 0.4), Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FillTransparency = 0.55, OutlineTransparency = 0.05 }):Play()
			TweenService:Create(h.hl, TweenInfo.new(t * 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, t * 0.5), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
		end)
		after(M, t + 0.05, function()
			giveHighlight(h, gen)
		end)
		task.delay(t + 0.5, function()
			giveHighlight(h, gen)
		end)
	else
		CombatFx.sphere(at + Vector3.new(0, 0.5, 0), glow, 1.6, 2.3 * k, t, Enum.Material.ForceField, 0.35)
	end
	CombatFx.glowAt(at + Vector3.new(0, 0.6, 0), glow, 3.2 * k, t, { bright = 1.6 })
end

-- ── the release ──
-- a white-hot flash at the hands in a coloured shell, sparks thrown the way it goes, a light, and
-- (from D) a ring off the feet
KIND.muzzle = function(M, L, at, k)
	local core, glow = col(M, "core"), col(M, "glow")
	CombatFx.coreFlash(at, core, 0.55 + M.tier * 0.17, 0.16)
	CombatFx.needles(at, glow, 2 + M.tier, { dir = M.dir, spread = 0.55, len = 1, speed = 3.5, width = 0.07, dur = 0.18 })
	CombatFx.light(at, core, 3 + M.tier, 6, 10 + M.tier * 2, 0.3)
	if L.ring then
		CombatFx.shockRing(feet(M), glow, 2 + M.tier * 0.55, { dur = 0.32, width = 0.16 + M.tier * 0.03, thick = 0.05 })
	end
	if M.recipe.travels then
		-- (a launch: a ring standing across the way it goes)
		CombatFx.shockRing(at + M.dir * 0.6, WHITE:Lerp(glow, 0.4), 0.9 + M.tier * 0.25, { r0 = 0.3, dur = 0.2, width = 0.12, thick = 0.04, normal = M.dir, segs = 10 })
	end
end
-- a soft glow shell round the move's own shape (its line, column, sphere, arc or ground)
KIND.glowShell = function(M, L, at, k)
	local glow, core = col(M, "glow"), col(M, "core")
	local shell = L.shell or "sphere"
	local d = L.dur or 0.35
	if shell == "line" then
		-- (a soft tube of light round the line, swelling and thinning away, and a glow along it)
		local a, b = hands(M), M.target
		local len = (b - a).Magnitude
		if len > 0.5 then
			local w = (0.8 + M.tier * 0.12) * k
			local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0)
			CombatFx.tweenPart(Enum.PartType.Cylinder, { Size = Vector3.new(len, w * 0.5, w * 0.5), CFrame = cf, Color = glow, Material = Enum.Material.ForceField, Transparency = 0.3 }, d,
				{ Size = Vector3.new(len, w * 1.7, w * 1.7), Transparency = 1 }, { style = Enum.EasingStyle.Quart })
		end
		for u = 0.25, 0.85, 0.3 do
			CombatFx.glowAt(a:Lerp(b, u), glow, (1.2 + M.tier * 0.15) * k, d * 1.2, { bright = 1.1 })
		end
	elseif shell == "column" then
		local g = M.ground(M.target)
		column(g, 8 + M.tier * 2, (2 + M.tier * 0.4) * k, glow, d + 0.2, { material = Enum.Material.ForceField, t0 = 0.3 })
		CombatFx.glowAt(g + Vector3.new(0, 2, 0), glow, (4 + M.tier * 0.6) * k, d * 1.3, { bright = 1.5 })
	elseif shell == "arc" then
		local c = hands(M)
		local cf = CFrame.lookAt(c, c + M.dir) * CFrame.Angles(0, 0, math.rad(math.random(-25, 25)))
		CombatFx.slashArc(cf * CFrame.new(0, 0, 0.4), { radius = (3.6 + M.tier * 0.35) * k, span = 175, width = (1.5 + M.tier * 0.2) * k, color = glow, core = core, dur = d, sweep = 0.08, plane = false })
	elseif shell == "ground" then
		local g = M.ground(M.target)
		local r = math.clamp((M.I.radius or 10) * 0.6, 3, 14)
		CombatFx.ringPlane(g, glow, r * 0.3, r, d * 1.6, UP, { tex = "ring_soft", bright = 1.6 })
		CombatFx.emitAt("groundGlow", CFrame.new(g + Vector3.new(0, 0.15, 0)), 1, glow, r * 0.7)
	else
		local c = if M.recipe.self then M.caster() else M.target
		CombatFx.sphere(c, glow, 1.2 * k, (3 + M.tier * 0.5) * k, d, Enum.Material.ForceField, 0.3)
		CombatFx.glowAt(c, glow, (4 + M.tier * 0.5) * k, d * 1.2, { bright = 1.5 })
	end
end
-- the family's own: a shell of the element bursting off the caster (a nova, a shockwave)
-- (where it bursts: round the caster, or where it's aimed for an eruption or implosion; a cone's
-- ring stands across the way it goes, the others' lie flat)
KIND.pulseShell = function(M, L, at, k)
	local core = col(M, "core")
	local r = math.clamp((M.I.radius or 12) * 0.7, 4, 18)
	local c = if M.recipe.self then M.caster() else M.target
	CombatFx.sphere(c, core, 1.2, r * k, L.dur or 0.35, Enum.Material.ForceField, 0.25)
	local cone = M.recipe.shape == "cone"
	CombatFx.shockRing(if cone then c else M.ground(c) + Vector3.new(0, 0.3, 0), WHITE:Lerp(core, 0.5), r * 0.55 * k, { dur = 0.3, width = 0.2, thick = 0.05, normal = if cone then M.dir else UP })
end
-- afterimages of the caster left where it was (a dash, a cut), and speed lines off it
KIND.afterimage = function(M, L, at, k)
	local glow = col(M, "glow")
	CombatFx.afterimage(M.model, glow, L.dur or 0.4, at)
	after(M, 0.06, function()
		CombatFx.afterimage(M.model, col(M, "core"), (L.dur or 0.4) * 0.8, at + M.dir * 1.5)
	end)
	CombatFx.puff("jet", CFrame.lookAt(at, at - M.dir), 5 + M.tier, glow, 0.7 * k)
end
-- a sky move's mark where it'll land: a circle on the ground and a thin shaft from above
KIND.skyMark = function(M, L, at, k)
	local glow = col(M, "glow")
	local t = if M.windupT and L.phase == "windup" then M.windupT + 0.15 else (L.dur or 0.5)
	local g = M.ground(M.target)
	CombatFx.glyph(g, glow, math.clamp((M.I.radius or 8) * 0.55, 2.5, 10) * k, t, { spin = -0.3 })
	column(g, 22, 0.35 * k, glow, t, { t0 = 0.4 })
end
-- a pillar of light where it landed (the sky answering; a construct arriving)
KIND.beacon = function(M, L, at, k)
	local glow, core = col(M, "glow"), col(M, "core")
	column(at, 16 + M.tier * 3, (2.2 + M.tier * 0.3) * k, WHITE:Lerp(glow, 0.4), L.dur or 0.6)
	column(at, 10 + M.tier * 2, (3.6 + M.tier * 0.4) * k, core, (L.dur or 0.6) * 0.8, { material = Enum.Material.ForceField, t0 = 0.35 })
	CombatFx.light(at + Vector3.new(0, 3, 0), core, 6, 12, 26, L.dur or 0.6)
	CombatFx.spotBurst(at, core, 8, 30, 0.6)
end
-- a zone's own circle where it lies, turning slowly
KIND.zoneMark = function(M, L, at, k)
	local core = col(M, "core")
	local r = math.clamp((M.I.radius or 10) * 0.75, 3, 16)
	CombatFx.glyph(at, core, r * math.clamp(k, 0.8, 1.2), L.dur or 1.2, { spin = 0.12 })
	CombatFx.groundRing(at, core, r * 0.8)
end
-- a guard's shell of light round the caster, hexes flickering on it
KIND.shell = function(M, L, at, k)
	local glow = col(M, "glow")
	local c = at + Vector3.new(0, 0.5, 0)
	CombatFx.sphere(c, glow, 2, (3.4 + M.tier * 0.25) * k, L.dur or 0.8, Enum.Material.ForceField, 0.25)
	puffAt("hex", c, 6 + M.tier, glow, 1.2 * k)
end
-- light rising off the feet into the sky, motes going up with it
KIND.risingLight = function(M, L, at, k)
	local glow = col(M, "glow")
	-- (a thin bright core in a wider soft sheath, so the caster still shows through it)
	column(at, 12 + M.tier * 2, (0.5 + M.tier * 0.08) * k, WHITE:Lerp(glow, 0.3), L.dur or 0.7)
	column(at, 9 + M.tier * 1.5, (1.6 + M.tier * 0.2) * k, glow, (L.dur or 0.7) * 0.85, { material = Enum.Material.ForceField, t0 = 0.35 })
	CombatFx.motes(at + Vector3.new(0, 0.5, 0), glow, 5 + M.tier, k)
	CombatFx.glowAt(at + Vector3.new(0, 4, 0), glow, 2.4 * k, L.dur or 0.7, { bright = 1.2 })
end
-- a construct's circle where it stands up
KIND.summonMark = function(M, L, at, k)
	local core = col(M, "core")
	local g = M.ground(at)
	CombatFx.glyph(g, core, 3.2 * k, L.dur or 0.8, { spin = 0.4 })
	column(g, 9, 1.6 * k, col(M, "glow"), 0.5, { material = Enum.Material.ForceField, t0 = 0.3 })
end
-- a Monarch's own mark: a crown of light over the caster in the Monarch's colour
KIND.crown = function(M, L, at, k)
	local c = M.monarchColor or col(M, "core")
	local head = at + Vector3.new(0, 3.6, 0)
	CombatFx.shockRing(head, c, 1.3 * k, { r0 = 0.4, dur = L.dur or 0.9, width = 0.22, thick = 0.08, segs = 8 })
	CombatFx.needles(head, c, 6, { dir = UP, spread = 0.3, len = 0.9, speed = 2.5, width = 0.08, dur = 0.35, sparks = false })
	CombatFx.glyph(M.ground(at), c, 4 + M.tier * 0.4, L.dur or 0.9, { spin = -0.18 })
end

-- ── the elements' release flourishes ──
KIND.flameLick = function(M, L, at, k)
	local core, glow = col(M, "core"), col(M, "glow")
	puffAt("flame", at, 6, core, 0.8 * k)
	puffAt("embers", at, 6, glow, 0.8)
	CombatFx.smokePuff(at + Vector3.new(0, 0.6, 0), Color3.fromRGB(60, 50, 46), 2, { size = 1.4 * k })
end
KIND.frostBreath = function(M, L, at, k)
	local glow = col(M, "glow")
	puffAt("mist", at, 5, glow, 0.9 * k)
	puffAt("flakes", at, 8, glow, 0.8)
	CombatFx.crystals(at, glow, 3, 0.7 * k)
end
KIND.forks = function(M, L, at, k)
	local glow, core = col(M, "glow"), col(M, "core")
	for i = 1, 3 do
		local v = (M.dir * 1.4 + Vector3.new(math.random() - 0.5, math.random() - 0.2, math.random() - 0.5) * 1.6).Unit
		local to = at + v * (2.5 + math.random() * 2) * k
		after(M, (i - 1) * 0.03, function()
			CombatFx.bolt(at, to, { color = if i == 2 then core else glow, width = 0.1 + M.tier * 0.01, life = 0.2, jitter = 0.2 })
		end)
	end
	CombatFx.light(at, glow, 5, 6, 12, 0.2)
end
KIND.gust = function(M, L, at, k)
	local glow = col(M, "glow")
	local c = M.caster()
	for i = 0, 2 do
		local y = -0.8 + i * 1.1
		local cf = CFrame.new(c + Vector3.new(0, y, 0)) * CFrame.Angles(0, i * 2.1 + math.random(), 0)
		after(M, i * 0.05, function()
			CombatFx.slashArc(cf, { radius = (2.2 + i * 0.5) * k, span = 220, width = 0.35, color = glow, core = WHITE, dur = 0.32, sweep = 0.12, plane = false })
		end)
	end
	puffAt("swirl", at, 1, glow, 1.2 * k)
end
KIND.groundCrack = function(M, L, at, k)
	CombatFx.decal(at, "earth", (1.4 + M.tier * 0.3) * k, 1.2)
	CombatFx.debris(at + Vector3.new(0, 0.3, 0), 3, col(M, "dark"), 2 * k, 0.45)
	CombatFx.dustKick(at, 5, 1.6 * k)
	CombatFx.dust(at, 1.2 * k, 5)
end
KIND.surge = function(M, L, at, k)
	local glow = col(M, "glow")
	puffAt("drips", at, 8, glow, 0.9 * k)
	puffAt("bubbles", at, 5, glow, 0.8)
	CombatFx.shockRing(at + M.dir * 0.5, glow, 1.4 * k, { r0 = 0.3, dur = 0.3, width = 0.14, thick = 0.05, normal = M.dir, segs = 12 })
end
KIND.halo = function(M, L, at, k)
	local glow = col(M, "glow")
	local head = at + Vector3.new(0, 3.2, 0)
	CombatFx.shockRing(head, glow, 1.6 * k, { r0 = 1.2, dur = L.dur or 0.6, width = 0.2, thick = 0.06, segs = 14 })
	puffAt("rays", head, 1, glow, 1.3 * k)
	CombatFx.glowAt(head, glow, 2.6 * k, L.dur or 0.6)
end
-- smoke tendrils curling out of the caster (void, shadow)
local function tendrilsFrom(M: any, base: Vector3, n: number, reach: number, color: Color3, life: number, up: number)
	for i = 1, n do
		local a = i / n * math.pi * 2 + math.random() * 0.5
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local side = out:Cross(UP)
		local prev = base
		for s = 1, 4 do
			local u = s / 4
			local p = base + out * reach * u + side * math.sin(u * math.pi * 1.5) * 0.9 + Vector3.new(0, up * u * u, 0)
			local from = prev
			after(M, (s - 1) * 0.035, function()
				bar(from, p, color, 0.22 * (1.2 - u * 0.6), life, Enum.Material.Neon, 0.4)
			end)
			prev = p
		end
	end
end
KIND.tendrilsOut = function(M, L, at, k)
	local dark, core = col(M, "dark"), col(M, "core")
	tendrilsFrom(M, at - Vector3.new(0, 1.5, 0), 4, 3.2 * k, dark:Lerp(core, 0.35), L.dur or 0.6, 1.5)
	CombatFx.smokePuff(at, Color3.fromRGB(26, 14, 40), 4, { size = 1.6 * k, rise = 2 })
	puffAt("inward", at, 6, core, 0.8)
end
KIND.spit = function(M, L, at, k)
	local core, glow = col(M, "core"), col(M, "glow")
	puffAt("drips", at, 8, core, 0.9 * k)
	puffAt("bubbles", at, 5, glow, 0.8)
	CombatFx.smokePuff(at, core:Lerp(BLACK, 0.4), 2, { size = 1.2 * k })
end
KIND.runeRing = function(M, L, at, k)
	local glow = col(M, "glow")
	CombatFx.glyph(at + M.dir * 0.8, glow, 1.1 * k, L.dur or 0.45, { normal = M.dir, spin = 1.2 })
	puffAt("runes", at, 6, glow, 0.9)
end
KIND.leaves = function(M, L, at, k)
	local core, glow = col(M, "core"), col(M, "glow")
	puffAt("leaves", at, 10, core, 1 * k)
	CombatFx.motes(at, glow, 4, 0.8 * k)
end
KIND.soundRing = function(M, L, at, k)
	local glow, core = col(M, "glow"), col(M, "core")
	for j = 0, 2 do
		CombatFx.shockRing(at + M.dir * (0.6 + j * 0.9), if j % 2 == 0 then glow else core, (0.9 + j * 0.6) * k, { r0 = 0.3, dur = 0.28, delay = j * 0.06, width = 0.12, thick = 0.04, normal = M.dir, segs = 12 })
	end
end
KIND.steelGlint = function(M, L, at, k)
	local white = col(M, "white")
	puffAt("star", at, 1, white, 1.1 * k)
	CombatFx.coreFlash(at, col(M, "glow"), 0.45 * k, 0.12)
	CombatFx.needles(at, white, 4, { len = 0.8, speed = 2.5, width = 0.06, dur = 0.16, sparks = false })
end

-- ── the travel ──
-- a ribbon of light following it (a textured trail; a streak where there's no texture)
KIND.ribbon = function(M, L, at, k)
	local glow = col(M, "glow")
	local dur = pathDur(M, L)
	local t0 = clock()
	local ok = CombatFx.spriteTrail(function()
		local u = (clock() - t0) / dur
		if u > 1 then
			return nil
		end
		return along(M, u)
	end, glow, dur, { tex = "glow", size = (0.9 + M.tier * 0.12) * k, life = 0.28, every = 0.025 })
	if not ok then
		CombatFx.streak(along(M, 0), along(M, 1), glow, (0.35 + M.tier * 0.05) * k, dur + 0.15)
	end
	-- (and a thin second ribbon wound round it)
	CombatFx.streak(along(M, 0) + M.right * 0.4, along(M, 1) + M.right * 0.4, col(M, "core"), 0.14 * k, dur + 0.1)
end
-- sparks shed along the way, a light following it, a little smoke behind
KIND.shed = function(M, L, at, k)
	local glow, core = col(M, "glow"), col(M, "core")
	local dur = pathDur(M, L)
	local n = math.clamp(math.floor(dur / 0.08), 2, 6)
	for i = 1, n do
		local u = i / (n + 1)
		after(M, dur * u, function()
			local p = along(M, u)
			CombatFx.sparkSpray(p, glow, 3, { speed = 6, len = 0.6, gravity = 16, floor = M.floor })
			puffAt("sparks", p, 3, glow, 0.5)
			CombatFx.light(p, core, 2.5, 5, 9, 0.18)
			if i % 2 == 0 then
				CombatFx.smokePuff(p, glow:Lerp(BLACK, 0.55), 1, { size = 0.9 * k, life = 0.6 })
			end
		end)
	end
end
-- the element along the way: embers, flakes, drips, runes, leaves, dust, rings...
local TRAIL = { fire = "embers", frost = "flakes", earth = "dust", water = "drips", holy = "motes", void = "inward", venom = "drips", mana = "runes", life = "leaves", sound = "ring", physical = "streaks", wind = "swirl", lightning = "sparks" }
KIND.pathTrail = function(M, L, at, k)
	local glow, core = col(M, "glow"), col(M, "core")
	local dur = pathDur(M, L)
	local n = math.clamp(math.floor(dur / 0.07), 3, 7)
	local preset = TRAIL[M.el] or "motes"
	for i = 1, n do
		local u = (i - 0.5) / n
		after(M, dur * u, function()
			local p = along(M, u)
			if preset == "ring" then
				CombatFx.shockRing(p, glow, 0.9 * k, { r0 = 0.2, dur = 0.22, width = 0.1, thick = 0.04, normal = M.dir, segs = 10 })
			else
				puffAt(preset, p, 3, if i % 2 == 0 then core else glow, 0.7 * k)
			end
			if M.el == "fire" or M.el == "void" then
				CombatFx.smokePuff(p, if M.el == "fire" then Color3.fromRGB(70, 56, 50) else Color3.fromRGB(26, 14, 40), 1, { size = 1 * k, life = 0.7 })
			end
		end)
	end
end
-- lightning along the way: short bolts jumping ahead of it, and a light flickering with them
KIND.flicker = function(M, L, at, k)
	local glow, core = col(M, "glow"), col(M, "core")
	local dur = pathDur(M, L)
	for i = 0, 2 do
		local u0 = i / 3
		after(M, dur * u0, function()
			local a, b = along(M, u0), along(M, math.min(1, u0 + 0.4))
			CombatFx.bolt(a, b, { color = if i % 2 == 0 then glow else core, width = 0.12, life = 0.18, jitter = 0.18 })
			CombatFx.light(b, core, 4, 5, 10, 0.12)
		end)
	end
end
-- wind along the way: two strands of streaks wound round it in a helix
KIND.spiralTrail = function(M, L, at, k)
	local glow = col(M, "glow")
	local dur = pathDur(M, L)
	local up = M.right:Cross(M.dir)
	local steps = 6
	for strand = 0, 1 do
		for i = 1, steps do
			local u = i / (steps + 1)
			after(M, dur * u, function()
				local a0 = u * math.pi * 5 + strand * math.pi
				local a1 = a0 + 0.9
				local r = 0.9 * k
				local c0, c1 = along(M, u), along(M, math.min(1, u + 0.06))
				local p0 = c0 + (M.right * math.cos(a0) + up * math.sin(a0)) * r
				local p1 = c1 + (M.right * math.cos(a1) + up * math.sin(a1)) * r
				bar(p0, p1, if strand == 0 then glow else WHITE:Lerp(glow, 0.5), 0.09, 0.24)
			end)
		end
	end
end

-- ── the impact ──
-- the hit flash: a white-hot core in its colour, sparks thrown out, a light; the camera answers
-- (a shake by tier, your own big moves hold a moment, an S-rank or an ultimate's cinematic)
KIND.hitFlash = function(M, L, at, k)
	local core, glow = col(M, "core"), col(M, "glow")
	local kk = math.clamp(k / (L.scale or 1), 0.5, 1.8) * (0.55 + M.tier * 0.15)
	CombatFx.coreFlash(at, core, 0.9 * kk, 0.16 + M.tier * 0.015)
	CombatFx.needles(at, glow, 3 + M.tier, { len = 1.2 * kk, speed = 4 * kk, width = 0.08 + M.tier * 0.01, dur = 0.22, floor = M.floor })
	CombatFx.light(at, core, 4 + M.tier, 6, 12 + M.tier * 2, 0.32)
	local cue = L.cue or {}
	if M.landed <= 1 then
		if cue.quake and ctx.shake then
			-- (an ultimate: the screen quakes, and an aftershock rolls after it)
			pcall(ctx.shake, at, 2.2 + M.tier * 0.5, 90 + M.tier * 15)
			defer(M, 0.28, function()
				pcall(ctx.shake, at, 1.1 + M.tier * 0.25, 70 + M.tier * 10)
			end)
		elseif cue.shake and ctx.shake then
			pcall(ctx.shake, at, 0.6 + M.tier * 0.35 + (if cue.awakened then 0.6 else 0), 40 + M.tier * 12)
		end
		if cue.hitstop and M.me then
			pcall(CombatFx.hitstop, CombatFx.hitstopFor(0.8 + M.tier * 0.3))
		end
		if cue.cinematic and not M.cine and not (M.I and M.I.cine) then
			M.cine = true
			if M.I then
				M.I.cine = true
			end
			pcall(CombatFx.cinematic, at, core, { mine = M.me, ult = M.recipe.ult, floor = M.floor, tier = M.tier })
		end
	end
end
-- the shockwave across the ground: one ring, a white one after it from C, a wide thin one at S,
-- and from C the dust it throws up
KIND.shockwave = function(M, L, at, k)
	local core, glow = col(M, "core"), col(M, "glow")
	local kk = math.clamp(k / (L.scale or 1), 0.5, 1.8) * (0.55 + M.tier * 0.15)
	CombatFx.shockRing(at, core, (2 + M.tier * 0.8) * kk, { dur = 0.36 + M.tier * 0.02, width = 0.2 + M.tier * 0.06, thick = 0.06 })
	if (L.rings or 1) >= 2 then
		CombatFx.shockRing(at, WHITE:Lerp(glow, 0.5), (1.2 + M.tier * 0.5) * kk, { dur = 0.26, width = 0.18, thick = 0.05, delay = 0.05 })
	end
	if (L.rings or 1) >= 3 then
		CombatFx.shockRing(at, glow, (4 + M.tier * 1.2) * kk, { dur = 0.5, width = 0.14, thick = 0.04, delay = 0.12 })
	end
	if L.dust then
		CombatFx.groundRing(at, glow, (1.4 + M.tier * 0.4) * kk, { dust = true, glow = false })
	end
end
-- debris thrown up and a cloud after it, in the element: rocks and dust (earth, steel), ice and
-- cold mist (frost), crystals of light and smoke or steam (the rest)
KIND.debris = function(M, L, at, k)
	local el = M.el
	local glow, dark = col(M, "glow"), col(M, "dark")
	local n = tierN(M, 3, 0.8)
	if el == "earth" or el == "physical" then
		CombatFx.debris(at + Vector3.new(0, 0.4, 0), n, Color3.fromRGB(110, 96, 80):Lerp(dark, 0.3), (2.6 + M.tier * 0.3) * k, 0.6 * math.sqrt(k))
		CombatFx.dustKick(at, 8, 2 * k)
		CombatFx.dust(at, 1.6 * k, 8)
	elseif el == "frost" then
		CombatFx.shards(at + Vector3.new(0, 0.6, 0), n, glow, 2.8 * k)
		CombatFx.smokePuff(at + Vector3.new(0, 0.5, 0), WHITE:Lerp(glow, 0.5), 3, { size = 2 * k, rise = 0.6 })
		puffAt("mist", at + Vector3.new(0, 0.5, 0), 5, glow, 1.2 * k)
	else
		CombatFx.crystals(at + Vector3.new(0, 0.6, 0), glow, n, k)
		local smoke = if el == "fire" then Color3.fromRGB(64, 52, 48) elseif el == "water" then Color3.fromRGB(220, 235, 245) elseif el == "void" then Color3.fromRGB(26, 14, 40) else glow:Lerp(BLACK, 0.5)
		CombatFx.smokePuff(at + Vector3.new(0, 0.6, 0), smoke, 3, { size = 2 * k, rise = 1.2 })
		CombatFx.dust(at, 1.3 * k, 6, if el == "fire" then Color3.fromRGB(90, 80, 74) else nil)
	end
end
-- the elements' own impacts: each a shape of its own, over CombatFx's element burst
local function burstOf(M: any, at: Vector3, k: number)
	CombatFx.elementBurst(at, M.fxEl, math.clamp(k * (0.55 + M.tier * 0.15), 0.4, 3), { floor = M.floor, dir = M.dir })
end
KIND.flameBurst = function(M, L, at, k)
	burstOf(M, at, k)
	puffAt("fireball", at, 2, col(M, "core"), 0.9 * k)
	CombatFx.smokePuff(at + Vector3.new(0, 1, 0), Color3.fromRGB(70, 56, 50), 2, { size = 1.8 * k })
end
KIND.iceShards = function(M, L, at, k)
	burstOf(M, at, k)
	local glow = col(M, "glow")
	CombatFx.shards(at, tierN(M, 3, 0.6), glow, 2.6 * k)
	-- spikes of ice jutting out of the ground round it, and melting away
	local g = M.ground(at)
	local n = CombatFx.lod(4 + math.floor(M.tier / 2))
	for i = 1, n do
		local a = i / n * math.pi * 2 + math.random() * 0.4
		local base = g + Vector3.new(math.cos(a), 0, math.sin(a)) * (1.2 + math.random() * 1.2) * k
		local h = (1.2 + math.random() * 1.4) * k
		local tilt = CFrame.Angles(math.cos(a) * 0.4, 0, -math.sin(a) * 0.4)
		CombatFx.tweenPart(nil, { Size = Vector3.new(0.4, 0.1, 0.4) * k, CFrame = CFrame.new(base) * tilt, Color = glow, Material = Enum.Material.Ice, Transparency = 0.15 }, 0.12,
			{ Size = Vector3.new(0.45 * k, h, 0.45 * k), CFrame = CFrame.new(base) * tilt * CFrame.new(0, h / 2, 0) }, { style = Enum.EasingStyle.Back, after = { 0.6, { Size = Vector3.new(0.1, h * 0.2, 0.1), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In } })
	end
end
KIND.forkStrike = function(M, L, at, k)
	burstOf(M, at, k)
	local glow, core = col(M, "glow"), col(M, "core")
	for i = 1, 2 + (if M.tier >= 4 then 1 else 0) do
		after(M, (i - 1) * 0.045, function()
			local sky = at + Vector3.new((math.random() - 0.5) * 6, 14 + math.random() * 5, (math.random() - 0.5) * 6)
			CombatFx.bolt(sky, at, { color = if i == 1 then glow else core, width = (0.18 + M.tier * 0.02) * k, life = 0.26 })
			-- (a fork off it into the ground nearby)
			local mid = sky:Lerp(at, 0.55 + math.random() * 0.2)
			local fork = M.ground(at) + Vector3.new((math.random() - 0.5) * 5, 0.1, (math.random() - 0.5) * 5) * k
			CombatFx.bolt(mid, fork, { color = glow, width = 0.1 * k, life = 0.2, jitter = 0.2 })
			CombatFx.light(at, glow, 7, 8, 16, 0.1)
		end)
	end
end
KIND.spiral = function(M, L, at, k)
	burstOf(M, at, k)
	local glow = col(M, "glow")
	for i = 0, 3 do
		local cf = CFrame.new(at + Vector3.new(0, -1 + i * 0.8, 0)) * CFrame.Angles(0, i * 1.6 + math.random(), 0)
		after(M, i * 0.05, function()
			CombatFx.slashArc(cf, { radius = (1.6 + i * 0.45) * k, span = 250, width = 0.32, color = glow, core = WHITE, dur = 0.34, sweep = 0.14, plane = false })
		end)
	end
	puffAt("swirl", at, 1, glow, 1.4 * k)
end
KIND.rockChunks = function(M, L, at, k)
	burstOf(M, at + Vector3.new(0, 1, 0), k)
	CombatFx.debris(at + Vector3.new(0, 0.4, 0), tierN(M, 4, 0.8), Color3.fromRGB(104, 86, 66), (3 + M.tier * 0.35) * k, 0.75 * math.sqrt(k))
	CombatFx.groundRing(at, col(M, "core"), (2 + M.tier * 0.4) * k, { dust = true, glow = false, dustColor = Color3.fromRGB(160, 140, 116) })
end
KIND.splash = function(M, L, at, k)
	burstOf(M, at, k)
	local glow = col(M, "glow")
	CombatFx.needles(at, glow, 8, { dir = UP, spread = 0.75, len = 0.8 * k, speed = 4 * k, width = 0.12, dur = 0.4, gravity = 6, sparks = false })
	CombatFx.ringPlane(M.ground(at), glow, 0.5, (3 + M.tier * 0.4) * k, 0.5, UP, { tex = "ring_soft", bright = 1.6 })
	puffAt("drips", at, 8, glow, 1 * k)
end
KIND.lightRays = function(M, L, at, k)
	burstOf(M, at, k)
	local glow = col(M, "glow")
	column(M.ground(at), 12 + M.tier * 2, (0.8 + M.tier * 0.12) * k, WHITE:Lerp(glow, 0.3), 0.45)
	puffAt("rays", at, 1, glow, 1.6 * k)
end
KIND.tendrils = function(M, L, at, k)
	burstOf(M, at, k)
	local dark, core = col(M, "dark"), col(M, "core")
	tendrilsFrom(M, M.ground(at) + Vector3.new(0, 0.2, 0), 5, 2.4 * k, dark:Lerp(core, 0.4), L.dur or 0.7, 3.5 * k)
	CombatFx.smokePuff(at, Color3.fromRGB(26, 14, 40), 4, { size = 2 * k, rise = 1.6 })
	puffAt("vortex", at, 1, core, 1.2 * k)
end
KIND.bubbleCloud = function(M, L, at, k)
	burstOf(M, at, k)
	local core, glow = col(M, "core"), col(M, "glow")
	puffAt("bubbles", at, 10, glow, 1.1 * k)
	CombatFx.smokePuff(at, core:Lerp(BLACK, 0.35), 4, { size = 2.2 * k, rise = 0.8 })
end
KIND.runeBurst = function(M, L, at, k)
	burstOf(M, at, k)
	local glow = col(M, "glow")
	CombatFx.glyph(at, glow, 1.6 * k, 0.4, { normal = -M.dir, spin = 1.4 })
	puffAt("runes", at, 8, glow, 1 * k)
end
KIND.bloom = function(M, L, at, k)
	burstOf(M, at, k)
	local core, glow = col(M, "core"), col(M, "glow")
	puffAt("leaves", at, 12, core, 1.1 * k)
	CombatFx.motes(at, glow, 5, k)
end
KIND.pulseRings = function(M, L, at, k)
	burstOf(M, at, k)
	local glow = col(M, "glow")
	for j = 0, 1 do
		CombatFx.shockRing(at, glow, (2.4 + j * 1.6) * k, { dur = 0.32, delay = 0.12 + j * 0.08, width = 0.12, thick = 0.05, normal = M.dir, segs = 14 })
	end
end
KIND.crossCut = function(M, L, at, k)
	burstOf(M, at, k)
	local white = col(M, "white")
	local up = Vector3.new(0, 1, 0)
	local s = (1.8 + M.tier * 0.2) * k
	CombatFx.streak(at - M.right * s + up * s * 0.6, at + M.right * s - up * s * 0.6, white, 0.32 * k, 0.2)
	after(M, 0.04, function()
		CombatFx.streak(at + M.right * s + up * s * 0.6, at - M.right * s - up * s * 0.6, col(M, "glow"), 0.32 * k, 0.2)
	end)
	puffAt("star", at, 1, white, 1.2 * k)
end

-- ── what lingers (each element its own residue; the mark on the ground goes with it) ──
local function mark(M: any, at: Vector3, life: number, k: number)
	CombatFx.decal(M.ground(at), M.fxEl, (1.2 + M.tier * 0.45) * k, life)
end
-- every `every` seconds over `dur`, f(i)
local function over(M: any, dur: number, every: number, f: (number) -> ())
	local n = math.max(1, math.floor(dur / every))
	for i = 0, n - 1 do
		after(M, i * every, function()
			f(i)
		end)
	end
end
local function lingerEmbers(M: any, L: any, at: Vector3, k: number)
	if L.embers then
		CombatFx.motes(at + Vector3.new(0, 0.5, 0), col(M, "glow"), 3 + M.tier, 0.8 * k)
	end
end
KIND.smolder = function(M, L, at, k)
	local d = L.dur or 1.6
	mark(M, at, d + 0.4, k)
	over(M, d, 0.35, function(i)
		CombatFx.smokePuff(at + Vector3.new(0, 0.4, 0), Color3.fromRGB(56, 48, 46), 1, { size = 1.4 * k, rise = 1.8, life = 1.2 })
		puffAt(if i % 2 == 0 then "embers" else "flame", at + Vector3.new(0, 0.3, 0), 3, col(M, if i % 2 == 0 then "glow" else "core"), 0.5 * k)
	end)
	lingerEmbers(M, L, at, k)
end
KIND.frostSpread = function(M, L, at, k)
	local d = L.dur or 1.8
	local glow = col(M, "glow")
	mark(M, at, d + 0.4, k * 1.2)
	-- frost spreading out over the ground, crystals of it standing and melting
	CombatFx.ringPlane(at, glow, 0.5, (2.2 + M.tier * 0.5) * k, d * 0.6, UP, { tex = "ring_soft", bright = 1.2 })
	for i = 1, CombatFx.lod(3 + math.floor(M.tier / 2)) do
		local a = math.random() * math.pi * 2
		local p = at + Vector3.new(math.cos(a), 0, math.sin(a)) * (0.8 + math.random() * 1.6) * k
		local h = (0.6 + math.random() * 0.6) * k
		CombatFx.tweenPart(nil, { Size = Vector3.new(0.3, 0.1, 0.3), CFrame = CFrame.new(p) * CFrame.Angles(0, a, 0.3), Color = glow, Material = Enum.Material.Ice, Transparency = 0.2 }, 0.2,
			{ Size = Vector3.new(0.3, h, 0.3), CFrame = CFrame.new(p + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, a, 0.3) }, { delay = i * 0.06, after = { d * 0.7, { Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In } })
	end
	over(M, d, 0.5, function()
		puffAt("flakes", at + Vector3.new(0, 0.6, 0), 4, glow, 0.7 * k)
	end)
	lingerEmbers(M, L, at, k)
end
KIND.staticArcs = function(M, L, at, k)
	local d = L.dur or 1.1
	local glow = col(M, "glow")
	mark(M, at, d + 0.4, k)
	local g = M.ground(at) + Vector3.new(0, 0.2, 0)
	over(M, d, 0.22, function()
		local a = math.random() * math.pi * 2
		local p0 = g + Vector3.new(math.cos(a), 0, math.sin(a)) * 0.5
		local p1 = g + Vector3.new(math.cos(a + 1.4), 0.4, math.sin(a + 1.4)) * (1.6 + math.random()) * k
		CombatFx.bolt(p0, p1, { color = glow, width = 0.08, life = 0.12, jitter = 0.25 })
		CombatFx.light(g, glow, 3, 4, 8, 0.1)
	end)
	lingerEmbers(M, L, at, k)
end
KIND.gustSwirl = function(M, L, at, k)
	local d = L.dur or 1.2
	local glow = col(M, "glow")
	mark(M, at, d + 0.3, k)
	over(M, d, 0.4, function(i)
		puffAt("swirl", at + Vector3.new(0, 0.5 + i * 0.3, 0), 1, glow, (1 + i * 0.2) * k)
		puffAt("dust", at, 3, Color3.fromRGB(170, 160, 140), 0.6 * k)
	end)
	lingerEmbers(M, L, at, k)
end
KIND.dustSettle = function(M, L, at, k)
	local d = L.dur or 1.6
	mark(M, at, d + 0.4, k)
	over(M, d, 0.45, function()
		CombatFx.dust(at, 1.1 * k, 4, Color3.fromRGB(150, 138, 120))
	end)
	CombatFx.dustKick(at, 6, 1.8 * k)
	lingerEmbers(M, L, at, k)
end
KIND.puddle = function(M, L, at, k)
	local d = L.dur or 1.6
	local glow = col(M, "glow")
	mark(M, at, d + 0.4, k)
	over(M, d, 0.4, function(i)
		CombatFx.shockRing(at, glow, (1.2 + i * 0.3) * k, { r0 = 0.3, dur = 0.5, width = 0.08, thick = 0.03, segs = 12, transparency = 0.3 })
		puffAt("drips", at + Vector3.new(0, 0.4, 0), 2, glow, 0.5)
	end)
	CombatFx.smokePuff(at + Vector3.new(0, 0.4, 0), Color3.fromRGB(225, 238, 248), 2, { size = 1.6 * k, rise = 1.4 })
	lingerEmbers(M, L, at, k)
end
KIND.sigil = function(M, L, at, k)
	local d = L.dur or 1.5
	local glow = col(M, "glow")
	mark(M, at, d + 0.4, k)
	over(M, d, 0.5, function()
		CombatFx.motes(at + Vector3.new(0, 0.4, 0), glow, 3, 0.7 * k)
	end)
	puffAt("rays", at + Vector3.new(0, 0.6, 0), 1, glow, 1 * k)
	lingerEmbers(M, L, at, k)
end
KIND.rift = function(M, L, at, k)
	local d = L.dur or 1.5
	local core = col(M, "core")
	mark(M, at, d + 0.4, k)
	over(M, d, 0.35, function()
		CombatFx.smokePuff(at + Vector3.new(0, 0.3, 0), Color3.fromRGB(26, 12, 42), 1, { size = 1.2 * k, rise = 2.2, life = 1 })
		puffAt("inward", at + Vector3.new(0, 0.6, 0), 3, core, 0.6)
	end)
	lingerEmbers(M, L, at, k)
end
KIND.miasma = function(M, L, at, k)
	local d = L.dur or 1.8
	local core, glow = col(M, "core"), col(M, "glow")
	mark(M, at, d + 0.4, k)
	over(M, d, 0.4, function(i)
		CombatFx.smokePuff(at + Vector3.new(0, 0.4, 0), core:Lerp(BLACK, 0.45), 1, { size = 1.8 * k, rise = 0.6, life = 1.4 })
		if i % 2 == 0 then
			puffAt("bubbles", at + Vector3.new(0, 0.2, 0), 3, glow, 0.6)
		end
	end)
	lingerEmbers(M, L, at, k)
end
KIND.glyphFade = function(M, L, at, k)
	local d = L.dur or 1.4
	local glow = col(M, "glow")
	mark(M, at, d + 0.4, k)
	CombatFx.glyph(at, glow, (1.4 + M.tier * 0.3) * k, d, { spin = 0.1 })
	over(M, d, 0.45, function()
		puffAt("runes", at + Vector3.new(0, 0.4, 0), 2, glow, 0.6)
	end)
	lingerEmbers(M, L, at, k)
end
KIND.petals = function(M, L, at, k)
	local d = L.dur or 1.6
	local core = col(M, "core")
	mark(M, at, d + 0.4, k)
	over(M, d, 0.4, function()
		puffAt("leaves", at + Vector3.new(0, 1.5, 0), 3, core, 0.6 * k)
	end)
	lingerEmbers(M, L, at, k)
end
KIND.echo = function(M, L, at, k)
	local d = L.dur or 1.0
	local glow = col(M, "glow")
	mark(M, at, d + 0.3, k)
	over(M, d, 0.3, function(i)
		CombatFx.shockRing(M.ground(at), glow, (2 + i * 0.8) * k, { r0 = 0.6, dur = 0.4, width = 0.08, thick = 0.03, segs = 14, transparency = 0.35 })
	end)
	lingerEmbers(M, L, at, k)
end
-- the glow that stays a moment and fades out (an ultimate's ground, a zone's air)
KIND.fadingAura = function(M, L, at, k)
	local glow = col(M, "glow")
	local d = L.dur or 1.6
	CombatFx.sphere(at + Vector3.new(0, 0.6, 0), glow, (2 + M.tier * 0.3) * k, (2.6 + M.tier * 0.35) * k, d, Enum.Material.ForceField, 0.55)
	CombatFx.glowAt(at + Vector3.new(0, 0.6, 0), glow, (5 + M.tier * 0.5) * k, d, { bright = 1.2 })
end
-- embers drifting up off it after the blow
KIND.embers = function(M, L, at, k)
	local glow = col(M, "glow")
	CombatFx.motes(at + Vector3.new(0, 0.5, 0), glow, 6 + M.tier, k)
	after(M, 0.4, function()
		CombatFx.motes(at + Vector3.new(0, 0.5, 0), col(M, "core"), 4 + M.tier, k * 0.8)
	end)
	puffAt("embers", at + Vector3.new(0, 0.4, 0), 6, glow, 0.8 * k)
end

-- ══ A WEAPON'S BLOW ═══════════════════════════════════════════════════════════════
-- client/WeaponFx's swing has drawn its coloured arc (or streak, or ground blow); over it an
-- inner white-hot arc, a coloured rim just outside it, dust kicked at the feet, and on a heavy blow
-- or a chain's finisher an afterimage of the wielder and debris with a cloud of dust. An enchant
-- tints them (s.enchant).
local GOLD = Color3.fromRGB(255, 214, 110)
local function swingArcs(W: any): (CFrame, number, number)
	return W.basis, W.span, W.width
end
KIND.innerArc = function(M, L, at, k)
	local W = M.swing
	if L.line then
		local from = W.origin + W.up * 0.4 + W.dir * 1.4
		CombatFx.streak(from, from + W.dir * math.min(W.reach, 14), WHITE, 0.16 * W.scale, 0.16)
	elseif L.ground then
		local spot = W.origin + W.dir * W.reach * 0.75
		CombatFx.coreFlash(Vector3.new(spot.X, W.floor + 0.6, spot.Z), WHITE:Lerp(W.color, 0.2), 0.7 * W.scale, 0.14)
	else
		local basis, span, width = swingArcs(W)
		-- (beams only: the blow's own arc already lays the crescent picture, and three of them
		-- stacked read as one white smear)
		CombatFx.slashArc(basis * CFrame.new(0, 0.05, 0.75), { radius = W.reach * 0.78, span = span * 0.9, width = width * 0.32, color = WHITE, core = WHITE, dur = 0.2, sweep = 0.05, plane = false })
	end
end
KIND.glowArc = function(M, L, at, k)
	local W = M.swing
	local glow = if M.tint then W.color:Lerp(M.tint, 0.6) else W.light:Lerp(W.color, 0.5)
	if L.line then
		local from = W.origin + W.up * 0.4 + W.dir * 1.4
		CombatFx.streak(from, from + W.dir * math.min(W.reach, 14), glow, 0.9 * W.scale, 0.3)
	elseif L.ground then
		local spot = W.origin + W.dir * W.reach * 0.75
		local g = Vector3.new(spot.X, W.floor + 0.12, spot.Z)
		CombatFx.ringPlane(g, glow, 0.5, 3 * W.scale, 0.4, UP, { tex = "ring_soft", bright = 1.8 })
		CombatFx.emitAt("groundGlow", CFrame.new(g + Vector3.new(0, 0.03, 0)), 1, glow, 2 * W.scale)
	else
		local basis, span, width = swingArcs(W)
		-- (a coloured rim just outside the blow's own arc, trailing it: no white in it, so the
		-- white-hot inner arc and the coloured one read apart)
		local rim = if M.tint then glow else W.color
		CombatFx.slashArc(basis * CFrame.new(0, -0.05, 0.45), { radius = W.reach * 1.12, span = span * 1.06, width = width * 1.1, color = rim, core = rim:Lerp(WHITE, 0.25), dur = 0.34, sweep = 0.1, plane = false })
	end
end
KIND.dustKick = function(M, L, at, k)
	local W = M.swing
	local f = Vector3.new(W.origin.X, W.floor, W.origin.Z) + W.dir * 0.6
	CombatFx.dustKick(f, if W.heavy then 8 else 4, 1.3 * k)
	CombatFx.dust(f, 0.9 * k, if W.heavy then 6 else 3)
	if M.tint then
		puffAt("sparks", f + Vector3.new(0, 0.3, 0), 3, M.tint, 0.6)
	end
end
KIND.heavyDebris = function(M, L, at, k)
	local W = M.swing
	local spot = Vector3.new(W.origin.X, W.floor, W.origin.Z) + W.dir * math.min(W.reach, 6) * 0.7
	CombatFx.debris(spot + Vector3.new(0, 0.3, 0), if W.heavy then 5 else 3, Color3.fromRGB(110, 96, 80), 2.4 * k, 0.5)
	CombatFx.smokePuff(spot + Vector3.new(0, 0.5, 0), if M.tint then M.tint:Lerp(BLACK, 0.5) else Color3.fromRGB(120, 110, 100), 2, { size = 1.6 * k, rise = 1 })
	CombatFx.dust(spot, 1.2 * k, 5)
end
-- s: client/WeaponFx's swing state (origin, dir, right, up, reach, scale, pal = { color, light,
-- deep }, stars, shiny, heavy, fin, style, root, and what the swing adds for this: model (the
-- wielder), enchant (its colour), me, and a slash's own basis, span and width)
function FxLayers.swing(s: any): any?
	local recipe = FxRecipes.swing(s.style, { heavy = s.heavy, fin = s.fin })
	local q = FxLayers.quality()
	local pal = s.pal or {}
	local color = pal.color or WHITE
	if s.shiny then
		color = GOLD:Lerp(color, 0.35)
	end
	local floor = if s.root then s.root.Position.Y - 2.9 else s.origin.Y - 2.9
	local stars = math.clamp(s.stars or 1, 1, 3)
	local center = s.origin + (s.up or UP) * 0.6
	local W: any = {
		origin = s.origin, dir = s.dir, right = s.right, up = s.up or UP, reach = s.reach or 4, scale = s.scale or 1,
		heavy = s.heavy == true, color = color, light = pal.light or color, floor = floor,
		basis = s.basis or (CFrame.lookAt(center, center + s.dir) * CFrame.Angles(0, 0, math.rad(if math.random() < 0.5 then -28 else 28))),
		span = s.span or (if s.fin then 280 elseif s.heavy then 200 else 160),
		width = s.width or ((0.7 + 0.25 * stars) * (s.scale or 1) * (if s.heavy then 1.4 else 1)),
	}
	local M: any = {
		recipe = recipe, q = q, budget = FxLayers.CAPS[q].move, spent = 0, drawn = 0, skipped = 0, tier = stars + 1,
		pal = { core = color, glow = W.light, dark = pal.deep or color }, tint = s.enchant, swing = W, landed = 0, live = false,
		dir = s.dir, right = s.right, floor = floor, me = s.me == true, model = s.model, el = "physical", fxEl = "physical",
		I = {},
		caster = function()
			return s.origin
		end,
		ground = function(p: Vector3): Vector3
			return Vector3.new(p.X, floor + 0.1, p.Z)
		end,
	}
	M.target = s.origin + s.dir * W.reach
	for _, L in recipe.layers do
		draw(M, L, nil, W.scale)
	end
	return M
end

-- ── after a fight, or for the tests ──
function FxLayers.cleanup()
	FxLayers.gen += 1
	for _, h in hlPool do
		h.gen += 1
		h.busy = false
		stowHighlight(h.hl)
	end
	stats.active = 0
	table.clear(recent)
end
function FxLayers.stats(): any
	local hlBusy = 0
	for _, h in hlPool do
		if h.busy then
			hlBusy += 1
		end
	end
	return {
		drawn = stats.drawn, skipped = stats.skipped, byReason = table.clone(stats.byReason), byKind = table.clone(stats.byKind),
		moves = stats.moves, active = stats.active, maxMove = stats.maxMove, peakSecond = stats.peakSecond, perSecond = perSecond(),
		highlights = hlBusy, highlightPool = #hlPool, lastError = stats.lastError,
	}
end
function FxLayers.resetStats()
	stats.drawn, stats.skipped, stats.moves, stats.maxMove, stats.peakSecond, stats.highlights = 0, 0, 0, 0, 0, 0
	stats.byReason, stats.byKind, stats.lastError = {}, {}, nil
end

local _ = Players
return FxLayers
