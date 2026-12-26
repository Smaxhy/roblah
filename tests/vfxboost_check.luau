--[[
	THE V-BOOST LAYER: the effect textures built at run time (Hunter/FxTexturePack,
	client/FxTextures), the textured sprites and planes (client/FxSprites), the PC tier's
	post-processing (client/PostFx) and its caps (client/CombatFx), on @lune/roblox instances
	with the services stubbed:
		lune run tests/vfxboost_check
	  - the pack: every texture inflates and decodes to its size, and its Adler-32 matches the
	    packer's (tools/vfx/pack_textures.py); bad data errors cleanly (pcall), it never hangs
	  - the loader: no EditableImage API, EditableImage not allowed (Roblox's error), no room
	    for even the probe -> "unavailable" and the Neon look carries on alone; the budget spent
	    part-way -> "partial", keeping the most used textures; a phone's small set stays under its
	    bytes; a PC builds all of them, yielding as it goes, and gives the editable memory back
	    (DataModel content); one texture that won't decode is skipped, not an error
	  - the tiers: a PC at a high graphics level is "high" (340 parts, 14 lights, 4 spot lights,
	    260 sprites, 36 planes, post-processing on); a lower level "base"; a phone "low"
	    (today's caps, no post-processing); however much plays, every count stays under its cap
	  - after a fight (CombatFx.cleanup) no part, sprite, plane, spot light or post-processing
	    is left out, lit or kicked; the exposure is back where it was
	  - Reduced motion (or the effects setting off) strips the post-processing, even an
	    ultimate's, and puts the picture back if it was kicked
	  - the kicks never stack: twenty ultimates at once are one ultimate's height, and decay
	  - the weapons and monsters: a swing lays a textured trail on its tip in the enchant's
	    colour, a projectile one behind it; a monster struck throws sparks on a PC, not a phone
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")

local REAL = setmetatable({}, { __mode = "k" })
local function unwrap(v)
	return REAL[v] or v
end
local signal = { Connect = function()
	return { Disconnect = function() end, Connected = true }
end }
local STUB = {
	Emit = function() end,
	GetPlayingAnimationTracks = function()
		return {}
	end,
}
local wrap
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
function wrap(real)
	local proxy = {}
	REAL[proxy] = real
	return setmetatable(proxy, {
		__eq = function(a, b)
			return unwrap(a) == unwrap(b)
		end,
		__index = function(_, k)
			if k == "Position" and real:IsA("BasePart") then
				return real.CFrame.Position
			end
			-- (a Humanoid's Health has no default value off Roblox; there it is 100)
			if (k == "Health" or k == "MaxHealth") and real:IsA("Humanoid") then
				local okH, h = pcall(function()
					return real[k]
				end)
				return if okH and h ~= nil then h else 100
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
			if real:IsA("Attachment") then
				if k == "Position" then
					real.CFrame = roblox.CFrame.new(unwrap(v)) * (real.CFrame - real.CFrame.Position)
				elseif k == "CFrame" then
					real.Position = unwrap(v).Position
				end
			end
			real[k] = unwrap(v)
		end,
	})
end
local ProxyInstance = { new = function(className, parent)
	local r = roblox.Instance.new(className)
	if parent then
		r.Parent = unwrap(parent)
	end
	return wrap(r)
end }

local queue = {}
local waits = 0
local function flush()
	local n = 0
	while #queue > 0 and n < 50000 do
		table.sort(queue, function(a, b)
			return a.t < b.t
		end)
		local q = table.remove(queue, 1)
		q.f(table.unpack(q.args, 1, q.args.n))
		n += 1
	end
end
local workspace = roblox.Instance.new("Folder")
workspace.Name = "Workspace"
local camera = roblox.Instance.new("Camera")
camera.CFrame = roblox.CFrame.lookAt(roblox.Vector3.new(12, 9, 14), roblox.Vector3.new(0, 2, 0))
camera.Parent = workspace
local okL, lighting = pcall(roblox.Instance.new, "Lighting")
if not okL then
	lighting = roblox.Instance.new("Folder")
end
lighting.Name = "Lighting"
local playerGui = roblox.Instance.new("Folder")
playerGui.Name = "PlayerGui"
local player = {
	Character = nil,
	FindFirstChildOfClass = function(_, cls)
		return if cls == "PlayerGui" then wrap(playerGui) else nil
	end,
}

-- ── AssetService, as each kind of device and setting answers ──
local asset = { mode = "full", made = 0, limit = math.huge, writes = 0, destroyed = 0, opaque = true, live = 0 }
local function editableImage(size)
	local img = { Size = size, destroyed = false }
	function img.WritePixelsBuffer(self, _pos, sz, buf)
		asset.writes += 1
		assert(buffer.len(buf) >= sz.X * sz.Y * 4, "a short buffer")
	end
	function img.Destroy(self)
		if not self.destroyed then
			self.destroyed = true
			asset.destroyed += 1
			asset.live -= 1
		end
	end
	asset.live += 1
	return img
end
local AssetService = setmetatable({}, { __index = function(_, k)
	if asset.mode == "none" then
		return nil
	end
	if k == "CreateEditableImage" then
		return function(_, o)
			if asset.mode == "error" then
				error("EditableImage is not enabled for this experience (Allow Mesh / Image APIs)")
			end
			if asset.mode == "nil" or asset.made >= asset.limit then
				return nil
			end
			asset.made += 1
			return editableImage(o.Size)
		end
	elseif k == "CreateDataModelContentAsync" and asset.opaque then
		return function(_, content)
			return "Enum.CreateContentResult.Success", { opaque = true, from = content }
		end
	end
	return nil
end })

local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local touch = false
local warnings = {}
Loader.globals = {
	warn = function(...)
		table.insert(warnings, table.concat({ ... }, " "))
	end,
	Instance = ProxyInstance, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	Content = { fromObject = function(o)
		return { object = o }
	end },
	TweenInfo = { new = function(...)
		return { ... }
	end },
	task = {
		delay = function(t, f, ...)
			table.insert(queue, { t = t or 0, f = f, args = table.pack(...) })
		end,
		spawn = function(f, ...)
			f(...)
		end,
		defer = function(f, ...)
			f(...)
		end,
		wait = function()
			waits += 1
			return 0
		end,
	},
	game = { GetService = function(_, name)
		if name == "Workspace" then
			local w = wrap(workspace)
			return setmetatable({}, { __index = function(_, k)
				if k == "CurrentCamera" then
					return wrap(camera)
				end
				return w[k]
			end })
		elseif name == "Lighting" then
			return wrap(lighting)
		elseif name == "AssetService" then
			return AssetService
		elseif name == "Players" then
			return { LocalPlayer = player, GetPlayers = function()
				return { player }
			end }
		elseif name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end }
		elseif name == "RunService" then
			return { RenderStepped = signal, Heartbeat = signal, BindToRenderStep = function() end }
		elseif name == "UserInputService" then
			return setmetatable({}, { __index = function(_, k)
				if k == "TouchEnabled" then
					return touch
				elseif k == "KeyboardEnabled" then
					return not touch
				end
				return nil
			end })
		elseif name == "Debris" then
			return { AddItem = function() end }
		elseif name == "TweenService" then
			return { Create = function(_, inst, _i, goals)
				local real = unwrap(inst)
				for k, v in goals do
					pcall(function()
						real[k] = unwrap(v)
					end)
				end
				return { Play = function() end, Cancel = function() end, Completed = signal }
			end }
		end
		return {}
	end },
}
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Pack = Loader.require(shared.Hunter.FxTexturePack)
local FxTextures = Loader.require(client.FxTextures)
local FxSprites = Loader.require(client.FxSprites)
FxSprites.ours = true -- (this check is of the pictures a tester can switch on)
local PostFx = Loader.require(client.PostFx)
local CombatFx = Loader.require(client.CombatFx)
local Motion = Loader.require(client.UI.Motion)
local Kit = Loader.require(client.UI.Kit)
local WeaponFx = Loader.require(client.WeaponFx)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local fxRoot = roblox.Instance.new("Folder")
fxRoot.Name = "Fx"
fxRoot.Parent = workspace
WeaponFx.parent = wrap(fxRoot)

local fails = 0
local function check(ok, msg, detail)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end
local V = roblox.Vector3.new
local C3 = roblox.Color3.fromRGB
local function runJobs()
	for _ = 1, 10 do
		for _ = 1, 4 do
			local list = table.clone(CombatFx.jobs)
			table.clear(CombatFx.jobs)
			for _, j in list do
				for _, k in { 0, 0.5, 1 } do
					if not pcall(j.f, k, 0.016) then
						break
					end
				end
				if j.done then
					pcall(j.done)
				end
			end
		end
		flush()
		if #CombatFx.jobs == 0 then
			break
		end
	end
end
-- the clock: `secs` of frames (the sprites and the post-processing step with it)
local function frames(secs: number)
	local n = math.max(1, math.floor(secs * 60 + 0.5))
	for _ = 1, n do
		CombatFx.stepJobs(1 / 60)
	end
end
local function settle()
	frames(3)
	runJobs()
	flush()
	frames(1)
	runJobs()
end

-- ══ THE PACK ══════════════════════════════════════════════════════════════════
local names = Pack.names()
local decoded, total, badSize, errs = 0, 0, {}, {}
local t0 = os.clock()
for _, name in names do
	local ok, px, w, h = pcall(Pack.decode, name, { verify = true })
	if not ok then
		table.insert(errs, name .. ": " .. tostring(px))
	else
		decoded += 1
		total += w * h * 4
		local e = Pack.info(name)
		if buffer.len(px) ~= w * h * 4 or w ~= e.w or h ~= e.h then
			table.insert(badSize, name)
		end
	end
end
local decodeMs = (os.clock() - t0) * 1000
check(#names == 57 and decoded == 57 and #errs == 0 and #badSize == 0,
	string.format("every texture in the pack inflates and decodes to its size, its Adler-32 the packer's (%d of %d, %.0f ms, %d bytes of RGBA)", decoded, #names, decodeMs, total),
	table.concat(errs, "; ") .. table.concat(badSize, ", "))
do
	-- a texture's pixels: the alpha mode keeps white with the alpha, a flipbook its grid
	local px, w, h = Pack.decode("glow")
	local mid = buffer.readu32(px, ((h // 2) * w + w // 2) * 4)
	local corner = buffer.readu32(px, 0)
	local smoke = Pack.info("smoke")
	check(mid % 16777216 == 16777215 and mid // 16777216 > 200 and corner // 16777216 == 0 and smoke.grid == 4,
		string.format("a glow is white, solid at its heart and clear at its corner (alpha %d / %d); smoke is a 4x4 flipbook", mid // 16777216, corner // 16777216))
	local garbage = buffer.create(64)
	for i = 0, 63 do
		buffer.writeu8(garbage, i, (i * 37 + 11) % 256)
	end
	local okG = pcall(Pack.inflate, garbage, 64, 4096)
	local okS = pcall(function()
		local raw = Pack.planes("glow")
		return raw
	end)
	check(not okG and okS, "bad data is an error the caller catches, not a hang")
	local sizes = 0
	for _, c in Pack.index.chunks or {} do
		local _ = c
	end
	for _, name in names do
		sizes += Pack.info(name).w * Pack.info(name).h * 4
	end
	check(sizes == total, string.format("the index's sizes add up to what decodes (%d bytes)", sizes))
end

-- ══ THE LOADER ═══════════════════════════════════════════════════════════════════
local function load(mode: string, opts: any?)
	FxTextures.clear()
	asset.mode, asset.made, asset.limit = mode, 0, (opts and opts.limit) or math.huge
	asset.opaque = not (opts and opts.noOpaque)
	waits = 0
	local w0 = #warnings
	local ok, err = pcall(FxTextures.start, { tier = (opts and opts.tier) or "high" })
	flush()
	local st = FxTextures.status()
	return ok, st, #warnings - w0, err
end
CombatFx.init({ root = wrap(fxRoot), me = 1, textures = false })

local ok1, st1 = load("none")
check(ok1 and st1.state == "unavailable" and not FxTextures.ready() and string.find(st1.reason or "", "CreateEditableImage") ~= nil,
	string.format("no EditableImage API on this client: \"unavailable\" (%s), nothing built", tostring(st1.reason)))
CombatFx.forceTier = "high"
CombatFx.refresh()
CombatFx.impact(V(0, 3, 0), { element = "fire", weight = 2, crit = true })
local c1 = CombatFx.counts()
check(c1.parts > 0 and c1.sprites == 0 and c1.planes == 0, string.format("and the blow still lands in Neon (%d parts, %d sprites, %d planes)", c1.parts, c1.sprites, c1.planes))
settle()

local ok2, st2 = load("error")
check(ok2 and st2.state == "unavailable" and string.find(st2.reason or "", "not enabled") ~= nil,
	string.format("EditableImage not allowed (the place setting off): \"unavailable\" with Roblox's message (%s)", tostring(st2.reason)))
local ok3, st3 = load("nil")
check(ok3 and st3.state == "unavailable" and st3.built == 0, string.format("no room for even a 4x4 probe: \"unavailable\" (%s)", tostring(st3.reason)))

local ok4, st4 = load("full", { limit = 7 })
check(ok4 and st4.state == "partial" and st4.built == 6 and FxTextures.has("glow") and FxTextures.has("spark") and not FxTextures.has("web"),
	string.format("the device's budget spent part-way: \"partial\", keeping the first %d (the most used: glow, spark, flare...)", st4.built))

local ok5, st5 = load("full", { tier = "base" })
check(ok5 and st5.bytes <= FxTextures.BUDGET.base and st5.built >= 10 and st5.built < 57 and FxTextures.has("glow") and FxTextures.has("streak"),
	string.format("a phone or a low level builds its small set: %d textures, %d bytes (budget %d)", st5.built, st5.bytes, FxTextures.BUDGET.base))
local smallSet = st5.built

local ok6, st6 = load("full", { tier = "high" })
check(ok6 and st6.state == "ready" and st6.built == 57 and st6.bytes == total,
	string.format("a PC builds all of them (%d bytes)", st6.bytes))
check(waits > 0, string.format("in slices, yielding as it goes (%d yields)", waits))
check(asset.live == 0 and asset.destroyed >= 48,
	string.format("each finished picture turned into DataModel content and the editable copy given back (%d live)", asset.live))
local okNo, stNo = load("full", { tier = "high", noOpaque = true })
check(okNo and stNo.built == 57 and asset.live == 57, string.format("without DataModel content the EditableImages themselves are kept (%d live)", asset.live))
do
	-- one texture that won't decode: skipped with a warning, the rest built
	local real = Pack
	local broken = setmetatable({ decode = function(name, o)
		if name == "smoke" then
			error("bad data")
		end
		return real.decode(name, o)
	end }, { __index = real })
	FxTextures._pack = function()
		return broken
	end
	local okB, stB, warned = load("full", { tier = "high" })
	FxTextures._pack = nil :: any
	check(okB and stB.built == 56 and not FxTextures.has("smoke") and warned >= 1, string.format("a texture that won't decode is skipped with a warning (%d built), never an error", stB.built))
end
-- (back to the real pack, everything built, for the rest)
do
	local LoaderPack = Pack
	FxTextures._pack = function()
		return LoaderPack
	end
	load("full", { tier = "high" })
	check(FxTextures.ready() and FxTextures.status().built == 57, "(the whole set again for the rest)")
end

-- ══ THE TIERS AND THEIR CAPS ═════════════════════════════════════════════════════
local ELEMENTS = { "physical", "fire", "frost", "lightning", "wind", "earth", "water", "holy", "void", "venom", "life", "mana", "sound" }
local monster = roblox.Instance.new("Model")
for i = 1, 4 do
	local p = roblox.Instance.new("Part")
	p.Size = V(2, 2 + i * 0.3, 2)
	p.CFrame = roblox.CFrame.new(5, 3 + i, -10)
	p.Parent = monster
end
monster.PrimaryPart = monster:GetChildren()[1]
monster.Parent = workspace
local function storm(rounds: number): any
	local peak = { parts = 0, sprites = 0, planes = 0, lights = 0, spots = 0 }
	local function note()
		local c = CombatFx.counts()
		peak.parts = math.max(peak.parts, c.parts)
		peak.sprites = math.max(peak.sprites, c.sprites)
		peak.planes = math.max(peak.planes, c.planes)
		peak.lights = math.max(peak.lights, c.lightsOn)
		peak.spots = math.max(peak.spots, c.spotsOn)
	end
	for r = 1, rounds do
		for i, el in ELEMENTS do
			local at = V(math.random(-12, 12), 3, math.random(-12, 12))
			CombatFx.impact(at, { element = el, weight = (i + r) % 4, crit = i % 3 == 0, me = i % 2 == 0, dir = V(0.3, 0.1, -1) })
			CombatFx.slashArc(roblox.CFrame.new(at) * roblox.CFrame.Angles(0, i, 0.4), { radius = 4, color = C3(255, 200, 120) })
			CombatFx.decal(V(at.X, 0, at.Z), el, 3, 1.5)
			CombatFx.kill(at + V(2, 0, 0), 1 + i % 6)
			CombatFx.glyph(at, C3(150, 120, 255), 3, 0.6)
			CombatFx.monsterHit(wrap(monster), V(0, 0, -1), 2, C3(255, 220, 160))
			note()
		end
		CombatFx.cinematic(V(0, 3, 0), C3(255, 120, 60), { mine = true, ult = true })
		CombatFx.playerHit(V(0, 3, 0), 5, true)
		note()
		frames(0.1)
		note()
	end
	return peak
end
local tiers = {}
for _, t in { { "high", false, nil }, { "base", false, 0.78 }, { "low", true, nil } } do
	CombatFx.cleanup()
	settle()
	CombatFx.forceTier = nil
	touch = t[2]
	CombatFx.forceDevice = t[3]
	CombatFx.refresh()
	CombatFx.cleanup() -- (what the last tier left fading goes out now)
	local tierNow = CombatFx.tier()
	local caps = FxSprites.caps()
	local partCap = CombatFx.partCap()
	local post = PostFx.enabled
	local peak = storm(3)
	tiers[t[1]] = { tier = tierNow, caps = caps, partCap = partCap, post = post, peak = peak }
	local lightCap = if t[1] == "high" then CombatFx.LIGHT_CAP elseif t[1] == "low" then 3 else 8
	check(tierNow == t[1], string.format("%s: the tier is %s", t[1], tierNow))
	check(peak.parts <= partCap and peak.sprites <= caps.sprites and peak.planes <= caps.planes and peak.lights <= lightCap and peak.spots <= (if t[1] == "high" then CombatFx.SPOT_CAP else 0),
		string.format("%s: however much plays, every count under its cap: parts %d/%d, sprites %d/%d, planes %d/%d, lights %d/%d, spot lights %d", t[1], peak.parts, partCap, peak.sprites, caps.sprites, peak.planes, caps.planes, peak.lights, lightCap, peak.spots))
	check(post == (t[1] == "high"), string.format("%s: post-processing %s", t[1], if post then "on" else "off"))
end
check(tiers.high.partCap == CombatFx.PART_CAP and tiers.low.partCap < tiers.base.partCap and tiers.base.partCap <= CombatFx.PART_CAP_BASE,
	string.format("the part budgets: PC high %d, other PC %d, phone %d", tiers.high.partCap, tiers.base.partCap, tiers.low.partCap))
check(tiers.high.peak.sprites > tiers.low.peak.sprites and tiers.high.peak.parts > tiers.low.peak.parts,
	string.format("the PC tier draws more than a phone (%d sprites and %d parts at the peak, against %d and %d)", tiers.high.peak.sprites, tiers.high.peak.parts, tiers.low.peak.sprites, tiers.low.peak.parts))
touch = false
CombatFx.forceDevice = nil
CombatFx.refresh()

-- ══ AFTER A FIGHT ══════════════════════════════════════════════════════════════════
CombatFx.forceTier = "high"
CombatFx.refresh()
local exposure0 = (function()
	local ok, v = pcall(function()
		return lighting.ExposureCompensation
	end)
	return if ok then v else nil
end)()
storm(1)
CombatFx.cinematic(V(0, 3, 0), C3(255, 120, 60), { mine = true, ult = true })
CombatFx.spotBurst(V(0, 3, 0), C3(255, 255, 255), 8, 20, 2)
frames(0.05)
local mid = PostFx.state()
check(mid.punch > 0.3 and mid.rays > 0 and mid.exposure > 0 and mid.focusOn and (mid.bloom and mid.bloom.intensity or 0) > 0.4,
	string.format("an ultimate of your own on the PC tier: the punch (%.2f), the sun's rays (%.2f), the exposure (+%.2f), a focus on it, the bloom up (%.2f)", mid.punch, mid.rays, mid.exposure, mid.bloom and mid.bloom.intensity or -1))
CombatFx.cleanup()
local c = CombatFx.counts()
local st = PostFx.state()
local guisOn = 0
for _, d in fxRoot:GetDescendants() do
	if (d:IsA("BillboardGui") or d:IsA("SurfaceGui")) and d.Enabled then
		guisOn += 1
	end
end
local postLeft = {}
for _, nm in { "FxPunch", "FxRays", "FxFocus" } do
	local e = lighting:FindFirstChild(nm)
	if e and e.Enabled then
		table.insert(postLeft, nm)
	end
end
local bloomFx = lighting:FindFirstChild("FxBloom")
if bloomFx and bloomFx.Enabled then
	table.insert(postLeft, "FxBloom")
end
local exposure1 = (function()
	local ok, v = pcall(function()
		return lighting.ExposureCompensation
	end)
	return if ok then v else nil
end)()
check(c.parts == 0 and c.sprites == 0 and c.planes == 0 and c.spotsOn == 0 and guisOn == 0,
	string.format("after a fight nothing is left out: %d parts, %d sprites, %d planes, %d spot lights, %d guis showing", c.parts, c.sprites, c.planes, c.spotsOn, guisOn))
check(st.punch == 0 and st.rays == 0 and st.exposure == 0 and st.focus == 0 and #postLeft == 0 and (exposure0 == exposure1 or math.abs((exposure0 or 0) - (exposure1 or 0)) < 1e-4),
	string.format("and the picture is the place's own again (left on: %s; exposure %s -> %s)", if #postLeft > 0 then table.concat(postLeft, ", ") else "none", tostring(exposure0), tostring(exposure1)))
local pool = FxSprites.counts()
check(pool.pooledSprites <= FxSprites.CAPS.high.sprites + 40 and pool.pooledPlanes <= FxSprites.CAPS.high.planes + 8,
	string.format("the sprite pools stay bounded (%d sprites, %d planes kept for the next fight)", pool.pooledSprites, pool.pooledPlanes))

-- ══ NO STACKING, AND IT DECAYS ═════════════════════════════════════════════════════════
for _ = 1, 20 do
	PostFx.kick("ult", C3(255, 120, 60))
	PostFx.ultimate(V(0, 3, 0), C3(255, 120, 60), { ult = true })
end
frames(1 / 60)
local many = PostFx.state()
check(many.punch <= 1 + 1e-6 and many.exposure <= PostFx.KICK.ult.exposure + 1e-6 and many.rays <= PostFx.KICK.ult.rays + 1e-6,
	string.format("twenty ultimates at once are one ultimate's height (punch %.2f, exposure %.2f, rays %.2f)", many.punch, many.exposure, many.rays))
frames(4)
local later = PostFx.state()
check(later.punch < 0.01 and later.exposure < 0.01 and later.rays < 0.01 and not later.focusOn and later.fringe == 0,
	string.format("and it all decays on its own (punch %.3f, exposure %.3f, rays %.3f)", later.punch, later.exposure, later.rays))
-- a cutscene's own focus wins; ours fills one that has none
PostFx.cutscene(true)
frames(1 / 60)
local ownFocus = PostFx.state().focusOn
local cf = roblox.Instance.new("DepthOfFieldEffect")
cf.Name = "CinematicsFocus"
cf.Enabled = true
cf.Parent = lighting
frames(1 / 60)
local yields = not PostFx.state().focusOn
cf:Destroy()
PostFx.cutscene(false)
frames(1 / 60)
check(ownFocus and yields and not PostFx.state().focusOn, "in a cutscene a depth of field fills a shot with no focus of its own, and steps aside for client/Cinematics' own")

-- ══ REDUCED MOTION ═══════════════════════════════════════════════════════════════════
CombatFx.cinematic(V(0, 3, 0), C3(255, 120, 60), { mine = true, ult = true })
frames(0.05)
local kicked = PostFx.state().exposure > 0
Motion.level = "reduced"
CombatFx.refresh()
CombatFx.quality()
local restored = PostFx.state().exposure == 0 and not PostFx.enabled
CombatFx.cinematic(V(0, 3, 0), C3(255, 120, 60), { mine = true, ult = true })
CombatFx.impact(V(0, 3, 0), { element = "fire", weight = 3, crit = true, me = true })
frames(0.05)
local r = PostFx.state()
local punchOn = lighting:FindFirstChild("FxPunch")
check(kicked and restored and r.punch == 0 and r.exposure == 0 and r.rays == 0 and not r.focusOn and not (punchOn and punchOn.Enabled),
	"Reduced motion strips the post-processing (even an ultimate's), and puts back a picture that was kicked")
Motion.level = "full"
Kit.effects = false
CombatFx.refresh()
CombatFx.quality()
check(not PostFx.enabled, "so does turning the screen shake and flashes setting off")
Kit.effects = nil
CombatFx.refresh()
CombatFx.quality()
check(PostFx.enabled, "and it comes back with the setting")
CombatFx.cleanup()
settle()

-- ══ WEAPONS AND MONSTERS ════════════════════════════════════════════════════════════
do
	local m = R6Rig.build({}, { weapon = { base = "emberwake_odachi", stars = 3, shiny = true } })
	unwrap(m).Parent = workspace
	unwrap(m):SetAttribute("WeaponEnchantColor", C3(120, 255, 210))
	WeaponFx.swing(m, { power = 25, combo = 2, direction = V(0, 0, -1), sound = false })
	local trails = FxSprites.counts().trails
	frames(0.12)
	local live = FxSprites.live()
	local streaks, teal, gold = 0, 0, 0
	for _, e in live do
		if e.tex == "streak" then
			streaks += 1
		end
		if e.color[1] > 0.8 and e.color[3] < 0.6 then -- (its own fire)
			teal += 1
		end
		if e.tex == "star" then
			gold += 1
		end
	end
	check(trails >= 2 and streaks > 0 and teal > 0 and gold > 0,
		string.format("a swing lays a textured trail on the blade's tip in its element's colour, gold glints off a Shiny (%d trails, %d streaks, %d in the element's colour, %d stars)", trails, streaks, teal, gold))
	CombatFx.cleanup()
	settle()
	local bow = R6Rig.build({}, { weapon = { base = "frostfeather_bow", stars = 2 } })
	unwrap(bow).Parent = workspace
	WeaponFx.swing(bow, { power = 20, target = V(0, 3, -30), direction = V(0, 0, -1), sound = false })
	local before = FxSprites.counts().trails
	check(before >= 1, string.format("a shot carries a textured trail behind it (%d)", before))
	CombatFx.cleanup()
	settle()
	unwrap(m):Destroy()
	unwrap(bow):Destroy()
end
do
	CombatFx.forceTier = "high"
	CombatFx.refresh()
	local s0 = FxSprites.counts().sprites
	local hi = CombatFx.monsterHit(wrap(monster), V(0, 0, -1), 2, C3(255, 220, 160))
	local s1 = FxSprites.counts().sprites
	CombatFx.cleanup()
	CombatFx.forceTier = "low"
	CombatFx.refresh()
	local lo = CombatFx.monsterHit(wrap(monster), V(0, 0, -1), 2, C3(255, 220, 160))
	check(hi and s1 > s0 and not lo, string.format("a monster struck throws sparks off it on a PC (%d sprites), nothing more on a phone", s1 - s0))
	CombatFx.forceTier = nil
	CombatFx.refresh()
end

-- ══ THE NUMBERS FOR THE RECORD ════════════════════════════════════════════════════════
print(string.format("pack: %d textures, %d bytes RGBA at run time; a phone's small set %d textures", #names, total, smallSet))
for _, t in { "high", "base", "low" } do
	local x = tiers[t]
	print(string.format("%-4s caps: parts %d, sprites %d, planes %d | measured peak: parts %d, sprites %d, planes %d, lights %d, spots %d | post %s",
		t, x.partCap, x.caps.sprites, x.caps.planes, x.peak.parts, x.peak.sprites, x.peak.planes, x.peak.lights, x.peak.spots, if x.post then "on" else "off"))
end
local loose = {}
for _, w in warnings do
	if not string.find(w, "FxTextures") then
		table.insert(loose, w)
	end
end
check(#loose == 0, string.format("no warnings (%d)", #loose), loose[1])
print("")
if fails > 0 then
	print(fails .. " check(s) failed")
	process.exit(1)
end
print("The textures build at run time (or the Neon carries on), the PC tier draws more and kicks the picture, every cap holds and a fight leaves nothing behind.")
