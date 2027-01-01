--[[
	WHERE A BLOW TAKES YOU (client/BlowSteer), on stand-ins with simple motion, 60 frames a second:
		lune run tests/blow_steer_check
	For every family's blows and strings' ends, with a foe ahead, beside you and out of reach:
	  - the body faces the foe by the time the blow lands (within 12 degrees)
	  - it arrives in reach, never past the foe, and is standing still as the blow lands (no slide)
	  - the walk and the turning are given back afterwards, whatever happened (cut short too)
	  - a shot turns you and leaves you where you stand
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local V, CF = roblox.Vector3.new, roblox.CFrame
local fails = 0
local function check(ok: any, what: string, list: { string }?)
	print((if ok then "  ok    " else "  FAIL  ") .. what)
	if not ok then
		fails += 1
		for i = 1, math.min(#(list or {}), 10) do
			print("          " .. (list :: any)[i])
		end
	end
end
Loader.globals = {
	Vector3 = roblox.Vector3, CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum, workspace = { Gravity = 196.2 },
	Instance = { new = function(c)
		return { ClassName = c, Destroy = function(self)
			self.gone = true
		end }
	end },
	game = { GetService = function()
		return {}
	end },
	task = { spawn = function(f, ...)
		f(...)
	end, delay = function() end },
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Grips, Feel, Strings = Loader.require(shared.Hunter.WeaponGrips), Loader.require(shared.Hunter.WeaponFeel), Loader.require(shared.Hunter.ComboStrings)
local Steer = Loader.require(client.BlowSteer)

local function part(at: any): any
	local p: any = { Size = V(2, 2, 1), Anchored = false, Parent = true, AssemblyMass = 12, AssemblyLinearVelocity = V(0, 0, 0), CFrame = CF.new(at) }
	function p.FindFirstChild()
		return nil
	end
	return setmetatable({}, { __index = function(_, k)
		return if k == "Position" then p.CFrame.Position else p[k]
	end, __newindex = p })
end
local function body(at: any, family: string?): any
	local root = part(at)
	local hum: any = { WalkSpeed = 16, AutoRotate = true, FloorMaterial = roblox.Enum.Material.Grass, Health = 100, Parent = true, ChangeState = function() end }
	local m: any = { Parent = true, PrimaryPart = root, root = root, hum = hum }
	function m.FindFirstChild(_, n)
		return if n == "HumanoidRootPart" then root else nil
	end
	function m.FindFirstChildOfClass()
		return hum
	end
	function m.GetAttribute(_, k)
		return if k == "WeaponFamily" then family elseif k == "Size" then 1 else nil
	end
	return m
end
local tracked: any = {}
-- (the real body sizes too: left out of here, a fault in them stopped every turn and step in the game for two days)
Steer.use({ MonsterAnim = { tracked = tracked }, WeaponGrips = Grips, WeaponFeel = Feel, FoeBody = Loader.require(shared.Hunter.FoeBody) })

local turned, reached, slid, past, kept, shots = {}, {}, {}, {}, {}, {}
local n = 0
for _, fam in Grips.FAMILY_LIST do
	local g = Grips.of(fam)
	local tree = Strings.of(fam)
	for _, path in { "L", "LL", "LLL", "LLLL", "H", "LH", "LLH", "LLLH", "HH", "D", "C" } do
		local move = if path == "H" then Strings.heavy(fam, nil, 1) else tree[path]
		local far = g.ranged ~= nil and not move.near
		for _, spot in { V(0, 3, -7), V(4, 3, -5), V(-3, 3, -3), V(1, 3, -11) } do
			n += 1
			local me = body(V(0, 3, 0), fam)
			local foe = body(spot, nil)
			table.clear(tracked)
			tracked[foe] = { root = foe.root }
			local sent = Steer.blow(me, move, { spot.X, spot.Y, spot.Z }, { heavy = path == "H" })
			local t = 0
			local who = string.format("%s %s at %.0f,%.0f", fam, path, spot.X, spot.Z)
			local early = me.root.Position
			while t < move.hit do
				Steer.step(1 / 60)
				local v = me.root.AssemblyLinearVelocity
				me.root.CFrame = me.root.CFrame + V(v.X, 0, v.Z) / 60
				if not (Steer._now() and Steer._now().carry) then
					me.root.AssemblyLinearVelocity = v * 0.8 -- (feet on the floor)
				end
				t += 1 / 60
			end
			local off = foe.root.Position - me.root.Position
			local face = me.root.CFrame.LookVector
			local gap = V(off.X, 0, off.Z).Magnitude
			local dot = face:Dot(V(off.X, 0, off.Z).Unit)
			if sent and dot < math.cos(math.rad(12)) then
				table.insert(turned, string.format("%s: %.0f degrees off", who, math.deg(math.acos(math.clamp(dot, -1, 1)))))
			end
			local reach = move.reach or (Grips.hitbox(fam, path == "H") + (move.more or 0))
			local start = V(spot.X, 0, spot.Z).Magnitude
			if far then
				if (me.root.Position - early).Magnitude > 0.5 and move.does ~= "dash" then
					table.insert(shots, who)
				end
			else
				local lead = move.lead or (if move.light then 3 else 5)
				if start - lead < reach * 0.8 and gap > reach + 1 then
					table.insert(reached, string.format("%s: %.1f away, reaches %.1f", who, gap, reach))
				end
				if gap < math.min(2.2, start - 0.2) then
					table.insert(past, string.format("%s: %.1f from its middle", who, gap))
				end
				local v = me.root.AssemblyLinearVelocity
				if V(v.X, 0, v.Z).Magnitude > 16 and not move.back then -- (one that throws you back does so as it lands)
					table.insert(slid, string.format("%s: still going %.0f as it lands", who, V(v.X, 0, v.Z).Magnitude))
				end
			end
			for _ = 1, 90 do
				Steer.step(1 / 60)
			end
			if me.hum.WalkSpeed ~= 16 or not me.hum.AutoRotate or Steer._now() ~= nil then
				table.insert(kept, who)
			end
			-- (cut short)
			Steer.blow(me, move, nil, nil)
			Steer.step(1 / 60)
			Steer.stop()
			if me.hum.WalkSpeed ~= 16 or not me.hum.AutoRotate then
				table.insert(kept, who .. " (cut short)")
			end
		end
	end
end
print(string.format("  %d blows", n))
check(#turned == 0, "the body faces the foe as the blow lands", turned)
check(#reached == 0, "and has come close enough for it to land", reached)
check(#past == 0, "never through the foe", past)
check(#slid == 0, "nor still sliding as it lands", slid)
check(#shots == 0, "a shot leaves you where you stand", shots)
check(#kept == 0, "walking and turning are yours again afterwards", kept)
-- after a kill the next light blow goes further: from one foe into the next
local short, walks = {}, 0
for _, fam in Grips.FAMILY_LIST do
	local move = Strings.of(fam).L
	if Grips.of(fam).ranged == nil and not move.air then
		local function gapAfter(rush: boolean): number
			local me = body(V(0, 3, 0), fam)
			local foe = body(V(1, 3, -13), nil)
			table.clear(tracked)
			tracked[foe] = { root = foe.root }
			if rush then
				Steer.rush()
			end
			Steer.blow(me, move, { 1, 3, -13 }, {})
			local t = 0
			while t < move.hit do
				Steer.step(1 / 60)
				local v = me.root.AssemblyLinearVelocity
				me.root.CFrame = me.root.CFrame + V(v.X, 0, v.Z) / 60
				t += 1 / 60
			end
			Steer.stop()
			return (foe.root.Position - me.root.Position).Magnitude
		end
		local plain, rushed = gapAfter(false), gapAfter(true)
		walks += 1
		local reach = move.reach or (Grips.hitbox(fam, false) + (move.more or 0))
		if rushed > reach + 1 or rushed > plain - 1 and plain > reach + 1 then
			table.insert(short, string.format("%s: %.1f away after a kill, %.1f without, reaches %.1f, lands at %.2f s", fam, rushed, plain, reach, move.hit))
		end
		Steer._rushOver()
	end
end
check(walks > 5 and #short == 0, "after a kill the next blow reaches a foe 13 studs off", short)
if fails > 0 then
	print("blow_steer_check: " .. fails .. " FAILED")
	process.exit(1)
end
print("blow_steer_check: a blow goes where the foe is")
