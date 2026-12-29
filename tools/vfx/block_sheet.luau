--[[
	THE EFFECTS THAT WERE BLOCKS, as pictures, drawn by the real client code on the fx rig with no
	mesh, no picture of our own and no EditableMesh (what a plain Studio place shows).
		lune run tools/vfx/block_sheet.luau [low|base|high]
		python3 tools/vfx/render_fx.py blocks      -> tools/vfx/shots/blocks_sheet.png
	(Runs on an older checkout too, for a before and after: what it doesn't have is left out.)
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local H = require("./fx_harness")
local h = H.new({ tier = process.args[1] or "base", step = 1 / 30, noImages = true, random = true })
h.capture = true
local V, C3, CF = roblox.Vector3.new, roblox.Color3.fromRGB, roblox.CFrame
local DT = 1 / 30
local steppers: { () -> () } = {}
local function stage(): any
	local f = roblox.Instance.new("Folder")
	f.Parent = h.workspace
	return h.wrap(f)
end
local owed: { [any]: number } = {}
local function run(t: number)
	local till = h.now() + t
	while h.now() < till - 1e-6 do
		h.advance(h.now() + DT)
		for _, f in steppers do
			pcall(f)
		end
		-- (a flame that burns by itself: its particles are thrown here at its own rate)
		for _, d in h.workspace:GetDescendants() do
			if d:IsA("ParticleEmitter") and d.Enabled and d.Rate > 0 then
				owed[d] = (owed[d] or 0) + d.Rate * DT
				if owed[d] >= 1 then
					owed[d] -= 1
					h.wrap(d):Emit(1)
				end
			end
		end
	end
end
local function part(name: string, size: any, cf: any, color: any, mat: string, clear: number, shape: string?): any
	local p = roblox.Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color, p.Transparency, p.Anchored = name, size, cf, color, clear, true
	p.Material, p.Shape = roblox.Enum.Material[mat], roblox.Enum.PartType[shape or "Block"]
	p.Parent = h.workspace
	return p
end
-- (what a client does with what the server built: client/WorldGlow, where there is one)
local function served(list: { any })
	local G = h.optional("WorldGlow")
	if G then
		for _, p in list do
			G.dress(h.wrap(p))
		end
	end
end
local scenes = {}
local function scene(tag: string, t: number, cam: any, f: () -> ())
	table.insert(scenes, { tag, t, cam, f })
end

scene("a boss's cone, a moment before it lands", 0.7, { { 15, 13, 15 }, { 0, 0, -5 } }, function()
	local CW = h.optional("CombatWorld")
	CW.init({ root = stage() })
	table.insert(steppers, function()
		CW.step(DT)
	end)
	CW.telegraph({ id = 1, shape = "cone", source = "boss", at = { 0, 0, 4 }, dir = { 0, 0, -1 }, radius = 16, length = 16, angle = 80, time = 1 })
end)
scene("an elite's circle and a trap's line", 0.7, { { 15, 13, 15 }, { 0, 0, -3 } }, function()
	local CW = h.optional("CombatWorld")
	CW.init({ root = stage() })
	table.insert(steppers, function()
		CW.step(DT)
	end)
	CW.telegraph({ id = 2, shape = "circle", source = "elite", at = { -6, 0, -4 }, radius = 6, time = 1 })
	CW.telegraph({ id = 3, shape = "line", source = "trap", at = { 7, 0, 5 }, dir = { 0, 0, -1 }, width = 4, length = 20, time = 1 })
end)
scene("a monster's warnings: cone, ring", 0.7, { { 15, 13, 15 }, { 0, 0, -3 } }, function()
	local MA = h.optional("MonsterAnim")
	MA.fxParent = stage()
	table.insert(steppers, function()
		MA.stepFx(DT)
	end)
	MA.fx({ what = "tele_cone", at = { -5, 0, 5 }, to = { -5, 0, -7 }, dir = { 0, 0, -1 }, r = 12, len = 12, a = 35, angle = 35, t = 1, c = { 255, 90, 60 } })
	MA.fx({ what = "tele_ring", at = { 8, 0, -4 }, to = { 8, 0, -4 }, r = 5, t = 1, c = { 255, 90, 60 } })
end)
for _, red in { false, true } do
	scene(if red then "a Red Gate" else "a B-rank Gate", 1.2, { { 6, 9, 14 }, { 0, 8, -8 } }, function()
		local G = h.optional("GateVfx")
		table.insert(steppers, function()
			G.stepAll(DT)
		end)
		G.new(stage(), CF.new(0, 8, -8), 6, { red = red, rank = 4, quality = "full" }):open(0.3)
	end)
end
scene("a dash: what is left behind", 0.14, { { 8, 5, 10 }, { 0, 3, 0 } }, function()
	local me = h.rig("plain_katana", V(5, 3, -5), 2)
	h.optional("PlayerFx").root = stage()
	h.optional("PlayerFx").afterimage(me, C3(120, 200, 255), V(1, 0, -1))
	h.CombatFx.afterimage(h.rig("plain_katana", V(-4, 3, 2), 2), C3(200, 150, 255), 0.4)
end)
scene("a scene's cut and its ring", 0.16, { { 9, 7, 11 }, { 0, 2, 0 } }, function()
	local St = h.optional("StageFx").new(stage(), {})
	St:ring(V(0, 0.2, 0), C3(255, 150, 80), 9, 0.5)
	St:slash(CF.new(0, 3, 0) * CF.Angles(0.3, 0, 0.4), C3(255, 150, 80), 8, 0.4)
	St:sparks(V(0, 3, 0), C3(255, 150, 80), 16, 26, 0.5)
end)
scene("the red forest: a fire, a torch, a cold flame", 1.4, { { 9, 8, 17 }, { 0, 4, 0 } }, function()
	served({
		part("Flame", V(2.8, 4.6, 2.8), CF.new(-6, 2.6, 0) * CF.Angles(0.2, 0.6, 0.15), C3(255, 138, 60), "Neon", 0.1),
		part("TorchFlame", V(1.3, 2.2, 1.3), CF.new(0, 6, 0) * CF.Angles(0, 0.7, 0.1), C3(255, 138, 60), "Neon", 0),
		part("ColdFlame", V(5, 9, 5), CF.new(7, 4.6, -2) * CF.Angles(0.15, 0.7, 0.1), C3(110, 200, 255), "Glass", 0.15),
	})
	part("Pole", V(0.6, 5, 0.6), CF.new(0, 2.5, 0), C3(70, 52, 40), "Wood", 0, "Cylinder").CFrame = CF.new(0, 2.5, 0) * CF.Angles(0, 0, 1.5708)
end)
scene("a Gate's inside: a shut door, a fall of water", 1.4, { { 8, 9, 26 }, { 0, 8, 0 } }, function()
	local door = part("Door", V(22, 17, 1.6), CF.new(-5, 8.5, -3), C3(120, 170, 255), "Glass", 0.4)
	door:SetAttribute("Door", true)
	served({ door, part("Waterfall", V(5, 20, 0.6), CF.new(13, 10, -3), C3(150, 210, 255), "Glass", 0.5) })
	for _, x in { -17, 7 } do
		part("Wall", V(2, 18, 3), CF.new(x, 9, -3), C3(60, 62, 74), "Slate", 0)
	end
end)
scene("a boss's power crystal, two monsters tied", 0.6, { { 9, 7, 13 }, { 0, 3, 0 } }, function()
	served({
		part("PowerCrystal1", V(2.6, 6, 2.6), CF.new(-4, 3.2, 0) * CF.Angles(0, 0.4, 0.785), C3(120, 230, 220), "Neon", 0.1),
		part("Bond", V(0.5, 0.5, 12), CF.new(4, 2.5, -2) * CF.Angles(0, 0.5, 0), C3(255, 140, 220), "Neon", 0.3),
		part("HelpUp", V(5, 0.3, 5), CF.new(5, 0.2, 5), C3(120, 230, 170), "Glass", 0.45),
	})
end)
scene("the old crowns: a building comes down", 0.6, { { 60, 40, 80 }, { 0, 18, 0 } }, function()
	h.optional("CrownFront").on(nil, stage(), nil, nil, function() end, { key = "stone", fall = { 0, 0, 0 }, size = { 24, 60, 24 } })
end)
scene("a fight in the menu: a bolt, cracks", 0.12, { { 9, 6, 10 }, { 0, 2, 0 } }, function()
	local X = h.optional("UI/Fx3D") or h.optional("Fx3D")
	if X then
		local w = { fx = stage(), folder = stage(), model = stage() }
		X.lightning(w, V(-5, 4, 3), V(5, 2, -4), C3(150, 200, 255))
	end
end)

local out = { scenes = {}, bursts = h.bursts, texmap = h.texmap or {}, layout = { cols = 4, w = 480, h = 330 } }
for i, s in scenes do
	h.reset()
	h.scene = i
	table.clear(steppers)
	for _, c in h.workspace:GetChildren() do
		if c.Name == "Folder" or c:IsA("BasePart") or c:IsA("Model") then
			c:Destroy()
		end
	end
	local ok, err = pcall(s[4])
	if not ok then
		print("  (" .. s[1] .. ": " .. tostring(err) .. ")")
	end
	run(s[2])
	local d = h.dump(s[1])
	d.t, d.cam, d.missing = s[2], s[3], not ok or nil
	out.scenes[i] = d
	print(string.format("%-50s %3d parts %3d beams", s[1], #d.parts, #d.beams))
end
if not fs.isDir("tools/vfx/shots") then
	fs.writeDir("tools/vfx/shots")
end
fs.writeFile("tools/vfx/shots/blocks_dump.json", serde.encode("json", out))
print("tools/vfx/shots/blocks_dump.json")
