--[[
	THE WORLD BOSSES' OWN BODIES AND HOW THEY MOVE (Hunter/Colossi, client/ColossusAnim,
	server/HunterLive/WorldBoss):
		lune run tests/colossi_check
	  1. every world boss in WorldBoss.ROSTER has a body of its own, and every body is a boss's
	  2. each builds (Monsters.build(kind, id)): its form's joints, every joint named once, a
	     sensible number of parts, standing on the street, about as tall as it should be, marked
	     Colossus / ColossusForm / BossDetail, walking with its form's gait; built without the
	     id, the kind is the bestiary's as before
	  3. no two look alike: each has pieces of its own no other has
	  4. client/ColossusAnim moves every one through every state: standing (it breathes), walking
	     (its legs or coils move; the street thumps), each telegraphed move (a wind-up as long as
	     MoveLen, then the blow lands right on time, in a pose of its own), a roar, a new phase
	     (stagger and rear-up, the glow flares, its roar left to the HUD), rising, struck (a
	     growl, not every time), dying (it falls and fades) and sinking
	  5. its sounds: client/WorldSfx.boss events and moves it knows, in the boss's own voice
	     (WorldSfx.BOSS_OF has every one)
	  6. the wiring: the server sets what the client reads (Rising, MoveLen, Phase, Dying,
	     Sinking) and builds the body; MonsterAnim hands a colossus to ColossusAnim; the HUD's
	     phase sound speaks in its voice; far off it is left still
	Exit code 1 on any failure.
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local fs = require("@lune/fs")
local Loader = require("./loader")
local I = roblox.Instance
local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	-- (the shared clock the boss dance runs on)
	workspace = { GetServerTimeNow = function()
		return os.clock()
	end },
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	Random = { new = function()
		return { NextNumber = function(_, a, b)
			return ((a or 0) + (b or 1)) / 2
		end, NextInteger = function(_, a)
			return a
		end }
	end },
	warn = function() end,
	workspace = { GetServerTimeNow = function()
		return 100
	end },
	task = { spawn = function() end, delay = function() end, wait = function()
		return 0
	end },
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end, FindFirstChild = function()
				return nil
			end }
		elseif name == "RunService" then
			return { RenderStepped = { Connect = function() end }, Heartbeat = { Connect = function() end } }
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Monsters = Loader.require(shared.Hunter.Monsters)
local WorldBoss = Loader.require(server.HunterLive.WorldBoss)
local ColossusAnim = Loader.require(client.ColossusAnim)
local Colossi = Monsters.COLOSSI

