--!strict
-- Contract board settings and reward math (pure, shared by server and client).
-- Spec: docs/PLANNER.md item 2. Contracts are per player and not saved in v1.

local Contracts = {}

Contracts.COUNT = 3 -- contracts shown at a time
Contracts.EXPIRY_SECONDS = 1200 -- 20 minutes
Contracts.MIN_WEIGHT = 40 -- total cargo weight of one contract
Contracts.MAX_WEIGHT = 200
Contracts.MULT_SMALL = 1.3 -- reward multiplier over raw value for the smallest contract
Contracts.MULT_LARGE = 1.6 -- and for the largest

local POOL_TIER0 = { "MixedScrap", "SteelSheet", "CopperWire" }
local POOL_TIER1 = { "MixedScrap", "SteelSheet", "CopperWire", "SteelBundle", "CopperBundle" }
local POOL_TIER2 = {
	"MixedScrap",
	"SteelSheet",
	"CopperWire",
	"SteelBundle",
	"CopperBundle",
	"Aluminium",
	"AluminiumBundle",
}

function Contracts.poolForTier(tier: number): { string }
	if tier >= 2 then
		return POOL_TIER2
	end
	return if tier >= 1 then POOL_TIER1 else POOL_TIER0
end

-- Contracts grow with the player (docs/ECONOMY_CHECK.md E6b): the weight range is multiplied by the tier's scale, so a
-- tier 5 contract is a real job for a big truck. The reward multipliers stay, so a contract is a premium, never a jackpot.
Contracts.TIER_SCALE =
	{ [0] = 1, [1] = 4, [2] = 8, [3] = 12, [4] = 16, [5] = 20 } :: { [number]: number }

function Contracts.tierScale(tier: number?): number
	return Contracts.TIER_SCALE[math.clamp(math.floor(tier or 0), 0, 5)] or 1
end

function Contracts.weightRange(tier: number?): (number, number)
	local s = Contracts.tierScale(tier)
	return Contracts.MIN_WEIGHT * s, Contracts.MAX_WEIGHT * s
end

-- Allowed quantity range so the contract weighs inside the tier's weight range.
function Contracts.qtyRange(unitWeight: number, tier: number?): (number, number)
	local minWeight, maxWeight = Contracts.weightRange(tier)
	local lo = math.ceil(minWeight / unitWeight)
	local hi = math.max(lo, math.floor(maxWeight / unitWeight))
	return lo, hi
end

-- reward = ceil(qty * rawValue * mult), mult from 1.3 (lightest) up to 1.6 (heaviest) within the tier's range.
function Contracts.reward(rawValue: number, unitWeight: number, qty: number, tier: number?): number
	local minWeight, maxWeight = Contracts.weightRange(tier)
	local span = maxWeight - minWeight
	local fraction = math.clamp((qty * unitWeight - minWeight) / span, 0, 1)
	local mult = Contracts.MULT_SMALL + (Contracts.MULT_LARGE - Contracts.MULT_SMALL) * fraction
	return math.ceil(qty * rawValue * mult)
end

-- Convoy contracts (planner X): one public order per server that is too heavy for one truck.
Contracts.CONVOY_MIN_WEIGHT = 500
Contracts.CONVOY_MAX_WEIGHT = 900
Contracts.CONVOY_MULT = 1.8 -- reward over raw value when completed
Contracts.CONVOY_PARTIAL = 0.5 -- an expired convoy pays this share of the delivered fraction
Contracts.CONVOY_SECONDS = 1800
Contracts.CONVOY_POOL = { "SteelSheet", "CopperWire", "MixedScrap" }

-- Convoys scale by the rounded average tier of the players in the server (E6b).
function Contracts.convoyWeightRange(averageTier: number?): (number, number)
	local s = Contracts.tierScale(math.floor((averageTier or 0) + 0.5))
	return Contracts.CONVOY_MIN_WEIGHT * s, Contracts.CONVOY_MAX_WEIGHT * s
end

-- Splits `total` money by contributed weight. contributions: { [userId] = weight }.
-- Floors each share and gives the leftover cents to the biggest contributor, so the sum is exact.
function Contracts.convoySplit(
	contributions: { [number]: number },
	total: number
): { [number]: number }
	local sum = 0
	for _, w in contributions do
		sum += w
	end
	local out: { [number]: number } = {}
	if sum <= 0 or total <= 0 then
		return out
	end
	local paid, topId, topW = 0, nil :: number?, -1
	for id, w in contributions do
		local share = math.floor(total * w / sum)
		out[id] = share
		paid += share
		if w > topW then
			topId, topW = id, w
		end
	end
	if topId then
		out[topId] += total - paid
	end
	return out
end

return Contracts
