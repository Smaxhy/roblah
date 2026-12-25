-- How often a mark of an Extreme boss lands (server/HunterLive/BossCunning), by who stands before it:
--   quick    a mark with less warning           rolls    how often they roll out of a mark
--   shut     two marks at once                  answer   the blow that answers that roll
--   killing  one of the killing string's six
-- tests/extreme_boss_check walks people through the marks and holds these to what it finds;
-- tests/scaling_check fights Extreme's bosses with them.
return {
	expert = { quick = 0.11, shut = 0.15, rolls = 0.52, answer = 0.15, killing = 0.37 },
	ordinary = { quick = 0.23, shut = 0.37, rolls = 0.62, answer = 0.24, killing = 0.55 },
	masher = { quick = 0.36, shut = 0.55, rolls = 0.3, answer = 0.6, killing = 0.9 }, -- (never waits for one: a guess)
}
