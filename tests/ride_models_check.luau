--[[
	WHAT A HUNTER RIDES, ON THE ROAD (client/RideModels, Hunter/Rides, Hunter/MonsterPack).
		lune run tests/ride_models_check
	  1. every ride and every summoner's beast builds, held to the rider, on the ground under it
	  2. the rider's hips are where its seat is: over the ground, inside the model's own length
	  3. rolling, its wheels turn the right way and as far as the road goes by; the rotor spins; a
	     beast's four legs all swing; steering turns the bars; nothing turns that isn't there
	  4. put away in a Gate, at home, in a fight, in the air; back out on the street; and stowed,
	     nothing of it is left and the rider stands as before
	Exit code 1 on any failure.
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I, CF, V3 = roblox.Instance, roblox.CFrame, roblox.Vector3
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local world = I.new("Model")
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = V3, CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	warn = function(...)
		print("        warn", ...)
	end,
	task = { spawn = function() end, delay = function() end, wait = function()
		return 0
	end },
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end, FindFirstChild = function()
				return nil
			end }
		elseif name == "Workspace" then
			return world
		end
		return { GetPlayers = function()
			return {}
		end, RenderStepped = { Connect = function() end } }
	end },
}
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Rides, Kit = Loader.require(shared.Hunter.Rides), Loader.require(shared.Hunter.MonsterKit)
local RideModels = Loader.require(client.RideModels)
RideModels.use(Rides, Kit)
local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end
local function rider(): (any, any, any)
	local ch = I.new("Model")
	ch.Name = "Rider"
	local root = I.new("Part")
	root.Name, root.Size, root.CFrame = "HumanoidRootPart", V3.new(2, 2, 1), CF.new(40, 3, -25) * CF.Angles(0, 0.7, 0)
	root.Parent = ch
	ch.PrimaryPart = root
	local leg = I.new("Part")
	leg.Name, leg.Size = "Right Leg", V3.new(1, 2, 1)
	leg.Parent = ch
	local hum = I.new("Humanoid")
	hum.HipHeight, hum.Health, hum.Sit = 0, 100, false
	hum.Parent = ch
	ch.Parent = world
	return ch, root, hum
end
local function angle(cf: any): number
	return math.acos(math.clamp((cf.RightVector.X + cf.UpVector.Y - cf.LookVector.Z - 1) / 2, -1, 1))
end
local list = {}
for from, id in Rides.MODELS do
	table.insert(list, { from = from, id = id })
end
for from, id in Rides.BEASTS do
	table.insert(list, { from = from, id = id, beast = true })
