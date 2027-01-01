--[[
	THE SYSTEM'S WEAPON AND THE SIX WINGS AS ONE (client/ArchFx/Arms), offline, all six weapons:
		lune run tests/arch_arms_check [high|low] [meshes|none] [bn_undo]
	  1. the form comes: it comes apart and nothing of it is in the hand; then it is whole, in new colors, six small wings
	  2. the element that was used last is the light of it; each lit element lights its small wing; all six run through it
	  3. a blow leaves its splinters, and they are gone again
	  4. how much it is: parts of its own, yours and somebody else's
	  5. another weapon taken in the middle of it; the same one built anew
	  6. the form ends: every part has the color and material it had, every joint is where it was, nothing is left behind
	  7. with no mesh at all it is the same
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
local function fresh(meshes: boolean, arm: string): any
	local env: any = { errors = {}, warnings = {}, sounds = {}, people = {} }
	local me: any = { Name = "Tester", UserId = 1, DisplayName = "Tester" }
	require("./loader").clear()
	local h = H.new({ tier = if TIER == "low" then "low" else "high", step = 1 / 20, noImages = not meshes, random = true, livePlayer = me, floor = true })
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
	env.has = Sfx.has
	Sfx.play = function(name)
		env.sounds[name] = (env.sounds[name] or 0) + 1
		return true
	end
	function env.person(id: number, at: any, arm: string): any
		local model = h.rig(arm, at, 5)
		model:SetAttribute("Class", "fighter")
		model:SetAttribute("HunterLive", true)
		model:SetAttribute("FormTier", 4)
		local root = h.unwrap(model):FindFirstChild("HumanoidRootPart")
		root.AssemblyLinearVelocity = V(0, 0, 0)
		pcall(function()
			h.unwrap(model):FindFirstChildOfClass("Humanoid").FloorMaterial = roblox.Enum.Material.Slate
		end)
		for _, p in h.unwrap(model):GetDescendants() do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = 0 -- (nothing here knows what it starts as)
			end
		end
		env.people[id] = model
		return model
	end
	me.Character = env.person(1, V(100, 3, 50), arm)
	me.FindFirstChild = function() end
	me.GetAttribute = function() end
	env.FormFx, env.PlayFx, env.ArchFx, env.Arms = h.optional("FormFx"), h.optional("PlayFx"), h.optional("ArchFx"), h.optional("ArchFx/Arms")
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
		env.Arms.step(dt)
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

local IDS = { "bn_last_rule", "bn_shut_door", "bn_no_face", "bn_broken_orbit", "bn_bare_core", "bn_undo" }
if process.args[3] then -- (one of them alone)
	IDS = { process.args[3] }
end
local function count(env: any, name: string): number
	local n = 0
	for _, p in env.workspace:GetDescendants() do
		if p.Name == name then
			n += 1
		end
	end
	return n
end
local function far(a: any, b: any): number
	return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B)
end
for _, meshes in if process.args[2] == "meshes" then { true } elseif process.args[2] == "none" then { false } else { true, false } do
	print(if meshes then "== with meshes, " .. TIER else "== without any mesh")
	for _, id in IDS do
		local env = fresh(meshes, id)
		local ch, Arms, A = env.people[1], env.Arms, env.ArchFx
		local real = env.h.unwrap(ch)
		-- (what it was: the color and material of each part, the place of each joint)
		local was, joints = {}, {}
		for _, p in real:GetDescendants() do
			if p:IsA("BasePart") and string.sub(p.Name, 1, 6) == "Weapon" and string.sub(p.Name, 1, 11) ~= "WeaponPivot" then
				was[p] = { p.Color, p.Material, p.Reflectance }
			elseif p:IsA("Motor6D") and string.sub(p.Name, -5) == "Float" then
				joints[p] = p.C0
			end
		end
		ch:SetAttribute("ArchArm", id)
		ch:SetAttribute("ArchLit", "000000")
		env.FormFx.on({ fx = "reign", ev = "form", how = "armHit", player = 1, at = { 100, 3, 42 }, kind = "ice" }) -- (nothing of it is there yet: nothing happens)
		A.put(ch, 1.2)
		wait(env, 0.6)
		local h = Arms.of(ch)
		if not h then print(table.concat(env.warnings, "\n"), table.concat(env.errors, "\n")) end
		check(h and h.stones and #h.stones.list > 6 and count(env, "ArchStone") > 6, id .. ": it comes apart", h and h.stones and #h.stones.list)
		local held = 0
		for _, p in Arms.drawn(ch) do
			held += 1
		end
		check(held == 0, id .. ": nothing of it is in the hand meanwhile", held)
		wait(env, 2.4)
		check(h and not h.stones and count(env, "ArchStone") == 0 and #Arms.drawn(ch) > 0, id .. ": it is whole again", count(env, "ArchStone"))
		local changed, all = 0, 0
		local same = {}
		for p, w in was do
			all += 1
			if far(p.Color, w[1]) > 0.15 or p.Material ~= w[2] then
				changed += 1
			else
				table.insert(same, p.Name)
			end
		end
		if process.env.SAY then
			print("          the same: " .. table.concat(same, " "))
		end
		check(changed > all * 0.7, string.format("%s: another color (%d of %d parts)", id, changed, all))
		local small = count(env, "ArchFeather")
		check(#h.wings == 6 and small >= 12 and small <= 24, string.format("%s: six small wings, %d parts", id, small), #h.wings)
		-- (each stands out of it, none at the same place)
		local seen, near = {}, 0
		for _, f in h.wings do
			local p = (f.side.rel:Inverse() * f.list[1].j.C0).Position -- (in the weapon's own space)
			for _, q in seen do
				if q[2] == f.side and (p - q[1]).Magnitude < 0.2 then
					near += 1
				end
			end
			table.insert(seen, { p, f.side })
		end
		check(near == 0, id .. ": each of them has a place of its own", near)
		-- the element
		ch:SetAttribute("ArchHue", "fire")
		ch:SetAttribute("ArchLit", "000100")
		wait(env, 1.2)
		local fire = roblox.Color3.fromRGB(255, 128, 40)
		local lit = 0
		for _, e in h.got.parts do
			if e.role == "light" and far(e.p.Color, fire) < 0.35 then
				lit += 1
			end
		end
		check(far(h.hue, fire) < 0.06 and (lit > 0 or not meshes), id .. ": the element that was used is the light of it", lit)
		local on = 0
		for _, f in h.wings do
			if f.list[2].p.Material == roblox.Enum.Material.Neon then
				on += 1
			end
		end
		check(on == 1, id .. ": one small wing is lit", on)
		ch:SetAttribute("ArchLit", "111111")
		wait(env, 0.4)
		local a = h.got.parts[1].p.Color
		local moved = false
		for _ = 1, 30 do
			wait(env, 0.1)
			for _, e in h.got.parts do
				if e.role == "light" then
					e.last = e.last or e.p.Color
					moved = moved or far(e.last, e.p.Color) > 0.25
				end
			end
		end
		check(h.all and moved and a ~= nil, id .. ": with all six lit they run through it")
		-- a blow
		env.FormFx.on({ fx = "reign", ev = "form", how = "armHit", player = 1, at = { 100, 3, 42 }, kind = "ice", last = true })
		wait(env, 0.1)
		check(count(env, "ArchSplinter") >= 4, id .. ": a blow leaves splinters", count(env, "ArchSplinter"))
		wait(env, 0.6)
		check(count(env, "ArchSplinter") == 0, id .. ": and they are gone", count(env, "ArchSplinter"))
		-- a copy of it, five times as big
		local big = Arms.copy(ch)
		check(big and big.n > 3 and big.n <= 46, id .. ": it can be drawn as big as you like", big and big.n)
		if big then
			big.move(roblox.CFrame.new(100, 20, 30), 5, 0)
			big.gone()
		end
		check(count(env, "ArchStone") == 0, id .. ": and that is gone too")
		-- a giant one of its own: on the ground when it is due, and gone to nothing after it
		env.camera(V(100, 12, 74), V(100, 5, 50))
		local at = V(100, 0, 30)
		local function lowest(): (number, number)
			local low, n = 1e9, 0
			for _, p in env.workspace:GetDescendants() do
				if p.Name == "ArchStone" then
					n += 1
					low = math.min(low, p.CFrame.Position.Y)
				end
			end
			return low, n
		end
		check(Arms.giant(ch, { at = at, time = 0.45, scale = 1 }), id .. ": a giant one comes")
		wait(env, 0.2)
		local y0, n0 = lowest()
		wait(env, 0.3)
		local y1 = lowest()
		check(n0 > 3 and (y1 < y0 - 2 or Arms.GIANT[id].loose), id .. ": it comes down", string.format("%.1f to %.1f", y0, y1))
		check(Arms.giant(ch, { at = at, time = 0.45, scale = 0.9 }) == false, id .. ": a smaller one waits until it is done")
		check(Arms.giant(ch, { at = at, time = 1.2, hang = 0.8, scale = 1.4 }), id .. ": a bigger one takes its place")
		wait(env, 0.5)
		check(Arms.aim(ch, V(110, 0, 30), 0.3), id .. ": it hangs over them until it is told where")
		wait(env, 1.4)
		local _, n2 = lowest()
		check(n2 == 0, id .. ": nothing of it is left", n2)
		-- it ends
		A.take(ch)
		ch:SetAttribute("ArchArm", nil)
		wait(env, 1)
		local off, out = 0, 0
		for p, w in was do
			if far(p.Color, w[1]) > 0.01 or p.Material ~= w[2] or math.abs(p.Reflectance - w[3]) > 0.01 then
				off += 1
			end
		end
		for j, c0 in joints do
			if (j.C0.Position - c0.Position).Magnitude > 1e-3 then
				out += 1
			end
		end
		check(off == 0 and out == 0, id .. ": it is stone again, as it was", off .. " colors, " .. out .. " joints")
		check(Arms.of(ch) == nil and count(env, "ArchFeather") == 0, id .. ": nothing is left behind", count(env, "ArchFeather"))
		check(#env.errors == 0 and #env.warnings == 0, id .. ": without an error", env.errors[1] or env.warnings[1])
	end
end
print(string.format("\n%d ok, %d FAILED", good, bad))
process.exit(if bad > 0 then 1 else 0)
