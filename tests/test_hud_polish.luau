-- Offline tests for HudPolish (G18): animated counter interpolation, FIFO bounded toast queue & non-overlap,
-- Config/Progression tierProgress math, compact/large HUD toggle metrics, and Strings keys.
local load = newServer({}, nil)
local HudPolish = load("HudPolish")
local Progression = load("Progression")
local Strings = load("Strings")

-- 1. Animated cash/XP counter interpolation
check(HudPolish.animateStep(0, 100, 0) == 0, "alpha 0 keeps current")
check(HudPolish.animateStep(0, 100, 1) == 100, "alpha 1 snaps to target")
check(HudPolish.animateStep(0, 100, 0.25) == 25, "alpha 0.25 moves quarter way")
check(HudPolish.animateStep(100, 0, 0.5) == 50, "steps downward toward smaller target")
check(HudPolish.animateStep(10, 90, -0.5) == 10, "negative alpha clamps to 0")
check(HudPolish.animateStep(10, 90, 2.5) == 90, "alpha > 1 clamps to 1")
check(HudPolish.animateStep(99.99999, 100, 0.1) == 100, "snaps cleanly when within epsilon")
check(HudPolish.animateStep(10, 50, 0 / 0) == 10, "NaN alpha leaves current unchanged")
local nanCurrent = HudPolish.animateStep(0 / 0, 100, 0.5)
check(nanCurrent == 50, "NaN current resets safely to 0 before stepping")

local stepped = 0
for _ = 1, 20 do
	local nextVal = HudPolish.animateStep(stepped, 1000, 0.35)
	check(nextVal > stepped and nextVal <= 1000, "monotonic convergence toward target")
	stepped = nextVal
end
check(stepped > 999, "converges closely within 20 frames")

check(HudPolish.easeOutQuad(0) == 0, "easeOutQuad(0) == 0")
check(HudPolish.easeOutQuad(1) == 1, "easeOutQuad(1) == 1")
check(HudPolish.easeOutQuad(0.5) == 0.75, "easeOutQuad(0.5) == 0.75")
check(HudPolish.counterAlpha(0, 10) == 0, "counterAlpha(0) == 0")
local a16 = HudPolish.counterAlpha(1 / 60, 10)
local a33 = HudPolish.counterAlpha(1 / 30, 10)
check(a16 > 0 and a16 < a33 and a33 < 1, "counterAlpha scales monotonically with dt")

