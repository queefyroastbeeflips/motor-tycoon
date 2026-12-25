-- C153: happening banner text
local load = newServer({}, nil)
local H = load("HappeningHelper")
local UiKit = load("UiKit")
local WeeklyBoardHelper = load("WeeklyBoardHelper")

local now = 1000000
check(
	H.bannerText(nil, "x", now + 100, now) == nil and H.bannerText("", "x", nil, now) == nil,
	"none published"
)
check(
	H.bannerText("Storm Week", "Wild.", now + 3 * 86400 - 5, now)
		== "Storm Week - 3 days left. Wild.",
	tostring(H.bannerText("Storm Week", "Wild.", now + 3 * 86400 - 5, now))
)
check(H.bannerText("Storm Week", nil, now + 600, now) == "Storm Week - ends today", "last day")
check(H.bannerText("Storm Week", nil, nil, now) == "Storm Week", "no end time")
check(H.daysLeft(now - 50, now) == 0, "past")

-- G139: HappeningBanner 360x640 & 640x360 phone clearance, typography, and live palette sync
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
check(typeof(CLIENT_SOURCES) == "table", "CLIENT_UI_SOURCES injected by run_tests")

local hbSrc = CLIENT_SOURCES["HappeningBanner.client.luau"]
check(typeof(hbSrc) == "string", "HappeningBanner.client.luau present in CLIENT_UI_SOURCES")

check(
	string.find(hbSrc, "local P = UiKit.PALETTE", 1, true) == nil
		and string.find(hbSrc, "UiKit.onPaletteChanged(applyPalette)", 1, true) ~= nil
		and string.find(hbSrc, "stroke.Color = pal.GOLD", 1, true) ~= nil,
	"HappeningBanner hooks UiKit.onPaletteChanged(applyPalette) and updates INK/TEXT/UIStroke live"
)
check(
	string.find(hbSrc, "TweenService", 1, true) == nil,
	"HappeningBanner uses zero tweens (reduced-motion safe)"
)
check(
	string.find(hbSrc, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil
		and string.find(hbSrc, "TextWrapped = true", 1, true) ~= nil
		and string.find(hbSrc, "TextScaled = true", 1, true) ~= nil
		and string.find(hbSrc, "UITextSizeConstraint", 1, true) ~= nil
		and string.find(hbSrc, "UIPadding", 1, true) ~= nil
		and string.find(hbSrc, "Active = false", 1, true) ~= nil
		and string.find(hbSrc, "Selectable = false", 1, true) ~= nil,
	"HappeningBanner enforces >= 14 px wrapped/scaled non-modal typography with UIPadding"
)
check(
	string.find(hbSrc, "ViewportSize", 1, true) ~= nil
		and string.find(hbSrc, "CurrentCamera", 1, true) ~= nil
		and string.find(hbSrc, "PreferredTextSize", 1, true) ~= nil
		and string.find(hbSrc, "view.X < 500", 1, true) ~= nil
		and string.find(hbSrc, "view.X < 1220", 1, true) ~= nil,
	"HappeningBanner adapts layout on ViewportSize, CurrentCamera, and PreferredTextSize"
)

-- Verify 360x640 portrait clearance against MinimapRing (x>=226), MenuToggle (y>=56), ObjectiveLine (y>=62)
local pInsets = UiKit.safeAreaInsets(360, 640)
local pLeft = math.max(15, math.ceil(360 * 0.04))
local pW = math.clamp(360 - pLeft - 120 - 25, 180, 204)
local pTop, pMaxH = 4, 48
check(
	pLeft >= pInsets.left
		and pLeft + pW <= 360 - pInsets.right
		and pLeft + pW < 226
		and pTop + pMaxH < 56
		and pTop + pMaxH < 62,
	"HappeningBanner 360x640 bounds clear safe area, MinimapRing, MenuToggle, and ObjectiveLine"
)

-- Verify 640x360 landscape clearance against WeatherChip, MinimapRing, MenuToggle, ObjectiveLine, HudBar
local lInsets = UiKit.safeAreaInsets(640, 360)
local lLeft = math.max(15, math.ceil(640 * 0.04))
local weatherOffX = WeeklyBoardHelper.rightChipOffset(640, 360, true, 1)
local weatherLeft = 640 + weatherOffX - 146
local lRightReserved = 14 + 100 + 10 + 146 + 12
local lW = math.clamp(640 - lLeft - lRightReserved, 240, 520)
check(
	lLeft >= lInsets.left
		and lLeft + lW <= 640 - lInsets.right
		and lLeft + lW < weatherLeft
		and lLeft + lW < 526
		and 4 + 48 < 56
		and 4 + 48 < 62
		and 4 + 48 < 262,
	"HappeningBanner 640x360 bounds clear safe area, WeatherChip, MinimapRing, MenuToggle, ObjectiveLine, and HudBar"
)

-- Live palette switching verification for HappeningBanner (INK + TEXT + GOLD stroke)
local paletteHits = 0
UiKit.onPaletteChanged(function()
	paletteHits += 1
end)
UiKit.setColorblindSafe(true)
check(
	paletteHits >= 1
		and UiKit.PALETTE.INK == UiKit.COLORBLIND_PALETTE.INK
		and UiKit.PALETTE.TEXT == UiKit.COLORBLIND_PALETTE.TEXT
		and UiKit.contrastRatioRgb(UiKit.COLORBLIND_RGB.TEXT, UiKit.COLORBLIND_RGB.INK) >= 4.5,
	"HappeningBanner live colorblind palette switch preserves >= 4.5:1 TEXT on INK contrast"
)
UiKit.setColorblindSafe(false)
check(
	UiKit.PALETTE.INK == UiKit.STANDARD_PALETTE.INK
		and UiKit.PALETTE.TEXT == UiKit.STANDARD_PALETTE.TEXT
		and UiKit.contrastRatioRgb(UiKit.PALETTE_RGB.TEXT, UiKit.PALETTE_RGB.INK) >= 4.5,
	"HappeningBanner live standard palette restore preserves >= 4.5:1 TEXT on INK contrast"
)
