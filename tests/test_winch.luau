-- Winch: tension, snapping, cable choice and the numbers the acceptance test depends on.
local load = newServer({ Remotes = {} }, nil)
local Winch = load("Winch")

check(Winch.best({}) == nil, "no cable")
check(Winch.best({ owned_WinchRope = true }).id == "WinchRope", "rope")
check(
	Winch.best({ owned_WinchRope = true, owned_HeavyWinch = true }).id == "HeavyWinch",
	"strongest owned wins"
)

local function pull(distance, ratio, factor, restAt)
	local tension, left, seconds, resting = 0, distance - Winch.DONE_LENGTH, 0, false
	while left > 0 and seconds < 60 do
		if restAt then
			if tension >= restAt then
				resting = true
			elseif tension <= 20 then
				resting = false
			end
		end
		local meter = Winch.step(tension, 0.1, not resting, ratio, factor)
		tension = meter.tension
		if meter.snapped then
			return nil, seconds
		end
		if not resting then
			left -= Winch.REEL_SPEED * 0.1
		end
		seconds += 0.1
	end
	return seconds, seconds
end

-- Acceptance: a solo player gets their truck out of mud in under 30 s, even pulling at a bad angle.
local straight = pull(Winch.MAX_LENGTH, Winch.SELF_LOAD_RATIO, 1)
check(straight and straight < 30, "longest straight pull never snaps")
local careful = pull(Winch.MAX_LENGTH, Winch.SELF_LOAD_RATIO, Winch.BAD_ANGLE_FACTOR, 80)
check(careful and careful < 30, "longest bad-angle pull with a rest")
check(
	pull(Winch.MAX_LENGTH, Winch.SELF_LOAD_RATIO, Winch.BAD_ANGLE_FACTOR) == nil,
	"holding a bad angle to the end snaps"
)

local _, snappedAt = pull(40, 1.5, 1)
check(snappedAt >= 1.5 and snappedAt <= 2.5, "overload groans about two seconds then snaps")

check(Winch.step(99, 100, true, 1, 1).tension <= 100, "capped")
check(not Winch.step(0, 100, true, 1.5, 1).snapped, "a lag spike alone does not snap")
check(Winch.step(5, 0.5, false, 1, 1).tension == 0, "resting never goes negative")
check(Winch.angleFactor(1) == 1 and Winch.angleFactor(-1) == 1, "front or back is straight")
check(Winch.angleFactor(0) == Winch.BAD_ANGLE_FACTOR, "side pull is worse")

-- Every site can be recovered with some cable by resting, within reach, and harder pays more.
local previous
for _, site in Winch.SITES do
	local distance = math.abs(site.postX - site.wreckX) + math.abs(site.postZ - site.wreckZ)
	check(distance <= Winch.MAX_LENGTH, site.id .. " within cable length")
	local fits
	for _, cable in Winch.CABLES do
		if cable.rating >= site.load and not fits then
			fits = cable
		end
	end
	check(fits ~= nil, site.id .. " has a cable")
	check(pull(distance, site.load / fits.rating, 1, 80) ~= nil, site.id .. " recoverable")
	if previous then
		check(site.load > previous.load and site.pay > previous.pay, site.id .. " harder pays more")
	end
	previous = site
end

-- Lookup, latch/release, and invalid/missing input bounds (X4)
for _, cable in Winch.CABLES do
	local found = Winch.cable(cable.id)
	check(found ~= nil and found.rating == cable.rating, "Winch.cable finds " .. cable.id)
end
check(Winch.cable("") == nil and Winch.cable("NoSuchCable") == nil, "missing cable returns nil")
for _, site in Winch.SITES do
	local found = Winch.site(site.id)
	check(found ~= nil and found.pay == site.pay, "Winch.site finds " .. site.id)
end
check(Winch.site("") == nil and Winch.site("NoSuchSite") == nil, "missing site returns nil")
check(Winch.best({ owned_FakeCable = true }) == nil, "unknown cable unlock ignored")
check(
	Winch.best({ owned_SteelCable = true }).id == "SteelCable",
	"single owned middle cable picked"
)

-- Angle threshold & release/latch transitions
check(Winch.angleFactor(0.55) == 1, "angle within BAD_ANGLE threshold gives factor 1")
check(Winch.angleFactor(0.49) == Winch.BAD_ANGLE_FACTOR, "steep angle triggers BAD_ANGLE_FACTOR")
local latch = Winch.step(0, 0.5, true, 1, 1)
check(latch.tension > 0 and not latch.snapped, "latching builds tension")
local released = Winch.step(latch.tension, 0.5, false, 1, 1)
check(released.tension < latch.tension and not released.snapped, "releasing cools tension")
local negDt = Winch.step(40, -10, true, 1, 1)
check(negDt.tension == 40 and not negDt.snapped, "negative dt clamps cleanly to 0")
local snapStep = Winch.step(99, 0.5, true, 1.5, 1)
check(
	snapStep.tension == Winch.SNAP and snapStep.snapped,
	"crossing SNAP threshold sets snapped=true"
)

-- C51: storms bring the call back sooner, never below the floor, and unknown weather changes nothing.
check(
	Winch.respawnFor(240, "Clear") == 240 and Winch.respawnFor(240, nil) == 240,
	"clear is the base wait"
)
check(
	Winch.respawnFor(240, "Rain") == 180 and Winch.respawnFor(240, "Storm") == 120,
	"rain and storm shorten it"
)
check(Winch.respawnFor(100, "Storm") == Winch.MIN_RESPAWN, "the floor holds")
check(Winch.respawnFor(240, "Fog") == 240, "unknown weather is the base wait")

-- C69 reel speed tiers
check(
	Winch.reelSpeed("HeavyWinch", false) == Winch.REEL_SPEED,
	"tiers off: base speed for every cable"
)
check(Winch.reelSpeed(nil, true) == Winch.REEL_SPEED, "no cable: base speed")
check(Winch.reelSpeed("WinchRope", true) == Winch.REEL_SPEED, "rope is tier 1")
check(
	Winch.reelSpeed("SteelCable", true) < Winch.reelSpeed("HeavyWinch", true),
	"better cable reels faster"
)
check(Winch.reelSpeed("Unknown", true) == Winch.REEL_SPEED, "unknown cable falls back to base")

-- C75 rope strain by weather
check(Winch.strainMult("Storm", false) == 1, "flag off: no extra strain")
check(
	Winch.strainMult(nil, true) == 1 and Winch.strainMult("Fog", true) == 1,
	"unknown weather is neutral"
)
check(
	Winch.strainMult("Clear", true) == 1
		and Winch.strainMult("Storm", true) > Winch.strainMult("Rain", true),
	"storm strains more than rain"
)
local calm = Winch.step(0, 0.5, true, 1, 1).tension
local storm = Winch.step(0, 0.5, true, 1, Winch.strainMult("Storm", true)).tension
check(storm > calm, "a storm fills the tension meter faster")
check(Winch.step(50, 0.5, false, 1, 1.3).tension < 50, "resting still relieves strain in a storm")
