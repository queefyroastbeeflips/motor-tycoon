--!strict
-- The upgrade ladder the goal line points at once the starter goals are done: the next thing worth saving for, in
-- order. One entry per rung, cheapest first within a tier. Prices must match Config/Shops (tests check it).

export type Rung = {
	item: string,
	name: string,
	shopName: string,
	shop: string, -- the place id the Guide marker points at (Config/Guide NAMES)
	price: number,
	tier: number, -- 0 = no tier needed
}

local NextUpgrade = {}

NextUpgrade.LADDER = {
	{
		item = "CuttingTorch",
		name = "Cutting Torch",
		shopName = "Miller's Hardware",
		shop = "MillersHardware",
		price = 150,
		tier = 0,
	},
	{
		item = "PlasmaCutter",
		name = "Plasma Cutter",
		shopName = "Miller's Hardware",
		shop = "MillersHardware",
		price = 2500,
		tier = 1,
	},
	{
		item = "HeavyPickup",
		name = "Heavy-Duty Pickup",
		shopName = "Westfield Motors",
		shop = "WestfieldMotors",
		price = 4000,
		tier = 1,
	},
	{
		item = "HydraulicShear",
		name = "Hydraulic Shear",
		shopName = "Miller's Hardware",
		shop = "MillersHardware",
		price = 40000,
		tier = 2,
	},
	{
		item = "Flatbed",
		name = "Flatbed",
		shopName = "Ironworks Equipment",
		shop = "IronworksEquipment",
		price = 50000,
		tier = 2,
	},
	{
		item = "DemolitionRig",
		name = "Demolition Rig",
		shopName = "Miller's Hardware",
		shop = "MillersHardware",
		price = 300000,
		tier = 3,
	},
	{
		item = "IndustrialShredder",
		name = "Industrial Shredder",
		shopName = "Miller's Hardware",
		shop = "MillersHardware",
		price = 600000,
		tier = 4,
	},
	{
		item = "WreckingCrane",
		name = "Wrecking Crane",
		shopName = "Miller's Hardware",
		shop = "MillersHardware",
		price = 2000000,
		tier = 5,
	},
} :: { Rung }

-- The first rung not owned yet, or nil at the top.
function NextUpgrade.pick(unlocks: { [string]: boolean }): Rung?
	for _, rung in NextUpgrade.LADDER do
		if not unlocks["owned_" .. rung.item] then
			return rung
		end
	end
	return nil
end

return NextUpgrade
