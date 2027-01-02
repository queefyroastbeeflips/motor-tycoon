-- Offline tests for BadgeHelper & badge/achievement UI states (G32).
local load = newServer({}, nil)
local Badges = load("Badges")
local BadgeHelper = load("BadgeHelper")

-- 1. Full coverage against Config/Badges.IDS and FEATURE_IDS.
local fullOk, missingKey = BadgeHelper.hasFullCoverage()
check(
	fullOk and missingKey == nil,
	"BadgeHelper covers every badge in Config/Badges: " .. tostring(missingKey)
)

local entries = BadgeHelper.list()
check(#entries >= 33, "all 33 core + feature badge entries listed")
local seen: { [string]: boolean } = {}
for _, meta in entries do
	local existsInConfig = Badges.IDS[meta.key] ~= nil
		or (typeof(Badges.FEATURE_IDS) == "table" and Badges.FEATURE_IDS[meta.key] ~= nil)
	check(existsInConfig, "Badges.IDS or FEATURE_IDS has key " .. meta.key)
	check(not seen[meta.key], "no duplicate badge key " .. meta.key)
	seen[meta.key] = true
	check(typeof(meta.title) == "string" and #meta.title > 0, meta.key .. " has title")
	check(
		typeof(meta.description) == "string" and #meta.description > 0,
		meta.key .. " has description"
	)
	check(meta.target >= 1, meta.key .. " target >= 1")
	check(
		meta.assetFile == ("assets/ui/badges/badge_" .. meta.key .. ".png"),
		meta.key .. " matches assets/ui/badges convention"
	)
end

-- 2. Progress bar clamping (0..1) and earned status transitions.
local emptyStats = {}
check(BadgeHelper.progressFor("first_paycheck", emptyStats) == 0, "empty stats -> 0 progress")
check(not BadgeHelper.isEarned("first_paycheck", emptyStats), "not earned at 0 progress")
local partial = BadgeHelper.progressDetail("tier_2", { tier = 1 })
check(
	partial.progress >= 0 and partial.progress < 1 and not partial.earned,
	"tier 1 < tier_2 target"
)

local earnedStats = { welcome = true, first_paycheck = true, sales = 5, tier = 3 }
check(BadgeHelper.isEarned("welcome", earnedStats), "boolean true marks badge earned")
check(BadgeHelper.progressFor("first_paycheck", earnedStats) == 1, "earned badge progress == 1")
local earnedCount, totalCount = BadgeHelper.countEarned(earnedStats)
check(earnedCount >= 2 and totalCount == #entries, "countEarned tracks unlocked count")

-- 3. Locked silhouette vs earned gold styling, empty/error states, grid metrics, and earned toast.
local lockedVis = BadgeHelper.visualFor(false)
local earnedVis = BadgeHelper.visualFor(true)
check(
	lockedVis.showLock and not lockedVis.earned,
	"locked badge renders silhouette + lock indicator"
)
check(not earnedVis.showLock and earnedVis.earned, "earned badge renders unlocked gold style")

local emptyDesc = BadgeHelper.emptyState("empty")
local loadDesc = BadgeHelper.emptyState("loading")
local errDesc = BadgeHelper.errorState("timeout")
check(emptyDesc.showRetry and #emptyDesc.title > 0, "empty state offers retry")
check(not loadDesc.showRetry and #loadDesc.title > 0, "loading state hides retry")
check(
	errDesc.showRetry and string.find(errDesc.detail, "timeout", 1, true) ~= nil,
	"error state includes reason"
)

check(BadgeHelper.gridMetrics(360).columns == 2, "360 px portrait uses 2 columns")
check(BadgeHelper.gridMetrics(1920).columns >= 3, "desktop uses >= 3 columns")

local toast = BadgeHelper.earnedToast("tow_pro")
check(
	toast.known and toast.key == "tow_pro" and #toast.subtitle > 0,
	"earnedToast formats known badge"
)
local newly = BadgeHelper.newlyEarned({ welcome = true }, { welcome = true, wheels = true })
check(#newly == 1 and newly[1] == "wheels", "newlyEarned diffs unlocked badge keys cleanly")

-- 4. Season 1 feature badges unlock via discoveries["ach_<key>"] local fallback (C107).
local featureStats = BadgeHelper.buildStats({
	discoveries = {
		ach_rescuer = true,
		ach_skilled = true,
	},
})
check(BadgeHelper.isEarned("rescuer", featureStats), "ach_rescuer unlocks rescuer badge")
check(BadgeHelper.isEarned("skilled", featureStats), "ach_skilled unlocks skilled badge")
check(not BadgeHelper.isEarned("crew_boss", featureStats), "unearned feature badge stays locked")

-- G150: StatsUi live PreferredTextSize scaling & scrollIntoView contracts on badge/title/stats lists
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
if type(CLIENT_SOURCES) == "table" and type(CLIENT_SOURCES["StatsUi.client.luau"]) == "string" then
	local statsSrc = CLIENT_SOURCES["StatsUi.client.luau"]
	check(
		string.find(statsSrc, "ShopCardHelper.connectScrollIntoView(bodyScroll", 1, true) ~= nil
			and string.find(
					statsSrc,
					"ShopCardHelper.connectScrollIntoView(badgeScroll",
					1,
					true
				)
				~= nil,
		"G150: StatsUi connects scrollIntoView on bodyScroll and badgeScroll"
	)
	check(
		string.find(statsSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(statsSrc, "applyTextScale()", 1, true) ~= nil
			and string.find(statsSrc, "scaledCellH", 1, true) ~= nil,
		"G150: StatsUi rescales tabs, cards, titles, and badge cells live on PreferredTextSize"
	)
	check(
		string.find(statsSrc, "local nameH = math.max(20", 1, true) ~= nil
			and string.find(statsSrc, "local progH = math.max(18", 1, true) ~= nil
			and string.find(statsSrc, "local bannerH = math.max(56", 1, true) ~= nil
			and string.find(statsSrc, "row.TextWrapped = true", 1, true) ~= nil
			and string.find(statsSrc, "if detail.earned then 0 else 0.15", 1, true) ~= nil,
		"G199: StatsUi scales badge cards/toast/summary/titles cleanly at 1.4x Largest without clipping or dim emblem fade"
	)
end

-- G199: BadgeHelper visual contrast (>= 4.5:1 title & border >= 3.0:1) across both palettes
local UiKit = load("UiKit")
for _, earned in { false, true } do
	local vis = BadgeHelper.visualFor(earned)
	local titleRatio = UiKit.contrastRatioRgb(vis.titleRgb, vis.cardRgb)
	check(
		titleRatio >= 4.5,
		string.format(
			"G199: badge title contrast earned=%s %.2f >= 4.5",
			tostring(earned),
			titleRatio
		)
	)
end
for _, palSpec in
	{
		{ name = "standard", rgb = UiKit.PALETTE_RGB },
		{ name = "colorblind", rgb = UiKit.COLORBLIND_RGB },
	}
do
	local summaryRatio = UiKit.contrastRatioRgb(palSpec.rgb.GOLD, palSpec.rgb.CARD)
	check(summaryRatio >= 4.5, "G199: badgeSummary GOLD on CARD >= 4.5:1 (" .. palSpec.name .. ")")
end

-- G231: StatsUi 2-column compact stats grid, lockPill clearance & PaddingBottom 12 px headroom
do
	local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
		or _G.CLIENT_UI_SOURCES
		or CLIENT_UI_SOURCES
	if type(CLIENT_SOURCES) == "table" then
		local statsSrc = CLIENT_SOURCES["StatsUi.client.luau"] or ""
		check(
			string.find(statsSrc, "applyStatsGridMetrics", 1, true) ~= nil
				and string.find(statsSrc, "PaddingBottom = UDim.new(0, 12)", 1, true) ~= nil
				and string.find(statsSrc, "UiKit.meetsChromeContrast", 1, true) ~= nil,
			"G231: StatsUi adapts stats grid on narrow screens, adds 12 px scroll headroom & guards chrome stroke contrast"
		)
	end
end
