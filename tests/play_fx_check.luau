--[[
	EVERY PLAY IS DRAWN (client/PlayFx): the messages the server really sends for every play and form
	(tests/move_play_check beats) through the real client effect code on the fx rig:
	  - no beat fails, and none has nobody to draw it
	  - every form draws parts of its own while it works
	  - when it is over nothing is left standing
	  - and the same again where this client could build none of our pictures or meshes: no lit block,
	    no plain cube (tests/block_look)
	Run: lune run tests/play_fx_check [FILE of beats already made]
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local file = process.args[1]
if not file then
	file = (process.env.TMPDIR or "/tmp") .. "/play_beats.json"
	local run = process.exec("lune", { "run", "tests/move_play_check", "beats", file })
	if not run.ok then
		print("  FAIL  the server's side: " .. run.stdout .. run.stderr)
		process.exit(1)
	end
end
local takes = serde.decode("json", fs.readFile(file))
local H = require("../tools/vfx/fx_harness")
local PLAIN = process.env.PLAIN == "1"
local blocks = require("./block_look")
local h = H.new({ tier = "high", step = 1 / 20, noImages = PLAIN, random = true })
local SkillFx = h.SkillFx
local PlayFx = h.optional("PlayFx")
local ReignFx = h.optional("ReignFx")
local Pieces = h.optional("FxPieces")
local roblox = require("@lune/roblox")
-- (the Arch Monarch's moves are drawn with the films' kit, which first times a few frames: tests/arch_look_check)
local FilmKit = h.optional("Films/Kit")
if FilmKit then
	FilmKit.guess = function()
		return "high"
	end
end
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
end
check(PlayFx ~= nil, "client/PlayFx loads")
if not PlayFx then
	process.exit(1)
end
local errors = {}
h.onError = function(e)
	table.insert(errors, tostring(e))
end
h.onWarn = function(t)
	if (string.find(t, "Fx]", 1, true) or string.find(t, "[Effects]", 1, true)) then
		table.insert(errors, t)
	end
end
local A = h.Abilities
local boxes = {}
local bad, silent, thin, left, rows = {}, {}, {}, {}, {}
-- (the rig stood at 3000, 3000: the fx rig's ground is round 0)
local function home(v: any)
	if type(v) == "table" and type(v[1]) == "number" and v[1] > 2500 then
		return { v[1] - 3000, v[2], v[3] - 3000 }
	end
	return v
end
for _, take in takes do
	h.reset()
	h.casterModel = h.rig("crystal_longsword", roblox.Vector3.new(0, 3, 0), 2)
	table.clear(errors)
	A.byId[take.row.id] = take.row
	local name = take.play .. " " .. take.form
	local most, last = 0, 0
	local drawn = Pieces.made
	for _, b in take.beats do
		local d = b.d
		for k, v in d do
			if type(v) == "table" and type(v[1]) == "number" then
				d[k] = home(v)
			elseif type(v) == "table" and type(v[1]) == "table" then
				for i, x in v do
					-- (a walking thing says { which, x, z })
					v[i] = if d.ev == "walk" then { x[1], x[2] - 3000, x[3] - 3000 } else home(x)
				end
			end
		end
		h.advance(b.t)
		last = b.t
		local ok, res
		if d.fx == "ability" then
			ok, res = pcall(SkillFx.play, d)
		elseif d.fx == "reign" then
			-- (what a Monarch leaves standing: client/ReignFx)
			ok, res = pcall(ReignFx.on, d)
			if ok and res == false then
				silent["reign " .. tostring(d.id) .. " " .. tostring(d.ev)] = true
			end
		else
			ok, res = pcall(PlayFx.on, d)
			if ok and res == false then
				silent[name .. " " .. tostring(d.ev)] = true
			end
		end
		if not ok then
			table.insert(errors, tostring(res))
		end
		-- (what is out right now, parts and pictures both)
		if PLAIN then
			local me = h.unwrap(h.casterModel)
			for _, b in blocks(h.workspace, function(p)
				return p:FindFirstAncestorOfClass("Model") == me
			end) do
				boxes[name] = b.text
			end
		end
		local l = h.live()
		most = math.max(most, l.parts + (l.sprites or 0) + (l.planes or 0) + (l.rigs or 0))
	end
	h.advance(last + 1)
	most += Pieces.made - drawn -- (the shared pieces count themselves: client/FxPieces)
	if #errors > 0 then
		table.insert(bad, name .. ": " .. errors[1])
	end
	table.insert(rows, string.format("%-18s %3d beats, %d things at once", name, #take.beats, most))
	if most < 2 then -- (a stroke and its line)
		table.insert(thin, name .. " " .. most)
	end
	h.advance(last + 16)
	local still = PlayFx.out()
	if still > 0 then
		table.insert(left, name .. " " .. still)
	end
end
if process.env.PLAY_TABLE then
	table.sort(rows)
	for _, r in rows do
		print("        " .. r)
	end
end
local quiet = {}
for k in silent do
	table.insert(quiet, k)
end
table.sort(quiet)
check(#bad == 0, #takes .. " forms drawn without an error", #bad .. ": " .. table.concat(bad, " | ", 1, math.min(8, #bad)))
check(#quiet == 0, "every beat has its drawing", table.concat(quiet, ", "))
check(#thin == 0, "each draws parts of its own", table.concat(thin, ", "))
local boxed = {}
for k, v in boxes do
	table.insert(boxed, k .. ": " .. v)
end
table.sort(boxed)
if PLAIN then
	check(#boxed == 0, "without our pictures: no lit block, no plain cube", #boxed .. ": " .. table.concat(boxed, "; ", 1, math.min(20, #boxed)))
end
check(#left == 0, "nothing is left standing", table.concat(left, ", "))
if not PLAIN then
	local again = process.exec("lune", { "run", "tests/play_fx_check", file }, { env = { PLAIN = "1", PATH = process.env.PATH, HOME = process.env.HOME } })
	for line in string.gmatch(again.stdout, "[^\n]+") do
		if string.find(line, "FAIL") then
			print(line)
		end
	end
	check(again.ok, "the same without our own pictures and meshes")
end
print(if failed == 0 then "\nplay_fx_check: all passed" else "\nplay_fx_check: " .. failed .. " failed")
process.exit(if failed == 0 then 0 else 1)
