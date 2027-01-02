--[[
	HOW FAR OUT EVERY PIECE OF CLOTHING STANDS, and how deep everything worn over clothes reaches in:
	writes src/shared/Hunter/GarbDepths.luau from the meshes themselves (Hunter/GarbPack). Run it again after
	a pack is made: lune run tools/avatar/garb_depths
	A piece has a map for each side it has anything on (F front, B back, R the outer side, L the inner):
	3 or 8 places across, 12 up (a fifth of a stud each), a letter for the depth there from the middle of
	the limb. A garment's is its outside, a jewel's or a bag's ("j_", "b_", "x_") its inside.
]]
local fs = require("@lune/fs")
local Loader = require("../../tests/loader")
local Lib = require("../../tests/pose_lib")
local shared: any = Lib.setup()
local Garb = Loader.require(shared.Hunter.Garb)
local V3 = require("@lune/roblox").Vector3.new
local OVER = { j = true, b = true, x = true }
local STEP, UNIT, ROWS = 0.2, 0.03, 12
local lines, n = {}, 0
local function letter(d: number?): string
	if not d then return "!" end
	local c = 40 + math.clamp(math.floor(d / UNIT + 0.5), 0, 86)
	return string.char(if c == 92 then 39 else c)
end
-- (four of one letter or more: "#", how many, the letter; nothing for what's empty to the end)
local function short(text: string): string
	text = string.gsub(text, "!+$", "")
	local out, i = {}, 1
	while i <= #text do
		local c = string.sub(text, i, i)
		local k = i
		while string.sub(text, k + 1, k + 1) == c do k += 1 end
		local many = k - i + 1
		table.insert(out, if many >= 4 then "#" .. letter(many * UNIT) .. c else string.rep(c, many))
		i = k + 1
	end
	return table.concat(out)
end
for _, name in Garb.names() do
	local d = Garb.info(name)
	if d.limb == "head" then continue end
	local over = OVER[string.match(name, "^(%a+)_") or ""] == true
	for _, fem in { false, true } do
		local maps: { [string]: { [number]: number } } = { F = {}, B = {}, R = {}, L = {} }
		local bent, got = false, false
		for _, e in d do
			if type(e) ~= "table" then continue end
			if fem and not e[13] then continue end
			bent = bent or fem
			local at = if fem then 12 else 6
			local mid, size = V3(e[at + 1], e[at + 2], e[at + 3]), V3(e[at + 4], e[at + 5], e[at + 6])
			local s = Garb.shape(name .. "." .. e[1] .. (if fem then "~f" else ""))
			local function mark(side: string, across: number, half: number, y: number, depth: number)
				if depth < 0.12 or math.abs(across) >= half then return end
				local c, r = math.floor((across + half) / STEP), math.floor((1.2 - y) / STEP)
				if r < 0 or r >= ROWS then return end
				local m, k = maps[side], r * 8 + c
				m[k] = if not m[k] then depth elseif over then math.min(m[k], depth) else math.max(m[k], depth)
				got = true
			end
			local wide = if d.limb == "torso" then 0.8 else 0.3
			local function point(p: any)
				mark("F", p.X, wide, p.Y, -p.Z)
				mark("B", p.X, wide, p.Y, p.Z)
				mark("R", p.Z, 0.3, p.Y, p.X)
				mark("L", p.Z, 0.3, p.Y, -p.X)
			end
			for t = 0, s.nt - 1 do
				local function corner(i: number): any
					local p = s.pos[buffer.readu32(s.tri, t * 12 + i * 4) + 1]
					return V3(mid.X + p.X * size.X, mid.Y + p.Y * size.Y, mid.Z + p.Z * size.Z)
				end
				local a, b, c = corner(0), corner(1), corner(2)
				local k = math.clamp(math.ceil(math.max((a - b).Magnitude, (b - c).Magnitude, (c - a).Magnitude) / 0.09), 1, 24)
				for i = 0, k do
					for j = 0, k - i do
						point(a + (b - a) * (i / k) + (c - a) * (j / k))
					end
				end
			end
		end
		if not got or fem and not bent then continue end
		local parts = {}
		for _, side in { "F", "B", "R", "L" } do
			local m = maps[side]
			if next(m) == nil then continue end
			local cols = if d.limb == "torso" and (side == "F" or side == "B") then 8 else 3
			local text = {}
			for r = 0, ROWS - 1 do
				for c = 0, cols - 1 do table.insert(text, letter(m[r * 8 + c])) end
			end
			table.insert(parts, side .. ' = "' .. short(table.concat(text)) .. '"')
		end
		n += 1
		table.insert(lines, '\t["' .. name .. (if fem then "~f" else "") .. '"] = { ' .. table.concat(parts, ", ") .. " },")
	end
end
table.sort(lines)
fs.writeFile("src/shared/Hunter/GarbDepths.luau", "-- made by tools/avatar/garb_depths.luau from the meshes: how far out each garment stands, how deep each jewel\n-- reaches in (Hunter/GarbFit reads it). Don't edit it by hand.\nreturn {\n" .. table.concat(lines, "\n") .. "\n} :: { [string]: { [string]: string } }\n")
print(n .. " pieces")
