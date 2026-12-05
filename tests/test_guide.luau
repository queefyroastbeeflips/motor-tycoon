-- Goal marker: every objective points somewhere sensible, and saving up follows the gather and sell loop.
local load = newServer({}, nil)
local Guide, Objectives = load("Guide"), load("Objectives")

local silent = { reach_tier1 = true }
for _, objective in Objectives do
	local place = Guide.pick(objective.id, 0, 400, 0, 60, 0)
	if silent[objective.id] then
		check(place == nil, "no marker for " .. objective.id)
	else
		check(place ~= nil and Guide.NAMES[place] ~= nil, "a named place for " .. objective.id)
	end
end
check(Guide.pick(nil, 0, 400, 0, 60, 0) == nil, "no goal, no marker")
check(Guide.pick("buy_machine", 100, 400, 0, 60, 0) == "Crate", "saving up: gather")
check(Guide.pick("buy_machine", 100, 400, 40, 60, 20) == "LocalScrapDealer", "saving up: sell")
check(Guide.pick("buy_machine", 400, 400, 40, 60, 20) == "IronworksEquipment", "enough money: buy")
check(Guide.pick("process", 0, 400, 0, 60, 4) == "Crate", "not enough scrap: gather")
check(Guide.pick("process", 0, 400, 20, 60, 10) == "Yard", "enough scrap: go to the machine")
