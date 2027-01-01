--[[
	WHAT A BLOW FEELS LIKE (BitLeveling, client): the one place that takes a blow from the moment it
	starts to come to the moment it is over, and gives it its weight, so the body, the weapon's trail,
	the sound, the thing struck, the camera and the number all answer the same blow at the same time.

	  strike     (client/PlayerAnim: the weapon starts to come) the crescent or the line drawn along
	             it, the trail on, the whoosh: a light one high and short, a heavy one low
	  contact    (the frame it lands) a blow that ends in the floor breaks it, hit or miss
	  landed     (the server's word: what it struck) hit-stop on both bodies, the shape of the hit at
	             the side it was struck from, the body thrown along the blow by the weapon's weight, a
	             flash, the camera knocked the same way, the sound in layers
	  a miss     is the swing and its air and nothing else: no stop, no shake

	Everything is scaled by Hunter/WeaponFeel (weight, step of the chain, heavy) and nothing here
	decides anything: the server says what was struck, how hard, and whether it was a crit or the last.
	Your own blows get all of it; anybody else's a share, so sixteen players don't drown each other.

		HitFeel.init({ me = userId, root = Instance?, sound = function(cue, at, vol, pitch, opts) })
		HitFeel.move(d)                   fx "ability" | "abilityTick": a move is on its way
		HitFeel.wire(PlayerAnim)          its strike and contact events, and its "is anything in reach"
		HitFeel.landed(d)                 fx "swing" { at, dir, targets, ids?, marks?, combo, heavy,
		                                  hit, element, power, player }
		HitFeel.taken(at, from, rank, mine)      a blow on a Hunter
		HitFeel.reach(model, info) -> boolean    something stands where this blow lands
		HitFeel.stepIn(model, heavy)             your body carried into the blow, toward the nearest foe
]]
local Players = game:GetService("Players")

local HitFeel = {}
local Watch = require(script.Parent:WaitForChild("FxWatch")) :: any

local function sibling(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name) :: any)
	end)
	return if ok then m else nil
end
local mods: { [string]: any } = {}
local function mod(name: string): any
	if mods[name] == nil then
		mods[name] = sibling(name) or false
	end
	return mods[name] or nil
end
local feelMod: any, gripsMod: any = nil, nil
local function shared(name: string): any
	local ok, m = pcall(function()
		local h = (game:GetService("ReplicatedStorage") :: any).LifeSim.Hunter
		return require(h:FindFirstChild(name) :: any)
	end)
	return if ok then m else nil
end
local function feel(): any
	if feelMod == nil then
		feelMod = shared("WeaponFeel") or false
	end
	return feelMod or nil
end
local function grips(): any
	if gripsMod == nil then
		gripsMod = shared("WeaponGrips") or false
	end
	return gripsMod or nil
end
local bodyMod: any = nil
local function bodies(): any
	if bodyMod == nil then
		bodyMod = shared("FoeBody") or false
	end
	return bodyMod or nil
end
-- (tests hand them over)
function HitFeel.use(t: any)
	feelMod = t.feel or feelMod
	gripsMod = t.grips or gripsMod
	HitFeel._strings(t.strings)
	for k, v in t.mods or {} do
		mods[k] = v
	end
end

-- (strings) what a string's end is (Hunter/ComboStrings), and its own mark (client/PurposeFx)
local stringsMod: any = nil
local function moveOf(id: any): any
	if type(id) ~= "string" then
		return nil
	end
	if stringsMod == nil then
		stringsMod = shared("ComboStrings") or false
	end
	return if stringsMod then stringsMod.MOVES[id] else nil
end
function HitFeel._strings(m: any)
	stringsMod = m or stringsMod
end
-- (an end that isn't struck with the weapon's edge)
local MOVE_KIND = { launchFist = "fist", closeShoulder = "blunt", breakKick = "blunt", breakDrill = "pierce", flurry = "pierce" }

-- how a foe goes when the last blow of a string takes it off its feet (client/MonsterAnim; the server
-- says whether it does: HunterLive/Thrown). By the move, else by what the weapon is
local GOES = {
	areaWheel = "spin", areaQuake = "flat", closeLunge = "drive", closeSlip = "fold", closeShoulder = "back", breakKick = "back", breakDrill = "drive", breakCross = "spin",
	flurry = "fold", pushShot = "drive", pierceShot = "drive", volleyShot = "fold", rainShot = "flat", burstShot = "back", verdict = "back", farVerdict = "drive", dashCut = "spin", airSlam = "flat",
	floorSlam = "flat", groundStrike = "flat", risingCut = "back", shieldBash = "back", needleThrust = "drive", driveThrust = "drive", redlineShot = "drive", reapSweep = "spin",
	lashCrack = "spin", jabPair = "fold", crossSlash = "spin", starBolt = "back", orbThrow = "back", pageSweep = "back", bloomRings = "back", fanThrow = "fold", gustFan = "back",
}
local GOES_BY = { greatblade = "flat", maul = "flat", mace = "flat", chopper = "spin", polearm = "spin", lash = "spin", spear = "drive", knives = "fold", dagger = "fold", fists = "fold", bow = "drive", crossbow = "drive", thrown = "fold", pair = "spin", blade = "spin" }
function HitFeel.goes(family: string?, move: string?, sig: string?): string
	local G = grips()
	local kind = G and family and G.of(family).kind
	return GOES[move or ""] or (if move == nil then GOES[sig or ""] else nil) or GOES_BY[kind or ""] or "back"
