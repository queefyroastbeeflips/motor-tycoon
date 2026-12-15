-- Offline tests for Season Pass Config/Pass, PassHelper progress/state math, and PassUi wiring (G19, G51).
local load = newServer({}, nil)
local Pass = load("Pass")
local IconSheet = load("IconSheet")
local Strings = load("Strings")
local PassHelper = load("PassHelper")

check(Pass.MAX_LEVEL == 40, "40 Season Pass levels defined")
check(#Pass.LEVELS == 40, "Pass.LEVELS populated for 1..40")

local totalSeasonXp = 0
for lvl, tier in Pass.LEVELS do
	totalSeasonXp += tier.xpNeeded
	check(tier.level == lvl, "tier level matches index " .. lvl)
	check(tier.xpNeeded >= 500, "xpNeeded >= 500 at level " .. lvl)
	if lvl > 1 then
		check(
			tier.xpNeeded > Pass.LEVELS[lvl - 1].xpNeeded,
			"XP curve strictly increases at " .. lvl
		)
	end
	check(IconSheet.TILES[tier.free.iconKey] ~= nil, "free reward icon valid at level " .. lvl)
	check(
		IconSheet.TILES[tier.premium.iconKey] ~= nil,
		"premium reward icon valid at level " .. lvl
	)
end

local state = Pass.mockState()
check(Pass.canClaim(state, 1, "free") == false, "level 1 already claimed")
check(Pass.canClaim(state, 2, "free") == true, "level 2 free is claimable at level 3")
check(Pass.canClaim(state, 2, "premium") == false, "level 2 premium locked without pass")
check(Pass.canClaim(state, 4, "free") == false, "level 4 locked above current level")
check(Pass.unclaimedCount(state) == 2, "levels 2 & 3 free rewards unclaimed")

state.hasPremium = true
check(Pass.canClaim(state, 1, "premium") == true, "enabling premium unlocks unclaimed level 1..3")
check(Pass.unclaimedCount(state) == 5, "2 free + 3 premium claimable")
check(Pass.xpRatio(3, 300) == 300 / Pass.xpForLevel(3), "xpRatio computes exact fraction")

-- 1. PassHelper.progressForPoints math across edge cases and full Pass.LEVELS curve.
local pZero = PassHelper.progressForPoints(0)
check(
	pZero.tier == 0 and pZero.xpIntoTier == 0 and pZero.xpNeeded == 500,
	"progressForPoints(0) starts at tier 0 needing 500 XP"
)
check(pZero.ratio == 0 and pZero.isMax == false, "progressForPoints(0) has ratio 0 and not max")

local pNeg = PassHelper.progressForPoints(-250)
check(
	pNeg.tier == 0 and pNeg.xpIntoTier == 0 and pNeg.ratio == 0 and pNeg.isMax == false,
	"progressForPoints(-250) clamps cleanly to 0"
)

local pNan = PassHelper.progressForPoints(0 / 0)
check(
	pNan.tier == 0 and pNan.xpIntoTier == 0 and pNan.ratio == 0 and pNan.isMax == false,
	"progressForPoints(NaN) clamps safely to 0"
)

local pMid0 = PassHelper.progressForPoints(250)
check(
	pMid0.tier == 0 and pMid0.xpIntoTier == 250 and pMid0.xpNeeded == 500,
	"progressForPoints(250) is mid-way to tier 1"
)
check(
	math.abs(pMid0.ratio - 250 / totalSeasonXp) < 1e-9 and pMid0.isMax == false,
	"progressForPoints(250) computes overall ratio"
)

local pBound1 = PassHelper.progressForPoints(500)
check(
	pBound1.tier == 1 and pBound1.xpIntoTier == 0 and pBound1.xpNeeded == 550,
	"progressForPoints(500) hits exact tier 1 boundary"
)
check(
	math.abs(pBound1.ratio - 500 / totalSeasonXp) < 1e-9 and pBound1.isMax == false,
	"progressForPoints(500) overall ratio equals 500 / total"
)

local pMid1 = PassHelper.progressForPoints(775)
check(
	pMid1.tier == 1 and pMid1.xpIntoTier == 275 and pMid1.xpNeeded == 550,
	"progressForPoints(775) is mid-tier between 1 and 2"
)
check(
	math.abs(pMid1.tierRatio - 0.5) < 1e-9 and pMid1.isMax == false,
	"progressForPoints(775) tierRatio is 0.5"
)

local pMax = PassHelper.progressForPoints(totalSeasonXp)
check(
	pMax.tier == Pass.MAX_LEVEL and pMax.ratio == 1 and pMax.isMax == true,
	"progressForPoints(totalSeasonXp) reaches max tier and ratio 1"
)

local pOverMax = PassHelper.progressForPoints(totalSeasonXp + 12345)
check(
	pOverMax.tier == Pass.MAX_LEVEL and pOverMax.ratio == 1 and pOverMax.isMax == true,
	"progressForPoints(> max) clamps ratio to 1 at max tier"
)

-- Custom levels table verification
local customLevels = {
	{ level = 1, xpNeeded = 100 },
	{ level = 2, xpNeeded = 200 },
}
local cMid = PassHelper.progressForPoints(200, customLevels)
check(
	cMid.tier == 1 and cMid.xpIntoTier == 100 and cMid.xpNeeded == 200,
	"custom levels mid-tier math"
)
check(math.abs(cMid.ratio - 200 / 300) < 1e-9 and cMid.isMax == false, "custom levels ratio is 2/3")
local cOver = PassHelper.progressForPoints(999, customLevels)
check(cOver.tier == 2 and cOver.ratio == 1 and cOver.isMax == true, "custom levels > max clamps")

local ptsFromState = PassHelper.pointsForState(3, 300)
local pFromState = PassHelper.progressForPoints(ptsFromState)
check(
	pFromState.tier == 3 and pFromState.xpIntoTier == 300 and pFromState.isMax == false,
	"pointsForState preserves tier 3 and 300 in-tier XP"
)

-- 2. PassHelper.tierState across free and premium tracks.
check(
	PassHelper.tierState(1, 3, true, false, false) == "claimed",
	"free tier claimed returns claimed"
)
check(
	PassHelper.tierState(2, 3, false, false, false) == "claimable",
	"free tier <= unlocked and unclaimed returns claimable"
)
check(
	PassHelper.tierState(4, 3, false, false, false) == "next",
	"free tier == unlocked + 1 returns next"
)
check(
	PassHelper.tierState(5, 3, false, false, false) == "locked",
	"free tier > unlocked + 1 returns locked"
)
check(
	PassHelper.tierState(1, 0, false, false, false) == "next",
	"free tier 1 at unlocked 0 returns next"
)

-- Premium track without premium pass
check(
	PassHelper.tierState(1, 3, true, false, true) == "claimed",
	"premium claimed still returns claimed"
)
check(
	PassHelper.tierState(2, 3, false, false, true) == "locked",
	"premium tier <= unlocked without pass returns locked"
)
check(
	PassHelper.tierState(4, 3, false, false, true) == "locked",
	"premium tier == unlocked + 1 without pass returns locked"
)
check(
	PassHelper.tierState(5, 3, false, false, true) == "locked",
	"premium tier > unlocked + 1 without pass returns locked"
)

-- Premium track with premium pass
check(
	PassHelper.tierState(2, 3, false, true, true) == "claimable",
	"premium tier <= unlocked with pass returns claimable"
)
check(
	PassHelper.tierState(4, 3, false, true, true) == "next",
	"premium tier == unlocked + 1 with pass returns next"
)
check(
	PassHelper.tierState(5, 3, false, true, true) == "locked",
	"premium tier > unlocked + 1 with pass returns locked"
)

-- 3. PassHelper.tierDisplay labels, interactability, and distinct state styling.
local dispClaimed = PassHelper.tierDisplay("claimed", false)
local dispClaimable = PassHelper.tierDisplay("claimable", false)
local dispNext = PassHelper.tierDisplay("next", false)
local dispLocked = PassHelper.tierDisplay("locked", false)
local dispPremClaimable = PassHelper.tierDisplay("claimable", true)
local dispPremNext = PassHelper.tierDisplay("next", true)

check(dispClaimed.interactable == false, "claimed button not interactable")
check(
	dispClaimable.interactable == true and dispPremClaimable.interactable == true,
	"claimable interactable"
)
check(
	dispNext.interactable == false and dispPremNext.interactable == false,
	"next not interactable"
)
check(dispLocked.interactable == false, "locked not interactable")
check(
	dispClaimed.label ~= dispClaimable.label
		and dispClaimable.label ~= dispNext.label
		and dispNext.label ~= dispLocked.label,
	"all 4 tierDisplay states have distinct labels"
)
check(
	dispClaimed.accent ~= nil
		and dispClaimable.accent ~= nil
		and dispNext.accent ~= nil
		and dispLocked.accent ~= nil,
	"tierDisplay returns UiKit.PALETTE accents for every state"
)

-- 4. Strings key resolution check for PassHelper and PassUi.client.luau.
local ALL_SOURCES = (getfenv and getfenv(1).ALL_CLIENT_SOURCES)
	or _G.ALL_CLIENT_SOURCES
	or ALL_CLIENT_SOURCES
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES

local function verifySourceStringKeys(source: string, filename: string)
	local foundKeys = 0
	for _, fnName in { "t", "fmt" } do
		local pos = 1
		local pattern = "Strings%." .. fnName .. "%(%s*([\"'])([^\"']+)%1"
		while true do
			local s, e, _quote, key = string.find(source, pattern, pos)
			if not s or not e then
				break
			end
			foundKeys += 1
			local resolved = Strings.TEXT[key :: string]
			check(
				typeof(resolved) == "string" and #resolved > 0,
				filename
					.. " Strings."
					.. fnName
					.. '("'
					.. tostring(key)
					.. '") resolves in Strings.TEXT'
			)
			check(
				Strings.t(key :: string) == resolved,
				filename .. " Strings.t(" .. tostring(key) .. ") matches Strings.TEXT"
			)
			pos = e + 1
		end
	end
	check(foundKeys >= 1, filename .. " references at least one Strings key")
end

check(typeof(ALL_SOURCES) == "table", "ALL_CLIENT_SOURCES available in test runner")
if typeof(ALL_SOURCES) == "table" then
	local helperSrc = ALL_SOURCES["PassHelper.luau"]
	check(typeof(helperSrc) == "string", "PassHelper.luau included in ALL_CLIENT_SOURCES")
	if typeof(helperSrc) == "string" then
		verifySourceStringKeys(helperSrc, "PassHelper.luau")
	end
end

-- 5. Static wiring checks on CLIENT_UI_SOURCES["PassUi.client.luau"].
check(typeof(CLIENT_SOURCES) == "table", "CLIENT_UI_SOURCES available in test runner")
if typeof(CLIENT_SOURCES) == "table" then
	local passUiSrc = CLIENT_SOURCES["PassUi.client.luau"]
	check(typeof(passUiSrc) == "string", "PassUi.client.luau present in CLIENT_UI_SOURCES")
	if typeof(passUiSrc) == "string" then
		verifySourceStringKeys(passUiSrc, "PassUi.client.luau")
		check(
			string.find(passUiSrc, "PassHelper", 1, true) ~= nil,
			"PassUi.client.luau requires PassHelper"
		)
		check(
			string.find(passUiSrc, "PassHelper.progressForPoints", 1, true) ~= nil,
			"PassUi.client.luau calls PassHelper.progressForPoints"
		)
		check(
			string.find(passUiSrc, "PassHelper.tierState", 1, true) ~= nil,
			"PassUi.client.luau calls PassHelper.tierState"
		)
		check(
			string.find(passUiSrc, "PassHelper.tierDisplay", 1, true) ~= nil,
			"PassUi.client.luau calls PassHelper.tierDisplay"
		)
		check(
			string.find(passUiSrc, "Motion.tween", 1, true) ~= nil,
			"PassUi.client.luau animates progress bar via Motion.tween"
		)
		check(
			string.find(passUiSrc, "TweenService", 1, true) == nil,
			"PassUi.client.luau does not use TweenService directly"
		)
		check(
			string.find(passUiSrc, "UiKit.fit", 1, true) ~= nil
				and string.find(passUiSrc, "UiKit.enforce", 1, true) ~= nil
				and string.find(passUiSrc, "UiKit.closeOnB", 1, true) ~= nil,
			"PassUi.client.luau preserves UiKit.fit, UiKit.enforce, and UiKit.closeOnB"
		)
	end
end
