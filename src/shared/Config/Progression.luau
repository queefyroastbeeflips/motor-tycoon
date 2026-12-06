--!strict
-- Progression tiers. A tier unlocks when lifetime earnings (PlayerData.stats.totalEarned) pass the
-- threshold. Shops mark items "Restricted" with an unlockTier; use Config/Tiers.of(unlocks) for the current tier.
-- Thresholds are test values (QUESTIONS Q11: 1,500 / 60,000 / 300,000; docs/ECONOMY.md).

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
		earned = 60000,
		message = "Tier 2 reached! Heavy equipment is now sold at Ironworks, and the Apex Engine is on sale at the garage.",
	},
	{
		tier = 3,
		earned = 300000,
		message = "Tier 3 reached! Monster Tires are on sale at the garage, and you are a Magnate.",
	},
	{
		tier = 4,
		earned = 800000,
		message = "Tier 4 reached! The Industrial Shredder is on sale at Miller's Hardware.",
	},
	{
		tier = 5,
		earned = 2500000,
		message = "Tier 5 reached! The Wrecking Crane is on sale at Miller's Hardware. You run the biggest salvage yard in the county.",
	},
}

return Progression
