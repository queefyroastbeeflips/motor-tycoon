--!strict
-- Material catalog. Values are ILLUSTRATIVE TEST VALUES ONLY (see docs/MASTER_PLAN.md section 13).

export type MaterialDef = {
	id: string,
	displayName: string,
	category: string,
	rawValue: number, -- coins per unit when sold raw
	weight: number, -- cargo weight per unit (test values)
	processedInto: string?, -- material id produced by the metal press, if any
}

local Materials: { [string]: MaterialDef } = {
	MixedScrap = {
		id = "MixedScrap",
		displayName = "Mixed Scrap",
		category = "Scrap",
		weight = 2,
		rawValue = 2,
		processedInto = nil,
	},
	SteelSheet = {
		id = "SteelSheet",
		displayName = "Steel Sheet",
		category = "Metal",
		weight = 5,
		rawValue = 5,
		processedInto = "SteelBundle",
	},
	CopperWire = {
		id = "CopperWire",
		displayName = "Copper Wire",
		category = "Metal",
		weight = 3,
		rawValue = 9,
		processedInto = "CopperBundle",
	},
	SteelBundle = {
		id = "SteelBundle",
		displayName = "Compressed Steel Bundle",
		category = "Bundle",
		weight = 20,
		rawValue = 26, -- 4 sheets x 5 = 20 raw, +30% press premium
		processedInto = nil,
	},
	CopperBundle = {
		id = "CopperBundle",
		displayName = "Compressed Copper Bundle",
		category = "Bundle",
		weight = 14,
		rawValue = 47, -- 4 wire x 9 = 36 raw, +30% press premium
		processedInto = nil,
	},
}

return Materials
