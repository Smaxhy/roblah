--[[
	EVERY DODGE, PICTURED (client/DodgeMoves through client/PlayerAnim): one row a clip, its moments left to right,
	seen from the side (the sideways ones from the front); and how far anything goes under the floor.
		lune run tools/avatar/dodge_sheet.luau -- <clip,names | all | a style> <out.json> [left]
		node tools/gui_render/shoot.js --dump out.json --png out.png --bg none --no-topbar
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local Loader = require("../../tests/loader")
local Lib = require("../../tests/pose_lib")
local V3, CF, UD = roblox.Vector3, roblox.CFrame, roblox.UDim2
local shared: any = Lib.setup()
local Weapons = Loader.require(shared.Hunter.Weapons)

local args = {}
for _, a in process.args do
	if a ~= "--" then
		table.insert(args, a)
	end
end
local Dodges = Lib.Anim.locomotion().dodges()
local CARRIES = { swift = "twinfangs", blade = "katana", heavy = "greatsword", caster = "staff", archer = "bow" }
local FAMILY = { swift = { "dual", "daggers", "dagger" }, blade = { "katana", "longsword", "sword" }, heavy = { "greatsword", "hammer" }, caster = { "staff" }, archer = { "bow", "longbow" } }
local function weaponFor(style: string): string
	for _, fam in FAMILY[style] do
		for _, w in Weapons.list or {} do
			if w.family == fam and (w.grade or 1) >= 3 then
				return w.id
			end
		end
	end
	return CARRIES[style]
end
local ids, seen = {}, {}
for _, style in { "swift", "blade", "heavy", "caster", "archer" } do
	for _, way in { { "fwd", 1, 0 }, { "back", -1, 0 }, { "side", 0, 1 } } do
		for _, kind in { "roll", "dash" } do
			for _, again in { false, true } do
				local c = Dodges.pick(style, kind, way[2], way[3], again)
				local name = ""
				for n, x in Dodges.CLIPS do
					if x == c then
						name = n
					end
				end
				local want = args[1] or "all"
				if not seen[name] and (want == "all" or want == style or table.find(string.split(want, ","), name)) then
					seen[name] = true
					table.insert(ids, { name = name, clip = c, style = style, way = way[1], weapon = weaponFor(style) })
				end
			end
		end
	end
end
local outName = args[2] or "/tmp/dodges.json"
local LEFT = args[3] == "left"
local STEPS = 10
local BASE = { skin = "light", hair = 0, hairDye = "jet", top = "tee", topColor = "charcoal", bottom = "jeans", bottomColor = "navy", shoes = "sneakers", face = "calm", eyes = "brown" }

local function num(x: number): number
	return if x ~= x or math.abs(x) == math.huge then 0 else math.floor(x * 10000 + 0.5) / 10000
end
local function v3(v: any): any
	return { num(v.X), num(v.Y), num(v.Z) }
end
local function cf(c: any): any
	local out = {}
	for _, v in { c:GetComponents() } do
		table.insert(out, num(v))
	end
	return out
end
local function ud(x: number, y: number): any
	local v = UD.fromOffset(x, y)
	return { num(v.X.Scale), num(v.X.Offset), num(v.Y.Scale), num(v.Y.Offset) }
end
local CW, CH = 168, 170
local nodes = {}
local cols = STEPS
for row, it in ids do
	local id = it.weapon
	local w = Weapons.byId[id]
	local ok, rig = pcall(Lib.R6Rig.build, table.clone(BASE), { name = "Hold", weapon = { base = id, stars = 1 } })
	if not (w and ok) then
		print("no weapon " .. id, rig)
		continue
	end
	local root = rig:FindFirstChild("HumanoidRootPart").CFrame
	-- (what each piece rides on: a limb, or a wrist, before anything moves)
	local wrists = {}
	for _, d in rig:GetDescendants() do
		if d:IsA("Motor6D") and (d.Name == "Right Wrist" or d.Name == "Left Wrist") then
			wrists[d.Part1] = d
		end
	end
	local links = {}
	for _, d in rig:GetDescendants() do
		-- (a chain's weight, a lantern: on a pivot of its own, as it was built)
		local pivot = d:IsA("Motor6D") and d.Part1 and d.Part1:GetAttribute("WeaponPivot") ~= nil
		if (d:IsA("WeldConstraint") or d:IsA("Weld") or pivot) and d.Part0 and d.Part1 then
			table.insert(links, { d.Part0, d.Part1 })
		end
	end
	local host: { { any } } = {}
	local known = {}
	for _, n in { "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg" } do
		local p = rig:FindFirstChild(n)
		table.insert(known, { p, n, p.CFrame, p })
	end
	for p, m in wrists do
		table.insert(known, { p, m.Name, p.CFrame, m })
	end
	local k = 1
	local function has(p: any): boolean
		for _, e in known do
			if e[1] == p then
				return true
			end
		end
		return false
	end
	while known[k] do
		local e = known[k]
		k += 1
		table.insert(host, { e[1], e[2], e[3]:ToObjectSpace(e[1].CFrame) })
		for _, l in links do
			local o = if l[1] == e[1] then l[2] elseif l[2] == e[1] then l[1] else nil
			if o and not has(o) then
				table.insert(known, { o, e[2], e[3], e[4] })
			end
		end
	end
	rig:SetAttribute("Class", nil)
	local shots = {}
	local c0 = it.clip
	local frame, started = 0, nil
	local dir = if it.way == "back" then V3.new(0, 0, 1) elseif it.way == "side" then V3.new(if LEFT then -1 else 1, 0, 0) else V3.new(0, 0, -1)
	-- (what is asked for by hand, so each clip is shown whatever would be picked)
	Dodges.pick = function()
		return c0, LEFT and it.way == "side"
	end
	Lib.DT = c0.time / (STEPS - 1)
	Lib.play(rig, { play = function(t: any, _: any, run: any)
		t.combatUntil = 1e9
		run(0.9, nil)
		started = frame
		Lib.Anim.dodge(rig, dir, "roll")
		run(c0.time + Lib.DT, nil)
	end }, function(_, joints)
		frame += 1
		if started and frame > started and frame - started <= STEPS then
			local at: any = Lib.frames(joints, rig)
			for p, m in wrists do
				at[m.Name] = at[string.gsub(m.Name, " Wrist", " Arm")] * m.C0 * m.C1:Inverse()
			end
			shots[frame - started] = at
		end
	end)
	local lowest, lowAt, lowWhat = 99, 0, ""
	for c = 1, STEPS do
		local x0, y0 = 8 + (c - 1) * CW, 8 + (row - 1) * (CH + 18)
		table.insert(nodes, { class = "TextLabel", name = "Label", props = {
			Position = ud(x0, y0), Size = ud(CW * (if c == 1 then 3 else 1), 15), BackgroundTransparency = 1, TextSize = 11, TextColor3 = { 225, 225, 235 }, TextXAlignment = "Left",
			Text = if c == 1 then it.name .. " (" .. it.style .. ", " .. it.way .. ", " .. id .. ")" elseif c > 3 then string.format("%.2f", (c - 1) * Lib.DT) else "",
			FontFace = { family = "rbxasset://fonts/families/GothamSSm.json", weight = "Medium", style = "Normal" },
		} })
		local parts = {}
		local turn = CF.Angles(0, math.rad(if it.way == "side" then 158 else 76), 0) * root:Inverse()
		for _, h in host do
			local d = h[1]
			if d.Transparency < 1 and shots[c] then
				local sm = d:FindFirstChildOfClass("SpecialMesh")
				local col = d.Color
				local world = root:Inverse() * shots[c][h[2]] * h[3]
				-- (limbs only: a blade may graze the floor)
				if d.Name == h[2] then
					for _, sx in { -1, 1 } do
						for _, sy in { -1, 1 } do
							for _, sz in { -1, 1 } do
								local y = (world * V3.new(d.Size.X / 2 * sx, d.Size.Y / 2 * sy, d.Size.Z / 2 * sz)).Y + 3
								if y < lowest then
									lowest, lowAt, lowWhat = y, c, d.Name
								end
							end
						end
					end
				end
				table.insert(parts, {
					class = d.ClassName, shape = if d:IsA("Part") then d.Shape.Name else "Block",
					mesh = if sm then { type = sm.MeshType.Name, scale = v3(sm.Scale), offset = v3(sm.Offset) } else nil,
					size = v3(d.Size), cframe = cf(turn * shots[c][h[2]] * h[3]), material = d.Material.Name, transparency = num(d.Transparency),
					color = { math.floor(col.R * 255 + 0.5), math.floor(col.G * 255 + 0.5), math.floor(col.B * 255 + 0.5) },
				})
			end
		end
		table.insert(parts, { class = "Part", shape = "Block", size = { 12, 0.1, 12 }, cframe = cf(CF.new(0, -3.05, 0)), material = "SmoothPlastic", transparency = 0, color = { 52, 60, 78 } })
		table.insert(nodes, { class = "ViewportFrame", name = "View", props = {
			Position = ud(x0, y0 + 16), Size = ud(CW - 3, CH - 3), BackgroundColor3 = { 78, 92, 118 }, BackgroundTransparency = 0,
			Ambient = { 165, 162, 168 }, LightColor = { 255, 240, 222 }, LightDirection = { 0.45, -0.9, 0.85 },
		}, viewport = { camera = { cframe = cf(CF.new(0, 1.6, -19) * CF.Angles(0, math.pi, 0) * CF.Angles(math.rad(-4), 0, 0)), fov = 30 }, parts = parts } })
	end
	print(string.format("%-11s %-7s %-5s %-14s lowest %.2f (%s, step %d)%s", it.name, it.style, it.way, id, lowest, lowWhat, lowAt, if lowest < -0.35 then "  UNDER THE FLOOR" else ""))
end
local W, H = cols * CW + 12, #ids * (CH + 18) + 8
fs.writeFile(outName, serde.encode("json", {
	format = "gui-snapshot/1", state = "dodge_sheet", note = args[1] or "", device = "sheet", screen = { W, H }, inset = 0, defaults = {},
	guis = { { class = "ScreenGui", name = "Sheet", props = {}, children = { { class = "Frame", name = "Back", props = { Size = { 1, 0, 1, 0 }, BackgroundColor3 = { 14, 16, 26 } }, children = nodes } } } },
}, false))
print(string.format("wrote %s (%dx%d)", outName, W, H))
