--[[
	HOLSTERS (Hunter/Holsters, WeaponGrips.CARRY, WeaponModels.sheathe), on @lune/roblox:
		lune run tests/holster_check            (add -- -v for each one's numbers)
	Every weapon family and every named weapon, put away on a slim, a regular and a heavy body, in
	plain clothes, a long cape and a fur cape: it touches what it lies on (no floating), it doesn't
	sink into the body, it lies along it (a small mean gap), what hangs at a hip is clear of the arm
	that hangs there and of the floor; and drawn again it is back in the hand.
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local verbose = table.find(process.args, "-v") ~= nil
process.env.LIFESIM_PACK = "BitLeveling"
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, Vector2 = roblox.Vector2, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector3 = Vector3,
	CFrame = CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	game = { GetService = function()
		return { FindFirstChild = function() end, IsClient = function()
			return false
		end }
	end },
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local Weapons = Loader.require(shared.Hunter.Weapons)
local WeaponModels = Loader.require(shared.Hunter.WeaponModels)
local WeaponGrips = Loader.require(shared.Hunter.WeaponGrips)
local Holsters = Loader.require(shared.Hunter.Holsters)

local fails = 0
local function check(ok, what, list)
	print((if ok then "  ok    " else "  FAIL  ") .. what)
	if not ok then
		fails += 1
		for i = 1, math.min(#list, 14) do
			print("          " .. list[i])
		end
		if #list > 14 then
			print("          (+" .. #list - 14 .. " more)")
		end
	end
end

local picks, seen = {}, {}
for _, w in Weapons.list do
	if w.kit then
		table.insert(picks, w)
	elseif not seen[w.family] then
		seen[w.family] = true
		table.insert(picks, w)
	end
end
local floating, sunk, off, arm, floor, lost = {}, {}, {}, {}, {}, {}
local n, gapSum = 0, 0
local ARMS = { { cf = CFrame.new(1.5, 0, 0), half = Vector3.new(0.5, 1, 0.5) }, { cf = CFrame.new(-1.5, 0, 0), half = Vector3.new(0.5, 1, 0.5) } }
local function deep(b, q): number
	local l = b.cf:PointToObjectSpace(q)
	return math.min(b.half.X - math.abs(l.X), b.half.Y - math.abs(l.Y), b.half.Z - math.abs(l.Z))
end
for _, body in { { "slim", "none" }, { "regular", "long_cape" }, { "heavy", "none" }, { "heavy", "fur_cape" } } do
	local rig = R6Rig.build({ build = body[1], back = body[2] }, { name = "H", weapon = { base = picks[1].id, stars = 1 } })
	rig.Parent = I.new("Folder")
	local torso = rig:FindFirstChild("Torso")
	for _, w in picks do
		WeaponModels.attach(rig, w.id, 1, false)
		local held = {}
		for _, side in { "Right", "Left" } do
			local wr = rig:FindFirstChild("WeaponWrist" .. side)
			if wr then
				held[side] = wr.CFrame
			end
		end
		if WeaponGrips.of(w.family).carry == "worn" then
			continue
		end
		WeaponModels.sheathe(rig, true)
		local solids = Holsters.solids(rig)
		for side in held do
			local wr = rig:FindFirstChild("WeaponWrist" .. side)
			local j = wr:FindFirstChild(side .. " Carry")
			local tag = string.format("%s (%s, %s) %s %s", w.id, w.family, side, body[1], body[2])
			if not j then
				table.insert(floating, tag .. ": no carry joint")
				continue
			end
			n += 1
			local gap = j:GetAttribute("Gap") or 9
			gapSum += gap
			local near, inside, low, inArm = math.huge, 0, math.huge, 0
			for _, p in rig:GetChildren() do
				local wc = p:IsA("BasePart") and p:GetAttribute("WeaponPiece") and not p:GetAttribute("KitWeapon") and p:FindFirstChildOfClass("WeldConstraint")
				local on = wc and wc.Part0
				if on and on ~= wr and on:GetAttribute("WeaponPivot") and on:FindFirstChildOfClass("Motor6D").Part0 == wr then
					on = wr
				end
				if on == wr then
					local h = p.Size / 2
					for _, sx in { -1, -0.5, 0, 0.5, 1 } do
						for _, sy in { -1, -0.5, 0, 0.5, 1 } do
							for _, sz in { -1, -0.5, 0, 0.5, 1 } do
								local q = torso.CFrame:PointToObjectSpace(p.CFrame:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz)))
								low = math.min(low, q.Y)
								for i, b in solids do
									local d = deep(b, q)
									near = math.min(near, -d)
									if i <= 4 then
										inside = math.max(inside, d)
									end
								end
								for _, b in ARMS do
									inArm = math.max(inArm, deep(b, q))
								end
							end
						end
					end
				end
			end
			if verbose then
				print(string.format("        %-60s %-9s near %.2f gap %.2f deep %.2f low %.2f arm %.2f", tag, tostring(j:GetAttribute("Slot")), near, gap, inside, low, inArm))
			end
			-- (the left of a crossed pair lies over the right)
			if near > (if side == "Left" and held.Right then 0.42 else 0.12) then
				table.insert(floating, string.format("%s: %.2f off what it lies on", tag, near))
			end
			if inside > 0.08 then
				table.insert(sunk, string.format("%s: %.2f into the body", tag, inside))
			end
			if gap > 0.45 then
				table.insert(off, string.format("%s: stands %.2f off on the whole", tag, gap))
			end
			if inArm > 0.24 then
				table.insert(arm, string.format("%s: %.2f into the arm", tag, inArm))
			end
			if low < -3.12 then
				table.insert(floor, string.format("%s: %.2f under the floor", tag, -3 - low))
			end
		end
		WeaponModels.sheathe(rig, false)
		for side, cf in held do
			if (rig:FindFirstChild("WeaponWrist" .. side).CFrame.Position - cf.Position).Magnitude > 0.01 then
				table.insert(lost, w.id)
			end
		end
	end
end
print(string.format("        %d weapons put away, a mean gap of %.2f studs", n, gapSum / n))
check(#floating == 0, "put away, every weapon touches the back, the hip or what is worn there", floating)
check(#sunk == 0, "and never sinks into the body", sunk)
check(#off == 0, "it lies along the body, whatever the build or the cape", off)
check(#arm == 0, "what hangs at a hip is clear of the arm beside it", arm)
check(#floor == 0, "and of the floor", floor)
check(#lost == 0, "drawn again, it is back in the hand", lost)
if fails > 0 then
	process.exit(1)
end
