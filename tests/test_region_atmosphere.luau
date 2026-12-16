-- X17 (data form): every zone look, and the open-country look every region fades to and from, has legal values, so
-- any region-to-neighbour fade (and any pair) interpolates between legal looks. Zone ids are unique and real.
local load = newServer({}, nil)
local A: any = load("RegionAtmosphere")
local Regions: any = load("Regions")
local regionIds: { [string]: boolean } = {}
for _, r in Regions.list do
	regionIds[r.id] = true
end
local function legal(look: any, name: string)
	check(look.density >= 0 and look.density <= 1, name .. " density 0..1")
	check(look.haze >= 0 and look.haze <= 5, name .. " haze 0..5")
	check(look.brightness >= -0.5 and look.brightness <= 0.5, name .. " brightness")
	check(look.contrast >= -0.5 and look.contrast <= 0.5, name .. " contrast")
	check(look.saturation >= -1 and look.saturation <= 1, name .. " saturation")
	check(look.fogColor ~= nil and look.tint ~= nil, name .. " colours")
end
check(A.FADE_SECONDS > 0 and A.CHECK_SECONDS > 0, "fade and check timings are positive")
legal(A.open, "open")
local seen: { [string]: boolean } = {}
for _, z in A.zones do
	check(seen[z.id] == nil, "zone id is unique: " .. z.id)
	seen[z.id] = true
	legal(z.look, z.id)
	if z.kind == "region" then
		check(regionIds[z.regionId] == true, "zone points at a real region: " .. z.id)
	elseif z.kind == "circle" then
		check(z.radius > 0, "circle has a radius: " .. z.id)
	end
end
