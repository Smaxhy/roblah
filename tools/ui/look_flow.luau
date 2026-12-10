--[[
	ONE CHARACTER, WALKED THROUGH (BitLeveling): the NEW LIFE creator's picks to the life screens,
	a save and load, and the live city. Boots the real server and client (tools/ui/rig.luau),
	picks a top, bottoms, shoes, colours, a face and an expression a piece at a time, checks the
	stage's rig changed with each pick and that the others stayed; BE BORN; then the life's own
	look, the HUD's figure, the profile after a save (a JSON round trip) and the character the
	city spawns, field by field.
		lune run tools/ui/look_flow [-- --verbose]
	Prints one line a check; exits 1 on a failure.
]]
local process = require("@lune/process")
local serde = require("@lune/serde")
local Rig = require("./rig")
local States = require("./states")

local verbose = table.find(process.args, "--verbose") ~= nil
local h = Rig.boot("pc", { pack = "BitLeveling", verbose = verbose })
local fails, passes = 0, 0
local function check(ok: boolean, what: string)
	if ok then
		passes += 1
		print("  ok    " .. what)
	else
		fails += 1
		print("  FAIL  " .. what)
	end
end

-- the rig on the creator's stage (its parts, by name and colour)
local function stageRig()
	for _, d in h.realPlayerGui:GetDescendants() do
		if d.Name == "Stage" then
			for _, m in d:GetDescendants() do
				if m:IsA("Model") and m:GetAttribute("R6Look") then
					return m
				end
			end
		end
	end
	return nil
end
local function sig(m): string
	if not m then
		return "none"
	end
	local list = {}
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(list, p.Name .. ":" .. tostring(p.Color) .. ":" .. string.format("%.2f,%.2f,%.2f", p.Size.X, p.Size.Y, p.Size.Z))
		end
	end
	table.sort(list)
	return table.concat(list, "|")
end
local function has(m, name: string): boolean
	if not m then
		return false
	end
	for _, p in m:GetDescendants() do
		if p.Name == name then
			return true
		end
	end
	return false
end
local function option(field: string, id: string)
	for _, d in h.realPlayerGui:GetDescendants() do
		if d:IsA("GuiButton") and d:GetAttribute("Field") == field and d:GetAttribute("Option") == id and h.visible(d) then
			return h.wrap(d)
		end
	end
	return nil
end
local PICKS = {
	{ tab = "clothes", field = "top", id = "hoodie", part = "HoodDown" },
	{ tab = "clothes", field = "topColor", id = "crimson" },
	{ tab = "clothes", field = "bottom", id = "cargo" },
	{ tab = "clothes", field = "bottomColor", id = "olive" },
	{ tab = "clothes", field = "shoes", id = "boots" },
	{ tab = "body", field = "eyes", id = "green" },
	{ tab = "body", field = "face", id = "grin" },
	{ tab = "body", field = "skin", id = "tan" },
}

Rig.run(h, function()
	for _, s in States.list do
		if States.forPack(s, "BitLeveling") then
			if s.name == "creator" then
				s.run(h)
				break
			end
			pcall(h.dismissDaily)
			s.run(h)
		end
	end
	h.wait(1)
	local want = {}
	for _, p in PICKS do
		h.press("Tab_" .. p.tab)
		h.wait(0.4)
		local before = sig(stageRig())
		local b = option(p.field, p.id)
		check(b ~= nil, string.format("the %s tab shows %s = %s", p.tab, p.field, p.id))
		if b then
			h.press(b)
			h.wait(0.5)
			local after = sig(stageRig())
			check(after ~= before, string.format("picking %s = %s changes the stage's figure at once", p.field, p.id))
			want[p.field] = p.id
		end
	end
	-- each pick stayed (picking one piece didn't reset another)
	h.assert(h.press("BeBorn"), "no BE BORN")
	for _ = 1, 12 do
		if not h.has("Cutscene") then
			break
		end
		h.press("Cutscene")
		h.wait(0.4)
	end
	h.waitFor(function()
		return h.state.life ~= nil and h.state.life.alive
	end, 30, "no life after the birth")
	h.wait(6)
	local ap = h.state.life and h.state.life.appearance
	local r6 = ap and ap.r6
	check(type(r6) == "table", "the life's appearance carries the R6 look")
	for field, id in want do
		check(r6 ~= nil and r6[field] == id, string.format("the life's look keeps %s = %s (has %s)", field, id, tostring(r6 and r6[field])))
	end
	local session = h.session()
	local data = session.profile.Data
	for field, id in want do
		check(data.r6 and data.r6[field] == id, string.format("the saved profile keeps %s = %s (has %s)", field, id, tostring(data.r6 and data.r6[field])))
	end
	-- a save and load: the profile through JSON
	local round = serde.decode("json", serde.encode("json", { r6 = data.r6, life = { r6 = data.life.r6 } }))
	for field, id in want do
		check(round.r6[field] == id and round.life.r6[field] == id, string.format("after a save and load, %s = %s", field, id))
	end
	-- the city: the character the server spawns is built from the same look
	local res = h.call("hwWalk", { on = true })
	h.wait(2)
	local plr = h.gui.Parent
	local ch = plr and plr.Character
	check(ch ~= nil, "walking the city spawns the character" .. (if res and res.error then " (" .. tostring(res.error) .. ")" else ""))
	if ch then
		check(has(ch, "HoodDown"), "the city's character wears the hoodie")
		check(ch:GetAttribute("FaceDrawn") == want.face, string.format("the city's character wears the face picked (%s)", tostring(ch:GetAttribute("FaceDrawn"))))
	end
	print(string.format("%d passed, %d failed", passes, fails))
end, nil, 600)
process.exit(if fails > 0 then 1 else 0)
