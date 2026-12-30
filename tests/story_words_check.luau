--[[
	A LIFE'S WORDS AS A PLAYER READS THEM (client/UI/Format.story).
		lune run tests/story_words_check
	The texts of a life that kept the Gates end in "(non-canon)", and the story's own tests ask for it. A young player
	doesn't know the word, so it isn't drawn: not on a card, its choices, its results, the log or a page. It stays where
	somebody looks a thing up on purpose: the Archive, a Monarch's class pages, the stamp of an ending.
	  1. every text of the game that has the mark reads well without it
	  2. a real card with the mark in its words, a choice and a hint is drawn without it
	  3. the Archive still shows it
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")

local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end
local MARK = "(non-canon)"

-- (read before the clock starts: reading a file takes no time in the game)
local marked = {}
local function each(dir: string)
	for _, name in fs.readDir(dir) do
		local p = dir .. "/" .. name
		if fs.isDir(p) then
			each(p)
		elseif string.find(name, "%.luau$") then
			for line in string.gmatch(fs.readFile(p) .. "\n", "(.-)\n") do
				if string.find(line, MARK, 1, true) and not string.find(line, "^%s*%-%-") then
					for s in string.gmatch(line, '"([^"]*)"') do
						if string.find(s, MARK, 1, true) then
							table.insert(marked, { file = name, text = s })
						end
					end
				end
			end
		end
	end
end
each("src/shared/Games/BitLeveling")
local app = fs.readFile("src/client/App.luau")

local finished = false
local h = Rig.boot("pc", { pack = "BitLeveling" })
Rig.run(h, function()
	local Format = h.ui("Format")

	print("1. the texts")
	local bad = {}
	for _, m in marked do
		local t = Format.story(m.text)
		if string.find(t, MARK, 1, true) or string.find(t, "  ", 1, true) or string.find(t, "^%s") or string.find(t, " [%.,:;!?]") then
			table.insert(bad, m.file .. ": " .. string.sub(t, 1, 70))
		end
	end
	check(#marked > 300, "the texts still have the mark (" .. #marked .. ")")
	check(#bad == 0, "each reads well without it", table.concat(bad, "\n          "))
	check(Format.story("(non-canon) One.\n(non-canon) Two (non-canon): three. (non-canon)") == "One.\nTwo: three.", "at the start, on a new line, in the middle and at the end")
	check(Format.escape("Fish & chips (non-canon)") == "Fish &amp; chips", "Format.escape leaves it out too")
	check(Format.story(nil) == "" and Format.story("Plain words.") == "Plain words.", "anything else is left alone")

	print("2. a card")
	for _, s in States.list do
		if s.name == "title" or s.name == "creator" or s.name == "birth" or s.name == "hud" then
			s.run(h)
		end
	end
	States.SPECIAL.marked = {
		id = "words_check", special = "crown", art = "gate", thread = "life",
		title = "The Crown Waits " .. MARK, text = "It has your voice now. " .. MARK,
		choices = {
			{ index = 1, label = "Take it " .. MARK, gains = {}, hint = MARK },
			{ index = 2, label = "Leave it", gains = {} },
		},
	}
	States.special(h, "marked")
	local seen, left = 0, {}
	for _, d in h.find("EventCard"):GetDescendants() do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then
			seen += 1
			if string.find(string.lower(d.Text), "canon", 1, true) then
				table.insert(left, d.Name .. ": " .. d.Text)
			end
		end
	end
	check(seen >= 4 and h.findText("It has your voice now.") ~= nil and h.findText("Take it") ~= nil, "the card is there with its words (" .. seen .. ")")
	check(#left == 0, "and none of them says it", table.concat(left, " | "))
	States.specialOff(h)

	print("3. looked up on purpose")
	check(string.find(Format.exact("The kept line " .. MARK), MARK, 1, true) ~= nil, "Format.exact keeps it")
	check(string.find(app, "Format.exact(entry.text)", 1, true) ~= nil, "and the Archive's page is drawn with it")
	finished = true
end, nil, 600)
for _, e in h.errors do
	check(false, "no errors", string.sub(tostring(e), 1, 300))
end
check(finished, "it came to its end")
print(if fails == 0 then "story_words_check: every check passed" else "story_words_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
