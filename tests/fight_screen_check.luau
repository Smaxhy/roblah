--[[
	THE FIGHT'S OWN SCREEN, IN AN ORDINARY GATE (client/UI/CombatHud, client/UI/StringsHud, client/CombatWorld). What
	was wrong when ordinary fights were played offline (tools/ingame) and looked at:
	  1. on a phone the target's plate lay under the Gate's plate, the class's way and the MP you earned over it, and the
	     name of a pack's leader was cut off
	  2. the lesson (left, left, right) stood where a computer has it, on a phone too: over LOCK. A gui made a moment ago
	     has no size yet
	  3. the numbers of one string lay on each other
	  4. a monster that fights for you was your target
	  6. a boss's titles lay across its chest, and words lay on words all over its fight
	  7. DODGED stood over the boss's belly, and a crystal's name hung in the air after you had it
	  5. a big one at your back filled the picture, or the camera stood inside it
	Run: lune run tests/fight_screen_check
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
process.env.RIG_REAL = "1" -- (as in Roblox: a new gui has no size before the next frame)
local Harness = require("./harness")
local failures = 0
-- the body of the title card that is up now (client/Cinematics)
local function game_card(h: any): { any }
	local out = {}
	for _, g in h.gui:GetDescendants() do
		if g.Name == "Body" and g.Parent and g.Parent.Name == "Card" then
			table.insert(out, g)
		end
	end
	return out
end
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
		-- (under a boss's bar, its move and a party it stands so low that the string of blows is beside it)
		local was = hud.party.Position
		hud:setNote("Next move: bonus", 4)
		hud.party.Position = R.UDim2.fromOffset(was.X.Offset, math.floor(hud.h * 0.36))
		for _ = 1, 3 do
			hud:placeSaid()
			wait(0.05)
		end
		check(s.Position.X.Offset + s.Size.X.Offset <= hud.w - 150, name .. "a line said lower down ends before the string of blows and the bonus's words", s.Position.X.Offset + s.Size.X.Offset)
		hud.party.Position = was
		hud:setNote(nil)
		hud:hush()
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
		-- (the first fight teaches one thing at a time, and the three buttons are never drawn twice)
		local first: number?, tiles = 500, "none"
		local fake = { clock = 0, comboName = { Text = "" }, lessonTop = function()
			return first
		end, setString = function(_, d: any)
			tiles = if d then #d.steps else "none"
		end }
		Hud.start({ gui = sg, hud = function()
			return fake
		end, input = function()
			return "keys"
		end, known = function()
			return false
		end })
		Hud.use(h.require(h.sharedRoot.Hunter.ComboStrings))
		local function near(): boolean
			for _ = 1, 4 do
				wait(0.05)
				Hud.step(true)
			end
			local f = sg.Strings:FindFirstChild("Lesson")
			return f ~= nil and f.Visible
		end
		check(not near(), "it waits for the first fight's own lesson")
		Hud.blow("LL", "sword", {}, 1, 0.1)
		check(tiles == 2, "without it what you pressed stands under the count", tiles)
		first = nil
		check(near(), "and comes after it")
		Hud.blow("LL", "sword", {}, 1, 0.1)
		check(tiles == "none", "then only the lesson shows the buttons", tiles)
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
	do -- (a film takes the camera in the middle of a string, and gives it back)
		local Cin = h.require(client.Cinematics)
		local was, on = Cin.active, false
		Cin.active = function(): boolean
			return on
		end
		local function shown(): number
			local k = 0
			for _, a in root:GetChildren() do
				local g = a:FindFirstChildOfClass("BillboardGui")
				k += if g and g.Enabled then 1 else 0
			end
			return k
		end
		World.damage({ at = V3(0, 3, 0), amount = 90, mine = true })
		World.step(1 / 30)
		local before = shown()
		on = true
		World.damage({ at = V3(2, 3, 0), amount = 95, mine = true })
		World.step(1 / 30)
		local during = shown()
		on = false
		World.step(1 / 30)
		check(before == 1 and during == 0 and shown() == 2, "no number of a blow hangs in a film", before .. " before, " .. during .. " in it, " .. shown() .. " after")
		Cin.active = was
		World.clear()
	end

	-- (a boss's move is written across the screen, right where your blows land)
	do
		local sg = h.wrap(R.Instance.new("ScreenGui"))
		sg.Name = "TitleTest"
		sg.Parent = h.gui
		local hud = CombatHud.new(sg, { screen = V2(1280, 720), input = "keys" })
		hud:setVisible(true)
		check(#hud:titles() == 1, "only your own plate is up")
		for _ = 1, 4 do
			hud:hit(1)
		end
		hud:step(0.05)
		local count = hud:titles()[2]
		check(count ~= nil and count.x + count.w / 2 > 1280 / 2 - 40 and count.x + count.w / 2 <= 1280 / 2, "and the count of hits: no blow's number lies in it", count and count.x)
		hud.combo.Visible = false
		hud:setTarget({ name = "Helm Hermit", hp = 40, maxHp = 100, rank = 3 })
		hud:step(0.05)
		local plate
		for _, q in hud:titles() do
			plate = if math.abs(q.x) < 2 and q.w > 200 then q else plate
		end
		check(hud.target.Visible and plate ~= nil, "nor on the name of who you're fighting")
		hud:setTarget(nil)
		hud:step(0.05)
		hud:moment({ title = "All six are lit", sub = "Six Living Lands is ready", hold = 3 })
		local t = hud:titles()[1]
		check(t ~= nil and t.w > 150 and t.h >= 30, "then a title is, and where it stands is known")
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
		-- (a big boss is struck high up, right under its bar: the numbers go down its body, not off the picture)
		World.clear()
		local half = cam.ViewportSize.Y / 2
		World.titles = function()
			return { { x = 0, y = half - 40, w = 460, h = 60 } }
		end
		local out = 0
		for i = 1, 6 do
			World.damage({ at = V3(0, 3 + (half - 90) / k, 0), amount = 12000 + i * 90, crit = i % 2 == 0, mine = true })
			for _ = 1, 6 do
				World.step(1 / 30)
			end
			for _, a in root:GetChildren() do
				local g = a:FindFirstChildOfClass("BillboardGui")
				local l = g and g:FindFirstChildOfClass("TextLabel")
				if g and g.Enabled and l and l.TextTransparency < 0.5 then
					local y = (a.Position.Y - 3 + g.StudsOffset.Y) * k
					out += if y + 8 > half - 70 and math.abs((a.Position.X + g.StudsOffset.X) * k) < 200 or y > half - 6 then 1 else 0
				end
			end
		end
		check(out == 0, "nor on a big boss's bar, nor over the picture's edge", out)
		-- (you stand at its feet: it is struck far over the top of the picture. "28" hung half over the edge)
		World.clear()
		out = 0
		local seen = 0
		for i = 1, 6 do
			World.damage({ at = V3(1, 3 + (half + 150) / k, 0), amount = 12000 + i * 90, crit = i % 2 == 0, mine = true })
			if i == 3 then
				World.word(V3(0, 3 + (half + 60) / k, 0), "10 HITS!")
			end
			for _ = 1, 6 do
				World.step(1 / 30)
			end
			for _, a in root:GetChildren() do
				local g = a:FindFirstChildOfClass("BillboardGui")
				local l = g and g:FindFirstChildOfClass("TextLabel")
				if g and g.Enabled and l and l.TextTransparency < 0.5 then
					local y = (a.Position.Y - 3 + g.StudsOffset.Y) * k
					seen += 1
					out += if y + 8 > half - 70 or y < 0 then 1 else 0
				end
			end
		end
		check(seen > 6 and out == 0, "nor when its head is far over the picture: they stand right under its bar", out .. " of " .. seen)
		World.titles = nil
		World.clear()
		sg:Destroy()
	end

	-- (two buttons called LOCK, one for a target and one for the camera)
	check(string.find(lock, 'b.Text = "SHIFT\\nLOCK"', 1, true) ~= nil and string.find(lock, "UDim2.fromOffset(58, 44)", 1, true) ~= nil, "the camera's lock says SHIFT LOCK, and a thumb can hit it")

	-- (a ring lands all round you and never in the middle: the way out of it is IN. It flashed and cracked right there,
	-- and a picky player ran back out)
	do
		local F = h.require(client.CombatFx)
		local middle, band = 0, 0
		local was = {}
		for _, name in { "coreFlash", "decal", "needles", "groundRing", "light", "debris" } do
			was[name] = F[name]
			F[name] = function(at)
				local far = (at * V3(1, 0, 1)).Magnitude
				if far < 14 then
					middle += 1
				else
					band += 1
				end
			end
		end
		World.clear()
		World.init({ root = root })
		cam.CFrame = R.CFrame.new(0, 8, 20)
		World.telegraph({ id = "ring", shape = "ring", at = { 0, 0, 0 }, radius = 44, inner = 14, time = 1, source = "boss" })
		local safe, edge, wide = 0, 0, 0
		for _, b in root:GetDescendants() do
			if b:IsA("Beam") and b.Name == "Safe" then
				safe += 1
				local bent, at = pcall(function()
					return b.Attachment0.CFrame.Position
				end)
				wide = math.max(wide, ((if bent then at else b.Attachment0.Position) * V3(1, 0, 1)).Magnitude)
			elseif b:IsA("Beam") and b.Name == "Rim" then
				edge += 1
			end
		end
		check(safe >= 8 and edge >= 8 and wide < 14, "a ring's middle is marked blue: get in there", safe .. " " .. wide)
		World.telegraphEnd({ id = "ring", hit = false })
		check(middle == 0 and band > 8, "and it breaks out in the band, never where you are safe", middle .. " / " .. band)
		World.telegraph({ id = "round", shape = "circle", at = { 0, 0, 0 }, radius = 12, time = 1, source = "boss" })
		World.telegraphEnd({ id = "round", hit = false })
		check(middle > 0, "a round one breaks in its middle", middle)
		for name, f in was do
			F[name] = f
		end
		World.clear()
	end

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
		-- (a boss that fell on camera: its set gives back what it had hidden a moment later)
		do
			local gone = one(V3(0, 4, -20))
			MonsterAnim.fallen(gone.model, gone, 1)
			local hidden = gone.body.LocalTransparencyModifier == 1
			gone.body.LocalTransparencyModifier = 0
			MonsterAnim.fallen(gone.model, gone, 1.1)
			check(hidden and gone.body.LocalTransparencyModifier == 1, "a boss that fell doesn't stand there again under GATE CLEARED")
		end
		-- (a stone out of the roof lies where you stood, as tall as you)
		do
			local stone = h.wrap(R.Instance.new("Part"))
			stone.Size, stone.CFrame, stone.Transparency, stone.LocalTransparencyModifier = V3(7, 6, 8), R.CFrame.new(0, 3, 6), 0, 0
			local lump = h.wrap(R.Instance.new("Part"))
			lump.Size, lump.CFrame, lump.Transparency, lump.LocalTransparencyModifier, lump.Parent = V3(5, 5, 5), R.CFrame.new(2, 3, 6), 0, 0, stone
			for _ = 1, 40 do
				MonsterAnim.stones({ stone }, eye, head, 1 / 60)
			end
			check(stone.LocalTransparencyModifier > 0.7 and lump.LocalTransparencyModifier > 0.7, "a fallen stone before your eyes is seen through")
			for _ = 1, 60 do
				MonsterAnim.stones({ stone }, V3(16, 6, 0), head, 1 / 60)
			end
			check(stone.LocalTransparencyModifier == 0 and lump.LocalTransparencyModifier == 0, "and whole again from the side")
		end
		-- (the boss you are locked on, its skin against your Hunter; and one that falls while it is seen through)
		local low = one(V3(0, 2, 8), V3(4, 4, 3))
		check(look(low, 1, 2, head) > 0.7, "one that hides all of your Hunter but the head is seen through too")
		local boss = one(V3(0, 7, -3), V3(10, 14, 8))
		boss.size = 3
		check(look(boss, 1, 3, head) == 0, "a big boss right before your Hunter never is")
		-- (one as tall as a tower: its arm hangs between you and the lens, and only the arm goes)
		local tower = one(V3(0, 20, -20), V3(20, 40, 16))
		local arm = h.wrap(R.Instance.new("Part"))
		arm.Name, arm.Size, arm.CFrame, arm.LocalTransparencyModifier, arm.Parent = "Arm", V3(5, 12, 5), R.CFrame.new(0, 6, 8), 0, tower.model
		tower.size = 7.5
		check(look(tower, 1, 2, head) == 0 and arm.LocalTransparencyModifier > 0.7, "a tower's arm before you is seen through, the tower isn't", tower.body.LocalTransparencyModifier)
		arm.CFrame = R.CFrame.new(20, 6, 8)
		look(tower, 2, 3.2, head)
		check(arm.LocalTransparencyModifier == 0, "and is whole again when it has gone by")
		-- (a film hides it while it is seen through, and gives it back as it found it: CityScenes' K.unseen)
		do
			local boss2 = one(V3(0, 4, 8))
			arm.CFrame = R.CFrame.new(0, 6, 8)
			for _, x in { { tower, arm, "a tower" }, { boss2, boss2.body, "a foe" } } do
				look(x[1], 4, 5, head)
				local had = x[2].LocalTransparencyModifier
				x[2].LocalTransparencyModifier = 1
				look(x[1], 5, 7, nil)
				local hid = x[2].LocalTransparencyModifier == 1
				x[2].LocalTransparencyModifier = had
				x[2].CFrame = R.CFrame.new(20, 6, 8)
				x[1].root.CFrame = R.CFrame.new(20, 6, 8)
				look(x[1], 7, 9, head)
				check(had > 0.7 and hid and x[2].LocalTransparencyModifier == 0, x[3] .. " that was filmed while it was seen through isn't a ghost afterwards", x[2].LocalTransparencyModifier)
			end
		end
		local dies = one(V3(0, 4, 8))
		look(dies, 1, 2, head)
		dies.deathT = 2
		check(dies.body.LocalTransparencyModifier > 0.7 and look(dies, 2, 2.1, head) == 0, "one that falls is whole again as it falls")
		-- (one of your party)
		local friend, off = one(V3(0, 4, 11), V3(2, 5, 1)), one(V3(0, 4, 4), V3(2, 5, 1))
		for _, f in { friend, off } do
			f.model.PrimaryPart = f.root
			for i = 1, 60 do
				MonsterAnim.veilPerson(f.model, eye, head, 1 / 60, 5 + i / 60)
			end
		end
		check(friend.body.LocalTransparencyModifier > 0.7 and off.body.LocalTransparencyModifier == 0, "one of your party right before the lens too, one beside your Hunter not")
	end

	print("6. the words of a boss's fight, each in its own place")
	for _, sc in { { 1280, 720, "keys" }, { 1920, 1080, "keys" }, { 390, 786, "touch" }, { 360, 582, "touch" } } do
		local name = string.format("%dx%d: ", sc[1], sc[2])
		local sg = h.wrap(R.Instance.new("ScreenGui"))
		sg.Name = "WordsTest"
		sg.Parent = h.gui
		local filming = false
		local hud = CombatHud.new(sg, { screen = V2(sc[1], sc[2]), input = sc[3], scene = function()
			return filming
		end })
		hud:setVisible(true)
		hud:setIdentity({ rank = 5, class = "mage", name = "Tester" })
		hud:setVitals({ hp = 80, maxHp = 100, mana = 5, manaMax = 111 })
		hud:setDungeon({ id = 1, state = "boss", rank = 5, kind = "raid", title = "Gate at a warehouse yard in Gasan", room = { index = 9, count = 9, kind = "boss", name = "Boss", left = 3, total = 6 }, objective = "Bring down it", boss = { name = "The Winter Regent", hp = 50, maxHp = 100, phase = 1, phases = 4, title = "Heavy hits break guard" } }, true)
		hud:setTarget({ name = "Ice Elf Warchief", rank = 5, hp = 40, maxHp = 90 })
		local function lines(): number
			local n = 0
			for _, c in hud.moments:GetChildren() do
				n += if c.Name == "Line" then 1 else 0
			end
			return n
		end
		check(lines() == 0 and hud.boss.Visible, name .. "the boss's bar says who it is, no title does too")
		check(hud.target.Visible, name .. "your target's plate stands under the bar")
		local on = hud.s.dungeon
		check(hud.trackTitle.Visible or hud.trackWords.Position.Y.Offset >= 4, name .. "one line alone on the Gate's plate is level with its badge")
		local fell = table.clone(on)
		fell.boss, fell.objective = table.clone(on.boss), "Winter's Envoy is down. Finish the rest!"
		fell.boss.hp, fell.boss.pressure = 0, 47
		hud:setDungeon(fell)
		check(not hud.boss.Visible, name .. "a fallen boss's bar is gone while its pack fights on")
		check(hud.objective.Visible and hud.objective.Text ~= "" and hud.trackLeft.Visible, name .. "then the Gate's plate says who is left")
		fell = table.clone(fell)
		fell.state = "won"
		hud:setDungeon(fell)
		check(not hud.boss.Visible, name .. "and when the Gate is won")
		hud:setDungeon(on)
		hud:moment({ title = "Guard broken", sub = "Something to do about it, in one line", hold = 1 })
		hud:moment({ title = "Last constellation", sub = "Leave the line between hunters", hold = 1 })
		local top, foot = hud.moments.Position.Y.Offset, hud.boss.Position.Y.Offset + hud.boss.Size.Y.Offset
		check(lines() == 1 and top >= foot and top - foot < 10 and top + hud.live.h <= foot + 56, name .. "a title is right under the boss's bar, one at a time, and small", top .. " for " .. hud.live.h .. " under " .. foot)
		check(not hud.target.Visible, name .. "in the plate's place, not over it")
		check(#hud.live.title.Text * hud.live.title.TextSize * 0.6 <= hud.live.frame.Size.X.Offset, name .. "and none of it is cut off")
		if sc[3] == "touch" then
			-- (client/ShiftLock's button: 12 from the edge, 58 wide)
			check(hud.m + hud.live.frame.Size.X.Offset <= hud.w - 70, name .. "clear of SHIFT LOCK")
			check(hud.party.Position.Y.Offset >= top + hud.live.h, name .. "and your party steps down for it")
		end
		for _ = 1, 20 do
			hud:step(0.1)
		end
		check(lines() == 0 and hud.target.Visible, name .. "then the plate is back")
		-- (an island's hint, client/Notices "how": it ran out over its own shade and the fight on a phone)
		for _, long in { { "From the shore you hardly scratch him", "Get out on the stones." }, { "Doctor Crewe's people carried you back to the beach", nil } } do
			hud:moment({ title = long[1], sub = long[2], hold = 1 })
			local t, wide = hud.live.title, hud.live.frame.Size.X.Offset
			local rows = math.floor(t.Size.Y.Offset / t.TextSize)
			check(#t.Text * t.TextSize * 0.5 <= rows * wide and (rows == 1 or t.TextWrapped), name .. "a long hint stays in its own place", #t.Text .. " letters of " .. t.TextSize .. " in " .. rows .. " x " .. wide)
			check(long[2] == nil or hud.live.sub.Position.Y.Offset >= t.Size.Y.Offset, name .. "and what follows stands under it")
			for _ = 1, 20 do
				hud:step(0.1)
			end
		end

		-- a card while the keys are up (GATE CLEARED lay across the move bar, and hung over both edges of a phone)
		do
			local Cine = h.require(client.Cinematics)
			local cam = h.service("Workspace").CurrentCamera
			local was = cam.ViewportSize
			local full = sc[2] + (if sc[3] == "touch" then 58 else 0)
			cam.ViewportSize = V2(sc[1], full)
			Cine._card({ style = "slam", gate = true, rank = 5, kicker = "S-RANK GATE", title = "GATE CLEARED", sub = "Association Raid: S-rank Gate at Teheran-ro", over = true, hold = 0.2 })
			local body
			for _, d in game_card(h) do
				body = d
			end
			check(body ~= nil, name .. "a card is up")
			if body then
				local s = body:FindFirstChildOfClass("UIScale")
				local k = if sc[1] < 700 then math.clamp(sc[1] / 480, 0.7, 0.9) else math.clamp(sc[1] / 1150, 0.62, 1.05)
				check(s ~= nil and body.Size.X.Offset * k <= sc[1], name .. "a card fits between the edges", body.Size.X.Offset * k)
				local foot = body.Position.Y.Scale * full + body.Position.Y.Offset - (full - sc[2])
				local keys = sc[2] - hud.m - 132
				if sc[3] == "touch" then
					local _, mid = CombatHud.jumpButton(V2(sc[1], sc[2]))
					keys = sc[2] + mid.Y + CombatHud.TOUCH.lock.tall[2] - CombatHud.TOUCH.lock.tall[3] / 2
				end
				check(foot <= keys, name .. "and stands over the keys, not on them", math.floor(foot) .. " of " .. math.floor(keys))
			end
			-- (SKIP: its corner at the bottom is Roblox's own JUMP button on a phone)
			local function lbl(): any
				local l = h.wrap(R.Instance.new("TextButton"))
				l.Size = R.UDim2.fromOffset(130, 44)
				return l
			end
			local u = { skip = lbl(), hint = lbl() }
			Cine.sayHow(u, sc[3])
			local y = u.skip.Position.Y.Scale * full + u.skip.Position.Y.Offset - 44 * u.skip.AnchorPoint.Y
			check(if sc[3] == "touch" then y + 44 <= full * 0.1 and u.hint.Text == "tap" else y >= full - 60, name .. "SKIP keeps off the JUMP button", y)
			cam.ViewportSize = was
			wait(1)
		end

		-- the right edge, all of it at once
		local Strings = h.require(client.UI.StringsHud)
		local screen = h.wrap(R.Instance.new("Frame")) -- (as large as the screen it stands for)
		screen.Name, screen.Size, screen.Parent = "Screen", R.UDim2.fromOffset(sc[1], sc[2]), sg
		wait(0.05)
		Strings.start({ gui = screen, size = V2(sc[1], sc[2]), hud = function() end, input = function()
			return sc[3]
		end })
		local at = { { "hits", hud.combo, 56 }, { "the string", hud.string, 18 }, { "a combo's name", hud.comboName, 18 }, { "the bonus note", hud.note, if hud.wide then 16 else 32 } }
		local last, lastName, clear = -1e9, "", true
		local function row(what: string, y0: number, y1: number)
			if y0 < last - 1.5 then
				clear = false
				check(false, name .. what .. " lies on " .. lastName, y0 .. " < " .. last)
			end
			last, lastName = y1, what
		end
		for _, r in at do
			local f = r[2]
			local mid = f.Position.Y.Scale * hud.h + f.Position.Y.Offset
			local y0 = mid - r[3] * f.AnchorPoint.Y
			row(r[1], y0 * hud.scale, (y0 + r[3]) * hud.scale)
		end
		local side = screen.Strings.Side
		row("what comes next", side.Position.Y.Scale * sc[2] + side.Position.Y.Offset, side.Position.Y.Scale * sc[2] + side.Position.Y.Offset + 28)
		check(clear, name .. "the count, the string, a combo's name, the note and what comes next have a row each")

		-- (its gui is taller than the fight's, by the game's top bar: the row steps down with it)
		local before = side.Position.Y.Scale * sc[2] + side.Position.Y.Offset
		screen.Size = R.UDim2.fromOffset(sc[1], sc[2] + 58)
		wait(0.05)
		Strings.start({ gui = screen, size = V2(sc[1], sc[2] + 58), hud = function()
			return hud
		end, input = function()
			return sc[3]
		end })
		side = screen.Strings:FindFirstChild("Side")
		check(math.abs(side.Position.Y.Scale * (sc[2] + 58) + side.Position.Y.Offset - 58 - before) < 2, name .. "under the top bar too", side.Position.Y.Offset .. ", was " .. before)

		-- a line somebody says (with no results over it: behind those nothing is said, see below)
		hud:closeSummary()
		hud:say({ who = "", line = "The Gate is cleared. The boss's chest is yours. EXIT takes you out.", tone = "good" })
		filming = true
		hud:step(0.1)
		check(not hud.spoken.frame.Visible, name .. "a line waits while GATE CLEARED is up")
		filming = false
		hud:step(0.1)
		check(hud.spoken ~= nil and hud.spoken.frame.Visible, name .. "and comes after it")
		if hud.wide then
			local sp = hud.spoken.frame.Position.Y.Offset
			local keys = hud.strip.Position.Y.Offset - hud.strip.Size.Y.Offset
			check(sp <= keys - 6 - 18, name .. "above the keys and what a Monarch gathers over them", sp .. " and " .. keys)
		end
		sg:Destroy()
	end

	print("7. what your own Hunter just did, and what lies on the floor")
	do
		World.clear()
		cam.CFrame = R.CFrame.new(0, 6, 18)
		World.mine(V3(0, 3, 0), "DODGED", R.Color3.new(1, 1, 1))
		local high, n = 0, 0
		for i = 1, 27 do
			World.step(1 / 30)
			n = 0
			for _, a in root:GetChildren() do
				local g = a:FindFirstChildOfClass("BillboardGui")
				if g and g.Enabled then
					n += 1
					high = math.max(high, g.StudsOffset.Y)
				end
			end
			if i == 15 then
				check(n == 1, "DODGED is there for half a second")
			end
		end
		check(n == 0 and high < 1.6, "at your shoulder, and gone in under a second", high)
		World.clear()
		local from_ = string.find(live, "local function hideTaken()", 1, true) or 1
		local part = string.sub(live, from_, from_ + 2400)
		check(string.find(part, 'FindFirstChild("DropLabel")', 1, true) ~= nil and string.find(part, 'not took(c, "TakenBy") and (not bossUp', 1, true) ~= nil, "a crystal's name goes when it is yours, and while a boss is up")
	end

	print("8. your own back, zeros, and what waits for what")
	do
		local MonsterAnim = h.require(client.MonsterAnim)
		local body_ = R.Instance.new("Model")
		local coat, kit = R.Instance.new("Part"), R.Instance.new("Part")
		coat.LocalTransparencyModifier, kit.LocalTransparencyModifier = 0, 1
		coat.Parent, kit.Parent = body_, body_
		local head = V3(0, 5, 0)
		local function at(far: number, scene: boolean?): number
			for _ = 1, 40 do
				MonsterAnim.own(body_, V3(0, 5, far), if scene then nil else head)
			end
			return coat.LocalTransparencyModifier
		end
		check(at(12) == 0 and at(7) == 0, "your Hunter is whole where the camera usually is")
		-- (half seen, skin is drawn over the clothes before it: "it happens if u zoom in")
		local most = 0
		for far = 12, 2, -0.5 do
			most = math.max(most, at(far))
		end
		check(most == 0 and kit.LocalTransparencyModifier == 1, "and whole however near it comes, what is hidden stays hidden", most)
		check(at(3.6, true) == 0, "a scene has them whole")
		coat.LocalTransparencyModifier = 0.7 -- (a scene puts back what it found)
		check(at(12) == 0, "and they are whole after it, whatever it put back", coat.LocalTransparencyModifier)

		World.clear()
		cam.CFrame = R.CFrame.new(0, 6, 18)
		for _ = 1, 6 do
			World.damage({ at = V3(0, 3, 0), amount = 0, mine = true, crit = true })
			World.damage({ at = V3(0, 3, 0), amount = 0, mine = false })
			World.step(1 / 30)
		end
		local said, n = nil, 0
		for _, a_ in root:GetChildren() do
			local g = a_:FindFirstChildOfClass("BillboardGui")
			if g and g.Enabled then
				n += 1
				said = g:FindFirstChildWhichIsA("TextLabel", true).Text
			end
		end
		check(n == 1 and said == "NO DAMAGE", "one that can't be hurt says so once, no row of zeros", tostring(n) .. " " .. tostring(said))
		-- (its name over it, and on its plate while it is your target: said once)
		do
			local foes = {}
			for i = 1, 2 do
				local m = h.wrap(R.Instance.new("Model"))
				local hrp = h.wrap(R.Instance.new("Part"))
				hrp.Name, hrp.CFrame, hrp.Parent = "HumanoidRootPart", R.CFrame.new(i * 5, 3, 0), m
				local g = h.wrap(R.Instance.new("BillboardGui"))
				g.Name, g.Enabled, g.Parent = "GoalLabel", true, hrp
				foes[i] = { m = m, g = g }
			end
			World.mark(foes[1].m, false)
			local first = foes[1].g.Enabled == false and foes[2].g.Enabled == true
			World.mark(foes[2].m, true)
			local second = foes[1].g.Enabled == true and foes[2].g.Enabled == false
			World.mark(nil)
			check(first and second and foes[2].g.Enabled == true, "a target's name is on its plate, not over it too, and back when you look away")
			-- (two Throwers one behind the other: one word over the other)
			local list = {}
			for i = 1, 2 do
				local g = foes[i].g
				g.Size, g.StudsOffsetWorldSpace = R.UDim2.fromOffset(140, 18), V3(0, 4, 0)
				local t = h.wrap(R.Instance.new("TextLabel"))
				t.Text, t.Parent = "Thrower", g
				list[i] = g
			end
			local function apart(x2: number): string
				World.apart(list, function(at: any)
					return if at.X < 7 then V3(400, 200, 40) else V3(x2, 206, 20), true
				end)
				return tostring(list[1].Enabled) .. " " .. tostring(list[2].Enabled)
			end
			local over, by = apart(430), apart(520)
			check(over == "false true" and by == "true true", "two names in one line: the nearer one's is read, both again side by side", over .. ", " .. by)
			World.mark(foes[2].m, false)
			local plate = apart(430)
			World.mark(nil)
			check(plate == "true false", "one whose name is on your plate doesn't hide another's", plate)
		end
		World.clear()
		for _ = 1, 4 do
			World.mine(V3(0, 3, 0), "DODGED")
			World.step(1 / 30)
		end
		local dodged = 0
		for _, a_ in root:GetChildren() do
			local g = a_:FindFirstChildOfClass("BillboardGui")
			dodged += if g and g.Enabled then 1 else 0
		end
		check(dodged == 1, "one roll through four arrows says DODGED once", dodged)
		World.clear()
		-- (a big one staggered twice in a row had STAGGERED under STAGGERED; another one, further off, has its own)
		local function words(): number
			local n = 0
			for _, a_ in root:GetChildren() do
				local g = a_:FindFirstChildOfClass("BillboardGui")
				n += if g and g.Enabled then 1 else 0
			end
			return n
		end
		World.word(V3(0, 3, 0), "STAGGERED")
		World.step(1 / 30)
		World.word(V3(1, 3, 1), "STAGGERED")
		World.step(1 / 30)
		local one = words()
		World.word(V3(30, 3, 0), "STAGGERED")
		World.step(1 / 30)
		check(one == 1 and words() == 2, "a word is not said twice over the same foe while it hangs there", one .. ", " .. words())
		World.clear()

		local sg = h.wrap(R.Instance.new("ScreenGui"))
		sg.Name = "WaitsTest"
		sg.Parent = h.gui
		local hud = CombatHud.new(sg, { screen = V2(390, 786), input = "touch" })
		hud:setVisible(true)
		hud:setIdentity({ rank = 5, class = "tanker", name = "Tester" })
		hud:setVitals({ hp = 80, maxHp = 100, mana = 5, manaMax = 111, guardLeft = 0, guardTime = 3 })
		hud:setWay("Grudge", 3, 100, true)
		check(hud.extras.Position.Y.Offset >= hud.guard.track.Position.Y.Offset + 6 + 15, "a Tanker's MP LOW stands under the word GUARD, not in it", hud.extras.Position.Y.Offset .. " and " .. hud.guard.track.Position.Y.Offset)
		hud:setDungeon({ id = 1, state = "boss", rank = 5, kind = "raid", title = "Gate", room = { index = 9, count = 9, kind = "boss", name = "Boss", left = 3, total = 6 }, boss = { name = "The Winter Regent", hp = 50, maxHp = 100, phase = 1, phases = 4 } }, true)
		hud:got({ money = 5, crystals = 2, total = { money = 5, crystals = 2 } })
		hud:step(0.1)
		check(hud.picks.root.Visible and #hud.picks.lines == 2, "what you pick up shows")
		wait(0.05)
		local before = #hud:titles()
		hud:setParty({ { name = "Mina", rank = 3, class = "tanker", hp = 20, maxHp = 100 }, { name = "Tobin", rank = 3, class = "healer", hp = 90, maxHp = 100 } })
		wait(0.05)
		local plates = hud:titles()
		check(#plates == before + 1, "no blow's number is born on your party's plates or the Gate's", #plates .. " for " .. before)
		local first = hud.party:FindFirstChild("Member")
		local bar = first and first:FindFirstChild("Health")
		check(bar ~= nil and bar.Size.Y.Offset >= 5, "a friend's health is thick enough to read", bar and bar.Size.Y.Offset)
		hud:say({ who = "", line = "It calls six of its own out of the walls." })
		hud:step(0.1)
		hud:step(0.1)
		check(not hud.picks.root.Visible, "it waits while something is said there, on a phone, at a boss")
		for _ = 1, 40 do
			hud:step(0.1)
		end
		check(hud.spoken == nil and (hud.picks.root.Visible and #hud.picks.lines == 2), "and shows after it")
		local open = true
		hud.sayAt = function()
			if open then
				return R.UDim2.new(0.5, 0, 0, 620), V2(0.5, 0)
			end
			return nil
		end
		hud:say({ who = "This Gate", line = "Two places: the way in is tunnels bored through sand by something enormous.", tone = "info" })
		hud:step(0.1)
		hud:step(0.1)
		check(hud.spoken ~= nil and not hud.spoken.frame.Visible, "a line waits while the power cards are open: the only room left is the thumb's buttons")
		open = false
		hud:step(0.1)
		hud:step(0.1)
		check(hud.spoken ~= nil and hud.spoken.frame.Visible, "and is said once you have picked")
		-- (down: the plate has the middle of the screen for itself)
		do
			local was = hud.s.dungeon
			local d = table.clone(was)
			d.state, d.down, d.downLeft = "fight", true, 40
			hud:hush()
			hud:say({ who = "This Gate", line = "Fierce: Monsters hit harder, but go down faster.", tone = "info" })
			hud:setDungeon(d)
			hud:setLying({ left = 40, total = 40, hope = true })
			local tip = hud.spoken
			hud:say({ who = "", line = "The roof is coming down where you stand. It isn't choosy about who it lands on.", tone = "danger" })
			check(tip == nil and hud.spoken == nil and #(hud.saying or {}) == 0, "no tip about the fight is said to somebody who is down")
			hud:say({ who = "Mina", line = "Stay with me. Don't you dare close your eyes on me now.", tone = "party" })
			hud:step(0.1)
			wait(0.05)
			local plate, said = hud.downPlate, hud.spoken.frame
			local tall = plate.AbsoluteSize.Y / math.max(0.01, hud.scale or 1)
			check(plate.Visible and hud.downGive.Visible and said.AnchorPoint.Y == 0 and said.Position.Y.Scale == plate.Position.Y.Scale and said.Position.Y.Offset >= plate.Position.Y.Offset + math.max(150, tall), "what is said while you're down is under the plate, not on GIVE UP", said.Position.Y.Offset .. " for " .. tall)
			check(CombatHud.foesLeft(d) and not CombatHud.foesLeft(nil), "a hall with foes in it keeps the power cards small")
			d = table.clone(d)
			d.state = "cleared"
			check(not CombatHud.foesLeft(d), "a cleared one doesn't")
			hud:setLying(nil)
			hud:hush()
			hud:setDungeon(was)
			local Rings = h.require(client.DownRings)
			local mine, theirs = h.wrap(R.Instance.new("Part")), h.wrap(R.Instance.new("Part"))
			mine:SetAttribute("Downed", h.service("Players").LocalPlayer.UserId)
			theirs:SetAttribute("Downed", 77)
			local a, b = Rings.add(mine), Rings.add(theirs)
			check(a.gui.Enabled == false and b.gui.Enabled ~= false, "no clock over yourself, one over a friend")
			Rings.rings[mine], Rings.rings[theirs] = nil, nil
		end
		-- (what is said has the time to be read: a hall cleared fast said four things in two seconds)
		do
			hud:hush()
			local function pass(s: number)
				for _ = 1, math.floor(s / 0.05 + 0.5) do
					hud:step(0.05)
				end
			end
			local function now(): string
				return if hud.spoken then hud.spoken.line.Text else ""
			end
			hud:say({ who = "", line = "5 in a row! You run faster while it lasts.", minor = true })
			pass(0.2)
			local LEADER = "Their leader is down: now the rest take more damage. Look for the crown."
			hud:say({ who = "", line = LEADER, tone = "good" })
			pass(0.2)
			check(now() == LEADER, "a small word gives way to one that matters", now())
			hud:say({ who = "Wave 2 of 2", line = "More of them pour in!", tone = "danger" })
			hud:say({ who = "", line = "7 in a row! You run faster while it lasts.", minor = true })
			pass(1)
			hud:say({ who = "", line = "All of them draw at once: step between the rings.", tone = "danger" })
			pass(0.6)
			check(now() == LEADER, "a line stays up as long as it takes to read", now())
			pass(1.4)
			check(string.find(now(), "draw at once", 1, true) ~= nil, "then the newest of what waited, for that is what to do now", now())
			pass(2.4)
			check(now() == "" or string.find(now(), "draw at once", 1, true) ~= nil, "and what is over by then is not said late", now())
			hud:hush()
			hud:say({ who = "", line = "A raised shield takes half of a light blow. Use a heavy one, or hit it from behind.", tone = "info" })
			for _ = 1, 12 do
				hud:hit(1)
				pass(0.2)
			end
			check(string.find(now(), "raised shield", 1, true) ~= nil, "a lesson said once in a life stays through the blows", now())
			hud:hush()
			hud:say({ who = "Mina", line = "Did you hear that?" })
			hud:say({ who = "Tobin", line = "Behind the wall. Two of them." })
			hud:say({ who = "Mina", line = "Then we go in quietly." })
			pass(1.4)
			local second = now()
			pass(1.6)
			check(string.find(second, "Behind", 1, true) ~= nil and string.find(now(), "quietly", 1, true) ~= nil, "what people say to each other keeps its order", second .. " / " .. now())
			local isScene, on = hud.scene, false
			hud.scene = function()
				return on
			end
			for i, early in { true, false } do
				hud:hush()
				hud:say({ who = "", line = "It's bleeding already.", tone = "danger" })
				pass(if early then 0.3 else 1.8)
				on = true
				pass(0.5)
				local hid = hud.spoken == nil or not hud.spoken.frame.Visible
				on = false
				pass(0.2)
				check(hid and (hud.spoken ~= nil) == early, if early then "a line a scene cut off is said after it" else "one that was read by then doesn't come back", now())
			end
			hud.scene = isScene
			-- (the results are up: nothing is said behind their plate)
			hud:hush()
			hud:say({ who = "", line = "The Gate is cleared. EXIT takes you out.", tone = "good" })
			hud:summary({ id = "said", state = "won", title = "E-rank Gate", rank = 1 })
			local behind = hud.spoken ~= nil
			hud:say({ who = "", line = "The boss's chest is yours.", tone = "good" })
			hud:say({ who = "Mina", line = "We did it!", tone = "party" })
			pass(0.6)
			behind = behind or hud.spoken ~= nil
			hud:closeSummary()
			pass(0.3)
			check(not behind and string.find(now(), "We did it", 1, true) ~= nil, "no line behind the results; somebody's own words come after them", now())
			hud:hush()
		end
		-- (a move that waits for its second press: its word on its own rim, clear of the buttons beside it)
		hud:setAgain("E", 2, "RETURN")
		local u = hud.slotUi.E
		check(u.again.Visible and not u.cost.Visible, "a move that waits says so where its cost was")
		local up = u.again.Position.Y.Scale * u.size + u.again.Position.Y.Offset - u.again.Size.Y.Offset / 2
		check(up > u.size / 2 and u.again.Size.X.Offset <= u.size + 12, "on its own button, not under the next one", up .. " of " .. u.size)
		hud:setAgain("E", 0)
		check(u.cost.Visible, "and its cost is back after")
		hud:setTarget({ name = "Armored Lizardman Shaman", hp = 40, maxHp = 100, rank = 3 })
		check(#hud.targetName.Text * hud.targetName.TextSize * 0.58 <= hud.target.Size.X.Offset - 22 + 6, "a long name fits a phone's plate", hud.targetName.TextSize)
		hud:setTarget(nil)
		-- (the bonus you hold and an answer to a press: one line, one at a time, and the bonus comes back)
		hud:hit(1)
		hud:setNote("Bonus: Falling Star", 20)
		hud:tell("Too fast: press as the blow lands.", "warning")
		check(string.find(hud.note.Text, "Too fast", 1, true) ~= nil, "why a press went wrong takes the quiet line")
		for _ = 1, 30 do
			hud:hit(1)
			hud:step(0.1)
		end
		check(string.find(hud.note.Text, "Falling Star", 1, true) ~= nil and hud.note.Visible, "and your bonus comes back after it", hud.note.Text)
		sg:Destroy()
	end
	print("9. somebody new: where to go, and what their hands learn")
	do
		local Of = h.require(h.serverRoot.HunterLive.WayMark).of
		local none = function()
			return nil
		end
		local D = { groupLine = none, forkLine = none }
		local V3 = R.Vector3
		local hall = { state = "wait", kind = "halls", layout = { center = V3.new(0, 1, -80), near = V3.new(0, 1, -40), floorY = 0 } }
		local inst: any = { at = 2, state = "cleared", rooms = { {}, hall } }
		local way = Of(D, inst, "me", hall)
		check(way and way.word == "NEXT HALL" and way.at[3] == -40, "a cleared hall: the way in to the next one", way and way.word)
		check(Of({ groupLine = none, forkLine = function()
			return "Two ways"
		end }, inst, "me", hall) == nil, "two ways on: nothing points at one of them")
		hall.state, inst.state = "active", "room"
		check(Of(D, inst, "me", hall) == nil, "a hall with something to fight: nothing")
		hall.task = { id = "pup", moundAt = V3.new(12, 0, -90) }
		check((Of(D, inst, "me", hall) or {}).word == "DIG HERE", "the pup's hall: the mound it smells")
		-- (the second cage stood in an empty hall, and nothing said so)
		hall.task = { id = "captives", cages = { { at = V3.new(5, 0, -60), done = true }, { at = V3.new(30, 0, -90) } } }
		local cage = Of(D, inst, "me", hall) or {}
		check(cage.word == "FREE THEM" and cage.at[1] == 30, "cages: the one nobody has opened yet", cage.word)
		hall.task = { id = "hoard", taken = 1, to = V3.new(0, 0, -110), piles = { { at = V3.new(5, 0, -60), taken = true }, { at = V3.new(9, 0, -70) } } }
		check(Of(D, inst, "me", hall) == nil, "a pile taken: more, or the door? theirs to pick")
		hall.task.taken = 2
		check((Of(D, inst, "me", hall) or {}).word == "GET OUT", "all of it taken: the door")
		hall.task = { id = "pup", moundAt = V3.new(12, 0, -90), over = true }
		check(Of(D, inst, "me", hall) == nil, "dug up: nothing")
		inst.done, inst.state = true, "won"
		inst.exitGate = { Position = V3.new(0, 6, -120) }
		inst.chests = { { big = true, opened = {}, model = { Parent = true }, body = { Position = V3.new(8, 2, -100) } } }
		check((Of(D, inst, "me", hall) or {}).word == "CHEST", "won: the boss's chest first")
		inst.chests[1].opened.me = true
		check(Of(D, inst, "me", hall).at[3] == -120, "then the way out")
		-- drawn: at your feet and at the place, a moment after there is nothing here, and gone when you are nearly there
		local W = h.require(h.clientRoot.WayMark)
		local me = h.wrap(R.Instance.new("Part"))
		me.CFrame = R.CFrame.new(0, 3, 0)
		local function go(s: number, o: any)
			o.root = me
			for _ = 1, math.ceil(s / 0.05) do
				W.step(0.05, o)
			end
		end
		go(0.5, { on = true, way = way })
		check(W.st.folder == nil, "a moment to look round first")
		go(1.6, { on = true, way = way })
		check(W.st.folder ~= nil and W.st.board.Enabled and W.st.word.Text == "NEXT HALL  40 m", "then arrowheads at your feet and a mark at the place", W.st.word and W.st.word.Text)
		-- (the mark steps aside at the edge of the picture and before the plates in its corners, on every screen)
		do
			local Slots = h.require(h.clientRoot.HudSlots)
			local a, b = W.push(640, 300, 20, 1280, 720)
			check(a == 0 and b == 0, "in the open it stands where the place is")
			local bad = {}
			for _, v in { { 1280, 720 }, { 1920, 1080 }, { 1024, 768 }, { 844, 390 }, { 390, 844 }, { 360, 640 } } do
				local places = Slots.reserved(v[1], v[2], true, false)
				for x = 1, v[1], 12 do
					for y = 1, v[2] * 0.75, 12 do
						local dx, dy = W.push(x, y, 20, v[1], v[2])
						local nx, ny = x + dx, y + dy
						for _, name in { "self", "tracker", "party" } do
							local r = places[name]
							if r and nx + 70 > r.x and nx - 70 < r.x + r.w and ny + 22 > r.y and ny - 22 < r.y + r.h then
								table.insert(bad, string.format("%dx%d at %d %d: over %s", v[1], v[2], x, y, name))
							end
						end
						if nx < 70 or nx > v[1] - 70 then
							table.insert(bad, string.format("%dx%d at %d %d: cut off", v[1], v[2], x, y))
						end
					end
				end
			end
			check(#bad == 0, "the way's mark never lies over a plate and is never cut off", #bad .. ": " .. tostring(bad[1]))
			a, b = W.push(1300, 300, 20, 1280, 720)
			check(a == 0 and b == 0 and W.push(12, 300, -3, 1280, 720) == 0, "out of the picture it is left alone")
		end
		me.CFrame = R.CFrame.new(0, 3, -28)
		go(1, { on = true, way = way })
		check(W.st.folder == nil, "nearly there: gone")
		me.CFrame = R.CFrame.new(0, 3, 0)
		go(2.5, { on = true, foe = V3.new(60, 3, 0) })
		check(W.st.folder ~= nil and not W.st.board.Enabled, "the last foes are far: only the way to them")
		go(1, { on = false, foe = V3.new(60, 3, 0) })
		check(W.st.folder == nil, "a scene, or down: gone")
		-- a desk or a banner you can walk through was the whole picture: seen through while it stands in between (ClearView)
		local Clear = h.require(h.clientRoot.ClearView)
		local ws = h.service("Workspace")
		local function add(class: string, name: string, under: any): any
			local x = h.wrap(R.Instance.new(class))
			x.Name = name
			x.Parent = under
			return x
		end
		local hall1 = add("Model", "Hall", add("Model", "Dungeon_test", add("Folder", "Dungeons", ws)))
		hall1:SetAttribute("Kind", "halls")
		local function thing(name: string, size: any, at: any, solid: boolean?): any
			local p = add("Part", name, hall1)
			p.Size, p.CFrame, p.CanCollide, p.LocalTransparencyModifier = size, R.CFrame.new(at), solid == true, 0
			return p
		end
		local board = thing("Board", V3.new(8, 6, 0.3), V3.new(0, 5, 8))
		local beside, behind = thing("Crane", V3.new(3, 3, 3), V3.new(9, 4, 8)), thing("Stand", V3.new(3, 3, 3), V3.new(0, 3, -8))
		local pillar, rug = thing("Pillar", V3.new(3, 12, 3), V3.new(0, 6, 9), true), thing("Rug", V3.new(20, 0.1, 20), V3.new(0, 0.05, 6))
		local cage = thing("GoalCage", V3.new(6, 0.5, 6), V3.new(0, 6.4, 10))
		cage.Parent = hall1.Parent -- (a goal's own things stand beside the halls, not in them)
		local lens = ws.CurrentCamera
		local was = lens.CFrame
		local function look(from: any, to: any): any
			local back = (from - to).Unit
			local right = V3.new(0, 1, 0):Cross(back).Unit
			return R.CFrame.fromMatrix(from, right, back:Cross(right), back)
		end
		lens.CFrame = look(V3.new(0, 7, 14), V3.new(0, 4.4, 0))
		for _ = 1, 10 do
			Clear.step(0.05, { on = true, to = { V3.new(0, 4.4, 0) } })
		end
		check(board.LocalTransparencyModifier > 0.8, "a board between the camera and you is seen through", tostring(board.LocalTransparencyModifier))
		check(cage.LocalTransparencyModifier > 0.8, "and the roof of a captive's cage")
		check(beside.LocalTransparencyModifier == 0 and behind.LocalTransparencyModifier == 0 and pillar.LocalTransparencyModifier == 0 and rug.LocalTransparencyModifier == 0,
			"what stands beside or behind you, a pillar and the floor are as they were")
		lens.CFrame = look(V3.new(14, 7, 0), V3.new(0, 4.4, 0))
		for _ = 1, 14 do
			Clear.step(0.05, { on = true, to = { V3.new(0, 4.4, 0) } })
		end
		check(board.LocalTransparencyModifier == 0, "and whole again once you see past it", tostring(board.LocalTransparencyModifier))
		lens.CFrame = was
		Clear.step(0.05, { on = false, to = {} })
		hall1.Parent.Parent:Destroy()
		-- the first fight's lesson: three things, each ticked off by doing it
		local Tips = h.require(h.clientRoot.UI.FirstTips)
		local pg = h.service("Players").LocalPlayer:WaitForChild("PlayerGui")
		local function find(name: string): any
			return pg:FindFirstChild(name, true)
		end
		local sg = h.wrap(R.Instance.new("ScreenGui"))
		sg.Parent = h.service("Players").LocalPlayer:WaitForChild("PlayerGui")
		local keys = {}
		for i, name in { "Do_attack", "Do_heavy", "Do_dodge" } do
			local b = h.wrap(R.Instance.new("TextButton"))
			b.Name, b.Size, b.Position = name, R.UDim2.fromOffset(70, 28), R.UDim2.fromOffset(80 + 80 * i, 600)
			b.Parent = sg
			keys[name] = b
		end
		wait(0.1)
		local uses, fight, saved = {}, true, {}
		local said, taken, red = false, false, false
		Tips.stop()
		Tips.start({ seen = {}, seenAt = function()
			return true
		end, on = function()
			return true
		end, save = function(id: string)
			saved[id] = true
		end, find = function(name: string)
			return keys[name]
		end, key = function(what: string)
			return if what == "dash" then "SHIFT" else "K"
		end, facts = function()
			return { city = true, gate = true, fight = fight, said = said, taken = taken, red = red, uses = uses, life = { age = 12, licensed = true } }
		end })
		local function line(): string
			wait(0.6)
			local p = find("Tip")
			return p and p.Line.Text or "-"
		end
		check(string.find(line(), "1/3  Left click", 1, true) ~= nil, "first: hit it", line())
		check(Tips.lessonTop() ~= nil, "and it says where it stands, so spoken lines stay off it")
		said = true
		wait(0.4)
		local tip = find("Tip")
		check(tip ~= nil and not tip.Visible, "somebody speaks: it steps aside, one voice at a time")
		said = false
		wait(0.4)
		check(tip ~= nil and tip.Visible and tip.Parent ~= nil, "and is back when they are done")
		uses.attack = 2
		check(string.find(line(), "2/3  Now right click", 1, true) ~= nil, "done: the next thing, at once", line())
		fight = false
		check(string.find(line(), "2/3", 1, true) ~= nil and not saved.tipFight, "between two waves it stays", line())
		uses.heavy = 1
		line()
		check(find("Tip") ~= nil and not find("Tip").Visible and Tips.lessonTop() == nil, "the dash: not a word while nothing on the floor is red")
		red = true
		check(string.find(line(), "SHIFT", 1, true) ~= nil and find("Tip").Visible, "a blow is marked at your feet: the dash, by the key that is on the screen", line())
		red = false
		check(string.find(line(), "SHIFT", 1, true) ~= nil and find("Tip").Visible, "and it stays long enough to read")
		-- (the Gate opens a new move, DungeonLesson: that has the hall, and this goes on in the next fight)
		taken = true
		wait(0.6)
		check(find("Tip") == nil and not saved.tipFight, "a new move to try has the hall to itself")
		taken, fight = false, true
		wait(6.5)
		red = true
		check(string.find(line(), "3/3", 1, true) ~= nil and find("Tip").Visible, "then it goes on where it was", line())
		uses.dodge = 1
		check(string.find(line(), "That's it", 1, true) ~= nil, "all three: a word of praise", line())
		wait(3)
		check(find("Tip") == nil and saved.tipFight == true, "and it never comes again")
		Tips.stop()
		-- (a lesson of the Gate's own waits meanwhile, somebody's words don't)
		local hud = CombatHud.new(sg, {})
		local top: number? = 500
		hud.lessonTop = function()
			return top
		end
		hud:say({ who = "", line = "Something in here carries the key." })
		check(hud.spoken == nil, "one thing to learn at a time")
		hud:say({ who = "Mina", line = "Behind you!", tone = "party" })
		check(hud.spoken ~= nil, "what somebody says is said")
		-- (it had its place over a lesson that wasn't there: right across you and what you fought)
		hud:setVisible(true)
		wait(0.1)
		local wide = hud.wide
		hud.wide = true
		hud:placeSaid()
		local over = hud.spoken.frame.Position.Y
		hud.lessonTop = function()
			return top, false
		end
		hud:placeSaid()
		local low = hud.spoken.frame.Position.Y
		hud.wide = wide
		check(over.Scale == 0 and (low.Scale ~= 0 or low.Offset ~= over.Offset), "over the lesson while it is up, in its own place once that has stepped aside", tostring(over) .. " / " .. tostring(low) .. " of " .. tostring(hud.root.AbsoluteSize) .. " at " .. tostring(hud.root.AbsolutePosition))
		-- ({E}: your own key; a phone's buttons have no letters, and an E there is a rank)
		local was = CombatHud.BINDS.keys.E
		CombatHud.BINDS.keys.E = "V"
		local touch, input = hud.touch, hud.input
		hud.touch, hud.input = false, "keys"
		local keys = hud:keyed("{E} breaks their aim")
		hud.touch, hud.input = true, "touch"
		local thumb = hud:keyed("{E} breaks their aim")
		hud.touch, hud.input = touch, input
		CombatHud.BINDS.keys.E = was
		check(keys == "V breaks their aim" and thumb == "MOVE breaks their aim", "a line names the key you chose, or the phone's button", keys .. " / " .. thumb)
		-- (a move that opens at the end of this very hall was "NEXT GATE" on its key, and in the line when you pressed it)
		hud:setBar({ slots = {}, opens = { R = "NEXT GATE", T = "GATE 4" } })
		local before = hud:opensAt("R")
		hud:setDungeon({ id = 1, state = "active", opens = true, rank = 1, title = "A Gate", objective = "Clear the room" }, true)
		local words = h.require(h.sharedRoot.Hunter.Abilities).opensLine("R", "THIS GATE")
		check(before == "NEXT GATE" and hud:opensAt("R") == "THIS GATE" and hud:opensAt("T") == "GATE 4" and string.find(words, "in this Gate", 1, true) ~= nil, "a move that opens in this Gate says so", tostring(before) .. ", " .. tostring(hud:opensAt("R")) .. ", " .. words)
		check(hud.slotUi.R == nil or hud.slotUi.R.cost.Text == "THIS GATE", "on its key too", hud.slotUi.R and hud.slotUi.R.cost.Text)
		hud:setDungeon(nil)
		top = nil
		hud:hush(true)
		check(hud.spoken ~= nil, "the hall is clear: somebody's words are said to the end")
		hud:hush()
		hud:say({ who = "", line = "It ran into the wall and is stuck. Hit it now!", tone = "good" })
		for _ = 1, 16 do
			hud:step(0.1)
		end
		hud:hush(true)
		check(hud.spoken == nil, "and what was said about the fight goes with it")
		sg:Destroy()
	end
	do
		-- a wide ring of your own on the floor is a thin line with a color: near-white and a stud wide it was a hoop over half the picture
		local Ship = h.require(h.clientRoot.FxShipped)
		local c = Ship.ringHue(R.Color3.new(0.94, 0.96, 1), true)
		local deep = math.max(c.R, c.G, c.B) - math.min(c.R, c.G, c.B)
		check(deep > 0.3 and Ship.THIN <= 0.4 and Ship.ringHue(R.Color3.new(1, 0.4, 0.1), true) == R.Color3.new(1, 0.4, 0.1), "a wide ring on the floor: thin, and in your class's color", string.format("%.2f", deep))
		-- a good last blow never wipes the picture out (brightness 0.55 on a light floor: a white sheet with buttons on it)
		local Fx = h.require(h.clientRoot.CombatFx)
		Fx.impactFrame("white")
		local g = h.service("Lighting"):FindFirstChild("CombatFxImpact")
		local function shown(c: number): number
			return (c - 0.5) * (1 + g.Contrast) + 0.5 + g.Brightness
		end
		check(g ~= nil and g.Contrast > 0.2 and shown(0.75) < 1 and shown(0.35) < 0.4 and shown(0.35) > 0.15, "the frame of a great blow: brighter where it is light, and you still see it", g and string.format("%.2f and %.2f", shown(0.75), shown(0.35)) or "nothing")
	end
	do
		-- what a hall's own things wear goes where they go. (It was laid where they were made: every tree and heap of
		-- gold beside a ride stood in one pile on its deck, and a great bell swung unseen under one that hung still)
		local WK = h.require(h.sharedRoot.Hunter.WorldKit)
		local T = h.require(h.clientRoot.DungeonShow).tools
		local had = WK.ready()
		local on = {}
		if not had then
			WK.useSolids({ layProp = function(_: any, o: any)
				table.insert(on, o.weldTo or false)
				return 1
			end }, setmetatable({}, { __index = function()
				return {}
			end }))
		end
		local f = T.folder(nil, "dressed")
		for _, role in { "tree_dead", "hoard_pile", "bell_great", "rock_mass" } do
			table.clear(on)
			local p = T.part(f, "Thing", V3(9, 24, 9), R.CFrame.new(0, 40, 0), R.Color3.fromRGB(90, 70, 50), R.Enum.Material.Wood)
			T.dress(p, role)
			local loose = 0
			for _, c in p:GetChildren() do
				if c:IsA("BasePart") then
					local w = c:FindFirstChildOfClass("WeldConstraint")
					table.insert(on, w and not c.Anchored and w.Part0 or false)
				end
			end
			for _, to in on do
				loose += if to == p then 0 else 1
			end
			check(#on > 0 and loose == 0 and p.Anchored, "what a moving thing wears hangs on it: " .. role, #on .. " meshes, " .. loose .. " loose, anchored " .. tostring(p.Anchored))
		end
		f:Destroy()
		if not had then
			WK.useSolids(nil, nil)
		end
	end
end

Harness.run(body, h, nil, 400)
for _, e in h.errors do
	check(false, "no error on the way", e)
end
print(if failures == 0 then "fight_screen_check: all good" else string.format("fight_screen_check: %d failed", failures))
process.exit(if failures == 0 then 0 else 1)
