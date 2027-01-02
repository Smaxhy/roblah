--[[
	THE CARDS THAT MATTER (BitLeveling, ORIGINAL GAME CONTENT): which of the cards already written
	are another kind of card (`special`; client/UI/SpecialCard draws it, docs/CONTENT_GUIDE.md, "A
	card that matters"). A card says it itself with `special = "turn"`; this list says it for the
	ones that came before the word did. A card's own word is never changed here.

		story    a beat of the life's own story: the promise, the long night, how a main story ends
		turn     a choice that stays made; the first Gate
		family   a day your family will talk of
		loss     somebody close is gone
		wonder   once in a life (every card with `rare = true` is one)
		rank     the orb, a rank, a Trial
		crown    a Monarch: how a crown comes, a reign's first and last day

	An id, or a pattern (it begins with ^). About one card in twelve in a life, no more: if every card
	glows, none does. tests/special_lives_check counts it over a few hundred lives and says when an id
	here isn't a card any more.
]]

local Matters = {}

Matters.list = {
	story = {
		"^ls_promise_%d$", -- the promise that the whole life hangs off
		"^ls_night_%l+_%l+$", -- the long night
		"ls_last",
		"^ms_%l+_7$", -- how each main story ends
		"hc_01_won", "hc_01_won_k", -- the brass wren: the campaign's mystery begins
		"hc_12_won", "hc_12_won_k",
		"^hc_coda_",
		"^sp_%l+_answer$", -- the question of this life, answered
		"cn_first_gates", "^cn_first_gates_r%d$", -- (and its other tellings: VarietyData)
	},
	turn = {
		"hc_01_raid", "hc_01_raid_k", -- the first Gate
		"sp_courage_test_h",
		"cn_rewrite",
		"^llt_50_%l+%d?$", -- fifty
		"ls_cost_hand", "ls_cost_pal", "ls_cost_quiet", "ls_cost_seat", "ls_cost_street", "ls_cost_two",
		"fam_moving_out", "llw_retire", "^llw_retire_%l+$", "sg_guild_08",
	},
	family = {
		"fam_new_sibling", "fam_parents_retire", "ws_fam_trapped", "ws_fam_sibling_wakes", "ws_fam_child_hunter",
		"ws_fam_reunion", "^lsk_%l+_3%l$", "^llh_match", "sg_leg_01", "sg_leg_03", "sg_leg_06",
	},
	loss = {
		"^ws_fam_mourn", "ws_fam_will", "lsk_gone", "ls_cost_mentor", "bn_lost", "pt_memorial", "llh_heir",
	},
	wonder = {}, -- (every rare card)
	rank = {
		"^aw_rankday_%u$", "^aw_wake_%u$", "^aw_reawaken_%u$", "^aw_reassess_%u$", "^aw_double_%u$", "rd_s_recognised", "rd_limit_break",
		"^bl_trial_%d$",
	},
	crown = {
		"bl_crown_gate", "sg_nat_06", "^sg_mon_%l+_01$", "^sg_mon_%l+_04$",
		"^mr_%l+_01$", "^mr_%l+_03$", "^mr_%l+_11$", -- a reign: how it starts, what the orb says, its last day
	},
} :: { [string]: { string } }

-- which kind a card is by this list (nil: an everyday card)
function Matters.of(id: string): string?
	for kind, list in Matters.list do
		for _, want in list do
			if want == id or (string.sub(want, 1, 1) == "^" and string.find(id, want)) then
				return kind
			end
		end
	end
	return nil
end

function Matters.install(pack: any)
	local ids: { [string]: string }, patterns = {}, {}
	for kind, list in Matters.list do
		for _, want in list do
			if string.sub(want, 1, 1) == "^" then
				table.insert(patterns, { want, kind })
			else
				ids[want] = kind
			end
		end
	end
	for _, e in pack.events or {} do
		if e.special == nil then
			local kind = ids[e.id]
			for _, p in if kind then {} else patterns do
				if string.find(e.id, p[1]) then
					kind = p[2]
					break
				end
			end
			e.special = kind or (if e.rare then "wonder" else nil)
		end
	end
end

return Matters
