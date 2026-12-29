--[[
	ABILITY SOUNDS, CHECKED ON REAL ROBLOX INSTANCE TYPES (client/AbilitySfx over client/WorldSfx).
		lune run tests/ability_sfx_check
	A fake clock runs every task.delay and tween; Sound:Play is recorded (Lune can't play audio).
	  1. every move (Hunter/Abilities, all of them) resolves a cue for every beat: a wind-up, a
	     release and an impact, and a tail for the big ones; a weapon art has its family's
	     flourish, a signature move its own cue, a launcher the launch, an aerial the slam
	  2. every proc kind (chain zap, nova burst, mark pop, echo, lifesteal, ward, execute,
	     finisher) and every combo (shatter, spread, aerial, launch) has its own cue, and so do
	     the skill bar's blips
	  3. every sound a cue names is a sound of WorldSfx's bank, every one of its takes a
	     { id, "Creator Store name" } that tools/sfx/verify_ids.py checks
	  4. the tiers scale: an S-rank move is louder and lower than an E-rank one, and longer
	  5. the beats play when they should (wind-up at the cast, faded by the release; the impact
	     when a projectile gets there; the tail after), a channel loops and stops, a proc speaks
	     for CombatFx.proc's stock sounds (hushed, the mark's later pop too), the ready blip
	     comes when the cooldown is over (and not for an old one), no-mana blips
	  6. a six-Hunter fight: everyone's moves, ultimates and procs at once stay under the voice
	     cap (AbilitySfx.VOICES, WorldSfx.MAX_VOICES), an ultimate's layers are never refused, a
	     small sound only ever makes way for one as or more important, the small ones duck under
	     an ultimate, the same proc is capped per second, and a phone keeps fewer voices
	  7. the mix: everything goes through the world's SoundGroup (the Effects volume setting),
	     Reduced motion doesn't mute it, a bass drop stays level, only the common sounds preload
]]

local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance

local failures = 0
local function check(ok, msg, more)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and more and more ~= "" then "\n        " .. more else ""))
	if not ok then
		failures += 1
	end
end

-- ── the fake clock ──
local now = 0
local delayed = {}
local function schedule(at, fn, ...)
	table.insert(delayed, { at = at, fn = fn, args = table.pack(...) })
end
local function runFor(seconds)
	local target = now + seconds
	while true do
		table.sort(delayed, function(a, b)
			return a.at < b.at
		end)
		local d = delayed[1]
		if not d or d.at > target then
			break
		end
		table.remove(delayed, 1)
		now = math.max(now, d.at)
		d.fn(table.unpack(d.args, 1, d.args.n))
	end
	now = target
end
local taskStub = {
	delay = function(t, fn, ...)
		schedule(now + (t or 0), fn, ...)
	end,
	spawn = function(fn, ...)
		fn(...)
	end,
	defer = function(fn, ...)
		schedule(now, fn, ...)
	end,
	wait = function(t)
		runFor(t or 0.03)
		return t
	end,
}
local osStub = setmetatable({ clock = function()
	return now
end }, { __index = os })

-- ── what Lune's Roblox types lack: events, Sound:Play ──
local played = {} -- every sound started: { id, name, vol, speed, group, t, parent }
roblox.implementMethod("Sound", "Play", function(self)
	local group = nil
	pcall(function()
		group = self.SoundGroup and self.SoundGroup.Name
		-- (a bus of the world's mix, a SoundGroup under BitLevelingWorld, counts as in it)
		local up = self.SoundGroup and self.SoundGroup.Parent
		if up and up:IsA("SoundGroup") and up.Name == "BitLevelingWorld" then
			group = "BitLevelingWorld"
		end
	end)
	table.insert(played, { id = self.SoundId, name = self.Name, vol = self.Volume, speed = self.PlaybackSpeed, group = group, t = now, parent = self.Parent and self.Parent.ClassName or "?" })
end)
roblox.implementMethod("Sound", "Stop", function() end)
local function signal()
	return function()
		return { Connect = function()
			return { Disconnect = function() end }
		end, Once = function()
			return { Disconnect = function() end }
		end }
	end
end
for _, ev in { "Ended", "AncestryChanged", "Loaded" } do
	roblox.implementProperty("Sound", ev, signal())
end
roblox.implementProperty("Attachment", "WorldPosition", function(self)
	local p = self.Parent
	local base = if p and p:IsA("BasePart") then p.CFrame else roblox.CFrame.new()
	return (base * roblox.CFrame.new(self.Position)).Position
end)

-- ── the services ──
local dm = I.new("DataModel")
local workspace = dm:GetService("Workspace")
local cam = I.new("Camera")
cam.CFrame = roblox.CFrame.new(0, 5, 0)
cam.Parent = workspace
workspace.CurrentCamera = cam
local soundService = dm:GetService("SoundService")
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local rsStub = { WaitForChild = function(_, name)
	return if name == "LifeSim" then shared else nil
end, FindFirstChild = function(_, name)
	return if name == "LifeSim" then shared else nil
end }
local TweenService = { Create = function(_, obj, info, goal)
	return {
		Play = function()
			schedule(now + ((info and info.Time) or 0), function()
				for k, v in goal do
					pcall(function()
						obj[k] = v
					end)
				end
			end)
		end,
		Cancel = function() end,
		Completed = { Connect = function() end },
	}
end }
local preloads = {}
local uis = { TouchEnabled = false, KeyboardEnabled = true, MouseEnabled = true, InputBegan = { Connect = function() end } }
local services = {
	Players = { LocalPlayer = { Name = "Tester", UserId = 101 } }, ReplicatedStorage = rsStub, TweenService = TweenService,
	Workspace = workspace, SoundService = soundService, UserInputService = uis,
	ContentProvider = { PreloadAsync = function(_, list)
		for _, s in list do
			preloads[s.SoundId] = true
		end
	end },
	RunService = { RenderStepped = { Connect = function() end }, Heartbeat = { Connect = function() end }, IsStudio = function()
		return false
	end },
}
local seed = 11
local RandomStub = { new = function(s)
	local state = s or seed
	seed += 1
	local function nxt()
		state = (state * 1103515245 + 12345) % 2147483648
		return state / 2147483648
	end
	return {
		NextInteger = function(_, a, b)
			return a + math.floor(nxt() * (b - a + 1))
		end,
		NextNumber = function(_, a, b)
			return (a or 0) + nxt() * ((b or 1) - (a or 0))
		end,
	}
end }
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = roblox.CFrame,
	Color3 = roblox.Color3, Enum = roblox.Enum, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence,
	NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	TweenInfo = { new = function(t)
		return { Time = t }
	end },
	Random = RandomStub, task = taskStub, os = osStub,
	game = { GetService = function(_, name)
		return services[name] or dm:GetService(name)
	end },
	warn = function() end,
}
math.randomseed(5)

