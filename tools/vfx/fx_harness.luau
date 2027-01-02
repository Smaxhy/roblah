--[[
	THE EFFECTS ON A CLOCK, OFFLINE: the real client effect code (CombatFx, SkillFx, WeaponFx,
	FxPieces, FxSprites, FxTextures, PostFx) loaded on @lune/roblox instances with the services
	stubbed and a clock the caller moves by hand, so a move can be played, stepped to any instant,
	dumped (for tools/vfx/render_fx.py), measured and checked for what it leaves behind.

		local H = require("../tools/vfx/fx_harness")      (from tests/) or "./fx_harness" (tools/vfx)
		local h = H.new({ tier = "high" | "base" | "low", root = "" (another checkout's dir/), })
		h.CombatFx, h.SkillFx, h.WeaponFx, h.FxPieces, h.Abilities, h.R6Rig
		h.advance(t)      run the clock to t (delayed tasks, tweens, CombatFx's jobs, Debris)
		h.now()           the clock
		h.reset()         put everything back between scenes (and the clock to 0)
		h.live()          what is out right now: { parts, beams, emitters, lights, sprites, planes,
		                  pooledOut, rigs, lightsOn, highlights, loose = instances not handed to Debris }
		h.dump(tag)       the frame as tools/vfx/render_fx.py reads it
		h.faults          (opts.strict) what Roblox would have refused, or taken and drawn nothing of:
		                  { "what" = { n, where } }; h.where names what is being drawn
		h.rec             the recorder: every instance made, particle
		                  emitted and CombatFx call, with the primitive and the phase that made it

	Lune quirks handled here: a part's Position doesn't move it (its CFrame is set instead), an
	attachment's Position and CFrame are kept in step, and CFrame.lookAt is Roblox's own.
]]
local roblox = require("@lune/roblox")
local Loader = require("../../tests/loader")

local H = {}

-- the primitives a stack walk names a layer after (SkillFx's own)
local GENERIC = {
	part = true, emitter = true, emit = true, burst = true, light = true, flare = true, pin = true, beamPair = true,
	fadeBeam = true, tween = true, ns2 = true, texOf = true, Q = true, root = true, crowded = true, sound = true, shake = true,
	newPart = true, tweenPart = true, livePart = true, wrapCall = true, record = true, stackOf = true,
}

local WRITES = { n = 0 }
H.writes = WRITES -- (properties set so far: tools/vfx/ult_cost)
H.steps = {} :: any
function H.new(opts: any?)
	local O = opts or {}
	local ROOT = O.root or ""
	if ROOT ~= "" and string.sub(ROOT, -1) ~= "/" then
		ROOT ..= "/"
	end
	local h: any = {}
	h.livePlayer = O.livePlayer -- (one player table the modules keep: set its Character as you go)
	local REAL = setmetatable({}, { __mode = "k" })
	local function unwrap(v)
		return REAL[v] or v
	end
	local now = 0
	local queue = {}
	local tweens = {}
	local debris = {} -- { at, inst }
	local debrisd = setmetatable({}, { __mode = "k" })
	local signal = { Connect = function()
		return { Disconnect = function() end, Connected = true }
	end, Wait = function()
		return 0 -- (work spread over frames is done at once here)
	end }

	-- (RunService's: called once a step, so what runs on its own connection moves too)
	local frames: { [any]: (number) -> () } = {}
	local frameSignal = { Connect = function(_, f)
		local c = { Connected = true }
		frames[c] = f
		c.Disconnect = function()
			frames[c] = nil
			c.Connected = false
		end
		return c
	end }

	-- ── the recorder ──
	h.heartbeat = signal
	local rec: any = { on = false, depth = 0, events = {}, phaseOf = nil, layerOf = nil }
	h.rec = rec
	-- (an anonymous function is named after the definition it sits in: E.cleave, SHAPES.pillar)
	local defsOf: { [string]: { any } } = {}
	local function enclosing(source: string, line: number): string?
		local defs = defsOf[source]
		if not defs then
			defs = {}
			local path = string.match(source, "([%w_%./%-]*src/client/[%w_]+%.luau)")
			local okR, text = pcall(function()
				return require("@lune/fs").readFile(path)
			end)
			if okR and text then
				local n = 0
				for l in string.gmatch(text .. "\n", "([^\n]*)\n") do
					n += 1
					local name = string.match(l, "^E%.([%w_]+)%s*=%s*function") or string.match(l, "^SHAPES%.([%w_]+)%s*=%s*function")
					if name then
						name = (if string.sub(l, 1, 1) == "E" then "E." else "SHAPES.") .. name
					else
						name = string.match(l, "^local function ([%w_]+)") or string.match(l, "^function [%w_]+[%.:]([%w_]+)") or string.match(l, "^([%w_]+)%.([%w_]+)%s*=%s*function")
					end
					if name then
						table.insert(defs, { line = n, name = name })
					end
				end
			end
			defsOf[source] = defs
		end
		local best = nil
		for _, d in defs do
			if d.line <= line then
				best = d.name
			else
				break
			end
		end
		return best
	end
	local function stackOf(): (string?, string?, string)
		-- (the innermost named primitive in an effect module, the phase its callers say, and
		-- whether it's one of the beats every move shares or the move's own drawing)
		local prim, phase, ctx = nil, nil, "own"
		for level = 3, 60 do
			local s, line, name = debug.info(level, "sln")
			if s == nil then
				break
			end
			if string.find(s, "client/SkillFx", 1, true) or string.find(s, "client/WeaponFx", 1, true) then
				local mod = if string.find(s, "SkillFx", 1, true) then "SkillFx" else "WeaponFx"
				if name == "impactBeat" or name == "flourish" or name == "hitAll" then
					phase = phase or "impact"
				elseif name == "releaseBeat" then
					phase = phase or "release"
				elseif name == "cast" and mod == "SkillFx" then
					phase = phase or "windup"
				end
				if name == "impactBeat" or name == "releaseBeat" or name == "cinematic" or (name == "cast" and mod == "SkillFx") then
					ctx = "beat"
				end
				if not prim and not GENERIC[name or ""] then
					prim = mod .. "." .. (if name and name ~= "" then name else (enclosing(s, line) or "line" .. tostring(line)))
				end
			end
		end
		return prim, phase, ctx
	end
	rec.stackOf = stackOf
	local function record(kind: string, n: number, src: string?, phase: string?)
		if not rec.on then
			return
		end
		local layer = rec.layerOf and rec.layerOf()
		local ctx = "own"
		if layer then
			src, phase, ctx = "layer:" .. layer.kind, layer.phase, "recipe"
		elseif rec.cur then
			src, phase, ctx = rec.cur.src, rec.cur.phase or phase, rec.cur.ctx or "own"
		elseif not src then
			local p, ph, c = stackOf()
			src, phase, ctx = p or "other", phase or ph, c
		end
		table.insert(rec.events, { t = now, kind = kind, n = n, src = src, phase = phase, ctx = ctx })
	end
	rec.record = record

	-- (the bursts emitted, for h.dump: each with its emitter's numbers, as tools/vfx/flash_sheet
	-- records them, while h.capture is on)
	h.bursts, h.scene, h.capture = {}, 0, false
	local function seq(s)
		local out = {}
		for _, k in s.Keypoints do
			table.insert(out, { k.Time, k.Value })
		end
		return out
	end
	local function cseq(s)
		local out = {}
		for _, k in s.Keypoints do
			table.insert(out, { k.Time, k.Value.R, k.Value.G, k.Value.B })
		end
		return out
	end
	h.seq, h.cseq = seq, cseq
	local function burstOf(pe, n)
		local p = pe.Parent
		local cf, size = roblox.CFrame.new(), roblox.Vector3.one
		if p and p:IsA("Attachment") and p.Parent and p.Parent:IsA("BasePart") then
			cf, size = p.Parent.CFrame * p.CFrame, p.Parent.Size
		elseif p and p:IsA("BasePart") then
			cf, size = p.CFrame, p.Size
		end
		local okF, flip = pcall(function()
			return pe.FlipbookLayout.Name
		end)
		table.insert(h.bursts, {
			scene = h.scene, n = n or 1, cf = { cf:GetComponents() }, box = { size.X, size.Y, size.Z },
			tex = pe.Texture, color = cseq(pe.Color), size = seq(pe.Size), transp = seq(pe.Transparency),
			life = { pe.Lifetime.Min, pe.Lifetime.Max }, speed = { pe.Speed.Min, pe.Speed.Max },
			spread = { pe.SpreadAngle.X, pe.SpreadAngle.Y }, accel = { pe.Acceleration.X, pe.Acceleration.Y, pe.Acceleration.Z },
			drag = pe.Drag, dir = pe.EmissionDirection.Name, orient = pe.Orientation.Name, light = pe.LightEmission,
			bright = pe.Brightness, shape = pe.Shape.Name, inout = pe.ShapeInOut.Name, squash = seq(pe.Squash),
			flip = if okF then flip else "OneByOne", emitted = now, rot = { pe.Rotation.Min, pe.Rotation.Max }, spin = { pe.RotSpeed.Min, pe.RotSpeed.Max }, zo = pe.ZOffset,
		})
	end
	local STUB = {
		Emit = function(pe, count)
			record("particles", count or 1)
			if h.capture then
				pcall(burstOf, pe, count)
			end
			if h.onEmit then
				h.onEmit(pe, count)
			end
		end,
		BulkMoveTo = function(_, parts, cfs)
			for i, p in parts do
				unwrap(p).CFrame = cfs[i]
			end
		end,
		GetPlayingAnimationTracks = function()
			return {}
		end,
	}
	-- ── what Roblox refuses, or takes and draws nothing of (opts.strict) ──
	h.faults, h.where, h.past = {}, "", 0
	local function fault(what: string)
		local f = h.faults[what]
		if f then
			f.n += 1
		else
			h.faults[what] = { n = 1, where = h.where, trace = debug.traceback("", 2) }
		end
	end
	h.fault = fault
	local bornAt = setmetatable({}, { __mode = "k" })
	local puffs: { any } = {}
	local function holder(p: any): boolean
		return p ~= nil and (p:IsA("BasePart") or p.ClassName == "Terrain")
	end
	local function badSeq(list: any): string?
		if type(list) ~= "table" then
			return nil
		elseif #list < 2 or #list > 20 then
			return "has " .. #list .. " points"
		elseif list[1].Time ~= 0 or math.abs(list[#list].Time - 1) > 1e-6 then
			return "doesn't run from 0 to 1"
		end
		for i = 2, #list do
			if list[i].Time < list[i - 1].Time then
				return "goes back in time"
			end
		end
		return nil
	end
	local function strictSeq(kind: any, name: string): any
		return setmetatable({ new = function(a, b)
			local why = badSeq(a)
			if why then
				fault("a " .. name .. " that " .. why)
				error(name .. " " .. why, 2)
			end
			if type(a) == "number" and (a ~= a or (b and b ~= b)) then
				fault("a " .. name .. " of no number")
			end
			return if b ~= nil then kind.new(a, b) else kind.new(a)
		end }, { __index = kind })
	end
	local function strictRange(a: number, b: number?)
		if b and b < a then
			fault("a NumberRange whose end is under its start")
			error("NumberRange: invalid range", 2)
		end
		return roblox.NumberRange.new(a, b or a)
	end
	if O.strict then
		local emit = STUB.Emit
		STUB.Emit = function(pe, count)
			local p = pe.Parent
			local at = if p and p:IsA("Attachment") then p.Parent else p
			if not holder(at) then
				fault("an emitter told to Emit on a " .. (if at then at.ClassName else "nothing"))
			elseif not pe:IsDescendantOf(h.workspace) then
				fault("an emitter told to Emit out of the world")
			end
			if h.past + now - (bornAt[pe] or -9) < 0.03 then
				fault("an emitter told to Emit in the frame it was made")
			end
			if (count or 1) < 1 then
				fault("an emitter told to Emit nothing")
			end
			table.insert(puffs, { pe = pe, t = now, life = pe.Lifetime.Min, src = string.match(pe.Texture, "([%w_]+)%.%w+$") or pe.Name })
			return emit(pe, count)
		end
	end
	-- (what is out: its ends in the world, its places numbers, what was puffed not swept away under it)
	function h.survey()
		local function off(cf): boolean
			local p = cf.Position
			return p.X ~= p.X or p.Y ~= p.Y or p.Z ~= p.Z or math.abs(p.X) > 1e6 or cf.LookVector.X ~= cf.LookVector.X
		end
		for _, d in h.workspace:GetDescendants() do
			if d:IsA("Beam") then
				if d.Enabled then
					local a, b = d.Attachment0, d.Attachment1
					if not (a and b and holder(a.Parent) and holder(b.Parent) and a:IsDescendantOf(h.workspace) and b:IsDescendantOf(h.workspace)) then
						fault("a beam without its two ends in the world")
					elseif off(a.CFrame) or off(b.CFrame) then
						fault("a beam whose end is nowhere")
					end
					if d.Width0 ~= d.Width0 or d.Width1 ~= d.Width1 then
						fault("a beam of no width")
					end
				end
			elseif d:IsA("BasePart") then
				if off(d.CFrame) then
					fault("a part that is nowhere (" .. d.Name .. ")")
				end
			elseif d:IsA("Attachment") then
				if not holder(d.Parent) then
					fault("an attachment on a " .. d.Parent.ClassName)
				end
			elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("PointLight") then
				local p = d.Parent
				if not (p:IsA("Attachment") or holder(p)) then
					fault("a " .. d.ClassName .. " on a " .. p.ClassName)
				end
			end
		end
		for i = #puffs, 1, -1 do
			local q = puffs[i]
			if now >= q.t + q.life * 0.6 then
				table.remove(puffs, i)
			else
				local ok, there = pcall(function()
					return q.pe:IsDescendantOf(h.workspace)
				end)
				if not ok or not there then
					fault("particles swept away before they were seen (" .. q.src .. ")")
					table.remove(puffs, i)
				end
			end
		end
	end
	-- (GetPropertyChangedSignal: whoever listens is told, by a write, a tween or a BulkMoveTo)
	local heard: { [any]: { [string]: { (any) -> () } } } = setmetatable({}, { __mode = "k" }) :: any
	local function changed(real: any, key: string)
		local list = heard[real] and heard[real][key]
		for _, f in list or {} do
			local ok, err = pcall(f)
			if not ok and h.onError then
				h.onError(err)
			end
		end
	end
	-- (opts.floor: the stage has a floor at 0 that can be felt for)
	STUB.Raycast = if O.floor then function(_, from, way)
		return if from.Y >= 0 and from.Y + way.Y <= 0 then { Position = roblox.Vector3.new(from.X, 0, from.Z), Normal = roblox.Vector3.yAxis, Distance = from.Y, Material = roblox.Enum.Material.Slate } else nil
	end else nil
	STUB.GetServerTimeNow = function()
		return h.past + h.now()
	end
	-- (nothing on this stage changes an attribute behind the effects' back)
	STUB.GetAttributeChangedSignal = function()
		return {
			Connect = function()
				return { Disconnect = function() end, Connected = true }
			end,
		}
	end
	STUB.GetPropertyChangedSignal = function(real, key)
		return { Connect = function(_, f)
			heard[real] = heard[real] or {}
			local list = heard[real][key] or {}
			heard[real][key] = list
			table.insert(list, f)
			return { Connected = true, Disconnect = function()
				local i = table.find(list, f)
				if i then
					table.remove(list, i)
				end
			end }
		end }
	end
	local wrap
	local function set(real: any, k: any, v: any)
		if k == "Position" and real:IsA("BasePart") then
			real.CFrame = roblox.CFrame.new(unwrap(v)) * (real.CFrame - real.CFrame.Position)
			return
		end
		if real:IsA("Attachment") then
			if k == "Position" then
				real.CFrame = roblox.CFrame.new(unwrap(v)) * (real.CFrame - real.CFrame.Position)
			elseif k == "CFrame" then
				real.Position = unwrap(v).Position
			end
		end
		real[k] = unwrap(v)
		changed(real, k)
		if h.onSet then
			h.onSet(real, k)
		end
	end
	local function wrapOut(v)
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
	-- (one comparison for every stand-in: Luau only calls __eq when both sides share it)
	local function same(a, b)
		return unwrap(a) == unwrap(b)
	end
	function wrap(real)
		local proxy = {}
		REAL[proxy] = real
		return setmetatable(proxy, {
			__eq = same,
			__index = function(_, k)
				if k == "Position" and real:IsA("BasePart") then
					return real.CFrame.Position
				elseif k == "WorldPosition" and real:IsA("Attachment") and real.Parent then
					return (real.Parent.CFrame * real.CFrame).Position
				end
				-- (a thing that is gone can still be read in Roblox, it only has no parent any more;
				-- Lune raises for all of it, so it is taken apart by hand)
				if k == "Destroy" then
					return function()
						for _, d in real:GetDescendants() do
							d.Parent = nil
						end
						real.Parent = nil
					end
				end
				local ok, v = pcall(function()
					return real[k]
				end)
				if not ok then
					if STUB[k] then
						return function(_, ...)
							return STUB[k](real, ...)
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
						return wrapOut(v(real, table.unpack(args, 1, args.n)))
					end
				end
				return wrapOut(v)
			end,
			__newindex = function(_, k, v)
				WRITES.n += 1
				local ok, err = pcall(set, real, k, v)
				-- (Roblox lets you write to what has been destroyed, all but its Parent: nothing happens)
				if not ok and (k == "Parent" or not string.find(tostring(err), "has been destroyed", 1, true)) then
					error(err, 2)
				end
			end,
		})
	end
	h.wrap, h.unwrap = wrap, unwrap
	local KIND = { Part = "part", MeshPart = "part", WedgePart = "part", Beam = "beam", ParticleEmitter = "emitter", Trail = "trail",
		PointLight = "light", SpotLight = "light", SurfaceLight = "light", Highlight = "highlight" }
	local ProxyInstance = { new = function(className, parent)
		local r = roblox.Instance.new(className)
		-- (standing still until something sets it: Lune knows no default for a body's speed and raises)
		if r:IsA("BasePart") then
			(r :: any).AssemblyLinearVelocity = roblox.Vector3.zero
		end
		if parent then
			r.Parent = unwrap(parent)
		end
		if KIND[className] and rec.on and rec.depth == 0 then
			record(KIND[className], 1)
		end
		bornAt[r] = h.past + now
		if h.onSet then
			h.onSet(r, "new")
		end
		return wrap(r)
	end }

	local workspace = roblox.Instance.new("Folder")
	workspace.Name = "Workspace"
	local camera = roblox.Instance.new("Camera")
	camera.Parent = workspace
	local okL, lighting = pcall(roblox.Instance.new, "Lighting")
	if not okL then
		lighting = roblox.Instance.new("Folder")
	end
	lighting.Name = "Lighting"
	h.workspace, h.camera, h.lighting = workspace, camera, lighting
	local shared = Loader.preload(Loader.node(ROOT .. "src/shared", "LifeSim", nil))
	local function editableImage(size)
		return { Size = size, WritePixelsBuffer = function() end, Destroy = function() end }
	end
	local AssetService = { CreateEditableImage = function(_, o)
		if O.noImages then
			error("EditableImage not allowed")
		end
		return editableImage(o.Size)
	end, CreateEditableMesh = function()
		if O.noImages then
			error("EditableMesh not allowed")
		end
		if O.meshRoom and not O.meshRoom() then
			return nil -- (no memory left for one: what Roblox gives then)
		end
		local n = 0
		local function id()
			n += 1
			return n
		end
		return { AddVertex = id, AddNormal = id, AddColor = id, AddTriangle = id, SetFaceNormals = function() end, SetFaceColors = function() end, SetPosition = function() end, Destroy = function() end }
	end, CreateMeshPartAsync = function()
		if O.meshWait then
			O.meshWait()
		end
		return ProxyInstance.new("MeshPart")
	end, CreateDataModelContentAsync = function(_, c)
		return { Name = "Success", object = c }
	end }
	local lookAt = function(at, target, up)
		up = up or roblox.Vector3.new(0, 1, 0)
		local d = target - at
		if d.Magnitude < 1e-6 then
			return roblox.CFrame.new(at)
		end
		local look = d.Unit
		local right = look:Cross(up)
		if right.Magnitude < 1e-6 then
			right = look:Cross(roblox.Vector3.new(0, 0, 1))
		end
		right = right.Unit
		return roblox.CFrame.fromMatrix(at, right, right:Cross(look), -look)
	end
	local CF = setmetatable({ lookAt = lookAt }, { __index = roblox.CFrame })
	h.lookAt = lookAt
	local touch = O.tier == "low"
	-- A TASK ON THE SIDE runs at once, and a short wait in it is over at once, as it always was here. But one that waits
	-- on and on (a loop that lasts as long as a form does: client/FormSfx) hung the test for good: from its fortieth wait
	-- in the same moment such a task waits in the test's own time
	local sides: { [thread]: { at: number, n: number } } = setmetatable({}, { __mode = "k" }) :: any
	local function go(co: thread, ...)
		local ok, e = coroutine.resume(co, ...)
		if not ok then
			error(e, 0)
		end
	end
	local function side(f, ...)
		local co = coroutine.create(f)
		sides[co] = { at = now, n = 0 }
		go(co, ...)
		return co
	end
	local function pause(t: number?): number
		local mine = sides[coroutine.running()]
		if not mine then
			return 0
		end
		if mine.at ~= now then
			mine.at, mine.n = now, 0
		end
		mine.n += 1
		if mine.n < 40 then
			return 0
		end
		local n = math.max(tonumber(t) or 0, 1 / 20)
		table.insert(queue, { at = now + n, f = go, args = table.pack(coroutine.running(), n) })
		return coroutine.yield()
	end
	Loader.globals = {
		-- (sounds: client/WorldSfx loads too, for a check to listen in on)
		Random = if O.sounds or O.random then { new = function()
			return { NextNumber = function(_, a, b)
				return (a or 0) + math.random() * ((b or 1) - (a or 0))
			end, NextInteger = function(_, a, b)
				return math.random(a, b)
			end, NextUnitVector = function()
				local v = roblox.Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
				return if v.Magnitude > 0.01 then v.Unit else roblox.Vector3.yAxis
			end }
		end } else nil,
		Instance = ProxyInstance, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
		CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Rect = roblox.Rect,
		NumberSequence = if O.strict then strictSeq(roblox.NumberSequence, "NumberSequence") else roblox.NumberSequence,
		NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = if O.strict then { new = strictRange } else roblox.NumberRange,
		ColorSequence = if O.strict then strictSeq(roblox.ColorSequence, "ColorSequence") else roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
		Content = { fromObject = function(o)
			return { object = o }
		end },
		-- (the modules' clock never goes back, though a scene's own starts at 0 again)
		os = { clock = function()
			return h.past + now
		end, time = os.time, date = os.date },
		warn = function(...)
			if h.onWarn then
				h.onWarn(table.concat({ ... }, " "))
			end
		end,
		TweenInfo = { new = function(t, s, d, _r, _rev, delay)
			return { t = t or 1, style = s, dir = d, delay = delay or 0 }
		end },
		task = {
			delay = function(t, f, ...)
				table.insert(queue, { at = now + (t or 0), f = f, args = table.pack(...) })
			end,
			spawn = function(f, ...)
				return side(f, ...)
			end,
			defer = function(f, ...)
				return side(f, ...)
			end,
			wait = function(t)
				return pause(t)
			end,
		},
		game = { GetService = function(_, name)
			if name == "Workspace" then
				local w = wrap(workspace)
				local it = setmetatable({}, { __eq = same, __index = function(_, k)
					if k == "CurrentCamera" then
						return wrap(camera)
					end
					return w[k]
				end })
				REAL[it] = workspace -- (so it can be asked for by name: thing:IsDescendantOf(Workspace))
				return it
			elseif name == "Lighting" then
				return wrap(lighting)
			elseif name == "CollectionService" then
				-- (nothing in these little scenes carries a tag)
				return { GetTagged = function()
					return {}
				end, GetInstanceAddedSignal = function()
					return signal
				end, GetInstanceRemovedSignal = function()
					return signal
				end, HasTag = function()
					return false
				end, AddTag = function() end, RemoveTag = function() end }
			elseif name == "AssetService" then
				return AssetService
			elseif name == "UserInputService" then
				return setmetatable({}, { __index = function(_, k)
					if k == "TouchEnabled" then
						return touch
					elseif k == "KeyboardEnabled" then
						return not touch
					end
					return nil
				end })
			elseif name == "ReplicatedStorage" then
				return { WaitForChild = function()
					return shared
				end }
			elseif name == "RunService" then
				return { RenderStepped = frameSignal, Heartbeat = signal, BindToRenderStep = function(_, n, prio, f)
					H.steps[n] = { prio, f } -- (never run by themselves: tests/camera_far_check does)
				end, UnbindFromRenderStep = function(_, n)
					H.steps[n] = nil
				end, IsStudio = function()
					return false
				end }
			elseif name == "Players" then
				-- (h.player: a stand-in for you, { Character = rig, UserId = 1 }; nil: nobody)
				if h.player and not h.livePlayer and h.player.FindFirstChildOfClass == nil then
					h.gui = h.gui or roblox.Instance.new("Folder")
					h.player.FindFirstChildOfClass = function()
						return wrap(h.gui)
					end
				end
				return { LocalPlayer = if h.livePlayer then h.livePlayer else h.player, GetPlayers = function()
					return h.players or if h.player then { h.player } else {} -- (h.players: more than one)
				end, GetPlayerByUserId = function(_, id)
					return if h.player and id == 1 then h.player else nil
				end }
			elseif name == "Debris" then
				return { AddItem = function(_, inst, t)
					local real = unwrap(inst)
					debrisd[real] = true
					table.insert(debris, { at = now + (t or 10), inst = real })
				end }
			elseif name == "TweenService" then
				return { Create = function(_, inst, info, goals)
					local real = unwrap(inst)
					local from = {}
					for k in goals do
						from[k] = real[k]
					end
					local tw = { real = real, from = from, goals = goals, t0 = now + (info.delay or 0), d = math.max(1e-3, info.t or 1) }
					return { Play = function()
						table.insert(tweens, tw)
					end, Cancel = function()
						tw.dead = true
					end, Completed = signal }
				end }
			end
			return {}
		end },
	}
	Loader.globals.workspace = Loader.globals.game:GetService("Workspace") -- (Roblox's own short name for it)
	local client = Loader.preload(Loader.node(ROOT .. "src/client", "Client", nil))
	h.client, h.shared = client, shared
	local function optional(name: string): any
		-- (name: a module of src/client, or "UI/Name")
		local node = client
		for step in string.gmatch(name, "[^/]+") do
			node = node and node:FindFirstChild(step)
		end
		if not node then
			return nil
		end
		local ok, m = pcall(Loader.require, node)
		if not ok then
			h.unloaded = h.unloaded or {}
			h.unloaded[name] = tostring(m)
		end
		return if ok then m else nil
	end
	h.optional = optional
	h.wrap = wrap
	local CombatFx = Loader.require(client.CombatFx)
	local SkillFx = Loader.require(client.SkillFx)
	local WeaponFx = Loader.require(client.WeaponFx)
	local okCW, CombatWorld = pcall(Loader.require, client.CombatWorld)
	h.CombatFx, h.SkillFx, h.WeaponFx = CombatFx, SkillFx, WeaponFx
	h.CombatWorld = if okCW then CombatWorld else nil
	h.FxPieces = optional("FxPieces")
	h.FxSprites = optional("FxSprites")
	h.PostFx = optional("PostFx")
	h.GemMesh = optional("GemMesh")
	h.Abilities = Loader.require(shared.Hunter.Abilities)
	h.R6Rig = Loader.require(shared.Hunter.R6Rig)
	h.Subclasses = Loader.require(shared.Hunter.Subclasses)
	-- (only for who asks: a module loaded here keeps this harness's own instances, and a test that builds real ones
	-- after it would get them mixed)
	h.monsterKit = function()
		local ok, m = pcall(Loader.require, shared.Hunter.MonsterKit)
		return if ok then m else nil
	end

	-- the effects' folder, the tier, and the modules started as the client starts them
	local fxRoot = roblox.Instance.new("Folder")
	fxRoot.Name = "Fx"
	fxRoot.Parent = workspace
	h.fxRoot = fxRoot
	if O.tier then
		CombatFx.forceTier = O.tier
	end
	pcall(CombatFx.refresh)
	CombatFx.init({ root = wrap(fxRoot), me = 1 })
	if h.CombatWorld then
		pcall(h.CombatWorld.init, { root = wrap(fxRoot) })
	end
	h.casterModel = nil
	h.shaken = 0
	SkillFx.init({ root = wrap(fxRoot), me = 1, shake = function(_at, amount)
		h.shaken = math.max(h.shaken, amount or 0)
		record("shake", 1)
	end, sound = function()
		return true
	end, characterOf = function()
		return h.casterModel
	end })
	WeaponFx.parent = wrap(fxRoot)

	-- every CombatFx draw call is one layer of whatever called it (its own pieces counted as the
	-- pooled parts, sprites, planes, rigs and lights it took)
	local CAMERA = { shake = true, shakeAt = true, punch = true, hitstop = true, slowmo = true, screenFlash = true, impactFrame = true, tint = true, vignette = true }
	local VISUAL = {
		"coreFlash", "shockRing", "needles", "glyph", "gather", "charge", "motes", "crystals", "elementBurst", "decal", "light", "spotBurst",
		"puff", "emitAt", "slashArc", "streak", "bolt", "sphere", "debris", "shards", "dust", "groundRing", "flash", "afterimage", "dash",
		"impact", "flourish", "cinematic", "distortion", "glowAt", "sparkSpray", "smokePuff", "dustKick", "ringPlane", "spriteTrail",
		"livePart", "tweenPart", "flashModel", "sparks", "windup",
	}
	local function pieces(): number
		local ok, c = pcall(CombatFx.counts)
		if not ok then
			return 0
		end
		return (c.parts or 0) + (c.sprites or 0) + (c.planes or 0) + (c.rigsBusy or 0) + (c.lightsOn or 0) + (c.spotsOn or 0)
	end
	h.pieces = pieces
	local function wrapCall(name: string, fn: any)
		return function(...)
			if not rec.on or rec.depth > 0 then
				rec.depth += 1
				local r = table.pack(pcall(fn, ...))
				rec.depth -= 1
				if not r[1] then
					error(r[2], 0)
				end
				return table.unpack(r, 2, r.n)
			end
			local layer = rec.layerOf and rec.layerOf()
			local src, phase, ctx
			if layer then
				src, phase, ctx = "layer:" .. layer.kind, layer.phase, "recipe"
			else
				local _, ph, c = stackOf()
				src, phase, ctx = "CombatFx." .. name, ph, c
			end
			local before = pieces()
			rec.cur = { src = src, phase = phase, ctx = ctx }
			rec.depth += 1
			local r = table.pack(pcall(fn, ...))
			rec.depth -= 1
			rec.cur = nil
			local got = math.max(0, pieces() - before)
			table.insert(rec.events, { t = now, kind = if CAMERA[name] then "camera" else "pieces", n = got, src = src, phase = phase, call = name, ctx = ctx })
			if not r[1] then
				error(r[2], 0)
			end
			return table.unpack(r, 2, r.n)
		end
	end
	for _, name in VISUAL do
		if type(CombatFx[name]) == "function" then
			CombatFx[name] = wrapCall(name, CombatFx[name])
		end
	end
	for name in CAMERA do
		if type(CombatFx[name]) == "function" then
			CombatFx[name] = wrapCall(name, CombatFx[name])
		end
	end

	-- ── the clock ──
	local function lerpV(a, b, k)
		local ok, v = pcall(function()
			return a:Lerp(b, k)
		end)
		if ok then
			return v
		end
		if type(a) == "number" then
			return a + (b - a) * k
		end
		return if k >= 1 then b else a
	end
	local function stepOnce(dt: number)
		now += dt
		table.sort(queue, function(a, b)
			return a.at < b.at
		end)
		while #queue > 0 and queue[1].at <= now do
			local q = table.remove(queue, 1)
			local ok, err = pcall(q.f, table.unpack(q.args, 1, q.args.n))
			if not ok and h.onError then
				h.onError(err)
			end
		end
		if O.strict and not h.resetting then
			h.beat = (h.beat or 0) + 1
			if h.beat % 2 == 0 then
				h.survey()
			end
		end
		pcall(CombatFx.stepJobs, dt)
		for c, f in table.clone(frames) do
			local okF, errF = pcall(f, dt)
			if not okF then
				frames[c] = nil
				if h.onError then
					h.onError(errF)
				end
			end
		end
		local keep = {}
		for _, tw in tweens do
			if tw.dead then
				continue
			end
			if now >= tw.t0 then
				local k = math.clamp((now - tw.t0) / tw.d, 0, 1)
				for key, goal in tw.goals do
					pcall(function()
						tw.real[key] = lerpV(tw.from[key], unwrap(goal), 1 - (1 - k) * (1 - k))
						changed(tw.real, key)
					end)
				end
				if k < 1 then
					table.insert(keep, tw)
				end
			else
				table.insert(keep, tw)
			end
		end
		tweens = keep
		local left = {}
		for _, d in debris do
			if d.at <= now then
				pcall(function()
					d.inst:Destroy()
				end)
			else
				table.insert(left, d)
			end
		end
		debris = left
	end
	h.step = O.step or (1 / 60)
	-- (smoke, fog and flames that run by themselves throw their particles at their own Rate. h.flows = true:
	-- a picture has those too, not only what was told to Emit)
	h.flows = false
	local dice = 11 -- (dice of its own: an instance is another key every time it is asked for, so nothing can be owed to it)
	local function flow(dt: number)
		for _, d in h.workspace:GetDescendants() do
			if d:IsA("ParticleEmitter") and d.Enabled and d.Rate > 0 then
				dice = (dice * 16807) % 2147483647
				local n = math.floor(d.Rate * dt + dice / 2147483647)
				if n > 0 then
					pcall(burstOf, d, n)
				end
			end
		end
	end
	function h.advance(t: number)
		while now < t - 1e-9 do
			local dt = math.min(h.step, t - now)
			stepOnce(dt)
			if h.flows and h.capture then
				flow(dt)
			end
		end
	end
	function h.now(): number
		return now
	end
	function h.at(t: number, f: () -> ())
		table.insert(queue, { at = t, f = f, args = table.pack() })
	end
	function h.reset()
		h.resetting = true
		h.advance(now + 6)
		h.resetting = false
		table.clear(puffs)
		table.clear(queue)
		tweens = {}
		pcall(function()
			-- (each ends as it would have: what it lit goes back)
			for _, j in table.clone(CombatFx.jobs) do
				if j.done then
					pcall(j.done)
				end
			end
			table.clear(CombatFx.jobs)
		end)
		pcall(CombatFx.cleanup)
		if h.CombatWorld then
			pcall(h.CombatWorld.clear)
		end
		for _, c in fxRoot:GetChildren() do
			if c.Name ~= "CombatFxPool" and c.Name ~= "FxSprites" then
				c:Destroy()
			end
		end
		-- (by hand, like the wrapped Destroy: an animator may still look at a body that is gone)
		for _, c in workspace:GetChildren() do
			if c ~= fxRoot and c ~= camera then
				for _, d in c:GetDescendants() do
					d.Parent = nil
				end
				c.Parent = nil
			end
		end
		debris = {}
		h.past += now
		now = 0
		h.casterModel = nil
		h.shaken = 0
		table.clear(rec.events)
	end
	-- what is out right now
	function h.live(): any
		local out = { parts = 0, beams = 0, emitters = 0, lights = 0, highlights = 0, trails = 0, loose = 0, looseList = {} }
		for _, d in fxRoot:GetDescendants() do
			local pooled = false
			local a = d
			while a and a ~= fxRoot do
				if a.Name == "CombatFxPool" or a.Name == "FxSprites" then
					pooled = true
					break
				end
				a = a.Parent
			end
			if pooled then
				continue
			end
			local k = KIND[d.ClassName]
			if k then
				out[k .. "s"] = (out[k .. "s"] or 0) + 1
			end
			if d.Parent == fxRoot and not debrisd[d] then
				out.loose += 1
				table.insert(out.looseList, d.ClassName .. " " .. d.Name)
			end
		end
		for _, d in workspace:GetDescendants() do
			if d:IsA("Highlight") then
				out.highlights += 1
			end
		end
		local ok, c = pcall(CombatFx.counts)
		if ok then
			out.pooledParts, out.sprites, out.planes, out.rigs, out.lightsOn, out.spotsOn = c.parts, c.sprites, c.planes, c.rigsBusy, c.lightsOn, c.spotsOn
		end
		return out
	end

	-- a weapon mesh's faces, as render_fx.py draws a gem's: corners in its unit box, a shade each
	function h.meshFaces(name: string): any
		local Codec = Loader.require(h.shared.Hunter.KitCodec)
		local out = {}
		local entry = Codec.arms()[name]
		if not entry then
			return out
		end
		local m = Codec.load(entry)
		local tb = Codec.triangles(m)
		local colours, which = Codec.paint(m)
		for t = 0, m.nt - 1 do
			local c = {}
			for k = 0, 2 do
				local x, y, z = Codec.position(m, buffer.readu32(tb, (t * 3 + k) * 4))
				c[k + 1] = { x, y, z }
			end
			local s = 1
			if colours and which then
				local q = colours[buffer.readu8(which, t) + 1]
				if q then
					s = 0.3 * q[1] + 0.59 * q[2] + 0.11 * q[3]
					s = if s > 1.01 then s / 255 else s
				end
			end
			table.insert(out, { c = c, s = s })
		end
		return out
	end

	-- the frame as tools/vfx/render_fx.py reads it (a scene of tools/vfx/flash_sheet's dump):
	-- every visible part and beam in the workspace, the textured sprites and planes, the
	-- post-processing, the counts. The bursts emitted so far are in h.bursts (h.capture on).
	function h.dump(tag: string): any
		local parts, beams, gems = {}, {}, {}
		for _, d in workspace:GetDescendants() do
			-- (h.meshes: a weapon as its own Blender model, Hunter/WeaponKit, and not its blocks)
			local own = if h.meshes and d:IsA("BasePart") and d:GetAttribute("KitWeapon") then d:GetAttribute("MeshRole") else nil
			if h.meshes and d:IsA("BasePart") and d:GetAttribute("KitBlock") then
				continue
			end
			if d:IsA("BasePart") and (d.Transparency < 0.99 or own) and not d:GetAttribute("OfLight") then
				local shape = if d:IsA("Part") then d.Shape.Name else "Block"
				local gem = d:GetAttribute("Gem")
				-- (a round thing longer one way than the other: the engine's sphere in a plain part)
				local round = d:FindFirstChildOfClass("SpecialMesh")
				if round and round.MeshType.Name == "Sphere" then
					shape = "gem:round"
					if not gems.round then
						local list = {}
						local function at(i, j)
							local a, b = j / 10 * math.pi * 2, (i / 6 - 0.5) * math.pi
							return { math.cos(a) * math.cos(b) / 2, math.sin(b) / 2, math.sin(a) * math.cos(b) / 2 }
						end
						for i = 0, 5 do
							for j = 0, 9 do
								local c = if i == 0 then { at(0, j), at(1, j), at(1, j + 1) } elseif i == 5 then { at(5, j), at(6, j), at(5, j + 1) } else { at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1) }
								table.insert(list, { c = c, s = 0.95 })
							end
						end
						gems.round = list
					end
				end
				if own then
					shape = "gem:" .. own
					if not gems[own] then
						gems[own] = h.meshFaces(own)
					end
				end
				if gem and h.GemMesh then
					shape = "gem:" .. gem
					if not gems[gem] then
						local list = {}
						for _, f in h.GemMesh.geometry(gem) do
							local c = {}
							for _, v in f.corners do
								table.insert(c, { v.X, v.Y, v.Z })
							end
							table.insert(list, { c = c, s = f.shade })
						end
						gems[gem] = list
					end
				end
				table.insert(parts, { cf = { d.CFrame:GetComponents() }, size = { d.Size.X, d.Size.Y, d.Size.Z }, color = { d.Color.R, d.Color.G, d.Color.B }, t = if d:GetAttribute("Worn") == "rim" then 1 - (1 - d.Transparency) * 0.38 elseif d:GetAttribute("Worn") then 1 elseif own then 0 else d.Transparency, mat = d.Material.Name, shape = shape, name = d.Name, who = d:GetAttribute("Who") })
			elseif d:IsA("Beam") and (select(2, pcall(function()
				return d.Enabled
			end)) ~= false) and d.Attachment0 and d.Attachment1 and d.Attachment0.Parent and d.Attachment1.Parent then
				local a0, a1 = d.Attachment0, d.Attachment1
				local p0 = a0.Parent.CFrame * a0.CFrame
				local p1 = a1.Parent.CFrame * a1.CFrame
				table.insert(beams, {
					p0 = { p0.Position.X, p0.Position.Y, p0.Position.Z }, x0 = { p0.XVector.X, p0.XVector.Y, p0.XVector.Z },
					p1 = { p1.Position.X, p1.Position.Y, p1.Position.Z }, x1 = { p1.XVector.X, p1.XVector.Y, p1.XVector.Z },
					c0 = d.CurveSize0, c1 = d.CurveSize1, w0 = d.Width0, w1 = d.Width1, color = cseq(d.Color), transp = seq(d.Transparency),
					light = d.LightEmission, bright = d.Brightness, tex = d.Texture,
				})
			end
		end
		local out: any = { tag = tag, parts = parts, beams = beams, gems = gems, now = now, t = now, lights = {} }
		-- (the lights that are lit: the renderer shades the solid pieces with them)
		for _, d in workspace:GetDescendants() do
			if d:IsA("PointLight") then
				pcall(function()
					if d.Brightness > 0.05 and d.Enabled ~= false then
						local p = d.Parent.CFrame.Position -- (its `Position` cannot be read off a stand-in)
						table.insert(out.lights, { at = { p.X, p.Y, p.Z }, color = { d.Color.R, d.Color.G, d.Color.B }, k = d.Brightness, r = d.Range })
					end
				end)
			end
		end
		-- (client/FxPieces' one black frame: the shapes in it and where the lines run to)
		local FxPieces = h.optional("FxPieces")
		if FxPieces and FxPieces._frame then
			local list = {}
			for _, b in FxPieces._frame.bodies do
				local of = unwrap(b.of)
				pcall(function() -- (a body gone since)
					table.insert(list, { cf = { of.CFrame:GetComponents() }, size = { of.Size.X, of.Size.Y, of.Size.Z }, color = { 1, 1, 1 }, t = 0, mat = "White", shape = if of:IsA("Part") then of.Shape.Name else "Block" })
				end)
			end
			local at = FxPieces._frame.at
			out.frame = { at = { at.X, at.Y, at.Z }, parts = list }
		end
		if h.FxSprites and h.FxSprites.live then
			local ok, live = pcall(h.FxSprites.live)
			out.sprites = if ok then live else nil
		end
		if h.PostFx and h.PostFx.state then
			local ok, st = pcall(h.PostFx.state)
			out.post = if ok then st else nil
		end
		local okC, c = pcall(CombatFx.counts)
		out.counts = if okC then c else nil
		return out
	end

	-- A BIG GROUP FIGHT on the tier now (CombatFx.forceTier): 4 Hunters each casting an A- or
	-- S-rank move every 1.6 s (staggered) at three of 20 monsters and swinging twice between, the
	-- 20 monsters each striking a Hunter every 1.2 s, for 9 s, sampled every frame (1/30 s).
	-- Returns the peaks (pooled parts, sprites, planes, lights, beam rigs, Highlights), the
	-- particles emitted in any one second, solids and lines (client/FxPieces) and the script's time.
	function h.groupFight(crew: number?): any
		local Abilities, SkillFx, WeaponFx = h.Abilities, h.SkillFx, h.WeaponFx
		local V, C3 = roblox.Vector3.new, roblox.Color3.fromRGB
		local function P(v)
			return { v.X, v.Y, v.Z }
		end
		local big = {}
		for _, ab in Abilities.list do
			if ab.tier >= 5 and ab.kind ~= "construct" and #big < 8 then
				table.insert(big, ab)
			end
		end
		h.reset()
		local errs = {}
		local onError = h.onError
		h.onError = function(e)
			table.insert(errs, tostring(e))
		end
		local hunters, monsters = {}, {}
		for i = 1, crew or 4 do
			local at = V(-9 + i * 4, 3, 12)
			hunters[i] = { at = at, model = h.rig("crystal_longsword", at, 2) }
		end
		for i = 1, 20 do
			monsters[i] = V(-14 + ((i - 1) % 5) * 7, 3, -4 - math.floor((i - 1) / 5) * 6)
		end
		h.casterModel = hunters[1].model
		local casts, blows, strikes = 0, 0, 0
		for i, hu in hunters do
			for k = 0, 4 do
				local ab = big[((i + k) % #big) + 1]
				local t0 = (i - 1) * 0.4 + k * 1.6
				local tg = monsters[((i * 3 + k * 5) % 20) + 1]
				local dir = (tg - hu.at).Unit
				if (ab.cast or 0) > 0 then
					h.at(t0, function()
						SkillFx.cast({ fx = "abilityCast", grade = 3, ability = ab.id, element = ab.element, tier = ab.tier, slot = ab.slot, player = i, at = P(hu.at), cast = ab.cast, floor = 0 })
					end)
				end
				h.at(t0 + (ab.cast or 0), function()
					SkillFx.play({
						fx = "ability", grade = 3, ability = ab.id, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot,
						player = i, rank = 6, at = P(hu.at), dir = P(dir), floor = 0, radius = ab.radius, range = ab.range, duration = ab.duration,
						to = P(tg), from = P(hu.at), target = P(tg), hits = ab.hits or 3,
						targets = { P(tg), P(monsters[((i * 7 + k) % 20) + 1]), P(monsters[((i * 11 + k) % 20) + 1]) },
					})
					casts += 1
				end)
				for s = 1, 2 do
					h.at(t0 + (ab.cast or 0) + 0.5 * s, function()
						pcall(WeaponFx.swing, hu.model, { power = 25, combo = s, heavy = s == 2 and k % 2 == 0, direction = dir, sound = false, hit = true })
						pcall(WeaponFx.hit, tg, "fire", 25, { sound = false })
						blows += 1
					end)
				end
			end
		end
		for m = 1, 20 do
			for k = 0, 6 do
				h.at(0.3 + (m % 6) * 0.2 + k * 1.2, function()
					local who = hunters[(m % 4) + 1].at
					pcall(CombatFx.impact, who + V(0, 0.5, 0), { color = C3(255, 120, 90), element = "physical", weight = 1 })
					pcall(CombatFx.monsterHit, nil, V(0, 0, -1), 1, C3(255, 220, 160))
					strikes += 1
				end)
			end
		end
		local peak = { parts = 0, sprites = 0, planes = 0, lights = 0, rigs = 0, highlights = 0, solids = 0, lines = 0 }
		local spent, frames = 0, 0
		local win, particlePeak, particles = {}, 0, 0
		local wrote, mostWrote = 0, 0
		local onEmit = h.onEmit
		h.onEmit = function(_pe, n)
			particles += n or 1
			table.insert(win, { t = now, n = n or 1 })
		end
		local t = 0
		while t < 9 do
			t += 1 / 30
			local c0, w0 = os.clock(), WRITES.n
			h.advance(t)
			spent, frames, wrote = spent + os.clock() - c0, frames + 1, wrote + WRITES.n - w0
			mostWrote = math.max(mostWrote, WRITES.n - w0)
			local c = CombatFx.counts()
			peak.solids = math.max(peak.solids, c.forms or 0)
			peak.lines = math.max(peak.lines, h.FxPieces.linesOut())
			local L = h.live()
			peak.parts = math.max(peak.parts, c.parts)
			peak.sprites = math.max(peak.sprites, c.sprites or 0)
			peak.planes = math.max(peak.planes, c.planes or 0)
			peak.lights = math.max(peak.lights, c.lightsOn)
			peak.rigs = math.max(peak.rigs, c.rigsBusy)
			peak.highlights = math.max(peak.highlights, L.highlights)
			local keep, sum = {}, 0
			for _, e in win do
				if t - e.t <= 1 then
					table.insert(keep, e)
					sum += e.n
				end
			end
			win = keep
			particlePeak = math.max(particlePeak, sum)
		end
		h.onEmit = onEmit
		h.onError = onError
		local caps = if h.FxSprites and h.FxSprites.caps then h.FxSprites.caps() else { sprites = 0, planes = 0 }
		return {
			tier = CombatFx.tier(), peak = peak, particlePeak = particlePeak, particles = particles, casts = casts, blows = blows, strikes = strikes,
			partCap = CombatFx.partCap(), caps = caps, lightCap = if CombatFx.tier() == "high" then CombatFx.LIGHT_CAP else 8,
			ms = spent / frames * 1000, errors = errs,
			-- (properties set a frame: the cost that doesn't hang on how busy this machine is)
			writes = wrote / frames, writesPeak = mostWrote,
		}
	end

	-- a rig to cast from (R6, a weapon in hand), stood at `at`
	function h.rig(base: string?, at: Vector3?, stars: number?, shiny: boolean?, worn: any?): any
		local opts = worn or {}
		opts.weapon = { base = base or "crystal_longsword", stars = stars or 1, shiny = shiny == true }
		local m = h.R6Rig.build({}, opts)
		unwrap(m).Parent = workspace
		-- (alive: a body with no Health set reads as an error here, and its trails and arcs as put away)
		local hum = unwrap(m):FindFirstChildOfClass("Humanoid")
		if hum then
			hum.MaxHealth, hum.Health = 100, 100
		end
		if at then
			local shift = at - roblox.Vector3.new(0, 3, 0)
			for _, d in unwrap(m):GetDescendants() do
				if d:IsA("BasePart") then
					d.CFrame = d.CFrame + shift
				end
			end
		end
		return m
	end
	return h
end

return H
