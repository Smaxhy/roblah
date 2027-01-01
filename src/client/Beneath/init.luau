--[[
	THE DUNGEON BENEATH ON THIS SCREEN (docs/DUNGEON_BENEATH.md). Everything the server says about it comes in here,
	{ fx = "beneath", cue = ... }, and goes to the part that knows it. What the server only shows (attributes on what is
	tagged) each part reads by itself once it runs.

		Beneath.start({ call, bright })      once (client/HunterLive)
		Beneath.on(d)                one message
		Beneath.curtain(k, secs)     the screen goes black (1) or clear (0)

	cues: down / up        they go down to it (black) / they don't after all
	      doors            the doors open: black, till the film begins
	      film {name, n, from}   one of client/Films, for everybody at once; said back with its n when it is over here
	      gate, still      the old gate comes out of the wall / is stone again       (GateScene)
	      wake             a statue steps down                                       (Place)
	      anything else    the fight's                                               (FightFx)
]]
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Beneath: any = {}
local cfg: any = {}
local PARTS = { "Place", "Gravity", "Anim", "FightFx", "GateScene", "Panel" }
local parts: { [string]: any } = {}

local function part(name: string): any
	if parts[name] == nil then
		local file = script:FindFirstChild(name)
		local ok, made = false, nil
		if file then
			ok, made = pcall(require, file)
			if not ok then
				warn("[Beneath] " .. name .. ": " .. tostring(made))
			end
		end
		parts[name] = if ok then made else false
	end
	return parts[name] or nil
end
Beneath.part = part

