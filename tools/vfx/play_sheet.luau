--[[
	MOVES AS THEY ARE PLAYED, OFFLINE: the scenes of tests/magic_scenes (tests/magic_play_check records what
	the live server told the client, and where everybody stood) through the real client, three moments each.
		lune run tests/magic_play_check beats FILE [pattern]
		LIFESIM_BEATS=FILE lune run tools/vfx/play_sheet.luau <name> [pattern,pattern] [--low] [--plain]
		python3 tools/vfx/render_fx.py <name> --out=PATH
	A row a move: its name, and under each picture what you do and what happens (the scene's own words).
	--plain: as on a client that could build none of our pictures or meshes.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local H = require("./fx_harness")
local V, CF, C3 = roblox.Vector3.new, roblox.CFrame, roblox.Color3.fromRGB
local name, pattern, opt = nil, nil, {}
for _, a in process.args do
	if a == "--" then
		continue
	elseif string.sub(a, 1, 2) == "--" then
		opt[string.sub(a, 3)] = true
	elseif not name then
		name = a
	else
		pattern = a
	end
end
name = name or "plays"
local takes = serde.decode("json", fs.readFile(process.env.LIFESIM_BEATS or "tests/.beats.json"))
local h = H.new({ tier = if opt.low then "low" else "high", step = 1 / 60, noImages = opt.plain })
h.onWarn = function(t)
	print("warn: " .. string.sub(t, 1, 300))
end
h.onError = h.onWarn
local PlayFx = h.optional("PlayFx")
local WEAPON = { mage = "mana_staff", healer = "willow_rod", ranger = "hunting_bow", assassin = "twin_stilettos", tanker = "stonebreaker", fighter = "crystal_longsword" }
local out = { scenes = {}, bursts = {}, texmap = {}, layout = { cols = 3, w = 440, h = 310, words = true } }
h.capture, h.flows = true, true
local function P(v)
	return { v.X, v.Y, v.Z }
end
-- (what somebody called stands on joints, and offline nothing carries its shapes along: this does, right
-- before a picture is taken)
local called = {}
local Bodies = h.optional("CalledBodies")
if Bodies then
	local new = Bodies.new
	Bodies.new = function(...)
		local b = new(...)
		if b then
			table.insert(called, b)
		end
		return b
	end
end
local function carry(b: any)
	local parts, by, where = {}, {}, {}
	for _, d in b.model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
			d:SetAttribute("Nth", #parts)
		end
	end
	for _, d in b.model:GetDescendants() do
		if (d:IsA("Motor6D") or d:IsA("Weld")) and d.Part0 and d.Part1 then
			by[d.Part1:GetAttribute("Nth")] = d
		end
	end
	where[b.root:GetAttribute("Nth")] = b.root.CFrame
	local function at(k: number): any
		if not where[k] then
			local j = by[k]
			where[k] = parts[k].CFrame
			if j then
				local from = j:IsA("Motor6D") and (b.rig.joints[(string.gsub(j.Name, "Joint$", ""))] or j)
				where[k] = at(j.Part0:GetAttribute("Nth")) * j.C0 * (if from then from.Transform else CF.new()) * j.C1:Inverse()
			end
		end
		return where[k]
	end
	for k, p in parts do
		p.CFrame = at(k)
	end
end
local function shoot(tag: string, words: string, eye: any, at: any)
	for i = #called, 1, -1 do
		if called[i].gone then
			table.remove(called, i)
		else
			carry(called[i])
		end
	end
	h.camera.CFrame = h.lookAt(eye, at)
	local d = h.dump(tag)
	d.cam = { P(eye), P(at) }
	d.words = words
	table.insert(out.scenes, d)
	for _, b in h.bursts do
		local c = table.clone(b)
		c.scene = #out.scenes
		table.insert(out.bursts, c)
	end
end
-- everybody but the caster: a plain body, set down where it stood
local function body(big: number, color: any): any
	local parts = {}
	for _, b in { { V(2, 2.4, 1.2), 3.2 }, { V(1.3, 1.3, 1.3), 5 }, { V(0.95, 2, 1), 1, -0.52 }, { V(0.95, 2, 1), 1, 0.52 }, { V(0.8, 2.2, 0.9), 3.3, -1.45 }, { V(0.8, 2.2, 0.9), 3.3, 1.45 } } do
		local p = roblox.Instance.new("Part")
		p.Size = b[1] * big
		p.Color = color
		p.Parent = h.workspace
		table.insert(parts, { p, b[2] * big, (b[3] or 0) * big })
	end
	return function(x: number?, z: number?, up: number?)
		for _, e in parts do
			e[1].CFrame = if x then CF.new(x + e[3], e[2] + (up or 0), z) else CF.new(0, -300, 0)
		end
	end
end
local function home(v: any): any
	if type(v) == "table" and type(v[1]) == "number" and v[1] > 2500 then
		return { v[1] - 3000, v[2] - 1, v[3] - 3000 } -- (the rig's floor is a stud up)
	end
	return v
end
for _, take in takes do
	local which = take.play .. " " .. take.form
	local wanted = pattern == nil
	for _, x in string.split(pattern or "", ",") do
		wanted = wanted or string.find(which, x) ~= nil
	end
	if not wanted then
		continue
	end
	h.reset()
	h.bursts = {}
	local model = h.rig(WEAPON[take.class] or "crystal_longsword", V(0, 3, 0), 2)
	h.casterModel = model
	h.player = { Character = model, UserId = 1 }
	local foes, friend = {}, nil
	for i in take.track[1].foes do
		foes[i] = body(if take.big then 3 else 1, C3(74, 62, 84))
	end
	-- (who fights for them: dark, their eyes lit: tools/vfx/grave_takes)
	local own = {}
	for i in take.track[1].own or {} do
		own[i] = body(1, C3(36, 74, 72))
	end
	if take.track[1].friend then
		friend = body(1, C3(92, 122, 158))
	end
	-- (the rig has no pivot of its own: every piece of it goes along)
	local pose = {}
	local stood = CF.new(0, 3, 0):Inverse()
	for _, d in h.unwrap(model):GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(pose, { d, stood * d.CFrame })
		end
	end
	local function place(t: number)
		local best = take.track[1]
		for _, k in take.track do
			if k.t <= t + 1e-3 then
				best = k
			end
		end
		local m = best.me
		local at = V(m[1], 3 + (m[5] or 0), m[2])
		local now = h.lookAt(at, at + V(m[3], 0, m[4])) -- (Lune's own lookAt faces backwards)
		for _, e in pose do
			e[1].CFrame = now * e[2]
		end
		for i, put in foes do
			local f = best.foes[i]
			put(f and f[1] or nil, f and f[2] or nil, f and f[3] or nil)
		end
		for i, put in own do
			local f = best.own[i]
			put(f and f[1] or nil, f and f[2] or nil)
		end
		if friend then
			local f = best.friend
			friend(f and f[1] or nil, f and f[2] or nil)
		end
	end
	h.Abilities.byId[take.row.id] = take.row
	-- (`whose`: a real move that is played this way. It is drawn as that one: its element, its weapon, whom it calls)
	if take.whose then
		for _, b in take.beats do
			for _, key in { "ability", "id" } do
				if b.d[key] == take.row.id then
					b.d[key] = take.whose
				end
			end
		end
	end
	if take.later then
		h.Abilities.byId[take.later.id] = take.later
	end
	local function eyeOf(e: any, d: any): any
		return if e then V(e[1], e[2], e[3]) else d
	end
	local eye, at = eyeOf(take.eye, V(15, 12, 14)), eyeOf(take.look, V(0, 2.6, -11))
	local i = 1
	local was = 0
	local function upTo(t: number)
		while take.shots[i] and take.shots[i] <= t do
			-- (in small steps: what follows a body has to see it walk)
			while was + 0.05 < take.shots[i] do
				was += 0.05
				place(was)
				h.advance(was)
			end
			was = take.shots[i]
			place(was)
			h.advance(was)
			shoot(string.format("%s  (%s)  +%.2f s", take.name or which, which, take.shots[i]), (take.words or {})[i] or "", eye, at)
			i += 1
		end
		while was + 0.05 < math.min(t, 30) do
			was += 0.05
			place(was)
			h.advance(was)
		end
	end
	for _, b in take.beats do
		local d = b.d
		for k, v in d do
			if type(v) == "table" and type(v[1]) == "number" then
				d[k] = home(v)
			elseif type(v) == "table" and type(v[1]) == "table" then
				for n, x in v do
					v[n] = home(x)
				end
			end
		end
		d.player = 1
		d.floor = 0
		d.class, d.casterClass = take.class, take.class
		upTo(b.t)
		was = math.max(was, b.t)
		place(b.t)
		h.advance(b.t)
		if d.fx == "ability" then
			pcall(h.SkillFx.play, d)
		elseif d.fx == "reign" then
			(h.optional("ReignFx") :: any).on(d) -- (what a Monarch leaves standing in the world)
		else
			PlayFx.on(d)
		end
	end
	upTo(1e9)
end
local dirName = "tools/vfx/shots"
if not fs.isDir(dirName) then
	fs.writeDir(dirName)
end
fs.writeFile(dirName .. "/" .. name .. "_dump.json", serde.encode("json", out))
print("wrote " .. #out.scenes .. " scenes")