local failures = 0
local function check(ok: any, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
	end
end

-- the sounds client/WorldSfx.boss knows (read from its source: it needs a SoundService to load)
local sfxSrc = fs.readFile("src/client/WorldSfx.luau")
local function listOf(name: string): { [string]: boolean }
	local out = {}
	local body = string.match(sfxSrc, "WorldSfx%." .. name .. " = (%b{})") or ""
	for w in string.gmatch(body, '"([%w_]+)"') do
		out[w] = true
	end
	return out
end
local EVENTS, MOVES = listOf("BOSS_EVENTS"), listOf("BOSS_MOVES")
local bossOf = string.match(sfxSrc, "WorldSfx%.BOSS_OF = (%b{})") or ""

-- how far a CFrame turns things (0 = not at all), and how far apart two are
local function turn(cf: any): number
	return (cf.LookVector - Vector3.new(0, 0, -1)).Magnitude + (cf.UpVector - Vector3.new(0, 1, 0)).Magnitude
end
local function apart(a: any, b: any): number
	return (a.LookVector - b.LookVector).Magnitude + (a.UpVector - b.UpVector).Magnitude
end
local function snapshot(r: any): { [string]: any }
	local out = {}
	for n, m in r.joints do
		out[n] = m.Transform
	end
	return out
end
-- (the most any one joint moved; a wyrm's or a serpent's bend is spread down its chain, so a
-- chain's whole bend counts as well: a third of the sum)
local function differ(a: any, b: any): (number, string)
	local best, at, sum = 0, "", 0
	for n, cf in a do
		local d = apart(cf, b[n] or CFrame.identity)
		sum += d
		if d > best then
			best, at = d, n
		end
	end
	if sum / 3 > best then
		return sum / 3, "the whole body"
	end
	return best, at
end

-- ── 1. every world boss has its own body ──
print("1. a body for every world boss")
local ids = {}
-- (the owner's Studio place added seven world bosses that wear their kind's own S-rank body from
-- the bestiary, scaled up: Vigil the Hollow King, Kiln the Furnace Train... They have no entry
-- in Colossi.BODY by design; each must still be an S-rank kind that builds.)
local bestiary = 0
for _, b in WorldBoss.ROSTER do
	if Colossi.BODY[b.id] ~= nil then
		check(true, string.format("%s (%s) has a body of its own", b.name, b.id))
	else
		bestiary += 1
		local def = Monsters.DEFS[b.kind]
		local ok, model, hum = pcall(Monsters.build, b.kind, b.id)
		check(def ~= nil and def.rank == 6 and ok and model ~= nil and model.PrimaryPart ~= nil and hum ~= nil and model:GetAttribute("Colossus") == nil, string.format("%s (%s) wears its kind's own S-rank body (%s)", b.name, b.id, tostring(b.kind)), if ok then nil else tostring(model))
		if ok and model then
			model:Destroy()
		end
	end
	ids[b.id] = b
end
check(bestiary <= 7, "only the owner's seven wear a bestiary body; every other world boss has one of its own", bestiary)
for id in Colossi.BODY do
	check(ids[id] ~= nil, string.format("the body %s is a world boss's", id))
end
for _, id in { "stormcrown", "winterjarl", "deepcoil", "oldmarrow" } do
	check(Colossi.BODY[id] ~= nil, "the newer world boss " .. id .. " has one too")
end

-- ── 2. each builds ──
print("2. each builds")
local built = {}
for _, b in WorldBoss.ROSTER do
	local B = Colossi.BODY[b.id]
	if B then
		local ok, model, hum = pcall(Monsters.build, b.kind, b.id)
		check(ok, b.id .. " builds" .. (if ok then "" else ": " .. tostring(model)))
		if ok then
			built[b.id] = model
			local s = model:GetAttribute("Size")
			local root = model.PrimaryPart
			check(root ~= nil and hum ~= nil, b.id .. ": a root and a Humanoid")
			check(model:GetAttribute("Colossus") == b.id and model:GetAttribute("ColossusForm") == B.form and model:GetAttribute("BossDetail") == true and model:GetAttribute("Kind") == b.kind, b.id .. ": marked Colossus, ColossusForm, BossDetail, and keeps its kind")
			check(model:GetAttribute("Gait") == Colossi.GAIT[B.form], string.format("%s: walks as a %s (%s)", b.id, B.form, tostring(model:GetAttribute("Gait"))))
			local names, dup, parts = {}, nil, 0
			local lo, hi = math.huge, -math.huge
			for _, d in model:GetDescendants() do
				if d:IsA("Motor6D") then
					if names[d.Name] then
						dup = d.Name
					end
					names[d.Name] = true
				elseif d:IsA("BasePart") and d.Transparency < 0.95 then
					parts += 1
					local h = d.Size / 2
					for _, sx in { -1, 1 } do
						for _, sy in { -1, 1 } do
							for _, sz in { -1, 1 } do
								local y = (d.CFrame * Vector3.new(h.X * sx, h.Y * sy, h.Z * sz)).Y
								lo, hi = math.min(lo, y), math.max(hi, y)
							end
						end
					end
				end
			end
			check(dup == nil, b.id .. ": every joint named once" .. (if dup then " (" .. dup .. " twice)" else ""))
			local missing = {}
			for _, j in Colossi.FORMS[B.form] do
				if not names[j .. "Joint"] then
					table.insert(missing, j)
				end
			end
			check(#missing == 0, string.format("%s: has the %s's joints%s", b.id, B.form, if #missing > 0 then " (missing " .. table.concat(missing, ", ") .. ")" else ""))
			-- (a body modelled for it is plain blocks here, few of them; its meshes come on each client)
			local least = if model:GetAttribute("MonsterDesign") then 14 else 40
			check(parts >= least and parts <= 160, string.format("%s: %d parts (%d to 160: rich, not laggy)", b.id, parts, least))
			check(math.abs(lo) < (if model:GetAttribute("MonsterDesign") then 0.12 * s else 0.05), string.format("%s: stands on the street (lowest point %.2f)", b.id, lo))
			local h = (hi - lo) / s
			check(h > B.h * 0.8 and h < B.h * 1.25, string.format("%s: %.1f tall in its units (about %.1f)", b.id, h, B.h))
			check(hum.HipHeight > 0, b.id .. ": its legs (or coils) carry it")
			local light = root:FindFirstChildOfClass("PointLight")
			check(light ~= nil, b.id .. ": glows")
		end
	end
end
local plain = Monsters.build("frost_giant")
-- (a kind with a model of its own is marked too: the old kit's pieces don't go on top of it)
check(plain:GetAttribute("Colossus") == nil and (plain:GetAttribute("BossDetail") == nil or plain:GetAttribute("MonsterDesign") ~= nil), "built without an id, a kind is the bestiary's as before")
local unknown = Monsters.build("frost_giant", "nobody")
check(unknown:GetAttribute("Colossus") == nil, "an id with no body builds the kind")

-- ── 3. no two alike ──
print("3. no two alike")
local pieceSets = {}
local designs = {}
for id, model in built do
	local set = {}
	local design = model:GetAttribute("MonsterDesign")
	if design then
		-- (modelled: tests/monster_models_check compares the outlines of them all)
		check(design == "wb_" .. id and not designs[design], string.format("%s has a model of its own (%s)", id, design))
		designs[design] = true
		continue
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			set[d.Name] = true
		end
	end
	pieceSets[id] = set
end
for id, set in pieceSets do
	local own = {}
	for n in set do
		local shared2 = false
		for other, set2 in pieceSets do
			if other ~= id and set2[n] then
				shared2 = true
				break
			end
		end
		if not shared2 then
			table.insert(own, n)
		end
	end
	table.sort(own)
	check(#own >= 2, string.format("%s has pieces no other has (%s)", id, table.concat(own, ", ", 1, math.min(5, #own))))
end

-- ── 4 and 5. every state, with its sounds ──
print("4. every state, and 5. its sounds")
local heard = {}
ColossusAnim.sfx = function(event, _at, opts)
	table.insert(heard, { event = event, voice = opts and opts.voice, move = opts and opts.move })
end
local function heardOf(event: string, from: number?): { any }
	local out = {}
	for i = (from or 1), #heard do
		if heard[i].event == event then
			table.insert(out, heard[i])
		end
	end
	return out
end
local LEG = { giant = "LegR", golem = "LegR", drake = "LegR1", wyvern = "LegR", wyrm = "Seg4", serpent = "Seg3" }
local TOP = { giant = "Hips", golem = "Hips", drake = "Body", wyvern = "Body", wyrm = "Seg1", serpent = "Seg1" }
local DT = 1 / 30
for _, b in WorldBoss.ROSTER do
	local B = Colossi.BODY[b.id]
	local model = built[b.id]
	if B and model then
		local okR, r = pcall(ColossusAnim.rig, model)
		check(okR and r ~= nil and r.form == B.form and r.id == b.id, b.id .. ": ColossusAnim rigs it")
		if okR and r then
			local t = 50
			local function run(seconds: number, each: ((number) -> ())?)
				local e = 0
				while e < seconds - 1e-6 do
					e += DT
					t += DT
					ColossusAnim.step(r, DT, t)
					if each then
						each(e)
					end
				end
			end
			local h0 = #heard
			model:SetAttribute("Phase", 1)
			run(1.5)
			local idle = snapshot(r)
			local moved = 0
			for _, cf in idle do
				if turn(cf) > 0.005 then
					moved += 1
				end
			end
			check(moved >= 3, string.format("%s: standing, it breathes and looks round (%d joints moving)", b.id, moved))
			check(#heard == h0, b.id .. ": standing, it makes no sound")
			-- walking
			r.forceSpeed = 9
			local lo, hi = math.huge, -math.huge
			local leg = r.joints[LEG[B.form]]
			run(3, function()
				local lv = leg.Transform.LookVector
				local a = math.atan2(lv.Y, -lv.Z) + math.atan2(leg.Transform.RightVector.Y, leg.Transform.RightVector.X)
				lo, hi = math.min(lo, a), math.max(hi, a)
			end)
			local steps = heardOf("step", h0 + 1)
			check(hi - lo > 0.12, string.format("%s: walking, its %s moves (%.2f)", b.id, LEG[B.form], hi - lo))
			check(#steps >= 1 and #steps <= 12, string.format("%s: the street thumps as it walks (%d steps in 3 s)", b.id, #steps))
			r.forceSpeed = 0
			run(2)
			local rest = snapshot(r)
			-- each move: its wind-up, then the blow on time
			for _, mv in { "stomp", "sweep", "quake", "rockfall", "shockwave", "cataclysm", "adds" } do
				local h1 = #heard
				local len = if mv == "rockfall" then 1.45 elseif mv == "adds" then 1 else (WorldBoss.MOVES[mv] and WorldBoss.MOVES[mv].after or 1.2) * 0.9
				model:SetAttribute("MoveLen", len)
				model:SetAttribute("Charging", mv)
				local strikeAt, windAt = nil, nil
				local nStrike = 0
				local windPose, hitPose = nil, nil
				run(len + 1.2, function(e)
					if not windPose and e >= len * 0.9 then
						windPose = snapshot(r)
					end
					if not hitPose and e >= len + 0.13 then
						hitPose = snapshot(r)
					end
					if not windAt and #heardOf("windup", h1 + 1) > 0 then
						windAt = e
					end
					local s = heardOf("strike", h1 + 1)
					if #s > nStrike then
						nStrike = #s
						strikeAt = strikeAt or e
					end
					if e >= len then
						model:SetAttribute("Charging", nil)
					end
				end)
				local w = heardOf("windup", h1 + 1)
				local want = (ColossusAnim.SOUND_MOVE[B.form] or {})[mv] or mv
				check(#w == 1 and w[1].move == want and MOVES[want], string.format("%s %s: one wind-up sound (%s)", b.id, mv, tostring(w[1] and w[1].move)))
				local dWind, jWind = differ(windPose or {}, rest)
				check(dWind > 0.45, string.format("%s %s: a wind-up you can read (%.2f at %s)", b.id, mv, dWind, jWind))
				if mv ~= "adds" then
					local took = (strikeAt or -99) - (windAt or 0)
					check(nStrike == 1 and math.abs(took - len) <= DT * 1.5, string.format("%s %s: the blow lands as the marks do (%.2f s after its wind-up began, %.2f s)", b.id, mv, took, len))
					local dHit = differ(hitPose or {}, windPose or {})
					check(dHit > 0.3, string.format("%s %s: then the blow itself (%.2f from the wind-up)", b.id, mv, dHit))
				else
					check(nStrike == 0, b.id .. " adds: (a call, not a blow: no strike sound)")
				end
				check(r.move == nil, b.id .. " " .. mv .. ": and it recovers")
				model:SetAttribute("MoveLen", nil)
			end
			-- a roar
			local h2 = #heard
			model:SetAttribute("Casting", "roar")
			local roarPose
			run(0.8, function(e)
				if not roarPose and e >= 0.6 then
					roarPose = snapshot(r)
				end
			end)
			model:SetAttribute("Casting", nil)
			run(1.2)
			check(#heardOf("roar", h2 + 1) == 1, b.id .. ": a roar, heard once")
			local dRoar, jRoar = differ(roarPose, rest)
			check(dRoar > 0.45, string.format("%s: a roar's pose (%.2f at %s)", b.id, dRoar, jRoar))
			-- a new phase
			local h3 = #heard
			local glow0 = r.light and r.light.Brightness or 0
			model:SetAttribute("Phase", 2)
			model:SetAttribute("Casting", "roar")
			local peak, phasePose, staggerPose = 0, nil, nil
			run(2.6, function(e)
				peak = math.max(peak, r.light and r.light.Brightness or 0)
				if not staggerPose and e >= 0.25 then
					staggerPose = snapshot(r)
				end
				if not phasePose and e >= 1.4 then
					phasePose = snapshot(r)
				end
			end)
			model:SetAttribute("Casting", nil)
			check(#heardOf("roar", h3 + 1) == 0, b.id .. ": a new phase's roar is left to the HUD's phase sound")
			check(differ(staggerPose, rest) > 0.2 and differ(phasePose, rest) > 0.5, string.format("%s: a new phase: it staggers (%.2f), then rears up (%.2f)", b.id, differ(staggerPose, rest), differ(phasePose, rest)))
			check(peak > glow0 * 2, string.format("%s: its glow flares (%.1f to %.1f)", b.id, glow0, peak))
			run(1)
			-- struck: a flinch and a growl, not every time
			local h4 = #heard
			local hum = r.hum
			hum.Health = hum.Health - 10
			run(0.2)
			hum.Health = hum.Health - 10
			run(0.5)
			check(#heardOf("hurt", h4 + 1) == 1, b.id .. ": struck twice: one growl")
			-- rising, sinking and dying (each on a fresh one)
			local function fresh(): any
				local m2 = Monsters.build(b.kind, b.id)
				local r2 = ColossusAnim.rig(m2)
				m2:SetAttribute("Phase", 1)
				return m2, r2
			end
			local m2, r2 = fresh()
			local h5 = #heard
			ColossusAnim.step(r2, DT, 10)
			local base = snapshot(r2)
			m2:SetAttribute("Rising", true)
			m2:SetAttribute("Casting", "roar")
			for k = 1, 30 do
				ColossusAnim.step(r2, DT, 10 + k * DT)
			end
			check(#heardOf("rise", h5 + 1) == 1 and #heardOf("roar", h5 + 1) == 0, b.id .. ": rising: the rise is heard once (its roar inside it)")
			check(differ(snapshot(r2), base) > 0.4, string.format("%s: rising, it claws its way up (%.2f)", b.id, differ(snapshot(r2), base)))
			local m3, r3 = fresh()
			local h6 = #heard
			ColossusAnim.step(r3, DT, 10)
			m3:SetAttribute("Dying", true)
			local fallen = 0
			for k = 1, math.ceil(ColossusAnim.DEATH / DT) + 2 do
				ColossusAnim.step(r3, DT, 10 + k * DT)
				fallen = math.max(fallen, turn(r3.joints[TOP[B.form]].Transform) + r3.joints[TOP[B.form]].Transform.Position.Magnitude / r3.U)
			end
			check(#heardOf("death", h6 + 1) == 1, b.id .. ": dying: its death is heard once")
			check(fallen > 0.6, string.format("%s: it falls (%.2f)", b.id, fallen))
			check(r3.fade == 1 and r3.dissolved == true, b.id .. ": and fades into ash before the server takes it away")
			local m4, r4 = fresh()
			local h7 = #heard
			ColossusAnim.step(r4, DT, 10)
			m4:SetAttribute("Sinking", true)
			for k = 1, 30 do
				ColossusAnim.step(r4, DT, 10 + k * DT)
			end
			check(#heardOf("sink", h7 + 1) == 1, b.id .. ": sinking: heard once")
		end
	end
end
local badEv, badVoice = {}, {}
for _, h in heard do
	if not EVENTS[h.event] then
		badEv[h.event] = true
	end
	if not Colossi.BODY[h.voice or ""] then
		badVoice[tostring(h.voice)] = true
	end
end
check(next(badEv) == nil, "every sound is a WorldSfx.boss event")
check(next(badVoice) == nil, "every sound is in the boss's own voice")
for id in Colossi.BODY do
	check(string.find(bossOf, id .. " = {", 1, true) ~= nil, "WorldSfx.BOSS_OF voices " .. id)
end

-- ── 6. the wiring ──
print("6. the wiring")
local wb = fs.readFile("src/server/HunterLive/WorldBoss.luau")
check(string.find(wb, "Monsters.build(pick.kind, if own then pick.id else nil)", 1, true) ~= nil, "the server builds a world boss in its own body")
for _, a in { "Rising", "MoveLen", "Phase", "Dying", "Sinking" } do
	check(string.find(wb, '"' .. a .. '"', 1, true) ~= nil, "the server sets " .. a)
end
local ma = fs.readFile("src/client/MonsterAnim.luau")
check(string.find(ma, 'GetAttribute("Colossus")', 1, true) ~= nil and string.find(ma, "CA.drive", 1, true) ~= nil, "client/MonsterAnim hands a colossus to ColossusAnim")
local hl = fs.readFile("src/client/HunterLive.luau")
check(string.find(hl, 'GetAttribute("Colossus") or', 1, true) ~= nil, "the HUD's phase sound speaks in the colossus's voice")
-- far off, it is left still; near, it moves
do
	local m5 = Monsters.build("frost_giant", "rimeheart")
	m5:SetAttribute("Phase", 1)
	ColossusAnim.drive(m5, DT, 1, Vector3.new(5000, 0, 0))
	local r5 = ColossusAnim.tracked[m5]
	local c0 = r5 and r5.cycle
	-- (its steps go with the ground it covers, so here it walks)
	local function walk()
		local root = r5.root
		root.CFrame = root.CFrame + Vector3.new(0.6, 0, 0)
	end
	for k = 2, 6 do
		walk()
		ColossusAnim.drive(m5, DT, k * DT, Vector3.new(5000, 0, 0))
	end
	check(r5 and r5.cycle == c0, "far off (5000 studs), it is left still")
	if r5 then
		r5.forceSpeed = 9 -- (walking: standing still, it only breathes)
	end
	for k = 7, 9 do
		walk()
		ColossusAnim.drive(m5, DT, k * DT, Vector3.new(0, 0, 60))
	end
	check(r5 and r5.cycle > c0, "near, it moves")
end

print(string.format("\n%d failure(s)", failures))
if failures > 0 then
	process.exit(1)
end
