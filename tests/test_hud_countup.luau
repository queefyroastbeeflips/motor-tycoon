-- Offline tests for HudCountUp (G48): <= 0.4 s duration cap, monotonic ease-out stepping,
-- mid-flight re-targeting, reduced-motion skip (explicit boolean and Motion.isReduced),
-- NaN/non-finite/negative edge cases, and HudBar.luau wiring.

local attrs: { [string]: any } = {}
local mockPlayer: any = {
	GetAttribute = function(_self: any, key: string)
		return attrs[key]
	end,
}

local mockPlayers = {
	LocalPlayer = mockPlayer,
}

local mockGuiService: { [string]: any } = {
	ReducedMotionEnabled = false,
}

local load = newServer({}, {
	Players = mockPlayers,
	GuiService = mockGuiService,
})

local HudCountUp = load("HudCountUp")
local Motion = load("Motion")

attrs["Setting_reducedMotion"] = false
mockGuiService.ReducedMotionEnabled = false

-- 1. MAX_DURATION and computeDuration cap
check(HudCountUp.MAX_DURATION == 0.4, "MAX_DURATION is strictly 0.4 seconds")
check(HudCountUp.computeDuration(0) == 0, "computeDuration(0) == 0")
check(HudCountUp.computeDuration(-50) == 0, "computeDuration(-50) == 0")
check(HudCountUp.computeDuration(0 / 0) == 0, "computeDuration(NaN) == 0")

local d1 = HudCountUp.computeDuration(1)
local d500 = HudCountUp.computeDuration(500)
local d10m = HudCountUp.computeDuration(10000000)
check(d1 > 0 and d1 <= 0.4, "computeDuration(1) is positive and <= 0.4")
check(d500 > d1 and d500 <= 0.4, "computeDuration(500) scales above 1 and stays <= 0.4")
check(d10m >= d500 and d10m <= 0.4, "computeDuration(10000000) caps cleanly at <= 0.4")

-- 2. Normal monotonic stepping finishing <= 0.4 s (both up and down)
local cash = HudCountUp.new(100)
check(
	cash.currentValue == 100 and cash.targetValue == 100 and not cash.active,
	"new initializes idle at initialValue"
)

HudCountUp.setTarget(cash, 1000)
check(cash.active, "setTarget activates count-up when motion enabled")
check(cash.duration > 0 and cash.duration <= 0.4, "setTarget duration capped at <= 0.4 s")

local prev = cash.currentValue
local totalDt = 0
for _ = 1, 24 do
	local dt = 1 / 60
	totalDt += dt
	local nextVal = HudCountUp.step(cash, dt)
	check(nextVal >= prev and nextVal <= 1000, "count-up steps monotonically toward target")
	prev = nextVal
	if not cash.active then
		break
	end
end
check(not cash.active, "count-up finishes within 24 frames (0.4 s at 60 Hz)")
check(totalDt <= 0.4 + 1e-6, "count-up elapsed time <= 0.4 s")
check(cash.currentValue == 1000, "count-up lands on exact target value")

-- Downward transition (e.g., purchase spend or XP bar reset)
local spend = HudCountUp.new(500)
HudCountUp.setTarget(spend, 200)
check(spend.active and spend.duration <= 0.4, "downward transition activates with <= 0.4 s cap")
local prevSpend = spend.currentValue
for _ = 1, 25 do
	local nextVal = HudCountUp.step(spend, 1 / 60)
	check(nextVal <= prevSpend and nextVal >= 200, "downward count-up decreases monotonically")
	prevSpend = nextVal
	if not spend.active then
		break
	end
end
check(not spend.active and spend.currentValue == 200, "downward count-up finishes at 200")

-- 3. Mid-flight re-targeting continues smoothly from currentValue without jumping back
local xp = HudCountUp.new(0)
HudCountUp.setTarget(xp, 0.5)
local midVal = HudCountUp.step(xp, 0.08)
check(xp.active and midVal > 0 and midVal < 0.5, "mid-flight value is strictly between 0 and 0.5")

