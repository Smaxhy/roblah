--[[
	THE OLD GAME IN A BITLEVELING SESSION: what a BitLeveling session (its server and its client)
	could see or hear that was made for another game. The kit BitLeveling grew from shipped the
	City pack (a Project Moon fan game: Districts, Nests, Wings, the Backstreets, Fingers,
	Associations, E.G.O) and Undermere, with their own backdrop, sets, creatures, looks and
	sounds, and two smaller kit games (Emberhold, Sample).

		lune run tools/audit/old_models              the whole list, file:line, and what keeps each out
		lune run tools/audit/old_models -- --bad     only what isn't kept out (exit 1 if any)

	Three parts:
	  1. CODE. Every place code outside the old games names one of their modules (a require,
	     a WaitForChild/FindFirstChild, a module table). Each must be on ALLOW below, saying why
	     a BitLeveling session never takes that path (and, where it can be checked, the pack check
	     that proves it).
	  2. SHARED ENGINE CONTENT MADE FOR THE CITY. Pieces of the shared engine that still carry
	     the City's art (the stock 3D sets, the creature shapes, the flat scene pictures, the
	     looks, the faction emblems, the cutscene palettes, the world-event music). Each has a
	     check on the BitLeveling pack that it never reaches the screen.
	  3. ASSET IDS. Every sound, music, animation and catalog id in the code, and where it comes
	     from. Ids may live only in the files on ASSET_SOURCES (Roblox's own uploads, Pro Sound
	     Effects, the client's engine files, APM music, Roblox's default animations, the avatar
	     catalog), each with its name beside it; tools/sfx/verify_ids.py checks the sound and
	     music ids against the Creator Store. An id anywhere else is reported.
	tests/no_old_models_check runs this and then a real session (client and server).

	As a module: local Audit = require("tools/audit/old_models")
		Audit.code()            -> { finding }        (part 1)
		Audit.pack(pack, Loader, sharedRoot) -> { finding }   (part 2, on a loaded pack)
		Audit.assets()          -> { finding }, allowedIds   (part 3; allowedIds[id] = source)
	A finding: { file, line, what, status = "ok" | "bad", why }.
]]

local fs = require("@lune/fs")

local Audit = {}

-- ── the old games ───────────────────────────────────────────────────────────
Audit.OLD = {
	{ path = "src/client/BackdropCity.luau", module = "BackdropCity", what = "the City pack's skyline (its Districts, the Nests crowned in each Wing's colour, the Backstreets)" },
	{ path = "src/client/Backdrop.luau", module = "Backdrop", what = "Undermere's crater backdrop" },
	{ path = "src/shared/City", module = "City", what = "the City pack (events, people, places, looks)" },
	{ path = "src/shared/Content", module = "Content", what = "Undermere, the kit's first setting" },
	{ path = "src/shared/Games/Emberhold", module = "Emberhold", what = "Emberhold, another kit game" },
	{ path = "src/shared/Games/Sample", module = "Sample", what = "the kit's sample game" },
}

