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
local h = H.new({ tier = "high", step = 1 / 60, random = true })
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
		if h.optional("MonsterAnim") then
			h.optional("MonsterAnim").stepFx(1 / 60)
		end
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
local plain = 0
for _, ab in h.Abilities.list do
	plain += if not ab.play and ab.shape then 1 else 0
end
-- (every move has a play of its own now: tests/play_fx_check and plain_fx_check draw those)
check(played > (if only then 0 else 5) or plain == 0, if plain == 0 then "no move is left with only a shape" else "the moves are played", played)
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
-- everyone else who draws: monsters, Gates, a level gained, an awakening, scenes, staffs
local function pulse(name: string, f: () -> ())
	where = name
	local was = told + h.optional("FxShipped").drawn
	local ok, err = pcall(f)
	if not ok then
		table.insert(errors, name .. ": " .. tostring(err))
	end
	run(0.5)
	return told + h.optional("FxShipped").drawn - was
end
local still = {}
local MA = h.optional("MonsterAnim")
local theirs = roblox.Instance.new("Folder")
theirs.Parent = h.workspace
MA.fxParent = h.wrap(theirs)
for _, what in { "tele_ring", "tele_cone", "tele_line", "shot", "burst", "cone", "beam", "rain", "bolt", "meteor", "quake", "heal", "buff", "summon", "dust", "cloud", "blink", "shield" } do
	for i, c in { { 255, 90, 60 }, { 150, 90, 255 } } do
		local n = pulse("a monster's " .. what, function()
			MA.fx({ what = what, at = P(at + V(i, 0, 0)), to = P(to), dir = { 0, 0, -1 }, r = 8, n = 5, t = 0.35, w = 4, len = 20, a = 60, c = c, seed = 4 })
		end)
		if n == 0 and i == 1 then
			table.insert(still, what)
		end
	end
end
print("        monsters' marks and effects drawn as solid shapes: " .. table.concat(still, ", "))
fresh()
local me = h.rig("plain_katana", V(0, 3, 5), 2)
local PF = h.optional("PlayerFx")
for _, name in { "levelUp", "awaken", "charge", "runes" } do
	pulse("a Hunter's " .. name, function()
		PF[name](me, roblox.Color3.fromRGB(120, 200, 255), 0.4)
	end)
end
-- the big rewards: a rank gained, a class upgraded (all three steps), the crowning. What they draw is
-- client/MoveBeats.rise and these; light has to be there while it gathers, and again when it bursts
local Beats = h.optional("MoveBeats")
local dull = {}
for i, el in { "physical", "fire", "frost", "holy", "void", "mana" } do
	for tier = 4, 6 do
		if (i + tier) % 3 == 0 or el == "holy" then
			local color = roblox.Color3.fromHSV(i / 7, 0.7, 1)
			local name = "a class upgraded, " .. el .. " step " .. tier - 3
			local gathers = pulse(name, function()
				assert(Beats.rise(V(0, 0, 5), { color = color, element = if i % 2 == 0 then el else nil, tier = tier, wait = 0.95 }) == true, "MoveBeats.rise drew nothing")
			end)
			run(0.4)
			local bursts = pulse(name .. ", the burst", function()
				F.impactFrame("black")
				F.shake(0.6)
				F.groundRing(V(0, 0.2, 5), color, 26, { dust = true })
				F.emitAt("motes", roblox.CFrame.new(0, 0.5, 5), 26, color, 1.4)
				F.light(V(0, 3, 5), color, 5, 8, 20, 1)
			end)
			if gathers < 5 or bursts < 5 then
				table.insert(dull, name .. " " .. gathers .. "/" .. bursts)
			end
			run(1)
		end
	end
end
check(#dull == 0, "a rank up and a class upgrade light up, gathering and bursting", table.concat(dull, "; "))
do
	-- (Rank Day is frames on the screen: no picture and no particle to fail)
	local fs = require("@lune/fs")
	local pictures = {}
	for _, f in { "RankDay", "Moments", "NpcProfile" } do
		if string.find(fs.readFile("src/client/UI/" .. f .. ".luau"), '"ImageLabel"', 1, true) then
			table.insert(pictures, f)
		end
	end
	check(#pictures == 0, "Rank Day needs no picture", table.concat(pictures, ", "))
end
local folder = roblox.Instance.new("Folder")
folder.Parent = h.workspace
local G = h.optional("GateVfx")
pulse("a Gate", function()
	local g = G.new(h.wrap(folder), roblox.CFrame.new(0, 8, -20), 6, {})
	g:surge(2)
	g:open(0.3)
	g:close(0.3)
end)
local St = h.optional("StageFx").new(h.wrap(folder), {})
pulse("a scene", function()
	St:flash(at, roblox.Color3.new(1, 0.6, 0.3), 6, 0.3)
	St:blow(at, V(0, 0, 5), roblox.Color3.new(1, 0.6, 0.3), V(0, 0, -1), 6)
	St:dust(V(0, 0, 5), 1)
	St:sparks(at, roblox.Color3.new(1, 0.6, 0.3), 12, 20, 0.4)
	St:arrive(V(0, 0, 5), roblox.Color3.new(1, 0.6, 0.3))
end)
local Specs = require("./loader").require(h.shared.Hunter.MageBeams)
for el in Specs.ELEMENT do
	pulse("a staff's shot, " .. el, function()
		h.optional("MageBeamFx").draw(h.wrap(folder), at, to, Specs.spec("staff", 4, el), 2)
	end)
end
for _, c in {
	{ "bossPhase", at, nil, 0, 8 }, { "bossFall", at, nil, 0, 8 }, { "bossSummon", at, 3 }, { "bossOpen", at, 0.4 }, { "chest", at, true, true, true, true }, { "door", at }, { "roomClear", at }, { "kill", at, 3 }, { "dissolve", nil, nil, at },
	{ "volatileBurst", at, 8 }, { "trapSpikes", at, 6, true }, { "slam", at, 10 }, { "parry", at, V(0, 0, -1), true }, { "guard", at, V(0, 0, -1) }, { "potion", at }, { "playerHit", at, 3, true }, { "elite", at, "burning" }, { "sealed", at, true },
} do
	pulse(c[1], function()
		F[c[1]](table.unpack(c, 2, 7))
	end)
end
local seenAt = told
where = "after the folder went"
run(3)
for _, c in h.workspace:GetDescendants() do
	if c.Name == "CombatFxPool" then
		c:Destroy()
		break
	end
end
F.emitAt("sparks", V(0, 3, 0), 3, nil, 1)
run(0.2)
check(told > seenAt, "the pools fill again after their folder is taken away")
-- (two killed at once behind their back were a white cloud over half the screen, eight studs from the lens)
do
	local was = h.camera.CFrame
	h.camera.CFrame = h.lookAt(V(0, 5, 0), V(0, 5, -30))
	local function wide(far: number): number
		run(1)
		local spot = V(0, 5, -far)
		Sprites.emit("smoke", { at = spot, size = 9, life = 0.4 })
		local most = 0
		for _, d in h.workspace:GetDescendants() do
			if d:IsA("ParticleEmitter") and d.Parent and d.Parent:IsA("Attachment") and (d.Parent.CFrame.Position - spot).Magnitude < 0.1 then
				for _, key in d.Size.Keypoints do
					most = math.max(most, key.Value)
				end
			end
		end
		return most
	end
	local near, far = wide(8), wide(16)
	check(near > 1 and near <= 4.1 and far >= 8, "a burst right before the lens never fills the screen, and is as big as ever from your Hunter on", string.format("%.1f and %.1f", near, far))
	h.camera.CFrame = was
end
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
