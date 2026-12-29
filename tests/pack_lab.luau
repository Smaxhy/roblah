--!nocheck
--[[
	ONE PACK ROUND ONE HUNTER, OVER AND OVER, WITH ITS MIND AND WITHOUT (server/HunterLive/PackMind):
		lune run tests/pack_lab [ranks, 1,2,3,4,5,6] [seconds a fight, 24] [packs for each, 4] [how many in one, 5]
	Nobody dies here, so the numbers of two fights can be put side by side: blows and hurt a minute, how
	many at the same moment, how many from behind, how much of the ring round you they fill, how often one
	of them feints. The pack may be livelier than it was, never harder: its hurt a minute stays under
	what the same pack does without a mind (LIMIT). (The live server lets nothing touch a Hunter for half a
	second after a monster's blow, strikePlayer: what is really felt is measured in whole halls, below.)

	WHOLE HALLS, on the live server, by a Hunter who runs, swings and casts, to the last of them:
		lune run tests/pack_lab halls [ranks, 1,3,6] [how many come with you, 0] [Gates each way, 4] [their first number, 1]
	The same Gates twice, with the mind and without: seconds till a hall is clear, Health lost in it, how
	long one of them stood idle, who was stuck, and who left the hall.
]]
local process = require("@lune/process")
if process.args[1] == "halls" or process.args[1] == "hallrun" then
	require("./pack_halls")(process.args)
	return
end
local Rig = require("./npc_rig")
local R = Rig.new({ civilians = 0 })
local env, S, Npcs = R.env, R.S, R.Npcs
local V3, CF, flat = R.V3, R.CF, R.flat
local AI = Npcs.MonsterAI
local Pack = AI.Pack
local Monsters = Npcs.Monsters
local LIMIT = 1.08
local ranks = string.split(process.args[1] or "1,2,3,4,5,6", ",")
local SECONDS, PACKS, N = tonumber(process.args[2]) or 24, tonumber(process.args[3]) or 4, tonumber(process.args[4]) or 5
local fails = 0
local function check(ok, what, more)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if more ~= nil then " (" .. tostring(more) .. ")" else ""))
	fails += if ok then 0 else 1
end

-- (the same pack with its mind switched off)
local real = {}
for k, v in Pack do
	if type(v) == "function" then
		real[k] = v
	end
end
local OFF = {
	meet = function(m)
		m.unaware = false
	end,
	tick = function() end,
	got = function() end,
	shot = function() end,
	waits = function()
		return false
	end,
	behind = function()
		return false
	end,
	slot = function()
		return true
	end,
	pace = function()
		return 1
	end,
}
local function mind(on: boolean)
	for k, v in real do
		Pack[k] = if on then v else OFF[k] or v
	end
end

R.rig.dress({ class = "fighter", rank = 3 })
local player = R.rig.player
player.Character:SetAttribute("HunterLive", true)
player.Character:SetAttribute("AtHome", nil)
local root = player.Character:FindFirstChild("HumanoidRootPart")
local human = player.Character:FindFirstChildOfClass("Humanoid")
local mid = V3.new(6000, 3, 6000)
R.clearSolids()
R.groundAt = nil

