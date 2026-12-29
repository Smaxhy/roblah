--[[
	WHAT YOU KILLED GETS UP (BitLeveling, client; server/HunterLive/Risen decides everything). For a
	Gravecaller only: where a monster fell its echo stands in cold light for a while, seen from far; near
	enough, one sign says the key. Press it and all of them in reach get up at once.

		Raised.wire({ gui, call, toast, hud })     once (client/HunterLive)
		Raised.on(d, hud)     echo, echoGone, raised, risen, risenDown: what the server tells its owner
		Raised.fx(d)          { what = "raise" | "rise" | "sink" | "crumble" | "feed", at, r, to, great, by }: everybody's
		Raised.raise()        the key (Hunter/Controls "raise"), LT + L3, or the thumb's button
		Raised.open()         the window: who walks with you (UI/Barrow)
		Raised.mine()         are they a Gravecaller?     Raised.waiting(): does the window want an answer?
		Raised.echoes         { [id] = { at, great, name, till } }

	Cheap: an echo is a column of light and, for the nearest few on a device that can take it, its shape
	(client/RaisedLook: one still picture). It looks round for the nearest five times a second.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Hunter = (game:GetService("ReplicatedStorage") :: any):WaitForChild("LifeSim"):WaitForChild("Hunter")
local Graves = require(Hunter:WaitForChild("Graves")) :: any

local V = Vector3.new
local Raised: any = { echoes = {} :: { [number]: any }, state = nil :: any }
local env: any = {}
local folder: Instance? = nil
local JADE = Color3.fromRGB(Graves.COLOR[1], Graves.COLOR[2], Graves.COLOR[3])
local GOLD = Color3.fromRGB(255, 214, 122) -- art: a great one's light
local GLOW = "rbxasset://textures/particles/explosion01_implosion_main.dds" -- (Roblox's own soft round light)

local mods: { [string]: any } = {}
local function mod(name: string): any
	local m = mods[name]
	if m == nil then
		local ok, got = pcall(function()
			local from: any = script.Parent
			for _, w in string.split(name, "/") do
				from = from:FindFirstChild(w)
			end
			return require(from) :: any
		end)
		m = if ok then got else false
		mods[name] = m
	end
	return m or nil
end
local function v3(t: any): Vector3
	return if typeof(t) == "Vector3" then t else V(t[1] or 0, t[2] or 0, t[3] or 0)
end
local function tier(): string
	local Fx = mod("CombatFx")
	local ok, q = pcall(function()
		return Fx.quality().tier
	end)
	return if ok and type(q) == "string" then q else "base"
end
-- (how many of the echoes have their shape, by how much this device can draw)
Raised.SHAPES = { low = 0, base = 3, high = 6 }

-- ── an echo ──
local function beam(p: BasePart, from: Vector3, to: Vector3, w0: number, w1: number, c0: Color3, c1: Color3, clear: number): Beam
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = from, to
	a.Parent, b.Parent = p, p
	local m = Instance.new("Beam")
	m.Attachment0, m.Attachment1 = a, b
	m.Width0, m.Width1 = w0, w1
	m.FaceCamera, m.Segments, m.LightEmission, m.LightInfluence = true, 1, 1, 0
	m.Texture, m.TextureMode, m.TextureLength, m.TextureSpeed = GLOW, Enum.TextureMode.Stretch, 1, 0
	m.Color = ColorSequence.new(c0, c1)
	m.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(0.16, clear), NumberSequenceKeypoint.new(1, 1) })
	m.Parent = p
	return m
end
local function away(e: any)
	Raised.echoes[e.id] = nil
	if e.part then
		e.part:Destroy()
		e.part = nil
	end
	if e.shape then
		e.shape:Destroy()
		e.shape = nil
	end
end
local function stand(e: any)
	if not (folder and (folder :: any).Parent) then
		folder = Instance.new("Folder")
		folder.Name = "Echoes"
		folder.Parent = Workspace.CurrentCamera or Workspace
	end
	local p = Instance.new("Part")
	p.Name = "Echo"
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Transparency, p.Size = true, false, false, false, 1, V(0.2, 0.2, 0.2)
	p.CFrame = CFrame.new(e.at)
	local high = if e.great then 34 else 15
	local wide = if e.great then 7 else 3.6
	-- (a broad soft column, a bright line in it, and light on the ground)
	e.beams = {
		beam(p, V(0, 0.2, 0), V(0, high, 0), wide, wide * 0.4, JADE, if e.great then GOLD else JADE, 0.45),
		beam(p, V(0, 0, 0), V(0, high * 0.7, 0), wide * 0.28, wide * 0.1, Color3.fromRGB(226, 255, 240), JADE, 0.2), -- art: its bright heart
	}
	p.Parent = folder
	e.part = p
	local Fx = mod("CombatFx")
	if Fx then
		pcall(Fx.decal, e.at, "grave", math.clamp(2 + e.size * 1.5, 2.6, 9), e.left)
	end
end
-- the nearest few have a shape: what stood there, in cold light
local function shapes(list: { any })
	local most = Raised.SHAPES[tier()] or 3
	for i, e in list do
		if i <= most and e.part and not e.shape and not e.plain and e.kind then
			local L = mod("RaisedLook")
			local look = Workspace.CurrentCamera and (Workspace.CurrentCamera :: Camera).CFrame.Position or e.at + V(0, 0, 9)
			local to = V(look.X, e.at.Y, look.Z)
			local at = CFrame.lookAt(e.at, if (to - e.at).Magnitude > 1 then to else e.at + V(0, 0, 1))
			local model = L and L.still(e.kind, e.look, { at = at, size = math.min(e.size, Graves.TALL), way = if tier() == "high" and i <= 2 then "far" else "few", ghost = true })
			if model then
				model.Parent = e.part.Parent
				e.shape = model
			else
				e.plain = true
			end
			return -- (one a look)
		elseif i > most and e.shape then
			e.shape:Destroy()
			e.shape = nil
		end
	end
end

-- ── the sign over the nearest ──
local sign: any, signWords: any, signKey: any = nil, nil, nil
local function signOf(): any
	if sign and sign.Parent then
		return sign
	end
	local Theme, Kit = mod("UI/Theme"), mod("UI/Kit")
	if not (Theme and Kit and env.gui) then
		return nil
	end
	local C = Theme.colors
	sign = Kit.new("BillboardGui", { Name = "RaiseSign", AlwaysOnTop = true, LightInfluence = 0, ResetOnSpawn = false, Size = UDim2.fromOffset(190, 44), Enabled = false, Parent = env.gui })
	local row = Kit.new("Frame", { Name = "Row", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = sign }, { Kit.list(7, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center) })
	signKey = Kit.new("TextLabel", {
		Name = "Key", BackgroundColor3 = C.shade, BackgroundTransparency = 0.1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(26, 26), FontFace = Theme.fonts.title, TextSize = Theme.type.body, TextColor3 = C.text, LayoutOrder = 1, Parent = row,
	}, { Kit.corner(Theme.radius.tag), Kit.padding(0, 8, 0, 8), Kit.stroke(JADE, 1.6, 0.1) })
	signWords = Kit.new("TextLabel", { Name = "Words", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 26), FontFace = Theme.fonts.title, TextSize = Theme.type.head, TextColor3 = C.text, TextStrokeTransparency = 0.35, LayoutOrder = 2, Parent = row })
	return sign