local function isOld(file: string): boolean
	for _, o in Audit.OLD do
		if file == o.path or string.sub(file, 1, #o.path + 1) == o.path .. "/" then
			return true
		end
	end
	return false
end
Audit.isOld = isOld

-- ── the allowlist (shared engine code that names an old module, and why that path is never a
-- BitLeveling session's). `check` names the pack check (part 2) that proves it.
Audit.ALLOW = {
	{
		file = "src/server/AuctionHouse/init.luau",
		match = 'script:WaitForChild%("City"%)',
		why = "AuctionHouse/City.luau is the auction house's place in this game's own city, not the City pack",
	},
	{
		file = "src/shared/Pack.luau",
		match = 'FindFirstChild%("City"%)',
		why = "the fallback when Config.pack names no game in the build; BitLeveling is in it (check: pack_is_bitleveling)",
	},
	{
		file = "src/server/init.luau",
		match = "require%(script%.City%)",
		why = "server/City.luau is the shared server's day and chronicle, not the City pack; it only shows the running pack's words",
	},
	{
		file = "src/client/App.luau",
		match = 'BACKDROP_MODULES = ',
		why = "the backdrop is picked by pack.backdrop; BitLeveling's is \"skyline\" (check: backdrop_is_skyline)",
	},
	{
		file = "src/client/init.client.luau",
		match = 'Config%.pack == "City" then "BackdropCity" else "BackdropSkyline"',
		why = "the live city pauses the City pack's skyline only when Config.pack is the City; any other pack pauses BackdropSkyline",
	},
	{
		file = "src/client/BackdropSkyline/init.luau",
		match = 'FindFirstChild%("City"%)',
		why = "the skyline's own folder of towers, named City",
	},
}

-- ── helpers ─────────────────────────────────────────────────────────────────
local function walk(dir: string, out: { string })
	for _, name in fs.readDir(dir) do
		local p = dir .. "/" .. name
		if fs.isDir(p) then
			walk(p, out)
		elseif string.sub(name, -5) == ".luau" or string.sub(name, -4) == ".lua" then
			table.insert(out, p)
		end
	end
	return out
end

local function sourceFiles(): { string }
	local files = walk("src", {})
	table.sort(files)
	return files
end
Audit.sourceFiles = sourceFiles

local function lines(file: string): { string }
	local out = {}
	for l in string.gmatch(fs.readFile(file) .. "\n", "([^\n]*)\n") do
		table.insert(out, l)
	end
	return out
end

local function trimmed(s: string): string
	local t = string.gsub(s, "^%s+", "")
	return string.sub(t, 1, 140)
end

-- ── 1. code ─────────────────────────────────────────────────────────────────
-- the ways code reaches a module by name
local function namesOldModule(line: string): string?
	if string.match(line, "^%s*%-%-") then
		return nil -- (a comment)
	end
	for _, o in Audit.OLD do
		local m = o.module
		if string.find(line, 'WaitForChild%("' .. m .. '"%)') or string.find(line, 'FindFirstChild%("' .. m .. '"%)') then
			return m
		end
		if string.find(line, "require%([^)]*%." .. m .. "%f[^%w_]") then
			return m
		end
		-- (a module's name in a table of names: only the unique ones, "City" is a word too)
		-- (not an instance's Name = "Backdrop")
		if (m == "BackdropCity" or m == "Backdrop" or m == "Emberhold") and string.find(line, '"' .. m .. '"') and not string.find(line, 'Name = "' .. m .. '"') then
			return m
		end
	end
	return nil
end

function Audit.code(): { any }
	local found = {}
	for _, file in sourceFiles() do
		if isOld(file) then
			continue
		end
		for n, line in lines(file) do
			local m = namesOldModule(line)
			if m then
				local allow = nil
				for _, a in Audit.ALLOW do
					if a.file == file and string.find(line, a.match) then
						allow = a
						break
					end
				end
				table.insert(found, {
					file = file,
					line = n,
					what = m .. ": " .. trimmed(line),
					status = if allow then "ok" else "bad",
					why = if allow then allow.why else "names an old game's module from shared code: guard it, or add it to Audit.ALLOW with why BitLeveling never takes this path",
				})
			end
		end
	end
	return found
end

-- ── 2. shared engine content made for the City, checked on the pack ────────
-- the stock 3D sets (client/UI/Stage.luau and Sets18.luau), by their `function SETS.<id>`
function Audit.stockSets(): { { id: string, file: string, line: number } }
	local out = {}
	for _, file in { "src/client/UI/Stage.luau", "src/client/UI/Sets18.luau" } do
		for n, line in lines(file) do
			local id = string.match(line, "^%s*function SETS%.([%w_]+)%(")
			if id then
				table.insert(out, { id = id, file = file, line = n })
			end
		end
	end
	return out
end

local CITY_EMBLEMS = { "faction.thumb", "faction.middle", "faction.index", "faction.ring", "faction.fingers", "faction.fixers", "faction.hana", "faction.wings", "faction.lcorp", "faction.bloodfiend", "faction.limbus", "faction.library", "faction.syndicate", "faction.night", "faction.pinky", "faction.kurokumo", "faction.rats", "faction.blade", "faction.head", "faction.outskirts" }
local CITY_CUTSCENES = { "ego", "distortion" }

local function lineOf(file: string, pattern: string): number
	for n, line in lines(file) do
		if string.find(line, pattern) then
			return n
		end
	end
	return 0
end

-- strings the BitLeveling game's own data names (its folder and the Hunter modules)
local function gameStrings(): { { file: string, line: number, text: string } }
	local out = {}
	for _, dir in { "src/shared/Games/BitLeveling", "src/shared/Hunter" } do
		for _, file in walk(dir, {}) do
			for n, line in lines(file) do
				for s in string.gmatch(line, '"([^"]*)"') do
					table.insert(out, { file = file, line = n, text = s })
				end
			end
		end
	end
	return out
end

function Audit.pack(pack: any, Loader: any, sharedRoot: any): { any }
	local found = {}
	local function add(file: string, line: number, what: string, ok: boolean, why: string)
		table.insert(found, { file = file, line = line, what = what, status = if ok then "ok" else "bad", why = why })
	end
	local spec = "src/shared/Games/BitLeveling/Spec.luau"

	-- the pack is BitLeveling's (Pack.luau's fallback never runs)
	add("src/shared/Pack.luau", lineOf("src/shared/Pack.luau", 'FindFirstChild%("City"%)'), "pack_is_bitleveling: Config.pack's game is in the build", type(pack) == "table" and type(pack.meta) == "table" and pack.meta.title ~= nil and string.find(string.lower(tostring(pack.meta.title)), "bit") ~= nil, "the running pack is BitLeveling (" .. tostring(pack and pack.meta and pack.meta.title) .. ")")

	-- the backdrop
	add(spec, lineOf(spec, 'backdrop = "skyline"'), "backdrop_is_skyline: client/BackdropCity (the City's skyline) and client/Backdrop (Undermere's crater)", pack.backdrop == "skyline", "pack.backdrop = " .. tostring(pack.backdrop) .. " (App.luau loads BackdropSkyline; the others are never required)")

	-- the stock 3D sets: every one replaced by a place of BitLeveling's own
	local replaced = {}
	for _, p in pack.places or {} do
		if type(p) == "table" then
			for _, s in p.replaces or {} do
				replaced[s] = p.id
			end
		end
	end
	for _, s in Audit.stockSets() do
		add(s.file, s.line, "stock set " .. s.id .. " (made for the City)", replaced[s.id] ~= nil, if replaced[s.id] then "built as BitLeveling's " .. replaced[s.id] .. " (Games/BitLeveling/Places.luau)" else "nothing of BitLeveling's replaces it: a card, vignette or fight that names it builds the City's set")
	end

	-- the creature shapes (Engine/Creatures' stock shapes and Creatures17 are the City's designs)
	local creatures, stock = 0, {}
	for _, id in (pack.foes and pack.foes.order) or {} do
		local f = pack.foes[id]
		if type(f) == "table" and f.kind == "creature" then
			creatures += 1
			local shape = tostring(f.shape or "")
			if string.sub(shape, 1, 7) ~= "hunter:" and shape ~= "hunter" then
				table.insert(stock, id .. "=" .. shape)
			end
		end
	end
	for id, b in pack.bosses or {} do
		if type(b) == "table" and b.shape then
			local shape = tostring(b.shape)
			if string.sub(shape, 1, 6) ~= "hunter" then
				table.insert(stock, "boss " .. tostring(id) .. "=" .. shape)
			end
		end
	end
	add("src/shared/Engine/Creatures.luau", lineOf("src/shared/Engine/Creatures.luau", "Creatures17"), string.format("creature shapes: %d creature foes", creatures), #stock == 0, if #stock == 0 then "every one is drawn as a Gate monster of its family (hunter:<family>, Hunter/Monsters)" else "in a City shape: " .. table.concat(stock, ", "))

	-- the flat scene pictures (client/SceneArt.luau: the City's streets, Nests, Wings, L Corp)
	add("src/client/SceneArt.luau", lineOf("src/client/SceneArt.luau", "SceneArt.diorama then"), "flat scene pictures", pack.noFlatArt == true, "noFlatArt: a card's place is built from parts (Stage.diorama), never a picture; a place that won't build is left dark")

	-- the looks (Base/Cosmetics: city = true, and every uniform)
	local cityLooks = {}
	for category, cat in pack.cosmetics or {} do
		if type(cat) == "table" and type(cat.options) == "table" then
			for _, o in cat.options do
				if type(o) == "table" and (o.city or o.uniform) then
					table.insert(cityLooks, category .. ":" .. tostring(o.id))
				end
			end
		end
	end
	add("src/shared/Base/Cosmetics.luau", lineOf("src/shared/Base/Cosmetics.luau", "city = true"), "looks drawn from the City (uniforms, Nest suits, E.G.O coats, Bloodfiend reds)", #cityLooks == 0, if #cityLooks == 0 then "spec.cityLooks = false: none in the catalog (Base/init.luau)" else "still offered: " .. table.concat(cityLooks, ", "))

	-- emblems and cutscene palettes the game's data could name
	local strings = gameStrings()
	local named = {}
	for _, s in strings do
		if table.find(CITY_EMBLEMS, s.text) then
			table.insert(named, s.file .. ":" .. s.line .. " " .. s.text)
		end
	end
	add("src/client/UI/Emblem.luau", lineOf("src/client/UI/Emblem.luau", '"faction%.fixers"'), "the City's faction emblems", #named == 0, if #named == 0 then "BitLeveling's data never names one (its guild crests are its own)" else "named: " .. table.concat(named, "; "))
	local styles = {}
	for _, file in walk("src/shared/Games/BitLeveling", {}) do
		for n, line in lines(file) do
			for _, k in CITY_CUTSCENES do
				if string.find(line, 'style = "' .. k .. '"') then
					table.insert(styles, file .. ":" .. n)
				end
			end
		end
	end
	add("src/client/UI/Cutscene.luau", lineOf("src/client/UI/Cutscene.luau", "^%s*ego = "), "the City's cutscene palettes (ego, distortion)", #styles == 0, if #styles == 0 then "no BitLeveling cutscene asks for them" else "asked for at " .. table.concat(styles, ", "))

	-- the world-event music keyed by the City's world events
	local Config = Loader.require(sharedRoot.Config)
	local clash = {}
	for id in (Config.music and Config.music.worldEvents) or {} do
		if pack.worldEvents and pack.worldEvents[id] then
			table.insert(clash, id)
		end
	end
	add("src/shared/Config.luau", lineOf("src/shared/Config.luau", "worldEvents = {"), "music keyed by the City's world events", #clash == 0, if #clash == 0 then "BitLeveling has none of those events" else "BitLeveling raises: " .. table.concat(clash, ", "))

	-- the intro's fan note (about Project Moon) and the City's reels at birth
	add("src/client/UI/Intro.luau", lineOf("src/client/UI/Intro.luau", "fanNote"), "the intro's default fan note (Project Moon)", type(pack.meta) == "table" and type(pack.meta.fanNote) == "string", "BitLeveling's meta.fanNote is shown instead")
	add("src/client/UI/BirthReveal.luau", lineOf("src/client/UI/BirthReveal.luau", "The Backstreets"), "the birth reels' Backstreets and Nest", type(pack.theme) == "table" and pack.theme.style == "hunter", "the Hunter style reels BitLeveling's own sides of the city")
	return found
end

-- ── 3. asset ids ────────────────────────────────────────────────────────────
-- where ids may live, and where they come from
Audit.ASSET_SOURCES = {
	["src/shared/Config.luau"] = "sounds: Roblox's own uploads [R]/[RP], Pro Sound Effects [PSE], the client's engine files [ENG]; music: APM (Roblox's music library). tools/sfx/verify_ids.py checks them on the Creator Store",
	["src/shared/Hunter/Invasion/Hooks.luau"] = "none: the owner's own ids go here; the one there is the example in its comment",
	["src/shared/Hunter/Score.luau"] = "music: every track with its name, its library and why it plays (docs/MUSIC.md)",
	["src/client/WorldSfx.luau"] = "each id with its Creator Store name and library (PSE, Roblox); tools/sfx/verify_ids.py",
	["src/client/Sfx.luau"] = "the classic sounds Roblox itself uploaded from the client's content/sounds (swordslash.wav...)",
	["src/shared/Hunter/R6Rig.luau"] = "Roblox's default Animate script animations",
	["src/shared/Hunter/Looks.luau"] = "Roblox avatar catalog hair, each named, each with a built fallback",
	["src/shared/Hunter/PersonLooks.luau"] = "the same catalog hair (Looks.luau) for named people",
}

-- an id on a line: rbxassetid://N anywhere; in the source files, the numbers in their tables
local function idsOn(line: string, source: boolean): { string }
	local out = {}
	for id in string.gmatch(line, "rbxassetid://(%d+)") do
		table.insert(out, id)
	end
	if source then
		local code = string.gsub(line, "%-%-.*$", "")
		for _, pat in { "id = (%d%d%d%d%d%d+)", "{ (%d%d%d%d%d%d+),", "= (%d%d%d%d%d%d+)[,%s}]", "hair = (%d%d%d%d%d%d+)" } do
			for id in string.gmatch(code .. " ", pat) do
				if not table.find(out, id) then
					table.insert(out, id)
				end
			end
		end
		-- (a list of them: music moods)
		local list = string.match(code, "= {%s*([%d,%s]+)}")
		if list then
			for id in string.gmatch(list, "%d%d%d%d%d%d+") do
				if not table.find(out, id) then
					table.insert(out, id)
				end
			end
		end
	else
		for _, pat in { "SoundId%s*=%s*\"?(%d%d%d%d%d+)", "Texture%s*=%s*\"?(%d%d%d%d%d+)", "Image%s*=%s*\"?(%d%d%d%d%d+)", "MeshId%s*=%s*\"?(%d%d%d%d%d+)", "AnimationId%s*=%s*\"?(%d%d%d%d%d+)" } do
			for id in string.gmatch(line, pat) do
				table.insert(out, id)
			end
		end
	end
	return out
end

-- a number that isn't an asset: a hash constant, an admin's user id
local function notAsset(line: string): boolean
	return string.find(line, "^%s*local [%w_]+ = %d+%s*$") ~= nil or string.find(line, "users = {") ~= nil
end

-- the name an id carries on its line: a comment, `name = "..."`, a `{ id, "name" }` pair, a file
-- name key (["swordslash.wav"] = id), or the role it's under (idle = "rbxassetid://...")
local function namedLine(line: string): boolean
	return string.find(line, "%-%-") ~= nil
		or string.find(line, 'name = "') ~= nil
		or string.find(line, ', "[^"]+" }') ~= nil
		or string.find(line, '%["[^"]+%.wav"%] = ') ~= nil
		or string.find(line, '^%s*[%w_]+ = "rbxassetid://%d+",') ~= nil
end

function Audit.assets(): ({ any }, { [string]: string })
	local found = {}
	local allowed: { [string]: string } = {}
	local perFile: { [string]: { [string]: boolean } } = {}
	local unnamed = {}
	for _, file in sourceFiles() do
		local source = Audit.ASSET_SOURCES[file]
		for n, line in lines(file) do
			if string.match(line, "^%s*%-%-") or notAsset(line) then
				continue
			end
			local ids = idsOn(line, source ~= nil)
			if #ids == 0 then
				continue
			end
			if source then
				perFile[file] = perFile[file] or {}
				for _, id in ids do
					perFile[file][id] = true
				end
				if namedLine(line) then
					for _, id in ids do
						allowed[id] = file
					end
				else
					table.insert(unnamed, { file = file, line = n, ids = ids, text = line })
				end
			else
				table.insert(found, {
					file = file,
					line = n,
					what = table.concat(ids, ", ") .. ": " .. trimmed(line),
					status = if isOld(file) then "ok" else "bad",
					why = if isOld(file) then "in an old game's own code, which a BitLeveling session never loads (part 1)" else "an asset id outside the known sources (Audit.ASSET_SOURCES): where does it come from?",
				})
			end
		end
	end
	-- an id with no name on its own line is fine when it's named elsewhere (a catalog hair a
	-- person wears, named in Looks' catalog); otherwise it's reported
	for _, u in unnamed do
		local missing = {}
		for _, id in u.ids do
			if not allowed[id] then
				table.insert(missing, id)
			end
		end
		if #missing > 0 then
			table.insert(found, { file = u.file, line = u.line, what = table.concat(missing, ", ") .. ": " .. trimmed(u.text), status = "bad", why = "an id with no name beside it, named nowhere else: say what it is and whose it is, or take it out" })
			for _, id in missing do
				allowed[id] = u.file
			end
		end
	end
	local files = {}
	for file in Audit.ASSET_SOURCES do
		table.insert(files, file)
	end
	table.sort(files)
	for _, file in files do
		local c = 0
		for _ in perFile[file] or {} do
			c += 1
		end
		table.insert(found, { file = file, line = 0, what = string.format("%d asset ids", c), status = "ok", why = Audit.ASSET_SOURCES[file] })
	end
	return found, allowed
end

-- ── the command line ────────────────────────────────────────────────────────
function Audit.report(sections: { { title: string, list: { any } } }, onlyBad: boolean?): number
	local bad = 0
	for _, sec in sections do
		local shown = {}
		for _, f in sec.list do
			if f.status == "bad" then
				bad += 1
			end
			if not onlyBad or f.status == "bad" then
				table.insert(shown, f)
			end
		end
		print(string.format("\n%s (%d)", sec.title, #sec.list))
		for _, f in shown do
			print(string.format("  %-3s %s:%d  %s", if f.status == "bad" then "BAD" else "ok", f.file, f.line, f.what))
			print("        " .. f.why)
		end
	end
	return bad
end

return Audit
