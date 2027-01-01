--[[
	THE AUTHORITY (Hunter/Authority, server/HunterLive/Authority; docs/LEVELER.md part B), on the live server.
	  1. the numbers: five steps, three forms each, ten missions, none of them stronger than it says
	  2. the roll: once for each Hunter and win; the function is asked with the real number of Config.INHERIT; over
	     200,000 rolls with the chance raised it comes out about right; whoever has it never rolls again
	  3. safe: no handler, whatever it is sent, makes anybody an heir; nothing but that one file writes the record
	  4. kept: a new life, a new Hunter record and a rejoin leave it where it was; the next life takes it up again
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
	check(Srv.roll(player, session, { id = 2 }) == true, "chosen")
	check(Srv.has(session) and data().authority.step == 0 and data().authority.by == "system", "the record: chosen, and not one step walked")
	check(data().life.flags.leveler == true and data().life.flags.heir == true and Srv.awake(session), "this life is the Leveler's from now on")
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
	data().authority, data().life.flags.heir, data().life.flags.leveler = nil, nil, nil
end

if part(3) then
	print("3. nobody can ask for it")
	local words = { "authority", "heir", "leveler", "grant", "roll", "inherit", "take", "system", "step", "beneath_1" }
	local sent, threw = 0, 0
	data().authority, data().life.flags.leveler, data().life.flags.heir = nil, nil, nil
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
	check(not (data().life.flags.leveler or data().life.flags.heir), "nor the Leveler")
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
	data().life.flags.heir, data().life.flags.leveler = nil, nil
	check(Srv.has(session) and not Srv.awake(session), "a new life: still an heir, and it sleeps")
	check(Srv.take(player, session) and Srv.awake(session) and data().life.flags.leveler == true and data().authority.lives == 2, "this life takes it up: its second")
	check(Srv.view(session).step == 2 and Srv.view(session).abilities[1].form == 2 and Srv.view(session).abilities[1].use == 44, "where it was left")
	-- (a rejoin: the save goes out as plain data and comes back as another table)
	local serde = require("@lune/serde")
	local back = serde.decode("json", serde.encode("json", data().authority))
	data().authority = back
	local v = Srv.view(session)
	check(v.step == 2 and v.abilities[2].form == 1 and v.lives == 2, "a rejoin finds it as it was")
	data().authority = nil
end

print(if failed == 0 then "\nThe Authority: one roll, kept for ever, asked for by nobody." else "\n" .. failed .. " FAILED")
process.exit(if failed == 0 then 0 else 1)
