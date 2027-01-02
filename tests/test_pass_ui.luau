-- C112: PassHelper rows and text from the real SeasonPass config.
local load = newServer({}, nil)
local P = load("SeasonPass")
local H = load("PassHelper")
local IconSheet = load("IconSheet")
local xp = P.xpToReach(6)
local rows = H.rows(P, xp, 2, false, "f1,f2")
check(#rows == P.MAX_LEVEL, "one row per level")
check(rows[1].free.state == "claimed" and rows[3].free.state == "ready", "claimed and ready")
check(rows[7].free.state == "locked", "unreached level locked")
check(rows[3].premium.state == "premium", "no pass shows needs pass")
check(H.rows(P, xp, 2, true, "")[3].premium.state == "ready", "owner can claim premium")
check(H.rows(P, xp, 2, true, "p3")[3].premium.state == "claimed", "premium claimed")
check(rows[1].free.coins == P.coinReward(1, 2) and rows[1].free.text:find("%$") ~= nil, "coin text")
check(rows[5].free.coins == 0, "milestone level has no coin bag")
check(
	IconSheet.keyForSeasonReward(1, false, rows[1].free.bolts, rows[1].free.coins) == "Coins",
	"row 1 free resolves Coins tile"
)
check(
	IconSheet.keyForSeasonReward(4, false, rows[4].free.bolts, rows[4].free.coins) == "Bolts",
	"row 4 free resolves Bolts tile"
)
check(
	IconSheet.keyForSeasonReward(4, true, rows[4].premium.bolts, rows[4].premium.coins) == "Bolts",
	"row 4 premium resolves Bolts tile"
)
check(
	IconSheet.keyForSeasonReward(5, false, rows[5].free.bolts, rows[5].free.coins) == "VintageBadge",
	"row 5 free keepsake resolves VintageBadge tile"
)
check(
	IconSheet.keyForSeasonReward(5, true, rows[5].premium.bolts, rows[5].premium.coins)
		== "SpectralChrome",
	"row 5 premium keepsake resolves SpectralChrome tile"
)
check(
	IconSheet.keyForSeasonReward(40, true, rows[40].premium.bolts, rows[40].premium.coins)
		== "Winch",
	"row 40 capstone keepsake resolves Winch tile"
)
check(
	not IconSheet.hasSeasonReward(2, true, rows[2].premium.bolts, rows[2].premium.coins),
	"row 2 empty premium cell has no reward badge"
)
check(
	H.progress(P, 0) == 0 and H.progress(P, P.xpToReach(P.MAX_LEVEL) + 99999) == 1,
	"progress ends"
)
local mid = H.progress(P, P.xpToReach(3) + 1)
check(mid > 0 and mid < 1, "progress mid level")
check(
	H.countdown(0, 90000) == "1d 1h left this week"
		and H.countdown(0, 3660) == "1h 1m left this week",
	"countdown text"
)
check(H.countdown(100, 50) == "0h 0m left this week", "countdown never negative")
check(next(H.claimed(nil)) == nil and H.claimed("f1,p2").p2 == true, "claim list parse")

-- C147: claim toast
check(
	H.claimToast(P, 1, nil, "f1")
		== "Claimed level 1: $"
			.. tostring(P.coinReward(1, 1)):gsub("(%d)(%d%d%d)$", "%1,%2")
			.. (P.boltReward(1, false) > 0 and " + " .. P.boltReward(1, false) .. " bolts" or ""),
	tostring(H.claimToast(P, 1, nil, "f1"))
)
check(
	H.claimToast(P, 1, "f1", "f1") == nil and H.claimToast(P, 1, nil, nil) == nil,
	"nothing new, no toast"
)
check(H.claimToast(P, 1, "f1", "f1,f2,p2") == "Claimed 2 rewards", "two new")
check(H.claimToast(P, 1, "", "f99,x1,p0") == nil, "junk keys ignored")

-- G71: static wiring assertions for PassUi visual parity & StatsUi Season 1 integration
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES

if type(CLIENT_SOURCES) == "table" then
	local passSrc = CLIENT_SOURCES["PassUi.client.luau"]
	check(type(passSrc) == "string", "PassUi.client.luau source available")
	if type(passSrc) == "string" then
		check(
			string.find(passSrc, "UiKit.PALETTE.RED", 1, true) ~= nil
				or string.find(passSrc, "pal.RED", 1, true) ~= nil
				or string.find(passSrc, "P.RED", 1, true) ~= nil,
			"PassUi styles close with UiKit palette RED"
		)
		check(
			string.find(passSrc, "UiKit.PALETTE.TRACK", 1, true) ~= nil
				or string.find(passSrc, "pal.TRACK", 1, true) ~= nil
				or string.find(passSrc, "P.TRACK", 1, true) ~= nil,
			"PassUi styles bar with UiKit palette TRACK"
		)
		check(string.find(passSrc, "wireFeedback", 1, true) ~= nil, "PassUi wires feedback")
		check(
			string.find(passSrc, "PanelScale", 1, true) ~= nil
				and string.find(passSrc, "Motion.isReduced", 1, true) ~= nil
				and string.find(passSrc, "Motion.tween", 1, true) ~= nil,
			"PassUi uses PanelScale + Motion.isReduced + Motion.tween reveal"
		)
		-- G92: PassUi IconSheet reward badge integration & consistent >= 14 px text sizing
		check(
			string.find(passSrc, "IconSheet", 1, true) ~= nil
				and string.find(passSrc, "IconSheet.hasSeasonReward", 1, true) ~= nil
				and string.find(passSrc, "IconSheet.keyForSeasonReward", 1, true) ~= nil
				and string.find(passSrc, "IconSheet.createIconBadge", 1, true) ~= nil,
			"PassUi renders SeasonPass reward tiles via IconSheet"
		)
		for numStr in string.gmatch(passSrc, "TextSize%s*=%s*(%d+)") do
			local size = tonumber(numStr)
			check(size ~= nil and size >= 14, "PassUi TextSize " .. numStr .. " >= 14 px")
		end
		for sizeStr in string.gmatch(passSrc, "label%(%s*%d+%s*,%s*%d+%s*,%s*(%d+)%s*,") do
			local size = tonumber(sizeStr)
			check(size ~= nil and size >= 14, "PassUi header label size " .. sizeStr .. " >= 14 px")
		end
	end

	local statsSrc = CLIENT_SOURCES["StatsUi.client.luau"]
	check(type(statsSrc) == "string", "StatsUi.client.luau source available")
	if type(statsSrc) == "string" then
		check(
			string.find(statsSrc, "LegacyStars", 1, true) ~= nil,
			"StatsUi reads LegacyStars attribute"
		)
		check(
			string.find(statsSrc, "SkillRank_", 1, true) ~= nil,
			"StatsUi reads SkillRank_ attributes"
		)
		check(string.find(statsSrc, "ToggleSkills", 1, true) ~= nil, "StatsUi fires ToggleSkills")
		check(string.find(statsSrc, "ToggleLegacy", 1, true) ~= nil, "StatsUi fires ToggleLegacy")
		check(
			string.find(statsSrc, "TITLES_EMPTY", 1, true) ~= nil,
			"StatsUi uses Strings.t('TITLES_EMPTY')"
		)
	end
end

-- G148: PassHelper NaN/corrupt recovery & claim state transitions
check(
	H.progress(P, 0 / 0) == 0 and H.progress(P, -50) == 0 and H.progress(P, math.huge) == 1,
	"PassHelper.progress guards NaN, negative, and huge XP safely"
)
check(
	H.countdown(0 / 0, 1000) == "0h 0m left this week"
		and H.countdown(100, 0 / 0) == "0h 0m left this week",
	"PassHelper.countdown recovers from NaN timestamps without nan text"
)
check(
	H.toastText(0 / 0) == nil
		and H.toastText(-10) == nil
		and H.toastText(math.huge) == nil
		and H.toastText(49.9) == "+49 pass XP",
	"PassHelper.toastText floors valid gains and ignores invalid values"
)
local passBefore = H.rows(P, P.xpToReach(3), 2, false, "f1,f2")
local passAfter = H.rows(P, P.xpToReach(3), 2, true, "f1,f2,p3")
check(
	passBefore[3].free.state == "ready"
		and passBefore[3].premium.state == "premium"
		and passAfter[3].premium.state == "claimed"
		and H.claimToast(P, 2, "f1,f2", "f1,f2,p3") ~= nil
		and H.claimToast(P, 2, "f1", "f1,f1") == nil,
	"PassHelper transitions ready/premium -> claimed cleanly without duplicate claim toasts"
)

-- G158: PassUi & SeasonPassUi PreferredTextSize scaling, D-pad wireFocusOrder & scrollIntoView
if type(CLIENT_SOURCES) == "table" then
	for _, scriptName in { "PassUi.client.luau", "SeasonPassUi.client.luau" } do
		local src = CLIENT_SOURCES[scriptName] or ""
		check(
			string.find(src, "ShopCardHelper.connectScrollIntoView(list", 1, true) ~= nil
				and string.find(src, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
				and string.find(src, "UiKit.wireFocusOrder(readyButtons", 1, true) ~= nil,
			"G158: "
				.. scriptName
				.. " wires scrollIntoView, PreferredTextSize, and 2-col D-pad focus"
		)
		check(
			string.find(src, "MIN_READABLE_TEXT", 1, true) == nil
				and string.find(src, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil
				and string.find(src, "UiKit.enforceMinBodyText", 1, true) ~= nil
				and string.find(src, 'GetPropertyChangedSignal("CurrentCamera")', 1, true)
					~= nil,
			"G174: "
				.. scriptName
				.. " enforces >= 14 px MIN_BODY_TEXT floor and binds CurrentCamera resize"
		)
	end
	local passUiSrc = CLIENT_SOURCES["PassUi.client.luau"] or ""
	check(
		string.find(passUiSrc, '"PASS_CLAIMED"', 1, true) ~= nil
			and string.find(passUiSrc, '"PASS_NEEDS_PASS"', 1, true) ~= nil
			and string.find(passUiSrc, 'Strings.t("PASS_TRACK_FREE")', 1, true) ~= nil
			and string.find(passUiSrc, 'Strings.t("PASS_TRACK_COSMETIC")', 1, true) ~= nil
			and string.find(passUiSrc, 'Strings.t("PASS_LEVEL")', 1, true) ~= nil,
		"G174: PassUi uses Strings.t localization keys instead of hardcoded status/track/level literals"
	)
	local spSrc = CLIENT_SOURCES["SeasonPassUi.client.luau"] or ""
	check(
		string.find(spSrc, 'Strings.fmt("SETTINGS_VALUE_PCT_FMT"', 1, true) ~= nil,
		"G174: SeasonPassUi formats completion percent via Strings.fmt"
	)
	for _, scriptName in { "PassUi.client.luau", "SeasonPassUi.client.luau" } do
		local src = CLIENT_SOURCES[scriptName] or ""
		check(
			string.find(src, 'backdrop.Name = "ModalBackdrop"', 1, true) ~= nil
				and string.find(src, "backdrop.Selectable = false", 1, true) ~= nil
				and string.find(src, "backdrop.Visible = frame.Visible", 1, true) ~= nil
				and string.find(src, "lastExternalFocus", 1, true) ~= nil
				and string.find(src, "GuiService.SelectedObject = restoreTarget", 1, true) ~= nil
				and string.find(src, "bodyPx * 4 + 16", 1, true) ~= nil
				and string.find(src, "listPad.PaddingBottom = UDim.new(0, 12)", 1, true) ~= nil,
			"G201: "
				.. scriptName
				.. " wires ModalBackdrop, focus restoration, and 1.4x scroll headroom"
		)
	end
end
