--[[
	WHO DID HOW MUCH (the Monarch Invasion, server). Damage is counted by the server as it lands, never
	told by a player. The invasion opens one of these and hands it every blow.

		T = Tally.new(I, ev)
		T:dealt(player, amount, onMonarch)     a blow: on the Monarch, or on what came before it
		T:healed(player, share)                gave somebody else this share of their Health back
		T:guarded(player)                      turned a blow of the Monarch's on a guard
		   (both are worth so many seconds of that Hunter's own blows: Config.spoils.heal and .guard)
		T:lead() -> player?                    the most damage to the Monarch in its first form: the
		                                       star of the scene (nobody hit it? whoever did the most before)
		T:top(n, me) -> rows                   { { name, dealt, me? } }, the most first
		T:ranking() -> list                    { { player, dealt, stage1, helped, share, effort, place } }, the most first
	TWO MEASURES. The place is by what a Hunter did to it, whoever they are. What they are PAID by is their
	effort: how many seconds of a typical Hunter OF THEIR OWN RANK's blows that was. So somebody on their first
	day beside an S-rank gets a full part for a full fight, and it is never "you did too little to count".
]]
local Tally = {}
Tally.__index = Tally

function Tally.new(I: any, ev: any): any
	local Scaling = require(I.shared.Parent:WaitForChild("Scaling")) :: any
	return setmetatable({ I = I, ev = ev, rows = {}, total = 0, second = function(player: any): number
		local r = math.clamp(math.max(1, I.E.rankOfPlayer(player)), 1, 6)
		return Scaling.typicalUnit(r) * Scaling.OPEN.rate[r] * I.times(ev, r) -- (what one of that rank does to it in a second)
	end }, Tally)
end

function Tally:row(player: any): any
	local r = self.rows[player]
	if not r then
		r = { player = player, uid = player.UserId, name = player.DisplayName or player.Name, dealt = 0, waves = 0, stage1 = 0, stage2 = 0, helped = 0, hits = 0, best = 0, effort = 0, second = self.second(player) }
		self.rows[player] = r
	end
	return r
end

function Tally:dealt(player: any, amount: number, onMonarch: boolean?)
	if not (amount > 0) then
		return
	end
	local r = self:row(player)
	r.dealt += amount
	r.hits += 1
	r.effort += amount / r.second
	self.total += amount
	if not onMonarch then
		r.waves += amount
	else
		r[if self.ev.stage >= 2 then "stage2" else "stage1"] += amount
		r.best = math.max(r.best, amount)
	end
	self.at = os.clock()
end

local function helped(self: any, player: any, seconds: number)
	if seconds > 0 then
		local r = self:row(player)
		r.helped += seconds * r.second
		r.effort += seconds
		self.total += seconds * r.second
	end
end
function Tally:healed(player: any, share: number)
	helped(self, player, math.clamp(share, 0, 1) * self.I.cfg.spoils.heal)
end
function Tally:guarded(player: any)
	helped(self, player, self.I.cfg.spoils.guard)
end

local function here(I: any, p: any): boolean
	return p.Parent ~= nil and I.E.inCity(p)
end

function Tally:lead(): any
	local best, most = nil, 0
	for _, field in { "stage1", "dealt", "helped" } do
		for p, r in self.rows do
			if r[field] > most and here(self.I, p) then
				best, most = p, r[field]
			end
		end
		if best then
			return best
		end
	end
	-- (an admin jumped to the scene and nobody has struck a blow yet: whoever stands nearest)
	local near, far = nil, math.huge
	for _, p in self.I.E.cityPlayers() do
		local root = self.I.E.rootOf(p)
		local d = if root then self.I.Kit.flat(root.Position, self.ev.home) else math.huge
		if d < far then
			near, far = p, d
		end
	end
	return near
end

function Tally:ranking(): { any }
	local list = {}
	for p, r in self.rows do
		if r.dealt + r.helped > 0 then
			table.insert(list, { player = p, uid = r.uid, name = r.name, dealt = r.dealt, stage1 = r.stage1, helped = r.helped, best = r.best, hits = r.hits, effort = r.effort, share = (r.dealt + r.helped) / math.max(1, self.total) })
		end
	end
	table.sort(list, function(a, b)
		if a.share ~= b.share then
			return a.share > b.share
		end
		return a.uid < b.uid
	end)
	for i, r in list do
		r.place = i
	end
	return list
end

function Tally:top(n: number, me: any?): { any }
	local out = {}
	for i, r in self:ranking() do
		if i > n then
			break
		end
		table.insert(out, { name = r.name, dealt = math.floor(r.dealt), me = (me ~= nil and r.player == me) or nil })
	end
	return out
end

return Tally