end
local function say(e: any?, n: number)
	local s = signOf()
	if not s then
		return
	end
	s.Enabled = e ~= nil
	if not e then
		return
	end
	s.Adornee = e.part
	s.StudsOffsetWorldSpace = V(0, math.clamp(3 + e.size * 1.5, 4, 9), 0)
	local Binds = mod("Binds")
	local Input = mod("CombatInput")
	local kind = if Input and Input.kind then Input.kind() else "keys"
	signKey.Visible = kind ~= "touch"
	signKey.Text = if kind == "pad" then "LT + L3" else (Binds and Binds.label("raise") or "Y")
	signWords.Text = if e.great then "RAISE " .. string.upper(tostring(e.name or "IT")) elseif n > 1 then "RAISE " .. n else "RAISE"
	signWords.TextColor3 = if e.great then GOLD else mod("UI/Theme").colors.text
end

-- ── every fifth of a second ──
local nextLook = 0
local taught = false
local ticking: any = nil
local function hudOf(): any
	return if env.hud then env.hud() else nil
end
local function step()
	local now = os.clock()
	if now < nextLook then
		return
	end
	nextLook = now + 0.2
	local ch = Players.LocalPlayer.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: any
	local list, near = {}, 0
	for _, e in Raised.echoes do
		if now >= e.till then
			away(e)
		else
			e.far = if root then (e.at - root.Position).Magnitude else 999
			table.insert(list, e)
			if e.far <= Graves.REACH then
				near += 1
			end
			-- (its last seconds: it pales, so you see that it goes)
			local left = e.till - now
			if left < 3.5 and e.beams then
				for i, b in e.beams do
					b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(0.16, 1 - (1 - (if i == 1 then 0.45 else 0.2)) * left / 3.5), NumberSequenceKeypoint.new(1, 1) })
				end
			end
		end
	end
	table.sort(list, function(a, b)
		return if a.great ~= b.great and (a.great or b.great) then a.great ~= nil else a.far < b.far
	end)
	shapes(list)
	local first = list[1]
	say(if first and first.far <= Graves.REACH and not (ch and ch:GetAttribute("Down")) then first else nil, near)
	local hud = hudOf()
	if hud and hud.setRaise and hud.raising ~= near then
		hud:setRaise(near)
	end
	if #list == 0 and ticking then
		ticking:Disconnect()
		ticking = nil
		if hud and hud.setRaise then
			hud:setRaise(0)
		end
		say(nil, 0)
	end
