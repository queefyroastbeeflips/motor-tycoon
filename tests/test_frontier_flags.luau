-- X12 (data form): every frontier area is a real region, every region not listed is a launch region, and with the
-- master flag off nothing in the list is open.
local load = newServer({}, nil)
local Regions: any = load("Regions")
local ids: { [string]: boolean } = {}
for _, r in Regions.list do
	ids[r.id] = true
end
for id in Regions.OPEN do
	check(ids[id] == true, "OPEN entry is a real region: " .. id)
	check(Regions.areaOpen(id, false) == false, "closed while frontier flag is off: " .. id)
end
check(Regions.areaOpen("Westfield", false) == true, "launch region always open")
check(Regions.areaOpen("WhiteoutValley", true) == false, "secret area never opens through the flag")
check(Regions.areaOpen("Dustbowl", true) == false, "Dustbowl stays closed until its season")
