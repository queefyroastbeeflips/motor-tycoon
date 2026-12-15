--!strict
-- C100 Legacy stars (SEASON1_SPECS S6): stars from lifetime earnings, nothing extra saved.
local Legacy = {}

Legacy.START = 5000000 -- lifetime earned for the first star
Legacy.STEP = 2500000 -- more per extra star
Legacy.MILESTONES = { 5, 10, 25, 50 }

-- floor((lifetime - 2,500,000) / 2,500,000) once lifetime >= 5,000,000, else 0.
function Legacy.stars(lifetime: number): number
	if lifetime ~= lifetime or lifetime < Legacy.START then
		return 0
	end
	return math.floor((lifetime - Legacy.STEP) / Legacy.STEP)
end

-- Highest milestone reached (0 if none).
function Legacy.milestone(stars: number): number
	local best = 0
	for _, m in Legacy.MILESTONES do
		if stars >= m then
			best = m
		end
	end
	return best
end

return Legacy
