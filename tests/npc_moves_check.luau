--!nocheck
--[[
	THE MOVES OF THE ONES WHO COME WITH YOU (server/HunterLive/AllyMoves), every one of them:
		lune run tests/npc_moves_check
	1. each move any NPC Hunter can have (every class, subclass, rank and upgrade) runs from start to end
	   as it plays, with no fault, and leaves nothing running
	2. beside you: no foe of yours is pulled, thrown, lifted or swapped by any of them, and you aren't moved
	3. what a move deals comes near what it was asked to; none runs away with the fight
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new({ cframe = true })
local env = rig.env
local S, V3, CF = env.S, env.roblox.Vector3, env.roblox.CFrame
local Npcs = S.HunterLive.npcs
local Allies = env.Loader.require(env.server.HunterLive.Allies)
local Moveset = env.Loader.require(env.shared.Hunter.NpcMoveset)
local Subs = env.Loader.require(env.shared.Hunter.Subclasses)
local own = Allies.own
assert(own.build(), "the plays are not there yet")
local fails = 0
local function check(ok, what, more)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or not more then "" else "\n        " .. more))
	fails += if ok then 0 else 1
end
local function list(t, n)
	return table.concat(table.move(t, 1, math.min(n or 8, #t), 1, {}), "\n        ") .. (if #t > (n or 8) then "\n        (+" .. #t - (n or 8) .. " more)" else "")
end

-- every move any of them can have
local all, seen, forms = {}, {}, {}
for _, class in { "fighter", "tanker", "assassin", "ranger", "mage", "healer" } do
	for rank = 1, 6 do
		for _, s in table.move(Subs.byClass[class], 1, #Subs.byClass[class], 2, { false }) do
			local id = s and s.id or nil
			for _, tier in if rank == 6 and id then { 0, 1, 2, 3 } else { 0 } do
				for _, ab in Moveset.pick(class, id, rank, tier) do
					if not seen[ab.id] then
						seen[ab.id] = true
						table.insert(all, { class = class, ab = ab })
					end
				end
			end
		end
	end
end
table.sort(all, function(a, b)
	return a.ab.id < b.ab.id
end)

rig.dress({ class = "fighter", rank = 4, kind = "typical" })
local player = rig.player
local function wait(seconds)
	for _ = 1, math.ceil(seconds / 0.25) do
		env.tick(0.25)
	end
end
-- a place with somebody of theirs and three foes that never fall
local LANES = 8
local lanes = {}
for i = 1, LANES do
	local at = V3.new(3000 + i * 160, 0, 3000)
	local r = Npcs.hunters.friendly(4, "fighter", at + V3.new(0, 0, 9), {})
	r.fighter = false -- (it does what this says, and nothing by itself)
	local foes = {}
	for k = 1, 3 do
		local m = Npcs.spawnMonster(4, at + V3.new((k - 2) * 5, 1, if k == 2 then 0 else -4), 1, "orc", true)
		m.hum.MaxHealth, m.hum.Health = 1e13, 1e13
		m.def = table.clone(m.def)
		m.def.dmg, m.def.speed = 0, 0
		foes[k] = m
	end
	lanes[i] = { at = at, r = r, foes = foes }
end
wait(0.5)
local function put(l, near)
	l.r.model:PivotTo(CF.lookAt(l.at + V3.new(0, 3, if near then 6 else 16), l.at + V3.new(0, 3, 0)))
	for k, m in l.foes do
		local mr = m.model.PrimaryPart
		m.model:PivotTo(CF.new(l.at + V3.new((k - 2) * 5, mr.CFrame.Position.Y, if k == 2 then 0 else -4)))
		m.stunUntil, m.airUntil, m.slowUntil = nil, nil, nil
		m.hum.Health = 1e13
	end
	l.r.hum.Health = l.r.hum.MaxHealth
	l.r.knocked, l.r.owed, l.r.busyUntil, l.r.ride = nil, 0, nil, nil
end
local function run(moves, beside)
	local faults, moved, runs, left, shares = {}, {}, 0, {}, {}
	local i = 1
	while i <= #moves do
		local going = {}
		for k = 1, LANES do
			local x = moves[i]
			i += 1
			if not x then
				break
			end
			local l = lanes[k]
			local w = own.wantOf(x.ab)
			put(l, w.near or beside)
			l.r.class = x.class
			if not w.never and not (beside and (w.moves or w.wall)) then
				going[k] = { x = x, l = l, warned = #env.warnings }
				if beside and k == 1 then
					player.Character:PivotTo(CF.new(l.at + V3.new(7, 3, 3)))
				end
				local was = {}
				for n, m in l.foes do
					was[n] = m.model.PrimaryPart.CFrame.Position
				end
				going[k].was = was
				local pos = l.r.model.PrimaryPart.CFrame.Position
				local o = { now = env.Loader.globals.os.clock(), class = x.class, target = l.foes[2], tp = was[2], pos = pos, dist = (was[2] - pos).Magnitude, base = 100 }
				local ok, c = pcall(own.go, l.r, x.ab, o, 1000)
				going[k].c = c
				if not ok then
					table.insert(faults, x.ab.id .. ": " .. tostring(c))
				end
				runs += 1
			end
			if beside then
				break -- (one at a time: there is one of you)
			end
		end
		-- (beside you the first two seconds and a half say it: what it does to a foe it does by then)
		for _ = 1, if beside then 10 else 60 do
			env.tick(0.25)
			for _, l in lanes do
				own.busy(l.r, env.Loader.globals.os.clock())
			end
			if own.plays.running() == 0 then
				break
			end
		end
		wait(0.75)
		for k, g in going do
			local label = string.format("%s (%s %s)", g.x.ab.id, tostring(g.x.ab.play or g.x.ab.shape), tostring(g.x.ab.form or ""))
			for n = g.warned + 1, #env.warnings do
				if string.find(env.warnings[n], "Plays]") or string.find(env.warnings[n], "AllyMoves") or string.find(env.warnings[n], "failed") then
					table.insert(faults, label .. " or beside it: " .. env.warnings[n])
				end
			end
			if own.plays.running() > 0 and not beside then
				table.insert(left, label)
			end
			if g.c and not g.c.none then
				table.insert(shares, { label, (g.c.dealt or 0) / 1000 })
			end
			if beside then
				for n, m in g.l.foes do
					local off = m.model.PrimaryPart.CFrame.Position - g.was[n]
					if math.max(math.abs(off.X), math.abs(off.Y), math.abs(off.Z)) > 1 then
						table.insert(moved, string.format("%s: foe %d by %.1f", label, n, off.Magnitude))
					end
				end
				local me = player.Character.PrimaryPart.CFrame.Position - (g.l.at + V3.new(7, 3, 3))
				if V3.new(me.X, 0, me.Z).Magnitude > 1 then
					table.insert(moved, label .. ": YOU")
				end
			end
		end
		for _, l in lanes do
			own.drop(l.r)
		end
		wait(0.25)
	end
	return faults, moved, runs, left, shares
end

local part = process.args[1] or "all"
if part ~= "2" then
	local moves = {}
	local from, to = tonumber(process.args[2]) or 1, tonumber(process.args[3]) or #all
	for i = from, math.min(to, #all) do
		table.insert(moves, all[i])
	end
	local faults, _, runs, left, shares = run(moves, false)
	check(#faults == 0, string.format("%d of %d moves run from start to end, as they play", runs, #all), list(faults))
	check(#left == 0, "and leave nothing running", list(left))
	local none, much, sum = {}, {}, 0
	for _, x in shares do
		sum += x[2]
		if x[2] > 6.5 then
			table.insert(much, string.format("%s: %.1f times", x[1], x[2]))
		elseif x[2] == 0 then
			table.insert(none, x[1])
		end
	end
	check(#much == 0, string.format("on three foes a move deals %.2f of what one takes; none runs away with it", sum / math.max(1, #shares)), list(much))
	print(string.format("        deal nothing (shields, songs, a counter nobody struck): %d", #none))
	if process.args[4] then
		print("        " .. list(none, 80))
	end
end
if part ~= "1" then
	-- (one of each kind and form)
	local moves = {}
	for _, x in all do
		local key = (x.ab.play or x.ab.shape or "?") .. "/" .. tostring(x.ab.form)
		if not forms[key] then
			forms[key] = true
			table.insert(moves, x)
		end
	end
	local faults, moved, runs, left = run(moves, true)
	check(#faults == 0 and #left == 0, string.format("%d kinds of move beside you", runs), list(faults))
	check(#moved == 0, "none of them moves you, or what you fight", list(moved))
end
if fails > 0 then
	process.exit(1)
end
print("npc_moves_check: they fight with real moves, and yours stays yours.")
