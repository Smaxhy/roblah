--[[
	WEAPON GRIPS (Hunter/WeaponGrips, Hunter/WeaponModels' wrists and carry joints, the wrist aim
	in client/PlayerAnim, the M1's reach in server/HunterLive, the equip flow), on @lune/roblox:
		lune run tests/weapon_grip_check            (add -- -v for every pose that fails)
	  - every weapon family has a grip entry: a hold, a stance PlayerAnim has, an M1 chain of four
	    blows PlayerAnim can swing, a reach, a carry slot
	  - every weapon is built with a wrist on each arm that holds it (the grip at the arm's end)
	  - two-handed families use both arms: in the stance and through the M1 the left arm's end is
	    on the weapon (within an arm's thickness of its line)
	  - the weapon's tip points away from the body: in the stance and at each blow's start and end
	    no part of the weapon's line goes through the torso, the head or the legs, and the tip is
	    further from the chest than the grip
	  - every family that isn't worn has a carry slot: put away, the weapon sits on the back or the
	    hip, off the body (not through it) and not floating (within a hand's width of it), and
	    drawn again it's back in the hand
	  - the M1 per family lands at the family's reach (just inside lands, just outside misses), a
	    spear's or a lance's line is long and narrow, a mace's arc short and wide; ranged families
	    shoot; healing families heal (and every one of them is a healer's in Hunter/Weapons)
	  - equipping works inside a Gate: the stash swaps with the hand on a life mid-Gate, a loadout
	    saves and comes back, the held model changes at once (and stays put away if it was), and
	    the server blocks a swap only mid-swing
	  - every family has its weapon skills (arts, arts II and three techniques that open with the
	    weapon's level and the rank), each fitted to its reach; they show on the Gear page and go
	    on the skill bar once the weapon has grown to them
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local fs = require("@lune/fs")
local Loader = require("./loader")
local I = roblox.Instance
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

local verbose = table.find(process.args, "-v") ~= nil
local fails = 0
local function check(ok: any, what: string, detail: any?)
	if ok then
		print("  ok    " .. what)
	else
		fails += 1
		print("  FAIL  " .. what .. (if detail ~= nil then ": " .. tostring(detail) else ""))
	end
end
local function first(list: { string }, n: number?): string
	local out = {}
	for i = 1, math.min(#list, n or 6) do
		table.insert(out, list[i])
	end
	return table.concat(out, "; ") .. (if #list > (n or 6) then string.format(" (+%d more)", #list - (n or 6)) else "")
end

local services = {
	RunService = { Heartbeat = { Connect = function() end }, RenderStepped = { Connect = function() end } },
	Workspace = { CurrentCamera = nil },
	Players = { LocalPlayer = { Character = nil }, GetPlayers = function()
		return {}
	end },
	TweenService = {}, Debris = {}, UserInputService = {}, Lighting = {}, CollectionService = {}, SoundService = {}, -- (WeaponFx names them)
	ReplicatedStorage = { FindFirstChild = function()
		return nil
	end },
}
process.env.LIFESIM_PACK = "BitLeveling"
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, Vector2 = roblox.Vector2, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector3 = Vector3,
	CFrame = CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	game = { GetService = function(_, name)
		return services[name] or error("no service " .. name)
	end },
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local Weapons = Loader.require(shared.Hunter.Weapons)
local WeaponModels = Loader.require(shared.Hunter.WeaponModels)
local WeaponGrips = Loader.require(shared.Hunter.WeaponGrips)
local PlayerAnim = Loader.require(client.PlayerAnim)
PlayerAnim.useGrips(WeaponGrips)

-- the first weapon of each family (with -- all, every weapon's grip and carry: sections 2-5 on each)
local everyOne = table.find(process.args, "all") ~= nil
local firstOf = {}
for _, w in Weapons.list do
	if not firstOf[w.family] and not w.unique then
		firstOf[w.family] = w
	end
end
for _, w in Weapons.list do
	firstOf[w.family] = firstOf[w.family] or w
end

local TRY = {}
if everyOne then
	TRY = Weapons.list
else
	for _, fam in Weapons.FAMILY_ORDER do
		table.insert(TRY, firstOf[fam])
	end
end

-- ── 1. every family has a grip entry ──
do
	local bad = {}
	local n = 0
	for fam in Weapons.FAMILIES do
		n += 1
		local g = WeaponGrips.FAMILIES[fam]
		if not g then
			table.insert(bad, fam .. ": no entry")
			continue
		end
		if not table.find(WeaponGrips.HOLDS, g.hold) then
			table.insert(bad, fam .. ": hold " .. tostring(g.hold))
		end
		if not PlayerAnim.STANCES[g.stance] then
			table.insert(bad, fam .. ": stance " .. tostring(g.stance) .. " PlayerAnim hasn't")
		end
		if PlayerAnim.kindOf(fam) ~= g.stance then
			table.insert(bad, fam .. ": PlayerAnim stands it as " .. PlayerAnim.kindOf(fam))
		end
		local chain = PlayerAnim.chainOf(fam)
		if not (PlayerAnim.CHAINS[g.m1] and #chain == 4) then
			table.insert(bad, fam .. ": M1 " .. tostring(g.m1) .. " isn't a chain of four")
		else
			for i, c in chain do
				if not PlayerAnim.SWINGS[c[1]] then
					table.insert(bad, string.format("%s: blow %d (%s) has no swing", fam, i, c[1]))
				end
				local st = PlayerAnim.comboStep("slash", g.stance, i, false, fam)
				if st.style ~= c[1] then
					table.insert(bad, string.format("%s: blow %d is swung as %s", fam, i, st.style))
				end
			end
		end
		if type(g.reach) ~= "number" or g.reach < 5 or g.reach > 16 or type(g.arc) ~= "number" then
			table.insert(bad, fam .. ": reach " .. tostring(g.reach))
		end
		if not table.find(WeaponGrips.CARRIES, g.carry) then
			table.insert(bad, fam .. ": carry " .. tostring(g.carry))
		end
		if g.twoHanded and not (type(g.support) == "number" and g.hold ~= "dual") then
			table.insert(bad, fam .. ": two-handed with no support")
		end
	end
	for fam in WeaponGrips.FAMILIES do
		if not Weapons.FAMILIES[fam] then
			table.insert(bad, fam .. ": a grip for no family")
		end
	end
	check(#bad == 0 and n >= 90, string.format("every weapon family (%d) has a grip entry: a hold, a stance, an M1 chain of four, a reach, a carry slot", n), first(bad))
end

-- ── posing a rig the way PlayerAnim does (C0 = built C0 x offset), every weld carried ──
local function tracker(model: any): any
	local t = { model = model, motors = {}, base = {} }
	for _, m in model:GetDescendants() do
		if m:IsA("Motor6D") and (table.find(PlayerAnim.JOINTS, m.Name) or table.find(PlayerAnim.WRISTS, m.Name)) then
			t.motors[m.Name] = m
			t.base[m.Name] = m.C0
		end
	end
	return t
end
local LIMBS = { "HumanoidRootPart", "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
local ORDER = { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip", "Right Wrist", "Left Wrist", "Right Carry", "Left Carry" }
local function posed(model: any, pose: any)
	local t = tracker(model)
	local c0 = PlayerAnim.offsets(t, pose)
	local limbs = {}
	for _, n in LIMBS do
		limbs[n] = model:FindFirstChild(n)
	end
	local rides = {}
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
		end
	end
	for _, name in ORDER do
		for _, m in model:GetDescendants() do
			if m:IsA("Motor6D") and m.Name == name and m.Part0 and m.Part1 and m.Enabled ~= false then
				m.Part1.CFrame = m.Part0.CFrame * m.C0 * (c0[name] or CFrame.new()) * m.C1:Inverse()
			end
		end
	end
	-- (what hangs or floats, on a joint of its own at the wrist)
	for _, m in model:GetDescendants() do
		if m:IsA("Motor6D") and string.sub(m.Name, -5) == "Float" and m.Part0 and m.Part1 then
			m.Part1.CFrame = m.Part0.CFrame * m.C0 * m.C1:Inverse()
		end
	end
	for _ = 1, 4 do
		for _, r in rides do
			r.child.CFrame = r.host.CFrame * r.rel
		end
	end
end
-- the poses a family fights in: its stance, then each blow of its M1 at its start and its end
-- (as the game shows them: PlayerAnim.stancePose and blowPose)
local function fightPoses(fam: string): { any }
	local out = { { "stance", PlayerAnim.stancePose(fam) } }
	for step = 1, 4 do
		for _, phase in { "from", "to" } do
			local p, c = PlayerAnim.blowPose(fam, step, phase)
			table.insert(out, { string.format("M1 %d %s %s", step, c.style, phase), p })
		end
	end
	return out
end
-- a point inside a limb's box (shrunk a little: touching isn't going through)
local function inside(part: any, q: any, shrink: number): boolean
	local l = part.CFrame:PointToObjectSpace(q)
	local h = part.Size / 2
	return math.abs(l.X) < h.X - shrink and math.abs(l.Y) < h.Y - shrink and math.abs(l.Z) < h.Z - shrink
end
local BODY = { "Torso", "Head", "Right Leg", "Left Leg" }
-- the weapon's line on one wrist, in the world: from just past the grip to its tip
local function lineOf(wrist: any): ({ any }, any?, any?)
	local axis, tip = wrist:GetAttribute("GripAxis"), wrist:GetAttribute("GripTip")
	if typeof(axis) ~= "Vector3" or type(tip) ~= "number" then
		return {}, nil, nil
	end
	local pts = {}
	local s = 0.45
	while s <= tip do
		table.insert(pts, wrist.CFrame:PointToWorldSpace(axis * s))
		s += 0.2
	end
	return pts, wrist.CFrame.Position, wrist.CFrame:PointToWorldSpace(axis * tip)
end
local function wristsOf(model: any): { any }
	local out = {}
	for _, side in { "Right", "Left" } do
		local w = model:FindFirstChild("WeaponWrist" .. side)
		if w then
			table.insert(out, w)
		end
	end
	return out
end
-- a piece welded to this wrist, or to what hangs or floats at it
local function on(host: any, wr: any): boolean
	if host == nil or host == wr then
		return host ~= nil
	end
	local j = host:FindFirstChildOfClass("Motor6D")
	return j ~= nil and string.sub(j.Name, -5) == "Float" and j.Part0 == wr
end
local function build(id: string): any
	local rig = R6Rig.build({}, { name = "Grip", weapon = { base = id, stars = 1 } })
	rig.Parent = I.new("Folder")
	return rig
end

-- ── 2-4. wrists, both arms on a two-hander, the tip away from the body ──
do
	local noWrist, oneArm, through, inward = {}, {}, {}, {}
	local twoHanded = 0
	for _, w in TRY do
		local fam = w.family
		local g = WeaponGrips.of(fam)
		local rig = build(w.id)
		local wrists = wristsOf(rig)
		local hands = WeaponGrips.hands(fam)
		if g.hold ~= "fist" and #wrists == 0 then
			table.insert(noWrist, fam)
		end
		for _, wr in wrists do
			local arm = WeaponModels.armOf(wr) or (WeaponModels.handJoint(wr) and WeaponModels.handJoint(wr).Part0)
			local j = WeaponModels.handJoint(wr)
			if not (j and j.C0.Position.Y < -0.9 and arm and string.find(arm.Name, "Arm")) then
				table.insert(noWrist, fam .. " (" .. wr.Name .. " not at the arm's end)")
			end
		end
		if g.twoHanded then
			twoHanded += 1
		end
		for _, pp in fightPoses(fam) do
			local label, pose = pp[1], pp[2]
			posed(rig, pose)
			-- (both arms: the left arm's end on the right hand's weapon)
			if g.twoHanded and not string.find(label, "from") then
				local wr = rig:FindFirstChild("WeaponWristRight")
				local left = rig:FindFirstChild("Left Arm")
				if wr and left then
					local endAt = left.CFrame:PointToWorldSpace(Vector3.new(0, -1, 0))
					local axis = wr:GetAttribute("GripAxis") :: any
					local tip = wr:GetAttribute("GripTip") :: any
					local tail = wr:GetAttribute("GripTail") :: any
					local o = wr.CFrame.Position
					local dir = wr.CFrame:VectorToWorldSpace(axis)
					local along = math.clamp((endAt - o):Dot(dir), -tail - 0.3, tip)
					local gap = (endAt - (o + dir * along)).Magnitude
					if gap > 0.75 then
						table.insert(oneArm, string.format("%s %s (%.2f off)", w.id, label, gap))
					end
				end
			end
			-- (the line: never through the body; the tip further from the chest than the grip)
			if not g.aim then
				continue
			end
			local torso = rig:FindFirstChild("Torso")
			for _, wr in wristsOf(rig) do
				if wr:GetAttribute("GripAims") == false then
					continue
				end
				local pts, grip, tip = lineOf(wr)
				for _, q in pts do
					for _, name in BODY do
						local part = rig:FindFirstChild(name)
						if part and inside(part, q, 0.08) then
							table.insert(through, string.format("%s %s %s: %s", w.id, label, wr.Name, name))
							break
						end
					end
					if through[#through] and string.find(through[#through], fam .. " " .. label, 1, true) then
						break
					end
				end
				if grip and tip and torso then
					local chest = torso.CFrame.Position
					if (tip - chest).Magnitude < (grip - chest).Magnitude - 0.05 then
						table.insert(inward, string.format("%s %s %s (tip %.2f, grip %.2f from the chest)", w.id, label, wr.Name, (tip - chest).Magnitude, (grip - chest).Magnitude))
					end
				end
			end
		end
		rig.Parent:Destroy()
	end
	if verbose then
		for _, l in { oneArm, through, inward } do
			for _, s in l do
				print("        " .. s)
			end
		end
	end
	check(#noWrist == 0, "every held weapon gets a wrist at the end of each arm that holds it (R6 has no hands)", first(noWrist))
	check(#oneArm == 0 and (twoHanded >= 10), string.format("two-handed families (%d) use both arms: the left hand is on the weapon in the stance and every blow", twoHanded), first(oneArm))
	check(#through == 0, "no weapon goes through the torso, the head or the legs in its stance or any M1 blow", first(through))
	check(#inward == 0, "the tip points away from the body (further from the chest than the grip) in the stance and every blow", first(inward))
end

-- ── 5. put away: on the back or the hip, off the body, not floating; drawn: back in hand ──
do
	local noSlot, clip, floating, notBack = {}, {}, {}, {}
	for _, w in TRY do
		local fam = w.family
		local g = WeaponGrips.of(fam)
		if g.carry == "worn" then
			continue
		end
		local rig = build(w.id)
		local wrists = wristsOf(rig)
		local held = {}
		for _, wr in wrists do
			held[wr] = wr.CFrame
			if not (wr:FindFirstChild(wr:GetAttribute("WeaponWrist") .. " Carry")) then
				table.insert(noSlot, fam .. " " .. wr.Name)
			end
		end
		if not WeaponModels.sheathe(rig, true) then
			table.insert(noSlot, fam)
		end
		posed(rig, PlayerAnim.blank())
		if rig:GetAttribute("Sheathed") ~= true then
			table.insert(noSlot, fam .. " (not marked put away)")
		end
		for _, wr in wrists do
			-- (through the body: any corner of any of its pieces inside the torso, the head or a leg)
			for _, piece in rig:GetChildren() do
				local wc = piece:IsA("BasePart") and piece:FindFirstChildOfClass("WeldConstraint")
				-- (a ring or motes that turn round it aren't laid on the body)
				local fl = wc and wc.Part0 and wc.Part0:FindFirstChildOfClass("Motor6D")
				local about = fl and (string.find(fl.Name, "Ring") or string.find(fl.Name, "Shards") or string.find(fl.Name, "Halo"))
				if wc and on(wc.Part0, wr) and not about and piece.Transparency < 1 then
					local h = piece.Size / 2
					for _, sx in { -1, 1 } do
						for _, sy in { -1, 1 } do
							for _, sz in { -1, 1 } do
								local q = piece.CFrame:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz) * 0.9)
								for _, name in BODY do
									local part = rig:FindFirstChild(name)
									if part and inside(part, q, 0.06) then
										table.insert(clip, string.format("%s %s %s: %s", w.id, wr.Name, piece.Name, name))
									end
								end
							end
						end
					end
				end
			end
			-- (not floating: some part of it within 0.4 of the torso, the head, a leg, or what it lies
			-- over there: a quiver on the back)
			local surfaces = { rig:FindFirstChild("Torso"), rig:FindFirstChild("Head"), rig:FindFirstChild("Right Leg"), rig:FindFirstChild("Left Leg") }
			for _, piece in rig:GetChildren() do
				local wc = piece:IsA("BasePart") and piece:GetAttribute("WeaponPiece") and piece:FindFirstChildOfClass("WeldConstraint")
				-- (the left of a crossed pair lies over the right)
				if wc and (wc.Part0 == rig:FindFirstChild("Torso") or (wr.Name == "WeaponWristLeft" and wc.Part0 == rig:FindFirstChild("WeaponWristRight") and WeaponGrips.of(fam).hold == "dual")) then
					table.insert(surfaces, piece)
				end
			end
			local near = math.huge
			for _, piece in rig:GetChildren() do
				local wc = piece:IsA("BasePart") and piece:FindFirstChildOfClass("WeldConstraint")
				if wc and on(wc.Part0, wr) then
					local h = piece.Size / 2
					for _, sx in { -1, 1 } do
						for _, sy in { -1, 1 } do
							for _, sz in { -1, 1 } do
								local q = piece.CFrame:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz))
								for _, part in surfaces do
									local l = part.CFrame:PointToObjectSpace(q)
									local b = part.Size / 2
									near = math.min(near, Vector3.new(math.max(0, math.abs(l.X) - b.X), math.max(0, math.abs(l.Y) - b.Y), math.max(0, math.abs(l.Z) - b.Z)).Magnitude)
								end
							end
						end
					end
				end
			end
			if near > 0.4 then
				table.insert(floating, string.format("%s %s (%.2f off)", w.id, wr.Name, near))
			end
		end
		WeaponModels.sheathe(rig, false)
		for wr, cf in held do
			if (wr.CFrame.Position - cf.Position).Magnitude > 0.05 or rig:GetAttribute("Sheathed") ~= false then
				table.insert(notBack, fam)
			end
		end
		rig.Parent:Destroy()
	end
	if verbose then
		for _, l in { clip, floating } do
			for _, s in l do
				print("        " .. s)
			end
		end
	end
	check(#noSlot == 0, "every weapon that isn't worn has a carry slot (WeaponGrips.CARRY) and puts away onto it", first(noSlot))
	check(#clip == 0, "put away, no weapon goes through the body", first(clip))
	check(#floating == 0, "put away, every weapon sits on the body (within 0.4 of it), not floating", first(floating))
	check(#notBack == 0, "drawn again, every weapon is back in the hand where it was", first(notBack))
	-- (the server: calm a while in the city, the weapon goes to its slot; a blow brings it back)
	local live = fs.readFile("src/server/HunterLive/init.luau")
	local calm = {}
	for _, needle in { "local CALM_SHEATHE, CALM_CLEAR =", "< CALM_CLEAR then", "now - calm >= CALM_SHEATHE", "pcall(WeaponModels.sheathe, ch, true)", "WeaponModels.sheathe(ch,false)" } do
		if not string.find(live, needle, 1, true) then
			table.insert(calm, "server/HunterLive lacks " .. needle)
		end
	end
	check(#calm == 0, "out of the fight in the city a while, the weapon is put away by itself; a blow or DRAW brings it back", first(calm))
end

-- ── 6. the M1 per family: its reach, its arc, its line; shooting; healing ──
do
	local bad = {}
	local look = Vector3.new(0, 0, -1)
	for fam in Weapons.FAMILIES do
		local reach, arc, width = WeaponGrips.hitbox(fam, false)
		local size = 1
		-- (just inside its reach, straight ahead: it lands; just outside: it doesn't)
		if not WeaponGrips.inReach(fam, false, Vector3.new(0, 0, -(reach + 2 * size - 0.4)), look, size) then
			table.insert(bad, fam .. " misses at its own reach")
		end
		if WeaponGrips.inReach(fam, false, Vector3.new(0, 0, -(reach + 2 * size + 0.4)), look, size) then
			table.insert(bad, fam .. " lands past its reach")
		end
		-- (behind, at arm's length: only an all-round blow)
		if arc > -0.9 and WeaponGrips.inReach(fam, false, Vector3.new(0, 0, 5), look, size) then
			table.insert(bad, fam .. " lands behind")
		end
		-- (a heavy blow reaches further)
		if (WeaponGrips.hitbox(fam, true)) <= reach then
			table.insert(bad, fam .. "'s heavy blow doesn't reach further")
		end
		local g = WeaponGrips.of(fam)
		if g.ranged and not (g.range and g.range >= 40) then
			table.insert(bad, fam .. " shoots with no range")
		end
		local _ = width
	end
	-- (a spear's line: long, narrow; a mace: short, wide)
	local spear = { WeaponGrips.hitbox("spear") }
	local lance = { WeaponGrips.hitbox("lance") }
	local mace = { WeaponGrips.hitbox("mace") }
	local sword = { WeaponGrips.hitbox("sword") }
	if not (spear[1] > sword[1] + 2 and lance[1] > sword[1] + 2 and spear[2] > sword[2] and spear[3]) then
		table.insert(bad, "a spear or a lance isn't long and narrow")
	end
	if not (mace[1] < sword[1] and mace[2] < sword[2]) then
		table.insert(bad, "a mace isn't short and wide")
	end
	if not WeaponGrips.inReach("spear", false, Vector3.new(1.8, 0, -11), look, 1) then
		table.insert(bad, "a spear's line misses a foe just off it, far ahead")
	end
	if WeaponGrips.inReach("spear", false, Vector3.new(6, 0, -4), look, 1) then
		table.insert(bad, "a spear's thrust lands on a foe out to the side")
	end
	if not WeaponGrips.inReach("mace", false, Vector3.new(6, 0, -1), look, 1) then
		table.insert(bad, "a mace's swing misses a foe beside it")
	end
	-- (the mages shoot, the archers shoot)
	for _, fam in { "staff", "wand", "orb", "tome", "codex", "crystal", "bow", "longbow", "crossbow", "arbalest", "rod", "scepter" } do
		if not WeaponGrips.of(fam).ranged then
			table.insert(bad, fam .. " doesn't shoot")
		end
	end
	-- (the server swings with these: its M1 asks WeaponGrips for the reach, the shots and the heal)
	local src = fs.readFile("src/server/HunterLive/init.luau")
	for _, needle in { "WeaponGrips.inReach(gripFamily", "grip.ranged", "WeaponGrips.healShare(" } do
		if not string.find(src, needle, 1, true) then
			table.insert(bad, "server/HunterLive's M1 doesn't use " .. needle)
		end
	end
	if string.find(src, "if mends and hitAny then", 1, true) then
		table.insert(bad, "a healing weapon still heals only when the blow lands")
	end
	check(#bad == 0, "the M1 of every family lands at its reach and not past it; spears and lances long and narrow, maces short and wide; mages and archers shoot", first(bad))
end
-- ── 6b. where a shot starts: measured on the drawn bow, the raised staff, as it is loosed ──
do
	local WeaponFx = Loader.require(client.WeaponFx)
	local bad, shots = {}, 0
	for _, w in TRY do
		local fam = w.family
		if not WeaponGrips.of(fam).ranged then
			continue
		end
		local rig = build(w.id)
		posed(rig, (PlayerAnim.blowPose(fam, 1, "to")))
		-- (everything the hands carry, along the welds and joints from the wrists)
		local held: { any } = wristsOf(rig)
		local function has(x: any): boolean
			for _, h in held do
				if h == x then
					return true
				end
			end
			return false
		end
		local joints = {}
		for _, d in rig:GetDescendants() do
			if (d:IsA("WeldConstraint") or d:IsA("JointInstance")) and d.Part0 and d.Part1 then
				table.insert(joints, { d.Part0, d.Part1 })
			end
		end
		for _ = 1, 4 do
			for _, j in joints do
				local x, y = has(j[1]), has(j[2])
				local new = if x and not y then j[2] elseif y and not x then j[1] else nil
				if new and not table.find(LIMBS, new.Name) then
					table.insert(held, new)
				end
			end
		end
		local nearest = math.huge
		local chest = (rig:FindFirstChild("Torso") :: any).CFrame.Position
		local at = WeaponFx.shotFrom(rig, chest)
		shots += 1
		if not at then
			table.insert(bad, fam .. ": no start found (" .. w.id .. ")")
		else
			for _, d in held do
				local l = d.CFrame:PointToObjectSpace(at)
				local o = Vector3.new(math.max(0, math.abs(l.X) - d.Size.X / 2), math.max(0, math.abs(l.Y) - d.Size.Y / 2), math.max(0, math.abs(l.Z) - d.Size.Z / 2))
				nearest = math.min(nearest, o.Magnitude)
			end
			local out = (at - chest).Magnitude
			-- (a bow's arrow stands out ahead of it: its point is the start)
			if nearest > (if WeaponGrips.of(fam).hold == "bow" then 1.7 else 0.8) then
				table.insert(bad, string.format("%s: starts %.1f off the weapon", fam, nearest))
			end
			if out < 1.2 then
				table.insert(bad, string.format("%s: starts in the chest (%.1f)", fam, out))
			end
			if verbose then
				print(string.format("        %-12s %.2f from the weapon, %.1f from the chest", fam, nearest, out))
			end
			-- (put away, the word of the server is all there is)
			rig:SetAttribute("Sheathed", true)
			if WeaponFx.shotFrom(rig, chest) then
				table.insert(bad, fam .. ": shoots from a weapon that is put away")
			end
		end
		rig:Destroy()
	end
	check(#bad == 0 and shots >= 12, string.format("a shot starts on the weapon as it is loosed, never in the chest (%d families)", shots), first(bad))
end
do
	local bad = {}
	local heals = 0
	for fam, def in Weapons.FAMILIES do
		local g = WeaponGrips.of(fam)
		if def.fx == "heal" and not g.heal then
			table.insert(bad, fam .. " is a healer's weapon that doesn't heal")
		end
		if g.heal then
			heals += 1
			local chain = PlayerAnim.chainOf(fam)
			if #chain ~= 4 then
				table.insert(bad, fam .. " has no chain")
			end
		end
	end
	-- (every blow mends a little, more when it lands, most on the chain's last; a Healer's more)
	local miss, land, fin, healer = WeaponGrips.healShare(false, false), WeaponGrips.healShare(false, true), WeaponGrips.healShare(true, true), WeaponGrips.healShare(false, true, 1.15)
	if not (miss > 0 and land > miss and fin > land and healer > land) then
		table.insert(bad, string.format("heal shares %.3f %.3f %.3f %.3f", miss, land, fin, healer))
	end
	if not (WeaponGrips.HEAL_RADIUS >= 12) then
		table.insert(bad, "the heal doesn't reach the party")
	end
	-- (the heal chain bonks, mends and bonks: a healing pose in it)
	local hasHeal = false
	for _, c in PlayerAnim.CHAINS.heal do
		hasHeal = hasHeal or c[1] == "heal"
	end
	if not hasHeal then
		table.insert(bad, "the healing chain has no mending blow")
	end
	check(#bad == 0 and heals >= 12, string.format("healing weapons (%d families) heal you and the Hunters near you on every M1, plus a light bonk", heals), first(bad))
end

-- ── 7. equipping inside a Gate ──
do
	local bad = {}
	local Engine = Loader.require(shared.Engine)
	local pack = Loader.pack(shared)
	local sim = Engine.new(pack)
	local life = sim:newLife({ seed = 4242, birthEra = "first_gen" })
	life.age = 20
	local a, b = Weapons.gearId("assoc_longsword", 1, false), Weapons.gearId("hunter_spear", 2, false)
	sim:giveGear(life, a, {}, true)
	life.stash = life.stash or {}
	table.insert(life.stash, b)
	-- (mid-Gate: a card waiting and the walked Gate's own state don't stop it)
	life.pending = life.pending or { id = "gate_room" }
	local r, err = sim:equipGear(life, b)
	if not (r and life.gear.weapon == b and table.find(life.stash, a)) then
		table.insert(bad, "the spear doesn't go in the hand mid-Gate: " .. tostring(err))
	end
	local saved = sim:saveLoadout(life, 1)
	local r2 = sim:equipGear(life, a)
	local back = sim:useLoadout(life, 1)
	if not (saved and r2 and back and life.gear.weapon == b) then
		table.insert(bad, "a saved loadout doesn't come back")
	end
	local view = sim:loadoutsView(life)
	if not (#view == 3 and view[1].pieces >= 1 and view[1].worn and view[2].pieces == 0) then
		table.insert(bad, "the loadouts view isn't three sets with the first one worn")
	end
	if sim:useLoadout(life, 2) ~= nil then
		table.insert(bad, "an empty loadout puts something on")
	end
	-- (the held model changes at once, and stays put away if it was)
	local rig = build("assoc_longsword")
	WeaponModels.sheathe(rig, true)
	WeaponModels.attach(rig, "hunter_spear", 2, false)
	WeaponModels.sheathe(rig, true)
	local wr = rig:FindFirstChild("WeaponWristRight")
	local carry = wr and wr:FindFirstChild("Right Carry")
	if not (rig:GetAttribute("WeaponBase") == "hunter_spear" and carry and carry.Enabled and #rig:GetChildren() > 0) then
		table.insert(bad, "a new weapon doesn't replace the old one on the body")
	end
	local count = 0
	for _, d in rig:GetChildren() do
		if d:GetAttribute("WeaponWrist") then
			count += 1
		end
	end
	if count ~= 1 then
		table.insert(bad, string.format("%d wrists after a swap", count))
	end
	rig.Parent:Destroy()
	-- (the server: a swap is blocked only in the middle of a blow, and the hand updates at once)
	local server = fs.readFile("src/server/init.luau")
	local live = fs.readFile("src/server/HunterLive/init.luau")
	if not (string.find(server, "Finish your swing first.", 1, true) and string.find(server, "gearChanged(player, session, lifeAction", 1, true)) then
		table.insert(bad, "the server doesn't refresh the hand after a swap, or doesn't block it mid-swing")
	end
	if not string.find(live, "midSwing = midSwing", 1, true) then
		table.insert(bad, "server/HunterLive doesn't say when a blow is mid-swing")
	end
	if string.find(live, "string.split(key,\"|\")[1] or (walking[player] and walking[player].sheathed) then return end", 1, true) then
		table.insert(bad, "a weapon swapped while put away doesn't show")
	end
	check(#bad == 0, "equipping works inside a Gate (between blows), a loadout saves and comes back, and the model on the body changes at once", first(bad))
end

-- ── 8. the bag and the equipment open the one Gear page ──
do
	local bad = {}
	local hl = fs.readFile("src/client/HunterLive.luau")
	local app = fs.readFile("src/client/App.luau")
	local _, n = string.gsub(hl, "if HunterLive.openGear then HunterLive.openGear%(%)", "")
	if n < 2 then
		table.insert(bad, "the dock's INVENTORY or the B key doesn't open the Gear page")
	end
	-- (the Skyline build took the Hunter hub away: MORE's Gear row opens the one Gear page)
	if not string.find(fs.readFile("src/client/UI/SidePanel.luau"), 'id = "gear", name = "Gear"', 1, true) then
		table.insert(bad, "MORE has no Gear row")
	end
	if not (string.find(app, "function actions.saveLoadout", 1, true) and string.find(app, "function actions.useLoadout", 1, true)) then
		table.insert(bad, "no loadout buttons")
	end
	check(#bad == 0, "INVENTORY, the B key, a Gate's GEAR and MORE's Gear all open the same Gear page (with loadouts)", first(bad))
end

-- ── 9. weapon skills: several per family, opened by the weapon's level and the rank ──
do
	local Abilities = Loader.require(shared.Hunter.Abilities)
	local Tech = Loader.require(shared.Hunter.Abilities_Techniques)
	local bad = {}
	local byFam, names = {}, {}
	for _, ab in Abilities.list do
		if ab.family then
			byFam[ab.family] = byFam[ab.family] or { all = 0, tech = {} }
			byFam[ab.family].all += 1
			if string.sub(ab.id, 1, 3) == "wt_" then
				table.insert(byFam[ab.family].tech, ab)
			end
			if names[ab.name] then
				table.insert(bad, "two skills named " .. ab.name)
			end
			names[ab.name] = true
		end
	end
	local nFam, nTech = 0, 0
	for fam, def in Weapons.FAMILIES do
		nFam += 1
		local b = byFam[fam]
		if not b or b.all < 7 or #b.tech ~= 3 then
			table.insert(bad, string.format("%s has %d skills, %d techniques", fam, b and b.all or 0, b and #b.tech or 0))
			continue
		end
		local slots = {}
		for _, ab in b.tech do
			nTech += 1
			slots[ab.slot] = true
			if type(ab.wlevel) ~= "number" or not Abilities.SHAPES[ab.shape] or not ab.element then
				table.insert(bad, ab.id .. " has no weapon level, shape or element")
			end
			-- (gated: with the weapon below its level it's locked and says why; at it, usable)
			local low = { ["@wlvGate"] = true, sk_weapon_mastery = true }
			local high = { ["@wlvGate"] = true, sk_weapon_mastery = true, ["@wlv" .. ab.wlevel] = true }
			if Abilities.usable(ab, def.class, low, 6, fam) then
				table.insert(bad, ab.id .. " opens below its weapon level")
			elseif Abilities.lockReason(ab, def.class, low, 6, nil, fam) ~= "Weapon level " .. ab.wlevel then
				table.insert(bad, ab.id .. " says " .. tostring(Abilities.lockReason(ab, def.class, low, 6, nil, fam)))
			elseif not Abilities.usable(ab, def.class, high, 6, fam) then
				table.insert(bad, ab.id .. " doesn't open at its weapon level")
			elseif Abilities.usable(ab, def.class, high, ab.tier - 2, fam) then
				table.insert(bad, ab.id .. " opens below its rank")
			end
		end
		if not slots.G then
			table.insert(bad, fam .. " has no technique ultimate")
		end
	end
	-- (fitted to the family's reach: a spear's thrust reaches past a mace's blow; a bow's shot its range)
	local function techOf(fam: string, slug: string): any
		return Abilities.byId["wt_" .. fam .. "_" .. slug]
	end
	if Tech.styleOf("spear") ~= "pole" or Tech.styleOf("mace") ~= "heavy" or Tech.styleOf("censer") ~= "heal" or Tech.styleOf("staff") ~= "magic" or Tech.styleOf("bow") ~= "ranged" then
		table.insert(bad, "families are in the wrong fighting style")
	end
	for _, ab in Abilities.list do
		if string.sub(ab.id, 1, 3) == "wt_" and ab.shape == "lance" and Tech.styleOf(ab.family) == "pole" then
			if ab.range < WeaponGrips.of(ab.family).reach * 2 then
				table.insert(bad, ab.id .. " doesn't reach as far as its pole")
			end
		end
	end
	local _ = techOf
	-- (the skill bar takes them once the weapon has grown: a G technique for a sword at Lv 14)
	local has = { ["@wlvGate"] = true, sk_weapon_mastery = true }
	for n = 1, 20 do
		has["@wlv" .. n] = true
	end
	local sw
	for _, ab in byFam.sword.tech do
		if ab.slot == "G" then
			sw = ab
		end
	end
	local bar = sw and Abilities.resolveBar("fighter", { G = sw.id }, has, 6, "sword")
	if not (bar and bar.G == sw.id) then
		table.insert(bad, "a sword's G technique doesn't stay on the skill bar")
	end
	local bar2 = sw and Abilities.resolveBar("fighter", { G = sw.id }, { ["@wlvGate"] = true, sk_weapon_mastery = true }, 6, "sword")
	if bar2 and bar2.G == sw.id then
		table.insert(bad, "a technique sits on the bar before its weapon level")
	end
	-- (the server says the weapon's level in its trait set; the Gear page lists them)
	local live = fs.readFile("src/server/HunterLive/init.luau")
	if not string.find(live, 'set["@wlvGate"]=true', 1, true) then
		table.insert(bad, "the server's trait set doesn't say the weapon's level")
	end
	local ars = fs.readFile("src/client/UI/Arsenal.luau")
	if not (string.find(ars, 'heading(content, "Weapon skills"', 1, true) and string.find(ars, "WeaponCard.skillsOf(held.id)", 1, true)) then
		table.insert(bad, "the Gear page doesn't list the weapon's skills")
	end
	check(#bad == 0, string.format("every family (%d) has 7+ weapon skills, %d techniques open with the weapon's level and the rank, fit its reach, show on the Gear page and go on the skill bar", nFam, nTech), first(bad))
end

print(string.format("\nweapon_grip_check: %d failed", fails))
process.exit(if fails > 0 then 1 else 0)
