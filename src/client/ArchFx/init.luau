--[[
	THE ARCH MONARCH ON THE SCREEN (BitLeveling, client, ORIGINAL; Hunter/ArchMonarch, server/HunterLive/Arch).
	Each who wears the six wings has a kit of their own (client/Films/Kit, bare: only its pieces, out in the world)
	with the wings and the moves on it (ArchFx/Core, Acts). It is built in the background: yours as your gauge nears
	full, somebody else's when their form comes. Until it is there, or where there is no room for one more, the same
	beats are drawn out of client/FxPieces, smaller.
		ArchFx.join(ON, G)          client/PlayFx, as it starts: the moves' beats
		ArchFx.ready(ch)            yours could be asked for soon: build it
		ArchFx.put(ch, wait)        their form comes, and is there in `wait` seconds;  ArchFx.take(ch): it goes
		ArchFx.volley(ch, d)        feathers after whoever is near;  ArchFx.six(ch): all six are lit
		ArchFx.cut(ch, d)           a wing strikes with a blow;  ArchFx.bud(ch, d): the wings shut round them and burst open
	While they are worn the ground and the sky answer (ArchFx/Realm): a ring of six at their feet, what they step on,
	a wheel of six colors over them that a whole city sees, ribbons behind them in the air, and dusk in your own sky.
		ArchFx.film(done)           the film, once: client/Cinematics.film
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ArchFx = {}

local V, CF = Vector3.new, CFrame.new
local KIND = { "sand", "water", "ice", "fire", "leaf", "stone" }
local G: any = nil
local Core: any, Kit: any = nil, nil
local wear: { [Model]: any } = {}
ArchFx.KEEP = 120 -- (seconds a kit waits for the next time; yours stays as long as the form is yours)
ArchFx.AGAIN = { 2, 4, 8, 15, 30 } -- (seconds until it is tried again after something went wrong, the last one over and over)
ArchFx.BUDGET = nil :: number? -- (seconds of a frame its making may take; nil: Films/Kit's own)
local guessed: string? = nil

local function mine(ch: Model): boolean
	return Players.LocalPlayer ~= nil and ch == Players.LocalPlayer.Character
end
local function rootOf(ch: Model): BasePart?
	return ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- ══ the sounds ══ (the game's own: client/WorldSfx, AbilitySfx)
local SOUND: { [string]: { any } } = {
	storm = { { "wind.big", 0.9, 0.85 }, { "earth.rumble", 0.6, 1.2 } },
	fall = { { "ab.slam", 0.9, 0.75, 0.2 }, { "ab.boom.big", 0.5, 1.15, 0.22 } },
	spears = { { "frost.shatter", 0.6, 0.7 }, { "frost.crackle", 0.9, 1 } },
	shatter = { { "frost.shatter", 1, 0.9 }, { "ab.combo.shatter", 0.6, 1 } },
	wave = { { "water.boom", 0.9, 0.9 }, { "water.flow", 0.8, 0.9 } },
	cone = { { "earth.quake", 0.8, 0.95 }, { "fire.explode", 1, 0.75, 0.35 } },
	meteor = { { "fire.whoosh", 0.35, 1.15 }, { "fire.burst", 0.5, 1, 0.5 } },
	tree = { { "earth.crack", 0.5, 1.2 }, { "holy.rise", 0.55, 0.95 } },
	bloom = { { "film.small.holy", 0.45, 1.1 }, { "wind.burst", 0.6, 1.2 } },
	rise = { { "wind.burst", 0.9, 0.9 }, { "ab.launch", 0.7, 0.9 } },
	dive = { { "ab.whoosh.big", 1, 0.8 } },
	crash = { { "ab.boom.big", 1, 0.72 }, { "earth.burst", 0.8, 0.85 } },
	["break"] = { { "earth.quake", 1, 0.75 }, { "ab.charge.big", 0.7, 0.85 } },
	beat = { { "ab.bassdrop", 0.9, 1 }, { "wind.big", 1, 0.7 }, { "ab.boom.big", 1, 0.62 } },
	volley = { { "ab.whoosh", 0.5, 1.3 }, { "blade.swish", 0.4, 1.2 } },
	six = { { "film.holy.chorus", 0.7, 1 }, { "film.hit.ring", 0.35, 0.8 }, { "wind.suck", 0.5, 1.1 } },
	open = { { "wind.burst", 1, 0.75 }, { "holy.choir", 0.6, 1 } },
	fold = { { "ab.whoosh", 0.5, 0.75 } },
	dawn = { { "wind.suck", 0.8, 0.8 }, { "earth.rumble", 0.7, 0.9 }, { "holy.rise", 0.5, 0.8, 0.4 } },
	born = { { "ab.bassdrop", 1, 0.9 }, { "ab.boom.big", 1, 0.66 }, { "earth.burst", 0.9, 0.8, 0.05 }, { "frost.shatter", 0.6, 0.8, 0.08 }, { "fire.explode", 0.6, 0.8, 0.1 }, { "holy.choir", 0.7, 0.9, 0.15 } },
	bud = { { "wind.suck", 1, 0.9 }, { "ab.charge.big", 0.8, 0.9 } },
	burst = { { "ab.bassdrop", 1, 1.05 }, { "ab.boom.big", 1, 0.7 }, { "film.holy.burst", 0.6, 1 } },
	land = { { "ab.boom.big", 0.55, 1.05 }, { "earth.burst", 0.5, 1.1 } },
	giant = { { "film.boom", 0.42, 1.05 }, { "film.hit.metal", 0.3, 0.95 } },
	-- (the comet and the six lands' last beat, when a giant one comes down with them)
	crashArm = { { "film.big.steel", 0.85, 1 }, { "film.hit.ring", 0.5, 0.8, 0.03 }, { "earth.burst", 0.6, 0.85 } },
	beatArm = { { "film.end", 0.95, 1 }, { "film.hit.metal", 0.7, 0.75 }, { "film.hit.ring", 0.5, 0.6, 0.04 }, { "wind.big", 0.8, 0.7, 0.1 } },
	-- (THE SYSTEM's weapon and the wings become one, ArchFx/Arms: it comes apart; a breath of quiet; the blow; its color
	-- changes; it takes hold. `armStill` ends on its own last moment: ArchFx.still)
	armApart = { { "film.rock.crack", 0.7, 1 }, { "film.rock.chips", 0.5, 1, 0.12 } },
	armStill = { { "film.stop.metal", 0.75 } },
	armBorn = { { "film.big.holy", 0.9, 1 } },
	armColor = { { "film.holy.chorus", 0.55, 1 } },
	armHold = { { "film.hit.metal", 0.9, 1 }, { "film.hit.ring", 0.6, 1, 0.02 } },
	armHit = { { "film.hit.metal", 0.16, 1.25 } },
	armStone = { { "film.rock.slab", 0.5, 1 }, { "film.rock.chips", 0.4, 0.95, 0.15 } },
	cut_sand = { { "wind.burst", 0.42, 1.25 } }, cut_water = { { "water.boom", 0.4, 1.35 } }, cut_ice = { { "frost.shatter", 0.42, 1.15 } },
	cut_fire = { { "fire.whoosh", 0.55, 1.05 } }, cut_leaf = { { "wind.burst", 0.34, 1.5 } }, cut_stone = { { "earth.crack", 0.5, 1.05 } },
}
local STRIKE = { sand = "storm", water = "wave", ice = "spears", fire = "cone", leaf = "bloom", stone = "keys" }
ArchFx.SOUND = SOUND
ArchFx.QUIET = 0.15 -- (seconds without a sound before the wings burst open)
local function hear(name: string, at: Vector3, share: number?)
	if not G then
		return -- (client/PlayFx hasn't started: no sound is better than no wings)
	end
	if name == "keys" then
		-- (a run up the keys: the same stone, each a step higher)
		for i = 0, 7 do
			task.delay(i * 0.065, function()
				G.sound("earth.crack", at, 0.5 * (share or 1), 0.72 + 0.09 * i)
			end)
		end
		G.sound("earth.burst", at, 0.6 * (share or 1), 1)
		return
	end
	for _, s in SOUND[name] or {} do
		if s[4] then
			task.delay(s[4], G.sound, s[1], at, s[2] * (share or 1), s[3])
		else
			G.sound(s[1], at, s[2] * (share or 1), s[3])
		end
	end
end
ArchFx.hear = hear
function ArchFx.kitOf(): any
	return G
end
-- (all of it runs in to one moment, and then nothing, and then the blow)
function ArchFx.still(wait: number)
	local s = SOUND.armStill[1]
	pcall(function()
		(require(script.Parent:WaitForChild("MovieSfx")) :: any).rise(s[1], wait - ArchFx.QUIET, s[2])
	end)
end
-- (ArchFx/Arms: the weapon and the wings as one, if they hold one of the six)
local function arms(): any
	return require(script:WaitForChild("Arms")) :: any
end
-- (your own screen: how hard, and how far it leans in)
local SHAKE = { storm = { 0.2, 0 }, keys = { 0.35, -1.5 }, fall = { 0.5, -2 }, spears = { 0.3, -1 }, shatter = { 0.4, -2 }, wave = { 0.35, -1 }, cone = { 0.5, -2.5 }, bloom = { 0.25, -1 },
	born = { 1, -9 }, burst = { 1, -8 }, land = { 0.35, -2 }, last = { 0.3, -1.5 },
	rise = { 0.4, 4 }, crash = { 0.9, -7 }, ["break"] = { 0.8, 6 }, strike = { 0.4, 0 }, beat = { 1, -8 } }
local function shake(me: boolean, name: string)
	local s = SHAKE[name]
	if me and s then
		pcall(function()
			local C = require(script.Parent:WaitForChild("CombatFx")) :: any
			C.shake(s[1])
			C.punch(s[2])
		end)
	end
end

local function glowOf(kind: string): Color3
	return (require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("ArchMonarch")) :: any).glow(kind)
end

-- ══ a kit for one who wears them ══
local function forget(ch: Model)
	local w = wear[ch]
	wear[ch] = nil
	if w then
		w.dead = true
		if w.me and w.seal then
			pcall(function()
				(require(script.Parent:WaitForChild("WorldLight")) :: any).wings(false)
			end)
		end
		if w.kit and not w.kit.built then
			w.kit.stop = true -- (still being built, and its Hunter is gone, through a Gate for one: `make` puts it away)
		elseif w.kit then
			local ok, err = pcall(w.kit.destroy, w.kit)
			if not ok then
				warn("[ArchFx] putting it away: " .. tostring(err))
			end
		end
	end
end
ArchFx.forget = forget
local function others(): number
	local n = 0
	for ch in wear do
		if not mine(ch) then
			n += 1
		end
	end
	return n
end
local function raise(ch: Model): any
	local w = wear[ch]
	if w then
		return w
	end
	local root = rootOf(ch)
	if not root then
		return nil
	end
	local me, low = mine(ch), G ~= nil and G.low()
	if not me and others() >= (if low then 1 else 2) then
		return nil
	end
	w = { ch = ch, me = me, ready = false, on = false, at = os.clock(), tries = 0 }
	wear[ch] = w
	ArchFx.make(w, root, low)
	return w
end
-- something of it went wrong: put away, and made anew in a moment. Nobody goes without wings because of one bad frame
local function broke(w: any, err: any)
	warn("[ArchFx] " .. tostring(err))
	w.failed, w.ready, w.X = true, false, nil
	w.seal, w.crown, w.wake = nil, nil, nil
	if w.kit then
		pcall(w.kit.destroy, w.kit)
	end
	w.kit = nil
	w.tries += 1
	w.again = os.clock() + ArchFx.AGAIN[math.min(w.tries, #ArchFx.AGAIN)]
end
function ArchFx.make(w: any, root: BasePart, low: boolean)
	local ch, me = w.ch, w.me
	w.failed, w.again = false, nil
	task.spawn(function()
		local ok, err = pcall(function()
			local Films = script.Parent:WaitForChild("Films")
			Kit = Kit or require(Films:WaitForChild("Kit"))
			-- (the shapes are worked out a few at a time: nobody should feel it)
			local Shapes = require(Films:WaitForChild("Shapes")) :: any
			local t0 = os.clock()
			-- (this file's own, not every film's: until January 2027 it was all of them, and in front of THE SYSTEM, whose film
			-- has one that can't be worked out, that was the end of everybody's wings)
			for _, name in Shapes.own do
				if not string.find(name, "^far_") then
					pcall(Shapes.get, name)
				end
				if os.clock() - t0 > 0.004 then
					RunService.Heartbeat:Wait()
					t0 = os.clock()
				end
			end
			Core = Core or require(script:WaitForChild("Core"))
			local tier = if low then "low" else guessed or Kit.guess()
			guessed = tier
			if not me then
				tier = "low"
			end
			if w.dead then
				return
			end
			local kit = Kit.new({ tier = tier, origin = root.Position, bare = true })
			w.kit = kit
			local X = Core.new(kit, { low = tier == "low", n = if tier == "high" then 1 elseif tier == "mid" then 0.62 elseif me then 0.42 else 0.34, rows = Core.ROWS[tier] })
			-- (somebody stands there and waits for them: twice the time of a frame)
			kit.budget = ArchFx.BUDGET or (if w.on then Kit.BUDGET * 2 else nil)
			-- the wings are whole: worn from now on, while what their moves need is built behind them
			function kit.soon()
				if w.dead then
					return
				end
				w.X, w.ready = X, true
				if w.on then
					-- (they come now, as they would have: not simply there from one picture to the next. Never before the
					-- ground has given way under them)
					task.delay(math.max(0, (w.opens or 0) - os.clock()), function()
						if w.on and not w.dead and w.X == X and root.Parent then
							X.wear(true)
							X.motion("come", 1.18)
							X.pulse()
							ArchFx.settle(w, true)
							hear("open", root.Position)
						end
					end)
				end
			end
			kit:build()
			if w.dead then
				kit:destroy()
				return
			end
			if w.kit == kit then
				kit:heal()
			end
		end)
		if not ok and not w.dead then
			broke(w, err)
		elseif not ok and w.kit then
			pcall(w.kit.destroy, w.kit)
		end
	end)
end
function ArchFx.of(ch: Model): any
	return wear[ch]
end

-- ══ every frame ══
local bound = false
local params: RaycastParams? = nil
local around: (any, BasePart, number, number, boolean, number) -> ()
local function inAir(w: any, root: BasePart): boolean
	-- (yours is known; another's floor is looked for, five times a second)
	local hum = w.ch:FindFirstChildOfClass("Humanoid")
	if w.me and hum then
		return hum.FloorMaterial == Enum.Material.Air
	end
	local now = os.clock()
	if now > (w.feltAt or 0) then
		w.feltAt = now + 0.2
		params = params or RaycastParams.new()
		local p = params :: RaycastParams
		p.FilterDescendantsInstances = { w.ch, w.kit.folder }
		w.air = Workspace:Raycast(root.Position, V(0, -6, 0), p) == nil
	end
	return w.air == true
end
-- ══ the place answers while they are worn ══ (ArchFx/Realm: seal, crown, wake, tread)
local function light(on: boolean)
	pcall(function()
		(require(script.Parent:WaitForChild("WorldLight")) :: any).wings(on)
	end)
end
local function settle(w: any, on: boolean)
	if on and not w.seal then
		w.seal, w.crown, w.wake = w.X.play("seal", { stays = true }), w.X.play("crown", { stays = true, hide = true }), w.X.play("wake", { stays = true })
		w.steps, w.last, w.fell = 0, nil, 0
	elseif not on and w.seal then
		w.seal.off, w.crown.off, w.wake.off = true, true, true
		w.seal, w.crown, w.wake = nil, nil, nil
	end
	if w.me then
		light(on)
	end
end
-- (the floor under them, five times a second, and once a second whether there is a sky over them)
local function feel(w: any, root: BasePart, now: number)
	params = params or RaycastParams.new()
	local p = params :: RaycastParams
	if now > (w.floorAt or 0) then
		w.floorAt = now + (if w.me then 0.12 else 0.25)
		p.FilterDescendantsInstances = { w.ch, w.kit.folder }
		local hit = Workspace:Raycast(root.Position, V(0, -60, 0), p)
		w.floorY = hit and hit.Position.Y or nil
	end
	if now > (w.skyAt or 0) then
		w.skyAt = now + 1
		p.FilterDescendantsInstances = { w.ch, w.kit.folder }
		w.open = Workspace:Raycast(root.Position + V(0, 2, 0), V(0, 150, 0), p) == nil
	end
end
function around(w: any, root: BasePart, flat: number, fall: number, air: boolean, now: number)
	if not w.seal then
		return
	end
	feel(w, root, now)
	local X, O, at = w.X, w.kit.O, root.Position
	local y = w.floorY
	local up = if y then at.Y - y else 1e3
	w.seal.at = V(at.X, y or at.Y - 3, at.Z) - O
	w.seal.hide = up > 16
	w.crown.at, w.crown.hide = at - O, w.open ~= true
	w.wake.fly = air and math.max(flat, math.abs(fall)) > 16
	-- (what they step on; and where they come down)
	if air then
		w.fell = math.min(w.fell or 0, fall)
		w.flew = (w.flew or 0) + 1
	elseif y and up < 5 then
		local floor = V(at.X, y + 0.05, at.Z)
		local down = -(w.fell or 0)
		if down > 34 and (w.flew or 0) > 8 then
			X.play("crash", { at = floor - O, R = math.clamp(6 + down * 0.1, 9, 16), k = 6 })
			hear("land", at, if w.me then 1 else 0.7)
			shake(w.me, "land")
			w.last = floor
		elseif w.last == nil or (floor - w.last).Magnitude > (if w.me and not X.low then 4.4 else 7) then
			w.steps += 1
			local side = root.CFrame.RightVector * (if w.steps % 2 == 0 then 0.9 else -0.9)
			X.play("tread", { at = floor + V(side.X, 0, side.Z) - O, kind = KIND[w.steps % 6 + 1], turn = w.steps * 1.7, size = if down > 14 then 1.7 else 1 })
			w.last = floor
		end
		w.fell, w.flew = 0, 0
	end
end
local function frame(dt: number)
	local now = os.clock()
	for ch, w in wear do
		if not ch.Parent then
			forget(ch)
			continue
		end
		if w.failed then
			local r = if now > (w.again or 0) then rootOf(ch) else nil
			if r then
				ArchFx.make(w, r, G ~= nil and G.low())
			end
			continue
		end
		if not w.ready then
			continue
		end
		local X, root = w.X, rootOf(ch)
		local torso = (ch:FindFirstChild("Torso") or ch:FindFirstChild("UpperTorso") or root) :: BasePart?
		if not root or not torso then
			continue
		end
		if not w.on and X.idle() then
			if now - w.at > ArchFx.KEEP and not (w.me and ch:GetAttribute("FormTier") == 4) then
				forget(ch)
			end
			continue
		end
		local O = w.kit.O
		local v = root.AssemblyLinearVelocity
		local flat = V(v.X, 0, v.Z).Magnitude
		local air = inAir(w, root)
		-- (on the ground they are kept a little smaller: you have to see past your own)
		local size = Core.SIZE * (if air then 1.15 elseif w.me then 0.92 else 1)
		around(w, root, flat, v.Y, air, now)
		local cam, mine = Workspace.CurrentCamera, Players.LocalPlayer and Players.LocalPlayer.Character
		-- (a small room pushes the camera up close: your own draw in with it, or there is nothing but wings to see)
		if w.me and cam then
			local want = math.clamp(((cam.CFrame.Position - root.Position).Magnitude - 4) / 9, 0.4, 1)
			w.fit = (w.fit or want) + (want - (w.fit or want)) * math.min(1, dt * 6)
			size *= w.fit
		end
		local own = mine and rootOf(mine)
		local ok, err = pcall(function()
			X.step(math.min(dt, 0.06), {
				eye = cam and cam.CFrame.Position - O, look = own and own.Position + V(0, 1, 0) - O,
				back = torso.CFrame * CF(0, 0.35, 0.55) - O, body = root.Position - O, speed = if air then v.Magnitude else flat, air = air, size = size, lit = ch:GetAttribute("ArchLit") or "000000",
			})
			w.kit:flush()
		end)
		if not ok then
			broke(w, err)
		end
	end
	if next(wear) == nil then
		bound = false
		RunService:UnbindFromRenderStep("ArchFx")
	end
end
ArchFx.frame = frame
local function run()
	if not bound then
		bound = true
		RunService:BindToRenderStep("ArchFx", Enum.RenderPriority.Character.Value + 50, frame)
	end
end

ArchFx.settle = settle

function ArchFx.ready(ch: Model)
	local w = raise(ch)
	if w then
		w.at = os.clock()
		run()
	end
end
function ArchFx.put(ch: Model, wait: number?)
	local one = ch:GetAttribute("ArchArm") ~= nil
	if one then
		arms().on(ch, wait)
	end
	local w = raise(ch)
	if not w then
		return
	end
	run()
	w.on, w.at, w.opens = true, os.clock(), os.clock() + (wait or 0)
	local root = rootOf(ch)
	if not w.ready or not root then
		return
	end
	if wait then
		local floor = root.Position - V(0, 3, 0) - w.kit.O
		feel(w, root, os.clock())
		local high = if w.open then 78 else 26
		w.X.play("dawn", { at = floor, time = wait, R = 24, high = high })
		w.X.play("come", { at = floor, time = wait, R = 26 })
		w.X.motion("come")
		if not one then
			hear("dawn", root.Position)
		end
		task.delay(wait, function()
			if w.on and w.ready and not w.dead and root.Parent then
				w.X.wear(true)
				w.X.pulse()
				settle(w, true)
				if one then
					hear("armBorn", root.Position)
				else
					hear("open", root.Position)
					hear("born", root.Position)
				end
				shake(w.me, "born")
			end
		end)
	else
		w.X.wear(true) -- (it was on already: somebody who has just come into view)
		settle(w, true)
	end
end
function ArchFx.take(ch: Model)
	arms().off(ch)
	local w = wear[ch]
	if w and w.on then
		w.on, w.at = false, os.clock()
		if w.me and not w.ready then
			light(false) -- (they went wrong a moment ago and aren't back yet: the day comes back all the same)
		end
		if w.ready then
			w.X.wear(false)
			settle(w, false)
			local root = rootOf(ch)
			if root then
				hear("fold", root.Position)
			end
		end
	end
end
-- a wing strikes with the hand (its own shape for each element; without a kit, one blade of air in its color)
function ArchFx.cut(ch: Model, d: any)
	local root = rootOf(ch)
	local kind = tostring(d.kind)
	local i = table.find(KIND, kind)
	if not root or not i or type(d.dir) ~= "table" then
		return
	end
	local me = mine(ch)
	hear("cut_" .. kind, root.Position, if me then 1 else 0.6)
	if d.last then
		shake(me, "last")
	end
	local dir, R = V(d.dir[1], 0, d.dir[3]), tonumber(d.radius) or 24
	local w = wear[ch]
	if w and w.ready then
		local y = w.floorY or root.Position.Y - 3
		w.X.play("cut", { at = V(root.Position.X, y, root.Position.Z) - w.kit.O, dir = dir, R = R, kind = kind, k = tonumber(d.k) or 1, last = d.last == true })
		w.X.jab(i)
	elseif G then
		local P = G.look({ id = "arch_comet", el = "arcane", caster = function() return root.Position end, floor = root.Position.Y - 3, me = me, model = ch, tier = 6 }, glowOf(kind))
		P.few = true
		G.X.airBlade(P, root.Position + dir * 3, root.Position + dir * R, R * 0.9, { time = 0.24 })
	end
end
-- they should have fallen: the wings shut round them, and burst open
function ArchFx.bud(ch: Model, d: any)
	local root = rootOf(ch)
	if not root then
		return
	end
	local time, R = tonumber(d.time) or 1.1, tonumber(d.radius) or 34
	hear("bud", root.Position)
	local w = wear[ch]
	if w and w.ready then
		w.X.play("bud", { at = V(root.Position.X, w.floorY or root.Position.Y - 3, root.Position.Z) - w.kit.O, time = time, R = R })
		w.X.motion("bud")
	end
	pcall(function()
		(require(script.Parent:WaitForChild("FormFx")) :: any).hold(ch, "coil", time)
	end)
	task.delay(time, function()
		if root.Parent then
			hear("burst", root.Position)
			shake(mine(ch), "burst")
		end
	end)
end
-- (it is whole in the hand again)
function ArchFx.armHome(ch: Model, me: boolean)
	local w = wear[ch]
	if w and w.ready and w.X and w.on then
		w.X.pulse()
		w.X.motion("flick")
	end
	shake(me, "last")
end
function ArchFx.armHit(ch: Model, d: any)
	arms().hit(ch, d)
end
-- a giant one comes down on whoever the fourth blow struck (ArchMonarch.MERGE: the weapon and the wings are one)
function ArchFx.giant(ch: Model, d: any)
	local w = wear[ch]
	if type(d.at) ~= "table" then
		return
	end
	local at = V(d.at[1], (w and w.floorY) or d.at[2] - 3, d.at[3])
	arms().giant(ch, { at = at, time = tonumber(d.time) or 0.45 })
	task.delay(tonumber(d.time) or 0.45, function()
		if not ch.Parent then
			return
		end
		hear("giant", at, if mine(ch) then 1 else 0.6)
		shake(mine(ch), "land")
		if w and w.ready and w.X and not w.dead then
			w.X.play("crash", { at = at - w.kit.O, R = tonumber(d.radius) or 13, k = 6 })
		end
	end)
end
function ArchFx.volley(ch: Model, d: any)
	local root = rootOf(ch)
	if not root then
		return
	end
	hear("volley", root.Position)
	local w = wear[ch]
	for i, kind in d.kinds or {} do
		local s = d.spots and d.spots[i]
		if s then
			local to = V(s[1], s[2], s[3])
			local side = root.CFrame.RightVector * ((i - (#d.kinds + 1) / 2) * 3.4)
			local from = root.Position + side + V(0, 2.5, 0) - root.CFrame.LookVector
			if w and w.ready then
				local O = w.kit.O
				w.X.play("quill", { kind = kind, at = from - O, to = to - O, bend = side * 1.4 + V(0, 5, 0), time = tonumber(d.time) or 0.32 })
				w.X.motion("flick")
			elseif G and Core then
				local P = G.look({ id = "arch_comet", el = "arcane", caster = function() return root.Position end, floor = root.Position.Y - 3, me = mine(ch), model = ch, tier = 6 }, Core.GLOW[kind])
				G.X.line(P, from, to, 0.5, 0.1, 0.3, { grow = true })
			end
		end
	end
end
function ArchFx.six(ch: Model)
	local w, root = wear[ch], rootOf(ch)
	if root then
		hear("six", root.Position)
	end
	if w and w.ready then
		w.X.pulse()
		w.X.motion("flick")
	end
end

-- ══ the moves' beats ══
ArchFx.GIANT = { dive = 1.4, lands = 2.1 } -- (how big the one is that comes down with a move: 1 is the fourth blow's)
local marks: { [string]: any } = {}
-- (the body with it: client/FormFx.hold)
local HOLD: { [string]: any } = { rise = { "lift" }, dive = { "dive" }, crash = { "slam", 0.55 }, ["break"] = { "lift" }, beat = { "burst", 0.6 }, wave = { "burst", 0.3 }, cone = { "slam", 0.3 }, keys = { "slam", 0.3 } }
local MOTION = { storm = "flick", keys = "flick", spears = "flick", wave = "flick", cone = "flick", tree = "flick", rise = "rise", dive = "dive", crash = "crash", ["break"] = "lands" }
-- (without a kit: the same place and size, out of the game's own pieces)
local PLAIN: { [string]: string } = { storm = "sand", keys = "stone", fall = "stone", spears = "ice", shatter = "ice", wave = "water", cone = "fire", meteor = "fire", tree = "leaf", bloom = "leaf" }
local function plain(d: any, I: any)
	local X, ev = G.X, d.ev
	local kind = PLAIN[ev] or (type(d.kind) == "string" and d.kind) or KIND[(d.n or 1) % 6 + 1]
	local glow = ({ sand = Color3.fromRGB(255, 204, 112), water = Color3.fromRGB(70, 190, 255), ice = Color3.fromRGB(178, 240, 255), fire = Color3.fromRGB(255, 120, 28), leaf = Color3.fromRGB(150, 235, 110), stone = Color3.fromRGB(176, 96, 255) } :: any)[kind]
	local P = G.look(I, glow)
	P.few = true
	local at = V(I.at.X, I.floor, I.at.Z)
	local to = V(I.to.X, I.floor, I.to.Z)
	local R = I.radius
	if ev == "storm" or ev == "cone" or ev == "tree" then
		local where = if ev == "storm" then to else at
		X.blow(P, where, 5, { R = R * 0.6, quiet = true })
		X.beam(P, where, where + V(0, 40, 0), 3, { hold = 0.4, tap = true })
		X.dust(P, where, R)
	elseif ev == "keys" or ev == "wave" then
		X.split(P, at, to, { w = 1.6, speed = 110, life = 0.8 })
		X.airBlade(P, at + V(0, 3, 0), to + V(0, 3, 0), R * 1.6, { time = d.time or 0.6 })
	elseif ev == "spears" then
		X.spikes(P, at, R, "ice", { life = d.time or 1.4 })
		X.ring(P, at, R)
	elseif ev == "meteor" then
		X.line(P, at + V(0, 18, 0), to, 1, 0.1, d.time or 0.5, { grow = true })
		task.delay(d.time or 0.5, X.blow, P, to, 3, { R = 6, quiet = true })
	elseif ev == "break" or ev == "beat" or ev == "crash" or ev == "shatter" or ev == "bloom" or ev == "fall" or ev == "strike" then
		local where = if ev == "fall" then at:Lerp(to, 0.5) else at
		X.blow(P, where, 6, { R = R * 0.6, quiet = true })
		X.shockwall(P, where, R, { dur = 0.42 })
	elseif ev == "rise" then
		X.blow(P, at, 4, { R = 9, quiet = true })
	elseif ev == "mark" then
		X.ring(P, at, R, { life = 0.2 })
	end
end
-- your own body on its way up, held there, and down with it (moving a character is its own client's job)
local flight = 0
local function lift(I: any, time: number)
	local root = I.model and I.model:FindFirstChild("HumanoidRootPart")
	if not I.me or not root then
		return
	end
	flight += 1
	local mineNow, t0 = flight, os.clock()
	root.AssemblyLinearVelocity = V(0, 108, 0)
	local c: any
	c = RunService.Heartbeat:Connect(function()
		local t = os.clock() - t0
		if flight ~= mineNow or not root.Parent or t > time + 0.1 then
			c:Disconnect()
		elseif t > 0.32 then
			root.AssemblyLinearVelocity = V(0, 3, 0)
		end
	end)
end
local function fall(I: any, to: Vector3, time: number)
	flight += 1
	local root = I.model and I.model:FindFirstChild("HumanoidRootPart")
	if I.me and root then
		root.AssemblyLinearVelocity = (to + V(0, 3, 0) - root.Position) / math.max(time, 0.1)
	end
end
function ArchFx.beat(d: any, I: any)
	local ev = d.ev
	local ch = I.model
	local w = ch and wear[ch]
	-- (THE SYSTEM's weapon is one with them: a giant one comes down with the comet, and on the last beat of the six lands)
	local armed = ch and arms().of(ch) ~= nil
	if armed then
		local time = tonumber(d.time) or 1
		local to = V(I.to.X, I.floor, I.to.Z)
		if ev == "rise" then
			arms().giant(ch, { at = to, time = time + 0.6, hang = time + 0.3, scale = ArchFx.GIANT.dive })
		elseif ev == "dive" and not arms().aim(ch, to, time) then
			arms().giant(ch, { at = to, time = time, scale = ArchFx.GIANT.dive })
		elseif ev == "break" then
			arms().giant(ch, { at = V(I.at.X, I.floor, I.at.Z), time = 1.35, hang = 1, late = math.max(0, time - 1.35), scale = ArchFx.GIANT.lands })
			if I.me then
				task.delay(math.max(0, time - 2.2), ArchFx.still, math.min(time, 2.2))
			end
		end
	end
	if armed and (ev == "crash" or ev == "beat") then
		hear(ev .. "Arm", I.at)
	elseif ev == "strike" then
		hear(STRIKE[d.kind] or "keys", I.at, 0.9)
	elseif ev ~= "mark" then
		hear(ev, I.at)
	end
	shake(I.me, ev)
	if ch and HOLD[ev] then
		pcall(function()
			(require(script.Parent:WaitForChild("FormFx")) :: any).hold(ch, HOLD[ev][1], HOLD[ev][2] or tonumber(d.time) or 0.5)
		end)
	end
	if ev == "rise" then
		lift(I, tonumber(d.time) or 1)
	elseif ev == "dive" then
		fall(I, V(I.to.X, I.floor, I.to.Z), tonumber(d.time) or 0.3)
	end
	if not w or not w.ready then
		if ch and not w then
			ArchFx.ready(ch) -- (for the next one)
		end
		plain(d, I)
		return
	end
	local X, O = w.X, w.kit.O
	local function flat(p: Vector3): Vector3
		return V(p.X, I.floor, p.Z) - O
	end
	if MOTION[ev] then
		X.motion(MOTION[ev])
	end
	if ev == "fall" then
		return -- (it is part of the keys' own act)
	end
	local key = tostring(d.player)
	if ev == "mark" then
		local m = marks[key]
		if not m or m.over or X.t > m.untilT then
			m = X.play("mark", { at = flat(I.at), R = I.radius, time = 2 })
			m.untilT = X.t + 2
			marks[key] = m
		end
		m.at = flat(I.at)
		return
	elseif ev == "dive" and marks[key] then
		marks[key].over = true
		marks[key] = nil
	end
	X.play(ev, {
		at = flat(I.at), to = flat(I.to), dir = V(I.dir.X, 0, I.dir.Z), R = I.radius, time = tonumber(d.time) or 1, hold = tonumber(d.hold), k = tonumber(d.k), turn = tonumber(d.turn), R0 = 18,
	})
end
function ArchFx.join(ON: any, g: any)
	G = g
	ON.arch = setmetatable({}, { __index = function(_, ev: any): any
		return function(d: any, I: any)
			ArchFx.beat(d, I)
		end
	end })
end
function ArchFx.tools(g: any)
	G = G or g
end

-- ══ the film, once ══
function ArchFx.film(done: () -> ())
	task.spawn(function()
		pcall(function()
			(require(script.Parent:WaitForChild("Cinematics")) :: any).film("sixwings")
		end)
		done()
	end)
end
return ArchFx
