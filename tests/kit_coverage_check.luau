--[[
	EVERY BLENDER MESH IS IN THE GAME, AND EVERY ROLE THE GAME ASKS FOR HAS ONE
	(tools/blender/kit_audit_lib does the counting; tools/blender/kit_audit.luau prints it all):
		lune run tests/kit_coverage_check
	  1. made and packed: every mesh the Blender scripts make (kit.py, hair.py, garments.py; the
	     world's scripts) is in Hunter/KitPack, and every role MeshLibrary.ROLES and WorldKit.ROLES
	     declare has its mesh there
	  2. asked for and packed: every role the game's code names, or gives a part of anything built
	     here (every monster kind, boss look, weapon, outfit and haircut; the city, every dungeon
	     kind, the Double Dungeon), has a packed mesh, outside Audit.ALLOW_ASKED (each says why);
	     no part is set to a role no kit has
	  3. packed and asked for: every packed mesh is asked for by something (outside
	     Audit.ALLOW_UNUSED), so none rides to every client for nothing
	  4. the newer things wear their own: the four newer families' meshes (a mushroom's cap and
	     gills, a wasp's wings, sting and banded abdomen, a tortoise's shell, a gremlin's ears and
	     teeth), the dwarves' braids, the elves' heads; every monster kind's visible parts have a
	     mesh (a few small glowing or round details aside, listed below); a boss's add-ons carry
	     their role with no kit on the server (each client dresses them from its own); the Double
	     Dungeon's props and the shutters a Gate crisis pulls down carry their world roles
]]

local process = require("@lune/process")
local Audit = require("../tools/blender/kit_audit_lib")

