--[[
	THE FORM, OFFLINE: its coming, the bodies it makes and the ultimates it changes, played through
	client/FormFx and client/FormUltFx and drawn at the moments asked for (Hunter/Forms).
		lune run tools/vfx/form_sheet.luau <name> go:edges:3@0.3,0.85,1.0,1.3 body:fighter:0 ult:edges@0.5,0.95 [--low] [--wide]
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
-- (--noimages: as in a place where Roblox gives no editable memory, which is what a player sees)
local h = H.new({ tier = if opt.low then "low" else "high", step = 1 / 60, noImages = opt.noimages == true })
h.onWarn = function(t)
	print("warn: " .. string.sub(tostring(t), 1, 600))
end
h.onError = h.onWarn
local you: any = { UserId = 1 }
h.player = you
local Set = h.optional("Graphics")
if Set then
	Set.applied = if opt.low then "low" else "high"
end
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
local Beats = require("./form_beats")
local BEATS, CLASS_OF, REACH = Beats.ULT, Beats.CLASS_OF, Beats.REACH
local clock = 0
for _, r in rows do
	h.reset()
	h.bursts = {}
	h.casterModel = h.rig("crystal_longsword", V(0, 3, 0), 2)
	local kind, who, rest = string.match(r, "^(%a+):(%w+):?(.*)$")
	if kind == "worn" then
		-- (over their Monarch's own outfit, as parts)
		for id, x in h.Subclasses.byId do
			if x.monarch and x.monarch.id == who then
				h.casterModel:Destroy()
				h.casterModel = h.rig("crystal_longsword", V(0, 3, 0), 2, false, { crown = id, class = x.class, rank = 7 })
			end
		end
	end
	you.Character = h.casterModel
	local ch = h.casterModel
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
	if kind == "body" or kind == "worn" then
		ch:SetAttribute("UpForm", tier)
		FormFx.see(ch)
		h.advance(1.6)
		shoot(who .. " " .. tier .. " behind", V(-5, 6.2, 12.6), V(0, 4.3, 0))
		shoot(who .. " " .. tier .. " front", V(5, 5.4, -12), V(0, 4.3, 0))
	elseif kind == "was" then
		-- (what an upgraded form looked like before Hunter/Forms: a faint shell round the body, or a
		-- Monarch's pieces hung on it at once. An S-rank with no upgrade had none)
		if tier > 0 and not (reign and ReignFx.form(ch, tier)) then
			local shell = roblox.Instance.new("Part")
			shell.Shape = roblox.Enum.PartType.Cylinder
			shell.Size = V(6.2, 3.4 + tier * 0.4, 3.4 + tier * 0.4)
			shell.CFrame = roblox.CFrame.new(0, 3, 0) * roblox.CFrame.Angles(0, 0, math.rad(90))
			shell.Color = roblox.Color3.fromRGB(120, 170, 255)
			shell.Material = roblox.Enum.Material.Neon
			shell.Transparency = 0.85
			shell.Parent = h.workspace
		end
		h.advance(1.2)
		shoot(who .. " " .. tier .. " before", V(8, 7.4, 13.5), V(0, 4.2, 0))
	elseif kind == "aura" then
		local CA = h.optional("CrownAura")
		ch:SetAttribute("HunterLive", true)
		ch:SetAttribute("FormTier", tier)
		for i = 1, 60 do
			CA.stepBody(ch, h.now())
			h.advance(h.now() + 0.05)
			if i == 35 or i == 48 then
				shoot(string.format("%s %s carried", who, tier), if i == 35 then V(-5, 5, 10) else V(5, 5, -10), V(0, 3, 0))
			end
		end
	elseif kind == "rule" then
		body(V(0, 0, -10), 1)
		body(V(9, 0, -17), 1)
		body(V(-8, 0, -16), 1)
		ch:SetAttribute("UpForm", tier)
		FormFx.see(ch)
		h.advance(1)
		for _, set in { Beats.RULE, Beats.RULE2 } do
			if set[who] then
				local t0 = h.now()
				ReignFx.on(Beats.ruled(who, set[who], tier))
				for _, t in times do
					h.advance(t0 + t)
					shoot(string.format("%s %s +%.2f", who, set[who].what, t), V(15, 10, 14), V(0, 3, -9))
				end
				h.advance(t0 + 1.4)
			end
		end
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
		if opt.stay then
			h.advance(times[#times] + 2.4)
			shoot(who .. " " .. tier .. " stays", V(8, 7.4, 13.5), V(0, 4.2, 0))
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
		local eye, at = if opt.wide then V(46, 34, 54) else V(26, 20, 34), if opt.wide then V(0, 6, -22) else V(0, 4, -12)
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
			PlayFx.on(Beats.said(who, b, ME))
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
