--!nocheck
--[[
	NO KEY OF A BAR NOBODY TOUCHED IS EMPTY AGAINST A BOSS THAT STANDS (BitLeveling).

	The bar a Hunter starts with puts the moves of their own path first (Abilities.resolveBar). Some of those left
	a boss alone that stood where it was: a trail nobody walked over, a fence set too far off, an ultimate that only
	answers blows. SkillKit.keeps is the rule against that; this presses the keys. For every path, rank and class
	upgrade: Q, R and G, each on the live server, at a boss that stands as far off as that class fights
	(SkillKit.STAND): it has to land a fair part of what is written on it, or mend. Then the rule by itself: the
	class's one heal, and whoever can bring the fallen back.
	Run: lune run tests/bar_worth_check [class or path] [all: S+ and up too]
]]
local process = require("@lune/process")
local R = require("./sub_rig").new()
local env, A, player, PW = R.env, R.A, R.player, R.PW
local Kit = A.SkillKit
local Scaling = env.Loader.require(env.shared.Hunter.Scaling)
local ONLY, WHOLE = nil, false
for _, a in process.args do
	if a == "all" then
		WHOLE = true
	else
		ONLY = a
	end
end
local LEAST = 0.2 -- (of what is written on it, by a typical Hunter's own numbers)
local fails = 0
local function check(ok: boolean, what: string, detail: any?)
	fails += if ok then 0 else 1
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
end
-- one press of a key at a boss that stands `far` studs off: what it landed, as a share of what is written on it
local function lands(slot: string, ab: any, rank: number, far: number): number
	R.clear()
	PW.reigns.clear(player)
	player.Character:PivotTo(R.CF.new(R.HOME))
	R.tick(1.2)
	R.hum.Health = R.hum.MaxHealth * 0.5
	local m = R.foe(R.V3.new(0, 0, -far), { boss = true })
	local at = m.model.PrimaryPart.CFrame
	local aim = R.V3.new(R.HOME.X, R.HOME.Y, R.HOME.Z - far)
	local from, asked, sum = #env.serverLog.all + 1, 0, 0
	local whole = math.max(0.5, ab.mult or 0) * Scaling.typicalUnit(rank)
	R.press(slot, nil, aim)
	for k = 1, 110 do
		R.tick(0.1)
		if m.model.PrimaryPart then
			m.model.PrimaryPart.CFrame = at
		end
		for i = from, #env.serverLog.all do
			local e = env.serverLog.all[i]
			if e.fx == "dmg" and e.kind == "monster" then
				sum += e.amount or 0
			end
		end
		from = #env.serverLog.all + 1
		if sum / whole >= LEAST then
			break
		end
		if k >= 6 and k % 5 == 0 and asked < 4 and PW.plays.waiting(player, slot) then
			asked += 1
			env.serverLog.onServer(player, "skill", { slot = slot, aim = { aim.X, aim.Y, aim.Z } })
		end
	end
	return sum / whole
end
print("1. the keys, on a boss that stands")
local tried, empty = 0, {}
for _, s in R.Subs.list do
	if ONLY and ONLY ~= s.id and ONLY ~= s.class then
		continue
	end
	local seen: { [string]: boolean } = {}
	for _, q in { { 2, 0 }, { 3, 0 }, { 4, 0 }, { 5, 0 }, { 6, 0 }, { 6, 1 }, { 6, 2 }, { 6, 3 } } do
		if q[2] > 0 and not WHOLE then
			continue
		end
		R.be(s.id, q[2], q[1], "typical")
		for _, slot in { "Q", "R", "G" } do
			local ab = A.byId[player.Character:GetAttribute("AbilityId" .. slot) or ""]
			local key = ab and ab.id .. (if q[1] < 5 then q[1] else "")
			-- (a crown's own feed its rule, and a stance or a mark is paid out by the blows after it)
			if not ab or seen[key] or ab.upTier == 3 or Kit.mends(ab) or ab.play == "stance" or ab.play == "brand" then
				continue
			end
			seen[key] = true
			tried += 1
			local share = lands(slot, ab, q[1], (Kit.STAND[s.class] or 5) + 2)
			if share < LEAST then
				table.insert(empty, string.format("%s %s%s %s %s (%s %s) %.2f", s.id, A.TIER_LETTER[q[1]], string.rep("+", q[2]), slot, ab.id, tostring(ab.play), tostring(ab.form), share))
			end
		end
	end
end
for _, e in empty do
	print("          " .. e)
end
check(tried > (if ONLY then 5 else 60) and #empty == 0, string.format("%d keys pressed: each lands at least %d%% of what is written on it", tried, LEAST * 100), #empty .. " don't")

print("2. the rule")
do
	local lost, dead, feeble, bars = {}, {}, {}, 0
	for _, class in A.CLASSES do
		for _, s in R.Subs.byClass[class] do
			for rank = 2, 6 do
				for up = 0, if rank == 6 then 2 else 0 do
					local has = { ["@sub_" .. s.id] = true }
					for u = 1, up do
						has["@up" .. u] = true
					end
					local ours, bar = A.resolveBar(class, nil, {}, rank), A.resolveBar(class, nil, has, rank)
					local who = string.format("%s %d+%d", s.id, rank, up)
					bars += 1
					local function any(b: any, what: (any) -> boolean): boolean
						for _, id in b do
							if what(A.byId[id]) then
								return true
							end
						end
						return false
					end
					local function mends(ab: any): boolean
						return Kit.mends(ab) or string.sub(tostring(ab.play), 1, 6) == "reign_"
					end
					if any(ours, mends) and not any(bar, mends) then
						table.insert(lost, who)
					end
					local function lifts(ab: any): boolean
						return ab.revive == true
					end
					if any(ours, lifts) and not any(bar, lifts) and up < 2 then
						table.insert(dead, who)
					end
					local ult = A.byId[bar.G]
					if (ult.mult or 0) <= 0 then
						table.insert(feeble, who .. " " .. ult.id)
					end
				end
			end
		end
	end
	check(#lost == 0, bars .. " bars: where their class has a heal, so has the path", table.concat(lost, ", "))
	check(#dead == 0, "a Healer of any path can bring the fallen back, as every Healer of that rank can", table.concat(dead, ", "))
	check(#feeble == 0, "every ultimate strikes", table.concat(feeble, ", "))
	-- what somebody put there themselves stays, whatever it does
	local mine = A.resolveBar("ranger", { R = "sc_pathfinder_trip_wire" }, { ["@sub_pathfinder"] = true }, 3)
	check(mine.R == "sc_pathfinder_trip_wire", "a key you set yourself stays as you set it", mine.R)
end
print(if fails == 0 then "bar_worth_check: all good" else "bar_worth_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
