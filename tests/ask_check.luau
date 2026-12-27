--[[
	ASKING THE SERVER, the one way for every window (client/Net; UI/Kit: Kit.ask, Kit.guard).
		lune run tests/ask_check [-- --device phone]
	The owner: "alot of guis are empty", "guis that fail loading". A real server takes ONE question of a
	player at a time and eight in a second (server/init), and its answers take a moment, so two windows
	that ask at once get in each other's way; offline an answer was there at once and nobody saw it.
	1. THE LINE: many questions at once on such a server: every one gets its answer, none of them hears
	   "Slow down a little.", and one the server never answers holds up nobody for good.
	2. A PAGE THAT ASKS: the shapes of what is coming at once, no words before six seconds, then a line
	   with TRY AGAIN, then what the server said; TRY AGAIN brings it; a late answer is still shown; the
	   last good one is there at once the next time; a page that is gone hears nothing.
	3. A WINDOW that never got anything (Kit.guard) says the same things at the same times.
]]
local process = require("@lune/process")
local device = "pc1366"
for i, a in process.args do
	if a == "--device" then
		device = process.args[i + 1]
	end
end
process.env.RIG_REAL = "1"
local Rig = require("../tools/ui/rig")
local h = Rig.boot(device, { pack = "BitLeveling" })
local fails, checks, finished = 0, 0, false
local function check(ok: any, what: string, detail: any?)
	checks += 1
	if not ok then
		fails += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end

