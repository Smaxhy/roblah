--[[
	HOW A BOSS COMES IN (client/BossStagings on client/BossSet, played by client/Cinematics; which boss
	comes in which way and how long the fight waits: shared BossEntrances).
		lune run tests/boss_scenes_check [quick] [staging...] [phase] [last] [numbers]
		lune run tests/boss_scenes_check motion [1/4] [boss...]   HOW EVERY BOSS MOVES in its own way in, each of its
		                                                      changes and its fall: caught walking, winding up and
		                                                      in the middle of a marked blow as each begins, no joint
		                                                      jumps, none stands frozen, nothing it is given to do
		                                                      misses its body, and it is back in its own pose at the end
		lune run tests/boss_scenes_check plain [low] [1/3]    no scene shows a plain block, ball or board, and each
		                                                      shows something (tests/block_census.luau): the ways in,
		                                                      the changes, the last blows
	The rules the owner asked for, one test each, for every staging on a real boss's body:
	  1. it runs its own seconds (4 to 7), inside the time the server holds the fight, and its name is up
	  2. THE CAMERA IS NEVER STUCK: at its end it is yours, and the last frame of the scene is where
	     your own camera is (no cut); skipped at any moment it is yours at once
	  3. YOU ARE NEVER MOVED OR HIT: your body doesn't move by a hair while one runs, and a scene ends the
	     moment something hurts you
	  4. NOTHING OVER A MENU: with one open, only its name comes and the camera stays
	  5. ONE AT A TIME: a second one doesn't start over the first
	  6. IT ENDS CLEAN when you fall, when you leave, when the boss is gone: its joints, its colours, the
	     room's lights and everything built for it are as they were
	  7. LOW gets a lighter one
	  8. met before: a second and a half, and you keep the camera
	  9. every boss there is has a way in; twelve or more are used; an S-rank's, a trial's own
	 10. a party's skip is a vote, and the server's word ends it
	 11. a boss whose shape comes while its scene runs is gone, or stone, as the rest of it is
	 12. the last blow's camera is never inside a boss, however wide, whatever stands beside it
]]
local process = require("@lune/process")
local Stage = require("./stage_env")
local roblox = Stage.roblox
local V, CF = roblox.Vector3.new, roblox.CFrame
local only = {}
-- (quick: each one once from end to end; the skips and the falls only for the ones named)
-- (light: only how much lighter each is on Low)
local quick, light = false, false
local plain, motion, part, of = false, false, 1, 1
for _, a in process.args do
	if a == "quick" then
		quick = true
	elseif a == "light" then
		light = true
	elseif a == "plain" then
		plain = true
	elseif a == "motion" then
		motion = true
	elseif string.match(a, "^%d+/%d+$") then
		local x, y = string.match(a, "^(%d+)/(%d+)$")
		part, of = tonumber(x) :: number, tonumber(y) :: number
	else
		only[a] = true
	end
end
local failures = 0
local function check(ok, msg, more)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and more ~= nil then "  (" .. tostring(more) .. ")" else ""))
	if not ok then
		failures += 1
	end
	return ok
end
local env = Stage.new({ device = "laptop" })
-- (plain: who made each part, for the census)
local hook: any = { workspace = env.workspace, skip = { BossSet = true }, lines = true }
if plain then
	local I = roblox.Instance
	require("./loader").globals.Instance = setmetatable({ new = function(cls, parent)
		local p = if parent then I.new(cls, parent) else I.new(cls)
		if hook.onSet then
			hook.onSet(p, "new")
		end
		return p
	end }, { __index = I })
end
env.load("UI", "Theme").apply({ style = "hunter" })
pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function()
	return env.now
end)
local Loader = require("./loader")
local Scenes = Loader.require(env.shared.Games.BitLeveling.BossScenes)
local Ent = Loader.require(env.shared.Games.BitLeveling.BossEntrances)
local Actors = env.load("Actors")
local Cine = env.load("Cinematics")
local Ways = env.load("BossStagings")
local Dance = env.load("BossDance")
local cam = env.camera
local player = env.services.Players.LocalPlayer
env.services.Players.GetPlayers = function()
	return { player }
end
local Enum = roblox.Enum

-- a room: a floor, a ceiling, four walls, eight lamps
local place = roblox.Instance.new("Folder")
place.Name = "Gate"
place.Parent = env.workspace
local SIZE, TALL = 150, 70
-- (a room with two levels: from this z on the floor is HIGH up, and you stand on it)
local terrace, HIGH = nil, 6
local pillars: { { number } } = {}
local lamps = {}
for i = 1, 8 do
	local a = i / 8 * math.pi * 2
	local p = roblox.Instance.new("Part")
	p.Anchored, p.Size, p.CFrame, p.Transparency = true, V(1, 1, 1), CF.new(math.cos(a) * 60, 10, math.sin(a) * 60), 1
	local l = roblox.Instance.new("PointLight")
	l.Brightness, l.Range = 1.7, 30
	l.Parent = p
	p.Parent = place
	table.insert(lamps, l)
end
local function cast(from, dir)
	local best = nil
	local function plane(n, d)
		local down = dir:Dot(n)
		if math.abs(down) > 1e-6 then
			local k = (d - from:Dot(n)) / down
			if k > 0 and k <= 1 and (not best or k < best) then
				best = k
			end
		end
	end
	plane(V(0, 1, 0), 0)
	if terrace then
		local function face(n, d, fits)
			local down = dir:Dot(n)
			if math.abs(down) > 1e-6 then
				local k = (d - from:Dot(n)) / down
				if k > 0 and k <= 1 and fits(from + dir * k) and (not best or k < best) then
					best = k
				end
			end
		end
		face(V(0, 1, 0), HIGH, function(p)
			return p.Z >= terrace
		end)
		face(V(0, 0, 1), terrace, function(p)
			return p.Y <= HIGH
		end)
	end
	-- (pillars: { x, z, half as wide })
	for _, c in pillars do
		local lo, hi = 0, 1
		for _, ax in { { from.X - c[1], dir.X }, { from.Z - c[2], dir.Z } } do
			local o, w = ax[1], ax[2]
			if math.abs(w) < 1e-6 then
				hi = if math.abs(o) > c[3] then -1 else hi
			else
				local k1, k2 = (-c[3] - o) / w, (c[3] - o) / w
				lo, hi = math.max(lo, math.min(k1, k2)), math.min(hi, math.max(k1, k2))
			end
		end
		if hi >= lo and lo > 0 and (not best or lo < best) then
			best = lo
		end
	end
	plane(V(0, 1, 0), TALL)
	for _, s in { -1, 1 } do
		plane(V(1, 0, 0), s * SIZE / 2)
		plane(V(0, 0, 1), s * SIZE / 2)
	end
	return best and best * dir.Magnitude or nil
end
local whereNow = "dungeon"
local hidden, controls, busyMenu, walking, votes = false, true, false, true, {}
Cine.configure({
	root = env.workspace, cast = cast,
	clock = function()
		return env.now
	end,
	walking = function()
		return walking
	end,
	where = function()
		return whereNow
	end,
	settings = function()
		return { cutscenes = "full" }
	end,
	hud = function()
		hidden = true
		return function()
			hidden = false
		end
	end,
	controls = function(on)
		controls = on
	end,
	menu = function()
		return busyMenu
	end,
	vote = function(e)
		table.insert(votes, e)
	end,
})
local me, hum, boss, scene, id
local function clear()
	Cine.abort()
	Cine.forget()
	for _, a in { me, boss } do
		if a then
			pcall(function()
				a.model:Destroy()
			end)
		end
	end
	me, boss = nil, nil
