--!strict
-- Both events stay on the north shoulder of Main Street. Salvage slots leave room to walk
-- between crates and a wider gap around the jackknifed truck.
local EventSites = {
	cargoSpill = Vector3.new(110, 0, -55),
	highwayPileup = Vector3.new(-110, 0, -55),
}

EventSites.crateOffsets = {
	Vector3.new(-15, 0, -8),
	Vector3.new(-11, 0, -2),
	Vector3.new(-16, 0, 5),
	Vector3.new(-10, 0, 10),
	Vector3.new(10, 0, -8),
	Vector3.new(16, 0, -3),
	Vector3.new(11, 0, 4),
	Vector3.new(16, 0, 10),
}

EventSites.wreckOffsets = {
	Vector3.new(-12, 0, -4),
	Vector3.new(0, 0, 3),
	Vector3.new(12, 0, -2),
}

return EventSites