HudCountUp.setTarget(xp, 0.9)
check(xp.active and xp.duration <= 0.4, "re-targeting keeps animation active with <= 0.4 s cap")
check(
	math.abs(xp.startValue - midVal) < 1e-9 and math.abs(xp.currentValue - midVal) < 1e-9,
	"re-targeting starts smoothly from in-flight currentValue"
)
check(xp.elapsed == 0 and xp.targetValue == 0.9, "re-targeting resets elapsed and updates target")

local nextAfterRetarget = HudCountUp.step(xp, 0.05)
check(
	nextAfterRetarget > midVal and nextAfterRetarget <= 0.9,
	"step advances from re-targeted start"
)
HudCountUp.step(xp, 0.4)
check(not xp.active and xp.currentValue == 0.9, "re-targeted animation finishes at 0.9 in <= 0.4 s")

-- 4. Reduced-motion skip (explicit boolean, Setting_reducedMotion, and GuiService.ReducedMotionEnabled)
local explicitSnap = HudCountUp.new(50)
HudCountUp.setTarget(explicitSnap, 999, true)
check(
	not explicitSnap.active and explicitSnap.duration == 0 and explicitSnap.currentValue == 999,
	"setTarget with explicit reducedMotion=true snaps immediately"
)

local stepSnap = HudCountUp.new(0)
HudCountUp.setTarget(stepSnap, 400, false)
check(stepSnap.active, "setTarget active before reduced-motion step")
local snappedVal = HudCountUp.step(stepSnap, 0.016, true)
check(
	not stepSnap.active and snappedVal == 400 and stepSnap.currentValue == 400,
	"step with explicit reducedMotion=true snaps immediately to targetValue"
)

attrs["Setting_reducedMotion"] = true
check(
	Motion.isReduced() == true,
	"Motion.isReduced reads Setting_reducedMotion=true on LocalPlayer"
)

local settingSnap = HudCountUp.new(10)
HudCountUp.setTarget(settingSnap, 2500)
check(
	not settingSnap.active and settingSnap.duration == 0 and settingSnap.currentValue == 2500,
	"setTarget skips animation when Motion.isReduced() is active via Setting_reducedMotion"
)

attrs["Setting_reducedMotion"] = false
local midSettingSnap = HudCountUp.new(0)
HudCountUp.setTarget(midSettingSnap, 800)
HudCountUp.step(midSettingSnap, 0.05)
check(midSettingSnap.active, "mid-flight active before Setting_reducedMotion toggles on")
attrs["Setting_reducedMotion"] = true
local midSnapped = HudCountUp.step(midSettingSnap, 0.016)
check(
	not midSettingSnap.active and midSnapped == 800 and midSettingSnap.currentValue == 800,
	"step snaps immediately when Setting_reducedMotion turns on mid-flight"
)
attrs["Setting_reducedMotion"] = false

-- GuiService.ReducedMotionEnabled alone AND combined with Setting_reducedMotion
mockGuiService.ReducedMotionEnabled = true
local guiSnap = HudCountUp.new(25)
HudCountUp.setTarget(guiSnap, 750, false)
check(
	not guiSnap.active and guiSnap.duration == 0 and guiSnap.currentValue == 750,
	"setTarget snaps immediately when GuiService.ReducedMotionEnabled=true even if explicit flag is false"
)

mockGuiService.ReducedMotionEnabled = false
local midGuiSnap = HudCountUp.new(0)
HudCountUp.setTarget(midGuiSnap, 600)
HudCountUp.step(midGuiSnap, 0.04)
check(midGuiSnap.active, "mid-flight active before GuiService.ReducedMotionEnabled turns on")
mockGuiService.ReducedMotionEnabled = true
local midGuiSnapped = HudCountUp.step(midGuiSnap, 0.016, false)
check(
	not midGuiSnap.active and midGuiSnapped == 600 and midGuiSnap.currentValue == 600,
	"step snaps immediately when GuiService.ReducedMotionEnabled turns on mid-flight"
)

attrs["Setting_reducedMotion"] = true
local bothSnap = HudCountUp.new(5)
HudCountUp.setTarget(bothSnap, 300)
check(
	not bothSnap.active and bothSnap.currentValue == 300,
	"setTarget snaps immediately when both GuiService.ReducedMotionEnabled and Setting_reducedMotion are true"
)
mockGuiService.ReducedMotionEnabled = false
attrs["Setting_reducedMotion"] = false

