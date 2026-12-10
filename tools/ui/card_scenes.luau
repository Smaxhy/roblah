--[[
	THE EVENT CARDS' 3D BANNERS, ONE PER SCENE ID (BitLeveling): every place a card's `art` can
	name, drawn the way the card draws it (client/SceneArt.draw -> client/UI/Stage.diorama, with
	the life's own figure in it), on the real client in the UI rig.

		lune run tools/ui/card_scenes                       every scene id the cards use, PC banners
		lune run tools/ui/card_scenes -- --device phone     the phone's banner width
		lune run tools/ui/card_scenes -- --scenes home,street   only these
		lune run tools/ui/card_scenes -- --out DIR          where (default tools/ui/shots/card_scenes/<device>)
		lune run tools/ui/card_scenes -- --png              also draw PNGs (node + Playwright)
	Each scene is dumped as <id>.json (gui-snapshot/1: a ScreenGui holding the banner alone, at
	the card's width and 128 px tall), with the card it was drawn for (the commonest card with
	that art: its title and text pick the hour and the season) in the dump's note. Extra takes:
	`shovel` (the "Shovel Duty" card: a snowy street), `<id>@night`, `<id>@day`.
	Prints each scene's part count and build time. tools/ui/scene_sheet.py makes a contact sheet.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Rig = require("./rig")
local States = require("./states")

local args = {}
do
	local i = 1
	local list = process.args
	while i <= #list do
		local a = list[i]
		if string.sub(a, 1, 2) == "--" then
			local key = string.sub(a, 3)
			local value = list[i + 1]
			if value == nil or string.sub(value, 1, 2) == "--" then
				args[key] = true
			else
				args[key] = value
				i += 1
			end
		end
		i += 1
	end
end
local DEVICE = if type(args.device) == "string" then args.device else "pc"
-- (the card's width on each device: the life column's card, as the event state lays it out)
local WIDTH = if DEVICE == "phone" then 358 else 640
local HEIGHT = 128
local OUT = (if type(args.out) == "string" then args.out else "tools/ui/shots/card_scenes") .. "/" .. DEVICE
fs.writeDir(OUT)

States.pack = "BitLeveling"
local h = Rig.boot(DEVICE, { pack = "BitLeveling" })
local saved = {}
local pending = {}

Rig.run(h, function()
	-- a life the way a player gets one (the states up to the life screen, unsaved)
	for _, s in States.list do
		if States.forPack(s, "BitLeveling") then
			pcall(h.dismissDaily)
			local ok, err = pcall(s.run, h)
			if not ok then
				print("  (state " .. s.name .. ": " .. tostring(err) .. ")")
			end
			if s.after then
				pcall(s.after, h)
			end
			if s.name == "hud" then
				break
			end
		end
	end
	h.closeSheets()
	h.clearPending()
	local pack = h.pack
	local Instance = h.Loader.globals.Instance
	local UDim2, Color3 = h.roblox.UDim2, h.roblox.Color3
	local SceneArt = h.require(h.clientRoot.SceneArt)
	local Stage = h.require(h.clientRoot.UI.Stage)

	-- the scene ids the cards use, commonest first, with the commonest card for each
	local count, sample = {}, {}
	for _, e in (pack and pack.events) or {} do
		if type(e) == "table" and type(e.art) == "string" then
			count[e.art] = (count[e.art] or 0) + 1
			if not sample[e.art] or tostring(e.id) < tostring(sample[e.art].id) then
				sample[e.art] = e
			end
		end
	end
	local ids = {}
	for id in count do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		if count[a] ~= count[b] then
			return count[a] > count[b]
		end
		return a < b
	end)
	local function plain(t: any): string
		return if type(t) == "table" then tostring(t[1] or "") else tostring(t or "")
	end
	local takes = {}
	local wanted = nil
	if type(args.scenes) == "string" then
		wanted = {}
		for w in string.gmatch(args.scenes, "[^,%s]+") do
			wanted[w] = true
		end
	end
	for _, id in ids do
		local e = sample[id]
		table.insert(takes, { name = id, scene = id, card = { id = e and e.id, title = plain(e and e.title), text = plain(e and e.text) }, env = if args.life then nil else { noLife = true }, n = count[id] })
	end
	-- the play-test's card: Shovel Duty (snow blocks the street)
	local shovel = { id = "var_snow_grown", title = "Shovel Duty", text = "Snow blocks the street again.", art = "street" }
	for _, e in (pack and pack.events) or {} do
		if type(e) == "table" and plain(e.title) == "Shovel Duty" then
			shovel = { id = e.id, title = plain(e.title), text = plain(e.text), art = e.art }
			break
		end
	end
	table.insert(takes, { name = "shovel", scene = shovel.art or "street", card = shovel, n = 0 })
	-- the hour and the season, by hand (a card's words, or the life's year, choose them in play)
	local extra = {
		{ "street", "night", { time = "night" } }, { "street", "rain", { weather = "rain", time = "day" } },
		{ "street", "dusk", { time = "dusk" } }, { "home", "night", { time = "night" } },
		{ "gate_street", "night", { time = "night" } }, { "hunter_school", "night", { time = "night" } },
		{ "park", "autumn", { season = "autumn", weather = "clear" } }, { "park", "winter", { season = "winter", weather = "snow" } },
		{ "park", "spring", { season = "spring", weather = "clear" } }, { "rooftop", "night", { time = "night" } },
		{ "outskirts", "autumn", { season = "autumn", weather = "clear" } },
	}
	for _, x in extra do
		table.insert(takes, { name = x[1] .. "@" .. x[2], scene = x[1], card = { id = x[1] .. "_" .. x[2], title = "", text = "" }, env = x[3], n = 0 })
	end
	-- and every set the kit has that no card names yet (its own place: a studio, a cafe, a park)
	pcall(function()
		local Scenes = h.require(h.clientRoot.UI.HunterScenes)
		for _, id in Scenes.ids() do
			if not count[id] then
				table.insert(takes, { name = id, scene = id, card = { id = "kit_" .. id, title = "", text = "" }, n = 0 })
			end
		end
	end)

	local main = h.realPlayerGui
	for _, take in takes do
		if wanted and not wanted[take.name] and not wanted[take.scene] then
			continue
		end
		local gui = Instance.new("ScreenGui")
		gui.Name = "CardScene"
		gui.IgnoreGuiInset = true
		local frame = Instance.new("Frame")
		frame.Name = "Scene"
		frame.Size = UDim2.fromOffset(WIDTH, HEIGHT)
		frame.BackgroundColor3 = Color3.fromRGB(10, 12, 18)
		frame.BorderSizePixel = 0
		frame.ClipsDescendants = true
		frame.Parent = gui
		gui.Parent = h.gui
		local seed = 0
		for i = 1, #(take.card.id or "") do
			seed = (seed * 31 + string.byte(take.card.id, i)) % 100000
		end
		local t0 = os.clock()
		local ok, err = pcall(SceneArt.draw, frame, take.scene, seed, { fade = Color3.fromRGB(240, 236, 226), card = take.card, env = (function() local e2 = table.clone(take.env or {}); if not args.life then e2.noLife = true end; return e2 end)() })
		if ok and h.realOf[frame]:FindFirstChild("SceneArt") and h.realOf[frame].SceneArt:GetAttribute("Failed") then
			ok, err = false, h.realOf[frame].SceneArt:GetAttribute("Failed")
		end
		local took = (os.clock() - t0) * 1000
		h.wait(0.2)
		-- only the banner is drawn: every other ScreenGui steps aside for the dump
		local hidden = {}
		for _, g in main:GetChildren() do
			if g:IsA("LayerCollector") and g.Name ~= "CardScene" and g.Enabled then
				g.Enabled = false
				table.insert(hidden, g)
			end
		end
		local parts = 0
		for _, d in h.realOf[frame]:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
			end
		end
		local art = h.realOf[frame]:FindFirstChild("SceneArt")
		local setParts = art and art:GetAttribute("Parts")
		local buildMs = art and art:GetAttribute("BuildMs")
		local how = art and string.format("%s %s/%s/%s %s", tostring(art:GetAttribute("Diorama")), tostring(art:GetAttribute("Time")), tostring(art:GetAttribute("Season")), tostring(art:GetAttribute("Weather")), tostring(art:GetAttribute("Pose"))) or ""
		local json = Rig.dump(h, take.name, string.format("%s (%d cards): %s / %s [%s]", take.scene, take.n, take.card.title, take.card.text, how))
		for _, g in hidden do
			g.Enabled = true
		end
		gui:Destroy()
		-- (the dump's screen is the banner's own size)
		local doc = serde.decode("json", json)
		doc.screen = { WIDTH, HEIGHT }
		doc.inset = 0
		table.insert(pending, { path = OUT .. "/" .. take.name .. ".json", data = serde.encode("json", doc, false) })
		table.insert(saved, take.name)
		print(string.format("  %-4s %-22s %4d cards  %4d parts (set %s, built in %s ms)  %6.1f ms  %-44s %s", if ok then "ok" else "FAIL", take.name, take.n, parts, tostring(setParts), tostring(buildMs), took, how, if ok then take.card.title else tostring(err)))
	end
	local _ = Stage
end, function()
	for _, w in pending do
		fs.writeFile(w.path, w.data)
	end
	pending = {}
end, 7200)
for _, w in pending do
	fs.writeFile(w.path, w.data)
end
print(string.format("%d banners -> %s/", #saved, OUT))
if args.png and #saved > 0 then
	local r = process.exec("node", { "tools/gui_render/shoot.js", "--dump", OUT, "--png", OUT, "--bg", "none", "--no-topbar" }, { stdio = "inherit" })
	if not r.ok then
		print("  png failed")
	end
end
