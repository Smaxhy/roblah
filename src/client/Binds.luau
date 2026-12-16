--[[
	THIS PLAYER'S CONTROLS, ON THE CLIENT (BitLeveling). One copy of the player's keys and camera
	options (Hunter/Controls holds the rules and the defaults), read by everything that listens
	for a key (client/CombatInput, client/Movement, client/HunterLive's prompts, the HUD's key
	caps) and changed by the Controls part of the Settings menu.

		Binds.apply(raw)              the profile's saved controls (client/App, when settings load)
		Binds.cfg() -> cfg            { keys, opts }, whole
		Binds.keyName(id) -> "LeftShift"      Binds.label(id) -> "SHIFT"
		Binds.keyCode(id) -> Enum.KeyCode?
		Binds.actions(keyName) -> { ids }     every action on that key
		Binds.isKey(id, input) -> boolean     an InputObject is that action's key
		Binds.opt(id) -> value
		Binds.bind(id, keyName) -> ok, why    Binds.setOption(id, value)    Binds.reset()
		Binds.conflictText(id) -> string?
		Binds.diff() -> table         what to save (only what isn't the default)
		Binds.onChange(fn)            called after every change (and after apply)
		Binds.use(Controls)           tests hand the rules over
]]

local Binds = {}

local Controls: any = nil
function Binds.use(mod: any)
	Controls = mod
end
local function rules(): any
	if not Controls then
		local RS = game:GetService("ReplicatedStorage")
		Controls = require(RS:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Controls"))
	end
	return Controls
end
Binds.rules = rules

local cfg: any = nil
local byKey: { [string]: { string } } = {}
local listeners: { (any) -> () } = {}

local function reindex()
	table.clear(byKey)
	local C = rules()
	for _, a in C.ACTIONS do
		local k = C.keyOf(cfg, a.id)
		byKey[k] = byKey[k] or {}
		table.insert(byKey[k], a.id)
	end
end
local function changed()
	reindex()
	for _, fn in listeners do
		pcall(fn, cfg)
	end
end
local function whole(): any
	if not cfg then
		cfg = rules().defaults()
		reindex()
	end
	return cfg
end

function Binds.cfg(): any
	return whole()
end
function Binds.apply(raw: any)
	cfg = rules().sanitize(raw)
	changed()
end
function Binds.keyName(id: string): string
	return rules().keyOf(whole(), id)
end
function Binds.label(id: string): string
	return rules().label(Binds.keyName(id))
end
function Binds.keyCode(id: string): any
	local ok, code = pcall(function()
		return (Enum.KeyCode :: any)[Binds.keyName(id)]
	end)
	return if ok then code else nil
end
local NONE = {}
function Binds.actions(keyName: string): { string }
	whole()
	return byKey[keyName] or NONE
end
function Binds.isKey(id: string, input: any): boolean
	local code = input and input.KeyCode
	return typeof(code) == "EnumItem" and code.Name == Binds.keyName(id)
end
function Binds.opt(id: string): any
	local v = whole().opts[id]
	if v == nil then
		local o = rules().OPTIONS[id]
		return o and o.default
	end
	return v
end
function Binds.bind(id: string, keyName: string): (boolean, string?)
	local ok, why = rules().bind(whole(), id, keyName)
	if ok then
		changed()
	end
	return ok, why
end
function Binds.setOption(id: string, value: any)
	if rules().setOption(whole(), id, value) then
		changed()
	end
end
function Binds.reset()
	rules().reset(whole())
	changed()
end
function Binds.conflictText(id: string): string?
	return rules().conflictText(whole(), id)
end
function Binds.conflicts(): any
	return rules().conflicts(whole())
end
function Binds.diff(): any
	return rules().diff(whole())
end
function Binds.onChange(fn: (any) -> ())
	table.insert(listeners, fn)
end

return Binds
