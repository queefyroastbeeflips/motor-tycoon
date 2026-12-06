--!strict
-- Economy guard rails for the Ledger (planner E1). TEST VALUES; tune from telemetry.

local EconomyLimits = {}

-- Expected ceiling of honest cash per hour by tier (player attribute Tier). A player above
-- FLAG_MULTIPLIER x this in a rolling hour is flagged (not punished).
EconomyLimits.CASH_PER_HOUR = {
	[0] = 6000,
	[1] = 25000,
	[2] = 150000,
	[3] = 600000,
} :: { [number]: number }
EconomyLimits.FLAG_MULTIPLIER = 3

-- One transaction above OUTLIER_MULTIPLIER x the median of its kind (once MIN_SAMPLES exist) is flagged.
EconomyLimits.OUTLIER_MULTIPLIER = 10
EconomyLimits.MIN_SAMPLES = 5

-- Seconds between shadow-balance checks (money changed outside the Ledger).
EconomyLimits.SHADOW_CHECK_SECONDS = 10

return EconomyLimits
