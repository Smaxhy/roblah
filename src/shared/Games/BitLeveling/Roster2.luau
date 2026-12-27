--[[
	THE ROSTER, PART TWO (ORIGINAL GAME CONTENT): 85 more named people, added to Roster.luau's
	list by its last lines. Nobody here is from canon, nobody is S-rank, and nobody is the player.

	They are written short (RosterNew_A/B/C.luau) and opened out here into the roster's own
	shape. Two fields are new, and every one of these people has them:
		want    what they are after, in a few words
		flaw    what gets in their way
	and people from outside Korea carry
		abroad  where they are from ("lagos", "sao_paulo", ...): a tag a longer city list can
		        map later. Their `home` is still one of the game's districts (where they are met).

	Who they are: children and classmates, elders, neighbours and family friends
	(RosterNew_A); teachers, shopkeepers, reporters, doctors, smiths, Association staff and
	other people who work beside the Gates without a drop of mana (RosterNew_B); and Hunters,
	E to A, at home and from abroad, rivals and comic relief among them (RosterNew_C).
	Their meeting cards are Events/Npc_Meet_New*.luau and their stories Events/Npc_Story_New*.luau.
	The live city draws its crowd from the whole roster (Hunter/Wardrobe), so they walk it too.
]]

-- children and very young people: how old they can be, at most, when you first meet them by chance
-- (their meeting cards have the same: maxNpcAge). Nobody of sixty is "a classmate"
local MET_BY = {
	dodam_seong = 11, haneul_pi = 14, saebyeok_nam = 16, taeyang_seok = 17, nabi_ok = 14, gaon_jeong = 12, sarang_bu = 16,
	iseul_gwak = 20, mio_tanabe = 18, theo_marsh = 17, jaemin_do = 24,
}

local out = {}
local seen = {}
for _, name in { "RosterNew_A", "RosterNew_B", "RosterNew_C" } do
	local chunk = require(script.Parent:WaitForChild(name))
	for _, d in chunk do
		local s = d.say
		local id = "npc_" .. d[1]
		if seen[id] then
			error("Roster2: two people called " .. id, 0)
		end
		seen[id] = true
		table.insert(out, {
			id = id, first = d[2], last = d[3], born = d[4], metBy = MET_BY[d[1]],
			rank = d.rank, class = d.class, guild = d.guild,
			role = d.role, home = d.home, abroad = d.abroad,
			personality = d.is, likes = d.likes, dislikes = d.dislikes,
			want = d.want, flaw = d.flaw,
			backstory = d.story,
			lines = { greet = s[1], accept = s[2], refuse = s[3], battle = s[4], hurt = s[5], farewell = s[6], gift = s[7] },
			look = { preset = d.look },
			recruit = { difficulty = d.hard or 3, minRank = d.minRank, wantsPay = d.pay },
		})
	end
end

return out
