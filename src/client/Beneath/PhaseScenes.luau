--[[
	THE SYSTEM CHANGES (docs/DUNGEON_BENEATH.md), the two times it does in the fight: its own two scenes, on the same kit as
	every boss's (client/BossSet; client/BossPhases asks for them by shared/Games/BitLeveling/BossEntrances.ownPhase).
	They only look: what happens in them the server does, and the place with it (HunterLive/Beneath/Fight, Failure).

		W.administrator   its guardians are down, and it is there, before you: it gets up off its knee in its armor, looks at
		                  you, and throws its arms open
		W.failing         it goes down on a knee, the place tears white behind it, its eyes go out and come back, and it pulls
		                  its chest open

	PhaseScenes.SECS: both take as long as BossEntrances.phaseSecs says (the server holds the fight for just that long).
]]
local PhaseScenes = {}
local V = Vector3.new
local UP = V(0, 1, 0)
local clamp = math.clamp
PhaseScenes.SECS = 4.6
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

function PhaseScenes.phases(W: any, _help: any)
	W.administrator = function(C)
		local H = C.H
		-- it is down on one knee where nothing was, and gets up; the lens comes up with it
		if not shoulder(C, 1.5, { 10, 3.4, 0.2, 0.34, 62 }, { 7.5, 2.8, 2.6, 0.62, 58 }, 1) then
			C:frame(1.5, { what = "whole", yaw = 24, up = -0.42, fill = 0.8 }, { what = "whole", up = -0.36, fill = 0.92 }, { ease = "smooth", fov = { 56, 50 } })
		end
		-- it looks at you
		C:frame(1.1, { what = "face", yaw = 16, up = -0.16, fill = 0.46 }, { what = "face", up = -0.12, fill = 0.66 }, { ease = "smooth", fov = { 42, 36 } })
		-- and its arms are open
		C:frame(PhaseScenes.SECS - HOME - 2.6, { what = "whole", yaw = -22, up = -0.4, fill = 0.9, off = 0.34 }, { what = "whole", up = -0.36, fill = 0.72, off = 0.38 }, { ease = "outExpo", fov = { 50, 56 } })
		C:finish(2.72, { plain = true, back = HOME })
		C:at(0.02, function()
			act(C, "rise", 0.85)
		end)
		C:at(0.5, function()
			C:sound("earth.scrape", C.foot, { rank = 2, volume = 0.5 })
		end)
		C:at(1.5, function()
			C:sound("bell.ring", C.foot, { rank = 1, volume = 0.35 })
		end)
		C:at(2.0, function()
			act(C, "throw_open", 0.7)
		end)
		C:at(2.7, function()
			C:sound("earth.slam", C.foot)
			C:shake(0.6)
			C:fx("ring", C.foot, H * 1.5)
			C:fx("ring", C:p(0, 0, 0.5), H, { up = true })
		end)
	end
	W.failing = function(C)
		-- what it is made of gives way: a knee, and the world behind it tears
		C:frame(1.55, { what = "whole", yaw = 30, up = -0.34, fill = 0.74 }, { what = "whole", up = -0.38, fill = 0.96 }, { ease = "smooth", fov = { 56, 48 }, roll = { 0, 3 } })
		-- its eyes go out, and come back
		C:frame(1.15, { what = "face", yaw = -18, up = -0.2, fill = 0.5 }, { what = "face", up = -0.16, fill = 0.7 }, { ease = "smooth", fov = { 42, 36 }, roll = { 4, 1 } })
		-- and it opens its own chest
		if not shoulder(C, PhaseScenes.SECS - HOME - 2.7, { 8, -3.0, 0.8, 0.5, 60 }, { 9.5, -3.4, 1.8, 0.56, 62 }, 1) then
			C:frame(PhaseScenes.SECS - HOME - 2.7, { what = "whole", yaw = -20, up = -0.38, fill = 0.9, off = 0.34 }, { what = "whole", up = -0.34, fill = 0.74, off = 0.38 }, { ease = "outExpo", fov = { 50, 56 } })
		end
		C:finish(2.8, { plain = true, back = HOME })
		C.each = function(t: number)
			if t > 1.5 and t < 2.75 then
				local u = t - 1.5
				C:eyes(if u < 0.16 or (u > 0.3 and u < 0.36) then 1 elseif u < 0.8 then 0.06 else clamp((u - 0.8) / 0.12, 0, 1) * (if u > 0.98 and u < 1.03 then 0.2 else 1))
			elseif t >= 2.75 and t < 3 then
				C:eyes(1)
			end
		end
		C:at(1.5, function()
			C:sound("wind.suck", C.foot, { rank = 1, volume = 0.45 })
		end)
		C:at(2.05, function()
			act(C, "open_chest", 0.8)
		end)
		C:at(2.85, function()
			C:sound("frost.shatter", C:p(0, 0, 0.6), { rank = 2, volume = 0.5 })
			C:shake(0.5)
			C:fx("ring", C:p(0, 0, 0.6), C.H * 0.9, { up = true })
		end)
	end
end

return PhaseScenes
