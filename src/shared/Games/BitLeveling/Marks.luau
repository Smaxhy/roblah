--[[
	WHAT YOU LEAVE ON THE CITY (BitLeveling, ORIGINAL GAME CONTENT): pack.marks. The end of a main
	story may leave words somewhere: painted on a wall, cut in a stone, on a door (a result's
	mark = { k = "wall" | "grave" | "door", at = a mark of the map, text }). Three to a life; a fourth
	takes the place of the oldest. They stand in the walked city for the life that left them
	(server/HunterLive/LifeMarks sends them, client/LifeMarks builds them there and nowhere else).

	THE NEXT LIFE walks past them. A player's last life leaves its marks to the one after, and one
	child, one day, stops and reads one (the card mk_found_*).

		life.marks = { { k, at, text, age } }      life.marksOld = { { k, at, text, by } }
		data.lifeMarks = what the last life left (kept with the profile, like data.lifeBox)
]]

local K = require(script.Parent:WaitForChild("LifeStoryKit"))

local M = {}
M.CAP = 3
M.READ = 9 -- how old you are when you first stop and read one
M.KINDS = { wall = "painted on a wall", grave = "cut into a stone", door = "on a door" }

M.cards = {
	K.card("mk_found_wall", "street", "Somebody's Words", "You've walked past it all your life. Today you can read. It's {mkHow}, by {mkPlace}: '{mkText}' You ask who wrote it. 'That was {mkBy},' says an old man, and takes his hat off to a wall.", {
		{ "'What did they do?'", { charisma = 1, way = { heart = 1 }, page = "You learned to read on something {mkBy} wrote.", log = "He told you. It took all afternoon, and two ice creams. He'd got some of it wrong. You don't know how you knew." } },
		{ "Read it out loud, to be sure", { intelligence = 1, way = { word = 1 }, page = "You read {mkBy}'s words out loud, by {mkPlace}.", log = "You read it out, with your finger under each word. A woman with shopping stopped, and said it with you. She knew it by heart. Everybody does." } },
		{ "Write your own name under it", { luck = 1, way = { nerve = 1 }, page = "You wrote your name under {mkBy}'s, in pencil.", log = "Very small, in pencil. It rained that night. You went back to look in the morning, and it was still there, only softer." } },
	}),
	K.card("mk_found_grave", "park", "A Name With Moss On", "There's a stone by {mkPlace}. You clean it with your sleeve, because somebody should. '{mkText}' Your grown-up has gone quiet. 'We're all here because of that,' they say. '{mkBy} saw it was written down.'", {
		{ "Pick a flower for it", { charisma = 1, way = { heart = 1 }, page = "You left a flower on a stone that {mkBy} put there.", log = "It was a dandelion. You've left one each spring since. Someone else has started to, too. You've never seen who. Theirs are better." } },
		{ "'Was {mkBy} scared?'", { willpower = 1, way = { word = 1 }, page = "You asked if {mkBy} had been scared.", log = "'Oh, yes,' they said. 'Every time. That's what I'd want you to know.' You thought about that for years. You're still thinking about it." } },
	}),
	K.card("mk_found_door", "street", "Knock", "There's a door by {mkPlace} that you've been told about. There's writing on it. '{mkText}' You're nine, and it's cold, and you've cut your knee. Everyone says it's always open. Everyone says {mkBy} made it so.", {
		{ "Knock", { sanity = 4, way = { nerve = 1 }, page = "You knocked at the door {mkBy} left open.", log = "It was open before you'd finished knocking. They did your knee, and gave you something hot, and nobody asked you for anything. You were quite old before you found out that not all doors are like that." } },
		{ "Sit on the step till it stops hurting", { willpower = 1, way = { nerve = -1 }, page = "You sat on {mkBy}'s step until your knee stopped hurting.", log = "After a bit a hand came out with a biscuit in it, and put it down next to you, and went back in. It was the best biscuit you ever had." } },
	}),
}

function M.install(pack: any): any
	local api: any = { CAP = M.CAP, cards = M.cards }
	pack.marks = api
	local PLACE = pack.mainStories and pack.mainStories.PLACE or {}

	function api.add(sim: any, life: any, mark: any)
		if type(mark) ~= "table" or not M.KINDS[mark.k] or not PLACE[mark.at] or type(mark.text) ~= "string" then
			return
		end
		life.marks = if type(life.marks) == "table" then life.marks else {}
		table.insert(life.marks, { k = mark.k, at = mark.at, text = sim:render(life, mark.text), age = life.age })
		while #life.marks > M.CAP do
			table.remove(life.marks, 1)
		end
	end
	-- everything of theirs that stands in the city: their own, and what the life before left
	function api.list(life: any): { any }
		local out, used = {}, {}
		for _, list in { life.marks, life.marksOld } do
			for _, m in (if type(list) == "table" then list else {}) do
				if M.KINDS[m.k] and PLACE[m.at] and (used[m.at] or 0) < 2 then
					used[m.at] = (used[m.at] or 0) + 1
					table.insert(out, { k = m.k, at = m.at, text = m.text, by = m.by, n = used[m.at] })
				end
			end
		end
		return out
	end

	local story, variety = pack.lifeStory, pack.variety
	if story then
		local year = story.year
		story.year = function(sim: any, life: any, report: any, ...)
			year(sim, life, report, ...)
			local old = life.marksOld
			if type(old) == "table" and old[1] and not old.read and life.age >= M.READ and life.age <= 14 then
				old.read = true
				table.insert(life.scheduled, { event = "mk_found_" .. old[#old].k, age = life.age })
			end
		end
		local fill = story.fillTokens
		story.fillTokens = function(sim: any, life: any, ctx: any, ...)
			fill(sim, life, ctx, ...)
			local old = type(life.marksOld) == "table" and life.marksOld or {}
			local m = old[#old]
			ctx.mkText = m and m.text or "THERE'S ROOM"
			ctx.mkBy = m and m.by or "somebody"
			ctx.mkPlace = m and PLACE[m.at] or "the plaza"
			ctx.mkHow = m and M.KINDS[m.k] or M.KINDS.wall
		end
	end
	if variety then
		local merged = table.clone(variety.TOKENS or {})
		merged.mkText, merged.mkBy, merged.mkPlace, merged.mkHow = 1, 1, 1, 1
		variety.TOKENS = merged
	end

	-- ── from one life to the next ──
	local legacy = pack.legacy
	if legacy then
		local onStart, onEnd = legacy.onLifeStart, legacy.onLifeEnd
		local wrapped = setmetatable({}, { __index = legacy })
		function wrapped.onLifeStart(sim: any, life: any, data: any, report: any): { string }
			local lines = onStart(sim, life, data, report)
			local left = type(data) == "table" and data.lifeMarks or nil
			if type(left) == "table" and #left > 0 and life.age == 0 then
				life.marksOld = {}
				for _, m in left do
					table.insert(life.marksOld, { k = m.k, at = m.at, text = m.text, by = m.by })
				end
			end
			return lines
		end
		function wrapped.onLifeEnd(sim: any, life: any, data: any): { string }
			local lines = onEnd(sim, life, data)
			if type(data) == "table" and type(life.marks) == "table" and #life.marks > 0 then
				data.lifeMarks = {}
				for _, m in life.marks do
					table.insert(data.lifeMarks, { k = m.k, at = m.at, text = m.text, by = tostring(life.first) .. " " .. tostring(life.last) })
				end
			end
			return lines
		end
		pack.legacy = wrapped
	end
	return api
end

return M
