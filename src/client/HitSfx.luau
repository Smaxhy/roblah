--[[
	WHAT A BLOW SOUNDS LIKE (BitLeveling, client), over client/WorldSfx's bank of Roblox's own and
	ProSoundEffects' recordings. A blow is heard in three parts, all on the frame it is seen:

	  the weapon     its family's own contact (a blade, a mace, a bolt...), softer on what is soft
	  the body       what it struck: flesh, hide, shell, bone, stone, metal, wood, slime, ice, a ghost
	  the weight     a low thump, only under a heavy one; the last of a string drops lower and is
	                 the loudest thing in it

	and four moments have a sound of their own, told apart with your eyes shut: a parry rings, a perfect
	dodge is glass and air, a guard breaks like a plate and a fall, a kill is a thud and one clear note.

		HitSfx.blow(pos, o) -> how many    o = { weight 0..3, family, on = a surface, model, element,
		                                   crit, last (ends a string), mine, fist, taken, delay }
		HitSfx.moment(name, pos?, mine)    parry | perfect | guardBreak | kill | block
		HitSfx.near(share, dt)             your own Health, ten times a second: under NEAR a heartbeat,
		                                   and the world goes dull round it
		HitSfx.surfaceOf(model) -> string  what a monster is made of
		HitSfx.touch(name or weight)       the controller or the phone, by weight; the "Camera shake"
		                                   choice turns it down and off

	Kept pleasant: other people's blows are the weapon alone, at a third, and at most OTHERS of them in
	WINDOW seconds, so ten people fighting are a fight and not a wall; yours always go first.
]]
local HitSfx = {}

HitSfx.WINDOW, HitSfx.OTHERS = 0.25, 3
HitSfx.OTHER = 0.36 -- (their level against yours)
HitSfx._now = os.clock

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
function HitSfx.use(t: any)
	for k, v in t do
		mods[k] = v
	end
end

-- ── what a body is made of ──
-- edge: how much of the weapon's own (metal) contact is left on it. hit, big: { sound, level, pitch }
local SURFACE: { [string]: any } = {
	flesh = { edge = 0.6, hit = { "fist.hit", 0.5, 0.9 }, big = { "ab.hit", 0.4, 0.8 } },
	hide = { edge = 0.65, hit = { "fist.hit", 0.5, 0.72 }, big = { "wood.smack", 0.3, 0.7 } },
	shell = { edge = 0.7, hit = { "insect.click", 0.55, 0.8 }, big = { "plant.snap", 0.45, 0.85 } },
	bone = { edge = 0.75, hit = { "wood.smack", 0.5, 1.3 }, big = { "plant.snap", 0.45, 1.25 } },
	stone = { edge = 0.8, hit = { "golem.crack", 0.5, 1 }, big = { "earth.crack", 0.45, 0.9 } },
	metal = { edge = 1, hit = { "metal.clang", 0.5, 1 }, big = { "shield.bang", 0.4, 0.85 } },
	wood = { edge = 0.65, hit = { "plant.snap", 0.5, 1 }, big = { "plant.splinter", 0.4, 1 } },
	slime = { edge = 0.35, hit = { "slime.squelch", 0.6, 1.05 }, big = { "slime.splat", 0.55, 0.9 } },
	ice = { edge = 0.7, hit = { "frost.shatter", 0.35, 1.25 }, big = { "frost.cracks", 0.35, 1.1 } },
	ghost = { edge = 0.45, hit = { "magic.poof", 0.5, 0.85 }, big = { "void.reverse", 0.4, 1 } },
}
HitSfx.SURFACE = SURFACE
local FAMILY = {
	goblinoid = "flesh", orc = "flesh", giant = "hide", beast = "hide", reptile = "hide", dragon = "hide", humanoid = "flesh", elf = "flesh",
	dwarf = "metal", demon = "flesh", flier = "flesh", insect = "shell", spider = "shell", undead = "bone", golem = "stone", elemental = "ghost",
	slime = "slime", plant = "wood", aquatic = "slime", default = "flesh",
}
-- (a word in its own name knows better than its family)
local WORDS = {
	{ "iron", "metal" }, { "steel", "metal" }, { "armor", "metal" }, { "armour", "metal" }, { "knight", "metal" }, { "sentinel", "metal" }, { "mech", "metal" },
	{ "crystal", "ice" }, { "glacier", "ice" }, { "frost_golem", "ice" }, { "wraith", "ghost" }, { "ghost", "ghost" }, { "spirit", "ghost" }, { "specter", "ghost" }, { "spectre", "ghost" }, { "shade", "ghost" },
	{ "bone", "bone" }, { "skeleton", "bone" }, { "stone", "stone" }, { "gargoyle", "stone" },
}
local known: { [string]: string } = {}
function HitSfx.surfaceOf(model: any): string
	local kind: any = nil
	pcall(function()
		kind = model:GetAttribute("Kind")
	end)
	if type(kind) ~= "string" then
		return "flesh"
	end
	local got = known[kind]
	if got then
		return got
	end
	local k = string.lower(kind)
	for _, w in WORDS do
		local i = string.find(k, w[1], 1, true)
		-- ("ironback" and "ironhide" are hides that are called so)
		if i and not string.find(k, "iron[bh]") then
			got = w[2]
			break
		end
	end
	if not got then
		local def = nil
		pcall(function()
			local M = require((game:GetService("ReplicatedStorage") :: any).LifeSim.Hunter:FindFirstChild("Monsters") :: any) :: any
			def = M.DEFS and M.DEFS[kind]
		end)
		local W = mod("WorldSfx")
		local fam = "default"
		pcall(function()
			fam = W.monsterFamily(kind, def, nil)
		end)
		got = FAMILY[fam] or "flesh"
	end
	known[kind] = got
	return got
