--[[
	WHAT THE SERVER SAYS WHEN AN ULTIMATE GOES OFF, for playing one offline.
	Takes(FILE) -> { of = (ab) -> { { t, d } }, true size, seconds }
	A move with a play of its own says it beat by beat. Those are recorded from the real server code
	(tests/move_play_check beats FILE) for one move of each play and form; here they are given the
	ultimate's own name, element and sizes. A move without one says it in one message.
]]
local fs = require("@lune/fs")
local serde = require("@lune/serde")

return function(file: string)
	local by = {}
	for _, t in serde.decode("json", fs.readFile(file)) do
		by[t.play .. " " .. t.form] = t
	end
	local T = {}
	local function clone(v: any): any
		if type(v) ~= "table" then
			return v
		end
		local out = {}
		for k, x in v do
			out[k] = clone(x)
		end
		return out
	end
	function T.of(ab: any, player: number?): ({ any }, number)
		local out = {}
		local take = ab.play and by[ab.play .. " " .. tostring(ab.form)]
		if not take then
			local L = tonumber(ab.range) or 30
			local lane = ab.kind == "beam" or ab.kind == "dash"
			local aimed = ab.center == "aim" or ab.center == "target" or ab.center == "front"
			local to = if lane then { 0, 3, -L } elseif aimed then { 0, 3, -math.clamp(L * 0.7, 6, 40) } else { 0, 3, -8 }
			local r = tonumber(ab.radius) or tonumber(ab.splash)
			local size = if lane then L elseif ab.kind == "aoe" and ab.arc then L else r or 9
			table.insert(out, { t = 0, main = true, d = {
				fx = "ability", ability = ab.id, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot, casterClass = ab.class, player = player or 1, rank = 6,
				at = { 0, 3, 0 }, dir = { 0, 0, -1 }, floor = 0, radius = ab.radius, range = ab.range, duration = ab.duration, to = to, targets = { to }, healed = { { 0, 3, 0 } },
			} })
			return out, size
		end
		local row = take.row
		local near = 4.3 -- (where the dummy stood: things at it stay there)
		local kp = (tonumber(ab.range) or tonumber(ab.radius) or 1) / (tonumber(row.range) or tonumber(row.radius) or tonumber(ab.range) or tonumber(ab.radius) or 1)
		local kr = if ab.radius and row.radius then ab.radius / row.radius else kp
		local kw = if ab.width and row.width then ab.width / row.width else 1
		local function place(v: any): any
			local x, z = v[1] - 3000, v[3] - 3000
			local far = math.sqrt(x * x + z * z)
			local k = if far > near + 6 then kp else 1
			return { x * k, v[2] - 1, z * k }
		end
		local size = 0
		for _, b in take.beats do
			local d = clone(b.d)
			if d.fx ~= "ability" and d.fx ~= "play" then
				continue
			end
			for k, v in d do
				if type(v) == "table" and type(v[1]) == "number" and v[1] > 2500 then
					d[k] = place(v)
				elseif type(v) == "table" and type(v[1]) == "table" then
					for i, x in v do
						if type(x[1]) == "number" and x[1] > 2500 then
							v[i] = place(x)
						elseif type(x[1]) == "table" then -- (a line: from, to)
							for j, y in x do
								x[j] = place(y)
							end
						elseif type(x[2]) == "number" and x[2] > 2500 then -- (one that walks)
							v[i] = { x[1], x[2] - 3000, x[3] - 3000 }
						end
					end
				end
			end
			if tonumber(d.radius) then
				d.radius *= kr
				-- (a leash's is how far it may be drawn out, and the first message's is the whole move's)
				-- (nor are how HIGH a juggle throws it up, or how big a hanging rock could yet grow: pressed early it falls smaller)
				if d.fx == "play" and d.ev ~= "latch" and d.ev ~= "hang" and not (d.play == "juggle" and d.ev == "up")
					and not (d.play == "constellation" and d.ev == "night") then -- (how far its stars MAY be set: it falls as wide as they were)
					size = math.max(size, d.radius)
				end
			end
			if tonumber(d.width) then
				d.width *= kw
			end
			if tonumber(d.range) then
				d.range *= kp
			end
			d.ability, d.element, d.tier, d.slot, d.player, d.floor = ab.id, ab.element, ab.tier, ab.slot, player or 1, 0
			if d.casterClass then
				d.casterClass = ab.class
			end
			if d.class then
				d.class = ab.class
			end
			if d.ev == "spent" and d.play == "riposte" then
				-- (nobody struck them while it was recorded: here somebody does, and it answers)
				d.ev, d.at, d.to, d.dir, d.radius = "answer", { 0, 3, 0 }, { 0, 3, -5 }, { 0, 0, -1 }, ab.radius
				size = math.max(size, ab.radius or 0)
			end
			table.insert(out, { t = b.t, d = d })
		end
		return out, size
	end
	return T
end
