--[[
	WHAT A MONARCH LEAVES STANDING, DRAWN (BitLeveling, ORIGINAL; Hunter/Reign,
	server/HunterLive/Reigns). Two kinds of thing:

	  { fx = "reign", id, ev, player, ... }    what stands in the world: a blade, a patch of roots.
	                                           It is there exactly as long as it works.
	  their moves                              client/PlayFx hands each beat to MOVES[play][ev]
	Each Monarch's own looks are in client/ReignLooks, built from client/FxPieces.

		ReignFx.on(msg)
		ReignFx.join(ON, kit, tools)     (client/PlayFx, as it starts: adds the moves' beats)
		ReignFx.form(ch, tier, quiet) -> bool   what a Monarch wears (client/FormFx moves it); false: none of its own
		                                 (quiet: without its own small entrance)
		ReignFx.out() -> number          things standing now (tests read it)

	Built with client/SkillFx's own tools: no second effects system. Solid shapes first, very little
	glow. At most CAP things of everybody's together (LOW of them on Low graphics; yours come first).
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Watch = require(script.Parent:WaitForChild("FxWatch")) :: any
local ReignFx = {}

local V = Vector3.new
local CAP, LOW = 70, 16
local K: any = nil
local function kit(): any
	if not K then
		K = (require(script.Parent:WaitForChild("SkillFx")) :: any).kit
	end
	return K
end
local function low(): boolean
	local ok, is = pcall(function()
		return (require(script.Parent:WaitForChild("Graphics")) :: any).applied == "low"
	end)
	return ok and is == true
end
local function me(id: any): boolean
	local p = Players.LocalPlayer
	return p ~= nil and p.UserId == id
end

-- ── what stands: [who .. ":" .. id] = { parts, untilT, step? } ──
local live: { [string]: any } = {}
local order: { string } = {}
local running: any = nil
local function gone(key: string, fade: number?)
	local h = live[key]
	if not h then
		return
	end
	if h.body then -- (a real body: it goes its own way, client/CalledBodies)
		pcall(h.body.drop, h.body, math.max(0.1, fade or 0.3))
	end
	live[key] = nil
	local at = table.find(order, key)
	if at then
		table.remove(order, at)
	end
	for _, p in h.parts do
		if p.Parent then
			K.tween(p, fade or 0.3, { Transparency = 1 })
			-- (a bank of smoke stops being fed, and what is in the air thins out by itself)
			local fog = p:FindFirstChild("Fog")
			if fog then
				(fog :: any).Enabled = false
			end
			K.debris(p, if fog then 2.8 else (fade or 0.3) + 0.1)
		end
	end
end
local function stand(d: any, id: number, parts: { BasePart }, left: number, step: any?): any
	local key = tostring(d.player) .. ":" .. id
	gone(key, 0.05)
	local most = if low() then LOW else CAP
	if #order >= most then
		-- (the oldest of somebody else's goes first)
		local mine = tostring(Players.LocalPlayer and Players.LocalPlayer.UserId) .. ":"
		local out = order[1]
		for _, k in order do
			if string.sub(k, 1, #mine) ~= mine then
				out = k
				break
			end
		end
		gone(out, 0.1)
	end
	local h = { parts = parts, untilT = os.clock() + left + 1, step = step, t = 0, theirs = Watch.theirs }
	live[key] = h
	table.insert(order, key)
	if not running then
		running = RunService.RenderStepped:Connect(function(dt: number)
			local now = os.clock()
			for k, x in live do
				if now > x.untilT or (x.parts[1] and not x.parts[1].Parent) then
					gone(k)
				elseif x.step then
					x.t += dt
					local ok, err = Watch.as(x.theirs, x.step, x, dt, x.t)
					if not ok then
						Watch.fail("a Monarch's " .. k, err)
						x.step = nil
					end
				end
			end
		end)
	end
	return h
end
local function of(d: any, id: number): any
	return live[tostring(d.player) .. ":" .. id]
end
function ReignFx.out(): number
	return #order
end

-- ══ SHAPES: nothing a Monarch wears or leaves standing is ever a box ═════════
-- a look says how much room a thing takes (Size, as if it were a box) and what it is (As):
--	rod     round, along its longest side: a staff, a bar, a pillar, a rope (rodZ: along its own Z,
--	        for one that is drawn out later)
--	disc    round and flat, across its thinnest side: a shield, a plate, a lid
--	blade   a point at the top: its right side straight, its left side running in to it (edge: the
--	        other way round; the two side by side are one leaf, G.leaf)
--	fang    the same, with its point at the bottom (tooth: the other way round)
--	sheet   thick at its foot, thin at its top, its back leaning in: cloth, a page, a wave
--	stone   a point over one corner: rock, ice, horn
--	ball
-- said nothing: light is worn as light (client/FxShipped), anything else is a stone. Nothing here has
-- to be loaded, so it looks the same on every device. A cylinder lies along its own X and a wedge
-- slopes along its own Z, so each part keeps the turn between the thing and itself: move and size one
-- with G.put and G.size, and ask where it is with G.at.
local HALF = math.pi / 2
local LIE = { X = CFrame.identity, Y = CFrame.Angles(0, 0, HALF), Z = CFrame.Angles(0, HALF, 0) }
local SLOPE = { blade = CFrame.Angles(0, HALF, 0), edge = CFrame.Angles(0, -HALF, 0), fang = CFrame.Angles(0, HALF, math.pi), tooth = CFrame.Angles(0, -HALF, math.pi) }
local made: { [BasePart]: any } = setmetatable({}, { __mode = "k" }) :: any
local function sized(how: any, s: Vector3): Vector3
	if how.same then
		return s
	elseif how.slope then
		return V(s.Z, s.Y, s.X)
	end
	local a = how.axis
	local long = (s :: any)[a]
	local wide = (s.X + s.Y + s.Z - long) / 2
	return V(long, wide, wide)
end
local function howOf(as: string?, s: Vector3): (any, Enum.PartType?)
	if as == nil or as == "stone" then
		return nil, if as then Enum.PartType.CornerWedge else nil
	elseif as == "ball" then
		return nil, Enum.PartType.Ball
	elseif as == "sheet" then
		return { same = true, turn = CFrame.Angles(0, math.pi, 0) }, Enum.PartType.Wedge
	elseif SLOPE[as] then
		return { slope = true, turn = SLOPE[as] }, Enum.PartType.Wedge
	end
	local axis = if as == "rodZ" then "Z" else nil
	if not axis then
		local want = if as == "disc" then math.min(s.X, s.Y, s.Z) else math.max(s.X, s.Y, s.Z)
		axis = if s.Y == want then "Y" elseif s.X == want then "X" else "Z"
	end
	return { axis = axis, turn = LIE[axis :: string] }, Enum.PartType.Cylinder
end
local function put(p: BasePart, cf: CFrame)
	if not p.Parent then
		return -- (its time was up before its last step)
	end
	local how = made[p]
	p.CFrame = if how then cf * how.turn else cf
end
local function size(p: BasePart, s: Vector3)
	if not p.Parent then
		return
	end
	local how = made[p]
	p.Size = if how then sized(how, s) else s
end
local function at(p: BasePart): CFrame
	local how = made[p]
	return if how then p.CFrame * how.turn:Inverse() else p.CFrame
end
local function shipped(): any
	return require(script.Parent:WaitForChild("FxShipped")) :: any
end
local function solid(props: any, life: number): BasePart
	props.Material = props.Material or Enum.Material.SmoothPlastic
	props.CastShadow = false
	local as, s, cf = props.As, props.Size, props.CFrame or CFrame.identity
	props.As = nil
	if as == nil and not props.Shape and props.Material ~= Enum.Material.Neon then
		as = "stone"
	end
	local how, form = howOf(as, s)
	props.Shape = form or props.Shape
	if how then
		props.Size, props.CFrame = sized(how, s), cf * how.turn
	end
	local p = K.part(props, life)
	made[p] = how
	return p
end
-- a pointed leaf, sword blade or feather: two halves, each its own shade (down: its point at the
-- bottom). They are two of the caller's parts, so they come and go with the rest
local function leaf(make: (Vector3, CFrame, Color3, string) -> BasePart, s: Vector3, cf: CFrame, a: Color3, b: Color3, down: boolean?): (BasePart, BasePart)
	local half = V(s.X / 2, s.Y, s.Z)
	return make(half, cf * CFrame.new(-s.X / 4, 0, 0), a, if down then "fang" else "blade"), make(half, cf * CFrame.new(s.X / 4, 0, 0), b, if down then "tooth" else "edge")
end
local function sound(name: string, at: Vector3, volume: number, pitch: number?)
	pcall(function()
		(require(script.Parent:WaitForChild("WorldSfx")) :: any).play(name, at, { volume = volume, pitch = pitch, cast = true }) -- (a mode, an ultimate, a film: never a chime)
	end)
end

-- ══ THE FORM: what a Monarch looks like while it is on ═══════════════════════
-- a few solid pieces welded to the body (R6: no limb is touched, nothing collides, nothing glows
-- but a small light), so the shape against the street tells you who it is
local function piece(root: BasePart, s: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, as: string?): BasePart
	local p = Instance.new("Part")
	p.Name = "ReignForm"
	local lit = mat == Enum.Material.Neon
	local how, form = howOf(as or (if lit then nil else "stone"), s)
	if form then
		p.Shape = form
	end
	local own = if how then cf * how.turn else cf
	p.Size, p.Color, p.Material = if how then sized(how, s) else s, color, mat or Enum.Material.Metal
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow, p.Anchored = false, false, false, true, false, false
	p.CFrame = root.CFrame * own
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = root, p, own
	w.Parent = p
	if lit then
		shipped().wear(p) -- (light is a beam, never a lit block)
	end
	return p
end
-- the same, straight into a list: a form is a few dozen of these
local function dresser(root: BasePart): ({ BasePart }, any)
	local out: { BasePart } = {}
	local D = {}
	function D.add(as: string?, s: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?)
		table.insert(out, piece(root, s, cf, color, mat, as))
	end
	function D.leaf(s: Vector3, cf: CFrame, a: Color3, b: Color3, mat: Enum.Material?, down: boolean?)
		leaf(function(size_, at_, color, as)
			local p = piece(root, size_, at_, color, mat, as)
			table.insert(out, p)
			return p
		end, s, cf, a, b, down)
	end
	return out, D
end

-- ══ each Monarch's own looks: client/ReignLooks/<Name> ═══════════════════════
--	return function(G) -> { world = { [ev] = f(d) }, moves = { [ev] = f(d, I, T) }, crown = {...},
--	                        form = f(character, root, step) -> parts }
-- G: these tools; I: SkillFx's reading of the message; T: PlayFx's own (stand, drop, bar, edge...)
local LOOKS = { edges = "Edges", bloom = "Bloom", winter = "Winter", furnace = "Furnace", bastion = "Bastion", veil = "Veil", storm = "Storm", mountain = "Mountain", horizon = "Horizon", wilds = "Wilds", dawn = "Dawn", host = "Host",
	anvil = "Anvil", codex = "Codex", venoms = "Venoms", tide = "Tide", sky = "Sky", choir = "Choir", grave = "Grave" }
local G: any = { X = require(script.Parent:WaitForChild("FxPieces")), stand = stand, of = of, solid = solid, leaf = leaf, put = put, size = size, at = at, dresser = dresser, sound = sound, low = low, me = me, piece = piece }
function G.gone(d: any, id: number, fade: number?)
	gone(tostring(d.player) .. ":" .. id, fade)
end
function G.goneAll(d: any, fade: number?)
	for _, id in d.ids or {} do
		gone(tostring(d.player) .. ":" .. id, fade or 0.3)
	end
end
-- few parts for other people's, and on Low
function G.few(d: any): boolean
	return low() or not me(d.player)
end
-- the pieces' look (client/FxPieces) for a move's beat, or for a thing that stands in the world
function G.look(I: any, hue: Color3?): any
	return G.X.look({ at = I.at, dir = I.dir, element = I.el, hue = hue, tier = I.tier, ult = I.slot == "G", me = I.me, floor = I.floor, class = I.class, model = I.model, targets = I.targets, to = I.to })
end
function G.lookAt(d: any, at: Vector3, element: string, hue: Color3?): any
	return G.X.look({ at = at, element = element, hue = hue, tier = 3 + (d.tier or 1), me = me(d.player), floor = d.floor })
end
function G.root(d: any): BasePart?
	local ch = K.characterOf(d.player)
	return ch and ch:FindFirstChild("HumanoidRootPart") :: any
end
local KINDS: { [string]: any } = {}
local MOVES: { [string]: { [string]: (any, any, any) -> () } } = {}
ReignFx.MOVES = MOVES
local function load()
	if next(KINDS) then
		return
	end
	G.K = kit()
	local folder = script.Parent:WaitForChild("ReignLooks")
	for id, name in LOOKS do
		local set = (require(folder:WaitForChild(name)) :: any)(G)
		KINDS[id] = set
		MOVES["reign_" .. id], MOVES["reign_" .. id .. "_crown"] = set.moves, set.crown
	end
end
function ReignFx.on(d: any): boolean
	load()
	if type(d) == "table" and d.ev == "form" then
		-- (the form comes over somebody, or leaves them: client/FormFx)
		return (require(script.Parent:WaitForChild("FormFx")) :: any).on(d)
	end
	if type(d) == "table" and d.ev == "rival" then
		-- (another Monarch walks in: their crown on them, whoever they are)
		return typeof(d.model) == "Instance" and ReignFx.form(d.model, 3)
	end
	local set = type(d) == "table" and KINDS[d.id]
	local f = set and set.world[d.ev]
	if not f then
		return false
	end
	local ok, err = pcall(f, d)
	if not ok then
		Watch.fail("a Monarch's " .. tostring(d.id) .. " " .. tostring(d.ev), err)
	end
	return ok
end

-- the moves: one call a beat (client/PlayFx, as it starts)
function ReignFx.join(ON: any, k: any, tools: any)
	load()
	K = k
	G.K = k
	-- (a bar of wood or iron is round; one of light is PlayFx's own)
	local own = tools
	tools = setmetatable({ bar = function(a: Vector3, b: Vector3, w: number, color: Color3, life: number, mat: Enum.Material?, tr: number?): BasePart
		if mat == nil or mat == Enum.Material.Neon then
			return own.bar(a, b, w, color, life, mat, tr)
		end
		return solid({ Name = "Bar", As = "rodZ", Size = V(w, w, math.max(0.1, (b - a).Magnitude)), CFrame = CFrame.lookAt((a + b) / 2, b + V(0, 1e-4, 0)), Color = color, Material = mat, Transparency = tr or 0 }, life + 1.2)
	end }, { __index = own })
	for play, set in MOVES do
		local out = {}
		for ev, fn in set do
			out[ev] = function(d: any, I: any)
				fn(d, I, tools)
			end
		end
		ON[play] = out
	end
	-- (the ultimates only the form has: client/FormUltFx)
	;(require(script.Parent:WaitForChild("FormUltFx")) :: any).join(ON, G, tools)
end

function ReignFx.form(ch: Model, tier: number?, quiet: boolean?): boolean
	local old = ch:FindFirstChild("ReignFormLook")
	if not tier then
		if old then
			old:Destroy()
		end
		return false
	end
	load()
	local own = KINDS[tostring(ch:GetAttribute("Reign") or "")]
	local make = own and own.form
	local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not make or not root then
		return false
	end
	if old then
		return true
	end
	local folder = Instance.new("Folder")
	folder.Name = "ReignFormLook"
	-- (on Low, somebody else's is its first, plainest one)
	local mine = Players.LocalPlayer ~= nil and Players.LocalPlayer.Character == ch
	for _, p in make(ch, root, if low() and not mine then 1 else math.clamp(tier, 1, 3)) do
		p.Parent = folder
	end
	-- (the entrance, once: it gathers on them, then the ground answers)
	if not quiet and not (own.quiet and own.quiet()) then
		-- (the ground is under their feet, whoever's: a look down from somebody else's body finds their own head)
		local hum, leg = ch:FindFirstChildOfClass("Humanoid"), ch:FindFirstChild("Left Leg")
		local down = (if hum then hum.HipHeight else 0) + root.Size.Y / 2 + (if leg and leg:IsA("BasePart") then leg.Size.Y else 0)
		local P = G.X.look({ at = root.Position, floor = root.Position.Y - down, element = ch:GetAttribute("Element") or own.element, tier = 5, ult = true, me = Players.LocalPlayer ~= nil and Players.LocalPlayer.Character == ch })
		G.X.gather(P, root.Position, 0.35, { R = 10 })
		G.X.blow(P, root.Position - V(0, 2.5, 0), 5, { t0 = 0.35, R = 6 + tier * 2, spikes = own.spikes, ground = own.spikes ~= "blade", frame = if tier >= 3 then { ch } else nil })
	end
	folder.Parent = ch
	return true
end
ReignFx.KINDS = KINDS
-- (what the looks are built with: tests/reign_looks_check)
function ReignFx.tools(): any
	load()
	return G
end

return ReignFx
