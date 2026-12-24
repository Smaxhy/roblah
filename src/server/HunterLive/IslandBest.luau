--[[
	HOW FAR AN ISLAND WAS TAKEN (BitLeveling, server). Most crews lose. What they held is still
	worth something, and the best any crew has done is remembered until somebody does better.

	A result is 0 to 100: the tasks held (40), the lord met (10), and how far its Health was
	brought down (50). A win is 100. It decides what a lost arc pays (IslandOps pay) and it is
	kept in the game's own record (a DataStore, one entry per island, the same for every server;
	without one, this server's memory). The harbour's board and the call show it.

		B = IslandBest.new(ORDER)
			B.measure(ops, fight, outcome) -> { score, words, tasks, of, left? }
			B.record(arc, res, crew) -> beaten: boolean       (kept in the background)
			B.of(arc) -> { score, words, crew, at, won } | nil
			B.words(arc) -> string | nil                      B.load()
]]

local Outbox = require(script.Parent.Parent.Outbox)

local IslandBest = {}
IslandBest.AGAIN = 600 -- seconds before the record is read again (another server may have beaten it)

function IslandBest.new(order: { string }): any
	local B: any = { kept = {}, readAt = -math.huge }
	local function store(): any
		local ok, s = pcall(function()
			return game:GetService("DataStoreService"):GetDataStore("BL_IslandBest")
		end)
		return if ok then s else nil
	end
	local function sound(r: any): boolean
		return type(r) == "table" and type(r.score) == "number" and type(r.words) == "string"
	end
	function B.load()
		B.readAt = os.clock()
		task.spawn(function()
			local s = store()
			for _, arc in order do
				local ok, r = pcall(function()
					return s:GetAsync(arc)
				end)
				if ok and sound(r) and r.score >= (B.kept[arc] and B.kept[arc].score or -1) then
					B.kept[arc] = r
				end
			end
		end)
	end
	function B.measure(ops: any, fight: any, outcome: string): any
		local done, of = 0, 0
		for _, g in ops.goals do
			of += 1
			done += if g.state == "done" then 1 else 0
		end
		local low = if fight then math.clamp(fight.low or 1, 0, 1) else nil
		local res = { tasks = done, of = of, left = low }
		if outcome == "won" then
			res.score, res.words = 100, "Won"
			return res
		end
		res.score = math.floor(40 * done / math.max(1, of) + (if low then 10 + 50 * (1 - low) else 0) + 0.5)
		res.words = string.format("%d of %d tasks held", done, of) .. (if low then string.format(", %s down to %d%%", fight.name or "the lord", math.ceil(low * 100)) else "")
		return res
	end
	function B.of(arc: string): any?
		if os.clock() - B.readAt > IslandBest.AGAIN then
			B.load() -- (in the background: the next look has it)
		end
		return B.kept[arc]
	end
	function B.words(arc: string): string?
		local r = B.of(arc)
		if not r then
			return nil
		end
		return (if r.score >= 100 then "Freed before" else "Best so far: " .. r.words) .. string.format(", by a crew of %d", r.crew or 1)
	end
	function B.record(arc: string, res: any, crew: number): boolean
		local mine = { score = res.score, words = res.words, crew = crew, at = os.time() }
		local was = B.kept[arc]
		local beaten = res.score > 0 and res.score > (was and was.score or 0)
		if beaten then
			B.kept[arc] = mine
			Outbox.send("island_" .. arc, function()
				local s = store()
				if not s then
					return
				end
				s:UpdateAsync(arc, function(old: any)
					if sound(old) and old.score >= mine.score then
						B.kept[arc] = old
						return nil
					end
					return mine
				end)
			end)
		end
		return beaten
	end
	return B
end

return IslandBest
