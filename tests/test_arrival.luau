-- Arrival banner (LAUNCH_SPECS L10): which place a position is in, and every place has a name and tagline.
local load = newServer({}, nil)
local Arrival, Regions, RegionTaglines = load("Arrival"), load("Regions"), load("RegionTaglines")

check(Arrival.placeFor("Westfield", 0, -20) == "Westfield", "inside a region it is that region")
check(Arrival.placeFor(nil, -260, 780) == "LakeRust", "the lake centre is Lake Rust")
check(Arrival.placeFor(nil, -260 + 150, 780) == "LakeRust", "the lake shore is Lake Rust")
check(Arrival.placeFor(nil, 600, 600) == "OpenCountry", "elsewhere outside regions is open country")
check(Arrival.key("PineRidge") == "visited_PineRidge", "saved key")
-- Every place the banner can name has a tagline (so nobody enters a place in silence).
for _, region in Regions.list do
	check(RegionTaglines.get(region.id) ~= nil, region.id .. " has a tagline")
end
check(
	RegionTaglines.get("LakeRust") ~= nil and RegionTaglines.get("OpenCountry") ~= nil,
	"lake and open country"
)