local ok, err = pcall(Rig.run, h, function()
	local Kit = h.ui("Kit")
	local Net = h.require(h.clientRoot.Net)
	local spawn, wait, clock = h.vtask.spawn, h.vtask.wait, h.now

	-- ── a server as it really is ──
	local function server(o: any): any
		local s: any = { busy = false, start = -10, count = 0, turned = 0, slowed = 0, asked = {} }
		s.InvokeServer = function(_: any, action: string, _payload: any?)
			table.insert(s.asked, action)
			wait(o.line or 0.08) -- (the way there)
			local now = clock()
			if now - s.start > 1 then
				s.start, s.count = now, 0
			end
			s.count += 1
			local answer: any
			if s.count > 8 then
				s.slowed += 1
				answer = { ok = false, error = "Slow down a little." }
			elseif s.busy then
				s.turned += 1
				answer = { ok = false, error = "Still working on your last move." }
			else
				s.busy = true
				local how = o.take
				local t = if type(how) == "function" then how(action) else how or 0.2
				if t == math.huge then
					-- (a handler that never comes back: the server lets others in after half a minute)
					h.vtask.delay(30, function()
						s.busy = false
					end)
					while true do
						wait(1000)
					end
				end
				wait(t)
				s.busy = false
				answer = { ok = true, for_ = action }
			end
			wait(o.line or 0.08) -- (and the way back)
			return answer
		end
		return s
	end

	print("\nthe line")
	for _, n in { 3, 12 } do
		local s = server({ take = 0.2 })
		local got, first = {}, clock()
		for i = 1, n do
			spawn(function()
				local r = Net.ask(s, "ask" .. i)
				got[i] = r
			end)
		end
		local by = clock() + 14
		while clock() < by do
			local c = 0
			for _ in got do
				c += 1
			end
			if c == n then
				break
			end
			wait(0.05)
		end
		local good, own = 0, true
		for i = 1, n do
			if got[i] and got[i].ok then
				good += 1
				own = own and got[i].for_ == "ask" .. i
			end
		end
		check(good == n and own, string.format("%d questions at once: each one gets its own answer", n), string.format("%d of %d after %.1f s", good, n, clock() - first))
		check(s.slowed == 0, string.format("%d at once: the server never says \"Slow down a little.\"", n), s.slowed .. " times")
	end
	do
		local s = server({ take = function(action: string)
			return if action == "hangs" then math.huge else 0.2
		end })
		local a, b = nil, nil
		spawn(function()
			a = Net.ask(s, "hangs")
		end)
		wait(0.3)
		spawn(function()
			b = Net.ask(s, "after it")
		end)
		wait(40)
		check(a ~= nil and a.ok == false and a.late, "a question that never gets an answer ends as \"the server is slow\"", a and a.error)
		check(b ~= nil and b.ok == false and type(b.error) == "string", "one behind it isn't left waiting for good", b and b.error)
		check(s.slowed == 0, "and nobody asked too often meanwhile", s.slowed)
		local c = nil
		spawn(function()
			c = Net.ask(s, "later")
		end)
		wait(3)
		check(c and c.ok, "the server is back: the next question is answered", c and c.error)
	end

	-- ── a page that asks ──
	print("\na page that asks (Kit.ask)")
	local gui = h.Instance and h.Instance.new("ScreenGui") or Kit.new("ScreenGui", {})
	gui.Name = "AskCheck"
	gui.Parent = h.playerGui or h.wrap(h.realPlayerGui)
	local function page(): any
		return Kit.new("Frame", { Name = "Page", Size = UDim2 and UDim2.fromOffset(400, 400) or nil, Parent = gui }, { Kit.list(6) })
	end
	local function words(root: any): string
		local out = {}
		for _, d in root:GetDescendants() do
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" and d.Visible then
				table.insert(out, d.Text)
			end
		end
		return table.concat(out, " · ")
	end
	local function has(root: any, name: string): any
		return root:FindFirstChild(name, true)
	end
	local function press(root: any)
		h.fire(has(root, "TryAgain"), "Activated")
	end
	local function show(host: any): (any) -> ()
		return function(data)
			for _, c in host:GetChildren() do
				if c:IsA("GuiObject") then
					c:Destroy()
				end
			end
			Kit.new("TextLabel", { Name = "Real", Text = tostring(data), Parent = host })
		end
	end
	do
		local host, answer = page(), nil
		Kit.ask({ parent = host, shape = "rows", ask = function()
			while answer == nil do
				wait(0.1)
			end
			return answer
		end, show = show(host) })
		check(has(host, "Coming") and words(host) == "", "at once: the shapes of what is coming, and no words", words(host))
		wait(3)
		check(has(host, "Coming") and not has(host, "TryAgain"), "three seconds: still only the shapes")
		wait(3.4)
		check(has(host, "Coming") and has(host, "TryAgain") and #words(host) > 10, "six seconds: a line says so, with TRY AGAIN, over the shapes", words(host))
		answer = "the list"
		wait(0.5)
		check(has(host, "Real") and has(host, "Real").Text == "the list" and not has(host, "Coming") and not has(host, "TryAgain"), "the answer comes late: it is shown, and nothing else stays", words(host))
	end
	do
		local host, n = page(), 0
		Kit.ask({ parent = host, shape = "cards", ask = function()
			n += 1
			if n == 1 then
				return nil, "The clerk is out."
			end
			return "now"
		end, show = show(host) })
		wait(0.1)
		check(string.find(words(host), "The clerk is out.", 1, true) and has(host, "TryAgain"), "a \"no\": what the server said, with TRY AGAIN", words(host))
		press(host)
		wait(0.2)
		check(has(host, "Real") and has(host, "Real").Text == "now", "TRY AGAIN brings it", words(host))
	end
	do
		local host, n = page(), 0
		Kit.ask({ parent = host, ask = function()
			n += 1
			if n == 1 then
				while true do
					wait(100)
				end
			end
			return "second"
		end, show = show(host) })
		wait(Kit.LOST_AFTER + 4)
		check(has(host, "Failed") and has(host, "TryAgain") and not has(host, "Coming"), "no answer ever: it says that it didn't load", words(host))
		press(host)
		wait(0.2)
		check(has(host, "Real"), "and TRY AGAIN brings it", words(host))
	end
	do
		local host, n = page(), 0
		Kit.ask({ parent = host, ask = function()
			n += 1
			error("broken on purpose " .. n)
		end, show = show(host) })
		wait(0.2)
		check(has(host, "TryAgain"), "asking breaks: the page says so, with TRY AGAIN", words(host))
	end
	do
		local first = page()
		Kit.ask({ parent = first, key = "kept", ask = function()
			return "old news"
		end, show = show(first) })
		wait(0.1)
		first:Destroy()
		local host = page()
		local seen = {}
		Kit.ask({ parent = host, key = "kept", ask = function()
			wait(2)
			return "new news"
		end, show = function(data, old)
			table.insert(seen, data .. (if old then " (old)" else ""))
			show(host)(data)
		end })
		check(seen[1] == "old news (old)" and not has(host, "Coming"), "the last good answer is shown at once the next time", seen[1])
		wait(2.3)
		check(seen[2] == "new news" and has(host, "Real").Text == "new news", "and the new one takes its place", seen[2])
		local other = page()
		Kit.ask({ parent = other, key = "kept", ask = function()
			return nil, "No."
		end, show = show(other) })
		wait(0.1)
		check(has(other, "Real") and has(other, "TryAgain"), "the new one doesn't come: the old one stays, and says that it is from before", words(other))
		local whose = Kit.whose
		Kit.whose = function()
			return "another life"
		end
		local new = page()
		Kit.ask({ parent = new, key = "kept", ask = function()
			wait(1)
			return "x"
		end, show = show(new) })
		check(has(new, "Coming") ~= nil and not has(new, "Real"), "another life doesn't see this one's page")
		Kit.whose = whose
	end
	do
		local host, told = page(), 0
		Kit.ask({ parent = host, ask = function()
			wait(1)
			return "x"
		end, show = function()
			told += 1
		end })
		host:Destroy()
		local e0 = #h.errors
		wait(9)
		check(told == 0 and #h.errors == e0, "a page that was closed meanwhile hears nothing, and nothing breaks", tostring(h.errors[e0 + 1]))
	end

	-- ── a window that never got anything ──
	print("\na window (Kit.guard)")
	do
		local w = Kit.window({ parent = gui, name = "Quiet", title = "Quiet", layer = false })
		local again = 0
		w.guard.retry = function()
			again += 1
		end
		wait(0.5)
		local g = w.frame:FindFirstChild("Guard")
		check(g and has(g, "Coming"), "half a second: the shapes of what is coming")
		wait(6.2)
		g = w.frame:FindFirstChild("Guard")
		check(g and has(g, "Coming") and has(g, "TryAgain"), "six seconds: TRY AGAIN over them", g and words(g))
		press(g)
		wait(1)
		check(again == 1, "it asks again in the same window", again)
		g = w.frame:FindFirstChild("Guard")
		check(g and has(g, "Coming"), "and waits again")
		wait(Kit.LOST_AFTER + 1)
		g = w.frame:FindFirstChild("Guard")
		check(g and not has(g, "Coming") and has(g, "Failed"), "nothing comes: it says so", g and words(g))
		Kit.new("TextLabel", { Name = "Real", Text = "here it is", Parent = w.body })
		wait(1.5)
		check(w.frame:FindFirstChild("Guard") == nil, "something to look at: the words step aside")
		w.close()
	end
	do
		local w = Kit.window({ parent = gui, name = "Own", title = "Own words", layer = false })
		Kit.note(w.body, "Loading the board...", 1)
		wait(6.6)
		check(has(w.body, "TryAgain"), "a page with waiting words of its own gets the line too", words(w.body))
		for _, c in w.body:GetChildren() do
			if c:IsA("GuiObject") and c.Name ~= "Slow" then
				c:Destroy()
			end
		end
		Kit.new("TextLabel", { Name = "Real", Text = "here it is", Parent = w.body })
		wait(1.5)
		check(not has(w.body, "TryAgain"), "and loses it when the page is there", words(w.body))
		w.close()
	end
	finished = true
end, nil, 4000)
if not ok or not finished then
	check(false, "the check ran to the end", err)
	for i = math.max(1, #h.errors - 2), #h.errors do
		print("        " .. string.sub(tostring(h.errors[i]), 1, 600))
	end
end
if fails > 0 then
	print(string.format("\nask_check: %d of %d FAILED", fails, checks))
	process.exit(1)
end
print(string.format("\nask_check: all %d checks passed", checks))
