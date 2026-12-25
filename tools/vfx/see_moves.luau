--[[
	WHAT A PLAYER SEES OF EVERY MOVE: each move cast from the normal fight camera (14 studs behind, 7
	up), with the beats the server really sends for its play, on a device without our own pictures and
	meshes (the state the owner plays in), written a move a line for tools/vfx/see_moves.py, which
	measures how much of the screen it changes on a dark floor and on a pale one, for how long, and
	what of it lies behind the caster or under the floor.
		lune run tests/move_play_check beats FILE
		lune run tools/vfx/see_moves.luau FILE [part/of] [class,class | id,id] [--low] [--mesh] | python3 tools/vfx/see_moves.py OUT.json
	(--look=ID,ID: the same lines, with every scene kept, for see_moves.py --sheet)
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local stdio = require("@lune/stdio")
local H = require("./fx_harness")
local V = roblox.Vector3.new
local a = process.args
local file, part, of, only, low, root, mesh = a[1], 1, 1, nil, false, nil, false
for i = 2, #a do
	local p, n = string.match(a[i], "^(%d+)/(%d+)$")
	if p then
		part, of = tonumber(p) :: number, tonumber(n) :: number
	elseif a[i] == "--low" then
		low = true
	elseif a[i] == "--mesh" then
		mesh = true -- (a device that may build our own shapes)
	elseif string.sub(a[i], 1, 7) == "--root=" then
		root = string.sub(a[i], 8)
	else
		only = {}
		for _, w in string.split(a[i], ",") do
			only[w] = true
		end
	end
end
local h = H.new({ tier = if low then "low" else "high", step = 1 / 30, root = root, noImages = not mesh })
if mesh then
	h.GemMesh.start()
	h.advance(h.now() + 4)
	assert(h.GemMesh.ready(), "our own shapes were not built")
end
local warned = {}
h.onWarn = function(t)
	table.insert(warned, string.sub(t, 1, 200))
end
local C = require("./cast_move").new(h, file)
h.capture = true
-- (the moments after the server's answer; -1 is the end of the wind-up)
local AT = { 0.05, 0.12, 0.2, 0.3, 0.42, 0.6, 0.9 }
local EYE, LOOK = V(0, 10, 20), V(0, 4.5, 6)
for i, ab in C.list do
	if (i - 1) % of ~= part - 1 then
		continue
	end
	local class = C.classOf(ab)
	if only and not only[class] and not only[ab.id] then
		continue
	end
	table.clear(warned)
	h.camera.CFrame = h.lookAt(EYE, LOOK)
	local m = C.begin(ab)
	table.clear(warned)
	local scenes = {}
	local function shoot(t: number)
		local d = h.dump("")
		d.frame, d.counts, d.lights, d.tag, d.gems = nil, nil, nil, nil, nil
		d.at = t
		table.insert(scenes, d)
	end
	h.advance(m.cast * 0.85)
	shoot(-1)
	for _, t in AT do
		m.run(t)
		shoot(t)
	end
	stdio.write(serde.encode("json", {
		id = ab.id, name = ab.name, class = class, tier = ab.tier, rank = ab.rank, slot = ab.slot, shape = ab.shape, play = ab.play, form = ab.form, element = ab.element, kind = ab.kind,
		cast = m.own, cooldown = ab.cooldown, beats = m.beats, errors = m.errors, warned = table.clone(warned), scenes = scenes, bursts = h.bursts,
	}) .. "\n")
end
