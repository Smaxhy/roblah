--[[
	THE FIGHT CINEMA (client/UI/FightCine.luau), PLAYED ON THE REAL CLIENT IN THE HARNESS.
		lune run tests/fight_cine_check
	A C-rank Fighter's life (tools/ui/states up to hunter-hud), then every film:
	  1. a Gate boss's entrance (a boss that strides in, one that drops, one that rises), a card's
	     fight starting, won and lost, a boss brought down with a finishing blow, and a quick clear:
	     each plays to its end with no cue or frame failing, in 2.5 to 9 seconds
	  2. the cast is the real one: you, your party, the foe (the live city's monster, a boss in
	     its own look), in a Gate chamber of the boss's kind
	  3. no big bright Neon (thin trims and small lights only)
	  4. afterwards everything is as it was: the camera (type, view, lens), the light, the HUD,
	     nothing left in the Workspace or on the screen
	  5. SKIP ends a film at once; with cutscenes off nothing plays
	  6. BitLeveling's 3D fight stage (UI/Arena) is a Gate chamber, not a street set
]]

local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Enum = roblox.Enum
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"

local failures = 0
local function check(ok: any, msg: string)
	if not ok then
		failures += 1
		print("  FAIL  " .. msg)
	end
end
local notes = {}

local h = Rig.boot("pc", { pack = "BitLeveling" })
local function driver()
	for _, s in States.list do
		if States.forPack(s, "BitLeveling") then
			pcall(s.run, h)
			pcall(h.dismissDaily)
			h.wait(s.settle or 0.6)
			if s.after then
				pcall(s.after, h)
			end
		end
		if s.name == "hunter-hud" then
			break
		end
	end
	h.closeSheets()
	h.clearPending()
	local FightCine = h.ui("FightCine")
	local Arena = h.ui("Arena")
	local ws = h.dm:GetService("Workspace")
	local lighting = h.dm:GetService("Lighting")
	local layer = h.ctx.cinemaLayer
	-- the rig keeps the 3D stage flat for its pictures: the films get the default settings
	local function ctxWith(settings: any)
		local meta = setmetatable({ settings = settings }, { __index = h.state.meta or {} })
		local st = setmetatable({ meta = meta }, { __index = h.state })
		return setmetatable({ state = st }, { __index = h.ctx })
	end
	local ctx = ctxWith({})
	local party = {
		{ name = "Han Jae-won", class = "tanker", appearance = { person = { person = "cine:han", class = "tanker", rank = 4 }, age = 31, form = "human" } },
		{ name = "Seo Ye-rin", class = "healer", appearance = { person = { person = "cine:seo", class = "healer", rank = 3 }, age = 26, form = "human" } },
		{ name = "Bae Tae-oh", class = "mage", appearance = { person = { person = "cine:bae", class = "mage", rank = 3 }, age = 23, form = "human" } },
	}
	local function boss(id: string, name: string, enemyId: string)
		return { id = id, name = name, title = "Boss of a Gate", phases = 2, enemy = { id = enemyId, name = name, kind = "creature" } }
	end
	local foe = { id = "gate_c", name = "Orc Raider", kind = "creature" }
	local person = { id = "rogue_hunter", name = "Rogue Hunter", kind = "person" }

	-- (a day outside, so what a film changes can be told from what nobody had set)
	pcall(function()
		(lighting :: any).ClockTime = 14
		;(lighting :: any).Brightness = 2
		;(lighting :: any).ExposureCompensation = 0
	end)
	local function camState()
		local cam = ws.CurrentCamera
		return { type = cam.CameraType, cf = cam.CFrame, fov = cam.FieldOfView }
	end
	local function lightState()
		local out = {}
		for _, k in { "ClockTime", "Brightness", "Ambient", "ExposureCompensation" } do
			local ok, v = pcall(function() -- (offline, one nobody has set yet can't be read)
				return (lighting :: any)[k]
			end)
			table.insert(out, if ok then v else "unset")
		end
		return out
	end
	local function same(a: any, b: any): boolean
		for k, v in a do
			if typeof(v) == "CFrame" then
				if (v.Position - b[k].Position).Magnitude > 1e-3 then
					return false
				end
			elseif v ~= b[k] then
				return false
			end
		end
		return true
	end

	-- one film, watched to its end
	local function watch(label: string, kind: string, start: () -> any, opts: any?)
		opts = opts or {}
		local cam0, light0 = camState(), lightState()
		local errors0 = #h.errors
		local result = nil
		local finished = false
		h.vtask.spawn(function()
			result = start()
			finished = true
		end)
		local seen = { cast = 0, monsters = 0, room = false, bigNeon = {}, skipButton = false }
		local t0 = h.now()
		while not finished and h.now() - t0 < 30 do
			h.wait(0.25)
			local f = FightCine.current
			if f and f.kind == kind and f.folder then
				local cast, monsters = 0, 0
				for _, m in f.folder:GetChildren() do
					if m:IsA("Model") and string.sub(m.Name, 1, 5) == "Cine_" then
						cast += 1
						if m:FindFirstChildOfClass("Humanoid") or m.PrimaryPart then
							monsters += if m.Name == "Cine_foe" then 1 else 0
						end
					elseif m.Name == "GateRoom" then
						seen.room = true
					end
				end
				seen.cast = math.max(seen.cast, cast)
				seen.monsters = math.max(seen.monsters, monsters)
				for _, p in f.folder:GetDescendants() do
					if p:IsA("BasePart") and p.Material == Enum.Material.Neon and p.Transparency < 0.5 then
						local s = { p.Size.X, p.Size.Y, p.Size.Z }
						table.sort(s)
						-- (a Gate's dark water is Neon so no lamp lies across it: it gives no light)
						if s[2] > 6 and math.max(p.Color.R, p.Color.G, p.Color.B) > 0.4 then
							seen.bigNeon[p.Name] = true
						end
					end
				end
				seen.skipButton = seen.skipButton or (layer:FindFirstChild("CineSkip", true) ~= nil)
				if opts.skipAt and f.t >= opts.skipAt and not seen.pressed then
					seen.pressed = true
					seen.pressedAt = h.now()
					check(h.press("CineSkip"), label .. ": no SKIP button to press")
				end
			end
		end
		check(finished, label .. ": never finished")
		local last = FightCine.last or {}
		check(result == true, label .. ": didn't play (" .. tostring(result) .. ")")
		if opts.skipAt then
			check(last.skipped == true, label .. ": SKIP didn't end it")
			check(seen.pressedAt and h.now() - seen.pressedAt < 0.6, label .. ": SKIP took too long")
		else
			check((last.t or 0) >= 2.5 and (last.t or 0) <= 9, string.format("%s: should take 2.5 to 9 s (took %.1f)", label, last.t or 0))
		end
		check((last.errors or 0) == 0, label .. ": " .. tostring(last.errors) .. " frames or cues failed")
		local warned = {}
		for i = errors0 + 1, #h.errors do
			local e = h.errors[i]
			if string.find(e, "cutscene", 1, true) or string.find(e, "FightCine", 1, true) or string.find(e, "World3D", 1, true) then
				table.insert(warned, string.sub(e, 1, 300))
			end
		end
		check(#warned == 0, label .. ": " .. table.concat(warned, " | "))
		check(seen.room, label .. ": no Gate chamber")
		check(seen.skipButton, label .. ": no SKIP button")
		if opts.cast then
			check(seen.cast >= opts.cast, string.format("%s: %d on the stage, wanted %d (you, the party, the foe)", label, seen.cast, opts.cast))
		end
		if opts.monster then
			check(seen.monsters >= 1, label .. ": the foe isn't a monster")
		end
		local big = {}
		for n in seen.bigNeon do
			table.insert(big, n)
		end
		check(#big == 0, label .. ": big bright Neon: " .. table.concat(big, ", "))
		-- everything back as it was
		h.wait(0.2)
		check(ws:FindFirstChild("LifeSimWorld3D") == nil, label .. ": left its stage in the Workspace")
		check(layer:FindFirstChild("FightCine") == nil, label .. ": left its screen up")
		check(FightCine.current == nil, label .. ": still says it's playing")
		check(same(cam0, camState()), label .. ": the camera wasn't put back")
		check(same(light0, lightState()), label .. ": the light wasn't put back")
		table.insert(notes, string.format("%s %.1f s%s, %d on stage", label, last.t or 0, if last.skipped then " (skipped)" else "", seen.cast))
	end

	watch("boss strides in", "bossIntro", function()
		return FightCine.bossIntro(ctx, layer, boss("orc_warlord", "Orc Warlord", "gate_c"), { fighters = party })
	end, { cast = 5, monster = true })
	watch("boss drops in", "bossIntro", function()
		return FightCine.bossIntro(ctx, layer, boss("brood_mother", "Brood Mother", "gate_d"), { fighters = party })
	end, { cast = 5, monster = true })
	watch("boss rises", "bossIntro", function()
		return FightCine.bossIntro(ctx, layer, boss("naga_matriarch", "Naga Matriarch", "gate_c"), {})
	end, { cast = 2, monster = true })
	watch("a fight starts", "clash", function()
		return FightCine.clash(ctx, layer, { enemy = foe, fight = true }, { full = true })
	end, { cast = 2, monster = true })
	watch("against a person", "clash", function()
		return FightCine.clash(ctx, layer, { enemy = person, fight = true }, { full = true })
	end, { cast = 2 })
	watch("a fight won", "win", function()
		return FightCine.outcome(ctx, layer, { enemy = foe, fight = true, won = true })
	end, { cast = 2, monster = true })
	watch("a fight lost", "loss", function()
		return FightCine.outcome(ctx, layer, { enemy = foe, fight = true, won = false })
	end, { cast = 2, monster = true })
	watch("finishing blow", "finisher", function()
		return FightCine.finisher(ctx, layer, { boss = boss("orc_warlord", "Orc Warlord", "gate_c"), fighters = party, grade = "PERFECT FINISH!" })
	end, { cast = 5, monster = true })
	watch("quick clear", "clear", function()
		return FightCine.finisher(ctx, layer, { boss = boss("frost_bear", "Frost Bear", "gate_b"), fighters = party, quick = true })
	end, { cast = 5, monster = true })
	watch("skipped", "bossIntro", function()
		return FightCine.bossIntro(ctx, layer, boss("orc_warlord", "Orc Warlord", "gate_c"), { fighters = party })
	end, { skipAt = 1.0 })

	-- cutscenes off: nothing plays, nothing is built
	local offCtx = ctxWith({ cutscenes = "off" })
	local played = FightCine.bossIntro(offCtx, layer, boss("orc_warlord", "Orc Warlord", "gate_c"), {})
	check(played == false, "with cutscenes off a film still played")
	check(ws:FindFirstChild("LifeSimWorld3D") == nil, "with cutscenes off a stage was built")
	local flatCtx = ctxWith({ vfx = "flat" })
	check(FightCine.enabled(flatCtx) == false, "with 3D effects off a film would still play")

	-- the 3D fight stage is a Gate chamber in BitLeveling
	local set = Arena.setFor("orc_warlord", { id = "gate_c", kind = "creature" })
	check(type(set) == "string" and string.sub(set, 1, 5) == "gate:", "the fight stage isn't a Gate chamber: " .. tostring(set))
	local okA, arena = pcall(Arena.open, ctx, layer, { set = set, left = {}, right = {} })
	check(okA and arena ~= nil, "the Gate chamber stage didn't open: " .. tostring(arena))
	if okA and arena then
		local room = arena.world and arena.world:FindFirstChild("GateRoom")
		check(room ~= nil, "the fight stage has no Gate chamber in it")
		pcall(arena.close, arena)
	end
	h.wait(0.2)
	check(ws:FindFirstChild("LifeSimWorld3D") == nil, "the Gate chamber stage was left in the Workspace")

	-- every place a Gate can be has a look
	local okB, B = pcall(function()
		return h.require(h.sharedRoot.Games.BitLeveling.BossScenes)
	end)
	if okB and B then
		local missing = {}
		for id in B.themes do
			if not FightCine.LOOK_OF[id] then
				table.insert(missing, id)
			end
		end
		table.sort(missing)
		check(#missing == 0, "Gate places with no chamber look: " .. table.concat(missing, ", "))
	end
end
Rig.run(h, function()
	local ok, err = pcall(driver)
	if not ok then
		check(false, "the check stopped: " .. tostring(err))
	end
end, function() end, 3600)

for _, n in notes do
	print("  ok    " .. n)
end
print(string.format("fight cinema: %d failure(s)", failures))
if failures > 0 then
	process.exit(1)
end
