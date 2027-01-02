--[[
	THE LINEUP BY HAND, on the real client and the real server: key 2, ADD six times as quick as fingers go, out,
	FILL, shut, and the six stand. It prints CHECK lines.
		RIG_REAL=1 NOPIC=1 lune run tools/ingame/play raised_lineup OUTDIR
]]
local WHO = { { "orc", 4 }, { "high_orc", 4 }, { "lizardman", 4 }, { "grave_knight", 5 }, { "gargoyle", 5, g = 1, n = "The Clerk" }, { "stone_giant", 5, g = 2, n = "Old Cairn", s = 1.4 }, { "hollow_king", 6, g = 2, n = "Old Marrow", s = 1.4 }, { "lich", 6, g = 2, n = "The Fourth", s = 1.2 } }
local function kept(K)
	return K.h.S.HunterLive.power.risen.kept(K.session, true)
end
local function check(ok, words, extra)
	print(string.format("  CHECK %s %s (%s)", if ok then "ok  " else "FAIL", words, tostring(extra)))
end
local function button(K, id, name)
	local c = K.h.find("Raised_" .. id)
	return c and c:FindFirstChild(name, true)
end
return {
	seconds = 10.5, seed = 31, warm = 1.5,
	hunter = { first = "Kit", class = "mage", sub = "gravecaller", tier = 0, preset = "typicalS", age = 24 },
	place = { gate = { rank = 4, dungeon = "citadel", layout = "linear" }, room = 2, setup = function(K)
		local k = kept(K)
		for i, w in WHO do
			table.insert(k.list, { id = i, k = w[1], r = w[2], g = w.g, n = w.n or w[1], s = w.s or 1, kills = 0 })
		end
	end },
	monsters = { only = true, { id = "orc", rank = 4, at = { { 0, 60 } }, tough = 9, hard = 0 } },
	camera = { zoom = 20, pitch = -18 },
	timeline = {
		{ t = -1.2, press = "One" }, -- (the power they are asked for on the way in: till then 1 to 3 pick one)
		{ t = 0.5, press = "Two" },
		{ t = 2, call = function(K)
			local risen = K.h.S.HunterLive.power.risen
			local _, rank, tier = risen.able(K.me)
			print("  rank", rank, "upgrade", tier, "places", risen.places(K.session), "client knows:", K.h.require(K.h.clientRoot.Raised).mine())
			check(K.h.has("Raised_1"), "key 2 opens the window", #kept(K).list .. " kept")
			for id = 1, 6 do
				K.h.press(button(K, id, "Go"))
			end
			local n = 0
			for id = 1, 6 do
				local out = button(K, id, "Out")
				n += if out and out.Visible then 1 else 0
			end
			check(n == 6, "ADD pressed six times in a row: each shows at once", n)
		end },
		{ t = 4, call = function(K)
			check(table.concat(kept(K).line, ",") == "1,2,3,4,5,6" and K.h.has("Raised_1"), "the server has all six, the window is still open", table.concat(kept(K).line, ","))
			K.h.press(button(K, 7, "Go"))
			check(K.h.findText("Who makes way") ~= nil and #kept(K).line == 6, "a seventh: it asks who makes way", K.h.findText("Who makes way") and K.h.findText("Who makes way").Text)
			K.h.press("Cancel")
			K.h.press(button(K, 1, "Out"))
			K.h.press(button(K, 2, "Out"))
			K.h.press("Fill")
		end },
		{ t = 6, call = function(K)
			-- (two free, one boss more may come: the strongest boss, then the strongest of the others)
			local l = kept(K).line
			check(#l == 6 and (table.find(l, 7) or table.find(l, 8)) ~= nil and not (table.find(l, 7) and table.find(l, 8)), "two out, FILL: the strongest that fit", table.concat(l, ","))
			K.h.ui("Barrow").close()
		end },
		{ t = 9.5, call = function(K)
			local st = K.h.S.HunterLive.power.risen.of(K.me)
			local n, great = 0, 0
			for _, r in st.list do
				n += if r.body then 1 else 0
				great += if r.body and r.e.g then 1 else 0
			end
			check(n == 6 and great == 3, "six stand, three of them great ones", n .. ", " .. great .. ", " .. tostring(st.hidden))
		end },
	},
	music = false,
}
