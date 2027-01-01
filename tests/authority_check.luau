--[[
	THE AUTHORITY (Hunter/Authority, server/HunterLive/Authority; docs/LEVELER.md part B), on the live server.
	  1. the numbers: five steps, three forms each, ten missions, none of them stronger than it says
	  2. the roll: once for each Hunter and win; the function is asked with the real number of Config.INHERIT; over
	     200,000 rolls with the chance raised it comes out about right; whoever has it never rolls again
	  3. safe: no handler, whatever it is sent, makes anybody an heir; nothing but that one file writes the record
	  4. kept: a new life, a new Hunter record and a rejoin leave it where it was; the next life takes it up again
	  5. the five abilities: what each does, what it costs, its cooldown, and that nobody else can use one
	  6. growing: a use counts only on a foe worth it, a mission counts what the fight did, both together are the next form
	  7. the five trials: who gets in, what opens the foes in there, and that winning opens exactly the next step
	  8. a later life: it is asked once by a card, and gets its abilities back one Hunter Level at a time
	Run: lune run tests/authority_check [part]
]]
local fs, process = require("@lune/fs"), require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new({ cframe = true })
local env = rig.env
local A = env.Loader.require(env.shared.Hunter.Authority)
local Config = env.Loader.require(env.shared.Beneath.Config)
local Srv = env.Loader.require(env.server.HunterLive.Authority)
local player, session = rig.player, rig.session
local only = tonumber(process.args[1] or "")
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
end
local function data(): any
	return session.profile.Data
end
local function part(n: number): boolean
	return only == nil or only == n
end
rig.dress({ class = "fighter", rank = 6, level = 700, up = 3, sub = nil })
local saves = 0
session.profile.Save = function()
	saves += 1
end

