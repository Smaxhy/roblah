--[[
	THE CREATOR'S MANDATORY SPINS (BitLeveling), on the real server with a player:
	server/Surnames.luau (familySpin, familyPick), server/Progress.luau (talentSpin) and
	startLife (server/init.luau), as the creator's FAMILY and TALENT steps use them
	(client/UI/BirthSteps.luau).
		lune run tests/creator_spins_check
	  1. hello says where the creator stands: no family spin yet, the talent not spun
	  2. BE BORN with spins = true is refused, and nothing changes, until the family name AND
	     the talent are spun (it says which: need = "family", then "talent")
	  3. a family spin uses one earned roll; its reel and its name are the country's
	  4. with no rolls left, the first spin of this birth is free (no pity counted), a second is
	     refused; a new birth (and every country) has its free spin again, so a life is never stuck
	  5. the talent spin shows the talent already dealt (it doesn't reroll it) and the rerolls
	     keep their rules (free ones count down)
	  6. the life is born with the family name it landed on; with an old name in that country,
	     familyPick carries the old one instead; the spins are used up by the birth
	  7. an old client (no spins, no place) still starts a life, and old saves load
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local Harness = require("./harness")
local vtask = Harness.task

local DEVICE = { name = "pc", width = 1440, height = 900, inset = 58, touch = false, keyboard = true, mouse = true }
local h = Harness.boot(DEVICE, { seed = 31 })

local failures = 0
local function check(ok: any, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
	end
end
local function wait(seconds: number)
	local stop = h.now() + seconds
	vtask.wait(seconds)
	while h.now() < stop - 1e-6 do
		vtask.wait(stop - h.now())
	end
end

local finished = false
local function driver()
	local Server = h.require(h.serverRoot)
	Server.start()
	local pack = h.pack
	local raw = h.addPlayer("Spinner", 9101)
	wait(1)
	-- (the server allows eight requests a second per player: a pause before each)
	local function p(action: string, payload: any?): any
		wait(0.2)
		return raw(action, payload) or {}
	end
	-- (once the opening is over or skipped, as client/App says it: until then a birth waits)
	p("hello", { openingFinished = true })
	local inKorea = {}
	for _, names in (pack.surnames.byCountry and pack.surnames.byCountry.korea) or {} do
		for _, n in names do
			inKorea[n] = true
		end
	end

	-- 1. where the creator starts
	print("\n1. a new player")
	local hello = p("hello")
	local sn = hello.surnames
	check(sn and type(sn.birth) == "table" and next(sn.birth.spins or {}) == nil, "hello sends the creator's family spins (none yet)")
	check(hello.talent and hello.talent.spun == false, "the talent this life was dealt starts hidden (not spun)")
	local dealt = hello.talent and hello.talent.talent and hello.talent.talent.id
	local freeRerolls = hello.talent and hello.talent.free

	-- 2. locked until both spins
	print("\n2. BE BORN waits for both spins")
	local r = p("newLife", { district = "seoul_gangnam", spins = true, first = "Minjun" })
	check(r.ok == false and r.need == "family", "BE BORN before any spin is refused: " .. tostring(r.error))
	check(p("hello").life == nil, "a refused birth starts no life")
	r = p("newLife", { district = "atlantis", spins = true })
	check(r.ok == false and string.find(tostring(r.error), "where", 1, true) ~= nil, "a place that isn't in the game is refused: " .. tostring(r.error))
	check(p("familySpin", { country = "atlantis" }).ok == false, "a family spin for a country that isn't in the game is refused")

	-- 3. a spin uses a roll
	print("\n3. a family spin")
	local rolls0 = sn.rolls or 0
	check(rolls0 > 0, string.format("a new player has rolls to spin with (%d)", rolls0))
	local s1 = p("familySpin", { country = "korea" })
	check(s1.ok and s1.rolled and s1.free == false and s1.surnames.rolls == rolls0 - 1, "a spin uses one roll (" .. tostring(s1.surnames and s1.surnames.rolls) .. " left of " .. rolls0 .. ")")
	check(s1.rolled and inKorea[s1.rolled.name] == true, "it lands on a Korean family name (" .. tostring(s1.rolled and s1.rolled.name) .. ")")
	local reelOk = type(s1.reel) == "table" and #s1.reel >= 8
	for _, it in s1.reel or {} do
		if not inKorea[it.name] then
			reelOk = false
		end
	end
	check(reelOk, string.format("the reel it spins through has %d names, all Korean", #(s1.reel or {})))
	check(s1.surnames and s1.surnames.birth.spins.korea and s1.surnames.birth.spins.korea.rolled.name == s1.rolled.name, "the creator's state remembers the spin")
	r = p("newLife", { district = "seoul_gangnam", spins = true })
	check(r.ok == false and r.need == "talent", "with the family spun, BE BORN still waits for the talent: " .. tostring(r.error))
	r = p("newLife", { district = "osaka", spins = true })
	check(r.ok == false and r.need == "family", "a spin for Korea doesn't count for a birth in Japan")

	-- 4. no rolls: one free spin
	print("\n4. out of rolls")
	local last = s1
	local guard = 0
	while (last.surnames and last.surnames.rolls or 0) > 0 and guard < 40 do
		guard += 1
		last = p("familySpin", { country = "korea" })
	end
	check((last.surnames and last.surnames.rolls) == 0, "every roll can be spent")
	local pityBefore = last.surnames and last.surnames.pity
	local free = p("familySpin", { country = "korea" })
	check(free.ok and free.free == true, "with no rolls left, the first spin of this birth is free")
	check(free.surnames and free.surnames.pity == pityBefore, "a free spin doesn't count toward the guarantee")
	check(free.surnames and free.surnames.birth.freeUsed.korea == true, "the free spin is marked used")
	local again = p("familySpin", { country = "korea" })
	check(again.ok == false and again.error ~= nil, "a second spin with no rolls is refused: " .. tostring(again.error))
	last = free

	-- 5. the talent spin
	print("\n5. the talent spin")
	local t = p("talentSpin")
	check(t.ok and t.talent and t.talent.spun == true, "the talent spin marks the talent spun")
	check(t.rolled and t.rolled.id == dealt, "it shows the talent this life was dealt, unchanged (" .. tostring(t.rolled and t.rolled.id) .. ")")
	check(t.talent and t.talent.free == freeRerolls, "the spin isn't a reroll: the free rerolls stay as they were")
	if (freeRerolls or 0) > 0 then
		local rr = p("talentReroll", {})
		check(rr.ok and rr.talent and rr.talent.free == freeRerolls - 1 and rr.talent.spun == true, "a reroll after it works as before (a free one used)")
	end

	-- 6. born with the name it landed on
	print("\n6. the birth")
	local want = last.rolled.name
	if last.pick == "old" and last.old then
		want = last.old.name
	end
	local b = p("newLife", { district = "seoul_mapo", spins = true, first = "Minjun" })
	check(b.ok ~= false and b.life and b.life.first == "Minjun" and b.life.last == want, string.format("born %s %s (the spin landed on %s)", tostring(b.life and b.life.first), tostring(b.life and b.life.last), want))
	check(b.life and b.life.district and b.life.district.id == "seoul_mapo" and b.life.born and b.life.born.picked == true, "born in the city picked (Seoul, Mapo)")
	check(b.surnames and next(b.surnames.birth.spins or {}) == nil and next(b.surnames.birth.freeUsed or {}) == nil, "the birth uses the spins up")
	check(b.talent and b.talent.spun == false, "the next life's talent is hidden again")
	check(b.surnames and b.surnames.birth.family.korea and b.surnames.birth.family.korea.name == want, "the family's Korean name is kept for the next life")
	local carried = want
	-- the next birth: a free spin again (no rolls), then carry the old name
	local s2 = p("familySpin", { country = "korea" })
	check(s2.ok and s2.free == true, "a new birth with no rolls has its free spin again")
	check(s2.old and s2.old.name == carried, "the spin shows the family's old name beside the new one")
	local keep = p("familyPick", { country = "korea", pick = "old" })
	check(keep.ok and keep.pick == "old", "familyPick carries the old name")
	check(p("familyPick", { country = "korea", pick = "both" }).ok == false, "a pick that isn't new or old is refused")
	local abroad = p("familySpin", { country = "brazil" })
	check(abroad.ok and abroad.free == true, "another country has its own free spin, so a change of place is never stuck")
	p("talentSpin")
	local b2 = p("newLife", { district = "busan", spins = true, first = "", confirm = true })
	check(b2.ok ~= false and b2.life and b2.life.last == carried, string.format("born %s, the old name kept (%s)", tostring(b2.life and b2.life.last), carried))

	-- 7. an old client
	print("\n7. old clients and old lives")
	local b3 = p("newLife", { first = "Jiho", confirm = true })
	check(b3.ok ~= false and b3.life and b3.life.alive, "a birth with no spins and no place (an old client) still starts a life")
	check(b3.life and (b3.life.born == nil or b3.life.born.picked == false), "a life whose place wasn't picked isn't marked as picked")
	-- an old life, saved before birthplaces: no bornDistrict, no bornCountry
	local Engine = h.require(h.sharedRoot.Engine)
	local sim = Engine.new(pack)
	local old = sim:newLife({ seed = 99, district = "busan" })
	old.bornDistrict, old.bornCountry, old.bornPicked = nil, nil, nil
	local okView, view = pcall(sim.view, sim, old)
	check(okView and type(view) == "table" and view.born == nil and view.district.id == "busan", "an old life's view still builds (no birthplace on it)")
	local okName, first = pcall(sim.randomName, sim, old, "family")
	check(okName and type(first) == "string", "an old life's family still gets names")
	finished = true
end

Harness.run(driver, h, nil, 3600)
for _, e in h.errors do
	if string.find(e, "failed for", 1, true) then
		check(false, "the server reported: " .. e)
	end
end
check(finished, "the check ran to its end")
print(if failures == 0 then "\nall ok" else string.format("\n%d failed", failures))
if failures > 0 then
	process.exit(1)
end
