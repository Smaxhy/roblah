--[[
	THE MONARCH INVASION ON YOUR SCREEN (BitLeveling, client). The server says what is going on (one key,
	`monarch`, on Remotes.HunterLive: see server/HunterLive/Invasion); this hands each word to the part that
	draws it, and takes every part down when it is over, when you leave the city, or when one of them breaks.

		SkyTear    the crack in the sky, its flicker, the great letters, the Gates up there, what drops out
		Hud        the band across the top: the countdown, how many are left, its Health; what it is doing
		Body       the Monarch as it lands, fights and falls (Poses: its joints); the light it stands in
		Blows      what each attack throws at the street; the blue circles
		Impact     what your blow on it feels like
		Duel       the scene everybody sees at once
		RuinView   the towers as they come down, their dust and smoke, and as they come back
		SmashView  what its blows break in the street, and what burns there
		Plate      what you did and what you got, at the end
		Song       which music fits (client/MusicWatch asks: Invasion.cue)

		Invasion.take(gui, fxRoot, call, toast, sound, message) -> boolean     every message (client/HunterLive)
		Invasion.clear()                                          everything down, now
		Invasion.state() -> state?                                what is on (for others to ask)
	Your own functions, pictures, sounds and animations: Hunter/Invasion/Hooks.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Invasion = {}
local PARTS = { "SkyTear", "Hud", "Body", "Blows", "Impact", "RuinView", "Clear", "SmashView", "Duel", "Plate", "Song" }
local parts: { any } = {}
local now: any = nil -- what is on: the last whole state
local env: any = nil
local loop: any = nil
local broke: { [string]: boolean } = {}

local function shared(name: string): any
	return require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Invasion"):WaitForChild(name)) :: any
end

-- a part that breaks is taken down and said once: it never takes the others, or the fight, with it
local function safely(name: string, f: any, ...): any
	local ok, r = pcall(f, ...)
	if not ok then
		if not broke[name] then
			broke[name] = true
			warn("[Invasion] " .. name .. ": " .. tostring(r))
		end
		return nil
	end
	return r
end

local function start(gui: any, fxRoot: any, call: any, toast: any, sound: any)
	if env then
		env.gui, env.fxRoot = gui, fxRoot
		return
	end
	local Config, Lords, Hooks = shared("Config"), shared("Lords"), shared("Hooks")
	env = {
		gui = gui, fxRoot = fxRoot, call = call, toast = toast, sound = sound, cfg = Config, lords = Lords, hooks = Hooks,
		-- the world's one clock: the same moment on every screen
		now = function(): number
			local ok, t = pcall(function()
				return workspace:GetServerTimeNow()
			end)
			return if ok and type(t) == "number" then t else os.clock()
		end,
		state = function()
			return now
		end,
		v3 = function(t: any): Vector3
			return Vector3.new(t[1], t[2], t[3])
		end,
	}
	env.kit = safely("Kit", function()
		return (require(script:WaitForChild("Kit")) :: any).new(env)
	end)
	if env.kit then
		safely("Hooks", env.kit.ask)
	end
	for _, name in PARTS do
		local mod = script:FindFirstChild(name)
		if mod then
			local part = safely(name, function()
				return (require(mod) :: any).new(env)
			end)
			if part then
				table.insert(parts, { name = name, it = part })
				env[name] = part
			end
		end
	end
	loop = RunService.Heartbeat:Connect(function(dt)
		safely("Kit", env.kit.step, env.kit, dt)
		for _, p in parts do
			if p.it.step then
				safely(p.name, p.it.step, p.it, dt)
			end
		end
	end)
end

function Invasion.on(gui: any, fxRoot: any, call: any, toast: any, sound: any, d: any)
	if type(d) ~= "table" then
		return
	end
	if d.off then
		Invasion.clear("over")
		return
	end
	start(gui, fxRoot, call, toast, sound)
	if d.state then
		local was = now
		now = d.state
		now.lordRow = env.lords.byId[now.lord] or env.lords.LIST[1]
		local own = env.hooks.on and env.hooks.on.state
		if type(own) == "function" then
			safely("your own on.state", own, now.name, now)
		end
		for _, p in parts do
			if p.it.state then
				safely(p.name, p.it.state, p.it, now, was, d.late)
			end
		end
	end
	for _, p in parts do
		for key, what in d do
			local f = p.it["on_" .. key]
			if f then
				safely(p.name, f, p.it, what, d)
			end
		end
	end
end

-- (one line in client/HunterLive hands every message on: true when it was for us)
function Invasion.take(gui: any, fxRoot: any, call: any, toast: any, sound: any, d: any): boolean
	if type(d) ~= "table" or d.monarch == nil then
		return false
	end
	Invasion.on(gui, fxRoot, call, toast, sound, d.monarch)
	return true
end

function Invasion.state(): any
	return now
end

-- one of its parts (tests look at them)
function Invasion.part(name: string): any
	return env and env[name]
end

-- the music that fits it (client/MusicWatch asks); nil: whatever the city plays
function Invasion.cue(): string?
	return if env and env.Song then env.Song.cue() else nil
end

-- why: "over", when the server said so (the plate with what you got stays until you have read it)
function Invasion.clear(why: string?)
	now = nil
	if loop then
		loop:Disconnect()
		loop = nil
	end
	for i = #parts, 1, -1 do
		local p = parts[i]
		parts[i] = nil
		if p.it.clear then
			safely(p.name, p.it.clear, p.it, why)
		end
	end
	if env and env.kit then
		safely("Kit", env.kit.clear, env.kit)
	end
	env = nil
end

return Invasion
