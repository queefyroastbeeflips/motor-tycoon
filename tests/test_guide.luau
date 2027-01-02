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

-- GuideHelper step ordering, outline pulse, target highlight, and Guide.client.luau wiring (G45)
local GuideHelper = load("GuideHelper")

local ordered = GuideHelper.orderedSteps()
check(#ordered == #Guide.STEPS, "GuideHelper.orderedSteps matches #Guide.STEPS")
check(GuideHelper.stepCount() == #Guide.STEPS, "GuideHelper.stepCount matches #Guide.STEPS")
for i = 1, #Guide.STEPS do
	check(ordered[i].id == Guide.STEPS[i].id, "orderedSteps[" .. i .. "] matches Guide.STEPS")
	local byIdx = GuideHelper.stepByIndex(i)
	check(byIdx ~= nil and byIdx.id == Guide.STEPS[i].id, "stepByIndex(" .. i .. ") matches")
	check(GuideHelper.stepIndexById(Guide.STEPS[i].id) == i, "stepIndexById(" .. i .. ") matches")
end

-- Invalid index clamping and unknown IDs
check(
	(GuideHelper.stepByIndex(-5) :: any).id == Guide.STEPS[1].id,
	"stepByIndex clamps negative index to first step"
)
check(
	(GuideHelper.stepByIndex(999) :: any).id == Guide.STEPS[#Guide.STEPS].id,
	"stepByIndex clamps overflow index to last step"
)
check(
	(GuideHelper.stepByIndex(0 / 0) :: any).id == Guide.STEPS[1].id,
	"stepByIndex clamps NaN safely to first step"
)
check(GuideHelper.stepIndexById("nonexistent") == nil, "stepIndexById returns nil for unknown id")
check(GuideHelper.stepIndexById(nil) == nil, "stepIndexById returns nil for nil id")

-- Step progression via nextStepId and completion at end
local walkId: string? = ordered[1].id
local walked: { string } = {}
while walkId ~= nil do
	table.insert(walked, walkId)
	walkId = GuideHelper.nextStepId(walkId)
end
check(#walked == #Guide.STEPS, "nextStepId walks all steps in order")
for i = 1, #Guide.STEPS do
	check(walked[i] == Guide.STEPS[i].id, "walked step " .. i .. " matches Guide.STEPS")
end
check(
	GuideHelper.nextStepId(Guide.STEPS[#Guide.STEPS].id) == nil,
	"nextStepId returns nil at completion"
)
check(GuideHelper.nextStepId("unknown") == nil, "nextStepId returns nil for unknown id")

-- Session cards helpers match Guide.FIRST_15_CARDS
local cards = GuideHelper.orderedCards()
check(#cards == #Guide.FIRST_15_CARDS, "orderedCards matches #Guide.FIRST_15_CARDS")
check(GuideHelper.cardCount() == #Guide.FIRST_15_CARDS, "cardCount matches")
check(
	(GuideHelper.cardByIndex(0) :: any).id == Guide.FIRST_15_CARDS[1].id,
	"cardByIndex clamps low index"
)
check(
	(GuideHelper.cardByIndex(999) :: any).id == Guide.FIRST_15_CARDS[#Guide.FIRST_15_CARDS].id,
	"cardByIndex clamps high index"
)
check(GuideHelper.cardIndexById("first_strip") == 1, "cardIndexById finds first_strip")

-- outlinePulse: reducedMotion == false oscillates smoothly within bounds
local minScale, maxScale = math.huge, -math.huge
local minThick, maxThick = math.huge, -math.huge
local minAlpha, maxAlpha = math.huge, -math.huge
for step = 0, 20 do
	local t = step * 0.12
	local pulse = GuideHelper.outlinePulse(t, false, 2)
	check(
		pulse.ringScale >= 0.92 and pulse.ringScale <= 1.12,
		"normal outlinePulse ringScale stays in [0.92, 1.12]"
	)
	check(pulse.thickness >= 2 and pulse.thickness <= 3.5, "normal outlinePulse thickness bounded")
	check(
		pulse.transparency >= 0.06 and pulse.transparency <= 0.34,
		"normal outlinePulse transparency bounded"
	)
	minScale = math.min(minScale, pulse.ringScale)
	maxScale = math.max(maxScale, pulse.ringScale)
	minThick = math.min(minThick, pulse.thickness)
	maxThick = math.max(maxThick, pulse.thickness)
	minAlpha = math.min(minAlpha, pulse.transparency)
	maxAlpha = math.max(maxAlpha, pulse.transparency)
end
check(maxScale - minScale > 0.1, "normal outlinePulse ringScale oscillates over time")
check(maxThick - minThick > 0.5, "normal outlinePulse thickness oscillates over time")
check(maxAlpha - minAlpha > 0.1, "normal outlinePulse transparency oscillates over time")

-- outlinePulse: reducedMotion == true stays crisp and static across elapsed times
local staticA = GuideHelper.outlinePulse(0, true, 2.5)
local staticB = GuideHelper.outlinePulse(1.75, true, 2.5)
local staticC = GuideHelper.outlinePulse(9.3, true, 2.5)
check(
	staticA.thickness == 2.5 and staticA.transparency == 0.08 and staticA.ringScale == 1.0,
	"reducedMotion outlinePulse returns crisp static highlight"
)
check(
	staticB.thickness == staticA.thickness
		and staticB.transparency == staticA.transparency
		and staticB.ringScale == staticA.ringScale
		and staticC.thickness == staticA.thickness
		and staticC.transparency == staticA.transparency
		and staticC.ringScale == staticA.ringScale,
	"reducedMotion outlinePulse is invariant across elapsed times"
)

-- highlightTarget & syncOutline safely handle nil and apply properties on targets
check(GuideHelper.highlightTarget(nil, false) == nil, "highlightTarget(nil) is safe")
check(GuideHelper.syncOutline(nil, 0.5, true) == nil, "syncOutline(nil) is safe")

local mockStroke: any = { ClassName = "UIStroke", Thickness = 0, Transparency = 1 }
local applied = GuideHelper.highlightTarget(mockStroke, true, nil, 0.5, 3)
check(
	applied == mockStroke and mockStroke.Thickness == 3 and mockStroke.Transparency == 0.08,
	"highlightTarget applies reducedMotion highlight onto UIStroke"
)

-- Static check on Guide.client.luau & GuideHelper.luau wiring
local ALL_SOURCES = (getfenv and getfenv(1).ALL_CLIENT_SOURCES)
	or _G.ALL_CLIENT_SOURCES
	or ALL_CLIENT_SOURCES
check(typeof(ALL_SOURCES) == "table", "ALL_CLIENT_SOURCES available in test_guide")
local guideClientSrc = ALL_SOURCES["Guide.client.luau"] or ""
local guideHelperSrc = ALL_SOURCES["GuideHelper.luau"] or ""
check(
	string.find(guideClientSrc, "GuideHelper", 1, true) ~= nil,
	"Guide.client.luau requires and uses GuideHelper"
)
check(
	string.find(guideClientSrc, "GuideHelper.outlinePulse", 1, true) ~= nil,
	"Guide.client.luau uses GuideHelper.outlinePulse"
)
check(
	string.find(guideClientSrc, "GuideHelper.highlightTarget", 1, true) ~= nil
		or string.find(guideClientSrc, "GuideHelper.syncOutline", 1, true) ~= nil,
	"Guide.client.luau applies outline highlights via GuideHelper"
)
check(
	string.find(guideClientSrc, "Motion.isReduced", 1, true) ~= nil,
	"Guide.client.luau checks reduced motion via Motion.isReduced"
)
check(
	string.find(guideClientSrc, "TweenService", 1, true) == nil,
	"Guide.client.luau has zero direct TweenService usage"
)
check(
	string.find(guideHelperSrc, "TweenService", 1, true) == nil,
	"GuideHelper.luau has zero direct TweenService usage"
)
check(
	string.find(guideHelperSrc, "UiKit.PALETTE.GOLD", 1, true) ~= nil
		and string.find(guideHelperSrc, "Color3.fromRGB", 1, true) == nil,
	"G230: GuideHelper defaults highlights to live UiKit.PALETTE.GOLD with zero raw Color3.fromRGB"
)

-- G162: Guide.client.luau wires PreferredTextSize live resize, CurrentCamera rebind, and marker TextWrapped
check(
	string.find(guideClientSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
		and string.find(guideClientSrc, 'GetPropertyChangedSignal("CurrentCamera")', 1, true) ~= nil
		and string.find(guideClientSrc, "marker.TextWrapped = true", 1, true) ~= nil
		and string.find(guideClientSrc, "UiKit.textScale()", 1, true) ~= nil,
	"G162: Guide.client.luau scales overlay/marker on PreferredTextSize and rebinds CurrentCamera"
)

-- G219: --!strict headers, gamepad SelectedObject guard on dismiss, and 1.4x wrap headroom
check(
	string.sub(guideClientSrc, 1, 10) == "--!strict\n"
		or string.sub(guideClientSrc, 1, 11) == "--!strict\r\n",
	"G219: Guide.client.luau declares --!strict"
)
check(
	string.find(guideClientSrc, "Color3.fromRGB", 1, true) == nil
		and string.find(guideClientSrc, "applyPalette()", 1, true) ~= nil
		and string.find(
			guideClientSrc,
			"GuiService.SelectedObject:IsDescendantOf(overlay)",
			1,
			true
		) ~= nil
		and string.find(guideClientSrc, "GuiService.SelectedObject = nil", 1, true) ~= nil
		and string.find(guideClientSrc, "stepLabel.TextSize = sPx", 1, true) ~= nil,
	"G219: Guide clears SelectedObject on tutorial overlay hide and scales step/body headroom cleanly at 1.4x"
)
local guideBeamSrc = ALL_SOURCES["GuideBeam.client.luau"] or ""
check(
	#guideBeamSrc > 0
		and (string.sub(guideBeamSrc, 1, 10) == "--!strict\n" or string.sub(guideBeamSrc, 1, 11) == "--!strict\r\n")
		and string.find(guideBeamSrc, "Color3.fromRGB", 1, true) == nil
		and string.find(guideBeamSrc, "applyPalette()", 1, true) ~= nil,
	"G219: GuideBeam.client.luau declares --!strict and syncs GOLD via applyPalette()"
)
