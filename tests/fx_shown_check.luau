--[[
	EFFECTS THAT ARE THERE AND CAN'T BE SEEN (a real play-test: "ALOT of vfx still dont load properly").
	Roblox takes some things without an error and draws nothing. This plays the moves, the blows and the
	shots on a device that DID build our own pictures, and fails if anything depends on them, or does one
	of the things that shows nothing in a real game:
	  - an ImageLabel, a billboard or a shape made on the device in any effect (they are off by default)
	  - a ParticleEmitter told to Emit in the frame it was made, or out of the world
	  - an emitter moved to a second place in the frame it was told to Emit
	  - a beam switched on without both ends in the world
	  - a new pool never filled again after its folder went
	  - an effect that failed and said nothing
	and the mod menu's switch turns ours on and off again.
	Run: lune run tests/fx_shown_check [every nth move, 9 | a move's id]
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local H = require("../tools/vfx/fx_harness")
local V = roblox.Vector3.new
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil and extra ~= "" then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
end
local h = H.new({ tier = "high", step = 1 / 60 })
local Sprites, Watch, F = h.FxSprites, h.optional("FxWatch"), h.CombatFx
local Made = h.optional("FxTextures")
h.advance(h.now() + 3)
Made.start({ tier = "high" })
h.advance(h.now() + 4)
check(not Sprites.built("glow") and Sprites.can("glow") and Sprites.can("ring", "plane"), "effects use Roblox's own particles and beams, though pictures could be built here", tostring(Made.status().state))
check(Made.has("glow"), "(this device did build our pictures)", Made.status().reason)

local bad: { [string]: number } = {}
local function wrong(what: string)
	bad[what] = (bad[what] or 0) + 1
end
local where = ""
-- (when each emitter was first seen in the world is kept on it: the rig hands out a new handle each time)
local function survey()
	for _, d in h.workspace:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			if not d:GetAttribute("SeenAt") then
				d:SetAttribute("SeenAt", h.now())
			end
		elseif d:IsA("ImageLabel") or d:IsA("BillboardGui") or d:IsA("SurfaceGui") then
			wrong(where .. ": a " .. d.ClassName .. " " .. d:GetFullName())
		elseif d:IsA("Beam") and d.Enabled then
			local a, b = d.Attachment0, d.Attachment1
			if not (a and b and a:IsDescendantOf(h.workspace) and b:IsDescendantOf(h.workspace)) then
				wrong(where .. ": a beam without its two ends")
			end
		end
	end
end
local told = 0
local function placeOf(pe: any): any
	local p = pe.Parent
	if p and p:IsA("Attachment") then
		return p.Parent and (p.Parent.CFrame * p.CFrame).Position
	end
	return p and p.CFrame.Position
end
h.onEmit = function(pe)
	told += 1
	if not pe:IsDescendantOf(h.workspace) then
		return wrong(where .. ": Emit outside the world")
	end
	local seen = pe:GetAttribute("SeenAt")
	if not seen or math.abs(h.now() - seen) < 1 / 60 - 1e-6 then
		wrong(where .. ": Emit in the frame it was made, " .. pe.Texture)
	end
	local at, t, p = placeOf(pe), pe:GetAttribute("ToldAt"), pe:GetAttribute("ToldFrom")
	if t and math.abs(h.now() - t) < 1e-6 and (p - at).Magnitude > 0.05 then
		wrong(where .. ": one emitter in two places in one frame, " .. pe.Texture)
	end
	pe:SetAttribute("ToldAt", h.now())
	pe:SetAttribute("ToldFrom", at)
end
local function run(t: number)
	local till = h.now() + t
	while h.now() < till - 1e-6 do
		survey()
		h.advance(h.now() + 1 / 60)
	end
	survey()
end
local errors = {}
h.onError = function(e)
	table.insert(errors, tostring(e))
end
h.onWarn = h.onError
local function fresh()
	local hook = h.onEmit
	h.onEmit = nil -- (it runs on to the end of everything, unwatched)
	h.reset()
	h.onEmit = hook
	for _, d in h.workspace:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			d:SetAttribute("SeenAt", -1)
			d:SetAttribute("ToldAt", -1)
		end
	end
	survey()
end
local function P(v: any)
	return { v.X, v.Y, v.Z }
end
local every = tonumber(process.args[1]) or 9
local only = if tonumber(process.args[1]) then nil else process.args[1]
local at, to = V(0, 3, 5), V(0, 3, -7)
survey()
h.advance(h.now() + 1 / 30)
local played, empty = 0, {}
for i, ab in h.Abilities.list do
	if not ab.play and ab.shape and (if only then ab.id == only else i % every == 0) then
		played += 1
		where = ab.id
		local d = {
			fx = "abilityCast", ability = ab.id, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot, casterClass = if ab.class == "any" then "fighter" else ab.class,
			player = 1, rank = 4, at = P(at), dir = { 0, 0, -1 }, floor = 0, radius = ab.radius, range = ab.range, duration = math.min(ab.duration or 1, 1), to = P(to),
			targets = { P(to), P(to + V(5, 0, 2)) }, healed = { P(at) }, cast = 0.3, grade = 0,
		}
		h.SkillFx.cast(d)
		run(0.3)
		d.fx = "ability"
		local before = told + h.optional("FxShipped").drawn
		h.SkillFx.play(d)
		run(0.5)
		if told + h.optional("FxShipped").drawn - before < 3 then
			table.insert(empty, ab.id)
		end
		fresh()
	end
end
check(played > (if only then 0 else 5), "the moves are played", played)
check(#empty == 0, "every one of them draws", table.concat(empty, ", "))
where = "a blow"
for _, el in { "physical", "fire", "frost", "lightning", "earth", "holy", "void", "venom", "wind", "water", "life", "mana", "sound" } do
	for w = 0, 3 do
		F.impact(V(0, 3, 0), { element = el, weight = w, dir = V(0, 0, -1), me = true, floor = 0 })
		F.impact(V(6, 3, 0), { element = el, weight = w, dir = V(0, 0, -1), me = false, floor = 0 })
		run(0.15)
	end
end
where = "every preset, twice at once"
for name in F.PRESET do
	F.emitAt(name, V(0, 3, 0), 3, nil, 1)
	F.emitAt(name, V(9, 3, 0), 3, nil, 1)
	run(0.12)
end
local seenAt = told
where = "after the folder went"
for _, c in h.workspace:GetDescendants() do
	if c.Name == "CombatFxPool" then
		c:Destroy()
		break
	end
end
F.emitAt("sparks", V(0, 3, 0), 3, nil, 1)
run(0.2)
check(told > seenAt, "the pools fill again after their folder is taken away")
local list = {}
for k, n in bad do
	table.insert(list, k .. (if n > 1 then " x" .. n else ""))
end
table.sort(list)
check(#list == 0, "nothing is drawn in a way Roblox shows as nothing", #list .. ": " .. table.concat(list, "; ", 1, math.min(#list, 12)))
local said = {}
for name, e in Watch.report().failed do
	table.insert(said, name .. ": " .. string.sub(e.err, 1, 200))
end
check(#errors == 0 and #said == 0, "no effect failed", table.concat(said, "; ") .. " " .. tostring(errors[1]))
local lost = Watch.report().lost
print(string.format("        %d moves, %d Emits; no room for: %s emitters, %s beams", played, told, tostring(lost["an emitter"] or 0), tostring(lost["a beam"] or 0)))
F.pictures(true)
check(Sprites.built("glow") and F.pictures() == true, "the switch turns ours on")
F.pictures(false)
check(not Sprites.built("glow") and F.pictures() == false, "and off again")
print(if failed == 0 then "\neffects that show: all good" else "\neffects that show: " .. failed .. " failed")
process.exit(if failed == 0 then 0 else 1)