-- Nil LocalPlayer fallback honors GuiService.ReducedMotionEnabled cleanly
local loadNilPlayer = newServer({}, {
	Players = {},
	GuiService = mockGuiService,
})
local HudCountUpNil = loadNilPlayer("HudCountUp")
local nilPlayerState = HudCountUpNil.new(10)
HudCountUpNil.setTarget(nilPlayerState, 200)
check(
	nilPlayerState.active,
	"HudCountUp animates normally with nil LocalPlayer when GuiService.ReducedMotionEnabled=false"
)
mockGuiService.ReducedMotionEnabled = true
local nilSnapped = HudCountUpNil.step(nilPlayerState, 0.016)
check(
	not nilPlayerState.active and nilSnapped == 200 and nilPlayerState.currentValue == 200,
	"HudCountUp snaps immediately with nil LocalPlayer when GuiService.ReducedMotionEnabled=true"
)
mockGuiService.ReducedMotionEnabled = false

-- 5. NaN / non-finite / negative / zero dt edge cases
local nanInit = HudCountUp.new(0 / 0)
check(nanInit.currentValue == 0 and nanInit.targetValue == 0, "new(NaN) safely defaults to 0")
local posInfInit = HudCountUp.new(math.huge)
check(
	posInfInit.currentValue == 0 and posInfInit.targetValue == 0,
	"new(+inf) safely defaults to 0"
)
local negInfInit = HudCountUp.new(-math.huge)
check(
	negInfInit.currentValue == 0 and negInfInit.targetValue == 0,
	"new(-inf) safely defaults to 0"
)
check(HudCountUp.computeDuration(math.huge) == 0, "computeDuration(+inf) == 0")
check(HudCountUp.computeDuration(-math.huge) == 0, "computeDuration(-inf) == 0")

local safeState = HudCountUp.new(150)
HudCountUp.setTarget(safeState, 0 / 0)
check(
	not safeState.active and safeState.currentValue == 150 and safeState.targetValue == 150,
	"setTarget(NaN) leaves finite state intact and inactive"
)

HudCountUp.setTarget(safeState, math.huge)
check(
	not safeState.active and safeState.currentValue == 150 and safeState.targetValue == 150,
	"setTarget(+inf) leaves finite state intact and inactive"
)

HudCountUp.setTarget(safeState, -math.huge)
check(
	not safeState.active and safeState.currentValue == 150 and safeState.targetValue == 150,
	"setTarget(-inf) leaves finite state intact and inactive"
)

HudCountUp.setTarget(safeState, -25)
check(safeState.active and safeState.targetValue == -25, "negative finite target is supported")
local afterZeroDt = HudCountUp.step(safeState, 0)
check(
	afterZeroDt == 150 and safeState.elapsed == 0 and safeState.active,
	"zero dt leaves elapsed unchanged"
)
local afterNegDt = HudCountUp.step(safeState, -0.5)
check(
	afterNegDt == 150 and safeState.elapsed == 0 and safeState.active,
	"negative dt is clamped to 0"
)
local afterNegInfDt = HudCountUp.step(safeState, -math.huge)
check(
	afterNegInfDt == 150 and safeState.elapsed == 0 and safeState.active,
	"-inf dt leaves elapsed unchanged"
)
local afterNanDt = HudCountUp.step(safeState, 0 / 0)
check(afterNanDt == 150 and safeState.elapsed == 0 and safeState.active, "NaN dt is clamped to 0")
HudCountUp.step(safeState, 0.4)
check(not safeState.active and safeState.currentValue == -25, "finishes cleanly at -25")