local function fight(kinds: { string }, rank: number, seconds: number, seed: number): any
	root.CFrame = CF.new(mid)
	local formation, list = setmetatable({}, { __mode = "k" }), {}
	for i, kind in kinds do
		local a = (i / #kinds - 0.5) * 1.6 + seed
		local m = Npcs.spawnMonster(rank, mid + V3.new(math.sin(a) * 34, 0, math.cos(a) * 34), 900000 + seed, kind, true)
		m.formation, m.wave, m.leash = formation, 1, { center = mid, size = V3.new(110, 110, 0) }
		m.hum.MaxHealth, m.hum.Health = 1e7, 1e7
		m.home = mid
		table.insert(list, m)
	end
	local out = { blows = 0, hurt = 0, most = 0, behind = 0, same = 0, one = 0, ringN = 0, near = 0, still = 0, stillN = 0 }
	local from = #R.hits
	local feints = Pack.count.feints
	local t, hitT, dt = 0, 0, 0.1
	local look = V3.new(0, 0, 1)
	local began: number? = nil
	while t < seconds + 8 do
		R.tick(dt)
		t += dt
		human.Health = human.MaxHealth
		-- (whoever is nearest: looked at, as fast as a player turns, and struck twice a second)
		local best, bd = nil, math.huge
		for _, m in list do
			local p = R.at(m)
			local d = p and flat(p - mid).Magnitude or math.huge
			if d < bd then
				best, bd = p, d
			end
		end
		if best and bd < 14 then
			began = began or t
		end
		if not began then
			root.CFrame = CF.lookAt(mid, mid + look)
			continue
		end
		if t - began > seconds then
			break
		end
		local to = flat(best - mid)
		if to.Magnitude > 0.1 then
			local a, b = math.atan2(look.X, look.Z), math.atan2(to.X, to.Z)
			local off = (b - a + math.pi) % (2 * math.pi) - math.pi
			a += math.clamp(off, -5 * dt, 5 * dt)
			look = V3.new(math.sin(a), 0, math.cos(a))
		end
		root.CFrame = CF.lookAt(mid, mid + look)
		if t > hitT and bd < 10 then
			hitT = t + 0.5
			for _, m in list do
				local p = R.at(m)
				m.hum.Health = 1e7
				if p and flat(p - mid).Magnitude == bd then
					m.hum.Health = 1e7 - 2
				end
			end
		end
		-- (how much of the ring is filled)
		local angles = {}
		for _, m in list do
			local p = R.at(m)
			local v = flat(p - mid)
			if v.Magnitude < 24 and v.Magnitude > 0.2 then
				table.insert(angles, math.atan2(v.X, v.Z))
				out.stillN += 1
				out.still += if (m._moved or 0) < 0.01 then 1 else 0
			end
			out.near += if v.Magnitude < (m.def.reach or 6) + 1.5 then dt else 0
		end
		if #angles >= 3 then
			table.sort(angles)
			local gap = angles[1] + 2 * math.pi - angles[#angles]
			for i = 2, #angles do
				gap = math.max(gap, angles[i] - angles[i - 1])
			end
			out.ringN += 1
			out.one += if gap > math.rad(220) then 1 else 0
		end
		-- their blows
		for i = from + 1, #R.hits do
			local h = R.hits[i]
			if h.kind == "player" then
				out.blows += 1
				out.hurt += h.dmg or 0
				local k = 0
				for j = i, math.max(1, i - 30), -1 do
					local q = R.hits[j]
					if h.t - q.t > 1 then
						break
					end
					k += 1
				end
				out.most = math.max(out.most, k)
				if i > from + 1 and h.t - R.hits[i - 1].t < 0.12 then
					out.same += 1
				end
				local p = R.at(h.m)
				if p then
					local v = flat(p - mid)
					if v.Magnitude > 0.5 and look:Dot(v.Unit) < -0.3 then
						out.behind += 1
					end
				end
			end
		end
		from = #R.hits
	end
	out.feints = Pack.count.feints - feints
	for _, m in list do
		Npcs.removeMonster(m)
	end
	R.tick(0.1)
	return out
end

local all = { [true] = {}, [false] = {} }
print("rank  mind   blows/min   hurt/min  most in 1 s  same moment  behind   one side   standing   within reach   feints/min")
for _, word in ranks do
	local rank = tonumber(word)
	local kindsOf = Monsters.KINDS[rank]
	local row = {}
	for _, on in { false, true } do
		mind(on)
		local sum = { blows = 0, hurt = 0, most = 0, behind = 0, same = 0, one = 0, ringN = 0, near = 0, still = 0, stillN = 0, feints = 0 }
		for p = 1, PACKS do
			local n = 0
			local kinds = Monsters.packFor(kindsOf[(p * 7 + rank) % #kindsOf + 1], rank, N, function(a, b)
				n += 1
				return a + (p * 31 + n * 17) % (b - a + 1)
			end)
			while #kinds > N do
				table.remove(kinds)
			end
			local out = fight(kinds, rank, SECONDS, p)
			for k in sum do
				sum[k] = if k == "most" then math.max(sum[k], out[k]) else sum[k] + out[k]
			end
		end
		local min = PACKS * SECONDS / 60
		row[on] = { blows = sum.blows / min, hurt = sum.hurt / min, most = sum.most, same = 100 * sum.same / math.max(1, sum.blows), behind = 100 * sum.behind / math.max(1, sum.blows), one = 100 * sum.one / math.max(1, sum.ringN), still = 100 * sum.still / math.max(1, sum.stillN), near = sum.near / (PACKS * SECONDS), feints = sum.feints / min }
		local q = row[on]
		print(string.format("%4d  %-5s %9.1f %10.0f %12d %11.0f%% %7.0f%% %9.0f%% %9.0f%% %14.1f %12.1f", rank, if on then "yes" else "no", q.blows, q.hurt, q.most, q.same, q.behind, q.one, q.still, q.near, q.feints))
		table.insert(all[on], q)
	end
	check(row[true].hurt <= row[false].hurt * LIMIT, "rank " .. rank .. ": no harder than without a mind", string.format("%.0f and %.0f", row[true].hurt, row[false].hurt))
end
mind(true)
local function sum(on: boolean, k: string): number
	local s = 0
	for _, q in all[on] do
		s += q[k]
	end
	return s / #all[on]
end
print(string.format("all: hurt %.0f and %.0f, blows %.1f and %.1f, behind %.0f%% and %.0f%%, at the same moment %.0f%% and %.0f%%, feints %.1f a minute", sum(true, "hurt"), sum(false, "hurt"), sum(true, "blows"), sum(false, "blows"), sum(true, "behind"), sum(false, "behind"), sum(true, "same"), sum(false, "same"), sum(true, "feints")))
if N >= 4 then
	check(sum(true, "feints") > 3, "they feint", string.format("%.1f a minute", sum(true, "feints")))
	check(sum(true, "same") < sum(false, "same") or sum(true, "same") < 8, "their blows don't fall in one heap")
end
print(if fails == 0 then "pack_lab: all ok" else "pack_lab: " .. fails .. " failed")
process.exit(if fails == 0 then 0 else 1)
