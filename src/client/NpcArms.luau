--!strict
--[[
	HOW A HUNTER WHO IS NOT A PLAYER CARRIES AND SWINGS A WEAPON (BitLeveling, client; client/StreetMotion
	asks for every armed person of the city and everyone who comes into a Gate with you).
	(The owner: "Make sure the weapons are held properly aswell all weapons spears swordsetc".) Their arms
	were one motion a class, whatever they held: a sword stuck straight out in front like a stick, a spear
	swung backwards. Now what they hold decides, by the same tables as your own Hunter's:

	  nobody to fight    carried the family's way (client/WeaponHold): low, on the shoulder, planted, level
	  in a fight         the family's stance, its blows one after another (client/PlayerAnim.blowClip)
	  a spell, a heal    the cast of your own Hunter, with the staff, the book or the blade in hand
	  busy hands         (a wave, a drink, a phone: client/NpcPoses) the arm is theirs, the weapon still
	                     points where it should

	The walk stays the street's own: it goes on the joints' Transform, this goes on their C0 (the way an
	Animator and PlayerAnim share a body).
		NpcArms.wants(model, dist)                     true: this one is ours this frame
		NpcArms.over(r, model, B, dt, o)               o: { clock, speed, moving, swing, action, at, dist }
		NpcArms.let(r)                                 every joint back to how it was built
]]
local NpcArms = {}

