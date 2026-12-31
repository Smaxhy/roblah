--[[
	THE SAME GAME AT 20, 60 AND 144 FRAMES A SECOND (docs/DEVICES.md): what the client moves and times
	itself, played on the real modules with simple motion, frame by frame in Roblox's order (the
	press, the frame's step with the LAST frame's length, then the physics).
		lune run tests/frame_rate_check
	  1. dashes, rolls, slides and air dashes go as far and last as long
	  2. a blow's lunge ends in the same place, as its hit lands
	  3. a held or mashed attack button strikes as often
	  4. flight: speed, distance and the boost's charge
	  5. the turn-back wind at the edge
	  6. no step in the client or the server counts frames instead of time
	Damage, attack speed, dodge windows, stamina, mana, projectiles and knockback are the server's,
	on its own clock (part 6 reads the code for it); a client's frame rate never reaches them.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local V, CF = roblox.Vector3.new, roblox.CFrame
local RATES = { 20, 60, 144 }
local fails = 0
local function check(ok, msg, detail)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end
local now = 0
local clockOs = setmetatable({ clock = function()
	return now
end }, { __index = os })
local silent = { Connect = function()
	return { Disconnect = function() end }
end }
local sky = { FindFirstChild = function()
	return nil
end }
Loader.globals = {
	Vector3 = roblox.Vector3, Vector2 = roblox.Vector2, CFrame = require("./cframe"), Color3 = roblox.Color3, Enum = roblox.Enum, UDim = roblox.UDim, UDim2 = roblox.UDim2, Font = roblox.Font,
	NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	os = clockOs, workspace = { Gravity = 196.2 },
	Instance = { new = function(c)
		return { ClassName = c, Parent = true, Destroy = function(self)
			self.Parent = nil
		end }
	end },
	game = { GetService = function(_, name)
		return if name == "ReplicatedStorage" then sky elseif name == "Debris" then { AddItem = function() end } elseif name == "RunService" then { Heartbeat = silent, RenderStepped = silent, PreAnimation = silent, PreSimulation = silent } else {}
	end },
	task = { spawn = function(f, ...)
		f(...)
	end, delay = function() end, defer = function() end },
	warn = function() end,
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))

local function body(at: any, family: string?): any
	local p: any = { Anchored = false, Parent = true, AssemblyMass = 12, AssemblyLinearVelocity = V(0, 0, 0), CFrame = CF.new(at) }
	function p.FindFirstChild()
		return nil
	end
	local root: any = setmetatable({}, { __index = function(_, k)
		return if k == "Position" then p.CFrame.Position else p[k]
	end, __newindex = p })
	local hum: any = { WalkSpeed = 16, AutoRotate = true, FloorMaterial = roblox.Enum.Material.Grass, Health = 100, Parent = true, MoveDirection = V(0, 0, 0), ChangeState = function() end }
	local m: any = { Parent = true, PrimaryPart = root, root = root, hum = hum }
	function m.FindFirstChild(_, n)
		return if n == "HumanoidRootPart" then root else nil
	end
	function m.FindFirstChildOfClass()
		return hum
	end
	function m.GetAttribute(_, k)
		return if k == "WeaponFamily" then family elseif k == "Size" then 1 elseif k == "HunterLevel" then 99 elseif k == "DodgeMax" or k == "Dodges" then 2 else nil
	end
	p.Parent = m
	return m
end
-- a value the same at every rate, within `slack` of the middle one
local function same(name: string, slack: number, play: (number) -> number, unit: string)
	local got = {}
	for i, fps in RATES do
		got[i] = play(fps)
	end
	local mid = got[2]
	local worst = 0
	for _, g in got do
		worst = math.max(worst, math.abs(g - mid) / math.max(1e-6, math.abs(mid)))
	end
	check(worst <= slack and mid ~= 0, string.format("%s: %.2f, %.2f and %.2f %s", name, got[1], got[2], got[3], unit), string.format("%.0f%% apart", worst * 100))
end

