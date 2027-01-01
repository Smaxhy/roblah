--[[
	A LIVE SERVER RIG for tests: the walked city's server (server/HunterLive) and whatever else a
	test installs on it (server/HunterForge, the market...), on @lune/roblox instances, with the
	stubs tests/enchant_check uses (proxied instances, a fake clock, task.delay on a queue).
	No client: a test calls the server's handlers the way the client's remote would.

		local LiveRig = require("./live_rig")
		local env = LiveRig.boot({ players = 2 })
		env.S.handlers.hwWalk(env.players[1], env.sessions[1], { on = true })
		env.flush()   -- run what task.delay queued
		env.tick(dt)  -- the server's Heartbeat, dt seconds

	env: roblox, Loader, shared, server, Engine, pack, sim, S, players, sessions, lives, pushed,
	serverLog, warnings, flush, tick, advance(seconds), newLife(seed), workspace (proxied),
	check(ok, msg, detail) and fails().
	Run from the repo root.
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance

local LiveRig = {}

function LiveRig.boot(opts: any?): any
	opts = opts or {}
	local env: any = { roblox = roblox, Loader = Loader }
	local failCount = 0
	function env.check(ok: any, msg: string, detail: any?)
		print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
		if not ok then
			failCount += 1
		end
	end
	function env.fails(): number
		return failCount
	end

	local REAL = setmetatable({}, { __mode = "k" })
	local function unwrap(v)
		return REAL[v] or v
	end
	env.unwrap = unwrap
	-- (Once too: a boss's lights wait for its body's end that way. Without it every boss stopped half
	-- made here, with an ordinary monster's Health, and only here)
	local function quiet()
		return { Disconnect = function() end, Connected = true }
	end
	local signal = { Connect = quiet, Once = quiet }
	-- (a prompt remembers who listens, so a test can press it: prompt.Triggered:Fire(player))
	-- (by a number on it: Lune hands out another userdata for the same instance each time)
	local pressed: { any } = {}
	local function promptOf(real: any): any
		local id = real:GetAttribute("_prompt")
		if not id then
			id = #pressed + 1
			real:SetAttribute("_prompt", id)
			local fns = {}
			local sig = {}
			function sig.Connect(_, fn)
				table.insert(fns, fn)
				return quiet()
			end
			sig.Once = sig.Connect
			function sig.Fire(_, ...)
				for _, fn in fns do
					fn(...)
				end
			end
			pressed[id] = sig
		end
		return pressed[id]
	end
	local EVENTS = { Activated = true, MouseButton1Click = true, MouseEnter = true, MouseLeave = true, Changed = true, FocusLost = true, Died = true, Running = true, StateChanged = true, Triggered = true, DescendantAdded = true, ChildAdded = true, ChildRemoved = true, Touched = true, TouchEnded = true, AncestryChanged = true, Destroying = true, PromptShown = true, PromptButtonHoldBegan = true, PromptButtonHoldEnded = true, PromptHidden = true }
	local serverLog = { all = {}, one = {}, onServer = nil }
	env.serverLog = serverLog
	local REMOTE = {
		FireAllClients = function(_, data)
			table.insert(serverLog.all, data)
		end,
		FireClient = function(_, player, data)
			table.insert(serverLog.one, { player = player, data = data })
		end,
		OnServerEvent = { Connect = function(_, fn)
			serverLog.onServer = fn
			return { Disconnect = function() end, Connected = true }
		end },
	}
	local METHODS = {
		PivotTo = function(model, cf)
			local pp = model.PrimaryPart
			if pp then
				local delta = cf * pp.CFrame:Inverse()
				for _, d in model:GetDescendants() do
					if d:IsA("BasePart") then
						d.CFrame = delta * d.CFrame
					end
				end
			elseif model:IsA("BasePart") then
				model.CFrame = cf
			end
		end,
		GetPivot = function(model)
			if model:IsA("BasePart") then
				return model.CFrame
			end
			if model.PrimaryPart then
				return model.PrimaryPart.CFrame
			end
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					return d.CFrame
				end
			end
			return roblox.CFrame.new()
		end,
		MoveTo = function() end,
		SetNetworkOwner = function() end,
		SetNetworkOwnershipAuto = function() end,
		TakeDamage = function(hum, n)
			hum.Health = math.max(0, hum.Health - n)
		end,
		LoadAnimation = function()
			return { Play = function() end, Stop = function() end, AdjustSpeed = function() end, Looped = false }
		end,
		ScaleTo = function() end,
		GetScale = function()
			return 1
		end,
		ChangeState = function() end,
		GetState = function()
			return roblox.Enum.HumanoidStateType.Running
		end,
		SetStateEnabled = function() end,
		ApplyDescription = function() end,
		GetAppliedDescription = function()
			return nil
		end,
		BuildRigFromAttachments = function() end,
		GetPlayingAnimationTracks = function()
			return {}
		end,
		AddTag = function() end,
		HasTag = function()
			return false
		end,
		RemoveTag = function() end,
	}
	env.METHODS = METHODS -- (a test that walks its own bodies gives MoveTo a meaning: tests/play_pace_check)
	-- (who waits for a thing to be destroyed hears of it, and so does whoever waits for a part of it: as in Roblox)
	local dying: { any } = {}
	local function dyingOf(real: any): any
		local id = real:GetAttribute("_dying")
		if not id then
			id = #dying + 1
			real:SetAttribute("_dying", id)
			local fns: { [number]: any } = {}
			local sig: any = { fns = fns }
			function sig.Connect(_, fn)
				local n = #fns + 1
				fns[n] = fn
				return { Connected = true, Disconnect = function()
					fns[n] = false
				end }
			end
			sig.Once = sig.Connect
			dying[id] = sig
		end
		return dying[id]
	end
	local function destroyed(real: any)
		local list = real:GetDescendants()
		table.insert(list, 1, real)
		for _, d in list do
			local id = d:GetAttribute("_dying")
			local sig = id and dying[id]
			if sig then
				dying[id] = false
				for _, fn in sig.fns do
					if fn then
						local ok, err = pcall(fn)
						if not ok and env.warnings then
							table.insert(env.warnings, "[Destroying] failed: " .. tostring(err))
						end
					end
				end
			end
		end
	end
	local wrap
	local function wrapOut(v: any): any
		if typeof(v) == "Instance" then
			return wrap(v)
		elseif type(v) == "table" and getmetatable(v) == nil then
			local out = {}
			for k, x in v do
				out[k] = if typeof(x) == "Instance" then wrap(x) else x
			end
			return out
		end
		return v
	end
	local function wrapAll(...)
		local out = table.pack(...)
		for i = 1, out.n do
			out[i] = wrapOut(out[i])
		end
		return table.unpack(out, 1, out.n)
	end
	-- (one function for every wrapper: two tables are only ever compared by a `__eq` they share)
	local function same(a, b)
		return unwrap(a) == unwrap(b)
	end
	function wrap(real)
		local proxy = {}
		REAL[proxy] = real
		return setmetatable(proxy, {
			__eq = same,
			__index = function(_, k)
				if k == "Emit" then
					return function() end
				end
				if k == "Triggered" then
					return promptOf(real)
				end
				if k == "Destroying" then
					return dyingOf(real) or signal
				end
				if EVENTS[k] then
					return signal
				end
				if k == "GetPropertyChangedSignal" or k == "GetAttributeChangedSignal" then
					return function()
						return signal
					end
				end
				if REMOTE[k] then
					return REMOTE[k]
				end
				if k == "Position" and real:IsA("BasePart") then
					return real.CFrame.Position
				end
				if k == "Destroy" then
					-- (gone, and still readable, as in Roblox: Lune raises on anything read off it)
					return function()
						destroyed(real)
						real.Parent = nil
					end
				end
				if (k == "AssemblyLinearVelocity" or k == "AssemblyAngularVelocity") and real:IsA("BasePart") then
					-- (nothing moves by itself here: standing still unless something set it)
					local okV, was = pcall(function()
						return real[k]
					end)
					return if okV and was ~= nil then was else roblox.Vector3.zero
				end
				if k == "AssemblyMass" and real:IsA("BasePart") then
					-- (nothing is joined or weighed here: a body's part weighs its own size)
					return math.max(1, real.Size.X * real.Size.Y * real.Size.Z * 0.7)
				end
				local okGet, v = pcall(function()
					return real[k]
				end)
				if not okGet then
					local stub = METHODS[k]
					if stub then
						return function(_, ...)
							local args = table.pack(...)
							for i = 1, args.n do
								args[i] = unwrap(args[i])
							end
							return wrapAll(stub(real, table.unpack(args, 1, args.n)))
						end
					end
					error(v, 2)
				end
				if type(v) == "function" then
					return function(_, ...)
						local args = table.pack(...)
						for i = 1, args.n do
							args[i] = unwrap(args[i])
						end
						return wrapAll(v(real, table.unpack(args, 1, args.n)))
					end
				end
				return wrapOut(v)
			end,
			__newindex = function(_, k, v)
				if k == "Position" and real:IsA("BasePart") then
					local cf = real.CFrame
					real.CFrame = roblox.CFrame.new(v) * (cf - cf.Position)
					return
				end
				real[k] = unwrap(v)
			end,
		})
	end
	env.wrap = wrap
	local ProxyInstance = { new = function(className, parent)
		local r = I.new(className)
		if parent then
			r.Parent = unwrap(parent)
		end
		return wrap(r)
	end }
	local queue = {}
	local warnings = {}
	env.warnings = warnings
	-- (what breaks inside the server is caught there and warned: printed once here, or a test goes on
	-- with a half-made boss and nobody hears of it)
	local printed = {}
	local function heard(text: string)
		table.insert(warnings, text)
		if string.find(text, ":%d+: ") and not printed[text] then
			printed[text] = true
			print("  [the server broke] " .. text)
		end
	end
	local fakeNow = 1000
	-- (task.wait comes straight back here: a spawned loop that waits for the clock, a watch over the
	-- next 30 seconds say, would never end. One that has waited 200 times in the same moment is set
	-- aside, and goes on as the clock does: env.tick)
	local spawned: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	local waits: { [any]: { at: number, n: number } } = setmetatable({}, { __mode = "k" }) :: any
	local aside: { any } = {}
	Loader.globals = {
		Instance = ProxyInstance, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
		CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
		NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
		ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, PhysicalProperties = roblox.PhysicalProperties,
		TweenInfo = { new = function(...)
			return { ... }
		end },
		warn = function(...)
			local words = {}
			for i = 1, select("#", ...) do
				words[i] = tostring((select(i, ...)))
			end
			heard(table.concat(words, " "))
		end,
		os = setmetatable({ clock = function()
			return fakeNow
		end }, { __index = os }),
		task = {
			spawn = function(f, ...)
				local co = coroutine.create(f)
				spawned[co] = true
				coroutine.resume(co, ...)
				return co
			end,
			defer = function(f, ...)
				f(...)
			end,
			delay = function(t, f, ...)
				table.insert(queue, { t = fakeNow + (t or 0), f = f, args = table.pack(...) })
			end,
			wait = function(t: number?)
				local co = coroutine.running()
				if spawned[co] then
					local w = waits[co]
					if not w or w.at ~= fakeNow then
						w = { at = fakeNow, n = w and w.n // 2 or 0 }
						waits[co] = w
					end
					w.n += 1
					if w.n > 200 then
						w.n = 200
						table.insert(aside, { t = fakeNow + (t or 0), co = co })
						coroutine.yield()
					end
				end
				return 0
			end,
			cancel = function() end,
		},
		Random = { new = function(seed)
			local st = { s = (seed or 7) % 2147483647 + 1 }
			function st:NextNumber(a, b)
				self.s = (self.s * 48271) % 2147483647
				return (a or 0) + self.s / 2147483647 * ((b or 1) - (a or 0))
			end
			function st:NextInteger(a, b)
				return a + math.floor(self:NextNumber() * (b - a + 1))
			end
			return st
		end },
	}
	-- run what's due on the queue (all of it, with no limit: up to `untilT`)
	local function flush(untilT: number?)
		local n = 0
		while #queue > 0 and n < 20000 do
			table.sort(queue, function(a, b)
				return a.t < b.t
			end)
			if untilT and queue[1].t > untilT then
				break
			end
			local job = table.remove(queue, 1)
			-- (and where: which line of whose code)
			local ok, err = xpcall(job.f, function(e: any): string
				return tostring(e) .. " <- " .. string.gsub(string.sub(debug.traceback("", 2), 1, 420), "%s+", " ")
			end, table.unpack(job.args, 1, job.args.n))
			if not ok then
				heard("delayed job failed: " .. tostring(err))
			end
			n += 1
		end
	end
	env.flush = function()
		flush(nil)
	end
	-- (what os.clock says to the game's own code. The machine's clock has nothing to do with it)
	env.clock = function(): number
		return fakeNow
	end

	local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
	env.shared = shared
	process.env.LIFESIM_PACK = "BitLeveling"
	local Config = Loader.require(shared.Config)
	Config.pack = "BitLeveling"
	Config.hunterLive = Config.hunterLive or {}
	Config.hunterLive.civilians = opts.civilians or 2
	Config.hunterLive.firstDelay = opts.firstDelay or 1e9
	local Engine = Loader.require(shared.Engine)
	local pack = Loader.pack(shared)
	local sim = Engine.Sim.new(pack)
	env.Config, env.Engine, env.pack, env.sim = Config, Engine, pack, sim

	local rsReal = I.new("Folder")
	local remotes = I.new("Folder")
	remotes.Name = "Remotes"
	Loader.attach(shared, "Remotes", wrap(remotes)) -- (or a kill's own FX fails and that step of the monsters with it)
	local wsReal = I.new("Workspace")
	env.workspace = wrap(wsReal)
	local players = {}
	for i = 1, opts.players or 1 do
		local attributes: { [string]: any } = {}
		table.insert(players, { SetAttribute = function(_, k, v)
			attributes[k] = v
		end, GetAttribute = function(_, k)
			return attributes[k]
		end, UserId = 700 + i, Name = "Hunter" .. i, DisplayName = "Hunter " .. i, Parent = wsReal, Character = nil, IsFriendsWith = function()
			return false
		end, RequestStreamAroundAsync = function() end, Kick = function() end })
	end
	env.players = players
	local heartbeat = nil
	env.extraBeats = {}
	local function serviceProxy(real: any, extra: any): any
		local proxy = setmetatable({}, { __index = function(_, k)
			if extra[k] ~= nil then
				return extra[k]
			end
			local v = real[k]
			if type(v) == "function" then
				-- (what a service hands back is proxied like everything else: a Part's Position)
				return function(_, ...)
					local args = table.pack(...)
					for i = 1, args.n do
						args[i] = unwrap(args[i])
					end
					return wrapAll(v(real, table.unpack(args, 1, args.n)))
				end
			end
			return wrapOut(v)
		end })
		REAL[proxy] = real
		return proxy
	end
	local guidN = 0
	local services = {
		-- (a part that glides: it is where it is going at once)
		TweenService = { Create = function(_, on, _info, props)
			return { Cancel = function() end, Pause = function() end, Completed = signal, Play = function()
				for k, v in props do
					on[k] = v
				end
			end }
		end },
		Players = { GetPlayers = function()
			return table.clone(players)
		end, GetPlayerByUserId = function(_, uid)
			for _, p in players do
				if p.UserId == uid then
					return p
				end
			end
			return nil
		end, PlayerRemoving = signal, PlayerAdded = signal },
		ReplicatedStorage = serviceProxy(rsReal, { WaitForChild = function()
			return shared
		end, FindFirstChild = function(_, name)
			return if name == "LifeSim" then shared else nil
		end }),
		RunService = { Heartbeat = { Connect = function(_, fn)
			-- (a test that installs more after the live city sets env.holdHeartbeat: what connects
			-- then runs beside the city's own heartbeat instead of replacing it)
			if env.holdHeartbeat then
				table.insert(env.extraBeats, fn)
			else
				heartbeat = fn
			end
			return { Disconnect = function() end }
		end }, Stepped = signal, RenderStepped = signal, IsStudio = function()
			return false
		end, IsServer = function()
			return true
		end },
		InsertService = {},
		TextService = {},
		Debris = { AddItem = function() end },
		HttpService = { GenerateGUID = function()
			guidN += 1
			return string.format("{00000000-0000-0000-0000-%012d}", guidN)
		end, JSONEncode = function(_, v)
			return require("@lune/serde").encode("json", v)
		end, JSONDecode = function(_, s)
			return require("@lune/serde").decode("json", s)
		end },
		PhysicsService = { RegisterCollisionGroup = function() end, CollisionGroupSetCollidable = function() end, IsCollisionGroupRegistered = function()
			return true
		end },
		CollectionService = { AddTag = function() end, GetTagged = function()
			return {}
		end, HasTag = function()
			return false
		end, GetInstanceAddedSignal = function()
			return signal
		end },
		Workspace = serviceProxy(wsReal, { Raycast = function(_, from, dir)
			-- (nothing is ever in the way, and there is no floor, unless a check says so: env.ray)
			return if env.ray then env.ray(from, dir) else nil
		end, GetServerTimeNow = function()
			return fakeNow
		end, GetPartBoundsInRadius = function()
			return {}
		end, GetPartBoundsInBox = function()
			return {}
		end, StreamingEnabled = false }),
	}
	if opts and opts.cframe then
		Loader.globals.CFrame = require("./cframe") -- (Lune's own lookAt faces backwards)
	end
	Loader.globals.game = { GetService = function(_, name)
		return services[name] or {}
	end, ReplicatedStorage = services.ReplicatedStorage }
	Loader.globals.workspace = services.Workspace
	Loader.globals.RaycastParams = { new = function()
		return { AddToFilter = function() end }
	end }
	Loader.globals.OverlapParams = { new = function()
		return {}
	end }
	local server = Loader.preload(Loader.node("src/server", "Server", nil))
	env.server = server

	local sessions, lives = {}, {}
	local sessionsByPlayer = {}
	local pushed = {}
	env.pushed = pushed
	local function newLife(seed: number?): any
		local life = sim:newLife({ seed = seed or 4242, birthEra = "first_gen" })
		life.pending = nil
		return life
	end
	env.newLife = newLife
	for i, p in players do
		local life = newLife(77 + i)
		lives[i] = life
		-- (the client says when the opening is over: the city only spawns a Hunter after it)
		local session = { profile = { Data = { life = life } }, player = p, openingFinished = true }
		sessions[i] = session
		sessionsByPlayer[p] = session
	end
	env.sessions, env.lives = sessions, lives
	local S = {
		Content = pack, sim = sim, Engine = Engine, Config = Config, handlers = {},
		sessions = sessionsByPlayer,
		pushTo = function(p, payload)
			table.insert(pushed, { player = p, payload = payload })
		end,
		lifeResponse = function()
			return { ok = true }
		end,
	}
	-- (a player guild's name: Roblox's filter lets everything through, and the list of names taken
	-- is a table here. tests/guild_logo_check makes both of them say no, or nothing)
	S.filterText = function(_, text)
		return text
	end
	env.guildNames = {}
	S.guildStore = function()
		return { UpdateAsync = function(_, key, fn)
			local new = fn(env.guildNames[key])
			env.guildNames[key] = if new ~= nil then new else env.guildNames[key]
			return new
		end, GetAsync = function(_, key)
			return env.guildNames[key]
		end, RemoveAsync = function(_, key)
			env.guildNames[key] = nil
		end }
	end
	env.S = S
	-- a session's life, swapped for another
	function env.setLife(i: number, life: any)
		lives[i] = life
		sessions[i].profile.Data.life = life
	end
	function env.tick(dt: number?)
		fakeNow += dt or 0.1
		flush(fakeNow)
		if #aside > 0 then
			local due = aside
			aside = {}
			for _, w in due do
				if w.t > fakeNow then
					table.insert(aside, w)
				else
					local ok, err = coroutine.resume(w.co)
					if not ok then
						heard("a waiting thread failed: " .. tostring(err))
					end
				end
			end
		end
		if heartbeat then
			local ok, err = pcall(heartbeat, dt or 0.1)
			if not ok then
				heard("heartbeat failed: " .. tostring(err))
			end
		end
		for _, fn in env.extraBeats do
			pcall(fn, dt or 0.1)
		end
	end
	function env.advance(seconds: number)
		local t = 0
		while t < seconds do
			env.tick(0.25)
			t += 0.25
		end
	end
	function env.now(): number
		return fakeNow
	end
	function env.install()
		local Live = Loader.require(server.HunterLive)
		local ok, err = pcall(Live.install, S)
		return ok, err
	end
	return env
end

return LiveRig
