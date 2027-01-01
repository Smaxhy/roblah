--[[
	WHAT A MODE SOUNDS LIKE, CHECKED (client/FormSfx over client/WorldSfx, on real Roblox instance types).
		lune run tests/form_sfx_check
	A fake clock runs every delay, wait and tween; nothing can be heard here, so this checks what is played when.
	  1. every Monarch's crown, every class and the Arch Monarch have a row; every sound in it exists;
	     no two have the same tone
	  2. the draw ends on the burst, with its recording entered so that its last moment is that moment
	  3. the tone is there as long as the mode is, never louder than a blow; a small sound now and then;
	     it sinks at the end; nothing is left once it is off, spent, over, or the body is gone
	  4. your hits get their top, not more often than GAP; nobody else's do
	  5. others: two tones at most, quieter; none on Low
	  6. the music: a fight goes to its biggest part, six wings have a track, and it goes back
	  7. six people taking theirs at once stay under the voice cap, and yours is all there
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local failures = 0
local function check(ok, msg, more)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and more then "\n        " .. tostring(more) else ""))
	if not ok then
		failures += 1
	end
end

-- ── the clock ──
local now, order = 0, 0
local waiting = {}
local function put(at, co, ...)
	order += 1
	table.insert(waiting, { at = at, n = order, co = co, args = table.pack(...) })
end
local function go(w)
	local ok, err = coroutine.resume(w.co, table.unpack(w.args, 1, w.args.n))
	if not ok then
		check(false, "no errors", err)
	end
end
local function runFor(seconds)
	local target = now + seconds
	while true do
		table.sort(waiting, function(a, b)
			return if a.at == b.at then a.n < b.n else a.at < b.at
		end)
		local w = waiting[1]
		if not w or w.at > target + 1e-9 then
			break
		end
		table.remove(waiting, 1)
		now = math.max(now, w.at)
		go(w)
	end
	now = target
end
local taskStub = {
	delay = function(t, fn, ...)
		put(now + (t or 0), coroutine.create(fn), ...)
	end,
	spawn = function(fn, ...)
		go({ co = coroutine.create(fn), args = table.pack(...) })
	end,
	defer = function(fn, ...)
		put(now, coroutine.create(fn), ...)
	end,
	wait = function(t)
		put(now + math.max(t or 0.03, 0.016), coroutine.running(), t)
		return coroutine.yield()
	end,
}

local LONG = 4 -- (every recording is four seconds here)
local played = {}
roblox.implementMethod("Sound", "Play", function(self)
	self.TimeLength = LONG
	table.insert(played, { name = self.Name, vol = self.Volume, speed = self.PlaybackSpeed, looped = self.Looped, t = now, s = self })
end)
roblox.implementMethod("Sound", "Stop", function() end)
for _, ev in { "Ended", "AncestryChanged", "Loaded" } do
	roblox.implementProperty("Sound", ev, function()
		return { Connect = function() end, Once = function() end }
	end)
end
roblox.implementProperty("Attachment", "WorldPosition", function(self)
	return self.Position
end)

local dm = I.new("DataModel")
local workspace = dm:GetService("Workspace")
local cam = I.new("Camera")
cam.CFrame = roblox.CFrame.new(0, 5, 0)
cam.Parent = workspace
workspace.CurrentCamera = cam
roblox.implementMethod("Workspace", "GetServerTimeNow", function()
	return now
end)
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local function find(_, name)
	return if name == "LifeSim" then shared else nil
