--[[
	A SCENE, PLAYED (tools/ingame): the real server and the real client, one Hunter with a player's hands on
	the keys, for as long as the scene says, and every picture written down.

		RIG_REAL=1 lune run tools/ingame/play SCENE OUTDIR [seconds]
		FPS=1 ...             a picture a second: ten times as quick, for a first look
		DEVICE=phone ...      on another screen (tools/ui/rig: pc1280, phone, tablet...): a touch screen's
		                      keys are thumbs, each on the fight screen's own button for it

	SCENE is a file in tools/ingame/scenes (README.md: how one is written). OUTDIR gets parts.bin, fx.jsonl,
	shapes.bin and head.json (capture.luau), and hud.jsonl (the GUI of every picture).
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local World = require("./world")
local Capture = require("./capture")
local Rig = World.Rig
local CF, V3, V2, Enum = roblox.CFrame, roblox.Vector3, roblox.Vector2, roblox.Enum

local name, out, only = process.args[1], process.args[2], tonumber(process.args[3])
assert(name, "which scene?")
local scene: any = require("./scenes/" .. name)
fs.writeDir(out)
local FPS = tonumber(process.env.FPS) or scene.fps or 24 -- (a long walk is looked at, not filmed: fps = 4. FPS=1: a picture a second, for a first look)
Capture.FAR = scene.far or Capture.FAR -- (a wide land is seen further)
Capture.FX_FAR = scene.farFx or Capture.FX_FAR -- (and what burns and smokes on a mountain)
local seconds = only or scene.seconds or 15
local warm = scene.warm or 1.5 -- (played before the film begins: the room fills, the camera comes to rest)

local t0 = os.clock()
local function say(...)
	print(string.format("[%6.1f s]", os.clock() - t0), ...)
end

-- (the same dice every time: what a scene does once it does again)
math.randomseed(scene.seed or 7)
local h = World.boot({ seed = scene.seed or 7, civilians = scene.civilians, verbose = false, device = process.env.DEVICE or scene.device })
say("booted")

-- ── the hands ───────────────────────────────────────────────────────────────────────────────
local U: any = nil
local K: any = { h = h, World = World, scene = scene } -- what a scene's own functions get
local MOUSE = { click = Enum.UserInputType.MouseButton1, right = Enum.UserInputType.MouseButton2, middle = Enum.UserInputType.MouseButton3 }
local function input(what: string, on: boolean)
	local m = MOUSE[what]
	local code = if m then Enum.KeyCode.Unknown else (Enum.KeyCode :: any)[what]
	World.down[if m then m.Name else code.Name] = on or nil
	local i = {
		UserInputType = m or Enum.UserInputType.Keyboard, KeyCode = code, UserInputState = if on then Enum.UserInputState.Begin else Enum.UserInputState.End,
		Position = V3.new(World.mouse.X, World.mouse.Y, 0), Delta = V3.new(0, 0, 0),
	}
	U[if on then "InputBegan" else "InputEnded"]:Fire(i, false)
end
-- a thumb: the fight screen's own button for that key (UI/CombatHud.buildTouch). One that isn't there to be
-- pressed is said, once: a player's thumb wouldn't find it either
local THUMB = { click = "Do_attack", right = "Do_heavy", LeftShift = "Do_dodge", C = "Do_dodge", F = "Do_block", X = "Do_potion", Tab = "Do_lock", LeftControl = "Do_run", Q = "SlotQ", E = "SlotE", R = "SlotR", T = "SlotT", G = "SlotG", One = "Card1", Two = "Card2", Three = "Card3" }
local missed: { [string]: boolean } = {}
local function thumb(what: string, long: number?): boolean
	if not h.device.touch or not THUMB[what] then
		return false
	end
	local b = nil
	for _, c in h.findAll(THUMB[what]) do -- (only what can be seen)
		b = c
	end
	if not b then
		if not missed[what] then
			missed[what] = true
			print(string.format("  a thumb finds no %s (%s) at %.1f s", THUMB[what], what, World.now() - (K.began or 0)))
		end
		return true
	end
	pcall(h.fire, b, "MouseButton1Down")
	h.vtask.delay(long or 0.09, function()
		for _, ev in { "MouseButton1Up", "Activated", "MouseButton1Click" } do
			pcall(h.fire, b, ev)
		end
	end)
	return true
end
local function press(what: string, long: number?)
	if thumb(what, long) then
		return
	end
	input(what, true)
	h.vtask.delay(long or 0.09, function()
		input(what, false)
	end)
end
K.press, K.input = press, input

local me: any, session: any, HL: any = nil, nil, nil
local function body(): any
	local ch = me and me.Character
	return ch and ch:FindFirstChild("HumanoidRootPart")
end
local function foes(): { any }
	local r = body()
	local list = {}
	if not r then
		return list
	end
	local at = r.CFrame.Position
	for _, m in HL.npcs.monsters do
		local ok = pcall(function()
			local p = m.model.PrimaryPart.CFrame.Position
			if m.hum.Health > 0 and math.abs(p.Y - at.Y) < 30 then
				table.insert(list, { m = m, at = p, far = (V3.new(p.X, at.Y, p.Z) - at).Magnitude })
			end
		end)
		local _ = ok
	end
	table.sort(list, function(a, b)
		return a.far < b.far
	end)
	return list
end
-- the strongest of them
local function boss(): any
	local best = nil
	for _, f in foes() do
		if not best or f.m.hum.MaxHealth > best.m.hum.MaxHealth then
			best = f
		end
	end
	return best
end
K.body, K.foes, K.boss = body, foes, boss

-- a place that far from it, the nearest with room there and for the camera behind you (a player who knows the
-- hall doesn't back into a wall)
local function openSpot(b: any, at: any, far: number, side: number): any
	local best, least = nil, math.huge
	local mid = V3.new(b.X, at.Y + 2, b.Z)
	local now = math.atan2(at.X - b.X, at.Z - b.Z)
	local tilt, zoom = math.rad(math.max(6, -World.cam.pitch)), World.cam.zoom + 5
	local function free(a: number): boolean
		local dir = V3.new(math.sin(a), 0, math.cos(a))
		local spot = mid + dir * far
		local back = V3.new(math.sin(a + side) * math.cos(tilt), math.sin(tilt), math.cos(a + side) * math.cos(tilt))
		return World.free(mid, dir * (far + 5)) and World.free(spot, back * zoom)
	end
	for k = 0, 35 do
		local a = k / 36 * math.pi * 2
		local turn = math.abs((a - now + math.pi) % (math.pi * 2) - math.pi)
		if turn < least and free(a) and free(a - 0.17) and free(a + 0.17) then
			best, least = mid + V3.new(math.sin(a), 0, math.cos(a)) * far, turn
		end
	end
	return best
end

-- what the hands are doing: which way they walk, where they look
local hand: any = { move = nil, look = nil }
local function camYaw(): (number, number)
	if World.cam.at then
		return World.cam.at[1], World.cam.at[2]
	end
	-- (your own way of looking, without the shot a fight lays over it: nobody steers against that)
	local own = hand.own and hand.own()
	local l = (own or World.api.camera().CFrame).LookVector
	return math.atan2(-l.X, -l.Z), math.asin(math.clamp(l.Y, -1, 1))
end
local function turnTo(now: number, to: number): number
	return (to - now + math.pi) % (2 * math.pi) - math.pi
end
local function hands(dt: number)
	local r = body()
	if not r then
		World.wish = V3.new(0, 0, 0)
		return
	end
	local at = r.CFrame.Position
	local yaw, pitch = camYaw()
	-- which way: as the WASD keys give it (eight ways, by the camera), or at a foe
	local wish = V3.new(0, 0, 0)
	local mv = hand.move
	if mv then
		local dir = nil
		if mv.to then
			-- (nobody runs into the belly of a big one: `stop` counts from its skin, not from its middle)
			local spot, deep = nil, 0
			if mv.to == "foe" or mv.to == "boss" then
				local f = if mv.to == "boss" then boss() else foes()[1]
				spot = f and f.at
				deep = if f then math.max(0, ((f.m.def and f.m.def.size or 1) - 1) * 2) else 0
			elseif type(mv.to) == "function" then
				spot = mv.to(K)
			else
				spot = mv.to
			end
			if spot then
				local d = V3.new(spot.X - at.X, 0, spot.Z - at.Z)
				if mv.away then
					-- (back from it, to that far)
					if not mv.spot then
						mv.spot = openSpot(spot, at, mv.away, math.rad(hand.look and hand.look.off or 0)) or at - d.Unit * (mv.away - d.Magnitude)
					end
					local go = V3.new(mv.spot.X - at.X, 0, mv.spot.Z - at.Z)
					if go.Magnitude > 2.5 then
						dir = go.Unit
					else
						hand.move = nil
					end
				elseif d.Magnitude > (mv.stop or 6) + deep then
					dir = d.Unit
				end
			end
		else
			local f = V3.new(-math.sin(yaw), 0, -math.cos(yaw))
			local s = V3.new(-f.Z, 0, f.X)
			local d = f * (mv.ahead or 0) + s * (mv.side or 0)
			dir = if d.Magnitude > 0.01 then d.Unit else nil
		end
		wish = dir or wish
		if mv.till and World.now() > mv.till then
			hand.move = nil
		end
	end
	World.wish = wish
	-- where: a hand on the mouse is never dead straight, and never jumps
	local lk = hand.look
	if lk then
		local toYaw, toPitch = nil, lk.pitch and math.rad(lk.pitch)
		if lk.at then
			local spot = nil
			if lk.at == "boss" then
				local f = boss()
				spot = f and f.at
			elseif lk.at == "foe" or lk.at == "foes" then
				local list = foes()
				if lk.at == "foe" then
					spot = list[1] and list[1].at
				else
					-- (the middle of those in reach)
					local sum, n = V3.new(0, 0, 0), 0
					for i, f in list do
						if f.far < 60 and i <= 6 then
							sum += f.at / f.far ^ 0.5
							n += 1 / f.far ^ 0.5
						end
					end
					spot = if n > 0 then sum / n else nil
				end
			elseif type(lk.at) == "function" then
				spot = lk.at(K)
			else
				spot = lk.at
			end
			if spot and (V3.new(spot.X, at.Y, spot.Z) - at).Magnitude > 2 then
				toYaw = math.atan2(-(spot.X - at.X), -(spot.Z - at.Z)) + math.rad(lk.off or 0)
			end
		elseif lk.yaw then
			toYaw = math.rad(lk.yaw)
		end
		local pace = lk.pace or 5
		local c = World.cam
		local wantTurn = if toYaw then math.clamp(turnTo(yaw, toYaw) * pace, -7, 7) else 0
		local wantTilt = if toPitch then math.clamp((toPitch - pitch) * pace, -4, 4) else 0
		if lk.off and hand.touched then
			-- (held to one side: a hand on the mouse, so the lock's own help lets go, as in the game)
			hand.touched()
		end
		hand.turn = (hand.turn or 0) + (wantTurn - (hand.turn or 0)) * math.min(1, dt * 9)
		hand.tilt = (hand.tilt or 0) + (wantTilt - (hand.tilt or 0)) * math.min(1, dt * 9)
		c.turn, c.tilt = hand.turn, hand.tilt
	else
		hand.turn, hand.tilt = 0, 0
	end
end

-- one line of the timeline
local ACT: { [string]: (any) -> () } = {}
function ACT.press(a)
	press(a.press, a.long)
end
-- a move's key, again and again until it comes (what everybody does while a scene or the last move holds them)
function ACT.cast(a)
	local n, tries = World.casts, 0
	local function go()
		if World.casts > n or tries > (a.tries or 12) then
			return
		end
		tries += 1
		press(a.cast)
		h.vtask.delay(0.22, go)
	end
	go()
end
-- the lock: Tab until it is on the strongest
function ACT.lock()
	local tries = 0
	local function go()
		local b = boss()
		local at = K.Live.aimNow and K.Live.aimNow()
		if not b or tries > 5 or (K.locked and at and (V3.new(at[1], b.at.Y, at[3]) - b.at).Magnitude < 2) then
			return
		end
		tries += 1
		K.locked = true
		press("Tab")
		h.vtask.delay(0.2, go)
	end
	go()
end
function ACT.hold(a)
	if thumb(a.hold, a.long or 1) then
		return
	end
	input(a.hold, true)
end
function ACT.letgo(a)
	input(a.letgo, false)
end
function ACT.blow(a)
	press(if a.blow == "heavy" then "right" else "click")
end
function ACT.blows(a)
	-- (a string: n clicks, `every` seconds apart)
	for i = 1, a.blows do
		h.vtask.delay((i - 1) * (a.every or 0.32), function()
			press("click")
		end)
	end
end
function ACT.move(a)
	hand.move = if type(a.move) == "table" then table.clone(a.move) else { to = a.move, stop = a.stop }
	if a.long then
		hand.move.till = World.now() + a.long
	end
end
function ACT.stop()
	hand.move = nil
end
function ACT.look(a)
	hand.look = a.look or nil
end
-- (staging: where the boss's Health stands for the last act. least: it doesn't go under this for now. own = false:
-- the attack of its own, every third turn, gives way to another; its last one still comes)
function ACT.boss(a)
	local b = boss()
	hand.least = a.boss.least
	if a.boss.own ~= nil then
		hand.own = a.boss.own
	end
	if b and a.boss.health then
		b.m.hum.Health = b.m.hum.MaxHealth * a.boss.health
	end
end
function ACT.zoom(a)
	World.cam.zoom = a.zoom
end
function ACT.admin(a)
	-- (h.admin waits for the screens to settle, which nothing in a timeline may: the run ended there without a word)
	local p = table.clone(a.admin)
	p.sure, p.target = true, p.target or 4242
	-- (in a thread of its own: it waits for the server, and a step that waits ends the run too)
	h.vtask.spawn(function()
		local ok, err = pcall(h.actions.adminCall, p, function(r)
			print("      menu: " .. tostring(p.op) .. (if r and r.ok then " done" else " failed: " .. tostring(r and r.error)))
		end)
		if not ok then
			print("      menu: " .. tostring(p.op) .. " went wrong: " .. tostring(err))
		end
	end)
end
function ACT.say(a)
	-- (a message as the server sends it to this client)
	h.net.event:FireClient(me, table.unpack(a.say)) -- (see K.toClient)
end
function ACT.call(a)
	a.call(K)
end

K.act = ACT
-- a button on the screen by what it says (nil: none is there to be pressed)
function K.button(text: string): any
	local function seen(x: any): boolean
		while x and not x:IsA("ScreenGui") do
			if x:IsA("GuiObject") and not x.Visible then
				return false
			end
			x = x.Parent
		end
		return x ~= nil and x.Enabled
	end
	for _, b in me:FindFirstChildOfClass("PlayerGui"):GetDescendants() do
		if b:IsA("GuiButton") then
			local says = b:IsA("TextButton") and b.Text or ""
			for _, l in if string.find(says, text, 1, true) then {} else b:GetDescendants() do
				says ..= if l:IsA("TextLabel") then "|" .. l.Text else ""
			end
			if string.find(says, text, 1, true) and seen(b) then
				return b
			end
		end
	end
	return nil
end
function K.tap(b: any)
	for _, ev in { "MouseButton1Down", "MouseButton1Up", "Activated", "MouseButton1Click" } do
		pcall(h.fire, b, ev)
	end
end

local function gauge(to: number)
	pcall(function()
		HL.power.reigns.forms.gauge(session, to)
	end)
end
K.gauge = gauge

-- ── the place and the Hunter ────────────────────────────────────────────────────────────────
local function client(what: string, fn: () -> ())
	local ok, err = pcall(fn)
	if not ok then
		print("  didn't start: " .. what .. ": " .. string.sub(tostring(err), 1, 300))
	end
end
local rec0: number? = nil
local cap: any = nil
local huds: { string } = {}
local hudAt: { number } = {}
local defaults: any = {}
local spent = { shot = 0, hud = 0 }
if out and process.env.NOPIC ~= "1" then -- (NOPIC=1: only what happens and what is said, no pictures)
	cap = Capture.new(World, out)
end

-- the boards that hang in the world (damage numbers, names) laid on the screen where they are
local function boards(): { any }
	local cam = World.api.camera()
	local cf, d = cam.CFrame, h.device
	local tall = 2 * math.tan(math.rad(World.read(cam, "FieldOfView", 70)) / 2)
	local list = {}
	for _, o in World.others.BillboardGui do
		local g = o.real
		if World.read(g, "Enabled", true) ~= false then
			local on = World.read(g, "Adornee", nil) or g.Parent
			on = World.realOf[on] or on
			local base = nil
			if on and on.ClassName == "Attachment" then
				base = World.worldOf(on)
			elseif on and on:IsA("BasePart") then
				base = on.CFrame
			elseif on and on:IsA("Model") and on.PrimaryPart then
				base = on.PrimaryPart.CFrame
			end
			if base then
				local at = base.Position + (World.read(g, "StudsOffsetWorldSpace", nil) or V3.new(0, 0, 0))
				local v = cf:PointToObjectSpace(at) + (World.read(g, "StudsOffset", nil) or V3.new(0, 0, 0))
				local far = -v.Z
				if far > 0.5 and far < math.min(400, World.read(g, "MaxDistance", math.huge)) then
					local k = d.height / (far * tall) -- (pixels a stud)
					local s = g.Size
					local w, hh = s.X.Scale * k + s.X.Offset, s.Y.Scale * k + s.Y.Offset
					local x, y = d.width / 2 + v.X * k, d.height / 2 - v.Y * k
					local so = World.read(g, "SizeOffset", V2.new(0, 0))
					x, y = x + so.X * w, y - so.Y * hh
					if x > -w and x < d.width + w and y > -hh and y < d.height + hh then
						table.insert(list, { g = g, x = x, y = y, w = w, h = hh, far = far, top = World.read(g, "AlwaysOnTop", false) == true, at = at })
					end
				end
			end
		end
	end
	table.sort(list, function(a, b)
		return a.far > b.far
	end)
	return list
end
local function hud(t: number)
	local guis, defs = Rig.guis(h)
	for k, v in defs do
		defaults[k] = v
	end
	local bs = {}
	for _, b in boards() do
		-- (behind a wall: not seen, unless it is drawn over everything)
		if not b.top then
			local cam = World.api.camera().CFrame.Position
			local r, k = World.cast(cam, b.at - cam, nil, true)
			if r and k < 0.97 then
				continue
			end
		end
		local gs, dd = Rig.guis(h, { GetChildren = function()
			return { b.g }
		end })
		for k, v in dd do
			defaults[k] = v
		end
		if gs[1] and gs[1].children then
			table.insert(bs, { x = math.floor(b.x * 10) / 10, y = math.floor(b.y * 10) / 10, w = math.floor(b.w * 10) / 10, h = math.floor(b.h * 10) / 10, kids = gs[1].children })
		end
	end
	-- (Roblox shows its thumb stick and jump button only to somebody with a body)
	local ch = me and me.Character
	local s = serde.encode("json", { guis = guis, boards = bs, bodiless = if ch and ch:FindFirstChildOfClass("Humanoid") then nil else true }, false)
	if s ~= huds[#huds] then
		table.insert(huds, s)
	end
	table.insert(hudAt, #huds)
end
local shots = 0
local tourAt: number? = nil
local function look(i: number)
	local dir = out .. "/" .. i
	fs.writeDir(dir)
	local c = Capture.new(World, dir)
	for k, r in World.parts do
		r.sent, r.far = nil, nil
		World.fresh[k] = r
	end
	World.left, World.emits = {}, {}
	c.shot(0)
	c.shot(0)
	huds, hudAt = {}, {}
	hud(0)
	c.finish({ seconds = 0, fps = FPS, screen = { h.device.width, h.device.height }, inset = h.device.inset, touch = h.device.touch, hud = { 1, 1 }, hudDefaults = defaults, sounds = {} })
	fs.writeFile(dir .. "/hud.jsonl", table.concat(huds, "\n"))
end
World.onPicture = function(_dt: number)
	if tourAt then
		look(tourAt)
		tourAt = nil
	end
	if not rec0 or not cap then
		return
	end
	World.listen()
	World.findLoose()
	local t = World.now() - rec0
	if t >= shots / FPS - 1e-4 and shots < seconds * FPS then
		local c0 = os.clock()
		cap.shot(t)
		local c1 = os.clock()
		hud(t)
		spent.shot += c1 - c0
		spent.hud += os.clock() - c1
		shots += 1
	end
end
-- what is going on, once a second of the film
local told = 0
local function tell()
	local t = World.now() - (rec0 or World.now())
	if not rec0 or t < told then
		return
	end
	local f, ch, r = foes(), me.Character, body()
	local top = boss()
	-- (none in reach, and the hall still counts some: which, and where. One under the floor is this tool's fault, one
	-- behind a wall the game's)
	if #f == 0 then
		local out = {}
		pcall(function()
			local inst = HL.dungeons.of(me)
			local room = inst and inst.rooms[inst.at]
			for _, m in if room and room.state == "active" then room.monsters else {} do
				if m.hum.Health > 0 then
					local p = m.model.PrimaryPart.CFrame.Position
					table.insert(out, string.format("%s %.0f of %.0f at %.0f %.0f %.0f", m.hum.DisplayName or m.model.Name, m.hum.Health, m.hum.MaxHealth, p.X, p.Y, p.Z))
				end
			end
		end)
		if out[1] then
			print("      still counted: " .. table.concat(out, "; ", 1, math.min(#out, 4)))
		end
	end
	say(string.format("%d s (%.1f s shots, %.1f s screens): foes %d%s; Hunter %s at %d %d %d%s", told, spent.shot, spent.hud, #f,
		if top then string.format(", %s %d%%, %d away", top.m.def and top.m.def.name or "?", 100 * top.m.hum.Health / top.m.hum.MaxHealth, top.far) else "",
		if ch then tostring(math.floor(ch:FindFirstChildOfClass("Humanoid").Health)) else "gone", if r then r.CFrame.X else 0, if r then r.CFrame.Y else 0, if r then r.CFrame.Z else 0,
		if ch and (tonumber(ch:GetAttribute("FormUntil")) or 0) > 0 then ", form on" else ""))
	told += 1
	if process.env.EVENTS then
		local list, n = {}, 0
		for _, e in World.said or {} do
			local p = e[2]
			local k = string.format("%s%s%s%s", tostring(p.fx or p.type or p.kind or "?"), if p.ev then ":" .. tostring(p.ev) else "", if p.how then ":" .. tostring(p.how) else "", if type(p.id) == "string" then ":" .. p.id else "")
			if p.fx ~= "dmg" and p.fx ~= "mpos" then
				list[k] = (list[k] or 0) + 1
			end
		end
		World.said = {}
		local out_ = {}
		for k, c in list do
			n += 1
			table.insert(out_, k .. (if c > 1 then "x" .. c else ""))
		end
		table.sort(out_)
		if n > 0 then
			print("      " .. string.sub(table.concat(out_, " "), 1, 700))
		end
	end
end
-- WHO=8.3,15:570:40: whose is this? At 8.3 s the names of the long beams before the camera; at 15 s the parts under
-- the spot 570, 40 of the picture (1280 x 720), nearest first
local asked: { { number } } = {}
for t, x, y in string.gmatch((process.env.WHO or "") .. ",", "([%d%.]+):?(%d*):?(%d*),") do
	table.insert(asked, { tonumber(t) :: number, tonumber(x) :: any, tonumber(y) :: any })
end
local function whose()
	if not rec0 or not asked[1] or World.now() - rec0 < asked[1][1] then
		return
	end
	local ask = table.remove(asked, 1) :: { number }
	local camera = World.api.camera()
	local cam = camera.CFrame
	if ask[2] then
		local f = math.tan(math.rad(camera.FieldOfView) / 2)
		local x, y = (ask[2] / 640 - 1) * f * 16 / 9, (1 - ask[3] / 360) * f
		local from, dir = cam.Position, cam:VectorToWorldSpace(h.roblox.Vector3.new(x, y, -1)) * 600
		print(string.format("  under %d, %d at %.2f s:", ask[2], ask[3], ask[1]))
		local list = {}
		for _, r in World.parts do
			local t = World.boxHit(r, from.X, from.Y, from.Z, dir.X, dir.Y, dir.Z)
			if t and World.read(r.real, "Transparency", 0) < 0.99 then
				table.insert(list, { t, r.real:GetFullName() })
			end
		end
		table.sort(list, function(a, b)
			return a[1] < b[1]
		end)
		for i = 1, math.min(8, #list) do
			print(string.format("    %.0f studs: %s", list[i][1] * dir.Magnitude, list[i][2]))
		end
		return
	end
	print(string.format("  the long beams at %.2f s:", ask[1]))
	for _, o in World.others.Beam do
		pcall(function()
			local b = o.real
			local a0, a1 = b.Attachment0, b.Attachment1
			if a0 and a1 and World.read(b, "Enabled", true) then
				local p, q = World.worldOf(a0).Position, World.worldOf(a1).Position
				local m = cam:PointToObjectSpace((p + q) / 2)
				if (p - q).Magnitude > 6 and m.Z < 0 and m.Z > -70 and math.abs(m.X) < 20 and math.abs(m.Y) < 12 then
					print(string.format("    %s: %.1f long, %.0f before the camera, %.1f up", b:GetFullName() .. " of " .. a0:GetFullName(), (p - q).Magnitude, -m.Z, m.Y))
				end
			end
		end)
	end
end
-- CAN YOU SEE WHO YOU ARE HITTING? In every picture of a fight: of the nearest foe (within a blow's reach), how much is
-- on the picture and not behind your own Hunter, a wall or a pillar. Told at the end; its worst moments by their second
local view = { n = 0, sum = 0, good = 0, gone = 0, worst = {}, at = 0 }
local function watch()
	if not rec0 or shots == view.at then
		return
	end
	view.at = shots
	local f, ch = foes()[1], me.Character
	if not f or f.far > 15 or not ch or h.require(h.clientRoot.Cinematics).active() == true then
		return
	end
	local camera = World.api.camera()
	local cam = camera.CFrame
	local ok, _, size = pcall(function()
		return f.m.model:GetBoundingBox()
	end)
	local tall = if ok and size then math.min(size.Y, 30) else 5
	local wide = if ok and size then math.min(math.max(size.X, size.Z), 20) * 0.6 else 3
	local root = f.m.model.PrimaryPart
	local low = f.at.Y - root.Size.Y / 2 - (World.read(World.realOf[f.m.hum] or f.m.hum, "HipHeight", 0) or 0)
	local own = {}
	for _, r in World.parts do
		local real = r.real
		if real:IsDescendantOf(World.realOf[ch] or ch) and World.read(real, "Transparency", 0) + World.read(real, "LocalTransparencyModifier", 0) < 0.5 then
			table.insert(own, r)
		end
	end
	local tanY = math.tan(math.rad(camera.FieldOfView) / 2)
	local tanX = tanY * h.device.width / h.device.height
	local seen, all = 0, 0
	for i = 0, 4 do
		for k = 0, 4 do
			local at = V3.new(f.at.X, low + tall * (0.12 + 0.19 * i), f.at.Z) + cam.RightVector * (wide * (k - 2) / 4)
			local dir = at - cam.Position
			local q = cam:PointToObjectSpace(at)
			all += 1
			if q.Z < 0 and math.abs(q.X) < -q.Z * tanX and math.abs(q.Y) < -q.Z * tanY then
				local hid = false
				for _, r in own do
					local t = World.boxHit(r, cam.Position.X, cam.Position.Y, cam.Position.Z, dir.X, dir.Y, dir.Z)
					if t and t < 1 then
						hid = true
						break
					end
				end
				if not hid and World.cast(cam.Position, dir * 0.94, nil, true) then
					hid = true
				end
				seen += if hid then 0 else 1
			end
		end
	end
	local part = seen / all
	view.n += 1
	view.sum += part
	view.good += if part >= 0.5 then 1 else 0
	if part < 0.2 then
		view.gone += 1
		if #view.worst < 12 then
			table.insert(view.worst, string.format("%.1f", World.now() - rec0))
		end
	end
end
local pictures = World.onPicture
World.onPicture = function(dt: number)
	pictures(dt)
	whose()
	tell()
	local ok, err = pcall(watch)
	if not ok and not view.err then
		view.err = true
		print("  (who can be seen: " .. tostring(err) .. ")")
	end
end
World.said = if process.env.EVENTS then {} else nil

World.Rig.run(h, function()
	h.keepCutscenes, h.keep3d, h.keepWalks = true, true, true
	local C = h.clientRoot
	U = h.service("UserInputService")
	-- the client's own start (src/client/init.client.luau), without its loading screen and its opening
	client("lights", function()
		h.require(C.LightGuard).start()
	end)
	client("sound", function()
		h.require(C.Sfx).start(h.Config.sfx)
		h.require(C.UiSounds).start()
		h.require(C.WorldSfx).start()
	end)
	h.startApp()
	client("the bodies", function()
		h.require(h.sharedRoot.Hunter.Outfit).startClient()
		h.require(C.FaceMoves).start(h.require(C.PlayerAnim))
	end)
	for _, m in { "DungeonMood", "WorldGlow", "IslandSkin" } do
		client(m, function()
			h.require(C[m]).start()
		end)
	end
	client("the kits", function()
		h.require(h.sharedRoot.Hunter.KitFromData).start()
		h.require(C.KitDresser).start({ hunter = h.sharedRoot.Hunter })
	end)
	for _, m in { "ClothPhysics", "WeaponIdle", "WeaponShift", "Graphics" } do
		client(m, function()
			h.require(C[m]).start()
		end)
	end
	local S = h.S
	for p in S.sessions do
		me = p
	end
	session = S.sessions[me]
	K.me, K.session, K.S = me, session, S
	local who = scene.hunter or {}
	local life = S.sim:newLife({ seed = who.seed or scene.seed or 77, difficulty = "normal", gender = who.gender })
	life.first, life.last = who.first or "Rowan", who.last or life.last
	pcall(function()
		me.Name = life.first -- (what the game's own cards call them)
	end)
	local bornAs = life.form
	life.age, life.year, life.form = who.age or 27, 9, "hunter_c"
	life.flags.awakened, life.flags.licensed = true, true
	life.flags["class_" .. (who.class or "fighter")] = true
	life.pending, life.queue, life.scheduled = nil, {}, {}
	session.profile.Data.life = life
	session.openingFinished = true
	h.pushLife()
	local Live = h.require(C.HunterLive)
	hand.touched = h.require(C.PlayerCamera).touched
	hand.own = h.require(C.PlayerCamera).look
	h.vtask.spawn(function()
		Live.start({ backdrops = {} })
	end)
	h.vtask.spawn(function()
		pcall(h.require(C.Movement).start)
	end)
	h.wait(1)
	-- (somebody who has played before: no first-time tips)
	if not who.tips then
		h.call("setSetting", { key = "tips", value = false })
	end
	-- SOMETHING ON THE LIFE SCREEN (scene.home): the life isn't out in the city yet. scene.home(K, begin) does it all, and
	-- begin() starts the film
	if scene.home then
		K.HL, K.Live, K.life, K.bornAs = S.HunterLive, Live, life, bornAs
		HL = S.HunterLive
		scene.home(K, function()
			World.live = true
			K.began, rec0 = World.now(), World.now()
			say("the film begins")
		end)
		while rec0 and World.now() < rec0 + seconds and not K.enough do
			h.wait(0.25)
		end
		seconds = math.min(seconds, World.now() - (rec0 or 0))
		return
	end
	-- A CHILDHOOD MOMENT (scene.child = { age, id, again? }): at home, with that card up, which is walked
	-- (client/Childhood). The film begins as the picture comes up; the hands go where the play wants them
	if scene.child then
		local c = scene.child
		K.HL, K.Live, K.life = S.HunterLive, Live, life
		HL = S.HunterLive
		life.age, life.year, life.form, life.flags = c.age, c.age + 5, bornAs, {}
		life.pending, life.queue, life.scheduled = nil, {}, {}
		for _, role in { "pal", "rival" } do
			S.sim.pack.lifeStory.ensure(S.sim, life, role)
		end
		life.kid = { again = c.again }
		if c.setup then
			c.setup(K)
		end
		-- (the models on: a player has read cards for a minute before the first walk, and the kits were built meanwhile. Here
		-- a second of reading is as long as it takes, so they're built at once. KITS=0: the plain parts, as on a device that
		-- can't make meshes)
		if process.env.KITS ~= "0" then
			local KFD, KD = h.require(h.sharedRoot.Hunter.KitFromData), h.require(C.KitDresser)
			local was, from = KFD.BUDGET, os.clock()
			KFD.BUDGET = 2
			local till = World.now() + 240
			while World.now() < till and KFD.state("world") ~= "ready" and KFD.state("world") ~= "failed" do
				h.wait(0.05)
			end
			KFD.BUDGET, KD.BUDGET = was, 0.05
			say(string.format("the kits: people %s, world %s (%.0f s)", tostring(KFD.state("kit")), tostring(KFD.state("world")), os.clock() - from))
		end
		life.pending = c.id
		World.live = true
		h.vtask.spawn(h.pushLife) -- (it waits until the screen is still, and this one won't be)
		local Childhood = h.require(C.Childhood)
		local limit = World.now() + 40
		while World.now() < limit and not (Childhood.now and (Childhood.now.people or c.again)) do
			h.wait(0.05)
		end
		local X = Childhood.now
		if not X then
			error("the walk never began: " .. tostring(life.pending))
		end
		say("the walk has begun: " .. c.id)
		if process.env.KITS ~= "0" then
			h.vtask.delay(6, function()
				local st = h.require(C.KitDresser).stats()
				say(string.format("dressed: %d world meshes on %d of %d parts, %s", st.worldMeshes, st.worldDressed, st.worldParts, tostring(st.safe and st.why or "all well")))
			end)
		end
		local stuck, hopAt = 0, 0
		local pulledAt, walked, filmed = -9, 0, 0
		hand.move = { stop = 1.2, to = function()
			if X.target and X.at and not X.keysOff then
				local x, s_, y = X.target()
				return X.world(x, s_, y)
			end
			return nil
		end }
		local function hop()
			local hum = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
			if hum and World.now() > hopAt then
				hopAt = World.now() + 0.5
				hum.Jump = true
			end
		end
		local start = World.now() + (scene.warm or 0)
		K.began, rec0 = start, start
		local lastAt = nil
		h.service("RunService"):BindToRenderStep("IngameHands", 100, function(dt)
			local t = World.now() - start
			hands(dt)
			local r = body()
			if r and World.wish.Magnitude > 0.1 then
				-- (a hand on the mouse: the look goes where you go, unhurried)
				local w = World.wish
				local yaw = camYaw()
				World.cam.turn = math.clamp(turnTo(yaw, math.atan2(-w.X, -w.Z)) * 2.2, -3, 3)
				local at = r.CFrame.Position
				local went = if lastAt then V3.new(at.X - lastAt.X, 0, at.Z - lastAt.Z).Magnitude else 1
				stuck = if went < 4 * dt then stuck + dt else 0
				if stuck > 0.12 then
					hop()
				end
				lastAt = at
			end
			if X.presser and World.now() - pulledAt > 0.55 then
				pulledAt = World.now()
				h.vtask.spawn(h.press, "Press")
			end
			if Childhood.now then
				walked += dt
				filmed += if X.filming then dt else 0
			end
			if scene.step then
				scene.step(K, t, dt, X, hop)
			end
		end)
		while World.now() < start + seconds and (Childhood.now or World.now() < (K.overAt or math.huge)) do
			if not Childhood.now and not K.overAt then
				K.overAt = World.now() + (scene.tail or 4)
				say(string.format("the walk is over after %.1f s, %.1f of them filmed; the life keeps: ", walked, filmed) .. serde.encode("json", life.kid or {}))
			end
			h.wait(0.1)
			if not Childhood.now and not K.overAt then
				K.overAt = World.now() + (scene.tail or 4)
				say(string.format("the walk is over after %.1f s, %.1f of them filmed; the life keeps: ", walked, filmed) .. serde.encode("json", life.kid or {}))
			end
		end
		seconds = math.min(seconds, World.now() - start)
		return
	end
	h.call("hwWalk", { on = true })
	h.wait(1)
	HL = S.HunterLive
	K.HL, K.Live, K.life = HL, Live, life
	say("in the city")
	-- (preset: a Hunter as the testers' menu dresses one: "start" is an E-rank who just woke up, "typicalC")
	if who.preset then
		h.admin({ op = "preset", id = who.preset, class = who.class or "fighter" })
		if who.age then
			life.age = who.age
		end
		-- (the body that stood there while its life was made: whole, as somebody who walks out of their door is)
		pcall(function()
			local hum = me.Character:FindFirstChildOfClass("Humanoid")
			hum.Health = hum.MaxHealth
		end)
	end
	if who.monarch then
		h.admin({ op = "monarch", id = who.monarch, tier = who.tier or 3 })
		h.admin({ op = "wake" })
	elseif who.sub then
		h.admin({ op = "subclass", id = who.sub, tier = who.tier or 3 })
	end
	if who.arch then
		h.admin({ op = "arch", to = "done" })
	end
	for _, a in who.admin or {} do
		h.admin(a)
	end
	h.wait(0.5)
	local place = scene.place or {}
	World.live = true
	-- (only a look at some places, one picture of each: OUTDIR/<n>)
	for i, g in scene.tour or {} do
		local at = table.clone(g)
		at.op = "gateIn"
		h.admin(at)
		h.wait(1.4)
		if g.room then
			h.admin({ op = "gateNext" })
			h.wait(0.6)
		end
		local l = body().CFrame.LookVector
		World.cam.yaw, World.cam.pitch, World.cam.zoom, World.cam.set = math.deg(math.atan2(-l.X, -l.Z)), -10, 18, true
		if g.wait then
			h.wait(g.wait)
			World.cam.pitch, World.cam.set = -10, true
		end
		h.wait(1)
		tourAt = i -- (files are written from the main thread: World.onPicture)
		h.wait(0.1)
		say("a look at", g.dungeon, g.layout, "foes", #foes())
		for _, f in foes() do
			print("   ", f.m.kind, f.m.def and f.m.def.name, math.floor(f.m.hum.MaxHealth), "at", math.floor(f.far))
		end
	end
	if scene.tour then
		return
	end
	if place.gate then
		-- (hunter.met: they have beaten this place's boss before, so its entrance and its changes are the short ones)
		if who.met then
			local ok, err = pcall(function()
				local HW = h.require(h.sharedRoot.Engine.HunterWorld)
				local id = h.require(h.sharedRoot.Games.BitLeveling.DungeonTypes).bossId(place.gate.dungeon, place.gate.rank or 6)
				local gw = HW.state(life)
				gw.bossMet = gw.bossMet or {}
				gw.bossMet[id] = true
				for i = 1, 9 do
					gw.bossMet[id .. "#" .. i] = true
				end
			end)
			if not ok then
				print("  met: " .. tostring(err))
			end
		end
		-- (the boss's moments for a group, "watch the runes, step on them in order": left out)
		if place.moments == false then
			h.require(h.serverRoot.HunterLive.BossGames).start = function()
				return nil
			end
		end
		local g = table.clone(place.gate)
		g.op = "gateIn"
		local boss_ = g.boss == true
		g.boss = nil
		h.admin(g)
		h.wait(1.2)
		-- (who comes along: { { name, class, rank } }, as a guild's people do)
		if place.party then
			local D = HL.dungeons
			local inst = D.of(me)
			local list = {}
			for i, a in place.party do
				table.insert(list, { key = "mate" .. i, name = a.name or ({ "Mina", "Tobin", "Sera", "Dax" })[i], class = a.class, rank = a.rank or place.gate.rank or 1, hp = 1, maxHp = 1 })
			end
			inst.alliesIn = nil
			inst.hostLife.battle.allies = list
			local ok, err = pcall(D.bringAllies, inst)
			if not ok then
				print("  the party: " .. tostring(err))
			end
			h.wait(0.3)
		end
		if boss_ then
			if place.ordinary then
				h.admin({ op = "gateEnchant", on = false })
			end
			h.admin({ op = "gateBoss" })
			-- (the powers they would have picked on the way here)
			for i = 1, place.powers or 0 do
				h.wait(0.12)
				h.call("hwPower", { pick = (i - 1) % 3 + 1 })
			end
			if who.met then
				me:SetAttribute("StringsKnown", true)
			end
		end
		if place.room then
			local inst = HL.dungeons.of(me)
			-- (room = "mid": the hall its mid-boss holds)
			local n = place.room
			for i, room in if n == "mid" and inst then inst.rooms else {} do
				if room.mid and n == "mid" then
					n = i
				end
			end
			if type(n) ~= "number" then
				print("  no mid-boss in this Gate")
				n = 2
			end
			h.admin({ op = "gateNext" })
			for _ = 2, n - 1 do
				h.wait(0.1)
				h.admin({ op = "gateNext" })
			end
		end
		-- (the party comes to the hall we were put in)
		local inst = HL.dungeons.of(me)
		local at = body().CFrame
		for i, r in inst and place.party and inst.allies or {} do
			pcall(function()
				r.model:PivotTo(at * CF.new((if i % 2 == 0 then 1 else -1) * (3 + i), 0, 2 + i))
			end)
		end
	elseif place.go then
		h.admin({ op = "goTo", id = place.go })
	end
	h.wait(0.6)
	if place.setup then
		place.setup(K)
	end
	-- the foes the scene asks for, on the floor, in front of the Hunter (x to the right, z ahead)
	local r = body()
	local face = r.CFrame
	local dungeon = me.Character:GetAttribute("Dungeon")
	if scene.monsters and scene.monsters.only then
		for _, m in table.clone(HL.npcs.monsters) do
			pcall(HL.npcs.removeMonster, m)
		end
	end
	-- (the room's own boss, tougher or weaker than it comes: so that the fight is as long as the film)
	if place.tough then
		local b = boss()
		b.m.hum.MaxHealth *= place.tough
		b.m.hum.Health = b.m.hum.MaxHealth
		b.m.lastHp = b.m.hum.Health
		local inst = HL.dungeons.of(me)
		if inst and inst.boss then
			inst.boss.maxHp = b.m.hum.MaxHealth
		end
	end
	for _, s in ipairs(scene.monsters or {}) do -- (ipairs: `only` is no foe)
		for i = 1, #s.at do
			local at = face:PointToWorldSpace(V3.new(s.at[i][1], 0, -s.at[i][2]))
			local hit = h.Loader.globals.TestRaycast(at + V3.new(0, 6, 0), V3.new(0, -40, 0), nil)
			at = if hit then hit.Position else at - V3.new(0, 3, 0)
			local ok, m = pcall(HL.npcs.spawnMonster, s.rank or 6, at, 870001, s.id, true)
			if ok and m then
				m.dungeon = dungeon
				m.hum.MaxHealth *= s.tough or 1
				m.hum.Health = m.hum.MaxHealth
				m.lastHp = m.hum.Health
				m.def.dmg *= s.hard or 1
			else
				print("  no such foe:", s.id, m)
			end
		end
	end
	if scene.setup then
		scene.setup(K)
	end
	if scene.camera then
		local c = World.cam
		c.zoom, c.now = scene.camera.zoom or c.zoom, scene.camera.zoom or c.zoom
		if scene.camera.yaw then
			c.yaw = scene.camera.yaw
		else
			local l = face.LookVector
			c.yaw = math.deg(math.atan2(-l.X, -l.Z))
		end
		c.pitch = scene.camera.pitch or c.pitch
		c.set = true
	end
	h.wait(0.2)
	say("the scene begins; foes: " .. #foes())
	for _, f in foes() do
		print("   ", f.m.kind, f.m.def and f.m.def.name, math.floor(f.m.hum.Health), "at", math.floor(f.far))
	end
	-- the timeline, and the pictures
	local start = World.now() + warm
	K.began = start
	World.reportAfresh()
	local line = table.clone(scene.timeline or {})
	table.sort(line, function(a, b)
		return a.t < b.t
	end)
	local at = 1
	h.service("RunService"):BindToRenderStep("IngameHands", 100, function(dt)
		local t = World.now() - start
		while line[at] and t >= line[at].t do
			local a = line[at]
			at += 1
			for k in a do
				if ACT[k] then
					local ok, err = pcall(ACT[k], a)
					if not ok then
						print("  the timeline at " .. a.t .. ": " .. tostring(err))
					end
				end
			end
		end
		hands(dt)
		if hand.own == false then
			local inst = HL.dungeons.of(me)
			local b = inst and inst.boss
			if b and (b.beat or 0) % 3 == 1 then
				b.beat += 1
			end
		end
		if hand.least then
			local b = boss()
			if b and b.m.hum.Health > 0 and b.m.hum.Health < b.m.hum.MaxHealth * hand.least then
				b.m.hum.Health = b.m.hum.MaxHealth * hand.least
			end
		end
		if World.down.Space then
			-- (held, Roblox asks for a jump again and again)
			pcall(function()
				U.JumpRequest:Fire()
			end)
		end
		if scene.step then
			scene.step(K, t, dt)
		end
	end)
	rec0 = start
	-- (K.enough: the scene has nothing more to show, or whoever plays it got stuck)
	while World.now() < start + seconds and not K.enough do
		h.wait(0.25)
	end
	seconds = math.min(seconds, World.now() - start)
end, nil, 900)
if not rec0 then
	for _, e in h.errors do
		print("  error: " .. string.sub(tostring(e), 1, 900))
	end
	error("the scene never began", 0)
end

if cap and not scene.tour then
	local sounds = {}
	for _, s in World.sounds do
		if s.t <= rec0 + seconds then
			local function rel(list: any): any
				for _, k in list or {} do
					k[1] = math.floor((k[1] - rec0) * 1000 + 0.5) / 1000
				end
				return list
			end
			table.insert(sounds, { t = s.t - rec0, id = s.id, name = s.name, speed = s.speed, speeds = rel(s.speeds), looped = s.looped, vol = rel(s.vol), at = rel(s.at), stop = s.stop and s.stop - rec0, min = s.min, max = math.min(1e5, s.max), group = s.group, from = s.from, by = s.by })
		end
	end
	local r = cap.finish({ seconds = seconds, fps = FPS, screen = { h.device.width, h.device.height }, inset = h.device.inset, touch = h.device.touch, hud = hudAt, hudDefaults = defaults, sounds = sounds, name = name, music = scene.music })
	fs.writeFile(out .. "/hud.jsonl", table.concat(huds, "\n"))
	say(string.format("%d pictures, %.1f MB of parts, %d shapes (%d triangles), %d screens, %d sounds", shots, r.bytes / 1e6, r.shapes, r.tris, #huds, #sounds))
	for k, v in cap.missed do
		print("  not drawn:", k, v)
	end
	if view.n > 0 then
		say(string.format("the one you hit: %d%% of it to see on average; half of it or more in %d of %d pictures, next to nothing in %d%s", 100 * view.sum / view.n, view.good, view.n, view.gone, if view.worst[1] then " (at " .. table.concat(view.worst, ", ") .. " s)" else ""))
	end
end
if process.env.PROFILE then
	World.report(tonumber(process.env.PROFILE_ROWS) or 60)
end
for k, v in World.unknown do
	if string.find(k, "no default", 1, true) then
		print("  unknown", k, v)
	end
end
local seen, kinds = {}, 0
for _, e in h.errors do
	local k = string.sub(e, 1, 260)
	if not seen[k] and kinds < 14 then
		seen[k] = true
		kinds += 1
		print("  ERR " .. string.sub(e, 1, 600))
	end
end
print("errors:", #h.errors)
