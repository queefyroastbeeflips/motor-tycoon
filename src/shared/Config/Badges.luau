--!strict
-- Badges (docs/LAUNCH_SPECS.md L6, list and names in docs/DETAILS_BOOK.md section 5): our badge keys and their Roblox
-- badge ids. Parker creates each badge in Creator Hub and pastes its id here; until then the id is 0 and the award is
-- skipped without a sound (BadgeAwardService). Data only, plus the lookups that say which event earns which badge.

local Badges = {}

-- key -> Roblox badge id (0 = not created yet).
Badges.IDS = {
	welcome = 0, -- Welcome to Westfield: join once
	first_paycheck = 0, -- First Paycheck: first sale
	wheels = 0, -- Wheels: get your first truck
	tool_time = 0, -- Tool Time: buy your first tool
	open_for_business = 0, -- Open for Business: place your first machine
	tier_1 = 0,
	tier_2 = 0,
	tier_3 = 0,
	tier_4 = 0,
	tier_5 = 0,
	lucky_find = 0, -- first Rare (Update 1, partRarity)
	purple_haze = 0, -- first Epic (Update 1)
	gold_rush = 0, -- first Legendary (Update 1)
	tow_pro = 0, -- first wreck towed onto your Dismantle Bay
	night_shift = 0, -- strip a Night Wreck
	storm_chaser = 0, -- strip a Storm Wreck
	i_believe = 0, -- find the Ghost Car's wreck
	tuned_in = 0, -- find the radio's Abandoned Car
	grave_digger = 0, -- dig up the Buried Cadillac
	barn_finder = 0, -- find the hidden barn
	team_player = 0, -- finish a convoy
	week_warrior = 0, -- 7-day daily streak
	rush_hour = 0, -- strip something during Scrap Rush
	bookworm = 0, -- complete any Codex group
	full_load = 0, -- sell a truck that is 90% full or more
	combo_king = 0, -- reach a x10 strip combo
	sky_high = 0, -- jump 150 studs at the Stunt Park
	last_hauler = 0, -- finish the story (Season 2)
} :: { [string]: number }

-- Onboarding objectives that also earn a badge (ObjectiveService calls this when the objective completes).
Badges.OBJECTIVE = {
	sell = "first_paycheck",
	get_pickup = "wheels",
	buy_tool = "tool_time",
	place_machine = "open_for_business",
} :: { [string]: string }

-- Stripping one of these salvage types earns a badge (SalvageService, on the paying step).
Badges.WRECK = {
	NightWreck = "night_shift",
	StormWreck = "storm_chaser",
	GhostWreck = "i_believe",
	RadioWreck = "tuned_in",
} :: { [string]: string }

-- C107: events from the newer systems that earn a badge key. Until the Roblox id exists the award is kept locally
-- as discoveries["ach_<key>"] so the Codex/badge UI can still show it.
-- Their ids live apart from IDS until the client BadgeHelper has metadata for them (AI_LANES request).
Badges.FEATURE_IDS = {
	rescuer = 0, -- first rescue
	good_neighbour = 0, -- first town reputation rank
	story_start = 0, -- finish any story quest
	skilled = 0, -- first skill rank
	crew_boss = 0, -- hire a yard crew worker
} :: { [string]: number }

Badges.FEATURE = {
	rescue = "rescuer",
	town_rank = "good_neighbour",
	quest_done = "story_start",
	skill_rank = "skilled",
	crew_hired = "crew_boss",
} :: { [string]: string }

local function isUnsetBadgeValue(rawId: unknown): boolean
	if rawId == nil or rawId == 0 then
		return true
	end
	if typeof(rawId) ~= "string" then
		return false
	end
	local trimmed = string.match(rawId, "^%s*(.-)%s*$") or ""
	return trimmed == ""
		or string.match(trimmed, "^0+$") ~= nil
		or string.match(trimmed, "^rbxassetid://0*$") ~= nil
end

function Badges.localKey(key: string): string
	if typeof(key) ~= "string" then
		return "ach_"
	end
	return "ach_" .. key
end

-- Parses a Roblox badge id from a positive finite integer, numeric string, or "rbxassetid://<id>".
-- Returns nil for unset placeholders (nil, 0, "", "0", "rbxassetid://0") or invalid values.
function Badges.parseId(rawId: unknown): number?
	if typeof(rawId) == "number" then
		if
			rawId == rawId
			and rawId ~= math.huge
			and rawId ~= -math.huge
			and rawId > 0
			and math.floor(rawId) == rawId
		then
			return rawId
		end
		return nil
	end
	if typeof(rawId) ~= "string" then
		return nil
	end
	local trimmed = string.match(rawId, "^%s*(.-)%s*$") or ""
	local digits = string.match(trimmed, "^rbxassetid://([1-9]%d*)$")
		or string.match(trimmed, "^([1-9]%d*)$")
	if digits == nil then
		return nil
	end
	local parsed = tonumber(digits)
	if
		parsed ~= nil
		and parsed == parsed
		and parsed ~= math.huge
		and parsed > 0
		and math.floor(parsed) == parsed
	then
		return parsed
	end
	return nil
end

function Badges.isValidAssetId(rawId: unknown): boolean
	return Badges.parseId(rawId) ~= nil
end

function Badges.formatAssetId(rawId: unknown): string?
	local parsed = Badges.parseId(rawId)
	return if parsed ~= nil then "rbxassetid://" .. string.format("%.0f", parsed) else nil
end

-- The Roblox badge id for a key, or nil while it is not created (or the key is unknown).
function Badges.idFor(key: string): number?
	if typeof(key) ~= "string" or key == "" then
		return nil
	end
	local raw: unknown = Badges.IDS[key]
	if raw == nil then
		raw = Badges.FEATURE_IDS[key]
	end
	return Badges.parseId(raw)
end

-- Pre-upload manifest readiness report across core Badges.IDS (28) and Season 1 Badges.FEATURE_IDS (5).
function Badges.readinessSummary(): {
	total: number,
	coreCount: number,
	featureCount: number,
	populated: number,
	missing: { string },
	invalid: { string },
}
	local coreKeys: { string } = {}
	for key in Badges.IDS do
		table.insert(coreKeys, key)
	end
	table.sort(coreKeys)

	local featureKeys: { string } = {}
	for key in Badges.FEATURE_IDS do
		table.insert(featureKeys, key)
	end
	table.sort(featureKeys)

	local populated = 0
	local missing: { string } = {}
	local invalid: { string } = {}

	local function inspect(key: string, raw: unknown)
		if Badges.parseId(raw) ~= nil then
			populated += 1
		elseif isUnsetBadgeValue(raw) then
			table.insert(missing, key)
		else
			table.insert(invalid, key)
		end
	end

	for _, key in coreKeys do
		inspect(key, Badges.IDS[key])
	end
	for _, key in featureKeys do
		inspect(key, Badges.FEATURE_IDS[key])
	end

	return {
		total = #coreKeys + #featureKeys,
		coreCount = #coreKeys,
		featureCount = #featureKeys,
		populated = populated,
		missing = missing,
		invalid = invalid,
	}
end

return Badges
