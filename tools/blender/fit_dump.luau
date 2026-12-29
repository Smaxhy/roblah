--[[
	A pack's meshes as tools/blender/fit_solids.py wants them (corners, triangles, a colour a triangle).
		lune run tools/blender/fit_dump.luau weapons out.json [name,name,...]     Hunter/WeaponPack (w1, w2, ...)
		lune run tools/blender/fit_dump.luau kit     out.json [name,name,...]     Hunter/KitPack, the characters' kit
		lune run tools/blender/fit_dump.luau world   out.json [name,name,...]     Hunter/KitPack, city and dungeons
	A mesh is in studs where the pack says how big it is (every weapon's), else in its unit box: build that with
	scale = the part's Size. What is painted on it in greys goes over the part's own colour, so it becomes a
	tone on one white paint: give Solids.build the part's colour (opts.colour), or put it in the palette here.
]]
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
process.env.LIFESIM_PACK = process.env.LIFESIM_PACK or "BitLeveling"
local Loader = require("../../tests/loader")
local Lib = require("../../tests/pose_lib")
local shared: any = Lib.setup()
local KitCodec = Loader.require(shared.Hunter.KitCodec)
local args = {}
for _, a in process.args do
	if a ~= "--" then table.insert(args, a) end
end
local which, path, only = args[1], args[2], args[3] and string.split(args[3], ",")
local rows = {}
if which == "weapons" then
	for _, r in KitCodec.arms() do table.insert(rows, r) end
else
	rows = KitCodec.entries(which)
end
local out, n = {}, 0
for _, e in rows do
	if only and not table.find(only, e[1]) then continue end
	local m = KitCodec.load(e)
	local a = KitCodec.arrays(m)
	local s = m.size or (m :: any).scale or { 1, 1, 1 }
	local v, t = {}, {}
	for i, p in a.positions do v[i] = { p[1] * s[1], p[2] * s[2], p[3] * s[3] } end
	for i, q in a.triangles do t[i] = { q[1] - 1, q[2] - 1, q[3] - 1 } end
	local row: any = { v = v, t = t, hard = if which == "kit" then 0.1 else 0.3 } -- (blades and buildings: blocks before balls)
	local inks, on = KitCodec.paint(m)
	local grey = inks ~= nil
	for _, c in inks or {} do grey = grey and c[1] == c[2] and c[2] == c[3] end
	if inks and on and grey then
		row.palette, row.tone = { { 255, 255, 255, "", 0, false } }, {}
		for i = 1, #t do row.tone[i] = inks[buffer.readu8(on, i - 1) + 1][1] / 255 end
	elseif inks and on then
		row.palette, row.paint = {}, {}
		for i, c in inks do row.palette[i] = { c[1], c[2], c[3], "", 0, false } end
		for i = 1, #t do row.paint[i] = buffer.readu8(on, i - 1) end
	else
		row.palette, row.tone = { { 255, 255, 255, "", 0, false } }, {}
		for i, q in a.triangles do
			local r, g, b = KitCodec.color(m, q[1] - 1)
			row.tone[i] = math.clamp((r + g + b) / 3, 0, 1)
		end
	end
	out[e[1]] = row
	n += 1
end
fs.writeFile(path, serde.encode("json", out))
print(n .. " meshes of " .. which .. " -> " .. path)
