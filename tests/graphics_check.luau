--[[
	THE GRAPHICS SETTING (client/Graphics): Auto, Low, Medium, High.
		lune run tests/graphics_check

	  1. Auto's choice from a frame time: under about 30 a second Low, under about 48 Medium
	  2. each level turns the knobs it says: effects, cloth, shake, sprint zoom, kit meshes
	  3. the world pass on real instance types: an emitter's rate, a light's range and shadows,
	     a small part's shadow; back to what it was on High
	  4. the crowd: only citizens and cars are ever thinned, never a monster, a Hunter or a boss
	  5. the setting is on the Settings sheet and the server keeps it
	Exit code 1 on any failure.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local I = roblox.Instance

local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end

local ws = I.new("Workspace")
local lighting = { GlobalShadows = true }
local signal = { Connect = function()
	return { Disconnect = function() end }
end }
Loader.globals.Vector3, Loader.globals.CFrame, Loader.globals.Color3 = roblox.Vector3, roblox.CFrame, roblox.Color3
Loader.globals.Instance, Loader.globals.Enum = roblox.Instance, roblox.Enum
Loader.globals.game = { GetService = function(_, name)
	if name == "Workspace" then
		return ws
	elseif name == "Lighting" then
		return lighting
	elseif name == "Players" then
		return { LocalPlayer = nil, GetPlayerFromCharacter = function()
			return nil
		end }
	elseif name == "RunService" then
		return { Heartbeat = signal, RenderStepped = signal }
	end
	return {}
end }
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local okG, G = pcall(Loader.require, client.Graphics)
check(okG, "client/Graphics loads", G)
if not okG then
	process.exit(1)
end

print("1. Auto's choice")
check(G.pick(1 / 60) == "high" and G.pick(1 / 40) == "medium" and G.pick(1 / 24) == "low", "60 frames a second: High; 40: Medium; 24: Low")
check(G.pick(1 / 30) == "low" and G.pick(1 / 48) == "medium" and G.pick(1 / 49) == "high", "the edges: 30 is Low, 48 is Medium")

print("2. the knobs")
local P = G.PROFILE
check(P.low.fx < P.medium.fx and P.medium.fx < P.high.fx and P.low.fxLights == false, "fewer particles each step down, and no flashing lights on Low")
check(P.low.rigid == 0 and P.low.chains < P.medium.chains and P.medium.chains < P.high.chains, "simpler cloth: no rigid pieces on Low")
check(P.low.shake == 0 and P.low.fov == 0 and P.high.shake == 1 and P.high.fov > 0, "Low: no camera shake, no sprint zoom")
check(P.low.kit < P.medium.kit and P.medium.kit < 1 and P.low.crowd < P.medium.crowd and P.medium.crowd < 1, "fewer kit meshes and a thinner far crowd each step down")
check(P.low.shadows == "none" and P.medium.shadows == "big" and P.high.shadows == "all", "shadows: all, the big parts only, none")
local Fx3D = Loader.require(client.UI.Fx3D)
Fx3D.setQuality("full")
G.set("low")
check(G.level == "low" and G.applied == "low" and Fx3D.scale == P.low.fx and Fx3D.lights == false and lighting.GlobalShadows == false, "set to Low: the effects' scale and lights follow, the sun's shadows go")
G.set("high")
check(Fx3D.scale == 1 and Fx3D.lights == true and lighting.GlobalShadows == true, "back to High: all of it back")
Fx3D.setQuality("lite")
G.set("high")
check(Fx3D.scale <= 0.45 and Fx3D.lights == false, "the player's own Lite effects still win on High")
Fx3D.setQuality("full")
G.set("nonsense")
check(G.level == "auto", "anything else is Auto")

print("3. the world pass")
do
	local part = I.new("Part")
	part.Size = roblox.Vector3.new(1, 1, 2)
	part.CastShadow = true
	local big = I.new("Part")
	big.Size = roblox.Vector3.new(20, 8, 2)
	local e = I.new("ParticleEmitter")
	e.Rate = 50
	local lamp = I.new("PointLight")
	lamp.Range, lamp.Shadows = 8, true
	local flood = I.new("SpotLight")
	flood.Range, flood.Shadows = 40, true
	for _, d in { part, big, e, lamp, flood } do
		G.fit(d, P.low)
	end
	check(math.abs(e.Rate - 50 * P.low.particles) < 1e-4, "Low: an emitter gives fewer particles", e.Rate)
	check(lamp.Enabled == false and flood.Enabled == true and flood.Shadows == false and math.abs(flood.Range - 40 * P.low.lightRange) < 1e-3, "Low: small lamps go out, big lights reach less far and cast no shadows")
	check(part.CastShadow == false and big.CastShadow == false, "Low: no part casts a shadow")
	for _, d in { part, big, e, lamp, flood } do
		G.fit(d, P.medium)
	end
	check(part.CastShadow == false and big.CastShadow == true and lamp.Enabled == true and flood.Shadows == true and math.abs(e.Rate - 50 * P.medium.particles) < 1e-4, "Medium: small parts cast none, big ones do; the lamps are back")
	for _, d in { part, big, e, lamp, flood } do
		G.fit(d, P.high)
	end
	check(part.CastShadow == true and e.Rate == 50 and lamp.Range == 8 and lamp.Shadows == true and flood.Range == 40, "High: everything as it was built")
end

print("4. the crowd")
do
	local function person(attrs: any, prompt: boolean?): any
		local m = I.new("Model")
		I.new("Humanoid").Parent = m
		for k, v in attrs do
			m:SetAttribute(k, v)
		end
		if prompt then
			I.new("ProximityPrompt").Parent = m
		end
		return m
	end
	local car = I.new("Model")
	car.Name = "TrafficCar"
	check(G.isCrowd(car) and G.isCrowd(person({})), "a car and a citizen can be thinned")
	check(not G.isCrowd(person({ Kind = "goblin" })) and not G.isCrowd(person({ NpcHunter = true })) and not G.isCrowd(person({ Boss = true })) and not G.isCrowd(person({ Rank = 3 })) and not G.isCrowd(person({ Incident = 4 })) and not G.isCrowd(person({ NeedsEscort = true })), "never a monster, an NPC Hunter, a boss, a ranked Hunter, a raid's responder or someone waiting to be led out")
	check(not G.isCrowd(person({}, true)), "nor anyone you can talk to")
end

print("5. the setting")
do
	local settings = fs.readFile("src/client/UI/Settings.luau")
	local server = fs.readFile("src/server/init.luau")
	local app = fs.readFile("src/client/App.luau")
	check(string.find(settings, '"Graphics"', 1, true) ~= nil and string.find(settings, 'setSetting("graphics"', 1, true) ~= nil, "Settings > Display has Graphics: Auto, Low, Medium, High")
	check(string.find(server, 'payload.key == "graphics"', 1, true) ~= nil, "the server keeps the choice")
	check(string.find(app, "settings.graphics", 1, true) ~= nil, "and it is applied when the settings load")
end

print("6. Auto follows the frame rate")
do
	local first, most = G.guess({ touch = true, short = 390 })
	check(first == "low" and most == "medium", "a small touch screen starts at Low and never goes past Medium")
	check((G.guess({ touch = true, short = 820 })) == "medium", "a tablet starts at Medium")
	local pc, pcMost = G.guess({ touch = false, keyboard = true, short = 1080 })
	check(pc == "medium" and pcMost == "medium", "a PC starts at Medium, and Auto stays there: a laptop never climbs to High by itself")
	local strong, strongMost = G.guess({ touch = false, keyboard = true, short = 1080, slider = 9 })
	check(strong == "high" and strongMost == "high", "Roblox's own slider at the top: High")
	check((G.guess({ keyboard = true, slider = 2 })) == "low" and (G.guess({ keyboard = true, slider = 9 })) == "high", "Roblox's own slider, if it was moved, is listened to")
	-- plays `seconds` at a frame rate: when the level changed and to what
	local function play(A, fps, seconds, ctx)
		local out, t = {}, 0
		while t < seconds do
			t += 1 / fps
			local to = G.autoStep(A, 1 / fps, ctx)
			if to then
				table.insert(out, { to = to, at = t })
			end
		end
		return out
	end
	local A = G.autoNew("medium", "high")
	local up = play(A, 60, 60)
	check(#up == 1 and up[1].to == "high" and up[1].at > 20, "a steady 60 on Medium: High, after more than twenty seconds", up[1] and up[1].at)
	local down = play(A, 38, 20, { fight = true })
	check(#down == 1 and down[1].to == "medium" and down[1].at <= 5, "a heavy fight at 38 frames a second: Medium within five seconds", down[1] and down[1].at)
	check(#play(A, 60, 60, { fight = true }) == 0, "no step up while the fight goes on")
	check(#play(A, 60, 40) == 1 and A.level == "high", "and up again once it is over")
	play(A, 38, 8)
	check(A.level == "medium" and #play(A, 60, 80) == 0, "High failed twice: not tried again for two minutes")
	A = G.autoNew("high", "high")
	local straight = play(A, 15, 8)
	check(#straight == 1 and straight[1].to == "low", "at 15 frames a second: straight to Low")
	A = G.autoNew("high", "high")
	check(#play(A, 35, 30, { blow = true }) == 0 and #play(A, 35, 1) == 1, "never in the middle of a blow, then at once")
	A = G.autoNew("high", "high")
	check(#play(A, 5 / 3, 60) == 0 and #play(A, 15, 60, { away = true }) == 0, "a loading hitch and a window behind another one don't count")
	A = G.autoNew("low", "medium")
	play(A, 60, 200)
	check(A.level == "medium", "a phone with room goes up to Medium and stops there", A.level)
	A = G.autoNew("medium", "high")
	check(#play(A, 52, 300) == 0 and #play(A, 34, 60) == 0, "in between nothing changes: it doesn't go up and down")
	G.set("low")
	check(G.level == "low" and G.applied == "low", "the player's own choice wins")
end

print(if fails == 0 then "\ngraphics_check: the Graphics setting holds." else string.format("\ngraphics_check: %d failed", fails))
process.exit(if fails == 0 then 0 else 1)
