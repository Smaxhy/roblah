--!nocheck
--[[
	WHAT THE SYSTEM WRITES (docs/DUNGEON_BENEATH.md): its own interface, in the fight. It never speaks. No window, no box:
	letters that come one by one, a thin line over and under them, and under that in the game's own plain letters what to do
	about it (shared/Beneath/Words). The films write in the same hand (client/Films/Lettering).

		sysPower { title, line? }     one of its powers            sysLearned { line }    it has seen a move too often
		sysLand { who }               a guardian is down           sysFailure             from here on its letters go wrong
		quest { say }                 the hidden quest, in the middle of any Gate (say: whose words, "QUEST" or "QUEST_BOSS")
		sysHush { on }                your skills are shut off: said small over your keys for as long as that lasts

		Panel.spell(text, t, left, rot, seed) -> rich text     the letters at second t; left: seconds it has been going;
		                                     rot: the share of letters that are wrong (no Roblox in it: tests/beneath_screen_check)
		Panel.state { title, hint, queue, broken, hushed }
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Beneath")
local Words = require(Shared:WaitForChild("Words")) :: any

local Panel = {}
local max, min, clamp, floor = math.max, math.min, math.clamp, math.floor
local rgb = Color3.fromRGB

Panel.LETTER, Panel.WRONG, Panel.GOES = 0.028, 0.05, 0.25 -- seconds: each letter, how long it is a wrong one, all of it gone
Panel.Y = 0.265 -- of the screen's height: the middle of its words
local PALE, VIOLET, LINE, DARK = rgb(232, 238, 255), "a884ff", rgb(206, 220, 250), rgb(8, 8, 16)
local ODD = { "X", "7", "/", "\\", "|", "-", "+", "&lt;", "&gt;", "#" }

Panel.state = { title = nil, hint = nil, queue = {}, broken = false, hushed = false }
local S = Panel.state

-- ═════ THE LETTERS ═════
local function odd(i: number, seed: number): string
	local s = math.sin(i * 12.9898 + seed * 78.233) * 43758.5453
	return ODD[floor((s - floor(s)) * #ODD) + 1]
end
local function safe(c: string): string
	return if c == "<" then "&lt;" elseif c == ">" then "&gt;" elseif c == "&" then "&amp;" else c
end
function Panel.long(text: string): number
	return #text * Panel.LETTER + Panel.WRONG
end
function Panel.spell(text: string, t: number, left: number?, rot: number?, seed: number?): string
	local out, n = {}, #text
	local tick = floor(t * 20) + (seed or 0)
	local hide = if left then clamp(left / Panel.GOES, 0, 1) * n / 2 else 0
	local state: string? = nil
	local function to(s: string?)
		if s ~= state then
			if state then
				table.insert(out, "</font>")
			end
			if s then
				table.insert(out, if s == "gone" then '<font transparency="1">' else '<font color="#' .. VIOLET .. '">')
			end
			state = s
		end
	end
	for i = 1, n do
		local c = string.sub(text, i, i)
		local age = t - (i - 1) * Panel.LETTER
		local wrong = false
		if c ~= " " then
			if age < 0 or (left and (i <= hide or i > n - hide)) then
				to("gone")
			elseif left or age < Panel.WRONG then
				wrong = true
			elseif rot and rot > 0 then
				local s = math.sin(i * 91.7 + tick * 37.3) * 9871.13
				wrong = s - floor(s) < rot
			end
			if wrong then
				to("odd")
			elseif state == "odd" or (state == "gone" and age >= 0 and not left) then
				to(nil)
			end
		end
		table.insert(out, if wrong then odd(i, tick) else safe(c))
	end
	to(nil)
	return table.concat(out)
end

-- ═════ ON THE SCREEN ═════
local ui: any = nil
local now: any = nil -- what stands there: { text, hint, t0, hold, rot, leaving? }
local conn: any = nil

local function make(class: string, props: any, parent: any): any
	local x = Instance.new(class)
	for k, v in props do
		(x :: any)[k] = v
	end
	x.Parent = parent
	return x
end
local function fonts(): (any, any)
	local ok, T = pcall(function()
		return require((script.Parent :: any).Parent:WaitForChild("UI"):WaitForChild("Theme"))
	end)
	local plain = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium)
	if ok and T and T.fonts and typeof(T.fonts.body) == "Font" then
		plain = T.fonts.body
	end
	return Font.new("rbxasset://fonts/families/Jura.json", Enum.FontWeight.Bold), plain
end
local function ensure(): any
	if ui and ui.gui.Parent then
		return ui
	end
	local hand, plain = fonts()
	local gui = make("ScreenGui", { Name = "SystemPanel", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 42, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local mid = Vector2.new(0.5, 0.5)
	local strip = make("Frame", { Name = "Strip", AnchorPoint = mid, BorderSizePixel = 0, BackgroundColor3 = DARK, BackgroundTransparency = 0.45 }, gui)
	make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.24, 0), NumberSequenceKeypoint.new(0.76, 0), NumberSequenceKeypoint.new(1, 1) }) }, strip)
	local function text(name: string, font: any, z: number): any
		local l = make("TextLabel", { Name = name, AnchorPoint = mid, BackgroundTransparency = 1, FontFace = font, TextColor3 = PALE, RichText = true, Text = "", TextWrapped = false, ZIndex = z }, gui)
		make("UIStroke", { Color = DARK, Thickness = 1.5, Transparency = 0.5 }, l)
		return l
	end
	local rules = {}
	for k = 1, 2 do
		local r = make("Frame", { Name = "Rule" .. k, AnchorPoint = mid, BorderSizePixel = 0, BackgroundColor3 = LINE, BackgroundTransparency = 0.35, ZIndex = 2 }, gui)
		for s = 0, 1 do
			make("Frame", { Name = "Tick", AnchorPoint = Vector2.new(s, if k == 1 then 0 else 1), Position = UDim2.fromScale(s, if k == 1 then 0 else 1), Size = UDim2.fromOffset(1, 7), BorderSizePixel = 0, BackgroundColor3 = LINE, BackgroundTransparency = 0.35, ZIndex = 2 }, r)
		end
		rules[k] = r
	end
	local hint = text("Hint", plain, 3)
	hint.TextWrapped = true
	hint.TextYAlignment = Enum.TextYAlignment.Top
	hint.AnchorPoint = Vector2.new(0.5, 0)
	ui = { gui = gui, strip = strip, title = text("Title", hand, 3), hint = hint, rules = rules, hush = text("Hush", hand, 3) }
	return ui
