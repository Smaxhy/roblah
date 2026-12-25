--[[
	A THROW NEVER COSTS THE NEXT BLOW (server/HunterLive/Thrown, on the live server of tests/scaling_rig):
	every ranged family, and a sword beside them, plays left, left, left, right at an ordinary foe, near
	and at the far end of its range. The last blow throws it; it is put where the throw takes it, and
	the next blow is struck at once, the way a player strikes it.
		lune run tests/throw_bow_check [family ...]
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new()
local env = rig.env
local V3, CF = env.roblox.Vector3, env.roblox.CFrame
local Grips = env.Loader.require(env.shared.Hunter.WeaponGrips)
local Feel = env.Loader.require(env.shared.Hunter.WeaponFeel)
-- (one weapon of each way of shooting: what flies, and how far; and a sword)
local FAMILIES: { any }, seen = {}, {}
for _, w in rig.Weapons.list do
	local g = Grips.of(w.family)
	local key = if g.ranged then tostring(g.kind) .. g.ranged .. tostring(g.range) elseif w.family == "sword" then "sword" else nil
	if key and w.class and not w.unique and not seen[key] and (#process.args == 0 or table.find(process.args, w.family)) then
		seen[key] = true
		table.insert(FAMILIES, { w.family, w.class })
	end
end
-- (a floor under everything, and no walls)
env.ray = function(from: any, dir: any): any
	if dir.Y < 0 and from.Y + dir.Y <= 0 and from.Y >= 0 then
		return { Position = V3.new(from.X, 0, from.Z) }
	end
	return nil
end
local send = env.serverLog.onServer
local ORIGIN = V3.new(3000, 4, 3000)
local function hits(from: number): number
	local n = 0
	for i = from, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.fx == "dmg" and e.kind == "monster" and e.by == rig.player.UserId then
			n += 1
		end
	end
	return n
end
for _, f in FAMILIES do
	local family = f[1]
	rig.dress({ class = f[2], rank = 4, kind = "typical", family = family })
	local me = rig.player.Character:FindFirstChild("HumanoidRootPart")
	local real = rig.player.Character:GetAttribute("WeaponFamily")
	local g = Grips.of(real)
	local range = if g.ranged then (if f[2] == "mage" then 118 else g.range or 86) else 7
	for k = 1, 6 do
		local at, path = (if g.ranged then { 14, range - 12, range - 5 } else { 6, 6, 6 })[(k + 1) // 2], if k % 2 == 0 then "LLLH" elseif k == 1 then "LH" else "HH" -- (LH is a shove, close to)
		if not g.ranged and k > 2 then
			break
		end
		me.CFrame = CF.new(ORIGIN) * CF.Angles(0, 0, 0)
		env.advance(3)
		local m = rig.dummy(4, at)
		local root = m.model.PrimaryPart
		local function aim()
			return { aim = { root.Position.X, root.Position.Y, root.Position.Z } }
		end
		local threw = nil
		for i = 1, #path do
			local d: any = aim()
			send(rig.player, if string.sub(path, i, i) == "H" then "heavy" else "attack", d)
			local wait = Feel.blow(real, i, 1).wait
			for _ = 1, math.ceil(wait / 0.05) do
				env.tick(0.05)
				threw = threw or m.thrownFar
			end
		end
		for _ = 1, 16 do
			env.tick(0.05)
			threw = threw or m.thrownFar
		end
		local off = root.Position - ORIGIN
		local dir = V3.new(off.X, 0, off.Z).Unit
		if threw then
			m.model:PivotTo(m.model:GetPivot() + dir * threw)
		end
		if not g.ranged then
			-- (by hand: your next blow carries you after it, client/BlowSteer's own numbers)
			local lead = math.min(3.4 + 7, 13)
			local gap = (root.Position - me.Position).Magnitude
			me.CFrame = CF.new(ORIGIN + dir * math.clamp(gap - math.max(3, Grips.hitbox(real, false) * 0.62), 0, lead))
		end
		local from = #env.serverLog.all + 1
		send(rig.player, "attack", aim())
		for _ = 1, 12 do
			env.tick(0.05)
		end
		local n = hits(from)
		env.check(n > 0 and (threw ~= nil or at > 14 or path ~= "LLLH"), string.format("%s %s, %d of %d studs away: thrown %s, and the next blow finds it", real, path, at, range, if threw then string.format("%.1f", threw) else "not at all"), "hits " .. n)
	end
end
print(if env.fails() == 0 then "\nthrow_bow_check: ALL OK" else "\nthrow_bow_check: " .. env.fails() .. " failed")
process.exit(if env.fails() == 0 then 0 else 1)