print("1. dashes (at 20, 60 and 144 frames a second)")
local Dash = Loader.require(client.Dash)
for _, kind in { "dash", "roll", "slide", "airdash" } do
	local lasted = {}
	same(kind, 0.03, function(fps)
		local dt = 1 / fps
		local ch = body(V(0, 3, 0))
		local s = { grounded = kind ~= "airdash", moveDir = V(0, 0, -1), look = V(0, 0, -1), speed = if kind == "slide" then 30 else 10, alive = true, root = ch.root, flying = false }
		Dash._sense = function()
			return s
		end
		now += 100
		Dash.start({ character = function()
			return setmetatable({ GetAttribute = function(_, k)
				return if k == "Sprinting" then kind == "slide" else ch:GetAttribute(k)
			end }, { __index = ch })
		end, fire = function() end, onDash = function() end })
		Dash.st.airUsed = false
		local became = Dash.try(if kind == "roll" then "roll" else "dash")
		if became ~= kind then
			check(false, "a " .. kind .. " starts", became)
			return 0
		end
		local at, t = V(0, 0, 0), 0
		while Dash.st.move and t < 2 do
			Dash.step(dt)
			local m = Dash.st.move
			if m then
				local v = if m.mover and m.level then m.mover.VectorVelocity elseif m.mover then V(m.mover.PlaneVelocity.X, 0, m.mover.PlaneVelocity.Y) else m.root.AssemblyLinearVelocity
				at += v * dt
				t += dt
				now += dt
			end
		end
		lasted[fps] = t
		return at.Magnitude
	end, "studs")
	check(math.abs(lasted[20] - lasted[144]) <= 1 / 20 + 1e-3, string.format("  and lasts %.2f, %.2f, %.2f s (a frame at most between them)", lasted[20], lasted[60], lasted[144]))
end

