-- C110: SkillsHelper rows from the real SkillRanks config.
local load = newServer({}, nil)
local S = load("SkillRanks")
local H = load("SkillsHelper")
local rows = H.rows(S, { salvage = 300, hauling = 0, processing = -5, exploring = 80 })
check(#rows == 4, "four skills")
check(rows[1].rank == 2 and rows[1].title == "Salvager II", "salvage rank from count")
check(rows[1].nextText == "300 / 1,000", "next text")
check(rows[2].rank == 0 and rows[2].progress == 0, "empty skill")
check(rows[3].count == 0, "negative count reads as 0")
check(rows[4].maxed and rows[4].nextText == "Max rank" and rows[4].progress == 1, "max rank")
check(rows[4].perkText == "+2.5% faster off-road", rows[4].perkText)
check(#H.rows(S, {}) == 4, "missing counts are fine")

-- C146: top skill line
local t1 = H.rows(S, { salvage = 300, hauling = 0, processing = 10, exploring = 10 })
check(H.topLine(S, t1) == "Top skill: Salvager II - 700 more for Salvager III", H.topLine(S, t1))
check(H.topLine(S, H.rows(S, {})) == "", "no counts, no line")
check(
	H.topLine(S, H.rows(S, { exploring = 80, salvage = 300 })):find("max rank") ~= nil,
	"max rank state"
)

-- C149: rank-up toast text
check(
	H.rankUpText(S, "salvage", 1, 2) == "Rank up: " .. S.title(S.get("salvage"), 2),
	tostring(H.rankUpText(S, "salvage", 1, 2))
)
check(H.rankUpText(S, "salvage", nil, 2) == nil, "join value ignored")
check(
	H.rankUpText(S, "salvage", 2, 2) == nil and H.rankUpText(S, "salvage", 3, 2) == nil,
	"no change or drop"
)
check(H.rankUpText(S, "nope", 1, 2) == nil, "unknown skill")

-- G101: Static UI contract assertions for SkillsUi.client.luau (mobile 360x640, live palette, reduced motion, gamepad trap)
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES

if type(CLIENT_SOURCES) == "table" then
	local src = CLIENT_SOURCES["SkillsUi.client.luau"]
	check(src ~= nil, "SkillsUi.client.luau source present")
	if src then
		check(
			string.sub(src, 1, 10) == "--!strict\n" or string.sub(src, 1, 11) == "--!strict\r\n",
			"SkillsUi preserves --!strict"
		)
		check(
			string.find(src, 'Strings.t("SKILLS_TITLE")', 1, true) ~= nil
				and string.find(src, 'Strings.t("SKILLS_LOCKED")', 1, true) ~= nil
				and string.find(src, 'Strings.t("CLOSE")', 1, true) ~= nil,
			"SkillsUi preserves G83 Strings keys"
		)
		check(
			string.find(src, "UiKit.fit(frame, 420, 330)", 1, true) ~= nil
				and string.find(src, "UiKit.enforce(gui)", 1, true) ~= nil,
			"SkillsUi wires UiKit.fit and UiKit.enforce"
		)
		check(
			string.find(src, "close.Size = UDim2.fromOffset(44, 44)", 1, true) ~= nil,
			"SkillsUi close button meets >= 44x44 px touch target"
		)
		check(
			string.find(src, "title.Size = UDim2.new(1, -72, 0, 44)", 1, true) ~= nil
				and string.find(src, "title.TextWrapped = true", 1, true) ~= nil
				and string.find(src, "UITextSizeConstraint", 1, true) ~= nil
				and string.find(src, "AutomaticSize = Enum.AutomaticSize.Y", 1, true) ~= nil,
			"SkillsUi clears close button and wraps/auto-sizes long copy on 360x640"
		)
		for numStr in string.gmatch(src, "%.TextSize%s*=%s*(%d+)") do
			local n = tonumber(numStr)
			check(n ~= nil and n >= 14, "SkillsUi .TextSize " .. numStr .. " >= 14")
		end
		for numStr in string.gmatch(src, "MinTextSize%s*=%s*(%d+)") do
			local n = tonumber(numStr)
			check(n ~= nil and n >= 14, "SkillsUi MinTextSize " .. numStr .. " >= 14")
		end
		check(
			string.find(src, "local P = UiKit.PALETTE", 1, true) == nil
				and string.find(src, "local function applyPalette()", 1, true) ~= nil
				and string.find(src, "UiKit.onPaletteChanged", 1, true) ~= nil
				and string.find(src, "local pal = UiKit.PALETTE", 1, true) ~= nil,
			"SkillsUi uses live applyPalette + UiKit.onPaletteChanged without static P cache"
		)
		for _, tok in
			{ "pal.INK", "pal.CARD", "pal.ROW", "pal.TRACK", "pal.GOLD", "pal.RED", "pal.TEXT" }
		do
			check(string.find(src, tok, 1, true) ~= nil, "SkillsUi reads dynamic token " .. tok)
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
			"SkillsUi honors Motion.isReduced and cancels in-flight scale tweens cleanly"
		)
		check(
			string.find(src, 'backdrop.Name = "ModalBackdrop"', 1, true) ~= nil
				and string.find(src, "backdrop.Active = true", 1, true) ~= nil
				and string.find(src, "backdrop.Selectable = false", 1, true) ~= nil
				and string.find(src, "backdrop.ZIndex = 4", 1, true) ~= nil
				and string.find(src, "frame.ZIndex = 5", 1, true) ~= nil
				and string.find(src, "backdrop.Visible = frame.Visible", 1, true) ~= nil,
			"SkillsUi mounts non-selectable ModalBackdrop synced to frame.Visible"
		)
		check(
			string.find(src, "list.Selectable = false", 1, true) ~= nil
				and string.find(src, "UiKit.closeOnB(frame)", 1, true) ~= nil
				and string.find(src, "UiKit.focusOnOpen(frame", 1, true) ~= nil
				and string.find(src, "close.NextSelectionUp = close", 1, true) ~= nil
				and string.find(src, "close.NextSelectionDown = close", 1, true) ~= nil
				and string.find(src, "close.NextSelectionLeft = close", 1, true) ~= nil
				and string.find(src, "close.NextSelectionRight = close", 1, true) ~= nil,
			"SkillsUi disables ScrollingFrame focus trap and traps D-pad focus inside modal"
		)
	end
end

-- G148: SkillsHelper NaN/corrupt recovery and multi-rank transition checks
check(
	H.rows(S, { salvage = 0 / 0, hauling = "bad" :: any })[1].count == 0
		and H.rows(S, { salvage = 0 / 0, hauling = "bad" :: any })[2].count == 0,
	"SkillsHelper rows recover NaN and non-number counts to 0"
)
check(
	H.rankUpText(S, "salvage", 0 / 0, 2) == nil
		and H.rankUpText(S, "salvage", 1, 0 / 0) == nil
		and H.rankUpText(S, "salvage", 1, math.huge) == nil,
	"SkillsHelper.rankUpText ignores NaN and inf without error"
)
local tiedRows = H.rows(S, { salvage = 10, hauling = 10 })
check(
	H.topLine(S, tiedRows) == H.topLine(S, { tiedRows[1] }),
	"SkillsHelper.topLine deterministically picks first tied skill"
)

-- G158: SkillsUi PreferredTextSize scaling & scrollIntoView wiring
if type(CLIENT_SOURCES) == "table" then
	local skillsSrc = CLIENT_SOURCES["SkillsUi.client.luau"] or ""
	check(
		string.find(skillsSrc, "ShopCardHelper.connectScrollIntoView(list", 1, true) ~= nil
			and string.find(skillsSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(skillsSrc, "UiKit.fontSize(", 1, true) ~= nil,
		"G158: SkillsUi connects scrollIntoView and live PreferredTextSize scaling"
	)
	check(
		string.find(skillsSrc, "lastExternalFocus", 1, true) ~= nil
			and string.find(skillsSrc, "GuiService.SelectedObject = restoreTarget", 1, true) ~= nil
			and string.find(skillsSrc, "listPad.PaddingBottom = UDim.new(0, 12)", 1, true) ~= nil
			and string.find(skillsSrc, 'GetPropertyChangedSignal("CurrentCamera")', 1, true)
				~= nil,
		"G201: SkillsUi restores external focus on close and binds ViewportSize + bottom scroll headroom"
	)
end
