--!strict
-- Progression tiers. A tier unlocks when lifetime earnings (PlayerData.stats.totalEarned) pass the
-- threshold. Shops mark items "Restricted" with an unlockTier; ShopService counts tier_1 and tier_2.
-- Thresholds are test values (see docs/ECONOMY.md).

export type Tier = {
	tier: number,
	earned: number,
	message: string,
}

local Progression: { Tier } = {
	{
		tier = 1,
		earned = 1500,
		message = "Tier 1 reached! Westfield Motors now sells the Heavy-Duty Pickup.",
	},
	{
		tier = 2,
		earned = 6000,
		message = "Tier 2 reached! Heavy equipment is now sold at Ironworks.",
	},
}

return Progression
