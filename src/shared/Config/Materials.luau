--!strict
-- Material catalog. Values are ILLUSTRATIVE TEST VALUES ONLY (see docs/MASTER_PLAN.md section 13).

export type MaterialDef = {
	id: string,
	displayName: string,
	category: string,
	rawValue: number, -- coins per unit when sold raw
	weight: number, -- cargo weight per unit (test values)
	processedInto: string?, -- material id produced by the metal press, if any
	rare: boolean?, -- rare finds: dropped by salvage at low odds, never pressed, never in contracts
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
	-- Region material (docs/ECONOMY_CHECK.md E3): Pine Ridge wrecks and appliances carry it.
	Aluminium = {
		id = "Aluminium",
		displayName = "Aluminium",
		category = "Metal",
		weight = 3,
		rawValue = 8,
		processedInto = "AluminiumBundle",
	},
	AluminiumBundle = {
		id = "AluminiumBundle",
		displayName = "Compressed Aluminium Bundle",
		category = "Bundle",
		weight = 12,
		rawValue = 42, -- 4 x 8 = 32 raw, +30% press premium
		processedInto = nil,
	},
	-- Rare finds: high value, weight 1, cannot be pressed (docs/PLANNER.md "Rare materials and the Salvage Codex").
	ChromeTrim = {
		id = "ChromeTrim",
		displayName = "Chrome Trim",
		category = "Rare",
		weight = 1,
		rawValue = 60,
		processedInto = nil,
		rare = true,
	},
	GoldWire = {
		id = "GoldWire",
		displayName = "Gold Wire",
		category = "Rare",
		weight = 1,
		rawValue = 140,
		processedInto = nil,
		rare = true,
	},
	VintageBadge = {
		id = "VintageBadge",
		displayName = "Vintage Badge",
		category = "Rare",
		weight = 1,
		rawValue = 400,
		processedInto = nil,
		rare = true,
	},
	-- Ghost Wreck only. Codex trophy: worth nothing at the dealer, weightless.
	SpectralChrome = {
		id = "SpectralChrome",
		displayName = "Spectral Chrome",
		category = "Rare",
		weight = 0,
		rawValue = 0,
		processedInto = nil,
		rare = true,
	},
}

return Materials
