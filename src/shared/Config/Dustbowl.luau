--!strict
-- C101 The Dustbowl rules (SEASON1_SPECS S1). Pure numbers and rules. Opening the area stays with Regions.OPEN and the
-- frontier flag; nothing here opens it. Values are the spec's.
local Dustbowl = {}

Dustbowl.MIN_TIER = 4
Dustbowl.SIGN = "Tier 4 and up. The desert eats beginners."
Dustbowl.SUN_BAKED_CHANCE = 0.15
Dustbowl.SUN_BAKED_VALUE = 1.3
Dustbowl.STORM_SECONDS = 180
Dustbowl.STORM_SLOT = 2250 -- one storm per slot; with the jitter the gap is 30 to 45 minutes
Dustbowl.STORM_JITTER = 225
Dustbowl.STORM_RARE_STEP = 1 -- rare finds need one step fewer while it blows

function Dustbowl.canWork(tier: number): boolean
	return tier >= Dustbowl.MIN_TIER
end

-- Sun-Baked roll for one wreck: roll is 0..1 from the caller's seeded random.
function Dustbowl.sunBaked(roll: number): boolean
	return roll < Dustbowl.SUN_BAKED_CHANCE
end

function Dustbowl.value(base: number, baked: boolean): number
	return if baked then math.floor(base * Dustbowl.SUN_BAKED_VALUE) else base
end

-- C116: may this tier work in this region? Only the Dustbowl is gated; every other region is open to everyone.
function Dustbowl.regionAllows(regionId: string, tier: number): boolean
	return regionId ~= "Dustbowl" or Dustbowl.canWork(tier)
end

-- Start second of the storm in slot k (same on every server).
local function startOf(k: number): number
	local h = (k * 2654435761) % 4294967296
	return k * Dustbowl.STORM_SLOT + h % (2 * Dustbowl.STORM_JITTER + 1) - Dustbowl.STORM_JITTER
end

-- (blowing, endsAt). endsAt is 0 when it is not blowing.
function Dustbowl.storm(now: number): (boolean, number)
	local k = math.floor(now / Dustbowl.STORM_SLOT)
	for slot = k, k + 1 do
		local s = startOf(slot)
		if now >= s and now < s + Dustbowl.STORM_SECONDS then
			return true, s + Dustbowl.STORM_SECONDS
		end
	end
	return false, 0
end

return Dustbowl
