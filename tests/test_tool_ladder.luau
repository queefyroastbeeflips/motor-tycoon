-- The stripping tool ladder: best owned tool wins, steps never go below the minimum, every rung is sold and in tools.
local load = newServer({}, nil)
local Ladder, Tools, Shops = load("ToolLadder"), load("Tools"), load("Shops")

check(Ladder.best({}).stepsOff == 0 and Ladder.best({}).yield == 1, "hands are the start")
check(Ladder.best({ owned_CuttingTorch = true }).id == "CuttingTorch", "torch alone")
check(
	Ladder.best({ owned_CuttingTorch = true, owned_HydraulicShear = true }).id == "HydraulicShear",
	"best tool wins, not the first"
)
check(Ladder.best({ owned_WreckingCrane = true }).yield == 4.5, "top rung")
check(Ladder.steps(Ladder.best({}), 4) == 4, "hands keep every step")
check(Ladder.steps(Ladder.best({ owned_HydraulicShear = true }), 4) == 2, "shear saves two steps")
check(Ladder.steps(Ladder.best({ owned_DemolitionRig = true }), 3) == 2, "never below the minimum")

local last = 0
for _, rung in Ladder.RUNGS do
	check(Tools[rung.id] ~= nil, rung.id .. " is a tool")
	check(rung.yield >= last, rung.id .. " is no weaker than the rung below")
	last = rung.yield
end

local sold = {}
for _, shop in Shops do
	for _, item in shop.items do
		if Ladder.isRung(item.itemId) then
			sold[item.itemId] = item
		end
	end
end
local tierBefore, priceBefore = -1, -1
for _, rung in Ladder.RUNGS do
	local item = sold[rung.id]
	check(item ~= nil, rung.id .. " is for sale")
	if item then
		local tier = item.unlockTier or 0
		check(tier >= tierBefore, rung.id .. " needs the same tier or higher than the rung below")
		check(item.price > priceBefore, rung.id .. " costs more than the rung below")
		tierBefore, priceBefore = tier, item.price
	end
end
