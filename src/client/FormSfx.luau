--[[
	WHAT A MODE SOUNDS LIKE (BitLeveling, client; client/FormFx and ArchFx draw it, this is its ear), over
	client/WorldSfx's bank and client/Music.

		FormSfx.coming(ch, root, who)      it is called: the draw, and the music steps back
		FormSfx.knock(at, n, who)          a piece of the armor closes (n: the how-manieth)
		FormSfx.burst(ch, root, who)       it stands up through them
		FormSfx.on(ch, root, who)          it is on them: its own tone, until FormSfx.off
		FormSfx.off(ch)                    it has gone, however it went
		FormSfx.over(ch, root, who)        its time ran out: it breathes out
		FormSfx.finish(ch, root, who, s)   spent in one blow, in s seconds
		FormSfx.blow(at, weight)           your own hit while it is on you (client/HitSfx)
		FormSfx.ready(root, who) / step / woke      it is full; a step of its quest; it wakes

	who = { reign = a Monarch's crown or nil, class, tier 0..4 (4: the Arch Monarch), own, low, burst, look }

	Five things, so that a mode is heard from its first moment to its last:
	  the draw     a backwards rush that ENDS on the burst (the recording is entered as far before its own
	               end as the burst is away), with the mode's own element over it; from SSS+ on the whole
	               world holds its breath for the last tenth of a second
	  the burst    ground, weight, its own voice; every tier adds a layer, none is only louder
	  the tone     as long as it lasts, one quiet loop on the body, and now and then a small sound of what
	               it is made of (a far hammer, a growl, drops, a bell). It lifts a little as you run.
	               In its last three seconds it sinks, and you hear it being drawn out of you
	  the blows    your hits get a light top of its element
	  the end      it breathes out and the music goes back; spent in one blow, the tone climbs into it
	Yours always goes first. Somebody else's is at OTHER, two of them at most, and none on Low.
]]
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local FormSfx = {}

FormSfx.OTHER = 0.4 -- (somebody else's mode against yours)
FormSfx.OTHERS = 2 -- (tones of others at once)
FormSfx.GAP = 0.11 -- (seconds between two of your blows that get the element's top)
FormSfx.SINK = 3 -- (its last seconds)
FormSfx._now = os.clock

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
function FormSfx.use(t: any)
	for k, v in t do
		mods[k] = v
	end
end

-- ══ what each is made of ══
-- draw { sound, pitch }: over the rush. loop { sound, level, pitch }: its tone. pulse { every how many
-- seconds, level, pitch, sounds... }: now and then. blow, out { sound, level, pitch }
local WHO: { [string]: any } = {
	edges = { draw = { "ab.steel.windup", 1 }, loop = { "ab.beam.frost", 0.8, 0.8 }, pulse = { 4.2, 0.3, 0.8, "blade.swish" }, blow = { "blade.hit", 0.3, 1.3 }, out = { "ab.steel.windup", 0.45, 0.75 } },
	anvil = { draw = { "ab.fire.windup", 1 }, loop = { "ab.beam.fire", 0.8, 0.95 }, pulse = { 3.6, 0.3, 0.6, "metal.clang" }, blow = { "metal.clang", 0.34, 1.2 }, out = { "fire.sizzle", 0.8, 0.8 } },
	wilds = { draw = { "ab.wind.windup", 0.8 }, loop = { "ab.beam.wind", 0.8, 0.7 }, pulse = { 4.8, 0.35, 0.8, "beast.growl" }, blow = { "air.pound", 0.32, 1.25 }, out = { "beast.growl", 0.5, 0.65 } },
	codex = { draw = { "ab.arcane.windup", 1 }, loop = { "ab.beam.arcane", 0.9, 1 }, pulse = { 4.4, 0.3, 1.1, "void.whisper" }, blow = { "magic.arcane.impact", 0.34, 1.2 }, out = { "heal.fall", 0.5, 0.8 } },
	storm = { draw = { "ab.volt.windup", 1 }, loop = { "ab.beam.volt", 0.9, 1 }, pulse = { 2.8, 0.4, 1, "volt.static" }, blow = { "volt.crack", 0.34, 1.15 }, out = { "thunder", 0.3, 0.7 } },
	furnace = { draw = { "ab.fire.windup", 0.85 }, loop = { "ab.beam.fire", 1, 0.72 }, pulse = { 3.4, 0.4, 0.8, "fire.sizzle" }, blow = { "magic.fire.impact", 0.34, 1.05 }, out = { "fire.sizzle", 0.8, 0.6 } },
	veil = { draw = { "ab.void.windup", 1 }, loop = { "ab.beam.void", 0.8, 1.12 }, pulse = { 4.6, 0.4, 1, "void.whisper" }, blow = { "magic.void.impact", 0.32, 1.25 }, out = { "ghost.exhale", 0.55, 1 } },
	venoms = { draw = { "ab.venom.windup", 1 }, loop = { "ab.ward.loop", 0.7, 0.68 }, pulse = { 2.6, 0.45, 0.9, "venom.bubble" }, blow = { "magic.venom.impact", 0.32, 1.1 }, out = { "reptile.hiss", 0.5, 0.7 } },
	winter = { draw = { "ab.frost.windup", 1 }, loop = { "ab.beam.frost", 1, 1.05 }, pulse = { 3.6, 0.35, 1, "frost.crackle" }, blow = { "magic.frost.impact", 0.32, 1.15 }, out = { "frost.chill", 0.6, 0.9 } },
	mountain = { draw = { "ab.earth.windup", 1 }, loop = { "ab.beam.earth", 0.9, 0.9 }, pulse = { 4.8, 0.3, 0.9, "golem.grind" }, blow = { "earth.crack", 0.34, 0.95 }, out = { "golem.crumble", 0.45, 0.9 } },
	bastion = { draw = { "ab.holy.windup", 0.8 }, loop = { "ab.ward.loop", 1, 0.9 }, pulse = { 5, 0.3, 1, "film.holy.toll" }, blow = { "shield.hit", 0.34, 0.85 }, out = { "bell.ring", 0.4, 0.6 } },
	tide = { draw = { "ab.water.windup", 1 }, loop = { "ab.beam.water", 0.75, 0.62 }, pulse = { 3.2, 0.4, 0.85, "water.bubble" }, blow = { "magic.water.impact", 0.34, 1.05 }, out = { "water.flow", 0.5, 0.7 } },
	horizon = { draw = { "ab.wind.windup", 1.15 }, loop = { "ab.beam.energy", 0.7, 1.2 }, pulse = { 4.8, 0.35, 1.2, "wind.burst" }, blow = { "wind.burst", 0.28, 1.4 }, out = { "heal.fall", 0.5, 1.1 } },
	sky = { draw = { "ab.wind.windup", 1 }, loop = { "ab.beam.wind", 1, 1.12 }, pulse = { 4.4, 0.3, 0.7, "flier.flap" }, blow = { "wind.burst", 0.28, 1.3 }, out = { "ab.whoosh.big", 0.45, 0.7 } },
	host = { draw = { "ab.steel.windup", 0.7 }, loop = { "steps.march", 0.55, 0.85 }, pulse = { 2.8, 0.4, 0.9, "armor.rattle" }, blow = { "metal.clang", 0.3, 0.9 }, out = { "cine.gong", 0.45, 0.8 } },
	bloom = { draw = { "ab.life.windup", 1 }, loop = { "ab.beam.wind", 0.5, 0.58 }, pulse = { 2.6, 0.4, 0.95, "plant.rustle", "plant.creak" }, blow = { "plant.snap", 0.3, 1.2 }, out = { "plant.creak", 0.5, 0.7 } },
	dawn = { draw = { "ab.holy.windup", 1 }, loop = { "ab.beam.holy", 1, 1 }, pulse = { 4.6, 0.4, 1, "film.holy.glow" }, blow = { "magic.holy.impact", 0.32, 1.1 }, out = { "heal.fall", 0.6, 0.9 } },
	choir = { draw = { "holy.rise", 1 }, loop = { "ab.beam.holy", 0.8, 1.25 }, pulse = { 5.2, 0.45, 1, "film.holy.glow" }, blow = { "air.pound", 0.3, 1.2 }, out = { "bell.ring", 0.5, 0.8 } },
	grave = { draw = { "ab.void.windup", 0.8 }, loop = { "ab.beam.void", 1, 0.8 }, pulse = { 4.2, 0.45, 0.85, "undead.whisper" }, blow = { "magic.void.impact", 0.32, 0.9 }, out = { "ghost.exhale", 0.6, 0.75 } },
	-- (an S-rank with no crown yet: thinner, the same kind of thing)
	fighter = { draw = { "ab.fire.windup", 1.15 }, loop = { "ab.beam.fire", 0.6, 1.15 }, pulse = { 4.8, 0.3, 1.1, "fire.sizzle" }, blow = { "metal.clang", 0.26, 1.35 }, out = { "fire.sizzle", 0.6, 1 } },
	mage = { draw = { "ab.arcane.windup", 1.1 }, loop = { "ab.beam.arcane", 0.65, 1.15 }, pulse = { 5, 0.25, 1.3, "void.whisper" }, blow = { "magic.arcane.impact", 0.28, 1.35 }, out = { "heal.fall", 0.45, 1 } },
	assassin = { draw = { "ab.void.windup", 1.15 }, loop = { "ab.beam.void", 0.6, 1.3 }, pulse = { 5, 0.3, 1.2, "void.whisper" }, blow = { "magic.void.impact", 0.26, 1.4 }, out = { "ghost.exhale", 0.45, 1.15 } },
	tanker = { draw = { "ab.earth.windup", 1.15 }, loop = { "ab.beam.earth", 0.65, 1.1 }, pulse = { 5.2, 0.25, 1.1, "golem.grind" }, blow = { "shield.hit", 0.3, 0.95 }, out = { "golem.crumble", 0.35, 1.05 } },
	ranger = { draw = { "ab.wind.windup", 1.3 }, loop = { "ab.beam.wind", 0.65, 1.3 }, pulse = { 5, 0.3, 1, "plant.rustle" }, blow = { "wind.burst", 0.24, 1.5 }, out = { "ab.whoosh.big", 0.35, 0.9 } },
	healer = { draw = { "ab.life.windup", 1.1 }, loop = { "ab.beam.holy", 0.65, 1.12 }, pulse = { 5.2, 0.35, 1, "film.holy.glow" }, blow = { "air.pound", 0.24, 1.3 }, out = { "heal.fall", 0.5, 1.05 } },
	-- (six wings: a glass tone, the wind they carry, and the six lands one after another)
	arch = {
		draw = { "holy.rise", 0.95 }, loop = { "ab.beam.holy", 0.85, 0.88 }, air = { "ab.beam.wind", 1, 0.85 },
		pulse = { 2.7, 0.34, 1, "wind.burst", "water.bubble", "frost.crackle", "fire.sizzle", "plant.rustle", "golem.grind", turn = true },
		blow = { "air.pound", 0.32, 0.9 }, out = { "holy.choir", 0.5, 0.85 },
	},
}
FormSfx.WHO = WHO
local function rowOf(who: any): any
	if who.tier == 4 then
		return WHO.arch
	end
	return (who.tier or 0) >= 1 and WHO[tostring(who.reign or "")] or WHO[string.lower(tostring(who.class or ""))] or WHO.fighter
end
FormSfx.rowOf = rowOf

local function share(who: any): number
	return if who.own then 1 else FormSfx.OTHER
end
local function play(name: string, at: any, volume: number, pitch: number?, who: any)
	local W = mod("WorldSfx")
	if W then
		pcall(W.play, name, at, { volume = volume * share(who), pitch = pitch, prio = if who.own then 3 else 1, cast = true }) -- (never a chime)
	end
end
local function later(s: number, name: string, at: any, volume: number, pitch: number?, who: any)
	task.delay(s, play, name, at, volume, pitch, who)
end

-- (the strongest of yours also get what a film would give them: client/MovieSfx)
local function cinema(part: string, who: any)
	local M = mod("MovieSfx")
	if M then
		pcall(M.mode, part, who.tier or 0, who.look and who.look.rise)
	end
end

-- ══ the draw ══
-- (a recording that builds up to its own last moment: entered so that this moment is the burst. One that
-- isn't loaded yet is moved there as soon as it is)
local function rush(name: string, root: BasePart, seconds: number, volume: number, pitch: number, who: any)
	local W = mod("WorldSfx")
	if not W then
		return
	end
	local ok, h = pcall(W.loop, name, root, { volume = volume * share(who), pitch = pitch, prio = if who.own then 3 else 1, cast = true })
	if not ok or not h then
		return
	end
	local s, from = h.sound, FormSfx._now()
	local function enter(): boolean
		local long = 0
		pcall(function()
			long = s.TimeLength
		end)
		if long <= 0 then
			return false
		end
		pcall(function()
			local left = seconds - (FormSfx._now() - from)
			s.TimePosition = math.max(0, long - left * s.PlaybackSpeed - 0.06)
		end)
		return true
	end
	pcall(function()
		s.Looped = false
		if not enter() then
			s.Loaded:Once(enter)
		end
	end)
	task.delay(seconds, function()
		h:stop(0.07)
	end)
end
function FormSfx.coming(_ch: Model, root: BasePart, who: any)
	local row, tier, burst = rowOf(who), who.tier or 0, who.burst or 0.8
	rush(if tier >= 4 then "cine.whiteout" elseif tier >= 2 then "ab.charge.big" else "wind.suck", root, burst, 0.75, 1.05 - math.min(tier, 3) * 0.05, who)
	play(row.draw[1], root, 0.6, row.draw[2], who)
	if tier >= 3 then
		later(burst * 0.35, "wind.suck", root, 0.4, 1.1, who)
	end
	if not who.own then
		return
	end
	local M, W = mod("Music"), mod("WorldSfx")
	if M then
		pcall(M.duck, 0.6, burst * 1.6)
	end
	if tier >= 3 then
		rush("film.stop", root, burst, 0.8, 1, who)
	end
	if tier >= 3 and W and burst > 0.3 then
		task.delay(burst - 0.11, function()
			pcall(W.breath, 0.1)
		end)
	end
end

-- a piece closes: plate, stone, ice, or cloth and feathers, a step higher each
local LAND = { stone = "shield.bang", wind = "ab.whoosh", ice = "frost.shatter", light = "bell.chime" }
function FormSfx.knock(at: Vector3, n: number, who: any)
	local rise = who.look and who.look.rise
	play(LAND[rise] or "metal.clang", at, (0.24 + n * 0.03) * (if rise == "light" then 1.5 else 1), 0.9 + n * 0.07, who)
end

-- ══ the burst ══
function FormSfx.burst(_ch: Model, root: BasePart, who: any)
	local at, tier = root.Position, who.tier or 0
	play("ab.boom.big", at, 0.75, 1.06 - math.min(tier, 3) * 0.08, who)
	if who.look then
		play(who.look.voice, at, 0.7, 0.95, who)
	end
	if tier >= 1 then
		later(0.02, "ab.bassdrop", at, 0.7, 1, who)
	end
	if tier >= 2 then
		later(0.05, rowOf(who).blow[1], at, 0.9, 0.7, who)
	end
	if tier >= 3 then
		later(0.06, "ab.ult.stinger", at, 0.5, if tier == 4 then 0.85 else 1, who)
	end
	if tier == 4 then
		later(0.1, "holy.swell", at, 0.7, 0.92, who)
	end
	later(0.3, "ab.debris", at, 0.35, 1, who)
	if who.own and tier >= 3 then
		cinema("burst", who)
	end
	if who.own then
		local M = mod("Music")
		if M then
			pcall(function()
				-- (a fight's track goes to its biggest part; six wings have a track of their own)
				if tier == 4 then
					M.power("archMode")
				else
					M.surge()
				end
			end)
		end
	end
end

-- ══ while it lasts ══
local worn: { [Model]: any } = {}
local lately: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any -- (whose it was: the word of its end doesn't say)
local turning = false
local function gone(ch: Model, b: any, fade: number)
	worn[ch] = nil
	for _, h in b.loops do
		pcall(h.stop, h, fade)
	end
	if b.who.own and b.who.tier == 4 then
		local M = mod("Music")
		if M then
			pcall(M.power, nil)
		end
	end
end
local function leftOf(ch: Model): number
	local untilT = tonumber(ch:GetAttribute("FormUntil"))
	return if untilT then untilT - Workspace:GetServerTimeNow() else math.huge
end
-- (four times a second for everybody who has one on)
function FormSfx.step()
	local now = FormSfx._now()
	for ch, b in worn do
		if not ch.Parent or not b.root.Parent then
			gone(ch, b, 0.1)
			continue
		elseif b.spent then
			continue
		end
		local v = b.root.AssemblyLinearVelocity
		local pace = math.clamp(v.Magnitude / 45, 0, 1)
		local left = leftOf(ch)
		local sink = math.clamp(left / FormSfx.SINK, 0, 1)
		if now - b.at > 0.7 then
			for i, h in b.loops do
				-- (the first is its tone; the second, the wings' wind, is only there when they carry you)
				local level = if i == 1 then 0.75 + 0.25 * pace else 0.12 + 0.88 * pace * pace
				h:setVolume(level * (0.55 + 0.45 * sink))
				pcall(function()
					h.sound.PlaybackSpeed = b.speed[i] * (0.76 + 0.24 * sink) * (1 + 0.05 * pace)
				end)
			end
		end
		if b.who.own and left < 2 and not b.drawn and now - b.at > 2 then
			b.drawn = true
			play("void.reverse", b.root, 0.4, 0.8, b.who)
		end
		local p = b.row.pulse
		if now >= b.next and left > 2.5 then
			local n = #p - 3
			b.k += 1
			local name = p[3 + (if p.turn then (b.k - 1) % n + 1 else math.random(1, n))]
			b.next = now + p[1] * (0.8 + math.random() * 0.4)
			play(name, b.root, p[2], p[3] * (0.95 + math.random() * 0.1), b.who)
		end
	end
end
local function run()
	if turning then
		return
	end
	turning = true
	task.spawn(function()
		while next(worn) do
			task.wait(0.25)
			local ok, err = pcall(FormSfx.step)
			if not ok then
				warn("[FormSfx] " .. tostring(err))
				task.wait(2)
			end
		end
		turning = false
	end)
end
function FormSfx.on(ch: Model, root: BasePart, who: any)
	local W = mod("WorldSfx")
	local had = worn[ch]
	lately[ch] = who
	if had then
		gone(ch, had, 0.2)
	end
	if not W then
		return
	end
	if not who.own then
		local n = 0
		for _, b in worn do
			n += if b.who.own then 0 else 1
		end
		if who.low or n >= FormSfx.OTHERS then
			return
		end
	end
	local row = rowOf(who)
	local b: any = { who = who, row = row, root = root, loops = {}, speed = {}, at = FormSfx._now(), k = 0 }
	b.next = b.at + row.pulse[1] * 0.6
	for i, l in { row.loop, if who.own and not who.low then row.air else nil } do
		local ok, h = pcall(W.loop, l[1], root, { volume = l[2] * share(who), pitch = l[3], cast = true, fadeIn = 0.6, near = 9, far = if who.own then 160 else 90, prio = if who.own then 3 else 2, bus = "foley" })
		if ok and h then
			table.insert(b.loops, h)
			pcall(function()
				b.speed[i] = h.sound.PlaybackSpeed
			end)
			b.speed[i] = b.speed[i] or 1
		end
	end
	worn[ch] = b
	run()
end
function FormSfx.off(ch: Model)
	local b = worn[ch]
	if b and not b.spent then
		gone(ch, b, 0.7)
	end
end
function FormSfx.worn(ch: Model): any
	return worn[ch]
end
-- the time ran out: quietly
function FormSfx.over(ch: Model, root: BasePart, who: any)
	who = lately[ch] or who
	local row = rowOf(who)
	play("ab.whoosh", root.Position, 0.4, 0.8, who)
	play(row.out[1], root.Position, row.out[2], row.out[3], who)
	if (who.tier or 0) >= 2 then
		later(0.1, "ab.drop.sweep", root.Position, 0.4, 1, who)
	end
end
-- all of it in one blow: the tone climbs into it, and is gone with it
function FormSfx.finish(ch: Model, root: BasePart, who: any, seconds: number)
	local b = worn[ch]
	if b then
		b.spent = true
		for i, h in b.loops do
			pcall(function()
				TweenService:Create(h.sound, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { PlaybackSpeed = b.speed[i] * 1.6 }):Play()
			end)
		end
		task.delay(seconds, function()
			if worn[ch] == b then
				gone(ch, b, 0.05)
			end
		end)
	end
	rush("ab.charge.big", root, seconds, 0.7, 1.2, who)
	play(rowOf(who).draw[1], root, 0.6, 1.25, who)
	if who.own then
		local M = mod("Music")
		if M then
			pcall(M.duck, 0.6, seconds * 1.8)
		end
	end
	task.delay(seconds, function()
		if not root.Parent then
			return
		end
		local at = root.Position
		play("ab.boom.big", at, 0.85, 0.85, who)
		play("ab.bassdrop", at, 0.8, 0.9, who)
		if who.look then
			play(who.look.voice, at, 0.6, 0.8, who)
		end
		later(0.05, "cine.impact", at, 0.6, 0.85, who)
		later(0.3, "ab.debris", at, 0.5, 0.9, who)
		if who.own and (who.tier or 0) >= 3 then
			cinema("finish", who)
		end
	end)
end

-- your own hit while it is on you: a light top, at most one in GAP
local lastBlow = 0
function FormSfx.blow(at: Vector3, weight: number?): boolean
	local now = FormSfx._now()
	if now - lastBlow < FormSfx.GAP then
		return false
	end
	for _, b in worn do
		if b.who.own and not b.spent then
			lastBlow = now
			local t = b.row.blow
			play(t[1], at, t[2] * (0.85 + 0.15 * math.clamp(weight or 1, 0, 3)), t[3] * (1.03 - 0.03 * (weight or 1)), b.who)
			return true
		end
	end
	return false
end

-- ══ on the way there ══
-- full: one sound you learn, with its own element in it; and everything it will need is loaded
function FormSfx.ready(root: BasePart, who: any)
	local row = rowOf(who)
	play("buff.up", root.Position, 0.6, 1.15, who)
	later(0.12, row.blow[1], root.Position, 0.5, 1.2, who)
	local W, M = mod("WorldSfx"), mod("Music")
	if W and W.preload then
		local names = { "wind.suck", "ab.charge.big", "ab.boom.big", "ab.bassdrop", row.draw[1], row.loop[1], row.blow[1], row.out[1], who.look and who.look.voice or "ab.boom.big" }
		if who.tier == 3 or who.tier == 4 then
			table.insert(names, "ab.ult.stinger")
		end
		if who.tier == 4 then
			table.insert(names, "cine.whiteout")
			table.insert(names, "holy.swell")
			if M then
				pcall(M.prepare, "archMode")
			end
		end
		pcall(W.preload, names)
		if (who.tier or 0) >= 3 then
			cinema("ready", who)
		end
	end
end
-- a step of the quest: each one a note higher
function FormSfx.quest(root: BasePart, who: any, k: number)
	play("wind.suck", root.Position, 0.3, 1.3, who)
	later(0.35, "holy.ding", root.Position, 0.5, 0.84 * 1.122 ^ math.clamp(k, 1, 8), who)
end
function FormSfx.woke(root: BasePart, who: any, seconds: number)
	rush("wind.suck", root, seconds, 0.7, 1.1, who)
	play(rowOf(who).draw[1], root, 0.4, 1.1, who)
	task.delay(seconds, function()
		if root.Parent then
			local at = root.Position
			if who.look then
				play(who.look.voice, at, 0.6, 1.05, who)
			end
			play("ab.bassdrop", at, 0.5, 1.1, who)
			later(0.04, "ab.ult.stinger", at, 0.4, 1.1, who)
		end
	end)
end

return FormSfx
