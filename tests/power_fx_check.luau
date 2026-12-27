--[[
	A GATE'S POWERS ON THE CLIENT (client/PowerFx, client/UI/PowerPick):
	  - each thing a power does is drawn, without an error, on strong devices and weak ones, and where this
	    client could build none of our pictures or meshes: never a lit block or a plain cube
	  - each is heard, and the ones with a wait in them at the moment it happens
	  - when it is over nothing is left standing
		lune run tests/power_fx_check
	Exit code 1 on any failure. (What sets each off: tests/gate_powers_check.)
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
	take = { at = ME, kind = "shade" }, bolt = { at = FOE, wait = 0.05 }, freeze = { at = FOE, radius = 3 },
	wide = { at = FOE, radius = 14 }, shards = { at = ME, radius = 17 }, star = { at = FOE, fall = 0.42 },
	quake = { at = FOE, radius = 16 }, mote = { at = FOE, fall = 0.7 }, pyre = { at = FOE, radius = 12 },
	cut = { from = ME, to = V(0, 3, -12) }, trail = { from = V(-7, 0.1, 4), to = V(7, 0.1, -3), left = 3 },
	ice = { from = V(-7, 0.1, 4), to = V(7, 0.1, -3), left = 3 }, mirror = { at = V(-3, 3, 2), look = V(0.4, 0, -1), wait = 0.55, radius = 14 },
	thorn = { at = FOE }, notyet = { at = ME, radius = 20 },
}
local MODES = { strong = { "a strong device", "high", false }, weak = { "a weak one", "low", false }, plain = { "without our pictures and meshes", "high", true } }
local mode = MODES[process.env.POWER_MODE or ""]
if not mode then
	-- (two of these worlds in one program get in each other's way: one each, side by side)
	local task = require("@lune/task")
	local going = 0
	for name in MODES do
		going += 1
		task.spawn(function()
			local run = process.exec("lune", { "run", "tests/power_fx_check" }, { env = { POWER_MODE = name, PATH = process.env.PATH, HOME = process.env.HOME } })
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
	print(if failed == 0 then "\npower_fx_check: all passed" else "\npower_fx_check: " .. failed .. " of 3 failed")
	process.exit(if failed == 0 then 0 else 1)
end
do
	local h = H.new({ tier = mode[2], step = 1 / 30, noImages = mode[3], random = true })
	local PowerFx, Pieces, Sfx = h.optional("PowerFx"), h.optional("FxPieces"), h.optional("WorldSfx")
	if not PowerFx then
		check(false, "client/PowerFx loads")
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
	local unsaid, thin, boxed, left, quiet = {}, {}, {}, {}, {}
	for _, each in PowerFx.HOW do
		how = each
		local say = SAY[how]
		if not say then
			table.insert(unsaid, how)
			continue
		end
		h.reset()
		h.casterModel = h.rig("crystal_longsword", ME, 2)
		h.player = { Character = h.casterModel, UserId = 1 }
		local before = h.live()
		local d: any = { fx = "power", how = how, player = 1, floor = 0 }
		for k, v in say do
			d[k] = if typeof(v) == "Vector3" then P(v) else v
		end
		local drawn = Pieces.made
		local me = h.unwrap(h.casterModel)
		PowerFx.play(d)
		for i = 1, 30 do
			h.advance(i / 15)
			for _, b in blocks(h.workspace, function(p)
				return p:FindFirstAncestorOfClass("Model") == me or p.Name == "Shade"
			end) do
				boxed[how .. ": " .. b.text] = true
			end
		end
		if Pieces.made - drawn < 2 then -- (a stroke and its line, or two lights)
			table.insert(thin, how .. " " .. (Pieces.made - drawn))
		end
		h.advance(9)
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
	check(#errors == 0, mode[1] .. ": " .. #PowerFx.HOW .. " drawn without an error", errors[1])
	check(#thin == 0, mode[1] .. ": each draws parts of its own", table.concat(thin, ", "))
	check(#boxes == 0, mode[1] .. ": no lit block, no plain cube", table.concat(boxes, "; ", 1, math.min(6, #boxes)))
	check(#left == 0, mode[1] .. ": nothing is left standing", table.concat(left, ", "))
	check(#quiet == 0, mode[1] .. ": each is heard", table.concat(quiet, ", "))
	local late = ""
	for name, key in { star = "fall", mote = "fall", mirror = "wait" } do
		local found = false
		for _, s in heard[name] or {} do
			found = found or math.abs(s[2] - SAY[name][key]) < 0.01
		end
		if not found then
			late ..= " " .. name
		end
	end
	check(late == "", mode[1] .. ": and what lands later is heard when it lands", late)
end
process.exit(if failed == 0 then 0 else 1)