end
local services = {
	Players = { LocalPlayer = { Name = "Tester", UserId = 101 } }, ReplicatedStorage = { WaitForChild = find, FindFirstChild = find },
	Workspace = workspace, SoundService = dm:GetService("SoundService"), ContentProvider = { PreloadAsync = function() end },
	UserInputService = { TouchEnabled = false, KeyboardEnabled = true, InputBegan = { Connect = function() end } },
	RunService = { RenderStepped = { Connect = function() end }, Heartbeat = { Connect = function() end }, IsStudio = function()
		return false
	end },
	TweenService = { Create = function(_, obj, info, goal)
		return { Play = function()
			taskStub.delay(info and info.Time or 0, function()
				for k, v in goal do
					pcall(function()
						obj[k] = v
					end)
				end
			end)
		end, Cancel = function() end, Completed = { Connect = function() end } }
	end },
}
local seed = 7
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = roblox.CFrame,
	Color3 = roblox.Color3, Enum = roblox.Enum, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence,
	NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	TweenInfo = { new = function(t)
		return { Time = t }
	end },
	Random = { new = function()
		seed += 1
		local r = seed
		local function nxt()
			r = (r * 1103515245 + 12345) % 2147483648
			return r / 2147483648
		end
		return { NextInteger = function(_, a, b)
			return a + math.floor(nxt() * (b - a + 1))
		end, NextNumber = function(_, a, b)
			return (a or 0) + nxt() * ((b or 1) - (a or 0))
		end }
	end },
	task = taskStub, os = setmetatable({ clock = function()
		return now
	end }, { __index = os }),
	game = { GetService = function(_, name)
		return services[name] or dm:GetService(name)
	end },
	warn = function(...)
		check(false, "no warning", table.concat({ ... }, " "))
	end,
}
math.randomseed(5)
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Config = Loader.require(shared.Config)
local Sfx = Loader.require(client.Sfx)
local W = Loader.require(client.WorldSfx)
local F = Loader.require(client.FormSfx)
pcall(Sfx.start, Config.sfx)
W.start()
local music = {}
F.use({ Music = {
	duck = function(a, s)
		table.insert(music, "duck")
	end, power = function(c)
		table.insert(music, "power " .. tostring(c))
	end, surge = function()
		table.insert(music, "surge")
	end, prepare = function(c)
		table.insert(music, "prepare " .. c)
	end,
} })
runFor(0.5)

local LOOKS = { rise = "fire", voice = "thunder" }
local function body(x)
	local m = I.new("Model")
	local p = I.new("Part")
	p.Name = "HumanoidRootPart"
	p.CFrame = roblox.CFrame.new(x or 0, 3, 0)
	p.Position = roblox.Vector3.new(x or 0, 3, 0)
	p.AssemblyLinearVelocity = roblox.Vector3.new(0, 0, 30)
	p.Parent = m
	m.PrimaryPart = p
	m.Parent = workspace
	return m, p
end
local function who(o)
	local t = { class = "fighter", tier = 3, own = true, low = false, burst = 0.8, look = LOOKS }
	for k, v in o or {} do
		t[k] = v
	end
	return t
end
local function loops()
	local n = 0
	for _, p in played do
		if p.looped and p.s.Parent ~= nil then
			n += 1
		end
	end
	return n
end
local function since(t, name)
	local out = {}
	for _, p in played do
		if p.t >= t - 1e-6 and (name == nil or p.name == name) then
			table.insert(out, p)
		end
	end
	return out
end
local function quiet()
	runFor(12)
	W.stopAll()
	table.clear(played)
	table.clear(music)
end

