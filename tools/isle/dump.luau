--[[
	AN ARC ISLAND AS A PLAYER NEAR BY SEES IT, WRITTEN DOWN FOR A PICTURE (tests/island_model puts it together):
		lune run tools/isle/dump <kettlehorn|jeju|saltwind> <out.json> [late] [lava=-1..1] [solid]
		node tools/isle/shots.js <out.json> <folder> "name:x,y,z>x,y,z[:lens]" ...
	late: after the eruption. lava: drawn in, at rest, high. solid: only what stops you, whatever is drawn.
]]
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local args = require("@lune/process").args
local Model = require("../../tests/island_model")
local o: any = {}
for i = 3, #args do
	local k, v = args[i]:match("^(%w+)=?(.*)$")
	o[k] = if v == "" then true else tonumber(v) or v
end
local W = Model.load(args[1], { late = o.late, lava = o.lava })
local function r(x)
	return math.floor(x * 100 + 0.5) / 100
end
local function c255(c)
	return math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)
end
local parts, shapes = {}, {}
for _, p in W.parts do
	local leaf = p.worn and (p.part:GetAttribute("WorldRole") :: string):find("fern") or p.name == "Fern" -- (the kit's ferns are no boxes)
	if not leaf and (if o.solid then p.solid else p.seen) then
		local a, b, c = p.cf.Position, p.cf.RightVector, p.cf.UpVector
		local d = -p.cf.LookVector
		local m = { p.name, p.shape, p.mat, math.max(0, p.clear < 0.97 and p.clear or 0) }
		for _, v in { a.X, a.Y, a.Z, p.size.X, p.size.Y, p.size.Z } do
			table.insert(m, r(v))
		end
		for _, v in { b.X, b.Y, b.Z, c.X, c.Y, c.Z, d.X, d.Y, d.Z } do
			table.insert(m, math.floor(v * 10000 + 0.5) / 10000)
		end
		for _, v in { c255(p.color) } do
			table.insert(m, v)
		end
		table.insert(parts, m)
	end
end
for _, s in if o.solid then {} else W.shapes do
	local pos, col = {}, {}
	for n, v in s.pos do
		pos[n * 3 - 2], pos[n * 3 - 1], pos[n * 3] = r(v.X), r(v.Y), r(v.Z)
		col[n * 3 - 2], col[n * 3 - 1], col[n * 3] = c255(s.color or s.col[n])
	end
	table.insert(shapes, { label = s.label, mat = s.mat, pos = pos, col = col, tri = s.tri })
end
fs.writeFile(args[2], serde.encode("json", { parts = parts, shapes = shapes }))
print(#parts .. " parts, " .. #shapes .. " shapes")
