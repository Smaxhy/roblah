--[[
	WHAT A LIFE LEFT ON THE CITY (BitLeveling, server; Games/BitLeveling/Marks). Where each of a
	walking Hunter's marks stands goes to that Hunter alone, once a visit and again when it changes;
	client/LifeMarks builds them. Nothing is built here, and nobody else is told.

		X = LifeMarks.install(L) -> { step(now) }
]]
local People = require(script.Parent:WaitForChild("LifePeople"))

local LifeMarks = {}
LifeMarks.EVERY = 5
LifeMarks.WALL = Vector3.new(12.6, 0.1, 31)

function LifeMarks.install(L: any): any
	local S, Map, pack = L.S, L.Map, L.sim.pack
	local X: any = { sent = setmetatable({}, { __mode = "k" }) }
	-- (the stone of whoever ended the Measure: MeasureEnd.wall. By the fountain, off the lines people walk, looking at
	-- where you come into the plaza)
	local End: any = nil
	pcall(function()
		End = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("MeasureEnd"))
	end)
	local function wallOf(life: any): any?
		local w, c = End and End.wall(life), Map.marks.plaza
		return if w and c then { k = "end", how = w.how, text = w.text, by = w.by, at = c + LifeMarks.WALL, face = c + LifeMarks.WALL + Vector3.new(0, 0, 20) } else nil
	end
	-- (each mark has its own ground: two at a place stand a few steps apart)
	function X.spots(life: any): { any }
		local out = { wallOf(life) }
		for _, m in pack.marks.list(life) do
			local c = People.placeAt(Map, m.at)
			local at = c and Map.standSpot(c, 9, 2.4 + 1.5 * (m.n or 1), 2.5)
			if at then
				table.insert(out, { k = m.k, text = m.text, by = m.by, at = at, face = Vector3.new(c.X, at.Y, c.Z) })
			end
		end
		return out
	end
	local nextAt = 0
	function X.step(now: number)
		if now < nextAt or not pack.marks then
			return
		end
		nextAt = now + LifeMarks.EVERY
		for p in L.walking do
			local session = S.sessions[p]
			local life = session and L.lifeOf(session)
			if life and life.alive and not (L.busy and L.busy(p)) then
				local key = tostring(life.id) .. ":" .. #(life.marks or {}) .. ":" .. tostring((life.marks or {})[1] and life.marks[1].age) .. ":" .. tostring(End and (End.wall(life) or {}).text)
				if X.sent[p] ~= key then
					X.sent[p] = key
					local list = X.spots(life)
					if #list > 0 then
						L.event:FireClient(p, { lifeMarks = list })
					end
				end
			end
		end
		for p in X.sent do
			if not L.walking[p] then
				X.sent[p] = nil
				if p.Parent then
					L.event:FireClient(p, { lifeMarks = {} })
				end
			end
		end
	end
	return X
end

return LifeMarks
