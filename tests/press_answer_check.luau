--[[
	A PRESS IS NEVER MET WITH NOTHING (client/HunterLive, client/AttackBuffer, client/Dash, on the
	real client in the walked city): play-test, "combat feels messy".
		lune run tests/press_answer_check
	  - a move pressed a moment before it is ready goes off the instant it is
	  - pressed long before, or without the mana, its button shakes and nothing is sent
	  - a dodge pressed too soon after the last is kept; with none left its button shakes
]]
local process = require("@lune/process")
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"
local h = Rig.boot("pc1366", { pack = "BitLeveling" })
local fails, finished = 0, false
local sent: { any } = {}
local function check(ok: any, what: string, detail: any?)
	if not ok then
		fails += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end
local function count(what: string): number
	local n = 0
	for _, s in sent do
		if s.what == what then
			n += 1
		end
	end
	return n
end

Rig.run(h, function()
	local okAll, why = pcall(function()
	for _, s in States.list do
		if not States.forPack(s, "BitLeveling") then
			continue
		end
		pcall(h.dismissDaily)
		pcall(s.run, h)
		h.wait(s.settle or 0.6)
		if s.name == "hud" then
			break
		end
	end
	h.waitFor(function()
		return h.state.life ~= nil and h.state.life.alive
	end, 30, "no life after the birth")
	h.wait(2)
	pcall(h.dismissDaily)
	h.admin({ op = "stat", stat = "age", value = 24 })
	h.admin({ op = "rank", rank = 2 })
	h.clearPending()
	h.closeSheets()
	local S = h.S
	local me = nil
	for p in S.sessions do
		me = p
	end
	local V3, CF = h.roblox.Vector3, h.roblox.CFrame
	local Map = h.require(h.serverRoot.HunterLive.Map)
	h.roblox.implementMethod("RemoteEvent", "FireServer", function(_, what, data)
		table.insert(sent, { what = what, data = data })
	end)
	local HL = h.require(h.clientRoot.HunterLive)
	h.vtask.spawn(function()
		local ok, err = pcall(HL.start)
		check(ok, "client/HunterLive starts", err)
	end)
	h.vtask.spawn(function()
		pcall(h.require(h.clientRoot.Movement).start)
	end)
	h.wait(1.5)
	h.waitFor(function()
		return HL.hud ~= nil and HL.useAbility ~= nil
	end, 20, "no combat HUD")
	h.actions.walkCity()
	h.waitFor(function()
		return HL.walking == true and me.Character ~= nil
	end, 20, "not walking")
	h.wait(1)
	local ch = me.Character
	local Ab = h.require(h.sharedRoot.Hunter.Abilities)
	local id = nil
	for k, a in Ab.byId or Ab.LIST or {} do
		if type(a) == "table" and a.mana and a.mana > 0 and a.class then
			id = a.id or k
			break
		end
	end
	local cls = string.lower(tostring(Ab.byId and Ab.byId[id] and Ab.byId[id].class or "fighter"))
	ch:SetAttribute("Class", cls)
	ch:SetAttribute("Rank", 3)
	local hud = HL.hud
	h.service("UserInputService").MouseEnabled = false -- (the aim: the rig has no ray through a mouse)
	local function bar(d: any)
		HL.onBar(d)
	end
	bar({ bar = { slots = { Q = id, E = id }, class = cls, rank = 3 }, mana = { cur = 500, max = 500, regen = 0 } })
	h.wait(0.2)
	table.clear(sent)
	-- (and is seen and heard in the frame of the press: no wait here on purpose)
	local FX, Sfx = h.require(h.clientRoot.CombatFx), h.require(h.clientRoot.AbilitySfx)
	local lit, heard, glow, press = 0, 0, FX.glowAt, Sfx.press
	FX.glowAt = function(...)
		lit += 1
		return glow(...)
	end
	Sfx.press = function(...)
		heard += 1
		return press(...)
	end
	HL.useAbility("Q")
	check(lit > 0 and heard == 1, "a move lights and sounds in the frame it is pressed", lit .. " " .. heard)
	FX.glowAt, Sfx.press = glow, press
	h.wait(0.1)
	check(count("skill") == 1, "a move that is ready goes off at once", count("skill"))
	h.wait(1)
	-- (a frame that falls in the last thousandth of a blow: the blow's own clock stands still till the next one)
	do
		local PA = h.require(h.clientRoot.PlayerAnim)
		local phase, asked, still = PA.phase, 0, true
		PA.phase = function()
			asked += 1
			if still and asked < 400 then
				return "strike", 0.0005
			end
			return nil, 0
		end
		bar({ cooldown = { slot = "Q", left = 0 } })
		table.clear(sent)
		HL.useAbility("Q")
		local n, now = asked, count("skill")
		still = false
		h.wait(0.1)
		check(n <= 2 and now == 0 and count("skill") == 1, "pressed in the last breath of a blow it goes off one frame later, and never calls itself", n .. " " .. now .. " " .. count("skill"))
		PA.phase = phase
		h.wait(1)
	end
	bar({ cooldown = { slot = "Q", left = 0.3 } })
	table.clear(sent)
	HL.useAbility("Q")
	h.wait(0.1)
	local early = count("skill")
	h.wait(0.6)
	check(early == 0 and count("skill") == 1, "pressed a moment too soon it goes off when it is ready, once", early .. " " .. count("skill"))
	bar({ cooldown = { slot = "Q", left = 5 } })
	table.clear(sent)
	HL.useAbility("Q")
	local shook = hud.shaking and hud.shaking.Q
	h.wait(0.7)
	check(shook and count("skill") == 0, "pressed long before, its button shakes and nothing is sent", tostring(shook) .. " " .. count("skill"))
	check(not hud.shaking.Q and hud.slotUi.Q.button.Rotation == 0, "and stands straight again")
	bar({ mana = { cur = 0, max = 500, regen = 0 } })
	HL.useAbility("E")
	check(hud.shaking.E and count("skill") == 0, "without the mana, too")
	h.wait(0.5)
	-- the dodge
	ch:SetAttribute("DodgeMax", 2)
	ch:SetAttribute("Dodges", 2)
	h.wait(3)
	table.clear(sent)
	hud:act("dodge")
	h.wait(0.12)
	hud:act("dodge")
	local first = count("dodge")
	h.wait(0.6)
	check(first == 1 and count("dodge") == 2, "a dodge pressed on the heels of another is kept, and goes", first .. " " .. count("dodge"))
	hud:act("dodge")
	check(hud.shaking.dodge and count("dodge") == 2, "with none left its button shakes", count("dodge"))
	finished = true
	end)
	check(okAll, "it ran", why)
end, nil, 400)
check(finished, "the check ran to its end")
if fails > 0 then
	print("\npress_answer_check: " .. fails .. " FAILED")
	process.exit(1)
end
print("\npress_answer_check: every press is answered")
