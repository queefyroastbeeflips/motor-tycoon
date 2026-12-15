-- Timing core (LAUNCH_SPECS L10): a run starts in box 1, needs every box in order, and a skipped box never finishes.
local load = newServer({}, nil)
local LapRun = load("LapRun")

local function at(index: number): (number) -> boolean
	return function(i: number)
		return i == index
	end
end
local nowhere = function(_i: number)
	return false
end

local s, e = LapRun.step(nil, 5, true, nowhere, 0)
check(s == nil and e == nil, "nothing happens outside the start")
s, e = LapRun.step(nil, 5, true, at(1), 10)
check(s ~= nil and e ~= nil and e.kind == "start", "box 1 starts the run")
s, e = LapRun.step(s, 5, true, at(3), 12)
check(e == nil and (s :: any).next == 2, "skipping box 2 does nothing")
s, e = LapRun.step(s, 5, true, at(2), 14)
check(e ~= nil and e.kind == "checkpoint", "box 2 counts")
s = LapRun.step(s, 5, true, at(3), 16)
s = LapRun.step(s, 5, true, at(4), 18)
s, e = LapRun.step(s, 5, true, at(5), 72.5)
check(
	e ~= nil and e.kind == "finish" and math.abs((e.seconds :: number) - 62.5) < 1e-9,
	"the finish gives the time"
)
check(s ~= nil and (s :: any).next == 2, "a lap's finish starts the next lap")

local p = LapRun.step(nil, 3, false, at(1), 0)
p = LapRun.step(p, 3, false, at(2), 5)
local done, ev = LapRun.step(p, 3, false, at(3), 9)
check(done == nil and ev ~= nil and ev.kind == "finish", "a point route ends at the finish")

local old = LapRun.step(nil, 5, true, at(1), 0)
local gone, why = LapRun.step(old, 5, true, nowhere, LapRun.MAX_SECONDS + 1)
check(gone == nil and why ~= nil and why.kind == "dropped", "an abandoned run is dropped")

check(LapRun.format(62.4) == "1:02.4", "format minutes")
check(LapRun.format(9.96) == "0:10.0", "format rounds")

-- Pure helpers used by CheckpointService (claude C37).
check(
	LapRun.roundTenth(62.44) == 62.4 and LapRun.roundTenth(62.45) == 62.5,
	"roundTenth rounds half up"
)
check(LapRun.isBest(nil, 70) == true, "first lap is a best")
check(
	LapRun.isBest(70, 69.9) == true
		and LapRun.isBest(70, 70) == false
		and LapRun.isBest(70, 71) == false,
	"only strictly faster beats"
)
check(LapRun.jumpDistance(0, 0, 3, 4) == 5, "3-4-5 jump is 5 studs")
check(LapRun.jumpDistance(10, 10, 10, 10) == 0, "no movement is 0")
check(LapRun.jumpDistance(0, 0, -30, 40) == 50, "negative axes work")
check(
	LapRun.jumpDistance(0, 0, 0, 4.4) == 4 and 4 < LapRun.MIN_JUMP,
	"hops under MIN_JUMP are small"
)
check(
	LapRun.isBestJump(nil, 6) and LapRun.isBestJump(100, 101) and not LapRun.isBestJump(100, 100),
	"jump best needs to be longer"
)
