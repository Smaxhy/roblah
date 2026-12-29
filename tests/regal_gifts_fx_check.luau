--[[
	WHAT THE FOUR MONARCHS LEFT IN THEIR WEAPONS, ON THE CLIENT (client/Invasion/Gifts):
	  - everything the server can say of them is drawn, for each class, without an error: on strong devices, on
	    weak ones, and where this client could build none of our pictures or meshes. Never a plain cube
	  - each is heard by whoever it belongs to
	  - when it is over nothing is left standing, not even the folder; and sixteen at once stay within bounds
		lune run tests/regal_gifts_fx_check
	Exit code 1 on any failure. (What sets each off: tests/regal_gifts_check. To look at: tools/vfx/gift_sheet.)
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local H = require("../tools/vfx/fx_harness")
local blocks = require("./block_look")
local V = roblox.Vector3.new
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
end
local function P(v)
	return { x = v.X, y = v.Y, z = v.Z }
end
local ME, FOE = V(0, 3, 6), V(0, 3, -4)
local CLASSES = { "fighter", "mage", "assassin", "ranger", "tanker", "healer" }
-- (what the server sends: server/HunterLive/Invasion/Gifts)
local SAY: { [string]: any } = {
	toll = { lord = "corrow", d = { n = 2 } }, ring = { lord = "corrow", d = { at = FOE, radius = 14, pts = { P(V(6, 3, 0)), P(V(9, 3, -8)) } } },
	drop = { lord = "isaura", d = { at = FOE, n = 4, left = 7, on = true } }, fall = { lord = "isaura", d = { at = FOE, radius = 9, on = true } },
	sow = { lord = "marrowen", d = { at = V(0, 0.1, -4), radius = 7, wait = 1 } },
	water = { lord = "saverne", d = { n = 2 } }, tide = { lord = "saverne", d = { left = 5 } }, wave = { lord = "saverne", d = { at = FOE, to = V(6, 3, -9) } },
}
local MODES = { strong = { "a strong device", "high", false }, weak = { "a weak one", "low", false }, plain = { "without our pictures and meshes", "high", true } }
local mode = MODES[process.env.GIFT_MODE or ""]
if not mode then
	-- (two of these worlds in one program get in each other's way: one each)
	for _, name in { "strong", "weak", "plain" } do
		local run = process.exec("lune", { "run", "tests/regal_gifts_fx_check" }, { env = { GIFT_MODE = name, PATH = process.env.PATH, HOME = process.env.HOME } })
		for line in string.gmatch(run.stdout .. run.stderr, "[^\n]+") do
			print(line)
		end
		failed += if run.ok then 0 else 1
	end
	print(if failed == 0 then "\nregal_gifts_fx_check: all passed" else "\nregal_gifts_fx_check: " .. failed .. " of 3 failed")
	process.exit(if failed == 0 then 0 else 1)
end
local me: any = { UserId = 1 }
local h = H.new({ tier = mode[2], step = 1 / 30, noImages = mode[3], random = true, livePlayer = me })
h.player = me
local Gifts = h.optional("Invasion/Gifts")
if not Gifts then
	check(false, "client/Invasion/Gifts loads", h.unloaded and h.unloaded["Invasion/Gifts"])
	process.exit(1)
end
local errors: { string } = {}
h.onError = function(e)
	table.insert(errors, tostring(e))
end
h.onWarn = function(t)
	if string.find(t, "Fx]", 1, true) or string.find(t, "[Invasion]", 1, true) then
		table.insert(errors, t)
	end
end
local heard = 0
local function sound()
	heard += 1
end
local function foe(): any
	local m = roblox.Instance.new("Model")
	for _, b in { { V(2.4, 3, 1.4), 3.4 }, { V(1.4, 1.4, 1.4), 5.6 } } do
		local p = roblox.Instance.new("Part")
		p.Name, p.Size, p.CFrame = "Foe", b[1], roblox.CFrame.new(FOE.X, b[2], FOE.Z)
		p.Parent = m
		m.PrimaryPart = m.PrimaryPart or p
	end
	m.Parent = h.workspace
	return m
end
local function folder(): any
	for _, c in h.workspace:GetChildren() do
		if c.Name == "MonarchFx" then
			return c
		end
	end
	return nil
end
local unsaid, thin, boxed, left, quiet = {}, {}, {}, {}, {}
local n = 0
for _, how in Gifts.HOW do
	local say = SAY[how]
	if not say then
		table.insert(unsaid, how)
		continue
	end
	for _, class in CLASSES do
		local name = how .. " " .. class
		n += 1
		h.reset()
		h.casterModel = h.rig("plain_katana", ME, 2)
		me.Character = h.casterModel
		local body, target = h.unwrap(h.casterModel), foe()
		local d: any = { how = how, lord = say.lord, class = class, player = 1 }
		for k, v in say.d do
			d[k] = if typeof(v) == "Vector3" then P(v) else v
		end
		d.on = d.on and h.wrap(target)
		heard = 0
		Gifts.play(d, sound, nil)
		local most = 0
		for i = 1, 60 do
			h.advance(i / 30)
			local f = folder()
			most = math.max(most, if f then #f:GetDescendants() else 0)
			for _, b in blocks(h.workspace, function(p)
				return p:FindFirstAncestorOfClass("Model") == body or p.Name == "Foe" or p.Name == "Shade"
			end) do
				boxed[name .. ": " .. b.text] = true
			end
		end
		if most < 4 then
			table.insert(thin, name .. " " .. most)
		end
		if heard == 0 then
			table.insert(quiet, name)
		end
		h.advance(16)
		local f = folder()
		if f or Gifts.out() ~= 0 then
			table.insert(left, string.format("%s (%d)", name, if f then #f:GetDescendants() else 0))
		end
		target:Destroy()
	end
end
local boxes = {}
for k in boxed do
	table.insert(boxes, k)
end
check(#unsaid == 0, mode[1] .. ": this test knows every one of them", table.concat(unsaid, ", "))
check(#errors == 0, mode[1] .. ": " .. n .. " drawn without an error", errors[1])
check(#thin == 0, mode[1] .. ": each can be seen", table.concat(thin, ", "))
check(#boxes == 0, mode[1] .. ": no plain cube", table.concat(boxes, "; ", 1, math.min(6, #boxes)))
check(#quiet == 0, mode[1] .. ": each is heard", table.concat(quiet, ", "))
check(#left == 0, mode[1] .. ": nothing is left standing", table.concat(left, ", ", 1, math.min(8, #left)))
do
	-- fifteen others with a Monarch's weapon round you, all of them hitting the same foe
	h.reset()
	h.casterModel = h.rig("plain_katana", ME, 2)
	me.Character = h.casterModel
	local target = h.wrap(foe())
	h.advance(0.1)
	for who = 1, 16 do
		for step = 1, 4 do
			Gifts.play({ how = "drop", lord = "isaura", class = "fighter", player = who, at = P(FOE), on = target, n = step, left = 7 }, sound, nil)
		end
		Gifts.play({ how = "sow", lord = "marrowen", class = "mage", player = who, at = P(V(who, 0.1, -4)), radius = 7, wait = 1 }, sound, nil)
	end
	local parts, beams = 0, 0
	for i = 1, 50 do
		h.advance(0.1 + i / 25)
		local a, b = 0, 0
		local f = folder()
		for _, d in f and f:GetDescendants() or {} do
			if d:IsA("BasePart") then
				a += 1
			elseif d:IsA("Beam") then
				b += 1
			end
		end
		parts, beams = math.max(parts, a), math.max(beams, b)
	end
	local most = if mode[2] == "low" then 450 else 900
	check(parts <= most and beams <= 420, string.format("%s: sixteen at once: %d pieces and %d beams at the most", mode[1], parts, beams), most)
end
process.exit(if failed == 0 then 0 else 1)
