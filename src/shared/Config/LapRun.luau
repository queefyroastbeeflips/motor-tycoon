--!strict
-- LapRun (docs/LAUNCH_SPECS.md L10): the state machine of a timed run over an ordered list of boxes (Config/TimeTrials).
-- Pure: the server passes `inside(i)` (is the vehicle in box i now?) so tests need no geometry. Box 1 starts the
-- run; each next box must be reached in order; the last box finishes it. A skipped box means the finish is never
-- reached, so the run cannot count. For a lap route the finish box is the start line, so finishing starts the next lap.

local LapRun = {}

LapRun.MAX_SECONDS = 600 -- a run longer than this is dropped (parked, wandered off)

export type State = { next: number, startedAt: number }
export type Event = { kind: string, seconds: number? } -- "start" | "checkpoint" | "finish" | "dropped"

-- One step. Returns the new state (nil = no run) and what happened (nil = nothing).
function LapRun.step(
	state: State?,
	boxCount: number,
	isLap: boolean,
	inside: (number) -> boolean,
	now: number
): (State?, Event?)
	if state == nil then
		if inside(1) then
			return { next = 2, startedAt = now }, { kind = "start" }
		end
		return nil, nil
	end
	if now - state.startedAt > LapRun.MAX_SECONDS then
		return nil, { kind = "dropped" }
	end
	if inside(state.next) then
		if state.next >= boxCount then
			local seconds = now - state.startedAt
			-- A lap's finish line is the start line: the next lap starts at once.
			local nextState = if isLap then { next = 2, startedAt = now } else nil
			return nextState, { kind = "finish", seconds = seconds }
		end
		return { next = state.next + 1, startedAt = state.startedAt }, { kind = "checkpoint" }
	end
	return state, nil
end

-- "1:02.4" from 62.4 seconds.
function LapRun.format(seconds: number): string
	local tenths = math.floor(seconds * 10 + 0.5)
	local minutes = tenths // 600
	local rest = (tenths % 600) / 10
	return string.format("%d:%04.1f", minutes, rest)
end

-- Pure timing rules shared with CheckpointService (claude C37): rounding, new-best test, jump distance.
LapRun.MIN_JUMP = 5 -- studs: shorter hops are not reported

function LapRun.roundTenth(seconds: number): number
	return math.floor(seconds * 10 + 0.5) / 10
end

function LapRun.isBest(best: number?, value: number): boolean
	return best == nil or value < best
end

function LapRun.jumpDistance(fromX: number, fromZ: number, toX: number, toZ: number): number
	local dx, dz = toX - fromX, toZ - fromZ
	return math.floor(math.sqrt(dx * dx + dz * dz) + 0.5)
end

function LapRun.isBestJump(best: number?, distance: number): boolean
	return best == nil or distance > best
end

return LapRun
