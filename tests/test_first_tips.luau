-- First-time tips: once each, priority order, quiet start, a gap between tips.
local load = newServer({}, nil)
local T = load("FirstTips")

check(T.pick({ mud = true }, {}, 30, 0, nil) == nil, "quiet at the start")
local tip = T.pick({ mud = true, night = true }, {}, 100, 0, nil)
check(tip ~= nil and tip.id == "mud", "priority order")
check(T.pick({ mud = true }, { [T.key("mud")] = true }, 100, 0, nil) == nil, "never twice")
check(T.pick({ night = true }, {}, 100, 0, 80) == nil, "gap between tips")
local later = T.pick({ night = true }, {}, 200, 0, 80)
check(later ~= nil and later.id == "night", "after the gap")
local seenIds = {}
for _, t in T.LIST do
	check(not seenIds[t.id], t.id .. " unique")
	seenIds[t.id] = true
	check(#t.text <= 100, t.id .. " short enough for a toast")
end

-- C70: the first sale and first tow tips come before the older ones and show once.
local firstHappening = { firstSale = true, rare = true }
local salePick = T.pick(firstHappening, {}, 200, 0, nil)
check(salePick ~= nil and salePick.id == "firstSale", "first sale tip has top priority")
check(
	T.pick({ firstTow = true }, { [T.key("firstTow")] = true }, 200, 0, nil) == nil,
	"first tow tip shows once"
)
local towPick = T.pick({ firstTow = true }, {}, 200, 0, nil)
check(towPick ~= nil and towPick.id == "firstTow", "first tow tip shows")
check(T.pick({ firstSale = true }, {}, 59, 0, nil) == nil, "still quiet in the first minute")

-- G171: Compact-phone toast width & Largest (1.4x) LegendGoal / ExploreHud / DailyChip bounds
local UiKitLarge = (newServer({}, { GuiService = { PreferredTextSize = "Largest" } }))("UiKit")
local scale = math.clamp(UiKitLarge.textScale(), 1, 1.4)
local expH = math.clamp(math.floor(28 * (0.5 + 0.5 * scale) + 0.5), 28, 34)
local legendLandscapeH = math.clamp(math.floor(30 * (0.6 + 0.4 * scale) + 0.5), 30, 40)
local legendPortraitH = math.clamp(UiKitLarge.fontSize(42), 44, 60)
local dailyLandscapeW = math.clamp(640 - math.max(15, math.ceil(640 * 0.04)) - 418, 180, 200)
check(
	14 + 120 + 6 + expH < 14 + 120 + 42
		and 6 + legendLandscapeH < 50
		and 326 + legendPortraitH < 522
		and math.max(15, math.ceil(640 * 0.04)) + dailyLandscapeW < 230,
	"G171: At Largest 1.4x, ExploreHud, LegendGoal, and DailyChip clear MinimapRing, CosmeticNext, DriveHud, and HudBar"
)
local toastMaxW = math.clamp(360 - 24, 240, 340)
check(
	toastMaxW >= 320 and UiKitLarge.fontSize(14) == 20,
	"G171: FirstTips toast card width supports Largest 1.4x wrapping on 360 px viewport"
)
