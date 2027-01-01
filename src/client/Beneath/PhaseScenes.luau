--[[
	THE SYSTEM CHANGES (docs/DUNGEON_BENEATH.md), the two times it does in the fight: its own two scenes, on the same kit as
	every boss's (client/BossSet; client/BossPhases asks for them by shared/Games/BitLeveling/BossEntrances.ownPhase).
	They only look: what happens in them the server does, and the place with it (HunterLive/Beneath/Fight, Failure).

		W.administrator   its guardians are down, and it is there, before you: it gets up off its knee in its armor, looks at
		                  you, lifts the floor up in pieces round you both, and brings both fists down before your feet
		W.failing         it goes down on a knee, the place tears white behind it, its eyes go out and come back, it pulls its
		                  chest open, and the blow of what is in there runs over the floor to you

	PhaseScenes.SECS: both take as long as BossEntrances.phaseSecs says (the server holds the fight for just that long).
]]
local PhaseScenes = {}
local V = Vector3.new
local UP = V(0, 1, 0)
local clamp = math.clamp
PhaseScenes.SECS = 6.4
local HOME = 0.9

-- an act of its own (client/Beneath/Anim), on this device alone: the server's next one is another
local function act(C: any, id: string, wind: number)
	pcall(function()
		local m = C.model
		m:SetAttribute("SysAim", nil)
		m:SetAttribute("SysWind", wind)
		m:SetAttribute("SysImpact", workspace:GetServerTimeNow() + wind)
		m:SetAttribute("SysAct", id)
		m:SetAttribute("SysN", (m:GetAttribute("SysN") or 0) + 1)
	end)
end
-- over your own shoulder, so its size is seen by yours. False when you stand in it, or too far off
local function shoulder(C: any, secs: number, a: any, b: any, side: number): boolean
	local me = C.S.me
	local go = (C.foot - me) * V(1, 0, 1)
	if go.Magnitude < 14 or go.Magnitude > 150 then
		return false
	end
	local dir = go.Unit
	local right = dir:Cross(UP) * side
	local function eye(q: any): Vector3
		return me - dir * q[1] + right * q[2] + UP * q[3]
	end
	C:shot(secs, eye(a), eye(b), C.foot + UP * (C.H * a[4]), C.foot + UP * (C.H * b[4]), { ease = "smooth", fov = { a[5], b[5] } })
	return true
end

-- low beside you, looking up along the floor at it: you, and all of it. q: { back, side, up, aim (of its height), fov }
local function beside(C: any, secs: number, a: any, b: any, o: any?): boolean
	local me = C.S.me
	local go = (C.foot - me) * V(1, 0, 1)
	if go.Magnitude < 14 or go.Magnitude > 150 then
		return false
	end
	local dir = go.Unit
	local right = dir:Cross(UP)
	local function eye(q: any): Vector3
		return me - dir * q[1] + right * q[2] + UP * q[3]
	end
	local function aim(q: any): Vector3
		return me:Lerp(C.foot, 0.55) + UP * (C.H * q[4])
	end
	C:shot(secs, eye(a), eye(b), aim(a), aim(b), { ease = (o and o.ease) or "smooth", fov = { a[5], b[5] }, roll = o and o.roll })
	return true
end
-- how far between the two of you something lies (0: it, 1: you), on the floor
local function between(C: any, k: number, side: number): Vector3
	local go = (C.S.me - C.foot) * V(1, 0, 1)
	local p = C.foot + go * k + (if go.Magnitude > 0.1 then go.Unit:Cross(UP) else V(1, 0, 0)) * side
	return V(p.X, C.floor, p.Z)
end
local STONE, PALE = Color3.fromRGB(62, 58, 78), Color3.fromRGB(206, 214, 255)
local BASALT = Enum.Material.Basalt
-- (its blows are its own: pale, and violet where they cool. Nothing of it is red)
local function pale(C: any)
	local L = C.look
	if L then
		L.hue, L.hot, L.accent, L.deep = Color3.fromRGB(150, 138, 214), Color3.fromRGB(226, 228, 255), PALE, Color3.fromRGB(52, 42, 104)
		L.core, L.glow, L.dark = L.hue, L.hot, Color3.fromRGB(36, 30, 64)
	end
end

