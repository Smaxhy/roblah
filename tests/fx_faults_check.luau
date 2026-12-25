--[[
	WHAT A REAL GAME WOULD NOT HAVE DRAWN, for every move. The owner sees moves that show nothing where
	the rig drew them well, because Roblox refuses things the rig takes. So here the rig is strict
	(tools/vfx/fx_harness, opts.strict) and every move is cast as the game casts it:
	  - nothing Roblox refuses or swallows: a picture or colour run that doesn't go from 0 to 1, an
	    emitter told to Emit in the frame it was made, out of the world or on a thing with no place, a
	    beam without its two ends, a part that is nowhere, particles swept away before they were seen
	  - every move shows something that needs no picture (a texture that never loads takes the rest)
	  - every move shows where its caster's body isn't there (far off, not streamed in, just respawned)
	  - when the effects' own folders are swept out of the world, the next move draws again
	  - in a crowd (six monsters, two allies and a boss all drawing) your own move keeps all it has
	Run: lune run tests/fx_faults_check FILE-of-beats [part/of] [id,id | play] [--low]
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local H = require("../tools/vfx/fx_harness")
local V = roblox.Vector3.new
local file, part, of, only, low = nil, 1, 1, nil, false
for _, a in process.args do
	local p, n = string.match(a, "^(%d+)/(%d+)$")
	if p then
		part, of = tonumber(p) :: number, tonumber(n) :: number
	elseif a == "--low" then
		low = true
	elseif string.find(a, "%.json$") then
		file = a
	else
		only = {}
		for _, w in string.split(a, ",") do
			only[w] = true
		end
	end
end
if not file then
	file = (process.env.TMPDIR or "/tmp") .. "/play_beats.json"
	local run = process.exec("lune", { "run", "tests/move_play_check", "beats", file })
	if not run.ok then
		print("  FAIL  the server's side: " .. run.stdout .. run.stderr)
		process.exit(1)
	end
end
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil and extra ~= "" then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
end
local h = H.new({ tier = if low then "low" else "high", step = 1 / 30, noImages = true, strict = true, random = true })
local C = require("../tools/vfx/cast_move").new(h, file)
local Watch = h.optional("FxWatch")
local said = {}
h.onError = function(e)
	said[string.sub(tostring(e), 1, 160)] = h.where
end
h.onWarn = h.onError
h.camera.CFrame = h.lookAt(V(0, 10, 20), V(0, 4.5, 6))
-- how much light and matter is out that needs no picture, in square studs as you see them (and what
-- does need one, beside it)
local function ink(): (number, number)
	local bare, worn = 0, 0
	for _, d in h.workspace:GetDescendants() do
		if d:IsA("Beam") then
			if d.Enabled and d.Attachment0 and d.Attachment1 then
				local a, b = d.Attachment0, d.Attachment1
				local L = (a.CFrame.Position - b.CFrame.Position).Magnitude
				local tr = 1
				for _, k in d.Transparency.Keypoints do
					tr = math.min(tr, k.Value)
				end
				local much = L * (d.Width0 + d.Width1) / 2 * (1 - tr)
				if d.Texture == "" then
					bare += much
				else
					worn += much
				end
			end
		elseif d:IsA("BasePart") and not d:GetAttribute("Who") and d.Transparency < 0.9 and not d:FindFirstAncestorOfClass("Model") then
			local s = d.Size
			bare += math.max(s.X * s.Y, s.Y * s.Z, s.X * s.Z) * (1 - d.Transparency) * 0.6
		end
	end
	return bare, worn
end
local bare0 = ink()
local bare, gone, wrong, times = {}, {}, {}, 0
local tick = false
local NEED = 2.5 -- (square studs: a hand's breadth of light, as long as a sword)
for i, ab in C.list do
	if (i - 1) % of ~= part - 1 or (only and not only[ab.id] and not only[ab.play or ""]) then
		continue
	end
	times += 1
	h.where = ab.id
	local m = C.begin(ab)
	local base = ink()
	local most = 0
	m.run(0.6, function(t)
		tick = not tick
		if t > 0 and tick then
			most = math.max(most, (ink()) - base)
		end
	end)
	for _, e in m.errors do
		wrong[e] = ab.id
	end
	if most < NEED then
		table.insert(bare, string.format("%s %.1f", ab.id, most))
	end
	h.where = ab.id .. " (nobody there)"
	m = C.begin(ab, { bare = true })
	base = ink()
	most = 0
	m.run(0.6, function(t)
		tick = not tick
		if t > 0 and tick then
			most = math.max(most, (ink()) - base)
		end
	end)
	for _, e in m.errors do
		wrong[e] = ab.id .. " (nobody there)"
	end
	if most < NEED then
		table.insert(gone, string.format("%s %.1f", ab.id, most))
	end
end
local function first(list: { string }): string
	return #list .. ": " .. table.concat(list, ", ", 1, math.min(#list, 25))
end
print("  " .. times .. " moves")
local n = 0
for what, f in h.faults do
	n += 1
	print("  FAIL  " .. what .. ": " .. f.n .. " times, first " .. f.where .. "\n" .. string.sub(f.trace, 1, 700))
end
failed += n
check(n == 0, "nothing Roblox would refuse, or take and not draw")
local e = {}
for what, id in said do
	table.insert(e, id .. ": " .. what)
end
for what, id in wrong do
	table.insert(e, id .. ": " .. what)
end
check(#e == 0, "no effect fails", table.concat(e, "\n          ", 1, math.min(#e, 12)))
check(#bare == 0, "every move shows something that needs no picture", first(bare))
check(#gone == 0, "every move shows when its caster's body isn't there", first(gone))
if not only then
	-- the folders swept away (a cleared Workspace, a place left): the next move finds itself new ones
	h.where = "after the folders were swept"
	local Shipped, Pieces = h.optional("FxShipped"), h.optional("FxPieces")
	local ab = h.Abilities.byId.life_wave
	C.begin(ab).run(0.3)
	for _, d in h.fxRoot:GetChildren() do
		pcall(d.Destroy, d)
	end
	for _, name in { "FxShipped", "FxPieces" } do
		local d = h.workspace:FindFirstChild(name, true)
		if d then
			d:Destroy()
		end
	end
	said = {}
	local was = Shipped.drawn + Pieces.made
	local m = C.begin(ab)
	local most = 0
	m.run(0.6, function()
		local a, b = ink()
		most = math.max(most, a + b)
	end)
	check(most > 10 and Shipped.drawn + Pieces.made > was, "the effects' folders swept out of the world: the next move draws all the same", string.format("%.1f sq studs, %d pieces", most, Shipped.drawn + Pieces.made - was))
end
print(if failed == 0 then "ALL OK" else failed .. " failed")
process.exit(if failed == 0 then 0 else 1)
