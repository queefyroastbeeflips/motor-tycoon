-- X13 (data half): the salvage spot zone list is consistent with the regions and the region economy. Markers are
-- placed in Studio, so counts there are checked by MapAudit; this holds the plan.
local load = newServer({}, nil)
local Spots: any = load("SalvageSpots")
local Regions: any = load("Regions")
local seeds: { [number]: boolean } = {}
local ids: { [string]: boolean } = {}
for _, r in Regions.list do
	ids[r.id] = true
end
local total = 0
for _, z in Spots.ZONES do
	check(
		z.id == "OpenCountry" or z.id == "LakeRust" or ids[z.id] == true,
		"zone is a real region: " .. tostring(z.id)
	)
	check(z.count > 0, "zone has spots: " .. z.id)
	check(z.wreckShare >= 0 and z.wreckShare <= 1, "wreck share in 0..1: " .. z.id)
	check(seeds[z.seed] == nil, "zone seed is unique: " .. z.id)
	seeds[z.seed] = true
	total += z.count
end
check(total >= 200, "the plan has a sensible number of spots (" .. total .. ")")
