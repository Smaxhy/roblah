--[[
	FACES THAT MOVE: everybody near enough to be drawn in full blinks now and then, winces when hit,
	shouts on a big blow or an ultimate, and shuts their eyes when they fall.

	The face is a handful of modelled shapes on the head (Hunter/Face). For a blink its eyes go unseen
	for a tenth of a second and a closed pair shows; a wince or a shout does the same with the mouth.
	One extra mesh each, made once for everybody (Hunter/GarbClient's templates) and laid on a head the
	first time it's needed. Nobody further off than the full figures has any.

		FaceMoves.start(PlayerAnim?)       -- on each client, once
		FaceMoves.show(model, "wince" | "shout", seconds)
		FaceMoves.step(now)                -- every frame (also the tests')
]]
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FaceMoves = {}
FaceMoves.BLINK = 0.11 -- seconds shut
FaceMoves.EVERY = { 2.4, 6.5 } -- seconds between two blinks
FaceMoves.LOOK = 0.15 -- (health is looked at this often)

-- what each shows instead of the eyes and of the mouth
local EYES = { blink = "fe_shut.dark", down = "fe_shut.dark", wince = "fe_wince.dark" }
local MOUTH = { shout = { "fm_shout.line", "fm_shout.in", "fm_shout.teeth" }, wince = { "fm_grit.line", "fm_grit.in", "fm_grit.teeth" } }
local COLORS = {
	["fm_shout.in"] = Color3.fromRGB(236, 112, 118), ["fm_grit.in"] = Color3.fromRGB(236, 112, 118), -- art: a mouth, teeth and a shut eye
	["fm_shout.teeth"] = Color3.fromRGB(252, 250, 246), ["fm_grit.teeth"] = Color3.fromRGB(252, 250, 246), -- art: a mouth, teeth and a shut eye
	["fm_shout.line"] = Color3.fromRGB(82, 34, 38), ["fm_grit.line"] = Color3.fromRGB(82, 34, 38), -- art: a mouth, teeth and a shut eye
	["fe_shut.dark"] = Color3.fromRGB(30, 24, 30), ["fe_wince.dark"] = Color3.fromRGB(30, 24, 30), -- art: a mouth, teeth and a shut eye
}

local Garb: any, Client: any = nil, nil
local faces: { [any]: any } = {} -- (a figure of GarbClient's -> its face's state)
local rand = Random.new()

local function kindOf(part: Instance): string?
	local key = part:GetAttribute("GarbMesh")
	if part:GetAttribute("Face") ~= true or type(key) ~= "string" then
		return nil
	end
	local two = string.sub(key, 1, 3)
	return if two == "fe_" then "eyes" elseif two == "fm_" then "mouth" else nil
end

-- a closed eye, a shouting mouth: laid on the head once, then shown and hidden
local function extra(f: any, fig: any, key: string): any
	local m = f.extra[key]
	if m ~= nil then
		return m or nil
	end
	local head, e = fig.model:FindFirstChild("Head"), Garb.row(key)
	if not head or not e then
		f.extra[key] = false
		return nil
	end
	if f.asked[key] then
		return nil
	end
	f.asked[key] = true
	-- (made in its own time: this blink goes without, the next has it)
	task.spawn(function()
		local t = Client.template(key)
		if not t or not head.Parent then
			f.extra[key] = false
			return
		end
		local c = t:Clone()
		c.Name = "FaceMove"
		c.Size = Vector3.new(e[10], e[11], e[12])
		c.Color = COLORS[key] or Color3.new(0, 0, 0)
		c.CFrame = head.CFrame * CFrame.new(e[7], e[8], e[9])
		c.CastShadow = false
		c.Transparency = 1
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = head, c, CFrame.new(e[7], e[8], e[9])
		w.Parent = c
		c.Parent = head
		f.extra[key] = c
	end)
	return nil
end

local function put(f: any, fig: any, eyes: string?, mouth: { string }?): boolean
	-- (only swapped when what stands in for it is there)
	local e = if eyes then extra(f, fig, eyes) else nil
	local ms = nil
	if mouth then
		ms = {}
		for _, k in mouth do
			local m = extra(f, fig, k)
			if m then table.insert(ms, m) end
		end
		if #ms < #mouth then ms = nil end
	end
	for _, m in f.extra do
		if m then m.Transparency = 1 end
	end
	for p, m in fig.laid do
		local k = kindOf(p)
		if k then
			local off = (k == "eyes" and e ~= nil) or (k == "mouth" and ms ~= nil)
			m.Transparency = if off then 1 else fig.fade
		end
	end
	-- (woven into one mesh for the eyes and one for the mouth: Hunter/GarbClient, near)
	for _, m in if fig.near then fig.far or {} else {} do
		local k = m:GetAttribute("FacePart")
		if k then
			local off = (k == "eyes" and e ~= nil) or (k == "mouth" and ms ~= nil)
			m.Transparency = if off then 1 else fig.fade
		end
	end
	if e then e.Transparency = fig.fade end
	for _, m in ms or {} do m.Transparency = fig.fade end
	return (eyes == nil or e ~= nil or f.extra[eyes] == false) and (mouth == nil or ms ~= nil)
end

local function show(f: any, fig: any, what: string?)
	if f.now == what then
		return
	end
	-- (a shape still being made: asked for again next frame)
	local done = put(f, fig, if what then EYES[what] else nil, if what then MOUTH[what] else nil)
	f.now = if done or what == nil then what else "waiting"
end

function FaceMoves.show(model: Instance, what: string, seconds: number?)
	local fig = Client and Client.figs[model]
	local f = fig and faces[fig]
	if f then
		f.held, f.till = what, os.clock() + (seconds or 0.4)
	end
end

function FaceMoves.step(now: number)
	for fig, f in faces do
		if Client.figs[fig.model] ~= fig then
			faces[fig] = nil
		end
	end
	for model, fig in Client.figs do
		local f = faces[fig]
		if fig.shown ~= 0 or fig.fade >= 1 then
			if f and f.now then
				-- (gone to a simpler shape: put it back as it was)
				show(f, fig, nil)
			end
			continue
		end
		if not f then
			f = { extra = {}, asked = {}, now = nil, blink = now + rand:NextNumber(0.5, FaceMoves.EVERY[2]), look = 0, health = nil, held = nil, till = 0 }
			faces[fig] = f
			f.closed = false
			for p in fig.parts do
				-- (eyes that are always shut don't blink)
				local mesh = tostring(p:GetAttribute("GarbMesh"))
				if string.find(mesh, "^fe_happy%.") or string.find(mesh, "^fe_shut%.") or string.find(mesh, "^fe_wince%.") then f.closed = true end
			end
		end
		if now >= f.look then
			f.look = now + FaceMoves.LOOK
			local h = model:FindFirstChildOfClass("Humanoid")
			local hp = if h then h.Health else nil
			if hp and f.health and hp < f.health - 0.5 then
				f.held, f.till = "wince", now + 0.32
			end
			f.health = hp
			f.down = hp ~= nil and hp <= 0 or model:GetAttribute("Down") == true
		end
		if f.held and now >= f.till then f.held = nil end
		local what = if f.down then "down" else f.held
		if not what and not f.closed then
			if now >= f.blink + FaceMoves.BLINK then
				-- (now and then twice)
				f.blink = now + (if rand:NextNumber() < 0.15 then 0.16 else rand:NextNumber(FaceMoves.EVERY[1], FaceMoves.EVERY[2]))
			elseif now >= f.blink then
				what = "blink"
			end
		end
		show(f, fig, what)
	end
end

function FaceMoves.start(PlayerAnim: any?)
	Garb = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Garb")) :: any
	Garb.startClient()
	Client = Garb.client
	if not Client then
		return
	end
	RunService.Heartbeat:Connect(function()
		FaceMoves.step(os.clock())
	end)
	-- (what the body does: a great blow and an ultimate are shouted. Each event has one listener: it
	-- still gets its call)
	local events = PlayerAnim and PlayerAnim.events
	if events then
		task.delay(4, function()
			local was = events.ultimate
			events.ultimate = function(model: any, ...)
				pcall(FaceMoves.show, model, "shout", 0.9)
				if was then was(model, ...) end
			end
		end)
	end
end

-- (the tests' way in)
function FaceMoves.use(garb: any, client: any)
	Garb, Client = garb, client
end
FaceMoves.faces = faces

return FaceMoves
