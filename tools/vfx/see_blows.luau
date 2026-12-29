--[[
	WHAT A PLAYER SEES OF EVERY BLOW: every weapon family's strings struck with the client's own code from
	the fight's own camera, a line a blow for tools/vfx/see_moves.py (which measures how much of the
	screen each changes, and for how long).
		lune run tools/vfx/see_blows.luau [family,family] [--paths=LLLL,LLLH,H] [--low] | python3 tools/vfx/see_moves.py OUT.json
	A line's id is family/path/blow, "sword/LLLH/4" the right click that ends left, left, left, right.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local stdio = require("@lune/stdio")
local H = require("./fx_harness")
local V, CF = roblox.Vector3.new, roblox.CFrame

local list, opt = {}, {}
for _, a in process.args do
	if a == "--" then
		continue
	elseif string.sub(a, 1, 2) == "--" then
		opt[string.sub(a, 3)] = true
	else
		table.insert(list, a)
	end
end
local h = H.new({ tier = if opt.low then "low" elseif opt.base then "base" else "high", step = 1 / 60, noImages = not opt.mesh })
local warned = {}
h.onWarn = function(t)
	table.insert(warned, string.sub(t, 1, 200))
end
local shared = h.shared
local Loader = require("../../tests/loader")
local PA = h.optional("PlayerAnim")
local HF = h.optional("HitFeel")
local feel, grips = Loader.require(shared.Hunter.WeaponFeel), Loader.require(shared.Hunter.WeaponGrips)
PA.useGrips(grips)
PA.useFeel(feel)
local Strings = Loader.require(shared.Hunter.ComboStrings)
PA.useStrings(Strings)
local PFX = h.optional("PurposeFx")
PFX.use({ ComboStrings = Strings, WeaponGrips = grips })
local Weapons = Loader.require(shared.Hunter.Weapons)
HF.use({ feel = feel, grips = grips, strings = Strings })
HF.init({ me = 1, root = h.wrap(h.fxRoot) })
HF.wire(PA)
-- (--on-stone, --on-bone ...: what the thing struck is made of)
for k in opt do
	local on = string.match(k, "^on%-(%a+)$")
	if on then
		local B = h.optional("BlowFx")
		local was = B.struck
		B.struck = function(pos, o)
			o.on = on
			return was(pos, o)
		end
	end
end
-- (an effect that fails says so here instead of being swallowed)
for _, ev in { "strike", "contact" } do
	local f = PA.events[ev]
	PA.events[ev] = function(...)
		local ok, err = pcall(f, ...)
		if not ok then
			table.insert(warned, ev .. ": " .. tostring(err))
		end
	end
end
PA.PREDICT = false

-- the rig's parts where its joints put them (as tools/avatar/weapon_poses does)
local LIMBS = { "HumanoidRootPart", "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
local ORDER = { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip", "Right Wrist", "Left Wrist", "Right Carry", "Left Carry" }
local function rigged(model)
	local limbs, rides, motors = {}, {}, {}
	for _, n in LIMBS do
		local p = model:FindFirstChild(n)
		if p then
			limbs[n] = p
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("WeldConstraint") or d:IsA("Weld") then
			local a, b = d.Part0, d.Part1
			if a and b then
				local child, host = b, a
				if limbs[b.Name] == b and limbs[a.Name] ~= a then
					child, host = a, b
				end
				if limbs[child.Name] ~= child then
					table.insert(rides, { child = child, host = host, rel = host.CFrame:Inverse() * child.CFrame })
				end
			end
		elseif d:IsA("Motor6D") then
			motors[d.Name] = motors[d.Name] or {}
			table.insert(motors[d.Name], d)
		end
	end
	return function()
		for _, n in ORDER do
			for _, m in motors[n] or {} do
				if m.Part0 and m.Part1 and m.Enabled ~= false then
					m.Part1.CFrame = m.Part0.CFrame * m.C0 * m.C1:Inverse()
				end
			end
		end
		for _ = 1, 3 do
			for _, r in rides do
				r.child.CFrame = r.host.CFrame * r.rel
			end
			-- (a weapon's floating pieces: Hunter/WeaponKit's "...Float" joints)
			for n, ms in motors do
				if not table.find(ORDER, n) then
					for _, m in ms do
						if m.Part0 and m.Part1 then
							m.Part1.CFrame = m.Part0.CFrame * m.C0 * m.C1:Inverse()
						end
					end
				end
			end
		end
	end
end



local paths, only = { "LLLL", "LLLH", "LH", "H" }, nil
for k in opt do
	local p = string.match(k, "^paths=(.+)$")
	if p then
		paths = string.split(p, ",")
	end
end
if list[1] then
	only = {}
	for _, f in string.split(list[1], ",") do
		only[f] = true
	end
end
-- the plainest weapon of each family
local first, families = {}, {}
for _, w in Weapons.list or {} do
	if not first[w.family] then
		first[w.family] = w
		table.insert(families, w.family)
	end
end
table.sort(families)
local EYE, LOOK = V(0, 10, 20), V(0, 4.5, 6)
local AT = { 0.017, 0.034, 0.05, 0.085, 0.12, 0.2, 0.3, 0.6 }
h.capture = true
for _, family in families do
	if only and not only[family] then
		continue
	end
	local w = first[family]
	for _, path in paths do
		table.clear(PA.tracked) -- (the last one's body is gone)
		h.reset()
		h.bursts = {}
		h.camera.CFrame = h.lookAt(EYE, LOOK)
		local model = h.rig(w.id, V(0, 3, 0), 2)
		h.casterModel = model
		h.player = { Character = model, UserId = 1 }
		local place = rigged(h.unwrap(model))
		local t = PA.attach(model)
		t.sim = { fwd = 0, side = 0, vy = 0, yaw = 0, grounded = true }
		local function run(seconds: number)
			local stop = h.now() + seconds
			while h.now() < stop - 1e-6 do
				local dt = math.min(1 / 60, stop - h.now())
				h.advance(h.now() + dt)
				t.combatUntil = PA.clock() + 5
				PA.step(dt)
				place()
			end
		end
		run(0.6)
		local far = -math.min(grips.hitbox(family, false) - 2.6, 5.5)
		for i = 1, #path do
			local heavy = string.sub(path, i, i) == "H"
			local node = string.sub(path, 1, i)
			local move = Strings.at(family, node, 1, w.id)
			table.clear(warned)
			local scenes = {}
			local function shoot(at: number)
				local d = h.dump("")
				d.frame, d.counts, d.lights, d.tag, d.gems = nil, nil, nil, nil, nil
				d.at = at
				table.insert(scenes, d)
			end
			local began = h.now()
			PA.swing(model, { node = if move then node else nil, combo = if move then move.light elseif heavy then nil else i, heavy = heavy or nil, element = "none" })
			local clip = t.swing.clip
			shoot(-1)
			local hits = move and move.hits or { { clip.hit, 1 } }
			for b, x in hits do
				run(math.max(0.001, x[1] - (h.now() - began)))
				pcall(HF.landed, { node = node, move = move and move.id, beat = b, closing = b == #hits, at = { 0, 3, -4 }, dir = { 0, 0, -1 }, targets = { { 0, 3, far } }, ids = { 7 }, marks = {}, player = 1, family = family, heavy = heavy, combo = i, weight = 1 })
			end
			local landed = h.now()
			for _, at in AT do
				run(math.max(0.001, landed + at - h.now()))
				shoot(at)
			end
			stdio.write(serde.encode("json", {
				id = family .. "/" .. path .. "/" .. i, name = move and move.name or node, class = family, tier = i, rank = 1, slot = if heavy then "H" else "L", shape = "blow", play = (if i == #path then "last" else "blow") .. (if heavy then " heavy" else ""),
				element = "none", kind = "blow", cast = 0, beats = #hits, errors = {}, warned = table.clone(warned), scenes = scenes, bursts = h.bursts,
			}) .. "\n")
		end
	end
end
