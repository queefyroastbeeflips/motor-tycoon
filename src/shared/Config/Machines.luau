--!strict
-- Machine definitions. Processing is server-timed and state-driven (no physics simulation).
-- Press premium target: bundle value ~30% above raw value of inputs (see docs/ECONOMY.md).

export type Recipe = {
	input: string,
	inputQty: number,
	output: string,
	outputQty: number,
	seconds: number,
}

export type MachineDef = {
	id: string,
	displayName: string,
	price: number,
	footprint: Vector2, -- grid cells
	recipes: { Recipe },
	flat: boolean?, -- a low pad
}

local Machines: { [string]: MachineDef } = {
	-- W2: no recipes. A towed wreck backed into its zone is anchored here and stripped at +25% loot.
	DismantleBay = {
		id = "DismantleBay",
		displayName = "Dismantle Bay",
		flat = true,
		price = 1500,
		footprint = Vector2.new(3, 3),
		recipes = {},
	},
	-- V2-6: no recipes. A stripped shell towed onto it is crushed into a cube (CrushService). A low pad like the bay.
	Crusher = {
		id = "Crusher",
		displayName = "Car Crusher",
		flat = true,
		price = 1500,
		footprint = Vector2.new(3, 3),
		recipes = {},
	},
	-- V2-10: no recipes. Car parts become a finished car on it (RestoreService). A low pad so the car sits on it.
	RestorationBench = {
		id = "RestorationBench",
		displayName = "Restoration Bench",
		price = 2500,
		footprint = Vector2.new(3, 3),
		recipes = {},
		flat = true,
	},
	-- V2-7: no recipes. It takes physical parts, not materials (ShredService, Config/PartRoutes.shredBatch).
	Shredder = {
		id = "Shredder",
		displayName = "Shredder",
		price = 600,
		footprint = Vector2.new(3, 3),
		recipes = {},
	},
	SortingConveyor = {
		id = "SortingConveyor",
		displayName = "Sorting Conveyor",
		price = 400,
		footprint = Vector2.new(2, 6),
		recipes = {
			-- Sorts mixed scrap into material categories (fixed yield table, tuned in ECONOMY.md)
			{
				input = "MixedScrap",
				inputQty = 10,
				output = "SteelSheet",
				outputQty = 5, -- 10 scrap (20 coins) -> 5 sheets (25 coins): +25% sorting premium
				seconds = 8,
			},
		},
	},
	MetalPress = {
		id = "MetalPress",
		displayName = "Metal Press",
		price = 900,
		footprint = Vector2.new(3, 3),
		recipes = {
			{
				input = "SteelSheet",
				inputQty = 4,
				output = "SteelBundle",
				outputQty = 1,
				seconds = 6,
			},
			{
				input = "CopperWire",
				inputQty = 4,
				output = "CopperBundle",
				outputQty = 1,
				seconds = 6,
			},
			{
				input = "Aluminium",
				inputQty = 4,
				output = "AluminiumBundle",
				outputQty = 1,
				seconds = 6,
			},
		},
	},
}

return Machines
