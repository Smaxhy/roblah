--[[
	THE KITS' COVERAGE AUDIT (tools/blender/kit_audit_lib.luau does the counting):
		lune run tools/blender/kit_audit.luau                    print the report
		lune run tools/blender/kit_audit.luau -- out=<dir>       and write <dir>/kit_audit.json and .txt
		lune run tools/blender/kit_audit.luau -- fast            no places built (the city and dungeons)
	(a) every mesh the Blender scripts make, (b) every mesh packed in the place, (c) every role the
	game asks for (in its code, and on everything built here), (d) what's built of parts with no
	mesh of its own; then made-not-packed, packed-never-asked, asked-with-no-mesh.
]]

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Audit = require("./kit_audit_lib")

local outDir = nil
local fast = false
for _, a in process.args do
	local d = string.match(a, "^out=(.+)$")
	if d then
		outDir = d
	elseif a == "fast" then
		fast = true
	end
end

local t0 = os.clock()
local r = Audit.run({ built = true, world = not fast })
local lines = {}
local function say(fmt, ...)
	table.insert(lines, string.format(fmt, ...))
end
local function names(list: { string }, n: number?): string
	local out = {}
	for i = 1, math.min(#list, n or 400) do
		out[i] = list[i]
	end
	return table.concat(out, ", ") .. (if #list > (n or 400) then string.format(" (+%d more)", #list - (n or 400)) else "")
end
local count, keys = Audit.count, Audit.keys

say("THE KITS' COVERAGE (%s)", os.date("%Y-%m-%d"))
say("")
say("(a) MADE by the Blender scripts")
say("  character kit (kit.py, hair.py, garments.py -> out/kit.json): %d roles (%d named in kit.py's lists)", count(r.made.kit), count(r.made.kitScript))
local wroles = 0
for _, e in r.made.world do
	if e.pieces then
		wroles += 1
	end
end
say("  world kit (world_city.py, world_dungeon.py -> out/world.json): %d roles (%d with meshes of their own, the rest variants), %d meshes", count(r.made.world), wroles, count(r.made.worldMeshes))
say("")
say("(b) PACKED in the place (Hunter/KitPack)")
say("  kit %d meshes, %d triangles; world %d meshes, %d triangles; %d meshes, %d triangles in all; %.2f MB of Luau", count(r.packed.kit), r.tris.kit, count(r.packed.world), r.tris.world, count(r.packed.kit) + count(r.packed.world), r.tris.kit + r.tris.world, r.packed.luauBytes / 1e6)
say("")
say("(c) ASKED FOR by the game")
local kitStatic, kitBuilt, worldStatic, worldBuilt = 0, 0, 0, 0
for _, a in r.askedKit do
	if a.files then
		kitStatic += 1
	end
	if a.built then
		kitBuilt += 1
	end
end
for _, a in r.askedWorld do
	if a.files then
		worldStatic += 1
	end
	if a.built then
		worldBuilt += 1
	end
end
say("  kit roles: %d asked (%d named in code, %d on parts built here); declared in MeshLibrary.ROLES: %d", count(r.askedKit), kitStatic, kitBuilt, count(r.declaredKit))
say("  world roles: %d asked (%d named in code, %d on places built here); declared in WorldKit.ROLES: %d; %d world meshes laid by them", count(r.askedWorld), worldStatic, worldBuilt, count(r.declaredWorld), count(r.usedWorldMesh))
if r.built then
	local c = r.built.counts
	local places = 0
	for _ in c.places do
		places += 1
	end
	say("  built here: %d monster kinds, %d boss looks, %d weapons, %d outfits and haircuts, %d places", c.monsters, c.bosses, c.weapons, c.rigs, places)
end
say("")
say("(d) BUILT OF PARTS with no mesh of its own: a part with no role (balls left out: round already),")
say("    then the parts with only their shape's stand-in (a soft box, slab, strip, stud, rod)")
local function partList(t)
	local list = {}
	for k, n in t do
		table.insert(list, { k, n })
	end
	table.sort(list, function(a, b)
		if a[2] ~= b[2] then
			return a[2] > b[2]
		end
		return a[1] < b[1]
	end)
	return list
end
if r.built then
	for _, group in { "monsters", "bosses", "weapons", "rigs", "world" } do
		local list = partList(r.built.parts[group])
		local total = 0
		for _, e in list do
			total += e[2]
		end
		say("  %s, no mesh: %d kinds of part, %d parts", group, #list, total)
		local shown = {}
		for i = 1, math.min(#list, 60) do
			table.insert(shown, string.format("%s x%d", list[i][1], list[i][2]))
		end
		if #shown > 0 then
			say("    %s%s", table.concat(shown, "; "), if #list > 60 then string.format(" (+%d more)", #list - 60) else "")
		end
	end
	for _, group in { "monsters", "bosses", "weapons", "rigs" } do
		local list = partList(r.built.standin[group])
		local total = 0
		for _, e in list do
			total += e[2]
		end
		local shown = {}
		for i = 1, math.min(#list, 30) do
			table.insert(shown, string.format("%s x%d", list[i][1], list[i][2]))
		end
		say("  %s, a shape's stand-in only: %d kinds of part, %d parts: %s%s", group, #list, total, table.concat(shown, "; "), if #list > 30 then string.format(" (+%d more)", #list - 30) else "")
	end
end
if r.built and r.built.counts.covered then
	local roled, hid = 0, 0
	for _, n in r.built.counts.places do
		roled += n
	end
	for _, n in r.built.counts.covered do
		hid += n
	end
	say("  the places: %d parts with a world role, %d more drawn by the role round them (WorldCover)", roled, hid)
end
-- the parts built inside the live server (a broken street): read from its code (the shop shutters
-- are built above, rolled down round a Gate: "shutters")
for _, s in {
	{ "the broken street (Events: E.wreck)", "src/server/HunterLive/Events.luau", "function E.wreck(", "function E.clearWreck(" },
} do
	local parts = Audit.namedParts(s[2], s[3], s[4])
	local without, with = {}, {}
	for n, roled in parts do
		table.insert(if roled then with else without, n)
	end
	table.sort(without)
	table.sort(with)
	say("  %s: %d kinds of part, %d with a world role; without: %s", s[1], #without + #with, #with, names(without))
end
say("")
say("GAPS")
local g = r.gaps
say("  made, not packed: kit %d [%s]; world %d [%s]", #g.madeNotPacked.kit, names(g.madeNotPacked.kit), #g.madeNotPacked.world, names(g.madeNotPacked.world))
say("  packed, never asked for: kit %d [%s]; world %d [%s]", #g.packedUnused.kit, names(g.packedUnused.kit), #g.packedUnused.world, names(g.packedUnused.world))
say("  asked for, no mesh packed: kit %d [%s]; world %d [%s]", #g.askedNoMesh.kit, names(g.askedNoMesh.kit), #g.askedNoMesh.world, names(g.askedNoMesh.world))
say("  declared, no mesh packed: kit %d [%s]; world %d [%s]", #g.declaredNoMesh.kit, names(g.declaredNoMesh.kit), #g.declaredNoMesh.world, names(g.declaredNoMesh.world))
say("  set as a role, no kit has it: %d [%s]", #g.unknownNames, names(g.unknownNames))
say("")
say("(%.1f s)", os.clock() - t0)

local text = table.concat(lines, "\n")
print(text)
if outDir then
	if not fs.isDir(outDir) then
		fs.writeDir(outDir)
	end
	fs.writeFile(outDir .. "/kit_audit.txt", text .. "\n")
	local asked = { kit = {}, world = {} }
	for n, a in r.askedKit do
		asked.kit[n] = { files = if a.files then keys(a.files) else nil, built = a.built }
	end
	for n, a in r.askedWorld do
		asked.world[n] = { files = if a.files then keys(a.files) else nil, built = a.built }
	end
	fs.writeFile(outDir .. "/kit_audit.json", serde.encode("json", {
		made = { kit = keys(r.made.kit), world = keys(r.made.world), worldMeshes = keys(r.made.worldMeshes) },
		packed = r.packed, asked = asked, gaps = r.gaps, tris = r.tris,
		parts = if r.built then r.built.parts else nil, standin = if r.built then r.built.standin else nil, counts = if r.built then r.built.counts else nil,
	}, true))
	print("wrote " .. outDir .. "/kit_audit.txt and kit_audit.json")
end