end
-- a boss is never moved: the last blow of a string cracks light out of it instead
local function crack(F: any, spot: Vector3, way: Vector3, size: number, color: Color3)
	local side = Vector3.new(-way.Z, 0, way.X)
	local n = if F.tier and F.tier() == "low" then 2 else 4
	for i = 1, n do
		local a = i / n * math.pi * 2 + 0.5
		local out = side * math.cos(a) + Vector3.new(0, 1, 0) * math.sin(a)
		F.bolt(spot + way * 0.4, spot + way * 0.5 + out * (2 + size * 1.1) * (if i % 2 == 0 then 1 else 0.7), { color = color, life = 0.34, width = 0.4 })
	end
end

local pressed: any = setmetatable({}, { __mode = "k" }) -- (how many quick blows since the last string ended)
local ctx: any = { me = 0, root = nil, sound = nil }
function HitFeel.init(o: any)
	for k, v in o do
		ctx[k] = v
	end
end

local function v3(t: any): Vector3
	if typeof(t) == "Vector3" then
		return t
	end
	return if type(t) == "table" then Vector3.new(tonumber(t[1]) or 0, tonumber(t[2]) or 0, tonumber(t[3]) or 0) else Vector3.zero
end
local function rootOf(model: any): BasePart?
	return model and (model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart)
end
local function mineModel(model: any): boolean
	local lp = Players.LocalPlayer
	return lp ~= nil and lp.Character == model and model ~= nil
end

-- ── what a blow is made of, by how the family strikes ─────────────────────────────────────
local KIND = { slash = "cut", lash = "cut", smash = "blunt", bash = "blunt", thrust = "pierce", shot = "pierce", throw = "pierce", punch = "fist", spell = "bolt", gust = "bolt", heal = "bolt" }
-- the shape a weapon leaves where it lands (client/BlowFx.SHAPE), by what it is; its strong attack may
-- have another. Anything not here leaves its kind's: a line for a thrust, a slant for a blade...
local MARK = {
	lotus = "petals", vessel = "petals", thurible = "petals", scepter = "petals", censer = "petals", beads = "petals",
	orb = "collapse", twinorbs = "collapse", parasol = "collapse",
	tome = "pages", codex = "pages", quill = "pages", tablet = "pages",
	bell = "rings", harp = "rings", runestones = "rings", hourglass = "rings",
	crystal = "shards", prism = "shards",
	warfan = "swirl", featherfan = "swirl",
	shield = "ripple", towershield = "ripple", roundshield = "ripple", buckler = "ripple", spikeshield = "ripple",
	runegauntlet = "hex",
}
local STYLE_MARK = { spell = "star", heal = "petals", gust = "swirl" }
local SIG_MARK = { bloomRings = "petals", pageSweep = "pages", starBolt = "star", orbThrow = "collapse", shieldBash = "ripple", jabPair = "hex", gustFan = "swirl", floorSlam = "blunt", groundStrike = "blunt" }
-- a plain weapon's own colour when it carries no element: cold steel, warm iron, not one white for all
local PLAIN = { cut = Color3.fromRGB(176, 214, 255), pierce = Color3.fromRGB(196, 240, 255), blunt = Color3.fromRGB(255, 196, 120), fist = Color3.fromRGB(255, 206, 150), claw = Color3.fromRGB(255, 150, 140),
	petals = Color3.fromRGB(118, 255, 178), star = Color3.fromRGB(170, 150, 255), collapse = Color3.fromRGB(160, 84, 255), pages = Color3.fromRGB(255, 214, 110), rings = Color3.fromRGB(255, 220, 150), shards = Color3.fromRGB(150, 220, 255), swirl = Color3.fromRGB(160, 255, 216), ripple = Color3.fromRGB(110, 178, 255), hex = Color3.fromRGB(84, 170, 255) }
