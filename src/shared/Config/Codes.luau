--!strict
-- Codes (DETAILS_BOOK section 13): typed in Settings > Codes, each works once per player until its end date.
-- Rewards are small and never power: a paint, a plate frame, or a little coin (at most about 10 minutes of tier-0
-- income, so under 1,000). A used code is saved as discoveries["code_<CODE>"]. Add one code per update at the END,
-- and post it in the group and Discord. `expires` is a Unix time in UTC (os.time()).
local Codes = {}

export type Reward = {
	kind: "coins" | "paint" | "plate",
	amount: number?,
	discovery: string?,
	label: string,
}
export type Code = { expires: number, reward: Reward }

Codes.MAX_LENGTH = 20

Codes.LIST = {
	-- Launch paint: unlocks "Launch Silver" in the paint menu (Config/Paint requiresDiscovery = "code_LAUNCH").
	LAUNCH = { expires = 1811808000, reward = { kind = "paint", label = "Launch Silver paint" } }, -- 2027-06-01
	SCRAPPY = { expires = 1803859200, reward = { kind = "coins", amount = 500, label = "$500" } }, -- 2027-03-01
} :: { [string]: Code }

-- What the player typed, tidied: upper case, letters and digits only.
function Codes.normalize(text: string): string
	return (string.upper(text):gsub("[^%w]", ""))
end

function Codes.key(code: string): string
	return "code_" .. code
end

-- The code to redeem, or nil and why: "unknown", "used" or "expired".
function Codes.check(
	text: string,
	discoveries: { [string]: any },
	now: number
): (string?, Code?, string?)
	if #text > Codes.MAX_LENGTH * 2 then
		return nil, nil, "unknown"
	end
	local code = Codes.normalize(text)
	local def = Codes.LIST[code]
	if not def then
		return nil, nil, "unknown"
	end
	if discoveries[Codes.key(code)] then
		return nil, nil, "used"
	end
	if now >= def.expires then
		return nil, nil, "expired"
	end
	return code, def, nil
end

return Codes
