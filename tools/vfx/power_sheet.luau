--[[
	A GATE'S POWERS, DRAWN (client/PowerFx): each row one of them, played whole through the client's own
	code round a real rig with three foes, at its beats.
		lune run tools/vfx/power_sheet.luau <name> [how ...] [--low] [--noimages] [--t=0.05,0.15,...]
		python3 tools/vfx/render_fx.py <name> --true --out=PATH
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local H = require("./fx_harness")
local V = roblox.Vector3.new

local name, want, opt = nil, {}, {}
local times = { 0.04, 0.12, 0.25, 0.5, 0.9 }
for _, a in process.args do
	if a == "--" then
		continue
	elseif string.sub(a, 1, 4) == "--t=" then
		times = {}
		for x in string.gmatch(string.sub(a, 5), "[^,]+") do
			table.insert(times, tonumber(x))
		end
	elseif string.sub(a, 1, 2) == "--" then
		opt[string.sub(a, 3)] = true
	elseif not name then
		name = a
	else
		table.insert(want, a)
	end
end
name = name or "powers"
local h = H.new({ tier = if opt.low then "low" elseif opt.base then "base" else "high", step = 1 / 60, noImages = opt.noimages })
h.onWarn = function(t)
	print("warn: " .. string.sub(t, 1, 300))
end
local PowerFx = h.optional("PowerFx")
local function P(v)
	return { v.X, v.Y, v.Z }
end
local ME, FOE = V(0, 3, 6), V(0, 3, -4)
-- what the server sends for each (server/HunterLive/GatePowers), and when its beats are
local SAY: { [string]: any } = {
	take = { at = ME, kind = "shade" },
	bolt = { at = FOE, wait = 0.05 },
	freeze = { at = FOE, radius = 3 },
	wide = { at = FOE, radius = 14 },
	shards = { at = ME, radius = 17 },
	star = { at = FOE, fall = 0.42, t = { 0.1, 0.3, 0.45, 0.6, 1.1 } },
	quake = { at = FOE, radius = 16 },
	mote = { at = FOE, fall = 0.7, t = { 0.06, 0.25, 0.45, 0.65, 0.78 } },
	pyre = { at = FOE, radius = 12 },
	cut = { from = ME, to = V(0, 3, -12) },
	trail = { from = V(-7, 0.1, 4), to = V(7, 0.1, -3), left = 3, t = { 0.1, 0.4, 1, 2, 3.2 } },
	ice = { from = V(-7, 0.1, 4), to = V(7, 0.1, -3), left = 3, t = { 0.1, 0.4, 1, 2, 3.2 } },
	mirror = { at = V(-3, 3, 2), look = V(0.4, 0, -1), wait = 0.55, radius = 14, t = { 0.1, 0.4, 0.58, 0.68, 1 } },
	thorn = { at = FOE },
	notyet = { at = ME, radius = 20 },
}
local list = {}
if #want == 0 then
	for how in SAY do
		table.insert(list, how)
	end
	table.sort(list)
	table.insert(list, "orbs")
else
	list = want
end
local EYE, AT = V(17, 11, 19), V(0, 3, -2)
local out = { scenes = {}, bursts = {}, texmap = {}, layout = { cols = #times, w = 340, h = 250 } }
h.capture = true
for _, how in list do
	h.reset()
	h.bursts = {}
	h.camera.CFrame = h.lookAt(EYE, AT)
	h.casterModel = h.rig("plain_katana", ME, 2)
	h.player = { Character = h.casterModel, UserId = 1 }
	for _, off in { V(0, 0, 0), V(6, 0, 2), V(-5.6, 0, 1) } do
		for _, b in { { V(2.4, 3, 1.4), 3.4 }, { V(1.4, 1.4, 1.4), 5.6 }, { V(2.1, 2, 1.1), 1 } } do
			local p = roblox.Instance.new("Part")
			p.Size = b[1]
			p.CFrame = roblox.CFrame.new(FOE.X + off.X, b[2], FOE.Z + off.Z)
			p.Color = roblox.Color3.fromRGB(66, 60, 76)
			p.Parent = h.workspace
		end
	end
	local say = SAY[how] or {}
	local d: any = { fx = "power", how = how, player = 1, floor = 0 }
	for k, v in say do
		d[k] = if typeof(v) == "Vector3" then P(v) else v
	end
	if how == "orbs" then
		h.casterModel:SetAttribute("Pow_orbs", 5)
	else
		PowerFx.play(d)
	end
	local clock = 0
	for i, t in say.t or times do
		while clock < t do
			clock = math.min(t, clock + 1 / 30)
			h.advance(clock)
			if how == "orbs" then
				PowerFx.step(clock + 1)
			end
		end
		local s = h.dump(if i == 1 then how .. " +" .. t else "+" .. t)
		s.cam = { P(EYE), P(AT) }
		table.insert(out.scenes, s)
		for _, b in h.bursts do
			local c = table.clone(b)
			c.scene = #out.scenes
			table.insert(out.bursts, c)
		end
	end
end
local dirName = "tools/vfx/shots"
if not fs.isDir(dirName) then
	fs.writeDir(dirName)
end
fs.writeFile(dirName .. "/" .. name .. "_dump.json", serde.encode("json", out))
print("wrote " .. dirName .. "/" .. name .. "_dump.json (" .. #out.scenes .. " scenes)")
