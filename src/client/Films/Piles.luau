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
	X.keep(cf, half, mid, cloud): 0..1, if there is one: how much of a piece may be seen there (a fight keeps the view
	from the camera to the Hunter and to the foe free: ArchFx/Core). A pile with `free = true` isn't asked about, one with
	`firm = true` turns clear and keeps its size, one with `cloud = true` (dust, foam) stays further from the lens.
]]
local Piles = {}
function Piles.new(kit: any, X: any): (any, any)
	local piles = {}
	X.piles = piles
	local function pile(d: any): any
		d.n = math.ceil(d.n * (if d.fixed then 1 else X.n))
		local p = kit:pool(d)
		local most = d.n
		local q: any = { n = 0, last = 0, lost = 0, over = 0, worst = 0, def = d } -- (worst: how many it was short of at once)
		local unit, mid, base = p.size, p.mid or Vector3.zero, d.clear or 0
		function q.add(cf: CFrame, s: any, c: any?, t: number?)
			if q.n >= most then
				q.lost += 1
				q.over += 1
				q.worst = math.max(q.worst, q.over)
				return
			end
			local keep = X.keep
			if keep and not d.free then
				local v = if type(s) == "number" then Vector3.new(s, s, s) else s
				local k = keep(cf, unit * v * 0.5, mid * v, d.cloud)
				if k <= 0.03 then
					return
				elseif k < 1 then
					t = 1 - (1 - (t or base)) * k
					if not d.firm then
						s = v * (0.4 + 0.6 * k)
					end
				end
			end
			q.n += 1
			p:set(q.n, cf, s, c, t)
		end
		function q.flush()
			for i = q.n + 1, q.last do
				p:off(i)
			end
			q.last, q.n, q.over = q.n, 0, 0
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
