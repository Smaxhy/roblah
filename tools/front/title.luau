--[[
	The title screen as it opens (UI/TitleMenu over client/TitleStage): the place behind it for
	tools/blender/front_shots.py, and the words for tools/gui_render/shoot.js.
		lune run tools/front/title -- <outdir> [pc|laptop|phone|tall] [new|life|child|great] [page?|-] [drawn]
	page: the button that opens it (More_SPINS). drawn: the live place never comes, so what is seen is
	the picture every player has from the first frame (UI/TitleArt).
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local Stage = require("../../tests/stage_env")
local Dump = require("../../tests/stage_dump")
local args = {}
for _, a in process.args do
	if a ~= "--" then
		table.insert(args, a)
	end
end
local OUT, DEVICE, WHO, PAGE, DRAWN = args[1], args[2] or "laptop", args[3] or "new", args[4], args[5] == "drawn"
if PAGE == "-" then
	PAGE = nil
end
fs.writeDir(OUT)
local env = Stage.new({ device = DEVICE, loud = true })
Dump.kit(env)
env.load("UI", "Theme").apply({ style = "hunter" })
local actors = {}
local A = env.load("Actors")
local make = A.person
A.person = function(...)
	local a = make(...)
	if a then
		table.insert(actors, a)
	end
	return a
end
local roblox = Stage.roblox
local UDim2 = roblox.UDim2
local Looks, OneLook = env.hunter("Looks"), env.hunter("OneLook")
local vp = env.camera.ViewportSize
local Layout = env.load("UI", "Layout")
local sc = Layout.scaleFor(vp)
local gui = roblox.Instance.new("ScreenGui")
gui.Name = "LifeSimMain"
gui.IgnoreGuiInset = true
gui.Parent = env.playerGui
local holder = roblox.Instance.new("Frame")
holder.Name = "Holder"
holder.BackgroundTransparency = 1
holder.AnchorPoint = roblox.Vector2.new(0.5, 0.5)
holder.Position = UDim2.fromScale(0.5, 0.5)
holder.Size = UDim2.fromOffset(math.ceil(vp.X / sc), math.ceil(vp.Y / sc))
holder.Parent = gui
local us = roblox.Instance.new("UIScale")
us.Scale = sc
us.Parent = holder
local LIVES = {
	life = { first = "Han", last = "Seo-jin", age = 27, alive = true, preset = "fighter_c", ap = { rank = 3, class = "fighter", gear = { weapon = "w_crystal_longsword_3" } }, relations = { { id = "p1", kind = "partner", married = true, age = 27 }, { id = "c1", kind = "child", age = 5 } } },
	child = { first = "Han", last = "Seo-jin", age = 8, alive = true, preset = nil, ap = { rank = 0 }, relations = {} },
	great = { first = "Yun", last = "Ara", age = 34, alive = true, preset = "vesper", ap = { rank = 6, class = "assassin", gear = { weapon = "w_shadowglass_5" } }, relations = { { id = "p7", kind = "partner", age = 35 } } },
}
local life = LIVES[WHO]
for _, l in LIVES do
	l.ap.r6 = if l.preset then Looks.applyPreset(Looks.DEFAULT, l.preset) else table.clone(Looks.DEFAULT)
	l.appearance = l.ap
end
for i, l in LIVES do
	l.district = { name = if i == "great" then "Tokyo" else "Seoul" }
	l.difficulty = { id = "normal", name = "Medium" }
	l.nextGoal = if i == "child" then nil else { text = if i == "great" then "Clear an S-rank Gate" else "Clear a B-rank Gate" }
end
if DRAWN then
	env.load("TitleStage").start = function()
		return { ready = function()
			return false
		end, frame = function() end, surge = function() end, destroy = function() end }
	end
end
local TitleMenu = env.load("UI", "TitleMenu")
local nothing = function() end
local title
env.task.spawn(function()
	title = TitleMenu.show(holder, {
		OneLook = OneLook, direct = PAGE ~= nil, hasLife = life ~= nil, life = life,
		lifeLine = if life then string.format("%s %s, %d", life.first, life.last, life.age) else nil,
		difficulties = { { id = "easy", name = "Easy", desc = "2 lives, weaker monsters and 0.75x loot, but no Monarch. Fall once and you get back up. The higher class upgrades need Hard." }, { id = "normal", name = "Medium", desc = "1 life and normal loot, but no Monarch. The world as the story tells it. The higher class upgrades need Hard." }, { id = "crisis", name = "Hard", desc = "1 life, 1.25x loot, and the way to Monarch. More Gates open, more of them break, and help comes late." }, { id = "extreme", name = "Extreme", desc = "1 life, 2x loot, and the way to Monarch. Monsters take far more and hit far harder. Most lives end early." } },
		difficulty = "normal", modes = { { id = "life" } },
		on = { continue = nothing, newLife = nothing, together = nothing, character = nothing, walk = nothing, settings = nothing, endings = nothing, legacy = nothing, replay = nothing, talentSpin = nothing, surnameSpin = nothing,
			slots = function()
				return { ok = true, rows = { "Han Seo-jin, 27", "Yun Ara, 34", "Empty" }, active = 1, limit = 3, passId = 1, ids = {}, free = true,
					lives = if not life then {} else { ["1"] = { name = "Han Seo-jin", age = 27, alive = true, rank = "C", ap = LIVES.life.ap }, ["2"] = { name = "Yun Ara", age = 34, alive = true, rank = "S", ap = LIVES.great.ap } } }
			end },
	})
	if life then
		title.setLook(life.ap.r6, life.ap)
	end
end)
env.run(6, 20)
if PAGE then
	for _, d in env.playerGui:GetDescendants() do
		if d.Name == PAGE then
			env.press(d)
			break
		end
	end
	env.run(1.5, 20)
end
env.settle(actors)
local name = DEVICE .. "_" .. WHO .. (if PAGE then "_" .. PAGE else "") .. (if DRAWN then "_drawn" else "")
local h = math.floor(960 * vp.Y / vp.X)
local f = Dump.write(env, OUT .. "/" .. name .. ".json", { w = if vp.X < vp.Y then 390 else 960, h = if vp.X < vp.Y then 844 else h })
Dump.gui(env, OUT .. "/" .. name .. ".gui.json", name)
print(name, #f.parts, #f.rigs, #actors, title and title.stage and title.stage.place)
for i, e in env.errors do
	if i < 6 then
		print("ERR", e)
	end
end
for i, e in env.warnings do
	if i < 6 then
		print("WARN", e)
	end
end
