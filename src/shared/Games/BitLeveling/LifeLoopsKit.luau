--[[
	THE LIFE'S LOOPS: how their cards are written (Events/Loop_*.luau). LifeLoops.luau picks one a
	year, the one the life needs most; none is ever drawn at random (weight 0), and none comes
	twice in a life.

		K.card(id, loop, when, art, title, text, choices)
			loop    = "home" | "work" | "money" | "body" | "name" | "trouble" | "friends" | "old" | "turn"
			when    = who it is for (LifeLoops.fits reads it):
			          age = { from, to }, low = n / high = n (its own bar at most / at least),
			          job = { career ids or groups }, notJob, rank = { from, to }, top = true,
			          partner = true | false | "married", want = "...", kid = { from, to } (a child of
			          that age), kids = 0, broke, rich, debt = true, heat = n, hunter = true | false,
			          flags, notFlags, first = "home", prio = n (before the others)
			choices = { { label, log, { effects }, requires?, hint? }, ... }
	EFFECTS are a result's own keys (money, stats, setFlags, schedule, remember, page...) and:
		home, work, body, name, trouble = n    moves that bar (about 4 a little, 8 a lot)
		means = n      money, in this life's own size: 1 is a third of a year's money or so
		time = -1      one of this year's things to do is gone
		act = "..."    something LifeLoops does (LL.ACTS): "review", "borrow 2", "invest stall 2"...
		partner = n, kid = n     how close they are, by that much
		wantMet = true           what the partner wanted has been answered (LifeHome.WANTS)
		kidTrait, kidDream       what it left in the child (LifeHome.MARKS, DREAMS)
	A choice's requires may say means = n (it can be paid for).
]]

local K = {}
K.META = {} :: { [string]: any }

local LOOP_KEYS = { "home", "work", "body", "name", "trouble", "act", "time", "partner", "kid", "odds", "raise", "habits", "kidTrait", "kidDream", "wantMet" }

function K.result(log: string?, fx: any?): any
	local out: any = { log = log }
	local loop: any = {}
	for k, v in fx or {} do
		if table.find(LOOP_KEYS, k) then
			loop[k] = v
		else
			out[k] = v
		end
	end
	if next(loop) then
		out.loop = loop
	end
	return out
end

function K.card(id: string, loop: string, when: any, art: string?, title: string, text: string, choices: { any }): any
	K.META[id] = { id = id, loop = loop, when = when or {} }
	local list = {}
	for _, c in choices do
		local fx = c[3] or {}
		local req = c[4]
		-- (what costs money can only be picked by someone who has it)
		if type(fx.means) == "number" and fx.means < 0 then
			req = if req then table.clone(req) else {}
			req.means = req.means or -fx.means
		end
		local out: any = { label = c[1], requires = req, hint = c[5] }
		if fx.win or fx.lose then
			-- (a check: { clash = { ... }, win = { log, fx }, lose = { log, fx } })
			out.clash, out.win, out.lose = fx.clash, K.result(fx.win[1], fx.win[2]), K.result(fx.lose[1], fx.lose[2])
		else
			out.result = K.result(c[2], fx)
		end
		table.insert(list, out)
	end
	return { id = id, title = title, text = text, weight = 0, once = true, art = art, tags = { "life" }, choices = list }
end

return K
