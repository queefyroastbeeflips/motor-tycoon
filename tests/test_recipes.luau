-- Recipes: nothing is used up unless everything is there, rare parts are consumed once, Epic asks first.
local V3 = {}
V3.__index = function(v, key)
	return if key == "Magnitude" then math.abs(v.X) else nil
end
V3.__sub = function(a, b)
	return setmetatable({ X = a.X - b.X }, V3)
end
local function at(x)
	return setmetatable({ X = x }, V3)
end

local data, nearby, refreshed, active, flagOn = nil, {}, 0, true, true
local garage = {
	Position = at(0),
	IsA = function()
		return true
	end,
}
local root = { Position = at(5) }
local truck = {
	vehicleId = "StarterPickup",
	cargo = {},
}
local out = truck
local player = {
	Character = {
		FindFirstChild = function()
			return root
		end,
	},
}
local load = newServer({
	Flags = {
		enabled = function()
			return flagOn
		end,
	},
	DataService = {
		get = function()
			return data
		end,
		markDirty = function() end,
	},
	Ledger = {
		sink = function(_, _, amount)
			data.money -= amount
			return true
		end,
	},
	PartWorldService = {
		active = function()
			return active
		end,
		near = function()
			return table.clone(nearby)
		end,
		consume = function(_, uids)
			for _, uid in uids do
				local found = false
				for i, part in nearby do
					if part.uid == uid then
						table.remove(nearby, i)
						found = true
						break
					end
				end
				if not found then
					return false
				end
			end
			return true
		end,
	},
	VehicleService = {
		get = function()
			return out
		end,
		refreshParts = function()
			refreshed += 1
		end,
	},
	TruckStock = {
		count = function(_, d, id)
			return d.inventory[id] or 0
		end,
		take = function(_, d, id, qty)
			d.inventory[id] -= qty
			return true
		end,
	},
}, {
	Workspace = {
		FindFirstChild = function()
			return garage
		end,
	},
})
local Service, Recipes, Parts = load("RecipeService"), load("Recipes"), load("Parts")

local function engine(uid, rarity)
	return { uid = uid, defId = "sedan_engine", rarity = rarity }
end
local function door(uid, rarity)
	return { uid = uid, defId = "suv_door", rarity = rarity }
end
local function fresh()
	data = { money = 20000, inventory = { SteelBundle = 6 }, unlocks = {} }
	nearby, refreshed, out = {}, 0, truck
end

-- Bigger bed
fresh()
nearby = { door(1, 1) }
check(
	not Service.build(player, "BigBed") and #nearby == 1 and data.inventory.SteelBundle == 6,
	"one door is not enough"
)
nearby = { door(1, 1), door(2, 2), engine(3, 1) }
data.inventory.SteelBundle = 5
check(not Service.build(player, "BigBed") and #nearby == 3, "short of steel takes no doors")
data.inventory.SteelBundle = 6
out = nil
check(not Service.build(player, "BigBed") and #nearby == 3, "needs a truck out")
out = truck
check(Service.build(player, "BigBed"), "builds")
check(
	#nearby == 1 and nearby[1].uid == 3 and data.inventory.SteelBundle == 0 and refreshed == 1,
	"took doors and steel"
)
check(Recipes.bedBonus(data.unlocks, "StarterPickup", 600) == 150, "25 percent more")
check(Recipes.bedBonus(data.unlocks, "HeavyPickup", 1400) == 0, "only the truck that was out")
nearby, data.inventory.SteelBundle = { door(4, 1), door(5, 1) }, 6
check(not Service.build(player, "BigBed") and #nearby == 2, "never twice on one truck")

-- Apex engine: tier, rarity floor, price, cheapest qualifying part, once only
fresh()
local apex = Parts.byId("ApexEngine")
check(Recipes.byId("ApexBuild").coins < apex.price, "cheaper than buying it")
nearby = { engine(1, 3) }
check(not Service.build(player, "ApexBuild") and #nearby == 1, "tier still applies")
local Tiers = load("Tiers")
Tiers.of = function()
	return 3
end
nearby = { engine(1, 2) }
check(not Service.build(player, "ApexBuild") and #nearby == 1, "an Uncommon engine will not do")
nearby, data.money = { engine(1, 3) }, 100
check(not Service.build(player, "ApexBuild") and #nearby == 1, "not enough money takes nothing")
data.money = 20000
nearby = { engine(1, 5), engine(2, 3) }
local ok, _, part = Service.build(player, "ApexBuild")
check(ok and part == "ApexEngine", "built")
check(
	#nearby == 1 and nearby[1].uid == 1 and data.money == 14000,
	"used the Rare, kept the Legendary"
)
check(not Service.build(player, "ApexBuild") and #nearby == 1 and data.money == 14000, "once only")

-- Only an Epic or better engine to use: ask first
data.unlocks[Parts.ownedKey("ApexEngine")] = nil
nearby = { engine(7, 4) }
check(not Service.build(player, "ApexBuild") and #nearby == 1, "first press only asks")
check(Service.build(player, "ApexBuild") and #nearby == 0, "second press builds")

-- Off switches
fresh()
nearby = { door(1, 1), door(2, 1) }
flagOn = false
check(
	not Service.build(player, "BigBed") and #Service.rows(player) == 0 and #nearby == 2,
	"flag off does nothing"
)
flagOn, active = true, false
check(not Service.build(player, "BigBed") and #Service.rows(player) == 0, "needs physical parts")
active = true
check(#Service.rows(player) == 2 and not Service.build(player, 5), "bad id refused")