end
table.sort(list, function(a, b)
	return a.id < b.id
end)
for _, x in list do
	local ch, root, hum = rider()
	ch:SetAttribute(if x.beast then "Mounted" else "RideId", x.from)
	check(RideModels.designOf(ch) == x.id, x.from .. " is " .. x.id)
	local ok, r = pcall(RideModels.on, ch, x.id, true)
	check(ok and r ~= nil, x.id .. ": builds", r)
	if ok and r then
		local seat = Rides.SEAT[x.id]
		local lo, hi, near, far = math.huge, -math.huge, math.huge, -math.huge
		local held, parts = true, 0
		for _, p in r.model:GetDescendants() do
			if p:IsA("BasePart") then
				held = held and not p.Anchored and not p.CanCollide
				if p.Transparency < 1 then
					parts += 1
					local c = p.CFrame
					local h = (math.abs(c.RightVector.Y) * p.Size.X + math.abs(c.UpVector.Y) * p.Size.Y + math.abs(c.LookVector.Y) * p.Size.Z) / 2
					lo, hi = math.min(lo, c.Y - h), math.max(hi, c.Y + h)
					local z = root.CFrame:PointToObjectSpace(c.Position).Z
					near, far = math.min(near, z), math.max(far, z)
				end
			end
		end
		local lift = seat.lift or 0
		lo, hi = lo + lift, hi + lift -- (a Humanoid stands that much higher on it; here nothing lifts it)
		for _, j in r.joints do
			j.Transform = CF.new()
		end
		check(math.abs(lo) < 0.5 or (seat.hover and lo > 1 and lo < 2.5), string.format("%s: on the ground under a standing rider (%.2f)", x.id, lo))
		check(held and parts >= 8 and parts <= 70, string.format("%s: %d plain parts, none in the way of anything", x.id, parts))
		local hips = 2 + lift + (seat.y or 0)
		check(hips > 0.9 and hips < hi and near < 0.2 and far > -0.2, string.format("%s: the rider sits %.1f up, in the middle of it (%.1f to %.1f)", x.id, hips, near, far))
		check(math.abs(hum.HipHeight - lift) < 1e-3 and ch:GetAttribute("Riding") == x.id, x.id .. ": the rider is told")
		-- down the road, turning left
		local gone, dt = 0, 1 / 30
		local least, most = {}, {}
		local rolled = 0
		for k = 1, 60 do
			root.CFrame = root.CFrame * CF.Angles(0, 0.03, 0)
			root.AssemblyLinearVelocity = root.CFrame.LookVector * 24
			local was = r.turn
			local fine, why = pcall(RideModels.step, r, dt)
			if not fine then
				check(false, x.id .. ": moves", why)
				break
			end
			rolled += (was - r.turn) % (math.pi * 2)
			gone += 24 * dt
			for n, j in r.joints do
				local a = angle(j.Transform)
				least[n], most[n] = math.min(least[n] or a, a), math.max(most[n] or a, a)
			end
		end
		local function moves(names: { string }, by: number): string?
			for _, n in names do
				if not r.joints[n] then
					return "no " .. n
				elseif most[n] - least[n] < by and most[n] < by then
					return string.format("%s only %.2f", n, most[n])
				end
			end
			return nil
		end
		local why: string? = nil
		if seat.kind == "hooves" then
			why = moves({ "LegR1", "LegL1", "LegR2", "LegL2" }, 0.25) or moves(if r.joints.Neck then { "Neck", "Body" } else { "Head", "Body" }, 0.02)
		elseif seat.kind == "rotor" then
			why = moves({ "Rotor", "RotorT" }, 1)
		else
			why = moves(if r.joints.Bars then { "WheelF", "WheelB" } else { "WheelFR", "WheelFL", "WheelBR", "WheelBL" }, 1)
				or moves(if r.joints.Bars then { "Bars" } else { "SteerR", "SteerL" }, 0.05)
			check(math.abs(rolled * seat.wheel - gone) < 1, string.format("%s: its wheels roll as far as it goes (%.0f of %.0f studs)", x.id, rolled * seat.wheel, gone))
		end
		check(why == nil, x.id .. ": it moves", why)
		if seat.kind == "hooves" then
			-- a leap: up with the forelegs tucked, down with them out for the ground, and it gives as it lands
			local body = r.joints.Body
			local function fly(vy: number, n: number): (number, number)
				for _ = 1, n do
					root.AssemblyLinearVelocity = root.CFrame.LookVector * 30 + V3.new(0, vy, 0)
					RideModels.step(r, dt)
				end
				return r.joints.LegR1.Transform.LookVector.Y, r.joints.LegR2.Transform.LookVector.Y
			end
			local f1, h1 = fly(70, 14)
			local f2 = fly(-70, 14)
			root.AssemblyLinearVelocity = V3.new(0, 0, 0)
			local low = 0
			for _ = 1, 40 do
				RideModels.step(r, dt)
				low = math.min(low, body.Transform.Position.Y)
			end
			check(f1 > 0.4 and h1 < -0.4 and f2 > 0.4 and low < -0.08 and math.abs(body.Transform.Position.Y) < 0.08, string.format("%s: it leaps, reaches and lands (%.2f %.2f %.2f, gives %.2f)", x.id, f1, h1, f2, low))
		end
		RideModels.off(r)
		check(r.model.Parent == nil and hum.HipHeight == 0 and ch:GetAttribute("Riding") == nil, x.id .. ": put away, the rider stands as before")
	end
	ch:Destroy()
