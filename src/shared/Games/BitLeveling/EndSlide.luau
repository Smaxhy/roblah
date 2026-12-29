--[[
	HOW FAR YOU SLIDE IN ONE FRAME (BitLeveling, ORIGINAL GAME CONTENT; act 5 of the Measure, its third stage: "It
	weighs"). The floor tips; whoever is on the lower half slides toward the low wall, the high half stands. The server
	(server/HunterLive/Measure/End) says from when to when, which way and how fast; every player's own client moves its
	own Hunter by this, every frame (client/EndLook). Nothing in here knows how fast the frames come: over a slide the
	way is the same at 144 of them a second and at 8.

		EndSlide.speed(S, t, low) -> studs a second     at a moment of the shared clock: gently in, gently out, gently
		                                                off the middle line, and gently to rest before the wall
		EndSlide.step(S, low, now, dt) -> studs          how far along S.dir in the frame that ended `now` and took `dt`

	S: { from, untilT, speed, half }    `low`: how far down from the middle they stand (under 0: the high side);
	`half`: how far down anybody may slide (short of the wall)
]]
local EndSlide = { EASE = 0.35, SOFT = 2.5, LONGEST = 0.25 } -- (a frame longer than that was no frame: a freeze)

function EndSlide.speed(S: any, t: number, low: number): number
	if t <= S.from or t >= S.untilT or low <= 0 or low >= S.half then
		return 0
	end
	local k = math.clamp(math.min(t - S.from, S.untilT - t) / EndSlide.EASE, 0, 1)
	local where = math.min(1, 0.25 + low / EndSlide.SOFT, 0.04 + (S.half - low) / EndSlide.SOFT)
	return S.speed * k * k * (3 - 2 * k) * where
end

function EndSlide.step(S: any, low: number, now: number, dt: number): number
	if low <= 0 or low >= S.half then
		return 0
	end
	dt = math.clamp(dt, 0, EndSlide.LONGEST)
	-- (a long frame is added up in short pieces, or its beginning and its end would count as its middle)
	local n = math.max(1, math.ceil(dt / 0.02))
	local way = 0
	for i = 1, n do
		way += EndSlide.speed(S, now - dt + (i - 0.5) * dt / n, low + way) * dt / n
	end
	return math.min(way, S.half - low)
end

return EndSlide
