--[[
	THE GRAVECALLER'S LINEUP IN A GATE: called with one key, standing in their places, walking along, a fight,
	sent back (server/HunterLive/Risen, Hunter/GraveRanks).
		RIG_REAL=1 lune run tools/ingame/play raised_army OUTDIR        PLACE: any dungeon
]]
local process = require("@lune/process")
local env = process.env
local WHO = { { "grave_knight", 5 }, { "orc", 4 }, { "high_orc", 4 }, { "lizardman", 4 }, { "gargoyle", 5 }, { "stone_giant", 5, g = 2, n = "Old Cairn", s = 1.4 } }
return {
	seconds = 15, seed = 31, warm = 1.5,
	hunter = { first = "Kit", class = "mage", sub = "gravecaller", tier = 3, preset = "typicalB", age = 24 },
	place = { gate = { rank = 4, dungeon = env.PLACE or "citadel", layout = "linear" }, room = 2, setup = function(K)
		local risen = K.h.S.HunterLive.power.risen
		local session = K.session
		local k = risen.kept(session, true)
		for i, w in WHO do
			table.insert(k.list, { id = i, k = w[1], r = w[2], g = w.g, n = w.n or w[1], s = w.s or 1, kills = 0 })
			table.insert(k.line, i)
		end
		risen.toggle(K.me, "away")
	end },
	monsters = { only = true, { id = "grave_knight", rank = 4, at = { { -6, 40 }, { 1, 42 }, { 7, 40 } }, tough = 3, hard = 0.1 } },
	camera = { zoom = 20, pitch = -18 },
	timeline = {
		-- (where they are, and if they are not here, why)
		{ t = 3, call = function(K)
			local risen = K.h.S.HunterLive.power.risen
			local st, n = risen.of(K.me), 0
			for _, r in st.list do
				n += if r.body then 1 else 0
			end
			local ch = K.me.Character
			print(string.format("  THE ARMY: %d of %d stand; kept back by: %s (home %s, inside %s, riding %s)", n, #st.list, tostring(st.hidden), tostring(ch:GetAttribute("AtHome")), tostring(K.me:GetAttribute("PlaceInside")), tostring(ch:GetAttribute("Riding"))))
		end },
		{ t = -1.2, press = "One" }, -- (the power they are asked for on the way in)
		{ t = 0.5, press = "One" },
		{ t = 3.4, look = { at = function(K)
			local cf = K.body().CFrame
			return (cf * K.h.roblox.CFrame.new(0, 0, 20)).Position
		end, pitch = -20, pace = 5 } },
		{ t = 5.2, look = { at = "foes", pitch = -16, pace = 5 } },
		{ t = 5.6, move = { to = "foe", stop = 14 } },
		{ t = 8, blows = 4, every = 0.4 },
		{ t = 12.4, press = "One" },
	},
	music = false,
}
