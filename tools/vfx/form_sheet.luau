--[[
	THE FORM, OFFLINE: its coming, the bodies it makes and the ultimates it changes, played through
	client/FormFx and client/FormUltFx and drawn at the moments asked for (Hunter/Forms).
		lune run tools/vfx/form_sheet.luau <name> go:edges:3@0.3,0.85,1.0,1.3 body:fighter:0 ult:edges@0.5,0.95 [--low]
		python3 tools/vfx/render_fx.py <name>
	"go" is the coming, "body" what stays (from behind and in front), "ult" one ultimate; a class's name
	or a Monarch's. The beats are the server's own (server/HunterLive/Reigns/FormUlts), said by hand.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local H = require("./fx_harness")
local V = roblox.Vector3.new
local name, rows, opt = nil, {}, {}
for _, a in process.args do
	if a == "--" then
		continue
	elseif string.sub(a, 1, 2) == "--" then
		opt[string.sub(a, 3)] = true
	elseif not name then
		name = a
	else
		table.insert(rows, a)
	end
end
local h = H.new({ tier = if opt.low then "low" else "high", step = 1 / 60 })
h.onWarn = function(t)
	print("warn: " .. string.sub(tostring(t), 1, 600))
end
h.onError = h.onWarn
local PlayFx, ReignFx, FormFx = h.optional("PlayFx"), h.optional("ReignFx"), h.optional("FormFx")
local out = { scenes = {}, bursts = {}, texmap = {}, layout = { cols = 4, w = 340, h = 250 } }
h.capture = true
local function P(v)
	return { v.X, v.Y, v.Z }
end
local function shoot(tag: string, eye: any, at: any)
	h.camera.CFrame = h.lookAt(eye, at)
	local d = h.dump(tag)
	d.cam = { P(eye), P(at) }
	table.insert(out.scenes, d)
	for _, b in h.bursts do
		local c = table.clone(b)
		c.scene = #out.scenes
		table.insert(out.bursts, c)
	end
end
local function body(at: any, big: number)
	for _, b in { { V(2.4, 3, 1.4), 3.4 }, { V(1.4, 1.4, 1.4), 5.6 }, { V(2.1, 2, 1.1), 1 } } do
		local p = roblox.Instance.new("Part")
		p.Size = b[1] * big
		p.CFrame = roblox.CFrame.new(at.X, b[2] * big, at.Z)
		p.Color = roblox.Color3.fromRGB(66, 60, 76)
		p.Parent = h.workspace
	end
end
local ME = { 0, 3, 0 }
-- { when, word, what it says }
local BEATS: { [string]: { any } } = {
	fighter = { "skyline", { 0, "raise", { k = 1, to = { 0, 3, -62 } } }, { 0.24, "fall", { to = { 0, 3, -62 }, radius = 13 } }, { 0.9, "raise", { k = 2, radius = 28 } }, { 1.06, "round", { radius = 28 } }, { 1.7, "leap", { to = { 0, 3, -18 }, time = 0.5, radius = 28 } }, { 2.2, "crash", { at = { 0, 3, -18 }, radius = 32 } } },
	mage = { "skydown", { 0, "open", { at = { 0, 3, -16 }, radius = 15, time = 2 } }, { 0.5, "walk", { at = { 6, 3, -18 }, radius = 15, k = 2 } }, { 1, "walk", { at = { 14, 3, -16 }, radius = 15, k = 4 } }, { 2, "close", { at = { 14, 3, -16 }, radius = 30, time = 2 } } },
	assassin = { "doors", { 0, "vanish", { time = 0.9 } }, { 0.1, "cut", { to = { 8, 3, -8 }, k = 1 } }, { 0.2, "cut", { at = { 8, 3, -8 }, to = { -9, 3, -10 }, k = 2 } }, { 0.3, "cut", { at = { -9, 3, -10 }, to = { 3, 3, -18 }, k = 3 } }, { 0.4, "cut", { at = { 3, 3, -18 }, to = { 12, 3, -20 }, k = 4 } }, { 0.5, "cut", { at = { 12, 3, -20 }, to = { -6, 3, -4 }, k = 5 } }, { 0.6, "cut", { at = { -6, 3, -4 }, to = { 9, 3, -12 }, k = 6 } }, { 1.02, "ninth", { at = { 0, 3, -12 }, to = { 0, 3, -16 }, radius = 9 } } },
	tanker = { "stand", { 0, "plant", { radius = 25, time = 2 } }, { 0.6, "took", { to = { 0, 3, -7 }, k = 2 } }, { 1, "beat", { radius = 15, k = 1 } }, { 2, "giveback", { radius = 35, k = 4 } } },
	ranger = { "arrow", { 0, "draw", { time = 1.4 } }, { 1.4, "loose", { to = { 0, 3, -110 }, stage = 3, radius = 10 } }, { 1.93, "rain", { at = { 0, 3, -70 }, radius = 9, k = 1 } }, { 2.06, "rain", { at = { 0, 3, -52 }, radius = 9, k = 2 } }, { 2.19, "rain", { at = { 0, 3, -36 }, radius = 9, k = 3 } }, { 2.32, "rain", { at = { 0, 3, -20 }, radius = 9, k = 4 } } },
	healer = { "light", { 0, "dawn", { radius = 37, time = 0.35 } }, { 0.35, "ring", { radius = 22, k = 1 } }, { 1.05, "ring", { radius = 30, k = 2 } }, { 1.75, "ring", { radius = 37, k = 3 } } },
	edges = { "edges", { 0, "one", { to = { 0, 3, -90 }, time = 0.9, had = 7, radius = 14 } }, { 0.9, "fall", { to = { 0, 3, -90 }, had = 7, radius = 14 } } },
	furnace = { "furnace", { 0, "sunup", { radius = 22, time = 6 } }, { 2.5, "throw", { to = { 0, 3, -30 }, time = 0.4, radius = 29 } } },
	winter = { "winter", { 0, "hush", { radius = 62, time = 2 } }, { 2, "crack", { radius = 62 } } },
	mountain = { "mountain", { 0, "ring", { radius = 62, time = 1.8 } }, { 1.8, "fall", { radius = 62 } } },
	sky = { "sky", { 0, "up", { radius = 40, time = 1.6 } }, { 0.4, "ring", { at = { 6, 0, -26 }, radius = 40 } }, { 1.6, "down", { at = { 6, 0, -26 }, radius = 40 } }, { 1.8, "storm", { at = { 6, 0, -26 }, radius = 40, k = 1 } }, { 2, "storm", { at = { 6, 0, -26 }, radius = 40, k = 2 } } },
	dawn = { "dawn", { 0, "noonup", { radius = 44, left = 3 } }, { 2.6, "noonburn", { radius = 44, k = 12 } }, { 3, "noonend", { radius = 44 } } },
}
local CLASS_OF = { edges = "fighter", anvil = "fighter", wilds = "fighter", codex = "mage", storm = "mage", furnace = "mage", veil = "assassin", venoms = "assassin", winter = "assassin", mountain = "tanker", bastion = "tanker", tide = "tanker", horizon = "ranger", sky = "ranger", host = "ranger", bloom = "healer", dawn = "healer", choir = "healer" }
local REACH = { [0] = 14, 18, 22, 28 }
local clock = 0
for _, r in rows do
	h.reset()
	h.bursts = {}
	h.casterModel = h.rig("crystal_longsword", V(0, 3, 0), 2)
	h.player = { Character = h.casterModel, UserId = 1 }
	local ch = h.casterModel
	local kind, who, rest = string.match(r, "^(%a+):(%w+):?(.*)$")
	local tier = tonumber(string.match(rest, "^(%d)")) or 3
	local times = {}
	for x in string.gmatch(string.match(r, "@(.*)$") or "", "[%d%.]+") do
		table.insert(times, tonumber(x))
	end
	local reign = CLASS_OF[who :: string]
	local class = reign or who
	ch:SetAttribute("Class", class)
	if reign then
		ch:SetAttribute("Reign", who)
	end
	-- (the harness counts from the start of each reset)
	clock = 0
	if kind == "body" then
		ch:SetAttribute("UpForm", tier)
		FormFx.see(ch)
		h.advance(1.6)
		shoot(who .. " " .. tier .. " behind", V(-5, 6.2, 12.6), V(0, 4.3, 0))
		shoot(who .. " " .. tier .. " front", V(5, 5.4, -12), V(0, 4.3, 0))
	elseif kind == "go" then
		body(V(5, 0, -9), 1)
		body(V(-7, 0, -8), 1)
		ch:SetAttribute("UpForm", tier)
		FormFx.see(ch)
		ReignFx.on({ fx = "reign", ev = "form", how = "go", player = 1, at = ME, floor = 0, tier = tier, class = class, id2 = reign and who or nil, time = 20, burst = 0.8, radius = REACH[tier] })
		for _, t in times do
			h.advance(t)
			shoot(string.format("%s %d +%.2f", who, tier, t), V(16, 9, 22), V(0, 5, 0))
		end
	else
		local set = BEATS[who :: string]
		ch:SetAttribute("UpForm", if reign then 3 else 1)
		FormFx.see(ch)
		for i = 1, 7 do
			local a = i * 2.4
			body(V(math.cos(a) * (7 + i * 2.4), 0, -12 + math.sin(a) * (7 + i * 2.4)), 1)
		end
		h.advance(0.6)
		local i = 1
		local eye, at = V(26, 20, 34), V(0, 4, -12)
		local function upTo(t: number)
			while times[i] and times[i] <= t do
				h.advance(0.6 + times[i])
				shoot(string.format("%s +%.2f", who, times[i]), eye, at)
				i += 1
			end
		end
		for k = 2, #set do
			local b = set[k]
			upTo(b[1] - 0.001)
			h.advance(0.6 + b[1])
			local d = table.clone(b[3])
			d.at, d.dir, d.floor, d.player, d.n, d.ev = d.at or ME, { 0, 0, -1 }, 0, 1, 1, b[2]
			d.play, d.form, d.slot, d.tier, d.class = if reign then "form_reign" else "form_class", set[1], "G", 6, class
			d.ability = if reign then "form_" .. who else "form_skyline_cut"
			PlayFx.on(d)
		end
		upTo(1e9)
	end
end
local dirName = "tools/vfx/shots"
if not fs.isDir(dirName) then
	fs.writeDir(dirName)
end
fs.writeFile(dirName .. "/" .. (name or "forms") .. "_dump.json", serde.encode("json", out))
print("wrote " .. #out.scenes .. " scenes")
