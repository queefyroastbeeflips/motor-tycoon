-- Region richness and region materials (docs/ECONOMY_CHECK.md E3), wreck yield on every wreck type (E1), contracts and
-- convoys that grow with the tier (E6b), and the new Aluminium material with its press recipe.
local load = newServer({}, nil)
local RegionEconomy, Materials, Machines, Contracts, Codex, CargoLook =
	load("RegionEconomy"),
	load("Materials"),
	load("Machines"),
	load("Contracts"),
	load("Codex"),
	load("CargoLook")

-- Richness: Westfield stays the baseline, unknown and nil regions count as 1 or open country.
check(RegionEconomy.richness("Westfield") == 1, "Westfield is the baseline")
check(RegionEconomy.richness(nil) == RegionEconomy.RICHNESS.Wilderness, "no region is open country")
check(RegionEconomy.richness("NoSuchPlace") == 1, "an unknown region pays like Westfield")
check(
	RegionEconomy.richness("Ironworks") > RegionEconomy.richness("Westfield"),
	"Ironworks is richer"
)

-- Factor: tool yield counts on every wreck type, never on small objects; richness counts on everything.
check(RegionEconomy.factor("Westfield", "CarWreck", 2) == 2, "yield on a car wreck")
check(RegionEconomy.factor("Westfield", "StormWreck", 2) == 2, "yield on a storm wreck too (E1)")
check(RegionEconomy.factor("Westfield", "RadioWreck", 2) == 2, "yield on the radio wreck too (E1)")
check(RegionEconomy.factor("Westfield", "MetalCrate", 2) == 1, "no yield on a crate")
check(
	math.abs(
		RegionEconomy.factor("PineRidge", "MetalCrate", 2) - RegionEconomy.richness("PineRidge")
	) < 1e-9,
	"richness on a crate"
)
check(
	math.abs(
		RegionEconomy.factor("PineRidge", "CarWreck", 1.5)
			- 1.5 * RegionEconomy.richness("PineRidge")
	) < 1e-9,
	"yield and richness multiply"
)

-- Extras: Pine Ridge wrecks carry Aluminium; Westfield adds nothing.
local function low(a: number, _b: number): number
	return a
end
local rewards = { SteelSheet = 10 }
RegionEconomy.addExtras("PineRidge", "CarWreck", rewards, low)
check(rewards.Aluminium == 2 and rewards.SteelSheet == 10, "Pine Ridge wreck adds Aluminium")
local plain = { SteelSheet = 10 }
RegionEconomy.addExtras("Westfield", "CarWreck", plain, low)
check(plain.Aluminium == nil, "Westfield adds no extras")
local none = {}
RegionEconomy.addExtras(nil, "Appliance", none, low)
check(next(none) == nil, "open country adds no extras")

-- Every extra material exists, is common, and every richness region id is a real region (or the wilderness).
local Regions = load("Regions")
local SPOT_ZONES = { Wilderness = true, OpenCountry = true, LakeRust = true }
for regionId, byType in RegionEconomy.EXTRAS do
	check(regionId == "Wilderness" or Regions.get(regionId) ~= nil, regionId .. " is a real region")
	for _, extras in byType do
		for material, range in extras do
			check(
				Materials[material] ~= nil and Materials[material].rare ~= true,
				material .. " is a common material"
			)
			check(range[1] <= range[2], material .. " range is ordered")
		end
	end
end
for regionId in RegionEconomy.RICHNESS do
	check(
		SPOT_ZONES[regionId] == true or Regions.get(regionId) ~= nil,
		regionId .. " richness is a real region or spot zone"
	)
end

-- Spots (ECONOMY_CHECK E2): wreck spots hold wrecks, small spots roll their region's small mix (never a wreck), zones
-- without a loot table use the fallback mix, and frontier areas wait for the frontier.
local RegionLoot = load("RegionLoot")
check(
	RegionEconomy.spotType("PineRidge", "Wreck", RegionLoot.tables.PineRidge, 0.5) == "CarWreck",
	"wreck spot"
)
for _, r in { 0, 0.25, 0.5, 0.75, 0.999 } do
	local t = RegionEconomy.spotType("Ironworks", "Small", RegionLoot.tables.Ironworks, r)
	check(
		t == "Appliance" or t == "MetalCrate" or t == "ElectricalCabinet",
		"Ironworks small spot " .. t
	)
	check(
		not RegionEconomy.WRECKS[RegionEconomy.spotType("LakeRust", "Small", nil, r)],
		"fallback never a wreck"
	)
