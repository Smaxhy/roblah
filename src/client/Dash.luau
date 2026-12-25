--[[
	THE DASH (BitLeveling, client): your own Hunter's burst of speed, the moment the key goes down.

	The server owns the rules (server/HunterLive "dodge": two charges, more with a build, one back
	every 2.4 s, a third of a second between two, none with a guard up, and nothing can touch you
	for 0.42 s). Moving the character is this client's job, so the same rules are kept here and
	the dash starts at once; the server is told, and it tells everyone else.

	One charge, four ways to spend it (Dash.KINDS):
	  dash      the Dash key: a quick burst the way you move (or the way you face)
	  roll      the Dodge key: a roll, a little shorter and slower
	  slide     the Dash key while sprinting forward: low and long, slowing as it goes
	  airdash   either key in the air, from Hunter Level 10 (Dash.AIR_LEVEL) or rank C: level
	            through the air, once until you land. Below that a dash in the air is the plain one.

		Dash.start({ character, fire, onDash })   fire(payload) tells the server; onDash(kind, dir,
		                                           from, character) draws it (effects, the camera)
		Dash.try("dash" | "roll") -> kind?         a key was pressed
		Dash.step(dt)                              every frame
		Dash.left() -> charges, max
		Dash.cooldown() -> 0..1, seconds           how far the next charge is from back (0: ready)
		Dash.kindFor(wanted, ctx) -> kind          the rule above, on its own (tests)
]]

local Dash = {}

