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
				price = 1800,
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
			{ itemId = "HandCart", kind = "Tool", price = 120, stock = "Standard" },
			{ itemId = "MetalDetector", kind = "Tool", price = 200, stock = "Standard" },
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
