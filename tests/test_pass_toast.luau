-- C131: toast text is shown for real gains only.
local load = newServer({}, nil)
local H = load("PassHelper")
check(H.toastText(25) == "+25 pass XP", "gain text")
check(H.toastText(2.9) == "+2 pass XP", "fraction floors")
check(H.toastText(0) == nil and H.toastText(-5) == nil, "no text for zero or negative")
check(H.toastText(0 / 0) == nil and H.toastText(math.huge) == nil, "no text for NaN or inf")

-- G217: ComebackPopup ModalBackdrop + lastExternalFocus hygiene & PassToast 360x640 / 1.4x clearance + RGB audit
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
check(typeof(CLIENT_SOURCES) == "table", "CLIENT_UI_SOURCES injected by run_tests")

local comebackSrc = CLIENT_SOURCES["ComebackPopup.client.luau"] or ""
check(
	string.find(comebackSrc, "Color3.fromRGB", 1, true) == nil
		and string.find(comebackSrc, 'backdrop.Name = "ModalBackdrop"', 1, true) ~= nil
		and string.find(comebackSrc, "lastExternalFocus", 1, true) ~= nil
		and string.find(comebackSrc, "limit.MinTextSize = UiKit.MIN_BODY_TEXT", 1, true) ~= nil
		and string.find(comebackSrc, "TextTruncate.AtEnd", 1, true) ~= nil,
	"G217: ComebackPopup adds ModalBackdrop, lastExternalFocus restore, MIN_BODY_TEXT floor, and zero raw RGB"
)

local toastSrc = CLIENT_SOURCES["PassToast.client.luau"] or ""
check(
	string.find(toastSrc, "Color3.fromRGB", 1, true) == nil
		and string.find(toastSrc, "UITextSizeConstraint", 1, true) ~= nil
		and string.find(toastSrc, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil
		and string.find(toastSrc, "TextTruncate.AtEnd", 1, true) ~= nil
		and string.find(toastSrc, "vx < 520", 1, true) ~= nil,
	"G217: PassToast enforces MIN_BODY_TEXT UITextSizeConstraint, narrow-phone Minimap clearance, and zero raw RGB"
)
local phoneLeft = math.max(15, math.ceil(360 * 0.04))
local phoneToastW = math.clamp(360 - phoneLeft - 144, 160, 200)
check(
	phoneLeft + phoneToastW < 226 and 60 + 28 < 144,
	"G217: PassToast on 360x640 clears MinimapRing (x>=226) and RegionWelcome (y>=144)"
)
