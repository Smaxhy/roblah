--[[
	ONE ABILITY AT A FILM'S PACE, OFFLINE: a real rig in its real pose casts it through the client's own
	code (client/SkillFx, client/PlayerAnim) on a lit street, drawn fifteen times a second: three frames
	of the wind-up, the last one before it lands, then every 1/15 s after, and what is left at the end.
		lune run tools/vfx/show_sheet.luau <name> class:ability(:element(:weapon)) [--low|--base] [--near] [--other] [--far=N] [--cast=0.6]
		python3 tools/vfx/render_fx.py <name> --out=PATH
	--near: from where you play it (behind and above); else from the side, as a film would show it.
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
local h = H.new({ tier = if opt.low then "low" elseif opt.base then "base" else "high", step = 1 / 60 })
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
for _, spec in list do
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
	if kit then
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
