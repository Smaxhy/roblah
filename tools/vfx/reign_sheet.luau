--[[
	A MONARCH'S OWN MOVES, OFFLINE: the beats the live server sent (tests/move_play_check records them)
	played through client/PlayFx and client/ReignFx, drawn at the moments asked for.
		lune run tools/vfx/reign_sheet.luau <name> "reign_winter reaper@0.1,0.3" ["form:winter"] [--low]
		python3 tools/vfx/render_fx.py <name>
	"form:<id>" is the upgraded form on a body, from the front, the side, behind and far off ("form:<id>:behind": just that one;
	"back" and "face" are the whole body, for a sheet with their names).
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
name = name or "reigns"
local takes = serde.decode("json", fs.readFile(process.env.LIFESIM_BEATS or "tests/.beats.json"))
local h = H.new({ tier = if opt.low then "low" else "high", step = 1 / 60, noImages = opt.noimages == true })
h.onWarn = function(t)
	print("warn: " .. string.sub(t, 1, 300))
end
h.onError = h.onWarn
local PlayFx, ReignFx = h.optional("PlayFx"), h.optional("ReignFx")
local function P(v)
	return { v.X, v.Y, v.Z }
end
local out = { scenes = {}, bursts = {}, texmap = {}, layout = { cols = 4, w = 340, h = 250 } }
h.capture = true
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
local function home(v: any): any
	if type(v) == "table" and type(v[1]) == "number" and v[1] > 2500 then
		return { v[1] - 3000, v[2], v[3] - 3000 }
	end
	return v
end
local function body(at: any, big: number, color: any)
	for _, b in { { V(2.4, 3, 1.4), 3.4 }, { V(1.4, 1.4, 1.4), 5.6 }, { V(2.1, 2, 1.1), 1 } } do
		local p = roblox.Instance.new("Part")
		p.Size = b[1] * big
		p.CFrame = roblox.CFrame.new(at.X, b[2] * big, at.Z)
		p.Color = color
		p.Parent = h.workspace
	end
end
for _, r in rows do
	h.reset()
	h.bursts = {}
	local form, only = string.match(r, "^form:(%w+):?(%a*)$")
	h.casterModel = h.rig("crystal_longsword", V(0, 3, 0), 2)
	h.player = { Character = h.casterModel, UserId = 1 }
	if form then
		local ch = h.casterModel
		ch:SetAttribute("Reign", form)
		local quiet = ReignFx.KINDS and ReignFx.KINDS[form]
		ReignFx.form(ch, 3)
		h.advance(3)
		local _ = quiet
		for _, e in { { "front", V(4, 5, -9) }, { "side", V(10, 4.5, 1) }, { "behind", V(-4, 5, 9) }, { "far", V(16, 9, -20) }, { "back", V(-5, 6.2, 12.6), V(0, 4.3, 0) }, { "face", V(4.8, 5.8, -11.6), V(0, 4.3, 0) } } do
			if (only == "" and not e[3]) or only == e[1] then
				shoot(form .. " form, " .. e[1], e[2], e[3] or V(0, 3.6, 0))
			end
		end
		continue
	end
	local which, times = string.match(r, "^([%w_ ]+)@([%d%.,]+)$")
	local take = nil
	for _, t in takes do
		if t.play .. " " .. t.form == which then
			take = t
		end
	end
	if not take then
		print("no beats for " .. tostring(which))
		continue
	end
	local crown = string.find(which :: string, "crown", 1, true) ~= nil
	body(V(0, 0, -7), 1, roblox.Color3.fromRGB(66, 60, 76))
	if crown then
		for i = 1, 8 do
			local a = i * 2.4
			body(V(math.cos(a) * (10 + i * 4), 0, math.sin(a) * (10 + i * 4)), 1, roblox.Color3.fromRGB(66, 60, 76))
		end
	end
	h.Abilities.byId[take.row.id] = take.row
	local eye, at = V(15, 9, 14), V(0, 2.6, -5)
	if crown then
		eye, at = V(44, 34, 52), V(0, 4, 0)
	end
	local t0 = nil
	local list = {}
	for x in string.gmatch(times :: string, "[^,]+") do
		table.insert(list, tonumber(x))
	end
	local i = 1
	local function upTo(t: number)
		while list[i] and list[i] <= t do
			h.advance((t0 or 0) + list[i])
			shoot(string.format("%s %s +%s", which, i == 1 and take.row.name or "", tostring(list[i])), eye, at)
			i += 1
		end
	end
	for _, b in take.beats do
		local d = b.d
		for k, v in d do
			if type(v) == "table" and type(v[1]) == "number" then
				d[k] = home(v)
			elseif type(v) == "table" and type(v[1]) == "table" then
				for n, x in v do
					v[n] = if d.ev == "walk" then { x[1], x[2] - 3000, x[3] - 3000 } else home(x)
				end
			end
		end
		d.player = 1
		t0 = t0 or b.t
		upTo(b.t - t0)
		h.advance(b.t)
		if d.fx == "ability" then
			pcall(h.SkillFx.play, d)
		elseif d.fx == "reign" then
			ReignFx.on(d)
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