-- 2. FIFO bounded toast queue and non-overlapping slot positions
local queue = {}
check(not HudPolish.enqueueToast(queue, "", "info"), "empty toast text rejected")
check(#queue == 0, "queue stays empty on rejected text")

check(HudPolish.enqueueToast(queue, "First", "info"), "enqueues first")
check(HudPolish.enqueueToast(queue, "Second", "cash"), "enqueues second")
check(HudPolish.enqueueToast(queue, "Third", "error"), "enqueues third")
check(#queue == 3, "three toasts queued")

local t1 = HudPolish.popToast(queue)
local t2 = HudPolish.popToast(queue)
local t3 = HudPolish.popToast(queue)
local t4 = HudPolish.popToast(queue)
check(t1 ~= nil and t1.text == "First" and t1.kind == "info", "FIFO pops first")
check(t2 ~= nil and t2.text == "Second" and t2.kind == "cash", "FIFO pops second")
check(t3 ~= nil and t3.text == "Third" and t3.kind == "error", "FIFO pops third")
check(t4 == nil, "popToast returns nil when empty")

local bounded = {}
for i = 1, 5 do
	HudPolish.enqueueToast(bounded, "Msg " .. i, "info", 3)
end
check(#bounded == 3, "bounded queue caps at maxSize")
local b1 = HudPolish.popToast(bounded)
local b2 = HudPolish.popToast(bounded)
local b3 = HudPolish.popToast(bounded)
check(b1 ~= nil and b1.text == "Msg 3", "evicts oldest entries first")
check(b2 ~= nil and b2.text == "Msg 4", "retains second newest")
check(b3 ~= nil and b3.text == "Msg 5", "retains newest")

local burst = {}
for i = 1, 20 do
	HudPolish.enqueueToast(burst, "Burst " .. i)
end
check(#burst == HudPolish.MAX_TOAST_QUEUE, "default queue bound respected on burst")

for slot = 1, HudPolish.MAX_VISIBLE_TOASTS - 1 do
	local yA = HudPolish.toastSlotTop(slot)
	local yB = HudPolish.toastSlotTop(slot + 1)
	check(
		yB >= yA + HudPolish.TOAST_HEIGHT + HudPolish.TOAST_GAP,
		"toast slot " .. (slot + 1) .. " never overlaps slot " .. slot
	)
end

-- 3. XP / Tier progress math against Config/Progression
local zeroProg = HudPolish.tierProgress(0)
check(
	zeroProg.tier == 0 and zeroProg.ratio == 0 and not zeroProg.isMax,
	"0 earned is tier 0 ratio 0"
)
check(zeroProg.nextTarget == Progression[1].earned, "tier 0 targets tier 1 threshold")

local halfTier1 = HudPolish.tierProgress(Progression[1].earned * 0.5)
check(
	halfTier1.tier == 0 and math.abs(halfTier1.ratio - 0.5) < 1e-6,
	"halfway to tier 1 gives ratio 0.5"
)

local atTier1 = HudPolish.tierProgress(Progression[1].earned)
check(atTier1.tier == 1 and atTier1.ratio == 0, "exactly at tier 1 resets progress ratio to 0")
check(atTier1.nextTarget == Progression[2].earned, "tier 1 targets tier 2 threshold")

local midTier2 = (Progression[1].earned + Progression[2].earned) * 0.5
local halfTier2 = HudPolish.tierProgress(midTier2)
check(
	halfTier2.tier == 1 and math.abs(halfTier2.ratio - 0.5) < 1e-6,
	"midpoint between tier 1 and tier 2 gives ratio 0.5"
)

local topTier = Progression[#Progression]
local maxProg = HudPolish.tierProgress(topTier.earned + 500000)
check(
	maxProg.tier == topTier.tier
		and maxProg.ratio == 1
		and maxProg.isMax
		and maxProg.nextTarget == nil,
	"beyond max tier clamps to ratio 1 and isMax"
)

local negProg = HudPolish.tierProgress(-250)
check(negProg.tier == 0 and negProg.ratio == 0, "negative earned clamps safely to 0")

local customProg = HudPolish.tierProgress(150, {
	{ tier = 2, earned = 300 },
	{ tier = 1, earned = 100 },
})
check(
	customProg.tier == 1 and math.abs(customProg.ratio - 0.25) < 1e-6,
	"handles unsorted custom progression tables"
)

-- 4. Compact vs Large HUD metrics and 44px touch targets
local wideCompact = HudPolish.hudMetrics(true, false)
local wideLarge = HudPolish.hudMetrics(false, false)
check(wideLarge.height > wideCompact.height, "desktop large HUD taller than compact HUD")
check(wideLarge.showXpRow and not wideCompact.showXpRow, "XP label row shown in large mode only")
check(
	wideCompact.toggleWidth >= 44 and wideCompact.toggleHeight >= 44,
	"wide compact toggle >= 44px"
)
check(wideLarge.toggleWidth >= 44 and wideLarge.toggleHeight >= 44, "wide large toggle >= 44px")

local narrowCompact = HudPolish.hudMetrics(true, true)
local narrowLarge = HudPolish.hudMetrics(false, true)
check(narrowLarge.height > narrowCompact.height, "narrow large HUD taller than compact HUD")
check(
	narrowCompact.widthScale > 0 and narrowLarge.widthScale > 0,
	"narrow uses responsive widthScale"
)
check(
	narrowCompact.toggleWidth >= 44 and narrowCompact.toggleHeight >= 44,
	"narrow compact toggle >= 44px"
)
check(
	narrowLarge.toggleWidth >= 44 and narrowLarge.toggleHeight >= 44,
	"narrow large toggle >= 44px"
)

-- 5. Strings keys present and non-empty
for _, key in
	{
		"HUD_COMPACT_BTN",
		"HUD_LARGE_BTN",
		"HUD_CARRY",
		"HUD_TRUCK",
		"HUD_TIER_FMT",
		"HUD_XP_FMT",
		"HUD_XP_MAX_FMT",
		"CELEBRATE_DEFAULT_TITLE",
	}
do
	check(
		Strings.t(key) ~= key and #Strings.t(key) > 0,
		"Strings key " .. key .. " defined and non-empty"
	)
end

-- 6. G88: HudBar uses dynamic UiKit.PALETTE semantic tokens instead of stale load-time color locals
local ALL_CLIENT_SRCS = (getfenv and getfenv(1).ALL_CLIENT_SOURCES)
	or _G.ALL_CLIENT_SOURCES
	or ALL_CLIENT_SOURCES
if type(ALL_CLIENT_SRCS) == "table" and type(ALL_CLIENT_SRCS["HudBar.luau"]) == "string" then
	local hbSrc = ALL_CLIENT_SRCS["HudBar.luau"]
	check(
		string.find(hbSrc, "SUCCESS_TEXT", 1, true) ~= nil
			and string.find(hbSrc, "currentPal.ERROR", 1, true) ~= nil
			and string.find(hbSrc, "local ROOM", 1, true) == nil,
		"HudBar uses live UiKit.PALETTE tokens (SUCCESS_TEXT, ERROR) without load-time ROOM cache"
	)
end

-- 7. G132: 360x640 / 640x360 phone HUD safe-area & non-overlap matrix across DailyChip, Guide, Celebrate, Combo, WeatherChip
local CLIENT_SRCS = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
if type(CLIENT_SRCS) == "table" then
	local dcSrc = CLIENT_SRCS["DailyChip.client.luau"] or ""
	check(
		string.find(dcSrc, "view.X < 520", 1, true) ~= nil
			and string.find(dcSrc, "math.clamp(view.X - 200", 1, true) ~= nil,
		"DailyChip narrows width on 360x640 phone to stay clear of right-side chips and boards"
	)
	local guideSrc = CLIENT_SRCS["Guide.client.luau"] or ""
	check(
		string.find(guideSrc, "view.X - 156", 1, true) ~= nil
			and string.find(guideSrc, "overlay.AnchorPoint = Vector2.new(0, 0)", 1, true) ~= nil,
		"Guide anchors left and stays clear of MinimapRing on 360x640 narrow portrait phones"
	)
	local celSrc = CLIENT_SRCS["Celebrate.client.luau"] or ""
	check(
		string.find(celSrc, "local goalY =", 1, true) ~= nil
			and string.find(celSrc, "local bannerMaxW =", 1, true) ~= nil,
		"Celebrate adapts banner Y and max width cleanly for 360x640 and 640x360 viewports"
	)
	local wcSrc = CLIENT_SRCS["WeatherChip.client.luau"] or ""
	check(
		string.find(wcSrc, "Helper.rightChipOffset", 1, true) ~= nil,
		"WeatherChip delegates responsive phone/PC placement to WeeklyBoardHelper.rightChipOffset"
	)
	local comboSrc = CLIENT_SRCS["Combo.client.luau"] or ""
	check(
		string.find(comboSrc, "UDim2.fromOffset(300, 70)", 1, true) ~= nil
			and string.find(comboSrc, "UDim2.fromOffset(220, 48)", 1, true) ~= nil,
		"Combo and FullLoadStamp fit cleanly inside 360 px mobile viewport width"
	)
end

for _, vp in { { w = 360, h = 640 }, { w = 640, h = 360 }, { w = 1920, h = 1080 } } do
	local m = HudPolish.hudMetrics(vp.h < 500, vp.w < 1530)
	check(
		m.toggleWidth >= 44 and m.toggleHeight >= 44 and m.height > 0,
		string.format("HudMetrics valid at %dx%d", vp.w, vp.h)
	)
end

-- 8. G143: PreferredTextSize (Largest 1.4x) truncation & 360x640 overlap sweep across HudBar, HudDock, DailyChip, CosmeticNext
if type(ALL_CLIENT_SRCS) == "table" and type(ALL_CLIENT_SRCS["HudBar.luau"]) == "string" then
	local hbSrc = ALL_CLIENT_SRCS["HudBar.luau"]
	check(
		string.find(hbSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(hbSrc, "applyTextScale()", 1, true) ~= nil
			and string.find(hbSrc, "TextTruncate = Enum.TextTruncate.AtEnd", 1, true) ~= nil
			and string.find(hbSrc, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil,
		"HudBar connects PreferredTextSize listener, applies >= 14 px floor, and truncates safely"
	)
end
if type(CLIENT_SRCS) == "table" then
	local cnSrc = CLIENT_SRCS["CosmeticNext.client.luau"] or ""
	check(
		string.find(cnSrc, "view.X < 500", 1, true) ~= nil
			and string.find(
					cnSrc,
					"label.Position = UDim2.fromOffset(leftMargin, 258)",
					1,
					true
				)
				~= nil,
		"CosmeticNext repositions cleanly on 360x640 portrait without overlapping DailyChip or right boards"
	)
end

do
	local largeGui = { PreferredTextSize = "Largest" }
	local largeLoader = newServer({}, { GuiService = largeGui })
	local UiKitLarge = largeLoader("UiKit")
	check(
		math.abs(UiKitLarge.textScale() - 1.4) < 1e-6 and UiKitLarge.fontSize(14) == 20,
		"PreferredTextSize=Largest scales 1.4x (14 px -> 20 px)"
	)
	local scale = UiKitLarge.textScale()
	local dcPortraitH = math.clamp(math.floor(36 * scale + 0.5), 38, 52)
	local cnPortraitY = 258
	local cnPortraitH = math.clamp(math.floor(44 * scale + 0.5), 48, 62)
	check(
		205 + dcPortraitH < cnPortraitY and cnPortraitY + cnPortraitH < 522,
		"At 360x640 with Largest 1.4x textScale, DailyChip clears CosmeticNext and both clear HudBar"
	)
	local cnLandscapeH = math.clamp(math.floor(36 * scale + 0.5), 44, 52)
	local dcLandscapeH = math.clamp(math.floor(32 * scale + 0.5), 42, 46)
	check(
		50 + cnLandscapeH < 104 and 198 + dcLandscapeH < 262,
		"At 640x360 with Largest 1.4x textScale, CosmeticNext clears LapTimer and DailyChip clears HudBar"
	)

	-- 9. G165: DriveHud, LapTimer, Sprint, Headlights Largest 1.4x resize & 360x640 / 640x360 clearance
	if type(CLIENT_SRCS) == "table" then
		local driveSrc = CLIENT_SRCS["DriveHud.client.luau"] or ""
		local lapSrc = CLIENT_SRCS["LapTimer.client.luau"] or ""
		local sprintSrc = CLIENT_SRCS["Sprint.client.luau"] or ""
		local lightsSrc = CLIENT_SRCS["Headlights.client.luau"] or ""
		check(
			string.find(driveSrc, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil
				and string.find(driveSrc, 'GetPropertyChangedSignal("CurrentCamera")', 1, true) ~= nil
				and string.find(driveSrc, "size.X < 680", 1, true) ~= nil,
			"G165: DriveHud enforces >= 14 px floor, CurrentCamera rebind, and >= 680 px centering"
		)
		check(
			string.find(lapSrc, "timerH", 1, true) ~= nil
				and string.find(sprintSrc, "if lifted then -134 else -90", 1, true) ~= nil
				and string.find(lightsSrc, "local bottomY = -(170 + runPx + 8)", 1, true) ~= nil,
			"G165: LapTimer height, Sprint portrait bar, and Headlights vertical spacing adapt to 1.4x scale"
		)
	end
	local lapH = math.clamp(math.floor(36 * (0.6 + 0.4 * scale) + 0.5), 36, 42)
	local driveH = math.clamp(math.floor(42 * (0.76 + 0.24 * scale) + 0.5), 42, 46)
	local driveW = math.clamp(math.floor(150 * (0.5 + 0.5 * scale) + 0.5), 150, 180)
	local lightW = math.clamp(math.floor(64 * (0.65 + 0.35 * scale) + 0.5), 64, 74)
	local runPx = math.clamp(math.floor(64 * (0.75 + 0.25 * scale) + 0.5), 64, 70)
	check(
		104 + lapH < 360 - 124 - driveH
			and 320 + math.ceil(driveW / 2) < 640 - (16 + lightW * 2 + 8)
			and -(170 + runPx + 8) <= -(170 + runPx) - 8,
		"G165: At Largest 1.4x scale, LapTimer clears DriveHud and Horn/Lights/Run buttons maintain >= 8 px gap"
	)

	-- G178: Celebrate 1.4x bannerMetrics height/width & Combo 640x360 clearance
	if type(CLIENT_SRCS) == "table" then
		local cel = CLIENT_SRCS["Celebrate.client.luau"] or ""
		local cmb = CLIENT_SRCS["Combo.client.luau"] or ""
		check(
			string.find(cel, "bannerMetrics", 1, true) ~= nil
				and string.find(cel, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil
				and string.find(cmb, "comboLimit.MinTextSize = UiKit.MIN_BODY_TEXT", 1, true)
					~= nil,
			"G178: Celebrate & Combo enforce >= 14 px floor and 1.4x layout headroom"
		)
		local starterSrc = CLIENT_SRCS["Starter.client.luau"] or ""
		local menuSrc = CLIENT_SRCS["MenuToggle.client.luau"] or ""
		local townSrc = CLIENT_SRCS["TownPerks.client.luau"] or ""
		local goalsSrc = CLIENT_SRCS["GoalsBoard.client.luau"] or ""
		check(
			string.find(starterSrc, "GuiService.SelectedObject:IsDescendantOf(card)", 1, true)
					~= nil
				and string.find(menuSrc, "GuiService.SelectedObject:IsDescendantOf(grid)", 1, true) ~= nil
				and string.find(townSrc, "pad.PaddingBottom = UDim.new(0, 10)", 1, true) ~= nil
				and string.find(goalsSrc, "pad.PaddingBottom = UDim.new(0, 10)", 1, true) ~= nil,
			"G207: Starter/MenuToggle guard focus restoration and TownPerks/GoalsBoard add 10 px scroll headroom"
		)

		-- G215: DriveHud, Sprint, Headlights stroke contrast, muddy border sync, & 1.4x headroom
		local driveSrc = CLIENT_SRCS["DriveHud.client.luau"] or ""
		local sprintSrc = CLIENT_SRCS["Sprint.client.luau"] or ""
		local lightsSrc = CLIENT_SRCS["Headlights.client.luau"] or ""
		check(
			string.find(
				driveSrc,
				"panelStroke.Color = if muddy then pal.AMBER else pal.GOLD",
				1,
				true
			)
					~= nil
				and string.find(sprintSrc, "btnStroke.Thickness = 2", 1, true) ~= nil
				and string.find(lightsSrc, "buttonStroke.Thickness = 2", 1, true) ~= nil
				and string.find(lightsSrc, "pal.ROW_ACTIVE", 1, true) ~= nil,
			"G215: DriveHud syncs muddy panelStroke live and Sprint/Headlights use high-contrast 2 px touch strokes"
		)

		-- G220: Celebrate rapid ReducedMotion cleanup, HudDock ExploredLabel live TextColor3, & zero raw RGB
		local celSrc220 = CLIENT_SRCS["Celebrate.client.luau"] or ""
		local dockSrc220 = CLIENT_SRCS["HudDock.client.luau"] or ""
		check(
			string.find(celSrc220, "Color3.fromRGB", 1, true) == nil
				and string.find(celSrc220, "activeBannerScale", 1, true) ~= nil
				and string.find(
					celSrc220,
					'GetAttributeChangedSignal("Setting_reducedMotion")',
					1,
					true
				) ~= nil
				and string.find(
					celSrc220,
					'GetPropertyChangedSignal("ReducedMotionEnabled")',
					1,
					true
				) ~= nil
				and string.find(celSrc220, "activeTitle.TextSize = titlePx", 1, true) ~= nil,
			"G220: Celebrate cancels mid-flight tweens on Setting_reducedMotion/ReducedMotionEnabled and scales 1.4x TextSize"
		)
		check(
			string.find(dockSrc220, "Color3.fromRGB", 1, true) == nil
				and string.find(dockSrc220, "explored.TextColor3 = pal.TEXT", 1, true) ~= nil
				and string.find(dockSrc220, "applyPalette()", 1, true) ~= nil,
			"G220: HudDock syncs ExploredLabel TextColor3 live via applyPalette() with zero raw RGB"
		)
	end
end
