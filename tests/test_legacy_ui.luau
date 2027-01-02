-- C114: LegacyHelper text from the real Legacy and LegendContract config.
local load = newServer({}, nil)
local Legacy = load("Legacy")
local LC = load("LegendContract")
local H = load("LegacyHelper")
check(
	string.find(H.starsLine(Legacy, 0), "first star", 1, true) ~= nil,
	"zero stars shows how to earn one"
)
check(
	string.find(H.starsLine(Legacy, 7), "next milestone 10", 1, true) ~= nil,
	"next milestone after 7 is 10"
)
check(string.find(H.starsLine(Legacy, 60), "top milestone", 1, true) ~= nil, "past last milestone")
check(string.find(H.starsLine(Legacy, "x"), "0", 1, true) ~= nil, "bad input reads as zero")
check(
	string.find(H.briefing(LC, false, 0, 0, 0), "No Ironworks Teardown", 1, true) ~= nil,
	"closed briefing"
)
local b = H.briefing(LC, true, 12, 1000 + 125, 1000)
check(string.find(b, "12 / 60", 1, true) ~= nil and string.find(b, "2 min 05 s", 1, true) ~= nil, b)
check(
	string.find(H.briefing(LC, true, 999, 0, 50), "60 / 60", 1, true) ~= nil,
	"steps clamped, time not negative"
)
check(H.result("1|8|1200") == "Teardown finished: your steps 8, paid $1200", H.result("1|8|1200"))
check(string.find(H.result("0|3|50"), "timed out", 1, true) ~= nil, "timed out wording")
check(H.result(nil) == "" and H.result("junk") == "", "bad result is empty")

-- G80: LegacyStars badge formatting for nameplates, yard signs, and leaderboards
check(
	H.starBadge(0) == "" and H.starBadge(nil) == "" and H.starBadge(-2) == "",
	"zero/bad stars omit badge"
)
check(H.starBadge(4.9) == "[\u{2605}4]", "positive stars format compact star badge")
check(H.formatNameplate("Parker", 0) == "Parker", "0-star nameplate keeps base display name")
check(
	H.formatNameplate("Parker", 3) == "Parker [\u{2605}3]",
	"3-star nameplate appends LegacyStars badge"
)
check(H.formatYardSign("Parker's Yard", 0) == "Parker's Yard", "0-star yard sign keeps base text")
check(
	H.formatYardSign("Parker's Yard", 5) == "Parker's Yard [\u{2605}5]",
	"5-star yard sign appends LegacyStars badge"
)

-- G101: Static UI contract assertions for LegacyUi.client.luau (mobile 360x640, live palette, reduced motion, gamepad trap)
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES

