--!strict
-- Breakable salvage definitions. Server tracks stage + rewards only; no per-screw simulation.

export type SalvageDef = {
	id: string,
	displayName: string,
	stages: number, -- visible dismantle stages
	respawnSeconds: number,
	rewards: { { material: string, min: number, max: number } },
}

local SalvageObjects: { [string]: SalvageDef } = {
	Appliance = {
		id = "Appliance",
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
		displayName = "Electrical Cabinet",
		stages = 3,
		respawnSeconds = 240,
		rewards = {
			{ material = "CopperWire", min = 2, max = 5 },
			{ material = "MixedScrap", min = 1, max = 3 },
		},
	},
}

return SalvageObjects
