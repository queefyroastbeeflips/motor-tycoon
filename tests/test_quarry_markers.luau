-- The Quarry's marker plan uses both supported ground levels.
local load = newServer({})
local SalvageSpots = load("SalvageSpots")

local quarry
for _, zone in SalvageSpots.ZONES do
	if zone.id == "CrusherQuarry" then
		quarry = zone
		break
	end
end

check(quarry ~= nil, "Quarry has a salvage marker zone")
check(quarry.count == 32, "Quarry keeps its planned salvage marker allocation")
check(table.find(quarry.levels, 0) ~= nil, "Quarry spawns on the rim")
check(table.find(quarry.levels, -48) ~= nil, "Quarry spawns on the pit floor")
