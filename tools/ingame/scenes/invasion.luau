--[[
	THE MONARCH INVASION, as somebody in the street sees it: its first form breaks the street, the scene, its second.
		LORD=corrow|isaura|marrowen|saverne     FROM=44: how far off you stand     UP=-6: how high you look
		SECS=12: how long     ZOOM=17: how far behind you the camera is     HOUSE=1: the nearest house falls as well, at second 6
		LOOK=house: one 45 studs off or more falls, and you turn to it; road: the
		road it ran down, from the side, from second 8.6 on     OLD=1: an older build, which has no charge and no stamp     PART=2: from its second form on
]]
local process = require("@lune/process")
local env = process.env
local LORD, FROM = env.LORD or "corrow", tonumber(env.FROM) or 44
local PART = tonumber(env.PART) or 1
local function its(K: any): any
	return K.HL.monarch
end
local house: any, road: any, stood: any = nil, nil, nil
local function where(K: any): any
	if road then
		return road
	elseif house then
		return house.center + K.h.roblox.Vector3.new(0, house.h * 0.4, 0)
	end
	local ev = its(K).ev
	return ev and (ev.root and ev.root.Parent and ev.root.CFrame.Position or ev.home)
end
local did: { [number]: boolean } = {}
local PLAN: { any } = if PART == 1 then { { 0.5, "rush" }, { 3.5, "swing" }, { 6.5, "rush" }, { 9.5, "stamp" } } else { { 14, "rush" }, { 19, "swing" }, { 24, "rush" } }
if env.HOUSE then
	table.insert(PLAN, { 6, "house" })
end
return {
	seconds = tonumber(env.SECS) or (if PART == 1 then 12 else 30), fps = tonumber(env.FPS) or 4, warm = 1.5, seed = 31, far = 1200, farFx = 700,
	hunter = { first = "Isha", class = env.CLASS or "ranger", preset = "typicalA", gender = "f", age = 22 },
	place = { setup = function(K: any)
		local I, h = its(K), K.h
		local V3, CF = h.roblox.Vector3, h.roblox.CFrame
		I.start({ lord = LORD, rank = 6, at = V3.new(tonumber(env.X) or 370, 0.6, tonumber(env.Z) or -222) }) -- (a crossing with brick houses, offices and a yard)
		h.wait(1)
		I.jump("arrival")
		h.wait(0.4)
		local ev = I.ev
		local Map = I.L.Map
		local spot = Map.standSpot(ev.home, FROM, math.rad(tonumber(env.TURN) or 60), 4)
		local at = V3.new(spot.X, ev.floorY + 4, spot.Z)
		K.me.Character:PivotTo(CF.new(at) * CF.Angles(0, math.atan2(at.X - ev.home.X, at.Z - ev.home.Z), 0))
		local hum = K.me.Character:FindFirstChildOfClass("Humanoid")
		stood = at
		hum.MaxHealth *= 60
		hum.Health = hum.MaxHealth
		h.wait(8.4)
		if PART == 2 then
			I.jump("scene")
		end
		print("  the invasion: " .. tostring(ev.phase) .. " at " .. tostring(ev.home))
	end },
	camera = { zoom = tonumber(env.ZOOM) or 17, pitch = tonumber(env.UP) or 3 },
	timeline = { { t = -1.4, look = { at = where, pitch = tonumber(env.UP) or 3, pace = 4 } } },
	step = function(K: any, t: number, _dt: number)
		local I = its(K)
		local ev = I.ev
		if not ev then
			return
		end
		local hum = K.me.Character and K.me.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health < hum.MaxHealth * 0.5 then
			hum.Health = hum.MaxHealth
		end
		if env.LOOK == "road" and t > 8.6 then
			local V3, CF = K.h.roblox.Vector3, K.h.roblox.CFrame
			local mid = ev.home:Lerp(stood, 0.5)
			local way = (stood - ev.home) * V3.new(1, 0, 1)
			local side = V3.new(-way.Z, 0, way.X).Unit * (tonumber(env.SIDE) or 34)
			if not road then
				local at = V3.new(mid.X + side.X, ev.floorY + 4, mid.Z + side.Z)
				K.me.Character:PivotTo(CF.new(at) * CF.Angles(0, math.atan2(at.X - mid.X, at.Z - mid.Z), 0))
			end
			road = V3.new(mid.X, ev.floorY, mid.Z)
		end
		for i, row in PLAN do
			if not did[i] and t >= row[1] and row[2] == "house" then
				did[i] = true
				if env.LOOK == "house" then
					local me = K.me.Character:GetPivot().Position
					for _, b in I.Ruin.near(me, 160) do
						if not house and (b.center - me).Magnitude > 45 and I.Ruin.empty(b) then
							house = b
						end
					end
					print("  it turns to a house " .. tostring(house and (house.center - me).Magnitude) .. " " .. tostring(house and house.h))
					if house then
						I.Ruin.one(ev, house, ev.home, 0)
						return
					end
				end
				print("  a house: " .. tostring(I.Ruin.fell(ev, K.me.Character:GetPivot().Position:Lerp(ev.home, 0.5), 1)))
			elseif not did[i] and t >= row[1] and ev.active and not ev.attack then
				did[i] = true
				I.Monarch.attack(ev, if env.OLD and row[2] == "rush" then "toll" elseif env.OLD and row[2] == "stamp" then "handbells" else row[2], os.clock(), K.me)
				print(string.format("  %.1f %s: %s", t, row[2], ev.phase))
			end
		end
		if t > 0 and math.floor(t) ~= did[-1] then
			did[-1] = math.floor(t) :: any
			local c = I.Smash and I.Smash.count() or {}
			print(string.format("  %2d s %s, cars %s, lamps and trees %s, walls %s, cracks %s, ruins %d", t, ev.phase, tostring(c.cars), tostring(c.props), tostring(c.walls), tostring(c.rifts), I.Ruin.standing()))
		end
	end,
}
