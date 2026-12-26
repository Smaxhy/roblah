--[[
	SEVERAL LIVES, KEPT: on the real server code, one player lives two lives side by side and goes
	back and forth between them (MY LIVES). Each comes back exactly as it was left: everything in
	the life, its Hunter record, its bounties and the moves on its keys. Nothing of one ends up in
	the other, a new life starts with none of it, and a save from before the keys were kept by life
	still opens.
		LIFESIM_PACK=BitLeveling lune run tests/lives_keep_check
]]

local process = require("@lune/process")
local serde = require("@lune/serde")
local Harness = require("./harness")
local vtask = Harness.task

local DEVICE = { name = "pc", width = 1440, height = 900, inset = 58, touch = false, keyboard = true, mouse = true }
local h = Harness.boot(DEVICE, { seed = 12, pack = "BitLeveling" })

local failures = {}
local function check(cond, msg: string, more: any?)
	if not cond then
		table.insert(failures, msg)
	end
	print((if cond then "  ok    " else "  FAIL  ") .. msg .. (if not cond and more ~= nil then " (" .. tostring(more) .. ")" else ""))
end
local function wait(seconds: number)
	local stop = h.now() + seconds
	vtask.wait(seconds)
	while h.now() < stop - 1e-6 do
		vtask.wait(stop - h.now())
	end
end
-- everything in a table, in one fixed order, so two of them can be told apart
local function flat(v: any, path: string?, out: { [string]: string }?): { [string]: string }
	local o = out or {}
	local at = path or ""
	if type(v) == "table" then
		for k, x in v do
			flat(x, at .. "/" .. tostring(k), o)
		end
	else
		o[at] = tostring(v)
	end
	return o
end
local function differ(a: any, b: any): string?
	local A, B = flat(a), flat(b)
	for k, v in A do
		if B[k] ~= v then
			return string.format("%s was %s, is %s", k, v, tostring(B[k]))
		end
	end
	for k, v in B do
		if A[k] == nil then
			return string.format("%s is new: %s", k, v)
		end
	end
	return nil
end

local finished = false
local function driver()
	local Server = h.require(h.serverRoot)
	Server.start()
	local raw = h.addPlayer("Keeper", 9101)
	wait(1)
	local function ask(action: string, payload: any?)
		wait(0.2)
		return raw(action, payload)
	end
	ask("hello", { openingFinished = true })
	local data = nil
	for _, d in h.saved do
		data = d
	end
	check(data ~= nil, "the player has a save")

	local function born(first: string)
		local r = ask("newLife", { first = first, confirm = true })
		check(r.ok == true, first .. " is born", r.error)
		return data.life
	end
	-- a life with a past: what a grown Hunter carries that a newborn doesn't
	local function grow(life: any, mark: number)
		life.age, life.money = 20 + mark, 1000 * mark
		life.stash = { { id = "thing" .. mark, stars = mark } }
		life.mats = { crystals = mark, cores = mark * 2 }
		life.flags = life.flags or {}
		life.flags["mark" .. mark] = true
		data.hlProg = { xp = 500 * mark, titles = { ["t" .. mark] = true }, up = { fighter = mark } }
		data.hlBounty = { day = mark, done = { ["b" .. mark] = true } }
		data.hlBar = { Q = "move_q" .. mark, E = "move_e" .. mark }
	end
	local function snapshot()
		return serde.decode("json", serde.encode("json", { life = data.life, prog = data.hlProg, bounty = data.hlBounty, bar = data.hlBar or {} }))
	end
	local function go(slot: number)
		local r = ask("characterSlots", { slot = slot })
		check(r.ok == true, "goes on with place " .. slot, r.error)
		return r
	end

	local a = born("Aone")
	grow(a, 1)
	local A = snapshot()

	local b = born("Btwo")
	check(b.id ~= a.id and data.activeSlot == 2, "the second life has its own place", data.activeSlot)
	check(data.hlProg == nil or (data.hlProg.xp or 0) == 0, "and starts with no Hunter record of the first", data.hlProg and data.hlProg.xp)
	check(data.hlBar == nil or next(data.hlBar) == nil, "nor the first one's moves on its keys")
	check(data.hlBounty == nil or not (data.hlBounty.done and data.hlBounty.done.b1), "nor its bounties")
	grow(b, 2)
	local B = snapshot()

	for round = 1, 3 do
		local r = go(1)
		local why = differ(A, snapshot())
		check(why == nil, "round " .. round .. ": the first life is just as it was left", why)
		check(r.life ~= nil and r.life.first == "Aone", "and it is the one the screen gets", r.life and r.life.first)
		go(2)
		why = differ(B, snapshot())
		check(why == nil, "round " .. round .. ": and so is the second", why)
	end

	-- what one does stays with it
	go(1)
	data.hlBar.Q = "another"
	data.life.money = 77
	go(2)
	check(data.hlBar.Q == "move_q2" and data.life.money == 2000, "a move picked and money spent in one never touch the other")
	go(1)
	check(data.hlBar.Q == "another" and data.life.money == 77, "and are there when you come back")

	-- MY LIVES names them both
	local list = ask("characterSlots", {})
	check(list.ok and list.lives["1"].name:find("Aone") ~= nil and list.lives["2"].name:find("Btwo") ~= nil and list.active == 1, "MY LIVES shows both, and who you are now")
	check(list.lives["1"].alive and list.lives["2"].alive, "both alive")

	-- a save from before the keys were kept by life: no `bar` with the waiting one
	data.hunterSlots["2"].bar = nil
	local before = data.hlBar.Q
	go(2)
	check(data.life.first == "Btwo" and data.hlBar ~= nil and data.hlBar.Q == before, "an older save opens, and goes on with the keys it had")

	-- leaving and coming back: the same life goes on
	local r = ask("hello", { openingFinished = true })
	check(r.ok and r.life and r.life.first == "Btwo", "back in the game, it is the life you left")

	-- a third place, then no room: told so, and nobody is lost
	born("Cthree")
	local full = ask("newLife", { first = "Dfour", confirm = true })
	check(full.ok == false and full.need == "slot", "with every place taken a new life says so")
	local all = ask("characterSlots", {})
	local n = 0
	for _ in all.lives do
		n += 1
	end
	check(n == 3, "all three are still there", n)
	finished = true
end

Harness.run(driver, h, nil, 600)
for _, e in h.errors do
	if string.find(e, "failed for", 1, true) then
		check(false, "the server reported: " .. string.sub(e, 1, 300))
	end
end
check(finished, "the test ran to its end")
if not finished then
	for _, e in h.errors do
		print("    " .. string.sub(tostring(e), 1, 400))
	end
end
if #failures > 0 then
	print(string.format("lives keep: %d FAILED", #failures))
	process.exit(1)
end
print("lives keep: all held")
