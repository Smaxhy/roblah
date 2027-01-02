--[[
	THE CONTROLS A PLAYER CAN CHANGE (BitLeveling): which key does what, and how the camera and
	the sprint behave. Pure data and rules, no Roblox services: the server cleans what a client
	sends before it is saved with the profile (server setSetting "controls"), and the client reads
	the same table to know which key is which (client/CombatInput, client/ShiftLock, the Controls
	part of UI/Settings).

	A set of controls is { keys = { [action] = key name }, opts = { ... } }. A key name is an
	Enum.KeyCode name ("LeftShift", "Q", "F"). Only what differs from the defaults is saved
	(Controls.diff), so a default changed in a later version reaches everyone who never touched it.

		Controls.ACTIONS                 every action, in menu order: { id, name, key, group, hint? }
		Controls.defaults() -> cfg
		Controls.sanitize(raw) -> cfg    anything a client sent, made safe and whole
		Controls.diff(cfg) -> small      only what isn't the default (what the profile keeps)
		Controls.bind(cfg, id, key) -> ok, why    one key onto one action (cfg is changed)
		Controls.conflicts(cfg) -> { [id] = { other ids } }   actions sharing a key
		Controls.actionsOf(cfg, key) -> { ids }
		Controls.keyOf(cfg, id) -> key name
		Controls.label(key) -> "SHIFT"   the short word on a key cap
		Controls.reset(cfg)              back to the defaults (keys and options)
]]

local Controls = {}

-- group: where it sits in the menu
Controls.ACTIONS = {
	{ id = "sprint", name = "Sprint", key = "LeftControl", group = "Moving", hint = "Run fast." },
	{ id = "dash", name = "Dash", key = "LeftShift", group = "Moving", hint = "A quick burst. A slide if you are sprinting. Works in the air from Hunter Level 10." },
	{ id = "dodge", name = "Dodge roll", key = "C", group = "Moving", hint = "Roll out of the way. Nothing can hit you for a moment." },
	{ id = "shiftlock", name = "Shift lock", key = "LeftAlt", group = "Moving", hint = "Lock the mouse. You face where the camera looks." },
	{ id = "block", name = "Block", key = "F", group = "Fighting", hint = "Hold to guard." },
	{ id = "lock", name = "Lock on", key = "Tab", group = "Fighting", hint = "Keep the camera on one enemy." },
	{ id = "potion", name = "Potion", key = "X", group = "Fighting", hint = "Drink one: some Health back, at once." },
	-- (no key of its own: a string was read as "L L R" and L opened this in the middle of a fight. It
	-- is in the city and fight menu; a player may still give it a key)
	{ id = "strings", name = "Weapon strings", key = "", group = "Menus", hint = "What your weapon's left and right clicks can do. Also in the city and fight menu." },
	{ id = "skillQ", name = "Skill 1", key = "Q", group = "Skills", slot = "Q" },
	{ id = "skillE", name = "Skill 2", key = "E", group = "Skills", slot = "E" },
	{ id = "skillR", name = "Skill 3", key = "R", group = "Skills", slot = "R" },
	{ id = "skillT", name = "Skill 4", key = "T", group = "Skills", slot = "T" },
	{ id = "skillG", name = "Ultimate", key = "G", group = "Skills", slot = "G" },
	{ id = "interact", name = "Interact", key = "E", group = "Menus", hint = "Pick up, open, talk. It may share a key with a skill." },
	{ id = "life", name = "My life", key = "N", group = "Menus", hint = "Out of the city and back to your life. (While you fly this key brakes.)" },
	{ id = "menu", name = "City and fight menu", key = "M", group = "Menus", hint = "Everything in one place. In a fight, a small one beside it." },
	{ id = "map", name = "Map", key = "P", group = "Menus" },
	{ id = "bag", name = "Bag and gear", key = "B", group = "Menus" },
	{ id = "loadout", name = "Skills menu", key = "K", group = "Menus" },
	{ id = "progress", name = "Hunter record", key = "J", group = "Menus" },
	{ id = "help", name = "Help: all keys", key = "F1", group = "Menus", hint = "Every key on one page. Beside somebody in trouble it helps them." },
	{ id = "upgrade", name = "Class upgrade", key = "U", group = "Menus" },
	-- (the owner: "make it easier to equip bikes etc like a keybind H": Hunter/Rides)
	{ id = "mount", name = "Mount / ride", key = "H", group = "Moving", hint = "Get on your best ride (a bike, a car), or off it again." },
	{ id = "fly", name = "Fly / own beast", key = "V", group = "Moving", hint = "A Mage takes off and lands. Every other class calls its own beast, or gets off it." },
	{ id = "form", name = "Awakened form", key = "Z", group = "Fighting", hint = "Turn into it when its bar is full. S rank and up." },
	{ id = "raise", name = "Raise the fallen", key = "Y", group = "Fighting", hint = "A Gravecaller: what you killed gets up and fights for you." },
	{ id = "host", name = "Call your monsters", key = "One", group = "Fighting", hint = "A Gravecaller: your lineup comes, or goes back into the ground. In Gates and in the city." },
	{ id = "barrow", name = "Your monsters", key = "Two", group = "Menus", hint = "A Gravecaller: the ones you keep, and who is in the lineup." },
	{ id = "heir", name = "The Authority", key = "Four", group = "Fighting", hint = "Only for whoever THE SYSTEM chose. Tap to use it, hold for the next one." },
	-- (admins only: server/Admin decides who. Nobody else sees them, and they clash with nothing)
	{ id = "mod", name = "Mod menu", key = "Backquote", group = "Menus", admin = true, hint = "Opens and closes it. F2 does too." },
	{ id = "modAgain", name = "Mod menu: do it again", key = "Equals", group = "Menus", admin = true, hint = "The last thing you did there, once more." },
}
-- set by client/App for an admin
Controls.adminShown = false
local function hidden(a: any): boolean
	return a.admin == true and not Controls.adminShown