if type(CLIENT_SOURCES) == "table" then
	local src = CLIENT_SOURCES["LegacyUi.client.luau"]
	check(src ~= nil, "LegacyUi.client.luau source present")
	if src then
		check(
			string.sub(src, 1, 10) == "--!strict\n" or string.sub(src, 1, 11) == "--!strict\r\n",
			"LegacyUi preserves --!strict"
		)
		check(
			string.find(src, 'Strings.t("LEGACY_TITLE")', 1, true) ~= nil
				and string.find(src, 'Strings.t("CLOSE")', 1, true) ~= nil,
			"LegacyUi preserves G83 Strings keys"
		)
		check(
			string.find(src, "UiKit.fit(frame, 420, 280)", 1, true) ~= nil
				and string.find(src, "UiKit.enforce(gui)", 1, true) ~= nil,
			"LegacyUi wires UiKit.fit and UiKit.enforce"
		)
		check(
			string.find(src, "close.Size = UDim2.fromOffset(44, 44)", 1, true) ~= nil,
			"LegacyUi close button meets >= 44x44 px touch target"
		)
		check(
			string.find(src, "title.Size = UDim2.new(1, -72, 0, 44)", 1, true) ~= nil
				and string.find(src, "title.TextWrapped = true", 1, true) ~= nil
				and string.find(src, "UITextSizeConstraint", 1, true) ~= nil
				and string.find(src, "AutomaticSize = Enum.AutomaticSize.Y", 1, true) ~= nil,
			"LegacyUi clears close button and wraps/auto-sizes long copy on 360x640"
		)
		for numStr in string.gmatch(src, "%.TextSize%s*=%s*(%d+)") do
			local n = tonumber(numStr)
			check(n ~= nil and n >= 14, "LegacyUi .TextSize " .. numStr .. " >= 14")
		end
		for numStr in string.gmatch(src, "text%(%s*[^,]+,%s*(%d+)%s*,") do
			local n = tonumber(numStr)
			check(n ~= nil and n >= 14, "LegacyUi text(..., " .. numStr .. ") >= 14")
		end
		for numStr in string.gmatch(src, "MinTextSize%s*=%s*(%d+)") do
			local n = tonumber(numStr)
			check(n ~= nil and n >= 14, "LegacyUi MinTextSize " .. numStr .. " >= 14")
		end
		check(
			string.find(src, "local P = UiKit.PALETTE", 1, true) == nil
				and string.find(src, "local function applyPalette()", 1, true) ~= nil
				and string.find(src, "UiKit.onPaletteChanged", 1, true) ~= nil
				and string.find(src, "local pal = UiKit.PALETTE", 1, true) ~= nil,
			"LegacyUi uses live applyPalette + UiKit.onPaletteChanged without static P cache"
		)
		for _, tok in
			{ "pal.INK", "pal.CARD", "pal.ROW", "pal.GOLD", "pal.RED", "pal.TEXT", "pal.MUTED" }
		do
			check(string.find(src, tok, 1, true) ~= nil, "LegacyUi reads dynamic token " .. tok)
		end
		check(
			string.find(src, "Motion.isReduced(player)", 1, true) ~= nil
				and string.find(src, "cancelScaleTween", 1, true) ~= nil
				and string.find(src, "activeScaleTween:Cancel()", 1, true) ~= nil
				and string.find(
						src,
						'GetAttributeChangedSignal("Setting_reducedMotion")',
						1,
						true
					)
					~= nil,
			"LegacyUi honors Motion.isReduced and cancels in-flight scale tweens cleanly"
		)
		check(
			string.find(src, 'backdrop.Name = "ModalBackdrop"', 1, true) ~= nil
				and string.find(src, "backdrop.Active = true", 1, true) ~= nil
				and string.find(src, "backdrop.Selectable = false", 1, true) ~= nil
				and string.find(src, "backdrop.ZIndex = 4", 1, true) ~= nil
				and string.find(src, "frame.ZIndex = 5", 1, true) ~= nil
				and string.find(src, "backdrop.Visible = frame.Visible", 1, true) ~= nil,
			"LegacyUi mounts non-selectable ModalBackdrop synced to frame.Visible"
		)
		check(
			string.find(src, "bodyScroll.Selectable = false", 1, true) ~= nil
				and string.find(src, "UiKit.closeOnB(frame)", 1, true) ~= nil
				and string.find(src, "UiKit.focusOnOpen(frame", 1, true) ~= nil
				and string.find(src, "close.NextSelectionUp = close", 1, true) ~= nil
				and string.find(src, "close.NextSelectionDown = close", 1, true) ~= nil
				and string.find(src, "close.NextSelectionLeft = close", 1, true) ~= nil
				and string.find(src, "close.NextSelectionRight = close", 1, true) ~= nil,
			"LegacyUi disables ScrollingFrame focus trap and traps D-pad focus inside modal"
		)
	end
end

-- G148: LegacyHelper NaN/corrupt input recovery & contract state transitions
local nanBriefing = H.briefing(LC, true, 0 / 0, 0 / 0, 0 / 0)
check(
	string.find(nanBriefing, "nan", 1, true) == nil
		and string.find(nanBriefing, "0 / 60", 1, true) ~= nil,
	"LegacyHelper.briefing recovers NaN steps/time safely"
)
check(
	H.starsLine(Legacy, 0 / 0) == H.starsLine(Legacy, 0)
		and H.starsLine(Legacy, -5) == H.starsLine(Legacy, 0),
	"LegacyHelper.starsLine treats NaN and negative stars as 0"
)
check(
	H.result("2|8|1200") == "" and H.result("1|8|") == "" and H.result("") == "",
	"LegacyHelper.result rejects malformed status strings cleanly"
)
check(
	H.starBadge(0 / 0) == ""
		and H.formatNameplate("Parker", 0 / 0) == "Parker"
		and H.formatYardSign("Yard", -1) == "Yard",
	"LegacyHelper badge helpers handle NaN and negative stars safely"
)

-- G158: LegacyUi PreferredTextSize scaling & bodyScroll scrollIntoView wiring
if type(CLIENT_SOURCES) == "table" then
	local legacySrc = CLIENT_SOURCES["LegacyUi.client.luau"] or ""
	check(
		string.find(legacySrc, "ShopCardHelper.connectScrollIntoView(bodyScroll", 1, true) ~= nil
			and string.find(legacySrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(legacySrc, "UiKit.fontSize(", 1, true) ~= nil,
		"G158: LegacyUi connects scrollIntoView on bodyScroll and live PreferredTextSize scaling"
	)
	check(
		string.find(legacySrc, "lastExternalFocus", 1, true) ~= nil
			and string.find(legacySrc, "GuiService.SelectedObject = restoreTarget", 1, true) ~= nil
			and string.find(legacySrc, "bodyPad.PaddingBottom = UDim.new(0, 12)", 1, true) ~= nil
			and string.find(legacySrc, 'GetPropertyChangedSignal("CurrentCamera")', 1, true)
				~= nil,
		"G201: LegacyUi restores external focus on close and binds ViewportSize + bottom scroll headroom"
	)
end
