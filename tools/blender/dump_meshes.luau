--[[
	THE MESHES OF MONSTERS, FOR tools/blender/mk_finer.py (BitLeveling): every design as the game itself reads it
	(Hunter/MonsterKit), no Blender needed.
	    lune run tools/blender/dump_meshes -- FILE ids...      (ids "list": prints them all)
	A design: u32 length of its head, the head { id, kind, joints, colours = { { r, g, b, glow, clear } }, nt }, then for each of its
	nt triangles nine f32, and a byte each for joint, color, tone (126: as it is).
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Loader = require("../../tests/loader")

local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = roblox.Instance, Vector3 = roblox.Vector3, Vector2 = roblox.Vector2, CFrame = roblox.CFrame, Color3 = roblox.Color3,
	Enum = roblox.Enum, UDim = roblox.UDim, UDim2 = roblox.UDim2, Font = roblox.Font,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, NumberRange = roblox.NumberRange,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	warn = print, task = { spawn = function() end, delay = function() end, wait = function() return 0 end },
	game = { GetService = function() return { IsClient = function() return true end } end },
}
local Kit = Loader.require(shared.Hunter.MonsterKit)
local Monsters = Loader.require(shared.Hunter.Monsters)
local args = table.clone(process.args)
if args[1] == "--" then
	table.remove(args, 1)
end
if args[1] == "list" then
	print(table.concat(Kit.ids(), " "))
	return
end
local out = {}
for a = 2, #args do
	local d = Kit.design(args[a])
	local joints, colours, known, tris = {}, {}, {}, {}
	for i, j in d.joints do
		joints[i] = j.name
	end
	for _, m in d.meshes do
		if m.rank ~= 0 or (m.phase ~= 0 and m.phase < 8) then
			continue
		end
		local s = Kit.shapeOf(m.mesh)
		local from, by = m.at - m.size / 2, m.size / 4095
		for k = 1, s.nt do
			local p = s.pal[s.which[k]]
			local slot = if m.what == 1 or m.what == 2 or p[1] == 255 then m.slot else p[1]
			local key = slot * 4 + (if m.what == 1 then 1 elseif m.what == 2 then 2 else 0)
			if not known[key] then
				local c = d.colours[slot] or { 200, 200, 200 }
				table.insert(colours, { c[1], c[2], c[3], if m.what == 1 then 1 else 0, if m.what == 2 then 1 else 0 })
				known[key] = #colours
			end
			local b = buffer.create(39)
			for v = 1, 3 do
				local i = s.tri[k * 3 - 3 + (if m.mirror then 4 - v else v)]
				buffer.writef32(b, v * 12 - 12, from.X + (if m.mirror then 4095 - s.X[i] else s.X[i]) * by.X)
				buffer.writef32(b, v * 12 - 8, from.Y + s.Y[i] * by.Y)
				buffer.writef32(b, v * 12 - 4, from.Z + s.Z[i] * by.Z)
			end
			buffer.writeu8(b, 36, m.joint)
			buffer.writeu8(b, 37, known[key])
			buffer.writeu8(b, 38, if slot == m.slot and p[1] == 255 and m.what == 0 then math.clamp(p[2], 0, 255) elseif m.what ~= 0 then 126 else p[2])
			table.insert(tris, buffer.tostring(b))
		end
	end
	local head = serde.encode("json", { id = args[a], kind = Monsters.DEFS[args[a]] ~= nil, joints = joints, colours = colours, nt = #tris })
	local n = buffer.create(4)
	buffer.writeu32(n, 0, #head)
	table.insert(out, buffer.tostring(n) .. head .. table.concat(tris))
end
fs.writeFile(args[1], table.concat(out))
