--!strict
-- C153: banner text for the weekly happening (C95). Display only; nil when no happening is published.
local HappeningHelper = {}

function HappeningHelper.daysLeft(endsAt: number, now: number): number
	return math.max(0, math.ceil((endsAt - now) / 86400))
end

function HappeningHelper.bannerText(
	name: unknown,
	line: unknown,
	endsAt: unknown,
	now: number
): string?
	if type(name) ~= "string" or name == "" then
		return nil
	end
	local text = name
	if type(endsAt) == "number" then
		local d = HappeningHelper.daysLeft(endsAt, now)
		text ..= if d <= 1 then " - ends today" else " - " .. d .. " days left"
	end
	if type(line) == "string" and line ~= "" then
		text ..= ". " .. line
	end
	return text
end

return HappeningHelper