local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Config = Loader.require(shared.Config)
local Abilities = Loader.require(shared.Hunter.Abilities)
local okS, Sfx = pcall(Loader.require, client.Sfx)
local okW, WorldSfx = pcall(Loader.require, client.WorldSfx)
check(okW, "client/WorldSfx loads" .. (if okW then "" else ": " .. tostring(WorldSfx)))
local okA, AbilitySfx = pcall(Loader.require, client.AbilitySfx)
check(okA, "client/AbilitySfx loads" .. (if okA then "" else ": " .. tostring(AbilitySfx)))
if not (okW and okA) then
	process.exit(1)
end
if okS then
	pcall(Sfx.start, Config.sfx)
end
AbilitySfx.init({ me = 101 })
runFor(0.5)
local V = roblox.Vector3
local function at(x, z)
	return { x, 3, z }
end
local function settle()
	runFor(12)
	AbilitySfx.reset()
	WorldSfx.stopAll()
	runFor(1)
end

-- ── 1. every move, every beat ──
print("\n1. every move resolves a cue for every beat")
local SOUNDS = WorldSfx.SOUNDS
local missingBeat, badName, total = {}, {}, 0
local layersOf = { windup = 0, release = 0, impact = 0, tail = 0 }
local used = {}
local function noteNames(list, where)
	for _, l in list do
		used[l[1]] = true
		if not SOUNDS[l[1]] then
			table.insert(badName, where .. " -> " .. tostring(l[1]))
		end
	end
end
local bigMoves, tails = 0, 0
for _, ab in Abilities.list do
	total += 1
	local big = ab.tier >= 5 or ab.slot == "G"
	for _, beat in { "windup", "release", "impact", "tail" } do
		local ok, cue = pcall(AbilitySfx.cue, ab, beat)
		if not ok then
			table.insert(missingBeat, ab.id .. "." .. beat .. " (error: " .. tostring(cue) .. ")")
		else
			layersOf[beat] += #cue
			noteNames(cue, ab.id .. "." .. beat)
			if #cue == 0 and (beat ~= "tail" or big) then
				table.insert(missingBeat, ab.id .. "." .. beat)
			end
			if beat == "tail" and #cue > 0 then
				tails += 1
			end
		end
	end
	if big then
		bigMoves += 1
	end
