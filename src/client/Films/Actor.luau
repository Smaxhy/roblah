--!native
--!optimize 2
--[[
	THE SYSTEM AND ITS GUARDIANS IN A FILM (client/Films): their bodies are Bodies.rig, how they stand and move is
	client/Beneath/Anim: the film says it in the same words as the fight does, over its own seconds.

		local a = Actor.new(kit, "the_system", { tall = 32, ... Bodies.rig's own })     Actor.on(rig, design, i): one of many
		a:line({ { 11.0, a.pose("idle") }, { 11.9, a.pose("raise_hand") }, { 13.5, a.pose("close_fist", 3, { ... }) } })
		                         the whole film of it: poses at their seconds, one smooth line between them
		a.pose(act, n?, more?)   the n-th pose of one of its acts (else the last one), and what is different here
		a:at(t, root, o?)        puts it there. root: the floor's middle under it, it looks along -Z. o (all may be missing):
		                         look, aim = places in the world; rings = four turns; wide, broke, rise, swing = as in Anim;
		                         breath = the time of its breath, when that isn't the film's (everything stands still)
		a:off(), a.r             the rig itself (form, lit, tint, fade, size)
		a:point("Tip")           a place of its body now (Eyes, Palm, PalmL, Pinch, Heart, Tip, TipL, Grip2, Edge)
	Needs Actor.Anim (in the game it finds client/Beneath/Anim by itself).
]]
local Actor: any = {}
Actor.__index = Actor
local CF = CFrame.new
local BOTH = { B = { "R", "L" }, H = { "HR", "HL" }, G = { "GR", "GL" }, F = { "FR", "FL" }, Feet = { "FootR", "FootL" }, P = { "PR", "PL" }, B2 = { "R2", "L2" } }

local function anim(): any
	if Actor.Anim == nil then
		Actor.Anim = require(script.Parent.Parent:WaitForChild("Beneath"):WaitForChild("Anim")) :: any
	end
	return Actor.Anim
end
-- what is said of both sides, said of each
local function spread(into: any, pose: any): any
	for name, v in pose do
		if BOTH[name] then
			local w = if type(v) == "number" then { v } else v
			into[BOTH[name][1]], into[BOTH[name][2]] = w, w
		end
	end
	for name, v in pose do
		if not BOTH[name] then
			into[name] = if type(v) == "number" then { v } else v
		end
	end
	return into
end

local count = 0
function Actor.new(kit: any, design: string, o: any?): any
	local r = kit:rig(design, o)
	return r and Actor.on(r, design, 1)
end
-- (one of the n bodies of a rig that stands there several times)
function Actor.on(r: any, design: string, i: number): any
	local a: any = setmetatable({ r = r, design = design, i = i }, Actor)
	count += 1
	a.key = "film" .. count
	-- a pose of its own acts, whole: with what it does at rest in everything the act says nothing about
	function a.pose(act: string, n: number?, more: any?): any
		local A = anim()
		local out = table.clone(A.STANCE[design] or {})
		if act ~= "idle" then
			local one = A.act(design, act)
			for i, key in one.keys do
				if n == nil or i <= n then
					for name, v in key[2] do
						out[name] = v
					end
				end
			end
		end
		return if more then spread(out, more) else out
	end
	return a
end
function Actor:line(keys: { any }, o: any?)
	local A = anim()
	local t0, t1 = keys[1][1], keys[#keys][1]
	local list = {}
	for i, q in keys do
		list[i] = { q[1] - t0, spread({}, q[2]) }
	end
	self.from, self.long = t0, t1 - t0
	A.ACTS[self.design] = A.ACTS[self.design] or {}
	A.ACTS[self.design][self.key] = { id = self.key, keys = list, stay = true, total = t1 - t0, hit = t1 - t0, top = t1 - t0, still = o and o.still }
end
function Actor:at(t: number, root: CFrame, o: any?)
	local A, r = anim(), self.r
	o = o or {}
	local size = r.s / (A.SIZE[self.design] or 1) -- (Anim speaks of a body at the size it was made for)
	local function own(p: Vector3?): Vector3?
		return if p then root:PointToObjectSpace(p) / size else nil
	end
	local k = math.clamp((t - self.from) / self.long, 0, 1)
	local pose = A.at(self.design, self.key, k, {
		t = o.breath or t, size = size, look = own(o.look), aim = own(o.aim), angles = o.rings, wide = o.wide, broke = o.broke, rise = o.rise, swing = o.swing, lift = 1,
	})
	if o.more then
		for name, cf in o.more do
			pose[name] = (pose[name] or CF()) * cf
		end
	end
	self.root = root
	r:pose(pose, root, self.i)
end
function Actor:off()
	self.r:off(self.i)
end
-- (a place its model has an Attachment for)
function Actor:point(name: string): Vector3
	local r = self.r
	self.where = self.where or {}
	local q = self.where[name]
	if q == nil then
		local d = r.design
		local p = d.points and d.points[name]
		local j = p and d.joints[p.joint]
		q = if j then { j.name, p.at - j.at } else false
		self.where[name] = q
	end
	if not q then
		return r:at("Head", self.i).Position
	end
	return (r:at(q[1], self.i) * CF(q[2] * r.s)).Position
end
return Actor
