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

function Contracts.poolForTier(tier: number): { string }
	return if tier >= 1 then POOL_TIER1 else POOL_TIER0
end

-- Allowed quantity range so the contract weighs between MIN_WEIGHT and MAX_WEIGHT.
function Contracts.qtyRange(unitWeight: number): (number, number)
	local lo = math.ceil(Contracts.MIN_WEIGHT / unitWeight)
	local hi = math.max(lo, math.floor(Contracts.MAX_WEIGHT / unitWeight))
	return lo, hi
end

-- reward = ceil(qty * rawValue * mult), mult from 1.3 (lightest) up to 1.6 (heaviest).
function Contracts.reward(rawValue: number, unitWeight: number, qty: number): number
	local span = Contracts.MAX_WEIGHT - Contracts.MIN_WEIGHT
	local fraction = math.clamp((qty * unitWeight - Contracts.MIN_WEIGHT) / span, 0, 1)
	local mult = Contracts.MULT_SMALL + (Contracts.MULT_LARGE - Contracts.MULT_SMALL) * fraction
	return math.ceil(qty * rawValue * mult)
end

return Contracts
