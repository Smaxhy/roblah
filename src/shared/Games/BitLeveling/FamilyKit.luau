--[[
	THE FAMILY: how its cards are written (Events/Family_*.luau). Family.luau decides which of them a
	year brings and who it is about; none is ever drawn at random (weight 0), none comes twice.

		K.card(id, who, art, title, text, choices)
			who     = { kinds = { "mother", ... }, plus any of:
			          age = { from, to }      your age
			          their = { from, to }    theirs
			          bond = { from, to }     how close the two of you are
			          mood = { "close" }      how things are at home (Family.mood): close, fine, cold, alone
			          hunts = true | false    they have a rank
			          near = true | false     they live close by, or moved away
			          apart = true | false    under another roof than you, or the same one
			          job = "lost"            how their work is going (rel.fy.job)
			          day = "licence"         a big day (Family.DAYS), dealt only on it
			          act = "last"            dealt only by name ("sign", "last", or "things": somebody
			                                  who went without a last card, a year on)
			          sign = "coat"           only for this sign of getting old (FamilyData.SIGNS)
			          two = true              somebody else of the family is needed too ({fy2})
			          flags, notFlags, sent = n (years you sent money), w = weight (3 is ordinary),
			          want = function(life, rel, api) }
			          special = "family" | "loss" | "turn"  (docs/CONTENT_GUIDE "A card that matters")
			          play = { ... }          a card you play (Engine/Scenes): who = { fam = true } is
			                                  the person it's about
			choices = { { label, log, { effects }, requires?, hint? }, ... }
	WORDS IN THE TEXT: {fy} what you call them (Mum, Dad, Gran, else their name), {fyName} their first
	name, {fyHabit} what they always do ("waters the plastic plant"), {fyJob}, {fy2} somebody else at
	home. {fyHe} {fyHim} {fyHis} only where every kind asked for is a mother or a father.
	EFFECTS are a result's own keys (stats, money, page...), the life's bars (home, work, body, name,
	trouble, time, means: LifeLoopsKit), and these, about the person on the card:
		bond = n        how close you are
		all = n         everybody at home
		other = n       {fy2}
		mem = "..."     what they'll remember you for (their line on the FAMILY page: "You ...")
		wish = true     what they wished for you has come true
		job = "lost" | "found" | "shop" | "rest"
		away = true | false     they move away, or back
		live = true     they live with you now
		sent = n        years of money home
		sign = "doctor" | "time" | "believe"    what you did about it (Family.SIGNS)
		dies = true     they are gone at the end of this card
		keep = "flask"  what they left you is with you now (Family.KEEPS)
		pass = true     you gave it to {fy2} instead
		wakes = true    they are a Hunter from now on (a number: with this letter, 1 is an E)
		up = true       their licence is one letter better
		join = true     they come into your party
		taught = true   the broom move (Family.year gives it its name once you have a class)
		meal = true     you go into the next Gate fed
		vow = true      you promised them (Carry: only the ones you can win)
		take = "..."    somebody new who is as good as family: how they are written down
]]

local K = {}
K.META = {} :: { [string]: any }

-- WHO STANDS NEXT TO YOU in the card's picture: whoever it's about, where the words put them in the
-- same place as you (true), or {fy2} (2). Not somebody on the phone, behind a door or in a bed.
K.HERE = {} :: { [string]: any }
for id in string.gmatch([[
	fy_bag fy_boxes fy_halfway fy_budgie fy_jam_jars fy_enough fy_mr_bae fy_sofa fy_roof fy_hot_lunch fy_camera
	fyb_licence fyb_blink fyb_plates fyb_gate fyb_shoes fyb_mat fyb_rank fyb_paper fyb_home fyb_crown
	fyb_lunches fyb_polish fyb_bowl fy_broom fy_pigeons fy_washing fy_shop_sign fy_cold_flat fy_tin fy_sea fy_claw
	fyl_sign_tuesday fyl_sign_names fyl_sign_stairs fyl_sign_cup fyl_last_game fyl_last_word
	fyl_sign_belt fyl_sign_bench fyl_sign_button fyl_last_coatpeg fyl_last_garden fyl_last_recipe fyl_last_score
	fy_elbows fy_good_shelf fy_jar_lid fy_fourth_cup fy_ladle fy_stopwatch fy_told_wrong fy_attic
]], "%S+") do
	K.HERE[id] = true
end
K.HERE.fyl_sign_door = 2

local FAM = {
	bond = 1, all = 1, other = 1, mem = 1, wish = 1, job = 1, away = 1, live = 1, sent = 1, sign = 1, dies = 1, keep = 1, pass = 1, wakes = 1, join = 1,
	taught = 1, meal = 1, vow = 1, take = 1, up = 1,
}
K.FAM = FAM
local LOOP = { home = 1, work = 1, body = 1, name = 1, trouble = 1, time = 1, partner = 1, kid = 1, kidTrait = 1, kidDream = 1 }

function K.result(log: string?, fx: any?): any
	local out: any = { log = log }
	local fam: any, loop: any = {}, {}
	for k, v in fx or {} do
		if FAM[k] then
			fam[k] = v
		elseif LOOP[k] then
			loop[k] = v
		else
			out[k] = v
		end
	end
	if next(fam) then
		out.fam = fam
	end
	if next(loop) then
		out.loop = loop
	end
	return out
end

function K.card(id: string, who: any, art: string?, title: string, text: string, choices: { any }): any
	K.META[id] = who
	who.id = id
	local list = {}
	for _, c in choices do
		local fx = c[3] or {}
		local req = c[4]
		-- (what costs money can only be picked by someone who has it)
		if type(fx.means) == "number" and fx.means < 0 then
			req = if req then table.clone(req) else {}
			req.means = req.means or -fx.means
		end
		local out: any = { label = c[1], requires = req, hint = c[5] }
		if fx.win or fx.lose then
			-- (a check: { clash = { ... }, win = { log, fx }, lose = { log, fx } })
			out.clash, out.win, out.lose = fx.clash, K.result(fx.win[1], fx.win[2]), K.result(fx.lose[1], fx.lose[2])
		else
			out.result = K.result(c[2], fx)
		end
		table.insert(list, out)
	end
	return { id = id, title = title, text = text, weight = 0, once = true, art = art, tags = { "people" }, special = who.special, play = who.play, choices = list }
end

return K
