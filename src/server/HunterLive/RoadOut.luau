--[[
	A LAND SOMEBODY TOLD YOU ABOUT, on the server (Games/BitLeveling/RoadOut has who, what and when; LifePeople stands
	them up). This takes a Hunter there, and sees when the first job of a land is done: it counts as a Gate won for the
	next rank, once a life each, and whoever sent them has a word to say about it.

		X = RoadOut.install(L) -> { step(now), go(player, to?) -> { ok, error?, toast? }, open(id) -> boolean }
			go: to the land they were told about (NEXT GOAL), or the one named
]]
local RoadOut = {}
RoadOut.EVERY = 3
RoadOut.AFTER = 7 -- seconds after the job's own notice

function RoadOut.install(L: any): any
	local S, sim = L.S, L.sim
	local pack = sim.pack
	local HW = L.HW
	local X: any = {}

	local function lifeOf(p: any): any
		local session = S.sessions[p]
		return session and L.lifeOf(session) or nil
	end
	-- (an island in the middle of its great days takes crews, not visitors: nobody sends you there then)
	function X.open(id: string): boolean
		local A = L.arcs
		if not A or not A.islandOpen or not L.travel then
			return false
		end
		if A.islands and A.islands.run then
			local ok, sky = pcall(function()
				return A.islands.run.arc == id
			end)
			if ok and sky then
				return false
			end
		end
		local ok, open = pcall(A.islandOpen, id)
		return ok and open == true
	end
	function X.go(p: any, to: string?): any
		local life = lifeOf(p)
		local road = life and pack.roads and pack.roads.now(life)
		local id = to or road and road.to
		if not id or not L.travel then
			return { ok = false, error = "The travel desk is by every City Line stop." }
		end
		if not X.open(id) then
			return { ok = false, error = L.arcs and L.arcs.islandWhy and L.arcs.islandWhy(id) or "Nobody goes there today. Try again later." }
		end
		return L.travel.go(p, id)
	end

	local nextAt = 0
	function X.step(now: number)
		if now < nextAt or not pack.roads then
			return
		end
		nextAt = now + RoadOut.EVERY
		for p in L.walking do
			local life = lifeOf(p)
			if not life or not life.alive then
				continue
			end
			for _, d in pack.roads.done(sim, life) do
				local counts = HW.state(life).counts
				local rank = HW.playerRank(sim, life)
				if type(counts) == "table" and rank < 4 then
					counts.won = (tonumber(counts.won) or tonumber(counts.raids) or 0) + 1
				end
				task.delay(RoadOut.AFTER, function()
					if not p.Parent or lifeOf(p) ~= life then
						return
					end
					local up = pack.opening and pack.opening.rankUp and pack.opening.rankUp(sim, life)
					local text = d.road.name .. " is on your record now." .. (if up then " " .. up.text .. "." else "")
					pcall(S.pushTo, p, { notice = { key = "road:" .. d.road.id, level = "important", tone = "good", title = if rank < 4 then "THAT COUNTS AS A GATE" else "YOU'VE BEEN THERE", text = text } })
					if d.line then
						task.delay(5, function()
							if p.Parent and lifeOf(p) == life then
								L.event:FireClient(p, { fx = "story", who = d.who, line = d.line, tone = "party" })
							end
						end)
					end
				end)
			end
		end
	end
	return X
end

return RoadOut
