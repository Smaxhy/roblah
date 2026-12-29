--[[
	THE HALVES THAT STOOD EMPTY, AND THE LAST SCENE:
		lune run tests/filled_steps_check            a computer, a phone, a phone held flat
		lune run tests/filled_steps_check -- --device flat

	The creator's CLASS, WHEN and TALENT and the first year's news had nothing in their lower half, and a
	life ended with a body on its side on black. FAILS when one of these steps shows nothing under its own
	choices, when the last scene has no place, still shows you when the fate comes up, says nothing about
	the life, or has words or its card outside the screen.
]]
local process = require("@lune/process")
local args = {}
for i, a in process.args do
	if string.sub(a, 1, 2) == "--" then
		args[string.sub(a, 3)] = process.args[i + 1] or true
	end
end
if not args.device then
	local bad = false
	for _, d in { "pc1366", "phone", "flat" } do
		if not process.exec("lune", { "run", "tests/filled_steps_check", "--", "--device", d }, { stdio = "inherit" }).ok then
			bad = true
		end
	end
	print(if bad then "\nfilled_steps_check FAILED" else "\nfilled_steps_check: nothing stands half empty")
	process.exit(if bad then 1 else 0)
end

process.env.RIG_REAL = "1" -- (heights that follow what is in them are measured)
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"
local device: any = if args.device == "flat" then { name = "flat", width = 844, height = 390, inset = 58, touch = true, keyboard = false, mouse = false } else args.device
local h = Rig.boot(device, { pack = "BitLeveling" })
local fails, checks, finished = 0, 0, false
local function check(ok: any, what: string, detail: any?)
	checks += 1
	fails += if ok then 0 else 1
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end
local function state(name: string): any
	for _, s in States.list do
		if s.name == name then
			return s
		end
	end
	error("no state " .. name)
end
local function words(root: any): { any }
	local out = {}
	for _, o in root:GetDescendants() do
		if o:IsA("TextLabel") and #o.Text > 1 and o.TextTransparency < 0.9 then
			table.insert(out, o)
		end
	end
	return out
end
local W, H = h.device.width, h.device.height
local function outside(o: any): string?
	local px, py = h.pixels(o)
	local p, s = h.roblox.Vector2.new(px, py), o.AbsoluteSize
	return if p.X < -2 or p.Y < -2 or p.X + s.X > W + 2 or p.Y + s.Y > H + 2 then string.format("%s at %d,%d is %d x %d on %d x %d", o.Name, p.X, p.Y, s.X, s.Y, W, H) else nil
end

print("filled_steps_check on " .. h.device.name)
local ok0, err0 = pcall(Rig.run, h, function()
	for _, n in { "title", "menu", "creator" } do
		state(n).run(h)
		h.wait(0.4)
	end
	for _, step in { { "creator-when", "YearLine", 6 }, { "creator-class", "ClassHelp", 6 }, { "creator-family" }, { "creator-talent-ready" }, { "creator-talent", "TalentKinds", 8 } } do
		state(step[1]).run(h)
		h.wait(0.6)
		if step[2] then
			local f = h.find(step[2])
			local n = f and #words(f) or 0
			check(n >= step[3] and f.AbsoluteSize.Y > 90, step[1] .. ": something that helps you choose stands under it", f and (n .. " lines, " .. f.AbsoluteSize.Y .. " px") or "nothing")
		end
	end
	-- (every year to be born in moves the marks, none of them out of the line)
	h.press("Tab_when")
	h.wait(0.5)
	for _, id in { "any", "first_gen", "gate_year", "under" } do
		h.press("Era_" .. id)
		h.wait(0.5)
		local f = h.find("YearLine")
		local bad = nil
		if f then
			local x0, x1 = f.AbsolutePosition.X, f.AbsolutePosition.X + f.AbsoluteSize.X
			for _, o in words(f) do
				if o.AbsolutePosition.X < x0 - 1 or o.AbsolutePosition.X + o.AbsoluteSize.X > x1 + 1 then
					bad = o.Name .. ": " .. o.Text
				end
			end
		end
		check(f ~= nil and not bad, "born " .. id .. ": its years stand on the line", bad or "no line")
	end
	h.press("Tab_talent")
	h.wait(0.5)
	for _, n in { "birth", "opening", "tutorial", "new-news" } do
		state(n).run(h)
		h.wait(0.5)
	end
	check(h.find("Picture_1") ~= nil and h.find("Picture_3") ~= nil, "the first year's news shows the world you were born into")
	h.closeSheets()
	h.clearPending()

	-- the last scene, step by step
	h.admin({ op = "stat", stat = "age", value = 34 })
	h.clearPending()
	h.admin({ op = "kill" })
	h.wait(1)
	local life = h.state.life
	local layer = h.ctx.cinemaLayer
	h.vtask.spawn(function()
		h.ui("DeathScene").play(h.ctx, layer, { life = life, cause = "A Gate broke open on the way home, and there were people behind them", lantern = nil })
	end)
	h.wait(2.2)
	local place = h.find("Place")
	check(place and place:FindFirstChildWhichIsA("ViewportFrame") ~= nil, "the last scene has a place")
	local you = place and place:FindFirstChild("You")
	check(you and you.ImageTransparency < 0.05 and #you:GetDescendants() > 20, "you sit in it")
	check(h.find("Fallen") == nil, "nobody lies on the ground")
	h.waitFor(function()
		return h.has("FateReveal")
	end, 14, "no fate")
	h.wait(1.3)
	check(you and you.ImageTransparency > 0.95, "your place is empty when the fate comes up", you and you.ImageTransparency)
	local said = h.find("Said")
	local line = said and said:FindFirstChild("Words")
	check(line and (string.find(line.Text, "34 years", 1, true) or string.find(line.Text, "alive because of you", 1, true)), "a few words about the life", line and line.Text)
	local card = h.find("FateReveal")
	local bad = outside(card)
	for _, o in words(said) do
		bad = bad or outside(o)
	end
	check(not bad, "its card and its words are on the screen", bad)
	check(said.AbsolutePosition.Y + said.AbsoluteSize.Y <= card.AbsolutePosition.Y + 1, "the words stand over the card, not on it", string.format("%d, card at %d", said.AbsolutePosition.Y + said.AbsoluteSize.Y, card.AbsolutePosition.Y))
	h.wait(4)
	check(not h.has("DeathScene"), "and it goes by itself")
	-- (a press ends it at once)
	h.vtask.spawn(function()
		h.ui("DeathScene").play(h.ctx, layer, { life = life, cause = "Old age, in their own bed", lantern = nil })
	end)
	h.wait(0.8)
	h.press("DeathScene")
	h.wait(2.2)
	check(not h.has("DeathScene"), "a press ends it")
	finished = true
end, nil, 900)
check(ok0 and finished, "the check ran to the end", err0)
for _, e in h.errors do
	if string.sub(e, 1, 9) ~= "warning: " then
		check(false, "no error in the console", string.sub(e, 1, 300))
		break
	end
end
print(string.format("filled_steps_check (%s): %s", h.device.name, if fails == 0 then "all " .. checks .. " checks passed" else fails .. " of " .. checks .. " FAILED"))
process.exit(if fails == 0 then 0 else 1)
