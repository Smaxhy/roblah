--[[
	THE HUNTER-WORK BOARDS ON SCREEN (client/WorkBoards): fed the server's own views.
		lune run tests/work_ui_check
	The window's five tabs draw from what the server sends (jobs, the Big Hunt, travel, friends,
	crystals), buttons call the server, the cards (Red Gate rules, an arc's call and end) come up,
	and a "no" from the server is told with TRY AGAIN: it read as "Loading" or "nobody" for good.
	(The window is UI/Kit's own since December 27: words in normal letters, so the words looked for are too.)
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
	check(has("Field License") and has("Brightcup Tea") and has("Hire a Hunter"), "exams, sponsors and the Hunter for hire are there")
	check(press("Take it"), "a job can be taken")
	t.wait(0.5)
	check(table.find(calls, "hwWork") ~= nil and t.W.state(hana.life).active ~= nil, "pressing it takes the job on the server")
	pcall(WB.on, { work = S.HunterLive.work.progressView(hana.p) }, call)
	check(has(string.upper(t.W.state(hana.life).active.name)), "the job tracker shows it")

	print("2. the Big Hunt")
	local H = S.HunterLive.hunts
	H.post({ rank = 3, signup = 60 })
	pcall(WB.on, { bigHunt = H.view(hana.p), open = true }, call)
	check(has("The Big Hunt") and has("Sign up"), "the hunt board shows the hunt and a button to sign up")
	check(press("Sign up"), "Sign up is pressed")
	t.wait(0.5)
	check(H.hunt.signed[hana.p] == true and has("Leave"), "she's signed up, and the board says so")
	local okEnd = pcall(WB.on, { bigHuntEnd = { outcome = "won", ranking = { { place = 1, name = "Hana", pts = 12 }, { place = 2, name = "Lantern Squad", pts = 9, squad = true } }, loot = "a B-rank weapon" } }, call)
	check(okEnd and has("The Big Hunt is over") and has("Lantern Squad"), "the end card shows the ranking, squads and all")

	print("3. travel and friends")
	pcall(WB.on, { worldTravel = S.HunterLive.travel.list(hana.p), open = true }, call)
	check(has("You are in Seoul") and has("Tokyo") and has("Go") and has("Not open yet"), "the travel desk lists cities: Go, or not open yet")
	local okF = pcall(WB.show, "FRIENDS", true)
	t.wait(0.5)
	check(okF and (has("Friends and teammates who are playing") or has("Join")), "the friends tab opens")
	local okC = pcall(WB.show, "CRYSTALS", false)
	check(okC and has("in your bag") and has("Walk over one") and has("Show me the Forge"), "the crystals tab says what they are and where to use them")

	print("3b. an answer that is a no, or none at all")
	do
		local how = "no"
		local function bad(action, payload)
			if how == "no" then
				return { ok = false, error = "Still working on your last move." }
			elseif how == "none" then
				return nil
			end
			return call(action, payload)
		end
		for _, tab in { "JOBS", "HUNT", "TRAVEL", "FRIENDS", "CRYSTALS" } do
			-- (nothing kept from before, no window up: the first look at it)
			t.h.require(t.h.clientRoot.UI.Kit).kept = {}
			local gui = t.h.realPlayerGui:FindFirstChild("WorkBoardsGui")
			local up = gui and gui:FindFirstChild("WorkBoards")
			if up then
				up:Destroy()
			end
			how = "no"
			WB.open(bad, tab)
			t.wait(0.5)
			check(has("Still working on your last move."), tab .. ": a no is told in the server's words")
			how = "none"
			check(press("Try again"), tab .. ": and it can be asked again")
			t.wait(0.5)
			check(has("This didn't load.") and not has("Still working"), tab .. ": no answer is told too")
			how = "yes"
			press("Try again")
			t.wait(0.5)
			check(not has("Try again"), tab .. ": and the next answer is shown")
		end
	end

	print("4. the cards")
	local okR = pcall(WB.on, { redGate = { title = "RED GATE", rules = t.W.RED.rules, hoard = "The Red Hoard" } }, call)
	check(okR and has("No way out until the boss falls"), "the Red Gate's rules card")
	local okA = pcall(WB.on, { arcCall = { arc = "saltwind", title = "SALTWIND ISLAND", line = "The relief boats are leaving for Saltwind Island.", how = "Take the boat from the ferry harbor or a travel desk." } }, call)
	check(okA and has("SALTWIND ISLAND") and has("travel desk"), "an arc's call card")
	-- (it stood over the queen of the island, with "TAKE THE BOAT" on it, while you fought her there)
	do
		-- (whose screen this is has no body in this test: one that only stands there)
		local R, V3 = t.h.roblox, t.h.roblox.Vector3
		local me = t.h.wrap(R.Instance.new("Model"))
		local root = t.h.wrap(R.Instance.new("Part"))
		root.Name, root.Position, root.Parent, me.PrimaryPart = "HumanoidRootPart", V3.new(0, 5, 0), me, root
		me.Parent = t.h.service("Workspace")
		local mine = t.h.service("Players").LocalPlayer
		mine.Character = me
		local now = t.h.service("Workspace"):GetServerTimeNow()
		check(root ~= nil, "(you stand somewhere)")
		me:SetAttribute("CombatUntil", now + 8)
		t.wait(0.6)
		check(not has("SALTWIND ISLAND"), "a card steps aside while blows fall")
		me:SetAttribute("CombatUntil", now - 1)
		t.wait(0.6)
		check(has("SALTWIND ISLAND"), "and is there again after the fight")
		me:SetAttribute("Dungeon", "test")
		t.wait(0.6)
		check(not has("SALTWIND ISLAND"), "an offer waits outside a Gate")
		me:SetAttribute("Dungeon", nil)
		local call_ = { arcCall = { arc = "saltwind", join = "saltwind", title = "SALTWIND ISLAND", line = "The relief boats are leaving.", how = "Say yes here." } }
		WB.on(call_, call)
		t.wait(0.6)
		check(has("SALTWIND ISLAND") and WB.cardUp(), "the boats are offered in the city")
		root.Position = V3.new(-4600, 20, 2000)
		t.wait(0.6)
		check(not has("SALTWIND ISLAND") and not WB.cardUp(), "and no more once you're on the island")
		root.Position = V3.new(0, 5, 0)
		t.wait(0.6)
		check(not has("SALTWIND ISLAND"), "it doesn't come back at home")
		mine.Character = nil
	end
	local okE = pcall(WB.on, { arcEnd = { arc = "invasion", title = "THE OLD CROWNS", outcome = "won", held = 2, of = 3, saved = 4, ranking = { { place = 1, name = "Hana", pts = 20 } } } }, call)
	check(okE and has("2 of 3 districts held"), "an arc's end card")
	check(pcall(WB.on, { cityMark = { text = "HERE FELL\nTHE COLOSSUS", district = "Downtown", wrecks = 2, won = true } }, call), "a city marker's alert")
end)