print("2. the lunge of a blow")
do
	local Grips, Feel, Strings = Loader.require(shared.Hunter.WeaponGrips), Loader.require(shared.Hunter.WeaponFeel), Loader.require(shared.Hunter.ComboStrings)
	local Steer = Loader.require(client.BlowSteer)
	local tracked: any = {}
	Steer.use({ MonsterAnim = { tracked = tracked }, WeaponGrips = Grips, WeaponFeel = Feel })
	local far, late = {}, {}
	local n = 0
	for _, fam in Grips.FAMILY_LIST do
		local move = Strings.of(fam) and Strings.of(fam).L
		if not move or Grips.of(fam).ranged then
			continue
		end
		local got = {}
		for _, fps in RATES do
			local dt = 1 / fps
			local me, foe = body(V(0, 3, 0), fam), body(V(0, 3, -11))
			table.clear(tracked)
			tracked[foe] = {}
			pcall(Steer.blow, me, move, nil, {})
			local t = 0
			while t < (move.last or move.hit) + 0.3 do
				Steer.step(dt)
				local v = me.root.AssemblyLinearVelocity
				me.root.CFrame += V(v.X, 0, v.Z) * dt
				-- (the ground's grip)
				me.root.AssemblyLinearVelocity = V(v.X * math.exp(-dt * 30), v.Y, v.Z * math.exp(-dt * 30))
				t += dt
			end
			got[fps] = -me.root.Position.Z
		end
		n += 1
		if math.abs(got[20] - got[60]) > 0.8 or math.abs(got[144] - got[60]) > 0.8 then
			table.insert(far, string.format("%s %.1f %.1f %.1f", fam, got[20], got[60], got[144]))
		end
	end
	check(n > 5 and #far == 0, string.format("%d kinds of weapon end their first blow within 0.8 studs of each other at every rate", n), table.concat(far, ", "))
	local _ = late
end

print("3. attacks from a mashed button")
do
	local Buffer = Loader.require(client.AttackBuffer)
	Buffer._now = function()
		return now
	end
	for _, wait in { 0.3, 0.5, 0.85 } do
		same(string.format("a weapon with a blow every %.2f s, mashed for a minute", wait), 0.07, function(fps)
			local dt = 1 / fps
			Buffer.clear()
			local ready, blows, t, press = now, 0, 0, 0
			while t < 60 do
				if press <= t then
					press += 0.11
					Buffer.press({ action = "light", ready = function()
						return ready - now
					end, fire = function()
						blows += 1
						ready = now + wait
					end })
				end
				Buffer.step()
				t += dt
				now += dt
			end
			return blows
		end, "blows")
	end
end

-- (what a press sets off may have to wait after all, and press again: that one waits for the next frame)
do
	local Buffer = Loader.require(client.AttackBuffer)
	Buffer._now = function()
		return now
	end
	Buffer.clear()
	local deep, most, went = 0, 0, 0
	local over = false
	local function o(): any
		return { action = "skill", sure = true, solo = true, ready = function()
			return 0.0005
		end, fire = function()
			deep += 1
			most = math.max(most, deep)
			if not over and deep < 300 then
				Buffer.press(o())
			else
				went += 1
			end
			deep -= 1
		end }
	end
	Buffer.press(o())
	check(most == 1 and went == 0 and Buffer.kept() == "skill", "a move that has to wait after all is kept, it doesn't call itself", most)
	Buffer.step()
	check(most == 1 and went == 0, "nor at the next frame", most)
	over = true
	Buffer.step()
	check(went == 1 and Buffer.kept() == nil, "and goes off the frame it can", went)
	pcall(Buffer.press, { action = "light", ready = function()
		return 0
	end, fire = function()
		error("on purpose", 0)
	end })
	local hit = false
	Buffer.press({ action = "light", ready = function()
		return 0
	end, fire = function()
		hit = true
	end })
	check(hit, "one that failed doesn't keep the next from going off")
	Buffer.clear()
end

print("4. flight")
do
	-- (client/Slipstream's glide and its charge, on their own: the module's effects need a place)
	local src = fs.readFile("src/client/Slipstream.luau")
	local a = string.find(src, "    f.glide=function", 1, true)
	local b = string.find(src, "        if v.Magnitude>1 then\n            local hit", 1, true)
	check(a ~= nil and b ~= nil, "the glide is where it was")
	if a and b then
		local chunk = "return function(f,os,V)\nlocal charge,cooling,surge,last=1,false,false,0\nlocal ch={GetAttribute=function() return nil end}\nlocal root,color={},nil\nlocal function play() end\nlocal function pulse() end\n" .. string.sub(src, a, b - 1) .. "        f.power=math.clamp(v.Magnitude/speed,0,1)\n        f.charge=charge\n        return v\n    end\nend"
		local make = require("@lune/luau").load(chunk)()
		local function fly(fps, seconds, boost, turnBack)
			local dt = 1 / fps
			local f: any = { lv = { VectorVelocity = V(0, 0, 0) }, boost = boost }
			make(f, clockOs, V)
			local at, t = V(0, 0, 0), 0
			while t < seconds - 1e-6 do
				local want = if turnBack and t >= seconds / 2 then V(-46, 0, 0) else V(46, 0, 0)
				f.lv.VectorVelocity = f.glide(dt, want, 46)
				at += f.lv.VectorVelocity * dt
				t += dt
				now += dt
			end
			return at.X, f.charge
		end
		same("three seconds of flight", 0.05, function(fps)
			return (fly(fps, 3, false))
		end, "studs")
		same("eight seconds with the boost held", 0.05, function(fps)
			return (fly(fps, 8, true))
		end, "studs")
		same("the charge left after two seconds of boost", 0.05, function(fps)
			return select(2, fly(fps, 2, true))
		end, "of 1")
	end
end

print("5. the wind at the edge")
do
	local SkyEdge = Loader.require(client.SkyEdge)
	local places = { { center = V(0, 0, 0), half = V(1277, 0, 1277), from = SkyEdge.FROM, full = SkyEdge.FULL } }
	same("flying straight out of the city, the furthest you get", 0.03, function(fps)
		local dt = 1 / fps
		local at, most, t = V(1200, 100, 0), 0, 0
		while t < 25 do
			local v = V(76, 0, 0)
			local to, k = SkyEdge.push(at, places)
			if to then
				v = v:Lerp(to * 76, math.clamp(k, 0, 1))
			end
			at += v * dt
			most = math.max(most, at.X)
			t += dt
		end
		return most
	end, "studs from the middle")
end

print("6. nothing counts frames")
do
	-- a step that adds or fades by a set amount each frame: `x += 0.1` or `:Lerp(to, 0.2)` inside a
	-- function run every frame that never uses its dt
	local bad = {}
	local function scan(dir)
		for _, name in fs.readDir(dir) do
			local path = dir .. "/" .. name
			if fs.isDir(path) then
				if name ~= "Vendor" then
					scan(path)
				end
			elseif string.sub(name, -5) == ".luau" then
				local src = fs.readFile(path)
				for _, ev in { "Heartbeat", "RenderStepped", "PreRender", "PreSimulation", "PostSimulation", "Stepped" } do
					for from in string.gmatch(src, "()" .. ev .. ":Connect%(function%(%)") do
						-- (its body, up to the end of the next forty lines)
						local piece = string.sub(src, from, from + 1600)
						local stop = string.find(piece, "\n%s*end%)")
						piece = string.sub(piece, 1, stop or #piece)
						if string.find(piece, "Lerp%([^\n]-,%s*0?%.%d+%)") or string.find(piece, "[%+%-]=%s*0?%.%d+%s*\n") then
							table.insert(bad, path .. " (" .. ev .. ")")
						end
					end
				end
			end
		end
	end
	scan("src/client")
	scan("src/server")
	check(#bad == 0, "no per-frame step moves by a set amount a frame", table.concat(bad, ", "))
	-- the client never sends the server a time, a damage or a speed to use
	local server = fs.readFile("src/server/HunterLive/init.luau")
	check(string.find(server, "payload%.damage") == nil and string.find(server, "payload%.speed") == nil and string.find(server, "payload%.dt") == nil, "the server takes no damage, speed or frame time from a client")
end

print(if fails == 0 then "\nframe_rate_check: the same game at every frame rate." else string.format("\nframe_rate_check: %d failed", fails))
process.exit(if fails == 0 then 0 else 1)
