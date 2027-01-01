--[[
	WHAT THE PLAYER SEES OF THE DUNGEON BENEATH THAT ISN'T THE PLACE OR THE FIGHT (docs/DUNGEON_BENEATH.md):
	  1. the gate that comes out of the wall (client/Beneath/GateScene): three heaves, never back again, its wheels and its
	     writing after that, no more parts than a phone can bear, and all of it gone when you have left; also where no
	     mesh can be made
	  2. what THE SYSTEM writes (client/Beneath/Panel): every letter there in the end, never wider than the screen, a warning
	     goes before what was said earlier, and nothing stays when the fight is over
		lune run tests/beneath_screen_check [phone]
]]
local process = require("@lune/process")
local Rig = require("../tools/ui/rig")
local Loader = require("./loader")
local DEVICE = process.args[1] or "pc"
local h = Rig.boot(DEVICE, { pack = "BitLeveling" })
local fails, finished = 0, false
local function check(ok: any, what: string, detail: any?)
	fails += if ok then 0 else 1
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end
local function plain(rich: string): (string, number)
	local gone = 0
	for bit in string.gmatch(rich, '<font transparency="1">(.-)</font>') do
		gone += #(string.gsub(string.gsub(bit, "&%a+;", "x"), " ", ""))
	end
	local s = string.gsub(string.gsub(rich, "</?font[^>]*>", ""), "&%a+;", "x")
	return s, gone
end

