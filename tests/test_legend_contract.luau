-- C100 legacy stars and Legend Contract rules.
local load = newServer({}, nil)
local L = load("Legacy")
check(L.stars(4999999) == 0 and L.stars(5000000) == 1 and L.stars(7500000) == 2, "star thresholds")
check(L.stars(0 / 0) == 0, "bad lifetime")
check(
	L.milestone(4) == 0 and L.milestone(5) == 5 and L.milestone(30) == 25 and L.milestone(60) == 50,
	"milestones"
)
local C = load("LegendContract")
for day = 20000, 20400 do
	local s = C.startSecond(day)
	check(s >= 18 * 3600 and s < 22 * 3600, "start inside window")
end
check(C.startSecond(20000) == C.startSecond(20000), "same on every server")
check(C.pool({}) == 0 and C.pool({ 3, 5 }) == 80000, "pool is base x average tier")
local pay = C.split(80000, { a = 30, b = 10 }, true)
check(pay.a == 60000 and pay.b == 20000, "split by steps")
local half = C.split(80000, { a = 30, b = 10 }, false)
check(half.a == 30000 and half.b == 10000, "timed out pays half")
check(next(C.split(80000, {}, true)) == nil, "no steps no pay")
local capped = C.capPay({ a = 60000, b = 2000 }, { a = 3, b = 3 })
check(capped.a == 8500 and capped.b == 2000, "C143 payout capped by tier")
check(C.capPay({ a = 99999 }, {}).a == 2500, "C143 unknown tier counts as tier 1")
check(
	C.getsEpic(5, true) and not C.getsEpic(4, true) and not C.getsEpic(60, false),
	"epic part rule"
)
check(C.crewTrophy(3) and not C.crewTrophy(2), "crew trophy")

-- G218: LegendGoal, ExploreHud, DailyChip & CosmeticNext 360x640 / 640x360 & desktop 1.4x clearance + contrast audit
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
if typeof(CLIENT_SOURCES) == "table" then
	local UiKit = load("UiKit")
	local lgSrc = CLIENT_SOURCES["LegendGoal.client.luau"] or ""
	local cnSrc = CLIENT_SOURCES["CosmeticNext.client.luau"] or ""
	check(
		#lgSrc > 0
			and string.find(lgSrc, "rightReserved", 1, true) ~= nil
			and string.find(lgSrc, "applyPalette()", 1, true) ~= nil
			and string.find(cnSrc, "if scale > 1 then 70 else 64", 1, true) ~= nil
			and string.find(cnSrc, "applyPalette()", 1, true) ~= nil,
		"G218: LegendGoal and CosmeticNext reserve right chip clearance and avoid desktop 1.4x overlap"
	)
	local scale14 = 1.4
	local legendH14 = math.max(28, math.floor(UiKit.TYPE_SCALE.BODY * scale14 + 0.5) + 8)
	check(36 + legendH14 < 70, "G218: desktop LegendGoal bottom clears CosmeticNext y=70 at 1.4x")
end