function PhaseScenes.phases(W: any, _help: any)
	W.administrator = function(C)
		local H = C.H
		pale(C)
		-- it is down on one knee where nothing was, and gets up; the lens comes up with it
		if not shoulder(C, 1.3, { 10, 3.4, 0.2, 0.34, 62 }, { 7.5, 2.8, 2.6, 0.62, 56 }, 1) then
			C:frame(1.3, { what = "whole", yaw = 24, up = -0.42, fill = 0.8 }, { what = "whole", up = -0.36, fill = 0.92 }, { ease = "smooth", fov = { 56, 50 } })
		end
		-- it looks at you
		C:frame(0.95, { what = "face", yaw = 16, up = -0.16, fill = 0.5 }, { what = "face", up = -0.12, fill = 0.72 }, { ease = "smooth", fov = { 42, 34 } })
		-- both hands come up, and the floor comes up with them
		if not beside(C, 1.45, { 12, -7.4, 0.8, 0.34, 66 }, { 10, -6.4, 1.3, 0.42, 74 }) then
			C:frame(1.45, { what = "whole", yaw = -24, up = -0.4, fill = 0.7 }, { what = "whole", up = -0.36, fill = 0.62 }, { ease = "smooth", fov = { 54, 60 } })
		end
		-- and both fists down, before your feet
		if not beside(C, 1.8, { 8, 5.8, 0.6, 0.36, 74 }, { 12.5, 7.4, 2.2, 0.3, 66 }, { ease = "outExpo", roll = { -4, 0 } }) then
			C:frame(1.8, { what = "whole", yaw = 26, up = -0.4, fill = 0.9 }, { what = "whole", up = -0.34, fill = 0.7 }, { ease = "outExpo", fov = { 50, 56 } })
		end
		C:finish(4.62, { plain = true, back = HOME })
		C:at(0.02, function()
			act(C, "rise", 0.8)
		end)
		C:at(0.45, function()
			C:sound("earth.scrape", C.foot, { rank = 2, volume = 0.5 })
		end)
		C:at(1.3, function()
			C:sound("film.groan", C.foot, { rank = 2, volume = 0.6 })
			C.flare = 1
		end)
		C:at(2.2, function()
			act(C, "pull_up", 0.75)
			C:sound("film.quake", C.foot, { rank = 2, volume = 0.7 })
			C:shake(0.25)
		end)
		-- (stone after stone lets go of the floor, round the two of you, and hangs there)
		for i = 1, 7 do
			C:at(2.3 + i * 0.13, function()
				local at = between(C, 0.16 + 0.12 * i, (if i % 2 == 0 then -1 else 1) * (9 + 3.2 * ((i * 5) % 4)))
				C:fx("ground", at, 4 + i % 3, { tall = 0.35, n = 0.5 })
				C:shards(at + UP * 0.6, 5, 2.2 + 0.5 * (i % 3), STONE, BASALT, UP * (15 + 3 * (i % 3)), 2.6, { g = 9, wild = 2 })
				C:sound(if i % 2 == 0 then "film.rock.crack" else "film.rock.slab", at, { rank = 2, volume = 0.55 })
			end)
		end
		C:at(3.62, function()
			act(C, "slam_both", 0.9)
			C:sound("film.suck", C.foot, { rank = 1, volume = 0.6 })
		end)
		C:at(4.52, function()
			local at = between(C, 0.3, 0)
			C:sound("film.end", at, { rank = 2, volume = 1 })
			C:sound("film.big.stone", at, { rank = 2, volume = 0.9 })
			C:shake(1)
			C:fx("blow", at, 3, { R = H * 0.62, ground = true })
			-- (what it breaks comes your way, and past you)
			local way = ((C.S.me - at) * V(1, 0, 1))
			way = (if way.Magnitude > 0.1 then way.Unit else C.front)
			C:shards(at + UP, 16, 2.4, STONE, BASALT, way * 26 + UP * 24, 5, { g = 60, wild = 16 })
			local dust = C:bank(V(H * 1.3, 2, 4), CFrame.lookAt(at + UP * 1.5, at + UP * 1.5 + way) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(120, 116, 140), { speed = 30, rate = 46 })
			if dust then
				dust.thick(0.5)
				C:at(4.95, function()
					dust.thick(0)
				end)
			end
			local l = C:lamp(at + UP * 5, PALE, 60, 7)
			if l then
				game:GetService("TweenService"):Create(l, TweenInfo.new(0.55), { Brightness = 0 }):Play()
			end
		end)
		C:at(4.8, function()
			C:sound("film.rock.crash", C.foot, { rank = 1, volume = 0.8 })
		end)
	end
	W.failing = function(C)
		local H = C.H
		pale(C)
		-- what it is made of gives way: a knee, and the world behind it tears
		C:frame(1.45, { what = "whole", yaw = 30, up = -0.34, fill = 0.74 }, { what = "whole", up = -0.38, fill = 0.96 }, { ease = "smooth", fov = { 56, 46 }, roll = { 0, 3 } })
		-- its eyes go out, and come back
		C:frame(1.2, { what = "face", yaw = -18, up = -0.2, fill = 0.52 }, { what = "face", up = -0.16, fill = 0.76 }, { ease = "smooth", fov = { 42, 34 }, roll = { 4, 1 } })
		-- it opens its own chest
		C:frame(1.15, { what = "chest", yaw = 20, up = -0.3, fill = 0.62 }, { what = "chest", up = -0.24, fill = 0.9 }, { ease = "smooth", fov = { 54, 44 }, roll = { -3, 0 } })
		-- and what is in there comes at you
		if not beside(C, 1.7, { 8.5, -6, 0.7, 0.34, 74 }, { 13, -7.8, 2.4, 0.3, 66 }, { ease = "outExpo", roll = { 4, 0 } }) then
			C:frame(1.7, { what = "whole", yaw = -20, up = -0.38, fill = 0.9, off = 0.34 }, { what = "whole", up = -0.34, fill = 0.74, off = 0.38 }, { ease = "outExpo", fov = { 50, 56 } })
		end
		C:finish(4.3, { plain = true, back = HOME })
		C.each = function(t: number)
			if t > 1.4 and t < 2.65 then
				local u = t - 1.4
				C:eyes(if u < 0.16 or (u > 0.3 and u < 0.36) then 1 elseif u < 0.8 then 0.06 else clamp((u - 0.8) / 0.12, 0, 1) * (if u > 0.98 and u < 1.03 then 0.2 else 1))
			elseif t >= 2.65 and t < 2.9 then
				C:eyes(1)
			end
		end
		C:at(0.35, function()
			C:sound("film.rock.split", C.foot, { rank = 2, volume = 0.8 })
			C:sound("film.groan", C.foot, { rank = 2, volume = 0.6 })
			C:shake(0.4)
			C:fx("ground", C.foot, H * 0.4, { tall = 0.5, n = 0.8 })
			C:shards(C:p(0.1, 0.1, 0.6), 7, 1.8, STONE, BASALT, UP * 4, 5, { g = 40, wild = 9 })
		end)
		C:at(1.4, function()
			C:sound("film.stop", C.foot, { rank = 1, volume = 0.7 })
		end)
		C:at(2.3, function()
			C:sound("film.holy.power", C.foot, { rank = 1, volume = 0.6 })
		end)
		C:at(2.6, function()
			act(C, "open_chest", 0.9)
			C:sound("film.suck", C.foot, { rank = 1, volume = 0.7 })
		end)
		C:at(3.5, function()
			C:sound("film.tear", C:p(0, 0, 0.6), { rank = 2, volume = 0.9 })
			C:sound("film.hit.metal", C:p(0, 0, 0.6), { rank = 2, volume = 0.7 })
			C:shake(0.7)
			C:shards(C:p(0.12, 0, 0.62), 12, 1.9, STONE, BASALT, C.front * 24 + UP * 10, 3, { g = 46, wild = 14 })
		end)
		C:at(3.85, function()
			local at = between(C, 0.45, 0)
			C:sound("film.big.holy", at, { rank = 2, volume = 1 })
			C:sound("film.slam", at, { rank = 2, volume = 0.9 })
			C:shake(1)
			C:fx("blow", at, 3, { R = H * 0.5, ground = true })
			local l = C:lamp(C:p(0.2, 0, 0.6), PALE, 60, 8)
			if l then
				game:GetService("TweenService"):Create(l, TweenInfo.new(0.7), { Brightness = 0 }):Play()
			end
			for i = 1, 6 do
				local q = between(C, 0.2 + 0.13 * i, (if i % 2 == 0 then -1 else 1) * (8 + 2.6 * (i % 3)))
				C:shards(q + UP * 0.5, 4, 2.3, STONE, BASALT, UP * (20 - i), 2.4, { g = 26, wild = 4 })
			end
		end)
	end
end

return PhaseScenes
