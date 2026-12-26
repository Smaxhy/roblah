--[[ mk_rough.py's other half: the monsters' meshes as Roblox's own parts (src/shared/Hunter/MeshWedges).
	lune run tools/blender/mk_rough.luau in.json out.json  { { p = {x,y,z,...}, t = {a,b,c,...}, f = {slot,...}, s = {tone,...}, most = n } } ]]
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local V3 = roblox.Vector3
local MeshWedges = luau.load(luau.compile(fs.readFile("src/shared/Hunter/MeshWedges.luau"), { optimizationLevel = 2 }), {
	debugName = "MeshWedges",
	environment = { Vector3 = V3, CFrame = roblox.CFrame },
})()
local args = {}
for _, a in process.args do if a ~= "--" then table.insert(args, a) end end
local jobs = serde.decode("json", fs.readFile(args[1]))
local out = {}
for i, j in jobs do
	local pos = {}
	for k = 1, #j.p, 3 do
		table.insert(pos, V3.new(j.p[k], j.p[k + 1], j.p[k + 2]))
	end
	local ok, got = pcall(MeshWedges.pieces, pos, j.t, { most = j.most, faces = j.f, shade = j.s, thick = j.thick, skin = j.skin })
	local rows = {}
	for _, q in if ok then got else {} do
		local c = { q.cframe:GetComponents() }
		for n = 1, 12 do c[n] = math.round(c[n] * 1e4) / 1e4 end
		table.insert(rows, { q.shape == "Block" and 0 or 1, q.colour or 0, math.round((q.shade or 1) * 1000) / 1000, { q.size.X, q.size.Y, q.size.Z }, c })
	end
	out[i] = if ok then rows else { err = tostring(got) }
end
fs.writeFile(args[2], serde.encode("json", out))