end
Controls.hidden = hidden
Controls.GROUPS = { "Moving", "Fighting", "Skills", "Menus" }
local BY_ID = {}
for _, a in Controls.ACTIONS do
	BY_ID[a.id] = a
end
Controls.byId = BY_ID

-- the camera, the sprint and the screen (opts)
Controls.OPTIONS = {
	shiftLock = { default = true, kind = "bool", name = "Shift lock" },
	sprintMode = { default = "hold", kind = "choice", choices = { "hold", "toggle" }, name = "Sprint" },
	sensitivity = { default = 1, kind = "number", min = 0.2, max = 3, name = "Camera speed" },
	fovFx = { default = true, kind = "bool", name = "Speed zoom" },
	landShake = { default = true, kind = "bool", name = "Landing shake" },
	camLag = { default = true, kind = "bool", name = "Soft camera follow" },
	fightCam = { default = true, kind = "bool", name = "Cinematic fights" },
}
Controls.OPTION_ORDER = { "shiftLock", "sprintMode", "sensitivity", "fovFx", "landShake", "camLag", "fightCam" }

-- keys the game keeps for itself (moving, jumping, the Roblox menu, chat)
Controls.RESERVED = {
	W = "moving", A = "moving", S = "moving", D = "moving", Up = "moving", Down = "moving", Left = "moving", Right = "moving",
	Space = "jumping", Escape = "the Roblox menu", Slash = "chat", Unknown = "nothing",
	I = "the camera zoom", O = "the camera zoom",
}
-- every key that can be bound
local ALLOWED = {}
for c in string.gmatch("B C E F G H J K L M N P Q R T U V X Y Z", "%a") do
	ALLOWED[c] = true
end
for _, name in {
	"One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Zero",
	"LeftShift", "RightShift", "LeftControl", "RightControl", "LeftAlt", "RightAlt", "Tab", "CapsLock", "Backquote",
	"Comma", "Period", "Semicolon", "Quote", "LeftBracket", "RightBracket", "BackSlash", "Minus", "Equals",
	"F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "Insert", "Delete", "Home", "End", "PageUp", "PageDown",
	"KeypadZero", "KeypadOne", "KeypadTwo", "KeypadThree", "KeypadFour", "KeypadFive", "KeypadSix", "KeypadSeven", "KeypadEight", "KeypadNine",
} do
	ALLOWED[name] = true
end
Controls.ALLOWED = ALLOWED

