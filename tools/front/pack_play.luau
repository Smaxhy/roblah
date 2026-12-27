--[[
	A HALL'S FIGHT AS IT HAPPENED (PACK=<file> lune run tests/npc_audit gate …), drawn with the game's own
	monsters, poses and people: tools/front/pack calls it.
	VIEW=top looks down from high up; VIEW=side from the wall.
]]
local process = require("@lune/process")
return function(q: any)
	local film, CF, V = q.film, q.CF, q.V
	local env, cam, roblox = q.env, q.cam, q.roblox
	local at = V(film.at[1], film.at[2], film.at[3])
	local floor = at.Y - 3
	for _, p in film.parts do
		-- (no roof over the picture)
		if p.cf[2] - p.s[2] / 2 < floor + 13 and p.tr < 0.9 then
			local ok, part = pcall(q.slab, V(p.s[1], p.s[2], p.s[3]), CF.new(table.unpack(p.cf)), roblox.Color3.new(p.c[1], p.c[2], p.c[3]), p.m)
			if ok then
				if p.shape ~= "Block" then
					pcall(function()
						part.Shape = roblox.Enum.PartType[p.shape]
					end)
				end
				part.Transparency = p.tr
			end
		end
	end
	local Looks, R6Rig, Weapons, WeaponModels = env.hunter("Looks"), env.hunter("R6Rig"), env.hunter("Weapons"), env.hunter("WeaponModels")
	local street = env.load("StreetMotion")
	local folk, beasts, people = {}, {}, {}
	local function person(name: string, class: string, at_: any): any
		local list = {}
		for _, w in Weapons.list do
			if w.class == class and not w.unique then
				table.insert(list, w)
			end
		end
		local look = Looks.forPerson("hunter:" .. name, nil, { class = class, crowd = true, mixed = true })
		local model = R6Rig.build(look, { name = name, npc = true, weapon = if #list > 0 then { base = list[(#name * 7) % #list + 1].id, stars = 3 } else false, rank = 3 })
		R6Rig.pose(model, at_)
		model:SetAttribute("StreetRig", true)
		model:SetAttribute("Class", class)
		model.Parent = q.place
		local root = model:FindFirstChild("HumanoidRootPart")
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum then
			hum:Destroy()
		end
		local joints = {}
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = d == root
			elseif d:IsA("Motor6D") then
				joints[(string.gsub(d.Name, "Joint$", ""))] = d
			end
		end
		local p = { model = model, root = root, rig = { joints = joints } }
		table.insert(folk, p)
		return p
	end
	-- (you are one of the game's players: whom the monsters look at)
	local mine = person("You", process.env.CLASS or "fighter", CF.new(at))
	local player = env.services.Players.LocalPlayer
	player.Character = mine.model
	env.services.Players.GetPlayerByUserId = function()
		return player
	end
	local function between(a: number, b: number, k: number): number
		local d = (b - a + math.pi) % (2 * math.pi) - math.pi
		return a + d * k
	end
	local frames = film.frames
	local function put(t: number)
		local i = 1
		while i < #frames - 1 and frames[i + 1].t <= t do
			i += 1
		end
		local a, b = frames[i], frames[i + 1] or frames[i]
		local k = if b.t > a.t then math.clamp((t - a.t) / (b.t - a.t), 0, 1) else 0
		local function mix(w: any, z: any): any
			return CF.new(w.at[1] + (z.at[1] - w.at[1]) * k, w.at[2] + (z.at[2] - w.at[2]) * k, w.at[3] + (z.at[3] - w.at[3]) * k) * CF.Angles(0, between(w.yaw, z.yaw, k), 0)
		end
		mine.root.CFrame = mix({ at = a.me, yaw = a.me[4] }, { at = b.me, yaw = b.me[4] })
		for id, w in a.who do
			local p = people[id]
			local z = b.who[id] or w
			if not p then
				local what = film.what[tonumber(id)] or film.what[id] or {}
				p = person(what.name or ("Friend" .. id), what.hunter or "tanker", mix(w, w))
				people[id] = p
			end
			p.root.CFrame = mix(w, z)
			if w.pose and (w.pose ~= p.pose or (w.ago and p.ago and w.ago < p.ago - 0.1)) then
				p.model:SetAttribute("ActionPose", w.pose)
				p.model:SetAttribute("ActionAt", env.now - (w.ago or 0))
			end
			p.pose, p.ago = w.pose, w.ago
			p.model:SetAttribute("Doing", w.doing)
		end
		for id, w in a.pack do
			local z = b.pack[id] or w
			local p = beasts[id]
			if not p then
				local what = film.kinds[tonumber(id)] or film.kinds[id]
				p = q.monster(what.kind, CF.new(w.at[1], floor, w.at[3]))
				beasts[id] = p
			end
			local m = p.model
			p.ground = CF.new(w.at[1] + (z.at[1] - w.at[1]) * k, floor, w.at[3] + (z.at[3] - w.at[3]) * k) * CF.Angles(0, between(w.yaw, z.yaw, k), 0)
			p:_put()
			local set = function(name: string, v: any)
				if m:GetAttribute(name) ~= v then
					m:SetAttribute(name, v)
				end
			end
			if m:GetAttribute("PackAct") ~= w.act then
				set("PackAct", w.act)
				set("PackAt", env.now - (w.since or 0))
			end
			set("Feint", w.feint)
			set("Eyes", if w.eyes then 1 else nil)
			set("BlowTime", w.time)
			set("Charging", w.charging)
			set("BlowOut", w.out)
			set("Casting", w.casting)
			set("Special", w.special)
			p.gone = false
		end
		for id, p in beasts do
			if not a.pack[id] and not p.gone then
				p.gone = true
				p:place(CF.new(0, -500, 0))
			end
		end
		for id, p in people do
			if not a.who[id] then
				p.root.CFrame = CF.new(0, -500, 0)
			end
		end
	end
	local moments = q.moments
	if #moments == 0 then
		moments = { 0.2, 1.6, 3, 5, 8, 11 }
	end
	local view = process.env.VIEW or "over"
	local t = frames[1].t
	local FAR = tonumber(process.env.FAR) or 26
	for _, m in moments do
		while t < m do
			put(t)
			for _, p in folk do
				if p.model.Parent then
					street(p.model, cam.CFrame.Position, 1 / 30, env.now)
				end
			end
			q.step(1 / 30)
			t += 1 / 30
		end
		-- (behind you and above, looking the way you look; or straight down on it all)
		local me = mine.root.CFrame
		local look = me.LookVector
		look = V(look.X, 0, look.Z).Unit
		if view == "top" then
			cam.CFrame = q.LCF.lookAt(me.Position + V(0, FAR * 1.5, 0) - look * 9, me.Position)
		else
			cam.CFrame = q.LCF.lookAt(me.Position - look * FAR * 0.72 + V(0, FAR * 0.55, 0) + V(-look.Z, 0, look.X) * 4, me.Position + look * 6)
		end
		for _, p in folk do
			table.insert(q.cast, p)
		end
		q.shoot(string.format("%.1f s", m))
		for _ = 1, #folk do
			table.remove(q.cast)
		end
	end
end
