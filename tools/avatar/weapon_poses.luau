--[[
	WEAPON POSES: a Hunter holding each weapon through its fight poses (client/PlayerAnim), seen
	from the side and three-quarters, so a grip that floats off the arm's end, or a spear that
	points at the sky in a thrust, shows before Studio. Builds real rigs (Hunter/R6Rig with the
	weapon), turns the joints the way PlayerAnim does (C0 = built C0 x toC0(pose)) and moves every
	welded piece with its limb.
		lune run tools/avatar/weapon_poses.luau -- [ids,comma,separated] [out.json] [poses] [close]
		node tools/gui_render/shoot.js --dump out.json --png out.png --bg none --no-topbar
	Poses per weapon: rest (arms down), sheathed (put away on the back or the hip), stance, then
	each blow of the family's M1 chain (its start and its end: the strike), and the sprint. The
	wrists are aimed the way the game aims them (PlayerAnim.offsets). [poses] picks poses by their
	first four letters ("rest,shea,stan,M1 1", "HVY " the heavy attack); "close" shows four views
	from nearer, "strip" one a pose, facing right, four to a row.
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("../../tests/loader")
local I = roblox.Instance

Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, Vector2 = roblox.Vector2, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local Weapons = Loader.require(shared.Hunter.Weapons)
local PlayerAnim = Loader.require(client.PlayerAnim)
local WeaponModels = Loader.require(shared.Hunter.WeaponModels)
if PlayerAnim.useGrips then
	PlayerAnim.useGrips(Loader.require(shared.Hunter.WeaponGrips))
	if PlayerAnim.useFeel then
		PlayerAnim.useFeel(Loader.require(shared.Hunter.WeaponFeel))
	end
end

local function num(x: number): number
	if x ~= x or x == math.huge or x == -math.huge then
		return 0
	end
	return math.floor(x * 1000 + 0.5) / 1000
end
local function byte(x: number): number
	return math.clamp(math.floor(x * 255 + 0.5), 0, 255)
end
local function v3(v)
	return { num(v.X), num(v.Y), num(v.Z) }
end
local function cf(c)
	local out = {}
	for _, v in { c:GetComponents() } do
		table.insert(out, math.floor(v * 100000 + 0.5) / 100000)
	end
	return out
end
local function col(c)
	return { byte(c.R), byte(c.G), byte(c.B) }
end
local function udim2(v)
	return { num(v.X.Scale), num(v.X.Offset), num(v.Y.Scale), num(v.Y.Offset) }
end

local args = {}
for _, a in process.args do
	if a ~= "--" then
		table.insert(args, a)
	end
end
local ids = {}
for id in string.gmatch(args[1] or "shortsword,hunter_spear,breach_lance,iron_mace,apprentice_wand", "[^,]+") do
	table.insert(ids, id)
end
local outName = args[2] or "/tmp/weapon_poses.json"

local BASE = { skin = "light", hair = 0, hairDye = "jet", top = "tee", topColor = "charcoal", bottom = "jeans", bottomColor = "navy", shoes = "sneakers", face = "calm", eyes = "brown" }

local KEYS = { "root", "neck", "ra", "la", "rl", "ll" }
local function add(acc: any, pose: any?, w: number, mirror: boolean?)
	if not pose then
		return
	end
	for _, k in KEYS do
		local src = pose[k]
		if mirror and (k == "ra" or k == "la") then
			src = pose[if k == "ra" then "la" else "ra"]
		end
		if src then
			for i = 1, #acc[k] do
				local v = src[i] or 0
				if mirror and ((k == "root" and (i == 2 or i == 3)) or (k == "neck" and i == 2)) then
					v = -v
				end
				acc[k][i] += v * w
			end
		end
	end
end

-- the poses of one weapon: { label, pose, sheathed? }
local function posesOf(w: any): { any }
	local kind = PlayerAnim.kindOf(w.family)
	local fam = Weapons.FAMILIES[w.family]
	local style = (fam and fam.fx) or "slash"
	local out = { { "rest", PlayerAnim.blank() }, { "sheathed", PlayerAnim.blank(), true } }
	local AIM = PlayerAnim.AIM or { stance = {}, swing = {} }
	local aimAt = PlayerAnim.aimAt or function() end
	if PlayerAnim.stancePose then
		table.insert(out, { "stance " .. kind, PlayerAnim.stancePose(w.family) })
		for step = 1, 4 do
			for _, phase in { "from", "to" } do
				local p, c = PlayerAnim.blowPose(w.family, step, phase)
				table.insert(out, { string.format("M1 %d %s %s", step, c.style, phase), p })
			end
		end
		-- (its heavy attack: wound up, as it lands, followed through, letting go)
		for _, phase in { "from", "to", "follow", "recover" } do
			local ok, p = pcall(PlayerAnim.blowPose, w.family, 1, phase, true, w.id)
			if ok then
				table.insert(out, { "HVY " .. phase, p })
			end
		end
	else
		local st = PlayerAnim.blank()
		add(st, PlayerAnim.STANCES[kind], 1)
		aimAt(st, AIM.stance[kind], 1)
		table.insert(out, { "stance " .. kind, st })
		for step = 1, 4 do
			local c = PlayerAnim.comboStep(style, kind, step, false)
			local sw = PlayerAnim.SWINGS[c.style]
			for _, phase in { "from", "to" } do
				local p = PlayerAnim.blank()
				add(p, PlayerAnim.STANCES[kind], 1)
				local which = if c.mirror then (if phase == "from" then "to" else "from") else phase
				add(p, sw[which], c.power or 1, c.mirror)
				aimAt(p, AIM.stance[kind], 1)
				local a = AIM.swing[c.style]
				if a then
					aimAt(p, if which == "from" then a[1] else a[2], 4)
				end
				table.insert(out, { string.format("M1 %d %s %s", step, c.style, phase), p })
			end
		end
	end
	if PlayerAnim.SPRINT then
		local p = PlayerAnim.blank()
		add(p, PlayerAnim.SPRINT.a, 1)
		table.insert(out, { "sprint", p })
	end
	return out
end

-- pose a rig: each joint's Part1 placed from its Part0 (C0 x turn x C1^-1), and every piece
-- welded on a limb carried with it
local function posed(model: any, pose: any)
	local hold = model:GetAttribute("WeaponAim")
	pose.hold = if type(hold) == "number" then hold else nil
	-- (the joints as PlayerAnim finds them: the wrists aimed and the other hand reached on)
	local t = { model = model, motors = {}, base = {} }
	for _, m in model:GetDescendants() do
		if m:IsA("Motor6D") and (table.find(PlayerAnim.JOINTS, m.Name) or table.find(PlayerAnim.WRISTS, m.Name)) then
			t.motors[m.Name] = m
			t.base[m.Name] = m.C0
		end
	end
	local c0 = if PlayerAnim.offsets then PlayerAnim.offsets(t, pose) else PlayerAnim.toC0(pose)
	local limbs = {}
	for _, n in { "HumanoidRootPart", "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg" } do
		local p = model:FindFirstChild(n)
		if p then
			limbs[n] = p
		end
	end
	-- (what each piece rides on, before anything moves)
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
	local order = { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip", "Right Wrist", "Left Wrist", "Right Carry", "Left Carry" }
	for _, name in order do
		for _, m in model:GetDescendants() do
			if m:IsA("Motor6D") and m.Name == name and m.Part0 and m.Part1 and m.Enabled ~= false then
				local off = c0[name] or roblox.CFrame.new()
				m.Part1.CFrame = m.Part0.CFrame * m.C0 * off * m.C1:Inverse()
			end
		end
	end
	-- (pieces on pieces: settle a few times)
	for _ = 1, 4 do
		for _, r in rides do
			r.child.CFrame = r.host.CFrame * r.rel
		end
	end
end

local close = args[4] == "close"
-- ("strip": one view a pose, facing right the way the Raid Kit's sheets do, four to a row: ready,
-- wound up, landing, followed through)
local strip = args[4] == "strip"
local VIEWS = if strip then { { "right", 62 } } elseif close then { { "side", -90 }, { "3/4", -35 }, { "front", 0 }, { "back3/4", 150 } } else { { "side", -90 }, { "3/4", -35 } }
local cw, chh = if strip then 400 elseif close then 220 else 170, if strip then 330 elseif close then 260 else 230
local cells = {}
for _, id in ids do
	local w = Weapons.byId[id]
	if not w then
		print("no weapon " .. id)
		continue
	end
	for _, pp in posesOf(w) do
		-- (a third argument picks poses by their first letters: "rest,stan,M1 1")
		if args[3] and args[3] ~= "" and not string.find(args[3], if strip and string.sub(pp[1], 1, 3) == "HVY" then pp[1] else string.sub(pp[1], 1, 4), 1, true) then
			continue
		end
		table.insert(cells, { label = id .. " · " .. pp[1], weapon = id, pose = pp[2], sheathed = pp[3] })
	end
end
local perRow = if strip then 4 else math.max(1, math.floor(1800 / (cw * #VIEWS + 10)))
local W = perRow * (cw * #VIEWS + 10) + 10
local rows = math.ceil(#cells / perRow)
local H = rows * (chh + 20) + 10
local guiNodes = {}
for i, c in cells do
	local r, k = (i - 1) // perRow, (i - 1) % perRow
	local x0, y0 = 10 + k * (cw * #VIEWS + 10), 10 + r * (chh + 20)
	table.insert(guiNodes, { class = "TextLabel", name = "Label", props = {
		Position = udim2(roblox.UDim2.fromOffset(x0, y0)), Size = udim2(roblox.UDim2.fromOffset(cw * #VIEWS, 16)), BackgroundTransparency = 1,
		Text = c.label, TextSize = 11, TextColor3 = { 210, 210, 220 }, TextXAlignment = "Left",
		FontFace = { family = "rbxasset://fonts/families/GothamSSm.json", weight = "Medium", style = "Normal" },
	} })
	local look = table.clone(BASE)
	local ok, model = pcall(R6Rig.build, look, { name = "Pose", weapon = { base = c.weapon, stars = 1 } })
	if not ok then
		print("FAILED " .. c.label .. ": " .. tostring(model))
		continue
	end
	if c.sheathed and WeaponModels.sheathe then
		WeaponModels.sheathe(model, true)
	end
	posed(model, c.pose)
	for v, view in VIEWS do
		local parts = {}
		local turn = roblox.CFrame.Angles(0, math.rad(view[2]), 0)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 then
				local sm = d:FindFirstChildOfClass("SpecialMesh")
				table.insert(parts, {
					class = d.ClassName, shape = if d:IsA("Part") then d.Shape.Name else "Block",
					mesh = if sm then { type = sm.MeshType.Name, scale = v3(sm.Scale), offset = v3(sm.Offset) } else nil,
					size = v3(d.Size), cframe = cf(turn * d.CFrame), color = col(d.Color), material = d.Material.Name, transparency = num(d.Transparency),
				})
			end
		end
		local target = roblox.Vector3.new(0, 3.2, 0)
		local camCF = roblox.CFrame.new(target + roblox.Vector3.new(0, 0.8, if strip then -17 elseif close then -15 else -22)) * roblox.CFrame.Angles(0, math.pi, 0)
		table.insert(guiNodes, { class = "ViewportFrame", name = "View", props = {
			Position = udim2(roblox.UDim2.fromOffset(x0 + (v - 1) * cw, y0 + 18)), Size = udim2(roblox.UDim2.fromOffset(cw - 4, chh)),
			BackgroundColor3 = { 24, 28, 42 }, BackgroundTransparency = 0, Ambient = { 150, 146, 152 }, LightColor = { 255, 240, 222 }, LightDirection = { 0.45, -0.9, 0.85 },
		}, viewport = { camera = { cframe = cf(camCF), fov = 30 }, parts = parts } })
	end
	model:Destroy()
end
local dump = {
	format = "gui-snapshot/1", state = "weapon_poses", note = table.concat(ids, ","), device = "sheet", screen = { W, H }, inset = 0, defaults = {},
	guis = { { class = "ScreenGui", name = "Sheet", props = {}, children = { { class = "Frame", name = "Back", props = { Size = { 1, 0, 1, 0 }, BackgroundColor3 = { 14, 16, 24 } }, children = guiNodes } } } },
}
fs.writeFile(outName, serde.encode("json", dump, false))
print(string.format("wrote %s: %d cells (%dx%d)", outName, #cells, W, H))
