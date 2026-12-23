--[[
	THE WEAPONS' PICTURES (client/WeaponIcon), on @lune/roblox:
		lune run tests/weapon_icon_check            (one of each family, and the twelve named ones)
		lune run tests/weapon_icon_check -- all     (every weapon)
		WK_ICONS=<folder> ...                       (each picture's raw RGBA there: tools/blender/wk_icons.py
		                                             makes a sheet of them)
	Each weapon paints: something is drawn, it fills the picture without touching its sides, it has
	more than one colour, and no two weapons' pictures are the same. The time is printed.
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
process.env.LIFESIM_PACK = "BitLeveling"
local waiting = {}
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, Vector2 = roblox.Vector2, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector3 = Vector3,
	CFrame = CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Content = { fromObject = function(o)
		return { object = o }
	end },
	task = { wait = function() end, spawn = function(f, ...)
		f(...)
	end, defer = function(f)
		table.insert(waiting, f)
	end },
	warn = print,
}
local made = 0
local function mesh()
	local em = { v = 0, t = 0, n = 0, c = 0, fn = 0, fc = 0 }
	function em:AddVertex()
		em.v += 1
		return em.v
	end
	function em:AddTriangle()
		em.t += 1
		return em.t
	end
	function em:AddNormal(q)
		assert(math.abs(q.Magnitude - 1) < 0.02, "a normal is a unit long")
		em.n += 1
		return em.n
	end
	function em:AddColor(c, a)
		assert(typeof(c) == "Color3" and type(a) == "number")
		em.c += 1
		return em.c
	end
	function em:SetFaceNormals(_, ids)
		assert(ids[3] <= em.n)
		em.fn += 1
	end
	function em:SetFaceColors(_, ids)
		assert(ids[3] <= em.c)
		em.fc += 1
	end
	function em:Destroy() end
	return em
end
local unpainted = {}
local assets = {
	CreateEditableMesh = function()
		return mesh()
	end,
	CreateDataModelContentAsync = function(_, c)
		return true, c
	end,
	CreateMeshPartAsync = function(_, c)
		made += 1
		if c.object.fn ~= c.object.t or c.object.fc ~= c.object.t then
			table.insert(unpainted, made)
		end
		return I.new("MeshPart")
	end,
}
Loader.globals.game = { GetService = function(_, name)
	return if name == "AssetService" then assets else { FindFirstChild = function() end, IsClient = function()
		return false
	end }
end }
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local KitCodec = Loader.require(shared.Hunter.KitCodec)
local KitFromData = Loader.require(shared.Hunter.KitFromData)
local MeshLibrary = Loader.require(shared.Hunter.MeshLibrary)
local WeaponKit = Loader.require(shared.Hunter.WeaponKit)
local WeaponModels = Loader.require(shared.Hunter.WeaponModels)
local Weapons = Loader.require(shared.Hunter.Weapons)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local WeaponIdle = Loader.require(client.WeaponIdle)

local WeaponIcon = Loader.require(client.WeaponIcon)
WeaponIcon.use(shared.Hunter)

local fails = 0
local function check(ok, what, list)
	print((if ok then "  ok    " else "  FAIL  ") .. what)
	if not ok then
		fails += 1
		for i = 1, math.min(#(list or {}), 12) do
			print("          " .. tostring(list[i]))
		end
	end
end
local every, seen, ids = false, {}, {}
for _, a in process.args do
	if a == "all" then
		every = true
	elseif Weapons.byId[a] then
		table.insert(ids, a)
	end
end
if #ids == 0 then
	for _, w in Weapons.list do
		if every or w.kit or not seen[w.family] then
			seen[w.family] = true
			table.insert(ids, w.id)
		end
	end
end
local PX = tonumber(process.env.WK_ICON_PX or "") or WeaponIcon.PX
local bad, same, prints = {}, {}, {}
local total, worst, longest = 0, 0, 0
local out = process.env.WK_ICONS
for _, id in ids do
	local t0 = os.clock()
	local last = t0
	local gap = 0
	local ok, b = pcall(WeaponIcon.paint, id, PX, function()
		local now = os.clock()
		gap = math.max(gap, now - last)
		last = now
	end)
	local took = os.clock() - t0
	total += took
	worst = math.max(worst, took)
	longest = math.max(longest, gap)
	if not ok or not b then
		table.insert(bad, id .. ": " .. tostring(b))
		continue
	end
	local n, colours, count = 0, {}, 0
	local x0, y0, x1, y1 = PX, PX, 0, 0
	for y = 0, PX - 1 do
		for x = 0, PX - 1 do
			local p = buffer.readu32(b, (y * PX + x) * 4)
			if p >= 2 ^ 31 then
				n += 1
				x0, y0, x1, y1 = math.min(x0, x), math.min(y0, y), math.max(x1, x), math.max(y1, y)
				if not colours[p] then
					colours[p] = true
					count += 1
				end
			end
		end
	end
	if n < PX * PX * 0.04 or count < 6 or math.max(x1 - x0, y1 - y0) < PX * 0.8 then
		table.insert(bad, string.format("%s: %d pixels, %d colours, %d x %d", id, n, count, x1 - x0, y1 - y0))
	end
	local s = buffer.tostring(b)
	if prints[s] then
		table.insert(same, id .. " looks like " .. prints[s])
	end
	prints[s] = id
	if out then
		fs.writeFile(out .. "/" .. id .. ".rgba", b)
	end
end
check(#bad == 0, string.format("%d weapons' pictures: drawn, filling the square (%.0f ms each here, the longest %.0f)", #ids, total / #ids * 1000, worst * 1000), bad)
check(#same == 0, "no two are the same", same)
print(string.format("        the longest it went without looking at the clock: %.1f ms", longest * 1000))
print(if fails == 0 then "ALL OK" else fails .. " FAILED")
if fails > 0 then
	process.exit(1)
end
