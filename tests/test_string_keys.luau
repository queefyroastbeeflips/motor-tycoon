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
