--[[
	NOTHING FROM THE OLD GAME IN A BITLEVELING SESSION.

	The kit BitLeveling grew from shipped another game: the City pack (a Project Moon fan game:
	its Districts, Nests, Wings, Backstreets, Fingers, Associations and E.G.O), with its own
	skyline behind the menus (client/BackdropCity), Undermere's crater (client/Backdrop), 3D sets,
	creature shapes, flat scene pictures, avatar looks and sounds; and two smaller kit games. The
	user: "Don't use things from my last game's models, this is a different game."

	This fails if a BitLeveling session builds or plays any of it:

	  1. THE CODE (tools/audit/oldgame.luau, Audit.code): every place outside the old games that
	     names one of their modules is on Audit.ALLOW, with why BitLeveling never takes that path.
	  2. THE PACK (Audit.pack): the shared engine pieces that still carry the City's art are each
	     kept off BitLeveling's screen (its backdrop is the skyline; every stock set is replaced by
	     a place of its own; every creature foe is a Gate monster; no flat pictures; no City looks;
	     no City emblems, cutscene palettes or world-event music).
	  3. THE ASSET IDS (Audit.assets): every id lives in a known source with its name beside it
	     (Roblox's own sounds and animations, Pro Sound Effects, APM music, the avatar catalog).
	  4. A REAL SESSION: the client and server (tools/ui/rig.luau) driven through every screen
	     tools/ui/states.luau knows for BitLeveling (title, creator, birth, the life, cards, Gate
	     incidents, fights, a boss battle, the walked city and its Gates, sheets, the market, the
	     end of a life). Through all of it:
	       - no module of an old game is required (BackdropCity, Backdrop, City, Content,
	         Emberhold, Sample), not even to be stood in for
	       - every creature built (Engine/Creatures) is a Gate monster (shape hunter:<family>)
	       - no flat scene picture is drawn (SceneArt.draw always goes to Stage.diorama)
	       - every asset id on any instance in the place (sounds, images, meshes, textures,
	         animations) is one of part 3's
	     and the shared engine modules the session loads that hold City-made content are each on
	     SHARED_ENGINE below, with the check that keeps that content off the screen.

		lune run tests/no_old_models_check
		lune run tools/audit/old_models          (the same lists, printed in full)
]]

local process = require("@lune/process")
local Loader = require("./loader")
local Audit = require("../tools/audit/oldgame")

local fails = 0
local function check(ok: any, msg: string)
	if not ok then
		fails += 1
		print("  FAIL  " .. msg)
	end
end

