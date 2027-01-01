--[[
	THE ARCH MONARCH ON THE SCREEN (client/ArchFx, client/FormFx, client/PlayFx, client/UI/FormSlot), offline:
		lune run tests/arch_look_check [high|mid|low] [meshes|none|late|back]
	  1. your gauge nears full: its pieces are made beforehand, and nothing of them is seen
	  2. the form comes: its burst, the wings on your back, its name; six lights on the Z slot
	  3. every move's beats, as the server says them: each is drawn at its place, no pool runs over, nothing
	     breaks, and nothing of it is left afterwards
	  4. two at once and in the air, feathers, all six lit
	  5. the form goes: the wings fold away, and later the pieces too
	  6. somebody else's: at most two at a time; the third is drawn out of the game's plain pieces
	  7. where no mesh can be made it all still draws, and no piece is a plain block
	  8. a slow computer, no memory left for a while, and something going wrong: the wings come all the same, late
	     but with their own opening, out of their own shapes as soon as there's room, and again after a mistake
	  9. whatever takes a form's look off a body (a coming that went wrong, a body out of the world for a moment),
	     it is put back within seconds; and not once the form is over
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
process.env.LIFESIM_PACK = "BitLeveling"
local V = roblox.Vector3.new
local TIER = process.args[1] or "high"
local bad, good = 0, 0
local function check(ok: any, what: string, more: any?)
	if ok then
		good += 1
		print("  ok    " .. what)
	else
		bad += 1
		print("  FAIL  " .. what .. (if more ~= nil then "  (" .. tostring(more) .. ")" else ""))
	end
end
local H = require("../tools/vfx/fx_harness")
local function fresh(meshes: boolean): any
	local env: any = { errors = {}, warnings = {}, sounds = {}, people = {} }
	local me: any = { Name = "Tester", UserId = 1, DisplayName = "Tester" }
	require("./loader").clear()
	env.options = { tier = if TIER == "low" then "low" else "high", step = 1 / 20, noImages = not meshes, random = true, livePlayer = me, floor = true }
	local h = H.new(env.options)
	env.h, env.workspace = h, h.workspace
	h.onError = function(e)
		table.insert(env.errors, tostring(e))
	end
	h.onWarn = function(t)
		if not string.find(t, "kit: the monsters stay plain", 1, true) and not string.find(t, "Notices", 1, true) then
			table.insert(env.warnings, t)
		end
	end
	local Loader = require("./loader")
	Loader.globals.RaycastParams = { new = function()
		return {}
	end }
	-- (the harness runs a spawned task to its end at once and never waits: a loop that waits, like client/FormSfx's
	-- tone while a form is on, would hang the test for good. In here such a task waits in the test's own time)
	local T, mine = table.clone(Loader.globals.task), {}
	T.spawn = function(f, ...)
		local co = coroutine.create(f)
		mine[co] = true
		local ok, e = coroutine.resume(co, ...)
		if not ok then
			error(e, 0) -- (as the harness's own did: into the pcall round it, if there is one)
		end
		return co
	end
	local wait0 = T.wait
	T.wait = function(t: number?)
		local co = coroutine.running()
		if not mine[co] then
			return wait0(t)
		end
		local n = math.max(tonumber(t) or 0, 1 / 20)
		h.at(h.now() + n, function()
			local ok, e = coroutine.resume(co, n)
			if not ok then
				h.onError(e)
			end
		end)
		return coroutine.yield()
	end
	Loader.globals.task = T
	-- (and who waits for the next frame waits for one: with shapes that take their time it would ask for ever)
	h.heartbeat.Wait = function()
		return if mine[coroutine.running()] then T.wait(0) else 0
	end
	h.SkillFx.init({
		sound = function(id)
			env.sounds[id] = (env.sounds[id] or 0) + 1
			return true
		end,
		characterOf = function(id)
			return env.people[id]
		end,
	})
	local Sfx = h.optional("WorldSfx")
	env.has = function(name: string): boolean
		return Sfx.has(name) or Sfx.CUES[name] ~= nil -- (one sound, or several that sound as one)
	end
	Sfx.play = function(name)
		env.sounds[name] = (env.sounds[name] or 0) + 1
		return true
	end
	function env.person(id: number, at: any): any
		local model = h.rig("crystal_longsword", at, 2)
		model:SetAttribute("Class", "mage")
		model:SetAttribute("HunterLive", true)
		model:SetAttribute("FormTier", 4)
		local root = h.unwrap(model):FindFirstChild("HumanoidRootPart")
		root.AssemblyLinearVelocity = V(0, 0, 0)
		pcall(function()
			h.unwrap(model):FindFirstChildOfClass("Humanoid").FloorMaterial = roblox.Enum.Material.Slate
		end)
		env.people[id] = model
		return model
	end
	me.Character = env.person(1, V(100, 3, 50))
	me.FindFirstChild = function() end
	me.GetAttribute = function() end
	env.FormFx, env.PlayFx, env.ArchFx = h.optional("FormFx"), h.optional("PlayFx"), h.optional("ArchFx")
	local Kit = h.optional("Films/Kit")
	Kit.guess = function()
		return TIER
	end
	if TIER == "low" then
		h.optional("Graphics").applied = "low"
	end
	function env.camera(from: any, to: any)
		h.camera.CFrame = h.lookAt(from, to)
	end
	env.camera(V(100, 20, 90), V(100, 5, 50))
	function env.step(dt: number)
		h.advance(h.now() + dt)
		env.ArchFx.frame(dt)
	end
	return env
end
local function wait(env: any, t: number, each: (() -> ())?)
	for _ = 1, math.ceil(t * 20) do
		env.step(1 / 20)
		if each then
			each()
		end
	end
end
-- how many of a kit's pieces are in the picture, and how high the highest waits
local function shown(w: any): (number, any, any)
	local n, lo, hi = 0, V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	for _, p in w.kit.folder:GetDescendants() do
		if p:IsA("BasePart") and p.Position.Y < 3000 and p.Transparency < 0.98 and p.Size.Magnitude > 0.1 then
			n += 1
			lo, hi = lo:Min(p.Position), hi:Max(p.Position)
		end
	end
	return n, lo, hi
end
local n = 0
local function say(env: any, who: number, ev: string, o: any?)
	local d: any = o or {}
	n += 1
	d.fx, d.play, d.ev, d.n, d.player, d.floor, d.slot, d.element, d.tier, d.ability = "play", "arch", ev, d.n or n, who, 0, d.slot or "Q", "mana", 6, d.ability or "arch_sandstorm"
	return env.PlayFx.on(d)
end
local function word(list: any): string
	return table.concat(list, "; "):sub(1, 400)
end

-- ══ the whole of it, once with meshes and once without ══
local MOVES: { any } = {
	{ "sand", { { 0, "storm", { at = { 100, 3, 50 }, to = { 100, 0, 20 }, dir = { 0, 0, -1 }, radius = 9, time = 1, hold = 1.4 } } }, 3.4 },
	{ "stone", { { 0, "keys", { at = { 100, 3, 50 }, to = { 100, 0, 16 }, dir = { 0, 0, -1 }, radius = 6, k = 8, time = 0.6 } }, { 1, "fall", { at = { 100, 0, 50 }, to = { 100, 0, 16 }, dir = { 0, 0, -1 }, radius = 6 } } }, 3 },
	{ "ice", { { 0, "spears", { at = { 100, 0, 24 }, radius = 11, time = 1.5 } }, { 1.5, "shatter", { at = { 100, 0, 24 }, radius = 11 } } }, 3 },
	{ "water", { { 0, "wave", { at = { 100, 3, 50 }, to = { 100, 0, 16 }, dir = { 0, 0, -1 }, radius = 9, time = 0.7, k = 1 } }, { 0.9, "wave", { at = { 100, 0, 16 }, to = { 100, 3, 50 }, dir = { 0, 0, 1 }, radius = 9, time = 0.6, k = 2 } } }, 3 },
	{ "fire", { { 0, "cone", { at = { 100, 0, 24 }, radius = 10, time = 3 } }, { 0.6, "meteor", { at = { 100, 0, 24 }, to = { 106, 0, 28 }, time = 0.5, k = 1, radius = 4 } }, { 1.2, "meteor", { at = { 100, 0, 24 }, to = { 94, 0, 20 }, time = 0.5, k = 2, radius = 4 } } }, 5 },
	{ "leaf", { { 0, "tree", { at = { 100, 0, 24 }, radius = 13, time = 4.5 } }, { 4.5, "bloom", { at = { 100, 0, 24 }, radius = 13 } } }, 7 },
	{ "dive", { { 0, "rise", { at = { 100, 3, 50 }, to = { 100, 0, 20 }, time = 1, radius = 11 } }, { 0.4, "mark", { at = { 100, 0, 22 }, radius = 11 } }, { 0.5, "mark", { at = { 100, 0, 20 }, radius = 11 } }, { 1, "dive", { at = { 100, 40, 50 }, to = { 100, 0, 20 }, time = 0.3, radius = 11 } }, { 1.3, "crash", { at = { 100, 0, 20 }, radius = 11, k = 3 } } }, 4 },
	{ "lands", { { 0, "break", { at = { 100, 0, 50 }, radius = 24, time = 4, dir = { 0, 0, -1 }, turn = 0 } }, { 0.75, "strike", { at = { 110, 0, 50 }, radius = 9, k = 1, turn = 0, kind = "sand" } }, { 1.25, "strike", { at = { 105, 0, 58 }, radius = 9, k = 2, turn = 0, kind = "water" } }, { 1.75, "strike", { at = { 95, 0, 58 }, radius = 9, k = 3, turn = 0, kind = "ice" } }, { 2.25, "strike", { at = { 90, 0, 50 }, radius = 9, k = 4, turn = 0, kind = "fire" } }, { 2.75, "strike", { at = { 95, 0, 42 }, radius = 9, k = 5, turn = 0, kind = "leaf" } }, { 3.25, "strike", { at = { 105, 0, 42 }, radius = 9, k = 6, turn = 0, kind = "stone" } }, { 4, "beat", { at = { 100, 0, 50 }, radius = 24, dir = { 0, 0, -1 } } } }, 7 },
}
for _, meshes in if process.args[2] == "meshes" then { true } elseif process.args[2] == "none" then { false } elseif process.args[2] == "late" or process.args[2] == "back" then {} else { true, false } do
	print(if meshes then "== with meshes, " .. TIER else "== without any mesh")
	local env = fresh(meshes)
	local me = env.people[1]
	local A = env.ArchFx
	local function lost(w: any): string
		local out = {}
		for _, p in w.X.piles do
			if (p.lost or 0) > 0 then
				table.insert(out, tostring(p.def.mesh or p.def.shape) .. " (" .. p.def.n .. ") " .. p.lost)
				p.lost = 0
			end
		end
		return table.concat(out, ", ")
	end
	if meshes then
		local none = {}
		local Films = env.h.optional("Films/Sound")
		local lists = { A.SOUND }
		for _, film in Films.OF do
			table.insert(lists, film)
		end
		for _, set in lists do
			for beat, list in set do
				for _, s in list do
					if not env.has(s[1]) then
						table.insert(none, beat .. " " .. s[1])
					end
				end
			end
		end
		check(#none == 0, "every sound it and the films name is one of the game's own", table.concat(none, ", "))
	end
	-- 1
	A.ready(me)
	wait(env, 12)
	local w = A.of(me)
	check(w and w.ready and not w.failed, "its pieces are made beforehand", w and (tostring(w.failed) .. " " .. word(env.warnings) .. " " .. word(env.errors)))
	if not (w and w.ready) then
		continue
	end
	check(shown(w) == 0, "and none of them is seen yet", shown(w))
	local pieces = 0
	for _, p in w.kit.folder:GetDescendants() do
		pieces += if p:IsA("BasePart") then 1 else 0
	end
	print("        " .. pieces .. " pieces")
	-- 2
	me:SetAttribute("UpForm", 4)
	me:SetAttribute("ArchLit", "101000")
	check(env.FormFx.on({ ev = "form", how = "go", player = 1, tier = 4, class = "mage", burst = 1.2, radius = 26 }), "the form comes", word(env.warnings))
	env.FormFx.see(me)
	wait(env, 1)
	check(shown(w) > 10, "its coming is drawn", shown(w))
	wait(env, 4)
	local wings, lo, hi = shown(w)
	check(wings > (if TIER == "low" then 60 else 120), "the wings are on their back", wings)
	check((hi - lo).X > 8 and hi.Y < 22, "as wide as they should be, and not over the whole screen", (hi - lo))
	check((env.sounds["wind.burst"] or 0) + (env.sounds["holy.choir"] or 0) > 0, "with a sound")
	-- 3
	for _, m in MOVES do
		local most, seen = 0, 0
		local t, k, silent = 0, 1, {}
		env.errors, env.warnings = {}, {}
		while t < m[3] do
			while m[2][k] and m[2][k][1] <= t do
				local ok = say(env, 1, m[2][k][2], table.clone(m[2][k][3]))
				if not ok then
					table.insert(silent, m[2][k][2])
				end
				k += 1
			end
			env.step(1 / 20)
			t += 1 / 20
			if math.floor(t * 20 + 0.5) % 5 == 0 then
				most = math.max(most, shown(w) - wings)
			end
		end
		local over = lost(w)
		check(#silent == 0 and #env.errors == 0 and #env.warnings == 0 and not w.failed, m[1] .. ": every beat is drawn, and nothing breaks", word(silent) .. " " .. word(env.errors) .. " " .. word(env.warnings))
		check(most > 12, m[1] .. ": and it is seen", most)
		check(over == "", m[1] .. ": no pool runs over", over)
		wait(env, 2.5)
		seen = shown(w)
		check(math.abs(seen - wings) < wings * 0.35, m[1] .. ": and it is gone afterwards", seen .. " against " .. wings)
	end
	-- 4
	env.errors, env.warnings = {}, {}
	for _, i in { 1, 5, 6 } do
		for _, b in MOVES[i][2] do
			if b[1] == 0 then
				say(env, 1, b[2], table.clone(b[3]))
			end
		end
	end
	env.FormFx.on({ ev = "form", how = "volley", player = 1, at = { 100, 3, 50 }, kinds = { "sand", "ice" }, spots = { { 100, 3, 30 }, { 110, 3, 36 } }, time = 0.32 })
	wait(env, 1.5)
	local over = lost(w)
	check(over == "", "three moves and a volley at once: no pool runs over", over)
	me:SetAttribute("ArchLit", "111111")
	check(env.FormFx.on({ ev = "form", how = "six", player = 1, at = { 100, 3, 50 } }), "all six lit is said")
	-- a wing with each blow, and the wings that shut round them
	for k, kind in { "sand", "water", "ice", "fire", "leaf", "stone" } do
		local before = env.sounds
		env.sounds = {}
		check(env.FormFx.on({ ev = "form", how = "cut", player = 1, at = { 100, 3, 50 }, dir = { 0, 0, -1 }, kind = kind, k = k, radius = if k == 6 then 28 else 24, last = k == 6 }), "the " .. kind .. " wing strikes")
		wait(env, 0.35)
		check(next(env.sounds) ~= nil, "with a sound")
		env.sounds = before
	end
	check(env.FormFx.on({ ev = "form", how = "bud", player = 1, at = { 100, 3, 50 }, radius = 34, time = 1.1 }), "the wings shut round them")
	wait(env, 3)
	check(w.seal ~= nil and w.crown ~= nil, "the ring at their feet and the wheel over them stay on")
	wait(env, 5)
	check(#env.errors == 0 and #env.warnings == 0, "nothing breaks in it", word(env.errors) .. word(env.warnings))
	-- the view: from the camera to the Hunter and to a foe right in front of them stands nothing solid
	do
		local eye, foe = V(103, 9, 66), V(100, 6, 38)
		env.camera(eye, V(101, 6, 40))
		local worst, what = 0, ""
		for _, m in { "storm", "spears", "wave", "keys", "cone", "tree" } do
			say(env, 1, m, { at = if m == "wave" or m == "keys" then { 100, 0, 50 } else { 100, 0, 38 }, to = { 100, 0, if m == "wave" or m == "keys" then 0 else 38 }, dir = { 0, 0, -1 }, radius = 16, time = 0.7, hold = 1.2, k = 1 })
			for _ = 1, 9 do
				wait(env, 0.2)
				for _, goal in { V(100, 4, 50), foe } do
					local dir = goal - eye
					for _, p in w.kit.folder:GetDescendants() do
						if p:IsA("BasePart") and p.Transparency < 0.5 and math.min(p.Size.X, p.Size.Y) > 2.4 and p.Position.Y < 3000 then
							local u = (p.Position - eye):Dot(dir) / dir:Dot(dir)
							if u > 0.05 and u < 0.8 and (eye + dir * u - p.Position).Magnitude < 0.9 then
								worst += 1
								what = m .. " " .. p.Name .. " " .. tostring(p.Size)
							end
						end
					end
				end
			end
			wait(env, 2)
		end
		check(worst == 0, "nothing stands in the view: you see yourself and the one you fight", worst .. " " .. what)
		env.camera(V(100, 20, 90), V(100, 5, 50))
	end
	-- 7
	if not meshes then
		local plain = {}
		for _, p in w.kit.folder:GetDescendants() do
			if p.ClassName == "Part" and p.Shape == roblox.Enum.PartType.Block and not (p:FindFirstChildOfClass("SpecialMesh") or p:FindFirstChildOfClass("CylinderMesh")) and p.Position.Y < 3000 and p.Transparency < 0.9 and math.min(p.Size.X, p.Size.Y, p.Size.Z) > 0.8 then
				table.insert(plain, p.Name .. " " .. tostring(p.Size))
			end
		end
		check(#plain == 0, "no piece is a plain block", #plain .. ": " .. tostring(plain[1]))
	end
	-- 5
	me:SetAttribute("UpForm", nil)
	me:SetAttribute("ArchLit", nil)
	env.FormFx.see(me)
	wait(env, 3)
	check(shown(w) == 0, "the form goes: nothing of the wings is left", shown(w))
	A.KEEP = 2
	wait(env, 4)
	check(A.of(me) == w, "yours stay made while the form is yours")
	me:SetAttribute("FormTier", 3)
	wait(env, 7)
	check(A.of(me) == nil and w.kit.folder.Parent == nil, "and later its pieces go too", word(env.warnings))
	-- (their Hunter goes through a Gate while the wings are still being made: a new body, and these are put away)
	-- (one piece of work a frame, so that it can be caught half made: this harness never waits for a Heartbeat)
	A.KEEP, A.BUDGET = 120, -1
	local beat = (require("./loader").globals.game :: any):GetService("RunService").Heartbeat
	local wait1, half, n, early = beat.Wait, nil :: any, 0, false
	beat.Wait = function(...)
		n += 1
		half = half or A.of(me)
		if n == 12 and half then
			early = half.kit ~= nil and not half.ready
			A.forget(me)
		end
		return wait1(...)
	end
	me:SetAttribute("FormTier", 4)
	A.ready(me)
	wait(env, 3)
	beat.Wait, A.BUDGET = wait1, nil
	check(early and A.of(me) == nil and half.kit.folder.Parent == nil and half.kit.dead == true and n < 27, "gone while they were still being made: nothing is left behind", tostring(early) .. " " .. n .. " " .. word(env.warnings))
	-- 6
	if meshes then
		A.KEEP = 120
		env.errors, env.warnings = {}, {}
		for id = 2, 4 do
			local p = env.person(id, V(60 + id * 20, 3, 0))
			p:SetAttribute("UpForm", 4)
			p:SetAttribute("ArchLit", "100000")
			env.FormFx.see(p)
		end
		wait(env, 14)
		-- (which of the three go without is a matter of who came into view first)
		local has, with, without = 0, 2, 4
		for id = 2, 4 do
			local o = A.of(env.people[id])
			if o and o.ready then
				has += 1
				with = id
			else
				without = id
			end
		end
		check(has == (if TIER == "low" then 1 else 2), "other people's: no more than " .. (if TIER == "low" then "one" else "two"), has)
		local before = #env.workspace:GetDescendants()
		local ok = true
		for _, m in MOVES do
			for _, b in m[2] do
				ok = say(env, without, b[2], table.clone(b[3])) and ok
				env.step(1 / 30)
			end
		end
		check(ok and #env.errors == 0 and #env.warnings == 0, "and the next one's moves are drawn out of the game's plain pieces", word(env.errors) .. word(env.warnings))
		check(#env.workspace:GetDescendants() > before, "(they are there)")
		env.people[with]:Destroy()
		wait(env, 0.5)
		check(A.of(env.people[with]) == nil, "somebody who leaves takes theirs along")
	end
end
-- 8
if process.args[2] == nil or process.args[2] == "late" then
	print("== slow, full, and gone wrong, " .. TIER)
	-- (ten pictures a second: a slow computer, and half the work for this test)
	local function wait(env: any, t: number)
		for _ = 1, math.ceil(t * 10) do
			env.step(1 / 10)
		end
	end
	local function coming(env: any, me: any, most: number): (number?, any)
		me:SetAttribute("UpForm", 4)
		env.ArchFx.put(me, 1.2)
		local t = 0
		while t < most do
			env.step(1 / 10)
			t += 1 / 10
			local w = env.ArchFx.of(me)
			if w and w.ready and shown(w) > 20 then
				return t, w
			end
		end
		return nil, env.ArchFx.of(me)
	end
	local env = fresh(true)
	local me = env.people[1]
	local wait0 = (require("./loader").globals.task :: any).wait
	env.options.meshWait = function()
		wait0(0.35) -- (a third of a second for each shape)
	end
	local t, w = coming(env, me, 30)
	check(t and t < 5, "slow, and the form was pressed at once: the wings are there within five seconds", string.format("%s s", tostring(t)))
	check(w and not w.kit.built, "before all the moves' pieces are")
	wait(env, 1)
	check(w and w.seal ~= nil, "and the place answers to them")
	local ok = true
	for _, m in MOVES do
		for _, b in m[2] do
			ok = say(env, 1, b[2], table.clone(b[3])) and ok
			env.step(1 / 20)
		end
	end
	check(ok and #env.errors == 0 and #env.warnings == 0, "every move can be used meanwhile", word(env.errors) .. word(env.warnings))
	wait(env, 40)
	check(w and w.kit and w.kit.built and w.kit.report.standIns == 0, "and then it's all made, out of its own shapes")
	-- it goes wrong in one frame
	local X = w and w.X
	if X then
		X.step = function()
			error("made up")
		end
		env.step(1 / 20)
		check(w.failed and not w.ready, "a mistake in one frame puts them away")
		env.warnings = {}
		wait(env, 20)
		check(w.ready and not w.failed and shown(w) > 20, "and they are back a few seconds later", string.format("ready %s, %d shown", tostring(w.ready), if w.kit then shown(w) else 0))
	end
	-- another film's shape that can't be worked out (THE SYSTEM's, December 2026: no wings in front of it)
	env = fresh(true)
	me = env.people[1]
	env.h.optional("Films/Shapes").add("somebodyElses", function()
		error("no such thing")
	end)
	t, w = coming(env, me, 20)
	check(t and t < 5 and #env.errors == 0 and #env.warnings == 0, "another film's broken shape is no matter of theirs", word(env.errors) .. word(env.warnings))
	-- no room for meshes, for twelve seconds
	env = fresh(true)
	me = env.people[1]
	local full = true
	env.options.meshRoom = function()
		return not full
	end
	t, w = coming(env, me, 30)
	check(t and t < 6, "no memory for meshes: there are wings all the same", string.format("%s s", tostring(t)))
	check(w and w.kit.report.standIns > 5, "(out of plain shapes)", w and w.kit.report.standIns)
	wait(env, 6)
	full = false
	wait(env, 25)
	check(w and w.kit.report.standIns == 0 and shown(w) > 20, "and out of their own as soon as there's room", w and w.kit.report.standIns)
	check(#env.errors == 0, "without one error", word(env.errors))
end
-- ══ 9: nobody is in a form that isn't seen ══ for a crown's and for the Arch Monarch's
if process.args[2] == nil or process.args[2] == "back" then
	for _, tier in { 3, 4 } do
		print("== put back, the form of tier " .. tier)
		local env = fresh(true)
		local me = env.people[1]
		local F = env.FormFx
		me:SetAttribute("Reign", "codex")
		local function dressed(): boolean
			local w = env.ArchFx.of(me)
			return F.out() == 1 and env.h.unwrap(me):FindFirstChild("FormLook") ~= nil and (tier < 4 or (w ~= nil and w.on and w.ready and shown(w) > 20))
		end
		-- its coming goes wrong half way
		local X = env.h.optional("ReignFx").tools().X
		local was = X.gather
		X.gather = function()
			error("made up")
		end
		me:SetAttribute("UpForm", tier)
		F.see(me)
		F.on({ ev = "form", how = "go", player = 1, tier = tier, id2 = "codex", class = "mage", burst = 0.8, radius = 26 })
		X.gather = was
		wait(env, 8)
		check(dressed(), "its coming went wrong: what it looks like is there all the same", F.out())
		-- the body is out of the world for a moment
		local body = env.h.unwrap(me)
		local home = body.Parent
		body.Parent = nil
		wait(env, 0.5)
		body.Parent = home
		wait(env, 8)
		check(dressed(), "the body was out of the world for a moment: it's put back", F.out())
		-- what it wears is taken off it
		local look = body:FindFirstChild("FormLook")
		if look then
			look.Parent = nil
		end
		wait(env, 6)
		check(dressed(), "its pieces were taken off it: they're put back", F.out())
		me:SetAttribute("UpForm", nil)
		F.see(me)
		wait(env, 8)
		local w = env.ArchFx.of(me)
		check(F.out() == 0 and (not w or not w.on), "and when it is over it stays over", F.out())
		check(#env.errors == 0, "without one error", word(env.errors))
	end
end
print(string.format("arch_look_check: %d good, %d FAILED", good, bad))
if bad > 0 then
	process.exit(1)
end