-- Extreme finite opposite-sign span keeps duration capped at MAX_DURATION and avoids +/-inf overflow
local hugeSpanState = HudCountUp.new(-1e308)
HudCountUp.setTarget(hugeSpanState, 1e308)
check(
	hugeSpanState.active and hugeSpanState.duration == HudCountUp.MAX_DURATION,
	"extreme finite span activates with MAX_DURATION instead of overflowing to 0"
)
local hugeMid = HudCountUp.step(hugeSpanState, 0.2)
check(
	hugeMid == hugeMid and hugeMid ~= math.huge and hugeMid ~= -math.huge,
	"extreme finite span steps without producing NaN or inf"
)
local hugeEnd = HudCountUp.step(hugeSpanState, 0.2)
check(not hugeSpanState.active and hugeEnd == 1e308, "extreme finite span finishes at target")

-- 6. ALL_CLIENT_SOURCES["HudBar.luau"] wiring check
local ALL_SOURCES = (getfenv and getfenv(1).ALL_CLIENT_SOURCES)
	or _G.ALL_CLIENT_SOURCES
	or ALL_CLIENT_SOURCES
check(typeof(ALL_SOURCES) == "table", "ALL_CLIENT_SOURCES available in test environment")

local hudBarSrc = ALL_SOURCES["HudBar.luau"] or ""
check(hudBarSrc ~= "", "HudBar.luau present in ALL_CLIENT_SOURCES")
check(
	string.find(hudBarSrc, "HudCountUp", 1, true) ~= nil,
	"HudBar.luau imports and uses HudCountUp"
)
check(
	string.find(hudBarSrc, "HudCountUp.setTarget", 1, true) ~= nil
		and string.find(hudBarSrc, "HudCountUp.step", 1, true) ~= nil,
	"HudBar.luau drives counters via HudCountUp.setTarget and HudCountUp.step"
)
check(
	string.find(hudBarSrc, "Motion.isReduced()", 1, true) ~= nil,
	"HudBar.luau passes Motion.isReduced() to HudCountUp"
)
check(
	string.find(hudBarSrc, "TweenService", 1, true) == nil,
	"HudBar.luau contains no direct TweenService reference"
)

-- G88: +inf dt & reduced-motion / live palette HudBar wiring
local infState = HudCountUp.new(10)
HudCountUp.setTarget(infState, 500)
local infEnd = HudCountUp.step(infState, math.huge)
check(
	not infState.active and infEnd == 500 and infState.currentValue == 500,
	"step with +inf dt finishes cleanly at targetValue without NaN"
)
check(
	string.find(hudBarSrc, "onPaletteChanged", 1, true) ~= nil
		and string.find(hudBarSrc, "applyPalette", 1, true) ~= nil,
	"HudBar.luau hooks UiKit.onPaletteChanged for live colorblind palette updates"
)
check(
	string.find(hudBarSrc, "Motion.isReduced", 1, true) ~= nil
		and string.find(hudBarSrc, "if reduced then", 1, true) ~= nil,
	"HudBar.luau settles zeroed meters immediately under reduced motion"
)

-- G164: HudCountUp.snap rapid-state cleanup helper
local rapidCount = HudCountUp.new(100)
HudCountUp.setTarget(rapidCount, 1200)
HudCountUp.step(rapidCount, 0.08)
check(rapidCount.active and rapidCount.currentValue < 1200, "rapidCount mid-flight before snap")
local snappedVal = HudCountUp.snap(rapidCount)
check(
	snappedVal == 1200
		and not rapidCount.active
		and rapidCount.currentValue == 1200
		and rapidCount.elapsed == rapidCount.duration,
	"HudCountUp.snap settles mid-flight counter cleanly to targetValue"
)

-- G220: HudBar live ReducedMotion rapid snap cleanup, 1.4x TextSize sync & zero raw RGB
check(
	string.find(hudBarSrc, "Color3.fromRGB", 1, true) == nil
		and string.find(hudBarSrc, "applyPalette()", 1, true) ~= nil
		and string.find(hudBarSrc, "onReducedMotion", 1, true) ~= nil
		and string.find(hudBarSrc, "rmPrefConn:Disconnect()", 1, true) ~= nil
		and string.find(hudBarSrc, "moneyText.TextSize = wordMax", 1, true) ~= nil,
	"G220: HudBar snaps mid-flight tweens/counters cleanly on ReducedMotion, syncs 1.4x TextSize, and uses zero raw RGB"
)
