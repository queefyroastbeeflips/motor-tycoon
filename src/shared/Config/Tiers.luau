--!strict
-- One place to turn saved unlocks (tier_1, tier_2, tier_3 ...) into the player's tier number, so services no longer
-- hard-code "tier_1 + tier_2". The highest tier_N that is set counts, however many tiers Config/Progression defines.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Progression = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Progression")
)

local Tiers = {}

function Tiers.of(unlocks: { [string]: boolean }): number
	local tier = 0
	for _, entry in Progression do
		if unlocks["tier_" .. entry.tier] then
			tier = math.max(tier, entry.tier)
		end
	end
	return tier
end

function Tiers.max(): number
	local top = 0
	for _, entry in Progression do
		top = math.max(top, entry.tier)
	end
	return top
end

return Tiers
