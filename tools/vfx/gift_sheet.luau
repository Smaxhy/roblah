--[[
	WHAT THE FOUR MONARCHS LEFT IN THEIR WEAPONS, DRAWN (client/Invasion/Gifts): each row one of them, played
	through the client's own code round a real rig that holds that Monarch's weapon, with three foes.
		lune run tools/vfx/gift_sheet.luau <name> [row ...] [--low] [--noimages]
		python3 tools/vfx/render_fx.py <name> --true --out=PATH
	Rows: bell.<class>, drop.<class>, seed.<class>, tide, waves
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local H = require("./fx_harness")
local V = roblox.Vector3.new

local name, want, opt = nil, {}, {}
for _, a in process.args do
	if a == "--" then
		continue
	elseif string.sub(a, 1, 2) == "--" then
		opt[string.sub(a, 3)] = true
	elseif not name then
		name = a
	else
		table.insert(want, a)
	end
end
name = name or "gifts"
local me: any = { UserId = 1 }
local h = H.new({ tier = if opt.low then "low" elseif opt.base then "base" else "high", step = 1 / 60, noImages = opt.noimages, random = true, livePlayer = me })
h.player = me
h.onWarn = function(t)
	print("warn: " .. string.sub(t, 1, 300))
end
local Gifts = h.optional("Invasion/Gifts")
assert(Gifts, h.unloaded and h.unloaded["Invasion/Gifts"])
local function P(v)
	return { x = v.X, y = v.Y, z = v.Z }
end
local ME, FOE = V(0, 3, 6), V(0, 3, -4)
-- what the server says, and when (server/HunterLive/Invasion/Gifts): { seconds, how, what }
local ROWS: any = {}
for _, class in { "fighter", "mage", "assassin", "ranger", "tanker", "healer" } do
	local far = class == "mage" or class == "assassin" or class == "ranger"
	ROWS["bell." .. class] = { lord = "corrow", class = class, t = { 0.12, 0.6, 1.2, 1.36, 1.5, 1.9 }, says = {
		{ 0, "toll", { n = 1 } }, { 0.5, "toll", { n = 2 } },
		{ 1.05, "ring", { at = if far then FOE else ME, radius = if class == "healer" then 25 elseif class == "mage" then 12 elseif class == "ranger" or class == "assassin" then nil else 14, pts = if class == "ranger" then { P(V(6, 3, -2)), P(V(-5.6, 3, -8)) } else nil } },
	} }
	ROWS["drop." .. class] = { lord = "isaura", class = class, t = { 0.1, 0.5, 0.95, 1.2, 1.28, 1.6 }, says = {
		{ 0, "drop", { n = 1, on = true, at = FOE } }, { 0.4, "drop", { n = 3, on = true, at = FOE } }, { 0.8, "drop", { n = 5, on = true, at = FOE } },
		{ 1, "fall", { on = true, at = FOE, radius = if class == "mage" then 9 elseif class == "healer" then 25 else nil } },
	} }
	ROWS["seed." .. class] = { lord = "marrowen", class = class, t = { 0.1, 0.5, 0.95, 1.08, 1.3, 1.7 }, says = { { 0, "sow", { at = V(0, 0.1, -4), radius = 7, wait = 1 } } } }
end
ROWS.tide = { lord = "saverne", class = "fighter", t = { 0.5, 1.2, 1.7, 2.3, 4, 6.9 }, says = { { 0, "water", { n = 1 } }, { 0.7, "water", { n = 2 } }, { 1.4, "tide", { left = 5 } } } }
ROWS.waves = { lord = "saverne", class = "ranger", t = { 0.06, 0.14, 0.2, 0.28, 0.36, 0.41 }, says = { { 0, "wave", { at = FOE, to = V(6, 3, -9) } } } }
local list = want
if #list == 0 then
	list = { "bell.fighter", "bell.assassin", "bell.tanker", "drop.fighter", "drop.mage", "seed.fighter", "seed.healer", "tide", "waves" }
end
local EYE, AT = V(13, 10, 19), V(0, 3.6, -1)
local out = { scenes = {}, bursts = {}, texmap = {}, layout = { cols = 6, w = 300, h = 250 } }
h.capture = true
for _, id in list do
	local row = ROWS[id]
	Gifts.clear()
	h.reset()
	h.bursts = {}
	h.camera.CFrame = h.lookAt(EYE, AT)
	h.casterModel = h.rig("plain_katana", ME, 2, false)
	me.Character = h.casterModel
	local first
	for _, off in { V(0, 0, 0), V(6, 0, 2), V(-5.6, 0, -4) } do
		local foe = roblox.Instance.new("Model")
		for _, b in { { V(2.4, 3, 1.4), 3.4 }, { V(1.4, 1.4, 1.4), 5.6 }, { V(2.1, 2, 1.1), 1 } } do
			local p = roblox.Instance.new("Part")
			p.Size = b[1]
			p.CFrame = roblox.CFrame.new(FOE.X + off.X, b[2], FOE.Z + off.Z)
			p.Color = roblox.Color3.fromRGB(66, 60, 76)
			p.Parent = foe
			foe.PrimaryPart = foe.PrimaryPart or p
		end
		foe.Parent = h.workspace
		first = first or foe
	end
	local clock, k = 0, 1
	for i, t in row.t do
		while clock < t do
			while row.says[k] and clock >= row.says[k][1] - 1e-6 do
				local d = table.clone(row.says[k][3])
				d.how, d.lord, d.class, d.player = row.says[k][2], row.lord, row.class, 1
				d.at = d.at and P(d.at)
				d.to = d.to and P(d.to)
				d.on = d.on and h.wrap(first)
				Gifts.play(d, function() end, nil)
				k += 1
			end
			clock = math.min(t, clock + 1 / 60)
			h.advance(clock)
		end
		local s = h.dump(if i == 1 then id .. " +" .. t else "+" .. t)
		s.cam = { { EYE.X, EYE.Y, EYE.Z }, { AT.X, AT.Y, AT.Z } }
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
