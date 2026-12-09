-- Codes (DETAILS_BOOK 13): once per player, end dates, small rewards only.
local load = newServer({}, nil)
local Codes = load("Codes")

local code, def, why = Codes.check(" launch ", {}, 1800000000)
check(code == "LAUNCH" and def ~= nil and why == nil, "typed in any case with spaces")
code, def, why = Codes.check("LAUNCH", { [Codes.key("LAUNCH")] = true }, 1800000000)
check(code == nil and why == "used", "once per player")
code, def, why = Codes.check("SCRAPPY", {}, 1803859200)
check(code == nil and why == "expired", "end date")
code, def, why = Codes.check("FREEMONEY", {}, 0)
check(code == nil and why == "unknown", "unknown code")
code, def, why = Codes.check(string.rep("A", 500), {}, 0)
check(why == "unknown", "very long input refused")
for name, c in Codes.LIST do
	check(Codes.normalize(name) == name, name .. " is already tidy")
	check(#name <= Codes.MAX_LENGTH, name .. " short enough")
	if c.reward.kind == "coins" then
		check(
			(c.reward.amount or 0) > 0 and (c.reward.amount or 0) < 1000,
			name .. " gives a little coin only"
		)
	end
end
