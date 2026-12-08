--!strict
-- RegionTaglines (map lane, LANE_WORKLIST "Launch / Map", DETAILS_BOOK section 12, ECONOMY_CHECK E3): the line the
-- arrival banner shows under a region's name, and what the region is rich in. Data only. Ids are Config/Regions ids,
-- plus the places that are not regions ("OpenCountry", "LakeRust", "Speedway", "StuntPark"). `richIn` is a short
-- phrase for the banner's second line, empty when the place has nothing special to dig for. Keep a tagline under 48
-- characters so it fits one line on a phone.

export type Tagline = {
	name: string,
	tagline: string,
	richIn: string,
}

local RegionTaglines = {}

RegionTaglines.list = {
	Westfield = {
		name = "Westfield",
		tagline = "Strip, sell, shop. Everything is a short drive.",
		richIn = "",
	},
	OpenCountry = {
		name = "Open Country",
		tagline = "Wide roads, fence lines and roadside wrecks.",
		richIn = "Wrecks in clusters",
	},
	Ironworks = {
		name = "Ironworks District",
		tagline = "Smokestacks, foundry glow and copper.",
		richIn = "Copper country",
	},
	PineRidge = {
		name = "Pine Ridge",
		tagline = "Cool shade, quiet trails, wrecks in the trees.",
		richIn = "Aluminium country",
	},
	LakeRust = {
		name = "Lake Rust",
		tagline = "Tired and wet. Wrecks sunk at the shore.",
		richIn = "Flood-Soaked finds",
	},
	Speedway = {
		name = "Salvage Speedway",
		tagline = "Loud and fun. Flash Finnegan calls the laps.",
		richIn = "",
	},
	StuntPark = {
		name = "Stunt Park",
		tagline = "Ramps, a quarter pipe, and no rules.",
		richIn = "",
	},
	CrusherQuarry = {
		name = "Crusher Quarry",
		tagline = "Dust, beeping trucks, wrecks deep in the pit.",
		richIn = "Brass country",
	},
	OldSmokey = {
		name = "Old Smokey",
		tagline = "Embers and a red glow. Leave before the Rumble.",
		richIn = "Brass country",
	},
	Dustbowl = {
		name = "The Dustbowl",
		tagline = "Heat shimmer, a ghost town and old classics.",
		richIn = "Catalytic converters",
	},
	Bogwater = {
		name = "Bogwater",
		tagline = "Fog, frogs and mud up to the axles.",
		richIn = "Battery cells",
	},
	WhiteoutValley = {
		name = "Whiteout Valley",
		tagline = "White-blue wind and silence on the Cold Road.",
		richIn = "Battery cells",
	},
} :: { [string]: Tagline }

function RegionTaglines.get(id: string): Tagline?
	return RegionTaglines.list[id]
end

return RegionTaglines
