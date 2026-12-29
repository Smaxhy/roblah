--[[
	HOW OFTEN THE CITY INTERRUPTS YOU (server/HunterLive/CityVoice, Events, Pacing and everything
	that starts by itself). One Hunter walks the plaza for an hour of the city's own timetable.
		lune run tests/city_pace_check [rank 1..6 = 5] [minutes = 60] [list | arc]
	  arc: from 40 minutes before an island's arc until it is over, for a Hunter who says no to it
	  one big thing at a time, and a quiet stretch after each
	  at most one interruption in four and a half minutes, none of them in a fight
	  nothing the city does by itself comes as a toast; the rest is in the news
	  what starts fits the Hunters who are there
	Before (24 December): 10 events in an hour, 63 toasts and 10 cutscenes and calls for one new Hunter.
]]
local process = require("@lune/process")
local RANK = tonumber(process.args[1]) or 5
local MIN = tonumber(process.args[2]) or 60
local LIST = process.args[3] == "list"
local ARC = process.args[3] == "arc"
local Rig = require("./work_rig")

Rig.run("city_pace_check", { hunters = { { "Mina", 501, RANK, "fighter" } }, maxSeconds = 20000, natural = true }, function(t)
	local S, check = t.S, t.check
	local E, Voice = S.HunterLive.events, S.HunterLive.voice
	local CV = t.h.require(t.h.serverRoot.HunterLive.CityVoice)
	local p = t.who[1]
	t.walk(p)
	local V = t.Vector3
	local plaza = t.h.require(t.h.serverRoot.HunterLive.Map).marks.plaza + V.new(0, 4, 0)
	t.wait(10)
	-- (the islands' calendar is the real UTC clock: pinned to the quiet between two arcs, or to one)
	local isles = S.HunterLive.arcs.islands
	local arcAt = isles.data.at(isles.now(), isles.clock).next.t0
	isles.shift += (if ARC then arcAt - 40 * 60 else arcAt - 4 * 3600) - isles.now()
	local about, inArc, inGates = {}, {}, 0
	local last = t.mark()
	local seen, started, both, gates, nGates = {}, {}, 0, {}, 0
	local most, sum, n = 0, 0, 0
	local notes, toasts, cines, cards, alerts, fightNotes = {}, {}, {}, {}, 0, 0
	for s = 1, MIN * 30 do
		t.wait(2)
		-- (walks about the plaza; out of trouble, and in it now and then)
		if s % 5 == 0 then
			local a = s / 25
			t.put(p.p, plaza + V.new(math.cos(a) * 150, 0, math.sin(a) * 150))
			local h = p.p.Character:FindFirstChildOfClass("Humanoid")
			if h then
				h.Health = h.MaxHealth
			end
		end
		local live, big = 0, 0
		for _, ev in E.list do
			if ev.state == "running" then
				live += 1
				big += if ev.director or E.BIG[ev.kind] then 1 else 0
				if not seen[ev] then
					seen[ev] = { at = s * 2, kind = ev.kind, rank = ev.rank, big = ev.director or E.BIG[ev.kind] or false }
					table.insert(started, seen[ev])
					if isles.hush() > 0 then
						table.insert(inArc, seen[ev])
					end
				end
				seen[ev].till = s * 2
			end
		end
		both = math.max(both, big)
		for _, inc in S.HunterLive.incidents do
			live += 1
			if not gates[inc] then
				gates[inc] = true
				nGates += 1
				inGates += if isles.hush() > 0 then 1 else 0
			end
		end
		most = math.max(most, live)
		sum += live
		n += 1
		for i = last + 1, #t.h.pushes do
			local e = t.h.pushes[i]
			local d = e.payload
			if e.player == p.p and type(d) == "table" then
				local x = { at = s * 2, d = d }
				if d.arcCall or d.arcEnd or d.notice and string.sub(tostring(d.notice.key), 1, 4) == "arc:" then
					table.insert(about, x)
				end
				if d.notice then
					if d.notice.level == "important" then
						table.insert(notes, x)
					elseif d.notice.level == "fight" then
						fightNotes += 1
					end
				elseif d.toast then
					table.insert(toasts, x)
				end
				if d.fx == "cine" then
					table.insert(cines, x)
				elseif d.arcCall then
					table.insert(cards, x)
				elseif d.gateAlert and not d.gateAlert.quiet then
					alerts += 1
					table.insert(notes, x)
				end
			end
		end
		last = #t.h.pushes
	end
	print(string.format("  rank %d, %d minutes: %d events, %d Gates; at once %d at most, %.1f on average", RANK, MIN, #started, nGates, most, sum / n))
	print(string.format("  sent to one Hunter: %d notices (%d of them Gate alerts), %d about a fight they were in, %d toasts, %d cutscenes, %d cards", #notes, alerts, fightNotes, #toasts, #cines, #cards))
	for _, e in started do
		print(string.format("    %4d to %4d  %s (rank %d)", e.at, e.till, e.kind, e.rank))
	end
	for _, x in notes do
		local m = x.d.notice or x.d.gateAlert
		print(string.format("    %4d  NOTICE %s: %s", x.at, tostring(m.title), string.sub(tostring(m.text), 1, 120)))
	end
	for _, x in toasts do
		print(string.format("    %4d  TOAST %s", x.at, string.sub(tostring(x.d.toast), 1, 120)))
	end
	if LIST then
		for _, x in cines do
			print(string.format("    %4d  CUTSCENE %s %s", x.at, tostring(x.d.kind), tostring(x.d.title)))
		end
	end
	local hours = MIN / 60
	if ARC then
		local small, big = 0, 0
		for _, e in inArc do
			if e.kind ~= "saltwind" and e.kind ~= "jeju" then
				small += 1
				big += if E.BIG[e.kind] then 1 else 0
			end
		end
		print(string.format("  while the arc held the big things back: %d of the city's own events, %d Gates; about the arc: %d messages", small, inGates, #about))
		check(#about == 2, "about the arc: the news, and one offer; after a no, nothing", #about)
		check(big == 0, "no world boss, hunt or invasion while it runs", big)
		check(small >= 1 and inGates >= 4, "the city goes on for whoever stays: its Gates and its small events", small .. " / " .. inGates)
	end
	check(both <= 1, "one big thing at a time", both)
	-- (the Monarch comes by the clock, at half past: before it no street event STARTS for a while, Invasion/Config
	-- streetHush, so the last one is over; the whole quiet stretch is for what the city starts by itself)
	local quiet, fits, before = math.huge, true, math.huge
	local prev = nil
	for _, e in started do
		if e.big then
			if prev then
				if e.kind == "monarch" then
					before = math.min(before, e.at - prev.till)
				else
					quiet = math.min(quiet, e.at - prev.till)
				end
			end
			prev = e
			fits = fits and e.rank <= RANK + 1 and e.rank >= RANK - 2
		end
	end
	check(quiet >= E.cfg.quiet - 15, string.format("and at least %d minutes of quiet after each", math.floor(E.cfg.quiet / 60)), quiet)
	check(before >= 30, "nothing else is still going on when a Monarch comes", before)
	check(#started <= math.ceil(5 * hours), "a handful of events an hour", #started)
	check(fits, "each fits the Hunters who are there")
	local close = math.huge
	for i = 2, #notes do
		close = math.min(close, notes[i].at - notes[i - 1].at)
	end
	check(close >= CV.GAP - 4, string.format("never two interruptions within %d seconds", CV.GAP), close)
	check(#notes + #cards <= math.ceil(MIN * 60 / CV.GAP), "at most one in four and a half minutes", #notes + #cards)
	check(#toasts == 0, "nothing the city does by itself comes as a toast", #toasts)
	-- a fight: nothing gets through but the fight's own
	do
		local w = Voice
		t.wait(1)
		w.last[p.p] = nil
		local m = t.mark()
		S.HunterLive.lastHurt[p.p] = { t = t.h.now and t.h.now() or require("./loader").globals.os.clock() }
		local told = w.tell({ key = "x", title = "X", text = "A test", big = true })
		check(told[p.p] == nil and #t.fxTo(p.p, "notice", m) == 0, "in a fight: nothing")
		S.HunterLive.lastHurt[p.p] = nil
		t.wait(CV.CALM + 1)
		told = w.tell({ key = "x", title = "X", text = "A test", big = true })
		check(told[p.p] == true and w.tell({ key = "y", title = "Y", text = "Another", big = true })[p.p] == nil, "out of it: one, and the next one waits")
		w.last[p.p] = nil
		check(w.tell({ key = "z", title = "Z", text = "Too far", at = plaza + V.new(3000, 0, 0) })[p.p] == nil, "nothing for what is far away")
		check(w.tell({ key = "z", title = "Z", text = "Not theirs", rank = if RANK >= 4 then 1 else 6, big = true })[p.p] == nil, "nor for a rank that isn't theirs")
	end
end)
