--[[
	THE FORMS IN THE SYSTEM'S ARENA (server/HunterLive/Forms, Arch, Beneath/Fight), on the live server:
	  press   Z opens the form in all three parts: a class's own, a Monarch's, the Arch Monarch's (and never a film in the
	          middle of a fight)
	  films   a film over the whole room, and the change to another part, take nothing from a form that is on
	  fill    plain blows and moves fill the gauge again in every part, so that it comes more than once in that fight
	  ends    what the fight does to you (silence, a command, its correction, the pull, a fall) leaves it on
	Run: lune run tests/beneath_form_check [form|edges|arch] [parts]
]]
local process = require("@lune/process")
local Rig = require("./work_rig")
local ONLY = process.args[1]
Rig.run("beneath_form_check", { maxSeconds = 90000, hunters = { { "Kai", 981, 6, "fighter" } } }, function(t)
	local check, S = t.check, t.S
	local HL = S.HunterLive
	local D = HL.dungeons
	local B = D.beneath
	local kai = t.who[1]
	local V, CF = t.Vector3, t.CFrame
	S.Config.admin = S.Config.admin or {}
	S.Config.admin.users = S.Config.admin.users or {}
	table.insert(S.Config.admin.users, kai.p.UserId)
	t.walk(kai)
	local F = HL.power.reigns.forms
	local H = HL.power.playHelpers
	local session = S.sessions[kai.p]
	local event_ = t.h.signalsOf[t.h.sharedRoot.Remotes.HunterLive].OnServerEvent
	local now = t.h.now
	local function op(p: any): string?
		t.wait(1.2)
		local r = kai.call("admin", p)
		return if r and r.ok then nil else tostring(r and r.error)
	end
	local function att(name: string): any
		return kai.p.Character and kai.p.Character:GetAttribute(name)
	end
	-- what the client was told about the form's end since then
	local function ends(from: number): string
		local out = {}
		for i = from + 1, #t.h.pushes do
			local d = t.h.pushes[i].payload
			if type(d) == "table" and d.fx == "reign" and d.ev == "form" and (d.how == "end" or d.how == "finish") then
				table.insert(out, d.how .. " " .. tostring(d.why))
			end
		end
		return if #out > 0 then table.concat(out, ", ") else "nothing said"
	end
	local function heal()
		local h = kai.p.Character and kai.p.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.Health = h.MaxHealth
		end
		local mp = H.mana(kai.p)
		if mp then
			mp.cur = mp.max
		end
	end
	local function wait(secs: number)
		for _ = 1, math.ceil(secs * 10) do
			t.wait(0.1)
			heal()
		end
	end
	local inst: any, g: any = nil, nil
	local function room(): any
		return inst.rooms[#inst.rooms]
	end
	-- somebody to strike: a guardian that stands, or it
	local function foe(): any
		return if g.part == 1 then (g.G.up()[1] or {}).m else g.m
	end
	local function strike(what: string, slot: string?)
		local m = foe()
		if m then
			local at = m.model.PrimaryPart.Position
			local root = kai.p.Character:FindFirstChild("HumanoidRootPart")
			local from = V.new(at.X, g.F.c.Y + 3, at.Z + 6)
			root.CFrame = CF.lookAt(from, V.new(at.X, from.Y, at.Z))
			event_:Fire(kai.p, what, { slot = slot, aim = { at.X, at.Y, at.Z } })
		end
	end
	-- a fight, as hands do it: a string, a move, a string. How much of a form that is
	local function fight(secs: number): number
		local from, was = now(), F.gauge(session)
		local keys, k = { "Q", "E", "R" }, 0
		while now() - from < secs do
			for _ = 1, 4 do
				strike("attack")
				wait(0.4)
			end
			k += 1
			strike("skill", keys[k % 3 + 1])
			wait(0.5)
		end
		return F.gauge(session) - was
	end
	-- (a form that is taken as the film of the fight begins: the film is a minute, and the form a third of one)
	local function into(tier: number)
		local err = B.way.enter(kai.p, {})
		t.wait(1.5)
		inst = D.of(kai.p)
		check(err == nil and inst ~= nil, "  down", err)
		for i = 1, 3 do
			inst.rooms[i].state = "cleared"
		end
		inst.at = 4
		B.drop(inst, inst.rooms[4])
		for _ = 1, 80 do
			t.wait(0.1)
			if inst.boss and inst.bnFilm then
				break
			end
		end
		check(inst.boss ~= nil and inst.bnFilm ~= nil, "  it is there, and its film plays")
		F.gauge(session, 100)
		kai.call("hwForm")
		local on = F.of(session)
		local left = on and on.untilT - now()
		local from = #t.h.pushes
		for _ = 1, 40 do
			t.wait(1)
			if not inst.bnFilm then
				break
			end
		end
		local after = F.of(session) and F.of(session).untilT - now()
		print(string.format("          40 s of film: %.1f s of the form before, %.1f after", left or -1, after or -1))
		check(on ~= nil and F.of(session) == on and math.abs((after or 0) - (left or 99)) < 1.5, "  a form waits for a film", ends(from))
		check(att("FormUntil") ~= nil and math.abs(att("FormUntil") - now() - (after or 0)) < 1, "  and their screen is told", att("FormUntil"))
		local _ = tier
		for _ = 1, 160 do
			t.wait(0.25)
			if inst.bnFilm then
				S.handlers.hwBeneath(kai.p, session, { n = inst.bnFilm.n })
			end
			if inst.boss and inst.boss.system and inst.boss.system.seated and not room().holdUntil then
				break
			end
		end
		g = inst.boss.system
		if F.of(session) then
			F.stop(kai.p, session, "over")
		end
		wait(0.5)
	end
	local function to(part: number): number
		local t0 = now()
		if part == 2 then
			g.fell = true
		else
			for _, id in { "authority", "nullify", "execution", "fracture", "replicate", "correct", "command" } do
				g.P.seen[id] = true
			end
			g.P.seenAll, g.P.now = true, nil
			inst.boss.m.hum.Health = inst.boss.maxHp * 0.199
		end
		for _ = 1, 400 do
			t.wait(0.1)
			heal()
			if g.part == part and not room().holdUntil and (part ~= 2 or g.began) then
				break
			end
		end
		check(g.part == part, "  part " .. part)
		return now() - t0
	end
	local function off()
		if F.of(session) then
			F.stop(kai.p, session, "over")
		end
		wait(0.6)
	end
	local function open(words: string, tier: number)
		F.gauge(session, 100)
		local r = kai.call("hwForm")
		wait(0.3)
		check(r and r.ok and not r.film and F.of(session) ~= nil and att("UpForm") == tier, words, r and (r.error or r.film), att("UpForm"))
	end
	local function one(name: string, tier: number, make: () -> ())
		print("  -- " .. name)
		make()
		t.wait(2)
		into(tier)
		check(F.tierOf(session) == tier, "  the form is theirs", F.tierOf(session))
		for part = 1, 3 do
			if part > 1 then
				open("  on before the change", tier)
				wait(1)
				local on = F.of(session)
				local left = on and on.untilT - now()
				local from = #t.h.pushes
				local took = to(part)
				local still = F.of(session)
				local after = still and still.untilT - now()
				check(still ~= nil and still == on, string.format("  it is on all the way to part %d (%.1f s)", part, took), ends(from))
				print(string.format("          %.1f s of it before, %.1f after", left or -1, after or -1))
				check((after or 0) > (left or 0) - 4, "  and has as long as it had", after)
				off()
			end
			F.gauge(session, 0)
			wait(0.5)
			local got = fight(20)
			print(string.format("          20 s of blows and moves: %.0f of a hundred", got))
			check(got > 12, string.format("  part %d: it fills again", part), got)
			check(att("FormGauge") ~= nil and math.abs(att("FormGauge") - F.gauge(session)) < 12, "  and their screen is told", att("FormGauge"))
			open(string.format("  part %d: Z opens it", part), tier)
			local from = #t.h.pushes
			wait(8)
			check(F.of(session) ~= nil, "  and it stays on", ends(from))
			off()
			if part == 2 then
				for _, id in { "nullify", "command", "correct", "fracture", "authority" } do
					open("  before " .. id, tier)
					from = #t.h.pushes
					g.P.plainLeft, g.P.nextAt = 99, now() + 99
					g.P.cast(id, g.F.people())
					wait(9)
					check(F.of(session) ~= nil and att("UpForm") == tier, "  " .. id .. " leaves it on", ends(from))
					off()
				end
			end
		end
		D.leave(kai.p)
		t.wait(4)
	end
	local all: { any } = {
		{ "form", "a class's own", 0, function()
			-- (an S-rank with no upgrade yet: nobody is that at Level 600, the way down lets them in all the same)
			HL.upgrades.levelOf = function()
				return 1000
			end
			F.wake(session)
		end },
		{ "edges", "a Monarch's", 3, function()
			check(op({ op = "monarch", id = "edges", tier = 3 }) == nil, "  a Monarch")
			F.wake(session)
		end },
		{ "arch", "the Arch Monarch's, for the first time", 4, function()
			check(op({ op = "monarch", id = "edges", tier = 3 }) == nil, "  a Monarch")
			check(op({ op = "arch", to = "done", arm = true }) == nil, "  awake, from the button that gives THE SYSTEM's weapon with it")
			local worn = tostring(((session.profile.Data.life or {}).gear or {}).weapon)
			check(string.find(worn, "last_rule", 1, true) ~= nil, "  and that weapon is in the hand", worn)
			check(op({ op = "arch", to = "done", film = true }) == nil, "  awake")
		end },
	}
	for _, x in all do
		if not ONLY or ONLY == "-" or ONLY == x[1] then
			one(x[2], x[3], x[4])
		end
	end
end)
