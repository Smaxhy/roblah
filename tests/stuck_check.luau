--[[
	NOTHING STICKS (the real server and the real client, in a Gate and in the city): every key hammered at
	once, a weapon changed in the middle of a string, moves pressed while stunned and while thrown, a death
	with the guard up and a move held, a ride called for in the middle of it all, the Gate left with a move
	still going. A few seconds after the hands are off the keys everything is as it was: the body stands
	as it stood, the walk is as fast as it was, no guard, no run, no glow, no key hint, no turned button.
		lune run tests/stuck_check [seed] [scene, e.g. mash]
]]
local process = require("@lune/process")
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
local Loader = require("./loader")
States.pack = "BitLeveling"
local seed, only = tonumber(process.args[1]) or 7, process.args[2]
local h = Rig.boot("pc", { pack = "BitLeveling" })
local fails, finished = 0, false
local function check(ok: any, what: string, detail: any?)
	if not ok then
		fails += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end

Rig.run(h, function()
	local okAll, why = xpcall(function()
	for _, s in States.list do
		if not States.forPack(s, "BitLeveling") then
			continue
		end
		pcall(h.dismissDaily)
		pcall(s.run, h)
		h.wait(s.settle or 0.6)
		if s.name == "hud" then
			break
		end
	end
	h.waitFor(function()
		return h.state.life ~= nil and h.state.life.alive
	end, 30, "no life after the birth")
	h.wait(2)
	pcall(h.dismissDaily)
	h.admin({ op = "stat", stat = "age", value = 24 })
	h.admin({ op = "rank", rank = 4 })
	h.clearPending()
	h.closeSheets()
	local S = h.S
	local me: any = nil
	for p in S.sessions do
		me = p
	end
	local V3, CF, Enum = h.roblox.Vector3, h.roblox.CFrame, h.roblox.Enum
	-- the ground, and the wire back to the server
	local ground: number? = nil
	Loader.globals.TestRaycast = function(from: any, dir: any)
		if ground and dir.Y < -1 and from.Y >= ground and from.Y + dir.Y <= ground then
			return { Position = V3.new(from.X, ground, from.Z), Normal = V3.new(0, 1, 0), Distance = from.Y - ground, Instance = nil }
		end
		return nil
	end
	local sent: { [string]: number } = {}
	h.roblox.implementMethod("RemoteEvent", "FireServer", function(ev: any, action: any, data: any)
		sent[tostring(action)] = (sent[tostring(action)] or 0) + 1
		h.vtask.spawn(function()
			h.vtask.wait(0.04) -- (the way there)
			h.wrap(ev).OnServerEvent:Fire(me, action, data)
		end)
	end)
	local HL = h.require(h.clientRoot.HunterLive)
	h.vtask.spawn(function()
		local ok, err = pcall(HL.start)
		check(ok, "client/HunterLive starts", err)
	end)
	h.vtask.spawn(function()
		pcall(h.require(h.clientRoot.Movement).start)
	end)
	h.wait(1.5)
	local PA, SH = h.require(h.clientRoot.PlayerAnim), h.require(h.clientRoot.UI.StringsHud)
	local Buffer, Dash = h.require(h.clientRoot.AttackBuffer), h.require(h.clientRoot.Dash)
	local UIS = h.service("UserInputService")
	local rng = { at = seed * 7919 % 2147483647 }
	function rng.NextNumber(r: any): number
		r.at = r.at * 48271 % 2147483647
		return r.at / 2147483647
	end
	function rng.NextInteger(r: any, a: number, b: number): number
		return math.min(b, a + math.floor(r:NextNumber() * (b - a + 1)))
	end
	local down: { [string]: boolean } = {}
	local function key(name: string, on: boolean)
		down[name] = on or nil
		UIS[if on then "InputBegan" else "InputEnded"]:Fire({ UserInputType = Enum.UserInputType.Keyboard, UserInputState = if on then Enum.UserInputState.Begin else Enum.UserInputState.End, KeyCode = Enum.KeyCode[name], Position = V3.zero, Delta = V3.zero }, false)
	end
	local function mouse(name: string, on: boolean)
		down[name] = on or nil
		UIS[if on then "InputBegan" else "InputEnded"]:Fire({ UserInputType = Enum.UserInputType[name], UserInputState = if on then Enum.UserInputState.Begin else Enum.UserInputState.End, KeyCode = Enum.KeyCode.Unknown, Position = V3.zero, Delta = V3.zero }, false)
	end
	local function press(name: string, on: boolean)
		if string.sub(name, 1, 5) == "Mouse" then
			mouse(name, on)
		else
			key(name, on)
		end
	end
	local function letGo()
		for name in table.clone(down) do
			press(name, false)
		end
	end
	-- (a body's own feet brake it: nothing does that here)
	h.vtask.spawn(function()
		while true do
			local ch = me.Character
			local root = ch and ch.PrimaryPart
			if root then
				root.AssemblyLinearVelocity *= 0.8
			end
			h.vtask.wait(1 / 30)
		end
	end)
	local FIGHT = { "Q", "E", "R", "T", "G", "F", "C", "LeftShift", "LeftControl", "X", "Tab", "MouseButton1", "MouseButton2", "MouseButton1", "MouseButton2", "MouseButton1" }
	-- (hands all over the keyboard: `rate` presses a second, each held for a random while)
	local function mash(keys: { string }, seconds: number, rate: number?, also: (() -> ())?)
		local dt, t = 1 / 30, 0
		while t < seconds do
			for name in table.clone(down) do
				if rng:NextNumber() < 0.16 then
					press(name, false)
				end
			end
			if rng:NextNumber() < (rate or 14) * dt then
				local k = keys[rng:NextInteger(1, #keys)]
				if not down[k] then
					press(k, true)
				end
			end
			if also then
				also()
			end
			h.wait(dt)
			t += dt
		end
	end
	local function body(): (any, any, any)
		local ch = me.Character
		return ch, ch and ch:FindFirstChildOfClass("Humanoid"), ch and ch.PrimaryPart
	end
	local JOINTS = { "RootJoint", "Neck", "Left Hip", "Right Hip", "Left Shoulder", "Right Shoulder" }
	local function pose(): any
		local out = {}
		local ch = body()
		for _, d in ch:GetDescendants() do
			if d:IsA("Motor6D") and table.find(JOINTS, d.Name) then
				out[d.Name] = d.C0
			end
		end
		return out
	end
	local function glows(): (number, { [string]: number })
		local n, names = 0, {}
		local ch = body()
		local places = { ch }
		for _, d in h.dm:GetService("Workspace"):GetChildren() do
			if string.find(d.Name, "Fx") or string.find(d.Name, "FX") then
				table.insert(places, d)
			end
		end
		for _, place in places do
			for _, d in place:GetDescendants() do
				if string.find(d:GetFullName(), "Cordon") or string.find(d:GetFullName(), "Van") or d.Parent.Name == "Lens" or d.Parent.Name == "Gate" or d.Parent.Name == "Wheel" then
					continue -- (the street's own: a police line, a van's lamps, a Gate still open)
				end
				if d:IsA("Beam") then
					-- (one that is there and can't be seen: a part's own light goes out with the part)
					local on = 1
					for _, q in d.Transparency.Keypoints do
						on = math.min(on, q.Value)
					end
					if on > 0.96 or (d.Name == "Worn" and d.Parent.Transparency > 0.96) then
						continue
					end
				end
				local lit = (d:IsA("BasePart") and d.Transparency < 0.97 and (d.Material == Enum.Material.Neon or d.Material == Enum.Material.ForceField) and place ~= ch)
					or ((d:IsA("Beam") or d:IsA("Trail") or d:IsA("Highlight")) and d.Enabled)
				if lit then
					n += 1
					local k = place.Name .. "/" .. d.Parent.Name .. "/" .. d.Name
					names[k] = (names[k] or 0) + 1
				end
			end
		end
		return n, names
	end
	local stood: any = nil -- how everything was before anybody touched a key
	local function still(): any
		local ch, hum = body()
		local n, names = glows()
		return { pose = pose(), speed = hum.WalkSpeed, glow = n, names = names, at = ch.PrimaryPart.Position, fov = h.dm:GetService("Workspace").CurrentCamera and h.dm:GetService("Workspace").CurrentCamera.FieldOfView, dungeon = ch:GetAttribute("Dungeon") }
	end
	local calm: (() -> ())? = nil -- (whoever is still up stands down)
	local function look(was: any): { string }?
		local ch, hum, root = body()
		if not ch or not hum then
			return { "no body" }
		end
		local bad = {}
		local function no(cond: any, what: string)
			if cond then
				table.insert(bad, what)
			end
		end
		for _, a in { "Blocking", "Sprinting", "Sliding", "Mounted" } do
			no(ch:GetAttribute(a) == true, a)
		end
		for _, a in { "Status", "Charging", "Holding", "Aiming" } do
			no(ch:GetAttribute(a) ~= nil and ch:GetAttribute(a) ~= false and ch:GetAttribute(a) ~= "", a .. " " .. tostring(ch:GetAttribute(a)))
		end
		-- (what they found in there may have gone on their body, and heavy armor is slower: the pace that is right now)
		local due = S.HunterLive.power.pace(S.sessions[me], h.serverLife())
		no(math.abs(hum.WalkSpeed - due) > 0.05, string.format("walks at %.1f, not %.1f (%.1f before)", hum.WalkSpeed, due, was.speed))
		no(root.Anchored, "anchored")
		no(root:FindFirstChild("Dodge"), "a dash's pull is still on")
		no(Dash.active(), "a dash")
		no(Buffer.kept(), "a press kept: " .. tostring(Buffer.kept()))
		local st = PA.stateOf(ch)
		no(st ~= "idle", "the body: " .. tostring(st))
		local worst, joint = 0, ""
		local at = pose()
		for name, c in at do
			if was.pose[name] then
				local _, a = (was.pose[name]:Inverse() * c):ToAxisAngle()
				if math.abs(math.deg(a)) > worst then
					worst, joint = math.abs(math.deg(a)), name
				end
			end
		end
		no(worst > 24, string.format("%s is %.0f degrees off how it stood", joint, worst))
		local n, names = glows()
		if n > was.glow + 2 then
			local more = {}
			for k, v in names do
				if v > (was.names[k] or 0) then
					table.insert(more, k .. " x" .. (v - (was.names[k] or 0)))
				end
			end
			table.sort(more)
			no(true, "still lit: " .. table.concat(more, ", "))
		end
		local hud = HL.hud
		for k in hud.shaking or {} do
			no(true, "button shaking " .. k)
		end
		for slot, ui in hud.slotUi or {} do
			no(ui.button and math.abs(ui.button.Rotation) > 0.01, "button turned " .. slot)
			no(hud.againOn and hud:againOn(slot), "its key asked for again: " .. slot)
		end
		no(SH.shown and SH.shown(), "the string's keys are on the screen")
		local cam = h.dm:GetService("Workspace").CurrentCamera
		no(cam and was.fov and math.abs(cam.FieldOfView - was.fov) > 0.6, cam and string.format("the camera's width %.1f, not %.1f", cam.FieldOfView, was.fov or 0))
		return bad
	end
	local function settled(where: string, was: any)
		letGo()
		local bad, t = nil, 0
		local slow = nil -- (what took longer than a moment, to be read)
		repeat
			if calm then
				calm()
			end
			h.wait(1)
			t += 1
			bad = if t >= 5 then look(was) else { "" }
			if t == 6 and #bad > 0 then
				slow = table.concat(bad, "; ")
			end
		until #bad == 0 or t >= 24
		check(#bad == 0, string.format("%s: nothing sticks (all as it was after %d s%s)", where, t, if slow then "; at 6 s: " .. slow else ""), table.concat(bad, "; "))
	end
	local function scene(name: string, fn: () -> ())
		if only and only ~= name then
			return
		end
		print(name)
		local ok, err = xpcall(fn, function(e)
			return tostring(e) .. "\n" .. debug.traceback()
		end)
		letGo()
		check(ok, name .. " ran", err)
	end

	h.actions.walkCity()
	h.waitFor(function()
		return HL.walking == true and me.Character ~= nil and me.Character:GetAttribute("HunterLive") == true
	end, 20, "not walking")
	h.wait(3)
	h.call("hwGuildHome", { op = "return" })
	h.wait(3)
	pcall(h.closeSheets)
	local city = still()
	local function heal()
		local _, hum = body()
		if hum then
			hum.MaxHealth, hum.Health = 1e7, 1e7
		end
	end

	scene("ride", function()
		-- a ride called for with the guard up, at a run, out of a move
		mash({ "Q", "E", "LeftControl", "F", "H", "LeftShift", "C", "MouseButton1" }, 8, 12, heal)
		letGo()
		h.wait(2)
		if me.Character:GetAttribute("Ride") then
			h.call("hwMount", nil)
			h.wait(1)
		end
		settled("a ride in the middle of it all", city)
	end)

	-- into a Gate
	local inc = S.HunterLive.spawn({ rank = 2 })
	h.wait(0.5)
	me.Character:PivotTo(CF.new(inc.pos + V3.new(6, 3, 6)))
	h.wait(0.3)
	h.call("hwRespond", { id = inc.id })
	h.wait(0.6)
	h.call("raidChoice", { mode = "solo" })
	h.wait(3)
	check(me.Character:GetAttribute("Dungeon") ~= nil, "inside a Gate")
	ground = me.Character.PrimaryPart.Position.Y - 3
	heal()
	local gate = still()
	local inst = S.HunterLive.dungeons.of(me)
	-- (what stands around them stays alive and close by)
	local function foes(): { any }
		local room = inst and inst.rooms[inst.at]
		local out = {}
		for _, m in room and room.monsters or {} do
			-- (one that has been cleared away: Roblox lets you ask it, the rig doesn't)
			pcall(function()
				if m.model.Parent and m.model.PrimaryPart and m.hum.Health > 0 then
					table.insert(out, m)
				end
			end)
		end
		return out
	end
	local function crowd()
		heal()
		local _, _, root = body()
		for i, m in foes() do
			m.hum.MaxHealth, m.hum.Health = 1e8, 1e8
			local d = (m.model.PrimaryPart.Position - root.Position)
			if d.Magnitude > 40 then
				m.model:PivotTo(CF.new(root.Position + V3.new(math.cos(i) * 9, 0, math.sin(i) * 9)))
			end
		end
	end

	calm = function()
		for _, m in foes() do
			m.cool, m.heldUntil, m.interruptAt = h.now() + 20, h.now() + 20, h.now()
			m.model:PivotTo(CF.new(gate.at + V3.new(0, 0, 300)))
		end
	end
	-- (a Monarch's own thing over the moves: there when the server says so, gone when it says so)
	scene("reign", function()
		local ids = {}
		local Reign = h.require(h.sharedRoot.Hunter.Reign)
		h.require(h.clientRoot.UI.ReignHud).use(Reign) -- (this tool has no shared folder to find it in)
		for _, r in Reign.byId do
			table.insert(ids, r)
		end
		local dark = {}
		for _, r in ids do
			local most = r.max[2]
			S.HunterLive.admin.fire(me, { reign = { id = r.id, tier = 2, n = 1, max = most, word = "" } })
			h.wait(0.2)
			local w = HL.hud and HL.hud.gui and HL.hud.gui:FindFirstChild("Reign", true) or (HL.hud and HL.hud.root:FindFirstChild("Reign", true))
			if not (w and w:FindFirstChild("Label") and w.Label.Text == r.hud.label) then
				table.insert(dark, r.id)
			end
		end
		check(#ids >= 18 and #dark == 0, "every Monarch's own widget shows in the fight", #ids .. " Monarchs, not: " .. table.concat(dark, ", "))
		S.HunterLive.admin.fire(me, { reign = false })
		h.wait(0.2)
		check(HL.hud.root:FindFirstChild("Reign", true) == nil, "and goes with the reign")
	end)
	scene("mash", function()
		mash(FIGHT, 12, 16, crowd)
		settled("every key at once", gate)
		mash(FIGHT, 8, 40, crowd)
		settled("every key at once, faster than hands can", gate)
	end)

	scene("swap", function()
		local life = S.sessions[me].profile.Data.life
		local ids = {}
		for _, id in { "iron_sword", "iron_bow", "iron_hammer", "iron_dagger" } do
			table.insert(ids, id)
		end
		local HW = h.require(h.sharedRoot.Engine.HunterWorld)
		local list = {}
		local seen = {}
		for id, item in HW.weapons().byId or {} do
			local f = type(item) == "table" and item.family
			if f and not seen[f] then
				seen[f] = true
				table.insert(list, id)
			end
		end
		table.sort(list)
		life.gear = life.gear or {}
		local n = 0
		local was = life.gear.weapon
		for k = 1, math.min(8, #list) do
			mash({ "MouseButton1", "MouseButton2" }, 0.9, 12, crowd)
			life.gear.weapon = list[(k * 5) % #list + 1]
			S.HunterLive.refreshGear(me, S.sessions[me])
			n += 1
		end
		check(n >= 8, "eight weapons, each in the middle of a string", n)
		life.gear.weapon = was
		S.HunterLive.refreshGear(me, S.sessions[me])
		settled("a weapon changed in the middle of a string", gate)
	end)

	scene("stun", function()
		for k = 1, 6 do
			mash(FIGHT, 0.8, 16, crowd)
			S.HunterLive.status.apply(me, ({ "stun", "root", "chill", "stun", "blind", "stun" })[k], 1)
			mash(FIGHT, 1.2, 20, crowd)
		end
		settled("moves pressed while stunned", gate)
		-- held through it, a guard comes up when they can move again
		key("F", true)
		h.wait(0.3)
		key("F", false)
		h.wait(0.1)
		key("F", true)
		h.wait(0.6)
		check(me.Character:GetAttribute("Blocking") == true, "a guard raised again at once comes up while the key is down")
		key("F", false)
		h.wait(1)
		S.HunterLive.status.apply(me, "stun", 1)
		h.wait(0.2)
		key("F", true)
		h.wait(1.6)
		check(me.Character:GetAttribute("Blocking") == true, "a guard held through a stun comes up after it")
		key("F", false)
		h.wait(0.6)
		S.HunterLive.status.apply(me, "stun", 1)
		h.wait(0.12)
		local before, from = sent.dodge or 0, me.Character:GetAttribute("Dodges")
		key("C", true)
		key("C", false)
		h.wait(0.1)
		check((sent.dodge or 0) == before and not Dash.active(), "stunned, nobody rolls away", tostring(from))
	end)

	scene("thrown", function()
		for _ = 1, 5 do
			mash(FIGHT, 0.6, 16, crowd)
			local _, _, root = body()
			local at = root.Position
			-- (a boss's blow: a stumble back; and a long stun: flat on the ground, then up)
			S.HunterLive.admin.fire(me, { fx = "hit", player = me.UserId, kind = "boss", rank = 6, from = { at.X + 4, at.Y, at.Z }, at = { at.X, at.Y, at.Z }, amount = 100 })
			mash(FIGHT, 0.5, 20, crowd)
			S.HunterLive.admin.fire(me, { fx = "status", player = me.UserId, kind = "stun", dur = 2, name = "Stunned", at = { at.X, at.Y, at.Z } })
			mash(FIGHT, 1.2, 20, crowd)
		end
		settled("moves pressed while thrown", gate)
	end)

	scene("leaving", function()
		if not me.Character:GetAttribute("Dungeon") then
			print("  (already out)")
			return
		end
		mash(FIGHT, 3, 16, crowd)
		key("F", true)
		key("LeftControl", true)
		key("E", true)
		h.wait(0.1)
		S.HunterLive.dungeons.leave(me)
		calm = nil -- (they stay behind in there)
		mash(FIGHT, 2, 16)
		h.wait(3)
		pcall(h.closeSheets)
		check(me.Character and me.Character:GetAttribute("Dungeon") == nil, "out of the Gate")
		settled("the Gate left in the middle of it", city)
	end)
	-- (a fall no blow dealt: they black out and wake at the clinic. In a Gate it would be a life's end)
	scene("dying", function()
		if me.Character:GetAttribute("Dungeon") then
			S.HunterLive.dungeons.leave(me)
			calm = nil
			h.wait(14) -- (no blow of the Gate's to blame any more)
			pcall(h.closeSheets)
		end
		mash(FIGHT, 2, 16)
		key("F", true)
		key("Q", true)
		key("LeftControl", true)
		h.wait(0.2)
		local ch, hum = body()
		hum.Health = 0
		hum.Died:Fire()
		mash(FIGHT, 2, 16)
		letGo()
		local t = 0
		while t < 30 do
			local now, hum2 = body()
			if now and now ~= ch and hum2 and hum2.Health > 0 then
				break
			end
			h.wait(0.5)
			t += 0.5
		end
		local _, up = body()
		local life = S.sessions[me].profile.Data.life
		check(up and up.Health > 0, "on their feet again", string.format("%.0f s; the life %s; a new body %s; walking %s; at %s", t, if life and life.alive then "goes on" else "is over", tostring(body() ~= ch),
			tostring(HL.walking), tostring(up and up.Health)))
		h.wait(3)
		pcall(h.closeSheets)
		settled("a fall with the guard up and a move held", city)
	end)

	check(PA.health.errors == 0, "no pose failed on the way", PA.health.last)
	finished = true
	end, function(e)
		return tostring(e) .. "\n" .. debug.traceback()
	end)
	check(okAll, "it ran", why)
end, nil, 900)
check(finished, "the check ran to its end")
print(if fails > 0 then string.format("\nstuck_check: %d FAILED", fails) else "\nstuck_check: nothing sticks")
process.exit(if fails > 0 then 1 else 0)
