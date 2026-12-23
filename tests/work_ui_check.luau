--[[
	THE HUNTER-WORK BOARDS ON SCREEN (client/WorkBoards): fed the server's own views.
		lune run tests/work_ui_check
	The panel's five tabs draw from what the server sends (jobs, the Big Hunt, travel, friends,
	crystals), buttons call the server, and the cards (Red Gate rules, an arc's call and end)
	come up.
]]
local Rig = require("./work_rig")

Rig.run("work_ui_check", { hunters = { { "Hana", 501, 3, "fighter" } } }, function(t)
	local check, S = t.check, t.S
	local hana = t.who[1]
	t.walk(hana)
	local ok, WB = pcall(t.h.require, t.h.clientRoot.WorkBoards)
	check(ok and type(WB) == "table", "client/WorkBoards loads", if ok then nil else WB)
	if not ok then
		return
	end
	local calls = {}
	local function call(action, payload)
		table.insert(calls, action)
		return hana.call(action, payload)
	end
	local function texts(): string
		local out = {}
		for _, d in t.h.realPlayerGui:GetDescendants() do
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then
				local shown, p = true, d
				while p and p ~= t.h.realPlayerGui do
					if p:IsA("GuiObject") and not p.Visible then
						shown = false
					end
					if p:IsA("ScreenGui") and p.Name ~= "WorkBoardsGui" then
						shown = false
					end
					p = p.Parent
				end
				if shown then
					table.insert(out, d.Text)
				end
			end
		end
		return table.concat(out, "\n")
	end
	local function has(needle: string): boolean
		return string.find(texts(), needle, 1, true) ~= nil
	end
	local function press(text: string): boolean
		for _, d in t.h.realPlayerGui:GetDescendants() do
			if d:IsA("TextButton") and d.Text == text and d:FindFirstAncestor("WorkBoardsGui") then
				local w = t.h.wrap(d)
				local sig = t.h.signalsOf[w] and t.h.signalsOf[w].Activated
				if sig then
					sig:Fire()
					return true
				end
			end
		end
		return false
	end

	print("1. the missions board")
	local okOn, err = pcall(WB.on, { workBoard = S.HunterLive.work.view(hana.p), open = true }, call)
	check(okOn, "the board opens from the server's message", err)
	check(has("Bounty") or has("Gate inspection") or has("Collection crew"), "jobs are listed")
	check(has("Field Licence") and has("Brightcup Tea") and has("HIRE A HUNTER"), "exams, sponsors and the Hunter for hire are there")
	check(press("TAKE"), "TAKE is a button")
	t.wait(0.5)
	check(table.find(calls, "hwWork") ~= nil and t.W.state(hana.life).active ~= nil, "pressing it takes the job on the server")
	pcall(WB.on, { work = S.HunterLive.work.progressView(hana.p) }, call)
	check(has(string.upper(t.W.state(hana.life).active.name)), "the job tracker shows it")

	print("2. the Big Hunt")
	local H = S.HunterLive.hunts
	H.post({ rank = 3, signup = 60 })
	pcall(WB.on, { bigHunt = H.view(hana.p), open = true }, call)
	check(has("THE BIG HUNT") and has("SIGN UP"), "the hunt board shows the hunt and a SIGN UP button")
	check(press("SIGN UP"), "SIGN UP is pressed")
	t.wait(0.5)
	check(H.hunt.signed[hana.p] == true and has("LEAVE"), "she's signed up, and the board says so")
	local okEnd = pcall(WB.on, { bigHuntEnd = { outcome = "won", ranking = { { place = 1, name = "Hana", pts = 12 }, { place = 2, name = "Lantern Squad", pts = 9, squad = true } }, loot = "a B-rank weapon" } }, call)
	check(okEnd and has("THE BIG HUNT IS OVER") and has("Lantern Squad"), "the end card shows the ranking, squads and all")

	print("3. travel and friends")
	pcall(WB.on, { worldTravel = S.HunterLive.travel.list(hana.p), open = true }, call)
	check(has("YOU ARE IN SEOUL") and has("Tokyo") and has("GO") and has("SOON"), "the travel desk lists cities: GO, or not open yet")
	local okF = pcall(WB.show, "FRIENDS", true)
	t.wait(0.5)
	check(okF and has("WHERE ARE MY FRIENDS"), "the friends tab opens")
	local okC = pcall(WB.show, "CRYSTALS", false)
	check(okC and has("MANA CRYSTALS") and has("Walk over one"), "the crystals tab says what they are and where to use them")

	print("4. the cards")
	local okR = pcall(WB.on, { redGate = { title = "RED GATE", rules = t.W.RED.rules, hoard = "The Red Hoard" } }, call)
	check(okR and has("No way out until the boss falls"), "the Red Gate's rules card")
	local okA = pcall(WB.on, { arcCall = { arc = "saltwind", title = "SALTWIND ISLAND", line = "The relief boats are leaving for Saltwind Island.", how = "Take the boat from the ferry harbour or a travel desk." } }, call)
	check(okA and has("SALTWIND ISLAND") and has("travel desk"), "an arc's call card")
	local okE = pcall(WB.on, { arcEnd = { arc = "invasion", title = "THE OLD CROWNS", outcome = "won", held = 2, of = 3, saved = 4, ranking = { { place = 1, name = "Hana", pts = 20 } } } }, call)
	check(okE and has("2 of 3 districts held"), "an arc's end card")
	check(pcall(WB.on, { cityMark = { text = "HERE FELL\nTHE COLOSSUS", district = "Downtown", wrecks = 2, won = true } }, call), "a city marker's alert")
end)
