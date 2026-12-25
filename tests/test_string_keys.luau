-- Offline Strings key resolution test (G42): scans every src/client/*.luau file via ALL_CLIENT_SOURCES
-- and fails if any Strings.t("...") or Strings.fmt("...") key is missing from Strings.TEXT.
local load = newServer({}, nil)
local Strings = load("Strings")

local ALL_SOURCES = (getfenv and getfenv(1).ALL_CLIENT_SOURCES)
	or _G.ALL_CLIENT_SOURCES
	or ALL_CLIENT_SOURCES

check(typeof(ALL_SOURCES) == "table", "ALL_CLIENT_SOURCES injected by run_tests")

local fileCount = 0
local keyRefCount = 0
local missing: { string } = {}
local seenKeys: { [string]: boolean } = {}

local function scanCallKeys(source: string, filename: string, fnName: string)
	local pos = 1
	local pattern = "Strings%." .. fnName .. "%(%s*([\"'])([^\"']+)%1"
	while true do
		local s, e, _quote, key = string.find(source, pattern, pos)
		if not s or not e then
			break
		end
		keyRefCount += 1
		if key then
			seenKeys[key] = true
			local resolved = Strings.TEXT[key]
			if typeof(resolved) ~= "string" or #resolved == 0 then
				table.insert(missing, filename .. " -> Strings." .. fnName .. '("' .. key .. '")')
			end
		end
		pos = e + 1
	end
end

for filename, source in ALL_SOURCES do
	fileCount += 1
	scanCallKeys(source, filename, "t")
	scanCallKeys(source, filename, "fmt")
end

check(
	fileCount >= 20,
	"scanned all src/client/*.luau modules and scripts (" .. tostring(fileCount) .. ")"
)
check(
	ALL_SOURCES["Strings.luau"] ~= nil,
	"ALL_CLIENT_SOURCES includes non-.client module Strings.luau"
)
check(
	keyRefCount >= 20,
	"discovered static Strings.t/Strings.fmt call sites (" .. tostring(keyRefCount) .. ")"
)
check(
	#missing == 0,
	"all src/client Strings.t/Strings.fmt keys exist in Strings.TEXT: "
		.. table.concat(missing, "; ")
)

-- Verify every Strings.TEXT entry is a valid non-empty string and round-trips through Strings.t.
local textCount = 0
for key, value in Strings.TEXT do
	textCount += 1
	check(typeof(key) == "string" and #key > 0, "Strings.TEXT key non-empty")
	check(typeof(value) == "string" and #value > 0, "Strings.TEXT[" .. key .. "] non-empty string")
	check(Strings.t(key) == value, "Strings.t(" .. key .. ") resolves exact table entry")
end
check(textCount >= 30, "Strings.TEXT contains expected localization entries")

-- Verify Settings.DEFS labels resolve cleanly via Strings.settingLabel.
local Settings = load("Settings")
for _, def in Settings.DEFS do
	local label = Strings.settingLabel(def)
	check(
		typeof(label) == "string" and #label > 0,
		"Strings.settingLabel resolves " .. tostring(def.key)
	)
end

-- Verify Strings.fmt and Strings.t fallback behavior do not error.
check(
	Strings.t("__MISSING_SAMPLE_KEY__") == "__MISSING_SAMPLE_KEY__",
	"Strings.t returns key as safe fallback"
)
check(Strings.fmt("SETTINGS_VALUE_PCT_FMT", 75) == "75%", "Strings.fmt formats percent string")
check(
	Strings.fmt("CONVOY_REWARD_FMT", 50, "Badge") == "You 50% - Badge",
	"Strings.fmt formats convoy reward string"
)

-- Verify backwards-compatible core UI keys and canonical panel empty/error keys (G53).
check(Strings.t("LOADING") == "Loading...", "LOADING preserves backwards-compatible text")
check(Strings.t("RETRY") == "Retry", "RETRY preserves backwards-compatible text")
check(Strings.t("SHOP_CONFIRM") == "Confirm?", "SHOP_CONFIRM preserves backwards-compatible text")

for _, key in
	{
		"GARAGE_EMPTY",
		"GARAGE_LOAD_ERROR",
		"JOBS_EMPTY",
		"JOBS_LOAD_ERROR",
		"CONVOY_EMPTY",
		"CONVOY_LOAD_ERROR",
		"PASS_EMPTY",
		"PASS_LOAD_ERROR",
		"AUCTION_EMPTY",
		"AUCTION_LOAD_ERROR",
		"AUCTION_TIMEOUT_ERROR",
		"TRADE_EMPTY",
		"TRADE_LOAD_ERROR",
		"TRADE_INCOMPLETE",
		"PARTS_EMPTY",
		"PARTS_LOAD_ERROR",
		"SHOP_EMPTY",
		"SHOP_LOAD_ERROR",
		"CONTRACT_EMPTY",
		"CONTRACT_LOAD_ERROR",
		"DECOR_EMPTY",
		"DECOR_LOAD_ERROR",
		"PLOT_EMPTY",
		"PLOT_LOAD_ERROR",
		"STATS_EMPTY",
		"STATS_LOAD_ERROR",
		"ROLL_EMPTY",
		"ROLL_LOAD_ERROR",
		"ROLL_TIMEOUT",
	}
do
	local resolved = Strings.t(key)
	check(
		typeof(resolved) == "string" and #resolved > 0 and resolved ~= key and #resolved <= 80,
		"canonical empty/error key " .. key .. " resolves non-empty and <= 80 chars"
	)
end

-- Verify HUD & board localization keys added by G73 resolve non-empty in Strings.TEXT.
for _, key in
	{
		"EXPLORED_HUD_FMT",
		"DAILY_CHIP_FMT",
		"TRIAL_FINISH",
		"TRIAL_START_FMT",
		"GOALS_BUTTON",
		"GOALS_DAILY_HEADER_FMT",
		"GOALS_WEEKLY_HEADER",
	}
do
	local resolved = Strings.TEXT[key]
	check(
		typeof(resolved) == "string" and #resolved > 0,
		"G73 key " .. key .. " resolves non-empty in Strings.TEXT"
	)
	check(Strings.t(key) == resolved, "Strings.t(" .. key .. ") returns exact entry")
end

-- Verify Season 1 localization keys added by G83 resolve non-empty in Strings.TEXT.
for _, key in
	{
		"PASS_NEEDS_PASS",
		"PASS_TRACK_FREE",
		"PASS_TRACK_COSMETIC",
		"QUEST_TAG_ON",
		"QUEST_TAG_OFF",
		"QUEST_DONE_SUFFIX",
		"QUEST_REWARD_PREFIX",
	}
do
	local resolved = Strings.TEXT[key]
	check(
		typeof(resolved) == "string" and #resolved > 0,
		"G83 key " .. key .. " resolves non-empty in Strings.TEXT"
	)
	check(Strings.t(key) == resolved, "Strings.t(" .. key .. ") returns exact entry")
end

-- Verify G112 localization keys for JobsUi, RollUi, WinchUi, and Loading resolve cleanly.
for _, key in
	{
		"JOBS_BUTTON",
		"JOBS_TITLE",
		"JOBS_CLAIM_TIMEOUT",
		"JOBS_RESET_FMT",
		"ROLL_BUTTON",
		"ROLL_BTN_DEFAULT",
		"ROLL_BOLTS_FMT",
		"WINCH_HOOK_BTN",
		"WINCH_REEL_BTN",
		"WINCH_DROP_BTN",
		"LOADING_TIP_TAG",
		"LOADING_RESPAWN",
		-- G116: StatsUi & GarageInspect localization keys
		"STATS_BUTTON",
		"STATS_TITLE",
		"BADGES_TAB",
		"BADGES_TAB_COUNT_FMT",
		"BADGES_UNLOCKED_FMT",
		"STATS_CARD_EARNED",
		"STATS_CARD_LAP",
		"STATS_BEST_JUMP_FMT",
		"STATS_SEASON_MILESTONE_FMT",
		"STATS_SEASON_PROGRESS_FMT",
		"STATS_SKILL_MAX_FMT",
		"STATS_TITLE_WORN",
		"GARAGE_EMPTY_TITLE",
		"GARAGE_EMPTY_BODY",
		"GARAGE_ERROR_TITLE",
		"GARAGE_BED_FMT",
		"GARAGE_PAINT_CODEX_FMT",
		"GARAGE_PAINT_RUSH",
		"GARAGE_SKIN_PREVIEW_DEFAULT",
		-- G118: Yard & Codex localization keys
		"YARD_BUTTON",
		"YARD_TITLE",
		"YARD_PLACE_BTN",
		"YARD_ROTATE_BTN",
		"YARD_EMPTY",
		"YARD_PLACE_TOUCH",
		"YARD_PLACE_GAMEPAD",
		"YARD_PLACE_MOUSE",
		"YARD_OUTSIDE_HINT",
		"CODEX_BUTTON",
		"CODEX_TAB_ALL",
		"CODEX_TAP_FLAVOR",
		"CODEX_NOT_FOUND",
		"CODEX_NOT_FOUND_HINT_FMT",
		"CODEX_COMPLETE_PAID",
		"CODEX_MILESTONE_FMT",
		"CANCEL",
		-- G123: AuctionUi, TradeUi & ConvoyUi localization keys
		"AUCTION_FEE_HINT_FMT",
		"AUCTION_BUY_HINT",
		"AUCTION_MINE_HINT",
		"AUCTION_LOADING_LISTINGS",
		"AUCTION_PRICE_PLACEHOLDER",
		"AUCTION_SELL_BTN",
		"AUCTION_COLLECT_DUE_FMT",
		"AUCTION_COLLECT_NONE",
		"AUCTION_INVALID_DATA",
		"AUCTION_INCOMPLETE_DATA",
		"TRADE_TITLE",
		"TRADE_ERROR_TITLE",
		"TRADE_WITH_FMT",
		"TRADE_YOUR_OFFER",
		"TRADE_YOUR_OFFER_LOCKED",
		"TRADE_THEIR_OFFER_FMT",
		"TRADE_THEIR_OFFER_LOCKED_FMT",
		"TRADE_LOCK_OFFER",
		"TRADE_UNLOCK_OFFER",
		"TRADE_LOCK_FIRST",
		"TRADE_WAIT",
		"TRADE_REMOVE_BTN",
		"TRADE_OFFER_BTN",
		"TRADE_PARTNER_CHANGED",
		"TRADE_HINT_SELECT",
		"TRADE_INVITE_FMT",
		"CONVOY_DONE",
		"CONVOY_ORDER_TITLE",
		"CONVOY_COMPLETE_TITLE",
		"CONVOY_EXPIRED_TITLE",
		"CONVOY_BASE_FMT",
		"CONVOY_TEAM_BONUS_FMT",
		"CONVOY_TEAM_BONUS_CAP_FMT",
		"CONVOY_YOUR_SHARE_FMT",
		"CONVOY_NO_ITEMS",
		"CONVOY_NO_DELIVERIES",
		"CONVOY_TOTAL_PAYOUT_FMT",
		"CONVOY_BONUS_FMT",
		"CONVOY_BONUS_NONE",
		-- G125: WeeklyBoard units
		"WEEKLY_HAUL_UNIT",
		"WEEKLY_RESCUE_UNIT",
		-- G126: Headlights & Sprint HUD button keys
		"HEADLIGHTS_BTN",
		"HORN_BTN",
		"SPRINT_RUN",
		-- G128: Season 1 Pass / Quest / Legacy / Skills / Crew helper localization keys
		"PASS_BOLTS_FMT",
		"PASS_KEEPSAKE",
		"PASS_COUNTDOWN_DAYS_FMT",
		"PASS_COUNTDOWN_HOURS_FMT",
		"PASS_XP_GAIN_FMT",
		"PASS_CLAIMED_MANY_FMT",
		"PASS_CLAIMED_ONE_FMT",
		"QUEST_STEP_DONE_LABEL",
		"QUEST_TOAST_DONE_FMT",
		"QUEST_TOAST_STEP_FMT",
		"LEGACY_STARS_ZERO_FMT",
		"LEGACY_STARS_NEXT_FMT",
		"LEGACY_STARS_TOP_FMT",
		"LEGACY_NO_TEARDOWN",
		"LEGACY_BRIEFING_FMT",
		"LEGACY_RESULT_DONE_FMT",
		"LEGACY_RESULT_TIMEOUT_FMT",
		"SKILLS_PERK_STRIP_HOLD",
		"SKILLS_PERK_BED_CAPACITY",
		"SKILLS_PERK_MACHINE_SPEED",
		"SKILLS_PERK_OFFROAD_SPEED",
		"SKILLS_MAX_RANK",
		"SKILLS_TOP_MAX_FMT",
		"SKILLS_TOP_NEXT_FMT",
		"SKILLS_RANK_UP_FMT",
		"CREW_WAIT_DUE_FMT",
		"CREW_WAIT_IN_FMT",
		"CREW_NEED_TIER3",
		"CREW_TIER_FULL",
		"CREW_NEED_CASH_FMT",
		"CREW_LOCKED_BTN",
		"CREW_HIRE_FMT",
		"CREW_SUMMARY_FMT",
		"CREW_WAGES_FMT",
		"CREW_STORED_FMT",
		"CREW_PAID_SINGULAR_FMT",
		"CREW_PAID_PLURAL_FMT",
		-- G130: DecorUi & ModerationUiHelper localization keys
		"DECOR_CLEAR_SPOT",
		"DECOR_PLACED_BTN",
		"DECOR_PLACE_BTN",
		"DECOR_TIER_FMT",
		"DECOR_BUY_FMT",
		"PLAYER_FALLBACK",
		-- G134: Prompt & world BillboardGui shared strings
		"CARGO_PICKUP_BED",
		"PLOT_YARD_SUFFIX",
		-- G141: Auction, Trade & Convoy completeness keys
		"TRADE_CONFIRM_BTN",
		"TRADE_INVALID_DATA",
		"TRADE_LOCK_TIMEOUT",
		"AUCTION_LOAD_ERROR_TITLE",
		"AUCTION_NOTHING_TO_COLLECT",
		"CONVOY_COL_CONTRIBUTOR",
		"CONVOY_LEFT_EARLY_TAG",
		"CONVOY_TIME_DRIVERS_FMT",
		"CONVOY_LOADED_FOOTER_FMT",
	}
do
	local resolved = Strings.TEXT[key]
	check(
		typeof(resolved) == "string" and #resolved > 0,
		"G112 key " .. key .. " resolves non-empty in Strings.TEXT"
	)
	check(Strings.t(key) == resolved, "Strings.t(" .. key .. ") returns exact entry")
end
