--[[
	THE GATE ARMS AND THE GATE CLOTHES AT WORK, DRAWN (client/GearFx): each row one of them, played whole
	through the client's own code round a real rig that holds or wears the thing, with three foes.
		lune run tools/vfx/gear_sheet.luau <name> [how ...] [--low] [--noimages] [--t=0.05,0.15,...]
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
name = name or "gear"
local h = H.new({ tier = if opt.low then "low" elseif opt.base then "base" else "high", step = 1 / 60, noImages = opt.noimages, random = true })
h.onWarn = function(t)
	print("warn: " .. string.sub(t, 1, 300))
end
local GearFx = h.optional("GearFx")
local function P(v)
	return { v.X, v.Y, v.Z }
end
local ME, FOE = V(0, 3, 6), V(0, 3, -4)
-- what the server sends for each (server/HunterLive/GatePowers), and when its beats are
local SAY: { [string]: any } = {
	bees = { from = ME + V(0, 1, 0), to = FOE, wear = "acc_x_hive_box", t = { 0.1, 0.25, 0.38, 0.48, 0.6 } },
	post = { from = FOE, to = FOE + V(6, 0, 2), t = { 0.08, 0.25, 0.4, 0.5, 0.8 } },
	storm = { from = ME + V(0, 9, 0), to = FOE, wear = "acc_x_rain_cloud", t = { 0.1, 0.24, 0.34, 0.7, 1.3 } },
	peck = { from = ME + V(0, 2, 0), to = FOE, wear = "acc_x_tin_bird", t = { 0.12, 0.3, 0.44, 0.6, 0.85 } },
	hop = { from = ME + V(0, 2, 0), to = FOE, wear = "acc_x_frog", t = { 0.1, 0.32, 0.45, 0.6, 0.9 } },
	swoop = { from = ME + V(0, 2, 0), to = FOE, wear = "acc_x_owl", t = { 0.12, 0.25, 0.36, 0.46, 0.8 } },
	dart = { from = ME + V(0, 2, 0), to = FOE, wear = "acc_x_ember_newt", t = { 0.12, 0.24, 0.36, 0.46, 0.8 } },
	snail = { at = ME, radius = 8, wear = "acc_x_snail", t = { 0.3, 1, 2, 3, 4 } },
	wind = { at = ME, n = 3, arm = "mainspring_bow" },
	bolts = { from = ME + V(0, 0.8, 0), to = FOE, n = 1, arm = "mainspring_bow", t = { 0.04, 0.09, 0.14, 0.2, 0.4 } },
	light = { at = FOE, id = 1, left = 10, arm = "lantern_on_a_chain", t = { 0.1, 0.5, 1, 2, 5 } },
	lightTaken = { at = FOE, id = 1, arm = "lantern_on_a_chain" },
	rush = { from = ME, to = V(0, 3, -14), arm = "antler_axe", t = { 0.05, 0.13, 0.22, 0.34, 0.5 } },
	door = { from = ME, at = FOE, size = 3, arm = "first_key", t = { 0.05, 0.12, 0.18, 0.25, 0.45 } },
	anchor = { at = FOE, from = ME, left = 2.2, arm = "skiff_anchor", t = { 0.08, 0.17, 0.3, 0.9, 2 } },
	snip = { at = FOE, from = ME, big = true, arm = "wardrobe_shears", t = { 0.05, 0.1, 0.15, 0.22, 0.4 } },
	page = { at = ME, n = 4, arm = "field_guide", t = { 0.1, 0.3, 0.5, 0.64, 0.8 } },
	jelly = { at = ME, on = 1, left = 8, arm = "bell_jelly_lamp", t = { 0.1, 0.4, 1, 2, 5 } },
	sting = { from = ME + V(1.8, 2.6, 0), to = FOE, on = 1, arm = "bell_jelly_lamp" },
	flame = { from = ME + V(0, 3.4, 0), to = FOE, n = 1, arm = "nave_candlestick", t = { 0.08, 0.2, 0.33, 0.42, 0.6 } },
	warm = { at = ME, radius = 24, arm = "nave_candlestick" },
	ring = { at = ME, radius = 9, left = 6, arm = "toadstool_parasol", t = { 0.2, 0.5, 1, 3, 5.7 } },
}
for how, say in require("./gear_say")(V, ME, FOE) do
	SAY[how] = say
end
local function plain(v: any): any
	return if typeof(v) == "Vector3" then P(v) else v
end
-- (what stays over a head: the attribute the server sets)
local OVER = { flames = { "GearFlames", 3 }, moon = { "GearMoon", 6 }, stars = { "GearStars", 5 } }
SAY.moon = { arm = "thin_moon" }
local list = {}
if #want == 0 then
	for how in SAY do
		table.insert(list, how)
	end
	table.sort(list)
	table.insert(list, "flames")
	table.insert(list, "stars")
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
	local say = SAY[how] or {}
	h.casterModel = h.rig(say.arm or "plain_katana", ME, 2, false, say.wear and { accessories = { say.wear } } or nil)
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
	local d: any = { fx = "gear", how = how, player = 1, floor = 0 }
	for k, v in say do
		if k == "arm" or k == "wear" or k == "t" or k == "copies" then
			continue
		end
		d[k] = plain(v)
		if k == "ends" then
			d[k] = {}
			for i, e in v do
				d[k][i] = P(e)
			end
		end
	end
	local over = OVER[how]
	if over then
		h.casterModel:SetAttribute(over[1], over[2])
	else
		GearFx.play(d)
	end
	local clock = 0
	for i, t in say.t or times do
		while clock < t do
			clock = math.min(t, clock + 1 / 30)
			h.advance(clock)
			if over then
				GearFx.step(clock + 1)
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
