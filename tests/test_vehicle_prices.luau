-- Config/Vehicles prices must match what the shops charge (PLANNER clean-up 2026-12-08): Shops is the truth.
local load = newServer({}, nil)
local Vehicles, Shops = load("Vehicles"), load("Shops")
for id, v in Vehicles do
	for _, shop in Shops do
		for _, item in shop.items do
			if item.itemId == id then
				check(item.price == v.price, id .. " price matches " .. shop.id)
			end
		end
	end
end