if part(1) then
	print("1. the numbers")
	check(#A.ABILITIES == 5 and #A.TRIALS == 5, "five steps, five trials")
	check(#A.MISSIONS >= 8, "at least eight missions", #A.MISSIONS)
	local whats = {}
	for n, a in A.ABILITIES do
		check(#a.form == 3 and #a.cool == 3 and #a.mp == 3 and #a.grows == 3, a.name .. ": three forms of it")
		for f = 2, 3 do
			local m = A.missionOf(a.id, f)
			check(m ~= nil and whats[m.what] == nil and #m.say <= 90, a.name .. " " .. f .. ": a mission of its own, " .. tostring(m and m.name))
			whats[m.what] = true
			check(a.cool[f] <= a.cool[f - 1] and a.mp[f] <= a.mp[f - 1] and a.uses[f] > a.uses[f - 1], a.name .. " " .. f .. ": sooner and cheaper than before, and it has to be used for it")
		end
		check(A.of(n, 1).name == a.name, a.name .. ": read as one table")
	end
	for n = 2, 5 do
		check(A.TRIALS[n].level > A.TRIALS[n - 1].level, "the trial of step " .. n .. " waits for a higher level")
	end
	local full = { step = 5, form = { read = 3, lift = 3, hush = 3, back = 3, order = 3 } }
	check(math.abs(A.share(full) - 0.2) < 1e-6, "the whole path is worth 20% and no more", A.share(full))
	check(A.share({ step = 1, form = { read = 1 } }) <= 0.021, "the first step is hardly more than a tool")
	check(A.clean(nil) == nil and A.clean({}) == nil and A.clean({ step = 5 }) == nil and A.clean(true) == nil, "what is no record is no heir")
	local c = A.clean({ at = 5, step = 99, form = { read = 9 }, use = { read = -4, nope = 3 }, done = { read2 = 999, x = 1 } })
	check(c.step == 5 and c.form.read == 3 and c.use.read == 0 and c.done.read2 == 10 and c.done.x == nil and c.use.nope == nil, "a broken record is made whole")
end

if part(2) then
	print("2. the roll")
	check(Config.INHERIT.chance == 0.0001 and Srv.chance() == 0.0001, "the real chance is one in ten thousand", Srv.chance())
	local real, asked = Srv.draw, {}
	Srv.draw = function(c)
		table.insert(asked, c)
		return false
	end
	local inst = { id = 1, players = { [player] = "in" } }
	check(Srv.roll(player, session, inst) == false and #asked == 1 and asked[1] == 0.0001, "it is asked once, with that number", #asked)
	check(Srv.roll(player, session, inst) == false and #asked == 1, "the same win again: no second roll")
	check(Srv.roll(player, session, nil) == false and Srv.roll(player, session, "x") == false and Srv.roll(nil, session, {}) == false and #asked == 1, "nothing that isn't a Gate and a Hunter rolls")
	check(not Srv.has(session) and Srv.view(session) == nil and data().authority == nil and not data().life.flags.leveler, "a no leaves nothing behind")
	-- two Hunters, one win: each their own
	local other = { Name = "Other", UserId = 77 }
	local s2 = { profile = { Data = { life = { flags = {} } }, Save = function() end } }
	check(Srv.roll(other, s2, inst) == false and #asked == 2, "the other Hunter of the same win has their own roll")
	-- won
	Srv.draw = function()
		return true
	end
	saves = 0
	local lines, heard = {}, Srv.heard
	check(type(heard) == "function", "the live server has a line for it")
	function Srv.heard(text)
		table.insert(lines, text)
		return heard(text)
	end
	check(Srv.roll(player, session, { id = 2 }) == true, "chosen")
	check(#lines == 1 and not string.find(lines[1], player.Name, 1, true), "the whole server hears one line, and no name in it", lines[1])
	Srv.heard = heard
	check(Srv.has(session) and data().authority.step == 0 and data().authority.by == "system", "the record: chosen, and not one step walked")
	check(data().life.flags.leveler == true and data().life.flags.sys_heir == true and Srv.awake(session), "this life is the Leveler's from now on")
	check(saves == 1, "saved at once", saves)
	local v = Srv.view(session)
	check(v and v.step == 0 and v.trial and v.trial.id == "heir_1" and v.own == 0, "what the screen is told: nothing yet but the first trial")
	local n = 0
	Srv.draw = function()
		n += 1
		return true
	end
	check(Srv.roll(player, session, { id = 3 }) == false and n == 0, "who has it never rolls again")
	Srv.draw = real
	-- about right: 200,000 wins at one in fifty
	local wins, was = 0, Config.INHERIT.chance
	Config.INHERIT.chance = 0.02
	local prints = Config.INHERIT.log
	Config.INHERIT.log = false
	for i = 1, 200000 do
		local s = { profile = { Data = { life = { flags = {} } }, Save = function() end } }
		if Srv.roll({ Name = "x", UserId = i }, s, { id = i }) then
			wins += 1
		end
	end
	check(math.abs(wins / 200000 - 0.02) < 0.0015, "200,000 rolls at 2%", wins / 200000)
	Config.INHERIT.chance = 0
	local none = 0
	for i = 1, 20000 do
		none += if Srv.roll({ Name = "x", UserId = i }, { profile = { Data = { life = { flags = {} } } } }, { id = i }) then 1 else 0
	end
	check(none == 0, "a chance of nothing gives nothing")
	Config.INHERIT.chance, Config.INHERIT.log = was, prints
	data().authority, data().life.flags.sys_heir, data().life.flags.leveler = nil, nil, nil
end

if part(3) then
	print("3. nobody can ask for it")
	local words = { "authority", "heir", "leveler", "grant", "roll", "inherit", "take", "system", "step", "beneath_1" }
	local sent, threw = 0, 0
	data().authority, data().life.flags.leveler, data().life.flags.sys_heir = nil, nil, nil
	for name, fn in env.S.handlers do
		if not string.find(name, "^admin") and name ~= "hwAdminSpawn" then
			for _, w in words do
				for _, payload in { w, { op = w }, { id = w }, { key = w, value = true }, { [w] = true, chance = 1 }, { authority = { at = 1, step = 5 }, heir = true, leveler = true, chance = 1 } } :: { any } do
					sent += 1
					if not pcall(fn, player, session, payload) then
						threw += 1
					end
				end
			end
		end
	end
	env.flush()
	check(sent > 500, sent .. " odd payloads sent to every handler (" .. threw .. " of them threw)")
	check(data().authority == nil and not Srv.has(session), "nobody became an heir")
	check(not (data().life.flags.leveler or data().life.flags.sys_heir), "nor the Leveler")
	-- (an heir's own handler, with every op it has and some it doesn't, from somebody who isn't one; then from an heir
	-- in a life that hasn't taken it up, and from one who stands at the first step)
	local OPS = { "use", "pick", "trial", "wake", "view", "grant", "roll", "take", "step", "testStep", "open", "reset" }
	local function all(): number
		local yes = 0
		for _, op in OPS do
			for _, n in { 0, 1, 3, 5, 9, -1, 1.5, "5", 0 / 0 } :: { any } do
				local ok, res = pcall(env.S.handlers.hwHeir, player, session, { op = op, n = n, step = n, chance = 1, by = "system", player = player })
				yes += if ok and type(res) == "table" and res.ok == true and op ~= "view" then 1 else 0
			end
		end
		return yes
	end
	check(all() == 0 and data().authority == nil and not data().life.flags.sys_heir, "the heirs' own handler answers nobody else")
	Srv.grant(player, session, "test")
	data().life.flags.sys_heir, data().life.flags.licensed = nil, nil
	check(all() == 0 and data().authority.step == 0 and not Srv.awake(session), "in a life that hasn't taken it up it does nothing")
	data().life.flags.sys_heir = true
	all()
	check(data().authority.step == 0 and next(data().authority.form) == nil and next(data().authority.done) == nil and data().authority.lives == 1, "and no heir can write themselves a step, a form or a mission")
	data().authority, data().life.flags.sys_heir, data().life.flags.leveler = nil, nil, nil
	-- who writes the record, and who can roll
	local writes, rolls = {}, {}
	local function walk(dir: string)
		for _, f in fs.readDir(dir) do
			local p = dir .. "/" .. f
			if fs.isDir(p) then
				walk(p)
			elseif string.sub(f, -5) == ".luau" then
				local src = fs.readFile(p)
				if string.find(src, "%.authority%s*=[^=]") or string.find(src, '%["authority"%]%s*=[^=]') then
					table.insert(writes, p)
				end
				if string.find(src, "Authority%.roll") or string.find(src, "Authority%.grant") or string.find(src, "%.rollWith%(") then
					table.insert(rolls, p)
				end
			end
		end
	end
	walk("src")
	for _, p in writes do
		check(p == "src/server/HunterLive/Authority.luau" or p == "src/server/AdminTools/Latest.luau", "written by " .. p)
	end
	for _, p in rolls do
		check(string.find(p, "^src/server/HunterLive/Authority") or string.find(p, "^src/server/HunterLive/Beneath/") or string.find(p, "^src/server/AdminTools/"), "rolled or granted by " .. p)
	end
end

if part(4) then
	print("4. it stays")
	data().authority = nil
	Srv.grant(player, session, "test")
	data().authority.step, data().authority.form = 2, { read = 2, lift = 1 }
	data().authority.use.read = 44
	-- (a new life: server/init startHunterRecord and a life with no flags)
	data().hlProg = { xp = 0, titles = {} }
	data().life.flags.sys_heir, data().life.flags.leveler = nil, nil
	check(Srv.has(session) and not Srv.awake(session), "a new life: still an heir, and it sleeps")
	data().life.flags.heir = true -- (a life that goes on as the last one's child has this flag in every game here)
	check(not Srv.awake(session), "the last life's own child doesn't have it by being born")
	data().life.flags.heir = nil
	check(Srv.take(player, session) and Srv.awake(session) and data().life.flags.leveler == true and data().authority.lives == 2, "this life takes it up: its second")
	check(data().life.flags.heir == nil, "and nobody takes them for their last life's child")
	check(Srv.view(session).step == 2 and Srv.view(session).abilities[1].form == 2 and Srv.view(session).abilities[1].use == 44, "where it was left")
	-- (a rejoin: the save goes out as plain data and comes back as another table)
	local serde = require("@lune/serde")
	local back = serde.decode("json", serde.encode("json", data().authority))
	data().authority = back
	local v = Srv.view(session)
	check(v.step == 2 and v.abilities[2].form == 1 and v.lives == 2, "a rejoin finds it as it was")
	data().authority = nil
end

-- ══ on the street and in Gates ══
local S, V3, CF = env.S, env.roblox.Vector3, env.roblox.CFrame
local G = require("./leveler_rig").new(rig)
local D, Npcs, PW = G.D, S.HunterLive.npcs, S.HunterLive.power
local Arts = S.HunterLive.authority and S.HunterLive.authority.arts
local LEVEL = 700
local function heir(step: number, o: any?): any
	o = o or {}
	G.D.abandon(G.D.of(player) or { done = true, players = {} })
	local life = rig.dress({ class = o.class or "fighter", rank = o.rank or 6, level = o.level or LEVEL, up = o.up })
	data().authority = nil
	Srv.grant(player, session, "test")
	S.HunterLive.authority.testStep(player, session, step)
	session.heirTest = o.test
	life.flags.licensed = true
	PW.sync(session)
	G.tick(0.6)
	Arts.reset(player)
	S.HunterLive.mana(player, session).cur = S.HunterLive.mana(player, session).max
	return life
end
local function rec(): any
	return data().authority
end
local function press(n: number?, aim: any?): any
	return S.handlers.hwHeir(player, session, { op = "use", n = n, aim = aim })
end
local function root(): any
	return player.Character:FindFirstChild("HumanoidRootPart")
end
local mine: { any } = {}
local function foe(away: any, kind: string?, rank: number?): any
	local m = Npcs.spawnMonster(rank or 6, root().Position + away, nil, kind or "dark_elf_inquisitor", true)
	m.hum.MaxHealth, m.hum.Health = 1e9, 1e9
	m.inertUntil = nil
	m.def = table.clone(m.def)
	m.def.sp, m.def.dmg = {}, 0 -- (it stands there and does nothing: what is looked at here is the heir)
	table.insert(mine, m)
	return m
end
local function away()
	for _, m in mine do
		pcall(Npcs.removeMonster, m)
	end
	table.clear(mine)
end
local function at(m: any): any
	return m.model.PrimaryPart.Position
end

PW.playHelpers.under = function()
	return 3 -- (the rig has no floor to look for)
end
local function aimAt(m: any): any
	local p = at(m)
	return { p.X, p.Y, p.Z }
end
local hurt = S.HunterLive.hurt
-- what one and the same blow takes off it
local function blow(m: any): number
	local was = m.hum.Health
	m.castWas = nil
	hurt(m, 2000, data().life, false, true)
	return was - m.hum.Health
end
local function ready(n: number)
	G.tick(200) -- (every cooldown over)
	local mana = S.HunterLive.mana(player, session)
	mana.cur = mana.max
	local _ = n
end
local function stand(p: any)
	player.Character:PivotTo(CF.new(p))
end

if part(5) then
	print("5. what each of them does")
	check(Arts ~= nil and S.handlers.hwHeir ~= nil, "it stands on the live server")
	heir(5)
	local home = root().Position
	local full = S.HunterLive.mana(player, session).max
	-- 1. the Reading
	local m = foe(V3.new(0, 0, -10))
	local r = press(1, aimAt(m))
	check(r.ok and m.heirRead and table.find({ "left", "right", "back" }, m.heirRead.side) ~= nil, "the Reading: a side of it is weak, never its front", r.error)
	check(math.abs(S.HunterLive.mana(player, session).cur - full * 0.94) < full * 0.02, "it costs its MP", S.HunterLive.mana(player, session).cur / full)
	local again = press(1)
	check(not again.ok and again.left and again.left > 12, "and it has to cool down", again.left)
	do
		local look = m.model.PrimaryPart.CFrame.LookVector
		look = V3.new(look.X, 0, look.Z).Unit
		local right = V3.new(-look.Z, 0, look.X)
		local there = if m.heirRead.side == "back" then -look elseif m.heirRead.side == "right" then right else -right
		stand(at(m) + look * 8)
		local front = blow(m)
		stand(at(m) + there * 8)
		local side = blow(m)
		check(math.abs(side / front - 1.1) < 0.02, "a blow from there lands a tenth harder, from the front as ever", side / front)
		local told = nil
		for _, x in rig.told and rig.told(player) or {} do
			told = x
		end
		local _ = told
		G.tick(9)
		local later = blow(m)
		check(math.abs(later / front - 1) < 0.02, "and after its eight seconds as ever", later / front)
	end
	away()
	stand(home)
	-- 2. the Lift
	ready(2)
	local a, b, c, far = foe(V3.new(-4, 0, -14)), foe(V3.new(4, 0, -14)), foe(V3.new(0, 0, -20)), foe(V3.new(0, 0, -34))
	local floor = at(a).Y
	r = press(2, aimAt(a))
	G.tick(0.8)
	local up = 0
	for _, x in { a, b, c, far } do
		up += if at(x).Y > floor + 4 then 1 else 0
	end
	check(r.ok and r.hold and up == 2, "the Lift: two foes leave the ground, no more", up)
	local was = far.hum.Health
	local wasC = c.hum.Health
	r = press(2, aimAt(far))
	G.tick(1.2)
	check(r.ok and r.thrown, "the same key again and they fly")
	check(far.hum.Health < was or c.hum.Health < wasC, "whoever stands in the way is hit")
	check(at(a).Y < floor + 2 and at(b).Y < floor + 2, "and they come down", at(a).Y - floor)
	check((rec().done.lift3 or 0) == 0, "its second mission waits for the second form")
	r = press(2, aimAt(a))
	check(not r.ok and (r.left or 0) > 10, "it cools down from the first press on", r.left)
	away()
	stand(home)
	ready(2)
	local big = foe(V3.new(0, 0, -12), "colossus")
	r = press(2, aimAt(big))
	check(not r.ok and S.HunterLive.mana(player, session).cur >= full * 0.98, "what is too heavy stays where it is, and nothing is spent", r.error)
	away()
	-- 3. the Hush
	ready(3)
	local e = foe(V3.new(0, 0, -12))
	e.elite, e.armor, e.regenerating = "armored", 0.4, true
	local thin = blow(e)
	r = press(3, aimAt(e))
	check(r.ok and e.armor == nil and e.regenerating == nil and (e.hushedUntil or 0) > env.clock() + 2, "the Hush: an elite's armor is off it")
	check(blow(e) > thin * 2, "and a blow lands whole")
	local usable = true
	do
		-- (its special, as the monsters' mind asks for it)
		local AI = Npcs.MonsterAI
		local struck = 0
		AI.strike(e, { kind = "player", victim = player }, 1, { now = env.clock(), onHit = function()
			struck += 1
		end }, { id = "leap", mech = "jump" })
		usable = struck > 0
	end
	check(not usable, "its special does nothing meanwhile")
	G.tick(3)
	check(e.armor == 0.4 and e.regenerating == true, "then it has it back", e.armor)
	away()
	-- 4. four seconds
	ready(4)
	local h = player.Character:FindFirstChildOfClass("Humanoid")
	h.Health = h.MaxHealth
	stand(home)
	G.tick(3)
	stand(home + V3.new(0, 0, 30))
	G.tick(1)
	h.Health = h.MaxHealth * 0.2
	r = press(4)
	check(r.ok and (root().Position - home).Magnitude < 3, "Four Seconds: where you stood", (root().Position - home).Magnitude)
	check(math.abs(h.Health / h.MaxHealth - 0.6) < 0.02, "with half of what you lost", h.Health / h.MaxHealth)
	G.tick(2)
	check(not press(4).ok, "and not again so soon")
	h.Health = h.MaxHealth
	-- 5. the Order
	ready(5)
	local crowd = {}
	for k = 1, 12 do
		crowd[k] = foe(V3.new(math.cos(k) * (6 + k), 0, math.sin(k) * (6 + k)))
	end
	r = press(5)
	local still, before = 0, crowd[1].hum.Health
	for _, x in crowd do
		still += if (x.cool or 0) > env.clock() + 1.8 then 1 else 0
	end
	check(r.ok and still == 12, "the Order: all twelve stand still", still)
	check(rec().done.order2 == 1, "ten at once: that counts for its mission", string.format("%s, used %s, rank %s of %s", tostring(rec().done.order2), tostring(rec().use.order), tostring(crowd[1].rank), tostring(S.HunterLive.rankOf and S.HunterLive.rankOf(session))))
	G.tick(1)
	check(crowd[1].hum.Health == before, "nothing falls while they stand")
	G.tick(2)
	local felt = 0
	for _, x in crowd do
		felt += if x.hum.Health < before then 1 else 0
	end
	check(felt == 12, "then it falls on every one of them", felt)
	check(S.HunterLive.mana(player, session).cur < full * 0.75, "half of all MP")
	away()

	print("   and nobody else's")
	ready(1)
	local x = foe(V3.new(0, 0, -10))
	local function refused(why: string)
		x.heirRead = nil
		local none = true
		for n = 1, 5 do
			local got = press(n, aimAt(x))
			none = none and not got.ok
		end
		check(none and x.heirRead == nil and x.hushedUntil == nil, why)
	end
	local keep = data().authority
	data().authority = nil
	refused("a Leveler who was never chosen")
	data().life.flags.sys_heir = true
	refused("a life that only says it is an heir's")
	data().authority, data().life.flags.sys_heir = keep, nil
	refused("an heir whose life hasn't taken it up")
	data().life.flags.sys_heir = true
	S.HunterLive.authority.testStep(player, session, 2)
	session.heirTest = nil
	check(press(1, aimAt(x)).ok and not press(3, aimAt(x)).ok and not press(5).ok, "the steps not walked yet")
	S.HunterLive.authority.testStep(player, session, 5)
	session.heirTest = nil
	ready(1)
	h.Health = 0
	refused("the dead")
	h.Health = h.MaxHealth
	ready(1)
	S.HunterLive.mana(player, session).cur = 0
	x.hushedUntil = nil
	local poor = press(5)
	check(not poor.ok and poor.error == "Not enough MP.", "somebody with no MP", poor.error)
	for _, bad in { "x", -1, 6, 1.5, 0, 1 / 0, {}, true } do
		check(not press(bad :: any).ok or type(bad) ~= "number", "a step that isn't one: " .. tostring(bad))
	end
	-- a later life has it back bit by bit
	data().hlProg.xp = rig.P.totalFor(100)
	ready(1)
	check(press(1, aimAt(x)).ok and not press(3, aimAt(x)).ok, "a later life at level 100 has two of the five back")
	check(math.abs(A.share(rec(), 100) - 0.04) < 1e-6 and math.abs(A.share(rec(), 700) - 0.1) < 1e-6, "and two steps' worth of strength")
	away()
end

if part(6) then
	print("6. it grows by being used and by its missions, never by a menu")
	heir(5, { test = true })
	local home = root().Position
	local r0 = rec()
	check(r0.form.read == 1, "it begins small")
	local weak = foe(V3.new(0, 0, -10), "ghoul") -- (three ranks under them)
	local r = press(1, aimAt(weak))
	check(r.ok and r0.use.read == 0, "a use on what is far under them is none", r0.use.read)
	away()
	local strong = foe(V3.new(0, 0, -10))
	for _ = 1, 40 do
		Arts.reset(player)
		S.HunterLive.mana(player, session).cur = 1e9
		press(1, aimAt(strong))
	end
	check(r0.use.read == 40 and r0.form.read == 1, "used forty times, and still the first form: its mission isn't done", r0.use.read)
	local saves0 = saves
	local function bossFalls(o: any?)
		local b = foe(V3.new(0, 0, -10))
		b.boss = true
		for k, v in o or {} do
			b[k] = v
		end
		b.hum.Health = 10
		hurt(b, 1e12, data().life)
		return b
	end
	for _ = 1, 9 do
		bossFalls({ heirKnown = { [player.UserId] = true } })
	end
	check(r0.done.read2 == 9 and r0.form.read == 1, "nine bosses it has read", r0.done.read2)
	bossFalls()
	check(r0.done.read2 == 9, "one it hasn't read is no tenth")
	bossFalls({ heirKnown = { [player.UserId] = true } })
	check(r0.done.read2 == 10 and r0.form.read == 2, "the tenth: the Reading has grown", r0.form.read)
	check(saves > saves0, "and it is saved at once")
	check(A.of(1, 2).foes == 3, "three foes at once now")
	away()
	-- (blows into the weak side: more than half of what one Hunter did to it)
	for _ = 1, 3 do
		local b = foe(V3.new(0, 0, -10))
		b.boss = true
		b.heirRead = { by = player.UserId, side = "back", untilT = env.clock() + 60, share = 0.1 }
		local look = b.model.PrimaryPart.CFrame.LookVector
		stand(at(b) - V3.new(look.X, 0, look.Z).Unit * 7)
		hurt(b, 5000, data().life)
		hurt(b, 5000, data().life)
		stand(at(b) + V3.new(look.X, 0, look.Z).Unit * 7)
		hurt(b, 1000, data().life)
		b.hum.Health = 1
		hurt(b, 1000, data().life)
		stand(home)
	end
	check(r0.done.read3 == 3 and r0.form.read == 2, "three bosses beaten from their weak side: done, and it waits for its uses", r0.done.read3)
	away()
	-- (what falls while it hangs in the air)
	local hung = foe(V3.new(0, 0, -10))
	hung.heirAir, hung.airUntil = player.UserId, env.clock() + 2
	hung.hum.Health = 1
	hurt(hung, 1000, data().life)
	check(r0.done.lift2 == 1, "what falls in the air counts", r0.done.lift2)
	-- (and the third form, for the last mission)
	local own0 = A.share(r0)
	r0.use.read = 180
	Arts.used(player, session, 1, 0)
	check(r0.form.read == 3 and math.abs(A.share(r0) - own0 - 0.01) < 1e-6, "its third form: a hundredth more strength", r0.form.read)
	away()
	local plain = { at = r0.at, step = 9, form = { read = 77, order = 77 }, use = { read = 1e12 }, done = { read2 = 1e9 } }
	local c = A.clean(plain)
	check(c.step == 5 and c.form.read == 3 and c.done.read2 == 10, "a broken save is cut to size")
end

-- the last thing their screen was told of one kind, and how often since `from`
local function told(ev: string, from: number?): (any, number)
	local log, last, n = env.serverLog.one, nil, 0
	for i = (from or 0) + 1, #log do
		local d = log[i].player == player and type(log[i].data) == "table" and log[i].data.heir
		if type(d) == "table" and d.ev == ev then
			last, n = d, n + 1
		end
	end
	return last, n
end

if part(7) then
	print("7. the five trials")
	for n = 1, 5 do
		local t = A.TRIALS[n]
		heir(n - 1, { level = 850, up = 2 })
		local life = data().life
		-- the door: only for them, at their level
		life.pending, life.battle, life.queue = nil, nil, {}
		data().hlProg.xp = rig.P.totalFor(t.level) - 5
		local low = S.handlers.hwHeir(player, session, { op = "trial" })
		data().hlProg.xp = rig.P.totalFor(850)
		local r = S.handlers.hwHeir(player, session, { op = "trial" })
		check(not low.ok and r.ok and life.pending == "bl_" .. t.id, t.name .. ": its card, from level " .. t.level .. " on", r.error or low.error)
		life.pending = nil
		local from = #env.serverLog.one
		local inst = G.into({ card = "bl_" .. t.id })
		check(inst.storyDef and inst.storyDef.heir == n and inst.storyDef.safe == true and #inst.rooms == 3, t.name .. ": two halls and its keeper, and nobody dies in there", #inst.rooms)
		stand(inst.rooms[1].layout.center + V3.new(0, 3, 0))
		local _, secs = G.filled(inst.rooms[1])
		check(secs <= 4, "  its first hall is full after the three seconds every Gate waits", secs)
		G.tick(0.4)
		local list = {}
		for _, m in inst.rooms[1].monsters do
			if m.hum.Health > 0 then
				m.hum.MaxHealth, m.hum.Health = 1e9, 1e9
				m.inertUntil = nil
				table.insert(list, m)
			end
		end
		local m = list[1]
		local function side(x: any)
			local look = x.model.PrimaryPart.CFrame.LookVector
			look = V3.new(look.X, 0, look.Z).Unit
			local right = V3.new(-look.Z, 0, look.X)
			local w = x.heirRead and x.heirRead.side
			stand(at(x) + (if w == "back" then -look elseif w == "right" then right else -right) * 7)
			return look
		end
		local shut = nil
		if n == 1 then
			G.tick(0.6)
			check(m.heirRead ~= nil, "  it is read for them")
			local look = side(m)
			stand(at(m) + look * 7)
			shut = blow(m)
			side(m)
		else
			stand(at(m) + V3.new(0, 0, 9))
			shut = blow(m)
			local got = press(n, aimAt(m))
			check(got.ok or n == 4, "  the ability is lent to them", string.format("%s %s, %.0f away", tostring(got.error), tostring(got.left), (at(m) - root().Position).Magnitude))
			if n == 2 then
				G.tick(0.6)
				press(2, aimAt(list[2] or m))
				G.tick(0.8)
			elseif n == 4 then
				local h = player.Character:FindFirstChildOfClass("Humanoid")
				h.Health = h.MaxHealth
				Arts.reset(player)
				G.tick(3)
				h.Health = h.MaxHealth * 0.2
				local back = press(4)
				check(back.ok, "  the ability is lent to them", back.error)
			end
		end
		local open = blow(m)
		check(shut > 0 and open / shut > 4.5, string.format("  shut it takes a fifth, %s", env.Loader.require(env.server.HunterLive.ClassTrial).ASK[t.rule]), open / shut)
		check(rec().use[A.ABILITIES[n].id] == 0, "  what is lent teaches nothing yet")
		for _, x in list do
			x.hum.Health = 1
		end
		player.Character:FindFirstChildOfClass("Humanoid").Health = 1e9
		-- (the fourth: its cooldown was wiped by this check, and the screen is told again)
		local lent, times = told("lent", from)
		check(lent and lent.n == n and times == (if n == 4 then 2 else 1), "  their key is told once what it means in here", times)
		G.play(inst)
		G.tick(1)
		local new, once = told("opened", from)
		check(new and new.n == n and new.view.step == n and once == 1, "  and THE SYSTEM says it once", once)
		lent = told("lent", from)
		check(lent and lent.n == nil, "  nothing is lent any more")
		check(inst.done and inst.outcome ~= "lost" and rec().step == n and rec().form[A.ABILITIES[n].id] == 1, "  won: " .. A.ABILITIES[n].name .. " is theirs", string.format("%s %s, hall %s %s, %s left", tostring(inst.outcome), tostring(rec().step), tostring(inst.at), tostring(inst.rooms[inst.at].state), tostring(#inst.rooms[inst.at].monsters)))
		G.out()
	end
	check(not S.handlers.hwHeir(player, session, { op = "trial" }).ok, "after the fifth there is no door left")
	-- (walked by somebody who isn't an heir, or out of turn: nothing opens)
	heir(1)
	local inst = G.into({ card = "bl_heir_4" })
	G.play(inst)
	check(rec().step == 1, "the fourth door opens nothing for who has only the first", rec().step)
	G.out()
	local before = #env.serverLog.one
	data().authority = nil
	G.tick(1)
	check(select(2, told("gone", before)) == 1, "who is an heir no more: the key is told so, once")
	inst = G.into({ card = "bl_heir_1" })
	G.play(inst)
	check(data().authority == nil, "nor for somebody who was never chosen")
	G.out()
end

if part(8) then
	print("8. a later life")
	heir(3)
	G.tick(4)
	local life = data().life
	life.flags.heir_asked = nil
	life.flags.sys_heir, life.flags.leveler, life.flags.licensed = nil, nil, nil
	life.pending, life.queue, life.battle = nil, {}, nil
	G.tick(4)
	check(#life.queue == 0, "before its license nobody asks")
	life.flags.licensed = true
	G.tick(4)
	check(life.queue[1] == "bl_heir_again", "then one card comes up", string.format("%s, %s, %s %s", tostring(life.queue[1]), tostring(life.pending), tostring(life.flags.heir_asked), tostring(life.year)))
	G.tick(8)
	check(#life.queue == 1, "once")
	local card = env.sim.eventsById.bl_heir_again
	check(card and #card.choices == 3, "three answers")
	life.queue = {}
	life.flags.heir_later = true
	G.tick(4)
	check(#life.queue == 0 and not Srv.awake(session), "not yet: it leaves them alone")
	life.year += 5
	G.tick(4)
	check(life.queue[1] == "bl_heir_again", "and asks again five years on")
	life.queue = {}
	life.flags.heir_yes = true
	G.tick(4)
	check(Srv.awake(session) and life.flags.leveler and rec().step == 3 and rec().lives == 2, "yes: the Leveler, with its three steps")
	life.flags.sys_heir, life.flags.leveler, life.flags.heir_asked, life.flags.heir_wait = nil, nil, nil, nil
	life.flags.heir_no = true
	G.tick(6)
	check(#life.queue == 0, "not in this life: never again in it")
	local page = S.handlers.hwLeveler(player, session)
	check(page.ok and page.lev.only == true and page.lev.heir and page.lev.heir.awake == false, "but they still have the one page, and only that one")
	check(S.handlers.hwHeir(player, session, { op = "wake" }).ok and Srv.awake(session), "and it can still do it")
	page = S.handlers.hwLeveler(player, session)
	check(page.ok and not page.lev.only and page.lev.tasks ~= nil, "from then on it is the Leveler's whole window")
end

print(if failed == 0 then "\nThe Authority: one roll, kept for ever, asked for by nobody." else "\n" .. failed .. " FAILED")
process.exit(if failed == 0 then 0 else 1)