print("1. who sounds like what")
local Subs = Loader.require(shared.Hunter.Subclasses)
local FormFxSource = require("@lune/fs").readFile("src/client/FormFx.luau")
do
	local none, bad, seen, same = {}, {}, {}, {}
	for _, x in Subs.byId do
		if x.monarch and not F.WHO[x.monarch.id] then
			table.insert(none, x.monarch.id)
		end
	end
	for _, c in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
		if not F.WHO[c] then
			table.insert(none, c)
		end
	end
	check(#none == 0, "every crown and every class has a row", table.concat(none, " "))
	local n = 0
	for id, r in F.WHO do
		n += 1
		local names = { r.draw[1], r.loop[1], r.blow[1], r.out[1], r.air and r.air[1] or r.loop[1] }
		for i = 4, #r.pulse do
			table.insert(names, r.pulse[i])
		end
		for _, name in names do
			local el = string.match(name, "^magic%.(%w+)%.impact$")
			if not (if el then W.element(el) == el else W.has(name)) then
				table.insert(bad, id .. ": " .. name)
			end
		end
		local tone = string.format("%s %.2f %s", r.loop[1], r.loop[3], r.pulse[4])
		if seen[tone] then
			table.insert(same, id .. " = " .. seen[tone])
		end
		seen[tone] = id
	end
	check(#bad == 0, "every sound in them exists", table.concat(bad, "; "))
	check(#same == 0, string.format("%d tones, no two alike", n), table.concat(same, "; "))
	local voices = {}
	for name in string.gmatch(FormFxSource, 'voice = "([%w%._]+)"') do
		if not W.has(name) then
			table.insert(voices, name)
		end
	end
	check(#voices == 0, "every voice in FormFx exists", table.concat(voices, " "))
end

print("2. the draw and the burst")
for _, tier in { 0, 1, 2, 3, 4 } do
	quiet()
	local ch, root = body()
	local w = who({ tier = tier, reign = "storm", burst = if tier == 4 then 1.2 else 0.8 })
	local t0 = now
	F.coming(ch, root, w)
	local name = if tier == 4 then "cine.whiteout" elseif tier >= 2 then "ab.charge.big" else "wind.suck"
	local rush = since(t0, name)[1]
	local want = rush and LONG - w.burst * rush.speed - 0.06
	check(rush and math.abs(rush.s.TimePosition - want) < 0.02, string.format("tier %d: %s ends on the burst", tier, name), rush and rush.s.TimePosition)
	runFor(w.burst + 0.1)
	check(rush and rush.s.Parent == nil, "  and is gone right after it")
	local t1 = now
	F.burst(ch, root, w)
	runFor(0.5)
	local layers = #since(t1)
	check(layers >= 3 + math.min(tier, 3), string.format("  %d layers in the burst", layers))
	ch:Destroy()
end

print("3. the tone")
do
	for id in F.WHO do
		quiet()
		local ch, root = body()
		local w = who(if id == "arch" then { tier = 4 } elseif #id >= 4 and table.find({ "fighter", "mage", "assassin", "tanker", "ranger", "healer" }, id) then { tier = 0, class = id } else { tier = 3, reign = id })
		ch:SetAttribute("FormUntil", now + 20)
		local t0 = now
		F.on(ch, root, w)
		runFor(16)
		local n, small = loops(), 0
		for _, p in since(t0) do
			small += if p.looped then 0 else 1
		end
		local hum = F.WHO[id].loop[1] -- (a beep's or a synth's hum is played by what FilmBank says instead)
		local tone = since(t0, (W.CAST.loop or {})[hum] and W.CAST.loop[hum][1] or hum)[1]
		local mid = tone and tone.s.Volume or 0
		local s0 = tone and tone.s.PlaybackSpeed or 0
		runFor(3.7)
		local low = tone and tone.s.PlaybackSpeed or 0
		F.off(ch)
		runFor(1)
		local ok = n == (if id == "arch" then 2 else 1) and small >= 2 and small <= 9 and mid > 0.05 and mid < 0.45 and low < s0 * 0.85 and loops() == 0
		check(ok, string.format("%-9s %d loop at %.2f, %d small sounds in 16 s, sinks to %.0f%%, silent after", id, n, mid, small, 100 * low / math.max(s0, 0.01)), loops())
		ch:Destroy()
	end
	quiet()
	local ch, root = body()
	F.on(ch, root, who({ reign = "tide" }))
	runFor(2)
	F.finish(ch, root, who({ reign = "tide" }), 0.45)
	F.off(ch) -- (the attribute goes while the blow is still on its way)
	check(loops() >= 1, "spent in one blow: the tone climbs into it")
	runFor(0.6)
	check(loops() == 0, "  and goes with it")
	runFor(0.5)
	check(#since(0, "ab.boom.big") >= 1 and #since(0, "cine.impact") >= 1, "  the blow is heard")
	ch:Destroy()
	quiet()
	ch, root = body()
	F.on(ch, root, who({ reign = "winter" }))
	runFor(2)
	local t = now
	F.off(ch)
	F.over(ch, root, {})
	runFor(1)
	check(#since(t, "frost.chill") == 1 and loops() == 0, "over: it breathes out in its own way, though the word of it doesn't say whose it is")
	ch:Destroy()
	quiet()
	ch, root = body()
	F.on(ch, root, who({ reign = "winter" }))
	runFor(1)
	ch:Destroy()
	runFor(1)
	check(F.worn(ch) == nil and loops() == 0, "a body that is gone takes its tone with it")
	quiet()
	ch, root = body()
	for _ = 1, 5 do
		F.on(ch, root, who({ reign = "winter" }))
	end
	runFor(1)
	check(loops() == 1, "put on five times: one tone", loops())
	F.off(ch)
	ch:Destroy()
end

print("4. your hits")
do
	quiet()
	local ch, root = body()
	check(not F.blow(root.Position, 1), "no mode, no top")
	F.on(ch, root, who({ own = false, reign = "storm" }))
	check(not F.blow(root.Position, 1), "somebody else's mode is not on your hits")
	F.off(ch)
	F.on(ch, root, who({ reign = "storm" }))
	local n = 0
	for _ = 1, 40 do
		n += if F.blow(root.Position, 1) then 1 else 0
		runFor(0.025)
	end
	check(n >= 7 and n <= 10, string.format("forty hits in a second: %d tops", n))
	F.off(ch)
	ch:Destroy()
end

print("5. the others")
do
	quiet()
	local all = {}
	for i = 1, 6 do
		local ch, root = body(i * 6)
		all[i] = ch
		F.on(ch, root, who({ own = i == 1, reign = "furnace" }))
	end
	runFor(2)
	local mine, theirs = 0, 0
	for _, p in played do
		if p.looped and p.s.Parent then
			if p.s.Parent == all[1].PrimaryPart then
				mine = math.max(mine, p.s.Volume)
			else
				theirs = math.max(theirs, p.s.Volume)
			end
		end
	end
	check(loops() == 1 + F.OTHERS, string.format("six people: %d tones", loops()))
	check(theirs > 0 and theirs < mine * 0.6, string.format("yours at %.2f, theirs at %.2f", mine, theirs))
	for _, ch in all do
		F.off(ch)
	end
	runFor(1)
	F.on(all[2], all[2].PrimaryPart, who({ own = false, low = true }))
	F.on(all[1], all[1].PrimaryPart, who({ own = true, low = true, tier = 4 }))
	check(loops() == 1, "on Low: yours alone, one loop")
	for _, ch in all do
		F.off(ch)
		ch:Destroy()
	end
end

print("6. the music")
do
	local function say(o)
		quiet()
		local ch, root = body()
		local w = who(o)
		F.ready(root, w)
		F.coming(ch, root, w)
		runFor(w.burst)
		F.on(ch, root, w)
		F.burst(ch, root, w)
		runFor(1)
		F.off(ch)
		ch:Destroy()
		return table.concat(music, ", ")
	end
	local a, b, c = say({ tier = 3, reign = "sky" }), say({ tier = 4 }), say({ tier = 4, own = false })
	check(a == "duck, surge", "a crown's: it steps back, then the fight's biggest part", a)
	check(b == "prepare archMode, duck, power archMode, power nil", "six wings: a track of their own, and back", b)
	check(not string.find(c, "power") and not string.find(c, "duck"), "somebody else's leaves your music alone", c)
end

print("7. all at once")
do
	quiet()
	local all = {}
	local t0 = now
	for i = 1, 6 do
		local ch, root = body(i * 6)
		all[i] = { ch, root, who({ own = i == 1, tier = 3, reign = "mountain" }) }
		F.coming(ch, root, all[i][3])
		for k = 1, 6 do
			taskStub.delay(k * 0.11, F.knock, root.Position, k, all[i][3])
		end
	end
	local most = 0
	for k = 1, 60 do
		runFor(0.05)
		most = math.max(most, W.activeCount())
		if k == 16 then
			for i = 6, 1, -1 do
				F.on(all[i][1], all[i][2], all[i][3])
				F.burst(all[i][1], all[i][2], all[i][3])
			end
		end
	end
	check(most <= W.MAX_VOICES, string.format("%d voices at most (%d allowed)", most, W.MAX_VOICES))
	local mine = 0
	for _, p in since(t0) do
		if p.name == "ab.ult.stinger" and p.vol > 0.2 then
			mine += 1
		end
	end
	check(mine >= 1 and F.worn(all[1][1]) ~= nil and #F.worn(all[1][1]).loops == 1, "yours is all there", mine)
	for _, x in all do
		F.off(x[1])
		x[1]:Destroy()
	end
	runFor(12)
	check(loops() == 0 and W.activeCount() == 0, "and nothing is left", W.activeCount())
end

print(if failures == 0 then "\nform_sfx_check: all ok" else string.format("\nform_sfx_check: %d FAILED", failures))
process.exit(if failures == 0 then 0 else 1)
