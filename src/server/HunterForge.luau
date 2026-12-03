--[[
	THE FORGE (BitLeveling, v0.20): forge a weapon's stars, enchant it, raise or take off its
	enchants. Every step is DETERMINISTIC: the cost (Hunter/Forge) is shown before, and paying it
	is the result. Money and materials (mana crystals, monster cores) are checked and taken here,
	on the server; the client only asks.

	Handlers (Request remote), each answers { ok, forge = <the screen>, toast | error }:
		fgOpen     {}                              the screen
		fgForge    { gear }                        ★ +1
		fgEnchant  { gear, key }                   an enchant at level I in a free slot
		fgRaise    { gear, enchant }               an enchant +1 level
		fgRemove   { gear, enchant }               an enchant off
	A step on the weapon in hand changes the walking Hunter's weapon look at once (its enchant
	glow; a new star shows the next time they spawn).

	THE FORGE IN THE CITY: HunterForge.openFor(player) tells that player's client to open the
	Forge screen (a ProximityPrompt at a forge station calls it; the main session wires one).
]]

local HunterForge = {}

function HunterForge.install(S)
	local Content = S.Content
	if not Content.hunterWorld then
		return
	end
	local sim = S.sim
	local HW = S.Engine.HunterWorld
	local Forge = HW.forge and HW.forge()
	local Weapons = HW.weapons()
	if not Forge or not Weapons then
		return
	end
	local okModels, WeaponModels = pcall(function()
		local shared = game:GetService("ReplicatedStorage"):FindFirstChild("LifeSim")
		local hunter = shared and shared:FindFirstChild("Hunter")
		return require((hunter :: any):FindFirstChild("WeaponModels"))
	end)

	local function lifeOf(session: any): any
		local life = session and session.profile.Data.life
		return if life and life.alive then life else nil
	end
	local function answer(life: any, extra: any?): any
		local out = { ok = true, forge = if life then Forge.view(life) else { weapons = {}, money = 0, crystals = 0, cores = { 0, 0, 0, 0, 0, 0 }, catalog = Forge.catalog() } }
		for k, v in extra or {} do
			out[k] = v
		end
		return out
	end
	-- the walking Hunter's weapon shows its enchants straight away
	local function restyle(player: Player, life: any)
		local ch = player.Character
		if not okModels or not ch or not life.gear or type(life.gear.weapon) ~= "string" then
			return
		end
		local base, _, _, list = Weapons.parse(life.gear.weapon)
		if base and ch:GetAttribute("WeaponBase") == base then
			pcall(WeaponModels.enchant, ch, list)
		end
	end
	-- one step: check the life, run it, log it, show the life and the Forge again
	local function step(player: Player, session: any, run: (any) -> (string?, string?), what: (string) -> string): any
		local life = lifeOf(session)
		if not life then
			return { ok = false, error = "You need a living life to use the Forge." }
		end
		if life.pending or life.run then
			return { ok = false, error = "Not now: finish what's in front of you first.", forge = Forge.view(life) }
		end
		local before = life.money
		local new, why = run(life)
		if not new then
			return { ok = false, error = why or "The Forge can't do that.", forge = Forge.view(life) }
		end
		local report = sim.newReport()
		local text = what(new)
		sim:push(life, report, { kind = "log", text = text, deltas = { money = life.money - before } })
		restyle(player, life)
		-- (the life screen behind the Forge keeps up: its money, its log)
		S.pushTo(player, S.lifeResponse(session, report))
		return { ok = true, forge = Forge.view(life), toast = text, gear = new }
	end
	local function nameOf(gearId: string): string
		local def = Content.gear[gearId]
		return (def and def.name) or gearId
	end

	local handlers = S.handlers
	function handlers.fgOpen(_player, session)
		return answer(lifeOf(session))
	end
	function handlers.fgForge(player, session, payload)
		local gear = type(payload) == "table" and payload.gear
		return step(player, session, function(life)
			return Forge.upgrade(life, gear)
		end, function(new)
			return "The Forge raised it to " .. nameOf(new) .. "."
		end)
	end
	function handlers.fgEnchant(player, session, payload)
		local gear = type(payload) == "table" and payload.gear
		local key = type(payload) == "table" and payload.key
		return step(player, session, function(life)
			return Forge.addEnchant(life, gear, key)
		end, function(new)
			return "Enchanted: " .. nameOf(new) .. "."
		end)
	end
	function handlers.fgRaise(player, session, payload)
		local gear = type(payload) == "table" and payload.gear
		local id = type(payload) == "table" and payload.enchant
		return step(player, session, function(life)
			return Forge.raise(life, gear, id)
		end, function(new)
			return "The enchant grew stronger: " .. nameOf(new) .. "."
		end)
	end
	function handlers.fgRemove(player, session, payload)
		local gear = type(payload) == "table" and payload.gear
		local id = type(payload) == "table" and payload.enchant
		return step(player, session, function(life)
			return Forge.removeEnchant(life, gear, id)
		end, function(new)
			return "The enchant is gone: " .. nameOf(new) .. "."
		end)
	end

	-- a forge station in the city opens the screen for whoever uses it
	function HunterForge.openFor(player: Player)
		local session = S.sessions[player]
		if not session then
			return
		end
		S.pushTo(player, { openForge = true, forge = answer(lifeOf(session)).forge })
	end
	S.HunterForge = HunterForge
end

return HunterForge
