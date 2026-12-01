--!strict
-- World event definitions. Launch with the first three only. Events never destroy player assets.

export type EventDef = {
	id: string,
	displayName: string,
	durationSeconds: number,
	cooldownSeconds: number,
	clue: string, -- readable in-world hint shown to players
	enabledAtLaunch: boolean,
}

local Events: { [string]: EventDef } = {
	AbandonedConvoy = {
		id = "AbandonedConvoy",
		displayName = "Abandoned Convoy",
		durationSeconds = 1200,
		cooldownSeconds = 2400,
		clue = "Hazard lights are blinking on a Pine Ridge road.",
		enabledAtLaunch = true,
	},
	CargoSpill = {
		id = "CargoSpill",
		displayName = "Cargo Spill",
		durationSeconds = 600,
		cooldownSeconds = 1500,
		clue = "A truck jackknifed near the Ironworks gate. Crates everywhere.",
		enabledAtLaunch = true,
	},
	HighwayPileup = {
		id = "HighwayPileup",
		displayName = "Highway Pileup",
		durationSeconds = 900,
		cooldownSeconds = 1800,
		clue = "Smoke is rising over the highway west of town. A pileup, and plenty of wrecks.",
		enabledAtLaunch = true,
	},
	TravelingMerchant = {
		id = "TravelingMerchant",
		displayName = "Traveling Merchant",
		durationSeconds = 900,
		cooldownSeconds = 3000,
		clue = "A battered van with a lantern is parked outside town.",
		enabledAtLaunch = true,
	},
	StormSite = {
		id = "StormSite",
		displayName = "Storm-Damaged Salvage Site",
		durationSeconds = 900,
		cooldownSeconds = 3000,
		clue = "",
		enabledAtLaunch = false,
	},
}

return Events
