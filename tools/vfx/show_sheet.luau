--[[
	ONE ABILITY AT A FILM'S PACE, OFFLINE: a real rig in its real pose casts it through the client's own
	code (client/SkillFx, client/PlayerAnim) on a lit street, drawn fifteen times a second: three frames
	of the wind-up, the last one before it lands, then every 1/15 s after, and what is left at the end.
		lune run tools/vfx/show_sheet.luau <name> class:ability(:element(:weapon)) [--low|--base] [--near] [--other] [--far=N] [--cast=0.6]
		python3 tools/vfx/render_fx.py <name> --out=PATH
	--near: from where you play it (behind and above); else from the side, as a film would show it.
	--plain: as a device draws it that refuses our own pictures and meshes (what the owner saw).
	--other: somebody else's (not your own).   Several abilities: one after another, a row group each.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local H = require("./fx_harness")
local V, CF = roblox.Vector3.new, roblox.CFrame
local name, list, opt = nil, {}, {}
for _, a in process.args do
	if a == "--" then
		continue
	elseif string.sub(a, 1, 2) == "--" then
		local k, v = string.match(a, "^%-%-([%w]+)=?(.*)$")
		opt[k] = if v ~= "" then v else true
	elseif not name and not string.find(a, ":") then
		name = a
	else
		table.insert(list, a)
	end
end
name = name or "show"
local h = H.new({ tier = if opt.low then "low" elseif opt.base then "base" else "high", step = 1 / 60, noImages = opt.plain })
h.onWarn = function(t)
	print("warn: " .. string.sub(t, 1, 400))
end
local PA = h.optional("PlayerAnim")
local Pieces = h.optional("FxPieces")
PA.PREDICT = false
local A = h.Abilities
local WEAPON = { fighter = "plain_katana", mage = "mana_staff", assassin = "shadowglass", tanker = "riot_shield", healer = "medic_scepter", ranger = "yew_longbow" }
local ORDER = { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip", "Right Wrist", "Left Wrist" }
local function placer(model)
	local motors, rides = {}, {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			table.insert(motors, d)
		elseif (d:IsA("WeldConstraint") or d:IsA("Weld")) and d.Part0 and d.Part1 then
			table.insert(rides, { child = d.Part1, host = d.Part0, rel = d.Part0.CFrame:Inverse() * d.Part1.CFrame })
		end
	end
	return function()
		for _, n in ORDER do
			for _, m in motors do
				if m.Name == n and m.Part0 and m.Part1 then
					m.Part1.CFrame = m.Part0.CFrame * m.C0 * m.C1:Inverse()
				end
			end
		end
		for _ = 1, 3 do
			for _, r in rides do
				r.child.CFrame = r.host.CFrame * r.rel
			end
			for _, m in motors do
				if not table.find(ORDER, m.Name) and m.Part0 and m.Part1 then
					m.Part1.CFrame = m.Part0.CFrame * m.C0 * m.C1:Inverse()
				end
			end
		end
	end
end
local function P(v)
	return { v.X, v.Y, v.Z }
end
local out = { scenes = {}, bursts = {}, texmap = {}, layout = { cols = 3, w = 576, h = 328, pad = 0 } }
h.capture = true
-- --kit=<class>: every shape there is in that class's hand, four frames each (two moves a row)
local kit = type(opt.kit) == "string" and opt.kit or nil
if kit then
	out.layout = { cols = 8, w = 288, h = 164, pad = 1 }
	local first, ids = {}, {}
	for id in A.byId do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, want in { kit, "any", "" } do
		for _, id in ids do
			local ab = A.byId[id]
			local mine = ab.class == want or (want == "" and ab.class ~= kit)
			-- (one of the middle ranks: the bulk of what is played)
			if mine and ab.shape and (first[ab.shape] == nil or (first[ab.shape].want == want and math.abs((ab.tier or 1) - 4) < math.abs((first[ab.shape].tier or 1) - 4))) then
				first[ab.shape] = { id = id, tier = ab.tier, want = want }
			end
		end
	end
	local shapes = {}
	for s in first do
		table.insert(shapes, s)
	end
	table.sort(shapes)
	for _, s in shapes do
		table.insert(list, kit .. ":" .. first[s].id)
	end
end
-- --moves=<class>[/<n>/<of>]: EVERY move of that class (those with a play of their own are in --plays), one
-- small frame each, 0.2 s after it lands, the same place and light for all
local every = type(opt.moves) == "string" and string.split(opt.moves, "/") or nil
if every then
	out.layout = { cols = 16, w = 200, h = 116, pad = 1 }
	kit = "moves"
	local ids = {}
	for _, ab in A.list do
		if (ab.class == every[1] or (ab.class == "any" and every[1] == "any")) and not ab.play and ab.shape then
			table.insert(ids, ab)
		end
	end
	table.sort(ids, function(a, b)
		return if a.shape ~= b.shape then a.shape < b.shape elseif a.element ~= b.element then tostring(a.element) < tostring(b.element) else a.id < b.id
	end)
	for i, ab in ids do
		if not every[2] or (i - 1) % tonumber(every[3]) == tonumber(every[2]) - 1 then
			table.insert(list, (if every[1] == "any" then "fighter" else every[1]) .. ":" .. ab.id)
		end
	end
end
-- --plays=<n>/<of>: every play and form (tests/move_play_check beats FILE; --beats=FILE), four frames each
if opt.plays then
	local PlayFx = h.optional("PlayFx")
	out.layout = { cols = 8, w = 288, h = 164, pad = 1 }
	local n, of = string.match(tostring(opt.plays), "^(%d+)/(%d+)$")
	local takes = serde.decode("json", fs.readFile(opt.beats or "/tmp/play_beats.json"))
	local real = {}
	for _, ab in A.list do
		if type(ab.play) == "string" and ab.class and ab.class ~= "any" then
			local k = ab.play .. " " .. tostring(ab.form)
			real[k] = real[k] or ab
		end
	end
	local function home(v: any)
		if type(v) == "table" and type(v[1]) == "number" and v[1] > 2500 then
			return { v[1] - 3000, v[2] - 1, v[3] - 3000 + 5 }
		elseif type(v) == "table" then
			for k, x in v do
				v[k] = home(x)
			end
		end
		return v
	end
	for i, take in takes do
		if n and (i - 1) % tonumber(of) ~= tonumber(n) - 1 then
			continue
		end
		local ab = real[take.play .. " " .. take.form]
		if not ab then
			print("no ability plays " .. take.play .. " " .. take.form)
		end
		h.reset()
		h.bursts = {}
		h.casterModel = h.rig(WEAPON[ab and ab.class or "fighter"], V(0, 3, 5), 2)
		h.player = { Character = h.casterModel, UserId = 1 }
		for _, off in { V(0, 0, 0), V(6, 0, 2.5), V(-5.5, 0, 3) } do
			for _, b in { { V(2, 2, 1), 3 }, { V(1.2, 1.2, 1.2), 4.6 }, { V(0.95, 2, 1), 1, 0.5 }, { V(0.95, 2, 1), 1, -0.5 } } do
				local p = roblox.Instance.new("Part")
				p.Size, p.CFrame = b[1], CF.new(off.X + (b[3] or 0), b[2], -7 + off.Z)
				p.Color, p.Material = roblox.Color3.fromRGB(96, 74, 88), roblox.Enum.Material.SmoothPlastic
				p.Parent = h.workspace
			end
		end
		local EYE, AT = V(24, 9, 6), V(0, 3, -6)
		h.camera.CFrame = h.lookAt(EYE, AT)
		local beats = {}
		for _, b in take.beats do
			if b.d.fx ~= "ability" or take.play == "charge" then
				table.insert(beats, b)
			end
		end
		local shots = { 0.09, 0.25 }
		local last = beats[#beats].t - beats[1].t
		local mid = beats[math.ceil(#beats / 2)].t - beats[1].t
		table.insert(shots, if last < 0.3 then 0.45 elseif #beats > 2 then math.max(0.35, mid + 0.09) else last * 0.6)
		table.insert(shots, if last < 0.3 then 0.7 else last + 0.09)
		table.sort(shots)
		local t0, bi = h.now(), 1
		for k, s in shots do
			while bi <= #beats and beats[bi].t - beats[1].t <= s do
				local b = beats[bi]
				h.advance(t0 + b.t - beats[1].t)
				local d = home(b.d)
				d.floor = 0
				d.player = 1
				if ab then
					d.ability, d.class, d.casterClass, d.element, d.tier, d.slot = ab.id, ab.class, ab.class, ab.element, ab.tier, ab.slot
				end
				if d.fx == "ability" then
					h.SkillFx.play(d)
				else
					PlayFx.on(d)
				end
				bi += 1
			end
			h.advance(t0 + s)
			local dd = h.dump(if k == 1 then take.play .. " " .. take.form .. " " .. (if ab then ab.class .. " " .. tostring(ab.element) else "?") else string.format("+%.1f", s))
			dd.cam, dd.world = { P(EYE), P(AT) }, true
			table.insert(out.scenes, dd)
		end
		h.advance(t0 + last + 30)
	end
end
-- --grades=<subclass>: the same move by a Hunter with no upgrade, S+, SS+ and SSS+, a row each
local grades: any = nil
if opt.grades then
	grades = {}
	out.layout = { cols = 5, w = 460, h = 262, pad = 1 }
	local first = list[1]
	list = {}
	for g = 0, 3 do
		table.insert(list, first)
		table.insert(grades, { g, opt.grades })
	end
end
for at_i, spec in list do
	local parts = string.split(spec, ":")
	local class, id, element, weapon = parts[1], parts[2], parts[3], parts[4]
	local ab = A.byId[id]
	if not ab then
		print("no ability " .. tostring(id))
		continue
	end
	element = if element and element ~= "" then element else ab.element
	h.reset()
	h.bursts = {}
	local at = V(0, 3, 5)
	local far = tonumber(opt.far) or (if (ab.range or 30) < 12 then 5 else 11)
	local to = V(0, 3, 5 - far)
	h.casterModel = h.rig(weapon or WEAPON[class], at, 2)
	local gr = grades and grades[at_i]
	if gr and gr[1] > 0 then
		h.unwrap(h.casterModel):SetAttribute("UpTier", gr[1])
		h.unwrap(h.casterModel):SetAttribute("Subclass", gr[2])
	end
	h.player = { Character = h.casterModel, UserId = 1 }
	local real = h.unwrap(h.casterModel)
	local place = placer(real)
	local foes: { any } = {}
	for _, off in { V(0, 0, 0), V(6, 0, 2.5), V(-5.5, 0, 3) } do
		for _, b in { { V(2, 2, 1), 3 }, { V(1.2, 1.2, 1.2), 4.6 }, { V(0.95, 2, 1), 1, 0.5 }, { V(0.95, 2, 1), 1, -0.5 }, { V(0.95, 2, 1), 3, 1.5 }, { V(0.95, 2, 1), 3, -1.5 } } do
			local p = roblox.Instance.new("Part")
			p.Size = b[1]
			p.CFrame = CF.new(to.X + off.X + (b[3] or 0), b[2], to.Z + off.Z)
			p.Color = roblox.Color3.fromRGB(96, 74, 88)
			p.Material = roblox.Enum.Material.SmoothPlastic
			p.Parent = h.workspace
			if off.X == 0 then
				table.insert(foes, h.wrap(p))
			end
		end
	end
	Pieces.foes = function()
		return foes
	end
	local dir = (to - at).Unit
	local reach = tonumber(ab.radius) or 10
	local mid = V(0, 3.5, if far < 7 then 0 else -4)
	local back = tonumber(opt.back) or (if ab.slot == "G" then 25 else 19)
	local EYE, AT = V(back * 0.86, back * 0.3, mid.Z + back * 0.42), mid
	if opt.near then
		EYE, AT = V(3, 9.5, at.Z + 15), V(0, 3.4, at.Z - 9)
	end
	h.camera.CFrame = h.lookAt(EYE, AT)
	local t = PA.attach(h.casterModel)
	t.sim = { fwd = 0, side = 0, vy = 0, yaw = 0, grounded = true }
	local function run(seconds: number)
		local stop = h.now() + seconds
		while h.now() < stop - 1e-6 do
			local dt = math.min(1 / 60, stop - h.now())
			h.advance(h.now() + dt)
			t.combatUntil = PA.clock() + 5
			PA.step(dt)
			place()
		end
	end
	run(0.5)
	local msg: any = {
		fx = "ability", ability = ab.id, element = element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot, casterClass = class,
		player = if opt.other then 2 else 1, rank = 6, at = P(at), dir = P(dir), floor = 0, radius = ab.radius, range = ab.range, duration = ab.duration, to = P(to),
		targets = { P(to), P(to + V(6, 0, 2.5)), P(to + V(-5.5, 0, 3)) }, healed = { P(at), P(at + V(4.5, 0, -1.5)), P(at + V(-4.5, 0, 1)) },
	}
	local function shoot(tag: string)
		local d = h.dump(tag)
		d.cam = { P(EYE), P(AT) }
		d.world = true
		table.insert(out.scenes, d)
		for _, b in h.bursts do
			local c = table.clone(b)
			c.scene = #out.scenes
			table.insert(out.bursts, c)
		end
	end
	local cast = tonumber(opt.cast) or 0.6
	local c = table.clone(msg)
	c.cast, c.targets, c.to = cast, nil, nil
	PA.cast(h.casterModel, ab.slot, cast)
	h.SkillFx.cast(c)
	if grades then
		run(cast * 0.8)
		shoot(({ "no upgrade", "S+", "SS+", "SSS+ (Monarch)" })[at_i] .. "  " .. ab.name)
		run(cast * 0.2)
	elseif kit then
		run(cast)
	else
		run(cast * 0.45)
		shoot(string.format("%s (%s %s %s, reach %d)", ab.name, class, ab.shape, element, reach))
		run(cast * 0.45)
		shoot("wound up")
		run(cast * 0.1)
	end
	PA.cast(h.casterModel, ab.slot)
	h.SkillFx.play(msg)
	-- (when it lands: client/SkillFx's own rule)
	local wait = 0.08
	if ab.kind == "projectile" then
		wait = math.clamp(far / (ab.speed or 130), 0.05, 1.2)
	elseif type(ab.delay) == "number" then
		wait = math.clamp(ab.delay, 0.05, 1.5)
	end
	if grades then
		local u = math.max(0.02, wait)
		for _, x in { 0.12, 0.3, 0.6, 1.5 } do
			run(u + x)
			shoot(string.format("+%.1f", x))
			u = -x
		end
		run(4)
		PA.release(h.casterModel)
		continue
	end
	if every then
		run(math.max(0.02, wait) + 0.2)
		shoot(ab.shape .. " " .. element .. " " .. id)
		run(0.8)
		PA.release(h.casterModel)
		continue
	end
	if kit then
		run(math.max(0.02, wait * 0.7))
		shoot(string.format("%s %s %s %s", ab.shape, element, tostring(ab.slot), id))
		run(wait * 0.3 + 0.08)
		shoot("+.08")
		run(0.14)
		shoot("+.22")
		run(0.4)
		shoot("+.6")
		run(2)
		PA.release(h.casterModel)
		continue
	end
	run(math.max(0.02, wait - 0.022))
	shoot("just before")
	run(0.022 + 0.02)
	shoot("lands")
	for i = 1, 10 do
		run(1 / 15)
		shoot(string.format("+%.2f", i / 15 + 0.02))
	end
	run(1.3)
	shoot("+2.0")
	PA.release(h.casterModel)
end
local dirName = "tools/vfx/shots"
if not fs.isDir(dirName) then
	fs.writeDir(dirName)
end
fs.writeFile(dirName .. "/" .. name .. "_dump.json", serde.encode("json", out))
print("wrote " .. dirName .. "/" .. name .. "_dump.json (" .. #out.scenes .. " scenes)")
