--[[
	A MOVE FROM START TO FINISH, OFFLINE: each row one move, played whole through the client's own
	code (client/SkillFx.cast, then .play with everything it calls) and drawn at its beats: drawn
	in, loosed, landing, just after, its body, what is left.
		lune run tools/vfx/skill_sheet.luau <name> id [id ...] [--low] [--base] [--awakened] [--t=0.04,0.12,...] [--root=DIR]
		lune run tools/vfx/skill_sheet.luau <name> class:fighter [rank]     a class's own bar at a rank
		python3 tools/vfx/render_fx.py <name> [--out=PATH]
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local H = require("./fx_harness")
local V = roblox.Vector3.new

local name, ids, opt, rank = nil, {}, {}, 6
local times = { 0.05, 0.14, 0.3, 0.6, 1.3 }
for _, a in process.args do
	if a == "--" then
		continue
	elseif string.sub(a, 1, 4) == "--t=" then
		times = {}
		for x in string.gmatch(string.sub(a, 5), "[^,]+") do
			table.insert(times, tonumber(x))
		end
	elseif string.sub(a, 1, 7) == "--root=" then
		opt.root = string.sub(a, 8) -- (another checkout's src: a sheet of how it was)
	elseif string.sub(a, 1, 2) == "--" then
		opt[string.sub(a, 3)] = true
	elseif tonumber(a) then
		rank = tonumber(a) :: number
	elseif not name then
		name = a
	else
		table.insert(ids, a)
	end
end
name = name or "skills"
local h = H.new({ tier = if opt.low then "low" elseif opt.base then "base" else "high", step = 1 / 60, noImages = opt.noimages, root = opt.root })
h.onWarn = function(t)
	print("warn: " .. string.sub(t, 1, 300))
end
local A = h.Abilities
local list = {}
for _, id in ids do
	local class = string.match(id, "^class:(%w+)$")
	if class then
		local bar = A.resolveBar(class, nil, nil, rank, nil)
		for _, slot in A.SLOTS do
			if bar[slot] then
				table.insert(list, { id = bar[slot], class = class })
			end
		end
	else
		table.insert(list, { id = id })
	end
end
local function P(v)
	return { v.X, v.Y, v.Z }
end
local WEAPON = { fighter = "plain_katana", mage = "mana_staff", assassin = "shadowglass", tanker = "riot_shield", healer = "medic_scepter", ranger = "yew_longbow" }
local EYE, AT = V(17, 9.5, 17), V(0, 3.2, -3)
local out = { scenes = {}, bursts = {}, texmap = {}, layout = { cols = #times + 1, w = 340, h = 250 } }
h.capture = true
for _, m in list do
	local ab = A.byId[m.id]
	if not ab then
		print("no move " .. m.id)
		continue
	end
	local class = m.class or ab.class or "fighter"
	h.reset()
	h.bursts = {}
	h.camera.CFrame = h.lookAt(EYE, AT)
	local at, to = V(0, 3, 6), V(0, 3, -9)
	local reach = tonumber(ab.range) or 30
	if reach < 12 then
		to = V(0, 3, 6 - math.max(5, reach * 0.8))
	end
	h.casterModel = h.rig(WEAPON[class] or "plain_katana", at, 2)
	h.player = { Character = h.casterModel, UserId = 1 }
	for i, off in { V(0, 0, 0), V(5, 0, 1.5), V(-4.6, 0, 2) } do
		for _, b in { { V(2.4, 3, 1.4), 3.4 }, { V(1.4, 1.4, 1.4), 5.6 }, { V(2.1, 2, 1.1), 1 } } do
			local p = roblox.Instance.new("Part")
			p.Size = b[1]
			p.CFrame = roblox.CFrame.new(to.X + off.X, b[2], to.Z + off.Z)
			p.Color = roblox.Color3.fromRGB(66, 60, 76)
			p.Parent = h.workspace
		end
		local _ = i
	end
	local dir = (to - at).Unit
	local msg: any = {
		fx = "ability", ability = ab.id, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot, casterClass = class, awakened = opt.awakened,
		player = 1, rank = 6, at = P(at), dir = P(dir), floor = 0, radius = ab.radius, range = ab.range, duration = ab.duration, to = P(to),
		targets = { P(to), P(to + V(5, 0, 1.5)), P(to + V(-4.6, 0, 2)) }, healed = { P(at) },
	}
	local function shoot(tag: string)
		local d = h.dump(tag)
		d.cam = { P(EYE), P(AT) }
		table.insert(out.scenes, d)
		for _, b in h.bursts do
			local c = table.clone(b)
			c.scene = #out.scenes
			table.insert(out.bursts, c)
		end
	end
	local cast = 0.45
	local c = table.clone(msg)
	c.cast = cast
	h.SkillFx.cast(c)
	h.advance(cast * 0.8)
	shoot(string.format("%s  %s %s T%d %s", ab.name, ab.slot, ab.shape or "", ab.tier or 0, ab.element or ""))
	h.advance(cast)
	h.SkillFx.play(msg)
	for _, t in times do
		h.advance(cast + t)
		shoot("+" .. t)
	end
end
local dirName = "tools/vfx/shots"
if not fs.isDir(dirName) then
	fs.writeDir(dirName)
end
fs.writeFile(dirName .. "/" .. name .. "_dump.json", serde.encode("json", out))
print("wrote " .. dirName .. "/" .. name .. "_dump.json (" .. #out.scenes .. " scenes)")
