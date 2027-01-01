--[[
	UI SOUNDS (BitLeveling): every button in every GUI clicks, by itself, and the app has a set
	of named sounds for everything else a screen does.

		UiSounds.start()                -- (init.client) watch PlayerGui: every GuiButton there now
		                                   or added later clicks when pressed and ticks softly on
		                                   hover (not on touch screens: there's no hover there)
		UiSounds.play("purchase")       -- a named sound (the list below)
		UiSounds.hook(button)           -- a button somewhere else (a SurfaceGui on a part)
		local spin = UiSounds.spin(2.4) -- a roll: ticks that slow down, then the win sting
		spin:stop(false)                --   (stop it early; false: no sting)

	A button picks its own sounds with attributes:
		UiSound = "confirm"   what pressing it plays (any name below); "none" (or false) = silent
		UiKind = "back"       its click, by kind ("confirm", "back", "danger"): played like the
		                      plain click, only when the app doesn't play its own (UI/Motion sets
		                      it on every Kit.button by its style)
		UiHover = "tile"      what hovering it plays; "none" = silent
		Disabled = true       pressing it plays "deny" (a greyed-out button)
	and a whole panel can opt out: UiSoundsOff = true on any ancestor of its buttons (a screen
	that plays its own sound for every press, like the clash screen).
	A button whose press plays an app sound of its own (the app's sound("confirm")) isn't
	clicked over: the click waits a moment and only plays if nothing else did for that press.

	The named sounds:
		click hover tile select slider back open close tab confirm purchase deny error toast
		notify notifyLow rankUp tick spinWin ending unlock play begin card letter slam shimmer
		whoosh equip pickup sell pop danger yearTick yearLand holdStep holdGo cancel
		alertInfo alertGood alertWarn alertDanger (UI/Alerts' levels)
		tap cant year money statUp loss (by meaning: tap is click, cant is deny)
	One at a time (WEIGHT): a tap never plays over a rank-up. UiSounds.setVolume(0-1) is the
	Button and menu sounds setting.
	and the app's own older names, layered (Sfx.play("confirm") anywhere plays these):
		click confirm tab transition reroll intro resonance bossStart death defeat shatter ego

	Every one is built from the sources in Config.sfx, Roblox's own interface sounds first (see
	docs/SFX.md for each id); a source that can't load just leaves its layer out.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Sfx = require(script.Parent:WaitForChild("Sfx"))

local UiSounds = {}

local function L(src: string, vol: number, pitch: any, extra: any?): any
	local l = extra or {}
	l.src = src
	l.vol = vol
	l.pitch = pitch
	return l
end
-- one of several sources, picked fresh every time
local function A(srcs: { string }, vol: number, pitch: any, extra: any?): any
	local list = {}
	for _, s in srcs do
		local l = table.clone(extra or {})
		table.insert(list, L(s, vol, pitch, l))
	end
	return { any = list }
end

local HOVERS = { "ui_hover1", "ui_hover2", "ui_hover3" }
local WHOOSHES = { "ui_whoosh1", "ui_whoosh2", "ui_whoosh3", "ui_whoosh4" }

-- ── the cues ────────────────────────────────────────────────────────────────
local CUES: { [string]: any } = {
	-- pressing and pointing
	click = { layers = { A({ "ui_click", "ui_click2" }, 0.34, { 0.97, 1.05 }) } },
	hover = { layers = { A(HOVERS, 0.12, { 0.98, 1.04 }) }, gap = 0.05 },
	tile = { layers = { A(HOVERS, 0.16, { 1, 1.06 }), L("ho_bell", 0.025, { 1.9, 2.1 }, { len = 0.3, fade = 0.2, chance = 0.5 }) }, gap = 0.05 },
	select = { layers = { L("ui_select2", 0.34, { 0.98, 1.03 }), L("ui_click", 0.1, 1.2) } },
	slider = { layers = { L("eng_slider", 0.3, { 0.95, 1.1 }) }, gap = 0.03 },
	back = { layers = { A({ "ui_back", "ui_back2" }, 0.32, { 0.98, 1.02 }) } },
	-- sheets and tabs
	open = { layers = { A({ "ui_swipe", "ui_swipe2" }, 0.3, { 1, 1.08 }), L("ui_sweep", 0.08, 1.15, { chance = 0.5 }) } },
	close = { layers = { L("ui_paper", 0.3, { 0.95, 1.02 }), L("ui_back", 0.08, 1.1, { delay = 0.03 }) } },
	tab = { layers = { L("ui_tab", 0.32, { 0.98, 1.04 }) } },
	-- yes, no, done
	confirm = { layers = { L("ui_select", 0.34, { 0.99, 1.02 }), L("rb_checkpoint", 0.07, { 1.45, 1.5 }, { len = 0.5, fade = 0.3 }) } },
	purchase = { layers = { A({ "ui_purchase", "ui_purchase2" }, 0.38, { 0.99, 1.01 }), L("ui_coins", 0.15, 1.05, { delay = 0.05, len = 1, fade = 0.4 }) } },
	deny = { layers = { L("ui_negative", 0.36, { 0.98, 1.02 }) } },
	error = { layers = { L("ui_delete", 0.32, 0.9), L("ui_negative", 0.2, 0.8, { delay = 0.08 }) } },
	-- things that arrive
	toast = { layers = { L("ui_toast", 0.26, { 0.99, 1.02 }, { len = 1.4, fade = 0.5 }) } },
	notify = { layers = { L("ui_notify", 0.32, 1, { len = 1.8, fade = 0.5 }) } },
	notifyLow = { layers = { L("ui_notifyLow", 0.3, 1, { len = 2, fade = 0.6 }) } },
	rankUp = { layers = {
		L("ui_aura", 0.38, 1, { len = 1.2, fade = 0.35 }),
		L("mg_powerup", 0.22, 1, { delay = 0.05 }),
		L("mg_deepboom", 0.18, 1.2, { len = 1.2, fade = 0.6 }),
		L("ho_tree", 0.18, 1.1, { delay = 0.3, len = 2.2, fade = 1 }),
	}, duck = { 0.5, 1.6 } },
	ending = { layers = {
		L("mg_stinger", 0.3, 0.9, { len = 3, fade = 1.5 }),
		L("he_shimmer", 0.16, 0.85, { attack = 0.4, len = 3.2, fade = 1.6 }),
		L("ct_gong", 0.12, 1.2, { delay = 0.1, len = 3, fade = 1.5 }),
	}, duck = { 0.6, 3 }, prio = 3 },
	unlock = { layers = { L("ui_stinger", 0.32, 1), L("ho_tree", 0.14, 1.2, { delay = 0.1, len = 1.6, fade = 0.8 }) } },
	-- rolls and spins
	tick = { layers = { A({ "ui_tick", "ui_tick2" }, 0.26, { 1, 1.12 }, { len = 0.12, fade = 0.03 }) }, gap = 0.02 },
	spinWin = { layers = {
		L("rb_victory", 0.3, 1),
		L("ui_stinger", 0.28, 1, { delay = 0.02 }),
		L("ho_tree", 0.14, 1.2, { delay = 0.15, len = 1.6, fade = 0.8 }),
	}, duck = { 0.55, 1.2 } },
	-- the title and the opening
	play = { layers = {
		L("gt_open", 0.42, { 0.95, 1 }),
		L("ui_sweep", 0.2, 0.9),
		L("ho_bell", 0.14, 1, { delay = 0.12, len = 1.2, fade = 0.6 }),
		L("mg_deepboom", 0.24, 0.9, { delay = 0.15, len = 2, fade = 1 }),
	}, duck = { 0.6, 1.2 } },
	begin = { layers = {
		L("ui_select", 0.32, 0.92),
		L("mg_rise2", 0.3, 1),
		L("mg_deepboom", 0.3, 0.85, { delay = 0.55, len = 2.2, fade = 1.1 }),
		L("ho_chimes2", 0.16, 1, { delay = 0.55, len = 2, fade = 1 }),
	}, duck = { 0.5, 1.5 } },
	card = { layers = { A(WHOOSHES, 0.3, { 0.95, 1.05 }), L("ui_click2", 0.1, 0.8, { delay = 0.32 }) } },
	letter = { layers = { L("bl_boxing", 0.22, { 1.5, 1.7 }, { len = 0.25, fade = 0.1 }), L("ui_tick", 0.12, { 0.8, 0.9 }) }, gap = 0.02 },
	slam = { layers = {
		L("mg_deepboom", 0.6, 0.9, { len = 2.6, fade = 1.3 }),
		L("ct_gong", 0.3, 0.8, { delay = 0.05, len = 5, fade = 2.5 }),
		L("gt_open", 0.3, 0.8),
		L("wi_sonic", 0.22, 1.1, { len = 1.6, fade = 1 }),
	}, duck = { 0.45, 2.2 }, prio = 3 },
	shimmer = { layers = { L("he_fall", 0.22, 1.25, { len = 1.6, fade = 0.8 }), L("ho_tree", 0.12, 1.3, { len = 1.6, fade = 0.8 }) } },
	whoosh = { layers = { A(WHOOSHES, 0.28, { 0.9, 1.05 }) } },
	equip = { layers = { L("ui_equip", 0.32, { 0.98, 1.03 }) } },
	pickup = { layers = { L("ui_pickup", 0.32, { 0.98, 1.05 }), L("ct_crystal", 0.1, 1.2, { delay = 0.04 }) } },
	sell = { layers = { L("ui_coins", 0.3, 1, { len = 1.4, fade = 0.4 }) } },
	pop = { layers = { L("ui_pop", 0.3, { 0.98, 1.04 }) } },
	-- the alerts (UI/Alerts), one per level, each a little different every time: a soft chime
	-- for news, a bright rising pair for good news, a low double knock for a warning, and a dark
	-- thud under a low alarm for danger
	alertInfo = { layers = {
		A({ "ui_toast", "ui_bubble" }, 0.24, { 0.98, 1.04 }, { len = 1.4, fade = 0.5 }),
		L("ho_bell", 0.03, { 1.85, 2.05 }, { delay = 0.04, len = 0.6, fade = 0.4, chance = 0.6 }),
	}, gap = 0.4 },
	alertGood = { layers = {
		L("ui_notify", 0.3, { 0.99, 1.03 }, { len = 1.8, fade = 0.5 }),
		L("ho_chimes1", 0.08, { 1.15, 1.25 }, { delay = 0.06, len = 1, fade = 0.5 }),
	}, gap = 0.4 },
	alertWarn = { layers = {
		L("ui_notifyLow", 0.28, { 0.97, 1.01 }, { len = 2, fade = 0.6 }),
		L("ui_indicator", 0.12, { 0.82, 0.86 }, { delay = 0.05, rep = 2, gap = 0.16, len = 0.3, fade = 0.1 }),
	}, gap = 0.5 },
	alertDanger = { layers = {
		L("ui_notifyLow", 0.3, { 0.84, 0.88 }, { len = 2, fade = 0.6 }),
		L("mg_deepboom", 0.12, { 1.25, 1.35 }, { len = 0.9, fade = 0.5 }),
		L("ui_indicator", 0.14, { 0.74, 0.78 }, { delay = 0.08, rep = 3, gap = 0.14, len = 0.3, fade = 0.1 }),
	}, gap = 0.6, prio = 3 },
	-- (UI/Motion) a button that warns: a firmer, lower click
	danger = { layers = { L("ui_select", 0.3, { 0.8, 0.84 }), L("mg_deepboom", 0.08, 1.6, { len = 0.6, fade = 0.4 }) } },
	-- the year turning (UI/Hud): the numbers roll, the new age lands
	yearTick = { layers = { A({ "ui_tick", "ui_tick2" }, 0.16, { 1.05, 1.15 }, { len = 0.12, fade = 0.03 }) }, gap = 0.03 },
	yearLand = { layers = {
		L("ui_pop", 0.3, { 1, 1.04 }),
		L("ho_bell", 0.06, { 1.6, 1.7 }, { delay = 0.03, len = 0.8, fade = 0.5 }),
		L("rb_checkpoint", 0.05, 1.5, { len = 0.5, fade = 0.3 }),
	} },
	-- holding the year button: a step for each mark the fill passes, and the go when you let go
	holdStep = { layers = { L("ui_tick", 0.28, 1), L("ct_crystal", 0.08, 1.3, { delay = 0.01 }) }, gap = 0.05 },
	holdGo = { layers = { L("ui_select", 0.3, 1.05), L("ui_sweep", 0.12, 1.2) } },
	cancel = { layers = { L("ui_back", 0.24, 0.9) } },
	-- ── the app's older names, layered ──
	transition = { layers = { L("ui_sweep", 0.3, { 0.95, 1.05 }), A(WHOOSHES, 0.12, { 0.8, 0.9 }, { delay = 0.05 }) } },
	reroll = { layers = {
		L("ui_tally", 0.3, { 1, 1.06 }, { len = 1.4, fade = 0.4 }),
		L("ui_tick", 0.15, 1.2, { rep = 5, gap = 0.05, pitchStep = 1.04, repFall = 0.95 }),
	} },
	intro = { layers = { L("mg_deepboom", 0.4, 0.95, { len = 2.4, fade = 1.2 }), L("he_fall", 0.15, 0.8, { delay = 0.15, len = 2, fade = 1 }) } },
	resonance = { layers = { L("ui_aura", 0.34, { 0.9, 0.95 }, { len = 1.1, fade = 0.35 }), L("ho_chimes1", 0.14, 0.9, { delay = 0.05, len = 1.2, fade = 0.3 }) } }, -- (cut short: the aura runs on, and a few picks in a row piled up)
	bossStart = { layers = {
		L("ct_gong", 0.34, 0.8, { len = 4, fade = 2 }),
		L("mg_deepboom", 0.42, 0.8, { len = 2.5, fade = 1.2 }),
		L("mo_crabRoar", 0.22, 0.7, { delay = 0.25, len = 2.4, fade = 1 }),
		L("mg_warp", 0.2, 0.9),
	}, duck = { 0.4, 1.8 }, prio = 3 },
	death = { layers = { L("he_fall", 0.32, 0.75, { len = 3.6, fade = 1.8 }), L("ct_gong", 0.16, 0.6, { delay = 0.2, len = 4, fade = 2 }) }, prio = 3 },
	defeat = { layers = { L("mg_rumbledecay", 0.32, 0.9, { len = 3.5, fade = 1.5 }), L("ui_negative", 0.18, 0.7) }, prio = 2 },
	shatter = { layers = { L("gt_glass", 0.3, { 1.1, 1.2 }, { len = 1.6, fade = 0.6 }), L("ac_poof1", 0.14, 0.9) } },
	ego = { layers = { L("ac_transform", 0.34, 0.9), L("vo_reverse", 0.22, 0.8), L("mg_deepboom", 0.2, 1.1, { len = 1.5, fade = 0.8 }) } },
}
-- THE FAMILY (docs/GUI.md): what a screen says, by meaning. Soft, short, a little different each
-- time, and ONE AT A TIME: each has a weight and the seconds it has the ear for. A lighter one that
-- comes in that time isn't played; a heavier one, or the same weight once it's over, fades it out.
CUES.money = { layers = { L("ui_coins", 0.24, { 1, 1.06 }, { len = 0.9, fade = 0.4 }), L("ui_pickup", 0.1, { 1.1, 1.16 }) } }
CUES.statUp = { layers = { L("ui_pickup", 0.24, { 1.02, 1.08 }), L("ho_bell", 0.07, { 1.5, 1.58 }, { delay = 0.07, len = 0.7, fade = 0.4 }) } }
CUES.loss = { layers = { L("ui_notifyLow", 0.2, { 0.9, 0.94 }, { len = 1.2, fade = 0.5 }) } }
CUES.year = CUES.yearLand
-- a chest's lid (UI/ChestPop), by how good the best thing in it is: coins; a find; one you'll remember
CUES.chest1 = { layers = { L("ui_pickup", 0.3, { 0.98, 1.04 }), L("ui_coins", 0.22, { 1, 1.05 }, { delay = 0.05, len = 0.9, fade = 0.4 }) } }
CUES.chest2 = { layers = { L("ui_stinger", 0.28, { 1, 1.03 }), L("ui_coins", 0.16, 1.05, { delay = 0.08, len = 1, fade = 0.4 }), L("ho_tree", 0.12, 1.25, { delay = 0.1, len = 1.4, fade = 0.7 }) } }
CUES.chest3 = { layers = {
	L("ui_aura", 0.34, 1.05, { len = 1.1, fade = 0.35 }),
	L("rb_victory", 0.28, 1, { delay = 0.04 }),
	L("mg_deepboom", 0.16, 1.2, { len = 1.2, fade = 0.6 }),
	L("ho_tree", 0.16, 1.15, { delay = 0.25, len = 2, fade = 1 }),
}, duck = { 0.55, 1.3 } }
-- a power (UI/PowerPick): three cards come up out of the quiet; the one you take closes round you
CUES.powerOpen = { layers = {
	L("mg_rise2", 0.2, 1.12, { len = 1.2, fade = 0.6 }),
	A(WHOOSHES, 0.16, { 0.8, 0.9 }, { delay = 0.12 }),
	L("ho_chimes2", 0.14, 1.05, { delay = 0.32, len = 1.6, fade = 0.9 }),
}, duck = { 0.6, 1 } }
CUES.powerTake = { layers = {
	L("ui_select", 0.3, 1),
	L("ui_aura", 0.3, 1.1, { delay = 0.02, len = 1, fade = 0.35 }),
	L("mg_deepboom", 0.16, 1.3, { len = 1, fade = 0.5 }),
	L("ho_bell", 0.1, 1.2, { delay = 0.1, len = 1.1, fade = 0.6 }),
}, duck = { 0.6, 0.9 } }
-- a card that matters (UI/SpecialCard), as its light comes: one short breath each, under two seconds, a
-- different one for each kind, and quiet enough to read over. A farewell is one low bell.
CUES.cardStory = { layers = {
	L("mg_rise2", 0.14, 1.2, { len = 0.9, fade = 0.5 }),
	L("ho_chimes2", 0.13, 1, { delay = 0.2, len = 1.5, fade = 0.9 }),
}, duck = { 0.75, 0.9 } }
CUES.cardTurn = { layers = {
	A(WHOOSHES, 0.18, { 0.72, 0.78 }),
	L("ct_gong", 0.1, 1.45, { delay = 0.16, len = 1.5, fade = 1 }),
	L("ho_bell", 0.07, 0.95, { delay = 0.3, len = 1.2, fade = 0.7 }),
}, duck = { 0.75, 0.9 } }
CUES.cardFamily = { layers = {
	L("ho_chimes1", 0.13, 0.94, { len = 1.4, fade = 0.8 }),
	L("ho_bell", 0.07, 1.26, { delay = 0.14, len = 1, fade = 0.6 }),
	L("ho_bell", 0.06, 1.5, { delay = 0.3, len = 1.1, fade = 0.7 }),
}, duck = { 0.8, 0.8 } }
CUES.cardLoss = { layers = {
	L("ho_bell", 0.11, 0.56, { len = 2, fade = 1.4 }),
	L("he_fall", 0.08, 0.62, { delay = 0.1, len = 1.9, fade = 1.2 }),
}, duck = { 0.6, 1.8 } }
CUES.cardWonder = { layers = {
	L("ho_tree", 0.17, 1.22, { len = 1.7, fade = 0.9 }),
	L("he_shimmer", 0.1, 1.1, { delay = 0.1, attack = 0.2, len = 1.6, fade = 0.9 }),
	L("ui_pickup", 0.1, 1.3, { delay = 0.06 }),
}, duck = { 0.75, 1 } }
CUES.cardCrown = { layers = {
	L("mg_deepboom", 0.2, 0.95, { len = 1.5, fade = 0.9 }),
	L("ui_aura", 0.2, 0.9, { delay = 0.1, len = 1, fade = 0.4 }),
	L("ct_gong", 0.09, 1.1, { delay = 0.22, len = 1.8, fade = 1.2 }),
}, duck = { 0.65, 1.2 } }
-- a card you play (UI/PlayedCard): somebody answers, a clock starts and runs out, something found, a
-- push that holds, a beat met or missed, and how it went
CUES.talkLine = { layers = { L("ui_bubble", 0.16, { 0.94, 1.06 }, { len = 0.5, fade = 0.25 }) }, gap = 0.1 }
CUES.clockStart = { layers = { L("ui_tick", 0.24, 0.8), L("ho_bell", 0.05, 1.1, { delay = 0.03, len = 0.8, fade = 0.5 }) } }
CUES.clockTick = { layers = { L("ui_tick", 0.3, { 0.84, 0.88 }), L("ui_indicator", 0.06, 0.8, { len = 0.25, fade = 0.1 }) } }
CUES.found = { layers = { L("ui_pickup", 0.2, { 0.98, 1.04 }), L("ct_crystal", 0.08, 1.15, { delay = 0.04 }) } }
CUES.beatHit = { layers = { L("ui_tick2", 0.26, { 1, 1.04 }), L("ho_bell", 0.05, { 1.2, 1.26 }, { len = 0.5, fade = 0.3 }) }, gap = 0.02 }
CUES.beatMiss = { layers = { L("ui_negative", 0.14, { 0.8, 0.84 }, { len = 0.3, fade = 0.15 }) }, gap = 0.05 }
CUES.handsGood = { layers = { L("ui_stinger", 0.24, 1), L("ho_tree", 0.1, 1.2, { delay = 0.08, len = 1.3, fade = 0.7 }) } }
CUES.handsPoor = { layers = { L("ui_notifyLow", 0.22, 0.86, { len = 1.1, fade = 0.5 }) } }
local ALIAS = { tap = "click", cant = "deny", win = "statUp", lose = "loss", ageUp = "year", coin = "money" }
local WEIGHT: { [string]: { number } } = {
	hover = { 0, 0.04 }, tile = { 0, 0.04 }, slider = { 0, 0.03 }, tick = { 0, 0.02 }, yearTick = { 0, 0.02 },
	click = { 1, 0.08 }, select = { 1, 0.1 }, back = { 1, 0.1 }, tab = { 1, 0.12 }, cancel = { 1, 0.1 }, holdStep = { 1, 0.05 }, pop = { 1, 0.1 },
	open = { 2, 0.16 }, close = { 2, 0.16 }, confirm = { 2, 0.2 }, danger = { 2, 0.2 }, holdGo = { 2, 0.2 }, equip = { 2, 0.25 }, pickup = { 2, 0.2 }, whoosh = { 2, 0.15 },
	deny = { 3, 0.2 }, error = { 3, 0.25 }, yearLand = { 3, 0.3 }, year = { 3, 0.3 },
	money = { 3, 0.35 }, sell = { 3, 0.35 }, purchase = { 3, 0.4 }, statUp = { 3, 0.35 }, loss = { 3, 0.35 },
	toast = { 3, 0.4 }, notify = { 3, 0.4 }, notifyLow = { 3, 0.4 }, alertInfo = { 3, 0.4 }, alertGood = { 3, 0.4 },
	alertWarn = { 4, 0.6 }, alertDanger = { 5, 0.7 },
	chest1 = { 4, 0.3 }, chest2 = { 5, 0.5 }, chest3 = { 6, 0.8 },
	powerOpen = { 5, 0.4 }, powerTake = { 6, 0.6 },
	cardStory = { 5, 0.6 }, cardTurn = { 5, 0.6 }, cardFamily = { 5, 0.6 }, cardLoss = { 5, 0.9 }, cardWonder = { 5, 0.6 }, cardCrown = { 5, 0.7 },
	talkLine = { 2, 0.1 }, clockStart = { 3, 0.2 }, clockTick = { 3, 0.2 }, found = { 3, 0.25 },
	beatHit = { 1, 0.02 }, beatMiss = { 1, 0.05 }, handsGood = { 4, 0.5 }, handsPoor = { 4, 0.5 },
	unlock = { 5, 0.8 }, spinWin = { 5, 0.8 }, rankUp = { 6, 1.4 }, ending = { 6, 1.4 },
}
UiSounds.WEIGHT = WEIGHT
UiSounds.level = 1 -- (Settings, Button and menu sounds: 0.7 there is as recorded)
function UiSounds.setVolume(v: number?)
	UiSounds.level = math.clamp(v or 0.7, 0, 1) / 0.7
end
UiSounds.dropped = 0 -- (tests)
local ear: any = nil -- what has the ear: { name, weight, till, opts }
UiSounds.CUES = CUES

-- the app's own names that UiSounds plays layered (Sfx.play(name) anywhere)
UiSounds.OVERRIDES = { "click", "confirm", "tab", "transition", "reroll", "intro", "resonance", "bossStart", "death", "defeat", "shatter", "ego" }

local started = false
local hooked = setmetatable({}, { __mode = "k" })
local lastHover = 0
UiSounds.presses = 0 -- (tests read these)
UiSounds.hovers = 0
UiSounds.played = {} :: { string }
local defer = (task :: any).defer or function(f: () -> ())
	f()
end

function UiSounds.has(name: string): boolean
	return CUES[name] ~= nil
end

local function hush(o: any)
	o.stopped = true
	for _, s in o.voices or {} do
		pcall(function()
			game:GetService("TweenService"):Create(s, TweenInfo.new(0.06), { Volume = 0 }):Play()
			task.delay(0.08, function()
				pcall(function()
					s:Stop()
				end)
			end)
		end)
	end
end

local bank: any = nil
local function world(): any
	if bank == nil then
		bank = false
		pcall(function()
			bank = require((script.Parent :: any):FindFirstChild("WorldSfx") :: any)
		end)
	end
	return bank or nil
end
function UiSounds.play(name: string, opts: any?)
	if not CUES[name] and ALIAS[name] then
		name = ALIAS[name]
	end
	-- (in a cutscene a window's chime is the scene's own sound, or nothing)
	local W = world()
	local to = if W and W.filming() then ((W.CAST or {}).ui or {})[name] else nil
	if to == false then
		return
	elseif to then
		pcall(W.play, to[1], nil, { volume = to[2] * math.clamp((opts and opts.volume) or 1, 0.4, 1.2), pitch = to[3], prio = 3 })
		return
	end
	local cue = CUES[name]
	if not cue then
		-- not one of ours: the app's own sound by that name, if there is one
		pcall(Sfx.play, name, opts)
		return
	end
	local o = table.clone(opts or {})
	o.bus = "ui"
	o.name = name
	o.volume = (o.volume or 1) * UiSounds.level
	local w = WEIGHT[name]
	if UiSounds.level <= 0 and w then
		return
	end
	if w and not o.at then
		local now = os.clock()
		if ear and now < ear.till then
			if w[1] < ear.weight or (w[1] == ear.weight and w[1] > 0) then
				UiSounds.dropped += 1
				return
			end
		end
		if ear and w[1] > 0 then
			hush(ear.opts)
		end
		o.voices = {}
		if w[1] > 0 then
			ear = { name = name, weight = w[1], till = now + w[2], opts = o }
		end
	end
	table.insert(UiSounds.played, name)
	if #UiSounds.played > 64 then
		table.remove(UiSounds.played, 1)
	end
	pcall(Sfx.recipe, cue, o.at, o)
end

local function attr(b: Instance, key: string): any
	local ok, v = pcall(function()
		return b:GetAttribute(key)
	end)
	return if ok then v else nil
end

-- a panel that opted all its buttons out (UiSoundsOff on an ancestor)
local function quietPanel(b: Instance): boolean
	local ok, quiet = pcall(function()
		local p = b.Parent
		while p do
			if p:GetAttribute("UiSoundsOff") == true then
				return true
			end
			if p:IsA("LayerCollector") then
				return false
			end
			p = p.Parent
		end
		return false
	end)
	return ok and quiet == true
end

local function touchOnly(): boolean
	local ok, yes = pcall(function()
		return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	end)
	return ok and yes == true
end

local function silent(v: any): boolean
	return v == "none" or v == "" or v == false
end

local function pressed(b: Instance)
	local cue = attr(b, "UiSound")
	if silent(cue) or quietPanel(b) then
		return
	end
	UiSounds.presses += 1
	if attr(b, "Disabled") == true then
		UiSounds.play("deny")
		return
	end
	if type(cue) == "string" then
		UiSounds.play(cue)
		return
	end
	-- (UI/Motion) a button's kind picks its click: UiKind = "confirm", "back" or "danger"
	local kind = attr(b, "UiKind")
	local click = if type(kind) == "string" and CUES[kind] then kind else "click"
	-- the app may play its own sound for this press (its handler can run before or after this
	-- one): it leads, and the click stays out of its way
	local stamp = os.clock()
	defer(function()
		if Sfx.lastAny() >= stamp - 0.03 then
			return
		end
		UiSounds.play(click)
	end)
end

local function hovered(b: Instance)
	local cue = attr(b, "UiHover")
	if silent(cue) or silent(attr(b, "UiSound")) or quietPanel(b) then
		return
	end
	if touchOnly() then
		return
	end
	local now = os.clock()
	if now - lastHover < 0.045 then
		return
	end
	lastHover = now
	UiSounds.hovers += 1
	UiSounds.play(if type(cue) == "string" then cue else "hover")
end

-- ONE TOUCH FOR EVERY BUTTON: whatever made it, it sinks as a finger lands, comes back with a small
-- bounce and wears the focus ring for a pad (UI/Motion). Given to a button the first time it is
-- pointed at, so a list of hundreds costs nothing. A button with its own way (UiPress = "none", or
-- already UI/Motion's) is left alone.
local Motion: any = nil
local function touch(b: Instance)
	local function wake(kind: string, input: any?)
		if Motion == nil then
			local ok, m = pcall(function()
				return require((script.Parent :: any):WaitForChild("UI"):WaitForChild("Motion"))
			end)
			Motion = if ok then m else false
		end
		if Motion and attr(b, "UiPress") ~= "none" then
			pcall(Motion.wake, b, kind, input)
		end
	end
	pcall(function()
		(b :: any).InputBegan:Connect(function(input: any)
			local k = input.UserInputType
			if k == Enum.UserInputType.MouseButton1 or k == Enum.UserInputType.Touch then
				wake("press", input)
			end
		end)
		;(b :: any).MouseEnter:Connect(function()
			wake("hover")
		end)
		;(b :: any).SelectionGained:Connect(function()
			wake("focus")
		end)
	end)
end

-- one button: its press and its hover
function UiSounds.hook(b: Instance)
	local ok, isButton = pcall(function()
		return b:IsA("GuiButton")
	end)
	if not ok or not isButton or hooked[b] then
		return
	end
	hooked[b] = true
	touch(b)
	pcall(function()
		(b :: any).Activated:Connect(function()
			pressed(b)
		end)
	end)
	pcall(function()
		(b :: any).MouseEnter:Connect(function()
			hovered(b)
		end)
	end)
end

function UiSounds.isHooked(b: Instance): boolean
	return hooked[b] == true
end

-- watch a whole tree (PlayerGui): every button there now, and every one added later
function UiSounds.watch(root: Instance)
	pcall(function()
		for _, d in root:GetDescendants() do
			UiSounds.hook(d)
		end
	end)
	pcall(function()
		root.DescendantAdded:Connect(function(d)
			UiSounds.hook(d)
		end)
	end)
end

function UiSounds.start(root: Instance?)
	if started then
		if root then
			UiSounds.watch(root)
		end
		return
	end
	started = true
	-- the mix and the sources (init.client starts these first; this is for anyone else)
	if not Sfx.started() then
		pcall(function()
			local shared = game:GetService("ReplicatedStorage"):WaitForChild("LifeSim", 10)
			Sfx.start(require(shared:WaitForChild("Config")).sfx)
		end)
	end
	-- the app's own names play the layered versions
	for _, name in UiSounds.OVERRIDES do
		Sfx.define(name, function(opts: any?)
			UiSounds.play(name, opts)
		end)
	end
	local where = root
	if not where then
		pcall(function()
			where = Players.LocalPlayer:WaitForChild("PlayerGui", 30)
		end)
	end
	if where then
		UiSounds.watch(where)
	end
end

-- a roll: ticks that start fast and slow down over `duration`, then (unless told not to) the
-- win sting. Returns { stop(win?) }. opts: win = false (no sting), sting = a cue name.
function UiSounds.spin(duration: number?, opts: any?): any
	local dur = math.clamp(duration or 2.4, 0.3, 12)
	local o = opts or {}
	local h = { alive = true, ticks = 0 }
	local t = 0
	-- the gap grows as the wheel slows: from fast to slow
	local function nextGap(k: number): number
		return 0.045 + 0.26 * k * k
	end
	local function step()
		if not h.alive then
			return
		end
		local k = math.clamp(t / dur, 0, 1)
		h.ticks += 1
		UiSounds.play("tick", { pitch = 1 + 0.12 * (1 - k) - (if h.ticks % 2 == 0 then 0.03 else 0) })
		local gap = nextGap(k)
		t += gap
		if t < dur then
			task.delay(gap, step)
		else
			h.alive = false
			if o.win ~= false then
				task.delay(0.12, function()
					UiSounds.play(o.sting or "spinWin")
				end)
			end
		end
	end
	function h.stop(_, win: boolean?)
		if not h.alive then
			return
		end
		h.alive = false
		if win then
			UiSounds.play(o.sting or "spinWin")
		end
	end
	step()
	return h
end

return UiSounds
