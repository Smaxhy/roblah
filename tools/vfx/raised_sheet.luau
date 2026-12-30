--[[
	THE FALLEN, STANDING IN THEIR OWN LIGHT, AND GETTING UP (client/Raised, client/PlayFxGrave "risen").
		lune run tools/vfx/raised_sheet <name>
		python3 tools/vfx/render_fx.py <name> --out=PATH
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local H = require("./fx_harness")
local V = roblox.Vector3.new
local name = process.args[1] or "raised"
local h = H.new({ tier = process.args[2] or "high", step = 1 / 60 })
h.onWarn = function(t)
	print("warn: " .. string.sub(t, 1, 300))
end
h.onError = h.onWarn
local out = { scenes = {}, bursts = {}, texmap = {}, layout = { cols = 3, w = 520, h = 340, words = true } }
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
h.reset()
h.bursts = {}
local model = h.rig("mana_staff", V(0, 3, 0), 2)
h.casterModel = model
h.player = { Character = model, UserId = 1 }
local Raised = h.optional("Raised")
assert(Raised, "client/Raised didn't load")
local eye, at = V(17, 11, 17), V(-2, 3, -10)
h.camera.CFrame = h.lookAt(eye, at)
local WHO = { { "orc_raider", -7, -11, 1 }, { "grey_wolf", 3, -13, 1 }, { "skeleton_pikeman", 9, -9, 1 }, { "cave_spider", -13, -5, 1 }, { "stone_giant", -3, -27, 1.4, "Old Cairn" } }
for i, w in WHO do
	Raised.on({ echo = { id = i, at = { w[2], 0, w[3] }, left = 14, kind = w[1], size = w[4], great = if w[5] then 2 else nil, name = w[5] } }, nil)
end
local t = 0
local function to(x: number)
	while t < x do
		t += 0.05
		h.advance(t)
		pcall(Raised.step)
	end
end
to(1.6)
if process.args[3] == "say" then
	local L = h.optional("RaisedLook")
	print("look", L ~= nil, Raised.SHAPES.high, #WHO)
	print(pcall(function()
		return L.id("orc_raider"), L.still("orc_raider", nil, { size = 1, way = "few", ghost = true })
	end))
	for i, e in Raised.echoes do
		print(i, e.shape and #e.shape:GetDescendants(), e.shape and e.shape.Parent and e.shape.Parent.Name, e.part.Parent and e.part.Parent.Name, e.plain, e.kind, e.far)
	end
end
shoot("Echoes  +1.6 s", "What fell stands in cold light; the great one's is taller and gold at the top.", eye, at)
local spots = {}
for i, w in WHO do
	spots[i] = { w[2], 0, w[3] }
end
Raised.fx({ what = "raise", at = { 0, 3, 0 }, to = spots, by = 1 })
for _, w in WHO do
	Raised.fx({ what = "rise", at = { w[2], 0, w[3] }, r = 2 + w[4] * 1.6, great = if w[5] then 2 else nil, by = 1 })
end
Raised.on({ echoGone = { 1, 2, 3, 4, 5 } }, nil)
to(1.8)
shoot("The key  +0.2 s", "One press: a thread to each of them.", eye, at)
to(2.25)
shoot("Up they get  +0.6 s", "Ribs open round each; the great one's as high as it is.", eye, at)
fs.writeFile("tools/vfx/shots/" .. name .. "_dump.json", serde.encode("json", out))
