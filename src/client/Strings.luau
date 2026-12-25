--!strict
-- Centralized user-facing UI strings for localisation readiness (G15).
-- Every panel reads via Strings.t(key) / Strings.fmt(key, ...) so swapping locales or adding a language table
-- changes zero gameplay behaviour.
local Strings = {}

Strings.TEXT = {
	-- Winch rescue markers (C59)
	WINCH_STUCK = "STUCK TRUCK",
	WINCH_STUCK_DIST = "%d studs away",

	-- Skill ranks screen (C110)
	SKILLS_TITLE = "Skills",
	SKILLS_LOCKED = "Skills (not open yet)",

	-- Yard crew screen (C111)
	CREW_TITLE = "Yard crew",
	CREW_LOCKED = "Yard crew (not open yet)",
	CREW_HIRE = "Hire",

	-- Season pass screen (C112)
	PASS_TITLE = "Season pass",
	PASS_LOCKED = "Season pass (not open yet)",
	PASS_CLAIM = "Claim",
	PASS_CLAIMED = "Claimed",
	PASS_NEEDS_PASS = "Needs pass",
	PASS_TRACK_FREE = "Free",
	PASS_TRACK_COSMETIC = "Cosmetic",
	PASS_LEVEL = "Level",

	-- Legacy and Teardown (C114)
	LEGACY_TITLE = "Legacy and Teardown",

	-- Quest journal (C113)
	QUEST_TITLE = "Quest journal",
	QUEST_LOCKED = "Quests (not open yet)",
	QUEST_EMPTY = "No quests yet - talk to people around the map",
	QUEST_TRACK = "Show quest hint on screen",
	QUEST_TAG_ON = "[On]",
	QUEST_TAG_OFF = "[Off]",
	QUEST_DONE_SUFFIX = "- Done",
	QUEST_REWARD_PREFIX = "Reward",

	-- Common controls & states
	CLOSE = "X",
	RETRY = "Retry",
	LOADING = "Loading...",
	UNAVAILABLE = "Unavailable",
	LOCKED = "Locked",
	OWNED = "Owned",
	BUY = "Buy",
	SAVE = "Save",
	RESET = "Reset",
	ON = "On",
	OFF = "Off",
	ACCEPT = "Accept",
	DECLINE = "Decline",
	NEXT = "Next",
	DONE = "Done",
	SKIP = "Skip",
	PIN = "Pin",
	PINNED = "Pinned",

	-- Loading screen
	LOADING_TITLE = "MOTOR TYCOON",
	LOADING_SUBTITLE = "Salvage and Haul",
	LOADING_STATUS = "Loading...",

	-- Audio toggle & Settings
	AUDIO_ON = "Sound: on",
	AUDIO_OFF = "Sound: off",
	SETTINGS_BUTTON = "Settings",
	SETTINGS_TITLE = "Settings",
	SETTINGS_SECTION_GAME = "Game Settings",
	SETTINGS_SECTION_CODES = "Promo Codes",
	SETTINGS_CODE_PLACEHOLDER = "Enter a code",
	SETTINGS_REDEEM = "Redeem",
	SETTINGS_STEP_INC = "+",
	SETTINGS_STEP_DEC = "-",
	SETTINGS_VALUE_PCT_FMT = "%d%%",
	SETTINGS_VALUE_MULT_FMT = "%.1fx",
	SETTINGS_CODE_EMPTY = "Enter a code first.",
	SETTINGS_CODE_TOO_LONG = "Code must be 40 characters or fewer.",
	SETTINGS_CODE_SENT = "Code submitted. Check notices for your reward.",
	SETTINGS_RESET_DONE = "Settings reset to defaults.",
	SETTING_SFX_VOLUME = "Sound effects",
	SETTING_MUSIC_VOLUME = "Music",
	SETTING_AMBIENT_VOLUME = "Ambience",
	SETTING_REDUCED_MOTION = "Reduced motion",
	SETTING_LOW_GRAPHICS = "Low graphics (no dust)",
	SETTING_SPRINT_TOGGLE = "Sprint key toggles",
	SETTING_CAMERA_SENSITIVITY = "Camera speed",
	SETTING_SHOW_NAMEPLATES = "Other players' names",
	SETTING_HINTS = "First-time tips",
	SETTING_ALLOW_TRADES = "Allow trade requests",
	SETTING_AUTO_LIGHTS = "Automatic headlights",
	SETTING_GUIDANCE_BEAM = "Guidance beam",
	SETTING_COLORBLIND = "Colorblind palette",

	-- Truck Help
	TRUCK_BRING = "Bring truck",
	TRUCK_FLIP = "Flip truck",

	-- Plot Access
	PLOT_TITLE = "Who can visit",
	PLOT_DESC = "Trusted: may drive your truck, nothing else. Blocked: can't enter your yard.",
	PLOT_CLEAR = "Clear both lists",
	PLOT_EMPTY = "Nobody else is here yet.",
	PLOT_LOAD_ERROR = "Could not load visitor list. Please try again.",
	PLOT_TRUST = "Trust",
	PLOT_BLOCK = "Block",
	PLOT_UNDO = "Undo",
	PLOT_TRUSTED = "Trusted",
	PLOT_BLOCKED = "Blocked",

	-- Shop & Truck Parts
	SHOP_CONFIRM = "Confirm?",
	SHOP_EMPTY = "No items in this shop right now.",
	SHOP_LOAD_ERROR = "Could not load shop items. Please try again.",
	SHOP_SHORT_FMT = "%s short",
	SHOP_OWNED_COUNT_FMT = "Owned: %d",
	SHOP_OWNED_ONCE = "Owned: 1/1",
	SHOP_OWNED_ZERO = "Owned: 0",
	SHOP_TITLE_FMT = "%s - Tier %d",
	SHOP_FILTER_ALL = "All",
	SHOP_FILTER_VEHICLES = "Vehicles",
	SHOP_FILTER_TOOLS = "Tools",
	SHOP_FILTER_MACHINES = "Machines",
	SHOP_FILTER_AFFORD = "Affordable",
	SHOP_FILTER_EMPTY = "No items match this filter right now",
	SHOP_FILTER_RESET = "Show All",
	SHOP_COUNT_FMT = "%d/%d shown",
	PARTS_TITLE = "Truck Parts",
	PARTS_EMPTY = "No truck parts available right now.",
	PARTS_LOAD_ERROR = "Could not load truck parts. Please try again.",
	PARTS_STOCK_FREE = "Stock (Free)",
	PARTS_BUILT = "Built",
	PARTS_BUILD = "Build",
	REPORT_OPEN = "Report",
	REPORT_TITLE = "Report or block",
	REPORT_NONE = "No other players here",
	REPORT_REPORT = "Report",
	REPORT_BLOCK = "Block",
	REPORT_UNBLOCK = "Unblock",
	REPORT_MUTE = "Mute",
	REPORT_UNMUTE = "Unmute",
	REPORT_BLOCK_CONFIRM = "Block %s? You won't trade or squad together",
	REPORT_BLOCK_YES = "Block",
	REPORT_STATUS_REPORTED_FMT = "Report sent for %s",
	REPORT_STATUS_MUTED_FMT = "%s muted locally",
	REPORT_STATUS_UNMUTED_FMT = "%s unmuted",
	REPORT_STATUS_BLOCKED_FMT = "Blocking %s",
	REPORT_STATUS_UNBLOCKED_FMT = "Unblocking %s",
	REPORT_CONFIRM = "Report %s: pick a reason",
	REPORT_YES = "Send",
	REPORT_NO = "Cancel",
	REPORT_CLOSE = "Close",
	REPORT_scam = "Scam",
	REPORT_harassment = "Harassment",
	REPORT_griefing = "Griefing",
	REPORT_cheating = "Cheating",
	REPORT_other = "Other",
	COMEBACK_TITLE = "Welcome back",
	COMEBACK_BODY = "Your comeback gift: +%s. Your streak is safe",
	COMEBACK_OK = "Thanks",
	PARTS_KEYS = "Garage keys: %d",
	PARTS_KEYS_HINT = "Found in road wrecks. A key opens the hidden barn",
	PARTS_FITTED = "Fitted",
	PARTS_FIT = "Fit",
	PARTS_BUY_FMT = "Buy %s",
	PARTS_SLOT_OWNED_FMT = "%s (%d/%d owned)",
	PARTS_FITTED_OWNED = "Fitted \u{00B7} Owned: 1/1",

	-- Garage & Vehicle Inspect
	GARAGE_BUTTON = "Garage",
	GARAGE_TITLE = "Garage & Inspect",
	GARAGE_TITLE_FMT = "%s - Garage",
	GARAGE_EMPTY = "Spawn or select a truck to inspect.",
	GARAGE_LOAD_ERROR = "Could not load vehicle data. Please try again.",
	GARAGE_STATS_HEADER = "Performance Stats",
	GARAGE_SLOTS_HEADER = "Part Slots",
	GARAGE_PAINT_HEADER = "Paint Swatches (Applies Live)",
	GARAGE_RENAME_HEADER = "Vehicle Nickname",
	GARAGE_PANELS_HEADER = "Yard & Season Menus",
	GARAGE_PREVIEW_HEADER = "3D Turntable Preview",
	GARAGE_TURN_LEFT = "< Turn",
	GARAGE_TURN_RIGHT = "Turn >",
	GARAGE_TURN_AUTO = "Spin: On",
	GARAGE_TURN_PAUSED = "Spin: Off",
	GARAGE_WEAR_HEALTHY = "Good condition \u{2014} no repair needed",
	GARAGE_WEAR_WORN = "Worn truck \u{2014} slightly slower until serviced",
	GARAGE_WEAR_HINT_FMT = "Condition %d%% \u{00B7} Est. repair ~%s",
	GARAGE_STAT_SPEED = "Top Speed",
	GARAGE_STAT_CAPACITY = "Cargo Cap",
	GARAGE_STAT_OFFROAD = "Mud Traction",
	GARAGE_STAT_CONDITION = "Condition",
	GARAGE_STOCK_PART = "Stock part",
	GARAGE_TAG_STOCK = "Stock",
	GARAGE_TAG_UPGRADED = "Upgraded",
	GARAGE_TOW_READY = "Tow ready",
	GARAGE_TRAILER_HITCHED = "Trailer hitched",
	GARAGE_IN_MUD = "In mud",
	GARAGE_NOT_SPAWNED = "Not spawned",
	GARAGE_RENAME_PLACEHOLDER = "Truck nickname (max 20)...",
	GARAGE_RENAME_NOTE_ACTIVE = "Local preview active (server save requested in docs/REMOTES.md).",
	GARAGE_RENAME_NOTE_IDLE = "Rename applies locally this session (no server rename remote yet).",

	-- Stats, Badges & Titles
	STATS_LOAD_ERROR = "Could not load stats and titles. Check your connection and try again.",
	STATS_LOADING_LIST = "Loading stats and titles...",
	STATS_EMPTY = "No stats recorded yet. Haul salvage to get started.",
	BADGES_EMPTY = "No badges earned yet. Salvage wrecks to unlock them.",
	BADGES_LOAD_ERROR = "Could not load badges. Check your connection and try again.",
	TITLES_EMPTY = "No titles unlocked yet. Keep playing to earn them.",
	STATS_SESSION_FMT = "This session: %s",
	STATS_ERROR_PREFIX_FMT = "Error: %s",

	-- Daily Jobs
	JOBS_EMPTY = "No daily jobs right now. Check back soon.",
	JOBS_LOAD_ERROR = "Could not load daily jobs. Check your connection and try again.",

	-- Crate Rolls
	ROLL_LOAD_ERROR = "Could not load crate odds. Check your connection and try again.",
	ROLL_WAIT = "Rolling...",
	ROLL_TIMEOUT = "Roll timed out. Tap Roll to try again.",
	ROLL_BOLTS_NONE = "Gold Bolts: -",
	ROLL_EMPTY = "No crates are available right now.",

	-- Auction & Trading
	AUCTION_TITLE = "Auction house",
	AUCTION_COLLECT = "Collect",
	AUCTION_EMPTY = "No auction listings available right now.",
	AUCTION_LOAD_ERROR = "Could not load auction listings. Check your connection and try again.",
	AUCTION_TIMEOUT_ERROR = "Auction request timed out. Tap Retry to refresh.",
	TRADE_EMPTY = "No tradable items available right now.",
	TRADE_INCOMPLETE = "Trade data is incomplete. Please try again.",
	TRADE_LOAD_ERROR = "Trade session timed out. Tap Retry to try again.",

	-- HUD Polish (G18)
	HUD_COMPACT_BTN = "HUD: Compact",
	HUD_LARGE_BTN = "HUD: Large",
	HUD_CARRY = "Carry",
	HUD_TRUCK = "Truck",
	HUD_TIER_FMT = "Tier %d",
	HUD_XP_FMT = "Tier %d (%s / %s)",
	HUD_XP_MAX_FMT = "Tier %d MAX",
	CELEBRATE_DEFAULT_TITLE = "Unlocked!",

	-- Remaining UI panels synced by G25 UI contract audit
	MAP_TITLE = "Map",
	MAP_CLOSE_HINT = "Press M or B to close",
	DECOR_TITLE = "Yard Decor",
	DECOR_EMPTY = "Empty",
	DECOR_LOAD_ERROR = "Could not load yard decor. Please try again.",
	DECOR_SPOT_FMT = "Spot %d: %s",
	ROUTES_BUTTON = "Parts",
	ROUTES_TITLE = "Last wreck's parts",
	ROUTES_SUB = "Preview only. You were already paid in materials.",
	ROUTES_EMPTY = "No wreck parts recorded yet.",
	ROUTES_LOAD_ERROR = "Could not load wreck parts. Please try again.",
	CONVOY_PREFIX = "Convoy ",
	CONVOY_EMPTY = "No convoy order active right now.",
	CONVOY_LOAD_ERROR = "Could not load convoy details. Please try again.",
	CONVOY_WEIGHT_FMT = "You %d%% - +%d%%",
	CONVOY_REWARD_FMT = "You %d%% - %s",
	PASS_EMPTY = "No unclaimed Pass rewards right now.",
	PASS_LOAD_ERROR = "Could not load Pass rewards. Please try again.",
	CONTRACT_EMPTY = "No active contracts right now. Check back soon.",
	CONTRACT_LOAD_ERROR = "Could not load contracts. Please try again.",
	CONTRACT_TITLE = "Contract Board",
	STARTER_HOW_TO_PLAY = "HOW TO PLAY",
	STARTER_WELCOME = "WELCOME TO MOTOR TYCOON",
	STARTER_TAGLINE = "Turn junk into money, then into a bigger yard and better trucks.",
	STARTER_GOT_IT = "GOT IT",
	STARTER_LETS_GO = "LET'S GO",
	WEEKLY_BOARD_TITLE = "Weekly Leaders",
	WEEKLY_HAUL_HEADER = "Top Haulers",
	WEEKLY_RESCUE_HEADER = "Top Rescuers",
	CAR_SHOW_TITLE = "Car Show Top Garages",
	TOWN_BUTTON = "Town",
	TOWN_PERKS_TITLE = "Town Reputation",
	NIGHT_WRECK_GLOWING = "GLOWING",

	-- HUD & board strings (G73)
	EXPLORED_HUD_FMT = "Explored %d/%d",
	DAILY_CHIP_FMT = "Daily streak %d (best %d) - next +$%d",
	TRIAL_FINISH = "Finish trial",
	TRIAL_START_FMT = "Start: %s",
	GOALS_BUTTON = "Goals",
	GOALS_DAILY_HEADER_FMT = "DAILY (streak %d)",
	GOALS_WEEKLY_HEADER = "WEEKLY",

	-- Jobs, Roll, Winch & Loading strings (G112)
	JOBS_BUTTON = "Jobs",
	JOBS_TITLE = "Mayor Cho's Daily Jobs",
	JOBS_CLAIM_TIMEOUT = "Claim did not answer in time. Please try again.",
	JOBS_INVALID_DATA = "Invalid daily jobs data received.",
	JOBS_MISSING_LIST = "Daily jobs list is missing.",
	JOBS_RESET_FMT = "Resets in %dh %02dm (UTC)",
	JOBS_REROLL_LEFT = "1 free reroll left (0 progress)",
	JOBS_REROLL_USED = "Daily reroll used",
	ROLL_BUTTON = "Rolls",
	ROLL_BTN_DEFAULT = "Roll",
	ROLL_UNAVAILABLE = "Unavailable",
	ROLL_NO_CRATES = "No crates",
	ROLL_NOT_ALLOWED = "Not available for your account",
	ROLL_BOLTS_LOADING = "Gold Bolts: loading",
	ROLL_BOLTS_FMT = "Gold Bolts: %d",
	ROLL_NEED_BOLTS_FMT = "Need %d Bolts (%d/%d)",
	ROLL_ROLL_CRATE_FMT = "Roll %s (%d Bolts)",
	ROLL_INVALID_DATA = "Invalid crate data received.",
	ROLL_MISSING_ODDS = "Crate odds list is missing.",
	WINCH_HOOK_BTN = "WINCH (Z)",
	WINCH_REEL_BTN = "REEL (C)",
	WINCH_REST_BTN = "REST (C)",
	WINCH_DROP_BTN = "LET GO (Z)",
	WINCH_OVERLOAD_FMT = "TOO HEAVY for your %s",
	WINCH_GROANING = "Groaning! Rest the winch",
	LOADING_TIP_TAG = "TIP",
	LOADING_RESPAWN = "Respawning",

	-- G116: StatsUi, Badges & GarageInspect completeness strings
	STATS_BUTTON = "Stats",
	STATS_TITLE = "Stats and Titles",
	BADGES_TAB = "Badges",
	BADGES_TAB_COUNT_FMT = "Badges (%d/%d)",
	BADGES_UNLOCKED_FMT = "Unlocked: %d / %d",
	STATS_CARD_EARNED = "Total earned",
	STATS_CARD_STRIPPED = "Wrecks stripped",
	STATS_CARD_CONTRACTS = "Contracts done",
	STATS_CARD_CODEX = "Codex entries",
	STATS_CARD_TIER = "Tier",
	STATS_CARD_STREAK = "Best streak",
	STATS_CARD_LAP = "Best Speedway lap",
	STATS_CARD_JUMP = "Longest jump",
	STATS_CARD_SALE = "Biggest sale",
	STATS_BEST_JUMP_FMT = "%d studs",
	STATS_SEASON_MILESTONE_FMT = "Season 1 Progress | Legacy Stars: %d (M%d)",
	STATS_SEASON_PROGRESS_FMT = "Season 1 Progress | Legacy Stars: %d",
	STATS_SKILL_MAX_FMT = "%s (Max)",
	STATS_QUICK_SKILLS = "Skills",
	STATS_QUICK_LEGACY = "Legacy",
	STATS_TITLE_WORN = "[Worn]",
	STATS_TITLE_EARNED = "[Earned]",
	STATS_TITLE_LOCKED = "[Locked]",
	STATS_TITLE_EQUIPPED = "Equipped",
	STATS_TITLE_TAP_WEAR = "Tap to wear",
	GARAGE_EMPTY_TITLE = "No active truck",
	GARAGE_EMPTY_BODY = "Spawn or select a truck to inspect",
	GARAGE_ERROR_TITLE = "Vehicle data error",
	GARAGE_ERROR_MSG = "Vehicle data unavailable \u{2014} retry",
	GARAGE_STAT_TOW = "Tow & Haul",
	GARAGE_REFRESH = "Refresh",
	GARAGE_SKINS_HEADER = "Skin Finishes & Plates",
	GARAGE_TOW_CAPABLE = "Tow Ready",
	GARAGE_PALLET_CAPABLE = "Pallet Lift",
	GARAGE_CARGO_ONLY = "Cargo Only",
	GARAGE_BED_FMT = "Bed: %d / %d lbs (%d slots)",
	GARAGE_PAINT_CODEX_FMT = "Codex %s",
	GARAGE_PAINT_RUSH = "Rush",
	GARAGE_PAINT_SECRET = "Secret",
	GARAGE_PAINT_CRATE = "Crate",
	GARAGE_SKIN_PREVIEW_DEFAULT = "Cosmetic finish preview",

	-- G118: YardPanel, PaintPanel & CodexPanel strings
	CANCEL = "Cancel",
	YARD_BUTTON = "Yard",
	YARD_TITLE = "Your machines",
	YARD_PLACE_BTN = "Place",
	YARD_ROTATE_BTN = "Rotate",
	YARD_EMPTY = "No machines to place. Buy some at Ironworks Equipment.",
	YARD_PLACE_TOUCH = "Tap the yard to move it, then press Place",
	YARD_PLACE_GAMEPAD = "Aim with the camera | A place | R1 rotate | B cancel",
	YARD_PLACE_MOUSE = "Click to place | R rotate | Esc cancel",
	YARD_OUTSIDE_HINT = "Walk onto your yard first - the green box goes there",
	CODEX_BUTTON = "Codex",
	CODEX_TAB_ALL = "All",
	CODEX_TAP_FLAVOR = "Tap a find to read about it.",
	CODEX_NOT_FOUND = "Not found yet.",
	CODEX_NOT_FOUND_HINT_FMT = "Not found yet. %s",
	CODEX_COMPLETE_PAID = "(complete, paid)",
	CODEX_MILESTONE_FMT = "(+$%d when complete)",
} :: { [string]: string }

