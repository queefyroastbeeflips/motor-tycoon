--!strict
-- Yard decorations (base building should look like yours): eight decoration spots around the yard edge, each
-- holds one item you own. Items are bought once and can be moved or swapped freely. Cosmetic only.
-- Saved in data.unlocks: "decor_own_<id>" = owned, "decor_slot<n>_<id>" = placed (exactly one per slot).
-- Prices are test values.

export type Item = {
	id: string,
	name: string,
	blurb: string,
	price: number,
	unlockTier: number,
}

local Decor = {}

Decor.SLOT_COUNT = 8
Decor.SLOT_NAMES = {
	"North-west corner",
	"North-east corner",
	"West side",
	"East side",
	"South-west corner",
	"South-east corner",
	"Gate, left",
	"Gate, right",
} :: { string }

Decor.LIST = {
	{
		id = "TireStack",
		name = "Tire Stack",
		blurb = "Three tires, stacked.",
		price = 50,
		unlockTier = 0,
	},
	{ id = "RedFlag", name = "Red Flag", blurb = "A tall flagpole.", price = 60, unlockTier = 0 },
	{ id = "BlueFlag", name = "Blue Flag", blurb = "A tall flagpole.", price = 60, unlockTier = 0 },
	{
		id = "OilDrums",
		name = "Oil Drums",
		blurb = "Three colorful drums.",
		price = 70,
		unlockTier = 0,
	},
	{
		id = "CrateStack",
		name = "Crate Stack",
		blurb = "Wooden crates.",
		price = 70,
		unlockTier = 0,
	},
	{
		id = "LampPost",
		name = "Lamp Post",
		blurb = "Lights up at night.",
		price = 80,
		unlockTier = 0,
	},
	{ id = "Tree", name = "Tree", blurb = "A bit of green.", price = 90, unlockTier = 0 },
	{
		id = "NeonSign",
		name = "Neon Sign",
		blurb = "Your name in lights.",
		price = 300,
		unlockTier = 1,
	},
	{
		id = "GoldStatue",
		name = "Golden Truck Statue",
		blurb = "For the proud owner.",
		price = 900,
		unlockTier = 1,
	},
} :: { Item }

function Decor.byId(id: string): Item?
	for _, item in Decor.LIST do
		if item.id == id then
			return item
		end
	end
	return nil
end

function Decor.ownedKey(id: string): string
	return "decor_own_" .. id
end

function Decor.slotKey(slot: number, id: string): string
	return "decor_slot" .. slot .. "_" .. id
end

-- The item placed in each slot, as { [slot] = id }, ignoring anything not owned.
function Decor.placed(unlocks: { [string]: boolean }): { [number]: string }
	local out: { [number]: string } = {}
	for slot = 1, Decor.SLOT_COUNT do
		for _, item in Decor.LIST do
			if
				unlocks[Decor.slotKey(slot, item.id)] == true
				and unlocks[Decor.ownedKey(item.id)] == true
			then
				out[slot] = item.id
			end
		end
	end
	return out
end

-- Offset of a slot from the plot's min corner, in studs, for a plot `size` studs wide. The yard entrance is the
-- south edge (high z); the middle of the north edge is kept for the trophy shelf.
function Decor.slotOffset(slot: number, size: number): Vector2
	local inset = 3
	local offsets = {
		Vector2.new(inset, inset),
		Vector2.new(size - inset, inset),
		Vector2.new(inset, size / 2),
		Vector2.new(size - inset, size / 2),
		Vector2.new(inset, size - inset),
		Vector2.new(size - inset, size - inset),
		Vector2.new(size / 2 - 10, size - inset),
		Vector2.new(size / 2 + 10, size - inset),
	}
	return offsets[slot]
end

return Decor
