--[[
	THE EFFECT PICTURES WITHOUT OUR OWN TEXTURES (BitLeveling, client). Our pictures are made on the
	device (client/FxTextures); a device may refuse, or take them and show nothing. So this is how every
	effect is drawn, on every device, unless a tester asks for our pictures (the mod menu's "Effect
	pictures", FxSprites.ours). It draws the same requests with what every Roblox
	client carries: the engine's own particle textures (rbxasset://textures/particles: those the Fire,
	Smoke, Sparkles, Explosion and ForceField objects use) on ParticleEmitters, and plain Beams.

	client/FxSprites asks here whenever a picture isn't built, so no effect has to know:

		FxShipped.can(tex) -> boolean            a stand-in for this picture exists
		FxShipped.emit(tex, o) -> boolean        as FxSprites.emit: one emitter, one particle
		FxShipped.burst(tex, at, n, o) -> n      as FxSprites.burst: one emitter for all n
		FxShipped.plane(tex, o) -> boolean       rings and crescents are Beams bent round, cracks are
		                                         thin dark Beams, glows and scorches lie flat
		FxShipped.trail(posOf, o) -> boolean     one Beam that follows, thin at its end
		FxShipped.bar(props, d, f) -> p          a Neon part's stand-in: f(p, k) moves p as it would the
		                                         part (Size, CFrame, Color, Transparency), and a Beam or
		                                         a soft light is drawn there: never a block
		FxShipped.cut(part) -> part              a made solid that would be a plain block: a chip, a splinter
		FxShipped.wear(part, all) -> boolean     a made Neon part (all: any material) hidden behind the Beam
		                                         it wears: it goes on being moved, sized and faded as before
		FxShipped.dress(part, as) -> part        both: a lit one is worn, a solid one is cut
		FxShipped.step(dt) / cleanup() / counts() / tune(tier) / live()

	Cheap on purpose: a particle is the engine's to move, so an emitter costs nothing after its first
	frame; only rings, crescents and trails are moved from here. Pooled, with a cap per tier.
]]
local Workspace = game:GetService("Workspace")

local FxShipped = {}
FxShipped.CAPS = {
	high = { emitters = 200, beams = 190 },
	base = { emitters = 100, beams = 96 },
	low = { emitters = 40, beams = 40 },
}
local tier, caps = "high", FxShipped.CAPS.high
function FxShipped.tune(t: string?)
	tier = if t and FxShipped.CAPS[t] then t else "base"
	caps = FxShipped.CAPS[tier]
end

local V, F = Vector3.new, CFrame.new
local pi, cos, sin, max, min, abs, clamp, floor = math.pi, math.cos, math.sin, math.max, math.min, math.abs, math.clamp, math.floor
local WHITE = Color3.new(1, 1, 1)
local DIR = "rbxasset://textures/particles/"
FxShipped.TEX = {
	glow = DIR .. "explosion01_implosion_main.dds", -- a soft round light
	ring = DIR .. "explosion01_shockwave_main.dds", -- a soft ring
	core = DIR .. "explosion01_core_main.dds", -- a fiery puff
	smoke = DIR .. "smoke_main.dds",
	star = DIR .. "sparkles_main.dds", -- a four-pointed star
	fire = DIR .. "fire_main.dds",
	sparks = DIR .. "fire_sparks_main.dds",
	vortex = DIR .. "forcefield_vortex_main.dds", -- a thin ring of dots
}
local TEX = FxShipped.TEX
-- A PICTURE THIS DEVICE WON'T GIVE. They come with Roblox itself, so this should never be needed; but one
-- that failed would leave every glow in the game empty. Each has others that can stand in for it, the
-- nearest first; warm() asks for all of them and says which didn't come.
local INSTEAD = {
	glow = { "smoke", "star" }, smoke = { "glow", "star" }, ring = { "vortex", "glow", "star" }, core = { "fire", "smoke", "star" },
	star = { "sparks", "glow" }, fire = { "smoke", "core", "star" }, sparks = { "star", "glow" }, vortex = { "ring", "star" },
}
local swap: { [string]: string } = {}
local function dressed(d: Instance)
	if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then
		local other = swap[(d :: any).Texture]
		if other then
			(d :: any).Texture = other
		end
	end
end
local watching = false
-- (gone: addresses. More than half of them can't be: then it's the asking that failed, and nothing changes)
function FxShipped.refused(gone: { [string]: boolean })
	table.clear(swap)
	local lost, all = {}, 0
	for name, t in TEX do
		all += 1
		if gone[t] then
			table.insert(lost, name)
		end
	end
	if #lost * 2 > all then
		return
	end
	for _, name in lost do
		for _, other in INSTEAD[name] do
			if not gone[TEX[other]] then
				swap[TEX[name]] = TEX[other]
				break
			end
		end
	end
	if next(swap) == nil then
		return
	end
	-- (what is out already, a torch or a Gate as well as a blow, and whatever is put out from now on)
	for _, d in Workspace:GetDescendants() do
		pcall(dressed, d)
	end
	if not watching then
		watching = true
		pcall(function()
			(require(script.Parent:WaitForChild("Arrivals")) :: any).on({ "ParticleEmitter", "Beam", "Trail" }, dressed)
		end)
	end
end
-- the address that is drawn when this one is asked for
function FxShipped.shown(t: string): string
	return swap[t] or t
end

-- ── a colour stays a colour on any floor ──
-- Light that is only added (LightEmission 1) burns out to white over a cream hall or a street at noon, and
-- a strong Brightness does the same to the colour itself. So white heat is added, as ever, and a colour
-- covers most of what is behind it at a brightness it survives. On a dark floor both look the same.
local function depth(c: Color3): number
	local top = max(c.R, c.G, c.B)
	return if top > 0 then (top - min(c.R, c.G, c.B)) / top else 0
end
function FxShipped.mix(c0: Color3, c1: Color3?, bright: number): (number, number)
	local k = clamp(((depth(c0) + depth(c1 or c0)) / 2 - 0.25) / 0.35, 0, 1)
	return 1 - 0.68 * k, bright * (1 - k) + min(bright, 2) * k
end
local mix = FxShipped.mix

-- each picture: how it is drawn. t = the texture; fit = its size against ours; long = drawn out along
-- its way (Squash); n = how many cross in the middle (rays); k = the kind of plane
local KIND: { [string]: any } = {
	glow = { t = "glow", fit = 1.1 }, dot = { t = "glow", fit = 0.8 }, flare = { t = "star", fit = 1.2 },
	star4 = { t = "star", fit = 1.1 }, star = { t = "star", fit = 1 }, plus = { t = "star", fit = 1 },
	hitstar = { t = "star", rays = 6, fit = 0.8, long = 2.4 }, burst = { t = "star", rays = 7, fit = 0.8, long = 2.4 },
	needles = { t = "star", rays = 11, fit = 0.62, long = 3 }, rays = { t = "star", rays = 8, fit = 0.7, long = 3 },
	arc = { t = "star", rays = 4, fit = 0.6, long = 3 }, lightning = { t = "star", rays = 4, fit = 0.6, long = 3 },
	cut = { t = "star", way = true, long = 3, fit = 0.8 }, smear = { t = "glow", way = true, long = 2.6, fit = 0.8 },
	speedlines = { t = "star", way = true, long = 3, fit = 0.8, several = 4 },
	tongue = { t = "fire", fit = 1 }, fire = { t = "fire", fit = 1 }, explosion = { t = "core", fit = 1 },
	streak = { t = "glow", long = 2.6, fit = 0.7 }, spark = { t = "glow", long = 2.4, fit = 0.6 }, ember = { t = "glow", fit = 0.7 },
	drip = { t = "glow", long = 1.1, fit = 0.8 },
	-- (a fan of needles just thrown: as smoke, lit up, it was a white cloud over whatever had just been struck down)
	spray = { t = "star", rays = 7, fit = 0.5, long = 2.8 },
	puff = { t = "smoke", fit = 1.15, soft = true }, smoke = { t = "smoke", fit = 1.15, soft = true }, dust = { t = "smoke", fit = 1.15, soft = true },
	shard = { t = "star", long = 1.1, fit = 0.8 }, flake = { t = "star", fit = 0.7 }, leaf = { t = "glow", long = 0.9, fit = 0.6 },
	feather = { t = "glow", long = 1.4, fit = 0.6 }, bubble = { t = "ring", fit = 0.8 },
	shafts = { t = "glow", way = true, up = true, long = 1.6, fit = 0.8, several = 3 },
	shardbed = { t = "star", bed = true, fit = 0.05 }, footfall = { t = "smoke", soft = true, fit = 1 },
	-- (planes)
	shockring = { t = "ring", fit = 1.05, k = "ring", w = 0.05, arcs = 4, span = 1.02 }, ring = { t = "ring", fit = 1, k = "ring", w = 0.03, arcs = 4, span = 1.02 },
	ringthin = { t = "ring", fit = 1, k = "ring", w = 0.014, arcs = 4, span = 1.02 }, ring_soft = { t = "ring", fit = 1, k = "flat" },
	ringdash = { t = "ring", fit = 1, k = "ring", w = 0.05, arcs = 4, span = 0.74, taper = true },
	hexplate = { t = "ring", fit = 0.9, k = "hex", w = 0.03 }, hex = { t = "ring", fit = 0.9, k = "hex", w = 0.03 },
	molten = { t = "glow", fit = 1, k = "flat" }, scorch = { t = "smoke", fit = 0.9, k = "flat", dark = true },
	fissure = { t = "smoke", fit = 0.8, k = "crack", n = 6 }, crack = { t = "smoke", fit = 0.8, k = "crack", n = 5 }, web = { t = "ring", fit = 1, k = "crack", n = 6 },
	vortex = { t = "vortex", fit = 1, k = "flat" }, swirl = { t = "vortex", fit = 1, k = "flat" },
	magic_circle = { t = "vortex", fit = 0.8, k = "circle", w = 0.012 }, glyph_ring = { t = "vortex", fit = 1, k = "flat" },
	crescent = { t = "glow", k = "arc", r = 0.475, from = 180, to = 0, w = 0.17, peak = 0.68 },
	crescent_l = { t = "glow", k = "arc", r = 0.475, from = 0, to = 180, w = 0.17, peak = 0.68 },
	slash = { t = "glow", k = "arc", r = 0.46, from = 164, to = 16, w = 0.11, peak = 0.5 },
	claws = { t = "glow", k = "arc", r = 0.46, from = 150, to = 30, w = 0.06, peak = 0.5 },
}
FxShipped.KIND = KIND
function FxShipped.can(tex: string): boolean
	return KIND[tex] ~= nil