end
local function screen(): (number, number, number)
	local c = Workspace.CurrentCamera
	local v = if c then c.ViewportSize else Vector2.new(1280, 720)
	return v.X, v.Y, min(v.Y, v.X * 0.5625)
end

-- (the sizes, from the screen and the words: on a small screen a long line is a smaller one, never a cut one)
function Panel.sizes(w: number, high: number, n: number): (number, number, number)
	local u = min(high, w * 0.5625)
	local size = min(clamp(u * 0.046, 17, 38), w * 0.86 / max(1, n * 0.66))
	return floor(size), floor(clamp(u * 0.027, 14, 21)), floor(min(w * 0.92, n * 0.66 * size + 60))
end
local function lay()
	local w, high, u = screen()
	local size, small, wide = Panel.sizes(w, high, if now then #now.text else 20)
	local y = floor(high * Panel.Y)
	local thick = if high >= 900 then 2 else 1
	ui.title.TextSize, ui.title.Size, ui.title.Position = size, UDim2.fromOffset(wide, size + 8), UDim2.new(0.5, 0, 0, y)
	ui.hint.TextSize, ui.hint.Size, ui.hint.Position = small, UDim2.fromOffset(floor(min(w * 0.84, 760)), small * 2 + 10), UDim2.new(0.5, 0, 0, y + floor(size * 0.5) + 16)
	local long = now and now.hint
	ui.strip.Size, ui.strip.Position = UDim2.fromOffset(floor(min(wide * 1.5, w * 0.66)), size + (if long then small + 46 else 30)), UDim2.new(0.5, 0, 0, y + (if long then floor(small * 0.5) + 8 else 0))
	ui.hush.TextSize, ui.hush.Size, ui.hush.Position = floor(clamp(u * 0.026, 13, 20)), UDim2.fromOffset(400, 26), UDim2.new(0.5, 0, 0, floor(high * 0.7))
	return y, size, floor(min(wide, w * 0.6)), thick -- (its lines end before the card with the Gate's task)
end
local function hidden(): boolean
	local ok, yes = pcall(function()
		return (require((script.Parent :: any).Parent:WaitForChild("Cinematics")) :: any).blocking()
	end)
	return ok and yes == true
end

local function nextOne(t: number)
	while #S.queue > 0 do
		local q = table.remove(S.queue, 1)
		if t - q.asked < 6 then
			q.t0 = t
			now = q
			S.title, S.hint = q.text, q.hint
			return
		end
	end
	now = nil
	S.title, S.hint = nil, nil
end
local drawn = 0
local function step()
	local t = os.clock()
	if now then
		if not now.leaving and t - now.t0 > now.hold then
			now.leaving = t
		end
		if now.leaving and t - now.leaving > Panel.GOES then
			nextOne(t)
		end
	elseif #S.queue > 0 then
		nextOne(t)
	end
	local on = now ~= nil or S.hushed
	local hide = hidden()
	if ui.gui.Enabled ~= (on and not hide) then
		ui.gui.Enabled = on and not hide
	end
	if not on then
		if conn then
			conn:Disconnect()
			conn = nil
		end
		return
	end
	if hide or t - drawn < 1 / 31 then
		return
	end
	drawn = t
	local y, size, wide, thick = lay()
	ui.title.Visible, ui.hint.Visible, ui.strip.Visible = now ~= nil, now ~= nil and now.hint ~= nil, now ~= nil
	for _, r in ui.rules do
		r.Visible = now ~= nil
	end
	if now then
		local age = t - now.t0
		local left = if now.leaving then t - now.leaving else nil
		local out = if left then clamp(left / Panel.GOES, 0, 1) else 0
		local look = now.look
		ui.title.Text = Panel.spell(now.text, age, left, now.rot or (if S.broken then 0.07 else 0), now.seed)
		if look then
			ui.title.Text = string.gsub(ui.title.Text, VIOLET, look.wrong)
		end
		ui.title.TextColor3 = if look then look.text else PALE
		local open = 1 - (1 - clamp(age / 0.18, 0, 1)) ^ 2
		for k, r in ui.rules do
			r.BackgroundColor3 = if look then look.line else LINE
			r.Size = UDim2.fromOffset(floor(wide * open * (1 - out)), thick)
			r.Position = UDim2.new(0.5, 0, 0, y + (if k == 1 then -1 else 1) * (floor(size * 0.5) + 10))
		end
		ui.strip.BackgroundTransparency = 0.45 + 0.55 * max(out, 1 - open)
		if now.hint then
			local k = clamp((age - 0.35) / 0.25, 0, 1) * (1 - out)
			ui.hint.Text = now.hint
			ui.hint.TextTransparency = 1 - k
			ui.hint.UIStroke.Transparency = 1 - 0.5 * k
		end
	end
	ui.hush.Visible = S.hushed
	if S.hushed then
		ui.hush.Text = Panel.spell("SKILLS SUSPENDED", t - S.hushAt, nil, 0.06, 3)
	end
end
local function run()
	if not conn then
		ensure()
		conn = RunService.Heartbeat:Connect(function()
			local ok, err = pcall(step)
			if not ok and not Panel.warned then
				Panel.warned = true
				warn("[Beneath] the panel: " .. tostring(err))
			end
		end)
	end
end

-- o: hint, hold, rot, first (it pushes whatever stands there aside), look { text, wrong "rrggbb", line } (an heir's own
-- colors: client/Heir)
function Panel.say(text: string, o_: any?)
	local o = o_ or {}
	local t = os.clock()
	local one = { text = string.upper(text), hint = o.hint, asked = t, seed = floor(t * 7) % 97, rot = o.rot, look = o.look, hold = o.hold or (Panel.long(text) + (if o.hint then 3.6 else 1.9)) }
	if o.first then
		-- (a warning is worth more than what was said before it)
		for i = #S.queue, 1, -1 do
			if not S.queue[i].keep then
				table.remove(S.queue, i)
			end
		end
		table.insert(S.queue, 1, one)
		if now and not now.leaving then
			now.leaving = t
		end
	else
		one.keep = o.keep
		table.insert(S.queue, one)
		while #S.queue > 4 do
			table.remove(S.queue, 1)
		end
	end
	run()
end
function Panel.clear()
	table.clear(S.queue)
	S.broken, S.hushed, S.title, S.hint = false, false, nil, nil
	now = nil
	if conn then
		conn:Disconnect()
		conn = nil
	end
	if ui then
		ui.gui:Destroy()
		ui = nil
	end
end

function Panel.on(d: any)
	local cue = d.cue
	if cue == "sysPower" and type(d.title) == "string" then
		Panel.say(d.title, { hint = d.line, first = true })
	elseif cue == "quest" and Words[d.say] then
		-- (the hidden quest, in the middle of an ordinary Gate)
		local w = Words[d.say]
		Panel.say(w[1], { hint = w[2], first = true, hold = Panel.long(w[1]) + 5 })
	elseif cue == "sysLearned" and type(d.line) == "string" then
		Panel.say(d.line, {})
	elseif cue == "sysLand" and d.who and Words.GUARDIANS[d.who] then
		local w = Words.GUARDIANS[d.who]
		Panel.say(w[1], { hint = w[2] .. ".", hold = Panel.long(w[1]) + 1.7 })
	elseif cue == "sysFailure" then
		S.broken = true
		for k, line in Words.FAILURE do
			Panel.say(line, { first = k == 1, keep = true, hold = Panel.long(line) + 0.7 + 0.25 * k, rot = 0.05 + 0.11 * (k - 1) })
		end
	elseif cue == "sysHush" then
		S.hushed = d.on == true
		S.hushAt = os.clock()
		if S.hushed then
			run()
		end
	elseif cue == "film" or cue == "up" or cue == "gate" then
		-- (the fight is over, or hasn't begun)
		Panel.clear()
	end
end

return Panel