local function main()
	local World = Loader.globals.game:GetService("Workspace")
	local me = Loader.globals.game:GetService("Players").LocalPlayer
	local V3, CF = h.roblox.Vector3, h.roblox.CFrame
	local B = h.clientRoot.Beneath
	local Gate, Panel, Words = h.require(B.GateScene), h.require(B.Panel), h.require(h.sharedRoot.Beneath.Words)

	-- ── the letters ──
	local text = Words.POWERS.replicate[1]
	for _, t in { 0, 0.3, 0.7, 1.1, 3 } do
		local s = plain(Panel.spell(text, t))
		check(#s == #text, string.format("at %.1f s every letter has its place", t), #s .. " of " .. #text)
	end
	local _, gone0 = plain(Panel.spell(text, 0))
	local s1, gone1 = plain(Panel.spell(text, Panel.long(text) + 0.1))
	check(gone0 > #text * 0.7 and gone1 == 0 and s1 == text, "they come one by one, and then it says what it says", s1)
	local _, gone2 = plain(Panel.spell(text, 4, Panel.GOES))
	check(gone2 >= #(string.gsub(text, " ", "")) - 1, "and it goes", gone2)
	local rot = plain(Panel.spell(text, 4, nil, 0.3, 5))
	local wrong = 0
	for i = 1, #text do
		wrong += if string.sub(rot, i, i) ~= string.sub(text, i, i) then 1 else 0
	end
	check(wrong >= 4 and wrong <= #text * 0.55, "broken, about a third of them are wrong", wrong)
	check(string.find(Panel.spell("A < B & C", 9), "&lt;", 1, true) ~= nil and string.find(Panel.spell("A < B & C", 9), "&amp;", 1, true) ~= nil, "signs the screen would misread are written safely")
	for _, v in { { 1920, 1080 }, { 1366, 768 }, { 844, 390 }, { 667, 375 }, { 390, 844 } } do
		for id, w in Words.POWERS do
			local size, small, wide = Panel.sizes(v[1], v[2], #w[1])
			if size < 9 or wide > v[1] or small < 14 then
				check(false, string.format("%s fits on %dx%d", id, v[1], v[2]), size .. ", " .. wide)
			end
		end
	end

	-- ── what is said, in what order ──
	local function gui(): any
		return me.PlayerGui:FindFirstChild("SystemPanel")
	end
	Panel.on({ cue = "sysLearned", line = string.format(Words.LEARNED, "FIRST STRIKE") })
	h.wait(0.3)
	check(gui() ~= nil and gui().Enabled == true and string.find(Panel.state.title or "", "FIRST STRIKE") ~= nil, "a move it knows is named", Panel.state.title)
	Panel.on({ cue = "sysPower", title = Words.POWERS.execution[1], line = Words.POWERS.execution[2] })
	h.wait(0.5)
	check(Panel.state.title == Words.POWERS.execution[1] and Panel.state.hint == Words.POWERS.execution[2], "a warning goes first, with what to do", Panel.state.title)
	h.wait(0.5)
	local hint = gui().Hint
	check(hint.Visible and hint.TextTransparency < 0.1, "what to do can be read within a second", hint.TextTransparency)
	h.wait(7)
	check(Panel.state.title == nil and gui().Enabled == false, "and then the screen is free again", Panel.state.title)
	Panel.on({ cue = "sysLand", who = "sentinel" })
	Panel.on({ cue = "sysLand", who = "judicator" })
	h.wait(0.5)
	local first = Panel.state.title
	h.wait(2.6)
	check(first == "THE SENTINEL" and Panel.state.title == "THE JUDICATOR", "two guardians land at once: one name after the other", tostring(first) .. ", " .. tostring(Panel.state.title))
	Panel.on({ cue = "sysFailure" })
	local seen = {}
	for _ = 1, 90 do
		h.wait(0.1)
		if Panel.state.title then
			seen[Panel.state.title] = true
		end
	end
	check(seen[Words.FAILURE[1]] and seen[Words.FAILURE[2]] and seen[Words.FAILURE[3]] and Panel.state.broken, "its failure is written whole")
	Panel.on({ cue = "sysHush", on = true })
	h.wait(0.6)
	check(gui().Enabled and gui().Hush.Visible, "while your skills are shut off it says so")
	Panel.on({ cue = "sysHush", on = false })
	h.wait(0.3)
	check(not gui().Enabled, "and no longer")
	Panel.on({ cue = "sysPower", title = "X", line = "Y" })
	Panel.on({ cue = "film", name = "SystemEnd" })
	h.wait(0.2)
	check(gui() == nil, "a film clears it away")

	-- ── the gate ──
	local was, top = -1, 0
	local smooth = true
	for i = 0, 200 do
		local out, wheels, lit = Gate.pose(i / 20)
		smooth = smooth and out >= was and out <= 1 and wheels >= 0 and wheels <= 1 and lit >= 0 and lit <= 1
		was, top = out, math.max(top, out)
	end
	local o1, w1, l1 = Gate.pose(0.5)
	local o2, w2, l2 = Gate.pose(7.5)
	check(smooth and top == 1, "it comes out of the wall and never goes back in")
	check(o1 == 0 and w1 == 0 and l1 == 0 and o2 == 1 and w2 > 0 and l2 == 1, "nothing of it moves before the wall cracks; in the end it stands, lit, and its wheels still turn")
	local cam = World.CurrentCamera
	local at = CF.lookAt(V3.new(500, 20, 500), V3.new(500, 20, 600))
	cam.CFrame = CF.lookAt(V3.new(500, 30, 560), V3.new(500, 40, 500))
	for _, q in { { "high", 90 }, { "low", 60 } } do
		Gate.level = q[1]
		Gate.open({ at = { at:GetComponents() }, wide = 31, high = 50, secs = 7.5 })
		h.wait(1)
		local f = World:FindFirstChild("BeneathGate")
		check(f ~= nil, q[1] .. ": it is there")
		if not f then
			continue
		end
		h.wait(7)
		local n, lo, hi, solid, inside = 0, nil, nil, 0, 0
		for _, p in f:GetChildren() do
			if p:IsA("BasePart") then
				n += 1
				solid += if p.CanCollide or not p.Anchored or p.CanQuery or p.CanTouch then 1 else 0
				if p.Name ~= "Dust" and p.Name ~= "Lamp" then
					lo = if lo then lo:Min(p.Position) else p.Position
					hi = if hi then hi:Max(p.Position) else p.Position
				end
				inside += if p.Position.Y < 19 then 1 else 0
			end
		end
		check(n >= 20 and n <= q[2], string.format("%s: %d parts", q[1], n))
		check(solid == 0, "nobody is pushed or caught by it", solid)
		check(hi and hi.Y < 20 + 50 * 1.02 and lo.Y > 19 and inside == 0, "it stands on the floor and under the roof", lo and lo.Y .. " to " .. hi.Y)
		check(hi and hi.X - lo.X < 50, "no wider than the wall", hi and hi.X - lo.X)
		local moved = 0
		local before = {}
		for _, p in f:GetChildren() do
			before[p] = p:IsA("BasePart") and p.CFrame
		end
		h.wait(1)
		for p, cf in before do
			moved += if cf and p.Parent and math.acos(math.clamp(p.CFrame.UpVector:Dot(cf.UpVector), -1, 1)) > 0.01 then 1 else 0
		end
		check(moved >= 3, "its wheels turn", moved)
		Gate.on({ cue = "still" })
		h.wait(3)
		local lit = 0
		for _, p in f:GetChildren() do
			local l = p:FindFirstChildOfClass("PointLight")
			lit += if l and l.Brightness > 0.01 then 1 else 0
		end
		check(lit == 0, "stone again: its light is out")
		cam.CFrame = CF.lookAt(V3.new(5000, 30, 560), V3.new(500, 40, 500))
		h.wait(9)
		check(World:FindFirstChild("BeneathGate") == nil and not Gate.state.on, "you are far away: it is taken down")
		cam.CFrame = CF.lookAt(V3.new(500, 30, 560), V3.new(500, 40, 500))
	end
	finished = true
end

Rig.run(h, function()
	xpcall(main, function(e)
		check(false, "the test ran", debug.traceback(tostring(e), 2))
	end)
end)
print(if fails == 0 and finished then "beneath_screen_check (" .. DEVICE .. "): all good" elseif finished then string.format("beneath_screen_check (%s): %d failed", DEVICE, fails) else "beneath_screen_check (" .. DEVICE .. "): STOPPED before its end, " .. fails .. " failed")
process.exit(if fails == 0 and finished then 0 else 1)