Strings.TIPS = {
	"Tow a whole wreck home and strip it in your Dismantle Bay for 25% more.",
	"Machines next to each other chain. Layout is a skill.",
	"Mud slows every truck. The Mud Crawler laughs at it.",
	"Rain and storms bring wrecks you can't find on a sunny day.",
	"Check the board by the Contract Board. Rumours pay a little and mean a lot.",
	"Night wrecks drop better loot. Bring a light.",
	"Carry a bundle crate by hand, or load it into the bed. Don't drive over it.",
	"Paint and plates are free to try. Collector Gold is earned.",
	"Fill your Codex for bonuses. Rare finds pay the most.",
	"Convoy orders pay by weight delivered. Bring friends or bring a big truck.",
	"Come back every day. Streaks pay.",
	"Hold E to cut. The torch makes it faster.",
	"Some things only show up when the weather cooperates.",
} :: { string }

local SETTING_TEXT_KEYS: { [string]: string } = {
	sfxVolume = "SETTING_SFX_VOLUME",
	musicVolume = "SETTING_MUSIC_VOLUME",
	ambientVolume = "SETTING_AMBIENT_VOLUME",
	reducedMotion = "SETTING_REDUCED_MOTION",
	lowGraphics = "SETTING_LOW_GRAPHICS",
	sprintToggle = "SETTING_SPRINT_TOGGLE",
	cameraSensitivity = "SETTING_CAMERA_SENSITIVITY",
	showNameplates = "SETTING_SHOW_NAMEPLATES",
	hints = "SETTING_HINTS",
	allowTrades = "SETTING_ALLOW_TRADES",
	autoLights = "SETTING_AUTO_LIGHTS",
	guidanceBeam = "SETTING_GUIDANCE_BEAM",
	colorblindSafe = "SETTING_COLORBLIND",
	Client_ColorblindSafe = "SETTING_COLORBLIND",
}

function Strings.t(key: string): string
	return Strings.TEXT[key] or key
end

function Strings.fmt(key: string, ...: any): string
	return string.format(Strings.t(key), ...)
end

-- Resolves a localized setting label from either a setting key or a Config/Settings def table.
function Strings.settingLabel(keyOrDef: any, fallback: string?): string
	local key = ""
	local defaultFallback = fallback
	if typeof(keyOrDef) == "table" then
		if typeof(keyOrDef.key) == "string" then
			key = keyOrDef.key
		end
		if defaultFallback == nil and typeof(keyOrDef.label) == "string" then
			defaultFallback = keyOrDef.label
		end
	elseif typeof(keyOrDef) == "string" then
		key = keyOrDef
	end
	local textKey = SETTING_TEXT_KEYS[key]
	if textKey and Strings.TEXT[textKey] then
		return Strings.TEXT[textKey]
	end
	if defaultFallback and #defaultFallback > 0 then
		return defaultFallback
	end
	return key
end

function Strings.loadingTips(): { string }
	return Strings.TIPS
end

return Strings
