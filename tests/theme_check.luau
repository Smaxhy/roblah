--[[
	NO STRAYS: a screen that uses a colour, a text size or a corner that isn't in UI/Theme fails.
	(docs/GUI.md. Colours: Theme.colors, Theme.tint, Theme.dim, Theme.rarity, the rank and class
	colours. Sizes: Theme.type. Corners: Theme.radius, or Kit.round for a pill.)

		lune run tests/theme_check              every screen
		lune run tests/theme_check -- Name      one file, every stray with its line

	It reads the source, so it takes a second. What it can't see from there (a size worked out while
	playing) tests/ui_check looks at on every screen it opens.

	NOT CHECKED: what paints the world or a picture instead of the interface (PAINT below); in those
	only lines that colour a label, a button or a box are read. A line that has to have its own colour
	says why: `-- art: ...` at its end.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")

local SIZES, RADII = {}, {}
do
	local src = fs.readFile("src/client/UI/Theme.luau")
	for n in string.gmatch(string.match(src, "Theme%.type = (%b{})") :: string, "= ?(%d+)") do
		SIZES[tonumber(n) :: number] = true
	end
	for n in string.gmatch(string.match(src, "Theme%.radius = (%b{})") :: string, "= ?(%d+)") do
		RADII[tonumber(n) :: number] = true
	end
end

-- (the world, effects, pictures: their colours are paint)
local PAINT = {}
for name in string.gmatch("Movement LiveEvents FerryLights CrownFront UltimateStage DungeonMood Slipstream BossDance GemMesh LightGuard WorldLight Stage FightCine SceneArt AvatarView CreatureView ItemPreview HunterProps Vfx WeaponIcon ArcCalendar WorkBoards MoveForms HunterLive Arena Fx3D World3D Emblem Art DeathScene CityHud Cinematics OpeningCutscene OpeningSet OpeningFilm OpeningFight OpeningMorning FilmActing TitleStage", "%S+") do
	PAINT[name] = true
end
local WORLD = { "^Fx", "Fx$", "Anim$", "Vfx$", "World$", "Props$", "Feel$", "Beats$", "^Backdrop" }
-- being remade by somebody else at the moment: no more strays than there were (take a line out
-- when it's done, and it is held to nothing like every other)
local CEILING: { [string]: number } = {
	-- the title, the intro and the cutscenes
	Intro = 33,
	-- the forge and owned places
	EstateKit = 4, ForgeUI = 18,
}

local GUI_KEY = { "BackgroundColor3", "TextColor3", "ImageColor3", "PlaceholderColor3", "[Ss]troke%(" }

local function straysOf(name: string, src: string): { string }
	local out = {}
	local paint = PAINT[name] == true
	for _, w in WORLD do
		paint = paint or string.find(name, w) ~= nil
	end
	local n = 0
	for line in string.gmatch(src .. "\n", "(.-)\n") do
		n += 1
		if string.find(line, "%-%- art:") or string.find(line, "^%s*%-%-") then
			continue
		end
		local function stray(what: string)
			table.insert(out, string.format("%d: %s", n, what))
		end
		-- in the Hunter look "ink" is light and "paperHi" is navy: a plate mixed with ink turns cream,
		-- a word in paperHi can't be read on the navy behind it (C.shade darkens, C.light is light)
		if string.find(line, ":Lerp%(C%.ink[,%s]") and string.find(line, "BackgroundColor3") then
			stray("a plate mixed with C.ink (use C.shade)")
		end
		if string.find(line, "TextColor3 = C%.paperHi") or string.find(line, "TextColor3 = color or C%.paperHi") then
			stray("words in C.paperHi (use C.light)")
		end
		local gui = false
		for _, k in GUI_KEY do
			gui = gui or string.find(line, k) ~= nil
		end
		if gui or not paint then
			for kind, inside in string.gmatch(line, "Color3%.(%a+)(%b())") do
				local a, b, c = string.match(inside, "^%(%s*([%d%.]+)%s*,%s*([%d%.]+)%s*,%s*([%d%.]+)%s*%)$")
				local x, y, z = tonumber(a), tonumber(b), tonumber(c)
				if x and y and z and (kind == "fromRGB" or kind == "new") then
					local white = x == y and y == z and x == (if kind == "new" then 1 else 255)
					local black = x == 0 and y == 0 and z == 0
					if not white and not black then
						stray("color Color3." .. kind .. inside)
					end
				elseif kind == "fromHex" and string.find(inside, '^%("') then
					stray("color Color3.fromHex" .. inside)
				end
			end
		end
		for _, key in { "TextSize", "textSize", "MaxTextSize", "MinTextSize" } do
			for value in string.gmatch(line, "%f[%a]" .. key .. "%s*=%s*([^,;}]+)") do
				-- (a plain number, or the ones an if chooses between)
				local plain = string.match(value, "^(%d+)%f[^%d]")
				local list = {}
				if plain then
					table.insert(list, plain)
				elseif string.find(value, "^if ") then
					for v in string.gmatch(value, "then (%d+)%f[^%d]") do table.insert(list, v) end
					for v in string.gmatch(value, "else (%d+)%f[^%d]") do table.insert(list, v) end
				end
				for _, v in list do
					if not SIZES[tonumber(v) :: number] then
						stray("text size " .. v)
					end
				end
			end
		end
		-- (words inside a text: <font size="10" color="#ffc85a"> got past every rule above)
		for v in string.gmatch(line, '<font[^>]-size=\\?"(%d+)') do
			if not SIZES[tonumber(v) :: number] then
				stray("text size " .. v .. " inside a text")
			end
		end
		if string.find(line, '<font[^>]-color=\\?"#%x%x%x%x%x%x') then
			stray("a color by hand inside a text (use Kit.tone)")
		end
		if string.find(line, '<font[^>]-face=') then
			stray("a font by hand inside a text (use Theme.fonts)")
		end
		for v in string.gmatch(line, "CornerRadius%s*=%s*UDim%.new%(0,%s*(%d+)%)") do
			if not RADII[tonumber(v) :: number] then
				stray("corner " .. v)
			end
		end
		for v in string.gmatch(line, "Kit%.corner%((%d+)%)") do
			if not RADII[tonumber(v) :: number] then
				stray("corner " .. v)
			end
		end
	end
	return out
end

local only = nil
for _, a in process.args do
	if a ~= "--" then only = a end
end
local names, sources = {}, {}
for _, dir in { "src/client", "src/client/UI" } do
	for _, f in fs.readDir(dir) do
		local name = string.match(f, "^(.+)%.luau$")
		if name and name ~= "Theme" then
			table.insert(names, name)
			sources[name] = fs.readFile(dir .. "/" .. f)
		end
	end
end
table.sort(names)
local failed, screens = 0, 0
for _, name in names do
	if only and name ~= only then
		continue
	end
	screens += 1
	local list = straysOf(name, sources[name])
	local most = CEILING[name] or 0
	if only then
		print(name .. ": " .. #list .. " strays")
		for _, s in list do print("  " .. s) end
	end
	if #list > most then
		failed += 1
		print(string.format("  FAIL  %s: %d not from Theme (at most %d)", name, #list, most))
		if not only then
			for i = 1, math.min(#list, 6) do print("          " .. list[i]) end
		end
	elseif most > 0 then
		print(string.format("  ok    %s: %d of its old %d are left (being remade)", name, #list, most))
	end
end

-- it does catch one
local caught = #straysOf("Probe", 'x.TextSize = 15\ny.BackgroundColor3 = Color3.fromRGB(10, 20, 30)\nnew("UICorner", { CornerRadius = UDim.new(0, 7) })\nz.Text = \'<font size="10" color="#ffc85a">\'')
if caught ~= 5 then
	failed += 1
	print("  FAIL  the check itself: 5 strays planted, " .. caught .. " found")
end
print(string.format("%d files read", screens))
if failed > 0 then
	print("theme_check: " .. failed .. " FAILED")
	process.exit(1)
end
print("theme_check: every color, text size and corner comes from UI/Theme.")
