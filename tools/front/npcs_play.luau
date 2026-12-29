--[[
	WHAT REALLY HAPPENED, FILMED: the people of tests/npc_watch (FILM=<file> lune run tests/npc_audit city …)
	drawn with the game's own bodies and poses, in the street it happened in. tools/front/npcs calls it.
		{ at, what = { [id] = { hunter, name, rank } }, frames = { { t, me, who = { [id] = {…} } } }, parts }
	More arguments: the seconds to take a picture at.
]]
return function(q: any)
	local film, CF, V = q.film, q.CF, q.V
	local env, cam = q.env, q.cam
	for _, p in film.parts do
		local c = q.roblox.Color3.new(p.c[1], p.c[2], p.c[3])
		local ok, part = pcall(q.slab, V(p.s[1], p.s[2], p.s[3]), CF.new(table.unpack(p.cf)), c, p.m, if p.shape ~= "Block" then p.shape else nil)
		if ok then
			part.Transparency = p.tr
		end
	end
	local at = V(film.at[1], film.at[2], film.at[3])
	local frames = film.frames
	local people = {}
	local function between(a: number, b: number, k: number): number
		local d = (b - a + math.pi) % (2 * math.pi) - math.pi
		return a + d * k
	end
	-- (each body put where it was at that second, between two moments written down)
	local function put(t: number)
		local i = 1
		while i < #frames - 1 and frames[i + 1].t <= t do
			i += 1
		end
		local a, b = frames[i], frames[i + 1] or frames[i]
		local k = if b.t > a.t then math.clamp((t - a.t) / (b.t - a.t), 0, 1) else 0
		for id, w in a.who do
			local z = b.who[id] or w
			local cf = CF.new(w.at[1] + (z.at[1] - w.at[1]) * k, w.at[2] + (z.at[2] - w.at[2]) * k, w.at[3] + (z.at[3] - w.at[3]) * k) * CF.Angles(0, between(w.yaw, z.yaw, k), 0)
			local p = people[id]
			if not p then
				local what = film.what[tonumber(id)] or film.what[id] or {}
				p = q.person({ name = what.name or "Citizen", seed = id, class = what.hunter, k = tonumber(id), rank = what.rank, at = cf })
				people[id] = p
			end
			p.root.CFrame = cf
			local m = p.model
			local n = if k > 0.5 then z else w
			local set = function(name: string, v: any)
				if m:GetAttribute(name) ~= v then
					m:SetAttribute(name, v)
				end
			end
			if m:GetAttribute("Doing") ~= n.doing then
				set("Doing", n.doing)
				set("DoingAt", env.now - (n.since or 0))
			end
			set("DoingK", n.k)
			set("SeatY", n.seat)
			set("Hands", n.hands)
			if n.pose and n.pose ~= p.pose or (n.ago and p.ago and n.ago < p.ago - 0.2) then
				set("ActionPose", n.pose)
				set("ActionAt", env.now - (n.ago or 0))
			end
			p.pose, p.ago = n.pose, n.ago
			set("LookAt", n.eye and V(n.eye[1], n.eye[2], n.eye[3]) or nil)
		end
		for id, p in people do
			if not a.who[id] then
				p.root.CFrame = CF.new(0, -500, 0)
			end
		end
	end
	local moments = {}
	for i = 4, #q.args do
		table.insert(moments, tonumber(q.args[i]))
	end
	if #moments == 0 then
		moments = { -0.6, 1, 2.5, 5, 8, 12 }
	end
	-- (seen from where the player stood, a little higher)
	local me = frames[1].me or { at.X + 40, 3, at.Z, 0 }
	local from = V(me[1], 0, me[3]) - V(at.X, 0, at.Z)
	from = if from.Magnitude > 1 then from.Unit else V(0, 0, 1)
	local back = 44
	cam.FieldOfView = 58
	cam.CFrame = CF.lookAt(at + from * back + V(0, 19, 0), at + V(0, 2, 0))
	local t = frames[1].t
	for _, m in moments do
		while t < m do
			put(t)
			q.step(1 / 30)
			t += 1 / 30
		end
		q.shoot(string.format("%.1f s", m))
	end
end
