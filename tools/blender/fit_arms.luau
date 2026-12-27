--[[
	EVERY WEAPON WHOLE, for tools/blender/fit_arms.py: each design's meshes (Hunter/WeaponPack) where they sit
	in design space, a group for every piece (its number in the design's own list: Hunter/WeaponKit reads the
	same one), and how light each triangle is painted. What the left hand holds is a list of its own ("<id>@L").
		lune run tools/blender/fit_arms.luau out.json [part/of] [id,id,...]
]]
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
process.env.LIFESIM_PACK = process.env.LIFESIM_PACK or "BitLeveling"
local Loader = require("../../tests/loader")
local Lib = require("../../tests/pose_lib")
local shared: any = Lib.setup()
local KitCodec = Loader.require(shared.Hunter.KitCodec)
local WeaponKit = Loader.require(shared.Hunter.WeaponKit)
local args = {}
for _, a in process.args do
	if a ~= "--" then table.insert(args, a) end
end
local path = args[1]
local part, of = 1, 1
local only: { string }? = nil
for i = 2, #args do
	local a, b = string.match(args[i], "^(%d+)/(%d+)$")
	if a then part, of = tonumber(a) :: number, tonumber(b) :: number else only = string.split(args[i], ",") end
end
local entry = {}
for _, r in KitCodec.arms() do entry[r[1]] = r end
local ids = {}
for id in WeaponKit.lines do
	if not only or table.find(only, id) then table.insert(ids, id) end
end
table.sort(ids)
local function r4(x: number): number
	return math.floor(x * 10000 + 0.5) / 10000
end
local out, n = {}, 0
for k, id in ids do
	if (k - 1) % of ~= part - 1 then continue end
	local d = WeaponKit.design(id)
	for _, arm in { "R", "L" } do
		local v, t, group, tone, keep, base = {}, {}, {}, {}, {}, 0
		for i, m in d.meshes do
			local e = entry[m.mesh]
			if m.arm ~= arm or not e then continue end
			local mesh = KitCodec.load(e)
			local a = KitCodec.arrays(mesh)
			local s = m.size
			for _, p in a.positions do
				table.insert(v, { r4(p[1] * s.X + m.at[1]), r4(p[2] * s.Y + m.at[2]), r4(p[3] * s.Z + m.at[3]) })
			end
			local inks, on = KitCodec.paint(mesh)
			-- (what a blade is known by: its edge, and what of it is made of light)
			local must = m.piece == "edge" or m.piece == "glow" or m.material == "Neon"
			for j, q in a.triangles do
				table.insert(t, { q[1] - 1 + base, q[2] - 1 + base, q[3] - 1 + base })
				table.insert(group, i - 1)
				table.insert(keep, if must then 1 else 0)
				local c = inks and on and inks[buffer.readu8(on, j - 1) + 1]
				if not c then
					local r, g, b = KitCodec.color(mesh, q[1] - 1)
					c = { r * 255, g * 255, b * 255 }
				end
				table.insert(tone, r4((c[1] + c[2] + c[3]) / 765))
			end
			base += #a.positions
		end
		if #t > 0 then
			-- (what each piece is painted, and the plain blocks of before: for the pictures alone)
			local inks, boxes = {}, {}
			local slots = { blade = { 172, 180, 192 }, grip = { 62, 46, 38 }, trim = { 205, 172, 92 }, glow = { 92, 196, 255 } }
			local function ink(c: any): { number }
				if type(c) ~= "string" then return c end
				local b = slots[(string.gsub(c, "[%+%-]$", ""))] or slots.blade
				local last = string.sub(c, -1)
				return if last == "-" then { b[1] * 0.5, b[2] * 0.5, b[3] * 0.5 } elseif last == "+" then { b[1] * 0.55 + 115, b[2] * 0.55 + 115, b[3] * 0.55 + 115 } else b
			end
			for i, m in d.meshes do inks[i] = { ink(m.colour), m.material } end
			for _, b in d.boxes do
				if b.arm == arm then table.insert(boxes, { b.at, { b.size.X, b.size.Y, b.size.Z }, ink(b.colour), b.material }) end
			end
			out[if arm == "R" then id else id .. "@L"] = { v = v, t = t, group = group, tone = tone, keep = keep, pieces = #d.meshes, inks = inks, boxes = boxes }
			n += 1
		end
	end
	if KitCodec.forget then KitCodec.forget() end
end
fs.writeFile(path, serde.encode("json", out))
print(n .. " weapons (part " .. part .. " of " .. of .. ") -> " .. path)
