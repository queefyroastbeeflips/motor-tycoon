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
check(Guide.pick("process", 0, 400, 0, 60, 4) == "Crate", "not enough scrap: gather")
check(Guide.pick("process", 0, 400, 20, 60, 10) == "Machine", "enough scrap: go to the machine")

-- Tutorial overlay config steps (G11: drive, tow, sell, upgrade)
check(#Guide.STEPS == 4, "Guide.STEPS has 4 tutorial steps")
local expectedIds = { "drive", "tow", "sell", "upgrade" }
for i, expectedId in expectedIds do
	local step = Guide.STEPS[i]
	check(step.id == expectedId, "step " .. i .. " is " .. expectedId)
	check(typeof(step.title) == "string" and #step.title > 0, expectedId .. " has title")
	check(typeof(step.body) == "string" and #step.body > 0, expectedId .. " has body")
end
for _, objective in Objectives do
	local matched = Guide.stepForGoal(objective.id, nil)
	check(
		matched ~= nil and matched >= 1 and matched <= #Guide.STEPS,
		"objective " .. objective.id .. " maps to tutorial step"
	)
end
check(Guide.stepForGoal("upgrade", nil) == 4, "upgrade maps to step 4")
check(Guide.stepForGoal(nil, "Car wreck") == 2, "GuideName Car wreck maps to tow step")
check(Guide.stepForGoal(nil, "Scrap dealer") == 3, "GuideName Scrap dealer maps to sell step")
check(Guide.stepForGoal(nil, nil) == nil, "nil objective and guide name returns nil step")
