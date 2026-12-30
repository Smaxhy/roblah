--[[
	LANTERN CANYON, SEEN (BitLeveling, client): a great lantern that catches fire, the thing that comes for the light and
	eats it, a leap from rim to rim. server/HunterLive/SteppeCanyon says when; the lanterns' own color is the server's.

		View.fx(d)     { lit = k }  { come = seconds }  { ate = k, left = n }  { won = true }  { leap = studs }
		View.step(now, dt, eye)   View.away()
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
local Land = require(Shared:WaitForChild("SteppeLand")) :: any

local View: any = {}
local V = Vector3.new
local GOLD, DARK, WIND = Color3.fromRGB(255, 196, 112), Color3.fromRGB(70, 66, 104), Color3.fromRGB(110, 190, 255) -- art: lantern light, the dark that eats it, blue wind

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function sound(name: string, at: any, o: any?)
	pcall(function()
		client("WorldSfx").play(name, at, o or {})
	end)
end
local function fx(f: (any) -> ())
	pcall(function()
		f(client("CombatFx"))
	end)
end
local function banner(a: string, b: string)
	pcall(function()
		client("CityHud").banner(a, b)
	end)
end
local function lampAt(k: any): Vector3?
	local q = Land.CANYON.lamps[tonumber(k) or 0]
	return if q then Land.ORIGIN + V(q.ox, q.oy, q.oz) else nil
end

local rain: { any } = {}
function View.fx(d: any)
	if type(d) ~= "table" then
		return
	end
	local me = Players.LocalPlayer and Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if d.lit then
		local at = lampAt(d.lit)
		if at then
			sound("bell.chime", at, { volume = 1.6, pitch = 0.8 + 0.09 * d.lit })
			fx(function(C)
				C.flash(at, GOLD, 14)
				C.groundRing(at - V(0, 14, 0), GOLD, 40)
			end)
			table.insert(rain, { at = at, till = os.clock() + 1.4, next = 0, color = GOLD, up = 12 })
		end
	elseif d.come then
		sound("wind.night", nil, { volume = 1.4 })
		sound("wind.suck", nil, { volume = 1, pitch = 0.7 })
		banner("Something saw the light", "It comes up out of the canyon")
	elseif d.ate then
		local at = lampAt(d.ate)
		if at then
			sound("frost.shatter", at, { volume = 2, pitch = 0.7 })
			fx(function(C)
				C.flash(at, GOLD, 20)
			end)
			table.insert(rain, { at = at, till = os.clock() + 1.2, next = 0, color = DARK, up = -20 })
		end
		local left = tonumber(d.left) or 0
		banner("It ate a lantern", if left == 0 then "All of them are dark" elseif left == 1 then "One still burns" else left .. " still burn")
	elseif d.won then
		sound("bell.ring", nil, { volume = 1, pitch = 1.2 })
	elseif d.leap and me then
		sound("wind.burst", nil, { volume = 1 })
		fx(function(C)
			C.dust(me.Position - V(0, 2.4, 0), 3.4, 12, Land.C.trail)
			C.groundRing(me.Position - V(0, 2.4, 0), WIND, 18)
		end)
	end
end
-- (sparks that go up from a lantern that was lit, dark ones that fall from one that was eaten)
function View.step(now: number, _dt: number, _eye: Vector3)
	for i = #rain, 1, -1 do
		local q = rain[i]
		if now > q.till then
			table.remove(rain, i)
		elseif now >= q.next then
			q.next = now + 0.08
			fx(function(C)
				local from = q.at + V((math.random() - 0.5) * 8, (math.random() - 0.5) * 6, (math.random() - 0.5) * 8)
				C.sparks(from, q.color, 4, V(0, if q.up > 0 then 1 else -1, 0))
			end)
		end
	end
end
function View.away()
	rain = {}
end

return View
