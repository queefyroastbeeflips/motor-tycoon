-- Tow ratings: under-rated vehicles are refused, at-rating is slow, below-rating is full speed.
local load = newServer({})
local Rules = load("TowRules")
local ok, f = Rules.check("TowTruck", "Bus")
check(ok and f == 0.65, "tow truck pulls a bus slowly")
ok, f = Rules.check("TowTruck", "Sedan")
check(ok and f == 1, "tow truck pulls a sedan at full speed")
ok = Rules.check("StarterPickup", "SUV")
check(not ok, "starter pickup cannot pull an SUV")
ok, f = Rules.check("StarterPickup", nil)
check(ok and f == 0.65, "plain wreck counts as class 2, at the pickup's rating")
ok = Rules.check("UtilityTrailer", "Compact")
check(not ok, "trailers pull nothing")
ok = Rules.check("Mystery", "Compact")
check(not ok, "unknown vehicle has rating 0")
check(Rules.loadClass("Nonsense") == 2, "unknown class falls back")
check(Rules.loadFor(0.3, 1) == 0.3, "no change below rating")
check(
	math.abs((1 - 0.45 * Rules.loadFor(0.3, 0.65)) - 0.65) < 0.01,
	"at rating the truck runs at 65 percent"
)
check(Rules.loadFor(0.95, 0.65) == 0.95, "a heavier wreck keeps its own load")

-- Matrix check over all declared vehicles and load classes (X4)
for className, classVal in Rules.CLASS_OF_LOAD do
	check(classVal >= 1 and classVal <= 5, "class " .. className .. " in 1..5")
	check(Rules.loadClass(className) == classVal, "loadClass exact match for " .. className)
end
for vehId, rating in Rules.RATING do
	check(rating >= 0 and rating <= 5, "rating " .. vehId .. " in 0..5")
	check(Rules.rating(vehId) == rating, "rating exact match for " .. vehId)
	for className, need in Rules.CLASS_OF_LOAD do
		local allowed, speed = Rules.check(vehId, className)
		if need > rating then
			check(not allowed and speed == 0, vehId .. " rejects " .. className)
		elseif need == rating then
			check(
				allowed and speed == Rules.AT_RATING_SPEED,
				vehId .. " slows at-rating " .. className
			)
		else
			check(allowed and speed == 1, vehId .. " pulls " .. className .. " at full speed")
		end
	end
end

-- Invalid / missing inputs safely handled without errors
local emptyOk, emptySpeed = Rules.check("", nil)
check(
	not emptyOk and emptySpeed == 0,
	"empty vehicle id has rating 0 and cannot pull default class"
)
check(Rules.loadClass("") == Rules.DEFAULT_CLASS, "empty class uses default class")
check(Rules.rating("") == 0, "empty vehicle has rating 0")
check(Rules.loadFor(0.2, 0) == 1, "zero speed factor clamps loadFor to 1")
check(Rules.loadFor(0.4, 1.5) == 0.4, "speed factor above 1 preserves original load")

-- Edge cases (claude C32): zero, max, negative and junk values stay inside 0..1 or are refused.
check(Rules.loadFor(0, 0) == 1, "zero load at zero speed factor clamps to 1")
check(Rules.loadFor(1, 0.65) == 1, "full load stays 1")
check(Rules.loadFor(-0.5, 0.65) >= 0 and Rules.loadFor(-0.5, 0.65) <= 1, "negative load is clamped")
check(Rules.loadFor(5, 0.65) == 1, "oversized load is clamped to 1")
check(Rules.loadFor(0.2, -3) == 1, "negative factor clamps to 1")
check(Rules.loadFor(0.2, 7) == 0.2, "factor above 1 leaves the load alone")
ok, f = Rules.check("", "Sedan")
check(not ok and f == 0, "empty vehicle id is refused with factor 0")
ok, f = Rules.check("TowTruck", "")
check(ok == true and f > 0, "empty class falls back to the default class")
check(Rules.rating("") == 0, "empty id rates 0")

-- C44: every rated id is a real vehicle (the key "Offroad" once never matched Offroad4x4), and every canTow vehicle is rated.
local VehiclesCfg = load("Vehicles")
for vehId in Rules.RATING do
	check(
		VehiclesCfg[vehId] ~= nil or vehId == "UtilityTrailer",
		"rating key is a vehicle id: " .. vehId
	)
end
for vehId, def in VehiclesCfg do
	if typeof(def) == "table" and (def :: any).canTow == true then
		check(Rules.RATING[vehId] ~= nil, "canTow vehicle has a rating: " .. vehId)
	end
end