Dash.KINDS = {
	dash = { time = 0.2, speed = 68 },
	roll = { time = 0.34, speed = 46 },
	slide = { time = 0.5, speed = 60, fade = 0.5 },
	airdash = { time = 0.2, speed = 72, level = true },
}
Dash.GAP, Dash.BACK = 0.35, 2.4 -- (the server's own: seconds between two, seconds for a charge)
Dash.AIR_LEVEL, Dash.AIR_RANK = 10, 3

local opts: any = {}
local st = { last = -10, back = {} :: { number }, move = nil :: any, airUsed = false }
Dash.st = st

local function now(): number
	return if opts.clock then opts.clock() else os.clock()
end

-- which kind a press becomes. ctx: { grounded, sprinting, speed, ahead (how much of the move is
-- forward, -1 to 1), canAir, airUsed }
function Dash.kindFor(wanted: string, ctx: any): string
	if not ctx.grounded then
		if ctx.canAir and not ctx.airUsed then
			return "airdash"
		end
		return if wanted == "roll" then "roll" else "dash"
	end
	if wanted ~= "roll" and ctx.sprinting and (ctx.speed or 0) > 18 and (ctx.ahead or 0) > 0.6 then
		return "slide"
	end
	return if wanted == "roll" then "roll" else "dash"
end

function Dash.canAir(ch: Instance?): boolean
	if not ch then
		return false
	end
	local level = tonumber(ch:GetAttribute("HunterLevel")) or 0
	local rank = tonumber(ch:GetAttribute("Rank")) or 0
	return level >= Dash.AIR_LEVEL or rank >= Dash.AIR_RANK
end

function Dash.left(): (number, number)
	local ch = opts.character and opts.character()
	local max = (ch and tonumber(ch:GetAttribute("DodgeMax"))) or 2
	local said = (ch and tonumber(ch:GetAttribute("Dodges"))) or max
    local refund=ch and ch:GetAttribute("DodgeRefund") or 0
    if st.owner~=ch then
        st.owner=ch st.refund=refund table.clear(st.back)
    elseif st.refund~=refund then
        st.refund=refund
        if #st.back>0 then table.remove(st.back,1) end
    end
	local t = now()
	for k = #st.back, 1, -1 do
		if st.back[k] <= t + 0.005 then
			table.remove(st.back, k)
		end
	end
	return math.clamp(math.min(said, max - #st.back), 0, max), max
end

-- how far the next charge is from coming back: 0 ready (all charges in hand), up to 1 just spent
function Dash.cooldown(): (number, number)
	local t = now()
	local soonest: number? = nil
	for _, at in st.back do
		if at > t and (not soonest or at < soonest) then
			soonest = at
		end
	end
	if not soonest then
		return 0, 0
	end
	local left = soonest - t
	return math.clamp(left / Dash.BACK, 0, 1), left
end

-- seconds until the next one may start: 0 now (a charge in hand and the last one over)
function Dash.wait(): number
	local gap = math.max(0, st.last + Dash.GAP - now())
	if Dash.left() > 0 then
		return gap
	end
	local _, back = Dash.cooldown()
	return math.max(gap, back)
end

-- what the body is doing (tests put their own in Dash._sense)
Dash._sense = function(ch: any): any
	local hum = ch:FindFirstChildOfClass("Humanoid")
	local hrp = ch:FindFirstChild("HumanoidRootPart")
	local s = { grounded = true, moveDir = nil :: Vector3?, look = Vector3.new(0, 0, -1), speed = 0, alive = true, root = hrp, flying = false }
	pcall(function()
		s.alive = hum.Health > 0
		s.grounded = hum.FloorMaterial ~= Enum.Material.Air
		local d = hum.MoveDirection
		if d.Magnitude > 0.1 then
			s.moveDir = d
		end
	end)
	pcall(function()
		s.look = hrp.CFrame.LookVector
		local v = hrp.AssemblyLinearVelocity
		s.speed = Vector3.new(v.X, 0, v.Z).Magnitude
		s.flying = hrp:FindFirstChild("Flight") ~= nil
	end)
	return s
end

local function stop()
	local m = st.move
	if m then
		st.move = nil
		pcall(function()
			if m.mover then
				m.mover:Destroy()
			end
		end)
	end
end

local function go(ch: any, hrp: any, dir: Vector3, kind: string)
	stop()
	local def = Dash.KINDS[kind]
	-- (a class upgrade dashes further: the server's DashMul on the character, 1 without one)
	local speed = def.speed * math.clamp(tonumber(ch:GetAttribute("DashMul")) or 1, 1, 2)
	-- (a constraint on the root part carries the character along the ground and leaves falling
	-- to gravity; an air dash holds its height. Where one can't be made, the root's own velocity
	-- is set each frame)
	local mover = nil
	pcall(function()
		local att = hrp:FindFirstChild("DodgeAttachment")
		if not att then
			att = Instance.new("Attachment")
			att.Name = "DodgeAttachment"
			att.Parent = hrp
		end
		-- (pushed at its weight's middle: from beside it a dash turns the body over)
		att.Position = require(game:GetService("ReplicatedStorage").LifeSim.Hunter.Steady).push(hrp)
		local lv = Instance.new("LinearVelocity")
		lv.Name = "Dodge"
		lv.Attachment0 = att
		lv.RelativeTo = Enum.ActuatorRelativeTo.World
		if def.level then
			lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
			lv.VectorVelocity = dir * speed
		else
			lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
			lv.PrimaryTangentAxis = Vector3.xAxis
			lv.SecondaryTangentAxis = Vector3.zAxis
			lv.PlaneVelocity = Vector2.new(dir.X, dir.Z) * speed
		end
		lv.MaxForce = 1e6
		lv.Parent = hrp
		mover = lv
		game:GetService("Debris"):AddItem(lv, def.time + 0.1)
	end)
	st.move = { initial=dir, dir = dir, left = def.time, time = def.time, mover = mover, root = hrp, speed = speed, kind = kind, fade = def.fade, level = def.level, at = now() }
end

function Dash.step(dt: number)
	-- (the air dash comes back when you land)
	if st.airUsed then
		local ch = opts.character and opts.character()
		if ch then
			local s = Dash._sense(ch)
			if s.grounded then
				st.airUsed = false
			end
		end
	end
	local m = st.move
	if not m then
		return
	end
	-- (a press comes before the frame's step, and `dt` is the frame BEFORE it: at 20 frames a second a
	-- dash lost a quarter of its way there. The first step takes only the time that has really gone by)
	m.left -= if m.at then math.clamp(now() - m.at, 0, dt) else dt
	m.at = nil
	if m.left <= 0 or not m.root.Parent then
		stop()
		return
	end
	-- Bend a slide or air dash with live input while keeping the original speed and duration.
    if m.kind=="slide" or m.kind=="airdash" then
        local hum=m.root.Parent:FindFirstChildOfClass("Humanoid")
        local input=hum and hum.MoveDirection
        if input and input.Magnitude>.1 then
            local d=Vector3.new(input.X,0,input.Z)
            if d.Magnitude>.1 and m.dir:Dot(d.Unit)>-.2 then
                local blend=m.dir:Lerp(d.Unit,1-math.exp(-dt*7))
                if m.initial:Dot(blend.Unit)>.56 then m.dir=blend.Unit end
            end
        end
    end
    -- (a slide slows as it goes)
	local sp = m.speed
	if m.fade then
		sp = m.speed * (1 - m.fade * (1 - m.left / m.time))
	end
	-- (the last frame is cut to what's left of it, so a dash is as long at 20 frames a second as at 144)
	local cut = m.left < dt
	if cut then
		sp *= m.left / dt
	end
	pcall(function()
		if m.mover then
			if m.level then
                m.mover.VectorVelocity=m.dir*sp
            elseif cut or m.fade or m.kind=="slide" then
				m.mover.PlaneVelocity = Vector2.new(m.dir.X, m.dir.Z) * sp
			end
		else
			local v = m.root.AssemblyLinearVelocity
			m.root.AssemblyLinearVelocity = Vector3.new(m.dir.X * sp, if m.level then 0 else v.Y, m.dir.Z * sp)
		end
	end)
end

function Dash.active(): string?
	return st.move and st.move.kind
end

-- a key was pressed: the kind it became, or nil if it couldn't be done
function Dash.try(wanted: string?): string?
	local ch = opts.character and opts.character()
	if not ch or ch:GetAttribute("Blocking") == true then
		return nil
	end
	local s = Dash._sense(ch)
	if not s.alive or not s.root or s.flying then
		return nil
	end
	local t = now()
	local left = Dash.left()
	if left <= 0 or t - st.last < Dash.GAP - 0.005 then
		if opts.onEmpty and left <= 0 then
			pcall(opts.onEmpty)
		end
		return nil
	end
	-- which way: the way you're moving, else the way you face
	local d = s.moveDir or s.look
	local flat = Vector3.new(d.X, 0, d.Z)
	local dir = if flat.Magnitude > 0.05 then flat.Unit else Vector3.new(0, 0, -1)
	local lookFlat = Vector3.new(s.look.X, 0, s.look.Z)
	local ahead = if lookFlat.Magnitude > 0.05 then dir:Dot(lookFlat.Unit) else 1
	local kind = Dash.kindFor(wanted or "dash", {
		grounded = s.grounded,
		sprinting = ch:GetAttribute("Sprinting") == true,
		speed = s.speed,
		ahead = ahead,
		canAir = Dash.canAir(ch),
		airUsed = st.airUsed,
	})
	if kind == "airdash" then
		st.airUsed = true
	end
	st.last = t
	table.insert(st.back, t + Dash.BACK)
	local from = s.root.CFrame.Position
	go(ch, s.root, dir, kind)
	if opts.onDash then
		pcall(opts.onDash, kind, dir, from, ch)
	end
	if opts.fire then
		opts.fire({ dir = { x = dir.X, y = 0, z = dir.Z }, kind = kind })
	end
	return kind
end

function Dash.start(o: any)
	opts = o or {}
	table.clear(st.back)
	st.last, st.move, st.airUsed = -10, nil, false
end

return Dash
