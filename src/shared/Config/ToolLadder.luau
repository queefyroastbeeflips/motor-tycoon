--!strict
-- The stripping tool ladder: your best owned tool sets how fast you strip and how much a wreck gives. Hands are
-- the start. Each rung needs a tier, so there is always a next tool to save for. All numbers are TEST VALUES.
-- Effects are applied on the server (SalvageService) from saved ownership.

export type Rung = {
	id: string,
	stepsOff: number, -- dismantle steps saved on wrecks and appliances (never below MIN_STEPS)
	yield: number, -- multiplier on common materials (rare finds are never scaled)
}

local ToolLadder = {}

ToolLadder.MIN_STEPS = 2

-- Lowest to highest. The shop entries are in Config/Shops (Miller's Hardware).
ToolLadder.RUNGS = {
	{ id = "CuttingTorch", stepsOff = 1, yield = 1 },
	{ id = "PlasmaCutter", stepsOff = 1, yield = 1.25 },
	{ id = "HydraulicShear", stepsOff = 2, yield = 1.5 },
	{ id = "DemolitionRig", stepsOff = 2, yield = 2 },
	{ id = "IndustrialShredder", stepsOff = 3, yield = 3 },
	{ id = "WreckingCrane", stepsOff = 3, yield = 4.5 },
} :: { Rung }

local HANDS: Rung = { id = "", stepsOff = 0, yield = 1 }

-- The best rung owned, or bare hands.
function ToolLadder.best(unlocks: { [string]: boolean }): Rung
	local best = HANDS
	for _, rung in ToolLadder.RUNGS do
		if unlocks["owned_" .. rung.id] then
			best = rung
		end
	end
	return best
end

function ToolLadder.isRung(itemId: string): boolean
	for _, rung in ToolLadder.RUNGS do
		if rung.id == itemId then
			return true
		end
	end
	return false
end

-- Steps needed for an object that takes `steps` with bare hands.
function ToolLadder.steps(rung: Rung, steps: number): number
	return math.max(ToolLadder.MIN_STEPS, steps - rung.stepsOff)
end

return ToolLadder
