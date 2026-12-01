--!strict
-- Breakable salvage definitions. Server tracks stage + rewards only; no per-screw simulation.

export type SalvageDef = {
	id: string,
	displayName: string,
	stages: number, -- visible dismantle stages
	respawnSeconds: number,
	rewards: { { material: string, min: number, max: number } },
	rareChances: { { material: string, chance: number } }?, -- per FINAL dismantle step, 1 unit each
}

-- Rare drop odds per final step (Chrome Trim / Gold Wire / Vintage Badge).
local WRECK_RARE = {
	{ material = "ChromeTrim", chance = 0.03 },
	{ material = "GoldWire", chance = 0.01 },
	{ material = "VintageBadge", chance = 0.002 },
}
-- Night wrecks double the wreck rare odds.
local NIGHT_RARE = {}
for _, r in WRECK_RARE do
	table.insert(NIGHT_RARE, { material = r.material, chance = r.chance * 2 })
end
local SMALL_RARE = {
	{ material = "ChromeTrim", chance = 0.01 },
	{ material = "GoldWire", chance = 0.003 },
}

local SalvageObjects: { [string]: SalvageDef } = {
	Appliance = {
		id = "Appliance",
		rareChances = SMALL_RARE,
		displayName = "Old Appliance",
		stages = 3,
		respawnSeconds = 180,
		rewards = {
			{ material = "SteelSheet", min = 2, max = 4 },
			{ material = "CopperWire", min = 1, max = 2 },
		},
	},
	MetalCrate = {
		id = "MetalCrate",
		displayName = "Metal Crate",
		stages = 2,
		respawnSeconds = 120,
		rewards = {
			{ material = "MixedScrap", min = 3, max = 6 },
		},
	},
	ElectricalCabinet = {
		id = "ElectricalCabinet",
		rareChances = SMALL_RARE,
		displayName = "Electrical Cabinet",
		stages = 3,
		respawnSeconds = 240,
		rewards = {
			{ material = "CopperWire", min = 2, max = 5 },
			{ material = "MixedScrap", min = 1, max = 3 },
		},
	},
	-- Heavy vehicle wreck found away from town: too much loot to carry, needs the pickup.
	CarWreck = {
		id = "CarWreck",
		rareChances = WRECK_RARE,
		displayName = "Car Wreck",
		stages = 4,
		respawnSeconds = 300,
		rewards = {
			{ material = "SteelSheet", min = 8, max = 12 },
			{ material = "CopperWire", min = 2, max = 4 },
			{ material = "MixedScrap", min = 4, max = 8 },
		},
	},
	-- Spawned by the Highway Pileup world event; same loot as a wreck but never respawns on its own.
	PileupWreck = {
		id = "PileupWreck",
		rareChances = WRECK_RARE,
		displayName = "Pileup Wreck",
		stages = 4,
		respawnSeconds = 99999,
		rewards = {
			{ material = "SteelSheet", min = 8, max = 12 },
			{ material = "CopperWire", min = 2, max = 4 },
			{ material = "MixedScrap", min = 4, max = 8 },
		},
	},
	-- Spawned by NightWreckService between 20:00 and 05:00; wreck loot with doubled rare odds.
	NightWreck = {
		id = "NightWreck",
		rareChances = NIGHT_RARE,
		displayName = "Night Wreck",
		stages = 4,
		respawnSeconds = 99999,
		rewards = {
			{ material = "SteelSheet", min = 8, max = 12 },
			{ material = "CopperWire", min = 2, max = 4 },
			{ material = "MixedScrap", min = 4, max = 8 },
		},
	},
	-- Spawned by ConditionalWreckService while the weather is Rain or Storm; same loot as a Night Wreck.
	StormWreck = {
		id = "StormWreck",
		rareChances = NIGHT_RARE,
		displayName = "Storm Wreck",
		stages = 4,
		respawnSeconds = 99999,
		rewards = {
			{ material = "SteelSheet", min = 8, max = 12 },
			{ material = "CopperWire", min = 2, max = 4 },
			{ material = "MixedScrap", min = 4, max = 8 },
		},
	},
	-- Revealed by following the Ghost Car on a stormy night (GhostCarService). Always 1 Spectral Chrome.
	GhostWreck = {
		id = "GhostWreck",
		rareChances = NIGHT_RARE,
		displayName = "Ghost Wreck",
		stages = 4,
		respawnSeconds = 99999,
		rewards = {
			{ material = "SteelSheet", min = 8, max = 12 },
			{ material = "CopperWire", min = 3, max = 5 },
			{ material = "SpectralChrome", min = 1, max = 1 },
		},
	},
	-- One per server per week at a seeded spot that the town radio reads out at 03:00 (RadioWreckService).
	RadioWreck = {
		id = "RadioWreck",
		rareChances = NIGHT_RARE,
		displayName = "Abandoned Car",
		stages = 4,
		respawnSeconds = 99999,
		rewards = {
			{ material = "SteelSheet", min = 8, max = 12 },
			{ material = "CopperWire", min = 2, max = 4 },
			{ material = "ChromeTrim", min = 1, max = 1 },
		},
	},
	-- Spawned by the Cargo Spill world event; one quick step, never respawns on its own.
	SpillCrate = {
		id = "SpillCrate",
		displayName = "Spilled Crate",
		stages = 1,
		respawnSeconds = 99999,
		rewards = {
			{ material = "MixedScrap", min = 4, max = 8 },
			{ material = "SteelSheet", min = 1, max = 3 },
			{ material = "CopperWire", min = 1, max = 3 },
		},
	},
}

return SalvageObjects
