--!strict
-- C114: pure text for the Legacy stars line and the Ironworks Teardown briefing/result. Inputs are the attributes the
-- server publishes; nothing here trusts or changes game state.
local LegacyHelper = {}

function LegacyHelper.starsLine(Legacy: any, stars: unknown): string
	local n = if type(stars) == "number"
			and stars == stars
			and stars > 0
		then math.floor(stars)
		else 0
	if n == 0 then
		return "Legacy stars: 0 (first star at $" .. Legacy.START .. " earned)"
	end
	local nextMark = 0
	for _, m in Legacy.MILESTONES do
		if m > n then
			nextMark = m
			break
		end
	end
	return "Legacy stars: "
		.. n
		.. (if nextMark > 0 then " (next milestone " .. nextMark .. ")" else " (top milestone)")
end

-- Briefing while the contract is open. secondsLeft is clamped at 0.
function LegacyHelper.briefing(
	LC: any,
	active: unknown,
	steps: unknown,
	ends: unknown,
	now: number
): string
	if active ~= true then
		return "No Ironworks Teardown right now. It appears once a day, 18:00-22:00 UTC."
	end
	local done = if type(steps) == "number" then math.clamp(math.floor(steps), 0, LC.STEPS) else 0
	local left = if type(ends) == "number" then math.max(0, math.floor(ends - now)) else 0
	return ("Ironworks Teardown: %d / %d steps, %d min %02d s left. Needs tool tier %d. %d+ steps earns the Epic part."):format(
		done,
		LC.STEPS,
		left // 60,
		left % 60,
		LC.MIN_TIER,
		LC.MIN_STEPS_PART
	)
end

-- Result line from "finished|steps|coins"; "" when there is nothing to show.
function LegacyHelper.result(raw: unknown): string
	if type(raw) ~= "string" then
		return ""
	end
	local f, steps, coins = string.match(raw, "^([01])|(%d+)|(%d+)$")
	if not f or not steps or not coins then
		return ""
	end
	return (if f == "1" then "Teardown finished" else "Teardown timed out (half pool)")
		.. ": your steps "
		.. steps
		.. ", paid $"
		.. coins
end

function LegacyHelper.starCount(stars: unknown): number
	if type(stars) ~= "number" or stars ~= stars or stars <= 0 then
		return 0
	end
	return math.floor(stars)
end

-- Compact badge appended to player nameplates, yard signs, and leaderboard rows when LegacyStars >= 1.
function LegacyHelper.starBadge(stars: unknown): string
	local n = LegacyHelper.starCount(stars)
	return if n > 0 then string.format("[\u{2605}%d]", n) else ""
end

function LegacyHelper.formatNameplate(displayName: string, stars: unknown): string
	local badge = LegacyHelper.starBadge(stars)
	return if badge ~= "" then displayName .. " " .. badge else displayName
end

function LegacyHelper.formatYardSign(baseTitle: string, stars: unknown): string
	local badge = LegacyHelper.starBadge(stars)
	return if badge ~= "" then baseTitle .. " " .. badge else baseTitle
end

return LegacyHelper
