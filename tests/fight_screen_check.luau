--[[
	THE FIGHT'S OWN SCREEN, IN AN ORDINARY GATE (client/UI/CombatHud, client/UI/StringsHud, client/CombatWorld). What
	was wrong when ordinary fights were played offline (tools/ingame) and looked at:
	  1. on a phone the target's plate lay under the Gate's plate, the class's way and the MP you earned over it, and the
	     name of a pack's leader was cut off
	  2. the lesson (left, left, right) stood where a computer has it, on a phone too: over LOCK. A gui made a moment ago
	     has no size yet
	  3. the numbers of one string lay on each other
	  4. a monster that fights for you was your target
	  5. a big one at your back filled the picture, or the camera stood inside it
	Run: lune run tests/fight_screen_check
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
process.env.RIG_REAL = "1" -- (as in Roblox: a new gui has no size before the next frame)
local Harness = require("./harness")
local failures = 0
local function check(ok: any, what: string, got: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if got ~= nil and not ok then ": " .. tostring(got) else ""))
	failures += if ok then 0 else 1
end
local h = Harness.boot({ name = "phone", width = 390, height = 844, inset = 58, touch = true, keyboard = false, mouse = false, gamepad = false }, { seed = 5 })
local wait = Harness.task.wait
local R = h.roblox
local V2, V3 = R.Vector2.new, R.Vector3.new

-- (read now: a file is not read inside the harness's own clock)
local turns, live = fs.readFile("src/server/HunterLive/DungeonTurns.luau"), fs.readFile("src/client/HunterLive.luau")
local lock = fs.readFile("src/client/ShiftLock.luau")

local function body()
	local client = h.clientRoot
	local CombatHud = h.require(client.UI.CombatHud)

	print("1. a phone's plates")
	for _, sz in { { 390, 786 }, { 360, 582 } } do
		local sg = h.wrap(R.Instance.new("ScreenGui"))
		sg.Name = "FightTest"
		sg.Parent = h.gui
		local hud = CombatHud.new(sg, { screen = V2(sz[1], sz[2]), input = "touch" })
		hud:setVisible(true)
		hud:setIdentity({ rank = 1, class = "tanker", name = "Tester" })
		hud:setVitals({ hp = 80, maxHp = 100, mana = 5, manaMax = 111, status = "burn,poison" })
		hud:setDungeon({ id = 1, state = "fighting", rank = 1, kind = "raid", title = "Gate at a row of rooftop rooms in Guro-dong", room = { index = 2, count = 3, kind = "halls", name = "Hall", left = 5, total = 6 }, objective = "Follow the pup and dig where it stops: 0 of 2" }, true)
		hud:setTarget({ name = "Leader: Fuse Runner", rank = 1, hp = 40, maxHp = 90 })
		hud:setWay("Follow Through", 1, 1)
		local name = sz[1] .. " wide: "
		local t, k = hud.target, hud.tracker
		local right = t.Position.X.Scale * hud.w + t.Position.X.Offset + (1 - t.AnchorPoint.X) * t.Size.X.Offset
		local left = hud.w + k.Position.X.Offset - k.Size.X.Offset
		check(t.Visible and right <= left, name .. "the target's plate ends before the Gate's begins", right .. " > " .. left)
		local room = t.Size.X.Scale * hud.w + t.Size.X.Offset + hud.targetName.Size.X.Offset
		check(room >= 160, name .. "and has room for a leader's name", room)
		local v = hud.vitals
		check(v.Position.X.Offset + v.Size.X.Offset <= left, name .. "your bars end before it too")
		check(hud.way.Visible and not hud.mpGain.Visible and hud.way.Parent == hud.extras and hud.extras.Position.X.Offset + 60 < v.Size.X.Offset, name .. "your class's way stands under your bars")
		hud:gainMp(2, "a kill")
		check(hud.mpGain.Visible and not hud.way.Visible, name .. "the MP you earned takes its line, never both")
		-- (its foot, a Tanker's: guard, two words of status, the way)
		local foot = v.Position.Y.Offset + hud.extras.Position.Y.Offset + 14 + 17
		check(foot <= t.Position.Y.Offset, name .. "and all of it ends above the target's plate", foot .. " > " .. t.Position.Y.Offset)
		for _ = 1, 30 do
			hud:step(0.1)
			wait(0.05)
		end
		check(hud.way.Visible and not hud.mpGain.Visible, name .. "then the way is back")
		-- (a reading of you is whole: what isn't in it is over)
		check(hud.statusLabel.Visible, name .. "what a monster left on you is said")
		hud:setVitals({ hp = 80, maxHp = 100, mana = 5, manaMax = 111 })
		check(not hud.statusLabel.Visible, name .. "and gone when it's over", hud.statusLabel.Text)
		-- (a line somebody says)
		hud:setParty({ { name = "Amber", class = "healer", rank = 2, hp = 50, maxHp = 90 }, { name = "Ines", class = "mage", rank = 2, hp = 50, maxHp = 90 }, { name = "Joon", class = "ranger", rank = 2, hp = 50, maxHp = 90 } })
		hud:say({ who = "Amber", line = "Stay close and watch the floor. Whatever lives here has been waiting for somebody like us." })
		for _ = 1, 3 do
			hud:step(0.05)
			wait(0.05)
		end
		local s = hud.spoken.frame
		local bottom = s.Position.Y.Scale * hud.h + s.Position.Y.Offset
		check(s.AnchorPoint == V2(0, 1) and s.Position.X.Offset + s.Size.X.Offset <= hud.w - 66, name .. "a spoken line stays clear of the count of hits", s.Position.X.Offset + s.Size.X.Offset)
		check(bottom <= math.max(hud.h * 0.42, hud.party.Position.Y.Offset + 70 + 100) and bottom - 60 >= hud.party.Position.Y.Offset + 40, name .. "over your Hunter's head, under your party", bottom)
		hud:say({ who = "This Gate", line = "Rich veins: Monsters drop mana crystals far more often. And a good deal more is said here than anybody reads.", tone = "info" })
		for _ = 1, 10 do
			hud:step(0.1)
		end
		check(hud.spoken ~= nil, name .. "what a Gate says of itself stays while you walk in")
		for _ = 1, 8 do
			hud:hit(1)
			hud:step(0.1)
		end
		check(hud.spoken == nil, name .. "and goes once blows land")
		sg:Destroy()
	end

	print("2. the lesson on a phone")
	do
		local Hud = h.require(client.UI.StringsHud)
		local sg = h.wrap(R.Instance.new("ScreenGui"))
		sg.Name = "LessonTest"
		sg.Parent = h.gui
		Hud.start({ gui = sg, hud = function() end, input = function()
			return "touch"
		end, known = function()
			return false
		end })
		Hud.use(h.require(h.sharedRoot.Hunter.ComboStrings))
		for _ = 1, 8 do
			wait(0.05)
			Hud.step(true)
		end
		local l = sg.Strings:FindFirstChild("Lesson")
		check(l ~= nil and l.Visible, "it comes up by a foe")
		if l then
			local _, mid = CombatHud.jumpButton(V2(390, 786))
			local lock = 390 + mid.X + CombatHud.TOUCH.lock.tall[1] - CombatHud.TOUCH.lock.tall[3] / 2
			local x = l.Position.X.Scale * 390 + l.Position.X.Offset - l.AnchorPoint.X * l.Size.X.Offset
			local wide = 28
			for _, c in l:GetChildren() do
				if c:IsA("Frame") then
					wide += c.Size.X.Offset
				end
			end
			check(x >= 0 and x + wide <= lock, "at the left edge, clear of the thumb's buttons", x .. " to " .. x + wide .. ", LOCK begins at " .. lock)
		end
		Hud.start({ gui = sg, hud = function() end, input = function()
			return "keys"
		end })
		sg:Destroy()
	end

	print("3. the numbers of a string")
	local World = h.require(client.CombatWorld)
	local root = h.wrap(R.Instance.new("Folder"))
	root.Parent = h.service("Workspace")
	local cam = h.service("Workspace").CurrentCamera
	for _, far in { 12, 20, 45 } do
		World.clear()
		World.init({ root = root })
		cam.CFrame = R.CFrame.new(0, 8, far) * R.CFrame.Angles(-math.atan(5 / far), 0, 0)
		local worst, most, words = 0, 0, ""
		local k = 720 / 2 / math.tan(math.rad(cam.FieldOfView) / 2)
		pcall(function()
			k = cam.ViewportSize.Y / 2 / math.tan(math.rad(cam.FieldOfView) / 2)
		end)
		local n = 0
		for i = 0, 90 do
			-- (fast: a blow every fifth of a second, two foes side by side, one in three a critical one)
			if i % 6 == 0 and i < 70 then
				n += 1
				World.damage({ at = V3(0, 3, 0), amount = 90 + n * 7, crit = n % 3 == 0, mine = true })
				World.damage({ at = V3(2, 3, 0), amount = 1180 + n * 7, crit = n % 4 == 0, mine = true })
			end
			World.step(1 / 30)
			local boxes = {}
			for _, a in root:GetChildren() do
				local g = a:FindFirstChildOfClass("BillboardGui")
				local l = g and g:FindFirstChildOfClass("TextLabel")
				if g and g.Enabled and l and l.TextTransparency < 0.5 then
					local p = cam.CFrame:PointToObjectSpace(a.Position) + g.StudsOffset
					local s = k / -p.Z
					table.insert(boxes, { x = p.X * s, y = p.Y * s, w = #l.Text * l.TextSize * 0.6, h = l.TextSize * 0.74, t = l.Text })
				end
			end
			most = math.max(most, #boxes)
			for a = 1, #boxes do
				for b = a + 1, #boxes do
					local p, q = boxes[a], boxes[b]
					local w, t = (p.w + q.w) / 2 - math.abs(p.x - q.x), (p.h + q.h) / 2 - math.abs(p.y - q.y)
					if w > 0 and t > 0 then
						local share = math.min(w, p.w, q.w) * math.min(t, p.h, q.h) / math.min(p.w * p.h, q.w * q.h)
						if share > worst then
							worst, words = share, p.t .. " and " .. q.t
						end
					end
				end
			end
		end
			check(most >= 4 and worst < 0.2, string.format("from %d studs: up to %d at once, none on another", far, most), string.format("%d%% of one is covered (%s)", worst * 100, words))
	end
	World.clear()

	-- (a boss's move is written across the screen, right where your blows land)
	do
		local sg = h.wrap(R.Instance.new("ScreenGui"))
		sg.Name = "TitleTest"
		sg.Parent = h.gui
		local hud = CombatHud.new(sg, { screen = V2(1280, 720), input = "keys" })
		hud:setVisible(true)
		check(#hud:titles() == 0, "nothing is written across the screen")
		hud:moment({ title = "All six are lit", sub = "Six Living Lands is ready", hold = 3 })
		local t = hud:titles()[1]
		check(t ~= nil and t.w > 150 and t.h >= 40, "then a title is, and where it stands is known")
		cam.CFrame = R.CFrame.new(0, 3, 20)
		local k = cam.ViewportSize.Y / 2 / math.tan(math.rad(cam.FieldOfView) / 2) / 20
		World.titles = function()
			return { { x = 0, y = 10, w = t.w, h = t.h } }
		end
		local over = 0
		for i = 1, 6 do
			World.damage({ at = V3(0, 3, 0), amount = 900 + i, mine = true })
			for _ = 1, 6 do
				World.step(1 / 30)
			end
			for _, a in root:GetChildren() do
				local g = a:FindFirstChildOfClass("BillboardGui")
				local l = g and g:FindFirstChildOfClass("TextLabel")
				if g and g.Enabled and l and l.TextTransparency < 0.5 then
					local x, y = (a.Position.X + g.StudsOffset.X) * k, (a.Position.Y - 3 + g.StudsOffset.Y) * k
					if math.abs(x) < t.w / 2 - 8 and math.abs(y - 10) < t.h / 2 - 8 then
						over += 1
					end
				end
			end
		end
		check(over == 0, "and no number stands on it", over)
		World.titles = nil
		World.clear()
		sg:Destroy()
	end

	-- (two buttons called LOCK, one for a target and one for the camera)
	check(string.find(lock, 'b.Text = "SHIFT\\nLOCK"', 1, true) ~= nil and string.find(lock, "UDim2.fromOffset(58, 44)", 1, true) ~= nil, "the camera's lock says SHIFT LOCK, and a thumb can hit it")

	print("4. who fights for you is no target")
	local from = string.find(turns, "local function ally(", 1, true) or 1
	check(string.find(string.sub(turns, from, from + 900), 'SetAttribute("Tame", true)', 1, true) ~= nil, "a monster on your side is marked")
	local pick = string.find(live, "function pickTarget", 1, true) or 1
	check(string.find(string.sub(live, pick, pick + 3500), 'GetAttribute("Tame")', 1, true) ~= nil, "and the target's pick leaves it out")

	print("5. who stands between the camera and your Hunter")
	do
		local MonsterAnim = h.require(client.MonsterAnim)
		local eye, head = V3(0, 6, 16), V3(0, 4, 0)
		local function one(at: any, size: any?): any
			local model = h.wrap(R.Instance.new("Model"))
			local root = h.wrap(R.Instance.new("Part"))
			root.Size, root.CFrame, root.Parent = V3(2, 2, 2), R.CFrame.new(at), model
			local body = h.wrap(R.Instance.new("Part"))
			body.Name, body.Size, body.CFrame, body.Parent = "Body", size or V3(5, 8, 5), R.CFrame.new(at), model
			local hid = h.wrap(R.Instance.new("Part"))
			hid.Name, hid.Size, hid.CFrame, hid.Parent = "Hid", V3(1, 1, 1), R.CFrame.new(at), model
			root.LocalTransparencyModifier, body.LocalTransparencyModifier, hid.LocalTransparencyModifier = 0, 0, 1
			return { model = model, root = root, size = 1.5, body = body, hid = hid }
		end
		local function look(r: any, from: number, till: number, to: any?)
			local t = from
			while t < till do
				MonsterAnim.veil(r, eye, to, 1 / 60, t)
				t += 1 / 60
			end
			return r.body.LocalTransparencyModifier
		end
		local back, front, aside, blade, lens = one(V3(0, 4, 8)), one(V3(0, 4, -6)), one(V3(9, 4, 8)), one(V3(0, 5, 8), V3(0.2, 6, 0.3)), one(V3(0, 6, 19))
		check(look(back, 1, 2, head) > 0.7, "one at your back is seen through")
		check(look(lens, 1, 2, head) > 0.7, "and one the lens is nearly in")
		check(back.hid.LocalTransparencyModifier == 1, "what was hidden on it stays hidden")
		check(look(front, 1, 2, head) == 0 and look(aside, 1, 2, head) == 0, "your foe before you isn't, nor one beside the view")
		blade.root.Size = V3(0.1, 0.1, 0.1)
		check(look(blade, 1, 2, head) == 0, "nor for a blade that crosses it")
		back.root.CFrame, back.body.CFrame = R.CFrame.new(12, 4, 8), R.CFrame.new(12, 4, 8)
		check(look(back, 2, 3.2, head) == 0, "and it is whole again when it has moved off", back.body.LocalTransparencyModifier)
		look(lens, 2, 3.2, nil)
		check(lens.body.LocalTransparencyModifier == 0, "or when a scene takes the camera")
	end
end

Harness.run(body, h, nil, 400)
for _, e in h.errors do
	check(false, "no error on the way", e)
end
print(if failures == 0 then "fight_screen_check: all good" else string.format("fight_screen_check: %d failed", failures))
process.exit(if failures == 0 then 0 else 1)
