--!strict
-- Vehicle capability progression (not a forced purchase order). Numbers are test values.
-- topSpeed is studs/second with an empty hold. shop = where it is sold (see Config/Shops).
-- Roster 2 (planner VR): Tow Truck hauls whole wrecks (W2), Flatbed carries bundle crates, Mud Crawler ignores mud.

export type VehicleDef = {
	id: string,
	displayName: string,
	price: number,
	cargoSlots: number,
	maxCargoWeight: number,
	canTow: boolean,
	canLiftPallets: boolean,
	offRoad: number, -- 0..1 traction rating on dirt/mud
	unlockTier: number,
	topSpeed: number,
	bodyKind: string, -- visual variant used by VehicleService: "pickup", "tow", "flatbed", "crawler"
	driveable: boolean, -- false for trailers (cannot be picked at the garage)
	bodyWidth: number?, -- chassis width in studs; nil = 6 (4.4 for crawlers). Wheel track follows it (width / 2 + 0.9).
}

local Vehicles: { [string]: VehicleDef } = {
	StarterPickup = {
		id = "StarterPickup",
		displayName = "Starter Pickup",
		price = 0,
		cargoSlots = 4,
		maxCargoWeight = 600,
		canTow = true,
		canLiftPallets = false,
		offRoad = 0.4,
		unlockTier = 0,
		topSpeed = 55,
		bodyKind = "pickup",
		driveable = true,
	},
	UtilityTrailer = {
		id = "UtilityTrailer",
		displayName = "Utility Trailer",
		price = 350,
		cargoSlots = 8,
		maxCargoWeight = 1200,
		canTow = false,
		canLiftPallets = false,
		offRoad = 0.4,
		unlockTier = 0,
		topSpeed = 55,
		bodyKind = "pickup",
		driveable = false,
	},
	HeavyPickup = {
		id = "HeavyPickup",
		displayName = "Heavy-Duty Pickup",
		price = 4000, -- must match Config/Shops (the shop price is what is charged; tested)
		cargoSlots = 6,
		maxCargoWeight = 1400,
		canTow = true,
		canLiftPallets = false,
		offRoad = 0.5,
		unlockTier = 1,
		topSpeed = 55,
		bodyKind = "pickup",
		driveable = true,
	},
	Offroad4x4 = {
		id = "Offroad4x4",
		displayName = "Off-Road 4x4",
		price = 3200,
		cargoSlots = 4,
		maxCargoWeight = 800,
		canTow = true,
		canLiftPallets = false,
		offRoad = 0.95,
		unlockTier = 1,
		topSpeed = 55,
		bodyKind = "pickup",
		driveable = true,
	},
	TowTruck = {
		id = "TowTruck",
		displayName = "Tow Truck",
		price = 4500,
		cargoSlots = 2,
		maxCargoWeight = 300,
		canTow = true,
		canLiftPallets = false,
		offRoad = 0.4,
		unlockTier = 1,
		topSpeed = 55,
		bodyKind = "tow",
		driveable = true,
	},
	Flatbed = {
		id = "Flatbed",
		displayName = "Flatbed Truck",
		price = 50000, -- must match Config/Shops (tested)
		cargoSlots = 8,
		maxCargoWeight = 1400,
		canTow = false,
		canLiftPallets = false,
		offRoad = 0.3,
		unlockTier = 2,
		topSpeed = 42,
		bodyKind = "flatbed",
		driveable = true,
	},
	MudCrawler = {
		id = "MudCrawler",
		displayName = "Mud Crawler",
		price = 9500,
		cargoSlots = 4,
		maxCargoWeight = 600,
		canTow = false,
		canLiftPallets = false,
		offRoad = 0.95,
		-- Planner asks for tier 3; tiers 3 to 5 arrive with item LG. Until then this gates at tier 2.
		unlockTier = 2,
		topSpeed = 38,
		bodyKind = "crawler",
		driveable = true,
	},
	Forklift = {
		id = "Forklift",
		displayName = "Forklift",
		price = 5200,
		cargoSlots = 2,
		maxCargoWeight = 2000,
		canTow = false,
		canLiftPallets = true,
		offRoad = 0.2,
		unlockTier = 2,
		topSpeed = 55,
		bodyKind = "pickup",
		driveable = false,
	},
}

return Vehicles
