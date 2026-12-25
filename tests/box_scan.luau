-- every wide box a move draws (temporary listing)
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local H = require("../tools/vfx/fx_harness")
local V = roblox.Vector3.new
local file, part, of, low, only = process.args[1], 1, 1, false, nil
for _, a in process.args do
	local p, n = string.match(a, "^(%d+)/(%d+)$")
	if p then part, of = tonumber(p), tonumber(n) elseif a == "--low" then low = true elseif string.sub(a, 1, 3) == "id:" then only = {} for _, w in string.split(string.sub(a, 4), ",") do only[w] = true end end
end
local h = H.new({ tier = if low then "low" else "high", step = 1 / 30, noImages = true, strict = true, random = true })
local C = require("../tools/vfx/cast_move").new(h, file)
h.onError = function() end
h.onWarn = h.onError
h.camera.CFrame = h.lookAt(V(0, 10, 20), V(0, 4.5, 6))
local from = setmetatable({}, { __mode = "k" })
h.onSet = function(real, key)
	if key == "new" or key == "Material" then
		local out = {}
		for level = 3, 40 do
			local src, line, name = debug.info(level, "sln")
			if src == nil then break end
			local f = string.match(src, "client/([%w_]+)")
			if f and f ~= "FxShipped" then table.insert(out, f .. "." .. (name or "") .. ":" .. line) if #out >= 4 then break end end
		end
		if #out > 0 then from[real] = table.concat(out, " < ") end
	end
end
local rows = {}
local one, list = {}, {}
for _, ab in C.list do
	local key = if ab.play then ab.play .. "/" .. tostring(ab.form) else tostring(ab.shape) .. "/" .. tostring(ab.element)
	if only or not one[key] then one[key] = true table.insert(list, ab) end
end
print("#", #list)
for i, ab in list do
	if (i - 1) % of ~= part - 1 or (only and not only[ab.id]) then continue end
	h.where = ab.id
	local m = C.begin(ab)
	local k = 0
	m.run(1.1, function(t)
		k += 1
		if t <= 0 or k % 6 ~= 0 then return end
		for _, d in h.workspace:GetDescendants() do
			if d.ClassName ~= "Part" and d.ClassName ~= "MeshPart" then continue end
			if d.Transparency >= 0.93 or d:GetAttribute("OfLight") or d:GetAttribute("Who") or d:FindFirstAncestorOfClass("Model") then continue end
			local shape = if d.ClassName == "MeshPart" then (if d.MeshId == "" and not d:GetAttribute("Meshed") then "Block" else "Mesh") else d.Shape.Name
			if shape == "Mesh" or shape == "Ball" then continue end
			local s = { d.Size.X, d.Size.Y, d.Size.Z }
			table.sort(s)
			if s[2] < 1.1 then continue end
			local tiny = false
			for _, c in d:GetChildren() do if c:IsA("SpecialMesh") then tiny = true end end
			if tiny then continue end
			local key = (from[d] or "?") .. " | " .. d.Name .. " " .. shape .. " " .. d.Material.Name
			local r = rows[key]
			if not r then r = { n = 0, ids = {}, big = 0, size = "", t = 0 } rows[key] = r end
			if not r.ids[ab.id] then r.ids[ab.id] = true r.n += 1 end
			if s[2] * s[3] > r.big then r.big, r.size, r.t = s[2] * s[3], string.format("%.1fx%.1fx%.1f", s[3], s[2], s[1]), d.Transparency end
		end
	end)
end
for key, r in rows do
	local l = {}
	for id in r.ids do table.insert(l, id) end
	table.sort(l)
	print(string.format("%d\t%s\t%.2f\t%s\t%s", r.n, r.size, r.t, key, table.concat(l, ",", 1, math.min(#l, 6))))
end
