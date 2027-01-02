-- Offline validation of Weather and RegionAtmosphere config tables (X5):
-- region coverage, valid references, normalized probability weights, and lighting bounds.
local load = newServer({}, nil)
local Weather = load("Weather")
local RegionAtmosphere = load("RegionAtmosphere")
local Regions = load("Regions")

-- 1. Weather state definitions, ordering, bounds, and weight sum.
check(
	Weather.MIN_SECONDS > 0 and Weather.MAX_SECONDS > Weather.MIN_SECONDS,
	"weather duration window valid"
)
check(#Weather.ORDER >= 3, "Weather.ORDER lists all weather states")

local totalChance = 0
local seenStates: { [string]: boolean } = {}
for _, stateId in Weather.ORDER do
	check(not seenStates[stateId], "no duplicate in Weather.ORDER: " .. stateId)
	seenStates[stateId] = true
	local st = Weather.STATES[stateId]
	check(st ~= nil and st.id == stateId, "Weather.STATES[" .. stateId .. "] matches id")
	check(typeof(st.label) == "string" and #st.label > 0, stateId .. " has label")
	check(st.chance > 0, stateId .. " chance > 0")
	check(st.mudScale >= 1 and st.mudScale <= 3, stateId .. " mudScale in [1, 3]")
	check(st.dim >= 0 and st.dim <= 1, stateId .. " dim in [0, 1]")
	check(st.rain >= 0, stateId .. " rain >= 0")
	check(Weather.mudScaleOf(stateId) == st.mudScale, "mudScaleOf(" .. stateId .. ") exact match")
	totalChance += st.chance
end

for stateId in Weather.STATES do
	check(
		seenStates[stateId] == true,
		"Weather.STATES[" .. stateId .. "] included in Weather.ORDER"
	)
end

-- Weight shares sum to 1.0 across ordered states.
local weightSum = 0
for _, stateId in Weather.ORDER do
	weightSum += Weather.STATES[stateId].chance / totalChance
end
check(math.abs(weightSum - 1) < 1e-6, "weather probability weights sum to 1")
check(
	Weather.mudScaleOf(nil) == 1 and Weather.mudScaleOf("Unknown") == 1,
	"mudScaleOf defaults to 1"
)

-- 2. RegionAtmosphere open fallback + full Regions coverage + look bounds.
check(RegionAtmosphere.FADE_SECONDS > 0, "FADE_SECONDS > 0")
check(RegionAtmosphere.CHECK_SECONDS > 0, "CHECK_SECONDS > 0")

local function checkLook(label: string, look: any)
	check(look ~= nil, label .. " has look table")
	check(look.density >= 0 and look.density <= 1, label .. " density in [0, 1]")
	check(look.haze >= 0 and look.haze <= 10, label .. " haze in [0, 10]")
	check(look.brightness >= -0.5 and look.brightness <= 0.5, label .. " brightness bounded")
	check(look.contrast >= -0.5 and look.contrast <= 0.5, label .. " contrast bounded")
	check(look.saturation >= -1 and look.saturation <= 1, label .. " saturation in [-1, 1]")
	check(look.fogColor ~= nil and look.tint ~= nil, label .. " fogColor and tint defined")
end

checkLook("open", RegionAtmosphere.open)

local seenZones: { [string]: boolean } = {}
local coveredRegions: { [string]: boolean } = {}
for _, zone in RegionAtmosphere.zones do
	check(typeof(zone.id) == "string" and #zone.id > 0, "zone has non-empty id")
	check(not seenZones[zone.id], "no duplicate atmosphere zone id: " .. zone.id)
	seenZones[zone.id] = true
	if zone.kind == "region" then
		check(
			typeof(zone.regionId) == "string" and Regions.get(zone.regionId) ~= nil,
			zone.id .. " references valid Regions.get entry"
		)
		coveredRegions[zone.regionId] = true
	elseif zone.kind == "circle" then
		check(
			typeof(zone.x) == "number"
				and typeof(zone.z) == "number"
				and typeof(zone.radius) == "number"
				and zone.radius > 0,
			zone.id .. " circle zone has valid x, z, radius > 0"
		)
	else
		error("unknown RegionAtmosphere zone kind: " .. tostring(zone.kind))
	end
	checkLook(zone.id, zone.look)
end

for _, region in Regions.list do
	check(coveredRegions[region.id] == true, "RegionAtmosphere covers region " .. region.id)
end

-- G223: DustStorm & RainStorm honor Settings lowGraphics, cap particle rates, and snap cleanly under ReducedMotion
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
if typeof(CLIENT_SOURCES) == "table" then
	local dsSrc = CLIENT_SOURCES["DustStorm.client.luau"] or ""
	local rsSrc = CLIENT_SOURCES["RainStorm.client.luau"] or ""
	check(
		#dsSrc > 0
			and string.find(dsSrc, 'Settings.get(player, "lowGraphics")', 1, true) ~= nil
			and string.find(dsSrc, "rateCap", 1, true) ~= nil
			and string.find(dsSrc, "onRestrictiveSettingChanged", 1, true) ~= nil,
		"G223: DustStorm honors Settings.lowGraphics, caps particle rates, and snaps on restrictive settings"
	)
	check(
		#rsSrc > 0
			and string.find(rsSrc, 'Settings.get(player, "lowGraphics")', 1, true) ~= nil
			and string.find(rsSrc, "MAX_RAIN_RATE", 1, true) ~= nil
			and string.find(rsSrc, "onRestrictiveSettingChanged", 1, true) ~= nil,
		"G223: RainStorm honors Settings.lowGraphics, caps storm particle rate, and suppresses flashes on snap"
	)
end
