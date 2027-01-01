--[[
	THE BODIES OF THE DUNGEON BENEATH (Hunter/SystemKin, SystemPack, SystemSolids; client/Beneath/Anim), without a game:
	  1. all seven are there: a model with every joint the others count on, its stand-in shapes, no more triangles than it may
	  2. THE SYSTEM's three looks: each shows its own pieces and hides the others', on the blocks, meshes and stand-ins
	  3. Anim.at, every act of every body, all the way through: no joint torn off, no foot under the floor, nothing NaN,
	     and it starts and ends where it stands
	  4. the same through client/MonsterAnim, as in the game, at 20, 60 and 144 pictures a second: the same pose at the blow,
	     back to standing after it
		lune run tests/system_bodies_check [only=the_system]
]]
local process = require("@lune/process")
local World = require("./system_world")
local Anim, Kit, CF, V3 = World.Anim, World.Kit, World.CF, World.V3
local shared = World.shared
local Monsters = World.Loader.require(shared.Hunter.Monsters)
local MonsterAnim = World.Loader.require(World.client.MonsterAnim)
local Solids = World.Loader.require(shared.Hunter.MonsterSolids)
local Stand = require("./boss_stand").new({ Loader = World.Loader, shared = shared, roblox = World.roblox })
local Attacks = World.Loader.require(shared.Beneath.Attacks)
pcall(MonsterAnim.noFx, true)

local only = nil
for _, a in process.args do
	only = string.match(a, "^only=(.+)$") or only
end
local bad, good = 0, 0
local function ok(cond: any, what: string)
	if cond then
		good += 1
	else
		bad += 1
		print("  FAIL  " .. what)
	end
end
local ALL = { "the_system", "sys_sentinel", "sys_judicator", "sys_hollow", "sys_architect", "sys_vigil", "sys_shard" }
local WHO = if only then string.split(only, ",") else ALL
local TALL = { the_system = 32, sys_sentinel = 19, sys_judicator = 17, sys_hollow = 13, sys_architect = 16, sys_vigil = 8, sys_shard = 4.4 }
local MOST = { the_system = 14000, sys_sentinel = 10500, sys_judicator = 10500, sys_hollow = 10500, sys_architect = 10500, sys_vigil = 7500, sys_shard = 7500 }
local MAN = { "Body", "Torso", "Chest", "Head", "ArmR", "ForeR", "HandR", "ArmL", "ForeL", "HandL" }
local LEGS = { "LegR", "ShinR", "FootR", "LegL", "ShinL", "FootL" }
local FINGERS = { "IndexR", "IndexR2", "MiddleR", "MiddleR2", "RestR", "RestR2", "ThumbR", "IndexL", "IndexL2", "MiddleL", "MiddleL2", "RestL", "RestL2", "ThumbL" }
local JOINTS = {
	the_system = { MAN, LEGS, FINGERS, { "Gaze", "Halo", "Ring1", "Ring2", "Ring3", "Ring4", "Mantle", "Drape", "Drape2", "StoleR", "StoleL", "PlShR", "PlShL", "PlChR", "PlChL", "PlFoR", "PlFoL", "PlThR", "PlThL", "PlSnR", "PlSnL", "PlBack", "PlHead", "SplitR", "SplitL", "Core", "CoreRing", "Loose1", "Loose2", "Loose3", "Loose4", "Loose5", "Loose6", "Loose7", "Loose8" } },
	sys_sentinel = { MAN, LEGS, { "Weapon", "PlShR", "PlShL" } },
	sys_judicator = { MAN, FINGERS, { "RobeF", "RobeB", "RobeR", "RobeL", "FrameHead", "FrameHead2", "FrameR", "FrameL" } },
	sys_hollow = { MAN, LEGS, { "Weapon", "WeaponL", "ClothB", "ClothF", "ClothR", "ClothL" } },
	sys_architect = { MAN, LEGS, { "ArmR2", "ForeR2", "HandR2", "ArmL2", "ForeL2", "HandL2", "Crown", "Block1", "Block2", "Block3", "Block4", "Block5", "Block6", "Plumb1", "Plumb2", "Plumb3", "Weapon", "WeaponL" } },
	sys_vigil = { MAN, LEGS, { "Weapon" } },
	sys_shard = { { "Body", "Iris", "Arc", "LidU", "LidD", "Bit1", "Bit2", "Bit3", "Bit4", "Bit5" } },
}
local POINTS = { the_system = { "Eyes", "Palm", "PalmL", "Pinch", "Heart" }, sys_sentinel = { "Eyes", "Tip", "Grip2", "Edge" }, sys_judicator = { "Eyes" }, sys_hollow = { "Eyes", "Tip", "TipL" }, sys_architect = { "Eyes", "Tip", "TipL" }, sys_vigil = { "Eyes", "Tip" }, sys_shard = { "Eyes" } }

