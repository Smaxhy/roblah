--[[
	THE GATE ARMS AND THE GATE CLOTHES ON THE CLIENT (client/GearFx, client/WeaponShift):
	  - each thing they do is drawn, without an error, on strong devices and weak ones, and where this client
	    could build none of our pictures or meshes: never a lit block or a plain cube
	  - each is heard, and when it is over nothing is left standing: no copy of a bird, no mushroom
	  - what is theirs flies out itself: copies of the parts the character wears or holds
	  - the shears open and shut by their own joints, the book's marks come out one by one
		lune run tests/gate_gear_fx_check
	Exit code 1 on any failure. (What sets each off: tests/gate_gear_check.)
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
	return { v.X, v.Y, v.Z }
end
local ME, FOE = V(0, 3, 6), V(0, 3, -4)
-- (what the server sends: server/HunterLive/GatePowers)
local SAY: { [string]: any } = {
	bees = { from = ME, to = FOE }, post = { from = FOE, to = V(7, 3, 0) }, storm = { from = V(0, 12, 6), to = FOE, wear = "x_rain_cloud" },
	peck = { from = ME, to = FOE, wear = "x_tin_bird" },
	hop = { from = ME, to = FOE, wear = "x_frog" }, swoop = { from = ME, to = FOE, wear = "x_owl" }, dart = { from = ME, to = FOE, wear = "x_ember_newt" },
	snail = { at = ME, radius = 8, wear = "x_snail" },
	wind = { at = ME, n = 3, arm = "mainspring_bow" }, bolts = { from = ME, to = FOE, n = 2, arm = "mainspring_bow" },
	light = { at = FOE, id = 1, left = 10, arm = "lantern_on_a_chain", copies = true }, lightTaken = { at = FOE, id = 1, arm = "lantern_on_a_chain" },
	rush = { from = ME, to = V(0, 3, -14), arm = "antler_axe", copies = true }, door = { from = ME, at = FOE, size = 3, arm = "first_key", copies = true },
	anchor = { at = FOE, from = ME, left = 2.2, arm = "skiff_anchor", copies = true }, snip = { at = FOE, from = ME, big = true, arm = "wardrobe_shears" },
	page = { at = ME, n = 4, arm = "field_guide" }, jelly = { at = ME, on = 1, left = 8, arm = "bell_jelly_lamp", copies = true },
	sting = { from = ME, to = FOE, on = 1, arm = "bell_jelly_lamp" }, flame = { from = ME, to = FOE, n = 1, arm = "nave_candlestick" },
	warm = { at = ME, radius = 24, arm = "nave_candlestick" }, ring = { at = ME, radius = 9, left = 6, arm = "toadstool_parasol", copies = true },
}
for how, say in require("../tools/vfx/gear_say")(V, ME, FOE) do
	SAY[how] = say
end
local MODES = { strong = { "a strong device", "high", false }, weak = { "a weak one", "low", false }, plain = { "without our pictures and meshes", "high", true } }
local mode = MODES[process.env.GEAR_MODE or ""]
if not mode then
	-- (two of these worlds in one program get in each other's way: one each, side by side)
	local task = require("@lune/task")
	local going = 0
	for name in MODES do
		going += 1
		task.spawn(function()
			local run = process.exec("lune", { "run", "tests/gate_gear_fx_check" }, { env = { GEAR_MODE = name, PATH = process.env.PATH, HOME = process.env.HOME } })
			for line in string.gmatch(run.stdout .. run.stderr, "[^\n]+") do
				print(line)
			end
			failed += if run.ok then 0 else 1
			going -= 1
		end)
	end
	while going > 0 do
		task.wait(0.05)
	end
	print(if failed == 0 then "\ngate_gear_fx_check: all passed" else "\ngate_gear_fx_check: " .. failed .. " of 3 failed")
	process.exit(if failed == 0 then 0 else 1)
end
do
	local h = H.new({ tier = mode[2], step = 1 / 30, noImages = mode[3], random = true })
	local GearFx, Pieces, Sfx = h.optional("GearFx"), h.optional("FxPieces"), h.optional("WorldSfx")
	if not GearFx then
		check(false, "client/GearFx loads")
		process.exit(1)
	end
	local errors: { string } = {}
	h.onError = function(e)
		table.insert(errors, tostring(e))
	end
	h.onWarn = function(t)
		if string.find(t, "Fx]", 1, true) then
			table.insert(errors, t)
		end
	end
	local heard: { [string]: { any } } = {}
	local how = ""
	Sfx.play = function(name, _at, o)
		heard[how] = heard[how] or {}
		table.insert(heard[how], { name, o and o.delay or 0 })
		return true
	end
	local Shift, Fx = h.optional("WeaponShift"), h.optional("CombatFx")
	local uncopied = {}
	local unsaid, thin, boxed, left, quiet = {}, {}, {}, {}, {}
	for _, each in GearFx.HOW do
		how = each
		local say = SAY[how]
		if not say then
			table.insert(unsaid, how)
			continue
		end
		h.reset()
		h.casterModel = h.rig(say.arm or "crystal_longsword", ME, 2)
		if say.wear then
			-- (the piece itself, as the rig wears it: "Garb_x_tin_bird_main")
			for i = 1, 2 do
				local p = roblox.Instance.new("Part")
				p.Name, p.Size, p.CFrame = "Garb_" .. say.wear .. "_" .. i, V(0.5, 0.4, 0.3), roblox.CFrame.new(ME + V(1, 1.5 + i * 0.1, 0))
				p.Shape = roblox.Enum.PartType.Ball
				p.Parent = h.unwrap(h.casterModel)
			end
		end
		h.player = { Character = h.casterModel, UserId = 1 }
		local before = h.live()
		local d: any = { fx = "gear", how = how, player = 1, floor = 0 }
		for k, v in say do
			if k == "arm" or k == "wear" or k == "copies" or k == "t" then
				continue
			end
			d[k] = if typeof(v) == "Vector3" then P(v) else v
			if k == "ends" then
				d[k] = {}
				for i, e in v do
					d[k][i] = P(e)
				end
			end
		end
		local drawn = Pieces.made
		local me = h.unwrap(h.casterModel)
		GearFx.play(d)
		local most, bright = GearFx.out(), 0
		for i = 1, 30 do
			h.advance(i / 15)
			most = math.max(most, GearFx.out())
			local c = Fx.counts()
			bright = math.max(bright, (c.sprites or 0) + (c.planes or 0))
			for _, b in blocks(h.workspace, function(p)
				return p:FindFirstAncestorOfClass("Model") == me or p.Name == "Shade" or p.Name == "GearCopy"
			end) do
				boxed[how .. ": " .. b.text] = true
			end
		end
		if Pieces.made - drawn + bright + most < 2 then -- (a stroke and its line, or two lights)
			table.insert(thin, how .. " " .. (Pieces.made - drawn))
		end
		h.advance(13)
		if (say.wear or say.copies) and most == 0 then
			table.insert(uncopied, how)
		end
		if GearFx.out() ~= 0 then
			table.insert(left, how .. " " .. GearFx.out() .. " copies")
		end
		local after = h.live()
		if after.parts > before.parts then
			table.insert(left, how .. " " .. (after.parts - before.parts))
		end
		if not heard[how] then
			table.insert(quiet, how)
		end
	end
	local boxes = {}
	for k in boxed do
		table.insert(boxes, k)
	end
	check(#unsaid == 0, mode[1] .. ": this test knows every one of them", table.concat(unsaid, ", "))
	check(#errors == 0, mode[1] .. ": " .. #GearFx.HOW .. " drawn without an error", errors[1])
	check(#thin == 0, mode[1] .. ": each draws parts of its own", table.concat(thin, ", "))
	check(#boxes == 0, mode[1] .. ": no lit block, no plain cube", table.concat(boxes, "; ", 1, math.min(6, #boxes)))
	check(#left == 0, mode[1] .. ": nothing is left standing", table.concat(left, ", "))
	check(#quiet == 0, mode[1] .. ": each is heard", table.concat(quiet, ", "))
	check(#uncopied == 0, mode[1] .. ": what flies out is the thing itself", table.concat(uncopied, ", "))
	-- the weapon's own parts
	do
		h.reset()
		local m = h.rig("wardrobe_shears", ME, 2)
		local ch = h.unwrap(m)
		local function turned(): number
			local n = 0
			for _, d in ch:GetDescendants() do
				if d.Name == "ShiftAFloat" or d.Name == "ShiftBFloat" then
					n = math.max(n, math.deg(math.acos(math.clamp(d.C1.LookVector:Dot(V(0, 0, -1)), -1, 1))))
				end
			end
			return n
		end
		m:SetAttribute("GearOpen", 0)
		Shift.step(m, 0.03)
		local shut = turned()
		m:SetAttribute("GearOpen", 1)
		for _ = 1, 30 do
			Shift.step(m, 0.03)
		end
		local open = turned()
		m:SetAttribute("GearOpen", 0)
		for _ = 1, 5 do
			Shift.step(m, 0.03)
		end
		check(shut < 1 and math.abs(open - Shift.OPEN) < 1 and turned() < 2, mode[1] .. ": the shears open, and shut in a blink", string.format("%.1f, %.1f, %.1f", shut, open, turned()))
		m = h.rig("field_guide", ME, 2)
		ch = h.unwrap(m)
		local function marks(): number
			local on, seen = 0, {}
			for _, w in ch:GetDescendants() do
				local a, b = nil, nil
				if w:IsA("WeldConstraint") or w:IsA("Weld") then
					a, b = w.Part0, w.Part1
				end
				local pivot = if a and string.find(a.Name, "PivotGrow") then a elseif b and string.find(b.Name, "PivotGrow") then b else nil
				local part = if pivot == a then b else a
				if pivot and part and not seen[pivot.Name] and part.LocalTransparencyModifier < 0.5 then
					seen[pivot.Name] = true
					on += 1
				end
			end
			return on
		end
		for _, p in ch:GetDescendants() do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = 0
			end
		end
		local all = marks()
		m:SetAttribute("GearGrow", 0)
		Shift.step(m, 0.03)
		local none = marks()
		m:SetAttribute("GearGrow", 4)
		Shift.step(m, 0.03)
		check(all == 6 and none == 0 and marks() == 4, mode[1] .. ": the book's marks come out one by one", string.format("%d, %d, %d", all, none, marks()))
	end
end
process.exit(if failed == 0 then 0 else 1)
