--[[
	WHAT A MOVE LETS STAND NEVER HIDES YOU (client/PlayFx, PlayFx.VEIL): a wall of ice between your camera and
	your Hunter is seen through for as long as it is there, a friend's more than your own; what stands behind
	your Hunter, or off to the side, is as solid as it was made; the lens gone to the side, it is solid again; and
	in a scene nothing is touched.
	Run: lune run tests/effect_veil_check
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local V, CF = roblox.Vector3.new, roblox.CFrame
local H = require("../tools/vfx/fx_harness")
local h = H.new({ tier = "high", step = 1 / 30, random = true })
local failed = 0
-- how far a piece is seen through, 0..1. One drawn as light (client/FxFigure.dress) by how thin its light is; the rest
-- by what this client hides of it (the rig keeps that on its own side)
local function light(p: any): number?
	local w = nil
	for _, b in p:GetChildren() do
		if b:IsA("Beam") then
			w = math.max(w or 0, b.Width0, b.Width1)
		end
	end
	return w
end
local function seen(p: any): number
	if p:GetAttribute("OfLight") then
		return 1 - (light(p) or 0) / p:GetAttribute("Broad")
	end
	return h.wrap(p).LocalTransparencyModifier or 0
end
local function check(ok: any, what: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or extra == nil then "" else " (" .. tostring(extra) .. ")"))
	failed += if ok then 0 else 1
end
h.onWarn = function(t)
	print("        warn " .. tostring(t))
end
local PlayFx, Watch = h.optional("PlayFx"), h.optional("FxWatch")
local me = h.rig("crystal_longsword", V(0, 3, 0), 2)
h.casterModel = me
h.player = { Character = me, UserId = 1 }
local real = h.unwrap(me)
local root = real:FindFirstChild("HumanoidRootPart", true)
if not root then
	root = roblox.Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.CFrame = CF.new(0, 3, 0)
	root.Parent = real
end
-- the wall stands 5 studs before the lens' side of you: the lens is at +Z, looking -Z over your shoulder
local ice
for id, a in h.Abilities.byId do
	if a.play == "shatter" and a.form == "front" and a.element == "frost" then
		ice = if ice and ice < id then ice else id
	end
end
if not ice then
	for id, a in h.Abilities.byId do
		if a.play == "shatter" then
			ice = id
		end
	end
end
local n = 900
local function wall(at: any, theirs: boolean): { any }
	n += 1
	-- (made while the lens hangs high over you: nothing is in its way yet)
	h.camera.CFrame = CF.lookAt(V(0, 120, 1), V(0, 4, 0))
	local was = Watch.theirs
	Watch.theirs = theirs
	PlayFx.on({ fx = "play", n = n, id = ice, play = "shatter", form = "front", ev = "rise", at = { at.X, at.Y, at.Z }, dir = { 0, 0, -1 }, radius = 6, width = 8, left = 6, player = 1, userId = 1 })
	Watch.theirs = was
	h.advance(h.now() + 1)
	local out = {}
	for _, p in h.workspace:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.9 and p.Size.Y > 2.5 and p.Size.X < 6 and not p:IsDescendantOf(real) then
			if p:GetAttribute("OfLight") then
				p:SetAttribute("Broad", light(p))
			end
			table.insert(out, p)
		end
	end
	return out
end
local function look(from: any)
	h.camera.CFrame = CF.lookAt(from, V(0, 4, 0))
	h.advance(h.now() + 1.2)
end
local function most(list: { any }): (number, number)
	local hi, on = 0, 0
	for _, p in list do
		local x = seen(p)
		hi = math.max(hi, x)
		on += if x > 0.3 then 1 else 0
	end
	return hi, on
end
look(V(0, 7, 14))
local theirs = wall(V(0, 3, 6), true)
check(#theirs >= 4, "a friend's wall of ice stands between the lens and you", #theirs)
look(V(0, 7, 14))
local hi, on = most(theirs)
check(on >= 1 and hi > 0.8, string.format("it is seen through where you stand behind it (%d of %d pieces, %.2f)", on, #theirs, hi), hi)
check(on < #theirs, "and only there: the rest of it is as solid as it was made")
look(V(16, 7, -4))
hi = most(theirs)
check(hi < 0.05, "the lens gone to your side, all of it is solid again", hi)
PlayFx.clear()
look(V(0, 7, 14))
local behind = wall(V(0, 3, -9), false)
look(V(0, 7, 14))
hi = most(behind)
check(#behind >= 4 and hi < 0.05, "your own that stands behind you stays solid", hi)
PlayFx.clear()
-- (a friend's between you and what you fight is thin too)
local ahead = wall(V(0, 3, -6), true)
look(V(0, 7, 14))
hi, on = most(ahead)
check(on >= 1 and on < #ahead, string.format("a friend's before your target is seen through as well (%d of %d)", on, #ahead), hi)
PlayFx.clear()
local mine = wall(V(0, 3, 6), false)
look(V(0, 7, 14))
local hiMine, onMine = most(mine)
check(onMine >= 1 and hiMine > 0.6 and hiMine < 0.75, string.format("your own is a little more solid than a friend's (%.2f)", hiMine), hiMine)
PlayFx.clear()
check(PlayFx.out() == 0, "nothing is left standing")
-- (a stroke of light that goes by right before the lens: client/FxPieces.NEAR)
local X = h.optional("FxPieces")
h.advance(h.now() + 8)
local function widest(me: boolean, at: any): number
	h.camera.CFrame = CF.lookAt(V(0, 7, 14), V(0, 4, 0))
	local P = { me = me, quality = "high", hot = roblox.Color3.new(1, 1, 1), hue = roblox.Color3.new(0.3, 0.6, 1), I = { me = me } }
	X.line(P, at - V(3, 0, 0), at + V(3, 0, 0), 2.6, 2.6, 0.6, { bend = V(0, 0.5, 0) })
	X.tail(P, function(t)
		return at + V(t * 6 - 1.5, 0, 0)
	end, 0.6, { w = 2.6 })
	h.advance(h.now() + 0.3)
	local w = 0
	for _, b in h.workspace:GetDescendants() do
		if b:IsA("Beam") and b.Enabled and b.Parent and b.Parent.Name == "FxLines" then
			w = math.max(w, b.Width0, b.Width1)
		end
	end
	h.advance(h.now() + 1)
	return w
end
local near, far, own = widest(false, V(0, 6.6, 12)), widest(false, V(0, 4, -4)), widest(true, V(0, 6.6, 12))
check(near > 0.05 and near < 0.5, string.format("a friend's stroke two studs before the lens is thin (%.2f)", near), near)
check(far > 1.8, string.format("the same one where the fight is keeps its breadth (%.2f)", far), far)
check(own > near * 2, string.format("your own may be broader (%.2f)", own), own)
print(if failed == 0 then "effect_veil_check: all ok" else "effect_veil_check: " .. failed .. " FAILED")
process.exit(if failed == 0 then 0 else 1)
