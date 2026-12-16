--!strict
-- Reusable shop catalogs. One ShopService serves all of these; shops are data, not code.
-- stock: "Standard" always available, "Restricted" needs unlockTier, "Rare" rotates.
-- Prices are test values.

export type ShopItem = {
	itemId: string,
	kind: "Machine" | "Vehicle" | "Tool",
	price: number,
	stock: "Standard" | "Restricted" | "Rare",
	unlockTier: number?,
	needsParts: boolean?, -- only sold while physical parts are on
	needsRestore: boolean?, -- only sold while flag restore is on
	needsWinch: boolean?, -- only sold while flag winch is on
}

export type ShopDef = {
	id: string,
	displayName: string,
	region: string,
	items: { ShopItem },
}

local Shops: { [string]: ShopDef } = {
	WestfieldMotors = {
		id = "WestfieldMotors",
		displayName = "Westfield Motors",
		region = "Westfield",
		items = {
			{
				itemId = "HeavyPickup",
				kind = "Vehicle",
				price = 4000,
				stock = "Restricted",
				unlockTier = 1,
			},
			{
				itemId = "Offroad4x4",
				kind = "Vehicle",
				price = 3200,
				stock = "Restricted",
				unlockTier = 1,
			},
			{
				itemId = "TowTruck",
				kind = "Vehicle",
				price = 4500,
				stock = "Restricted",
				unlockTier = 1,
			},
			{
				itemId = "RecoveryBuggy",
				kind = "Vehicle",
				price = 7500,
				stock = "Restricted",
				unlockTier = 2,
			},
			{
				itemId = "HeavyWrecker",
				kind = "Vehicle",
				price = 22000,
				stock = "Restricted",
				unlockTier = 3,
			},
			{
				itemId = "RollbackWrecker",
				kind = "Vehicle",
				price = 60000,
				stock = "Restricted",
				unlockTier = 2,
			},
			{
				itemId = "DumpTruck",
				kind = "Vehicle",
				price = 180000,
				stock = "Restricted",
				unlockTier = 3,
			},
			{
				itemId = "DuneBuggy",
				kind = "Vehicle",
				price = 350000,
				stock = "Restricted",
				unlockTier = 4,
			},
			{
				itemId = "MudCrawler",
				kind = "Vehicle",
				price = 9500,
				stock = "Restricted",
				unlockTier = 2,
			},
		},
	},
	CountyTrailerSales = {
		id = "CountyTrailerSales",
		displayName = "County Trailer Sales",
		region = "Westfield",
		items = {
			{ itemId = "UtilityTrailer", kind = "Vehicle", price = 350, stock = "Standard" },
		},
	},
	MillersHardware = {
		id = "MillersHardware",
		displayName = "Miller's Hardware",
		region = "Westfield",
		items = {
			{ itemId = "CuttingTorch", kind = "Tool", price = 150, stock = "Standard" },
			{
				itemId = "PlasmaCutter",
				kind = "Tool",
				price = 2500,
				stock = "Restricted",
				unlockTier = 1,
			},
			{
				itemId = "HydraulicShear",
				kind = "Tool",
				price = 40000,
				stock = "Restricted",
				unlockTier = 2,
			},
			{
				itemId = "DemolitionRig",
				kind = "Tool",
				price = 300000,
				stock = "Restricted",
				unlockTier = 3,
			},
			{
				itemId = "IndustrialShredder",
				kind = "Tool",
				price = 600000,
				stock = "Restricted",
				unlockTier = 4,
			},
			{
				itemId = "WreckingCrane",
				kind = "Tool",
				price = 2000000,
				stock = "Restricted",
				unlockTier = 5,
			},
			{ itemId = "HandCart", kind = "Tool", price = 120, stock = "Standard" },
			{ itemId = "MetalDetector", kind = "Tool", price = 200, stock = "Standard" },
			{
				itemId = "WinchRope",
				kind = "Tool",
				price = 60,
				stock = "Standard",
				needsWinch = true,
			},
			{
				itemId = "SteelCable",
				kind = "Tool",
				price = 600,
				stock = "Standard",
				needsWinch = true,
			},
			{
				itemId = "HeavyWinch",
				kind = "Tool",
				price = 2500,
				stock = "Standard",
				needsWinch = true,
			},
		},
	},
	IronworksEquipment = {
		id = "IronworksEquipment",
		displayName = "Ironworks Equipment",
		region = "Ironworks",
		items = {
			{ itemId = "SortingConveyor", kind = "Machine", price = 400, stock = "Standard" },
			{ itemId = "MetalPress", kind = "Machine", price = 900, stock = "Standard" },
			{
				itemId = "Shredder",
				kind = "Machine",
				price = 600,
				stock = "Standard",
				needsParts = true,
			},
			{
				itemId = "Crusher",
				kind = "Machine",
				price = 1500,
				stock = "Restricted",
				unlockTier = 1,
				needsParts = true,
			},
			{
				itemId = "RestorationBench",
				kind = "Machine",
				price = 2500,
				stock = "Restricted",
				unlockTier = 2,
				needsParts = true,
				needsRestore = true,
			},
			{
				itemId = "DismantleBay",
				kind = "Machine",
				price = 1500,
				stock = "Restricted",
				unlockTier = 1,
			},
			{
				itemId = "Flatbed",
				kind = "Vehicle",
				price = 50000,
				stock = "Restricted",
				unlockTier = 2,
			},
			{
				itemId = "Forklift",
				kind = "Vehicle",
				price = 5200,
				stock = "Restricted",
				unlockTier = 2,
			},
		},
	},
}

return Shops
