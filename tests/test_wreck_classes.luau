-- V2-14: every class has parts with a value, a weight a player can lift, shred yields and a cube.
local load = newServer({}, nil)
local Catalog, Routes = load("PartCatalog"), load("PartRoutes")

-- PARTS doc section 4 base totals (the doc's own per-part numbers; its totals column is rounded up).
local totals = {
	Compact = 47,
	Sedan = 70,
	SUV = 104,
	Van = 101,
	Pickup = 104,
	Bus = 218,
	Classic = 320,
	Industrial = 186,
}
for class, want in totals do
	local def = Catalog.CLASSES[class]
	check(def ~= nil, class .. " exists")
	local sum = 0
	for _, id in def.parts do
		local part = Catalog.byId[id]
		check(part ~= nil, "known part " .. id)
		sum += part.baseValue
		check(part.weight <= 40, id .. " can be lifted")
		check(Catalog.classOf(id) == class, id .. " belongs to " .. class)
		local ratio = Routes.refineValue(id) / part.baseValue
		check(ratio >= 0.8 and ratio <= 1.7, id .. " refine ratio " .. ratio)
		check(Routes.row(id, 1, 3) ~= nil, id .. " has a row")
	end
	check(sum == want, class .. " base total " .. sum)
	check(#def.parts <= 12, class .. " fits the loose part cap")
	check(def.steps >= 3 and def.steps <= 7, class .. " steps")
	local cube = "cube_" .. string.lower(class)
	check(Catalog.byId[cube] ~= nil and Catalog.classOf(cube) == class, cube)
end
check(Catalog.classOf("nothing") == nil, "unknown id has no class")
check(Routes.neededFor("van_door", 1, 3)[1] == "Restore Van", "van restore")

Random = {
	new = function()
		return {
			NextNumber = function()
				return 0
			end,
		}
	end,
}
local flags = { wreckClasses = false, partRarity = true, physicalParts = true }
local server = newServer({
	Flags = {
		enabled = function(name)
			return flags[name]
		end,
	},
}, nil)
local Service, Classes = server("WreckClassService"), server("WreckClasses")
check(Classes.pick(0) == "Compact" and Classes.pick(0.999999) == "Industrial", "pick ends")
local seen = {}
for i = 0, 999 do
	seen[Classes.pick(i / 1000)] = true
end
for _, class in Classes.ORDER do
	check(seen[class], class .. " can be picked")
	check(Catalog.CLASSES[class] ~= nil, class .. " has parts")
end
check(seen.Classic == nil, "Classic never spawns on the road")

local attributes = { WreckClass = "Bus" }
local wreck = {
	GetAttribute = function(_, name)
		return attributes[name]
	end,
}
check(Service.classOf(wreck) == nil and Service.stages(wreck) == nil, "off does nothing")
flags.wreckClasses = true
check(Service.classOf(wreck) == "Bus" and Service.stages(wreck) == 7, "bus takes seven steps")
check(Service.towLoad(wreck) == 0.9, "bus is the heaviest tow")
flags.physicalParts = false
check(Service.classOf(wreck) == nil, "needs physical parts")
