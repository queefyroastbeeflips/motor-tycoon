--!strict
-- C104 quest step rules. Pure: the service feeds in events and saves the numbers. A quest state is
-- { step = n (1-based), count = c, done = bool }. Step kinds: find, talk, haul, survive (tow and others are not
-- counted yet and never advance).
local QuestRules = {}

export type State = { step: number, count: number, done: boolean }

QuestRules.COUNTED =
	{ find = true, talk = true, haul = true, survive = true } :: { [string]: boolean }
QuestRules.MAX_ACTIVE = 5

function QuestRules.start(): State
	return { step = 1, count = 0, done = false }
end

-- Applies one event. Returns the new state (same table), whether the step advanced and whether the quest finished.
function QuestRules.apply(
	state: State,
	steps: { any },
	kind: string,
	target: string,
	amount: number
): (State, boolean, boolean)
	if state.done or amount ~= amount or amount <= 0 then
		return state, false, false
	end
	local step = steps[state.step]
	if
		not step
		or not QuestRules.COUNTED[step.kind]
		or step.kind ~= kind
		or step.target ~= target
	then
		return state, false, false
	end
	state.count = math.min(step.count, state.count + math.floor(amount))
	if state.count < step.count then
		return state, false, false
	end
	state.step += 1
	state.count = 0
	if state.step > #steps then
		state.done = true
		return state, true, true
	end
	return state, true, false
end

-- Flat save form for the free stats dict: no schema bump. "step*100000 + count", 0 = not started, -1 = done.
function QuestRules.pack(state: State): number
	if state.done then
		return -1
	end
	return state.step * 100000 + math.min(state.count, 99999)
end

function QuestRules.unpack(v: any): State?
	if type(v) ~= "number" or v ~= v or v == 0 then
		return nil
	end
	if v < 0 then
		return { step = 0, count = 0, done = true }
	end
	return { step = math.max(1, math.floor(v / 100000)), count = v % 100000, done = false }
end

return QuestRules
