--[[
	WHAT SHOTS AND SPELLS DO (Hunter/PlaysMagic, server/HunterLive/PlaysMagic), played as a person would:
	each scene is one move on the live server, with foes, maybe a friend, an aim that moves, keys pressed and
	let go, and what it promises is measured: what each foe took (in shares of the whole move), what was mended
	(in hundredths of their Health), where everyone ended up.
		lune run tests/magic_play_check [pattern,pattern]             only the scenes whose name fits
		AS=id,id lune run tests/magic_play_check [beats FILE]         the scene of a form, played as these moves
		lune run tests/magic_play_check beats FILE [pattern]           and what the client was told, with where
		                                                              everybody stood, for tools/vfx/play_sheet
	The scenes are in tests/magic_scenes.luau: tools/vfx/play_sheet draws the same ones.
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local Scenes = require("./magic_scenes")
local rig = Rig.new({ cframe = true })
local env, A, V3 = rig.env, rig.Abilities, rig.env.roblox.Vector3
local CF = env.Loader.globals.CFrame -- (tests/cframe: Lune's own lookAt faces backwards)
local MP = A.MovePlay
local player = rig.player
local send = env.serverLog.onServer
local FILE = process.args[1] == "beats" and process.args[2] or nil
local ONLY = if FILE then process.args[3] else process.args[1]
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil then "  (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
end
local function wanted(name: string): boolean
	for _, x in string.split(ONLY or "", ",") do
		if string.find(name, x) then
			return true
		end
	end
	return false
end

local worn = 0
-- (a B-rank mage; for a move of the fifth or sixth tier, one of the highest rank: nobody else may use it)
local function wear(rank: number)
	if worn ~= rank then
		worn = rank
		rig.dress({ class = "mage", rank = rank, kind = "typical" })
		rig.crit = env.S.HunterLive.combatOf(rig.life).critMult
		rig.st = rig.session.profile.Data.hlProg
	end
end
wear(4)
local PW = env.S.HunterLive.power
local plays = PW.plays
-- (told apart from everything else that goes on: what each play itself lands, in shares of the whole move,
-- and what it itself mends, in hundredths of their Health)
local cast: any = nil
local casts: { any } = {}
local dealt: { [any]: number }, given: { [any]: number } = {}, {}
do
	local run = plays.run
	function plays.run(c: any): boolean
		if not c.encore then
			cast = c
		end
		table.insert(casts, c)
		local apply = c.apply
		function c.apply(m: any, amount: number, ...)
			dealt[m] = (dealt[m] or 0) + amount / c.dmg
			return apply(m, amount, ...)
		end
		return run(c)
	end
	local H = PW.playHelpers
	local healPlayer, healNpc = H.healPlayer, H.healNpc
	function H.healPlayer(p: any, share: number)
		given.me = (given.me or 0) + share * 100
		return healPlayer(p, share)
	end
	function H.healNpc(r: any, share: number)
		given.friend = (given.friend or 0) + share * 100
		return healNpc(r, share)
	end
end
local plain = table.clone(A.byId.cleave)
local function put(s: any): any
	local mine = "zz_" .. s.play .. "_" .. s.form .. (s.slot or "Q") .. (s.tier or 1) .. (s.touch or "")
	if not A.byId[mine] then
		local row: any = { id = mine, name = s.name or plain.name, slot = s.slot or "Q", tier = s.tier or 1, class = "mage", group = "mage", shape = "nova", element = s.el or "mana", desc = plain.desc }
		A.MovePlays[mine] = s.play .. " " .. s.form .. (if s.touch then " " .. s.touch else "")
		A.finish(row, plain.order)
		A.MovePlays[mine] = nil
		row.job, row.words = A.SkillKit.jobOf(row), A.SkillKit.words(row)
		row.cd, row.mana, row.cast = 0.5, 1, 0
		A.byId[mine] = row
	end
	local bar = if s.beside then rig.session.profile.Data.hlBar else {}
	bar[s.slot or "Q"] = mine
	rig.session.profile.Data.hlBar = bar
	rig.st.mastery[mine] = 0
	return A.byId[mine]
end
local function foe(at: any, o: any?): any
	local m = rig.Npcs.spawnMonster(4, V3.new(3000 + at[1], 1, 3000 + at[2]), 1, "orc", true)
	pcall(function() -- (it comes up a stud or two beside the place it was given: here it stands on it)
		m.model:PivotTo(CF.new(3000 + at[1], m.model.PrimaryPart.Position.Y, 3000 + at[2]))
	end)
	m.hum.MaxHealth = o and o.hp or 1e13
	m.hum.Health = m.hum.MaxHealth
	m.def = table.clone(m.def)
	m.def.dmg = 0
	if o and o.big then
		m.boss, m.def.boss, m.def.size = true, true, 3
	end
	m.exposedUntil = 0
	return m
end
local takes = {}
local function play(s: any): any
	wear(if math.max(s.tier or 1, s.after and s.after[5] or 1) > 4 then 6 else 4)
	for _ = 1, 10 do
		env.tick(1)
	end
	for _, m in table.clone(rig.Npcs.monsters) do
		pcall(rig.Npcs.removeMonster, m)
	end
	table.clear(rig.Npcs.monsters)
	table.clear(rig.Npcs.responders)
	local ch = player.Character
	local hum = ch:FindFirstChildOfClass("Humanoid")
	ch:PivotTo(CF.new(3000, 4, 3000))
	hum.Health = hum.MaxHealth * (s.hurt or 0.4)
	local row = put(s)
	-- (`after`: another skill of theirs, used later: { t, play, form, slot, tier })
	local later = s.after and put({ play = s.after[2], form = s.after[3], slot = s.after[4] or "R", tier = s.after[5], el = s.el, beside = true })
	local foes = {}
	for i, f in s.foes or {} do
		foes[i] = foe(f, f)
	end
	local friend = nil
	if s.friend then
		friend = rig.Npcs.responder("hunter", V3.new(3000 + s.friend[1], 4, 3000 + s.friend[2]), V3.new(3000, 4, 2990))
		friend.fighter = true
		-- (a Hunter of some class or other, who has moves of their own: a heal of theirs would count as ours)
		friend.moveAt = math.huge
		friend.hum.MaxHealth, friend.hum.Health = 1000, 300
	end
	local slot = s.slot or "Q"
	local function aimAt(t: number): any
		if s.aim == false then
			return nil
		end
		local a = if type(s.aim) == "function" then s.aim(t) else s.aim or { 0, -20 }
		return { 3000 + a[1], 4, 3000 + a[2] }
	end
	local out: any = { share = {}, row = row }
	local own = {}
	local stood: { number } = {} -- (how high each stands when it stands on the floor)
	for i, m in foes do
		out.share[i] = 0
		own[i] = V3.new(3000 + s.foes[i][1], 4, 3000 + s.foes[i][2])
		stood[i] = if m.model.PrimaryPart then m.model.PrimaryPart.Position.Y else 4
	end
	out.top, out.low, out.up = {}, {}, {} -- (how far up each has been, how far down, and where it is at the end)
	local hips: { number } = {} -- (a foe that sinks into the floor stands lower: its body stays where it is)
	for i, m in foes do
		hips[i] = m.hum.HipHeight or 0
	end
	local beats, track = {}, {}
	local at = #env.serverLog.all + 1
	local stamped = at
	cast, dealt, given = nil, {}, {}
	casts = {}
	send(player, "skill", { slot = slot, aim = aimAt(0) })
	local struck = false
	for k = 1, math.floor((s.seconds or 4) * 20) do
		local t = k / 20
		if s.after and math.abs(s.after[1] - t) < 0.026 then
			out.before = PW.playHelpers.mana(player).cur
			send(player, "skill", { slot = later.slot, aim = aimAt(t) })
			out.paid = out.before - PW.playHelpers.mana(player).cur
		end
		if s.high then
			local p = ch.PrimaryPart.Position
			ch:PivotTo(CF.lookAt(V3.new(p.X, 4 + s.high(t), p.Z), V3.new(p.X, 4 + s.high(t), p.Z) + V3.new(ch.PrimaryPart.CFrame.LookVector.X, 0, ch.PrimaryPart.CFrame.LookVector.Z)))
		end
		if s.walk then
			local w = s.walk(t)
			if w then
				local y = 4 + (if s.high then s.high(t) else 0)
				local p = V3.new(3000 + w[1], y, 3000 + w[2])
				local face = aimAt(t) or { 3000, 4, 2980 }
				ch:PivotTo(CF.lookAt(p, V3.new(face[1], y, face[3] + 1e-3)))
			end
		end
		if k % 2 == 0 and s.aim ~= false then
			send(player, "skillAim", { aim = aimAt(t) })
			if cast and cast.msg.steer and t < cast.msg.steer then
				-- (while a move steers, the client turns the body to the aim)
				local here, to = ch.PrimaryPart.Position, aimAt(t)
				if math.abs(to[1] - here.X) + math.abs(to[3] - here.Z) > 1.5 then
					ch:PivotTo(CF.lookAt(here, V3.new(to[1], here.Y, to[3])))
				end
			end
		end
		for _, x in s.press or {} do
			if math.abs(x - t) < 0.026 then
				send(player, "skill", { slot = slot, aim = aimAt(t) })
			end
		end
		if s.up and math.abs(s.up - t) < 0.026 then
			send(player, "skillUp", { slot = slot, aim = aimAt(t) })
		end
		if s.hit and t % s.hit < 0.049 then
			-- (a plain blow of theirs lands on the first foe; `hitOn` says which: told the one a "lit" beat named last)
			local which = 1
			if s.hitOn then
				local lit = nil
				for i = #beats, 1, -1 do
					local d = beats[i].d
					if d.ev == "found" then
						break
					elseif d.ev == "lit" and d.to then
						local bd = 4
						for j in foes do
							local far = math.abs(own[j].X - d.to[1]) + math.abs(own[j].Z - d.to[3])
							if far < bd then
								lit, bd = j, far
							end
						end
						break
					end
				end
				which = s.hitOn(t, lit) or 0
			end
			local m = foes[which]
			if m and m.hum.Health > 0 then
				plays.onHurt(player, m, 1, true)
			end
		end
		if s.foeAt or s.still then
			for i, m in foes do
				local p = if s.foeAt then s.foeAt(i, t) elseif t < s.still then s.foes[i] else nil
				if p and m.model.PrimaryPart then
					m.model:PivotTo(CF.new(3000 + p[1], m.model.PrimaryPart.Position.Y, 3000 + p[2]))
				end
			end
		end
		if s.struck and not struck and t >= s.struck then
			struck = true
			local before = hum.Health
			env.S.HunterLive.buffs.strikePlayer(foes[1], player, hum.MaxHealth * 0.2)
			out.lost = (before - hum.Health) / (hum.MaxHealth * 0.2)
			hum.Health = before
		end
		env.tick(0.05)
		for i = stamped, #env.serverLog.all do
			local e = env.serverLog.all[i]
			-- (a friend who fights beside you says things too)
			local id = e.id or e.ability
			if (e.fx == "play" or e.fx == "ability") and (id == row.id or later and id == later.id) then
				table.insert(beats, { t = t, d = e })
			end
		end
		stamped = #env.serverLog.all + 1
		for j, m in foes do
			local pp = m.model and m.model.PrimaryPart
			if pp then
				own[j] = pp.Position
				out.up[j] = own[j].Y - stood[j] + (m.hum.HipHeight or 0) - hips[j]
				out.top[j] = math.max(out.top[j] or 0, out.up[j])
				out.low[j] = math.min(out.low[j] or 0, out.up[j])
			end
		end
		if FILE then
			local cf = ch.PrimaryPart.CFrame
			local list = {}
			for j, m in foes do
				list[j] = if m.hum.Health > 0 then { own[j].X - 3000, own[j].Z - 3000, out.up[j] } else false
			end
			local fp = friend and friend.model.PrimaryPart and friend.model.PrimaryPart.Position
			table.insert(track, { t = t, me = { cf.Position.X - 3000, cf.Position.Z - 3000, cf.LookVector.X, cf.LookVector.Z, cf.Position.Y - 4 }, foes = list, friend = if fp then { fp.X - 3000, fp.Z - 3000 } else false })
		end
	end
	out.beats = beats
	out.casts = casts
	out.later = later
	out.foes, out.at = foes, own
	out.c = cast
	for j, m in foes do
		out.share[j] = dealt[m] or 0
	end
	out.me, out.friend = given.me or 0, given.friend or 0
	local here = ch.PrimaryPart.Position
	out.here = { here.X - 3000, here.Z - 3000 }
	if friend and friend.model.PrimaryPart then
		local p = friend.model.PrimaryPart.Position
		out.friendAt = { p.X - 3000, p.Z - 3000 }
	end
	out.running = plays.running()
	out.friendGuard = friend and friend.guardMult
	if friend then
		pcall(function()
			friend.model:Destroy()
		end)
		table.clear(rig.Npcs.responders)
	end
	return out, beats, track
end

local said = #(env.warnings or {})
local n = 0
-- (AS=id,id: the scene of a form played as other moves that have it: their name, element, key and rank. What
-- is measured is told, and only that it goes off is asked)
local LIST = Scenes.list(MP)
if process.env.AS then
	LIST = {}
	for _, id in string.split(process.env.AS, ",") do
		local ab = assert(A.byId[id], "no move " .. id)
		for _, s in Scenes.list(MP) do
			if s.play == ab.play and s.form == ab.form and s.shots then
				local as = table.clone(s)
				as.name, as.class, as.el, as.slot, as.tier, as.touch = ab.name, if ab.class == "any" then s.class else ab.class, ab.element, ab.slot, ab.tier, ab.touch
				as.want, as.what, as.whose = nil, "as " .. id, { family = ab.family, group = ab.group }
				table.insert(LIST, as)
				break
			end
		end
	end
end
for _, s in LIST do
	local name = s.play .. " " .. s.form
	if not wanted(name) then
		continue
	end
	n += 1
	local r, beats, track = play(s)
	local parts = {}
	for i, x in r.share do
		table.insert(parts, string.format("%.2f", x))
	end
	local line = string.format("%-16s %-34s foes %s", name, s.what or "", table.concat(parts, " "))
	if r.me + r.friend > 0 then
		line ..= string.format("; you mend %.1f%%, they %.1f%%", r.me, r.friend)
	end
	print("        " .. line)
	if process.env.TELL then
		-- (every beat the client was told, and the move's own numbers)
		local row = {}
		for k, v in r.row do
			if type(v) == "number" then
				table.insert(row, k .. " " .. tostring(math.floor(v * 1000) / 1000))
			end
		end
		table.sort(row)
		print("          " .. table.concat(row, ", "))
		for _, b in beats do
			if b.d.fx == "play" then
				print(string.format("          %.2f %s %s", b.t, tostring(b.d.ev), if b.d.at then string.format("at %.0f %.0f", b.d.at[1] - 3000, b.d.at[3] - 3000) else ""))
			end
		end
	end
	local off = false
	for _, c in r.casts do
		off = off or c.ab.id == r.row.id
	end
	if not off then
		check(false, name .. ": the move itself goes off", if r.c then r.c.ab.id else "nothing did")
	end
	if s.want then
		for _, w in s.want(r) do
			check(w[1], name .. ": " .. w[2], (if w[3] ~= nil then "it was " .. tostring(w[3]) .. "; " else "") .. line)
		end
	end
	if s.whose then -- (what it is thrown with says what it looks like; not on the row itself: only who holds one may use it)
		r.row = table.clone(r.row)
		r.row.family, r.row.group = s.whose.family, s.whose.group
	end
	if FILE and s.shots then
		table.insert(takes, { play = s.play, form = s.form, row = r.row, later = r.later, beats = beats, track = track, class = s.class, shots = s.shots, words = s.words, eye = s.eye, look = s.look, big = s.big, name = s.name })
	end
end
local bad = {}
for i = said + 1, #(env.warnings or {}) do
	if string.find(env.warnings[i], "Plays", 1, true) or string.find(env.warnings[i], "ability", 1, true) then
		bad[env.warnings[i]] = true
	end
end
local list = {}
for w in bad do
	table.insert(list, w)
end
check(#list == 0, n .. " scenes, none with an error", table.concat(list, " | "))
if FILE then
	require("@lune/fs").writeFile(FILE, require("@lune/serde").encode("json", takes))
end
print(if failed == 0 then "\nmagic_play_check: all good" else "\nmagic_play_check: " .. failed .. " failed")
process.exit(if failed == 0 then 0 else 1)
