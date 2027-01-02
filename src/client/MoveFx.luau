--[[
	WHAT MOVING LOOKS LIKE: THE HOOKS FOR THE EFFECTS (BitLeveling, client).

	The animation code (client/PlayerAnim, client/Locomotion, client/Dash) says WHEN something
	happens; this module is WHERE its effect is drawn. Each hook below is one function with a
	plain placeholder in it. THE ART PASS REPLACES THE PLACEHOLDERS: set MoveFx.hooks.<name> to
	your own function (or edit the placeholder here) and nothing else needs to change. The
	timing, the cooldowns and the poses stay where they are.

	  hook                 when                                     placeholder
	  dashAfterimage       a dash, a roll, a slide, an air dash     client/FightShow.dodge (a slide: one pale ghost)
	    (model, dir, kind, from)   begins, for every Hunter near
	  dashSpeedLines       YOUR dash begins (the screen)            thin white lines from the screen's
	    (kind, power)                                               edges, gone in a quarter second
	  airDashRing          an air dash begins                       one white ring where it started
	    (model, dir, from)
	  slideDust            a slide begins                           dust at the feet (CombatFx.dust)
	    (model, dir, from)
	  landDust             a landing; power 0 to 1, hard: a big one dust at the feet, more when hard
	    (model, power, hard)
	  jumpPuff             a jump leaves the ground                 a small puff of dust
	    (model)
	  knockdownThud        knocked flat                             dust where the body lands
	    (model)
	  windGust             a strong gust reaches YOUR Hunter        a little dust blown along the ground
	    (model, wind)      (no more than once every few seconds)
	  castSwirl            an ultimate is cast                      nothing drawn (the cloth swirls:
	    (model)                                                     client/ClothPhysics)
	The cloth itself (capes, coats, scarves, hair tails) is moved by client/ClothPhysics: this
	module tells it about a landing (a flare), a dash (out flat) and an ultimate (a swirl).
	The sprint's wind (its start, each footfall) is client/RunFx, which listens to the same events.

		MoveFx.start({ root, isLocal = function(model) -> boolean, camera = PlayerCamera })
		MoveFx.hooks.<name> = function(...) end
		MoveFx.fired          how many times each hook ran (tests, Studio's health lines)
]]

local MoveFx = {}

local opts: any = {}
MoveFx.fired = {} :: { [string]: number }

local function sibling(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function rootOf(model: any): any
	return model and model:FindFirstChild("HumanoidRootPart")
end
local PALE = Color3.fromRGB(170, 210, 255)

-- the screen's speed lines (your own dash): plain frames, no images
local linesGui: any = nil
local function speedLines(kind: string, power: number)
	local ok, player = pcall(function()
		return game:GetService("Players").LocalPlayer
	end)
	if not ok or not player then
		return
	end
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return
	end
	if not (linesGui and linesGui.Parent) then
		linesGui = Instance.new("ScreenGui")
		linesGui.Name = "MoveFxSpeedLines"
		linesGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		linesGui.IgnoreGuiInset = true
		linesGui.ResetOnSpawn = false
		linesGui.DisplayOrder = 38
		linesGui.Parent = pg
	end
	local TweenService = game:GetService("TweenService")
	-- (they were all there in one frame, white, round the whole screen: that was a flash. They come in and go again, few
	-- and faint, and a roll has none)
	if kind == "roll" or kind == "dodge" then
		return
	end
	local n = math.floor(6 + 5 * power)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.3
		local line = Instance.new("Frame")
		line.Name = "SpeedLine"
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.BackgroundColor3 = PALE
		line.BackgroundTransparency = 1
		line.BorderSizePixel = 0
		line.Active = false
		local r = 0.47 + math.random() * 0.08
		line.Position = UDim2.fromScale(0.5 + math.cos(a) * r, 0.5 + math.sin(a) * r)
		line.Size = UDim2.new(0.16 + math.random() * 0.1, 0, 0, 2)
		line.Rotation = math.deg(a)
		line.Parent = linesGui
		TweenService:Create(line, TweenInfo.new(0.09, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, true), { BackgroundTransparency = 0.74 }):Play()
		local tw = TweenService:Create(line, TweenInfo.new(0.22 + math.random() * 0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(0.5 + math.cos(a) * (r + 0.1), 0.5 + math.sin(a) * (r + 0.1)),
		})
		tw.Completed:Connect(function()
			line:Destroy()
		end)
		tw:Play()
	end
end

local function dust(at: Vector3, scale: number, count: number)
	local CombatFx = sibling("CombatFx")
	if CombatFx and CombatFx.dust then
		CombatFx.safe("dust", at, scale, count)
	end
end

-- ── THE HOOKS (placeholders: the art pass makes these look great) ──
MoveFx.hooks = {
	dashAfterimage = function(model: any, dir: Vector3?, kind: string, from: Vector3?)
		-- (the row of ghosts, the weapon's light, the wind and the dust of it)
		local Show = sibling("FightShow")
		if Show and kind ~= "slide" then
			Show.dodge(model, dir, kind, from, opts.isLocal ~= nil and opts.isLocal(model))
			return
		end
		local CombatFx = sibling("CombatFx")
		local hrp = rootOf(model)
		if CombatFx and CombatFx.afterimage and hrp then
			CombatFx.safe("afterimage", model, PALE, 0.4, from or hrp.Position)
		end
	end,
	dashSpeedLines = function(kind: string, power: number)
		speedLines(kind, power)
	end,
	airDashRing = function(model: any, dir: Vector3?, from: Vector3?)
		local CombatFx = sibling("CombatFx")
		local hrp = rootOf(model)
		if CombatFx and CombatFx.shockRing and hrp then
			CombatFx.safe("shockRing", from or hrp.Position, PALE, 6, { dur = 0.26, width = 0.22 })
		end
	end,
	slideDust = function(model: any, dir: Vector3?, from: Vector3?)
		local hrp = rootOf(model)
		if hrp then
			local p = from or hrp.Position
			dust(Vector3.new(p.X, p.Y - 2.7, p.Z), 1.2, 8)
		end
	end,
	landDust = function(model: any, power: number, hard: boolean?)
		local hrp = rootOf(model)
		if hrp and (power > 0.15 or hard) then
			local p = hrp.Position
			dust(Vector3.new(p.X, p.Y - 2.8, p.Z), 0.8 + power, if hard then 12 else 5)
		end
	end,
	jumpPuff = function(model: any)
		local hrp = rootOf(model)
		if hrp then
			local p = hrp.Position
			dust(Vector3.new(p.X, p.Y - 2.8, p.Z), 0.6, 3)
		end
	end,
	knockdownThud = function(model: any)
		local hrp = rootOf(model)
		if hrp then
			local p = hrp.Position
			dust(Vector3.new(p.X, p.Y - 2.8, p.Z), 1.3, 8)
		end
	end,
	windGust = function(model: any, wind: Vector3)
		local hrp = rootOf(model)
		if hrp and wind.Magnitude > 1 then
			local p = hrp.Position - wind.Unit * 6
			dust(Vector3.new(p.X, p.Y - 2.8, p.Z), 0.7, 3)
		end
	end,
	castSwirl = function(model: any) end,
}

local function run(name: string, ...: any)
	MoveFx.fired[name] = (MoveFx.fired[name] or 0) + 1
	local fn = (MoveFx.hooks :: any)[name]
	if fn then
		local ok, err = pcall(fn, ...)
		if not ok and opts.warn then
			opts.warn(name, err)
		end
	end
end
MoveFx.run = run

-- a dash of any kind, on any Hunter (client/PlayerAnim.events.dash)
local function cloth(): any
	return sibling("ClothPhysics")
end
function MoveFx.dash(model: any, dir: Vector3?, kind: string?, from: Vector3?)
	local k = kind or "dash"
	local Cloth = cloth()
	if Cloth and Cloth.snap then
		pcall(Cloth.snap, model)
	end
	run("dashAfterimage", model, dir, k, from)
	if k == "airdash" then
		run("airDashRing", model, dir, from)
	elseif k == "slide" then
		run("slideDust", model, dir, from)
	end
	if opts.isLocal and opts.isLocal(model) then
		run("dashSpeedLines", k, if k == "airdash" then 1 elseif k == "roll" then 0.3 else 0.7)
	end
end
function MoveFx.land(model: any, power: number?, hard: boolean?)
	run("landDust", model, power or 0, hard == true)
	local Cloth = cloth()
	if Cloth and Cloth.flare then
		pcall(Cloth.flare, model, 0.4 + (power or 0))
	end
	-- (your own landing: a small shake, off in Settings > Controls)
	if opts.isLocal and opts.isLocal(model) and opts.camera and opts.camera.landed then
		pcall(opts.camera.landed, power or 0, hard == true)
	end
end

function MoveFx.start(o: any?)
	opts = o or {}
	local PlayerAnim = opts.anim or sibling("PlayerAnim")
	if not PlayerAnim then
		return
	end
	PlayerAnim.events.dash = MoveFx.dash
	PlayerAnim.events.land = MoveFx.land
	PlayerAnim.events.jump = function(model: any)
		run("jumpPuff", model)
	end
	PlayerAnim.events.knockdown = function(model: any)
		run("knockdownThud", model)
	end
	PlayerAnim.events.ultimate = function(model: any)
		run("castSwirl", model)
		local Cloth = cloth()
		if Cloth and Cloth.swirl then
			pcall(Cloth.swirl, model, 1)
		end
	end
	-- a strong gust reaching your own Hunter (checked a few times a second, told once a gust)
	if opts.gusts ~= false then
		pcall(function()
			local Wind = sibling("Wind")
			local Players = game:GetService("Players")
			local last, t, acc, was = -10, 0, 0, false
			game:GetService("RunService").Heartbeat:Connect(function(dt)
				t += dt
				acc += dt
				if acc < 0.25 or not Wind then
					return
				end
				acc = 0
				local ch = Players.LocalPlayer and Players.LocalPlayer.Character
				local hrp = rootOf(ch)
				local strong = Wind.gust(t) > 0.75
				if strong and not was and hrp and t - last > 6 then
					local w = Wind.at(hrp.Position, t, ch)
					if w.Magnitude > 8 then
						last = t
						run("windGust", ch, w)
					end
				end
				was = strong
			end)
		end)
	end
end

return MoveFx