end
Raised.step = function() -- (the checks')
	nextLook = 0
	step()
end

function Raised.on(d: any, hud: any)
	if type(d.echo) == "table" then
		local x = d.echo
		local e = { id = x.id, at = v3(x.at), great = x.great, name = x.name, kind = x.kind, look = x.look, size = tonumber(x.size) or 1, left = tonumber(x.left) or 14, till = os.clock() + (tonumber(x.left) or 14), far = 0 }
		if Raised.echoes[e.id] then
			away(Raised.echoes[e.id])
		end
		Raised.echoes[e.id] = e
		-- (it stands up out of the body: a moment after that one fell)
		task.delay(0.35, function()
			if Raised.echoes[e.id] == e then
				stand(e)
			end
		end)
		if not ticking then
			ticking = RunService.Heartbeat:Connect(step)
		end
		if not taught and hud and hud.setNote then
			taught = true
			hud:setNote("What you kill can fight for you. Go near the light and raise it.", 7, JADE)
		end
	end
	if type(d.echoGone) == "table" then
		for _, id in d.echoGone do
			if Raised.echoes[id] then
				away(Raised.echoes[id])
			end
		end
	end
	if type(d.raised) == "table" and hud and hud.setNote then
		hud:setNote(if d.raised.kept then tostring(d.raised.great) .. " is yours for good." else tostring(d.raised.great) .. " walks with you.", 5, GOLD)
	end
	if type(d.risenDown) == "table" and hud and hud.setNote then
		hud:setNote(string.format("%s has fallen. Back in %d seconds.", tostring(d.risenDown.name), tonumber(d.risenDown.back) or 45), 4, JADE)
	end
	if d.risen ~= nil then
		Raised.state = d.risen or nil
		local H = mod("UI/RaisedHud")
		if H then
			H.set(hud, d.risen)
		end
		if d.risen == false then
			for _, e in table.clone(Raised.echoes) do
				away(e)
			end
		end
	end
end

-- everybody's: drawn as a beat of its own (client/PlayFxGrave ON.risen)
Raised.SOUNDS = {
	raise = { { "void.whisper", 0.7, 1.1 }, { "ghost.exhale", 0.7, 0.9 } },
	rise = { { "earth.crack", 0.45, 1.1 }, { "armor.rattle", 0.3, 1, 0.1 } },
	["rise!"] = { { "earth.quake", 0.8 }, { "earth.crack", 0.7, 0.8, 0.1 }, { "ghost.exhale", 0.8, 0.65, 0.25 } },
	sink = { { "earth.scrape", 0.3, 1.1 } },
	crumble = { { "ab.debris", 0.5, 0.9 }, { "armor.rattle", 0.4, 0.8 } },
	["crumble!"] = { { "earth.quake", 0.7 }, { "ab.debris", 0.7, 0.75, 0.1 } },
	feed = { { "ghost.exhale", 0.4, 1.3 } },
} :: { [string]: { any } }
local heard: { [string]: number } = {}
local serial = 0
function Raised.fx(d: any)
	if type(d.what) ~= "string" then
		return
	end
	serial += 1
	local b = {
		fx = "play", play = "risen", form = if d.great then "great" else "one", ev = d.what, n = -serial, ability = nil, element = "grave", tier = if d.great then 5 else 3,
		at = d.at, to = d.to, radius = d.r, targets = d.spots or (if type(d.to) == "table" and type(d.to[1]) == "table" then d.to else nil), player = d.by, class = "mage", casterClass = "mage", slot = "R", k = d.great, small = d.small,
	}
	if b.targets then
		b.to = b.targets[1]
	end
	local Play, Sfx = mod("PlayFx"), mod("WorldSfx")
	if Play then
		Play.on(b)
	end
	-- (many at once are one sound: the first of a kind in a moment)
	local key = d.what .. (if d.great then "!" else "")
	local say = Raised.SOUNDS[key] or Raised.SOUNDS[d.what]
	local now = os.clock()
	if Sfx and say and now - (heard[key] or -1) > 0.12 then
		heard[key] = now
		for _, l in say do
			task.delay(l[4] or 0, function()
				pcall(Sfx.play, l[1], v3(d.at), { volume = l[2], pitch = l[3] })
			end)
		end
	end
end

local asking = false
function Raised.raise()
	-- (only where something lies in reach: the key does nothing else)
	local any = false
	for _, e in Raised.echoes do
		any = any or (e.far or 0) <= Graves.REACH
	end
	if asking or not env.call or not any then
		return
	end
	asking = true
	task.delay(3, function()
		asking = false -- (never locked by an answer that didn't come)
	end)
	task.spawn(function()
		pcall(env.call, "hwRaise")
		asking = false
	end)
end
function Raised.mine(): boolean
	return Raised.state ~= nil and Raised.state ~= false
end
function Raised.waiting(): boolean
	return Raised.mine() and Raised.state.fresh == true
end
function Raised.open()
	local B = mod("UI/Barrow")
	if B then
		B.open({ gui = env.gui, call = env.call, toast = env.toast })
	end
end
function Raised.wire(o: any)
	env = o
end
return Raised