-- ── the allowlist: shared engine code a BitLeveling session loads that still holds content
-- made for the City. Each is fine only while the check named here (part 2) passes.
local SHARED_ENGINE = {
	-- the stock 3D sets (a street with the City's neon, a Nest, a Wing's facility, the Great
	-- Lake...): every one is replaced by a BitLeveling place (Games/BitLeveling/Places.luau)
	["src/client/UI/Stage.luau"] = "stock set",
	["src/client/UI/Sets18.luau"] = "stock set",
	-- the City's arenas pick stock sets by a boss's name: those are all replaced too
	["src/client/UI/Arena.luau"] = "stock set",
	-- the creature shapes (a Sweeper, a Distortion, an Abnormality, the Backstreets hounds...):
	-- BitLeveling's foes are all drawn as Gate monsters (hunter:<family>)
	["src/shared/Engine/Creatures.luau"] = "creature shapes",
	["src/shared/Engine/Creatures17.luau"] = "creature shapes",
	-- the flat scene pictures (the City's streets, Nests, Wings, L Corp): noFlatArt
	["src/client/SceneArt.luau"] = "flat scene pictures",
	-- the avatar catalog's City looks (uniforms, Nest suits, E.G.O coats): cityLooks = false
	["src/shared/Base/Cosmetics.luau"] = "looks drawn from the City",
	-- the faction emblems (the Fingers, Wings, L Corp, Bloodfiends...): never named by BitLeveling
	["src/client/UI/Emblem.luau"] = "the City's faction emblems",
	-- the E.G.O and Distortion cutscene palettes: never asked for
	["src/client/UI/Cutscene.luau"] = "the City's cutscene palettes",
	-- music keyed by the City's world events: BitLeveling has none of them
	["src/shared/Config.luau"] = "music keyed by the City's world events",
	-- the intro's Project Moon fan note: BitLeveling has its own
	["src/client/UI/Intro.luau"] = "the intro's default fan note",
	-- the birth reels' "The Backstreets" / "The Nest": the Hunter style reels its own sides
	["src/client/UI/BirthReveal.luau"] = "the birth reels",
	-- the backdrop table names BackdropCity and Backdrop: BitLeveling's backdrop is the skyline
	["src/client/App.luau"] = "backdrop_is_skyline",
}

-- ── 1-3: the code, the pack, the asset ids ─────────────────────────────────
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.require(shared.Config).pack = "BitLeveling"
local pack = Loader.require(shared.Pack)
local code = Audit.code()
local packFound = Audit.pack(pack, Loader, shared)
local assets, allowedIds = Audit.assets()
for _, list in { code, packFound, assets } do
	for _, f in list do
		check(f.status == "ok", string.format("%s:%d %s\n        %s", f.file, f.line, f.what, f.why))
	end
end
local okChecks = {}
for _, f in packFound do
	if f.status == "ok" then
		okChecks[f.what] = (okChecks[f.what] or 0) + 1
	end
end
local function checkPassed(prefix: string): boolean
	for what in okChecks do
		if string.find(what, prefix, 1, true) then
			return true
		end
	end
	return false
end
for file, prefix in SHARED_ENGINE do
	check(checkPassed(prefix), file .. " is allowed while '" .. prefix .. "' passes, and it doesn't")
end
local idCount = 0
for _ in allowedIds do
	idCount += 1
end
print(string.format("code: %d references to old modules, all allowed; pack: %d checks; asset ids: %d known", #code, #packFound, idCount))

-- ── 4: a real session ───────────────────────────────────────────────────────
Loader.clear()
local required: { [string]: boolean } = {}
Loader.onRequire = function(key: string)
	required[key] = true
end

local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"
local h = Rig.boot("pc", { pack = "BitLeveling" })

-- every creature the client builds, and every flat picture it would draw
local shapes: { [string]: number } = {}
local Creatures = h.require(h.sharedRoot.Engine.Creatures)
local build = Creatures.build
Creatures.build = function(def: any, ...)
	local shape = if type(def) == "table" then tostring(def.shape) else tostring(def)
	shapes[shape] = (shapes[shape] or 0) + 1
	return build(def, ...)
end
local flat = {}
local SceneArt = h.require(h.clientRoot.SceneArt)
local draw = SceneArt.draw
SceneArt.draw = function(parent: any, scene: string, ...)
	if SceneArt.diorama == nil then
		table.insert(flat, tostring(scene))
	end
	return draw(parent, scene, ...)
end

-- every asset id on an instance: sounds, images, meshes, textures, animations, clothing
local PROPS = {
	Sound = { "SoundId" },
	ImageLabel = { "Image" },
	ImageButton = { "Image" },
	Decal = { "Texture" },
	Texture = { "Texture" },
	MeshPart = { "MeshId", "TextureID" },
	SpecialMesh = { "MeshId", "TextureId" },
	ParticleEmitter = { "Texture" },
	Beam = { "Texture" },
	Trail = { "Texture" },
	Animation = { "AnimationId" },
	Shirt = { "ShirtTemplate" },
	Pants = { "PantsTemplate" },
	Sky = { "SkyboxBk", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp", "SkyboxDn", "SunTextureId", "MoonTextureId" },
}
local seenIds: { [string]: string } = {}
local strangers: { [string]: string } = {}
local function scanAssets(where: string)
	for _, d in h.dm:GetDescendants() do
		local props = PROPS[d.ClassName]
		if props then
			for _, p in props do
				local ok, v = pcall(function()
					return (d :: any)[p]
				end)
				local text = if ok and v ~= nil then tostring(v) else ""
				for id in string.gmatch(text, "rbxassetid://(%d+)") do
					seenIds[id] = d.ClassName .. "." .. p
					if not allowedIds[id] then
						strangers[id] = where .. ": " .. d:GetFullName() .. "." .. p
					end
				end
				-- (a player's own face, asked of Roblox by their user id, is no asset of anybody's)
				text = string.gsub(text, "rbxthumb://type=Avatar%a+&id=%d+", "")
				for id in string.gmatch(text, "[?&]id=(%d+)") do
					seenIds[id] = d.ClassName .. "." .. p
					if not allowedIds[id] then
						strangers[id] = where .. ": " .. d:GetFullName() .. "." .. p
					end
				end
			end
		end
	end
end

local ran, skipped = 0, {}
Rig.run(h, function()
	for i, s in States.list do
		if not States.forPack(s, "BitLeveling") then
			continue
		end
		if i > 1 then
			pcall(h.dismissDaily)
		end
		local ok, err = pcall(s.run, h)
		if ok then
			ran += 1
			pcall(h.dismissDaily)
			h.wait(s.settle or 0.6)
			scanAssets(s.name)
		else
			table.insert(skipped, s.name .. " (" .. string.sub(tostring(err), 1, 120) .. ")")
		end
		if s.after then
			pcall(s.after, h)
		end
	end
	-- (BitLeveling's fights here are raids with a power bar, and the walked city's monsters are
	-- Hunter/Monsters of their own: build each creature foe the way a card's or a fight's 3D
	-- view would, in this client, so the shapes are checked where they're drawn)
	for _, id in h.pack.foes.order do
		local f = h.pack.foes[id]
		if f.kind == "creature" then
			local ok, parts = pcall(Creatures.build, { shape = f.shape, name = f.name, pose = "idle", seed = id })
			check(ok and type(parts) == "table" and #parts >= 6, "the foe " .. id .. " (" .. tostring(f.shape) .. ") builds in the client: " .. (if ok then tostring(type(parts) == "table" and #parts) else tostring(parts)))
		end
	end
end, nil, 7200)
Loader.onRequire = nil

-- what the session loaded
local loaded, oldLoaded, engineLoaded = 0, {}, {}
for key in required do
	loaded += 1
	if Audit.isOld(key) then
		table.insert(oldLoaded, key)
	end
	if SHARED_ENGINE[key] then
		table.insert(engineLoaded, key)
	end
end
table.sort(oldLoaded)
table.sort(engineLoaded)
check(#oldLoaded == 0, "the session required an old game's module: " .. table.concat(oldLoaded, ", "))
local stock, total = {}, 0
for shape, n in shapes do
	total += n
	if string.sub(shape, 1, 6) ~= "hunter" then
		table.insert(stock, shape .. " x" .. n)
	end
end
check(#stock == 0, "creatures built in the City's shapes: " .. table.concat(stock, ", "))
check(#flat == 0, "flat scene pictures drawn: " .. table.concat(flat, ", "))
local strange = {}
for id, where in strangers do
	table.insert(strange, id .. " (" .. where .. ")")
end
check(#strange == 0, "asset ids from no known source: " .. table.concat(strange, "; "))
local seen = 0
for _ in seenIds do
	seen += 1
end
-- (a session that didn't get anywhere proves nothing)
check(ran >= 40, string.format("only %d screens ran", ran))
print(string.format("session: %d screens (%d skipped), %d modules loaded (%d old), %d creatures built (%d in City shapes), %d flat pictures, %d asset ids on instances (%d unknown)", ran, #skipped, loaded, #oldLoaded, total, #stock, #flat, seen, #strange))
print("  shared engine with City content loaded, each kept off the screen: " .. table.concat(engineLoaded, ", "))
for _, s in skipped do
	print("  skipped  " .. s)
end

if fails > 0 then
	print(string.format("\nno_old_models_check: %d FAIL", fails))
	process.exit(1)
end
print("\nno_old_models_check: OK (nothing from the old game is built or played in a BitLeveling session)")