-- ── black ──
local black: any = nil
local goal, speed, off = 0, 4, 0
function Beneath.curtain(k: number, secs: number?, most: number?, say: string?)
	if not black then
		local gui = Instance.new("ScreenGui")
		gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "BeneathCurtain", true, false, 900
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		local f = Instance.new("Frame")
		f.Name, f.Size, f.BorderSizePixel = "Black", UDim2.fromScale(1, 1), 0
		f.BackgroundColor3, f.BackgroundTransparency = Color3.new(0, 0, 0), 1
		f.Parent = gui
		-- (a slow computer needs a while for a film: it isn't to think the game has stopped)
		local w = Instance.new("TextLabel")
		w.Name, w.Size, w.AnchorPoint = "Wait", UDim2.fromOffset(500, 30), Vector2.new(0.5, 0.5)
		w.Position, w.BackgroundTransparency = UDim2.fromScale(0.5, 0.86), 1
		w.Font, w.TextSize, w.TextColor3 = Enum.Font.Jura, 20, Color3.fromRGB(200, 208, 226)
		w.Text, w.TextTransparency = "", 1
		w.Parent = gui
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		black = { gui = gui, frame = f, words = w, k = 0, since = 0, say = "" }
		RunService.Heartbeat:Connect(function(dt)
			-- (never longer than it was meant to: nobody is left in the dark by a message that didn't come)
			if goal > 0 and os.clock() > off then
				goal, speed = 0, 2
			end
			if black.k ~= goal then
				local step = math.min(dt, 0.1) * speed
				black.k = if goal > black.k then math.min(goal, black.k + step) else math.max(goal, black.k - step)
				black.frame.BackgroundTransparency = 1 - black.k
				gui.Enabled = black.k > 0
			end
			black.since = if black.k >= 1 and goal >= 1 then black.since + dt else 0
			local show = black.since - 3
			w.Text = black.say
			w.TextTransparency = if show > 0 then 1 - 0.75 * math.min(1, show) * (0.6 + 0.4 * math.cos(show * 2)) else 1
		end)
	end
	black.say = say or ""
	goal, speed = k, 1 / math.max(0.05, secs or 0.5)
	off = os.clock() + (most or 6)
end
function Beneath.dark(): number
	return if black then black.k else 0
end

-- ── a film for everybody ──
local stats: any = nil
local function film(d: any)
	local Cinematics = require(script.Parent:WaitForChild("Cinematics")) :: any
	local most = tonumber(d.most) or 40
	local over = false
	-- (black until its first picture, however long this computer needs for it)
	Beneath.curtain(1, 0.35, most, if d.name == "system" then "The doors are opening" else "")
	-- (the others wait no longer than this: whoever hasn't seen the end of it is in the fight now)
	task.delay(most - 1, function()
		if not over then
			(require(script.Parent:WaitForChild("Films")) :: any).stop()
		end
	end)
	task.spawn(function()
		-- (something else still has the camera: it waits its turn)
		local patience = os.clock() + 8
		while Cinematics.active() and os.clock() < patience do
			task.wait(0.1)
		end
		local ok, err = pcall(function()
			local Films = require(script.Parent:WaitForChild("Films")) :: any
			stats = d.stats or stats -- (the heir's own film comes without them)
			Films.facts = function()
				return stats
			end
			Cinematics.film(d.name, {
				from = if Cinematics.mode() == "short" then d.again else d.from,
				long = d.long,
				began = function()
					Beneath.curtain(0, 0.45)
				end,
			})
		end)
		if not ok then
			warn("[Beneath] the film: " .. tostring(err))
		end
		over = true
		Beneath.curtain(0, 0.4)
		if d.n and cfg.call then
			cfg.call("hwBeneath", { n = d.n })
		end
	end)
end

-- the film's shapes, made while the gate is looked at and the way down is walked (client/Films.warm)
local warmed = false
local warm: (boolean) -> ()
function warm(on: boolean)
	if on == warmed then
		return
	end
	warmed = on
	local Films = require(script.Parent:WaitForChild("Films")) :: any
	if cfg.bright then
		cfg.bright(false)
	end
	if not on then
		Films.forget()
		;(require(script.Parent:WaitForChild("Cinematics")) :: any).setBelow(false) -- (back in the city: a new rank is shown again)
		return
	end
	task.spawn(Films.warm, "system")
	-- (let go again once they are back in the city)
	task.spawn(function()
		local out = 0
		while warmed do
			task.wait(5)
			local body = Players.LocalPlayer.Character
			out = if body and body:GetAttribute("Dungeon") == nil and not Films.playing then out + 1 else 0
			if out >= 4 then
				warm(false)
			end
		end
	end)
end

function Beneath.on(d: any)
	local cue = d.cue
	if cue == "gate" or cue == "down" then
		warm(true)
	elseif cue == "sysFailure" then
		if cfg.bright then
			cfg.bright(true)
		end
		-- (the end of it may be a minute away)
		task.spawn(function()
			(require(script.Parent:WaitForChild("Films")) :: any).warm("systemend")
		end)
	end
	if cue == "film" then
		if d.name ~= "system" and cfg.bright then
			cfg.bright(false)
		end
		film(d)
	elseif cue == "doors" then
		Beneath.curtain(1, 0.5, if d.quick then 1.8 else 20, "The doors are opening") -- (quick: no film comes after it)
	elseif cue == "down" then
		Beneath.curtain(1, 0.6, 5)
		;(require(script.Parent:WaitForChild("Cinematics")) :: any).setBelow(true)
	elseif cue == "up" then
		Beneath.curtain(0, 0.4)
		;(require(script.Parent:WaitForChild("Cinematics")) :: any).setBelow(false)
	end
	for _, name in PARTS do
		local p = part(name)
		if p and p.on then
			local ok, err = pcall(p.on, d)
			if not ok then
				warn("[Beneath] " .. name .. ", " .. tostring(cue) .. ": " .. tostring(err))
			end
		end
	end
end

function Beneath.start(o: any)
	cfg = o or {}
	for _, name in PARTS do
		local p = part(name)
		if p and p.start then
			local ok, err = pcall(p.start, cfg)
			if not ok then
				warn("[Beneath] " .. name .. ": " .. tostring(err))
			end
		end
	end
end

return Beneath
