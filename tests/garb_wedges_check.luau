--!nocheck
--[[
	SOMEBODY WITHOUT ONE MESH (Hunter/GarbWedges): lune run tests/garb_wedges_check
	Monarchs' sets, Hunters of every class and people from the street, each in 450, 180, 120 and 40 of
	Roblox's own parts and in half of each (the lowest graphics step): never more than that, no limb bare, hair over the
	head and nothing before the eyes, nothing far from the body that isn't there in the real shape,
	every part one of Roblox's own shapes, welded, weightless and in nobody's way. Then a street of twenty.
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local Lib = require("./pose_lib")
local shared: any = Lib.setup()
local V3 = roblox.Vector3
local Looks = Loader.require(shared.Hunter.Looks)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local Garb = Loader.require(shared.Hunter.Garb)
local GarbFar = Loader.require(shared.Hunter.GarbFar)
local GarbWedges = Loader.require(shared.Hunter.GarbWedges)
GarbFar.use(Garb.row, Garb.bend)
local fails = 0
local function check(ok: any, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then fails += 1 end
end

local people = {}
-- (the Monarchs' sets, where the game has them)
local LORDS = if shared.Hunter:FindFirstChild("Invasion") then { "corrow", "isaura", "marrowen", "saverne" } else {}
for i, lord in LORDS do
	for k, class in { "fighter", "mage", "tanker", "assassin", "ranger", "healer" } do
		if (i + k) % 3 ~= 0 then continue end
		-- (what a fallen Monarch leaves behind: Hunter/Invasion/Regalia, the ids Hunter/Accessories knows it by)
		local base = "acc_" .. lord .. "_" .. class .. "_"
		local look = Looks.forPerson("lord" .. i .. k, nil, { class = class, rank = 6 })
		table.insert(people, { name = lord .. "'s " .. class, look = look, opts = { class = class, npc = true, weapon = false, accessories = { base .. "shoulders", base .. "arms", base .. "chest", base .. "legs" } } })
	end
end
for i, class in { "fighter", "mage", "tanker", "assassin", "ranger", "healer" } do
	table.insert(people, { name = "a Hunter, " .. class, look = Looks.forPerson("wedge" .. i, nil, { class = class, rank = i }), opts = { class = class, rank = i, npc = true, weapon = false } })
end
for i = 1, 8 do
	table.insert(people, { name = "someone in the street " .. i, look = Looks.forPerson("street" .. i, nil, { civilian = true }), opts = { civilian = true, npc = true, weapon = false } })
end

-- where a part ends, in the space of its limb: its corners; a ball's and a rod's round sides
local function corners(q: any): { any }
	local out, h = {}, q.size / 2
	if q.shape == "Ball" then
		for _, v in { V3.new(1, 0, 0), V3.new(0, 1, 0), V3.new(0, 0, 1) } do
			-- (as far as it goes along each of the limb's own ways)
			local l = q.cf:VectorToObjectSpace(v) * h
			local at = q.cf:VectorToWorldSpace(if l.Magnitude > 1e-6 then l.Unit * h else l)
			table.insert(out, q.cf.Position + at)
			table.insert(out, q.cf.Position - at)
		end
		return out
	end
	local round = if q.shape == "Cylinder" then 0.7071 else 1
	for x = -1, 1, 2 do
		for y = -1, 1, 2 do
			for z = -1, 1, 2 do
				if (q.shape == "Wedge" and y == 1 and z == -1) or (q.shape == "CornerWedge" and y == 1 and (x == -1 or z == 1)) then continue end
				table.insert(out, q.cf * V3.new(x * h.X, y * h.Y * round, z * h.Z * round))
			end
		end
	end
	return out
end
local SHAPES = { Block = true, Wedge = true, CornerWedge = true, Ball = true, Cylinder = true }
local LIMBS = { "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
local over, bare, eyes, bald, far, odd = {}, {}, {}, {}, {}, {}
local most = { [450] = 0, [180] = 0, [120] = 0, [40] = 0 }
for _, e in people do
	local rig = R6Rig.build(e.look, e.opts)
	local look = GarbFar.read(rig)
	-- (how far each limb's own shapes go)
	local lo, hi = {}, {}
	local hat = false
	for _, b in look.bits do
		local p, h = b.cf.Position, b.size / 2
		-- (turned pieces: the half of their longest way, all round)
		local r = if math.abs(b.cf.UpVector.Y) > 0.999 then V3.new(math.max(h.X, h.Z), h.Y, math.max(h.X, h.Z)) else V3.new(h.Magnitude, h.Magnitude, h.Magnitude)
		lo[b.limb] = (lo[b.limb] or p - r):Min(p - r)
		hi[b.limb] = (hi[b.limb] or p + r):Max(p + r)
		if b.limb == "Head" and string.sub(b.shape, 1, 5) ~= "hair_" and not string.find(b.shape, "^f%l_") then hat = true end
	end
	for _, n in { 450, 180, 120, 40, 225, 90, 60, 20 } do
		local list = GarbWedges.plan(look, n)
		local tag = e.name .. " in " .. n
		if #list > n then table.insert(over, tag .. ": " .. #list) end
		if most[n] then most[n] = math.max(most[n], #list) end
		local has, hair = {}, 0
		for _, q in list do
			has[q.limb] = true
			if not SHAPES[q.shape] or math.min(q.size.X, q.size.Y, q.size.Z) <= 0 or q.size.Magnitude ~= q.size.Magnitude then table.insert(odd, tag) end
			-- (a ball's round end goes a little past what it stands for; a lock's is still hair)
			local r = if q.shape ~= "Ball" then 0.16 elseif q.limb == "Head" then 0.3 else 0.22
			for _, c in corners(q) do
				local a, b = lo[q.limb], hi[q.limb]
				if a and (c.X < a.X - r or c.Y < a.Y - r or c.Z < a.Z - r or c.X > b.X + r or c.Y > b.Y + r or c.Z > b.Z + r) then
					table.insert(far, string.format("%s, %s %s", tag, q.limb, if process.env.TELL then tostring(a:Min(c) - a) .. tostring(b:Max(c) - b) .. q.shape .. " " .. tostring(q.size) .. " " .. q.color:ToHex() else ""))
					break
				end
			end
			if q.limb == "Head" then
				hair += 1
				if not hat then
					local m = q.cf * V3.new(q.size.X / 2, 0, 0)
					-- (the eyes: Hunter/Face)
					if math.abs(m.X) < 0.36 and m.Y > -0.16 and m.Y < 0.06 and m.Z < -0.5 then table.insert(eyes, tag) end
				end
			end
		end
		for _, l in LIMBS do
			if not has[l] then table.insert(bare, tag .. ": " .. l) end
		end
		if rig:FindFirstChild("HairShell") and hair == 0 then table.insert(bald, tag) end
	end
	-- the parts themselves
	local box, one = GarbWedges.build(rig, 450)
	local n, bad = 0, nil
	for _, p in box:GetChildren() do
		n += 1
		local w = p:FindFirstChildWhichIsA("Weld") or p:FindFirstChildWhichIsA("WeldConstraint")
		if p.CanCollide or p.CanTouch or p.CanQuery or not p.Massless or p.Anchored or not w or not w.Part0 or w.Part0.Parent ~= rig then bad = p.Name end
	end
	if n > 450 or bad or #one < 6 then table.insert(odd, string.format("%s as parts: %d, %s, %d limbs", e.name, n, tostring(bad), #one)) end
	box:Destroy()
	local still = GarbWedges.still(rig, 180)
	for _, p in still:GetChildren() do
		if not p.Anchored or #p:GetChildren() > 1 then
			table.insert(odd, e.name .. " standing still: " .. p.Name)
			break
		end
	end
	still:Destroy()
	rig:Destroy()
end
local function first(l: { string }): string return if #l > 0 then ": " .. #l .. " times, " .. table.concat(l, "; ", 1, math.min(4, #l)) else "" end
check(#over == 0, string.format("%d people: never more parts than asked for (%d of 450, %d of 180, %d of 120, %d of 40 at most)", #people, most[450], most[180], most[120], most[40]) .. first(over))
check(#bare == 0, "no limb is bare" .. first(bare))
check(#bald == 0, "whoever has hair has hair" .. first(bald))
check(#eyes == 0, "nothing is before the eyes" .. first(eyes))
check(#far == 0, "nothing stands out past the real shape" .. first(far))
check(#odd == 0, "every part is one of Roblox's own shapes, welded, weightless and in nobody's way" .. first(odd))
-- the lowest graphics step: half of each
Garb.most = { 0, 3 }
check(GarbWedges.most("you") == 225 and GarbWedges.most("near") == 90 and GarbWedges.most("crowd") == 20, "on the lowest graphics step: half of each")
Garb.most = nil

-- NOTHING IS LEFT OUT: every colour of every garment has a shape of its own (283 had none for a bead, a bell or
-- a lace, and twelve weren't there at all: tools/avatar/garb_wedges.py missing makes what a new piece lacks)
do
	local none, all, whole = {}, 0, 0
	local packs = { Loader.require(shared.Hunter.GarbPack).pieces, Loader.require(shared.Hunter.GarbPack.More).pieces }
	for _, pieces in packs do
		for name, d in pieces do
			-- (a face is drawn in its own simple parts, a body is its limb)
			if string.match(name, "^f%l_") or string.match(name, "^body_") then continue end
			for _, e in d do
				if type(e) ~= "table" then continue end
				all += 1
				local row = GarbWedges.row(name .. "." .. e[1])
				if not row or #row < 4 then
					table.insert(none, name .. "." .. e[1])
				elseif row[4][2] > 1 then
					whole += 1
				end
			end
		end
	end
	check(#none == 0 and whole == 0, string.format("all %d colours of the clothes and jewelry have a shape where no mesh may be built%s", all, if #none > 0 then ", but " .. table.concat(none, ", ", 1, math.min(#none, 12)) else ""))
end

-- A STREET OF TWENTY: you, six near, thirteen further off
do
	local rigs = {}
	for i = 1, 20 do
		local hunter = i % 4 == 0
		rigs[i] = R6Rig.build(Looks.forPerson("twenty" .. i, nil, if hunter then { class = "fighter", rank = i % 6 + 1 } else { civilian = true }), { class = if hunter then "fighter" else nil, rank = if hunter then i % 6 + 1 else nil, civilian = not hunter, npc = true, weapon = false })
	end
	for round = 1, 2 do
		local parts, slowest = 0, 0
		local t0 = os.clock()
		for i, r in rigs do
			local t = os.clock()
			local box = GarbWedges.build(r, GarbWedges.most(if i == 1 then "you" elseif i <= 7 then "near" else "crowd"))
			slowest = math.max(slowest, os.clock() - t)
			parts += #box:GetChildren()
			box:Destroy()
		end
		local ms = (os.clock() - t0) * 1000
		check(parts <= 450 + 6 * 180 + 13 * 40, string.format("a street of twenty%s: %d parts, %.0f ms of work in all (in slices of a few a frame), the longest figure %.0f ms", if round == 2 then ", again" else "", parts, ms, slowest * 1000))
	end
end
print(if fails == 0 then "garb_wedges_check: all ok" else "garb_wedges_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
