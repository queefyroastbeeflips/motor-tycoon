-- Goal marker: every objective points somewhere sensible, and saving up follows the gather and sell loop.
local load = newServer({}, nil)
local Guide, Objectives = load("Guide"), load("Objectives")

for _, objective in Objectives do
	local place = Guide.pick(objective.id, 0, 400, 0, 60, 0)
	check(place ~= nil and Guide.NAMES[place] ~= nil, "a named place for " .. objective.id)
end
check(
	Guide.pick("reach_tier1", 0, 400, 40, 60, 0) == "LocalScrapDealer",
	"tier goal: sell the load"
)
check(Guide.pick(nil, 0, 400, 0, 60, 0) == nil, "no goal, no marker")
check(Guide.pick("buy_machine", 100, 400, 0, 60, 0) == "Crate", "saving up: gather")
check(Guide.pick("buy_machine", 100, 400, 40, 60, 20) == "LocalScrapDealer", "saving up: sell")
check(Guide.pick("buy_machine", 400, 400, 40, 60, 20) == "IronworksEquipment", "enough money: buy")
check(
	Guide.pick("process", 0, 400, 0, 60, 4) == "MetalCrate",
	"gather salvage that yields Mixed Scrap"
)
check(Guide.pick("process", 0, 400, 20, 60, 10) == "Machine", "enough scrap: go to the machine")
check(
	Guide.pick("process", 0, 400, 4, 60, 2, nil, nil, nil, { scrap = 8, readyForMachine = false })
		== "Truck",
	"enough combined scrap: fetch the truck"
)
check(
	Guide.pick("process", 0, 400, 4, 60, 2, nil, nil, nil, { scrap = 8, readyForMachine = true })
		== "Machine",
	"enough combined scrap: head to the machine when driving or parked nearby"
)
check(Guide.pick("buy_tool", 149, 400, 10, 60, 0) == "Crate", "torch goal: gather first")
check(Guide.pick("buy_tool", 149, 400, 40, 60, 0) == "LocalScrapDealer", "torch goal: sell first")
check(Guide.pick("buy_tool", 150, 400, 40, 60, 0) == "MillersHardware", "can afford the torch")
check(Guide.pick("use_torch", 0, 400, 0, 60, 0) == "Appliance", "practice on real tool salvage")