HitFeel.MARK = MARK
-- how a weapon breaks a guard (client/BlowFx.broken): a blade splits it, a hammer shatters it, what
-- casts or fires bursts it
local BREAKS = { cut = "split", pierce = "split", claw = "split", blunt = "shatter", fist = "shatter", hex = "shatter", ripple = "shatter" }
local CLAW = { claws = true, katar = true }
local SIG_KIND = { crossSlash = "cut", needleThrust = "pierce", floorSlam = "blunt", risingCut = "cut", shieldBash = "blunt", groundStrike = "blunt", jabPair = "fist", driveThrust = "pierce", reapSweep = "cut", lashCrack = "cut" }
HitFeel.KIND = KIND
-- the moves that end in the floor
local FLOOR = { floorSlam = 1.1, groundStrike = 1.25 }
local last: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any -- (each Hunter's last blow: which way its line ran)

function HitFeel.forceOf(model: any, step: number?, heavy: boolean?): number
	local F = feel()
	return if F then F.force(model and model:GetAttribute("WeaponFamily"), step, heavy) else (if heavy then 2 elseif (step or 1) >= 4 then 1.7 else 0.8)
end

local function whoosh(model: any, info: any, at: Vector3, mine: boolean)
	local W = mod("WorldSfx")
	if not W then
		return
	end
	local w = info.weight or "medium"
	local pitch = ({ light = 1.12, medium = 1, heavy = 0.88, crushing = 0.76 })[w] or 1
	if info.heavy then
		pitch *= 0.9
	elseif info.step then
		pitch *= 0.97 + (info.step % 4) * 0.035
	end
	local gain = (if mine then 0.8 else 0.34) * (if info.fin or info.heavy then 1.2 else 0.9)
	Watch.try("HitFeel: weapon", W.weapon, model:GetAttribute("WeaponFamily") or "gauntlets", "swing", at, { volume = gain, pitch = pitch, style = model:GetAttribute("WeaponStyle"), power = info.power })
	-- (a heavy weapon also moves the air under it)
	if (w == "heavy" or w == "crushing") and (mine or info.heavy) and W.play then
		Watch.try("HitFeel: play", W.play, "wind.big", at, { volume = gain * (if w == "crushing" then 0.34 else 0.22), pitch = if info.heavy then 0.7 else 0.92 })
	end
end

-- a Hunter's weapon as a guard feels it: the colour it strikes in, and how it breaks one
function HitFeel.breaks(ch: any, element: string?): (Color3, string)
	local F, WF = mod("CombatFx"), feel()
	local style = ch and ch:GetAttribute("WeaponStyle")
	local family = ch and ch:GetAttribute("WeaponFamily")
	local base = ch and ch:GetAttribute("WeaponBase")
	local kind = if CLAW[family or ""] then "claw" elseif family == nil then "fist" else KIND[style or "slash"] or "cut"
	local shape = MARK[family or ""] or (if kind == "bolt" then STYLE_MARK[style or ""] or "star" else nil)
	local el = element or (ch and ch:GetAttribute("WeaponElement"))
	local color = PLAIN[shape or kind] or PLAIN.cut
	if type(el) == "string" and el ~= "none" and el ~= "physical" and F then
		color = F.palette(el).core
	end
	if WF and WF.isKit and WF.isKit(base) then
		local Sig = mod("SignatureFx")
		color = Sig and Sig.OWN and Sig.OWN[WF.signatureOf(family, base) or ""] or color
	end
	-- (its hands' kind first: a hammer that glows is still a hammer)
	local how = BREAKS[kind] or BREAKS[shape or ""] or "burst"
	return color, how
end

-- the weapon starts to come for something
function HitFeel.strike(model: any, info: any)
	if info.cast or not model or not model.Parent then
		return
	end
	local root = rootOf(model)
	local Wfx = mod("WeaponFx")
	if not root or not Wfx then
		return
	end
	local mine = mineModel(model)
	local look = root.CFrame.LookVector
	local force = HitFeel.forceOf(model, info.step, info.heavy)
	if info.move then
		local P = mod("PurposeFx")
		if P and (info.beat or 1) == 1 then
			Watch.try("HitFeel: begin", P.begin, model, info)
		end
		if info.beats and info.beats > 1 and info.beat < info.beats then
			force *= 0.55 -- (a flurry's small ones)
		end
	end
	local ok, line = pcall(Wfx.swing, model, {
		sound = false, direction = look, power = info.power, parent = ctx.root, me = mine, heavy = info.heavy, combo = info.step or (if info.heavy then nil else 1),
		info = info, force = force, sweep = info.time,
	})
	if not ok then
		warn("[HitFeel] strike: " .. tostring(line))
	end
	last[model] = { t = os.clock(), line = if ok and typeof(line) == "Vector3" then line else nil, info = info }
	whoosh(model, info, root.Position, mine)
end

-- the frame it lands, whatever was there
function HitFeel.contact(model: any, info: any)
	if info.id then
		local Sig = mod("SignatureFx")
		if Sig then
			Watch.try("HitFeel: contact", Sig.contact, model, info)
		end
	end
	if info.move then
		local P = mod("PurposeFx")
		if P and (info.beat or 1) == (if info.does == "flurry" then info.beats or 1 else 1) then
			local okP, why = pcall(P.contact, model, info)
			if not okP then
				warn("[PurposeFx] contact: " .. tostring(why))
			end
		end
		local mv = moveOf(info.move)
		if mv and mv.floor and mineModel(model) then
			local C2 = mod("CombatFx")
			if C2 then
				Watch.try("HitFeel: shake", C2.shake, 0.3)
				Watch.try("HitFeel: nudge", C2.nudge, Vector3.new(0, -1, 0), 0.8)
			end
		end
		return
	end
	local k = info.id and FLOOR[info.id] or (if info.fin and info.style == "slam" and info.step == 4 and (info.weight == "crushing" or info.weight == "heavy") then 0.7 else nil)
	if not k or info.cast then
		return
	end
	local root = rootOf(model)
	local B, F = mod("BlowFx"), mod("CombatFx")
	if not root or not B or not F then
		return
	end
	local mine = mineModel(model)
	local at = HitFeel.tipOf(model) or root.Position + root.CFrame.LookVector * 5
	local pal = F.palette(model:GetAttribute("WeaponElement"))
	local spot = Vector3.new(at.X, root.Position.Y - 3, at.Z)
	Watch.try("HitFeel: ground", B.ground, spot, { radius = 4.2 * k, color = pal.core, dir = root.CFrame.LookVector })
	local W = mod("WorldSfx")
	if W and W.play then
		Watch.try("HitFeel: play", W.play, "earth.crack", spot, { volume = 0.5 * k * (if mine then 1 else 0.6), pitch = 0.86 })
	end
	if mine then
		Watch.try("HitFeel: shake", F.shake, 0.34 * k)
		Watch.try("HitFeel: nudge", F.nudge, Vector3.new(0, -1, 0), 0.9 * k)
	else
		Watch.try("HitFeel: shakeAt", F.shakeAt, spot, 0.22 * k, 45)
	end
end

-- where the striking end of the weapon is: the models' own marks first, then the trail's end
local ENDS = { "StrikeFace", "HammerCore", "EdgeTip", "Tip", "TrailTop" }
function HitFeel.tipOf(model: any): Vector3?
	local found: { [string]: Attachment } = {}
	pcall(function()
		for _, d in model:GetDescendants() do
			if d:IsA("Attachment") and not found[d.Name] then
				found[d.Name] = d
			end
		end
	end)
	for _, n in ENDS do
		local a = found[n]
		if a and a.Parent and a.Parent:IsA("BasePart") then
			return ((a.Parent :: BasePart).CFrame * a.CFrame).Position
		end
	end
	return nil
end

-- which monster a struck place is: by its id, else the nearest
local byId: { [number]: any } = {}
local function modelOf(id: any, at: Vector3): any
	if type(id) == "number" and id > 0 then
		local m = byId[id]
		if m and m.Parent and m:GetAttribute("MonsterId") == id then
			return m
		end
		local MA = mod("MonsterAnim")
		for model, r in (MA and MA.tracked) or {} do
			if r and (model :: any):GetAttribute("MonsterId") == id then
				byId[id] = model
				return model
			end
		end
	end
	local F = mod("CombatFx")
	return F and F.nearestModel(at, nil, 7)
end

-- the side of a body the blow came in on, at the height it was struck
local function touch(model: any, at: Vector3, from: Vector3, dir: Vector3): Vector3
	local wide, high = 1.3, 2
	pcall(function()
		local r = rootOf(model)
		if r then
			wide = math.clamp(math.max(r.Size.X, r.Size.Z) * 0.55, 0.8, 7)
			high = math.clamp(r.Size.Y * 0.5, 0.8, 9)
		end
	end)
	local y = math.clamp(from.Y + 0.4, at.Y - high, at.Y + high)
	return Vector3.new(at.X, y, at.Z) - Vector3.new(dir.X, 0, dir.Z) * wide
end

-- the colour of its body, for the bits that fly off a slime or a plant
local function skinOf(model: any): Color3?
	for _, n in { "Torso", "Body", "UpperTorso" } do
		local p = model:FindFirstChild(n)
		if p and p:IsA("BasePart") and p.Transparency < 0.9 then
			return p.Color
		end
	end
	return nil
end
-- the last foe standing near you: the moment is held for a quarter of a second, no more often than that
local beatAt = -9
local felled: { number } = {} -- (when yours fell: one stray in the street is not a room)
function HitFeel.lastOne(at: Vector3)
	local now = os.clock()
	local MA, F = mod("MonsterAnim"), mod("CombatFx")
	table.insert(felled, now)
	while felled[1] and now - felled[1] > 25 do
		table.remove(felled, 1)
	end
	if not MA or not F or now - beatAt < 6 or #felled < 3 then
		return
	end
	for model, r in MA.tracked do
		local root = r.root
		local hum = (model :: any).Parent and (model :: any):FindFirstChildOfClass("Humanoid")
		if root and hum and (root.Position - at).Magnitude < 75 then
			if hum.Health > 0 and not r.deathT then
				return
			end
		end
	end
	beatAt = now
	table.clear(felled)
	local Show = mod("FightShow")
	if Show then
		Show.last(at)
	else
		F.slowmo(0.25, 0.3)
	end
end
-- a body thrown into a wall, or over another (fx "thrown", server/HunterLive/Thrown)
function HitFeel.thrown(d: any)
	local F = mod("CombatFx")
	if not F or type(d.at) ~= "table" then
		return
	end
	local at, way = v3(d.at), v3(d.dir)
	F.hitSound(at, { element = "physical", weight = if d.wall then 2.4 else 1.4, family = "gauntlets" })
	if d.wall then
		F.impact(at + way * 1.6, { element = "earth", weight = 2, dir = -way, floor = at.Y - 3 })
		F.debris(at + way * 1.4, 5, nil, 6, 0.5)
	else
		F.dust(at - Vector3.new(0, 2.6, 0), 1, 4)
	end
end

function HitFeel.landed(d: any, now: boolean?)
	local who = Players:GetPlayerByUserId(tonumber(d.player) or 0)
	local ch = who and who.Character
	local mine = d.player == ctx.me
	local PA = mod("PlayerAnim")
	if mine and PA and PA.told then
		PA.told(ch)
	end
	local list = d.targets
	if type(list) ~= "table" or #list == 0 or d.hit == false then
		return -- (a miss: its swing and its air were all of it)
	end
	-- (a shot: struck when what was loosed gets there)
	if not now then
		local WFn, G = feel(), grips()
		local fam = ch and ch:GetAttribute("WeaponFamily")
		local g = G and fam and G.of(fam)
		local r0 = rootOf(ch)
		if WFn and g and g.ranged and r0 then
			local mv0 = moveOf(d.move)
			local studs = (v3(list[1]) - r0.Position).Magnitude
			local wait = if mv0 and (mv0.near or mv0.heal) then 0 elseif mv0 then (if d.move == "pierceShot" then 0.02 elseif d.move == "rainShot" then 0.1 else math.clamp(studs / 290, 0.05, 0.22)) else WFn.flight(if d.heavy then (WFn.signatureOf(fam, ch:GetAttribute("WeaponBase"))) else nil, g.ranged ~= "bolt", studs)
			local F0 = mod("CombatFx")
			if wait > 0.02 and F0 then
				F0.later(wait, function()
					HitFeel.landed(d, true)
				end)
				return
			end
		end
	end
	local F, B, MA = mod("CombatFx"), mod("BlowFx"), mod("MonsterAnim")
	if not F or not B then
		return
	end
	local WF = feel()
	local family = ch and ch:GetAttribute("WeaponFamily")
	local step = tonumber(d.combo)
	local heavy = d.heavy == true
	local row = WF and WF.of(family)
	local mv = moveOf(d.move)
	local small = mv ~= nil and d.closing == false -- (one of a flurry's, before its last)
	if mv then
		step = if mv.air and not mv.slam then 2 else 4
	end
	local force = HitFeel.forceOf(ch, step, heavy) * (if small then 0.5 else 1)
	local root = rootOf(ch)
	local from = if root then root.Position else v3(d.at)
	local dir = v3(d.dir)
	local mem = ch and last[ch]
	local id = mem and mem.info and mem.info.id
	local style = ch and ch:GetAttribute("WeaponStyle")
	local kind = if mv and MOVE_KIND[d.move] then MOVE_KIND[d.move] elseif CLAW[family or ""] then "claw" elseif heavy and id and SIG_KIND[id] then SIG_KIND[id] else KIND[style or "slash"] or "cut"
	local pal = F.palette(if type(d.element) == "string" and d.element ~= "none" then d.element else nil)
	local el = if type(d.element) == "string" and d.element ~= "none" then d.element else "physical"
	local base = ch and ch:GetAttribute("WeaponBase")
	local kit = WF and WF.isKit and WF.isKit(base)
	local shape = (heavy or kit) and SIG_MARK[(WF and WF.signatureOf and WF.signatureOf(family, base)) or ""] or MARK[family or ""] or (if kind == "bolt" then STYLE_MARK[style or ""] or "star" else nil)
	local color = pal.core
	local Sig = kit and mod("SignatureFx")
	if Sig and Sig.OWN then
		color = Sig.OWN[WF.signatureOf(family, base) or ""] or color
	elseif el == "physical" then
		color = PLAIN[shape or kind] or color
	end
	if style == "heal" then
		force *= 0.6 -- (a mending weapon's blow is a light one, whatever it is made of)
	end
	local worst, killed = false, false
	-- (the same button over and over only shakes it: the bend is for a string)
	local mashed = false
	if ch and not mv then
		local m = pressed[ch]
		m = if m and os.clock() - m.at < 1.6 and not heavy then m else { n = 0, at = 0 }
		m.n, m.at = (if heavy then 0 else m.n + 1), os.clock()
		pressed[ch] = m
		mashed = m.n > 4
	elseif ch then
		pressed[ch] = nil
	end
	local ender = not small and d.closing ~= false and (heavy or step == 4) -- (the last of a string, or a heavy one)
	for i, t in list do
		if i > 6 then
			break
		end
		local at = v3(t)
		local mark = if type(d.marks) == "table" then tostring(d.marks[i] or "") else ""
		local crit = string.find(mark, "crit", 1, true) ~= nil
		local kill = string.find(mark, "kill", 1, true) ~= nil
		worst, killed = worst or crit, killed or kill
		local way = at - from
		way = if Vector3.new(way.X, 0, way.Z).Magnitude > 0.5 then Vector3.new(way.X, 0, way.Z).Unit else dir
		local model = modelOf(type(d.ids) == "table" and d.ids[i], at)
		local boss = model ~= nil and model:GetAttribute("Boss") == true
		local spot = touch(model, at, from, way)
		local k = if i == 1 then 1 else 0.72
		local HS = mod("HitSfx")
		local on = if model and HS then HS.surfaceOf(model) else nil
		Watch.try("HitFeel: struck", B.struck, spot, {
			on = on, skin = if on == "slime" or on == "wood" then skinOf(model) else nil,
			dir = (way + dir * 0.6 + (if (id == "risingCut" and heavy) or (mv and mv.does == "launch") then Vector3.new(0, 0.9, 0) elseif kind == "blunt" and force > 1.6 then Vector3.new(0, -0.35, 0) else Vector3.zero)).Unit,
			line = mem and mem.line, color = color, element = el, force = force * k + (if crit then 0.5 else 0), kind = kind, shape = shape, crit = crit, mine = mine and i <= 2, blow = mine and i <= 2, floor = from.Y - 3,
		})
		F.noteHit(at, el)
		-- (an enchanted weapon's own touch over the hit, by its strongest enchant: client/EnchantFx)
		if i <= 2 and not small then
			local E = mod("EnchantFx")
			if E then
				Watch.try("HitFeel: hit", E.hit, ch, spot, way, force * k)
			end
		end
		if mv and i <= 3 then
			local P = mod("PurposeFx")
			local okP, why = true, nil
			if P then
				okP, why = pcall(P.hit, spot, mv, { dir = way, color = color, breaks = select(2, HitFeel.breaks(ch, el)), foe = at, floor = from.Y - 3, beat = d.beat, last = d.closing ~= false, mine = mine })
			end
			if not okP then
				warn("[PurposeFx] " .. tostring(d.move) .. ": " .. tostring(why))
			end
		end
		if i == 1 and (crit or kill or force >= 0.9 or el ~= "physical") then
			F.light(spot, if crit then Color3.fromRGB(255, 208, 98) else color, 4 + force * 2.4, 5, 10 + force * 4, 0.16 + force * 0.05)
		end
		if model and MA then
			Watch.try("HitFeel: struck", MA.struck, model, way, math.clamp(force * (if row then row.flinch else 1) * 0.8 + (if crit then 0.6 else 0), 0, 3), nil, { quiet = true, kill = kill, how = if ender then HitFeel.goes(family, d.move, id) else nil, last = ender, bend = not mashed and not small })
			if ender and boss then
				Watch.try("HitFeel: crack", crack, F, spot, way, math.min(3, tonumber(model:GetAttribute("Size")) or 1), color)
			end
		end
		if i <= 2 then
			Watch.try("HitFeel: hitSound", F.hitSound, spot, { element = el, weight = math.clamp(force + (if heavy then 0.4 else 0), 0, 3), crit = crit, family = if family then (mod("WorldSfx") and mod("WorldSfx").weaponCategory and mod("WorldSfx").weaponCategory(family, style)) else nil, fist = family == nil, delay = (i - 1) * 0.03, mine = mine and i == 1, on = on, last = i == 1 and not small and (mv ~= nil or heavy or step == 4) })
		end
		if kill and mine then
			-- (what it was made of flies to you, and the next blow carries you on to the next of them)
			local St = mod("BlowSteer")
			if St then
				St.rush()
			end
			if i <= 3 then
				Watch.try("HitFeel: essence", HitFeel.essence, spot, ch, color)
			end
			local H = mod("HitSfx")
			if H then
				Watch.try("HitFeel: moment", H.moment, "kill", spot, true)
			end
			task.delay(0.06, function()
				Watch.try("HitFeel: last", HitFeel.lastOne, spot)
			end)
		end
		-- (both bodies hold for the same moment: the heavier, the longer; a crit half as long again)
		if mine and i == 1 then
			local stop = if WF and row then WF.pick(row.stop, step, heavy) else 0.05
			stop *= (if small then 0.4 else 1) * (if crit then 1.45 elseif kill then 1.25 else 1) * (if ender and boss then 1.5 else 1)
			F.hitstop(math.min(stop, 0.17), model)
			-- (it has gone some way: your next blow carries you after it)
			if ender and not boss and not kill then
				local St = mod("BlowSteer")
				if St then
					St.rush()
				end
			end
		elseif mine and model and MA then
			Watch.try("HitFeel: hold", MA.hold, model, if row and WF then WF.pick(row.stop, step, heavy) else 0.05)
		end
	end
	if mine then
		local kick = if row then row.kick else 1
		local amt = kick * (if heavy then 1.35 elseif small then 0.35 elseif step == 4 then 1.15 else 0.55) * (if worst then 1.35 else 1)
		-- the camera knocked along the blow, then back; it only shakes when the blow is heavy
		-- (an ordinary blow only knocks: the view closes in, and the screen answers, for one that means
		-- something. With both on every click nothing stood out)
		local H = mod("HitSfx")
		if H and not killed then
			Watch.try("HitFeel: touch", H.touch, force)
		end
		local big = not small and (heavy or step == 4 or worst or killed or force >= 1.5)
		Watch.try("HitFeel: nudge", F.nudge, dir, if big then amt else amt * 0.8)
		if big then
			Watch.try("HitFeel: punch", F.punch, 0.5 + amt * 1.5)
		end
		local Show = mod("FightShow")
		if Show and not small then
			Watch.try("HitFeel: show", Show.landed, {
				at = v3(list[1]), line = mem and mem.line, dir = dir, color = color, force = force, ender = ender and not mashed, heavy = heavy, crit = worst, kill = killed, step = step, floor = from.Y - 2.9,
			})
		end
		if force >= 1.5 or worst then
			Watch.try("HitFeel: shake", F.shake, 0.08 + force * 0.09 + (if worst then 0.1 else 0))
		end
		if worst and (heavy or step == 4) then
			Watch.try("HitFeel: impactFrame", F.impactFrame, "white")
		end
		local P = F._post and F._post()
		if P then
			Watch.try("HitFeel: activity", P.activity)
			if big then
				Watch.try("HitFeel: kick", P.kick, if killed and force >= 1.5 then "execute" elseif worst then "crit" elseif force >= 1.7 then "heavy" else "hit", pal.core)
			end
		end
	end
end

-- ── A MOVE LANDS. The drawing of it is the class's own hand (client/FxHands); what it does to the
-- bodies was nothing at all: a foe stood through a fireball as if it had missed. Now the frame its
-- Health drops it is thrown along the move and held, and you are held with it when you struck it
-- by hand. Timed by the Health itself, so it is never early and never on a foe it missed
HitFeel.MOVE_FORCE = { Q = 1.1, E = 1, R = 1.7, T = 1.2, G = 2.8 }
local moving: { any } = {}
local function castOf(d: any, tick: boolean?)
	if type(d) ~= "table" or type(d.ability) ~= "string" then
		return
	end
	mods.Abilities = mods.Abilities or shared("Abilities") or false
	local A = mods.Abilities
	local ab = A and A.byId[d.ability]
	if not ab or not ((tonumber(ab.mult) or 0) > 0) then
		return
	end
	local from = v3(d.at)
	local to = if d.to then v3(d.to) else from
	local delay = tonumber(ab.delay) or 0
	local fly = if ab.kind == "projectile" then (to - from).Magnitude / (tonumber(ab.speed) or 130) else 0
	local lasts = if tick then 0.4 else 0.55 + delay + fly + (if ab.play or ab.kind == "zone" or ab.kind == "construct" then math.min(tonumber(ab.duration) or 3, 8) else 0)
	while #moving >= 12 do
		table.remove(moving, 1)
	end
	table.insert(moving, {
		from = from, to = to, untilT = os.clock() + math.min(lasts, 9), mine = d.player == ctx.me, pull = ab.pull ~= nil and ab.pull ~= false,
		wide = tonumber(ab.radius) or 6, reach = (tonumber(ab.range) or 0) + (tonumber(ab.radius) or 6) + 8,
		force = (HitFeel.MOVE_FORCE[tostring(d.slot or ab.slot)] or 1) * (0.9 + 0.06 * (tonumber(ab.tier) or 1)) * (if tick then 0.45 else 1), held = false,
	})
end
function HitFeel.move(d: any, tick: boolean?)
	Watch.try("HitFeel: move", castOf, d, tick)
end
-- a monster's Health just dropped (client/MonsterAnim). r: its record there
function HitFeel.hurt(model: any, r: any, share: number)
	local t = os.clock()
	if #moving == 0 or t - (r.struckAt or -9) < 0.14 or not r.root then
		return
	end
	local at, best = r.root.Position, nil
	for i = #moving, 1, -1 do
		local c = moving[i]
		if t > c.untilT then
			table.remove(moving, i)
		elseif not best or (c.mine and not best.mine) then
			local a, b = at - c.from, at - c.to
			if Vector3.new(a.X, 0, a.Z).Magnitude < c.reach or Vector3.new(b.X, 0, b.Z).Magnitude < c.wide + 8 then
				best = c
			end
		end
	end
	if not best then
		return
	end
	-- (a poison's drip isn't a blow: only what takes a real bite moves the body)
	if share < 0.012 and not best.mine then
		return
	end
	local first = not best.held
	local force = best.force * (if first then 1 else 0.6)
	-- away from where it burst, or from whoever cast it; a pull, the other way
	local off = at - (if (best.to - best.from).Magnitude > 4 and (at - best.to).Magnitude > 2.5 then best.to else best.from)
	local way = Vector3.new(off.X, 0, off.Z)
	way = if way.Magnitude > 0.3 then way.Unit else Vector3.new(0, 0, 1)
	if best.pull then
		way = -way
	end
	local MA, F = mod("MonsterAnim"), mod("CombatFx")
	if not MA or not F then
		return
	end
	Watch.try("HitFeel: move struck", MA.struck, model, way, math.clamp(force, 0, 3), nil, { quiet = true })
	local hum = best.mine and model:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health <= 0 then
		task.delay(0.06, function()
			Watch.try("HitFeel: last", HitFeel.lastOne, at)
		end)
	end
	local stop = math.clamp(0.03 + force * 0.032, 0.03, 0.13)
	if best.mine and first then
		best.held = true
		-- (you stop with it only when your own hand is in it: a bolt across the room holds the foe alone)
		if (at - best.from).Magnitude < 15 then
			F.hitstop(stop, model)
		else
			MA.hold(model, stop)
		end
		F.nudge(way, 0.35 + force * 0.5)
		local H = mod("HitSfx")
		if H then
			H.touch(force)
		end
	else
		MA.hold(model, stop * 0.7)
	end
end

-- WHAT A FALLEN FOE LEAVES YOU: a few lights leap out of it, hang, and come home to your chest
function HitFeel.essence(at: Vector3, body: any, color: Color3)
	local F = mod("CombatFx")
	local root = body and body:FindFirstChild("HumanoidRootPart")
	if not F or not root then
		return
	end
	local n = if F.tier() == "high" then 4 elseif F.tier() == "low" then 1 else 2
	for i = 1, n do
		local a = i / n * 2 * math.pi + math.random()
		local out = at + Vector3.new(math.cos(a) * 2.6, 2.2 + (i % 2) * 1.1, math.sin(a) * 2.6)
		local t0, long = os.clock(), 0.42 + i * 0.05
		F.spriteTrail(function(): Vector3?
			local k = (os.clock() - t0) / long
			if k >= 1 or not root.Parent then
				return nil
			end
			-- (out quickly, then in faster and faster)
			local home = root.Position + Vector3.new(0, 0.4, 0)
			local p = at:Lerp(out, 1 - (1 - math.min(1, k * 2.2)) ^ 2)
			return p:Lerp(home, math.max(0, (k - 0.3) / 0.7) ^ 2.2)
		end, color, long, { tex = "glow", size = 0.75, life = 0.2, every = 0.02, bright = 2.4 })
		if i == 1 then
			F.later(long, function()
				if root.Parent then
					F.glowAt(root.Position + Vector3.new(0, 0.4, 0), color, 2.2, 0.22, { bright = 2 })
				end
			end)
		end
	end
end

-- ── a blow on a Hunter ──────────────────────────────────────────────────────────────────
function HitFeel.taken(at: Vector3, from: Vector3?, rank: number?, mine: boolean?)
	local F, B = mod("CombatFx"), mod("BlowFx")
	if not F or not B then
		return
	end
	local r = math.clamp(tonumber(rank) or 1, 1, 8)
	local dir = if from then at - from else nil
	local way = if dir and dir.Magnitude > 0.1 then Vector3.new(dir.X, 0, dir.Z).Unit else nil
	local red = Color3.fromRGB(255, 70, 58)
	Watch.try("HitFeel: struck", B.struck, if way then at - way * 0.9 else at, { dir = way, color = red, force = math.clamp(0.7 + r * 0.24, 0, 2.6), kind = "blunt", mine = mine, floor = at.Y - 4.5 })
	F.light(at, red, 5, 5, 13, 0.2)
	if mine then
		local H = mod("HitSfx")
		if H then
			Watch.try("HitFeel: touch", H.touch, "hurt")
		end
		local Show = mod("FightShow")
		if Show then
			Show.hurt()
		end
		Watch.try("HitFeel: nudge", F.nudge, way or Vector3.new(0, -1, 0), 0.7 + r * 0.2)
	end
end

-- ── is anything where this blow lands ─────────────────────────────────────────────────────
local function foes(): { [any]: any }
	local MA = mod("MonsterAnim")
	return (MA and MA.tracked) or {}
end
function HitFeel.reach(model: any, info: any): boolean
	local G = grips()
	local root = rootOf(model)
	if not G or not root then
		return false
	end
	local family = model:GetAttribute("WeaponFamily")
	if G.of(family).ranged then
		return true -- (its shot leaves on the server's word)
	end
	local look = root.CFrame.LookVector
	look = Vector3.new(look.X, 0, look.Z)
	if look.Magnitude < 1e-3 then
		return false
	end
	local B = bodies()
	for m, r in foes() do
		local mr = r and r.root
		if mr and mr.Parent and not r.deathT and (mr.Position - root.Position).Magnitude < 40 then
			if G.inReach(family, info and info.heavy, mr.Position - root.Position, look.Unit, tonumber((m :: any):GetAttribute("Size")) or 1) then
				return true
			end
			-- (a boss's body, met at its edge as the server counts it: Hunter/FoeBody)
			if B then
				local body = B.seen(m, mr)
				local d, up = B.off(body, root.Position)
				local off = mr.Position - root.Position
				local flat = Vector3.new(off.X, 0, off.Z)
				if up < 4 and d < (G.hitbox(family, info and info.heavy)) and (d < 1.5 or look.Unit:Dot(flat.Unit) > 0.35) then
					return true
				end
			end
		end
	end
	return false
end

-- your body carried a step into the blow when the foe in front is a little too far for it (or the
-- weapon has weight behind it): never past it, never off your feet
function HitFeel.stepIn(model: any, heavy: boolean?)
	local G, WF = grips(), feel()
	local root = rootOf(model)
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	if not G or not WF or not root or not hum or hum.FloorMaterial == Enum.Material.Air or root.Anchored then
		return
	end
	local family = model:GetAttribute("WeaponFamily")
	if G.of(family).ranged then
		return
	end
	local reach = G.hitbox(family, heavy)
	local look = root.CFrame.LookVector
	local gap = nil
	local B = bodies()
	for m, r in foes() do
		local mr = r and r.root
		if mr and mr.Parent and not r.deathT then
			local off = mr.Position - root.Position
			local flat = Vector3.new(off.X, 0, off.Z)
			if flat.Magnitude > 0.5 and look:Dot(flat.Unit) > 0.7 then
				local g = flat.Magnitude - (tonumber((m :: any):GetAttribute("Size")) or 1) * 1.6
				if B then
					g = math.min(g, (B.off(B.seen(m, mr), root.Position)))
				end
				if not gap or g < gap then
					gap = g
				end
			end
		end
	end
	if not gap or gap < 3.4 or gap > reach + 7 then
		return
	end
	local speed = WF.of(family).step * (if heavy then 1.5 else 1)
	speed = math.min(speed, (gap - 3) * 9)
	pcall(function()
		local v = root.AssemblyLinearVelocity
		local push = Vector3.new(look.X, 0, look.Z).Unit * speed
		root.AssemblyLinearVelocity = Vector3.new(v.X * 0.4 + push.X, v.Y, v.Z * 0.4 + push.Z)
	end)
end

function HitFeel.wire(PlayerAnim: any)
	local MA = mod("MonsterAnim")
	if MA then
		MA.onHurt = HitFeel.hurt
	end
	mods.PlayerAnim = PlayerAnim
	-- (another Hunter's blow, or an NPC's, leaves yours its room: client/FxWatch)
	local function own(f: (any, any) -> ()): (any, any) -> ()
		return function(model, info)
			if mineModel(model) then
				f(model, info)
			else
				local ok, err = Watch.as(true, f, model, info)
				if not ok then
					Watch.fail("somebody's blow", err)
				end
			end
		end
	end
	PlayerAnim.events.strike = own(HitFeel.strike)
	PlayerAnim.events.contact = own(HitFeel.contact)
	PlayerAnim.inReach = HitFeel.reach
end

return HitFeel
