-- Offline tests for centralised localisation Strings module (G15, G35).
local load = newServer({}, nil)
local Strings = load("Strings")
local Settings = load("Settings")

local SENTENCE_KEYS: { [string]: boolean } = {
	PLOT_DESC = true,
	PLOT_EMPTY = true,
	GARAGE_RENAME_NOTE_ACTIVE = true,
	GARAGE_RENAME_NOTE_IDLE = true,
	STATS_LOAD_ERROR = true,
	STATS_EMPTY = true,
	JOBS_LOAD_ERROR = true,
	ROLL_LOAD_ERROR = true,
	ROLL_TIMEOUT = true,
	ROLL_EMPTY = true,
	AUCTION_LOAD_ERROR = true,
	AUCTION_TIMEOUT_ERROR = true,
	TRADE_INCOMPLETE = true,
	TRADE_LOAD_ERROR = true,
	ROUTES_SUB = true,
	STARTER_TAGLINE = true,
	SETTINGS_CODE_EMPTY = true,
	SETTINGS_CODE_TOO_LONG = true,
	SETTINGS_CODE_SENT = true,
	SETTINGS_RESET_DONE = true,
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
