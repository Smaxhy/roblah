--[[
	WHAT AN HEIR DOES, AS PICTURES (client/HeirFx): each of the five at the moment it is clearest.
		lune run tools/vfx/heir_sheet [name] [tier]
		python3 tools/vfx/render_fx.py <name> --out=PATH
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local H = require("./fx_harness")
local V = roblox.Vector3.new
local name = process.args[1] or "heir"
local you: any = { UserId = 1, Character = nil }
local h = H.new({ tier = process.args[2] or "high", step = 1 / 60, livePlayer = you })
h.onWarn = function(t)
	print("warn: " .. string.sub(t, 1, 300))
end
h.onError = h.onWarn
local out = { scenes = {}, bursts = {}, texmap = {}, layout = { cols = 4, w = 520, h = 340, words = true } }
h.capture, h.flows = true, true
local function P(v)
	return { v.X, v.Y, v.Z }
end
local function shoot(tag: string, words: string, eye: any, at: any)
	h.camera.CFrame = h.lookAt(eye, at)
	local d = h.dump(tag)
	d.cam, d.words = { P(eye), P(at) }, words
	table.insert(out.scenes, d)
	for _, b in h.bursts do
		local c = table.clone(b)
		c.scene = #out.scenes
		table.insert(out.bursts, c)
	end
end
local Fx: any
local me: any
local function new(): { any }
	h.reset()
	h.bursts = {}
	me = h.rig("longsword", V(0, 3, 8), 2)
	h.casterModel = me
	you.Character = me
	h.player = you
	Fx = Fx or h.optional("HeirFx")
	assert(Fx, "client/HeirFx didn't load")
	Fx.clear()
	local foes = {}
	for i, at in { V(0, 3, -6), V(-8, 3, -10), V(8, 3, -11), V(-3, 3, -16), V(13, 3, -2) } do
		local r = h.rig("longsword", at, 1)
		r.PrimaryPart = r:FindFirstChild("HumanoidRootPart")
		foes[i] = r
	end
	return foes
end
local function move(m: any, by: any)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CFrame += by
		end
	end
end
local t = 0
local function to(x: number)
	while t < x do
		t += 1 / 30
		h.advance(t)
		if Fx then
			Fx.frame()
		end
	end
end
local eye, at = V(15, 12, 22), V(0, 2, -5)
local function begin(): { any }
	t = 0
	local f = new()
	h.camera.CFrame = h.lookAt(eye, at)
	return f
end
local foes = begin()
Fx.fx({ what = "read", by = 1, model = foes[1], at = { 0, 3, 8 } })
Fx.read({ { model = foes[1], side = "left", time = 8, boss = true, next = "A sweep", hint = "All in front of it. Get behind.", at = 1.6 }, { model = foes[2], side = "back", time = 8 }, { model = foes[3], side = "right", time = 8 } })
to(0.2)
shoot("The Reading  +0.2 s", "A look, and the bow closes in.", eye, at)
to(0.9)
shoot("The Reading  +0.9 s", "A bow on the floor at each one's weak side.", eye, at)
foes = begin()
Fx.fx({ what = "lift", by = 1, at = { 0, 3, 8 }, models = { foes[1], foes[2], foes[3] }, time = 3 })
for i = 1, 3 do
	move(foes[i], V(0, 7, 0))
end
to(0.8)
shoot("The Lift  +0.8 s", "Two threads turn round each; the hand holds them.", eye, at)
foes = begin()
for i = 1, 2 do
	move(foes[i], V(0, 7, 0))
end
Fx.fx({ what = "throw", by = 1, at = { 0, 3, 8 }, models = { foes[1], foes[2] }, to = { 10, 3, -14 } })
for k = 1, 8 do
	move(foes[1], V(9, -7, -8) / 8)
	move(foes[2], V(17, -7, -4) / 8)
	to(k / 30)
end
shoot("The throw  +0.25 s", "They fly where you point.", eye, at)
Fx.fx({ what = "land", by = 1, at = { 9, 0, -14 }, dir = { 1, 0, -0.5 } })
to(0.42)
shoot("The throw  +0.15 s after it lands", "And land hard, on whoever stands there.", eye, at)
foes = begin()
Fx.fx({ what = "hush", by = 1, at = { 0, 3, 8 }, models = { foes[1], foes[2], foes[3] }, time = 3, word = true })
to(0.14)
shoot("The Hush  +0.14 s", "In the middle of a word: it breaks.", eye, at)
to(0.8)
shoot("The Hush  +0.8 s", "Two bows stay shut round each for as long as it lasts.", eye, at)
foes = begin()
move(me, V(-7, 0, 4))
Fx.fx({ what = "back", by = 1, from = { 6, 3, 2 }, at = { -7, 3, 12 }, safe = 0.7 })
to(0.16)
shoot("Four Seconds  +0.16 s", "Your own shapes walk back; four marks go out, backward.", eye, at)
foes = begin()
Fx.fx({ what = "order", by = 1, at = { 0, 3, 8 }, models = foes, time = 2.2, reach = 60 })
to(0.9)
shoot("The Order  +0.9 s", "One line comes down on each and holds it.", eye, at)
to(2.2)
local spots = {}
for i, f in foes do
	local p = f.PrimaryPart.Position
	spots[i] = { p.X, 0, p.Z }
end
Fx.fx({ what = "fall", by = 1, spots = spots })
to(2.42)
shoot("The Order ends  +0.2 s", "Then all of it falls.", eye, at)
fs.writeDir("tools/vfx/shots")
fs.writeFile("tools/vfx/shots/" .. name .. "_dump.json", serde.encode("json", out))
print(#out.scenes .. " pictures")
