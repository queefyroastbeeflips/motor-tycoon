--!strict
-- Centralized user-facing UI strings for localisation readiness (G15).
-- Every panel reads via Strings.t(key) / Strings.fmt(key, ...) so swapping locales or adding a language table
-- changes zero gameplay behaviour.
local Strings = {}

Strings.TEXT = {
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
	SETTINGS_CODE_PLACEHOLDER = "Enter a code",
	SETTINGS_REDEEM = "Redeem",

	-- Truck Help
	TRUCK_BRING = "Bring truck",
	TRUCK_FLIP = "Flip truck",

	-- Plot Access
	PLOT_TITLE = "Who can visit",
	PLOT_DESC = "Trusted: may drive your truck, nothing else. Blocked: can't enter your yard.",
	PLOT_CLEAR = "Clear both lists",
	PLOT_EMPTY = "Nobody else is here yet.",
	PLOT_TRUST = "Trust",
	PLOT_BLOCK = "Block",
	PLOT_UNDO = "Undo",
	PLOT_TRUSTED = "Trusted",
	PLOT_BLOCKED = "Blocked",

	-- Shop & Truck Parts
	SHOP_SHORT_FMT = "%s short",
	SHOP_OWNED_COUNT_FMT = "Owned: %d",
	SHOP_OWNED_ONCE = "Owned: 1/1",
	SHOP_OWNED_ZERO = "Owned: 0",
	SHOP_TITLE_FMT = "%s  -  Tier %d",
	PARTS_TITLE = "Truck Parts",
	PARTS_STOCK_FREE = "Stock (Free)",
	PARTS_BUILT = "Built",
	PARTS_BUILD = "Build",
	PARTS_FITTED = "Fitted",
	PARTS_FIT = "Fit",
	PARTS_BUY_FMT = "Buy %s",
	PARTS_SLOT_OWNED_FMT = "%s  (%d/%d owned)",
	PARTS_FITTED_OWNED = "Fitted \u{00B7} Owned: 1/1",

	-- Garage & Vehicle Inspect
	GARAGE_BUTTON = "Garage",
	GARAGE_TITLE = "Garage & Inspect",
	GARAGE_TITLE_FMT = "%s  -  Garage",
	GARAGE_STATS_HEADER = "Performance Stats",
	GARAGE_SLOTS_HEADER = "Part Slots",
	GARAGE_PAINT_HEADER = "Paint Swatches (Applies Live)",
	GARAGE_RENAME_HEADER = "Vehicle Nickname",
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
	GARAGE_RENAME_NOTE_ACTIVE = "Local preview active (server save requested in docs/REMOTES.md)",
	GARAGE_RENAME_NOTE_IDLE = "Rename applies locally this session (no server rename remote yet)",

	-- Stats & Titles
	STATS_LOAD_ERROR = "Could not load stats and titles. Check connection and try again.",
	STATS_LOADING_LIST = "Loading stats and titles...",
	STATS_EMPTY = "No stats received yet.",
	STATS_SESSION_FMT = "This session: %s",
	STATS_ERROR_PREFIX_FMT = "Error: %s",

	-- Daily Jobs
	JOBS_LOAD_ERROR = "Could not load daily jobs. Check connection and try again.",

	-- Crate Rolls
	ROLL_LOAD_ERROR = "Could not load crate odds. Check connection and try again.",
	ROLL_WAIT = "Rolling...",
	ROLL_TIMEOUT = "Roll timed out. Tap Roll to try again.",
	ROLL_BOLTS_NONE = "Gold Bolts: -",

	-- Auction & Trading
	AUCTION_TITLE = "Auction house",
	AUCTION_COLLECT = "Collect",
	AUCTION_LOAD_ERROR = "Could not load auction listings. Check connection and try again.",
	TRADE_INCOMPLETE = "Trade data is incomplete.",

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
	DECOR_EMPTY = "empty",
	DECOR_SPOT_FMT = "Spot %d: %s",
	ROUTES_BUTTON = "Parts",
	ROUTES_TITLE = "Last wreck's parts",
	ROUTES_SUB = "Preview only. You were already paid in materials.",
	CONVOY_PREFIX = "Convoy  ",
	CONVOY_WEIGHT_FMT = "You %d%%  -  +%d%%",
	CONVOY_REWARD_FMT = "You %d%%  -  %s",
	STARTER_HOW_TO_PLAY = "HOW TO PLAY",
	STARTER_WELCOME = "WELCOME TO MOTOR TYCOON",
	STARTER_TAGLINE = "Turn junk into money, then into a bigger yard and better trucks.",
	STARTER_GOT_IT = "GOT IT",
	STARTER_LETS_GO = "LET'S GO",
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

function Strings.t(key: string): string
	return Strings.TEXT[key] or key
end

function Strings.fmt(key: string, ...: any): string
	return string.format(Strings.t(key), ...)
end

function Strings.loadingTips(): { string }
	return Strings.TIPS
end

return Strings