end

-- ── a blow ──
local lately: { number } = {}
local function room(): boolean
	local t = HitSfx._now()
	while #lately > 0 and t - lately[1] >= HitSfx.WINDOW do
		table.remove(lately, 1)
	end
	if #lately >= HitSfx.OTHERS then
		return false
	end
	table.insert(lately, t)
	return true
end

function HitSfx.blow(pos: Vector3, o: any?): number
	o = o or {}
	local a = o :: any
	local W = mod("WorldSfx")
	if not W or not W.play then
		return 0
	end
	local w = math.clamp(tonumber(a.weight) or 1, 0, 3)
	local mine = a.mine ~= false
	local delay = a.delay or 0
	if not mine and not room() then
		return 0
	end
	local gain = if mine then 1 else HitSfx.OTHER
	local made = 0
	local function layer(name: string, vol: number, pitch: number?, extra: number?)
		local ok, played = pcall(W.play, name, pos, { volume = vol * gain, pitch = pitch, delay = delay + (extra or 0), prio = if mine then 3 else 1 })
		if ok and played ~= false then
			made += 1
		end
	end
	local on = SURFACE[a.on or (if a.model then HitSfx.surfaceOf(a.model) else "")]
	local soft = if on then on.edge else 1
	-- the weapon
	if a.family then
		layer("weapon." .. tostring(a.family) .. ".hit", (0.72 + 0.1 * w) * soft)
	elseif a.taken then
		layer(if w >= 2 then "weapon.blunt.hit" else "fist.hit", 0.8 + 0.1 * w)
	elseif a.fist then
		layer("fist.hit", 0.7 + 0.1 * w, 1.05 - 0.05 * w)
	end
	local el = a.element
	local magic = type(el) == "string" and el ~= "physical" and el ~= "none"
	if not mine and a.family then
		return made -- (somebody else's: enough to hear that they are fighting)
	end
	-- the body
	if on then
		local h = if w >= 1.6 then on.big else on.hit
		if not (a.fist and h[1] == "fist.hit") then
			layer(h[1], h[2] * (0.8 + 0.12 * w), h[3] * (1.04 - 0.04 * w), 0.004)
		end
	end
	if magic then
		layer("magic." .. tostring(el) .. ".impact", 0.36 + 0.1 * w, nil, 0.01)
	end
	-- the weight
	if w >= 1.5 then
		layer("air.pound", 0.34 + 0.18 * w, 0.95 - 0.08 * w, 0.005)
	end
	-- (a mode is on you: a light top of its own element)
	if mine and not a.taken then
		local F = mod("FormSfx")
		if F and F.blow then
			F.blow(pos, w)
		end
	end
	if w >= 2.5 and not magic then
		layer("earth.crack", 0.42, 0.8, 0.02)
	end
	if a.last then
		-- (it ends: lower than anything before it, and it hangs a moment)
		layer("ab.hit.heavy", 0.5 + 0.12 * w, 0.92, 0.008)
		if mine and w >= 1.2 then
			layer("cine.impact", 0.3 + 0.05 * w, 1.05, 0.012)
		end
	end
	if a.crit then
		layer("volt.crack", 0.42, 1.3)
		layer("holy.ding", 0.3, 1.5, 0.03)
	end
	return made
end

-- ── the moments ──
local MOMENT: { [string]: any } = {
	-- steel on steel and a high bell that hangs
	parry = { { "shield.bang", 0.75, 1.3 }, { "metal.clang", 0.85, 1.45, 0.004 }, { "bell.ring", 0.6, 1.7, 0.03 }, { "air.pound", 0.4, 1.1 } },
	-- no metal at all: the air drawn past, then glass
	perfect = { { "move.whoosh", 0.8, 1.35 }, { "void.reverse", 0.35, 1.4 }, { "cine.shimmer", 0.6, 1.25, 0.05 }, { "bell.chime", 0.4, 1.5, 0.09 } },
	-- a plate cracks, then the weight of it comes down
	guardBreak = { { "frost.shatter", 0.85, 0.8 }, { "shield.bang", 0.9, 0.66, 0.01 }, { "cine.impact", 0.6, 0.85, 0.02 }, { "ab.debris", 0.5, 1, 0.12 } },
	-- a dull thud and one clear note, always the same
	kill = { { "ab.hit.heavy", 0.55, 0.78 }, { "holy.ding", 0.34, 0.84, 0.07 } },
	block = { { "shield.hit", 0.75, 1 }, { "fist.hit", 0.3, 0.8 } },
}
HitSfx.MOMENT = MOMENT
local lastMoment: { [string]: number } = {}
HitSfx.STREAK = 5 -- (seconds between two kills that still go together)
local STEPS = { 1, 1.122, 1.26, 1.498, 1.682, 2 }
local streak = 0
function HitSfx.moment(name: string, pos: Vector3?, mine: boolean?): number
	local W, list = mod("WorldSfx"), MOMENT[name]
	if not W or not list then
		return 0
	end
	-- (three foes fall to one blow: one note, not three)
	local t = HitSfx._now()
	if t - (lastMoment[name] or -9) < 0.12 then
		return 0
	end
	-- (one kill soon after another: its note is the next one up, five steps to the octave)
	local lift = 1
	if name == "kill" and mine ~= false then
		streak = if t - (lastMoment.kill or -9) < HitSfx.STREAK then streak + 1 else 0
		lift = STEPS[math.min(streak, #STEPS - 1) + 1]
	end
	lastMoment[name] = t
	local made = 0
	for i, l in list do
		if mine == false and i > 1 then
			break
		end
		local ok, played = pcall(W.play, l[1], pos, { volume = l[2] * (if mine == false then HitSfx.OTHER else 1), pitch = l[3] * (if i > 1 then lift else 1), delay = l[4], prio = if mine == false then 1 else 3 })
		if ok and played ~= false then
			made += 1
		end
	end
	if mine ~= false then
		HitSfx.touch(name)
	end
	return made
end

-- ── nearly down: under NEAR of your Health you hear your own heart, quicker the less there is, and
-- the world goes dull round it. Both let go as soon as you are on your feet again ──
HitSfx.NEAR = 0.3
local beatAt, dull = 0, 0
function HitSfx.near(share: number, dt: number): boolean
	local W = mod("WorldSfx")
	if not W then
		return false
	end
	local k = if share > 0 and share < HitSfx.NEAR then 1 - share / HitSfx.NEAR else 0
	local want = if k > 0 then 0.3 + 0.6 * k else 0
	dull += (want - dull) * math.min(1, dt * 3)
	if want == 0 and dull < 0.02 then
		dull = 0
	end
	W.muffle(dull)
	local t = HitSfx._now()
	if k <= 0 or t < beatAt then
		return false
	end
	beatAt = t + 1.02 - 0.44 * k
	pcall(W.play, "heart", nil, { volume = 0.45 + 0.4 * k, pitch = 0.95 })
	pcall(W.play, "heart", nil, { volume = 0.3 + 0.3 * k, pitch = 0.8, delay = 0.17 })
	HitSfx.touch(0.2 + 0.7 * k)
	return true
end

-- ── touch: a controller's motors or a phone's, short and sharp ──
-- { strength 0..1, seconds }: one kick that dies away
HitSfx.TOUCH = {
	parry = { 0.9, 0.12 }, perfect = { 0.35, 0.16 }, guardBreak = { 1, 0.28 }, kill = { 0.55, 0.12 }, block = { 0.5, 0.09 },
	ultimate = { 1, 0.4 }, hurt = { 0.7, 0.16 },
}
HitSfx.touched = nil :: ((number, number) -> ())? -- (tests)
local effect: any = nil
local busyTill, busyAt = 0, 0
function HitSfx.touch(what: any): boolean
	local s, d
	if type(what) == "number" then
		-- (a jab is barely there, a crushing blow is all of it)
		local w = math.clamp(what, 0, 3)
		s, d = 0.12 + w * 0.26, 0.04 + w * 0.035
	else
		local t = HitSfx.TOUCH[what]
		if not t then
			return false
		end
		s, d = t[1], t[2]
	end
	local F = mod("CombatFx")
	local scale = 1
	pcall(function()
		local Kit = require((script.Parent :: any).UI.Kit) :: any
		scale = math.clamp(tonumber(Kit.shakeScale) or 1, 0, 1) -- (the "Camera shake" choice)
	end)
	pcall(function()
		if F and F.quality and F.quality().reduced then
			scale = 0
		end
	end)
	s *= scale
	if s < 0.04 then
		return false
	end
	-- (a lighter one never cuts a heavier one short)
	local t = HitSfx._now()
	if t < busyTill and s < busyAt then
		return false
	end
	busyTill, busyAt = t + d, s
	if HitSfx.touched then
		HitSfx.touched(s, d)
	end
	return (pcall(function()
		if not effect or effect.Parent == nil then
			effect = Instance.new("HapticEffect" :: any)
			effect.Name = "BlowTouch"
			effect.Type = (Enum :: any).HapticEffectType.Custom
			effect.Parent = game:GetService("Workspace")
		end
		effect:Stop()
		local Key = FloatCurveKey
		local line = Enum.KeyInterpolationMode.Linear
		effect:SetWaveformKeys({ Key.new(0, s, line), Key.new(d * 400, s * 0.7, line), Key.new(d * 1000, 0, line) })
		effect:Play()
	end))
end

return HitSfx
