local load = newServer({})
local Yard = load("Yard")

check(Yard.snapCell(-1, 2, 12) == nil, "outside the near edge cannot place")
check(Yard.snapCell(49, 2, 12) == nil, "outside the far edge cannot place")
check(Yard.snapCell(48, 2, 12) == 10, "the far edge keeps the footprint in bounds")
check(Yard.snapCell(24, 4, 12) == 4, "a footprint snaps around the aimed point")
check(Yard.snapCell(16, 6, 4) == nil, "an oversized footprint cannot place")
check(Yard.snapCell(63, 2, Yard.cellsFor(2)) == 14, "expanded yard uses its own bounds")
