--[[
	A STRING AGAINST A REAL FOE, OFFLINE: your rig plays left, left, left, right (or another string) with
	the client's own code, and one of the game's own monsters takes it, drawn at the moments that count:
	each blow landing, then the last one 0.12, 0.3 and 0.7 seconds on.
		lune run tools/vfx/fight_sheet.luau <name> <weapon> <string, e.g. LLLH> <monster> [--before] [--kill] [--boss]
		python3 tools/vfx/render_fx.py <name> [--out=PATH]
	The server's part is acted here: how far the foe goes (HunterLive/Thrown's own numbers; --before: the
	push it had until then) and its "Flung" attribute.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local H = require("./fx_harness")
local V, CF = roblox.Vector3.new, roblox.CFrame

local name, list, opt = nil, {}, {}
for _, a in process.args do
	if a == "--" then
		continue
	elseif string.sub(a, 1, 2) == "--" then
		opt[string.sub(a, 3)] = true
	elseif not name then
		name = a
	else
		table.insert(list, a)
	end
end
name = name or "feel"
local h = H.new({ tier = if opt.low then "low" elseif opt.base then "base" else "high", step = 1 / 60, noImages = opt.noimages })
h.onWarn = function(t)
	print("warn: " .. t)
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
			print(ev .. ": " .. tostring(err))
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


local EYE, AT = V(17, 5.5, -7), V(0, 2.6, -8.5)
local out = { scenes = {}, bursts = {}, texmap = {}, layout = { cols = 8, w = 320, h = 230 } }
h.capture = true
h.meshes = not opt.blocks
local id, path, kind = list[1] or "dragonkin_fang", list[2] or "LLLH", list[3] or "goblin"
local w = Weapons.byId[id]
h.reset()
h.bursts = {}
h.camera.CFrame = h.lookAt(EYE, AT)
local model = h.rig(id, V(0, 3, 0), 2)
h.casterModel = model
h.player = { Character = model, UserId = 1 }
local place = rigged(h.unwrap(model))
-- the foe: built by the server's own builder
local far = math.min(grips.hitbox(w.family, false) - 2.6, 5.5)
local MA = h.optional("MonsterAnim")
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Mon = Loader.require(server.HunterLive.Monsters)
local foe = Mon.build(kind)
local live = h.unwrap(h.workspace)
for _, n in { "BitLevelingLive", "LiveNPCs" } do
	local f = roblox.Instance.new("Folder")
	f.Name, f.Parent = n, live
	live = f
end
foe.Parent = live
foe:SetAttribute("MonsterId", 7)
if opt.boss then -- (never thrown: what the last blow shows on it instead)
	foe:SetAttribute("Boss", true)
end
local foeW = h.wrap(foe)
local root = foe.PrimaryPart
local r = MA.rig(foeW)
r.phase, r.seed = 1, 7
MA.tracked[foeW] = r
local floorY = r.hip + root.Size.Y / 2
local z, zv, zv0 = -far, 0, 1
root.CFrame = CF.new(0, floorY, z) * CF.Angles(0, math.pi, 0)
local joints, done = {}, {}
for _, d in foe:GetDescendants() do
	if d:IsA("Motor6D") and d.Part0 and d.Part1 then
		table.insert(joints, d)
	end
end
local welds = {}
for _, d in foe:GetDescendants() do
	if (d:IsA("WeldConstraint") or d:IsA("Weld")) and d.Part0 and d.Part1 then
		table.insert(welds, { d.Part0, d.Part1, d.Part0.CFrame:Inverse() * d.Part1.CFrame })
	end
end
local order, put = {}, { [root] = true }
local function has(p: any): boolean
	for q in put do
		if q == p then
			return true
		end
	end
	return false
end
for _ = 1, 12 do
	for i, j in joints do
		if not done[i] and has(j.Part0) then
			done[i] = true
			put[j.Part1] = true
			table.insert(order, { "m", j })
		end
	end
	for i, x in welds do
		if not done[-i] and has(x[1]) and not has(x[2]) then
			done[-i] = true
			put[x[2]] = true
			table.insert(order, { "w", x[1], x[2], x[3] })
		elseif not done[-i] and has(x[2]) and not has(x[1]) then
			done[-i] = true
			put[x[1]] = true
			table.insert(order, { "w", x[2], x[1], x[3]:Inverse() })
		end
	end
end
local function placeFoe()
	root.CFrame = CF.new(0, floorY, z) * CF.Angles(0, math.pi, 0)
	for _, o in order do
		if o[1] == "m" then
			local j = o[2]
			local tr = (h.wrap(j) :: any).Transform
			j.Part1.CFrame = j.Part0.CFrame * j.C0 * tr * j.C1:Inverse()
		else
			o[3].CFrame = o[2].CFrame * o[4]
		end
	end
end
local t = PA.attach(model)
t.sim = { fwd = 0, side = 0, vy = 0, yaw = 0, grounded = true }
model:SetAttribute("Blocking", false)
local function run(seconds: number)
	local stop = h.now() + seconds
	while h.now() < stop - 1e-6 do
		local dt = math.min(1 / 60, stop - h.now())
		h.advance(h.now() + dt)
		t.combatUntil = PA.clock() + 5
		PA.step(dt)
		place()
		if zv > 0 then
			local step = math.min(zv, dt / 0.26 * zv0)
			z -= step
			zv -= step
		end
		MA.animate(r, dt, h.past + h.now()) -- (the clock its modules read)
		placeFoe()
	end
end
local function shoot(tag: string)
	local d = h.dump(tag)
	d.cam = { { EYE.X, EYE.Y, EYE.Z }, { AT.X, AT.Y, AT.Z } }
	table.insert(out.scenes, d)
	for _, b in h.bursts do
		local c = table.clone(b)
		c.scene = #out.scenes
		table.insert(out.bursts, c)
	end
end
run(0.7)
shoot((if opt.before then "BEFORE" else "NOW") .. (if opt.kill then ", the last blow kills" else ", " .. id .. ", ready"))
local names = { "left", "left", "left", "left" }
for i = 1, #path do
	local last = i == #path
	local node = if last then path else nil
	local move = node and Strings.at(w.family, node, 1, id)
	PA.swing(model, { node = node, combo = if node then nil else i, element = "none" })
	local clip = t.swing.clip
	local began = h.now()
	local hits = move and move.hits or { { clip.hit, 1 } }
	for b, x in hits do
		run(math.max(0.001, x[1] - (h.now() - began)))
		HF.landed({ node = node, move = move and move.id, beat = b, closing = b == #hits, at = { 0, 3, -4 }, dir = { 0, 0, -1 }, targets = { { 0, 3, z } }, ids = { 7 }, marks = { if opt.kill and last then "kill" else "" }, combo = if node then nil else i, hit = true, element = "none", power = 1, player = 1 })
	end
	if last then
		local knock = move.knock or feel.pick(feel.of(w.family).knock, 4, false)
		if opt.boss then
			zv = 0
		elseif opt.before or opt.kill then -- (a dead one isn't thrown by the server: its flight is the client's)
			zv = knock * 0.14
		else
			zv = Loader.require(server.HunterLive.Thrown).distance(knock)
			foeW:SetAttribute("Flung", string.format("1|0|-1|1.05|fly"))
		end
		zv0 = zv
		if opt.kill then
			foe:FindFirstChildOfClass("Humanoid").Health = 0
			foeW:SetAttribute("Health", 0)
		end
	end
	run(if last then 0.034 else 0.11)
	shoot(if last then "right lands" else names[i] .. ", +0.1 s")
	if last then
		run(0.09)
		shoot("+0.12 s")
		run(0.18)
		shoot("+0.3 s")
		run(0.4)
		shoot("+0.7 s")
	else
		run(math.max(0.01, feel.blow(w.family, i, 1).wait - (h.now() - began)))
	end
end
local dir = "tools/vfx/shots"
if not fs.isDir(dir) then
	fs.writeDir(dir)
end
fs.writeFile(dir .. "/" .. name .. "_dump.json", serde.encode("json", out))
print("wrote " .. dir .. "/" .. name .. "_dump.json (" .. #out.scenes .. " scenes)")