end

-- ── where they live ──
-- What real Roblox does that has to be allowed for here:
--   an emitter told to Emit in the frame it was made (or first put in the world) may show nothing: a new
--     one waits WARM seconds, and a stock of them is put out beforehand, each keeping its texture, so
--     the engine keeps those textures loaded
--   particles are thinned at low graphics, and one alone can be thinned to none: a picture that is one
--     piece (a glow, a star, a line of light) is a Beam facing the camera (card), which is never thinned
--   an emitter on an Attachment throws from that one point, whatever its Shape
--   nothing is drawn outside the Workspace: a host whose folder was taken away is made again
FxShipped.WARM = 0.07
FxShipped.wake = nil -- (() -> (): starts the clock that steps this; client/CombatFx gives it)
FxShipped.STOCK = {
	high = { glow = 26, star = 20, smoke = 12, ring = 6, fire = 5, core = 3, vortex = 4, beam = 36, cards = 12 },
	base = { glow = 16, star = 12, smoke = 8, ring = 4, fire = 3, core = 2, vortex = 3, beam = 24, cards = 8 },
	low = { glow = 8, star = 6, smoke = 4, ring = 2, fire = 2, core = 1, vortex = 1, beam = 10, cards = 4 },
}
local Watch = require(script.Parent:WaitForChild("FxWatch"))
local host: BasePart? = nil
FxShipped.home = nil -- (() -> Instance?: client/FxSprites gives its folder)
local emitters: { [string]: { any } }, beams: { [string]: { any } } = {}, {} -- (free ones, by the texture they carry)
local nE, nB = 0, 0
local jobs: { any } = {}
FxShipped.made = 0
FxShipped.drawn = 0 -- (how many times one was taken up: the checks)
local function newEmitter(h: Instance, texture: string): any?
	local r: any = nil
	Watch.try("an emitter", function()
		local att = Instance.new("Attachment")
		att.Name = "Shipped"
		local pe = Instance.new("ParticleEmitter")
		pe.Enabled = false
		pe.Rate = 0
		pe.LightInfluence = 0
		pe.Texture = texture
		pe.Parent = att
		att.Parent = h
		r = { att = att, pe = pe, tex = texture, born = os.clock() }
		FxShipped.made += 1
	end)
	return r
end
local function newBeam(h: Instance, texture: string): any?
	local r: any = nil
	Watch.try("a beam", function()
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a.Parent, b.Parent = h, h
		beam.Attachment0, beam.Attachment1 = a, b
		beam.FaceCamera = true
		beam.LightInfluence = 0
		beam.Texture = texture
		if texture ~= "" then
			beam.TextureMode = Enum.TextureMode.Stretch
			beam.TextureSpeed = 0
		end
		beam.Enabled = false
		beam.Parent = h
		r = { a = a, b = b, beam = beam, tex = texture }
		FxShipped.made += 1
	end)
	return r
end
local function free(list: { [string]: { any } }, key: string): { any }
	local l = list[key]
	if not l then
		l = {}
		list[key] = l
	end
	return l
end
local function standing(): boolean
	if not host or host.Parent == nil then
		return false
	end
	local ok, yes = pcall(function()
		return (host :: any):IsDescendantOf(Workspace)
	end)
	return not ok or yes == true
end
local function home(): BasePart?
	if standing() then
		return host
	end
	local ok = Watch.try("the effects' place in the world", function()
		local p = Instance.new("Part")
		p.Name = "FxShipped"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Transparency = 1
		p.Size = V(0.1, 0.1, 0.1)
		p.CFrame = F(0, 0, 0)
		p.Parent = (FxShipped.home and FxShipped.home()) or Workspace
		host = p
	end)
	if not ok then
		return nil
	end
	table.clear(emitters)
	table.clear(beams)
	table.clear(jobs)
	nE, nB = 0, 0
	-- the stock, out in the world before anything is asked of it
	for name, n in FxShipped.STOCK[tier] do
		for _ = 1, n do
			if name == "beam" or name == "cards" then
				local key = if name == "beam" then "" else TEX.glow
				table.insert(free(beams, key), newBeam(host :: any, key))
			else
				table.insert(free(emitters, TEX[name]), newEmitter(host :: any, TEX[name]))
			end
		end
	end
	return host