-- ══ 1 ══
for _, id in WHO do
	local d = Kit.design(id)
	ok(d, id .. ": it has a model")
	local have = {}
	for _, j in d.joints do
		have[j.name] = true
	end
	for _, set in JOINTS[id] do
		for _, name in set do
			ok(have[name], id .. ": the joint " .. name)
		end
	end
	for _, name in POINTS[id] do
		ok(d.points[name], id .. ": the point " .. name)
	end
	local B = Anim.body(id)
	local hi = -math.huge
	for _, b in d.blocks do
		if b.phase == 0 and (string.match(d.joints[b.joint].name, "^Head") or string.match(d.joints[b.joint].name, "^Lid")) then
			hi = math.max(hi, (b.cf.Position.Y + b.size.Y / 2) * B.s)
		end
	end
	ok(math.abs(hi - TALL[id]) < TALL[id] * 0.16, string.format("%s: %.1f studs to the top of its head, %d asked for", id, hi, TALL[id]))
	-- (what is there at once, in each look)
	for _, look in if id == "the_system" then { "calm", "combat", "broken" } else { "calm" } do
		local n, parts = 0, 0
		for _, g in Kit.groups(id) do
			if Kit.shows(g.phase, look) then
				n += g.nt
				parts += 1
			end
		end
		ok(parts <= (if id == "the_system" then 110 else 60), string.format("%s, %s: %d meshes", id, look, parts))
		ok(n <= MOST[id] and n > 300, string.format("%s, %s: %d triangles, %d at most", id, look, n, MOST[id]))
		print(string.format("  %-14s %-7s %6d triangles in %d meshes", id, look, n, parts))
	end
	local set = Solids.of(id)
	ok(set and #set.list >= 20, id .. ": its stand-in shapes")
	-- (the box it is hit in is its body: no less than three quarters of its trunk and head are in it)
	local hit = Stand.hit(Monsters.build(id))
	ok(hit.holds > 0.74, string.format("%s: the box it is hit in holds %.0f%% of it", id, hit.holds * 100))
end

-- ══ 2 ══
if table.find(WHO, "the_system") then
	local function shown(look: string?): { [string]: boolean }
		local out = {}
		local d = Kit.design("the_system")
		for _, m in d.meshes do
			if Kit.shows(m.phase, look) then
				out[d.joints[m.joint].name] = true
			end
		end
		return out
	end
	local calm, combat, broken = shown("calm"), shown("combat"), shown("broken")
	for _, name in { "Mantle", "Drape", "Drape2", "StoleR" } do
		ok(calm[name] and not combat[name] and not broken[name], "only calm wears its " .. name)
	end
	for _, name in { "PlShR", "PlChL", "PlFoR", "PlThR", "PlSnL", "PlBack", "PlHead" } do
		ok(combat[name] and not calm[name] and not broken[name], "only in combat has it " .. name)
	end
	for _, name in { "SplitR", "SplitL", "Core", "CoreRing", "Loose1", "Loose8" } do
		ok(broken[name] and not calm[name] and not combat[name], "only broken shows " .. name)
	end
	for _, name in { "Body", "Torso", "Head", "ArmR", "ForeL", "ShinR", "Ring1a", "Ring4c", "Gaze", "HandR" } do
		ok(calm[name] and combat[name] and broken[name], "it always has its " .. name)
	end
	local both = shown("calm combat")
	ok(both.Mantle and both.PlShR, "one look into the next: both are there")
	ok(shown(nil).Mantle and not shown(nil).PlShR, "nothing said: calm")
	local model = Monsters.build("the_system")
	ok(Kit.hurtNow(model) == false, "no look: as every other monster")
	model:SetAttribute("SysForm", "broken")
	ok(Kit.hurtNow(model) == "broken", "its look is SysForm")
	model:SetAttribute("SysLook", "calm combat")
	ok(Kit.hurtNow(model) == "calm combat", "and SysLook goes over it")
end

-- ══ 3 ══
local function wrong(cf: any): boolean
	for _, x in { cf:GetComponents() } do
		if x ~= x or math.abs(x) > 1e4 then
			return true
		end
	end
	return false
end
-- (what may leave its joint: it flies)
local FREE = { Ring = true, Halo = true, Pl = true, Loose = true, Bit = true, Block = true, Crown = true, Core = true, Split = true, Body = true, Frame = true, Gaze = true, Iris = true, Arc = true, CoreRing = true }
local function free(name: string): boolean
	return FREE[string.match(name, "^%a%l*") or ""] or string.match(name, "^Pl%u") ~= nil or string.match(name, "^CoreRing") ~= nil
end
local function actsOf(id: string): { string }
	local out = {}
	for _, set in { "all", id } do
		for a in Anim.ACTS[set] or {} do
			table.insert(out, a)
		end
	end
	table.sort(out)
	return out
end
local count = 0
for _, id in WHO do
	local B = Anim.body(id)
	for _, name in actsOf(id) do
		local a = Anim.act(id, name)
		local torn, under, nan, jump, deep = nil, nil, nil, nil, nil
		local into = 0 -- (how deep its weapon goes into the floor, where it is meant to)
		for _, key in a.keys do
			into = math.max(into, key[2].deep and key[2].deep[1] or 0)
		end
		local last = nil
		local n = math.max(30, math.ceil(a.total * 60))
		for i = 0, n do
			local k = i / n
			local P = Anim.at(id, name, k, { t = 5 + k * a.total, form = "combat", aim = V3.new(-8, 3, -40), look = V3.new(-8, 3, -40) })
			local C = Anim.sample(id, a, k * a.total)
			local loose = (C.apart and C.apart[1] or 0) > 0 or (C.crumble and C.crumble[1] or 0) > 0
			local W = World.frames(id, P)
			for j, cf in P do
				if wrong(cf) then
					nan = nan or j .. " at " .. k
				end
				if not loose and not free(j) and cf.Position.Magnitude > 0.02 then
					torn = torn or j .. " at " .. k
				end
			end
			local hang = C.hang and C.hang[1] or 0
			if not loose and hang < 0.05 and not a.sinks then
				for _, s in { "R", "L" } do
					if B.at["Foot" .. s] then
						-- (its toes and its heel are on the floor or over it, and its knee)
						local w = W["Foot" .. s]
						for _, z in B.sole[s] do
							local y = (w * V3.new(0, -B.at["Foot" .. s].Y, z)).Y / B.u
							if y < -0.35 then
								under = under or string.format("Foot%s at %.2f: %.2f", s, k, y)
							end
						end
						if W["Hand" .. s].Position.Y / B.u < 0.1 then
							under = under or string.format("Hand%s at %.2f", s, k)
						end
						if W["Shin" .. s].Position.Y / B.u < 0.6 then
							under = under or string.format("Shin%s at %.2f", s, k)
						end
					end
				end
				for tool, all in B.far do
					for _, q in all do
						local y = (W[tool] * q).Y / B.u
						if y < -into - 0.6 then
							deep = deep or string.format("%s %.2f at %.2f", tool, y, k)
						end
					end
				end
			end
			-- (no joint jumps from one picture to the next: what a 60th of a second can do)
			if last and not loose then
				for j, w in W do
					local far = (w.Position - last[j].Position).Magnitude / B.u
					if far > 13 and far * B.u > 3.2 and not string.match(j, "^Ring") and not string.match(j, "^Bit") then
						jump = jump or string.format("%s %.1f studs at %.2f", j, far, k)
					end
				end
			end
			last = W
			count += 1
		end
		ok(not nan, id .. " " .. name .. ": a joint that is nowhere, " .. tostring(nan))
		ok(not torn, id .. " " .. name .. ": a joint torn off, " .. tostring(torn))
		ok(not under, id .. " " .. name .. ": a foot in the floor, " .. tostring(under))
		ok(not deep, id .. " " .. name .. ": its weapon in the floor, " .. tostring(deep))
		ok(not jump, id .. " " .. name .. ": it jumps, " .. tostring(jump))
		if not a.stay and not a.loop then
			local P, Q = Anim.at(id, name, 1, { t = 9 }), Anim.at(id, "idle", 0, { t = 9 })
			local off = 0
			for j, cf in P do
				if Q[j] then
					off = math.max(off, (cf.LookVector - Q[j].LookVector).Magnitude + (cf.Position - Q[j].Position).Magnitude / 10)
				end
			end
			ok(off < 0.08, string.format("%s %s: it ends where it stands (%.3f)", id, name, off))
		end
	end
end
print(string.format("  every act of every body: %d poses looked at", count))
-- (every id the server may say is an act of that body)
local BODY = { system = "the_system", sentinel = "sys_sentinel", judicator = "sys_judicator", hollow = "sys_hollow", architect = "sys_architect" }
for _, a in Attacks.list do
	local id = BODY[a.who]
	if id and a.id ~= "fail_slabs" then
		ok(Anim.IDS[a.id] and (Anim.ACTS[id][Anim.IDS[a.id]] or Anim.ACTS.all[Anim.IDS[a.id]]), a.id .. ": " .. id .. " has an act for it")
	end
end
ok(Anim.act("the_system", "something_new").id == "slam_both", "an id nobody knows: its plain blow")

-- ══ 4 ══
local function play(id: string, fps: number, actId: string?, wind: number, secs: number, see: (any, number) -> ())
	local model = Monsters.build(id)
	model:SetAttribute("Staged", nil)
	local r = MonsterAnim.rig(model)
	r.phase, r.seed = 1, 7
	ok(r.show and r.show.own, id .. ": its joints are this file's")
	local t, impact = 50, 52 + wind
	World.clock = t
	local said = false
	local all = math.floor((2 + wind + secs) * fps)
	for i = 0, all do
		t = 50 + i / fps
		World.clock = t
		if actId and not said and t >= 52 - 1e-6 then
			said = true
			model:SetAttribute("SysImpact", impact)
			model:SetAttribute("SysWind", wind)
			model:SetAttribute("SysAct", actId)
		end
		MonsterAnim.animate(r, 1 / fps, t)
		see(r, t - impact)
	end
	return r
end
for _, id in WHO do
	local acts = {}
	for act_, a in Anim.ACTS[id] do
		if not a.loop then
			table.insert(acts, act_)
		end
	end
	table.sort(acts)
	for _, actId in acts do
		local at = {}
		for _, fps in { 20, 60, 144 } do
			local a = Anim.act(id, actId)
			local hit, nan = nil, false
			local best = math.huge
			play(id, fps, actId, 1.2, a.total - a.hit + 0.9, function(r, after)
				if math.abs(after) < best then
					best = math.abs(after)
					hit = {}
					for j, m in r.joints do
						hit[j] = m.Transform
					end
				end
				for _, m in r.joints do
					nan = nan or wrong(m.Transform)
				end
			end)
			ok(not nan, string.format("%s %s at %d: nothing lost", id, actId, fps))
			at[fps] = hit
		end
		local off, which = 0, ""
		for j, cf in at[144] do
			if not string.match(j, "^Ring") and not string.match(j, "^Frame") and not string.match(j, "^Drape") and not string.match(j, "^Halo") then
				for _, fps in { 20, 60 } do
					local e = (cf.LookVector - at[fps][j].LookVector).Magnitude
					if e > off then
						off, which = e, j .. " at " .. fps
					end
				end
			end
		end
		ok(off < 0.5, string.format("%s %s: the same blow at every frame rate (%.2f, %s)", id, actId, off, which))
	end
end

-- ══ 5 ══ it turns to stone: nothing in it glows any more, and all of it does again when it gets up
for _, id in WHO do
	local function lit(model: any): number
		local n = 0
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and p.Material == World.roblox.Enum.Material.Neon then
				n += 1
			end
		end
		return n
	end
	local before = lit(Monsters.build(id))
	local r = play(id, 30, "fall", 0.9, 3, function() end)
	ok((before > 0 or id ~= "the_system") and lit(r.model) == 0, string.format("%s: dead, nothing of it glows (%d, %d)", id, before, lit(r.model)))
	r.model:SetAttribute("SysAct", "rise")
	for i = 1, 20 do
		World.clock += 1 / 30
		MonsterAnim.animate(r, 1 / 30, World.clock)
	end
	ok(lit(r.model) == before, string.format("%s: up again, it glows as it did (%d, %d)", id, before, lit(r.model)))
end

print(string.format("%d checks, %d failed", good + bad, bad))
if bad > 0 then
	process.exit(1)
end
