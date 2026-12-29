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
local fs = require("@lune/fs")
local Rig = require("./rig")
local States = require("./states")

local verbose = table.find(process.args, "--verbose") ~= nil
local h = Rig.boot("pc", { pack = "BitLeveling", verbose = verbose })
local fails, passes = 0, 0
local finished = false
local pairJson: string? = nil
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
		-- (a part by its name, or a modelled piece: "w_hoodie.main")
		if p.Name == name or string.match(tostring(p:GetAttribute("GarbMesh") or ""), "^[%w_]+") == name then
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
	{ tab = "clothes", field = "top", id = "hoodie", other = "tee", part = "w_hoodie" },
	{ tab = "clothes", field = "topColor", id = "crimson" },
	{ tab = "clothes", field = "bottom", id = "cargo", other = "jeans" },
	{ tab = "clothes", field = "bottomColor", id = "olive" },
	{ tab = "clothes", field = "shoes", id = "boots", other = "sneakers" },
	{ tab = "body", field = "eyes", id = "green" },
	{ tab = "body", field = "face", id = "grin", other = "calm" },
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
		-- (the starter set is small, so the dealt look may wear it already: another piece first)
		local o = p.other and option(p.field, p.other)
		if o then
			h.press(o)
			h.wait(0.4)
		end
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
	States.spins(h) -- BE BORN waits for the family and talent spins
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
	-- the life screen's own figures (the HUD's portrait and its full figure)
	local lifeFig = nil
	for _, m in h.realPlayerGui:GetDescendants() do
		if m:IsA("Model") and m:GetAttribute("R6Look") and m:FindFirstAncestorWhichIsA("ViewportFrame") and m:FindFirstAncestor("Hud") then
			if verbose or process.env.PAIR_OUT then
				print("  figure: " .. m:GetFullName() .. " face " .. tostring(m:GetAttribute("FaceDrawn")))
			end
			-- (the full figure, Hud.You, before the header's head-and-shoulders portrait)
			if not lifeFig or m:FindFirstAncestor("You") then
				lifeFig = m
			end
		end
	end
	check(lifeFig ~= nil, "the life screen draws the R6 character")
	if lifeFig then
		check(has(lifeFig, "w_hoodie"), "the life screen's figure wears the hoodie")
		check(lifeFig:GetAttribute("FaceDrawn") == want.face, string.format("the life screen's figure wears the face picked (%s)", tostring(lifeFig:GetAttribute("FaceDrawn"))))
	end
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
	-- (the city opens after Rank Day, to a Hunter with a licence)
	local walker = data.life
	walker.age, walker.form, walker.pending = 14, "hunter_e", nil
	walker.flags.aw_done, walker.flags.licensed = true, true
	local res = h.call("hwWalk", { on = true })
	h.wait(2)
	local plr = h.gui.Parent
	local ch = plr and plr.Character
	check(ch ~= nil, "walking the city spawns the character" .. (if res and res.error then " (" .. tostring(res.error) .. ")" else ""))
	if ch then
		check(has(ch, "w_hoodie"), "the city's character wears the hoodie")
		check(ch:GetAttribute("FaceDrawn") == want.face, string.format("the city's character wears the face picked (%s)", tostring(ch:GetAttribute("FaceDrawn"))))
	end
	-- PAIR_OUT=dir: the two figures' parts, for tools/avatar/look_shot (side by side)
	local pairOut = process.env.PAIR_OUT
	if pairOut and lifeFig and ch then
		local function partsOf(m)
			local root = m:FindFirstChild("Torso") or m:FindFirstChild("HumanoidRootPart")
			local inv = root.CFrame:Inverse()
			local out = {}
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") and d.Transparency < 1 then
					local sm = d:FindFirstChildOfClass("SpecialMesh")
					local c = inv * d.CFrame
					table.insert(out, {
						shape = if d:IsA("Part") then d.Shape.Name else "Block",
						mesh = if sm then { sm.MeshType.Name, sm.Scale.X, sm.Scale.Y, sm.Scale.Z, sm.Offset.X, sm.Offset.Y, sm.Offset.Z } else nil,
						size = { d.Size.X, d.Size.Y, d.Size.Z },
						cf = { c:GetComponents() },
						color = { d.Color.R, d.Color.G, d.Color.B },
						material = d.Material.Name,
						transparency = d.Transparency,
					})
				end
			end
			return out
		end
		-- (written after the run: a file write yields to Lune, which the harness's driver can't)
		pairJson = serde.encode("json", {
			{ label = "LIFE SCREEN: the figure on the life screen", parts = partsOf(lifeFig) },
			{ label = "CITY: the character you walk", parts = partsOf(ch) },
		})
	end

	-- UNLOCKS: the starter set is free, the rest is earned or bought, and it is kept in the profile
	local Unlocks = h.require(h.sharedRoot.Hunter.Unlocks)
	local owned = data.cosmetics
	check(type(owned) == "table", "the profile keeps the pieces owned (data.cosmetics)")
	owned = owned or {}
	check(Unlocks.owns(owned, "top", "hoodie") and Unlocks.owns(owned, "face", "calm"), "the starter pieces are owned")
	check(not Unlocks.owns(owned, "top", "puffer"), "a bought piece (the puffer jacket) starts locked")
	local saved = h.call("r6Save", { look = (function()
		local l = table.clone(data.r6)
		l.top = "puffer"
		return l
	end)() })
	check(saved and saved.look and saved.look.top ~= "puffer", "saving a locked piece keeps the old one on (" .. tostring(saved and saved.look and saved.look.top) .. ")")
	data.glow = 0
	local poor = h.call("r6Unlock", { field = "top", id = "puffer", pay = "mana" })
	check(poor and not poor.ok, "buying with no Mana is refused")
	local rule = Unlocks.rule("top", "puffer")
	data.glow = (rule.mana or 1) + 2
	local bought = h.call("r6Unlock", { field = "top", id = "puffer", pay = "mana" })
	check(bought and bought.ok and data.glow == 2, string.format("buying the puffer jacket spends %s Mana (left %s)", tostring(rule.mana), tostring(data.glow)))
	check(Unlocks.owns(data.cosmetics, "top", "puffer"), "the puffer jacket is owned after it is bought")
	local again = h.call("r6Save", { look = (function()
		local l = table.clone(data.r6)
		l.top = "puffer"
		return l
	end)() })
	check(again and again.look and again.look.top == "puffer", "the bought piece saves")
	local round2 = serde.decode("json", serde.encode("json", { c = data.cosmetics }))
	check(Unlocks.owns(round2.c, "top", "puffer"), "the pieces owned last through a save and load (every life)")
	-- a rank set unlocks when the life reaches its rank
	local fresh = {}
	local _, sets = Unlocks.grant(fresh, { rank = 3, class = "fighter", age = 20 })
	local letters = {}
	for _, s in sets do
		table.insert(letters, s.rank)
	end
	table.sort(letters)
	check(#sets == 3 and fresh[Unlocks.setKey("fighter", "C")] == true and not fresh[Unlocks.setKey("fighter", "B")], "reaching C-rank as a Fighter unlocks the E, D and C sets (" .. table.concat(letters, ",") .. ")")
	local a = Unlocks.audit()
	check(a.total > 0 and a.reachable == a.total, string.format("every piece has a way to get it (%d of %d)", a.reachable, a.total))
	print(string.format("%d passed, %d failed", passes, fails))
	finished = true
end, nil, 600)
if pairJson and process.env.PAIR_OUT then
	fs.writeFile(process.env.PAIR_OUT .. "/pair.json", pairJson)
	print("  wrote " .. process.env.PAIR_OUT .. "/pair.json")
end
if not finished then
	fails += 1
	print("  FAIL  the walk-through stopped before its end:")
	for i = math.max(1, #h.errors - 2), #h.errors do
		print("        " .. tostring(h.errors[i]))
	end
end
process.exit(if fails > 0 then 1 else 0)
