-- Offline tests for centralised localisation Strings module (G15, G35).
local load = newServer({}, nil)
local Strings = load("Strings")
local Settings = load("Settings")

local SENTENCE_KEYS: { [string]: boolean } = {
	PLOT_DESC = true,
	PLOT_EMPTY = true,
	PLOT_LOAD_ERROR = true,
	SHOP_EMPTY = true,
	SHOP_LOAD_ERROR = true,
	PARTS_EMPTY = true,
	PARTS_LOAD_ERROR = true,
	GARAGE_EMPTY = true,
	GARAGE_LOAD_ERROR = true,
	GARAGE_RENAME_NOTE_ACTIVE = true,
	GARAGE_RENAME_NOTE_IDLE = true,
	STATS_LOAD_ERROR = true,
	STATS_EMPTY = true,
	BADGES_EMPTY = true,
	BADGES_LOAD_ERROR = true,
	TITLES_EMPTY = true,
	JOBS_EMPTY = true,
	JOBS_LOAD_ERROR = true,
	JOBS_CLAIM_TIMEOUT = true,
	JOBS_INVALID_DATA = true,
	JOBS_MISSING_LIST = true,
	ROLL_LOAD_ERROR = true,
	ROLL_TIMEOUT = true,
	ROLL_EMPTY = true,
	ROLL_INVALID_DATA = true,
	ROLL_MISSING_ODDS = true,
	AUCTION_EMPTY = true,
	AUCTION_LOAD_ERROR = true,
	AUCTION_TIMEOUT_ERROR = true,
	AUCTION_FEE_HINT_FMT = true,
	AUCTION_BUY_HINT = true,
	AUCTION_MINE_HINT = true,
	AUCTION_INVALID_DATA = true,
	AUCTION_INCOMPLETE_DATA = true,
	TRADE_EMPTY = true,
	TRADE_INCOMPLETE = true,
	TRADE_LOAD_ERROR = true,
	TRADE_PARTNER_CHANGED = true,
	TRADE_HINT_SELECT = true,
	TRADE_INVITE_FMT = true,
	DECOR_LOAD_ERROR = true,
	ROUTES_SUB = true,
	ROUTES_EMPTY = true,
	ROUTES_LOAD_ERROR = true,
	CONVOY_EMPTY = true,
	CONVOY_LOAD_ERROR = true,
	CONVOY_NO_ITEMS = true,
	CONVOY_NO_DELIVERIES = true,
	PASS_EMPTY = true,
	PASS_LOAD_ERROR = true,
	CONTRACT_EMPTY = true,
	CONTRACT_LOAD_ERROR = true,
	STARTER_TAGLINE = true,
	SETTINGS_CODE_EMPTY = true,
	SETTINGS_CODE_TOO_LONG = true,
	SETTINGS_CODE_SENT = true,
	SETTINGS_RESET_DONE = true,
	YARD_EMPTY = true,
	CODEX_TAP_FLAVOR = true,
	CODEX_NOT_FOUND = true,
	LEGACY_NO_TEARDOWN = true,
	LEGACY_BRIEFING_FMT = true,
	CREW_NEED_TIER3 = true,
	CREW_TIER_FULL = true,
	CREW_NEED_CASH_FMT = true,
	-- G141 sentence keys
	TRADE_END_HINT = true,
	AUCTION_PRICE_NAN_ERR = true,
	AUCTION_PRICE_MIN_FMT = true,
	AUCTION_PRICE_MAX_FMT = true,
	AUCTION_BUY_HINT_FMT = true,
	AUCTION_SELL_HINT_FMT = true,
	AUCTION_CANCEL_HINT_FMT = true,
	ERROR_FALLBACK = true,
	TRADE_EMPTY_YOURS_DETAIL = true,
	TRADE_EMPTY_THEIRS_DETAIL = true,
	TRADE_EMPTY_KIND_DETAIL = true,
	AUCTION_EMPTY_BUY_DETAIL = true,
	AUCTION_EMPTY_SELL_DETAIL = true,
	AUCTION_EMPTY_MINE_DETAIL = true,
	AUCTION_FETCHING = true,
	AUCTION_NOTHING_TO_COLLECT = true,
	TRADE_SESSION_LOAD_FAIL = true,
	TRADE_WAIT_SESSION = true,
	TRADE_WAIT_PARTNER_DATA = true,
	TRADE_FETCHING_ITEMS = true,
	TRADE_LOCK_TIMEOUT = true,
	TRADE_CONFIRM_TIMEOUT = true,
	TRADE_INVALID_DATA = true,
}

local ELLIPSIS_OR_SPECIAL_END: { [string]: boolean } = {
	LOADING = true,
	LOADING_STATUS = true,
	GARAGE_RENAME_PLACEHOLDER = true,
	STATS_LOADING_LIST = true,
	ROLL_WAIT = true,
	ROLL_BOLTS_NONE = true,
	CELEBRATE_DEFAULT_TITLE = true,
	SHOP_CONFIRM = true,
	AUCTION_LOADING_LISTINGS = true,
	TRADE_WAIT = true,
	CONVOY_COMPLETE_TITLE = true,
	-- G141 ellipsis / question keys
	TRADE_COMPLETING = true,
	TRADE_FINALIZING = true,
	TRADE_END_CONFIRM = true,
	AUCTION_SENDING = true,
	TRADE_UPDATING_LOCK = true,
	TRADE_CONFIRMING = true,
}

