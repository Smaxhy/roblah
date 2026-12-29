--[[
	A BLOW FROM START TO FINISH, OFFLINE: a real rig swings its real weapon with the client's own code
	(client/PlayerAnim's clips, client/HitFeel's strike and landed, client/WeaponFx, BlowFx,
	SignatureFx), stepped 60 times a second, and is drawn at its key moments: ready, wound up, just
	before it lands, as it lands, a moment after, following through. One row a blow.
		lune run tools/vfx/feel_sheet.luau <name> weapon:blow [weapon:blow ...] [--low] [--base] [--miss] [--crit] [--kill] [--blocks]
		python3 tools/vfx/render_fx.py <name> [--out=PATH]
	blow: a string's end by its path (LH, LLH, LLLH, HH, ^L, ^LL, ^H, D, C, CL, CH), or 1 to 4 (the chain's step) or H (the heavy attack). e.g. shadowglass:H dragonkin_fang:4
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
	elseif not name and not string.find(a, ":") then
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

local EYE, AT = V(11.5, 5.2, 4.6), V(0, 2.7, -3)
local function setCam()
	h.camera.CFrame = h.lookAt(EYE, AT)
end
local out = { scenes = {}, bursts = {}, texmap = {}, layout = { cols = 6, w = 340, h = 270 } }
h.capture = true
h.meshes = not opt.blocks -- (--blocks: the plain blocks that show before the models arrive)
local dummy = nil
for _, spec in list do
	local id, blow = string.match(spec, "^(.-):([%^%w]+)$")
	local w = Weapons.byId[id]
	if not w then
		print("no weapon " .. tostring(id))
		continue
	end
	h.reset()
	h.bursts = {}
	setCam()
	local model = h.rig(id, V(0, 3, 0), 2)
	h.casterModel = model
	h.player = { Character = model, UserId = 1 }
	local real = h.unwrap(model)
	local place = rigged(real)
	-- (what it strikes: a plain grey body)
	local far = math.min(grips.hitbox(w.family, blow == "H") - 2.6, 6)
	if grips.of(w.family).ranged then
		far = 12
	end
	dummy = {}
	for _, b in { { V(2.4, 2.6, 1.3), 3.3 }, { V(1.4, 1.4, 1.4), 5.3 }, { V(0.95, 2, 1), 1, 0.6 }, { V(0.95, 2, 1), 1, -0.6 }, { V(0.8, 2.4, 0.9), 3.3, 1.65 }, { V(0.8, 2.4, 0.9), 3.3, -1.65 } } do
		local p = roblox.Instance.new("Part")
		p.Size = b[1]
		p.CFrame = CF.new(b[3] or 0, b[2], -far)
		p.Color = roblox.Color3.fromRGB(74, 66, 82)
		p.Parent = h.workspace
		table.insert(dummy, p)
	end
	local heavy = blow == "H"
	local node = if heavy or tonumber(blow) then nil else blow
	local move = node and Strings.at(w.family, node, 1, id)
	local step = if heavy or node then nil else tonumber(blow) or 1
	local t = PA.attach(model)
	t.sim = { fwd = 0, side = 0, vy = 0, yaw = 0, grounded = true }
	model:SetAttribute("Blocking", false)
	local function run(seconds: number, each: ((number) -> ())?)
		local stop = h.now() + seconds
		while h.now() < stop - 1e-6 do
			local dt = math.min(1 / 60, stop - h.now())
			h.advance(h.now() + dt)
			t.combatUntil = PA.clock() + 5
			PA.step(dt)
			place()
			if each then
				each(h.now())
			end
		end
	end
	run(0.7)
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
	local label = id .. " " .. (if heavy then (feel.signatureOf(w.family, id)) elseif move then blow .. " " .. (move.name or move.id) .. " (" .. Strings.DOES[move.does].word .. ")" else "blow " .. blow)
	shoot(label .. ": ready")
	PA.swing(model, { node = node, combo = step, heavy = heavy, element = w.element })
	local clip = t.swing.clip
	local began = h.now()
	run(clip.strike)
	shoot("wound up")
	run(math.max(0.017, (clip.hit - clip.strike) * 0.72))
	shoot("coming")
	run(clip.hit - clip.strike - math.max(0.017, (clip.hit - clip.strike) * 0.72) + 0.001)
	local function strikes(beat: number, last: boolean)
		local el = Weapons.elementFor(id) or "none"
		if grips.of(w.family).ranged then
			local Sig = h.optional("SignatureFx")
			local from = h.optional("WeaponFx").muzzleOf(model) or V(0, 3.6, -2)
			if move and not move.near and not move.heal then
				PFX.shot(model, from, V(0, 3.4, -far), { string = move.id, beat = beat, element = el, player = 1 })
			else
				Sig.shot(model, from, V(0, 3.4, -far), { heavy = heavy, element = el, player = 1 })
			end
		end
		HF.landed({ node = node, move = move and move.id, beat = beat, closing = last, at = { 0, 3, -4 }, dir = { 0, 0, -1 }, targets = { { 0, 3, -far } }, ids = { 0 }, marks = { (if opt.crit then "crit" else "") .. (if opt.kill then "kill" else "") }, combo = step, heavy = heavy, hit = true, element = el, power = 1, player = 1 })
		if opt.kill then
			h.CombatFx.kill(V(0, 3, -far), 4, V(0, 0, -1))
		end
	end
	if not opt.miss then
		local hits = move and move.hits or { { clip.hit, 1 } }
		for i, x in hits do
			local wait = x[1] - (h.now() - began)
			if wait > 0.001 then
				run(wait)
			end
			strikes(i, i == #hits)
			if i < #hits and i == 1 then
				run(0.034)
			end
		end
	end
	run(0.034)
	shoot("lands")
	run(0.1)
	shoot("+0.13")
	run(0.2)
	shoot("+0.33")
	PA.release(model)
end
local dir = "tools/vfx/shots"
if not fs.isDir(dir) then
	fs.writeDir(dir)
end
fs.writeFile(dir .. "/" .. name .. "_dump.json", serde.encode("json", out))
print("wrote " .. dir .. "/" .. name .. "_dump.json (" .. #out.scenes .. " scenes)")
