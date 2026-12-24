--!strict
-- Pure badge metadata, progress calculation, silhouette/gold visual descriptors, empty/error state descriptors,
-- responsive grid metrics, and earned-toast payloads for StatsUi (G32).
-- Covers every key in Config/Badges.IDS and pairs each entry with its asset file under assets/ui/badges/.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Badges = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Badges") :: ModuleScript
) :: any

export type BadgeMeta = {
	key: string,
	order: number,
	title: string,
	category: string,
	description: string,
	statKey: string,
	target: number,
	tag: string,
	assetFile: string,
	rbxassetid: string,
}

export type BadgeProgress = {
	key: string,
	progress: number,
	earned: boolean,
	current: number,
	target: number,
	label: string,
}

export type BadgeVisual = {
	earned: boolean,
	imageRgb: { number },
	imageColor: Color3,
	imageTransparency: number,
	frameRgb: { number },
	frameColor: Color3,
	cardRgb: { number },
	cardColor: Color3,
	barRgb: { number },
	barColor: Color3,
	titleRgb: { number },
	titleColor: Color3,
	borderThickness: number,
	borderTransparency: number,
	showLock: boolean,
	lockText: string,
	statusText: string,
}

export type StateDescriptor = {
	title: string,
	detail: string,
	showRetry: boolean,
	retryLabel: string,
	tone: string,
}

export type ToastPayload = {
	key: string,
	known: boolean,
	badgeTitle: string,
	title: string,
	subtitle: string,
	category: string,
	description: string,
	assetFile: string,
	rbxassetid: string,
	tag: string,
}

export type GridMetrics = {
	columns: number,
	cellHeight: number,
	padding: number,
}

local BadgeHelper = {}

local function rgb(r: number, g: number, b: number): ({ number }, Color3)
	return { r, g, b }, Color3.fromRGB(r, g, b)
end

