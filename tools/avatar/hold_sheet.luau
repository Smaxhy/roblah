--[[
	HOW A WEAPON IS CARRIED, PICTURED (client/WeaponHold through client/PlayerAnim): each weapon standing,
	walking, running, sprinting and ready to fight, seen from the arm's own side, from ahead and from behind.
		lune run tools/avatar/hold_sheet.luau -- <ids,comma,separated> <out.json> [stand,run,sprint,ready] [left]
		node tools/gui_render/shoot.js --dump out.json --png out.png --bg none --no-topbar
	tests/weapon_hold_check measures the same: what's in the hand, under the floor, through the body or the arm.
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
local ids = string.split(args[1] or "shortsword", ",")
local outName = args[2] or "/tmp/hold.json"
local PHASES = { stand = { 0, 0.9 }, walk = { 7, 0.8 }, run = { 16, 1.1 }, sprint = { 26, 1.3 }, ready = { 0, 0.9, true } }
local wanted = string.split(args[3] or "stand,run,sprint", ",")
local VIEWS = if args[4] == "left" then { { "left", -90 }, { "ahead", -28 }, { "behind", -152 } } else { { "right", 90 }, { "ahead", 28 }, { "behind", 152 } }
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
local CW, CH = 200, 230
local nodes = {}
local cols = #wanted * #VIEWS
for row, id in ids do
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
	local shots = {}
	Lib.play(rig, { play = function(t: any, _: any, run: any)
		for _, name in wanted do
			local ph = PHASES[name]
			t.sim.fwd = ph[1]
			t.combatUntil = if ph[3] then 1e9 else 0
			run(ph[2], nil)
			shots[name] = "now"
			run(Lib.DT, nil)
		end
	end }, function(_, joints)
		for name, s in shots do
			if s == "now" then
				local at: any = Lib.frames(joints, rig)
				for p, m in wrists do
					at[m.Name] = at[string.gsub(m.Name, " Wrist", " Arm")] * m.C0 * m.C1:Inverse()
				end
				shots[name] = at
			end
		end
	end)
	for c, name in wanted do
		for v, view in VIEWS do
			local x0, y0 = 8 + ((c - 1) * #VIEWS + v - 1) * CW, 8 + (row - 1) * (CH + 20)
			table.insert(nodes, { class = "TextLabel", name = "Label", props = {
				Position = ud(x0, y0), Size = ud(CW, 16), BackgroundTransparency = 1, TextSize = 11, TextColor3 = { 225, 225, 235 }, TextXAlignment = "Left",
				Text = (if c == 1 and v == 1 then w.family .. ": " .. id .. " " else "") .. name .. " " .. view[1],
				FontFace = { family = "rbxasset://fonts/families/GothamSSm.json", weight = "Medium", style = "Normal" },
			} })
			local parts = {}
			local turn = CF.Angles(0, math.rad(view[2]), 0) * root:Inverse()
			for _, h in host do
				local d = h[1]
				if d.Transparency < 1 then
					local sm = d:FindFirstChildOfClass("SpecialMesh")
					local col = d.Color
					table.insert(parts, {
						class = d.ClassName, shape = if d:IsA("Part") then d.Shape.Name else "Block",
						mesh = if sm then { type = sm.MeshType.Name, scale = v3(sm.Scale), offset = v3(sm.Offset) } else nil,
						size = v3(d.Size), cframe = cf(turn * shots[name][h[2]] * h[3]), material = d.Material.Name, transparency = num(d.Transparency),
						color = { math.floor(col.R * 255 + 0.5), math.floor(col.G * 255 + 0.5), math.floor(col.B * 255 + 0.5) },
					})
				end
			end
			table.insert(nodes, { class = "ViewportFrame", name = "View", props = {
				Position = ud(x0, y0 + 18), Size = ud(CW - 4, CH - 4), BackgroundColor3 = { 70, 82, 104 }, BackgroundTransparency = 0,
				Ambient = { 165, 162, 168 }, LightColor = { 255, 240, 222 }, LightDirection = { 0.45, -0.9, 0.85 },
			}, viewport = { camera = { cframe = cf(CF.new(0, 0.5, -17) * CF.Angles(0, math.pi, 0)), fov = 30 }, parts = parts } })
		end
	end
end
local W, H = cols * CW + 12, #ids * (CH + 20) + 8
fs.writeFile(outName, serde.encode("json", {
	format = "gui-snapshot/1", state = "hold_sheet", note = args[1] or "", device = "sheet", screen = { W, H }, inset = 0, defaults = {},
	guis = { { class = "ScreenGui", name = "Sheet", props = {}, children = { { class = "Frame", name = "Back", props = { Size = { 1, 0, 1, 0 }, BackgroundColor3 = { 14, 16, 26 } }, children = nodes } } } },
}, false))
print(string.format("wrote %s (%dx%d)", outName, W, H))
