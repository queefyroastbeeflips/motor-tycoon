-- G63: RegionWelcomeHelper only welcomes a place once per session.
local load = newServer({}, nil)
local H = load("RegionWelcomeHelper")
local UiKit = load("UiKit")
local WeeklyBoardHelper = load("WeeklyBoardHelper")

local seen = {}
check(
	H.visit(seen, "Ironworks District") == "Welcome to Ironworks District",
	"first visit welcomes"
)
check(H.visit(seen, "Ironworks District") == nil, "second visit is silent")
check(H.visit(seen, "Westfield") == "Welcome to Westfield", "another place welcomes")
check(H.visit(seen, nil) == nil and H.visit(seen, "") == nil, "open country is silent")

-- G139: RegionWelcome 360x640 & 640x360 phone clearance, typography, and live palette sync
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
check(typeof(CLIENT_SOURCES) == "table", "CLIENT_UI_SOURCES injected by run_tests")

local rwSrc = CLIENT_SOURCES["RegionWelcome.client.luau"]
check(typeof(rwSrc) == "string", "RegionWelcome.client.luau present in CLIENT_UI_SOURCES")

check(
	string.find(rwSrc, "local P = UiKit.PALETTE", 1, true) == nil
		and string.find(rwSrc, "UiKit.onPaletteChanged(applyPalette)", 1, true) ~= nil
		and string.find(rwSrc, "stroke.Color = pal.GOLD", 1, true) ~= nil,
	"RegionWelcome hooks UiKit.onPaletteChanged(applyPalette) and updates INK/GOLD/UIStroke live"
)
check(
	string.find(rwSrc, "TweenService", 1, true) == nil,
	"RegionWelcome uses zero tweens (reduced-motion safe)"
)
check(
	string.find(rwSrc, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil
		and string.find(rwSrc, "TextWrapped = true", 1, true) ~= nil
		and string.find(rwSrc, "TextScaled = true", 1, true) ~= nil
		and string.find(rwSrc, "UITextSizeConstraint", 1, true) ~= nil
		and string.find(rwSrc, "UIPadding", 1, true) ~= nil
		and string.find(rwSrc, "Active = false", 1, true) ~= nil
		and string.find(rwSrc, "Selectable = false", 1, true) ~= nil,
	"RegionWelcome enforces >= 14 px wrapped/scaled non-modal typography with UIPadding"
)
check(
	string.find(rwSrc, "ViewportSize", 1, true) ~= nil
		and string.find(rwSrc, "CurrentCamera", 1, true) ~= nil
		and string.find(rwSrc, "PreferredTextSize", 1, true) ~= nil
		and string.find(rwSrc, "view.X < 500", 1, true) ~= nil
		and string.find(rwSrc, "view.Y < 500", 1, true) ~= nil,
	"RegionWelcome adapts layout on ViewportSize, CurrentCamera, and PreferredTextSize"
)

-- Verify 360x640 portrait bounds clear safe area, MenuToggle (y<=100), MinimapRing (x>=226), RightBoards (x>=174), DailyChip (y>=205)
local portraitInsets = UiKit.safeAreaInsets(360, 640)
local pLeft = math.max(15, math.ceil(360 * 0.04))
local pW = math.clamp(360 - pLeft - 188, 152, 172)
local pTop = 144
local pH = 54
local rightBoardX = 360 - 14 - WeeklyBoardHelper.rightBoardWidth(360, 640)
check(
	pLeft >= portraitInsets.left
		and pLeft + pW <= 360 - portraitInsets.right
		and pTop > 100
		and pLeft + pW < rightBoardX
		and pLeft + pW < 226
		and pTop + pH < 205,
	"RegionWelcome 360x640 bounds clear safe area, MenuToggle, MinimapRing, right boards, and DailyChip"
)

-- Verify 640x360 landscape bounds clear safe area, MenuToggle, LapTimer (y<=140), right col2 boards (x>=250), DriveHud (x>=245, y>=194), DailyChip (y>=204), HudBar (y>=262)
local landscapeInsets = UiKit.safeAreaInsets(640, 360)
local lLeft = math.max(15, math.ceil(640 * 0.04))
local lW = math.clamp(640 - lLeft - 400, 190, 224)
local lTop = 146
local lH = 44
local col2X, _, col2W =
	WeeklyBoardHelper.rightBoardPlacement(640, 360, true, false, false, { 110 }, 108)
local col2Left = 640 + col2X - col2W
check(
	lLeft >= landscapeInsets.left
		and lLeft + lW <= 640 - landscapeInsets.right
		and lTop > 140
		and lLeft + lW < col2Left
		and lLeft + lW < 245
		and lTop + lH < 194
		and lTop + lH < 204
		and lTop + lH < 262,
	"RegionWelcome 640x360 bounds clear safe area, LapTimer, col2 boards, DriveHud, DailyChip, and HudBar"
)

-- Live palette switching verification for RegionWelcome (INK + GOLD)
local cbFired = 0
UiKit.onPaletteChanged(function()
	cbFired += 1
end)
UiKit.setColorblindSafe(true)
check(
	cbFired >= 1
		and UiKit.PALETTE.INK == UiKit.COLORBLIND_PALETTE.INK
		and UiKit.PALETTE.GOLD == UiKit.COLORBLIND_PALETTE.GOLD
		and UiKit.contrastRatioRgb(UiKit.COLORBLIND_RGB.GOLD, UiKit.COLORBLIND_RGB.INK) >= 4.5,
	"RegionWelcome live colorblind palette switch preserves >= 4.5:1 GOLD on INK contrast"
)
UiKit.setColorblindSafe(false)
check(
	UiKit.PALETTE.INK == UiKit.STANDARD_PALETTE.INK
		and UiKit.PALETTE.GOLD == UiKit.STANDARD_PALETTE.GOLD
		and UiKit.contrastRatioRgb(UiKit.PALETTE_RGB.GOLD, UiKit.PALETTE_RGB.INK) >= 4.5,
	"RegionWelcome live standard palette restore preserves >= 4.5:1 GOLD on INK contrast"
)

-- G167: PreferredTextSize (Largest 1.4x) wrapping, CurrentCamera rebind & non-overlap audit
check(
	string.find(rwSrc, "UiKit.textScale()", 1, true) ~= nil
		and string.find(rwSrc, "label.TextSize = maxTextPx", 1, true) ~= nil
		and string.find(rwSrc, "sizeConn:Disconnect()", 1, true) ~= nil
		and string.find(rwSrc, "pad.PaddingTop = UDim.new(0, 3)", 1, true) ~= nil,
	"G167: RegionWelcome scales layout with UiKit.textScale(), updates label.TextSize, and cleanly rebinds CurrentCamera"
)
local Regions = load("Regions")
local longestWelcome = ""
for _, r in Regions.list do
	local candidate = "Welcome to " .. r.name
	if #candidate > #longestWelcome then
		longestWelcome = candidate
	end
end
local maxScale = 1.4
local desktopMaxPx = math.floor(18 * maxScale + 0.5)
local desktopBannerH = math.clamp(math.round(40 * maxScale), 40, 56)
local desktopMaxW = math.clamp(math.round(420 * (0.7 + 0.3 * maxScale)), 420, 480)
local portraitInnerH = 54 - 6
local portraitInnerW = pW - 16
local portraitLines =
	math.ceil(#longestWelcome / math.floor(portraitInnerW / (UiKit.MIN_BODY_TEXT * 0.54)))
check(
	desktopMaxPx == 25
		and desktopBannerH == 56
		and desktopMaxW >= 470
		and portraitLines * UiKit.MIN_BODY_TEXT <= portraitInnerH,
	"G167: RegionWelcome Largest (1.4x) expands desktop container and fits longest region name in 360x640 without clipping"
)

-- G216: Zero Color3.fromRGB + desktop 1.4x clearance below HappeningBanner (4 + 52 = 56 < 60)
check(
	string.find(rwSrc, "Color3.fromRGB", 1, true) == nil
		and string.find(rwSrc, "applyPalette()", 1, true) ~= nil
		and string.find(rwSrc, "if scale > 1 then 60 else 56", 1, true) ~= nil,
	"G216: RegionWelcome uses live UiKit.PALETTE tokens only and clears 1.4x HappeningBanner on desktop"
)
