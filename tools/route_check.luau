-- Paste into the Studio command bar. Checks Config/PartRoutes, prints PASS or FAIL lines.
local C = require(game.ReplicatedStorage.Shared.Config.PartCatalog)
local R = require(game.ReplicatedStorage.Shared.Config.PartRoutes)
local fails = 0
local function check(ok, name)
	if not ok then
		fails += 1
		warn("[RouteCheck] FAIL " .. name)
	end
end
for id, part in C.byId do
	local ratio = R.refineValue(id) / part.baseValue
	check(R.YIELDS[id] ~= nil, id .. " has no yields")
	check(ratio >= 1.1 and ratio <= 1.6, id .. " refine/base " .. ratio)
	for rarity = 1, 5 do
		for condition = 1, 4 do
			local row = R.row(id, rarity, condition)
			check(row ~= nil and row.sell == C.value(id, rarity, condition), id .. " sell matches catalog")
		end
	end
end
check(R.row("nope", 1, 1) == nil, "unknown part gives no row")
check(#R.neededFor("sedan_engine", 1, 1) == 0, "rusty common engine fits nothing")
check(table.find(R.neededFor("sedan_engine", 3, 3), "Heavy winch") ~= nil, "rare engine opens heavy winch")
check(table.find(R.neededFor("sedan_door", 1, 1), "Build door") ~= nil, "door builds a door")
print(string.format("[RouteCheck] done, %d failures", fails))
