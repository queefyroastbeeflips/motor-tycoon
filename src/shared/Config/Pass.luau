--!strict
-- Season Pass 40-level reward track & mock client state (G19, docs/DESIGN/PASS_AND_DAILIES.md).
-- Cosmetics/sidegrades only; free players earn every core gameplay item and unlock the Season Vehicle via Restore later.
local Pass = {}

Pass.MAX_LEVEL = 40
Pass.SEASON_NAME = "Season 1: Rust & Chrome"
Pass.WEEKLY_XP_CAP = 6000

export type Reward = {
	kind: "coins" | "crate" | "paint" | "skin" | "decor" | "title" | "slot" | "vehicle",
	label: string,
	iconKey: string,
	amount: number?,
}

export type PassTier = {
	level: number,
	xpNeeded: number,
	free: Reward,
	premium: Reward,
}

export type PassState = {
	xp: number,
	level: number,
	weeklyXp: number,
	weeklyCap: number,
	hasPremium: boolean,
	claimedFree: { [number]: boolean },
	claimedPremium: { [number]: boolean },
}

function Pass.xpForLevel(level: number): number
	local lvl = math.max(1, math.floor(level))
	return 500 + (lvl - 1) * 50
end

local FREE_POOL: { Reward } = {
	{ kind = "coins", label = "$350 Scrap Cash", iconKey = "Coins", amount = 350 },
	{ kind = "crate", label = "Parts Crate (Common)", iconKey = "Engine" },
	{ kind = "paint", label = "Primer Charcoal Paint", iconKey = "ChromeTrim" },
	{ kind = "coins", label = "$600 Salvage Bonus", iconKey = "Coins", amount = 600 },
	{ kind = "decor", label = "Yard Oil Drum Set", iconKey = "Bundle" },
	{ kind = "crate", label = "Parts Crate (Uncommon)", iconKey = "Wheel" },
	{ kind = "title", label = "Title: Yard Regular", iconKey = "VintageBadge" },
	{ kind = "coins", label = "$1,200 Fleet Fund", iconKey = "Coins", amount = 1200 },
}

local PREMIUM_POOL: { Reward } = {
	{ kind = "skin", label = "Pass Starter Decal", iconKey = "Hood" },
	{ kind = "crate", label = "Skin Crate (Rare)", iconKey = "SpectralChrome" },
	{ kind = "coins", label = "$500 Hauler Stipend", iconKey = "Coins", amount = 500 },
	{ kind = "decor", label = "Neon Garage Sign", iconKey = "Electrical" },
	{ kind = "slot", label = "+1 Bonus Daily Contract", iconKey = "Bolts" },
	{ kind = "skin", label = "Alloy Turbine Wheels", iconKey = "Wheel" },
	{ kind = "title", label = "Title: Chrome Hauler", iconKey = "VintageBadge" },
	{ kind = "crate", label = "Skin Crate (Epic)", iconKey = "SpectralChrome" },
}

local function buildLevels(): { PassTier }
	local out: { PassTier } = {}
	for lvl = 1, Pass.MAX_LEVEL do
		local freeReward: Reward
		local premReward: Reward
		if lvl == Pass.MAX_LEVEL then
			freeReward = {
				kind = "vehicle",
				label = "Restore Project: Trailblazer",
				iconKey = "Winch",
			}
			premReward = {
				kind = "vehicle",
				label = "Season Truck: Trailblazer Custom",
				iconKey = "Winch",
			}
		else
			freeReward = table.clone(FREE_POOL[((lvl - 1) % #FREE_POOL) + 1])
			premReward = table.clone(PREMIUM_POOL[((lvl - 1) % #PREMIUM_POOL) + 1])
		end
		out[lvl] = {
			level = lvl,
			xpNeeded = Pass.xpForLevel(lvl),
			free = freeReward,
			premium = premReward,
		}
	end
	return out
end

Pass.LEVELS = buildLevels()

-- Client preview mock state until Claude's server PassService replicates PassState.
function Pass.mockState(): PassState
	return {
		xp = 820,
		level = 3,
		weeklyXp = 1920,
		weeklyCap = Pass.WEEKLY_XP_CAP,
		hasPremium = false,
		claimedFree = { [1] = true },
		claimedPremium = {},
	}
end

function Pass.xpRatio(level: number, xpInLevel: number): number
	local needed = Pass.xpForLevel(level)
	if needed <= 0 then
		return 0
	end
	return math.clamp(xpInLevel / needed, 0, 1)
end

function Pass.canClaim(state: PassState, level: number, track: "free" | "premium"): boolean
	if level < 1 or level > Pass.MAX_LEVEL or level > state.level then
		return false
	end
	if track == "free" then
		return state.claimedFree[level] ~= true
	end
	return state.hasPremium == true and state.claimedPremium[level] ~= true
end

function Pass.unclaimedCount(state: PassState): number
	local count = 0
	for lvl = 1, math.min(state.level, Pass.MAX_LEVEL) do
		if Pass.canClaim(state, lvl, "free") then
			count += 1
		end
		if Pass.canClaim(state, lvl, "premium") then
			count += 1
		end
	end
	return count
end

return Pass
