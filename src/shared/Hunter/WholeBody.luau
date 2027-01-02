--[[
	NOBODY IS EVER MISSING A PIECE (each client). A figure's limbs go unseen under the meshes drawn on
	them (Hunter/GarbClient), and its hair and its face are nothing but meshes. A mesh can fail (the
	device's memory for them is short), come late, or be taken away. Here everyone drawn is looked at a
	few times a second: a limb with nothing on it, a head without its hair or its face, gets a plain
	stand-in in the right colours, and loses it again the moment the real one is there.

		WholeBody.start(GarbClient)
		WholeBody.step(now)              -- (every frame; looks EVERY seconds. Also the tests')
		WholeBody.missing(fig)           -- what of a figure has nothing to show: { ["Left Arm"] = true, hair = true }
		WholeBody.standing               -- how many stand-ins are up now
]]
local GarbFar = require(script.Parent:WaitForChild("GarbFar"))

local WholeBody = {}
WholeBody.EVERY = 0.2 -- seconds between two looks at everybody
WholeBody.LIMB_WAIT = 0.1 -- a limb gone this long gets its stand-in
WholeBody.HEAD_WAIT = 0.8 -- the hair and the face: they usually come a moment after the rest
WholeBody.standing = 0

local LIMBS = { "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
local C: any = nil
local states: { [any]: any } = {} -- (a figure -> { since = { [what] = time }, up = { [what] = the stand-in } })

local function weldOf(p: any): any
	return p:FindFirstChildWhichIsA("Weld") or p:FindFirstChildWhichIsA("WeldConstraint")
end

-- (what a piece is never changes: read once. Every look at everybody asked four things of each of some thirty pieces)
local kinds: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
local function kindOf(p: any): any
	local k = kinds[p]
	if k == nil then
		k = if p:GetAttribute("GarbBody") then "body" elseif p:GetAttribute("Face") then "face" elseif p.Name == "HairShell" then "hair" else ""
		kinds[p] = k
	end
	return k
end

function WholeBody.missing(fig: any): { [string]: boolean }
	local model = fig.model
	local out: { [string]: boolean } = {}
	if fig.fade >= 1 then
		return out -- (gone on purpose: a vanish)
	end
	local on: { [string]: boolean } = {}
	-- the joined meshes of someone further off: one a limb, the head's with its hair and face
	for _, m in fig.far or {} do
		local w = m.Parent and m.Material ~= Enum.Material.Neon and weldOf(m)
		if w and w.Part0 then on[w.Part0.Name] = true end
	end
	if on.Head and on.Torso and on["Right Arm"] and on["Left Arm"] and on["Right Leg"] and on["Left Leg"] then
		return out -- (all there: nothing more to read)
	end
	local hair, face = on.Head == true, on.Head == true
	local hairWanted, faces, faceLaid = false, 0, 0
	for p in fig.parts do
		local kind = kindOf(p)
		if kind == "" or p.Parent == nil then
			continue
		end
		local m = fig.laid[p]
		local laid = m ~= nil and m.Parent ~= nil
		if kind == "body" then
			local limb = if laid then GarbFar.limbOf(p) else nil
			if limb then on[limb.Name] = true end
		elseif kind == "face" then
			faces += 1
			if laid then faceLaid += 1 end
		elseif kind == "hair" then
			hairWanted = true
			hair = hair or laid
		end
	end
	for _, name in LIMBS do
		local limb = model:FindFirstChild(name)
		if limb and limb.Transparency >= 1 and not on[name] then out[name] = true end
	end
	-- (what R6Rig draws where no mesh can be made at all)
	if hairWanted and not hair and not model:FindFirstChild("HairPlain") then out.hair = true end
	if faces > 0 and not face and faceLaid < faces * 0.6 and not model:FindFirstChild("FaceBit") then out.face = true end
	return out
end

local function limbStand(fig: any, name: string): any
	local limb = fig.model:FindFirstChild(name)
	local s = Instance.new("Part")
	s.Name = "StandIn"
	s.Size = limb.Size
	s.CFrame = limb.CFrame
	s.Color = limb.Color -- (the server gives a limb its clothes' colour: Hunter/Outfit)
	s.Material = Enum.Material.SmoothPlastic
	s.Transparency = fig.fade
	C.dressUp(s)
	local w = Instance.new("Weld")
	w.Part0, w.Part1 = limb, s
	w.Parent = s
	s.Parent = fig.model
	return s
end

-- (Roblox's own shapes for a face and for hair: Hunter/R6Rig draws them on the model; they're kept
-- together apart from it, so what reads the model's own pieces never takes them for its hair)
local function headStand(fig: any, what: string): any
	local model = fig.model
	local rig = (require :: any)((script :: any).Parent:WaitForChild("R6Rig"))
	local had = {}
	for _, c in model:GetChildren() do had[c] = true end
	local box = Instance.new("Folder")
	box.Name = "StandIn"
	pcall(if what == "hair" then rig.plainHair else rig.plainFace, model)
	for _, c in model:GetChildren() do
		if not had[c] then
			if c:IsA("BasePart") then
				C.dressUp(c)
				c.Transparency = math.max(c.Transparency, fig.fade)
			end
			c.Parent = box
		end
	end
	box.Parent = model
	return box
end

local function look(fig: any, now: number)
	local st = states[fig]
	if C.settle then C.settle(fig) end -- (a limb whose mesh went shows itself again)
	-- (drawn, then taken away: it's laid again)
	if fig.shown ~= nil and not fig.busy and not fig.dirty then
		for p, m in fig.laid do
			if m.Parent == nil and p.Parent ~= nil then
				fig.laid[p] = nil
				fig.dirty = true
			end
		end
		for _, m in fig.far or {} do
			if m.Parent == nil then fig.dirty = true end
		end
	end
	local miss = WholeBody.missing(fig)
	if next(miss) == nil and not st then
		return
	end
	if not st then
		st = { since = {}, up = {} }
		states[fig] = st
	end
	for what in miss do
		local since = st.since[what] or now
		st.since[what] = since
		local wait = if fig.shown ~= nil and not fig.busy then 0 elseif what == "hair" or what == "face" then WholeBody.HEAD_WAIT else WholeBody.LIMB_WAIT
		if now - since >= wait then
			local up = st.up[what]
			if not up or up.Parent == nil then
				local ok, made = pcall(if what == "hair" or what == "face" then headStand else limbStand, fig, what)
				st.up[what] = if ok then made else nil
				if ok then WholeBody.standing += 1 end
			end
		end
	end
	for what in table.clone(st.since) do
		if not miss[what] then
			st.since[what] = nil
			local up = st.up[what]
			if up then
				up:Destroy()
				st.up[what] = nil
				WholeBody.standing -= 1
			end
		end
	end
	if next(st.since) == nil then states[fig] = nil end
end

local at = -1
function WholeBody.step(now: number)
	if not C or now - at < WholeBody.EVERY and now >= at then
		return
	end
	at = now
	for fig, st in states do
		if C.figs[fig.model] ~= fig then
			for _ in st.up do WholeBody.standing -= 1 end
			states[fig] = nil
		end
	end
	for model, fig in C.figs do
		if model.Parent ~= nil then look(fig, now) end
	end
end

function WholeBody.start(client: any)
	C = client
	game:GetService("RunService").Heartbeat:Connect(function()
		WholeBody.step(os.clock())
	end)
end
function WholeBody.use(client: any) -- (the tests')
	C = client
end

return WholeBody
