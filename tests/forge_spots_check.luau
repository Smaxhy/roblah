--[[
	EVERY PLACE THAT IS A FORGE, ON THE LIVE SERVER (server/HunterForge.forgeAt).
		lune run tests/forge_spots_check
	At each one the Forge screen says you are at a forge, and a real step (a star on a weapon) is
	done; a few steps away from any of them it is refused, with the way to one. The places: the
	weaponsmith on Market Street, every city's forge stall, the bench in your home (every size), the
	anvil in your apartment, a workshop of your own (from anywhere), a travelling smith's scroll.
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local WorkRig = require("./work_rig")
local finished = false

WorkRig.run("forge_spots_check", { hunters = { { "Hana", 501, 4, "fighter" } } }, function(t)
	local check = t.check
	local S = t.S
	local V3 = t.Vector3
	local hana = t.who[1]
	local Forge = t.h.require(t.h.sharedRoot.Hunter.Forge)
	local life = hana.life
	t.walk(hana)
	local function ready()
		t.wait(0.6) -- (the server takes so many requests a second)
		life.money = 1000000
		life.stash = {}
		life.gear.weapon = "w_crystal_longsword_1"
		life.mats = nil
		Forge.mats(life).crystals = 9000
		for g = 1, 6 do
			life.mats.cores[g] = 50
		end
	end
	local function works(where: string, at: string)
		ready()
		local v = hana.call("fgOpen", {})
		check(v and v.forge and v.forge.at == at and v.forge.away == nil, where .. ": the Forge knows you are at a forge", v and v.forge and (v.forge.at or v.forge.away))
		local r = hana.call("fgForge", { gear = "w_crystal_longsword_1" })
		check(r and r.ok and life.gear.weapon == "w_crystal_longsword_2", where .. ": a star goes on", r and r.error)
	end
	local far = V3.new(620, 4, -20)
	local function away(where: string)
		ready()
		t.put(hana.p, far)
		local r = hana.call("fgForge", { gear = "w_crystal_longsword_1" })
		check(r and r.ok == false and string.find(tostring(r.error), "forge", 1, true) ~= nil and life.gear.weapon == "w_crystal_longsword_1", where, r and r.error)
	end

	print("1. the city's forges")
	away("away from every forge a step is refused, and says where to go")
	local n = 0
	for _, name in { "ForgeStall", "BranchForge" } do
		for i, stall in t.named(name) do
			local counter = stall:FindFirstChild("Counter")
			if counter then
				n += 1
				t.put(hana.p, counter.CFrame.Position + V3.new(0, 0, 5))
				works(name .. " " .. i, "city")
			end
		end
	end
	check(n >= 2, "the market's smithy and other cities' stalls", n)

	print("2. your home, at every size")
	local homes = S.HunterLive.homes
	for _, id in S.Content.homes.order do
		life.home = { id = id }
		local ok, why = homes.enter(hana.p)
		check(ok, id .. ": you go in", why)
		local have = homes.inside[hana.p]
		if have then
			t.put(hana.p, have.at + have.plan.bench + V3.new(4, 3, 0))
			works(id .. "'s forge bench", "home")
			homes.leave(hana.p)
		end
	end
	away("and out on the street it is refused again")
	life.home = nil

	print("3. your apartment, your workshop, a smith's scroll")
	life.flags.homeTier = 2
	local real = S.atPrivateForge
	check(type(real) == "function", "the apartment's anvil is asked")
	S.atPrivateForge = function()
		return true
	end
	works("the apartment's anvil", "home")
	S.atPrivateForge = real
	life.estate = { owned = { workshop = { tier = 1 } }, relics = {} }
	t.put(hana.p, far)
	works("a workshop of your own", "own")
	life.estate.owned.workshop.shut = true
	away("a workshop that is shut this year is no forge")
	life.estate = { owned = {}, relics = {}, smithUntil = os.time() + 300 }
	t.put(hana.p, far)
	works("a travelling smith's scroll", "own")
	finished = true
end)
-- (a check that stopped half way must not read as a pass)
if not finished then
	print("forge_spots_check: DID NOT FINISH")
	process.exit(1)
end
