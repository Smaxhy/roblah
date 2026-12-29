--[[
	THE SHARED SCENE (the Monarch Invasion, server). At half its Health everything stops, and everybody in the
	city sees the same ten seconds at the same moment: the Monarch, and the Hunter who did the most damage to
	it until then. The server plays nothing: it says who and when, keeps everybody safe while it runs, and
	starts the second form when it is over. The shots are client/Invasion/Duel.

		Sc.start(ev, now)        who is in it, when it starts; told to everybody
		Sc.late(ev, player)      somebody walks in while it runs
		Sc.lead(ev) -> data      the star, as every screen needs them (a copy is built from it)

	The star is a COPY of how that Hunter looks. They can leave in the middle of it, or stand on the other side
	of the city: the scene never breaks. Under fifteen, they are shown from further away and only guard.
]]
local Scene = {}

function Scene.install(I: any): any
	local L, E, Kit, Config = I.L, I.E, I.Kit, I.cfg
	local S = L.S
	local Sc: any = {}

	function Sc.lead(ev: any): any
		local player = ev.tally:lead()
		if not player then
			return nil
		end
		local session = S.sessions[player]
		local life = session and L.lifeOf(session)
		local ch = player.Character
		local r = life and life.r6
		-- (everything on them, as the game's one recipe for a Hunter's body has it: Hunter/OneLook)
		local PW = S.HunterLive and S.HunterLive.power
		local fine, worn = nil, nil
		if PW and PW.figureOf and session then
			fine, r, worn = pcall(PW.figureOf, session)
			r, worn = if fine then r else life and life.r6, if fine then worn else nil
		end
		return {
			uid = player.UserId, name = player.DisplayName or player.Name,
			class = ch and ch:GetAttribute("Class") or "fighter", path = ch and (ch:GetAttribute("CrownPath") or ch:GetAttribute("Subclass")) or nil,
			rank = math.max(1, L.rankOf(session) or 1),
			young = (life and tonumber(life.age) or 20) < 15 or nil,
			-- (how they look and all they have on, for a screen that is too far away to have their body)
			look = if type(r) == "table" then r else nil, worn = if type(worn) == "table" then worn else nil,
			dealt = math.floor((ev.tally.rows[player] or { stage1 = 0 }).stage1),
		}
	end

	-- nothing can hurt anybody who is in the fight while it plays
	local function safe(ev: any, seconds: number)
		local untilT = os.clock() + seconds
		for _, p in E.near(ev.home, Config.reach) do
			local w = L.walking and L.walking[p]
			if w then
				w.invulnUntil = math.max(w.invulnUntil or 0, untilT)
			end
		end
	end

	-- the street it is filmed along: the way it faces, or the nearest one to that with no house on it (nor
	-- what is left of one)
	local function street(ev: any): number
		local best, most = ev.yaw, -math.huge
		if not L.Map or not L.Map.lineOpen then
			return best
		end
		for i = 0, 15 do
			local turn = (if i % 2 == 0 then 1 else -1) * math.ceil(i / 2) * math.pi / 8
			local a = ev.yaw + turn
			local out = Vector3.new(-math.sin(a), 0, -math.cos(a))
			local free = 0
			for _, far in { 20, 34, 48, 62, 78 } do
				if not L.Map.lineOpen(ev.home, ev.home + out * far, 7) then
					break
				end
				free = far
			end
			local mark = free - math.abs(turn) * 6
			if mark > most then
				best, most = a, mark
			end
		end
		return best
	end

	function Sc.start(ev: any, _now: number)
		-- (the last second of it is the server's own: the second form is on its feet before anyone can move)
		local long = math.min(Config.sceneLong, ev.phaseLong - 0.4)
		ev.lead = Sc.lead(ev)
		pcall(function()
			ev.yaw = street(ev)
		end)
		ev.scene = { startsAt = I.serverNow() + math.max(0.2, ev.phaseLong - long - 0.35), long = long, lead = ev.lead, at = Kit.v3t(ev.home), body = ev.model, yaw = ev.yaw, tall = ev.height, up = ev.rootUp, floor = ev.floorY, lord = ev.lord.id, rank = ev.rank }
		safe(ev, ev.phaseLong + 1.2)
		-- (it stands in the middle of the place for it, facing whoever it is going to meet)
		pcall(function()
			ev.model:PivotTo(CFrame.new(ev.home.X, ev.floorY + ev.rootUp, ev.home.Z) * CFrame.Angles(0, ev.yaw, 0))
		end)
		for _, p in E.cityPlayers() do
			E.send(p, { monarch = { scene = ev.scene } })
		end
	end

	function Sc.late(ev: any, player: any)
		if ev.scene then
			E.send(player, { monarch = { scene = ev.scene } })
		end
	end
	return Sc
end

return Scene