local failures = 0
local function check(ok, msg, detail)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail and detail ~= "" then "\n        " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end
local function list(t, n)
	local out = {}
	for i = 1, math.min(#t, n or 12) do
		out[i] = tostring(t[i])
	end
	return table.concat(out, ", ") .. (if #t > (n or 12) then string.format(" (+%d more)", #t - (n or 12)) else "")
end
local count, keys = Audit.count, Audit.keys

local t0 = os.clock()
local r = Audit.run({ built = true, world = true })
local g = r.gaps
print(string.format("(the audit: %d kit and %d world meshes packed, %d and %d triangles; %.1f s)", count(r.packed.kit), count(r.packed.world), r.tris.kit, r.tris.world, os.clock() - t0))

print("1. made and packed")
check(#g.madeNotPacked.kit == 0, string.format("every character-kit mesh the Blender scripts make is packed (%d made)", count(r.made.kit)), list(g.madeNotPacked.kit))
check(#g.madeNotPacked.world == 0, string.format("every world-kit mesh the Blender scripts make is packed (%d made)", count(r.made.worldMeshes)), list(g.madeNotPacked.world))
check(#g.declaredNoMesh.kit == 0, string.format("every role MeshLibrary.ROLES declares has its mesh packed (%d)", count(r.declaredKit)), list(g.declaredNoMesh.kit))
check(#g.declaredNoMesh.world == 0, string.format("every role WorldKit.ROLES declares has its meshes packed (%d)", count(r.declaredWorld)), list(g.declaredNoMesh.world))

print("2. asked for, and packed")
check(#g.askedNoMesh.kit == 0, string.format("every kit role the game asks for has a packed mesh (%d asked)", count(r.askedKit)), list(g.askedNoMesh.kit))
check(#g.askedNoMesh.world == 0, string.format("every world role the game asks for has its packed meshes (%d asked)", count(r.askedWorld)), list(g.askedNoMesh.world))
check(#g.unknownNames == 0, "no part is set to a role no kit has", list(g.unknownNames))
-- (an allowance that's no longer needed goes: each must still be asked for, with no mesh)
local stale = {}
for n in Audit.ALLOW_ASKED do
	local asked = r.askedKit[n] or r.askedWorld[n] or r.unknown[n] ~= nil or (r.static.unknown and r.static.unknown[n] ~= nil)
	if not asked or r.packed.kit[n] or r.packed.world[n] then
		table.insert(stale, n)
	end
end
for n in Audit.ALLOW_UNUSED do
	if r.askedKit[n] or r.usedWorldMesh[n] or not (r.packed.kit[n] or r.packed.world[n]) then
		table.insert(stale, n)
	end
end
table.sort(stale)
check(#stale == 0, string.format("each allowance still stands (%d asked with no mesh, %d packed and unasked)", count(Audit.ALLOW_ASKED), count(Audit.ALLOW_UNUSED)), list(stale))

print("3. packed, and asked for")
check(#g.packedUnused.kit == 0, "every packed kit mesh is asked for by something", list(g.packedUnused.kit))
check(#g.packedUnused.world == 0, "every packed world mesh is laid by a role something asks for", list(g.packedUnused.world))

print("4. the newer things wear their own")
local b = r.built
local function builtKit(names: { string }): { string }
	local missing = {}
	for _, n in names do
		if not (b.kit[n] and b.kit[n] > 0) then
			table.insert(missing, n)
		end
	end
	return missing
end
for _, fam in {
	{ "sporefolk (mushroom folk)", { "cap_fungal", "gills_fungal" } },
	{ "wasps", { "wing_wasp_r", "wing_wasp_l", "sting_wasp", "abdomen_wasp" } },
	{ "shellbacks (tortoises)", { "shell_tortoise" } },
	{ "gremlins", { "ear_gremlin_r", "ear_gremlin_l", "teeth_gremlin" } },
	{ "dwarves", { "braid_dwarf", "beard" } },
	-- (a head whose mesh carries its ears, horns or mane: drawn over the parts, kit or none on the server)
	{ "elves", { "head_elf" } },
	{ "demons and lycans", { "head_demon", "head_beast_maned" } },
} do
	local missing = builtKit(fam[2])
	check(#missing == 0, string.format("the %s wear their own meshes (%s)", fam[1], table.concat(fam[2], ", ")), "none built: " .. list(missing))
end
-- every monster kind: each visible part wears a mesh. Left as parts on purpose (each is small):
local MONSTER_PARTS_OK = {
	-- a golem's and a construct's eye: a glowing slit of light (Neon), drawn as itself
	["golems · Eye"] = true, ["constructs · Eye"] = true,
	-- round fittings (cylinders: round already, like the balls the audit leaves out): a centaur's
	-- shield boss, a beetle's and a wasp's spray nozzle
	["centaurs · Guard"] = true, ["beetles · Nozzle"] = true, ["wasps · Nozzle"] = true,
	-- a foldwing's paper folds (Hunter/MonsterKinBodies): wedges on purpose, folded paper's sharp creases
	["foldwings · Fold (wedge)"] = true, ["foldwings · FoldUnder (wedge)"] = true, ["foldwings · PaperHead (wedge)"] = true,
	["foldwings · PaperTail (wedge)"] = true, ["foldwings · WingFold (wedge)"] = true, ["foldwings · Cranelet (wedge)"] = true,
}
local plain = {}
for k, n in b.parts.monsters do
	if not MONSTER_PARTS_OK[k] then
		table.insert(plain, string.format("%s x%d", k, n))
	end
end
table.sort(plain)
local fams = keys(b.byFamily)
check(b.counts.monsters >= 250 and #plain == 0, string.format("every monster kind's visible parts wear a kit mesh (%d kinds of %d families)", b.counts.monsters, #fams), list(plain))
for _, fam in { "sporefolk", "wasps", "shellbacks", "gremlins", "forest_elves", "dark_elves", "ice_elves", "dwarves" } do
	check((b.byFamily[fam] or 0) > 0, string.format("the %s are built (%d kinds)", fam, b.byFamily[fam] or 0))
end

-- a boss's add-ons: their role set on the server with no kit there, so each client dresses them
do
	local B = Audit.boot()
	local Loader = require("./loader")
	local H = B.shared.Hunter
	local Monsters = Loader.require(H.Monsters)
	local BossLooks = Loader.require(H.BossLooks)
	local seen, kitOnly, roles = 0, 0, {}
	for _, id in BossLooks.ids() do
		local info = BossLooks.info(id)
		local ok, m = pcall(function()
			local model = Monsters.build(info and info.kind or "warlord")
			BossLooks.apply(model, id, { rank = info and info.rank or 4 })
			return model
		end)
		if ok and m then
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") and p:GetAttribute("BossPiece") then
					local role = p:GetAttribute("MeshRole")
					if type(role) == "string" then
						seen += 1
						roles[role] = (roles[role] or 0) + 1
						if p:GetAttribute("KitOnly") then
							kitOnly += 1
						end
					end
				end
			end
			m:Destroy()
		end
	end
	local want = { "helm_great", "hat_pointed", "ring_x", "cap_fungal", "spike", "horn_ram" }
	local missing = {}
	for _, n in want do
		if not roles[n] then
			table.insert(missing, n)
		end
	end
	local wings = (roles.wing_feather_r or 0) + (roles.wing_r or 0) + (roles.wing_ragged_r or 0) + (roles.wing_insect_r or 0)
	check(#missing == 0 and wings > 0 and kitOnly > 0, string.format("a boss's add-ons carry their mesh's role from the server, kit or none (%d pieces, %d roles, %d drawn only by the kit, %d wings)", seen, count(roles), kitOnly, wings), "none: " .. list(missing))
end

-- the Double Dungeon's props and the Gate crisis's shutters: their world roles, on what's built
local placesMissing = {}
for _, n in { "lamp_bowl", "sign_moon", "sign_star", "sign_sun", "bell_great", "obelisk", "ring_seal", "stair_tread", "lantern_cage", "candle_ring", "shutter_roll" } do
	if not (b.world[n] and b.world[n] > 0) then
		table.insert(placesMissing, n)
	end
end
check(#placesMissing == 0, "the Double Dungeon's lamps, bell, watchers' obelisks, seals and long stair, and the shutters a Gate crisis pulls down, carry their world roles", "none built: " .. list(placesMissing))
-- (a broken street is built by the live server: tests/events_check builds one and checks its pieces)
local streetMissing = {}
for _, n in { "rubble_chunk", "scorch_mark", "lamp_stump", "lamp_fallen", "lamp_head", "car_wreck", "wheel", "cordon_post", "tape_barrier" } do
	if not (r.static.world[n] and string.find(table.concat(keys(r.static.world[n]), " "), "Events", 1, true)) then
		table.insert(streetMissing, n)
	end
end
check(#streetMissing == 0, "a broken street's rubble, scorch marks, broken lamps, wrecked cars and tape ask for their world roles (server/HunterLive/Events)", "not in Events: " .. list(streetMissing))

print(if failures == 0 then "\nall kit coverage checks passed" else string.format("\n%d kit coverage check(s) FAILED", failures))
process.exit(if failures == 0 then 0 else 1)
