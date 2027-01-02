--!nocheck
--[[
	THE LINEUP BY HAND (client/UI/Barrow): the real window, its buttons pressed as quick as fingers go, against a
	server that takes a second for each answer and keeps the rules of Hunter/Graves (the real server behind the same
	presses: tools/ingame/scenes/raised_lineup; its own side: tests/raised_keep_check).
	  1. ADD six times in a row: each shows at once, all six arrive, each asked once, the page is never built anew
	  2. full, and too many bosses: a plain sentence and who makes way; nobody is replaced without being named
	  3. FILL; a double tap; LET GO; the page shut with presses still on their way
	  4. no answer: the page goes back to what is really so
	Run: lune run tests/raised_press_check
]]
local process = require("@lune/process")
local Rig = require("../tools/ui/rig")
local failed = 0
local function check(ok, name, extra)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if extra ~= nil then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
end
local function play(device)
	print(device)
	local h = Rig.boot(device, { pack = "BitLeveling", seed = 7 })
	Rig.run(h, function(h)
		h.wait(1)
		local Graves = h.require(h.sharedRoot.Hunter.Graves)
		local layer = h.wrap(h.roblox.Instance.new("ScreenGui"))
		layer.Parent = h.gui
		local k = { list = {}, line = {} }
		for i, kind in { "orc", "high_orc", "lizardman", "grave_knight", "lich", "stone_giant", "hollow_king", "bone_drake", "harpy" } do
			table.insert(k.list, { id = i, k = kind, r = if i == 9 then 1 else 5, n = "N" .. i, g = if i >= 5 and i <= 8 then (if i == 5 then 1 else 2) else nil, s = 1, kills = 0 })
		end
		local places, asked, toasts, dead = 6, {}, {}, false
		local function view()
			local list = {}
			for _, e in k.list do
				table.insert(list, { id = e.id, kind = e.k, was = e.n, name = e.n, rank = e.r, great = e.g, kills = 0, grade = 0, mp = 1 })
			end
			return { list = list, line = table.clone(k.line), places = places, mostPlaces = 6, greats = Graves.greats(places), rank = 6, slots = 12, now = {}, mp = 0 }
		end
		local function call(_, o)
			if o.op then
				table.insert(asked, o.op .. tostring(o.id or ""))
			end
			h.wait(1)
			if dead then
				return { ok = false, error = "The server is slow right now. Try again.", late = true }
			end
			local ok, why = true, nil
			if o.op == "in" then
				ok, why = Graves.put(k, o.id, places, o.out)
			elseif o.op == "out" then
				ok = Graves.take(k, o.id, places)
			elseif o.op == "fill" then
				local n
				n, why = Graves.fill(k, places, 6)
				ok = n > 0
			elseif o.op == "free" then
				Graves.take(k, o.id)
				table.remove(k.list, table.find(k.list, Graves.of(k, o.id)))
			end
			return { ok = ok, error = why, graves = view() }
		end
		local B = h.ui("Barrow")
		local function open()
			h.vtask.spawn(function()
				B.open({ gui = layer, call = call, toast = function(t)
					table.insert(toasts, t)
				end })
			end)
			h.wait(2)
		end
		local function button(id, name)
			return h.find("Raised_" .. id):FindFirstChild(name, true)
		end
		local function press(id, name)
			h.press(button(id, name))
		end
		local function shown()
			local out = {}
			for i = 1, 6 do
				table.insert(out, (string.gsub(h.find("Place" .. i):FindFirstChild("Title").Text, "N", "")))
			end
			return table.concat(out, ",")
		end
		local function real()
			return table.concat(k.line, ",")
		end
		open()
		-- 1
		local first = h.find("Raised_1")
		first:SetAttribute("Same", true)
		for i = 1, 6 do
			press(i, "Go")
			h.wait(0.05)
		end
		check(shown() == "1,2,3,4,5,6" and #k.line < 6, "ADD six times in a third of a second: the page shows all six at once", shown() .. " / server so far: " .. #k.line)
		local w1 = button(1, "Out")
		check(w1.Visible and not button(1, "Go").Visible and button(7, "Go").Visible, "their buttons say TAKE OUT, the others ADD")
		h.wait(8)
		check(real() == "1,2,3,4,5,6" and table.concat(asked, " ") == "in1 in2 in3 in4 in5 in6", "and the server got each of them, once", table.concat(asked, " "))
		check(h.find("Raised_1"):GetAttribute("Same") == true and h.has("Barrow") and #toasts == 0, "the page is still open and was never built anew")
		-- 2: full (1,2,3,4 + 5,6 great)
		press(9, "Go")
		h.wait(0.2)
		local words = h.find("Words")
		check(words and string.find(words.Text, "Your lineup is full. Who makes way for N9?", 1, true) ~= nil and real() == "1,2,3,4,5,6", "full: it says so and asks who makes way", words and words.Text)
		h.press(h.find("Place1"):FindFirstChild("Hit"))
		h.wait(1.5)
		check(real() == "9,2,3,4,5,6", "the one you name makes way", real())
		press(7, "Go")
		h.wait(0.2)
		h.press(h.find("Place2"):FindFirstChild("Hit"))
		h.wait(1.5)
		check(real() == "9,7,3,4,5,6", "a third boss goes in for somebody else: three great ones together", real())
		press(8, "Go")
		h.wait(0.2)
		words = h.find("Words")
		check(words and string.find(words.Text, "Only 3 guardians or bosses fit in your lineup. Who makes way for N8?", 1, true) ~= nil, "a fourth: it says why not", words and words.Text)
		h.press(h.find("Place3"):FindFirstChild("Hit"))
		h.wait(1.5)
		check(real() == "9,7,3,4,5,6" and string.find(toasts[#toasts] or "", "Only 3", 1, true) ~= nil, "an ordinary one can't make way for it, and it says so", toasts[#toasts])
		h.press("Cancel")
		h.wait(0.2)
		local bar = h.realPlayerGui:FindFirstChild("Swap", true)
		check(bar == nil or not bar.Visible, "CANCEL: nothing happened")
		-- 3
		press(9, "Out")
		h.press(h.find("Place1"):FindFirstChild("Hit")) -- (who moved up: the 7)
		h.press(h.find("Place1"):FindFirstChild("Hit")) -- (the second tap of a double tap)
		h.wait(0.1)
		check(shown() == "3,4,5,6,Free,Free", "out, and a double tap takes one, not two", shown())
		h.press("Fill")
		h.wait(0.1)
		check(shown() == "3,4,5,6,7,1" or shown() == "3,4,5,6,8,1", "FILL: the strongest that fit into the two free places", shown())
		local said = shown()
		h.wait(5)
		check(real() == said, "and the server says the same", real())
		h.press("Fill")
		h.wait(0.2)
		check(toasts[#toasts] == "Your lineup is full.", "FILL with nothing free says why", toasts[#toasts])
		press(9, "Free")
		h.wait(0.1)
		press(9, "Free")
		h.wait(2)
		check(not h.has("Raised_9") and #k.list == 8 and h.has("Raised_1"), "LET GO twice: gone, the rest is there")
		press(1, "Out")
		press(3, "Out")
		B.close()
		h.wait(4)
		check(#k.line == 4, "two presses and the page shut at once: both still arrive", real())
		-- 4
		open()
		dead = true
		local before = real()
		press(1, "Go")
		h.wait(0.1)
		local at = shown()
		dead = true
		h.wait(1.2)
		dead = false
		h.wait(3)
		check(at ~= shown() and real() == before and string.find(toasts[#toasts] or "", "slow", 1, true) ~= nil, "no answer: it says so, and the page shows what is really so", shown())
		-- a lower rank: fewer places, and from which rank on
		B.close()
		h.wait(1)
		places, k.line = 3, { 1 }
		open()
		local function says(i)
			return h.find("Place" .. i):FindFirstChild("Says").Text
		end
		check(string.find(says(4), "C-rank", 1, true) and string.find(says(5), "A-rank", 1, true) and string.find(says(6), "S-rank", 1, true), "the shut places name the rank they open at", says(4) .. ", " .. says(5) .. ", " .. says(6))
		B.close()
	end)
end
play(process.args[1] or "pc")
if not process.args[1] then
	local r = process.exec("lune", { "run", "tests/raised_press_check", "phone" }, { stdio = "inherit" })
	failed += if r.ok then 0 else 1
end
print(if failed == 0 then "raised_press_check: all held" else "raised_press_check: " .. failed .. " FAILED")
process.exit(if failed == 0 then 0 else 1)
