-- Offline tests for LoadingHelper: Config/Guide tip rotation, bounded preload ratios,
-- reducedMotion respawn timings, and phone/desktop layout math (G17).
local load = newServer({}, nil)
local LoadingHelper = load("LoadingHelper")
local Guide = load("Guide")
local Strings = load("Strings")

-- 1. Tip rotation using Config/Guide.STEPS + fallback tips
local tips = LoadingHelper.buildTips()
check(#tips >= #Guide.STEPS + #Strings.loadingTips(), "combines Guide.STEPS and fallback tips")

for i, step in Guide.STEPS do
	local expected = step.title .. ": " .. step.body
	check(tips[i] == expected, "tip " .. i .. " matches Config/Guide step " .. step.id)
end

local seen: { [string]: boolean } = {}
for i, tip in tips do
	check(typeof(tip) == "string" and #tip > 0, "tip " .. i .. " non-empty")
	check(not seen[tip], "tip " .. i .. " deduplicated")
	seen[tip] = true
end

local deduped = LoadingHelper.buildTips(
	{ { title = "Drive", body = "Go" }, { title = "Drive", body = "Go" } },
	{ "Drive: Go", "Tow wrecks" }
)
check(#deduped == 2, "duplicate tips collapsed cleanly")
check(deduped[1] == "Drive: Go" and deduped[2] == "Tow wrecks", "preserves Guide-first order")

local fallbackOnly = LoadingHelper.buildTips({}, {})
check(#fallbackOnly == 1 and #fallbackOnly[1] > 0, "empty inputs still yield a safe default tip")

-- Tip index wraps 1..count cleanly
local idx = 1
for expected = 2, #tips do
	idx = LoadingHelper.nextTipIndex(idx, #tips)
	check(idx == expected, "advances tip index to " .. expected)
end
idx = LoadingHelper.nextTipIndex(idx, #tips)
check(idx == 1, "wraps tip index back to 1")
check(LoadingHelper.nextTipIndex(0, #tips) == 1, "clamps invalid low index to 1")
check(LoadingHelper.nextTipIndex(1, 0) == 1, "handles zero tip count safely")
check(LoadingHelper.tipAt(tips, #tips + 1) == tips[1], "tipAt wraps past end")

-- 2. Bounded preload progress ratios (0..1)
check(LoadingHelper.preloadRatio(0, 10) == 0, "0/10 preload ratio is 0")
check(LoadingHelper.preloadRatio(5, 10) == 0.5, "5/10 preload ratio is 0.5")
check(LoadingHelper.preloadRatio(25, 10) == 1, "overflow preload ratio clamped to 1")
check(LoadingHelper.preloadRatio(-4, 10) == 0, "negative loaded clamped to 0")
check(LoadingHelper.preloadRatio(0, 0) == 1, "zero total treated as complete (1)")
check(LoadingHelper.preloadRatio(0 / 0, 10) == 0, "NaN loaded clamped safely to 0")

local startP = LoadingHelper.computeProgress(0, 10, 0, 2.5, 20, false)
local midP = LoadingHelper.computeProgress(5, 10, 1.25, 2.5, 20, false)
local waitingMinP = LoadingHelper.computeProgress(10, 10, 1.0, 2.5, 20, true)
local doneP = LoadingHelper.computeProgress(10, 10, 2.5, 2.5, 20, true)
local timeoutP = LoadingHelper.computeProgress(0, 10, 20, 2.5, 20, false)

check(startP >= 0 and startP <= 1 and startP == 0, "initial progress starts at 0")
check(midP > startP and midP < 1, "mid-load progress rises strictly inside (0, 1)")
check(waitingMinP > 0 and waitingMinP < 1, "does not jump to 1 before minSeconds")
check(doneP == 1, "reaches 1 once ready, preloaded, and minSeconds elapsed")
check(timeoutP == 1, "reaches 1 at MAX_SECONDS even if assets/ready stalled")

check(
	not LoadingHelper.shouldDismiss(1.5, 2.5, 20, true, true),
	"shouldDismiss false before minSeconds"
)
check(
	not LoadingHelper.shouldDismiss(3.0, 2.5, 20, false, true),
	"shouldDismiss false before ready"
)
check(
	not LoadingHelper.shouldDismiss(3.0, 2.5, 20, true, false),
	"shouldDismiss false while preload pending"
)
check(
	LoadingHelper.shouldDismiss(2.5, 2.5, 20, true, true),
	"shouldDismiss true once minSeconds, ready, and preloadDone"
)
check(
	LoadingHelper.shouldDismiss(20, 2.5, 20, false, false),
	"shouldDismiss true at MAX_SECONDS cap (never traps player)"
)

-- 3. reducedMotion respawn & fade timing
local normalFade = LoadingHelper.fadeDurations(false)
local reducedFade = LoadingHelper.fadeDurations(true)
check(
	reducedFade.loadingOut > 0 and reducedFade.loadingOut < normalFade.loadingOut,
	"reducedMotion shortens loadingOut fade"
)
check(
	reducedFade.respawnIn > 0 and reducedFade.respawnIn < normalFade.respawnIn,
	"reducedMotion shortens respawnIn fade"
)
check(
	reducedFade.respawnOut > 0 and reducedFade.respawnOut < normalFade.respawnOut,
	"reducedMotion shortens respawnOut fade"
)
check(
	reducedFade.respawnIn <= 0.1 and reducedFade.respawnOut <= 0.1,
	"reducedMotion respawn fade stays brief"
)

-- 4. Phone & controller safe responsive layout math across 360x640, 640x360, 1920x1080
local phonePortraitLoad = LoadingHelper.loadingCardLayout(360, 640, 1)
local phoneLandscapeLoad = LoadingHelper.loadingCardLayout(640, 360, 1)
local desktopLoad = LoadingHelper.loadingCardLayout(1920, 1080, 1)
local largeTextLoad = LoadingHelper.loadingCardLayout(1920, 1080, 1.4)

check(
	phonePortraitLoad.compact and phonePortraitLoad.cardWidth <= 340,
	"360x640 loading fits width"
)
check(
	phoneLandscapeLoad.compact and phoneLandscapeLoad.badgeSize <= 56,
	"640x360 loading compacts badge"
)
check(
	not desktopLoad.compact and desktopLoad.cardWidth == 560,
	"1920x1080 loading uses desktop cap"
)
check(largeTextLoad.tipSize > desktopLoad.tipSize, "PreferredTextSize scales tip text up")

local phonePortraitWelcome = LoadingHelper.welcomeLayout(360, 640, 1)
local phoneLandscapeWelcome = LoadingHelper.welcomeLayout(640, 360, 1)
local desktopWelcome = LoadingHelper.welcomeLayout(1920, 1080, 1)

check(
	phonePortraitWelcome.compact and phonePortraitWelcome.buttonHeight >= 44,
	"360x640 welcome touch-safe"
)
check(
	phoneLandscapeWelcome.compact and phoneLandscapeWelcome.maxH <= 280,
	"640x360 welcome fits short screen"
)
check(
	not desktopWelcome.compact and desktopWelcome.buttonHeight >= 44,
	"1920x1080 welcome button >= 44px"
)

-- 5. Startup audio preload collector deduplicates IDs and skips empty placeholders
local Audio = load("Audio")
local realSoundIds = LoadingHelper.collectSoundIds(Audio.IDS, Audio.UI_SOUNDS)
check(#realSoundIds >= 4, "collectSoundIds keeps configured non-empty audio assets")
local seenSounds: { [string]: boolean } = {}
for _, id in realSoundIds do
	check(typeof(id) == "string" and id ~= "", "collected sound id is non-empty")
	check(not seenSounds[id], "collected sound id is deduplicated: " .. id)
	seenSounds[id] = true
end

local testCollected = LoadingHelper.collectSoundIds(
	{ uiClick = "rbxassetid://1", toggle = "  ", horn = "" },
	{
		click = { id = "rbxassetid://1", volume = 0.3, pitch = 1 },
		success = { id = "", volume = 0.5, pitch = 1 },
		cash = { id = "rbxassetid://2", volume = 0.5, pitch = 1 },
	}
)
check(
	#testCollected == 2
		and testCollected[1] == "rbxassetid://1"
		and testCollected[2] == "rbxassetid://2",
	"collectSoundIds skips blanks, trims whitespace, and deduplicates across IDS and UI_SOUNDS"
)

-- G164: Loading.client.luau respawn text PreferredTextSize scaling & ReducedMotion rapid cleanup
local CLIENT_SOURCES = (getfenv and getfenv(1).ALL_CLIENT_SOURCES)
	or _G.ALL_CLIENT_SOURCES
	or ALL_CLIENT_SOURCES
if type(CLIENT_SOURCES) == "table" then
	local loadSrc = CLIENT_SOURCES["Loading.client.luau"] or ""
	check(
		string.find(loadSrc, "syncRespawnScale", 1, true) ~= nil
			and string.find(loadSrc, "rLabel.TextWrapped = true", 1, true) ~= nil
			and string.find(loadSrc, "cleanupReducedMotion", 1, true) ~= nil
			and string.find(loadSrc, "Motion.cancel(", 1, true) ~= nil,
		"G164: Loading.client scales RespawnFade text and cleans up tweens on ReducedMotion"
	)
end
