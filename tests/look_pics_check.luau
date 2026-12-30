--[[
	THE PICTURES OF THE CREATOR'S OPTIONS (client/UI/LookPics): a haircut, an eye shape, a coat... each
	drawn as itself.
		lune run tests/look_pics_check -- <scene.json> field ...   (for tools/blender/garb/quick.py,
		                                                              every picture of those fields as its camera sees it)
	  1. every option of every field that has pictures makes one, with only the limbs it shows
	  2. the thing itself is in it, in front of the camera and inside the picture
	  3. two options of a field never look the same
	  4. a page of them: only what is on the screen is made, a few at a time; a list made again keeps
	     its pictures; a colour changed takes them again; the list gone, nothing is left
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local I, V3 = roblox.Instance, roblox.Vector3
process.env.LIFESIM_PACK = "BitLeveling"
local Lib = require("./pose_lib")
local Loader = require("./loader")
local shared, client = Lib.setup()
Loader.globals.task = { wait = function() end, spawn = function() end, defer = function() end, delay = function() end }
local fails = 0
local function check(ok, msg, list)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		fails += 1
		for i, l in list or {} do
			if i > 12 then print("        ... " .. #list) break end
			print("        " .. l)
		end
	end
end
local stub = setmetatable({}, { __index = function() return function() return { Connect = function() return { Disconnect = function() end } end, Play = function() end } end end })
Loader.globals.game = { GetService = function(_, name)
	if name == "ReplicatedStorage" then
		return { FindFirstChild = function() return shared end, WaitForChild = function() return shared end }
	end
	return stub
end }
local Looks = Loader.require(shared.Hunter.Looks)
local Accessories = Loader.require(shared.Hunter.Accessories)
local Garb, GarbFar = Loader.require(shared.Hunter.Garb), Loader.require(shared.Hunter.GarbFar)
GarbFar.use(Garb.row, Garb.bend)
local LookPics = Loader.require(client.UI.LookPics)
local args = {}
for _, a in process.args do if a ~= "--" then table.insert(args, a) end end

print("1 to 3. every option, on its own")
local LIMBS = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
local none, limbs, out, same, made = {}, {}, {}, {}, 0
local cells, cost = {}, {}
local function r5(x) return math.floor(x * 1e5 + 0.5) / 1e5 end
local only = {}
for i = 2, #args do only[args[i]] = true end
-- (whole outfits: every rank's sets, and the Monarchs')
local SETS = {}
for _, g in Looks.GEAR_SETS do
	table.insert(SETS, { id = g.cls .. ":" .. table.find(Looks.RANK_LETTERS, g.rank) .. ":" .. (g.style or 1), name = g.name })
end
for _, cls in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
	for _, g in Looks.crownSets(cls) do
		table.insert(SETS, { id = "crown:" .. g.id, name = g.name })
	end
end
check(#SETS == #Looks.GEAR_SETS + 18, "the ranks' sets and eighteen crowns are looked at too", #SETS)
for field, shot in LookPics.SHOT do
	if next(only) and not only[field] then continue end
	local seen = {}
	for _, o in if field == "set" then SETS else Looks[Looks.listOf(field)] do
		local look = table.clone(Looks.DEFAULT)
		local pic = LookPics.take(field, o.id, look)
		if not pic then
			table.insert(none, field .. " " .. tostring(o.id))
			continue
		end
		made += 1
		local want = {}
		for _, n in shot.keep do want[n] = true end
		for _, n in LIMBS do
			if (pic.model:FindFirstChild(n) ~= nil) ~= (want[n] == true) then
				table.insert(limbs, field .. " " .. tostring(o.id) .. ": " .. n)
			end
		end
		local cam = pic.frame:FindFirstChildOfClass("Camera")
		local tan = math.tan(math.rad(cam.FieldOfView / 2))
		local sig, cx, cy, n, inside, all = {}, 0, 0, 0, 0, 0
		for _, p in pic.model:GetDescendants() do
			if not p:IsA("BasePart") then continue end
			table.insert(sig, string.format("%s %.2f %.2f %.2f %.2f %.2f %.2f %s", tostring(p:GetAttribute("GarbMesh") or p.Name), p.Size.X, p.Size.Y, p.Size.Z, p.CFrame.Position.X, p.CFrame.Position.Y, p.CFrame.Position.Z, tostring(p.Color)))
			local at = cam.CFrame:PointToObjectSpace(p.CFrame.Position)
			all += 1
			if at.Z < 0 and math.abs(at.Y) < -at.Z * tan * 1.05 and math.abs(at.X) < -at.Z * tan * 1.3 then inside += 1 end
		end
		if inside < all * 0.3 then table.insert(out, string.format("%s %s: %d of %d pieces in the picture", field, tostring(o.id), inside, all)) end
		table.sort(sig)
		local s = table.concat(sig, "\n")
		-- (a mouth "from the mood" is one of the others, by its name)
		if seen[s] and o.id ~= "auto" and seen[s] ~= "auto" then table.insert(same, field .. ": " .. seen[s] .. " = " .. tostring(o.id)) end
		seen[s] = tostring(o.id)
		do
			local n = 0
			if shot.lite then
				n = GarbFar.triangles(GarbFar.read(pic.model), 1)
			else
				for _, p in pic.model:GetChildren() do
					local e = p:GetAttribute("GarbMesh") and Garb.row(p:GetAttribute("GarbMesh"))
					n += if e then e[6] else 0
				end
			end
			cost[field] = cost[field] or {}
			table.insert(cost[field], n)
		end
		if args[1] then
			local parts, hide = {}, {}
			local k = 4.7 * 0.86 / 2 / tan
			local dist = (cam.CFrame.Position - (shot.at or V3.new(0, 4.6, 0))).Magnitude
			for _, p in pic.model:GetDescendants() do
				if p:IsA("BasePart") and p:GetAttribute("GarbBody") then hide[p:FindFirstChild("Fit").Part0.Name] = true end
			end
			local zoom = k / dist
			if shot.lite == true then
				local read = GarbFar.read(pic.model)
				for limb, g in GarbFar.join(read, 1) do
					local at = cam.CFrame:Inverse() * read.limbs[limb].CFrame
					for lane, j in g do
						local pos = {}
						for i, v in j.pos do
							local w = at * v
							pos[i] = { r5(w.X * zoom), r5(w.Y * zoom + 2.95), r5((w.Z + dist) * zoom) }
						end
						table.insert(parts, { n = "Far" .. limb, cf = { 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1 }, s = { 1, 1, 1 }, c = { 1, 1, 1 }, m = if lane == 2 then "Neon" else "SmoothPlastic", mesh = { pos, j.col, j.tri } })
					end
				end
				for _, n in LIMBS do hide[n] = true end
				hide.Head = nil
			end
			for _, p in pic.model:GetDescendants() do
				if shot.lite == true and p.Name ~= "Head" then continue end
				if not p:IsA("BasePart") or (hide[p.Name] and p.Parent == pic.model) then continue end
				local g = p:GetAttribute("GarbMesh")
				if p:GetAttribute("GarbClear") or (not g and p.Transparency > 0.97) then continue end
				local cf = cam.CFrame:Inverse() * p.CFrame
				local c = { cf:GetComponents() }
				c[1], c[2], c[3] = c[1] * zoom, c[2] * zoom + 2.95, (c[3] + dist) * zoom
				for i, x in c do c[i] = r5(x) end
				local sm = p:FindFirstChildWhichIsA("SpecialMesh")
				table.insert(parts, { n = p.Name, cf = c, s = { r5(p.Size.X * zoom), r5(p.Size.Y * zoom), r5(p.Size.Z * zoom) }, c = { r5(p.Color.R), r5(p.Color.G), r5(p.Color.B) }, m = p.Material.Name, t = 0, r = 0, garb = g, tint = p:GetAttribute("GarbTint"), sh = if g then nil elseif sm then sm.MeshType.Name elseif p:IsA("Part") then p.Shape.Name else "Block" })
			end
			table.insert(cells, { label = o.name, parts = parts })
		end
		pic.frame:Destroy()
	end
end
check(#none == 0, string.format("%d options have a picture", made), none)
check(#limbs == 0, "each shows only the limbs it's about", limbs)
check(#out == 0, "and they are inside the picture", out)
check(#same == 0, "no two options of a field look the same", same)
local heavy = {}
for field, list in cost do
	table.sort(list, function(a, b) return a > b end)
	local page = 0
	for i = 1, 12 do page += list[i] or 0 end
	print(string.format("          %-10s %6d triangles for its twelve heaviest", field, page))
	if page > 62000 then table.insert(heavy, field .. ": " .. page) end
end
check(#heavy == 0, "a page of twelve is light enough on the lowest graphics step", heavy)
if args[1] then
	fs.writeFile(args[1], serde.encode("json", cells))
	print("scene: " .. #cells)
	process.exit(0)
end

print("4. a list of them")
do
	local look = table.clone(Looks.DEFAULT)
	local get = function() return look end
	-- (the harness measures nothing: a slot marked Far is one scrolled away)
	LookPics.onScreen = function(f) return f:GetAttribute("Far") ~= true end
	local page = I.new("Frame")
	local function list(n)
		local out = {}
		for i = 1, n do
			local b = I.new("TextButton")
			b.Parent = page
			b:SetAttribute("Far", i > 12)
			LookPics.tile(b, "hair", Looks.HAIR[i + 1].id, get, { name = Looks.HAIR[i + 1].name, why = if i == 2 then "2 Mana" else nil })
			b.PictureBox:SetAttribute("Far", i > 12)
			table.insert(out, b)
		end
		return out
	end
	local slots = list(60)
	for _ = 1, 40 do LookPics.step() end
	local s = LookPics.stats()
	check(s.slots == 60 and s.pictures == 12, string.format("60 haircuts in a list, 12 on the screen: %d pictures", s.pictures))
	check(slots[2].OptionName.Text == Looks.HAIR[3].name and slots[2].PictureBox.Foot.Why.Text == "2 Mana" and slots[1].PictureBox:FindFirstChild("Foot") == nil, "each has its name under the picture; a locked one its price on the picture's foot")
	do
		-- (a piece made for one haircut is shown on it, whatever you wear)
		local m = LookPics.figure("headwear", "sable_rings", { hair = "k_buzz", hairDye = "jet", skin = "light" })
		local rings, braid = false, false
		for _, p in m:GetChildren() do
			local g = tostring(p:GetAttribute("GarbMesh"))
			rings, braid = rings or string.find(g, "^sable_rings") ~= nil, braid or string.find(g, "^hair_braid%.") ~= nil
		end
		check(rings and braid, "the plait's gold rings are shown on the long braid")
	end
	local first = slots[1].PictureBox:FindFirstChild("Picture")
	LookPics.hold()
	page:ClearAllChildren()
	slots = list(60)
	check(slots[1].PictureBox:FindFirstChild("Picture") == first, "the list made again: the same pictures go back into it")
	look.hairDye = "pink"
	LookPics.changed()
	check(LookPics.stats().pictures == 0, "another hair color: they're taken again")
	for _ = 1, 40 do LookPics.step() end
	check(LookPics.stats().pictures == 12, "in the new color")
	page:ClearAllChildren()
	LookPics.step()
	check(LookPics.stats().slots == 0, "the list gone: nothing left")
end
print("5. armor and charms: each shows on the body and has its own picture")
do
	process.env.LIFESIM_GAME = "BitLeveling"
	local gear = Loader.pack(shared).gear
	local OneLook, R6Rig = Loader.require(shared.Hunter.OneLook), Loader.require(shared.Hunter.R6Rig)
	local ItemPreview = Loader.require(client.UI.ItemPreview)
	local function pieces(m)
		local out = {}
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and (p:GetAttribute("GarbMesh") or p.Transparency < 0.99) then
				table.insert(out, string.format("%s %s %.2f %.2f", tostring(p:GetAttribute("GarbMesh") or p.Name), tostring(p.Color), p.Size.X, p.CFrame.Position.Y))
			end
		end
		table.sort(out)
		return table.concat(out, "\n")
	end
	local function body(g) return pieces(R6Rig.build(Looks.DEFAULT, OneLook.opts({ rank = 6, class = "fighter", gear = g }))) end
	local bare = body({})
	local unseen, twins, nopic, seen, n = {}, {}, {}, {}, 0
	for id, g in gear do
		if type(g) ~= "table" or g.wearable or (g.slot ~= "armor" and g.slot ~= "charm") then continue end
		n += 1
		local on = body({ [g.slot] = id })
		if on == bare then table.insert(unseen, g.name) end
		if g.slot == "armor" then
			if seen[on] then table.insert(twins, g.name .. " = " .. seen[on]) end
			seen[on] = g.name
		end
		if n % 4 == 0 or g.slot == "armor" or Accessories.GEAR_LOOK[id] then
			local screen = I.new("ScreenGui")
			local h = ItemPreview.has(id) and ItemPreview.item(screen, id, {})
			local m = h and h.viewport:FindFirstChildOfClass("Model")
			if not h or h.fallback or not m or pieces(m) == "" then table.insert(nopic, g.name) end
			screen:Destroy()
		end
	end
	check(#unseen == 0, n .. " armors and charms: all show when you wear them", unseen)
	check(#twins == 0, "no two armors look the same", twins)
	check(#nopic == 0, "and each has its picture in the shop and the bag", nopic)
end
print("6. an item is whole or a mark: while its meshes are made, when they're late, and where they can't be made")
do
	local ItemPreview = Loader.require(client.UI.ItemPreview)
	local FigureReady = Loader.require(client.FigureReady)
	local GarbC, KitD = Loader.require(shared.Hunter.GarbClient), Loader.require(shared.Hunter.KitFromData)
	local Weapons = Loader.require(shared.Hunter.Weapons)
	local wasState, wasArms, wasReady, wasFailed = KitD.state, KitD.arms, GarbC.ready, GarbC.failed
	local function shows(h)
		local vp, mark = h.viewport, h.frame:FindFirstChild("SlotMark")
		local model = vp:FindFirstChildOfClass("Model")
		if vp.ImageTransparency >= 1 or not vp.Visible then
			return if mark then "mark" else "NOTHING"
		end
		if mark then return "BOTH" end
		local seen, blocks = 0, 0
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				if p:GetAttribute("KitWeapon") and not p:GetAttribute("Dressed") and not p:GetAttribute("MeshFine") then blocks += 1 end
				if p.Transparency < 0.99 and p.Name ~= "Stand" then seen += 1 end
			end
		end
		return if blocks > 0 then "BLOCKS" elseif seen == 0 then "EMPTY" else "model"
	end
	local function meshes(state, ready, failed)
		KitD.state = function() return state end
		KitD.arms = function() return state ~= "failed" end
		GarbC.ready, GarbC.failed = ready, failed
	end
	local screen = I.new("ScreenGui")
	local arms, byFamily = {}, {}
	for id, w in Weapons.byId do
		if not byFamily[w.family] then
			byFamily[w.family] = true
			table.insert(arms, "w_" .. id .. "_3")
		end
	end
	local wears, slots = {}, {}
	for _, w in Loader.require(shared.Hunter.Wearables).byId do
		slots[w.slot] = (slots[w.slot] or 0) + 1
		if slots[w.slot] <= 4 then table.insert(wears, w.id) end
	end
	for id, g in Loader.pack(shared).gear do
		if type(g) == "table" and g.slot == "armor" and not g.wearable then table.insert(wears, id) end
	end
	local function all(list, want, doing)
		local bad = {}
		for _, id in list do
			if ItemPreview.has(id) then
				local h = ItemPreview.item(screen, id, {})
				if doing then doing(h) end
				local got = shows(h)
				if not want[got] then table.insert(bad, id .. ": " .. got) end
				h.destroy()
			end
		end
		ItemPreview.look()
		return bad
	end
	meshes("building", true, false)
	local bad = all(arms, { mark = true, model = true })
	check(#bad == 0, #arms .. " kinds of weapon: a mark until its meshes are laid, never its plain blocks", bad)
	bad = all(wears, { mark = true, model = true })
	check(#bad == 0, #wears .. " armors, boots and other things you wear: the same", bad)
	local function lay(h)
		for _, p in h.viewport:GetDescendants() do
			if p:IsA("BasePart") then
				if p:GetAttribute("KitWeapon") then p:SetAttribute("Dressed", true) p.Transparency = 0 end
				if p:GetAttribute("GarbMesh") then p:SetAttribute("GarbDressed", true) p.Transparency = 0 end
			end
		end
		ItemPreview.look()
	end
	bad = all(arms, { model = true }, lay)
	for _, b in all(wears, { model = true }, lay) do table.insert(bad, b) end
	check(#bad == 0, "laid: the model takes the mark's place", bad)
	local patience = ItemPreview.PATIENCE
	ItemPreview.PATIENCE = -1
	bad = all(arms, { model = true }, function() ItemPreview.look() end)
	check(#bad == 0, "they don't come: the weapon is built from its family's parts", bad)
	bad = all(wears, { mark = true, model = true }, function() ItemPreview.look() end)
	check(#bad == 0, "and clothes keep their mark", bad)
	ItemPreview.PATIENCE = patience
	meshes("failed", false, true)
	bad = all(arms, { model = true })
	check(#bad == 0, "a device that makes no meshes: weapons from their family's parts at once", bad)
	bad = all(wears, { mark = true, model = true })
	check(#bad == 0, "and a mark for clothes, never an empty frame", bad)
	check(ItemPreview.look() == 0, "nothing waits for a window that is gone")
	KitD.state, KitD.arms, GarbC.ready, GarbC.failed = wasState, wasArms, wasReady, wasFailed
	screen:Destroy()
end
print(if fails == 0 then "ALL OK" else fails .. " FAILED")
if fails > 0 then process.exit(1) end