end
check(RegionEconomy.pickSmall({ Appliance = 1 }, 0.9) == "Appliance", "a one-item mix picks it")
check(RegionEconomy.pickSmall({ CarWreck = 5 }, 0.3) ~= "CarWreck", "a wreck-only mix falls back")
check(RegionEconomy.spotOpen("PineRidge", false), "launch regions are open")
check(not RegionEconomy.spotOpen("CrusherQuarry", false), "the Quarry waits for the frontier")
check(RegionEconomy.spotOpen("CrusherQuarry", true), "the Quarry opens with the frontier")

-- Aluminium: pressable, its bundle keeps the ~30% press premium, it has a look and a Codex tile.
local al, bundle = Materials.Aluminium, Materials.AluminiumBundle
check(
	al ~= nil and al.processedInto == "AluminiumBundle" and bundle ~= nil,
	"Aluminium presses into a bundle"
)
local pressRecipe = nil
for _, recipe in Machines.MetalPress.recipes do
	if recipe.input == "Aluminium" then
		pressRecipe = recipe
	end
end
check(
	pressRecipe ~= nil and pressRecipe.output == "AluminiumBundle",
	"the Metal Press has the Aluminium recipe"
)
local premium = bundle.rawValue / (pressRecipe.inputQty * al.rawValue)
check(premium > 1.2 and premium < 1.4, "bundle premium is about 30%")
check(
	CargoLook.COLORS.Aluminium ~= nil and CargoLook.COLORS.AluminiumBundle ~= nil,
	"Aluminium has a cargo look"
)
local inCodex = false
for _, group in Codex.GROUPS do
	for _, id in group.ids do
		if id == "Aluminium" then
			inCodex = true
		end
	end
end
check(inCodex and Codex.FLAVOR.Aluminium ~= nil, "Aluminium has a Codex tile and a line")

-- Contracts grow with the tier; the reward stays a premium of 1.3 to 1.6 times raw value.
local lo0, hi0 = Contracts.weightRange(0)
local lo5, hi5 = Contracts.weightRange(5)
check(lo0 == Contracts.MIN_WEIGHT and hi0 == Contracts.MAX_WEIGHT, "tier 0 keeps today's range")
check(
	lo5 == Contracts.MIN_WEIGHT * 20 and hi5 == Contracts.MAX_WEIGHT * 20,
	"tier 5 is 20 times bigger"
)
check(Contracts.weightRange(99) == lo5, "tiers above 5 clamp to 5")
local steel = Materials.SteelSheet
local qlo, qhi = Contracts.qtyRange(steel.weight, 3)
check(
	qlo * steel.weight >= Contracts.MIN_WEIGHT * 12
		and qhi * steel.weight <= Contracts.MAX_WEIGHT * 12,
	"tier 3 quantities fit"
)
for _, tier in { 0, 2, 5 } do
	local a, b = Contracts.qtyRange(steel.weight, tier)
	for _, qty in { a, b } do
		local mult = Contracts.reward(steel.rawValue, steel.weight, qty, tier)
			/ (qty * steel.rawValue)
		check(mult >= 1.29 and mult <= 1.61, "reward multiplier stays 1.3 to 1.6 at tier " .. tier)
	end
end
local poolHas = function(tier: number, id: string): boolean
	for _, m in Contracts.poolForTier(tier) do
		if m == id then
			return true
		end
	end
	return false
end
check(not poolHas(1, "Aluminium") and poolHas(2, "Aluminium"), "Aluminium contracts from tier 2")

-- Convoys follow the server's average tier.
local c0lo = Contracts.convoyWeightRange(0)
local c4lo, c4hi = Contracts.convoyWeightRange(3.6)
check(c0lo == Contracts.CONVOY_MIN_WEIGHT, "tier 0 convoy unchanged")
check(
	c4lo == Contracts.CONVOY_MIN_WEIGHT * 16 and c4hi == Contracts.CONVOY_MAX_WEIGHT * 16,
	"average 3.6 rounds to tier 4"
)

-- U6: the frontier flag is the master switch, Regions.OPEN picks the areas (Update 1: only the Quarry).
check(Regions.areaOpen("CrusherQuarry", true), "flag on: the Quarry opens")
check(not Regions.areaOpen("CrusherQuarry", false), "flag off: the Quarry stays closed")
check(not Regions.areaOpen("OldSmokey", true), "flag on: Old Smokey is not on the open list yet")
check(
	not Regions.areaOpen("Dustbowl", true) and not Regions.areaOpen("Bogwater", true),
	"Dustbowl and Bogwater stay closed"
)
check(Regions.areaOpen("Westfield", false), "a launch region is always open")
check(
	RegionEconomy.spotOpen("CrusherQuarry", true) and not RegionEconomy.spotOpen("OldSmokey", true),
	"spawner follows the list"
)
check(RegionEconomy.spotOpen("Westfield", false), "launch spots never wait")
