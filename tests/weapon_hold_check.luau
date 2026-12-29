--[[
	HOW EVERY WEAPON IS CARRIED while nobody is fighting (client/WeaponHold, client/PlayerAnim's wrist):
		lune run tests/weapon_hold_check            (1/3, 2/3, 3/3: a part of the weapons; -v for each that fails)
	Every weapon of the game on a real body, through the real motions: standing, walking, running, a sprint,
	into a fight and out of it again.
	  - it's in the hand: the fist is on the weapon's own line; what is held up stands on the fist, upright
	  - neither end goes under the floor, also on the way from one to the other
	  - its line doesn't go through the chest or the head, nor stay in a leg
	  - none of it is inside the arm that holds it, past the fist, nor in the other one (the owner: "some
	    weapons when idle are inside the players arm"): standing, walking, running, sprinting, ready to fight
	  - it's carried its own way: a blade low, its tip to the floor ahead, trailing on the run; a greatsword over
	    the shoulder; a spear or a staff upright, its butt on the floor, level on the run; a lance couched
	  - in a fight it comes up into its stance, and goes back after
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
local verbose = table.find(process.args, "-v") ~= nil
local part, of = 1, 1
for _, a in process.args do
	local x, y = string.match(a, "^(%d+)/(%d+)$")
	if x then
		part, of = tonumber(x) :: number, tonumber(y) :: number
	end
end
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
local function inBox(cf: any, half: any, q: any, shrink: number): boolean
	local l = cf:PointToObjectSpace(q)
	return math.abs(l.X) < half.X - shrink and math.abs(l.Y) < half.Y - shrink and math.abs(l.Z) < half.Z - shrink
end
local LIMBS = { Torso = V3.new(1, 1, 0.5), Head = V3.new(0.6, 0.6, 0.6), ["Right Leg"] = V3.new(0.5, 1, 0.5), ["Left Leg"] = V3.new(0.5, 1, 0.5) }

local bad: { [string]: { string } } = { hand = {}, floor = {}, way = {}, body = {}, legs = {}, up = {}, way2 = {}, fight = {}, back = {}, arm = {} }
local n, families = 0, {}
local function say(which: string, w: any, text: string)
	table.insert(bad[which], w.id .. " (" .. w.family .. ") " .. text)
end

-- how much of a held weapon (cubic studs) is in an arm past its fist: `pts` what it is made of, in the wrist's space
local function solidOf(rig: any, wrist: any): { any }
	local pts = {}
	for _, d in rig:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 and d:GetAttribute("GripRel") then
			-- (this hand's own: welded to its wrist, or to what is)
			local mine = false
			for _, j in d:GetDescendants() do
				if (j:IsA("Weld") or j:IsA("WeldConstraint")) and (j.Part0 == wrist or j.Part1 == wrist) then mine = true end
			end
			if not mine then
				for _, j in wrist:GetDescendants() do
					if (j:IsA("Weld") or j:IsA("WeldConstraint")) and (j.Part0 == d or j.Part1 == d) then mine = true end
				end
			end
			if mine then
				local rel, s = d:GetAttribute("GripRel"), d.Size
				local nx, ny, nz = math.clamp(math.ceil(s.X / 0.2), 1, 12), math.clamp(math.ceil(s.Y / 0.2), 1, 14), math.clamp(math.ceil(s.Z / 0.2), 1, 12)
				local v = s.X * s.Y * s.Z / (nx * ny * nz)
				for a = 0, nx - 1 do for b = 0, ny - 1 do for c = 0, nz - 1 do
					table.insert(pts, { rel * V3.new(((a + 0.5) / nx - 0.5) * s.X, ((b + 0.5) / ny - 0.5) * s.Y, ((c + 0.5) / nz - 0.5) * s.Z), v })
				end end end
			end
		end
	end
	return pts
end
local IN_ARM = 0.085 -- (a handle's end, a guard's corner: nobody sees that much; a hammer laid through the arm was 0.2 to 0.4)
local measured = 0

local PHASES = { -- (name, how fast, how long, from when it counts)
	{ "stand", 0, 0.7, 0.55 }, { "walk", 7, 0.7, 0.5 }, { "run", 16, 1.1, 0.7 }, { "sprint", 26, 1.3, 0.9 }, { "stand again", 0, 0.9, 0.75 },
	{ "fight", 0, 0.7, 0.55 }, { "stand after", 0, 0.9, 0.75 },
}
for i, w in Weapons.list do
	if (i % of) + 1 ~= part then
		continue
	end
	local ok, rig = pcall(Lib.R6Rig.build, table.clone(BASE), { name = "P" .. i, weapon = { base = w.id, stars = 1 } })
	if not ok then
		table.insert(bad.hand, w.id .. " isn't built: " .. tostring(rig))
		continue
	end
	n += 1
	families[w.family] = true
	local g = Grips.of(w.family)
	local way = Hold.wayOf(w.family, g, g.stance)
	local root = rig:FindFirstChild("HumanoidRootPart").CFrame
	local wrists = {}
	for _, side in { "Right", "Left" } do
		local part1 = rig:FindFirstChild("WeaponWrist" .. side)
		local arm = rig:FindFirstChild(side .. " Arm")
		if part1 and arm then
			for _, d in rig:GetDescendants() do
				if d:IsA("Motor6D") and d.Name == side .. " Wrist" then
					table.insert(wrists, { side = side, part = part1, motor = d, base = d.C0, pts = solidOf(rig, part1) })
				end
			end
		end
	end
	local said: { [string]: boolean } = {}
	local function once(which: string, key: string, text: string)
		if not said[which .. key] then
			said[which .. key] = true
			say(which, w, text)
		end
	end
	local inLeg: { [string]: number } = {}
	local count: { [string]: number } = {}
	local phase, since = "", 0
	local counts = false
	local act = { play = function(t: any, _: any, run: any)
		for _, ph in PHASES do
			phase, since = ph[1], 0
			t.sim.fwd = ph[2]
			t.combatUntil = if phase == "fight" then 1e9 else 0
			run(ph[4], nil)
			counts = true
			run(ph[3] - ph[4], nil)
			counts = false
		end
	end }
	local good, err = pcall(Lib.play, rig, act, function(_, joints)
		local frames = Lib.frames(joints, rig)
		for _, wr in wrists do
			local p1 = wr.part
			local axis, tip, tail = p1:GetAttribute("GripAxis"), p1:GetAttribute("GripTip") or 0, p1:GetAttribute("GripTail") or 0
			local arm = root:ToObjectSpace(frames[wr.side .. " Arm"])
			local at = arm * wr.motor.C0 * wr.motor.C1:Inverse()
			local d = at:VectorToWorldSpace(axis)
			local a, b = at * (axis * tip), at * (axis * -tail)
			local worn = g.hold == "fist" or (g.hold == "shield" and wr.side == "Left") or way == "arms"
			local held = p1:GetAttribute("GripSit")
			-- (under the floor: also on the way from one to the other)
			if not worn and phase ~= "fight" then
				local low = math.min(a.Y, b.Y) - FLOOR
				if low < -0.3 and not held then
					once("floor", phase, string.format("%s %s: %.1f under the floor", phase, wr.side, -low))
				elseif counts and low < -0.12 and not held then
					once("floor", phase .. "!", string.format("%s %s: stays %.1f under the floor", phase, wr.side, -low))
				end
			end
			if not counts then
				continue
			end
			count[phase] = (count[phase] or 0) + 1
			local fist = arm * V3.new(0, -0.88, 0)
			if not worn and #wr.pts > 0 and count[phase] % 4 == 1 then
				measured += 1
				for _, side in { "Right", "Left" } do
					local m = root:ToObjectSpace(frames[side .. " Arm"]):Inverse() * at
					local vol = 0
					for _, q in wr.pts do
						local l = m * q[1]
						if math.abs(l.X) < 0.47 and math.abs(l.Z) < 0.47 and l.Y < 0.97 and l.Y > (if side == wr.side then -0.42 else -0.6) then
							vol += q[2]
						end
					end
					if vol > IN_ARM then
						once("arm", phase .. side, string.format("%s %s: %.2f of it inside the %s arm", phase, wr.side, vol, string.lower(side)))
					end
				end
			end
			if held then
				-- (it stands on the fist, upright)
				local under = at * held
				local far = (under - arm * V3.new(0, -0.6, 0)).Magnitude
				local u = arm:VectorToWorldSpace(V3.new(0, -1, 0))
				local raised = math.deg(math.acos(math.clamp(-u.Y, -1, 1)))
				if raised > 30 and far > 1.15 and not (phase == "fight" and wr.side == "Left") then
					once("hand", phase, string.format("%s %s: %.1f from the fist", phase, wr.side, far))
				end
				local lean = math.deg(math.acos(math.clamp(at:VectorToWorldSpace(V3.new(0, 1, 0)).Y, -1, 1)))
				if lean > 8 then
					once("up", phase, string.format("%s %s: leans %d", phase, wr.side, lean))
				end
				if (phase == "stand" or phase == "run") and raised < 35 then
					once("way", phase .. wr.side, string.format("%s: the %s arm hangs (%d)", phase, string.lower(wr.side), raised))
				end
			elseif not worn then
				-- (the fist is on its line)
				local s = math.clamp((fist - at.Position):Dot(d), -tail, tip)
				local off = (fist - (at.Position + d * s)).Magnitude
				if off > 0.62 then
					once("hand", phase, string.format("%s %s: %.1f off the fist", phase, wr.side, off))
				end
				-- (its line through the body)
				if phase ~= "fight" and tip + tail > 1.2 then
					for limb, half in LIMBS do
						local cf = root:ToObjectSpace(frames[limb])
						local hits = 0
						local q = -tail
						while q <= tip do
							if math.abs(q) > 0.7 and inBox(cf, half, at.Position + d * q, 0.16) then
								hits += 1
							end
							q += 0.2
						end
						if hits > 1 then
							if limb == "Torso" or limb == "Head" then
								once("body", phase, string.format("%s %s: through the %s", phase, wr.side, string.lower(limb)))
							else
								inLeg[phase] = (inLeg[phase] or 0) + 1
							end
						end
					end
				end
				-- (carried its own way)
				local still, going = phase == "stand" or phase == "stand again" or phase == "stand after", phase == "run" or phase == "sprint"
				local why: string? = nil
				if way == "low" or way == "pair" or way == "shield" then
					if still and not (d.Y < -0.1 and d.Z < 0) then
						why = "isn't low ahead"
					elseif going and d.Z < 0.4 then
						why = "doesn't trail"
					end
				elseif way == "shoulder" then
					if (still or phase == "run") and not (a.Z > (if tip < 3 then -0.3 else 0) and a.Y > 0.9) and tip > 2 then -- (a short one's head lies on it; a wide one stands steeper to clear the arm)
						why = string.format("isn't over the shoulder (tip %.1f up, %.1f behind)", a.Y, a.Z)
					elseif phase == "sprint" and d.Z < 0.4 then
						why = "doesn't trail"
					end
				elseif way == "plant" or way == "phalanx" then
					if still and not (d.Y > 0.93 and math.abs(b.Y - FLOOR) < 0.25) then
						why = string.format("isn't planted (up %.2f, its butt %.1f over the floor)", d.Y, b.Y - FLOOR)
					elseif going and not (d.Z < -0.75 and math.abs(d.Y) < 0.55) then
						why = "isn't level"
					end
				elseif way == "couch" then
					if still and d.Y < 0.9 then
						why = "isn't upright"
					elseif going and d.Z > -0.8 then
						why = "isn't couched"
					end
				elseif way == "bow" and going and d.Y < 0 then
					why = "points down"
				end
				if why then
					once("way", phase .. wr.side, phase .. " " .. wr.side .. ": " .. why)
				end
				if phase == "fight" and wr.side == "Right" and (way == "low" or way == "shoulder") and g.stance ~= "dagger" and d.Y < -0.2 then
					once("fight", phase, string.format("its tip points down in the stance (%.2f)", d.Y))
				end
			end
		end
	end)
	if not good then
		table.insert(bad.hand, w.id .. ": " .. string.sub(tostring(err), 1, 160))
	end
	for ph, k in inLeg do
		if k > (count[ph] or 1) * 0.45 then
			say("legs", w, string.format("%s: in a leg %d of %d", ph, k, count[ph] or 0))
		end
	end
end
local many = 0
for _ in families do
	many += 1
end
local label = if of > 1 then string.format(" (part %d of %d)", part, of) else ""
check(n > 380 / of and #bad.hand == 0, string.format("%d weapons of %d families are in the hand, standing, walking, running, sprinting and in a fight%s", n, many, label), bad.hand)
check(#bad.floor == 0, "neither end of any goes under the floor, nor on the way from one to the other", bad.floor)
check(#bad.body == 0, "none goes through the chest or the head", bad.body)
check(#bad.legs == 0, "none stays in a leg", bad.legs)
check(#bad.arm == 0 and measured > n, string.format("none is inside an arm (%d looks)", measured), bad.arm)
check(#bad.up == 0, "what is held up stays upright", bad.up)
check(#bad.way == 0, "each is carried its own way: low, trailing, over the shoulder, planted, level, couched", bad.way)
check(#bad.fight == 0, "in a fight it comes up into its stance", bad.fight)
if fails > 0 then
	print(string.format("%d FAILED", fails))
	process.exit(1)
end
print("weapon_hold_check: all good")
