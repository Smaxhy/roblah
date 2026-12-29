--!nocheck
--[[
	WHAT EACH SUBCLASS IS WORTH, ON THE LIVE SERVER (docs/BALANCE.md, "Each path"): every one of them fights the
	same three fights with the hands of somebody who knows the class (blows without a pause, each move as soon as
	its rest and its MP allow, close or far as the class wants it), and what the foes lost is counted: what they
	lose themselves, so whoever or whatever took it (a companion, one who was raised, a wound that burns on).
		hall        eight of a Gate's own monsters round them, a new one for each that falls (their real Health)
		guardian    one with a guardian's body that doesn't fall, for a minute
		boss        a boss's, the same
		lune run tools/bench/subclasses [sub,sub|class|all] [up=1..3] [rank=6] [hall,guardian,boss] [seconds=60] [times=1] [json=out.json]
	TRACE=1 in front: how much of it was plain blows, and how much each move did (by the last one cast).
	A Gravecaller comes to a guardian and a boss as they would in a Gate: with those they raised on the way (to the
	boss with the guardian, too).
	The foes hit back; the Hunter is healed (this measures what they do, not how long they stand).
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local pick, opt, fights = nil, { up = 0, rank = 6, seconds = 60, times = 1 }, nil
for _, a in process.args do
	if a == "--" then
		continue
	end
	local k, v = string.match(a, "^(%w+)=(.+)$")
	if k then
		opt[k] = tonumber(v) or v
	elseif string.find(a, "hall") or string.find(a, "guardian") or string.find(a, "boss") then
		fights = a
	else
		pick = a
	end
end
local R = require("../../tests/sub_rig").new()
local env, V3, PW, Subs = R.env, R.V3, R.PW, R.Subs
local player, session = R.player, R.session
local U = PW.risen
local SKIP = process.env.SKIP or ""
local function want(name)
	return fights == nil or string.find(fights, name, 1, true) ~= nil
end
-- (Lune's own CFrame.lookAt faces backwards)
local function facing(at, dir)
	return R.CF.new(at) * R.CF.Angles(0, math.atan2(-dir.X, -dir.Z), 0)
end
-- (a hall's own monsters: their rank's Health in a Gate, server/HunterLive/Dungeon)
local COMMON = (function()
	local M = env.Loader.require(env.shared.Hunter.Monsters)
	local TUNE = env.Loader.require(env.server.HunterLive.Dungeon).TUNING
	return M.RANK_HP[opt.rank] * TUNE.CURVE_HP[opt.rank]
end)()
print(string.format("(one of a hall's monsters: %.0f Health)", COMMON))
local BIG = 1e7 -- (Health is kept as a short number: more than this and a small wound is lost in it)
local function cools()
	return PW.playHelpers.cools[player] or {}
end
local function send(name, d)
	env.serverLog.onServer(player, name, d)
end
local function ring(i, n, r)
	local a = i / n * math.pi * 2
	return V3.new(math.cos(a) * r, 0, math.sin(a) * r)
end
-- one fight: { dps, felled a minute, what share of it others did, the biggest single loss of a tick }
local function fight(sub, how, LONG)
	R.be(sub, opt.up, opt.rank)
	local class = Subs.byId[sub].class
	local grave = U and U.is and U.is(session) or sub == "gravecaller"
	local lost, fell, top = 0, 0, 0
	local foes = {} -- { m, was }
	local function add(at, o)
		o.rank = opt.rank
		local m = R.foe(at, o)
		if o.real then
			local x = R.Npcs.spawnMonster(opt.rank, R.HOME + V3.new(500, -3, 500), 1, o.kind or "orc", true)
			m.hum.MaxHealth, m.hum.Health = COMMON, COMMON
			m.def.dmg = x.def.dmg
			R.Npcs.removeMonster(x)
		end
		table.insert(foes, { m = m, was = m.hum.Health })
		return m
	end
	local KINDS = { "orc", "wolf", "goblin" }
	local made = 0
	local function fresh()
		made += 1
		local kind = KINDS[made % #KINDS + 1]
		local ok = pcall(add, ring(made * 2.4, 6.283, 13 + made % 5), { real = true, kind = kind })
		if not ok then
			add(ring(made * 2.4, 6.283, 13 + made % 5), { real = true })
		end
	end
	local function count()
		for i = #foes, 1, -1 do
			local f = foes[i]
			local now = math.max(0, f.m.hum.Health)
			local d = f.was - now
			if d > 0 then
				lost += d
				top = math.max(top, d)
			end
			if how ~= "hall" and not f.pre then
				f.m.hum.Health = f.m.hum.MaxHealth
				now = f.m.hum.MaxHealth
			end
			f.was = now
			if now <= 0 or not f.m.model.Parent then
				table.remove(foes, i)
				fell += 1
			end
		end
	end
	if grave and how ~= "hall" then
		-- (the halls before it)
		for i = 1, 14 do
			local m = R.foe(ring(i, 14, 9), { kind = if i % 2 == 0 then "orc" else "wolf", hp = 1000, rank = opt.rank })
			R.kill(m)
		end
		if how == "boss" then
			-- (and that Gate's guardian)
			R.kill(R.foe(V3.new(4, 0, -8), { kind = "orc", hp = 1000, rank = opt.rank, mid = true }))
		end
		R.tick(0.4)
		R.S.handlers.hwRaise(player, session, {})
		R.clear()
		R.tick(1.5)
	end
	if how == "hall" then
		for _ = 1, 8 do
			fresh()
		end
	else
		local m = add(V3.new(0, 0, -9), { hp = BIG, boss = how == "boss", mid = how == "guardian", kind = "orc", dmg = nil })
		local x = R.Npcs.spawnMonster(opt.rank, R.HOME + V3.new(500, -3, 500), 1, "orc", true)
		m.def.dmg = x.def.dmg
		R.Npcs.removeMonster(x)
	end
	lost, fell, top = 0, 0, 0
	local mana = PW.playHelpers.mana(player)
	mana.cur = mana.max
	table.clear(cools())
	local next = { Q = 0.3, E = 0.9, R = 2.1, G = 3, T = 1.5 }
	local t, raised = 0, 0
	local theirs0 = U and U.dealt or 0
	local by, casts, onHurt, first = {}, {}, PW.plays.onHurt, #env.serverLog.all + 1
	if process.env.TRACE then
		function PW.plays.onHurt(who, it, amount, basic)
			local key = "blows"
			if not basic then
				for k = #env.serverLog.all, first, -1 do
					local e = env.serverLog.all[k]
					if e.fx == "ability" then
						key = e.ability
						break
					end
				end
			end
			by[key] = (by[key] or 0) + amount
			return onHurt(who, it, amount, basic)
		end
	end
	local looked = 0
	while t < LONG do
		if grave and process.env.TRACE and t >= looked then
			looked = t + 5
			local st = U.of(player)
			local up, near, hp = 0, 0, 0
			for _, r in st.list do
				if r.body and not r.fallen then
					up += 1
					hp += r.hum.Health / r.hum.MaxHealth
					local p = r.model.PrimaryPart and foes[1] and foes[1].m.model.PrimaryPart
					if p and (p.Position - r.model.PrimaryPart.Position).Magnitude < 14 then
						near += 1
					end
				end
			end
			print(string.format("        %2.0f s: %d of %d stand, %d by it, Health %.0f%%, they did %.0f a second", t, up, #st.list, near, hp / math.max(1, up) * 100, ((U.dealt or 0) - theirs0) / math.max(1, t)))
		end
		R.hum.Health = R.hum.MaxHealth
		-- (whom they fight: the nearest)
		local it, near = nil, math.huge
		for _, f in foes do
			local p = f.m.model.PrimaryPart
			local d = p and (p.Position - R.root.Position).Magnitude or math.huge
			if d < near then
				it, near = p, d
			end
		end
		local aim = { R.root.Position.X, 4, R.root.Position.Z - 7 }
		if it then
			local off = V3.new(it.Position.X - R.root.Position.X, 0, it.Position.Z - R.root.Position.Z)
			local far = off.Magnitude
			if far <= 0.5 then
				off, far = V3.new(0, 0, -0.6), 0.6 -- (they stand in each other: a step back)
			end
			do
				local least, most = if class == "ranger" then 20 else 3.5, if class == "ranger" then 60 else 7
				local step = if far > most then math.min(far - most + 1, 6) elseif far < least then -math.min(least + 2 - far, 6) else 0
				local at = R.root.Position + off.Unit * step
				-- (a Ranger doesn't walk away for ever)
				if (at - R.HOME).Magnitude > 90 then
					at = R.root.Position
				end
				R.root.CFrame = facing(V3.new(at.X, 4, at.Z), off.Unit)
			end
			aim = { it.Position.X, 4, it.Position.Z }
		end
		send("attack", { aim = aim })
		for _, slot in { "Q", "E", "R", "T", "G" } do
			if t >= next[slot] and player.Character:GetAttribute("AbilityId" .. slot) and not string.find(SKIP, slot, 1, true) then
				local was = cools()[slot]
				send("skill", { slot = slot, aim = aim })
				next[slot] = t + (if cools()[slot] ~= was then 1 else 0.8)
			end
		end
		if grave and U and t >= raised then
			raised = t + 1
			R.S.handlers.hwRaise(player, session, {})
		end
		R.tick(0.2)
		t += 0.2
		count()
		if how == "hall" then
			while #foes < 8 do
				fresh()
			end
		end
	end
	PW.plays.onHurt = onHurt
	if process.env.TRACE then
		for i = first, #env.serverLog.all do
			local e = env.serverLog.all[i]
			if e.fx == "ability" then
				casts[e.ability] = (casts[e.ability] or 0) + 1
			end
		end
		print(sub .. ", " .. how)
		local keys = {}
		for id in by do
			table.insert(keys, id)
		end
		table.sort(keys, function(a, b)
			return by[a] > by[b]
		end)
		for _, id in keys do
			print(string.format("        %-34s x%-3d %7.0f a second, %6.0f a cast", id, casts[id] or 0, by[id] / LONG, by[id] / math.max(1, casts[id] or 0)))
		end
	end
	return { dps = lost / LONG, fell = fell / LONG * 60, theirs = if lost > 0 and U then ((U.dealt or 0) - theirs0) / lost else 0, top = top }
end
local rows = {}
local list = {}
for _, s in Subs.list do
	if s.monarch and (not pick or pick == "all" or s.class == pick or string.find("," .. pick .. ",", "," .. s.id .. ",", 1, true)) then
		table.insert(list, s)
	end
end
for _, s in list do
	local row = { sub = s.id, class = s.class }
	local line = string.format("%-15s %-9s", s.id, s.class)
	for _, how in { "hall", "guardian", "boss" } do
		if want(how) then
			local got = {}
			for i = 1, opt.times do
				got[i] = fight(s.id, how, opt.seconds)
			end
			table.sort(got, function(a, b)
				return a.dps < b.dps
			end)
			local g = got[math.ceil(#got / 2)]
			row[how] = g
			line ..= string.format("  %s %7.0f/s%s%s", how, g.dps, if how == "hall" then string.format(" %4.1f felled a minute", g.fell) else "", if g.theirs > 0 then string.format(" (theirs %2.0f%%)", g.theirs * 100) else "")
		end
	end
	print(line)
	table.insert(rows, row)
end
if opt.json then
	fs.writeFile(opt.json, serde.encode("json", rows))
end
process.exit(0)