-- 1. Zero empty strings, clean spacing, and punctuation consistency across Strings.TEXT.
for key, value in Strings.TEXT do
	check(typeof(value) == "string" and #value > 0, "Strings.TEXT[" .. key .. "] non-empty")
	local trimmed = string.match(value, "^%s*(.-)%s*$") or ""
	check(#trimmed > 0, "Strings.TEXT[" .. key .. "] non-whitespace")
	check(Strings.t(key) == value, "Strings.t(" .. key .. ") returns exact value")

	check(string.find(value, "[\t\r\n]") == nil, key .. " has no tabs or newlines")
	check(string.sub(value, 1, 1) ~= " ", key .. " has no leading space")
	if key == "CONVOY_PREFIX" then
		check(string.sub(value, -2) ~= "  ", "CONVOY_PREFIX has no duplicate trailing spaces")
	else
		check(string.sub(value, -1) ~= " ", key .. " has no trailing space")
	end

	check(string.find(value, "  ", 1, true) == nil, key .. " has no duplicate spaces")
	check(string.find(value, " [%.,!%?;:]") == nil, key .. " has no stray space before punctuation")
	local withoutEllipsis = string.gsub(value, "%.%.%.", "")
	check(string.find(withoutEllipsis, "..", 1, true) == nil, key .. " has no doubled periods")
	for _, badSeq in { ",,", ";;", "::", "!!", "??", "--" } do
		check(string.find(value, badSeq, 1, true) == nil, key .. " has no doubled " .. badSeq)
	end

	if string.sub(key, -4) == "_FMT" then
		check(string.find(value, "%", 1, true) ~= nil, key .. " contains format specifier")
	end

	if SENTENCE_KEYS[key] then
		check(string.match(value, "^[A-Z]") ~= nil, key .. " starts with capital letter")
		check(string.sub(value, -1) == ".", key .. " ends with full stop")
	elseif not ELLIPSIS_OR_SPECIAL_END[key] then
		check(
			string.match(value, "[%.,;:!?]$") == nil,
			key .. " label/action has no stray trailing punctuation"
		)
	end
end

-- 2. Fallback & formatting helpers.
check(
	Strings.t("MISSING_DEMO_KEY") == "MISSING_DEMO_KEY",
	"unknown key falls back safely to key name"
)
check(Strings.fmt("PARTS_BUY_FMT", "$600") == "Buy $600", "Strings.fmt formats buy label")
check(Strings.fmt("SHOP_OWNED_COUNT_FMT", 3) == "Owned: 3", "Strings.fmt formats owned count")
check(Strings.fmt("SETTINGS_VALUE_PCT_FMT", 80) == "80%", "Strings.fmt formats slider percentage")
check(
	Strings.fmt("SETTINGS_VALUE_MULT_FMT", 1.5) == "1.5x",
	"Strings.fmt formats slider multiplier"
)

-- 3. Every Config/Settings.DEFS key has a clean localized label via Strings.
check(typeof(Strings.settingLabel) == "function", "Strings.settingLabel exported")
for _, def in Settings.DEFS do
	local fromDef = Strings.settingLabel(def)
	local fromKeyFallback = Strings.settingLabel(def.key, def.label)
	local fromKeyOnly = Strings.settingLabel(def.key)
	check(typeof(fromDef) == "string" and #fromDef > 0, def.key .. " settingLabel non-empty")
	check(
		fromDef == fromKeyFallback and fromKeyFallback == fromKeyOnly,
		def.key .. " resolves from Strings.TEXT (not raw fallback)"
	)
	check(fromKeyOnly ~= def.key, def.key .. " does not fall back to raw key")
	check(
		string.match(fromDef, "[%.,;:!?]$") == nil,
		def.key .. " setting label has no stray trailing punctuation"
	)
end

-- 4. Client-local Colorblind palette label & SettingsUi strings.
check(
	Strings.t("SETTING_COLORBLIND") == "Colorblind palette",
	"SETTING_COLORBLIND matches expected text"
)
check(
	Strings.settingLabel("colorblindSafe") == "Colorblind palette"
		and Strings.settingLabel("Client_ColorblindSafe") == "Colorblind palette",
	"Strings.settingLabel resolves colorblind toggle keys"
)
check(
	Strings.settingLabel("unknownSettingKey", "Fallback label") == "Fallback label",
	"Strings.settingLabel uses provided fallback for unknown keys"
)
check(
	Strings.settingLabel("unknownSettingKey") == "unknownSettingKey",
	"Strings.settingLabel falls back to key when no fallback provided"
)

for _, key in
	{
		"SETTINGS_BUTTON",
		"SETTINGS_TITLE",
		"SETTINGS_SECTION_GAME",
		"SETTINGS_SECTION_CODES",
		"SETTINGS_CODE_PLACEHOLDER",
		"SETTINGS_REDEEM",
		"SETTINGS_STEP_INC",
		"SETTINGS_STEP_DEC",
		"SETTINGS_VALUE_PCT_FMT",
		"SETTINGS_VALUE_MULT_FMT",
		"SETTINGS_CODE_EMPTY",
		"SETTINGS_CODE_TOO_LONG",
		"SETTINGS_CODE_SENT",
		"SETTINGS_RESET_DONE",
		"SETTING_COLORBLIND",
		"ON",
		"OFF",
		"RESET",
		"CLOSE",
	}
do
	check(Strings.t(key) ~= key and #Strings.t(key) > 0, "SettingsUi key " .. key .. " defined")
end

-- 5. Loading tips checks.
local tips = Strings.loadingTips()
check(#tips >= 10, "loading tips non-empty")
for i, tip in tips do
	check(typeof(tip) == "string" and #tip > 0, "tip " .. i .. " non-empty")
	check(string.find(tip, "  ", 1, true) == nil, "tip " .. i .. " has no duplicate spaces")
	check(string.match(tip, "^[A-Z]") ~= nil, "tip " .. i .. " starts with capital letter")
	check(string.sub(tip, -1) == ".", "tip " .. i .. " ends with full stop")
end

-- 6. Panel empty & error state wording checks across all panels (G53).
local PANEL_EMPTY_AND_ERROR_KEYS: { string } = {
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
	"BADGES_EMPTY",
	"BADGES_LOAD_ERROR",
	"TITLES_EMPTY",
	"ROLL_EMPTY",
	"ROLL_LOAD_ERROR",
	"ROLL_TIMEOUT",
	"ROUTES_EMPTY",
	"ROUTES_LOAD_ERROR",
	"SETTINGS_CODE_EMPTY",
	"SETTINGS_CODE_TOO_LONG",
}

for _, key in PANEL_EMPTY_AND_ERROR_KEYS do
	local value = Strings.TEXT[key]
	check(
		typeof(value) == "string" and #value > 0 and Strings.t(key) == value,
		key .. " resolves non-empty via Strings.t"
	)
	check(#value <= 80, key .. " stays <= 80 characters (" .. tostring(#value) .. ")")
	check(string.find(value, "  ", 1, true) == nil, key .. " has clean spacing")
	check(string.find(value, " [%.,!%?;:]") == nil, key .. " has clean punctuation spacing")
	if key == "DECOR_EMPTY" then
		check(
			string.match(value, "[%.,;:!?]$") == nil,
			"DECOR_EMPTY short label has no trailing punctuation"
		)
	else
		check(string.sub(value, -1) == ".", key .. " sentence ends cleanly with period")
	end
end

-- 7. G172: Localization completeness across all Strings.t/fmt literals and Season 1 & Recovery keys.
check(
	Strings.has("SKILLS_TITLE") and not Strings.has("MISSING_DEMO_KEY"),
	"Strings.has detects defined vs missing keys"
)
check(
	Strings.fmt("AUCTION_FEE_HINT_FMT", nil :: any) ~= "",
	"Strings.fmt degrades gracefully without crashing on invalid format args"
)
local SEASON1_AND_RECOVERY_KEYS: { string } = {
	"SKILLS_TITLE",
	"SKILLS_LOCKED",
	"CREW_TITLE",
	"CREW_LOCKED",
	"CREW_HIRE",
	"PASS_TITLE",
	"PASS_LOCKED",
	"PASS_CLAIM",
	"PASS_CLAIMED",
	"PASS_NEEDS_PASS",
	"PASS_TRACK_FREE",
	"PASS_TRACK_COSMETIC",
	"PASS_LEVEL",
	"LEGACY_TITLE",
	"LEGACY_NO_TEARDOWN",
	"LEGACY_BRIEFING_FMT",
	"QUEST_TITLE",
	"QUEST_LOCKED",
	"QUEST_EMPTY",
	"QUEST_TRACK",
	"WINCH_STUCK",
	"WINCH_STUCK_DIST",
	"WINCH_HOOK_BTN",
	"WINCH_REEL_BTN",
	"WINCH_REST_BTN",
	"WINCH_DROP_BTN",
	"WINCH_OVERLOAD_FMT",
	"WINCH_GROANING",
}
for _, key in SEASON1_AND_RECOVERY_KEYS do
	check(
		Strings.has(key) and Strings.t(key) ~= key,
		"G172 Season 1 / Recovery key defined: " .. key
	)
end
if type(ALL_CLIENT_SOURCES) == "table" then
	for fileName, src in ALL_CLIENT_SOURCES do
		for key in string.gmatch(src, 'Strings%.t%(%s*"([A-Z0-9_]+)"%s*%)') do
			check(Strings.has(key), fileName .. " Strings.t key defined: " .. key)
		end
		for key in string.gmatch(src, 'Strings%.fmt%(%s*"([A-Z0-9_]+)"') do
			check(Strings.has(key), fileName .. " Strings.fmt key defined: " .. key)
		end
	end
end
