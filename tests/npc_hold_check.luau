--[[
	HOW A HUNTER WHO IS NOT A PLAYER CARRIES AND SWINGS EVERY KIND OF WEAPON (client/NpcArms over
	client/StreetMotion; your own Hunter: tests/weapon_hold_check).
		lune run tests/npc_hold_check            (-v for each that fails)
	One weapon of every family on an NPC's body, through the street's own motion: standing, walking, running,
	a wave with the free hand, blows, a spell, an ultimate; then down, and put away.
	  - it's in the hand, neither end goes under the floor while nobody fights
	  - it's carried its family's way (as a player carries it)
	  - a blow swings the weapon through the air in front of them
	  - down or with the weapon put away, every joint is back to how it was built
	Then the people of the films (client/Actors): the same weapon drawn, in every quiet pose a scene uses,
	walking and running: it's never a stick straight out of a hanging hand.
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
process.env.LIFESIM_PACK = "BitLeveling"
local V3, CF = roblox.Vector3, roblox.CFrame
local Loader = require("./loader")
local Lib = require("./pose_lib")
local shared: any, client: any = Lib.setup()
local Weapons = Loader.require(shared.Hunter.Weapons)
local Grips = Loader.require(shared.Hunter.WeaponGrips)
local Hold = Loader.require(client.WeaponHold)
Lib.Anim.useGrips(Lib.Grips)
Lib.Anim.useFeel(Lib.Feel)
local verbose = table.find(process.args, "-v") ~= nil
local fails = 0
local function check(ok: any, what: string, list: { string }?)
	if ok then
		print("  ok    " .. what)
	else
		fails += 1
		local out = {}
		for i, x in list or {} do
			if verbose or i <= 7 then
				table.insert(out, x)
			end
		end
		print("  FAIL  " .. what .. ": " .. table.concat(out, "; ") .. (if #(list or {}) > #out then ` (+{#(list :: any) - #out} more)` else ""))
	end
end
local BASE = { skin = "light", hair = 0, hairDye = "jet", top = "tee", topColor = "charcoal", bottom = "jeans", bottomColor = "navy", shoes = "sneakers", face = "calm", eyes = "brown" }
local FLOOR = -3
local LIMB = { RootJoint = "Torso", Neck = "Head", ["Right Shoulder"] = "Right Arm", ["Left Shoulder"] = "Left Arm", ["Right Hip"] = "Right Leg", ["Left Hip"] = "Left Leg" }
local bad: { [string]: { string } } = { hand = {}, floor = {}, way = {}, swing = {}, back = {}, fail = {} }
local n, seen = 0, {}
-- { name, speed, seconds, counts from, action?, doing? }
local PHASES = {
	{ "stand", 0, 0.9, 0.7 }, { "walk", 7, 0.8, 0.5 }, { "run", 17, 1.3, 1 }, { "stand again", 0, 1.1, 0.9 },
	{ "strike", 0, 0.7, 0, "strike" }, { "strike 2", 0, 0.7, 0, "strike" }, { "strike 3", 0, 0.7, 0, "strike" }, { "strike 4", 0, 0.8, 0, "strike" },
	{ "spell", 0, 0.8, 0, "spell" }, { "ultimate", 0, 1.2, 0, "ultimate" }, { "calm", 0, 4.6, 4.4 },
}
for _, w in Weapons.list do
	if seen[w.family] then
		continue
	end
	seen[w.family] = true
	n += 1
	local g = Grips.of(w.family)
	local way = Hold.wayOf(w.family, g, g.stance)
	local function say(which: string, text: string)
		table.insert(bad[which], w.id .. " (" .. w.family .. ", " .. way .. ") " .. text)
	end
	local rig = Lib.R6Rig.build(table.clone(BASE), { name = "N" .. n, npc = true, weapon = { base = w.id, stars = 1 } })
	local moved, joints, ms, built = {}, {}, {}, {}
	for _, d in rig:GetDescendants() do
		if d:IsA("Motor6D") then
			ms[d.Name] = d
			built[d.Name] = d.C0
		end
	end
	-- (a joint's Transform isn't kept by Lune: stood in for)
	local function fake(j)
		return setmetatable({}, { __index = function(_, k)
			if k == "Transform" then return moved[j.Name] or CF.new() end
			return j[k]
		end, __newindex = function(_, k, v)
			if k == "Transform" then moved[j.Name] = v else j[k] = v end
		end })
	end
	for name, j in ms do joints[name] = fake(j) end
	local root: any = { Position = V3.zero, CFrame = CF.new(), AssemblyLinearVelocity = V3.zero, Parent = true, FindFirstChild = function(_, k) return joints[k] end }
	local torso = { FindFirstChild = function(_, k) return joints[k] end }
	joints.Neck = setmetatable({ Parent = true }, getmetatable(joints.Neck))
	local action, at, put, down = nil, 0, false, false
	local man: any = { PrimaryPart = root, Name = "Somebody" }
	man.FindFirstChild = function(_, k) return if k == "Torso" then torso elseif k == "HumanoidRootPart" then root else rig:FindFirstChild(k) end
	man.FindFirstChildOfClass = function() return nil end
	man.GetDescendants = function() return rig:GetDescendants() end
	man.GetAttribute = function(_, k)
		return if k == "ActionPose" then action elseif k == "ActionAt" then at elseif k == "Sheathed" then put or nil elseif k == "Down" then down or nil elseif k == "Class" then "fighter" else rig:GetAttribute(k)
	end
	local z, now = 0, 1
	local dt = 1 / 30
	local function step(speed: number): boolean
		now += dt
		Lib.now = now
		z -= speed * dt
		root.Position = V3.new(0, 0, z)
		root.CFrame = CF.new(root.Position)
		local ok, err = pcall(Lib.Street, man, V3.new(0, 0, z), dt, now)
		if not ok then
			say("fail", tostring(err))
		end
		return ok
	end
	local function frames(): any
		local out: any = {}
		local base = CF.new()
		out.Torso = base * ms.RootJoint.C0 * (moved.RootJoint or CF.new()) * ms.RootJoint.C1:Inverse()
		for name, limb in LIMB do
			if limb ~= "Torso" then
				out[limb] = out.Torso * ms[name].C0 * (moved[name] or CF.new()) * ms[name].C1:Inverse()
			end
		end
		return out
	end
	local said = {}
	local fine = true
	for _, ph in PHASES do
		if ph[5] then
			action, at = ph[5], now + dt
		end
		local ahead, travel, last = 0, 0, nil
		for i = 1, math.floor(ph[3] / dt + 0.5) do
			fine = step(ph[2])
			if not fine then break end
			local f = frames()
			for _, side in { "Right", "Left" } do
				local wrist, m = rig:FindFirstChild("WeaponWrist" .. side), ms[side .. " Wrist"]
				if not (wrist and m) then continue end
				local axis, tip, tail = wrist:GetAttribute("GripAxis"), wrist:GetAttribute("GripTip") or 0, wrist:GetAttribute("GripTail") or 0
				local arm = f[side .. " Arm"]
				local here = arm * m.C0 * m.C1:Inverse()
				local d = here:VectorToWorldSpace(axis)
				local a, b = here * (axis * tip), here * (axis * -tail)
				local worn = g.hold == "fist" or (g.hold == "shield" and side == "Left") or way == "arms"
				local held = wrist:GetAttribute("GripSit")
				if ph[5] then
					if last and side == (if g.hold == "bow" then "Left" else "Right") then travel += (a - last).Magnitude end
					if side == (if g.hold == "bow" then "Left" else "Right") then
						last = a
						ahead = math.min(ahead, a.Z, (arm * V3.new(0, -1, 0)).Z)
					end
					continue
				end
				if i * dt < ph[4] or worn then continue end
				local key = ph[1] .. side
				if said[key] then continue end
				local low = math.min(a.Y, b.Y) - FLOOR
				if low < -0.3 and not held then
					said[key] = true
					say("floor", string.format("%s %s: %.1f under the floor", ph[1], side, -low))
				end
				local fist = arm * V3.new(0, -0.88, 0)
				if not held then
					local s = math.clamp((fist - here.Position):Dot(d), -tail, tip)
					local off = (fist - (here.Position + d * s)).Magnitude
					if off > 0.62 then
						said[key] = true
						say("hand", string.format("%s %s: %.1f off the fist", ph[1], side, off))
					end
				end
				local still, going = ph[2] == 0, ph[1] == "run"
				local why = nil
				if way == "low" or way == "pair" or way == "shield" then
					if still and not (d.Y < -0.1 and d.Z < 0) then why = "isn't low ahead" elseif going and d.Z < 0.4 then why = "doesn't trail" end
				elseif way == "shoulder" then
					-- (a short one's head lies on the shoulder; they lean further into a run than you do)
					if tip > 2 and not (a.Z > (if tip < 3 then -0.45 else 0.2) and a.Y > 0.9) then why = string.format("isn't over the shoulder (tip %.1f up, %.1f behind)", a.Y, a.Z) end
				elseif way == "plant" or way == "phalanx" then
					if side == "Right" and still and not (d.Y > 0.9 and math.abs(b.Y - FLOOR) < 0.35) then why = string.format("isn't planted (up %.2f, butt %.1f)", d.Y, b.Y - FLOOR)
					elseif side == "Right" and going and not (d.Z < -0.7) then why = "isn't level ahead" end
				elseif way == "couch" then
					if still and d.Y < 0.85 then why = "isn't upright" elseif going and d.Z > -0.7 then why = "isn't couched" end
				end
				if why then
					said[key] = true
					say("way", ph[1] .. " " .. side .. ": " .. why)
				end
			end
		end
		if not fine then break end
		-- (a bow is aimed, not swung)
		if ph[5] == "strike" and (travel < (if g.hold == "bow" then 0.3 else 1.5) or ahead > -1) then
			say("swing", string.format("%s: the weapon travels %.1f, %.1f ahead at most", ph[1], travel, -ahead))
		end
	end
	-- down, and up again; then the weapon put away: as it was built
	for _, word in { "down", "put away" } do
		if not fine then break end
		down, put = word == "down", word == "put away"
		step(0)
		for name, c in built do
			-- (down, client/Ragdoll lays the weapon in the hand flat on the floor: its wrist turns, and is back after)
			if word == "down" and string.find(name, "Wrist") then continue end
			local j = ms[name].C0
			if (j.Position - c.Position).Magnitude > 0.001 or (j.Rotation:Inverse() * c.Rotation).UpVector.Y < 0.9999 or (j.Rotation:Inverse() * c.Rotation).LookVector.Z > -0.9999 then
				say("back", word .. ": " .. name .. " stays turned")
				break
			end
		end
		down, put = false, false
		step(0)
	end
	rig:Destroy()
end
check(#bad.fail == 0, n .. " families on an NPC: nothing fails", bad.fail)
check(#bad.hand == 0, "the weapon is in the hand", bad.hand)
check(#bad.floor == 0, "neither end goes under the floor", bad.floor)
check(#bad.way == 0, "it is carried its family's way, standing, walking and running", bad.way)
check(#bad.swing == 0, "a blow swings the weapon in front of them", bad.swing)
check(#bad.back == 0, "down, or with the weapon put away, the body is as it was built", bad.back)
-- ── the people of the films ──
do
	local Actors = Lib.actors()
	local world = roblox.Instance.new("Folder")
	local done, m, wrong, broke = {}, 0, {}, {}
	for _, w in Weapons.list do
		if done[w.family] then continue end
		done[w.family] = true
		m += 1
		local g = Grips.of(w.family)
		local way = Hold.wayOf(w.family, g, g.stance)
		local a = Actors.person(world, { name = "Film", look = table.clone(BASE), weapon = { base = w.id, stars = 1 } })
		if not a then
			table.insert(broke, w.id .. ": nobody came")
			continue
		end
		local root, model = a.root, a.model
		local ms = a.anim.motors
		for _, pose in { "stand", "ease", "proud", "relax", "wonder", "back", "walk", "run" } do
			a:place(CF.new())
			if pose == "walk" then a:walk(V3.new(0, 0, -20), 3) elseif pose == "run" then a:walk(V3.new(0, 0, -40), 2.4, { run = true }) else a:pose(pose) end
			local fine, err = pcall(function()
				for _ = 1, 30 do a:step(1 / 30) end
			end)
			if not fine then
				table.insert(broke, w.id .. " " .. pose .. ": " .. tostring(err))
				break
			end
			-- (the root's own space: the feet at -3)
			local torso = ms.RootJoint.C0 * ms.RootJoint.C1:Inverse()
			for _, side in { "Right", "Left" } do
				local wrist, j = model:FindFirstChild("WeaponWrist" .. side), ms[side .. " Wrist"]
				local worn = g.hold == "fist" or (g.hold == "shield" and side == "Left") or way == "arms" or way == "small" or way == "held" or way == "heldpair"
				if not (wrist and j) or worn or wrist:GetAttribute("GripSit") then continue end
				local sh = ms[side .. " Shoulder"]
				local here = torso * sh.C0 * sh.C1:Inverse() * j.C0 * j.C1:Inverse()
				local axis, tip, tail = wrist:GetAttribute("GripAxis"), wrist:GetAttribute("GripTip") or 0, wrist:GetAttribute("GripTail") or 0
				local d = here:VectorToWorldSpace(axis)
				local low = math.min((here * (axis * tip)).Y, (here * (axis * -tail)).Y) - FLOOR
				local why = nil
				if low < -0.35 then
					why = string.format("%.1f under the floor", -low)
				elseif pose ~= "run" and way ~= "rifle" and way ~= "point" and math.abs(d.Y) < 0.3 then
					why = string.format("level like a stick (up %.2f)", d.Y)
				end
				if why then table.insert(wrong, string.format("%s (%s, %s) %s %s: %s", w.id, w.family, way, pose, side, why)) end
			end
		end
		a:destroy()
		local _ = root
	end
	check(#broke == 0, m .. " families in a film: nothing fails", broke)
	check(#wrong == 0, "a drawn weapon is carried its family's way in every quiet pose", wrong)
end
if fails > 0 then
	print(fails .. " FAILED")
	process.exit(1)
end
print("npc_hold_check: every Hunter knows how to hold what they carry.")
