--[[
	FRAMES: the menus in motion, offline. Boots the real server and client on the UI rig
	(tools/ui/rig.luau, on its virtual clock), plays a life to the HUD, then acts out an
	interaction (a hover, a press, a hold, a tab switch) and dumps the PlayerGui every 1/fps of a
	second while it plays. tools/ui/render_frames.js draws the dumps; tools/ui/frames_gif.py
	strings the pictures into a GIF.

		lune run tools/ui/frames -- --device pc --seq age-tap,age-hold,card,dock --out some/dir
		node tools/ui/render_frames.js some/dir/pc/age-tap
		python3 tools/ui/frames_gif.py some/dir/pc/age-tap some/dir/age-tap-pc.gif --fps 20

	The sequences:
		age-tap    the +1 YEAR button idle (breathing), hovered, pressed (a ripple), and the year
		           turning: the numbers roll, a light sweeps the column, the report comes in
		age-hold   holding it: the fill runs past 2 to 5, let go: the years pass one at a time
		           and stop at the card that comes in the third
		card       a card opening (its choices come in, the odds fill), a hover, a press: the
		           others step back while the answer comes
		dock       the dock's tabs: the light slides from tab to tab and the page follows
		           (on a phone: the tabs over the life column open the drawer, then its tabs)
		reduced    a year with reduced motion: no rolls, sweeps or ripples, the change at once

	(The tap's quiet year and the hold's third-year card are arranged on the server for the
	pictures: everything on screen is the real client.)
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Rig = require("./rig")
local States = require("./states")

local Enum, Vector3 = roblox.Enum, roblox.Vector3

local args = {}
do
	local i = 1
	local list = process.args
	while i <= #list do
		local a = list[i]
		if string.sub(a, 1, 2) == "--" then
			local key = string.sub(a, 3)
			local value = list[i + 1]
			if value == nil or string.sub(value, 1, 2) == "--" then
				args[key] = true
			else
				args[key] = value
				i += 1
			end
		end
		i += 1
	end
end
local DEVICE = if type(args.device) == "string" then args.device else "pc"
local OUT = (if type(args.out) == "string" then args.out else "tools/ui/shots/frames") .. "/" .. DEVICE
local FPS = tonumber(args.fps) or 20
local SEQS = {}
for s in string.gmatch(if type(args.seq) == "string" then args.seq else "age-tap,age-hold,card,dock", "[^,%s]+") do
	table.insert(SEQS, s)
end

States.pack = "BitLeveling"
local h = Rig.boot(DEVICE, { pack = "BitLeveling" })
local pending = {}
local counts = {}

local function shot(seq: string)
	counts[seq] = (counts[seq] or 0) + 1
	local json = Rig.dump(h, seq .. "-" .. counts[seq], nil)
	table.insert(pending, { path = string.format("%s/%s/f%04d.json", OUT, seq, counts[seq]), data = json })
end
-- capture `seconds` of whatever is playing
local function film(seq: string, seconds: number)
	local n = math.max(1, math.floor(seconds * FPS + 0.5))
	for _ = 1, n do
		h.wait(1 / FPS)
		shot(seq)
	end
end

local function realOf(p)
	return h.realOf[p]
end
local function input(kind: string, btn: any, fx: number?, fy: number?): any
	local real = btn -- (the proxy: it works out where things are on screen)
	local pos, size = real.AbsolutePosition, real.AbsoluteSize
	return {
		UserInputType = Enum.UserInputType[kind],
		UserInputState = Enum.UserInputState.Begin,
		KeyCode = Enum.KeyCode.Unknown,
		Position = Vector3.new(pos.X + size.X * (fx or 0.5), pos.Y + size.Y * (fy or 0.5), 0),
	}
end
local function pointerDown(btn, fx, fy)
	local kind = if h.device.touch then "Touch" else "MouseButton1"
	h.fire(btn, "InputBegan", input(kind, btn, fx, fy))
	h.fire(btn, "MouseButton1Down", 0, 0)
end
local function pointerUp(btn, fx, fy, click: boolean?)
	local kind = if h.device.touch then "Touch" else "MouseButton1"
	h.fire(btn, "InputEnded", input(kind, btn, fx, fy))
	h.fire(btn, "MouseButton1Up", 0, 0)
	if click ~= false then
		h.fire(btn, "Activated")
		h.fire(btn, "MouseButton1Click")
	end
end

-- the server, for the pictures: a year with no card in it, or a card in the year you want
local sim = nil
local baseAdvance = nil
local quietYears, cardOnYear, yearsSeen = 0, nil, 0
local function arrange(quiet: number, cardAt: number?)
	sim = sim or h.S.sim
	baseAdvance = baseAdvance or sim.advance
	quietYears, cardOnYear, yearsSeen = quiet, cardAt, 0
	sim.advance = function(self, life, report)
		if report and report.__counted == nil and life.pending == nil then
			report.__counted = true
			yearsSeen += 1
			if cardOnYear and yearsSeen == cardOnYear then
				life.queue = { "lf_bully" }
			elseif yearsSeen <= quietYears or (cardOnYear and yearsSeen < cardOnYear) then
				life.queue = {}
			end
		end
		return baseAdvance(self, life, report)
	end
end
local function unarrange()
	if sim and baseAdvance then
		sim.advance = baseAdvance
	end
end

local function ready()
	local function say(what: string)
		if args.verbose then
			print(string.format("    %s (t=%.1f)", what, h.now()))
		end
	end
	say("ready: sheets")
	h.closeSheets()
	say("ready: cards")
	h.clearPending()
	say("ready: settle")
	h.settle()
	say("ready: quiet")
	h.quiet(20)
	h.wait(0.6)
	say("ready")
end

local function ageButton()
	return h.assert(h.find("AgeUp"), "no year button")
end

local SEQUENCES = {}

SEQUENCES["age-tap"] = function(seq)
	ready()
	arrange(3, nil)
	local btn = ageButton()
	film(seq, 0.6) -- idle: it breathes
	if not h.device.touch then
		h.fire(btn, "MouseEnter")
		film(seq, 0.35) -- the lift, the brighter edge, the preview tip
	end
	pointerDown(btn, 0.32, 0.62)
	film(seq, 0.2) -- squashed, a ripple from the press point
	pointerUp(btn, 0.32, 0.62)
	film(seq, 1.9) -- the year turns
	if not h.device.touch then
		h.fire(btn, "MouseLeave")
	end
	film(seq, 0.3)
	unarrange()
end

SEQUENCES["age-hold"] = function(seq)
	ready()
	-- two quiet years, then the card that stops the run
	arrange(2, 3)
	local btn = ageButton()
	film(seq, 0.3)
	pointerDown(btn, 0.5, 0.55)
	film(seq, 1.7) -- the fill: HOLD, 2 YEARS, 5 YEARS
	pointerUp(btn, 0.5, 0.55)
	film(seq, 5.2) -- YEAR 1 OF 5, 2 OF 5, 3 OF 5: the card, and DECIDE
	unarrange()
	h.clearPending()
end

SEQUENCES["card"] = function(seq)
	ready()
	h.admin({ op = "event", id = "lf_bully" })
	-- (the admin call opens it through the app: film it from the first frame we can)
	film(seq, 0.9) -- the card comes up, its choices one after another, the odds fill
	local choices = h.findAll("Choice")
	h.assert(#choices >= 2, "the card has no choices to press")
	local pick = choices[2]
	if not h.device.touch then
		h.fire(pick, "MouseEnter")
		film(seq, 0.4)
	end
	pointerDown(pick, 0.7, 0.5)
	film(seq, 0.15)
	pointerUp(pick, 0.7, 0.5)
	film(seq, 1.0) -- the others step back, the card goes, the year goes on
	h.clearPending()
end

SEQUENCES["dock"] = function(seq)
	ready()
	if h.device.touch then
		-- a phone: the tabs over the column open the drawer, which has the same tabs
		local nav = h.assert(h.find("Nav_story"), "no STORY tab on the phone")
		h.fire(nav, "Activated")
		film(seq, 0.6)
		for _, name in { "Tab_city", "Tab_you", "Tab_family" } do
			local tab = h.find(name)
			if tab then
				pointerDown(tab, 0.5, 0.5)
				film(seq, 0.08)
				pointerUp(tab, 0.5, 0.5)
				film(seq, 0.55)
			end
		end
		local close = h.find("CloseDrawer")
		if close then
			h.press(close)
		end
		film(seq, 0.4)
		return
	end
	film(seq, 0.2)
	for _, name in { "Tab_family", "Tab_story", "Tab_city", "Tab_activities" } do
		local tab = h.find(name)
		if tab then
			h.fire(tab, "MouseEnter")
			film(seq, 0.15)
			pointerDown(tab, 0.5, 0.5)
			film(seq, 0.08)
			pointerUp(tab, 0.5, 0.5)
			h.fire(tab, "MouseLeave")
			film(seq, 0.5)
		end
	end
end

SEQUENCES["reduced"] = function(seq)
	ready()
	h.actions.setSetting("motion", "reduced")
	h.settle()
	arrange(1, nil)
	local btn = ageButton()
	film(seq, 0.3)
	pointerDown(btn, 0.3, 0.6)
	film(seq, 0.15)
	pointerUp(btn, 0.3, 0.6)
	film(seq, 1.2)
	unarrange()
	h.actions.setSetting("motion", "full")
	h.settle()
end

print(string.format("frames: %s on %s at %d fps -> %s", table.concat(SEQS, ", "), DEVICE, FPS, OUT))
-- (the folders are made here: a file call from inside the driver would stop the virtual clock)
for _, seq in SEQS do
	fs.writeDir(OUT .. "/" .. seq)
end
Rig.run(h, function()
	-- to the HUD, the way tools/ui/screens gets there
	for _, s in States.list do
		if not States.forPack(s, "BitLeveling") then
			continue
		end
		pcall(h.dismissDaily)
		local ok, err = pcall(s.run, h)
		print(string.format("  state %-14s %s  (t=%.1f)", s.name, if ok then "ok" else "failed: " .. tostring(err), h.now()))
		pcall(h.dismissDaily)
		if s.name == "hud" then
			break
		end
	end
	for _, seq in SEQS do
		local fn = SEQUENCES[seq]
		if not fn then
			print("  no sequence " .. seq)
			continue
		end
		local before = counts[seq] or 0
		local ok, err = pcall(fn, seq)
		print(string.format("  %s  %-10s %d frames%s", if ok then "ok  " else "fail", seq, (counts[seq] or 0) - before, if ok then "" else ": " .. tostring(err)))
		for i = 1, #h.errors do
			local e = h.errors[i]
			if string.sub(e, 1, 9) ~= "warning: " and not string.find(e, "^%[seen%]") then
				print("        (ui error) " .. string.sub(e, 1, 400))
				h.errors[i] = "[seen] " .. e
			end
		end
	end
end, function()
	for _, w in pending do
		fs.writeFile(w.path, w.data)
	end
	pending = {}
end, 7200)
for _, w in pending do
	fs.writeFile(w.path, w.data)
end
