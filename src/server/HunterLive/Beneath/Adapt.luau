--[[
	IT LEARNS (docs/DUNGEON_BENEATH.md; part 2 and 3 of the fight with THE SYSTEM). What a Hunter does too often:

		move    the same move, four times and nothing else between: it takes far less of that one
		near, far   the same distance for too long: an answer made for just there
		left, right, back, ahead   three dodges of the last four to the same side: the next blow comes with a second
		        mark on that side

	It says so once (Words.LEARNED), and it forgets again when they change: two other moves, six seconds somewhere
	else, a dodge the other way. Sums only: nothing in here touches the game, so a test can feed it by hand.

		local M = Adapt.new(o?)            o.now: a clock
		M.cast(who, id, name) -> habit?    a move was used
		M.at(who, distance) -> habit?      how far off they are now (asked every step)
		M.dodged(who, dir, face) -> habit? a dodge: where to, and which way THE SYSTEM is from them
		M.takes(who, id) -> 0..1           how much of that move's blow gets through
		M.has(who, kind) -> bool           does it know this of them?      M.habits(who) -> { kind }
		M.drop(who)                        they are gone
]]
local Adapt = {}

Adapt.TUNE = {
	move = { times = 4, others = 2, takes = 0.3 },
	range = { near = 17, far = 46, secs = 16, back = 6 },
	dodge = { of = 4, same = 3 },
}

function Adapt.new(o: any?): any
	local T = Adapt.TUNE
	local now = o and o.now or os.clock
	local M: any = { learned = 0, lost = 0 }
	local book: { [any]: any } = {}
	local function page(who: any): any
		local b = book[who]
		if not b then
			b = { last = nil, n = 0, others = {}, know = {}, band = nil, since = now(), dodges = {} }
			book[who] = b
		end
		return b
	end
	local function learn(b: any, kind: string, what: any): string?
		if b.know[kind] then
			return nil
		end
		b.know[kind] = what
		M.learned += 1
		return kind
	end
	local function forget(b: any, kind: string)
		if b.know[kind] then
			b.know[kind] = nil
			M.lost += 1
		end
	end
	function M.cast(who: any, id: string, name: string?): string?
		local b = page(who)
		if b.last == id then
			b.n += 1
		else
			b.last, b.n = id, 1
		end
		local k = b.know.move
		if k then
			if k.id == id then
				b.others = {}
			elseif not table.find(b.others, id) then
				table.insert(b.others, id)
				if #b.others >= T.move.others then
					forget(b, "move")
					b.others = {}
				end
			end
			return nil
		end
		if b.n >= T.move.times then
			b.others = {}
			return learn(b, "move", { id = id, name = name or id })
		end
		return nil
	end
	function M.at(who: any, distance: number): string?
		local b = page(who)
		local t = now()
		local band = if distance <= T.range.near then "near" elseif distance >= T.range.far then "far" else "mid"
		if band ~= b.band then
			b.band, b.since = band, t
		end
		for _, kind in { "near", "far" } do
			if b.know[kind] and band ~= kind and t - b.since >= T.range.back then
				forget(b, kind)
			end
		end
		if band ~= "mid" and not b.know[band] and t - b.since >= T.range.secs then
			b.since = t
			return learn(b, band, true)
		end
		return nil
	end
	local SIDES = { "left", "right", "back", "ahead" }
	function M.dodged(who: any, dir: Vector3, face: Vector3): string?
		local b = page(who)
		if dir.Magnitude < 0.05 or face.Magnitude < 0.05 then
			return nil
		end
		local along = dir.X * face.X + dir.Z * face.Z
		local side = dir.X * -face.Z + dir.Z * face.X -- (to the right of somebody who looks at it)
		local where = if math.abs(along) > math.abs(side) * 1.2 then (if along > 0 then "ahead" else "back") else (if side > 0 then "right" else "left")
		table.insert(b.dodges, where)
		if #b.dodges > T.dodge.of then
			table.remove(b.dodges, 1)
		end
		for _, kind in SIDES do
			if b.know[kind] and kind ~= where then
				forget(b, kind)
				b.dodges = { where }
			end
		end
		local same = 0
		for _, d in b.dodges do
			same += if d == where then 1 else 0
		end
		if same >= T.dodge.same and not b.know[where] then
			return learn(b, where, true)
		end
		return nil
	end
	function M.takes(who: any, id: string?): number
		local b = book[who]
		local k = b and b.know.move
		return if k and id and k.id == id then T.move.takes else 1
	end
	function M.has(who: any, kind: string): any
		local b = book[who]
		return b and b.know[kind] or nil
	end
	function M.habits(who: any): { string }
		local out = {}
		local b = book[who]
		for kind in b and b.know or {} do
			table.insert(out, kind)
		end
		table.sort(out)
		return out
	end
	function M.side(who: any): string?
		for _, kind in SIDES do
			if M.has(who, kind) then
				return kind
			end
		end
		return nil
	end
	function M.drop(who: any)
		book[who] = nil
	end
	return M
end

return Adapt
