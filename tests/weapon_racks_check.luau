--[[
	THE WEAPONS ON WALLS AND RACKS (Hunter/WeaponStand, client/WeaponRacks), on the real client:
		lune run tests/weapon_racks_check
	  1. every weapon in the game can hang there: its own model, held by nothing, its upper end at the hook, in
	     front of the wall and never through the floor
	  2. every wall the game builds (the Forge's screen, its street stall, its corner in a room, homes, places, a
	     weapon set out): each hook has a weapon, and each gets its meshes; no wall has a plain bar
	  3. what the server built is drawn by the client near it, drawn again when it changes, gone when far
	  4. where meshes are refused: built from its family's own shapes, never invisible
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Rig = require("../tools/ui/rig")
local h = Rig.boot("pc", { pack = "BitLeveling" })
local fails = 0
local function check(ok: any, what: string, detail: any?)
	if not ok then
		fails += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end
local V, CF, C3 = roblox.Vector3, roblox.CFrame, roblox.Color3

local function main()
	local function new(class: string): any
		return h.wrap(roblox.Instance.new(class))
	end
	local FP = h.require(h.sharedRoot.Hunter.ForgePlace)
	local PI = h.require(h.sharedRoot.Hunter.PlaceInside)
	local HT = h.require(h.sharedRoot.Hunter.HomeThings)
	local Stand = h.require(h.sharedRoot.Hunter.WeaponStand)
	local Weapons = h.require(h.sharedRoot.Hunter.Weapons)
	local Racks = h.require(h.clientRoot.WeaponRacks)
	local Ready = h.require(h.clientRoot.FigureReady)
	-- the corners of what is seen of a weapon, in a space
	local function reach(model: any, space: any): (any, any)
		local lo, hi = V.new(1e9, 1e9, 1e9), V.new(-1e9, -1e9, -1e9)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("WeaponPiece") ~= nil or d:IsA("BasePart") and d.Transparency < 0.95 then
				local at, half = space:ToObjectSpace(d.CFrame), d.Size / 2
				for k = 0, 7 do
					local p = at * V.new(if k % 2 == 0 then half.X else -half.X, if k % 4 < 2 then half.Y else -half.Y, if k < 4 then half.Z else -half.Z)
					lo = V.new(math.min(lo.X, p.X), math.min(lo.Y, p.Y), math.min(lo.Z, p.Z))
					hi = V.new(math.max(hi.X, p.X), math.max(hi.Y, p.Y), math.max(hi.Z, p.Z))
				end
			end
		end
		return lo, hi
	end

	print("1. every weapon can hang there")
	do
		local pen = new("Folder")
		pen.Parent = h.gui
		local hook = CF.new(3, 6, -4)
		local bad = { none = {}, loose = {}, low = {}, high = {}, back = {}, name = {} }
		local n, seen = 0, {}
		for _, w in Weapons.list do
			-- (the plainest and the finest of each family: their models differ most)
			local k = w.family .. (if w.grade >= 5 then "+" else "")
			if seen[k] then
				continue
			end
			seen[k] = true
			n += 1
			local m = Stand.put(pen, w.id, hook, { hang = true, room = 5 })
			if not m then
				table.insert(bad.none, w.id)
				continue
			end
			if m:GetAttribute("WeaponBase") == nil then
				table.insert(bad.name, w.id)
			end
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") and (not d.Anchored or d.CanCollide) or d:IsA("Motor6D") or d:IsA("Trail") or d:IsA("Light") then
					table.insert(bad.loose, w.id .. ":" .. d.Name)
					break
				end
			end
			local lo, hi = reach(m, hook)
			if lo.Y < -5.9 then
				table.insert(bad.low, string.format("%s %.1f", w.id, lo.Y))
			end
			if hi.Y > 3.4 or hi.Y < -1 then
				table.insert(bad.high, string.format("%s %.1f", w.id, hi.Y))
			end
			-- (-Z looks out of the wall: 0.4 behind the hook is the wall's face)
			if hi.Z > 0.4 then
				table.insert(bad.back, string.format("%s %.2f", w.id, hi.Z))
			end
			m:Destroy()
		end
		local function none(list: { string }): (boolean, string)
			return #list == 0, #list .. " of " .. n .. ": " .. table.concat(list, ", ", 1, math.min(8, #list))
		end
		local ok, words = none(bad.none)
		check(ok, "every kind of weapon has a model to hang", words)
		ok, words = none(bad.name)
		check(ok, "each is a weapon the client dresses with its meshes", words)
		ok, words = none(bad.loose)
		check(ok, "nothing on it moves, falls, shines or is in the way", words)
		ok, words = none(bad.low)
		check(ok, "none reaches down through the floor", words)
		ok, words = none(bad.high)
		check(ok, "each hangs from its hook", words)
		ok, words = none(bad.back)
		check(ok, "none is in the wall", words)
		pen:Destroy()
	end

	print("2. every wall the game builds")
	local PLAIN = { GreatBlade = true, WallBlade = true, RackBlade = true, RackGrip = true, BladeGrip = true }
	local function shown(name: string, want: number, build: (any) -> any)
		local vp = new("ViewportFrame")
		vp.Size = roblox.UDim2.fromScale(1, 1)
		vp.Parent = h.gui
		local floor = build(vp) or 0
		h.wait(3)
		local n, whole, low, plain, names = 0, 0, 0, 0, {}
		for _, d in vp:GetDescendants() do
			if d:IsA("Model") and d:GetAttribute("Shown") then
				n += 1
				names[d:GetAttribute("Shown")] = true
				if Ready.whole(d) then
					whole += 1
				end
				if reach(d, CF.new()).Y < floor - 0.1 then
					low += 1
				end
			elseif d:IsA("BasePart") and PLAIN[d.Name] then
				plain += 1
			end
		end
		local kinds = 0
		for _ in names do
			kinds += 1
		end
		check(n == want and whole == n and low == 0 and plain == 0 and kinds == n, string.format("%s: %d real weapons, none twice", name, want), string.format("%d there, %d whole, %d through the floor, %d plain bars, %d kinds", n, whole, low, plain, kinds))
		vp:Destroy()
	end
	local function draw(root: any, vp: any)
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("Hang") then
				for _, e in Stand.onRack(d) do
					Racks.hang(vp, e.id, e.at, { hang = e.hang, room = e.room })
				end
			end
		end
	end
	for t = 1, 3 do
		shown("the Forge's wall, tier " .. t, ({ 3, 5, 6 })[t], function(vp)
			local set = FP.forge(vp, CF.new(), t, { lights = false })
			Racks.fill(set.model, set.hooks, Stand.pick(#set.hooks, { set = set.kind, grade = t + 2, seed = 7 + t }), { room = set.drop })
			return 0
		end)
		shown("its street stall, tier " .. t, 3 + t, function(vp)
			local set = FP.stall(vp, CF.new(), t, { lights = false })
			Racks.fill(set.model, set.hooks, Stand.pick(#set.hooks, { set = "wall", grade = t + 2, seed = 20 + t }), { room = set.drop })
			return 0
		end)
		shown("its corner of a room, tier " .. t, t, function(vp)
			local set = FP.stall(vp, CF.new(), t, { room = true, lights = false })
			Racks.fill(set.model, set.hooks, Stand.pick(#set.hooks, { set = "wall", grade = t + 2, seed = 30 + t }), { room = set.drop })
			return 0
		end)
	end
	for _, side in { -1, 1 } do
		shown("a rack in a place of yours, side " .. side, 3, function(vp)
			local m = new("Model")
			m.Parent = vp
			PI.F.rackOf(PI.pen(m, CF.new()), 0, 0, side, C3.fromRGB(176, 92, 70), 3)
			draw(m, vp)
			return 0
		end)
	end
	local mine = { "w_starfall_edge_3", "w_heavenrend_2", "w_iron_sword_1" }
	shown("the rack at home", 3, function(vp)
		local m = new("Model")
		m.Parent = vp
		HT.put("gearrack", PI.pen(m, CF.new()), HT.STYLE[3], { arms = mine, grade = 4 })
		local rack: any = nil
		for _, d in m:GetDescendants() do
			if d:GetAttribute("Hang") then
				rack = d
			end
		end
		check(rack and string.find(rack:GetAttribute("Hang"), mine[1], 1, true) ~= nil and string.find(rack:GetAttribute("Hang"), mine[2], 1, true) ~= nil, "your own hang there first", rack and rack:GetAttribute("Hang"))
		draw(m, vp)
		return 0
	end)
	shown("a weapon of yours, set out", 1, function(vp)
		local m = PI.standing(vp, CF.new(), "w_starfall_edge_3", {})
		draw(m, vp)
		return 0
	end)

	print("3. what the server built")
	do
		local W = h.wrap(h.dm:GetService("Workspace"))
		local part = new("Part")
		part.Name, part.Size, part.Anchored = "RackFrame", V.new(6, 6, 0.4), true
		part.CFrame = CF.new(0, 3, 0)
		part.Parent = W
		Stand.fit(part, { CF.new(-1.6, 2.6, -0.5), CF.new(0, 2.6, -0.5), CF.new(1.6, 2.6, -0.5) }, { set = "wall", grade = 3, seed = 9 }, { room = 5 })
		check(part:HasTag(Stand.TAG) and #Stand.onRack(part) == 3, "a rack says what hangs on it")
		Racks.racks[part] = {}
		local function drawn(): (number, string)
			local box = W:FindFirstChild("RackWeapons")
			local n, ids = 0, {}
			for _, d in box and box:GetDescendants() or {} do
				if d:IsA("Model") and d:GetAttribute("Shown") then
					n += 1
					table.insert(ids, d:GetAttribute("Shown"))
				end
			end
			return n, table.concat(ids, "|")
		end
		Racks.look(V.new(0, 5, -20))
		h.wait(2)
		local n, first = drawn()
		check(n == 3, "near it: three weapons", n)
		local box = W:FindFirstChild("RackWeapons")
		check(box and box:GetAttribute("ClientScene") == true, "dressed whole, as this client's own")
		Stand.change(part, { "w_heavenrend_2" })
		Racks.look(V.new(0, 5, -20))
		local n2, second = drawn()
		check(n2 == 3 and second ~= first and string.find(second, "w_heavenrend_2", 1, true) ~= nil, "what hangs there changes: drawn again", second)
		Racks.look(V.new(0, 5, -900))
		check((drawn()) == 0, "far away: nothing", (drawn()))
		Racks.look(V.new(0, 5, -20))
		part:Destroy()
		Racks.look(V.new(0, 5, -20))
		check((drawn()) == 0, "the place is gone: its weapons too", (drawn()))
	end

	print("4. where meshes are refused")
	do
		local real = Ready.refused
		Ready.refused = function()
			return true
		end
		local vp = new("ViewportFrame")
		vp.Parent = h.gui
		local bad = {}
		for i, id in Stand.pick(12, { set = "hang", grade = 6, seed = 3 }) do
			local m = Racks.hang(vp, id, CF.new(i * 3, 6, 0), { hang = true, room = 5 })
			local n = 0
			for _, d in m and m:GetDescendants() or {} do
				if d:IsA("BasePart") and d.Transparency < 0.9 then
					n += 1
				end
			end
			if n < 2 then
				table.insert(bad, id .. " " .. n)
			end
		end
		check(#bad == 0, "each is built from its family's own shapes and is there to see", table.concat(bad, ", "))
		vp:Destroy()
		Ready.refused = real
	end
end

local fault: string? = "it never ended"
Rig.run(h, function()
	local ok, err = pcall(main)
	fault = if ok then nil else tostring(err)
end)
check(fault == nil, "it ran to its end", fault)
print(if fails == 0 then "weapon_racks_check: all good" else "weapon_racks_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
