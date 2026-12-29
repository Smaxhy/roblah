--!native
--!optimize 2
--[[
	PILES (client/Films): pieces nobody owns. Whatever asks for one this frame gets the next; what is left over
	at the end of the frame is put away.
		local pile, flush = Piles.new(kit, X)        X.n = how much of everything this computer gets (0..1)
		local ash = pile({ mesh = "billow1", n = 420, mat = "Slate" })      fixed = true: the whole number everywhere
		ash.add(cf, size, color?, clear?)            (asked for more than it holds: counted in .lost)
		flush()                                      once, when the frame is worked out
	X.piles: all of them (tests read .lost).
]]
local Piles = {}
function Piles.new(kit: any, X: any): (any, any)
	local piles = {}
	X.piles = piles
	local function pile(d: any): any
		d.n = math.ceil(d.n * (if d.fixed then 1 else X.n))
		local p = kit:pool(d)
		local most = d.n
		local q: any = { n = 0, last = 0, lost = 0, def = d }
		function q.add(cf: CFrame, s: any, c: any?, t: number?)
			if q.n >= most then
				q.lost += 1
				return
			end
			q.n += 1
			p:set(q.n, cf, s, c, t)
		end
		function q.flush()
			for i = q.n + 1, q.last do
				p:off(i)
			end
			q.last, q.n = q.n, 0
		end
		table.insert(piles, q)
		return q
	end
	return pile, function()
		for _, q in piles do
			q.flush()
		end
	end
end
return Piles
