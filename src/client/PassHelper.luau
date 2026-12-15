--!strict
-- Pure Season Pass reward track progress, tier state classification, and presentation helpers (G51).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Pass = require(Shared:WaitForChild("Config"):WaitForChild("Pass"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

export type TierState = "claimed" | "claimable" | "next" | "locked"

export type LevelLike = {
	level: number,
	xpNeeded: number,
}

export type PassProgress = {
	tier: number,
	maxTier: number,
	xpIntoTier: number,
	xpNeeded: number,
	ratio: number,
	tierRatio: number,
	points: number,
	totalPoints: number,
	isMax: boolean,
}

export type TierDisplay = {
	state: TierState,
	label: string,
	accent: Color3,
	buttonBg: Color3,
	buttonTextColor: Color3,
	cardBg: Color3,
	labelColor: Color3,
	interactable: boolean,
	strokeTransparency: number,
	dimIcon: boolean,
}

local PassHelper = {}

-- Computes current tier (0..#levels), XP into current tier, XP needed for next tier, and clamped [0, 1] overall ratio.
function PassHelper.progressForPoints(points: number, levels: { LevelLike }?): PassProgress
	local source: { LevelLike } = if levels ~= nil then levels else Pass.LEVELS :: any
	if #source == 0 then
		return {
			tier = 0,
			maxTier = 0,
			xpIntoTier = 0,
			xpNeeded = 0,
			ratio = 0,
			tierRatio = 0,
			points = 0,
			totalPoints = 0,
			isMax = false,
		}
	end

	local totalPoints = 0
	for _, entry in source do
		totalPoints += math.max(0, entry.xpNeeded)
	end

	local safePoints = 0
	if typeof(points) == "number" and points == points and points > 0 then
		if points == math.huge then
			safePoints = totalPoints
		else
			safePoints = points
		end
	end

	local remaining = safePoints
	local currentTier = 0
	local xpIntoTier = 0
	local xpNeeded = math.max(1, source[1].xpNeeded)
	local isMax = false

	for idx, entry in source do
		local cost = math.max(0, entry.xpNeeded)
		if remaining >= cost then
			remaining -= cost
			currentTier = if typeof(entry.level) == "number" then entry.level else idx
			if idx == #source then
				isMax = true
				xpIntoTier = cost
				xpNeeded = cost
			end
		else
			xpIntoTier = remaining
			xpNeeded = math.max(1, cost)
			break
		end
	end

	local ratio = 0
	if safePoints > 0 then
		if isMax or totalPoints <= 0 then
			ratio = 1
		else
			ratio = math.clamp(safePoints / totalPoints, 0, 1)
		end
	end

	local tierRatio = if isMax then 1 else math.clamp(xpIntoTier / math.max(1, xpNeeded), 0, 1)

	local maxEntry = source[#source]
	local maxTier = if typeof(maxEntry.level) == "number" then maxEntry.level else #source

	return {
		tier = currentTier,
		maxTier = maxTier,
		xpIntoTier = xpIntoTier,
		xpNeeded = xpNeeded,
		ratio = ratio,
		tierRatio = tierRatio,
		points = safePoints,
		totalPoints = totalPoints,
		isMax = isMax,
	}
end

-- Converts a PassState (level + xp in current tier) into cumulative Season Pass points for progressForPoints.
function PassHelper.pointsForState(level: number, xpInTier: number, levels: { LevelLike }?): number
	local source: { LevelLike } = if levels ~= nil then levels else Pass.LEVELS :: any
	if #source == 0 then
		return 0
	end
	local safeLevel = if typeof(level) == "number" and level == level
		then math.clamp(math.floor(level), 0, #source)
		else 0
	local total = 0
	for idx = 1, safeLevel do
		total += math.max(0, source[idx].xpNeeded)
	end
	if safeLevel >= #source then
		return total
	end
	local nextCost = math.max(1, source[safeLevel + 1].xpNeeded)
	local safeXp = if typeof(xpInTier) == "number"
			and xpInTier == xpInTier
			and xpInTier > 0
		then math.min(xpInTier, math.max(0, nextCost - 1))
		else 0
	return total + safeXp
end

-- Classifies a single reward slot into "claimed", "claimable", "next", or "locked".
function PassHelper.tierState(
	tierLevel: number,
	unlockedTier: number,
	claimed: boolean,
	hasPremium: boolean,
	isPremiumReward: boolean
): TierState
	if claimed then
		return "claimed"
	end
	local trackAllowed = not isPremiumReward or hasPremium
	if tierLevel >= 1 and tierLevel <= unlockedTier and trackAllowed then
		return "claimable"
	end
	if tierLevel >= 1 and tierLevel == unlockedTier + 1 and trackAllowed then
		return "next"
	end
	return "locked"
end

-- Returns localized label, UiKit.PALETTE accent/surface colors, and button interactability for a reward slot.
function PassHelper.tierDisplay(state: string, isPremium: boolean?): TierDisplay
	local P = UiKit.PALETTE
	local premium = isPremium == true
	if state == "claimed" then
		return {
			state = "claimed",
			label = Strings.t("DONE"),
			accent = P.SUCCESS_TEXT,
			buttonBg = P.DISABLED,
			buttonTextColor = P.TEXT,
			cardBg = P.ROW_ALT,
			labelColor = P.MUTED,
			interactable = false,
			strokeTransparency = 0.4,
			dimIcon = false,
		}
	elseif state == "claimable" then
		return {
			state = "claimable",
			label = Strings.t("AUCTION_COLLECT"),
			accent = if premium then P.GOLD else P.GREEN,
			buttonBg = P.GREEN,
			buttonTextColor = P.TEXT,
			cardBg = P.ROW_ACTIVE,
			labelColor = P.TEXT,
			interactable = true,
			strokeTransparency = 0.1,
			dimIcon = false,
		}
	elseif state == "next" then
		return {
			state = "next",
			label = Strings.t("NEXT"),
			accent = if premium then P.AMBER else P.BLUE,
			buttonBg = P.ROW_ACTIVE,
			buttonTextColor = if premium then P.GOLD else P.INFO_TEXT,
			cardBg = P.ROW_ACTIVE,
			labelColor = P.TEXT,
			interactable = false,
			strokeTransparency = 0.15,
			dimIcon = false,
		}
	end
	return {
		state = "locked",
		label = Strings.t("LOCKED"),
		accent = P.DISABLED,
		buttonBg = P.DISABLED,
		buttonTextColor = P.MUTED,
		cardBg = P.CARD,
		labelColor = P.MUTED,
		interactable = false,
		strokeTransparency = 0.6,
		dimIcon = true,
	}
end

return PassHelper