end
-- where it has no place
local ch = rider()
local player: any = { GetAttribute = function()
	return nil
end }
ch:SetAttribute("RideId", "gw_ride_bike")
local out = not RideModels.onFoot(ch, player, 100)
local put = {}
for _, a in { "Dungeon", "InGate", "AtHome", "Guarding" } do
	ch:SetAttribute(a, true)
	if not RideModels.onFoot(ch, player, 100) then
		table.insert(put, a)
	end
	ch:SetAttribute(a, nil)
end
ch:SetAttribute("CombatUntil", 104)
if not RideModels.onFoot(ch, player, 100) or RideModels.onFoot(ch, player, 105) then
	table.insert(put, "CombatUntil")
end
check(out and #put == 0, "ridden in the street; on foot in a Gate, at home, on guard and in a fight", table.concat(put, ", "))
-- it comes running when it's called, runs on when it's left at a run, and a friend sits on the same back
do
	local ch2, root2, hum2 = rider()
	root2.AssemblyLinearVelocity = V3.new(0, 0, 0)
	local r = RideModels.on(ch2, "mount_wolf", true, true)
	local own = r.model.PrimaryPart
	local weld = own:FindFirstChild("RideWeld")
	local function behind(): number
		return (weld.C0.Position - r.sits.Position).Magnitude
	end
	local far, up0 = behind(), hum2.HipHeight
	check(far > 12 and up0 == 0 and ch2:GetAttribute("Riding") == nil and ch2:GetAttribute("RideComes") == true, string.format("called: %.0f studs behind them, and they still stand", far))
	local last, steady = far, true
	for _ = 1, 40 do
		RideModels.step(r, 1 / 60)
		if behind() > last + 1e-3 then
			steady = false
		end
		last = behind()
	end
	check(steady and last < 1e-3 and hum2.HipHeight > 1 and ch2:GetAttribute("Riding") == "mount_wolf" and ch2:GetAttribute("RideComes") == nil, "it runs in under them, and they are up on its back", last)
	-- (whoever sits behind goes with the same back)
	local guest = rider()
	guest:SetAttribute("Behind", 1)
	RideModels.frontOf = function(): any
		return ch2
	end
	root2.AssemblyLinearVelocity = root2.CFrame.LookVector * 30
	local most = 0
	for _ = 1, 60 do
		RideModels.step(r, 1 / 60)
		local front, back = RideModels.saddleOf(ch2), (RideModels.saddleOf(guest))
		local seat = CF.new(0, Rides.BEHIND.up, Rides.BEHIND.back)
		most = math.max(most, ((front * seat).Position - (seat * back).Position).Magnitude)
	end
	check(most < 0.01, "a friend behind moves with the same back", most)
	guest:Destroy()
	local from = own.CFrame.Position
	RideModels.letRun(r, root2.CFrame.LookVector * 40)
	check(RideModels.live[ch2] == nil and hum2.HipHeight == 0 and ch2:GetAttribute("Riding") == nil and #RideModels.loose == 1, "left at a run: they stand on their own feet")
	for _ = 1, 24 do
		RideModels.stepLoose(1 / 60)
	end
	local went = (own.CFrame.Position - from)
	check(went:Dot(root2.CFrame.LookVector) > 10 and math.abs(went.Y) < 3, "and it runs on ahead", went)
	for _ = 1, 24 do
		RideModels.stepLoose(1 / 60)
	end
	check(#RideModels.loose == 0 and r.model.Parent == nil, "then it is gone")
	ch2:Destroy()
end
print(if fails == 0 then "\nride_models_check: all ok" else "\nride_models_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
