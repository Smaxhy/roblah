--[[
	WHAT A MONARCH LEAVES STANDING, DRAWN (BitLeveling, ORIGINAL; Hunter/Reign,
	server/HunterLive/Reigns). Two kinds of thing:

	  { fx = "reign", id, ev, player, ... }    what stands in the world: a blade, a patch of roots.
	                                           It is there exactly as long as it works.
	  their moves                              client/PlayFx hands each beat to MOVES[play][ev]
	Each Monarch's own looks are in client/ReignLooks, built from client/FxPieces.

		ReignFx.on(msg)
		ReignFx.join(ON, kit, tools)     (client/PlayFx, as it starts: adds the moves' beats)
		ReignFx.form(ch, tier) -> bool   the upgraded form's look on a body; false: none of its own
		ReignFx.out() -> number          things standing now (tests read it)

	Built with client/SkillFx's own tools: no second effects system. Solid shapes first, very little
	glow. At most CAP things of everybody's together (LOW of them on Low graphics; yours come first).
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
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
	live[key] = nil
	local at = table.find(order, key)
	if at then
		table.remove(order, at)
	end
	for _, p in h.parts do
		if p.Parent then
			K.tween(p, fade or 0.3, { Transparency = 1 })
			K.debris(p, (fade or 0.3) + 0.1)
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
	local h = { parts = parts, untilT = os.clock() + left + 1, step = step, t = 0 }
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
					local ok, err = pcall(x.step, x, dt, x.t)
					if not ok then
						warn("[ReignFx] " .. k .. ": " .. tostring(err))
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

local function solid(props: any, life: number): BasePart
	props.Material = props.Material or Enum.Material.SmoothPlastic
	props.CastShadow = false
	return K.part(props, life)
end
local function sound(name: string, at: Vector3, volume: number, pitch: number?)
	pcall(function()
		(require(script.Parent:WaitForChild("WorldSfx")) :: any).play(name, at, { volume = volume, pitch = pitch })
	end)
end

-- ══ THE FORM: what a Monarch looks like while it is on ═══════════════════════
-- a few solid pieces welded to the body (R6: no limb is touched, nothing collides, nothing glows
-- but a small light), so the shape against the street tells you who it is
local function piece(root: BasePart, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): BasePart
	local p = Instance.new("Part")
	p.Name = "ReignForm"
	p.Size, p.Color, p.Material = size, color, mat or Enum.Material.Metal
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow, p.Anchored = false, false, false, true, false, false
	p.CFrame = root.CFrame * cf
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = root, p, cf
	w.Parent = p
	return p
end

-- ══ each Monarch's own looks: client/ReignLooks/<Name> ═══════════════════════
--	return function(G) -> { world = { [ev] = f(d) }, moves = { [ev] = f(d, I, T) }, crown = {...},
--	                        form = f(character, root, step) -> parts }
-- G: these tools; I: SkillFx's reading of the message; T: PlayFx's own (stand, drop, bar, edge...)
local LOOKS = { edges = "Edges", bloom = "Bloom", winter = "Winter", furnace = "Furnace", bastion = "Bastion", veil = "Veil", storm = "Storm", mountain = "Mountain", horizon = "Horizon", wilds = "Wilds", dawn = "Dawn", host = "Host",
	anvil = "Anvil", codex = "Codex", venoms = "Venoms", tide = "Tide", sky = "Sky", choir = "Choir" }
local G: any = { X = require(script.Parent:WaitForChild("FxPieces")), stand = stand, of = of, solid = solid, sound = sound, low = low, me = me, piece = piece }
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
		warn("[ReignFx] " .. tostring(d.id) .. " " .. tostring(d.ev) .. ": " .. tostring(err))
	end
	return ok
end

-- the moves: one call a beat (client/PlayFx, as it starts)
function ReignFx.join(ON: any, k: any, tools: any)
	load()
	K = k
	G.K = k
	for play, set in MOVES do
		local out = {}
		for ev, fn in set do
			out[ev] = function(d: any, I: any)
				fn(d, I, tools)
			end
		end
		ON[play] = out
	end
end

function ReignFx.form(ch: Model, tier: number?): boolean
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
	for _, p in make(ch, root, math.clamp(tier, 1, 3)) do
		p.Parent = folder
	end
	-- (the entrance, once: it gathers on them, then the ground answers)
	if not (own.quiet and own.quiet()) then
		local P = G.X.look({ at = root.Position, element = ch:GetAttribute("Element") or own.element, tier = 5, ult = true, me = Players.LocalPlayer ~= nil and Players.LocalPlayer.Character == ch })
		G.X.gather(P, root.Position, 0.35, { R = 10 })
		G.X.blow(P, root.Position - V(0, 2.5, 0), 5, { t0 = 0.35, R = 6 + tier * 2, spikes = own.spikes, ground = own.spikes ~= "blade", frame = if tier >= 3 then { ch } else nil })
	end
	folder.Parent = ch
	return true
end
ReignFx.KINDS = KINDS

return ReignFx
