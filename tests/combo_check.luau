--[[
	THE STRINGS (Hunter/ComboStrings, client/StringMoves, client/BlowSteer): every weapon has its named
	strings with their poses, a well-timed press is never lost, mashing gives the weak blow, and
	playing the strings beats mashing for every class: faster and safer.
		lune run tests/combo_check [--report]
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("./loader")
Loader.globals = { Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, game = { GetService = function()
	error("none")
end } }
local fails = 0
local function check(ok: any, what: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	if not ok then
		fails += 1
	end
end
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local S = Loader.require(shared.Hunter.ComboStrings)
local G = Loader.require(shared.Hunter.WeaponGrips)
local WF = Loader.require(shared.Hunter.WeaponFeel)
local Moves = Loader.require(client.WeaponMoves)

-- ── the tree ──
print("the strings")
do
	local bad, names, sets = {}, {}, {}
	for _, f in G.FAMILY_LIST do
		local tree, seen, purposes = S.of(f), {}, {}
		local n = 0
		for _, path in { "LH", "LLH", "LLLH", "HH" } do
			local m = tree[path]
			if not m or not m.name or not S.DOES[m.does] then
				table.insert(bad, f .. " " .. path)
				continue
			end
			n += 1
			if seen[m.id] then
				table.insert(bad, f .. ": " .. m.id .. " twice")
			end
			seen[m.id] = true
			purposes[m.does] = true
			names[m.name] = true
			local clip = Moves.string(m.id, m.tempo)
			if not clip then
				table.insert(bad, f .. " " .. m.id .. ": no poses")
			elseif math.abs(clip.total - m.total) > 0.002 or math.abs(clip.hit - (if m.id == "rainShot" then m.hit else m.hits[1][1])) > 0.002 then
				table.insert(bad, string.format("%s %s: drawn %.3f of %.3f, landed %.3f of %.3f", f, m.id, clip.hit, clip.total, m.hits[1][1], m.total))
			elseif clip.beats and #clip.beats ~= #m.hits then
				table.insert(bad, f .. " " .. m.id .. ": beats")
			end
			local share = 0
			for i, h in m.hits do
				share += h[2]
				if clip and clip.beats and clip.beats[i] and math.abs(clip.beats[i].hit - h[1]) > 0.002 then
					table.insert(bad, f .. " " .. m.id .. " beat " .. i)
				end
			end
			if math.abs(share - 1) > 1e-6 then
				table.insert(bad, f .. " " .. m.id .. ": shares " .. share)
			end
		end
		local kinds = 0
		for _ in purposes do
			kinds += 1
		end
		if n < 4 or kinds < 3 or tree.LLH.does ~= "launch" or tree.HH.does ~= "break" then
			table.insert(bad, f .. ": purposes")
		end
		sets[(tree.LH.id .. tree.LLH.id .. tree.LLLH.id .. tree.HH.id)] = true
		for _, path in { "^L", "^LL", "^H", "D", "C", "CL", "CH" } do
			local m = tree[path]
			local clip = m and Moves.string(m.id, m.tempo)
			if not clip or math.abs(clip.total - m.total) > 0.002 or math.abs(clip.hit - m.hits[1][1]) > 0.002 then
				table.insert(bad, f .. " " .. path)
			end
		end
	end
	local n, k = 0, 0
	for _ in names do
		n += 1
	end
	for _ in sets do
		k += 1
	end
	check(#bad == 0, string.format("%d families each have four named strings, posed, landing when the server lands them (%d names, %d different sets), and the air, dash and counter blows", #G.FAMILY_LIST, n, k), table.concat(bad, "; "))
	-- (no two moves are the same picture)
	local poses, same = {}, {}
	for id, src in Moves.STRINGS do
		local q = src.keys[src.hit]
		local sig = {}
		for _, part in { "r", "ra", "la", "legs" } do
			for _, v in q[part] or {} do
				table.insert(sig, v)
			end
		end
		for other, s2 in poses do
			local d = 0
			for i = 1, math.min(#sig, #s2) do
				d += math.abs(sig[i] - s2[i])
			end
			if d < 60 then
				table.insert(same, id .. "/" .. other)
			end
		end
		poses[id] = sig
	end
	check(#same == 0, "no two endings strike the same pose", table.concat(same, "; "))
end

-- ── playing it: what a hand on the mouse gets ──
-- policy(now, st, last) -> input? called every 1/60 s; the client's own rules (one or two kept presses)
local function play(family: string, seconds: number, policy: (number, any, any) -> string?, o: any?): any
	o = o or {}
	local st = S.new()
	local line: { any } = {}
	local log, early = {}, 0
	local now, last = 100, nil
	local stop = now + seconds
	local launchedAt = -10
	while now < stop do
		-- (a blow that lands)
		for _, b in log do
			if not b.told and now >= b.at + b.m.last then
				b.told = true
				local up = b.m.does == "launch" and not o.boss
				if st.path == b.m.path then
					S.landed(st, b.m, now, true, up)
				end
				if up then
					launchedAt = now
				end
				if b.m.fin and not b.m.light then
					b.flow = S.varied(st, b.m.path, now)
				elseif b.m.fin then
					b.flow = S.varied(st, b.m.path, now)
				end
			end
		end
		local input = policy(now, st, last)
		if input then
			local how = S.press(st, input, now)
			if how == "early" then
				early += 1
			end
			local p = line[#line]
			if p and (p == input or #line >= 2) then
				line[#line] = input
			else
				table.insert(line, input)
			end
		end
		local head = line[1]
		if head and now >= S.readyAt(st, family, head, 1, nil, {}) - 1e-6 then
			table.remove(line, 1)
			local m = S.next(st, family, head, now, 1, nil, { flail = head == "L" and S.mashing(st, now) })
			last = { at = now, m = m, flow = S.flow(st, now) }
			table.insert(log, last)
		end
		now += 1 / 60
	end
	return { log = log, early = early }
end
local function mash(rate: number)
	local due = 0
	return function(now: number): string?
		if now >= due then
			due = now + 1 / rate
			return "L"
		end
		return nil
	end
end
-- plays the strings given, one after another, each press `late` seconds after its blow landed
local function strings(list: { string }, late: number)
	local i, k, asked = 1, 0, nil
	local want = 0
	return function(now: number, st: any, last: any): string?
		local due = if last then last.at + last.m.last + late else now
		if now < due or asked == last and k > 0 then
			return nil
		end
		k += 1
		if k > #list[i] then
			i, k = i % #list + 1, 1
		end
		asked = last
		want += 1
		return string.sub(list[i], k, k)
	end
end

print("\ntiming")
do
	local lost = {}
	for _, f in { "daggers", "sword", "axe", "greatsword", "longbow", "staff" } do
		for _, late in { -0.08, 0, 0.1, 0.3, 0.55 } do
			local want = { "L", "LL", "LLH", "L", "LL", "LLL", "LLLH", "L", "LH" }
			local r = play(f, 14, strings({ "LLH", "LLLH", "LH" }, late), { boss = true })
			for i, w in want do
				if not r.log[i] or r.log[i].m.path ~= w then
					table.insert(lost, string.format("%s %+.2f: blow %d %s for %s", f, late, i, r.log[i] and r.log[i].m.path or "none", w))
					break
				end
			end
		end
	end
	check(#lost == 0, "a press from just before the blow lands to well after it always carries the string on", table.concat(lost, "; "))
	local function flails(rate: number): number
		local r = play("sword", 20, mash(rate))
		local n = 0
		for _, b in r.log do
			if b.m.flail then
				n += 1
			end
		end
		return n / #r.log
	end
	check(flails(3) == 0 and flails(4) < 0.05, string.format("steady clicking at three or four a second is no mashing (%.0f%%)", flails(4) * 100))
	check(flails(8) > 0.8 and flails(12) > 0.8, string.format("eight or twelve a second is: %.0f%% weak blows", flails(8) * 100))
	-- (a quick left left right: both come out)
	local st = S.new()
	local m1 = S.next(st, "sword", "L", 10, 1, nil, {})
	check(S.press(st, "L", 10.08) == "keep" and m1.path == "L", "a quick second press is kept, not counted against you")
	-- (a late press after the window starts a new string; a pause breaks it)
	st = S.new()
	S.next(st, "sword", "L", 10, 1, nil, {})
	check(S.next(st, "sword", "L", 12, 1, nil, {}).path == "L", "a pause starts a new string")
	-- (the roll keeps it)
	st = S.new()
	S.next(st, "sword", "L", 10, 1, nil, {})
	S.next(st, "sword", "L", 10.4, 1, nil, {})
	S.rolled(st, 10.6)
	check(S.next(st, "sword", "H", 11.6, 1, nil, {}).path == "LLH", "a roll in the middle keeps the string: two lights, a roll, and the heavy still launches")
	-- (air)
	st = S.new()
	st.path, st.last, st.close, st.ready = "LL", 10, 12, 10
	local up = S.next(st, "sword", "H", 10.4, 1, nil, {})
	S.landed(st, up, 10.4 + up.last, true, true)
	local a1 = S.next(st, "sword", "L", 11.1, 1, nil, {})
	S.landed(st, a1, 11.3, true, false)
	local a2 = S.next(st, "sword", "L", 11.6, 1, nil, {})
	S.landed(st, a2, 11.8, true, false)
	local a3 = S.next(st, "sword", "H", 12, 1, nil, {})
	check(a1.path == "^L" and a2.path == "^LL" and a3.path == "^H", "launch, two in the air, and the slam", a1.path .. " " .. a2.path .. " " .. a3.path)
	check(S.next(S.new(), "sword", "L", 10, 1, nil, { dash = true }).path == "D" and S.next(S.new(), "sword", "L", 10, 1, nil, { counter = true }).path == "C", "a dash and a perfect dodge open their own blows")
	-- (a miss)
	st = S.new()
	local h = S.next(st, "greatsword", "H", 10, 1, nil, {})
	local before = st.ready
	S.landed(st, h, 10.6, false)
	check(st.ready > before + 0.3, "a heavy that hits nothing leaves you standing there")
	-- (Flow and what the foe makes of it)
	st = S.new()
	local top = 0
	for i, p in { "LLH", "LLLH", "LH", "LLH", "HH", "LLLH", "LH" } do
		top = S.varied(st, p, 10 + i)
	end
	check(top == 5, "endings that differ fill the Flow bars, and no further", top)
	for i = 1, 4 do
		top = S.varied(st, "LLH", 20 + i)
	end
	check(top <= 2, "the same one over and over empties them", top)
	local seen = {}
	local a, b, c = (S.stale(seen, "LLH", 1)), (S.stale(seen, "LLH", 3)), (S.stale(seen, "LLH", 5))
	check(a == 1 and b < a and c < b, "and staggers a foe less each time")
end

-- ── a fight, by class: mashing against the strings ──
print("\nmashing against the strings (a Gate's ordinary foe, an elite, a boss)")
do
	-- how a foe answers what lands on it, by the server's own numbers (server/HunterLive: Str.nagged,
	-- GuardBreak): it swings every 2 s unless it is staggered, thrown or held; an elite guards after
	-- being mashed at, a boss hardens and is staggered only when its guard breaks (8 points)
	local function fight(r: any, kind: string, seconds: number): (number, number, number)
		local dealt, blows, held, nag, nagAt, guardUp, hard = 0, 0, 0, 0, -20, 0, 0
		local swing, points, broken, breaks = 101.2, 0, 0, 0
		local seen, i, flown = {}, 1, 0
		local hits = {}
		for _, b in r.log do
			for n, h in b.m.hits do
				table.insert(hits, { t = b.at + h[1], s = h[2], b = b, n = n, last = n == #b.m.hits })
			end
		end
		table.sort(hits, function(x, y)
			return x.t < y.t
		end)
		local t = 100
		while t < 100 + seconds do
			while hits[i] and hits[i].t <= t do
				local x = hits[i]
				i += 1
				local m = x.b.m
				local k = m.mult * x.s * (1 + S.FLOW.each * x.b.flow * 0.75)
				if guardUp > t then
					if m.does == "break" or m.path == "CH" then
						guardUp = 0
					else
						k *= if m.light then 0.25 else 0.6
					end
				end
				if broken > t then
					k *= 1.25
				end
				dealt += k
				if m.air and kind ~= "foe" then
					k = 0
				end
				local fresh, times = 1, 1
				if not m.light and not m.air and x.n == 1 then
					fresh, times = S.stale(seen, m.path, t)
				end
				if x.n == 1 and (m.flail or not m.light) then
					nag = if m.flail then nag + 1 elseif times >= 3 then nag + 2 else math.max(0, nag - 1)
				end
				local most = if kind == "boss" then 5 elseif kind == "elite" then 4 else 3
				if nag >= most and t - nagAt > (if kind == "boss" then 7 else 5) then
					nag, nagAt = 0, t
					if kind == "boss" then
						hard = t + 3
					elseif kind == "elite" then
						guardUp = t + 1.9
					end
					if held <= t then
						swing = math.min(swing, t + 0.15)
					end
				end
				if x.last and m.fin then
					if kind == "boss" then
						if hard < t then
							points += (m.guard or 1) * fresh
							if points >= 8 then
								points, broken, breaks = 0, t + 4, breaks + 1
								held = math.max(held, t + 4)
							end
						end
					elseif guardUp <= t then
						held = math.max(held, t + (if m.does == "launch" then S.AIR * 0.9 else (m.stun or 0.5) * fresh))
					end
				end
			end
			if held > t then
				swing = math.max(swing, held + 0.7)
			elseif t >= swing then
				blows += 1
				swing = t + 2
			end
			t += 1 / 60
		end
		return dealt / seconds, blows / seconds * 60, breaks
	end
	local CLASS = { { "Fighter", "sword" }, { "Fighter", "greatsword" }, { "Assassin", "daggers" }, { "Tanker", "mace" }, { "Ranger", "longbow" }, { "Mage", "staff" }, { "Healer", "scepter" } }
	local slow, unsafe, wild = {}, {}, {}
	local T = 40
	for _, c in CLASS do
		local row = {}
		for _, kind in { "foe", "elite", "boss" } do
			local o = { boss = kind ~= "foe" }
			local m = play(c[2], T, mash(8), o)
			-- (a good hand: on time, endings that differ; the launcher followed up only where it lifts)
			local good = if kind == "foe" then { "LLHLLH", "LLLH", "LHHH", "LLLH" } else { "LLLH", "HH", "LLH", "LLLH", "LH" }
			local s = play(c[2], T, strings(good, 0.05), o)
			local plain = play(c[2], T, strings({ "LLLL" }, 0.05), o)
			local dm, bm = fight(m, kind, T)
			local ds, bs, brk = fight(s, kind, T)
			local dp, bp = fight(plain, kind, T)
			table.insert(row, string.format("%s: mash %.2f and %.0f blows taken a minute, plain chain %.2f and %.0f, strings %.2f and %.0f%s (%+.0f%%)", kind, dm, bm, dp, bp, ds, bs, if kind == "boss" then string.format(", guard broken %d times", brk) else "", (ds / dm - 1) * 100))
			if ds < dm * 1.35 then
				table.insert(slow, string.format("%s %s %s x%.2f", c[1], c[2], kind, ds / dm))
			end
			if ds > dm * 3.4 or ds > dp * 1.6 then
				table.insert(wild, string.format("%s %s %s x%.2f of mashing, x%.2f of the chain", c[1], c[2], kind, ds / dm, ds / dp))
			end
			if kind ~= "boss" and bs > bm * 0.8 then
				table.insert(unsafe, string.format("%s %s %s %.0f against %.0f", c[1], c[2], kind, bs, bm))
			end
		end
		print("    " .. c[1] .. " (" .. c[2] .. ")")
		for _, l in row do
			print("      " .. l)
		end
	end
	check(#slow == 0, "for every class the strings beat mashing by a third or more", table.concat(slow, "; "))
	check(#unsafe == 0, "and get you hit less", table.concat(unsafe, "; "))
	check(#wild == 0, "without running away from what the numbers were balanced on (the plain chain)", table.concat(wild, "; "))
end

print(string.format("\ncombo_check: %d failed", fails))
if fails > 0 then
	process.exit(1)
end