end
check(total >= 700, string.format("%d moves (Hunter/Abilities)", total))
check(#missingBeat == 0, string.format("every move has a wind-up, a release and an impact, and every big one a tail (%d missing%s)", #missingBeat, if #missingBeat > 0 then ": " .. table.concat(missingBeat, ", ", 1, math.min(6, #missingBeat)) else ""))
check(tails >= bigMoves, string.format("%d big moves (A, S, ultimates) have a tail (%d tails)", bigMoves, tails))
print(string.format("        layers: %d wind-up, %d release, %d impact, %d tail", layersOf.windup, layersOf.release, layersOf.impact, layersOf.tail))
-- the element, the shape and the tier each change the cue
local function names(cue)
	local out = {}
	for _, l in cue do
		out[l[1]] = true
	end
	return out
end
local fireWind = names(AbilitySfx.cue({ id = "t1", element = "fire", shape = "projectile", kind = "projectile", tier = 2, slot = "Q" }, "windup"))
local frostWind = names(AbilitySfx.cue({ id = "t2", element = "frost", shape = "projectile", kind = "projectile", tier = 2, slot = "Q" }, "windup"))
check(fireWind["ab.fire.windup"] and frostWind["ab.frost.windup"] and not fireWind["ab.frost.windup"], "each element winds up its own way (fire licks, ice crackling...)")
local winds = {}
for el, def in AbilitySfx.EL do
	winds[def.windup] = true
end
local nWinds = 0
for _ in winds do
	nWinds += 1
end
check(nWinds >= 12, string.format("%d elements' own wind-ups", nWinds))
local boltRel = names(AbilitySfx.cue({ id = "t3", element = "fire", shape = "projectile", kind = "projectile", tier = 3 }, "release"))
local beamRel = names(AbilitySfx.cue({ id = "t4", element = "fire", shape = "lance", kind = "beam", tier = 3 }, "release"))
check(boltRel["ab.whoosh"] and beamRel["ab.beam.start"], "a projectile whooshes, a beam starts its beam")
local eImp = names(AbilitySfx.cue({ id = "t5", element = "earth", shape = "strike", kind = "strike", tier = 1 }, "impact"))
local cImp = names(AbilitySfx.cue({ id = "t6", element = "earth", shape = "strike", kind = "strike", tier = 3 }, "impact"))
local sImp = names(AbilitySfx.cue({ id = "t7", element = "earth", shape = "strike", kind = "strike", tier = 6 }, "impact"))
check(eImp["ab.hit.light"] and cImp["ab.hit"] and sImp["ab.hit.heavy"], "impacts by weight: light (E-D), medium (C-B), heavy (A-S)")
check(sImp["ab.bassdrop"] and not cImp["ab.bassdrop"], "an S-rank's landing drops the bass, a C-rank's doesn't")
local ultRel = names(AbilitySfx.cue({ id = "t8", element = "holy", shape = "nova", kind = "aoe", tier = 4, slot = "G" }, "release"))
check(ultRel["ab.ult.stinger"], "an ultimate rings the cinematic stinger")
do
	-- (every class's ultimate has a voice of its own: the stinger's pitch and a sound on top,
	-- and a boom where it lands at every rank)
	local seen, clash, quiet = {}, {}, {}
	for _, class in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
		local rel = AbilitySfx.cue({ id = "tu_" .. class, class = class, element = "physical", shape = "nova", kind = "aoe", tier = 2, slot = "G" }, "release")
		local sig = ""
		for _, l in rel do
			if l[1] == "ab.ult.stinger" then
				sig ..= string.format("%.2f", l[3] or 1)
			end
		end
		local extra = AbilitySfx.ULT_VOICE[class] and AbilitySfx.ULT_VOICE[class].extra[1] or "?"
		sig ..= "/" .. extra
		if seen[sig] then
			table.insert(clash, class .. "=" .. seen[sig])
		end
		seen[sig] = class
		local imp = names(AbilitySfx.cue({ id = "tui_" .. class, class = class, element = "physical", shape = "nova", kind = "aoe", tier = 2, slot = "G" }, "impact"))
		if not imp["ab.bassdrop"] then
			table.insert(quiet, class)
		end
	end
	check(#clash == 0, "every class's ultimate sounds its own (the stinger's pitch, a sound of its own on top)", table.concat(clash, ", "))
	check(#quiet == 0, "an ultimate lands with a boom at every rank", table.concat(quiet, ", "))
end
local blastImp = names(AbilitySfx.cue({ id = "t9", element = "fire", shape = "eruption", kind = "aoe", tier = 6 }, "impact"))
check(blastImp["ab.boom.big"] and blastImp["ab.crack"], "an S-rank eruption: the big explosion, the ground cracking")
local slamImp = names(AbilitySfx.cue({ id = "t10", element = "earth", shape = "leap", kind = "dash", tier = 3 }, "impact"))
check(slamImp["ab.slam"] and slamImp["ab.crack"], "a leap lands in a slam and a ground crack")
local dashRel = names(AbilitySfx.cue({ id = "t11", element = "wind", shape = "dash", kind = "dash", tier = 2 }, "release"))
local blinkRel = names(AbilitySfx.cue({ id = "t12", element = "void", shape = "blink", kind = "blink", tier = 2 }, "release"))
check(dashRel["ab.dash"] and blinkRel["ab.teleport"], "a dash dashes, a blink teleports")
local healRel = names(AbilitySfx.cue({ id = "t13", element = "life", shape = "motes", kind = "heal", tier = 2 }, "release"))
local wardRel = names(AbilitySfx.cue({ id = "t14", element = "holy", shape = "dome", kind = "shield", tier = 2 }, "release"))
local buffRel = names(AbilitySfx.cue({ id = "t15", element = "physical", shape = "aura", kind = "buff", tier = 2 }, "release"))
check(healRel["ab.heal"] and wardRel["ab.shield"] and buffRel["ab.buff"], "heals, shields and buffs each have their own")
-- weapon arts, signatures, launchers, aerials
local arts, artsOk, sigs, sigsOk, launch, launchOk, aerial, aerialOk = 0, 0, 0, 0, 0, 0, 0, 0
local flourishes = {}
for _, ab in Abilities.list do
	if ab.family then
		arts += 1
		local rel = names(AbilitySfx.cue(ab, "release"))
		local cat = WorldSfx.weaponCategory(ab.family)
		local f = AbilitySfx.FLOURISH[cat]
		if f and rel[f] then
			artsOk += 1
			flourishes[f] = true
		end
	end
	if ab.fx and AbilitySfx.SIGNATURE[ab.fx] then
		sigs += 1
		local sig = AbilitySfx.SIGNATURE[ab.fx]
		local ok = true
		for beat, list in sig do
			local got = names(AbilitySfx.cue(ab, beat))
			for _, l in list do
				if string.sub(l[1], 1, 1) ~= "@" and not got[l[1]] then
					ok = false
				end
			end
		end
		if ok then
			sigsOk += 1
		end
	end
	if ab.launch then
		launch += 1
		if names(AbilitySfx.cue(ab, "impact"))["ab.launch"] then
			launchOk += 1
		end
	end
	if ab.aerial then
		aerial += 1
		if names(AbilitySfx.cue(ab, "impact"))["ab.aerial"] then
			aerialOk += 1
		end
	end
end
local nFlourish = 0
for _ in flourishes do
	nFlourish += 1
end
check(arts > 0 and artsOk == arts, string.format("every weapon art (%d) adds its family's flourish (%d flourishes heard)", arts, nFlourish))
check(sigs >= 60 and sigsOk == sigs, string.format("%d signature moves play their own cue (%d ok)", sigs, sigsOk))
for fx in AbilitySfx.SIGNATURE do
	local found = false
	for _, ab in Abilities.list do
		if ab.fx == fx then
			found = true
			break
		end
	end
	if not found then
		check(false, "SIGNATURE." .. fx .. " is a move's fx")
	end
end
check(launch > 0 and launchOk == launch, string.format("every launcher (%d) launches", launch))
check(aerial > 0 and aerialOk == aerial, string.format("every aerial finisher (%d) slams", aerial))

-- ── 2. procs, combos, the skill bar ──
print("\n2. procs, combos and the skill bar")
for kind, label in AbilitySfx.PROC_NAMES do
	local cue = AbilitySfx.procCue(kind, nil, "fire")
	noteNames(cue, "proc." .. kind)
	check(#cue > 0 and AbilitySfx.PROC[kind] ~= nil, string.format("proc %s (%s): %d layers, led by %s", kind, label, #cue, if cue[1] then cue[1][1] else "?"))
end
local pop = AbilitySfx.procCue("pop", nil, "void")
noteNames(pop, "proc.mark.pop")
check(#pop > 0 and pop[1][1] == "ab.proc.mark", "a mark pops when its hold is over")
for _, combo in { "shatter", "spread", "aerial", "launch" } do
	local cue = AbilitySfx.procCue("burst", combo, "lightning")
	noteNames(cue, "combo." .. combo)
	check(#cue > 0 and cue[1][1] == "ab.combo." .. combo or (combo == "aerial" and cue[1][1] == "ab.aerial") or (combo == "launch" and cue[1][1] == "ab.launch"), string.format("combo %s: %d layers, led by %s", combo, #cue, cue[1] and cue[1][1] or "?"))
end
for _, ui in { "ready", "noMana" } do
	local cue = AbilitySfx.uiCue(ui)
	noteNames(cue, "ui." .. ui)
	check(#cue > 0, string.format("the skill bar's %s blip: %s", ui, cue[1] and cue[1][1] or "?"))
end

-- ── 2b. the beats of a move's own way (client/PlayVoices) ──
print("\n2b. every beat of every behaviour is heard")
do
	local Voices = Loader.require(client.PlayVoices)
	local fs = require("@lune/fs")
	-- what the server says, per play, out of its own files
	local says, own = {}, {}
	for _, name in fs.readDir("src/server/HunterLive") do
		if string.match(name, "^Plays.*%.luau$") then
			local play = nil
			for line in string.gmatch(fs.readFile("src/server/HunterLive/" .. name), "[^\n]+") do
				play = string.match(line, "function R%.(%w+)%(") or play
				-- (a pack says it through a helper of its own)
				for ev in string.gmatch(line, "%f[%w]say%(\"(%w+)\"") do
					if play then
						says[play] = says[play] or {}
						says[play][ev] = true
					end
				end
			end
		end
	end
	-- (those that sound where they are drawn)
	for _, name in fs.readDir("src/client") do
		if string.match(name, "^PlayFxBlades.*%.luau$") then
			local play = nil
			for line in string.gmatch(fs.readFile("src/client/" .. name), "[^\n]+") do
				play = string.match(line, "ON%.(%w+) = {") or play
				if play and string.find(line, "sound(", 1, true) then
					own[play] = true
				end
			end
		end
	end
	local mute, wrong, nPlays, nBeats = {}, {}, 0, 0
	for play, evs in says do
		nPlays += 1
		for ev in evs do
			nBeats += 1
			local layers = Voices.of(play, ev)
			-- (a beat that only ends something may be quiet)
			if not layers and not own[play] and ev ~= "gone" then
				table.insert(mute, play .. " " .. ev)
			end
		end
	end
	table.sort(mute)
	check(nPlays >= 60 and #mute == 0, string.format("%d behaviours, %d beats: none is silent", nPlays, nBeats), table.concat(mute, ", "))
	for play, set in Voices.VOICES do
		for ev, layers in set do
			for _, l in layers do
				local first = string.sub(l[1], 1, 1)
				if first ~= "@" and first ~= "#" then
					used[l[1]] = true
					if not SOUNDS[l[1]] then
						table.insert(wrong, play .. " " .. ev .. ": " .. l[1])
					end
				end
				if l[2] <= 0 or l[2] > 1 or (l[3] or 1) < 0.6 or (l[3] or 1) > 1.6 then
					table.insert(wrong, play .. " " .. ev .. ": how loud or how high")
				end
			end
			if not says[play] or not says[play][string.match(ev, "^%w+")] then
				table.insert(wrong, play .. " " .. ev .. ": nobody says it")
			end
		end
	end
	table.sort(wrong)
	check(#wrong == 0, "each names a sound of the bank, and a beat there is", table.concat(wrong, ", "))
	-- and it is really played
	local silent = {}
	for play, set in Voices.VOICES do
		for ev in set do
			settle()
			local ok, played = pcall(AbilitySfx.beat, { play = play, ev = string.match(ev, "^%w+"), form = string.match(ev, " (%w+)$"), n = 1, player = 1, ability = nil, element = "fire", tier = 3, slot = "E", at = at(0, 4), to = at(0, 9), k = 2 })
			if not ok or played ~= true then
				table.insert(silent, play .. " " .. ev .. (if ok then "" else " (" .. tostring(played) .. ")"))
			end
		end
	end
	table.sort(silent)
	check(#silent == 0, "each of them plays", table.concat(silent, ", ", 1, math.min(#silent, 8)))
end

-- ── 3. the bank ──
print("\n3. every sound is in the verified bank")
check(#badName == 0, string.format("every layer names a sound of WorldSfx's bank (%d don't%s)", #badName, if #badName > 0 then ": " .. table.concat(badName, ", ", 1, math.min(6, #badName)) else ""))
local badEl = {}
for el, def in AbilitySfx.EL do
	for _, k in { "windup", "loop", "tail" } do
		if def[k] then
			used[def[k]] = true
			if not SOUNDS[def[k]] then
				table.insert(badEl, el .. "." .. k)
			end
		end
	end
end
check(#badEl == 0, "every element's wind-up, loop and tail is a bank sound" .. (if #badEl > 0 then " (not: " .. table.concat(badEl, ", ") .. ")" else ""))
used["ab.ward.loop"] = true
local abSounds, abIds, badIds, unused = 0, 0, {}, {}
for name, def in SOUNDS do
	if string.sub(name, 1, 3) == "ab." then
		abSounds += 1
		if not used[name] then
			table.insert(unused, name)
		end
		for _, v in def.v do
			abIds += 1
			if type(v[1]) ~= "number" or type(v[2]) ~= "string" or v[2] == "" then
				table.insert(badIds, name)
			end
		end
	end
end
check(#badIds == 0, string.format("the abilities' %d sounds have %d takes, each { id, \"Creator Store name\" } (tools/sfx/verify_ids.py checks them)", abSounds, abIds))
check(#unused == 0, "every ability sound is used by some cue" .. (if #unused > 0 then " (unused: " .. table.concat(unused, ", ") .. ")" else ""))

-- ── 4. the tiers ──
print("\n4. the tiers scale")
local ve, pe = AbilitySfx.size(1, "Q")
local vs, ps = AbilitySfx.size(6, "Q")
check(vs > ve and ps < pe, string.format("S louder and lower than E (volume %.2f vs %.2f, pitch %.2f vs %.2f)", vs, ve, ps, pe))
local function playedBy(d)
	local from = #played
	AbilitySfx.play(d)
	runFor(4)
	local n, vol, speed = 0, 0, 0
	for i = from + 1, #played do
		n += 1
		vol += played[i].vol
		speed += played[i].speed
	end
	settle()
	return n, (if n > 0 then vol / n else 0), (if n > 0 then speed / n else 0)
end
-- the same fire projectile at E and at S
local nE, volE, spE = playedBy({ ability = "?", element = "fire", shape = "projectile", tier = 1, slot = "Q", player = 202, at = at(0, 0), to = at(10, 0) })
local nS, volS, spS = playedBy({ ability = "?", element = "fire", shape = "projectile", tier = 6, slot = "Q", player = 202, at = at(0, 0), to = at(10, 0) })
check(nS > nE, string.format("S has more layers (longer: a heavy release, a tail): %d vs %d sounds", nS, nE))
check(spS < spE, string.format("S plays lower (mean PlaybackSpeed %.2f vs %.2f)", spS, spE))
local loudS = 0
for _, l in AbilitySfx.cue({ element = "fire", shape = "projectile", kind = "projectile", tier = 6 }, "impact") do
	loudS = math.max(loudS, l[2])
end
check(volS > 0 and vs / ve > 1.3, string.format("S's level %.2fx E's (mean sound volume %.2f vs %.2f)", vs / ve, volS, volE))

-- ── 5. the beats ──
print("\n5. the beats")
local layerLog = {}
AbilitySfx.onLayer = function(name, prio, vol, where)
	table.insert(layerLog, { name = name, prio = prio, vol = vol, at = where, t = now })
end
local function logged(name, from)
	for i = from or 1, #layerLog do
		if layerLog[i].name == name then
			return layerLog[i]
		end
	end
	return nil
end
-- fireball: wind-up at the cast, release on "ability", impact when it gets there (60 studs at 130)
local fireball = Abilities.byId.fireball or (function()
	for _, ab in Abilities.list do
		if ab.fx == "fireball" then
			return ab
		end
	end
	return nil
end)()
check(fireball ~= nil, "the fireball is a move")
local cast0 = #layerLog
AbilitySfx.cast({ ability = fireball.id, element = "fire", tier = fireball.tier, slot = "Q", player = 101, at = at(0, 0), cast = 0.4 })
check(logged("ab.fire.windup", cast0 + 1) ~= nil, "the cast winds up in fire")
runFor(0.4)
local rel0 = #layerLog
local t0 = now
AbilitySfx.play({ ability = fireball.id, element = "fire", tier = fireball.tier, slot = "Q", player = 101, at = at(0, 0), to = at(60, 0), targets = { at(60, 0) } })
check(logged("fire.ball", rel0 + 1) ~= nil, "the fireball's own release (its signature cue)")
runFor(1.5)
local hit = logged("fire.burst", rel0 + 1)
check(hit ~= nil and hit.t - t0 > 0.3, string.format("its impact when it gets there (%.2f s later, 60 studs at %s)", if hit then hit.t - t0 else -1, tostring(fireball.speed or 130)))
check(hit ~= nil and typeof(hit.at) == "Vector3" and (hit.at - V.new(60, 3, 0)).Magnitude < 0.1, "...where it lands")
settle()
-- an ultimate: stinger heard everywhere by its caster, a tail after, the bass drop
local ult = nil
for _, ab in Abilities.list do
	if ab.slot == "G" and ab.tier == 6 and (ab.shape == "meteor" or ab.shape == "nova") then
		ult = ab
		break
	end
end
local u0 = #layerLog
AbilitySfx.play({ ability = ult.id, element = ult.element, tier = 6, slot = "G", player = 101, at = at(0, 0), to = at(12, 0) })
runFor(3)
local sting = logged("ab.ult.stinger", u0 + 1)
check(sting ~= nil and sting.at == nil, "your ultimate's stinger is heard everywhere (not placed)")
check(logged("ab.bassdrop", u0 + 1) ~= nil and logged("ab.drop.sweep", u0 + 1) ~= nil, "an S-rank ultimate: the bass drop and the sweep after")
settle()
local o0 = #layerLog
AbilitySfx.play({ ability = ult.id, element = ult.element, tier = 6, slot = "G", player = 303, at = at(20, 0), to = at(25, 0) })
runFor(0.2)
local sting2 = logged("ab.ult.stinger", o0 + 1)
check(sting2 ~= nil and sting2.at ~= nil, "another Hunter's ultimate rings where it is")
settle()
-- the wind-up fades when the move is released
AbilitySfx.cast({ ability = ult.id, element = ult.element, tier = 6, slot = "G", player = 101, at = at(0, 0), cast = 1 })
runFor(0.05)
local wound = table.clone(AbilitySfx.windupVoices(101, ult.id))
check(#wound >= 3, string.format("an S-rank ultimate's wind-up: %d sounds (the element's charge, a riser, the big riser)", #wound))
local stillOn = 0
for _, v in wound do
	if not v.gone then
		stillOn += 1
	end
end
AbilitySfx.play({ ability = ult.id, element = ult.element, tier = 6, slot = "G", player = 101, at = at(0, 0), to = at(12, 0) })
runFor(0.3)
local after = 0
for _, v in wound do
	if not v.gone then
		after += 1
	end
end
check(stillOn == #wound and after == 0, string.format("the release fades the wind-up out (%d playing before it, %d after)", stillOn, after))
settle()
-- a channel: its loop for as long as it lasts, then stops
local beamMove = nil
for _, ab in Abilities.list do
	if ab.kind == "zone" and (ab.duration or 0) >= 3 and ab.element == "fire" then
		beamMove = ab
		break
	end
end
local loops0 = AbilitySfx.stats.loops
AbilitySfx.play({ ability = beamMove.id, element = "fire", tier = beamMove.tier, slot = beamMove.slot, player = 101, at = at(0, 0), to = at(8, 0), duration = beamMove.duration })
runFor(0.5)
check(AbilitySfx.stats.loops == loops0 + 1, string.format("%s (a %s zone, %ss) loops its channel", beamMove.id, beamMove.element, tostring(beamMove.duration)))
local loopingNow = 0
for _, s in soundService:GetDescendants() do
	if s:IsA("Sound") and s.Looped then
		loopingNow += 1
	end
end
for _, s in workspace:GetDescendants() do
	if s:IsA("Sound") and s.Looped then
		loopingNow += 1
	end
end
check(loopingNow >= 1, "...a looped sound")
runFor(10)
local loopingAfter = 0
for _, s in workspace:GetDescendants() do
	if s:IsA("Sound") and s.Looped then
		loopingAfter += 1
	end
end
check(loopingAfter == 0, "...that stops when it's over")
settle()
-- a proc speaks for CombatFx.proc's stock sounds
local drewWith = nil
local function fakeDraw(d)
	-- (what CombatFx.proc does for its sound: WorldSfx.play)
	drewWith = WorldSfx.play("heal.sparkle", V.new(0, 3, 0), { volume = 0.6 })
end
local p0 = #played
AbilitySfx.proc({ kind = "heal", rank = 3, player = 101, at = at(0, 0) }, fakeDraw)
runFor(0.5)
local sparkleStock = 0
for i = p0 + 1, #played do
	if played[i].name == "heal.sparkle" then
		sparkleStock += 1
	end
end
check(drewWith == false, "CombatFx.proc's stock sound is hushed while AbilitySfx speaks for the proc")
check(logged("ab.proc.drain") ~= nil, "the lifesteal drains")
check(WorldSfx.play("heal.sparkle", V.new(0, 3, 0), { volume = 0.6 }) ~= false, "...and WorldSfx.play speaks again after")
settle()
-- the mark: set now, pop after its hold; CombatFx's own pop at that spot hushed
local m0 = #layerLog
AbilitySfx.proc({ kind = "mark", rank = 4, player = 101, at = at(4, 4), delay = 1 }, function() end)
runFor(0.5)
check(logged("ab.proc.mark.set", m0 + 1) ~= nil and logged("ab.proc.mark", m0 + 1) == nil, "a mark is set (no pop yet)")
check(WorldSfx.play("blade.hit", V.new(4, 3, 4)) == false, "...its spot is hushed for CombatFx's later pop")
runFor(0.7)
check(logged("ab.proc.mark", m0 + 1) ~= nil, "...and it pops after its hold")
settle()
-- combos from the server's procs
for _, combo in { "shatter", "spread", "aerial" } do
	local c0 = #layerLog
	AbilitySfx.proc({ kind = if combo == "spread" then "chain" elseif combo == "shatter" then "burst" else "slash", combo = combo, element = "lightning", rank = 3, player = 101, from = at(0, 0), to = at(5, 0) })
	runFor(0.3)
	local lead = if combo == "aerial" then "ab.aerial" else "ab.combo." .. combo
	check(logged(lead, c0 + 1) ~= nil, "the " .. combo .. " combo plays " .. lead)
	settle()
end
-- the skill bar
local r0 = #layerLog
AbilitySfx.cooldown("R", 3)
runFor(2)
AbilitySfx.cooldown("R", 4) -- (used again: the old one never blips)
runFor(1.5)
check(logged("ab.ui.ready", r0 + 1) == nil, "an old cooldown doesn't blip")
runFor(3)
local ready = logged("ab.ui.ready", r0 + 1)
check(ready ~= nil and ready.at == nil, "the move is ready again: a blip (heard everywhere)")
local q0 = #layerLog
AbilitySfx.cooldown("Q", 0.6)
runFor(1)
check(logged("ab.ui.ready", q0 + 1) == nil, "a short cooldown doesn't blip")
local n0 = #layerLog
AbilitySfx.noMana("E")
runFor(0.1)
check(logged("ab.ui.nomana", n0 + 1) ~= nil, "not enough mana: its blip")
for _ = 1, 10 do
	AbilitySfx.noMana("E")
end
runFor(0.5)
local nm = 0
for i = n0 + 1, #layerLog do
	if layerLog[i].name == "ab.ui.nomana" then
		nm += 1
	end
end
check(nm <= 3, string.format("mashing it: %d no-mana blips in a second (at most 3)", nm))
settle()
-- a move's blows landing on more foes (fx "dmg"): a lighter hit on each, a few at most
local nova = nil
for _, ab in Abilities.list do
	-- (a burst round you, of frost where there still is one: more and more of them are a play of their own)
	if ab.shape == "nova" and ab.tier <= 3 and (nova == nil or (ab.element == "frost" and nova.element ~= "frost")) then
		nova = ab
	end
end
AbilitySfx.play({ ability = nova.id, element = "frost", tier = nova.tier, slot = nova.slot, player = 101, at = at(0, 0) })
runFor(0.2)
local d0 = #layerLog
for k = 1, 6 do
	AbilitySfx.dmg({ at = at(k, 1), amount = 10, kind = "monster", element = "frost", targetId = k })
	runFor(0.05)
end
local dmgHits = 0
for i = d0 + 1, #layerLog do
	if layerLog[i].name == "ab.hit.light" then
		dmgHits += 1
	end
end
check(dmgHits == 3, string.format("a move's blows on more foes: %d lighter hits (at most 3)", dmgHits))
local far0 = #layerLog
AbilitySfx.dmg({ at = at(200, 0), amount = 10, kind = "monster", element = "frost" })
runFor(0.8)
AbilitySfx.dmg({ at = at(1, 1), amount = 10, kind = "monster", element = "frost" })
check(#layerLog == far0, "a blow far from a move's impact, or after it, stays the weapon's own (no extra hit)")
settle()

-- ── 6. a six-Hunter fight ──
print("\n6. a six-Hunter fight")
AbilitySfx.onLayer = nil
local peak, peakWorld = 0, 0
local prio3Asked, prio3Played = 0, 0
AbilitySfx.onLayer = function(name, prio)
	if prio == 3 then
		prio3Played += 1
	end
end
for k in AbilitySfx.stats do
	if type(AbilitySfx.stats[k]) == "number" then
		AbilitySfx.stats[k] = 0
	end
end
AbilitySfx.stats.cappedByPrio = { 0, 0, 0 }
AbilitySfx.stats.evictedByPrio = { 0, 0, 0 }
local worldDropped0 = WorldSfx.stats.dropped
-- each Hunter: a spread of moves (low, mid, high tiers), a burst of procs; two ultimates
local byTier = {}
for _, ab in Abilities.list do
	byTier[ab.tier] = byTier[ab.tier] or {}
	table.insert(byTier[ab.tier], ab)
end
local hunters = { 101, 102, 103, 104, 105, 106 }
local kinds = { "chain", "burst", "slash", "mark", "heal", "shield", "execute", "echo" }
local function sample()
	local a = AbilitySfx.voices()
	local w = WorldSfx.activeCount()
	peak = math.max(peak, a)
	peakWorld = math.max(peakWorld, w)
end
local ultLayers = 0
for step = 0, 19 do
	for i, uid in hunters do
		local x, z = (i - 3.5) * 8, (step % 5) * 3
		local tier = ((step + i) % 4) + 1
		local list = byTier[tier]
		local ab = list[((step * 7 + i * 13) % #list) + 1]
		AbilitySfx.cast({ ability = ab.id, element = ab.element, tier = ab.tier, slot = ab.slot, player = uid, at = at(x, z), cast = 0.2 })
		AbilitySfx.play({ ability = ab.id, element = ab.element, tier = ab.tier, slot = ab.slot, player = uid, at = at(x, z), to = at(x + 10, z), targets = { at(x + 10, z), at(x + 12, z + 2) }, duration = ab.duration })
		for j = 1, 2 do
			local kind = kinds[((step + i + j) % #kinds) + 1]
			AbilitySfx.proc({ kind = kind, element = ab.element, rank = tier, player = uid, at = at(x + j, z), from = at(x, z), to = at(x + 6, z) })
		end
		sample()
	end
	if step == 5 or step == 12 then
		-- two ultimates go off in the middle of it
		for u = 1, 2 do
			local big = byTier[6][(step + u) % #byTier[6] + 1]
			local cue = AbilitySfx.cue(big, "release", { slot = "G" })
			ultLayers += #cue
			AbilitySfx.play({ ability = big.id, element = big.element, tier = 6, slot = "G", player = hunters[u], at = at(u * 6, 0), to = at(u * 6 + 10, 0) })
			sample()
		end
	end
	for _ = 1, 6 do
		runFor(0.05)
		sample()
	end
end
runFor(10)
local S = AbilitySfx.stats
check(peak <= AbilitySfx.VOICES, string.format("at most %d ability sounds at once (peak %d)", AbilitySfx.VOICES, peak))
check(peakWorld <= WorldSfx.MAX_VOICES, string.format("at most %d world sounds at once (peak %d)", WorldSfx.MAX_VOICES, peakWorld))
check(S.cappedByPrio[3] == 0, string.format("no ultimate's or big move's layer was refused (%d refused: %d small, %d mid)", S.cappedByPrio[3], S.cappedByPrio[1], S.cappedByPrio[2]))
check(S.evicted > 0 and (S.evictedByPrio[3] or 0) <= S.evicted, string.format("the small made way: %d stopped early (%d small, %d mid, %d big)", S.evicted, S.evictedByPrio[1], S.evictedByPrio[2], S.evictedByPrio[3]))
check(S.ducked > 0, string.format("the small sounds ducked under the ultimates (%d layers at %.0f%%)", S.ducked, AbilitySfx.DUCK * 100))
check(S.rated > 0, string.format("repeats capped per second (%d cues held back)", S.rated))
print(string.format("        burst (6 Hunters, 20 rounds of a move and 2 procs each, 4 ultimates): %d layers played, peak %d ability voices (cap %d), peak %d world voices (cap %d), %d stopped early, %d refused (no room), %d cues held (a Hunter's %d layers a second), %d cues rate-capped, %d ducked, %d loops; WorldSfx dropped %d", S.played, peak, AbilitySfx.VOICES, peakWorld, WorldSfx.MAX_VOICES, S.evicted, S.capped, S.held, AbilitySfx.CASTER_PER_SECOND, S.rated, S.ducked, S.loops, WorldSfx.stats.dropped - worldDropped0))
settle()
-- a Hunter out of earshot takes no one's place
for i, uid in hunters do
	local ab = byTier[4][i]
	AbilitySfx.play({ ability = ab.id, element = ab.element, tier = 4, slot = ab.slot, player = uid, at = at(i * 4, 0), to = at(i * 4 + 8, 0) })
end
runFor(0.05)
local ev0, near0 = AbilitySfx.stats.evicted, AbilitySfx.voices()
for k = 1, 5 do
	local big = byTier[6][k]
	AbilitySfx.play({ ability = big.id, element = big.element, tier = 6, slot = "G", player = 900 + k, at = at(3000 + k * 10, 0), to = at(3010 + k * 10, 0) })
end
runFor(0.05)
check(AbilitySfx.stats.evicted == ev0 and AbilitySfx.voices() >= near0 - 2, string.format("five ultimates 3000 studs away take no one's place (%d near sounds kept)", AbilitySfx.voices()))
settle()
-- the same proc, twenty times in a second
local same0 = 0
AbilitySfx.onLayer = function(name)
	if name == "ab.proc.chain" then
		same0 += 1
	end
end
for k = 1, 20 do
	AbilitySfx.proc({ kind = "chain", element = "lightning", rank = 3, player = 104, from = at(0, 0), to = at(k, 0) })
	runFor(0.04)
end
check(same0 <= 6, string.format("twenty chain zaps in a second: %d heard (the chain's cap is 6)", same0))
settle()
-- a phone keeps fewer voices
AbilitySfx.init({ phone = true })
local phonePeak = 0
AbilitySfx.onLayer = nil
for step = 0, 9 do
	for i, uid in hunters do
		local ab = byTier[(i % 6) + 1][step + 1]
		AbilitySfx.play({ ability = ab.id, element = ab.element, tier = ab.tier, slot = ab.slot, player = uid, at = at(i * 4, step), to = at(i * 4 + 8, step) })
		phonePeak = math.max(phonePeak, AbilitySfx.voices())
	end
	runFor(0.1)
end
check(AbilitySfx.isPhone() and phonePeak <= AbilitySfx.PHONE_VOICES, string.format("on a phone: at most %d ability sounds at once (peak %d)", AbilitySfx.PHONE_VOICES, phonePeak))
local phoneImpact = names(AbilitySfx.cue({ element = "earth", shape = "strike", kind = "strike", tier = 6 }, "impact"))
check(phoneImpact["ab.boom"] ~= nil, "on a phone an S-rank's bass drop has a mid boom with it (a phone speaker drops the sub)")
AbilitySfx.init({ phone = false })
settle()

-- ── 7. the mix ──
print("\n7. the mix")
local g0 = #played
AbilitySfx.play({ ability = fireball.id, element = "fire", tier = 1, slot = "Q", player = 101, at = at(0, 0), to = at(10, 0) })
runFor(1)
local inGroup, all = 0, 0
for i = g0 + 1, #played do
	all += 1
	if played[i].group == "BitLevelingWorld" then
		inGroup += 1
	end
end
check(all > 0 and inGroup == all, string.format("every ability sound plays in the world's SoundGroup (%d of %d)", inGroup, all))
local group = soundService:FindFirstChild("BitLevelingWorld")
if okS and Sfx.setVolume and group then
	pcall(Sfx.setVolume, 0)
	runFor(0.1)
	local quiet = group.Volume
	pcall(Sfx.setVolume, 1)
	runFor(0.1)
	-- (the world's own level is the owner's: WorldSfx.GAIN. The slider's top is a quarter over it)
	check(quiet < 0.01 and math.abs(group.Volume - WorldSfx.GAIN * 1.25) < 0.01, string.format("the Effects volume setting reaches it (group %.2f at 0, %.2f at 1)", quiet, group.Volume))
else
	check(group ~= nil, "the world's SoundGroup is there")
end
settle()
-- Reduced motion (UI/Motion) never mutes a sound
local okM, Motion = pcall(Loader.require, client.UI.Motion)
if okM and type(Motion) == "table" then
	Motion.level = "reduced"
end
local rm0 = #played
AbilitySfx.play({ ability = fireball.id, element = "fire", tier = 1, slot = "Q", player = 101, at = at(0, 0), to = at(10, 0) })
runFor(1)
check(#played > rm0, string.format("Reduced motion doesn't mute a move (%d sounds)", #played - rm0))
if okM and type(Motion) == "table" then
	Motion.level = "full"
end
settle()
-- the bass drop stays level
local bd = SOUNDS["ab.bassdrop"]
local loudest = 0
for _, ab in Abilities.list do
	for _, l in AbilitySfx.cue(ab, "impact") do
		if l[1] == "ab.bassdrop" then
			local v, _ = AbilitySfx.size(ab.tier, ab.slot)
			loudest = math.max(loudest, math.min(v * l[2], 0.9) * bd.vol * 1.08)
		end
	end
end
check(loudest > 0 and loudest <= 0.6, string.format("a bass drop's loudest is %.2f (Sound.Volume, before the group's compressor)", loudest))
local bassAsked = 0
AbilitySfx.onLayer = function(name)
	if name == "ab.bassdrop" then
		bassAsked += 1
	end
end
for k = 1, 5 do
	AbilitySfx.play({ ability = ult.id, element = ult.element, tier = 6, slot = "G", player = 100 + k, at = at(k * 3, 0), to = at(k * 3 + 6, 0) })
end
runFor(2)
check(bassAsked <= 2, string.format("five S-rank landings at once: %d bass drops (at most one a second)", bassAsked))
AbilitySfx.onLayer = nil
settle()
-- only the common sounds preload
local pre = {}
for name in WorldSfx.preloaded do
	if string.sub(name, 1, 3) == "ab." then
		table.insert(pre, name)
	end
end
table.sort(pre)
check(#pre == #AbilitySfx.PRELOAD and #pre <= 8, string.format("only the common ability sounds preload (%d of %d: %s)", #pre, abSounds, table.concat(pre, ", ")))
local preIds = 0
for _ in preloads do
	preIds += 1
end
check(preIds > 0, string.format("...loaded in the background (%d ids in all, the world's common ones too)", preIds))

print(string.format("\n%s (%d failure%s)", if failures == 0 then "ALL OK" else "FAILED", failures, if failures == 1 then "" else "s"))
if failures > 0 then
	process.exit(1)
end