local function isFinite(n: unknown): boolean
	return typeof(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

local function trim(text: string): string
	return (string.gsub(text, "^%s*(.-)%s*$", "%1"))
end

local function makeBadge(
	order: number,
	key: string,
	title: string,
	category: string,
	description: string,
	statKey: string,
	target: number,
	tag: string
): BadgeMeta
	return {
		key = key,
		order = order,
		title = title,
		category = category,
		description = description,
		statKey = statKey,
		target = math.max(1, target),
		tag = tag,
		assetFile = "assets/ui/badges/badge_" .. key .. ".png",
		rbxassetid = "", -- Parker fills "rbxassetid://..." once assets/ui/badges/badge_<key>.png is uploaded
	}
end

local ORDERED_LIST: { BadgeMeta } = {
	makeBadge(
		1,
		"welcome",
		"Welcome to Westfield",
		"Starter",
		"Join Westfield Salvage for the first time.",
		"welcome",
		1,
		"WL"
	),
	makeBadge(
		2,
		"first_paycheck",
		"First Paycheck",
		"Starter",
		"Complete your first scrap sale.",
		"earned",
		1,
		"$1"
	),
	makeBadge(3, "wheels", "Wheels", "Starter", "Get your first pickup truck.", "wheels", 1, "TRK"),
	makeBadge(
		4,
		"tool_time",
		"Tool Time",
		"Starter",
		"Buy your first salvage tool.",
		"tool_time",
		1,
		"TOL"
	),
	makeBadge(
		5,
		"open_for_business",
		"Open for Business",
		"Starter",
		"Place your first yard machine.",
		"open_for_business",
		1,
		"MCH"
	),
	makeBadge(6, "tier_1", "Tier 1", "Progression", "Reach Yard Tier 1.", "tier", 1, "T1"),
	makeBadge(7, "tier_2", "Tier 2", "Progression", "Reach Yard Tier 2.", "tier", 2, "T2"),
	makeBadge(8, "tier_3", "Tier 3", "Progression", "Reach Yard Tier 3.", "tier", 3, "T3"),
	makeBadge(9, "tier_4", "Tier 4", "Progression", "Reach Yard Tier 4.", "tier", 4, "T4"),
	makeBadge(10, "tier_5", "Tier 5", "Progression", "Reach Yard Tier 5.", "tier", 5, "T5"),
	makeBadge(
		11,
		"lucky_find",
		"Lucky Find",
		"Finds",
		"Discover your first Rare part.",
		"lucky_find",
		1,
		"RAR"
	),
	makeBadge(
		12,
		"purple_haze",
		"Purple Haze",
		"Finds",
		"Discover your first Epic part.",
		"purple_haze",
		1,
		"EPC"
	),
	makeBadge(
		13,
		"gold_rush",
		"Gold Rush",
		"Finds",
		"Discover your first Legendary part.",
		"gold_rush",
		1,
		"LGD"
	),
	makeBadge(
		14,
		"tow_pro",
		"Tow Pro",
		"Salvage",
		"Tow a wreck onto your Dismantle Bay.",
		"tow_pro",
		1,
		"TOW"
	),
	makeBadge(
		15,
		"night_shift",
		"Night Shift",
		"Salvage",
		"Strip a Night Wreck.",
		"night_shift",
		1,
		"NGT"
	),
	makeBadge(
		16,
		"storm_chaser",
		"Storm Chaser",
		"Salvage",
		"Strip a Storm Wreck.",
		"storm_chaser",
		1,
		"STM"
	),
	makeBadge(
		17,
		"i_believe",
		"I Believe",
		"Secrets",
		"Find the Ghost Car's wreck.",
		"i_believe",
		1,
		"GHO"
	),
	makeBadge(
		18,
		"tuned_in",
		"Tuned In",
		"Secrets",
		"Find the radio's Abandoned Car.",
		"tuned_in",
		1,
		"RAD"
	),
	makeBadge(
		19,
		"grave_digger",
		"Grave Digger",
		"Secrets",
		"Dig up the Buried Cadillac.",
		"grave_digger",
		1,
		"DIG"
	),
	makeBadge(
		20,
		"barn_finder",
		"Barn Finder",
		"Secrets",
		"Find the hidden barn.",
		"barn_finder",
		1,
		"BRN"
	),
	makeBadge(
		21,
		"team_player",
		"Team Player",
		"Milestones",
		"Finish a convoy delivery.",
		"team_player",
		1,
		"CNV"
	),
	makeBadge(
		22,
		"week_warrior",
		"Week Warrior",
		"Milestones",
		"Reach a 7-day daily streak.",
		"bestStreak",
		7,
		"7D"
	),
	makeBadge(
		23,
		"rush_hour",
		"Rush Hour",
		"Milestones",
		"Strip salvage during Scrap Rush.",
		"rush_hour",
		1,
		"RSH"
	),
	makeBadge(
		24,
		"bookworm",
		"Bookworm",
		"Milestones",
		"Complete any Codex group.",
		"bookworm",
		1,
		"CDX"
	),
	makeBadge(
		25,
		"full_load",
		"Full Load",
		"Milestones",
		"Sell a truck that is 90% full or more.",
		"full_load",
		1,
		"90%"
	),
	makeBadge(
		26,
		"combo_king",
		"Combo King",
		"Milestones",
		"Reach a x10 strip combo.",
		"bestCombo",
		10,
		"x10"
	),
	makeBadge(
		27,
		"sky_high",
		"Sky High",
		"Milestones",
		"Jump 150 studs at the Stunt Park.",
		"bestJump",
		150,
		"150"
	),
	makeBadge(
		28,
		"last_hauler",
		"Last Hauler",
		"Milestones",
		"Finish the story (Season 2).",
		"last_hauler",
		1,
		"END"
	),
	makeBadge(
		29,
		"rescuer",
		"First Rescue",
		"Season 1",
		"Rescue a stuck truck with the winch.",
		"rescues",
		1,
		"RES"
	),
	makeBadge(
		30,
		"good_neighbour",
		"Good Neighbour",
		"Season 1",
		"Reach your first town reputation rank.",
		"good_neighbour",
		1,
		"NBR"
	),
	makeBadge(
		31,
		"story_start",
		"Story Starter",
		"Season 1",
		"Complete your first story quest.",
		"story_start",
		1,
		"QST"
	),
	makeBadge(
		32,
		"skilled",
		"Skilled Hand",
		"Season 1",
		"Reach Rank 1 in any yard skill.",
		"skilled",
		1,
		"SKL"
	),
	makeBadge(
		33,
		"crew_boss",
		"Crew Boss",
		"Season 1",
		"Hire your first yard crew member.",
		"crew_boss",
		1,
		"CRW"
	),
}

BadgeHelper.META = {} :: { [string]: BadgeMeta }
BadgeHelper.ORDER = {} :: { string }

for _, meta in ORDERED_LIST do
	BadgeHelper.META[meta.key] = meta
	table.insert(BadgeHelper.ORDER, meta.key)
end

local earnedImgRgb, earnedImgColor = rgb(255, 255, 255)
local earnedFrameRgb, earnedFrameColor = rgb(255, 205, 60)
local earnedCardRgb, earnedCardColor = rgb(42, 48, 62)
local earnedBarRgb, earnedBarColor = rgb(255, 205, 60)
local earnedTitleRgb, earnedTitleColor = rgb(246, 246, 240)

local lockedImgRgb, lockedImgColor = rgb(18, 20, 26)
local lockedFrameRgb, lockedFrameColor = rgb(58, 64, 78)
local lockedCardRgb, lockedCardColor = rgb(28, 32, 42)
local lockedBarRgb, lockedBarColor = rgb(60, 110, 170)
local lockedTitleRgb, lockedTitleColor = rgb(165, 172, 186)

BadgeHelper.VISUAL = {
	EARNED = {
		earned = true,
		imageRgb = earnedImgRgb,
		imageColor = earnedImgColor,
		imageTransparency = 0,
		frameRgb = earnedFrameRgb,
		frameColor = earnedFrameColor,
		cardRgb = earnedCardRgb,
		cardColor = earnedCardColor,
		barRgb = earnedBarRgb,
		barColor = earnedBarColor,
		titleRgb = earnedTitleRgb,
		titleColor = earnedTitleColor,
		borderThickness = 2,
		borderTransparency = 0.1,
		showLock = false,
		lockText = "",
		statusText = "Earned",
	} :: BadgeVisual,
	LOCKED = {
		earned = false,
		imageRgb = lockedImgRgb,
		imageColor = lockedImgColor,
		imageTransparency = 0.38,
		frameRgb = lockedFrameRgb,
		frameColor = lockedFrameColor,
		cardRgb = lockedCardRgb,
		cardColor = lockedCardColor,
		barRgb = lockedBarRgb,
		barColor = lockedBarColor,
		titleRgb = lockedTitleRgb,
		titleColor = lockedTitleColor,
		borderThickness = 1,
		borderTransparency = 0.45,
		showLock = true,
		lockText = "LOCKED",
		statusText = "Locked",
	} :: BadgeVisual,
}

-- Map TitleState earned titles to matching badge keys so existing server TitleState drives badge progress cleanly.
local TITLE_TO_BADGE: { [string]: string } = {
	hauler = "tow_pro",
	nightowl = "night_shift",
	stormchaser = "storm_chaser",
	believer = "i_believe",
	wired = "tuned_in",
	gravedigger = "grave_digger",
	regular = "week_warrior",
}

function BadgeHelper.get(key: string): BadgeMeta?
	if typeof(key) ~= "string" then
		return nil
	end
	return BadgeHelper.META[key]
end

function BadgeHelper.list(): { BadgeMeta }
	local out: { BadgeMeta } = {}
	for _, meta in ORDERED_LIST do
		table.insert(out, meta)
	end
	return out
end

-- Verifies every entry in Config/Badges.IDS and FEATURE_IDS has metadata in BadgeHelper.META (and no unknown extras).
function BadgeHelper.hasFullCoverage(): (boolean, string?)
	for key in Badges.IDS do
		if BadgeHelper.META[key] == nil then
			return false, "missing metadata for " .. tostring(key)
		end
	end
	if typeof(Badges.FEATURE_IDS) == "table" then
		for key in Badges.FEATURE_IDS do
			if BadgeHelper.META[key] == nil then
				return false, "missing metadata for " .. tostring(key)
			end
		end
	end
	for key in BadgeHelper.META do
		local inIds = Badges.IDS[key] ~= nil
		local inFeature = typeof(Badges.FEATURE_IDS) == "table" and Badges.FEATURE_IDS[key] ~= nil
		if not inIds and not inFeature then
			return false, "extra metadata not in Badges.IDS: " .. tostring(key)
		end
	end
	return true, nil
end

local function hasExplicitEarnedFlag(key: string, stats: { [string]: any }): boolean
	if stats[key] == true then
		return true
	end
	if typeof(stats.badges) == "table" and stats.badges[key] == true then
		return true
	end
	if typeof(stats.earnedBadges) == "table" and stats.earnedBadges[key] == true then
		return true
	end
	if typeof(stats.unlocks) == "table" and stats.unlocks[key] == true then
		return true
	end
	if typeof(stats.discoveries) == "table" and stats.discoveries["ach_" .. key] == true then
		return true
	end
	return false
end

-- Calculates clamped 0..1 progress for a badge key against a stats/state table.
function BadgeHelper.progressFor(key: string, stats: any): number
	local meta = BadgeHelper.get(key)
	if not meta or typeof(stats) ~= "table" then
		return 0
	end
	if hasExplicitEarnedFlag(key, stats) then
		return 1
	end
	local raw = stats[meta.statKey]
	if raw == nil then
		raw = stats[key]
	end
	if typeof(raw) == "boolean" then
		return if raw then 1 else 0
	end
	if isFinite(raw) then
		return math.clamp((raw :: number) / meta.target, 0, 1)
	end
	return 0
end

function BadgeHelper.isEarned(key: string, stats: any): boolean
	return BadgeHelper.progressFor(key, stats) >= 1
end

function BadgeHelper.progressDetail(key: string, stats: any): BadgeProgress
	local meta = BadgeHelper.get(key)
	if not meta then
		return {
			key = tostring(key or ""),
			progress = 0,
			earned = false,
			current = 0,
			target = 1,
			label = "0 / 1",
		}
	end
	local progress = BadgeHelper.progressFor(key, stats)
	local earned = progress >= 1
	local current = 0
	if earned then
		current = meta.target
	elseif typeof(stats) == "table" then
		local raw = stats[meta.statKey]
		if raw == nil then
			raw = stats[key]
		end
		if isFinite(raw) then
			current = math.floor(math.clamp(raw :: number, 0, meta.target))
		end
	end
	local label = if earned then "Earned" else string.format("%d / %d", current, meta.target)
	return {
		key = meta.key,
		progress = progress,
		earned = earned,
		current = current,
		target = meta.target,
		label = label,
	}
end

function BadgeHelper.countEarned(stats: any): (number, number)
	local earned = 0
	for _, key in BadgeHelper.ORDER do
		if BadgeHelper.isEarned(key, stats) then
			earned += 1
		end
	end
	return earned, #BadgeHelper.ORDER
end

function BadgeHelper.visualFor(earned: boolean): BadgeVisual
	return if earned then BadgeHelper.VISUAL.EARNED else BadgeHelper.VISUAL.LOCKED
end

function BadgeHelper.emptyState(kind: string?): StateDescriptor
	if kind == "loading" then
		return {
			title = "Loading badges...",
			detail = "Fetching your yard stats and badge progress.",
			showRetry = false,
			retryLabel = "Retry",
			tone = "muted",
		}
	elseif kind == "no_earned" then
		return {
			title = "No badges earned yet",
			detail = "Salvage wrecks, reach higher tiers, and explore to unlock your first badge.",
			showRetry = false,
			retryLabel = "Retry",
			tone = "muted",
		}
	end
	return {
		title = "No badges to display",
		detail = "Badge data is not available yet. Tap Retry to refresh.",
		showRetry = true,
		retryLabel = "Retry",
		tone = "muted",
	}
end

function BadgeHelper.errorState(message: string?): StateDescriptor
	local clean = if typeof(message) == "string" then trim(message) else ""
	if clean == "" then
		clean = "Could not load badges. Check connection and try again."
	elseif string.sub(clean, 1, 6) == "Error:" then
		clean = trim(string.sub(clean, 7))
	end
	return {
		title = "Could not load badges",
		detail = "Error: " .. clean,
		showRetry = true,
		retryLabel = "Retry",
		tone = "error",
	}
end

function BadgeHelper.earnedToast(key: string): ToastPayload
	local meta = BadgeHelper.get(key)
	if not meta then
		return {
			key = if typeof(key) == "string" then key else "",
			known = false,
			badgeTitle = "Badge",
			title = "Badge Earned!",
			subtitle = "New badge unlocked!",
			category = "General",
			description = "New badge unlocked!",
			assetFile = "",
			rbxassetid = "",
			tag = "BDG",
		}
	end
	return {
		key = meta.key,
		known = true,
		badgeTitle = meta.title,
		title = "Badge Earned!",
		subtitle = meta.title .. " - " .. meta.description,
		category = meta.category,
		description = meta.description,
		assetFile = meta.assetFile,
		rbxassetid = meta.rbxassetid,
		tag = meta.tag,
	}
end

function BadgeHelper.gridMetrics(viewportWidth: number): GridMetrics
	local width = if isFinite(viewportWidth) and viewportWidth > 0 then viewportWidth else 1280
	if width <= 680 then
		return {
			columns = 2,
			cellHeight = 132,
			padding = 6,
		}
	end
	return {
		columns = 3,
		cellHeight = 136,
		padding = 8,
	}
end

-- Builds a unified stats table from TitleState + optional client attribute flags + GoalIndex.
function BadgeHelper.buildStats(
	titleState: any?,
	attrBadges: { [string]: boolean }?,
	goalIndex: number?
): { [string]: any }
	local out: { [string]: any } = {
		badges = {},
	}
	if typeof(titleState) == "table" then
		out.earned = titleState.earned or 0
		out.stripped = titleState.stripped or 0
		out.contracts = titleState.contracts or 0
		out.codex = titleState.codex or 0
		out.tier = titleState.tier or 0
		out.bestStreak = titleState.bestStreak or 0
		out.bestJump = titleState.bestJump or 0
		out.bestSale = titleState.bestSale or 0
		out.bestCombo = titleState.bestCombo or 0
		out.rescues = titleState.rescues or 0
		out.welcome = true

		if typeof(titleState.badges) == "table" then
			for k, v in titleState.badges do
				if v == true then
					out.badges[k] = true
				end
			end
		end
		if typeof(titleState.discoveries) == "table" then
			for k, v in titleState.discoveries do
				if v == true and typeof(k) == "string" and string.sub(k, 1, 4) == "ach_" then
					out.badges[string.sub(k, 5)] = true
				end
			end
		end
		if typeof(titleState.titles) == "table" then
			for _, t in titleState.titles do
				if typeof(t) == "table" and t.earned == true and typeof(t.id) == "string" then
					local badgeKey = TITLE_TO_BADGE[t.id]
					if badgeKey then
						out.badges[badgeKey] = true
					end
				end
			end
		end
	end
	if typeof(attrBadges) == "table" then
		for k, v in attrBadges do
			if v == true then
				out.badges[k] = true
			end
		end
	end
	-- Objective order in Config/Objectives: 3=sell, 4=get_pickup, 7=buy_tool, 10=place_machine.
	if isFinite(goalIndex) then
		local idx = goalIndex :: number
		if idx > 3 then
			out.badges.first_paycheck = true
		end
		if idx > 4 then
			out.badges.wheels = true
		end
		if idx > 7 then
			out.badges.tool_time = true
		end
		if idx > 10 then
			out.badges.open_for_business = true
		end
	end
	return out
end

-- Returns ordered badge keys that are earned under `nextStats` and were not in `knownEarned`.
function BadgeHelper.newlyEarned(knownEarned: { [string]: boolean }, nextStats: any): { string }
	local gained: { string } = {}
	for _, key in BadgeHelper.ORDER do
		if not knownEarned[key] and BadgeHelper.isEarned(key, nextStats) then
			table.insert(gained, key)
		end
	end
	return gained
end

return BadgeHelper