end
-- the stock out and its textures fetched, before the first fight (client/CombatFx's start)
function FxShipped.warm()
	home()
	task.spawn(function()
		pcall(function()
			-- (as things that wear them, too: a bare address isn't always taken for a picture)
			local list: { any } = {}
			for _, t in TEX do
				table.insert(list, t)
				local e = Instance.new("ParticleEmitter")
				e.Texture, e.Enabled = t, false
				table.insert(list, e)
			end
			local gone, came = {}, {}
			game:GetService("ContentProvider"):PreloadAsync(list, function(address: string, status: Enum.AssetFetchStatus)
				if status == Enum.AssetFetchStatus.Success then
					came[address] = true
				elseif status == Enum.AssetFetchStatus.Failure or status == Enum.AssetFetchStatus.TimedOut then
					gone[address] = true
				end
			end)
			-- (it is asked for twice, by address and by a thing that wears it: once is enough)
			for t in came do
				gone[t] = nil
			end
			if next(gone) then
				FxShipped.refused(gone)
				for t in gone do
					Watch.fail("a picture Roblox carries", t)
				end
			end
		end)
	end)
end
-- whose it is, where the caller didn't say: yours, unless it is drawn for somebody else
-- (client/CombatFx.asTheirs)
local function whose(own: boolean?): boolean
	-- (and while somebody else's is being drawn nothing passes for yours: a monster's blow used to mark
	-- the ground as if you had struck it, and took your next move's room)
	if own == nil or Watch.theirs then
		return Watch.theirs ~= true
	end
	return own :: boolean
end
-- (yours always find room: others stop short of the cap)
local function most(cap: number, own: boolean?): number
	return if own == false then floor(cap * 0.65) else cap
end
local giveBeam: (r: any) -> ()
local giveEmitter: (r: any) -> ()
-- (it is full and it is your own blow: the oldest that isn't yours goes back for it)
local giveUp: (kind: string) -> ()
local function takeEmitter(own: boolean?, texture: string): any?
	own = whose(own)
	local h = home()
	if h and own == true and nE >= caps.emitters then
		giveUp("e")
	end
	if not h or nE >= most(caps.emitters, own) then
		Watch.lost((if own then "your own" else "somebody else's") .. " particles")
		return nil
	end
	texture = swap[texture] or texture
	local r = table.remove(free(emitters, texture)) or newEmitter(h, texture)
	if r then
		nE += 1
		FxShipped.drawn += 1
	end
	return r
end
local function takeBeam(own: boolean?, texture: string?): any?
	own = whose(own)
	local h = home()
	if h and own == true and nB >= caps.beams then
		giveUp("b")
	end
	if not h or nB >= most(caps.beams, own) then
		Watch.lost((if own then "your own" else "somebody else's") .. " beam")
		return nil
	end
	texture = swap[texture or ""] or texture
	local r = table.remove(free(beams, texture or "")) or newBeam(h, texture or "")
	if r then
		nB += 1
		FxShipped.drawn += 1
	end
	return r
end
function giveEmitter(r: any)
	nE -= 1
	table.insert(free(emitters, r.tex), r)
end
local function add(job: any)
	table.insert(jobs, job)
	if FxShipped.wake then
		FxShipped.wake()
	end
end
function giveUp(kind: string)
	-- (nobody else's is out: the one of your own that has nearly gone out, for the move you make now)
	local spare: any, far = nil, 0.5
	for _, j in jobs do
		if j.kind == kind and not j.bar and not j.gone then
			if j.own ~= true then
				spare = j
				break
			end
			local k = if j.till and j.till > 0 then j.t / j.till elseif j.life and j.life > 0 then j.t / j.life else 0
			if k > far then
				spare, far = j, k
			end
		end
	end
	if not spare then
		return
	end
	spare.gone = true -- (the clock takes it off the list)
	if kind == "e" then
		pcall(function()
			spare.r.pe:Clear()
		end)
		giveEmitter(spare.r)
	else
		for _, l in spare.list do
			giveBeam(l)
		end
	end
end
function giveBeam(r: any)
	nB -= 1
	pcall(function()
		r.beam.Enabled = false
		r.beam.ZOffset = 0
	end)
	table.insert(free(beams, r.tex), r)
end

-- ── curves: ours are a number or { { t, v }... } ──
local K = NumberSequenceKeypoint.new
local function seq(v: any, default: number, f: (number) -> number, rand: number?): NumberSequence
	if type(v) == "number" or v == nil then
		local x = f(v or default)
		return NumberSequence.new({ K(0, x, if rand then x * rand else 0), K(1, x, if rand then x * rand else 0) })
	end
	local out, last = {}, -1
	for i, p in v do
		local t = clamp(p[1], 0, 1)
		if t > last + 1e-3 and #out < 18 then
			local x = max(0, f(p[2]))
			table.insert(out, K(if i == 1 then 0 else t, x, if rand then x * rand else 0))
			last = t
		end
	end
	local e = out[#out]
	if e.Time < 1 then
		if #out > 1 and e.Time > 0.995 then
			table.remove(out)
		end
		table.insert(out, K(1, e.Value, e.Envelope))
	end
	return NumberSequence.new(out)
end
local function at(v: any, k: number, default: number): number
	if type(v) ~= "table" then
		return v or default
	end
	if k <= v[1][1] then
		return v[1][2]
	end
	for i = 2, #v do
		if k <= v[i][1] then
			local a, b = v[i - 1], v[i]
			return a[2] + (b[2] - a[2]) * (k - a[1]) / max(1e-4, b[1] - a[1])
		end
	end
	return v[#v][2]
end
local function camera(): CFrame?
	local ok, cf = pcall(function()
		return (Workspace.CurrentCamera :: any).CFrame
	end)
	return if ok then cf else nil
end
-- HOW WIDE A PICTURE MAY BE THIS NEAR THE LENS (studs): two killed at once behind their back left a white cloud over
-- half the screen, eight studs wide and eight from the lens, and nobody saw their own Hunter. Half the way to it, and
-- as wide as ever from where the Hunter stands on (FAR)
FxShipped.LENS = { share = 0.5, from = 10, far = 13, thin = 0.6 }
function FxShipped.lens(p: Vector3): number
	local c, L = camera(), FxShipped.LENS
	local d = if c then (p - c.Position).Magnitude else L.far
	return if d >= L.far then 10 else max(0.6, L.share * d + max(0, d - L.from) * 1.5)
end
-- an attachment's frame with its top (the way an emitter throws) along d
local function upAlong(p: Vector3, d: Vector3): CFrame
	d = d.Unit
	local x = d:Cross(if abs(d.Y) > 0.95 then V(1, 0, 0) else V(0, 1, 0)).Unit
	return CFrame.fromMatrix(p, x, d)
end
-- (a beam's end: its curve leaves along X)
local function along(p: Vector3, d: Vector3): CFrame
	d = if d.Magnitude > 1e-4 then d.Unit else V(1, 0, 0)
	local y = (if abs(d.Y) > 0.95 then V(1, 0, 0) else V(0, 1, 0))
	local z = d:Cross(y).Unit
	return CFrame.fromMatrix(p, d, z:Cross(d))
end

-- ── one emitter, `n` particles ──
local function throw(tex: string, o: any, n: number, set: any): boolean
	local D = KIND[tex]
	local r = takeEmitter(o.own, TEX[set.t or D.t])
	if not r then
		return false
	end
	local life = set.life or max(0.05, o.life or 0.4)
	local c0, c1 = o.color or WHITE, o.color1 or o.color or WHITE
	local dark = set.dark or o.dark == true
	local soft = D.soft and not o.bright
	-- (light is added to what is behind it; smoke and scorch cover it)
	local glowK = if dark then 0 elseif soft then 0.15 elseif D.soft then 0.55 else 1
	local ok = Watch.try("the picture " .. tex, function()
		local pe = r.pe
		pe.Color = ColorSequence.new(c0, c1)
		pe.LightInfluence = if dark or soft then 1 else 0
		if dark or soft then
			pe.LightEmission, pe.Brightness = glowK, 1
		else
			local le, br = mix(c0, c1, clamp((o.bright or 1) * 1.3, 1, 8))
			pe.LightEmission, pe.Brightness = min(glowK, le), br
		end
		local fit = set.fit or D.fit or 1
		-- (a long picture: as tall as its long side, drawn thin by Squash)
		local long = set.long or 0
		local a = set.alpha or 1
		local cap = FxShipped.lens(set.cf.Position)
		if cap < 10 and at(o.size, 1, 1) * fit * (set.scale or 1) > cap then
			a *= FxShipped.LENS.thin -- (and seen through)
		end
		pe.Size = seq(o.size, 1, function(x)
			return min(cap, x * fit * (set.scale or 1))
		end, set.rand)
		pe.Squash = NumberSequence.new(long)
		pe.Transparency = seq(o.alpha, 1, function(x)
			return clamp(1 - x * a, 0, 1)
		end)
		pe.Lifetime = NumberRange.new(set.life0 or life, life)
		pe.Speed = NumberRange.new(set.s0 or 0.02, set.s1 or set.s0 or 0.02)
		pe.SpreadAngle = Vector2.new(set.spread or 0, set.spread or 0)
		pe.Acceleration = if typeof(o.accel) == "Vector3" then o.accel else Vector3.zero
		pe.Drag = (o.drag or 0) * 1.44 -- (Roblox's is halvings a second)
		pe.Orientation = set.orient or Enum.ParticleOrientation.FacingCamera
		local rot = o.rot
		pe.Rotation = if set.turned then NumberRange.new(0, 360) elseif type(rot) == "number" and long == 0 then NumberRange.new(rot % 360) else NumberRange.new(0)
		local sp = o.spin
		pe.RotSpeed = if type(sp) == "table" then NumberRange.new(sp[1], sp[2]) else NumberRange.new(clamp(sp or 0, -900, 900))
		pe.LockedToPart = o.follow ~= nil
		pe.ZOffset = if dark then 0 else 0.4
		r.att.CFrame = set.cf
	end)
	if not ok then
		giveEmitter(r)
		return false
	end
	local delay = max(0, o.delay or 0)
	-- (one made only now can't be counted on to show what it is told this very frame)
	if os.clock() - r.born < FxShipped.WARM then
		delay = max(delay, FxShipped.WARM)
	end
	local job = { kind = "e", r = r, t = 0, delay = delay, till = delay + life + 0.05, n = n, follow = o.follow, cf = set.cf, own = whose(o.own) }
	if delay <= 0 then
		job.out = true
		Watch.try("Emit", r.pe.Emit, r.pe, n)
	end
	add(job)
	return true
end

-- ── ONE PICTURE, FACING YOU: a Beam as long as it is wide, across the screen. o as emit's; long: drawn
-- out along `way` to this many times its width ──
local function card(tex: string, o: any, texture: string, fit: number, way: Vector3?, long: number?): boolean
	local l = takeBeam(o.own, texture)
	if not l then
		return false
	end
	local life = max(0.04, o.life or 0.4)
	local delay = max(0, o.delay or 0)
	local c0, c1 = o.color or WHITE, o.color1 or o.color or WHITE
	local ok = Watch.try("the picture " .. tex, function()
		local bm = l.beam
		bm.Color = ColorSequence.new(c0)
		bm.LightInfluence = 0
		bm.LightEmission, bm.Brightness = mix(c0, c1, clamp((o.bright or 1) * 1.3, 1, 8))
		bm.Segments = 1
		bm.CurveSize0, bm.CurveSize1 = 0, 0
		bm.ZOffset = 0.4
		bm.Transparency = NumberSequence.new(1)
		bm.Enabled = true
	end)
	if not ok then
		giveBeam(l)
		return false
	end
	local turn = math.rad(o.rot or 0)
	local seen, tint = -1, c0
	local aspect = o.aspect or 1
	add({ kind = "b", list = { l }, t = 0, delay = delay, life = life, till = delay + life, own = whose(o.own), f = function(k, age)
		local c = camera()
		local d = way
		if not d then
			local a = turn + math.rad(tonumber(o.spin) or 0) * age
			d = if c then c.RightVector * cos(a) - c.UpVector * sin(a) else V(1, 0, 0)
		end
		local p = o.at + (if o.follow then o.follow() else Vector3.zero)
		local size = clamp(at(o.size, k, 1) * fit, 0.02, FxShipped.lens(p)) -- (a Beam is never wider than ten studs)
		local L = size * (if long then long else aspect)
		l.a.CFrame, l.b.CFrame = along(p - d * L / 2, d), along(p + d * L / 2, d)
		l.beam.Width0, l.beam.Width1 = size, size
		local v = clamp(1 - at(o.alpha, k, 1), 0, 1)
		if abs(v - seen) > 0.015 then
			seen = v
			l.beam.Transparency = NumberSequence.new(v)
		end
		if c1 ~= c0 then
			local now = c0:Lerp(c1, k)
			if abs(now.R - tint.R) + abs(now.G - tint.G) + abs(now.B - tint.B) > 0.05 then
				tint = now
				l.beam.Color = ColorSequence.new(now)
			end
		end
	end })
	return true
end
-- ── A BLADE OF LIGHT: the engine's soft glow drawn out from a to b and bent, thick in its middle, no edge
-- anywhere (a plain Beam that wide is a flat plastic strip). o: a, b, w (its thickness as you see it), bend
-- (how far its middle bows), life, delay, grow (it shoots out of a), fold (it leaves from a), move (it
-- drifts), alpha, color, color1 (as it ends), bright, own ──
function FxShipped.blade(o: any): boolean
	local l = takeBeam(o.own, TEX.glow)
	if not l then
		return false
	end
	local life, delay = max(0.05, o.life or 0.3), max(0, o.delay or 0)
	local c0, c1 = o.color or WHITE, o.color1 or o.color or WHITE
	local ok = Watch.try("a blade of light", function()
		local bm = l.beam
		bm.Color = ColorSequence.new(c0)
		bm.LightInfluence = 0
		bm.LightEmission, bm.Brightness = mix(c0, c1, clamp(o.bright or 2, 1, 8))
		bm.Segments = 10
		bm.ZOffset = 0
		bm.Transparency = NumberSequence.new(1)
		bm.Enabled = true
	end)
	if not ok then
		giveBeam(l)
		return false
	end
	-- (the glow's own light sits in its middle two fifths, so it is laid out wider and longer than it reads)
	local wide, bend, a0 = min((o.w or 1) * 4, 10), o.bend or V(0, 0, 0), o.alpha or 0.9
	local seen, tint = -1, 0
	add({ kind = "b", list = { l }, t = 0, delay = delay, life = life, till = delay + life, own = whose(o.own), f = function(k)
		local from, to = o.a, o.b
		if o.move then
			from, to = from + o.move * k, to + o.move * k
		end
		local g = if o.grow then 1 - (1 - min(1, k * 4.5)) ^ 3 else 1
		local f = if o.fold then clamp((k - 0.35) / 0.65, 0, 1) else 0
		local s, e = from:Lerp(to, f), from:Lerp(to, g)
		local way = e - s
		local bow = bend * (4 / 3) * (g - f)
		local d0, d1 = way / 3 + bow, way / 3 - bow
		l.a.CFrame, l.b.CFrame = along(s - d0 * 1.4, d0), along(e + d1 * 1.4, d1)
		l.beam.CurveSize0, l.beam.CurveSize1 = d0.Magnitude * 1.9, d1.Magnitude * 1.9
		local w = wide * (0.7 + 0.3 * min(1, k * 6)) * (1 - k * 0.35)
		l.beam.Width0, l.beam.Width1 = w, w
		local v = 1 - a0 * (if k < 0.45 then 1 else 1 - ((k - 0.45) / 0.55) ^ 1.4)
		if abs(v - seen) > 0.02 then
			seen = v
			l.beam.Transparency = NumberSequence.new(clamp(v, 0, 1))
		end
		if c1 ~= c0 and k - tint > 0.2 then
			tint = k
			l.beam.Color = ColorSequence.new(c0:Lerp(c1, k))
		end
	end })
	return true
end
-- (is there room for this one as a card? others' only while the beams are mostly free)
local function roomy(own: boolean?): boolean
	return nB < caps.beams * (if own == false then 0.35 elseif own == true then 0.8 else 0.6)
end

local PAR, PERP = Enum.ParticleOrientation.VelocityParallel, Enum.ParticleOrientation.VelocityPerpendicular
local function ownHalf(n: number, own: boolean?): number
	return max(2, floor(n * (if tier == "low" then 0.5 else 1) * (if whose(own) then 1 else 0.6) + 0.5))
end
-- (how thin a picture w wide by h high has to be drawn)
local function thin(aspect: number?): number
	local a = aspect or 1
	return if a < 0.98 then min(3, math.log(1 / a, 2) / 2 * 1.3) elseif a > 1.02 then min(3, math.log(a, 2) / 2 * 1.3) else 0
end
function FxShipped.emit(tex: string, o: any): boolean
	local D = KIND[tex]
	if not D or typeof(o.at) ~= "Vector3" then
		return false
	end
	if D.rays then
		-- (many long ones through one middle, no two as long: a star of needles; the middle itself a card, so
		-- it is there however few of the needles are)
		if o.own ~= false and roomy(o.own) then
			local mid = table.clone(o)
			mid.color1, mid.aspect = o.color, 1
			card(tex, mid, TEX.star, D.fit * 0.8)
		end
		return throw(tex, o, ownHalf(D.rays, o.own), { cf = F(o.at), spread = 180, orient = PAR, long = D.long, rand = 0.45 })
	elseif D.bed then
		-- (thrown out flat and stopped at once: they lie all over it)
		local wide = at(o.size, 1, 1) * 0.5 * (o.aspect or 1)
		local flung = table.clone(o)
		flung.drag = 7
		return throw(tex, flung, ownHalf(14, o.own), { cf = F(o.at), spread = 180, s0 = wide * 1.4, s1 = wide * 6.4, rand = 0.4, turned = true })
	elseif D.way then
		-- (a picture lying across the screen: its long side's way, in the world)
		local c = camera()
		local d = V(0, 1, 0)
		if c and not D.up then
			local a = math.rad(o.rot or 0)
			d = if (o.aspect or 1) >= 1 then c.RightVector * cos(a) - c.UpVector * sin(a) else c.UpVector * cos(a) + c.RightVector * sin(a)
		end
		if not D.several and roomy(o.own) then
			return card(tex, o, TEX.glow, 0.16 * max(1, (o.aspect or 1) * 0.55) * D.fit, d, 11)
		end
		return throw(tex, o, D.several or 1, { cf = upAlong(o.at, d), spread = if D.several then 14 else 0, orient = PAR, long = D.long, rand = if D.several then 0.35 else nil, scale = max(1, (o.aspect or 1) * 0.55) })
	end
	local v = if typeof(o.vel) == "Vector3" and o.vel.Magnitude > 0.01 then o.vel else nil
	local long = if D.long then D.long elseif o.align then thin(o.aspect) else 0
	if not v and not D.soft and not o.dark and (D.t == "glow" or D.t == "star" or D.t == "ring") and (o.life or 0.4) <= 1.2 and roomy(o.own) then
		return card(tex, o, TEX[D.t], D.fit or 1)
	end
	return throw(tex, o, 1, {
		cf = if v then upAlong(o.at, v) else F(o.at), s0 = if v then v.Magnitude else nil,
		orient = if v and (o.align or long > 0) then PAR else nil, long = if v then long else 0, turned = o.rot == nil and D.soft,
	})
end
function FxShipped.burst(tex: string, pos: Vector3, n: number, o: any): number
	local D = KIND[tex]
	if not D or n < 1 then
		return 0
	end
	local sp, sr, lr = o.speed or { 0, 0 }, o.sizeRange or { 1, 1 }, o.lifeRange or { o.life or 0.4, o.life or 0.4 }
	local dir = if typeof(o.dir) == "Vector3" and o.dir.Magnitude > 1e-3 then o.dir.Unit else V(0, 1, 0)
	local spread = if typeof(o.dir) == "Vector3" then clamp((o.spread or 1) * 120, 4, 180) else 120
	local mid = (sr[1] + sr[2]) / 2
	local fast = sp[2] > 0.5
	local long = if D.long then D.long elseif o.align then thin(o.aspect) else 0
	local got = throw(tex, o, n, {
		cf = upAlong(pos + dir * (o.offset or 0) * (if typeof(o.dir) == "Vector3" then 1 else 0), dir), spread = spread, s0 = max(0.02, sp[1]), s1 = max(0.02, sp[2]),
		life = max(0.05, lr[2]), life0 = max(0.04, lr[1]), scale = mid, rand = if mid > 0 then clamp((sr[2] - sr[1]) / 2 / mid, 0, 0.9) else nil,
		orient = if fast and long > 0 then PAR else nil, long = if fast then long else 0, turned = o.rot == "random" or D.soft,
	})
	return if got then n else 0
end

-- ── planes ──
local function frameOf(o: any): (Vector3, Vector3, Vector3)
	local n = if typeof(o.normal) == "Vector3" and o.normal.Magnitude > 1e-3 then o.normal.Unit else V(0, 1, 0)
	local c = camera()
	if c and o.faceCamera and (c.Position - o.at):Dot(n) < 0 then
		n = -n
	end
	local u = o.up
	if not u or u.Magnitude < 1e-3 or abs(u.Unit:Dot(n)) > 0.98 then
		u = if abs(n.Y) > 0.9 then V(0, 0, 1) else V(0, 1, 0)
	end
	u = (u - n * u:Dot(n)).Unit
	return n, u, u:Cross(-n)
end
local function bendTo(l: any, p0: Vector3, d0: Vector3, p1: Vector3, d1: Vector3, c: number)
	l.a.CFrame, l.b.CFrame = along(p0, d0), along(p1, d1)
	l.beam.CurveSize0, l.beam.CurveSize1 = c, c
end
local function light(l: any, o: any, segs: number, c0: Color3?, c1: Color3?)
	local bm = l.beam
	bm.Color = ColorSequence.new(c0 or o.color or WHITE, c1 or c0 or o.color or WHITE)
	local lit = not o.dark and (o.bright or 0) > 0
	bm.LightInfluence = if o.dark then 1 else 0
	if lit then
		bm.LightEmission, bm.Brightness = mix(c0 or o.color or WHITE, c1 or c0 or o.color or WHITE, clamp(o.bright * 1.3, 1, 8))
	else
		bm.LightEmission, bm.Brightness = 0, 1
	end
	bm.Segments = segs
	bm.Transparency = NumberSequence.new(1)
	bm.Enabled = true
end
local fitted: any = setmetatable({}, { __mode = "k" }) -- (how big each group was last laid out)
local function group(o: any, list: { any }, life: number, f: (number, number) -> ())
	local delay = max(0, o.delay or 0)
	add({ kind = "b", list = list, t = 0, delay = delay, life = life, till = delay + life, f = f, own = whose(o.own) })
end
local function flatOne(tex: string, o: any, alpha: number?, set: any?): boolean
	local n = frameOf(o)
	local s = set or {}
	s.cf, s.orient, s.alpha = upAlong(o.at + n * (0.04 + (o.lift or 0)), n), PERP, alpha
	s.turned = if o.up == nil then true else nil
	return throw(tex, o, 1, s)
end
FxShipped.WIDE, FxShipped.THIN = 10, 0.36 -- (studs across; studs thick)
local function widest(size: any): number
	local most = if type(size) == "number" then size else 0
	for _, key in if type(size) == "table" then size else {} do
		most = max(most, if type(key) == "table" then key[2] or 0 else tonumber(key) or 0)
	end
	return most
end
-- a color you can tell at a glance: what is nearly white takes the color of your class (yours), or the game's blue
local Theme: any = nil
function FxShipped.ringHue(c: Color3?, mine: boolean): Color3
	local color = c or WHITE
	local high, low = max(color.R, color.G, color.B), min(color.R, color.G, color.B)
	if high < 0.6 or high - low > 0.3 then
		return color
	end
	if Theme == nil then
		local ok, T = pcall(function()
			return (require :: any)(script.Parent:WaitForChild("UI"):WaitForChild("Theme"))
		end)
		Theme = if ok then T else false
	end
	local me = game:GetService("Players").LocalPlayer
	local ch = me and me.Character
	local to = if Theme then (if mine and ch then Theme.classColor(ch:GetAttribute("Class")) else Theme.colors.accent) else Color3.fromRGB(90, 150, 255) -- art: the game's blue
	return color:Lerp(to, 0.75)
end
function FxShipped.plane(tex: string, o: any): boolean
	local D = KIND[tex]
	if not D or typeof(o.at) ~= "Vector3" then
		return false
	end
	local kind = D.k or "flat"
	if kind == "flat" then
		return flatOne(tex, o, if D.dark then 0.8 else 0.75, { dark = D.dark })
	end
	local n, u, x = frameOf(o)
	local life = max(0.05, o.life or 0.4)
	local alphaWas = -1
	local function veil(list: { any }, a: number)
		if abs(a - alphaWas) > 0.02 or a < 0.03 then
			alphaWas = a
			local s = NumberSequence.new(clamp(1 - a, 0, 1))
			for _, l in list do
				l.beam.Transparency = s
			end
		end
	end
	if kind == "ring" or kind == "circle" then
		-- (one that runs out wide over the floor is a line in the color of whoever drew it. Near-white and a stud wide it
		-- was a white hoop round the Hunter's feet, over half the picture, with every other move)
		local wide = abs(n.Y) > 0.9 and widest(o.size) > FxShipped.WIDE and not o.dark
		if wide then
			o = table.clone(o)
			o.color, o.bright = FxShipped.ringHue(o.color, whose(o.own)), min(o.bright or 0, 1.2)
		end
		-- (few: the engine's own ring, lying flat; it costs nothing to move)
		if tier == "low" or o.own == false or nB > caps.beams * 0.7 then
			return flatOne(tex, o, 0.9, { t = if kind == "circle" then "vortex" else "ring" })
		end
		local list = {}
		for i = 1, D.arcs or 4 do
			local l = takeBeam(o.own)
			if l then
				l.i = i
				l.w = if D.taper then 0.7 + (i % 3) * 0.3 else 1
				l.off = if D.taper then (i % 2) * 0.35 else 0
				light(l, o, 10)
				table.insert(list, l)
			end
		end
		if #list == 0 then
			return flatOne(tex, o, 0.9)
		end
		if kind == "circle" then
			flatOne(tex, o, 0.8)
		end
		local each = 2 * pi / (D.arcs or 4)
		local span = each * (D.span or 1)
		local a0 = math.random() * 6
		local pos = o.at + n * (0.05 + (o.lift or 0))
		group(o, list, life, function(k, age)
			local size = at(o.size, k, 1)
			local r = size * 0.5 * 0.93
			local w = clamp(size * (o.thick or D.w or 0.03) * (1 - k * 0.5), 0.05, if wide then FxShipped.THIN else 0.95) -- (a line of light, however far it runs: never a flat band)
			local mid = pos + (if o.follow then o.follow() else Vector3.zero)
			local turn = a0 + math.rad(o.spin or 0) * age
			local c = 4 / 3 * math.tan(span / 4) * r
			for _, l in list do
				local s0 = turn + (l.i + l.off) * each
				local s1 = s0 + span * l.w ^ 0.3 * (if D.taper then 0.86 else 1)
				local p0, p1 = x * cos(s0) + u * sin(s0), x * cos(s1) + u * sin(s1)
				bendTo(l, mid + p0 * r, u * cos(s0) - x * sin(s0), mid + p1 * r, u * cos(s1) - x * sin(s1), c)
				l.beam.Width0, l.beam.Width1 = if D.taper then w * 0.15 else w, w * l.w
			end
			veil(list, at(o.alpha, k, 1))
		end)
		return true
	elseif kind == "hex" then
		if tier == "low" or life < 0.36 or nB > caps.beams * 0.6 then
			return flatOne(tex, o, 0.85, { t = "ring" })
		end
		local list = {}
		for i = 1, 6 do
			local l = takeBeam(o.own)
			if l then
				l.i = i
				light(l, o, 1)
				table.insert(list, l)
			end
		end
		flatOne("molten", o, 0.3)
		group(o, list, life, function(k)
			local size = at(o.size, k, 1)
			if not fitted[list] or abs(size - fitted[list]) > 0.02 * size then
				fitted[list] = size
				for _, l in list do
					local s0, s1 = l.i * pi / 3, (l.i + 1) * pi / 3
					local p0, p1 = o.at + (x * cos(s0) + u * sin(s0)) * size * 0.46, o.at + (x * cos(s1) + u * sin(s1)) * size * 0.46
					bendTo(l, p0, p1 - p0, p1, p1 - p0, 0)
					l.beam.Width0, l.beam.Width1 = min(0.95, size * 0.035), min(0.95, size * 0.035)
				end
			end
			veil(list, at(o.alpha, k, 1))
		end)
		return #list > 0
	elseif kind == "crack" then
		-- broken floor: a dark breath of soot, and cracks running out from the middle, thin at their ends
		local lit = not o.dark and (o.bright or 0) > 1
		if not lit then
			flatOne(tex, { own = o.own, at = o.at, normal = n, up = u, delay = o.delay, life = life, size = o.size, alpha = o.alpha, color = Color3.fromRGB(16, 13, 14), dark = true }, 0.55, { dark = true })
		end
		local list = {}
		local long = max(1, o.aspect or 1)
		local m = if tier == "low" then 3 elseif long > 1.5 then 4 else D.n or 5
		if long > 1.5 then
			-- (one that runs: it goes from side to side, thick where it began, and throws off a branch)
			local from = -x * long * 0.5
			local swing = if math.random() < 0.5 then 1 else -1
			for i = 1, m do
				local to = x * long * (i / m - 0.5) + u * swing * (if i == m then 0 else 0.1 + math.random() * 0.14)
				swing = -swing
				for branch = 0, (if i % 2 == 1 and tier ~= "low" then 1 else 0) do
					local l = takeBeam(o.own)
					if l then
						light(l, if lit then o else { dark = true }, 3, if lit then o.color else Color3.fromRGB(14, 11, 12), if lit then (o.color1 or o.color) else Color3.fromRGB(14, 11, 12))
						l.p0 = if branch == 0 then from else to
						l.p1 = if branch == 0 then to else to + x * long * 0.12 + u * -swing * (0.25 + math.random() * 0.2)
						l.w0 = (if branch == 0 then 0.13 - i / m * 0.06 else 0.05)
						l.w1 = if branch == 0 then (if i == m then 0.01 else 0.13 - (i + 1) / m * 0.06) else 0.008
						table.insert(list, l)
					end
				end
				from = to
			end
			group(o, list, life, function(k)
				local size = at(o.size, k, 1)
				if not fitted[list] or abs(size - fitted[list]) > 0.02 * size then
					fitted[list] = size
					for _, l in list do
						local base = o.at + n * 0.05
						bendTo(l, base + l.p0 * size, l.p1 - l.p0, base + l.p1 * size, l.p1 - l.p0, 0)
						l.beam.Width0, l.beam.Width1 = min(size * l.w0, 0.8), min(size * l.w1, 0.8)
					end
				end
				veil(list, at(o.alpha, k, 1))
			end)
			return true
		end
		local a0 = math.random() * 6
		for i = 1, m do
			local l = takeBeam(o.own)
			if l then
				local a = a0 + i / m * 2 * pi + (math.random() - 0.5) * 0.7
				local d = x * cos(a) + u * sin(a)
				l.d, l.far = d, 0.3 + math.random() * 0.2
				l.bow = n:Cross(d).Unit * (math.random() - 0.5) * 1.4
				light(l, if lit then o else { dark = true }, 5, if lit then o.color else Color3.fromRGB(14, 11, 12), if lit then (o.color1 or o.color) else Color3.fromRGB(14, 11, 12))
				table.insert(list, l)
			end
		end
		group(o, list, life, function(k)
			local size = at(o.size, k, 1)
			if not fitted[list] or abs(size - fitted[list]) > 0.02 * size then
				fitted[list] = size
				for _, l in list do
					local p0, p1 = o.at + n * 0.05 + l.d * size * 0.04, o.at + n * 0.05 + l.d * size * l.far
					local L = (p1 - p0).Magnitude
					bendTo(l, p0, l.d.Unit + l.bow, p1, l.d.Unit - l.bow, L * 0.4)
					l.beam.Width0, l.beam.Width1 = clamp(size * 0.035, 0.1, 0.5), 0.02
				end
			end
			veil(list, at(o.alpha, k, 1))
		end)
		return true
	elseif kind == "arc" then
		-- a crescent: thin where the blow began, thickest two thirds along, drawn as the blade passes
		local parts = if tier == "low" or o.own == false then 2 else 3
		if tier == "low" and (o.bright or 0) < 1 then
			return true -- (its shadow layer: not here)
		end
		local list = {}
		for i = 1, parts do
			local l = takeBeam(o.own)
			if not l then
				break
			end
			l.i = i
			light(l, o, 8, nil, nil)
			table.insert(list, l)
		end
		if #list < parts then
			for _, l in list do
				giveBeam(l)
			end
			return false
		end
		local from, to = math.rad(D.from), math.rad(D.to)
		local back = o.wipeBack == true
		if back then
			from, to = to, from
		end
		local span = (to - from) / parts
		local core = (o.bright or 1) > 2.4 -- (the hot layer runs along the edge, thinner)
		local function thick(q: number): number
			q = clamp(q, 0, 1)
			return if q < D.peak then (q / D.peak) ^ 1.4 else ((1 - q) / (1 - D.peak)) ^ 0.7
		end
		group(o, list, life, function(k, age)
			local size = at(o.size, k, 1)
			local r = size * D.r
			local w = min(size * D.w, 2.7) * (if core then 0.42 else 1) -- (a blade of light however big the swing: never a broad band)
			local c = camera()
			if c then
				-- (seen from its side it is a line, from above it is all there)
				w *= 0.16 + 0.84 * abs((c.Position - o.at).Unit:Dot(n))
			end
			local head, tail = 1.3, 0
			if o.wipe then
				head = (if o.headAt then o.headAt(age) else age / o.wipe) * 1.06
				tail = clamp((age - o.wipe * 0.7) / max(0.02, life - o.wipe * 0.7), 0, 1) ^ 2
			end
			local a = at(o.alpha, k, 1)
			local mid = o.at + n * (0.03 + (o.lift or 0)) + (if o.follow then o.follow() else Vector3.zero)
			local bend = 4 / 3 * math.tan(abs(span) / 4)
			for _, l in list do
				local q0, q1 = (l.i - 1) / parts, l.i / parts
				local s0, s1 = from + span * (l.i - 1), from + span * l.i
				local w0, w1 = w * thick(q0), w * thick(q1)
				-- (its outer side stays on the blade's circle, whatever it is thick)
				local r0, r1 = r - w0 / 2, r - w1 / 2
				local e0, e1 = x * cos(s0) + u * sin(s0), x * cos(s1) + u * sin(s1)
				local way = if span > 0 then 1 else -1
				bendTo(l, mid + e0 * r0, (u * cos(s0) - x * sin(s0)) * way, mid + e1 * r1, (u * cos(s1) - x * sin(s1)) * way, bend * (r0 + r1) / 2)
				l.beam.Width0, l.beam.Width1 = max(0.02, w0), max(0.02, w1)
				local function veilAt(q: number): number
					local show = clamp((head - q) / 0.06, 0, 1) * clamp((q - tail + 0.2) / 0.36, 0, 1)
					return clamp(1 - a * (if o.wipe then show else 1), 0, 1)
				end
				l.beam.Transparency = NumberSequence.new({ K(0, veilAt(q0)), K(0.33, veilAt(q0 + (q1 - q0) * 0.33)), K(0.66, veilAt(q0 + (q1 - q0) * 0.66)), K(1, veilAt(q1)) })
			end
		end)
		return true
	end
	return false
end

-- a moving point and the light behind it: one beam from where it is to where it was
function FxShipped.trail(posOf: () -> Vector3?, o: any): boolean
	local so = o.sprite or {}
	local l = takeBeam(so.own)
	if not l then
		return false
	end
	local wide = if type(so.size) == "table" then so.size[1][2] else tonumber(so.size) or 0.6
	-- (drawn out along its way: its picture's own thinness; never a slab)
	wide = min(wide * (if so.align then max(0.2, so.aspect or 0.35) else 1), 0.7)
	pcall(light, l, { color = so.color, bright = so.bright or 1.6 }, 8, so.color or WHITE, so.color1 or so.color or WHITE)
	-- (its head comes to a point: a beam's end is cut straight, and from near a trail began like a sheet of paper)
	local nose = if wide > 0.24 then takeBeam(so.own) else nil
	if nose then
		pcall(light, nose, { color = so.color, bright = so.bright or 1.6 }, 2, so.color or WHITE, so.color or WHITE)
	end
	local lag = clamp((so.life or 0.2) * 0.8, 0.06, 0.3)
	local dur = o.dur or 0.3
	local past: { any } = {}
	local e = { kind = "b", list = { l, nose }, t = 0, delay = 0, life = dur + lag, till = dur + lag }
	e.f = function(_, age)
		if nose then
			nose.beam.Enabled = false
		end
		if age <= dur then
			local p = posOf()
			if typeof(p) ~= "Vector3" then
				e.till = 0
				return
			end
			if past[1] and (p - past[1].p).Magnitude > 12 then
				table.clear(past) -- (moved there, not swung there)
			end
			table.insert(past, 1, { p = p, t = age })
		end
		while #past > 2 and age - past[#past - 1].t > lag do
			table.remove(past)
		end
		local a, z = past[1], past[#past]
		if not a or #past < 2 or (a.p - z.p).Magnitude < 0.05 or (age > dur and #past < 3) then
			l.beam.Enabled = false
			if age > dur then
				e.till = 0
			end
			return
		end
		l.beam.Enabled = true
		local m = past[floor(#past / 2) + 1].p
		local ab, bc = m - a.p, z.p - m
		local L = (z.p - a.p).Magnitude
		bendTo(l, a.p, ab * 2 - bc, z.p, bc * 2 - ab, L * 0.34)
		l.beam.Width0, l.beam.Width1 = wide, 0.02
		l.beam.Transparency = NumberSequence.new(if age > dur then 0.5 else 0.1, 1)
		local way = a.p * 2 - m - (m - z.p) * 0.3 -- (the way it is going)
		if nose and (way - a.p).Magnitude > 0.05 then
			nose.beam.Enabled = true
			local d = (way - a.p).Unit
			bendTo(nose, a.p, d, a.p + d * min(wide * 1.8, L * 0.5), d, 0)
			nose.beam.Width0, nose.beam.Width1 = wide, 0.02
			nose.beam.Transparency = NumberSequence.new(if age > dur then 0.5 else 0.1)
		end
	end
	add(e)
	return true
end

-- ── A NEON PART, AS LIGHT. Long ones are a soft-ended Beam along them, round ones a soft light, flat
-- ones a glow lying there. `p` is only a table with a part's own names
local THIN = 0.6 -- (thinner than this a Beam needs no soft sides)
local STUB = 8 -- (but one shorter than so many times its width is a small block without them)
function FxShipped.bar(props: any, dur: number, f: ((any, number) -> ())?): any?
	local p: any = { Name = props.Name or "Light", Size = props.Size or Vector3.one, CFrame = props.CFrame or F(0, 0, 0), Color = props.Color or WHITE, Transparency = props.Transparency or 0, Material = Enum.Material.Neon }
	local function run(k: number)
		if f then
			f(p, k)
		end
	end
	local function dims(): (number, number, number, Vector3)
		local s, cf = p.Size, p.CFrame
		local x, y, z = s.X, s.Y, s.Z
		local L = max(x, y, z)
		local low = min(x, y, z)
		local axis = if L == x then cf.RightVector elseif L == y then cf.UpVector else cf.LookVector
		return L, x + y + z - L - low, low, axis
	end
	if not pcall(run, 0.5) then
		return nil
	end
	local L0, W0, T0 = dims()
	if T0 < 0.16 and W0 > 1 and L0 < W0 * 1.6 then
		-- (a flat disc: one soft light lying there, its size and its fading read off f)
		local size, alpha = {}, {}
		local normal, pos, color = V(0, 1, 0), p.CFrame.Position, p.Color
		for _, k in { 0, 0.15, 0.35, 0.6, 0.8, 1 } do
			pcall(run, k)
			table.insert(size, { k, max(p.Size.X, p.Size.Y, p.Size.Z) * 1.25 })
			table.insert(alpha, { k, clamp(1 - p.Transparency, 0, 1) })
			local s = p.Size
			local t = min(s.X, s.Y, s.Z)
			normal = if t == s.X then p.CFrame.RightVector elseif t == s.Y then p.CFrame.UpVector else p.CFrame.LookVector
			pos = p.CFrame.Position
		end
		flatOne("molten", { at = pos, normal = if normal.Y < 0 then -normal else normal, life = dur, size = size, alpha = alpha, color = color, bright = 1.6 }, 0.8)
		return p
	end
	local l = takeBeam(nil, if L0 < W0 * 1.6 or W0 >= THIN then TEX.glow else nil)
	if not l then
		return nil
	end
	l.soft, l.veil, l.tint = nil, nil, nil
	pcall(light, l, { color = p.Color, bright = 2.2 }, 6)
	local function pose(k: number)
		run(k)
		local L, W, _, axis = dims()
		local mid = p.CFrame.Position
		local round = L < W * 1.6
		if round then
			local c = camera()
			axis = if c then c.RightVector else V(1, 0, 0)
			L *= 1.5
			W = L
		end
		local soft = round or W >= THIN or L < W * STUB
		if soft ~= l.soft then
			l.soft = soft
			local texture = if soft then swap[TEX.glow] or TEX.glow else ""
			if l.tex ~= texture then
				l.tex = texture
				l.beam.Texture = texture
				l.beam.TextureMode = Enum.TextureMode.Stretch
				l.beam.TextureSpeed = 0
			end
			l.veil = nil
		end
		local a, b = mid - axis * L / 2, mid + axis * L / 2
		l.a.CFrame, l.b.CFrame = along(a, axis), along(b, axis)
		local w = max(0.02, if round then W elseif soft then W * 1.9 else W * 1.2)
		l.beam.Width0, l.beam.Width1 = w, w
		if l.tint ~= p.Color then
			l.tint = p.Color
			l.beam.Color = ColorSequence.new(p.Color)
		end
		local t = clamp(p.Transparency, 0, 1)
		if not l.veil or abs(t - l.veil) > 0.02 then
			l.veil = t
			l.beam.Transparency = if soft then NumberSequence.new(0.3 + 0.7 * t) else NumberSequence.new({ K(0, 1), K(0.22, t), K(0.78, t), K(1, 1) })
		end
	end
	if not pcall(pose, 0) then
		giveBeam(l)
		return nil
	end
	local e = { kind = "b", list = { l }, t = 0, delay = 0, life = max(0.02, dur), till = max(0.02, dur), f = pose, bar = true }
	add(e)
	return p
end

-- A PART SOMEBODY MADE FOR THEMSELVES and goes on moving, sizing and fading (tweens and all) is the
-- same: the part is there and never seen, and the light it wears follows it, whatever its shape.
--   a rod, a splinter   one Beam along it (thinning to its point, for a wedge)
--   a ball, a lump      a soft glow: two crossed Beams, so it is round from every side
--   a disc              its rim as a line of light, four curved Beams, over a faint see-through fill
--   a flat sheet        two crossed soft Beams as wide as it is
-- (all: any material, not only Neon)
local NAMES = { "Size", "Transparency", "Color" }
-- hidden for good: a LocalTransparencyModifier alone comes back off anything under a player's own
-- character (Roblox's camera script sets it for every part there), and the lit block with it
local function ghost(p: any)
	pcall(function()
		-- (one rounded by a mesh of its own has only that one drawn)
		local none = p:FindFirstChildOfClass("SpecialMesh") or Instance.new("SpecialMesh")
		none.Name = "Ghost"
		none.MeshType = Enum.MeshType.Brick
		none.Scale = Vector3.zero
		none.Parent = p
	end)
	pcall(function()
		p.LocalTransparencyModifier = 1
	end)
end
FxShipped.ghost = ghost
-- a part's own colour: client/LightGuard takes a Neon part down to 0.61, Hunter/NeonRule a big one to
-- 0.82, and either may have been there first
local function hue(p: any): Color3
	local c = p.Color
	local toned = if p:GetAttribute("WasNeon") then 0.82 elseif p:GetAttribute("NeonToned") then 0.61 else nil
	if not toned then
		return c
	end
	local k = min(1 / toned, 1 / max(c.R, c.G, c.B, 0.01))
	return if k > 1 then Color3.new(min(1, c.R * k), min(1, c.G * k), min(1, c.B * k)) else c
end
FxShipped.hue = hue
local function strand(p: any, a: any, b: any, soft: boolean): any
	local beam = Instance.new("Beam")
	beam.Name = "Worn"
	beam.Attachment0, beam.Attachment1 = a, b
	beam.FaceCamera = true
	beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, 1, 2.4
	beam.Segments = 6
	if soft then
		beam.Texture = swap[TEX.glow] or TEX.glow
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureSpeed = 0
	end
	return beam
end
local function spot(p: any): any
	local a = Instance.new("Attachment")
	a.Name = "Worn"
	a.Parent = p
	return a
end
local LETTER = { "X", "Y", "Z" }
local AXIS = { X = Vector3.xAxis, Y = Vector3.yAxis, Z = Vector3.zAxis }
-- (an attachment standing at `at` in the part, its way along `way`: a Beam bends along that)
local function face(a: any, at: Vector3, way: Vector3)
	local across = if abs(way.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
	local z = way:Cross(across).Unit
	a.CFrame = CFrame.fromMatrix(at, way, z:Cross(way), z)
end
-- (as: it is a rod whatever its size says now. "rod" for a disc about to be drawn out into a column,
-- "Z" for a line that will be drawn out along its Z. world: a lamp or a sign that is always there, not
-- an effect: a round one keeps its faint fill)
function FxShipped.wear(p: any, all: boolean?, as: string?, world: boolean?): boolean
	local ok, done = pcall(function()
		local wedge = p.ClassName == "WedgePart" or p.ClassName == "CornerWedgePart"
		if (p.ClassName ~= "Part" and not wedge) or p:GetAttribute("Worn") or (p.Material ~= Enum.Material.Neon and not all) then
			return false
		end
		local shape = if wedge then Enum.PartType.Wedge else p.Shape
		local s = p.Size
		local L, low = max(s.X, s.Y, s.Z), min(s.X, s.Y, s.Z)
		local W = s.X + s.Y + s.Z - L - low
		if L <= 0.4 and p.Name ~= "Bar" and not as then
			-- (a spark: it is one while it stays that small)
			local grown: any
			grown = p:GetPropertyChangedSignal("Size"):Connect(function()
				if max(p.Size.X, p.Size.Y, p.Size.Z) > 0.45 then
					grown:Disconnect()
					FxShipped.wear(p, all, as, world)
				end
			end)
			return false
		end
		local cylinder = shape == Enum.PartType.Cylinder
		local kind = if as then "rod"
			elseif shape == Enum.PartType.Ball then "ball"
			elseif p.Name == "Bar" then "rod"
			elseif cylinder and s.X < 0.3 * max(s.Y, s.Z) then "disc"
			elseif L >= W * 1.6 then "rod"
			elseif low < 0.3 * W then "sheet"
			else "ball"
		local fit: () -> ()
		local beams: { any } = {}
		local soft, strength = true, 1
		local refade: (() -> ())? = nil
		if kind == "rod" then
			local along0 = if p.Name == "Bar" or as == "Z" then "Z" elseif cylinder or L == s.X then "X" elseif L == s.Y then "Y" else "Z"
			local a, b = spot(p), spot(p)
			local broad = W >= THIN or as == "rod"
			soft = broad
			beams[1] = strand(p, a, b, soft)
			local tip = if shape == Enum.PartType.Wedge or shape == Enum.PartType.CornerWedge then 0.15 else 1
			fit = function()
				local size = p.Size
				local half = size[along0] / 2
				a.Position, b.Position = AXIS[along0] * -half, AXIS[along0] * half
				local wide = size.X + size.Y + size.Z - size[along0] - min(size.X, size.Y, size.Z)
				-- (a short one with hard edges is a white block, and a ring of them is a ring of blocks: it glows
				-- to nothing at its rim instead. It may be laid out longer, or drawn in, at any moment)
				local glows = broad or size[along0] < wide * STUB
				if glows ~= soft then
					soft = glows
					beams[1].Texture = if soft then swap[TEX.glow] or TEX.glow else ""
					beams[1].TextureMode, beams[1].TextureSpeed = Enum.TextureMode.Stretch, 0
					if refade then
						refade()
					end
				end
				local w = max(0.02, wide * (if soft then 1.9 else 1.3))
				beams[1].Width0, beams[1].Width1 = w, w * tip
			end
		elseif kind == "disc" then
			local spots = {}
			for i = 1, 4 do
				spots[i] = spot(p)
			end
			for i = 1, 4 do
				beams[i] = strand(p, spots[i], spots[i % 4 + 1], false)
				beams[i].Segments = if tier == "low" then 6 else 10
			end
			soft = false
			-- (inside a pale one, where a see-through round was: half a hoop each way, a little smaller)
			local pale = not world and max(p.Color.R, p.Color.G, p.Color.B) > 0.3
			local inner = {}
			if pale and tier ~= "low" then
				inner = { spot(p), spot(p) }
				for i = 1, 2 do
					beams[4 + i] = strand(p, inner[i], inner[3 - i], false)
					beams[4 + i].Segments = 10
				end
			end
			fit = function()
				local size = p.Size
				local r = max(size.Y, size.Z) / 2
				for i, a in inner do
					local t = (i - 1) * pi + 0.6
					face(a, V(0, cos(t), sin(t)) * r * 0.58, V(0, -sin(t), cos(t)))
				end
				for i, a in spots do
					local t = (i - 1) * pi / 2
					face(a, V(0, cos(t), sin(t)) * r, V(0, -sin(t), cos(t)))
				end
				local w = clamp(r * 0.05, 0.06, 0.45)
				for i, b in beams do
					local bend = r * (if i > 4 then 0.58 * 4 / 3 else 0.5523)
					b.CurveSize0, b.CurveSize1 = bend, bend
					b.Width0, b.Width1 = w, if i > 4 then w * 0.2 else w
				end
			end
		else
			-- (one along each of its two longest ways)
			local thin = 1
			for i = 2, 3 do
				if s[LETTER[i]] < s[LETTER[thin]] then
					thin = i
				end
			end
			if kind == "ball" then
				thin = 3
			end
			local ends = {}
			for i = 1, 3 do
				if i ~= thin then
					local a, b = spot(p), spot(p)
					table.insert(ends, { LETTER[i], a, b })
					table.insert(beams, strand(p, a, b, true))
				end
			end
			strength = 0.75
			local swell = if kind == "ball" then 1.5 else 1.25
			fit = function()
				local size = p.Size
				for i, e in ends do
					local long, wide = size[e[1]] * swell, size[ends[3 - i][1]] * swell
					e[2].Position, e[3].Position = AXIS[e[1]] * -long / 2, AXIS[e[1]] * long / 2
					beams[i].Width0, beams[i].Width1 = max(0.02, wide), max(0.02, wide)
				end
			end
		end
		local seen = -1
		local function fade()
			local t = 1 - (1 - clamp(p.Transparency, 0, 1)) * strength
			if abs(t - seen) > 0.03 or (t >= 1 and seen < 1) then
				seen = t
				local curve = if soft or kind == "disc" then NumberSequence.new(t) else NumberSequence.new({ K(0, 1), K(0.18, t), K(0.82, t), K(1, 1) })
				for _, b in beams do
					b.Transparency = curve
				end
			end
		end
		local function tint()
			for _, b in beams do
				b.Color = ColorSequence.new(hue(p))
			end
		end
		fit()
		fade()
		tint()
		refade = function()
			seen = -1
			fade()
		end
		for i, f in { fit, fade, tint } do
			pcall(function()
				p:GetPropertyChangedSignal(NAMES[i]):Connect(f)
			end)
		end
		for _, b in beams do
			b.Parent = p
		end
		if kind == "disc" then
			-- (a dark one's fill stays, see-through and plain, as faint as the caller fades it and fainter: a
			-- hole. A pale one would be a sheet lying there: only its hoops are seen)
			p.Material = Enum.Material.SmoothPlastic
			local dark = max(p.Color.R, p.Color.G, p.Color.B) <= 0.3
			if dark or world then
				pcall(function()
					p.LocalTransparencyModifier = 0.62
				end)
			else
				ghost(p)
			end
			p:SetAttribute("Worn", "rim")
		else
			ghost(p)
			p:SetAttribute("Worn", true)
			if p.Material == Enum.Material.Neon then
				p.Material = Enum.Material.SmoothPlastic -- (client/LightGuard dims every Neon part it finds, and its light with it)
			end
		end
		return true
	end)
	return ok and done == true
end
-- (a thing that IS solid, made by hand: a stone, a slab, a splinter of ice. Never a plain block: a
-- chip or a splinter, by its shape)
local cuts = 0
function FxShipped.cut(p: any): any
	-- (a wide one you see through, or a sheet: strokes of light in its place, client/FxFigure)
	local ok, lit = pcall(function()
		local F = (require((script.Parent :: any).FxFigure) :: any)
		if p:GetAttribute("OfLight") then
			return true
		elseif p.ClassName ~= "Part" or p.Shape == Enum.PartType.Ball then
			return false
		end
		local function boxed(): boolean
			if p.Shape == Enum.PartType.Cylinder then
				return F.sheet(p.Size, p.Transparency, p.Color)
			end
			return F.wide(p.Size, p.Transparency, p.Material)
		end
		local function light()
			Watch.try("a box as light", F.unbox, p, (require((script.Parent :: any).CombatFx) :: any).tier() == "low")
		end
		if boxed() then
			light()
			return true
		elseif p.Transparency > 0.05 and p.Transparency < 0.95 then
			-- (it may only be small for now)
			local conn: any
			conn = p:GetPropertyChangedSignal("Size"):Connect(function()
				if conn and boxed() then
					conn:Disconnect()
					conn = nil
					light()
				end
			end)
		end
		return false
	end)
	if ok and lit then
		return p
	end
	pcall(function()
		if p.ClassName == "Part" and p.Shape == Enum.PartType.Block then
			local s = p.Size
			cuts += 1
			-- (a big one always comes to a point: a wedge that size is a ramp, or a plank)
			local big = max(s.X, s.Y, s.Z) >= 2.4
			p.Shape = if not big and (s.Y < 0.4 * max(s.X, s.Z) or (s.Y <= 1.4 * max(s.X, s.Z) and cuts % 2 == 0)) then Enum.PartType.Wedge else Enum.PartType.CornerWedge
		end
	end)
	return p
end

-- (what every maker of loose parts hands them to, made and shaped: light is worn, a solid is cut)
function FxShipped.dress(p: any, as: string?): any
	if p.Material == Enum.Material.Neon then
		FxShipped.wear(p, false, as)
	elseif p.Transparency < 1 and p.Size.Magnitude > 0.3 then
		FxShipped.cut(p)
	end
	return p
end

-- ── the clock (client/FxSprites.step) ──
function FxShipped.step(dt: number)
	for i = #jobs, 1, -1 do
		local j = jobs[i]
		j.t += dt
		if j.gone then
			jobs[i] = jobs[#jobs]
			table.remove(jobs)
			continue
		end
		local ok = true
		if j.kind == "e" then
			if not j.out and j.t >= j.delay then
				j.out = true
				ok = Watch.try("Emit", function()
					if j.follow then
						j.r.att.CFrame = j.cf + j.follow()
					end
					j.r.pe:Emit(j.n)
				end)
			elseif j.out and j.follow and j.t < j.till then
				ok = pcall(function()
					j.r.att.CFrame = j.cf + j.follow()
				end)
			end
		elseif j.t >= j.delay then
			local age = j.t - j.delay
			ok = Watch.try("a beam's motion", j.f, clamp(age / j.life, 0, 1), age)
		end
		if not ok or j.t >= j.till then
			jobs[i] = jobs[#jobs]
			table.remove(jobs)
			if j.kind == "e" then
				giveEmitter(j.r)
			else
				for _, l in j.list do
					giveBeam(l)
				end
			end
		end
	end
end
function FxShipped.busy(): boolean
	return #jobs > 0
end
function FxShipped.cleanup()
	for _, j in jobs do
		if j.gone then
			continue
		end
		if j.kind == "e" then
			pcall(function()
				j.r.pe:Clear()
			end)
			giveEmitter(j.r)
		else
			for _, l in j.list do
				giveBeam(l)
			end
		end
	end
	table.clear(jobs)
end
function FxShipped.caps(): any
	return caps
end
function FxShipped.counts(): any
	return { emitters = nE, beams = nB, made = FxShipped.made }
end

return FxShipped
