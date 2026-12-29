--[[
	AN ULTIMATE, OFFLINE: each row one move, played through the client's own code (client/SkillFx.cast,
	then .play) and seen from far enough off to take in all of it: called, landing, its front at the
	edge, its shapes, what it leaves, and how it goes.
		lune run tools/vfx/ult_sheet.luau <name> id [id ...] [--low] [--base] [--mine] [--root=DIR] [--t=0.1,0.4,...] [--noimages]
		python3 tools/vfx/render_fx.py <name> [--true] [--floor=bright] [--out=PATH]
	--near=0.7: from closer by. --size=520x340: how big each panel is.
	--told: also prints each beat as it is drawn.
	--mine: from where the player looks. --root: another checkout's src (a sheet of how it was).
	--city: over the walked city (Hunter/Abilities.ULT.city), among blocks as big as its own: each moment
	twice, from where the player stands and from above. --takes=FILE: the beats of the plays (tests/move_play_check beats FILE), for moves that have one.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local H = require("./fx_harness")
local V = roblox.Vector3.new

local name, ids, opt = nil, {}, {}
local times = { 0.08, 0.3, 0.7, 1.5, 2.6 }
for _, a in process.args do
	if a == "--" then
		continue
	elseif string.sub(a, 1, 4) == "--t=" then
		times = {}
		for x in string.gmatch(string.sub(a, 5), "[^,]+") do
			table.insert(times, tonumber(x))
		end
	elseif string.sub(a, 1, 7) == "--near=" then
		opt.near = tonumber(string.sub(a, 8))
	elseif string.sub(a, 1, 7) == "--size=" then
		opt.w, opt.h = string.match(a, "=(%d+)x(%d+)$")
	elseif string.sub(a, 1, 7) == "--root=" then
		opt.root = string.sub(a, 8)
	elseif string.sub(a, 1, 8) == "--takes=" then
		opt.takes = string.sub(a, 9)
	elseif string.sub(a, 1, 2) == "--" then
		opt[string.sub(a, 3)] = true
	elseif not name then
		name = a
	else
		table.insert(ids, a)
	end
end
name = name or "ults"
local h = H.new({ tier = if opt.low then "low" elseif opt.base then "base" else "high", step = 1 / 60, random = true, noImages = opt.noimages, root = opt.root })
h.onWarn = function(t)
	print("warn: " .. string.sub(t, 1, 400))
end
local function P(v)
	return { v.X, v.Y, v.Z }
end
local WEAPON = { fighter = "plain_katana", mage = "mana_staff", assassin = "shadowglass", tanker = "riot_shield", healer = "medic_scepter", ranger = "yew_longbow" }
local out = { scenes = {}, bursts = {}, texmap = {}, layout = { cols = #times + 1, w = tonumber(opt.w) or 340, h = tonumber(opt.h) or 230 } }
h.capture = true
local A = h.Abilities
if opt.told then
	-- (what it says it draws, and when, and how many pieces are out)
	local U = h.optional("UltFx")
	U.told = function(what, I, p, r)
		print(string.format("  %6.2f %-5s %-30s r %.1f at %.0f %.0f, %d out", h.now(), what, I.def.id, r, p.X, p.Z, U.count()))
	end
end
local Takes = opt.takes and require("./ult_takes")(opt.takes)
for _, id in ids do
	local ab = A.byId[id]
	if not ab then
		print("no move " .. id)
		continue
	end
	h.reset()
	h.bursts = {}
	local R = tonumber(ab.radius) or tonumber(ab.splash) or 12
	local L = tonumber(ab.range) or 30
	local lane = ab.kind == "beam" or ab.kind == "dash"
	local aimed = ab.center == "aim" or ab.center == "target" or ab.center == "front"
	local at = V(0, 3, 0)
	local to = if lane then at + V(0, 0, -L) elseif aimed then at + V(0, 0, -math.clamp(L * 0.7, 6, 40)) else at + V(0, 0, -8)
	local mid = if lane then at + V(0, 0, -L / 2) elseif aimed then to else at
	local far = (if lane then L * 0.62 else R * 1.25 + 8) * (opt.near or 1)
	local eye = mid + V(far * 0.62, far * 0.5, far * 0.72)
	local look = mid
	local above: any = nil
	if opt.city then
		eye, look = at + V(5, 7, 22), at + V(-2, 26, -60)
		above = { P(V(470, 330, 620)), P(V(0, 30, -20)) }
		for i = -4, 4 do
			for j = -4, 4 do
				if i ~= 0 or j ~= 0 then
					local s = math.abs(math.sin(i * 12.9 + j * 78.2) * 437.5) % 1
					for _, b in { { 100, 12 + s * 14, 100, 0 }, { 44 + s * 22, 30 + s * s * 95, 50, (s - 0.5) * 40 } } do
						local p = roblox.Instance.new("Part")
						p.Size = V(b[1], b[2], b[3])
						p.CFrame = roblox.CFrame.new(i * 148 + b[4], b[2] / 2, j * 148 - b[4])
						p.Color = roblox.Color3.fromRGB(74 + s * 40, 76 + s * 34, 88 + s * 30)
						p.Parent = h.workspace
					end
				end
			end
		end
	end
	if opt.mine then
		eye, look = at + V(3, 6.5, 17), at + V(0, 1, -20)
	end
	h.camera.CFrame = h.lookAt(eye, look)
	h.casterModel = h.rig(WEAPON[ab.class] or "plain_katana", at, 2)
	h.player = { Character = h.casterModel, UserId = 1 }
	for i = 0, 2 do
		for _, b in { { V(2.4, 3, 1.4), 3.4 }, { V(1.4, 1.4, 1.4), 5.6 }, { V(2.1, 2, 1.1), 1 } } do
			local p = roblox.Instance.new("Part")
			p.Size = b[1]
			p.CFrame = roblox.CFrame.new((if lane then at + V(0, 0, -L * (0.3 + i * 0.3)) else to + V(i * 5 - 5, 0, i % 2 * 3)) * V(1, 0, 1) + V(0, b[2], 0))
			p.Color = roblox.Color3.fromRGB(66, 60, 76)
			p.Parent = h.workspace
		end
	end
	local msg: any = {
		fx = "ability", ability = ab.id, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot, casterClass = ab.class,
		player = 1, rank = 6, at = P(at), dir = { 0, 0, -1 }, floor = 0, radius = ab.radius, range = ab.range, duration = math.min(ab.duration or 1, 3), to = P(to),
		targets = { P(to) }, healed = { P(at) },
	}
	local function shoot(tag: string)
		local d = h.dump(tag)
		d.cam = { P(eye), P(look) }
		table.insert(out.scenes, d)
		if above then
			local e = table.clone(d)
			e.cam = above
			table.insert(out.scenes, e)
		end
		for _, b in h.bursts do
			local c = table.clone(b)
			c.scene = #out.scenes
			table.insert(out.bursts, c)
		end
	end
	local t0 = h.now()
	local cast = 0.5
	local c = table.clone(msg)
	c.cast = cast
	h.SkillFx.cast(c)
	h.advance(t0 + cast * 0.85)
	shoot(string.format("%s  %s %s %s R%d %s", ab.name, ab.kind, ab.shape or "", ab.element or "", if lane then L else R, if ab.play then ab.play .. " " .. tostring(ab.form) else ""))
	h.advance(t0 + cast)
	if ab.play and Takes then
		-- (its beats: seen just before the biggest of them, as it lands, and after)
		local list = Takes.of(ab)
		if opt.city then
			for _, m in list do
				if m.d.fx == "play" and tonumber(m.d.radius) then
					m.d.city = A.cityRadius(m.d)
				end
			end
		end
		local main, best = 0, -1
		for _, m in list do
			local r = tonumber(m.d.radius) or (if m.d.width or m.d.lines then 3 else 0)
			if m.d.fx == "play" and not m.d.time and r >= best * (if m.d.left then 1.01 else 1) then
				main, best = m.t, r
			end
		end
		local at_ = {}
		for _, t in times do
			table.insert(at_, main + t)
		end
		local i = 1
		for _, t in at_ do
			while list[i] and list[i].t <= t do
				h.advance(t0 + cast + list[i].t)
				local d = list[i].d
				if d.fx == "ability" then
					h.SkillFx.play(d)
				else
					h.optional("PlayFx").on(d)
				end
				i += 1
			end
			h.advance(t0 + cast + t)
			shoot(string.format("+%.2f of %.1f", t - main, main))
		end
		h.advance(t0 + cast + at_[#at_] + 6)
		continue
	end
	h.SkillFx.play(msg)
	local lead = tonumber(ab.delay) or 0
	for _, t in times do
		h.advance(t0 + cast + lead + t)
		shoot("+" .. t)
	end
	h.advance(t0 + cast + lead + 6)
end
local dirName = "tools/vfx/shots"
if not fs.isDir(dirName) then
	fs.writeDir(dirName)
end
fs.writeFile(dirName .. "/" .. name .. "_dump.json", serde.encode("json", out))
print("wrote " .. dirName .. "/" .. name .. "_dump.json (" .. #out.scenes .. " scenes)")
process.exit(0)
