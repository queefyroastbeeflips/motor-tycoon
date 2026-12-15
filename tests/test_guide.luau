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

-- First-15-minute session tip cards (G27) & reducedMotion visual helpers
check(#Guide.FIRST_15_CARDS == 8, "Guide.FIRST_15_CARDS covers 8 session-1 milestones")
local lastMin = -1
for _, card in Guide.FIRST_15_CARDS do
	check(typeof(card.id) == "string" and #card.id > 0, "card has id")
	check(typeof(card.timeLabel) == "string" and #card.timeLabel > 0, card.id .. " has timeLabel")
	check(
		card.minSeconds >= lastMin and card.maxSeconds > card.minSeconds,
		card.id .. " chronological bounds"
	)
	check(Guide.NAMES[card.place] ~= nil, card.id .. " place matches Guide.NAMES")
	lastMin = card.minSeconds
end

check(
	Guide.cardForSession(10, "salvage", 0).id == "first_strip",
	"0:10 salvage matches first_strip"
)
check(
	Guide.cardForSession(125, "get_pickup", 0).id == "free_pickup",
	"2:05 pickup matches free_pickup"
)
check(
	Guide.cardForSession(400, nil, 0).id == "cutting_torch",
	"time fallback at 400s matches cutting_torch"
)
check(Guide.cardForSession(1200, "salvage", 0) == nil, "session card expires after 15 minutes")
check(Guide.cardForSession(100, "salvage", 2) == nil, "session card hidden once Tier >= 2")

check(Guide.motionBobOffset(1.2, true) == 0, "reducedMotion freezes arrow bob offset at 0")
local sScale, sAlpha = Guide.ringPulseScale(2.5, true)
check(sScale == 1 and sAlpha == 0.35, "reducedMotion freezes ring scale cleanly")
local pScale, pAlpha = Guide.ringPulseScale(0.45, false)
check(pScale > 0.9 and pAlpha > 0, "normal motion pulses highlight ring")