-- (the interact key may sit on a skill's key: a prompt on screen takes the press, else the skill)
local function shareOk(a: string, b: string): boolean
	local sa, sb = BY_ID[a], BY_ID[b]
	return (a == "interact" and sb ~= nil and sb.slot ~= nil) or (b == "interact" and sa ~= nil and sa.slot ~= nil)
end
Controls.shareOk = shareOk

local LABELS = {
	LeftShift = "SHIFT", RightShift = "R SHIFT", LeftControl = "CTRL", RightControl = "R CTRL", LeftAlt = "ALT", RightAlt = "R ALT",
	Tab = "TAB", CapsLock = "CAPS", Backquote = "`", Comma = ",", Period = ".", Semicolon = ";", Quote = "'", LeftBracket = "[", RightBracket = "]",
	BackSlash = "\\", Minus = "-", Equals = "=", One = "1", Two = "2", Three = "3", Four = "4", Five = "5", Six = "6", Seven = "7", Eight = "8",
	Nine = "9", Zero = "0", Insert = "INS", Delete = "DEL", Home = "HOME", End = "END", PageUp = "PG UP", PageDown = "PG DN",
}
function Controls.label(key: string?): string
	if key == "" then
		return "NONE"
	elseif type(key) ~= "string" then
		return "?"
	end
	if LABELS[key] then
		return LABELS[key]
	end
	local pad = string.match(key, "^Keypad(%a+)$")
	if pad and LABELS[pad] then
		return "NUM " .. LABELS[pad]
	end
	return string.upper(key)
end

function Controls.defaults(): any
	local cfg = { keys = {}, opts = {} }
	for _, a in Controls.ACTIONS do
		cfg.keys[a.id] = a.key
	end
	for id, o in Controls.OPTIONS do
		cfg.opts[id] = o.default
	end
	return cfg
end

local function cleanOption(id: string, v: any): any
	local o = Controls.OPTIONS[id]
	if o.kind == "bool" then
		return if type(v) == "boolean" then v else o.default
	elseif o.kind == "choice" then
		return if type(v) == "string" and table.find(o.choices, v) then v else o.default
	end
	if type(v) ~= "number" or v ~= v then
		return o.default
	end
	return math.clamp(math.floor(v * 20 + 0.5) / 20, o.min, o.max)
end

-- anything a client sent (or the profile kept), made safe and whole
function Controls.sanitize(raw: any): any
	local cfg = Controls.defaults()
	if type(raw) ~= "table" then
		return cfg
	end
	if type(raw.keys) == "table" then
		for _, a in Controls.ACTIONS do
			local k = raw.keys[a.id]
			if type(k) == "string" and ALLOWED[k] and not Controls.RESERVED[k] then
				cfg.keys[a.id] = k
			end
		end
	end
	-- (keys saved before the Mount key: Help sat on H, which is the ride's now. Help moves to
	-- its new default unless the player has put something else there)
	if type(raw.keys) == "table" and raw.keys.mount == nil and cfg.keys.help == cfg.keys.mount then
		cfg.keys.help = BY_ID.help.key
	end
	if type(raw.opts) == "table" then
		for id in Controls.OPTIONS do
			if raw.opts[id] ~= nil then
				cfg.opts[id] = cleanOption(id, raw.opts[id])
			end
		end
	end
	return cfg
end

-- only what isn't the default
function Controls.diff(cfg: any): any
	local out = { keys = {}, opts = {} }
	local clean = Controls.sanitize(cfg)
	for _, a in Controls.ACTIONS do
		if clean.keys[a.id] ~= a.key then
			out.keys[a.id] = clean.keys[a.id]
		end
	end
	for id, o in Controls.OPTIONS do
		if clean.opts[id] ~= o.default then
			out.opts[id] = clean.opts[id]
		end
	end
	return out
end

function Controls.keyOf(cfg: any, id: string): string
	local a = BY_ID[id]
	return (cfg and cfg.keys and cfg.keys[id]) or (a and a.key) or ""
end

function Controls.actionsOf(cfg: any, key: string): { string }
	local out = {}
	for _, a in Controls.ACTIONS do
		if Controls.keyOf(cfg, a.id) == key then
			table.insert(out, a.id)
		end
	end
	return out
end

-- one key onto one action. false and a plain reason when the key can't be used.
function Controls.bind(cfg: any, id: string, key: string): (boolean, string?)
	if not BY_ID[id] then
		return false, "There is no such control."
	end
	if Controls.RESERVED[key] then
		return false, string.format("%s is kept for %s.", Controls.label(key), Controls.RESERVED[key])
	end
	if not ALLOWED[key] then
		return false, "That key can't be used."
	end
	cfg.keys[id] = key
	return true, nil
end
function Controls.setOption(cfg: any, id: string, value: any): boolean
	if not Controls.OPTIONS[id] then
		return false
	end
	cfg.opts[id] = cleanOption(id, value)
	return true
end

-- actions sharing a key: { [id] = { the others } } (the interact key on a skill's key is fine)
function Controls.conflicts(cfg: any): { [string]: { string } }
	local byKey: { [string]: { string } } = {}
	for _, a in Controls.ACTIONS do
		if hidden(a) then
			continue
		end
		local k = Controls.keyOf(cfg, a.id)
		if k == "" then
			continue
		end
		byKey[k] = byKey[k] or {}
		table.insert(byKey[k], a.id)
	end
	local out = {}
	for _, ids in byKey do
		if #ids > 1 then
			for _, id in ids do
				for _, other in ids do
					if other ~= id and not shareOk(id, other) then
						out[id] = out[id] or {}
						table.insert(out[id], other)
					end
				end
			end
		end
	end
	return out
end
-- a line for the menu: "Also on Dash."
function Controls.conflictText(cfg: any, id: string): string?
	local c = Controls.conflicts(cfg)[id]
	if not c then
		return nil
	end
	local names = {}
	for _, other in c do
		table.insert(names, BY_ID[other].name)
	end
	return "Also on " .. table.concat(names, ", ") .. "."
end

function Controls.reset(cfg: any): any
	local d = Controls.defaults()
	cfg.keys, cfg.opts = d.keys, d.opts
	return cfg
end

return Controls
