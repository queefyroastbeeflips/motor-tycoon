--!strict
-- Planner item R1: vehicle damage and repair. Numbers are test values.
-- Damage is computed on the server from the truck's velocity change (never from a client message).
-- Health is 0..100 and saved per vehicle type, so respawning at the garage is not a free repair.

local Damage = {
	SAMPLE_SECONDS = 0.1, -- the server compares the truck's velocity this often
	DEADBAND = 38, -- studs/second of velocity change in one sample that costs nothing (bumps, braking, ramps)
	PER_STUD = 0.5, -- health lost per studs/second above the deadband
	MAX_HIT = 60, -- most health one impact can remove
	HIT_COOLDOWN = 0.6, -- seconds between two damaging impacts (one crash is one hit)
	LOW_HEALTH = 30, -- below this the top speed starts to drop
	MAX_SLOWDOWN = 0.4, -- top speed lost at 0 health (the truck is never disabled)
	REPAIR_RATE = 0.4, -- dollars per health point, times the price class
	PRICE_UNIT = 1000, -- price class = max(1, vehicle price / PRICE_UNIT)
	REPAIR_RANGE = 45, -- studs between the truck and the garage pad for a repair
}

-- Speed multiplier for a health value: 1 above LOW_HEALTH, down to 1 - MAX_SLOWDOWN at 0.
function Damage.speedFactor(health: number): number
	if health >= Damage.LOW_HEALTH then
		return 1
	end
	local missing = (Damage.LOW_HEALTH - math.max(health, 0)) / Damage.LOW_HEALTH
	return 1 - Damage.MAX_SLOWDOWN * missing
end

-- Health lost for a velocity change (studs/second) seen in one sample. 0 inside the deadband.
function Damage.hit(deltaV: number): number
	if deltaV <= Damage.DEADBAND then
		return 0
	end
	return math.min(Damage.MAX_HIT, (deltaV - Damage.DEADBAND) * Damage.PER_STUD)
end

-- Dollars per health point for a vehicle price. 0 for a free vehicle (the starter pickup).
function Damage.ratePerPoint(vehiclePrice: number): number
	if vehiclePrice <= 0 then
		return 0
	end
	return Damage.REPAIR_RATE * math.max(1, vehiclePrice / Damage.PRICE_UNIT)
end

return Damage
