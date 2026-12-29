--[[
	TOLLBELLY AND VOTIVE, HALFWAY IN (BitLeveling, server): the two of the Night Carnival's cast that hold a middle
	room. Where any other mid-boss has the plain slams (server/HunterLive/Dungeon bossPattern), these two have the
	attacks they were drawn with (Hunter/CarnivalAttacks), landed by server/HunterLive/CarnivalMoves, in turns:

		Mids.arm(m)                              the moment it is a mid-boss: what it does by itself is off
		Mids.turn(inst, boss, tgt, now) -> bool  its next turn, or false: it isn't one of these

	A turn is one attack, or in its second half (Dungeon: half its Health gone) a few that belong together:
		Tollbelly   breathes you in, then rings the bell: right under its chin is where the bell isn't
		Votive      one line, answered by two more; then the candles go out, and light falls where you ran to
	What it hits with is its Gate's own number, as any mid-boss's (nothing here asks who is fighting it).
]]
local Mids = {}

-- a turn: { attack, seconds after the turn began, o? }   o: { side } a line turned so many degrees off you
Mids.SHOW = {
	tollbelly = {
		{ { { "cv_claim", 0 } }, { { "cv_number", 0 } }, { { "cv_deposit", 0 } }, { { "cv_bell", 0 } } },
		{
			{ { "cv_claim", 0 }, { "cv_bell", 1.9 } },
			{ { "cv_number", 0 }, { "cv_number", 1.5 } },
			{ { "cv_deposit", 0 }, { "cv_bell", 2.2 } },
			{ { "cv_number", 0 }, { "cv_claim", 1.6 } },
		},
	},
	votive = {
		{ { { "cv_first", 0 } }, { { "cv_answer", 0 } }, { { "cv_rest", 0 } }, { { "cv_loft", 0 } }, { { "cv_waxsolo", 0 } } },
		{
			{ { "cv_first", 0 }, { "cv_first", 1.5, 24 }, { "cv_first", 1.5, -24 } },
			{ { "cv_rest", 0 }, { "cv_loft", 1.9 } },
			{ { "cv_answer", 0 }, { "cv_first", 1.9 } },
			{ { "cv_waxsolo", 0 } },
			{ { "cv_loft", 0 }, { "cv_answer", 2.9 } },
		},
	},
}
Mids.REST = { 1.5, 1.1 } -- (between two turns, by its half: that is when you hit it)
Mids.SAY = {
	tollbelly = { "It is breathing in! Cut to its side, or stay right under its chin.", "It rings right after it breathes in now. Stay close to its jaw!" },
	votive = { "Watch the chalk: it sings down the line.", "One voice, then two. Step between the lines!" },
}
Mids.done = {} :: { [string]: number } -- (tests)

local function parts(): (any, any)
	local Npcs = require(script.Parent.Npcs) :: any
	return Npcs.MonsterAI.Carnival, Npcs.aiCtx
end

function Mids.arm(m: any)
	if Mids.SHOW[m.kind] then
		m.def.sp, m.def.late, m.counterAt = {}, nil, math.huge
		m.comes = true -- (Votive would keep its distance: it holds this room)
	end
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function Mids.turn(inst: any, boss: any, tgt: any, now: number): boolean
	local m = boss.m
	local show = Mids.SHOW[m.kind]
	local Moves, ctx = parts()
	if not show or not Moves then
		return false
	end
	if (m.busyUntil or 0) > now then
		boss.nextPattern = m.busyUntil + 0.15
		return true
	end
	local half = math.clamp(boss.phase or 1, 1, 2)
	local turns = show[half]
	if boss.showHalf ~= half then
		boss.showHalf, boss.showN = half, 0
	end
	-- (in order, from the top of each half: you learn it. What has no use now is passed over)
	local turn = nil
	local dist = flat(tgt.pos - (m.model.PrimaryPart :: BasePart).CFrame.Position).Magnitude
	for _ = 1, #turns do
		boss.showN += 1
		local t = turns[(boss.showN - 1) % #turns + 1]
		if Moves.canUse(m, { a = Moves.list[t[1][1]] }, dist, ctx) then
			turn = t
			break
		end
	end
	if not turn then
		-- (you keep away from all of it: it comes after you, and lands on you)
		ctx.move(m, tgt.pos)
		boss.nextPattern = now + 0.5
		return true
	end
	local mult = if m.enraged then 1 / 1.35 else 1 -- (its half has raised its blows already)
	boss.casts = {}
	local over = 0
	for _, step in turn do
		local id, after, off = step[1], step[2], step[3]
		local a = Moves.list[id]
		over = math.max(over, after + a.t + ((a.hits or 1) - 1) * (a.gap or 0))
		local function cast()
			if inst.done or inst.boss ~= boss or m.hum.Health <= 0 or (inst.intro and os.clock() < inst.intro.untilT - 0.2) then
				return
			end
			local live = tgt.live and tgt.live() or tgt.pos
			local at = { kind = tgt.kind, victim = tgt.victim, pos = live, live = tgt.live }
			local dir = nil
			if off then
				local root = m.model.PrimaryPart :: BasePart
				local d = flat(live - root.CFrame.Position)
				d = if d.Magnitude > 0.5 then d.Unit else flat(root.CFrame.LookVector)
				dir = CFrame.Angles(0, math.rad(off), 0):VectorToWorldSpace(d)
			end
			local c = Moves.play(m, id, at, ctx, { mult = mult, dir = dir })
			if c then
				Mids.done[id] = (Mids.done[id] or 0) + 1
				table.insert(boss.casts, c)
			end
		end
		if after > 0 then
			task.delay(after, cast)
		else
			cast()
		end
	end
	m.busyUntil = math.max(m.busyUntil or 0, now + over + 0.2)
	boss.nextPattern = now + over + Mids.REST[half]
	boss.lastMove = turn[1][1]
	boss.moves = boss.moves or {}
	boss.moves[boss.lastMove] = (boss.moves[boss.lastMove] or 0) + 1
	return true
end

return Mids
