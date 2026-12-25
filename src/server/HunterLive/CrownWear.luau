--[[
	A MONARCH'S OUTFIT GOES ON BY ITSELF (server/HunterLive/Upgrades installs this): the moment a Hunter is
	crowned, spawns, comes back to a life, walks into a Gate or changes crowns, the body wears that crown's
	outfit (Hunter/CrownSets). It is put OVER the life's own look, which is never touched: taking the
	crown off gives back exactly what they wore.

	The choice is the life's (flags.ownClothes: "wear my own clothes"), and so is what the life's
	screens draw (flags.crownWorn, read by Engine/Sim appearance), set here and nowhere else.

		W.held(session) -> the crown held now, or nil      W.worn(session) -> the one worn, or nil
		W.sync(player, session)      the body, the flag and what's owned made to match (cheap when they do)
		handler hwCrownWear { on = bool } -> { ok, toast, worn, held }
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

return function(L: any, U: any): any
	local W: any = {}
	local hunter = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
	local Looks = require(hunter:WaitForChild("Looks")) :: any
	local R6Rig = require(hunter:WaitForChild("R6Rig")) :: any
	local S = L.S

	function W.held(session: any): string?
		if U.tierOf(session) ~= 3 then
			return nil
		end
		local id = U.crowns.path(session) or U.subOf(session)
		return if Looks.crownSet(id) then id else nil
	end
	function W.worn(session: any): string?
		local life = L.lifeOf(session)
		local f = life and life.flags
		if type(f) ~= "table" or f.ownClothes then
			return nil
		end
		return W.held(session)
	end

	function W.sync(player: Player, session: any)
		local life = L.lifeOf(session)
		if not life or type(life.flags) ~= "table" then
			return
		end
		local held, worn = W.held(session), W.worn(session)
		if life.flags.crownHeld ~= held then
			life.flags.crownHeld = held
			if held and L.unlocks then
				pcall(L.unlocks, session) -- (its outfit is theirs now, for good)
			end
		end
		if life.flags.crownWorn ~= worn then
			life.flags.crownWorn = worn
			if S.pushTo then
				pcall(S.pushTo, player, { crownWorn = worn or false }) -- (the life's screens draw it too)
			end
		end
		local ch = player.Character
		if not ch or not ch:GetAttribute("HunterLive") or ch:GetAttribute("CrownSet") == worn or not L.figureOf then
			return
		end
		local look, o = L.figureOf(session)
		local ok, err = pcall(R6Rig.redress, ch, look, o)
		if not ok then
			-- (tried once for each crown, then left as it is: never every two seconds)
			ch:SetAttribute("CrownSet", worn)
			warn("[BitLeveling] a crown's outfit couldn't be put on: " .. tostring(err))
		elseif L.dressed then
			pcall(L.dressed, player, ch)
		end
	end

	-- (whatever sets the character's upgrade attributes sees to the clothes too: a spawn, a crowning,
	-- a change of crowns, and the look every two seconds)
	local attrs = U.move_attrs
	function U.move_attrs(player: Player, session: any)
		attrs(player, session)
		W.sync(player, session)
	end
	-- (the upgrade page says which it is)
	local view = U.view
	function U.view(session: any): any
		local out = view(session)
		local held = W.held(session)
		if held then
			out.crownOutfit = { id = held, name = Looks.crownSet(held).name, on = W.worn(session) ~= nil }
		end
		return out
	end

	function S.handlers.hwCrownWear(player: Player, session: any, payload: any): any
		local life = L.lifeOf(session)
		local held = W.held(session)
		if not life or not held then
			return { ok = false, error = "You need a Monarch's crown first." }
		end
		life.flags.ownClothes = if type(payload) == "table" and payload.on == false then true else nil
		W.sync(player, session)
		pcall(function()
			S.saveSoon(player)
		end)
		local worn = W.worn(session)
		local name = Looks.crownSet(held).name
		return { ok = true, worn = worn, held = held, ladder = U.view(session),
			toast = if worn then "You wear the " .. name .. "'s outfit." else "You wear your own clothes. Your crown keeps its moves." }
	end

	-- (a life opened again: its screens show the crown from the first one)
	table.insert(S.helloHooks or {}, function(_player: Player, session: any)
		local life = L.lifeOf(session)
		if life and type(life.flags) == "table" then
			life.flags.crownHeld, life.flags.crownWorn = W.held(session), W.worn(session)
		end
	end)
	return W
end
