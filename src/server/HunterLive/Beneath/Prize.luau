--[[
	WHAT IT LEAVES (docs/DUNGEON_BENEATH.md; Games/BitLeveling/BeneathGate has the names and numbers). Installed by
	HunterLive/Upgrades beside the Measure's. When THE SYSTEM's Gate is won, for each Hunter who was in it to the end:
		their class's weapon (a star more each time), its broken ring the first time, shards of its core, a title
		and ONE ROLL for the Authority (HunterLive/Authority: one in ten thousand, decided there and nowhere else).
	Whoever wins that sees its film, and only they do.

		P.gateEnd(inst, outcome)
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Prize = {}
Prize.FILM = { name = "inherit", secs = 26 } -- (client/Films/Inherit; the Gate stays open at least as long)

function Prize.install(L: any): any
	local S, sim = L.S, L.sim
	local shared = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim"))
	local Gate = require(shared:WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("BeneathGate")) :: any
	local Weapons = require(shared:WaitForChild("Hunter"):WaitForChild("Weapons")) :: any
	local Forge = require(shared:WaitForChild("Hunter"):WaitForChild("Forge")) :: any
	local Words = require(shared:WaitForChild("Beneath"):WaitForChild("Words")) :: any
	local Authority = require(script.Parent.Parent:WaitForChild("Authority")) :: any
	local P: any = { Authority = Authority }

	local function say(player: Player, line: string, tone: string?)
		pcall(function()
			L.event:FireClient(player, { fx = "story", who = "", tone = tone or "good", line = line })
		end)
	end
	local function starsOf(life: any, id: string): number
		return if L.stars then L.stars(life, id) else 0
	end
	local function add(life: any, gear: string): string?
		local def = sim.pack.gear and sim.pack.gear[gear]
		if not def then
			return nil
		end
		-- (something worn: on at once if its place is free, else in the wardrobe. Never sold to a broker for want of room)
		local wear = sim.pack.wearables
		if wear and wear.isWearable(gear) then
			local w = wear.Wearables.find(gear)
			life.gear, life.wardrobe = life.gear or {}, life.wardrobe or {}
			if life.gear[w.slot] == nil then
				wear.give(sim, life, gear, nil)
			else
				table.insert(life.wardrobe, gear)
			end
			return def.name
		end
		life.stash = life.stash or {}
		table.insert(life.stash, gear)
		return def.name
	end
	local function has(life: any, id: string): boolean
		for _, bag in { life.stash or {}, life.wardrobe or {}, life.gear or {} } do
			for _, x in bag do
				if x == id then
					return true
				end
			end
		end
		return false
	end

	-- one Hunter's things. -> what they are called
	function P.give(life: any): { string }
		local out = {}
		local class = L.classOf and L.classOf(life) or "fighter"
		local id = Gate.ARM[class] or Gate.ARM.fighter
		local had = starsOf(life, id)
		if had == 0 then
			life.flags.armFinished = true
			table.insert(out, add(life, Forge.finished(id, Gate.STARS, false)))
		elseif had < Gate.BEST then
			-- (a star more on the one they have, wherever it is, with all that is on it: nobody can sell a second one)
			for _, x in { life.gear and life.gear.weapon or false, table.unpack(life.stash or {}) } do
				local base, stars, shiny, list = Weapons.parse(x or nil)
				if base == id and stars == had then
					local new = Weapons.gearId(id, had + 1, shiny, list)
					if Forge.replace(life, x, new) then
						local def = sim.pack.gear and sim.pack.gear[new]
						table.insert(out, def and def.name)
						break
					end
				end
			end
		end
		if not has(life, Gate.RING) then
			table.insert(out, add(life, Gate.RING))
		end
		local n = if life.flags[Gate.PRIZE.title] then Gate.SHARDS.again else Gate.SHARDS.first
		local m = Forge.mats(life)
		m.admin = (m.admin or 0) + n
		table.insert(out, n .. " Admin Core Shards")
		return out
	end

	function P.gateEnd(inst: any, outcome: string)
		local def = inst.storyDef
		if not def or not def.beneath or outcome ~= "won" or inst.beneathPaid then
			return
		end
		inst.beneathPaid = true
		for player, st in table.clone(inst.players or {}) do
			local session = S.sessions[player]
			local life = session and L.lifeOf(session)
			if life and life.flags and st ~= "fled" then
				local first = not life.flags[Gate.PRIZE.title]
				local got = P.give(life)
				life.flags[Gate.PRIZE.wins] = (tonumber(life.flags[Gate.PRIZE.wins]) or 0) + 1
				life.flags[Gate.PRIZE.title] = true
				pcall(function()
					local gw = S.Engine.HunterWorld.state(life)
					gw.beneath = if type(gw.beneath) == "table" then gw.beneath else {}
					gw.beneath.won = (tonumber(gw.beneath.won) or 0) + 1
				end)
				say(player, "In what was left of it: " .. table.concat(got, ", ") .. "." .. (if first then ' And a title nobody gave you: "' .. Words.PLAYER_TITLE .. '".' else ""))
				-- (the one roll. Said to nobody when it is a no)
				local ok, heir = pcall(Authority.roll, player, session, inst)
				if not ok then
					warn("[Beneath] the roll: " .. tostring(heir))
				elseif heir == true then
					inst.openFor = Prize.FILM.secs
					L.event:FireClient(player, { fx = "beneath", cue = "film", name = Prize.FILM.name, long = Prize.FILM.secs })
				end
				local report = sim.newReport and sim.newReport() or { entries = {} }
				pcall(function()
					sim:applyResult(life, {
						log = if first then "You went down where no map goes, and something that was never meant to fall fell. Nobody believes you. You have a piece of it at home." else "You went down there again. It had put itself back together. You took it apart again.",
					}, report, {})
				end)
				pcall(function()
					S.pushTo(player, S.lifeResponse(session, report))
				end)
			end
		end
	end
	return P
end

return Prize