NpcArms.FAR = 150 -- studs: past this nobody sees which way a sword points
local FIGHT = 3.4 -- seconds the stance is kept after a blow
local JOINTS = { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip" }
local STRAIGHT = { ["Right Shoulder"] = CFrame.Angles(0, math.pi / 2, 0), ["Left Shoulder"] = CFrame.Angles(0, -math.pi / 2, 0) }

local PA: any, Hold: any = nil, nil
local function parts(): any
	if not PA then
		PA = require(script.Parent:WaitForChild("PlayerAnim")) :: any
		Hold = require(script.Parent:WaitForChild("WeaponHold")) :: any
	end
	return PA
end

function NpcArms.wants(model: any, dist: number): boolean
	return dist < NpcArms.FAR and model:GetAttribute("WeaponFamily") ~= nil and not model:GetAttribute("Sheathed") and not model:GetAttribute("WarDance")
end

-- the body as PlayerAnim's maths knows one: its joints, and how each was built
local function bodyOf(r: any, model: any): any
	local key = model:GetAttribute("WeaponBase")
	local right, left = model:FindFirstChild("WeaponWristRight"), model:FindFirstChild("WeaponWristLeft")
	local t = r.arms
	if t and t.key == key and t.right == right and t.left == left then
		return t
	end
	local new: any = {
		model = model, motors = {}, base = {}, key = key, right = right, left = left,
		fight = t and t.fight or 0, go = t and t.go or 0, fast = t and t.fast or 0, frame = math.random(1, 6), owed = 0,
	}
	for _, name in JOINTS do
		local m = r[name]
		new.motors[name] = m
		local built = (t and t.base[name]) or m.C0
		-- (an arm the server had up when this client first saw them: how it was built is known)
		local want = STRAIGHT[name]
		if want and not (t and t.base[name]) then
			local off = built.Rotation:Inverse() * want
			if off.UpVector.Y < 0.995 or off.LookVector.Z > -0.995 then
				built = CFrame.new(built.Position) * want
			end
		end
		new.base[name] = built
	end
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") and (d.Name == "Right Wrist" or d.Name == "Left Wrist") then
			new.motors[d.Name] = d
			new.base[d.Name] = d.C0
		end
	end
	local A = parts()
	new.family = model:GetAttribute("WeaponFamily")
	new.kind = A.kindOf(new.family)
	local g = A.grips()
	new.way = Hold.WAYS[Hold.wayOf(new.family, g and g.FAMILIES[new.family], new.kind)]
	r.arms = new
	return new
end

function NpcArms.let(r: any)
	local t = r.arms
	if not t then
		return
	end
	r.arms = nil
	for name, m in t.motors do
		pcall(function()
			m.C0 = t.base[name]
		end)
	end
end

local stances: { [string]: any } = {}
local clips: { [string]: any } = {}
local function stanceOf(family: string): any
	local s = stances[family]
	if not s then
		s = parts().stancePose(family)
		stances[family] = s
	end
	return s
end
local CAST = { spell = { "castR", 0.24, 0.72 }, cast = { "castR", 0.24, 0.72 }, heal = { "castE", 0.28, 0.8 }, ultimate = { "castG", 0.42, 1.15 } }
local function clipFor(t: any, action: string, step: number): any
	local key = t.family .. "|" .. tostring(t.key) .. "|" .. action .. (if action == "strike" then tostring(step) else "")
	local c = clips[key]
	if c == nil then
		local ok, made = pcall(function()
			local A = parts()
			local own = CAST[action]
			if own then
				return A.clipOf({ style = own[1], power = 1, fin = action == "ultimate", contact = own[2], dur = own[3], family = t.family })
			end
			-- (every fourth is the weapon's heavy one)
			return (A.blowClip(t.family, step, step == 4, t.key))
		end)
		c = if ok and made then made else false
		clips[key] = c
	end
	return c or nil
end

function NpcArms.over(r: any, model: any, B: any, dt: number, o: any)
	local A = parts()
	local t = bodyOf(r, model)
	-- a new act: which blow of the chain it is
	local action, at = o.action, o.at
	if action and at and at ~= r.actedAt and o.clock - at < 1.5 and (action == "strike" or CAST[action]) then
		r.actedAt = at
		if action == "strike" then
			r.blowStep = if at - (r.blowAt or -10) < 2.6 then (r.blowStep or 0) % 4 + 1 else 1
		end
		r.blowAt = at
		r.clip = clipFor(t, action, r.blowStep or 1)
	end
	-- (further off it is brought up to date less often; the walk under it never waits)
	t.owed += dt
	t.frame += 1
	local every = if o.dist > 105 then 4 elseif o.dist > 70 then 2 else 1
	if t.posed and every > 1 and t.frame % every ~= 0 then
		return
	end
	dt = math.min(0.15, t.owed)
	t.owed, t.posed = 0, true

	local moving = o.moving
	local since = o.clock - (r.blowAt or -10)
	local k = 1 - math.exp(-dt * 9)
	t.fight += ((if since < FIGHT or model:GetAttribute("Blocking") == true then 1 else 0) - t.fight) * k
	t.go += ((if o.speed > (if t.go > 0.5 then 9 else 11) then 1 else 0) - t.go) * k
	t.fast += ((if o.speed > (if t.fast > 0.5 then 19 else 21) then 1 else 0) - t.fast) * k
	local right, left = 1 - (B.wR or 0), 1 - (B.wL or 0) -- (how far each hand is free)

	local p = A.blank()
	p.legs = p.legs or { 0, 0, 0, 0 }
	p.plant, p.twoHand = 0, 1
	-- the stance: the arms and the head whatever the legs do, its footwork only standing
	local up = t.fight
	local low = 1 - moving
	if up > 0.001 then
		local s = stanceOf(t.family)
		for i = 1, 5 do
			p.root[i] += (s.root[i] or 0) * up * (if i == 2 then 1 else 0.35 + 0.65 * low)
		end
		p.root[4] *= low
		for _, key in { "neck", "ra", "la", "aim", "aimL" } do
			for i = 1, 3 do
				p[key][i] = (p[key][i] or 0) + (s[key][i] or 0) * up
			end
		end
		for i = 1, 4 do
			p.legs[i] += s.legs[i] * up * low
		end
		p.plant = up * low
	end
	if t.kind == "focus" then
		p.level, p.bob = 1, math.sin(o.clock * 1.7) * 0.05
	end
	local carried = 1 - up
	if carried > 0.001 then
		-- (the walk's own arms; the way it is carried then takes the ones it needs)
		local s, out = math.deg(o.swing), 6 + 10 * t.go
		local walk = { ra = { 4 - s, out, 0 }, la = { 4 + s, out, 0 } }
		for _, key in { "ra", "la" } do
			for i = 1, 3 do
				p[key][i] += walk[key][i] * carried
			end
		end
		Hold.pose(p, t.way, walk, carried, t.go, t.fast, moving)
	end
	-- the blow itself
	local clip = r.clip
	if clip then
		if since >= clip.total then
			r.clip = nil
		elseif since >= 0 then
			A.clipInto(p, t.kind, clip, since, 1, low)
			p.easy = (p.easy or 0) * math.clamp(1 - since * 9, 0, 1)
			p.rest = (p.rest or 0) * p.easy
		end
	end
	-- (a hand that is busy is the act's own; the weapon in it still points where it should)
	for i = 1, 3 do
		p.ra[i] *= right
		p.la[i] *= left
	end
	p.twoHand *= left
	p.pull = (p.pull or 1) * right
	p.rest = (p.rest or 0) * right

	local c0 = A.offsets(t, p)
	for name, m in t.motors do
		local off = c0[name]
		if off then
			m.C0 = t.base[name] * off
		end
	end
end

return NpcArms
