-- Offline tests for GarageInspect stats bars, part/condition calculations, and nickname sanitization (G12).
local load = newServer({}, nil)
local GarageInspect = load("GarageInspect")
local Vehicles = load("Vehicles")

local baseBars = GarageInspect.statsFor(Vehicles.StarterPickup, nil, nil, nil, nil)
check(#baseBars == 4, "4 stat bars generated")
check(
	baseBars[1].id == "speed" and baseBars[1].valueText == "55 studs/s",
	"base StarterPickup speed"
)
check(
	baseBars[2].id == "capacity" and baseBars[2].valueText == "600 lbs",
	"base StarterPickup capacity"
)
check(baseBars[3].id == "offroad" and baseBars[3].valueText == "40%", "base StarterPickup off-road")
check(baseBars[4].id == "condition" and baseBars[4].valueText == "100%", "default 100% condition")

local upgradedBars = GarageInspect.statsFor(Vehicles.StarterPickup, 1.3, 0.4, 1800, 72)
check(upgradedBars[1].valueText == "72 studs/s", "upgraded speed includes PartSpeed")
check(upgradedBars[2].valueText == "1800 lbs", "capacity includes bed bonus / trailer")
check(upgradedBars[3].valueText == "80%", "mud traction includes PartMud")
check(upgradedBars[4].valueText == "72%", "condition reflects ConditionPct")

local clamped = GarageInspect.statsFor(Vehicles.MudCrawler, 2.0, 0.8, 9999, 150)
check(clamped[3].fill == 1, "mud traction clamped to 1.0")
check(clamped[4].fill == 1, "condition clamped to 1.0")

check(GarageInspect.sanitizeName("  Rusty Hauler  ") == "Rusty Hauler", "trims whitespace")
check(#GarageInspect.sanitizeName("ABCDEFGHIJKLMNOPQRSTUVWXYZ") == 20, "caps nickname length at 20")
check(GarageInspect.sanitizeName("   ") == "", "blank nickname clears to empty")
