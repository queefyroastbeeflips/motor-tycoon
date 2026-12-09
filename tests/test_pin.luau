-- Pinned goal (LAUNCH_SPECS L7): a pin replaces the ladder rung until it is owned; bad or owned pins fall back.
local load = newServer({}, nil)
local Pin, NextUpgrade = load("Pin"), load("NextUpgrade")

local flat = Pin.rungFor("Flatbed")
check(
	flat ~= nil and flat.price == 50000 and flat.tier == 2 and flat.shop == "IronworksEquipment",
	"Flatbed rung"
)
check(flat ~= nil and flat.name == "Flatbed Truck", "Flatbed name")
check(Pin.rungFor("NoSuchThing") == nil, "unknown item has no rung")
check(
	Pin.rungFor("UtilityTrailer") ~= nil and (Pin.rungFor("UtilityTrailer") :: any).tier == 0,
	"standard stock: no tier"
)

local rung, pinned = Pin.current("Flatbed", {})
check(pinned and rung ~= nil and rung.item == "Flatbed", "a pin wins over the ladder")
rung, pinned = Pin.current("Flatbed", { owned_Flatbed = true })
check(
	not pinned and rung ~= nil and rung.item == NextUpgrade.pick({ owned_Flatbed = true }).item,
	"owned pin falls back"
)
rung, pinned = Pin.current("NoSuchThing", {})
check(not pinned and rung ~= nil and rung.item == "CuttingTorch", "bad pin falls back")
rung, pinned = Pin.current(nil, {})
check(not pinned and rung ~= nil and rung.item == "CuttingTorch", "no pin: the ladder")
check(
	Pin.canPin("SortingConveyor", { owned_SortingConveyor = true }),
	"machines can be pinned again"
)
check(
	not Pin.canPin("CuttingTorch", { owned_CuttingTorch = true }),
	"an owned tool cannot be pinned"
)
