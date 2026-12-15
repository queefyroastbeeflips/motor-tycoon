--!strict
-- C91 Good Samaritan (flag goodSamaritan): each winch rescue pays a small extra reward from the world (Ledger source,
-- never taken from another player) and the 10th rescue earns the title. Test values; the owner tunes them.
local GoodSamaritan = {}

GoodSamaritan.BONUS = 40 -- coins per rescue, on top of the site pay
GoodSamaritan.TITLE_AT = 10 -- rescues for the "Good Samaritan" title
GoodSamaritan.STAT = "rescues" -- key in data.stats (a free dict, so no schema bump)

-- Pure: the bonus for a rescue number n (1-based) and whether this is the one that earns the title.
function GoodSamaritan.rewardFor(n: number): (number, boolean)
	if n < 1 or n ~= n then
		return 0, false
	end
	return GoodSamaritan.BONUS, n == GoodSamaritan.TITLE_AT
end

return GoodSamaritan