end
local n = 0
local force = nil
-- (the one that got away: client/GotAwayScenes' films, on their own monster, as big as it is at that meeting)
local Away = Loader.require(env.shared.Games.BitLeveling.GotAwayWho)
local AWAY = { ga_e = 1, ga_watch = 2, ga_take = 1, ga_d = 2, ga_ahead = 3, ga_c = 3, ga_b = 4, ga_end = 4 }
local function setUp(bossId)
	clear()
	id, scene = bossId, Scenes.bosses[bossId]
	local step = force and AWAY[force]
	if step then
		local m = Away.byKind[bossId]
		scene = { kind = bossId, scale = m.size[step], tall = 14, hover = 0, theme = "cavern", rank = step }
	end
	boss = Actors.monster(env.workspace, scene.kind)
	boss.model:ScaleTo(scene.scale)
	boss.rise *= scene.scale
	boss.lift = scene.hover
	boss:place(CF.new(0, 0, -20) * CF.Angles(0, math.pi, 0))
	boss.model:SetAttribute("Boss", true)
	me = Actors.person(env.workspace, { name = "Tester", preset = "commander", rank = 4 })
	local mine = -20 + 16 + scene.tall * 1.1
	if terrace then
		terrace = mine - 5
	end
	me:place(CF.new(0, if terrace then HIGH else 0, mine))
	env.settle({ boss, me })
	hum = me.model:FindFirstChildOfClass("Humanoid")
	if not hum then
		hum = roblox.Instance.new("Humanoid")
		hum.Parent = me.model
	end
	hum.MaxHealth, hum.Health = 100, 100
	player.Character = me.model
	cam.CameraType = Enum.CameraType.Custom
	cam.FieldOfView = 70
	local at = me.root.CFrame.Position
	cam.CFrame = Cine.aim(at + V(0, 5.3, 12), at + V(0, 1.5, 0))
	hidden, controls, busyMenu, walking = false, true, false, true
	table.clear(votes)
end
local function data(over)
	n += 1
	local way = force or Ent.pick(id, scene.kind, scene.theme)
	local d = { kind = "bossIntro", boss = id, theme = scene.theme, staging = way, seen = false, at = boss.root.CFrame.Position, body = boss.model, title = "Boss " .. id, sub = "of the test", rank = scene.rank, monster = scene.kind, hold = Ent.seconds(way, false, false), encounter = "e" .. n, party = 1 }
	if AWAY[way] then
		local m = Away.byKind[id]
		d.ga, d.title, d.sub, d.scale, d.score = m.id, m.name, m.title, scene.scale, nil
		if way == "ga_take" then
			d.hold, d.took, d.plain = 6.2, true, true
		elseif way == "ga_end" then
			d.hold, d.fin, d.plain = 4.8, "freed", true
		end
	end
	for k, v in over or {} do
		d[k] = v
	end
	return d
end
local function look()
	local c = {}
	for _, p in boss.model:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "PhaseMark" then
			local ok, m = pcall(function()
				return p.LocalTransparencyModifier
			end)
			table.insert(c, { p.Color, p.Material, p.Transparency, if ok then m or 0 else 0, p.Name })
		end
	end
	return c
end
local function same(a, b)
	for p, x in a do
		local y = b[p]
		if not y or x[1] ~= y[1] or x[2] ~= y[2] or x[3] ~= y[3] or math.abs((x[4] or 0) - (y[4] or 0)) > 1e-4 then
			return false, x[5]
		end
	end
	return true
end
local function lit()
	for _, l in lamps do
		if math.abs(l.Brightness - 1.7) > 1e-4 then
			return false
		end
	end
	return true
end
local function left()
	local k = 0
	for _, f in env.workspace:GetChildren() do
		if string.sub(f.Name, 1, 10) == "Cinematic_" then
			k += 1
		end
	end
	return k
end
local function step(dt)
	env.step(dt)
	if boss and boss.alive ~= false and boss.model.Parent then
		boss:step(dt)
	end
	Cine.watchdog(dt)
end
local function whole(was)
	local bad = {}
	if cam.CameraType ~= Enum.CameraType.Custom then
		table.insert(bad, "camera " .. tostring(cam.CameraType))
	end
	if hidden then
		table.insert(bad, "HUD")
	end
	if not controls then
		table.insert(bad, "controls")
	end
	if Cine.active() then
		table.insert(bad, "still playing")
	end
	if not lit() then
		table.insert(bad, "the room's lights")
	end
	if boss and boss.model.Parent then
		if Dance.staged(boss.model) then
			table.insert(bad, "its joints are still held")
		end
		local ok, which = same(was, look())
		if not ok then
			table.insert(bad, "its look: " .. tostring(which))
		end
	end
	return #bad == 0, table.concat(bad, ", ")
end

-- a boss for each way in: one of its own if it has one
local ways, bossOf = {}, {}
for name in Ways do
	table.insert(ways, name)
end
table.sort(ways)
do
	local ids = {}
	for bossId in Scenes.bosses do
		table.insert(ids, bossId)
	end
	table.sort(ids)
	for _, bossId in ids do
		local s = Scenes.bosses[bossId]
		local w = Ent.pick(bossId, s.kind, s.theme)
		bossOf[w] = bossOf[w] or bossId
	end
end

-- NOTHING IN ONE IS A PLAIN BLOCK
if plain then
	local bodies = setmetatable({}, { __mode = "k" })
	local census = require("./block_census")(hook, function(d)
		-- (a crowd of monsters: bodies)
		if string.find(d:GetAttribute("MadeBy") or "", "Monster", 1, true) then
			return true
		end
		local p = d
		while p and p ~= env.workspace do
			if p == place or p == (boss and boss.model) or p == (me and me.model) or p.Name == "Double" or p.Name == "Statue" or (p.ClassName == "Model" and p:FindFirstChildOfClass("Humanoid")) then
				return true
			end
			p = p.Parent
		end
		return false
	end)
	if only.low then
		env.load("CombatFx").QUALITY = 0
		pcall(function()
			env.load("SkillFx").QUALITY = 0
		end)
		player:SetAttribute("Graphics", "Low")
	end
	local list = {}
	for _, w in ways do
		table.insert(list, { "in " .. w, bossOf[w] or "orc_warlord", { staging = w } })
	end
	for w in env.load("BossPhases").ways do
		table.insert(list, { "change " .. w, "orc_warlord", { kind = "bossPhase", way = w, phase = 2, of = 3, hold = Ent.PHASE, line = "It changes." } })
	end
	do
		local Last, Sub = env.load("LastBlow"), env.hunter("Subclasses")
		local falls = {}
		for f in Last.FALLS do
			table.insert(falls, f)
		end
		table.sort(falls)
		local by = {}
		for bossId, s in Scenes.bosses do
			local f = Last.fallOf(s.kind)
			by[f] = if by[f] and by[f] < bossId then by[f] else bossId
		end
		local who = {}
		for _, cls in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
			table.insert(who, { cls })
		end
		for _, s in Sub.list do
			table.insert(who, { s.class, s.id, s.monarch.id })
		end
		for i, q in who do
			local f = falls[(i - 1) % #falls + 1]
			table.insert(list, { "last " .. (q[3] or q[1]) .. "/" .. f, by[f] or "hollow_king", { kind = "lastBlow", killer = player.UserId, who = "Tester", hold = Ent.FALL }, q })
		end
	end
	table.sort(list, function(a, b)
		return a[1] < b[1]
	end)
	local ran = 0
	for i, q in list do
		if (i - 1) % of + 1 ~= part then
			continue
		end
		setUp(q[2])
		if q[4] then
			me.model:SetAttribute("Class", q[4][1])
			me.model:SetAttribute("Subclass", q[4][2])
			me.model:SetAttribute("CrownPath", q[4][2])
			boss.model:SetAttribute("FilmedEnd", true)
		end
		if not check(Cine.play(data(q[3])), q[1] .. ": it plays") then
			continue
		end
		ran += 1
		local t = 0
		while Cine.showing() and t < 9 do
			step(1 / 15)
			t += 1 / 15
			census.look(q[1], 1 / 15)
		end
		for _ = 1, 30 do
			step(1 / 15)
			census.look(q[1], 1 / 15)
		end
		if not census.seen[q[1]] then
			check(false, q[1] .. " shows nothing of its own")
		end
	end
	local rows = census.rows()
	for _, r in rows do
		check(false, string.format("%-7s %-16s %s %s %s x%d, %.1f s   %s   [%s]", r.kind, r.name, r.size, r.material, r.color, r.n, r.seconds, r.who, table.concat(r.at, ", ")))
	end
	print(string.format("%d scenes looked at, %d kinds of plain block", ran, #rows))
	process.exit(if failures > 0 then 1 else 0)
end

-- HOW EVERY BOSS MOVES in its scenes (the owner: "boss cutscene also bugs sometimes animation wise")
if motion then
	local MA = env.load("MonsterAnim")
	local Last = env.load("LastBlow")
	local BODY = { "^Body", "^Torso", "^Abdomen", "^Neck", "^Head", "^Jaw", "^Arm", "^Fore", "^Leg", "^Shin", "^Wing", "^Tail" }
	-- what is meant, scene by scene: one that is stone, ash or wood for a while and stands like it (or dies on its
	-- feet); one that changes place where you can't see it (the light is out, the snow is thick or the shot cuts); and
	-- one that comes down from high up
	local MADE_STILL = { statue = true, count = true, ember = true, root = true, stand = true, runes = true }
	local UNSEEN: { [string]: { number } } = { bow = { 2.51 }, snowdrift = { 1.73, 2.73 } }
	local FALLS = { ceiling = true, plumb = true }
	local thrown: any = nil
	local was0 = MA.animate
	local function angle(a, b)
		local _, x = (a:Inverse() * b):ToAxisAngle()
		x = math.deg(math.abs(x)) % 360
		return math.min(x, 360 - x)
	end
	local function film(bossId, name, over, fallen)
		force = nil
		setUp(bossId)
		if not boss.rig then
			check(false, bossId .. ": no body to move")
			return
		end
		if fallen then
			boss.model:SetAttribute("FilmedEnd", true)
		end
		thrown = nil
		boss.MA = { animate = function(...)
			local ok, why = pcall(was0, ...)
			if not ok then
				thrown = why
			end
		end }
		local rig = boss.rig
		local own = {}
		for n, j in rig.joints do
			for _, w in BODY do
				if string.find(n, w) then
					own[n] = j
				end
			end
		end
		local DT = 1 / 60
		-- it is in the middle of something: walking at you, its arm drawn back, a marked blow on its way
		local at = boss.ground
		for i = 1, 40 do
			boss:place(at * CF.new(0, 0, -i * 0.2))
			if i == 22 then
				boss.model:SetAttribute("BlowTime", 0.45)
				boss.model:SetAttribute("Charging", "blow")
				boss.model:SetAttribute("BossMotion", "talons")
				boss.model:SetAttribute("BossWind", 1)
				boss.model:SetAttribute("BossImpact", env.now + 0.7)
			end
			step(DT)
		end
		local d = data(over)
		if not (Cine.play(d) and Cine.current() and not Cine.current().screenOnly) then
			check(false, name .. " (" .. bossId .. "): it doesn't play", env.warnings[#env.warnings])
			return
		end
		local last, t, bad, shut, longest, frozenAt = {}, 0, {}, 0, 0, 0
		for n, j in own do
			last[n] = j.Transform
		end
		local body0, ends, asked, met = nil, nil, {}, 0
		local snap, snapAt, snapWho = 0, 0, ""
		local skin = {}
		for _, q in boss.model:GetDescendants() do
			if q:IsA("BasePart") and q.Transparency < 0.95 then
				table.insert(skin, q)
			end
		end
		local under, underWho = 0, ""
		local hop, hopAt = 0, 0
		local which = string.match(name, ", ([%w_]+)$") or ""
		local function dark(now: number): boolean
			for _, at2 in UNSEEN[which] or {} do
				if math.abs(now - at2) < 0.04 then
					return true
				end
			end
			return false
		end
		local function look1()
			local joints, body = Dance.staged(boss.model)
			local seen = false
			for _, q in skin do
				local ok, v = pcall(function()
					return q.LocalTransparencyModifier
				end)
				if q.Transparency < 0.95 and (not ok or (v or 0) < 0.9) then
					seen = true
					break
				end
			end
			local most = 0
			for n, j in own do
				local k = angle(last[n], j.Transform)
				last[n] = j.Transform
				most = math.max(most, k)
				if process.env.TRACE and k > 50 then
					print(string.format("          %.3f %s %.0f deg; still %.2f casting %s joint %s leaving %s", t, n, k, (Dance.staged(boss.model) and select(3, Dance.staged(boss.model)) or -1), tostring(boss.model:GetAttribute("Casting")), tostring(joints and joints[n] ~= nil), tostring(Dance.leaving(boss.model))))
				end
				if seen and k > snap and t > 0.03 and not dark(t) then -- (its first frame is a cut)
					snap, snapAt, snapWho = k, t, n
				end
			end
			if body and body0 and seen then
				local far = (body.Position - body0.Position).Magnitude / scene.tall
				if far > hop and not dark(t) then
					hop, hopAt = far, t
				end
			end
			body0 = body or CF.new()
			if seen and most < 0.02 and not (body and body.Position.Y < -scene.tall * 0.9) then -- (not one still under the floor)
				shut += DT
				if shut > longest then
					longest, frozenAt = shut, t
				end
			else
				shut = 0
			end
			for n, cf in joints or {} do
				if angle(CF.new(), cf) > 4 then
					asked[n] = true
				end
			end
			-- (what it was doing as the scene began goes on under it: its arms are the scene's and the blow's at once)
			if joints and t > 0.45 and t < 1.6 and not (boss.model:GetAttribute("Casting") == "roar") then
				for n, j in own do
					local k = angle(joints[n] or CF.new(), j.Transform)
					if k > under then
						under, underWho = k, n
					end
				end
			end
			return joints, body
		end
		while Cine.showing() and t < 9 do
			step(DT)
			t += DT
			local j, b = look1()
			if Cine.showing() and not Dance.leaving(boss.model) then
				ends = { j, b }
			end
		end
		for _ = 1, 30 do
			step(DT)
			t += DT
			if not fallen then
				look1()
			end
		end
		local said, hit = 0, 0
		for n in asked do
			said += 1
			if rig.joints[n] then
				hit += 1
			end
		end
		if thrown then
			table.insert(bad, "its body stopped: " .. tostring(thrown))
		end
		if snap > 62 then
			table.insert(bad, string.format("%s jumps %.0f degrees at %.2f s", snapWho, snap, snapAt))
		end
		if hop > (if FALLS[which] then 0.45 else 0.3) then
			table.insert(bad, string.format("it is somewhere else at %.2f s (%.2f of its height)", hopAt, hop))
		end
		if longest > 0.6 and not MADE_STILL[which] then
			table.insert(bad, string.format("it stands frozen for %.1f s, to %.2f s", longest, frozenAt))
		end
		if said > 0 and hit == 0 then
			table.insert(bad, "nothing of its body answers")
		end
		if ends and not fallen then
			for n, cf in ends[1] or {} do
				if angle(CF.new(), cf) > 12 and rig.joints[n] then
					table.insert(bad, string.format("%s still %.0f degrees off as it ends", n, angle(CF.new(), cf)))
					break
				end
			end
			if ends[2] and (ends[2].Position.Magnitude > scene.tall * 0.05 or angle(CF.new(), ends[2]) > 5) then
				table.insert(bad, "it isn't back where it stands as it ends")
			end
		end
		if process.env.NUMBERS then
			print(string.format("        fastest %s %.0f at %.2f, hop %.2f, still %.1f, under %s %.0f, %d of %d joints", snapWho, snap, snapAt, hop, longest, underWho, under, hit, said))
		end
		check(#bad == 0, string.format("%s (%s)", name, bossId), table.concat(bad, "; "))
	end
	local ids = {}
	for bossId in Scenes.bosses do
		table.insert(ids, bossId)
	end
	table.sort(ids)
	local named = {}
	for a in only do
		if Scenes.bosses[a] then
			named[a] = true
		end
	end
	local ran = 0
	if process.env.JOINTS then
		local by = {}
		for _, bossId in ids do
			setUp(bossId)
			local l = {}
			for n in boss.rig and boss.rig.joints or {} do
				if not string.find(n, "^Look") and not string.find(n, "^Spin") and not string.find(n, "^Tail") and not string.find(n, "^Whirl") and not string.find(n, "^Sway") and not string.find(n, "^Hair") then
					table.insert(l, n)
				end
			end
			table.sort(l)
			local k = boss.rig and boss.rig.gait .. ": " .. table.concat(l, " ") or "none"
			by[k] = (by[k] or "") .. " " .. bossId
		end
		for k, v in by do
			print("J " .. k .. "  =" .. v)
		end
		process.exit(0)
	end
	for i, bossId in ids do
		if (next(named) and not named[bossId]) or i % of ~= part - 1 then
			continue
		end
		local s = Scenes.bosses[bossId]
		ran += 1
		force = nil
		film(bossId, "comes in, " .. tostring(Ent.pick(bossId, s.kind, s.theme)), {})
		local done = {}
		for ph = 2, 4 do
			local way = Ent.phaseWay(s.kind, ph, 4)
			if not done[way] then
				done[way] = true
				film(bossId, "changes, " .. way, { kind = "bossPhase", way = way, phase = ph, of = 4, hold = Ent.phaseSecs[bossId] or Ent.PHASE, line = "It changes." })
			end
		end
		me = me
		film(bossId, "falls, " .. tostring(Last.fallOf(s.kind)), { kind = "lastBlow", who = "Tester", class = "fighter", killer = player.UserId, hold = Ent.FALL }, true)
	end
	print(string.format("%d bosses, %d scenes wrong", ran, failures))
	process.exit(if failures > 0 then 1 else 0)
end

-- LOW IS LIGHTER, by what costs a phone something: lamps (and their shadows) first, then the pieces and
-- the lines of light that are drawn, then what the emitters give out
local CFx = env.load("CombatFx")
local function weigh(): (number, string)
	local parts, lines, lamps, motes = 0, 0, 0, 0
	for _, home in { env.workspace:FindFirstChild("Cinematic_bossIntro"), CFx.poolFolder() } do
		for _, q in home:GetDescendants() do
			if q:IsA("BasePart") then
				parts += if q.Transparency < 1 then (if q.CastShadow then 1.5 else 1) else 0
			elseif q:IsA("Beam") or q:IsA("Trail") then
				lines += if q.Enabled then 1 else 0
			elseif q:IsA("ParticleEmitter") then
				motes += if q.Enabled then q.Rate else 0
			elseif q:IsA("Light") then
				lamps += if q.Enabled and q.Brightness > 0 then (if q.Shadows then 2 else 1) else 0
			end
		end
	end
	return parts + lines + lamps * 6 + motes / 10, string.format("%.0f pieces, %d lines, %d lamps, %.0f motes a second", parts, lines, lamps, motes)
end
local function lighter(who: string)
	local got = {}
	for _, level in { "high", "low" } do
		player:SetAttribute("Graphics", level)
		CFx.forceTier = level
		CFx.refresh()
		setUp(who)
		Cine.play(data())
		local most, what, all, n, s = 0, "", 0, 0, 0
		while Cine.showing() and s < 9 do
			step(1 / 10)
			s += 1 / 10
			local w, how = weigh()
			all, n = all + w, n + 1
			if w > most then
				most, what = w, how
			end
		end
		got[level] = { most, what, all / math.max(1, n) }
		for _ = 1, 40 do
			step(1 / 10)
		end
	end
	player:SetAttribute("Graphics", nil)
	CFx.forceTier = nil
	CFx.refresh()
	local h, l = got.high, got.low
	check(l[1] <= math.max(14, h[1] * 0.75) and l[3] <= math.max(10, h[3] * 0.75), string.format("lighter on Low: %.0f at its most (%s), %.0f on High (%s); all through %.0f and %.0f", l[1], l[2], h[1], h[2], l[3], h[3]))
end

for _, way in ways do
	if (next(only) and not only[way]) or only.beats then
		continue
	end
	if way == "street" then
		-- A WORLD BOSS: up through the street of the city, by the server's clock
		print("street (a world boss)")
		local last, steps = 0, true
		for i = 0, 100 do
			local v = Ent.rise(i / 100)
			steps, last = steps and v >= last - 1e-6 and v - last < 0.12, v
		end
		check(steps and Ent.rise(0) == 0 and math.abs(last - 1) < 1e-6, "it only ever goes up, all the way, and never jumps")
		whereNow = "city"
		pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function()
			return env.now
		end)
		local function rise(over: any?): (any, number)
			setUp("golem_lord")
			local B = Cine.bounds(boss.model)
			local tall, up = B.top - B.bottom, boss.root.CFrame.Position.Y - B.bottom
			boss.root.CFrame += V(0, -(tall + 1), 0)
			env.settle({ boss })
			local d: any = { kind = "worldBoss", id = "wb_test", body = boss.model, at = V(0, 0, -20), title = "Boss test", sub = "somewhere", rank = 5, hold = 4.6, rise = { t0 = env.now - 0.2, tall = tall, up = up } }
			for k, v in over or {} do
				d[k] = v
			end
			return d, up
		end
		local w0 = #env.warnings
		local d, up = rise()
		local ok, why = Cine.play(d)
		local cur = Cine.current()
		if check(ok and cur and not cur.screenOnly and cur.length >= 5.5 and cur.length <= 7.2, "it plays", why or (cur and cur.length)) then
			local t, name, under = 0, false, 0
			while Cine.showing() and t < 12 do
				step(1 / 30)
				t += 1 / 30
				if Cine.showing() then
					local p = cam.CFrame.Position
					under += if p ~= p or p.Y < 0.1 or p.Y > 400 then 1 else 0
					local u = Cine.ui()
					name = name or (u.card ~= nil and u.card.title == d.title)
				end
			end
			check(name, "its name is up")
			check(under == 0, "the camera is never under the street", under)
			check(math.abs(boss.root.CFrame.Position.Y - up) < 0.3, "it stands on the street at the end of it", boss.root.CFrame.Position.Y - up)
			check(cam.CameraType == Enum.CameraType.Custom, "the camera is yours again")
			for _ = 1, 120 do
				step(1 / 30)
			end
			check(left() == 0, "nothing of the set is left in the street", left())
		end
		-- (cleared away in the middle of it)
		d = rise()
		Cine.play(d)
		for _ = 1, 40 do
			step(1 / 30)
		end
		boss.model:Destroy()
		for _ = 1, 40 do
			step(1 / 30)
		end
		check(cam.CameraType == Enum.CameraType.Custom, "cleared away in the middle: the camera is yours again")
		-- (streets away: its name, and your camera stays yours)
		d = rise({ at = V(0, 0, -20 - Ent.FAR - 60) })
		Cine.play(d)
		step(1 / 30)
		check(cam.CameraType == Enum.CameraType.Custom, "from streets away your camera stays yours")
		-- (one that walked in, the Big Hunt's: three looks at it)
		d = rise({ rise = false, kind2 = "bigHunt", hold = 3 })
		boss.root.CFrame += V(0, up + 200, 0)
		boss:place(CF.new(0, 0, -20) * CF.Angles(0, math.pi, 0))
		env.settle({ boss })
		ok, why = Cine.play(d)
		cur = Cine.current()
		check(ok and cur and cur.length >= 3 and cur.length <= 3.4, "one that walked in gets three looks", why or (cur and cur.length))
		check(#env.warnings == w0, "nothing failed in it", env.warnings[#env.warnings])
		clear()
		whereNow = "dungeon"
		continue
	end
	local who = bossOf[way]
	for _, w in Ent.islands do
		-- (the island bosses aren't in a Gate's book: theirs is played on a body like it)
		if w == way then
			who = if way == "crater" then "dragonkin_tyrant" else "bat_matriarch"
		end
	end
	force = way
	if AWAY[way] then
		who = "ga_latchkey"
	end
	if way == "guardian" then
		-- (a room's own guardian, whoever it is)
		check(Ent.pick("orc_warlord", nil, nil, 1, true) == way, "guardian: every guardian of a room comes in this way")
		who = "orc_warlord"
	end
	if not check(who ~= nil, way .. ": somebody comes in this way") then
		continue
	end
	print(way .. " (" .. who .. ")")
	lighter(who)
	if light then
		continue
	end
	-- 1, 2, 3: whole
	setUp(who)
	local was, root0 = look(), me.root.CFrame
	local w0 = #env.warnings
	local d = data()
	local ok, why = Cine.play(d)
	local cur = Cine.current()
	local plan = cur and Cine.plan(d)
	for _, f in plan and plan.cleanup or {} do
		pcall(f)
	end
	Dance.unstage(boss.model, nil)
	-- (that look at the plan let go of the body: played again from the start)
	setUp(who)
	was, root0 = look(), me.root.CFrame
	d = data()
	ok, why = Cine.play(d)
	cur = Cine.current()
	if not check(ok and cur and not cur.screenOnly and plan.staging == way, "it plays, its own way", why) then
		continue
	end
	-- (three or four looks, its face and its name: about six seconds of a boss, three of a room's own guardian)
	check(cur.length >= (if way == "guardian" or way == "ga_d" or way == "ga_c" then 3 elseif way == "ga_end" then 4.3 else 5.5) and cur.length <= Ent.MOST + 0.05 and cur.length <= d.hold, string.format("%.1f seconds, inside the %.1f the fight waits", cur.length, d.hold), cur.length)
	check(math.abs((Ent.list[way] or { len = 0 }).len - cur.length / (plan.scaled or 1)) < 0.06, "the table has its true length", string.format("table %.2f, scene %.2f", (Ent.list[way] or { len = 0 }).len, cur.length / (plan.scaled or 1)))
	local still, inside, wild, name, eye, moved = true, 0, 0, false, nil, 0
	local where = nil
	local t = 0
	while Cine.showing() and t < 12 do
		local last = cam.CFrame
		step(1 / 30)
		t += 1 / 30
		still = still and (me.root.CFrame.Position - root0.Position).Magnitude < 1e-3
		if Cine.showing() then
			local p = cam.CFrame.Position
			if p ~= p or p.Y < -0.2 or p.Y > TALL + 1 or math.abs(p.X) > SIZE / 2 + 1 or math.abs(p.Z) > SIZE / 2 + 1 then
				wild += 1
				where = where or string.format("%.2f s: %s", t, tostring(p))
			end
			moved += (p - last.Position).Magnitude
			eye = cam.CFrame
			local u = Cine.ui()
			name = name or (u.card ~= nil and u.card.title == d.title)
		end
	end
	check(name, "its name is up")
	check(wild == 0, "the camera is in the room in every frame", string.format("%d frames, at %s", wild, tostring(where)))
	check(still, "you never move")
	local home = cam.CFrame
	check(eye and (eye.Position - home.Position).Magnitude < 1.5 and eye.LookVector:Dot(home.LookVector) > 0.995, "the last frame is where your camera is: no cut", eye and string.format("%.1f studs, %.3f", (eye.Position - home.Position).Magnitude, eye.LookVector:Dot(home.LookVector)))
	for _ = 1, 45 do
		step(1 / 30)
	end
	local good, bad = whole(was)
	check(good, "everything as it was after it", bad)
	for _ = 1, 80 do
		step(1 / 30)
	end
	check(left() == 0, "nothing of the set is left in the room", left())
	check(#env.warnings == w0, "nothing failed in it", env.warnings[#env.warnings])
	-- the same in a room with two levels: the lens is never in the ground
	terrace = 0
	setUp(who)
	Cine.play(data())
	local under, first = 0, nil
	t = 0
	while Cine.showing() and t < 12 do
		step(1 / 20)
		t += 1 / 20
		local p = cam.CFrame.Position
		if Cine.showing() and (p.Y < -0.1 or (p.Z > terrace + 0.1 and p.Y < HIGH - 0.1)) then
			under += 1
			first = first or string.format("%.2f s: %s, the step at %.1f", t, tostring(p), terrace)
		end
	end
	terrace = nil
	check(under == 0, "in a room with two levels the lens is never in the ground", string.format("%d frames, from %s", under, tostring(first)))
	if quick then
		continue
	end
	-- 2: skipped at every half second
	local faults = {}
	for at = 1, math.floor(cur.length / 0.5) do
		setUp(who)
		was = look()
		Cine.play(data())
		local stop = at * 0.5
		local s = 0
		while s < stop and Cine.showing() do
			step(1 / 20)
			s += 1 / 20
		end
		if Cine.showing() then
			Cine.skip(true)
			if cam.CameraType ~= Enum.CameraType.Custom then
				table.insert(faults, stop .. ": camera not yours at once")
			end
			for _ = 1, 16 do
				step(1 / 20)
			end
			local g, b = whole(was)
			if not g then
				table.insert(faults, stop .. ": " .. b)
			end
		end
	end
	check(#faults == 0, "skipped at every half second: yours at once, all as it was", table.concat(faults, "; "))
	-- 6: hurt, fallen, gone
	for _, how in { "hurt", "fallen", "boss gone", "left the Gate", "a new body" } do
		setUp(who)
		was = look()
		local wn = #env.warnings
		Cine.play(data())
		for _ = 1, 45 do
			step(1 / 20)
		end
		if how == "hurt" then
			hum.Health = 60
		elseif how == "fallen" then
			hum.Health = 0
		elseif how == "boss gone" then
			boss.model:Destroy()
		elseif how == "left the Gate" then
			walking = false
			Cine.abort()
		else
			player.Character = nil
		end
		local s = 0
		local limit = if how == "boss gone" then 7 else 0.2
		while Cine.showing() and s < limit do
			step(1 / 20)
			s += 1 / 20
		end
		local over = not Cine.showing()
		player.Character = me.model
		walking = true
		for _ = 1, 16 do
			step(1 / 20)
		end
		local g, b = whole(was)
		check(over and g and #env.warnings == wn, how .. ": it ends, all as it was", if not over then "still on" elseif not g then b else env.warnings[#env.warnings])
	end
end

force = nil
-- ── it changes, and the last blow (client/BossPhases, client/LastBlow) ──
-- each way a boss changes, each class's end of it, each Monarch's, each way of falling
local function beat(name, who, over, prepare, fallen)
	setUp(who)
	if prepare then
		prepare()
	end
	local was, root0 = look(), me.root.CFrame
	local w0 = #env.warnings
	local d = data(over)
	local ok, why = Cine.play(d)
	local c = Cine.current()
	if not check(ok and c and not c.screenOnly and c.length > 1.8, name .. ": it plays", why) then
		return
	end
	local L, still, wild, up, eye, t = c.length, true, 0, false, nil, 0
	while Cine.showing() and t < 8 do
		step(1 / 30)
		t += 1 / 30
		still = still and (me.root.CFrame.Position - root0.Position).Magnitude < 1e-3
		if Cine.showing() then
			local p = cam.CFrame.Position
			if p ~= p or p.Y < -0.2 or p.Y > TALL + 1 or math.abs(p.X) > SIZE / 2 + 1 or math.abs(p.Z) > SIZE / 2 + 1 then
				wild += 1
			end
			eye = cam.CFrame
			up = up or Cine.ui().card ~= nil
		end
	end
	-- (it stood there again for a quarter of a second, whole, under GATE CLEARED: client/MonsterAnim keeps it out of
	-- sight from the moment its scene lets it go)
	if fallen then
		local seen = 0
		for _, q in boss.model:GetDescendants() do
			if q:IsA("BasePart") and q.Transparency < 0.98 then
				local has, v = pcall(function()
					return q.LocalTransparencyModifier
				end)
				seen += if has and (v or 0) > 0.9 then 0 else 1
			end
		end
		check(boss.model:GetAttribute("Fallen") == true and env.load("BossDance").leaving(boss.model) and seen == 0, name .. ": what fell stays gone as the film ends", seen .. " parts of it are back")
	end
	local home = cam.CFrame
	check(L <= d.hold + 0.05 and up and wild == 0 and still, string.format("%s: %.1f s inside the %.1f held, its words up, the camera in the room, you not moved", name, L, d.hold), string.format("%s %s %d %s", tostring(L), tostring(up), wild, tostring(still)))
	check(eye and (eye.Position - home.Position).Magnitude < 1.5 and eye.LookVector:Dot(home.LookVector) > 0.995, name .. ": it ends where your camera is", eye and (eye.Position - home.Position).Magnitude)
	local drawn = true
	for _, q in me.model:GetDescendants() do
		if q:IsA("BasePart") then
			-- (never touched, Lune has no value for it)
			local has, v = pcall(function()
				return q.LocalTransparencyModifier
			end)
			drawn = drawn and (not has or v == nil or v == 0)
		end
	end
	for _ = 1, 125 do
		step(1 / 30)
	end
	local good, bad = whole(if fallen then look() else was)
	check(good and drawn and left() == 0 and #env.warnings == w0, name .. ": all put back, nothing left, nothing failed", (if drawn then bad else "you are not drawn") .. " " .. left() .. " " .. tostring(#env.warnings > w0 and env.warnings[#env.warnings] or ""))
	-- skipped in the middle of it
	setUp(who)
	if prepare then
		prepare()
	end
	was = look()
	Cine.play(data(over))
	for _ = 1, 24 do
		step(1 / 20)
	end
	Cine.skip(true)
	local yours = cam.CameraType == Enum.CameraType.Custom
	for _ = 1, 16 do
		step(1 / 20)
	end
	good, bad = whole(if fallen then look() else was)
	check(yours and good, name .. ": skipped, it is yours at once", bad)
end
if not next(only) or only.phase then
	local Phases = env.load("BossPhases")
	for _, q in { { "shed", "orc_warlord" }, { "horns", "cave_bear_king" }, { "blaze", "frost_jarl" }, { "blade", "hollow_king" }, { "dark", "bat_matriarch" }, { "trade", "measure_long" }, { "snuff", "measure_crown" }, { "gates", "measure_gatewright" }, { "takes", "measure_end" }, { "tips", "measure_end" }, { "cant", "measure_end" } } do
		local who = if Scenes.bosses[q[2]] then q[2] else "hollow_king"
		beat("change " .. q[1] .. " (" .. who .. ")", who, { kind = "bossPhase", way = q[1], phase = 2, of = 3, hold = Ent.PHASE, line = "It changes." })
	end
	local bad = {}
	for bossId, s in Scenes.bosses do
		for ph = 2, 5 do
			if not Phases.ways[Ent.phaseWay(s.kind, ph, 5)] then
				table.insert(bad, bossId)
			end
		end
	end
	check(#bad == 0, "every boss has a way to change, five phases deep", bad[1])
end
if not next(only) or only.last then
	local Last = env.load("LastBlow")
	local Sub = env.hunter("Subclasses")
	local byFall = {}
	for bossId, s in Scenes.bosses do
		local f = Last.fallOf(s.kind)
		if not byFall[f] or bossId < byFall[f] then
			byFall[f] = bossId
		end
	end
	-- (a boss out in the world is in no Gate's list: his own way down is played on another's body)
	local world = {}
	for _, kind in { "last_drover" } do
		world[Last.fallOf(kind)] = kind
	end
	local falls = {}
	for f in Last.FALLS do
		table.insert(falls, f)
	end
	table.sort(falls)
	local list = {}
	for _, cls in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
		check(Last.STRIKES[cls] ~= nil, cls .. " has its own last blow")
		table.insert(list, { cls })
	end
	for _, s in Sub.list do
		check(Last.CROWNS[s.monarch.id] ~= nil, s.monarch.short .. " has its own")
		table.insert(list, { s.class, s.id, s.monarch.id })
	end
	for i, q in list do
		if quick and i > 6 and i % 3 ~= 0 and not only.last then
			continue
		end
		local fall = falls[(i - 1) % #falls + 1]
		local who = byFall[fall]
		check(who ~= nil or world[fall] ~= nil, "somebody falls by " .. fall)
		beat(string.format("last blow, %s, %s (%s)", q[3] or q[1], fall, tostring(who)), who or "hollow_king", { kind = "lastBlow", killer = player.UserId, who = "Tester", hold = Ent.FALL, monster = if who then nil else world[fall] }, function()
			me.model:SetAttribute("Class", q[1])
			me.model:SetAttribute("Subclass", q[2])
			me.model:SetAttribute("CrownPath", q[2])
			boss.model:SetAttribute("FilmedEnd", true)
			-- (its shape's meshes aren't loaded here: its blocks stand for them, so there is something to see go)
			for _, q in boss.model:GetDescendants() do
				if q:IsA("BasePart") and q.Name ~= "HumanoidRootPart" then
					q.Transparency = 0
				end
			end
		end, true)
	end
	beat("last blow by somebody who isn't here", "hollow_king", { kind = "lastBlow", killer = 77, who = "Somebody", hold = Ent.FALL }, nil, true)
end
-- 12: NO LENS INSIDE IT. The last blow's camera is worked out from how wide a boss is; one with six wings, a shield as
-- tall as a door and a pillar at its back had it start inside the shield. So: the widest there are, each class's own
-- shots, in the open and with a pillar on either side, and no picture is taken from inside a piece of it, or with a
-- piece of it right before the glass
if not next(only) or only.lens then
	local wide = {}
	for bossId, s in Scenes.bosses do
		setUp(bossId)
		local lo, hi = V(1, 1, 1) * math.huge, V(1, 1, 1) * -math.huge
		for _, q in boss.model:GetDescendants() do
			if q:IsA("BasePart") and q.Name ~= "HumanoidRootPart" then
				local p, r = q.CFrame.Position, q.Size.Magnitude * 0.3
				lo, hi = lo:Min(p - V(r, r, r)), hi:Max(p + V(r, r, r))
			end
		end
		local size = hi - lo
		table.insert(wide, { bossId, math.max(size.X, size.Z), size.Y })
	end
	table.sort(wide, function(x, y)
		return if x[2] == y[2] then x[1] < y[1] else x[2] > y[2]
	end)
	local w = 0
	local list = { "trial_boss_1", wide[1][1], wide[2][1], wide[math.floor(#wide / 2)][1] }
	local function through(q, from, dir): number?
		local o, w = q.CFrame:PointToObjectSpace(from), q.CFrame:VectorToObjectSpace(dir)
		local h = q.Size * 0.5
		local lo, hi = 0, 1
		for _, ax in { { o.X, w.X, h.X }, { o.Y, w.Y, h.Y }, { o.Z, w.Z, h.Z } } do
			if math.abs(ax[2]) < 1e-6 then
				hi = if math.abs(ax[1]) > ax[3] then -1 else hi
			else
				local k1, k2 = (-ax[3] - ax[1]) / ax[2], (ax[3] - ax[1]) / ax[2]
				lo, hi = math.max(lo, math.min(k1, k2)), math.min(hi, math.max(k1, k2))
			end
		end
		return if hi >= lo then lo else nil
	end
	for _, who in list do
		for _, cls in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
			-- (lens one: only what the film had; lens <boss> <class>: only those)
			if (only.one and not (who == "trial_boss_1" and cls == "mage")) or (only.boss and not (only[who] and only[cls])) then
				continue
			end
			for _, room in { "open", "a pillar on either side", "a rock through it", "a wall behind you" } do
				setUp(who)
				me.model:SetAttribute("Class", cls)
				table.clear(pillars)
				if who == "trial_boss_1" then
					-- (as the great ones stand in a Gate: wings wider than it is tall, and a shield like a door held out before it)
					local at, up = boss.root.CFrame, scene.tall
					for _, w in { { V(1.4, up * 0.7, up * 0.36), V(up * 0.24, up * 0.08, -up * 0.3) }, { V(up * 0.8, up * 0.5, 1.2), V(up * 0.6, up * 0.3, up * 0.12) }, { V(up * 0.8, up * 0.5, 1.2), V(-up * 0.6, up * 0.3, up * 0.12) } } do
						local q = roblox.Instance.new("Part")
						q.Name, q.Size, q.CFrame, q.Anchored = "Wing", w[1], at * CF.new(w[2]), true
						q.Parent = boss.model
					end
				end
				w = 0
				for _, x in wide do
					w = if x[1] == who then x[2] * 0.5 else w
				end
				w = if who == "trial_boss_1" then scene.tall else w
				-- (right where the low shot comes from: between it and where that lens would stand)
				local far = math.min(math.max(w, 1), scene.tall * 1.1)
				if room == "a pillar on either side" then
					local x, z = (far * 0.4 + 2) * 0.8, -20 + (far + 3.5) * 0.8
					pillars[1], pillars[2] = { x, z, 2 }, { -x, z, 2 }
				elseif room == "a rock through it" then
					-- (a spike of stone somebody's power left standing where it is: the film had this one)
					pillars[1], pillars[2] = { 2.4, -14.4, 2 }, { -2.4, -14.4, 2 }
				elseif room == "a wall behind you" then
					pillars[1] = { 0, me.root.CFrame.Position.Z + 64, 60 }
				end
				local ok = Cine.play(data({ kind = "lastBlow", killer = player.UserId, who = "Tester", hold = Ent.FALL }))
				local t, bad, first, frames, last, jumps = 0, 0, nil, 0, nil, 0
				-- (its blocks, also while they are out of sight for its shape, which isn't here: that lies where they are)
				local function there(q): boolean
					return math.min(q.Transparency, tonumber(q:GetAttribute("MKShown")) or 1) < 0.9
				end
				local skin = {}
				for _, q in boss.model:GetDescendants() do
					if q:IsA("BasePart") and there(q) and q.Size.Magnitude > 1 then
						table.insert(skin, q)
					end
				end
				while ok and Cine.showing() and t < Ent.FALL - 0.8 do
					step(1 / 30)
					t += 1 / 30
					frames += 1
					local c = cam.CFrame
					local half = math.tan(math.rad(cam.FieldOfView) * 0.5)
					local worst, name = 0, nil
					for _, q in skin do
						if there(q) then
							if through(q, c.Position, V(0, 0.001, 0)) then
								worst, name = 9, q.Name
								break
							end
						end
					end
					if worst < 9 then
						for _, at in { { 0, 0 }, { 0.6, 0.5 }, { -0.6, 0.5 }, { 0.6, -0.5 }, { -0.6, -0.5 } } do
							local dir = (c.LookVector + c.RightVector * (at[1] * half * 1.6) + c.UpVector * (at[2] * half)).Unit * 3
							for _, q in skin do
								if there(q) and through(q, c.Position, dir) then
									-- (the middle of the picture counts double)
									worst, name = worst + (if at[1] == 0 then 2 else 1), q.Name
									break
								end
							end
						end
					end
					if worst >= 3 then
						bad += 1
						first = first or string.format("%.2f s, %s%s", t, if worst >= 9 then "inside " else "right before ", tostring(name))
					end
				end
				check(ok and frames > 20 and bad == 0, string.format("%s's last blow on %s, %s: never from inside it", cls, who, room), string.format("%d of %d pictures, first at %s", bad, frames, tostring(first)))
			end
		end
	end
	table.clear(pillars)
end
-- ── the numbers that stand in the last fight's scenes (client/EndScenes; made by client/MeasureLook) ──
-- a word in the air is no part of any picture we can draw here, so it is counted: it is there while its scene runs, it says
-- something, it is big enough to read, it is inside the frame and nothing hides it, and it is gone afterwards
if not next(only) or only.numbers then
	local function signs(): { any }
		local list = {}
		for _, f in env.workspace:GetChildren() do
			if f.Name == "MeasureLook" then
				for _, g in f:GetDescendants() do
					if g:IsA("BillboardGui") and g.Name == "Stands" and g.Enabled then
						table.insert(list, g)
					end
				end
			end
		end
		return list
	end
	-- how many of the body's own pieces are between the lens and a place
	local function between(eye: any, at: any): number
		local k, d = 0, at - eye
		for _, q in boss.model:GetDescendants() do
			if q:IsA("BasePart") and q.Transparency < 0.9 then
				local to, dir = q.CFrame:PointToObjectSpace(eye), q.CFrame:VectorToObjectSpace(d)
				local a, b = 0, 0.98
				for _, x in { "X", "Y", "Z" } do
					local half, o, v = q.Size[x] / 2, to[x], dir[x]
					if math.abs(v) < 1e-6 then
						if math.abs(o) > half then
							a = 2
						end
					else
						local t0, t1 = (-half - o) / v, (half - o) / v
						a, b = math.max(a, math.min(t0, t1)), math.min(b, math.max(t0, t1))
					end
				end
				k += if a <= b then 1 else 0
			end
		end
		return k
	end
	-- (what the falls before this one left standing is over after six seconds of the game's own frames: MeasureLook.step)
	for _ = 1, 70 do
		env.load("MeasureLook").step(0.1)
	end
	check(#signs() == 0, "what an earlier fall of the arc left standing is gone after seven seconds", #signs())
	local function standing(name: string, over: any, want: { string }?, many: number?, prepare: any?)
		setUp("measure_end")
		if prepare then
			prepare()
		end
		local ok, why = Cine.play(data(over))
		if not check(ok and #signs() == 0, name .. ": it plays, and nothing stands there yet", string.format("%s, %d there", tostring(why), #signs())) then
			return
		end
		local seen: any, t = {}, 0
		local empty = 0
		while Cine.showing() and t < 8 do
			step(1 / 30)
			t += 1 / 30
			local eye = cam.CFrame
			local tall = math.tan(math.rad(cam.FieldOfView) / 2)
			for _, g in signs() do
				local label = g:FindFirstChildOfClass("TextLabel")
				local text = label and label.Text or ""
				empty += if text == "" then 1 else 0
				if text ~= "" and label.TextTransparency < 0.4 then
					local at = g.Adornee.CFrame.Position
					local q = eye:PointToObjectSpace(at)
					local far = -q.Z
					local size = g.Size.Y.Scale
					local r = seen[text] or { frames = 0, big = 0, clear = 0, over = 0 }
					seen[text] = r
					-- (it stands on its place: its middle is half of it higher. The frame is the narrowest a phone has)
					local y, x = (q.Y + size / 2) / math.max(0.1, far) / tall, q.X / math.max(0.1, far) / tall / (4 / 3)
					local inside = far > 1 and far < g.MaxDistance and math.abs(y) < 0.94 and math.abs(x) < 0.96
					r.where = string.format("%.2f %.2f, %.0f away, %.1f high", x, y, far, size)
					if inside and size > 0 then
						r.frames += 1
						r.big = math.max(r.big, size / far / tall / 2)
						local covered = between(eye.Position, at + V(0, size / 2, 0)) > 0
						r.over += if covered then 1 else 0
						r.clear += if g.AlwaysOnTop or not covered then 1 else 0
					end
				end
			end
		end
		check(empty == 0, name .. ": none of them is empty", empty)
		if want then
			for _, w in want do
				local r = seen[w]
				check(r ~= nil and r.frames >= 4 and r.clear == r.frames and r.big >= 0.03, string.format('%s: "%s" is seen (%.2f s, %.0f%% of the frame high, in front of the body in all of them)', name, w, (r and r.frames or 0) / 30, (r and r.big or 0) * 100), if r then string.format("%d frames, %d clear, %.3f high; %s", r.frames, r.clear, r.big, tostring(r.where)) else "never there")
			end
		end
		if many then
			local n, bad = 0, nil
			for w, r in seen do
				if r.frames >= 4 and r.clear == r.frames and r.big >= 0.015 then
					n += 1
				else
					bad = w .. ": " .. tostring(r.where)
				end
			end
			check(n >= many, string.format("%s: %d different numbers go up, all in the frame and none hidden", name, n), bad)
		end
		for _ = 1, 60 do
			step(1 / 30)
		end
		check(#signs() == 0, name .. ": none is left when it is over", #signs())
		-- (and when it is skipped while they stand there)
		setUp("measure_end")
		if prepare then
			prepare()
		end
		Cine.play(data(over))
		local most = 0
		for _ = 1, 27 do
			step(1 / 20)
			most = math.max(most, #signs())
		end
		Cine.skip(true)
		for _ = 1, 16 do
			step(1 / 20)
		end
		check(most > 0 and #signs() == 0, name .. ": nor when it is skipped", string.format("%d, %d", most, #signs()))
	end
	local function change(way: string): any
		return { kind = "bossPhase", way = way, phase = 2, of = 4, hold = Ent.PHASE, line = "It changes." }
	end
	standing("it takes", change("takes"), { "YOURS", "MINE" })
	standing("it can't count you", change("cant"), { "1", "2", "7", "41", "3", "900", "0", "?" })
	standing("it falls", { kind = "lastBlow", killer = player.UserId, who = "Tester", hold = Ent.FALL }, nil, 8, function()
		me.model:SetAttribute("Class", "fighter")
		boss.model:SetAttribute("FilmedEnd", true)
	end)
end

print("the camera always comes back")
do
	local Phases, Last = env.load("BossPhases"), env.load("LastBlow")
	local Players = env.services.Players
	local getPlayers = Players.GetPlayers
	-- (each kind of scene, broken in each way it can break: how long until the camera is yours)
	local SCENES = {
		{ "entrance", "orc_warlord", {} },
		{ "change", "orc_warlord", { kind = "bossPhase", way = "blaze", phase = 2, of = 3, hold = Ent.PHASE, line = "It changes." } },
		{ "last blow", "orc_warlord", { kind = "lastBlow", killer = player.UserId, who = "Tester", hold = Ent.FALL } },
	}
	local function broken(how)
		-- the scene's own code, going wrong a second into it
		return function(real)
			return function(K, ...)
				local a = real(K, ...)
				local C = K.C or K -- (a strike is given more than the set)
				local each = C.each
				if how == "a frame fails" then
					C.each = function(t, dt)
						if t > 1 then
							error("broken on purpose")
						end
						if each then
							each(t, dt)
						end
					end
				elseif how == "a cue fails" then
					C:at(1, function()
						error("broken on purpose")
					end)
				elseif how == "the lens is nowhere" then
					local nan = 0 / 0
					C.each = function(t, dt)
						if each then
							each(t, dt)
						end
						if t > 1 then
							for _, sh in C.P.shots do
								sh.move = function()
									return V(nan, nan, nan), V(0, 0, 0)
								end
							end
						end
					end
				end
				return a
			end
		end
	end
	for _, sc in SCENES do
		for _, how in { "a frame fails", "a cue fails", "the lens is nowhere", "the boss is gone", "you fall", "you leave", "a new body", "the Gate ends", "its frames stop", "it never ends", "whose blow it was leaves" } do
			if how == "whose blow it was leaves" and sc[1] ~= "last blow" then
				continue
			end
			setUp(sc[2])
			me.model:SetAttribute("Class", "fighter")
			local d = data(sc[3])
			local mate: any = nil
			if how == "whose blow it was leaves" then
				mate = Actors.person(env.workspace, { name = "Mate", preset = "mage_a", rank = 4 })
				mate:place(CF.new(6, 0, 4))
				mate.model:SetAttribute("Class", "mage")
				env.settle({ mate })
				d.killer, d.who = 77, "Mate"
				Players.GetPlayers = function()
					return { player, { UserId = 77, Name = "Mate", Character = mate.model } }
				end
			end
			local t, key = nil, nil
			if sc[1] == "entrance" then
				t, key = Ways, d.staging
			elseif sc[1] == "change" then
				t, key = Phases.ways, "blaze"
			else
				t, key = Last.STRIKES, "fighter"
			end
			local real = t[key]
			local swap = how == "a frame fails" or how == "a cue fails" or how == "the lens is nowhere"
			if swap and type(real) == "function" then
				t[key] = broken(how)(real)
			end
			local ok, why = Cine.play(d)
			t[key] = real
			local c = Cine.current()
			if not check(ok and c and not c.screenOnly, sc[1] .. ", " .. how .. ": (it plays)", string.format("%s %s %s", tostring(why), if c then (if c.screenOnly then "words alone" else "") else "nothing on", tostring(env.warnings[#env.warnings]))) then
				continue
			end
			local L = c.length
			for _ = 1, 24 do
				step(1 / 20)
			end
			local from, limit = 1.2, 1
			if how == "the boss is gone" then
				boss.model:Destroy()
			elseif how == "you fall" then
				hum.Health = 0
			elseif how == "you leave" then
				player.Character = nil
			elseif how == "a new body" then
				local other = Actors.person(env.workspace, { name = "Again", preset = "commander", rank = 4 })
				local h2 = roblox.Instance.new("Humanoid")
				h2.Parent = other.model
				player.Character = other.model
				other.model.Parent = env.workspace
				me.again = other
			elseif how == "the Gate ends" then
				walking = false
			elseif how == "a cue fails" then
				limit = L - from + 0.2 -- (it plays on, and ends when it should)
			elseif how == "it never ends" then
				limit = L - from + 1
			elseif mate then
				-- (their body goes in the middle of it: it plays to its end without failing)
				Players.GetPlayers = getPlayers
				mate.model:Destroy()
				limit = L - from + 0.2
			end
			-- (one that broke before now is over already: that is quicker still)
			local s = 0
			while Cine.active() and s < 9 do
				if how == "its frames stop" or how == "it never ends" then
					-- (the clock goes on, its own time doesn't: not at all, or next to nothing)
					env.now += 1 / 20
					if how == "it never ends" then
						env.step(1e-5)
					end
					Cine.watchdog(1 / 20)
				else
					step(1 / 20)
				end
				s += 1 / 20
			end
			walking = true
			if mate then
				check(#env.warnings == 0, "last blow, whose blow it was leaves: nothing fails", tostring(env.warnings[1]))
			end
			check(s <= limit and controls and not hidden, string.format("%s, %s: the camera, the controls and the HUD are yours after %.2f s", sc[1], how, s), string.format("controls %s, HUD hidden %s, limit %.2f", tostring(controls), tostring(hidden), limit))
			for _ = 1, 20 do
				step(1 / 20)
			end
			check(how == "you leave" or cam.CameraType == Enum.CameraType.Custom, sc[1] .. ", " .. how .. ": and it is Roblox's own again", tostring(cam.CameraType))
			if me.again then
				me.again.model:Destroy()
			end
			table.clear(env.warnings)
		end
	end
end

print("rules for all of them")
do
	local who = bossOf[ways[1]]
	setUp(who)
	busyMenu = true
	local before = cam.CFrame
	Cine.play(data())
	local c = Cine.current()
	step(1 / 30)
	check(c and c.screenOnly and cam.CameraType == Enum.CameraType.Custom and (cam.CFrame.Position - before.Position).Magnitude < 1 and controls and not hidden, "a menu is open: only its name, the camera and the controls stay yours", c and string.format("%s %s %s %s", tostring(c.screenOnly), tostring(cam.CFrame.Position - before.Position), tostring(controls), tostring(hidden)))
	for _ = 1, 90 do
		step(1 / 30)
	end
	check(#votes == 0, "and the fight isn't hurried on while you read")
	setUp(who)
	Cine.play(data())
	for _ = 1, 20 do
		step(1 / 30)
	end
	local first = Cine.current().data.encounter
	Cine.play({ kind = "classUp", tier = 2, title = "Night Blade" })
	step(1 / 30)
	check(Cine.current().data.encounter == first, "a second scene waits for the first")
	setUp(who)
	Cine.play(data({ seen = true, hold = Ent.seconds(nil, true) }))
	c = Cine.current()
	check(c and c.screenOnly and c.length <= 1.5 and Ent.seconds(nil, true) == 1.5, "met before: a second and a half, and you keep the camera", c and c.length)
	-- the vote
	setUp(who)
	local d = data({ party = 3 })
	Cine.play(d)
	for _ = 1, 20 do
		step(1 / 30)
	end
	Cine.skip(true)
	check(Cine.showing() and #votes == 1 and votes[1] == d.encounter, "in a party of three your skip is one vote")
	Cine.play({ kind = "cineVote", encounter = d.encounter, votes = 1, of = 2 })
	check(Cine.showing() and string.find(Cine.ui().gui:FindFirstChild("Hint", true) and Cine.ui().gui:FindFirstChild("Hint", true).Text or "1 of 2", "1 of 2") ~= nil, "and it says how many have asked")
	Cine.play({ kind = "cineEnd", encounter = "another" })
	check(Cine.showing(), "somebody else's vote is nothing to you")
	Cine.play({ kind = "cineEnd", encounter = d.encounter })
	check(not Cine.showing() and cam.CameraType == Enum.CameraType.Custom, "most of you asked: it's over and the camera is yours")
	setUp(who)
	Cine.play(data())
	for _ = 1, 20 do
		step(1 / 30)
	end
	Cine.skip(true)
	check(not Cine.showing() and #votes == 1, "alone: over at once, and the fight is told")
	clear()
end
-- 11: ITS SHAPE CAME LATE (Hunter/MonsterKit takes a monster's blocks away at once and lays its shape some
-- frames after): while it isn't there yet in its own scene the new pieces aren't either; while it is stone they are
-- stone; and all of them are as they came when the scene is over
if not next(only) or only.late then
	print("\n── a shape that comes late")
	local LTM = function(p)
		local ok, k = pcall(function()
			return p.LocalTransparencyModifier
		end)
		return if ok then k or 0 else 0
	end
	for _, q in { { "book", "gone" }, { "statue", "stone" }, { "runes", "stone" } } do
		local way, how = q[1], q[2]
		if not Ways[way] then
			continue
		end
		force = way
		setUp(bossOf[way] or "orc_warlord")
		if not check(Cine.play(data()), way .. ": it plays") then
			continue
		end
		for _ = 1, 10 do
			step(1 / 20)
		end
		local new = roblox.Instance.new("Part")
		new.Name, new.Size, new.Anchored, new.Transparency = "LateShape", V(2, 3, 2), true, 0
		new.Color, new.Material = roblox.Color3.fromRGB(200, 40, 40), Enum.Material.Metal
		new.CFrame = boss.root.CFrame
		pcall(function()
			new.LocalTransparencyModifier = 0
		end)
		new.Parent = boss.model
		for _ = 1, 6 do
			step(1 / 20)
		end
		if how == "gone" then
			check(LTM(new) >= 0.99, way .. ": what comes late is not there either", LTM(new))
		else
			check(new.Material ~= Enum.Material.Metal, way .. ": what comes late is stone too", new.Material)
		end
		local s = 0
		while Cine.showing() and s < 9 do
			step(1 / 20)
			s += 1 / 20
		end
		step(1 / 20)
		check(LTM(new) <= 0.01 and new.Material == Enum.Material.Metal and math.abs(new.Color.R - 200 / 255) < 0.01, way .. ": and it is as it came when the scene is over", tostring(new.Material) .. " " .. LTM(new))
	end
	force = nil
end
if not next(only) or only.rest then
	local used, none, count = {}, {}, 0
	for bossId, s in Scenes.bosses do
		local w = Ent.pick(bossId, s.kind, s.theme)
		count += 1
		if not Ways[w] or not Ent.list[w] then
			table.insert(none, bossId .. "=" .. tostring(w))
		else
			used[w] = (used[w] or 0) + 1
		end
	end
	local k = 0
	for _ in used do
		k += 1
	end
	check(#none == 0, string.format("all %d bosses have a way in", count), table.concat(none, " "))
	check(k >= 12, k .. " ways in are used", k)
	for bossId, s in Scenes.bosses do
		if (s.rank == 6 and not string.find(bossId, "^tb_") and not string.find(bossId, "^ws_")) then
			-- (THE SYSTEM comes in a film of its own: client/Films/System, tests/beneath_film_check)
			check(bossId == "the_system" or Ent.own[bossId] ~= nil and used[Ent.own[bossId]] == 1, bossId .. " (S) comes in as nobody else does", Ent.own[bossId])
		end
	end
end
print(if failures == 0 then "boss_scenes_check: all good" else "boss_scenes_check: " .. failures .. " FAILED")
if failures > 0 then
	process.exit(1)
end
